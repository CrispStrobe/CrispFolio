import 'catalogue_facets.dart';
import 'licence.dart';
import 'pack.dart';
import 'scholarly_identity.dart';
import 'work_identity.dart';

/// A deliberately small set of factual, work-level classifications, keyed to
/// reviewed work authorities. The evidence is the original work (not the
/// wording or metadata of any modern edition). These public-domain facts do
/// not change the licence of an edition or translation. No author affiliation
/// or geographic origin is inferred from language, name or collection.
final cataloguePilotClaims = List<CatalogueFacetClaim>.unmodifiable([
  for (final (work, subject, evidence) in const [
    ('aristotle/physics', 'philosophy/natural-philosophy', 'Physics I.1–2 (principles of nature)'),
    (
      'aristotle/posterior-analytics',
      'philosophy/logic',
      'Posterior Analytics I.1–2 (demonstration)',
    ),
    ('aristotle/prior-analytics', 'philosophy/logic', 'Prior Analytics I.1–2 (syllogism)'),
    (
      'aristotle/politics',
      'philosophy/political-philosophy',
      'Politics I.1–2 (the city and association)',
    ),
    ('plato/theaetetus', 'philosophy/epistemology', 'Theaetetus 145e–151d (what knowledge is)'),
    ('plato/parmenides', 'philosophy/metaphysics', 'Parmenides 130a–135d (forms)'),
    ('porphyry/isagoge', 'philosophy/logic', 'Isagoge, introduction (genus, species, difference)'),
    (
      'al-kindi/on-first-philosophy',
      'philosophy/metaphysics',
      'On First Philosophy I (first cause)',
    ),
    (
      'ibn-tufayl/hayy-ibn-yaqzan',
      'philosophy/epistemology',
      'Ḥayy ibn Yaqẓān, inquiry into knowledge through experience',
    ),
    ('ibn-khaldun/muqaddima', 'history', 'Muqaddima, introduction (nature of historical inquiry)'),
    (
      'gersonides/milhamot-hashem',
      'philosophy/metaphysics',
      'Milḥamot ha-Shem, books I and III (soul and divine knowledge)',
    ),
    (
      'hasdai-crescas/or-hashem',
      'religion/theology',
      'Or ha-Shem I (existence and attributes of God)',
    ),
    ('anselm-of-canterbury/monologion', 'religion/theology', 'Monologion 1–4 (supreme nature)'),
    ('william-of-ockham/summa-logicae', 'philosophy/logic', 'Summa logicae I.1 (terms)'),
    (
      'al-biruni/india',
      'religion',
      'Taḥqīq mā li-l-Hind, ch. 2 (religious beliefs); Encyclopaedia Iranica, Bīrūnī viii',
    ),
    ('rashi/commentary-on-amos', 'religion', 'Rashi on Amos 1 (biblical commentary)'),
    (
      'galen/on-the-natural-faculties',
      'science/medicine',
      'De naturalibus facultatibus I.1 (nature and bodily functions)',
    ),
    (
      'bede/ecclesiastical-history',
      'history',
      'Historia ecclesiastica gentis Anglorum, preface and book I',
    ),
    ('aristotle/nicomachean-ethics', 'philosophy/ethics', 'Nicomachean Ethics I.1–2'),
    ('aristotle/metaphysics', 'philosophy/metaphysics', 'Metaphysics IV.1'),
    ('aristotle/de-anima', 'philosophy/natural-philosophy', 'De anima I.1'),
    ('aristotle/categories', 'philosophy/logic', 'Categories 1–4'),
    ('plato/republic', 'philosophy/political-philosophy', 'Republic II–IV'),
    ('plato/timaeus', 'philosophy/natural-philosophy', 'Timaeus 27d–29d'),
    ('plato/phaedo', 'philosophy/metaphysics', 'Phaedo 64c–67b'),
    ('plato/symposium', 'philosophy/ethics', 'Symposium 201d–212a'),
    ('maimonides/guide-for-the-perplexed', 'philosophy', 'Guide for the Perplexed, introduction'),
    ('maimonides/mishneh-torah', 'law/religious-law', 'Mishneh Torah, introduction'),
    ('al-ghazali/ihya-ulum-al-din', 'religion/theology', 'Iḥyāʾ ʿulūm al-dīn, introduction'),
    ('al-ghazali/tahafut-al-falasifa', 'philosophy', 'Tahāfut al-falāsifa, introduction'),
    (
      'al-ghazali/al-munqidh-min-al-dalal',
      'philosophy/epistemology',
      'al-Munqidh min al-ḍalāl, opening inquiry into certain knowledge',
    ),
    (
      'ibn-sina/kitab-al-shifa',
      'philosophy/metaphysics',
      'Kitāb al-Shifāʾ, prologue and Ilāhiyyāt',
    ),
    (
      'ibn-sina/al-isharat-wa-l-tanbihat',
      'philosophy/logic',
      'al-Ishārāt wa-l-tanbīhāt, logic and metaphysics paths',
    ),
    (
      'al-farabi/virtuous-city',
      'philosophy/political-philosophy',
      'Ārāʾ ahl al-madīna al-fāḍila, chapters 1–15',
    ),
    (
      'al-farabi/enumeration-of-sciences',
      'philosophy/epistemology',
      'Iḥṣāʾ al-ʿulūm, fivefold division of the sciences',
    ),
    (
      'al-farabi/on-the-intellect',
      'philosophy/epistemology',
      'Risāla fī l-ʿaql, six senses of intellect',
    ),
    ('ibn-rushd/tahafut-al-tahafut', 'philosophy', 'Tahāfut al-tahāfut, first discussion'),
    (
      'ibn-rushd/fasl-al-maqal',
      'law/religious-law',
      'Faṣl al-maqāl, opening legal inquiry into philosophy',
    ),
    ('thomas-aquinas/summa-theologiae', 'religion/theology', 'Summa theologiae I, q. 1'),
    (
      'thomas-aquinas/summa-contra-gentiles',
      'religion/apologetics',
      'Summa contra Gentiles I, cc. 1–9',
    ),
    (
      'thomas-aquinas/de-ente-et-essentia',
      'philosophy/metaphysics',
      'De ente et essentia, prologue',
    ),
    ('augustine/confessiones', 'religion/theology', 'Confessiones I.1'),
    ('augustine/de-civitate-dei', 'religion/apologetics', 'De civitate Dei I, preface'),
    ('augustine/de-trinitate', 'religion/theology', 'De Trinitate I.1'),
    (
      'bonaventure/itinerarium-mentis-in-deum',
      'religion/mysticism',
      'Itinerarium mentis in Deum, prologue and ch. 1',
    ),
    (
      'saadia-gaon/kitab-al-amanat-wa-l-itiqadat',
      'religion/theology',
      'Kitāb al-Amānāt wa-l-iʿtiqādāt, introduction',
    ),
    ('judah-halevi/kuzari', 'religion/apologetics', 'Kuzari I.1–11'),
    (
      'bahya-ibn-paquda/duties-of-the-heart',
      'philosophy/ethics',
      'Duties of the Heart, introduction',
    ),
    ('patanjali/yogasutra', 'philosophy', 'Yogasūtra I.1–4'),
    ('asvaghosa/buddhacarita', 'religion', 'Buddhacarita I'),
    ('origen/on-first-principles', 'religion/theology', 'De principiis I, preface'),
    ('origen/contra-celsum', 'religion/apologetics', 'Contra Celsum I, preface'),
    ('suhrawardi/hikmat-al-ishraq', 'philosophy/metaphysics', 'Ḥikmat al-ishrāq, prologue'),
    ('mulla-sadra/al-asfar-al-arbaa', 'philosophy/metaphysics', 'al-Asfār al-arbaʿa, prologue'),
    ('ibn-arabi/fusus-al-hikam', 'religion/mysticism', 'Fuṣūṣ al-ḥikam, introduction'),
    ('boethius/consolatio-philosophiae', 'philosophy/ethics', 'De consolatione philosophiae I–V'),
    ('anselm-of-canterbury/proslogion', 'religion/theology', 'Proslogion, prooemium and cc. 1–4'),
    ('cicero/de-officiis', 'philosophy/ethics', 'De officiis I.1–4'),
    ('epictetus/enchiridion', 'philosophy/ethics', 'Enchiridion 1–5'),
    ('marcus-aurelius/meditations', 'philosophy/ethics', 'Meditations II–XII'),
    (
      'descartes/meditationes',
      'philosophy/metaphysics',
      'Meditationes de prima philosophia, synopsis',
    ),
    ('spinoza/ethica', 'philosophy/metaphysics', 'Ethica I–V'),
    ('pascal/pensees', 'religion/apologetics', 'Pensées, apology fragments'),
    ('thomas-hobbes/leviathan', 'philosophy/political-philosophy', 'Leviathan, introduction'),
    (
      'john-locke/essay-concerning-human-understanding',
      'philosophy/epistemology',
      'Essay Concerning Human Understanding I.1',
    ),
    (
      'david-hume/treatise-of-human-nature',
      'philosophy/epistemology',
      'Treatise of Human Nature, introduction and Book I',
    ),
    ('rousseau/social-contract', 'philosophy/political-philosophy', 'Du contrat social I.1'),
    (
      'kant/kritik-der-reinen-vernunft',
      'philosophy/epistemology',
      'Kritik der reinen Vernunft, Vorrede A/B',
    ),
    (
      'hegel/phaenomenologie-des-geistes',
      'philosophy/epistemology',
      'Phänomenologie des Geistes, Vorrede',
    ),
    (
      'schopenhauer/world-as-will-and-representation',
      'philosophy/metaphysics',
      'Die Welt als Wille und Vorstellung I, §§ 1–7',
    ),
    (
      'kierkegaard/fear-and-trembling',
      'religion/theology',
      'Frygt og Bæven, preface and problemata',
    ),
    ('nietzsche/genealogy-of-morality', 'philosophy/ethics', 'Zur Genealogie der Moral, Vorrede'),
  ])
    _claim(work, CatalogueFacetDimension.subject, subject, evidence, primary: true),
  for (final (work, subject, evidence) in const [
    ('spinoza/ethica', 'philosophy/ethics', 'Ethica IV–V, human bondage and freedom'),
    (
      'descartes/meditationes',
      'philosophy/epistemology',
      'Meditationes I–II, methodic doubt and cogito',
    ),
    ('ibn-rushd/fasl-al-maqal', 'philosophy', 'Faṣl al-maqāl, harmony of wisdom and law'),
    (
      'david-hume/treatise-of-human-nature',
      'philosophy/ethics',
      'Treatise of Human Nature, Book III',
    ),
  ])
    _claim(work, CatalogueFacetDimension.subject, subject, evidence),
  for (final (work, form, evidence) in const [
    ('plato/republic', 'dialogue', 'Republic I'),
    ('plato/timaeus', 'dialogue', 'Timaeus 17a–20c'),
    ('plato/phaedo', 'dialogue', 'Phaedo 57a–59c'),
    ('plato/symposium', 'dialogue', 'Symposium 172a–174a'),
    ('judah-halevi/kuzari', 'dialogue', 'Kuzari I'),
    ('boethius/consolatio-philosophiae', 'dialogue', 'De consolatione philosophiae I, prose 1'),
    ('augustine/confessiones', 'autobiography', 'Confessiones I–IX'),
    ('al-ghazali/al-munqidh-min-al-dalal', 'autobiography', 'al-Munqidh min al-ḍalāl'),
    ('asvaghosa/buddhacarita', 'poetry/epic', 'Buddhacarita I'),
    ('patanjali/yogasutra', 'aphorisms', 'Yogasūtra I'),
    ('epictetus/enchiridion', 'aphorisms', 'Enchiridion 1–53'),
    ('marcus-aurelius/meditations', 'aphorisms', 'Meditations I–XII'),
    ('pascal/pensees', 'aphorisms', 'Pensées'),
    ('thomas-aquinas/summa-theologiae', 'scholastic-question', 'Summa theologiae I, q. 1'),
    ('aristotle/categories', 'treatise', 'Categories 1–4'),
    ('aristotle/de-anima', 'treatise', 'De anima I.1'),
    ('aristotle/metaphysics', 'treatise', 'Metaphysics I–XIV'),
    ('aristotle/nicomachean-ethics', 'treatise', 'Nicomachean Ethics I–X'),
    ('al-farabi/virtuous-city', 'treatise', 'Ārāʾ ahl al-madīna al-fāḍila'),
    ('al-farabi/enumeration-of-sciences', 'treatise', 'Iḥṣāʾ al-ʿulūm'),
    ('al-farabi/on-the-intellect', 'treatise', 'Risāla fī l-ʿaql'),
    ('ibn-sina/kitab-al-shifa', 'treatise', 'Kitāb al-Shifāʾ'),
    ('ibn-rushd/fasl-al-maqal', 'treatise', 'Faṣl al-maqāl'),
    ('al-ghazali/tahafut-al-falasifa', 'refutation', 'Tahāfut al-falāsifa'),
    ('ibn-rushd/tahafut-al-tahafut', 'refutation', 'Tahāfut al-tahāfut'),
    ('origen/contra-celsum', 'apology', 'Contra Celsum I–VIII'),
    ('origen/on-first-principles', 'treatise', 'De principiis I–IV'),
    ('suhrawardi/hikmat-al-ishraq', 'treatise', 'Ḥikmat al-ishrāq'),
    ('mulla-sadra/al-asfar-al-arbaa', 'treatise', 'al-Asfār al-arbaʿa'),
    ('ibn-arabi/fusus-al-hikam', 'treatise', 'Fuṣūṣ al-ḥikam'),
    ('anselm-of-canterbury/proslogion', 'treatise', 'Proslogion'),
    ('cicero/de-officiis', 'treatise', 'De officiis I–III'),
    ('descartes/meditationes', 'treatise', 'Meditationes de prima philosophia'),
    ('spinoza/ethica', 'treatise', 'Ethica ordine geometrico demonstrata'),
    ('thomas-hobbes/leviathan', 'treatise', 'Leviathan'),
    (
      'john-locke/essay-concerning-human-understanding',
      'treatise',
      'Essay Concerning Human Understanding',
    ),
    ('david-hume/treatise-of-human-nature', 'treatise', 'Treatise of Human Nature'),
    ('rousseau/social-contract', 'treatise', 'Du contrat social'),
    ('kant/kritik-der-reinen-vernunft', 'treatise', 'Kritik der reinen Vernunft'),
    ('hegel/phaenomenologie-des-geistes', 'treatise', 'Phänomenologie des Geistes'),
    (
      'schopenhauer/world-as-will-and-representation',
      'treatise',
      'Die Welt als Wille und Vorstellung',
    ),
    ('kierkegaard/fear-and-trembling', 'treatise', 'Frygt og Bæven'),
    ('nietzsche/genealogy-of-morality', 'treatise', 'Zur Genealogie der Moral'),
  ])
    _claim(work, CatalogueFacetDimension.form, form, evidence),
  for (final (work, tradition, evidence) in const [
    ('aristotle/nicomachean-ethics', 'peripatetic', 'SEP Aristotle (Lyceum Peripatetic corpus)'),
    ('aristotle/metaphysics', 'peripatetic', 'SEP Aristotle (Lyceum Peripatetic corpus)'),
    ('aristotle/de-anima', 'peripatetic', 'SEP Aristotle (Lyceum Peripatetic corpus)'),
    ('aristotle/categories', 'peripatetic', 'SEP Aristotle (Organon / Peripatetic logic)'),
    ('plato/republic', 'platonic', 'SEP Plato (Athenian Academy dialogues)'),
    ('plato/timaeus', 'platonic', 'SEP Plato (Athenian Academy dialogues)'),
    ('plato/phaedo', 'platonic', 'SEP Plato (Athenian Academy dialogues)'),
    ('plato/symposium', 'platonic', 'SEP Plato (Athenian Academy dialogues)'),
    ('cicero/de-officiis', 'stoic', 'De officiis I.6 (Panaetian Stoic ethics)'),
    ('epictetus/enchiridion', 'stoic', 'SEP Epictetus (Roman Stoicism)'),
    ('marcus-aurelius/meditations', 'stoic', 'SEP Marcus Aurelius (Roman Stoicism)'),
    ('origen/on-first-principles', 'patristic', 'SEP Origen (Alexandrian patristic theology)'),
    ('origen/contra-celsum', 'patristic', 'SEP Origen (patristic apologetics)'),
    ('augustine/confessiones', 'patristic', 'SEP Augustine (Latin patristic theology)'),
    ('augustine/de-civitate-dei', 'patristic', 'SEP Augustine (Latin patristic theology)'),
    ('augustine/de-trinitate', 'patristic', 'SEP Augustine (Latin patristic theology)'),
    ('boethius/consolatio-philosophiae', 'neoplatonic', 'SEP Boethius (late antique Neoplatonism)'),
    ('al-farabi/virtuous-city', 'peripatetic', 'SEP al-Farabi (Arabic Peripatetic falsafa)'),
    (
      'al-farabi/enumeration-of-sciences',
      'peripatetic',
      'SEP al-Farabi (Arabic Peripatetic falsafa)',
    ),
    ('al-farabi/on-the-intellect', 'peripatetic', 'SEP al-Farabi (Arabic Peripatetic falsafa)'),
    ('ibn-sina/kitab-al-shifa', 'peripatetic', 'SEP Ibn Sina (Avicennan Peripatetic falsafa)'),
    ('ibn-sina/al-isharat-wa-l-tanbihat', 'peripatetic', 'SEP Ibn Sina (Avicennan falsafa)'),
    ('al-ghazali/ihya-ulum-al-din', 'ashari-kalam', 'SEP al-Ghazali (Ashari kalam and Sufism)'),
    (
      'al-ghazali/tahafut-al-falasifa',
      'ashari-kalam',
      'SEP al-Ghazali (Ashari critique of falsafa)',
    ),
    (
      'al-ghazali/al-munqidh-min-al-dalal',
      'ashari-kalam',
      'SEP al-Ghazali (autobiographical kalam/Sufism)',
    ),
    ('ibn-rushd/tahafut-al-tahafut', 'peripatetic', 'SEP Ibn Rushd (Andalusian Aristotelianism)'),
    (
      'ibn-rushd/fasl-al-maqal',
      'peripatetic',
      'SEP Ibn Rushd (Andalusian Aristotelianism and Maliki fiqh)',
    ),
    ('suhrawardi/hikmat-al-ishraq', 'ishraqi', 'SEP Suhrawardi (Illuminationist philosophy)'),
    (
      'mulla-sadra/al-asfar-al-arbaa',
      'transcendent-theosophy',
      'SEP Mulla Sadra (al-hikma al-mutaaliya)',
    ),
    ('ibn-arabi/fusus-al-hikam', 'akbarian', 'SEP Ibn Arabi (Akbarian philosophical Sufism)'),
    (
      'saadia-gaon/kitab-al-amanat-wa-l-itiqadat',
      'jewish-philosophy',
      'SEP Saadya (Geonic kalam philosophy)',
    ),
    (
      'bahya-ibn-paquda/duties-of-the-heart',
      'jewish-philosophy',
      'Andalusian Jewish ethical philosophy',
    ),
    ('judah-halevi/kuzari', 'jewish-philosophy', 'SEP Judah Halevi (Andalusian Jewish philosophy)'),
    (
      'maimonides/guide-for-the-perplexed',
      'jewish-philosophy',
      'SEP Maimonides (Jewish Aristotelianism)',
    ),
    ('maimonides/mishneh-torah', 'jewish-philosophy', 'SEP Maimonides (Rabbinic halakhah)'),
    ('anselm-of-canterbury/proslogion', 'scholasticism', 'SEP Anselm (early Latin Scholasticism)'),
    ('thomas-aquinas/summa-theologiae', 'scholasticism', 'SEP Aquinas (High Scholasticism)'),
    ('thomas-aquinas/summa-contra-gentiles', 'scholasticism', 'SEP Aquinas (High Scholasticism)'),
    ('thomas-aquinas/de-ente-et-essentia', 'scholasticism', 'SEP Aquinas (High Scholasticism)'),
    (
      'bonaventure/itinerarium-mentis-in-deum',
      'scholasticism',
      'SEP Bonaventure (Franciscan Scholasticism)',
    ),
    ('patanjali/yogasutra', 'classical-yoga', 'SEP Yoga (classical Patanjala Yoga)'),
    ('asvaghosa/buddhacarita', 'buddhist', 'Buddhacarita (classical Indian Buddhist kavya)'),
    ('descartes/meditationes', 'rationalism', 'SEP Descartes (Early Modern Rationalism)'),
    ('spinoza/ethica', 'rationalism', 'SEP Spinoza (Early Modern Rationalism)'),
    ('pascal/pensees', 'early-modern', 'SEP Pascal (Port-Royal Jansenist apologetics)'),
    ('thomas-hobbes/leviathan', 'empiricism', 'SEP Hobbes (Early Modern political philosophy)'),
    (
      'john-locke/essay-concerning-human-understanding',
      'empiricism',
      'SEP Locke (British Empiricism)',
    ),
    (
      'david-hume/treatise-of-human-nature',
      'empiricism',
      'SEP Hume (Scottish Enlightenment Empiricism)',
    ),
    (
      'rousseau/social-contract',
      'enlightenment',
      'SEP Rousseau (Enlightenment political philosophy)',
    ),
    (
      'kant/kritik-der-reinen-vernunft',
      'german-idealism',
      'SEP Kant (Critical philosophy / German Idealism)',
    ),
    ('hegel/phaenomenologie-des-geistes', 'german-idealism', 'SEP Hegel (German Idealism)'),
    (
      'schopenhauer/world-as-will-and-representation',
      'german-idealism',
      'SEP Schopenhauer (post-Kantian metaphysics)',
    ),
    (
      'kierkegaard/fear-and-trembling',
      'existentialism',
      'SEP Kierkegaard (Christian existentialism)',
    ),
    (
      'nietzsche/genealogy-of-morality',
      'existentialism',
      'SEP Nietzsche (19th-century genealogy/existentialism)',
    ),
  ])
    _claim(work, CatalogueFacetDimension.tradition, tradition, evidence),
  for (final (work, region, evidence) in const [
    ('aristotle/nicomachean-ethics', 'mediterranean/greece', 'SEP Aristotle (composed at Athens)'),
    ('aristotle/metaphysics', 'mediterranean/greece', 'SEP Aristotle (composed at Athens)'),
    ('aristotle/de-anima', 'mediterranean/greece', 'SEP Aristotle (composed at Athens)'),
    ('aristotle/categories', 'mediterranean/greece', 'SEP Aristotle (composed at Athens)'),
    ('plato/republic', 'mediterranean/greece', 'SEP Plato (composed at Athens)'),
    ('plato/timaeus', 'mediterranean/greece', 'SEP Plato (composed at Athens)'),
    ('plato/phaedo', 'mediterranean/greece', 'SEP Plato (composed at Athens)'),
    ('plato/symposium', 'mediterranean/greece', 'SEP Plato (composed at Athens)'),
    ('cicero/de-officiis', 'mediterranean/italy', 'SEP Cicero (composed in Italy, 44 BCE)'),
    (
      'epictetus/enchiridion',
      'mediterranean/greece',
      'SEP Epictetus (compiled from lectures in Nicopolis)',
    ),
    (
      'marcus-aurelius/meditations',
      'mediterranean/italy',
      'SEP Marcus Aurelius (Roman imperial frontier/Italy)',
    ),
    ('origen/on-first-principles', 'mediterranean/egypt', 'SEP Origen (composed in Alexandria)'),
    ('origen/contra-celsum', 'west-asia/levant', 'SEP Origen (composed in Caesarea Maritima)'),
    (
      'augustine/confessiones',
      'mediterranean/north-africa',
      'SEP Augustine (composed in Hippo Regius)',
    ),
    (
      'augustine/de-civitate-dei',
      'mediterranean/north-africa',
      'SEP Augustine (composed in Hippo Regius)',
    ),
    (
      'augustine/de-trinitate',
      'mediterranean/north-africa',
      'SEP Augustine (composed in Hippo Regius)',
    ),
    ('boethius/consolatio-philosophiae', 'mediterranean/italy', 'SEP Boethius (composed in Pavia)'),
    (
      'al-farabi/virtuous-city',
      'west-asia/levant',
      'SEP al-Farabi (completed in Damascus / Egypt)',
    ),
    (
      'al-farabi/enumeration-of-sciences',
      'west-asia/iraq',
      'SEP al-Farabi (Baghdad philosophical school)',
    ),
    (
      'al-farabi/on-the-intellect',
      'west-asia/iraq',
      'SEP al-Farabi (Baghdad philosophical school)',
    ),
    ('ibn-sina/kitab-al-shifa', 'west-asia/iran', 'SEP Ibn Sina (composed in Hamadan and Isfahan)'),
    ('ibn-sina/al-isharat-wa-l-tanbihat', 'west-asia/iran', 'SEP Ibn Sina (composed in Isfahan)'),
    (
      'al-ghazali/ihya-ulum-al-din',
      'west-asia/levant',
      'SEP al-Ghazali (composed in Damascus / Jerusalem / Tus)',
    ),
    (
      'al-ghazali/tahafut-al-falasifa',
      'west-asia/iraq',
      'SEP al-Ghazali (composed at Nizamiyya in Baghdad)',
    ),
    (
      'al-ghazali/al-munqidh-min-al-dalal',
      'west-asia/iran',
      'SEP al-Ghazali (composed in Nishapur / Tus)',
    ),
    (
      'ibn-rushd/tahafut-al-tahafut',
      'mediterranean/al-andalus',
      'SEP Ibn Rushd (composed in Cordoba)',
    ),
    ('ibn-rushd/fasl-al-maqal', 'mediterranean/al-andalus', 'SEP Ibn Rushd (composed in Cordoba)'),
    (
      'suhrawardi/hikmat-al-ishraq',
      'west-asia/levant',
      'SEP Suhrawardi (completed in Aleppo, 1186)',
    ),
    (
      'mulla-sadra/al-asfar-al-arbaa',
      'west-asia/iran',
      'SEP Mulla Sadra (composed in Kahak / Shiraz)',
    ),
    ('ibn-arabi/fusus-al-hikam', 'west-asia/levant', 'SEP Ibn Arabi (composed in Damascus, 1229)'),
    (
      'saadia-gaon/kitab-al-amanat-wa-l-itiqadat',
      'west-asia/iraq',
      'SEP Saadya (composed in Sura, Babylonia, 933)',
    ),
    (
      'bahya-ibn-paquda/duties-of-the-heart',
      'mediterranean/al-andalus',
      'Composed in Zaragoza, al-Andalus',
    ),
    (
      'judah-halevi/kuzari',
      'mediterranean/al-andalus',
      'SEP Judah Halevi (completed in al-Andalus, c. 1140)',
    ),
    (
      'maimonides/guide-for-the-perplexed',
      'mediterranean/egypt',
      'SEP Maimonides (composed in Fustat, Cairo)',
    ),
    (
      'maimonides/mishneh-torah',
      'mediterranean/egypt',
      'SEP Maimonides (composed in Fustat, Cairo)',
    ),
    (
      'anselm-of-canterbury/proslogion',
      'europe/france',
      'SEP Anselm (composed at Abbey of Bec, Normandy)',
    ),
    (
      'thomas-aquinas/summa-theologiae',
      'mediterranean/italy',
      'SEP Aquinas (begun in Rome, continued in Paris/Naples)',
    ),
    (
      'thomas-aquinas/summa-contra-gentiles',
      'mediterranean/italy',
      'SEP Aquinas (composed in Paris and Orvieto/Italy)',
    ),
    (
      'thomas-aquinas/de-ente-et-essentia',
      'europe/france',
      'SEP Aquinas (composed in Paris, c. 1252–1256)',
    ),
    (
      'bonaventure/itinerarium-mentis-in-deum',
      'mediterranean/italy',
      'SEP Bonaventure (composed at Mount La Verna, 1259)',
    ),
    ('patanjali/yogasutra', 'south-asia/india', 'SEP Yoga (classical India)'),
    (
      'asvaghosa/buddhacarita',
      'south-asia/india',
      'Buddhacarita colophon (Saketa, northern India)',
    ),
    (
      'descartes/meditationes',
      'europe/netherlands',
      'SEP Descartes (composed in the Dutch Republic, 1641)',
    ),
    (
      'spinoza/ethica',
      'europe/netherlands',
      'SEP Spinoza (composed in Rijnsburg / Voorburg / The Hague)',
    ),
    ('pascal/pensees', 'europe/france', 'SEP Pascal (composed in Paris / Port-Royal)'),
    (
      'thomas-hobbes/leviathan',
      'europe/france',
      'SEP Hobbes (composed in Paris, published London 1651)',
    ),
    (
      'john-locke/essay-concerning-human-understanding',
      'europe/britain',
      'SEP Locke (composed in England and Holland, published London 1689)',
    ),
    (
      'david-hume/treatise-of-human-nature',
      'europe/france',
      'SEP Hume (composed in La Fleche, France, published London 1739)',
    ),
    (
      'rousseau/social-contract',
      'europe/france',
      'SEP Rousseau (composed in Montmorency, published Amsterdam 1762)',
    ),
    (
      'kant/kritik-der-reinen-vernunft',
      'europe/germany',
      'SEP Kant (composed in Konigsberg, 1781/1787)',
    ),
    ('hegel/phaenomenologie-des-geistes', 'europe/germany', 'SEP Hegel (completed in Jena, 1807)'),
    (
      'schopenhauer/world-as-will-and-representation',
      'europe/germany',
      'SEP Schopenhauer (composed in Dresden, 1818)',
    ),
    (
      'kierkegaard/fear-and-trembling',
      'europe/denmark',
      'SEP Kierkegaard (published in Copenhagen, 1843)',
    ),
    (
      'nietzsche/genealogy-of-morality',
      'europe/germany',
      'SEP Nietzsche (composed in Sils Maria / published Leipzig 1887)',
    ),
  ])
    _claim(work, CatalogueFacetDimension.region, region, evidence),
]);

/// Independently reviewed author-level historical region claims, keyed strictly
/// to canonical `author:` IDs with explicit provenance (never inferred from
/// edition language or collection; `CAT-02` / `CAT-04`).
final catalogueAuthorRegionClaims = List<CatalogueFacetClaim>.unmodifiable([
  for (final (author, region, evidence) in const [
    ('aristotle', 'mediterranean/greece', 'SEP Aristotle (Stagira / Athens)'),
    ('plato', 'mediterranean/greece', 'SEP Plato (Athens)'),
    ('epictetus', 'mediterranean/greece', 'SEP Epictetus (Hierapolis / Rome / Nicopolis)'),
    ('cicero', 'mediterranean/italy', 'SEP Cicero (Arpinum / Rome)'),
    ('marcus-aurelius', 'mediterranean/italy', 'SEP Marcus Aurelius (Rome)'),
    ('boethius', 'mediterranean/italy', 'SEP Boethius (Rome / Pavia)'),
    ('origen', 'mediterranean/egypt', 'SEP Origen (Alexandria / Caesarea Maritima)'),
    ('augustine', 'mediterranean/north-africa', 'SEP Augustine (Thagaste / Hippo Regius)'),
    ('al-farabi', 'west-asia/iraq', 'SEP al-Farabi (Baghdad / Damascus)'),
    ('ibn-sina', 'west-asia/iran', 'SEP Ibn Sina (Bukhara / Hamadan / Isfahan)'),
    ('al-ghazali', 'west-asia/iran', 'SEP al-Ghazali (Tus / Nishapur / Baghdad)'),
    ('ibn-rushd', 'mediterranean/al-andalus', 'SEP Ibn Rushd (Cordoba / Marrakesh)'),
    ('ibn-bajja', 'mediterranean/al-andalus', 'SEP Ibn Bajja (Saragossa / Fez)'),
    ('suhrawardi', 'west-asia/levant', 'SEP Suhrawardi (Suhraward / Aleppo)'),
    ('mulla-sadra', 'west-asia/iran', 'SEP Mulla Sadra (Shiraz / Qom)'),
    ('ibn-arabi', 'mediterranean/al-andalus', 'SEP Ibn Arabi (Murcia / Damascus)'),
    ('saadia-gaon', 'west-asia/iraq', 'SEP Saadya (Fayyum / Sura)'),
    ('bahya-ibn-paquda', 'mediterranean/al-andalus', 'Zaragoza, al-Andalus'),
    ('judah-halevi', 'mediterranean/al-andalus', 'SEP Judah Halevi (Tudela / al-Andalus)'),
    ('maimonides', 'mediterranean/egypt', 'SEP Maimonides (Cordoba / Fustat)'),
    ('gersonides', 'europe/france', 'SEP Gersonides (Orange / Avignon, Provence)'),
    ('hasdai-crescas', 'mediterranean/al-andalus', 'SEP Crescas (Barcelona / Saragossa)'),
    ('anselm-of-canterbury', 'mediterranean/italy', 'SEP Anselm (Aosta / Bec / Canterbury)'),
    ('thomas-aquinas', 'mediterranean/italy', 'SEP Aquinas (Roccasecca / Paris / Naples)'),
    ('bonaventure', 'mediterranean/italy', 'SEP Bonaventure (Bagnoregio / Paris)'),
    ('meister-eckhart', 'europe/germany', 'SEP Meister Eckhart (Thuringia / Paris / Cologne)'),
    ('nicholas-of-cusa', 'europe/germany', 'SEP Cusanus (Kues / Brixen / Rome)'),
    ('francisco-suarez', 'mediterranean/al-andalus', 'SEP Suarez (Granada / Salamanca / Coimbra)'),
    ('martin-luther', 'europe/germany', 'SEP Luther (Eisleben / Wittenberg)'),
    ('patanjali', 'south-asia/india', 'SEP Yoga (Classical India)'),
    ('asvaghosa', 'south-asia/india', 'Saketa, Northern India'),
    ('descartes', 'europe/france', 'SEP Descartes (La Haye / Dutch Republic)'),
    ('spinoza', 'europe/netherlands', 'SEP Spinoza (Amsterdam / The Hague)'),
    ('pascal', 'europe/france', 'SEP Pascal (Clermont / Paris)'),
    ('thomas-hobbes', 'europe/britain', 'SEP Hobbes (Malmesbury / London)'),
    ('john-locke', 'europe/britain', 'SEP Locke (Wrington / Oxford / London)'),
    ('david-hume', 'europe/britain', 'SEP Hume (Edinburgh)'),
    ('rousseau', 'europe/france', 'SEP Rousseau (Geneva / France)'),
    ('kant', 'europe/germany', 'SEP Kant (Konigsberg)'),
    ('hegel', 'europe/germany', 'SEP Hegel (Stuttgart / Jena / Berlin)'),
    ('schopenhauer', 'europe/germany', 'SEP Schopenhauer (Danzig / Frankfurt)'),
    ('kierkegaard', 'europe/denmark', 'SEP Kierkegaard (Copenhagen)'),
    ('nietzsche', 'europe/germany', 'SEP Nietzsche (Rocken / Basel)'),
  ])
    CatalogueFacetClaim(
      dimension: CatalogueFacetDimension.region,
      scope: CatalogueFacetScope.author,
      targetId: 'author:$author',
      path: region,
      source: evidence,
      sourceRevision: 'pilot-v3',
      licence: Licence.parse('LicenseRef-Public-Domain'),
    ),
]);

CatalogueFacetClaim _claim(
  String work,
  CatalogueFacetDimension dimension,
  String path,
  String evidence, {
  bool primary = false,
}) => CatalogueFacetClaim(
  dimension: dimension,
  scope: CatalogueFacetScope.work,
  targetId: 'work:$work',
  path: path,
  source: evidence,
  sourceRevision: 'pilot-v3',
  licence: Licence.parse('LicenseRef-Public-Domain'),
  primary: primary,
);

/// Match only an explicitly reviewed canonical work, rather than a coincidental
/// fallback slug. No claims are attached to a merely similar title.
class CataloguePilotIndex {
  CataloguePilotIndex({required bool forStore})
    : _index = CatalogueFacetIndex(cataloguePilotClaims, forStore: forStore);

  final CatalogueFacetIndex _index;
  final _authors = <String, ScholarlyAuthorRecord?>{};
  final _works = <(String, String), List<CatalogueFacetClaim>>{};

  List<CatalogueFacetClaim> claimsFor(PackInfo info) {
    final raw = info.author ?? '';
    if (isAmbiguousShortAuthorName(raw)) return const [];
    final author =
        _authors.putIfAbsent(
          authorGroupOf(info),
          () => lookupScholarlyAuthor(authorGroupOf(info)),
        ) ??
        _authors.putIfAbsent(raw, () => lookupScholarlyAuthor(raw));
    if (author == null) return const [];
    // Only work-scoped claims are cached by work title. A title alone cannot
    // match a reviewed work by a different or unidentified author.
    return _works.putIfAbsent((author.id, info.title), () {
      final identity = ScholarlyIdentity.fromPackInfo(info);
      if (identity.authorRecord?.id != author.id || identity.workRecord?.authorId != author.id) {
        return const [];
      }
      return List.unmodifiable(_index.claimsFor(identity));
    });
  }
}
