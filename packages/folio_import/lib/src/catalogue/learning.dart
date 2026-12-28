part of '../catalogue.dart';

// Optional, separately licensed reading witnesses. Raw upstream files were
// independently checked at the immutable HF revision, not vendored in the app.
const _gltpRevision = '66a42196eb9a4911fad56a3f22ddbbc9df1e4715';

enum _GltpFormat { referenceText, spacedReferenceText, vocabulary }

/// Keep compound forms, inflection information and homographs as printed.
/// A physical Markdown line number identifies each row even if a form repeats.
void _gltpVocabulary(PackBuilder pack, List<String> lines) {
  for (final (index, line) in lines.indexed) {
    final cells = line.split('|').map((cell) => cell.trim()).toList();
    if (cells.length != 4 || cells.first.isNotEmpty || cells.last.isNotEmpty || cells[1].isEmpty) {
      throw FormatException('Invalid GLTP vocabulary row at line ${index + 1}');
    }
    final headword = cells[1], gloss = cells[2];
    if (index == 0) {
      if (headword != 'Greek' || gloss != 'English') {
        throw const FormatException('Unexpected GLTP vocabulary header');
      }
      continue;
    }
    if (index == 1) {
      final separator = RegExp(r'^:-+$');
      if (!separator.hasMatch(headword) || !separator.hasMatch(gloss)) {
        throw const FormatException('Unexpected GLTP vocabulary separator');
      }
      continue;
    }
    pack.passage('L${index + 1}');
    pack.token(
      headword,
      after: '',
      layers: {'lemma': headword, if (gloss.isNotEmpty) 'gloss': gloss},
    );
  }
}

typedef _GltpFile = ({String name, int bytes, int rows, String digest});

CatalogueEntry _gltpEntry({
  required String id,
  required String title,
  required String author,
  required String edition,
  String? translator,
  String language = 'grc',
  String? revision = _gltpRevision,
  _GltpFormat format = _GltpFormat.referenceText,
  int? passages,
  required String credit,
  required String upstream,
  required String note,
  required List<_GltpFile> files,
}) {
  // A new witness can use its verified source commit before HF readback.
  // Never construct a floating HF URL from main.
  final pin = revision ?? Uri.parse(upstream).pathSegments.last;
  final directory = format == _GltpFormat.spacedReferenceText ? 'src' : 'text';
  final url = revision == null
      ? '${upstream.replaceFirst('github.com/', 'raw.githubusercontent.com/').replaceFirst('/tree/', '/')}/$directory'
      : 'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
            '$pin/learning/tier-b/gltp/$id';
  final vocabulary = format == _GltpFormat.vocabulary;
  final expectedPassages = passages ?? files.fold<int>(0, (total, file) => total + file.rows);
  return CatalogueEntry(
    files.fold(0, (total, file) => total + file.bytes) / 1000000,
    () => PackInfo(
      id: id,
      title: title,
      author: author,
      edition: edition,
      translator: translator,
      language: language,
      references: vocabulary ? 'lexicon' : 'plain',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution: '$credit, CC BY-SA 4.0',
      source: revision == null ? upstream : '$url/source.json',
      revision: pin,
      notes: [
        note,
        'Tier B: optional share-alike download; excluded from store builds.',
        if (vocabulary)
          'References are physical source lines. The lemma is the entire Greek entry and the gloss is the supplied English cell.'
        else ...[
          'Repeated source references receive a stable ~2, ~3 suffix in file and line order.',
          'Readings may include headings, editorial apparatus and other languages. No independent lexical annotations.',
        ],
        'Source: $upstream',
        'Licence: https://creativecommons.org/licenses/by-sa/4.0/',
      ],
    ),
    (info, fetch) async {
      final pack = PackBuilder(info);
      for (final file in files) {
        final bytes = await fetch.bytes(Uri.parse('$url/${file.name}'));
        if (bytes.length != file.bytes || sha256.convert(bytes).toString() != file.digest) {
          throw FormatException('Unverified GLTP source: ${file.name}');
        }
        final lines = const LineSplitter().convert(utf8.decode(bytes));
        if (lines.length != file.rows) {
          throw FormatException('Incomplete GLTP source: ${file.name}');
        }
        if (vocabulary) {
          _gltpVocabulary(pack, lines);
          continue;
        }
        for (final line in lines) {
          if (line.isEmpty && format == _GltpFormat.spacedReferenceText) continue;
          final split = line.indexOf(' ');
          if (split <= 0 || split == line.length - 1) {
            throw FormatException('Invalid GLTP ref/text row: ${file.name}');
          }
          addPassage(pack, line.substring(0, split), line.substring(split + 1));
        }
      }
      if (pack.passageCount != expectedPassages) {
        throw const FormatException('Incomplete GLTP edition');
      }
      return ImportResult(pack);
    },
  );
}

final _learningGltp = [
  _gltpEntry(
    id: 'chambers-greek-war-1906',
    title: 'The Greek War of Independence (1821–1827)',
    author: 'Charles Douglas Chambers',
    edition: 'London, Swan Sonnenschein, 1906; GLTP corrected OCR',
    credit: 'Seumas Macdonald and Sarah M. Stephens',
    upstream:
        'https://github.com/greek-learner-texts/ChambersGreekWar/tree/0f313be723b1c685eb2bf7f8e3ae24e62fad287e',
    note:
        'Author 1867–1921; first review complete, not gold annotation. Main reading including chapter headings; no notes or vocabulary.',
    files: const [
      (
        name: 'chambers_w_headers.txt',
        bytes: 154083,
        rows: 372,
        digest: '03fe245b6dae00c66034d7213ca5d90119d99d41f2ce695bc536b4d71c2611e4',
      ),
    ],
  ),
  _gltpEntry(
    id: 'morice-attic-stories-1883',
    title: 'Stories in Attic Greek',
    author: 'Francis David Morice',
    edition: 'London, Rivingtons, 1883; corrected GLTP transcription',
    credit: 'Nathan Binns and James Tauber',
    upstream:
        'https://github.com/greek-learner-texts/morice-stories/tree/17cc95842e0bbc6feba0bf29178363e9050584af',
    note: 'Author 1849–1926. Corrected OCR, not critical or gold. Original notes excluded.',
    files: const [
      (
        name: 'morice.txt',
        bytes: 320404,
        rows: 436,
        digest: 'd5bf9c11cf90df69dd7e12edf94371217f207eb2817b59358bc6cd199e227cd5',
      ),
    ],
  ),
  _gltpEntry(
    id: 'farnell-tales-herodotus-1895',
    title: 'Tales from Herodotus: with Attic Dialectical Forms',
    author: 'George Stanley Farnell',
    edition: 'Macmillan, London and New York, 1895; GLTP transcription',
    credit: 'Nathan Binns and Fergus Walsh',
    upstream:
        'https://github.com/FergusJPWalsh/farnell-herodotus/tree/7d7d345105886f67c4c4a0bbbaa0cdbef70d4e32',
    note:
        'Author 1861–1895; readings only, adapted Attic forms. Initial transcription has residual errors; not gold.',
    files: const [
      (
        name: 'farnell-herodotus.txt',
        bytes: 142984,
        rows: 214,
        digest: 'e7a4d9ef23c614cc75dd2c2f0ed853f42833998c9338fcddf34ef07e9cc98512',
      ),
    ],
  ),
  _gltpEntry(
    id: 'heyden-formulae-ruland-grc',
    title: 'Formulae Colloquiorum Puerilium (Greek translation)',
    author: 'Sebald Heyden',
    edition: 'Ruland, Augsburg 1556; modern teaching edition by Fergus Walsh',
    translator: 'Martin Ruland the Elder',
    credit: 'Fergus Walsh',
    upstream:
        'https://github.com/FergusJPWalsh/heyden-formulae/tree/af5834963b3d6d127099bfcfb33a0942e812c658',
    note:
        'Greek translation of 16th-century dialogues, editor\'s emendations and inline apparatus preserved; not a diplomatic transcription. Latin edition held pending HAB witness clearance.',
    files: const [
      (
        name: 'heyden-formulae-graece.txt',
        bytes: 31246,
        rows: 523,
        digest: '2c2937b72d1fad4f3bfe649c180ee2640de793b0db7334582022d06f5436be2a',
      ),
      (
        name: 'heyden-formulae-graece-supplementum.txt',
        bytes: 3235,
        rows: 14,
        digest: 'd6348954661b9c60830e8275574aae85518bddabf160d4139bfd0901ac4ae859',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-001-i-clement',
    title: '1 Clement',
    author: 'Clement of Rome',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '001-i_clement.txt',
        bytes: 126674,
        rows: 401,
        digest: '2e3a191d7b90a76a5bd916826d1152ec7aa36c1057fec7b914bbcda9753a5b22',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-002-ii-clement',
    title: '2 Clement',
    author: 'Anonymous',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '002-ii_clement.txt',
        bytes: 37167,
        rows: 118,
        digest: '8c053de290b7d1f65fd328cf95a8dd60645d8c49427b01ad82413052840dafaf',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-003-ignatius-ephesians',
    title: 'Ignatius to the Ephesians',
    author: 'Ignatius of Antioch',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '003-ignatius-ephesians.txt',
        bytes: 21996,
        rows: 48,
        digest: 'd2aaeaf80f25482605ce9be17ded2321dbbd9da2e32a74107062ee3ab46848f9',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-004-ignatius-magnesians',
    title: 'Ignatius to the Magnesians',
    author: 'Ignatius of Antioch',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '004-ignatius-magnesians.txt',
        bytes: 13204,
        rows: 26,
        digest: '45b9a41645cd5915884d94ec64effbee7f2e2b09f15510f1848b67fa3702ffc9',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-005-ignatius-trallians',
    title: 'Ignatius to the Trallians',
    author: 'Ignatius of Antioch',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '005-ignatius-trallians.txt',
        bytes: 11814,
        rows: 30,
        digest: '5061d64b52afd3f686aad803f6e5614af058d143ec3f88a1cc39517e1273335a',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-006-ignatius-romans',
    title: 'Ignatius to the Romans',
    author: 'Ignatius of Antioch',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '006-ignatius-romans.txt',
        bytes: 12754,
        rows: 29,
        digest: '3a239c567d79a7ece104b0c5161a8e4fe81c39ef472a51c36ad22b2d0faad567',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-007-ignatius-philadelphians',
    title: 'Ignatius to the Philadelphians',
    author: 'Ignatius of Antioch',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '007-ignatius-philadelphians.txt',
        bytes: 12680,
        rows: 24,
        digest: 'da6fec6e67c5b4ee9905bf435753dacbf654ff75bbee973837e9d32cea06847d',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-008-ignatius-smyrnaeans',
    title: 'Ignatius to the Smyrnaeans',
    author: 'Ignatius of Antioch',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '008-ignatius-smyrnaeans.txt',
        bytes: 14278,
        rows: 29,
        digest: 'b7f902513a43aae27f9d87953ce38126c81e915fc3b5b857c38079382d28974b',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-009-ignatius-polycarp',
    title: 'Ignatius to Polycarp',
    author: 'Ignatius of Antioch',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '009-ignatius-polycarp.txt',
        bytes: 9983,
        rows: 22,
        digest: '20889fd56c3614385ec9dda28427a312df4e17dc230717ba32f7de4f84587cb8',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-010-polycarp-philippians',
    title: 'Polycarp to the Philippians',
    author: 'Polycarp of Smyrna',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '010-polycarp-philippians.txt',
        bytes: 17683,
        rows: 38,
        digest: 'fc12a81d9fa541ecd79e447f30243c96023467c0fa9ab3a648ef0f72c1105a2e',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-011-didache',
    title: 'Didache',
    author: 'Anonymous',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '011-didache.txt',
        bytes: 26975,
        rows: 101,
        digest: 'f44febe3572b110197e24b9598facbacf4e3422fd529da263a3c145c6d0a51fe',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-012-barnabas',
    title: 'Epistle of Barnabas',
    author: 'Anonymous',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '012-barnabas.txt',
        bytes: 82142,
        rows: 195,
        digest: 'cca51c5f5ed600e72bb7d750aad96091c31224df33c3b63ae0c0d06ddf27e2d8',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-013-shepherd',
    title: 'Shepherd of Hermas',
    author: 'Hermas',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '013-shepherd.txt',
        bytes: 344492,
        rows: 754,
        digest: 'd4db4e12c35aeb62c77bd736f253898ebecf9f6bf7c6c1b7eb58c73501735424',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-014-martyrdom',
    title: 'Martyrdom of Polycarp',
    author: 'Anonymous',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '014-martyrdom.txt',
        bytes: 34060,
        rows: 60,
        digest: '704d0e064a16896d87a300bc22dbcbf87870e69addf51ed4e288f45499501d63',
      ),
    ],
  ),
  _gltpEntry(
    id: 'open-apostolic-fathers-015-diognetus',
    title: 'Epistle to Diognetus',
    author: 'Anonymous',
    edition: 'Open Apostolic Fathers (2019), corrected Lake 1912–1913',
    credit: 'James Tauber and Seumas Macdonald',
    upstream:
        'https://github.com/jtauber/apostolic-fathers/tree/a07f9207902d2a7a88aa3e7c8fb3671d7ef6f0ff',
    note:
        'Lake (1872–1946), historical Greek text corrected twice against original scans. Modern corrections CC BY-SA 4.0; no modern Logos text or notes, no lemmatization.',
    files: const [
      (
        name: '015-diognetus.txt',
        bytes: 33597,
        rows: 100,
        digest: '553124dac888a6aaf8bc0aeb6ccb7843e2b6176686460f71f3133a74482f2db1',
      ),
    ],
  ),
  // New witnesses use immutable upstream revisions pending HF readback.
  _gltpEntry(
    revision: null,
    id: 'gltp-plato-euthyphro-burnet',
    title: 'Euthyphro',
    author: 'Plato',
    edition: 'John Burnet, Platonis Opera 1, Oxford 1906 (GLTP source header)',
    language: 'grc',
    credit:
        'John Burnet (ed.), Perseus Digital Library, Tufts University, and James Tauber (GLTP text preparation)',
    upstream:
        'https://github.com/jtauber/plato-texts/tree/3b482c7af8a43444a6e0316f8cb7044a18dbd094',
    note:
        'Burnet (1863–1928). GLTP Greek reading text with sentence references and inline markers. Excludes Diorisis tagging, treebanks, glosses and English translations. The GLTP XML header names 1906 while the current Perseus header for this identifier says 1905. Exact print impression unresolved.',
    files: const [
      (
        name: 'euthyphro.txt',
        bytes: 64543,
        rows: 674,
        digest: 'fb213beb295486cdb6897d48faa1a1ab0c844c1bd2167bf73958572aba081321',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-plato-apology-burnet',
    title: 'Apology',
    author: 'Plato',
    edition: 'John Burnet, Platonis Opera 1, Oxford 1906 (GLTP source header)',
    language: 'grc',
    credit:
        'John Burnet (ed.), Perseus Digital Library, Tufts University, and James Tauber (GLTP text preparation)',
    upstream:
        'https://github.com/jtauber/plato-texts/tree/3b482c7af8a43444a6e0316f8cb7044a18dbd094',
    note:
        'Burnet (1863–1928). GLTP Greek reading text with sentence references and inline markers. Excludes Diorisis tagging, treebanks, glosses and English translations. The GLTP XML header names 1906 while the current Perseus header for this identifier says 1905. Exact print impression unresolved.',
    files: const [
      (
        name: 'apology.txt',
        bytes: 109819,
        rows: 535,
        digest: 'ef73d4debc3f3717b253e244e6cf4e520f4d84a99f28d9a65ceccb588d6483ce',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-plato-crito-burnet',
    title: 'Crito',
    author: 'Plato',
    edition: 'John Burnet, Platonis Opera 1, Oxford 1906 (GLTP source header)',
    language: 'grc',
    credit:
        'John Burnet (ed.), Perseus Digital Library, Tufts University, and James Tauber (GLTP text preparation)',
    upstream:
        'https://github.com/jtauber/plato-texts/tree/3b482c7af8a43444a6e0316f8cb7044a18dbd094',
    note:
        'Burnet (1863–1928). GLTP Greek reading text with sentence references and inline markers. Excludes Diorisis tagging, treebanks, glosses and English translations. The GLTP XML header names 1906 while the current Perseus header for this identifier says 1905. Exact print impression unresolved.',
    files: const [
      (
        name: 'crito.txt',
        bytes: 52055,
        rows: 381,
        digest: 'f2814a82bb8751610a5de0b1efbd7be9e76e7f910e2b3fb209c30b6604d7aff4',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-plato-phaedo-burnet',
    title: 'Phaedo',
    author: 'Plato',
    edition: 'John Burnet, Platonis Opera 1, Oxford 1906 (GLTP source header)',
    language: 'grc',
    credit:
        'John Burnet (ed.), Perseus Digital Library, Tufts University, and James Tauber (GLTP text preparation)',
    upstream:
        'https://github.com/jtauber/plato-texts/tree/3b482c7af8a43444a6e0316f8cb7044a18dbd094',
    note:
        'Burnet (1863–1928). GLTP Greek reading text with sentence references and inline markers. Excludes Diorisis tagging, treebanks, glosses and English translations. The GLTP XML header names 1906 while the current Perseus header for this identifier says 1905. Exact print impression unresolved.',
    files: const [
      (
        name: 'phaedo.txt',
        bytes: 276084,
        rows: 1137,
        digest: '1419c92da97b1cac8f43920fe24d1cc210c2fe7f89fdf14a1860a4b8db7293eb',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-plato-symposium-burnet',
    title: 'Symposium',
    author: 'Plato',
    edition: 'John Burnet, Platonis Opera 2, Oxford 1910 (GLTP source header)',
    language: 'grc',
    credit:
        'John Burnet (ed.), Perseus Digital Library, Tufts University, and James Tauber (GLTP text preparation)',
    upstream:
        'https://github.com/jtauber/plato-texts/tree/3b482c7af8a43444a6e0316f8cb7044a18dbd094',
    note:
        'Burnet (1863–1928). GLTP Greek reading text with sentence references and inline markers. Excludes Diorisis tagging, treebanks, glosses and English translations.',
    files: const [
      (
        name: 'symposium.txt',
        bytes: 217309,
        rows: 1115,
        digest: 'ab4d27f053722120042b1020aa371217bff47a6edfac1cb64fbf7f0b9d380628',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-plato-meno-burnet',
    title: 'Meno',
    author: 'Plato',
    edition: 'John Burnet, Platonis Opera 3, Oxford 1903 (GLTP source header)',
    language: 'grc',
    credit:
        'John Burnet (ed.), Perseus Digital Library, Tufts University, and James Tauber (GLTP text preparation)',
    upstream:
        'https://github.com/jtauber/plato-texts/tree/3b482c7af8a43444a6e0316f8cb7044a18dbd094',
    note:
        'Burnet (1863–1928). GLTP Greek reading text with sentence references and inline markers. Excludes Diorisis tagging, treebanks, glosses and English translations.',
    files: const [
      (
        name: 'meno.txt',
        bytes: 127047,
        rows: 1528,
        digest: '412fa10143e85351e85476e1b027a970a5ffd4bf37bfb4c31e3a8af3472e4c71',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-plato-ion-burnet',
    title: 'Ion',
    author: 'Plato',
    edition: 'John Burnet, Platonis Opera 3, Oxford 1903 (GLTP source header)',
    language: 'grc',
    credit:
        'John Burnet (ed.), Perseus Digital Library, Tufts University, and James Tauber (GLTP text preparation)',
    upstream:
        'https://github.com/jtauber/plato-texts/tree/3b482c7af8a43444a6e0316f8cb7044a18dbd094',
    note:
        'Burnet (1863–1928). GLTP Greek reading text with sentence references and inline markers. Excludes Diorisis tagging, treebanks, glosses and English translations.',
    files: const [
      (
        name: 'ion.txt',
        bytes: 49150,
        rows: 479,
        digest: 'cd46eb94d559b592c4bda3e025e1d859c780dba8043f8a4f2f0515575a18b990',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-plato-republic-burnet',
    title: 'Republic',
    author: 'Plato',
    edition: 'John Burnet, Platonis Opera 4, Oxford 1905 (GLTP source header)',
    language: 'grc',
    credit:
        'John Burnet (ed.), Perseus Digital Library, Tufts University, and James Tauber (GLTP text preparation)',
    upstream:
        'https://github.com/jtauber/plato-texts/tree/3b482c7af8a43444a6e0316f8cb7044a18dbd094',
    note:
        'Burnet (1863–1928). GLTP Greek reading text with sentence references and inline markers. Excludes Diorisis tagging, treebanks, glosses and English translations.',
    files: const [
      (
        name: 'republic.txt',
        bytes: 1112022,
        rows: 6555,
        digest: '04e961b885f9f76b5ab723405f3190f935159a48793fc571c2e4639672a079fe',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-epictetus-handbook-schenkl',
    title: 'Enchiridion (Schenkl)',
    author: 'Epictetus',
    edition: 'Heinrich Schenkl, Teubner, 1916, GLTP reference-text edition',
    language: 'grc',
    credit:
        'Heinrich Schenkl (ed.), Perseus Digital Library, Tufts University, and James Tauber (GLTP text preparation)',
    upstream:
        'https://github.com/jtauber/enchiridion/tree/308330bd21abec1bce322cf8e955e4ea79f63777',
    note:
        'Heinrich Schenkl (1859–1919). Manually segmented Greek text. Reference segmentation differs between versions. No sentence alignment, Diorisis analysis or Logeion glosses included.',
    files: const [
      (
        name: 'enchiridion.txt',
        bytes: 60241,
        rows: 104,
        digest: '7dd73037849fe6670bd0a41c584c32253d3eac8c2a6e1e7c0c1880561847bd3d',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-epictetus-handbook-long',
    title: 'Enchiridion (Long)',
    author: 'Epictetus',
    edition: 'George Long, George Bell and Sons, 1890, GLTP reference-text edition',
    translator: 'George Long',
    language: 'en',
    credit:
        'George Long (trans.), Perseus Digital Library, Tufts University, and James Tauber (GLTP text preparation)',
    upstream:
        'https://github.com/jtauber/enchiridion/tree/308330bd21abec1bce322cf8e955e4ea79f63777',
    note:
        'George Long (1800–1879). Manually segmented English translation. Reference segmentation differs between versions. No sentence alignment, Diorisis analysis or Logeion glosses included.',
    files: const [
      (
        name: 'EN_long.txt',
        bytes: 43469,
        rows: 94,
        digest: 'd49f0e66576519e698030011e75f38fd33569cbc251b1eeaeae2d4f431507bc3',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-epictetus-handbook-higginson',
    title: 'Enchiridion (Higginson)',
    author: 'Epictetus',
    edition:
        'Thomas Wentworth Higginson, Thomas Nelson and Sons, 1890, GLTP reference-text edition',
    translator: 'Thomas Wentworth Higginson',
    language: 'en',
    credit:
        'Thomas Wentworth Higginson (trans.), Perseus Digital Library, Tufts University, and James Tauber (GLTP text preparation)',
    upstream:
        'https://github.com/jtauber/enchiridion/tree/308330bd21abec1bce322cf8e955e4ea79f63777',
    note:
        'Thomas Wentworth Higginson (1823–1911). Manually segmented English translation. Reference segmentation differs between versions. No sentence alignment, Diorisis analysis or Logeion glosses included.',
    files: const [
      (
        name: 'EN_higginson.txt',
        bytes: 36890,
        rows: 93,
        digest: '98be79d9e190a6c39eefa6d9c916208d47ca282743eb1920b4d9e1f0d8d8aa02',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-rouse-greek-boy-1909',
    title: 'A Greek Boy at Home',
    author: 'William Henry Denham Rouse',
    edition: 'London, Blackie, 1909. Binns transcription formatted by Hardison',
    language: 'grc',
    credit: 'W. H. D. Rouse, Nathan Binns, Fletcher Hardison, Dave Maddock and Christoph Jasinski',
    upstream:
        'https://github.com/fhardison/rouse-a-greek-boy-at-home/tree/bcf0a64c868995d25a616332061a9366fd8d34a9',
    note:
        'Rouse (1863–1950). Independent OCR by Nathan Binns in the repository’s reference-text version. Source formatting, notes and inline markers retained. Separate corrected Markdown witness excluded.',
    format: _GltpFormat.spacedReferenceText,
    passages: 2128,
    files: const [
      (
        name: 'rouse_text.txt',
        bytes: 380805,
        rows: 2835,
        digest: '120832ae02dd212dfb90de972a4baf907019a06e5f771fd10854749e97afc401',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-colson-stories-1908',
    title: 'Stories and Legends (selected readings)',
    author: 'Francis Henry Colson',
    edition: '1908 as identified by the GLTP project. Partial transcription',
    language: 'grc',
    credit: 'F. H. Colson, Ivy Livingston and Miriam Kamil',
    upstream:
        'https://github.com/IvyJL/colson-stories/tree/b8353dd41539997c34dc402ad6b2b8a3213d3303',
    note:
        'Colson (1857–1943). Partial witness with 29 readings (1–28 and 30), preserved line markup and hyphens. File 17 repeats the source labels of file 1. No vocabulary or exercises. Upstream identifies a Google Books scan without a stable scan ID.',
    files: const [
      (
        name: 'colson.01.01.txt',
        bytes: 1036,
        rows: 2,
        digest: 'd74ff4b17ee3de00607a6430590fe8796e105e41e79c55cb953b3787a81bbbcf',
      ),
      (
        name: 'colson.01.02.txt',
        bytes: 736,
        rows: 2,
        digest: '719f05f87347d95ab5da90363c391fa7d8a8d53fc1fec763890b4396b788b3b1',
      ),
      (
        name: 'colson.01.03.txt',
        bytes: 893,
        rows: 2,
        digest: '884df4de77df7633172f4ea16bb8f10bff119aea5949405ad62c141d310d5ea6',
      ),
      (
        name: 'colson.01.04.txt',
        bytes: 524,
        rows: 2,
        digest: '26671fa1b7d303696fa76d52c2c4a7a0d6f586af91e14a24190448a76a7db765',
      ),
      (
        name: 'colson.01.05.txt',
        bytes: 845,
        rows: 2,
        digest: '7dd1f89649fb3c10150cd17b9e5c5cad2ee1c3d0d6bead5d18f956ac8c797c55',
      ),
      (
        name: 'colson.01.06.txt',
        bytes: 883,
        rows: 2,
        digest: '2e0c9a8e66b5af21c2f1b43abf449aaa812bd8ce8fe47c73a9b4731e226857d1',
      ),
      (
        name: 'colson.01.07.txt',
        bytes: 731,
        rows: 2,
        digest: 'b93d9b5ef971f0f9070fea38eb9590c39b8d4dda763fc02a856b17bac13296b4',
      ),
      (
        name: 'colson.01.08.txt',
        bytes: 461,
        rows: 2,
        digest: '08585e1d1fefcac794e020d4c6cdb3cc327bf0afb1dec1689266ebf9f18a90e7',
      ),
      (
        name: 'colson.01.09.txt',
        bytes: 826,
        rows: 2,
        digest: '10051eadc1700b92bd8db998f5a38aaf308f61c3e207088c219a4a8c3dad60f2',
      ),
      (
        name: 'colson.01.10.txt',
        bytes: 701,
        rows: 2,
        digest: 'c33c561019c98e87a25ade913f25c1f2f407fac10b19df54c4be85a1723abd24',
      ),
      (
        name: 'colson.01.11.txt',
        bytes: 783,
        rows: 2,
        digest: 'f5437ef0bea07b839bc19cc542a30e7f6e162bb250b23f06603b5152fd06f52a',
      ),
      (
        name: 'colson.01.12.txt',
        bytes: 816,
        rows: 2,
        digest: '6b646f0ede28cd54bc70fb630d3c7f1773021d9d89ed2c910a4414941bde860f',
      ),
      (
        name: 'colson.01.13.txt',
        bytes: 958,
        rows: 2,
        digest: '5a8d0ec9a4ee08f8986ad8fcf44ae4444f85095c8705b205ec3e95661fa1fd65',
      ),
      (
        name: 'colson.01.14.txt',
        bytes: 559,
        rows: 2,
        digest: '234a03bc937c0f8e0ba4e4975acc569ac0d2852080cf3acf74dfbe3a250b68eb',
      ),
      (
        name: 'colson.01.15.txt',
        bytes: 684,
        rows: 2,
        digest: '12c82a562b6aa775b234e0e7ab6b996ed784770070f9d05b2849b98534c0eed0',
      ),
      (
        name: 'colson.01.16.txt',
        bytes: 641,
        rows: 2,
        digest: 'b3c8dce4d546c46059b8e5e71315937b947f419cfe7316895ec5c04a59a027e8',
      ),
      (
        name: 'colson.01.17.txt',
        bytes: 566,
        rows: 2,
        digest: '57aa44a86d8d588d4ac8656fb428b963dafb70f248ac1267436f355080dff5cd',
      ),
      (
        name: 'colson.01.18.txt',
        bytes: 883,
        rows: 2,
        digest: 'cc4af7ab0c29c906bde5bfc453513bbaa3e51c234845b3ec01b2a7e7f0879d41',
      ),
      (
        name: 'colson.01.19.txt',
        bytes: 927,
        rows: 2,
        digest: 'ea048a8da66f9efa51c2b333b0892bfab1a15868645c3bbda826027b06e394d4',
      ),
      (
        name: 'colson.01.20.txt',
        bytes: 831,
        rows: 2,
        digest: '14b125427766baa9f79d938acaafaf887c6494e351a6101b9a859846923ab00a',
      ),
      (
        name: 'colson.01.21.txt',
        bytes: 489,
        rows: 2,
        digest: '2288f45dc06b267437ba32d2e0e80349dda59367ac0f9e7f24c698523d490998',
      ),
      (
        name: 'colson.01.22.txt',
        bytes: 598,
        rows: 2,
        digest: 'bd38098f0e07a634279940946c89982f721cc9e490a072ba086dff7cf500290e',
      ),
      (
        name: 'colson.01.23.txt',
        bytes: 875,
        rows: 2,
        digest: 'e32b4c253984650995bf739b71e956b7412d2ae9e645b2d2e29d4484b04b79b8',
      ),
      (
        name: 'colson.01.24.txt',
        bytes: 861,
        rows: 2,
        digest: 'e12b330dae5d7a61246195c70e009d45cbffece6a16d265953a75712b6c1b026',
      ),
      (
        name: 'colson.01.25.txt',
        bytes: 990,
        rows: 2,
        digest: 'c5edab070a9d14599b12e3670d4c58bcbf1125471a8904b18928348bf7ecad22',
      ),
      (
        name: 'colson.01.26.txt',
        bytes: 631,
        rows: 2,
        digest: 'b4a974a2c2e374dd5c91fa6c2368f7a33e4ba8df21f677a0412f2121b1d8396a',
      ),
      (
        name: 'colson.01.27.txt',
        bytes: 774,
        rows: 2,
        digest: '33fd8d19efee6d898a894f026b6635d35100aaeb98208493eda4a50e7a00f6cd',
      ),
      (
        name: 'colson.01.28.txt',
        bytes: 742,
        rows: 2,
        digest: '2ef78f0efbd2e124fb33a8594b55407af6415873555107f01063652d8958db91',
      ),
      (
        name: 'colson.01.30.txt',
        bytes: 828,
        rows: 2,
        digest: '9d4bb95cd9d07b607520eaf4b3d476a2b2ab43f02c5ea3471585571e9e56860e',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-stoffel-epitome',
    title: 'An Epitome of the New Testament',
    author: 'Nicholas Joseph Stoffel',
    edition: 'Notre Dame, University Press, preface dated May 1900. GLTP transcription',
    language: 'grc',
    credit: 'Nicholas Joseph Stoffel and Christoph Jasinski (GLTP transcription)',
    upstream:
        'https://github.com/sleeptillseven/stoffel-an-epitome-of-the-new-testament/tree/b9dd2ea87cd8451c92392d481c622c012d5fe969',
    note:
        'Stoffel (1854–1902). Upstream cites two scans. The 1900 issue is identified by the first scan. Exact source impression for individual rows unresolved. Corrected reader with English preface and headings, repeated source labels retained. A pedagogical adaptation of the New Testament.',
    files: const [
      (
        name: 'stoffel-epitome-introduction.txt',
        bytes: 1988,
        rows: 11,
        digest: '07f67dfe255d9c875ed72746e298d8d25e1c23001a4571142598f31132ffbb78',
      ),
      (
        name: 'stoffel-epitome-main.txt',
        bytes: 303187,
        rows: 1014,
        digest: '96e938d4dd244d06a99a1263f458d42ac96fbed7f323d58c072f7a99ca2029bb',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-stoffel-epitome-vocabulary',
    title: 'An Epitome of the New Testament (Greek–English vocabulary)',
    author: 'Nicholas Joseph Stoffel',
    edition: 'Notre Dame, University Press, preface dated May 1900. GLTP transcription',
    language: 'grc',
    credit: 'Nicholas Joseph Stoffel and Christoph Jasinski (GLTP transcription)',
    upstream:
        'https://github.com/sleeptillseven/stoffel-an-epitome-of-the-new-testament/tree/b9dd2ea87cd8451c92392d481c622c012d5fe969',
    note:
        'Stoffel (1854–1902). Upstream cites two scans. The 1900 issue is identified by the first scan. Exact source impression for individual rows unresolved. 2,497 Greek vocabulary rows with English explanations. One entry, Ῥώμη, has no supplied gloss. Vocabulary proofreading status unspecified. Preserve compound headwords and spelling as supplied.',
    format: _GltpFormat.vocabulary,
    passages: 2497,
    files: const [
      (
        name: 'stoffel-epitome-vocabulary.md',
        bytes: 441490,
        rows: 2499,
        digest: '66a8e75d37efe14268288896f25a2ed65fed2d0177b102fc591642e74571ba22',
      ),
    ],
  ),
  _gltpEntry(
    revision: null,
    id: 'gltp-edwards-salamis-1913',
    title: 'Salamis in Easy Attic Greek',
    author: 'Herodotus',
    edition: 'Adapted by Gerald Maclean Edwards, Cambridge University Press 1913',
    language: 'grc',
    credit:
        'G. M. Edwards (adaptation, introduction and preface), Christoph Jasinski (GLTP transcription)',
    upstream:
        'https://github.com/sleeptillseven/edwards-salamis-in-easy-attic-greek/tree/6937f4f8041ebde30628138297d744f39555bf5b',
    note:
        'Edwards (1857–1924). Corrected English preface and introduction followed by all 22 chapters of the Greek adaptation with English headings. The preface repeats text.2 and text.3, so keep line positions. Excludes notes, vocabulary, illustrations, map and raw OCR.',
    files: const [
      (
        name: 'edwards-salamis-preface.txt',
        bytes: 572,
        rows: 6,
        digest: 'deee32dd3ee1d2fb895648c18360654da4152446e484b0d5432f3e02f0b77841',
      ),
      (
        name: 'edwards-salamis-introduction.txt',
        bytes: 14461,
        rows: 26,
        digest: 'bdded4020fbd2630cc6219c0d9a0ca4e805e806878d1ed824b111da42783ec52',
      ),
      (
        name: 'edwards-salamis-main.txt',
        bytes: 66891,
        rows: 89,
        digest: '8c4336c1899aa6e8f362cf7f045a8818c981262a369821bec7f3227acb42aee3',
      ),
    ],
  ),
];
