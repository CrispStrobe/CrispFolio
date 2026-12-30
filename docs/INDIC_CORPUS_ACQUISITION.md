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
