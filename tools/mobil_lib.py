import asyncio, json
from playwright.async_api import async_playwright
OUT="/tmp/mobil_test"
class Phone:
    async def start(s, p, dev="Pixel 7", url="http://localhost:8060/index.html"):
        s.b = await p.chromium.launch(executable_path="/usr/bin/google-chrome", args=["--use-angle=swiftshader","--enable-unsafe-swiftshader","--autoplay-policy=no-user-gesture-required"])
        s.ctx = await s.b.new_context(**p.devices[dev])
        s.page = await s.ctx.new_page()
        s.logs=[]; s.dialogs=[]
        s.page.on("console", lambda m: s.logs.append(m.text))
        def ondlg(d):
            s.dialogs.append(d.message); asyncio.ensure_future(d.accept("Deniz"))
        s.page.on("dialog", ondlg)
        s.cdp = await s.ctx.new_cdp_session(s.page)
        await s.page.goto(url)
        await s.page.wait_for_timeout(15000)
    async def rects(s):
        txt = await s.page.evaluate("(window.zargonyaRects ? (window.zargonyaRects(), window.zargonyaOut) : '{}')")
        r = json.loads(txt) if txt else {}
        cw = await s.page.evaluate("document.querySelector('canvas').clientWidth")
        s.k = cw / r["vp"][0] if r.get("vp") else 1
        return r
    def center(s, rc):
        return ((rc[0]+rc[2]/2)*s.k, (rc[1]+rc[3]/2)*s.k)
    async def shot(s, name):
        await s.page.screenshot(path=f"{OUT}/{name}.png")
    async def tapc(s, x, y):
        await s.cdp.send("Input.dispatchTouchEvent", {"type":"touchStart","touchPoints":[{"x":x,"y":y}]})
        await s.page.wait_for_timeout(90)
        await s.cdp.send("Input.dispatchTouchEvent", {"type":"touchEnd","touchPoints":[]})
        await s.page.wait_for_timeout(500)
    async def tap(s, key):
        r = await s.rects()
        if key not in r: print("YOK:", key, list(r.keys())); return False
        x,y = s.center(r[key]); await s.tapc(x,y); return True
    async def dragc(s, x0, y0, x1, y1, steps=12, hold_ms=30, release=True):
        await s.cdp.send("Input.dispatchTouchEvent", {"type":"touchStart","touchPoints":[{"x":x0,"y":y0}]})
        for i in range(1, steps+1):
            t=i/steps
            await s.page.wait_for_timeout(hold_ms)
            await s.cdp.send("Input.dispatchTouchEvent", {"type":"touchMove","touchPoints":[{"x":x0+(x1-x0)*t,"y":y0+(y1-y0)*t}]})
        if release:
            await s.cdp.send("Input.dispatchTouchEvent", {"type":"touchEnd","touchPoints":[]})
        await s.page.wait_for_timeout(400)
    async def close(s):
        open(f"{OUT}/console.txt","w").write("\n".join(s.logs))
        await s.b.close()
