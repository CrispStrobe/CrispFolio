# Browser OCR (Web App)

CrispFolio’s web app includes built-in **offline print OCR** powered by Tesseract.js WebAssembly running in a local browser Web Worker. Your scans stay in your browser tab — no API key, external OCR server, or local model path is required.

Browser OCR is designed for **printed pages**. Always verify historic spellings, mixed scripts, punctuation, and handwriting against the original scan. For Fraktur, manuscripts, and higher-accuracy historical print, see [Local OCR & Transcription](LOCAL_OCR.md).

---

## 1. How to Use Browser OCR

1. Open **Import** or **Batch OCR** in the web app and drop in your page images or PDF.
2. Select the **Language** matching the printed page (see the table below; choose **German Fraktur** for blackletter print).
3. Click **Run OCR**. The first run downloads the Wasm OCR runtime (~3.9 MB) and the chosen language file from the app’s own origin; subsequent pages reuse the cached worker.
4. Inspect and correct recognized lines side by side against the scan, or select an individual line box to re-recognize just that line.

Each page or line crop is scaled to at most **3,072 pixels** on its longest edge while preserving original pixel coordinates and engine confidence metadata (`0`–`1`, or `-1` when unavailable).

---

## Practice with a known transcription

[Download the practice PNG](research/ocr-practice.png) using the raw file or save the image below. It is a typeset English exercise created for this guide. It makes no claim about historical print accuracy.

![Three English lines for comparison with the transcription below](research/ocr-practice.png)

Choose English and run the local workflow above. Before correcting anything, compare the line order, punctuation and spelling against the reference.

```text
A letter from the library.
The first copy has eleven lines.
In the second, one line is lost.
```

The local Chromium test of the browser worker recovered these three lines. Recognising just the second line from its bounding box returned *The first copy has eleven lines.* Try the same comparison on a page with marginalia. Record a skipped line separately from a substitution within a line. See [native comparison](LOCAL_OCR.md#compare-two-transcriptions).

## 2. Supported Languages

| Language | Language Tag | Model |
|---|---|---|
| English | `en` *(default)* | `eng` |
| German | `de` | `deu` |
| German Fraktur | `de-Latf` or `frk` | `deu_latf` |
| Latin | `la` | `lat` |
| French | `fr` | `fra` |
| Spanish | `es` | `spa` |
| Italian | `it` | `ita` |
| Portuguese | `pt` | `por` |
| Ancient Greek | `grc` | `grc` |
| Modern Greek | `el` | `ell` |
| Arabic | `ar` | `ara` |
| Hebrew | `he` | `heb` |
| Syriac | `syr` | `syr` |
| Persian | `fa` | `fas` |

Unsupported language tags fail safely without sending the image to any remote server.

---

## 3. Developing & Testing Locally

Release builds (`./tool/build_web.sh`) bundle all browser OCR assets (~42 MiB total; loaded lazily on first use). To enable browser OCR during local development:

```sh
python3 tool/web_ocr_codecs.py app/web/ocr-codecs
```

To run the optional Playwright/Chromium smoke test against a local build:

```sh
site=build/web-ocr-test/site
python3 tool/web_ocr_codecs.py "$site/ocr-codecs"
cp app/web/ocr_browser.mjs "$site/"
touch "$site/index.html"
python3 -m http.server 49818 --bind 127.0.0.1 --directory "$site"
```

In a second terminal:

```sh
out=build/web-ocr-test/smoke
node tool/web_ocr_smoke.mjs http://127.0.0.1:49818/ "$out"
```

### Licences
Browser OCR ships **Tesseract.js 7.0.0**, **Tesseract.js Core 7.0.0**, and selected **`tessdata_fast`** models under the **Apache-2.0** licence; complete notices are packaged alongside the assets in `ocr-codecs/`.
