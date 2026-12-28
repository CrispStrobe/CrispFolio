/// Finds several works in a volume of translations, and divides each like its
/// source, as `folio align` does for one.
///
///     dart run packages/folio_tools/tool/match_volume.dart [--semantic=<model>] [--keep=<folder>] [--without=<from>-<to>] [--no-page-numbers] [--correct=<text>,…] [--speakers=<file>] [--out=<folder> [--as=<name>]] <volume> <text> …
///
/// Prints for each work, in the order of the volume, which words of the volume it
/// is, and how far that can be relied on. Works that claim the same words are
/// named: at least one of them is not where it was found. What the model says of a
/// sentence is kept in the folder `--keep`; the volume is then read only once.
/// `--without` leaves out words of the volume, counted from 0, such as a page that was
/// scanned twice; it prints how the text reads there.
/// `--no-page-numbers` leaves out the numbers of pages and sheets that were read as text.
/// `--correct` puts right what a program misread in the volume, by the words of other
/// texts in its language and spelling. `--speakers` does so with the names in front of
/// what is said, and tells who says it: the file is like tool/schleiermacher_works.json.
/// `--out` is for the finished texts. With `--as=schleiermacher-deu`, that beside
/// `tlg0059.tlg012.plato-grc` is called `tlg0059.tlg012.schleiermacher-deu`, so
/// that the two are known to be one work; if a collection has a text of that name,
/// its title, edition and source are taken from there. The texts are in `$FOLIO_HOME`.
library;

import 'dart:io';

import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';

import 'src/kept_encoder.dart';
import 'src/page_marks.dart';
import 'src/speakers.dart';
import 'src/who_speaks.dart';

typedef _Found = ({String id, int from, int to, String told});

Future<void> main(List<String> arguments) async {
  String? option(String name) => arguments
      .where((a) => a.startsWith('--$name='))
      .map((a) => a.substring(name.length + 3))
      .firstOrNull;
  final ids = [
    for (final a in arguments)
      if (!a.startsWith('--')) a,
  ];
  final library = FolderLibrary.standard(), out = option('out');
  if (out != null) Directory(out).createSync(recursive: true);
  var volume = await library.open(ids.first);
  if (option('without')?.split('-') case [final from, final to]) {
    volume = _without(volume, int.parse(from), int.parse(to));
  }
  if (arguments.contains('--no-page-numbers')) volume = withoutPageMarks(volume);
  if (option('correct')?.split(',') case final others?) {
    volume = Pack.open(
      correctMisreadings(volume, [for (final id in others) await library.open(id)]),
    );
    final read = volume.layer(misreadLayer)!;
    final n = [
      for (var t = 0; t < volume.tokenCount; t++)
        if (read.value(t).isNotEmpty) t,
    ].length;
    stdout.writeln('Corrected $n of ${volume.tokenCount} words');
  }
  final speakers = {
    if (option('speakers') case final file?)
      for (final MapEntry(:key, :value) in personsIn(File(file)).entries) '.tlg$key.': value,
  };
  final model = option('semantic') == null ? null : meaningModel(option('semantic')!);
  final encoder = model == null ? null : KeptEncoder(await library.encoder(model), option('keep'));

  final found = <_Found>[];
  for (final id in ids.skip(1)) {
    final source = await library.open(id);
    final links = TranslationLinks(source, volume), matcher = links.matcher!;
    if (encoder != null) {
      matcher.similarity = await alignmentSemantics(encoder, model!, matcher);
    }
    links.run().forEach((_) {});
    final best = links.matcher!;
    final (:from, :to) = best.part;
    found.add((
      id: id,
      from: from,
      to: to,
      told:
          '${best.trust.name.padRight(11)}  proof ${best.proof.toStringAsFixed(3)}  '
          'found ${(best.covered * 100).round()} %  '
          'length ${((to - from) / source.tokenCount).toStringAsFixed(2)}  '
          '${[for (final d in best.doubtful) '${_ref(source, d.from)}–${_ref(source, d.to - 1)}'].join(', ')}',
    ));
    if (out != null) {
      var made = Pack.open(links.pack);
      for (final MapEntry(:key, value: persons) in speakers.entries) {
        if (!id.contains(key)) continue;
        made = nameSpeakers(made, [for (final p in persons.values) p.sign]);
        if (source.layerNames.contains(speakerLayer)) made = whoSpeaks(made, source, persons);
      }
      final name = option('as');
      final as = name == null ? made.info.id : '${id.substring(0, id.lastIndexOf('.'))}.$name';
      final known = (await findEntry(as))?.info();
      final info = PackInfo.fromJson({
        ...made.info.toJson(),
        ...?known?.toJson(),
        'id': as,
        // What was said of the volume does not hold for the work, but how it was divided does.
        if (known != null)
          'notes': [...known.notes, ...made.info.notes.skip(volume.info.notes.length)],
      });
      File('$out/${info.id}.folio').writeAsBytesSync(PackBuilder.from(made, info: info).build());
    }
  }
  found.sort((a, b) => a.from - b.from);
  for (final (i, f) in found.indexed) {
    stdout.writeln('${'${f.from}–${f.to}'.padLeft(15)}  ${f.id}  ${f.told}');
    for (final other in found.take(i)) {
      if (other.to > f.from) {
        stdout.writeln('${' ' * 17}shares ${other.to - f.from} words with ${other.id}');
      }
    }
  }
  exit(0);
}

String _ref(Pack pack, int token) => pack.refs[pack.passageOf(token)];

/// [pack] without the words from [from] up to [to].
Pack _without(Pack pack, int from, int to) {
  final builder = PackBuilder(pack.info);
  final text = pack.layer('text')!, after = pack.layer('after')!;
  String words(int a, int b) => [for (var t = a; t < b; t++) text.value(t)].join(' ');
  stdout
    ..writeln('Left out ${to - from} words: ${words(from, from + 6)} … ${words(to - 6, to)}')
    ..writeln('There it reads: ${words(from - 8, from)} | ${words(to, to + 8)}');
  int? passage;
  for (var t = 0; t < pack.tokenCount; t++) {
    if (t >= from && t < to) continue;
    final p = pack.passageOf(t);
    if (p != passage) builder.passage(pack.refs[passage = p]);
    builder.token(text.value(t), after: after.value(t));
  }
  return Pack.open(builder.build());
}
