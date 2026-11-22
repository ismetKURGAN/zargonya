extends Node

## Zargonya siyaseti: yıllık dalgalanma, 5 yılda bir genel seçim, "sistem yine değişti" politikaları
## ve yılbaşında çıkan Zargonya Gazetesi.

const ELECTION_INTERVAL_YEARS := 5
const POLITICAL_SIDE_THRESHOLD := 20 # Bu eğilimin ötesindeki memurlar iktidar değişiminde hedef olur.
const EXAM_SYSTEMS := ["eski", "yeni", "karma"]
const EXAM_SYSTEM_NAMES := { "eski": "klasik test", "yeni": "sosyal puanlı", "karma": "karma (test + proje)" }

const FLAVOR_HEADLINES := [
	"Zargonya Milli Takımı yine son dakikada elendi.",
	"Uzmanlar: 'Kriz yok, sadece fiyatlar artıyor.'",
	"Köprü ve otoyol garantileri için yine ödeme yapıldı.",
	"Yeni bir 'dev proje'nin temeli atıldı; açılış seçimden önce, bitiş seçimden sonra.",
	"Beyin göçü rekor kırdı: Gençlerin %60'ı yurt dışına gitmek istiyor.",
	"Sınav sorularında hata: Binlerce öğrenci mağdur.",
	"Yerli otomobilin seri üretimi yine ertelendi.",
	"Asgari ücrete ara zam tartışması alevlendi.",
	"Kiralar son bir yılda ikiye katlandı.",
	"Zargonya'da çay fiyatlarına zam: 'Vatandaş bir bardak az içsin' önerisi tepki çekti.",
	"Ünlü sunucu: 'Ben de zamanında asgari ücretle geçindim.'",
	"Yeni üniversiteler açıldı; bazılarının henüz binası, bazılarının öğrencisi yok.",
]

var _rng := RandomNumberGenerator.new()
## Gazetenin köşeleri (data/gazete.json): manşet, hava, burç, küçük ilan, spor, köşe yazısı ve
## oyuncunun geçen yılından haberler. Aynı yazı art arda yıllarda tekrarlanmasın diye son kullanılanlar tutulur.
var gazete: Dictionary = {}
var _recent: Array = []


const ELECTION_DAY := {
	"title": "Seçim Günü",
	"energy": 3,
	"yer": "okul",
	"sabah": {
		"description": "Seçim sabahı. Okulların önünde kuyruk, kahvehanelerde fısıltı. Evde kahvaltı sofrası bile siyasi; zeytinler iki gruba ayrılmış.",
		"choices": [
			{ "text": "Erkenden sandığa git, kuyruğa girmeden", "yer": "okul", "enerji": 1, "effects": { "ruh": 1 } },
			{ "text": "Kahvaltıda ailenle siyaset tartış, peyniri paylaşma", "yer": "ev", "enerji": 1, "effects": { "sosyallik": 1, "rel:baba": -2 } },
			{ "text": "Sandıktan önce mitinge git, kalabalığa karış", "yer": "meydan", "enerji": 2, "requires": { "min_age": 16 },
				"set_flags": ["gun_miting"], "effects": { "sosyallik": 2, "saglik": -1 },
				"check": { "stat": "sans", "difficulty": 35,
					"success": { "text": "Polis kalabalığı dağıttı; biber gazından gözlerin yandı, adın tutanağa geçti.", "effects": { "ruh": 2 } },
					"fail": { "text": "Polis kalabalığı dağıttı; biber gazından gözlerin yandı, adın tutanağa geçti.", "effects": { "saglik": -3, "sicil": -2 } } } },
			{ "text": "Kahvehanede sabah gazetelerini karıştır, nabız yokla", "yer": "kahve", "enerji": 1, "requires": { "min_age": 16 },
				"baglanti": 1, "effects": { "sosyallik": 1 } },
			{ "text": "Uyu, öğleden sonra bakarsın", "yer": "ev" },
		],
	},
	"aksam": {
		"description": "Sandıklar kapandı. Sonuçlar ekranlarda akarken sokaktan korna sesleri geliyor; iki taraf da kazandığını söylüyor.",
		"choices": [
			{ "text": "Sonuç gecesi meydana çık", "yer": "meydan", "enerji": 2, "effects": { "sosyallik": 3, "ruh": 2, "sicil": -2 } },
			{ "text": "Sosyal medyada sert bir yorum yaz", "yer": "ev", "enerji": 1, "check": { "stat": "sans", "difficulty": 50,
				"success": { "text": "Paylaşımının ekran görüntüsü alındı; bir yerlere not edildin.", "effects": { "itibar": 2 } },
				"fail": { "text": "Paylaşımının ekran görüntüsü alındı; bir yerlere not edildin.", "effects": { "sicil": -5 } } } },
			{ "text": "Kahvehanede sonuçları kalabalıkla izle", "yer": "kahve", "enerji": 1,
				"baglanti": 1, "effects": { "sosyallik": 2, "ruh": 1 } },
			{ "text": "Sahile in, telefonu kapat; sonucu yarın öğrenirsin", "yer": "sahil", "enerji": 1, "effects": { "ruh": 3 } },
			{ "text": "Ekran başında sonuçları izle, yüzde yüz açılana kadar", "yer": "ev" },
		],
	},
}

## Sandık sayımında yapılan hilenin seçim puanına etkisi (bir sonraki seçimde kullanılır).
var count_shift := 0.0


func _ready() -> void:
	_rng.randomize()
	if FileAccess.file_exists("res://data/gazete.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("res://data/gazete.json"))
		if d is Dictionary:
			gazete = d
	if not gazete.has("manset"):
		gazete["manset"] = FLAVOR_HEADLINES


## Bir köşeden, yakın zamanda çıkmamış bir yazı seç.
func _pick(section: String) -> String:
	var pool: Array = gazete.get(section, [])
	if pool.is_empty():
		return ""
	var fresh: Array = pool.filter(func(t): return not _recent.has(t))
	if fresh.is_empty():
		fresh = pool
	var t: String = fresh[_rng.randi() % fresh.size()]
	_recent.append(t)
	if _recent.size() > 40:
		_recent.pop_front()
	return t


## Yıllık ülke dalgalanması. Gazete manşetlerini döndürür.
func yearly(inflation: float) -> Array:
	var s := GameState
	var headlines: Array = []
	var eco_before := s.get_value("ekonomi")
	s.ruling_party_years += 1
	s.modify_zargonya("ekonomi", _rng.randi_range(-7, 5) + int(round((52 - eco_before) / 8.0)))
	s.modify_zargonya("siyasi_iklim", _rng.randi_range(-5, 5) - (1 if s.ruling_party_years > 12 else 0))
	s.modify_zargonya("egitim_kalitesi", _rng.randi_range(-4, 2))
	var eco := s.get_value("ekonomi")
	s.modify_zargonya("issizlik", 2 if eco < 45 else -2)

	headlines.append("Yıllık enflasyon %%%d olarak açıklandı. %s" % [
		int(inflation * 100), "Vatandaş: 'Market fişi başka söylüyor.'" if inflation > 0.15 else "Hükümet 'başarı' diye niteledi."
	])
	if eco < eco_before - 3:
		headlines.append("Ekonomide daralma: İşten çıkarmalar hızlandı.")
	elif eco > eco_before + 2:
		headlines.append("Büyüme rakamları beklentinin üzerinde geldi.")
	if s.get_value("issizlik") > 60:
		headlines.append("Genç işsizliği tarihi zirvede.")
	var weeks_left := s.next_election_week - s.current_week
	if s.get_value("siyasi_iklim") < 30 and weeks_left > GameState.WEEKS_PER_YEAR * 1.5 and _rng.randf() < 0.25:
		s.next_election_week = s.current_week + 26
		weeks_left = 26
		headlines.append("Koalisyon çöktü, hükümet krizi! Meclis erken seçim kararı aldı: sandık 6 ay sonra.")
	if weeks_left <= GameState.WEEKS_PER_YEAR:
		var climate := s.get_value("siyasi_iklim")
		headlines.append("Seçim anketleri: " + ("iktidar rahat önde." if climate >= 55 else ("başa baş, kararsızlar belirleyecek." if climate >= 40 else "iktidar ilk kez açık ara geride!")))
	if _rng.randf() < 0.3:
		headlines.append(apply_random_policy())
	headlines.append(_pick("manset"))
	if _rng.randf() < 0.5:
		headlines.append(_pick("manset"))
	return headlines


const MASTHEADS := ["ZARGONYA GAZETESİ", "ZARGONYA POSTASI", "SABAH KÂĞIDI", "MAHALLE BÜLTENİ", "KATLANMIŞ HABER"]
const SECTIONS := [["hava", "HAVA DURUMU"], ["burc", "YILDIZNAME"], ["ilan", "KÜÇÜK İLANLAR"], ["spor", "SPOR"], ["kose", "KÖŞE YAZISI"]]


func build_newspaper(headlines: Array) -> Dictionary:
	var lines: Array = []
	var age := GameState.get_age()
	lines.append("Sayı %d · Fiyatı %s (geçen yıl daha ucuzdu)" % [1923 + GameState.current_week / GameState.WEEKS_PER_YEAR, GameState.zl(GameState.scaled(5))])
	lines.append("")
	for h in headlines:
		lines.append("• " + String(h))
	# Oyuncunun geçen yılından haberler: yeni kazanılan izler
	var personal := _personal_news()
	if not personal.is_empty():
		lines.append("")
		for p in personal:
			lines.append("★ " + p)
	# Her sayıda iki farklı köşe
	var secs: Array = SECTIONS.duplicate()
	for i in range(2):
		if secs.is_empty():
			break
		var sec: Array = secs.pop_at(_rng.randi() % secs.size())
		var text := _pick(sec[0])
		if text != "":
			lines.append("")
			lines.append("— %s — %s" % [sec[1], text])
	var mine := year_review()
	if mine != "":
		lines.append("")
		lines.append(mine)
	return {
		"id": "gazete",
		"type": "synthetic",
		"title": "%s — %d yaşına bastığın yıl" % [MASTHEADS[(age / 3) % MASTHEADS.size()] if age > 7 else MASTHEADS[0], age],
		"description": "\n".join(lines),
		"choices": [{ "text": "Gazeteyi katla, hayatına dön" }],
	}


## Geçen gazeteden bu yana kazanılan izlerden (bayraklar) kişisel haberler.
func _personal_news() -> Array:
	var s := GameState
	var stories: Dictionary = gazete.get("kisisel", {})
	var before: Array = s.year_snapshot.get("flags", [])
	var out: Array = []
	for f in stories.keys():
		if s.flags.has(f) and not before.has(f):
			out.append(EventEngine.format_text(String(stories[f]).replace("{ad}", s.character_name)))
	return out.slice(0, 2)


## Gazetenin arka sayfası: senin geçen yılın. Statlardaki değişim, para ve en büyük kayıp/kazanç.
## Böylece oyuncu bir yılda ne yaptığının hesabını görür.
func year_review() -> String:
	var s := GameState
	var snap: Dictionary = s.year_snapshot
	var now := {}
	for k in ["zeka", "sosyallik", "saglik", "ruh"]:
		now[k] = s.get_value(k)
	now["money_real"] = int(s.money / maxf(0.01, s.price_index))
	now["flags"] = s.flags.duplicate()
	s.year_snapshot = now
	if snap.is_empty():
		return ""
	var parts: Array = []
	var best := ""
	var worst := ""
	var best_d := 0
	var worst_d := 0
	for k in ["zeka", "sosyallik", "saglik", "ruh"]:
		var d := int(now[k]) - int(snap.get(k, now[k]))
		if d != 0:
			parts.append("%s %+d" % [s.STAT_LABELS.get(k, k), d])
		if d > best_d:
			best_d = d
			best = k
		if d < worst_d:
			worst_d = d
			worst = k
	var md := int(now["money_real"]) - int(snap.get("money_real", now["money_real"]))
	var line := "SENİN YILIN: " + (", ".join(parts) if not parts.is_empty() else "statların yerinde saydı")
	line += ". Birikimin (bugünün parasıyla) %s." % ("arttı" if md > 0 else ("eridi" if md < 0 else "aynı kaldı"))
	if worst_d <= -6:
		line += " " + String(WORST_TIPS.get(worst, ""))
	elif best_d >= 6:
		line += " %s yılın yıldızıydı." % s.STAT_LABELS.get(best, best)
	return line


const WORST_TIPS := {
	"zeka": "Zekan geriledi: haftalık plana ders/okuma koymadan körelir.",
	"sosyallik": "Çevren daraldı: insanlarla vakit geçirmeyince sosyallik erir.",
	"saglik": "Sağlığın düştü: haftalık plana Dinlen/spor eklemeyi düşün.",
	"ruh": "Ruhun yoruldu: dinlenmek, sevdiklerin ve hobiler iyi gelir.",
}


func is_election_due() -> bool:
	return GameState.current_week >= GameState.next_election_week


func build_election_event() -> Dictionary:
	var s := GameState
	var ev := {
		"id": "genel_secim",
		"type": "synthetic",
		"title": "Genel Seçim",
		"description": "Zargonya sandık başında. İktidar %d yıldır görevde. Anketler %s.\nHer seçim 'hayati önemde' ve bu sefer gerçekten öyle görünüyor." % [
			s.ruling_party_years, "başa baş" if s.get_value("siyasi_iklim") < 50 else "iktidarın önde olduğunu"
		],
		"choices": [
			{ "text": "İktidara oy ver", "requires": { "min_age": 18 }, "vote": "iktidar", "effects": { "siyasi_egilim": 10 } },
			{ "text": "Muhalefete oy ver", "requires": { "min_age": 18 }, "vote": "muhalefet", "effects": { "siyasi_egilim": -10 } },
			{ "text": "Sandık görevlisi ol, oyları say, çay iç", "requires": { "min_age": 18 }, "vote": "yok", "count": true, "effects": { "itibar": 2, "saglik": -2 } },
			{ "text": "Sonuçları televizyondan izle, kanalları değiştir", "vote": "yok" },
		],
	}
	if s.get_age() >= 16:
		ev["critical_day"] = ELECTION_DAY
	return ev


## Seçim sonucunu hesaplar. İktidar yıprandıkça kaybetme olasılığı artar.
func run_election(vote: String) -> String:
	var s := GameState
	var score := s.get_value("siyasi_iklim") + _rng.randf_range(-15.0, 15.0) - maxf(0.0, s.ruling_party_years - 12) * 0.5
	if vote == "iktidar":
		score += 3
	elif vote == "muhalefet":
		score -= 3
	if s.flags.has("gun_miting"):
		score += 1.5 if s.get_value("siyasi_egilim") >= 0 else -1.5
	score += count_shift
	count_shift = 0.0
	s.next_election_week = s.current_week + GameState.WEEKS_PER_YEAR * ELECTION_INTERVAL_YEARS

	if score >= 36:
		s.modify_zargonya("siyasi_iklim", 5)
		return "SONUÇ: İktidar %d. yılına devam ediyor." % s.ruling_party_years

	s.government_changes += 1
	s.ruling_party_years = 0
	s.zargonya["siyasi_iklim"] = 65
	s.add_flag("hukumet_degisti")
	var text := "SONUÇ: İktidar değişti! Bürokraside büyük 'temizlik' başlayacağı konuşuluyor. "
	text += apply_random_policy() + " "

	text += _family_regime_shock() + " "
	text += _purge_torpilli_memur() + " "
	text += _seize_ihale_mali() + " "

	if s.flags.has("torpilli_akademisyen"):
		_reschedule("academic_shortcut_consequence", 12)
	_reschedule("hukumet_dustu_gunu", 1)
	# Yeni iktidar eski atamaları inceler: makamındayken kayırdıkların dosya olur.
	if s.kayirma > 0 and s.makam() != "" and s.makam() != "isyeri":
		_reschedule("tt_teftis", 8)
	if s.flags.has("memur") and s.get_value("siyasi_egilim") >= POLITICAL_SIDE_THRESHOLD:
		s.scheduled_events.append({ "trigger_week": s.current_week + 10, "event_id": "surgun" })
	if s.flags.has("memur") and s.get_value("siyasi_egilim") <= -POLITICAL_SIDE_THRESHOLD:
		s.scheduled_events.append({ "trigger_week": s.current_week + 20, "event_id": "terfi_yeni_iktidar" })
	return text


## İktidar değişince ailenin kaderi de değişir: eski iktidara yakın aile servetini kaybeder,
## muhalif aile yeni düzende yükselir. Ailenin duruşu artık yeni iktidara göre tersine döner.
func _family_regime_shock() -> String:
	var s := GameState
	var stance: String = s.family.get("stance", "tarafsiz")
	var closeness := int(s.family.get("closeness", 0))
	var before := s.wealth_name()
	var before_tier := s.wealth_tier()
	match stance:
		"yandas":
			var loss := 10 + int(closeness * 0.35)
			var hidden := s.flags.has("varlik_kacirildi")
			if hidden:
				loss = int(loss / 2.0)
				s.flags.erase("varlik_kacirildi")
			s.stats["finans"] = clampi(s.get_value("finans") - loss, 0, 100)
			s.modify_stat("baglanti", -int(closeness / 5.0))
			s.modify_stat("ruh", -4)
			s.family["stance"] = "muhalif"
			s.family["closeness"] = int(closeness / 2.0)
			var text := "Ailen eski iktidara yakındı: ihaleler iptal edildi, aile şirketine soruşturma açıldı, tanıdıklar telefonu açmıyor. (Aile serveti -%d: %s → %s)" % [loss, before, s.wealth_name()]
			if hidden:
				text += " Akrabaların üstüne geçirilen mallar sayesinde her şey gitmedi."
			if s.wealth_tier() < before_tier:
				text += " Aile evi elden çıktı; artık: %s." % s.family_home_text()
			return text
		"muhalif":
			var gain := 4 + int(closeness * 0.2)
			s.stats["finans"] = clampi(s.get_value("finans") + gain, 0, 100)
			s.modify_stat("baglanti", int(closeness / 6.0))
			s.modify_stat("ruh", 3)
			s.family["stance"] = "yandas"
			s.family["closeness"] = int(closeness / 2.0)
			return "Ailenin yıllarca desteklediği muhalefet artık iktidarda. Babanın telefonu susmuyor, kapılar bir bir açılıyor. (Aile serveti +%d: %s → %s)" % [gain, before, s.wealth_name()]
	return "Ailen siyasete hiç bulaşmamıştı; değişim evinizin kapısını çalmadı."


## Torpille girilen devlet kadroları yeni iktidarın ilk temizlik listesindedir.
func _purge_torpilli_memur() -> String:
	var s := GameState
	if not (s.flags.has("torpilli_memur") and s.flags.has("memur") and s.has_job()):
		return ""
	var title := String(s.job["title"])
	s.job = { "title": "", "salary": 0 }
	s.flags.erase("memur")
	s.flags.erase("torpilli_memur")
	s.add_flag("kadrodan_atildi")
	s.modify_stat("ruh", -8)
	s.modify_stat("itibar", -6)
	return "Torpille girdiğin kadro (%s) yeni iktidarın ilk listesindeydi: işten çıkarıldın. (ruh -8)" % title


## Eski iktidarın ihalelerinden gelen parayla alınan mülklere el konur.
func _seize_ihale_mali() -> String:
	var s := GameState
	var seized: Array = []
	for pair in [["ihale_evi", "ev"], ["ihale_arabasi", "araba"]]:
		if not s.flags.has(pair[0]):
			continue
		s.flags.erase(pair[0])
		if s.asset_tier(pair[1]) > 0:
			seized.append(s.asset_name(pair[1]).to_lower())
			s.set_asset(pair[1], 0)
	if seized.is_empty():
		return ""
	s.add_flag("mala_el_konuldu")
	s.modify_stat("ruh", -6)
	return "Yeni iktidarın mal varlığı soruşturması kapını çaldı: ihale parasıyla alınan %s için el koyma kararı çıktı. (ruh -6)" % " ve ".join(seized)


## Zamanlanmış bir olayı öne çeker (yoksa ekler).
func _reschedule(event_id: String, weeks: int) -> void:
	var s := GameState
	var remaining: Array = []
	for sched in s.scheduled_events:
		if sched.get("event_id", "") != event_id:
			remaining.append(sched)
	remaining.append({ "trigger_week": s.current_week + weeks, "event_id": event_id })
	s.scheduled_events = remaining


## "Sistem yine değişti": rastgele bir politika uygular, manşet döndürür.
func apply_random_policy() -> String:
	var s := GameState
	match _rng.randi_range(0, 6):
		0:
			s.policy["bedelli"] = int(int(s.policy["bedelli"]) * 1.6)
			return "Bedelli askerlik ücretine %60 zam geldi."
		1:
			var idx := (EXAM_SYSTEMS.find(s.exam_system) + 1) % EXAM_SYSTEMS.size()
			s.exam_system = EXAM_SYSTEMS[idx]
			return "Eğitimde yeni reform: Sınav sistemi yine değişti, artık '%s' modeli uygulanacak." % EXAM_SYSTEM_NAMES[s.exam_system]
		2:
			s.policy["kyk_borc"] = int(int(s.policy["kyk_borc"]) * 1.5)
			return "Öğrenim kredilerine enflasyon farkı uygulanacak: Borçlar %50 arttı."
		3:
			s.policy["kyk_borc"] = int(int(s.policy["kyk_borc"]) * 0.5)
			if s.flags.has("icralik"):
				s.flags.erase("icralik")
				s.modify_stat("sicil", 6)
				s.message("Borç affı çıktı! İcra kaydın silindi.")
			return "Seçim öncesi borç affı: Kredi ve icra borçlarına büyük indirim."
		4:
			if s.has_job() and int(s.job["salary"]) < s.scaled(350):
				s.job["salary"] = int(int(s.job["salary"]) * 1.25)
				s.message("Asgari ücrete ara zam: Maaşın %25 arttı.")
			return "Asgari ücrete ara zam yapıldı; fiyatlar ertesi gün güncellendi."
		5:
			s.rent_extra = int(s.rent_extra * 0.5)
			return "Kira artışlarına yasal tavan getirildi."
		_:
			s.price_index *= 1.04
			return "Akaryakıt ve sigaraya ÖTV zammı: Her şey bir kez daha pahalandı."
