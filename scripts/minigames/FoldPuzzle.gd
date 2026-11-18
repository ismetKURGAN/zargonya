class_name FoldPuzzle
extends RefCounted
## Kat Bulmacası: üçgenlerden oluşan kağıt tahta. Bir renk seç, bir bölgeye dokun: o bölge
## (aynı renkli bitişik üçgenler) seçilen renge katlanır ve komşu aynı renklerle birleşir.
## Amaç: verilen hamle sayısında (par) bütün tahtayı tek renk yapmak.
## Bölümler tools/bulmaca_uret.py ile üretilir; her birinin en kısa çözümü dosyada saklıdır.

const LEVELS_PATH := "res://data/bulmacalar.json"
const PALETTE := [Color("#4E8C88"), Color("#8E3B3B"), Color("#D2A03A"), Color("#EFE3C4")]
const PALETTE_NAMES := ["Turkuaz", "Bordo", "Hardal", "Krem"]
const DIFFICULTY_NAMES := { "kolay": "kolay", "orta": "orta", "zor": "zor" }

static var _data: Dictionary = {}

var rows := 6
var cols := 14
var colors: PackedInt32Array = PackedInt32Array()
var start_colors: PackedInt32Array = PackedInt32Array()
var ncolors := 3
var par := 3
var moves := 0
var solution: Array = []
var difficulty := "orta"


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(LEVELS_PATH, FileAccess.READ)
		if f:
			_data = JSON.parse_string(f.get_as_text())
	return _data


static func level_count(diff: String) -> int:
	return (data().get("levels", {}).get(diff, []) as Array).size()


## Zar zorluğunu bulmaca zorluğuna çevirir.
static func difficulty_for(check_difficulty: int) -> String:
	if check_difficulty <= 45:
		return "kolay"
	if check_difficulty <= 60:
		return "orta"
	return "zor"


static func create(diff: String, index: int) -> FoldPuzzle:
	var d := data()
	var list: Array = d.get("levels", {}).get(diff, [])
	var lv: Dictionary = list[posmod(index, list.size())]
	var p := FoldPuzzle.new()
	p.rows = int(d.get("rows", 6))
	p.cols = int(d.get("cols", 14))
	p.difficulty = diff
	p.ncolors = int(lv["ncolors"])
	p.par = int(lv["par"])
	p.solution = lv["solution"]
	var s := String(lv["colors"])
	p.colors.resize(s.length())
	for i in range(s.length()):
		p.colors[i] = int(s[i])
	p.start_colors = p.colors.duplicate()
	return p


func reset() -> void:
	colors = start_colors.duplicate()
	moves = 0


func size() -> int:
	return rows * cols


## Tepesi yukarı bakan üçgen mi? (yukarı bakanın tabanı altta, alttaki üçgenle komşudur)
func is_up(i: int) -> bool:
	return (i / cols + i % cols) % 2 == 0


func neighbors(i: int) -> Array:
	var r := i / cols
	var c := i % cols
	var out: Array = []
	if c > 0:
		out.append(i - 1)
	if c < cols - 1:
		out.append(i + 1)
	if is_up(i) and r < rows - 1:
		out.append(i + cols)
	if not is_up(i) and r > 0:
		out.append(i - cols)
	return out


## i'nin bölgesindeki üçgenler ve dokunulan üçgene uzaklıkları: { üçgen: adım }
func region(i: int) -> Dictionary:
	var col := colors[i]
	var dist := { i: 0 }
	var queue := [i]
	var k := 0
	while k < queue.size():
		var x: int = queue[k]
		k += 1
		for y in neighbors(x):
			if not dist.has(y) and colors[y] == col:
				dist[y] = int(dist[x]) + 1
				queue.append(y)
	return dist


## Hamle: i'nin bölgesini col rengine boyar. Değişen üçgenler ve uzaklıkları döner (boşsa hamle sayılmaz).
func play(i: int, col: int) -> Dictionary:
	if i < 0 or i >= size() or colors[i] == col or col < 0 or col >= ncolors:
		return {}
	var reg := region(i)
	for x in reg.keys():
		colors[x] = col
	moves += 1
	return reg


func solved() -> bool:
	for i in range(1, colors.size()):
		if colors[i] != colors[0]:
			return false
	return true


func moves_left() -> int:
	return par - moves


func region_count() -> int:
	var seen := {}
	var n := 0
	for i in range(size()):
		if seen.has(i):
			continue
		n += 1
		for x in region(i).keys():
			seen[x] = true
	return n
