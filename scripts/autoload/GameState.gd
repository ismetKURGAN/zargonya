extends Node

## Oyunun tüm kaydedilebilir durumunu tutan merkezi autoload.
## Save/Load fonksiyonları da burada toplanır.

signal stats_changed
signal week_advanced(new_week: int)

const WEEKS_PER_YEAR := 52
const SAVE_PATH := "user://zargonya_save.json"
const SAVE_VERSION := 2
const MAX_AGE := 105
const RETIRE_AGE := 65
const PARENT_AGE_GAP := { "anne": 27, "baba": 30 }

const DIFFICULTIES := {
	"rahat": { "label": "Rahat", "inflation": 0.6, "check": 8, "expense": 0.85, "money": 300, "finans": 50 },
	"normal": { "label": "Normal", "inflation": 1.0, "check": 0, "expense": 1.0, "money": 50, "finans": 40 },
	"gercekler": { "label": "Zargonya Gerçekleri", "inflation": 1.4, "check": -6, "expense": 1.15, "money": 0, "finans": 30 },
}

# Görünür statlar (0-100)
var stats := {
	"zeka": 50,
	"sosyallik": 50,
	"saglik": 60,
	"ruh": 65,
	"finans": 40,
}

# Gizli statlar (oyuncuya UI'da gösterilmez)
var hidden_stats := {
	"sicil": 70,
	"sans": 50,
	"siyasi_egilim": 0,
	"itibar": 40,
	"baglanti": 20,
	"yozlasma": 0,
}

## Yozlaşmışlık bu eşiği aşana kadar torpil/rüşvet vicdanı (ruh) yorar; aştıktan sonra etkilemez.
const YOZLASMA_ESIGI := 40
const TORPIL_MIN_BAGLANTI := 25
const TORPIL_MIN_BAG := 55
const TORPIL_COOLDOWN := 26
const TORPIL_REL_TYPES := ["aile", "arkadas", "partner", "es"]

## Ters torpil: makamın olunca yakınların senden torpil ister.
## Makam türleri ve cümle içinde kullanılan adları ("... işe başladığın duyulmuş").
const MAKAM_NAMES := {
	"daire": "devlet dairesinde", "okul": "okulda", "akademi": "üniversitede",
	"hastane": "hastanede", "adliye": "adliyede", "isyeri": "kendi iş yerinde",
}
const MAKAM_REQUESTER_TYPES := ["aile", "arkadas", "partner", "es"]

## Sonuç metinlerinde görünen stat adları.
const STAT_LABELS := {
	"zeka": "Zeka", "sosyallik": "Sosyallik", "saglik": "Sağlık", "ruh": "Ruh", "finans": "Aile serveti",
	"ozsaygi": "Özsaygı", "ekonomi": "Ülke ekonomisi", "egitim_kalitesi": "Eğitim kalitesi", "siyasi_iklim": "Siyasi iklim", "issizlik": "İşsizlik",
}
## Hayatından çıkmış biri metinde anılırsa kullanılacak ad.
const REL_FALLBACK_NAMES := {
	"partner": "eski sevgilin", "arkadas": "eski arkadaşın", "kardes": "kardeşin", "anne": "annen", "baba": "baban", "cocuk": "çocuğun",
}

## Doğduğun ailenin serveti "finans" (Aile Serveti) statıdır; beş kademeye ayrılır.
const WEALTH_TIERS := [[80, "Zengin"], [60, "Varlıklı"], [40, "Orta halli"], [20, "Dar gelirli"], [0, "Yoksul"]]
## Doğuş kademeleri: [olasılık, başlangıç serveti, cep harçlığı]
const WEALTH_ORIGINS := [[0.20, 12, 0], [0.35, 30, 20], [0.30, 48, 60], [0.12, 68, 250], [0.03, 88, 800]]
const STANCES := { "yandas": "İktidar yanlısı", "tarafsiz": "Siyasetten uzak", "muhalif": "Muhalif" }
const STANCE_WEIGHTS := { "yandas": 0.40, "tarafsiz": 0.25, "muhalif": 0.35 }
## Muhalif aileden gelen birinin devlet kadrosuna girebilme olasılığı (sınav puanı en fazla +%10 ekler).
const MUHALIF_MEMUR_SANSI := 0.15

# Varlık kademeleri: 0 = yok
const ASSET_TIERS := {
	"ev": ["Ev yok", "Gecekondu", "Daire", "Bahçeli müstakil ev", "Villa"],
	"araba": ["Araba yok", "Eski araba", "Orta sınıf araba", "Lüks araba"],
}
const ASSET_VALUES := { "ev": [0, 15000, 60000, 140000, 400000], "araba": [0, 8000, 30000, 120000] }
const ASSET_UPKEEP := { "ev": [0, 10, 30, 70, 180], "araba": [0, 40, 70, 160] }
const ASSET_DEFAULT := { "ev": 2, "araba": 1 }
const FAMILY_HOMES := ["Gecekondu", "Kira bir daire", "Kendi daireleri", "Bahçeli müstakil ev", "Villa"]
const FAMILY_CARS := ["arabasız", "eski bir araba", "orta sınıf bir araba", "iki araba", "lüks araba ve şoför"]
## Aile servet kademesine göre çizimde gösterilen ev/araba kademesi.
const FAMILY_ASSET_TIERS := { "ev": [1, 2, 2, 3, 4], "araba": [0, 1, 2, 2, 3] }

# Karakter meta bilgisi
var character_name := "Karakter"
var gender := "male" # "male" | "female"
var character_id := "" # kağıt karakter (ayse, mehmet, ...)
var torpil_patron := "" # son torpil istenen yakının ilişki id'si
var torpil_ready_week := 0
var torpil_isteyen := "" # senden torpil isteyen yakının ilişki id'si (olay gösterilirken ayarlanır)
var kayirma := 0 # makamını kullanıp araya girdiğin (kayırdığın) kişi sayısı
var reddetme := 0 # geri çevirdiğin torpil talebi sayısı
var makam_week := -1 # şimdiki makamına geldiğin hafta (makamın yoksa -1)
var hayal := "" # 7 yaşında seçilen hayal (Goals.DREAMS)
var hayal_adim := 0 # hayalin kaç adımı tamamlandı
var yildiz := 0 # tamamlanan hedeflerden ve hayal adımlarından kazanılan yıldızlar
var hedefler_tamam := 0 # tutturulan yıllık hedef sayısı
var hedef: Dictionary = {} # bu yılın hedefi
var bulmaca_cozulen := 0 # çözülen kat bulmacası sayısı
var bulmaca_sira := {} # zorluk -> sıradaki bölüm (aynı bulmaca art arda gelmesin)
var ders_puan := 0.0 # bu dönem haftalık planda derse ayrılan blok sayısı
var ders_hafta := 0 # bu dönem geçen okul haftası
var son_karne := -1 # son karnenin ortalaması (yoksa -1)
## Plastik kumbara: { "rate": harçlığın ne kadarı atılır, "amount": içindeki, "capacity": dolma sınırı }
var kumbara: Dictionary = {}
var year_snapshot: Dictionary = {} # geçen doğum günündeki statlar (gazetenin "senin yılın" bölümü)
var ilgi_week := -1 # en son kiminle bilerek vakit geçirildi (haftada bir kez)
var ilgi_cd: Dictionary = {} # kişi -> tekrar ilgilenilebilecek hafta
var karneler: Array = [] # bütün karne ortalamaları
## stance: yandas | tarafsiz | muhalif (o anki iktidara göre); closeness: iktidar/muhalefetle iç içelik (0-100); origin: doğuş kademesi (0 Yoksul - 4 Zengin)
var family := { "stance": "tarafsiz", "closeness": 0, "origin": 2 }

# Zaman
var current_week := 0

# Yaşam durumu
var life_stage := "dogum"
var exam_system := "eski" # "eski" | "yeni"

# Zargonya (ülke) değişkenleri - yavaş değişir
var zargonya := {
	"ekonomi": 55,
	"egitim_kalitesi": 50,
	"siyasi_iklim": 50,
	"issizlik": 45,
}

# Olay motoru durumu (save'e dahil edilmeli)
var triggered_event_ids: Array = []
var scheduled_events: Array = [] # [{ "trigger_week": int, "event_id": String }]

var event_log: Array = [] # son olayların okunabilir kaydı
var flags: Array = [] # kararların bıraktığı kalıcı izler
var event_cooldowns: Dictionary = {} # event_id -> tekrar tetiklenebileceği hafta
var weekly_plan: Array = ["ders", "dinlen"] # [akşamlar, hafta sonu] -> ders | sosyal | dinlen | is | iliski
var difficulty := "normal"

# Varlıklar, krediler, yatırımlar
var assets: Dictionary = { "ev": 0, "araba": 0 }
var loans: Array = [] # [{ "name": String, "weekly": int, "weeks_left": int }]
var investments: Dictionary = { "altin": 0.0, "doviz": 0.0, "borsa": 0.0, "kripto": 0.0 }
var inflation_rate := 0.10
var peak_money := 0

# Siyaset
var policy: Dictionary = { "bedelli": 6000, "kyk_borc": 3000 }
var next_election_week := WEEKS_PER_YEAR * 9
var government_changes := 0
var ruling_party_years := 12

# Bitiş
var game_over := false
var death_pending := false
var pension := 0
var ending_reason := ""

# Bu hafta UI'a yazılacak mesajlar (kaydedilmez)
var pending_messages: Array = []

# Ekonomi
var money := 50
var price_index := 1.0 # enflasyon çarpanı
var living := "aile" # aile | yurt | ev | ortak_ev
var rent_extra := 0 # kira artışları
var job := { "title": "", "salary": 0 }
var last_income := 0
var last_expense := 0

# İlişkiler: id -> { "name": String, "type": aile|arkadas|partner|es, "bond": 0-100 }
var relationships: Dictionary = {}

const LIVING_COSTS := {
	"aile": { "label": "Ailenin yanında", "rent": 0, "food": 0 },
	"yurt": { "label": "Yurtta", "rent": 30, "food": 60 },
	"ev": { "label": "Kirada", "rent": 200, "food": 100 },
	"ortak_ev": { "label": "Ortak evde", "rent": 110, "food": 90 },
	"kendi_ev": { "label": "Kendi evinde (mülk)", "rent": 0, "food": 100 },
}

const SAVE_FIELDS := [
	"stats", "hidden_stats", "character_name", "gender", "character_id", "torpil_ready_week", "kayirma", "reddetme", "makam_week", "hayal", "hayal_adim", "yildiz", "hedefler_tamam", "bulmaca_cozulen", "ders_hafta", "son_karne", "hedef", "bulmaca_cozulen", "bulmaca_sira", "ders_puan", "ders_hafta", "son_karne", "karneler", "kumbara", "year_snapshot", "ilgi_week", "ilgi_cd", "current_week", "life_stage", "exam_system",
	"zargonya", "triggered_event_ids", "scheduled_events", "event_log", "flags", "event_cooldowns",
	"weekly_plan", "difficulty", "money", "price_index", "living", "rent_extra", "job", "relationships",
	"assets", "loans", "investments", "inflation_rate", "peak_money", "policy", "next_election_week",
	"government_changes", "ruling_party_years", "game_over", "ending_reason", "death_pending", "pension", "family",
]
const INT_FIELDS := ["torpil_ready_week", "kayirma", "reddetme", "makam_week", "hayal_adim", "yildiz", "hedefler_tamam", "current_week", "money", "rent_extra", "peak_money", "next_election_week", "government_changes", "ruling_party_years", "pension"]
const FLOAT_FIELDS := ["price_index", "inflation_rate"]

const FEMALE_NAMES := ["Ayşe", "Nehir", "Duru", "Leyla", "Asya", "Zeynep", "Elif", "Defne", "Selin", "Ceren", "İrem", "Melis", "Ayça", "Ece", "Derya", "Sude", "Ela", "Yasemin", "Gül", "Nil"]
const MALE_NAMES := ["Mehmet", "Kaan", "Efe", "Yusuf", "Tolga", "Emre", "Mert", "Burak", "Kerem", "Arda", "Onur", "Barış", "Can", "Deniz", "Umut", "Serkan", "Oğuz", "Alp", "Doruk", "Eren"]
const ROSTER := {
	"female": ["ayse", "nehir", "duru", "leyla", "asya"],
	"male": ["mehmet", "kaan", "efe", "yusuf", "tolga"],
}
## Karakter çizimlerinin yaş halleri: [en küçük yaş, anahtar]
const AGE_LOOKS := [[56, "yasli"], [39, "orta"], [18, "yetiskin"], [0, "genc"]]

const NAMES := ["Deniz", "Ece", "Can", "Elif", "Emre", "Zeynep", "Mert", "Selin", "Burak", "Ceren", "Kerem", "Defne", "Arda", "İrem", "Onur", "Melis", "Barış", "Ayça"]


func wealth_tier() -> int:
	var finans := get_value("finans")
	for i in range(WEALTH_TIERS.size()):
		if finans >= int(WEALTH_TIERS[i][0]):
			return WEALTH_TIERS.size() - 1 - i
	return 0


func wealth_name(tier: int = -1) -> String:
	if tier < 0:
		tier = wealth_tier()
	return String(WEALTH_TIERS[WEALTH_TIERS.size() - 1 - clampi(tier, 0, 4)][1])


func stance_name() -> String:
	return String(STANCES.get(family.get("stance", "tarafsiz"), "Siyasetten uzak"))


func family_text() -> String:
	return "%s · %s" % [wealth_name(), stance_name()]


func family_home_text(tier: int = -1) -> String:
	if tier < 0:
		tier = wealth_tier()
	return "%s, %s" % [FAMILY_HOMES[tier], FAMILY_CARS[tier]]


## Ekranda çizilecek ev/araba: kendi mülkün, yoksa ailenin yanındaysan ailenin ki.
func shown_asset(kind: String) -> Dictionary:
	var own := asset_tier(kind)
	if own > 0:
		return { "tier": own, "own": true }
	if living == "aile":
		return { "tier": int(FAMILY_ASSET_TIERS[kind][wealth_tier()]), "own": false }
	return { "tier": 0, "own": false }


## Varlık kademesi (eski kayıtlardaki true/false değerleri de okunur).
func asset_tier(kind: String) -> int:
	var v = assets.get(kind, 0)
	if typeof(v) == TYPE_BOOL:
		return int(ASSET_DEFAULT.get(kind, 1)) if v else 0
	return clampi(int(v), 0, ASSET_TIERS[kind].size() - 1)


func asset_name(kind: String, tier: int = -1) -> String:
	if tier < 0:
		tier = asset_tier(kind)
	return String(ASSET_TIERS[kind][clampi(tier, 0, ASSET_TIERS[kind].size() - 1)])


func set_asset(kind: String, value) -> void:
	var tier: int
	if typeof(value) == TYPE_BOOL:
		tier = maxi(asset_tier(kind), int(ASSET_DEFAULT.get(kind, 1))) if value else 0
	else:
		tier = int(value)
	assets[kind] = clampi(tier, 0, ASSET_TIERS[kind].size() - 1)
	if kind == "ev":
		if assets[kind] > 0 and living == "ev":
			set_living("kendi_ev")
		elif assets[kind] == 0 and living == "kendi_ev":
			set_living("ev")


## Varlığı bugünkü fiyatların %80'ine satar; eline geçen parayı döndürür.
func sell_asset(kind: String) -> int:
	var tier := asset_tier(kind)
	if tier == 0:
		return 0
	var amount := scaled(int(ASSET_VALUES[kind][tier] * 0.8))
	set_asset(kind, 0)
	add_money(amount)
	return amount


func assets_value() -> int:
	return scaled(int(ASSET_VALUES["ev"][asset_tier("ev")]) + int(ASSET_VALUES["araba"][asset_tier("araba")]))


func assets_text() -> String:
	var owned: Array = []
	for k in ["ev", "araba"]:
		if asset_tier(k) > 0:
			owned.append(asset_name(k))
	return ", ".join(owned) if not owned.is_empty() else "Yok"


## Gösterişli mülkün statüsü: her yıl bağlantılara katkı.
func status_bonus() -> int:
	return maxi(0, asset_tier("ev") - 2) + maxi(0, asset_tier("araba") - 1)


func _weighted_pick(weights: Array) -> int:
	var r := randf()
	for i in range(weights.size()):
		r -= float(weights[i])
		if r < 0.0:
			return i
	return weights.size() - 1


## İçine doğduğun aileyi rastgele belirler: servet kademesi ve siyasi duruş birbirinden bağımsızdır.
func roll_family() -> void:
	var origin := _weighted_pick(WEALTH_ORIGINS.map(func(o): return o[0]))
	var stance: String = STANCE_WEIGHTS.keys()[_weighted_pick(STANCE_WEIGHTS.values())]
	var closeness := 0 if stance == "tarafsiz" else randi_range(15, 90)
	family = { "stance": stance, "closeness": closeness, "origin": origin }
	var o: Array = WEALTH_ORIGINS[origin]
	stats["finans"] = clampi(int(o[1]) + int((int(diff()["finans"]) - 40) / 2.0), 5, 95)
	money += int(o[2])
	peak_money = money
	hidden_stats["baglanti"] = clampi(10 + origin * 5 + (closeness / 6 if stance == "yandas" else 0), 0, 100)
	if stance == "yandas":
		hidden_stats["siyasi_egilim"] = closeness / 5
	elif stance == "muhalif":
		hidden_stats["siyasi_egilim"] = -closeness / 5


func family_intro() -> String:
	var where: Array = ["Bir gecekonduda", "Kirada oturan bir ailede", "Orta halli bir apartman dairesinde", "Bahçeli bir evde", "Deniz manzaralı bir villada"]
	var politics := {
		"yandas": "Baban iktidarın %s; evde akşam haberleri hep aynı kanalda." % ("il başkanlarıyla aynı masada oturan biri" if int(family["closeness"]) >= 60 else "sıkı bir seçmeni"),
		"tarafsiz": "Ailen siyasete hiç bulaşmamış; 'bizi ilgilendirmez' der dururlar.",
		"muhalif": "Ailen %s; evde iktidarın adı geçince ses yükselir." % ("muhalefetin bilinen yüzlerinden" if int(family["closeness"]) >= 60 else "koyu muhalif"),
	}
	return "%s dünyaya geldin (%s). %s" % [where[int(family["origin"])], wealth_name(int(family["origin"])), politics[family["stance"]]]


## Devlet kadrosuna giriş: muhalif aileden geliyorsan güvenlik soruşturması çoğu zaman engel olur.
func memur_admitted(bonus: float = 0.0) -> bool:
	if family.get("stance", "tarafsiz") != "muhalif":
		return true
	return randf() < MUHALIF_MEMUR_SANSI + clampf(bonus, 0.0, 0.10)


func random_player_name(for_gender: String) -> String:
	var pool: Array = FEMALE_NAMES if for_gender == "female" else MALE_NAMES
	return pool[randi() % pool.size()]


## Karakter çiziminin yaşa göre hali: genc (7-17), yetiskin (18-38), orta (39-55), yasli (56+).
func age_look() -> String:
	var age := get_age()
	for pair in AGE_LOOKS:
		if age >= int(pair[0]):
			return String(pair[1])
	return "genc"


## Torpil/rüşvet sonrası yozlaşmışlığı artırır. Yozlaşmışlık 40'ı aşmadıysa ruh sağlığı düşer.
func corrupt(amount: int) -> String:
	var before := int(hidden_stats.get("yozlasma", 0))
	hidden_stats["yozlasma"] = clampi(before + amount, 0, 100)
	var after := int(hidden_stats["yozlasma"])
	var text := "(Yozlaşmışlık %+d → %d) " % [amount, after]
	if before <= YOZLASMA_ESIGI:
		var loss := 1 + int(ceil(amount / 3.0))
		modify_stat("ruh", -loss)
		text += "(Vicdanın sızlıyor: ruh -%d) " % loss
	else:
		text += "(Vicdanın artık sızlamıyor) "
	if before <= YOZLASMA_ESIGI and after > YOZLASMA_ESIGI:
		message("[color=#8e3b3b]Bir şeyler değişti: artık bu işler sana normal geliyor.[/color]")
	stats_changed.emit()
	return text


## Torpil isteyebileceğin en yakın kişi (bağ >= TORPIL_MIN_BAG). Yoksa "".
func best_patron() -> String:
	var best := ""
	var best_bond := TORPIL_MIN_BAG - 1
	for id in relationships.keys():
		var r: Dictionary = relationships[id]
		if TORPIL_REL_TYPES.has(r["type"]) and int(r["bond"]) > best_bond:
			best = id
			best_bond = int(r["bond"])
	return best


func can_request_torpil() -> bool:
	return get_age() >= 12 and current_week >= torpil_ready_week \
		and int(hidden_stats.get("baglanti", 0)) >= TORPIL_MIN_BAGLANTI and best_patron() != ""


## Torpil hakkını kullanır: yakının araya girer, bağınız biraz yıpranır, hak bir süre kapanır.
func use_torpil(amount: int) -> String:
	var patron := torpil_patron if relationships.has(torpil_patron) else best_patron()
	var text := ""
	if patron != "":
		modify_rel(patron, -4)
		text += "[%s araya girdi] " % get_rel_name(patron)
	torpil_ready_week = current_week + TORPIL_COOLDOWN
	modify_stat("ozsaygi", -2)
	return text + corrupt(amount)


## Elinde başkasının işini görecek bir yetki var mı? Makam türünü döndürür (yoksa "").
func makam() -> String:
	if not has_job():
		return ""
	var title := String(job.get("title", ""))
	if flags.has("akademisyen") or flags.has("torpilli_akademisyen") or title.contains("Araştırma Görevlisi"):
		return "akademi"
	if title.contains("Hakim"):
		return "adliye"
	if title.contains("hekim"):
		return "hastane"
	if title == "Öğretmen":
		return "okul"
	if flags.has("memur"):
		return "daire"
	if title.contains("Kafe sahibi") or flags.has("ortaklik_buyuk"):
		return "isyeri"
	return ""


func makam_name() -> String:
	return String(MAKAM_NAMES.get(makam(), "iş yerinde"))


## Makamda geçen hafta sayısı (makam yoksa -1). Haftada bir update_makam() ile güncellenir.
func makam_weeks() -> int:
	return current_week - makam_week if makam_week >= 0 and makam() != "" else -1


func update_makam() -> void:
	if makam() == "":
		makam_week = -1
	elif makam_week < 0:
		makam_week = current_week


## Senden torpil isteyebilecek yakınlar (çocuklar hariç).
func requester_pool() -> Array:
	var pool: Array = []
	for id in relationships.keys():
		if MAKAM_REQUESTER_TYPES.has(relationships[id]["type"]):
			pool.append(id)
	return pool


## "isteyen" takma adını o anki torpil isteyen yakının ilişki id'sine çevirir.
func resolve_rel(id: String) -> String:
	return torpil_isteyen if id == "isteyen" else id


## Piyasa maaşı: eğitimin, deneyimin ve zekan bu ülkede kabaca ne kadar eder (o günün fiyatlarıyla).
## Zamlar maaşın bu değere oranına göre yumuşar: piyasanın çok üstündeysen zam almak zorlaşır.
func market_wage() -> int:
	var m := 460.0
	if flags.has("uni_iyi"):
		m *= 1.7
	elif flags.has("uni_orta"):
		m *= 1.4
	elif flags.has("uni_kotu"):
		m *= 1.2
	m *= 1.0 + clampi(get_age() - 22, 0, 25) * 0.035
	m *= 0.8 + get_value("zeka") / 250.0
	return scaled(m)


## Zam yüzdesini piyasaya göre ayarlar: piyasa maaşının altındaysan tam, 2,5 katına yaklaştıkça sıfıra iner.
func effective_raise(pct: float) -> float:
	var sal := float(job.get("salary", 0))
	if sal <= 0.0 or pct <= 0.0:
		return pct
	var ratio := sal / maxf(1.0, float(market_wage()))
	return pct * clampf((2.5 - ratio) / 1.5, 0.0, 1.0)


## Parayı okunur yazar: 7194194 → "7.194.194 ZL", on milyonun üstünde "12,3 milyon ZL".
static func zl(n: int) -> String:
	var neg := n < 0
	var a := absi(n)
	var txt := ""
	if a >= 10000000:
		txt = ("%.1f milyon" % (a / 1000000.0)).replace(".", ",")
	else:
		var digits := str(a)
		var out := ""
		var c := 0
		for i in range(digits.length() - 1, -1, -1):
			out = digits[i] + out
			c += 1
			if c % 3 == 0 and i > 0:
				out = "." + out
		txt = out
	return ("-" if neg else "") + txt + " ZL"


func scaled(amount) -> int:
	return int(round(float(amount) * price_index))


func diff() -> Dictionary:
	return DIFFICULTIES.get(difficulty, DIFFICULTIES["normal"])


func kumbara_active() -> bool:
	return not kumbara.is_empty() and float(kumbara.get("rate", 0.0)) > 0.0


func kumbara_text() -> String:
	return "%d / %d ZL" % [int(kumbara.get("amount", 0)), int(kumbara.get("capacity", 0))]


func weekly_expense() -> int:
	var c: Dictionary = LIVING_COSTS.get(living, LIVING_COSTS["aile"])
	var base := int(c["rent"]) + int(c["food"])
	base += int(ASSET_UPKEEP["ev"][asset_tier("ev")]) + int(ASSET_UPKEEP["araba"][asset_tier("araba")])
	for r in relationships.values():
		if r["type"] == "cocuk":
			base += 70
	if living != "aile" and living != "yurt":
		base += 20 # faturalar: elektrik, su, doğalgaz, internet
	var total := int(scaled(base) * float(diff()["expense"]))
	if living == "ev" or living == "ortak_ev":
		total += rent_extra
	# Kazandıkça harcarsın: asgari geçimin üstündeki maaşın bir kısmı yaşam standardına gider.
	total += int(maxf(0.0, int(job.get("salary", 0)) - scaled(700)) * 0.2)
	return total


func loan_total_weekly() -> int:
	var t := 0
	for l in loans:
		t += int(l["weekly"])
	return t


func portfolio_value() -> int:
	var t := 0.0
	for v in investments.values():
		t += float(v)
	return int(t)


func has_job() -> bool:
	return int(job.get("salary", 0)) > 0


func add_money(delta: int) -> void:
	money += delta
	peak_money = maxi(peak_money, money)
	stats_changed.emit()


func message(text: String) -> void:
	pending_messages.append(text)


func set_living(new_living: String) -> void:
	if new_living == "ev" and asset_tier("ev") > 0:
		new_living = "kendi_ev"
	living = new_living
	rent_extra = 0


func random_name() -> String:
	var used: Array = []
	for r in relationships.values():
		used.append(r["name"])
	var pool: Array = NAMES.filter(func(n): return not used.has(n))
	if pool.is_empty():
		pool = NAMES
	return pool[randi() % pool.size()]


func add_rel(id: String, rel_name: String, rel_type: String, bond: int) -> void:
	if rel_name == "" or rel_name == "$random":
		rel_name = random_name()
	relationships[id] = { "name": rel_name, "type": rel_type, "bond": clampi(bond, 0, 100) }
	if rel_type == "cocuk" and not relationships[id].has("born"):
		relationships[id]["born"] = current_week
	stats_changed.emit()


## Çocuğun yaşı (yoksa -1).
func child_age() -> int:
	for id in relationships.keys():
		var r: Dictionary = relationships[id]
		if r.get("type", "") == "cocuk":
			return (current_week - int(r.get("born", current_week))) / WEEKS_PER_YEAR
	return -1


## Yıllık ölüm olasılığı (Gompertz): 50'de ~%0.5, 80'de ~%9, her 10 yılda ~2.7 kat. Kötü sağlık riski artırır; 50'den sonra sağlık dibe vurursa risk sıçrar.
func mortality_chance(age: int, health: int) -> float:
	if age < 30:
		return 0.0
	var base := 0.0045 * exp(0.1 * (age - 50))
	var factor := clampf(1.0 + (60 - health) / 40.0, 0.5, 2.5)
	var chance := base * factor
	if health <= 5 and age >= 50:
		chance += 0.05
	elif health <= 10:
		chance += 0.012 # yıllarca kendini hiç önemsememek gençken de bedel ister
	return minf(chance, 0.9)


## Her doğum gününde: yaşa bağlı sağlık kaybı, anne-babanın yaşlanması ve ölüm zarı.
func yearly_aging(rng: RandomNumberGenerator) -> void:
	var age := get_age()
	var decline := 3 if age >= 70 else (2 if age >= 55 else (1 if age >= 40 else 0))
	if decline > 0:
		modify_stat("saglik", -decline)
	for parent in PARENT_AGE_GAP.keys():
		if not relationships.has(parent):
			continue
		var parent_age := age + int(PARENT_AGE_GAP[parent])
		if rng.randf() < mortality_chance(parent_age, 55):
			_lose_parent(parent, parent_age)
	if status_bonus() > 0:
		modify_stat("baglanti", status_bonus())
	if age >= MAX_AGE or rng.randf() < mortality_chance(age, get_value("saglik")):
		death_pending = true


func _lose_parent(parent: String, parent_age: int) -> void:
	var rel_name := get_rel_name(parent)
	remove_rel(parent)
	modify_stat("ruh", -8)
	var inheritance := scaled(300 + get_value("finans") * 15)
	add_money(inheritance)
	var flag := "anne_kaybetti" if parent == "anne" else "baba_kaybetti"
	if not flags.has(flag):
		flags.append(flag)
	message("[color=#8e3b3b]%s %d yaşında hayata gözlerini yumdu. Cenazede herkes onu anlattı.[/color] (ruh -8, miras +%d ZL)" % [rel_name, parent_age, inheritance])
	var home := wealth_tier()
	if not relationships.has("anne") and not relationships.has("baba") and home >= 2 and asset_tier("ev") < home:
		set_asset("ev", home)
		message("Baba evi sana kaldı: artık bir %s sahibisin." % asset_name("ev").to_lower())
	# Anne baba gidince "ailenin yanında" yaşamak da biter: ev sana kaldıysa orada, kalmadıysa kirada.
	if not has_parents() and living == "aile" and get_age() >= 18:
		if asset_tier("ev") > 0:
			set_living("kendi_ev")
			message("Aile evinde artık tek başınasın; faturalar da mutfak da senin.")
		else:
			set_living("ev")
			message("Ailenin evi elden çıktı. Artık kirada oturuyorsun; kira ve mutfak senin cebinden.")


## Yeni hayatta isteğe bağlı başlangıç hakları: her hak bir stata +2 (eksi hak -2) olarak eklenir.
const START_POINTS := 8
const START_STATS := ["zeka", "sosyallik", "saglik", "ruh"]
const START_MIN := -5
const START_MAX := 8

static func start_points_left(alloc: Dictionary) -> int:
	var used := 0
	for k in START_STATS:
		used += int(alloc.get(k, 0))
	return START_POINTS - used


func apply_start_points(alloc: Dictionary) -> void:
	if start_points_left(alloc) < 0:
		return
	for k in START_STATS:
		var p := clampi(int(alloc.get(k, 0)), START_MIN, START_MAX)
		if p != 0:
			stats[k] = clampi(int(stats[k]) + p * 2, 0, 100)
	stats_changed.emit()


func has_parents() -> bool:
	return relationships.has("anne") or relationships.has("baba")


## İşten emekli olur: maaşın %60'ı kadar emekli aylığı (hiç çalışmadıysa küçük bir yaşlılık aylığı).
func retire() -> String:
	var salary := int(job.get("salary", 0))
	pension = maxi(int(salary * 0.6), scaled(80))
	job = { "title": "", "salary": 0 }
	life_stage = "emeklilik"
	if not flags.has("emekli"):
		flags.append("emekli")
	stats_changed.emit()
	return "[Emekli oldun: haftalık %d ZL aylık] " % pension


func remove_rel(id: String) -> void:
	relationships.erase(id)
	stats_changed.emit()


func get_rel_bond(id: String) -> int:
	if not relationships.has(id):
		return -1
	return int(relationships[id]["bond"])


func get_rel_name(id: String) -> String:
	if not relationships.has(id):
		return id
	return String(relationships[id]["name"])


## İlişkiler ancak emekle gelişir: oyuncu haftada bir kez birine bilerek vakit ayırabilir.
## Aynı kişiye en erken 4 haftada bir. Arkadaş ve sevgiliyle vakit biraz para da tutar.
const ILGI_CD := 4


func can_spend_time(id: String) -> int:
	## 0: şimdi olur; >0: kaç hafta sonra olur; -1: bu hafta başkasına ayrıldı
	if not relationships.has(id):
		return 99
	if ilgi_week == current_week:
		return -1
	return maxi(0, int(ilgi_cd.get(id, 0)) - current_week)


func spend_time_with(id: String) -> String:
	if can_spend_time(id) != 0:
		return ""
	var r: Dictionary = relationships[id]
	var t: String = r["type"]
	var n: String = r["name"]
	var lines := {
		"aile": ["%s'la oturup çay içtiniz, eski fotoğraflara baktınız.", "%s'la pazara gittiniz; dönüşte poşetleri sen taşıdın.", "%s'la mutfakta birlikte yemek yaptınız."],
		"arkadas": ["%s'la sahilde uzun bir yürüyüş yaptınız.", "%s'la simitçide oturup dertleştiniz.", "%s'la eski şarkıları açıp güldünüz."],
		"partner": ["%s'la baş başa bir akşam geçirdiniz.", "%s için kâğıttan bir çiçek katladın.", "%s'la telefonları kapatıp sadece konuştunuz."],
		"es": ["%s'la baş başa bir akşam geçirdiniz.", "%s'la çocukluk fotoğraflarınıza baktınız.", "%s'la ertelediğiniz yürüyüşe nihayet çıktınız."],
		"cocuk": ["%s'la kâğıttan gemi yapıp küvette yüzdürdünüz.", "%s'a masal okudun, uyuyakaldınız.", "%s'la parkta salıncakta yarıştınız."],
		"kardes": ["%s'la eski oyunlarınızı oynadınız.", "%s'la gece yarısına kadar konuştunuz.", "%s'la annenlere birlikte sürpriz yaptınız."],
	}
	var pool: Array = lines.get(t, lines["arkadas"])
	var text := TrEk.apply(String(pool[randi() % pool.size()]) % n, n)
	if id == "anne" or id == "baba":
		text = text.replace(n + "'", n) # "Annenle", "Babanla": cins isimde kesme yok
	var cost := 0
	if t == "arkadas" or t == "partner":
		cost = scaled(25)
	var bond := int(r["bond"])
	var gain := randi_range(2, 4) if bond < 85 else 1
	modify_rel(id, gain)
	modify_stat("ruh", 1)
	if cost > 0:
		add_money(-cost)
	ilgi_week = current_week
	ilgi_cd[id] = current_week + ILGI_CD
	return "%s (%s +%d%s)" % [text, n, gain, (", -" + zl(cost)) if cost > 0 else ""]


func modify_rel(id: String, delta: int) -> void:
	if relationships.has(id):
		relationships[id]["bond"] = clampi(int(relationships[id]["bond"]) + delta, 0, 100)
		stats_changed.emit()


func get_value(key: String) -> int:
	if key == "para":
		return money
	if key == "ev" or key == "araba":
		return asset_tier(key)
	if key.begins_with("rel:"):
		return get_rel_bond(resolve_rel(key.substr(4)))
	if key == "kayirma":
		return kayirma
	if key == "reddetme":
		return reddetme
	if stats.has(key):
		return int(stats[key])
	if hidden_stats.has(key):
		return int(hidden_stats[key])
	if zargonya.has(key):
		return int(zargonya[key])
	return 0


func add_flag(flag: String) -> void:
	if not flags.has(flag):
		flags.append(flag)


func get_age() -> int:
	return int(current_week / float(WEEKS_PER_YEAR))


## Yumuşak tavan: stat yükseldikçe artışlar küçülür (70'te ~%60, 90'da ~%20).
## Yükseldikçe zorlaşan kazanç: 40'ın altında artışlar neredeyse tam gelir, 70'te yarıya,
## 85'te dörtte birin altına iner. Düşüşler hiç yumuşatılmaz.
func _soft_gain(current: int, delta: int, stat_name: String = "") -> int:
	if delta <= 0:
		return delta
	var factor := 0.85
	if current >= 40:
		factor = 0.8 * clampf(pow((100.0 - current) / 60.0, 1.3), 0.06, 1.0)
	if stat_name == "finans" or stat_name == "saglik" or stat_name == "ruh":
		# Sağlık ve ruh bakım ister ama cezalandırıcı olmasın: eski yumuşak tavan
		factor = 1.0 if current < 50 else clampf((100.0 - current) / 50.0, 0.15, 1.0)
	var scaled_delta := delta * factor
	var whole := int(scaled_delta)
	if randf() < scaled_delta - whole:
		whole += 1
	return whole


func modify_stat(stat_name: String, delta: int) -> void:
	if stats.has(stat_name):
		var cur := int(stats[stat_name])
		stats[stat_name] = clampi(cur + _soft_gain(cur, delta, stat_name), 0, 100)
		stats_changed.emit()
	elif hidden_stats.has(stat_name):
		if stat_name == "siyasi_egilim":
			hidden_stats[stat_name] = clampi(int(hidden_stats[stat_name]) + delta, -100, 100)
		else:
			hidden_stats[stat_name] = clampi(int(hidden_stats[stat_name]) + delta, 0, 100)
		stats_changed.emit()


func modify_zargonya(var_name: String, delta: int) -> void:
	if zargonya.has(var_name):
		zargonya[var_name] = clampi(int(zargonya[var_name]) + delta, 0, 100)


func advance_week() -> void:
	current_week += 1
	week_advanced.emit(current_week)


## Kayıt dosyası her hafta yazılır; defterin yalnızca son LOG_LIMIT satırı saklanır.
const LOG_LIMIT := 300

func add_log(text: String) -> void:
	event_log.append(text)
	if event_log.size() > LOG_LIMIT:
		event_log = event_log.slice(event_log.size() - LOG_LIMIT)


func to_dict() -> Dictionary:
	var d := { "version": SAVE_VERSION }
	for key in SAVE_FIELDS:
		d[key] = get(key)
	return d


## Eski sürüm kayıtları güncel formata taşır. Eksik alanlar reset_new_game varsayılanlarıyla kalır.
func _migrate(data: Dictionary) -> Dictionary:
	var version := int(data.get("version", 1))
	if version < 2:
		var focus: String = data.get("weekly_focus", "ders")
		data["weekly_plan"] = [focus, "dinlen"]
		var st: Dictionary = data.get("stats", {})
		if not st.has("ruh"):
			st["ruh"] = 65
		data["stats"] = st
	data["version"] = SAVE_VERSION
	return data


func from_dict(data: Dictionary) -> void:
	data = _migrate(data)
	reset_new_game(data.get("gender", "male"), data.get("difficulty", "normal"))
	for key in SAVE_FIELDS:
		if not data.has(key):
			continue
		if INT_FIELDS.has(key):
			set(key, int(data[key]))
		elif FLOAT_FIELDS.has(key):
			set(key, float(data[key]))
		else:
			set(key, data[key])
	for k in ["ev", "araba"]:
		assets[k] = asset_tier(k)
	if not data.has("family"):
		family = { "stance": "tarafsiz", "closeness": 0, "origin": clampi(int(get_value("finans") / 20.0), 0, 4) }
	for k in ["baglanti", "yozlasma", "ozsaygi"]:
		if not hidden_stats.has(k):
			hidden_stats[k] = 20 if k == "baglanti" else (50 if k == "ozsaygi" else 0)
	if character_id == "":
		character_id = ROSTER[gender][0]
	if relationships.is_empty():
		_default_relationships()
	stats_changed.emit()


func save_game() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(to_dict(), "\t"))
		f.close()


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		if int(parsed.get("version", 1)) > SAVE_VERSION:
			push_warning("Kayıt dosyası oyunun daha yeni bir sürümüne ait, yüklenmedi.")
			return false
		from_dict(parsed)
		return true
	return false


func reset_new_game(selected_gender: String = "male", selected_difficulty: String = "normal", player_name: String = "", selected_character: String = "") -> void:
	gender = selected_gender if ROSTER.has(selected_gender) else "male"
	difficulty = selected_difficulty if DIFFICULTIES.has(selected_difficulty) else "normal"
	player_name = player_name.strip_edges()
	character_name = player_name if player_name != "" else random_player_name(gender)
	var roster: Array = ROSTER[gender]
	character_id = selected_character if roster.has(selected_character) else roster[randi() % roster.size()]
	torpil_patron = ""
	torpil_ready_week = 0
	torpil_isteyen = ""
	kayirma = 0
	reddetme = 0
	makam_week = -1
	hayal = ""
	hayal_adim = 0
	yildiz = 0
	hedefler_tamam = 0
	hedef = {}
	bulmaca_cozulen = 0
	bulmaca_sira = {}
	ders_puan = 0.0
	ders_hafta = 0
	son_karne = -1
	kumbara = {}
	year_snapshot = {}
	ilgi_week = -1
	ilgi_cd = {}
	karneler = []
	# Herkes sıradan başlar; yükselmek emek ister.
	stats = { "zeka": 42 + randi_range(-4, 4), "sosyallik": 40 + randi_range(-4, 4), "saglik": 55, "ruh": 58, "finans": int(diff()["finans"]) }
	hidden_stats = { "sicil": 70, "sans": 50, "siyasi_egilim": 0, "itibar": 40, "baglanti": 20, "yozlasma": 0, "ozsaygi": 50 }
	current_week = WEEKS_PER_YEAR * 7 # oyun 7 yaşında başlıyor
	life_stage = "dogum"
	exam_system = "eski"
	zargonya = { "ekonomi": 55, "egitim_kalitesi": 50, "siyasi_iklim": 50, "issizlik": 45 }
	triggered_event_ids = []
	scheduled_events = []
	event_log = []
	flags = []
	event_cooldowns = {}
	weekly_plan = ["ders", "dinlen"]
	money = int(diff()["money"])
	peak_money = money
	price_index = 1.0
	assets = { "ev": 0, "araba": 0 }
	loans = []
	investments = { "altin": 0.0, "doviz": 0.0, "borsa": 0.0, "kripto": 0.0 }
	inflation_rate = 0.10
	policy = { "bedelli": 6000, "kyk_borc": 3000 }
	next_election_week = WEEKS_PER_YEAR * 9
	government_changes = 0
	ruling_party_years = 12
	game_over = false
	ending_reason = ""
	death_pending = false
	pension = 0
	pending_messages = []
	living = "aile"
	rent_extra = 0
	job = { "title": "", "salary": 0 }
	last_income = 0
	last_expense = 0
	relationships = {}
	_default_relationships()
	roll_family()
	stats_changed.emit()


func _default_relationships() -> void:
	add_rel("anne", "Annen", "aile", 70)
	add_rel("baba", "Baban", "aile", 60)
	add_rel("kardes", "$random", "aile", 55)
	add_rel("arkadas", "$random", "arkadas", 50)
