import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:folio_core/folio_core.dart';
import 'package:folio_tools/folio_tools.dart';
import 'package:material_ui/material_ui.dart';

import '../data/build.dart' show VerseScanner;
import '../data/shelf.dart';
import '../theme.dart';
import '../words/words.dart';
import 'common.dart';
import 'latin_bert.dart';
import 'latin_dictionary.dart';
import 'model_offer.dart' show showModelAbout;
import 'reading_grammar.dart';

part 'arabic_sentence.dart';
part 'latin_sentence.dart';

/// Keep method details selectable and available to assistive technology.
Widget analysisInfo(BuildContext context, String message, {String? title, Json? raw}) => IconButton(
  tooltip: title ?? message,
  visualDensity: VisualDensity.compact,
  icon: const Icon(Icons.info_outline, size: 18),
  onPressed: () => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: title == null ? null : Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(message, semanticsLabel: message),
            if (raw != null) _AnalysisJson(raw),
          ],
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
    ),
  ),
);

/// A temporary reading aid. Native offsets refer to the displayed passage,
/// while the edition's checked word layers keep their own tokenization.
class PassageNlp extends StatelessWidget {
  PassageNlp(Pack book, int at, {super.key, this.selectedToken, this.onWord})
    : pack = book,
      passage = at,
      language = book.info.language,
      read = (() => book.passageText(at));

  const PassageNlp.text(this.language, this.read, {super.key})
    : pack = null,
      passage = null,
      onWord = null,
      selectedToken = null;

  final String language;
  final String Function() read;
  final Pack? pack;
  final int? passage;
  final int? selectedToken;
  final ValueChanged<int>? onWord;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final model = shelf.passageModel(language);
    final latin =
        pack != null &&
        familyOf(language) == 'latin' &&
        pack!.start(passage!) < pack!.end(passage!);
    if (model == null && !latin && (pack == null || familyOf(language) != 'arabic')) {
      return const SizedBox.shrink();
    }
    if (model == null || !shelf.canHold(model)) {
      // A preference saved on desktop may need a helper on this device.
      // Keep the offline readings and offer a deliberate switch, never an
      // automatic substitution or a download.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (latin) _LatinSentence(this, null, key: ValueKey((pack, passage))),
          if (pack != null && familyOf(language) == 'arabic') _ArabicSentence(this, null),
          if (model != null) _ModelPicker(model),
        ],
      );
    }
    if (latin) return _LatinSentence(this, model, key: ValueKey((pack, passage)));
    return _Prediction(this, model, key: ValueKey((pack, passage, model.id)));
  }
}

class _ModelPicker extends StatelessWidget {
  const _ModelPicker(this.model, {this.onRemove, this.compact = false});
  final bool compact;
  final CrispNlpModel model;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final options = crispNlpOptions(model.language);
    final available = <CrispNlpModel>[], unavailable = <CrispNlpModel>[];
    for (final option in options) {
      (shelf.canHold(option) ? available : unavailable).add(option);
    }
    final installed = shelf.installedModels;
    final helper = kIsWeb
        ? tr('Requires the CrispNLP helper in the desktop app')
        : tr('Requires the CrispNLP helper (CRISPNLP_EXECUTABLE)');
    // The base and expanded Greek models share a title, as do the base
    // and components Hebrew models. Keep them distinct after selection.
    final title = trMessage(model.title);
    final label = model.variant != null && model.title == options.first.title
        ? '$title · ${model.variant}'
        : title;
    final theme = Theme.of(context);
    final menu = PopupMenuButton<CrispNlpModel>(
      tooltip: tr('Choose analysis model'),
      initialValue: model,
      onSelected: shelf.selectPassageModel,
      itemBuilder: (_) => [
        for (final option in [
          ...available.where((m) => installed.contains(m.id)),
          ...available.where((m) => !installed.contains(m.id)),
          ...unavailable,
        ]) ...[
          if (option == unavailable.firstOrNull) ...[
            if (available.isNotEmpty) const PopupMenuDivider(),
            PopupMenuItem(enabled: false, child: Text(helper)),
          ],
          CheckedPopupMenuItem<CrispNlpModel>(
            value: option,
            enabled: available.contains(option),
            checked: option == model,
            child: Text(
              [
                trMessage(option.title),
                '${option.id} · ${option.megabytes} MB',
                if (installed.contains(option.id)) tr('Downloaded'),
              ].join('\n'),
            ),
          ),
        ],
      ],
      child: compact
          ? const Padding(padding: EdgeInsets.all(10), child: Icon(Icons.tune, size: 19))
          : Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                border: Border.all(color: theme.colorScheme.outline),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  if (unavailable.contains(model) || installed.contains(model.id))
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: unavailable.contains(model)
                          ? Icon(Icons.desktop_windows_outlined, size: 18, semanticLabel: helper)
                          : Icon(Icons.download_done, size: 18, semanticLabel: tr('Downloaded')),
                    ),
                  Expanded(child: Text(label, style: theme.textTheme.labelLarge)),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
    );
    return Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: [
        if (compact) menu else Expanded(child: menu),
        IconButton(
          tooltip: tr('Technical metadata'),
          icon: const Icon(Icons.info_outline, size: 18),
          onPressed: () =>
              showModelAbout(context, model, details: unavailable.contains(model) ? helper : null),
        ),
        if (onRemove != null)
          IconButton(
            tooltip: tr('Remove {0}', [title]),
            icon: const Icon(Icons.delete_outline, size: 18),
            onPressed: onRemove,
          ),
      ],
    );
  }
}

class _Prediction extends StatefulWidget {
  const _Prediction(this.source, this.model, {super.key, this.sentenceWords});
  final List<Widget> Function(List<Json>? tokens)? sentenceWords;
  bool get sentence => sentenceWords != null || model.language == 'ar';
  final PassageNlp source;
  final CrispNlpModel model;

  @override
  State<_Prediction> createState() => _PredictionState();
}

// Restrict the alternative to the short, uncoordinated genealogy formula.
// Do not change the model result or use a word's position as a general case rule.
bool _genealogyObject(List<Json> tokens, int i) {
  if (i != 2 && i != 3) return false;
  final verb = i - 1;
  bool name(int n) =>
      const {'PROPN', 'NOUN'}.contains(tokens[n]['pos']) &&
      tokens[n]['dep'] == 'nsubj' &&
      tokens[n]['head'] == verb &&
      RegExp(r'^\p{Lu}', unicode: true).hasMatch(tokens[n]['text'] as String);
  return tokens[verb]['text'] == 'genuit' &&
      tokens[verb]['pos'] == 'VERB' &&
      tokens[verb]['dep'] == 'root' &&
      (i == 2 || tokens[1]['text'] == 'autem') &&
      name(0) &&
      name(i) &&
      tokens.skip(i + 1).every((t) => t['pos'] == 'PUNCT');
}

class _PredictionState extends State<_Prediction> {
  bool _withoutVowels = false;
  Map<int, List<String>> _tags = const {};
  CancellationToken? _active;
  Object? _error;
  Json? _document;
  Json? _edition;
  ArabicNlpSentence? _sentence;

  String get _text => _sentence?.text ?? widget.source.read();

  void _restoreSelection() {
    final source = widget.source;
    final book = source.pack;
    if (widget.model.language != 'ar' || book == null) return;
    final selected = source.selectedToken;
    final passage = source.passage!;
    final sentence = selected == null ? null : ArabicNlpSentence.at(book, passage, selected);
    if (_sentence?.byteStart != sentence?.byteStart) {
      _active?.cancel();
      _active = null;
      _error = null;
      _document = null;
      _edition = null;
      _tags = const {};
    }
    _sentence = sentence;
    final result = ShelfScope.read(context).arabicPrediction(book, passage, widget.model.id);
    if (result != null &&
        result['sentenceByteStart'] == sentence?.byteStart &&
        result['text'] == _text) {
      _withoutVowels = result['inputMode'] == 'arabic-without-vowel-marks';
      _document = result;
      _edition = sentence?.forEdition(book, passage, result) ?? result;
      _tags = matchingEditionTags(book, passage, _edition!);
    }
  }

  @override
  void didUpdateWidget(_Prediction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.source.selectedToken != oldWidget.source.selectedToken) _restoreSelection();
  }

  @override
  void initState() {
    super.initState();
    _restoreSelection();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ShelfScope.read(context).ensureModelsLoaded().ignore();
    });
  }

  @override
  void dispose() {
    _active?.cancel();
    super.dispose();
  }

  void _clearPrediction(Shelf shelf) {
    _document = null;
    _edition = null;
    _tags = const {};
    final source = widget.source;
    if (widget.model.language == 'ar' && source.pack != null) {
      shelf.rememberArabicPrediction(source.pack!, source.passage!, null);
    }
  }

  Future<void> _run(Shelf shelf, CrispNlpModel model, {bool remove = false}) async {
    final cancel = CancellationToken();
    setState(() {
      _error = null;
      _document = null;
      _edition = null;
      _tags = const {};
      _active = cancel;
    });
    try {
      if (remove) {
        await shelf.removeModel(model.id);
        return;
      }
      final text = _text;
      final input = _withoutVowels ? ArabicNlpInput(text) : null;
      await shelf.ensureModelsLoaded();
      cancel.throwIfCancelled();
      if (!shelf.installedModels.contains(model.id)) {
        await shelf.getModel(model, cancel: cancel);
      }
      cancel.throwIfCancelled();
      final result = await shelf.predictPassage(
        model,
        input?.input ?? text,
        cancel,
        book: widget.source.pack,
        passage: widget.source.passage,
        input: input,
        sentence: _sentence,
      );
      cancel.throwIfCancelled();
      final document = {
        ...(input?.restore(result) ?? result),
        'model': model.id,
        if (_sentence != null) 'sentenceByteStart': _sentence!.byteStart,
        if (_withoutVowels) 'inputMode': 'arabic-without-vowel-marks',
      };
      if (widget.source.pack case final book?) {
        final passage = widget.source.passage!;
        _edition = _sentence?.forEdition(book, passage, document) ?? document;
        _tags = matchingEditionTags(book, passage, _edition!);
        if (model.language == 'ar') {
          shelf.rememberArabicPrediction(book, passage, document, sentence: _sentence);
        }
      }
      _document = document;
    } on CancelledException {
      // The reader moved to a different passage or cancelled the action.
    } on Object catch (error) {
      if (_active == cancel) _error = error;
    } finally {
      if (mounted && _active == cancel) setState(() => _active = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = ShelfScope.of(context);
    final model = widget.model;
    final ready = shelf.installedModels.contains(model.id);
    final tokens = !ready
        ? null
        : shelf.arabicDisplayTokens(_document) ??
              (_document?['tokens'] as List<Object?>?)?.cast<Json>();
    final aligned = tokens == null ? null : (_edition?['tokens'] as List?)?.cast<Json>();
    final selected = aligned == null ? null : _selected(aligned);
    final compact =
        widget.sentenceWords != null ||
        (model.language == 'la' && widget.source.selectedToken != null);
    final picker = _ModelPicker(
      model,
      compact: compact,
      onRemove: ready ? () => _run(shelf, model, remove: true) : null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_active == null && !compact) picker,
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (_active case final task?) ...[
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              TextButton(onPressed: task.cancel, child: Text(tr('Cancel'))),
            ] else ...[
              if (model.language == 'ar')
                IconButton(
                  tooltip: _withoutVowels
                      ? tr('Input with vowel marks')
                      : tr('Input without vowel marks'),
                  isSelected: _withoutVowels,
                  icon: const Icon(Icons.format_clear, size: 20),
                  selectedIcon: const Icon(Icons.text_fields, size: 20),
                  onPressed: () => setState(() {
                    _withoutVowels = !_withoutVowels;
                    _clearPrediction(shelf);
                    _error = null;
                  }),
                ),
              if (model.language == 'ar' && ready)
                IconButton(
                  tooltip: tokens == null ? tr('Show syntax') : tr('Hide syntax'),
                  isSelected: tokens != null,
                  icon: const Icon(Icons.account_tree_outlined, size: 20),
                  selectedIcon: const Icon(Icons.account_tree, size: 20),
                  onPressed: tokens == null
                      ? () => _run(shelf, model)
                      : () => setState(() => _clearPrediction(shelf)),
                )
              else
                TextButton.icon(
                  icon: Icon(ready ? Icons.account_tree_outlined : Icons.download, size: 18),
                  label: Text(
                    tokens != null
                        ? tr(widget.sentence ? 'Hide syntax' : 'Hide word classes')
                        : ready
                        ? tr(widget.sentence ? 'Show syntax' : 'Show word classes')
                        : tr(
                            widget.sentence
                                ? 'Download {0} ({1} MB) · Syntax'
                                : 'Download {0} ({1} MB) · Word classes',
                            ['CrispNLP v3', model.megabytes],
                          ),
                  ),
                  onPressed: tokens == null
                      ? () => _run(shelf, model)
                      : () => setState(() => _clearPrediction(shelf)),
                ),
              if (tokens != null)
                analysisInfo(
                  context,
                  [
                    model.id,
                    _text,
                    if (_sentence != null)
                      tr(
                        'The model analyses the selected sentence. Offsets count UTF-8 bytes from the start of the sentence.',
                      ),
                    if (model.language == 'ar')
                      _withoutVowels
                          ? tr('Input without vowel marks')
                          : tr('Input with vowel marks'),
                    '',
                    tr(
                      'CrispNLP returns a word class (UPOS), dependency label and head index per token. Arrows point to the head. Token numbers start at 1 here and 0 in JSON. Offsets count UTF-8 bytes.',
                    ),
                    if (model.language == 'la')
                      tr(
                        'An asterisk marks a Latin rule. The original model labels and zero-based head indices appear below.',
                      ),
                    if (model.language == 'la' &&
                        tokens.asMap().keys.any((i) => _genealogyObject(tokens, i)))
                      tr(
                        'In the pattern Name + optional autem + genuit + Name, both names received nsubj. The reader marks the second as object (obj) of the active transitive verb.',
                      ),
                    if (tokens.any((word) => word['pos'] == 'X'))
                      tr('X marks a word without a specific predicted class.'),
                    '',
                    for (final (i, t) in tokens.indexed)
                      "$i  ${t['text']}  [${t['start']}, ${t['end']})  ${t['pos']}  ${t['dep']} → ${t['head']}",
                  ].join('\n'),
                  title: tr('Syntax'),
                  raw: _document,
                ),
              if (compact) picker,
            ],
          ],
        ),
        if (model.language == 'ar' && widget.source.pack != null)
          _ArabicSentence(widget.source, aligned),
        if (_error case final problem?) Message(explain(problem), icon: Icons.error_outline),
        if (tokens != null) ...[
          if (selected != null) ...[
            _resultText(_describe(selected, tokens[selected], tokens)),
            if (model.language == 'ar' && tokens.length > 1)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(tr('Syntax')),
                expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                children: [_allTokens(tokens)],
              ),
          ] else
            _allTokens(tokens),
          if (_tags.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Row(
                children: [
                  Expanded(child: Text(tr('Compare with edition tags'))),
                  if (isGuessed(widget.source.pack!.info))
                    analysisInfo(context, tr('Found by a program, not checked')),
                ],
              ),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _resultText(
                  [
                    for (final MapEntry(key: i, value: labels) in _tags.entries)
                      [
                        '${i + 1}. ${tokens[i]['text']}',
                        "${tr('Edition')} · ${labels.join(' + ')}",
                        "CrispNLP · ${tokens[i]['pos']}",
                      ].join('   '),
                  ].join('\n'),
                ),
              ],
            ),
        ],
        ...?widget.sentenceWords?.call(_document?['text'] == widget.source.read() ? tokens : null),
      ],
    );
  }

  Widget _allTokens(List<Json> tokens) => _resultText(
    [
      for (final (i, token) in tokens.indexed)
        if (token['pos'] != 'PUNCT' || tokens.length == 1) _describe(i, token, tokens),
    ].join('\n'),
  );

  // Flutter web otherwise exposes a disabled, empty textarea to assistive
  // technology. Keep the text selectable and expose the actual reading.
  Widget _resultText(String value) => SelectableText(value, semanticsLabel: value);

  // Match by source byte range, even if a spelling occurs twice. Keep
  // the full passage prediction when the two tokenizations disagree.
  int? _selected(List<Json> tokens) {
    final source = widget.source;
    final token = source.selectedToken;
    if (token == null || _edition?['text'] != source.read()) return null;
    for (final span in editionWordSpans(source.pack!, source.passage!)) {
      if (span.from <= token && token < span.to) {
        final index = tokens.indexWhere((t) => t['start'] == span.start && t['end'] == span.end);
        return index < 0 ? null : index;
      }
    }
    return null;
  }

  // The neural tag describes the written token. CAMeL can select a
  // different class for its stem, especially when clitics are attached.
  ({String text, String? stem})? _arabicMorphology(Json token) {
    if (widget.model.language != 'ar') return null;
    final reading = arabicNlpMorphology(token);
    if (reading == null) return null;
    final title = reading.lemmas.length == 1
        ? tr('Possible lemma (CAMeL Morph)')
        : tr('Possible lemmas (CAMeL Morph, selected first)');
    final alternative = reading.alternatePos;
    if (alternative == null) {
      return (
        stem: reading.stemHint,
        text: "$title · ${reading.lemmas.join('، ')} · ${reading.pos} · ${reading.form}",
      );
    }
    String label(String tag) => trGrammar(explainWordClass(tag.toUpperCase()));
    return (
      stem: reading.stemHint,
      text: [
        "$title · ${reading.lemmas.join('، ')} · ${label(reading.pos)} · ${reading.form}",
        "${tr('Also possible')} · ${reading.lemmas.first} · ${label(alternative)}",
      ].join('\n'),
    );
  }

  String _describe(int index, Json token, List<Json> tokens) {
    final morphology = _arabicMorphology(token);
    final parts = (token['segments']! as List<Object?>).cast<String>();
    final tags = (token['segment_pos'] as List<Object?>?)?.cast<String>();
    final head = token['head']! as int;
    final unknown = token['dep'] == 'other';
    final pos = morphology?.stem ?? token['pos'] as String;
    final label = wordClassOf(pos).isEmpty ? '' : trGrammar(explainWordClass(pos));
    final hint = widget.model.language != 'la'
        ? null
        : _genealogyObject(tokens, index)
        ? 'obj'
        : latinRelationHint(tokens, index);
    final relation = hint ?? (unknown ? null : token['dep'] as String?);
    final role = relation == null || relation == 'root'
        ? null
        : trGrammar(explainRelation(relation));
    return [
      '${index + 1}. ${token['text']}',
      if (parts.length > 1)
        [for (final (i, part) in parts.indexed) tags == null ? part : '$part (${tags[i]})']
            .join(' + '),
      if (morphology?.stem != null)
        "${tr('Possible stem class')} · $label"
      else if (label.isNotEmpty)
        label,
      if (morphology == null)
        if (token['lemma'] case final String lemma when lemma.isNotEmpty && lemma != '_') lemma,
      if (token['feats'] case final String feats when feats.contains('='))
        trGrammar(explainFeatures(feats)),
      if (role != null && role.toLowerCase() != label.toLowerCase()) hint == null ? role : '$role*',
      if (head != index) '→ ${head + 1}. ${tokens[head]['text']}',
      ?morphology?.text,
    ].join('   ');
  }
}

class _AnalysisJson extends StatelessWidget {
  const _AnalysisJson(this.result);
  final Json result;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text(tr('Analysis as JSON')),
    children: [
      SelectableText(
        const JsonEncoder.withIndent('  ').convert(result),
        textDirection: TextDirection.ltr,
      ),
    ],
  );
}

/// Inspect a pasted passage locally, independently of dictionary installation.
class InspectText extends StatefulWidget {
  const InspectText({this.arud, super.key});

  final VerseScanner? arud;

  @override
  State<InspectText> createState() => _InspectTextState();
}

class _InspectTextState extends State<InspectText> {
  final _field = TextEditingController();
  String _language = 'ar';
  bool _mixed = false;
  Json? _result;
  bool _empty = false;
  CancellationToken? _scanning;
  List<Json>? _verses;
  Object? _scanError;

  Future<void> _scan() async {
    final task = CancellationToken();
    setState(() {
      _clear();
      _scanning = task;
    });
    try {
      final rows = await widget.arud!(_field.text, task);
      if (mounted && !task.isCancelled) setState(() => _verses = rows);
    } on Object catch (error) {
      if (mounted && !task.isCancelled) setState(() => _scanError = error);
    } finally {
      if (mounted && _scanning == task) setState(() => _scanning = null);
    }
  }

  @override
  void dispose() {
    _scanning?.cancel();
    _field.dispose();
    super.dispose();
  }

  void _clear() {
    _scanning?.cancel();
    _scanning = null;
    _verses = null;
    _scanError = null;
    _result = null;
    _empty = false;
  }

  void _inspect() {
    setState(() {
      _clear();
      try {
        _result = inspectWords(_language, _field.text, mixedText: _mixed);
      } on UserError {
        _empty = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    return ExpansionTile(
      title: Text(tr('Analyse text without a book')),
      tilePadding: EdgeInsets.zero,
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _language,
          decoration: InputDecoration(labelText: tr('Language')),
          items: [
            for (final m in crispNlpModels)
              DropdownMenuItem(value: m.language, child: Text(trLanguage(m.language))),
          ],
          onChanged: (value) => setState(() {
            _language = value!;
            _clear();
          }),
        ),
        TextField(
          controller: _field,
          textDirection: const {'ar', 'fa', 'he'}.contains(_language)
              ? TextDirection.rtl
              : TextDirection.ltr,
          minLines: 2,
          maxLines: 5,
          maxLength: 4096,
          decoration: InputDecoration(
            labelText: tr('Text'),
            helperText: _language == 'ar' && widget.arud != null
                ? tr(
                    'For metre, enter one vowelled verse per line. Separate the halves with # or three spaces.',
                  )
                : null,
            helperMaxLines: 3,
            errorText: _empty ? tr('Enter one or more words.') : null,
          ),
          onChanged: (_) {
            if (_result != null ||
                _empty ||
                _verses != null ||
                _scanning != null ||
                _scanError != null) {
              setState(_clear);
            }
          },
        ),
        Wrap(
          spacing: 10,
          children: [
            FilledButton(onPressed: _inspect, child: Text(tr('Analyse'))),
            if (_language == 'ar' && widget.arud != null)
              if (_scanning == null)
                OutlinedButton(onPressed: _scan, child: Text(tr('Scan Arabic metre')))
              else
                TextButton(onPressed: () => setState(_clear), child: Text(tr('Cancel'))),
            if (_language == 'grc' || _language == 'la')
              FilterChip(
                label: Text(tr('Stricter prose filter')),
                selected: _mixed,
                onSelected: (value) => setState(() {
                  _mixed = value;
                  _clear();
                }),
              ),
          ],
        ),
        if (_scanError case final error?) Message(explain(error), icon: Icons.error_outline),
        if (_verses case final rows?) ...[
          for (final (index, row) in rows.indexed)
            SelectableText('${index + 1}. ${_describeVerse(row)}'),
          _AnalysisJson({'verses': rows}),
        ],
        if (_result case final data?) ...[
          if (data['transliteration'] case final String latin)
            SelectableText("${tr('Transliteration')} · $latin", textDirection: TextDirection.ltr),
          Text(tr('Word and search form'), style: Theme.of(context).textTheme.labelLarge),
          SelectableText(
            [
              for (final row in (data['words']! as List<Object?>).cast<Json>())
                [
                  row['text'],
                  row['folded'],
                  if (row['suggestion'] case final Json m) ...[
                    m['segmentation'],
                    ?m['pos'],
                    ...(m['features']! as List<String>),
                    if (m['root'] != null) "${tr('Possible root')} · ${m['root']}",
                  ],
                ].join('   '),
            ].join('\n'),
          ),
          if (data['metre'] case final Json metre)
            if (metre['patternWithCaesura'] case final String pattern) ...[
              Text(tr('Suggested scansion')),
              SelectableText(pattern, textDirection: TextDirection.ltr),
            ] else
              Text(tr('No reliable scansion for this line')),
          _AnalysisJson(data),
          PassageNlp.text(_language, () => data['text']! as String, key: ObjectKey(data)),
        ],
      ],
    );
  }
}

String _describeVerse(Json row) {
  final status = switch (row['status']) {
    'exact' => tr('Exact metre match'),
    'first' => tr('Check the first half'),
    'second' => tr('Check the second half'),
    'both' => tr('Check both halves'),
    'incompatible' => tr('The halves fit different metres'),
    'separator' => tr('Separate the halves with # or three spaces'),
    'needs_vowels' => tr('Add vowels to both halves'),
    _ => tr('Invalid UTF-8'),
  };
  return [
    status,
    for (final match in (row['matches'] as List<Object?>? ?? const <Object?>[]).cast<Json>())
      "${match['name']} · ${match['form']}\n${match['first']}  #  ${match['second']}",
    for (final edit in (row['review'] as List<Object?>? ?? const <Object?>[]).cast<Json>())
      tr('Review {0}, half {1}, position {2} · {3}', [
        edit['name']!,
        edit['half']!,
        edit['position']!,
        edit['pattern']!,
      ]),
  ].join('\n');
}
