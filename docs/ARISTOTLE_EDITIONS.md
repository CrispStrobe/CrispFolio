# Aristotle editions and citation evidence

## Rights

The upstream MIT licence covers the software. Each edition has its own terms. The
[Greek corpus README](https://github.com/johnhboyer-sys/aristotle-reader/blob/7de1a855bf1b08f298d9b4f1084b3c7176f3e016/corpus/greek/README.md)
explicitly releases those TSV line files under CC0, but excludes two separate
Greek XML sources. [De Plantis manifest](https://github.com/johnhboyer-sys/aristotle-reader/blob/7de1a855bf1b08f298d9b4f1084b3c7176f3e016/manifests/Plant.yaml)
identifies its First1KGreek text as CC BY-SA 4.0. The catalogue classifies this edition as Tier B. [Rhetorica ad Alexandrum manifest](https://github.com/johnhboyer-sys/aristotle-reader/blob/7de1a855bf1b08f298d9b4f1084b3c7176f3e016/manifests/RhetAl.yaml)
identifies the modern Fuhrmann/TLG-derived words relined to Bekker 1831; its
file is outside the CC0 corpus, so hold redistribution until source-specific
permission is confirmed despite the site's broad public-domain statement.
The existing historic HF snapshot is immutable: its original receipt and file
hash remain historical evidence, not a new rights grant. Do not fetch or
republish the held Greek edition; correct HF catalogue metadata and adjudicate
the older file separately. No new HF uploads in this branch.

[Candidate register](../tool/aristotle_candidates.json) records the 18
public translations absent from the Aristotle collection. High-return first
targets include Taylor, additional Owen, Roberts, Butcher, Peters and Ellis,
subject to exact edition/encoding clearance. Some may already exist in other
collections. Hold modern editions and revisions unless an explicit
redistribution grant or independent lawful edition is verified. Public US
availability alone is insufficient for the requested worldwide tiers. Never
import private-only translations, the TLG raw export, ND or research-only
data. LSJ's XML derivative remains CC BY-SA; verify morphology and word-link
layer terms independently. Native local alignment on cleared texts does not
require redistributing upstream alignment-results files.

Four existing translations had primary-edition labels on secondary text
payloads: Categories, De Interpretatione and Posterior Analytics are Owen 1853;
De Anima is Wallace 1882. Correct labels without replacing bytes or pins.

## Initial reader implementation and pilot

* Line offsets in the mirror are Unicode scalar positions; the Dart importer
  now maps these through whitespace normalization to UTF-16 token positions.
  Out-of-text marks are reported, not clamped onto the wrong word. Older
  translation markers without explicit placement evidence are approximate.
* `projectLineMarkers` uses existing word links, treats contradictory reordered
  words as evidence, and proposes nondecreasing cuts only with links on both
  sides. It does not annotate a translation as exact or mutate its bytes.
  `packages/folio_tools/tool/project_lines.dart [--learn] source.folio translation.folio`
  emits reviewable JSON; the optional existing local aligner learns from those
  packs without paid models. The reader can display suggestions beside existing
  links; stored source marks take precedence.
* The existing HF Categories Greek and Owen English payloads at
  `f6bef505cf1e977965a31dbbe545a1c726bb13e1` were independently downloaded and
  checked against registry byte counts and SHA-256. Greek: 146797 bytes,
  `4a389875999391722f9526bf4c149b5bc5f825586f8b0ccf9189421894a107e1`;
  English: 75692 bytes,
  `c2ab546bfb1a5255d63aa974c0398962b404eb57cce34691ebbf3cece2b5c5ee`.
  Both packs reopened (30 columns each, 10209 Greek and 13036 English tokens).
  Greek imported 1104 markers with one terminal/out-of-token mark reported.
  The CPU-only aligner produced 1029 line suggestions across 30 columns, 621
  with no weighted crossing links. This measures coverage, not correctness;
  none is claimed to be a manually verified exact English citation.

## Candidate reconciliation, 27 December 2026

* Existing `philosophy-translations.pg6762` (Ellis, Politics) and
  `philosophy-translations.pg1974` (Butcher, Poetics) already provide the works
  by the same historical translators. Compare exact editions and align their
  chapter boundaries locally rather than acquire duplicate payloads.
* The [Online Library of Liberty, Peters 1893 fifth edition](https://dev.oll.libertyfund.org/titles/peters-the-nicomachean-ethics/read)
  supplies a text-specific public-domain declaration. The downloaded EPUB
  (315,587 bytes; SHA-256 `207580a4643b45c0d6f140cffea6b041510907bd5d130a1af24d8161811e7f96`)
  contains ten books, 116 chapter divisions and 1,205 explicit Peters-format
  book/chapter/paragraph milestones. These are not verified Bekker line numbers.
  The conversion should preserve the original source addresses, chapter
  subdivisions, page markers and historical footnotes; exclude publisher
  branding, images, modern title pages and boilerplate. This source is acquired
  locally for review, not published or pinned yet.
* [Wikisource's Owen Organon](https://en.wikisource.org/wiki/Organon_(Owen))
  is flagged incomplete; some linked pages are chapter summaries rather than
  full texts. Verify actual chapter coverage before using it. MIT's [Internet
  Classics Archive permissions](https://classics.mit.edu/Help/permissions.html)
  limit its express text-distribution grant to educational use. Do not copy
  its archive encoding under a broader licence, even where an old translation
  can be separately acquired from a public-domain edition.

The candidate register records source-level evidence and the two existing
translations to avoid new payload duplication. Bekker placement accuracy,
chapter synchronization and edition-aware citation exports still require
independent validation. No new Aristotle publication workflow was launched.

## Reader parity follow-up (27 December 2026)

* Edition-citation export records the source revision, licence, credit,
  edition/translator, passage range, printed page markers and line placement
  evidence. The JSON export retains individual marker evidence; it does not
  present a projected word boundary as a printed location. Non-Bekker
  synthetic columns use the generic edition-line label.
* A first chapter-navigation pilot covers the 15 Categories and 14 De
  Interpretatione standard chapter starts (factual line references documented
  in the Cat and Int manifests at upstream revision `7de1a855bf1b`). The
  same chapter choices jump to the containing column in each edition,
  independent of token/paragraph counts. Missing columns are disabled, not
  guessed. Exact within-column chapter scroll placement, broader work coverage
  and separately numbered editions remain open.
* An independent-of-the-algorithm agent-reviewed pilot sampled every fifth
  line in five fixed Categories columns (1a, 4b, 7a, 10b, 14a), using the
  actual pinned Greek and Owen English reading texts. The 33 anchors include
  24 clear semantic targets and 9 ambiguous, omitted or absent targets.
  The local aligner learned from the full texts, not the reference answers.
  On the 24 clear anchors, projected boundaries covered 24: 10 exact,
  18 within five tokens, 22 within ten, mean absolute token error 3.875.
  Proportional baseline: 0 exact, 1 within five, 8 within ten, MAE 18.875.
  No stored English marker covered these 24 targets. Seven of the nine
  unclear anchors also received proposals, so coverage is not reliability.
  This is a small agent-reviewed one-work pilot, not independent human gold.
  Reproduce with `packages/folio_tools/tool/evaluate_line_projection.dart`
  and its checked-in fixture. Expand to new works before tuning thresholds.
* Peters 1893 was converted with `tool/prepare_peters_ethics.py` from the
  verified EPUB and XHTML above. Normalized reading prose compares equal to
  the historical source; the converted XML is 657,155 bytes, SHA-256
  `ddb8168c762aae74c70183ab20b21575dd6bb204099799468bfa4f3635c891ef`.
  The Dart TEI importer reopened all 1,205 unique Peters addresses (91,676
  tokens), 132 headings, 353 printed-page markers, 261 footnotes and four
  marginalia; one historical figure is explicitly omitted, as are front/back
  matter and images. No fabricated missing paragraph numbers or Bekker
  alignment. **Published 28 December 2026** using the existing repository HF_TOKEN
  in one scoped [publisher job](https://github.com/CrispStrobe/CrispFolio/actions/runs/52234659569).
  Immutable HF revision `0282c8ffd368230fd484a3d506320cf0bf39681a` contains the exact
  [TEI](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/0282c8ffd368230fd484a3d506320cf0bf39681a/authors/aristotle/works/en/oll-peters-1893/en-tei.xml)
  and [provenance receipt](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/0282c8ffd368230fd484a3d506320cf0bf39681a/audit/peters_1893_ddb8168c762aae74c70183ab20b21575dd6bb204099799468bfa4f3635c891ef.json)
  (1,161 bytes, SHA-256 `366dae36c3f9358670bbdcd54cc641fcc0ce53e4f9f40889f74bfceaaa699d2f`).
  Both were independently fetched and hashed again outside the publisher.
  The reader checks the TEI digest, keeps the old catalogue revision for all
  inherited variants and uses Peters' own address scheme. No duplicate data
  upload or new publication workflow is required for reader changes.

### Expanded chapter navigation

The first two-work pilot has been extended using factual chapter-start line
coordinates from the public chapter manifests, verified against the Greek
payloads at immutable HF revision `f6bef505cf1e977965a31dbbe545a1c726bb13e1`.
The preparation tool and receipt record the source and SHA-256 for each
manifest and Greek payload. **45 works, 2,676 chapter starts** were checked
against line coordinates and then imported into actual Dart reading packs;
all 2,676 chapter destinations and stored line anchors were recovered.
No source prose, descriptive chapter titles, or word-boundary offsets were
copied from the manifests. No new dataset publication was required.

Navigation is now book-aware, since chapter numbering restarts in multi-book
works. Inline chapter labels mark the containing attested line, or an
explicitly approximate projected/linked line in a translation, never a
verified exact chapter word. Unavailable columns and unresolved placements
are not guessed. The Athenian Constitution uses synthetic edition lines,
not Bekker references. Isagoge is withheld: 16 of 17 proposed starts have no
matching line coordinate in the pinned text. Rhetorica ad Alexandrum remains
withheld on rights grounds. Coordinate agreement is not an independent
semantic review of chapter boundaries. Continuous cross-edition scroll synchronization, more
independent translation-placement gold and the remaining lexicon features
are still open.

Parallel suggestions now reuse the shared reader's division/lexical plan and
existing `TextMatcher`, rather than a separate Aristotle matching algorithm.
When both editions are known to share the same work and column coordinate
system, previews stay within that exact column. The local sentence matcher
can refine their position, subject to its own evidence checks; otherwise a
clearly labelled position estimate is shown. Missing columns cause
abstention. Sentence suggestions do not establish an exact chapter word
boundary. Opening a preview now highlights and reveals its proposed word in
the primary reading view using the actual rendered word bounds (or interlinear
unit). The edition, reference and original token sequence must still match;
otherwise navigation remains at passage level. Book/chapter selection uses a
stored line-anchor token when available, marks approximate anchors, and falls
back to the column if no line is recorded. Share links remain passage-level.
This is one-shot navigation, not continuous synchronized scrolling. Flutter
widget tests cover the long-passage jump and chapter selection; hosted UI
verification is still required.


### Chapter-anchored parallel reading: Nicomachean Ethics

The pinned Greek column edition and Peters' 1893 English translation have 116
shared book/chapter identifiers across ten books. The reader now uses these
edition-local starts to constrain parallel previews and synchronized facing
rows, even when a Greek column contains more than one chapter or a Peters
paragraph count differs from the Greek column count. The exact two editions
and immutable source revisions are required; missing, duplicate or reordered
anchors withhold structural alignment. Older whole-work projection caches do
not override the reviewed map. This is a shared scrolling layout, not
independent pane scroll locking. Existing word links remain separate.

Between chapter starts, half-open proportional token cuts are monotonic and
partition the complete target text without repeats or gaps. They are **position
estimates**, not translation units or verified sentence/word correspondence.
The row layout shows actual edition-local references and the reader labels
the estimate. Documents carry a comparison note, CSV/JSONL identify the
estimated alignment, and comparative TEI/TMX are held until they can represent
distinct source addresses and non-exact correspondence honestly. Single-edition
TEI remains available. No Bekker coordinates are assigned to Peters.

Reproduced from the pinned Peters XML (SHA-256 above) and Greek JSON (828,752
bytes, SHA-256 `c2a26d5c998c23a6c36395fa39956d68da8d4d6de6302effa3e92b4fa39c45ce`).
The actual reopened packs yielded 1,205 English paragraph previews and 176 Greek
column previews, all inside their structurally corresponding chapter, and
complete non-repeating target token coverage in both directions. In a separate
test, alternating chapter anchors were withheld and passage midpoints in those
chapters were projected using the remaining anchors:

| Direction | Held-out queries | Whole-work proportion | Chapter-anchored interpolation |
| --- | ---: | ---: | ---: |
| English → Greek | 581 | 345 (59.4%) | 571 (98.3%) |
| Greek → English | 91 | 59 (64.8%) | 88 (96.7%) |

This measures correspondence of chapter identifiers, not independently
judged translation positions. It is not human gold or word-level accuracy.
Reproduce with `ETHICS_GREEK_JSON` and `PETERS_ETHICS_TEI` pointing to the
immutable payloads and run
`dart test packages/folio_tools/test/editorial_alignment_test.dart`.
No source re-publication was needed. Next: independently annotated semantic
anchors within chapters, more licence-cleared edition pairs, validation of
independent-pane synchronization, lexicon integration and safe comparative
TEI export with distinct references.

### Independent panes, sentence proposals and lexical evidence

The reader can open two independent, lazily rendered edition panes from
**Compare with an installed text**. Turn on **Synchronize after scrolling**
to follow the last pane you moved. Under **Scroll options**, select
**Follow visible words while scrolling** for continuous updates. The
source position uses the rendered paragraph’s UTF-16 token range at a
reading line 14% down the viewport, including right-to-left text. The
target reveals the actual rendered token or, for passage-only evidence, the
passage. Updates are throttled to 80 ms, coalesced after layout, and guarded
against programmatic feedback and stale jumps. Only unambiguous stored sure
word links (not necessarily independently reviewed), an explicit saved passage
link, editorial/reference matches or supported sentence proposals are used by
default. **Allow estimated paragraph alignment** adds structural, lexical
landmark and passage-length sequence estimates, not the unrestricted
whole-text proportional fallback. The visible token rather than the passage
midpoint determines the structural estimate. Missing or ambiguous chapter
groups remain unmapped in either direction; registered editorial chapter bounds
are preserved. These positions are explicitly labeled estimates, not new word
links. An unsupported position leaves the other pane alone. Citations and
same-language witness collation can be opened directly from either pane. The
existing detailed reader remains the place for word confidence, manual
correction and interlinear annotations. Physical-device responsiveness and
independent translation accuracy still require measurement.

**Refine sentence suggestions** runs the existing sentence matcher within a
bounded window (at most 6,000 tokens per edition). Registered chapter pairs
require valid edition identities and remain within their chapter. Shared Wroot chunks and Bekker columns stay within the exact address. Other pairs
use a small whole work or a local candidate window. If an installed
multilingual encoder is selected, each piece of an accepted span must prefer
its counterpart over nearby alternatives in both directions. Otherwise the
held-out lexical score must be at least .65 and the span must not be doubtful.
Neither criterion is a calibrated probability or independent gold. The
direction, token window, algorithm version, both pack digests and pinned model
digest/prompt guard a disposable device-local cache. Gaps remain unlinked;
the cache does not modify word layers or saved manual links.

The bilingual concordance looks up a folded form or lemma in the selected
linked editions, in either direction. Attestations retain edition IDs, actual
passage references, and token positions; doubt is excluded by default and
counted separately when requested. A multi-pair core query can filter by
source author. The all-text search and the pair reader now open a library
concordance with source/target language and author filters. It inventories
installed target layer names, reads candidate pairs sequentially, and searches
folded form and lemma postings (legacy lemma layers are normalized by distinct
term). Direct edition links are preferred over generic language/Strong layers;
generic links are eligible only within compatible works. Capped examples retain
both edition IDs and guarded passage-local anchors; counts include all examined
linked editions, not independent translations. Unreadable editions are reported,
and cancellation discards unfinished results. It performs no new word alignment
and does not infer a dictionary from chapter boundaries. Large-library timing
and memory on physical devices still need measurement.

On the immutable Greek and Peters payloads above, the existing projection
check reproduced 571/581 vs 345/581 held-out English-to-Greek chapter matches,
and 88/91 vs 59/91 in reverse. One statistical refinement window per book
(10 per direction) yielded 9 English-to-Greek and 55 Greek-to-English
proposed spans. These are conservative output counts, not accuracy or
coverage percentages; no real embedding model or independent sentence gold
was used in this run. Synthetic multilingual model fixtures exercise
omissions, ambiguous vectors, stale caches and invalid batches.

Comparative TEI for chapter-estimate pairs now preserves the actual reference
of each edition and links XML fragment identifiers with
`linkGrp type="chapter-estimate"`. Partial passages are explicitly marked
as fragments and licences scoped to their editions. It is a reading
comparison, not a diplomatic export of the secondary edition's apparatus.
Estimated rows remain unavailable as TMX translation units. Single-edition
TEI remains independent and retains the original apparatus.

## Independent alignment evaluation

See [ARI-06 word-alignment benchmarks](ALIGNMENT_BENCHMARKS.md) for verified
external Ugarit labels in three Greek language pairs, both directions,
position baseline and direction agreement. These are transductive lexical
results, not independent sentence-alignment or Bekker-position accuracy.
