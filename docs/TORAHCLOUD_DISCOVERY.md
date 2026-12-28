# TorahCloud discovery / independent Judaica acquisition

Reviewed 2026-12-28. [TorahCloud Books](https://torahcloud.org/books) is a discovery source, not a bulk text source. The 81 entries comprise 69 individually named works and 12 Mishnah/Bavli orders. The [license and terms](https://torahcloud.org/license) (2026-12-21) explicitly distinguish classical public-domain material, third-party editions under their original terms, and TorahCloud-created CC BY-NC-SA 4.0 translations, repairs, structural alignments and catalogue layers. Its terms prohibit scraping bundled assets and model training on TorahCloud content. Its application and branding are reserved. No TorahCloud payload, translation, alignment, catalogue API or software was downloaded or incorporated.

## Results and rights

[Coverage](../tool/torahcloud_coverage.json) reconciles all 81 entries by title and the existing reader registries. It is not a completion claim: 47 entries have at least one newly verified independent candidate edition (including translations); nine have an existing reader/HF candidate without a new verified file; nine are unresolved; four have ambiguous identity; twelve are separately inventoried orders. The reader registers 63 Mishnah and 37 Bavli tractates, but Mishnah rows lack a verified licence field and these counts are not verified coverage of every chapter/daf.

[Exact edition registry](../tool/torahcloud_editions.json) contains 71 independently downloaded and checked Sefaria JSON editions (102,217,208 bytes): 61 Tier A (32 Hebrew, 26 English, one German, one French, one Arabic) and ten Tier B (Hebrew). The source export title, edition, licence, language, live version API, exact payload sizes/digests, original link and source notes are recorded. The Sefaria version metadata can differ from historical registries; we rejected changed or ambiguous rights rather than assuming old permissions. The six Rabbah Hebrew Torat Emet editions are NC; the matching independent 2022 Sefaria English translations are CC BY. Modern Maharal annotation editions were withheld even when a PD label appeared. Editions already in HF by source URL or digest were not added.

The original source JSON is unchanged. Individual versions may be incomplete, measure a volume or excerpt, have empty segments, or be recensions with nonmatching structure. Counts measure source segments and Hebrew-script marks, not independently verified completeness, correct pointing or alignment. Keep translations separate from classical Hebrew/Arabic training gold. The CC BY/Sefaria edition credits include upstream version notes where provided. The optional Tier B collection retains NC/SA restrictions and is excluded from store distribution. Under no circumstances conflate these independently obtained editions with TorahCloud's translations.

## Priority gains

- Medieval philosophy: *Kuzari* Hirschfeld (1905), Ibn Tibbon Hebrew edition (SA), modern Arabic translation (CC BY); *Guide* Munk French (1856); *Sefer HaIkkarim* Hebrew and JPS English; *Duties of the Heart* Hebrew editions and Hyamson/Sebag English; Akeidat Yitzchak and Ran English. These are translation editions, not aligned gold.
- Classical Midrash: named English translations of six Rabbah works; Hebrew and English Tanchuma, Sifrei, Seder Olam and Avot DeRabbi Natan; English Pirkei DeRabbi Eliezer.
- Mysticism, Hasidism and Musar: three independent Hebrew parts of Shelah plus Munk English; Bnei Yissaschar, Keter Shem Tov, Me'or Einayim, Noam Elimelekh, Sippurei Maasiyot, both Megalleh Amukkot titles, Nachal Kedumim, and other works. Distinguish the sermons and laws of Ben Ish Hai. 
- Netivot Olam and Tiferet Yisrael use independent editions without assuming rights to modern Hartman annotations.
- Unresolved: Kuntres HaHitpa'alut, Derech Mitzvotecha, Chomat Anakh, Yalkut Reuveni, Paaneach Raza, Panim Yafot, Netzach Yisrael, Parashat Derakhim and Siftei Kohen; resolve author of homonymous Sha'arei Orah, Torat Chaim, Aderet Eliyahu and Menorat HaMaor. Locate a properly cleared original for each. Check the six rejected/duplicate exact candidates in the edition registry.

## Verify / publish

Version-specific source checks and merge collision tests run locally with:
```sh
python -m unittest discover -s tool -p test_torahcloud_discovery.py
python tool/audit_torahcloud_discovery.py
python tool/mirror_torahcloud_discovery.py --output /tmp/judaica
```

A single branch-scoped free GitHub Actions job downloads, checks and publishes against the current HF parent (no force), verifies every payload and catalogue receipt at the resulting revision, and generates the two reader row files from the exact registry digest and immutable HF receipt. The reader catalogue must remain empty for this collection until that receipt exists. Dart support for multilingual independent JSON reads the original Sefaria section structure and verifies the exact revision and digest; no other JSON importer language contract is widened. The focused Dart tests passed (4/4) using a locally installed official SDK and hash-checked lockfile dependencies. All 71 exact payloads also opened in the real Dart importer, producing 77,811 readable passages with zero failures; a local-only fixture receipt produced 61 Tier A / 10 Tier B rows with correct store-safety. Reproduce the pack check with `dart run tool/verify_torahcloud_packs.dart tool/torahcloud_editions.json PAYLOAD_DIRECTORY`. The fixture receipt was not published. See [the tractate and alignment follow-up](TORAHCLOUD_FOLLOWUP.md). The branch was reviewed and merged after verified publication; see the consolidated receipt below.

Continue TC-01–08 in PLAN.md: edition completeness and reading on installed packs, full rights check per Mishnah/Bavli tractate, remaining source discovery, independently reviewed alignments and optional calendar/navigation checks.

The TC-05/06 follow-up added 253 verified tractate exports to the initial 71. The consolidated publication registry now contains 324 files across the two tiers; consult [the follow-up](TORAHCLOUD_FOLLOWUP.md) for counts, exact-source licensing, rejects, reference checks and the separate Kaufmann source rights conflict. The publication receipt remains the gate for reader rows.

**Published:** [verified HF revision](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/ddcf663e4f587f1bc68b7afded43efefb72e6622), 324 files (271 A / 53 B). Reader rows are pinned to this revision and PR #182 is merged. Unresolved works and semantic alignments remain separate follow-up work.
