"""Zargonya mülk çizimleri: ev ve araba kademeleri, katlanmış kağıttan üç boyutlu nesneler.

Nesneler eğik izdüşümle çizilir: her kat yüzü ışığa göre açık ya da koyu tonla boyanır,
kat çizgileri ince bir izle belirtilir. Nesne, kenarları yırtık bir kağıt zeminin üstünde
durur; zeminin altından kağıdın beyaz özü ve gölgesi görünür. Filtre kullanılmaz.
"""
import math
import os
import random

from gen_characters import shade

W, H = 260, 190
CORE = "#F7F1E3"
OUT = os.path.join(os.path.dirname(__file__), "props")
AX, AY = 0.55, 0.32  # derinlik ekseni (z) ekranda sağa-yukarı kayar
LIGHT = (-0.45, 0.78, -0.43)


def fmt(pts):
    return " ".join("%.1f,%.1f" % p for p in pts)


class Prop:
    def __init__(self, seed, ox, oy, k=1.0):
        self.rng = random.Random(seed)
        self.parts = []
        self.ox, self.oy, self.k = ox, oy, k

    def add(self, s):
        self.parts.append(s)

    def p(self, x, y, z=0.0):
        k = self.k
        return (self.ox + (x + z * AX) * k, self.oy - (y + z * AY) * k)

    def poly(self, pts, color, shadow=0.0, dx=2, dy=3, edge=True, op=1.0):
        if shadow:
            self.add('<polygon points="%s" fill="#000" fill-opacity="%s" transform="translate(%s,%s)"/>' % (fmt(pts), shadow, dx, dy))
        stroke = ' stroke="%s" stroke-width="0.6" stroke-linejoin="round"' % shade(color, 0.28) if edge else ""
        opa = ' fill-opacity="%s"' % op if op < 1 else ""
        self.add('<polygon points="%s" fill="%s"%s%s/>' % (fmt(pts), color, opa, stroke))

    def line(self, pts, color, w=0.7, op=0.5):
        self.add('<path d="M%s" stroke="%s" stroke-width="%s" stroke-opacity="%s" fill="none" stroke-linecap="round"/>'
                 % (" L".join("%.1f,%.1f" % q for q in pts), color, w, op))

    @staticmethod
    def tone(n):
        d = n[0] * LIGHT[0] + n[1] * LIGHT[1] + n[2] * LIGHT[2]
        return max(-0.42, min(0.2, (d - 0.25) * 0.55))

    def front(self, pts2d, z, color, tone=None, edge=True):
        """z düzleminde düz parça (pencere, kapı...)."""
        self.poly([self.p(x, y, z) for x, y in pts2d], color if tone is None else shade(color, tone), edge=edge)

    def side(self, x, pts_yz, color, edge=True):
        self.poly([self.p(x, y, z) for y, z in pts_yz], color, edge=edge)

    def ground(self, pts_xz, color, edge=False, op=1.0):
        self.poly([self.p(x, 0, z) for x, z in pts_xz], color, edge=edge, op=op)

    def extrude(self, prof, z0, z1, color, edge_colors=None, crease=True, cast=True):
        """prof: (x, y) çokgeni; z0→z1 boyunca katlanmış kağıt prizma."""
        area = sum(prof[i][0] * prof[(i + 1) % len(prof)][1] - prof[(i + 1) % len(prof)][0] * prof[i][1] for i in range(len(prof)))
        sgn = 1 if area > 0 else -1
        if cast:
            foot = [self.p(x + 6, 0, z) for x, y in prof for z in (z0, z1) if y <= 0.5]
            if len(foot) >= 2:
                xs = [q[0] for q in foot]
                ys = [q[1] for q in foot]
                self.poly([(min(xs) - 2, max(ys) + 3), (max(xs) + 10, max(ys) + 3), (max(xs) + 2, min(ys) - 2), (min(xs) + 6, min(ys) - 2)],
                          "#000", edge=False, op=0.16)
        faces = []
        for i in range(len(prof)):
            a, b = prof[i], prof[(i + 1) % len(prof)]
            ex, ey = b[0] - a[0], b[1] - a[1]
            ln = math.hypot(ex, ey) or 1
            n = (sgn * ey / ln, -sgn * ex / ln, 0.0)
            if n[0] * AX + n[1] * AY <= 0.001:
                continue
            col = (edge_colors or {}).get(i, color)
            faces.append((n, [self.p(a[0], a[1], z0), self.p(b[0], b[1], z0), self.p(b[0], b[1], z1), self.p(a[0], a[1], z1)], col, i))
        faces.sort(key=lambda f: -min(q[1] for q in f[1]))
        for n, pts, col, i in faces:
            self.poly(pts, shade(col, self.tone(n)))
        fpts = [self.p(x, y, z0) for x, y in prof]
        self.poly(fpts, shade(color, self.tone((0, 0, -1))))
        if crease:
            xs = [q[0] for q in prof]
            ys = [q[1] for q in prof]
            a = self.p(min(xs), max(ys), z0)
            b = self.p(max(xs), min(ys), z0)
            self.line([a, ((a[0] + b[0]) / 2 + 2, (a[1] + b[1]) / 2)], "#FFFFFF", 0.6, 0.18)

    def box(self, x0, x1, y0, y1, z0, z1, color, **kw):
        self.extrude([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], z0, z1, color, **kw)

    def torn(self, pts, amp=2.4, step=14):
        out = []
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            out.append(a)
            ln = math.hypot(b[0] - a[0], b[1] - a[1])
            n = max(2, int(ln / step))
            nx, ny = -(b[1] - a[1]) / (ln or 1), (b[0] - a[0]) / (ln or 1)
            for j in range(1, n):
                t = j / n + self.rng.uniform(-0.03, 0.03)
                o = self.rng.uniform(-amp, amp)
                out.append((a[0] + (b[0] - a[0]) * t + nx * o, a[1] + (b[1] - a[1]) * t + ny * o))
        return out

    def base(self, x0, x1, z0, z1, color, thick=6):
        """Nesnenin durduğu yırtık kağıt zemin (kalınlığı ve beyaz özüyle)."""
        top = self.torn([self.p(x0, 0, z0), self.p(x1, 0, z0), self.p(x1, 0, z1), self.p(x0, 0, z1)], 2.6, 12)
        self.poly(top, "#000", edge=False, op=0.22, ) if False else None
        self.add('<polygon points="%s" fill="#000" fill-opacity="0.22" transform="translate(4,%d)"/>' % (fmt(top), thick + 4))
        self.add('<polygon points="%s" fill="%s" transform="translate(0,%d)"/>' % (fmt(top), shade(color, -0.3), thick))
        self.add('<polygon points="%s" fill="%s" transform="translate(1,2)"/>' % (fmt(top), CORE))
        self.poly(top, color, edge=False)
        for _ in range(18):
            x = self.rng.uniform(x0, x1)
            z = self.rng.uniform(z0, z1)
            q = self.p(x, 0, z)
            t = self.rng.uniform(0, 3.14)
            self.line([q, (q[0] + 5 * math.cos(t), q[1] + 2 * math.sin(t))], shade(color, 0.3), 0.6, 0.45)

    # --- ortak parçalar ---
    def window(self, x, y, w, h, z, glass="#3E5C76", frame="#F7F1E3", lit=False):
        self.front([(x - 1.2, y - 1.2), (x + w + 1.2, y - 1.2), (x + w + 1.2, y + h + 1.2), (x - 1.2, y + h + 1.2)], z, frame, edge=False)
        g = "#F2C76B" if lit else glass
        self.front([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], z, g)
        self.front([(x, y + h), (x + w * 0.55, y + h), (x, y + h * 0.35)], z, shade(g, 0.22), edge=False)

    def side_window(self, x, y, h, z, d, glass="#2E4458"):
        self.side(x, [(y, z), (y, z + d), (y + h, z + d), (y + h, z)], glass)

    def tree(self, x, z, h, color="#5E7C5A"):
        self.box(x - 1.5, x + 1.5, 0, h * 0.3, z - 1.5, z + 1.5, "#6B4B34", cast=False, crease=False)
        for i, (w, y0, y1) in enumerate([(14, 0.25, 0.7), (11, 0.5, 0.92), (7, 0.72, 1.12)]):
            w = w * h / 40
            l, r, t, b = self.p(x - w, h * y0, z), self.p(x + w, h * y0, z), self.p(x, h * y1, z), self.p(x + w * 0.4, h * y0, z + w)
            self.poly([l, t, (t[0] + 0.5, b[1]), ], shade(color, 0.1))
            self.poly([(t[0], t[1]), r, (t[0] + 0.5, b[1])], shade(color, -0.2))
            self.poly([l, (t[0] + 0.5, b[1]), r], shade(color, -0.32), edge=False)

    def cypress(self, x, z, h, color="#4F6B4A"):
        b = self.p(x, 0, z)
        t = self.p(x, h, z)
        w = h * 0.13 * self.k
        self.poly([(b[0] - w, b[1] - h * 0.15 * self.k), t, (b[0], b[1])], shade(color, 0.08))
        self.poly([t, (b[0] + w, b[1] - h * 0.15 * self.k), (b[0], b[1])], shade(color, -0.24))

    def wheel(self, x, y, r, z, tire="#2A2622", hub="#B9B4AA"):
        pts = [self.p(x + r * math.cos(math.pi / 8 + i * math.pi / 4), y + r * math.sin(math.pi / 8 + i * math.pi / 4), z) for i in range(8)]
        self.poly(pts, tire)
        c = self.p(x, y, z)
        self.poly([c, pts[1], pts[2], pts[3]], shade(tire, 0.18), edge=False)
        hp = [self.p(x + r * 0.5 * math.cos(i * math.pi / 3), y + r * 0.5 * math.sin(i * math.pi / 3), z) for i in range(6)]
        self.poly(hp, hub)
        self.poly([c, hp[0], hp[1], hp[2]], shade(hub, -0.2), edge=False)

    def svg(self, title):
        return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">\n<title>%s</title>\n%s\n</svg>\n'
                % (W, H, W, H, title, "\n".join(self.parts)))


# --- Evler ---------------------------------------------------------------------

def gecekondu():
    s = Prop("ev1", 62, 150, 1.45)
    s.base(-22, 98, -20, 52, "#CDB892")
    # çamaşır ipi direği (arkada)
    s.box(88, 90, 0, 40, 34, 36, "#7A6A58", cast=False, crease=False)
    s.extrude([(0, 0), (70, 0), (70, 33), (0, 36)], 0, 40, "#C98E6A")
    # sıvalı yama ve tuğla izleri
    s.front([(4, 4), (30, 4), (31, 20), (5, 22)], 0, "#DCCCAA")
    for yy in range(6, 33, 6):
        s.line([s.p(32, yy, 0), s.p(68, yy - 0.3, 0)], "#7A4A32", 0.5, 0.45)
    s.side(70, [(2, 8), (2, 28), (24, 28), (24, 8)], "#B07A5C")
    s.window(10, 13, 15, 12, 0, glass="#BFD3D6")
    s.line([s.p(17.5, 13, 0), s.p(17.5, 25, 0)], "#5B4636", 0.8, 0.8)
    s.front([(44, 0), (58, 0), (58, 24), (44, 24)], 0, "#5B6E7A")
    s.front([(44, 24), (58, 24), (58, 20), (44, 20)], 0, "#465864", edge=False)
    # eğik teneke çatı
    s.extrude([(-5, 37.5), (76, 31), (76, 34), (-5, 40.5)], -4, 45, "#8C9AA3", crease=False, cast=False)
    for i in range(1, 9):
        x = -5 + i * 9
        y = 40.5 - (i * 9) * (6.5 / 81)
        s.line([s.p(x, y, -4), s.p(x, y, 45)], "#5E6B73", 0.6, 0.55)
    s.extrude([(20, 39.5), (38, 38), (38, 39), (20, 40.5)], 8, 26, "#A9774B", crease=False, cast=False)  # yama tahta
    for x, z in [(6, 6), (52, 30), (30, 36)]:
        s.box(x, x + 5, 39 - x * 0.08, 43 - x * 0.08, z, z + 4, "#9A948A", cast=False, crease=False)
    # soba borusu
    s.box(60, 63.5, 33, 54, 26, 29.5, "#4A4A48", cast=False, crease=False)
    s.box(58.5, 65, 54, 56, 24.5, 31, "#3A3A38", cast=False, crease=False)
    # çamaşır ipi
    a, b = s.p(70, 30, 36), s.p(89, 39, 35)
    s.add('<path d="M%.1f,%.1f Q%.1f,%.1f %.1f,%.1f" stroke="#4A3F35" stroke-width="0.8" fill="none"/>' % (a[0], a[1], (a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 6, b[0], b[1]))
    for t, col in [(0.25, "#C9573B"), (0.5, "#3E6E9E"), (0.72, "#E6C24A")]:
        x = a[0] + (b[0] - a[0]) * t
        y = a[1] + (b[1] - a[1]) * t + 6 * 4 * t * (1 - t) * 0.5 + 1
        s.poly([(x - 3, y), (x + 3, y - 0.6), (x + 3.4, y + 8), (x - 2.6, y + 8.4)], col, 0.15, 1, 2)
    s.box(-14, -4, 0, 7, -12, -2, "#6E7F86", crease=False)  # bidon
    return s.svg("Gecekondu")


def daire():
    s = Prop("ev2", 66, 168, 1.1)
    s.base(-40, 120, -28, 60, "#BDB5A5")
    # arkadaki komşu blok
    s.box(-34, 4, 0, 92, 46, 76, "#CFC6B4", cast=False)
    for f in range(6):
        for c in range(2):
            s.window(-30 + c * 16, 8 + f * 14, 8, 8, 46, glass="#8796A3")
    s.box(0, 66, 0, 128, 0, 40, "#E8DCC4")
    floors = 5
    for f in range(floors):
        y = 12 + f * 23
        for c in range(3):
            lit = (f, c) in [(2, 0), (4, 2), (1, 2)]
            s.window(6 + c * 21, y, 12, 13, 0, lit=lit)
        if f > 0:
            s.box(25, 47, y - 4, y - 2, -8, 0, "#D3C6AA", cast=False, crease=False)
            s.front([(25, y - 2), (47, y - 2), (47, y + 4), (25, y + 4)], -8, "#9C8F78")
            for x in range(27, 47, 4):
                s.line([s.p(x, y - 2, -8), s.p(x, y + 4, -8)], "#F7F1E3", 0.6, 0.6)
        for d in range(2):
            s.side_window(66, y, 13, 7 + d * 17, 10)
    s.front([(26, 0), (40, 0), (40, 9), (26, 9)], 0, "#5B4636")
    s.box(23, 43, 9, 11, -6, 0, "#B8674A", cast=False, crease=False)
    # çatı: su deposu ve anten
    for i in range(6):
        pass
    tank = [(46, 128), (60, 128), (60, 138), (46, 138)]
    s.extrude(tank, 14, 26, "#9AA6AC", crease=False, cast=False)
    s.box(8, 10, 128, 150, 20, 22, "#4A4A48", cast=False, crease=False)
    s.line([s.p(2, 146, 21), s.p(16, 146, 21)], "#4A4A48", 1.0, 0.9)
    s.line([s.p(4, 141, 21), s.p(14, 141, 21)], "#4A4A48", 1.0, 0.9)
    d = s.p(24, 134, 6)
    s.add('<ellipse cx="%.1f" cy="%.1f" rx="6" ry="4.5" fill="#E9E4D8" stroke="#9A948A" stroke-width="0.6" transform="rotate(-25 %.1f %.1f)"/>' % (d[0], d[1], d[0], d[1]))
    return s.svg("Daire")


def bahceli():
    s = Prop("ev3", 72, 160, 1.15)
    s.base(-46, 112, -34, 66, "#9DB27C")
    # patika
    s.ground([(34, 0), (46, 0), (52, -34), (30, -34)], "#D9C7A0", op=0.95)
    s.tree(96, 40, 46)
    s.extrude([(0, 0), (64, 0), (64, 50), (32, 76), (0, 50)], 0, 46, "#F4EAD3")
    s.window(7, 30, 13, 13, 0)
    s.window(44, 30, 13, 13, 0, lit=True)
    s.window(7, 8, 13, 13, 0)
    s.front([(26, 0), (38, 0), (38, 20), (26, 20)], 0, "#8C3B2E")
    s.front([(35, 9), (36.5, 9), (36.5, 10.5), (35, 10.5)], 0, "#E6C24A", edge=False)
    s.window(27, 56, 10, 8, 0)
    for d in range(2):
        s.side_window(64, 28, 12, 9 + d * 18, 10)
        s.side_window(64, 7, 12, 9 + d * 18, 10)
    s.box(46, 54, 58, 86, 24, 32, "#A65A43", cast=False, crease=False)  # baca
    s.extrude([(-6, 47), (32, 81), (70, 47), (66, 44.5), (32, 75), (-2, 44.5)], -5, 51, "#B8674A", crease=False, cast=False)
    s.box(44, 56, 0, 3, -14, -2, "#C9B48A", cast=False, crease=False)  # basamak
    s.tree(-30, 26, 52, "#6E8C5E")
    # çit
    for x in range(-40, 106, 7):
        if 28 < x < 50:
            continue
        s.extrude([(x, 0), (x + 4, 0), (x + 4, 11), (x + 2, 13.5), (x, 11)], -30, -28, "#F7F1E3", crease=False, cast=False)
    for xa, xb in [(-40, 28), (50, 110)]:
        s.box(xa, xb, 6, 7.5, -30.5, -29.5, "#E9E0CC", cast=False, crease=False)
    s.box(56, 59, 0, 14, -26, -23, "#3E6E9E", cast=False, crease=False)  # posta kutusu ayağı
    s.box(53, 62, 14, 20, -27, -22, "#3E6E9E", cast=False, crease=False)
    return s.svg("Bahçeli müstakil ev")


def villa():
    s = Prop("ev4", 34, 150, 1.0)
    s.base(-24, 196, -46, 70, "#8FAE76")
    s.cypress(-12, 54, 70)
    s.cypress(4, 62, 82)
    s.ground([(-6, -6), (178, -6), (178, 0), (-6, 0)], "#E2D8C2")
    s.box(0, 160, 0, 30, 0, 56, "#F3EEE4")
    for i in range(4):
        s.front([(8 + i * 26, 4), (30 + i * 26, 4), (30 + i * 26, 26), (8 + i * 26, 26)], 0, "#7FA6BF")
        s.front([(8 + i * 26, 26), (20 + i * 26, 26), (8 + i * 26, 12)], 0, "#B7D1DE", edge=False)
        s.line([s.p(19 + i * 26, 4, 0), s.p(19 + i * 26, 26, 0)], "#E9E4D8", 0.7, 0.8)
    s.front([(118, 0), (134, 0), (134, 24), (118, 24)], 0, "#3A2E28")
    s.front([(131, 10), (132.5, 10), (132.5, 14), (131, 14)], 0, "#C9A04A", edge=False)
    s.box(-6, 168, 30, 34, -6, 60, "#3A3A3A", cast=False, crease=False)
    s.box(40, 132, 34, 62, 6, 50, "#EDE6D8", cast=False)
    for i in range(3):
        s.front([(48 + i * 28, 38), (70 + i * 28, 38), (70 + i * 28, 58), (48 + i * 28, 58)], 6, "#7FA6BF")
        s.front([(48 + i * 28, 58), (58 + i * 28, 58), (48 + i * 28, 46)], 6, "#B7D1DE", edge=False)
    s.side_window(132, 38, 20, 14, 26, glass="#6F94AD")
    s.box(34, 140, 62, 65, 0, 56, "#3A3A3A", cast=False, crease=False)
    s.side_window(160, 4, 22, 10, 36, glass="#6F94AD")
    # havuz
    pool = [(20, -12), (104, -12), (104, -40), (20, -40)]
    s.ground([(16, -9), (108, -9), (108, -43), (16, -43)], "#F3EEE4")
    s.ground([(16, -9), (108, -9), (108, -43), (16, -43)], "#000", op=0.08)
    s.ground(pool, "#5FA8C8")
    s.ground([(20, -12), (104, -12), (100, -16), (24, -16)], "#3F86A8")
    for zz in (-22, -30):
        s.line([s.p(32, 0, zz), s.p(60, 0, zz + 2), s.p(88, 0, zz)], "#DDF0F6", 0.9, 0.7)
    # altın lambalar ve kapı
    for x in (112, 140):
        s.box(x, x + 2, 0, 12, -10, -8, "#3A3A3A", cast=False, crease=False)
        s.box(x - 1, x + 3, 12, 15, -11, -7, "#C9A04A", cast=False, crease=False)
    s.cypress(186, 20, 64)
    s.cypress(176, -30, 54)
    return s.svg("Villa")


# --- Arabalar ------------------------------------------------------------------

def car(seed, prof, z1, body, glass_edges, wheels, extra=None, k=1.5, ox=46, oy=140):
    s = Prop(seed, ox, oy, k)
    xs = [q[0] for q in prof]
    s.base(min(xs) - 22, max(xs) + 18, -14, z1 + 16, "#B7AE9C")
    for x in range(int(min(xs)) - 14, int(max(xs)) + 14, 18):
        s.ground([(x, -6), (x + 9, -6), (x + 9, -8), (x, -8)], "#F2EBDC", op=0.9)
    r = wheels[1]
    for x in wheels[0]:
        s.wheel(x, r, r, z1 - 1, tire="#1E1B18")
    s.extrude(prof, 0, z1, body, edge_colors={i: "#4E6A80" for i in glass_edges})
    if extra:
        extra(s)
    for x in wheels[0]:
        yb = prof[0][1]
        s.front([(x - r - 2, yb), (x - r - 1.5, r + 2), (x - r * 0.6, r + 4.5), (x + r * 0.6, r + 4.5), (x + r + 1.5, r + 2), (x + r + 2, yb)], -0.01, shade(body, -0.5))
        s.wheel(x, r, r, -0.5)
    return s.svg


def eski():
    prof = [(0, 6), (92, 6), (93, 22), (72, 24), (60, 37), (24, 37), (12, 24), (-1, 22)]

    def extra(s):
        s.front([(14, 24), (25, 35), (41, 35), (41, 24)], 0, "#5C7486")
        s.front([(44, 24), (44, 35), (58, 35), (69, 24)], 0, "#5C7486")
        s.front([(14, 24), (22, 32), (20, 24)], 0, "#8FA6B6", edge=False)
        s.front([(41, 7), (66, 7), (66, 23), (41, 23)], 0, "#A9B4B8")  # değiştirilmiş kapı
        s.line([s.p(42, 18, 0), s.p(46, 18, 0)], "#3A3A3A", 1.2, 0.8)
        s.line([s.p(30, 18, 0), s.p(34, 18, 0)], "#3A3A3A", 1.2, 0.8)
        for x, y in [(8, 10), (78, 16), (86, 9)]:
            s.front([(x, y), (x + 4, y + 1), (x + 3, y + 4), (x - 1, y + 3)], 0, "#8A5A3A", edge=False)
        s.box(-3, 0, 6, 10, 0, 32, "#C9C3B6", cast=False, crease=False)
        s.box(92, 96, 6, 10, 0, 32, "#C9C3B6", cast=False, crease=False)
        s.side(93, [(13, 4), (13, 10), (18, 10), (18, 4)], "#F2E3A6")
        s.side(93, [(13, 22), (13, 28), (18, 28), (18, 22)], "#F2E3A6")
    return car("ar1", prof, 34, "#C9A44A", [3, 5], ([20, 74], 8.5), extra)("Eski araba")


def orta():
    prof = [(0, 7), (88, 7), (89, 24), (82, 27), (64, 42), (30, 42), (14, 28), (-1, 25)]

    def extra(s):
        s.front([(17, 28), (31, 40), (46, 40), (46, 28)], 0, "#3E5568")
        s.front([(49, 28), (49, 40), (62, 40), (77, 28)], 0, "#3E5568")
        s.front([(17, 28), (26, 36), (25, 28)], 0, "#7E98AC", edge=False)
        s.line([s.p(47.5, 8, 0), s.p(47.5, 39, 0)], shade("#3E6E9E", -0.4), 0.8, 0.8)
        s.line([s.p(4, 19, 0), s.p(86, 21, 0)], "#FFFFFF", 0.7, 0.35)
        s.line([s.p(36, 24, 0), s.p(41, 24, 0)], "#DCE3E8", 1.2, 0.9)
        s.line([s.p(62, 24, 0), s.p(67, 24, 0)], "#DCE3E8", 1.2, 0.9)
        s.side(89, [(14, 5), (14, 12), (20, 12), (20, 5)], "#F7F1E3")
        s.side(89, [(14, 24), (14, 31), (20, 31), (20, 24)], "#F7F1E3")
        s.front([(-1, 16), (3, 16), (3, 21), (-1, 21)], 0, "#C9573B", edge=False)
    return car("ar2", prof, 36, "#3E6E9E", [3, 5], ([19, 70], 9), extra)("Orta sınıf araba")


def luks():
    prof = [(0, 7), (124, 7), (126, 13), (124, 23), (104, 26), (86, 39), (46, 39), (28, 26), (-1, 23)]

    def extra(s):
        s.front([(31, 26), (48, 37), (64, 37), (64, 26)], 0, "#1A2530")
        s.front([(67, 26), (67, 37), (84, 37), (100, 26)], 0, "#1A2530")
        s.front([(31, 26), (42, 33), (42, 26)], 0, "#5B6E7E", edge=False)
        s.line([s.p(2, 18, 0), s.p(124, 19, 0)], "#C9A04A", 1.1, 0.95)
        s.line([s.p(30, 26, 0), s.p(102, 26, 0)], "#D9D4CA", 0.8, 0.9)
        s.line([s.p(50, 21, 0), s.p(56, 21, 0)], "#D9D4CA", 1.2, 0.9)
        s.line([s.p(76, 21, 0), s.p(82, 21, 0)], "#D9D4CA", 1.2, 0.9)
        s.line([s.p(65.5, 8, 0), s.p(65.5, 37, 0)], "#0E1114", 0.8, 0.9)
        # ön ızgara ve farlar (sağ uç yüzü)
        s.side(125.5, [(9, 10), (9, 30), (20, 30), (20, 10)], "#C9C3B6")
        for zz in range(12, 30, 3):
            s.line([s.p(125.5, 9.5, zz), s.p(125.5, 19.5, zz)], "#6B665E", 0.6, 0.8)
        s.side(125, [(16, 2), (16, 8), (21, 8), (21, 2)], "#FFF4D6")
        s.side(125, [(16, 32), (16, 38), (21, 38), (21, 32)], "#FFF4D6")
        t = s.p(124.5, 22, 20)
        s.poly([(t[0] - 1.5, t[1]), (t[0], t[1] - 4), (t[0] + 1.5, t[1])], "#C9A04A")
        s.front([(-1, 15), (4, 15), (4, 20), (-1, 20)], 0, "#B23A2E", edge=False)
    return car("ar3", prof, 40, "#1F2329", [4, 6], ([26, 102], 9.5), extra, k=1.22, ox=36, oy=138)("Lüks araba")


def main():
    os.makedirs(OUT, exist_ok=True)
    items = {"ev_1": gecekondu, "ev_2": daire, "ev_3": bahceli, "ev_4": villa,
             "araba_1": eski, "araba_2": orta, "araba_3": luks}
    for name, fn in items.items():
        with open(os.path.join(OUT, name + ".svg"), "w", encoding="utf-8") as f:
            f.write(fn())
    print("yazıldı:", ", ".join(items))


if __name__ == "__main__":
    main()
