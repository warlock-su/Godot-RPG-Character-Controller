"""Smoke-test the exported game in Chromium, including input after disconnecting."""

import argparse
import math
from pathlib import Path

from playwright.sync_api import sync_playwright


def check(url, screenshot, backend):
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(channel="chrome")
        context = browser.new_context(viewport={"width": 1280, "height": 720})
        page = context.new_page()
        errors = []
        page.on("pageerror", lambda error: errors.append(str(error)))
        page.on("console", lambda msg: errors.append(msg.text) if msg.type == "error" else None)
        page.on("response", lambda r: errors.append(f"{r.status} {r.url}") if r.status >= 400 else None)
        page.goto(url, wait_until="domcontentloaded", timeout=120_000)
        snapshot = "window.threeGame?.snapshot()"
        page.wait_for_function(f"{snapshot}?.backend === '{backend}'", timeout=120_000)
        if errors:
            raise RuntimeError("\n".join(errors))
        if backend == "wasm":
            context.set_offline(True)
        page.wait_for_function("document.querySelector('#hud').width > 300")
        if screenshot:
            page.screenshot(path=screenshot)
        initial = page.evaluate(snapshot)
        for key, duration in (("s", 550), ("Space", 400), ("j", 120)):
            page.wait_for_timeout(1000)  # Finish the previous action's animation.
            before = page.evaluate(snapshot)
            page.keyboard.down(key)
            page.wait_for_timeout(duration)
            page.keyboard.up(key)
            page.wait_for_timeout(140)
            after = page.evaluate(snapshot)
            distance = math.dist(before["position"], after["position"])
            print(f"{key}: {distance:.2f} units in {after['tick'] - before['tick']} ticks")
            if distance < 0.08:
                raise RuntimeError(f"No movement for {key}")
        print(f"{backend} simulation advanced from tick {initial['tick']} to {after['tick']}")
        # Exercise Chromium's actual multi-touch dispatch on the same desktop-visible HUD.
        page.set_viewport_size({"width": 860, "height": 480})
        page.wait_for_function("document.querySelector('#hud').width === 860")
        cdp = context.new_cdp_session(page)

        def touch(kind, *points):
            cdp.send("Input.dispatchTouchEvent", {"type": kind, "touchPoints": [
                {"id": finger, "x": x, "y": y} for finger, x, y in points]})

        def point(slot, dy=0):
            bounds = page.evaluate("slot => threeGame.controlBounds(slot)", slot)
            return bounds["x"], bounds["y"] + bounds["radius"] * dy

        def wait_pixel(slot, visible):
            page.wait_for_function("""([slot, visible]) => {
                const p = threeGame.controlBounds(slot);
                if (!p) return false;
                const canvas = document.querySelector('#hud');
                const rect = canvas.getBoundingClientRect();
                const x = (p.x - rect.left) * canvas.width / rect.width;
                const y = (p.y - rect.top) * canvas.height / rect.height;
                return (canvas.getContext('2d').getImageData(x,y,1,1).data[3] > 0) === visible;
            }""", arg=[slot, visible], timeout=10_000)

        wait_pixel("stick", True)
        wait_pixel("cancel", False)
        page.wait_for_timeout(1100)
        before = page.evaluate(snapshot)
        touch("touchStart", (1, *point("stick")))
        touch("touchMove", (1, *point("stick", 0.65)))
        page.wait_for_timeout(250)
        walking = page.evaluate(snapshot)
        if math.dist(before["position"], walking["position"]) < 0.1:
            raise RuntimeError("Touch stick did not move the player")
        touch("touchStart", (1, *point("stick", 0.65)), (2, *point("roll")))
        page.wait_for_timeout(240)
        rolling = page.evaluate(snapshot)
        roll_distance = math.dist(walking["position"], rolling["position"])
        roll_ticks = rolling["tick"] - walking["tick"]
        if roll_ticks <= 0 or roll_distance * 60 / roll_ticks < 4.0:
            raise RuntimeError("The second finger did not trigger a roll while walking")
        touch("touchEnd")
        page.wait_for_timeout(1000)
        before = page.evaluate(snapshot)
        touch("touchStart", (1, *point("attack")))
        touch("touchEnd")
        page.wait_for_timeout(180)
        if math.dist(before["position"], page.evaluate(snapshot)["position"]) < 0.08:
            raise RuntimeError("Tapping the attack control did not start a strike")
        for slot in ("skill_1", "skill_2", "skill_3"):
            touch("touchStart", (1, *point(slot)))
            wait_pixel("cancel", True)
            touch("touchMove", (1, *point("cancel")))
            touch("touchEnd")
            wait_pixel("cancel", False)
        page.wait_for_timeout(800)
        before = page.evaluate(snapshot)
        for slot in ("utility_1", "utility_2", "utility_3"):
            page.mouse.click(*point(slot))
        page.wait_for_timeout(200)
        wait_pixel("cancel", False)
        if math.dist(before["position"], page.evaluate(snapshot)["position"]) > 0.05:
            raise RuntimeError("A utility click leaked into combat")
        page.set_viewport_size({"width": 390, "height": 844})
        page.wait_for_function("document.querySelector('#hud').width === 390")
        wait_pixel("stick", True)
        wait_pixel("utility_1", True)
        print("HUD passed desktop, two-finger roll, touch attack, three skill cancellations and portrait layout")
        browser.close()
        if errors:
            raise RuntimeError("\n".join(errors))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("url")
    parser.add_argument("--screenshot", type=Path)
    parser.add_argument("--backend", choices=("wasm", "native"), default="wasm")
    args = parser.parse_args()
    check(args.url, args.screenshot, args.backend)
