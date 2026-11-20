class_name PaperPlane
extends RefCounted
## Kağıt Uçak Yarışı: katlama tipi, rüzgâr, atış açısı ve gücüyle uçuş mesafesi hesaplanır.
## Oyuncu iki atış yapar; en iyisi mahalle çocuklarının atışlarıyla yarışır.

const DESIGNS := {
	"sivri": { "name": "Sivri burun", "desc": "hızlı uçar, rüzgâra direnir", "lift": 0.008, "drag": 0.022, "wobble": 0.05, "wind_mul": 0.3, "best": 30.0 },
	"genis": { "name": "Geniş kanat", "desc": "süzülür, arka rüzgârı sever", "lift": 0.024, "drag": 0.034, "wobble": 0.12, "wind_mul": 2.0, "best": 20.0 },
}
const THROWS := 2
const RIVALS := 3
const GRAVITY := 3.6
const DT := 0.02
const MAX_POINTS := 900


## Rüzgâr: -1 (sert karşıdan) … +1 (sert arkadan).
static func wind_text(w: float) -> String:
	if absf(w) < 0.2:
		return "Rüzgâr yok"
	var power := "hafif" if absf(w) < 0.6 else "sert"
	return "%s %s rüzgâr" % [power.capitalize(), "arkadan" if w > 0 else "karşıdan"]


## Bir atışı simüle eder. angle: derece (5-75), power: 0-1. Dönüş: { points (metre, y yukarı), distance }
static func simulate(design: String, angle: float, power: float, wind: float, rng: RandomNumberGenerator) -> Dictionary:
	var d: Dictionary = DESIGNS.get(design, DESIGNS["sivri"])
	var speed := 3.5 + 7.5 * clampf(power, 0.0, 1.0)
	var a := deg_to_rad(clampf(angle, 3.0, 80.0))
	# Tavsiye edilen açıdan uzaklaştıkça kağıt yalpalar ve hız kaybeder.
	var off := absf(rad_to_deg(a) - float(d["best"])) / 40.0
	speed *= 1.0 - minf(off * off * 0.5, 0.45)
	var vel := Vector2(cos(a), sin(a)) * speed
	var pos := Vector2(0.0, 1.2)
	var w := wind * 2.4 * float(d["wind_mul"])
	var wob := float(d["wobble"]) * (1.0 + off)
	var noise := rng.randf_range(-1.0, 1.0)
	var pts := PackedVector2Array([pos])
	var t := 0.0
	while pos.y > 0.0 and pts.size() < MAX_POINTS:
		t += DT
		var rel := vel - Vector2(w, 0.0)
		var sp := rel.length()
		var acc := Vector2(0.0, -GRAVITY)
		acc -= rel * sp * float(d["drag"])
		# Kaldırma: ileri hızın karesiyle artar, yere paralel uçuşu uzatır; aşırı dikte işe yaramaz.
		var lift := float(d["lift"]) * rel.x * rel.x * clampf(1.0 - absf(vel.angle()) / 1.2, 0.0, 1.0)
		acc.y += minf(lift, GRAVITY * 0.92)
		# Yalpa: küçük, yavaş değişen bir dalgalanma.
		acc.y += sin(t * 5.0 + noise * 3.0) * wob * 4.0
		vel += acc * DT
		pos += vel * DT
		pts.append(pos)
	return { "points": pts, "distance": maxf(0.0, pos.x) }


## Nişan mini oyununun sonucu (isabet 0-1) atış açısına ve gücüne çevrilir.
## Tam isabet: uçağın en sevdiği açı ve tam güç. İsabet düştükçe güç azalır, açı rastgele sapar.
static func throw_params(design: String, quality: float, rng: RandomNumberGenerator) -> Dictionary:
	var q := clampf(quality, 0.0, 1.0)
	var best := float(DESIGNS.get(design, DESIGNS["sivri"])["best"])
	var miss := (1.0 - q) * 30.0
	var angle := clampf(best + rng.randf_range(-miss, miss), 4.0, 75.0)
	return { "angle": angle, "power": 0.25 + 0.75 * q }


## Nişan barının davranışı: yeşil bölgenin boyu ve ne kadar huysuz oynadığı.
## Sivri burun dar ama sakin bir bölge verir; geniş kanat geniş ama rüzgârla sağa sola savrulur.
static func aim_profile(design: String, wind: float) -> Dictionary:
	var calm := design == "sivri"
	var w := absf(wind)
	return {
		"zone": (0.22 if calm else 0.30) - w * 0.04,
		"speed_min": 0.18 + w * 0.10,
		"speed_max": (0.75 if calm else 0.95) + w * (0.25 if calm else 0.55),
		"dart": (0.12 if calm else 0.22) + w * 0.12, # ani fırlama ihtimali
	}


## Rakiplerin mesafeleri: iyi bir atışın etrafında dağılır; zorluk yaşla biraz artar.
static func rivals(rng: RandomNumberGenerator, names: Array, age: int) -> Array:
	var out: Array = []
	var base := 13.0 + clampf(age - 7, 0, 7) * 0.4
	for i in range(RIVALS):
		out.append({ "name": names[i % names.size()], "distance": snappedf(maxf(3.0, rng.randfn(base, 3.0)), 0.1) })
	out.sort_custom(func(a, b): return a["distance"] > b["distance"])
	return out


## Oyuncunun en iyi atışına göre sıralama (1 = birinci).
static func placement(best: float, rival_list: Array) -> int:
	var place := 1
	for r in rival_list:
		if float(r["distance"]) > best:
			place += 1
	return place
