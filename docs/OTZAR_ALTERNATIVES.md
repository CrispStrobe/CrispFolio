# Otzar independent alternatives, third batch (2026-12-29)

Exact edition-level review, not an import of the SeferFit catalogue.

| Work | Review | Scope | Tier |
|---|---|---|---|
| Ibn Janah, Sefer ha-Riqmah (Judah ibn Tibbon) | Frankfurt 1856, revised Hebrew Wikisource | 46 gates and two prefaces (48 pinned pages) | B, CC BY-SA 4.0 |
| David Kimhi, Sefer Mikhlol | Venice 1545 with corrections from other editions; Wikisource | all 35 topical pages including two introductions, not duplicate folio view | B, CC BY-SA 4.0 |
| David Kimhi, Sefer ha-Shorashim | Hebrew Wikisource, base edition not established | partial witness: preface and 22 letter pages; uneven root coverage | B, CC BY-SA 4.0 |
| Falaquera, Sefer ha-Mevaqqesh | Warsaw, Traklin 1924; official pinned PBY PD dump | verbatim HF mirror of existing reader work; no duplicate reader entry | A |

The first two source index pages mark the transcriptions complete; this does not
establish independent scholarly proofreading. The lexicon is explicitly partial:
the alef page has much more text than the remaining letters. Empty-entry template
notices are excluded, not counted as actual entries; root-level coverage unknown.
The site reports CC BY-SA 4.0 (MediaWiki siteinfo rightsinfo). Every included
page has its exact revision, contributor-history URL, word/block count and
normalized digest in the registry and payload. The site's attribution/SA terms
are preserved; the text is normalized, navigation/CSS removed, tables flattened,
and blocks segmented (editorial marks/notes retained). No images included.
The 1545 Mikhlol textual basis and 1862 Lyck folio reference system are distinct;
chapter links are not combined with the alternate folio view. All topical pages
were checked for mainspace transclusion; none were listed by the API.

Gersonides' 1866 Leipzig edition is **already present** in HF:
`authors/levi-ben-gerson/works/wars-of-the-lord/sefaria-print/he-json.json`.
The Wikisource witness is incomplete, so no additional duplicate is acquired.
The modern critical edition remains withheld. Abraham bar Hiyya and Abba Mari
remain held pending cleared e-texts; other Falaquera works listed as bibliography
but not downloadable as exact cleared PBY texts are not treated as source assets.

Reproduction: `tool/otzar_alternatives_stage.py` stages reviewed official API
page responses, `tool/otzar_wikisource.py` refetches revisions and rechecks
normalized bytes. `otzar_publish.py` uses the existing parent-leased additive
catalogue and verifies every uploaded file. New receipt is independent of the
earlier 133 variant pins. Reader tests are run one edition per process to avoid
local memory pressure. Existing Falaquera reader is exercised independently.

## Publication checkpoint

[Single publication run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52406354439)
succeeded. HF revision `385334de6b332615478680f612e646b3e42aa78a`
contains four payloads plus five catalogue/manifest tables and the audited
registry (10-file receipt). A second local retrieval verified all ten files,
all four catalogue associations and exact 3,505,130 payload bytes. In addition
the full 106 pinned-page fetch and normalization was reproduced locally.
Reader checks passed individually (776, 2,176, 769 new passages; PBY's 1,373
existing passages). All ten Python acquisition tests passed.
