# Independent translation review (MTP-07)

This offline maintainer tool compares two independent translations of the same original. Neither model receives the other translation, an answer key, the glossary, the work title or the passage anchor. A human reviewer still decides whether the rendering is faithful. Nothing is published or used for training.

## Start with the pinned Sanskrit source

Use Python 3.11+ and the local SARIT TEI from the reviewed catalogue. The export validates the edition hash, licence and structure using `mirror_mtp_sarit.py`. It selects 194 numbered base-text quotations whose printed labels agree with the XML IDs. A single terminal period is accepted and the original XML ID is retained. The export excludes unnumbered passages, commentary and reference labels. Treat this as a subset. Keep this Tier B batch and any derivatives with their attribution and applicable share-alike terms outside Tier A.

```sh
python3 tool/mtp_sutra_batch.py /path/to/patanjalayogasastra.xml --target en > /tmp/yoga.json
```

With a local Dart SDK and two independently trained, licensed Marian GGUF files for the exact language pair and script, run the following command from the repository root. The names and paths are placeholders. The default adapter uses the existing CrispFolio Marian engine. No model files are supplied. Do not assume a modern Greek model handles Ancient Greek or a Devanagari model handles IAST.

```sh
python3 tool/mtp_verify.py /tmp/yoga.json \
  --translator family-a /path/to/first.gguf \
  --verifier family-b /path/to/second.gguf > /tmp/yoga-review.json
```

Both model choices are explicit. Matching model bytes or family labels abort before inference. Different hashes alone cannot establish independence. Check training lineage, language direction, model licences and suitability before use. For multilingual Marian weights, use the model's target token code without angle brackets. The source language is determined by the weights. No provider API, model download or telemetry is used by these tools.

## Other originals and historical parallels

The batch is UTF-8 JSON with `schema` 1, `source`, `target` (language code), `sentences` and an optional `reference`. See `fixture()` in `tool/test_mtp_verify.py` for a synthetic example.

- Each witness needs a distinct `id`, a shared `work`, `language`, `source_url`, `credit`, `tier`, `licence`, edition-file `sha256`, and `cleared` set to true. Use `kind` of `original` for the source and `historical-translation` for the parallel. Retain all required credits, changes and licence links. The narrow allowlist in `mtp_verify.py` deliberately excludes unknown, rights-held and no-derivatives sources.
- Each sentence needs a unique `anchor` and original `text`. Only add `historical` text with a cleared reference witness and `alignment` of `reviewed`. Omit the field where no reviewed parallel exists. Never treat a shared number alone as confirmation.
- Optional `terms` is a list of objects such as `{"source":"libros","targets":["books","volumes"]}`. Source terms must occur in the original. Whole-token matching is case-insensitive, preserves marks and does no stemming or sandhi analysis.
- Manually supplied metadata is an assertion by the curator. The generic verifier cannot prove a passage came from the declared file. Check the edition bytes, passage boundaries, territory and permissions independently before preparing a batch. Do not use protected Modern Translation Project texts, notes, audio or translations at any stage.

## Local adapters and reports

`--translator-adapter 'python3 /local/run.py'` and `--verifier-adapter` independently override the Dart adapter. The program appends the local model filename as the last argument. A trusted command runs once per batch per model with no shell. A custom program runs with your local privileges. Use only audited offline programs. This is not a network sandbox.

Each stdin line carries one JSON request like `{"id":0,"source":"la","target":"en","text":"Habeo 2 libros."}`. Return one stdout line per ID like `{"id":0,"text":"I have 2 books.","scores":[0.9,0.8,null,0.7]}`. Scores are optional word-level confidence values between zero and one. Put diagnostics on stderr. The timeout defaults to 600 seconds per model. Missing, duplicate, malformed and empty results fail the batch.

The report records edition metadata, batch and model hashes, source passage digests and both renderings. Every item stays pending review. Use these signals to prioritize human checks.

- Sentence token F1 measures shared words with repetitions. Reordering can yield 1 even when meaning changes. Wording differences are flagged independently. Optional historical F1 is reported separately for each model.
- Marian word scores are geometric means of selected piece probabilities. The sentence mean excludes unknown scores. These values are uncalibrated. They cannot establish accuracy.
- Term support is the fraction of outputs containing any accepted alternative. The report lists each match per model. Check missing terms, copied originals, numbers and negation manually. Number checks compare digit runs, so spelled-out quantities may trigger a flag.

Run `PYTHONPATH=tool python3 -B -m unittest discover -s tool -p 'test_mtp_verify.py'` for synthetic offline checks. Stub subprocesses test the adapter contract and blind evaluation. They give no evidence of model quality.
