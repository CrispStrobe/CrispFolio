import 'dart:convert';

import 'package:folio_core/folio_core.dart';

import 'report.dart';

const quranMorphologyEdition = 'Quranic Arabic Corpus (morphology, version 0.4)';
const _columns = 'LOCATION\tFORM\tTAG\tFEATURES';

bool isQuranMorphology(String text) =>
    text.substring(0, text.length.clamp(0, 4096)).contains(quranMorphologyEdition);

// Extended Buckwalter, https://corpus.quran.com/java/buckwalter.jsp
// Keep the source's homograph suffix 2 distinct from the unnumbered lemma.
const _ascii = "'>&<}AbptvjHxd*rzs\$SDTZEg_fqklmnhwYyFNKaiu~o^#`{:@\"[;,.!-+%] 2";
const _arabic =
    'ءأؤإئابةتثجحخدذرزسشصضطظعغـفقكلمنهوىيًٌٍَُِّْٰٓٔٱ'
    '\u06dc\u06df\u06e0\u06e2\u06e3\u06e5\u06e6\u06e8\u06ea\u06eb\u06ec\u06ed 2';
final _characters = {for (var i = 0; i < _ascii.length; i++) _ascii[i]: _arabic[i]};

final _address = RegExp(r'^\(([1-9]\d{0,2}):([1-9]\d{0,2}):([1-9]\d{0,2}):([1-9]\d?)\)$');
final _agreement = RegExp(r'^([123]?)([MF]?)([SDP]?)$');

/// Preserve the original feature string and tag as well as searchable features
/// shared with the other editions. A particle named ACC is not accusative case.
Map<String, String> _layers(String tag, String features, String Function(String) arabic) {
  final fields = features.split('|');
  final layers = <String, String>{
    'tag': tag,
    'segment': fields.first,
    'analysis': features,
    'pos': switch (tag) {
      'V' => 'verb',
      'N' || 'IMPN' => 'noun',
      'PN' => 'name',
      'ADJ' => 'adj',
      'PRON' || 'DEM' || 'REL' => 'pron',
      'LOC' || 'T' => 'adv',
      'P' => 'prep',
      'DET' => 'det',
      'CONJ' => 'conj',
      _ => 'ptcl',
    },
  };
  final morph = <String>[if (tag == 'DEM') 'PronType=Dem', if (tag == 'REL') 'PronType=Rel'];
  for (final field in fields.skip(1)) {
    if (field.startsWith('LEM:') || field.startsWith('ROOT:')) {
      layers[field.startsWith('LEM:') ? 'lemma' : 'root'] = arabic(
        field.substring(field.indexOf(':') + 1),
      );
      continue;
    }
    final feature = switch (field) {
      'NOM' => 'Case=Nom',
      'GEN' => 'Case=Gen',
      'ACC' => 'Case=Acc',
      'IMPF' => 'Aspect=Imp',
      'PERF' => 'Aspect=Perf',
      'IMPV' => 'Mood=Imp',
      'ACT' => 'Voice=Act',
      'PASS' => 'Voice=Pass',
      'PCPL' => 'VerbForm=Part',
      'VN' => 'VerbForm=Vnoun',
      'DEF' => 'Definite=Def',
      'MOOD:IND' => 'Mood=Ind',
      'INDEF' => 'Definite=Ind',
      'MOOD:SUBJ' => 'Mood=Sub',
      'MOOD:JUS' => 'Mood=Jus',
      _ => null,
    };
    if (feature != null) morph.add(feature);
    if (_agreement.firstMatch(field.startsWith('PRON:') ? field.substring(5) : field)
        case final match?) {
      if (match[1]!.isNotEmpty) morph.add('Person=${match[1]}');
      if (match[2]!.isNotEmpty) morph.add(match[2] == 'M' ? 'Gender=Masc' : 'Gender=Fem');
      if (match[3]!.isNotEmpty) {
        morph.add(switch (match[3]) {
          'S' => 'Number=Sing',
          'P' => 'Number=Plur',
          _ => 'Number=Dual',
        });
      }
    }
  }
  if (morph.isNotEmpty) layers['morph'] = morph.join('|');
  return layers;
}

/// Read a contiguous sequence starting at 1:1, including all segments of a
/// written word. Multiple stems may belong to a single word.
Iterable<({String ref, int word, int segment, String form, Map<String, String> layers})>
quranSegments(Iterable<String> lines) sync* {
  var sura = 1, ayah = 1, word = 0, segment = 0;
  var hasStem = false;
  for (final (index, line) in lines.indexed) {
    if (line.trim().isEmpty) continue;
    Never invalid() => throw FormatException('Invalid Quran morphology row ${index + 1}');
    String arabic(String value) {
      if (value.trim().isEmpty) invalid();
      final out = StringBuffer();
      for (var i = 0; i < value.length; i++) {
        out.write(_characters[value[i]] ?? invalid());
      }
      return out.toString();
    }

    final fields = line.split('\t');
    if (fields.length != 4 || fields[2].isEmpty) invalid();
    final m = _address.firstMatch(fields[0]) ?? invalid();
    final s = int.parse(m[1]!), a = int.parse(m[2]!), w = int.parse(m[3]!), n = int.parse(m[4]!);
    if (s != sura || a != ayah) {
      if (!hasStem) invalid();
      if (ayah == suras[sura - 1].verses) {
        sura++;
        ayah = 1;
      } else {
        ayah++;
      }
      if (sura > suras.length || s != sura || a != ayah) invalid();
      word = segment = 0;
    }
    if (w != word) {
      if (w != word + 1 || word != 0 && !hasStem) invalid();
      word = w;
      segment = 0;
      hasStem = false;
    }
    if (n != ++segment) invalid();
    final layers = _layers(fields[2], fields[3], arabic);
    switch (layers['segment']) {
      case 'PREFIX':
        if (hasStem) invalid();
      case 'STEM':
        hasStem = true;
      case 'SUFFIX':
        if (!hasStem) invalid();
      default:
        invalid();
    }
    layers['location'] = fields[0].substring(1, fields[0].length - 1);
    // An elided pronominal suffix has grammatical evidence but no glyphs.
    final silent = fields[1].isEmpty && fields[2] == 'PRON' && layers['segment'] == 'SUFFIX';
    yield (
      ref: '$s.$a',
      word: w,
      segment: n,
      form: silent ? '' : arabic(fields[1]),
      layers: layers,
    );
  }
  if (!hasStem) throw const FormatException('Incomplete Quran morphology file');
}

/// An independent, local reading index. Never project these offsets onto a
/// different Arabic spelling or attach them to a translation.
ImportResult importQuranMorphology(String source, PackInfo info) {
  final start = source.indexOf(_columns);
  if (!isQuranMorphology(source) || start < 0) {
    throw const FormatException('Expected Quranic Arabic Corpus morphology version 0.4');
  }
  final header = source.substring(0, start);
  if (!header.contains('Kais Dukes') ||
      !header.contains('Tanzil Quran Text') ||
      !header.contains('GNU General Public License') ||
      !header.contains('Creative Commons BY-ND') ||
      'CHANGING IT IS NOT ALLOWED'.allMatches(header).length != 2 ||
      !header.contains('corpus.quran.com') ||
      !header.contains('tanzil.info')) {
    throw const FormatException('Missing source notices in Quran morphology file');
  }
  final pack = PackBuilder(
    PackInfo.fromJson({
      ...info.toJson(),
      'title': 'Quran · ${info.title}',
      'language': 'ar',
      'references': 'plain',
      'edition': quranMorphologyEdition,
      'licence': 'LicenseRef-Unknown',
      'attribution':
          'Quranic Arabic Corpus © 2011 Kais Dukes, https://corpus.quran.com · '
          'Tanzil.info © 2008–2009, https://tanzil.info · ${info.attribution}',
      'notes': [...info.notes, header],
    }),
  );
  var previous = '', words = 0;
  final lines = const LineSplitter().convert(source.substring(start)).skip(1);
  for (final row in quranSegments(lines)) {
    if (previous != row.ref) pack.passage(previous = row.ref);
    if (row.segment == 1) {
      words++;
    } else {
      pack.lastGap = '';
    }
    pack.token(row.form, layers: row.layers);
  }
  if (pack.passageCount != 6236 || words != 77429 || pack.tokenCount != 128219) {
    throw const FormatException('Incomplete Quran morphology file');
  }
  return ImportResult(pack);
}
