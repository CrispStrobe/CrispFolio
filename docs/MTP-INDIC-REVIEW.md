# Sanskrit source review · 29 December 2026

[Modern Translation Project](https://moderntranslationproject.com/sources/) informed the search. No translation or transcription from that project was acquired. The following decisions concern individual independent witnesses. A staged batch is available to readers only after a separate immutable revision receipt passes verification.

## Ambuda selections

The [Ambuda downloads](https://ambuda.org/texts/downloads/) contain works with different terms. I compared the [TEI archive](https://ambuda.org/texts/downloads/ambuda-xml.zip) with the [metadata export](https://ambuda.org/texts/downloads/metadata.json) dated 12 May 2026. Each selected file also matched the SHA-256 of its individual XML download in the metadata export. The registries preserve source URLs, dates, structure counts, print and digital credits, byte lengths and digests.

| Registry | Sanskrit witnesses | Basis for inclusion |
| --- | ---: | --- |
| `mtp_ambuda_a01.json` | 29 · 237,706 bytes | 23 from Adyar Library (1938), including the [Piṇḍa Upaniṣad](https://ambuda.org/texts/pindopanishat/), and six from Nirṇaya Sāgar Press (1948), including the [Māṇḍūkya Upaniṣad](https://ambuda.org/texts/mandukyopanishat/) |
| `mtp_shankara_a01.json` | 21 · 263,218 bytes | Works attributed to Śaṅkara in Sri Vani Vilas Press volumes 15 and 16 (1910), including [Ātmabodha](https://ambuda.org/texts/atmabodha/) and [Nirvāṇaṣaṭka](https://ambuda.org/texts/nirvanashatkam/). Attribution follows this edition and remains open to scholarly review. |

All 50 record Arun Prasad's digital work, direct export from Ambuda's proofing environment and an individual [CC0 1.0 dedication](https://creativecommons.org/publicdomain/zero/1.0/) in the TEI header. The metadata independently identifies the same licence, title, source year and publisher. The selected bodies contain the traditional text with structural markup and a colophon. The review excludes modern annotation, translations, scans and other matter from the printed volumes. The publisher's proof status is `p1`. I checked structure and endings without collating every reading against the print scans.

The export listed 90 Śaṅkara-attributed texts under CC0, with 28 in the short-treatise collection. Of those 28, the current selection excludes seven. [Aparokṣānubhūti](https://ambuda.org/texts/aparokshanubhuti/) and [Praśnottararatnamālikā](https://ambuda.org/texts/prashnottararatnamalika/) include supplied readings. [Ekaślokī](https://ambuda.org/texts/ekashloki/) and [Tattvopadeśa](https://ambuda.org/texts/tattvopadesha/) encode editorial alternatives. [Svātmaprakāśikā](https://ambuda.org/texts/svatmaprakashika/) has additional notes and supplied text. [Pañcīkaraṇa](https://ambuda.org/texts/pancikaranam/) has embedded quotation markup and a spelling discrepancy in the colophon. [Brahmānucintana](https://ambuda.org/texts/brahmanucintanam/) lacks a tagged colophon. These need textual review before extending the importer. Other collections were outside this selection.

## Buddhist and Jain candidates held for review

Ambuda's [Saundarānanda](https://ambuda.org/texts/saundaranandam/) is a third-party import with an unresolved availability field. Its [Bodhicaryāvatāra](https://ambuda.org/texts/bodhicaryavatara/) retains the GRETIL [noncommercial share-alike licence](https://creativecommons.org/licenses/by-nc-sa/4.0/) with an empty source bibliography. Neither qualifies for the CC0 batches.

The seven linked SARIT files below were inspected at commit `1eac9ee0b055c8d11147edac4a75c76008ccc363`. All declare [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) for the digital edition. That licence permits reuse with the applicable credit, licence, change notices and share-alike terms. The table distinguishes editorial and extraction questions that remain before inclusion. Note counts refer to parsed TEI body elements.

| Witness | Print edition and specific follow-up |
| --- | --- |
| [Aśvaghoṣa, Buddhacarita](https://github.com/sarit/SARIT-corpus/blob/1eac9ee0b055c8d11147edac4a75c76008ccc363/asvaghosa-buddhacarita.xml) | E. H. Johnston, Calcutta 1935. Strongest next candidate for a separate share-alike batch. SARIT and Peter Schreiner hold the digital credit. There are 1,020 verse groups, 13 English notes and no paragraph tags. The text ends at 14.31. Preserve that boundary and review the embedded variant and sandhi markers before producing a reading edition. |
| [Dharmakīrti with Manorathanandin](https://github.com/sarit/SARIT-corpus/blob/1eac9ee0b055c8d11147edac4a75c76008ccc363/pramanavarttikavrtti.xml) | Rāhula Sāṅkṛtyāyana, Patna, 1938–1940. The commentary and base work share one file with 2,413 notes. Identify the source of the notes, then map base verses to commentary before indexing them separately. |
| [Jitāri, Nairātmyasiddhi](https://github.com/sarit/SARIT-corpus/blob/1eac9ee0b055c8d11147edac4a75c76008ccc363/jitari-nairatmyasiddhi.xml) | Gudrun Bühnemann, Vienna 1982. Three German notes accompany the nine Sanskrit paragraphs. Check the provenance of those editorial additions and permission for the print-derived layer. |
| [Pūjyapāda, Sarvārthasiddhi](https://github.com/sarit/SARIT-corpus/blob/1eac9ee0b055c8d11147edac4a75c76008ccc363/pujyapada-sarvarthasiddhi.xml) | Phūlcandra Śāstrī, fifth edition, Delhi 1991. Jayandra Soni's digital edition excludes the printed Hindi translation. Review 63 notes and confirm the boundary of the modern editorial contribution. |
| [Hemacandra, Pramāṇamīmāṃsā and Vṛtti](https://github.com/sarit/SARIT-corpus/blob/1eac9ee0b055c8d11147edac4a75c76008ccc363/pramanamimamsa-and-vrtti.xml) | Sukhlalji Saṅghavi, 1938. The source description identifies an annotated print edition. Distinguish the historical commentary from the 861 notes and preserve Prakrit passages. |
| [Prabhācandra, Nyāyakumudacandra](https://github.com/sarit/SARIT-corpus/blob/1eac9ee0b055c8d11147edac4a75c76008ccc363/nyayakumudacandra.xml) | Mahendra Kumar Nyāyācarya, Bombay 1938–1941. There are 10,162 notes alongside the root text and commentary. Check their attribution and sample boundaries across the volumes. |
| [Mallavādin and Siṃhasūri, Dvādaśāra Nayacakra](https://github.com/sarit/SARIT-corpus/blob/1eac9ee0b055c8d11147edac4a75c76008ccc363/dvadasara_nayacakra.xml) | Muni Jambūvijaya, Bhavnagar, 1966–1988. The first of 9,050 notes explicitly identifies modern critical notes. Confirm coverage of those notes or locate a separately licensed base text. |

## Reproducing the review

Run the adjacent Ambuda and Śaṅkara mirror scripts with `--output` pointing to an empty staging directory. Optional `--cache` accepts a directory containing the two named publisher downloads. They select only registered members, enforce the edition and rights checks, and stop on mismatching member bytes. The archive digests describe the discovery snapshot. An unrelated archive update can leave every selected member intact.

For additional SARIT witnesses, retrieve the linked pinned XML and compare the header's title, credits, availability and source description with the body. Count elements inside the TEI body, excluding markup in comments. Preserve the deposited bytes and document any extraction separately. New witnesses need their own registry, attribution and revision receipt. A change to a previously released registry would invalidate its existing receipt.

## Additional hymns

Four Śrīveṅkaṭeśa hymns from the 1943 Tirupati edition and 35 hymns traditionally attributed to Śaṅkara from volumes 17 and 18 of the 1910 Sri Vani Vilas edition extend the initial 50. All selected files are first-pass proofing exports with matching CC0 declarations. The latter selection keeps 35 of 62 candidates after checking proof status, script, colophon, edition metadata and markup. It retains explicit original and corrected reading pairs. Other candidates remain outside the reader. Consult `tool/mtp_hymns_a01.json` and `tool/mtp_venkatesha_a01.json` for the individual witnesses.

## Additional Upaniṣads · 29 December 2026

The [second CC0 batch](../tool/mtp_ambuda_a02.json) adds six texts from the 1938 Adyar edition and three from the 1948 Nirṇaya Sāgar edition. The nine transcriptions are Advaita, Allā, Kālikā, Śrīvidyātāraka, Vajrasūcikā, Tripurā, Nārāyaṇātharvaśira, Vaṭuka and Nīlarudra. Allā follows the title in this digital edition. The catalogue category implies no judgment about a work’s date or traditional authority.

All nine are first-pass proofing exports. Together they retain nine editorial correction pairs. The reader fetches the original files unchanged from [HF revision 3141b87](https://huggingface.co/datasets/cstr/crispfolio-sources/commit/3141b87a16f4ced4cb097ee2f481775aef0644a3). The [remaining 39 candidates](../tool/mtp_ambuda_holds.json) need collation or further review. No held file is offered. Run `python tool/mirror_mtp_ambuda.py --batch a02 --verify-revision 3141b87a16f4ced4cb097ee2f481775aef0644a3` to verify the complete batch again.

## Additional works attributed to Śaṅkara · 29 December 2026

The [second Śaṅkara batch](../tool/mtp_shankara_a02.json) includes ten more first-pass Sanskrit transcriptions from the Sri Vani Vilas Press edition (1910, volumes 15–18). Ambuda declares CC0 separately in the XML and download metadata. Attribution follows the edition. The texts have not received independent collation.

| Works | Explicit addresses |
|---|---|
| Aparokṣānubhūti, Ekaślokī, Tattvopadeśa, Praśnottararatnamālikā | 144, 1, 87 and 67 stanzas |
| Subrahmaṇyabhujaṅga, Annapūrṇāṣṭaka, Yamunāṣṭaka (1), Śivānandalaharī, Śivapādādikeśāntavarṇanastotra | 33, 12, 8, 100 and 41 stanzas |
| Pañcīkaraṇa | Eight prose paragraphs, p1 through p8 |

Each numbered verse group opens as one passage. These local addresses do not establish correspondence to a translation. Earlier packs retain their original anchors. The XML preserves editorial alternatives. This batch admits supplied spacing, punctuation and Devanagari numerals. Nine other first-pass candidates remain outside the selection because of missing colophons, notes, unclear readings or mixed script.

Run `python tool/mirror_mtp_shankara.py --batch a02 --verify-revision bb1eaf862a2ac6b7e3a633ce8a2b2d26bd3b23d7` to check the immutable files, registry, catalogue and manifest.
