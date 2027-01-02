import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart' show TarDecoder;
import 'package:crypto/crypto.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart' show download;
import 'package:http/http.dart' as http;

const _made = 'https://kaikki.org';
const _odenet =
    'https://raw.githubusercontent.com/hdaSprachtechnologie/odenet/master/odenet/wordnet/deWordNet.xml';
const _oewn = 'https://en-word.net/static/english-wordnet-2025.xml.gz';

const _acai =
    'https://codeload.github.com/BibleAquifer/ACAI/tar.gz/d63ac077f8dcfaebc53ec26c483b85928341ea6c';

const _perseus = 'https://codeload.github.com/PerseusDL/lexica/tar.gz/$perseusLexica';
const _elementaryLewis =
    'https://raw.githubusercontent.com/PerseusDL/lexica/'
    '1c34cdf756c63cf37db61bd366d733431dbd7aa0/CTS_XML_TEI/perseus/pdllex/lat/'
    'viaf2845558/viaf001/viaf2845558.viaf001.xml';

/// Where the entries of each dictionary come from, by its id.
const sources = {
  'wikt-grc': '$_made/dictionary/Ancient%20Greek/kaikki.org-dictionary-AncientGreek.jsonl.gz',
  'wikt-la': '$_made/dictionary/Latin/kaikki.org-dictionary-Latin.jsonl.gz',
  'wikt-ar': '$_made/dictionary/Arabic/kaikki.org-dictionary-Arabic.jsonl.gz',
  'wikt-he': '$_made/dictionary/Hebrew/kaikki.org-dictionary-Hebrew.jsonl.gz',
  'wikt-fa': '$_made/dictionary/Persian/kaikki.org-dictionary-Persian.jsonl.gz',
  'wikt-sa': '$_made/dictionary/Sanskrit/kaikki.org-dictionary-Sanskrit.jsonl.gz',
  'wikt-enm': '$_made/dictionary/Middle%20English/kaikki.org-dictionary-MiddleEnglish.jsonl.gz',
  'wikt-dum': '$_made/dictionary/Middle%20Dutch/kaikki.org-dictionary-MiddleDutch.jsonl.gz',
  'wikt-el': '$_made/dictionary/Greek/kaikki.org-dictionary-Greek.jsonl.gz',
  'wikt-el-de': '$_made/dewiktionary/Neugriechisch/kaikki.org-dictionary-Neugriechisch.jsonl.gz',
  'wikt-pi': '$_made/dictionary/Pali/kaikki.org-dictionary-Pali.jsonl.gz',
  'wikt-got': '$_made/dictionary/Gothic/kaikki.org-dictionary-Gothic.jsonl.gz',
  'wikt-non': '$_made/dictionary/Old%20Norse/kaikki.org-dictionary-OldNorse.jsonl.gz',
  'wikt-fro': '$_made/dictionary/Old%20French/kaikki.org-dictionary-OldFrench.jsonl.gz',
  'wikt-frm': '$_made/dictionary/Middle%20French/kaikki.org-dictionary-MiddleFrench.jsonl.gz',
  'wikt-akk': '$_made/dictionary/Akkadian/kaikki.org-dictionary-Akkadian.jsonl.gz',
  'wikt-sux': '$_made/dictionary/Sumerian/kaikki.org-dictionary-Sumerian.jsonl.gz',
  'wikt-uga': '$_made/dictionary/Ugaritic/kaikki.org-dictionary-Ugaritic.jsonl.gz',
  'wikt-ang':
      'https://kaikki.org/dictionary/Old%20English/kaikki.org-dictionary-OldEnglish.jsonl.gz',
  'wikt-egy': 'https://kaikki.org/dictionary/Egyptian/kaikki.org-dictionary-Egyptian.jsonl.gz',
  'wikt-peo':
      'https://kaikki.org/dictionary/Old%20Persian/kaikki.org-dictionary-OldPersian.jsonl.gz',
  'wikt-hit': 'https://kaikki.org/dictionary/Hittite/kaikki.org-dictionary-Hittite.jsonl.gz',
  'wikt-sga': 'https://kaikki.org/dictionary/Old%20Irish/kaikki.org-dictionary-OldIrish.jsonl.gz',
  'wikt-osx': 'https://kaikki.org/dictionary/Old%20Saxon/kaikki.org-dictionary-OldSaxon.jsonl.gz',
  'wikt-cu':
      'https://kaikki.org/dictionary/Old%20Church%20Slavonic/kaikki.org-dictionary-OldChurchSlavonic.jsonl.gz',
  'wikt-orv':
      'https://kaikki.org/dictionary/Old%20East%20Slavic/kaikki.org-dictionary-OldEastSlavic.jsonl.gz',
  'wikt-pro':
      'https://kaikki.org/dictionary/Old%20Occitan/kaikki.org-dictionary-OldOccitan.jsonl.gz',
  'wikt-mga':
      'https://kaikki.org/dictionary/Middle%20Irish/kaikki.org-dictionary-MiddleIrish.jsonl.gz',
  'wikt-wlm':
      'https://kaikki.org/dictionary/Middle%20Welsh/kaikki.org-dictionary-MiddleWelsh.jsonl.gz',
  'wikt-nci':
      'https://kaikki.org/dictionary/Classical%20Nahuatl/kaikki.org-dictionary-ClassicalNahuatl.jsonl.gz',
  'wikt-tr': '$_made/dictionary/Turkish/kaikki.org-dictionary-Turkish.jsonl.gz',
  'wikt-syc': '$_made/dictionary/Classical%20Syriac/kaikki.org-dictionary-ClassicalSyriac.jsonl.gz',
  'wikt-arc': '$_made/dictionary/Aramaic/kaikki.org-dictionary-Aramaic.jsonl.gz',
  'wikt-cop': '$_made/dictionary/Coptic/kaikki.org-dictionary-Coptic.jsonl.gz',
  'wikt-ota': '$_made/dictionary/Ottoman%20Turkish/kaikki.org-dictionary-OttomanTurkish.jsonl.gz',
  'wikt-gmh':
      '$_made/dictionary/Middle%20High%20German/kaikki.org-dictionary-MiddleHighGerman.jsonl.gz',
  'wikt-goh': '$_made/dictionary/Old%20High%20German/kaikki.org-dictionary-OldHighGerman.jsonl.gz',
  'wikt-de': '$_made/dewiktionary/Deutsch/kaikki.org-dictionary-Deutsch.jsonl.gz',
  'wikt-la-de': '$_made/dewiktionary/Latein/kaikki.org-dictionary-Latein.jsonl.gz',
  'wikt-grc-de': '$_made/dewiktionary/Altgriechisch/kaikki.org-dictionary-Altgriechisch.jsonl.gz',
  'wikt-tr-de': '$_made/dewiktionary/Türkisch/kaikki.org-dictionary-Türkisch.jsonl.gz',
  'wikt-ar-de': '$_made/dewiktionary/Arabisch/kaikki.org-dictionary-Arabisch.jsonl.gz',
  'inflection-grc': '$_made/dictionary/Ancient%20Greek/kaikki.org-dictionary-AncientGreek.jsonl.gz',
  'inflection-la': '$_made/dictionary/Latin/kaikki.org-dictionary-Latin.jsonl.gz',
  'inflection-ar': '$_made/dictionary/Arabic/kaikki.org-dictionary-Arabic.jsonl.gz',
  'inflection-fa': '$_made/dictionary/Persian/kaikki.org-dictionary-Persian.jsonl.gz',
  'inflection-de': '$_made/dictionary/German/kaikki.org-dictionary-German.jsonl.gz',
  'acai': _acai,
  'acai-fr': _acai,
  'acai-es': _acai,
  'acai-pt': _acai,
  'lsj-full': _perseus,
  'lewis-short': _perseus,
  'elementary-lewis': _elementaryLewis,
  'odenet': _odenet,
  'oewn': _oewn,
};

/// Makes the dictionaries and texts whose sources are too large for phones and
/// browsers, or closed to these, for `tool/publish_assets.py` to upload. What the folder has already stays.
/// Packs that are offered elsewhere (`madeAt`) are made only if they are named.
///
///     dart run tool/dictionaries.dart folder [id …]
Future<void> main(List<String> arguments) async {
  final folder = arguments.first;
  Directory('$folder/src').createSync(recursive: true);
  final ids = arguments.length > 1
      ? arguments.skip(1).toList()
      : [
          for (final id in sources.keys)
            if ((await findEntry(id))!.madeAt == CatalogueEntry.ourPacks) id,
          for (final e in catalogue)
            if (e.alsoMade && e.canBuild) e.info().id,
          for (final c in collections)
            if (c.alsoMade && c.madeAt == CatalogueEntry.ourPacks)
              for (final w in await worksOf(c)) w.id,
        ];
  final missing = [
    for (final id in ids)
      if (!File('$folder/$id.folio.gz').existsSync()) id,
  ];
  await Future.wait([
    for (var worker = 0; worker < 3; worker++)
      Isolate.run(() async {
        for (var i = worker; i < missing.length; i += 3) {
          await _make(missing[i], folder);
        }
      }),
  ]);
}

Future<File> _source(String id, String folder) async {
  final address = Uri.parse(sources[id]!);
  final file = File('$folder/src/$id${address.path.endsWith('.gz') ? '.gz' : ''}');
  if (file.existsSync()) return file;
  final client = http.Client(), part = File('${file.path}.part');
  try {
    final response = await client.send(http.Request('GET', address));
    if (response.statusCode != 200) throw HttpException('${response.statusCode}', uri: address);
    await response.stream.pipe(part.openWrite());
  } finally {
    client.close();
  }
  return part.rename(file.path);
}

Stream<List<int>> _read(File file) =>
    file.path.endsWith('.gz') ? file.openRead().transform(gzip.decoder) : file.openRead();

Future<Wordnet> _wordnet(String id, String folder) async =>
    Wordnet(await utf8.decodeStream(_read(await _source(id, folder))));

Future<void> _make(String id, String folder) async {
  final entry = (await findEntry(id))!, info = entry.info();
  if (entry.canBuild) {
    final client = http.Client();
    try {
      final built = await download(entry, client, fresh: true);
      final packed = GZipCodec(level: 9).encode(built.bytes);
      File('$folder/$id.folio.gz').writeAsBytesSync(packed);
      stdout.writeln(
        '$id: ${_mb(built.bytes.length)} MB, ${_mb(packed.length)} MB packed ${built.warnings}',
      );
    } finally {
      client.close();
    }
    return;
  }
  final file = await _source(id, folder);
  final ImportResult result;
  if (id.startsWith('wikt-')) {
    final import = WiktionaryImport(
      info,
      definitions: sources[id]!.contains('dewiktionary') ? 'de' : 'en',
    );
    await _read(file).transform(utf8.decoder).transform(const LineSplitter()).forEach(import.add);
    result = import.result;
  } else if (id.startsWith('inflection-')) {
    final import = InflectionImport(info);
    await _read(file).transform(utf8.decoder).transform(const LineSplitter()).forEach(import.add);
    result = import.finish();
  } else if (id.startsWith('acai')) {
    final files = TarDecoder().decodeBytes(gzip.decode(await file.readAsBytes()));
    result = importAcai([
      for (final f in files)
        if (f.isFile && RegExp(r'^[^/]+/\w+/json/[^/]+\.json$').hasMatch(f.name))
          utf8.decode(f.readBytes()!),
    ], info);
  } else if (id == 'elementary-lewis') {
    final import = PerseusLexicon(info);
    import.add(await _read(file).transform(utf8.decoder).join());
    result = import.finish();
  } else if (sources[id] == _perseus) {
    final path = RegExp(
      id == 'lsj-full'
          ? r'/lsj/grc\.lsj\.perseus-eng(\d+)\.xml$'
          : r'/ls/lat\.ls\.perseus-eng(2)\.xml$',
    );
    final files = [
      for (final f in TarDecoder().decodeBytes(gzip.decode(await file.readAsBytes())))
        if (path.firstMatch(f.name) case final m? when f.isFile) (int.parse(m[1]!), f),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    final import = PerseusLexicon(info);
    for (final (_, f) in files) {
      import.add(utf8.decode(f.readBytes()!));
    }
    result = import.finish();
  } else {
    result = importWordnet(
      await _wordnet(id, folder),
      info,
      other: await _wordnet(id == 'odenet' ? 'oewn' : 'odenet', folder),
    );
  }
  info.revision = 'sha256:${await sha256.bind(file.openRead()).first}';
  final bytes = result.pack.build(), packed = GZipCodec(level: 9).encode(bytes);
  File('$folder/$id.folio.gz').writeAsBytesSync(packed);
  stdout.writeln(
    '$id: ${result.pack.passageCount} articles, ${_mb(bytes.length)} MB, '
    '${_mb(packed.length)} MB packed ${result.warnings}',
  );
}

String _mb(int bytes) => (bytes / 1e6).toStringAsFixed(1);
