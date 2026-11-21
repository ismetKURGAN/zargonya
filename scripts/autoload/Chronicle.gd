extends Node

## Anlatı katmanı: oyunun sonu ve hayat özeti, iç ses (stat'ların konuşması), gizli stat ipuçları.

const STAT_VOICE_NAMES := {
	"zeka": "Zeka", "sosyallik": "Sosyallik", "saglik": "Beden", "ruh": "Ruh", "finans": "Aile Serveti",
	"sicil": "Sicil", "sans": "Şans", "itibar": "İtibar", "para": "Cüzdan",
}

const VOICE_HIGH := {
	"zeka": ["Bunun cevabını biliyorsun. Hep biliyordun.", "Beynin bir satranç tahtası gibi; üç hamle ilerisini görüyorsun."],
	"sosyallik": ["Odadaki herkesin adını biliyorsun. Bu bir silah.", "Gülümse. Kapılar böyle açılır."],
	"saglik": ["Bedenin hazır. Kalbin sakin.", "Dün gece iyi uyudun; bu sabah dünya senin."],
	"ruh": ["İçinde sessiz, sağlam bir yer var. Oraya yaslan.", "Korkmuyorsun. Bu yeni bir his."],
	"sicil": ["Temiz bir geçmiş, en iyi avukattır.", "Kimse senin hakkında kötü bir şey söyleyemez."],
	"sans": ["Bugün zarlar senden yana; hissediyorsun.", "Evren bu sefer göz kırpıyor."],
	"itibar": ["Adın bir şey ifade ediyor artık.", "İnsanlar seni dinliyor. Bunu kullan."],
	"para": ["Cüzdan dolu. Para, sesi en yüksek argümandır.", "Bu sorunu parayla çözebilirsin. Çözmeli misin?"],
}

const VOICE_LOW := {
	"zeka": ["Kafanda bir sis var. Yanlış bir şey söyleyeceksin.", "Bunu anlamıyorsun ve herkes bunu fark edecek."],
	"sosyallik": ["Ellerin terliyor. Ne diyeceğini bilmiyorsun.", "Sesin titreyecek. Belki hiç konuşmasan?"],
	"saglik": ["Bedenin yorgun. Her adım bir pazarlık.", "Başın dönüyor; dün gece de uyumadın."],
	"ruh": ["Göğsünde bir ağırlık var. Kimse görmüyor.", "Neden uğraşıyorsun ki? diye fısıldıyor bir ses."],
	"sicil": ["Geçmişin peşini bırakmıyor. Dosyan kalın.", "Birileri seni hatırlıyor. İyi şeylerle değil."],
	"sans": ["Bu ara ne yapsan ters gidiyor. Bu da gidecek.", "Kara bulut tam tepende."],
	"itibar": ["Kimse senin sözüne güvenmiyor.", "Adın geçince insanlar gözlerini kaçırıyor."],
	"para": ["Cüzdanın boş. Bu odada en yoksul sensin.", "Hesap eksi. Her karar bir borç."],
}

## Belirli bayraklar ilgili stat'larla zar atılırken geçmişi hatırlatır.
const FLAG_VOICES := [
	{ "flag": "kopya_tutanagi", "stats": ["sicil", "sans", "zeka"], "text": "[Sicil] Lisedeki o kopya tutanağı hâlâ bir dosyada duruyor." },
	{ "flag": "gozalti", "stats": ["sicil", "sans"], "text": "[Sicil] Nezarethanedeki o geceyi unutmadın. Onlar da unutmadı." },
	{ "flag": "torpilli_akademisyen", "stats": ["sicil", "sosyallik", "itibar"], "text": "[İtibar] Kadroya nasıl girdiğini herkes biliyor, kimse söylemiyor." },
	{ "flag": "kayirdi", "stats": ["sicil", "itibar"], "text": "[Sicil] O imzaların altında başkalarının çocukları var. Bir gün biri dosyayı açar." },
	{ "flag": "eyvallahsiz", "stats": ["itibar", "sosyallik"], "text": "[İtibar] Kimseye eyvallahın yok. Bunu herkes biliyor; sevenler de, sevmeyenler de." },
	{ "flag": "cemaat_baglantisi", "stats": ["sicil", "sosyallik"], "text": "[Sicil] O ücretsiz yurt aslında hiç ücretsiz değildi." },
	{ "flag": "proje_odulu", "stats": ["zeka", "itibar"], "text": "[Zeka] Gazetedeki o fotoğrafı hatırla. Yapabildiğini biliyorsun." },
	{ "flag": "icralik", "stats": ["para", "sicil", "finans"], "text": "[Cüzdan] İcra memurunun kapıyı çaldığı sabahı hatırlıyor musun?" },
	{ "flag": "deprem_yasadi", "stats": ["ruh", "saglik"], "text": "[Ruh] Gece 4'te sallanan avize. Hâlâ bazen o saatte uyanıyorsun." },
	{ "flag": "ilk_ask", "stats": ["sosyallik", "rel:partner"], "text": "[Sosyallik] İlk aşkını hatırla; o zaman da korkmuştun ama gitmiştin." },
	{ "flag": "kotu_cevre", "stats": ["sicil", "saglik", "sosyallik"], "text": "[Sicil] Okulun arka bahçesindeki çocuklar şimdi neredeler acaba?" },
	{ "flag": "hukumet_degisti", "stats": ["sicil", "sosyallik", "itibar"], "text": "[İtibar] Rüzgâr değişti. Eski dostlar yeni düşman olabilir." },
]

const HINTS := [
	{ "stat": "sicil", "max": 35, "text": "Mahallede adın biraz çıkmış. Bakkal veresiye defterine bakarken seni süzüyor." },
	{ "stat": "sicil", "min": 85, "text": "Komşular çocuklarına seni örnek gösteriyor." },
	{ "stat": "sans", "min": 70, "text": "Bu aralar işler hep yolunda gidiyor, sanki biri seni kolluyor." },
	{ "stat": "sans", "max": 30, "text": "Bu ara ne yapsan ters gidiyor; kara kedi bile yolunu değiştiriyor." },
	{ "stat": "itibar", "min": 70, "text": "İnsanlar seni dinlerken telefonlarını bırakıyor." },
	{ "stat": "itibar", "max": 25, "text": "Toplantılarda sözün pek dinlenmiyor." },
	{ "stat": "siyasi_egilim", "min": 50, "text": "Akrabalar 'bizim çocuk sağlam' diyor; muhalif arkadaşların biraz mesafeli." },
	{ "stat": "siyasi_egilim", "max": -50, "text": "Bazı tanıdıklar seninle sosyal medyada etkileşime girmekten çekiniyor." },
	{ "stat": "ruh", "max": 25, "text": "Son zamanlarda sabahları yataktan çıkmak hiç olmadığı kadar zor." },
]

const FLAG_STORIES := {
	"torpilli_akademisyen": "Akademiye torpille girdi.",
	"akademisyen": "Akademisyenliğe kendi emeğiyle girdi.",
	"memur": "Devlet kapısında memur oldu.",
	"kadrodan_atildi": "Torpille girdiği kadrodan, iktidar değişince atıldı.",
	"mala_el_konuldu": "İhale parasıyla aldığı mülke, iktidar değişince el konuldu.",
	"varlik_kacirildi": "Ailenin mallarını akrabaların üstüne geçirdi.",
	"sicil_lekeli": "Adı bir soruşturma listesinde geçti.",
	"dayi": "Makamını eşe dosta kapı yaptı; kapısında kuyruk eksik olmadı.",
	"eyvallahsiz": "Koltuğundayken kimseye torpil yapmadı; bedelini bayram sofralarında ödedi.",
	"teftis_yedi": "Kayırdığı biri yüzünden müfettişe hesap verdi.",
	"icralik": "İcralık oldu.",
	"gozalti": "Öğrencilikte bir gece nezarette kaldı.",
	"kopya_tutanagi": "Lisede kopya tutanağı yedi.",
	"proje_odulu": "Lisede bilim ödülü kazandı.",
	"deprem_yasadi": "Büyük depremi yaşadı.",
	"askerlik_bitti": "Askerliğini tamamladı.",
	"cemaat_baglantisi": "Üniversitede bir cemaat yurdunda kaldı.",
	"dugun_kredisi": "Düğününü krediyle yaptı.",
	"kafe_sahibi": "Kendi kafesini açtı.",
	"viral": "Bir dönem sosyal medyada ünlü oldu.",
	"tukenmislik": "Tükenmişlikle boğuştu.",
	"terapi": "Terapiye gitti ve bundan utanmadı.",
	"zanaat": "Bir ustanın yanında çıraklıktan yetişti.",
	"acikogretim": "Kasada çalışırken açıköğretim okudu.",
	"kyk_borcu": "Öğrenim kredisiyle okudu; borcu yıllarca peşinden geldi.",
	"staj_yapti": "İlk 'stajını' babasının tanıdığının yanında yaptı.",
	"torpilli_is": "İlk işine bir tanıdığın telefonuyla girdi.",
	"kedi": "Bir kediye ev oldu.",
	"torun": "Torununu şımartmayı ihmal etmedi.",
	"vasiyet_cocuk": "Nesi varsa çocuğuna bıraktı.",
	"vasiyet_vakif": "Mirasını bir burs vakfına bağışladı.",
	"takdir_aldi": "Okulda takdir belgesi aldı; karne buzdolabında yıllarca asılı kaldı.",
	"sakiz_caldi": "Çocukken bakkaldan sakız çaldı; o kartlar hâlâ bir kutuda.",
	"bisiklet": "Kumbarasını kesip ilk bisikletini aldı.",
	"ansiklopedi": "Kumbarasından çıkan parayla ansiklopedi aldı, hepsini okudu.",
	"okulu_birakti": "Üniversiteyi bırakıp kendi yolunu çizdi.",
	"sanayi_yolu": "Sanayide çıraklıktan yetişti.",
	"sorulu_dershane": "Soruları önceden 'bilen' bir dershaneye gitti.",
	"ilk_ask": "İlk aşkına açıldığı günü hiç unutmadı.",
	"ilk_adimi_gordu": "Çocuğunun ilk adımını kendi gözleriyle gördü.",
	"masal_okudu": "Çocuğuna her akşam masal okudu.",
	"cocuk_uni_iyi": "Çocuğu iyi bir üniversiteye yerleşti.",
	"apartman_yoneticisi": "Bir dönem apartman yöneticiliği yaptı; bunu da atlattı.",
}

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


## Oyun bitti mi? Bittiyse nedenini döndürür.
func check_ending() -> String:
	var s := GameState
	if s.game_over:
		return s.ending_reason
	var reason := ""
	if s.flags.has("yurt_disi"):
		reason = "goc"
	elif s.death_pending:
		reason = "olum"
	if reason != "":
		s.game_over = true
		s.ending_reason = reason
	return reason


func _farewell() -> String:
	var age := GameState.get_age()
	if age >= 90:
		return "Mahallede herkes onu tanıyordu; asırlık bir çınar gibi."
	if age >= 75:
		return "Uzun, inişli çıkışlı bir hayatın sonunda, sessizce."
	if age >= 60:
		return "Daha anlatacak hikâyeleri vardı."
	return "Erken gitti; sağlığı ona yetişemedi."


func life_title() -> String:
	var s := GameState
	var f: Array = s.flags
	if f.has("yurt_disi"):
		return "Beyin Göçü Mezunu"
	if f.has("torpilli_akademisyen") and f.has("hukumet_degisti"):
		return "Rüzgâra Göre Dönen Akademisyen"
	if f.has("torpilli_akademisyen"):
		return "Torpil Kralı"
	if f.has("sicil_lekeli"):
		return "Listede Adı Geçen"
	if s.get_value("yozlasma") >= 60:
		return "Zarf Ustası"
	if s.kayirma >= 4:
		return "Herkesin Dayısı"
	if f.has("eyvallahsiz"):
		return "Eyvallahsız"
	if f.has("torpil_kullandi") and s.get_value("yozlasma") <= s.YOZLASMA_ESIGI:
		return "Vicdanı Sızlayan Torpilli"
	if s.money < 0 or f.has("icralik"):
		return "İcralık Hayalperest"
	if s.asset_tier("ev") > 0 and f.has("evli") and f.has("cocuk"):
		return "Klasik Zargonya Ailesi"
	if f.has("memur"):
		return "Devlet Kapısında Güvende"
	if s.has_job() and int(s.job["salary"]) < s.scaled(320):
		return "Beyaz Yakalı Proleter"
	if s.get_value("zeka") >= 80:
		return "Mahallenin Dâhisi"
	if s.get_value("sosyallik") >= 80:
		return "Herkesin Tanıdığı"
	if s.get_value("ruh") < 25:
		return "Yorgun Savaşçı"
	return "Sıradan Bir Zargonyalı"


func life_score() -> int:
	var s := GameState
	var stat_avg := (s.get_value("zeka") + s.get_value("sosyallik") + s.get_value("saglik") + s.get_value("ruh")) / 4.0
	var wealth := clampf((s.money + s.portfolio_value()) / float(s.scaled(1000)), -20.0, 30.0)
	var bonds := 0.0
	for r in s.relationships.values():
		bonds += int(r["bond"]) / 20.0
	return int(stat_avg + wealth + bonds + s.get_value("itibar") / 5.0)


func build_summary() -> Dictionary:
	var s := GameState
	var lines: Array = []
	var intro := "%s, %d yaşında." % [s.character_name, s.get_age()]
	if s.ending_reason == "goc":
		intro += " Bir sabah tek bavulla havaalanına gitti ve Zargonya'ya bir daha dönmedi."
	elif s.ending_reason == "olum":
		intro = "%s, %d yaşında hayata gözlerini yumdu. %s" % [s.character_name, s.get_age(), _farewell()]
	lines.append(intro)
	var origin := int(s.family.get("origin", 2))
	var now := s.wealth_tier()
	if now == origin:
		lines.append("%s bir ailede doğdu ve öyle kaldı." % s.wealth_name(origin))
	else:
		lines.append("%s bir ailede doğdu; aile bir gün %s oldu." % [s.wealth_name(origin), s.wealth_name(now).to_lower()])

	var edu := "Üniversiteye hiç yerleşemedi."
	for t in [["uni_iyi", "İyi bir üniversiteden"], ["uni_orta", "Orta halli bir üniversiteden"], ["uni_kotu", "Taşradaki yeni bir üniversiteden"]]:
		if s.flags.has(t[0]):
			edu = "%s mezun oldu (%s)." % [t[1], _bolum_name()]
	lines.append(edu)

	if s.pension > 0:
		lines.append("Emekliydi; haftalık %s aylık alıyordu." % s.zl(s.pension))
	elif s.has_job():
		lines.append("İşi: %s, haftalık %s." % [s.job["title"], s.zl(int(s.job["salary"]))])
	else:
		lines.append("Son günlerinde işsizdi.")
	var money_parts: Array = ["Cebinde %s" % s.zl(s.money)]
	if s.portfolio_value() > 0:
		money_parts.append("yatırımlarında %s" % s.zl(s.portfolio_value()))
	if not s.loans.is_empty():
		money_parts.append("%d taksiti süren kredisi" % s.loans.size())
	lines.append("%s vardı. %s." % [", ".join(money_parts), s.LIVING_COSTS[s.living]["label"]])
	# Bugünün parasıyla ne demek: çocukken bir bardak çay kaç ZL idiyse
	var tea := maxi(1, s.scaled(20))
	if s.money > tea * 10:
		lines.append("(Bu, o günün fiyatlarıyla aşağı yukarı %s bardak çay ediyordu.)" % _thousands(s.money / tea))
	match s.asset_tier("ev"):
		1: lines.append("Kendi gecekondusu vardı; tapusu olmasa da evi evdi.")
		2: lines.append("Bir ev sahibi oldu; Zargonya'da bu küçük bir mucize.")
		3: lines.append("Bahçeli bir evde yaşadı; komşular onu kıskanırdı.")
		4: lines.append("Bir villası vardı; nasıl aldığını soran olmadı, soran da cevap alamadı.")
	match s.asset_tier("araba"):
		1: lines.append("Kapısının önünde eski ama sadık bir araba duruyor.")
		2: lines.append("Kapısının önünde bir araba duruyor.")
		3: lines.append("Lüks arabası mahallede her geçişinde perdeleri araladı.")

	var rel_line: Array = []
	for id in s.relationships.keys():
		var r: Dictionary = s.relationships[id]
		match String(r["type"]):
			"es":
				rel_line.append("%s ile evli" % r["name"])
			"partner":
				rel_line.append("%s ile birlikte" % r["name"])
			"cocuk":
				rel_line.append("%s adında bir çocuğu var" % r["name"])
	if rel_line.is_empty():
		rel_line.append("yalnız yaşıyor")
	lines.append("Özel hayatı: " + ", ".join(rel_line) + ".")
	var anne := s.get_rel_bond("anne")
	if anne >= 0:
		lines.append("Annesiyle arası %s." % ("çok iyi" if anne >= 70 else ("idare eder" if anne >= 40 else "soğuk")))

	if s.hayal != "":
		lines.append("Çocukken hayali %s idi; %s. Hayatı boyunca %d yıldız topladı, %d yıllık hedef tutturdu." % [
			Goals.dream_title().to_lower(), "o hayal gerçek oldu" if Goals.dream_done() else "hayal yarım kaldı", s.yildiz, s.hedefler_tamam])
	if s.kayirma + s.reddetme > 0:
		lines.append("Makamındayken kapısını çalan yakınlarından %d kişiyi kayırdı, %d kişiyi geri çevirdi." % [s.kayirma, s.reddetme])

	var stories: Array = []
	for flag in FLAG_STORIES.keys():
		if s.flags.has(flag):
			stories.append(FLAG_STORIES[flag])
	if not stories.is_empty():
		lines.append("\nHayatından notlar:\n- " + "\n- ".join(stories))

	lines.append("\nUNVAN: \"%s\"" % life_title())
	lines.append("Hayat puanı: %d" % life_score())
	return { "title": "HAYAT GAZETESİ — Özel Sayı", "description": "\n".join(lines) }


func _thousands(n: int) -> String:
	return GameState.zl(n).replace(" ZL", "")


func _bolum_name() -> String:
	var names := { "bolum_tip": "Tıp", "bolum_hukuk": "Hukuk", "bolum_muhendislik": "Mühendislik", "bolum_ogretmenlik": "Öğretmenlik", "bolum_isletme": "İşletme" }
	for k in names.keys():
		if GameState.flags.has(k):
			return names[k]
	return "bölüm bilinmiyor"


## Olaydaki zar statlarına göre karakterin içinden geçen sesler (en fazla 3).
func get_inner_voices(ev: Dictionary) -> Array:
	var s := GameState
	var check_stats: Array = []
	for c in ev.get("choices", []):
		if c.has("check"):
			var st: String = c["check"].get("stat", "")
			if not check_stats.has(st):
				check_stats.append(st)
		if c.has("cost") and not check_stats.has("para"):
			check_stats.append("para")

	var voices: Array = []
	for v in ev.get("voices", []):
		if v.has("if_flag") and not s.flags.has(v["if_flag"]):
			continue
		if v.has("if") and not EventEngine.conditions_ok(v["if"]):
			continue
		voices.append(String(v.get("text", "")))

	for fv in FLAG_VOICES:
		if s.flags.has(fv["flag"]):
			for st in fv["stats"]:
				if check_stats.has(st):
					voices.append(fv["text"])
					break

	for st in check_stats:
		if st.begins_with("rel:"):
			var bond := s.get_rel_bond(st.substr(4))
			if bond >= 70:
				voices.append("[Kalp] %s sana güveniyor. Bu güveni hissediyorsun." % s.get_rel_name(st.substr(4)))
			elif bond >= 0 and bond <= 30:
				voices.append("[Kalp] %s ile aranızda görünmez bir duvar var." % s.get_rel_name(st.substr(4)))
			continue
		var val := s.get_value(st)
		if st == "para":
			val = 75 if s.money > s.scaled(3000) else (20 if s.money < s.scaled(200) else 50)
		var pool: Array = []
		if val >= 70 and VOICE_HIGH.has(st):
			pool = VOICE_HIGH[st]
		elif val <= 30 and VOICE_LOW.has(st):
			pool = VOICE_LOW[st]
		if not pool.is_empty():
			voices.append("[%s] %s" % [STAT_VOICE_NAMES.get(st, st), pool[_rng.randi_range(0, pool.size() - 1)]])

	return voices.slice(0, 3)


## Ara sıra gizli statlar hakkında dolaylı bir ipucu döndürür (yoksa "").
func weekly_hint() -> String:
	if _rng.randf() > 0.025:
		return ""
	var candidates: Array = []
	for h in HINTS:
		var v := GameState.get_value(h["stat"])
		if h.has("min") and v < int(h["min"]):
			continue
		if h.has("max") and v > int(h["max"]):
			continue
		candidates.append(h["text"])
	if candidates.is_empty():
		return ""
	return candidates[_rng.randi_range(0, candidates.size() - 1)]
