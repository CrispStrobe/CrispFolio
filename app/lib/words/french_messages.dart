/// What the packages say, in French: names of formats and models, messages and
/// remarks. The packages themselves only speak English, for the command line
/// and for other programs. What is missing here stays English.
const frenchMessages = {
  'Medieval historical prints': 'Imprimés historiques de textes médiévaux',
  'OCR of early editions, sermons and Sentences commentaries':
      'OCR d’éditions anciennes, de sermons et de commentaires des Sentences',
  // Languages of texts that the app does not speak itself
  'Greek': 'Grec',
  'Hebrew': 'Hébreu',
  'Aramaic': 'Araméen',
  'Classical Syriac': 'Syriaque classique',
  'Syriac': 'Syriaque',
  'Coptic': 'Copte',
  'Ottoman Turkish': 'Turc ottoman',
  'Urdu': 'Ourdou',
  'Middle High German': 'Moyen haut allemand',
  'Old High German': 'Vieux haut allemand',
  'Sicel': 'Sicule',
  'Punic': 'Punique',
  'Elymian': 'Élyme',
  'Middle English': 'Moyen anglais',
  'Old English': 'Vieil anglais',
  'Gothic': 'Gotique',
  'Old Church Slavonic': 'Vieux-slave',
  'Sanskrit': 'Sanskrit',

  // What stands below the words of an original
  'Grammar': 'Grammaire',
  'Strong’s number': 'Numéro Strong',

  // What the check of a text finds
  'medieval abbreviation glyph': 'signe d’abréviation médiéval',
  'enclitic q; abbreviation': 'q; pour l’enclitique -que',
  'combining nasal/abbreviation bar': 'tilde de nasale ou d’abréviation',
  'nasal/macron abbreviation vowel': 'voyelle à tilde de nasale ou d’abréviation',
  'medieval Latin abbreviation glyph': 'signe d’abréviation latin médiéval',
  'long s (ſ)': 's long (ſ)',
  'typographic ligature': 'ligature typographique',
  'mixed scripts ({0})': 'écritures mêlées ({0})',
  'unjoined line/page-break hyphen': 'trait de coupure de ligne ou de page non résolu',
  'vocalic V in capitals (→ {0})': 'V vocalique en capitales (→ {0})',
  'Failed to download font ({0}): HTTP {1}': 'Impossible de télécharger la police ({0}) : HTTP {1}',

  // Kinds of aids
  'Dictionaries': 'Dictionnaires',
  'Analysis from another edition': 'Analyse d’une autre édition',
  'Word classes, forms and syntax': 'Catégories, formes et syntaxe',
  'Dictionary forms': 'Formes de base',
  'Persons, places and peoples': 'Personnes, lieux et peuples',
  'Points and accents': 'Voyelles et accents',
  'Meanings at each place': 'Sens en contexte',
  'Ichkil 0.3.0 (Arabic diacritization, Q8_0)': 'Ichkil 0.3.0 (voyelles arabes, Q8_0)',
  'Nakdimon 2.0.0 (Modern Hebrew niqqud, F16)': 'Nakdimon 2.0.0 (niqqud hébreu moderne, F16)',
  'Crisp Diacritics (rules for older Hebrew)': 'Crisp Diacritics (règles pour l’hébreu ancien)',
  'older-hebrew-points (Biblical/Mishnaic niqqud, Q8_0)':
      'older-hebrew-points (niqqud biblique/mishnaïque, Q8_0)',
  'ancient-greek-accents (polytonic diacritics, Q8_0)':
      'ancient-greek-accents (diacritiques polytoniques, Q8_0)',
  'Cross-references': 'Références croisées',
  'Printed translations': 'Traductions imprimées',
  'Machine translation': 'Traduction automatique',
  'Search by meaning': 'Recherche par le sens',

  // Formats and licences
  'Word document': 'Document Word',
  'EPUB': 'EPUB',
  'Web page (HTML)': 'Page web (HTML)',
  'Web page': 'Page web',
  'Markdown': 'Markdown',
  'Table (CSV, TSV) or JSON lines': 'Table (CSV, TSV) ou JSON Lines',
  'Table (CSV)': 'Table (CSV)',
  'JSON lines': 'JSON Lines',
  'Translation memory (TMX)': 'Mémoire de traduction (TMX)',
  'TEI XML, also dictionaries': 'TEI XML, y compris dictionnaires',
  'TEI XML (dictionaries: TEI Lex-0)': 'TEI XML (dictionnaires : TEI Lex-0)',
  'TEI XML (diplomatic manuscript)': 'TEI XML (manuscrit diplomatique)',
  'ALTO XML (OCR/HTR)': 'ALTO XML (OCR/HTR)',
  'PAGE XML (HTR)': 'PAGE XML (HTR)',
  'Lector Markdown (OCR/HTR)': 'Markdown Lector (OCR/HTR)',
  'Dictionary (StarDict)': 'Dictionnaire (StarDict)',
  'SWORD module': 'Module SWORD',
  'TUSTEP': 'TUSTEP',
  'USFM (Bible)': 'USFM (Bible)',
  'OpenITI mARkdown': 'OpenITI mARkdown',
  'Plain text': 'Texte brut',
  'Public Domain': 'domaine public',
  'Unknown': 'inconnu',

  // Models
  'odyCy grc_odycy_joint_sm (Ancient Greek)': 'odyCy grc_odycy_joint_sm (grec ancien)',
  'greCy grc_perseus_trf (Perseus + LOGION, Classical Greek)':
      'greCy grc_perseus_trf (Perseus + LOGION, grec classique)',
  'greCy grc_proiel_trf (PROIEL + LOGION, NT/Herodotus)':
      'greCy grc_proiel_trf (PROIEL + LOGION, NT/Hérodote)',
  'greCy grc_proiel_sm (PROIEL, NT/Herodotus)': 'greCy grc_proiel_sm (PROIEL, NT/Hérodote)',
  'UGARIT grc-ner-xlmr (Ancient Greek NER)': 'UGARIT grc-ner-xlmr (NER grec ancien)',
  'LatinCy la_core_web_sm (Latin)': 'LatinCy la_core_web_sm (latin)',
  'LatinCy la_core_web_md (Latin, vectors)': 'LatinCy la_core_web_md (latin, vecteurs)',
  'LatinCy la_core_web_lg (Latin, large vectors)':
      'LatinCy la_core_web_lg (latin, grands vecteurs)',
  'spaCy de_core_news_sm (German)': 'spaCy de_core_news_sm (allemand)',
  'spaCy en_core_web_sm (English)': 'spaCy en_core_web_sm (anglais)',
  'spaCy fr_core_news_sm (French)': 'spaCy fr_core_news_sm (français)',
  'DictaBERT-tiny-joint (Modern Hebrew)': 'DictaBERT-tiny-joint (hébreu moderne)',
  'DictaBERT-joint (Modern Hebrew, 12-layer BERT)':
      'DictaBERT-joint (hébreu moderne, BERT 12 couches)',
  'PhilBerta-WordAlignment (grc/la ↔ en/la)': 'PhilBerta-WordAlignment (grc/la ↔ en/la)',
  'UGARIT grc-alignment (XLM-R multilingual)': 'UGARIT grc-alignment (XLM-R multilingue)',
  'multilingual-e5-base (Q8_0, 768-d, ~100 languages)':
      'multilingual-e5-base (Q8_0, 768-d, ~100 langues)',
  'multilingual-e5-small (Q8_0, 384-d, ~100 languages)':
      'multilingual-e5-small (Q8_0, 384-d, ~100 langues)',
  'MiqraBERT (AlephBERT Hebrew Bible embeddings)':
      'MiqraBERT (plongements AlephBERT, Bible hébraïque)',
  'WMT21 dense-24-wide en→x (Q4_K, 7 languages, native)':
      'WMT21 dense-24-wide en→x (Q4_K, 7 langues, natif)',
  'WMT21 dense-24-wide x→en (Q4_K, 7 languages, native)':
      'WMT21 dense-24-wide x→en (Q4_K, 7 langues, natif)',
  'MADLAD-400-3B-MT (Q4_K, ~400 languages, native)': 'MADLAD-400-3B-MT (Q4_K, ~400 langues, natif)',
  'M2M-100 418M (Q8_0, 100 languages, native)': 'M2M-100 418M (Q8_0, 100 langues, natif)',
  'OPUS-MT tc-bible-big (mul → de/en/nl)': 'OPUS-MT tc-bible-big (mul → de/en/nl)',
  'OPUS-MT ar→de (Q8_0)': 'OPUS-MT ar→de (Q8_0)',
  'OPUS-MT ar→en (Q8_0)': 'OPUS-MT ar→en (Q8_0)',
  'English to German': 'Anglais – allemand',
  'English to French': 'Anglais – français',
  'English to Spanish': 'Anglais – espagnol',
  'English to Italian': 'Anglais – italien',
  'German to English': 'Allemand – anglais',
  'German to French': 'Allemand – français',
  'German to Spanish': 'Allemand – espagnol',
  'German to Italian': 'Allemand – italien',
  'French to German': 'Français – allemand',
  'French to English': 'Français – anglais',
  'Italian to German': 'Italien – allemand',
  'Italian to English': 'Italien – anglais',
  'Spanish to German': 'Espagnol – allemand',
  'Spanish to English': 'Espagnol – anglais',
  'Modern Hebrew to German': 'Hébreu moderne – allemand',
  'Modern Hebrew to English': 'Hébreu moderne – anglais',

  // Services of translation
  'With your own key from Anthropic': 'Avec votre propre clé Anthropic',
  'With your own key. Few old languages. Web pages cannot reach it, so not in the browser':
      'Avec votre propre clé. Peu de langues anciennes. Inaccessible depuis une page web, donc indisponible dans le navigateur',
  'Modern languages only. libretranslate.com needs a key, your own server does not':
      'Langues modernes uniquement. libretranslate.com exige une clé, contrairement à votre propre serveur',
  'Passes texts on to Google Translate, without a key. The address can be any server that runs Lingva, best your own':
      'Transmet les textes à Google Traduction, sans clé. L’adresse peut être tout serveur exécutant Lingva, de préférence le vôtre',
  'Free without a key, a few thousand characters a day. Little known for old texts':
      'Gratuit sans clé, quelques milliers de caractères par jour. Peu éprouvé pour les textes anciens',
  'Name the model to use': 'Indiquez le modèle à utiliser',
  'The address must begin with https:// or http://':
      'L’adresse doit commencer par https:// ou http://',
  'A key may only be sent to an address that begins with https://':
      'Une clé ne peut être envoyée qu’à une adresse commençant par https://',
  'No machine is left': 'Aucun traducteur n’est disponible',
  '{0}. It asks to wait for {1} minutes': '{0}. Veuillez patienter {1} minutes',
  '{0} could not be reached: {1}': 'Impossible de joindre {0} : {1}',
  '{0} did not answer': '{0} n’a pas répondu',
  '{0} does not list its models': '{0} ne fournit pas la liste de ses modèles',
  '{0} declined to translate this': '{0} a refusé de traduire ce passage',
  '{0}: the answer is empty': '{0} : la réponse est vide',
  '{0}: the answer was cut off': '{0} : la réponse a été interrompue',
  '{0}: the answer has no translation': '{0} : la réponse ne contient aucune traduction',
  '{0}: error {1}': '{0} : erreur {1}',

  // Why a translation may be wrong
  'words of the original stand in it untranslated':
      'des mots de l’original y figurent sans traduction',
  'it repeats itself': 'elle se répète',
  'it is much longer or shorter than others':
      'elle est beaucoup plus longue ou plus courte que d’autres',
  'a number is missing': 'un nombre manque',
  'it is in the wrong script': 'elle n’est pas dans la bonne écriture',
  'a word of the glossary is missing': 'un mot du glossaire manque',
  'the original has been changed since': 'l’original a été modifié depuis',
  'nothing came back, so this is the original': 'rien n’a été renvoyé, voici donc l’original',
  'it seems to mean something else': 'elle semble signifier autre chose',
  'low recognition confidence': 'faible confiance de reconnaissance',

  // Collections
  'Perseus: Greek': 'Perseus : grec',
  'Greek authors from Homer to late antiquity, many with an English translation':
      'Auteurs grecs d’Homère à l’Antiquité tardive, souvent avec traduction anglaise',
  'Perseus: Latin': 'Perseus : latin',
  'Latin authors of the republic and the empire, many with an English translation':
      'Auteurs latins de la République et de l’Empire, souvent avec traduction anglaise',
  'Greek works to AD 1000 that Perseus does not have: medicine, philosophy, church fathers':
      'Œuvres grecques jusqu’à l’an 1000 absentes de Perseus : médecine, philosophie, Pères de l’Église',
  'Greek texts from Homer to late antiquity with lemma, form and syntax of every word':
      'Textes grecs d’Homère à l’Antiquité tardive avec lemme, forme et syntaxe de chaque mot',
  'Greek texts from Homer to the fifth century with lemmas and morphology':
      'Textes grecs d’Homère au Ve siècle avec lemmes et morphologie',
  'Patrologia Graeca, analysed': 'Patrologia Graeca, analysée',
  'Volumes of Migne that no other corpus has, with lemma and class of every word':
      'Volumes de Migne absents des autres corpus, avec lemme et catégorie de chaque mot',
  'Latin church fathers in the Vienna editions':
      'Pères de l’Église latins dans les éditions de Vienne',
  'Patrologia Latina, corrected selections': 'Patrologia Latina, choix corrigé',
  'Machine-corrected selections from Migne’s Patrologia Latina':
      'Sélection corrigée automatiquement de la Patrologia Latina de Migne',
  'Patrologia Latina (Migne), all volumes': 'Patrologia Latina (Migne), tous les volumes',
  'All 221 volumes of J.-P. Migne’s Patrologia Latina (1844–1864), from public-domain scans, one volume at a time':
      'Les 221 volumes de la Patrologia Latina de J.-P. Migne (1844–1864), numérisations du domaine public, volume par volume',
  'Patrologia Graeca (Migne), all volumes': 'Patrologia Graeca (Migne), tous les volumes',
  'Patrologia Graeca (Migne), single works': 'Patrologia Graeca (Migne), œuvre par œuvre',
  'Works of the Greek fathers and of Byzantine authors from 102 volumes and parts, in Greek, cited by the columns of Migne':
      'Œuvres des Pères grecs et d’auteurs byzantins tirées de 102 volumes et parties, en grec, citées par les colonnes de Migne',
  'All 161 volumes of J.-P. Migne’s Patrologia Graeca (1857–1866), from public-domain OCR and clement315’s CC BY 4.0 Greek text':
      'Les 161 volumes de la Patrologia Graeca de J.-P. Migne (1857–1866), OCR du domaine public et texte grec CC BY 4.0 de clement315',
  'Further editions': 'Autres éditions',
  'Commentaries on Aristotle, fragments of poets and philosophers, Philo, Libanius, catenae':
      'Commentaires sur Aristote, fragments de poètes et de philosophes, Philon, Libanios, chaînes exégétiques',
  'Fragments of the Greek historians': 'Fragments des historiens grecs',
  'Karl Müller’s collection of lost historians, with his Latin translation':
      'Recueil d’historiens perdus par Karl Müller, avec sa traduction latine',
  'Greek and Latin texts from Bill Thayer’s site, corrected with care':
      'Textes grecs et latins du site de Bill Thayer, corrigés avec soin',
  'Latin from the Twelve Tables to the humanists, with much that others do not have':
      'Latin de la loi des Douze Tables aux humanistes, avec de nombreux textes rares',
  'Papyri and ostraca': 'Papyrus et ostraca',
  'The documents and literary papyri of papyri.info, by volume, with place and date':
      'Papyrus documentaires et littéraires de papyri.info, par volume, avec lieu et date',
  'The inscriptions of ancient Sicily in all languages, by place':
      'Inscriptions de la Sicile antique dans toutes les langues, par lieu',
  'Latin inscriptions': 'Inscriptions latines',
  'Half a million inscriptions of the Clauss/Slaby database, by province':
      'Un demi-million d’inscriptions de la base Clauss/Slaby, par province',
  'Mishnah and Talmud': 'Mishna et Talmud',
  'The Mishnah and both Talmuds, from Sefaria': 'La Mishna et les deux Talmuds, depuis Sefaria',
  'Syriac works from the Odes of Solomon to the Middle Ages, and the Peshitta gospels':
      'Œuvres syriaques des Odes de Salomon au Moyen Âge, et les Évangiles de la Peshitta',
  'Sahidic and Bohairic texts with lemma, class and syntax of every word':
      'Textes sahidiques et bohaïriques avec lemme, catégorie et syntaxe de chaque mot',
  'Bonaventure in four languages': 'Bonaventure en quatre langues',
  'Bonaventure in Latin, French, German and English, from audited public-domain editions':
      'Bonaventure en latin, français, allemand et anglais, d’éditions vérifiées du domaine public',
  'Public-domain theology and classics': 'Théologie et classiques du domaine public',
  'Aquinas, Boethius, Bernard of Clairvaux, Thomas à Kempis, Julian of Norwich, Benedict, Jacobus de Voragine and Nicholas of Cusa in audited public-domain editions':
      'Thomas d’Aquin, Boèce, Bernard de Clairvaux, Thomas a Kempis, Julienne de Norwich, Benoît, Jacques de Voragine et Nicolas de Cues dans des éditions vérifiées du domaine public',
  'Augustine, after Migne': 'Augustin, d’après Migne',
  'Works of Augustine in Latin by book, chapter and paragraph: Confessions, City of God, On the Trinity, sermons on the Psalms and on John, letters and about ninety more':
      'Œuvres d’Augustin en latin par livre, chapitre et paragraphe : Confessions, La Cité de Dieu, La Trinité, sermons sur les Psaumes et sur Jean, lettres et environ quatre-vingt-dix autres',
  'Latin church fathers, after Migne': 'Pères de l’Église latins, d’après Migne',
  'Works of ten writers in Latin: Ambrose, Jerome, Hilary, Marius Victorinus, Fulgentius, Leo, Gregory the Great and Bede on the Bible, on doctrine and in sermons and letters, Boethius on logic, music and arithmetic with his translations of Aristotle, Isidore of Seville with his Etymologies':
      'Œuvres de dix auteurs en latin : Ambroise, Jérôme, Hilaire, Marius Victorinus, Fulgence, Léon, Grégoire le Grand et Bède sur la Bible, sur la doctrine et dans leurs sermons et lettres, Boèce sur la logique, la musique et l’arithmétique avec ses traductions d’Aristote, Isidore de Séville avec ses Étymologies',
  'Carolingian writers, after Migne': 'Auteurs carolingiens, d’après Migne',
  'Works of eleven scholars of the 9th and 10th centuries in Latin: John Scotus Eriugena with his Periphyseon and his translation of Dionysius the Areopagite, his opponents Prudentius, Florus and Hincmar, Alcuin, Rabanus Maurus, Paschasius Radbertus, Ratramnus, Agobard, Lupus of Ferrières, Gerbert':
      'Œuvres de onze savants des IXe et Xe siècles en latin : Jean Scot Érigène avec son Periphyseon et sa traduction de Denys l’Aréopagite, ses adversaires Prudence, Florus et Hincmar, Alcuin, Raban Maur, Paschase Radbert, Ratramne, Agobard, Loup de Ferrières, Gerbert',
  'Vetera Novis: scholastic texts': 'Vetera Novis : textes scolastiques',
  'Complete works from Vetera Novis (veteranovis.org) with public-domain, CC0 or CC BY 4.0 sources: Cajetan, Salmanticenses, John of St. Thomas, Billuart, Alan of Lille, Aquinas, Bonaventure and more':
      'Œuvres complètes de Vetera Novis (veteranovis.org) issues de sources du domaine public, CC0 ou CC BY 4.0 : Cajétan, Salmanticenses, Jean de Saint-Thomas, Billuart, Alain de Lille, Thomas d’Aquin, Bonaventure et autres',
  'Vetera Novis: share-alike works': 'Vetera Novis : œuvres sous partage à l’identique',
  'CC BY-SA 4.0 works from Vetera Novis, mostly Greek philosophical texts; downloadable only and omitted from store builds':
      'Œuvres CC BY-SA 4.0 de Vetera Novis, surtout des textes philosophiques grecs ; téléchargement uniquement, absentes des versions de boutique',
  'SCTA: scholastic commentaries': 'SCTA : commentaires scolastiques',
  'Latin scholastic commentaries, questions and treatises from the Scholastic Commentaries and Texts Archive (SCTA)':
      'Commentaires, questions et traités scolastiques latins du Scholastic Commentaries and Texts Archive (SCTA)',

  // New collections (catalog and unvocalized texts)
  'Edition Deutscher Idealismus': 'Édition de l’Idéalisme allemand',
  'Fichte, Schelling, Hegel, Jacobi, Reinhold, Maimon, Schulze, Herder, Goethe and Schiller in the Edition Deutscher Idealismus: 305 German TEI volumes':
      'Fichte, Schelling, Hegel, Jacobi, Reinhold, Maimon, Schulze, Herder, Goethe et Schiller dans l’Edition Deutscher Idealismus : 305 volumes TEI allemands',
  'Byzantine Greek New Testament (unaccented)': 'Nouveau Testament grec byzantin (sans accents)',
  'The Robinson–Pierpont Byzantine Textform in unaccented, unaspirated Greek: all 27 books':
      'Le texte byzantin de Robinson–Pierpont en grec sans accents ni esprits : les 27 livres',
  'Project Ben-Yehuda: unpointed Hebrew': 'Projet Ben-Yehuda : hébreu non ponctué',
  'Public-domain Hebrew works from Project Ben-Yehuda, unpointed and without niqqud':
      'Œuvres hébraïques du domaine public du projet Ben-Yehuda, sans points ni niqqud',
  'Unaccented Greek New Testament editions': 'Éditions du Nouveau Testament grec sans accents',
  'Five public-domain Greek New Testament editions, unaccented: Westcott–Hort, Elzevir, Stephanus, Scrivener and Antoniades (27 books each)':
      'Cinq éditions du Nouveau Testament grec du domaine public, sans accents : Westcott–Hort, Elzevir, Stephanus, Scrivener et Antoniades (27 livres chacune)',
  'Tosefta (Lieberman Edition)': 'Tosefta (édition Lieberman)',
  '33 tractates of the Tosefta in unpointed Hebrew, Lieberman edition, via Sefaria':
      '33 traités de la Tosefta en hébreu non ponctué, édition Lieberman, via Sefaria',
  'Sefaria: Halakhah and Jewish Thought': 'Sefaria : Halakha et pensée juive',
  'Ten public-domain unpointed Hebrew classics: Shulchan Arukh, Guide for the Perplexed, Eight Chapters, Akeidat Yitzchak, The Wars of the Lord, HaEmunot veHaDeot and Ohr Hashem':
      'Dix classiques hébraïques non ponctués du domaine public : Choulkhan Aroukh, Guide des égarés, Huit chapitres, Akeidat Yitzhak, Les Guerres du Seigneur, HaEmunot veHaDeot et Ohr Hashem',
  'Midrash (Sefaria)': 'Midrash (Sefaria)',
  'Twenty-one unpointed midrashim, from Bereshit Rabbah and Midrash Tanchuma to Pesikta Rabbati, via Sefaria':
      'Vingt et un midrashim non ponctués, de Bereshit Rabba et Midrash Tanhuma à Pesikta Rabbati, via Sefaria',
  'Talmud: Minor Tractates': 'Talmud : petits traités',
  'Thirteen minor tractates of the Babylonian Talmud in unpointed Hebrew and Aramaic, Vilna 1883 edition, via Sefaria':
      'Treize petits traités du Talmud de Babylone en hébreu et araméen non ponctués, édition de Vilna 1883, via Sefaria',
  'Hadith: the nine books (unvocalized Arabic)': 'Hadith : les neuf livres (arabe non vocalisé)',
  'The Six Books plus Muwatta Malik, Musnad Ahmad ibn Hanbal and Sunan al-Darimi in unvocalized Arabic, from Open-Hadith-Data':
      'Les Six Livres ainsi que Muwatta Malik, Musnad Ahmad ibn Hanbal et Sunan al-Darimi en arabe non vocalisé, d’après Open-Hadith-Data',
  // Searches
  'Unclosed or misplaced quotation mark in query':
      'Guillemet non fermé ou mal placé dans la requête',
  'NEAR needs a word on both sides in query': 'NEAR exige un mot de chaque côté dans la requête',
  'NEAR cannot be followed by an exclusion in query':
      'NEAR ne peut pas être suivi d’une exclusion dans la requête',
  'Nothing to look for in query': 'La requête ne contient rien à rechercher',
  'A gap needs a word before it in query': 'Une lacune doit être précédée d’un mot dans la requête',
  'A gap needs a word after it in query': 'Une lacune doit être suivie d’un mot dans la requête',
  'Empty phrase in query': 'Expression vide dans la requête',
  'Missing value in query': 'Valeur manquante dans la requête',
  '~ works for words, lemma: and gloss: in query':
      '~ s’applique aux mots, à lemma: et à gloss: dans la requête',
  '~ cannot be used with * or ? in query': '~ ne peut pas être combiné avec * ou ? dans la requête',
  '{0} has no "{1}". It has: {2}': '{0} ne contient pas « {1} ». Disponible : {2}',

  // Files and downloads
  'Download failed: {0}': 'Échec du téléchargement : {0}',
  '{0} answered {1}': '{0} a répondu {1}',
  'Damaged pack {0}': 'Fichier endommagé {0}',
  'Not a word list': 'Ce n’est pas une liste de mots',
  'Not a word list: {0}': 'Ce n’est pas une liste de mots : {0}',
  'Not a CrispFolio pack': 'Ce n’est pas un fichier CrispFolio',
  'Truncated pack': 'Fichier incomplet',
  'No text found in this file': 'Aucun texte trouvé dans ce fichier',
  '{0} is not UTF-8. Save or export it as UTF-8.':
      '{0} n’est pas en UTF-8. Enregistrez-le ou exportez-le en UTF-8.',
  '{0} is an archive of a kind we do not know': '{0} est une archive d’un format inconnu',
  '{0} is a PDF, which has no paragraphs. Convert it to Word or text first':
      '{0} est un PDF, sans structure de paragraphes. Convertissez-le d’abord en Word ou en texte',
  'Choose all files of {0} together': 'Sélectionnez ensemble tous les fichiers de {0}',
  'Say which language {0} is in, such as --language=la':
      'Indiquez la langue de {0}, par exemple --language=la',
  'The table needs a column "file", and may have {0}':
      'La table doit contenir une colonne « file » et peut inclure : {0}',
  'Unknown columns: {0}. There are {1}': 'Colonnes inconnues : {0}. Disponibles : {1}',
  'This file is damaged: it cannot be unpacked':
      'Ce fichier est endommagé : impossible de le décompresser',
  'This is not a Word document': 'Ce n’est pas un document Word',
  '"{0}" was not made from this document': '« {0} » ne provient pas de ce document',
  'Unsupported contribution licence "{0}". Choose one of: {1}.':
      'Une contribution ne peut pas être sous la licence « {0} ». Au choix : {1}.',
  'Author and work are required for a contribution.':
      'Une contribution doit indiquer l’auteur et l’œuvre.',
  'Contributor credit is required.': 'Il manque le nom du contributeur à mentionner.',
  'This is not an EPUB': 'Ce n’est pas un fichier EPUB',
  'Line {0} is not a JSON object': 'La ligne {0} n’est pas un objet JSON',
  'The first line must name the columns: ref, text, note, or languages such as la and de':
      'La première ligne doit nommer les colonnes : ref, text, note, ou des langues comme la et fr',
  'No <text> element: not a TEI document': 'Aucun élément <text> : ce n’est pas un document TEI',
  'Not a TUSTEP file': 'Ce n’est pas un fichier TUSTEP',
  'Damaged TUSTEP file: {0}': 'Fichier TUSTEP endommagé : {0}',
  'Damaged TUSTEP exchange file': 'Fichier d’échange TUSTEP endommagé',
  'Expected code, tab, text': 'Attendu : code, tabulation, texte',
  'A StarDict dictionary needs its files .ifo, .idx and .dict':
      'Un dictionnaire StarDict nécessite ses fichiers .ifo, .idx et .dict',
  'The index of this dictionary is damaged': 'L’index de ce dictionnaire est endommagé',
  'This module is locked by its publisher': 'Ce module est verrouillé par son éditeur',
  'Modules of the kind "{0}" cannot be read': 'Les modules de type « {0} » ne peuvent pas être lus',
  'The verses are counted in a way we do not know: {0}':
      'La numérotation des versets est inconnue : {0}',
  'The letters of this module are coded as SCSU, which we do not read':
      'Les caractères de ce module sont encodés en SCSU, non pris en charge',
  'This module is packed in a way we do not read: {0}':
      'Ce module utilise une compression non prise en charge : {0}',
  'A translation memory needs a translation beside the text':
      'Une mémoire de traduction nécessite une traduction en regard du texte',

  // What an import leaves as it is
  'document that is not well-formed XML left out': 'document XML mal formé ignoré',
  'document without legible words': 'document sans mots lisibles',
  'unknown entity {0}': 'entité inconnue {0}',
  'unknown TUSTEP code {0}': 'code TUSTEP inconnu {0}',
  'optional hyphen left out': 'césure facultative ignorée',
  'type style #{0} left out': 'style typographique #{0} ignoré',
  'superscript set as an ordinary character': 'exposant rendu en caractère ordinaire',
  'subscript set as an ordinary character': 'indice rendu en caractère ordinaire',
  'word divided at the end of a line joined': 'mot coupé en fin de ligne ressoudé',
  'comment left out': 'commentaire ignoré',
  'tag <{0}> left out': 'balise <{0}> ignorée',
  'verse without a number': 'verset sans numéro',
  'verse without text': 'verset sans texte',
  'several verses in one': 'plusieurs versets réunis en un seul',
  'verse whose text stands with the one before': 'verset rattaché au précédent',
  'verse printed together with the one before it': 'verset imprimé avec le précédent',
  'list of parallel passages': 'liste de passages parallèles',
  'entry without a word or text left out': 'entrée sans mot ni texte ignorée',
  'entry without a text left out': 'entrée sans texte ignorée',
  'entry outside of the file left out': 'entrée hors limites du fichier ignorée',
  'article without a headword left out': 'article sans entrée ignoré',
  'structural tag {0} read as text': 'balise de structure {0} lue comme texte',
  'verse position {0}': 'position de verset {0}',
  'page without a text left out': 'page sans texte ignorée',
  'empty page left out': 'page vide ignorée',
  'empty text line left out': 'ligne de texte vide ignorée',
  'line without legible tokens': 'ligne sans mots lisibles',

  // Dictionaries, manuscripts and models
  'Wörterbuchnetz cannot be reached: {0}': 'Impossible de joindre Wörterbuchnetz : {0}',
  'Wörterbuchnetz answered {0}': 'Wörterbuchnetz a répondu {0}',
  'Wörterbuchnetz sent an answer that is not JSON':
      'Wörterbuchnetz a renvoyé une réponse qui n’est pas en JSON',
  'Münster cannot be reached: {0}': 'Impossible de joindre Münster : {0}',
  'Münster answered {0}': 'Münster a répondu {0}',
  'The answer from Münster cannot be read': 'La réponse de Münster est illisible',
  'Name a manuscript such as "01", "03" or "P66", and a verse or chapter of the New Testament':
      'Indiquez un manuscrit tel que « 01 », « 03 » ou « P66 », ainsi qu’un verset ou un chapitre du Nouveau Testament',
  '"{0}" and "{1}" have no passages in common': '« {0} » et « {1} » n’ont aucun passage en commun',
  'This version of the app cannot offer texts under {0}':
      'Cette version de l’application ne peut pas proposer de textes sous {0}',
  'No folio fits "{0}"': 'Aucun folio ne correspond à « {0} »',
  '"{0}" and "{1}" have nothing in common': '« {0} » et « {1} » n’ont rien en commun',
  'The words of "{0}" are not analysed': 'Les mots de « {0} » ne sont pas analysés',
  'Only {0} of {1} words of "{2}" stand in "{3}"':
      'Seuls {0} mots sur {1} de « {2} » figurent dans « {3} »',
  '{0} covers no place in {1}': '{0} ne couvre aucun passage de {1}',
  'This needs the model for the search by meaning': 'Nécessite le modèle de recherche par le sens',
  '"{0}" does not know the language of {1}': '« {0} » ne connaît pas la langue de {1}',
  '"{0}" can only look for Hebrew': '« {0} » ne peut rechercher qu’en hébreu',
  'Bad state: The browser refused to store data':
      'Le navigateur a refusé d’enregistrer les données',
  'Bad state: The browser has stopped this work': 'Le navigateur a interrompu cette tâche',
  'The model is not on this device': 'Le modèle n’est pas présent sur cet appareil',
  'The model file is incomplete': 'Le fichier du modèle est incomplet',

  // Files that cannot be read
  'Malformed TEI XML: {0}': 'XML TEI invalide : {0}',
  'Malformed {0}: {1}': '{0} invalide : {1}',
  'Expected <alto> root, found <{0}>': 'Racine <alto> attendue, <{0}> trouvée',
  'No <Page> element in ALTO XML': 'Aucun élément <Page> dans le fichier ALTO XML',
  'Expected <PcGts> root, found <{0}>': 'Racine <PcGts> attendue, <{0}> trouvée',
  'No <Page> element in PAGE XML': 'Aucun élément <Page> dans le fichier PAGE XML',
  'Both library code and shelfmark are required':
      'Le sigle de bibliothèque et la cote sont tous deux requis',
  'Malformed IIIF manifest JSON: {0}': 'JSON de manifeste IIIF invalide : {0}',
  'IIIF manifest root must be a JSON object': 'La racine du manifeste IIIF doit être un objet JSON',
  'IIIF v2 sequence has no canvases': 'La séquence IIIF v2 ne contient aucune page',
  'Not an IIIF Presentation v2 or v3 manifest':
      'Ce n’est pas un manifeste IIIF Presentation (v2 ou v3)',
  'Invalid BSB/MDZ identifier "{0}" (expected e.g. bsb00038569)':
      'Identifiant BSB/MDZ « {0} » invalide (attendu par ex. bsb00038569)',
  'Invalid SBB Berlin PPN "{0}" (expected e.g. PPN749031527)':
      'PPN SBB Berlin « {0} » invalide (attendu par ex. PPN749031527)',
  'Invalid UB Frankfurt object identifier "{0}"':
      'Identifiant d’objet UB Frankfurt « {0} » invalide',
  'Refusing to pack uncleared witness "{0}": {1}':
      'Refus d’empaqueter le témoin non vérifié « {0} » : {1}',
  'No resolved licence for witness "{0}"': 'Aucune licence résolue pour le témoin « {0} »',
  'Invalid cached IIIF response JSON': 'JSON invalide dans la réponse IIIF mise en cache',
  'Image rights not cleared': 'Droits d’image non vérifiés',
  'Manifest rights or identity changed': 'Les droits ou l’identité du manifeste ont changé',
  'Multiple sequences require review': 'Plusieurs séquences nécessitent une vérification',
  'Manifest canvases or image origins changed':
      'Les pages ou les origines d’images du manifeste ont changé',
  'Unknown registry version': 'Version inconnue du registre',
  'HTTP {0}': 'Erreur HTTP {0}',
  'Manifest too large': 'Le manifeste est trop volumineux',
  'Empty table': 'La table est vide',
  'The table has no column "{0}"': 'La table ne contient pas de colonne « {0} »',
  'Not a MACULA table': 'Ce n’est pas une table MACULA',
  'More lines than verses': 'Il y a plus de lignes que de versets',
  'No OpenITI magic value in the first line':
      'La première ligne ne contient pas le marqueur OpenITI',
  'The file with the footnotes has none: each must start a line with its number, such as %1%2':
      'Le fichier de notes n’en contient aucune : chacune doit commencer une ligne par son numéro, par exemple %1%2',
  'Backup is not valid JSON: {0}': 'La sauvegarde n’est pas un JSON valide : {0}',
  'Backup must be a JSON object': 'Ce n’est pas une sauvegarde : un objet JSON est attendu',
  'Unsupported backup version: {0}': 'Version de sauvegarde non prise en charge : {0}',
  'Backup "marks" must be a list': 'Sauvegarde endommagée : « marks » doit être une liste',
  'Backup "places" must be an object': 'Sauvegarde endommagée : « places » doit être un objet',
  'Each bookmark must be a JSON object':
      'Sauvegarde endommagée : chaque signet doit être un objet JSON',
  'Bookmark is missing required text fields':
      'Sauvegarde endommagée : des champs manquent à un signet',
  'Backup "choices" must be an object': 'Sauvegarde endommagée : « choices » doit être un objet',
  'Each chosen reading needs its place, word, number and marks':
      'Sauvegarde endommagée : des champs manquent à une lecture choisie',
  'This is no file with rules for Hebrew': 'Ce fichier ne contient pas de règles pour l’hébreu',
  'Each reading place must be a string':
      'Sauvegarde endommagée : chaque repère de lecture doit être un texte',

  // Work in the background
  'The browser has stopped this work': 'Le navigateur a interrompu cette tâche',
  'The browser worker has been closed': 'Le processus du navigateur a été fermé',
  'Stopped': 'Interrompu',
  'Unexpected worker message': 'Réponse inattendue de la tâche d’arrière-plan',
  'Analysis worker exited unexpectedly':
      'L’analyse en arrière-plan s’est arrêtée de façon inattendue',
  'Background worker exited unexpectedly':
      'La tâche en arrière-plan s’est arrêtée de façon inattendue',
  'The model does not know names': 'Le modèle ne reconnaît pas les noms propres',

  // Plato collection
  'Plato: complete works': 'Platon : œuvres complètes',
  'The 36 works of the Thrasyllan Plato in Burnet’s Greek, with English Loeb translations and Jowett’s alternate version for twelve works, and in German by Schleiermacher for 31, cited by Stephanus section':
      'Les 36 œuvres du canon thrasylléen de Platon en grec de Burnet, avec les traductions anglaises Loeb, la version parallèle de Jowett pour douze œuvres et la traduction allemande de Schleiermacher pour 31, citées par section de Stephanus',
  'Plato text is not a list': 'Le texte de Platon n’est pas une liste',
  'Plato row is not an object': 'La ligne de Platon n’est pas un objet',
  'Plato row needs ref and text': 'La ligne de Platon a besoin d’une référence et d’un texte',
  'Aristotle: complete works': 'Aristote : œuvres complètes',
  'The Aristotelian corpus in Greek from The Aristotle Reader, with English translations facing it by Bekker column and German Project Gutenberg translations aligned to the same Bekker columns and lines, plus Porphyry’s Isagoge':
      'Le corpus aristotélicien en grec d’après The Aristotle Reader, avec des traductions anglaises en regard par colonne de Bekker et des traductions allemandes de Project Gutenberg alignées sur les mêmes colonnes et lignes de Bekker, plus l’Isagoge de Porphyre',
  'Aristotle text is not a list': 'Le texte d’Aristote n’est pas une liste',
  'Aristotle row is not an object': 'La ligne d’Aristote n’est pas un objet',
  'Aristotle row needs ref and text': 'La ligne d’Aristote a besoin d’une référence et d’un texte',
  'Philosophy in translation': 'La philosophie en traduction',
  'Public-domain translations of Plato in German by Schleiermacher, and of Aristotle, Epictetus, Marcus Aurelius, Seneca, Lucretius, Descartes, Spinoza, Kant, Hume and Nietzsche':
      'Traductions du domaine public de Platon en allemand par Schleiermacher, et d’Aristote, Épictète, Marc Aurèle, Sénèque, Lucrèce, Descartes, Spinoza, Kant, Hume et Nietzsche',
  'A program corrected words that had been misread; what was read is kept beside them.':
      'Un programme a corrigé des mots mal lus ; ce qui avait été lu est conservé à côté.',
};

/// The terms of grammar that `folio_core` puts together, in French.
const frenchGrammar = {
  '1st person': '1re personne',
  '2nd person': '2e personne',
  '3rd person': '3e personne',
  'singular': 'singulier',
  'plural': 'pluriel',
  'dual': 'duel',
  'of one': 'd’un possesseur',
  'of several': 'de plusieurs possesseurs',
  'nominative': 'nominatif',
  'genitive': 'génitif',
  'dative': 'datif',
  'accusative': 'accusatif',
  'vocative': 'vocatif',
  'ablative': 'ablatif',
  'locative': 'locatif',
  'masculine': 'masculin',
  'feminine': 'féminin',
  'neuter': 'neutre',
  'common': 'genre commun',
  'present': 'présent',
  'past': 'passé',
  'imperfect': 'imparfait',
  'future': 'futur',
  'future perfect': 'futur antérieur',
  'aorist': 'aoriste',
  'perfect': 'parfait',
  'pluperfect': 'plus-que-parfait',
  'imperfective': 'imperfectif',
  'perfective': 'perfectif',
  'progressive': 'progressif',
  'active': 'actif',
  'middle': 'moyen',
  'passive': 'passif',
  'middle or passive': 'moyen ou passif',
  'middle (deponent)': 'moyen (déponent)',
  'passive (deponent)': 'passif (déponent)',
  'middle or passive (deponent)': 'moyen ou passif (déponent)',
  'indicative': 'indicatif',
  'subjunctive': 'subjonctif',
  'optative': 'optatif',
  'imperative': 'impératif',
  'conditional': 'conditionnel',
  'infinitive': 'infinitif',
  'participle': 'participe',
  'finite': 'fini',
  'gerund': 'gérondif',
  'gerundive': 'adjectif verbal',
  'supine': 'supin',
  'converb': 'converbe',
  'verb': 'verbe',
  'adverb': 'adverbe',
  'conjunction': 'conjonction',
  'conditional particle': 'particule conditionnelle',
  'particle': 'particule',
  'preposition': 'préposition',
  'interjection': 'interjection',
  'Hebrew word': 'mot hébreu',
  'Aramaic word': 'mot araméen',
  'proper noun, indeclinable': 'nom propre, indéclinable',
  'letter, indeclinable': 'lettre, indéclinable',
  'noun, indeclinable': 'nom, indéclinable',
  'numeral, indeclinable': 'numéral, indéclinable',
  'noun': 'nom',
  'proper noun': 'nom propre',
  'proper name': 'nom propre',
  'adjective': 'adjectif',
  'article': 'article',
  'article or determiner': 'article ou déterminant',
  'numeral': 'numéral',
  'auxiliary verb': 'verbe auxiliaire',
  'pronoun': 'pronom',
  'personal pronoun': 'pronom personnel',
  'relative pronoun': 'pronom relatif',
  'reciprocal pronoun': 'pronom réciproque',
  'demonstrative pronoun': 'pronom démonstratif',
  'correlative pronoun': 'pronom corrélatif',
  'interrogative pronoun': 'pronom interrogatif',
  'indefinite pronoun': 'pronom indéfini',
  'correlative or interrogative pronoun': 'pronom corrélatif ou interrogatif',
  'reflexive pronoun': 'pronom réfléchi',
  'possessive pronoun': 'pronom possessif',
  'personal': 'personnel',
  'demonstrative': 'démonstratif',
  'relative': 'relatif',
  'interrogative': 'interrogatif',
  'indefinite': 'indéfini',
  'definite': 'défini',
  'reciprocal': 'réciproque',
  'total': 'total',
  'possessive': 'possessif',
  'reflexive': 'réfléchi',
  'negative': 'négatif',
  'negation': 'négation',
  'cardinal': 'nombre cardinal',
  'ordinal': 'nombre ordinal',
  'cardinal number': 'nombre cardinal',
  'ordinal number': 'nombre ordinal',
  'foreign word': 'mot étranger',
  'positive': 'positif',
  'comparative': 'comparatif',
  'superlative': 'superlatif',
  'absolute superlative': 'superlatif absolu',
  'contracted with καί': 'contracté avec καί',
  'Attic form': 'forme attique',
  'with particle': 'avec particule',
  'with suffix': 'avec suffixe',
  'or': 'ou',
  // Hebrew and Aramaic
  'absolute': 'état absolu',
  'construct': 'état construit',
  'determined': 'déterminé',
  'gentilic': 'gentilice',
  'with article': 'avec article',
  'suffix': 'suffixe',
  'directional he': 'hé directif',
  'paragogic he': 'hé paragogique',
  'paragogic nun': 'noun paragogique',
  'pronominal': 'pronominal',
  'affirmation': 'affirmation',
  'definite article': 'article défini',
  'exhortation': 'exhortation',
  'direct object marker': 'marque de l’objet direct',
  'sequential perfect': 'accompli consécutif',
  'sequential imperfect': 'inaccompli consécutif',
  'cohortative': 'cohortatif',
  'jussive': 'jussif',
  'active participle': 'participe actif',
  'passive participle': 'participe passif',
  'infinitive absolute': 'infinitif absolu',
  'infinitive construct': 'infinitif construit',
  'Qal passive': 'Qal passif',
  // Relations in a sentence
  'subject': 'sujet',
  'subject of the passive': 'sujet du passif',
  'clause as subject': 'proposition sujet',
  'object': 'complément d’objet',
  'indirect object': 'complément d’objet indirect',
  'adverbial noun': 'nom adverbial',
  'agent': 'complément d’agent',
  'complement': 'complément',
  'adverbial clause': 'proposition circonstancielle',
  'ablative or genitive absolute': 'ablatif ou génitif absolu',
  'attribute': 'épithète',
  'noun complement': 'complément du nom',
  'apposition': 'apposition',
  'clause about the noun': 'proposition complétive du nom',
  'relative clause': 'proposition relative',
  'determiner': 'déterminant',
  'object of the preposition': 'régime de la préposition',
  'word that opens the clause': 'mot introducteur de la proposition',
  'joined to it': 'coordonné',
  'copula': 'copule',
  'auxiliary': 'auxiliaire',
  'auxiliary of the passive': 'auxiliaire du passif',
  'predicate or infinitive complement': 'attribut ou complément infinitif',
  'clause as object': 'proposition objet',
  'address': 'apostrophe',
  'inserted clause': 'incise',
  'left without its verb': 'privé de son verbe',
  'part of an expression': 'partie d’une locution',
  'part of a name': 'partie d’un nom',
  'part of a compound': 'partie d’un composé',
  'put in front': 'antéposé',
  'expletive or reflexive': 'explétif ou réfléchi',
  'predicate of the sentence': 'prédicat de la phrase',
  'adverbial': 'complément circonstanciel',
  'predicative complement': 'attribut',
  'predicate noun': 'nom attribut',
  'complement of the object': 'attribut de l’objet',
  'joins words or clauses': 'relie des mots ou des propositions',
  'its head is left out': 'son noyau est sous-entendu',
  'particle of the sentence': 'particule de phrase',
  'emphasising particle': 'particule d’insistance',
  'sign': 'signe',
  'agent of the passive': 'agent du passif',
  'accusative object': 'objet à l’accusatif',
  'genitive object': 'objet au génitif',
  'prepositional object': 'complément prépositionnel',
  'clause or infinitive as object': 'proposition ou infinitif objet',
  'predicate': 'prédicat',
  'modifier': 'modifieur',
  'modifier of the noun': 'complément du nom',
  'part of the noun phrase': 'partie du groupe nominal',
  'genitive attribute': 'complément au génitif',
  'separated prefix': 'préfixe séparable',
};
