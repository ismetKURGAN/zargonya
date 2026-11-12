import os, html
from gen_characters import CHARACTERS, build

HERE = os.path.dirname(os.path.abspath(__file__))
BIAS = {"zeka": "Zeka +8", "sosyallik": "Sosyallik +8", "saglik": "Sağlık +8", "ruh": "Ruh +8", "finans": "Aile serveti +8"}

PALETTE = [
    ("Gece Laciverti", "#2E3B55", "Ana zemin, gece, ciddiyet"),
    ("Krem Kağıt", "#EAD9B5", "Kartlar, yollar, metin zemini"),
    ("Gri Karton", "#D6D2C8", "Pasif butonlar, kenar bantları"),
    ("Grafit", "#2B2622", "Metin, mürekkep, yüz çizgileri"),
    ("Okyanus Yeşili", "#4E8C88", "Sağlık, umut, olumlu sonuç"),
    ("Kiremit", "#B8674A", "Sosyallik, sıcaklık, vurgu"),
    ("Hardal", "#D2A03A", "Para, uyarı, seçili durum"),
    ("Bordo", "#8E3B3B", "Tehlike, kriz, kalabalık"),
    ("Kâğıt Mavisi", "#3E8FD1", "Oyuncu / tek başına kalan birey"),
    ("Varak Altın", "#C9A24A", "Başarım, servet, yolsuzluk"),
]

MOODS = [
    ("Pastel Diorama", "Ekonomi ≥ 60", "linear-gradient(#BFD6DE 0 45%, #9DBF8A 45% 70%, #E7D7B4 70%)",
     "Gökyüzü açık, vinçler çalışıyor, origami turnalar uçuyor. Mutlu dönemler, çocukluk, iyi giden ekonomi."),
    ("Gri Yırtık Harita", "Ekonomi ≤ 40 veya kriz", "linear-gradient(135deg, #C9C6BF, #8C8984)",
     "Renk çekilir, kağıt buruşur, harita ortadan yırtılır. Krizler, seçimler, beyin göçü."),
    ("Lacivert ve Altın", "Para / yolsuzluk olayları", "radial-gradient(circle at 70% 40%, #3B4766, #1E2638)",
     "Katmanlı rölyef çerçeveler, altın çemberler. Yatırım masası, torpil, borç, tefeci."),
    ("Kalabalık Origami", "Siyasi iklim ≤ 35", "radial-gradient(circle, #CDB892 0 30%, #5C4A3E 75%)",
     "Koyu ve bordo origami figürler ortadaki mavi kareyi (oyuncuyu) çevreler. Baskı, gözaltı, mobbing."),
]

SCENES = {
"Pastel Diorama": '''<svg viewBox="0 0 240 130" width="100%" height="130"><rect width="240" height="130" fill="#BFD6DE"/><ellipse cx="60" cy="24" rx="22" ry="7" fill="#fff"/><ellipse cx="180" cy="18" rx="26" ry="7" fill="#fff"/><path d="M0,80 L40,50 L80,74 L130,40 L180,70 L240,48 L240,130 L0,130Z" fill="#C7B08A"/><path d="M0,92 Q60,70 120,90 T240,86 L240,130 L0,130Z" fill="#9DBF8A"/><rect x="34" y="62" width="26" height="36" fill="#EFE3C6"/><rect x="66" y="52" width="20" height="46" fill="#F4EAD3"/><rect x="150" y="66" width="34" height="30" fill="#EFE3C6"/><path d="M146,66 L167,54 L188,66Z" fill="#8E5B3E"/><path d="M96,98 L96,40 M96,40 L128,40 M122,40 L122,52" stroke="#D2A03A" stroke-width="2.5" fill="none"/><path d="M200,36 l10,6 l-4,1 l10,-3 l-6,7 l-2,-3z" fill="#fff"/><rect y="104" width="240" height="26" fill="#E7D7B4"/></svg>''',
"Gri Yırtık Harita": '''<svg viewBox="0 0 240 130" width="100%" height="130"><rect width="240" height="130" fill="#8C8984"/><path d="M0,0 L118,0 L126,30 L110,58 L128,84 L112,130 L0,130Z" fill="#D9D5CC"/><path d="M140,0 L240,0 L240,130 L134,130 L150,86 L132,60 L146,30Z" fill="#CFCAC0"/><path d="M14,30 Q40,20 60,40 T104,50 M20,90 Q50,70 90,96" stroke="#9C978E" fill="none"/><rect x="40" y="20" width="16" height="56" fill="#55524D"/><path d="M40,20 L48,6 L56,20Z" fill="#55524D"/><ellipse cx="48" cy="82" rx="16" ry="6" fill="#A9A59D"/><rect x="170" y="56" width="30" height="22" fill="#6B6862"/><path d="M166,56 L185,44 L204,56Z" fill="#55524D"/><rect x="190" y="92" width="24" height="18" fill="#6B6862"/></svg>''',
"Lacivert ve Altın": '''<svg viewBox="0 0 240 130" width="100%" height="130"><rect width="240" height="130" fill="#1E2638"/><circle cx="50" cy="60" r="34" fill="none" stroke="#C9A24A" stroke-width="3"/><circle cx="72" cy="78" r="30" fill="none" stroke="#C9A24A" stroke-width="3"/><rect x="120" y="22" width="96" height="88" fill="#EAD9B5"/><rect x="132" y="34" width="72" height="64" fill="#D8C49C"/><rect x="144" y="46" width="48" height="40" fill="#3B3428"/><circle cx="160" cy="66" r="7" fill="#C9A24A"/><circle cx="178" cy="66" r="7" fill="#C9A24A"/><path d="M28,24 l10,6 l-10,2z M90,30 l12,4 l-10,4z" fill="#4B4D70"/></svg>''',
"Kalabalık Origami": '''<svg viewBox="0 0 240 130" width="100%" height="130"><rect width="240" height="130" fill="#B49E7C"/><ellipse cx="120" cy="70" rx="60" ry="30" fill="#CDB892"/><g fill="#3A3633"><path d="M10,40 l20,-24 l8,20 l14,-8 l-6,30z"/><path d="M190,30 l18,-20 l6,22 l16,-6 l-10,28z"/><path d="M20,110 l16,-30 l12,18 l14,-10 l-4,30z"/><path d="M180,118 l14,-32 l14,16 l12,-6 l-2,26z"/></g><g fill="#8E3B3B"><path d="M60,20 l14,-16 l6,18 l12,-4 l-8,22z"/><path d="M150,104 l12,-26 l10,14 l12,-4 l-4,22z"/><path d="M84,120 l10,-24 l10,14 l10,-6 l-2,20z"/></g><path d="M110,64 L130,62 L132,78 L112,80Z" fill="#3E8FD1"/></svg>''',
}


def char_card(c):
    svg = build(c).replace('width="260" height="500"', 'class="char"')
    return f'''<div class="card char-card">
  <div class="stage">{svg}</div>
  <div class="cname">{html.escape(c["name"])}</div>
  <div class="crole">{html.escape(c["role"])}</div>
  <div class="cbias">{BIAS[c["bias"]]}</div>
</div>'''


def palette_html():
    return "".join(f'<div class="sw"><div class="chip" style="background:{h}"></div><b>{n}</b><code>{h}</code><span>{d}</span></div>' for n, h, d in PALETTE)


def moods_html():
    return "".join(f'<div class="card mood"><div class="mood-img">{SCENES[n]}</div><b>{n}</b><em>{t}</em><p>{d}</p></div>' for n, t, bg, d in MOODS)


def phone_mock():
    nehir = next(c for c in CHARACTERS if c["id"] == "nehir")
    svg = build(nehir).replace('width="260" height="500"', 'class="phone-char"')
    stats = [("Zeka", 62, "#3E5C76"), ("Sosyallik", 74, "#B8674A"), ("Sağlık", 58, "#4E8C88"), ("Ruh", 66, "#6E5A8A")]
    bars = "".join(f'<div class="strip"><span>{n}</span><div class="track"><div class="fill" style="width:{v}%;background:{c}"></div></div><b>{v}</b></div>' for n, v, c in stats)
    return f'''<div class="phone">
  <div class="phone-top">
    <div class="roads"></div>
    {svg}
    <div class="bubble">Günaydın! Bu hafta karne günü.<br>Annen şimdiden heyecanlı.</div>
    <div class="who">Nehir · 12 yaşında · Ortaokul</div>
  </div>
  <div class="phone-body">
    <div class="strips">{bars}</div>
    <div class="event torn">
      <div class="etitle">Karne Günü</div>
      <div class="edesc">Karnen çantanda. Eve giden yol hiç bu kadar uzun gelmemişti.</div>
      <div class="opt"><i>1</i> Karneyi babana göster <small>%52</small></div>
      <div class="opt"><i>2</i> Önce annene göster</div>
    </div>
    <div class="week-btn">Haftayı Geç  ▸</div>
  </div>
  <div class="tabbar"><span class="on">Hayat</span><span>Plan</span><span>İlişkiler</span><span>Ülke</span><span>Menü</span></div>
</div>'''


CSS = r'''
:root{--navy:#2E3B55;--cream:#EAD9B5;--card:#F4EAD3;--ink:#2B2622;--rust:#B8674A;--mustard:#D2A03A;--teal:#4E8C88}
*{box-sizing:border-box}
body{margin:0;font-family:"Nunito","Segoe UI",system-ui,sans-serif;color:var(--ink);
 background:var(--navy) url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='180' height='180'%3E%3Cfilter id='n'%3E%3CfeTurbulence type='fractalNoise' baseFrequency='.9' numOctaves='3'/%3E%3C/filter%3E%3Crect width='100%25' height='100%25' filter='url(%23n)' opacity='.13'/%3E%3C/svg%3E")}
.wrap{max-width:1180px;margin:0 auto;padding:40px 24px 80px}
h1{font-size:44px;color:var(--cream);margin:0;letter-spacing:1px}
.sub{color:#C9C2B0;margin:6px 0 36px;font-size:17px}
h2{color:var(--cream);font-size:24px;margin:52px 0 6px;display:flex;gap:10px;align-items:center}
h2:before{content:"";width:22px;height:22px;background:var(--mustard);clip-path:polygon(0 0,100% 0,0 100%);box-shadow:3px 3px 0 #0003}
.lead{color:#D8D0BE;max-width:820px;line-height:1.6;margin:0 0 18px}
.card{background:var(--card);border-radius:3px;box-shadow:4px 5px 0 #00000038,0 0 0 1px #0000000d inset;position:relative}
.card:after{content:"";position:absolute;right:0;top:0;width:26px;height:26px;pointer-events:none;
 background:linear-gradient(225deg,var(--navy) 0 50%,#D8C9A8 50% 100%);box-shadow:-2px 2px 2px #0002}
.pillars{display:grid;grid-template-columns:repeat(3,1fr);gap:18px}
.pillars .card{padding:18px 20px}
.pillars b{display:block;font-size:17px;margin-bottom:6px;color:#7A3B2A}
.pillars p{margin:0;line-height:1.5;font-size:14.5px}
.palette{display:grid;grid-template-columns:repeat(5,1fr);gap:14px}
.sw{background:var(--card);padding:10px;box-shadow:3px 4px 0 #0003;font-size:13px;display:flex;flex-direction:column;gap:3px}
.chip{height:62px;margin-bottom:6px;clip-path:polygon(0 0,100% 0,100% 78%,82% 100%,0 100%)}
.sw code{color:#7A5636}.sw span{color:#5a5248;line-height:1.35}
.chars{display:grid;grid-template-columns:repeat(5,1fr);gap:16px}
.char-card{padding:12px 10px 14px;text-align:center}
.stage{background:linear-gradient(#3B4A68,#2E3B55 86%,#E3CFA6 86%);border-radius:2px;height:300px;display:flex;align-items:flex-end;justify-content:center;overflow:hidden}
.char{height:292px;width:auto;max-width:100%;margin-bottom:4px}
.cname{font-weight:800;font-size:19px;margin-top:10px}.crole{color:#7A3B2A;font-size:14px}
.cbias{display:inline-block;margin-top:6px;font-size:12px;background:#2E3B55;color:var(--cream);padding:2px 8px}
.rowlabel{color:var(--cream);font-weight:700;margin:16px 0 8px;letter-spacing:2px;font-size:13px;opacity:.8}
.moods{display:grid;grid-template-columns:repeat(4,1fr);gap:16px}
.mood{padding:10px 12px 14px;font-size:14px}.mood b{display:block;font-size:16px;margin-top:10px}
.mood em{color:#7A3B2A;font-size:12.5px;font-style:normal}.mood p{margin:6px 0 0;line-height:1.45}
.mood-img{height:130px;overflow:hidden;clip-path:polygon(0 0,100% 0,100% 88%,92% 100%,60% 94%,30% 100%,0 92%)}
.ui-grid{display:grid;grid-template-columns:400px 1fr;gap:34px;align-items:start}
.phone{width:390px;height:780px;border-radius:38px;background:#1a1f2b;padding:12px;box-shadow:0 20px 50px #0007;display:flex;flex-direction:column;overflow:hidden}
.phone>div{background:var(--card)}
.phone-top{position:relative;height:300px;border-radius:28px 28px 0 0;background:var(--navy)!important;overflow:hidden}
.roads{position:absolute;left:-20%;right:-20%;bottom:-30px;height:120px;background:var(--cream);transform:skewY(-6deg);box-shadow:0 -6px 0 #D6D2C8}
.phone-char{position:absolute;left:28px;bottom:18px;height:230px}
.bubble{position:absolute;right:16px;top:58px;width:180px;background:var(--card);padding:12px 14px;font-size:14px;line-height:1.4;box-shadow:3px 4px 0 #0004;clip-path:polygon(0 0,100% 0,100% 100%,22% 100%,8% 116%,10% 100%,0 100%)}
.who{position:absolute;left:16px;top:16px;color:var(--cream);font-weight:700;font-size:14px}
.phone-body{flex:1;padding:14px;display:flex;flex-direction:column;gap:12px;background:#E9DDBF!important}
.strips{display:grid;grid-template-columns:1fr 1fr;gap:6px 12px}
.strip{display:grid;grid-template-columns:62px 1fr 22px;align-items:center;font-size:12px;gap:6px}
.track{height:10px;background:#D6D2C8;box-shadow:1px 2px 0 #0002}.fill{height:100%}
.event{background:var(--card);padding:14px;box-shadow:3px 4px 0 #0003}
.torn{clip-path:polygon(0 0,100% 0,100% 94%,94% 100%,86% 95%,76% 100%,64% 96%,52% 100%,40% 95%,28% 100%,16% 96%,6% 100%,0 95%)}
.etitle{font-weight:800;font-size:19px;color:#7A3B2A}.edesc{font-size:14px;margin:6px 0 10px;line-height:1.4}
.opt{background:#EFE3C6;margin:6px 0;padding:10px;font-size:14px;box-shadow:2px 3px 0 #0003;display:flex;gap:8px;align-items:center}
.opt i{font-style:normal;background:var(--navy);color:var(--cream);width:22px;height:22px;display:grid;place-items:center;font-size:12px}
.opt small{margin-left:auto;color:var(--teal);font-weight:700}
.week-btn{margin-top:auto;background:var(--mustard);text-align:center;padding:14px;font-weight:800;box-shadow:3px 4px 0 #0004}
.tabbar{display:flex;justify-content:space-around;padding:12px 6px 16px;border-radius:0 0 28px 28px;font-size:12.5px;background:#D6D2C8!important}
.tabbar .on{font-weight:800;border-bottom:3px solid var(--rust)}
.spec .card{padding:16px 20px;margin-bottom:14px;font-size:14.5px;line-height:1.55}
.spec b{color:#7A3B2A}
.spec ul{margin:6px 0 0;padding-left:18px}
table{border-collapse:collapse;width:100%;font-size:14px}
td,th{padding:8px 10px;border-bottom:1px solid #0001;text-align:left;vertical-align:top}
th{color:#7A3B2A}
@media(max-width:900px){.pillars,.palette,.chars,.moods,.ui-grid{grid-template-columns:1fr 1fr}.phone{transform:scale(.8);transform-origin:top left}}
'''

DOC = f'''<!doctype html><html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Zargonya — Sanat Tasarımı</title><style>{CSS}</style></head><body><div class="wrap">
<h1>ZARGONYA — Sanat Tasarımı v0.2</h1>
<div class="sub">v0.2 · Kağıttan Bir Hayat · Kağıt kesik + origami diorama tarzı · Mobil (Android/iOS) ve Web</div>

<h2>Görsel İlkeler</h2>
<p class="lead">Referans görsellerin ortak dili: gerçek kağıt dokusu, fiziksel ışık ve gölge, katmanlı derinlik ve sınırları çizen yırtık kenarlar. Konular hicivli ve sembolik: iki tarafa bölünmüş haritalar, kalabalığın ortasındaki tek mavi kağıt, altın çemberler. Zargonya'nın satirik hayat simülasyonu bu dille anlatılacak.</p>
<div class="pillars">
 <div class="card"><b>1 · Her şey kağıt</b><p>Düz renk yok. Her yüzeyde lif dokusu, her parçada 3–5 px yumuşak gölge, köşelerde açık–koyu kırım yüzü. Butona basınca gölge küçülür, kağıt bastırılmış gibi görünür.</p></div>
 <div class="card"><b>2 · Geometrik figürler</b><p>Karakterler origami gibi katlanmış kağıttan: her parçanın ışık alan ve gölgede kalan yüzü var, kafa altıgen, burun tek bir kat çizgisi. Oranlar ince ve yetişkin; yuvarlak, şirin hatlar yok.</p></div>
 <div class="card"><b>3 · Yırtık = karar</b><p>Kartlar, seçimler ve bölümler yırtık kenarla ayrılır. Önemli kararlarda ekran ortadan yırtılıp iki seçeneğin dünyası yan yana gösterilir (2. ve 3. referans).</p></div>
 <div class="card"><b>4 · Dünya ülkeyle değişir</b><p>Arka plan diorama, Zargonya değişkenlerine göre renk değiştirir. Ekonomi iyiyken pastel ve canlı, krizde gri ve buruşuk. Oyuncu ülkenin halini sayıya bakmadan hisseder.</p></div>
 <div class="card"><b>5 · Oyuncu mavi kağıttır</b><p>Kâğıt Mavisi yalnızca oyuncuya ait vurgu rengidir: seçili seçenek, oyuncunun izi, haritadaki konumu (5. referans).</p></div>
 <div class="card"><b>6 · Katlanarak geçiş</b><p>Ekran geçişleri sayfa çevirme ve katlanma animasyonuyla yapılır. Yeni olay katlı bir kağıt olarak gelir ve açılır. Yıl dönümünde gazete katlanır.</p></div>
</div>

<h2>Renk Paleti</h2>
<p class="lead">Mat, toprak tonlu karton renkleri ve tek bir parlak vurgu (Kâğıt Mavisi). Hiçbir renk tam doygun değil; hepsi boyanmış karton gibi.</p>
<div class="palette">{palette_html()}</div>

<h2>Karakterler · 5 Kadın, 5 Erkek</h2>
<p class="lead">Oyunun başında 10 karakterden biri seçilir. Her birinin küçük bir başlangıç eğilimi ve kendine ait renk takımı var. Kıyafet kenarları yırtık kağıt; yırtığın altından kağıdın beyaz özü görünür. Parçalar SVG olarak üretiliyor (<code>design/art/characters/</code>). Godot'da doğrudan kullanılabilir; ifade (mutlu/üzgün/yorgun) ve yaşa göre boy değişimi kodla verilecek.</p>
<div class="rowlabel">KADIN</div>
<div class="chars">{"".join(char_card(c) for c in CHARACTERS if c["gender"]=="female")}</div>
<div class="rowlabel">ERKEK</div>
<div class="chars">{"".join(char_card(c) for c in CHARACTERS if c["gender"]=="male")}</div>

<h2>Dünya Halleri (Dinamik Arka Plan)</h2>
<p class="lead">Ana ekranın üst kısmı bir kağıt dioramadır. Dört hal, referans görsellerden türetildi. Geçişler yumuşak: renkler yavaşça solar, kağıt yavaşça buruşur.</p>
<div class="moods">{moods_html()}</div>

<h2>Ana Ekran — Mobil (Dikey)</h2>
<div class="ui-grid">
{phone_mock()}
<div class="spec">
 <div class="card"><b>Karşılama alanı (üst %38)</b><ul>
  <li>Seçilen karakter kağıt dioramanın üstünde durur ve konuşma balonuyla oyuncuyu karşılar.</li>
  <li>Balon metni duruma göre değişir: yaklaşan sınav, düşük ruh hali, borç, doğum günü, seçim.</li>
  <li>Karakterin ifadesi ve duruşu Ruh/Sağlık değerine göre değişir: dik ve gülümseyen, ya da omuzları düşük.</li>
  <li>Yaş evreleri: çocuk (küçük ve iri kafalı), genç, yetişkin. Aynı parçalar farklı oranlarla kullanılır.</li>
 </ul></div>
 <div class="card"><b>Stat şeritleri</b><ul><li>Kağıt şeritler, her stat kendi rengiyle. Değer değişince şerit katlanarak uzar ya da kısalır, yanında +/− damgası çıkar.</li></ul></div>
 <div class="card"><b>Olay kartı</b><ul><li>Krem kart, alt kenarı yırtık. Seçenekler katlanmış kağıt sekmeler olarak dizilir; zar şansı yeşil, maliyet hardal renkte gösterilir.</li><li>Seçince kart ikiye yırtılır ve sonuç alttan açılır.</li></ul></div>
 <div class="card"><b>Alt sekmeler</b><ul><li>Hayat · Plan · İlişkiler · Ülke · Menü. Her sekme ayrı bir kağıt sayfası, aralarında sayfa çevirme geçişi var.</li><li>Masaüstü ve web yatay ekranda mevcut iki kolonlu düzen korunur: solda karakter ve statlar, sağda olaylar.</li></ul></div>
</div>
</div>

<h2>Teknik Uygulama Planı</h2>
<div class="spec"><div class="card"><table>
<tr><th>Konu</th><th>Yaklaşım</th></tr>
<tr><td>Karakter ve UI çizimleri</td><td>Parçalı SVG (vektör). Her ekranda keskin görünür, web paketi küçük kalır, parçalar ayrı ayrı canlandırılabilir (göz kırpma, el sallama).</td></tr>
<tr><td>Kağıt dokusu ve gölge</td><td>Mevcut <code>paper.gdshader</code> genişletilir: lif gürültüsü, kırım çizgisi, katman gölgesi. Godot'nun SVG içe aktarıcısı filtre desteklemediğinden gölgeler geometride.</td></tr>
<tr><td>Dioramalar</td><td>3–4 katmanlı parallax (gök, dağ, şehir, yol). Telefon eğildikçe katmanlar hafifçe kayar.</td></tr>
<tr><td>Ekran düzeni</td><td>Godot <code>Container</code>'ları ile duyarlı düzen: genişlik/yükseklik &lt; 1 ise dikey (mobil), değilse iki kolon. Dokunmatik hedefler en az 48 px.</td></tr>
<tr><td>Platformlar</td><td>Web: tek iş parçacıklı HTML5 export, GitHub Pages'te oynanabilir sayfa ve tanıtım sitesi. Android: APK/AAB. iOS: macOS üzerinde Xcode ile derleme ve Apple geliştirici hesabı gerekir.</td></tr>
<tr><td>Yazı tipi</td><td>Türkçe karakter destekli, yuvarlak hatlı bir sans-serif (ör. Nunito, OFL lisanslı), başlıklarda kalın kesim.</td></tr>
</table></div></div>
</div></body></html>'''

with open(os.path.join(HERE, "sanat_tasarimi.html"), "w") as f:
    f.write(DOC)
print("written")
