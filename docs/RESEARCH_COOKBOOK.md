# Six investigations in textual scholarship

[Compare interfaces](RESEARCH_INTERFACES.md) · [Record a reading](METHODOLOGY.md#record-a-reading) · [Teach a seminar](TEACHING.md#one-passage-two-kinds-of-evidence)

Choose one question. Keep an unaltered copy of the input and make a prediction before running the comparison. Browser exercises use the [public reader](https://crispstrobe.github.io/CrispFolio/). Shell examples assume the [installed CLI](GETTING_STARTED.md). Browser and native libraries are separate. The short readings below are observations to check against your own results.

## 1. Arabic philology

**Can the vowels decide where an epithet attaches?** Use the opening formula in *Al-Siyāsa (attributed)*, Arabic Wikisource revision 200583. Without this edition, [import the practice file](TRY_IT.md#prepare-the-arabic-example) and identify your observations as a classroom reconstruction.

1. Copy the first four words with the prose font option off. Mark the noun and the two following epithets. Sketch both a chain and two parallel attachments.
2. Follow the [font and syntax exercises](TRY_IT.md#1-arabic-vowel-signs). Keep case endings fixed. Transcribe each proposed head by token number. Record the displayed grammatical class separately from the dependency relation.
3. For a control on vowel selection, run the two Arabic commands in [the model comparison](MODELS.md#compare-six-proposed-readings) on ذهب الولد إلى المدرسة. Parse the first word as a verb and explain which final vowel you expect.

The earlier edition run gave 3 → 2 and 4 → 3. The imported sample gave 3 → 4 and 4 → 2. Record which text you used. In the control, Ichkil selected ذَهَبَ while CrispTashkeel also offered it as an alternative to ذَهَبِ. The control tests a different sentence. It cannot settle the attachment in the formula. Submit both diagrams and identify one decision that remains open even with vowels supplied.

## 2. Biblical Hebrew

**How much of a reading comes from the edition?** Begin with the consonants of Genesis 1:1, בראשית ברא אלהים. Keep the pointed text of your chosen edition out of view for the first pass.

```sh
folio get marks-older-hebrew
folio marks --language=hbo --model=marks-older-hebrew --words='בראשית ברא אלהים'
```

1. Record the first proposal and alternatives for ברא. The [earlier run](MODELS.md#compare-six-proposed-readings) flagged בָּרָא for review. How does the following noun constrain the grammatical analysis?
2. Collate against a named pointed edition of Genesis 1:1. Copy the consonants, vowel points and cantillation into separate columns. Exclude cantillation from a comparison of vowel points.
3. Repeat with a pointed donor available. Record whether the program cites a donor. If it does, distinguish the transferred reading from the first prediction.

For a separate tradition, compare the [rabbinic example](MODELS.md#compare-six-proposed-readings) רבי יהודה אומר. A preference for רִבִּי or רַבִּי requires evidence from that tradition. Keep its results separate from the Genesis collation.

## 3. Ancient Greek

**What is lost when accents are removed?** Compare John 1:1 in SBLGNT with this deliberately simplified input.

```sh
folio get marks-greek
folio marks --model=marks-greek --language=grc --words='εν αρχη ην ο λογος'
```

1. Compare the output with ἐν ἀρχῇ ἦν ὁ λόγος. Score breathing, accent, iota subscript and initial capital separately. Record any flagged choices, including agreements.
2. In the reader, open John 1:1 with a translation that renders the last two words as “the Word”. In **Word by word**, [choose a compatible aligner](MODELS.md#word-alignment-and-page-recognition). Record the proposed links for ὁ and λόγος. If no pair is installed, make a manual alignment and label it as such.
3. Test whether a search for the written form retrieves an oblique case. Use [Matthew 5:32 and 5:37](TRY_IT.md#3-greek-lemma-search) as controls.

Submit the links and both search results. The lemma query includes λόγου. An exact search for λόγος excludes it. A translation link to “Word” supplies no evidence for the accent assigned by the restoration model.

## 4. Reception history

**What connects the blood of Abel with the value of one life?** Read Genesis 4:10, Mishnah Sanhedrin 4:5 and Qurʾān 5:27–32 in named editions. First write down which texts mention blood, an individual life and a collective. Mark a motif as absent or uncertain where appropriate.

```sh
folio intertext-graph --ref=5:32 --chains=yes --format=tei
```

Inspect the [documented chain](INTERTEXT_RECEPTION.md) and its intervening sources. Compare the wording of the alleged parallel with the context of Q 5:32. Record the proposed relationship and the evidence given for each edge. Use a second translation to check whether a shared expression depends on a translator.

The graph supplies a curated hypothesis involving Sanhedrin 4:5. A path through the graph cannot date an intermediary. Submit a table distinguishing wording, motif and proposed transmission. Include one rival explanation, such as a shared interpretive tradition, and a source that might discriminate between the two.

## 5. Historical print

**Which errors would change a search?** Start with the [English practice image and reference](WEB_OCR.md#practice-with-a-known-transcription). Then choose one page of historical print you may reproduce. Record the shelfmark, page, image source and crop.

1. Transcribe five consecutive lines by hand before inspecting the recognition. Declare whether line-end hyphens, long s and ligatures are retained. Apply the same rule to the reference and the output.
2. Run [browser OCR](WEB_OCR.md) with the appropriate language. Save the raw result. In the practice text check the comma after “second” and the word “eleven”. For the historical page check column order before correcting characters.
3. Make a separate corrected copy. Search for a damaged word in both copies. Log the line, raw form, correction and grounds for the change. Leave unresolved letters marked.

For character error rate, divide the minimum number of single-character insertions, deletions and substitutions by the length of the reference. State how spaces and line breaks were counted. Report the two pages separately. The practice image tests the procedure only.

## 6. Corpus linguistics

**Does a change of case affect the distribution of a lemma?** [Import the two Latin samples](RESEARCH.md#try-a-complete-study). From the repository root run

```sh
folio search lab-target 'lemma:puer'
folio search lab-target 'text=puer'
folio concordance lab-target lemma:puer --format=csv
folio concordance lab-reference lemma:puer --format=csv
folio research --recipe=@docs/research/study.json --format=verify
```

Compare eligible sentences with a hit. In the [target](research/target.conllu), A.1 has puer and B.1 begins with Puer. The lemma occurs in two of two sentences. In the [reference](research/reference.conllu) it occurs in one of two. Exact lowercase matching removes B.1. Check the concordances for the phrase shared by the samples.

Report both fractions and the spelling that changed the result. These are four constructed sentences. The difference illustrates a counting decision and gives no estimate of an author's usage.
