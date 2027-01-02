part of '../export.dart';

/// The states of a text and its variants as TEI has them: a list of witnesses and an `<app>` at each
/// place where they differ.
///
/// Most programs for editions only read an apparatus that stands in the text, around the words that
/// differ. Elements cannot overlap, though, and places can. So those that do not fit into
/// the others stand after the header, and point to marks in the text.
class _TeiApparatus {
  _TeiApparatus(this.pack, Iterable<int> passages) : _states = TextStates.of(pack) {
    final chosen = passages.toSet(), inTheWay = <(int, int)>[];
    final places = [
      for (final (i, p) in _states.places.indexed)
        // Deletions and additions are written as such.
        if (!p.marked)
          if (_passageOf(p) case final passage when chosen.contains(passage))
            (place: p, passage: passage, order: i, at: _range(p)),
    ];
    // The widest first, so that the others can be in it.
    places.sort((a, b) {
      final first = a.at.$1 - b.at.$1;
      if (first != 0) return first;
      final wider = b.at.$2 - a.at.$2;
      return wider != 0 ? wider : a.order - b.order;
    });
    for (final (:place, :passage, :order, :at) in places) {
      _used.add(place);
      final (from, to) = at;
      while (inTheWay.isNotEmpty && inTheWay.last.$2 <= from) {
        inTheWay.removeLast();
      }
      final fits =
          !place.loose &&
          (from == to ||
              place.end <= pack.end(passage) && (inTheWay.isEmpty || to <= inTheWay.last.$2));
      if (fits && from < to) inTheWay.add(at);
      final entry = (place: place, order: order);
      if (fits) {
        (_inside[passage] ??= []).add(entry);
        continue;
      }
      _apart.add(entry);
      if (place.loose) continue;
      (_anchors[passage] ??= []).add((place: place, order: order, end: false));
      (_anchors[pack.passageOf(place.end - 1)] ??= []).add((place: place, order: order, end: true));
    }
    // Which of them the text names. The other changes in it have theirs, too.
    final named = {
      for (final s in pack.states) s.id,
      for (final p in _states.places)
        for (final r in p.readings) ...r.states,
    }..remove(TextStates.rest);
    final changed = _states.places.any((p) => p.marked);
    for (final s in _states.states.values) {
      final made = const {TextStates.first, TextStates.last}.contains(s.id);
      if (named.contains(s.id) && !(changed && made && !pack.states.any((o) => o.id == s.id))) {
        _listed.add(s);
      }
    }
    _listed.forEach(idOf);
  }

  final Pack pack;
  final TextStates _states;
  final _used = <VariationPlace>[], _listed = <TextState>[];
  final _inside = <int, List<_TeiEntry>>{};
  final _anchors = <int, List<_TeiAnchor>>{};
  final _apart = <_TeiEntry>[];
  final _ids = <String, String>{}, _taken = <String>{};

  bool get isEmpty => _used.isEmpty && _listed.isEmpty;

  /// Whether a passage without words has something in some state.
  bool isAt(int passage) => _inside.containsKey(passage);

  int _passageOf(VariationPlace p) => switch (p.passage) {
    final passage? => passage,
    // Between two passages, a point belongs to the end of the earlier one.
    _ when p.end == p.start && p.from == null && p.start > 0 => pack.passageOf(p.start - 1),
    _ => pack.passageOf(min(p.start, pack.tokenCount - 1)),
  };

  /// Where each word begins, counted in characters from the beginning of the text.
  late final _begins = () {
    final text = pack.layer('text')!, after = pack.layer('after')!;
    final out = Int32List(pack.tokenCount + 1);
    for (var t = 0; t < pack.tokenCount; t++) {
      out[t + 1] = out[t] + text.value(t).length + after.value(t).length;
    }
    return out;
  }();

  (int, int) _range(VariationPlace p) {
    final from = _begins[p.start] + (p.from ?? 0);
    if (p.end == p.start) return (from, max(from, _begins[p.start] + (p.to ?? p.from ?? 0)));
    final last = _begins[p.end - 1] + pack.layer('text')!.value(p.end - 1).length;
    return (from, p.to == null ? last : max(from, _begins[p.start] + p.to!));
  }

  /// A name that XML allows. The [state] keeps its own as the sign that the edition prints.
  String idOf(TextState state) => _ids[state.id] ??= () {
    final own = _plainId(state.id), base = _states.states[state.base];
    // In a list of witnesses, the name of a hand begins with that of its manuscript.
    final above = state.kind == StateKind.stage || base == null || base.id == state.id
        ? null
        : idOf(base);
    var id = above == null || own.length > above.length && own.startsWith(above)
        ? own
        : '$above.$own';
    for (var n = 2; !_taken.add(id); n++) {
      id = '$own.$n';
    }
    return id;
  }();

  static final _invalidIdChar = RegExp(
    r'[^A-Za-z0-9\u00C0-\u00D6\u00D8-\u00F6\u0391-\u03A9\u03B1-\u03C9._-]',
  );
  static final _invalidIdStart = RegExp('[0-9.-]');

  static String _plainId(String id) {
    final plain = id.replaceAllMapped(
      _invalidIdChar,
      (m) => '_${m[0]!.codeUnitAt(0).toRadixString(16)}_',
    );
    return plain.startsWith(_invalidIdStart) ? 'w$plain' : plain;
  }

  String _pointers(Iterable<String> states) =>
      [for (final id in states) '#${idOf(_states.states[id] ?? TextState(id))}'].join(' ');

  /// The value of an attribute that names a hand or a stage.
  String pointer(String id) => _states.states.containsKey(id) ? _pointers([id]) : id;

  /// The attribute that names the state [id] at a change.
  String kindOf(String id) => _states.states[id]?.kind == StateKind.stage ? 'change' : 'hand';

  /// What the names in `wit` and `source` mean, for the description of the source.
  List<String> get sources {
    final witnesses = _listed.where(_isWitness).toList();
    final editors = _listed.where((s) => s.kind == StateKind.editor);
    final below = <String, List<TextState>>{};
    for (final s in witnesses) {
      if (_isBelow(s)) (below[s.base!] ??= []).add(s);
    }
    final done = <TextState>{};
    String entry(TextState s) {
      done.add(s);
      final hands = [
        for (final h in below[s.id] ?? const <TextState>[])
          if (!done.contains(h)) entry(h),
      ];
      return '<witness xml:id="${idOf(s)}">${_named(s)}${s.collated ? _collated : ''}'
          '${hands.isEmpty ? '' : '\n<listWit>${hands.join()}</listWit>'}</witness>';
    }

    return [
      if (witnesses.isNotEmpty)
        '<listWit>\n${[for (final s in witnesses)
          if (!_isBelow(s)) entry(s)].join('\n')}\n</listWit>',
      if (editors.isNotEmpty)
        '<listBibl>\n${[for (final s in editors) '<bibl xml:id="${idOf(s)}">${_named(s)}</bibl>'].join('\n')}\n</listBibl>',
    ];
  }

  static const _collated =
      '<note type="collated">Compared word by word: it has the words of the text wherever nothing is said.</note>';

  /// Whether [s] stands below its manuscript, and not on its own.
  bool _isBelow(TextState s) =>
      s.kind != StateKind.stage &&
      s.kind != StateKind.editor &&
      _listed.any((o) => o.id == s.base && o.kind != StateKind.editor && o.kind != StateKind.stage);

  /// Whether [s] is in the list of witnesses. So is a first hand, if others changed what it wrote.
  bool _isWitness(TextState s) =>
      s.kind == StateKind.witness ||
      s.kind == StateKind.hand &&
          (_isBelow(s) || _listed.any((o) => o.base == s.id && _isBelow(o)));

  String _named(TextState s) => [
    if (s.sign != idOf(s)) '<abbr type="siglum">${_x(s.sign)}</abbr>',
    if (s.name case final name?) _x(name),
    for (final url in s.sourceLinks) '<ptr target="${_attribute(url)}"/>',
  ].join(' ');

  /// How the apparatus is encoded.
  String get encoding => _used.isEmpty
      ? ''
      : '<encodingDesc>${[if (_inside.isNotEmpty || _apart.isEmpty) '<variantEncoding method="parallel-segmentation" location="internal"/>', if (_apart.any((a) => !a.place.loose)) '<variantEncoding method="double-end-point" location="external"/>', if (_apart.any((a) => a.place.loose)) '<variantEncoding method="location-referenced" location="external"/>'].join()}</encodingDesc>';

  /// The stages of the text, and the hands of a text that is itself a manuscript.
  List<String> get profile {
    final stages = _listed.where((s) => s.kind == StateKind.stage), out = <String>[];
    if (stages.isNotEmpty) {
      final lists = <List<TextState>>[];
      for (final s in stages) {
        if (lists.isNotEmpty && s.base == lists.last.last.id) {
          lists.last.add(s);
        } else {
          lists.add([s]);
        }
      }
      out.add(
        '<creation>${[
          for (final l in lists) '<listChange${l.length > 1 ? ' ordered="true"' : ''}>${[for (final s in l) '<change xml:id="${idOf(s)}">${_named(s)}</change>'].join()}</listChange>',
        ].join()}</creation>',
      );
    }
    final hands = _listed.where((s) => s.kind == StateKind.hand && !_isWitness(s));
    if (hands.isNotEmpty) {
      out.add(
        '<handNotes>${[for (final s in hands) '<handNote xml:id="${idOf(s)}">${_named(s)}</handNote>'].join()}</handNotes>',
      );
    }
    return out;
  }

  /// The places whose apparatus is not in the text.
  List<String> get apart => _apart.isEmpty
      ? const []
      : [
          '<standOff><listApp>',
          for (final (:place, :order) in _apart)
            place.loose
                ? '<app loc="${_attribute(pack.refs[_passageOf(place)])}"${_typeOf(place)}>'
                      '${_readings(place, order, lemma: false)}</app>'
                : '<app from="#p$order" to="#p$order.e"${_typeOf(place)}>'
                      '${_lemma(place, order)}${_x(place.lemmaOf(pack))}</lem>${_readings(place, order)}</app>',
          '</listApp></standOff>',
        ];

  static String _typeOf(VariationPlace p) => switch (p.readings.firstOrNull?.data['type']) {
    final type? when type.trim().isNotEmpty => ' type="${_attribute(_oneWord(type))}"',
    _ => '',
  };

  static final _ws = RegExp(r'\s+');
  static String _oneWord(String s) => s.trim().replaceAll(_ws, '-');

  VariantReading? _shown(VariationPlace p) =>
      p.readings.where((r) => r.shown && r.isText).firstOrNull;

  /// The beginning of the reading of the edition.
  String _lemma(VariationPlace p, int order) {
    final shown = _shown(p);
    return '<lem${_about(p, shown ?? const VariantReading('', {}, shown: true), order)}>';
  }

  /// All other readings, and what is said about them. [tight] says whether a letter or stop stands
  /// directly before and after them: then words that are not a part of those bring a space with them.
  String _readings(
    VariationPlace p,
    int order, {
    bool lemma = true,
    (bool, bool) tight = (false, false),
  }) {
    final shown = lemma ? _shown(p) : null, out = StringBuffer(), notes = StringBuffer();
    for (final r in p.readings) {
      final note = r.data['note'] ?? '';
      if (r.data['kind'] == NoReading.unclear) {
        final targets = [
          for (final name in _names(r.data['targets']))
            for (final other in p.readings)
              if (other.data['key'] == name) '#${_idIn(p, other, order)}',
        ];
        notes.write(
          '<witDetail type="ambiguous"${_about(p, r, order)}'
          '${targets.isEmpty ? '' : ' target="${targets.join(' ')}"'}>${_x(note.isEmpty ? r.data['cause'] ?? '' : note)}</witDetail>',
        );
        continue;
      }
      if (note.isNotEmpty) {
        notes.write('<note target="#${_idIn(p, r, order)}">${_x(note)}</note>');
      }
      if (identical(r, shown)) continue;
      final joins = r.data['joins'] ?? '';
      final words = r.text.isEmpty
          ? ''
          : [
              if (tight.$1 && !joins.contains('<')) ' ',
              _x(r.text),
              if (tight.$2 && !joins.contains('>')) ' ',
            ].join();
      out.write(
        '<rdg${_about(p, r, order)}>${r.isMissing && words.isEmpty ? '<gap/>' : words}</rdg>',
      );
    }
    // As the programs for the genealogy of manuscripts have it.
    final arcs = [
      for (final r in p.readings)
        if (r.data['key'] case final key?)
          for (final parent in r.parents) (parent, key),
    ];
    if (p.readings.any((r) => r.data.containsKey('parent'))) {
      final nodes = {
        for (final r in p.readings)
          if (r.isText) ?r.data['key'],
        for (final (from, to) in arcs) ...[from, to],
      };
      notes.write(
        '<note><graph type="directed">'
        '${[for (final n in nodes) '<node n="${_attribute(n)}"/>'].join()}'
        '${[for (final (from, to) in arcs) '<arc from="${_attribute(from)}" to="${_attribute(to)}"/>'].join()}'
        '</graph></note>',
      );
    }
    return '$out$notes';
  }

  static String _idIn(VariationPlace p, VariantReading r, int order) =>
      'p$order.${p.readings.indexOf(r) + 1}';

  /// The attributes of a reading.
  String _about(VariationPlace p, VariantReading r, int order) {
    final who = {
      for (final id in r.states)
        if (id != TextStates.rest) id,
      // TEI has no sign for all others.
      if (r.states.contains(TextStates.rest))
        for (final s in _listed)
          if (s.kind != StateKind.editor && identical(_states.readingOf(s.id, p).$1, r)) s.id,
      if (r.shown && (_shown(p) ?? r) == r) ..._states.silentAt(p),
    };
    final editors = {
      for (final id in who)
        if (_states.states[id]?.kind == StateKind.editor) id,
    };
    final kind = r.data['kind'] ?? '', key = r.data['key'];
    // Only what something points to needs a name.
    final named =
        r.isText &&
        ((r.data['note'] ?? '').isNotEmpty ||
            key != null && p.readings.any((o) => _names(o.data['targets']).contains(key)));
    String of(String name, String? value) =>
        value == null || value.trim().isEmpty ? '' : ' $name="${_attribute(value.trim())}"';
    return [
      if (named || r.isMissing && (r.data['note'] ?? '').isNotEmpty)
        ' xml:id="${_idIn(p, r, order)}"',
      of('n', key),
      if (r.isMissing && r.text.isNotEmpty)
        ' type="lacuna"'
      else if (r.isText && !const {'base', surplus}.contains(kind))
        of('type', _oneWord(kind)),
      of('wit', _pointers(who.difference(editors))),
      of('source', _pointers(editors)),
      if (r.data['hand'] case final hand?) of('hand', pointer(hand)),
      if (r.data['by'] case final by?) of('resp', _plainId(by) == by ? '#$by' : by),
      if (r.data['kind'] != NoReading.unclear) of('cause', r.data['cause']),
      of('cert', r.data['cert']),
      of('varSeq', r.data['seq']),
    ].join();
  }

  static List<String> _names(String? names) => [...?names?.split(' ').where((n) => n.isNotEmpty)];
}
