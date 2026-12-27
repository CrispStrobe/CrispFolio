# Browser OCR

Local recognition runs in a Tesseract.js Web Worker using WebAssembly. A scan is decoded in the tab and a PNG of the page or selected line goes to the local worker. Only fixed assets from the app origin are requested. No API key, OCR server or local model path is required. This backend is intended for print. Review handwriting, mixed scripts, punctuation, historic spellings and reading order against the scan.

## Languages

The web implementation of `ModelStore.ocrImage` takes the language tag through `recognizerPath`. Supply one code per page. Regional suffixes are accepted. Empty input and `und` select English. Unsupported languages fail without sending the image elsewhere.

| Language | Preferred tag | Model |
| --- | --- | --- |
| English | en | eng |
| German | de | deu |
| German Fraktur | de-Latf or frk | deu_latf |
| Latin | la | lat |
| French | fr | fra |
| Spanish | es | spa |
| Italian | it | ita |
| Portuguese | pt | por |
| Ancient Greek | grc | grc |
| Modern Greek | el | ell |
| Arabic | ar | ara |
| Hebrew | he | heb |
| Syriac | syr | syr |
| Persian | fa | fas |

Full pages use automatic segmentation. Supplied line boxes select single-line recognition with the previous geometry and IDs. Each page or crop is scaled to at most 3,072 pixels on its longest side for recognition. The result retains original pixel coordinates and records the runtime, data revision and language in `recognizer`. Confidence is the engine estimate on a 0–1 scale, with −1 for unknown. It does not measure transcription accuracy.

## Packaging and licenses

`tool/build_web.sh` includes the assets in release builds. For development run `python3 tool/web_ocr_codecs.py app/web/ocr-codecs` from the repository root before starting Flutter in Chrome. The staging tool checks SHA-256 digests and caches verified downloads under `build/`.

The complete set occupies about 42 MiB. The reader loads none of it at startup. The first recognition requests the runtime, one compatible LSTM core (about 3.9 MB) and the selected language. Successive jobs share a serialized worker until a language change, error or a minute of inactivity.

The build ships [Tesseract.js 7.0.0](https://www.npmjs.com/package/tesseract.js/v/7.0.0), [Tesseract.js Core 7.0.0](https://www.npmjs.com/package/tesseract.js-core/v/7.0.0) and selected [tessdata_fast models](https://github.com/tesseract-ocr/tessdata_fast/tree/87416418657359cb625c412a48b6e1d6d41c29bd), each under Apache-2.0. Their licenses and JavaScript dependency notices accompany the files under `ocr-codecs/` and its data revision directory.

## Chromium smoke test

With Node, Playwright and an existing Chromium installed, stage a minimal local site. Use an empty disposable output directory. Set `PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH` if Chromium lives outside the default Playwright store.

```sh
site=build/web-ocr-test/site
python3 tool/web_ocr_codecs.py "$site/ocr-codecs"
cp app/web/ocr_browser.mjs "$site/"
touch "$site/index.html"
python3 -m http.server 49818 --bind 127.0.0.1 --directory "$site"
```

In a second terminal run the following commands, then stop the local server.

```sh
out=build/web-ocr-test/smoke
node tool/web_ocr_smoke.mjs http://127.0.0.1:49818/ "$out"
python3 tool/ocr_benchmark.py "$out/refs" "$out/browser" --output "$out/results.json"
```

The test renders English, Arabic, Latin, Ancient Greek and Hebrew, recognizes each page and its first line, and checks geometry, worker reuse, local requests and model metadata. Inspect the [benchmark](OCR_BENCHMARK.md) for per-script transcription differences. Installed fonts affect rendering. Correct recognition of clean samples gives no assurance of accuracy on a specific historical witness.
