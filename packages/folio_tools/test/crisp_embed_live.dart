// Explicit native test. Supply CRISPEMBED_LIBRARY and install the pinned
// multilingual-e5-small weights in FOLIO_HOME with folio get meaning.
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:folio_tools/io.dart';
import 'package:folio_translate/native.dart';
import 'package:test/test.dart';

void main() {
  test('native CrispEmbed indexes passages and retrieves from a selected range', () async {
    final home = FolderLibrary.standard();
    final model = meaningModel('meaning');
    final weights = home.modelFile(model.id);
    expect((await sha256.bind(weights.openRead()).first).toString(), model.sha256);
    final temp = await Directory.systemTemp.createTemp('folio-meaning-');
    addTearDown(() => temp.delete(recursive: true));
    final library = FolderLibrary(temp);
    addTearDown(library.close);
    final target = library.modelFile(model.id);
    await target.parent.create(recursive: true);
    await Link(target.path).create(weights.absolute.path);
    expect(await library.encoder(model), isA<NativeEncoder>());
    final text = importVerseLines(
      'A shepherd looks after the sheep.\nThe sheep follow their shepherd.\n'
          'The shepherd leads his flock.\nFire consumed the whole city.\nThe sea was calm.',
      'JHN 1:1\nJHN 1:2\nJHN 1:3\nJHN 1:4\nJHN 1:5',
      PackInfo(
        id: 'sample',
        title: 'Sample',
        language: 'en',
        references: 'bible',
        licence: Licence.parse('CC0-1.0'),
        attribution: 'Test fixture',
        source: 'local',
      ),
    );
    final pack = Pack.open(text.pack.build());
    final index = (await openMeaning(library, pack, model: model.id))!;
    await prepareMeaning(library, index).drain<void>();
    expect(index.done, 5);
    final query = Meaning.place(pack, pack.start(0), pack.end(1));
    final vector = await query.directionIn(library, index);
    expect(vector, hasLength(384));
    expect(vector, everyElement(predicate<double>((x) => x.isFinite)));
    final other = index.nearest(vector, where: (p) => p > 1);
    expect(other.first.passage, 2);
    expect(other.map((hit) => hit.passage), isNot(contains(anyOf(0, 1))));
  }, timeout: const Timeout(Duration(minutes: 2)));
}
