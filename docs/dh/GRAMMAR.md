# Grammatical profiles

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Are differences in dependency length due to tokenisation?** Compare annotation coverage, sentence boundaries and the handling of clitics. Run the same profile on a small matched subset. Compare an individual sentence with the reported summary and identify exclusions before interpreting a corpus mean.

For this task the main CLI command is `folio grammar-profile` and the corresponding MCP tool is `corpus_grammar_profile`. Check [prerequisites and example IDs](README.md) before running the examples.

Measure grammatical complexity, morphological richness, syntactic branching, and verb valency across parsed corpora — comparable to **UDPipe / Stanza** syntax profiling, **R `udpipe`**, and **Sketch Engine Grammar Profiles**:

- **Explicit Coverage Disclosure:** Always reports exact `POS`, `Morph`, `Syntax`, and `Lemma` token coverage. When dependency heads or morphological layers are absent, metrics are explicitly withheld rather than reported as zero.
- **Morphological Complexity:** Computes Universal POS (`UPOS`) rates per 1,000 tokens, UPOS Shannon entropy $H(\text{UPOS})$, morphological feature-bundle entropy $H(\text{Morph})$, per-category distributions (`Case`, `Voice`, `Tense`, `Mood`, `Number`, `Gender`, `Person`, `VerbForm`), lexical density, noun-to-verb ratio, passive voice ratio, and finite verb ratio.
- **Dependency Tree Complexity:** Computes **Mean Dependency Distance (MDD)**, length-normalized **Normalized Dependency Distance (NDD)**, mean and maximum tree depth, **head-initial vs. head-final branching** (diagnosing SOV vs. SVO/VSO word-order shifts), **subordination ratio** (`advcl`/`acl`/`ccomp`/`xcomp`/`csubj` per clause), coordination ratio, and **non-projective (crossing) arc rate** (diagnosing poetic hyperbaton).
- **Verb Valency Frames & Comparative Syntactic Keyness:** Extracts attested argument frames per verb (for example `ccomp + nsubj:pass` or `nsubj + obj + obl`) with clickable primary-source passage examples, and when `--reference` is supplied, contrasts target vs. reference corpora across UPOS, morphological `Key=Value` features, dependency relations, and valency frames via signed Dunning’s $G^2$ and Hardie’s Log Ratio.

## Parameters (`folio grammar-profile` / MCP `corpus_grammar_profile`)

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Comma-separated text IDs, `all`, or `scope:<name>` |
| `--reference` | *(none)* | Optional reference corpus text ID(s), `all`, or `scope:<name>` for comparative syntactic & morphological keyness |
| `--verb` | *(none)* | Optional verb lemma filter to inspect all attested valency frames of a single verb |
| `--include_punct` | `no` | Include punctuation arcs in MDD/NDD and branching calculations (`no` or `yes`) |
| `--max_frames` | `20` | Maximum verb valency frames to return (`1`–`100`) |
| `--max_contrasts` | `25` | Maximum comparative keyness rows to return (`1`–`200`) |
| `--format` | `text` | `text`, `markdown`, `csv`, `r`, `python`, or `json` |

## Example workflow

```sh
# 1. Profile a scholastic Latin edition against a classical reference corpus
folio grammar-profile thom --reference=cicero --format=markdown

# 2. Inspect all attested valency frames for the verb lemma "dico"
folio grammar-profile thom --verb=dico --format=markdown

# 3. Export CSV plus a starter R ggplot2 script for multi-edition comparison
folio grammar-profile thom,aug,cicero --format=csv > grammar_profile.csv
folio grammar-profile thom,aug,cicero --format=r > plot_grammar.R
```

In the Reader App, open **Statistics → Grammar** to view annotation coverage, UPOS/morphological entropy, MDD/NDD, tree depth, branching, subordination, clickable **Top Verb Valency Frames** (tapping any example opens it directly in the Reader), optional **Contrast syntax with** chips for comparative syntactic keyness, and one-tap **CSV** / **Markdown** copy.
