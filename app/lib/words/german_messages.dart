/// What the packages say, in German: names of formats and models, messages and
/// remarks. The packages themselves only speak English, for the command line
/// and for other programs. What is missing here stays English.
const germanMessages = {
  // Kinds of aids
  'Dictionaries': 'Wörterbücher',
  'Analysis from another edition': 'Bestimmung aus einer anderen Ausgabe',
  'Word classes, forms and syntax': 'Wortarten, Formen und Syntax',
  'Dictionary forms': 'Grundformen',
  'Persons, places and peoples': 'Personen, Orte und Völker',
  'Points and accents': 'Vokalzeichen und Akzente',
  'Meanings at each place': 'Bedeutungen an jeder Stelle',
  'Vowel signs for Arabic': 'Vokalzeichen für Arabisch',
  'Vowel points for modern Hebrew': 'Vokalpunkte für modernes Hebräisch',
  'Vowel points for the Bible and the Mishnah': 'Vokalpunkte für Bibel und Mischna',
  'Accents and breathings for Ancient Greek': 'Akzente und Spiritus für Altgriechisch',
  'Printed translations': 'Gedruckte Übersetzungen',
  'Machine translation': 'Maschinelle Übersetzung',
  'Search by meaning': 'Suche nach dem Sinn',

  // Formats and licences
  'Word document': 'Word-Dokument',
  'EPUB': 'EPUB',
  'Web page (HTML)': 'Webseite (HTML)',
  'Web page': 'Webseite',
  'Markdown': 'Markdown',
  'Table (CSV, TSV) or JSON lines': 'Tabelle (CSV, TSV) oder JSON Lines',
  'Table (CSV)': 'Tabelle (CSV)',
  'JSON lines': 'JSON Lines',
  'Translation memory (TMX)': 'Übersetzungsspeicher (TMX)',
  'TEI XML, also dictionaries': 'TEI-XML, auch Wörterbücher',
  'TEI XML (dictionaries: TEI Lex-0)': 'TEI-XML (Wörterbücher: TEI Lex-0)',
  'ALTO XML (OCR/HTR)': 'ALTO-XML (OCR/HTR)',
  'PAGE XML (HTR)': 'PAGE-XML (HTR)',
  'Dictionary (StarDict)': 'Wörterbuch (StarDict)',
  'SWORD module': 'SWORD-Modul',
  'TUSTEP': 'TUSTEP',
  'USFM (Bible)': 'USFM (Bibel)',
  'OpenITI mARkdown': 'OpenITI mARkdown',
  'Plain text': 'Einfacher Text',
  'Public Domain': 'gemeinfrei',
  'Unknown': 'unbekannt',

  // Models
  'odyCy, Ancient Greek of all periods': 'odyCy, Altgriechisch aller Zeiten',
  'greCy, most precise for classical prose and poetry; slow':
      'greCy, am genauesten für klassische Prosa und Dichtung; langsam',
  'greCy, most precise for the New Testament and Herodotus; slow':
      'greCy, am genauesten für das Neue Testament und Herodot; langsam',
  'greCy, small, for the New Testament and Herodotus':
      'greCy, klein, für das Neue Testament und Herodot',
  'Names of persons, places and peoples in Ancient Greek; slow':
      'Namen von Personen, Orten und Völkern im Altgriechischen; langsam',
  'LatinCy, Latin of all periods': 'LatinCy, Latein aller Zeiten',
  'spaCy, German': 'spaCy, Deutsch',
  'spaCy, English': 'spaCy, Englisch',
  'spaCy, French': 'spaCy, Französisch',
  'DictaBERT, Modern Hebrew; for older texts only a first guess':
      'DictaBERT, modernes Hebräisch; für ältere Texte nur eine erste Vermutung',
  'Better links between Greek or Latin words and an English or Latin translation':
      'Bessere Verknüpfung griechischer und lateinischer Wörter mit englischer oder lateinischer '
      'Übersetzung',
  'Better links between Greek or Latin words and translations in many languages':
      'Bessere Verknüpfung griechischer und lateinischer Wörter mit Übersetzungen in vielen Sprachen',
  'Search by meaning, more precise but slower': 'Suche nach dem Sinn, genauer, aber langsamer',
  'Search by meaning in about a hundred languages': 'Suche nach dem Sinn in etwa hundert Sprachen',
  'Parallel passages within the Hebrew Bible, by MiqraBERT':
      'Parallelstellen innerhalb der Hebräischen Bibel, mit MiqraBERT',
  'Nearly all languages, best for prose; needs the native library of CrispASR':
      'Fast alle Sprachen, am besten für Prosa; braucht die native Bibliothek von CrispASR',
  'Latin, Hebrew, Persian, Arabic and others to German, English and Dutch':
      'Latein, Hebräisch, Persisch, Arabisch und andere ins Deutsche, Englische und Niederländische',
  'Arabic to German': 'Arabisch – Deutsch',
  'Arabic to English': 'Arabisch – Englisch',
  'English to German': 'Englisch – Deutsch',
  'English to French': 'Englisch – Französisch',
  'English to Spanish': 'Englisch – Spanisch',
  'English to Italian': 'Englisch – Italienisch',
  'German to English': 'Deutsch – Englisch',
  'German to French': 'Deutsch – Französisch',
  'German to Spanish': 'Deutsch – Spanisch',
  'German to Italian': 'Deutsch – Italienisch',
  'French to German': 'Französisch – Deutsch',
  'French to English': 'Französisch – Englisch',
  'Italian to German': 'Italienisch – Deutsch',
  'Italian to English': 'Italienisch – Englisch',
  'Spanish to German': 'Spanisch – Deutsch',
  'Spanish to English': 'Spanisch – Englisch',
  'Modern Hebrew to German': 'Modernes Hebräisch – Deutsch',
  'Modern Hebrew to English': 'Modernes Hebräisch – Englisch',

  // Services of translation
  'With your own key from Anthropic': 'Mit eigenem Schlüssel von Anthropic',
  'With your own key. Few old languages. Web pages cannot reach it, so not in the browser':
      'Mit eigenem Schlüssel. Kaum alte Sprachen. Für Webseiten nicht erreichbar, also nicht im Browser',
  'Modern languages only. libretranslate.com needs a key, your own server does not':
      'Nur moderne Sprachen. libretranslate.com braucht einen Schlüssel, ein eigener Server nicht',
  'Passes texts on to Google Translate, without a key. The address can be any server that runs Lingva, best your own':
      'Reicht Texte an Google Translate weiter, ohne Schlüssel. Die Adresse kann jeder Server sein, auf dem Lingva läuft, am besten ein eigener',
  'Free without a key, a few thousand characters a day. Little known for old texts':
      'Ohne Schlüssel kostenlos, einige Tausend Zeichen am Tag. Für alte Texte kaum erprobt',
  'Name the model to use': 'Nennen Sie das Modell, das verwendet werden soll',
  'The address must begin with https:// or http://':
      'Die Adresse muss mit https:// oder http:// beginnen',
  'A key may only be sent to an address that begins with https://':
      'Ein Schlüssel darf nur an eine Adresse gehen, die mit https:// beginnt',
  'No machine is left': 'Es ist kein Übersetzer mehr übrig',
  '{0}. It asks to wait for {1} minutes': '{0}. Bitte {1} Minuten warten',
  '{0} could not be reached: {1}': '{0} war nicht zu erreichen: {1}',
  '{0} did not answer': '{0} hat nicht geantwortet',
  '{0} does not list its models': '{0} nennt seine Modelle nicht',
  '{0} declined to translate this': '{0} hat die Übersetzung abgelehnt',
  '{0}: the answer is empty': '{0}: die Antwort ist leer',
  '{0}: the answer was cut off': '{0}: die Antwort ist abgeschnitten',
  '{0}: the answer has no translation': '{0}: die Antwort enthält keine Übersetzung',
  '{0}: error {1}': '{0}: Fehler {1}',

  // Why a translation may be wrong
  'words of the original stand in it untranslated': 'Wörter des Originals stehen unübersetzt darin',
  'it repeats itself': 'sie wiederholt sich',
  'it is much longer or shorter than others': 'sie ist viel länger oder kürzer als andere',
  'a number is missing': 'eine Zahl fehlt',
  'it is in the wrong script': 'sie steht in der falschen Schrift',
  'a word of the glossary is missing': 'ein Wort des Glossars fehlt',
  'the original has been changed since': 'das Original wurde seitdem geändert',
  'nothing came back, so this is the original':
      'es kam nichts zurück, daher steht hier das Original',
  'it seems to mean something else': 'sie scheint etwas anderes zu bedeuten',
  'low recognition confidence': 'geringe Erkennungssicherheit',

  // Collections
  'Perseus: Greek': 'Perseus: Griechisch',
  'Greek authors from Homer to late antiquity, many with an English translation':
      'Griechische Autoren von Homer bis zur Spätantike, viele mit englischer Übersetzung',
  'Perseus: Latin': 'Perseus: Latein',
  'Latin authors of the republic and the empire, many with an English translation':
      'Lateinische Autoren der Republik und der Kaiserzeit, viele mit englischer Übersetzung',
  'Greek works to AD 1000 that Perseus does not have: medicine, philosophy, church fathers':
      'Griechische Werke bis 1000 n. Chr., die bei Perseus fehlen: Medizin, Philosophie, Kirchenväter',
  'Greek texts from Homer to late antiquity with lemma, form and syntax of every word':
      'Griechische Texte von Homer bis zur Spätantike mit Grundform, Form und Syntax jedes Wortes',
  'Greek texts from Homer to the fifth century with lemmas and morphology':
      'Griechische Texte von Homer bis ins 5. Jahrhundert mit Grundformen und Morphologie',
  'Patrologia Graeca, analysed': 'Patrologia Graeca, bestimmt',
  'Volumes of Migne that no other corpus has, with lemma and class of every word':
      'Bände von Migne, die kein anderes Korpus hat, mit Grundform und Wortart jedes Wortes',
  'Latin church fathers in the Vienna editions': 'Lateinische Kirchenväter in den Wiener Ausgaben',
  'Patrologia Latina, corrected selections': 'Patrologia Latina, korrigierte Auswahl',
  'Machine-corrected selections from Migne’s Patrologia Latina, 1,278 works':
      'Maschinell korrigierte Auswahl aus Mignes Patrologia Latina, 1.278 Werke',
  'Patrologia Latina (Migne), all volumes': 'Patrologia Latina (Migne), alle Bände',
  'All 221 volumes of J.-P. Migne’s Patrologia Latina (1844–1864), from public-domain scans, one volume at a time':
      'Alle 221 Bände von J.-P. Mignes Patrologia Latina (1844–1864) aus gemeinfreien Scans, Band für Band',
  'Patrologia Graeca (Migne), all volumes': 'Patrologia Graeca (Migne), alle Bände',
  'Patrologia Graeca (Migne), single works': 'Patrologia Graeca (Migne), einzelne Werke',
  'Works of the Greek fathers and of Byzantine authors from 102 volumes and parts, in Greek, cited by the columns of Migne':
      'Werke der griechischen Väter und byzantinischer Autoren aus 102 Bänden und Teilbänden, griechisch, zitiert nach den Spalten von Migne',
  'All 161 volumes of J.-P. Migne’s Patrologia Graeca (1857–1866), from public-domain OCR and clement315’s CC BY 4.0 Greek text':
      'Alle 161 Bände von J.-P. Mignes Patrologia Graeca (1857–1866) aus gemeinfreier OCR und clement315s griechischem Text (CC BY 4.0)',
  'Further editions': 'Weitere Ausgaben',
  'Commentaries on Aristotle, fragments of poets and philosophers, Philo, Libanius, catenae':
      'Kommentare zu Aristoteles, Fragmente von Dichtern und Philosophen, Philon, Libanios, Katenen',
  'Fragments of the Greek historians': 'Fragmente der griechischen Historiker',
  'Karl Müller’s collection of lost historians, with his Latin translation':
      'Karl Müllers Sammlung verlorener Historiker mit seiner lateinischen Übersetzung',
  'Greek and Latin texts from Bill Thayer’s site, corrected with care':
      'Griechische und lateinische Texte von Bill Thayers Website, sorgfältig korrigiert',
  'Latin from the Twelve Tables to the humanists, with much that others do not have':
      'Latein vom Zwölftafelgesetz bis zu den Humanisten, mit vielem, was sonst fehlt',
  'Papyri and ostraca': 'Papyri und Ostraka',
  'The documents and literary papyri of papyri.info, by volume, with place and date':
      'Urkunden und literarische Papyri von papyri.info, nach Bänden, mit Ort und Datum',
  'The inscriptions of ancient Sicily in all languages, by place':
      'Die Inschriften des antiken Sizilien in allen Sprachen, nach Orten',
  'Latin inscriptions': 'Lateinische Inschriften',
  'Half a million inscriptions of the Clauss/Slaby database, by province':
      'Eine halbe Million Inschriften der Datenbank Clauss/Slaby, nach Provinzen',
  'Mishnah and Talmud': 'Mischna und Talmud',
  'The Mishnah and both Talmuds, from Sefaria': 'Die Mischna und beide Talmude, von Sefaria',
  'Syriac works from the Odes of Solomon to the Middle Ages, and the Peshitta gospels':
      'Syrische Werke von den Oden Salomos bis ins Mittelalter und die Evangelien der Peschitta',
  'Sahidic and Bohairic texts with lemma, class and syntax of every word':
      'Sahidische und bohairische Texte mit Grundform, Wortart und Syntax jedes Wortes',
  'Bonaventure in four languages': 'Bonaventura in vier Sprachen',
  'Bonaventure in Latin, French, German and English, from audited public-domain editions':
      'Bonaventura auf Latein, Französisch, Deutsch und Englisch, aus geprüften gemeinfreien Ausgaben',
  'Public-domain theology and classics': 'Gemeinfreie Theologie und Klassiker',
  'Aquinas, Boethius, Bernard of Clairvaux, Thomas à Kempis, Julian of Norwich, Benedict, Jacobus de Voragine and Nicholas of Cusa in audited public-domain editions':
      'Thomas von Aquin, Boethius, Bernhard von Clairvaux, Thomas von Kempen, Julian von Norwich, Benedikt, Jacobus de Voragine und Nikolaus von Kues in geprüften gemeinfreien Ausgaben',
  'Augustine, after Migne': 'Augustinus nach Migne',
  'Works of Augustine in Latin by book, chapter and paragraph: Confessions, City of God, On the Trinity, sermons on the Psalms and on John, letters and about ninety more':
      'Werke Augustins auf Latein nach Buch, Kapitel und Absatz: Bekenntnisse, Gottesstaat, Über die Dreieinigkeit, Predigten zu den Psalmen und zu Johannes, Briefe und rund neunzig weitere',
  'Ambrose, Jerome and Bede, after Migne': 'Ambrosius, Hieronymus und Beda nach Migne',
  'Works of three church fathers in Latin: Ambrose on Luke, the Psalms and the duties of the clergy, Jerome on the prophets, Matthew and in his letters, Bede on the Bible, time and nature':
      'Werke dreier Kirchenväter auf Latein: Ambrosius zu Lukas, den Psalmen und den Pflichten der Geistlichen, Hieronymus zu den Propheten und Matthäus und in seinen Briefen, Beda zu Bibel, Zeit und Natur',
  'Vetera Novis: scholastic texts': 'Vetera Novis: scholastische Texte',
  'Complete works from Vetera Novis (veteranovis.org) with public-domain, CC0 or CC BY 4.0 sources: Cajetan, Salmanticenses, John of St. Thomas, Billuart, Alan of Lille, Aquinas, Bonaventure and more':
      'Vollständige Werke von Vetera Novis (veteranovis.org) mit gemeinfreien, CC0- oder CC-BY-4.0-Quellen: Cajetan, Salmanticenses, Johannes a S. Thoma, Billuart, Alanus ab Insulis, Thomas von Aquin, Bonaventura und weitere',
  'Vetera Novis: share-alike works': 'Vetera Novis: Share-Alike-Werke',
  'CC BY-SA 4.0 works from Vetera Novis, mostly Greek philosophical texts; downloadable only and omitted from store builds':
      'CC-BY-SA-4.0-Werke von Vetera Novis, überwiegend griechische philosophische Texte; nur zum Herunterladen und nicht in Store-Ausgaben',
  'SCTA: scholastic commentaries': 'SCTA: scholastische Kommentare',
  'Latin scholastic commentaries, questions and treatises from the Scholastic Commentaries and Texts Archive (SCTA)':
      'Lateinische scholastische Kommentare, Quästionen und Traktate aus dem Scholastic Commentaries and Texts Archive (SCTA)',

  // New collections (catalog and unvocalized texts)
  'Edition Deutscher Idealismus': 'Edition Deutscher Idealismus',
  'Fichte, Schelling, Hegel, Jacobi, Reinhold, Maimon, Schulze, Herder, Goethe and Schiller in the Edition Deutscher Idealismus: 305 German TEI volumes':
      'Fichte, Schelling, Hegel, Jacobi, Reinhold, Maimon, Schulze, Herder, Goethe und Schiller in der Edition Deutscher Idealismus: 305 deutsche TEI-Bände',
  'Byzantine Greek New Testament (unaccented)':
      'Byzantinisches griechisches Neues Testament (ohne Akzente)',
  'The Robinson–Pierpont Byzantine Textform in unaccented, unaspirated Greek: all 27 books':
      'Der byzantinische Text der Robinson-Pierpont-Ausgabe in unakzentuiertem, unbehauchtem Griechisch: alle 27 Bücher',
  'Project Ben-Yehuda: unpointed Hebrew': 'Projekt Ben-Yehuda: unpunktiertes Hebräisch',
  '715 public-domain Hebrew works from Project Ben-Yehuda, unpointed and without niqqud':
      '715 gemeinfreie hebräische Werke aus dem Projekt Ben-Yehuda, unpunktiert und ohne Niqqud',
  'Unaccented Greek New Testament editions': 'Griechische Neutestament-Ausgaben ohne Akzente',
  'Five public-domain Greek New Testament editions, unaccented: Westcott–Hort, Elzevir, Stephanus, Scrivener and Antoniades (27 books each)':
      'Fünf gemeinfreie Ausgaben des griechischen Neuen Testaments ohne Akzente: Westcott–Hort, Elzevir, Stephanus, Scrivener und Antoniades (je 27 Bücher)',
  'Tosefta (Lieberman Edition)': 'Tosefta (Lieberman-Ausgabe)',
  '33 tractates of the Tosefta in unpointed Hebrew, Lieberman edition, via Sefaria':
      '33 Traktate der Tosefta in unpunktiertem Hebräisch, Lieberman-Ausgabe, über Sefaria',
  'Sefaria: Halakhah and Jewish Thought': 'Sefaria: Halacha und jüdisches Denken',
  'Ten public-domain unpointed Hebrew classics: Shulchan Arukh, Guide for the Perplexed, Eight Chapters, Akeidat Yitzchak, The Wars of the Lord, HaEmunot veHaDeot and Ohr Hashem':
      'Zehn gemeinfreie unpunktierte hebräische Klassiker: Schulchan Aruch, Führer der Unschlüssigen, Acht Kapitel, Akeidat Jitzchak, Die Kriege des Herrn, HaEmunot veHaDeot und Ohr Haschem',
  'Midrash (Sefaria)': 'Midrasch (Sefaria)',
  'Twenty-one unpointed midrashim, from Bereshit Rabbah and Midrash Tanchuma to Pesikta Rabbati, via Sefaria':
      'Einundzwanzig unpunktierte Midraschim, von Bereschit Rabba und Midrasch Tanchuma bis Pesikta Rabbati, über Sefaria',
  'Talmud: Minor Tractates': 'Talmud: Kleine Traktate',
  'Thirteen minor tractates of the Babylonian Talmud in unpointed Hebrew and Aramaic, Vilna 1883 edition, via Sefaria':
      'Dreizehn kleine Traktate des Babylonischen Talmuds in unpunktiertem Hebräisch und Aramäisch, Wilnaer Ausgabe von 1883, über Sefaria',
  'Hadith: the nine books (unvocalized Arabic)':
      'Hadith: die neun Bücher (arabisch ohne Vokalzeichen)',
  'The Six Books plus Muwatta Malik, Musnad Ahmad ibn Hanbal and Sunan al-Darimi in unvocalized Arabic, from Open-Hadith-Data':
      'Die Sechs Bücher sowie Muwatta Malik, Musnad Ahmad ibn Hanbal und Sunan al-Darimi in arabischem Text ohne Vokalzeichen, aus Open-Hadith-Data',
  // Searches
  'Unclosed or misplaced quotation mark in query':
      'Ein Anführungszeichen in der Suche ist nicht geschlossen oder steht falsch',
  'NEAR needs a word on both sides in query':
      'NEAR braucht in der Suche auf beiden Seiten ein Wort',
  'NEAR cannot be followed by an exclusion in query':
      'Auf NEAR darf in der Suche kein Ausschluss folgen',
  'Nothing to look for in query': 'Die Suche enthält nichts zum Suchen',
  'A gap needs a word before it in query': 'Vor einer Lücke muss in der Suche ein Wort stehen',
  'A gap needs a word after it in query': 'Nach einer Lücke muss in der Suche ein Wort stehen',
  'Empty phrase in query': 'Leere Wortfolge in der Suche',
  'Missing value in query': 'In der Suche fehlt ein Wert',
  '~ works for words, lemma: and gloss: in query': '~ geht bei Wörtern, bei lemma: und bei gloss:',
  '~ cannot be used with * or ? in query': '~ geht nicht zusammen mit * oder ?',
  '{0} has no "{1}". It has: {2}': '{0} hat kein „{1}“. Vorhanden: {2}',

  // Files and downloads
  'Download failed: {0}': 'Download gescheitert: {0}',
  '{0} answered {1}': '{0} hat mit {1} geantwortet',
  'Damaged pack {0}': 'Beschädigter Text {0}',
  'Not a CrispFolio pack': 'Das ist kein Text von CrispFolio',
  'Truncated pack': 'Der Text ist unvollständig',
  'No text found in this file': 'In dieser Datei wurde kein Text gefunden',
  '{0} is not UTF-8. Save or export it as UTF-8.':
      '{0} ist nicht UTF-8. Speichern oder exportieren Sie die Datei als UTF-8.',
  '{0} is an archive of a kind we do not know': '{0} ist ein Archiv unbekannter Art',
  '{0} is a PDF, which has no paragraphs. Convert it to Word or text first':
      '{0} ist ein PDF und hat keine Absätze. Wandeln Sie es zuerst in Word oder Text um',
  'Choose all files of {0} together': 'Wählen Sie alle Dateien von {0} zusammen aus',
  'Say which language {0} is in, such as --language=la':
      'Wählen Sie, in welcher Sprache {0} geschrieben ist',
  'The table needs a column "file", and may have {0}':
      'Die Tabelle braucht eine Spalte „file“ und kann haben: {0}',
  'Unknown columns: {0}. There are {1}': 'Unbekannte Spalten: {0}. Es gibt {1}',
  'This file is damaged: it cannot be unpacked':
      'Diese Datei ist beschädigt: sie lässt sich nicht entpacken',
  'This is not a Word document': 'Das ist kein Word-Dokument',
  '"{0}" was not made from this document': '„{0}“ stammt nicht aus diesem Dokument',
  'This is not an EPUB': 'Das ist kein EPUB',
  'Line {0} is not a JSON object': 'Zeile {0} ist kein JSON-Objekt',
  'The first line must name the columns: ref, text, note, or languages such as la and de':
      'Die erste Zeile muss die Spalten nennen: ref, text, note oder Sprachen wie la und de',
  'No <text> element: not a TEI document': 'Kein Element <text>: das ist kein TEI-Dokument',
  'Not a TUSTEP file': 'Das ist keine TUSTEP-Datei',
  'Damaged TUSTEP file: {0}': 'Beschädigte TUSTEP-Datei: {0}',
  'Damaged TUSTEP exchange file': 'Beschädigte TUSTEP-Austauschdatei',
  'Expected code, tab, text': 'Erwartet: Code, Tabulator, Text',
  'A StarDict dictionary needs its files .ifo, .idx and .dict':
      'Ein StarDict-Wörterbuch braucht seine Dateien .ifo, .idx und .dict',
  'The index of this dictionary is damaged': 'Das Verzeichnis dieses Wörterbuchs ist beschädigt',
  'This module is locked by its publisher': 'Dieses Modul ist vom Verlag gesperrt',
  'Modules of the kind "{0}" cannot be read': 'Module der Art „{0}“ lassen sich nicht lesen',
  'The verses are counted in a way we do not know: {0}':
      'Die Verse sind auf unbekannte Weise gezählt: {0}',
  'The letters of this module are coded as SCSU, which we do not read':
      'Die Zeichen dieses Moduls sind als SCSU kodiert; das lesen wir nicht',
  'This module is packed in a way we do not read: {0}':
      'Dieses Modul ist auf eine Weise gepackt, die wir nicht lesen: {0}',
  'A translation memory needs a translation beside the text':
      'Ein Übersetzungsspeicher braucht eine Übersetzung neben dem Text',

  // What an import leaves as it is
  'document that is not well-formed XML left out': 'Dokument ohne wohlgeformtes XML weggelassen',
  'document without legible words': 'Dokument ohne lesbare Wörter',
  'unknown entity {0}': 'unbekannte Entität {0}',
  'unknown TUSTEP code {0}': 'unbekannter TUSTEP-Code {0}',
  'optional hyphen left out': 'möglicher Trennstrich weggelassen',
  'type style #{0} left out': 'Schriftart #{0} weggelassen',
  'superscript set as an ordinary character': 'Hochgestelltes als gewöhnliches Zeichen gesetzt',
  'subscript set as an ordinary character': 'Tiefgestelltes als gewöhnliches Zeichen gesetzt',
  'word divided at the end of a line joined': 'am Zeilenende getrenntes Wort zusammengefügt',
  'comment left out': 'Kommentar weggelassen',
  'tag <{0}> left out': 'Tag <{0}> weggelassen',
  'verse without a number': 'Vers ohne Nummer',
  'verse without text': 'Vers ohne Text',
  'several verses in one': 'mehrere Verse in einem',
  'verse whose text stands with the one before': 'Vers, dessen Text beim vorigen steht',
  'verse printed together with the one before it':
      'Vers, der mit dem vorigen zusammen gedruckt ist',
  'list of parallel passages': 'Liste von Parallelstellen',
  'entry without a word or text left out': 'Eintrag ohne Wort oder Text weggelassen',
  'entry without a text left out': 'Eintrag ohne Text weggelassen',
  'entry outside of the file left out': 'Eintrag außerhalb der Datei weggelassen',
  'article without a headword left out': 'Artikel ohne Stichwort weggelassen',
  'structural tag {0} read as text': 'Gliederungszeichen {0} als Text gelesen',
  'verse position {0}': 'Versstelle {0}',
  'page without a text left out': 'Seite ohne Text weggelassen',
  'empty page left out': 'leere Seite weggelassen',
  'empty text line left out': 'leere Textzeile weggelassen',
  'line without legible tokens': 'Zeile ohne lesbare Wörter',

  // Dictionaries, manuscripts and models
  'Wörterbuchnetz cannot be reached: {0}': 'Das Wörterbuchnetz ist nicht zu erreichen: {0}',
  'Wörterbuchnetz answered {0}': 'Das Wörterbuchnetz hat mit {0} geantwortet',
  'Wörterbuchnetz sent an answer that is not JSON':
      'Das Wörterbuchnetz hat eine Antwort geschickt, die kein JSON ist',
  'Münster cannot be reached: {0}': 'Münster ist nicht zu erreichen: {0}',
  'Münster answered {0}': 'Münster hat mit {0} geantwortet',
  'The answer from Münster cannot be read': 'Die Antwort aus Münster lässt sich nicht lesen',
  'Name a manuscript such as "01", "03" or "P66", and a verse or chapter of the New Testament':
      'Nennen Sie eine Handschrift wie „01“, „03“ oder „P66“ und einen Vers oder ein Kapitel des Neuen Testaments',
  '"{0}" and "{1}" have no passages in common': '„{0}“ und „{1}“ haben keine Stellen gemeinsam',
  'This version of the app cannot offer texts under {0}':
      'Diese Fassung der App darf keine Texte unter {0} anbieten',
  'No folio fits "{0}"': 'Kein Folio passt zu „{0}“',
  '"{0}" and "{1}" have nothing in common': '„{0}“ und „{1}“ haben nichts gemeinsam',
  'The words of "{0}" are not analysed': 'Die Wörter von „{0}“ sind nicht bestimmt',
  'Only {0} of {1} words of "{2}" stand in "{3}"':
      'Nur {0} von {1} Wörtern von „{2}“ stehen in „{3}“',
  '{0} covers no place in {1}': '{0} deckt keine Stelle in {1} ab',
  'This needs the model for the search by meaning':
      'Dafür wird das Modell für die Suche nach dem Sinn gebraucht',
  '"{0}" does not know the language of {1}': '„{0}“ kennt die Sprache von {1} nicht',
  '"{0}" can only look for Hebrew': '„{0}“ kann nur nach Hebräischem suchen',
  'Bad state: The browser refused to store data':
      'Der Browser hat sich geweigert, Daten zu speichern',
  'Bad state: The browser has stopped this work': 'Der Browser hat diese Arbeit abgebrochen',
  'The model is not on this device': 'Das Modell ist nicht auf diesem Gerät',
  'The model file is incomplete': 'Die Datei des Modells ist unvollständig',

  // Files that cannot be read
  'Malformed TEI XML: {0}': 'Das ist kein gültiges TEI-XML: {0}',
  'Malformed {0}: {1}': 'Das ist kein gültiges {0}: {1}',
  'Expected <alto> root, found <{0}>': 'Erwartet wurde <alto>, gefunden wurde <{0}>',
  'No <Page> element in ALTO XML': 'Kein Element <Page> im ALTO-XML',
  'Expected <PcGts> root, found <{0}>': 'Erwartet wurde <PcGts>, gefunden wurde <{0}>',
  'No <Page> element in PAGE XML': 'Kein Element <Page> im PAGE-XML',
  'Both library code and shelfmark are required':
      'Bibliothekssigel und Signatur müssen beide angegeben werden',
  'Malformed IIIF manifest JSON: {0}': 'Das IIIF-Manifest ist kein gültiges JSON: {0}',
  'IIIF manifest root must be a JSON object': 'Das IIIF-Manifest muss ein JSON-Objekt sein',
  'IIIF v2 sequence has no canvases': 'Die IIIF-v2-Sequenz enthält keine Seiten',
  'Not an IIIF Presentation v2 or v3 manifest':
      'Das ist kein IIIF-Presentation-Manifest (v2 oder v3)',
  'Empty table': 'Die Tabelle ist leer',
  'The table has no column "{0}"': 'Die Tabelle hat keine Spalte „{0}“',
  'Not a MACULA table': 'Das ist keine Tabelle von MACULA',
  'More lines than verses': 'Es sind mehr Zeilen als Verse',
  'No OpenITI magic value in the first line':
      'In der ersten Zeile fehlt das Kennzeichen von OpenITI',
  'The file with the footnotes has none: each must start a line with its number, such as %1%2':
      'Die Datei mit den Fußnoten enthält keine: Jede muss eine Zeile mit ihrer Nummer beginnen, '
      'zum Beispiel %1%2',
  'Backup is not valid JSON: {0}': 'Die Sicherung ist kein gültiges JSON: {0}',
  'Backup must be a JSON object': 'Das ist keine Sicherung: Es muss ein JSON-Objekt sein',
  'Unsupported backup version: {0}': 'Diese Version der Sicherung wird nicht unterstützt: {0}',
  'Backup "marks" must be a list': 'Die Sicherung ist beschädigt: „marks“ muss eine Liste sein',
  'Backup "places" must be an object':
      'Die Sicherung ist beschädigt: „places“ muss ein Objekt sein',
  'Each bookmark must be a JSON object':
      'Die Sicherung ist beschädigt: Jedes Lesezeichen muss ein JSON-Objekt sein',
  'Bookmark is missing required text fields':
      'Die Sicherung ist beschädigt: Einem Lesezeichen fehlen Angaben',
  'Each reading place must be a string':
      'Die Sicherung ist beschädigt: Jede Lesestelle muss ein Text sein',

  // Work in the background
  'The browser has stopped this work': 'Der Browser hat diese Arbeit abgebrochen',
  'The browser worker has been closed': 'Der Browser hat diese Arbeit beendet',
  'Stopped': 'Abgebrochen',
  'Unexpected worker message': 'Die Arbeit im Hintergrund hat eine unerwartete Antwort gegeben',
  'Analysis worker exited unexpectedly': 'Die Analyse im Hintergrund ist unerwartet abgebrochen',
  'Background worker exited unexpectedly': 'Die Arbeit im Hintergrund ist unerwartet abgebrochen',
  'The model does not know names': 'Das Modell kennt keine Namen',

  // Plato collection
  'Plato: complete works': 'Platon: Sämtliche Werke',
  'The 36 works of the Thrasyllan Plato in Burnet’s Greek, with English Loeb translations and Jowett’s alternate version for twelve works, cited by Stephanus section':
      'Die 36 Werke des thrasyllischen Platon auf Griechisch bei Burnet, mit englischen Loeb-Übersetzungen und Jowetts Alternativfassung für zwölf Werke, zitiert nach Stephanus-Abschnitten',
  'Plato text is not a list': 'Platon-Text ist keine Liste',
  'Plato row is not an object': 'Platon-Zeile ist kein Objekt',
  'Plato row needs ref and text': 'Platon-Zeile braucht Abschnitt und Text',
  'Philosophy in translation': 'Philosophie in Übersetzung',
  'Public-domain translations of Plato in German by Schleiermacher, and of Aristotle, Epictetus, Marcus Aurelius, Seneca, Lucretius, Descartes, Spinoza, Kant, Hume and Nietzsche':
      'Gemeinfreie Übersetzungen Platons ins Deutsche von Schleiermacher sowie von Aristoteles, Epiktet, Mark Aurel, Seneca, Lukrez, Descartes, Spinoza, Kant, Hume und Nietzsche',
};

/// The terms of grammar that `folio_core` puts together, in German.
const germanGrammar = {
  '1st person': '1. Person',
  '2nd person': '2. Person',
  '3rd person': '3. Person',
  'singular': 'Singular',
  'plural': 'Plural',
  'dual': 'Dual',
  'of one': 'eines Besitzers',
  'of several': 'mehrerer Besitzer',
  'nominative': 'Nominativ',
  'genitive': 'Genitiv',
  'dative': 'Dativ',
  'accusative': 'Akkusativ',
  'vocative': 'Vokativ',
  'ablative': 'Ablativ',
  'locative': 'Lokativ',
  'masculine': 'Maskulinum',
  'feminine': 'Femininum',
  'neuter': 'Neutrum',
  'common': 'genus commune',
  'present': 'Präsens',
  'past': 'Vergangenheit',
  'imperfect': 'Imperfekt',
  'future': 'Futur',
  'future perfect': 'Futur II',
  'aorist': 'Aorist',
  'perfect': 'Perfekt',
  'pluperfect': 'Plusquamperfekt',
  'imperfective': 'imperfektiv',
  'perfective': 'perfektiv',
  'progressive': 'progressiv',
  'active': 'Aktiv',
  'middle': 'Medium',
  'passive': 'Passiv',
  'middle or passive': 'Medium oder Passiv',
  'middle (deponent)': 'Medium (Deponens)',
  'passive (deponent)': 'Passiv (Deponens)',
  'middle or passive (deponent)': 'Medium oder Passiv (Deponens)',
  'indicative': 'Indikativ',
  'subjunctive': 'Konjunktiv',
  'optative': 'Optativ',
  'imperative': 'Imperativ',
  'conditional': 'Konditional',
  'infinitive': 'Infinitiv',
  'participle': 'Partizip',
  'finite': 'finit',
  'gerund': 'Gerundium',
  'gerundive': 'Gerundivum',
  'supine': 'Supinum',
  'converb': 'Konverb',
  'verb': 'Verb',
  'adverb': 'Adverb',
  'conjunction': 'Konjunktion',
  'conditional particle': 'Konditionalpartikel',
  'particle': 'Partikel',
  'preposition': 'Präposition',
  'interjection': 'Interjektion',
  'Hebrew word': 'hebräisches Wort',
  'Aramaic word': 'aramäisches Wort',
  'proper noun, indeclinable': 'Eigenname, undeklinierbar',
  'letter, indeclinable': 'Buchstabe, undeklinierbar',
  'noun, indeclinable': 'Substantiv, undeklinierbar',
  'numeral, indeclinable': 'Zahlwort, undeklinierbar',
  'noun': 'Substantiv',
  'proper noun': 'Eigenname',
  'proper name': 'Eigenname',
  'adjective': 'Adjektiv',
  'article': 'Artikel',
  'article or determiner': 'Artikel oder Determinativ',
  'numeral': 'Zahlwort',
  'auxiliary verb': 'Hilfsverb',
  'pronoun': 'Pronomen',
  'personal pronoun': 'Personalpronomen',
  'relative pronoun': 'Relativpronomen',
  'reciprocal pronoun': 'Reziprokpronomen',
  'demonstrative pronoun': 'Demonstrativpronomen',
  'correlative pronoun': 'Korrelativpronomen',
  'interrogative pronoun': 'Interrogativpronomen',
  'indefinite pronoun': 'Indefinitpronomen',
  'correlative or interrogative pronoun': 'Korrelativ- oder Interrogativpronomen',
  'reflexive pronoun': 'Reflexivpronomen',
  'possessive pronoun': 'Possessivpronomen',
  'personal': 'personal',
  'demonstrative': 'demonstrativ',
  'relative': 'relativ',
  'interrogative': 'interrogativ',
  'indefinite': 'indefinit',
  'definite': 'definit',
  'reciprocal': 'reziprok',
  'total': 'total',
  'possessive': 'possessiv',
  'reflexive': 'reflexiv',
  'negative': 'negativ',
  'negation': 'Negation',
  'cardinal': 'Kardinalzahl',
  'ordinal': 'Ordinalzahl',
  'cardinal number': 'Kardinalzahl',
  'ordinal number': 'Ordinalzahl',
  'foreign word': 'Fremdwort',
  'positive': 'Positiv',
  'comparative': 'Komparativ',
  'superlative': 'Superlativ',
  'absolute superlative': 'Elativ',
  'contracted with καί': 'mit καί verschmolzen',
  'Attic form': 'attische Form',
  'with particle': 'mit Partikel',
  'with suffix': 'mit Suffix',
  'or': 'oder',
  // Hebrew and Aramaic
  'absolute': 'absolutus',
  'construct': 'constructus',
  'determined': 'determiniert',
  'gentilic': 'Gentilizium',
  'with article': 'mit Artikel',
  'suffix': 'Suffix',
  'directional he': 'He locale',
  'paragogic he': 'He paragogicum',
  'paragogic nun': 'Nun paragogicum',
  'pronominal': 'pronominal',
  'affirmation': 'Bekräftigung',
  'definite article': 'bestimmter Artikel',
  'exhortation': 'Aufforderung',
  'direct object marker': 'nota accusativi',
  'sequential perfect': 'Perfectum consecutivum',
  'sequential imperfect': 'Imperfectum consecutivum',
  'cohortative': 'Kohortativ',
  'jussive': 'Jussiv',
  'active participle': 'Partizip Aktiv',
  'passive participle': 'Partizip Passiv',
  'infinitive absolute': 'Infinitivus absolutus',
  'infinitive construct': 'Infinitivus constructus',
  'Qal passive': 'Qal Passiv',
  // Relations in a sentence
  'subject': 'Subjekt',
  'subject of the passive': 'Subjekt des Passivs',
  'clause as subject': 'Subjektsatz',
  'object': 'Objekt',
  'indirect object': 'indirektes Objekt',
  'adverbial noun': 'adverbiales Nomen',
  'agent': 'Agens',
  'complement': 'Ergänzung',
  'adverbial clause': 'Adverbialsatz',
  'ablative or genitive absolute': 'Ablativus oder Genitivus absolutus',
  'attribute': 'Attribut',
  'noun complement': 'nominales Attribut',
  'apposition': 'Apposition',
  'clause about the noun': 'Attributsatz',
  'relative clause': 'Relativsatz',
  'determiner': 'Determinativ',
  'object of the preposition': 'Objekt der Präposition',
  'word that opens the clause': 'Einleitung des Nebensatzes',
  'joined to it': 'damit verbunden',
  'copula': 'Kopula',
  'auxiliary': 'Hilfsverb',
  'auxiliary of the passive': 'Hilfsverb des Passivs',
  'predicate or infinitive complement': 'Prädikativ oder Infinitivergänzung',
  'clause as object': 'Objektsatz',
  'address': 'Anrede',
  'inserted clause': 'eingeschobener Satz',
  'left without its verb': 'ohne sein Verb übrig',
  'part of an expression': 'Teil einer Wendung',
  'part of a name': 'Teil eines Namens',
  'part of a compound': 'Teil einer Zusammensetzung',
  'put in front': 'vorangestellt',
  'expletive or reflexive': 'expletiv oder reflexiv',
  'predicate of the sentence': 'Prädikat des Satzes',
  'adverbial': 'Adverbiale',
  'predicative complement': 'prädikative Ergänzung',
  'predicate noun': 'Prädikatsnomen',
  'complement of the object': 'Ergänzung des Objekts',
  'joins words or clauses': 'verbindet Wörter oder Sätze',
  'its head is left out': 'das Bezugswort fehlt',
  'particle of the sentence': 'Satzpartikel',
  'emphasising particle': 'betonende Partikel',
  'sign': 'Zeichen',
  'agent of the passive': 'Agens des Passivs',
  'accusative object': 'Akkusativobjekt',
  'genitive object': 'Genitivobjekt',
  'prepositional object': 'Präpositionalobjekt',
  'clause or infinitive as object': 'Satz oder Infinitiv als Objekt',
  'predicate': 'Prädikat',
  'modifier': 'Modifikator',
  'modifier of the noun': 'Modifikator des Substantivs',
  'part of the noun phrase': 'Teil der Nominalgruppe',
  'genitive attribute': 'Genitivattribut',
  'separated prefix': 'abgetrennte Vorsilbe',
};
