# Historical dictionaries and concordances

This audit distinguishes the named print edition, the digital files, and permission to reuse those files. A catalogue listing alone establishes none of the rights to republish a transcription. A Public Domain Mark (PDM) is a status statement. CC0 is a separate dedication. Apply the [project tiers](../PLAN.md) to each specific file and retain its attribution.

## Georges

The reader links to [the individual Georges article](https://poliorcetes.github.io/Georges-Lateinisch-Deutsch/#georges_013203) on explicit request. The [four JSON files](https://github.com/Poliorcetes/Georges-Lateinisch-Deutsch/tree/12133d2db3984d951fa40942a836130cb64469fe) lack a documented transcription history. Their numeric IDs are specific to that site. Do not copy their contents or use their article boundaries to construct a different edition. [Permission given by Zeno to another project](https://www.kit.gwi.uni-muenchen.de/wp-content/uploads/LoI_Georges.pdf) does not cover us. The provenance of the GitHub transcription remains unknown.

| Witness | Evidence and integration decision |
| --- | --- |
| [ETH-Bibliothek Zürich, Rar 45845](https://doi.org/10.3931/e-rara-102286), Leipzig 1843 | **Preferred Latin → German source.** [I, A–J](https://www.e-rara.ch/zut/content/titleinfo/28179890) and [II, K–Z](https://www.e-rara.ch/zut/content/titleinfo/28180910) both carry PDM 1.0 and offer OCR, ALTO and IIIF. Cite Karl Ernst Georges, title, Leipzig 1843, institution, shelfmark and DOI. ETH requests notification and a copy or URL on reuse. No notification has been sent. |
| [Göttingen PPN855118180](https://gdz.sub.uni-goettingen.de/de/id/PPN855118180), 1870 | PDM 1.0, **German → Latin**, K–Z only. The [METS](https://gdz.sub.uni-goettingen.de/mets/PPN855118180.mets.xml) gives the direction, volume, shelfmark and rights. CC0 describes metadata. Obtain A–J before advertising complete coverage. |
| Toronto, Robarts, 1869, [I](https://archive.org/details/ausfhrlichesla01geor/page/n7/mode/2up) and [II](https://archive.org/details/pt2ausfhrliche01geor) | Latin → German. Title pages show the sixth edition. Useful for collation. No explicit licence in the [item metadata](https://archive.org/metadata/ausfhrlichesla01geor). Hold digital reuse under our documented-rights criterion. |
| [BSB 11644711](https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb11644711/manifest), 1880 | The IIIF manifest marks this I–Z scan [NoC-NC](https://rightsstatements.org/vocab/NoC-NC/1.0/). The same marker occurs in the manifests for the [historical list](https://de.wikipedia.org/wiki/Lateinisch-deutsches_und_deutsch-lateinisches_Handwörterbuch) IDs 11105135, 10586700, 11105172, 11105173, 10586698, 10586699, 10625426 and 10625427. Keep links. |
| [1913–18](https://catalogue.nli.ie/Record/vtls000398937) | Distinct expanded edition revised by Heinrich Georges. Print is public domain. No verified reusable digital file found in this review. |

## Other Latin resources

The [Zürich resource list](https://www.ub.uzh.ch/apps/fachinformationen/de/api/collection/397.html?version=1.0) points to Zeno for Georges and Perseus for Lewis & Short. [FU Berlin](https://www.geisteswissenschaften.fu-berlin.de/we02/studium/links/latein/index.html) lists a campus-access Georges service. A library subscription, an external link to Orbis Latinus or Forcellini, or [free TLL PDF access](https://thesaurus.badw.de/tll-digital/tll-open-access.html) supplies no blanket redistribution grant. Keep these services external pending file-specific evidence.

[Perseus lookup for creo](https://www.perseus.tufts.edu/hopper/resolveform?type=exact&lookup=creo&lang=la), [Greco-Roman collection](https://www.perseus.tufts.edu/hopper/collection?collection=Perseus:collection:Greco-Roman), [Scaife ATLAS](https://atlas.perseus.tufts.edu/dictionaries/) and [PerseusDL lexica](https://github.com/PerseusDL/lexica/tree/1c34cdf756c63cf37db61bd366d733431dbd7aa0/CTS_XML_TEI/perseus/pdllex/lat) confirm two separate English dictionaries. No German Georges source was located there.

- Lewis & Short (1879) is already in CrispFolio. Preserve the terms of the exact source revision.
- Charlton T. Lewis, *An Elementary Latin Dictionary* (1890), [Perseus Digital Library](http://www.perseus.tufts.edu/), [TEI XML](https://github.com/PerseusDL/lexica/blob/1c34cdf756c63cf37db61bd366d733431dbd7aa0/CTS_XML_TEI/perseus/pdllex/lat/viaf2845558/viaf001/viaf2845558.viaf001.xml#L11260), SHA-256 `f6087b2fcfc0d10d4a74a946bcbb45ded41b1e68ce112a39eb5b95817475195e`. Counted 17,582 entry tags, including `n3726` for *creo*. **Tier B**, CC BY-SA 4.0. Preserve individual citation and source links, mark changes, share adaptations under the same terms and offer corrections to Perseus as specified in the [README](https://github.com/PerseusDL/lexica#readme). Keep it independently installable.
- [Ingerslev, ETH Rar 43608 vol. I](https://www.e-rara.ch/zut/content/titleinfo/26789026), Latin → German, PDM. [OCR](https://www.e-rara.ch/zut/download/ftpack/plain/26789026) SHA-256 `6a058a2653dbd117254b4e082eecf0096c7034234cac9ad31dc8f64b461b699d`. Line 6436 begins the verb, 6437 the name. Keep senses and identifiers independent across dictionaries.
- [Elyot 1538](https://github.com/textcreationpartnership/A21313/blob/689a801203c938ac3384beca6c745b5fbbdf1fe5/A21313.xml#L24-L33), Latin → early modern English. CC0 for the keyed TEI. Preserve historic spelling.

## Other language pairs

| Direction | File-level evidence and next use |
| --- | --- |
| Greek → English | [Abbott-Smith](https://github.com/translatable-exegetical-tools/Abbott-Smith/blob/8c00cb244761aa23659421a8cbbbf7a3b27b7d59/README.md#source-and-copyright) expressly marks the encoded XML public domain. Use the TEI only. |
| Greek → German | Pape, 1864, Marburg. PDM in [vol. I METS](https://archiv.ub.uni-marburg.de/eb/2023/0075/mets-11302.xml) and [vol. II METS](https://archiv.ub.uni-marburg.de/eb/2023/0070/mets-11278.xml). Segment Greek and Fraktur by column. Distinguish from the 1880 edition. |
| Hebrew → English | [Open Scriptures](https://github.com/openscriptures/HebrewLexicon/blob/21c9add13bc727d3a951361778e97e3ff7afd1ce/readme.md) CC BY 4.0 for the files. [HebrewStrong.xml](https://github.com/openscriptures/HebrewLexicon/blob/21c9add13bc727d3a951361778e97e3ff7afd1ce/HebrewStrong.xml) has 8,674 identifiers, including Aramaic and names. Preserve these distinctions and separate from the existing BDB. |
| Hebrew → Greek | [Hatch–Redpath index p. 226](https://commons.wikimedia.org/wiki/File:HatchRedpath3-4Heb-226.png) and [Greek p. 1154](https://commons.wikimedia.org/wiki/File:HatchRedpath2-16pi-1154.png), public-domain scans. Index a concordance by stem, Greek entry, number and verse. Avoid assigning one universal gloss to a Hebrew root. |
| Persian → English, Arabic → English | [Wikidata Lexemes](https://www.wikidata.org/wiki/Wikidata:Database_download#License), CC0. Keep direct sense definitions and IDs. Concept labels are insufficient. Public-domain scan candidates include [Sen](https://commons.wikimedia.org/wiki/File:A_dictionary_in_Persian_and_English,_with_the_pronunciation_of_Persian_words_in_the_Roman_character_(IA_dictionaryinper00ramduoft).pdf) and [Steingass](https://commons.wikimedia.org/wiki/File:The_student%27s_Arabic-English_dictionary._-_(IA_cu31924026873194).pdf). |
| Arabic → German | [Wahrmund vol. I](https://commons.wikimedia.org/wiki/File:Handwörterbuch_der_neu-arabischen_und_deutschen_Sprache_(IA_handwrterbuch01wahr).pdf), public-domain scan. Verify remaining volumes and script direction before extraction. |
| Persian → German | No substantial cleared digital source verified here. Keep this gap open. |

## Reproducing the samples

The [evidence fixture](../tool/data/lexicon_evidence.json) contains independent excerpts and a few concordance references. It is excluded from app assets. Run `python3 tool/check_lexicon_evidence.py --sources` for source URLs and filenames. Save the original responses in a separate directory and run `python3 tool/check_lexicon_evidence.py --folder PATH`. The checker verifies the pinned OCR and image digests, the catalogue markers, the IIIF page and OCR anchors. It does not certify the transcription.

On [column 989](https://www.e-rara.ch/i3f/v20/28180404/0,0,1000,1900/full/0/default.jpg), compare OCR lines 14007–14009 with the type. The verb *crĕo* and the name *Crĕo od. Crĕon* share a folded form. Preserve both, including their different parts of speech. Map the inflected *creavit* to the verb. Store image coordinates, original OCR and subsequent corrections separately.

In Hatch–Redpath the Hebrew index sends ברא qal to 1154a. There the key 5a under ποιεῖν points to ברא, while 33a points to עשה. Genesis 1:1 and 1:21 have 5a, while 1:7 has 33a. Preserve the printed infinitive and the normalized lemma ποιέω as separate fields.
