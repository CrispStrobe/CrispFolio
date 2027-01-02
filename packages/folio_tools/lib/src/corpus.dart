import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

import 'import_text.dart';
import 'library.dart';
import 'witness_ocr.dart';

/// A file of the user. [name] may have folders in front.
typedef UserFile = ({String name, Uint8List bytes});

/// What is known of a text: `id`, `title`, `author`, `edition`, `language`,
/// `licence`, `attribution`, `source`, and `base`, the witness whose words the text of a collation has.
const textFacts = [
  'id',
  'title',
  'author',
  'edition',
  'language',
  'licence',
  'attribution',
  'source',
  'base',
];

/// What became of a file.
class Imported {
  Imported(this.file, {this.packs = const [], this.warnings = const {}, this.problem, this.same});

  final String file;
  final List<Uint8List> packs;
  final Map<String, int> warnings;

  /// Why it could not be imported.
  final String? problem;

  /// The id of the text that this file has become before, without a change.
  final String? same;
}

/// Reads a table that describes files: the column `file` and any of
/// [textFacts].
Map<String, Map<String, String>> readManifest(String table) {
  final rows = parseTable(table.replaceAll('\uFEFF', '').trim());
  final names = [for (final n in rows.firstOrNull ?? const <String>[]) n.trim().toLowerCase()];
  final at = names.indexOf('file');
  if (at < 0) {
    throw UserError('The table needs a column "file", and may have ${textFacts.join(', ')}');
  }
  final odd = names.where((n) => n.isNotEmpty && n != 'file' && !textFacts.contains(n));
  if (odd.isNotEmpty) {
    throw UserError('Unknown columns: ${odd.join(', ')}. There are ${textFacts.join(', ')}');
  }
  return {
    for (final row in rows.skip(1))
      if (at < row.length)
        _path(row[at].trim()): {
          for (final (i, n) in names.indexed)
            if (i != at && i < row.length && row[i].trim().isNotEmpty) n: row[i].trim(),
        },
  };
}

String _path(String name) => name.replaceAll(r'\', '/').replaceFirst(RegExp(r'^\./'), '');

/// Maximum total uncompressed bytes accepted when unpacking an archive.
const _maxArchiveBytes = 512 * 1024 * 1024;

/// Unpacks archives that hold several files. Word documents and EPUBs stay.
/// The files of a dictionary for StarDict or of a SWORD module become one, named
/// after its `.ifo` or `.conf`.
Iterable<UserFile> unzipped(Iterable<UserFile> files, {int maxBytes = _maxArchiveBytes}) {
  final all = [for (final f in files) ..._parts(f, maxBytes: maxBytes)];
  final done = <UserFile>{}, out = <UserFile>[];
  for (final f in all) {
    final belongs = belongingTo(f);
    if (belongs == null) continue;
    final archive = Archive();
    for (final part in all.where((o) => identical(o, f) || belongs(o.name))) {
      done.add(part);
      archive.addFile(ArchiveFile.bytes(part.name.split('/').last, part.bytes)..lastModTime = 0);
    }
    // Packed the same way each time, so that a file is known again.
    out.add((
      name: _bundleName(f.name),
      bytes: ZipEncoder().encodeBytes(archive, level: 0, modified: DateTime(2000)),
    ));
  }
  return [
    ...out,
    for (final f in all)
      if (!done.contains(f) && (out.isEmpty || !besideDictionary(f.name))) f,
  ];
}

String _bundleName(String name) {
  final normalized = _path(name);
  if (normalized.toLowerCase().endsWith('/otype.tf')) {
    final parent = normalized.substring(0, normalized.length - '/otype.tf'.length);
    final dir = parent.split('/').last;
    if (dir.isNotEmpty) return '$dir.zip';
  }
  return name;
}

/// Whether [name] is that of the licence or the instructions which come with a
/// dictionary, or of a file that a SWORD module brings along but does not use.
bool besideDictionary(String name) => RegExp(
  r'(^|/)(copying|install|readme|licen[cs]e|authors|news|changelog)(\.(txt|md|html))?$|'
  r'(^|/)(mods\.d|modules/(texts|comments|lexdict|genbook))/',
  caseSensitive: false,
).hasMatch(name.replaceAll(r'\', '/'));

/// If [f] describes a work that is spread over several files, tells by their
/// names which others belong to it.
bool Function(String name)? belongingTo(UserFile f) {
  final name = _path(f.name).toLowerCase();
  if (name == 'otype.tf' || name.endsWith('/otype.tf')) {
    final slash = name.lastIndexOf('/');
    final dir = slash < 0 ? '' : name.substring(0, slash + 1);
    return (other) {
      final path = _path(other).toLowerCase();
      if (!path.endsWith('.tf') || !path.startsWith(dir)) return false;
      return !path.substring(dir.length).contains('/');
    };
  }
  if (name.endsWith('.ifo')) {
    final stem = _starDictStem(f.name);
    return (other) => _starDictStem(other) == stem;
  }
  if (!name.endsWith('.conf')) return null;
  final facts = swordFacts(f.bytes), driver = facts['ModDrv']?.first.toLowerCase();
  final data = facts['DataPath']?.first.replaceFirst(RegExp(r'^\./'), '').toLowerCase();
  if (data == null || driver == null) return null;
  // Except for Bibles and commentaries, it ends with the beginning of the file names.
  final folder = data.endsWith('/') || !RegExp('ld|genbook').hasMatch(driver);
  final start = folder ? '${data.replaceFirst(RegExp(r'/$'), '')}/' : data;
  return (other) {
    final path = '/${_path(other).toLowerCase()}', at = path.indexOf('/$start');
    return at >= 0 && !path.substring(at + 1 + start.length).contains('/');
  };
}

String? _starDictStem(String name) => RegExp(
  r'^(.*)\.(ifo|idx|dict|syn)(\.gz|\.dz)?$',
  caseSensitive: false,
).firstMatch(_path(name))?[1];

Iterable<UserFile> _parts(UserFile f, {int maxBytes = _maxArchiveBytes}) sync* {
  final Archive archive;
  if (_isZip(f.bytes)) {
    archive = ZipDecoder().decodeBytes(f.bytes);
    if (_zipFormat(archive) != null) {
      yield f;
      return;
    }
  } else {
    final tar = _tar(f);
    if (tar == null) {
      yield f;
      return;
    }
    if (tar.length > maxBytes) {
      throw UserError('${f.name} is too large to unpack');
    }
    archive = TarDecoder().decodeBytes(tar);
  }
  // Keep the bundle name, omit indexes and other binary resources.
  final bundle = RegExp(
    r'^(.*\.dictionary)/Contents/(?:Resources/)?Body\.data$',
    caseSensitive: false,
  );
  final bundles = <String>{};
  for (final part in archive) {
    final match = bundle.firstMatch(part.name);
    if (match == null || !part.isFile || part.name.startsWith('__MACOSX/')) continue;
    bundles.add(match[1]!);
  }
  var total = 0;
  for (final part in archive) {
    final name = part.name.split('/').last;
    if (!part.isFile || name.startsWith('.') || part.name.startsWith('__MACOSX/')) continue;
    final bundleName = bundle.firstMatch(part.name)?[1];
    if (bundleName == null && bundles.any((b) => part.name.startsWith('$b/'))) continue;
    if (part.size > maxBytes - total) {
      throw UserError('${f.name} is too large to unpack');
    }
    final content = part.content as List<int>;
    total += content.length;
    if (total > maxBytes) {
      throw UserError('${f.name} is too large to unpack');
    }
    yield (name: bundleName ?? part.name, bytes: Uint8List.fromList(content));
  }
}

/// The archive in a file such as `name.tar.xz`, or null if it is none.
List<int>? _tar(UserFile f) {
  final m = RegExp(
    r'\.(?:tar(?:\.(gz|xz|bz2))?|t(gz|xz|bz2|bz))$',
    caseSensitive: false,
  ).firstMatch(f.name);
  if (m == null) return null;
  return switch ((m[1] ?? m[2])?.toLowerCase()) {
    'gz' => GZipDecoder().decodeBytes(f.bytes),
    'xz' => XZDecoder().decodeBytes(f.bytes),
    'bz2' || 'bz' => BZip2Decoder().decodeBytes(f.bytes),
    _ => f.bytes,
  };
}

bool _isZip(List<int> bytes) => bytes.length > 4 && bytes[0] == 0x50 && bytes[1] == 0x4B;

String? _zipFormat(Archive archive) {
  final names = {for (final p in archive) p.name};
  if (names.contains('word/document.xml')) return 'docx';
  if (isSpreadsheet(archive)) return 'table';
  // What [unzipped] has put together lies in no folder.
  if (names.every((n) => !n.contains('/'))) {
    if (names.any((n) => n.toLowerCase().endsWith('.ifo'))) return 'stardict';
    if (names.any((n) => n.toLowerCase().endsWith('.conf'))) return 'sword';
  }
  if (names.contains('META-INF/container.xml')) return 'epub';
  var otypeCount = 0;
  var hasOslots = false;
  for (final p in archive) {
    if (!p.isFile || p.name.startsWith('__MACOSX/')) continue;
    final base = p.name.split('/').last;
    if (base.startsWith('.')) continue;
    final lower = base.toLowerCase();
    if (lower == 'otype.tf') otypeCount++;
    if (lower == 'oslots.tf') hasOslots = true;
  }
  return otypeCount == 1 && hasOslots ? 'tf' : null;
}

bool _isFolioFile(UserFile file) => file.name.toLowerCase().endsWith('.folio');

/// The format of a file, by its content and its name.
String formatOf(UserFile f) {
  if (_isFolioFile(f)) return 'folio';
  final fileName = f.name.toLowerCase();
  if (fileName.endsWith(witnessOcrSuffix)) return 'witness-ocr';
  if (fileName.endsWith('.fdb')) return 'dictan';
  if (fileName.endsWith('.dictionary') || fileName.split('/').last == 'body.data') {
    return 'dictunifier';
  }
  if (isSpreadsheetFile(f.bytes)) return _tableFormat(readText(f.name, f.bytes));
  if (_isZip(f.bytes)) {
    return _zipFormat(ZipDecoder().decodeBytes(f.bytes)) ??
        (throw UserError('${f.name} is an archive of a kind we do not know'));
  }
  if (f.bytes.length > 4 && ascii.decode(f.bytes.sublist(0, 4), allowInvalid: true) == '%PDF') {
    throw UserError('${f.name} is a PDF. Import it separately with Batch OCR or historical-ocr');
  }
  if (f.name.toLowerCase().endsWith('.tafsir.json')) return 'tafsir';
  final guess = guessFormat(readText(f.name, f.bytes));
  if (const {
    'qac',
    'eqtb',
    'shamela',
    'tuk-tei',
    'syriaca-tei',
    'tanzil-xml',
    'tanzil-txt',
    'qul-json',
    'alquran-cloud',
    'quran-csv',
    'collation',
  }.contains(guess)) {
    return guess;
  }
  final ending = f.name.split('.').last.toLowerCase();
  return switch (ending) {
    'md' || 'markdown' when guess == 'text' => 'markdown',
    'csv' || 'tsv' || 'tab' || 'jsonl' || 'ndjson' => _tableFormat(readText(f.name, f.bytes)),
    _ => guess,
  };
}

/// In a collation, the columns or the rows have much the same words. A text and its translations do not.
String _tableFormat(String source) => readCollation(source) == null ? 'table' : 'collation';

/// The signs of the witnesses if [f] is a collation, else nothing. With [sure], the user says that it is one.
List<String> witnessesIn(UserFile f, {bool sure = false}) {
  try {
    if (!sure && formatOf(f) != 'collation') return const [];
    return readCollation(readText(f.name, f.bytes), sure: sure)?.witnesses ?? const [];
  } on Exception {
    // The import says what is wrong with the file.
    return const [];
  }
}

/// Imports many files, one after the other, in the order given. A file that
/// fails does not stop the others.
///
/// What is known of a text comes, in this order, from its line in [manifest],
/// from the [facts] given for all, from the file itself, and from its name.
/// Files that [library] already has in the same state are left alone.
class CorpusImport {
  CorpusImport(
    this.library, {
    this.format = 'auto',
    this.manifest = const {},
    this.facts = const {},
    this.entities,
    this.codes,
    this.footnotes,
    this.prefix = '',
    this.again = false,
    this.replace = true,
    this.preserveGraph = false,
  });

  final Library library;
  final String format;
  final Map<String, Map<String, String>> manifest;
  final Map<String, String> facts;
  final String? entities, codes;

  /// The file with the footnotes, for a single TUSTEP text.
  final String? footnotes;

  /// What the ids begin with that are made from file names.
  final String prefix;

  /// Whether to import files that have not changed.
  final bool again;

  /// Whether a file takes the place of the text made from a file of the same
  /// name before. Otherwise both stay.
  final bool replace;

  /// Whether TEI, ALTO, and PAGE XML imports also write native `FOLIO1` `graph.*` sections.
  final bool preserveGraph;

  /// The text that [file] would replace.
  PackInfo? earlier(UserFile file) {
    if (_isWitnessOcr(file)) {
      try {
        return _ids[WitnessOcrJob.parse(readText(file.name, file.bytes)).info.id];
      } on FormatException {
        return null;
      }
    }
    if (_isPack(file)) {
      try {
        return _ids[Pack.open(file.bytes).info.id];
      } on FormatException {
        return null;
      }
    }
    final own = manifest[_path(file.name)] ?? const {};
    final there = _ids[_base(_path(file.name), own)];
    return there?.source == (own['source'] ?? facts['source'] ?? _path(file.name)) ? there : null;
  }

  String _base(String name, Map<String, String> own) =>
      own['id'] ??
      facts['id'] ??
      idFrom('$prefix${name.split('/').last.replaceFirst(RegExp(r'\.[^.]*$'), '')}');

  late final _ids = {for (final p in library.packs) p.id: p};
  final _taken = <String>{};

  Imported add(UserFile file) {
    try {
      return _add(file);
    } on UserError catch (e) {
      return Imported(file.name, problem: e.message);
    } on FormatException catch (e) {
      return Imported(file.name, problem: e.message);
    } on Exception catch (e) {
      return Imported(file.name, problem: '$e');
    }
  }

  bool _isPack(UserFile file) => format == 'folio' || (format == 'auto' && _isFolioFile(file));

  bool _isWitnessOcr(UserFile file) =>
      format == 'witness-ocr' ||
      (format == 'auto' && file.name.toLowerCase().endsWith(witnessOcrSuffix));

  Imported _add(UserFile file) {
    if (_isWitnessOcr(file)) {
      final job = WitnessOcrJob.parse(readText(file.name, file.bytes));
      final revision = 'sha256:${sha256.convert(file.bytes)}';
      if (_ids[job.info.id]?.revision == revision && !again) {
        return Imported(file.name, same: job.info.id);
      }
      final id = _free(job.info.id, fixed: replace);
      final converted = job.toPack(id: id, revision: revision);
      if (converted.pack.tokenCount == 0) throw UserError('No text found in this file');
      final bytes = converted.pack.build();
      _taken.add(id);
      return Imported(file.name, packs: [bytes], warnings: converted.warnings);
    }
    if (_isPack(file)) {
      final pack = Pack.open(file.bytes);
      final base = pack.info.id;
      if (!RegExp(r'^[a-z0-9][a-z0-9._-]*$').hasMatch(base)) {
        throw UserError('"$base" is not a valid pack id');
      }
      final id = _free(base, fixed: replace);
      final bytes = id == pack.info.id
          ? file.bytes
          : PackBuilder.from(
              pack,
              info: PackInfo.fromJson({...pack.info.toJson(), 'id': id}),
            ).build();
      _taken.add(id);
      return Imported(file.name, packs: [bytes]);
    }
    final name = _path(file.name), short = name.split('/').last;
    final own = manifest[name] ?? manifest[short] ?? const {};
    final base = _base(name, own);
    if (!RegExp(r'^[a-z0-9][a-z0-9._-]*$').hasMatch(base)) {
      throw UserError('"$base" is not an id: use a-z, 0-9, "-", "_" and "."');
    }
    // Avoid expanding a large typed byte buffer into a list of boxed integers.
    final leading = own['base'] ?? facts['base'];
    final input = footnotes == null && leading == null && !preserveGraph
        ? file.bytes
        : [
            ...file.bytes,
            ...utf8.encode('${footnotes ?? ''}${leading ?? ''}${preserveGraph ? ':graph' : ''}'),
          ];
    final revision = 'sha256:${sha256.convert(input)}';
    if (_ids[base]?.revision == revision && !again) return Imported(file.name, same: base);
    final kind = format != 'auto'
        ? format
        : footnotes != null
        ? 'tustep'
        : formatOf(file);
    final warnings = <String, int>{};
    ImportResult Function(PackInfo)? make;
    ParallelTexts? parallel;
    var about = const <String, String>{}, dictionary = kind == 'stardict';
    switch (kind) {
      case 'docx':
        (make, about) = readDocx(file.bytes);
      case 'epub':
        (make, about) = readEpub(file.bytes);
      case 'html':
        (make, about) = readHtml(readText(file.name, file.bytes));
      case 'markdown':
        (make, about) = readMarkdown(readText(file.name, file.bytes));
      case 'table':
        parallel = readTable(
          readText(file.name, file.bytes),
          language: own['language'] ?? facts['language'] ?? '',
        );
      case 'tmx':
        parallel = readTmx(readText(file.name, file.bytes));
      case 'dictan':
        dictionary = true;
        (make, about) = readDictan(file.bytes);
      case 'dictunifier':
        dictionary = true;
        final pair = RegExp(
          r'_(lat|la|de|grc|gr)-[a-z]+\.dictionary$',
          caseSensitive: false,
        ).firstMatch(short);
        if (pair != null) {
          final code = pair[1]!.toLowerCase();
          about = {'language': code == 'gr' ? 'grc' : code};
        }
        make = (info) => importDictUnifier(file.bytes, info);
      case 'stardict' || 'sword':
        if (!_isZip(file.bytes)) throw UserError('Choose all files of ${file.name} together');
        final parts = {
          for (final p in ZipDecoder().decodeBytes(file.bytes)) p.name: p.readBytes()!,
        };
        (make, about) = kind == 'sword' ? readSword(parts) : readStarDict(parts);
      case 'tf':
        if (!_isZip(file.bytes)) {
          throw UserError('Bundle .tf feature files (including otype.tf and oslots.tf) in a .zip');
        }
        make = (info) => importTextFabricZip(file.bytes, info);
      default:
        final source = readText(file.name, file.bytes);
        if (kind == 'qac') about = const {'language': 'ar'};
        if (kind == 'tei') about = describeTei(source);
        if (kind == 'alto' || kind == 'page') about = describeManuscriptXml(source);
        if (kind == 'tei' && isTeiDictionary(source)) {
          dictionary = true;
          about = {...about}..remove('language');
          if (teiDictionaryLanguage(source) case final l?) about['language'] = l;
        }
        make = (info) => importText(
          kind,
          source,
          info,
          entities: entities,
          codes: codes,
          footnotes: footnotes,
          base: leading,
          preserveGraph: preserveGraph,
        );
    }
    // Names such as `lat-deu` say which language is explained.
    if (dictionary && !about.containsKey('language')) {
      final pair = RegExp(r'(?:^|-)([a-z]{3})-[a-z]{3}(?![a-z])').firstMatch(short);
      if (pair != null) about = {...about, 'language': pair[1]!};
    }
    final known = {
      for (final MapEntry(:key, :value) in about.entries)
        if (key != 'licence') key: value,
      ...facts,
      ...own,
    };
    if (parallel != null && parallel.languages.first.isEmpty) {
      final sample = parallel.rows.take(200).map((r) => r.$2.first).join(' ');
      parallel = ParallelTexts([
        _language(known, sample, file.name),
        ...parallel.languages.skip(1),
      ], parallel.rows);
    }

    final given = own['licence'] ?? facts['licence'];
    final licence = given != null
        ? licenceIn(given) ?? Licence.parse(given)
        : _licence(about['licence'] ?? '', warnings);
    PackInfo info(String id, String language) => PackInfo(
      id: id,
      title: known['title'] ?? short.replaceFirst(RegExp(r'\.[^.]*$'), ''),
      author: known['author'],
      edition: known['edition'],
      language: language,
      licence: licence,
      attribution: known['attribution'] ?? short,
      source: known['source'] ?? name,
      revision: revision,
    );

    final id = _free(
      base,
      fixed: known.containsKey('id') || replace && _ids[base]?.source == (known['source'] ?? name),
    );
    final packs = <Uint8List>[];
    void keep(ImportResult result) {
      if (result.pack.tokenCount == 0) throw UserError('No text found in this file');
      result.warnings.forEach((w, n) => warnings[w] = (warnings[w] ?? 0) + n);
      packs.add(result.pack.build());
    }

    if (parallel != null) {
      for (final (i, language) in parallel.languages.indexed) {
        final short = language.split('-').first;
        if (parallel.rows.every((r) => r.$2[i].trim().isEmpty)) continue;
        keep(parallel.of(i, info(i == 0 ? id : '$id-$short', i == 0 ? language : short)));
      }
      if (packs.isEmpty) throw UserError('No text found in this file');
    } else {
      // The words of a dictionary may be explained in another language.
      final sample = known['language'] != null || dictionary
          ? ''
          : _start(Pack.open(make!(info(id, 'und')).pack.build()));
      keep(make!(info(id, _language(known, sample, file.name))));
    }
    _taken.add(id);
    return Imported(file.name, packs: packs, warnings: warnings);
  }

  static String _start(Pack pack) => pack.text(0, pack.tokenCount < 3000 ? pack.tokenCount : 3000);

  static String _language(Map<String, String> known, String sample, String file) {
    final said = known['language']?.trim().toLowerCase();
    if (said != null && said.isNotEmpty) {
      const long = {
        'lat': 'la', 'deu': 'de', 'ger': 'de', 'eng': 'en', 'fra': 'fr', 'fre': 'fr', //
        'heb': 'he', 'ara': 'ar', 'per': 'fa', 'fas': 'fa', 'ita': 'it', 'spa': 'es', 'nld': 'nl',
        'ell': 'el', 'gre': 'el', 'tur': 'tr', 'por': 'pt', 'pol': 'pl', 'rus': 'ru', 'swe': 'sv',
        'dan': 'da', 'fin': 'fi', 'ces': 'cs', 'hun': 'hu', 'swa': 'sw', 'gle': 'ga', 'cym': 'cy',
      };
      // `de-DE` says more than we need; `la-x-medieval` does not.
      final plain = said.replaceFirst(RegExp(r'-[a-z]{2}$'), '');
      return long[plain] ?? plain;
    }
    return guessLanguage(sample) ??
        (throw UserError('Say which language $file is in, such as --language=la'));
  }

  /// The licence a file names. One we do not know allows nothing.
  static Licence _licence(String said, Map<String, int> warnings) {
    final found = licenceIn(said), short = said.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (found == null && short.isNotEmpty) {
      final start = short.length > 80 ? '${short.substring(0, 80)}…' : short;
      warnings['licence we do not know, so only for your own use: $start'] = 1;
    }
    return found ?? Licence.parse('LicenseRef-Unknown');
  }

  /// An id that no other text has. A text whose file has changed keeps its own.
  String _free(String base, {required bool fixed}) {
    if (!_taken.contains(base) && (fixed || !_ids.containsKey(base))) return base;
    for (var n = 2; ; n++) {
      if (!_taken.contains('$base-$n') && !_ids.containsKey('$base-$n')) return '$base-$n';
    }
  }
}

/// Makes an id from a title or a file name.
String idFrom(String name) {
  const plain = {'ä': 'ae', 'ö': 'oe', 'ü': 'ue', 'ß': 'ss', 'æ': 'ae', 'œ': 'oe'};
  var id = compose(name).toLowerCase().split('').map((c) => plain[c] ?? c).join();
  id = String.fromCharCodes(decompose(id).where((r) => !isMark(r)));
  id = id.replaceAll(RegExp('[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
  if (id.length > 40) id = id.substring(0, 40).replaceFirst(RegExp(r'-+$'), '');
  return id.isEmpty ? 'text' : id;
}
