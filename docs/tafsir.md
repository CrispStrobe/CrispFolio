# Reading Arabic tafsīr

In Collections, choose **Arabic tafsīr** for verse-indexed texts or **Qurʾānic studies** for the accompanying books. Download a selection and open **Compare tafsīr** in the reader menu of a Qurʾān or commentary. Search the installed editions by author, century or subject. Select several titles to compare their passages. On wider screens they appear in two columns. Tap a source range to read it in context.

A source heading such as 2.1–5 remains a single passage. Each verse in the range finds it. A heading gives a reference, without implying that the author discusses each verse individually. OpenITI commentaries can lack paratext and pagination even when their headings span all 6,236 verses. Text outside the verse index uses sequential paragraph numbers except for the sura introductions (sura number) and Fawāʾid (source page).

In comparison, bold marks braced or ornamented spans, italics mark delimited notes and underlining flags a few common reporting verbs. The delimiters can also contain editorial material. Unmarked quotations, transmission chains, commentary and notes may remain interleaved. The seven thematic Bible links are editorial reading suggestions. They imply no historical dependence.

## Sources and limits

- [Tafsir Center for Quranic Studies](https://tafsir.net) supplies the [database](https://huggingface.co/datasets/tafsircenter/tafsir-mcp-data/tree/dbbfa77518a724a10e72d8d7fd48d2d36a50fa9e) under CC BY 4.0. The archive keeps ordered query results and the database digest. It omits seven markup-only al-Ṭabarī entries and four apparently clipped al-Baġawī entries from the reader. Variant readings omit Q 43:20 and 50:35 because of missing and repeated word keys. Recitation and orthography omit empty and placeholder notes while retaining word positions.
- [OpenITI](https://github.com/OpenITI/RELEASE) supplies 34 individual Arabic witnesses under CC BY-NC-SA 4.0. These require noncommercial use and share alike. They are optional downloads outside store builds. See each source URL and original file for its edition. Kāšānī is indexed by paragraph because his headings differ from the numbered verse witnesses.
- Audits count verse coverage separately from repeated text. Word statistics omit some delimited spans, then deduplicate complete blocks by Arabic tokens stripped of common vowel marks. Shared block counts compare with preceding works within the same release. Marked words contain at least one mark. Neither a full vocalization rate nor a clean training split follows from these figures. All variants remain unassigned for training.

## Reproduction

Run `python3 tool/mirror_tafsir.py primary` and `python3 tool/mirror_tafsir.py supplement --supplement` from the repository root with Python 3.12. The input pins live in the two source lists and the database checksum in the script. The second command reads the same database. Compare both audit digests with `tool/tafsir_releases.json`. To verify public files, put the corresponding immutable revision in each directory's `revision` file and run `python3 tool/publish_tafsir.py verify DIRECTORY AUDIT_SHA256` for each one. Only after both checks succeed, run `python3 tool/index_tafsir.py primary supplement` and `python3 tool/generate_works.py . tafsir quran-studies`.
