"""Zargonya kağıt-kesik karakter üreticisi.

Her parça iki kez çizilir: önce kaydırılmış yarı saydam gölge, sonra kağıdın kendisi.
Godot'nun SVG içe aktarıcısı (ThorVG) filtre desteklemediği için gölge ve doku
filtre yerine geometriyle verilir; tanecik oyunda shader ile eklenir.
"""
import os

OUT = os.path.join(os.path.dirname(__file__), "characters")
SKIN = {"acik": "#E9C3A0", "bugday": "#D4A37A", "esmer": "#A87454", "koyu": "#7E523A"}
INK = "#2B2622"


def shade(hex_color, f):
    h = hex_color.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    if f >= 0:
        r, g, b = (int(c + (255 - c) * f) for c in (r, g, b))
    else:
        r, g, b = (int(c * (1 + f)) for c in (r, g, b))
    return "#%02X%02X%02X" % (r, g, b)


class Paper:
    def __init__(self):
        self.parts = []

    def add(self, tag, attrs, color, shadow=True, edge=True):
        a = " ".join('%s="%s"' % (k, v) for k, v in attrs.items())
        if shadow:
            self.parts.append('<%s %s fill="#000" fill-opacity="0.22" transform="translate(3,4)"/>' % (tag, a))
        stroke = ' stroke="%s" stroke-width="1.2"' % shade(color, 0.28) if edge else ""
        self.parts.append('<%s %s fill="%s"%s/>' % (tag, a, color, stroke))

    def raw(self, s):
        self.parts.append(s)


def poly(*pts):
    return {"points": " ".join("%g,%g" % p for p in pts)}


def build(c):
    p = Paper()
    skin = SKIN[c["skin"]]
    hair = c["hair_color"]
    top, top2 = c["top"], shade(c["top"], 0.22)
    bottom, shoes = c["bottom"], c["shoes"]

    # Arka saç (uzun / bob / at kuyruğu) gövdenin arkasında kalır.
    hs = c["hair"]
    if hs == "uzun":
        p.add("path", {"d": "M66,96 A34,34 0 0 1 134,96 L140,168 L60,168 Z"}, hair)
    elif hs == "bob":
        p.add("path", {"d": "M66,96 A34,34 0 0 1 134,96 L136,128 L64,128 Z"}, hair)
    elif hs == "atkuyrugu":
        p.add("polygon", poly((122, 78), (150, 92), (140, 150), (126, 110)), hair)

    # Bacaklar ve ayakkabılar
    if c["body"] == "elbise":
        p.add("rect", {"x": 82, "y": 225, "width": 14, "height": 42}, skin)
        p.add("rect", {"x": 104, "y": 225, "width": 14, "height": 42}, skin)
    else:
        p.add("rect", {"x": 78, "y": 205, "width": 20, "height": 62}, bottom)
        p.add("rect", {"x": 102, "y": 205, "width": 20, "height": 62}, shade(bottom, -0.12))
    p.add("path", {"d": "M74,278 L74,270 A10,10 0 0 1 84,260 L98,260 L98,278 Z"}, shoes)
    p.add("path", {"d": "M102,278 L102,260 L116,260 A10,10 0 0 1 126,270 L126,278 Z"}, shoes)

    # Kollar: çeyrek daire parçaları (referanstaki geometrik figürler gibi)
    arm = top if c.get("long_sleeve", True) else skin
    p.add("path", {"d": "M70,136 A44,44 0 0 0 52,200 L66,200 A30,30 0 0 1 76,150 Z"}, shade(arm, -0.1))
    p.add("path", {"d": "M130,136 A44,44 0 0 1 148,200 L134,200 A30,30 0 0 0 124,150 Z"}, shade(arm, -0.1))
    p.add("circle", {"cx": 59, "cy": 204, "r": 8}, skin)
    p.add("circle", {"cx": 141, "cy": 204, "r": 8}, skin)

    # Boyun + gövde
    p.add("rect", {"x": 92, "y": 120, "width": 16, "height": 16}, shade(skin, -0.12), shadow=False)
    b = c["body"]
    if b == "trapez":
        p.add("polygon", poly((72, 134), (128, 134), (138, 212), (62, 212)), top)
        p.add("polygon", poly((100, 134), (128, 134), (138, 212)), top2, shadow=False, edge=False)
    elif b == "yuvarlak":
        p.add("path", {"d": "M64,212 L64,170 A36,36 0 0 1 136,170 L136,212 Z"}, top)
        p.add("path", {"d": "M100,134 A36,36 0 0 1 136,170 L136,212 L100,212 Z"}, top2, shadow=False, edge=False)
    elif b == "elbise":
        p.add("polygon", poly((76, 134), (124, 134), (146, 232), (54, 232)), top)
        p.add("polygon", poly((100, 134), (124, 134), (146, 232), (100, 232)), top2, shadow=False, edge=False)
    elif b == "ceket":
        p.add("polygon", poly((70, 134), (130, 134), (136, 214), (64, 214)), top)
        p.add("polygon", poly((92, 134), (108, 134), (100, 176)), c.get("inner", "#EFE6D2"), shadow=False)
        p.add("polygon", poly((100, 176), (130, 134), (136, 214), (100, 214)), top2, shadow=False, edge=False)

    # Kafa
    p.add("circle", {"cx": 100, "cy": 96, "r": 30}, skin)

    # Ön saç
    if hs in ("kisa", "uzun", "bob", "atkuyrugu", "topuz"):
        p.add("path", {"d": "M69,94 A31,31 0 0 1 131,94 L118,84 L100,94 L84,82 Z"}, hair)
    if hs == "topuz":
        p.add("circle", {"cx": 100, "cy": 58, "r": 13}, hair)
    if hs == "kivircik":
        for cx, cy, r in ((76, 86, 12), (88, 72, 13), (104, 67, 14), (120, 74, 13), (128, 90, 11)):
            p.add("circle", {"cx": cx, "cy": cy, "r": r}, hair)
    if hs == "diken":
        p.add("polygon", poly((70, 92), (74, 66), (86, 78), (94, 56), (104, 74), (116, 58), (120, 78), (132, 70), (130, 94)), hair)
    if hs == "yan":
        p.add("path", {"d": "M69,96 A31,31 0 0 1 131,92 L131,100 C112,92 90,78 69,96 Z"}, hair)

    # Yüz: minimal, ifade yalnızca ağız ve kaşla verilir.
    p.raw('<circle cx="89" cy="99" r="2.8" fill="%s"/><circle cx="111" cy="99" r="2.8" fill="%s"/>' % (INK, INK))
    p.raw('<path d="M91,111 Q100,118 109,111" stroke="%s" stroke-width="2.2" fill="none" stroke-linecap="round"/>' % INK)
    p.raw('<circle cx="82" cy="108" r="4.5" fill="#D9705A" fill-opacity="0.35"/><circle cx="118" cy="108" r="4.5" fill="#D9705A" fill-opacity="0.35"/>')

    acc = c.get("acc")
    if acc == "gozluk":
        p.raw('<g stroke="%s" stroke-width="2" fill="none"><circle cx="89" cy="99" r="7.5"/><circle cx="111" cy="99" r="7.5"/><path d="M96.5,99 L103.5,99"/></g>' % INK)
    elif acc == "atki":
        p.add("polygon", poly((80, 128), (120, 128), (112, 142), (88, 142)), c["acc_color"])
        p.add("polygon", poly((104, 140), (116, 140), (120, 176), (108, 172)), shade(c["acc_color"], -0.12))
    elif acc == "kulaklik":
        p.raw('<path d="M70,96 A30,30 0 0 1 130,96" stroke="%s" stroke-width="4" fill="none"/>' % INK)
        p.add("rect", {"x": 63, "y": 90, "width": 10, "height": 18, "rx": 4}, c["acc_color"])
        p.add("rect", {"x": 127, "y": 90, "width": 10, "height": 18, "rx": 4}, c["acc_color"])
    elif acc == "bere":
        p.add("path", {"d": "M68,90 A32,32 0 0 1 132,90 Z"}, c["acc_color"])
        p.add("rect", {"x": 66, "y": 86, "width": 68, "height": 8}, shade(c["acc_color"], -0.15))
    elif acc == "kupe":
        p.add("circle", {"cx": 70, "cy": 112, "r": 4}, "#C9A24A")
        p.add("circle", {"cx": 130, "cy": 112, "r": 4}, "#C9A24A")
    elif acc == "sapka":
        p.add("path", {"d": "M70,86 A30,26 0 0 1 130,86 Z"}, c["acc_color"])
        p.add("polygon", poly((118, 82), (152, 86), (152, 92), (118, 90)), shade(c["acc_color"], -0.15))
    elif acc == "canta":
        p.add("rect", {"x": 136, "y": 170, "width": 22, "height": 26, "rx": 3}, c["acc_color"])
        p.raw('<path d="M126,138 L146,170" stroke="%s" stroke-width="3"/>' % shade(c["acc_color"], -0.3))
    elif acc == "fular":
        p.add("polygon", poly((82, 72), (118, 72), (100, 62)), c["acc_color"])

    body = "\n  ".join(p.parts)
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="40 40 130 250" width="260" height="500">\n'
            '  <title>%s</title>\n  %s\n</svg>\n' % (c["name"], body))


CHARACTERS = [
    # Kadınlar
    dict(id="ayse", name="Ayşe", gender="female", role="Kitap Kurdu", bias="zeka", skin="acik", hair="bob", hair_color="#3A2A22",
         body="ceket", top="#3E5C76", inner="#EFE6D2", bottom="#2E3B55", shoes="#5B3A29", acc="gozluk"),
    dict(id="nehir", name="Nehir", gender="female", role="Mahallenin Sesi", bias="sosyallik", skin="bugday", hair="uzun", hair_color="#5A3524",
         body="elbise", top="#C9663F", bottom="#7A3B2A", shoes="#3A2A22", acc="kupe"),
    dict(id="duru", name="Duru", gender="female", role="Koşucu", bias="saglik", skin="esmer", hair="atkuyrugu", hair_color="#2B1E18",
         body="trapez", top="#4E8C88", bottom="#2F4A4E", shoes="#EAD9B5", acc="kulaklik", acc_color="#D2A03A"),
    dict(id="leyla", name="Leyla", gender="female", role="Hayalperest", bias="ruh", skin="acik", hair="kivircik", hair_color="#8E3B3B",
         body="yuvarlak", top="#6E5A8A", bottom="#3B3350", shoes="#2B2622", acc="atki", acc_color="#D2A03A"),
    dict(id="asya", name="Asya", gender="female", role="Küçük Tüccar", bias="finans", skin="koyu", hair="topuz", hair_color="#1E1612",
         body="ceket", top="#D2A03A", inner="#2E3B55", bottom="#7A5636", shoes="#2B2622", acc="canta", acc_color="#8E3B3B"),
    # Erkekler
    dict(id="mehmet", name="Mehmet", gender="male", role="Meraklı Mucit", bias="zeka", skin="bugday", hair="yan", hair_color="#2B1E18",
         body="trapez", top="#2E5E7E", bottom="#3A3A3A", shoes="#B8674A", acc="gozluk"),
    dict(id="kaan", name="Kaan", gender="male", role="Sahne Tozu", bias="sosyallik", skin="acik", hair="diken", hair_color="#C9A24A",
         body="ceket", top="#B8674A", inner="#2B2622", bottom="#2E3B55", shoes="#2B2622"),
    dict(id="efe", name="Efe", gender="male", role="Sahaların Çocuğu", bias="saglik", skin="esmer", hair="kisa", hair_color="#1E1612",
         body="trapez", top="#5E8C4E", bottom="#EAD9B5", shoes="#2B2622", acc="sapka", acc_color="#3E8FD1", long_sleeve=False),
    dict(id="yusuf", name="Yusuf", gender="male", role="Sessiz Şair", bias="ruh", skin="acik", hair="kivircik", hair_color="#4A3226",
         body="yuvarlak", top="#4B4B5C", bottom="#2B2622", shoes="#7A5636", acc="atki", acc_color="#8E3B3B"),
    dict(id="tolga", name="Tolga", gender="male", role="Pazarcı", bias="finans", skin="koyu", hair="kisa", hair_color="#1E1612",
         body="yuvarlak", top="#C98A3A", bottom="#5B3A29", shoes="#2B2622", acc="bere", acc_color="#8E3B3B"),
]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for c in CHARACTERS:
        with open(os.path.join(OUT, c["id"] + ".svg"), "w") as f:
            f.write(build(c))
    print("ok", len(CHARACTERS))
