"""Zargonya kağıt dioramaları: üst üste yırtık kağıt katmanları ve sahte derinlik.

Her sahne bir "tünel"dir: en arkada küçük bir sahne, önünde delikleri giderek büyüyen
yırtık kağıt katmanları. Her katman arkasına geometrik gölge düşürür; yırtık kenarda
kağıdın beyaz özü görünür. Bazı figürler çerçeveden taşar (yanılsama). Filtre yoktur.
"""
import math
import os
import random

from gen_characters import shade

W, H = 480, 300
CORE = "#F7F1E3"
OUT = os.path.join(os.path.dirname(__file__), "scenes")


def fmt(pts):
    return " ".join("%.1f,%.1f" % p for p in pts)


class Scene:
    def __init__(self, seed):
        self.rng = random.Random(seed)
        self.name = seed
        self.parts = []

    def add(self, s):
        self.parts.append(s)

    def blob(self, cx, cy, rx, ry, n=70, wob=0.07, jag=0.018, phase=None):
        r = self.rng
        ph = [r.uniform(0, 6.28) for _ in range(3)] if phase is None else phase
        pts = []
        for i in range(n):
            a = 2 * math.pi * i / n
            k = 1 + wob * (0.6 * math.sin(2 * a + ph[0]) + 0.3 * math.sin(3 * a + ph[1]) + 0.25 * math.sin(5 * a + ph[2]))
            k += r.uniform(-jag, jag)
            pts.append((cx + rx * k * math.cos(a), cy + ry * k * math.sin(a)))
        return pts

    def soft_shadow(self, d, dx=3, dy=5, op=0.3, steps=4, rule="evenodd"):
        for s in range(steps, 0, -1):
            self.add('<path d="%s" fill="#000" fill-opacity="%.3f" fill-rule="%s" transform="translate(%.1f,%.1f)"/>'
                     % (d, op / steps * 1.6, rule, dx * s / steps * 1.4, dy * s / steps * 1.4))

    def frame(self, cx, cy, rx, ry, color, rim=None, fiber=True):
        """Ortası yırtık delikli tam kağıt katmanı."""
        ph = [self.rng.uniform(0, 6.28) for _ in range(3)]
        outer = "M-20,-20 H%d V%d H-20 Z " % (W + 20, H + 20)
        hole = self.blob(cx, cy, rx, ry, phase=ph)
        core_hole = [(cx + (x - cx) * 0.982, cy + (y - cy) * 0.975) for x, y in self.jitter(hole, 1.8)]
        d_main = outer + "M" + " L".join("%.1f,%.1f" % p for p in hole) + " Z"
        d_core = outer + "M" + " L".join("%.1f,%.1f" % p for p in core_hole) + " Z"
        self.soft_shadow(d_core)
        self.add('<path d="%s" fill="%s" fill-rule="evenodd"/>' % (d_core, CORE))
        self.add('<path d="%s" fill="%s" fill-rule="evenodd"/>' % (d_main, color))
        if rim:
            self.add('<path d="M%s Z" fill="none" stroke="%s" stroke-width="1.6" stroke-opacity="0.9"/>' % (" L".join("%.1f,%.1f" % p for p in self.jitter(hole, 0.4)), rim))
        if fiber:
            for _ in range(26):
                a = self.rng.uniform(0, 6.28)
                rr = self.rng.uniform(1.08, 1.9)
                x, y = cx + rx * rr * math.cos(a), cy + ry * rr * math.sin(a)
                L = self.rng.uniform(4, 10)
                t = self.rng.uniform(0, 3.14)
                self.add('<path d="M%.1f,%.1f l%.1f,%.1f" stroke="%s" stroke-width="0.7" stroke-opacity="0.35"/>'
                         % (x, y, L * math.cos(t), L * math.sin(t), shade(color, 0.25)))

    def jitter(self, pts, a):
        return [(x + self.rng.uniform(-a, a), y + self.rng.uniform(-a, a)) for x, y in pts]

    def torn_strip(self, y_top, color, amp=6, y_bottom=H + 20, core=True, shadow=True):
        """Ekran genişliğinde, üst kenarı yırtık şerit (tepe, yol, zemin)."""
        pts = [(-20, y_bottom)]
        n = 34
        base = self.rng.uniform(0, 6.28)
        for i in range(n + 1):
            x = -20 + (W + 40) * i / n
            y = y_top + amp * math.sin(i * 0.45 + base) + self.rng.uniform(-1.6, 1.6)
            pts.append((x, y))
        pts.append((W + 20, y_bottom))
        if shadow:
            self.add('<polygon points="%s" fill="#000" fill-opacity="0.18" transform="translate(0,-3)"/>' % fmt(pts))
        if core:
            self.add('<polygon points="%s" fill="%s" transform="translate(0,-1.4)"/>' % (fmt(pts), CORE))
        self.add('<polygon points="%s" fill="%s"/>' % (fmt(pts), color))

    def poly(self, pts, color, shadow=0.22, dx=2, dy=3):
        if shadow:
            self.add('<polygon points="%s" fill="#000" fill-opacity="%s" transform="translate(%s,%s)"/>' % (fmt(pts), shadow, dx, dy))
        self.add('<polygon points="%s" fill="%s"/>' % (fmt(pts), color))

    def circle(self, cx, cy, r, color, shadow=0.2):
        if shadow:
            self.add('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="#000" fill-opacity="%s" transform="translate(2,3)"/>' % (cx, cy, r, shadow))
        self.add('<circle cx="%.1f" cy="%.1f" r="%.1f" fill="%s"/>' % (cx, cy, r, color))

    # Origami parçaları
    def crane(self, x, y, s, color, flip=False):
        f = -1 if flip else 1
        P = lambda pts: [(x + f * px * s, y + py * s) for px, py in pts]
        self.poly(P([(0, 0), (-14, -12), (-4, 2)]), shade(color, 0.1), 0.2)
        self.poly(P([(0, 0), (16, -16), (6, 2)]), shade(color, -0.12), 0)
        self.poly(P([(-4, 2), (6, 2), (14, 6), (-12, 6)]), shade(color, -0.25), 0)
        self.poly(P([(14, 6), (20, -2), (22, 0)]), shade(color, -0.05), 0)

    def plane(self, x, y, s, color):
        P = lambda pts: [(x + px * s, y + py * s) for px, py in pts]
        self.poly(P([(0, 0), (40, -12), (12, 6)]), shade(color, 0.12), 0.25, 4, 7)
        self.poly(P([(12, 6), (40, -12), (16, 14)]), shade(color, -0.2), 0)
        self.poly(P([(12, 6), (16, 14), (14, 18)]), shade(color, -0.4), 0)

    def house(self, x, y, w, h, wall, roof):
        self.poly([(x, y), (x + w / 2, y), (x + w / 2, y + h), (x, y + h)], shade(wall, 0.05))
        self.poly([(x + w / 2, y), (x + w, y), (x + w, y + h), (x + w / 2, y + h)], shade(wall, -0.15), 0)
        self.poly([(x - 3, y), (x + w / 2, y - h * 0.55), (x + w / 2, y)], shade(roof, 0.08), 0.2)
        self.poly([(x + w / 2, y - h * 0.55), (x + w + 3, y), (x + w / 2, y)], shade(roof, -0.2), 0)
        self.poly([(x + w * 0.62, y + h * 0.45), (x + w * 0.82, y + h * 0.45), (x + w * 0.82, y + h), (x + w * 0.62, y + h)], shade(wall, -0.45), 0)

    def tower(self, x, y, w, h, color, windows="#EAD9B5"):
        self.poly([(x, y), (x + w * 0.55, y - 4), (x + w * 0.55, y + h), (x, y + h)], shade(color, 0.05))
        self.poly([(x + w * 0.55, y - 4), (x + w, y), (x + w, y + h), (x + w * 0.55, y + h)], shade(color, -0.2), 0)
        for r in range(int(h // 12)):
            for c in range(2):
                self.add('<rect x="%.1f" y="%.1f" width="4" height="5" fill="%s" fill-opacity="0.8"/>' % (x + 4 + c * (w * 0.55 - 12) / 1.2, y + 6 + r * 12, windows))

    def person(self, x, y, s, color, skin="#CFA07A", shadow=0.25):
        P = lambda pts: [(x + px * s, y + py * s) for px, py in pts]
        self.poly(P([(-6, 10), (0, 9), (0, 34), (-7, 34)]), shade(color, 0.05), shadow)
        self.poly(P([(0, 9), (6, 10), (7, 34), (0, 34)]), shade(color, -0.22), 0)
        self.poly(P([(0, -4), (5, 0), (4, 6), (0, 8), (-4, 6), (-5, 0)]), skin, 0)
        self.poly(P([(0, -4), (5, 0), (4, 6), (0, 8)]), shade(skin, -0.18), 0)

    def svg(self, title):
        cid = "clip_" + self.name
        return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">\n<title>%s</title>\n'
                '<defs><clipPath id="%s"><rect width="%d" height="%d" rx="6"/></clipPath></defs>\n<g clip-path="url(#%s)">\n%s\n</g></svg>\n'
                % (W, H, W, H, title, cid, W, H, cid, "\n".join(self.parts)))


def tunnel(sc, colors, cx=240, cy=150, rim=None, start=(118, 66), end=(262, 170), drift=(0, 0)):
    n = len(colors)
    for i, col in enumerate(colors):
        t = i / (n - 1)
        rx = start[0] + (end[0] - start[0]) * t ** 1.15
        ry = start[1] + (end[1] - start[1]) * t ** 1.15
        sc.frame(cx + drift[0] * (1 - t), cy + drift[1] * (1 - t), rx, ry, col, rim=rim)


def pastel():
    sc = Scene("pastel")
    sc.add('<rect width="%d" height="%d" fill="#CFE2E4"/>' % (W, H))
    sc.circle(282, 108, 20, "#F2D27A", 0)
    sc.circle(282, 108, 13, "#F7E2A0", 0)
    sc.torn_strip(150, "#BFAE8A", 9)
    sc.torn_strip(160, "#A8C394", 5)
    sc.house(196, 140, 22, 22, "#EFE3C6", "#B8674A")
    sc.house(226, 146, 18, 16, "#F4EAD3", "#4E8C88")
    sc.tower(258, 124, 18, 38, "#E3D2AE")
    sc.add('<path d="M296,170 L296,112 M290,112 L330,112 M324,112 L324,130" stroke="#D2A03A" stroke-width="2.4" fill="none"/>')
    sc.torn_strip(176, "#8DB07D", 4)
    sc.torn_strip(190, "#E7D7B4", 3)
    tunnel(sc, ["#9DBF8A", "#7FA67A", "#5E8C6E", "#4E7466", "#3B5A58"], drift=(10, -4))
    sc.crane(300, 92, 1.0, "#FFFFFF")
    sc.crane(352, 70, 1.4, "#F4EAD3")
    sc.crane(408, 40, 2.0, "#FFFFFF", flip=False)
    return sc.svg("Pastel Diorama")


def kriz():
    sc = Scene("kriz")
    sc.add('<rect width="%d" height="%d" fill="#3A3634"/>' % (W, H))
    sc.circle(240, 210, 60, "#5A1F1F", 0)
    # Yırtılmış harita: iki parça
    left = [(150, 96), (236, 92)] + [(244, 120), (230, 146), (246, 176), (232, 206)] + [(146, 204)]
    right = [(254, 92), (334, 98), (330, 206), (248, 206), (262, 176), (246, 146), (258, 120)]
    sc.poly(left, "#D9D5CC", 0.35, -4, 6)
    sc.add('<polygon points="%s" fill="%s" transform="translate(1,1.5)"/>' % (fmt([(236, 92), (244, 120), (230, 146), (246, 176), (232, 206)]), CORE))
    sc.poly(right, "#CFCAC0", 0.35, 4, 6)
    for pts in ([(160, 120), (190, 112), (220, 128)], [(270, 120), (300, 132), (320, 118)], [(166, 170), (200, 160), (226, 176)]):
        sc.add('<path d="M%s" stroke="#9C978E" stroke-width="1.2" fill="none"/>' % " L".join("%d,%d" % p for p in pts))
    sc.tower(176, 140, 14, 46, "#6B6862", "#9C978E")
    sc.house(282, 160, 22, 20, "#8C8984", "#55524D")
    sc.person(247, 102, 0.9, "#3E8FD1", shadow=0.4)
    tunnel(sc, ["#8C8984", "#77736E", "#615E5A", "#4C4946", "#36332F"], drift=(-8, 4))
    for i in range(7):
        x = 60 + i * 60 + sc.rng.uniform(-10, 10)
        sc.poly([(x, 262), (x + 14, 258), (x + 10, 272)], "#B8B3AA", 0.3)
    return sc.svg("Gri Yırtık Harita")


def altin():
    sc = Scene("altin")
    sc.add('<rect width="%d" height="%d" fill="#F2D88E"/>' % (W, H))
    for r, col in ((70, "#F7E6B0"), (46, "#FFF4D0")):
        sc.circle(240, 150, r, col, 0)
    # Altın kapı ve sikke yığını
    sc.poly([(214, 92), (266, 92), (266, 200), (214, 200)], "#2E3B55", 0.3)
    sc.poly([(220, 98), (260, 98), (260, 200), (220, 200)], "#FFF6DA", 0)
    for i in range(6):
        y = 194 - i * 6
        sc.add('<ellipse cx="%d" cy="%d" rx="16" ry="4" fill="#9A7A30"/><ellipse cx="%d" cy="%d" rx="16" ry="4" fill="#C9A24A" transform="translate(0,-2)"/>' % (190, y, 190, y))
    for i in range(9):
        y = 194 - i * 6
        sc.add('<ellipse cx="%d" cy="%d" rx="14" ry="3.6" fill="#9A7A30"/><ellipse cx="%d" cy="%d" rx="14" ry="3.6" fill="#D9B45A" transform="translate(0,-2)"/>' % (292, y, 292, y))
    sc.person(240, 160, 0.95, "#3E8FD1")
    tunnel(sc, ["#3B4A68", "#2E3B55", "#26314A", "#1E2638", "#161C2A"], rim="#C9A24A")
    sc.add('<circle cx="70" cy="70" r="40" fill="none" stroke="#C9A24A" stroke-width="2.5" stroke-opacity="0.7"/>')
    sc.add('<circle cx="100" cy="92" r="30" fill="none" stroke="#C9A24A" stroke-width="2" stroke-opacity="0.6"/>')
    for x, y in ((404, 236), (430, 210), (380, 258)):
        sc.add('<ellipse cx="%d" cy="%d" rx="12" ry="12" fill="#000" fill-opacity="0.3" transform="translate(3,4)"/>' % (x, y))
        sc.add('<circle cx="%d" cy="%d" r="12" fill="#C9A24A"/><circle cx="%d" cy="%d" r="8" fill="none" stroke="#9A7A30" stroke-width="1.5"/>' % (x, y, x, y))
    return sc.svg("Lacivert ve Altın")


def kalabalik():
    sc = Scene("kalabalik")
    sc.add('<rect width="%d" height="%d" fill="#CDB892"/>' % (W, H))
    sc.circle(240, 168, 54, "#E3D2AE", 0)
    ring = []
    for i in range(12):
        a = 2 * math.pi * i / 12
        ring.append((240 + 92 * math.cos(a), 166 + 40 * math.sin(a), a))
    for x, y, a in sorted(ring, key=lambda t: t[1]):
        col = "#8E3B3B" if int(x) % 3 == 0 else "#3A3633"
        sc.person(x, y - 30, 1.0, col, skin=shade(col, 0.2))
    sc.person(240, 132, 1.1, "#3E8FD1")
    tunnel(sc, ["#B49E7C", "#8E3B3B", "#6E2E2E", "#3A3633", "#262220"], drift=(0, 6))
    for x, y, s in ((60, 250, 1.8), (420, 60, 1.6), (40, 70, 1.3)):
        sc.poly([(x, y), (x + 20 * s, y - 24 * s), (x + 26 * s, y + 2 * s)], "#2B2622", 0.35, 4, 6)
        sc.poly([(x + 20 * s, y - 24 * s), (x + 34 * s, y - 8 * s), (x + 26 * s, y + 2 * s)], "#8E3B3B", 0)
    return sc.svg("Kalabalık Origami")


def sinav():
    sc = Scene("sinav")
    sc.add('<rect width="%d" height="%d" fill="#E9DEC6"/>' % (W, H))
    sc.poly([(196, 88), (288, 82), (296, 210), (190, 214)], "#FBF7EC", 0.3, 5, 7)
    for i in range(8):
        y = 106 + i * 12
        sc.add('<path d="M206,%d L%d,%d" stroke="#9AA6B8" stroke-width="1.2"/>' % (y, 270 - (i % 3) * 14, y - 1))
        sc.add('<circle cx="276" cy="%d" r="3" fill="none" stroke="#2E3B55" stroke-width="1"/>' % (y - 1))
    sc.add('<path d="M206,122 l4,4 l8,-9" stroke="#8E3B3B" stroke-width="2" fill="none"/>')
    sc.circle(300, 110, 20, "#F4EAD3")
    sc.add('<circle cx="300" cy="110" r="15" fill="none" stroke="#2B2622" stroke-width="1.4"/><path d="M300,110 L300,99 M300,110 L308,114" stroke="#8E3B3B" stroke-width="2"/>')
    sc.poly([(168, 202), (238, 140), (244, 146), (174, 208)], "#D2A03A", 0.3)
    sc.poly([(168, 202), (174, 208), (164, 212)], "#2B2622", 0)
    tunnel(sc, ["#D9CDB4", "#C7B08A", "#4E8C88", "#3B6B6A", "#2E3B55"], drift=(6, 2))
    for i, (x, y, r) in enumerate(((52, 236, -18), (420, 230, 12), (78, 60, 8))):
        sc.add('<g transform="translate(%d,%d) rotate(%d)"><rect x="-26" y="-18" width="52" height="36" fill="#000" fill-opacity="0.3" transform="translate(4,6)"/><rect x="-26" y="-18" width="52" height="36" fill="#FBF7EC"/><path d="M-18,-8 H16 M-18,0 H10 M-18,8 H14" stroke="#9AA6B8" stroke-width="1.2"/></g>' % (x, y, r))
    return sc.svg("Sınav Günü")


def goc():
    sc = Scene("goc")
    sc.add('<rect width="%d" height="%d" fill="#F4E3B8"/>' % (W, H))
    for r, col in ((90, "#F7EBC8"), (60, "#FBF3DB"), (34, "#FFFFFF")):
        sc.circle(250, 140, r, col, 0)
    sc.torn_strip(196, "#9FB6C9", 4)
    sc.torn_strip(206, "#7E9CB4", 3)
    tunnel(sc, ["#B8C9D6", "#8FA9BE", "#5D7E98", "#3F5D78", "#2E3B55"], drift=(8, -6))
    sc.plane(300, 140, 1.0, "#FFFFFF")
    sc.plane(360, 60, 2.2, "#F4EAD3")
    sc.add('<path d="M120,250 Q220,210 300,150" stroke="#F4EAD3" stroke-width="2" stroke-dasharray="6 6" fill="none" stroke-opacity="0.8"/>')
    return sc.svg("Yurt Dışı Teklifi")


SCENES = [
    ("pastel", "Pastel Diorama", "Ekonomi ≥ 60", pastel),
    ("kriz", "Gri Yırtık Harita", "Ekonomi ≤ 40 veya kriz", kriz),
    ("altin", "Lacivert ve Altın", "Para / yolsuzluk olayları", altin),
    ("kalabalik", "Kalabalık Origami", "Siyasi iklim ≤ 35", kalabalik),
    ("sinav", "Sınav Günü", "Olay kartı örneği", sinav),
    ("goc", "Yurt Dışı Teklifi", "Olay kartı örneği", goc),
]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for sid, _, _, fn in SCENES:
        with open(os.path.join(OUT, sid + ".svg"), "w") as f:
            f.write(fn())
    print("ok", len(SCENES))
