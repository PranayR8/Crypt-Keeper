"""Visual check v1b: tap a corpse (found by its green ring) to raise.
Saves visual-check-v1-raised.png.
"""
from playwright.sync_api import sync_playwright
from PIL import Image

BASE = "http://localhost:8932"
OUT = "/home/hatch/workspace/crypt-keeper-checks"


def find_corpse(path):
    """Find one corpse's green 'raise me' ring: pixels clearly greener
    than red/blue, clustered by lane (y) so two corpses on different
    lanes do not average into the gap between them."""
    im = Image.open(path).convert("RGB")
    pts = []
    for y in range(100, 1100, 2):
        for x in range(0, 600, 2):
            r, g, b = im.getpixel((x, y))
            if g > 110 and g > r + 30 and g > b + 30:
                pts.append((x, y))
    if not pts:
        return None
    # Cluster by y (lanes are ~240px apart); take the biggest cluster.
    pts.sort(key=lambda p: p[1])
    clusters = []
    cur = [pts[0]]
    for p in pts[1:]:
        if p[1] - cur[-1][1] <= 50:
            cur.append(p)
        else:
            clusters.append(cur)
            cur = [p]
    clusters.append(cur)
    best = max(clusters, key=len)
    xs = [p[0] for p in best]
    ys = [p[1] for p in best]
    return (sum(xs) // len(xs), sum(ys) // len(ys))


with sync_playwright() as p:
    browser = p.chromium.launch(args=["--use-gl=swiftshader", "--enable-unsafe-swiftshader"])
    page = browser.new_page(viewport={"width": 720, "height": 1280})
    console = []
    page.on("console", lambda m: console.append(f"{m.type}: {m.text}"))
    page.goto(BASE + "/index.html?v=keeper2", wait_until="load", timeout=60000)
    page.wait_for_timeout(6000)
    page.mouse.click(360, 738)
    page.wait_for_timeout(15000)
    page.screenshot(path=f"{OUT}/visual-check-v1-before-raise.png")
    spot = find_corpse(f"{OUT}/visual-check-v1-before-raise.png")
    print("corpse at:", spot)
    if spot:
        page.mouse.click(spot[0], spot[1])
        page.wait_for_timeout(2000)
    page.screenshot(path=f"{OUT}/visual-check-v1-raised.png")
    errors = [c for c in console if c.startswith("error")]
    print("console errors:", len(errors))
    for e in errors[:5]:
        print("  ", e)
    browser.close()
print("done")
