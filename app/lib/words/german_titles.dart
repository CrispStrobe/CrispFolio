import 'package:folio_core/folio_core.dart' show storeBuild;

/// Titles and editions of the works in the catalogue, in German. They are looked
/// up as a whole, so that the titles of other texts stay as they are.
const germanTitles = {
  "Demonstration 1: On Faith (Syriac)": "Darlegung 1 über den Glauben (Syrisch)",
  "Demonstration 3: On Fasting (Syriac)": "Darlegung 3 über das Fasten (Syrisch)",
  "Demonstration 17: On the Messiah (Syriac)": "Darlegung 17 über den Messias (Syrisch)",
  "Demonstration 22: On Death and the Last Times (Syriac)":
      "Darlegung 22 über den Tod und die Endzeit (Syrisch)",
  "Narsai: Homily on Jonah (Syriac)": "Narsais Homilie über Jona (Syrisch)",
  "Narsai: Homily on Creation I (Syriac)": "Narsais erste Homilie über die Schöpfung (Syrisch)",
  "Narsai: Homily on the Flood (Syriac)": "Narsais Homilie über die Sintflut (Syrisch)",
  "Narsai: Homily on the Miracles of Moses (Syriac)":
      "Narsais Homilie über die Wunder des Mose (Syrisch)",
  "Peshitta Gospel of Matthew (Syriac)": "Matthäusevangelium der Peschitta (Syrisch)",
  "Narsai: Homily on David and Saul (Syriac)": "Narsais Homilie über David und Saul (Syrisch)",
  "Narsai: Homily on Solomon (Syriac)": "Narsais Homilie über Salomo (Syrisch)",
  "Narsai: Homily on the Three Children (Syriac)":
      "Narsais Homilie über die drei Jünglinge (Syrisch)",
  "Peshitta Gospel of Luke (Syriac)": "Lukasevangelium der Peschitta (Syrisch)",
  "Ephrem the Syrian: Hymns on Nisibis 46 (Syriac)":
      "Ephräm der Syrer, Hymne 46 über Nisibis (Syrisch)",
  "Ephrem the Syrian: Hymns on the Nativity 2 (Syriac)":
      "Ephräm der Syrer, Hymne 2 auf die Geburt Christi (Syrisch)",
  'Radak · Sefer HaShorashim (ספר השרשים)':
      'Radak · Sefer HaShorashim (ספר השרשים, Buch der Wurzeln)',
  'Berlin 1847 · Sefaria Public Domain digitization · 2,101 entries':
      'Berlin 1847 · gemeinfreies Digitalisat von Sefaria · 2.101 Einträge',
  'Sefer HeArukh · הערוך (Rabbinic dictionary)': 'Sefer HeArukh · הערוך (rabbinisches Wörterbuch)',
  'Lublin 1883 · Sefaria Public Domain digitization · 8,329 entries':
      'Lublin 1883 · gemeinfreies Digitalisat von Sefaria · 8.329 Einträge',
  'Georges 1843 · Lateinisch-deutsches Handwörterbuch (OCR, needs review)':
      'Georges 1843 · Lateinisch-deutsches Handwörterbuch (OCR, Prüfung erforderlich)',
  'Leipzig 1843 · ETH Zürich Rar 45845 · PDM 1.0 · 33,595 OCR candidate entries':
      'Leipzig 1843 · ETH Zürich Rar 45845 · PDM 1.0 · 33.595 mögliche OCR-Einträge',
  "1930 · Public Domain · Kufan numbering": "1930 · Gemeinfrei · Kufische Verszählung",
  "1861/1876 · Public Domain · Kufan-aligned (Flügel original)":
      "1861/1876 · Gemeinfrei · Kufische Zählung (im Original nach Flügel)",
  if (!storeBuild) ...{
    "القرآن الكريم · Arabic Wikisource": "القرآن الكريم · Arabische Wikisource",
    "Vocalized Arabic · Tier B (CC BY-SA 4.0)": "Vokalisiertes Arabisch · Stufe B (CC BY-SA 4.0)",
  },
  "Hebrew WordNet": "Hebräisches WordNet",
  "Modern Hebrew definitions and synonyms from Open Multilingual WordNet":
      "Neuhebräische Definitionen und Synonyme aus Open Multilingual WordNet",
  if (!storeBuild) ...{
    'فصول أبقراط · Aphorisms (Arabic excerpts, 1883)':
        'فصول أبقراط · Aphorismen (arabische Auszüge, 1883)',
    'فصول أبقراط · Aphorisms (Arabic, 1832)': 'فصول أبقراط · Aphorismen (Arabisch, 1832)',
    'رسالة حنين في كتب جالينوس · Letter on Galen (1925)':
        'رسالة حنين في كتب جالينوس · Brief über Galen (1925)',
    'المخروطات · Conics, Book V (Arabic, 1889)':
        'المخروطات · Kegelschnitte, Buch V (Arabisch, 1889)',
    'العبارة · On Interpretation (Arabic, 1913)': 'العبارة · Über die Auslegung (Arabisch, 1913)',
    'المقولات · Categories (Arabic, 1846)': 'المقولات · Kategorien (Arabisch, 1846)',
    'شرح أصول إقليدس · Elements commentary, Book I (1897)':
        'شرح أصول إقليدس · Kommentar zu Euklids Elementen, Buch I (1897)',
    'شرح أصول إقليدس · Elements commentary, Book II (1900)':
        'شرح أصول إقليدس · Kommentar zu Euklids Elementen, Buch II (1900)',
    'شرح أصول إقليدس · Elements commentary, Book III (1905)':
        'شرح أصول إقليدس · Kommentar zu Euklids Elementen, Buch III (1905)',
    'كتاب الشعر · Poetics (Arabic, 1887)': 'كتاب الشعر · Poetik (Arabisch, 1887)',
    'الشفاء، فن الشعر · Al-Šifāʾ, Poetics (1887)': 'الشفاء، فن الشعر · Aš-Šifāʾ, Poetik (1887)',
    'تقدمة المعرفة · Prognostic (Arabic excerpts, 1886)':
        'تقدمة المعرفة · Prognostikon (arabische Auszüge, 1886)',
    'عهد أبقراط · Hippocratic Oath (Arabic, 1882)':
        'عهد أبقراط · Hippokratischer Eid (Arabisch, 1882)',
  },
  'Führer der Unschlüssigen': 'Führer der Unschlüssigen',
  'Guide for the Perplexed': 'Führer der Unschlüssigen',
  'دلالة الحائرين · Arabic-script machine draft from Munk':
      'دلالة الحائرين · Arabische Schriftfassung nach Munk (maschineller Entwurf)',
  'Adolf Weiss, Leipzig 1923–24, three books': 'Adolf Weiss, Leipzig 1923–24, drei Bücher',
  'Redhouse Turkish and English Lexicon (OCR, needs review)':
      'Redhouse türkisch-englisches Wörterbuch (OCR, Prüfung nötig)',
  'Constantinople 1890 · Internet Archive OCR, 53,906 candidate entries':
      'Konstantinopel 1890 · Internet Archive OCR, 53.906 Kandidateneinträge',
  "Latin–German FreeDict Dictionary": "FreeDict-Wörterbuch Latein–Deutsch",
  "FreeDict 1.0.3 · 5,500 headwords": "FreeDict 1.0.3 · 5.500 Stichwörter",
  "Latin–English FreeDict Dictionary": "FreeDict-Wörterbuch Latein–Englisch",
  "FreeDict 0.1.2 · 2,305 headwords": "FreeDict 0.1.2 · 2.305 Stichwörter",
  "Arabic–English FreeDict Dictionary": "FreeDict-Wörterbuch Arabisch–Englisch",
  "FreeDict 0.6.3 · 52,996 headwords": "FreeDict 0.6.3 · 52.996 Stichwörter",
  "Turkish–English FreeDict Dictionary": "FreeDict-Wörterbuch Türkisch–Englisch",
  "FreeDict 0.3 · 1,026 headwords": "FreeDict 0.3 · 1.026 Stichwörter",
  "Turkish–German FreeDict Dictionary": "FreeDict-Wörterbuch Türkisch–Deutsch",
  "FreeDict 0.2.3 · 941 headwords": "FreeDict 0.2.3 · 941 Stichwörter",
  "Greek–Latin FreeDict+WikDict Dictionary": "FreeDict+WikDict-Wörterbuch Griechisch–Latein",
  "FreeDict+WikDict 2026.12.07 · 10,783 headwords":
      "FreeDict+WikDict 2026.12.07 · 10.783 Stichwörter",
  "Greek–German FreeDict+WikDict Dictionary": "FreeDict+WikDict-Wörterbuch Griechisch–Deutsch",
  "FreeDict+WikDict 2026.12.07 · 18,605 headwords":
      "FreeDict+WikDict 2026.12.07 · 18.605 Stichwörter",
  "Greek–English FreeDict+WikDict Dictionary": "FreeDict+WikDict-Wörterbuch Griechisch–Englisch",
  "FreeDict+WikDict 2026.12.07 · 43,252 headwords":
      "FreeDict+WikDict 2026.12.07 · 43.252 Stichwörter",
  "German–Latin FreeDict+WikDict Dictionary": "FreeDict+WikDict-Wörterbuch Deutsch–Latein",
  "FreeDict+WikDict 2026.12.07 · 11,906 headwords":
      "FreeDict+WikDict 2026.12.07 · 11.906 Stichwörter",
  "English–Latin FreeDict Dictionary": "FreeDict-Wörterbuch Englisch–Latein",
  "FreeDict 0.1.2 · 3,026 headwords": "FreeDict 0.1.2 · 3.026 Stichwörter",
  "Fürst Hebrew and Chaldee Lexicon (1867) · English":
      "Fürst, Hebräisches und chaldäisches Wörterbuch (1867) · Englisch",
  "London 1867 · RBT full-text transcription, 12,293 entries":
      "London 1867 · RBT-Volltext, 12.293 Einträge",
  "Brown-Driver-Briggs Hebrew and English Lexicon (unabridged)":
      "Brown-Driver-Briggs, Hebräisch–Englisch (ungekürzt)",
  "Oxford 1906 · unabridged transcription, 10,022 entries":
      "Oxford 1906 · vollständige Transkription, 10.022 Einträge",
  "Gesenius–Buhl 1915 German–Hebrew and Aramaic Index":
      "Gesenius–Buhl 1915, deutsches Register zum Hebräischen und Aramäischen",
  "Gesenius–Buhl 17th ed. 1915 · RBT reverse index, 7,071 entries":
      "Gesenius–Buhl, 17. Aufl. 1915 · RBT-Umkehrregister, 7.071 Einträge",
  "Gesenius–Tregelles Hebrew and Chaldee Lexicon (1857, full)":
      "Gesenius–Tregelles, Hebräisches und chaldäisches Wörterbuch (1857, vollständig)",
  "1857 · yesudas/bible-dictionary-app transcription, 8,641 entries":
      "1857 · Transkription yesudas/bible-dictionary-app, 8.641 Einträge",
  "Gesenius–Tregelles Hebrew and Chaldee Lexicon (1857, extracts)":
      "Gesenius–Tregelles, Hebräisches und chaldäisches Wörterbuch (1857, Auszüge)",
  "1857 · RBT short extracts, needs_review, 7,506 entries":
      "1857 · RBT-Kurzauszüge, ungeprüft, 7.506 Einträge",
  "Gesenius–Buhl Hebrew and Aramaic Dictionary · German":
      "Gesenius–Buhl, Hebräisches und aramäisches Wörterbuch · Deutsch",
  "17th ed., Leipzig 1915 · RBT transcription, 10,237 entries":
      "17. Aufl., Leipzig 1915 · RBT-Transkription, 10.237 Einträge",
  "Gesenius–Buhl Hebrew and Aramaic Dictionary · English (AI translation)":
      "Gesenius–Buhl, Hebräisches und aramäisches Wörterbuch · Englisch (KI-Übersetzung)",
  "17th ed., Leipzig 1915 · RBT English AI translation, 10,237 entries":
      "17. Aufl., Leipzig 1915 · englische KI-Übersetzung von RBT, 10.237 Einträge",
  "Strong’s Greek Dictionary": "Strongs griechisches Wörterbuch",
  "Strong’s Exhaustive Concordance, 1890 · Open Scriptures XML 1.4":
      "Strongs vollständige Konkordanz, 1890 · Open Scriptures XML 1.4",
  "Ingerslev Latin–German School Dictionary (OCR, needs review)":
      "Ingerslev, Lateinisch-deutsches Schulwörterbuch (OCR, ungeprüft)",
  "Braunschweig 1853 · ETH OCR, 21,169 candidate entries":
      "Braunschweig 1853 · ETH-OCR, 21.169 mögliche Einträge",
  "Döderlein’s Hand-book of Latin Synonymes": "Döderleins Handbuch der lateinischen Synonymik",
  "Andover 1875 · Project Gutenberg #33197": "Andover 1875 · Projekt Gutenberg Nr. 33197",
  "Döderlein, Manuel de synonymie latine (1865)":
      "Döderlein, Handbuch der lateinischen Synonymik (1865)",
  "Paris 1865 · Project Gutenberg #73700 · 3,311 entries":
      "Paris 1865 · Projekt Gutenberg Nr. 73700, 3.311 Einträge",
  "Latin WordNet 2.0 (Latin–English glosses)": "Latin WordNet 2.0 (lateinisch-englische Glossen)",
  "Latin WordNet 2.0 CSV export · 36,294 lemmas": "Latin WordNet 2.0, CSV-Export · 36.294 Lemmata",
  "Horae Latinae: Studies in Synonyms and Syntax (OCR, needs review)":
      "Horae Latinae, Studien zu Synonymen und Syntax (OCR, ungeprüft)",
  "London/New York 1901 · OCR, 462 English-headword articles":
      "London/New York 1901 · OCR, 462 englische Stichwortartikel",
  "ILC4CLARIN pilot · final hamza, sīn, wāw and yāʾ":
      "ILC4CLARIN-Pilot · Hamza, Sīn, Wāw und Yāʾ im Auslaut",
  "Dehkhoda Persian–English Lexicon (AI-assisted)": "Dehkhoda, Persisch–Englisch (KI-gestützt)",
  "Maani/Dehkhoda-Lexicon 2025 · 19,895 entries": "Maani/Dehkhoda-Lexicon 2025 · 19.895 Einträge",
  "Wiktionary: Egyptian, with English definitions":
      "Wiktionary, Ägyptisch mit englischen Definitionen",
  if (!storeBuild)
    "Salamis in Easy Attic Greek (readings only)": "Salamis in einfachem Attisch (nur Lesetexte)",
  if (!storeBuild)
    "Tales from Herodotus (readings only)": "Erzählungen aus Herodot (nur Lesetexte)",
  if (!storeBuild) "A First Greek Course (readings only)": "Erster Griechischkurs (nur Lesetexte)",
  if (!storeBuild)
    "Stories in Attic Greek (readings only)": "Geschichten auf Attisch (nur Lesetexte)",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1877":
        "Exocortex-Transkription mit Scan der Ausgabe von 1877",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1883":
        "Exocortex-Transkription mit Scan der Ausgabe von 1883",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1892":
        "Exocortex-Transkription mit Scan der Ausgabe von 1892",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1913":
        "Exocortex-Transkription mit Scan der Ausgabe von 1913",
  if (!storeBuild)
    "First Greek Reader: easy selections adapted from Xenophon and Thucydides (readings only)": "Erstes griechisches Lesebuch mit einfachen Texten nach Xenophon und Thukydides (nur Lesetexte)",
  if (!storeBuild)
    "First Greek Reader, with Notes and Vocabulary (readings only)":
        "Erstes griechisches Lesebuch mit Anmerkungen und Wortschatz (nur Lesetexte)",
  if (!storeBuild)
    "A Greek Boy at Home (readings only)": "Ein griechischer Junge zu Hause (nur Lesetexte)",
  if (!storeBuild) "A Greek Reader (readings only)": "Griechisches Lesebuch (nur Lesetexte)",
  if (!storeBuild)
    "A First Greek Reading Book: tales, anecdotes, fables, mythology, Grecian history (readings only)": "Erstes griechisches Lesebuch mit Erzählungen, Anekdoten, Fabeln, Mythologie und griechischer Geschichte (nur Lesetexte)",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1872":
        "Exocortex-Transkription mit Scan der Ausgabe von 1872",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1873":
        "Exocortex-Transkription mit Scan der Ausgabe von 1873",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1882":
        "Exocortex-Transkription mit Scan der Ausgabe von 1882",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1907":
        "Exocortex-Transkription mit Scan der Ausgabe von 1907",
  if (!storeBuild)
    "Exocortex transcription, linked scan 1909":
        "Exocortex-Transkription mit Scan der Ausgabe von 1909",
  "Constitution of Medina": "Gemeindeordnung von Medina",
  "Farewell Sermon": "Abschiedspredigt",
  "Bānat Suʿād": "Bānat Suʿād · Suʿād ist fort",
  "Early Islamic Works: authors, works, manuscripts and evidence":
      "Early Islamic Works · Autoren, Werke, Handschriften und Zeugnisse",
  "Catalogue snapshot 2026-12-29": "Katalogstand vom 29.12.2026",
  if (!storeBuild)
    "EIW/OpenITI Ibn Hishām recension, EIW row order":
        "EIW/OpenITI · Fassung des Ibn Hishām, Zeilenfolge nach EIW",
  "Greek–English Lexicon of the New Testament":
      "Griechisch-englisches Wörterbuch zum Neuen Testament",
  "Dodson 2010, Sandborg-Petersen 2012, Biblical Humanities XML":
      "Dodson 2010, Sandborg-Petersen 2012, XML von Biblical Humanities",
  if (!storeBuild) ...{
    "Euthyphro": "Euthyphron",
    "John Burnet, Platonis Opera 1, Oxford 1906 (GLTP source header)":
        "John Burnet, Platonis Opera 1, Oxford 1906 (Kopfzeile der GLTP-Quelle)",
    "Apology": "Apologie des Sokrates",
    "Crito": "Kriton",
    "Phaedo": "Phaidon",
    "Symposium": "Symposion",
    "John Burnet, Platonis Opera 2, Oxford 1910 (GLTP source header)":
        "John Burnet, Platonis Opera 2, Oxford 1910 (Kopfzeile der GLTP-Quelle)",
    "Meno": "Menon",
    "John Burnet, Platonis Opera 3, Oxford 1903 (GLTP source header)":
        "John Burnet, Platonis Opera 3, Oxford 1903 (Kopfzeile der GLTP-Quelle)",
    "Ion": "Ion",
    "Republic": "Der Staat",
    "John Burnet, Platonis Opera 4, Oxford 1905 (GLTP source header)":
        "John Burnet, Platonis Opera 4, Oxford 1905 (Kopfzeile der GLTP-Quelle)",
    "Enchiridion (Schenkl)": "Handbüchlein (Schenkl)",
    "Heinrich Schenkl, Teubner, 1916, GLTP reference-text edition":
        "Heinrich Schenkl, Teubner, 1916, GLTP-Ausgabe mit Stellenangaben",
    "Enchiridion (Long)": "Handbüchlein (Long)",
    "George Long, George Bell and Sons, 1890, GLTP reference-text edition":
        "George Long, George Bell and Sons, 1890, GLTP-Ausgabe mit Stellenangaben",
    "Enchiridion (Higginson)": "Handbüchlein (Higginson)",
    "Thomas Wentworth Higginson, Thomas Nelson and Sons, 1890, GLTP reference-text edition":
        "Thomas Wentworth Higginson, Thomas Nelson and Sons, 1890, GLTP-Ausgabe mit Stellenangaben",
    "A Greek Boy at Home": "Ein griechischer Junge zu Hause",
    "London, Blackie, 1909. Binns transcription formatted by Hardison":
        "London, Blackie, 1909. Transkription von Binns, formatiert von Hardison",
    "Stories and Legends (selected readings)": "Geschichten und Sagen (Auswahl)",
    "1908 as identified by the GLTP project. Partial transcription":
        "1908 nach Angaben des GLTP. Teiltranskription",
    "An Epitome of the New Testament": "Abriss des Neuen Testaments",
    "Notre Dame, University Press, preface dated May 1900. GLTP transcription":
        "Notre Dame, University Press, Vorwort vom Mai 1900. GLTP-Transkription",
    "An Epitome of the New Testament (Greek–English vocabulary)":
        "Abriss des Neuen Testaments (griechisch-englisches Vokabular)",
    "Salamis in Easy Attic Greek": "Salamis in einfachem Attisch",
    "Adapted by Gerald Maclean Edwards, Cambridge University Press 1913":
        "Bearbeitet von Gerald Maclean Edwards, Cambridge University Press 1913",
    "The Greek War of Independence (1821–1827)": "Der griechische Unabhängigkeitskrieg (1821–1827)",
    "London, Swan Sonnenschein, 1906; GLTP corrected OCR":
        "London, Swan Sonnenschein, 1906 · korrigierte GLTP-Texterkennung",
    "Stories in Attic Greek": "Geschichten auf Attisch",
    "London, Rivingtons, 1883; corrected GLTP transcription":
        "London, Rivingtons, 1883 · korrigierte GLTP-Transkription",
    "Tales from Herodotus: with Attic Dialectical Forms":
        "Erzählungen aus Herodot mit attischen Dialektformen",
    "Macmillan, London and New York, 1895; GLTP transcription":
        "Macmillan, London und New York, 1895 · GLTP-Transkription",
    "Formulae Colloquiorum Puerilium (Greek translation)":
        "Formulae Colloquiorum Puerilium (griechische Übersetzung)",
    "Ruland, Augsburg 1556; modern teaching edition by Fergus Walsh":
        "Ruland, Augsburg 1556 · moderne Schulausgabe von Fergus Walsh",
    "1 Clement": "Erster Clemensbrief",
    "Open Apostolic Fathers (2019), corrected Lake 1912–1913":
        "Open Apostolic Fathers (2019) · korrigierte Ausgabe nach Lake 1912–1913",
    "2 Clement": "Zweiter Clemensbrief",
    "Ignatius to the Ephesians": "Ignatius an die Epheser",
    "Ignatius to the Magnesians": "Ignatius an die Magnesier",
    "Ignatius to the Trallians": "Ignatius an die Trallianer",
    "Ignatius to the Romans": "Ignatius an die Römer",
    "Ignatius to the Philadelphians": "Ignatius an die Philadelphier",
    "Ignatius to the Smyrnaeans": "Ignatius an die Smyrnäer",
    "Ignatius to Polycarp": "Ignatius an Polykarp",
    "Polycarp to the Philippians": "Polykarp an die Philipper",
    "Didache": "Didache (Lehre der zwölf Apostel)",
    "Epistle of Barnabas": "Barnabasbrief",
    "Shepherd of Hermas": "Der Hirt des Hermas",
    "Martyrdom of Polycarp": "Martyrium des Polykarp",
    "Epistle to Diognetus": "Brief an Diognet",
  },
  if (!storeBuild)
    "Bonaventure: Wroot citation and authority index":
        "Bonaventura: Wroot-Zitat- und Autoritätenregister",
  if (!storeBuild)
    "Wroot source ledger (unverified editorial evidence)":
        "Wroot-Quellennachweise (ungeprüfte redaktionelle Angaben)",
  if (!storeBuild) "A First Greek Reader (readings)": "A First Greek Reader (Lesetexte)",
  if (!storeBuild)
    "Exocortex transcription; exact print impression unconfirmed":
        "Exocortex-Transkription; genauer Druckabzug unbestätigt",
  'Kurze Einleitung in das Studium der Theologie · 1819 · Lesetext':
      'Kurze Einleitung in das Studium der Theologie · 1819 · Lesetext',
  'Kurze Einleitung in das Studium der Theologie · 1819 · Diplomatisch':
      'Kurze Einleitung in das Studium der Theologie · 1819 · Diplomatisch',
  'Tübingen, Heinrich Laupp, 1819 · Harvard und Bern':
      'Tübingen, Heinrich Laupp, 1819 · Harvard und Bern',
  'Dux neutrorum': 'Dux neutrorum',
  if (!storeBuild)
    'Paris, Josse Bade, 1520. Staatsbibliothek Bamberg, .5 C 11#2.':
        'Paris, Josse Bade, 1520. Staatsbibliothek Bamberg, .5 C 11#2.',
  if (!storeBuild)
    'Paris, Josse Bade, 1520. Bayerische Staatsbibliothek, 2 A.hebr. 180.':
        'Paris, Josse Bade, 1520. Bayerische Staatsbibliothek, 2 A.hebr. 180.',
  if (!storeBuild)
    'Paris, Josse Bade, 1520. Bayerische Staatsbibliothek, 2 A.hebr. 180. Layout repair review.': 'Paris, Josse Bade, 1520. Bayerische Staatsbibliothek, 2 A.hebr. 180. Layoutkorrektur zur Durchsicht.',
  if (!storeBuild)
    'Paris, Josse Bade, 1520. Staatliche Bibliothek Regensburg, 999/2Theol.syst.277.':
        'Paris, Josse Bade, 1520. Staatliche Bibliothek Regensburg, 999/2Theol.syst.277.',
  if (!storeBuild) 'Paris, Josse Bade, 1520. BnF, A-588.': 'Paris, Josse Bade, 1520. BnF, A-588.',
  'Munich, Clm 7936 b': 'München, Clm 7936 b',
  'Sorbonne MS 601': 'Sorbonne MS 601',
  if (!storeBuild) 'Saint-Omer, Ms. 0608': 'Saint-Omer, Ms. 0608',
  'Graz, MS II 482': 'Graz, MS II 482',
  if (!storeBuild) 'Oxford, MS. Bodl. 437': 'Oxford, MS. Bodl. 437',
  'I.30 §2, image-checked apparatus sample': 'I.30 §2, bildgeprüftes Apparatmuster',
  if (!storeBuild) 'Cambridge, Trinity College, O.8.37': 'Cambridge, Trinity College, O.8.37',
  'Lane’s Arabic–English Lexicon': 'Arabisch-englisches Wörterbuch von Lane',
  'Alpheios TEI edition, articles by headword':
      'TEI-Ausgabe von Alpheios, nach Stichwörtern geordnet',
  'al-Qāmūs al-muḥīṭ · القاموس المحيط': 'al-Qāmūs al-muḥīṭ · القاموس المحيط',
  'ILC4CLARIN · selected Arabic articles from 26 sections':
      'ILC4CLARIN · Ausgewählte arabische Artikel aus 26 Abschnitten',
  'Lisān al-ʿArab': 'Lisān al-ʿArab',
  'Dār Ṣādir via OpenITI, marked root articles': 'Dār Ṣādir über OpenITI, markierte Wurzelartikel',
  'Arabic ChainBank': 'Arabische ChainBank',
  'Version 1.3, derivational word families': 'Version 1.3, Wortfamilien nach Ableitung',
  'Arabic WordNet': 'Arabisches WordNet',
  'Arabic synonym groups from Open Multilingual WordNet':
      'Arabische Synonymgruppen aus Open Multilingual WordNet',
  'Arabic Verb Tables': 'Arabische Verbtabellen',
  'Attested verb patterns and transitivity by root':
      'Belegte Verbstämme und Transitivität nach Wurzeln',
  // Dictionaries
  'Latin dictionary': 'Lateinisches Wörterbuch',
  "Whitaker's WORDS, dictionary of Latin": 'Whitaker’s WORDS, lateinisch-englisch',
  'Strong’s Hebrew and Aramaic Dictionary': 'Strongs hebräisches und aramäisches Wörterbuch',
  'Open Scriptures HebrewStrong XML': 'Open Scriptures · HebrewStrong (XML)',
  'A Manual Greek Lexicon of the New Testament': 'Griechisches Handwörterbuch zum Neuen Testament',
  'Abbott-Smith 1922 · TEI': 'Abbott-Smith 1922 · TEI',
  'Brief lexicon of biblical Greek': 'Kurzes Wörterbuch des biblischen Griechisch',
  'Translators Brief lexicon of Extended Strongs for Greek, based on Abbott-Smith':
      'Translators Brief lexicon of Extended Strongs for Greek, nach Abbott-Smith',
  'Hebrew and English Lexicon (Brown, Driver, Briggs)':
      'Hebräisch-englisches Wörterbuch (Brown, Driver, Briggs)',
  'Greek-English Lexicon (Liddell, Scott, Jones), complete':
      'Griechisch-englisches Wörterbuch (Liddell, Scott, Jones), vollständig',
  'Ninth edition, 1940: 116,000 words with their places, from Homer to late antiquity':
      'Neunte Auflage, 1940: 116.000 Wörter mit ihren Belegstellen, von Homer bis zur Spätantike',
  'A Latin Dictionary (Lewis and Short)': 'Lateinisch-englisches Wörterbuch (Lewis und Short)',
  'Edition of 1879: 51,000 words with their places, from the beginnings to the Church Fathers': 'Ausgabe von 1879: 51.000 Wörter mit ihren Belegstellen, von den Anfängen bis zu den Kirchenvätern',
  'Greek-English Lexicon (Liddell, Scott, Jones)':
      'Griechisch-englisches Wörterbuch (Liddell, Scott, Jones)',
  'Translators Formatted full LSJ Bible lexicon: the full articles for biblical words': 'Translators Formatted full LSJ Bible lexicon: die vollständigen Artikel zu biblischen Wörtern',
  'UBS Dictionary of the Greek New Testament': 'UBS-Wörterbuch zum griechischen Neuen Testament',
  'UBS Dictionary of Biblical Hebrew': 'UBS-Wörterbuch des biblischen Hebräisch',
  'UBS Dictionary of the Greek New Testament, in French':
      'UBS-Wörterbuch zum griechischen Neuen Testament, französisch',
  'UBS Dictionary of Biblical Hebrew, in French':
      'UBS-Wörterbuch des biblischen Hebräisch, französisch',
  'UBS Dictionary of the Greek New Testament, in Spanish':
      'UBS-Wörterbuch zum griechischen Neuen Testament, spanisch',
  'UBS Dictionary of Biblical Hebrew, in Spanish':
      'UBS-Wörterbuch des biblischen Hebräisch, spanisch',
  'UBS Dictionary of the Greek New Testament, in Portuguese':
      'UBS-Wörterbuch zum griechischen Neuen Testament, portugiesisch',
  'UBS Dictionary of Biblical Hebrew, in Portuguese':
      'UBS-Wörterbuch des biblischen Hebräisch, portugiesisch',
  'Meanings and semantic domains after Louw and Nida, with every place':
      'Bedeutungen und Wortfelder nach Louw und Nida, mit allen Stellen',
  'Meanings and semantic domains, with every place':
      'Bedeutungen und Wortfelder, mit allen Stellen',
  'Animals, plants and things of the Bible, by their Greek words':
      'Tiere, Pflanzen und Dinge der Bibel, nach ihren griechischen Wörtern',
  'Animals, plants and things of the Bible, by their Hebrew words':
      'Tiere, Pflanzen und Dinge der Bibel, nach ihren hebräischen Wörtern',
  'UBS handbooks on fauna, flora and realia: 760 articles with advice for translators':
      'Handbücher der UBS zu Fauna, Flora und Realien: 760 Artikel mit Rat für Übersetzer',
  'Wiktionary: Ancient Greek, with English definitions':
      'Wiktionary: Altgriechisch, englisch erklärt',
  'Wiktionary: Latin, with English definitions': 'Wiktionary: Latein, englisch erklärt',
  'Wiktionary: Hebrew, with English definitions': 'Wiktionary: Hebräisch, englisch erklärt',
  'Wiktionary: Aramaic, with English definitions': 'Wiktionary: Aramäisch, englisch erklärt',
  'Wiktionary: Classical Syriac, with English definitions':
      'Wiktionary: Klassisches Syrisch, englisch erklärt',
  'Wiktionary: Arabic, with English definitions': 'Wiktionary: Arabisch, englisch erklärt',
  'Wiktionary: Persian, with English definitions': 'Wiktionary: Persisch, englisch erklärt',
  'Wiktionary: Ottoman Turkish, with English definitions':
      'Wiktionary: Osmanisches Türkisch, englisch erklärt',
  'Wiktionary: Coptic, with English definitions': 'Wiktionary: Koptisch, englisch erklärt',
  'Wiktionary: Middle High German, with English definitions':
      'Wiktionary: Mittelhochdeutsch, englisch erklärt',
  'Wiktionary: Old High German, with English definitions':
      'Wiktionary: Althochdeutsch, englisch erklärt',
  'Wiktionary: Ancient Greek, with German definitions':
      'Wiktionary: Altgriechisch, deutsch erklärt',
  'Wiktionary: Latin, with German definitions': 'Wiktionary: Latein, deutsch erklärt',
  'Wiktionary: German, with German definitions': 'Wiktionary: Deutsch, deutsch erklärt',
  'Meanings, etymology and related words, as of December 2026':
      'Bedeutungen, Herkunft und verwandte Wörter, Stand Dezember 2026',
  'Synonyms, wider and narrower terms, and English words with the same meaning':
      'Synonyme, Ober- und Unterbegriffe und englische Wörter gleicher Bedeutung',
  'Meanings, synonyms, wider and narrower terms, and German words with the same meaning':
      'Bedeutungen, Synonyme, Ober- und Unterbegriffe und deutsche Wörter gleicher Bedeutung',

  // Notes on the Bible
  'Aquifer Open Bible Dictionary': 'Aquifer: Bibellexikon, englisch',
  'Aquifer Open Study Notes': 'Aquifer: Anmerkungen zur Bibel, englisch',
  'People, places and things of the Bible (ACAI)':
      'Personen, Orte und Dinge der Bibel (ACAI), englisch',
  'Aquifer Open Bible Dictionary, in French': 'Aquifer: Bibellexikon, französisch',
  'Aquifer Open Study Notes, in French': 'Aquifer: Anmerkungen zur Bibel, französisch',
  'People, places and things of the Bible (ACAI), in French':
      'Personen, Orte und Dinge der Bibel (ACAI), französisch',
  'Aquifer Open Bible Dictionary, in Spanish': 'Aquifer: Bibellexikon, spanisch',
  'Aquifer Open Study Notes, in Spanish': 'Aquifer: Anmerkungen zur Bibel, spanisch',
  'People, places and things of the Bible (ACAI), in Spanish':
      'Personen, Orte und Dinge der Bibel (ACAI), spanisch',
  'Aquifer Open Bible Dictionary, in Portuguese': 'Aquifer: Bibellexikon, portugiesisch',
  'Aquifer Open Study Notes, in Portuguese': 'Aquifer: Anmerkungen zur Bibel, portugiesisch',
  'People, places and things of the Bible (ACAI), in Portuguese':
      'Personen, Orte und Dinge der Bibel (ACAI), portugiesisch',
  'Who and what is named in each verse, with a short description':
      'Wer und was in jedem Vers genannt ist, mit kurzer Beschreibung',
  'Hebrew Old Testament Text Project, in French': 'Hebrew Old Testament Text Project, französisch',
  'Preliminary and Interim Report: 4,515 places where the Hebrew text is in doubt':
      'Vorläufiger Bericht: 4.515 Stellen, an denen der hebräische Text unsicher ist',
  'Cross-references of the Bible': 'Querverweise der Bibel',
  '340,000 places that belong together, most from the Treasury of Scripture Knowledge, with the votes of readers': '340.000 Stellen, die zusammengehören, die meisten aus dem Treasury of Scripture Knowledge, mit den Stimmen von Lesern',
  'Parallel passages of the Bible': 'Parallelstellen der Bibel',
  'Parallel accounts and quotations in both Testaments, from Paratext':
      'Parallelberichte und Zitate in beiden Testamenten, aus Paratext',

  // Texts
  'SBL Greek New Testament, with MACULA Greek morphology and glosses':
      'SBL Greek New Testament, mit Formen und Glossen von MACULA Greek',
  'Eberhard Nestle, British and Foreign Bible Society 1904, with morphology':
      'Eberhard Nestle, British and Foreign Bible Society 1904, mit Formen',
  'Westminster Leningrad Codex, with Open Scriptures morphology from MACULA Hebrew':
      'Westminster Leningrad Codex, mit Formen von Open Scriptures aus MACULA Hebrew',
  'H. B. Swete, The Old Testament in Greek, with Morpheus morphology':
      'H. B. Swete, The Old Testament in Greek, mit Formen von Morpheus',
  'IAHLT Knesset Hebrew treebank': 'IAHLT-Baumbank für Hebräisch aus der Knesset',
  'Knesset protocols with syntax and named entities':
      'Knesset-Protokolle mit Syntax und benannten Entitäten',
  'Tatoeba English and German': 'Tatoeba, Englisch und Deutsch',
  'Tatoeba Arabic and German': 'Tatoeba, Arabisch und Deutsch',
  'Tatoeba Arabic and English': 'Tatoeba, Arabisch und Englisch',
  'Tatoeba linked Arabic and German sentences':
      'Verknüpfte arabische und deutsche Sätze aus Tatoeba',
  'Tatoeba linked Arabic and English sentences':
      'Verknüpfte arabische und englische Sätze aus Tatoeba',
  'Tatoeba: linked English and German sentences':
      'Tatoeba: verknüpfte englische und deutsche Sätze',
  'Masnavi-ye Maʿnavi, book 1': 'Masnavi-ye Maʿnavi, Buch 1',
  'Epigraphic Database Heidelberg': 'Epigraphische Datenbank Heidelberg',
  '81,883 Latin and Greek inscriptions of the Roman empire, by province':
      '81.883 lateinische und griechische Inschriften des Römischen Reiches, nach Provinzen',
  'With the translation tables, which link every word to the Hebrew and Greek': 'Mit den Übersetzungstabellen, die jedes Wort mit dem Hebräischen und Griechischen verknüpfen',
  'With Apocrypha and Strong’s numbers': 'Mit Apokryphen und den Nummern von Strong',
  'Challoner revision': 'Revision von Challoner',
  'The Septuagint in English': 'Die Septuaginta, englisch',
  'L. C. L. Brenton, Greek text': 'L. C. L. Brenton, griechischer Text',
  'Smith and Van Dyck': 'Smith und Van Dyck',
  'Tanzil, Uthmani': 'Tanzil, uthmanische Schrift',
  'Tanzil, Simple clean': 'Tanzil, einfacher Text ohne Vokalzeichen',
  'Tanzil, Uthmani minimal': 'Tanzil, uthmanische Schrift mit reduzierten Zeichen',
  'Tanzil, simple text with vowel signs': 'Tanzil, einfacher Text mit Vokalzeichen',

  'Mishnah': 'Mischna',
  'Rashi on the Pentateuch': 'Raschi zum Pentateuch',
  'with vowel points, M. Rosenbaum and A. M. Silbermann, London 1929-1934':
      'mit Vokalpunkten, M. Rosenbaum und A. M. Silbermann, London 1929-1934',
  "after the Kaufmann manuscript, with vowel points, edited by Dan Be'eri":
      'nach der Handschrift Kaufmann, mit Vokalpunkten, herausgegeben von Dan Be’eri',
  // Lists of word forms
  'Latin word forms': 'Lateinische Wortformen',
  'Greek word forms': 'Griechische Wortformen',
  'Arabic word forms': 'Arabische Wortformen',
  'Persian word forms': 'Persische Wortformen',
  'German word forms': 'Deutsche Wortformen',
  'Ancient Greek inflection': 'Altgriechische Flexion',
  'Latin inflection': 'Lateinische Flexion',
  'Arabic inflection': 'Arabische Flexion',
  'Persian inflection': 'Persische Flexion',
  'German inflection': 'Deutsche Flexion',
  'For finding dictionary forms': 'Zum Auffinden der Grundformen',
  'More word forms for finding dictionary forms, as of December 2026':
      'Weitere Wortformen zum Auffinden der Grundformen, Stand Dezember 2026',
  // Online Critical Pseudepigrapha
  'Life of Adam and Eve': 'Leben Adams und Evas',
  'Andronicus and Asaph (Zodiac of the Patriarchs)':
      'Andronikus und Asaph (Tierkreis der Patriarchen)',
  'Mingana 1917 Syriac': 'Mingana 1917, syrisch',
  'Mingana 1917 English': 'Mingana 1917, englisch',
  'Greek Apocalypse of Ezra': 'Griechische Esra-Apokalypse',
  'De Adami compositione et nomine': 'Über Adams Erschaffung und Namen',
  'Letter of Aristeas to Philocrates': 'Brief des Aristeas an Philokrates',
  'Thackeray in Swete 1914': 'Thackeray bei Swete 1914',
  'Assumption of Moses': 'Himmelfahrt des Mose',
  'Narratio de Moyse et Josue': 'Erzählung von Mose und Josua',
  'Prayer of Manasseh': 'Gebet des Manasse',
  'Ryle in Charles 1913': 'Ryle bei Charles 1913',
  'History of the Repentance of Adam and Eve (Armenian)':
      'Geschichte der Buße Adams und Evas (armenische Fassung)',
  'Sentences of Pseudo-Phocylides': 'Sentenzen des Pseudo-Phokylides',
  'Apocalypse of Sedrach': 'Apokalypse des Sedrach',
  'Sibylline Oracles': 'Sibyllinische Orakel',
  'Testament of Abraham': 'Testament Abrahams',
  'James 1892 recension A': 'James 1892, Rezension A',
  'James 1892 recension B': 'James 1892, Rezension B',
  'Testament of Hezekiah (Ascension of Isaiah 3:13–4:18)':
      'Testament Hiskijas (Himmelfahrt Jesajas 3,13–4,18)',
  'Charles 1900 (includes contextual reading)': 'Charles 1900 (mit einleitendem Kontext)',
  'Threnus Seilae filiae Iephte in monte Stelac':
      'Klage der Seila, Tochter Jiftachs, auf dem Berg Stelac',
  'James 1893 manuscript excerpt': 'James 1893, Handschriftenauszug',
  'James 1917 LAB parallel, not exact translation of excerpt':
      'James 1917, LAB-Paralleltext mit Abweichungen vom Auszug',
  'Treatise of Shem': 'Traktat des Sem',
  'Vision of Elijah': 'Vision des Elija',
  'Tischendorf 1866': 'Tischendorf 1866',
  'Förster 1908': 'Förster 1908',
  'Ceriani 1861': 'Ceriani 1861',
  'Vassiliev 1893': 'Vassiliev 1893',
  'Issaverdens 1901': 'Issaverdens 1901',
  'Bergk 1882': 'Bergk 1882',
  'James 1893': 'James 1893',
  'Geffcken 1902': 'Geffcken 1902',
  'De Bruyne 1925': 'De Bruyne 1925',
  "Corpus iuris canonici II · Decretals": "Corpus iuris canonici II · Dekretalen",
  "Friedberg 1881 · Schonhardt": "Friedberg 1881 · Schonhardt",
  "1917 Codex iuris canonici · Canons 1–2414": "Codex iuris canonici 1917 · Kanones 1–2414",
  "Atzeni · Rome 2007, without source notes": "Atzeni · Rom 2007, ohne Quellenangaben",
  "1917 Codex iuris canonici · Canons 864–865": "Codex iuris canonici 1917 · Kanones 864–865",
  "Fontes · Nicaea I, canon 13": "Fontes · Nizäa I, Kanon 13",
  "Gratian · C.26 q.6 c.9": "Gratian · C.26 q.6 c.9",
  "Eusebius · Church History (Greek)": "Eusebius · Kirchengeschichte (Griechisch)",
  "GermanSwordModules · 1.2": "GermanSwordModules · 1.2",
  "Eusebius · Life of Constantine and Oration": "Eusebius · Leben Konstantins und Rede",
  "Eusebius · Church History (German)": "Eusebius · Kirchengeschichte (Deutsch)",
  "GermanSwordModules · 1.0": "GermanSwordModules · 1.0",
  "Augustine · Confessions (German)": "Augustinus · Bekenntnisse (Deutsch)",
  "Possidius · Life of Augustine and Augustine · Confessions":
      "Possidius · Leben des Augustinus und Augustinus · Bekenntnisse",
  "L. Moreau · Flammarion": "L. Moreau · Flammarion",
  "Eusebius · Church History and Life of Constantine":
      "Eusebius · Kirchengeschichte und Leben Konstantins",
  "Schaff & Wace · NPNF II.1": "Schaff & Wace · NPNF II.1",
  "Socrates and Sozomen · Ecclesiastical Histories": "Sokrates und Sozomenos · Kirchengeschichten",
  "Schaff & Wace · NPNF II.2": "Schaff & Wace · NPNF II.2",
  "Theodoret, Jerome, Gennadius and Rufinus · Historical writings":
      "Theodoret, Hieronymus, Gennadius und Rufinus · Historische Schriften",
  "Schaff & Wace · NPNF II.3": "Schaff & Wace · NPNF II.3",
  "Athanasius · Selected works and letters": "Athanasius · Ausgewählte Werke und Briefe",
  "Schaff & Wace · NPNF II.4": "Schaff & Wace · NPNF II.4",
  "The seven ecumenical councils and related canons":
      "Die sieben ökumenischen Konzilien und weitere Kanones",
  "Schaff & Wace · NPNF II.14": "Schaff & Wace · NPNF II.14",
  if (!storeBuild) ...{
    "Lumen fidei": "Lumen fidei",
    "Francis · LiLa 2013": "Franziskus · LiLa 2013",
    "Laudato si’": "Laudato si’",
    "Francis · LiLa 2015": "Franziskus · LiLa 2015",
    "Fratres omnes": "Fratres omnes",
    "Francis · LiLa 2020": "Franziskus · LiLa 2020",
    "Council of Trent · Latin sessions I–XXV": "Konzil von Trient · Lateinische Sitzungen I–XXV",
    "Padua · Manfrè 1738": "Padua · Manfrè 1738",
    "Trent XXV · Saints, relics and images": "Trient XXV · Heilige, Reliquien und Bilder",
    "Chanut · Paris 1674, pp. 382–387": "Chanut · Paris 1674, S. 382–387",
  },
  "Council of Trent · Canons, decrees and bulls": "Konzil von Trient · Kanones, Dekrete und Bullen",
  "J. Waterworth · 1848": "J. Waterworth · 1848",
  "History of the Council of Trent": "Geschichte des Konzils von Trient",
  "Vatican I, the Syllabus and professions of faith":
      "Vatikanum I, Syllabus und Glaubensbekenntnisse",
  "Devin-Adair · 1912": "Devin-Adair · 1912",
  "Leo XIII · The Great Encyclical Letters": "Leo XIII. · Die großen Enzykliken",
  "Benziger · 1903": "Benziger · 1903",
  "Augsburg Confession": "Augsburger Bekenntnis",
  "Concordia Triglotta · 1921": "Concordia Triglotta · 1921",
  "Apology of the Augsburg Confession": "Apologie des Augsburger Bekenntnisses",
  "Heidelberg Catechism": "Heidelberger Katechismus",
  "E. R. Good & Bro. · 1879": "E. R. Good & Bro. · 1879",
  'A Dictionary of the Targumim, the Talmud Babli and Yerushalmi, and the Midrashic Literature':
      'Jastrows Wörterbuch des Targum, Talmud und Midrasch',
  'London: Luzac, 1903 · Sefaria TEI, print-collated':
      'London: Luzac 1903 · Sefaria-TEI, mit Druck abgeglichen',
  'Thayer’s Greek-English Lexicon of the New Testament':
      'Thayers griechisch-englisches Wörterbuch zum Neuen Testament',
  '1889 · digitized CC0 text': '1889 · digitalisierter CC0-Text',
  'Wiktionary: Turkish, with English definitions': 'Wiktionary: Türkisch, englisch erklärt',
  'Wiktionary: Turkish, with German definitions': 'Wiktionary: Türkisch, deutsch erklärt',
  'Wiktionary: Arabic, with German definitions': 'Wiktionary: Arabisch, deutsch erklärt',
  'Wiktionary: Sanskrit, with English definitions': 'Wiktionary: Sanskrit, englisch erklärt',
  'Wiktionary: Middle English, with English definitions':
      'Wiktionary: Mittelenglisch, englisch erklärt',
  'Wiktionary: Middle Dutch, with English definitions':
      'Wiktionary: Mittelniederländisch, englisch erklärt',
  'Wiktionary: Greek, with German definitions': 'Wiktionary: Neugriechisch, deutsch erklärt',
  'Wiktionary: Greek, with English definitions': 'Wiktionary: Griechisch, englisch erklärt',
  'Wiktionary: Pali, with English definitions': 'Wiktionary: Pali, englisch erklärt',
  'Wiktionary: Gothic, with English definitions': 'Wiktionary: Gotisch, englisch erklärt',
  'Wiktionary: Old Norse, with English definitions': 'Wiktionary: Altnordisch, englisch erklärt',
  'Wiktionary: Old French, with English definitions':
      'Wiktionary: Altfranzösisch, englisch erklärt',
  'Wiktionary: Middle French, with English definitions':
      'Wiktionary: Mittelfranzösisch, englisch erklärt',
  'Wiktionary: Akkadian, with English definitions': 'Wiktionary: Akkadisch, englisch erklärt',
  'Wiktionary: Sumerian, with English definitions': 'Wiktionary: Sumerisch, englisch erklärt',
  'Wiktionary: Ugaritic, with English definitions': 'Wiktionary: Ugaritisch, englisch erklärt',
  'Wiktionary: Old English, with English definitions': 'Wiktionary: Altenglisch, englisch erklärt',
  'Wiktionary: Old Persian, with English definitions': 'Wiktionary: Altpersisch, englisch erklärt',
  'Wiktionary: Hittite, with English definitions': 'Wiktionary: Hethitisch, englisch erklärt',
  'Wiktionary: Old Irish, with English definitions': 'Wiktionary: Altirisch, englisch erklärt',
  'Wiktionary: Old Saxon, with English definitions': 'Wiktionary: Altsächsisch, englisch erklärt',
  'Wiktionary: Old Church Slavonic, with English definitions':
      'Wiktionary: Altkirchenslawisch, englisch erklärt',
  'Wiktionary: Old East Slavic, with English definitions':
      'Wiktionary: Altostslawisch, englisch erklärt',
  'Wiktionary: Old Occitan, with English definitions':
      'Wiktionary: Altokzitanisch, englisch erklärt',
  'Wiktionary: Middle Irish, with English definitions':
      'Wiktionary: Mittelirisch, englisch erklärt',
  'Wiktionary: Middle Welsh, with English definitions':
      'Wiktionary: Mittelwalisisch, englisch erklärt',
  'Wiktionary: Classical Nahuatl, with English definitions':
      'Wiktionary: Klassisches Nahuatl, englisch erklärt',
  'The Dictionary of Sir Thomas Elyot': 'Das Wörterbuch des Sir Thomas Elyot',
  '1538 · EEBO-TCP A21313': '1538 · EEBO-TCP A21313',
  'An Elementary Latin Dictionary': 'Lateinisches Elementarwörterbuch',
  'Elementary Lewis 1890 · Perseus TEI': 'Elementary Lewis 1890 · Perseus TEI',
  'Neulateinische Wortliste': 'Neulateinische Wortliste',
  'NLW · LiLa RDF (2024-09-30)': 'NLW · LiLa RDF (30.09.2024)',
  'A Homeric Dictionary': 'Homerisches Wörterbuch',
  '1891 · Perseus/Alpheios TEI': '1891 · Perseus/Alpheios TEI',
  'Greek Lexicon of the Roman and Byzantine Periods':
      'Griechisches Wörterbuch der römischen und byzantinischen Zeit',
  '1887 · Ionian University OCR/TEI, PTA': '1887 · OCR/TEI der Ionischen Universität, PTA',
  'Sedra Syriac Lexicon': 'Syrisches Wörterbuch Sedra',
  'Sedra V · release 5.0 (2026)': 'Sedra V · Ausgabe 5.0 (2026)',
  'Novus Linguae et Eruditionis Romanae Thesaurus (Estienne / Gesner, 1749)':
      'Novus Linguae et Eruditionis Romanae Thesaurus (Estienne / Gesner, 1749)',
  'Leipzig 1749 · CAMENA TEI (CC BY-SA 4.0) · 56,650 entries':
      'Leipzig 1749 · CAMENA TEI (CC BY-SA 4.0) · 56.650 Einträge',
  'Lexicon Latinae Linguae Antibarbarum Quadripartitum (Nolte, 1744)':
      'Lexicon Latinae Linguae Antibarbarum Quadripartitum (Nolte, 1744)',
  'Leipzig & Helmstedt 1744 · CAMENA TEI (CC BY-SA 4.0) · 7,440 entries':
      'Leipzig & Helmstedt 1744 · CAMENA TEI (CC BY-SA 4.0) · 7.440 Einträge',
  'Nomenclator octilinguis (Hadrianus Junius, 1606)':
      'Nomenclator octilinguis (Hadrianus Junius, 1606)',
  'Paris 1606 · CAMENA TEI (CC BY-SA 4.0) · 12,009 entries':
      'Paris 1606 · CAMENA TEI (CC BY-SA 4.0) · 12.009 Einträge',
  'Orthographia Latini Sermonis Vetus et Nova · Vol. 2 (Dausque, 1677)':
      'Orthographia Latini Sermonis Vetus et Nova · Bd. 2 (Dausque, 1677)',
  'Paris 1677 · CAMENA TEI (CC BY-SA 4.0) · 3,500 entries':
      'Paris 1677 · CAMENA TEI (CC BY-SA 4.0) · 3.500 Einträge',
  'Termini, Distinctiones et Divisiones Philosophico-Theologicae (Hackspan, 1664)':
      'Termini, Distinctiones et Divisiones Philosophico-Theologicae (Hackspan, 1664)',
  'Altdorf 1664 · CAMENA TEI (CC BY-SA 4.0) · 744 entries':
      'Altdorf 1664 · CAMENA TEI (CC BY-SA 4.0) · 744 Einträge',
  'Lexicon Iuridicum Iuris Caesarei simul et Canonici · A–T excerpts (Kahl, 1612)':
      'Lexicon Iuridicum Iuris Caesarei simul et Canonici · Auszüge A–T (Kahl, 1612)',
  'Geneva 1612 · CAMENA TEI A–T excerpts (CC BY-SA 4.0) · 25,856 entries':
      'Genf 1612 · CAMENA TEI Auszüge A–T (CC BY-SA 4.0) · 25.856 Einträge',
  'Lexicon Universale · Nomenclator Mixoglottos (Hofmann, 1698)':
      'Lexicon Universale · Nomenclator Mixoglottos (Hofmann, 1698)',
  'Leiden 1698 · Nomenclator index only, CAMENA TEI (CC BY-SA 4.0) · 18,148 entries':
      'Leiden 1698 · nur Nomenclator-Register, CAMENA TEI (CC BY-SA 4.0) · 18.148 Einträge',
  'Glossarium Mediae et Infimae Latinitatis · 1710 partial excerpts (Du Cange / CAMENA)':
      'Glossarium Mediae et Infimae Latinitatis · Teilauszüge 1710 (Du Cange / CAMENA)',
  'Frankfurt 1710 · CAMENA TEI partial excerpts (CC BY-SA 4.0) · 21,416 entries':
      'Frankfurt 1710 · CAMENA TEI Teilauszüge (CC BY-SA 4.0) · 21.416 Einträge',
  'Du Cange Glossarium Mediae et Infimae Latinitatis · 1736–1740 (OCR, needs review)':
      'Du Cange Glossarium Mediae et Infimae Latinitatis · 1736–1740 (OCR, ungeprüft)',
  'Venice 1736–1740 (6 vols., A–Z) · IA PDM 1.0 OCR, 19,429 candidate entries':
      'Venedig 1736–1740 (6 Bde., A–Z) · IA PDM 1.0 OCR, 19.429 Kandidateneinträge',
  'Forcellini Lexicon Totius Latinitatis · De-Vit 1864–1875 (OCR, needs review)':
      'Forcellini Lexicon Totius Latinitatis · De-Vit 1864–1875 (OCR, ungeprüft)',
  'Prato 1864–1875 (5 vols., A–Z) · IA PDM 1.0 OCR, 32,495 candidate entries':
      'Prato 1864–1875 (5 Bde., A–Z) · IA PDM 1.0 OCR, 32.495 Kandidateneinträge',
  'Steingass Persian–English Dictionary · 1892 (romanized OCR, needs review)':
      'Steingass Persisch-Englisches Wörterbuch · 1892 (romanisierte OCR, ungeprüft)',
  'London 1892 · IA CC0 1.0 romanized OCR, 27,217 candidate entries':
      'London 1892 · IA CC0 1.0 romanisierte OCR, 27.217 Kandidateneinträge',
  'Payne Smith Compendious Syriac Dictionary · 1903 (OCR, needs review)':
      'Payne Smith Compendious Syriac Dictionary · 1903 (OCR, ungeprüft)',
  'Oxford 1903 · IA Public Domain OCR, 12,704 candidate entries':
      'Oxford 1903 · IA Public Domain OCR, 12.704 Kandidateneinträge',
  'Epithetorum Opus Absolutissimum (Ravisius Textor / Tixier, 1607)':
      'Epithetorum Opus Absolutissimum (Ravisius Textor / Tixier, 1607)',
  'Douai 1607 · CAMENA TEI (CC BY-SA 4.0) · 3,311 entries':
      'Douai 1607 · CAMENA TEI (CC BY-SA 4.0) · 3.311 Einträge',
  'Aerarium Poeticum · Latin–German Poetic Thesaurus (Weinrich, 1677)':
      'Aerarium Poeticum · Lateinisch-Deutscher Dichterthesaurus (Weinrich, 1677)',
  'Frankfurt 1677 · CAMENA TEI (CC BY-SA 4.0) · 6,769 entries':
      'Frankfurt 1677 · CAMENA TEI (CC BY-SA 4.0) · 6.769 Einträge',
  'Bibliotheca Vetus et Nova · Author Lexicon (König, 1678)':
      'Bibliotheca Vetus et Nova · Autorenlexikon (König, 1678)',
  'Altdorf 1678 · CAMENA TEI (CC BY-SA 4.0) · 21,349 entries':
      'Altdorf 1678 · CAMENA TEI (CC BY-SA 4.0) · 21.349 Einträge',
  'Adagia Optimorum Utriusque Linguae Scriptorum (Erasmus / Manuzio, 1603)':
      'Adagia Optimorum Utriusque Linguae Scriptorum (Erasmus / Manuzio, 1603)',
  'Oberursel 1603 · CAMENA TEI (CC BY-SA 4.0) · 4,503 entries':
      'Oberursel 1603 · CAMENA TEI (CC BY-SA 4.0) · 4.503 Einträge',
  'Smith & Hall English–Latin Dictionary · 1871 (OCR, needs review)':
      'Smith & Hall Englisch-Lateinisches Wörterbuch · 1871 (OCR, ungeprüft)',
  'New York 1871 · IA Public Domain OCR, 9,765 candidate entries':
      'New York 1871 · IA Public Domain OCR, 9.765 Kandidateneinträge',
  'Steingass Student’s Arabic–English Dictionary · 1884 (OCR, needs review)':
      'Steingass Arabisch-Englisches Handwörterbuch · 1884 (OCR, ungeprüft)',
  'London 1884 · IA PDM 1.0 OCR, 20,526 candidate entries':
      'London 1884 · IA PDM 1.0 OCR, 20.526 Kandidateneinträge',
  'Kazimirski Dictionnaire arabe–français · 1860 (2 vols., OCR, needs review)':
      'Kazimirski Dictionnaire arabe–français · 1860 (2 Bde., OCR, ungeprüft)',
  'Paris 1860 (2 vols.) · IA Public Domain OCR, 20,012 candidate entries':
      'Paris 1860 (2 Bde.) · IA Public Domain OCR, 20.012 Kandidateneinträge',
  'Catalogus Auctorum qui Librorum Catalogos scriptis consignarunt (Teissier, 1686)':
      'Catalogus Auctorum qui Librorum Catalogos scriptis consignarunt (Teissier, 1686)',
  'Geneva 1686–1705 · CAMENA TEI (CC BY-SA 4.0) · 5,315 entries':
      'Genf 1686–1705 · CAMENA TEI (CC BY-SA 4.0) · 5.315 Einträge',
  'Bibliotheca Scriptorum Societatis Iesu (Alegambe, 1643)':
      'Bibliotheca Scriptorum Societatis Iesu (Alegambe, 1643)',
  'Antwerp 1643 · CAMENA TEI (CC BY-SA 4.0) · 1,686 entries':
      'Antwerpen 1643 · CAMENA TEI (CC BY-SA 4.0) · 1.686 Einträge',
  'Apophthegmata ex Probatis Graecae Latinaeque Linguae Scriptoribus (Lycosthenes, 1602)':
      'Apophthegmata ex Probatis Graecae Latinaeque Linguae Scriptoribus (Lycosthenes, 1602)',
  'Geneva 1602 · CAMENA TEI (CC BY-SA 4.0) · 668 entries':
      'Genf 1602 · CAMENA TEI (CC BY-SA 4.0) · 668 Einträge',
  'Stirpium Adversaria Nova · Botanical Lexicon (Pena & L’Obel, 1571)':
      'Stirpium Adversaria Nova · Botanisches Lexikon (Pena & L’Obel, 1571)',
  'London 1571 · CAMENA TEI (CC BY-SA 4.0) · 1,248 entries':
      'London 1571 · CAMENA TEI (CC BY-SA 4.0) · 1.248 Einträge',
  'Elogia Virorum Illustrium (Paolo Giovio, 1596)':
      'Elogia Virorum Illustrium (Paolo Giovio, 1596)',
  'Basel 1596 · CAMENA TEI (CC BY-SA 4.0) · 813 entries':
      'Basel 1596 · CAMENA TEI (CC BY-SA 4.0) · 813 Einträge',
  'Parabolae sive Similitudines (Erasmus / Lycosthenes, 1602)':
      'Parabolae sive Similitudines (Erasmus / Lycosthenes, 1602)',
  'Geneva 1602 · CAMENA TEI (CC BY-SA 4.0) · 402 entries':
      'Genf 1602 · CAMENA TEI (CC BY-SA 4.0) · 402 Einträge',
  'Pinacotheca Imaginum Illustrium (Gian Vittorio Rossi, 1645)':
      'Pinacotheca Imaginum Illustrium (Gian Vittorio Rossi, 1645)',
  'Amsterdam 1645 · CAMENA TEI (CC BY-SA 4.0) · 306 entries':
      'Amsterdam 1645 · CAMENA TEI (CC BY-SA 4.0) · 306 Einträge',
  'Naturalis Historiae Opus Novum · Herbal & Naturalia (Lonitzer, 1551)':
      'Naturalis Historiae Opus Novum · Kräuterbuch & Naturalia (Lonitzer, 1551)',
  'Frankfurt 1551 · CAMENA TEI (CC BY-SA 4.0) · 168 entries':
      'Frankfurt 1551 · CAMENA TEI (CC BY-SA 4.0) · 168 Einträge',
  'Imagines Deorum qui ab Antiquis Colebantur (Cartari, 1581)':
      'Imagines Deorum qui ab Antiquis Colebantur (Cartari, 1581)',
  'Lyon 1581 · CAMENA TEI (CC BY-SA 4.0) · 58 entries':
      'Lyon 1581 · CAMENA TEI (CC BY-SA 4.0) · 58 Einträge',
  'Nominum Propriorum Index (Dupuy / de Thou, 1634)':
      'Nominum Propriorum Index (Dupuy / de Thou, 1634)',
  'Geneva 1634 · CAMENA TEI (CC BY-SA 4.0) · 17,886 entries':
      'Genf 1634 · CAMENA TEI (CC BY-SA 4.0) · 17.886 Einträge',
  'Apparatus Eruditionis · Juridica Vocabula (Pexenfelder, 1704)':
      'Apparatus Eruditionis · Juridica Vocabula (Pexenfelder, 1704)',
  'Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0) · 1,118 entries':
      'Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0) · 1.118 Einträge',
  'Apparatus Eruditionis · Index Germanico-Latinus (Pexenfelder, 1704)':
      'Apparatus Eruditionis · Index Germanico-Latinus (Pexenfelder, 1704)',
  'Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0) · 3,686 entries':
      'Sulzbach 1704 · CAMENA TEI (CC BY-SA 4.0) · 3.686 Einträge',
  'Compendium Juris (Wolfgang Adam Lauterbach, c. 1697)':
      'Compendium Juris (Wolfgang Adam Lauterbach, um 1697)',
  'Tübingen & Frankfurt c. 1697 · CAMENA TEI (CC BY-SA 4.0) · 370 entries':
      'Tübingen & Frankfurt um 1697 · CAMENA TEI (CC BY-SA 4.0) · 370 Einträge',
  'Bibliotheca Poetica (Johann Peter Lotichius, 1625–1628)':
      'Bibliotheca Poetica (Johann Peter Lotichius, 1625–1628)',
  'Frankfurt 1625–1628 · CAMENA TEI (CC BY-SA 4.0) · 202 entries':
      'Frankfurt 1625–1628 · CAMENA TEI (CC BY-SA 4.0) · 202 Einträge',
  'Icones Virorum Doctrina Simul et Pietate Illustrium (Théodore de Bèze, 1580)':
      'Icones Virorum Doctrina Simul et Pietate Illustrium (Théodore de Bèze, 1580)',
  'Geneva 1580 · CAMENA TEI (CC BY-SA 4.0) · 130 entries':
      'Genf 1580 · CAMENA TEI (CC BY-SA 4.0) · 130 Einträge',
  'Icones sive Imagines Virorum Literis Illustrium (Nicolaus Reusner, 1719)':
      'Icones sive Imagines Virorum Literis Illustrium (Nicolaus Reusner, 1719)',
  'Frankfurt 1719 · CAMENA TEI (CC BY-SA 4.0) · 90 entries':
      'Frankfurt 1719 · CAMENA TEI (CC BY-SA 4.0) · 90 Einträge',
  'Ramdhun Sen Persian–English Dictionary · 1841 (column OCR, needs review)':
      'Ramdhun Sen Persisch-Englisches Wörterbuch · 1841 (Spalten-OCR, ungeprüft)',
  'Calcutta 1841 · IA PDM 1.0 fas+eng column OCR, 6,886 candidate entries':
      'Kalkutta 1841 · IA PDM 1.0 fas+eng Spalten-OCR, 6.886 Kandidateneinträge',
  'Barb Persisch–Deutsches Glossar · 1886 (column OCR, needs review)':
      'Barb Persisch-Deutsches Glossar · 1886 (Spalten-OCR, ungeprüft)',
  'Vienna 1886 · IA PDM 1.0 deu+frk column OCR, 2,139 candidate entries':
      'Wien 1886 · IA PDM 1.0 deu+frk Spalten-OCR, 2.139 Kandidateneinträge',
  'Wahrmund Deutsch–Neuarabisches Handwörterbuch · 1870 (column OCR, needs review)':
      'Wahrmund Deutsch-Neuarabisches Handwörterbuch · 1870 (Spalten-OCR, ungeprüft)',
  'Giessen 1870 (Vol. II, de→ar) · IA PDM 1.0 frk+deu+ara column OCR, 2,921 candidate entries':
      'Gießen 1870 (Bd. II, de→ar) · IA PDM 1.0 frk+deu+ara Spalten-OCR, 2.921 Kandidateneinträge',
  'Wahrmund Arabic–German Dictionary (OCR, needs review)':
      'Wahrmunds arabisch-deutsches Wörterbuch (OCR, Prüfung nötig)',
  'Giessen 1887 · Internet Archive OCR, 28,412 candidate entries':
      'Gießen 1887 · Internet Archive OCR, 28.412 Kandidateneinträge',

  'Smith & Hall Copious and Critical English–Latin Dictionary (OCR, needs review)':
      'Smith und Hall umfassendes kritisches englisch-lateinisches Wörterbuch (OCR, Prüfung nötig)',
  'New York 1871 · Internet Archive OCR, 11,298 candidate entries':
      'New York 1871 · Internet Archive OCR, 11.298 Kandidateneinträge',

  'Sen Persian–English Dictionary (OCR, needs review)':
      'Sens persisch-englisches Wörterbuch (OCR, Prüfung nötig)',
  'Calcutta 1841 · Internet Archive OCR, 6,581 candidate entries':
      'Kalkutta 1841 · Internet Archive OCR, 6.581 Kandidateneinträge',

  'Forcellini Totius Latinitatis Lexicon (OCR, needs review)':
      'Forcellinis Totius Latinitatis Lexicon (OCR, Prüfung nötig)',
  'London 1828 · Internet Archive OCR, 35,832 candidate entries':
      'London 1828 · Internet Archive OCR, 35.832 Kandidateneinträge',

  'Nomenclator · Greek–Latin Topical Appendix (Junius, 1606)':
      'Nomenclator · Griechisch-lateinischer Themenanhang (Junius, 1606)',
  'Paris 1606 · CAMENA TEI (CC BY-SA 4.0) · 2,297 entries':
      'Paris 1606 · CAMENA TEI (CC BY-SA 4.0) · 2.297 Einträge',
  'Lexicon Iuridicum · Formulae Antiquae & De Verbis Feudalibus (Kahl, 1612)':
      'Lexicon Iuridicum · Formulae Antiquae & De Verbis Feudalibus (Kahl, 1612)',
  'Geneva 1612 · CAMENA TEI (CC BY-SA 4.0) · 459 entries':
      'Genf 1612 · CAMENA TEI (CC BY-SA 4.0) · 459 Einträge',
  'Historia Naturalis · Zoological Encyclopedia (Jonston, 1650–1653)':
      'Historia Naturalis · Zoologische Enzyklopädie (Jonston, 1650–1653)',
  'Frankfurt 1650–1653 · CAMENA TEI (CC BY-SA 4.0) · 746 entries':
      'Frankfurt 1650–1653 · CAMENA TEI (CC BY-SA 4.0) · 746 Einträge',
  'Compendium Privilegiorum et Gratiarum Societatis Iesu (1615)':
      'Compendium Privilegiorum et Gratiarum Societatis Iesu (1615)',
  'Rome 1615 · CAMENA TEI (CC BY-SA 4.0) · 119 entries':
      'Rom 1615 · CAMENA TEI (CC BY-SA 4.0) · 119 Einträge',
  'Anatomia Reformata · Anatomical Reference (Bartholin, 1660)':
      'Anatomia Reformata · Anatomisches Nachschlagewerk (Bartholin, 1660)',
  'The Hague 1660 · CAMENA TEI (CC BY-SA 4.0) · 177 entries':
      'Den Haag 1660 · CAMENA TEI (CC BY-SA 4.0) · 177 Einträge',
  'Apparatus Eruditionis tam Rerum quam Verborum (Pexenfelder, 1670)':
      'Apparatus Eruditionis tam Rerum quam Verborum (Pexenfelder, 1670)',
  'Nuremberg 1670 · CAMENA TEI (CC BY-SA 4.0) · 101 entries':
      'Nürnberg 1670 · CAMENA TEI (CC BY-SA 4.0) · 101 Einträge',
  'Compendium Medicinae Universae (Theodor Zwinger, 1724)':
      'Compendium Medicinae Universae (Theodor Zwinger, 1724)',
  'Basel 1724 · CAMENA TEI (CC BY-SA 4.0) · 98 entries':
      'Basel 1724 · CAMENA TEI (CC BY-SA 4.0) · 98 Einträge',
  'Freytag Lexicon Arabico-Latinum · 1837 (column OCR, needs review)':
      'Freytag Lexicon Arabico-Latinum · 1837 (Spalten-OCR, ungeprüft)',
  'Halle 1837 (ar→la) · IA PDM 1.0 ara+lat column OCR, 7,836 candidate entries':
      'Halle 1837 (ar→la) · IA PDM 1.0 ara+lat Spalten-OCR, 7.836 Kandidateneinträge',
  'Wahrmund Neuarabisch–Deutsches Handwörterbuch · 1887, Part 1: أ–ش (column OCR, needs review)':
      'Wahrmund Neuarabisch-Deutsches Handwörterbuch · 1887, Teil 1: أ–ش (Spalten-OCR, ungeprüft)',
  'Giessen 1887 (Part 1: أ–ش, ar→de) · IA Public Domain ara+frk+deu column OCR, 19,151 candidate entries': 'Gießen 1887 (Teil 1: أ–ش, ar→de) · IA Gemeinfrei ara+frk+deu Spalten-OCR, 19.151 Kandidateneinträge',
  'Zenker Türkisch–Arabisch–Persisches Handwörterbuch · 1866–1876 (column OCR, needs review)':
      'Zenker Türkisch-Arabisch-Persisches Handwörterbuch · 1866–1876 (Spalten-OCR, ungeprüft)',
  'Leipzig 1866–1876 (Vols. I–II, ota/fa/ar→de/fr) · IA PDM 1.0 fas+deu+fra column OCR, 29,563 candidate entries': 'Leipzig 1866–1876 (Bd. I–II, ota/fa/ar→de/fr) · IA PDM 1.0 fas+deu+fra Spalten-OCR, 29.563 Kandidateneinträge',
  'Vullers Lexicon Persico–Latinum · Vol. I (آ–د) & 1867 Supplement (column OCR, needs review)':
      'Vullers Lexicon Persico-Latinum · Bd. I (آ–د) & Supplement 1867 (Spalten-OCR, ungeprüft)',
  'Bonn 1855 & 1867 (Vol. I آ–د + Verborum radices, fa→la) · IA Public Domain fas+lat column OCR, 27,961 candidate entries': 'Bonn 1855 & 1867 (Bd. I آ–د + Verborum radices, fa→la) · IA Gemeinfrei fas+lat Spalten-OCR, 27.961 Kandidateneinträge',
  'Vullers Lexicon Persico–Latinum · Vol. II (ر–ي, 1864, MDZ column OCR, needs review)':
      'Vullers Lexicon Persico-Latinum · Bd. II (ر–ي, 1864, MDZ Spalten-OCR, ungeprüft)',
  'Bonn 1864 (Vol. II ر–ي, 1,566 pp., fa→la) · BSB MDZ NoC-NC 1.0 fas+lat column OCR, 43,310 candidate entries': 'Bonn 1864 (Bd. II ر–ي, 1.566 S., fa→la) · BSB MDZ NoC-NC 1.0 fas+lat Spalten-OCR, 43.310 Kandidateneinträge',
  'Pape Handwörterbuch der griechischen Sprache · 2 vols. Α–Ω (1864, column OCR, needs review)':
      'Pape Handwörterbuch der griechischen Sprache · 2 Bde. Α–Ω (1864, Spalten-OCR, ungeprüft)',
  'Braunschweig 1864 (Vols. I–II Α–Ω, grc→de) · UB Marburg PDM 1.0 grc+frk+deu column OCR, 57,428 candidate entries': 'Braunschweig 1864 (Bd. I–II Α–Ω, grc→de) · UB Marburg PDM 1.0 grc+frk+deu Spalten-OCR, 57.428 Kandidateneinträge',
  'Bretschneider Lexicon Manuale Graeco–Latinum in libros Novi Testamenti · 1840 (column OCR, needs review)': 'Bretschneider Lexicon Manuale Graeco-Latinum in libros Novi Testamenti · 1840 (Spalten-OCR, ungeprüft)',
  'Leipzig 1840 (complete A–Ω, grc→la) · IA Public Domain grc+lat column OCR, 3,364 candidate entries': 'Leipzig 1840 (vollständig A–Ω, grc→la) · IA Gemeinfrei grc+lat Spalten-OCR, 3.364 Kandidateneinträge',
  'Steingass Comprehensive Persian–English Dictionary · 1892 (Persian-script column OCR, needs review)':
      'Steingass Persisch-Englisches Wörterbuch · 1892 (persische Schrift, Spalten-OCR, ungeprüft)',
  'London 1892 (1,556 pp., fa→en) · IA CC0 1.0 fas+eng column OCR, 38,231 candidate entries':
      'London 1892 (1.556 S., fa→en) · IA CC0 1.0 fas+eng Spalten-OCR, 38.231 Kandidateneinträge',
  'Steingass English–Arabic Dictionary · 1882 (column OCR, needs review)':
      'Steingass Englisch-Arabisches Wörterbuch · 1882 (Spalten-OCR, ungeprüft)',
  'London 1882 (484 pp., en→ar) · IA Public Domain eng+ara column OCR, 10,983 candidate entries':
      'London 1882 (484 S., en→ar) · IA Gemeinfrei eng+ara Spalten-OCR, 10.983 Kandidateneinträge',
  'Alexandre Dictionnaire grec–français · 1861 (3-column OCR, needs review)':
      'Alexandre Griechisch-Französisches Wörterbuch · 1861 (3-Spalten-OCR, ungeprüft)',
  'Paris 1861 (11th ed., 1,662 pp., grc→fr) · IA PDM 1.0 grc+fra 3-column OCR, 74,295 candidate entries': 'Paris 1861 (11. Aufl., 1.662 S., grc→fr) · IA PDM 1.0 grc+fra 3-Spalten-OCR, 74.295 Kandidateneinträge',
  'Quicherat & Daveluy Dictionnaire Latin–Français · 1892 (OCR, needs review)':
      'Quicherat & Daveluy Lateinisch-Französisches Wörterbuch · 1892 (OCR, ungeprüft)',
  'Paris 1892 (1,562 pp., la→fr) · IA PDM 1.0 OCR, 39,864 candidate entries':
      'Paris 1892 (1.562 S., la→fr) · IA PDM 1.0 OCR, 39.864 Kandidateneinträge',
};
