"""Visual check v1: the start screen, then Wave 1 in progress.
Saves visual-check-v1-start.png and visual-check-v1-battle.png.
"""
from playwright.sync_api import sync_playwright

BASE = "http://localhost:8932"
OUT = "/home/hatch/workspace/crypt-keeper-checks"

with sync_playwright() as p:
    browser = p.chromium.launch(args=["--use-gl=swiftshader", "--enable-unsafe-swiftshader"])
    page = browser.new_page(viewport={"width": 720, "height": 1280})
    console = []
    page.on("console", lambda m: console.append(f"{m.type}: {m.text}"))
    page.goto(BASE + "/index.html?v=keeper1", wait_until="load", timeout=60000)
    page.wait_for_timeout(6000)
    page.screenshot(path=f"{OUT}/visual-check-v1-start.png")
    # Start Wave 1 (the button in the between-wave panel).
    page.mouse.click(360, 738)
    page.wait_for_timeout(20000)
    page.screenshot(path=f"{OUT}/visual-check-v1-battle.png")
    errors = [c for c in console if c.startswith("error")]
    print("console errors:", len(errors))
    for e in errors[:5]:
        print("  ", e)
    browser.close()
print("done")
