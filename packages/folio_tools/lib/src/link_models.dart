import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'library.dart';
import 'models.dart';

/// Models that link words better than what can be learnt from the texts alone,
/// the best for a pair of languages first. Measured with the links that people
/// made for Ugarit: see `tool/word_links.dart`. `tool/convert_links.dart` has made
/// the files.
const linkModels = [
  WordLinkModel(
    id: 'links',
    title: 'PhilBerta-WordAlignment (grc/la ↔ en/la)',
    megabytes: 116,
    from: {'grc', 'la'},
    to: {'en', 'la', 'grc'},
    licence: 'Apache-2.0',
    credit:
        'PhilBerta-WordAlignment by GLAUx, Apache 2.0, based on PhilBerta by Heidelberg-NLP, '
        'converted by cstr',
    address:
        'https://huggingface.co/cstr/philberta-word-alignment-GGUF/resolve/main/'
        'philberta-word-alignment-q8_0.gguf',
    sha256: '504102a8bfc141aea1e94ae36892defa809b2e13a34db38ad368856d98de471c',
  ),
  WordLinkModel(
    id: 'links-ugarit',
    title: 'UGARIT grc-alignment (XLM-R multilingual)',
    megabytes: 272,
    from: {'grc', 'la'},
    // What XLM-RoBERTa learnt with much text.
    to: {
      'de', 'en', 'nl', 'fr', 'es', 'it', 'pt', 'ro', 'ca', 'pl', 'cs', 'ru', 'uk', 'hu', //
      'sv', 'da', 'no', 'nb', 'fi', 'tr', 'el', 'la', 'grc', 'hr', 'sr', 'bg',
    },
    licence: 'CC-BY-4.0',
    credit:
        'Ancient Greek alignment model by Ugarit (Tariq Yousef et al.), CC BY 4.0, '
        'converted by cstr',
    address:
        'https://huggingface.co/cstr/ugarit-grc-alignment-GGUF/resolve/main/'
        'ugarit-grc-alignment-q8_0.gguf',
    sha256: '021729056d2364a2ec7fd714e4323db8faf8abaf262d82d5d311009eb9019e2d',
  ),
  WordLinkModel(
    id: 'links-awesome',
    title: 'awesome-align-co (mBERT)',
    from: {'de', 'fr', 'ro', 'zh'},
    to: {'en'},
    megabytes: 161,
    licence: 'BSD-3-Clause',
    credit: 'awesome-align with CO by aneuraz, multilingual BERT, converted by cstr',
    address:
        'https://huggingface.co/cstr/awesome-align-co-GGUF/resolve/6cba192511c60c3299235ea8767c23cc87efeb61/awesome-align-co-q8_0.gguf',
    sha256: '865bdbfb569d5514fffe3c99fa9ea6b62d9707239431faa65f1938a346192109',
  ),
];

/// The models that can link the words of [translation] to [text], the best
/// first. None if people have numbered the words of both.
Iterable<WordLinkModel> linkModelsFor(Pack text, Pack translation) =>
    [text, translation].every((p) => p.layerNames.contains('strong'))
    ? const []
    : linkModels.where((m) => m.supportsPair(text.info, translation.info));

/// How many minutes a model takes for the words of both, more or less. The
/// native library is about [_faster] times as [fast] as the engine in Dart.
int minutesToLink(Pack text, Pack translation, {bool fast = false}) =>
    ((text.tokenCount + translation.tokenCount) / (fast ? 10000 * _faster : 10000)).ceil();

const _faster = 4;

/// Whether the words of both are linked soon enough to do it without asking, by
/// a model if [judged]: in a few minutes at most, and mostly in seconds.
bool isSoonLinked(Pack text, Pack translation, {bool judged = false, bool fast = false}) =>
    text.tokenCount + translation.tokenCount <= (!judged || fast ? 50000 * _faster : 50000);

/// Whether [model] helped to link the words of [translation] to [text].
bool isLinkedBy(WordLinkModel model, PackInfo text, PackInfo translation) => translation.notes.any(
  (n) => n.startsWith('${linkNote(text.id)}${model.credit.split(',').first},'),
);

/// The beginning of the note in a translation about the model that helped to
/// link its words to the text [id].
String linkNote(String id) => 'A program linked the words to $id: ';

/// A library that can ask a [WordLinkModel].
abstract interface class LinkingLibrary implements Library {
  Set<String> get installedModels;

  /// Whether [judge] has the native library, and not only the engine in Dart.
  bool get judgesFast;

  /// How surely the words of each of the [pairs] belong together.
  Stream<Float32List> judge(WordLinkModel model, List<SentencePair> pairs);
}
