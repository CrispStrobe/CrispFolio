# Scripture and comparative reading parity

Reviewed 2026-12-28. This is a functional comparison, not a licence to copy
competitor text, design or implementation. Sources:
[Bible SDK](https://github.com/cameronapak/bible-sdk),
[Numa library](https://numabible.com/library/),
[Verses Across catalogue](https://versesacross.com/scriptures),
[release notes](https://versesacross.com/whats-new) and
[terms](https://versesacross.com/about).

| Capability | Existing CrispFolio | New work / gap |
| --- | --- | --- |
| Provider-independent passage API, per-use rights and credits (Bible SDK) | Catalogue and pack licences; local CLI/MCP | Usage report and local provider contract; remote providers, reporting, cache expiry and policy enforcement remain |
| Reading plans, daily study, re-reading (Numa, Verses Across) | Saved sessions, recent texts, weekly Torah portions | Edition-local plans, completion counts and estimated reading time; reminders, calendar collections and import of progress remain |
| Guided reading and original/translated comparisons | Parallel reader, interlinear and extensive lexical tools | Curated cross-tradition topic index, not claims of influence; add verified reception and more traditions |
| Chapter progress (Verses Across) | Position in volume | Section position and estimated remaining minutes, not actual completion; review under large type and touch |
| Recorded read-along, offline audio, word highlights | Text downloads and offline reading | Exact edition/recording and timestamp validation; no playback, download pipeline or aligned recordings yet |
| Inline Bible references and external embeds (Bible SDK) | Citation resolver and deep links | Audit portable, credited snippets; external widgets not yet implemented |
| Privacy and study groups (Verses Across) | Local-first, no account/analytics | Local plan progress and user-initiated export; offline-only network gate, notifications and collaboration are not implemented |

## Corpus screening

Numa advertises aggregate counts of works, notes, Bibles, lexicon records and
hymns; these are not comparable to our edition-level counts. Its library
lists nine Bible versions and three historical patristic series. Our
catalogue and SOURCES already include BSB, ASV, WEB Classic, Darby, Douay,
Geneva, KJV, Brenton and YLT families; compare exact edition, canon and
Apocrypha coverage rather than counting a family as the same edition.
Schaff's ANF/NPNF and historical Greek/Latin church fathers are already
represented. Review the Catholic Haydock commentary and Spurgeon's Psalms
commentary as priority candidates, followed by historical devotional
collections. Hymn collections (Watts, Wesley, Montgomery) need separate
review of original words, edition, any music and any recording. No audio
or hymn content acquired in this batch.

Verses Across reports 21 traditions and 1,057 books on its catalogue page.
In our checked-in catalogue the Bible, Tanakh, Mishnah, Talmuds, Quran,
Hadith and Arabic scholarly traditions are established. Greek and
Roman sources and classical philosophy are extensive. The French
Wikisource collection includes Senart's Bhagavadgītā, Langlois's Rigveda
and Julien's Laozi; EEBO includes an older English Confucius collection.
These isolated translations do not establish coverage of the original
traditions. Priority screening:
- Pali Canon and other Buddhist collections (original languages plus
  edition-level cleared translations).
- Sanskrit Vedas, Upanishads, epics, Bhagavadgītā: check each text, editor,
  version, transliteration and markings. Do not copy an unreviewed archive.
- Chinese Daoist and Confucian primary texts (classical Chinese and
  separately cleared historical translations).
- Sikh, Jain, Zoroastrian, Mandaean and Yezidi sources; review individual
  editions and avoid presenting contested corpus boundaries as universal.
- Bahá’í sources: check the official terms for each work; noncommercial
  restrictions would belong only to Tier B if redistribution is granted.
- Other traditions, including Latter-day Saint texts and Shinto, remain
  separate discovery lanes with version-specific rights and scope checks.

The screening is based on the checked-in catalogue and source docs, not an
exhaustive title-level comparison of every upstream library entry. Neither
competitor's application licence transfers rights in its content. No
competitor data, code, recordings or interface assets were imported.

## Reproduce the first batch

    dart test packages/folio_core/test/reading_parity_test.dart
    dart test packages/folio_tools/test/reading_parity_commands_test.dart
    folio usage sblgnt
    folio plan sblgnt --days=30
    folio themes creation

The reader menu opens the reading plan and thematic topic list. The existing
edition information dialog shows per-use decisions. Plan completion is
explicit, tracks repeated readings, and resets only on a deliberate new
plan: a SHA-256 mismatch prevents reusing progress for a different pack.
Daily navigation uses calendar dates locally. Export copies plan and progress
to the clipboard only when requested. Each thematic anchor is an editorial
candidate attached to a specific edition, not a machine-scored parallel or
a reviewed assertion of shared doctrine. The local provider returns actual
rows and refuses absent endpoints or excessive ranges. Audio cue validation
requires the exact recording and pack hashes and checks timestamp and local
token bounds, but does not confer recording permission.
