# Further Tashkeela classical witnesses

The second acquisition uses the exact Tashkeela v0.3 archive already pinned
in `tool/mirror_tashkeela.py`. The six additional entries are original
e-texts, not OCR output or generated pointing. The corpus declares GPL-2.0
and is separately downloadable Tier B; no App Store bundling or implicit
commercial training clearance. The source/editor of the vocalization has
not been independently established. Treat the printed readings as
unverified, not gold.

| Work | Century | Records | Words | Words with final mark |
|---|---:|---:|---:|---:|
| Ibn Ḥazm, Al-Muḥallā | 11 | 12,920 | 824,854 | 500,012 |
| ʿAbd al-ʿAzīz al-Buḫārī, Kašf al-asrār | 14 | 92 | 15,634 | 11,770 |
| Ibn Hišām, Al-Sīra al-nabawiyya | 9 | 8,900 | 276,988 | 206,908 |
| Al-Wāqidī, Al-Maġāzī | 9 | 3,706 | 253,416 | 185,647 |
| Al-Šāfiʿī, Al-Umm (extract) | 9 | 43 | 7,030 | 5,225 |
| Al-Ṣaḥīfa al-saǧǧādiyya (attributed) | early | 471 | 27,300 | 21,054 |

The al-Muḥallā source header identifies Dār al-Fikr and Raqamiya. The Sīra
and Maġāzī headers name al-islam.com and declare vocalization with pagination
corresponding to a printed edition. Their exact editions and completeness
remain unverified. The opening of Kašf al-asrār matches
[the Bazdawī commentary](https://app.turath.io/book/9062?page=1); this is a
short extract with no confirmed edition. None of these source markings is
guaranteed correct.

The importer now checks normalized header notices that explicitly indicate
automatic vocalization. A notice that a file was prepared automatically
by Shamela does not establish that its vocalization was generated. Many
other large legal works in the archive do explicitly declare automatic
vocalization and are excluded. Modern named editions with uncertain rights
were deferred.

Local tests passed, including the archive and per-member digests, the
licence-tier checks, byte checks on generated records and a collision-free
merge with the existing HF catalog. All nine previously mirrored editions
were reproduced unchanged. The [publication workflow](https://github.com/CrispStrobe/CrispFolio/actions/runs/52235756381) passed. The six reading CSVs and six original source files were independently downloaded and matched byte for byte at HF revision `d8a3617712e58f884c149fa19067125a92e490b5`. The manifest flags all six Tier B, not store-eligible and not commercial training candidates. Reader URLs pin that revision and each CSV hash.
