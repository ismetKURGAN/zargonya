extends Node

## Hayal ve yıllık hedefler: oyuncuya her an "neye çalışıyorum" sorusunun cevabını verir.
##  - Hayal: 7 yaşında "Büyüyünce ne olacaksın?" sorusuyla seçilir; adım adım ilerler, gerçekleşince kutlanır.
##  - Yıllık hedef: her doğum gününde haftalık planla ulaşılabilecek küçük bir hedef verilir.
##    Yıl bitmeden tutturulursa yıldız ve küçük bir ödül kazanılır.
## Durum GameState'te saklanır (hayal, hayal_adim, yildiz, hedef).

## Her hayal: başlık, kısa ad ve adımlar. Her adım [etiket, koşul]. Son adım hayalin kendisidir.
var DREAMS := {
	"doktor": { "title": "Doktor olmak", "short": "Doktor", "steps": [
		["Zeka 65'e ulaş", func(s): return s.get_value("zeka") >= 65],
		["Tıp fakültesini kazan", func(s): return s.flags.has("bolum_tip")],
		["Hekim ol", func(s): return _title(s).contains("hekim") or _title(s).contains("doktor")],
	] },
	"ogretmen": { "title": "Öğretmen olmak", "short": "Öğretmen", "steps": [
		["Zeka 55'e ulaş", func(s): return s.get_value("zeka") >= 55],
		["Öğretmenlik bölümüne gir", func(s): return s.flags.has("bolum_ogretmenlik")],
		["Kadrolu öğretmen ol", func(s): return _title(s) == "öğretmen"],
	] },
	"hakim": { "title": "Hakim olmak", "short": "Hakim", "steps": [
		["Zeka 60'a ulaş", func(s): return s.get_value("zeka") >= 60],
		["Hukuk fakültesine gir", func(s): return s.flags.has("bolum_hukuk")],
		["Cübbeyi giy: hakim ol", func(s): return _title(s).contains("hakim")],
	] },
	"muhendis": { "title": "Mühendis olmak", "short": "Mühendis", "steps": [
		["Zeka 60'a ulaş", func(s): return s.get_value("zeka") >= 60],
		["Mühendisliğe gir", func(s): return s.flags.has("bolum_muhendislik")],
		["Mühendis olarak çalış", func(s): return _title(s).contains("mühendis")],
	] },
	"zengin": { "title": "Zengin olmak", "short": "Zengin", "steps": [
		["Kumbarada 1.000 ZL", func(s): return _worth(s) >= s.scaled(1000)],
		["20.000 ZL servet", func(s): return _worth(s) >= s.scaled(20000)],
		["100.000 ZL servet", func(s): return _worth(s) >= s.scaled(100000)],
	] },
	"aile": { "title": "Mutlu bir aile kurmak", "short": "Aile", "steps": [
		["Bir sevgili bul", func(s): return _has_type(s, "partner") or _has_type(s, "es")],
		["Evlen", func(s): return _has_type(s, "es")],
		["Çocuğun olsun, evin mutlu olsun", func(s): return _has_type(s, "es") and _has_type(s, "cocuk") and s.get_value("ruh") >= 55],
	] },
	"unlu": { "title": "Ünlü olmak", "short": "Ünlü", "steps": [
		["Sosyallik 65'e ulaş", func(s): return s.get_value("sosyallik") >= 65],
		["Adın duyulsun (itibar 65)", func(s): return s.get_value("itibar") >= 65],
		["Herkes seni tanısın (itibar 85)", func(s): return s.get_value("itibar") >= 85],
	] },
	# Yetişkinlikte seçilebilen hayaller (Geç Kalmış Hayaller olayıyla)
	"ev": { "title": "Kendi evim olsun", "short": "Ev", "steps": [
		["Kenarda 20.000 ZL olsun", func(s): return _worth(s) >= s.scaled(20000)],
		["Tapuyu al: kendi evin", func(s): return s.asset_tier("ev") > 0],
		["Evde borçsuz otur", func(s): return s.asset_tier("ev") > 0 and s.loans.is_empty()],
	] },
	"patron": { "title": "Kendi işimin patronu olmak", "short": "Patron", "steps": [
		["Çevreni genişlet (bağlantı 40)", func(s): return s.get_value("baglanti") >= 40],
		["Kendi işini kur", func(s): return _title(s).contains("sahibi") or s.flags.has("esnaf_yolu") or s.flags.has("serbest_yolu")],
		["İşin büyüsün (piyasanın 2 katı kazan)", func(s): return int(s.job.get("salary", 0)) >= 2 * s.market_wage()],
	] },
	"huzur": { "title": "Huzurlu bir hayat", "short": "Huzur", "steps": [
		["Ruhun 65'e çıksın", func(s): return s.get_value("ruh") >= 65],
		["Sağlığın 65'e çıksın", func(s): return s.get_value("saglik") >= 65],
		["İkisi birden 75", func(s): return s.get_value("ruh") >= 75 and s.get_value("saglik") >= 75],
	] },
}
const DREAM_ORDER := ["doktor", "ogretmen", "hakim", "muhendis", "zengin", "aile", "unlu", "ev", "patron", "huzur"]

## Yıllık hedef havuzu. make(s) hedefi oyuncunun bugünkü durumuna göre kurar; null dönerse uygun değil.
## Hedef sözlüğü: { id, text, hint, key, target, kind }  kind: "stat" | "money" | "rel" | "debt"
const STAT_GOALS := {
	"zeka": ["Karneyi parlat: Zeka'nı %s çıkar", "Akşamları ders çalış"],
	"sosyallik": ["Yeni dostlar edin: Sosyallik'i %s çıkar", "Sosyalleşmeye vakit ayır"],
	"saglik": ["Formunu topla: Sağlık'ı %s çıkar", "Hafta sonu dinlen / spor yap"],
	"ruh": ["Kendine iyi bak: Ruh'unu %s çıkar", "Dinlen ya da sevdiklerine vakit ayır"],
}
const STAR_REWARDS := [
	["ruh", 3, "içine bir ferahlık doldu"], ["sans", 3, "şansın açıldı"], ["itibar", 2, "çevrende takdir gördün"],
	["sosyallik", 2, "özgüvenin arttı"], ["zeka", 2, "kendine güvenin arttı"],
]

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


static func _title(s) -> String:
	return String(s.job.get("title", "")).to_lower()


static func _worth(s) -> int:
	return s.money + s.portfolio_value()


static func _has_type(s, t: String) -> bool:
	for r in s.relationships.values():
		if r["type"] == t:
			return true
	return false


func set_dream(id: String) -> void:
	GameState.hayal = id if DREAMS.has(id) else ""
	GameState.hayal_adim = 0


func dream_title() -> String:
	return String(DREAMS.get(GameState.hayal, {}).get("title", ""))


## [{label, done}] ve kaçıncı adımda olunduğu.
func dream_steps() -> Array:
	var d: Dictionary = DREAMS.get(GameState.hayal, {})
	var out: Array = []
	var i := 0
	for st in d.get("steps", []):
		out.append({ "label": st[0], "done": i < GameState.hayal_adim })
		i += 1
	return out


func dream_done() -> bool:
	var d: Dictionary = DREAMS.get(GameState.hayal, {})
	return not d.is_empty() and GameState.hayal_adim >= (d["steps"] as Array).size()


func goal_progress() -> float:
	var g: Dictionary = GameState.hedef
	if g.is_empty():
		return 0.0
	var start := float(g.get("start", 0))
	var target := float(g.get("target", 1))
	var now := float(_goal_value(g))
	if target == start:
		return 1.0 if now >= target else 0.0
	return clampf((now - start) / (target - start), 0.0, 1.0)


func goal_value_text() -> String:
	var g: Dictionary = GameState.hedef
	if g.is_empty():
		return ""
	var v := _goal_value(g)
	if g["kind"] == "money" or g["kind"] == "debt":
		return "%d ZL / %d ZL" % [v, int(g["target"])]
	return "%d / %d" % [v, int(g["target"])]


func _goal_value(g: Dictionary) -> int:
	match String(g.get("kind", "")):
		"money", "debt":
			return GameState.money
		"rel":
			return maxi(0, GameState.get_rel_bond(String(g["key"])))
		_:
			return GameState.get_value(String(g["key"]))


func _goal_met(g: Dictionary) -> bool:
	if g.is_empty() or g.get("done", false):
		return false
	if g["kind"] == "rel" and not GameState.relationships.has(String(g["key"])):
		return false
	return _goal_value(g) >= int(g["target"])


## Yeni yıl için hedef seçer. Son hedefle aynı türü vermemeye çalışır.
func new_goal() -> Dictionary:
	var s := GameState
	var age := s.get_age()
	var options: Array = []
	for key in STAT_GOALS.keys():
		var v := s.get_value(key)
		if v >= 92:
			continue
		var step := 5 if v < 50 else (4 if v < 70 else 3)
		if key == "ruh" and v >= 75:
			continue
		options.append({ "id": key, "kind": "stat", "key": key, "start": v, "target": mini(100, v + step),
			"text": STAT_GOALS[key][0] % TrEk.num(mini(100, v + step), "e"), "hint": STAT_GOALS[key][1] })
	var save := s.scaled(120 if age < 12 else (400 if age < 18 else (1500 if age < 25 else 4000)))
	if s.money < 0:
		options.append({ "id": "borc", "kind": "debt", "key": "para", "start": s.money, "target": 0,
			"text": "Eksiden çık: nakdin 0 ZL'nin üstüne çıksın", "hint": "Harcamaları kıs, mesai yap" })
	else:
		options.append({ "id": "kumbara", "kind": "money", "key": "para", "start": s.money, "target": s.money + save,
			"text": ("Kumbarana %d ZL at" if age < 18 else "%d ZL biriktir") % save, "hint": "Harcamaları kıs" + (", mesai yap" if age >= 15 else "") })
	var rels: Array = []
	for id in s.relationships.keys():
		var r: Dictionary = s.relationships[id]
		if r["type"] != "cocuk" and int(r["bond"]) <= 85:
			rels.append(id)
	if not rels.is_empty():
		var rid: String = rels[_rng.randi() % rels.size()]
		var b := s.get_rel_bond(rid)
		options.append({ "id": "bag_" + rid, "kind": "rel", "key": rid, "start": b, "target": mini(100, b + 8),
			"text": "%s ile aranı ısıt: bağınız %d olsun" % [s.get_rel_name(rid), mini(100, b + 8)],
			"hint": "Durum sekmesinde 'İlgilen' ile ona vakit ayır" })
	var last := String(s.hedef.get("id", ""))
	var fresh := options.filter(func(o): return o["id"] != last)
	if not fresh.is_empty():
		options = fresh
	var g: Dictionary = options[_rng.randi() % options.size()]
	g["year"] = age
	g["done"] = false
	return g


## Haftada bir (olaylardan sonra) çağrılır. Kutlanacak gelişmeleri döndürür:
## [{ kind: "adim"|"hayal"|"hedef"|"kacti"|"yeni", text }]
func update(birthday: bool) -> Array:
	var s := GameState
	var notes: Array = []
	# Hayal adımları sırayla: bir adım tamamlanmadan sonrakine geçilmez.
	var d: Dictionary = DREAMS.get(s.hayal, {})
	if not d.is_empty():
		var steps: Array = d["steps"]
		while s.hayal_adim < steps.size() and (steps[s.hayal_adim][1] as Callable).call(s):
			s.hayal_adim += 1
			if s.hayal_adim >= steps.size():
				s.add_flag("hayal_gercek")
				s.yildiz += 3
				s.modify_stat("ruh", 10)
				notes.append({ "kind": "hayal", "text": "HAYALİN GERÇEK OLDU: %s! (+3 yıldız, ruh +10)" % d["title"] })
			else:
				s.yildiz += 1
				notes.append({ "kind": "adim", "text": "Hayaline bir adım daha: %s (+1 yıldız)" % steps[s.hayal_adim - 1][0] })
	# Yıllık hedef
	var g: Dictionary = s.hedef
	if _goal_met(g):
		g["done"] = true
		s.yildiz += 1
		var rw: Array = STAR_REWARDS[_rng.randi() % STAR_REWARDS.size()]
		s.modify_stat(rw[0], rw[1])
		s.hedefler_tamam += 1
		notes.append({ "kind": "hedef", "text": "Yıllık hedef tamam: %s. +1 yıldız, %s (%s +%d)" % [
			String(g["text"]).get_slice(":", 0), rw[2], GameState.STAT_LABELS.get(rw[0], rw[0]), rw[1]] })
	if s.hedef.is_empty() and s.get_age() >= 7:
		s.hedef = new_goal()
		notes.append({ "kind": "yeni", "text": "Bu yılın hedefi: %s" % s.hedef["text"] })
	elif birthday and s.get_age() >= 7:
		if not g.is_empty() and not g.get("done", false):
			notes.append({ "kind": "kacti", "text": "Geçen yılın hedefi tutmadı: %s" % String(g["text"]).get_slice(":", 0) })
		s.hedef = new_goal()
		notes.append({ "kind": "yeni", "text": "Bu yılın hedefi: %s" % s.hedef["text"] })
	return notes
