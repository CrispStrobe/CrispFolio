# Historical Arabic, Judaeo-Arabic and Hebrew acquisition lane

The unit of ingest is the exact witness, not a modern reprint of an old author's text. Keep facsimiles, raw OCR, corrected transcriptions, and vocalized gold data separate. Never infer public domain from the author's death alone; modern apparatus, translations, editorial vocalization and OCR provenance require separate checks.

## First acquisition tranche

The [verified Hugging Face snapshot](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/d11db1a9ffda71abe68f26daa5afb88e03022364)
includes 68 Arabic variants, 37 pointed Hebrew editions, 35 OCR witnesses, and seven
PDF facsimiles. In CrispFolio, use “Pointed Hebrew from Sefaria” or “Historical
Arabic and Judaica OCR” to find reading texts. The PDFs are listed as facsimiles
under “Medieval manuscripts and early prints” and can also be found by author.

The companion registry `tool/historical_islamic_works.json` pins bytes and rights at item level. The 19th-century catalogue OCR is useful for manuscript discovery but not reliable Hebrew or Arabic vocalization labels. In particular, Steinschneider's German OCR omits Hebrew characters. PDFs preserve the original scripts; any future OCR should retain page anchors and be evaluated against the scans.

The BULAC collection adds 20 nineteenth-century Arabic OCR witnesses directly from publisher-labelled PDM items: three of four Iḥyāʾ volumes (shelfmark Fol.29 has no OCR), all six Mafātīḥ al-ghayb volumes, four Futūḥāt al-Makkiyya volumes, four Sharḥ al-Muwaṭṭaʾ volumes, al-Ṭabaqāt al-kubrā, al-Ibrīz, and a composite Bidāyat al-hidāya volume. They are raw OCR, not gold labels.

## Target queue, with primary witnesses

| Target | Witness / source | Rights and acquisition status |
|---|---|---|
| Ibn al-Nadīm, *al-Fihrist* (10th c.) | [Flügel/Roediger/Müller, Leipzig 1871–72, UCLA scan](https://commons.wikimedia.org/wiki/File:Kit%C3%A2b_al-Fihrist_(IA_kitabalfihrist00ibna).pdf) | Public Domain Mark on Commons; exact scan byte matches IA. |
| Ikhwān al-Ṣafāʾ, *Rasāʾil*, selected Arabic texts | [Dieterici 1883–1886, three volumes](https://commons.wikimedia.org/wiki/File:Die_abhandlungen_der_Ichw%C3%A2n_es-saf%C3%A2_in_auswahl_(IA_dieabhandlungend01ikhw).pdf) | Three PDM PDFs acquired and byte-checked against IA and Commons; selections, not the complete epistles. |
| Ikhwān al-Ṣafāʾ, *Rasāʾil* (10th c.) | [BL Or 8254, QDL, 570 images, vol. 2](https://www.qdl.qa/en/archive/81055/vdc_100073295527.0x000001) | Item says Public Domain. Local requests returned 403; link-only until accessible through an authorized download. Not complete Rasāʾil. |
| ʿAbd al-Ghanī al-Nābulusī (1641–1731), *al-Kashf wa-al-bayān* | [QDL British Library manuscript](https://www.qdl.qa/en/archive/81055/vdc_100100864157.0x000040) | Item rights still need direct check; no payload. |
| al-Nābulusī, *Kitāb al-wujūd al-ḥaqq* | [Princeton Garrett 3266Y, 270 images](https://figgy.princeton.edu/concern/scanned_resources/4528de80-cbcc-4e2e-9379-b688f19f1d20/manifest) | IIIF manifest says No Known Copyright, not a license grant. Link-only pending final edition review. |
| al-Nābulusī, *Taʿṭīr al-anām* & *Kifāyat al-ghulām* | [ACO 1900s edition](https://sites.dlib.nyu.edu/viewer/books/columbia_aco003494/display?lang=en) and [ACO search](https://aco.dlib.nyu.edu/search?publisher=al-Mat%CC%A3ba%CA%BBah+al-Du%CC%84ma%CC%84ni%CC%84yah&scope=matches) | ACO public-domain collection; verify complete volumes, edition dates, and scans. |
| Mullā Ṣadrā (d. 1641), *al-Asfār al-arbaʿa* | [Princeton NS 680q, Iran 1807, vol. 1](https://figgy.princeton.edu/concern/scanned_resources/93c98729-03f3-430a-b7a7-4e03fd73ae1e/manifest) | IIIF 436 images, No Known Copyright. Link-only, not complete nine-volume modern edition. |
| Mullā Ṣadrā, *al-Mashāʿir* | [Princeton 19th-century copy, 80 images](https://figgy.princeton.edu/concern/scanned_resources/a3cab4a3-78fb-4f71-806f-a1b3152e79e3/manifest) | No Known Copyright, link-only. |
| al-Marghīnānī, *al-Hidāya* (12th c. Ḥanafī) | [Princeton 14th-century vol. 1, 247 images](https://figgy.princeton.edu/concern/scanned_resources/3ab1936b-4002-492b-a282-226f8bf6f51e/manifest) | No Known Copyright, link-only. Locate complete public-domain printed Arabic edition next. |
| al-Maḥbūbī, *al-Tawḍīḥ* | [UPenn Lewis O 169, 1826](https://archive.org/details/lewis_o_169) | Public Domain Mark, PDF >100 MB even reduced; link pending free transfer budget. |
| al-Zurqānī, *Natāj al-fikr*, and al-Bannānī, *al-Fatḥ al-rabbānī* | [UPenn MS Codex 1915](https://archive.org/details/mscodex1915), [MS Codex 40](https://archive.org/details/mscodex40) | Public Domain Mark; complete reduced PDFs acquired. |
| Steinschneider, *Die hebräischen Übersetzungen* and other bibliographic works | [1893 volume](https://archive.org/details/DieHebraeischenUebersetzungenDesMitt), [Frankfurt Bodleian catalogue 1852–60](https://sammlungen.ub.uni-frankfurt.de/freimann/content/titleinfo/3781144) | IA PDM OCR for five editions; Freimann collection digitization policy provides unrestricted reuse for marked public-domain scans. Frankfurt record requires item-level rights confirmation. |
| Steinschneider, *Alphabetum Siracidis* | [1858 edition](https://archive.org/details/bub_gb_I11xk4C-s6kC) | PDM PDF, OCR does not preserve Hebrew; OCR ourselves. |
| Khedivial Library catalogues | [Arabic vols. 1–7, Persian/Jawi and Turkish catalogues](https://archive.org/search?query=FihristAlKutubAlarabiyahAlMahfuzah) | PDM Arabic OCR, original catalogue structure. Valuable discovery data. |

Princeton [permissions and citation policy](https://library.princeton.edu/about/policies/special-collections-copyright-credit-and-citation-guidelines) requires independent copyright assessment and proper attribution; NKC is recorded as such rather than rewritten as CC0. The [OPenn Princeton collection](https://openn.library.upenn.edu/html/0050.html) defaults to PDM for the actual hosted objects; use it where the corresponding witness is available. [ACO](https://aco.dlib.nyu.edu/about) reports a public-domain collection; still verify individual scans and editions. [QDL](https://qdl.qa/en/copyright-ethical-terms-reuse) labels rights item by item. [Frankfurt policy](https://sammlungen.ub.uni-frankfurt.de/wiki/digipolicy) marks cleared digitizations PDM and metadata CC0.

## Further priorities, in order

1. **Fiqh and uṣūl**: Ḥanafī: al-Sarakhsī, al-Kāsānī, al-Marghīnānī, Ibn ʿĀbidīn; Mālikī: Ibn Abī Zayd, Khalīl, Ibn Rushd's *Bidāyat al-mujtahid*, al-Qarāfī, al-Wansharīsī; Shāfiʿī: al-Juwaynī, al-Ghazālī (especially *al-Mustaṣfā*), al-Nawawī; Ḥanbalī: Ibn Qudāma, Ibn Taymiyya; Jaʿfarī: al-Ṭūsī, al-Muḥaqqiq al-Ḥillī, al-Shahīd al-Thānī, al-Anṣārī. Search historic Būlāq, Cairo, Istanbul, Lucknow and Tehran lithographs, not contemporary annotated PDFs.
2. **Philosophy and kalām**: Ibn Sīnā, Ibn Rushd, al-Ghazālī, al-Shahrastānī, Fakhr al-Dīn al-Rāzī, al-Suhrawardī, Naṣīr al-Dīn al-Ṭūsī, al-Ījī, al-Jurjānī, al-Taftāzānī, Mīr Dāmād, Mullā Ṣadrā, al-Sabzawārī. Seek full multi-volume edition series and track missing volumes.
3. **Mysticism and poetry**: Ibn ʿArabī, al-Qūnawī, Ibn al-Fāriḍ, al-Jīlī, al-Shaʿrānī, al-Nābulusī, al-Sanūsī; Safavid and Qajar works, including al-Aḥsāʾī and al-Rashtī. Preserve prosodic and vocalized editions separately.
4. **Judaeo-Arabic/Hebrew transmission**: Ibn Tibbon family translations, Shem Tov ibn Falaquera, Moses Narboni, Gersonides, Saadia, Baḥya, Maimonides, Yehuda Halevi, Abraham Maimonides, 19th-century critical editions by Steinschneider, Munk, Jellinek, Dukes and Neubauer. Use Freimann, Oxford, Cambridge Genizah, OPenn and historical print scans. Attach Steinschneider reference IDs to exact witnesses rather than treating bibliography entries as full texts.
5. **Acquisition protocol**: exact file hash, rights evidence, edition/volume, language/script, author/work/source identifiers, source page anchors, source-level near-duplicate screening. Keep machine OCR and vowel prediction as derived variants, never overwrite source bytes. Set aside editions/authors/genres for independent evaluation. Modern NC/SA datasets and uncertain rights are not bundled as permissive production training corpora.
