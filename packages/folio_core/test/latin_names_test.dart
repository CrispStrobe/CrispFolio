import 'package:folio_core/folio_core.dart';
import 'package:test/test.dart';

void main() {
  test('Vulgate names are lexical suggestions, with no case invented for Israël', () {
    for (final spelling in ['Israel', 'Israël', 'ISRAEL']) {
      final names = latinReadings(spelling).where((r) => r.pos == 'name');
      expect(names.single.lemma, 'Israël');
      expect(names.single.features, isEmpty);
    }
    expect(
      latinReadings('Iesum').any((r) => r.lemma == 'Jesus' && r.features.contains('Case=Acc')),
      isTrue,
    );
    expect(latinReadings('Moysen').any((r) => r.lemma == 'Moyses'), isTrue);
    expect(latinReadings('babylonis').any((r) => r.lemma == 'Babylon'), isTrue);
    expect(latinReadings('Iesu').where((r) => r.lemma == 'Jesus').length, greaterThanOrEqualTo(4));
    expect(latinReadings('XYZ').where((r) => r.pos == 'name'), isEmpty);
  });

  test('Hebrew names preserve bare forms and ambiguous Latin alternatives', () {
    for (final name in [
      'Aroër',
      'Cariathiarim',
      'Masphath',
      'Elcana',
      'Phinees',
      'Baruch',
      'Ismahel',
      'Joab',
      'Ammon',
      'Achab',
      'Josaphat',
      'Absalom',
      'Philisthiim',
    ]) {
      expect(latinReadings(name).any((r) => r.lemma == name && r.features.isEmpty), isTrue);
    }
    expect(
      latinReadings('Manasse').any((r) => r.lemma == 'Manasses' && r.features.isEmpty),
      isTrue,
    );
    final judah = latinReadings('Iudae').where((r) => r.pos == 'name');
    expect(judah.map((r) => r.lemma), containsAll(['Juda', 'Judas']));
    expect(
      judah.map((r) => r.features),
      containsAll(['Case=Gen|Number=Sing', 'Case=Dat|Number=Sing']),
    );
    expect(latinReadings('Jonathan').map((r) => r.lemma), containsAll(['Jonathan', 'Jonathas']));
    expect(latinReadings('Joabem').where((r) => r.pos == 'name'), isEmpty);
  });

  test('attested names and peoples respect case, number and spelling', () {
    for (final (word, lemma, features) in [
      ('Philisthaeos', 'Philisthæus', 'Case=Acc|Number=Plur'),
      ('Medorum', 'Medus', 'Case=Gen|Number=Plur'),
      ('Chananæum', 'Chananæus', 'Case=Acc|Number=Sing'),
      ('Euphraten', 'Euphrates', 'Case=Acc|Number=Sing'),
      ('Helciæ', 'Helcias', 'Case=Gen|Number=Sing'),
      ('Godoliam', 'Godolias', 'Case=Acc|Number=Sing'),
      ('Jacobum', 'Jacobus', 'Case=Acc|Number=Sing'),
      ('Joppen', 'Joppe', 'Case=Acc|Number=Sing'),
      ('Nicanoris', 'Nicanor', 'Case=Gen|Number=Sing'),
      ('Sodomorum', 'Sodoma', 'Case=Gen|Number=Plur'),
      ('Moabitarum', 'Moabita', 'Case=Gen|Number=Plur'),
      ('ASSYRIORVM', 'Assyrius', 'Case=Gen|Number=Plur'),
      ('Chaldaeis', 'Chaldæus', 'Case=Dat|Number=Plur'),
      ('Chaldæis', 'Chaldæus', 'Case=Abl|Number=Plur'),
      ('Jeremiam', 'Jeremias', 'Case=Acc|Number=Sing'),
      ('Ioannem', 'Joannes', 'Case=Acc|Number=Sing'),
      ('Israëli', 'Israël', 'Case=Dat|Number=Sing'),
      ('Herodis', 'Herodes', 'Case=Gen|Number=Sing'),
      ('Mardochaeum', 'Mardochæus', 'Case=Acc|Number=Sing'),
      ('Demetrii', 'Demetrius', 'Case=Gen|Number=Sing'),
      ('Eliseus', 'Eliseus', 'Case=Nom|Number=Sing'),
      ('Antiochum', 'Antiochus', 'Case=Acc|Number=Sing'),
      ('Simonis', 'Simon', 'Case=Gen|Number=Sing'),
    ]) {
      expect(
        latinReadings(word).any((r) => r.lemma == lemma && r.features == features),
        isTrue,
        reason: word,
      );
    }
  });

  test('oblique forms keep all plausible singular cases', () {
    for (final (word, lemma, cases) in [
      ('Libano', 'Libanus', ['Dat', 'Abl']),
      ('Jojadæ', 'Jojada', ['Gen', 'Dat']),
      ('Sarviae', 'Sarvia', ['Gen', 'Dat']),
    ]) {
      final names = latinReadings(word).where((r) => r.lemma == lemma);
      expect(
        names.map((r) => r.features),
        unorderedEquals(cases.map((c) => 'Case=$c|Number=Sing')),
        reason: word,
      );
    }
  });
}
