# Optional Arabic readings from OpenITI

The readings documented here are available on request in the non-store catalogue. Search by Arabic title or transliteration. The source of each pack links to the exact Git revision. The [catalogue](../packages/folio_import/lib/src/catalogue/openiti.dart) pins the file size and SHA-256 before UTF-8 decoding. These packs fetch directly from OpenITI.

We apply the [OpenITI corpus licence](https://doi.org/10.5281/zenodo.10007820), [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/), as for al-Ġazālī in this catalogue. These are repository witnesses. The DOI identifies the corpus and licence, not a byte-identical archive. Keep the edition identifier, attribution, noncommercial and share-alike terms with any adapted reading pack. Store builds exclude these entries.

## Reading checks

The first eleven files passed a full download, digest check, import and reopening of the resulting pack. Across 40,620 passages there are 2,091,991 reader tokens. No supplied marks in U+064B–U+0652 occur in the eleven text bodies. Exclude these from vocalization labels and accuracy denominators.

| Author | Title | OpenITI source | Passages |
|---|---|---|---:|
| Ibn al-Nadīm | Kitāb al-Fihrist | [GRAR000030-ara1](https://github.com/OpenITI/0400AH/blob/dd614f4faa317f66cec1d29ccba85c3ba3024726/data/0385IbnNadim/0385IbnNadim.Fihrist/0385IbnNadim.Fihrist.GRAR000030-ara1) | 3,205 |
| Abū l-Ḥusayn al-Qudūrī | Muḫtaṣar al-Qudūrī | [Sham19Y0124336-ara1](https://github.com/OpenITI/0450AH/blob/00b7d8db5f29520b8041900c25daa218cd48b8bd/data/0428AbuHusaynQuduri/0428AbuHusaynQuduri.Mukhtasar/0428AbuHusaynQuduri.Mukhtasar.Sham19Y0124336-ara1) | 2,096 |
| Ibn Rušd | Bidāyat al-muǧtahid wa-nihāyat al-muqtaṣid | [Shamela0021739-ara1](https://github.com/OpenITI/0600AH/blob/b9d1ba7f5ebe8250b4a3df6f4e54d51eb2806b1f/data/0595IbnRushdHafid/0595IbnRushdHafid.BidayatMujtahid/0595IbnRushdHafid.BidayatMujtahid.Shamela0021739-ara1) | 8,292 |
| Ibn Qudāma | ʿUmdat al-fiqh | [Shamela0011315-ara1](https://github.com/OpenITI/0625AH/blob/b342ddefaa277e3b0e21c1f4cb82be8733d65cf1/data/0620IbnQudamaMaqdisi/0620IbnQudamaMaqdisi.CumdatFiqh/0620IbnQudamaMaqdisi.CumdatFiqh.Shamela0011315-ara1) | 1,128 |
| al-Nawawī | Minhāǧ al-ṭālibīn | [Shamela0012096-ara1](https://github.com/OpenITI/0700AH/blob/392e5507e87835ec4ecde5bb7845010074dea245/data/0676Nawawi/0676Nawawi.MinhajTalibin/0676Nawawi.MinhajTalibin.Shamela0012096-ara1) | 1,255 |
| Mullā Ṣadrā | al-Ḥikma al-mutaʿāliya fī l-asfār al-ʿaqliyya al-arbaʿa | [Shia004695Vols-ara1](https://github.com/OpenITI/1050AH/blob/c8c3aaa8994443c8ceb1ded0f5e3f7a5476e000a/data/1050SadrDinShirazi/1050SadrDinShirazi.HikmaMutacaliya/1050SadrDinShirazi.HikmaMutacaliya.Shia004695Vols-ara1) | 14,121 |
| Mullā Ṣadrā | al-Mabdaʾ wa-l-maʿād | [Shia004704-ara1](https://github.com/OpenITI/1050AH/blob/c8c3aaa8994443c8ceb1ded0f5e3f7a5476e000a/data/1050SadrDinShirazi/1050SadrDinShirazi.MabdaWaMacad/1050SadrDinShirazi.MabdaWaMacad.Shia004704-ara1) | 3,936 |
| Mullā Ṣadrā | Kitāb al-Mašāʿir | [Shia004705-ara1](https://github.com/OpenITI/1050AH/blob/c8c3aaa8994443c8ceb1ded0f5e3f7a5476e000a/data/1050SadrDinShirazi/1050SadrDinShirazi.Mashacir/1050SadrDinShirazi.Mashacir.Shia004705-ara1) | 240 |
| ʿAbd al-Ġanī al-Nābulusī | al-Ǧawhar al-kullī šarḥ ʿUmdat al-muṣallī | [ShamAY0036552-ara1](https://github.com/OpenITI/1150AH/blob/5405cc44f3e6d6abc352f1cf195d43fc2121bf71/data/1143CabdGhaniNabulusi/1143CabdGhaniNabulusi.JawharKulli/1143CabdGhaniNabulusi.JawharKulli.ShamAY0036552-ara1) | 11 |
| ʿAbd al-Ġanī al-Nābulusī | Kašf al-nūr | [Shia004516-ara1](https://github.com/OpenITI/1150AH/blob/5405cc44f3e6d6abc352f1cf195d43fc2121bf71/data/1143CabdGhaniNabulusi/1143CabdGhaniNabulusi.KashfNur/1143CabdGhaniNabulusi.KashfNur.Shia004516-ara1) | 139 |
| ʿAbd al-Ġanī al-Nābulusī | Taʿṭīr al-anām fī taʿbīr al-manām | [Shamela0001217-ara1](https://github.com/OpenITI/1150AH/blob/5405cc44f3e6d6abc352f1cf195d43fc2121bf71/data/1143CabdGhaniNabulusi/1143CabdGhaniNabulusi.TactirAnam/1143CabdGhaniNabulusi.TactirAnam.Shamela0001217-ara1) | 6,197 |

## Additional law and philosophy readings

These nine files add 12,311,471 bytes. Each source was checked for the OpenITI header, structural references and SHA-256. None of the nine bodies contains U+064B–U+0652. The earlier pack round-trip totals above cover only the first eleven. Preserve the BK1 identifier for the *Išārāt*. It does not establish completeness. The *Išārāt*, *Nihāya* and *Šarāʾiʿ* files lack tagged section headings.

| Reader ID | Author | Edition | Bytes |
| --- | --- | --- | ---: |
| `openiti-najat` | Ibn Sīnā | [النجاة · al-Naǧāt](https://github.com/OpenITI/0450AH/blob/00b7d8db5f29520b8041900c25daa218cd48b8bd/data/0428IbnSina/0428IbnSina.Najat/0428IbnSina.Najat.MP002-ara1) | 810778 |
| `openiti-risala-qayrawani` | Ibn Abī Zayd al-Qayrawānī | [الرسالة · al-Risāla](https://github.com/OpenITI/0400AH/blob/dd614f4faa317f66cec1d29ccba85c3ba3024726/data/0386IbnAbiZaydQayrawani/0386IbnAbiZaydQayrawani.Risala/0386IbnAbiZaydQayrawani.Risala.Shamela0011373-ara1) | 230941 |
| `openiti-isharat` | Ibn Sīnā | [الإشارات والتنبيهات · al-Išārāt wa-l-tanbīhāt (BK1)](https://github.com/OpenITI/0450AH/blob/00b7d8db5f29520b8041900c25daa218cd48b8bd/data/0428IbnSina/0428IbnSina.IsharatWaTanbihat/0428IbnSina.IsharatWaTanbihat.JK001037BK1-ara1) | 226647 |
| `openiti-tahafut` | Abū Ḥāmid al-Ġazālī | [تهافت الفلاسفة · Tahāfut al-falāsifa](https://github.com/OpenITI/0525AH/blob/54df944932a726b19c9fc93da4d68ce044a70bb6/data/0505Ghazali/0505Ghazali.Tahafut/0505Ghazali.Tahafut.Shamela0011055-ara1) | 486814 |
| `openiti-usul-sarakhsi` | al-Saraḫsī | [أصول السرخسي · Uṣūl al-Saraḫsī](https://github.com/OpenITI/0500AH/blob/c79a6985c2f9fca4fe062106470509bf7f8d31c9/data/0483IbnAhmadSarakhsi/0483IbnAhmadSarakhsi.Usul/0483IbnAhmadSarakhsi.Usul.Shamela0006301-ara1) | 2163547 |
| `openiti-hidaya` | al-Marġīnānī | [الهداية في شرح بداية المبتدي · al-Hidāya](https://github.com/OpenITI/0600AH/blob/b9d1ba7f5ebe8250b4a3df6f4e54d51eb2806b1f/data/0593BurhanDinFarghaniMarghinani/0593BurhanDinFarghaniMarghinani.HidayaFiSharhBidaya/0593BurhanDinFarghaniMarghinani.HidayaFiSharhBidaya.Shamela0011820-ara1) | 3377489 |
| `openiti-nihaya` | al-Ṭūsī | [النهاية · al-Nihāya](https://github.com/OpenITI/0475AH/blob/261c51d1e97ba6c02a35d6aeea88e91e9349f8c6/data/0460ShaykhTusi/0460ShaykhTusi.Nihaya/0460ShaykhTusi.Nihaya.Shia000041-ara1) | 1366689 |
| `openiti-mustasfa` | Abū Ḥāmid al-Ġazālī | [المستصفى · al-Mustaṣfā](https://github.com/OpenITI/0525AH/blob/54df944932a726b19c9fc93da4d68ce044a70bb6/data/0505Ghazali/0505Ghazali.Mustasfa/0505Ghazali.Mustasfa.Shamela0005459-ara1) | 1807610 |
| `openiti-sharai` | al-Muḥaqqiq al-Ḥillī | [شرائع الإسلام · Šarāʾiʿ al-Islām](https://github.com/OpenITI/0700AH/blob/392e5507e87835ec4ecde5bb7845010074dea245/data/0676IbnHasanMuhaqqiqHilli/0676IbnHasanMuhaqqiqHilli.SharaicIslam/0676IbnHasanMuhaqqiqHilli.SharaicIslam.Shia000057Vols-ara1) | 1840956 |

## Editorial limits

The *Fihrist* is the Flügel edition (Leipzig, 1871–72). The *Asfār* file has nine numbered volume groups. Preserve their supplied sequence for citation. The *Ǧawhar* has only eleven large structural passages. Counts reflect source paragraphs and headings, not chapters or independent samples.

We selected existing digital library texts and omitted explicit OCR series. OpenITI cautions that [transcription quality varies](https://openiti.org/projects/OpenITI%20Corpus.html). The digitization history of individual files may be incomplete. These texts have not been collated against print. Modern notes and prefatory matter can occur. The reader joins continuation lines, maps page markers to annotations and removes the OpenITI AUTO prefix from heading labels.

## Logic and philosophy

The five additional Tier B witnesses were checked against Git blob IDs and
SHA-256, imported and reopened. Each passage reference is unique in its pack.
The metaphysics witness is a separate transcription from the Arabic and
Latin Corpus edition. Do not silently substitute one for the other.

| Reading | OpenITI witness | Passages | Reader tokens |
|---|---|---:|---:|
| Ibn Sīnā, al-Siyāsa | JK001313 | 133 | 4,611 |
| Ibn Sīnā, al-Taʿlīqāt | Rafed0001723 | 1,178 | 63,892 |
| Ibn Sīnā, al-Šifāʾ, al-Ilāhiyyāt | MP001 | 375 | 90,789 |
| Ibn Sīnā, al-Šifāʾ, al-Manṭiq | JK010704 | 3,546 | 442,945 |
| al-Ġazālī, Miʿyār al-ʿilm | JK010716 | 615 | 48,601 |

The [logic witness notes](https://github.com/OpenITI/0450AH/blob/00b7d8db5f29520b8041900c25daa218cd48b8bd/data/0428IbnSina/0428IbnSina.ShifaMantiq/0428IbnSina.ShifaMantiq.JK010704-ara1.yml)
flag possible omissions around V01P239 and V01P322, repetition at V01P454–464
and uncertain page placement. The catalogue warns of gaps and repetition.
Keep this witness out of blind alignment evaluation. The EScr transcription
of Miḥakk al-naẓar is uncorrected OCR and was excluded.

## Graeco-Arabic historical editions

Four editions from the Digital Corpus for Graeco-Arabic Studies were checked against the edition descriptions, the bodies of the OpenITI files and their historical bibliographies. CrispFolio fetches the exact OpenITI release bytes as optional CC BY-NC-SA 4.0 downloads. All four passed catalogue import and pack reopening with unique passage references and zero importer warnings. [Pinned release](https://github.com/OpenITI/RELEASE/tree/cfc4157a3cf2054c0888f133970a4eaa3e22e58c) · [Edition rights review](GUIDE_ARABIC_RIGHTS.md#applying-german-terms-to-openiti-intake)

| Witness | Print basis | Passages | Page markers |
|---|---|---:|---:|
| Aristotle, *Poetics*, Abū Bišr Mattā’s Arabic translation | Margoliouth 1887, pp. 1–76 | 88 | 76 |
| Ibn Sīnā, *Al-Šifāʾ*, poetics section | Margoliouth 1887, pp. 80–112 | 23 | 33 |
| Hippocrates, *Prognostic*, Arabic excerpts preserved by al-Yaʿqūbī | Klamroth 1886, pp. 189–233 | 57 | 30 |
| Hippocratic Oath, Arabic witness preserved by Ibn Abī Uṣaybiʿa | Müller 1882, vol. 1, pp. 25–26 | 1 | 2 |

[Margoliouth print record](https://catalogue.bnf.fr/ark:/12148/cb31183554c) · [Prognostic source](https://www.graeco-arabic-studies.org/texts/compare/prognostic) · [Oath source and translator attribution](https://www.graeco-arabic-studies.org/view/hipp.iusiur-transl-ar1)

### Further historical texts

Nine more direct OpenITI downloads use the same release pin and licence. Print dates and editorial credits were checked against the underlying Graeco-Arabic Corpus records and historical bibliographies. The source scope is explicit for extracts. Each file was opened through its catalogue entry and reopened as a reading pack with unique references and zero importer warnings.

| Witness | Print basis | Passages | Page markers |
|---|---|---:|---:|
| Hippocrates, *Aphorisms*, al-Yaʿqūbī excerpts, attributed to al-Biṭrīq | Houtsma 1883, vol. 1, pp. 107–116 | 135 | 10 |
| Hippocrates, *Aphorisms*, Ḥunayn’s Arabic translation | Tytler 1832, pp. 1–65 | 768 | 65 |
| Ḥunayn ibn Isḥāq, letter on the Syriac and Arabic translations of Galen | Bergsträsser 1925, Arabic pp. 1–53 | 279 | 53 |
| Apollonius, *Conics*, Arabic definitions and selection from Book V | Nix 1889, pp. 4–16 | 10 | 13 |
| Aristotle, *On Interpretation*, Isḥāq ibn Ḥunayn’s Arabic translation | Pollak 1913, pp. 1–34 | 83 | 34 |
| Aristotle, *Categories*, Isḥāq ibn Ḥunayn’s Arabic translation | Zenker 1846 | 33 | 47 |
| al-Nayrīzī, Arabic commentary on Euclid, Book I | Besthorn and Heiberg 1897 | 104 | 93 |
| al-Nayrīzī, Arabic commentary on Euclid, Book II | Besthorn and Heiberg 1900 | 32 | 38 |
| al-Nayrīzī, Arabic commentary on Euclid, Book III | Besthorn and Heiberg 1905 | 85 | 74 |

The third Euclid file identifies Book III in its text header and body. OpenITI’s version note mistakenly calls it Book II. The catalogue uses the book number and print date from the upstream Graeco-Arabic Corpus. [Graeco-Arabic source catalogue](https://www.graeco-arabic-studies.org/texts) · [Bergsträsser print record](https://works.www.wellcomecollection.org/works/j357bdwz) · [Zenker print record](https://www.nli.org.il/en/books/NNL_ALEPH990031617230205171/NLI) · [Besthorn–Heiberg bibliography](https://ci.nii.ac.jp/author/DA12560851)
