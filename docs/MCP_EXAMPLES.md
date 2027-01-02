# Asking an assistant to examine a corpus

[Configure the local server](MCP_SERVER.md) and [import the Latin demonstration](RESEARCH.md#try-a-complete-study) into the same library used by the server. These examples use public practice material. The assistant's client can receive retrieved text. See [privacy](PRIVACY.md) before substituting a restricted corpus.

## A reproducible exchange

**Researcher**

> Which passages in lab-target contain the lemma *puer*? Give both totals and the written forms. Read the first passage back from the edition. Do not edit the library or use an external service.

**Tool sequence**

Discover the installed IDs with `list_texts`. For each call below the first column gives the MCP tool name and the second gives its JSON arguments.

| Tool | Arguments |
|---|---|
| `search_text` | `{"text":"lab-target","query":"lemma:puer"}` |
| `read_passage` | `{"text":"lab-target","ref":"A.1"}` |

**Evidence returned by the local server**

The search returned `passages=2` and `matches=2`. The two hits contained *puer* (A.1) and *Puer* (B.1). The aggregate forms field grouped them together. The passage call returned *Amatur a matre puer qui historias narrat.* The source was *Demo target*, `lab-target`, CrispFolio example, CC0-1.0.

**Follow-up**

> Is there evidence for two different grammatical cases? Verify the morphosyntactic annotation before answering.

The two forms differ in capitalisation. The [CoNLL-U source](research/target.conllu) labels both nominative. Their dependency labels differ. An assistant should explain which layer supports each claim.

## Verify the study

> Run the supplied Latin recipe in verification mode. Report any failed assertions by identifier. Make no changes to the library.

Pass the contents of [study.json](research/study.json) as a JSON **string** in `corpus_research`'s `recipe` argument, with `format` set to `verify`. The CLI expands `@file` locally. An MCP client must supply the actual recipe text. The local run returned `check_summary` with `total: 12` and `passed: 12`. These checks concern the demonstration corpus only.

## Further questions for an installed collection

| Request | Evidence to ask for |
|---|---|
| “Compare the rendering of λόγος in two translations of John 1. Identify unresolved links.” | Use `list_texts` and `read_passage` for each edition. Distinguish overt renderings, inferred alignments and omissions. |
| “How often does this construction occur outside quotations?” | Inspect `describe_corpus` and `feature_values` before using `search_graph` or `aggregate_graph`. Request a full count and report missing annotation. |
| “Which witnesses support each reading at this locus?” | Use `critical_apparatus`. Separate explicit support, missing data and editorial conjecture. Ask for the sigla and an edition reference. |
| “Could this resemblance be due to a shared source?” | Compare `corpus_text_reuse` candidates with both full contexts and the proposed third source. Keep direction unresolved if dates or evidence are insufficient. |

Ask the client to show the actual calls and inspect their arguments. A prompt expresses a preference. Enforce permissions in the client and review write requests separately. The [generated index](COMMAND_INDEX.md) lists names and defaults for the checked-out source.
