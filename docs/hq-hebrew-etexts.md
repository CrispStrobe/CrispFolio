# HQ-HE: Hebrew and Aramaic edited e-texts

Complementing HQ-AR, 14 additional Sefaria historical text editions were acquired and checked locally. Each exact export edition was checked against the live Sefaria version API and the pinned HeOCR/htext rights registry. All 14 version labels state Public Domain or PD. The actual current JSON SHA-256 and size are recorded; four exports have changed since the older registry snapshot and are explicitly repinned after matching version title, language and licence. These are digital text editions, not PDF scans or raw OCR. Source transcription quality has not been independently proofread line by line.

- Maimonides, *Sefer HaMitzvot* (Warsaw 1883), and Naḥmanides' critical objections.
- *Sefer Yetzirah* (Warsaw 1884, Gra version) and the editions of the commentaries attributed to Saadia, Naḥmanides and Ra'avad (Joseph ben Shalom Ashkenazi per the source registry).
- *Sefer HaBahir*.
- Five medieval commentaries on Maimonides' *Guide for the Perplexed*: Efodi (Isaac ben Moses ha-Levi), **Asher** Crescas (not Ḥasdai), Isaac Abarbanel, Shem Tov ibn Joseph ibn Shem Tov (Warsaw 1872), and Moses Narboni (Vienna 1852).
- *Zohar Chadash* and *Tikkunei Zohar* (predominantly Aramaic, with Hebrew sections; stored as `arc` in CrispFolio while preserving the original Sefaria `he` export metadata).

The 14 files comprise 13,240,320 bytes and 1,139,904 Hebrew-script word tokens, 332,371 with at least one niqqud mark. Almost all marked tokens are from the two Aramaic-heavy Zohar editions (332,345). Do not mix the Aramaic into a Hebrew-only training/test split. Mark presence is not a full-pointing correctness score.

The importer handles both nested arrays and named section dictionaries without rewriting the original JSON. The app's Sefaria importer already handles these two shapes. The publication operation uses an exact HF parent revision, rejects immutable path/edition collisions and verifies all catalogue files and payloads at the resulting revision.

```sh
python -m unittest discover -s tool -p test_hq_hebrew.py
python tool/mirror_hq_hebrew.py --output /tmp/hq-hebrew
# After other active HF publishers finish, using the existing authorized write secret:
python tool/mirror_hq_hebrew.py --output /tmp/hq-hebrew --publish
```

This lane is deliberately staged without an additional automatic CI run while the HQ-AR and historical corpus jobs are queued/running. Promote only after a successful rights/byte-verified upload, then ensure the app pin and catalogue generator retain both collections. The next targeted search should include additional Ibn Tibbon translations and Steinschneider's nineteenth-century editions, with version-level permissive terms. 
