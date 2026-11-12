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

    def tear_line(self, a, b, n=16, amp=2.2):
        return [a] + [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n + self.rng.uniform(-amp, amp)) for i in range(1, n)] + [b]

    def torn_rect(self, cx, cy, w, h, amp=2.4, n=9, rot=0.0):
        """Kenarları yırtık dörtgen (saat yönünde noktalar)."""
        c = [(cx - w / 2, cy - h / 2), (cx + w / 2, cy - h / 2), (cx + w / 2, cy + h / 2), (cx - w / 2, cy + h / 2)]
        pts = []
        for i in range(4):
            a, b = c[i], c[(i + 1) % 4]
            pts.append(a)
            dx, dy = b[0] - a[0], b[1] - a[1]
            ln = max((dx * dx + dy * dy) ** 0.5, 1)
            nx, ny = -dy / ln, dx / ln
            k = max(3, int(n * ln / 120))
            for j in range(1, k):
                t = j / k + self.rng.uniform(-0.02, 0.02)
                o = self.rng.uniform(-amp, amp)
                pts.append((a[0] + dx * t + nx * o, a[1] + dy * t + ny * o))
        if rot:
            r = math.radians(rot)
            cs, sn = math.cos(r), math.sin(r)
            pts = [(cx + (x - cx) * cs - (y - cy) * sn, cy + (x - cx) * sn + (y - cy) * cs) for x, y in pts]
        return pts

    def square_ring(self, cx, cy, hw, hh, margin, color, rot=0.0):
        """Kare yırtık delikli kağıt çerçeve: dış kenar da yırtık."""
        outer = self.torn_rect(cx, cy, hw + 2 * margin, hh + 2 * margin, 2.8, 10, rot)
        hole = self.torn_rect(cx, cy, hw, hh, 3.0, 11, rot)
        core_hole = self.torn_rect(cx, cy, hw - 5, hh - 5, 2.2, 13, rot)
        P = lambda pts: "M" + " L".join("%.1f,%.1f" % p for p in pts) + " Z"
        d_core = P(outer) + " " + P(core_hole[::-1])
        d_main = P(outer) + " " + P(hole[::-1])
        self.soft_shadow(d_core, 3, 5, 0.32, 4)
        self.add('<path d="%s" fill="%s" fill-rule="evenodd"/>' % (d_core, CORE))
        self.add('<path d="%s" fill="%s" fill-rule="evenodd"/>' % (d_main, color))
        for _ in range(14):
            x = self.rng.uniform(cx - hw / 2 - margin, cx + hw / 2 + margin)
            y = self.rng.uniform(cy - hh / 2 - margin, cy + hh / 2 + margin)
            if abs(x - cx) > hw / 2 + 3 or abs(y - cy) > hh / 2 + 3:
                t = self.rng.uniform(0, 3.14)
                self.add('<path d="M%.1f,%.1f l%.1f,%.1f" stroke="%s" stroke-width="0.7" stroke-opacity="0.35"/>' % (x, y, 6 * math.cos(t), 6 * math.sin(t), shade(color, 0.25)))

    def cloud(self, cx, cy, rx, ry, color="#FBF7EC"):
        pts = self.blob(cx, cy, rx, ry, n=40, wob=0.18, jag=0.04)
        pts = [(x, min(y, cy + ry * 0.35)) for x, y in pts]
        self.poly(pts, CORE, 0.18, 3, 4)
        self.poly(pts, color, 0)

    def bird(self, x, y, s, color, up=True):
        """Kanatları kalkık origami kuş; ipi bağlamak için ayak noktasını döndürür."""
        P = lambda pts: [(x + px * s, y + py * s) for px, py in pts]
        wy = -20 if up else -8
        self.poly(P([(-2, 0), (-16, wy), (-6, -2)]), shade(color, -0.12), 0.22, 3, 5)
        self.poly(P([(-12, 2), (14, -2), (22, -10), (18, 0), (8, 6)]), shade(color, 0.05), 0.22, 3, 5)
        self.poly(P([(14, -2), (22, -10), (26, -8)]), shade(color, -0.25), 0)
        self.poly(P([(-12, 2), (-22, -6), (-6, 4)]), shade(color, -0.2), 0)
        self.poly(P([(2, 0), (12, wy - 4), (8, -1)]), shade(color, 0.15), 0)
        return (x + 2 * s, y + 5 * s)

    def string(self, a, b, sag=10, color="#4A3F35"):
        mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + sag
        self.add('<path d="M%.1f,%.1f Q%.1f,%.1f %.1f,%.1f" stroke="#000" stroke-opacity="0.18" stroke-width="1.4" fill="none" transform="translate(2,3)"/>' % (a[0], a[1], mx, my, b[0], b[1]))
        self.add('<path d="M%.1f,%.1f Q%.1f,%.1f %.1f,%.1f" stroke="%s" stroke-width="1" fill="none"/>' % (a[0], a[1], mx, my, b[0], b[1], color))

    def house3d(self, x, y, s, wall="#F4EAD3", roof="#B8674A", rot=-6):
        """Katlanmış kağıttan üç boyutlu ev. (x, y) taban sol ön köşe. İp bağlama noktalarını döndürür."""
        r = math.radians(rot)
        cs, sn = math.cos(r), math.sin(r)
        ox, oy = x + 30 * s, y - 20 * s

        def T(pts):
            out = []
            for px, py in pts:
                qx, qy = x + px * s, y + py * s
                out.append((ox + (qx - ox) * cs - (qy - oy) * sn, oy + (qx - ox) * sn + (qy - oy) * cs))
            return out
        front = [(0, -34), (34, -34), (34, 0), (0, 0)]
        side = [(34, -34), (58, -44), (58, -10), (34, 0)]
        gable = [(0, -34), (17, -58), (34, -34)]
        roof_r = [(17, -58), (41, -68), (58, -44), (34, -34)]
        sh = T(front + side[1:3])
        self.poly(T(front[:2] + [(17, 0), (0, 0)][::-1][::-1]), wall, 0)
        self.poly(T([(0, -34), (17, -34), (17, 0), (0, 0)]), shade(wall, 0.06), 0)
        self.poly(T([(17, -34), (34, -34), (34, 0), (17, 0)]), shade(wall, -0.06), 0)
        self.poly(T(side), shade(wall, -0.26), 0)
        self.poly(T(gable), shade(wall, 0.02), 0)
        self.poly(T([(0, -34), (17, -58), (17, -34)]), shade(wall, 0.1), 0)
        self.poly(T(roof_r), shade(roof, -0.05), 0.15, 1, 2)
        self.poly(T([(17, -58), (41, -68), (46, -56), (25, -46)]), shade(roof, 0.12), 0)
        self.poly(T([(-3, -33), (17, -60), (20, -57), (2, -32)]), shade(roof, -0.25), 0)
        self.poly(T([(42, -64), (48, -66), (48, -78), (42, -76)]), shade(wall, -0.35), 0)
        self.poly(T([(48, -66), (52, -64), (52, -76), (48, -78)]), shade(wall, -0.5), 0)
        self.poly(T([(11, -18), (23, -18), (23, 0), (11, 0)]), shade(roof, -0.45), 0)
        self.poly(T([(4, -30), (12, -30), (12, -22), (4, -22)]), "#3E5C76", 0)
        self.poly(T([(40, -34), (48, -37), (48, -27), (40, -24)]), "#2E4458", 0)
        self.poly(T([(40, -18), (48, -21), (48, -11), (40, -8)]), "#2E4458", 0)
        self.add('<path d="M%s" stroke="%s" stroke-width="0.8" stroke-opacity="0.6" fill="none"/>' % (" L".join("%.1f,%.1f" % p for p in T([(17, -58), (25, -46), (34, -34)])), shade(roof, -0.4)))
        return {"peak": T([(17, -58)])[0], "eave": T([(-3, -33)])[0], "chim": T([(45, -77)])[0], "ridge": T([(41, -68)])[0], "corner": T([(0, -10)])[0]}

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
    sc = Scene("pastel2")
    sc.add('<rect width="%d" height="%d" fill="#D7E6E2"/>' % (W, H))
    sc.circle(70, 64, 26, "#F2D27A", 0.12)
    sc.circle(70, 64, 18, "#F7E2A0", 0)
    sc.cloud(150, 48, 48, 16)
    sc.cloud(40, 118, 34, 11)
    sc.torn_strip(214, "#C9B48C", 10)
    sc.torn_strip(232, "#A8C394", 6)
    sc.torn_strip(256, "#8DB07D", 4)
    sc.torn_strip(276, "#E7D7B4", 3)
    cx, cy = 342, 150
    sc.add('<rect x="270" y="80" width="150" height="140" fill="#CFE2E4"/>')
    inner = sc.torn_rect(cx, cy, 160, 150, 2, 10)
    sc.poly(inner, "#CFE2E4", 0)
    sc.cloud(318, 104, 22, 7)
    sc.add('<polygon points="%s" fill="#B9CFA0"/>' % fmt([(262, 196)] + sc.tear_line((262, 186), (422, 182)) + [(422, 230), (262, 230)]))
    sc.add('<ellipse cx="350" cy="204" rx="38" ry="6" fill="#000" fill-opacity="0.18"/>')
    anchors = sc.house3d(312, 182, 1.1, "#F4EAD3", "#B8674A", rot=-7)
    rots = [-2.5, 1.5, -1.2, 2.2, -0.8]
    cols = ["#A8C394", "#8DB07D", "#6E9C72", "#4E8C88", "#3B6B6A"]
    for i, col in enumerate(cols):
        sc.square_ring(cx + i * 1.5, cy - i * 1.0, 118 + i * 22, 108 + i * 22, 16, col, rots[i])
    birds = [(70, 96, 1.5, "#FFFFFF"), (140, 70, 1.15, "#F4EAD3"), (112, 150, 1.3, "#FBF7EC"), (180, 118, 0.95, "#FFFFFF"), (46, 176, 1.05, "#F4EAD3")]
    targets = ["peak", "ridge", "eave", "peak", "corner"]
    feet = [sc.bird(x, y, s_, c) for x, y, s_, c in birds]
    for f, t in zip(feet, targets):
        sc.string(f, anchors[t], sag=8 + sc.rng.uniform(-4, 6))
    return sc.svg("Pastel Diorama")


def kriz():
    sc = Scene("kriz3")
    sc.add('<rect width="%d" height="%d" fill="#8E8E90"/>' % (W, H))
    sc.add('<path d="M240,0 L240,120" stroke="#7E7E80" stroke-width="1"/>')
    def cloud(cx, cy, w, col="#B4B4B6"):
        pts = sc.blob(cx, cy, w, 9, n=36, wob=0.25, jag=0.03)
        pts = [(x, min(y, cy + 4)) for x, y in pts]
        sc.poly(pts, col, 0.25, 2, 3)
    for cx, cy, w in ((70, 14, 40), (200, 26, 30), (380, 12, 46), (440, 40, 26)):
        cloud(cx, cy, w)
    for y0, col, amp in ((70, "#A2A2A4", 16), (92, "#B0B0B2", 12)):
        pts = [(-20, 320)] + [(x, y0 + amp * math.sin(x / 38 + y0) + sc.rng.uniform(-2, 2)) for x in range(-20, 510, 10)] + [(500, 320)]
        sc.add('<polygon points="%s" fill="#000" fill-opacity="0.2" transform="translate(0,-3)"/><polygon points="%s" fill="%s"/>' % (fmt(pts), fmt(pts), col))
    def tree(x, y, s_, bare=False, col="#6E6E70"):
        sc.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke="%s" stroke-width="%.1f"/>' % (x, y, x, y - 14 * s_, col, 1.6 * s_))
        if bare:
            for dx, dy in ((-6, -20), (6, -22), (-3, -26), (4, -16)):
                sc.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke="%s" stroke-width="%.1f"/>' % (x, y - 10 * s_, x + dx * s_, y + dy * s_, col, 0.9 * s_))
        else:
            sc.poly(sc.blob(x, y - 20 * s_, 7 * s_, 9 * s_, n=16, wob=0.15, jag=0.05), col, 0.25)
    for x in range(20, 200, 22):
        tree(x, 108 + sc.rng.uniform(-4, 4), 0.9, col="#7E7E80")
    for x in range(300, 470, 24):
        tree(x, 104 + sc.rng.uniform(-4, 4), 0.9, bare=sc.rng.random() < 0.5, col="#7E7E80")
    # Yarık: koyu dip ve kat kat duvarlar
    sc.add('<polygon points="130,120 370,118 370,310 130,310" fill="#26262A"/>')
    EL = [(210, 120), (206, 140), (220, 150), (198, 176), (186, 210), (160, 240), (148, 280), (140, 320)]
    ER = [(282, 118), (292, 160), (300, 200), (330, 250), (360, 320)]
    for edge, inner, base, sgn in ((EL, 236, "#7A7A7C", 1), (ER, 262, "#8A8A8C", -1)):
        ys = [p_[1] for p_ in edge]
        def ex(y):
            for (x0, y0), (x1, y1) in zip(edge, edge[1:]):
                if y0 <= y <= y1:
                    return x0 + (x1 - x0) * (y - y0) / max(1, y1 - y0)
            return edge[-1][0]
        n = 7
        for i in range(n):
            t0, t1 = i / n, (i + 1) / n
            pts_a, pts_b = [], []
            for y in range(int(ys[0]), 322, 12):
                xe = ex(y)
                xa = xe + (inner - xe) * t0 + sc.rng.uniform(-2, 2)
                xb = xe + (inner - xe) * t1 + sc.rng.uniform(-2, 2)
                pts_a.append((xa, y)); pts_b.append((xb, y))
            col = shade(base, -0.07 * i + sc.rng.uniform(-0.05, 0.05))
            sc.add('<polygon points="%s" fill="%s"/>' % (fmt(pts_a + pts_b[::-1]), col))
            sc.add('<polyline points="%s" stroke="#000" stroke-opacity="0.25" stroke-width="1.2" fill="none"/>' % fmt(pts_b))
        for k in range(5):
            y = sc.rng.uniform(150, 300)
            xe = ex(y)
            sc.add('<path d="M%.1f,%.1f l%.1f,%.1f l%.1f,%.1f" stroke="#2A2A2C" stroke-width="1" fill="none"/>' % (xe + sgn * 6, y, sgn * 8, 10, -sgn * 3, 12))
    # Düşen grafik kağıtları ve parçalar
    def chart(x, y, w, h, rot):
        sc.add('<g transform="rotate(%d %d %d)">' % (rot, x, y))
        sc.poly([(x - w / 2, y - h / 2), (x + w / 2, y - h / 2), (x + w / 2, y + h / 2), (x - w / 2, y + h / 2)], "#E8E8E6", 0.35, 3, 4)
        for k in range(4):
            bh = (4 - k) * h * 0.14
            sc.add('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#6E6E70"/>' % (x - w / 2 + 4 + k * w * 0.18, y + h / 2 - 4 - bh, w * 0.1, bh))
        sc.add('<path d="M%.1f,%.1f L%.1f,%.1f L%.1f,%.1f L%.1f,%.1f" stroke="#3A3A3C" stroke-width="1.2" fill="none"/>' % (x - w / 2 + 4, y - h / 4, x - w / 8, y - h / 8, x + w / 8, y - h / 3, x + w / 2 - 4, y + h / 4))
        sc.add('</g>')
    chart(228, 150, 30, 22, 18)
    chart(262, 196, 34, 24, -12)
    chart(236, 240, 30, 22, 26)
    chart(274, 266, 26, 20, -30)
    for x, y, sz, r in ((250, 138, 7, 20), (218, 212, 6, -15), (284, 232, 8, 40), (256, 286, 7, 10)):
        sc.add('<g transform="rotate(%d %d %d)">' % (r, x, y))
        sc.poly([(x - sz, y - sz), (x + sz, y - sz), (x + sz, y + sz), (x - sz, y + sz)], "#C8C8C6", 0.3)
        sc.poly([(x - sz, y - sz), (x + sz, y - sz), (x + sz * 0.6, y - sz * 1.4), (x - sz * 1.4, y - sz * 1.4)], "#E0E0DE", 0)
        sc.add('</g>')
    sc.add('<g transform="rotate(-18 292 160)"><rect x="282" y="150" width="20" height="20" fill="none" stroke="#D8D8D6" stroke-width="1.6"/><path d="M282,150 L302,170 M302,150 L282,170" stroke="#D8D8D6" stroke-width="1.2"/></g>')
    # Sol plato
    left = [(-20, 128), (210, 120)] + [(206 + sc.rng.uniform(-3, 3), 140), (220, 150), (198, 176), (186, 210), (160, 240), (148, 280), (140, 320)] + [(-20, 320)]
    sc.add('<polygon points="%s" fill="#000" fill-opacity="0.35" transform="translate(4,4)"/>' % fmt(left))
    sc.add('<polygon points="%s" fill="#F4F4F2" transform="translate(1,1.5)"/>' % fmt(left))
    sc.add('<polygon points="%s" fill="#E2E2E0"/>' % fmt(left))
    sc.add('<path d="M206,140 L220,150 L198,176 L186,210 L160,240 L148,280" stroke="#9C9C9E" stroke-width="1" fill="none"/>')
    # Sağ plato (iki basamak)
    right = [(282, 118), (500, 116), (500, 320), (360, 320), (330, 250), (300, 200), (292, 160)]
    sc.add('<polygon points="%s" fill="#000" fill-opacity="0.35" transform="translate(-4,4)"/>' % fmt(right))
    sc.add('<polygon points="%s" fill="#F0F0EE" transform="translate(-1,1.5)"/>' % fmt(right))
    sc.add('<polygon points="%s" fill="#C8C8C6"/>' % fmt(right))
    ledge = [(330, 220), (500, 210), (500, 320), (372, 320), (350, 270)]
    sc.add('<polygon points="%s" fill="#000" fill-opacity="0.3" transform="translate(-3,-4)"/><polygon points="%s" fill="#BCBCBA"/>' % (fmt(ledge), fmt(ledge)))
    # Binalar
    def building(x, y, w, h, label=None, col="#ECECEA", tower=False, chim=0):
        sc.poly([(x, y), (x + w * 0.8, y), (x + w * 0.8, y + h), (x, y + h)], col, 0.35, 3, 4)
        sc.poly([(x + w * 0.8, y), (x + w, y - 4), (x + w, y + h - 3), (x + w * 0.8, y + h)], shade(col, -0.2), 0)
        for k in range(chim):
            cx_ = x + 6 + k * 10
            sc.poly([(cx_, y - 20), (cx_ + 6, y - 20), (cx_ + 6, y), (cx_, y)], col, 0.25)
        for k in range(int(w * 0.8 // 9)):
            sc.add('<rect x="%.1f" y="%.1f" width="4" height="5" fill="%s"/>' % (x + 4 + k * 9, y + h * 0.45, shade(col, -0.45)))
        if label:
            sc.add('<text x="%.1f" y="%.1f" font-family="sans-serif" font-size="7" font-weight="bold" fill="#4A4A4C" text-anchor="middle">%s</text>' % (x + w * 0.4, y + h * 0.32, label))
        if tower:
            sc.poly([(x + w * 0.3, y - 14), (x + w * 0.5, y - 14), (x + w * 0.5, y), (x + w * 0.3, y)], col, 0.25)
            sc.poly([(x + w * 0.27, y - 14), (x + w * 0.4, y - 22), (x + w * 0.53, y - 14)], shade(col, -0.15), 0)
    building(36, 104, 64, 30, "OKUL", tower=True)
    building(126, 92, 44, 30, None, chim=2)
    building(168, 96, 30, 26, "BANKA")
    building(330, 94, 44, 30, None, col="#D8D8D6", chim=2)
    building(380, 96, 30, 26, "BANKA", col="#D8D8D6")
    building(424, 66, 26, 54, None, col="#D0D0CE")
    sc.add('<path d="M452,66 L452,122 M458,66 L458,122 M452,76 L458,76 M452,90 L458,90 M452,104 L458,104" stroke="#9C9C9E" stroke-width="0.8"/>')
    sc.add('<path d="M104,108 L104,134 M118,108 L118,134 M104,118 L118,118 M104,128 L118,128" stroke="#9C9C9E" stroke-width="0.8"/>')
    # Yıkık evler ve kuru ağaçlar (sağ)
    sc.house(312, 150, 20, 16, "#D8D8D6", "#8E8E90")
    sc.house(346, 154, 24, 18, "#D0D0CE", "#7E7E80")
    sc.house(404, 158, 32, 24, "#C8C8C6", "#6E6E70")
    sc.add('<path d="M412,148 l6,6 l-3,4 l7,5" stroke="#3A3A3C" stroke-width="1.2" fill="none"/>')
    sc.house(410, 244, 34, 26, "#B8B8B6", "#5E5E60")
    sc.add('<path d="M420,232 l6,8 l-4,3 l8,6" stroke="#2A2A2C" stroke-width="1.3" fill="none"/>')
    for x, y in ((392, 186), (456, 190), (460, 270), (392, 276)):
        tree(x, y, 1.5, bare=True, col="#4A4A4C")
    # İnsanlar: el ele göç kuyruğu (sol) ve dağınık figürler (sağ)
    DARK = "#5A5A5C"
    path_pts = [(196, 136), (180, 140), (166, 144), (152, 146), (138, 148), (124, 150), (110, 152), (96, 154), (82, 158), (68, 162), (56, 168), (44, 176)]
    for i, (x, y) in enumerate(path_pts):
        k = 0.55 if i % 3 == 1 else 0.75
        sc.person(x, y - 34 * k, k, DARK, skin=DARK, shadow=0.25)
        if i + 1 < len(path_pts):
            nx, ny = path_pts[i + 1]
            sc.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke="%s" stroke-width="1.4"/>' % (x - 5 * k, y - 20 * k, nx + 5 * 0.7, ny - 20 * 0.7, DARK))
    for x, y, k, bag in ((30, 214, 0.9, True), (58, 222, 0.6, False), (88, 236, 1.0, False), (112, 230, 0.95, True), (20, 270, 1.05, False), (46, 280, 0.65, False), (72, 278, 1.0, True), (130, 196, 0.9, False)):
        sc.person(x, y - 34 * k, k, DARK, skin=DARK, shadow=0.25)
        if bag:
            sc.poly([(x + 6 * k, y - 14 * k), (x + 14 * k, y - 14 * k), (x + 14 * k, y - 6 * k), (x + 6 * k, y - 6 * k)], "#3A3A3C", 0.2)
    for x, y, k in ((326, 130, 0.7), (338, 132, 0.7), (380, 196, 0.85), (396, 200, 0.8), (448, 206, 0.85)):
        sc.person(x, y - 34 * k, k, DARK, skin=DARK, shadow=0.25)
    return sc.svg("Gri Yırtık Harita")


def arch(cx, base, w, h, sc, amp=2.6):
    """Üstü yarım daire, kenarları yırtık kemer."""
    r = w / 2
    pts = [(cx - r, base)]
    for i in range(1, 8):
        pts.append((cx - r + sc.rng.uniform(-amp, amp), base - (h - r) * i / 8))
    for i in range(0, 25):
        a = math.pi + math.pi * i / 24
        rr = r + sc.rng.uniform(-amp, amp)
        pts.append((cx + rr * math.cos(a), base - (h - r) + rr * math.sin(a)))
    for i in range(1, 8):
        pts.append((cx + r + sc.rng.uniform(-amp, amp), base - (h - r) + (h - r) * i / 8))
    pts.append((cx + r, base))
    return pts


def altin():
    sc = Scene("altin3")
    G, GD, NAVY = "#C9A24A", "#9A7A30", "#1E2638"
    sc.add('<rect width="%d" height="%d" fill="%s"/>' % (W, H, NAVY))
    for _ in range(18):
        sc.add('<circle cx="%.1f" cy="%.1f" r="0.8" fill="#F4EAD3" fill-opacity="0.6"/>' % (sc.rng.uniform(0, 150), sc.rng.uniform(0, 300)))
    # Arka panel: ortada yırtık kenarlı daha açık lacivert kağıt
    panel = [(150, -10)] + sc.tear_line((150, -10), (140, 310), 20, 3)[1:-1] + [(140, 310), (400, 310)] + sc.tear_line((400, 310), (395, -10), 20, 3)[1:-1] + [(395, -10)]
    sc.poly(panel, "#2B3650", 0.35, -4, 0)
    # Dallar
    for y0 in (40, 130, 230):
        sc.add('<path d="M-5,%d Q40,%d 90,%d M30,%d L52,%d" stroke="#4A5574" stroke-width="1.2" fill="none"/>' % (y0, y0 - 18, y0 + 6, y0 - 6, y0 - 26))
    # Altın çemberler
    for cx, cy, r in ((40, 80, 54), (66, 150, 50), (36, 232, 56), (110, 200, 40)):
        sc.add('<circle cx="%d" cy="%d" r="%d" fill="none" stroke="#000" stroke-opacity="0.35" stroke-width="5" transform="translate(3,4)"/>' % (cx, cy, r))
        sc.add('<circle cx="%d" cy="%d" r="%d" fill="none" stroke="%s" stroke-width="4.5"/>' % (cx, cy, r, G))
        sc.add('<circle cx="%d" cy="%d" r="%d" fill="none" stroke="#E6C878" stroke-width="1" stroke-dasharray="20 40"/>' % (cx, cy, r - 1))
    for x, y in ((74, 54), (104, 124), (40, 156), (84, 244), (22, 104)):
        sc.circle(x, y, 10, G, 0.35)
        sc.add('<circle cx="%d" cy="%d" r="7" fill="none" stroke="%s" stroke-width="1.2"/>' % (x, y, GD))
        sc.add('<text x="%d" y="%d" font-family="Georgia,serif" font-size="11" font-weight="bold" fill="%s" text-anchor="middle">Z</text>' % (x, y + 4, GD))
    # Kağıt yarasalar
    def bat(x, y, s_):
        P = lambda pts: [(x + px * s_, y + py * s_) for px, py in pts]
        sc.poly(P([(0, 0), (-10, -8), (-22, -6), (-30, -14), (-28, 0), (-20, 2), (-14, 8)]), "#3E4766", 0.3, 3, 4)
        sc.poly(P([(0, 0), (10, -8), (22, -6), (30, -14), (28, 0), (20, 2), (14, 8)]), "#2E3550", 0)
        sc.poly(P([(-4, -6), (-3, -10), (0, -6), (3, -10), (4, -6), (3, 6), (-3, 6)]), "#262C42", 0)
    for x, y, s_ in ((60, 24, 1.3), (118, 70, 1.0), (24, 190, 1.2), (120, 262, 1.1), (100, 168, 0.8)):
        bat(x, y, s_)
    def drop(x, y, k=1.0, col=G):
        sc.add('<path d="M%.1f,%.1f q%.1f,%.1f 0,%.1f q%.1f,%.1f 0,%.1f z" fill="#000" fill-opacity="0.3" transform="translate(1.5,2)"/>' % (x, y, 4 * k, 7 * k, 9 * k, -4 * k, 0, -9 * k))
        sc.add('<path d="M%.1f,%.1f q%.1f,%.1f 0,%.1f q%.1f,%.1f 0,%.1f z" fill="%s"/>' % (x, y, 4 * k, 7 * k, 9 * k, -4 * k, 0, -9 * k, col))
    for x, y in ((50, 100), (92, 40), (130, 110), (60, 280), (140, 232), (14, 140)):
        drop(x, y, 0.9, "#D9902E")
    # Takım elbiseli adam (arkada, sağ)
    sc.poly([(290, 120), (320, 104), (360, 104), (392, 124), (400, 230), (284, 230)], "#2E3B5E", 0.35, 4, 5)
    sc.poly([(340, 104), (360, 104), (392, 124), (400, 230), (340, 230)], "#26314E", 0)
    sc.poly([(326, 104), (354, 104), (340, 150)], "#D9D5CC", 0)
    sc.poly([(336, 108), (344, 108), (346, 140), (340, 150), (334, 140)], "#1A2238", 0)
    sc.poly([(320, 104), (338, 112), (328, 150)], "#3B4A70", 0)
    sc.poly([(360, 104), (342, 112), (352, 150)], "#222B46", 0)
    sc.poly([(324, 56), (346, 50), (358, 62), (356, 90), (342, 102), (328, 96), (320, 76)], "#3B4766", 0.3)
    sc.poly([(346, 50), (358, 62), (356, 90), (342, 102), (340, 70)], "#2E3858", 0)
    # Labirent kule
    tower = [(178, 270), (178, 178), (196, 178), (196, 112), (214, 112), (214, 64), (228, 64), (228, 30), (262, 30), (262, 64), (276, 64), (276, 112), (294, 112), (294, 178), (312, 178), (312, 270)]
    sc.poly(tower, "#000", 0.0); sc.parts.pop()
    sc.add('<polygon points="%s" fill="#000" fill-opacity="0.35" transform="translate(5,6)"/>' % fmt(tower))
    sc.add('<polygon points="%s" fill="#D9CBAE"/>' % fmt(tower))
    for i, (x0, y0, x1, y1) in enumerate(((184, 184, 306, 266), (202, 118, 288, 176), (220, 70, 270, 110), (232, 36, 258, 62))):
        rr = sc.rng
        for k in range(0, 6):
            ins = 4 + k * 6
            if x1 - x0 - 2 * ins < 6 or y1 - y0 - 2 * ins < 6:
                break
            gx = rr.uniform(x0 + ins, x1 - ins - 6)
            col = G if (k + i) % 3 == 0 else "#B8A886"
            sc.add('<path d="M%.1f,%.1f L%.1f,%.1f L%.1f,%.1f L%.1f,%.1f L%.1f,%.1f" stroke="#000" stroke-opacity="0.25" stroke-width="2.4" fill="none" transform="translate(1,1.5)"/>' % (gx, y0 + ins, x0 + ins, y0 + ins, x0 + ins, y1 - ins, x1 - ins, y1 - ins, x1 - ins, y0 + ins))
            sc.add('<path d="M%.1f,%.1f L%.1f,%.1f L%.1f,%.1f L%.1f,%.1f L%.1f,%.1f" stroke="%s" stroke-width="2.4" fill="none"/>' % (gx, y0 + ins, x0 + ins, y0 + ins, x0 + ins, y1 - ins, x1 - ins, y1 - ins, x1 - ins, y0 + ins + 6, col))
    sc.poly([(170, 270), (320, 270), (326, 282), (164, 282)], "#C9BB9C", 0.3)
    # Terazi
    sc.poly([(242, 104), (248, 104), (252, 262), (238, 262)], "#E9DDC4", 0.3)
    sc.poly([(245, 104), (248, 104), (252, 262), (245, 262)], "#CFC2A6", 0)
    sc.poly([(220, 262), (270, 262), (282, 276), (208, 276)], "#E9DDC4", 0.3)
    sc.poly([(240, 90), (245, 72), (250, 90), (245, 118)], G, 0.3)
    beam_l, beam_r = (150, 92), (344, 142)
    sc.poly([(beam_l[0], beam_l[1] - 2), (beam_r[0], beam_r[1] - 2), (beam_r[0], beam_r[1] + 3), (beam_l[0], beam_l[1] + 3)], "#E2D3B4", 0.35)
    sc.add('<path d="M%d,%d L%d,%d" stroke="%s" stroke-width="1.6"/>' % (beam_l[0], beam_l[1] - 2, beam_r[0], beam_r[1] - 2, G))
    sc.circle(245, 117, 5, G, 0.3)
    sc.circle(beam_l[0], beam_l[1], 4, "#E2D3B4", 0.3)
    # Sol kefe: kırık kağıt kayık + düğümlü siyah şerit
    for dx in (-30, 0, 26):
        sc.add('<path d="M%d,%d L%d,%d" stroke="#D9CBAE" stroke-width="0.9"/>' % (beam_l[0], beam_l[1], beam_l[0] + dx, 168))
    sc.poly([(116, 166), (184, 166), (174, 186), (126, 186)], "#EFE6D2", 0.35)
    sc.poly([(150, 166), (184, 166), (174, 186), (156, 186), (162, 176)], "#D9CBAE", 0)
    sc.poly([(132, 166), (146, 150), (152, 166)], "#E9DDC4", 0.2)
    sc.poly([(166, 186), (172, 178), (176, 190)], NAVY, 0)
    for k in range(9):
        cx_, cy_ = 128 + sc.rng.uniform(-10, 12), 150 + sc.rng.uniform(-12, 10)
        sc.add('<path d="M%.1f,%.1f q%.1f,%.1f %.1f,%.1f t%.1f,%.1f" stroke="#141826" stroke-width="3.4" fill="none" stroke-linecap="round"/>' % (cx_ - 14, cy_, sc.rng.uniform(-14, 14), sc.rng.uniform(-14, 14), 18, sc.rng.uniform(-6, 6), 12, sc.rng.uniform(-8, 8)))
    # Sağ kefe: altın kase, sikke, zincir, minik bina, taç
    for dx in (-26, 0, 24):
        sc.add('<path d="M%d,%d L%d,%d" stroke="%s" stroke-width="0.9"/>' % (beam_r[0], beam_r[1], beam_r[0] + dx, 214, G))
    sc.tower(330, 182, 14, 30, "#E9DDC4", "#9A8E74")
    sc.tower(346, 192, 12, 22, "#D9CBAE", "#9A8E74")
    sc.poly([(306, 200), (312, 190), (318, 198), (324, 188), (330, 198), (336, 190), (338, 204), (306, 204)], "#E6C25A", 0.3)
    for x, y in ((314, 208), (326, 206), (352, 208), (364, 210), (340, 210)):
        sc.add('<ellipse cx="%d" cy="%d" rx="7" ry="4" fill="%s" stroke="%s"/>' % (x, y, G, GD))
    sc.poly([(304, 212), (378, 212), (370, 232), (312, 232)], G, 0.35)
    sc.poly([(341, 212), (378, 212), (370, 232), (341, 232)], GD, 0)
    for k in range(6):
        sc.add('<ellipse cx="%d" cy="%d" rx="3" ry="4.5" fill="none" stroke="%s" stroke-width="1.6"/>' % (316 + (k % 2) * 2, 236 + k * 7, "#B8923A"))
    sc.circle(318, 282, 6, G, 0.3)
    # Altın el kirişin ucuna bastırıyor
    hand = [(340, 132), (372, 120), (392, 126), (394, 140), (370, 146)]
    sc.poly([(372, 116), (404, 120), (400, 136), (372, 134)], "#2E3B5E", 0.3)
    sc.poly(hand, G, 0.35)
    for k in range(4):
        x0 = 344 + k * 9
        sc.poly([(x0, 134), (x0 + 6, 134), (x0 + 4, 152), (x0 - 1, 150)], GD if k % 2 else G, 0.25)
    for x, y in ((344, 156), (360, 162), (372, 152)):
        drop(x, y, 1.0, "#D9902E")
    # Uzanan iki figür
    sc.add('<g transform="translate(150,236)">')
    sc.person(0, 0, 0.95, "#E9DDC4", skin="#E9DDC4")
    sc.add('<path d="M-4,10 L-12,-6 M4,10 L10,-8" stroke="#D9CBAE" stroke-width="3.4" stroke-linecap="round"/></g>')
    sc.add('<g transform="translate(176,242)">')
    sc.person(0, 0, 0.9, "#D9CBAE", skin="#D9CBAE")
    sc.add('<path d="M-4,10 L-8,-8 M4,10 L12,-4" stroke="#CFC2A6" stroke-width="3.2" stroke-linecap="round"/></g>')
    # Sağ: kırık cam parçaları, kırmızı ok, kaçan figürler
    for _ in range(26):
        x, y = sc.rng.uniform(404, 490), sc.rng.uniform(-10, 310)
        r = sc.rng.uniform(12, 30)
        base = sc.rng.uniform(0, 6.28)
        pts = [(x + r * math.cos(base + t) * sc.rng.uniform(0.55, 1), y + r * math.sin(base + t) * sc.rng.uniform(0.55, 1.3)) for t in (0, 1.7, 3.3, 4.6)]
        sc.add('<polygon points="%s" fill="#000" fill-opacity="0.25" transform="translate(3,4)"/>' % fmt(pts))
        sc.add('<polygon points="%s" fill="%s" fill-opacity="0.55" stroke="#DDEBF2" stroke-width="0.8" stroke-opacity="0.8"/>' % (fmt(pts), sc.rng.choice(["#5E7E98", "#7FA0B8", "#3F5D78", "#A9C3D2"])))
    sc.poly([(420, 150), (452, 136), (446, 146), (470, 168), (440, 158), (434, 168)], "#B83A34", 0.35)
    for k in range(6):
        x, y = sc.rng.uniform(410, 470), sc.rng.uniform(120, 190)
        sc.poly([(x, y), (x + 5, y - 3), (x + 3, y + 3)], "#B83A34", 0.2)
    for x, y, rot in ((446, 128, 20), (440, 228, -15)):
        sc.add('<g transform="rotate(%d %d %d)">' % (rot, x, y))
        sc.person(x, y, 0.8, "#E9DDC4", skin="#E9DDC4")
        sc.add('<path d="M%d,%d l-10,6 M%d,%d l10,-6 M%d,%d l-8,10 M%d,%d l8,8" stroke="#D9CBAE" stroke-width="2.8" stroke-linecap="round"/></g>' % (x - 4, y + 12, x + 4, y + 12, x - 3, y + 26, x + 3, y + 26))
    return sc.svg("Lacivert ve Altın")


def kalabalik():
    sc = Scene("kalabalik3")
    BG, BUR, RED, CRIM, CH, GR, LG = "#2E1418", "#5A1C22", "#8E2A30", "#B8323A", "#2A2628", "#4A4548", "#A39EA0"
    sc.add('<rect width="%d" height="%d" fill="%s"/>' % (W, H, BG))
    sc.add('<rect x="0" y="0" width="160" height="300" fill="#4A161C"/>')
    # Arkadaki iç içe daireler (katmanlı zemin)
    for r, col in ((170, "#3A161B"), (140, "#46181E"), (112, "#2E1A1E"), (86, "#3A1C22"), (62, "#24181B")):
        sc.add('<circle cx="250" cy="130" r="%d" fill="#000" fill-opacity="0.35" transform="translate(3,5)"/><circle cx="250" cy="130" r="%d" fill="%s"/>' % (r, r, col))
    # Dallar ve domuzlar (sol)
    for y0 in (30, 96, 170, 250):
        sc.add('<path d="M-10,%d Q50,%d 120,%d Q150,%d 175,%d" stroke="#000" stroke-opacity="0.3" stroke-width="5" fill="none" transform="translate(2,3)"/>' % (y0, y0 - 14, y0 + 8, y0 + 14, y0 - 4))
        sc.add('<path d="M-10,%d Q50,%d 120,%d Q150,%d 175,%d" stroke="%s" stroke-width="4" fill="none"/>' % (y0, y0 - 14, y0 + 8, y0 + 14, y0 - 4, GR))
        for k in range(3):
            lx = 20 + k * 45 + sc.rng.uniform(-8, 8)
            sc.poly([(lx, y0 - 6), (lx + 8, y0 - 14), (lx + 10, y0 - 6)], "#3A3436", 0.2)
    def pig(x, y, s_, col, flip=False):
        f = -1 if flip else 1
        P = lambda pts: [(x + f * px * s_, y + py * s_) for px, py in pts]
        sc.poly(P([(-16, -10), (8, -12), (16, -4), (14, 6), (-14, 6), (-20, -2)]), col, 0.35, 3, 4)
        sc.poly(P([(-16, -10), (8, -12), (6, -2), (-18, 0)]), shade(col, 0.12), 0)
        sc.poly(P([(8, -12), (22, -10), (26, -2), (16, 2), (12, -4)]), shade(col, -0.05), 0)
        sc.poly(P([(24, -6), (28, -6), (28, -1), (24, -1)]), shade(col, -0.25), 0)
        sc.poly(P([(12, -12), (14, -18), (17, -11)]), shade(col, -0.2), 0)
        for lx in (-12, -4, 6, 12):
            sc.poly(P([(lx, 4), (lx + 3, 4), (lx + 3, 12), (lx, 12)]), shade(col, -0.25), 0)
        sc.add('<circle cx="%.1f" cy="%.1f" r="1" fill="#1A1012"/>' % (x + f * 18 * s_, y - 7 * s_))
    for x, y, s_, col, fl in ((50, 22, 1.0, "#7E5A5C", False), (120, 86, 1.1, "#9A5A5A", False), (40, 92, 0.9, "#6E5052", False), (36, 160, 1.15, "#9A5A5A", False), (120, 164, 0.85, "#6E5052", True), (70, 240, 1.2, "#8E5254", False), (140, 246, 0.9, "#9A5A5A", True)):
        pig(x, y, s_, col, fl)
    for x, y in ((92, 42), (24, 120), (100, 126), (150, 196), (60, 200)):
        sc.add('<path d="M%d,%d q4,7 0,9 q-4,-2 0,-9z" fill="#000" fill-opacity="0.3" transform="translate(1.5,2)"/><path d="M%d,%d q4,7 0,9 q-4,-2 0,-9z" fill="%s"/>' % (x, y, x, y, CRIM))
    # Bulutlar: solda kırmızı, sağda gri katmanlı
    def cloud_stack(cx, cy, cols, w):
        for i, col in enumerate(cols):
            pts = sc.blob(cx + i * 4, cy + i * 5, w - i * 8, 14 - i * 1.5, n=40, wob=0.22, jag=0.03)
            pts = [(x, min(y, cy + i * 5 + 6)) for x, y in pts]
            sc.poly(pts, col, 0.3, 3, 4)
    cloud_stack(176, 40, ["#6E2228", RED, "#A23038"], 62)
    cloud_stack(138, 108, ["#5A1C22", "#7E262C"], 44)
    cloud_stack(368, 36, ["#2A2628", "#3A3638", "#4E4A4C"], 58)
    cloud_stack(330, 86, ["#2A2628", "#3E3A3C"], 40)
    # Spiral şeritler ve düğüm (sol orta)
    for k, col in enumerate((BUR, RED, CRIM, "#6E2228")):
        sc.add('<path d="M%d,280 C%d,220 %d,140 %d,110 S%d,70 %d,96" stroke="#000" stroke-opacity="0.3" stroke-width="7" fill="none" transform="translate(3,4)"/>' % (150 + k * 6, 100 + k * 8, 112 + k * 6, 150 + k * 4, 176, 168 - k * 3))
        sc.add('<path d="M%d,280 C%d,220 %d,140 %d,110 S%d,70 %d,96" stroke="%s" stroke-width="6" fill="none" stroke-linecap="round"/>' % (150 + k * 6, 100 + k * 8, 112 + k * 6, 150 + k * 4, 176, 168 - k * 3, col))
    for k in range(12):
        cx_, cy_ = 176 + sc.rng.uniform(-12, 12), 150 + sc.rng.uniform(-12, 12)
        sc.add('<path d="M%.1f,%.1f q%.1f,%.1f %.1f,%.1f t%.1f,%.1f" stroke="%s" stroke-width="3" fill="none" stroke-linecap="round"/>' % (cx_ - 14, cy_, sc.rng.uniform(-16, 16), sc.rng.uniform(-16, 16), 20, sc.rng.uniform(-6, 6), 12, sc.rng.uniform(-8, 8), sc.rng.choice((RED, CRIM, BUR))))
    # Labirent kule + meclis binası
    tower = [(226, 152), (226, 110), (232, 110), (232, 80), (238, 80), (238, 58), (252, 58), (252, 80), (258, 80), (258, 110), (264, 110), (264, 152)]
    sc.add('<polygon points="%s" fill="#000" fill-opacity="0.4" transform="translate(4,5)"/><polygon points="%s" fill="#5A5558"/>' % (fmt(tower), fmt(tower)))
    for x0, y0, x1, y1 in ((229, 114, 261, 150), (235, 84, 255, 108), (241, 62, 249, 78)):
        for k in range(3):
            ins = 2 + k * 4
            if x1 - x0 - 2 * ins < 4 or y1 - y0 - 2 * ins < 4:
                break
            col = CRIM if k == 1 else "#2E2A2C"
            sc.add('<path d="M%.1f,%.1f L%.1f,%.1f L%.1f,%.1f L%.1f,%.1f L%.1f,%.1f" stroke="%s" stroke-width="1.8" fill="none"/>' % (x0 + ins + 5, y0 + ins, x0 + ins, y0 + ins, x0 + ins, y1 - ins, x1 - ins, y1 - ins, x1 - ins, y0 + ins + 4, col))
    sc.add('<path d="M245,58 L245,40" stroke="#2A2628" stroke-width="1.4"/>')
    sc.poly([(245, 40), (256, 43), (245, 47)], CRIM, 0.3)
    sc.poly([(206, 158), (284, 158), (284, 192), (206, 192)], "#6E6A6C", 0.4, 4, 5)
    for wx in (209, 218, 263, 272):
        for wy in (164, 176):
            sc.add('<rect x="%d" y="%d" width="6" height="8" fill="%s"/>' % (wx, wy, RED))
    sc.poly([(226, 158), (264, 158), (264, 192), (226, 192)], "#7E7A7C", 0.25)
    for cxl in range(229, 264, 7):
        sc.poly([(cxl, 160), (cxl + 3.5, 160), (cxl + 3.5, 188), (cxl, 188)], "#A39EA0", 0.2, 1, 1)
    sc.poly([(220, 158), (245, 140), (270, 158)], "#8E8A8C", 0.35)
    sc.poly([(232, 154), (245, 146), (258, 154)], CRIM, 0)
    for i in range(3):
        sc.poly([(220 - i * 4, 192 + i * 3), (270 + i * 4, 192 + i * 3), (270 + i * 4, 195 + i * 3), (220 - i * 4, 195 + i * 3)], ("#5A5558", CRIM, "#4A4548")[i], 0.25)
    # Yarılmış kayalık
    rock_l = [(110, 214), (170, 204), (238, 202), (242, 230), (226, 262), (200, 300), (120, 300)]
    rock_r = [(250, 202), (320, 206), (372, 214), (380, 300), (280, 300), (262, 260), (254, 232)]
    rock_c = [(212, 202), (278, 202), (262, 240), (246, 276), (230, 240)]
    sc.poly(rock_c, "#3A3638", 0.4)
    for rk in (rock_l, rock_r):
        sc.poly(rk, "#5A5558", 0.4, 0, 6)
        cx_ = sum(p_[0] for p_ in rk) / len(rk)
        cy_ = sum(p_[1] for p_ in rk) / len(rk)
        for i in range(len(rk)):
            a_, b_ = rk[i], rk[(i + 1) % len(rk)]
            sc.poly([a_, b_, (cx_ + sc.rng.uniform(-10, 10), cy_ + sc.rng.uniform(-10, 10))], shade("#5A5558", sc.rng.uniform(-0.35, 0.25)), 0)
    sc.poly([(212, 202), (278, 202), (272, 208), (218, 208)], "#7E7A7C", 0)
    # Kalabalıklar
    def crowd(xs, y, flag_col, dir_):
        for i, x in enumerate(xs):
            yy = y + (i % 2) * 4
            sh = 0.78 + (i % 3) * 0.06
            sc.person(x, yy - 34 * sh, sh, shade(LG, -0.06 * (i % 3)), skin=shade(LG, 0.08), shadow=0.35)
            ax = x + dir_ * 6 * sh
            sc.add('<path d="M%.1f,%.1f l%.1f,%.1f" stroke="%s" stroke-width="2.4" stroke-linecap="round"/>' % (x + 4 * dir_, yy - 26 * sh, dir_ * 6, -14, shade(LG, -0.1)))
            if i % 3 == 0:
                sc.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke="#2A2628" stroke-width="1.2"/>' % (ax + dir_ * 4, yy - 40 * sh, ax + dir_ * 4, yy - 58 * sh))
                sc.poly([(ax + dir_ * 4, yy - 58 * sh), (ax + dir_ * 24, yy - 56 * sh), (ax + dir_ * 24, yy - 46 * sh), (ax + dir_ * 4, yy - 48 * sh)], flag_col, 0.3)
            if i % 4 == 1:
                sc.poly([(ax, yy - 38 * sh), (ax + dir_ * 8, yy - 42 * sh), (ax + dir_ * 8, yy - 34 * sh)], CRIM, 0.2)
    crowd([124, 136, 148, 160, 172, 184, 196, 208], 214, CRIM, 1)
    crowd([280, 292, 304, 316, 328, 340, 352, 364], 216, "#5A5558", -1)
    # Kırmızı el ve ipler
    hand_pts = [(372, 70), (392, 54), (430, 40), (470, 34), (480, 62), (450, 70), (420, 82)]
    sc.poly(hand_pts, "#2A2628", 0.4, 4, 6)
    fingers = [((380, 66), (340, 82)), ((390, 72), (352, 102)), ((402, 76), (372, 112)), ((414, 80), (394, 116))]
    for (x0, y0), (x1, y1) in fingers:
        sc.poly([(x0, y0 - 5), (x0 + 3, y0 + 5), (x1 + 2, y1 + 2), (x1 - 2, y1 - 2)], RED, 0.35)
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        sc.poly([(mx, my - 4), (mx + 3, my + 3), (x1 + 2, y1 + 2), (x1 - 2, y1 - 2)], CRIM, 0)
        sc.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke="%s" stroke-width="0.9"/>' % (x1, y1, x1 - 30 + sc.rng.uniform(-8, 8), 180, CRIM))
    sc.poly([(420, 46), (452, 40), (448, 54), (424, 58)], RED, 0)
    sc.add('<path d="M430,50 q8,-6 14,0" stroke="%s" stroke-width="1.4" fill="none"/>' % CRIM)
    # Alt: kırmızı kağıt dalgalar
    for i, col in enumerate(("#3A1A1E", BUR, RED, "#2A2628", CRIM)):
        y0 = 248 + i * 10
        pts = [(-20, 320)]
        for k in range(0, 52):
            x = -20 + k * 10
            pts.append((x, y0 + 9 * math.sin(k * 0.55 + i * 1.3) + sc.rng.uniform(-1, 1)))
        pts.append((500, 320))
        sc.add('<polygon points="%s" fill="#000" fill-opacity="0.3" transform="translate(0,-4)"/>' % fmt(pts))
        sc.add('<polygon points="%s" fill="%s" transform="translate(0,-1.5)"/>' % (fmt(pts), shade(col, 0.25)))
        sc.add('<polygon points="%s" fill="%s"/>' % (fmt(pts), col))
        for k in range(3):
            cx_ = 60 + k * 160 + i * 30
            cy_ = y0 + 2
            sc.add('<path d="M%d,%d a8,8 0 1,1 8,8 a4,4 0 1,1 -4,-4" stroke="%s" stroke-width="2.2" fill="none"/>' % (cx_, cy_, shade(col, 0.3)))
    # Sağ: kırmızı kırık cam
    for _ in range(26):
        x, y = sc.rng.uniform(400, 490), sc.rng.uniform(90, 310)
        r = sc.rng.uniform(10, 28)
        base = sc.rng.uniform(0, 6.28)
        pts = [(x + r * math.cos(base + t) * sc.rng.uniform(0.4, 1), y + r * math.sin(base + t) * sc.rng.uniform(0.5, 1.4)) for t in (0, 1.9, 3.6)]
        sc.add('<polygon points="%s" fill="#000" fill-opacity="0.3" transform="translate(3,4)"/>' % fmt(pts))
        sc.add('<polygon points="%s" fill="%s" fill-opacity="0.75" stroke="#E7A0A4" stroke-width="0.7" stroke-opacity="0.6"/>' % (fmt(pts), sc.rng.choice((RED, CRIM, BUR, "#3A2A2E"))))
    return sc.svg("Kalabalık Origami")


def sinav():
    sc = Scene("sinav2")
    sc.add('<rect width="%d" height="%d" fill="#3B6B6A"/>' % (W, H))
    for i in range(0, W, 24):
        sc.add('<path d="M%d,0 L%d,%d" stroke="#2E5A59" stroke-width="1" stroke-opacity="0.6"/>' % (i, i - 60, H))
    # Yelpaze gibi açılmış yırtık defter sayfaları
    for i, rot in enumerate((-24, -15, -7, 2)):
        sc.add('<g transform="rotate(%d 240 260)">' % rot)
        page = sc.torn_rect(240, 150, 170, 210, 1.2, 8)
        top = [(155, 45)] + sc.tear_line((155, 45), (325, 45), 18, 3.5)[1:-1] + [(325, 45)]
        page = top + [(325, 255), (155, 255)]
        sc.poly(page, "#000", 0.0)
        sc.parts.pop()
        sc.add('<polygon points="%s" fill="#000" fill-opacity="0.28" transform="translate(4,7)"/>' % fmt(page))
        sc.add('<polygon points="%s" fill="%s" transform="translate(0,-1.5)"/>' % (fmt(page), CORE))
        sc.add('<polygon points="%s" fill="%s"/>' % (fmt(page), shade("#EFE6D2", -0.08 * (3 - i))))
        for y in range(70, 250, 14):
            sc.add('<path d="M160,%d L320,%d" stroke="#9AB3C8" stroke-width="0.9" stroke-opacity="0.8"/>' % (y, y))
        sc.add('<path d="M178,50 L178,252" stroke="#C97A6A" stroke-width="1"/>')
        sc.add('</g>')
    for i in range(8):
        y = 80 + i * 14
        sc.add('<path d="M192,%d L%d,%d" stroke="#3B4A68" stroke-width="1.4" stroke-opacity="0.8"/>' % (y, 280 - (i % 3) * 22, y))
        sc.add('<circle cx="300" cy="%d" r="3.2" fill="%s" stroke="#2E3B55" stroke-width="1"/>' % (y, "#2E3B55" if i % 3 == 1 else "none"))
    sc.add('<path d="M190,206 l6,6 l12,-14" stroke="#8E3B3B" stroke-width="2.4" fill="none"/>')
    sc.add('<text x="250" y="232" font-family="sans-serif" font-size="13" fill="#8E3B3B" font-weight="bold">?</text>')
    # Saat (katmanlı)
    for r, col in ((34, "#D2A03A"), (28, "#FBF7EC")):
        sc.circle(380, 84, r, col, 0.3)
    sc.add('<path d="M380,84 L380,64 M380,84 L394,92" stroke="#2B2622" stroke-width="2.4" stroke-linecap="round"/>')
    for k in range(12):
        a = k * math.pi / 6
        sc.add('<circle cx="%.1f" cy="%.1f" r="1.4" fill="#2B2622"/>' % (380 + 23 * math.cos(a), 84 + 23 * math.sin(a)))
    # Kalem (katlanmış prizma)
    sc.poly([(110, 250), (330, 196), (334, 206), (114, 260)], "#D2A03A", 0.3, 3, 6)
    sc.poly([(110, 250), (330, 196), (331, 200), (111, 254)], "#E8C060", 0)
    sc.poly([(330, 196), (352, 196), (334, 206)], "#EAD9B5", 0)
    sc.poly([(346, 197), (352, 196), (348, 199)], "#2B2622", 0)
    sc.poly([(96, 254), (110, 250), (114, 260), (100, 263)], "#C97A6A", 0)
    return sc.svg("Sınav Günü")


def goc():
    sc = Scene("goc2")
    sc.add('<rect width="%d" height="%d" fill="#F4E3B8"/>' % (W, H))
    for r, col in ((110, "#F7EBC8"), (70, "#FBF3DB"), (36, "#FFFFFF")):
        sc.circle(250, 150, r, col, 0)
    sc.torn_strip(200, "#9FB6C9", 4)
    sc.torn_strip(214, "#7E9CB4", 3)
    sc.torn_strip(232, "#5D7E98", 3)
    # Ortadan dikey yırtılıp kenarları kıvrılmış kağıt perde
    cols = ["#6F8EA8", "#4E6E8A", "#3A5570", "#2E3B55", "#222C42"]
    for i, col in enumerate(cols):
        gap = 96 + i * 52
        lx = 250 - gap / 2
        rx = 250 + gap / 2
        left_edge = [(lx + 10 * math.sin(y / 30 + i) + sc.rng.uniform(-5, 5), y) for y in range(-10, 320, 10)]
        right_edge = [(rx + 10 * math.sin(y / 34 + i * 2) + sc.rng.uniform(-5, 5), y) for y in range(320, -20, -10)]
        L = [(-20, -20)] + left_edge + [(-20, 320)]
        R = [(500, -20), (500, 320)] + right_edge
        for poly in (L, R):
            sc.add('<polygon points="%s" fill="#000" fill-opacity="0.3" transform="translate(%d,4)"/>' % (fmt(poly), 6 if poly is L else -6))
            sc.add('<polygon points="%s" fill="%s" transform="translate(%d,0)"/>' % (fmt(poly), CORE, 2 if poly is L else -2))
            sc.add('<polygon points="%s" fill="%s"/>' % (fmt(poly), col))
        # kıvrılmış uç (açık renkli arka yüz)
        y0 = 20 + i * 44
        ex = left_edge[int((y0 + 10) / 10)][0]
        sc.poly([(ex, y0), (ex + 16, y0 + 14), (ex, y0 + 30)], "#E9DDBF", 0.25, 3, 4)
        ex2 = right_edge[::-1][int((y0 + 80) / 10)][0]
        sc.poly([(ex2, y0 + 70), (ex2 - 16, y0 + 86), (ex2, y0 + 104)], "#E9DDBF", 0.25, -3, 4)
    sc.add('<path d="M250,150 Q300,170 360,120 T470,40" stroke="#F4EAD3" stroke-width="2" stroke-dasharray="6 6" fill="none" stroke-opacity="0.8"/>')
    sc.plane(236, 150, 0.7, "#FFFFFF")
    sc.plane(330, 60, 2.6, "#F4EAD3")
    sc.person(250, 228, 0.7, "#3E8FD1")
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
