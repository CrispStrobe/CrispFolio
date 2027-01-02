# Four short exercises in the browser

[Open CrispFolio](https://crispstrobe.github.io/CrispFolio/) in a separate tab. These exercises use the English interface on a wide screen. Start with either language. The two Arabic exercises use the same passage, and the two Greek searches use the same edition.

| Question | Allow | Additional download |
|---|---|---|
| [Which vowel signs belong to the edition?](#1-arabic-vowel-signs) | 2 minutes | Font assets only if the sample is present |
| [Which word governs الرحمن?](#2-arabic-syntax) | 3 minutes | About 13 MB |
| [Where does λόγος occur in an inflected form?](#3-greek-lemma-search) | 3 minutes | About 21 MB |
| [How often is the spelling exactly λόγος?](#4-greek-exact-spelling) | 1 minute | None after exercise 3 |

Allow extra time for downloads and indexing. The observations below are from the public web reader on 2 January 2027. Edition revisions, model versions and the contents of your library can affect the results.

## 1. Arabic vowel signs

1. In **Texts → Downloaded and recent**, open **Al-Siyāsa (attributed)**. Look for the entry credited to al-Fārābī, Arabic Wikisource, revision 200583. If it is absent, try the title in **Filter library or search sources**, or start with exercise 3.
2. Read passage 2, **الغرض من الرسالة**. Note any signs already present. Keep the **Case endings** setting unchanged during the comparison.
3. Choose **Display → Classical prose vowels by the font** (Crisp Tashkeel Prose). Give the font time to load. Look for additional signs above and below the letters. In the tested reader the added signs appeared in blue.
4. Choose the same menu item again. Check that the added signs disappear and the original marks remain.

Which signs would you transcribe from this edition? A font can suggest a plausible reading without supplying evidence for what a particular witness contains. See [Fonts and readings](FONTS.md).

## 2. Arabic syntax

1. In passage 1 of the same text, select **الرحمن**, the third word of the opening formula.
2. In the study pane, check that the model is **CrispNLP v3 continued training (Arabic)**. Choose **Download CrispNLP v3 (13 MB) · Syntax** if prompted. The separately offered dictionary downloads are unnecessary here.
3. Once the analysis appears, expand **Syntax**. Follow the arrow on line 3 back to its proposed governor.

The model attached **الرحمن** (3) to **الله** (2) and labelled the relation *noun complement*. It attached **الرحيم** (4) to **الرحمن** (3). Would you attach the two epithets in parallel? Record your preferred analysis and the evidence for it. The model's labels describe its prediction, not an editorial decision.

If the model is unavailable in your build, see [browser model support](MODELS.md#passage-analysis). You can do the font exercise independently.

## 3. Greek lemma search

1. Return to **Texts**. Type `sblgnt` in **Filter library or search sources**.
2. Under **Individual downloads outside collections**, use the download arrow beside **Novum Testamentum Graece**. Check the description for **SBL Greek New Testament, with MACULA Greek morphology and glosses**. Wait for **Preparing for reading and search** to finish. The installed entry shows the opening of Matthew. Skip the download if it is already present.
3. Open **Search** in the main navigation. Select **All texts**, enter `lemma:λόγος` and click the magnifying glass in the field.
4. Under **Novum Testamentum Graece**, choose **All 318 passages** (the number may vary). Leave **The whole text** selected. Compare Matthew 5:32 and 5:37.

Matthew 5:32 has **λόγου** and 5:37 has **λόγος**. The first is a genitive, the second a nominative. Both have the same annotated lemma. A notice that another text lacks word analysis means that it was excluded from this query. It gives no evidence about the presence of the word there.

## 4. Greek exact spelling

In the edition results from exercise 3, replace the query with `text=λόγος` and click the magnifying glass again. Check that Matthew 5:37 remains and 5:32 drops out.

| Query in SBLGNT | Matching passages | Occurrences |
|---|---:|---:|
| `lemma:λόγος` | 318 | 330 |
| `text=λόγος` | 64 | 67 |

A passage can contain several occurrences. The second query also distinguishes accents and capitalisation, so the difference between the totals cannot be attributed to case inflection alone.

For a repeatable comparison, record the edition, scope and both queries. The results page offers **Export TSV** and **Export XLSX**. See [Getting started](GETTING_STARTED.md) for command-line equivalents and [Testing](TESTING.md) to report a discrepancy.
