# Aristotle Reader parity audit (2026-12-27)

Compared the [26 December update](https://aristotle.johnhboyer.com/updates/#2026-12-26),
[edition and rights page](https://aristotle.johnhboyer.com/attribution/),
[about page](https://aristotle.johnhboyer.com/about/) and public source
[7de1a855bf1b08f298d9b4f1084b3c7176f3e016](https://github.com/johnhboyer-sys/aristotle-reader/tree/7de1a855bf1b08f298d9b4f1084b3c7176f3e016).
CrispFolio already mirrors the December 25 corpus (47 works including Porphyry,
97 recorded variants before rights reassessment, three German variants).
The public registry has 63 translation entries; the update refers to 59
translations whose line positions were reworked, not the total number of entries.

| Scholarly function | Current CrispFolio baseline and remaining gap |
| --- | --- |
| Greek and multiple English/German editions | 47 English, 3 German and 46 cleared Greek variants after rights reassessment. 18 public registry translation entries are not represented in this collection (two existing alternate Perseus translations are not on their site). Deduplicate elsewhere before acquiring. |
| Bekker lines | Existing column-row import and line milestones, citation resolver and reader. Their update used word alignment and manual checking to refine 22,378 translation markers. Our initial implementation keeps original marks, projects additional suggestions from word links and labels estimated positions. Independent human gold evaluation remains open. |
| Greek reading view | Ordinary prose, line-by-line and parallel views already available; add inline first/every-fifth Bekker labels to prose while retaining all source markers for exact navigation. Keep projected labels visually distinct. |
| Level columns | Existing side-by-side, sentence alignment, interlinear and linked-word highlighting; independent continuous scroll synchronization at intra-sentence anchors is a remaining reader task. |
| Morphology / lexicon | Existing GLAUx/Perseus morphology, LSJ and other lexica, dictionary forms and concordance. Native author filter, exact accented Greek lemma queries, frequency and folded alphabetical sort added. Aristotle-specific lemma-layer coverage and review remain open. |
| Search & phrases | Existing phrase, proximity, boolean/exclusion and exact spelling syntax, phrase tools and multilingual concordances. Add simultaneous Greek/English query modes tied to the same aligned span, chapter/per-edition hit counts, efficient result paging and reliable spelling behavior. |
| Scholarly citations and evidence | Existing passage and printed-location citations. Add edition-specific reviewed line anchors, exact chapter starts, correction provenance and references to medieval commentaries. No reading plans or copy of the other site's interface. |

## Rights

The upstream MIT licence applies to software, not every data file. The
[Greek corpus README](https://github.com/johnhboyer-sys/aristotle-reader/blob/7de1a855bf1b08f298d9b4f1084b3c7176f3e016/corpus/greek/README.md)
explicitly releases those TSV line files under CC0, but excludes two separate
Greek XML sources. [De Plantis manifest](https://github.com/johnhboyer-sys/aristotle-reader/blob/7de1a855bf1b08f298d9b4f1084b3c7176f3e016/manifests/Plant.yaml)
identifies its First1KGreek text as CC BY-SA 4.0. Correct the existing catalogue
licence to Tier B. [Rhetorica ad Alexandrum manifest](https://github.com/johnhboyer-sys/aristotle-reader/blob/7de1a855bf1b08f298d9b4f1084b3c7176f3e016/manifests/RhetAl.yaml)
identifies the modern Fuhrmann/TLG-derived words relined to Bekker 1831; its
file is outside the CC0 corpus, so hold redistribution until source-specific
permission is confirmed despite the site's broad public-domain statement.
The existing historic HF snapshot is immutable: its original receipt and file
hash remain historical evidence, not a new rights grant. Do not fetch or
republish the held Greek edition; correct HF catalogue metadata and adjudicate
the older file separately. No new HF uploads in this branch.

[Candidate register](../tool/aristotle_parity_candidates.json) records the 18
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
* Next evaluation: independently review an edition-specific gold sample
  across ordinary lines, leftover clauses, inverted order, missing lines,
  multi-column sentences, hard chapter boundaries and unmatched witnesses.
  Report exact, within five and within ten words on held-out examples,
  including abstentions and unlinked words. The publisher reported 79/132,
  106/132 and 122/132 respectively before its final rules; do not claim parity
  before comparable gold evaluation. Record old system baseline and keep
  projected positions editorially distinct from actual source lineation.

Use the existing codebase and UI, not an imitation of the external site.
Keep free tiers; new publication and reader CI only when a distinct batch is ready.
