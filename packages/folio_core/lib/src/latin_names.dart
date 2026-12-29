import 'fold.dart';

/// Frequent Vulgate names. Preserve alternative spellings and avoid assigning
/// a syntactic case to an indeclinable name from spelling alone.
typedef LatinNameReading = ({String lemma, String form, String features, String pos});

final _names = _index();

Map<String, List<LatinNameReading>> _index() {
  final out = <String, List<LatinNameReading>>{};
  void add(String form, String lemma, [String cases = '']) {
    final key = fold(form, 'la');
    for (final c in cases.split(' ')) {
      (out[key] ??= []).add((
        lemma: lemma,
        form: form,
        pos: 'name',
        features: c.isEmpty ? '' : 'Case=$c|Number=Sing',
      ));
    }
  }

  for (final name in const [
    'Israël',
    'Jerusalem',
    'Juda',
    'Saul',
    'Jacob',
    'Aaron',
    'Joseph',
    'Josue',
    'Abraham',
    'Isaac',
    'David',
    'Samuel',
    'Benjamin',
    'Sion',
    'Ephraim',
    'Manasses',
    'Ruben',
    'Levi',
    'Gad',
    'Dan',
    'Asher',
    'Naphthali',
    'Esau',
    'Abel',
    'Noë',
    'Sem',
    'Cham',
    'Lot',
    'Salomon',
    'Bethlehem',
    'Chanaan',
    'Sinai',
    'Jericho',
    'Moab',
    'Edom',
    'Madian',
    'Sichem',
    'Bethel',
    'Hebron',
    'Galaad',
    'Rama',
    'Baal',
    'Nabuchodonosor',
    'Ezechiel',
    'Daniel',
    'Michael',
  ]) {
    add(name, name);
  }
  add('Jesus', 'Jesus', 'Nom');
  add('Jesu', 'Jesus', 'Gen Dat Abl Voc');
  add('Jesum', 'Jesus', 'Acc');
  add('Moyses', 'Moyses', 'Nom Voc');
  add('Moysi', 'Moyses', 'Dat');
  add('Moysen', 'Moyses', 'Acc');
  add('Moysem', 'Moyses', 'Acc');
  add('Moyse', 'Moyses', 'Abl');
  add('Moysis', 'Moyses', 'Gen');
  for (final (lemma, stem) in const [
    ('Babylon', 'Babylon'),
    ('Pharao', 'Pharaon'),
    ('Jordanis', 'Jordan'),
  ]) {
    add(lemma, lemma, 'Nom Voc');
    add('${stem}is', lemma, 'Gen');
    add('${stem}i', lemma, 'Dat');
    add('${stem}em', lemma, 'Acc');
    add('${stem}e', lemma, 'Abl');
  }
  return out;
}

List<LatinNameReading> latinNames(String folded) => _names[folded] ?? const [];
