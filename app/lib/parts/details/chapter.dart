part of '../details.dart';

/// Bible commentaries require the source edition's verse numbering. Tafsir
/// entries use sura and ayah boundaries, independent of the translation.
Future<List<Json>> _studyNotes(Shelf shelf, Pack pack, int start, int end, [List<String>? only]) {
  final from = pack.refs[start], to = pack.refs[end];
  if (isQuran(pack)) {
    if (!shelf.packs.any(
      (info) => isTafsirInfo(info) && (only == null || only.isEmpty || only.contains(info.id)),
    )) {
      return SynchronousFuture(const <Json>[]);
    }
    return () async {
      final rows = <Json>[];
      for (final info in shelf.packs) {
        if (!isTafsirInfo(info) || (only != null && only.isNotEmpty && !only.contains(info.id))) {
          continue;
        }
        final source = await shelf.openTransient(info.id);
        for (final place in tafsirPlaces(source, from, to)) {
          rows.add({
            'id': info.id,
            'ref': source.refs[place],
            'language': info.language,
            'text': source.passageText(place),
          });
        }
      }
      return rows;
    }();
  }
  if (pack.info.references != 'bible') {
    if (!shelf.packs.any((p) => explains(p, pack.info))) return SynchronousFuture(const <Json>[]);
    return () async {
      final result = await runCommand(shelf, 'notes', {
        'ref': start == end ? from : '$from-$to',
        'text': pack.info.id,
        if (only != null && only.isNotEmpty) 'sources': only.join(','),
      });
      return (result['notes'] as List).cast<Json>();
    }();
  }
  if (verseCode(from) == null || verseCode(to) == null || !shelf.packs.any(hasBibleNotes)) {
    return SynchronousFuture(const <Json>[]);
  }
  return () async {
    final result = await runCommand(shelf, 'notes', {
      'ref': start == end ? from : '$from-$to',
      'numbering': pack.info.numbering ?? 'original',
      if (only != null && only.isNotEmpty) 'sources': only.join(','),
    });
    return (result['notes'] as List).cast<Json>();
  }();
}

/// Sort sources once, retaining the order of the passages within each one.
List<Json> _orderedSources(Shelf shelf, Pack pack, List<Json> rows) {
  final byId = <String, List<Json>>{};
  for (final row in rows) {
    (byId[row['id'] as String] ??= []).add(row);
  }
  final languages = {pack.info.language, shelf.activeLanguage, ...shelf.readers}.toList();
  int rank(PackInfo info) {
    final index = languages.indexOf(info.language);
    return index < 0 ? languages.length : index;
  }

  final sources = shelf.packs.where((p) => byId.containsKey(p.id)).toList()
    ..sort((a, b) {
      final x = shelf.preferredSources.contains(a.id), y = shelf.preferredSources.contains(b.id);
      if (x != y) return x ? -1 : 1;
      final order = rank(a).compareTo(rank(b));
      if (order != 0) return order;
      final language = trLanguage(a.language).compareTo(trLanguage(b.language));
      if (language != 0) return language;
      final title = a.shownTitle.compareTo(b.shownTitle);
      return title == 0 ? a.id.compareTo(b.id) : title;
    });
  return [for (final p in sources) ...byId[p.id]!];
}

Widget _preference(Shelf shelf, String id) {
  final preferred = shelf.preferredSources.contains(id);
  return IconButton(
    tooltip: preferred ? tr('Remove study preference') : tr('Prefer in study pane'),
    icon: Icon(preferred ? Icons.star : Icons.star_border),
    onPressed: () => shelf.togglePreferred(id),
  );
}

Widget _browseNotes(BuildContext context, Pack pack, int at) => TextButton.icon(
  onPressed: () =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => _ChapterBrowser(pack, at))),
  icon: const Icon(Icons.library_books_outlined),
  label: Text(tr('Browse chapter notes')),
);

List<Mark> personalNotes(Shelf shelf, Pack pack, int start, int end) {
  final entries = <int, Mark>{};
  for (final mark in shelf.marks) {
    if (mark.text != pack.info.id || mark.note.isEmpty) continue;
    final p = pack.find(mark.ref).firstOrNull;
    if (p != null && p >= start && p <= end && pack.refs[p] == mark.ref) entries[p] = mark;
  }
  return [for (final p in entries.keys.toList()..sort()) entries[p]!];
}

final _hasNotes = Expando<bool>();

/// Read the notes supplied by the edition without selecting a verse.
class ChapterNotes extends StatelessWidget {
  const ChapterNotes(this.pack, this.passage, {super.key});

  final Pack pack;
  final int passage;

  static bool available(Shelf shelf, Pack pack) {
    final quran = isQuran(pack);
    return shelf.marks.any((m) => m.text == pack.info.id && m.note.isNotEmpty) ||
        shelf.items.any((i) => quran ? isTafsirInfo(i.info) : hasBibleNotes(i.info)) ||
        (_hasNotes[pack] ??= pack.annotations.any((a) => a.type == 'note'));
  }

  @override
  Widget build(BuildContext context) {
    final ref = pack.refs[passage];
    final dot = ref.lastIndexOf('.');
    final chapter = dot < 0 ? ref : ref.substring(0, dot);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _EmbeddedNotes(pack, chapter, key: ValueKey((pack, chapter))),
        _browseNotes(context, pack, passage),
      ],
    );
  }
}

class _EmbeddedNotes extends StatefulWidget {
  const _EmbeddedNotes(this.pack, this.chapter, {super.key});
  final Pack pack;
  final String chapter;
  @override
  State<_EmbeddedNotes> createState() => _EmbeddedNotesState();
}

class _EmbeddedNotesState extends State<_EmbeddedNotes> {
  late final pack = widget.pack;
  late final chapter = widget.chapter;
  late final notes = <int, List<Annotation>>{
    for (final p in pack.find(chapter))
      if (notesOf(pack, p) case final entries when entries.isNotEmpty) p: entries,
  };
  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) return const SizedBox.shrink();
    final info = pack.info;
    final size = ShelfScope.of(context).textSize;
    return ExpansionTile(
      key: ValueKey((info.id, chapter)),
      tilePadding: EdgeInsets.zero,
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      title: Text(tr('Chapter notes · {0}', [shownRef(chapter, info.references)])),
      subtitle: Text(noteSourceOf(info.id) ?? tr('Included with this edition')),
      children: [
        for (final entry in notes.entries) ...[
          SectionTitle(shownRef(pack.refs[entry.key], info.references)),
          for (final note in entry.value) ...[
            _LongText(note.data['text']!, style: readingStyle(context, info.language, size * 0.92)),
            QuickTranslation.note(info, note.data['text']!),
          ],
        ],
        SourceCredit(info, name: tr('Notes in the text')),
      ],
    );
  }
}

class _ChapterBrowser extends StatefulWidget {
  const _ChapterBrowser(this.pack, this.at);
  final Pack pack;
  final int at;
  @override
  State<_ChapterBrowser> createState() => _ChapterBrowserState();
}

class _ChapterBrowserState extends State<_ChapterBrowser> {
  late final pack = widget.pack;
  late int at = widget.at;
  String query = '', source = '';
  bool readerNumbers = false;
  String get chapter {
    final ref = pack.refs[at];
    final dot = ref.lastIndexOf('.');
    return dot < 0 ? ref : ref.substring(0, dot);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final places = pack.find(chapter);
    return Scaffold(
      appBar: AppBar(title: Text(tr('Browse chapter notes'))),
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: tr('Previous chapter'),
                  onPressed: places.first == 0 ? null : () => setState(() => at = places.first - 1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Expanded(
                  child: Text(shownRef(chapter, pack.info.references), textAlign: TextAlign.center),
                ),
                IconButton(
                  tooltip: tr('Next chapter'),
                  onPressed: places.last + 1 >= pack.passageCount
                      ? null
                      : () => setState(() => at = places.last + 1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                onChanged: (v) => setState(() => query = v.trim()),
                decoration: InputDecoration(
                  labelText: tr('Filter notes or references'),
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: _ChapterResults(
                pack,
                places,
                query,
                key: ValueKey((chapter, shelf.items)),
                source: source,
                onSource: (v) => setState(() => source = v),
                readerNumbers: readerNumbers,
                onNumbers: (v) => setState(() => readerNumbers = v),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChapterResults extends StatefulWidget {
  const _ChapterResults(
    this.pack,
    this.places,
    this.query, {
    super.key,
    required this.source,
    required this.onSource,
    required this.readerNumbers,
    required this.onNumbers,
  });
  final String source;
  final ValueChanged<String> onSource;
  final bool readerNumbers;
  final ValueChanged<bool> onNumbers;
  final Pack pack;
  final List<int> places;
  final String query;
  @override
  State<_ChapterResults> createState() => _ChapterResultsState();
}

class _ChapterResultsState extends State<_ChapterResults> {
  late final pack = widget.pack;
  late final included = [
    for (final p in widget.places)
      for (final a in notesOf(pack, p))
        <String, Object?>{'id': pack.info.id, 'ref': pack.refs[p], 'text': a.data['text']!},
  ];
  late final downloaded = _load();

  Future<List<Json>> _load() async {
    // Headers may precede the first verse or follow the final one.
    final verses = widget.places
        .where(
          (p) => isQuran(pack) ? ayahSpan(pack.refs[p]) != null : verseCode(pack.refs[p]) != null,
        )
        .toList();
    if (verses.isEmpty) return const [];
    return _studyNotes(ShelfScope.read(context), pack, verses.first, verses.last);
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return Later<List<Json>>(downloaded, explain: explain, (notes) {
      final sources = {for (final i in shelf.packs) i.id: i, pack.info.id: pack.info};
      final rows = <Widget>[];
      final query = widget.query;
      final ayahs = isQuran(pack) ? ayahSpan(query) : null;
      final normalized = normaliseRef(query, 'bible');
      final verse = isQuran(pack) ? null : verseCode(normalized);
      final terms = <String, String>{};
      final mapped = <String, List<int>>{};
      bool matches(String ref, PackInfo source, String text) {
        if (query.isEmpty) return true;
        if (ayahs != null) {
          final span = ayahSpan(ref);
          return span != null &&
              span.sura == ayahs.sura &&
              span.first <= ayahs.last &&
              span.last >= ayahs.first;
        }
        if (verse != null) {
          final parts = ref.split('~').first.split('-');
          final a = verseCode(parts.first), b = verseCode(parts.last);
          if (a == null || b == null) return false;
          if (!widget.readerNumbers) return a <= verse && b >= verse;
          final targets = mapped.putIfAbsent(
            source.id,
            () => [for (final r in correspondingRefs(normalized, pack.info, source)) ?verseCode(r)],
          );
          return targets.any((n) => a <= n && n <= b);
        }
        final language = source.language;
        final term = terms.putIfAbsent(language, () => fold(query, language));
        return fold(text, language).contains(term);
      }

      final ordered = [..._orderedSources(shelf, pack, notes), ...included];
      final own = personalNotes(shelf, pack, widget.places.first, widget.places.last);
      const personal = '@personal';
      final choices = <String, String>{
        '': tr('All sources'),
        if (own.isNotEmpty || widget.source == personal) personal: tr('Personal notes'),
        for (final id in {
          for (final n in ordered) n['id'] as String,
          if (sources.containsKey(widget.source)) widget.source,
        })
          id: id == pack.info.id
              ? noteSourceOf(id) ?? tr('Included with this edition')
              : sources[id]!.shownTitle,
      };
      final selected = choices.containsKey(widget.source) ? widget.source : '';
      final private = [
        if (selected.isEmpty || selected == personal)
          for (final m in own)
            if (matches(m.ref, pack.info, '${m.ref} ${m.place} ${m.note}')) m,
      ];
      if (private.isNotEmpty) {
        rows.add(SectionTitle(tr('Personal notes')));
        for (final mark in private) {
          rows.add(
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(mark.place),
              subtitle: SelectableText(mark.note),
              trailing: IconButton(
                tooltip: tr('Change the note'),
                icon: const Icon(Icons.edit_note),
                onPressed: () => editNote(context, mark),
              ),
            ),
          );
        }
      }
      String? last;
      for (final note in ordered) {
        if (selected.isNotEmpty && selected != note['id']) continue;
        final info = sources[note['id']]!;
        final embedded = info.id == pack.info.id;
        final name = (embedded ? noteSourceOf(info.id) : null) ?? info.shownTitle;
        final ref = note['ref'] as String, body = note['text'] as String;
        final shown = shownRef(ref.split('~').first, info.references);
        if (!matches(ref, info, '$name $shown $ref $body')) continue;
        if (last != info.id) {
          rows.add(
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(name),
              subtitle: Text(
                embedded ? tr('Included with this edition') : trLanguage(info.language),
              ),
              trailing: embedded ? null : _preference(shelf, info.id),
            ),
          );
          rows.add(SourceCredit(info));
          last = info.id;
        }
        rows.add(
          Column(
            key: ValueKey((info.id, ref, rows.length)),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                icon: const Icon(Icons.menu_book_outlined),
                onPressed: () => openReader(context, info.id, ref: ref),
                label: Text(shown),
              ),
              _LongText(body, style: readingStyle(context, info.language, shelf.textSize)),
              QuickTranslation.note(info, body),
            ],
          ),
        );
      }
      final numbering =
          verse != null &&
          choices.keys.any(
            (id) => sources[id] != null && sources[id]!.numbering != pack.info.numbering,
          );
      return ListView(
        key: ValueKey((widget.query, selected, widget.readerNumbers)),
        padding: const EdgeInsets.all(16),
        children: [
          if (choices.length > 2 || selected.isNotEmpty)
            DropdownButton<String>(
              isExpanded: true,
              value: selected,
              items: [
                for (final e in choices.entries)
                  DropdownMenuItem(
                    value: e.key,
                    child: Text(e.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (v) {
                if (v != null) widget.onSource(v);
              },
            ),
          if (numbering)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(tr('Use verse numbers from {0}', [pack.info.shownTitle])),
              subtitle: widget.readerNumbers
                  ? null
                  : Text(tr('Each source uses its own numbering.')),
              value: widget.readerNumbers,
              onChanged: widget.onNumbers,
            ),
          if (rows.isEmpty) Message(tr('No matching notes.')),
          ...rows,
        ],
      );
    });
  }
}
