import 'catalogue_chronology.dart';
import 'licence.dart';
import 'pack.dart';
import 'scholarly_identity.dart';
import 'work_identity.dart';

const _birth = HistoricalDateKind.birth;
const _death = HistoricalDateKind.death;
const _activity = HistoricalDateKind.floruit;
const _exact = HistoricalDatePrecision.exactYear;
const _approx = HistoricalDatePrecision.approximate;
const _range = HistoricalDatePrecision.range;
const _ce = HistoricalDateEra.ce;
const _bce = HistoricalDateEra.bce;

/// Small independently reviewed pilot of bare biographical year facts, not
/// copied encyclopedia text. Date claims and text-edition rights are separate.
/// Disagreement is retained as separate assertions. No dates are parsed from
/// the existing floruit labels. See docs/CATALOGUE_CHRONOLOGY.md for review.
final cataloguePilotDateClaims = List<AuthorDateClaim>.unmodifiable([
  for (final (author, source, revision, dates) in const [
    (
      'ibn-tufayl',
      'https://plato.stanford.edu/archives/Win2023/entries/arabic-islamic-mysticism/',
      'winter 2023 archive',
      [
        (_birth, _approx, _ce, 1105, 1105, 'c. 1105 CE'),
        (_death, _exact, _ce, 1185, 1185, '1185 CE'),
      ],
    ),
    (
      'ibn-khaldun',
      'https://en.wikisource.org/wiki/1911_Encyclop%C3%A6dia_Britannica%2FIbn_Khald%C5%ABn',
      '1911 edition',
      [(_birth, _exact, _ce, 1332, 1332, '1332 CE'), (_death, _exact, _ce, 1406, 1406, '1406 CE')],
    ),
    (
      'bar-hebraeus',
      'https://ismi.mpiwg-berlin.mpg.de/biography/Barhebraeus_BEA.htm',
      'consulted 2027-01-01',
      [
        (_birth, _range, _ce, 1225, 1226, '1225–1226 CE'),
        (_death, _exact, _ce, 1286, 1286, '1286 CE'),
      ],
    ),
    (
      'al-biruni',
      'https://mathshistory.st-andrews.ac.uk/Biographies/Al-Biruni/',
      'consulted 2027-01-01',
      [(_birth, _exact, _ce, 973, 973, '973 CE'), (_death, _exact, _ce, 1048, 1048, '1048 CE')],
    ),
    (
      'rashi',
      'https://www.jewishencyclopedia.com/articles/12585-rashi-solomon-bar-isaac',
      '1901–1906 edition',
      [(_birth, _exact, _ce, 1040, 1040, '1040 CE'), (_death, _exact, _ce, 1105, 1105, '1105 CE')],
    ),
    (
      'galen',
      'https://plato.stanford.edu/archives/fall2016/entries/galen/',
      'fall 2016 archive',
      [(_birth, _exact, _ce, 129, 129, '129 CE'), (_death, _approx, _ce, 200, 200, 'c. 200 CE')],
    ),
    (
      'galen',
      'https://www.cambridge.org/core/series/cambridge-companions-to-philosophy/36AD72026D6890A5E991E647F70B2937?pageNum=4',
      'Cambridge Companion to Galen (2008)',
      [(_death, _approx, _ce, 216, 216, 'c. 216 CE (alternative)')],
    ),
    (
      'bede',
      'https://doi.org/10.1093/9780197858233.003.0226',
      '2026-07-07',
      [(_birth, _range, _ce, 672, 673, '672–673 CE'), (_death, _exact, _ce, 735, 735, '735 CE')],
    ),
    (
      'aristotle',
      'https://plato.stanford.edu/entries/aristotle/',
      '2020-08-25',
      [(_birth, _exact, _bce, 384, 384, '384 BCE'), (_death, _exact, _bce, 322, 322, '322 BCE')],
    ),
    (
      'plato',
      'https://doi.org/10.1093/obo/9780195389661-0006',
      '2020-04-22',
      [
        (_birth, _approx, _bce, 428, 427, 'c. 428–427 BCE'),
        (_death, _approx, _bce, 348, 347, 'c. 348–347 BCE'),
      ],
    ),
    (
      'augustine',
      'https://plato.stanford.edu/archives/win2020/entries/augustine/',
      'winter 2020 archive',
      [(_birth, _exact, _ce, 354, 354, '354 CE'), (_death, _exact, _ce, 430, 430, '430 CE')],
    ),
    (
      'augustine',
      'https://plato.stanford.edu/archives/sum2015/entries/time-experience/',
      'summer 2015 archive',
      [(_activity, _exact, _ce, 395, 395, '395 CE (bishop of Hippo)')],
    ),
    (
      'maimonides',
      'https://plato.stanford.edu/entries/maimonides-islamic/',
      'consulted 2026-12-31',
      [
        (_birth, _approx, _ce, 1135, 1135, '1135 CE (alternative birth year)'),
        (_birth, _approx, _ce, 1138, 1138, '1138 CE (alternative birth year)'),
      ],
    ),
    (
      'maimonides',
      'https://plato.stanford.edu/entries/maimonides/',
      'consulted 2026-12-31',
      [
        (_death, _exact, _ce, 1204, 1204, '1204 CE'),
        (_activity, _exact, _ce, 1168, 1168, '1168 CE (Mishnah commentary completed)'),
      ],
    ),
    (
      'al-ghazali',
      'https://plato.stanford.edu/archives/spr2026/entries/al-ghazali/',
      'spring 2026 archive',
      [
        (_birth, _range, _ce, 1055, 1056, '1055–1056 CE (letters and autobiography)'),
        (_birth, _range, _ce, 1058, 1059, '1058–1059 CE (later historians)'),
        (_death, _exact, _ce, 1111, 1111, '1111 CE'),
        (_activity, _approx, _ce, 1095, 1095, 'c. 1095 CE (philosophical publications)'),
      ],
    ),
    (
      'ibn-sina',
      'https://plato.stanford.edu/archives/fall2023/entries/ibn-sina/',
      'fall 2023 archive',
      [
        (_birth, _approx, _ce, 964, 979, 'c. 970s CE; possibly as early as 964'),
        (_death, _exact, _ce, 1037, 1037, '1037 CE'),
      ],
    ),
    (
      'ibn-rushd',
      'https://plato.stanford.edu/archives/spr2026/entries/ibn-rushd/',
      'spring 2026 archive',
      [(_birth, _exact, _ce, 1126, 1126, '1126 CE'), (_death, _exact, _ce, 1198, 1198, '1198 CE')],
    ),
    (
      'thomas-aquinas',
      'https://plato.stanford.edu/entries/aquinas/',
      '2022-12-07',
      [
        (_birth, _approx, _ce, 1225, 1225, 'c. 1225 CE'),
        (_death, _exact, _ce, 1274, 1274, '1274 CE'),
        (_activity, _exact, _ce, 1272, 1272, '1272 CE (returned to Naples, continued writing)'),
      ],
    ),
    (
      'john-duns-scotus',
      'https://plato.stanford.edu/entries/duns-scotus/',
      '2025-12-15',
      [
        (_birth, _approx, _ce, 1263, 1264, 'c. 1263–1264 CE (reassessment)'),
        (_birth, _approx, _ce, 1265, 1266, 'c. 1265–1266 CE (traditional dating)'),
        (_death, _exact, _ce, 1308, 1308, '1308 CE'),
      ],
    ),
    (
      'al-farabi',
      'https://plato.stanford.edu/entries/al-farabi/',
      '2024-05-14',
      [
        (_birth, _approx, _ce, 870, 870, 'c. 870 CE (AH 257)'),
        (_activity, _exact, _ce, 943, 943, '943 CE (AH 331; moved to Damascus)'),
        (_death, _range, _ce, 950, 951, '950–951 CE (AH 339; Dec 950 or Jan 951)'),
      ],
    ),
    (
      'bonaventure',
      'https://plato.stanford.edu/entries/bonaventure/',
      '2023-08-16',
      [
        (_birth, _approx, _ce, 1221, 1221, 'c. 1221 CE'),
        (_death, _exact, _ce, 1274, 1274, '1274 CE'),
      ],
    ),
    (
      'bonaventure',
      'https://plato.stanford.edu/archives/win2020/entries/bonaventure/',
      'winter 2020 archive',
      [(_birth, _approx, _ce, 1217, 1217, 'c. 1217 CE (earlier scholarship)')],
    ),
    (
      'william-of-ockham',
      'https://plato.stanford.edu/entries/ockham/',
      '2024-09-11',
      [
        (_birth, _approx, _ce, 1287, 1288, 'c. 1287–1288 CE (late 1287 or early 1288)'),
        (_activity, _range, _ce, 1317, 1318, '1317–1318 CE (Sentences lectures at Oxford)'),
        (_death, _exact, _ce, 1347, 1347, '1347 CE'),
      ],
    ),
    (
      'saadia-gaon',
      'https://plato.stanford.edu/entries/saadya/',
      '2026-11-12',
      [
        (_birth, _approx, _ce, 882, 882, 'c. 882 CE'),
        (_activity, _exact, _ce, 928, 928, '928 CE (appointed Gaon of Sura)'),
        (_activity, _exact, _ce, 933, 933, '933 CE (Book of Beliefs and Opinions)'),
        (_death, _exact, _ce, 942, 942, '942 CE'),
      ],
    ),
    (
      'judah-halevi',
      'https://plato.stanford.edu/entries/halevi/',
      '2026-07-30',
      [
        (_birth, _approx, _ce, 1070, 1085, 'c. 1070–1085 CE (circumstantial estimate)'),
        (
          _activity,
          _range,
          _ce,
          1138,
          1140,
          '1138–1140 CE (Kuzari / departure for Land of Israel)',
        ),
        (_death, _exact, _ce, 1141, 1141, '1141 CE'),
      ],
    ),
    (
      'shankara',
      'https://plato.stanford.edu/entries/shankara/',
      '2021-10-04',
      [
        (_activity, _range, _ce, 700, 750, '700–750 CE (Nakamura 1983)'),
        (_activity, _range, _ce, 788, 820, '788–820 CE (earlier scholarship)'),
      ],
    ),
    (
      'al-kindi',
      'https://plato.stanford.edu/entries/al-kindi/',
      '2024-04-25',
      [
        (_birth, _approx, _ce, 800, 800, 'c. 800 CE'),
        (_death, _approx, _ce, 870, 870, 'c. 870 CE'),
      ],
    ),
    (
      'boethius',
      'https://plato.stanford.edu/entries/boethius/',
      '2026-10-14',
      [
        (_birth, _approx, _ce, 475, 477, 'c. 475–477 CE'),
        (_death, _approx, _ce, 526, 526, 'c. 526 CE (526? CE)'),
      ],
    ),
    (
      'anselm-of-canterbury',
      'https://plato.stanford.edu/entries/anselm/',
      '2023-07-16',
      [
        (_birth, _exact, _ce, 1033, 1033, '1033 CE'),
        (_activity, _range, _ce, 1077, 1078, '1077–1078 CE (Proslogion)'),
        (_death, _exact, _ce, 1109, 1109, '1109 CE'),
      ],
    ),
    (
      'peter-abelard',
      'https://plato.stanford.edu/entries/abelard/',
      '2026-07-31',
      [(_birth, _exact, _ce, 1079, 1079, '1079 CE'), (_death, _exact, _ce, 1142, 1142, '1142 CE')],
    ),
    (
      'albert-the-great',
      'https://plato.stanford.edu/entries/albert-great/',
      '2025-11-30',
      [
        (_birth, _approx, _ce, 1200, 1200, 'c. 1200 CE'),
        (_activity, _range, _ce, 1260, 1262, '1260–1262 CE (Bishop of Regensburg)'),
        (_death, _exact, _ce, 1280, 1280, '1280 CE'),
      ],
    ),
    (
      'descartes',
      'https://plato.stanford.edu/entries/descartes-works/',
      '2023-03-01',
      [
        (_birth, _exact, _ce, 1596, 1596, '1596 CE'),
        (_activity, _exact, _ce, 1641, 1641, '1641 CE (Meditations on First Philosophy)'),
        (_death, _exact, _ce, 1650, 1650, '1650 CE'),
      ],
    ),
    (
      'spinoza',
      'https://plato.stanford.edu/entries/spinoza/',
      '2023-11-08',
      [
        (_birth, _exact, _ce, 1632, 1632, '1632 CE'),
        (_activity, _exact, _ce, 1670, 1670, '1670 CE (Theological-Political Treatise)'),
        (_death, _exact, _ce, 1677, 1677, '1677 CE'),
      ],
    ),
    (
      'kant',
      'https://plato.stanford.edu/entries/kant/',
      '2024-07-31',
      [
        (_birth, _exact, _ce, 1724, 1724, '1724 CE'),
        (_activity, _exact, _ce, 1781, 1781, '1781 CE (Critique of Pure Reason, A edition)'),
        (_death, _exact, _ce, 1804, 1804, '1804 CE'),
      ],
    ),
    (
      'cicero',
      'https://plato.stanford.edu/entries/cicero/',
      '2022-01-14',
      [
        (_birth, _exact, _bce, 106, 106, '106 BCE'),
        (_activity, _exact, _bce, 63, 63, '63 BCE (consulship)'),
        (_activity, _range, _bce, 45, 44, '45–44 BCE (late philosophical works)'),
        (_death, _exact, _bce, 43, 43, '43 BCE'),
      ],
    ),
    (
      'seneca',
      'https://plato.stanford.edu/entries/seneca/',
      '2024-02-13',
      [
        (_birth, _approx, _bce, 1, 1, 'c. 1 BCE'),
        (_activity, _range, _ce, 62, 65, '62–65 CE (Moral Letters and Natural Questions)'),
        (_death, _exact, _ce, 65, 65, '65 CE'),
      ],
    ),
    (
      'epictetus',
      'https://plato.stanford.edu/entries/epictetus/',
      '2025-07-16',
      [
        (_birth, _approx, _ce, 50, 59, 'c. 50s CE'),
        (_activity, _approx, _ce, 108, 108, 'c. 108 CE (Discourses at Nicopolis, Millar dating)'),
        (_death, _approx, _ce, 135, 135, 'c. 135 CE'),
      ],
    ),
    (
      'marcus-aurelius',
      'https://plato.stanford.edu/entries/marcus-aurelius/',
      '2025-03-31',
      [
        (_birth, _exact, _ce, 121, 121, '121 CE'),
        (_activity, _range, _ce, 161, 180, '161–180 CE (Roman emperor)'),
        (_death, _exact, _ce, 180, 180, '180 CE'),
      ],
    ),
    (
      'plotinus',
      'https://plato.stanford.edu/entries/plotinus/',
      '2024-09-25',
      [
        (_birth, _approx, _ce, 204, 204, 'c. 204 CE (inferred from Porphyry)'),
        (_activity, _range, _ce, 244, 270, '244–270 CE (teaching in Rome)'),
        (_death, _exact, _ce, 270, 270, '270 CE'),
      ],
    ),
    (
      'proclus',
      'https://plato.stanford.edu/entries/proclus/',
      '2026-10-02',
      [
        (_birth, _exact, _ce, 412, 412, '412 CE'),
        (_activity, _range, _ce, 437, 485, '437–485 CE (head of the Athenian Platonic school)'),
        (_death, _exact, _ce, 485, 485, '485 CE'),
      ],
    ),
    (
      'solomon-ibn-gabirol',
      'https://plato.stanford.edu/entries/ibn-gabirol/',
      '2010-09-23',
      [
        (_birth, _range, _ce, 1021, 1022, '1021–1022 CE (standard dating)'),
        (_birth, _approx, _ce, 1026, 1026, '1026 CE (Guttmann proposal)'),
        (_death, _range, _ce, 1057, 1058, '1057–1058 CE (most likely)'),
        (_death, _approx, _ce, 1050, 1050, '1050 CE (Guttmann proposal)'),
        (_death, _range, _ce, 1054, 1058, '1054–1058 CE (Sirat proposal)'),
        (_death, _approx, _ce, 1070, 1070, '1070 CE (Joseph Ibn Zaddik report)'),
      ],
    ),
    (
      'francis-bacon',
      'https://plato.stanford.edu/entries/francis-bacon/',
      '2025-12-02',
      [
        (_birth, _exact, _ce, 1561, 1561, '1561 CE'),
        (_activity, _exact, _ce, 1620, 1620, '1620 CE (Instauratio magna / Novum organum)'),
        (_death, _exact, _ce, 1626, 1626, '1626 CE'),
      ],
    ),
    (
      'thomas-hobbes',
      'https://plato.stanford.edu/entries/hobbes/',
      '2025-03-01',
      [
        (_birth, _exact, _ce, 1588, 1588, '1588 CE'),
        (_activity, _exact, _ce, 1651, 1651, '1651 CE (Leviathan)'),
        (_death, _exact, _ce, 1679, 1679, '1679 CE'),
      ],
    ),
    (
      'john-locke',
      'https://plato.stanford.edu/entries/locke/',
      '2022-07-07',
      [
        (_birth, _exact, _ce, 1632, 1632, '1632 CE'),
        (_activity, _exact, _ce, 1689, 1689, '1689 CE (Essay Concerning Human Understanding)'),
        (_death, _exact, _ce, 1704, 1704, '1704 CE'),
      ],
    ),
    (
      'leibniz',
      'https://plato.stanford.edu/entries/leibniz/',
      '2013-07-24',
      [
        (_birth, _exact, _ce, 1646, 1646, '1646 CE'),
        (_activity, _exact, _ce, 1710, 1710, '1710 CE (Theodicy)'),
        (_death, _exact, _ce, 1716, 1716, '1716 CE'),
      ],
    ),
    (
      'george-berkeley',
      'https://plato.stanford.edu/entries/berkeley/',
      '2026-08-12',
      [
        (_birth, _exact, _ce, 1685, 1685, '1685 CE'),
        (_activity, _exact, _ce, 1710, 1710, '1710 CE (Principles of Human Knowledge)'),
        (_death, _exact, _ce, 1753, 1753, '1753 CE'),
      ],
    ),
    (
      'david-hume',
      'https://plato.stanford.edu/entries/hume/',
      '2026-06-16',
      [
        (_birth, _exact, _ce, 1711, 1711, '1711 CE'),
        (_activity, _range, _ce, 1739, 1740, '1739–1740 CE (Treatise of Human Nature)'),
        (_death, _exact, _ce, 1776, 1776, '1776 CE'),
      ],
    ),
    (
      'hegel',
      'https://plato.stanford.edu/entries/hegel/',
      '2025-09-19',
      [
        (_birth, _exact, _ce, 1770, 1770, '1770 CE'),
        (_activity, _exact, _ce, 1807, 1807, '1807 CE (Phenomenology of Spirit)'),
        (_death, _exact, _ce, 1831, 1831, '1831 CE'),
      ],
    ),
    (
      'origen',
      'https://plato.stanford.edu/entries/origen/',
      '2026-07-21',
      [
        (_birth, _approx, _ce, 185, 185, 'c. 185 CE'),
        (_activity, _exact, _ce, 216, 216, '216 CE (left Alexandria for Caesarea)'),
        (_death, _approx, _ce, 253, 253, 'c. 253 CE (Eusebius, reign of Gallus)'),
        (_death, _approx, _ce, 254, 254, '254 CE (alternative 70th-year dating)'),
      ],
    ),
    (
      'suhrawardi',
      'https://plato.stanford.edu/entries/suhrawardi/',
      '2019-03-29',
      [
        (_birth, _approx, _ce, 1154, 1154, 'c. 1154 CE'),
        (_activity, _exact, _ce, 1186, 1186, '1186 CE (Philosophy of Illumination)'),
        (_death, _range, _ce, 1191, 1192, '1191–1192 CE (executed in Aleppo)'),
      ],
    ),
    (
      'mulla-sadra',
      'https://plato.stanford.edu/entries/mulla-sadra/',
      '2019-02-05',
      [
        (_birth, _approx, _ce, 1571, 1572, 'c. 1571–1572 CE (979 AH)'),
        (_activity, _exact, _ce, 1628, 1628, '1628 CE (1038 AH; al-Asfār al-arbaʿa completed)'),
        (_death, _range, _ce, 1635, 1636, '1635–1636 CE (1045 AH; grandson and paratext evidence)'),
        (_death, _range, _ce, 1640, 1641, '1640–1641 CE (1050 AH; traditional dating)'),
      ],
    ),
    (
      'ibn-arabi',
      'https://plato.stanford.edu/entries/ibn-arabi/',
      '2025-12-05',
      [
        (_birth, _exact, _ce, 1165, 1165, '1165 CE'),
        (_activity, _exact, _ce, 1223, 1223, '1223 CE (settled in Damascus)'),
        (_death, _exact, _ce, 1240, 1240, '1240 CE'),
      ],
    ),
    (
      'erasmus',
      'https://plato.stanford.edu/entries/erasmus/',
      '2025-09-19',
      [
        (_birth, _exact, _ce, 1469, 1469, '1469 CE'),
        (_activity, _exact, _ce, 1516, 1516, '1516 CE (Greek New Testament)'),
        (_death, _exact, _ce, 1536, 1536, '1536 CE'),
      ],
    ),
    (
      'pascal',
      'https://plato.stanford.edu/entries/pascal/',
      '2015-06-22',
      [
        (_birth, _exact, _ce, 1623, 1623, '1623 CE'),
        (_activity, _range, _ce, 1656, 1657, '1656–1657 CE (Provincial Letters)'),
        (_death, _exact, _ce, 1662, 1662, '1662 CE'),
      ],
    ),
    (
      'malebranche',
      'https://plato.stanford.edu/entries/malebranche/',
      '2026-03-02',
      [
        (_birth, _exact, _ce, 1638, 1638, '1638 CE'),
        (_activity, _range, _ce, 1674, 1675, '1674–1675 CE (De la recherche de la vérité)'),
        (_death, _exact, _ce, 1715, 1715, '1715 CE'),
      ],
    ),
    (
      'montesquieu',
      'https://plato.stanford.edu/entries/montesquieu/',
      '2014-04-02',
      [
        (_birth, _exact, _ce, 1689, 1689, '1689 CE'),
        (_activity, _exact, _ce, 1748, 1748, '1748 CE (The Spirit of the Laws)'),
        (_death, _exact, _ce, 1755, 1755, '1755 CE'),
      ],
    ),
    (
      'rousseau',
      'https://plato.stanford.edu/entries/rousseau/',
      '2023-04-21',
      [
        (_birth, _exact, _ce, 1712, 1712, '1712 CE'),
        (_activity, _exact, _ce, 1762, 1762, '1762 CE (The Social Contract and Emile)'),
        (_death, _exact, _ce, 1778, 1778, '1778 CE'),
      ],
    ),
    (
      'fichte',
      'https://plato.stanford.edu/entries/johann-fichte/',
      '2022-02-18',
      [
        (_birth, _exact, _ce, 1762, 1762, '1762 CE'),
        (
          _activity,
          _range,
          _ce,
          1794,
          1795,
          '1794–1795 CE (Foundation of the Entire Wissenschaftslehre)',
        ),
        (_death, _exact, _ce, 1814, 1814, '1814 CE'),
      ],
    ),
    (
      'schelling',
      'https://plato.stanford.edu/entries/schelling/',
      '2023-02-09',
      [
        (_birth, _exact, _ce, 1775, 1775, '1775 CE'),
        (_activity, _exact, _ce, 1800, 1800, '1800 CE (System of Transcendental Idealism)'),
        (_death, _exact, _ce, 1854, 1854, '1854 CE'),
      ],
    ),
    (
      'schopenhauer',
      'https://plato.stanford.edu/entries/schopenhauer/',
      '2026-11-23',
      [
        (_birth, _exact, _ce, 1788, 1788, '1788 CE'),
        (_activity, _range, _ce, 1818, 1819, '1818–1819 CE (The World as Will and Representation)'),
        (_death, _exact, _ce, 1860, 1860, '1860 CE'),
      ],
    ),
    (
      'kierkegaard',
      'https://plato.stanford.edu/entries/kierkegaard/',
      '2023-05-22',
      [
        (_birth, _exact, _ce, 1813, 1813, '1813 CE'),
        (_activity, _exact, _ce, 1843, 1843, '1843 CE (Either/Or and Fear and Trembling)'),
        (_death, _exact, _ce, 1855, 1855, '1855 CE'),
      ],
    ),
    (
      'nietzsche',
      'https://plato.stanford.edu/entries/nietzsche/',
      '2026-06-25',
      [
        (_birth, _exact, _ce, 1844, 1844, '1844 CE'),
        (_activity, _exact, _ce, 1887, 1887, '1887 CE (On the Genealogy of Morality)'),
        (_death, _exact, _ce, 1900, 1900, '1900 CE'),
      ],
    ),
    (
      'gersonides',
      'https://plato.stanford.edu/entries/gersonides/',
      'consulted 2026-12-31',
      [
        (_birth, _exact, _ce, 1288, 1288, '1288 CE'),
        (_activity, _exact, _ce, 1329, 1329, '1329 CE (Sefer Milhamot ha-Shem completed)'),
        (_death, _exact, _ce, 1344, 1344, '1344 CE'),
      ],
    ),
    (
      'hasdai-crescas',
      'https://plato.stanford.edu/entries/crescas/',
      'consulted 2026-12-31',
      [
        (_birth, _approx, _ce, 1340, 1340, 'c. 1340 CE'),
        (_activity, _exact, _ce, 1410, 1410, '1410 CE (Or Adonai)'),
        (_death, _range, _ce, 1410, 1411, '1410–1411 CE'),
      ],
    ),
    (
      'meister-eckhart',
      'https://plato.stanford.edu/entries/meister-eckhart/',
      'consulted 2026-12-31',
      [
        (_birth, _approx, _ce, 1260, 1260, 'c. 1260 CE'),
        (_activity, _exact, _ce, 1302, 1302, '1302 CE (Master of Theology at Paris)'),
        (_death, _exact, _ce, 1328, 1328, '1328 CE'),
      ],
    ),
    (
      'nicholas-of-cusa',
      'https://plato.stanford.edu/entries/cusanus/',
      'consulted 2026-12-31',
      [
        (_birth, _exact, _ce, 1401, 1401, '1401 CE'),
        (_activity, _exact, _ce, 1440, 1440, '1440 CE (De docta ignorantia)'),
        (_death, _exact, _ce, 1464, 1464, '1464 CE'),
      ],
    ),
    (
      'porphyry',
      'https://plato.stanford.edu/entries/porphyry/',
      'consulted 2026-12-31',
      [
        (_birth, _approx, _ce, 234, 234, 'c. 234 CE'),
        (_activity, _exact, _ce, 263, 263, '263 CE (studied with Plotinus in Rome)'),
        (_death, _approx, _ce, 305, 305, 'c. 305 CE'),
      ],
    ),
    (
      'pseudo-dionysius',
      'https://plato.stanford.edu/entries/pseudo-dionysius-areopagite/',
      'consulted 2026-12-31',
      [(_activity, _range, _ce, 485, 528, 'late 5th–early 6th c. CE (Corpus Dionysiacum)')],
    ),
    (
      'nagarjuna',
      'https://plato.stanford.edu/entries/nagarjuna/',
      'consulted 2026-12-31',
      [(_activity, _range, _ce, 150, 250, 'c. 150–250 CE (Mulamadhyamakakarika)')],
    ),
    (
      'dharmakirti',
      'https://plato.stanford.edu/entries/dharmakiirti/',
      'consulted 2026-12-31',
      [(_activity, _range, _ce, 600, 660, 'c. 600–660 CE (Pramanavarttika)')],
    ),
    (
      'ibn-bajja',
      'https://plato.stanford.edu/entries/ibn-bajja/',
      'consulted 2026-12-31',
      [
        (_birth, _approx, _ce, 1085, 1085, 'c. 1085 CE (Saragossa)'),
        (_death, _exact, _ce, 1139, 1139, '1139 CE (Ramadan 533 AH)'),
      ],
    ),
    (
      'francisco-suarez',
      'https://plato.stanford.edu/entries/suarez/',
      'consulted 2026-12-31',
      [
        (_birth, _exact, _ce, 1548, 1548, '1548 CE'),
        (_activity, _exact, _ce, 1597, 1597, '1597 CE (Disputationes metaphysicae)'),
        (_death, _exact, _ce, 1617, 1617, '1617 CE'),
      ],
    ),
    (
      'martin-luther',
      'https://plato.stanford.edu/entries/luther/',
      'consulted 2026-12-31',
      [
        (_birth, _exact, _ce, 1483, 1483, '1483 CE'),
        (_activity, _exact, _ce, 1517, 1517, '1517 CE (Wittenberg theses)'),
        (_death, _exact, _ce, 1546, 1546, '1546 CE'),
      ],
    ),
  ])
    for (final (kind, precision, era, from, through, label) in dates)
      AuthorDateClaim(
        authorId: 'author:$author',
        kind: kind,
        precision: precision,
        originalLabel: label,
        source: source,
        sourceRevision: revision,
        licence: Licence.parse('LicenseRef-Public-Domain'),
        from: HistoricalYear(from, era),
        through: HistoricalYear(through, era),
      ),
]);

/// Resolve only reviewed author IDs, never a fallback slug or a bare ambiguous
/// name. Cache name lookups for the large catalogue and keep edition identity
/// separate from the author's event claims.
class CatalogueAuthorChronology {
  CatalogueAuthorChronology({required bool forStore})
    : index = CatalogueChronologyIndex([
        for (final author in canonicalScholarlyAuthors)
          for (final claim in author.dateClaims)
            if (claim.authorId == author.id) claim,
        ...cataloguePilotDateClaims,
      ], forStore: forStore);

  final CatalogueChronologyIndex index;
  final _names = <String, String?>{};
  final _editions = <String, String?>{};

  String? authorIdForName(String name) => _names.putIfAbsent(
    name,
    () => isAmbiguousShortAuthorName(name) ? null : lookupScholarlyAuthor(name)?.id,
  );

  String? authorIdFor(PackInfo info) => _editions.putIfAbsent(info.id, () {
    final raw = info.author ?? '';
    if (isAmbiguousShortAuthorName(raw)) return null;
    return authorIdForName(authorGroupOf(info)) ?? authorIdForName(raw);
  });

  List<AuthorDateClaim> claimsFor(String? authorId) => authorId == null
      ? const []
      : [for (final kind in HistoricalDateKind.values) ...index.claimsFor(authorId, kind)];
}
