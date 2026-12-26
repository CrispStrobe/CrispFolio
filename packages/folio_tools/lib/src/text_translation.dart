import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart' show addPassage, noteOf;

import 'guide.dart';
import 'library.dart';
import 'machine.dart';
import 'services.dart';

/// Why a translation may be wrong. Programs can see these without knowing the
/// languages; that nothing is found does not mean that all is well.
enum Doubt {
  same('words of the original stand in it untranslated'),
  repeats('it repeats itself'),
  length('it is much longer or shorter than others'),
  numbers('a number is missing'),
  script('it is in the wrong script'),
  glossary('a word of the glossary is missing'),
  meaning('it seems to mean something else');

  const Doubt(this.reason);

  final String reason;

  /// The type of annotation that keeps doubts in a translation.
  static const mark = 'doubt';

  static Set<Doubt> parse(String names) => {
    for (final n in names.split(' ')) ?Doubt.values.asNameMap()[n],
  };
}

/// Translates a text, or what is missing of it. It goes on when single
/// passages fail, asks the next machine about them, and notes what looks wrong.
class TextTranslation {
  TextTranslation(this.pack, this.target, {Pack? earlier, this.guide = const Guide()})
    : _earlier = earlier {
    if (earlier == null) {
      for (final annotation in pack.annotations) {
        if (annotation.type != 'machineTranslation' ||
            annotation.data['language'] != target ||
            annotation.start < 0 ||
            annotation.start >= pack.tokenCount) {
          continue;
        }
        final p = pack.passageOf(annotation.start);
        final text = annotation.data['text'];
        if (text == null ||
            text.trim().isEmpty ||
            pack.start(p) != annotation.start ||
            pack.end(p) != annotation.end) {
          continue;
        }
        final links = _translationLinks(annotation, text);
        done[p] = (passage: p, text: text, links: links);
      }
      if (done.isNotEmpty) _credits.add('Machine translation supplied with the source pack');
      return;
    }
    for (final p in machinePassages(pack, earlier)) {
      done[p.passage] = p;
    }
    for (var i = 0; i < earlier.passageCount; i++) {
      for (final a in earlier.annotationsOf(i)) {
        if (int.tryParse(a.data[noteOf] ?? '') case final n? when a.type == 'note') {
          for (final p in pack.find(earlier.refs[i])) {
            if (n < notesOf(pack, p).length) (notes[p] ??= {})[n] = a.data['text']!;
          }
        }
        if (a.type != Doubt.mark || !Doubt.parse(a.data['why'] ?? '').contains(Doubt.meaning)) {
          continue;
        }
        pack.find(earlier.refs[i]).forEach(_meaning.add);
      }
    }
  }

  final Pack pack;
  final String target;
  final Guide guide;
  final Pack? _earlier;

  /// What is translated, by passage.
  final done = <int, MachinePassage>{};

  /// What could not be translated, and why.
  final failed = <int, String>{};

  /// The translated notes of a passage, by their number in it.
  final notes = <int, Map<int, String>>{};
  final _credits = <String>{};
  final _seen = <int, Set<Doubt>>{};
  final _meaning = <int>{};
  bool _stopped = false;

  /// Why the work has ended early, if it has.
  String? broken;

  List<int> get all => [
    for (var p = 0; p < pack.passageCount; p++)
      if (pack.end(p) > pack.start(p)) p,
  ];

  List<int> get missing => [
    for (final p in all)
      if (!done.containsKey(p)) p,
  ];

  List<int> get doubtful => [
    for (final p in done.keys.toList()..sort())
      if (doubtsOf(p).isNotEmpty) p,
  ];

  /// Ends the work after the requests that are under way.
  void stop() {
    _stopped = true;
    _ofNotes?.stop();
  }

  /// The work on the notes, while it goes on.
  TextTranslation? _ofNotes;

  /// The notes of [passages] that are not translated yet, by passage and number,
  /// or all of them. Those of passages without a translation have to wait for it.
  List<(int, int)> missingNotes(Iterable<int> passages, {bool all = false}) => [
    for (final p in passages)
      if (done.containsKey(p))
        for (var n = 0; n < notesOf(pack, p).length; n++)
          if (all || !(notes[p]?.containsKey(n) ?? false)) (p, n),
  ];

  /// Why notes could not be translated, if there are such.
  String? notesFailed;

  /// Translates the [wanted] notes, see [missingNotes], and gives the passage of
  /// each. They are taken to be in the language of the text.
  Stream<int> runNotes(List<Machine> machines, List<(int, int)> wanted, {int? parallel}) async* {
    notesFailed = null;
    final builder = PackBuilder(pack.info), sent = <(int, int)>[];
    for (final (p, n) in wanted) {
      final text = notesOf(pack, p)[n].data['text']!;
      if (wordPattern.hasMatch(text)) {
        sent.add((p, n));
        addPassage(builder, '${sent.length}', text);
      } else {
        // A note of mere signs stays as it is.
        (notes[p] ??= {})[n] = text;
      }
    }
    if (sent.isEmpty) return;
    final work = _ofNotes = TextTranslation(
      Pack.open(builder.build()),
      target,
      guide: Guide(glossary: guide.glossary, wishes: guide.wishes),
    );
    try {
      await for (final i in work.run(machines, work.all, parallel: parallel)) {
        final (p, n) = sent[i];
        if (work.done[i] case final found?) (notes[p] ??= {})[n] = found.text;
        _credits.addAll(work._credits);
        notesFailed = work.failed.values.lastOrNull;
        yield p;
      }
      broken ??= work.broken;
    } finally {
      _ofNotes = null;
    }
  }

  /// Translates [passages] and gives each when it is ready, or when all
  /// [machines] have failed. The later machines only get what the earlier ones
  /// could not do. With [ifBetter], a translation that is there already stays
  /// unless the new one raises fewer doubts.
  Stream<int> run(
    List<Machine> machines,
    List<int> passages, {
    bool ifBetter = false,
    int? parallel,
  }) {
    final out = StreamController<int>();
    final ready = [...machines], batches = machines.first.batches(pack, passages);
    var next = 0, inRow = 0;
    _stopped = false;
    broken = null;
    final guide = Guide(
      glossary: this.guide.glossary,
      wishes: this.guide.wishes,
      known: (p) => done[p]?.text,
    );

    Future<void> work(List<int> batch) async {
      var rest = batch;
      var reason = 'No machine is left';
      for (final machine in machines) {
        if (rest.isEmpty || !ready.contains(machine)) continue;
        final open = rest.toSet();
        try {
          await for (final p in machine.translate(pack, rest, target, guide: guide)) {
            if (p.text.trim().isEmpty) continue;
            open.remove(p.passage);
            _take(p, machine, ifBetter: ifBetter);
            out.add(p.passage);
          }
          reason = '${machine.title}: the answer is empty';
        } on UserError catch (e) {
          reason = e.message;
          if (e is ServiceError && e.lasting) ready.remove(machine);
        }
        rest = [
          for (final p in rest)
            if (open.contains(p)) p,
        ];
      }
      for (final p in rest) {
        failed[p] = reason;
        out.add(p);
      }
      inRow = rest.length == batch.length ? inRow + 1 : 0;
      // Something is wrong in general. Going on would only cost time or money.
      if (rest.isNotEmpty && (ready.isEmpty || inRow >= 3)) {
        broken = reason;
        _stopped = true;
      }
    }

    Future<void> worker() async {
      while (!_stopped && next < batches.length) {
        await work(batches[next++]);
      }
    }

    out
      ..onCancel = stop
      ..onListen = () async {
        try {
          await Future.wait([
            for (var i = 0; i < (parallel ?? machines.first.parallel).clamp(1, 16); i++) worker(),
          ], eagerError: true);
        } catch (e, trace) {
          _stopped = true;
          out.addError(e, trace);
        }
        await out.close();
      };
    return out.stream;
  }

  void _take(MachinePassage p, Machine machine, {required bool ifBetter}) {
    failed.remove(p.passage);
    final before = done[p.passage];
    if (before != null && ifBetter) {
      final old = doubtsOf(p.passage).length;
      final now = {..._look(p), if (_oddLength(p)) Doubt.length};
      if (now.length >= old) return;
    }
    done[p.passage] = p;
    _seen.remove(p.passage);
    _meaning.remove(p.passage);
    _median = null;
    _credits.add(machine.credit);
  }

  /// What the search by meaning says: these [passages] do not fit.
  void doubtMeaning(Iterable<int> passages) => _meaning
    ..clear()
    ..addAll(passages);

  Set<Doubt> doubtsOf(int passage) {
    final p = done[passage];
    if (p == null) return const {};
    return {
      ..._seen[passage] ??= _look(p),
      if (_oddLength(p)) Doubt.length,
      if (_meaning.contains(passage)) Doubt.meaning,
    };
  }

  /// How long translations of this text are, compared with the original.
  double? _median;

  bool _oddLength(MachinePassage p) {
    double? share(MachinePassage p) {
      final length = _letters(pack.passageText(p.passage));
      return length < 40 ? null : _letters(p.text) / length;
    }

    final own = share(p);
    if (own == null) return false;
    final median = _median ??= () {
      final all = [for (final p in done.values) ?share(p)]..sort();
      return all.length < 8 ? 0.0 : all[all.length ~/ 2];
    }();
    return median > 0 && (own < median * 0.45 || own > median * 2.2);
  }

  int _letters(String text) => text.runes.where((r) => !isMark(r)).length;

  static final _number = RegExp(r'\d{2,}');

  /// The numbers in [text], whatever digits its script has.
  static Set<String> _numbers(String text) {
    final plain = String.fromCharCodes([
      for (final r in text.runes)
        r >= 0x660 && r <= 0x669
            ? r - 0x660 + 0x30
            : r >= 0x6F0 && r <= 0x6F9
            ? r - 0x6F0 + 0x30
            : r,
    ]);
    return {for (final m in _number.allMatches(plain)) m[0]!};
  }

  Set<Doubt> _look(MachinePassage p) {
    final source = pack.passageText(p.passage), language = pack.info.language;
    return {
      if (language.split('-').first != target.split('-').first && _leftOver(source, p.text))
        Doubt.same,
      if (repeatsItself.hasMatch(p.text) && !repeatsItself.hasMatch(source)) Doubt.repeats,
      if (!_numbers(p.text).containsAll(_numbers(source))) Doubt.numbers,
      if (_wrongScript(p.text)) Doubt.script,
      if (!_keepsGlossary(p)) Doubt.glossary,
    };
  }

  /// Whether [text] is the same as [source], or much of it is. Names do not
  /// count, since they often stay.
  bool _leftOver(String source, String text) {
    final language = pack.info.language;
    final before = [for (final m in wordPattern.allMatches(source)) m[0]!];
    if (before.length >= 3 && fold(source, language).trim() == fold(text, language).trim()) {
      return true;
    }
    final plain = {
      for (final w in before)
        if (w.length > 3 && w[0] == w[0].toLowerCase()) fold(w, language),
    };
    final now = [
      for (final m in wordPattern.allMatches(text))
        if (m[0]!.length > 3) fold(m[0]!, language),
    ];
    final left = now.where(plain.contains).length;
    return left >= 3 && left * 5 >= now.length * 2;
  }

  static const _latin = 0, _greek = 1, _cyrillic = 2, _hebrew = 3, _arabic = 4;

  static int? _scriptOf(int rune) => switch (rune) {
    >= 0x41 && <= 0x5A || >= 0x61 && <= 0x7A || >= 0xC0 && <= 0x24F => _latin,
    >= 0x1E00 && <= 0x1EFF => _latin,
    >= 0x370 && <= 0x3FF || >= 0x1F00 && <= 0x1FFF => _greek,
    >= 0x400 && <= 0x52F => _cyrillic,
    >= 0x5D0 && <= 0x5EA => _hebrew,
    >= 0x620 && <= 0x64A || >= 0x671 && <= 0x6D3 => _arabic,
    >= 0x3040 => -1,
    _ => null,
  };

  bool _wrongScript(String text) {
    final wanted = switch (target.split('-').first) {
      'el' || 'grc' => _greek,
      'ru' || 'uk' || 'bg' || 'mk' || 'be' => _cyrillic,
      'he' || 'hbo' || 'yi' => _hebrew,
      'ar' || 'fa' || 'ur' || 'ota' => _arabic,
      'de' ||
      'en' ||
      'fr' ||
      'es' ||
      'it' ||
      'nl' ||
      'pt' ||
      'pl' ||
      'tr' ||
      'la' ||
      'id' => _latin,
      _ => null,
    };
    if (wanted == null) return false;
    var right = 0, wrong = 0;
    for (final r in text.runes) {
      final script = _scriptOf(r);
      if (script != null) script == wanted ? right++ : wrong++;
    }
    return wrong > 5 && wrong * 2 > right;
  }

  bool _keepsGlossary(MachinePassage p) {
    final terms = guide.termsOf(pack, p.passage);
    if (terms.isEmpty) return true;
    final words = [for (final m in wordPattern.allMatches(p.text)) fold(m[0]!, target)];
    // Words are inflected, so their beginning is enough.
    bool has(String word) {
      final whole = fold(word, target), stem = (whole.length * 0.7).ceil();
      return words.any((w) => w.startsWith(whole.substring(0, stem)));
    }

    return terms.values.every(
      (renderings) =>
          renderings.split('/').any((r) => wordPattern.allMatches(r).every((m) => has(m[0]!))),
    );
  }

  /// The translation as it is now.
  Uint8List build(String id) => machinePack(
    pack,
    _credits.join('; '),
    target,
    [for (final p in done.keys.toList()..sort()) done[p]!],
    id: id,
    earlier: _earlier,
    doubts: {for (final p in doubtful) p: doubtsOf(p)},
    notes: notes,
  );
}

/// The id of the text that holds what machines have translated of [source].
String machineId(String source, String target) => '$source-$target-machine';

List<String> _translationLinks(Annotation annotation, String text) {
  final count = annotation.end - annotation.start;
  try {
    final raw = jsonDecode(annotation.data['links'] ?? '[]');
    if (raw is List &&
        raw.length == wordPattern.allMatches(text).length &&
        raw.every(
          (v) =>
              v is String &&
              v.split(' ').every((part) {
                final index = int.tryParse(part);
                return index != null && index >= 1 && index <= count;
              }),
        )) {
      return raw.cast<String>();
    }
  } on FormatException {
    // Translation text still works without the optional word alignment.
  }
  return const [];
}
