// Made by tool/generate_works.py. Do not change by hand.

import 'alcorpus.g.dart' deferred as alcorpus;
import 'aphrodisias.g.dart' deferred as aphrodisias;
import 'arabic_vocalized.g.dart' deferred as arabic_vocalized;
import 'aristotle.g.dart' deferred as aristotle;
import 'ben_yehuda.g.dart' deferred as ben_yehuda;
import 'ben_yehuda_classics.g.dart' deferred as ben_yehuda_classics;
import 'ben_yehuda_pointed.g.dart' deferred as ben_yehuda_pointed;
import 'bible_commentaries.g.dart' deferred as bible_commentaries;
import 'bonaventure.g.dart' deferred as bonaventure;
import 'byzantine_nt.g.dart' deferred as byzantine_nt;
import 'camena.g.dart' deferred as camena;
import 'christian_commentaries.g.dart' deferred as christian_commentaries;
import 'christian_sermons.g.dart' deferred as christian_sermons;
import 'christian_theology.g.dart' deferred as christian_theology;
import 'church_fathers.g.dart' deferred as church_fathers;
import 'classical_history.g.dart' deferred as classical_history;
import 'coptic.g.dart' deferred as coptic;
import 'csel.g.dart' deferred as csel;
import 'dfhg.g.dart' deferred as dfhg;
import 'diorisis.g.dart' deferred as diorisis;
import 'early_modern_thought_1.g.dart' deferred as early_modern_thought_1;
import 'early_modern_thought_2.g.dart' deferred as early_modern_thought_2;
import 'early_modern_thought_3.g.dart' deferred as early_modern_thought_3;
import 'early_modern_thought_4.g.dart' deferred as early_modern_thought_4;
import 'early_writings.g.dart' deferred as early_writings;
import 'edcs.g.dart' deferred as edcs;
import 'editions.g.dart' deferred as editions;
import 'first1k.g.dart' deferred as first1k;
import 'german_thought.g.dart' deferred as german_thought;
import 'glaux.g.dart' deferred as glaux;
import 'greek_nt_editions.g.dart' deferred as greek_nt_editions;
import 'hadith.g.dart' deferred as hadith;
import 'hebrew_law.g.dart' deferred as hebrew_law;
import 'hebrew_mysticism.g.dart' deferred as hebrew_mysticism;
import 'hebrew_responsa.g.dart' deferred as hebrew_responsa;
import 'hebrew_thought.g.dart' deferred as hebrew_thought;
import 'historical_arabic_judaica.g.dart' deferred as historical_arabic_judaica;
import 'hq_arabic.g.dart' deferred as hq_arabic;
import 'hq_hebrew.g.dart' deferred as hq_hebrew;
import 'idealism_edition.g.dart' deferred as idealism_edition;
import 'isicily.g.dart' deferred as isicily;
import 'ittb.g.dart' deferred as ittb;
import 'lacus_curtius.g.dart' deferred as lacus_curtius;
import 'latin_library.g.dart' deferred as latin_library;
import 'medieval_ocr.g.dart' deferred as medieval_ocr;
import 'medieval_tei.g.dart' deferred as medieval_tei;
import 'medieval_tei_research.g.dart' deferred as medieval_tei_research;
import 'midrash.g.dart' deferred as midrash;
import 'migne_carolingian.g.dart' deferred as migne_carolingian;
import 'migne_councils.g.dart' deferred as migne_councils;
import 'migne_fathers.g.dart' deferred as migne_fathers;
import 'migne_latin.g.dart' deferred as migne_latin;
import 'migne_popes.g.dart' deferred as migne_popes;
import 'minor_tractates.g.dart' deferred as minor_tractates;
import 'mishnah_commentaries.g.dart' deferred as mishnah_commentaries;
import 'mishneh_torah.g.dart' deferred as mishneh_torah;
import 'openmgh.g.dart' deferred as openmgh;
import 'papyri.g.dart' deferred as papyri;
import 'patrologia_graeca.g.dart' deferred as patrologia_graeca;
import 'patrologia_graeca_migne.g.dart' deferred as patrologia_graeca_migne;
import 'patrologia_graeca_works.g.dart' deferred as patrologia_graeca_works;
import 'patrologia_latina.g.dart' deferred as patrologia_latina;
import 'patrologia_latina_migne.g.dart' deferred as patrologia_latina_migne;
import 'perseus_greek.g.dart' deferred as perseus_greek;
import 'perseus_latin.g.dart' deferred as perseus_latin;
import 'persian.g.dart' deferred as persian;
import 'philosophy_gutenberg.g.dart' deferred as philosophy_gutenberg;
import 'philosophy_translations.g.dart' deferred as philosophy_translations;
import 'plato.g.dart' deferred as plato;
import 'political_philosophy.g.dart' deferred as political_philosophy;
import 'public_domain.g.dart' deferred as public_domain;
import 'quran_studies.g.dart' deferred as quran_studies;
import 'salamanca.g.dart' deferred as salamanca;
import 'scta.g.dart' deferred as scta;
import 'sefaria.g.dart' deferred as sefaria;
import 'sefaria_classics.g.dart' deferred as sefaria_classics;
import 'sefaria_pointed.g.dart' deferred as sefaria_pointed;
import 'sefaria_vocalized.g.dart' deferred as sefaria_vocalized;
import 'syriac.g.dart' deferred as syriac;
import 'tafsir.g.dart' deferred as tafsir;
import 'talmud_commentaries.g.dart' deferred as talmud_commentaries;
import 'talmud_novellae.g.dart' deferred as talmud_novellae;
import 'targums.g.dart' deferred as targums;
import 'tosefta.g.dart' deferred as tosefta;
import 'ud.g.dart' deferred as ud;
import 'vetera_novis.g.dart' deferred as vetera_novis;
import 'vetera_novis_sa.g.dart' deferred as vetera_novis_sa;
import 'wikisource_french.g.dart' deferred as wikisource_french;
import 'wikisource_translations.g.dart' deferred as wikisource_translations;
import 'wroot_bonaventure.g.dart' deferred as wroot_bonaventure;
import 'yerushalmi_commentaries.g.dart' deferred as yerushalmi_commentaries;

/// The index of a collection, a work on each line, loaded on demand.
Future<String> rowsOf(String collection) async {
  switch (collection) {
    case 'arabic-vocalized':
      await arabic_vocalized.loadLibrary();
      return arabic_vocalized.rows;
    case 'tafsir':
      await tafsir.loadLibrary();
      return tafsir.rows;
    case 'quran-studies':
      await quran_studies.loadLibrary();
      return quran_studies.rows;
    case 'hq-arabic':
      await hq_arabic.loadLibrary();
      return hq_arabic.rows;
    case 'alcorpus':
      await alcorpus.loadLibrary();
      return alcorpus.rows;
    case 'hq-hebrew':
      await hq_hebrew.loadLibrary();
      return hq_hebrew.rows;
    case 'aristotle':
      await aristotle.loadLibrary();
      return aristotle.rows;
    case 'plato':
      await plato.loadLibrary();
      return plato.rows;
    case 'philosophy-translations':
      await philosophy_translations.loadLibrary();
      return philosophy_translations.rows;
    case 'political-philosophy':
      await political_philosophy.loadLibrary();
      return political_philosophy.rows;
    case 'german-thought':
      await german_thought.loadLibrary();
      return german_thought.rows;
    case 'early-modern-thought':
      await early_modern_thought_1.loadLibrary();
      await early_modern_thought_2.loadLibrary();
      await early_modern_thought_3.loadLibrary();
      await early_modern_thought_4.loadLibrary();
      return early_modern_thought_1.rows + early_modern_thought_2.rows + early_modern_thought_3.rows + early_modern_thought_4.rows;
    case 'camena':
      await camena.loadLibrary();
      return camena.rows;
    case 'aphrodisias':
      await aphrodisias.loadLibrary();
      return aphrodisias.rows;
    case 'ittb':
      await ittb.loadLibrary();
      return ittb.rows;
    case 'ud':
      await ud.loadLibrary();
      return ud.rows;
    case 'classical-history':
      await classical_history.loadLibrary();
      return classical_history.rows;
    case 'christian-commentaries':
      await christian_commentaries.loadLibrary();
      return christian_commentaries.rows;
    case 'christian-sermons':
      await christian_sermons.loadLibrary();
      return christian_sermons.rows;
    case 'christian-theology':
      await christian_theology.loadLibrary();
      return christian_theology.rows;
    case 'philosophy-gutenberg':
      await philosophy_gutenberg.loadLibrary();
      return philosophy_gutenberg.rows;
    case 'perseus-greek':
      await perseus_greek.loadLibrary();
      return perseus_greek.rows;
    case 'perseus-latin':
      await perseus_latin.loadLibrary();
      return perseus_latin.rows;
    case 'first1k':
      await first1k.loadLibrary();
      return first1k.rows;
    case 'glaux':
      await glaux.loadLibrary();
      return glaux.rows;
    case 'diorisis':
      await diorisis.loadLibrary();
      return diorisis.rows;
    case 'patrologia-graeca':
      await patrologia_graeca.loadLibrary();
      return patrologia_graeca.rows;
    case 'csel':
      await csel.loadLibrary();
      return csel.rows;
    case 'patrologia-latina':
      await patrologia_latina.loadLibrary();
      return patrologia_latina.rows;
    case 'migne-latin':
      await migne_latin.loadLibrary();
      return migne_latin.rows;
    case 'migne-fathers':
      await migne_fathers.loadLibrary();
      return migne_fathers.rows;
    case 'migne-carolingian':
      await migne_carolingian.loadLibrary();
      return migne_carolingian.rows;
    case 'migne-popes':
      await migne_popes.loadLibrary();
      return migne_popes.rows;
    case 'migne-councils':
      await migne_councils.loadLibrary();
      return migne_councils.rows;
    case 'patrologia-latina-migne':
      await patrologia_latina_migne.loadLibrary();
      return patrologia_latina_migne.rows;
    case 'patrologia-graeca-migne':
      await patrologia_graeca_migne.loadLibrary();
      return patrologia_graeca_migne.rows;
    case 'patrologia-graeca-works':
      await patrologia_graeca_works.loadLibrary();
      return patrologia_graeca_works.rows;
    case 'medieval-ocr':
      await medieval_ocr.loadLibrary();
      return medieval_ocr.rows;
    case 'medieval-tei':
      await medieval_tei.loadLibrary();
      return medieval_tei.rows;
    case 'medieval-tei-research':
      await medieval_tei_research.loadLibrary();
      return medieval_tei_research.rows;
    case 'historical-arabic-judaica':
      await historical_arabic_judaica.loadLibrary();
      return historical_arabic_judaica.rows;
    case 'openmgh':
      await openmgh.loadLibrary();
      return openmgh.rows;
    case 'salamanca':
      await salamanca.loadLibrary();
      return salamanca.rows;
    case 'vetera-novis':
      await vetera_novis.loadLibrary();
      return vetera_novis.rows;
    case 'vetera-novis-sa':
      await vetera_novis_sa.loadLibrary();
      return vetera_novis_sa.rows;
    case 'idealism-edition':
      await idealism_edition.loadLibrary();
      return idealism_edition.rows;
    case 'byzantine-nt':
      await byzantine_nt.loadLibrary();
      return byzantine_nt.rows;
    case 'ben-yehuda':
      await ben_yehuda.loadLibrary();
      return ben_yehuda.rows;
    case 'ben-yehuda-pointed':
      await ben_yehuda_pointed.loadLibrary();
      return ben_yehuda_pointed.rows;
    case 'ben-yehuda-classics':
      await ben_yehuda_classics.loadLibrary();
      return ben_yehuda_classics.rows;
    case 'greek-nt-editions':
      await greek_nt_editions.loadLibrary();
      return greek_nt_editions.rows;
    case 'tosefta':
      await tosefta.loadLibrary();
      return tosefta.rows;
    case 'sefaria-classics':
      await sefaria_classics.loadLibrary();
      return sefaria_classics.rows;
    case 'sefaria-vocalized':
      await sefaria_vocalized.loadLibrary();
      return sefaria_vocalized.rows;
    case 'midrash':
      await midrash.loadLibrary();
      return midrash.rows;
    case 'minor-tractates':
      await minor_tractates.loadLibrary();
      return minor_tractates.rows;
    case 'targums':
      await targums.loadLibrary();
      return targums.rows;
    case 'bible-commentaries':
      await bible_commentaries.loadLibrary();
      return bible_commentaries.rows;
    case 'sefaria-pointed':
      await sefaria_pointed.loadLibrary();
      return sefaria_pointed.rows;
    case 'talmud-commentaries':
      await talmud_commentaries.loadLibrary();
      return talmud_commentaries.rows;
    case 'talmud-novellae':
      await talmud_novellae.loadLibrary();
      return talmud_novellae.rows;
    case 'mishneh-torah':
      await mishneh_torah.loadLibrary();
      return mishneh_torah.rows;
    case 'hebrew-law':
      await hebrew_law.loadLibrary();
      return hebrew_law.rows;
    case 'hebrew-responsa':
      await hebrew_responsa.loadLibrary();
      return hebrew_responsa.rows;
    case 'hebrew-thought':
      await hebrew_thought.loadLibrary();
      return hebrew_thought.rows;
    case 'hebrew-mysticism':
      await hebrew_mysticism.loadLibrary();
      return hebrew_mysticism.rows;
    case 'mishnah-commentaries':
      await mishnah_commentaries.loadLibrary();
      return mishnah_commentaries.rows;
    case 'yerushalmi-commentaries':
      await yerushalmi_commentaries.loadLibrary();
      return yerushalmi_commentaries.rows;
    case 'hadith':
      await hadith.loadLibrary();
      return hadith.rows;
    case 'editions':
      await editions.loadLibrary();
      return editions.rows;
    case 'dfhg':
      await dfhg.loadLibrary();
      return dfhg.rows;
    case 'lacus-curtius':
      await lacus_curtius.loadLibrary();
      return lacus_curtius.rows;
    case 'latin-library':
      await latin_library.loadLibrary();
      return latin_library.rows;
    case 'papyri':
      await papyri.loadLibrary();
      return papyri.rows;
    case 'persian':
      await persian.loadLibrary();
      return persian.rows;
    case 'church-fathers':
      await church_fathers.loadLibrary();
      return church_fathers.rows;
    case 'early-writings':
      await early_writings.loadLibrary();
      return early_writings.rows;
    case 'wikisource-translations':
      await wikisource_translations.loadLibrary();
      return wikisource_translations.rows;
    case 'wikisource-french':
      await wikisource_french.loadLibrary();
      return wikisource_french.rows;
    case 'isicily':
      await isicily.loadLibrary();
      return isicily.rows;
    case 'edcs':
      await edcs.loadLibrary();
      return edcs.rows;
    case 'syriac':
      await syriac.loadLibrary();
      return syriac.rows;
    case 'coptic':
      await coptic.loadLibrary();
      return coptic.rows;
    case 'sefaria':
      await sefaria.loadLibrary();
      return sefaria.rows;
    case 'bonaventure':
      await bonaventure.loadLibrary();
      return bonaventure.rows;
    case 'wroot-bonaventure':
      await wroot_bonaventure.loadLibrary();
      return wroot_bonaventure.rows;
    case 'public-domain':
      await public_domain.loadLibrary();
      return public_domain.rows;
    case 'scta':
      await scta.loadLibrary();
      return scta.rows;
    default:
      return '';
  }
}
