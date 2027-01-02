# Otzar exact grants and Malbim lexical witnesses

Discovery inventory: 695 title gaps without an active or reserved exact
Sefaria source path at the new snapshot (not a claim that no independent
alternate exists). 326 titles / 630 exact metadata records were checked,
of which 350 had a candidate grant, 244 were unreleased or uncleared,
26 ambiguous/missing, and 10 had explicit OCR/machine-origin metadata.
The [gap-review receipt](../tool/otzar_licensed_gap_review.json) records
the aggregate and 62 blocked Mechon Mamre variants. Mechon Mamre explicitly
reserves redistribution rights at https://mechon-mamre.org/copy.htm;
a conflicting Sefaria public-domain label is not sufficient. No exact
active HF provenance was found for these blocked variants. Modern
annotated PD-labelled Maharal editions and questionable Kook editorial
rights remain held, as do the existing Torat Emet and Friedberg holds.

## 77 published exact editions

- **57 Tier A**: two Hebrew historical public-domain editions, 55 substantial
  CC0 community English witnesses.
- **20 Tier B**: eight explicitly CC BY-NC named Hebrew editions and twelve
  independently extracted direct Hebrew Wikisource CC BY-SA 4.0 witnesses.
- 65 exact Sefaria versions were selected after source identity, author,
  version-level live/export grant and duplicate checks. Community translations
  require >=1,500 English words and >=25 nonempty source segments, with
  explicit machine/placeholder markers held. The Abarbanel on Jeremiah
  English witness explicitly identified machine translation and was excluded.
  The translations are not presented as complete, scholarly or independently
  proofread; surviving fragments retain native addresses and empty slots.
- Original Hebrew examples: Meiri on Psalms (1936), Kaf HaChayim on Yoreh De'ah,
  Ben Porat Yosef, Likutei Halakhot, Mekhilta DeRabbi Yishmael, Mishpetei Uziel,
  Ohr LaShamayim, Reshit Chokhmah, and the two Kehot Shulchan Arukh HaRav
  versions. Tier B is not an app-store-safe permissive redistribution grant.

## Malbim

Twelve works (Amos, Habakkuk, Haggai, Hosea, Joel, Malachi, Micah, Nahum,
Obadiah, Zephaniah, Proverbs and Job) contain 1,590 text-bearing explicit
lexical verse headings across 122 actual chapter pages. The one additional
Job 42:14 lexical heading contains no Hebrew text and is withheld. Only the
specific Beur Hamilot headings were extracted. The explicit chapter.verse
keys match the actual MACULA WLC base verse inventory, with zero out-of-range
addresses. The source URL, oldids, contributor history, selection,
normalization digest and credit are retained. The source commentary text
is separate from modern editorial indices, verse text and main commentary.
No historical-author PD inference for other digital versions; the direct
Wikisource witness remains CC BY-SA. See
[Malbim audit](../tool/otzar_malbim_audit.json).

The [combined edition registry](../tool/otzar_licensed_editions.json)
is a publication input, not a readback receipt. All 77 passed local Dart reader-pack conversion: 64,732 passages (58,458 Hebrew and 6,274 English), 56,308,380 bytes, 4,619,970 Hebrew-script words and 867,424 English community-translation words. The single leased workflow must recheck the actual reader counts from a complete successful Dart pack log, publish the exact bytes, and record a verified immutable receipt.
The source-address proof is structural rather than semantic or word alignment.

## Publication and independent readback

HF dataset revision [`97f6a4a75ffc3215b1d1a603a9dec74d0797b556`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/97f6a4a75ffc3215b1d1a603a9dec74d0797b556), registry SHA-256 `28a56e497a03756827cef7b848d3ab552baf040cf9801bbccf70038ffbc7d34c`, [successful single publication workflow](https://github.com/CrispStrobe/CrispFolio/actions/runs/52702245679). Independent download verified all 77 payloads (56,308,380 bytes), six metadata files, exact rights and source structure, and all 17 previous rights holds. The immutable [revision receipt](../tool/otzar_licensed_revision.json) activates 77 reader entries; the [verse-address audit](../tool/otzar_bible_links.json) now includes all 1,590 verified lexical entries and retains earlier abstentions. In total 42 editions have 30,560 matched source segments. No inferred semantic alignment is claimed.

Next: investigate direct Hebrew Wikisource Tosefta Vilna chapter inventory
and Meiri's explicitly incomplete historical chapter collection, with
edition-specific provenance and no assumption that all tractates exist.
