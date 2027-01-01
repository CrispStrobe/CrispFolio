import 'dart:async';
import 'dart:convert';

import 'package:file_selector/file_selector.dart' show openFile;
import 'package:flutter/services.dart';
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart'
    show
        Json,
        researchCommand,
        researchCsv,
        researchExamples,
        researchMethods,
        researchScript,
        researchStatuses;
import 'package:material_ui/material_ui.dart';

import '../data/shelf.dart';
import '../parts/common.dart';
import '../parts/hits.dart';
import '../parts/save_file.dart';
import '../words/words.dart';
import 'console_page.dart';
import 'reader_page.dart';

/// The editable JSON is the same document accepted by folio research.
class ResearchPage extends StatefulWidget {
  const ResearchPage({super.key, required this.pack, this.query, this.structure});

  final Pack pack;
  final String? query;
  final String? structure;

  @override
  State<ResearchPage> createState() => _ResearchPageState();
}

class _ResearchPageState extends State<ResearchPage> {
  static const _pretty = JsonEncoder.withIndent('  ');
  static const _operations = {
    'coverage': 'Annotation coverage',
    'richness': 'Lexical diversity',
    'features': 'Feature counts',
    'keyness': 'Keyness',
    'kwic': 'Concordance',
    'collocations': 'Collocations',
    'sketch': 'Word Sketch',
    'ngrams': 'N-grams',
    'reuse': 'Text reuse',
    'semantic': 'Semantic parallels',
  };

  late final _editor = TextEditingController(
    text: _pretty.convert({
      'version': 1,
      'text': widget.pack.info.id,
      'steps': [
        {'op': 'coverage', 'structure': ?widget.structure},
        {'op': 'richness', 'structure': ?widget.structure},
        if (widget.query case final q? when q.trim().isNotEmpty)
          {'op': 'kwic', 'query': q, 'structure': ?widget.structure},
      ],
    }),
  );
  late final _query = TextEditingController(
    text: widget.query ?? '[pos="VERB" & morph="Voice=Pass"] [pos="ADP"]',
  );
  String _op = 'features', _layer = 'pos', _unit = 'passage', _marking = 'all';
  String? _source, _table, _error;
  bool _busy = false;
  Json? _result;
  int _start = 0;
  static const _pageSize = 10;

  Map<String, List<Json>> get _tables => _result!['tables'] as Map<String, List<Json>>;

  @override
  void dispose() {
    _editor.dispose();
    _query.dispose();
    super.dispose();
  }

  void _invalidate() {
    _error = null;
    _result = null;
    _table = null;
    _start = 0;
  }

  Future<void> _try(Future<void> Function() work) async {
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await work();
    } catch (e) {
      if (mounted) setState(() => _error = e is FormatException ? e.message : '$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open() async {
    final file = await openFile();
    if (file == null) return;
    final Object? doc = jsonDecode(await file.readAsString());
    if (!mounted) return;
    if (doc is! Json) throw const FormatException('Choose a JSON recipe or a saved run');
    final recipe = doc['recipe'] ?? doc;
    if (recipe is! Json || recipe['version'] != 1) {
      throw const FormatException('Choose a version 1 recipe');
    }
    setState(() {
      _invalidate();
      _source = null;
      _editor.text = _pretty.convert(recipe);
    });
  }

  Future<void> _save(String name, String data) async {
    final box = context.findRenderObject() as RenderBox?;
    final from = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    await saveFile(name, utf8.encode(data), from: from);
  }

  Future<void> _savePinned() => _save('pinned.json', _pretty.convert(_result!['recipe']));

  Future<void> _run() async {
    final shelf = ShelfScope.of(context);
    setState(_invalidate);
    final result = await researchCommand(shelf, {'recipe': _editor.text});
    if (!mounted) return;
    setState(() {
      _result = result;
      _table = _tables.keys.last;
    });
  }

  bool get _needsReference => const {'reuse', 'semantic', 'keyness'}.contains(_op);

  Future<void> _addRowCheck(String table) async {
    final doc = jsonDecode(_editor.text) as Json;
    final checks = doc['checks'] as List<Object?>? ?? <Object?>[];
    final ids = {for (final item in checks.whereType<Json>()) item['id']};
    var id = '${table}_rows';
    for (var i = 2; ids.contains(id); i++) {
      id = '${table}_rows_$i';
    }
    int? count;
    final expected = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text('${trMessage('Expected rows')} · $table'),
          content: TextField(
            key: const ValueKey('expected-rows'),
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(labelText: trMessage('Count after filters and limits')),
            onChanged: (v) => update(() => count = int.tryParse(v)),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(
              onPressed: count == null ? null : () => Navigator.pop(context, count),
              child: Text(trMessage('Add check')),
            ),
          ],
        ),
      ),
    );
    if (!mounted || expected == null) return;
    checks.add({'id': id, 'table': table, 'rows': expected});
    doc['checks'] = checks;
    setState(() {
      _invalidate();
      _editor.text = _pretty.convert(doc);
    });
  }

  void _append() {
    try {
      final Object? doc = jsonDecode(_editor.text);
      if (doc is! Json) throw const FormatException('Expected a JSON recipe');
      final steps = doc['steps'];
      if (steps is! List<Object?>) throw const FormatException('Expected a list of steps');
      if (_needsReference && _source != null && doc['reference'] != _source) {
        if (doc.containsKey('pins') || doc.containsKey('reference')) {
          throw const FormatException(
            'Edit the reference in the recipe to change an existing comparison',
          );
        }
        doc['reference'] = _source;
      }
      if (_needsReference && doc['reference'] == null) {
        throw const FormatException('Choose a reference text first');
      }
      final names = {for (final step in steps.whereType<Json>()) step['id'] ?? step['op']};
      var id = _op;
      for (var i = 2; names.contains(id); i++) {
        id = '${_op}_$i';
      }
      steps.add({
        'op': _op,
        if (id != _op) 'id': id,
        if (_op == 'features' || _op == 'keyness') 'layer': _layer,
        if (_op == 'features') 'unit': _unit,
        if (const {'coverage', 'features', 'keyness', 'richness', 'kwic'}.contains(_op))
          'structure': ?widget.structure,
        if (_op == 'kwic' || _op == 'collocations') 'query': _query.text,
        if (_op == 'sketch') 'word': _query.text,
        if (_op == 'reuse' || _op == 'semantic') 'marking': _marking,
        if (_op == 'reuse') ...{'mode': 'hybrid', 'min_tokens': 4},
        if (_op == 'semantic') ...{
          'model': 'meaning',
          'offset': 0,
          'count': 20,
          'min_cosine': 0.72,
        },
        if (_op == 'ngrams') ...{'n': 3, 'min_freq': 2},
        if (_op == 'collocations') ...{'window': 5, 'metric': 'logDice'},
      });
      setState(() {
        _invalidate();
        _editor.text = _pretty.convert(doc);
      });
    } on FormatException catch (e) {
      setState(() => _error = e.message);
    }
  }

  /// Update both the editable recipe and the pinned copy in this run. A
  /// decision follows the pair of spans even if two methods retrieved it.
  void _review(Json row, String status, String note) {
    final key = row['review_key'] as String;
    final decision = {'status': status, 'note': note};
    final doc = jsonDecode(_editor.text) as Json;
    setState(() {
      for (final recipe in [doc, _result!['recipe'] as Json]) {
        final reviews = recipe['reviews'] as Json? ?? <String, Object?>{};
        reviews[key] = decision;
        recipe['reviews'] = reviews;
      }
      _editor.text = _pretty.convert(doc);
      for (final rows in _tables.values) {
        for (final item in rows) {
          if (item['review_key'] == key) item.addAll(decision);
        }
      }
    });
  }

  Future<void> _note(Json row) async {
    var value = row['note'] as String;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Review note'),
        content: TextFormField(
          initialValue: value,
          minLines: 2,
          maxLines: 6,
          onChanged: (v) => value = v,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (mounted && saved == true) _review(row, row['status'] as String, value);
  }

  Widget _choices(
    String label,
    String? value,
    Map<String, String> options,
    void Function(String) update,
  ) => DropdownButtonFormField<String>(
    key: ValueKey('$label-$value'),
    initialValue: options.containsKey(value) ? value : null,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final item in options.entries)
        DropdownMenuItem(
          value: item.key,
          child: Text(item.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: _busy ? null : (v) => setState(() => update(v!)),
  );

  Map<String, String> _labels(List<String> labels) => {for (final label in labels) label: label};

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    return PageFrame(
      title: 'Research recipes',
      children: [
        Text(widget.pack.info.shownTitle, style: Theme.of(context).textTheme.titleLarge),
        const Text(
          'Add steps or edit the JSON. Recipes read installed texts and leave them unchanged.',
        ),
        const SizedBox(height: 12),
        _choices('Analysis', _op, _operations, (v) => _op = v),
        if (_op == 'features' || _op == 'keyness')
          _choices(
            'Layer',
            _layer,
            _labels([
              'surface',
              'lemma',
              'pos',
              'xpos',
              'relation',
              'morph',
              'morph:Voice',
              'morph:Case',
              'morph:Gender',
              'morph:Number',
              'morph:Tense',
            ]),
            (v) => _layer = v,
          ),
        if (_op == 'features')
          _choices('Unit', _unit, _labels(['pack', 'part', 'passage']), (v) => _unit = v),
        if (_needsReference)
          _choices('Reference for this recipe', _source, {
            for (final p in shelf.packs)
              if (p.id != widget.pack.info.id && isText(p)) p.id: '${p.shownTitle} · ${p.id}',
            for (final sc in shelf.searchScopes.scopes) 'scope:${sc.id}': 'Scope · ${sc.name}',
          }, (v) => _source = v),
        if (_op == 'reuse' || _op == 'semantic')
          _choices('Target markup', _marking, const {
            'all': 'All candidates',
            'unmarked_or_unknown': 'Unmarked or markup unavailable',
            'unmarked': 'Unmarked only',
            'unknown': 'Markup unavailable',
            'marked': 'Marked only',
          }, (v) => _marking = v),
        if (_op == 'semantic')
          const Text('Prepare both texts in Search by meaning. Edit the passage range below.'),
        if (const {'kwic', 'collocations', 'sketch'}.contains(_op))
          TextField(
            enabled: !_busy,
            controller: _query,
            decoration: InputDecoration(
              labelText: _op == 'sketch' ? 'Word or lemma' : 'Corpus query',
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _busy ? null : _append,
            icon: const Icon(Icons.add),
            label: const Text('Add step'),
          ),
        ),
        TextField(
          key: const ValueKey('research-editor'),
          controller: _editor,
          readOnly: _busy,
          minLines: 4,
          maxLines: 10,
          autocorrect: false,
          enableSuggestions: false,
          smartQuotesType: SmartQuotesType.disabled,
          smartDashesType: SmartDashesType.disabled,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
          decoration: const InputDecoration(labelText: 'Recipe JSON', border: OutlineInputBorder()),
          onChanged: (_) => setState(_invalidate),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            FilledButton.icon(
              onPressed: _busy ? null : () => unawaited(_try(_run)),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Run recipe'),
            ),
            TextButton(
              onPressed: _busy ? null : () => unawaited(_try(_open)),
              child: const Text('Open JSON'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => unawaited(_try(() => _save('study.json', _editor.text))),
              child: const Text('Save recipe'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => unawaited(
                      _try(() async {
                        await Clipboard.setData(ClipboardData(text: _editor.text));
                        shelf.notices.say('Recipe copied');
                      }),
                    ),
              child: const Text('Copy recipe'),
            ),
          ],
        ),
        const SelectableText('folio research --recipe=@study.json'),
        if (_busy) const LinearProgressIndicator(),
        if (_error case final error?) Message(trMessage(error), icon: Icons.error_outline),
        if (_result != null && _table != null) ..._results(),
      ],
    );
  }

  String _value(Object? v) => v is double ? v.toStringAsFixed(4) : v?.toString() ?? '—';

  void _console(String script, {bool run = false}) {
    final page = ConsolePage(pack: widget.pack, initialScript: script, autoRun: run);
    unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page)));
  }

  DataCell _cell(String name, Json row, String field) {
    final value = _value(row[field]);
    final script = researchExamples(_result!, name, row, field);
    if (script != null) {
      return DataCell(
        Tooltip(
          message: 'Inspect up to 100 matches in the Console',
          child: TextButton(onPressed: () => _console(script, run: true), child: Text(value)),
        ),
      );
    }
    if (field == 'ref') {
      final id = row['pack_id'] ?? (row['unit'] == 'passage' ? row['pack'] : null);
      if (id is String) {
        return DataCell(
          TextButton(
            onPressed: () => unawaited(openReader(context, id, ref: value)),
            child: Text(value),
          ),
        );
      }
    }
    return DataCell(SelectableText(value));
  }

  void _selectTable(String table) {
    _table = table;
    _start = 0;
  }

  Widget _checkRow(Json row) {
    final passed = row['passed'] == true;
    final table = row['table'] as String;
    final field = row['column'] ?? 'rows';
    final limit = row['tolerance'];
    final actual = switch (row['reason']) {
      'expected_one_row' => trMessage('Matched ${row['matches']} rows, expected one'),
      'empty_table' => trMessage('Cannot filter an empty table'),
      _ => jsonEncode(row['actual']),
    };
    final details = [
      '$table · $field',
      '${trMessage('Expected')} ${jsonEncode(row['expected'])}${limit == null ? '' : ' ± $limit'}',
      '${trMessage('Observed')} $actual',
    ];
    return ListTile(
      leading: Icon(passed ? Icons.check_circle_outline : Icons.error_outline),
      title: Text('${trMessage(passed ? 'Passed' : 'Failed')} · ${row['id']}'),
      subtitle: Text(details.join('\n')),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => setState(() => _selectTable(table)),
    );
  }

  List<Widget> _results() {
    final name = _table!;
    final rows = _tables[name]!;
    final page = rows.skip(_start).take(_pageSize).toList();
    final pending = _result!['unmatched_reviews'] as List<String>;
    final summary = _result!['check_summary'] as Json?;
    return [
      const SectionTitle('Results'),
      if (summary != null)
        Text(trMessage('Research checks passed · ${summary['passed']}/${summary['total']}')),
      _choices(
        'Table',
        name,
        {
          for (final entry in _tables.entries)
            entry.key: '${entry.key} · ${entry.value.length} rows',
        },
        _selectTable,
      ),
      Wrap(
        spacing: 8,
        children: [
          TextButton(
            onPressed: _busy || rows.isEmpty
                ? null
                : () => unawaited(_try(() => _save('$name.csv', researchCsv(rows)))),
            child: const Text('Save full CSV'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => unawaited(_try(() => _save('run.json', _pretty.convert(_result)))),
            child: const Text('Save run with input checksums'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => unawaited(_try(() => _save('methods.txt', researchMethods(_result!)))),
            child: const Text('Save methods'),
          ),
          TextButton(
            onPressed: _busy ? null : () => unawaited(_try(_savePinned)),
            child: const Text('Save pinned recipe'),
          ),
          TextButton(
            onPressed: () => _console(researchScript(_result!, name)),
            child: const Text('Open in Console'),
          ),
          if (summary != null && name != 'checks')
            TextButton(
              onPressed: () => setState(() => _selectTable('checks')),
              child: Text(trMessage('View checks')),
            ),
          if (!_tables.containsKey('checks') || (summary != null && name != 'checks'))
            TextButton(
              onPressed: _busy || summary?['total'] == 256
                  ? null
                  : () => unawaited(_addRowCheck(name)),
              child: Text(trMessage('Add row check')),
            ),
        ],
      ),
      if (pending.isNotEmpty)
        Message('${pending.length} saved reviews did not match a returned passage pair.'),
      if (name == 'checks' && summary != null)
        ...page.map(_checkRow)
      else if (rows.isEmpty)
        const Message('No rows returned. Check coverage, filters and thresholds.')
      else if (rows.first.containsKey('review_key')) ...[
        const Message(
          'Inspect both contexts. A match can reflect a common source. Missing markup is '
          'inconclusive. Save the recipe or run to keep your decisions.',
        ),
        for (final row in page) _pair(row),
      ] else
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: [for (final k in rows.first.keys) DataColumn(label: Text(k))],
            rows: [
              for (final row in page)
                DataRow(cells: [for (final k in rows.first.keys) _cell(name, row, k)]),
            ],
          ),
        ),
      if (rows.length > _pageSize)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Previous rows',
              onPressed: _start == 0 ? null : () => setState(() => _start -= _pageSize),
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${_start + 1}–${_start + page.length} of ${rows.length}'),
            IconButton(
              tooltip: 'Next rows',
              onPressed: _start + _pageSize >= rows.length
                  ? null
                  : () => setState(() => _start += _pageSize),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      const SectionTitle('Input editions'),
      for (final p in _result!['inputs'] as List<Json>)
        Credit('${p['role']} · ${p['id']} · ${p['title']} · ${p['licence']} · ${p['attribution']}'),
    ];
  }

  Widget _pair(Json row) {
    Widget passage(String role, String label) {
      final id = row['${role}_id'] as String;
      final ref = row['${role}_ref'] as String;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton(
            onPressed: () => unawaited(openReader(context, id, ref: ref)),
            child: Text('$label · $id $ref'),
          ),
          SelectableText(row['${role}_text'] as String),
        ],
      );
    }

    final left = passage('target', 'Target'), right = passage('source', 'Possible source');
    final score = row['tier'] == 'paraphrase' ? 'Cosine' : 'Score';
    final cluster = row['cluster'] == null ? 'Unclustered' : 'Cluster ${row['cluster']}';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$cluster · ${row['tier']} · $score ${_value(row['score'])} · ${row['marking']}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(row['evidence'] as String),
            if (row['common_source'] case final String hint) Text('Check shared source · $hint'),
            LayoutBuilder(
              builder: (_, box) => box.maxWidth < 480
                  ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [left, right])
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: left),
                        const SizedBox(width: 14),
                        Expanded(child: right),
                      ],
                    ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 5,
              children: [
                for (final status in researchStatuses)
                  ChoiceChip(
                    label: Text(status.replaceAll('_', ' ')),
                    selected: row['status'] == status,
                    onSelected: _busy ? null : (_) => _review(row, status, row['note'] as String),
                  ),
                TextButton(
                  onPressed: _busy ? null : () => unawaited(_note(row)),
                  child: const Text('Review note'),
                ),
              ],
            ),
            if (row['note'] != '') Text(row['note'] as String),
          ],
        ),
      ),
    );
  }
}
