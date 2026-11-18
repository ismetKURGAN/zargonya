#!/usr/bin/env python3
"""Kat Bulmacası bölümlerini üretir: data/bulmacalar.json

Tahta üçgenlerden oluşur (ROWS x COLS). Bir hamlede bir renk seçilir ve bir bölgeye dokunulur:
o bölge (aynı renkli bitişik üçgenler) seçilen renge döner ve komşu aynı renklerle birleşir.
Amaç: bütün tahtayı tek renk yapmak.

Her bölüm rastgele üretilir, en az hamle sayısı (par) IDA* ile kesin olarak bulunur ve çözüm
bölümle birlikte saklanır (testler bu çözümü oynayıp bölümün gerçekten çözüldüğünü doğrular).

  python3 tools/bulmaca_uret.py            # varsayılan tohumla yeniden üretir
"""
import json
import random
from pathlib import Path

ROWS, COLS = 6, 14
OUT = Path(__file__).resolve().parent.parent / "data" / "bulmacalar.json"
# zorluk: (renk sayısı, bölge sayısı aralığı, par aralığı, kaç bölüm)
LEVELS = {
    "kolay": (3, (6, 10), (2, 3), 24),
    "orta": (4, (9, 14), (3, 4), 24),
    "zor": (4, (12, 18), (5, 6), 20),
}


def neighbors(i):
    r, c = divmod(i, COLS)
    out = []
    if c > 0:
        out.append(i - 1)
    if c < COLS - 1:
        out.append(i + 1)
    up = (r + c) % 2 == 0  # tepesi yukarı bakan üçgenin tabanı altta: alttaki komşu
    if up and r < ROWS - 1:
        out.append(i + COLS)
    if not up and r > 0:
        out.append(i - COLS)
    return out


NB = [neighbors(i) for i in range(ROWS * COLS)]


def components(colors):
    """Aynı renkli bitişik üçgen grupları: (üçgen -> grup, grup listesi)."""
    comp = [-1] * len(colors)
    groups = []
    for i in range(len(colors)):
        if comp[i] >= 0:
            continue
        gid = len(groups)
        stack = [i]
        comp[i] = gid
        members = []
        while stack:
            x = stack.pop()
            members.append(x)
            for y in NB[x]:
                if comp[y] < 0 and colors[y] == colors[x]:
                    comp[y] = gid
                    stack.append(y)
        groups.append(members)
    return comp, groups


def region_graph(colors):
    comp, groups = components(colors)
    adj = [set() for _ in groups]
    for i in range(len(colors)):
        for j in NB[i]:
            if comp[i] != comp[j]:
                adj[comp[i]].add(comp[j])
    gcol = [colors[g[0]] for g in groups]
    return gcol, adj, groups


def contract(gcol, adj):
    """Grafta aynı renkli komşuları birleştir (hamleden sonra)."""
    n = len(gcol)
    parent = list(range(n))

    def find(x):
        while parent[x] != x:
            parent[x] = parent[parent[x]]
            x = parent[x]
        return x
    for a in range(n):
        for b in adj[a]:
            if gcol[a] == gcol[b]:
                ra, rb = find(a), find(b)
                if ra != rb:
                    parent[ra] = rb
    roots = sorted({find(x) for x in range(n)})
    idx = {r: k for k, r in enumerate(roots)}
    ncol = [gcol[r] for r in roots]
    nadj = [set() for _ in roots]
    members = [[] for _ in roots]
    for a in range(n):
        members[idx[find(a)]].append(a)
        for b in adj[a]:
            ia, ib = idx[find(a)], idx[find(b)]
            if ia != ib:
                nadj[ia].add(ib)
    return ncol, nadj, members


def eccentricity_lb(adj):
    n = len(adj)
    if n <= 1:
        return 0
    best = None
    for s in range(n):
        dist = {s: 0}
        q = [s]
        for x in q:
            for y in adj[x]:
                if y not in dist:
                    dist[y] = dist[x] + 1
                    q.append(y)
        e = max(dist.values())
        best = e if best is None else min(best, e)
    return best  # yarıçap: her hamle en fazla 1 azaltır (merkezden yayılım alt sınırı değil, güvenli değil)


def diameter(adj):
    n = len(adj)
    d = 0
    for s in range(n):
        dist = {s: 0}
        q = [s]
        for x in q:
            for y in adj[x]:
                if y not in dist:
                    dist[y] = dist[x] + 1
                    q.append(y)
        d = max(d, max(dist.values()))
    return d


def h(gcol, adj):
    return max(len(set(gcol)) - 1, (diameter(adj) + 1) // 2)


def solve(gcol, adj, reps, limit=8):
    """En az hamleli çözüm: [(üçgen, renk)]. reps: her grubun bir temsilci üçgeni."""
    seen = {}

    def key(gc, ad):
        return (tuple(gc), tuple(tuple(sorted(a)) for a in ad))

    def dfs(gc, ad, rp, g, bound, path):
        if len(set(gc)) == 1:
            return path
        f = g + h(gc, ad)
        if f > bound:
            return None
        k = key(gc, ad)
        if seen.get(k, 99) <= g:
            return None
        seen[k] = g
        for v in range(len(gc)):
            for col in sorted({gc[u] for u in ad[v]}):
                ngc = list(gc)
                ngc[v] = col
                cc, ca, mem = contract(ngc, ad)
                nrp = [rp[m[0]] for m in mem]
                r = dfs(cc, ca, nrp, g + 1, bound, path + [(rp[v], col)])
                if r is not None:
                    return r
        return None

    for bound in range(h(gcol, adj), limit + 1):
        seen.clear()
        r = dfs(gcol, adj, list(reps), 0, bound, [])
        if r is not None:
            return r
    return None


def generate(rng, ncolors, nregions):
    n = ROWS * COLS
    seeds = rng.sample(range(n), nregions)
    owner = [-1] * n
    frontier = []
    for k, s in enumerate(seeds):
        owner[s] = k
        frontier.append(s)
    while frontier:
        x = frontier.pop(rng.randrange(len(frontier)))
        for y in NB[x]:
            if owner[y] < 0:
                owner[y] = owner[x]
                frontier.append(y)
    # Bölgeleri boya: komşu bölgeler çoğunlukla farklı renk olsun
    radj = [set() for _ in range(nregions)]
    for i in range(n):
        for j in NB[i]:
            if owner[i] != owner[j]:
                radj[owner[i]].add(owner[j])
    rcol = [-1] * nregions
    for k in rng.sample(range(nregions), nregions):
        taken = {rcol[o] for o in radj[k] if rcol[o] >= 0}
        free = [c for c in range(ncolors) if c not in taken]
        rcol[k] = rng.choice(free) if free and rng.random() < 0.85 else rng.randrange(ncolors)
    return [rcol[owner[i]] for i in range(n)]


def play(colors, tri, col):
    """Oyundaki hamlenin aynısı: tri'nin bölgesini col rengine boya."""
    comp, groups = components(colors)
    out = list(colors)
    for x in groups[comp[tri]]:
        out[x] = col
    return out


def main():
    rng = random.Random(20261118)
    levels = {}
    for name, (ncol, (rmin, rmax), (pmin, pmax), count) in LEVELS.items():
        found = []
        tries = 0
        while len(found) < count and tries < 4000:
            tries += 1
            colors = generate(rng, ncol, rng.randint(rmin, rmax))
            gcol, adj, groups = region_graph(colors)
            if len(set(gcol)) < ncol or not (rmin <= len(gcol) <= rmax + 4):
                continue
            if h(gcol, adj) > pmax:
                continue
            sol = solve(gcol, adj, [g[0] for g in groups], pmax)
            if sol is None or not (pmin <= len(sol) <= pmax):
                continue
            # Çözümü üçgen indeksleriyle yaz ve oyundaki kurala göre oynayıp doğrula.
            moves = []
            cur = list(colors)
            for (tri, col) in sol:
                moves.append([tri, col])
                cur = play(cur, tri, col)
            assert len(set(cur)) == 1, "çözüm tahtayı tek renk yapmadı"
            found.append({"colors": "".join(str(c) for c in colors), "ncolors": ncol, "par": len(sol), "solution": moves})
        found.sort(key=lambda l: l["par"])
        levels[name] = found
        print(name, len(found), "bölüm, par:", [l["par"] for l in found], "denemeler:", tries)
    OUT.write_text(json.dumps({"rows": ROWS, "cols": COLS, "levels": levels}, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    print("Yazıldı:", OUT)


if __name__ == "__main__":
    main()
