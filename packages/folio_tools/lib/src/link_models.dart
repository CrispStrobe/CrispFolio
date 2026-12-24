import 'dart:typed_data';

import 'package:folio_core/folio_core.dart';

import 'library.dart';
import 'models.dart';

/// Models that link words better than what can be learnt from the texts alone,
/// the best for a pair of languages first. Measured with the links that people
/// made for Ugarit: see `tool/word_links.dart`.
const linkModels = [
  WordLinkModel(
    id: 'links',
    title: 'Better links between Greek or Latin words and an English or Latin translation',
    megabytes: 543,
    from: {'grc', 'la'},
    to: {'en', 'la', 'grc'},
    licence: 'Apache-2.0',
    credit: 'PhilBerta-WordAlignment by GLAUx, Apache 2.0, based on PhilBerta by Heidelberg-NLP',
    address:
        'https://huggingface.co/glaux-nlp/PhilBerta-WordAlignment/resolve/'
        '30af7f134b2943b4ca2fa3f120eb5e24a4e4be99',
    weights: 'pytorch_model.bin',
  ),
  WordLinkModel(
    id: 'links-ugarit',
    title: 'Better links between Greek or Latin words and translations in many languages',
    megabytes: 1116,
    from: {'grc', 'la'},
    // What XLM-RoBERTa learnt with much text.
    to: {
      'de', 'en', 'nl', 'fr', 'es', 'it', 'pt', 'ro', 'ca', 'pl', 'cs', 'ru', 'uk', 'hu', //
      'sv', 'da', 'no', 'nb', 'fi', 'tr', 'el', 'la', 'grc', 'hr', 'sr', 'bg',
    },
    licence: 'CC-BY-4.0',
    credit: 'Ancient Greek alignment model by Ugarit (Tariq Yousef et al.), CC BY 4.0',
    address:
        'https://huggingface.co/UGARIT/grc-alignment/resolve/'
        'd1a6280cd4bd1911fee8751cd4fa64f4f5a16abf',
    pieces: 'sentencepiece.bpe.model',
  ),
];

/// The models that can link the words of [translation] to [text], the best
/// first. None if people have numbered the words of both.
Iterable<WordLinkModel> linkModelsFor(Pack text, Pack translation) =>
    [text, translation].every((p) => p.layerNames.contains('strong'))
    ? const []
    : linkModels.where((m) => m.fits(text.info, translation.info));

/// How many minutes a model takes for the words of both, more or less.
int minutesToLink(Pack text, Pack translation) =>
    ((text.tokenCount + translation.tokenCount) / 10000).ceil();

/// Whether [model] helped to link the words of [translation] to [text].
bool isLinkedBy(WordLinkModel model, PackInfo text, PackInfo translation) =>
    translation.notes.contains('${linkNote(text)}${model.credit}');

/// The beginning of the note in a translation about the model that helped to
/// link its words to [text].
String linkNote(PackInfo text) => 'A program linked the words to ${text.id}: ';

/// A library that can ask a [WordLinkModel].
abstract interface class LinkingLibrary implements Library {
  Set<String> get installedModels;

  /// How surely the words of each of the [pairs] belong together.
  Stream<Float32List> judge(WordLinkModel model, List<SentencePair> pairs);
}
