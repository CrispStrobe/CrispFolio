# Experimental Dux reading maps

These maps record decisions for four Latin print OCR packs at the dataset revision in boundaries.json. The original packs and catalogue stay unchanged. These are machine-generated reading aids. Use the original lines for citations, scans, annotations and editorial work.

For each witness, verify the SHA-256 of the compressed pack before use. The boundaries string contains one lowercase ASCII character per passage in original pack order. Hash the ASCII string without a newline to verify boundaries_sha256. Trim each passage as in Dart String.trim. Apply its code before appending that passage.

| Code | Operation |
| --- | --- |
| b | Start a new reading block |
| s | Add one space |
| i | Append with no separator |
| h, d | Remove the last hyphen or division sign from the preceding line and append with no separator |

Reproduce with [the pinned benchmark](https://github.com/CrispStrobe/CrispFolio/blob/b6cde9ad7f314d2a3c8ce85b108c16adc26e0fc9/tool/benchmark_dux_reading.dart). The [pilot notes](https://github.com/CrispStrobe/CrispFolio/blob/b6cde9ad7f314d2a3c8ce85b108c16adc26e0fc9/docs/LATIN_READING.md) give the method and limitations. The app computes the companion locally. The map permits independent reconstruction without running morphology.

| Copy | Joins recovered on shared page (28 splits) | Synthetic unmarked | Synthetic hyphen | Internal spaces merged |
| --- | ---: | ---: | ---: | ---: |
| Bamberg | 23 | 8043/9431 | 9218/9431 | 10/29456 |
| Munich | 22 | 8025/9351 | 9151/9351 | 9/29238 |
| Regensburg | 21 | 7791/9227 | 9016/9227 | 11/29034 |
| Paris | 3 | 3171/8127 | 5496/8127 | 4/20762 |

The real page was used in development. Paris is a provisional match with substantial OCR noise. Synthetic splits use lowercase OCR words with 5–20 letters, split at their midpoint in every fifth line held out from frequency counts. Existing spaces can include recognition errors. These measurements do not establish precision on independent pages. No source text is included in this directory.
