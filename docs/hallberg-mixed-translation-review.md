# Additional Hallberg translation grants (2026-12-30)

The full review withheld 10 modern-source Arabic translations whose original texts were not expressly public domain. Four have independently corroborated grants permitting the translation's licence elements, with original and translated rights both retained. All exact Hallberg v1 archive hashes, specific publisher colophon SHA-256, title-page author/translator/reviewer, source text digests and app-compatible NFC mark counts are preserved in `tool/hallberg_mixed_review.json` (audit SHA-256 `5a1204d8297c01668906292bed7032536fb872bf7506d085a1af08f48ff1c787`). The audit contains metadata and rights evidence, not the four text payloads. Independently verified all four staged payloads: 4,990,332 bytes, 438,891 Arabic words, 20,823 words marked, 371 strict every-letter-vowelled words.

| Publisher book | Original grant | Arabic translation | Tier |
| --- | --- | --- | --- |
| 60808479 Murphy, *Lessons for the Young Economist* | CC BY 3.0, 2010 [publisher copyright page](https://cdn.mises.org/essons_for_the_young_economist_murphy_0.pdf) | CC BY 4.0 | A |
| 69241384 Abelson, Ledeen, Lewis, *Blown to Bits* (2008) | CC BY-NC-SA 3.0 US [first edition](https://bitsbook.com/wp-content/uploads/2008/12/chapter1.pdf); same-elements later-version adaptation explicitly permitted in [section 4(b)](https://creativecommons.org/licenses/by-nc-sa/3.0/us/legalcode.en); Hindawi also states 4.0 | CC BY-NC-SA 4.0 | B |
| 79150957 Lessig, *Remix* | CC BY-NC 3.0; [author's announcement](https://archives.lessig.org/index4caa4caa.html?p=3782), colophon specifies version | CC BY-NC 4.0 | B |
| 97027908 Lessig, *Code: Version 2.0* | [CC BY-SA 2.5](https://lessig.org/product/codev2), later same-elements version expressly allowed in [section 4(b)](https://creativecommons.org/licenses/by-sa/2.5/legalcode) | CC BY-SA 4.0 | B |

Do not treat original works as re-licensed by the Hallberg dataset-level CC BY statement. The [CC adaptation FAQ](https://creativecommons.org/faq/) explains that both original and adapter licences apply. Tier B is optional, not distributed in store builds; NC downloads and use must satisfy noncommercial terms. No cover design, publisher HTML or other assets are redistributed.

Keep six held: 30475042 (Doctorow original [BY-NC-SA 1.0 section 4(b)](https://creativecommons.org/licenses/by-nc-sa/1.0/legalcode) requires the same licence, not later versions; no independent 4.0 permission), 24715864 and 80460295 (version unspecified NC), 42071582 and 91941494 (ND), 79060903 (original rights reserved). The 148 other previously held translation-grant gaps remain on hold.

`tool/hallberg_mixed.py` reopens the pinned Hallberg v1 archive and checks each exact colophon plus whole approved audit before publishing. Four eligible additional records are staged; no reader pin until exact immutable HF receipt, source byte/hash and variant-catalogue equality checks. `tool/hallberg_mixed_reader.py` materializes the separate reader and mark evidence after verification, preserving the existing Hallberg publication. Publish as part of the next consolidated corpus job rather than consume another hosted run while the Hallberg/SCTA and DCGAS writers are queued.

## Independent publication readback

The consolidated publication job independently verified the payloads but its direct main update failed branch protection. The four exact source texts are present at immutable HF revision `c6459f543b665bd194b032e5097f57e5444a57a6`. Fresh downloads from that revision match the original archived payloads byte for byte (4,990,332 bytes); exact receipt `audit/hallberg-mixed-5a1204d8297c01668906292bed7032536fb872bf7506d085a1af08f48ff1c787.json`, all four source and variant records and nested manifest objects match. Reader and NFC marks now use those pins: three Tier B editions stay excluded from store-safe assets; no new publication was needed.

Rechecked all 148 withheld PD-original translation colophons against the pinned HTML archive and previous audit. 147 licence only the design/cover under CC BY 4.0; one reserves design rights. None expressly grants the Arabic translation. [Exact colophon-digest review](benchmarks/hallberg-missing-translation-grant-review.json); no rights upgrade.
