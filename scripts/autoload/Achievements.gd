extends Node

## Hayatlar arası kalıcı başarımlar. ID'ler ileride Steamworks başarımlarıyla eşlenebilir.

signal unlocked(achievement_name: String)

const SAVE_PATH := "user://zargonya_achievements.json"

var _unlocked: Dictionary = {}
var _defs: Array = []


func _ready() -> void:
	_define()
	_load()


func _define() -> void:
	var s := GameState
	_defs = [
		{ "id": "bedelli", "name": "Parayla Askerlik", "desc": "Bedelli askerlik ücretini öde.", "ending": false, "check": func(): return s.flags.has("bedelli_odedi") },
		{ "id": "torpil", "name": "Torpil Kralı", "desc": "Torpille akademisyen ol.", "ending": false, "check": func(): return s.flags.has("torpilli_akademisyen") },
		{ "id": "hayal_gercek", "name": "Çocukluk Hayali", "desc": "7 yaşında seçtiğin hayali gerçekleştir.", "ending": false, "check": func(): return s.flags.has("hayal_gercek") },
		{ "id": "yildiz_15", "name": "Yıldız Defteri", "desc": "Bir hayatta 15 yıldız topla.", "ending": false, "check": func(): return s.yildiz >= 15 },
		{ "id": "kat_ustasi", "name": "Kat Ustası", "desc": "Bir hayatta 10 kat bulmacası çöz.", "ending": false, "check": func(): return s.bulmaca_cozulen >= 10 },
		{ "id": "ucak_kaptani", "name": "Kaptan", "desc": "Kağıt uçak yarışını kazan.", "ending": false, "check": func(): return s.flags.has("ucak_sampiyonu") },
		{ "id": "dayi", "name": "Dayı", "desc": "Makamını kullanıp üç kişiyi kayır.", "ending": false, "check": func(): return s.kayirma >= 3 },
		{ "id": "eyvallahsiz", "name": "Eyvallahsız", "desc": "Hiç kimseyi kayırmadan üç torpil talebini geri çevir.", "ending": false, "check": func(): return s.flags.has("eyvallahsiz") },
		{ "id": "memur", "name": "Devlet Kapısı", "desc": "Memur ol.", "ending": false, "check": func(): return s.flags.has("memur") },
		{ "id": "ev_sahibi", "name": "Ev Sahibi", "desc": "Zargonya'da bir ev sahibi ol.", "ending": false, "check": func(): return s.asset_tier("ev") > 0 },
		{ "id": "aile", "name": "Yuva", "desc": "Evlen ve çocuk sahibi ol.", "ending": false, "check": func(): return s.flags.has("evli") and s.flags.has("cocuk") },
		{ "id": "tefeci", "name": "Tefeciden Kurtulan", "desc": "Tefeci borcunu kapat.", "ending": false, "check": func(): return s.flags.has("tefeci_odendi") },
		{ "id": "icralik", "name": "İcra Memuru Tanıdık", "desc": "İcralık ol.", "ending": false, "check": func(): return s.flags.has("icralik") },
		{ "id": "beyin_gocu", "name": "Beyin Göçü", "desc": "Yurt dışına göç et.", "ending": false, "check": func(): return s.flags.has("yurt_disi") },
		{ "id": "tarih", "name": "Tarihe Tanıklık", "desc": "Bir iktidar değişimi gör.", "ending": false, "check": func(): return s.government_changes >= 1 },
		{ "id": "kripto", "name": "Kripto Balinası", "desc": "Kripto portföyün 20.000 ZL (bugünün parasıyla) üstüne çıksın.", "ending": false, "check": func(): return float(s.investments.get("kripto", 0.0)) >= s.scaled(20000) },
		{ "id": "viral", "name": "Bir Günlük Ünlü", "desc": "Sosyal medyada viral ol.", "ending": false, "check": func(): return s.flags.has("viral") },
		{ "id": "terapi", "name": "Yardım İstemek Cesarettir", "desc": "Terapiye git.", "ending": false, "check": func(): return s.flags.has("terapi") },
		{ "id": "dahi", "name": "Mahallenin Dâhisi", "desc": "Zekan 90'a ulaşsın.", "ending": false, "check": func(): return s.get_value("zeka") >= 90 },
		{ "id": "temiz_sicil", "name": "Pırlanta Gibi", "desc": "Hayatını temiz bir sicille bitir.", "ending": true, "check": func(): return s.get_value("sicil") >= 85 },
		{ "id": "borcsuz", "name": "Borçsuz Yaşam", "desc": "30 yaşına borçsuz ve artıda gel.", "ending": true, "check": func(): return s.loans.is_empty() and s.money > 0 and not s.flags.has("icralik") },
		{ "id": "sosyal", "name": "Sosyal Kelebek", "desc": "Hayatını en az 3 arkadaşla bitir.", "ending": true, "check": func(): return _count_friends() >= 3 },
		{ "id": "zor_mod", "name": "Zargonya'da Hayatta Kalmak", "desc": "'Zargonya Gerçekleri' zorluğunda sona ulaş.", "ending": true, "check": func(): return s.difficulty == "gercekler" },
		{ "id": "ceyrek_milyon", "name": "Çeyrek Milyon", "desc": "Para + yatırımların 250.000 ZL'yi geçsin.", "ending": false, "check": func(): return s.money + s.portfolio_value() >= 250000 },
	]


func _count_friends() -> int:
	var n := 0
	for r in GameState.relationships.values():
		if r["type"] == "arkadas":
			n += 1
	return n


## Yeni açılan başarımların adlarını döndürür.
func check(at_ending: bool = false) -> Array:
	var newly: Array = []
	for d in _defs:
		if _unlocked.has(d["id"]):
			continue
		if d["ending"] and not at_ending:
			continue
		if d["check"].call():
			_unlocked[d["id"]] = true
			newly.append(d["name"])
			unlocked.emit(d["name"])
	if not newly.is_empty():
		_save()
	return newly


func unlocked_count() -> int:
	return _unlocked.size()


func total_count() -> int:
	return _defs.size()


func list_text() -> String:
	var lines: Array = []
	for d in _defs:
		lines.append("%s %s — %s" % ["[✓]" if _unlocked.has(d["id"]) else "[ ]", d["name"], d["desc"]])
	return "\n".join(lines)


func _load() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		f.close()
		if parsed is Dictionary:
			_unlocked = parsed


func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_unlocked))
		f.close()
