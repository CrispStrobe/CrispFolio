import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

void main() {
  Pack read(List<String> paragraphs) => Pack.open(
    importCatena(
      '<TEI><text><body><div type="edition"><div type="textpart" subtype="chapter" n="1">'
      '<head>ΚΕΦ. Α.</head>${paragraphs.map((p) => '<p>$p</p>').join()}'
      '</div></div></body></text></TEI>',
      _info,
    ).pack.build(),
  );

  List<String> speakers(Pack pack) => [
    for (var p = 0; p < pack.passageCount; p++) speakersOf(pack, p).join(' + '),
  ];

  test('each extract is a passage and knows whose words it has', () {
    final pack = read([
      'Βίβλος γενέσεως Ἰησοῦ Χριστοῦ.',
      'Τοῦ ἁγίου Κυρίλλου Ἀλεξανδρείας ἐκ τῶν Θησαυρῶν. Θεὸς ἦν ὁ λόγος.',
      'Τοῦ Αὐτοῦ. Καὶ πάλιν.',
      'Ὠριφένους. Θεὸς φῶς ἐστιν.',
      'Ἐξ ἀνεπιγράφου. Ἄλλως δέ.',
      'Τοῦ αὐτοῦ. Οὐδεὶς οἶδε τίνος.',
      'Θεοδώρου Ἡρακλείας. Ἕτερος.',
      'Θεοδώρου. Ὁ Μομψουεστίας.',
      'Ἀπολιναρίου καὶ Θεοδώρου Ἡρακλείας. Ἀμφότεροι.',
      '(Σευηριανός.) Ἄλλος φησί, τοῦτο.',
      'Σευηριανὸς δέ φησιν, ἐκεῖνο.',
      'Ἰωάννης ἐκήρυξε τὸ βάπτισμα. Καὶ ἐξῆλθον.',
      'Περὶ τοῦ Παύλου. Τέλος.',
      'Φωρίου. Ὁ ψυχικός.',
    ]);
    expect(pack.refs[0], '1.head1');
    expect(pack.refs[1], '1.p1');
    expect(pack.find('1'), hasLength(greaterThan(1)));
    expect(speakers(pack).skip(1), [
      '',
      'Cyril of Alexandria',
      'Cyril of Alexandria',
      'Origen',
      '',
      '',
      'Theodore of Heraclea',
      'Theodore of Mopsuestia',
      'Apollinaris of Laodicea + Theodore of Heraclea',
      'Severian of Gabala',
      'Severian of Gabala',
      '',
      '',
      'Photius',
    ]);
    expect(speakersIn(pack).entries.first.value, 2);
  });

  test('a part with one extract keeps its number', () {
    final pack = Pack.open(
      importCatena(
        '<TEI><text><body><div type="textpart" n="1"><p>Ὠριγένους. Θεὸς φῶς.</p></div>'
        '<div type="textpart" n="2"><head>ΚΕΦ. Β.</head><p>Φωτίου. Θεός.</p></div></body></text></TEI>',
        _info,
      ).pack.build(),
    );
    expect([for (var p = 0; p < pack.passageCount; p++) pack.refs[p]], ['1', '2.head1', '2.p1']);
    expect(speakers(pack), ['Origen', '', 'Photius']);
  });

  test('the search can be limited to one Father', () {
    final pack = read([
      'Ὠριγένους. Θεὸς φῶς ἐστιν.',
      'Τοῦ Χρυσοστόμου. Θεὸς ἀγάπη ἐστίν.',
      'Χρυσοστόμου. Ἀγάπη.',
    ]);
    List<String> find(String query) => [
      for (final h in Query.parse(query).run(pack)) pack.refs[h.passage],
    ];
    expect(find('θεος'), ['1.p1', '1.p2']);
    expect(find('speaker:Origen θεος'), ['1.p1']);
    expect(find(withSpeaker('θεος', 'John Chrysostom')), ['1.p2']);
    expect(find(withSpeaker('', 'John Chrysostom')), ['1.p2', '1.p3']);
  });

  test('a query knows its speaker', () {
    final query = withSpeaker('θεος  αγαπη', 'John Chrysostom');
    expect(query, 'θεος αγαπη speaker:"John Chrysostom"');
    expect(speakerIn(query), 'John Chrysostom');
    expect(withSpeaker(query, 'Origen'), 'θεος αγαπη speaker:Origen');
    expect(withSpeaker(query, null), 'θεος αγαπη');
    expect(speakerIn('θεος'), isNull);
  });
}

final _info = PackInfo(
  id: 'tlg4102.test',
  title: 'Catena',
  language: 'grc',
  licence: Licence.parse('CC0-1.0'),
  attribution: 'Test',
  source: 'Test',
);
