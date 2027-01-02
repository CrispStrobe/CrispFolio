"""Opt-in browser checks for TRY_IT.md and the practice image in WEB_OCR.md."""
import argparse
import base64
import os
from pathlib import Path
import re
import time

from playwright.sync_api import sync_playwright

DOCS = Path(__file__).resolve().parents[1] / "docs"


def wait_for(page, *parts, timeout=180):
    end = time.monotonic() + timeout
    while time.monotonic() < end:
        state = page.locator("body").aria_snapshot()
        if all(part in state for part in parts):
            return state
        page.wait_for_timeout(500)
    raise AssertionError(f"Missing {parts} at {page.url}\n{state[:2400]}")


def tap(page, pattern, role="button"):
    page.get_by_role(role, name=re.compile(pattern)).first.click(force=True)
    page.wait_for_timeout(650)  # Flutter menu transitions


def enter(page, label, value):
    page.get_by_role("textbox", name=re.compile(label)).first.click(force=True)
    page.keyboard.press("Control+a")
    page.keyboard.insert_text(value)
    page.wait_for_timeout(600)


def greek(page):
    enter(page, "Filter library", "sblgnt")
    wait_for(page, "MACULA Greek morphology")
    tap(page, "^Download Novum Testamentum Graece")
    wait_for(page, "Βίβλος", timeout=420)
    tap(page, "^Search$", "tab")
    enter(page, "Search in all", "lemma:λόγος")
    tap(page, "^Search( Search)?$")
    tap(page, "^All 318 passages$")
    wait_for(page, "318 passages, 330 times", "Matthew 5:32", "λόγου", "Matthew 5:37", "ὁ λόγος")
    enter(page, "^Search$", "text=λόγος")
    tap(page, "^Search( Search)?$")
    state = wait_for(page, "64 passages, 67 times", "Matthew 5:37", "ὁ λόγος")
    if "Matthew 5:32" in state:
        raise AssertionError("Unexpected exact match at Matthew 5:32")
    print("SBLGNT lemma and spelling passed", flush=True)


def arabic(page):
    tap(page, "^Open files")
    with page.expect_file_chooser() as picker:
        tap(page, "^Choose files")
    picker.value.set_files(DOCS / "research/arabic-reading.txt")
    tap(page, "^Language As")
    tap(page, "^Arabic$", "menuitem")
    tap(page, "^Add to my texts")
    formula = "بسم الله الرحمن الرحيم"
    wait_for(page, formula, "الغرض من الرسالة")
    page.wait_for_timeout(1500)
    line = page.get_by_text(formula, exact=True).first
    def blue_signs():
        crop = base64.b64encode(line.screenshot()).decode()
        return page.evaluate("""async data => {
          const image = new Image();
          image.src = 'data:image/png;base64,' + data;
          await image.decode();
          const canvas = document.createElement('canvas');
          canvas.width = image.width;
          canvas.height = image.height;
          const ctx = canvas.getContext('2d');
          ctx.drawImage(image, 0, 0);
          const pixels = ctx.getImageData(0, 0, image.width, image.height).data;
          return pixels.some((v, i) => i % 4 === 2 && v - pixels[i-2] > 100);
        }""", crop)

    if blue_signs():
        raise AssertionError("Unexpected blue marks before enabling the font")
    tap(page, "Options Display")
    tap(page, "^Classical prose vowels", "menuitem")
    wait_for(page, formula)
    for _ in range(60):
        if blue_signs():
            break
        page.wait_for_timeout(500)
    else:
        raise AssertionError("No blue vowels on the sample")
    tap(page, "Options Display")
    tap(page, "^Chosen Classical prose vowels", "menuitem")
    wait_for(page, formula)
    page.wait_for_timeout(900)
    if blue_signs():
        raise AssertionError("Font marks still present")
    # Flutter exposes the entire line as a single semantics node. Verify the
    # actual selected word before proceeding with the model download.
    box = line.bounding_box()
    page.mouse.click(box["x"] + box["width"] - 110, box["y"] + 23)
    wait_for(page, 'group "الرحمن', "CrispNLP v3 continued training (Arabic)")
    tap(page, "^Download CrispNLP.*Syntax")
    wait_for(page, "3. الرحمن noun complement → 4. الرحيم")
    page.get_by_role("button", name="Syntax", exact=True).last.click(force=True)
    wait_for(page, "4. الرحيم noun complement → 2. الله")
    print("Arabic display and dependency checks passed", flush=True)


def ocr(page):
    data = base64.b64encode((DOCS / "research/ocr-practice.png").read_bytes()).decode()
    expected = (DOCS / "WEB_OCR.md").read_text(encoding="utf-8").split("```text\n")[1].split("\n```")[0].splitlines()
    lines, crop = page.evaluate("""async data => {
  const {ocrImage} = await import('./ocr_browser.mjs');
  const bytes = Uint8Array.from(atob(data), c => c.charCodeAt(0));
  const result = JSON.parse(await ocrImage(bytes, 'eng', '[]'));
  const crop = JSON.parse(await ocrImage(bytes, 'eng', JSON.stringify([result.lines[1]])));
  return [result.lines.map(l => l.text), crop.lines[0].text];
}""", data)
    if lines != expected or crop != expected[1]:
        raise AssertionError((lines, crop))
    print("English page and line recognition passed", flush=True)


def run(browser, url, exercise):
    page = browser.new_page(locale="en-US", service_workers="block",
                            viewport={"width": 1500, "height": 1000})
    try:
        page.set_default_timeout(90000)
        page.goto(url)
        page.wait_for_function("document.querySelector('flt-semantics-placeholder,flt-semantics') !== null")
        page.evaluate("document.querySelector('flt-semantics-placeholder')?.click()")
        wait_for(page, "Filter library or search sources")
        exercise(page)
    finally:
        page.context.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--url", default="https://crispstrobe.github.io/CrispFolio/")
    parser.add_argument("--only", choices=["arabic", "greek", "ocr"])
    args = parser.parse_args()
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=os.getenv("PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH"))
        for exercise in (arabic, greek, ocr):
            if args.only in (None, exercise.__name__):
                run(browser, args.url, exercise)
        browser.close()
