"""Smoke-test the exported game in Chromium, including input after disconnecting."""

import argparse
import math
from pathlib import Path

from playwright.sync_api import sync_playwright


def check(url, screenshot):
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
        page.wait_for_function(f"{snapshot}?.backend === 'wasm'", timeout=120_000)
        if errors:
            raise RuntimeError("\n".join(errors))
        context.set_offline(True)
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
        if screenshot:
            page.screenshot(path=screenshot)
        print(f"Offline simulation advanced from tick {initial['tick']} to {after['tick']}")
        browser.close()
        if errors:
            raise RuntimeError("\n".join(errors))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("url")
    parser.add_argument("--screenshot", type=Path)
    args = parser.parse_args()
    check(args.url, args.screenshot)
