import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:folio_core/folio_core.dart';

/// The spans refer to passage indices, which survive changes in token count.
/// One span is the part of a reading paragraph printed on one physical page.
typedef DreySpan = ({int paragraph, String page, int line});

class DreyProof {
  DreyProof._(this._data, this.spans);

  static const reading = 'drey-1819-unified-reading';
  static const diplomatic = 'drey-1819-unified-diplomatic';
  static bool supports(Pack pack) => const {reading, diplomatic}.contains(pack.info.id);

  static DreyProof? _loaded;

  static Future<DreyProof> load() async {
    if (_loaded case final index?) return index;
    final data =
        jsonDecode(await rootBundle.loadString('assets/drey_proof.json')) as Map<String, dynamic>;
    return _loaded = DreyProof._(data, [
      for (final row in (data['spans'] as List<Object?>).cast<List<Object?>>())
        (paragraph: row[0] as int, page: row[1] as String, line: row[2] as int),
    ]);
  }

  final Map<String, dynamic> _data;
  final List<DreySpan> spans;

  bool matches(Pack pack) {
    final plain = pack.info.id == reading;
    return supports(pack) &&
        pack.info.revision == _data[plain ? 'reading' : 'diplomatic'] &&
        pack.passageCount == _data[plain ? 'paragraphs' : 'lines'];
  }

  List<DreySpan> at(bool plain, int passage) {
    if (plain) return spans.where((s) => s.paragraph == passage).toList();
    return [spans.lastWhere((s) => s.line <= passage)];
  }

  Map<String, dynamic> page(String label) =>
      (_data['pages'] as Map<String, dynamic>)[label] as Map<String, dynamic>;

  Uri image(String label) =>
      Uri.parse('https://crispstrobe.github.io/CrispFolio/readings/drey-1819/v1/$label.png');

  DreySpan nextQuestion(String label) {
    final first = spans.indexWhere((s) => s.page == label);
    for (var i = 1; i < spans.length; i++) {
      final s = spans[(first + i) % spans.length];
      if (s.page != label && page(s.page)['uncertain'] == true) return s;
    }
    return spans[first];
  }
}
