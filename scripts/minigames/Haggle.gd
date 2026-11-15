class_name Haggle
extends RefCounted
## Pazarlık: ev ve araba alırken satıcıyla teklif / karşı teklif.
## Satıcının gizli bir taban fiyatı ve sabrı var. Taban fiyata ulaşan teklif kabul edilir;
## altındaki teklif sabrı azaltır (çok düşük teklif iki kat), satıcı da fiyatı tabana doğru indirir.

## Teklif düğmeleri: güncel istenen fiyatın oranı
const OFFERS := [["Düşük teklif", 0.78], ["Makul teklif", 0.88], ["Küçük indirim iste", 0.95]]
const MIN_COST := 5000
const LOWBALL := 0.9


## Bu seçenek pazarlığa açık mı? Peşin, mülk alan ve krediye bağlı olmayan alımlar.
static func applies(choice: Dictionary, base_cost: int) -> bool:
	if base_cost < MIN_COST or not choice.has("set_asset"):
		return false
	if choice.has("add_loan") or choice.has("rusvet") or choice.has("check"):
		return false
	for k in choice["set_asset"].keys():
		if int(choice["set_asset"][k]) > 0:
			return true
	return false


## Satıcının taban oranı: 0.80–0.94 arası; sosyallik ve bağlantılar tabanı düşürür (en fazla ~%7).
static func floor_ratio(sosyallik: int, baglanti: int, rng: RandomNumberGenerator) -> float:
	var f := rng.randf_range(0.80, 0.94)
	f -= (sosyallik - 50) / 1000.0 + maxf(0, baglanti - 40) / 1500.0
	return clampf(f, 0.72, 0.97)


static func start(ask: int, sosyallik: int, baglanti: int, rng: RandomNumberGenerator) -> Dictionary:
	return {
		"ask0": ask,
		"ask": ask,
		"floor": int(round(ask * floor_ratio(sosyallik, baglanti, rng))),
		"patience": rng.randi_range(2, 4),
		"round": 0,
		"price": ask,
		"status": "open",
	}


static func offer_amount(st: Dictionary, ratio: float) -> int:
	return maxi(100, int(round(st["ask"] * ratio / 100.0)) * 100)


## Teklif ver. Durum "deal", "counter" ya da "walk" olur.
static func offer(st: Dictionary, amount: int, rng: RandomNumberGenerator) -> String:
	st["round"] += 1
	if amount >= int(st["ask"]):
		return accept(st)
	if amount >= int(st["floor"]):
		st["price"] = amount
		st["status"] = "deal"
		return "deal"
	st["patience"] -= 2 if amount < st["floor"] * LOWBALL else 1
	if st["patience"] <= 0:
		st["status"] = "walk"
		return "walk"
	var ask: int = st["ask"]
	var floor_p: int = st["floor"]
	st["ask"] = maxi(floor_p, int(round((ask - (ask - floor_p) * rng.randf_range(0.35, 0.6)) / 100.0)) * 100)
	st["status"] = "counter"
	return "counter"


static func accept(st: Dictionary) -> String:
	st["price"] = st["ask"]
	st["status"] = "deal"
	return "deal"


static func discount_pct(st: Dictionary) -> int:
	return int(round(100.0 * (1.0 - float(st["price"]) / float(st["ask0"]))))
