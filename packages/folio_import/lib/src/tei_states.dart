import 'dart:math';

import 'package:folio_core/folio_core.dart';
import 'package:xml/xml.dart';

import 'report.dart';
import 'tokenise.dart';

/// What the header of a TEI document says about the states of its text: the witnesses with
/// their hands, the persons who propose readings, and the stages in which it was written.
///
/// Also collects what is outside the text: the variants of a separate apparatus, which is
/// joined to the words by [addTo] once the text is there.
class TeiStates {
  TeiStates(XmlDocument document, this._result, {int placesBefore = 0})
    : _apps = placesBefore,
      _from = _result.pack.tokenCount {
    for (final e in document.descendantElements) {
      switch (e.localName) {
        case 'witness':
          _witness(e);
        case 'handNote' when _id(e) != null:
          _add(_described(e, StateKind.hand));
        case 'listChange' when !_isRevision(e):
          _stages(e);
        case 'variantEncoding':
          _method ??= e.getAttribute('method');
        case 'app' when _isApart(e):
          _apart.add(e);
          for (final name in const ['from', 'to']) {
            if (_pointer(e.getAttribute(name)) case final id?) places.add(id);
          }
        case 'lacunaStart' || 'lacunaEnd' || 'witStart' || 'witEnd'
            when !e.ancestorElements.any((a) => const {'lem', 'rdg'}.contains(a.localName)):
          _result.warn('beginning or end of a witness outside of a reading not taken into account');
        case 'transpose':
          final parts = [
            for (final c in e.childElements)
              if (c.localName == 'ptr') ?_pointer(c.getAttribute('target')),
          ];
          _moved.add((e, parts));
          places.addAll(parts);
        case 'person' || 'bibl' || 'biblStruct' || 'editor' || 'org':
          if (_id(e) case final id?) _people[id] = _described(e, StateKind.editor);
      }
    }
  }

  final ImportResult _result;

  /// The first word of this document in the pack.
  final int _from;
  final _states = <String, TextState>{};
  final _people = <String, TextState>{};
  final _apart = <XmlElement>{};

  /// Transpositions, each with the names of what is moved, in the new order.
  final _moved = <(XmlElement, List<String>)>[];
  final _used = <String>{};
  String? _method;

  /// How many places there are, with those of other documents in the same pack.
  int get placeCount => _apps;
  int _apps;

  /// The names of the elements at which variants begin or end.
  final places = <String>{};

  /// Whether the readings of [app] are beside the text, and none of them in it.
  bool _isApart(XmlElement app) =>
      app.getAttribute('from') != null ||
      app.getAttribute('loc') != null ||
      const {'double-end-point', 'location-referenced'}.contains(_method) ||
      app.ancestorElements.any((a) => const {'listApp', 'standOff'}.contains(a.localName));

  bool isApart(XmlElement app) => _apart.contains(app);

  static String? _id(XmlElement e) {
    for (final a in e.attributes) {
      if (a.localName == 'id' && a.value.trim().isNotEmpty) return a.value.trim();
    }
    return null;
  }

  /// `#M`, `M` and `https://example.org/witnesses.xml#M` are the same.
  static String? _pointer(String? value) {
    final plain = value?.trim() ?? '';
    if (plain.isEmpty) return null;
    return plain.substring(plain.lastIndexOf('#') + 1);
  }

  static final _pointerSep = RegExp(r'[\s,;]+');
  static final _url = RegExp(r'\S+://[^\s#]+(?=\s|$)');
  static final _nonSpace = RegExp(r'\S');
  static final _refSep = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  static List<String> pointers(String? value) => [
    for (final p in (value ?? '').split(_pointerSep)) ?_pointer(p),
  ];

  static bool _isRevision(XmlElement e) =>
      e.ancestorElements.any((a) => a.localName == 'revisionDesc');

  /// Adds those that the header did not name.
  void addHands(Iterable<TextState> hands) {
    for (final h in hands) {
      _used.add(h.id);
      _add(h);
    }
  }

  void _add(TextState s) => _states.putIfAbsent(s.id, () => s);

  void _witness(XmlElement e) {
    final id = _id(e) ?? e.getAttribute('n')?.trim();
    if (id == null || id.isEmpty) return;
    final around = e.ancestorElements.where((a) => a.localName == 'witness').firstOrNull;
    final above = around == null ? null : _id(around) ?? around.getAttribute('n');
    // In a list of witnesses those within another can be its hands or its descendants. Only the
    // former have its text, and their names begin with its name.
    final hand = above != null && id.length > above.length && id.startsWith(above);
    final ofHand = e.ancestorElements.any((a) => a.localName == 'handNote');
    final before = ofHand
        ? e.siblingElements
              .takeWhile((s) => s != e)
              .where((s) => s.localName == 'witness')
              .lastOrNull
        : null;
    _add(
      _described(
        e,
        hand || ofHand ? StateKind.hand : StateKind.witness,
        id: id,
        base: hand
            ? above
            : before == null
            ? null
            : _id(before) ?? before.getAttribute('n'),
      ),
    );
  }

  /// The state that [e] tells about.
  static TextState _described(XmlElement e, StateKind kind, {String? id, String? base}) {
    final own = id ?? _id(e)!;
    final siglum = e.childElements
        .where((c) => c.localName == 'abbr' && c.getAttribute('type') == 'siglum')
        .map((c) => c.innerText.replaceAll(_spaces, ' ').trim())
        .firstOrNull;
    return TextState(
      own,
      kind: kind,
      name: _name(e),
      siglum: siglum == null || siglum == own || siglum.isEmpty ? null : siglum,
      base: base,
      sourceLinks: _sourceLinks(e),
      // What an own export says of a witness that was compared as a whole.
      collated: e.childElements.any(
        (c) => c.localName == 'note' && c.getAttribute('type') == 'collated',
      ),
    );
  }

  /// The stages of [list], each after the one before if the list says that they are in order.
  void _stages(XmlElement list) {
    final ordered = list.getAttribute('ordered') == 'true';
    String? before;
    for (final c in list.childElements.where((c) => c.localName == 'change')) {
      final id = _id(c);
      if (id == null) continue;
      _add(_described(c, StateKind.stage, base: ordered ? before : null));
      before = id;
    }
  }

  static final _spaces = RegExp(r'\s+');

  static List<String> _sourceLinks(XmlElement entry) {
    final links = <String>{};
    for (final reference in entry.descendantElements) {
      if (!const {'ref', 'ptr'}.contains(reference.localName) ||
          reference.ancestorElements
              .takeWhile((element) => element != entry)
              .any(
                (element) =>
                    const {'listWit', 'listBibl', 'listChange'}.contains(element.localName),
              )) {
        continue;
      }
      for (final target in (reference.getAttribute('target') ?? '').split(_spaces)) {
        final url = Uri.tryParse(target);
        if (url != null && (url.scheme == 'https' || url.scheme == 'http') && url.host.isNotEmpty) {
          links.add(target);
        }
      }
    }
    return List.unmodifiable(links);
  }

  /// What an entry says, without the lists in it.
  static String? _name(XmlElement e) {
    final out = StringBuffer();
    void read(XmlNode node) {
      if (node is XmlText || node is XmlCDATA) {
        out.write(node.value);
      } else if (node is XmlElement &&
          !const {'listWit', 'listChange', 'listBibl', 'note'}.contains(node.localName) &&
          !(node.localName == 'abbr' && node.getAttribute('type') == 'siglum')) {
        out.write(_isName(node) ? ' ' : '');
        node.children.forEach(read);
      }
    }

    e.children.forEach(read);
    final text = out.toString().replaceAll(_spaces, ' ').trim();
    if (text.isEmpty) return null;
    return text.length <= 300 ? text : '${text.substring(0, 300)}…';
  }

  static bool _isName(XmlElement e) =>
      const {'author', 'title', 'date', 'surname', 'forename', 'persName'}.contains(e.localName);

  /// The number of a new place.
  String nextPlace() => '${++_apps}';

  /// What an [app] says: the element whose words stand in the text, the data of each reading, and
  /// remarks on the place as a whole.
  ({
    XmlElement? shown,
    List<Map<String, String>> readings,
    List<(bool, bool)> apart,
    List<String> notes,
    List<Map<String, String>> edges,
  })
  readings(XmlElement app) {
    final found = <({XmlElement e, Map<String, String> data})>[];
    void collect(XmlElement parent, Map<String, String> given) {
      for (final e in parent.childElements) {
        if (e.localName == 'rdgGrp') {
          collect(e, {...given, ..._about(e)});
        } else if (e.localName == 'lem' || e.localName == 'rdg') {
          found.add((e: e, data: {'text': wordsOf(e), ...given, ..._about(e)}));
        }
      }
    }

    collect(app, const {});
    XmlElement? shown =
        (found.where((r) => r.e.localName == 'lem').firstOrNull ?? found.firstOrNull)?.e;
    final place = nextPlace(), notes = <String>[], edges = <Map<String, String>>[];
    final byName = <String, Map<String, String>>{
      for (final r in found) ...{?_id(r.e): r.data, ?r.e.getAttribute('n'): r.data},
    };
    for (final r in found) {
      final e = r.e, d = r.data;
      if (_id(e) ?? e.getAttribute('n') case final key?) d['key'] = key;
      if (identical(e, shown)) d['shown'] = 'yes';
      if (d['text']!.isEmpty && e.descendantElements.any((c) => c.localName == 'gap')) {
        d['kind'] = NoReading.missing;
      }
      // Its witnesses can stand after it.
      if (!d.containsKey('wit')) {
        final next = e.nextElementSibling;
        if (next?.localName == 'wit') d['wit'] = _sigla(next!.innerText);
      }
    }
    // Those whose only reading is that they begin or end here.
    final silent = <Map<String, String>>[];
    for (final r in [...found]) {
      final marks = [
        for (final m in r.e.descendantElements)
          if (_edges.contains(m.localName)) m,
      ];
      final wit = r.data['wit'];
      if (marks.isEmpty || wit == null) continue;
      final names = {for (final m in marks) m.localName}, empty = r.data['text']!.isEmpty;
      if (empty && names.contains('lacunaStart')) {
        // It lacks the words of this place already.
        r.data['kind'] = NoReading.missing;
        if (names.contains('lacunaEnd')) continue;
      }
      for (final name in names) {
        edges.add({'wit': wit, 'edge': name});
      }
      if (!empty || names.contains('lacunaStart') || identical(r.e, shown)) continue;
      // Else it has the words of the lemma, or of the reading that is named.
      silent.add(r.data);
      found.remove(r);
      final same = _pointer(marks.map((m) => m.getAttribute('copyOf')).nonNulls.firstOrNull);
      final like =
          (same == null ? null : found.where((o) => _id(o.e) == same).firstOrNull) ??
          found.where((o) => identical(o.e, shown)).firstOrNull;
      // If the edition names nobody for the lemma, and nobody has other words, there is nothing to say.
      if (like != null &&
          (like.data.containsKey('wit') ||
              !identical(like.e, shown) ||
              found.any((o) => o != like && o.data['kind'] != NoReading.missing))) {
        like.data.update('wit', (w) => '$w $wit', ifAbsent: () => wit);
      }
    }
    // The editor takes words out that the witnesses of the lemma have, unless it says elsewhere who
    // has them: then these are the ones that leave them out.
    if (shown != null && shown.descendantElements.any((d) => d.localName == 'surplus')) {
      final lemma = found.firstWhere((r) => identical(r.e, shown));
      final whole = wordsOf(shown, surplus: true);
      if (lemma.data['wit'] != null && !found.any((r) => r != lemma && r.data['text'] == whole)) {
        found.add((
          e: shown,
          data: {...lemma.data..remove('shown'), 'text': whole, 'wit': lemma.data.remove('wit')!},
        ));
        lemma.data['shown'] = 'yes';
      }
    }
    // A lemma that only repeats one of the readings, which has the witnesses.
    if (shown?.localName == 'lem') {
      final lemma = found.firstWhere((r) => identical(r.e, shown)).data;
      if (!lemma.containsKey('wit') && !lemma.containsKey('source')) {
        final same = found.where((r) => r.data != lemma && r.data['text'] == lemma['text']);
        if (same.firstOrNull case final own?) {
          own.data['shown'] = 'yes';
          found.removeWhere((r) => identical(r.data, lemma));
        }
      }
    }
    for (final e in app.childElements) {
      switch (e.localName) {
        case 'note':
          if (e.descendantElements.any((d) => d.localName == 'graph')) {
            _descent(e, byName);
            continue;
          }
          if (e.descendantElements.any((d) => d.localName == 'listRelation')) {
            _result.warn('judgement on the origin of readings left out');
            continue;
          }
          final text = wordsOf(e, notes: true);
          if (text.isEmpty) continue;
          final about = pointers(e.getAttribute('target')).map((id) => byName[id]).nonNulls;
          if (about.isEmpty) notes.add(text);
          for (final d in about) {
            d.update('note', (n) => '$n; $text', ifAbsent: () => text);
          }
        case 'witDetail':
          _detail(e, byName, found);
      }
    }
    notes.addAll([for (final d in silent) ?d['note']]);
    for (final e in edges) {
      _used.addAll(pointers(e['wit']));
    }
    if (silent.isNotEmpty && found.length == 1 && !found.single.data.containsKey('wit')) {
      found.clear();
    }
    for (final r in found) {
      r.data['app'] = place;
      if (app.getAttribute('type') case final type?) r.data['type'] = type;
      _used.addAll(pointers(r.data['wit']));
      for (final s in pointers(r.data['source'])) {
        if (_people.containsKey(s) || !_states.containsKey(s)) {
          _add(_people[s] ?? TextState(s, kind: StateKind.editor));
        }
      }
    }
    return (
      shown: shown,
      readings: [for (final r in found) r.data],
      apart: [for (final r in found) apartOf(r.e)],
      notes: notes,
      edges: edges,
    );
  }

  static const _edges = {'lacunaStart', 'lacunaEnd', 'witStart', 'witEnd'};

  /// The type of the marks on the places where a witness begins or ends, or a gap in it does. [addTo]
  /// takes them out again.
  static const edge = '\u0000edge';

  static String _sigla(String? wit) => pointers(wit).join(' ');

  /// What the attributes of a reading or a group of readings say.
  Map<String, String> _about(XmlElement e) {
    String? of(String name) => switch (e.getAttribute(name)?.trim()) {
      '' || null => null,
      final v => v,
    };
    final kind = of('type'), hand = _pointer(of('hand'));
    final wit = _sigla(of('wit'));
    // The address of a passage that is quoted is nobody who reads something.
    final source = _sigla(of('source')?.replaceAll(_url, ''));
    // In the transcription of one manuscript the hands are the witnesses.
    if (hand != null && wit.isEmpty) {
      _add(TextState(hand, kind: StateKind.hand));
    }
    return {
      'wit': ?(wit.isEmpty ? hand : wit),
      if (source.isNotEmpty) 'source': source,
      'hand': ?(wit.isEmpty ? null : hand),
      if (kind != null) 'kind': _lost.contains(kind) ? NoReading.missing : kind,
      'cause': ?of('cause'),
      'by': ?_pointer(of('resp')),
      'cert': ?of('cert'),
      'seq': ?of('varSeq'),
      if (of('require') case final r?) 'requires': _sigla(r),
      if (of('exclude') case final x?) 'excludes': _sigla(x),
    };
  }

  static const _lost = {'lac', 'lacuna', 'lacunose', 'lacunosa', 'illegible'};

  /// Which reading arose from which, in the graph that programs for the genealogy of manuscripts
  /// use.
  void _descent(XmlElement note, Map<String, Map<String, String>> byName) {
    for (final arc in note.descendantElements.where((d) => d.localName == 'arc')) {
      final from = _pointer(arc.getAttribute('from')), to = _pointer(arc.getAttribute('to'));
      if (from == null || to == null) continue;
      final parent = byName[from]?['key'] ?? from;
      byName[to]?.update('parent', (p) => '$p $parent', ifAbsent: () => parent);
    }
    // One without arrows says that the order is open.
    if (note.descendantElements.any((d) => d.localName == 'graph')) {
      for (final reading in byName.values) {
        reading.putIfAbsent('parent', () => '');
      }
    }
  }

  void _detail(
    XmlElement e,
    Map<String, Map<String, String>> byName,
    List<({XmlElement e, Map<String, String> data})> found,
  ) {
    final wit = _sigla(e.getAttribute('wit')), type = e.getAttribute('type') ?? '';
    final targets = pointers(e.getAttribute('target')), text = wordsOf(e, notes: true);
    if (_lost.contains(type) || type == 'ambiguous') {
      found.add((
        e: e,
        data: {
          'text': '',
          'wit': wit,
          'kind': _lost.contains(type) ? NoReading.missing : NoReading.unclear,
          if (targets.isNotEmpty)
            'targets': targets.map((id) => byName[id]?['key'] ?? id).join(' '),
          if (text.isNotEmpty) 'note': text,
          'cause': ?e.getAttribute('cause'),
        },
      ));
      return;
    }
    final about = targets.map((id) => byName[id]).nonNulls.toList();
    final note = [wit, text].where((s) => s.isNotEmpty).join(': ');
    if (note.isEmpty) return;
    for (final d in about.isEmpty ? [?found.lastOrNull?.data] : about) {
      d.update('note', (n) => '$n; $note', ifAbsent: () => note);
    }
  }

  /// The words that a reading, a note or a deletion puts into the text: of an apparatus within it
  /// the reading of the edition, and nothing that is deleted there.
  static String wordsOf(
    XmlElement e, {
    bool notes = false,
    bool additions = true,
    bool deletions = false,
    bool surplus = false,
  }) {
    final (:words, apart: _) = _read(
      e,
      notes: notes,
      additions: additions,
      deletions: deletions,
      surplus: surplus,
    );
    return words;
  }

  /// Whether the words of a reading or a deletion begin and end with a space: then they do not go on
  /// in the letters beside them.
  static (bool, bool) apartOf(XmlElement e) => _read(e, deletions: e.localName == 'del').apart;

  static ({String words, (bool, bool) apart}) _read(
    XmlElement e, {
    bool notes = false,
    bool additions = true,
    bool deletions = false,
    bool surplus = false,
  }) {
    final out = StringBuffer();
    void read(XmlNode node) {
      if (node is XmlText || node is XmlCDATA) {
        out.write(node.value);
        return;
      }
      if (node is! XmlElement) return;
      switch (node.localName) {
        case 'note' when !notes:
        case 'del' when !deletions:
        case 'surplus' when !deletions && !surplus:
        case 'metamark' || 'fw' || 'witDetail' || 'wit' || 'gap':
          return;
        case 'add' when !additions:
          return;
        case 'app':
          final all = node.childElements;
          final shown =
              all.where((c) => c.localName == 'lem').firstOrNull ??
              node.descendantElements.where((c) => c.localName == 'rdg').firstOrNull;
          if (shown != null) shown.children.forEach(read);
        case 'choice':
          final all = node.childElements;
          final shown =
              all.where((c) => const {'orig', 'sic', 'abbr'}.contains(c.localName)).firstOrNull ??
              all.firstOrNull;
          if (shown != null) shown.children.forEach(read);
        case 'lb' || 'pb' || 'cb' || 'gb' || 'milestone':
          if (node.getAttribute('break') != 'no') out.write(' ');
        case 'w' || 'l' || 'p' || 'ab' || 'seg':
          // Words can stand without anything between them.
          final apart = node.localName != 'seg';
          if (apart) out.write(' ');
          node.children.forEach(read);
          if (apart) out.write(' ');
        default:
          node.children.forEach(read);
      }
    }

    e.children.forEach(read);
    final written = out.toString().replaceAll(_spaces, ' ');
    return (words: written.trim(), apart: (written.startsWith(' '), written.endsWith(' ')));
  }

  /// Gives the pack the states, and the variants that are not within its text. [placeOf] says where
  /// the elements of [places] are.
  void addTo(PackBuilder pack, Map<String, Annotation> placeOf) {
    for (final app in _apart) {
      _addApart(pack, app, placeOf);
    }
    for (final (e, parts) in _moved) {
      _addMoved(pack, e, [for (final p in parts) ?placeOf[p]], parts.length);
    }
    _addGaps(pack);
    final states = handsAmong(_states, used: _used);
    pack.states.addAll([
      for (final s in states)
        // The scholars of a bibliography, and hands that did nothing, are not in the way.
        if (s.kind != StateKind.hand || s.base != null || s.name != null || _used.contains(s.id)) s,
    ]);
  }

  /// Adds the text with the [parts] in another order, as [e] says, to the one that has them as they were
  /// written.
  void _addMoved(PackBuilder pack, XmlElement e, List<Annotation> parts, int named) {
    final written = [...parts]..sort((a, b) => a.start - b.start);
    final fits =
        parts.length == named &&
        named > 1 &&
        !parts.any((p) => p.end <= p.start) &&
        !written.indexed.any((w) => w.$1 > 0 && written[w.$1 - 1].end > w.$2.start);
    if (!fits) return _result.warn('transposition whose parts were not found');
    final start = written.first.start, end = written.last.end, app = nextPlace();
    final who = {...pointers(e.getAttribute('hand')), ...pointers(e.getAttribute('change'))};
    _used.addAll(who);
    pack.annotations
      ..add(
        Annotation('reading', start, end, {
          'text': _wordsIn(pack, start, end),
          'shown': 'yes',
          'app': app,
        }),
      )
      ..add(
        Annotation('reading', start, end, {
          'text': [
            for (final (i, p) in parts.indexed) ...[
              _wordsIn(pack, p.start, p.end),
              if (i + 1 < written.length && written[i].end < written[i + 1].start)
                _wordsIn(pack, written[i].end, written[i + 1].start),
            ],
          ].join(' '),
          'kind': 'transposition',
          'app': app,
          if (who.isNotEmpty) 'wit': who.join(' '),
        }),
      );
  }

  void _addApart(PackBuilder pack, XmlElement app, Map<String, Annotation> placeOf) {
    final from = placeOf[_pointer(app.getAttribute('from'))];
    final to = placeOf[_pointer(app.getAttribute('to'))] ?? from;
    final (:shown, readings: all, apart: _, :notes, :edges) = readings(app);
    final lemma = shown?.localName == 'lem'
        ? all.where((r) => r.containsKey('shown')).firstOrNull ?? {'text': wordsOf(shown!)}
        : null;
    // Without a lemma the words between the two places are the reading of the edition.
    if (lemma == null) {
      for (final r in all) {
        r.remove('shown');
      }
    }
    void add(String own, Annotation Function(Map<String, String> data) mark) {
      if (all.isEmpty) return;
      for (final r in [
        if (lemma == null) {'text': own, 'shown': 'yes', 'app': all.first['app']!},
        ...all,
      ]) {
        pack.annotations.add(mark(r));
      }
    }

    int start, end;
    if (from != null && to != null) {
      start = from.start;
      end = max(start, to.end);
      if (_exactly(pack, from, to) case (
        :final text,
        :final spans,
        :final first,
        at: (final a, final z),
      )) {
        add(
          text.substring(a, z).trim(),
          (data) =>
              exactMark((start: a, end: z, type: 'reading', data: data), first, spans, text, ''),
        );
      } else {
        add(_wordsIn(pack, start, end), (data) => Annotation('reading', start, end, data));
      }
    } else {
      final loc = app.getAttribute('loc') ?? app.getAttribute('n');
      final passage = loc == null ? null : _passages(pack)[_plainRef(loc)];
      if (passage == null) {
        _result.warn('variant without a place in the text left out');
        return;
      }
      final words = [
        for (final m in wordPattern.allMatches(lemma?['text'] ?? ''))
          fold(m[0]!, pack.info.language),
      ];
      final places = _find(pack, words, passage), loose = places.isEmpty;
      if (places.length > 1) _result.warn('variant put at the first of several equal places');
      start = places.firstOrNull ?? passage.$1;
      end = start + (loose ? 0 : words.length);
      if (loose) _result.warn('variant whose words are not known kept as a remark on the passage');
      add(
        _wordsIn(pack, start, end),
        (data) => Annotation('reading', start, end, {...data, if (loose) 'loose': 'yes'}),
      );
    }
    for (final n in notes) {
      pack.annotations.add(Annotation('note', end, end, {'text': n, 'kind': 'apparatus'}));
    }
    for (final e in edges) {
      pack.annotations.add(Annotation(edge, start, end, e));
    }
  }

  /// Says of each witness where it has no text: in its gaps, and beside the excerpts of which it consists.
  ///
  /// Where only one end is known, the other one is not guessed, except that a witness which breaks off or
  /// begins later does so for all of the text behind or before.
  void _addGaps(PackBuilder pack) {
    final marks = [
      for (final a in pack.annotations)
        if (a.type == edge) a,
    ];
    if (marks.isEmpty) return;
    pack.annotations.removeWhere((a) => a.type == edge);
    final last = pack.tokenCount;
    final points = <String, List<({int at, bool lacks, String name})>>{};
    for (final a in marks) {
      final name = a.data['edge']!, lacks = name == 'lacunaStart' || name == 'witEnd';
      // Before which word it is, if there are no words at the place.
      final behind = a.end > a.start || (int.tryParse(a.data['at'] ?? '') ?? 0) == 0 ? 0 : 1;
      final at = (lacks ? a.end : a.start) + behind;
      for (final w in pointers(a.data['wit'])) {
        (points[w] ??= []).add((at: at, lacks: lacks, name: name));
      }
    }
    // Where the edition names a witness for some words, it has them, whatever is said about the rest.
    final has = <String, List<(int, int)>>{};
    for (final a in pack.annotations) {
      if (a.type != 'reading' || a.end <= a.start || a.data['kind'] == NoReading.missing) continue;
      for (final w in pointers(a.data['wit'])) {
        if (points.containsKey(w)) (has[w] ??= []).add((a.start, a.end));
      }
    }
    final gaps = <(int, int), List<String>>{};
    for (final MapEntry(key: w, value: all) in points.entries) {
      all.sort((a, b) => a.at != b.at ? a.at - b.at : (a.lacks ? 1 : 0) - (b.lacks ? 1 : 0));
      final found = <(int, int)>[];
      if (!all.first.lacks) {
        all.first.name == 'witStart'
            ? found.add((_from, all.first.at))
            : _result.warn('end of a gap that does not begin anywhere');
      }
      for (final (i, p) in all.indexed) {
        final next = all.elementAtOrNull(i + 1);
        if (p.lacks && next == null) {
          found.add((p.at, last));
        } else if (p.lacks && !next!.lacks) {
          found.add((p.at, next.at));
        } else if (next != null && p.lacks == next.lacks) {
          _result.warn('gap or excerpt of a witness of which only one end is known');
        }
      }
      final kept = [...?has[w]]..sort((a, b) => a.$1 - b.$1);
      for (var (from, to) in found) {
        for (final (a, b) in kept) {
          if (b <= from || a >= to) continue;
          if (a > from) (gaps[(from, a)] ??= []).add(w);
          from = max(from, b);
        }
        if (from < to) (gaps[(from, to)] ??= []).add(w);
      }
    }
    for (final MapEntry(key: (from, to), value: who) in gaps.entries) {
      final app = nextPlace();
      // Of half a book only the first and last words, as in print.
      final text = to - from <= 60
          ? _wordsIn(pack, from, to)
          : '${_wordsIn(pack, from, from + 3)} … ${_wordsIn(pack, to - 3, to)}';
      pack.annotations
        ..add(Annotation('reading', from, to, {'text': text, 'shown': 'yes', 'app': app}))
        ..add(
          Annotation('reading', from, to, {
            'text': '',
            'kind': NoReading.missing,
            'wit': who.join(' '),
            'app': app,
          }),
        );
    }
  }

  String _wordsIn(PackBuilder pack, int start, int end) => [
    for (var t = start; t < end; t++) ...[
      (_words ??= pack.words)[t],
      if (t + 1 < end) pack.after(t).contains(_nonSpace) ? pack.after(t) : ' ',
    ],
  ].join();

  /// The characters from [from] to [to], which can be within a word or behind a stop, if both are in one
  /// passage.
  ({String text, List<FixedToken> spans, int first, (int, int) at})? _exactly(
    PackBuilder pack,
    Annotation from,
    Annotation to,
  ) {
    int? number(Annotation a, String key) => int.tryParse(a.data[key] ?? '');
    final first = number(from, 'first');
    if (first == null || first != number(to, 'first')) return null;
    final a = number(from, 'begins')!, z = max(a, number(to, 'ends')!);
    final words = _words ??= pack.words, spans = <FixedToken>[];
    final text = StringBuffer(' ' * number(from, 'lead')!);
    for (var t = first; t < number(from, 'behind')! && text.length <= z; t++) {
      final start = text.length;
      text.write(words[t]);
      spans.add((start: start, end: text.length, layers: const {}));
      text.write(pack.after(t));
    }
    return (
      text: '$text',
      spans: spans,
      first: first,
      at: (min(a, text.length), min(z, text.length)),
    );
  }

  static String _plainRef(String ref) => ref.trim().toLowerCase().replaceAll(_refSep, '.');

  Map<String, (int, int)>? _byRef;
  Map<String, (int, int)> _passages(PackBuilder pack) =>
      _byRef ??= {for (final MapEntry(:key, :value) in pack.places.entries) _plainRef(key): value};

  List<String>? _folded, _words;

  List<int> _find(PackBuilder pack, List<String> words, (int, int) passage) {
    if (words.isEmpty) return const [];
    final all = _folded ??= [for (final w in pack.words) fold(w, pack.info.language)];
    return [
      for (var t = passage.$1; t + words.length <= passage.$2; t++)
        if ([for (final (i, w) in words.indexed) all[t + i] == w].every((same) => same)) t,
    ];
  }
}

/// All [states], those among them that are hands of others as such, and these others. `01*`, `01C2` and `Mc` are
/// hands of `01` and `M`, though the list of witnesses does not say so. Only those [used] are looked at.
List<TextState> handsAmong(Map<String, TextState> states, {Iterable<String>? used}) {
  final out = {...states}, look = used ?? states.keys.toList();
  final all = {...states.keys, ...look};
  for (final id in look) {
    if (out[id] case final s? when s.base != null || s.name != null) continue;
    if (out[id]?.kind == StateKind.editor) continue;
    final m = _handOf.firstMatch(id);
    final base = m?[1];
    if (base == null || !(all.contains(base) || _number.hasMatch(base))) continue;
    final n = int.tryParse(_trailingDigits.firstMatch(m![2]!)?[0] ?? '') ?? 0;
    final before = '$base${m[2]!.replaceAll(_trailingDigits, '')}${n - 1}';
    out[id] = TextState(
      id,
      kind: StateKind.hand,
      base: n > 1 && all.contains(before) ? before : base,
      siglum: out[id]?.siglum,
      collated: out[id]?.collated ?? false,
      sourceLinks: out[id]?.sourceLinks ?? const [],
    );
    out.putIfAbsent(base, () => TextState(base));
  }
  return out.values.toList();
}

final _handOf = RegExp(r'^(.+?)(\*+|ac|pc|[Cc]\d*)$');
final _number = RegExp(r'^[PL]?\d+$');
final _trailingDigits = RegExp(r'\d+$');

/// The mark [m] on the words of a passage, and where it begins and ends among the characters if
/// that is not where the words do.
Annotation exactMark(
  ({int start, int end, String type, Map<String, String> data}) m,
  int first,
  List<FixedToken> spans,
  String text,
  String ref,
) {
  if (spans.isEmpty) return Annotation(m.type, first, first, {...m.data, 'in': ref});
  var from = m.start.clamp(0, text.length), to = m.end.clamp(from, text.length);
  while (to > from && _aBlank.hasMatch(text[to - 1])) {
    to--;
  }
  while (from < to && _aBlank.hasMatch(text[from])) {
    from++;
  }
  if (from < to) {
    // First index where `spans[i].end > from`.
    var lo = 0, hi = spans.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (spans[mid].end <= from) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    if (lo < spans.length && spans[lo].start < to) {
      final a = lo;
      // Last index >= a where `spans[i].start < to`.
      var bLo = a, bHi = spans.length;
      while (bLo < bHi) {
        final mid = (bLo + bHi) >> 1;
        if (spans[mid].start < to) {
          bLo = mid + 1;
        } else {
          bHi = mid;
        }
      }
      final b = bLo - 1, start = spans[a].start;
      return Annotation(m.type, first + a, first + b + 1, {
        ...m.data,
        if (from != start || to != spans[b].end) ...{
          'from': '${from - start}',
          'to': '${to - start}',
        },
      });
    }
  }
  // Before a word, or after one if the text goes on with a comma or ends.
  var wLo = 0, wHi = spans.length;
  while (wLo < wHi) {
    final mid = (wLo + wHi) >> 1;
    if (spans[mid].start <= from) {
      wLo = mid + 1;
    } else {
      wHi = mid;
    }
  }
  var w = wLo - 1;
  if (w + 1 < spans.length &&
      (w < 0 || from > spans[w].end) &&
      text.substring(from, spans[w + 1].start).trim().isEmpty) {
    w++;
    from = to = spans[w].start;
  }
  if (w < 0) w = 0;
  final start = spans[w].start;
  return Annotation(m.type, first + w, first + w, {
    ...m.data,
    'at': '${from - start}',
    if (to > from) 'to': '${to - start}',
  });
}

final _aBlank = RegExp(r'\s');
