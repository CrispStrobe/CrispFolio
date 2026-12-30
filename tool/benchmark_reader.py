"""Measure a cold al-Munqidh visit in an installed Chromium. Requires Playwright."""
import argparse
import json
import os
import re
import time
import sys

from playwright.sync_api import sync_playwright


def measure(browser, url, mobile, *, commit=None, lookup_only=False, arabic_syntax=False):
    context = browser.new_context(locale="en-US", service_workers="block",
                                  viewport=({"width": 390, "height": 844} if mobile else
                                            {"width": 1365, "height": 1050}),
                                  is_mobile=mobile, has_touch=mobile)
    page = context.new_page()
    try:
        return measure_page(page, url, mobile, commit, lookup_only, arabic_syntax)
    except Exception:
        if not page.is_closed():
            print(page.locator("body").aria_snapshot()[:3500], file=sys.stderr, flush=True)
        raise
    finally:
        context.close()


def measure_page(page, url, mobile, commit, lookup_only, arabic_syntax=False):
    errors = []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("requestfailed", lambda r: print("Failed", r.url.split("?")[0][:160], r.failure, file=sys.stderr))
    page.on("response", lambda r: print(r.status, r.url.split("?")[0][:160], file=sys.stderr)
            if r.status >= 400 else None)
    page.set_default_timeout(30000)

    def button(name):
        return page.get_by_role("button", name=re.compile(name)).first

    def tap(element):
        element.wait_for(state="visible")
        element.scroll_into_view_if_needed()
        page.wait_for_timeout(500)
        box = element.bounding_box()
        start = time.monotonic()
        target = page.touchscreen.tap if mobile else page.mouse.click
        target(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
        return start

    def elapsed(start):
        return round((time.monotonic() - start) * 1000)

    # Ignore Quranic annotations and vowels, while requiring the actual word.
    marks = r"[\u0610-\u061a\u064b-\u065f\u0670\u06d6-\u06ed]*"
    word = button(marks.join("تلقينات" if arabic_syntax else "النبوة"))
    section = "1.8" if arabic_syntax else "1.1"
    page.add_init_script("performance.setResourceTimingBufferSize(2000)")
    start = time.monotonic()
    page.goto(url.rstrip("/") + f"/#/read/munqidh,munqidh-en-machine/{section}")
    page.wait_for_function("document.querySelector('flt-semantics-placeholder,flt-semantics') !== null")
    page.evaluate("document.querySelector('flt-semantics-placeholder')?.click()")
    download = button("Download al-Munqidh")
    download.wait_for(state="visible")
    result = {"mobile": mobile, "cold_ms": elapsed(start)}
    # Snapshot before downloading any book. Worker and renderer files do not
    # identify the application entry point.
    # Count collection modules separately to detect eager catalogue loads.
    modules = r"""() => {
      const loaded = performance.getEntriesByType('resource').filter(r =>
        /\/main\.dart(?:_module\d+\.wasm|\.js_\d+\.part\.js)$/.test(new URL(r.name).pathname));
      return {requests: loaded.length, encoded_bytes: loaded.reduce((n,r) => n + r.encodedBodySize, 0)};
    }"""
    result["startup"] = page.evaluate("""() => {
      const all = performance.getEntriesByType('resource');
      const fonts = all.filter(r => ['ttf', 'otf', 'woff2'].includes(new URL(r.name).pathname.split('.').pop()));
      const files = all.filter(r => ['main.dart.wasm','main.dart.js','main.dart.mjs',
        'flutter_bootstrap.js','skwasm.wasm','skwasm_heavy.wasm','canvaskit.wasm']
        .includes(new URL(r.name).pathname.split('/').pop()));
      return {
        navigation_ms: Math.round(performance.getEntriesByType('navigation')[0].responseEnd),
        requests: all.length,
        language_files: all.filter(r => ['ui-de.json','ui-fr.json'].includes(new URL(r.name).pathname.split('/').pop())).length,
        encoded_bytes: all.reduce((n,r) => n + r.encodedBodySize, 0),
        fonts: {requests: fonts.length, encoded_bytes: fonts.reduce((n,r) => n + r.encodedBodySize, 0),
          script_faces: fonts.filter(r => /NotoSans(?:Coptic-Regular|Syriac|Thai)[.]ttf$/.test(new URL(r.name).pathname)).length,
          italic: fonts.some(r => new URL(r.name).pathname.endsWith('/GentiumPlus-Italic.ttf'))},
        files: files.map(r => ({file: new URL(r.name).pathname.split('/').pop(),
          start_ms: Math.round(r.startTime), end_ms: Math.round(r.responseEnd),
          bytes: r.encodedBodySize, via: r.initiatorType})),
      };
    }""")
    result["startup"]["deferred"] = page.evaluate(modules)
    start = tap(download)
    button("Details of " + re.escape(section) + "$").wait_for(state="visible")
    result["open_ms"] = elapsed(start)
    # A parallel edition opens in columns on wide screens and lines on narrow
    # screens. Individual word actions exist only in the interlinear view.
    view = button("Reading view")
    if "Word by word" not in view.aria_snapshot():
        tap(view)
        choice = page.get_by_role("menuitem", name=re.compile("Word by word")).first
        start = tap(choice)
        word.wait_for(state="visible")
        result["interlinear_ms"] = elapsed(start)
    else:
        word.wait_for(state="visible")
    start = tap(word)
    # A separate information button makes the expandable analysis a
    # labelled group. Earlier builds exposed the whole tile as a button.
    label = re.compile(r"^CAMeL Morph readings")
    readings = page.get_by_role("group", name=label).or_(
        page.get_by_role("button", name=label)
    ).first
    readings.wait_for(state="visible")
    result["details_ms"] = elapsed(start)
    result["deferred_through_lookup"] = page.evaluate(modules)
    if arabic_syntax:
        # Use the reader's model installer and the same panel opened by a word tap.
        start = tap(button("Download CrispNLP.*Arabic.*predict syntax"))
        button("Hide predicted syntax").wait_for(state="visible", timeout=90000)
        result["analysis_ms"] = elapsed(start)
        tap(button("^Syntax"))
        page.wait_for_function("""() => {
          const content = document.body.innerText + Array.from(document.querySelectorAll('[aria-label]'),
            n => n.getAttribute('aria-label')).join(' ');
          return content.includes('1. تلقينات') && content.includes('3. وفي') && content.toLowerCase().includes('noun');
        }""")
        result["arabic_syntax"] = section
    elif not mobile and not lookup_only:
        start = tap(readings)
        choose = button("Choose this reading")
        choose.wait_for(state="visible")
        result["choices_ms"] = elapsed(start)
        start = tap(choose)
        # Await the resolved IndexedDB read on each attempt. A Promise is
        # truthy even when the transaction ultimately finds no choice yet.
        deadline = time.monotonic() + 30
        while not page.evaluate("""() => new Promise((ok, fail) => {
          const open = indexedDB.open('crispfolio');
          open.onerror = () => fail(open.error);
          open.onsuccess = () => {
            const db = open.result;
            const req = db.transaction('files').objectStore('files').get('choices.json');
            db.close();
            req.onerror = () => fail(req.error);
            req.onsuccess = () => {
              try {
                const choices = req.result ? JSON.parse(new TextDecoder().decode(req.result)) : {};
                ok(choices.munqidh?.some(row => row[3].normalize() === 'النُّبُوَّةِ'.normalize()) ?? false);
              } catch (error) { fail(error); }
            };
          };
        })"""):
            if time.monotonic() >= deadline:
                raise TimeoutError("The chosen al-Munqidh reading was not saved")
            page.wait_for_timeout(100)
        result["save_ms"] = elapsed(start)
    result["js_heap_bytes"] = page.evaluate("performance.memory?.usedJSHeapSize")
    # Do not mistake a fetched worker, renderer or failed Wasm load for the app.
    result["entrypoints"] = page.evaluate("""performance.getEntriesByType('resource')
      .filter(r => ['main.dart.wasm','main.dart.js'].includes(new URL(r.name).pathname.split('/').pop())
        && r.responseStatus === 200)
      .map(r => ({file: new URL(r.name).pathname.split('/').pop(), bytes: r.encodedBodySize}))""")
    files = {r["file"] for r in result["entrypoints"]}
    result["wasm"] = True if files == {"main.dart.wasm"} else False if files == {"main.dart.js"} else None
    result["commit"] = page.evaluate("""async () =>
      (await (await fetch('version.json', {cache:'no-store'})).json()).commit""")
    if commit and result["commit"] != commit:
        raise RuntimeError(f"Expected {commit}, reached {result['commit']}")
    if errors:
        raise RuntimeError(errors)
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("url")
    parser.add_argument("--commit")
    parser.add_argument("--lookup-only", action="store_true", help="Stop before editing a reading")
    parser.add_argument("--arabic-syntax", action="store_true",
                        help="Exercise passage 1.8 and download its Arabic model in disposable profiles")
    args = parser.parse_args()
    with sync_playwright() as pw:
        browser = pw.chromium.launch(executable_path=os.getenv("PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH") or
                                     pw.chromium.executable_path, args=["--enable-unsafe-swiftshader"])
        failures = []
        for mobile in (False, True):
            try:
                result = measure(browser, args.url, mobile, commit=args.commit, lookup_only=args.lookup_only,
                                 arabic_syntax=args.arabic_syntax)
                print(json.dumps(result), flush=True)
            except Exception as error:
                failures.append(f"mobile={mobile}: {error}")
        browser.close()
        if failures:
            raise SystemExit("\n".join(failures))
