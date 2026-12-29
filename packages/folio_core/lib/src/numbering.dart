import 'line_groups.dart';
import 'numbering.g.dart';
import 'pack.dart';
import 'vetera_sections.dart';
import 'source_recensions.dart';

/// How an edition counts biblical verses, compared with the Hebrew and Greek
/// texts. English Bibles, for example, begin Malachi 4 where the Hebrew has
/// 3:19, and count the titles of psalms as verse 0.
///
/// Some editions mix two ways, book by book: `eng;PSA,MIC=original` counts like
/// an English Bible except in Psalms and Micah.
class Numbering {
  Numbering._mixed(this._usual, this._books);

  Numbering._(String rules) : _usual = null, _books = const {} {
    for (final rule in rules.split(';')) {
      final [book, chapter, verse, count, book2, chapter2, verse2] = rule.split(' ');
      for (var i = 0; i < int.parse(count); i++) {
        final here = '$book.$chapter.${int.parse(verse) + i}';
        final original = '$book2.$chapter2.${int.parse(verse2) + i}';
        _original.putIfAbsent(here, () => []).add(original);
        _here.putIfAbsent(original, () => []).add(here);
      }
    }
  }

  /// `eng`, `lxx`, `vul` or `original`, which null also stands for.
  static Numbering? named(String? name) {
    if (name == null || name == 'original') return null;
    return _known[name] ??= () {
      final parts = name.split(';');
      if (parts.length == 1) {
        return Numbering._(
          numberings[name] ?? (throw FormatException('Unknown verse numbering "$name"')),
        );
      }
      return Numbering._mixed(named(parts.first), {
        for (final part in parts.skip(1))
          for (final book in part.split('=').first.split(',')) book: named(part.split('=').last),
      });
    }();
  }

  static final _known = <String, Numbering>{};

  final Numbering? _usual;
  final Map<String, Numbering?> _books;
  bool get _mixes => _usual != null || _books.isNotEmpty;

  /// The way the book of [ref] is counted. No verse moves to another book.
  Numbering? _for(String ref) {
    final dot = ref.indexOf('.');
    final book = dot < 0 ? ref : ref.substring(0, dot);
    return _books.containsKey(book) ? _books[book] : _usual;
  }

  final _original = <String, List<String>>{}, _here = <String, List<String>>{};

  /// Raw remapping to original refs, or null when [ref] is unchanged.
  List<String>? _mappedToOriginal(String ref) =>
      _mixes ? _for(ref)?._mappedToOriginal(ref) : _original[ref];

  /// Raw remapping from original refs, or null when [ref] is unchanged.
  List<String>? _mappedFromOriginal(String ref) =>
      _mixes ? _for(ref)?._mappedFromOriginal(ref) : _here[ref];

  /// What [ref] of this edition is called in the original texts.
  List<String> toOriginal(String ref) => _mappedToOriginal(ref) ?? [ref];

  /// What [ref] of the original texts is called in this edition.
  List<String> fromOriginal(String ref) => _mappedFromOriginal(ref) ?? [ref];
}

final _alongsideCache = Expando<Expando<Map<int, List<int>>>>();

/// The passages of [other] that hold the same text as [passage] of [pack].
/// Differences in counting biblical verses are allowed for, and titles of
/// psalms that an edition prints within the first verse. If [other] is divided
/// less finely, it is the passage that [passage] is a part of: 5.47 for 5.47.2, 5.40-50 for 5.47, or the group of
/// lines from 35 on for line 37 ([LineGroups]).
List<int> alongside(Pack pack, int passage, Pack other) {
  final byOther = _alongsideCache[pack] ??= Expando<Map<int, List<int>>>();
  final cache = byOther[other] ??= <int, List<int>>{};
  final cached = cache[passage];
  if (cached != null) return cached;
  final result = _computeAlongside(pack, passage, other);
  return cache[passage] = result.isEmpty ? const [] : List.unmodifiable(result);
}

List<int> _computeAlongside(Pack pack, int passage, Pack other) {
  if (LineGroups.of(pack, other) case final groups?) {
    final out = <int>{};
    for (final g in groups.within(pack.start(passage), pack.end(passage))) {
      for (var q = other.passageOf(g.otherFrom); q <= other.passageOf(g.otherTo - 1); q++) {
        if (other.end(q) > other.start(q)) out.add(q);
      }
    }
    return out.toList();
  }
  return besideByNumber(pack, passage, other);
}

/// Whether [other] has at least one passage corresponding to [passage] of [pack].
bool hasAlongside(Pack pack, int passage, Pack other) {
  final cached = _alongsideCache[pack]?[other]?[passage];
  if (cached != null) return cached.isNotEmpty;
  if (LineGroups.of(pack, other) == null &&
      !isSourceRecensionPair(pack.info, other.info) &&
      !isVeteraSectionPair(pack.info, other.info)) {
    final ref = pack.refs[passage];
    if (pack.info.references != 'bible' || pack.info.numbering == other.info.numbering) {
      if (other.findExact(ref) != null) return true;
    } else if (!(ref.startsWith('PSA.') && ref.endsWith('.1'))) {
      final fromNum = Numbering.named(pack.info.numbering);
      final toNum = Numbering.named(other.info.numbering);
      if (fromNum?._mappedToOriginal(ref) == null &&
          toNum?._mappedFromOriginal(ref) == null &&
          other.findExact(ref) != null) {
        return true;
      }
    }
  }
  return alongside(pack, passage, other).isNotEmpty;
}

/// [alongside] as the references of the two passages have it.
List<int> besideByNumber(Pack pack, int passage, Pack other) {
  if (isSourceRecensionPair(pack.info, other.info)) {
    return [?sourceRecensionAt(pack, passage, other)];
  }
  if (isVeteraSectionPair(pack.info, other.info)) {
    return [?veteraSectionAt(pack, passage, other)];
  }
  final ref = pack.refs[passage];
  if (pack.info.references != 'bible' || pack.info.numbering == other.info.numbering) {
    final found = other.find(ref);
    if (found.isNotEmpty || pack.info.references == 'bible') return found;
    if (other.spanning(ref) case final several?) return [several];
    if (Pack.spanOf(ref) case (final section, final from, final to)) {
      final above = section.isEmpty ? '' : '$section.';
      final own = <int>[];
      for (var n = from; n <= to; n++) {
        final key = '$above$n';
        if (other.findExact(key) case final exact?) {
          own.add(exact);
        } else {
          own.addAll(other.find(key));
        }
      }
      if (own.isNotEmpty) return own;
    }
    for (var dot = ref.lastIndexOf('.'); dot > 0; dot = ref.lastIndexOf('.', dot - 1)) {
      final prefix = ref.substring(0, dot);
      if (other.findExact(prefix) case final larger?) return [larger];
      // Otherwise they are its neighbours, and it is missing there.
      if (other.find(prefix).isNotEmpty) return const [];
    }
    return const [];
  }
  final title = ref.startsWith('PSA.') && ref.endsWith('.1')
      ? '${ref.substring(0, ref.length - 1)}0'
      : null;
  if (title == null) {
    final fromNum = Numbering.named(pack.info.numbering);
    final toNum = Numbering.named(other.info.numbering);
    if (fromNum?._mappedToOriginal(ref) == null && toNum?._mappedFromOriginal(ref) == null) {
      return other.find(ref);
    }
  }
  return {
    for (final r in [
      if (title != null && pack.findExact(title) == null && pack.find(title).isEmpty)
        ...correspondingRefs(title, pack.info, other.info),
      ...correspondingRefs(ref, pack.info, other.info),
    ])
      ...switch (other.find(r)) {
        [] when r.startsWith('PSA.') && r.endsWith('.0') => other.find(
          '${r.substring(0, r.length - 1)}1',
        ),
        final found => found,
      },
  }.toList();
}

/// The passages of [pack] that [other] has as a single one, if [passage] is one
/// of several. Otherwise null.
List<int>? partsBeside(Pack pack, int passage, Pack other) {
  if (LineGroups.of(pack, other) case final groups?) {
    final from = pack.start(passage), to = pack.end(passage);
    if (groups.within(from, to) case [final g] when g.from <= from && g.to >= to) {
      final first = pack.passageOf(g.from), last = pack.passageOf(g.to - 1);
      // Those that go on into another group are read with both.
      final parts = [
        for (var p = first; p <= last; p++)
          if (pack.start(p) >= g.from && pack.end(p) <= g.to) p,
      ];
      if (parts.length > 1) return parts;
    }
    return null;
  }
  if (alongside(pack, passage, other) case [final whole]) {
    final ref = other.refs[whole];
    if (Pack.spanOf(ref) != null) {
      final parts = besideByNumber(other, whole, pack);
      return parts.length > 1 && parts.contains(passage) ? parts : null;
    }
    if (pack.refs[passage].startsWith('$ref.')) {
      // What the other text has itself, such as a heading, is not among them.
      final own = {for (final q in other.childrenOf(ref)) other.refs[q]};
      return [
        for (final p in pack.find(ref))
          if (!own.contains(pack.refs[p])) p,
      ];
    }
  }
  return null;
}

/// The references in [to] for [ref] in [from].
List<String> correspondingRefs(String ref, PackInfo from, PackInfo to) {
  // A commentary counts verses as the edition does that it explains.
  final biblical = const {'bible', 'commentary', 'crossrefs'}.contains(from.references);
  if (!biblical || from.numbering == to.numbering) return [ref];
  final there = Numbering.named(to.numbering);
  final original = Numbering.named(from.numbering)?.toOriginal(ref) ?? [ref];
  return [
    for (final r in original) ...(there?.fromOriginal(r) ?? [r]),
  ];
}
