import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('parseFolioScript parses comments, assignments, CQL brackets, and pipes (DH-37)', () {
    const src = r'''
# Study pipeline
$scope = "wit.a,wit.b"
$hits = search $scope '[pos="VERB"] [pos="NOUN"]' | filter passage>=0 | take 5 | csv
$hits
''';
    final stmts = parseFolioScript(src);
    expect(stmts, hasLength(3));
    expect(stmts[0].assignTo, 'scope');
    expect(stmts[0].literalValue, 'wit.a,wit.b');

    expect(stmts[1].assignTo, 'hits');
    expect(stmts[1].stages, hasLength(4));
    expect(stmts[1].stages[0].name, 'search');
    expect(stmts[1].stages[0].positional, [r'$scope', '[pos="VERB"] [pos="NOUN"]']);
    expect(stmts[1].stages[1].name, 'filter');
    expect(stmts[1].stages[1].positional, ['passage>=0']);
    expect(stmts[1].stages[2].name, 'take');
    expect(stmts[1].stages[2].positional, ['5']);
    expect(stmts[1].stages[3].name, 'csv');

    expect(stmts[2].stages.single.isVariableRef, isTrue);
    expect(stmts[2].stages.single.name, 'hits');
  });

  test('parseFolioScript supports named args, semicolon separation, and line continuation', () {
    const src = 'matrix all --unit=pos format=mtx; reuse all \\\n mode=verbatim feature=char';
    final stmts = parseFolioScript(src);
    expect(stmts, hasLength(2));
    expect(stmts[0].stages.single.named, {'unit': 'pos', 'format': 'mtx'});
    expect(stmts[1].stages.single.named, {'mode': 'verbatim', 'feature': 'char'});
  });

  test('parseFolioScript throws FormatException on unclosed quote', () {
    expect(() => parseFolioScript('search wit.a "unclosed'), throwsFormatException);
  });
}
