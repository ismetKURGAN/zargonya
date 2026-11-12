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
    sc = Scene("kriz2")
    sc.add('<rect width="%d" height="%d" fill="#1E1A19"/>' % (W, H))
    sc.add('<ellipse cx="250" cy="170" rx="230" ry="40" fill="#4A1E1E" fill-opacity="0.9"/>')
    sc.add('<ellipse cx="250" cy="170" rx="140" ry="18" fill="#6E2A26"/>')
    for i in range(14):
        x = sc.rng.uniform(40, 440)
        y = 150 + sc.rng.uniform(0, 40)
        k = sc.rng.uniform(0.4, 1.4)
        sc.poly([(x, y), (x + 8 * k, y - 3 * k), (x + 6 * k, y + 5 * k)], shade("#B8B3AA", -0.3 + 0.2 * k), 0.25)
    # Alt parça
    bot = [(-20, 320), (-20, 196)] + [(x, 190 + 10 * math.sin(x / 37) + sc.rng.uniform(-5, 5)) for x in range(0, 500, 14)] + [(500, 320)]
    for k in range(4, -1, -1):
        sh = [(x, y - k * 2.5) for x, y in bot]
        sc.add('<polygon points="%s" fill="%s"/>' % (fmt(sh), shade("#CFCAC0", -0.12 * k - 0.05)))
    sc.add('<polygon points="%s" fill="%s" transform="translate(0,-1.2)"/>' % (fmt(bot), CORE))
    sc.add('<polygon points="%s" fill="#CFCAC0"/>' % fmt(bot))
    for pts in ([(30, 240), (90, 228), (150, 252), (220, 236)], [(260, 260), (330, 238), (420, 252)]):
        sc.add('<path d="M%s" stroke="#9C978E" stroke-width="1.4" fill="none" stroke-dasharray="5 4"/>' % " L".join("%d,%d" % p for p in pts))
    sc.house(340, 214, 26, 22, "#8C8984", "#55524D")
    sc.house(380, 222, 20, 18, "#9C978E", "#6B6862")
    sc.add('<g transform="rotate(14 120 220)">')
    sc.tower(112, 176, 18, 48, "#6B6862", "#9C978E")
    sc.add('</g>')
    # Üst parça: kenarından aşağı doğru kat kat kağıt duvar
    top = [(-20, -20), (500, -20), (500, 128)] + [(x, 132 + 14 * math.sin(x / 45 + 1) + sc.rng.uniform(-6, 6)) for x in range(486, -14, -12)] + [(-20, 140)]
    for k in range(7, 0, -1):
        sh = [(x, y + k * 4.5) for x, y in top]
        col = shade("#B8B3AA", -0.1 * k)
        sc.add('<polygon points="%s" fill="#000" fill-opacity="0.25" transform="translate(0,3)"/>' % fmt(sh))
        sc.add('<polygon points="%s" fill="%s" transform="translate(0,1)"/>' % (fmt(sh), CORE))
        sc.add('<polygon points="%s" fill="%s"/>' % (fmt(sh), col))
    sc.add('<polygon points="%s" fill="%s" transform="translate(0,1.4)"/>' % (fmt(top), CORE))
    sc.add('<polygon points="%s" fill="#D9D5CC"/>' % fmt(top))
    for pts in ([(20, 40), (80, 30), (140, 60), (220, 44)], [(260, 30), (320, 70), (400, 52), (470, 70)], [(40, 100), (120, 86), (190, 108)]):
        sc.add('<path d="M%s" stroke="#A9A49B" stroke-width="1.4" fill="none"/>' % " L".join("%d,%d" % p for p in pts))
    sc.add('<path d="M330,20 L330,110" stroke="#A9A49B" stroke-width="1.2" stroke-dasharray="3 4"/>')
    sc.house(60, 60, 24, 20, "#B8B3AA", "#77736E")
    sc.house(410, 84, 22, 18, "#B8B3AA", "#77736E")
    sc.tower(180, 54, 16, 40, "#8C8984", "#CFCAC0")
    sc.person(246, 104, 0.95, "#3E8FD1", shadow=0.35)
    sc.poly([(268, 128), (276, 124), (274, 134)], "#3E8FD1", 0.3)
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
