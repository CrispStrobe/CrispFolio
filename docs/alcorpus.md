# Arabic and Latin Corpus (Tier B)

The [Arabic and Latin Corpus v0.4.0](https://doi.org/10.5281/zenodo.21065898),
edited by Dag Nikolaus Hasse with Jon Bornholdt, Andreas Büttner and Irina
Galynina at the University of Würzburg, supplies 53 Arabic and 156 Latin TEI
editions. The official release states that its editors include texts they
believe to be copyright-free, and generally manually correct OCR where used.
Each individual TEI header explicitly declares CC BY-SA 4.0. Preserve the
original XML, edition-specific bibliography, names, translator/transcriber
credits, notes, corrections, and variant readings. These are optional Tier B
downloads, not Tier A store-safe content. They are not raw OCR or newly
generated vocalization. Approximate reading-body counts are 2,174,420 Arabic
words, of which 114,546 carry at least one supplied mark (5.27%); not a
full-vocalization claim. Editorial notes and non-primary choice branches are
excluded from the estimate.

The immutable archive is 22,367,133 bytes, SHA-256
`6600b39f7264ed136659e36bccef6ffa88faef49177baaa02a17f5bf74df70f1`.
The mirror validates the archive, file-level rights, edition identifiers and
counts, stages the untouched edition XML, and atomically adds these files and
their catalogs/audit to Hugging Face with a parent-commit guard. Every path is
read back and checked against its SHA-256 at the published revision. Existing
payloads cannot be overwritten. Reader registration must pin the verified HF
revision rather than the mutable main branch.

## Verified publication and reader

The single [publication run](https://github.com/CrispStrobe/CrispFolio/actions/runs/51996166642)
completed successfully and hash-verified every payload and catalog at
[`367369bf22532f512d5437ff9c759f08babc27b6`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/367369bf22532f512d5437ff9c759f08babc27b6).
All 209 original TEI files also opened through the local Dart TEI importer
before publication (18,500 Arabic and 34,411 Latin passages). The reader
index pins each edition's exact revision and SHA-256, with its source credits,
and uses the same paragraph-aware importer. Source metadata can be rebuilt
from the published audit using `tool/alcorpus_index.py <audit.json>`.

## Finding a parallel edition

In the collection search, paste a full edition ID such as
`alcorpus-kindi-int.ar`. The results include both Latin translations, each
with its own attribution. Search for `Intellect Gundisalvi` to narrow the
list by contributor. The source credit retains the qualification “probably”.
The language and licence filters still apply. The links describe whole works.
They make no claims about page numbers or passage correspondence.

The reviewed set covers 51 Arabic editions and 56 Latin counterparts.
Forty-four pairs share the same upstream work stem and author. The remaining
seven use the following Latin suffixes, checked against titles and credits.

| Arabic stem | Latin suffixes |
| --- | --- |
| albu-intro | her, js |
| algorismi-algebra | gc, rc |
| fara-scien | gc |
| kindi-int | dg, gc |
| mesue-aph | a, b |
| rhaz-alman | b |
| saffar-astrolab | js, pt |

The Logic section of al-Ġazālī’s *Maqāṣid* has narrower scope than the
complete work. Galen’s *On the Pulse for Beginners* and Ibn Rušd’s middle
commentary on the *Posterior Analytics* have no verified Latin counterpart
in this release. Keep them separately accessible.

## Checking a local snapshot

Run `python3 tool/alcorpus_index.py --check <audit.json>` with the original
audit from the pinned HF snapshot. It validates the audit digest and compares
all edition fields, including attribution, order, file locations, digests and
sizes, against the checked-in registry. A staged catalog rebuild also performs
this check after re-reading the TEI files. Neither check publishes anything.

## Supplied marks in the shortest Arabic editions

The [pilot CSV](alcorpus-marks.csv) covers every Arabic XML file under
120,000 bytes in the pinned release. Across these 21 editions, 4,661 of
88,692 paragraph words (5.26%) have a mark in the original broad measure.
Only 1,874 (2.11%) have a short vowel, tanwīn or sukūn. Abū Maʿšar’s
*Abbreviation of the Introduction* has 583 marked words, all with šadda
alone. In al-Kindī’s *On Sleep and Dreams*, 263 of 2,418 words have a
vowel or sukūn. The file-size selection favors short texts and cannot
estimate rates for the rest of the corpus.

Run from the repository root with a local copy of the pinned dataset.

```sh
python3 tool/alcorpus_marks.py /path/to/snapshot --under-bytes 120000
```

Omit the size option to check all 53 Arabic editions. The script verifies
each selected file before emitting CSV. Each column counts words once per
category. Internal and final vowels can co-occur. Final means the sign is
on the last written letter, without interpreting grammatical case. Hamza
counts ء أ ؤ إ ئ and combining hamza above/below independently of vowel
marks. The broad measure includes šadda and superscript alif. The projection
uses body paragraphs with original readings, excluding headings, notes,
figures and separately encoded verse lines. Manually check genre, embedded
verse and introductory material before selecting any evaluation passages.
