import 'package:folio_core/folio_core.dart';
import 'package:folio_import/folio_import.dart';
import 'package:test/test.dart';

String _prose(String word) => '${List.filled(60, word).join(' ')}.';

Pack _import(String text, {String id = 'x'}) => Pack.open(
  importGutenberg(
    'The Project Gutenberg eBook\n\n*** START OF THE PROJECT GUTENBERG EBOOK X ***\n\n$text\n\n'
    '*** END OF THE PROJECT GUTENBERG EBOOK X ***\n\nLicence',
    PackInfo(
      id: id,
      language: 'en',
      title: 'X',
      licence: Licence.parse('CC0-1.0'),
      attribution: 'none',
      source: 'none',
    ),
  ).pack.build(),
);

Map<String, String> _heads(Pack p) => {
  for (final a in p.annotations)
    if (a.type == 'head') p.refs[p.passageOf(a.start)]: '${a.data['text']}',
};

List<String> _refs(Pack p) => [for (var i = 0; i < p.passageCount; i++) p.refs[i]];

void main() {
  test('Johnston checks book boundaries and separates numbered passages from glosses', () {
    const id = 'spiritual-texts.pg2526';
    final blocks = <String>[];
    for (final (book, count) in [('I', 51), ('II', 55), ('III', 55), ('IV', 34)]) {
      blocks.add('INTRODUCTION TO BOOK $book');
      blocks.add('1. Introductory note');
      blocks.add('BOOK $book');
      for (var n = 1; n <= count; n++) {
        blocks.add(switch ((book, n)) {
          ('II', 5) => '5 The darkness of ignorance',
          ('III', 34) => '34 By perfectly concentrated Meditation',
          _ => '$n. Interpretation',
        });
        blocks.add('A separate gloss.');
      }
    }
    final text = blocks.join('\n\n');
    final p = _import(text, id: id);
    expect(_refs(p).where((r) => r.startsWith('ys.')), hasLength(195));
    expect(p.passageText(p.findExact('ys.3.34')!), isNot(contains('gloss')));
    expect(p.passageText(p.findExact('ys.2.5')!), contains('ignorance'));
    expect(
      () => _import(text.replaceFirst('2. Interpretation', '3. Duplicate'), id: id),
      throwsFormatException,
    );
    expect(() => _import(text.split('BOOK IV').first, id: id), throwsFormatException);
  });

  test('paragraphs are cited by book and chapter, and headings stand above them', () {
    final p = _import('''
Produced by A Volunteer

THE BOOK

By Somebody

CONTENTS

PREFACE
BOOK I. OF ONE THING
BOOK II.

PREFACE

${_prose('before')}

BOOK I. OF ONE THING

CHAPTER I

Of something

First here.

Second here.

CHAPTER II.

${_prose('part')}

BOOK II.

INTRODUCTION

Again.

CHAPTER I.

[Illustration]

Last.

INDEX

Things, 3

End of the Project Gutenberg EBook of X''');
    expect(_refs(p), [
      'front.1', 'preface.1', '1.1.1', '1.1.2', '1.2.1', '2.introduction.1', '2.1.1', 'index.1', //
    ]);
    expect(_heads(p), {
      'front.1': 'THE BOOK',
      'preface.1': 'PREFACE',
      '1.1.1': 'BOOK I. OF ONE THING\nCHAPTER I\nOf something',
      '1.2.1': 'CHAPTER II.',
      '2.introduction.1': 'BOOK II.\nINTRODUCTION',
      '2.1.1': 'CHAPTER I.',
      'index.1': 'INDEX',
    });
  });

  test('a division goes on after what stands between its parts', () {
    final p = _import('''
FIRST PART.

One.

FIRST DIVISION.

Two.

APPENDIX. On something else

Three.

SECOND DIVISION—ON THE REST

Four.

THE REST—BOOK I—OF IT

Five.''');
    expect(_refs(p), ['1.p1', '1.1.1', '1.appendix.1', '1.2.p1', '1.2.1.1']);
  });

  test('resuming a chapter discards the saved sections of the preceding chapter', () {
    final p = _import('''
BOOK I

CHAPTER I

SECTION I

The first chapter remains readable.

APPENDIX. A DIGRESSION

The intervening prose stays with the book.

CHAPTER II

The second chapter opens here.

SECTION II

The new section stays in the second chapter.

CHAPTER III

The third chapter remains readable.''');
    expect(_refs(p), ['1.1.1.1', '1.appendix.1', '1.2.p1', '1.2.2.1', '1.3.1']);
    expect(p.passageText(p.findExact('1.2.2.1')!), contains('second chapter'));
  });

  test('numerals are chapters only where nothing else is', () {
    expect(_refs(_import('I\n\nOne.\n\nII\n\nTwo.\n\nIII\n\nThree.')), ['1.1', '2.1', '3.1']);
    expect(_refs(_import('CHAPTER I\n\nI.\n\nOne.\n\nII.\n\nTwo.\n\nIII.\n\nThree.')), [
      '1.1',
      '1.2',
      '1.3',
    ]);
  });

  test('verses keep their lines, and page numbers become marks', () {
    final p = _import('''
BOOK I

Mother of Rome, delight of Gods and men,
Dear Venus that beneath the gliding stars
  Makest to teem the many-voyaged main

{12}

A line of prose that goes on {13} over
the end of the line.''');
    expect(p.passageText(0), contains('men,\nDear Venus'));
    expect(p.passageText(1), 'A line of prose that goes on over the end of the line.');
    final pages = [
      for (final a in p.annotations)
        if (a.type == 'page') a,
    ];
    expect([for (final a in pages) a.data['n']], ['12', '13']);
    expect(p.layer('text')!.value(pages.last.start), 'over');
  });

  test('a text without divisions is numbered, and nothing of it is lost', () {
    final p = _import('A Title\n\nPart of it is prose.\n\nMore.');
    expect(_refs(p), ['1', '2', '3']);
    expect(p.passageText(1), 'Part of it is prose.');
  });
}
