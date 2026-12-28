// Actual PBY edition import with the already-pinned public-domain source.
import 'dart:io';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) throw ArgumentError('Pinned PBY text file required');
  final collection = collections.singleWhere((c) => c.id == 'ben-yehuda-classics');
  final works = await worksOf(collection);
  final work = works.singleWhere((w) => w.id == 'ben-yehuda-classics.pby-33347');
  final entry = collection.entry(work);
  if (!entry.info().licence.storeSafe) throw StateError('Expected Tier A');
  final raw = File(args.single).readAsBytesSync();
  final result = await entry.build((uri, {range}) async {
    if (!uri.path.contains('/5e4277fead7b565f32cc4b352abd3565023a77d8/txt/p1460/m33347.txt')) {
      throw StateError('Unexpected PBY source $uri');
    }
    return raw;
  });
  final pack = Pack.open(result.pack.build());
  if (pack.passageCount < 100) throw StateError('Suspicious empty or fragmentary PBY import');
  stdout.writeln('Falaquera PBY reader verified ${pack.passageCount} passages');
}
