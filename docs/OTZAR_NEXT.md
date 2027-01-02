# Otzar independent multilingual witness batch (2026-12-29)

Acquisition from independently licensed exact editions, not redistribution of
the Otzar discovery website. The reviewed Sefaria bulk export must agree with
the live exact version's licence, actual language, upstream source and author
topics; current export provenance and source schema are retained. The NLI link
is edition provenance, not a blanket grant for all NLI records. A source
label is not a declaration of critical-editorial quality or completeness.
No images or OCR are included.

| Family | Edition identity | Witnesses | Tier |
| --- | --- | ---: | --- |
| Lechem Shamayim on Mishnah | Jerusalem 1978 | 62 Hebrew | A, PD |
| Ben Yehoyada | Senlake 2019 based on Jerusalem 1897 | 34 Hebrew | A, 25 PD and 9 CC0 |
| Harchev Davar | Vilna 1879 | 5 Hebrew | A, PD |
| Jerusalem Talmud | Moïse Schwab, 1878–1890 | 39 French | A, PD |
| Rashi Pentateuch commentary | Rosenbaum/Silbermann, 1929–1934 | 4 Hebrew, 5 English | A, PD |
| Megillat Antiokhus | Open Siddur Project post 34705 | 1 Aramaic, 1 English | B, CC BY-SA 4.0 |

The 182 exact Sefaria candidates produced 149 accepted witnesses. The actual pack builder passed all 151 witnesses (39,178 passages, 34,277,541 payload bytes; 1,886,725 Hebrew-script words). The 21 Radak
on Nach exports say unknown while their live version records say public domain:
the stale raw exports are **not** authorized by that discrepancy. Acquire a
separate live witness with exact-version API evidence and full text comparison,
not by silently relabelling a stale export. The 12 Benayahu editions have
unknown live licence and remain unacquired. The nine CC0 grants were reviewed
individually and accepted under the specific Ben Yehoyada edition family.

The two [Open Siddur Project](https://opensiddur.org/?p=34705) extracts use the
immutable post JSON, with attribution to Isaac Gantwerk Mayer, Tsvi Hirsch
Filipowski and Aharon Varady. See [the rights audit](OTZAR_UPSTREAM_RIGHTS.md)
for BL Or 5866 and translation provenance. The source's seven modern paired
rows are retained as exact **editorial** reference correspondences, not verse
or word alignment. All 20 source annotations are attached to the Aramaic pack.
Scripts, styling and the linked image are omitted. Source vowel marks and
cantillation are not independently proofread or asserted as gold; the main
Aramaic text has 1,390 of 1,396 Hebrew-script words with vowel marks (99.57%),
1,174 with cantillation, 83 with meteg.

The catalog publication additionally flags the 17 individually reviewed prior
Torat Emet source/variant pairs (8 originally PD, 9 originally NC). The original
licence labels and payload digests remain historical facts; the current source
rights decision becomes false with the exact upstream evidence and reason.
This does not delete historical immutable copies, or change the reader holds
already applied. The wider Friedberg representative audit does not authorize
a bulk hold of 277 offers.

The [registry](../tool/otzar_next_editions.json) contains the exact payload
and schema pins; [edition audit](../tool/otzar_next_audit.json) contains all
reviewed decisions including rejects. A single shared-queue publication job
re-acquires the exact witnesses, runs the actual pack builder, updates the
leased HF catalogue, checks every uploaded byte, and only then writes the
reader receipt and generated indices. Ordinary structural references are not
semantic alignments.

## Publication verification

Published HF revision `d2bc8cb441e05e2a3f04b329af947e448977bbd6`. Independent readback verified 151 payloads and six metadata files; all 151 immutable pins activated, all 17 held offers absent and their upstream rights decisions retained. GitHub PR #230 merged at `8a60646d401332614d8f0aa603bc5c89214dd9e1`.
