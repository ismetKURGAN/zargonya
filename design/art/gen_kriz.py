"""Gri Yırtık Harita: referans görsele yakın, detaylı kağıt diorama.

Çizim 1568x875 referans koordinatlarında yapılır, 480x300'e ölçeklenir.
"""
import math
import random

RW, RH = 1568, 875
DARK = "#4E4E50"


def P(pts):
    return " ".join("%.1f,%.1f" % p for p in pts)


class K:
    def __init__(self, seed=11):
        self.rng = random.Random(seed)
        self.o = []

    def add(self, s):
        self.o.append(s)

    def torn(self, pts, amp=3.0, step=14, closed=True):
        out = []
        n = len(pts)
        rng = n if closed else n - 1
        for i in range(rng):
            (x0, y0), (x1, y1) = pts[i], pts[(i + 1) % n]
            d = math.hypot(x1 - x0, y1 - y0)
            k = max(1, int(d / step))
            nx, ny = (-(y1 - y0) / (d or 1), (x1 - x0) / (d or 1))
            for j in range(k):
                t = j / k
                a = self.rng.uniform(-amp, amp) if j else 0
                out.append((x0 + (x1 - x0) * t + nx * a, y0 + (y1 - y0) * t + ny * a))
        if not closed:
            out.append(pts[-1])
        return out

    def poly(self, pts, fill, sh=False, core=None, extra=""):
        f = ' filter="url(#ksh)"' if sh else ""
        if core:
            self.add('<polygon points="%s" fill="%s" transform="translate(0,3)"%s/>' % (P(pts), core, f))
            f = ""
        self.add('<polygon points="%s" fill="%s"%s %s/>' % (P(pts), fill, f, extra))

    # ---- nesneler -------------------------------------------------------
    def cloud(self, x, y, w, h, fill="#C9C9CB"):
        pts = []
        bumps = max(3, int(w / (h * 0.9)))
        for i in range(bumps + 1):
            cx = x + w * i / bumps
            r = h * self.rng.uniform(0.45, 0.8)
            for a in range(180, 361, 20):
                pts.append((cx + r * 0.8 * math.cos(math.radians(a)), y + r * math.sin(math.radians(a))))
        pts = [(min(max(px, x - h * 0.3), x + w + h * 0.3), py) for px, py in pts]
        pts += [(x + w + h * 0.3, y + h * 0.15), (x - h * 0.3, y + h * 0.15)]
        self.poly(self.torn(pts, 1.2, 10), fill, sh=True)
        self.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke="#E6E6E8" stroke-width="2" opacity="0.7"/>' % (x - h * 0.2, y + h * 0.12, x + w + h * 0.2, y + h * 0.12))

    def hills(self, y0, amp, fill, seed, peaks=6, rim="#D6D6D8"):
        r = random.Random(seed)
        ph = [r.uniform(0, 6.28) for _ in range(3)]
        top = []
        for x in range(-20, RW + 30, 12):
            y = y0 - amp * (0.55 * math.sin(x / RW * peaks * 3.14 + ph[0]) + 0.3 * math.sin(x / RW * peaks * 7 + ph[1]) + 0.15 * math.sin(x / 60 + ph[2]))
            top.append((x, y + r.uniform(-1.5, 1.5)))
        pts = top + [(RW + 30, RH), (-20, RH)]
        self.add('<polyline points="%s" stroke="%s" stroke-width="2" stroke-opacity="0.55" fill="none" transform="translate(0,-1)"/>' % (P(top), rim))
        self.poly(pts, fill, sh=True)
        return top

    def lolli(self, x, y, s, col):
        self.add('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s"/>' % (x - 2 * s, y - 18 * s, 4 * s, 18 * s, shade(col, -0.2)))
        cr = []
        for a in range(0, 360, 24):
            rr = 13 * s * self.rng.uniform(0.9, 1.08)
            cr.append((x + rr * 0.8 * math.cos(math.radians(a)), y - 30 * s + rr * math.sin(math.radians(a))))
        self.poly(cr, col, sh=True)
        self.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke="%s" stroke-width="%.1f"/>' % (x, y - 42 * s, x, y - 20 * s, shade(col, -0.12), 1.2 * s))

    def bare_tree(self, x, y, h, col="#4A4A4C", seed=0):
        r = random.Random(seed)

        def br(x0, y0, ang, ln, w, d):
            x1, y1 = x0 + ln * math.cos(ang), y0 - ln * math.sin(ang)
            self.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke="%s" stroke-width="%.1f" stroke-linecap="round"/>' % (x0, y0, x1, y1, col, w))
            if d > 0:
                for da in (r.uniform(0.3, 0.6), -r.uniform(0.3, 0.6)):
                    br(x1, y1, ang + da, ln * r.uniform(0.6, 0.75), w * 0.62, d - 1)
                if r.random() < 0.5:
                    br(x1, y1, ang + r.uniform(-0.15, 0.15), ln * 0.6, w * 0.6, d - 1)
        self.add('<g filter="url(#ksh2)">')
        br(x, y, math.pi / 2 + r.uniform(-0.08, 0.08), h * 0.38, h * 0.06, 4)
        self.add('</g>')

    def grass(self, x, y, w, col="#5A5A5C"):
        for i in range(int(w / 3)):
            gx = x + i * 3 + self.rng.uniform(-1, 1)
            gh = self.rng.uniform(10, 26)
            lean = self.rng.uniform(-6, 6)
            self.add('<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="%s"/>' % (gx - 1.5, y, gx + lean, y - gh, gx + 1.5, y, col))

    def box(self, x, y, w, h, d, front="#E8E8E6", side="#B6B6B8", top="#D2D2D0", dy=0.45):
        """x,y = ön yüz sol üst; d derinlik sağa-yukarı."""
        self.add('<g filter="url(#ksh)">')
        self.poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], front)
        self.poly([(x + w, y), (x + w + d, y - d * dy), (x + w + d, y + h - d * dy), (x + w, y + h)], side)
        if top:
            self.poly([(x, y), (x + d, y - d * dy), (x + w + d, y - d * dy), (x + w, y)], top)
        self.add('</g>')

    def windows(self, x, y, cols, rows, ww, wh, gx, gy, col="#6A6A6C", frame="#F4F4F2"):
        for c in range(cols):
            for r in range(rows):
                wx, wy = x + c * gx, y + r * gy
                self.add('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" stroke="%s" stroke-width="1.2"/>' % (wx, wy, ww, wh, col, frame))
                self.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke="%s" stroke-width="0.8"/>' % (wx + ww / 2, wy, wx + ww / 2, wy + wh, frame))

    def gable(self, x, y, w, h, d, roof_h, wall="#E2E2E0", side="#B0B0B2", roof="#9A9A9C", broken=False):
        self.add('<g filter="url(#ksh)">')
        self.poly([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], side)
        self.poly([(x - d, y + d * 0.35), (x, y), (x, y + h), (x - d, y + h + d * 0.35)], wall)
        self.poly([(x - d, y + d * 0.35), (x - d / 2, y + d * 0.175 - roof_h), (x, y)], shade(wall, -0.06))
        rp = [(x - d / 2 - 4, y + d * 0.175 - roof_h), (x + w - d / 2 + 6, y + d * 0.175 - roof_h - 2), (x + w + 6, y + 2), (x - 2, y + 4)]
        if broken:
            mid = x + w * 0.55
            self.poly([rp[0], (mid - 6, rp[0][1] - 1), (mid + 2, y - roof_h * 0.4), (mid - 10, y + 2), rp[3]], roof)
            self.poly([(mid + 6, rp[1][1] + 6), rp[1], rp[2], (mid + 4, y + 6), (mid + 14, y - roof_h * 0.35)], shade(roof, -0.1))
            self.add('<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="#2E2E30"/>' % (mid - 6, rp[0][1] + 2, mid + 6, rp[1][1] + 6, mid + 14, y - roof_h * 0.35, mid - 10, y + 2))
        else:
            self.poly(rp, roof)
            self.add('<polyline points="%s" stroke="%s" stroke-width="1.5" fill="none"/>' % (P([rp[0], rp[1]]), shade(roof, 0.25)))
        self.add('</g>')

    def scaffold(self, x, y, w, h, cols=2, rows=3, col="#D9D9D7"):
        self.add('<g filter="url(#ksh2)" stroke="%s" stroke-width="3" fill="none">' % col)
        for c in range(cols + 1):
            self.add('<path d="M%.1f,%.1f L%.1f,%.1f"/>' % (x + c * w / cols, y, x + c * w / cols, y + h))
        for r in range(rows + 1):
            self.add('<path d="M%.1f,%.1f L%.1f,%.1f"/>' % (x, y + r * h / rows, x + w, y + r * h / rows))
        for c in range(cols):
            for r in range(rows):
                self.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke-width="1.6"/>' % (x + c * w / cols, y + r * h / rows, x + (c + 1) * w / cols, y + (r + 1) * h / rows))
        self.add('</g>')

    def ladder(self, x0, y0, x1, y1, col="#D9D9D7"):
        dx, dy = x1 - x0, y1 - y0
        L = math.hypot(dx, dy)
        nx, ny = -dy / L * 6, dx / L * 6
        self.add('<g stroke="%s" stroke-width="2.4" filter="url(#ksh2)"><path d="M%.1f,%.1f L%.1f,%.1f M%.1f,%.1f L%.1f,%.1f"/>' % (col, x0, y0, x1, y1, x0 + nx, y0 + ny, x1 + nx, y1 + ny))
        for i in range(1, int(L / 10)):
            t = i * 10 / L
            self.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke-width="1.6"/>' % (x0 + dx * t, y0 + dy * t, x0 + dx * t + nx, y0 + dy * t + ny))
        self.add('</g>')

    def factory(self, x, y, w, h, wall="#ECECEA", side="#BDBDBF", chimneys=2):
        self.add('<g filter="url(#ksh)">')
        for i in range(chimneys):
            cx = x + 12 + i * 34
            self.poly([(cx, y - h * 0.95), (cx + 16, y - h * 0.95), (cx + 18, y + 4), (cx - 2, y + 4)], wall)
            self.poly([(cx + 10, y - h * 0.95), (cx + 16, y - h * 0.95), (cx + 18, y + 4), (cx + 11, y + 4)], side)
        teeth = 4
        tw = w / teeth
        pts = [(x, y + h)]
        for i in range(teeth):
            pts += [(x + i * tw, y), (x + (i + 1) * tw, y - h * 0.18), (x + (i + 1) * tw, y)]
        pts.append((x + w, y + h))
        self.poly(pts, wall)
        self.poly([(x + w, y), (x + w + 18, y - 8), (x + w + 18, y + h - 8), (x + w, y + h)], side)
        self.add('</g>')
        self.windows(x + 12, y + h * 0.45, int((w - 16) / 22), 1, 12, 14, 22, 0, "#7A7A7C")

    def label(self, x, y, text, size, w):
        self.add('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#F2F2F0" stroke="#9A9A9C" stroke-width="1"/>' % (x - w / 2, y - size, w, size * 1.35))
        self.add('<text x="%.1f" y="%.1f" font-family="Arial,sans-serif" font-size="%.1f" font-weight="bold" fill="#5A5A5C" text-anchor="middle" letter-spacing="1">%s</text>' % (x, y, size, text))

    def person(self, x, y, h, pose="stand", col=DARK, skirt=False, bag=None, arms=None, lean=0.0):
        """y = ayak; arms = [(sol el dx,dy),(sağ el dx,dy)] omuza göre, h biriminde."""
        hr = h * 0.085
        sh_y = y - h + hr * 2.2
        hip_y = y - h * 0.48
        cx = x + lean * h
        sw = h * 0.11
        out = []
        self.add('<g filter="url(#ksh2)" fill="%s" stroke="%s" stroke-linecap="round">' % (col, col))
        # bacaklar
        sp = {"stand": 0.05, "walk": 0.16, "run": 0.22}.get(pose, 0.05)
        self.add('<path d="M%.1f,%.1f L%.1f,%.1f M%.1f,%.1f L%.1f,%.1f" stroke-width="%.1f" fill="none"/>' % (cx - h * 0.03, hip_y, x - h * sp, y, cx + h * 0.03, hip_y, x + h * sp, y, h * 0.075))
        # gövde
        if skirt:
            self.add('<polygon points="%s" stroke="none"/>' % P([(cx - sw * 0.9, sh_y), (cx + sw * 0.9, sh_y), (cx + sw * 1.25, y - h * 0.3), (cx - sw * 1.25, y - h * 0.3)]))
        else:
            self.add('<polygon points="%s" stroke="none"/>' % P([(cx - sw, sh_y), (cx + sw, sh_y), (cx + sw * 0.8, hip_y + h * 0.04), (cx - sw * 0.8, hip_y + h * 0.04)]))
        self.add('<circle cx="%.1f" cy="%.1f" r="%.1f" stroke="none"/>' % (cx + lean * h * 0.3, sh_y - hr * 1.3, hr))
        self.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke-width="%.1f"/>' % (cx, sh_y - hr * 0.6, cx, sh_y + 2, h * 0.05))
        arms = arms or [(-0.06, 0.36), (0.06, 0.36)]
        for side, (dx, dy) in zip((-1, 1), arms):
            sx = cx + side * sw * 0.85
            hx, hy = sx + dx * h, sh_y + dy * h
            self.add('<path d="M%.1f,%.1f L%.1f,%.1f" stroke-width="%.1f" fill="none"/>' % (sx, sh_y + 2, hx, hy, h * 0.06))
            out.append((hx, hy))
        if bag:
            bx, by = out[1] if bag == "r" else out[0]
            self.add('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" rx="1.5" stroke="none" fill="%s"/>' % (bx - h * 0.06, by, h * 0.14, h * 0.12, shade(col, -0.25)))
        self.add('</g>')
        return out

    def chart(self, x, y, w, h, rot, kind="bar"):
        self.add('<g transform="rotate(%.1f %.1f %.1f)" filter="url(#ksh)">' % (rot, x, y))
        x0, y0 = x - w / 2, y - h / 2
        self.poly([(x0, y0), (x0 + w, y0), (x0 + w, y0 + h), (x0, y0 + h)], "#EDEDEB")
        self.poly([(x0 + w * 0.62, y0), (x0 + w, y0), (x0 + w, y0 + h), (x0 + w * 0.7, y0 + h)], "#D2D2D0")
        self.add('<path d="M%.1f,%.1f L%.1f,%.1f L%.1f,%.1f" stroke="#4A4A4C" stroke-width="2" fill="none"/>' % (x0 + w * 0.1, y0 + h * 0.12, x0 + w * 0.1, y0 + h * 0.88, x0 + w * 0.92, y0 + h * 0.88))
        n = 6
        for i in range(n):
            bh = h * (0.62 - 0.08 * i + self.rng.uniform(-0.06, 0.06))
            if kind == "bar" or i % 2:
                self.add('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="#5E5E60"/>' % (x0 + w * (0.16 + i * 0.12), y0 + h * 0.88 - bh, w * 0.07, bh))
        pts = [(x0 + w * (0.14 + i * 0.13), y0 + h * (0.25 + 0.09 * i + self.rng.uniform(-0.08, 0.08))) for i in range(6)]
        self.add('<polyline points="%s" stroke="#2E2E30" stroke-width="2.2" fill="none"/>' % P(pts))
        ex, ey = pts[-1]
        self.add('<polygon points="%.1f,%.1f %.1f,%.1f %.1f,%.1f" fill="#2E2E30"/>' % (ex + 8, ey + 8, ex - 4, ey + 4, ex + 4, ey - 4))
        self.add('</g>')

    def cube(self, x, y, s, rot):
        self.add('<g transform="rotate(%.1f %.1f %.1f)" filter="url(#ksh)">' % (rot, x, y))
        self.poly([(x, y), (x + s, y), (x + s, y + s), (x, y + s)], "#DADAD8")
        self.poly([(x, y), (x + s * 0.4, y - s * 0.35), (x + s * 1.4, y - s * 0.35), (x + s, y)], "#F0F0EE")
        self.poly([(x + s, y), (x + s * 1.4, y - s * 0.35), (x + s * 1.4, y + s * 0.65), (x + s, y + s)], "#A8A8AA")
        self.add('</g>')

    def xbox(self, x, y, s, rot, col="#E0E0DE"):
        self.add('<g transform="rotate(%.1f %.1f %.1f)" stroke="%s" stroke-width="3" fill="none" filter="url(#ksh2)">' % (rot, x, y, col))
        d = s * 0.4
        self.add('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f"/>' % (x, y, s, s))
        self.add('<path d="M%.1f,%.1f L%.1f,%.1f L%.1f,%.1f L%.1f,%.1f L%.1f,%.1f M%.1f,%.1f L%.1f,%.1f"/>' % (x, y, x + d, y - d, x + s + d, y - d, x + s + d, y + s - d, x + s, y + s, x + s, y, x + s + d, y - d))
        self.add('<path d="M%.1f,%.1f L%.1f,%.1f M%.1f,%.1f L%.1f,%.1f" stroke-width="2"/>' % (x, y, x + s, y + s, x + s, y, x, y + s))
        self.add('</g>')


def shade(hex_color, f):
    h = hex_color.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) for i in (0, 2, 4))
    if f >= 0:
        r, g, b = (int(c + (255 - c) * f) for c in (r, g, b))
    else:
        r, g, b = (int(c * (1 + f)) for c in (r, g, b))
    return "#%02X%02X%02X" % (r, g, b)


def build(W=480, H=300, uid="kriz"):
    k = K()
    rng = k.rng
    # ---- gökyüzü ve bulutlar
    k.add('<rect width="%d" height="%d" fill="url(#ksky)"/>' % (RW, RH))
    k.add('<path d="M790,40 L790,330" stroke="#8A8A8C" stroke-width="2"/><path d="M793,40 L793,330" stroke="#C2C2C4" stroke-width="1.5"/>')
    band = k.torn([(-10, -10), (RW + 10, -10), (RW + 10, 58), (1300, 66), (820, 52), (400, 70), (-10, 60)], 2, 16)
    k.poly(band, "#8C8C8E", sh=True)
    for x, y, w, h in ((150, 20, 260, 36), (1110, 6, 300, 32), (1320, 52, 240, 30), (1010, 6, 120, 22)):
        k.cloud(x, y, w, h)
    k.add('<path d="M660,0 L660,58" stroke="#6A6A6C" stroke-width="1"/>')
    k.cloud(575, 74, 140, 22, "#BDBDBF")
    # ---- dağlar
    k.hills(180, 50, "#8E8E90", 3, peaks=5)
    k.hills(225, 40, "#9C9C9E", 5, peaks=7)
    for x in list(range(10, 230, 34)) + list(range(860, 1560, 46)):
        k.lolli(x + rng.uniform(-8, 8), 262 + rng.uniform(-6, 6) - (20 if x > 850 else 0), 1.4, "#8A8A8C")
    k.hills(275, 30, "#ACACAE", 8, peaks=4)
    for x in list(range(30, 330, 40)) + list(range(900, 1540, 52)):
        k.lolli(x + rng.uniform(-10, 10), 312 + rng.uniform(-6, 6) - (14 if x > 850 else 0), 1.7, "#9A9A9C")
    k.hills(330, 22, "#BABABC", 9, peaks=3)
    # ---- yarık: dip
    k.add('<polygon points="700,330 880,330 980,875 600,875" fill="url(#kpit)"/>')
    # ---- sol uçurum yüzü (kat kat dikey yırtık kağıtlar)
    EL = [(770, 352), (720, 372), (680, 400), (640, 432), (600, 452), (560, 470), (520, 490), (480, 520), (440, 560), (470, 590), (420, 620), (380, 660), (340, 700), (310, 760), (290, 820), (280, 880)]

    def ex(edge, y):
        for (x0, y0), (x1, y1) in zip(edge, edge[1:]):
            if min(y0, y1) <= y <= max(y0, y1):
                return x0 + (x1 - x0) * (y - y0) / ((y1 - y0) or 1)
        return edge[-1][0]

    sheets = sorted([rng.uniform(270, 752) for _ in range(30)], reverse=True)
    for i, sx in enumerate(sheets):
        w = rng.uniform(30, 70)
        top = 340
        g = rng.uniform(0.32, 0.6)
        col = shade("#9A9A9C", -g + 0.25)
        lpts = [(sx - w / 2 + rng.uniform(-6, 6), y) for y in range(int(top), RH + 20, 22)]
        rpts = [(sx + w / 2 + rng.uniform(-6, 6), y) for y in range(int(top), RH + 20, 22)]
        k.poly(lpts + rpts[::-1], col, sh=True)
        k.add('<polyline points="%s" stroke="%s" stroke-width="2" fill="none"/>' % (P(rpts), shade(col, 0.25)))
    # ---- sağ uçurum yüzü
    sheets = sorted([rng.uniform(842, 1320) for _ in range(26)])
    for sx in sheets:
        w = rng.uniform(30, 80)
        top = 330
        col = shade("#A2A2A4", -rng.uniform(0.15, 0.5))
        lpts = [(sx - w / 2 + rng.uniform(-6, 6), y) for y in range(int(top), RH + 20, 22)]
        rpts = [(sx + w / 2 + rng.uniform(-6, 6), y) for y in range(int(top), RH + 20, 22)]
        k.poly(lpts + rpts[::-1], col, sh=True)
        k.add('<polyline points="%s" stroke="%s" stroke-width="2" fill="none"/>' % (P(lpts), shade(col, 0.22)))
    # alt basamak yüzü (sağ)
    for sx in range(1190, 1580, 38):
        w = rng.uniform(34, 60)
        top = 690 + rng.uniform(-10, 10)
        col = shade("#A8A8AA", -rng.uniform(0.15, 0.45))
        lpts = [(sx - w / 2 + rng.uniform(-5, 5), y) for y in range(int(top), RH + 20, 20)]
        rpts = [(sx + w / 2 + rng.uniform(-5, 5), y) for y in range(int(top), RH + 20, 20)]
        k.poly(lpts + rpts[::-1], col, sh=True)
    # ---- düşen parçalar
    k.cube(560, 640, 26, 20)
    k.cube(700, 905 - 70, 30, -10)
    k.cube(770, 480, 30, 30)
    k.cube(838, 556, 26, -20)
    k.cube(790, 770, 24, 10)
    k.chart(700, 420, 70, 50, 32)
    k.chart(722, 540, 80, 72, 8)
    k.chart(720, 655, 150, 105, -8)
    k.chart(900, 650, 96, 86, 12, kind="mix")
    k.xbox(930, 480, 36, 10)
    k.add('<g stroke="#E0E0DE" stroke-width="2.6" fill="none" filter="url(#ksh2)">')
    for i in range(4):
        y = 560 + i * 26
        k.add('<path d="M%d,%d L%d,%d M%d,%d L%d,%d M%d,%d L%d,%d M%d,%d L%d,%d"/>' % (920 + i * 6, y, 960 + i * 6, y, 920 + i * 6, y, 924 + i * 6, y + 26, 960 + i * 6, y, 964 + i * 6, y + 26, 920 + i * 6, y, 964 + i * 6, y + 26))
    k.add('</g>')
    k.xbox(945, 732, 46, -6)
    k.xbox(520, 760, 44, 30)
    k.add('<g fill="#C8C8C6" filter="url(#ksh)">')
    for _ in range(14):
        x, y = rng.uniform(600, 860), rng.uniform(760, 880)
        r = rng.uniform(14, 34)
        a = rng.uniform(0, 6.28)
        k.add('<polygon points="%s" fill="%s"/>' % (P([(x + r * math.cos(a + t), y + r * 0.6 * math.sin(a + t)) for t in (0, 2.1, 3.9)]), shade("#C8C8C6", rng.uniform(-0.35, 0.1))))
    k.add('</g>')
    # ---- sol plato
    left = [(-20, 360), (300, 345), (560, 338), (740, 332)] + EL + [(-20, RH + 20)]
    k.poly(k.torn(left, 2.4, 12), "#E4E4E2", sh=True, core="#F7F7F5")
    k.add('<path d="M230,420 C330,430 420,440 470,470" stroke="#D4D4D2" stroke-width="18" fill="none" opacity="0.6"/>')
    for x0, y0, x1, y1 in ((60, 560, 300, 640), (20, 700, 260, 760), (300, 760, 120, 860)):
        k.add('<path d="M%d,%d L%d,%d" stroke="#D2D2D0" stroke-width="1.4"/>' % (x0, y0, x1, y1))
    k.add('<polyline points="%s" stroke="#FFFFFF" stroke-width="3" fill="none"/>' % P(k.torn(EL, 2, 10, closed=False)))
    # ---- sağ plato ve alt basamak
    ER = [(830, 345), (860, 368), (920, 380), (980, 420), (1000, 470), (1040, 500), (1080, 530), (1140, 560), (1200, 590), (1250, 625), (1300, 650), (1360, 660), (1580, 640)]
    right = [(820, 320), (1580, 300)] + ER[::-1]
    k.poly(k.torn(right, 2.4, 12), "#D6D6D4", sh=True, core="#F2F2F0")
    k.add('<polyline points="%s" stroke="#FFFFFF" stroke-width="3" fill="none"/>' % P(k.torn(ER, 2, 10, closed=False)))
    low = [(1180, 690), (1260, 676), (1400, 668), (1580, 662), (1580, 700), (1400, 712), (1240, 716), (1190, 720)]
    k.poly(k.torn(low, 2, 12), "#CCCCCA", sh=True, core="#EEEEEC")
    # ---- sol binalar
    k.lolli(60, 470, 3.6, "#7A7A7C")
    k.grass(120, 440, 80, "#9A9A9C")
    k.add('<g filter="url(#ksh)">')
    k.poly([(140, 305), (330, 300), (360, 270), (170, 278)], "#8E8E90")
    k.add('</g>')
    k.box(140, 305, 190, 112, 34, "#E6E6E4", "#B8B8BA", None, dy=0.85)
    k.add('<g filter="url(#ksh)">')
    k.poly([(222, 222), (252, 222), (252, 280), (222, 280)], "#E6E6E4")
    k.poly([(252, 222), (266, 210), (266, 270), (252, 280)], "#B8B8BA")
    k.poly([(216, 222), (237, 192), (258, 222)], "#9C9C9E")
    k.poly([(237, 192), (272, 186), (266, 210), (258, 222)], "#828284")
    k.add('</g>')
    k.add('<path d="M230,240 a7,7 0 0,1 14,0 L244,252 L230,252 Z" fill="#6A6A6C"/>')
    k.label(258, 323, "OKUL", 17, 66)
    k.windows(155, 335, 2, 2, 22, 18, 30, 30)
    k.windows(296, 335, 1, 2, 22, 18, 30, 30)
    k.add('<rect x="244" y="350" width="40" height="66" fill="#8A8A8C" stroke="#F2F2F0" stroke-width="2"/><path d="M264,350 L264,416" stroke="#F2F2F0" stroke-width="1.5"/>')
    for i in range(3):
        k.add('<rect x="%d" y="%d" width="%d" height="6" fill="%s"/>' % (236 - i * 4, 416 + i * 6, 56 + i * 8, shade("#D8D8D6", -0.06 * i)))
    k.scaffold(330, 318, 72, 92, 2, 3)
    k.ladder(352, 410, 368, 330)
    k.grass(150, 446, 60, "#8E8E90")
    k.factory(490, 248, 112, 112)
    k.box(600, 248, 64, 112, 14, "#F0F0EE", "#C2C2C4", "#DCDCDA", dy=0.6)
    k.label(632, 300, "BANKA", 13, 58)
    k.add('<rect x="614" y="318" width="32" height="42" fill="#3E3E40"/>')
    k.scaffold(602, 222, 60, 26, 2, 1)
    k.add('<path d="M640,206 L640,222 M630,214 L660,214" stroke="#D9D9D7" stroke-width="3"/>')
    k.add('<g filter="url(#ksh)" fill="#E6E6E4">')
    for x, y, r in ((680, 352, 16), (720, 362, 14), (744, 340, 12)):
        k.add('<polygon points="%s"/>' % P([(x + r * math.cos(a), y + r * 0.6 * math.sin(a)) for a in (0.2, 1.9, 3.6, 5.1)]))
    k.add('</g>')
    # ---- sol insanlar
    small = [(445, 420, 52, True), (470, 424, 34, False), (500, 422, 50, False), (520, 426, 32, False), (545, 420, 48, True), (565, 418, 52, False), (592, 416, 54, True)]
    for i, (x, y, h, sk) in enumerate(small):
        k.person(x, y, h, skirt=sk, arms=[(-0.18, 0.32), (0.18, 0.32)])
    chain = [(110, 552, 62, False), (140, 556, 60, True), (172, 556, 64, False), (200, 558, 46, False), (228, 556, 62, True), (256, 556, 58, False), (284, 556, 64, False), (312, 558, 60, True), (340, 556, 46, False), (366, 558, 62, False), (394, 556, 60, True), (420, 552, 48, False), (450, 548, 62, False), (476, 540, 60, True)]
    for x, y, h, sk in chain:
        k.person(x, y, h, skirt=sk, arms=[(-0.2, 0.3), (0.2, 0.3)])
    k.person(490, 512, 74, arms=[(-0.05, 0.38), (0.12, 0.25)])
    k.person(520, 512, 66, skirt=True, arms=[(-0.15, 0.3), (0.0, 0.38)])
    k.person(460, 520, 66, skirt=True, arms=[(-0.05, 0.38), (0.06, -0.05)])
    groups = [
        (50, 604, 74, "walk", True, "r", [(-0.05, 0.38), (0.06, 0.36)]),
        (100, 590, 80, "walk", False, None, [(-0.1, 0.3), (0.2, 0.3)]),
        (145, 600, 48, "walk", False, None, [(-0.2, 0.2), (0.05, 0.36)]),
        (76, 600, 70, "stand", True, "r", [(-0.05, 0.36), (0.05, 0.36)]),
        (322, 684, 92, "walk", False, None, [(0.02, -0.06), (0.08, -0.08)]),
        (386, 664, 88, "stand", False, None, [(0.08, -0.1), (0.06, 0.34)]),
        (64, 762, 96, "walk", True, None, [(-0.04, 0.38), (0.18, 0.32)]),
        (120, 756, 100, "walk", False, None, [(-0.18, 0.32), (0.18, 0.32)]),
        (176, 730, 110, "stand", False, None, [(-0.05, 0.4), (0.05, 0.4)]),
        (244, 740, 110, "walk", False, None, [(-0.1, 0.36), (-0.28, 0.12)]),
        (26, 768, 54, "walk", True, None, [(-0.1, 0.3), (0.2, 0.2)]),
        (130, 840, 108, "walk", False, None, [(-0.04, 0.4), (0.18, 0.3)]),
        (180, 806, 56, "stand", False, None, [(-0.2, 0.2), (0.05, 0.36)]),
        (54, 868, 110, "walk", True, "r", [(-0.05, 0.4), (0.08, 0.4)]),
        (24, 840, 56, "walk", True, None, [(-0.04, 0.3), (0.2, 0.2)]),
    ]
    for x, y, h, pose, sk, bag, arms in groups:
        k.person(x, y, h, pose=pose, skirt=sk, bag=bag, arms=arms)
    k.add('<g filter="url(#ksh2)"><ellipse cx="316" cy="606" rx="15" ry="12" fill="#3E3E40"/><rect x="300" y="600" width="18" height="22" rx="3" fill="#3A3A3C"/></g>')
    # ---- sağ binalar ve evler
    k.factory(1084, 262, 118, 128, "#E2E2E0", "#B4B4B6")
    k.box(1210, 296, 76, 98, 12, "#E4E4E2", "#B4B4B6", "#D0D0CE", dy=0.6)
    k.label(1250, 344, "BANKA", 13, 62)
    k.add('<rect x="1216" y="254" width="40" height="42" fill="#DADAD8"/><rect x="1218" y="240" width="36" height="14" fill="#C8C8C6"/>')
    k.box(1360, 210, 80, 194, 22, "#DCDCDA", "#AEAEB0", "#C8C8C6", dy=0.6)
    k.windows(1370, 236, 3, 6, 12, 16, 24, 26, "#7A7A7C")
    k.scaffold(1384, 186, 60, 30, 2, 1)
    k.add('<path d="M1380,212 L1380,180 L1394,186" stroke="#CFCFCD" stroke-width="3" fill="none"/>')
    k.ladder(1340, 380, 1394, 180)
    k.bare_tree(1320, 400, 150, "#4A4A4C", 2)
    k.gable(1080, 440, 46, 56, 34, 34, "#E0E0DE", "#B0B0B2", "#9A9A9C")
    k.add('<rect x="1082" y="456" width="12" height="16" fill="#6A6A6C"/>')
    k.gable(1170, 444, 64, 66, 44, 40, "#D8D8D6", "#AAAAAC", "#8E8E90")
    k.add('<rect x="1168" y="466" width="16" height="22" fill="#6A6A6C"/>')
    k.gable(1376, 468, 124, 96, 60, 56, "#D2D2D0", "#A4A4A6", "#7E7E80", broken=True)
    k.add('<rect x="1340" y="500" width="16" height="44" fill="#5E5E60"/><rect x="1412" y="500" width="30" height="28" fill="#5A5A5C"/><path d="M1408,504 L1446,526 M1408,526 L1446,506" stroke="#C8C8C6" stroke-width="3"/>')
    k.grass(1300, 560, 120, "#5A5A5C")
    k.bare_tree(1240, 560, 220, "#4E4E50", 4)
    k.bare_tree(1520, 560, 220, "#4A4A4C", 5)
    k.bare_tree(1290, 470, 120, "#5A5A5C", 6)
    k.gable(1352, 690, 124, 104, 60, 56, "#C8C8C6", "#9A9A9C", "#6E6E70", broken=True)
    k.add('<rect x="1316" y="730" width="16" height="44" fill="#5A5A5C"/><rect x="1380" y="726" width="30" height="26" fill="#505052"/><path d="M1376,730 L1414,750 M1376,750 L1414,732" stroke="#C0C0BE" stroke-width="3"/>')
    k.grass(1250, 800, 70, "#505052")
    k.grass(1340, 800, 120, "#4A4A4C")
    k.bare_tree(1500, 810, 220, "#4A4A4C", 8)
    for x, y, h, pose, arms in ((996, 420, 70, "walk", [(0.04, 0.34), (0.1, 0.3)]), (1030, 418, 66, "stand", [(-0.04, 0.36), (0.06, -0.05)]), (1055, 416, 66, "stand", [(-0.06, 0.36), (0.08, 0.32)]),
                                (1130, 588, 86, "walk", [(-0.2, 0.06), (0.06, 0.38)]), (1170, 592, 90, "stand", [(-0.04, 0.4), (-0.12, -0.08)]), (1220, 642, 86, "walk", [(-0.12, 0.32), (0.06, 0.36)])):
        k.person(x, y, h, pose=pose, arms=arms)
    # ---- doku ve vinyet
    k.add('<rect width="%d" height="%d" filter="url(#ktex)" opacity="0.22" style="mix-blend-mode:multiply"/>' % (RW, RH))
    k.add('<rect width="%d" height="%d" fill="url(#kvig)"/>' % (RW, RH))

    defs = '''<defs>
<clipPath id="clip_%(u)s"><rect width="%(W)d" height="%(H)d" rx="6"/></clipPath>
<linearGradient id="ksky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8E8E90"/><stop offset="0.4" stop-color="#B4B4B6"/><stop offset="1" stop-color="#C4C4C6"/></linearGradient>
<linearGradient id="kpit" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3A3A3C"/><stop offset="1" stop-color="#141416"/></linearGradient>
<radialGradient id="kvig" cx="0.5" cy="0.5" r="0.75"><stop offset="0.6" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity="0.35"/></radialGradient>
<filter id="ksh" x="-20%%" y="-20%%" width="140%%" height="140%%"><feDropShadow dx="3" dy="5" stdDeviation="4" flood-color="#000" flood-opacity="0.38"/></filter>
<filter id="ksh2" x="-20%%" y="-20%%" width="140%%" height="140%%"><feDropShadow dx="2" dy="3" stdDeviation="2" flood-color="#000" flood-opacity="0.35"/></filter>
<filter id="ktex" x="0" y="0" width="100%%" height="100%%"><feTurbulence type="fractalNoise" baseFrequency="0.8" numOctaves="3" seed="4"/><feColorMatrix values="0 0 0 0 0.5  0 0 0 0 0.5  0 0 0 0 0.5  0 0 0 1.2 -0.1"/></filter>
</defs>''' % {"u": uid, "W": W, "H": H}
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d">\n<title>Gri Yırtık Harita</title>\n%s\n'
            '<g clip-path="url(#clip_%s)"><g transform="scale(%.5f %.5f)">\n%s\n</g></g></svg>\n'
            % (W, H, W, H, defs, uid, W / RW, H / RH, "\n".join(k.o)))


if __name__ == "__main__":
    open("scenes/kriz.svg", "w").write(build())
    print("ok")
