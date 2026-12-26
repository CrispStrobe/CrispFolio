/// Attach optional contextual suggestions without changing any source text.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';

import 'export.dart';

const _checkpoint = '8c4f14f11b596eda81eae5f5dc42840a8965bb44228bdc6cb236444527a4c729';
const _research = {
  'contextScore',
  'prc0',
  'prc1',
  'prc1.5',
  'prc2',
  'prc3',
  'enc0',
  'enc1',
  'enc2',
  'stt',
};

void main(List<String> args) {
  if (args.length != 3) {
    stderr.writeln('Usage: dart run tool/arabic_camelbert/annotate.dart PACK SUGGESTIONS OUTPUT');
    exitCode = 64;
    return;
  }
  final output = File(args.last);
  if (output.existsSync()) throw FileSystemException('Choose a new output file', output.path);
  final pack = Pack.open(File(args.first).readAsBytesSync());
  final data = jsonDecode(File(args[1]).readAsStringSync()) as Map<String, dynamic>;
  final digest = sha256.convert(utf8.encode('${exportJson(pack, ['--all'])}\n')).toString();
  final rows = data['indices'];
  if (!const {'ar', 'ara'}.contains(pack.info.language.split('-').first) ||
      data['schema'] != 1 ||
      data['model'] != _checkpoint ||
      data['target'] != digest ||
      rows is! List<dynamic> ||
      rows.length != pack.passageCount ||
      ![
        data['training'],
        data['labels'],
      ].every((v) => v is String && RegExp(r'^[0-9a-f]{64}$').hasMatch(v))) {
    throw const FormatException('Expected suggestions for this exact edition and candidate order');
  }
  final layer = pack.layer('camelCandidates')!, words = pack.layer('text')!;
  final result = List.filled(pack.tokenCount, '');
  var count = 0;
  for (var p = 0; p < pack.passageCount; p++) {
    final row = rows[p];
    if (row is! List<dynamic> || row.length != pack.end(p) - pack.start(p)) {
      throw FormatException('Wrong token count at ${pack.refs[p]}');
    }
    for (var i = pack.start(p); i < pack.end(p); i++) {
      final index = row[i - pack.start(p)];
      final raw = layer.value(i);
      final list = raw.isEmpty
          ? <Map<String, dynamic>>[]
          : (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
      final source = words.value(i);
      if (index != null) {
        if (index is! int ||
            index < 0 ||
            index >= list.length ||
            source.runes.any(isMark) ||
            list[index]['diac'] is! String ||
            list[index]['diac'] == source ||
            !sameArabicLetters(source, list[index]['diac'] as String)) {
          throw FormatException('Invalid suggestion at token $i');
        }
        count++;
      }
      for (final (j, reading) in list.indexed) {
        reading.removeWhere((key, _) => _research.contains(key) || key == 'ca');
        if (index == j) reading['ca'] = true;
      }
      if (list.isNotEmpty) result[i] = jsonEncode(list);
    }
  }
  if (count == 0) throw const FormatException('No compatible suggestions');
  final notes = [
    ...pack.info.notes,
    'Experimental candidate suggestions using CAMeL-Lab CAMeLBERT-CA (fee5a451, Apache-2.0) '
        'and al-Ghazālī, al-Munqidh (OpenITI Shamela0009246, CC BY-NC-SA 4.0, '
        'https://creativecommons.org/licenses/by-nc-sa/4.0/). '
        'Training export SHA-256 ${data['training']}, labels SHA-256 ${data['labels']}.',
  ];
  final builder = PackBuilder.from(pack, info: pack.info.withNotes(notes))
    ..layer('camelCandidates', result);
  output.writeAsBytesSync(builder.build());
  stdout.writeln('Attached $count optional suggestions to ${pack.tokenCount} tokens.');
}
