import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:folio_core/folio_core.dart';

/// The spans refer to passage indices, which survive changes in token count.
/// One span is the part of a reading paragraph printed on one physical page.
typedef ScanSpan = ({int paragraph, String page, int line});

class ScanProof {
  ScanProof._(this._data, this.spans);

  String? get localId => _data['localId'] as String?;
  bool get wholePage => _data['wholePage'] == true;
  String get readingId => localId == null ? reading : '$localId-reading';
  String get diplomaticId => localId ?? diplomatic;
  late final hasQuestions = spans.any((s) => page(s.page)['uncertain'] == true);

  static const reading = 'drey-1819-unified-reading';
  static const diplomatic = 'drey-1819-unified-diplomatic';
  static bool supports(Pack pack) => const {reading, diplomatic}.contains(pack.info.id);

  static ScanProof? _loaded;

  static Future<ScanProof> load() async {
    if (_loaded case final index?) return index;
    final data =
        jsonDecode(await rootBundle.loadString('assets/drey_proof.json')) as Map<String, dynamic>;
    return _loaded = ScanProof.fromJson(data);
  }

  factory ScanProof.fromJson(Map<String, dynamic> data) {
    return ScanProof._(data, [
      for (final row in (data['spans'] as List<Object?>).cast<List<Object?>>())
        (paragraph: row[0] as int, page: row[1] as String, line: row[2] as int),
    ]);
  }

  final Map<String, dynamic> _data;
  final List<ScanSpan> spans;

  bool matches(Pack pack) {
    final plain = pack.info.id == readingId;
    return (plain || pack.info.id == diplomaticId) &&
        pack.info.revision == _data[plain ? 'reading' : 'diplomatic'] &&
        pack.passageCount == _data[plain ? 'paragraphs' : 'lines'];
  }

  late final _byParagraph = () {
    final result = <int, List<ScanSpan>>{};
    for (final span in spans) {
      (result[span.paragraph] ??= []).add(span);
    }
    return result;
  }();

  List<ScanSpan> at(bool plain, int passage) {
    if (plain) return _byParagraph[passage]!;
    var lo = 0, hi = spans.length;
    while (lo + 1 < hi) {
      final mid = (lo + hi) ~/ 2;
      if (spans[mid].line <= passage) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    return [spans[lo]];
  }

  Map<String, dynamic> page(String label) =>
      (_data['pages'] as Map<String, dynamic>)[label] as Map<String, dynamic>;

  Uri image(String label) =>
      Uri.parse('https://crispstrobe.github.io/CrispFolio/readings/drey-1819/v1/$label.png');

  ScanSpan nextQuestion(String label) {
    final first = spans.indexWhere((s) => s.page == label);
    for (var i = 1; i < spans.length; i++) {
      final s = spans[(first + i) % spans.length];
      if (s.page != label && page(s.page)['uncertain'] == true) return s;
    }
    return spans[first];
  }
}
