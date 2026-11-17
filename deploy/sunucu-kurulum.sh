#!/usr/bin/env bash
# Zargonya web sürümü için sunucu kurulumu (zargonya.bytno.com). Sunucuda root olarak çalışır; tekrar çalıştırmak güvenlidir.
#
#   DOMAIN=zargonya.bytno.com DEPLOY_PUBKEY="ssh-ed25519 ..." bash sunucu-kurulum.sh
#
# Yaptıkları:
#  1. Sunucuyu inceler (işletim sistemi, 80/443 portlarını kim dinliyor, mevcut nginx siteleri).
#     nginx dışında bir web sunucusu (Apache, Caddy, Docker vb.) 80/443'ü tutuyorsa HİÇBİR ŞEYİ
#     değiştirmeden durur; mevcut siteler bozulmasın diye.
#  2. nginx, rsync ve certbot'u kurar (yoksa).
#  3. Yalnızca /var/www/zargonya klasörüne rsync ile yazabilen "zargonya" yayın hesabını açar.
#  4. Bu alan adı için ayrı bir nginx sitesi ekler (diğer sitelere dokunmaz), `nginx -t` geçmezse geri alır.
#  5. Alan adı bu sunucuyu gösteriyorsa Let's Encrypt sertifikası alır ve HTTP'yi HTTPS'e yönlendirir.
#
# Çıktıdaki "RAPOR:" satırları GitHub Actions'ta özet olarak görünür.
set -euo pipefail

DOMAIN="${DOMAIN:?DOMAIN gerekli}"
DEPLOY_PUBKEY="${DEPLOY_PUBKEY:?DEPLOY_PUBKEY gerekli}"
WEB_ROOT=/var/www/zargonya
DEPLOY_USER=zargonya
SITE=/etc/nginx/sites-available/zargonya
export DEBIAN_FRONTEND=noninteractive

report() { echo "RAPOR: $*"; }
stop() { echo "DURDU: $*"; exit 3; }

# --- 1. İnceleme ---------------------------------------------------------------
. /etc/os-release 2>/dev/null || true
report "Sistem: ${PRETTY_NAME:-bilinmiyor}, $(nproc) çekirdek, $(free -m | awk '/Mem:/{print $2}') MB bellek, disk boş: $(df -h / | awk 'NR==2{print $4}')"
command -v apt-get >/dev/null || stop "apt-get yok; bu betik yalnızca Debian/Ubuntu için."

listeners=$(ss -H -ltnp '( sport = :80 or sport = :443 )' 2>/dev/null || true)
procs=$(echo "$listeners" | grep -o 'users:(("[^"]*"' | sed -e 's/users:(("//' -e 's/"$//' | sort -u | tr '\n' ' ' || true)
report "80/443 portlarını dinleyen: ${procs:-hiçbiri}"
for p in $procs; do
	case "$p" in
		nginx) ;;
		*) stop "80/443 '$p' tarafından kullanılıyor. Mevcut siteleri bozmamak için hiçbir şey değiştirilmedi." ;;
	esac
done
if [ -d /etc/nginx/sites-enabled ]; then
	report "Mevcut nginx siteleri: $(ls /etc/nginx/sites-enabled | tr '\n' ' ')"
fi

my_ip=$(curl -fsS4 --max-time 10 https://api.ipify.org || hostname -I | awk '{print $1}')
dns_ip=$(getent ahostsv4 "$DOMAIN" | awk 'NR==1{print $1}' || true)
report "Sunucu IP: $my_ip · $DOMAIN → ${dns_ip:-çözülemedi}"

# --- 2. Paketler ---------------------------------------------------------------
apt-get update -qq
apt-get install -y -qq nginx rsync certbot python3-certbot-nginx >/dev/null
report "nginx $(nginx -v 2>&1 | sed 's|.*/||'), rsync $(rsync --version | head -1 | awk '{print $3}') hazır"

# --- 3. Kısıtlı yayın hesabı ---------------------------------------------------
if ! id "$DEPLOY_USER" >/dev/null 2>&1; then
	useradd --system --create-home --shell /bin/sh "$DEPLOY_USER"
fi
mkdir -p "$WEB_ROOT"
chown -R "$DEPLOY_USER:$DEPLOY_USER" "$WEB_ROOT"
chmod 755 "$WEB_ROOT"

# rrsync, anahtarı yalnızca WEB_ROOT içine rsync yapabilecek şekilde kısıtlar (kabuk açılamaz).
RRSYNC=$(command -v rrsync || true)
if [ -z "$RRSYNC" ] && [ -f /usr/share/doc/rsync/scripts/rrsync.gz ]; then
	gunzip -c /usr/share/doc/rsync/scripts/rrsync.gz > /usr/local/bin/rrsync
	chmod 755 /usr/local/bin/rrsync
	RRSYNC=/usr/local/bin/rrsync
fi
[ -n "$RRSYNC" ] || stop "rrsync bulunamadı"
home=$(getent passwd "$DEPLOY_USER" | cut -d: -f6)
install -d -m 700 -o "$DEPLOY_USER" -g "$DEPLOY_USER" "$home/.ssh"
echo "command=\"$RRSYNC $WEB_ROOT\",restrict $DEPLOY_PUBKEY" > "$home/.ssh/authorized_keys"
chown "$DEPLOY_USER:$DEPLOY_USER" "$home/.ssh/authorized_keys"
chmod 600 "$home/.ssh/authorized_keys"
report "Yayın hesabı '$DEPLOY_USER' yalnızca $WEB_ROOT içine yazabilir"

if [ ! -f "$WEB_ROOT/index.html" ]; then
	cat > "$WEB_ROOT/index.html" <<'HTML'
<!doctype html><meta charset="utf-8"><title>Zargonya</title>
<body style="background:#2E3B55;color:#F3E7CC;font-family:sans-serif;display:grid;place-items:center;height:100vh;margin:0">
<p>Zargonya yükleniyor… Oyun ilk yayınla birlikte burada olacak.</p>
HTML
	chown "$DEPLOY_USER:$DEPLOY_USER" "$WEB_ROOT/index.html"
fi

# --- 4. nginx sitesi -----------------------------------------------------------
# Sertifika daha önce alındıysa certbot'un eklediği satırları korumak için dosyayı yeniden yazmıyoruz.
if [ -f "$SITE" ] && grep -q "managed by Certbot" "$SITE"; then
	report "nginx sitesi zaten var ve HTTPS ayarlı; dokunulmadı"
else
	cat > "$SITE" <<NGINX
server {
	listen 80;
	listen [::]:80;
	server_name $DOMAIN;
	root $WEB_ROOT;
	index index.html;

	# Godot web dosyaları: .wasm doğru türle sunulmalı; büyük dosyalar sıkıştırılır.
	location ~ \.wasm\$ {
		default_type application/wasm;
		add_header Cache-Control "no-cache";
	}
	gzip on;
	gzip_comp_level 6;
	gzip_min_length 1024;
	gzip_types application/wasm application/octet-stream application/javascript application/json text/css image/svg+xml;

	# Dosya adları her sürümde aynı; tarayıcı her açılışta "değişti mi" diye sorsun (ETag ile ucuz).
	add_header Cache-Control "no-cache";

	location / {
		try_files \$uri \$uri/ =404;
	}
}
NGINX
	ln -sf "$SITE" /etc/nginx/sites-enabled/zargonya
	if ! nginx -t 2>/tmp/nginx-test.txt; then
		rm -f /etc/nginx/sites-enabled/zargonya "$SITE"
		cat /tmp/nginx-test.txt
		stop "nginx ayarı geçersiz çıktı; eklenen site geri alındı, diğer sitelere dokunulmadı."
	fi
	report "nginx sitesi eklendi: $DOMAIN → $WEB_ROOT"
fi
systemctl enable --now nginx >/dev/null 2>&1 || true
systemctl reload nginx

if command -v ufw >/dev/null && ufw status | grep -q "Status: active"; then
	ufw allow 'Nginx Full' >/dev/null
	report "Güvenlik duvarı (ufw): 80 ve 443 açıldı"
fi

# --- 5. HTTPS --------------------------------------------------------------------
if [ -n "$dns_ip" ] && [ "$dns_ip" = "$my_ip" ]; then
	if certbot --nginx -d "$DOMAIN" --non-interactive --agree-tos --register-unsafely-without-email --redirect --keep-until-expiring >/tmp/certbot.txt 2>&1; then
		report "HTTPS sertifikası hazır, HTTP → HTTPS yönlendiriliyor (otomatik yenilenir)"
	else
		tail -5 /tmp/certbot.txt
		report "UYARI: sertifika alınamadı; site şimdilik yalnızca HTTP'den açılır"
	fi
else
	report "UYARI: $DOMAIN bu sunucuyu göstermiyor (${dns_ip:-kayıt yok}); DNS yayılınca kurulumu tekrar çalıştırın"
fi

code=$(curl -s -o /dev/null -w '%{http_code}' -H "Host: $DOMAIN" http://127.0.0.1/ || true)
report "Yerel deneme: http://$DOMAIN → $code"
echo "KURULUM TAMAM"
