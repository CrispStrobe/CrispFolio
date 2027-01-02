# Following a question across interfaces

The graphical reader (GUI), command line (CLI) and Model Context Protocol server (MCP) can consult different libraries. Browser storage belongs to a site and profile. Run `folio texts` and call `list_texts` with `{}` before comparing native results. Match edition, revision and annotations as well as title. Check the server's advertised tools and [access restrictions](MCP_SERVER.md). An MCP client may receive passage text.

## A controlled comparison

Use the [Latin exercise](RESEARCH.md#try-a-complete-study) to install the sample texts for the CLI and server. In a reader that shares the native library, select *Demo target*. If it is unavailable in your browser, use the [Greek comparison](TRY_IT.md#3-greek-lemma-search) there and compare it with a native installation of the same Greek pack.

| Observation | Reader | CLI | MCP tool and arguments |
|---|---|---|---|
| Annotated lemma | Search within *Demo target* for `lemma:puer` | `folio search lab-target 'lemma:puer'` | `search_text` `{"text":"lab-target","query":"lemma:puer"}` |
| Exact spelling | Replace the query with `text=puer` | `folio search lab-target 'text=puer'` | `search_text` `{"text":"lab-target","query":"text=puer"}` |
| Context | Open A.1 from the results | `folio read lab-target A.1` | `read_passage` `{"text":"lab-target","ref":"A.1"}` |
| Greek control | Search SBLGNT for `lemma:λόγος` | `folio search sblgnt 'lemma:λόγος'` | `search_text` `{"text":"sblgnt","query":"lemma:λόγος"}` |
| Greek control with spelling fixed | Repeat with `text=λόγος` | `folio search sblgnt 'text=λόγος'` | `search_text` `{"text":"sblgnt","query":"text=λόγος"}` |

Compare passage IDs before comparing totals. In Latin, B.1 begins with *Puer* and drops out on the second query. In Greek, Matthew 5:32 drops out and 5:37 remains. Check the scope if a reader displays library-wide totals. A limit on returned examples can make a list shorter than the reported total.

## Where the procedures differ

| Task | Reader | Native command and MCP |
|---|---|---|
| Arabic syntax | Select a word and expand **Syntax** | [Desktop NLP](MODELS.md#passage-analysis) uses a helper. Check its selected model. A font preview cannot be reproduced by requesting syntax. |
| Hebrew pointing | Toggle [Niqqud Noto](FONTS.md) to examine the display | `folio marks --language=hbo --model=marks-older-hebrew --words='בראשית ברא אלהים'` and `add_marks` `{"language":"hbo","model":"marks-older-hebrew","words":"בראשית ברא אלהים"}` request a proposed reading. Install the weights separately. |
| Reception | Consult the passages in their editions | `folio intertext-graph --ref=5:32 --chains=yes --format=tei` and `intertext_graph` `{"ref":"5:32","chains":"yes","format":"tei"}` export curated links. For a ranked search use [related passages](MODELS.md#compare-cross-language-passage-rankings). |
| Printed page | [Browser OCR](WEB_OCR.md) uses Tesseract.js | [`folio transcribe`](LOCAL_OCR.md) uses native recognition options. Record the engine separately. The shared registry has no equivalent browser file picker. |
| Latin recipe | **Statistics → Research recipes** | `folio research --recipe=@docs/research/study.json --format=verify` reads a local file. For `corpus_research`, pass the recipe contents as described in the [MCP examples](MCP_EXAMPLES.md). |

Preserve the exact request and the raw result before asking an assistant for a summary. For each discrepancy, repeat one query on one edition with all filters removed. Report the first step at which the two procedures diverge.
