extends SceneTree

## Olay verisi denetimi: data/events/*.json içindeki yazım ve bağlantı hatalarını yakalar.
## Kullanım: godot --headless -s res://tools/test_olay_verisi.gd

const COND_KEYS := ["min_age", "max_age", "stage", "stages", "exam_system", "gender", "family_stance", "family_min_closeness",
	"election_within", "can_torpil", "makam", "makams", "min_makam_weeks", "min", "max", "flags_all", "flags_none", "flags_any",
	"has_asset", "no_asset", "living", "livings", "not_living", "has_job", "has_rel", "no_rel", "cocuk_yas", "hayal_bitmedi"]
const OUTCOME_KEYS := ["text", "requires", "hide_locked", "check", "effects", "cost", "cost_policy", "invest", "sell_all", "add_loan",
	"sell_asset", "set_asset", "add_rel", "set_rel_type", "remove_rel", "torpil", "rusvet", "yozlas", "kayir", "reddet",
	"family_closeness", "baglanti", "set_living", "set_job", "quit_job", "salary_raise", "rent_increase", "retire",
	"set_life_stage", "set_exam_system", "schedule", "set_flags", "clear_flags", "exam", "result_text", "vote", "count",
	"enerji", "yer", "end_day", "hayal", "ucak", "ucak_sonuc", "bulmaca",
	"rastgele", "agirlik", "cesaret", "kader", "baslik", "stat", "kumbara", "yapilandir"]
const EVENT_KEYS := ["id", "type", "title", "description", "choices", "conditions", "probability", "cooldown_weeks", "once",
	"trigger_age", "voices", "critical_day", "isteyen", "no_log", "yilda_en_fazla"]
const TYPES := ["random", "scheduled", "decision", "milestone", "manual"]
const PLACEHOLDERS := ["isteyen", "makam", "patron", "tutar"]

var _started := false
var _fails := 0
var _engine
var _gs


func _process(_delta: float) -> bool:
	if _started:
		return true
	_started = true
	_engine = root.get_node("EventEngine")
	_gs = root.get_node("GameState")
	_gs.reset_new_game("female", "normal", "Test", "ayse")
	var n := 0
	for id in _engine.events.keys():
		_check_event(_engine.events[id])
		n += 1
	_check_event(root.get_node("Politics").build_election_event().merged({ "type": "manual", "critical_day": root.get_node("Politics").ELECTION_DAY }, true))
	print("  %d olay denetlendi" % n)
	print("SONUÇ: %s" % ("BAŞARILI" if _fails == 0 else "%d HATA" % _fails))
	quit(1 if _fails > 0 else 0)
	return true


func _fail(id: String, msg: String) -> void:
	_fails += 1
	print("  HATA %s: %s" % [id, msg])


func _check_event(ev: Dictionary) -> void:
	var id := String(ev.get("id", "?"))
	for k in ev.keys():
		if not EVENT_KEYS.has(k):
			_fail(id, "tanınmayan olay alanı '%s'" % k)
	if not TYPES.has(String(ev.get("type", ""))):
		_fail(id, "tanınmayan tür '%s'" % ev.get("type", ""))
	if String(ev.get("title", "")) == "" or String(ev.get("description", "")) == "":
		_fail(id, "başlık ya da açıklama boş")
	if ev.get("type", "") == "random" and float(ev.get("probability", 0.0)) <= 0.0:
		_fail(id, "rastgele olayın olasılığı yok")
	if (ev.get("type", "") == "milestone" or ev.get("type", "") == "decision") and not ev.has("trigger_age"):
		_fail(id, "trigger_age yok; hiç tetiklenmez")
	_check_cond(id, ev.get("conditions", {}))
	for v in ev.get("voices", []):
		_check_cond(id, v.get("if", {}))
	var guarded: Array = (ev.get("conditions", {}).get("has_rel", []) as Array).duplicate()
	_check_text(id, String(ev.get("title", "")) + " " + String(ev.get("description", "")), guarded, ev)
	_check_choices(id, ev.get("choices", []), guarded, ev)
	var cd: Dictionary = ev.get("critical_day", {})
	if not cd.is_empty():
		if cd.has("yer") and not CityMap.has_place(String(cd["yer"])):
			_fail(id, "critical_day.yer haritada yok: %s" % cd["yer"])
		for phase in ["sabah", "aksam"]:
			var p: Dictionary = cd.get(phase, {})
			if p.is_empty():
				_fail(id, "kritik günün '%s' aşaması yok" % phase)
				continue
			_check_choices(id + "/" + phase, p.get("choices", []), guarded, ev)
			var free := false
			for c in p.get("choices", []):
				free = free or (not c.has("enerji") and not c.has("requires") and not c.has("cost"))
			if not free:
				_fail(id + "/" + phase, "enerjisiz ve şartsız bir seçenek yok")


func _check_choices(id: String, choices: Array, guarded: Array, ev: Dictionary) -> void:
	if choices.is_empty():
		_fail(id, "seçenek yok")
	for c in choices:
		if String(c.get("text", "")) == "":
			_fail(id, "metinsiz seçenek")
		var local: Array = guarded.duplicate()
		local.append_array(c.get("requires", {}).get("has_rel", []))
		_check_text(id, String(c.get("text", "")), local, ev)
		_check_outcome(id, c)
		if c.has("check"):
			var chk: Dictionary = c["check"]
			var stat := String(chk.get("stat", ""))
			if not (stat.begins_with("rel:") or _gs.stats.has(stat) or _gs.hidden_stats.has(stat)):
				_fail(id, "zar atılan stat tanınmıyor: '%s'" % stat)
			for branch in ["success", "fail"]:
				if not chk.has(branch):
					_fail(id, "zarın '%s' sonucu yok" % branch)
				else:
					_check_outcome(id, chk[branch])
					_check_text(id, String(chk[branch].get("text", "")), local, ev)


func _check_outcome(id: String, o: Dictionary) -> void:
	for k in o.keys():
		if not OUTCOME_KEYS.has(k) and k != "success" and k != "fail":
			_fail(id, "tanınmayan sonuç alanı '%s'" % k)
	_check_cond(id, o.get("requires", {}))
	for k in o.get("effects", {}).keys():
		var key := String(k)
		if not (key == "para" or key.begins_with("rel:") or _gs.stats.has(key) or _gs.hidden_stats.has(key) or _gs.zargonya.has(key)):
			_fail(id, "tanınmayan etki '%s'" % key)
	if o.has("schedule"):
		var target := String(o["schedule"].get("event_id", ""))
		if not _engine.events.has(target):
			_fail(id, "olmayan olaya zamanlama: '%s'" % target)
		elif o["schedule"].get("isteyen", false) != _engine.events[target].get("isteyen", false):
			_fail(id, "'%s' zamanlaması ile hedef olayın 'isteyen' ayarı uyuşmuyor" % target)
	if o.has("hayal") and not root.get_node("Goals").DREAMS.has(String(o["hayal"])):
		_fail(id, "tanınmayan hayal: '%s'" % o["hayal"])
	if o.has("rastgele"):
		if (o["rastgele"] as Array).size() < 2:
			_fail(id, "rastgele en az iki sonuç ister")
		for r in o["rastgele"]:
			_check_outcome(id, r)
	if o.has("cesaret"):
		for branch in ["success", "fail"]:
			if not o["cesaret"].has(branch):
				_fail(id, "cesaretin '%s' sonucu yok" % branch)
			else:
				_check_outcome(id, o["cesaret"][branch])
	if o.has("kader"):
		if (o["kader"] as Array).size() < 3:
			_fail(id, "kader kartları en az üç kart ister")
		for c in o["kader"]:
			if String(c.get("baslik", "")) == "":
				_fail(id, "kader kartının başlığı yok")
			if c.has("stat") and not _gs.stats.has(String(c["stat"])):
				_fail(id, "kader kartında tanınmayan stat '%s'" % c["stat"])
			_check_outcome(id, c)
	if o.has("bulmaca"):
		var b: Dictionary = o["bulmaca"]
		if not ["kolay", "orta", "zor"].has(String(b.get("zorluk", ""))):
			_fail(id, "bulmaca zorluğu tanınmıyor: '%s'" % b.get("zorluk", ""))
		for branch in ["success", "fail"]:
			if not b.has(branch):
				_fail(id, "bulmacanın '%s' sonucu yok" % branch)
			else:
				_check_outcome(id, b[branch])
	if o.has("ucak"):
		var res: Dictionary = o.get("ucak_sonuc", {})
		for place in ["1", "2", "3", "4"]:
			if not res.has(place):
				_fail(id, "kağıt uçak sonucunda %s. sıra yok" % place)
			else:
				_check_outcome(id, res[place])
	if o.has("yer") and not CityMap.has_place(String(o["yer"])):
		_fail(id, "haritada olmayan yer: '%s'" % o["yer"])
	if o.has("set_living") and not _gs.LIVING_COSTS.has(String(o["set_living"])):
		_fail(id, "tanınmayan yaşam yeri: '%s'" % o["set_living"])
	for kind in o.get("set_asset", {}).keys():
		if not _gs.ASSET_TIERS.has(String(kind)):
			_fail(id, "tanınmayan varlık: '%s'" % kind)
	for kind in o.get("invest", {}).keys():
		if not _gs.investments.has(String(kind)):
			_fail(id, "tanınmayan yatırım: '%s'" % kind)


func _check_cond(id: String, cond: Dictionary) -> void:
	for k in cond.keys():
		if not COND_KEYS.has(k):
			_fail(id, "tanınmayan koşul '%s'" % k)
	for mm in ["min", "max"]:
		for k in cond.get(mm, {}).keys():
			var key := String(k)
			if not (key in ["para", "ev", "araba", "kayirma", "reddetme"] or key.begins_with("rel:") or _gs.stats.has(key)
					or _gs.hidden_stats.has(key) or _gs.zargonya.has(key)):
				_fail(id, "tanınmayan %s anahtarı '%s'" % [mm, key])
	if cond.has("makams"):
		for m in cond["makams"]:
			if not _gs.MAKAM_NAMES.has(String(m)):
				_fail(id, "tanınmayan makam '%s'" % m)


## {isim} yer tutucuları: motorun doldurabildiği bir ad olmalı; "isteyen" yalnızca isteyen olaylarında kullanılır.
func _check_text(id: String, text: String, _guarded: Array, ev: Dictionary) -> void:
	var re := RegEx.new()
	re.compile("\\{(\\w+)\\}")
	for m in re.search_all(text):
		var name := m.get_string(1)
		if name == "isteyen":
			if not ev.get("isteyen", false):
				_fail(id, "{isteyen} kullanılmış ama olayda \"isteyen\": true yok")
		elif not (PLACEHOLDERS.has(name) or _gs.REL_FALLBACK_NAMES.has(name)):
			_fail(id, "doldurulamayan yer tutucu {%s}" % name)
