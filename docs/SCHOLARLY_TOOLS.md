# Scholarly Infrastructure & Philosophical Terminology Guide (`SCH-03`–`SCH-10`)

CrispFolio’s scholarly toolkit shares a single pure-Dart engine across the **Flutter Reader** (web, desktop, mobile), the **CLI** (`folio`), and the **MCP server** (`folio mcp`). Every scholarly link, attestation, quotation candidate, and dictionary sense records explicit provenance, attribution, licence, and review status — keeping automatically detected candidates strictly separate from human-reviewed or editorial entries.

---

## 1. Philosophical Terminology Registry (`SCH-03`)

The built-in philosophical terminology registry covers **280 canonical cross-tradition concepts across 11 languages and scripts** (all 280 carrying primary-source canonical loci):

| Code | Language / Script | Examples |
|---|---|---|
| `ar` | Classical Arabic | `العقل الفعّال`, `واجب الوجود`, `تشكيك الوجود`, `الوجود الذهني`, `العلم الحضوري`, `الحركة الجوهرية`, `أصالة الوجود`, `وحدة الوجود`, `الميل`, `التكليف`, `توبة` |
| `ar-Hebr` / `jrb` | Judaeo-Arabic (Hebrew script) | `אלעקל אלפעאל`, `תשכיך אלוגוד`, `אלוגוד אלדהני`, `אלעלם אלחצ׳ורי`, `וחדה אלוגוד`, `אלמיל`, `אלתכליף`, `תובה` |
| `he` | Medieval & Philosophical Hebrew | `השכל הפועל`, `פשיטות האל`, `שלילת התארים`, `אחדות ההפכים`, `סיבה צורנית`, `בריאה מתמדת`, `אהבת האל השכלית`, `תשובה`, `השגה` |
| `grc` | Ancient Greek (polytonic) | `νοῦς ποιητικός`, `στέρησις`, `εἶδος`, `ὕλη`, `ἰσοσθένεια`, `πρόοδος`, `ἐπιστροφή`, `ὑπόστασις`, `πρῶτον κινοῦν ἀκίνητον`, `ἀνάμνησις`, `θαυμάζειν` |
| `la` | Classical & Scholastic Latin | `intellectus agens`, `causa formalis`, `causa materialis`, `creatio continua`, `hylomorphismus universalis`, `syncategorema`, `amor Dei intellectualis`, `via eminentiae`, `suppositio`, `distinctio formalis` |
| `fa` | Classical Persian | `عقل فعال`, `اصالت وجود`, `اصالت ماهیت`, `وحدت وجود`, `علم حضوری`, `حرکت جوهری`, `میل`, `توبه`, `تکلیف`, `فنا` |
| `syc` | Classical Syriac | `ܗܘܢܐ ܥܒܘܕܐ`, `ܥܠܬܐ ܐܕܫܢܝܬܐ`, `ܥܠܬܐ ܗܘܠܢܝܬܐ`, `ܩܢܘܡܐ`, `ܦܫܝܛܘܬܐ ܐܠܗܝܬܐ`, `ܬܝܒܘܬܐ`, `ܪܚܡܐ`, `ܬܗܪܐ` |
| `sa` | Sanskrit (Devanagari & IAST) | `सत्`, `व्याप्ति`, `हेतु`, `अनवस्था`, `अहिंसा`, `करुणा`, `उपादानकारण`, `संस्कार`, `अद्वैत`, `स्वतःप्रमाण`, `स्वप्रकाशज्ञान`, `परिणाम`, `निर्वाण`, `प्रत्यभिज्ञा` |
| `en` | English | `active intellect`, `formal cause`, `material cause`, `impetus`, `continuous creation`, `primacy of existence`, `unity of being`, `universal hylomorphism`, `syncategorematic term`, `synthetic a priori`, `practical reason`, `intellectual love of God`, `epistemic justification` |
| `de` | German | `tätiger Verstand`, `Formursache`, `Stoffursache`, `Impetus`, `Einheit des Seins`, `Isosthenie`, `synthetisch a priori`, `praktische Vernunft`, `theoretische Vernunft`, `geistige Liebe zu Gott`, `epistemische Rechtfertigung` |
| `fr` | French | `intellect agent`, `cause formelle`, `cause matérielle`, `création continuée`, `unicité de l’être`, `syncatégorème`, `isosthénie`, `synthétique a priori`, `raison pratique`, `amour intellectuel de Dieu`, `définition ostensive` |

### Traditions & Domains Covered
Peripatetic / Aristotelian Metaphysics & Natural Philosophy (`γένεσις`/`φθορά` / `al-kawn wa-l-fasād`, `causa formalis`, `causa materialis`, `impetus` / `mayl` / `saṃskāra`, `στέρησις` / `privatio`, `σύνολον` / `hylomorphism`, `universal hylomorphism`, `πρῶτον κινοῦν ἀκίνητον` / `unmoved mover`, `ἀλλοίωσις`, `κρᾶσις` / `mizāǧ`, `sphaira`, `aithēr` / `quinta essentia`, `pneuma`, `anima mundi`, `microcosm`, `continuum`, `magnitude`, `number`, `incommensurability`), Avicennan Internal Senses, Epistemology & Logic (`al-ḥiss al-muštarak` / `sensus communis`, `wahm` / `vis aestimativa`, `fikr` / `cogitatio`, `idrāk` / `apprehensio`, `rasm` / `descriptio`, `taṣawwur` / `conceptio`, `taṣdīq` / `assensus`, `maʿqūl` / `noēton`, `badīhī` / `per se notum`, `tabula rasa`, `fiṭra`/`idea innata`, `al-wuǧūd al-ḏihnī`/`esse in intellectu`, `recollection`/`anamnēsis`, `mind–body dualism`, `skeptical equipollence`/`isostheneia`, `epistemic justification`, `ostensive definition`), Aristotelian Practical Philosophy (`mesotēs` / `golden mean`, `bouleusis`, `hekousion`, `akrasia`, `megalopsychia`, `theōria`, `praxis`, `technē`), Porphyrian Predicables & Syllogistic Logic (`γένος`, `εἶδος`, `διαφορά`, `διαίρεσις`, `λῆμμα` / `muqaddima`, `μέσον` / `hetu`, `vyāpti`/`al-talāzum`, `syncategorematic term`, `non-contradiction`, `excluded middle`, `infinite regress`/`tasalsul`/`anavasthā`, `reductio ad absurdum` / `prasaṅga`, `ἀνάγκη`, `ἐνδεχόμενον`), Scholastic Semantics & Metaphysics (`suppositio`, `distinctio realis`, `distinctio formalis`, `univocitas entis`, `analogia entis`/`taškīk al-wuǧūd`, `adaequatio rei et intellectus`, `coherence`, `double truth`, `ὁμωνυμία`/`aequivocatio`, `univocatio`, `identitas`, `diversitas`, `falsitas`, `axioma`, `hypothesis`, `paradox`, `fallacy`), Hermeneutics & Jurisprudence (`maʿnā` / `intentio`, `dalāla` / `signum`, `maǧāz`, `taʾwīl` / `hermēneia`, `hermeneutic circle`, `iǧmāʿ`, `qiyās`, `iǧtihād`, `tradition`), Aesthetics & Rhetoric (`μίμησις`, `κάθαρσις`, `ῥητορική`, `harmonia`, `sublime`, `rasa` / `ḏawq`, `dhvani`, `reflective judgment`), Stoic & Moral Psychology (`ἕξις` / `habitus`, `ὄρεξις`, `ἡδονή`, `ἀπάθεια`, `syneidēsis`, `dignitas`, `self-knowledge`, `compassion`/`karuṇā`/`raḥma`, `repentance`/`tawba`/`tešuvah`, `moral responsibility`/`taklīf`), Early Modern, Kantian, Idealist, Phenomenological & Existential Philosophy (`a priori`, `synthetic a priori`, `practical reason`, `theoretical reason`, `intellectual love of God`/`amor Dei intellectualis`, `ratio sufficiens`, `possible world`, `monas`, `immanentia`, `Erscheinung`, `Ding an sich`, `Vorstellung`, `Aufhebung`, `Zweckmäßigkeit`, `Anerkennung`, `Entfremdung`, `transzendental`, `Autonomie`, `Sittengesetz`, `kategorischer Imperativ`, `Lebenswelt`, `Existenzangst`, `thaumazein`), Islamic Kalām, Illuminationism, Akbarian, Sadrian, Patristic & Apophatic Theology (`al-ǧawhar al-fard`, `kasb`, `ʿāda`, `causa occasionalis`, `creatio continua`, `aṣālat al-wuǧūd`, `aṣālat al-māhiyya`, `waḥdat al-wuǧūd`, `tawḥīd`, `hypostasis`/`uqnūm`/`qnōmā`, `simplicitas divina`, `via negativa`/`tanzīh`, `via eminentiae`, `docta ignorantia`, `coincidentia oppositorum`, `divine foreknowledge`, `beatific vision`, `natural theology`, `qudra`/`omnipotence`, `ʿilm ilāhī`/`omniscience`, `theodicy`/`malum`, `luṭf`/`gratia`, `īmān`/`fides`, `waḥy`/`revelation`, `taklīf`/`miṣwah`, `išrāq`, `al-ʿilm al-ḥuḍūrī`, `al-ḥaraka al-ǧawhariyya`), Neoplatonism & Mysticism (`τὸ ἕν`, `μονή` / `baqāʾ`, `πρόοδος`, `ἐπιστροφή`, `fanāʾ` / `nirvāṇa`, `ittiṣāl` / `devequt`, `nūr` / `lux`, `bāṭin` / `ẓāhir`), Political & Legal Philosophy (`polis`, `politeia`, `tyrannis`, `nomos`, `lex naturalis`, `imperium`, `epieikeia`, `pactum`, `bonum commune`/`maṣlaḥa`, `civic virtue`, `ʿaṣabiyya`/`homonoia`, `volonté générale`), and Indian Pramāṇavāda, Vedānta, Yoga, Aesthetics & Madhyamaka Buddhism (`anumāna`, `hetu`, `vyāpti`, `anavasthā`, `prasaṅga`, `śabda`, `śruti`, `śraddhā`, `ahiṃsā`, `karuṇā`, `ṛta`, `avidyā`, `māyā`, `ātman`, `brahman`, `advaita`, `ātmajñāna`, `duḥkha`, `saṃsāra`, `mokṣa`, `nirvāṇa`, `karman`, `cit`, `rasa`, `dhvani`, `śūnyatā`, `pratītyasamutpāda`, `pratyabhijñā`).

### Detection Capabilities
- **Diacritic-, transliteration-, and script-tolerant lookup:** Accepts native scripts, DIN 31635 / IJMES / IAST transliterations (`wāǧib`/`wajib`, `śūnyatā`/`shunyata`, `prakṛti`/`prakriti`), and Judaeo-Arabic ↔ Arabic script bridging.
- **Semitic proclitic awareness:** Automatically recognizes Arabic (`و`, `ف`, `ب`, `ك`, `ل`, `للـ` → `الـ`, `وبـ`, etc.), Hebrew/Judaeo-Arabic (`ו`, `ב`, `כ`, `ל`, `מ`, `ה`, `ש`), and Syriac (`ܘ`, `ܒ`, `ܕ`, `ܠ`) proclitics attached to philosophical terms (`بالجوهر الفرد`, `والكسب`, `והאור`, `ܘܢܘܗܪܐ`) while returning exact unmodified source spans.
- **Lemma-layer fallback:** When an edition carries a `lemma` layer, inflected surface forms (e.g. Greek `κινήσεσι` → `κίνησις`, `ἀληθείας` → `ἀλήθεια`) are matched via lemma (`viaLemma: true`).

### Reader GUI Workflows
- **Inline Reader Highlights (opt-in):** Enable **Philosophical terms** in the reader’s view menu (`Shelf.showTerms`, persisted in `settings.json`) to render subtle dotted underlines on detected philosophical terms in both primary and parallel columns. Tapping any underlined word opens **Word details** with cross-language equivalents and a one-tap jump to the full entry.
- **Passage & Word Study Pane:** `PassageDetails` lists every philosophical concept detected in the active passage; `WordDetails` shows concepts matching the tapped token or lemma.
- **Concepts in this text (Work & Subcorpus Concept Index):** From any open edition in the reader menu, select **Concepts in this text** to open `TerminologyPage` ranked by concept frequency (`profileWork`), or switch the `Edition` picker to **All (N)** or any saved `CAT-07` `SearchScope` (`Scope: …`) to run live multilingual subcorpus profiling (`profileCorpus`) with work/passage counts (`<W>w · <P>×`), per-language attested forms, clickable edition drill-down chips, clickable **Conceptually similar editions** cross-language neighbor chips (`compareConceptMatrixRows`, jumping directly into `Compare editions`), domain filter chips, clickable **Co-occurring concept pair** chips (`conceptCoOccurrences`), domain-filtered clickable inline **Concept progression** mini-bar strips (`conceptProgression`), one-tap **Copy TSV** (`exportWorkProfileTsv` / `exportCorpusProfileTsv` / `exportConceptProgressionTsv`), one-tap **Matrix CSV** edition × concept export (`exportConceptMatrixCsv`), one-tap **GraphML** concept network export (`exportConceptNetworkGraphMl`), `Inspect term`, and clickable passage references jumping straight back into the reader.
- **Terminology Concordance (`TerminologyPage`):**
  - **Browse:** Search in any of the 11 languages, filter by domain, language chip, saved `CAT-07` `SearchScope` (`Scope: …`), or review status (`Reviewed equivalent` / `Editorial glossary` / `Automatic suggestion`), tap **Canonical loci** chips (`resolveLocusWorkId`) to open matching installed works directly in the reader, inspect live **Translation and reception** chips (`ReceptionGraph.linksForConcept`), mark attestations reviewed (persisted in `terminology.json`), and add custom multilingual concepts.
  - **Compare editions:** Audit terminology consistency across aligned editions **or** compare shared philosophical vocabulary across any two unaligned works in different languages (`compareWorkProfiles` + Jaccard overlap + clickable shared concept chips + one-tap **Copy TSV**).
  - **Study terms:** Interactive 11-language flashcard drill with flip reveal, RTL script rendering, `View passages`, and one-click **Copy Anki TSV**.
  - **Import / Export Glossary:** Lossless UTF-8 TSV and JSON import/export (`exportTermsTsv`, `exportTermsJson`, `parseTermsAuto`).

### CLI & MCP (`folio terms`)
```sh
folio terms "active intellect"                      # look up a concept across all 11 languages + installed attestations
folio terms --domain=Metaphysics --language=ar      # filter by philosophical domain and language
folio terms --text=arist-met                        # whole-work concept frequency profile + co-occurring pairs
folio terms --text=arist-met --format=tsv           # export whole-work concept profile as TSV
folio terms --text=arist-met --progression=yes --bins=8            # binned conceptual progression sparklines across the treatise
folio terms --text=arist-met --progression=yes --format=tsv        # export binned conceptual progression matrix as TSV
folio terms --text=scope:lang:ar,he --format=tsv    # multilingual subcorpus concept profile across a CAT-07 scope (`profileCorpus`)
folio terms --text=scope:lang:ar,he --matrix=yes --format=csv      # edition × concept document-term matrix (RFC 4180 CSV)
folio terms --text=all --matrix=yes --per_thousand=yes --format=tsv  # passage-normalized concept matrix (per 1,000 passages)
folio terms --text=all --similar=yes --format=tsv   # language-independent pairwise conceptual cosine similarity across editions
folio terms --text=scope:lang:ar,he --format=graphml > concepts.graphml  # Gephi/Cytoscape concept co-occurrence network
folio terms --text=arist-met --format=dot > concepts.dot                 # Graphviz DOT concept co-occurrence network
folio terms --text=all --format=tsv                 # corpus-wide concept frequency & language spread matrix
folio terms --text=arist-met --profile_with=kant-krv --format=tsv  # cross-language work concept comparison (Jaccard + shared/distinct)
folio terms --text=arist-met --ref=1028a            # detect all philosophical concepts in one passage
folio terms --text=phys-grc --with=phys-de --format=tsv   # aligned cross-edition terminology consistency audit
folio terms --domain=Ethics --language=grc,ar --format=anki > ethics_grc_ar.tsv  # Anki flashcard deck
folio terms --glossary=custom_terms.tsv --format=json     # merge a custom TSV/JSON glossary
```

---

## 2. Canonical Scholarly Identity (`SCH-04`)

Four-level stable identifiers (`author:<slug> → work:<author>/<work> → translation:<...> → edition`) unify **72 reviewed canonical authors and 105 canonical works** across Greek, Syriac, Arabic, Judaeo-Arabic, Hebrew, Persian, Sanskrit, Latin, Danish, English, German, and French (including Plato’s *Sophist*/*Phaedrus*/*Meno*, Aristotle’s *Poetics*/*Rhetoric*/*Topics*/*De caelo*/*De generatione et corruptione*, Galen, Porphyry, Plotinus, Proclus, Pseudo-Dionysius, Origen, Bede, Bar Hebraeus, al-Kindī, al-Fārābī, al-Bīrūnī, Ibn Sīnā’s *Shifāʾ*/*Najāt*/*Ishārāt*, al-Ġazālī, Ibn Gabirol, Ibn Ṭufayl, Ibn Rušd, Suhrawardī, Ibn ʿArabī, Ibn Khaldūn, Mullā Ṣadrā, Saadia Gaon, Rashi, Judah Halevi, Maimonides’s *Guide*/*Mishneh Torah*/*Millot ha-Higgayon*, Gersonides, Hasdai Crescas, Augustine, Boethius, Anselm, Aquinas, Bonaventure, Scotus, Ockham, Meister Eckhart, Nicholas of Cusa, Nāgārjuna, Dharmakīrti, Śaṅkara, Descartes, Hobbes, Pascal, Spinoza, Locke, Leibniz’s *Monadologie*/*Théodicée*, Hume, Rousseau, Kant’s three *Critiques* & *Grundlegung*, Hegel’s *Phänomenologie* & *Wissenschaft der Logik*, Schopenhauer, Kierkegaard, and Nietzsche) while strictly refusing to auto-merge ambiguous bare short names (`Gregory`, `John`, `Dionysius`, `Nicholas`, `Ibn Ezra`, `Ibn Tibbon`, etc.).

```sh
folio identity "Moreh Nevukhim"
folio identity "ܐܝܣܐܓܘܓܐ"
folio identity "מלות ההגיון"
folio identity "Maimonides"
```

---

## 3. Quotation Detection & Held-Out Evaluation (`SCH-05`)

Detects verbatim quotation candidates with exact token spans, excerpts, and provenance while keeping automatic lexical overlaps strictly tagged `QuotationReviewStatus.candidate` / `ParallelEvidenceKind.candidateParallel` (separate from reviewed/editorial `quote` annotations). Supports optional Arabic, Hebrew/Judaeo-Arabic, and Classical Syriac proclitic-tolerant matching (`stripSemiticProclitics: true`, `folio quotations --proclitics=yes`), UTF-8 TSV candidate export (`exportQuotationCandidatesTsv`, `--format=tsv`), and a 9-panel held-out evaluation harness (`runQuotationBenchmark`, `exportQuotationBenchmarkMarkdown`) covering Greek, Latin, Arabic, Judaeo-Arabic, Hebrew, Syriac, Persian, and Sanskrit commentaries plus pure negative controls.

```sh
folio quotations citing-id --source=source-id --proclitics=yes --format=tsv
folio quote citing-id source-id
folio dependence --query=substantia --text=aquinas-st --source=aristotle-la
```

---

## 4. Manuscript Shelfmark Reconciliation (`SCH-06`)

Normalizes repository, fonds, and shelfmark identifiers across **SCTA**, **DRCS**, **PiK**, **Steinschneider**, **DARE**, and **Cairo Geniza** exports (`parseCatalogueWitnessJson`, `parseCatalogueWitnessTsv`, `reconcileCatalogueExports`, `exportReconciliationTsv`) — covering major European, Islamic, Oriental, and Judaica repositories (`BSB`, `BnF`, `ÖNB`, `BAV`, `BL`, `Bodl`, `CUL` / `T-S`, `Leiden`, `Süleymaniye` / `Ayasofya` / `Carullah` / `Feyzullah`, `Escorial`, `NLI`, `JTS`, `NLR` / `Firkovich`, `RSL` / `Günzburg`, `Ambrosiana`, `Marciana`, `BNE`, `Heidelberg`, `Prague`, `Ghent`, `SBB`, `HAB`, `WLB`, `BNU`, `Basel`, `StGallen`, `Troyes`, `Assisi`, `Parma`, `BML`, `BNCF`, `BJ`) and print bibliographies (`GW`, `ISTC`, `VD16–18`, `USTC`, `ESTC`, `STC`, `Wing`, `CSEL`, `CCSL`, `CCCM`, `MGH`, `PL`, `PG`, `Hain`), surfacing witness matches alongside explicit metadata conflicts.

```sh
folio shelfmarks --references="$(cat witnesses.tsv)"
folio shelfmarks --references="$(cat witnesses.tsv)" --format=tsv > reconciled.tsv
```

---

## 5. Diplomatic / Normalized Synchronization (`SCH-07`)

Preserves diplomatic transcriptions verbatim alongside expanded/normalized `edition` layers with reversible character offsets to ALTO/PAGE or IIIF scan coordinates and explicit expansion provenance (`DiplomaticPageSync`, `reviewedEarlyPrintExpansionRules`, `reviewedMedievalExpansionRules`, `verifyDiplomaticOffsets`, `summarizeDiplomaticSync`, `folio expand`, `folio diplomatic`).

```sh
folio expand ms-pack
folio diplomatic ms-pack --ref=f1r --rules=medieval --summary=yes
```

---

## 6. Historical Dictionaries & Primary Citations (`SCH-08` × `SCH-04`)

Structured bibliographic register covering **33 historical dictionaries** across Classical & Medieval Latin (`Lewis & Short`, `Georges 1913`, `Georges 1843`, `Elementary Lewis`, `Ingerslev 1855`, `Döderlein 1826`, `Elyot 1538`, `Du Cange`, `Whitaker`), Ancient & NT Greek (`LSJ`, `Pape 1880`, `Abbott-Smith`, `Thayer 1889`, `Strong’s Greek`), Hebrew & Rabbinic Aramaic (`BDB`, `Gesenius–Buhl 1915`, `Jastrow 1903`, `HebrewStrong`), Arabic (`Lane`, `al-Qāmūs al-muḥīṭ`, `Lisān al-ʿArab`, `Steingass 1884`, `Wahrmund 1887`), Ottoman Turkish (`Redhouse 1890`), Persian (`Steingass 1892`), Syriac (`Payne Smith / Margoliouth 1903`), Sanskrit (`Monier-Williams 1899`), German (`Grimm DWB`), and Biblical reference works (`Easton`, `Smith`, `Hastings`, `Schaff`, `Nave`). Supports language filtering (`lookupHistoricalDictionaries`), structured `sense` annotations (`work|ref|quote`), candidate inline citation extraction (`extractInlineDictionaryCitations`), canonical `SCH-04` work-ID resolution (`resolveCitationWorkId`, e.g. `Arist. Metaph.` → `work:aristotle/metaphysics`, `Porph. Isag.` → `work:porphyry/isagoge`, `Gal. Nat. Fac.` → `work:galen/de-naturalibus-facultatibus`, `Sadra Asfar` → `work:mulla-sadra/asfar`, `Spinoza Eth.` → `work:spinoza/ethica`, `BSB` → `work:shankara/brahmasutrabhashya`), and UTF-8 TSV/JSON export (`exportHistoricalDictionariesTsv`, `exportResolvedCitationsTsv`, `folio historical-dict --format=tsv|json`).

```sh
folio historical-dict --language=la --target_language=de --format=tsv   # filter & export registered historical dictionaries
folio historical-dict ratio --text=lewis-short                          # inspect structured senses and citations
folio historical-dict --citations="Arist. Metaph. 1028a; Sadra Asfar I.1; Spinoza Eth. 1p15" --format=tsv
```

---

## 7. Multi-Witness Apparatus (`SCH-09`)

Compares manuscript and print witnesses (`compareWitnessPassages`), tracks omissions, additions, substitutions, transpositions, and overlapping variant ranges (`overlappingApparatus`), filters by witness siglum, variant kind, or certainty (`filterApparatus`), summarizes apparatus profiles (`summarizeApparatus`), formats standard critical-edition notation (`formatCriticalApparatusEntry`), exports filtered TSV/Markdown (`exportApparatusTsv`, `exportApparatusMarkdown`), and computes pairwise witness agreement matrices (`witnessAgreementMatrix`) — all exposed directly through the `folio apparatus` CLI and `critical_apparatus` MCP tool.

```sh
folio apparatus ms-pack                                        # summarize & format critical apparatus entries
folio apparatus ms-pack --witness=A,B --kind=substantive --format=tsv
folio apparatus ms-pack --overlapping=yes --format=markdown    # inspect overlapping multi-witness spans
folio apparatus --text=wit-a,wit-b,wit-c --agreement=yes --format=tsv  # pairwise witness agreement matrix
folio states <text>
folio variants <text>
folio witness <text>
```

---

## 8. Translation & Reception Graph (`SCH-10` × `SCH-03`)

Maintains **80 reviewed, citable translation, commentary, abridgement, refutation, and reception links** anchored to canonical `SCH-04` `work:` IDs across Greek, Syriac, Arabic, Judaeo-Arabic, Hebrew, Latin, Sanskrit, English, German, and French traditions — including Patañjali’s *Yogasūtra* → al-Bīrūnī’s *Taḥqīq mā li-l-Hind* (`sa → ar`), Galen’s *De naturalibus facultatibus* (`grc → ar`, Ḥunayn ibn Isḥāq), Plato’s *Meno* → Aristotle’s *Posterior Analytics*, Porphyry’s *Isagoge* (`grc → syc → ar → he → la`), Aristotle’s *Topics*/*Poetics*/*Rhetoric*/*De caelo*/*De generatione et corruptione* (`grc → syc → ar → la`), Plato’s *Sophist* → Plotinus’s *Enneads*, Plotinus/Proclus/Pseudo-Dionysius → al-Kindī/Aquinas/Cusanus, Avicenna’s *Shifāʾ*/*Najāt* → al-Ghazālī & Bar Hebraeus, Suhrawardī → Mullā Ṣadrā, Maimonides’s *Guide* & *Millot ha-Higgayon* → Moses ibn Tibbon / Gersonides → Crescas → Spinoza’s *Ethica* & *TTP*, Anselm → Descartes → Locke → Hume → Leibniz’s *Théodicée* → Kant → Hegel’s *Wissenschaft der Logik*, and Nāgārjuna → Śaṅkara.

`ReceptionGraph.traceTerminology` bridges any work’s multi-hop reception chain directly into the `SCH-03` Philosophical Terminology Registry — available via `folio reception --terms` and directly inside `WorkPage` / `AuthorsPage` as clickable concept chips showing how philosophical terms travel across every language hop (`grc → syc → ar → jrb → he → la → fr`).

```sh
folio reception "Moreh Nevukhim"
folio reception "work:patanjali/yogasutra" --trace=yes --reviewed=yes --terms="liberation"
folio reception "work:porphyry/isagoge" --trace=yes --reviewed=yes --terms="genus"
folio reception "work:aristotle/de-anima" --trace=yes --reviewed=yes --terms="active intellect"
```
