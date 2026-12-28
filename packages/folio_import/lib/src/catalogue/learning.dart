part of '../catalogue.dart';

// Optional, separately licensed reading witnesses. Raw upstream files were
// independently checked at the immutable HF revision, not vendored in the app.
const _gltpRevision = '66a42196eb9a4911fad56a3f22ddbbc9df1e4715';
const _gltpSource =
    'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
    '$_gltpRevision/learning/tier-b/gltp';

typedef _GltpFile = ({String name, int bytes, int rows, String digest});

CatalogueEntry _gltpEntry({
  required String id,
  required String title,
  required String author,
  required String edition,
  String? translator,
  required String credit,
  required String upstream,
  required String note,
  required List<_GltpFile> files,
}) {
  final url = '$_gltpSource/$id';
  return CatalogueEntry(
    files.fold(0, (total, file) => total + file.bytes) / 1000000,
    () => PackInfo(
      id: id,
      title: title,
      author: author,
      edition: edition,
      translator: translator,
      language: 'grc',
      licence: Licence.parse('CC-BY-SA-4.0'),
      attribution: '$credit, CC BY-SA 4.0',
      source: '$url/source.json',
      revision: _gltpRevision,
      notes: [
        note,
        'Tier B: optional share-alike download; excluded from store builds.',
        'Raw source reference and text per line. Repeated source references receive a stable ~2, ~3 suffix.',
        'Greek readings may include headings, editorial apparatus and Latin portions; no independent lexical annotations.',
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
        for (final line in lines) {
          final split = line.indexOf(' ');
          if (split <= 0 || split == line.length - 1) {
            throw FormatException('Invalid GLTP ref/text row: ${file.name}');
          }
          addPassage(pack, line.substring(0, split), line.substring(split + 1));
        }
      }
      if (pack.passageCount != files.fold(0, (total, file) => total + file.rows)) {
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
];
