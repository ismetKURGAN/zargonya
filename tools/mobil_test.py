#!/usr/bin/env python3
"""Telefon testi: web sürümünü dokunmatik bir telefon (Pixel 7) gibi açar ve dokunarak oynar.

Önce: godot --headless --path . --export-release "Web" /tmp/web/index.html
      (cd /tmp/web && python3 -m http.server 8060 &)
Sonra: python3 tools/mobil_test.py   → ekran görüntüleri /tmp/mobil_test/
Oyun, window.zargonyaRects() ile düğmelerin yerini verir; ?olay=<id> o olayı hemen açar.
"""
import asyncio, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from mobil_lib import Phone, async_playwright, OUT

async def main():
    os.makedirs(OUT, exist_ok=True)
    fails = 0
    async with async_playwright() as p:
        ph = Phone(); await ph.start(p, url="http://localhost:8060/index.html?olay=pazar_bulmacasi")
        await ph.tap("isim")
        if not ph.dialogs: print("HATA: isim penceresi açılmadı"); fails += 1
        await ph.tap("ozellik"); await ph.tap("arti_zeka")
        await ph.tap("basla"); await ph.page.wait_for_timeout(2500)
        r = await ph.rects()
        if r.get("ad") != "Deniz": print("HATA: isim oyuna geçmedi", r.get("ad")); fails += 1
        await ph.tap("secim0"); await ph.page.wait_for_timeout(2000)
        r = await ph.rects()
        if "puzzle" not in r: print("HATA: bulmaca açılmadı"); fails += 1
        else:
            pz = r["puzzle"]; x = (pz[0] + pz[2] * 0.5) * ph.k; y = (pz[1] - 60) * ph.k
            await ph.dragc(x, y, x, y - 250)
            r = await ph.rects()
            if r["kaydirma"][0] <= 0: print("HATA: ana sütun parmakla kaymadı"); fails += 1
        await ph.shot("bulmaca")
        await ph.close()
    print("SONUÇ:", "BAŞARILI" if fails == 0 else "%d HATA" % fails)

asyncio.run(main())
