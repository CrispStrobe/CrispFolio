part of '../catalogue.dart';

const _transmissionRevision = 'ebd9a01eb458f4c85a2d7e336a5fe8a0f51c0026';
const _exportRevision = '0494cd32f48bfe1fa6aa33083a83f7e426299fd6';

// Sefaria files these exports under Hebrew, including both other languages.
CatalogueEntry _transmissionText({
  required String id,
  required String author,
  required String title,
  required String language,
  required String edition,
  required String directory,
  required String work,
  required String licence,
  required String rights,
  required int size,
  required String digest,
}) {
  const archive = 'Sefaria/Sefaria-Export-Archive/$_exportRevision';
  final uri = raw('$archive/json/$directory/Hebrew/$edition.json');
  final sourceId = 'sefaria-archive-${digest.substring(0, 12)}';
  const hub = 'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve';
  final root = '$hub/$_transmissionRevision/authors/$work';
  final mirror = Uri.parse('$root/$sourceId/$language-json.json');
  return CatalogueEntry(
    size / 1000000,
    () => PackInfo(
      id: id,
      title: title,
      author: author,
      language: language,
      edition: edition,
      licence: Licence.parse(licence),
      attribution: '$author · $title · $edition · Sefaria · $licence · HTML to text · $uri',
      source: uri.toString(),
    ),
    (info, fetch) async {
      final bytes = await fetch.bytes(mirror);
      if (bytes.length != size || sha256.convert(bytes).toString() != digest) {
        throw FormatException('Edition differs from the verified copy of $title');
      }
      final source = utf8.decode(bytes);
      final data = jsonDecode(source) as Map<String, Object?>;
      if (data['title'] != title ||
          data['versionTitle'] != edition ||
          data['license'] != rights ||
          data['language'] != 'he' ||
          data['text'] == null) {
        throw FormatException('Unexpected Sefaria edition for $title');
      }
      return importSefaria(source, info);
    },
  );
}

final _transmission = [
  _transmissionText(
    id: 'transmission-tafsir-rasag',
    work: 'saadia-gaon/works/tafsir-rasag',
    author: 'Saadia Gaon',
    title: 'Tafsir Rasag',
    language: 'jrb',
    edition: 'Tafsir al-Torah bi-al-Arabiya, Paris, 1893',
    directory: 'Tanakh/Targum/Tafsir Rasag/Tafsir Rasag',
    licence: 'LicenseRef-Public-Domain',
    rights: 'Public Domain',
    size: 921651,
    digest: '48ab65e7d8f3bff599f2f020eb46fca437c1cd82afcbbb136f25e6b0efa508bd',
  ),
  _transmissionText(
    id: 'transmission-tov-halevanon',
    work: 'israel-ben-moshe-halevi-of-zamosc/works/tov-halevanon',
    author: 'Israel ben Moshe HaLevi of Zamosc',
    title: 'Tov haLevanon',
    language: 'he',
    edition: 'Chovat Halevavot, Warsaw 1875',
    directory: 'Jewish Thought/Rishonim/Duties of the Heart/Commentary/Tov haLevanon',
    licence: 'LicenseRef-Public-Domain',
    rights: 'Public Domain',
    size: 803780,
    digest: '8487f3f62f61c3f0e18fe431ddf7010d6956a27bd5778b48f420b2960e5f38e4',
  ),
  _transmissionText(
    id: 'transmission-kuzari-jrb',
    work: 'judah-halevi/works/kuzari',
    author: 'Judah Halevi',
    title: 'Kuzari',
    language: 'jrb',
    edition: 'Kitab al Khazari [jrb]',
    directory: 'Jewish Thought/Rishonim/Kuzari',
    licence: 'LicenseRef-Public-Domain',
    rights: 'Public Domain',
    size: 487169,
    digest: 'c3dda830cce8cb66c098dd19e6ec89c27196e0ca79992eb60fffba85d3ba2527',
  ),
  _transmissionText(
    id: 'transmission-kuzari-ar',
    work: 'judah-halevi/works/kuzari',
    author: 'Judah Halevi',
    title: 'Kuzari',
    language: 'ar',
    edition: 'Kuzari in Arabic, trans. Nabih Bashir, Al-Kamel Verlag, 2012 [ar]',
    directory: 'Jewish Thought/Rishonim/Kuzari',
    licence: 'CC-BY-3.0',
    rights: 'CC-BY',
    size: 1228380,
    digest: '3d4b78e0c4b2266299dfb7808373b01ec85631bec0cd253c9009d1cd5ccb3df5',
  ),
  _transmissionText(
    id: 'transmission-minchat-kenaot',
    work: 'abba-mari-ben-moses/works/minchat-kenaot',
    author: 'Abba Mari ben Moses of Lunel',
    title: 'Minchat Kenaot',
    language: 'he',
    edition: 'Minhat Kenaot, Pressburg, 1838.',
    directory: 'Jewish Thought/Rishonim/Minchat Kenaot',
    licence: 'LicenseRef-Public-Domain',
    rights: 'Public Domain',
    size: 834965,
    digest: 'a6cec641ae4e93d9c81752a1ebeda2db788fee3a47cbf2a0e27ef13bcbe2f422',
  ),
  _transmissionText(
    id: 'transmission-treatise-on-logic',
    work: 'moses-maimonides/works/treatise-on-logic',
    author: 'Moses Maimonides (attributed)',
    title: 'Treatise on Logic',
    language: 'he',
    edition: 'Milot Higayon, Warsaw, 1928',
    directory: 'Jewish Thought/Rishonim/Treatise on Logic',
    licence: 'CC-BY-SA-3.0',
    rights: 'CC-BY-SA',
    size: 81965,
    digest: 'dd3d05fccd3b3415bebd9c3979af19985d4bd84c73dbb16ed949b25098c5abd5',
  ),
  _transmissionText(
    id: 'transmission-yesod-mora',
    work: 'abraham-ibn-ezra/works/yesod-mora',
    author: 'Abraham ibn Ezra',
    title: 'Yesod Mora VeSod HaTorah',
    language: 'he',
    edition: 'Yesod Mora; Hokhmat Yisra\'el, Jerusalem 1931',
    directory: 'Jewish Thought/Rishonim/Yesod Mora VeSod HaTorah',
    licence: 'LicenseRef-Public-Domain',
    rights: 'Public Domain',
    size: 104596,
    digest: 'ff0028abe734d2a49044e5313d597dda2c8023ebf5e09b157ede8aa2abc62580',
  ),
];
