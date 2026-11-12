"""Zargonya origami karakter üreticisi (v2).

Her parça katlanmış kağıt gibi açık ve koyu yüzlere bölünür. Bazı kenarlar yırtık olarak
çizilir ve altından kağıdın beyaz özü görünür. Godot'nun SVG içe aktarıcısı (ThorVG)
filtre desteklemediği için gölge, öz ve doku filtre yerine geometriyle verilir.
"""
import os
import random

OUT = os.path.join(os.path.dirname(__file__), "characters")
SKIN = {"acik": "#E6C2A0", "bugday": "#CFA07A", "esmer": "#A57352", "koyu": "#76503A"}
INK = "#26211D"
CORE = "#F6F0E2"


def shade(hex_color, f):
    h = hex_color.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    if f >= 0:
        r, g, b = (int(c + (255 - c) * f) for c in (r, g, b))
    else:
        r, g, b = (int(c * (1 + f)) for c in (r, g, b))
    return "#%02X%02X%02X" % (r, g, b)


class Paper:
    def __init__(self, seed):
        self.parts = []
        self.rng = random.Random(seed)

    def tear(self, a, b, n=7, amp=2.6):
        """a→b kenarını yırtık bir çizgiye çevirir (uç noktalar hariç ara noktalar)."""
        pts = []
        dx, dy = b[0] - a[0], b[1] - a[1]
        ln = max((dx * dx + dy * dy) ** 0.5, 1)
        nx, ny = -dy / ln, dx / ln
        for i in range(1, n):
            t = i / n + self.rng.uniform(-0.03, 0.03)
            o = self.rng.uniform(-amp, amp)
            pts.append((a[0] + dx * t + nx * o, a[1] + dy * t + ny * o))
        return pts

    def poly(self, pts, color, shadow=True, edge=True, torn=False):
        s = " ".join("%.1f,%.1f" % p for p in pts)
        if shadow:
            self.parts.append('<polygon points="%s" fill="#000" fill-opacity="0.24" transform="translate(2.5,3.5)"/>' % s)
        if torn:
            self.parts.append('<polygon points="%s" fill="%s" transform="translate(0.8,1.8)"/>' % (s, CORE))
        stroke = ' stroke="%s" stroke-width="0.8" stroke-linejoin="round"' % shade(color, 0.3) if edge else ""
        self.parts.append('<polygon points="%s" fill="%s"%s/>' % (s, color, stroke))

    def facets(self, faces, base, torn=False, shadow=True):
        """faces: [(noktalar, ton)] — ton: açık >0, koyu <0. İlk yüz gölgeyi taşır."""
        if shadow:
            allpts = [p for f in faces for p in f[0]]
            hull = _hull(allpts)
            self.poly(hull, "#000", shadow=False, edge=False)
            self.parts[-1] = self.parts[-1].replace('fill="#000"', 'fill="#000" fill-opacity="0.24" transform="translate(2.5,3.5)"')
        for pts, tone in faces:
            self.poly(pts, shade(base, tone), shadow=False, edge=True, torn=torn)

    def line(self, pts, color, w=1.0, op=1.0):
        d = "M" + " L".join("%.1f,%.1f" % p for p in pts)
        self.parts.append('<path d="%s" stroke="%s" stroke-width="%s" stroke-opacity="%s" fill="none" stroke-linecap="round" stroke-linejoin="round"/>' % (d, color, w, op))


def mix(a, b, t):
    ha, hb = a.lstrip("#"), b.lstrip("#")
    ca = [int(ha[i:i + 2], 16) for i in (0, 2, 4)]
    cb = [int(hb[i:i + 2], 16) for i in (0, 2, 4)]
    return "#%02X%02X%02X" % tuple(int(x + (y - x) * t) for x, y in zip(ca, cb))


# Yaş halleri: genc 7-17, yetiskin 18-38, orta 39-55, yasli 56+
AGES = ("genc", "yetiskin", "orta", "yasli")
AGE = {
    "genc": dict(gray=0.0, cloth=0.10, waist=0, fig="translate(100,372) scale(0.86,0.74) translate(-100,-372)",
                 head="translate(100,86) scale(1.28,1.49) translate(-100,-86)"),
    "yetiskin": dict(gray=0.0, cloth=0.0, waist=0, fig="", head=""),
    "orta": dict(gray=0.32, cloth=-0.06, waist=4, fig="", head=""),
    "yasli": dict(gray=0.78, cloth=-0.12, waist=6, fig="translate(100,372) scale(0.96) skewX(-2.5) translate(-100,-372)", head=""),
}
GRAY_HAIR = "#C9C4BA"
HEAD_ACC = ("gozluk", "kulaklik", "bere", "kupe", "sapka")


def _hull(points):
    pts = sorted(set(points))
    if len(pts) <= 2:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def torn_bottom(p, top_l, top_r, bot_r, bot_l, n=8):
    """Alt kenarı yırtık dörtgen."""
    return [top_l, top_r, bot_r] + p.tear(bot_r, bot_l, n) + [bot_l]


def build(c, age="yetiskin"):
    ag = AGE[age]
    p = Paper(c["id"] + age)
    skin = SKIN[c["skin"]]
    hair = mix(c["hair_color"], GRAY_HAIR, ag["gray"])

    def cloth(col):
        return shade(col, ag["cloth"]) if ag["cloth"] >= 0 else mix(col, "#7E786E", -ag["cloth"] * 1.6)
    top, bottom, shoes = cloth(c["top"]), cloth(c["bottom"]), c["shoes"]
    inner = c.get("inner", "#E9E0CC")
    hs, body = c["hair"], c["body"]
    male = c["gender"] == "male"
    w = ag["waist"]
    if age == "genc" and body == "palto":
        body = "ceket"
    bald = age == "yasli" and male and hs in ("kisa", "yan", "diken")
    acc = c.get("acc")
    if age == "genc" and acc == "canta":
        acc = "sirt"
    if age == "yasli" and acc in (None, "kupe", "kulaklik") and not (not male and acc == "kupe"):
        acc = "gozluk"
    mark = {}

    # Zemin: yırtık kağıt parçası
    g = [(34, 368)] + p.tear((34, 368), (166, 364), 10, 2.0) + [(166, 364)] + p.tear((166, 364), (162, 388), 3) + [(162, 388)] + p.tear((162, 388), (38, 390), 10, 2.4) + [(38, 390)]
    p.poly(g, "#E3D2AE", shadow=True, torn=True)
    mark["fig"] = len(p.parts)
    mark["bh0"] = len(p.parts)

    # Arka saç parçaları
    if hs == "uzun":
        p.facets([([(78, 44), (100, 28), (100, 150), (70, 146)], 0.0), ([(100, 28), (122, 44), (130, 146), (100, 150)], -0.25)], hair)
    elif hs == "atkuyrugu":
        p.facets([([(112, 36), (134, 50), (126, 74)], -0.1), ([(126, 74), (134, 50), (132, 118), (124, 104)], -0.3)], hair)
    elif hs == "kivircik":
        star = []
        for i in range(18):
            import math
            a = math.pi * 2 * i / 18
            r = 31 if i % 2 == 0 else 23
            star.append((100 + r * math.cos(a), 50 + r * math.sin(a) * 0.95))
        p.poly(star, hair)
        p.poly([(100, 50)] + star[11:16], shade(hair, 0.15), shadow=False)
    elif hs == "bob":
        p.facets([([(76, 48), (100, 26), (100, 56), (88, 52), (86, 88), (74, 86)], 0.0),
                  ([(100, 26), (124, 48), (126, 86), (114, 88), (112, 52), (100, 56)], -0.25)], hair)

    mark["bh1"] = len(p.parts)
    if acc == "sirt":
        bag = c.get("acc_color", "#8E3B3B")
        p.facets([([(74, 104), (126, 104), (128, 178), (72, 178)], -0.15)], bag)
    # Bacaklar
    hip = 196
    if body in ("elbise", "etek"):
        for x0, tone in ((86, 0.0), (104, -0.2)):
            p.facets([([(x0, 250), (x0 + 10, 250), (x0 + 9, 360), (x0 + 1, 360)], tone)], c.get("tights", skin), shadow=False)
    else:
        p.facets([([(76, hip), (88, hip), (88, 360), (80, 360)], 0.05), ([(88, hip), (100, hip), (98, 360), (88, 360)], -0.1)], bottom)
        p.facets([([(100, hip), (112, hip), (111, 360), (102, 360)], -0.18), ([(112, hip), (124, hip), (120, 360), (111, 360)], -0.32)], bottom)
    # Ayakkabılar
    p.facets([([(78, 356), (98, 356), (98, 364), (80, 362)], 0.12), ([(80, 362), (98, 364), (98, 372), (68, 372)], -0.1)], shoes)
    p.facets([([(102, 356), (122, 356), (120, 362), (102, 364)], -0.05), ([(102, 364), (120, 362), (132, 372), (102, 372)], -0.25)], shoes)

    # Kollar: omuz→dirsek→bilek, dirsekte katlanır
    sleeve = top if c.get("long_sleeve", True) else skin
    up_end = 168 if c.get("long_sleeve", True) else 132
    p.facets([([(64, 100), (73, 116), (66, 168), (53, 165)], -0.02), ([(53, 165), (66, 168), (63, 226), (52, 224)], -0.16)], sleeve)
    p.facets([([(136, 100), (127, 116), (134, 168), (147, 165)], -0.28), ([(147, 165), (134, 168), (137, 226), (148, 224)], -0.4)], sleeve)
    if not c.get("long_sleeve", True):
        p.poly([(64, 100), (73, 116), (70, up_end), (58, up_end - 2)], top)
        p.poly([(136, 100), (127, 116), (130, up_end), (142, up_end - 2)], shade(top, -0.28))
    for hx in (57.5, 142.5):
        p.facets([([(hx, 224), (hx + 6, 232), (hx, 244), (hx - 6, 232)], 0.0 if hx < 100 else -0.2)], skin)

    # Boyun
    p.poly([(93, 80), (107, 80), (109, 100), (91, 100)], shade(skin, -0.2), shadow=False)

    # Gövde
    hem = c.get("hem", 214)
    L = [(100, 96), (64, 100), (70 - w, 120), (76 - w, 190)]
    R = [(100, 96), (136, 100), (130 + w, 120), (124 + w, 190)]
    if body == "elbise":
        p.facets([(L + [(76, 192), (100, 192)], 0.04), (R + [(124, 192), (100, 192)], -0.24)], top)
        sk = p.tear((150, 292), (50, 292), 12, 3.2)
        mid = len(sk) // 2
        p.facets([([(76, 188), (100, 188), (100, 292), (50, 292)] + [], 0.08)], top, torn=True)
        p.parts.pop()
        skirt_l = [(76, 188), (100, 188)] + [pt for pt in sk[mid:]] + [(50, 292)]
        skirt_r = [(100, 188), (124, 188), (150, 292)] + sk[:mid + 1]
        p.facets([(skirt_l, 0.06), (skirt_r, -0.22)], top, torn=True)
        p.line([(88, 188), (78, 290)], shade(top, -0.3), 0.8, 0.6)
        p.line([(112, 188), (124, 290)], shade(top, -0.45), 0.8, 0.6)
    else:
        lt = L + [(72 - w, hem)] + p.tear((72 - w, hem), (100, hem), 4) + [(100, hem)]
        rt = R + [(128 + w, hem)] + p.tear((128 + w, hem), (100, hem), 4) + [(100, hem)]
        if body == "etek":
            p.facets([([(78, 196), (100, 196), (100, 264), (80, 262)], -0.05), ([(100, 196), (122, 196), (120, 262), (100, 264)], -0.25)], bottom, torn=True)
        p.facets([(lt, 0.04), (rt, -0.24)], top, torn=True)
        if body in ("ceket", "etek"):
            p.poly([(92, 98), (108, 98), (106, hem - 4), (94, hem - 4)], inner, shadow=False)
            p.poly([(90, 98), (80, 104), (97, 146)], shade(top, 0.18))
            p.poly([(110, 98), (120, 104), (103, 146)], shade(top, -0.1))
            p.line([(100, 146), (100, hem)], shade(top, -0.45), 0.8, 0.7)
        elif body == "esofman":
            p.poly([(70, 136), (130, 112), (130, 122), (71, 146)], c.get("stripe", "#EAD9B5"), shadow=False)
            p.line([(100, 98), (100, hem)], shade(top, -0.45), 1.2, 0.8)
        elif body == "kazak":
            p.poly([(90, 96), (110, 96), (106, 106), (94, 106)], shade(top, -0.15), shadow=False)
            for y in (150, 170):
                p.line([(74, y), (126, y)], shade(top, -0.35), 0.7, 0.45)
        elif body == "palto":
            p.poly([(92, 98), (108, 98), (100, 118)], inner, shadow=False)
            p.poly([(90, 98), (78, 106), (96, 138)], shade(top, 0.15))
            p.poly([(110, 98), (122, 106), (104, 138)], shade(top, -0.12))
            for y in (150, 172, 194):
                p.poly([(103, y), (106, y + 3), (103, y + 6), (100, y + 3)], INK, shadow=False, edge=False)

    if acc == "sirt":
        bag = c.get("acc_color", "#8E3B3B")
        p.line([(86, 99), (80, 176)], shade(bag, -0.3), 3.0)
        p.line([(114, 99), (120, 176)], shade(bag, -0.45), 3.0)

    mark["h0"] = len(p.parts)
    # Kafa: altıgen origami
    hd = [(100, 32), (118, 44), (116, 72), (100, 86), (84, 72), (82, 44)]
    p.facets([([(100, 32), (100, 86), (84, 72), (82, 44)], 0.05), ([(100, 32), (118, 44), (116, 72), (100, 86)], -0.15)], skin)
    p.poly([(84, 72), (100, 86), (116, 72), (100, 78)], shade(skin, -0.22), shadow=False)

    # Ön saç
    if hs in ("bob", "uzun", "atkuyrugu", "topuz"):
        p.facets([([(82, 48), (84, 38), (100, 28), (96, 50)], 0.05), ([(100, 28), (116, 36), (119, 50), (106, 42), (96, 50)], -0.2)], hair)
    if hs == "topuz":
        p.facets([([(100, 10), (100, 32), (90, 21)], 0.05), ([(100, 10), (110, 21), (100, 32)], -0.25)], hair)
    if bald:
        p.facets([([(82, 52), (82, 44), (88, 42), (88, 54)], 0.0)], hair, shadow=False)
        p.facets([([(118, 52), (118, 44), (112, 42), (112, 54)], -0.25)], hair, shadow=False)
        p.line([(92, 36), (100, 33), (108, 36)], shade(skin, 0.25), 0.9, 0.7)
    if hs == "kisa" and not bald:
        p.facets([([(82, 50), (84, 36), (100, 28), (100, 42), (90, 42)], 0.0), ([(100, 28), (116, 34), (119, 50), (110, 41), (100, 42)], -0.25)], hair)
    if hs == "yan" and not bald:
        p.facets([([(82, 52), (82, 38), (94, 28), (104, 46)], 0.0), ([(94, 28), (114, 30), (119, 48), (104, 46)], -0.25)], hair)
    if hs == "diken" and not bald:
        p.facets([([(82, 50), (78, 28), (90, 36), (92, 16), (100, 32)], 0.05), ([(100, 32), (110, 14), (112, 34), (124, 26), (119, 50), (100, 40)], -0.2)], hair)
    if hs == "kivircik":
        p.poly([(84, 46), (92, 34), (98, 46), (106, 34), (114, 46), (100, 40)], shade(hair, -0.2), shadow=False)

    # Yüz: göz çizgileri ve katlanmış burun
    p.line([(90, 59), (96, 60.5)], INK, 2.0)
    p.line([(104, 60.5), (110, 59)], INK, 2.0)
    p.line([(100, 56), (97, 69), (101, 70)], shade(skin, -0.35), 1.0, 0.9)
    p.line([(95, 76), (100, 77.5), (105, 76)], shade(skin, -0.45), 1.3, 0.9)
    wr = shade(skin, -0.38)
    if age in ("orta", "yasli"):
        p.line([(92, 66), (94, 73)], wr, 0.7, 0.6)
        p.line([(108, 66), (106, 73)], wr, 0.7, 0.6)
        if male:
            p.facets([([(93, 72), (100, 70), (107, 72), (105, 75), (100, 73.5), (95, 75)], -0.05)], hair, shadow=False)
    if age == "yasli":
        for y in (44, 48):
            p.line([(90, y), (100, y - 1), (110, y)], wr, 0.7, 0.55)
        p.line([(86, 58), (88, 62)], wr, 0.6, 0.5)
        p.line([(114, 58), (112, 62)], wr, 0.6, 0.5)
        if male:
            beard = [(86, 72), (114, 72), (110, 84), (100, 90), (90, 84)]
            p.facets([(beard[:3] + [(100, 90)], -0.1), ([beard[0], (100, 90), beard[4]], 0.05)], hair, shadow=False)
            p.line([(95, 77), (100, 78), (105, 77)], INK, 1.0, 0.7)
    if age == "genc":
        p.poly([(87, 68), (91, 67), (91, 70), (87, 71)], "#D88A7A", shadow=False, edge=False)
        p.poly([(109, 67), (113, 68), (113, 71), (109, 70)], "#D88A7A", shadow=False, edge=False)
    mark["h1"] = len(p.parts)

    ac = c.get("acc_color", "#C9A24A")
    if acc == "gozluk":
        for cx in (93, 107):
            p.line([(cx - 6, 56), (cx + 6, 56), (cx + 5, 64), (cx - 5, 64), (cx - 6, 56)], INK, 1.2)
        p.line([(99, 58), (101, 58)], INK, 1.2)
    elif acc == "atki":
        p.facets([([(86, 92), (114, 92), (118, 106), (82, 106)], 0.05)], ac)
        tail = [(106, 104), (118, 104)] + [(116, 166)] + p.tear((116, 166), (106, 162), 3) + [(106, 162)]
        p.facets([(tail, -0.2)], ac, torn=True)
    elif acc == "kulaklik":
        p.line([(81, 50), (88, 28), (112, 28), (119, 50)], INK, 2.4)
        p.facets([([(76, 46), (84, 46), (84, 62), (76, 62)], 0.0)], ac)
        p.facets([([(116, 46), (124, 46), (124, 62), (116, 62)], -0.25)], ac)
    elif acc == "bere":
        p.facets([([(80, 48), (84, 30), (100, 22), (100, 48)], 0.0), ([(100, 22), (116, 30), (120, 48), (100, 48)], -0.25)], ac)
        p.poly([(79, 42), (121, 42), (121, 50), (79, 50)], shade(ac, -0.12))
    elif acc == "kupe":
        for x in (83, 117):
            p.poly([(x, 72), (x + 3, 76), (x, 82), (x - 3, 76)], "#C9A24A", shadow=False)
    elif acc == "sapka":
        p.facets([([(82, 46), (100, 26), (100, 44)], 0.05), ([(100, 26), (118, 46), (100, 44)], -0.2)], ac)
        p.poly([(112, 42), (144, 46), (142, 52), (114, 48)], shade(ac, -0.3))
    elif acc == "canta":
        p.line([(128, 104), (144, 188)], shade(ac, -0.35), 2.2)
        p.facets([([(136, 186), (156, 186), (158, 218), (134, 218)], -0.05), ([(136, 186), (156, 186), (146, 198)], 0.15)], ac)

    mark["a1"] = len(p.parts)
    if age == "yasli":
        cane = "#6B4A30"
        p.line([(146, 236), (152, 372)], shade(cane, -0.2), 3.4)
        p.line([(136, 234), (140, 228), (148, 228), (148, 238)], cane, 3.4)

    parts = p.parts
    head_g = ag["head"]

    def wrap(seg, tr):
        return ['<g transform="%s">' % tr] + seg + ["</g>"] if tr and seg else seg
    head_acc = acc in HEAD_ACC
    out = parts[:mark["fig"]]
    fig = (wrap(parts[mark["bh0"]:mark["bh1"]], head_g) + parts[mark["bh1"]:mark["h0"]]
           + wrap(parts[mark["h0"]:mark["h1"]] + (parts[mark["h1"]:mark["a1"]] if head_acc else []), head_g)
           + ([] if head_acc else parts[mark["h1"]:mark["a1"]]) + parts[mark["a1"]:])
    out += wrap(fig, ag["fig"])
    body_svg = "\n  ".join(out)
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="28 6 144 388" width="260" height="500">\n'
            '  <title>%s (%s)</title>\n  %s\n</svg>\n' % (c["name"], age, body_svg))


CHARACTERS = [
    # Kadınlar
    dict(id="ayse", name="Ayşe", gender="female", role="Kitap Kurdu", bias="zeka", skin="acik", hair="bob", hair_color="#3A2A22",
         body="palto", hem=226, top="#4A6680", inner="#E9E0CC", bottom="#2E3B55", shoes="#5B3A29", acc="gozluk"),
    dict(id="nehir", name="Nehir", gender="female", role="Mahallenin Sesi", bias="sosyallik", skin="bugday", hair="uzun", hair_color="#4E2E20",
         body="elbise", top="#B8674A", bottom="#7A3B2A", shoes="#2B2622", acc="kupe", tights="#3A2A26"),
    dict(id="duru", name="Duru", gender="female", role="Koşucu", bias="saglik", skin="esmer", hair="atkuyrugu", hair_color="#241915",
         body="esofman", top="#4E8C88", stripe="#EAD9B5", bottom="#2B3A3E", shoes="#E3D9C4", acc="kulaklik", acc_color="#D2A03A"),
    dict(id="leyla", name="Leyla", gender="female", role="Hayalperest", bias="ruh", skin="acik", hair="kivircik", hair_color="#8E3B3B",
         body="palto", hem=240, top="#5E4E78", inner="#D9C9A8", bottom="#2E2A3A", shoes="#2B2622", acc="atki", acc_color="#D2A03A"),
    dict(id="asya", name="Asya", gender="female", role="Küçük Tüccar", bias="finans", skin="koyu", hair="topuz", hair_color="#1A1310",
         body="etek", top="#C99A3A", inner="#2E3B55", bottom="#6B4A30", shoes="#2B2622", acc="canta", acc_color="#8E3B3B", tights="#3A2A20"),
    # Erkekler
    dict(id="mehmet", name="Mehmet", gender="male", role="Meraklı Mucit", bias="zeka", skin="bugday", hair="yan", hair_color="#241915",
         body="ceket", top="#3E6A82", inner="#E9E0CC", bottom="#4A4A4E", shoes="#8E5B3E", acc="gozluk"),
    dict(id="kaan", name="Kaan", gender="male", role="Sahne Tozu", bias="sosyallik", skin="acik", hair="diken", hair_color="#C9A24A",
         body="ceket", top="#9A4E36", inner="#26211D", bottom="#2E3B55", shoes="#26211D"),
    dict(id="efe", name="Efe", gender="male", role="Sahaların Çocuğu", bias="saglik", skin="esmer", hair="kisa", hair_color="#1A1310",
         body="esofman", top="#5E8C4E", stripe="#E9E0CC", bottom="#D9CDB4", shoes="#26211D", acc="sapka", acc_color="#3E8FD1", long_sleeve=False),
    dict(id="yusuf", name="Yusuf", gender="male", role="Sessiz Şair", bias="ruh", skin="acik", hair="kivircik", hair_color="#4A3226",
         body="palto", hem=244, top="#55555F", inner="#D9C9A8", bottom="#26211D", shoes="#6B4A30", acc="atki", acc_color="#8E3B3B"),
    dict(id="tolga", name="Tolga", gender="male", role="Pazarcı", bias="finans", skin="koyu", hair="kisa", hair_color="#1A1310",
         body="kazak", top="#B07A36", bottom="#5B3A29", shoes="#26211D", acc="bere", acc_color="#8E3B3B"),
]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for c in CHARACTERS:
        with open(os.path.join(OUT, c["id"] + ".svg"), "w") as f:
            f.write(build(c))
        for age in AGES:
            with open(os.path.join(OUT, "%s_%s.svg" % (c["id"], age)), "w") as f:
                f.write(build(c, age))
    print("ok", len(CHARACTERS) * len(AGES))
