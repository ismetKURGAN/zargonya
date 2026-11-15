class_name ElectionCount
extends RefCounted
## Sandık sayımı: sandık görevlisi pusulaları tek tek İktidar / Muhalefet / Geçersiz diye ayırır.
## Sayımın ortasında bir parti gözlemcisi "bu geçersizleri bizim say" diye zarf uzatır.

const BALLOTS := 10
const BRIBE_AT := 5
const SECONDS := 5.0
const MARKS := ["iktidar", "muhalefet", "gecersiz"]
const MARK_NAMES := { "iktidar": "İktidar", "muhalefet": "Muhalefet", "gecersiz": "Geçersiz" }
## Geçersiz pusula türleri: stamps = mühür konumları (0 iktidar kutusu, 1 muhalefet kutusu, 0.5 çizgi)
const INVALID := [
	{ "kind": "iki_muhur", "stamps": [0.0, 1.0], "hint": "İki kutuda da mühür" },
	{ "kind": "cizgi", "stamps": [0.5], "hint": "Mühür çizginin üstünde" },
	{ "kind": "bos", "stamps": [], "hint": "Boş pusula" },
	{ "kind": "yazi", "stamps": [0.0], "hint": "Pusulaya isim yazılmış", "scribble": true },
	{ "kind": "yazi", "stamps": [1.0], "hint": "Pusulaya isim yazılmış", "scribble": true },
]


## Sandıktaki pusulalar. İktidar payı siyasi iklimle artar; her sandıkta en az iki geçersiz olur.
static func make_ballots(rng: RandomNumberGenerator, climate: int, n: int = BALLOTS) -> Array:
	var gov_share := clampf(0.3 + climate / 200.0, 0.3, 0.7)
	var out: Array = []
	var invalid_left := 2
	for i in range(n):
		var force_invalid := invalid_left > 0 and n - i <= invalid_left
		if force_invalid or rng.randf() < 0.18:
			var inv: Dictionary = INVALID[rng.randi() % INVALID.size()].duplicate(true)
			inv["mark"] = "gecersiz"
			out.append(inv)
			invalid_left -= 1
		elif rng.randf() < gov_share:
			out.append({ "kind": "iktidar", "mark": "iktidar", "stamps": [0.0] })
		else:
			out.append({ "kind": "muhalefet", "mark": "muhalefet", "stamps": [1.0] })
	return out


## Rüşvet teklif eden gözlemcinin partisi: o güne kadar sayılan oylarda geride olan taraf.
static func briber_side(counted: Array) -> String:
	var gov := 0
	var opp := 0
	for b in counted:
		gov += 1 if b["mark"] == "iktidar" else 0
		opp += 1 if b["mark"] == "muhalefet" else 0
	return "iktidar" if gov <= opp else "muhalefet"


## Sayım sonucu: doğruluk itibar ve sicili, hile seçim puanını etkiler.
## answers: oyuncunun her pusula için seçtiği işaret ("" süre doldu). cheat: "", "iktidar", "muhalefet"
static func score(ballots: Array, answers: Array, cheat: String) -> Dictionary:
	var correct := 0
	for i in range(mini(ballots.size(), answers.size())):
		if answers[i] == ballots[i]["mark"]:
			correct += 1
	var wrong := ballots.size() - correct
	var res := { "correct": correct, "wrong": wrong, "itibar": 0, "sicil": 0, "shift": 0.0 }
	if wrong == 0:
		res["itibar"] = 3
	elif wrong <= 2:
		res["itibar"] = 1
	else:
		res["itibar"] = -2
		res["sicil"] = -2
	if cheat != "":
		res["shift"] = 1.5 if cheat == "iktidar" else -1.5
	return res
