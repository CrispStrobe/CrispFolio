/// Makes the finished files of `linkModels` from what their authors have
/// published, eight bits each. They are at huggingface.co/cstr.
///
///     dart run packages/folio_tools/tool/convert_links.dart <links|links-ugarit> <folder> <new file>
///
/// The folder has the files of the model as they were downloaded, of the
/// version named here. The same files always give the same result, so anyone
/// can check it. Nothing in the files is run.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:folio_translate/folio_translate.dart';

/// These models tell most in the middle, as awesome-align found for BERT. The
/// layers above are left out.
const _layers = 8;

/// Where each comes from.
const _sources = {
  'links': (
    name: 'PhilBerta-WordAlignment',
    author: 'Alek Keersmaekers (GLAUx); PhilBerta by Frederick Riemenschneider and Anette Frank',
    licence: 'apache-2.0',
    address: 'https://huggingface.co/glaux-nlp/PhilBerta-WordAlignment',
    version: '30af7f134b2943b4ca2fa3f120eb5e24a4e4be99',
    weights: 'pytorch_model.bin',
    pieces: null,
  ),
  'links-ugarit': (
    name: 'UGARIT grc-alignment',
    author: 'Tariq Yousef, Chiara Palladino, Farnoosh Shamsian et al. (Ugarit)',
    licence: 'cc-by-4.0',
    address: 'https://huggingface.co/UGARIT/grc-alignment',
    version: 'd1a6280cd4bd1911fee8751cd4fa64f4f5a16abf',
    weights: 'model.safetensors',
    pieces: 'sentencepiece.bpe.model',
  ),
};

Future<void> main(List<String> arguments) async {
  final [id, folder, path] = arguments;
  final source = _sources[id]!, pieces = source.pieces;
  File file(String name) => File('$folder/$name');
  final out = File(path).openSync(mode: FileMode.writeOnly);
  await convertBert(
    name: source.name,
    config: file('config.json').readAsStringSync(),
    tokenizer: pieces == null ? file('tokenizer.json').readAsStringSync() : null,
    pieces: pieces == null ? null : Uint8List.fromList(file(pieces).readAsBytesSync()),
    weights: file(source.weights).openRead(),
    layers: _layers,
    notes: {
      'general.author': source.author,
      'general.license': source.licence,
      'general.source.url': source.address,
      'general.source.version': source.version,
      // What CrispEmbed does with it unless told otherwise.
      'crispembed.word_align.method': 'awesome',
      'crispembed.word_align.layer': _layers,
    },
    write: (part) async => out.writeFromSync(part),
  );
  out.closeSync();
}
