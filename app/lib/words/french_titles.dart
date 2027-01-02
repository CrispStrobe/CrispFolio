import 'package:folio_core/folio_core.dart' show storeBuild;

/// Titles and editions of the works in the catalogue, in French. They are looked
/// up as a whole, so that the titles of other texts stay as they are.
const frenchTitles = {
  "Demonstration 1: On Faith (Syriac)": "Exposé 1 sur la foi (syriaque)",
  "Demonstration 3: On Fasting (Syriac)": "Exposé 3 sur le jeûne (syriaque)",
  "Demonstration 17: On the Messiah (Syriac)": "Exposé 17 sur le Messie (syriaque)",
  "Demonstration 22: On Death and the Last Times (Syriac)":
      "Exposé 22 sur la mort et la fin des temps (syriaque)",
  "Narsai: Homily on Jonah (Syriac)": "Homélie de Narsaï sur Jonas (syriaque)",
  "Narsai: Homily on Creation I (Syriac)": "Première homélie de Narsaï sur la création (syriaque)",
  "Narsai: Homily on the Flood (Syriac)": "Homélie de Narsaï sur le Déluge (syriaque)",
  "Narsai: Homily on the Miracles of Moses (Syriac)":
      "Homélie de Narsaï sur les miracles de Moïse (syriaque)",
  "Peshitta Gospel of Matthew (Syriac)": "Évangile selon Matthieu dans la Peshitta (syriaque)",
  "Narsai: Homily on David and Saul (Syriac)": "Homélie de Narsaï sur David et Saül (syriaque)",
  "Narsai: Homily on Solomon (Syriac)": "Homélie de Narsaï sur Salomon (syriaque)",
  "Narsai: Homily on the Three Children (Syriac)":
      "Homélie de Narsaï sur les trois jeunes gens (syriaque)",
  "Peshitta Gospel of Luke (Syriac)": "Évangile selon Luc dans la Peshitta (syriaque)",
  "Ephrem the Syrian: Hymns on Nisibis 46 (Syriac)":
      "Éphrem le Syrien, hymne 46 sur Nisibe (syriaque)",
  "Ephrem the Syrian: Hymns on the Nativity 2 (Syriac)":
      "Éphrem le Syrien, hymne 2 sur la Nativité (syriaque)",
  'Radak · Sefer HaShorashim (ספר השרשים)':
      'Radak · Sefer HaShorashim (ספר השרשים, Livre des racines)',
  'Berlin 1847 · Sefaria Public Domain digitization · 2,101 entries':
      'Berlin 1847 · numérisation de Sefaria dans le domaine public · 2 101 entrées',
  'Sefer HeArukh · הערוך (Rabbinic dictionary)': 'Sefer HeArukh · הערוך (dictionnaire rabbinique)',
  'Lublin 1883 · Sefaria Public Domain digitization · 8,329 entries':
      'Lublin 1883 · numérisation de Sefaria dans le domaine public · 8 329 entrées',
  'Georges 1843 · Lateinisch-deutsches Handwörterbuch (OCR, needs review)':
      'Georges 1843 · Dictionnaire latin–allemand (OCR, à vérifier)',
  'Leipzig 1843 · ETH Zürich Rar 45845 · PDM 1.0 · 33,595 OCR candidate entries':
      'Leipzig 1843 · ETH Zürich Rar 45845 · PDM 1.0 · 33 595 entrées potentielles issues de l’OCR',
  "1930 · Public Domain · Kufan numbering": "1930 · Domaine public · Numérotation de Koufa",
  "1861/1876 · Public Domain · Kufan-aligned (Flügel original)":
      "1861/1876 · Domaine public · Numérotation de Koufa (Flügel dans l’original)",
  if (!storeBuild) ...{
    "القرآن الكريم · Arabic Wikisource": "القرآن الكريم · Wikisource en arabe",
    "Vocalized Arabic · Tier B (CC BY-SA 4.0)": "Arabe vocalisé · Niveau B (CC BY-SA 4.0)",
  },
  "Hebrew WordNet": "WordNet hébreu",
  "Modern Hebrew definitions and synonyms from Open Multilingual WordNet":
      "Définitions et synonymes en hébreu moderne issus d’Open Multilingual WordNet",
  if (!storeBuild) ...{
    'فصول أبقراط · Aphorisms (Arabic excerpts, 1883)':
        'فصول أبقراط · Aphorismes (extraits arabes, 1883)',
    'فصول أبقراط · Aphorisms (Arabic, 1832)': 'فصول أبقراط · Aphorismes (arabe, 1832)',
    'رسالة حنين في كتب جالينوس · Letter on Galen (1925)':
        'رسالة حنين في كتب جالينوس · Lettre sur Galien (1925)',
    'المخروطات · Conics, Book V (Arabic, 1889)': 'المخروطات · Coniques, livre V (arabe, 1889)',
    'العبارة · On Interpretation (Arabic, 1913)': 'العبارة · De l’interprétation (arabe, 1913)',
    'المقولات · Categories (Arabic, 1846)': 'المقولات · Catégories (arabe, 1846)',
    'شرح أصول إقليدس · Elements commentary, Book I (1897)':
        'شرح أصول إقليدس · Commentaire des Éléments d’Euclide, livre I (1897)',
    'شرح أصول إقليدس · Elements commentary, Book II (1900)':
        'شرح أصول إقليدس · Commentaire des Éléments d’Euclide, livre II (1900)',
    'شرح أصول إقليدس · Elements commentary, Book III (1905)':
        'شرح أصول إقليدس · Commentaire des Éléments d’Euclide, livre III (1905)',
    'كتاب الشعر · Poetics (Arabic, 1887)': 'كتاب الشعر · Poétique (arabe, 1887)',
    'الشفاء، فن الشعر · Al-Šifāʾ, Poetics (1887)': 'الشفاء، فن الشعر · Al-Šifāʾ, Poétique (1887)',
    'تقدمة المعرفة · Prognostic (Arabic excerpts, 1886)':
        'تقدمة المعرفة · Pronostic (extraits arabes, 1886)',
    'عهد أبقراط · Hippocratic Oath (Arabic, 1882)':
        'عهد أبقراط · Serment d’Hippocrate (arabe, 1882)',
  },
  'Führer der Unschlüssigen': 'Le Guide des égarés',
  'Guide for the Perplexed': 'Le Guide des égarés',
  'دلالة الحائرين · Arabic-script machine draft from Munk':
      'دلالة الحائرين · Version en caractères arabes d’après Munk (brouillon automatique)',
  'Adolf Weiss, Leipzig 1923–24, three books': 'Adolf Weiss, Leipzig 1923–24, trois livres',
  'Redhouse Turkish and English Lexicon (OCR, needs review)':
      'Lexique turc-anglais de Redhouse (OCR, à vérifier)',
  'Constantinople 1890 · Internet Archive OCR, 53,906 candidate entries':
      'Constantinople 1890 · OCR Internet Archive, 53 906 entrées candidates',
  "Latin–German FreeDict Dictionary": "Dictionnaire FreeDict latin–allemand",
  "FreeDict 1.0.3 · 5,500 headwords": "FreeDict 1.0.3 · 5 500 entrées",
  "Latin–English FreeDict Dictionary": "Dictionnaire FreeDict latin–anglais",
  "FreeDict 0.1.2 · 2,305 headwords": "FreeDict 0.1.2 · 2 305 entrées",
  "Arabic–English FreeDict Dictionary": "Dictionnaire FreeDict arabe–anglais",
  "FreeDict 0.6.3 · 52,996 headwords": "FreeDict 0.6.3 · 52 996 entrées",
  "Turkish–English FreeDict Dictionary": "Dictionnaire FreeDict turc–anglais",
  "FreeDict 0.3 · 1,026 headwords": "FreeDict 0.3 · 1 026 entrées",
  "Turkish–German FreeDict Dictionary": "Dictionnaire FreeDict turc–allemand",
  "FreeDict 0.2.3 · 941 headwords": "FreeDict 0.2.3 · 941 entrées",
  "Greek–Latin FreeDict+WikDict Dictionary": "Dictionnaire FreeDict+WikDict grec–latin",
  "FreeDict+WikDict 2026.12.07 · 10,783 headwords": "FreeDict+WikDict 2026.12.07 · 10 783 entrées",
  "Greek–German FreeDict+WikDict Dictionary": "Dictionnaire FreeDict+WikDict grec–allemand",
  "FreeDict+WikDict 2026.12.07 · 18,605 headwords": "FreeDict+WikDict 2026.12.07 · 18 605 entrées",
  "Greek–English FreeDict+WikDict Dictionary": "Dictionnaire FreeDict+WikDict grec–anglais",
  "FreeDict+WikDict 2026.12.07 · 43,252 headwords": "FreeDict+WikDict 2026.12.07 · 43 252 entrées",
  "German–Latin FreeDict+WikDict Dictionary": "Dictionnaire FreeDict+WikDict allemand–latin",
  "FreeDict+WikDict 2026.12.07 · 11,906 headwords": "FreeDict+WikDict 2026.12.07 · 11 906 entrées",
  "English–Latin FreeDict Dictionary": "Dictionnaire FreeDict anglais–latin",
  "FreeDict 0.1.2 · 3,026 headwords": "FreeDict 0.1.2 · 3 026 entrées",
  "Fürst Hebrew and Chaldee Lexicon (1867) · English":
      "Fürst, Lexique hébreu et chaldéen (1867) · anglais",
  "London 1867 · RBT full-text transcription, 12,293 entries":
      "Londres 1867 · transcription intégrale RBT, 12 293 entrées",
  "Brown-Driver-Briggs Hebrew and English Lexicon (unabridged)":
      "Lexique hébreu–anglais de Brown-Driver-Briggs (intégral)",
  "Oxford 1906 · unabridged transcription, 10,022 entries":
      "Oxford 1906 · transcription intégrale, 10 022 entrées",
  "Gesenius–Buhl 1915 German–Hebrew and Aramaic Index":
      "Gesenius–Buhl 1915, index allemand–hébreu et araméen",
  "Gesenius–Buhl 17th ed. 1915 · RBT reverse index, 7,071 entries":
      "Gesenius–Buhl, 17ᵉ éd. 1915 · index inversé RBT, 7 071 entrées",
  "Gesenius–Tregelles Hebrew and Chaldee Lexicon (1857, full)":
      "Gesenius–Tregelles, lexique hébreu et chaldéen (1857, intégral)",
  "1857 · yesudas/bible-dictionary-app transcription, 8,641 entries":
      "1857 · transcription yesudas/bible-dictionary-app, 8 641 entrées",
  "Gesenius–Tregelles Hebrew and Chaldee Lexicon (1857, extracts)":
      "Gesenius–Tregelles, lexique hébreu et chaldéen (1857, extraits)",
  "1857 · RBT short extracts, needs_review, 7,506 entries":
      "1857 · courts extraits RBT, à vérifier, 7 506 entrées",
  "Gesenius–Buhl Hebrew and Aramaic Dictionary · German":
      "Gesenius–Buhl, dictionnaire hébreu et araméen · allemand",
  "17th ed., Leipzig 1915 · RBT transcription, 10,237 entries":
      "17ᵉ éd., Leipzig 1915 · transcription RBT, 10 237 entrées",
  "Gesenius–Buhl Hebrew and Aramaic Dictionary · English (AI translation)":
      "Gesenius–Buhl, dictionnaire hébreu et araméen · anglais (traduction IA)",
  "17th ed., Leipzig 1915 · RBT English AI translation, 10,237 entries":
      "17ᵉ éd., Leipzig 1915 · traduction anglaise par IA de RBT, 10 237 entrées",
  "Strong’s Greek Dictionary": "Dictionnaire grec de Strong",
  "Strong’s Exhaustive Concordance, 1890 · Open Scriptures XML 1.4":
      "Concordance exhaustive de Strong, 1890 · Open Scriptures XML 1.4",
  "Ingerslev Latin–German School Dictionary (OCR, needs review)":
      "Ingerslev, dictionnaire scolaire latin–allemand (OCR, à vérifier)",
  "Braunschweig 1853 · ETH OCR, 21,169 candidate entries":
      "Brunswick 1853 · OCR ETH, 21 169 entrées possibles",
  "Döderlein’s Hand-book of Latin Synonymes": "Manuel de synonymie latine de Döderlein",
  "Andover 1875 · Project Gutenberg #33197": "Andover 1875 · Projet Gutenberg nº 33197",
  "Döderlein, Manuel de synonymie latine (1865)": "Döderlein, Manuel de synonymie latine (1865)",
  "Paris 1865 · Project Gutenberg #73700 · 3,311 entries":
      "Paris 1865 · Projet Gutenberg nº 73700, 3 311 entrées",
  "Latin WordNet 2.0 (Latin–English glosses)": "Latin WordNet 2.0 (gloses latin–anglais)",
  "Latin WordNet 2.0 CSV export · 36,294 lemmas": "Export CSV Latin WordNet 2.0 · 36 294 lemmes",
  "Horae Latinae: Studies in Synonyms and Syntax (OCR, needs review)":
      "Horae Latinae, études des synonymes et de la syntaxe (OCR, à vérifier)",
  "London/New York 1901 · OCR, 462 English-headword articles":
      "Londres/New York 1901 · OCR, 462 articles à vedette anglaise",
  "ILC4CLARIN pilot · final hamza, sīn, wāw and yāʾ":
      "Pilote ILC4CLARIN · hamza, sīn, wāw et yāʾ en finale",
  "Dehkhoda Persian–English Lexicon (AI-assisted)":
      "Dehkhoda, lexique persan–anglais (assisté par IA)",
  "Maani/Dehkhoda-Lexicon 2025 · 19,895 entries": "Maani/Dehkhoda-Lexicon 2025 · 19 895 entrées",
  "Wiktionary: Egyptian, with English definitions":
      "Wiktionnaire, égyptien avec définitions anglaises",
  if (!storeBuild)
    "Salamis in Easy Attic Greek (readings only)":
        "Salamine en attique facile (textes de lecture uniquement)",
  if (!storeBuild)
    "Tales from Herodotus (readings only)":
        "Récits tirés d’Hérodote (textes de lecture uniquement)",
  if (!storeBuild)
    "A First Greek Course (readings only)": "Premier cours de grec (textes de lecture uniquement)",
  if (!storeBuild)
    "Stories in Attic Greek (readings only)":
        "Récits en grec attique (textes de lecture uniquement)",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1877":
        "Transcription Exocortex avec lien vers le fac-similé de 1877",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1883":
        "Transcription Exocortex avec lien vers le fac-similé de 1883",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1892":
        "Transcription Exocortex avec lien vers le fac-similé de 1892",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1913":
        "Transcription Exocortex avec lien vers le fac-similé de 1913",
  if (!storeBuild)
    "First Greek Reader: easy selections adapted from Xenophon and Thucydides (readings only)": "Premier livre de lecture grecque, extraits faciles adaptés de Xénophon et de Thucydide (textes de lecture uniquement)",
  if (!storeBuild)
    "First Greek Reader, with Notes and Vocabulary (readings only)":
        "Premier livre de lecture grecque avec notes et vocabulaire (textes de lecture uniquement)",
  if (!storeBuild)
    "A Greek Boy at Home (readings only)":
        "Un enfant grec à la maison (textes de lecture uniquement)",
  if (!storeBuild)
    "A Greek Reader (readings only)": "Livre de lecture grecque (textes de lecture uniquement)",
  if (!storeBuild)
    "A First Greek Reading Book: tales, anecdotes, fables, mythology, Grecian history (readings only)": "Premier livre de lecture grecque, contes, anecdotes, fables, mythologie et histoire grecque (textes de lecture uniquement)",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1872":
        "Transcription Exocortex avec lien vers le fac-similé de 1872",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1873":
        "Transcription Exocortex avec lien vers le fac-similé de 1873",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1882":
        "Transcription Exocortex avec lien vers le fac-similé de 1882",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1907":
        "Transcription Exocortex avec lien vers le fac-similé de 1907",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1909":
        "Transcription Exocortex avec lien vers le fac-similé de 1909",
  "Constitution of Medina": "Constitution de Médine",
  "Farewell Sermon": "Sermon d’adieu",
  "Bānat Suʿād": "Bānat Suʿād · Suʿād est partie",
  "Early Islamic Works: authors, works, manuscripts and evidence":
      "Early Islamic Works · Auteurs, œuvres, manuscrits et témoignages",
  "Catalogue snapshot 2026-12-29": "Catalogue du 29 décembre 2026",
  if (!storeBuild)
    "EIW/OpenITI Ibn Hishām recension, EIW row order":
        "EIW/OpenITI · Recension d’Ibn Hishām, ordre des vers selon EIW",
  "Greek–English Lexicon of the New Testament": "Lexique grec-anglais du Nouveau Testament",
  "Dodson 2010, Sandborg-Petersen 2012, Biblical Humanities XML":
      "Dodson 2010, Sandborg-Petersen 2012, XML de Biblical Humanities",
  if (!storeBuild) ...{
    "Euthyphro": "Euthyphron",
    "John Burnet, Platonis Opera 1, Oxford 1906 (GLTP source header)":
        "John Burnet, Platonis Opera 1, Oxford 1906 (en-tête de la source GLTP)",
    "Apology": "Apologie de Socrate",
    "Crito": "Criton",
    "Phaedo": "Phédon",
    "Symposium": "Le Banquet",
    "John Burnet, Platonis Opera 2, Oxford 1910 (GLTP source header)":
        "John Burnet, Platonis Opera 2, Oxford 1910 (en-tête de la source GLTP)",
    "Meno": "Ménon",
    "John Burnet, Platonis Opera 3, Oxford 1903 (GLTP source header)":
        "John Burnet, Platonis Opera 3, Oxford 1903 (en-tête de la source GLTP)",
    "Ion": "Ion",
    "Republic": "La République",
    "John Burnet, Platonis Opera 4, Oxford 1905 (GLTP source header)":
        "John Burnet, Platonis Opera 4, Oxford 1905 (en-tête de la source GLTP)",
    "Enchiridion (Schenkl)": "Manuel (Schenkl)",
    "Heinrich Schenkl, Teubner, 1916, GLTP reference-text edition":
        "Heinrich Schenkl, Teubner, 1916, édition GLTP avec références",
    "Enchiridion (Long)": "Manuel (Long)",
    "George Long, George Bell and Sons, 1890, GLTP reference-text edition":
        "George Long, George Bell and Sons, 1890, édition GLTP avec références",
    "Enchiridion (Higginson)": "Manuel (Higginson)",
    "Thomas Wentworth Higginson, Thomas Nelson and Sons, 1890, GLTP reference-text edition":
        "Thomas Wentworth Higginson, Thomas Nelson and Sons, 1890, édition GLTP avec références",
    "A Greek Boy at Home": "Un enfant grec à la maison",
    "London, Blackie, 1909. Binns transcription formatted by Hardison":
        "Londres, Blackie, 1909. Transcription de Binns mise en forme par Hardison",
    "Stories and Legends (selected readings)": "Histoires et légendes (sélection)",
    "1908 as identified by the GLTP project. Partial transcription":
        "1908 selon le GLTP. Transcription partielle",
    "An Epitome of the New Testament": "Abrégé du Nouveau Testament",
    "Notre Dame, University Press, preface dated May 1900. GLTP transcription":
        "Notre Dame, University Press, préface de mai 1900. Transcription du GLTP",
    "An Epitome of the New Testament (Greek–English vocabulary)":
        "Abrégé du Nouveau Testament (vocabulaire grec-anglais)",
    "Salamis in Easy Attic Greek": "Salamine en attique facile",
    "Adapted by Gerald Maclean Edwards, Cambridge University Press 1913":
        "Adaptation de Gerald Maclean Edwards, Cambridge University Press 1913",
    "The Greek War of Independence (1821–1827)": "La guerre d’indépendance grecque (1821–1827)",
    "London, Swan Sonnenschein, 1906; GLTP corrected OCR":
        "Londres, Swan Sonnenschein, 1906 · OCR corrigée par le GLTP",
    "Stories in Attic Greek": "Récits en grec attique",
    "London, Rivingtons, 1883; corrected GLTP transcription":
        "Londres, Rivingtons, 1883 · transcription corrigée du GLTP",
    "Tales from Herodotus: with Attic Dialectical Forms":
        "Récits tirés d’Hérodote avec des formes du dialecte attique",
    "Macmillan, London and New York, 1895; GLTP transcription":
        "Macmillan, Londres et New York, 1895 · transcription du GLTP",
    "Formulae Colloquiorum Puerilium (Greek translation)":
        "Formulae Colloquiorum Puerilium (traduction grecque)",
    "Ruland, Augsburg 1556; modern teaching edition by Fergus Walsh":
        "Ruland, Augsbourg 1556 · édition pédagogique moderne de Fergus Walsh",
    "1 Clement": "Première épître de Clément",
    "Open Apostolic Fathers (2019), corrected Lake 1912–1913":
        "Open Apostolic Fathers (2019) · édition corrigée d’après Lake 1912–1913",
    "2 Clement": "Deuxième épître de Clément",
    "Ignatius to the Ephesians": "Ignace aux Éphésiens",
    "Ignatius to the Magnesians": "Ignace aux Magnésiens",
    "Ignatius to the Trallians": "Ignace aux Tralliens",
    "Ignatius to the Romans": "Ignace aux Romains",
    "Ignatius to the Philadelphians": "Ignace aux Philadelphiens",
    "Ignatius to the Smyrnaeans": "Ignace aux Smyrniotes",
    "Ignatius to Polycarp": "Ignace à Polycarpe",
    "Polycarp to the Philippians": "Polycarpe aux Philippiens",
    "Didache": "Didachè",
    "Epistle of Barnabas": "Épître de Barnabé",
    "Shepherd of Hermas": "Le Pasteur d’Hermas",
    "Martyrdom of Polycarp": "Martyre de Polycarpe",
    "Epistle to Diognetus": "Épître à Diognète",
  },
  if (!storeBuild)
    "Bonaventure: Wroot citation and authority index":
        "Bonaventure : index Wroot des citations et des autorités",
  if (!storeBuild)
    "Wroot source ledger (unverified editorial evidence)":
        "Registre des sources Wroot (données éditoriales non vérifiées)",
  if (!storeBuild) "A First Greek Reader (readings)": "A First Greek Reader (textes de lecture)",
  if (!storeBuild)
    "Exocortex transcription; exact print impression unconfirmed":
        "Transcription Exocortex ; tirage imprimé exact non confirmé",
  'Kurze Einleitung in das Studium der Theologie · 1819 · Lesetext':
      'Brève introduction à l’étude de la théologie · 1819 · Texte de lecture',
  'Kurze Einleitung in das Studium der Theologie · 1819 · Diplomatisch':
      'Brève introduction à l’étude de la théologie · 1819 · Transcription diplomatique',
  'Tübingen, Heinrich Laupp, 1819 · Harvard und Bern':
      'Tübingen, Heinrich Laupp, 1819 · Harvard et Berne',
  'Dux neutrorum': 'Dux neutrorum',
  if (!storeBuild)
    'Paris, Josse Bade, 1520. Staatsbibliothek Bamberg, .5 C 11#2.':
        'Paris, Josse Bade, 1520. Staatsbibliothek Bamberg, .5 C 11#2.',
  if (!storeBuild)
    'Paris, Josse Bade, 1520. Bayerische Staatsbibliothek, 2 A.hebr. 180.':
        'Paris, Josse Bade, 1520. Bayerische Staatsbibliothek, 2 A.hebr. 180.',
  if (!storeBuild)
    'Paris, Josse Bade, 1520. Bayerische Staatsbibliothek, 2 A.hebr. 180. Layout repair review.': 'Paris, Josse Bade, 1520. Bayerische Staatsbibliothek, 2 A.hebr. 180. Mise en page corrigée, à relire.',
  if (!storeBuild)
    'Paris, Josse Bade, 1520. Staatliche Bibliothek Regensburg, 999/2Theol.syst.277.':
        'Paris, Josse Bade, 1520. Staatliche Bibliothek Regensburg, 999/2Theol.syst.277.',
  if (!storeBuild) 'Paris, Josse Bade, 1520. BnF, A-588.': 'Paris, Josse Bade, 1520. BnF, A-588.',
  'Munich, Clm 7936 b': 'Munich, Clm 7936 b',
  'Sorbonne MS 601': 'Sorbonne MS 601',
  if (!storeBuild) 'Saint-Omer, Ms. 0608': 'Saint-Omer, Ms. 0608',
  'Graz, MS II 482': 'Graz, MS II 482',
  if (!storeBuild) 'Oxford, MS. Bodl. 437': 'Oxford, MS. Bodl. 437',
  'I.30 §2, image-checked apparatus sample': 'I.30 §2, échantillon d’apparat vérifié sur image',
  if (!storeBuild) 'Cambridge, Trinity College, O.8.37': 'Cambridge, Trinity College, O.8.37',
  'Lane’s Arabic–English Lexicon': 'Dictionnaire arabe-anglais de Lane',
  'Alpheios TEI edition, articles by headword': 'Édition TEI d’Alpheios, articles par entrée',
  'al-Qāmūs al-muḥīṭ · القاموس المحيط': 'al-Qāmūs al-muḥīṭ · القاموس المحيط',
  'ILC4CLARIN · selected Arabic articles from 26 sections':
      'ILC4CLARIN · Articles arabes choisis dans 26 sections',
  'Lisān al-ʿArab': 'Lisān al-ʿArab',
  'Dār Ṣādir via OpenITI, marked root articles':
      'Dār Ṣādir via OpenITI, articles de racines balisés',
  'Arabic ChainBank': 'ChainBank arabe',
  'Version 1.3, derivational word families': 'Version 1.3, familles dérivationnelles',
  'Arabic WordNet': 'WordNet arabe',
  'Arabic synonym groups from Open Multilingual WordNet':
      'Groupes de synonymes arabes d’Open Multilingual WordNet',
  'Arabic Verb Tables': 'Tableaux des verbes arabes',
  'Attested verb patterns and transitivity by root':
      'Schèmes verbaux attestés et transitivité par racine',
  // Dictionaries
  'Latin dictionary': 'Dictionnaire latin',
  "Whitaker's WORDS, dictionary of Latin": 'Whitaker’s WORDS, dictionnaire latin-anglais',
  'Strong’s Hebrew and Aramaic Dictionary': 'Dictionnaire hébreu et araméen de Strong',
  'Open Scriptures HebrewStrong XML': 'Open Scriptures · HebrewStrong (XML)',
  'A Manual Greek Lexicon of the New Testament': 'Lexique grec du Nouveau Testament',
  'Abbott-Smith 1922 · TEI': 'Abbott-Smith 1922 · TEI',
  'Brief lexicon of biblical Greek': 'Petit lexique du grec biblique',
  'Translators Brief lexicon of Extended Strongs for Greek, based on Abbott-Smith':
      'Translators Brief lexicon of Extended Strongs for Greek, d’après Abbott-Smith',
  'Hebrew and English Lexicon (Brown, Driver, Briggs)':
      'Lexique hébreu-anglais (Brown, Driver, Briggs)',
  'Greek-English Lexicon (Liddell, Scott, Jones), complete':
      'Lexique grec-anglais (Liddell, Scott, Jones), complet',
  'Ninth edition, 1940: 116,000 words with their places, from Homer to late antiquity':
      'Neuvième édition, 1940 : 116 000 mots avec leurs références, d’Homère à l’Antiquité tardive',
  'A Latin Dictionary (Lewis and Short)': 'Dictionnaire latin-anglais (Lewis et Short)',
  'Edition of 1879: 51,000 words with their places, from the beginnings to the Church Fathers':
      'Édition de 1879 : 51 000 mots avec leurs références, des origines aux Pères de l’Église',
  'Greek-English Lexicon (Liddell, Scott, Jones)': 'Lexique grec-anglais (Liddell, Scott, Jones)',
  'Translators Formatted full LSJ Bible lexicon: the full articles for biblical words':
      'Translators Formatted full LSJ Bible lexicon : articles complets pour les mots bibliques',
  'UBS Dictionary of the Greek New Testament': 'Dictionnaire UBS du Nouveau Testament grec',
  'UBS Dictionary of Biblical Hebrew': 'Dictionnaire UBS de l’hébreu biblique',
  'UBS Dictionary of the Greek New Testament, in French':
      'Dictionnaire UBS du Nouveau Testament grec, en français',
  'UBS Dictionary of Biblical Hebrew, in French':
      'Dictionnaire UBS de l’hébreu biblique, en français',
  'UBS Dictionary of the Greek New Testament, in Spanish':
      'Dictionnaire UBS du Nouveau Testament grec, en espagnol',
  'UBS Dictionary of Biblical Hebrew, in Spanish':
      'Dictionnaire UBS de l’hébreu biblique, en espagnol',
  'UBS Dictionary of the Greek New Testament, in Portuguese':
      'Dictionnaire UBS du Nouveau Testament grec, en portugais',
  'UBS Dictionary of Biblical Hebrew, in Portuguese':
      'Dictionnaire UBS de l’hébreu biblique, en portugais',
  'Meanings and semantic domains after Louw and Nida, with every place':
      'Sens et domaines sémantiques d’après Louw et Nida, avec tous les passages',
  'Meanings and semantic domains, with every place':
      'Sens et domaines sémantiques, avec tous les passages',
  'Animals, plants and things of the Bible, by their Greek words':
      'Animaux, plantes et réalités de la Bible, par leurs mots grecs',
  'Animals, plants and things of the Bible, by their Hebrew words':
      'Animaux, plantes et réalités de la Bible, par leurs mots hébreux',
  'UBS handbooks on fauna, flora and realia: 760 articles with advice for translators': 'Manuels UBS sur la faune, la flore et les réalités bibliques : 760 articles destinés aux traducteurs',
  'Wiktionary: Ancient Greek, with English definitions':
      'Wiktionnaire : grec ancien, définitions anglaises',
  'Wiktionary: Latin, with English definitions': 'Wiktionnaire : latin, définitions anglaises',
  'Wiktionary: Hebrew, with English definitions': 'Wiktionnaire : hébreu, définitions anglaises',
  'Wiktionary: Aramaic, with English definitions': 'Wiktionnaire : araméen, définitions anglaises',
  'Wiktionary: Classical Syriac, with English definitions':
      'Wiktionnaire : syriaque classique, définitions anglaises',
  'Wiktionary: Arabic, with English definitions': 'Wiktionnaire : arabe, définitions anglaises',
  'Wiktionary: Persian, with English definitions': 'Wiktionnaire : persan, définitions anglaises',
  'Wiktionary: Ottoman Turkish, with English definitions':
      'Wiktionnaire : turc ottoman, définitions anglaises',
  'Wiktionary: Coptic, with English definitions': 'Wiktionnaire : copte, définitions anglaises',
  'Wiktionary: Middle High German, with English definitions':
      'Wiktionnaire : moyen haut-allemand, définitions anglaises',
  'Wiktionary: Old High German, with English definitions':
      'Wiktionnaire : vieux haut-allemand, définitions anglaises',
  'Wiktionary: Ancient Greek, with German definitions':
      'Wiktionnaire : grec ancien, définitions allemandes',
  'Wiktionary: Latin, with German definitions': 'Wiktionnaire : latin, définitions allemandes',
  'Wiktionary: German, with German definitions': 'Wiktionnaire : allemand, définitions allemandes',
  'Meanings, etymology and related words, as of December 2026':
      'Sens, étymologie et mots apparentés, état de décembre 2026',
  'Synonyms, wider and narrower terms, and English words with the same meaning':
      'Synonymes, termes génériques et spécifiques, et équivalents anglais',
  'Meanings, synonyms, wider and narrower terms, and German words with the same meaning':
      'Sens, synonymes, termes génériques et spécifiques, et équivalents allemands',

  // Notes on the Bible
  'Aquifer Open Bible Dictionary': 'Aquifer : dictionnaire biblique, anglais',
  'Aquifer Open Study Notes': 'Aquifer : notes d’étude biblique, anglais',
  'People, places and things of the Bible (ACAI)':
      'Personnes, lieux et réalités de la Bible (ACAI), anglais',
  'Aquifer Open Bible Dictionary, in French': 'Aquifer : dictionnaire biblique, français',
  'Aquifer Open Study Notes, in French': 'Aquifer : notes d’étude biblique, français',
  'People, places and things of the Bible (ACAI), in French':
      'Personnes, lieux et réalités de la Bible (ACAI), français',
  'Aquifer Open Bible Dictionary, in Spanish': 'Aquifer : dictionnaire biblique, espagnol',
  'Aquifer Open Study Notes, in Spanish': 'Aquifer : notes d’étude biblique, espagnol',
  'People, places and things of the Bible (ACAI), in Spanish':
      'Personnes, lieux et réalités de la Bible (ACAI), espagnol',
  'Aquifer Open Bible Dictionary, in Portuguese': 'Aquifer : dictionnaire biblique, portugais',
  'Aquifer Open Study Notes, in Portuguese': 'Aquifer : notes d’étude biblique, portugais',
  'People, places and things of the Bible (ACAI), in Portuguese':
      'Personnes, lieux et réalités de la Bible (ACAI), portugais',
  'Who and what is named in each verse, with a short description':
      'Personnes et réalités nommées dans chaque verset, avec une brève description',
  'Hebrew Old Testament Text Project, in French':
      'Projet d’analyse textuelle de l’Ancien Testament hébreu, en français',
  'Preliminary and Interim Report: 4,515 places where the Hebrew text is in doubt':
      'Rapport préliminaire : 4\u202F515 passages où le texte hébreu est incertain',
  'Cross-references of the Bible': 'Références croisées de la Bible',
  '340,000 places that belong together, most from the Treasury of Scripture Knowledge, with the votes of readers': '340 000 passages liés, la plupart tirés du Treasury of Scripture Knowledge, avec les votes des lecteurs',
  'Parallel passages of the Bible': 'Passages parallèles de la Bible',
  'Parallel accounts and quotations in both Testaments, from Paratext':
      'Récits parallèles et citations dans les deux Testaments, depuis Paratext',

  // Texts
  'SBL Greek New Testament, with MACULA Greek morphology and glosses':
      'SBL Greek New Testament, avec morphologie et gloses de MACULA Greek',
  'Eberhard Nestle, British and Foreign Bible Society 1904, with morphology':
      'Eberhard Nestle, British and Foreign Bible Society 1904, avec morphologie',
  'Westminster Leningrad Codex, with Open Scriptures morphology from MACULA Hebrew':
      'Westminster Leningrad Codex, avec morphologie Open Scriptures de MACULA Hebrew',
  'H. B. Swete, The Old Testament in Greek, with Morpheus morphology':
      'H. B. Swete, The Old Testament in Greek, avec morphologie de Morpheus',
  'IAHLT Knesset Hebrew treebank': 'Corpus arboré hébreu de la Knesset (IAHLT)',
  'Knesset protocols with syntax and named entities':
      'Procès-verbaux de la Knesset avec syntaxe et entités nommées',
  'Tatoeba English and German': 'Tatoeba, anglais et allemand',
  'Tatoeba Arabic and German': 'Tatoeba, arabe et allemand',
  'Tatoeba Arabic and English': 'Tatoeba, arabe et anglais',
  'Tatoeba linked Arabic and German sentences': 'Phrases arabes et allemandes alignées de Tatoeba',
  'Tatoeba linked Arabic and English sentences': 'Phrases arabes et anglaises alignées de Tatoeba',
  'Tatoeba: linked English and German sentences':
      'Tatoeba : phrases anglaises et allemandes alignées',
  'Masnavi-ye Maʿnavi, book 1': 'Masnavi-ye Maʿnavi, livre 1',
  'Epigraphic Database Heidelberg': 'Base épigraphique de Heidelberg',
  '81,883 Latin and Greek inscriptions of the Roman empire, by province':
      '81\u202F883 inscriptions latines et grecques de l’Empire romain, par province',
  'With the translation tables, which link every word to the Hebrew and Greek':
      'Avec les tables de traduction reliant chaque mot à l’hébreu et au grec',
  'With Apocrypha and Strong’s numbers': 'Avec les apocryphes et les numéros Strong',
  'Challoner revision': 'Révision de Challoner',
  'The Septuagint in English': 'La Septante en anglais',
  'L. C. L. Brenton, Greek text': 'L. C. L. Brenton, texte grec',
  'Smith and Van Dyck': 'Smith et Van Dyck',
  'Tanzil, Uthmani': 'Tanzil, écriture uthmanienne',
  'Tanzil, Simple clean': 'Tanzil, texte simple sans voyelles',
  'Tanzil, Uthmani minimal': 'Tanzil, écriture uthmanienne avec signes réduits',
  'Tanzil, simple text with vowel signs': 'Tanzil, texte simple avec voyelles',

  'Mishnah': 'Mishna',
  'Rashi on the Pentateuch': 'Rachi sur le Pentateuque',
  'with vowel points, M. Rosenbaum and A. M. Silbermann, London 1929-1934':
      'avec points-voyelles, M. Rosenbaum et A. M. Silbermann, Londres 1929-1934',
  "after the Kaufmann manuscript, with vowel points, edited by Dan Be'eri":
      'd’après le manuscrit Kaufmann, avec points-voyelles, édité par Dan Be’eri',

  // Lists of word forms
  'Latin word forms': 'Formes fléchies du latin',
  'Greek word forms': 'Formes fléchies du grec',
  'Arabic word forms': 'Formes fléchies de l’arabe',
  'Persian word forms': 'Formes fléchies du persan',
  'German word forms': 'Formes fléchies de l’allemand',
  'Ancient Greek inflection': 'Flexion du grec ancien',
  'Latin inflection': 'Flexion du latin',
  'Arabic inflection': 'Flexion de l’arabe',
  'Persian inflection': 'Flexion du persan',
  'German inflection': 'Flexion de l’allemand',
  'For finding dictionary forms': 'Pour retrouver les formes de base',
  'More word forms for finding dictionary forms, as of December 2026':
      'Autres formes fléchies pour retrouver les formes de base, état de décembre 2026',
  // Online Critical Pseudepigrapha
  'Life of Adam and Eve': 'Vie d’Adam et Ève',
  'Andronicus and Asaph (Zodiac of the Patriarchs)': 'Andronic et Asaph (Zodiaque des patriarches)',
  'Mingana 1917 Syriac': 'Mingana 1917, syriaque',
  'Mingana 1917 English': 'Mingana 1917, anglais',
  'Greek Apocalypse of Ezra': 'Apocalypse grecque d’Esdras',
  'De Adami compositione et nomine': 'De la création et du nom d’Adam',
  'Letter of Aristeas to Philocrates': 'Lettre d’Aristée à Philocrate',
  'Thackeray in Swete 1914': 'Thackeray dans Swete 1914',
  'Assumption of Moses': 'Assomption de Moïse',
  'Narratio de Moyse et Josue': 'Récit de Moïse et de Josué',
  'Prayer of Manasseh': 'Prière de Manassé',
  'Ryle in Charles 1913': 'Ryle dans Charles 1913',
  'History of the Repentance of Adam and Eve (Armenian)':
      'Histoire de la pénitence d’Adam et Ève (version arménienne)',
  'Sentences of Pseudo-Phocylides': 'Sentences du Pseudo-Phocylide',
  'Apocalypse of Sedrach': 'Apocalypse de Sédrac',
  'Sibylline Oracles': 'Oracles sibyllins',
  'Testament of Abraham': 'Testament d’Abraham',
  'James 1892 recension A': 'James 1892, recension A',
  'James 1892 recension B': 'James 1892, recension B',
  'Testament of Hezekiah (Ascension of Isaiah 3:13–4:18)':
      'Testament d’Ézéchias (Ascension d’Isaïe 3,13–4,18)',
  'Charles 1900 (includes contextual reading)': 'Charles 1900 (avec le contexte introductif)',
  'Threnus Seilae filiae Iephte in monte Stelac':
      'Lamentation de Seila, fille de Jephté, sur le mont Stelac',
  'James 1893 manuscript excerpt': 'James 1893, extrait du manuscrit',
  'James 1917 LAB parallel, not exact translation of excerpt':
      'James 1917, parallèle des LAB avec des écarts par rapport à l’extrait',
  'Treatise of Shem': 'Traité de Sem',
  'Vision of Elijah': 'Vision d’Élie',
  'Tischendorf 1866': 'Tischendorf 1866',
  'Förster 1908': 'Förster 1908',
  'Ceriani 1861': 'Ceriani 1861',
  'Vassiliev 1893': 'Vassiliev 1893',
  'Issaverdens 1901': 'Issaverdens 1901',
  'Bergk 1882': 'Bergk 1882',
  'James 1893': 'James 1893',
  'Geffcken 1902': 'Geffcken 1902',
  'De Bruyne 1925': 'De Bruyne 1925',
  "Corpus iuris canonici II · Decretals": "Corpus iuris canonici II · Décrétales",
  "Friedberg 1881 · Schonhardt": "Friedberg 1881 · Schonhardt",
  "1917 Codex iuris canonici · Canons 1–2414": "Code de droit canonique de 1917 · Canons 1–2414",
  "Atzeni · Rome 2007, without source notes": "Atzeni · Rome 2007, sans notes de sources",
  "1917 Codex iuris canonici · Canons 864–865": "Code de droit canonique de 1917 · Canons 864–865",
  "Fontes · Nicaea I, canon 13": "Fontes · Nicée I, canon 13",
  "Gratian · C.26 q.6 c.9": "Gratien · C.26 q.6 c.9",
  "Eusebius · Church History (Greek)": "Eusèbe · Histoire ecclésiastique (grec)",
  "GermanSwordModules · 1.2": "GermanSwordModules · 1.2",
  "Eusebius · Life of Constantine and Oration": "Eusèbe · Vie de Constantin et discours",
  "Eusebius · Church History (German)": "Eusèbe · Histoire ecclésiastique (allemand)",
  "GermanSwordModules · 1.0": "GermanSwordModules · 1.0",
  "Augustine · Confessions (German)": "Augustin · Confessions (allemand)",
  "Possidius · Life of Augustine and Augustine · Confessions":
      "Possidius · Vie de saint Augustin et Augustin · Confessions",
  "L. Moreau · Flammarion": "L. Moreau · Flammarion",
  "Eusebius · Church History and Life of Constantine":
      "Eusèbe · Histoire ecclésiastique et Vie de Constantin",
  "Schaff & Wace · NPNF II.1": "Schaff & Wace · NPNF II.1",
  "Socrates and Sozomen · Ecclesiastical Histories":
      "Socrate et Sozomène · Histoires ecclésiastiques",
  "Schaff & Wace · NPNF II.2": "Schaff & Wace · NPNF II.2",
  "Theodoret, Jerome, Gennadius and Rufinus · Historical writings":
      "Théodoret, Jérôme, Gennade et Rufin · Écrits historiques",
  "Schaff & Wace · NPNF II.3": "Schaff & Wace · NPNF II.3",
  "Athanasius · Selected works and letters": "Athanase · Œuvres et lettres choisies",
  "Schaff & Wace · NPNF II.4": "Schaff & Wace · NPNF II.4",
  "The seven ecumenical councils and related canons":
      "Les sept conciles œcuméniques et canons connexes",
  "Schaff & Wace · NPNF II.14": "Schaff & Wace · NPNF II.14",
  if (!storeBuild) ...{
    "Lumen fidei": "Lumen fidei",
    "Francis · LiLa 2013": "François · LiLa 2013",
    "Laudato si’": "Laudato si’",
    "Francis · LiLa 2015": "François · LiLa 2015",
    "Fratres omnes": "Fratres omnes",
    "Francis · LiLa 2020": "François · LiLa 2020",
    "Council of Trent · Latin sessions I–XXV": "Concile de Trente · Sessions I–XXV en latin",
    "Padua · Manfrè 1738": "Padoue · Manfrè 1738",
    "Trent XXV · Saints, relics and images": "Trente XXV · Saints, reliques et images",
    "Chanut · Paris 1674, pp. 382–387": "Chanut · Paris 1674, p. 382–387",
  },
  "Council of Trent · Canons, decrees and bulls": "Concile de Trente · Canons, décrets et bulles",
  "J. Waterworth · 1848": "J. Waterworth · 1848",
  "History of the Council of Trent": "Histoire du concile de Trente",
  "Vatican I, the Syllabus and professions of faith": "Vatican I, Syllabus et professions de foi",
  "Devin-Adair · 1912": "Devin-Adair · 1912",
  "Leo XIII · The Great Encyclical Letters": "Léon XIII · Les grandes encycliques",
  "Benziger · 1903": "Benziger · 1903",
  "Augsburg Confession": "Confession d’Augsbourg",
  "Concordia Triglotta · 1921": "Concordia Triglotta · 1921",
  "Apology of the Augsburg Confession": "Apologie de la Confession d’Augsbourg",
  "Heidelberg Catechism": "Catéchisme de Heidelberg",
  "E. R. Good & Bro. · 1879": "E. R. Good & Bro. · 1879",
  'A Dictionary of the Targumim, the Talmud Babli and Yerushalmi, and the Midrashic Literature':
      'Dictionnaire du Targoum, du Talmud et du Midrash de Jastrow',
  'London: Luzac, 1903 · Sefaria TEI, print-collated':
      'Londres : Luzac 1903 · TEI Sefaria, collationné avec l’imprimé',
  'Thayer’s Greek-English Lexicon of the New Testament':
      'Lexique grec-anglais du Nouveau Testament de Thayer',
  '1889 · digitized CC0 text': '1889 · texte numérisé CC0',
  'Wiktionary: Turkish, with English definitions': 'Wiktionnaire : turc, définitions anglaises',
  'Wiktionary: Turkish, with German definitions': 'Wiktionnaire : turc, définitions allemandes',
  'Wiktionary: Arabic, with German definitions': 'Wiktionnaire : arabe, définitions allemandes',
  'Wiktionary: Sanskrit, with English definitions':
      'Wiktionnaire : sanskrit, définitions anglaises',
  'Wiktionary: Middle English, with English definitions':
      'Wiktionnaire : moyen anglais, définitions anglaises',
  'Wiktionary: Middle Dutch, with English definitions':
      'Wiktionnaire : moyen néerlandais, définitions anglaises',
  'Wiktionary: Greek, with German definitions':
      'Wiktionnaire : grec moderne, définitions allemandes',
  'Wiktionary: Greek, with English definitions': 'Wiktionnaire : grec, définitions anglaises',
  'Wiktionary: Pali, with English definitions': 'Wiktionnaire : pāli, définitions anglaises',
  'Wiktionary: Gothic, with English definitions': 'Wiktionnaire : gotique, définitions anglaises',
  'Wiktionary: Old Norse, with English definitions':
      'Wiktionnaire : vieux norrois, définitions anglaises',
  'Wiktionary: Old French, with English definitions':
      'Wiktionnaire : ancien français, définitions anglaises',
  'Wiktionary: Middle French, with English definitions':
      'Wiktionnaire : moyen français, définitions anglaises',
  'Wiktionary: Akkadian, with English definitions':
      'Wiktionnaire : akkadien, définitions anglaises',
  'Wiktionary: Sumerian, with English definitions':
      'Wiktionnaire : sumérien, définitions anglaises',
  'Wiktionary: Ugaritic, with English definitions':
      'Wiktionnaire : ougaritique, définitions anglaises',
  'Wiktionary: Old English, with English definitions':
      'Wiktionnaire : vieil anglais, définitions anglaises',
  'Wiktionary: Old Persian, with English definitions':
      'Wiktionnaire : vieux perse, définitions anglaises',
  'Wiktionary: Hittite, with English definitions': 'Wiktionnaire : hittite, définitions anglaises',
  'Wiktionary: Old Irish, with English definitions':
      'Wiktionnaire : vieil irlandais, définitions anglaises',
  'Wiktionary: Old Saxon, with English definitions':
      'Wiktionnaire : vieux saxon, définitions anglaises',
  'Wiktionary: Old Church Slavonic, with English definitions':
      'Wiktionnaire : vieux slave, définitions anglaises',
  'Wiktionary: Old East Slavic, with English definitions':
      'Wiktionnaire : vieux slave oriental, définitions anglaises',
  'Wiktionary: Old Occitan, with English definitions':
      'Wiktionnaire : ancien occitan, définitions anglaises',
  'Wiktionary: Middle Irish, with English definitions':
      'Wiktionnaire : moyen irlandais, définitions anglaises',
  'Wiktionary: Middle Welsh, with English definitions':
      'Wiktionnaire : moyen gallois, définitions anglaises',
  'Wiktionary: Classical Nahuatl, with English definitions':
      'Wiktionnaire : nahuatl classique, définitions anglaises',
  'The Dictionary of Sir Thomas Elyot': 'Le dictionnaire de Sir Thomas Elyot',
  '1538 · EEBO-TCP A21313': '1538 · EEBO-TCP A21313',
  'An Elementary Latin Dictionary': 'Dictionnaire latin élémentaire',
  'Elementary Lewis 1890 · Perseus TEI': 'Elementary Lewis 1890 · Perseus TEI',
  'Neulateinische Wortliste': 'Neulateinische Wortliste',
  'NLW · LiLa RDF (2024-09-30)': 'NLW · LiLa RDF (30.09.2024)',
  'A Homeric Dictionary': 'Dictionnaire homérique',
  '1891 · Perseus/Alpheios TEI': '1891 · Perseus/Alpheios TEI',
  'Greek Lexicon of the Roman and Byzantine Periods':
      'Lexique grec des périodes romaine et byzantine',
  '1887 · Ionian University OCR/TEI, PTA': '1887 · OCR/TEI de l’université ionienne, PTA',
  'Sedra Syriac Lexicon': 'Lexique syriaque Sedra',
  'Sedra V · release 5.0 (2026)': 'Sedra V · version 5.0 (2026)',
  'Novus Linguae et Eruditionis Romanae Thesaurus (Estienne / Gesner, 1749)':
      'Novus Linguae et Eruditionis Romanae Thesaurus (Estienne / Gesner, 1749)',
  'Leipzig 1749 · CAMENA TEI (CC BY-SA 4.0) · 56,650 entries':
      'Leipzig 1749 · CAMENA TEI (CC BY-SA 4.0) · 56 650 entrées',
  'Lexicon Latinae Linguae Antibarbarum Quadripartitum (Nolte, 1744)':
      'Lexicon Latinae Linguae Antibarbarum Quadripartitum (Nolte, 1744)',
  'Leipzig & Helmstedt 1744 · CAMENA TEI (CC BY-SA 4.0) · 7,440 entries':
      'Leipzig et Helmstedt 1744 · CAMENA TEI (CC BY-SA 4.0) · 7 440 entrées',
  'Nomenclator octilinguis (Hadrianus Junius, 1606)':
      'Nomenclator octilinguis (Hadrianus Junius, 1606)',
  'Paris 1606 · CAMENA TEI (CC BY-SA 4.0) · 12,009 entries':
      'Paris 1606 · CAMENA TEI (CC BY-SA 4.0) · 12 009 entrées',
  'Orthographia Latini Sermonis Vetus et Nova · Vol. 2 (Dausque, 1677)':
      'Orthographia Latini Sermonis Vetus et Nova · t. 2 (Dausque, 1677)',
  'Paris 1677 · CAMENA TEI (CC BY-SA 4.0) · 3,500 entries':
      'Paris 1677 · CAMENA TEI (CC BY-SA 4.0) · 3 500 entrées',
  'Termini, Distinctiones et Divisiones Philosophico-Theologicae (Hackspan, 1664)':
      'Termini, Distinctiones et Divisiones Philosophico-Theologicae (Hackspan, 1664)',
  'Altdorf 1664 · CAMENA TEI (CC BY-SA 4.0) · 744 entries':
      'Altdorf 1664 · CAMENA TEI (CC BY-SA 4.0) · 744 entrées',
  'Lexicon Iuridicum Iuris Caesarei simul et Canonici · A–T excerpts (Kahl, 1612)':
      'Lexicon Iuridicum Iuris Caesarei simul et Canonici · extraits A–T (Kahl, 1612)',
  'Geneva 1612 · CAMENA TEI A–T excerpts (CC BY-SA 4.0) · 25,856 entries':
      'Genève 1612 · CAMENA TEI extraits A–T (CC BY-SA 4.0) · 25 856 entrées',
  'Lexicon Universale · Nomenclator Mixoglottos (Hofmann, 1698)':
      'Lexicon Universale · Nomenclator Mixoglottos (Hofmann, 1698)',
  'Leiden 1698 · Nomenclator index only, CAMENA TEI (CC BY-SA 4.0) · 18,148 entries':
      'Leyde 1698 · index Nomenclator seul, CAMENA TEI (CC BY-SA 4.0) · 18 148 entrées',
  'Glossarium Mediae et Infimae Latinitatis · 1710 partial excerpts (Du Cange / CAMENA)':
      'Glossarium Mediae et Infimae Latinitatis · extraits partiels 1710 (Du Cange / CAMENA)',
  'Frankfurt 1710 · CAMENA TEI partial excerpts (CC BY-SA 4.0) · 21,416 entries':
      'Francfort 1710 · CAMENA TEI extraits partiels (CC BY-SA 4.0) · 21 416 entrées',
  'Du Cange Glossarium Mediae et Infimae Latinitatis · 1736–1740 (OCR, needs review)':
      'Du Cange Glossarium Mediae et Infimae Latinitatis · 1736–1740 (OCR, à réviser)',
  'Venice 1736–1740 (6 vols., A–Z) · IA PDM 1.0 OCR, 19,429 candidate entries':
      'Venise 1736–1740 (6 vol., A–Z) · IA PDM 1.0 OCR, 19 429 entrées candidates',
  'Forcellini Lexicon Totius Latinitatis · De-Vit 1864–1875 (OCR, needs review)':
      'Forcellini Lexicon Totius Latinitatis · De-Vit 1864–1875 (OCR, à réviser)',
  'Prato 1864–1875 (5 vols., A–Z) · IA PDM 1.0 OCR, 32,495 candidate entries':
      'Prato 1864–1875 (5 vol., A–Z) · IA PDM 1.0 OCR, 32 495 entrées candidates',
  'Steingass Persian–English Dictionary · 1892 (romanized OCR, needs review)':
      'Dictionnaire persan-anglais de Steingass · 1892 (OCR romanisée, à réviser)',
  'London 1892 · IA CC0 1.0 romanized OCR, 27,217 candidate entries':
      'Londres 1892 · IA CC0 1.0 OCR romanisée, 27 217 entrées candidates',
  'Payne Smith Compendious Syriac Dictionary · 1903 (OCR, needs review)':
      'Payne Smith Compendious Syriac Dictionary · 1903 (OCR, à réviser)',
  'Oxford 1903 · IA Public Domain OCR, 12,704 candidate entries':
      'Oxford 1903 · IA domaine public OCR, 12 704 entrées candidates',
  'Epithetorum Opus Absolutissimum (Ravisius Textor / Tixier, 1607)':
      'Epithetorum Opus Absolutissimum (Ravisius Textor / Tixier, 1607)',
  'Douai 1607 · CAMENA TEI (CC BY-SA 4.0) · 3,311 entries':
      'Douai 1607 · CAMENA TEI (CC BY-SA 4.0) · 3 311 entrées',
  'Aerarium Poeticum · Latin–German Poetic Thesaurus (Weinrich, 1677)':
      'Aerarium Poeticum · Trésor poétique latin-allemand (Weinrich, 1677)',
  'Frankfurt 1677 · CAMENA TEI (CC BY-SA 4.0) · 6,769 entries':
      'Francfort 1677 · CAMENA TEI (CC BY-SA 4.0) · 6 769 entrées',
  'Bibliotheca Vetus et Nova · Author Lexicon (König, 1678)':
      'Bibliotheca Vetus et Nova · Lexique des auteurs (König, 1678)',
  'Altdorf 1678 · CAMENA TEI (CC BY-SA 4.0) · 21,349 entries':
      'Altdorf 1678 · CAMENA TEI (CC BY-SA 4.0) · 21 349 entrées',
  'Adagia Optimorum Utriusque Linguae Scriptorum (Erasmus / Manuzio, 1603)':
      'Adagia Optimorum Utriusque Linguae Scriptorum (Érasme / Manuce, 1603)',
  'Oberursel 1603 · CAMENA TEI (CC BY-SA 4.0) · 4,503 entries':
      'Oberursel 1603 · CAMENA TEI (CC BY-SA 4.0) · 4 503 entrées',
  'Smith & Hall English–Latin Dictionary · 1871 (OCR, needs review)':
      'Dictionnaire anglais-latin de Smith & Hall · 1871 (OCR, à réviser)',
  'New York 1871 · IA Public Domain OCR, 9,765 candidate entries':
      'New York 1871 · IA domaine public OCR, 9 765 entrées candidates',
  'Steingass Student’s Arabic–English Dictionary · 1884 (OCR, needs review)':
      'Dictionnaire arabe-anglais de Steingass · 1884 (OCR, à réviser)',
  'London 1884 · IA PDM 1.0 OCR, 20,526 candidate entries':
      'Londres 1884 · IA PDM 1.0 OCR, 20 526 entrées candidates',
  'Kazimirski Dictionnaire arabe–français · 1860 (2 vols., OCR, needs review)':
      'Dictionnaire arabe–français de Kazimirski · 1860 (2 vol., OCR, à réviser)',
  'Paris 1860 (2 vols.) · IA Public Domain OCR, 20,012 candidate entries':
      'Paris 1860 (2 vol.) · IA domaine public OCR, 20 012 entrées candidates',
  'Catalogus Auctorum qui Librorum Catalogos scriptis consignarunt (Teissier, 1686)':
      'Catalogus Auctorum qui Librorum Catalogos scriptis consignarunt (Teissier, 1686)',
  'Geneva 1686–1705 · CAMENA TEI (CC BY-SA 4.0) · 5,315 entries':
      'Genève 1686–1705 · CAMENA TEI (CC BY-SA 4.0) · 5 315 entrées',
  'Bibliotheca Scriptorum Societatis Iesu (Alegambe, 1643)':
      'Bibliotheca Scriptorum Societatis Iesu (Alegambe, 1643)',
  'Antwerp 1643 · CAMENA TEI (CC BY-SA 4.0) · 1,686 entries':
      'Anvers 1643 · CAMENA TEI (CC BY-SA 4.0) · 1 686 entrées',
  'Apophthegmata ex Probatis Graecae Latinaeque Linguae Scriptoribus (Lycosthenes, 1602)':
      'Apophthegmata ex Probatis Graecae Latinaeque Linguae Scriptoribus (Lycosthenes, 1602)',
  'Geneva 1602 · CAMENA TEI (CC BY-SA 4.0) · 668 entries':
      'Genève 1602 · CAMENA TEI (CC BY-SA 4.0) · 668 entrées',
  'Stirpium Adversaria Nova · Botanical Lexicon (Pena & L’Obel, 1571)':
      'Stirpium Adversaria Nova · Lexique botanique (Pena et L’Obel, 1571)',
  'London 1571 · CAMENA TEI (CC BY-SA 4.0) · 1,248 entries':
      'Londres 1571 · CAMENA TEI (CC BY-SA 4.0) · 1 248 entrées',
  'Elogia Virorum Illustrium (Paolo Giovio, 1596)':
      'Elogia Virorum Illustrium (Paolo Giovio, 1596)',
  'Basel 1596 · CAMENA TEI (CC BY-SA 4.0) · 813 entries':
      'Bâle 1596 · CAMENA TEI (CC BY-SA 4.0) · 813 entrées',
  'Parabolae sive Similitudines (Erasmus / Lycosthenes, 1602)':
      'Parabolae sive Similitudines (Érasme / Lycosthenes, 1602)',
  'Geneva 1602 · CAMENA TEI (CC BY-SA 4.0) · 402 entries':
      'Genève 1602 · CAMENA TEI (CC BY-SA 4.0) · 402 entrées',
  'Pinacotheca Imaginum Illustrium (Gian Vittorio Rossi, 1645)':
      'Pinacotheca Imaginum Illustrium (Gian Vittorio Rossi, 1645)',
  'Amsterdam 1645 · CAMENA TEI (CC BY-SA 4.0) · 306 entries':
      'Amsterdam 1645 · CAMENA TEI (CC BY-SA 4.0) · 306 entrées',
  'Naturalis Historiae Opus Novum · Herbal & Naturalia (Lonitzer, 1551)':
      'Naturalis Historiae Opus Novum · Herbier et naturalia (Lonitzer, 1551)',
  'Frankfurt 1551 · CAMENA TEI (CC BY-SA 4.0) · 168 entries':
      'Francfort 1551 · CAMENA TEI (CC BY-SA 4.0) · 168 entrées',
  'Imagines Deorum qui ab Antiquis Colebantur (Cartari, 1581)':
      'Imagines Deorum qui ab Antiquis Colebantur (Cartari, 1581)',
  'Lyon 1581 · CAMENA TEI (CC BY-SA 4.0) · 58 entries':
      'Lyon 1581 · CAMENA TEI (CC BY-SA 4.0) · 58 entrées',
  'Nominum Propriorum Index (Dupuy / de Thou, 1634)':
      'Nominum Propriorum Index (Dupuy / de Thou, 1634)',
  'Geneva 1634 · CAMENA TEI (CC BY-SA 4.0) · 17,886 entries':
      'Genève 1634 · CAMENA TEI (CC BY-SA 4.0) · 17 886 entrées',
  'Apparatus Eruditionis · Juridica Vocabula (Pexenfelder, 1704)':
      'Apparatus Eruditionis · Juridica Vocabula (Pexenfelder, 1704)',
  'Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0) · 1,118 entries':
      'Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0) · 1 118 entrées',
  'Apparatus Eruditionis · Index Germanico-Latinus (Pexenfelder, 1704)':
      'Apparatus Eruditionis · Index Germanico-Latinus (Pexenfelder, 1704)',
  'Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0) · 3,686 entries':
      'Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0) · 3 686 entrées',
  'Compendium Juris (Wolfgang Adam Lauterbach, c. 1697)':
      'Compendium Juris (Wolfgang Adam Lauterbach, v. 1697)',
  'Tübingen & Frankfurt c. 1697 · CAMENA TEI (CC BY-SA 4.0) · 370 entries':
      'Tübingen et Francfort v. 1697 · CAMENA TEI (CC BY-SA 4.0) · 370 entrées',
  'Bibliotheca Poetica (Johann Peter Lotichius, 1625–1628)':
      'Bibliotheca Poetica (Johann Peter Lotichius, 1625–1628)',
  'Frankfurt 1625–1628 · CAMENA TEI (CC BY-SA 4.0) · 202 entries':
      'Francfort 1625–1628 · CAMENA TEI (CC BY-SA 4.0) · 202 entrées',
  'Icones Virorum Doctrina Simul et Pietate Illustrium (Théodore de Bèze, 1580)':
      'Icones Virorum Doctrina Simul et Pietate Illustrium (Théodore de Bèze, 1580)',
  'Geneva 1580 · CAMENA TEI (CC BY-SA 4.0) · 130 entries':
      'Genève 1580 · CAMENA TEI (CC BY-SA 4.0) · 130 entrées',
  'Icones sive Imagines Virorum Literis Illustrium (Nicolaus Reusner, 1719)':
      'Icones sive Imagines Virorum Literis Illustrium (Nicolaus Reusner, 1719)',
  'Frankfurt 1719 · CAMENA TEI (CC BY-SA 4.0) · 90 entries':
      'Francfort 1719 · CAMENA TEI (CC BY-SA 4.0) · 90 entrées',
  'Ramdhun Sen Persian–English Dictionary · 1841 (column OCR, needs review)':
      'Dictionnaire persan-anglais de Ramdhun Sen · 1841 (OCR en colonnes, à réviser)',
  'Calcutta 1841 · IA PDM 1.0 fas+eng column OCR, 6,886 candidate entries':
      'Calcutta 1841 · IA PDM 1.0 OCR fas+eng en colonnes, 6 886 entrées candidates',
  'Barb Persisch–Deutsches Glossar · 1886 (column OCR, needs review)':
      'Glossaire persan-allemand de Barb · 1886 (OCR en colonnes, à réviser)',
  'Vienna 1886 · IA PDM 1.0 deu+frk column OCR, 2,139 candidate entries':
      'Vienne 1886 · IA PDM 1.0 OCR deu+frk en colonnes, 2 139 entrées candidates',
  'Wahrmund Deutsch–Neuarabisches Handwörterbuch · 1870 (column OCR, needs review)':
      'Dictionnaire allemand-arabe de Wahrmund · 1870 (OCR en colonnes, à réviser)',
  'Giessen 1870 (Vol. II, de→ar) · IA PDM 1.0 frk+deu+ara column OCR, 2,921 candidate entries': 'Giessen 1870 (t. II, de→ar) · IA PDM 1.0 OCR frk+deu+ara en colonnes, 2 921 entrées candidates',
  'Wahrmund Arabic–German Dictionary (OCR, needs review)':
      'Dictionnaire arabe-allemand de Wahrmund (OCR, à vérifier)',
  'Giessen 1887 · Internet Archive OCR, 28,412 candidate entries':
      'Giessen 1887 · OCR Internet Archive, 28 412 entrées candidates',

  'Smith & Hall Copious and Critical English–Latin Dictionary (OCR, needs review)':
      'Dictionnaire anglais-latin copieux et critique de Smith et Hall (OCR, à vérifier)',
  'New York 1871 · Internet Archive OCR, 11,298 candidate entries':
      'New York 1871 · OCR Internet Archive, 11 298 entrées candidates',

  'Sen Persian–English Dictionary (OCR, needs review)':
      'Dictionnaire persan-anglais de Sen (OCR, à vérifier)',
  'Calcutta 1841 · Internet Archive OCR, 6,581 candidate entries':
      'Calcutta 1841 · OCR Internet Archive, 6 581 entrées candidates',

  'Forcellini Totius Latinitatis Lexicon (OCR, needs review)':
      'Lexique latin de Forcellini, Totius Latinitatis Lexicon (OCR, à vérifier)',
  'London 1828 · Internet Archive OCR, 35,832 candidate entries':
      'Londres 1828 · OCR Internet Archive, 35 832 entrées candidates',

  'Nomenclator · Greek–Latin Topical Appendix (Junius, 1606)':
      'Nomenclator · Appendice thématique grec-latin (Junius, 1606)',
  'Paris 1606 · CAMENA TEI (CC BY-SA 4.0) · 2,297 entries':
      'Paris 1606 · CAMENA TEI (CC BY-SA 4.0) · 2 297 entrées',
  'Lexicon Iuridicum · Formulae Antiquae & De Verbis Feudalibus (Kahl, 1612)':
      'Lexicon Iuridicum · Formulae Antiquae et De Verbis Feudalibus (Kahl, 1612)',
  'Geneva 1612 · CAMENA TEI (CC BY-SA 4.0) · 459 entries':
      'Genève 1612 · CAMENA TEI (CC BY-SA 4.0) · 459 entrées',
  'Historia Naturalis · Zoological Encyclopedia (Jonston, 1650–1653)':
      'Historia Naturalis · Encyclopédie zoologique (Jonston, 1650–1653)',
  'Frankfurt 1650–1653 · CAMENA TEI (CC BY-SA 4.0) · 746 entries':
      'Francfort 1650–1653 · CAMENA TEI (CC BY-SA 4.0) · 746 entrées',
  'Compendium Privilegiorum et Gratiarum Societatis Iesu (1615)':
      'Compendium Privilegiorum et Gratiarum Societatis Iesu (1615)',
  'Rome 1615 · CAMENA TEI (CC BY-SA 4.0) · 119 entries':
      'Rome 1615 · CAMENA TEI (CC BY-SA 4.0) · 119 entrées',
  'Anatomia Reformata · Anatomical Reference (Bartholin, 1660)':
      'Anatomia Reformata · Référence anatomique (Bartholin, 1660)',
  'The Hague 1660 · CAMENA TEI (CC BY-SA 4.0) · 177 entries':
      'La Haye 1660 · CAMENA TEI (CC BY-SA 4.0) · 177 entrées',
  'Apparatus Eruditionis tam Rerum quam Verborum (Pexenfelder, 1670)':
      'Apparatus Eruditionis tam Rerum quam Verborum (Pexenfelder, 1670)',
  'Nuremberg 1670 · CAMENA TEI (CC BY-SA 4.0) · 101 entries':
      'Nuremberg 1670 · CAMENA TEI (CC BY-SA 4.0) · 101 entrées',
  'Compendium Medicinae Universae (Theodor Zwinger, 1724)':
      'Compendium Medicinae Universae (Theodor Zwinger, 1724)',
  'Basel 1724 · CAMENA TEI (CC BY-SA 4.0) · 98 entries':
      'Bâle 1724 · CAMENA TEI (CC BY-SA 4.0) · 98 entrées',
  'Freytag Lexicon Arabico-Latinum · 1837 (column OCR, needs review)':
      'Freytag Lexicon Arabico-Latinum · 1837 (OCR en colonnes, à réviser)',
  'Halle 1837 (ar→la) · IA PDM 1.0 ara+lat column OCR, 7,836 candidate entries':
      'Halle 1837 (ar→la) · IA PDM 1.0 OCR ara+lat en colonnes, 7 836 entrées candidates',
  'Wahrmund Neuarabisch–Deutsches Handwörterbuch · 1887, Part 1: أ–ش (column OCR, needs review)': 'Dictionnaire arabe-allemand de Wahrmund · 1887, 1re partie : أ–ش (OCR en colonnes, à réviser)',
  'Giessen 1887 (Part 1: أ–ش, ar→de) · IA Public Domain ara+frk+deu column OCR, 19,151 candidate entries': 'Giessen 1887 (1re partie : أ–ش, ar→de) · IA domaine public OCR ara+frk+deu en colonnes, 19 151 entrées candidates',
  'Zenker Türkisch–Arabisch–Persisches Handwörterbuch · 1866–1876 (column OCR, needs review)':
      'Dictionnaire turc-arabe-persan de Zenker · 1866–1876 (OCR en colonnes, à réviser)',
  'Leipzig 1866–1876 (Vols. I–II, ota/fa/ar→de/fr) · IA PDM 1.0 fas+deu+fra column OCR, 29,563 candidate entries': 'Leipzig 1866–1876 (t. I–II, ota/fa/ar→de/fr) · IA PDM 1.0 OCR fas+deu+fra en colonnes, 29 563 entrées candidates',
  'Vullers Lexicon Persico–Latinum · Vol. I (آ–د) & 1867 Supplement (column OCR, needs review)': 'Vullers Lexicon Persico-Latinum · t. I (آ–د) et Supplément 1867 (OCR en colonnes, à réviser)',
  'Bonn 1855 & 1867 (Vol. I آ–د + Verborum radices, fa→la) · IA Public Domain fas+lat column OCR, 27,961 candidate entries': 'Bonn 1855 et 1867 (t. I آ–د + Verborum radices, fa→la) · IA domaine public OCR fas+lat en colonnes, 27 961 entrées candidates',
  'Vullers Lexicon Persico–Latinum · Vol. II (ر–ي, 1864, MDZ column OCR, needs review)':
      'Vullers Lexicon Persico-Latinum · t. II (ر–ي, 1864, OCR MDZ en colonnes, à réviser)',
  'Bonn 1864 (Vol. II ر–ي, 1,566 pp., fa→la) · BSB MDZ NoC-NC 1.0 fas+lat column OCR, 43,310 candidate entries': 'Bonn 1864 (t. II ر–ي, 1 566 p., fa→la) · BSB MDZ NoC-NC 1.0 OCR fas+lat en colonnes, 43 310 entrées candidates',
  'Pape Handwörterbuch der griechischen Sprache · 2 vols. Α–Ω (1864, column OCR, needs review)':
      'Dictionnaire grec-allemand de Pape · 2 t. Α–Ω (1864, OCR en colonnes, à réviser)',
  'Braunschweig 1864 (Vols. I–II Α–Ω, grc→de) · UB Marburg PDM 1.0 grc+frk+deu column OCR, 57,428 candidate entries': 'Brunswick 1864 (t. I–II Α–Ω, grc→de) · UB Marbourg PDM 1.0 OCR grc+frk+deu en colonnes, 57 428 entrées candidates',
  'Bretschneider Lexicon Manuale Graeco–Latinum in libros Novi Testamenti · 1840 (column OCR, needs review)':
      'Lexicon Manuale Graeco-Latinum de Bretschneider · 1840 (OCR en colonnes, à réviser)',
  'Leipzig 1840 (complete A–Ω, grc→la) · IA Public Domain grc+lat column OCR, 3,364 candidate entries': 'Leipzig 1840 (complet A–Ω, grc→la) · IA domaine public OCR grc+lat en colonnes, 3 364 entrées candidates',
  'Steingass Comprehensive Persian–English Dictionary · 1892 (Persian-script column OCR, needs review)': 'Dictionnaire persan-anglais de Steingass · 1892 (écriture persane, OCR en colonnes, à réviser)',
  'London 1892 (1,556 pp., fa→en) · IA CC0 1.0 fas+eng column OCR, 38,231 candidate entries': 'Londres 1892 (1 556 p., fa→en) · IA CC0 1.0 OCR fas+eng en colonnes, 38 231 entrées candidates',
  'Steingass English–Arabic Dictionary · 1882 (column OCR, needs review)':
      'Dictionnaire anglais-arabe de Steingass · 1882 (OCR en colonnes, à réviser)',
  'London 1882 (484 pp., en→ar) · IA Public Domain eng+ara column OCR, 10,983 candidate entries': 'Londres 1882 (484 p., en→ar) · IA domaine public OCR eng+ara en colonnes, 10 983 entrées candidates',
  'Alexandre Dictionnaire grec–français · 1861 (3-column OCR, needs review)':
      'Dictionnaire grec-français d’Alexandre · 1861 (OCR 3 colonnes, à réviser)',
  'Paris 1861 (11th ed., 1,662 pp., grc→fr) · IA PDM 1.0 grc+fra 3-column OCR, 74,295 candidate entries': 'Paris 1861 (11e éd., 1 662 p., grc→fr) · IA PDM 1.0 OCR grc+fra 3 colonnes, 74 295 entrées candidates',
  'Quicherat & Daveluy Dictionnaire Latin–Français · 1892 (OCR, needs review)':
      'Dictionnaire latin-français de Quicherat et Daveluy · 1892 (OCR, à réviser)',
  'Paris 1892 (1,562 pp., la→fr) · IA PDM 1.0 OCR, 39,864 candidate entries':
      'Paris 1892 (1 562 p., la→fr) · IA PDM 1.0 OCR, 39 864 entrées candidates',
};
