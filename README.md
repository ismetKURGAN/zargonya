# Zargonya: Kağıttan Bir Hayat

Kağıt-origami estetiğinde, Zargonya adlı kurgusal bir ülkede bir karakterin
hayatını (7 yaşından ölüme kadar: eğitim, kariyer, emeklilik ve yaşlılık) haftalık simülasyon ve Disco Elysium
tarzı karar/stat mekaniğiyle yönettiğimiz bir yönetim/hayat simülasyonu oyunu. Godot 4 ile
geliştiriliyor.

## Projeyi Çalıştırma
1. Godot 4.7+ ile bu klasördeki `project.godot` dosyasını aç.
2. `F5` ile çalıştır (ana sahne `scenes/Main.tscn`).

> Not: Godot editörü açıkken `project.godot` dışarıdan değiştirilirse editör kapanırken eski halini
> geri yazabilir. Autoload listesinde 6 kayıt olmalı: GameState, EventEngine, Economy, Politics,
> Chronicle, Achievements.

## Oynanış
- **Yeni Hayat**: Cinsiyet (Mehmet/Ayşe) ve zorluk (Rahat / Normal / Zargonya Gerçekleri) seçilerek 7 yaşında başlar.
- **Haftalık plan**: "Akşamlar" ve "Hafta sonu" için ayrı odak (ders, sosyalleş, dinlen, para kazan, sevdiklerine vakit).
- **Haftayı Geçir / Bir şey olana kadar ilerle**: Olaylar kağıt gibi açılan panelde gösterilir;
  zar seçeneklerinde başarı yüzdesi, ücretli seçeneklerde fiyat yazar. Panelin altında **iç ses**
  (statların ve geçmiş kararların konuşması) görünür.
- **Yılbaşı**: Zargonya Gazetesi (enflasyon, ekonomi, politika değişiklikleri, hiciv manşetler).
- **5 yılda bir genel seçim**: Oyun etkisi var; iktidar yıprandıkça kaybedebilir. İktidar değişince
  torpil, sürgün, terfi gibi gecikmeli sonuçlar tetiklenir.
- **Kritik günler ve kağıt şehir haritası**: Sınav, seçim ve hükümet değişimi günleri sabah / öğle / akşam
  diye üç karara bölünür ve ortak bir gün enerjisi harcar. Bu günlerde gideceğin yeri katlanmış kağıt
  bir şehir haritasından seçersin (ev, okul, çarşı, kahvehane, meydan, sahil…). Uzak yerler yol için
  +1 enerji ister; araban varsa istemez, eve dönüş hep bedavadır.
- **Evden Ayrıl / Yatırım Masası** butonları (17 / 16 yaşından itibaren).
- **Ölüm (ya da göç) ile son**: yaşla ve kötü sağlıkla artan yıllık ölüm riski (ortalama ~70-80 yaş, en fazla 105); "Hayat Gazetesi" özeti, unvan ve hayat puanı.
- **Emeklilik ve yaşlılık**: 60 yaşında emeklilik kararı, 65 yaşında zorunlu emeklilik (maaşın %60'ı kadar aylık), yaşa bağlı sağlık kaybı, anne-babanın vefatı ve miras.
- **Hayal ve yıllık hedefler**: 7 yaşında "Büyüyünce ne olacaksın?" sorusuyla bir hayal seçersin (doktor, öğretmen,
  hakim, mühendis, zengin, aile, ünlü); kenar çubuğundaki sarı not adımları gösterir. Her doğum gününde haftalık
  planla ulaşılabilecek küçük bir hedef gelir; tutturursan yıldız ve küçük bir ödül kazanırsın.
- **Kat Bulmacası**: Üçgenlerden oluşan kağıt tahtada bir renk seç, bir bölgeye dokun; bölge o renge katlanır.
  Verilen hamlede bütün kâğıdı tek renk yap. Zeka zarlı kararlarda "zarı at" yerine bulmacayı çözmek seçilebilir
  (çözersen kesin başarı); gazete bulmacası ve okullar arası yarışma gibi olaylar da bulmacaya dayanır. Bölümler
  `tools/bulmaca_uret.py` ile üretilir ve her birinin en kısa çözümü hesaplanıp saklanır (`data/bulmacalar.json`).
- **Kağıt Uçak Yarışı**: Çocuklukta sık çıkan mini oyun. Uçağı katla (sivri burun / geniş kanat), rüzgâra bak,
  açıyı ve gücü doğru anda kilitle; iki atışın en iyisi mahallenin çocuklarıyla yarışır.
- **Animasyonlar**: Olaylar kağıt gibi açılır, kapanınca kağıt uçak olup deftere uçar; zarlı seçimlerde zar döner
  ve mühür basılır; stat değişimleri etiket olarak uçar; haftalar takvim yaprağı gibi kopar; doğum günü konfetisi.
- **Ters torpil**: Bir makama geldiğinde (memur, öğretmen, akademisyen, hekim, hakim, iş yeri sahibi) bu kez
  yakınların senden torpil ister. Araya girersen bağınız güçlenir ama sicilin ve vicdanın yıpranır; kayırdığın
  kişi yıllar sonra yüzünü ağartabilir ya da müfettişi kapına getirebilir. Geri çevirirsen bayram sofraları soğur.
- **Başarımlar**: Hayatlar arası kalıcı (`user://zargonya_achievements.json`), ID'ler Steam'e eşlenebilir.
- **Kayıt**: `user://zargonya_save.json`, sürüm numaralı (`SAVE_VERSION`); eski kayıtlar otomatik taşınır.

## Proje Yapısı
```
scenes/Main.tscn                  # Ana ekran
scripts/ui/Main.gd                # UI akışı, olay paneli, son ekranı
scripts/autoload/GameState.gd     # Tüm kaydedilebilir durum, zorluk, kayıt/migrasyon
scripts/autoload/EventEngine.gd   # Olay yükleme, koşullar, seçim uygulama, sınavlar (LGS/YKS/KPSS)
scripts/autoload/Economy.gd       # Gelir/gider, kredi taksitleri, yatırım getirileri, enflasyon
scripts/autoload/Politics.gd      # Yıllık ülke dalgalanması, seçim, politika değişiklikleri, gazete
scripts/autoload/Chronicle.gd     # Son ekranı, unvan, iç ses, gizli stat ipuçları
scripts/autoload/Achievements.gd  # Kalıcı başarımlar
data/events/*.json                # Olaylar (cocukluk, lise, universite, kariyer, meslek, iliskiler,
                                  #          ekonomi, yasam, ruh, zincirler, genel)
themes/paper_theme.tres           # Kağıt teması (butonlar, paneller)
shaders/paper.gdshader            # Lifli, katlanma izli kağıt arka plan
scripts/minigames/CityMap.gd      # Kağıt şehir haritası: yerler, mesafe, yol enerjisi
scripts/ui/CityMapView.gd         # Haritanın çizimi ve dokunma
scripts/ui/TornPaper.gd           # Yırtık kağıt yaprağı (kulak kıvrığı, defter çizgisi, numara bandı)
scripts/ui/PaperBar.gd            # Katlanan kağıt şerit gösterge
scripts/ui/FoldLine.gd            # Origami kat çizgisi (ayraç)
scripts/ui/OrigamiDeco.gd         # Turna / kayık / uçak süsleri
tools/simulate.gd                 # Denge botu (headless)
tools/test_*.gd                   # Headless testler (CI her PR'da çalıştırır)
design/                           # Tasarım notları
```
Yeni bir olay dosyası eklerken `EventEngine.EVENT_FILES` listesine de ekle. Dışa aktarırken
(export) `*.json` dosyalarını "non-resource" filtresine eklemeyi ve `tools/` klasörünü hariç tutmayı unutma.

## Denge Botu
Yüzlerce hayatı rastgele kararlarla oynayıp rapor basar (başarımlara/kayıtlara dokunmaz):
```
godot --headless --path . -s res://tools/simulate.gd -- 200 normal
```
Rapor: ortalama statlar, reel servet, borçlu/işli/evli oranları, unvan dağılımı, en sık bayraklar
ve olaylar, hiç tetiklenmeyen olaylar.

## Olay Sistemi Özeti
Her olay bir `type` taşır:
- **milestone**: Belirli bir yaşta (`trigger_age`) bir kez tetiklenir (ör. okula başlama,
  8. sınıfta sınav sistemi değişimi).
- **decision**: milestone gibi yaşa bağlı tetiklenir ama genelde birden fazla anlamlı seçenek
  sunar (ör. LGS stratejisi, kariyer yolu seçimi).
- **random**: Belirli yaş/`life_stage` koşulları sağlandığında her hafta düşük olasılıkla
  (`probability`) tetiklenmeyi dener (ör. "sınav günü şoku", "ailede beklenmedik gider").
- **scheduled**: Doğrudan tetiklenmez; bir `choices[].schedule = {weeks, event_id}` alanıyla
  ileri bir haftaya programlanır (ör. akademisyenlik kısayolunun 10 yıl sonraki sonucu).

Ek alanlar:
- **`conditions`**: `min_age`, `max_age`, `stage`, `stages`, `gender`, `exam_system`,
  `min`/`max` (stat eşikleri), `flags_all`/`flags_none` (geçmiş kararların izleri).
- **`choices[].requires`**: Aynı koşul formatı; sağlanmazsa seçenek `[KİLİTLİ]` görünür.
- **`choices[].check`**: Disco Elysium tarzı zar: `{stat, difficulty, success, fail}`; butonda % gösterilir.
- **`set_flags` / `clear_flags`**: Kalıcı izler bırakır, ileride olayları açar/kapatır.
- **`exam`**: `"lgs"` / `"yks"` — puanı zeka, şans, sağlık, bayraklar (dershane, sınav şoku,
  lise kalitesi) ve yeni sınav sisteminde sosyallik cezası ile hesaplar.
- **`critical_day`**: `{title, energy, yer, sabah: {description, choices}, aksam: {...}}` — olayı kritik güne çevirir;
  asıl olay öğleye düşer ve bitince oyuncu `yer`e (ör. `okul`) geçmiş sayılır. Seçeneklerde `enerji` gün enerjisinden düşer.
- **`choices[].yer`**: Kritik gün seçeneğinin haritadaki yeri (`CityMap.PLACES`: `ev`, `okul`, `kutuphane`, `konak`,
  `kahve`, `carsi`, `park`, `hastane`, `meydan`, `sahil`). Bir aşamada en az bir seçeneğin `yer`i varsa harita açılır;
  `yer`i olmayan seçenekler haritanın altında düğme olarak kalır.
- **`cooldown_weeks`**: Rastgele olayın tekrar gelmesi için beklenecek hafta (varsayılan 26).
- **Ekonomi**: `cost` (₺, yetmezse seçenek kilitli), `effects.para`, `set_job {title, salary}`,
  `quit_job`, `salary_raise` (%), `rent_increase`, `set_living` (`aile|yurt|ev|ortak_ev`).
  Tüm tutarlar `price_index` (enflasyon) ile ölçeklenir.
- **İlişkiler**: `effects["rel:anne"]`, `add_rel {id, type, bond}`, `remove_rel`, `set_rel_type`;
  koşullarda `has_rel`, `no_rel`, `min/max {"rel:partner": 60}`; zar statı olarak `"rel:baba"`.
  Metinlerde `{partner}`, `{kardes}`, `{arkadas}` isimle değiştirilir.
- **Ters torpil**: Olayda `"isteyen": true` varsa torpil isteyen bir yakın atanır; metinlerde `{isteyen}` ve `{makam}`,
  etkilerde/zarlarda `"rel:isteyen"` kullanılır. Koşullar: `makam` (true/false), `makams` (`daire|okul|akademi|hastane|adliye|isyeri`),
  `min_makam_weeks`, `min/max {"kayirma": n, "reddetme": n}`. Sonuçlar: `kayir: n`, `reddet: n`;
  `schedule {…, "isteyen": true}` sonuç olayını aynı yakınla zamanlar (o kişi hayatından çıktıysa olay düşer).
- **Diğer koşullar**: `living`, `livings`, `not_living`, `has_job`, `flags_any`, `has_asset`, `no_asset`.
- **Yeni sonuç alanları**: `cost_policy` (politikayla değişen fiyat, ör. bedelli), `add_loan {name, weekly, weeks}`,
  `set_asset {ev|araba}`, `invest {altin|doviz|borsa|kripto: tutar}`, `sell_all`, `exam: "kpss"`.
- **`voices`**: Olaya özel iç ses satırları: `[{"if_flag": ..., "if": {koşul}, "text": ...}]`.
- **`type: "manual"`**: Otomatik tetiklenmez, UI butonuyla açılır (Evden Ayrıl, Yatırım Masası).
- **`type: "synthetic"`**: Kodda üretilen olaylar (gazete, seçim, başarım listesi).

Her `choices[].effects` sözlüğü, `GameState.stats`, `GameState.hidden_stats` veya
`GameState.zargonya` anahtarlarından birini değiştirir; `EventEngine.apply_choice()` hedefi
otomatik bulur. Detaylar için `design/stats_matrix.md`.

## Sırada Ne Var
- **İçerik**: Daha fazla kariyer dalı (özel sektörde terfi basamakları, serbest meslek), ülke
  değişkenlerinin (ekonomi, işsizlik, eğitim kalitesi) olaylara daha çok geri beslenmesi.
- **Ses**: Oyunda henüz ses ve müzik yok.
- **Steam hazırlığı**: GodotSteam entegrasyonu, playtest / dengeleme, mağaza varlıkları.

## Web sürümü
Oyun tarayıcıda **https://zargonya.bytno.com** adresinde yayınlanır.

- `main`'e her birleştirmede "Web sürümü" iş akışı testleri çalıştırır, HTML5 çıktısını alır ve sunucuya yükler.
- Yükleme, yalnızca `/var/www/zargonya` klasörüne rsync yapabilen kısıtlı `zargonya` hesabıyla yapılır
  (`DEPLOY_KEY` gizli değişkeni; açık anahtarı `deploy/zargonya_deploy.pub`). Kabuk açamaz, başka dosyaya dokunamaz.
- Sunucu bir kez `deploy/sunucu-kurulum.sh` ile hazırlanır ("Sunucu kurulumu" iş akışı): nginx sitesi, Let's Encrypt
  sertifikası (otomatik yenilenir), yayın hesabı. Betik nginx dışında bir web sunucusu görürse hiçbir şeyi değiştirmeden durur.

## Testler
`tools/test_*.gd` dosyaları headless çalışır ve CI'da her PR'da koşar:

```bash
for t in tools/test_*.gd; do godot --headless --path . -s res://$t; done
```

- `test_olay_verisi.gd` olay JSON'larını denetler (olmayan olaya zamanlama, tanınmayan etki / koşul anahtarı,
  haritada olmayan yer, korumasız `{isim}` yer tutucusu).
- `test_arayuz.gd` ana sahneyi açıp rastgele tıklayarak birkaç hayat oynar; mini oyunlar dahil
  çıkışsız kalan ekranı yakalar.
