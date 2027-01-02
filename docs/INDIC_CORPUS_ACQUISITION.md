# Indic corpus initial acquisition audit — 2026-12-30

Discovery only; no payload upload, reader pins, publication counts, training clearance, or claim of full text validation. See IND-01–03 and BUD-01–03 in PLAN.md.

## Ambuda

The repository [texts README](https://github.com/ambuda-org/texts/blob/main/README.md) states that grants vary by TEI header; hosting permission is not necessarily redistribution permission. The HF audits `mtp-ambuda-a01` and `mtp-ambuda-a02` record 29 and 9 Upaniṣad selections respectively, including Āruṇikopaniṣad and Praṇavopaniṣad. The HF folder `authors/upanishads/works` currently contains 38 work directories. Exact path searches do not establish full deduplication (aliases and renamed editions remain possible).

The following individual Ambuda pages state CC0 for their digital proofing exports. The print base/editor, source grant, editorial layers and quality checks still require independent review. Most new hymns derive from the 1961 Stotrārṇava and are not assumed store-safe on that basis alone; e.g. Śrīśivastotram 1 reports 6/10 and Śrītāṇḍavastotram 1 reports 4/8 source checks. Keep incomplete/provisional work out of the verified scholarly tier.

| Publisher slug | HF exact-path search |
|---|---|
| [devyupanishat](https://ambuda.org/texts/devyupanishat/) | No exact slug path found; reconcile aliases/hashes |
| [shrishivastotram-1](https://ambuda.org/texts/shrishivastotram-1/) | No exact slug path found; reconcile aliases/hashes |
| [shrisudarshanastotram](https://ambuda.org/texts/shrisudarshanastotram/) | No exact slug path found; reconcile aliases/hashes |
| [shrisubrahmanyabhujangastotram](https://ambuda.org/texts/shrisubrahmanyabhujangastotram/) | No exact slug path found; reconcile aliases/hashes |
| [shrishivastotram-2](https://ambuda.org/texts/shrishivastotram-2/) | No exact slug path found; reconcile aliases/hashes |
| [shritandavastotram-1](https://ambuda.org/texts/shritandavastotram-1/) | No exact slug path found; reconcile aliases/hashes |
| [shrishadananastuti](https://ambuda.org/texts/shrishadananastuti/) | No exact slug path found; reconcile aliases/hashes |
| [umamaheshvarastotram](https://ambuda.org/texts/umamaheshvarastotram/) | Already present: `authors/shankara/works/umamaheshvarastotram/ambuda-01c4fe04f6b9/sa-tei.xml` |
| [shrikrshnamangalam](https://ambuda.org/texts/shrikrshnamangalam/) | No exact slug path found; reconcile aliases/hashes |
| [shrimahadevastuti](https://ambuda.org/texts/shrimahadevastuti/) | No exact slug path found; reconcile aliases/hashes |
| [shrishivakamasundaryambadandaka](https://ambuda.org/texts/shrishivakamasundaryambadandaka/) | No exact slug path found; reconcile aliases/hashes |

Next: retrieve official XML and metadata from [downloads](https://ambuda.org/texts/downloads/), reconcile archive/member SHA-256 with all prior audits, confirm underlying text vs. modern editorial additions, keep proof status and exact credit, import through existing TEI reader. No conversion of a rendered web page into an allegedly preserved source XML. The official XML link for Devyupaniṣad was discoverable but raw bytes were not retrievable in this session.

## DCS

[Primary DCS site](https://www.sanskrit-linguistics.org/dcs/index.php?contents=impressum) states CC BY 3.0; [Ambuda sanitized parse data](https://github.com/ambuda-org/dcs/blob/main/README.md) states CC BY 4.0, attribution Oliver Hellwig, DCS 2010–2021. Retain source-specific grants, not a generic licence substitution. Source README blob a5e792602c4a3dc416683f53e53e4cab8b98d773. The complete file list visible on the repository page has fourteen txt files; first 12 lines of each were fetched, not full file bytes. Blob SHA refers to the source file, not SHA-256 of a reviewed payload. The sample contains a passage marker followed by three TSV fields (surface form, lemma, analysis), in source transliteration. Do not equate sandhi-resolved segmentation with an edited continuous reading.

| Source file | First passage ID | Source Git blob SHA | Sample TSV rows |
|---|---|---|---:|
| amarushatakam.txt | `AmrShtk.1` | `d25ffe9fd39f91b1157e61134ed06271c38eb5e2` | 11 |
| bodhicaryavatara.txt | `BoCa.1.1` | `9767a9fa9d8076b378c93d79c75474af7bbfd152` | 11 |
| caurapancashika.txt | `BiCaup.1` | `0cea3ad9d01d122ece7228b3f4721c5c839ee961` | 11 |
| hamsadutam.txt | `HamDu.1` | `20da37b2f7731e914c5d5e0b35e04b60cffada04` | 11 |
| kiratarjuniyam.txt | `Kira.1.1` | `c1c3086f0deb52cb009ea7e59c8faafd07c28aa8` | 11 |
| kokilasandesha.txt | `Kokila.1.1` | `11d73f1f2f588910f39399873e57dc285f0ed0af` | 11 |
| kumarasambhavam.txt | `Ku.1.1` | `27a1b2b129919981a9f335ab08b763531a2b1403` | 11 |
| mahabharatam.txt | `M.1.1.0` | `c1f5f65a04a649aa09f81315ebc6398c2ed81d9e` | 11 |
| meghadutam-kale.txt | `Megh.1.1` | `29715ccb516db25a911cddd028da396aada7681d` | 11 |
| mukundamala.txt | `KMuk.1` | `cdef8b6d7aa4e212283a2c3916a5bb3ad018b7b4` | 11 |
| ramayanam.txt | `R.1.1.1` | `25f575a0abb8efae99633c7f5ccd520a06139830` | 11 |
| rtusamharam.txt | `Rtu.1.1` | `c67f76943f58b98bd980de75bebac8a184c99c35` | 11 |
| saundaranandam.txt | `Saund.1.1` | `b35deb8d0a91870a3f6b5bcae7a094472b2b2f0f` | 11 |
| shatakatrayam.txt | `Shata.1.1` | `39ca9dd830b4bfb07ea273680261faccf4e54e9b` | 11 |

Next: choose Bodhicaryāvatāra, Saundarananda and Śatakatraya as pilots; retrieve full source files, compare with DCS CoNLL-U source and licensed continuous editions, and attach validated lexical evidence with explicit token offsets and confidence. HF path substring `dcs` yielded zero matches; this is not proof of no DCS-derived content. Keep independent edition identity separate.

## SuttaCentral

The canonical [Bilara publication register](https://github.com/suttacentral/bilara-data/blob/published/_publication.json) retrieved from the published branch contains 143 entries: 108 published, 35 not published, 106 of the published records declare CC0; scpub69 declares CC BY-SA 3.0, scpub64 has a false licence abbreviation. Counts are publication projects, not files or editions. The register contains multiple translator requests against AI use, including German-language notices. The [provider licensing statement](https://suttacentral.net/licensing) also requests no use for generative AI datasets. Conventional reader/segment ID navigation only; no training/evaluation/model-derived indexing or generic ML corpus export. Do not publish payloads until explicit reader-only handling and notices are verified. Preserve exact declared licences; distinguish third-party legacy editions and separate root-text sources as documented by [methodology](https://suttacentral.net/methodology).

No actual e-texts added in this audit. No HF write or hosted CI job requested.

## Follow-up full-source audit — 2026-12-30

**SuttaCentral is explicitly deferred from the HF dataset at the user's request.** Keep bibliography and source links only; no payload, corpus derived from it, or automatic publishing workflow.

### DCS annotation integrity

The thirteen retrieved original UTF-8 files match their previously recorded Git blob SHA-1 (hashing the Git blob header plus exact UTF-8 bytes), including all line endings and non-ASCII characters. The complete Mahābhārata parse file could not be retrieved. No token sequence was represented as a continuous source reading.

| Source | UTF-8 bytes | Passage IDs | Parse rows | Git blob |
|---|---:|---:|---:|---|
| bodhicaryavatara.txt | 384898 | 913 | 13713 | matched |
| saundaranandam.txt | 538084 | 1063 | 18985 | matched |
| shatakatrayam.txt | 246576 | 324 | 8688 | matched |
| amarushatakam.txt | 93024 | 106 | 3219 | matched |
| caurapancashika.txt | 32635 | 50 | 1183 | matched |
| hamsadutam.txt | 76378 | 100 | 2618 | matched |
| kokilasandesha.txt | 134753 | 162 | 4640 | matched |
| meghadutam-kale.txt | 99246 | 121 | 3371 | matched |
| mukundamala.txt | 26043 | 34 | 908 | matched |
| rtusamharam.txt | 95131 | 158 | 3130 | matched |
| kiratarjuniyam.txt | 545130 | 1040 | 18411 | matched |
| kumarasambhavam.txt | 303441 | 613 | 10236 | matched |
| ramayanam.txt | 7414730 | 18713 | 250660 | matched |
| **Total** | **9,990,069** | **23,397** | **339,762** | **13/13** |

Every file has zero duplicate or malformed passage IDs, empty passages, malformed TSV rows, empty columns and orphan token rows. Some individual grammatical feature values are empty or have freeform error markers (notably Amaruśataka and Rāmāyaṇa); preserve raw features and do not infer missing values. The [offline validator](../tool/audit_indic_dcs.py) checks exact UTF-8 blob, counts, layout and unknown/empty feature atoms against the [review registry](../tool/indic_dcs_review.json). Python verification was independently run against complete Caurapañcāśikā, Meghadūta (Kale), and Mukundamālā files (205 passages, 5,462 token rows); synthetic checks for byte drift, malformed and orphan rows, repeated IDs and unknown/empty features also passed. All thirteen complete files were independently checked for structural counts and exact git-blob SHA in the connector session. This is a parse-layer integrity result, not a morphology accuracy benchmark. Source-edition clearance and lexical overlay reconciliation remain necessary before publishing to HF.

### Additional SARIT header review

Individual grants and base editions were read directly from the SARIT XML headers. The following are findings, not new reader editions or a blanket licence for all SARIT files.

| File | Digital grant | Source edition/quality | Decision |
|---|---|---|---|
| [bana-kadambari](https://github.com/sarit/SARIT-corpus/blob/master/bana-kadambari.xml) | CC BY-SA 4.0 | Peterson 1883, Part I; OCR, automatic transliteration and spot correction | Tier B candidate, provisional OCR only |
| [bandimocana](https://github.com/sarit/SARIT-corpus/blob/master/bandimocana.xml) | CC BY-SA 4.0 | Lakhnau 1913; explicitly requires proofreading | hold scholarly tier |
| [jnanadasa-aparoksanubhava-tika](https://github.com/sarit/SARIT-corpus/blob/master/jnanadasa-aparoksanubhava-tika.xml) | CC BY-SA 4.0 | Lakhnau 1895, Sanskrit with Braj translation; explicitly requires proofreading | hold scholarly tier |
| [mahabharata-devanagari](https://github.com/sarit/SARIT-corpus/blob/master/mahabharata-devanagari.xml) | CC BY-SA 3.0 | Kumbakonam Southern recension, 1906–1910 as cited by TEI | priority Tier B candidate; review editors, volumes, raw file, apparatus and extent |
| [prasastapada-padarthadharmasangraha](https://github.com/sarit/SARIT-corpus/blob/master/prasastapada-padarthadharmasangraha.xml) | CC BY-SA 3.0 | Reprint of 1895 Dvivedin edition | existing HF witness under prasastapada/padarthadharmasangraha; compare hashes, do not duplicate |
| [kumarila-tantravarttika](https://github.com/sarit/SARIT-corpus/blob/master/kumarila-tantravarttika.xml) | CC BY-SA 4.0 | 1929, 1930, 1931; includes Subbāśāstrī edition notes | hold editorial rights/edition scope |
| [dasarupaka](https://github.com/sarit/SARIT-corpus/blob/master/dasarupaka.xml) | CC BY-SA 4.0 | multiple modern editions including 1969 | hold editorial rights |
| [madhusudanasarasvati-atmabodhaprakarana](https://github.com/sarit/SARIT-corpus/blob/master/madhusudanasarasvati-atmabodhaprakarana.xml) | CC BY-SA 4.0 | 1961 critical edition; introduction omitted | hold underlying editor rights |
| [nyayamanjari](https://github.com/sarit/SARIT-corpus/blob/master/nyayamanjari.xml) | CC BY-SA 4.0 | 1969–83 with editor's ṭippaṇī | hold editorial rights |
| [jitari-isvaravadimatapariksa](https://github.com/sarit/SARIT-corpus/blob/master/jitari-isvaravadimatapariksa.xml) | CC BY-SA 4.0 | sampled header insufficient for edition review | hold |
| [avayavinirakarana](https://github.com/sarit/SARIT-corpus/blob/master/avayavinirakarana.xml) | CC BY-SA 4.0 | Thakur 1974 critical edition | hold underlying rights |
| [asvaghosa-buddhacarita](https://github.com/sarit/SARIT-corpus/blob/master/asvaghosa-buddhacarita.xml) | CC BY-SA 4.0 | E.H. Johnston 1935 | hold exact edition clearance; reconcile other available Buddhacarita |

The additional Tarkarahasya file is based on Hideomi Yaita's 2005 critical edition and contains modern notes; hold despite SARIT's digital CC BY-SA 4.0 statement. Raw file samples confirmed that the Kādambarī and two Lakhnau witnesses have OCR provenance, not independently proofread editions. Source paths and original headers are retained for subsequent checks, not mirrored to HF.

### Ambuda correction

The existing [hold registry](../tool/mtp_ambuda_holds.json) explicitly lists Devyupaniṣad with SHA-256 `944a1d38615413eebf08a73194c947d361a8cded0a44dea1010fdd11b4538761` for unresolved/bracketed readings. Its absence from HF is expected. Treat it as a collation target, not a new unreviewed candidate. Note also the 108 already published Ambuda CC0 texts documented in MTP (including 38 Upaniṣads); do not duplicate them. The nine other unmatched hymn slugs still require original XML, proof status and editorial rights.
