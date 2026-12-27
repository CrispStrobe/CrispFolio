# Reading Arabic tafsīr

In Collections, choose **Arabic tafsīr** for verse-indexed texts or **Qurʾānic studies** for the accompanying books. Download a selection and open **Compare tafsīr** in the reader menu of a Qurʾān or commentary. Search the installed editions by author, century or subject. Select several titles to compare their passages. On wider screens they appear in two columns. Tap a source range to read it in context.

A source heading such as 2.1–5 remains a single passage. Each verse in the range finds it. A heading gives a reference, without implying that the author discusses each verse individually. OpenITI commentaries can lack paratext and pagination even when their headings span all 6,236 verses. Text outside the verse index uses sequential paragraph numbers except for the sura introductions (sura number) and Fawāʾid (source page).

In comparison, bold marks braced or ornamented spans, italics mark delimited notes and underlining flags a few common reporting verbs. The delimiters can also contain editorial material. Unmarked quotations, transmission chains, commentary and notes may remain interleaved. The seven thematic Bible links are editorial reading suggestions. They imply no historical dependence.

## Sources and limits

- [Tafsir Center for Quranic Studies](https://tafsir.net) supplies the [database](https://huggingface.co/datasets/tafsircenter/tafsir-mcp-data/tree/dbbfa77518a724a10e72d8d7fd48d2d36a50fa9e) under CC BY 4.0. The archive keeps ordered query results and the database digest. It omits seven markup-only al-Ṭabarī entries and four apparently clipped al-Baġawī entries from the reader. Variant readings omit Q 43:20 and 50:35 because of missing and repeated word keys. Recitation and orthography omit empty and placeholder notes while retaining word positions.
- [OpenITI](https://github.com/OpenITI/RELEASE) supplies 104 individual Arabic witnesses under CC BY-NC-SA 4.0. These require noncommercial use and share alike. They are optional downloads outside store builds. See each source URL and original file for its edition. Kāšānī is indexed by paragraph because his headings differ from the numbered verse witnesses.
- Audits count verse coverage separately from repeated text. Word statistics omit some delimited spans, then deduplicate complete blocks by Arabic tokens stripped of common vowel marks. Shared block counts compare with preceding works within the same release. Marked words contain at least one mark. Neither a full vocalization rate nor a clean training split follows from these figures. All variants remain unassigned for training.

## Reproduction

Run `python3 tool/mirror_tafsir.py primary` and `python3 tool/mirror_tafsir.py supplement --supplement` from the repository root with Python 3.12. The input pins live in the two source lists and the database checksum in the script. The second command reads the same database. For the third release, use the [publication script](https://github.com/CrispStrobe/CrispFolio/blob/9a79b71fa7e2b9024e30cf63a49d4d3244336f3b/tool/stage_commentaries.py) alongside the files in `tool/` and run `python3 tool/stage_commentaries.py expansion`. For the fourth release, put the [fourth publication script](https://github.com/CrispStrobe/CrispFolio/blob/8093708df04a6ec833519f1d82e93f5f77c17aeb/tool/stage_studies.py) in `tool/` and run `python3 tool/stage_studies.py later`. Compare all four audit digests with `tool/tafsir_releases.json`. To verify public files, put the corresponding immutable revision in each directory's `revision` file and run `python3 tool/publish_tafsir.py verify DIRECTORY AUDIT_SHA256` for each one. Only after all four checks succeed, run `python3 tool/index_tafsir.py primary supplement expansion later` and `python3 tool/generate_works.py . tafsir quran-studies`.

## Additional OpenITI commentaries

The 32 additions preserve the verse groups supplied by Altafsir via Alicia González Martínez (COBHUNI, Universität Hamburg) and OpenITI. The [release](https://github.com/OpenITI/RELEASE/tree/cfc4157a3cf2054c0888f133970a4eaa3e22e58c) marks all 32 as incomplete. Seven sets of headings span every verse. None has reliable print pagination. Authorship follows the source catalog and does not settle attribution or recension questions. The al-Ṣanʿānī file has a shortened author field, with ʿAbd al-Razzāq named in the title and OpenITI identifier. The named centuries follow the traditional author dates. These unpointed texts support comparison, with no supplied vocalization to use as gold labels.

| Author | Work | Groups | Verse keys |
|---|---|---:|---:|
| Muǧāhid b. Ǧabr (attributed) | Tafsīr Muǧāhid | 524 | 4326 |
| Zayd b. ʿAlī (attributed) | Tafsīr ġarīb al-Qurʾān | 2235 | 2352 |
| Muqātil b. Sulaymān | Tafsīr Muqātil | 1604 | 6235 |
| Sufyān al-Ṯawrī (attributed) | Tafsīr al-Ṯawrī | 606 | 634 |
| ʿAbd al-Razzāq al-Ṣanʿānī | Tafsīr ʿAbd al-Razzāq | 1947 | 2351 |
| Hūd b. Muḥakkam al-Hawwārī | Tafsīr Kitāb Allāh al-ʿazīz | 1655 | 6236 |
| al-Ḥibarī (OpenITI attribution) | Tafsīr al-Ḥibarī | 75 | 90 |
| al-Nasāʾī | Kitāb al-tafsīr | 448 | 590 |
| ʿAlī b. Ibrāhīm al-Qummī (attributed) | Tafsīr al-Qummī | 2772 | 4137 |
| al-Siǧistānī | Nuzhat al-qulūb fī ġarīb al-Qurʾān | 1766 | 1885 |
| Abū l-Layṯ al-Samarqandī | Baḥr al-ʿulūm | 1343 | 6236 |
| Ibn Abī Zamanayn | Tafsīr al-Qurʾān al-ʿazīz | 1147 | 6199 |
| Abū ʿAbd al-Raḥmān al-Sulamī | Ḥaqāʾiq al-tafsīr | 2048 | 2143 |
| al-Ṯaʿlabī | al-Kašf wa-l-bayān | 656 | 6233 |
| Makkī b. Abī Ṭālib al-Qaysī | al-Hidāya ilā bulūġ al-nihāya | 1673 | 6218 |
| al-Māwardī | al-Nukat wa-l-ʿuyūn | 1704 | 6236 |
| al-Wāḥidī | al-Waǧīz | 1144 | 5455 |
| Ibn al-Ǧawzī | Zād al-masīr | 2184 | 6236 |
| ʿIzz al-Dīn b. ʿAbd al-Salām | Tafsīr al-Qurʾān | 3665 | 3730 |
| Abū l-Barakāt al-Nasafī | Madārik al-tanzīl | 954 | 6236 |
| Niẓām al-Dīn al-Naysābūrī | Ġarāʾib al-Qurʾān | 356 | 6235 |
| Ibn Ǧuzayy | al-Tashīl li-ʿulūm al-tanzīl | 2631 | 5435 |
| al-Ḫāzin | Lubāb al-taʾwīl | 1532 | 6231 |
| Abū Ḥayyān | al-Nahr al-mādd | 595 | 6227 |
| al-Samīn al-Ḥalabī | al-Durr al-maṣūn | 4600 | 4672 |
| Ibn ʿArafa | Tafsīr Ibn ʿArafa | 275 | 275 |
| ʿAbd al-Raḥmān al-Ṯaʿālibī | al-Ǧawāhir al-ḥisān | 1497 | 6230 |
| Ibn ʿĀdil | al-Lubāb fī ʿulūm al-kitāb | 1905 | 6230 |
| al-Biqāʿī | Naẓm al-durar | 1356 | 6236 |
| al-Suyūṭī | al-Durr al-manṯūr | 2079 | 6234 |
| Abū l-Suʿūd | Iršād al-ʿaql al-salīm | 2283 | 6234 |
| al-Fayḍ al-Kāšānī | Tafsīr al-Ṣāfī | 1030 | 6236 |

## Later tafsīrs and earlier Qurʾānic studies

The fourth release adds nine commentaries in 30,732 verse groups and 29 studies in 64,575 segments. The source registry is `tool/tafsir_openiti_3.json`. All 38 are noncommercial, share-alike downloads. The exact [OpenITI 2025.1.9 release](https://doi.org/10.5281/zenodo.17767721) carries CC BY-NC-SA 4.0. The earlier frozen attribution records cite the 2023 release for those same terms. Their Git revisions identify the actual source bytes.

The nine Altafsir witnesses lack reliable print pagination and can omit introductory material. The al-Ṣāwī file names the underlying Ǧalālayn in the author field. Its title and OpenITI identifier identify the supercommentary. Al-Manār ends with a heading for Q 12:50–52. Its introductory material and divisions do not constitute a complete commentary. Author labels follow the catalog, with attribution qualifications where appropriate.

The other witnesses use OpenITI's cleaned texts. Editorial introductions, indices and footnotes may be absent. Numbers are sequential segments except in al-Firyābī, where all 190 source page markers follow their text. The archive retains the source markup. Reader copies remove formatting debris and render paired quotation markers as ornaments. Unresolved Latin shorthand in al-Firyābī and Abū ʿUbayd remains visible. This release adds no inferred vocalization.

| Author | Work | Segments | Verse keys |
|---|---|---:|---:|
| Muḥammad Rašīd Riḍā, drawing on Muḥammad ʿAbduh | Tafsīr al-Manār | 566 | 1648 |
| Sulṭān ʿAlī Šāh al-Ǧanābaḏī | Bayān al-saʿāda fī maqāmāt al-ʿibāda | 5042 | 6235 |
| Muḥammad b. Yūsuf Aṭfayyaš | Taysīr al-tafsīr | 5074 | 6236 |
| Muḥammad b. Yūsuf Aṭfayyaš | Himyān al-zād ilā dār al-maʿād | 5731 | 6226 |
| Ǧamāl al-Dīn al-Qāsimī | Maḥāsin al-taʾwīl | 3969 | 6236 |
| al-Šawkānī | Fatḥ al-qadīr | 842 | 6236 |
| Aḥmad al-Ṣāwī | Ḥāšiya ʿalā Tafsīr al-Ǧalālayn | 1735 | 6224 |
| Ibn ʿAǧība | al-Baḥr al-madīd | 1839 | 6236 |
| Ismāʿīl Ḥaqqī al-Burūsawī | Rūḥ al-bayān | 5934 | 6231 |
| Ibn Kaṯīr | Faḍāʾil al-Qurʾān | 94 | — |
| Ibn Taymiyya | Muqaddima fī uṣūl al-tafsīr | 185 | — |
| Ḍiyāʾ al-Dīn al-Maqdisī | Faḍāʾil al-Qurʾān | 263 | — |
| Abū Bakr Ibn al-ʿArabī | al-Nāsiḫ wa-l-mansūḫ | 1494 | — |
| Ibn Ḥazm (attributed) | al-Nāsiḫ wa-l-mansūḫ | 453 | — |
| al-Dānī | al-Muqniʿ fī rasm maṣāḥif al-amṣār | 463 | — |
| al-Dānī | al-Muḥkam fī naqṭ al-maṣāḥif | 733 | — |
| al-Dānī | Ǧāmiʿ al-bayān fī l-qirāʾāt al-sabʿ | 8996 | — |
| Hibat Allāh b. Salāma | al-Nāsiḫ wa-l-mansūḫ | 364 | — |
| al-Bāqillānī | Iʿǧāz al-Qurʾān | 2373 | — |
| al-Ḫaṭṭābī | Bayān iʿǧāz al-Qurʾān | 237 | — |
| al-Rummānī | al-Nukat fī iʿǧāz al-Qurʾān | 119 | — |
| Ibn Ḫālawayh | al-Ḥuǧǧa fī l-qirāʾāt al-sabʿ | 1553 | — |
| al-Naḥḥās | al-Nāsiḫ wa-l-mansūḫ | 2285 | — |
| al-Naḥḥās | Maʿānī al-Qurʾān | 12890 | — |
| Abū Bakr Ibn al-Anbārī | Īḍāḥ al-waqf wa-l-ibtidāʾ | 4164 | — |
| Ibn Abī Dāwūd al-Siǧistānī | Kitāb al-maṣāḥif | 1298 | — |
| ʿAbd Allāh b. al-Ḥusayn al-Rassī | al-Nāsiḫ wa-l-mansūḫ | 341 | — |
| al-Nasāʾī | Faḍāʾil al-Qurʾān | 202 | — |
| al-Firyābī | Faḍāʾil al-Qurʾān | 190 | — |
| Ibn al-Ḍurays | Faḍāʾil al-Qurʾān | 443 | — |
| Ibn Qutayba | Ġarīb al-Qurʾān | 4779 | — |
| Ibn Saʿdān | al-Waqf wa-l-ibtidāʾ | 413 | — |
| Abū ʿUbayd al-Qāsim b. Sallām | al-Nāsiḫ wa-l-mansūḫ | 480 | — |
| Abū ʿUbayd al-Qāsim b. Sallām | Faḍāʾil al-Qurʾān | 1206 | — |
| al-Aḫfaš al-Awsaṭ | Maʿānī al-Qurʾān | 4028 | — |
| Abū ʿUbayda Maʿmar b. al-Muṯannā | Maǧāz al-Qurʾān | 4906 | — |
| al-Farrāʾ | Maʿānī al-Qurʾān | 9569 | — |
| Qatāda b. Diʿāma (attributed) | al-Nāsiḫ wa-l-mansūḫ | 54 | — |
