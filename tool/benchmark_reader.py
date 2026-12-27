"""Measure a cold al-Munqidh visit in an installed Chromium. Requires Playwright."""
import argparse
import json
import os
import re
import time

from playwright.sync_api import sync_playwright


def measure(browser, url, mobile):
    page = browser.new_page(viewport=({"width": 390, "height": 844} if mobile else
                                      {"width": 1365, "height": 1050}),
                            is_mobile=mobile, has_touch=mobile)
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.set_default_timeout(60000)

    def button(name):
        return page.get_by_role("button", name=re.compile(name)).first

    def tap(element):
        element.wait_for(state="visible")
        page.wait_for_timeout(500)
        box = element.bounding_box()
        start = time.monotonic()
        target = page.touchscreen.tap if mobile else page.mouse.click
        target(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
        return start

    def elapsed(start):
        return round((time.monotonic() - start) * 1000)

    start = time.monotonic()
    page.goto(url.rstrip("/") + "/#/read/munqidh,munqidh-en-machine/1.1")
    button("Enable accessibility").evaluate("el=>el.click()")
    download = button("Download al-Munqidh")
    download.wait_for(state="visible")
    result = {"mobile": mobile, "cold_ms": elapsed(start)}
    start = tap(download)
    button("Display").wait_for(state="visible")
    result["open_ms"] = elapsed(start)
    if not mobile:
        page.wait_for_timeout(1200)
        start = time.monotonic()
        page.mouse.click(403, 194)
        readings = button("CAMeL Morph readings")
        readings.wait_for(state="visible")
        result["details_ms"] = elapsed(start)
        start = tap(readings)
        choose = button("Choose this reading")
        choose.wait_for(state="visible")
        result["choices_ms"] = elapsed(start)
        start = tap(choose)
        page.wait_for_function("""async () => new Promise((ok, fail) => {
          const open = indexedDB.open('crispfolio');
          open.onerror = fail;
          open.onsuccess = () => {
            const db = open.result;
            const req = db.transaction('files').objectStore('files').get('choices.json');
            req.onerror = fail;
            req.onsuccess = () => {
              const text = new TextDecoder().decode(req.result);
              db.close();
              ok(text.includes('munqidh') && text.includes('النُّبُوَّةِ'));
            };
          };
        })""", polling=100)
        result["save_ms"] = elapsed(start)
    result["js_heap_bytes"] = page.evaluate("performance.memory?.usedJSHeapSize")
    result["wasm"] = page.evaluate("""performance.getEntriesByType('resource')
      .some(r => r.name.includes('main.dart.wasm'))""")
    page.context.close()
    if errors:
        raise RuntimeError(errors)
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("url")
    args = parser.parse_args()
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=os.getenv("PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH") or
                                     pw.chromium.executable_path, args=["--enable-unsafe-swiftshader"])
        for mobile in (False, True):
            print(json.dumps(measure(browser, args.url, mobile)), flush=True)
        browser.close()
