class_name CityMap
extends RefCounted
## Kağıt şehir haritası: kritik günlerde seçeneklerin "yer" alanı varsa oyuncu gideceği yeri
## haritadan seçer. Uzak yerlere gitmek gün enerjisinden +1 yer; araban varsa yemez, eve dönüş hep bedavadır.

## pos: harita üzerindeki konum (0-1). kind: çizilecek kağıt bina tipi.
const PLACES := {
	"ev": { "name": "Ev", "pos": Vector2(0.14, 0.30), "kind": "ev", "color": "#C7785A" },
	"okul": { "name": "Okul", "pos": Vector2(0.40, 0.22), "kind": "okul", "color": "#D9A441" },
	"kutuphane": { "name": "Kütüphane", "pos": Vector2(0.62, 0.15), "kind": "kutuphane", "color": "#7C6A9C" },
	"konak": { "name": "Hükümet Konağı", "pos": Vector2(0.86, 0.24), "kind": "konak", "color": "#8C8C7A" },
	"kahve": { "name": "Kahvehane", "pos": Vector2(0.27, 0.58), "kind": "kahve", "color": "#9C6B43" },
	"carsi": { "name": "Çarşı", "pos": Vector2(0.50, 0.48), "kind": "carsi", "color": "#B8674A" },
	"park": { "name": "Park", "pos": Vector2(0.73, 0.44), "kind": "park", "color": "#6E9A5B" },
	"hastane": { "name": "Hastane", "pos": Vector2(0.88, 0.62), "kind": "hastane", "color": "#C9D3D6" },
	"meydan": { "name": "Meydan", "pos": Vector2(0.64, 0.70), "kind": "meydan", "color": "#C08A2E" },
	"sahil": { "name": "Sahil", "pos": Vector2(0.36, 0.86), "kind": "sahil", "color": "#5E8FA8" },
}
const HOME := "ev"
## Bu mesafenin (harita genişliğinin oranı) ötesi "uzak" sayılır.
const FAR := 0.5
const FAR_ENERGY := 1


static func has_place(id: String) -> bool:
	return PLACES.has(id)


static func place_name(id: String) -> String:
	return String(PLACES.get(id, {}).get("name", id))


static func distance(a: String, b: String) -> float:
	if not PLACES.has(a) or not PLACES.has(b):
		return 0.0
	return (PLACES[a]["pos"] as Vector2).distance_to(PLACES[b]["pos"])


static func is_far(from: String, to: String) -> bool:
	return to != HOME and distance(from, to) > FAR


## Yola gidecek ek enerji: uzak yer +1; araban varsa ya da eve dönüyorsan 0.
static func travel_energy(from: String, to: String, has_car: bool) -> int:
	if has_car or to == "" or from == "" or from == to:
		return 0
	return FAR_ENERGY if is_far(from, to) else 0


## Olayın seçenekleri haritada gösterilecek mi? (en az bir seçeneğin geçerli bir "yer"i varsa)
static func applies(ev: Dictionary) -> bool:
	if not ev.has("day"):
		return false
	for c in ev.get("choices", []):
		if PLACES.has(String(c.get("yer", ""))):
			return true
	return false


## yer -> o yerdeki seçenek indeksleri. Yeri olmayan seçenekler "" anahtarında toplanır.
static func group(ev: Dictionary) -> Dictionary:
	var out := {}
	var choices: Array = ev.get("choices", [])
	for i in range(choices.size()):
		var y := String(choices[i].get("yer", ""))
		if not PLACES.has(y):
			y = ""
		if not out.has(y):
			out[y] = []
		out[y].append(i)
	return out
