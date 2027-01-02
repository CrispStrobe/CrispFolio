import 'package:folio_core/folio_core.dart';

import 'commands.dart' show Json;
import 'guide.dart';
import 'library.dart';
import 'machine.dart';
import 'mcp.dart' show isRequestCancelled, onRequestCancelled, reportProgress;
import 'meaning.dart';
import 'models.dart';
import 'services.dart';
import 'text_translation.dart';

/// Hears how far long work is.
abstract interface class Listener {
  void hear(String news);
}

/// The machines a user names: ids of models, names of services, separated with
/// commas, the first one first. Without names, the best model there is.
Future<List<Machine>> machinesFor(
  Library library,
  PackInfo text,
  String target,
  String? names,
) async {
  final local = library is ModelLibrary ? library : null;
  LocalMachine model(TranslationModel m) {
    if (!m.fits(text, target) && !m.experimentalFor(text, target)) {
      throw UserError('"${m.id}" does not translate "${text.language}" to "$target"');
    }
    if (local == null || !local.installedModels.contains(m.id)) {
      throw UserError(
        '"${m.id}" is not there. Try: folio get ${m.id} (${m.megabytes} MB, ${m.credit})',
      );
    }
    return LocalMachine(local, m);
  }

  if (names == null || names.trim().isEmpty) {
    final fitting = [
      for (final m in models)
        if (m.fits(text, target)) m,
    ];
    for (final m in fitting) {
      if (local?.installedModels.contains(m.id) ?? false) return [LocalMachine(local!, m)];
    }
    throw UserError(
      fitting.isEmpty
          ? 'No model translates "${text.language}" to "$target". A language model may: '
                'folio services'
          : 'This needs a model. Try: folio get ${fitting.last.id} '
                '(${fitting.last.megabytes} MB, ${fitting.last.credit}), or a service: '
                'folio services',
    );
  }
  return [
    for (final name in names.split(',').map((n) => n.trim()))
      if (models.where((m) => m.id == name).firstOrNull case final m?)
        model(m)
      else
        (library is ServiceLibrary ? library.serviceNamed(name) : null) ??
            (throw UserError('There is no model and no service "$name". See: folio services')),
  ];
}

/// Passages for several references, separated with semicolons.
List<int> _places(Pack pack, String refs) => [
  for (final ref in refs.split(';').map((r) => r.trim()).where((r) => r.isNotEmpty))
    ...switch (pack.resolve(ref)) {
      [] => throw UserError('${pack.info.id} has no passage "$ref"'),
      final found => found,
    },
];

/// The references of [passages], neighbours together: `1-3; 7`. The commands
/// take it back.
String placesOf(Pack pack, List<int> passages) {
  final runs = <(int, int)>[];
  for (final p in passages.toSet().toList()..sort()) {
    if (runs.isNotEmpty && runs.last.$2 + 1 == p) {
      runs.last = (runs.last.$1, p);
    } else {
      runs.add((p, p));
    }
  }
  return [
    for (final (a, b) in runs) a == b ? pack.refs[a] : '${pack.refs[a]}-${pack.refs[b]}',
  ].join('; ');
}

/// Translates whole texts, as far as [Json] `minutes` allow. What is done is
/// stored, so that the next call goes on.
Future<Json> translateTexts(Library library, Json a) async {
  if (library is! WritableLibrary) throw UserError('This library cannot be changed');
  final redo = a['redo'] as String, target = a['to'] as String;
  if (!const {'nothing', 'doubtful', 'all'}.contains(redo)) {
    throw UserError('"redo" must be nothing, doubtful or all');
  }
  final minutes = a['minutes'] as int, clock = Stopwatch()..start();
  final glossary = Guide.parseGlossary(a['glossary'] as String? ?? '');
  final results = <Json>[];
  for (final id in (a['text'] as String).split(',').map((t) => t.trim())) {
    final pack = await library.open(id), save = machineId(id, target);
    final machines = await machinesFor(library, pack.info, target, a['model'] as String?);
    for (final m in machines.whereType<TranslationService>()) {
      if (m.missing case final reason?) throw UserError('${m.host}: $reason');
    }
    final earlier = library.packs.any((p) => p.id == save) ? await library.open(save) : null;
    final work = TextTranslation(
      pack,
      target,
      earlier: earlier,
      guide: Guide(glossary: glossary, wishes: a['wishes'] as String? ?? ''),
    );
    final within = switch (a['ref']) {
      final String refs => _places(pack, refs),
      _ => work.all,
    };
    final wanted = {
      for (final p in within)
        if (switch (redo) {
          'all' => true,
          'doubtful' => work.doubtsOf(p).isNotEmpty,
          _ => !work.done.containsKey(p),
        })
          p,
    }.where((p) => pack.end(p) > pack.start(p)).toList();
    final withNotes = a['notes'] == 'yes';
    if (a['only_count'] == 'yes') {
      final notes = [
        if (withNotes)
          for (final p in within)
            for (final (n, note) in notesOf(pack, p).indexed)
              if (redo == 'all' || !(work.notes[p]?.containsKey(n) ?? false)) note.data['text']!,
      ];
      results.add({
        'text': id,
        'passages': wanted.length,
        'characters': wanted.fold<int>(0, (sum, p) => sum + pack.passageText(p).length),
        'requests': machines.first.batches(pack, wanted).length,
        if (withNotes) ...{
          'notes': notes.length,
          'characters_of_notes': notes.fold<int>(0, (sum, n) => sum + n.length),
        },
        'machine': machines.first.title,
      });
      continue;
    }
    if (wanted.isNotEmpty && clock.elapsed.inMinutes < minutes) {
      final saving = Stopwatch()..start();
      var count = 0, changed = false;
      Future<void> store() async {
        if (changed) await library.store(work.build(save));
        changed = false;
      }

      onRequestCancelled(work.stop);
      try {
        await for (final p in work.run(
          machines,
          wanted,
          ifBetter: redo == 'doubtful',
          parallel: a['parallel'] as int?,
        )) {
          count++;
          changed |= !work.failed.containsKey(p);
          reportProgress(count, total: wanted.length, message: '$id: $count of ${wanted.length}');
          if (saving.elapsed.inSeconds >= 20) {
            await store();
            saving.reset();
            if (library case final Listener l) l.hear('$id: $count of ${wanted.length}');
          }
          if (isRequestCancelled() || clock.elapsed.inMinutes >= minutes) work.stop();
        }
      } finally {
        await store();
      }
    }
    var notes = 0;
    if (withNotes &&
        work.broken == null &&
        !isRequestCancelled() &&
        clock.elapsed.inMinutes < minutes) {
      final saving = Stopwatch()..start(), wanted = work.missingNotes(within, all: redo == 'all');
      try {
        await for (final _ in work.runNotes(machines, wanted, parallel: a['parallel'] as int?)) {
          notes++;
          reportProgress(
            notes,
            total: wanted.length,
            message: '$id: $notes of ${wanted.length} notes',
          );
          if (saving.elapsed.inSeconds >= 20) {
            await library.store(work.build(save));
            saving.reset();
            if (library case final Listener l) l.hear('$id: $notes of ${wanted.length} notes');
          }
          if (isRequestCancelled() || clock.elapsed.inMinutes >= minutes) work.stop();
        }
      } finally {
        if (wanted.isNotEmpty) await library.store(work.build(save));
      }
    }
    final open = [
      for (final p in within)
        if (!work.done.containsKey(p) && pack.end(p) > pack.start(p)) p,
    ];
    if (work.done.isEmpty && work.failed.isNotEmpty) throw UserError(work.failed.values.last);
    final doubtful = work.doubtful, services = machines.whereType<TranslationService>();
    results.add({
      'text': id,
      'translation': save,
      'done': within.length - open.length,
      'of': within.length,
      if (open.isNotEmpty) 'open': placesOf(pack, open),
      if (withNotes) ...{
        'notes': within.fold<int>(0, (sum, p) => sum + (work.notes[p]?.length ?? 0)),
        'notes_open': work.missingNotes(within).length,
        'notes_failed': ?work.notesFailed,
      },
      if (doubtful.isNotEmpty) ...{
        'doubtful': doubtful.length,
        'doubtful_places': placesOf(pack, doubtful),
      },
      if (work.failed.isNotEmpty) ...{
        'failed': placesOf(pack, [...work.failed.keys]),
        'reason': work.broken ?? work.failed.values.last,
      },
      'credit': machines.map((m) => m.credit).join('; '),
      if (services.any((s) => s.tokensSent > 0))
        'tokens': {
          'sent': services.fold<int>(0, (n, s) => n + s.tokensSent),
          'received': services.fold<int>(0, (n, s) => n + s.tokensReceived),
        },
    });
    if (work.broken != null) break;
  }
  return {'texts': results};
}

String showTranslated(Json r) => [
  for (final t in (r['texts']! as List).cast<Json>())
    if (t['characters'] != null)
      '${t['text']}: ${t['passages']} passages with ${t['characters']} characters to translate, '
          '${t['requests']} requests to ${t['machine']}'
          '${t['notes'] == null ? '' : '; and ${t['notes']} notes with ${t['characters_of_notes']} characters'}'
    else ...[
      '${t['translation']}: ${t['done']} of ${t['of']} passages of ${t['text']} translated by '
          '${t['credit']}. Not checked by anyone.',
      if (t['notes'] != null)
        '  ${t['notes']} notes translated${t['notes_open'] == 0 ? '' : ', ${t['notes_open']} open'}'
            '${t['notes_failed'] == null ? '' : ' (${t['notes_failed']})'}',
      if (t['open'] != null) '  open: ${_short(t['open']! as String)}. Call again to go on.',
      if (t['failed'] != null) '  failed: ${_short(t['failed']! as String)} (${t['reason']})',
      if (t['doubtful'] != null)
        '  ${t['doubtful']} look wrong: ${_short(t['doubtful_places']! as String)}. '
            'Try another model for them with --redo=doubtful --model=…',
      if (t['tokens'] case {'sent': final int sent, 'received': final int received})
        '  $sent tokens sent, $received received',
    ],
].join('\n');

String _short(String places) => places.length <= 400 ? places : '${places.substring(0, 400)} …';

/// Looks for places where a translation may be wrong. With a model for the
/// search by meaning it also compares what the two texts say.
Future<Json> checkTranslation(Library library, Json a) async {
  final source = await library.open(a['text']! as String);
  final translation = await library.open(a['translation']! as String);
  final target = translation.info.language.split('-').first;
  final work = TextTranslation(
    source,
    target,
    earlier: translation,
    guide: Guide(glossary: Guide.parseGlossary(a['glossary'] as String? ?? '')),
  );
  if (work.done.isEmpty) {
    throw UserError('${translation.info.id} and ${source.info.id} have no passage in common');
  }
  var compared = false;
  if (library is MeaningLibrary) {
    final minutes = a['minutes']! as int, clock = Stopwatch()..start();
    final own = await openMeaning(library, source);
    final other = await openMeaning(library, translation);
    if (own != null && other != null && own.model == other.model) {
      for (final index in [own, other]) {
        await for (final _ in prepareMeaning(library, index)) {
          if (clock.elapsed.inMinutes >= minutes) break;
        }
      }
      if (own.complete && other.complete) {
        compared = true;
        work.doubtMeaning(_strangers(own, other, work.done.keys));
      }
    }
  }
  if (machineId(source.info.id, target) == translation.info.id && library is WritableLibrary) {
    await library.store(work.build(translation.info.id));
  }
  final doubtful = work.doubtful, limit = a['limit']! as int;
  return {
    'text': source.info.id,
    'translation': translation.info.id,
    'checked': work.done.length,
    'missing': work.missing.length,
    'meaning_compared': compared,
    'doubtful': doubtful.length,
    'places': [
      for (final p in doubtful.take(limit))
        {
          'ref': source.refs[p],
          'why': [for (final d in work.doubtsOf(p)) d.reason],
          'text': source.passageText(p),
          'translation': work.done[p]!.text,
        },
    ],
    if (doubtful.length > limit) 'more': doubtful.length - limit,
  };
}

String showChecked(Json r) => [
  for (final p in (r['places']! as List).cast<Json>())
    '${p['ref']}  ${(p['why']! as List).join('; ')}\n  ${p['text']}\n  ${p['translation']}\n',
  if (r['more'] case final n?) '… and $n more\n',
  '${r['doubtful']} of ${r['checked']} passages look wrong, ${r['missing']} are missing.',
  if (r['meaning_compared'] == false)
    'What they mean was not compared: that needs a model for the search by meaning, '
        'and time (--minutes).',
].join('\n');

/// Passages whose translation is much closer to other passages than to its own.
Iterable<int> _strangers(MeaningIndex own, MeaningIndex other, Iterable<int> passages) sync* {
  final source = own.pack, translation = other.pack;
  if (own.pieces.length < 20) return;
  for (final p in passages) {
    if (source.end(p) - source.start(p) < 6) continue;
    final at = translation.find(source.refs[p]).firstOrNull;
    if (at == null) continue;
    final from = other.direction(translation.start(at), translation.end(at));
    final here = own.direction(source.start(p), source.end(p));
    if (from == null || here == null) continue;
    var close = 0.0;
    for (var i = 0; i < from.length; i++) {
      close += from[i] * here[i];
    }
    // Neighbours often say much the same, so only a clear difference counts.
    final nearer = own.nearest(from, limit: 6).where((h) => h.score > close + 0.1);
    if (nearer.length > 5) yield p;
  }
}
