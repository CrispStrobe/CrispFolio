# Qaṭr al-nadā: direct Arabic grammar e-text

The 14th-century grammatical matn by Ibn Hišām al-Anṣārī at [Arabic Wikisource revision 498519](https://ar.wikisource.org/w/index.php?oldid=498519) is a direct electronic text. It is not a new OCR conversion. The underlying print edition and vocalization editor are unspecified, so it is a partial-pointing reading witness rather than verified gold. The CC BY-SA 4.0 contribution licence and revision history are retained. The work is Tier B (separately downloadable, not store-eligible, not a commercial training candidate).

The original page includes the title, author identification and closing colophon. Conversion removes only reviewed heading, category and line-break layout. We compared the 3,940 Arabic tokens with the exact rendered revision; all token sequences, including supplied marks, matched. Of these words, 1,842 have a supplied mark (46.75%) and 1,586 a final mark (40.25%). No marks are added.

The original wikitext, contributor history, immutable revision, coverage and checksums are recorded by `tool/mirror_wikisource_prose.py`. Use the source as partial-label evaluation/prose reading, not a fully diacritized grammar reference.

The [single publication workflow](https://github.com/CrispStrobe/CrispFolio/actions/runs/52240813754) passed. The CSV, original wikitext, attribution, licence, audit and manifest entry were independently downloaded and byte-verified at [HF revision 52fef5e](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/52fef5e5ec67f31a401229d82f7cba8b19935eab). The reader pins that revision and the CSV SHA-256.

Other leads checked:
- *Mukhtaṣar Ḫalīl* and Brill's 1275 AH *Matn Abī Šuǧāʿ* have scan files but the queried Wikisource index pages are missing. Defer rather than generate OCR.
- Ibn al-Qayyim's *Madāriǧ al-sālikīn*: the first two standalone Wikisource parts have markedly different pointing density (about 46% and 5%), mixed pagination and unspecified editions. Defer until edition/source boundaries are clear.
- Digital Rāwī's Calcutta II *Nights* is promising for reader comparison, but the platform says editions use LLMs, volume 1 is under review and projects are not yet publicly open for download. Do not treat its marks as independent gold or acquire without explicit redistribution rights.
