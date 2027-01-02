# Georges 1843 scan extraction

Karl Ernst Georges, *Lateinisch-deutsches Handwörterbuch*, Leipzig, 1843.
ETH-Bibliothek Zürich, Rar 45845, [DOI](https://doi.org/10.3931/e-rara-102286).
[Volume I, A–J](https://www.e-rara.ch/zut/content/titleinfo/28179890) and
[volume II, K–Z](https://www.e-rara.ch/zut/content/titleinfo/28180910)
carry Public Domain Mark 1.0. Preserve this credit with derivatives.
See the [source review](../docs/LEXICON_SOURCES.md) for reuse requests. This
extraction is independent of later Georges editions and their databases.

## Reproduce

Use Python 3.11 or newer. From the repository root, save the two ALTO XML
files outside the repository. The command creates a new file each time.
Keep the originals for inspection and discard incomplete output on error.

```sh
dir="$(mktemp -d)"
for id in 28179890 28180910
do
  curl -fL "https://www.e-rara.ch/zut/download/ftpack/alto/$id" -o "$dir/$id.xml"
done
python3 tool/georges1843.py "$dir" "$dir/entries.jsonl"
python3 tool/georges1843.py "$dir" "$dir/ocr.jsonl" --ocr-only
python3 tool/audit_georges1843.py "$dir/ocr.jsonl"
python3 -m unittest discover -s tool -p test_georges1843.py
```

The importer verifies both SHA-256 pins, reads one page at a time, skips
front and back matter, separates the two columns using their physical
coordinates, estimates local indentation and recognizes grammar patterns.
Running heads, marks protruding into the margin and broken words need care.
OCR substitutions can create false lemmas or fuse adjacent articles. The
parser keeps unknown grammar as X and treats extracted meanings and phrases
before author abbreviations as candidates. It cannot reliably identify all
languages in mixed German and Latin text.

## Records and corrections

Each JSON line records a volume and ALTO line based ID, head, lookup lemma,
part of speech, grammar, IIIF canvas URI and an array of senses. Each sense
has a local ID, label, German definition, example snippets and review flag.
The ordinal suffix belongs only to this extraction. Rebuild any dependent
index after changing the reviews, source or extractor. Never infer a
Lewis & Short section from these labels.

The field `ocr` preserves line breaks in the reconstructed text, including
hyphens. The original XML retains all discarded marks and ALTO metadata.
Each `lines` item contains page ID, ALTO line ID, x, y, width and height in
pixels. A line crossing the gutter has a .l or .r suffix. Retrieve an image
using `https://www.e-rara.ch/i3f/v20/PAGE/X,Y,WIDTH,HEIGHT/full/0/default.jpg`.

[Scan excerpts](data/georges1843_reviews.json) supply independent corrections.
Each group identifies a scan region and SHA-256, with a second region where
needed. Each article gives its inclusive line interval and a selection of
short definitions and citations. These are abbreviated excerpts checked
against the images by an AI agent. They have no human editorial sign-off.
Punctuation, quantity marks, capitalisation and whitespace may be normalized.
A selection can omit submeanings and continued text. The `explicit` map lists
zero-based positions of snippets containing the Latin target for each label.

Use only senses flagged `reviewed` for the experimental local helper. Each
`citation_modes` array parallels the `citations` array. Use `explicit` for
occurrence matching after verifying the form. A `fragment` can be a bare
object with no verb, an abbreviation or a placeholder. Keep any expansion
distinct from a quotation. A `candidate` has no scan check. Never expose
raw candidates as verified translations or use them as gold labels.

## Baseline

With the supplied excerpts the importer produces 33,688 distinct article
candidates (18,339 and 15,349), 63,646 sense rows and 54,454 snippets.
Twelve article selections from eight pages contain 67 checked sense excerpts
and 212 snippets. The JSONL SHA-256 is
`2b580738ad4f900dcc148db6ff35e97a05db4355b2b1e683f5f247afe4649f33`.

Before corrections the heuristic finds the exact start of 10 of those 12
articles. Eight have both expected endpoints and nine have the expected
folded lemma. Within matching articles the audit finds 36 of 67 German
excerpts as normalized substrings and 54 of 212 snippets as whole normalized
strings. The audit ignores accents, case, punctuation and spaces. These
are diagnostic counts on deliberately selected examples. They do not measure
corpus-wide recall, exclude false positives or establish correct assignment
to individual senses. Keep the candidate corpus separate until an independent
sample supports broader use.

## Mirrored candidate corpus

The full candidate extraction from both ETH PDM volumes is mirrored in
`cstr/crispfolio-sources` at commit `579ba337866a387d1685fefef0b2ab0a2c3464ab`
under `lexicons/a/georges-1843/`: `entries.jsonl` (42,432,174 bytes,
SHA-256 `2b580738ad4f900dcc148db6ff35e97a05db4355b2b1e683f5f247afe4649f33`),
`Georges-1843-OCR.xml` (25,760,612 bytes, SHA-256
`b5930964fc46ef9eafc16c729fa3b96a516f6c33eb5402d43474864c3fc9f4b4`),
the 12-article reviewed sample `Georges-1843.xml` (27,496 bytes, SHA-256
`149b89b5e336924579be2403ebc5379d41ee06f59445ee4cad5f2b67f2776d24`), and
`metadata.json`; receipt `tool/georges1843_published.json` records the
parent and file digests. `tool/mirror_georges1843.py` verifies and
republishes the staged files. The two volumes yield 33,688 candidate
articles, 63,646 senses and 54,454 snippets; 67 reviewed senses remain
separate from unreviewed OCR. The full 33,595-entry OCR TEI is now published
as the catalogue candidate pack `georges-1843` (21.2 MB, HF
`1f93780a1c750172e2330b210f12f804bac3f249`, labelled `needs_review`); the
reviewed 12-article extract and 22-entry scan sample remain separate. Use
only `reviewed` senses as checked text; the mirrored corpus is
provenance-preserving candidate OCR, not a gold-label lexicon.

## Local import and contextual suggestions

Use the generated JSONL directly with the [CrispNLP Georges helper](https://github.com/CrispStrobe/CrispEmbed/blob/d1da9d999cc28fd393c25d16c4d0d37dff6abe68/tools/nlp/GEORGES.md). This uses the shared WORDS morphology, trains local Latin BERT sense prototypes and keeps multilingual Lewis & Short alignment suggestions in a separate review file. With the helper running, open **Study this sentence → Glosses** and send the sentence to local Latin BERT. Choose **Georges 1843 (DE)** if Lewis & Short is also installed. The margin compares the two best mean cosine scores. A larger gap means the examples favored one sense more strongly. The reader does not replace the edition or the reader's own glosses.

To read the scan excerpts independently of the model, import the following XML as a TEI dictionary with Latin headwords.

```sh
python3 tool/georges_tei.py "$dir/entries.jsonl" "$dir/Georges-1843.xml"
```

The default export has 12 articles. For local transcription work only, add --include-ocr and choose a different output filename. The experimental XML retains 33,595 records with a nonempty lemma and at least one sense. Labels distinguish unchecked OCR from scan excerpts in the reader, and source notes identify pages. Keep the full JSONL for geometry, omitted records, original text and correction history. These extracts and the independent [22-entry reading sample](georges1843/README.md) overlap. Their sense numbering is local to each selection.

To exercise live integration from app/ with both indexes running and an unpacked Lewis & Short dictionary, run the following.

```sh
flutter test --dart-define=GEORGES_LIVE=true --dart-define=LATIN_LS_PACK=/path/to/lewis-short.folio test/local_bert_live_test.dart
```

The Chromium widget test accepts the re-encoded bundled XML through a test AssetBundle because the Flutter browser test server omits the application asset directory. Run from app/ with the shared browser.

```sh
CHROME_EXECUTABLE="$PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH" flutter test --platform chrome --no-pub --dart-define="GEORGES_SAMPLE_BASE64=$(base64 <assets/georges-1843-sample.xml | tr -d '\n')" test/latin_dictionary_test.dart test/latin_sentence_test.dart
```

The development run produced 176 candidate Lewis & Short links for 61 scan-checked Georges senses, including 22 links with a matching normalized quotation or fragment. With unchecked OCR included the review queue grew to 56,261 links for 27,486 sense records. These counts do not measure correctness. The default helper does not consume any of these links.

## Additional Latin spans and a second sample

Some articles put the German explanation between a Latin example and its author. With --latin-words the importer also checks earlier comma-separated spans in the same clause. It requires two or more words recognized by WORDS and excludes common German function words. This is a review aid. It can miss legitimate forms or recognize German fragments as Latin. The candidate additions leave the original definitions, article boundaries, sense IDs and checked records intact.

Use the same directory as above with the unmodified entries.jsonl and ocr.jsonl. Set CE to a CrispEmbed checkout with the crisp_language dependencies installed.

```sh
dart --packages="$CE/packages/crisp_language/.dart_tool/package_config.json" "$CE/tools/nlp/georges_forms.dart" --ocr "$dir/ocr.jsonl" > "$dir/latin-words"
python3 tool/georges1843.py "$dir" "$dir/extended-ocr.jsonl" --ocr-only --latin-words "$dir/latin-words"
python3 tool/audit_georges1843.py "$dir/extended-ocr.jsonl"
python3 tool/georges1843.py "$dir" "$dir/extended.jsonl" --latin-words "$dir/latin-words"
dart --packages="$CE/packages/crisp_language/.dart_tool/package_config.json" "$CE/tools/nlp/georges_forms.dart" "$dir/extended.jsonl" > "$dir/extended-forms.jsonl"
python3 "$CE/tools/nlp/georges_review.py" "$dir/entries.jsonl" "$dir/extended.jsonl" "$dir/extended-forms.jsonl" > "$dir/review.jsonl"
```

On both raw volumes this added 10,906 candidates to the existing 54,380. The scan comparison found 71 of 212 selected snippets instead of 54. This is a recovery count, not precision. The queue identifies 171 additional lemma and word-class pairs for inspection.

Use --second-sample without --ocr-only for four further AI-checked article excerpts from the queue. These remain outside the default preparation. The [scan regions and digests](data/georges1843_second_sample.json) cover *admiratio*, *miseria* and two distinct entries for *saltus*. The OCR pass found 20 of their 25 snippets compared with 13 originally. Selection from the queue favors articles with more detected examples, so these four are not an independent random sample.

```sh
python3 tool/georges1843.py "$dir" "$dir/second.jsonl" --second-sample
dart --packages="$CE/packages/crisp_language/.dart_tool/package_config.json" "$CE/tools/nlp/georges_forms.dart" "$dir/second.jsonl" > "$dir/second-forms.jsonl"
```

Use a separate model directory containing the Latin BERT source files for this trial. Prepare with --entries pointing to second.jsonl and --forms pointing to second-forms.jsonl. Pass --second-sample to the CrispNLP evaluator to test the additional lemmas.

## Real passage checks

The [CrispNLP evaluation](https://github.com/CrispStrobe/CrispEmbed/blob/9e50fc5a3/tools/nlp/GEORGES.md#clementine-passage-evaluation) drew 42 Clementine verses from the latVUC USFM archive. Provisional AI labels identified 24 targets with one indexed sense. Three received a correct suggestion, all for *creo*. The predictor abstained on the remaining 21. Of eight ambiguous examples one received a suggestion. The two missing senses and eight mistaken lemma candidates received none. Keep the current threshold pending independent review.

To check Folio’s own target selection, run the linked evaluation with `--reader-fixture /tmp/georges-reader.json`. From app/ run the following command.

```sh
flutter test --no-pub --dart-define="GEORGES_PASSAGES_BASE64=$(base64 </tmp/georges-reader.json | tr -d '\n')" test/latin_sentence_test.dart
```

This offline widget test uses the selected word’s actual Folio token index. It checks UTF-8 ranges in emitted requests, excludes mismatched lemma candidates and requires each successful model target to be present once. It tests reader selection separately from model accuracy. The predictor receives whole verses in the evaluation while Folio sends individual sentences.

## Verb challenge

Use the [shared challenge command](https://github.com/CrispStrobe/CrispEmbed/blob/fcdefea44/tools/nlp/GEORGES.md#verb-challenge-across-the-vulgate-and-perseus) with the two Perseus files to generate a combined local fixture. Run the same Flutter command above. It exercises 70 passages, including forms of *lex* that must not be sent as *lego*.

Before the scoring repair, the helper abstained on all 24 genuine verb uses and four false candidates. The mean score never put an accepted sense first. The closest individual citation matched four cases. The scope and confidence threshold remain unchanged. The labels are provisional and the challenge is deliberately selected for difficult cases.

## Corroborating sparse senses

Use [CrispNLP b3d390b58 or later](https://github.com/CrispStrobe/CrispEmbed/blob/b3d390b58/tools/nlp/GEORGES.md#single-citation-leaders) for both the helper and fixture export. Existing indexes work. Restart the helper after updating its Python source. Regenerate the combined fixture using the verb challenge command with the updated evaluator. From app/ with both local indexes available, run

```sh
flutter test --no-pub -j1 --dart-define=GEORGES_LIVE=true \
  --dart-define=LATIN_LS_PACK=/path/to/lewis-short.folio \
  --dart-define="GEORGES_PASSAGES_BASE64=$(base64 </tmp/georges-reader.json | tr -d '\n')" \
  test/local_bert_live_test.dart test/latin_sentence_test.dart
```

The live test compares the German definition with the evaluator output for matching targets and checks abstention on false candidates. The offline test verifies automatic target selection or an explicit grammatical reading for ambiguous forms. A helper result from a full passage can differ from one generated for a single sentence.

The updated helper recovered three additional correct Clementine suggestions and two correct verb challenge suggestions. In the separate PROIEL set it gave five correct and one wrong suggestion on 22 singly labelled examples, compared with one correct and one wrong previously. Both versions confused personal affection with liking a thing in sentence 76881. These provisional AI labels still need independent review.

## Personal object checks

Rebuild the local helper index with the [updated WORDS export](https://github.com/CrispStrobe/CrispEmbed/blob/b05d28fe2/tools/nlp/GEORGES.md#personal-objects). Use the passage evaluator with `--affection --reader-fixture /tmp/georges-reader.json` and repeat the live command above. The fixture includes 29 additional Clementine passages. For the new fixture format the test also checks that the helper withholds a suggestion for every recorded abstention. The widget test checks local dictionary selection after an empty response, including that the reader sends only one request.

The helper withheld four previously incorrect meanings on the new development set. It still suggested only one correct meaning among 26 singly labelled examples. The other three passages have ambiguous labels. In the earlier PROIEL set it withheld the wrong suggestion for sentence 76881 and kept five correct ones. Two correct suggestions disappeared in dictionary citation testing. The results need independent review.

## Compare a selected word across dictionaries

Open a Latin word, choose **Study this sentence** and enable **Glosses**. With Lewis & Short installed, the local Latin BERT menu lets you compare Georges and Lewis & Short in one action. Start the joint helper as described above. Comparison sends the sentence to the two loopback endpoints in sequence. Either index can abstain independently. Georges links open the cited scan. A Lewis & Short heading must match an installed article and section at the exact occurrence.

With Latin WordNet installed in a compatible build, expand the WordNet row to review the selected lemma's readings for its part of speech. WordNet stays local. A possible WordNet sense is a lexical lead. It requires two distinct English terms unique to one compatible definition within the candidate set, matched to a predicted Lewis & Short heading. The checker excludes quoted examples and text after a colon. It does not equate the dictionaries' senses. A diagnostic over 201 helper keys found 282 resolvable section headings with WordNet entries. Testing all four supported parts of speech yielded only two leads, for *confero* and *tempero*. This is a coverage check before sentence prediction, with no independent correctness labels.

Use **Choose a dictionary** to select a single definition for one occurrence. Manual choices and supplied glosses take precedence. Closing the passage discards session choices. **Related passages** in word study also opens passage citations, dictionary backlinks and formatted references on demand.

## Reproduce the German parallel comparison

Use a local directory for the three source archives and derived text. Set `nlp` to CrispEmbed's tools/nlp directory containing the frozen Georges manifests. Run from the CrispFolio root after resolving the workspace dependencies.

```sh
archives="$(mktemp -d)"
for edition in latVUC deu1912 deuelo; do
  curl -fL "https://ebible.org/Scriptures/${edition}_usfm.zip" -o "$archives/$edition.zip" || exit 1
done
dart tool/georges_parallel.dart "$archives" "$nlp" > "$archives/parallel.json"
```

The exporter checks each archive digest, builds the catalogue packs locally and accepts only single reciprocal links from the reader's alignment code. Missing links remain null. For example, Vulgate Psalm 138.12 maps to 139.12 in both German packs. Matching verse boundaries do not guarantee that a particular word was translated. The output supplies whole verses for the [CrispEmbed evaluation](https://github.com/CrispStrobe/CrispEmbed/blob/main/tools/nlp/GEORGES.md#parallel-german-editions). No translation service is called.

## Align individual words and short phrases

After the verse export, run the following command using the same archives and manifests.

```sh
dart tool/georges_word_links.dart "$archives" "$nlp" > "$archives/word-links.json"
```

This offline experiment uses the core WordAligner and WordNumbers with folded forms. Each edition trains separately on reciprocal passage pairs. For runtime, take every fourth Vulgate passage by zero-based pack index when its length is at most 45 tokens and the translation has at most 55. Include all reciprocal benchmark pairs regardless of length or position. The model sees their words during unsupervised training. No sense labels or German answers are fed to it. It runs five lexical rounds and two order-sensitive rounds.

Each record identifies the translated reference. A non-null span gives the unique source token position, a zero-based half-open range of target tokens and their bidirectional link scores. The matching rule requires one occurrence of the specified Latin form ignoring case. With the default link threshold of 0.3, the exporter accepts one to three consecutive German words exclusively linked to that occurrence. A null span indicates an abstention. Scores concern word alignment only. The output contains local text and can be evaluated with [CrispEmbed's word-link comparison](https://github.com/CrispStrobe/CrispEmbed/blob/main/tools/nlp/GEORGES.md#word-and-phrase-evidence).

## Optional Latin and German morphology

To store experimental statistical word links in a translation using the ordinary Folio alignment command, use a Latin and German pack already in your library. The command writes links to the translation. Omit the morphology option to keep the default behaviour.

```sh
folio align vulgata luther --morphology=latin-german
```

In the reader, open **Word by word**, choose **Choose word aligner**, then select **Latin–German morphology**. The reader and CLI both skip automatic word and sentence model selection for this method. The CLI accepts `--model=none` and `--semantic=none`. To select a specific model, omit `--morphology`.

The mode works in either direction. It groups a Latin form only when the direct WORDS readings agree on one folded lemma. German keys use inflection families with a visible base and at least three observed forms. Ambiguous forms retain the usual prefix key. German families are spelling heuristics and can group unrelated words. Supplied token lemmas still take precedence. These keys affect alignment only.

For the reproducible sampled comparison, use the same local archives and manifests as above. The sample uses fewer training rounds than the full library command.

```sh
dart tool/georges_word_links.dart "$archives" "$nlp" --morphology > "$archives/morph-links.json"
```

Pass the resulting file instead of word-links.json to the [Georges comparison](https://github.com/CrispStrobe/CrispEmbed/blob/main/tools/nlp/GEORGES.md#alignment-with-morphology). This does not change installed packs.
