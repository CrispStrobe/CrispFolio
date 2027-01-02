# Treebanks and annotation review

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Where do two analyses of the same words diverge?** Check the token boundaries first. In the [Latin target](../research/target.conllu), inspect token 4 in A.1 and token 1 in B.1. Both have lemma *puer* but their subject relations differ. Save the original, record disputed heads and compare a separate prediction against the adjudicated file. Correction commands below modify data.

For this task the main CLI command is `folio eval-ud` and the corresponding MCP tool is `evaluate_ud_annotations`. Check [prerequisites and example IDs](README.md) before running the examples.

CrispFolio round-trips Universal Dependencies CoNLL-U (`FORM`, `LEMMA`, `UPOS`, `XPOS`, `FEATS`, `HEAD`, `DEPREL`, `SpaceAfter=No`, `NER`) and linguistic TEI `<w>` without data loss.

- **Tag with external pipelines:** Pipe any pack through **UDPipe**, **Stanza**, **spaCy**, **CLTK**, **TreeTagger**, **COMBO**, or any custom CoNLL-U command (`--cmd`). Add `--as-overlay` to store predictions as a non-destructive `.folio-layer` overlay (reporting UPOS/lemma/UAS/LAS agreement against existing tags) instead of modifying the base pack.
- **Correct tokens interactively:** Use `folio correct-token` or **Edit UD treebank** inside the reader’s **Word details** pane.
- **Evaluate tagger accuracy offline:** Use `folio eval-ud` to score UPOS, XPOS, UFeats, Lemma, AllTags, UAS, LAS, per-deprel F1, and UPOS confusion pairs against a gold treebank pack or CoNLL-U file.
- **Prosody overlays & CQP queries (`folio prosody-overlay`):** Compile Greek/Latin hexameter scansion or Arabic *arūḍ* JSON reports (`--arud_json=@arud.json`) into non-destructive `.folio-layer` `CorpusGraph` overlays (`verse_line metre=hexameter`, `verse_line arud_meter=al-tawil`), and optionally pass `--materialize=yes` to add queryable CQP token layers (`[metre_kind="dactyl"]`, `[metre_foot="5" & metre_caesura="yes"]`, `[arud_hemistich="first"]`).

| Parameter (`folio prosody-overlay`) | Default | Description |
|---|---|---|
| `text` *(required)* | — | Installed text ID to scan (Ancient Greek `grc` or Latin `la` for hexameter, or Arabic with `--arud_json`) |
| `--overlay_id` | `<text>.prosody` / `<text>.arud` | Custom stand-off overlay ID |
| `--mixed` | `no` | `yes`: apply stricter prose filtering when scanning mixed prose/verse texts |
| `--arud_json` | *(none)* | JSON array or JSONL output from `folio arud` (`@file` supported) |
| `--attach` | `yes` | Attach the built `.folio-layer` overlay to your library without modifying base pack bytes |
| `--materialize` | `no` | `yes`: also write queryable CQP token layers (`metre_foot`, `metre_kind`, `metre_caesura`, `arud_meter`, `arud_hemistich`) onto the pack |

```sh
folio import treebank.conllu --id=my-tb --title="Latin Treebank" --language=la --licence=CC0-1.0 --attribution="Editor"
folio tag-external my-tb --backend=udpipe --model=latin-perseus.udpipe --as-overlay --overlay-id=udpipe-run
folio correct-token my-tb --token=1 --lemma=optimus --pos=ADJ --relation=amod
folio eval-ud --predicted=my-tb --gold=gold-tb --format=markdown
folio export my-tb --format=conllu --out=corrected.conllu
folio export my-tb --format=tei-ling --out=annotated.xml

# Compile hexameter scansion into a stand-off overlay + queryable CQP layers
folio prosody-overlay aeneid --attach=yes --materialize=yes
folio graph-search aeneid 'verse_line metre=hexameter'
folio search aeneid '[metre_foot="5" & metre_kind="dactyl"]'

# Compile Arabic arūḍ scansion reports into a stand-off overlay
folio arud < qasida.txt > arud.json
folio prosody-overlay qasida --arud_json=@arud.json --attach=yes --materialize=yes
folio graph-search qasida 'verse_line arud_meter=al-tawil'
```

For Arabic news review, import one blank CoNLL-U pack per contributor partition and reviewer. The CrispEmbed token index maps Reader and CLI written POS edits to original UTF-8 byte ranges. Record clitic components in the matching review JSON. Export the edited pack as CoNLL-U and use the collector to recover written tags and component annotations for adjudication. This flow uses a CrispFolio build with `correct-token`. [Arabic review workflow and Colab verification](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/arabic-joint-review/README.md#written-pos-review-in-crispfolio)
