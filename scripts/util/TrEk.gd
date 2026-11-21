class_name TrEk
extends RefCounted
## Türkçe ek uyumu: özel isimlerden sonra kesme işaretiyle gelen ekleri ünlü uyumuna ve kaynaştırma
## harflerine göre düzeltir. Metinlerde ek tek biçimde yazılır ("{arkadas}'ın doğum günü"),
## isim yerine konunca doğru biçime çevrilir: "Zeynep'in", "Arda'nın", "Burak'ın", "Ece'nin".

const VOWELS := "aeıioöuü"
const BACK := "aıou"
const ROUND := "oöuü"
const HARD := "fstkçşhp" # sert ünsüzler: -da/-dan → -ta/-tan

# Ek aileleri: aynı ekin bütün yazılışları
const FAMILIES := {
	"gen": ["ın", "in", "un", "ün", "nın", "nin", "nun", "nün"],
	"acc": ["ı", "i", "u", "ü", "yı", "yi", "yu", "yü"],
	"dat": ["a", "e", "ya", "ye"],
	"loc": ["da", "de", "ta", "te"],
	"abl": ["dan", "den", "tan", "ten"],
	"ins": ["la", "le", "yla", "yle"],
}


static func _last_vowel(word: String) -> String:
	var w := word.to_lower()
	for i in range(w.length() - 1, -1, -1):
		var c := w[i]
		if VOWELS.contains(c):
			return c
	return "e"


static func _family(suffix: String) -> String:
	for f in FAMILIES.keys():
		if (FAMILIES[f] as Array).has(suffix):
			return f
	return ""


## İsmin ardına gelecek eki doğru biçimde döndürür. Tanınmayan ekler olduğu gibi kalır.
static func fix(name: String, suffix: String) -> String:
	var fam := _family(suffix)
	if fam == "" or name == "":
		return suffix
	var v := _last_vowel(name)
	var back := BACK.contains(v)
	var round := ROUND.contains(v)
	var last := name.to_lower()[name.length() - 1]
	var ends_vowel := VOWELS.contains(last)
	var four := ("u" if round else "ı") if back else ("ü" if round else "i")
	var two := "a" if back else "e"
	match fam:
		"gen":
			return ("n" if ends_vowel else "") + four + "n"
		"acc":
			return ("y" if ends_vowel else "") + four
		"dat":
			return ("y" if ends_vowel else "") + two
		"loc":
			return ("t" if HARD.contains(last) else "d") + two
		"abl":
			return ("t" if HARD.contains(last) else "d") + two + "n"
		"ins":
			return ("y" if ends_vowel else "") + "l" + two
	return suffix


const ONES := ["", "bir", "iki", "üç", "dört", "beş", "altı", "yedi", "sekiz", "dokuz"]
const TENS := ["", "on", "yirmi", "otuz", "kırk", "elli", "altmış", "yetmiş", "seksen", "doksan"]


## Sayının okunuşunun son kelimesi (ek uyumu için): 49 → "dokuz", 60 → "altmış", 100 → "yüz".
static func number_word(n: int) -> String:
	n = absi(n)
	if n == 0:
		return "sıfır"
	if n % 10 != 0:
		return ONES[n % 10]
	if n % 100 != 0:
		return TENS[(n % 100) / 10]
	if n % 1000 != 0:
		return "yüz"
	if n % 1000000 != 0:
		return "bin"
	return "milyon"


## Sayıya ek getirir: num(49, "a") → "49'a", num(60, "a") → "60'a", num(100, "a") → "100'e".
static func num(n: int, suffix: String) -> String:
	var w := number_word(n)
	var fixed := fix(w, suffix)
	return "%d'%s" % [n, fixed]


## Metindeki "İsim'ek" kalıplarını düzeltir.
static func apply(text: String, name: String) -> String:
	if name == "" or not text.contains(name + "'"):
		return text
	var re := RegEx.new()
	re.compile(_escape(name) + "'([a-zçğıöşü]+)")
	var out := ""
	var pos := 0
	for m in re.search_all(text):
		out += text.substr(pos, m.get_start() - pos)
		var suf := m.get_string(1)
		out += name + "'" + _fix_prefix(name, suf)
		pos = m.get_end()
	return out + text.substr(pos)


## Ekin başındaki tanınan ek ailesini düzeltir, gerisini korur ("ınla" gibi birleşik ekler için
## yalnızca baştaki tam eşleşmeye bakılır).
static func _fix_prefix(name: String, suf: String) -> String:
	if _family(suf) != "":
		return fix(name, suf)
	return suf


static func _escape(s: String) -> String:
	var out := ""
	for c in s:
		out += ("\\" + c) if ".^$*+?()[]{}|\\".contains(c) else c
	return out
