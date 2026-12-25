import 'package:folio_core/folio_core.dart' show CitedPlace;

/// Finds out which places the citations of the Perseus dictionaries mean. Their
/// files give most of them an address, `urn:cts:greekLit:tlg0012.tlg001:24:83`,
/// but it follows the printed citation, which may count differently from the text.
class PerseusPlaces {
  /// The first section of each chapter of Cicero, as far as citations tell.
  final _chapters = <String, Map<String, int>>{};

  /// Those of Cicero that have books, or are several speeches.
  final _divided = <String>{};

  (String, String)? _before;

  /// Learns from all citations of [source] how Cicero's chapters and sections
  /// belong together: `4.14.33` has both, `4.14` only the chapter.
  void learn(String source) {
    final counts = <String, (int, int)>{};
    final found = [
      for (final m in _address.allMatches(source))
        if (_countsOn('${m[1]}')) ('${m[1]}', _parts('${m[2]}')),
    ];
    for (final (work, parts) in found) {
      final (three, all) = counts[work] ?? (0, 0);
      counts[work] = (three + (parts.length == 3 ? 1 : 0), all + 1);
    }
    for (final MapEntry(key: work, value: (three, all)) in counts.entries) {
      if (three * 4 > all) _divided.add(work);
    }
    for (final (work, parts) in found) {
      if (parts.length != (_divided.contains(work) ? 3 : 2)) continue;
      final section = int.tryParse(parts.last);
      if (section == null) continue;
      _chapters
          .putIfAbsent(work, () => {})
          .update(
            parts.take(parts.length - 1).join('.'),
            (n) => n < section ? n : section,
            ifAbsent: () => section,
          );
    }
  }

  /// Forgets the place before, at the beginning of an article.
  void begin() => _before = null;

  /// The work and the place, as [CitedPlace] has them, of a citation with the
  /// [address] of the file and the [printed] text. Null if that is not known.
  (String, String)? place(String address, String printed) {
    final m = _whole.firstMatch(address);
    if (m == null) return null;
    final parts = _parts(m[2]!);
    if (parts.isEmpty) return null;
    final chapter = parts.length < 2 ? 0 : int.tryParse(parts.first) ?? 0;
    final work = switch (m[1]!) {
      // Liddell and Scott's Wisdom has the number of the Psalms of Solomon.
      'tlg0527.tlg035' => 'tlg0527.tlg033',
      // Jude has one chapter and Ecclesiastes twelve. What goes beyond is from
      // Judges and Ecclesiasticus, which are shortened alike.
      'tlg0031.tlg026' when chapter > 1 => 'tlg0527.tlg009',
      'tlg0527.tlg030' when chapter > 12 => 'tlg0527.tlg034',
      final work => work,
    };
    var ref = parts.join('.');
    final before = _before;
    if (parts.length == 1 &&
        _number.hasMatch(printed.trim()) &&
        before != null &&
        before.$1 == work) {
      // In `24.80, 83` the second has its book from the first.
      final whole = before.$2.split('.');
      if (whole.length == 2 && !before.$2.contains(RegExp('[§#(]'))) ref = '${whole.first}.$ref';
    }
    final counted = _counted(work, ref, printed);
    if (counted == null) return null;
    return _before = (work, counted);
  }

  String? _counted(String work, String ref, String printed) {
    final parts = ref.split('.');
    if (work == 'phi0978.phi001') {
      // Pliny has old chapters too. Only § and the Greek dictionary mean sections.
      final isSection = printed.contains('§') || printed.contains('HN') || parts.length == 1;
      return isSection && parts.length == 2 ? '${parts.first}.§${parts.last}' : null;
    }
    if (_plays.hasMatch(work)) {
      final prologue = _prologue.firstMatch(printed)?[1];
      if (prologue != null) return prologue;
      return parts.length == 3 && int.tryParse(parts.last) != null
          ? '${parts[0]}.${parts[1]}.#${parts[2]}'
          : ref;
    }
    if (!_countsOn(work)) return ref;
    final levels = _divided.contains(work) ? 3 : 2;
    final above = levels == 3 && parts.length > 1 ? '${parts.first}.' : '';
    if (parts.length == levels) {
      return '$above(${parts[levels - 2]}).${parts.last}';
    }
    if (parts.length != levels - 1) return null;
    if (printed.contains('§')) return ref;
    final section = _chapters[work]?[ref];
    return section == null ? null : '$above(${parts.last}).$section';
  }

  /// Whether sections are counted on from chapter to chapter. So they are in
  /// Cicero, but not in his letters, and those against Verres have the section.
  static bool _countsOn(String work) =>
      work.startsWith('phi0474.') &&
      !const {'phi005', 'phi056', 'phi057', 'phi058', 'phi059'}.contains(work.substring(8));

  /// `Rosc:29:80` and `fr::2:15:5` have a word before the numbers, and `39(40).2`
  /// gives in brackets how others count.
  static List<String> _parts(String place) => [
    for (final (i, p) in place.split(':').indexed)
      if (p.isNotEmpty && (i > 0 || p.contains(RegExp(r'\d')) || p.startsWith('prol')))
        p.replaceAll(RegExp(r'\([^)]*\)|[\s=+()\[\]]'), ''),
  ];

  static final _address = RegExp(r'n="urn:cts:\w+:(\w+\.\w+)(?:\.[\w-]+)?:([^"]+)"');
  static final _whole = RegExp(r'^urn:cts:\w+:(\w+\.\w+)(?:\.[\w-]+)?:(.+)$');
  static final _number = RegExp(r'^\d+[a-z]?$');

  /// Plautus and Terence.
  static final _plays = RegExp(r'^phi(?:0119|0134)\.');
  static final _prologue = RegExp(r'prol\.? (\d+)');
}
