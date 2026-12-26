# Optional Arabic readings from OpenITI

These eleven texts are available on request in the non-store catalogue. Search by Arabic title or transliteration. The source of each pack links to the exact Git revision. The [catalogue](../packages/folio_import/lib/src/catalogue/openiti.dart) pins the file size and SHA-256 before UTF-8 decoding. No corpus payload is bundled or mirrored on Hugging Face.

We apply the [OpenITI corpus licence](https://doi.org/10.5281/zenodo.10007820), [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/), as for al-Ġazālī in this catalogue. These are repository witnesses. The DOI identifies the corpus and licence, not a byte-identical archive. Keep the edition identifier, attribution, noncommercial and share-alike terms with any adapted reading pack. Store builds exclude these entries.

## Reading checks

All files passed a full download, digest check, import and reopening of the resulting pack. Across 40,620 passages there are 2,091,991 reader tokens. No supplied marks in U+064B–U+0652 occur in the eleven text bodies. Exclude these from vocalization labels and accuracy denominators.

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

## Editorial limits

The *Fihrist* is the Flügel edition (Leipzig, 1871–72). The *Asfār* file has nine numbered volume groups. Preserve their supplied sequence for citation. The *Ǧawhar* has only eleven large structural passages. Counts reflect source paragraphs and headings, not chapters or independent samples.

We selected existing digital library texts and omitted explicit OCR series. OpenITI cautions that [transcription quality varies](https://openiti.org/projects/OpenITI%20Corpus.html). The digitization history of individual files may be incomplete. These texts have not been collated against print. Modern notes and prefatory matter can occur. The reader joins continuation lines, maps page markers to annotations and removes the OpenITI AUTO prefix from heading labels.
