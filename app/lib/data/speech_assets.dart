import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:folio_tools/folio_tools.dart' show languageNames;

import '../words/words.dart';
import 'asset_store.dart';

String assetLanguage(String tag) => tag.toLowerCase().split(RegExp('[-_]')).first;

String assetSize(int bytes) {
  if (bytes >= 1000000000) return '${(bytes / 1000000000).toStringAsFixed(2)} GB';
  if (bytes >= 1000000) return '${(bytes / 1000000).toStringAsFixed(1)} MB';
  if (bytes >= 1000) return '${(bytes / 1000).ceil()} kB';
  return '$bytes B';
}

class SpeechAsset {
  SpeechAsset(Map<String, dynamic> data)
    : url = validAssetUrl(data['url'] as String)
          ? assetUrlKey(data['url'] as String)
          : data['url'] as String,
      title = data['title'] as String,
      backend = data['backend'] as String,
      kind = data['kind'] as String,
      bytes = data['bytes'] as int,
      digest = data['sha256'] as String,
      licence = data['license'] as String,
      languages = {
        for (final code in (data['languages'] as List<dynamic>).cast<String>()) assetLanguage(code),
      },
      aliases = (data['aliases'] as List<dynamic>? ?? const []).join(' ');

  final String url, title, backend, kind, digest, licence, aliases;
  final int bytes;
  final Set<String> languages;
  late final file = Uri.parse(url).pathSegments.last;
  late final gguf = file.toLowerCase().endsWith('.gguf');
  late final verified =
      bytes > 0 && RegExp(r'^[a-f0-9]{64}$').hasMatch(digest) && validAssetUrl(url);
  String? _locale;
  late String _text;
  bool matches(Iterable<String> terms) {
    if (_locale != appLanguage) {
      _text = [
        title,
        backend,
        kind,
        file,
        aliases,
        licence,
        for (final code in languages) ...[trLanguage(code), languageNames[code] ?? code],
      ].join(' ').toLowerCase();
      _locale = appLanguage;
    }
    return terms.every((term) => languages.contains(term) || _text.contains(term));
  }
}

class ReaderVoice {
  ReaderVoice(this.languages, this.name, this.voice, this.files);
  final Set<String> languages;
  final String name;
  bool supports(String tag) => languages.contains(assetLanguage(tag));
  String get title => voice.backend == 'kokoro' ? 'Kokoro · $name' : name;
  final SpeechAsset voice;
  final List<SpeechAsset> files;
  int missing(Set<String> installed) =>
      files.where((f) => !installed.contains(f.url)).fold<int>(0, (n, f) => n + f.bytes);
  String get key => 'folio:${voice.backend}:${voice.file}';
  // The key suffix is the exact CrispASR --voice value.
  Map<String, String> get speakers => switch (voice.backend) {
    'tiny-voca' => {'arcs_male': tr('Male voice'), 'arcs_female': tr('Female voice')},
    'qwen3-tts' => const {
      'aiden': 'Aiden',
      'dylan': 'Dylan',
      'eric': 'Eric',
      'ono_anna': 'Ono Anna',
      'ryan': 'Ryan',
      'serena': 'Serena',
      'sohee': 'Sohee',
      'uncle_fu': 'Uncle Fu',
      'vivian': 'Vivian',
    },
    _ => const {},
  };

  Iterable<(String, String)> options(Set<String> installed) sync* {
    final choices = speakers;
    if (choices.isEmpty) yield (key, label(installed));
    for (final speaker in choices.entries) {
      yield ('$key:${speaker.key}', label(installed, speaker: speaker.value));
    }
  }

  String label(Set<String> installed, {String? speaker}) {
    final remaining = missing(installed);
    final size = remaining == 0 ? tr('Installed') : assetSize(remaining);
    if (speaker != null) return '$title · $speaker · $size';
    return 'CrispASR · $title · $size';
  }
}

/// Check cached files too. A receipt alone cannot establish that the model
/// and its codec still match the catalog digests.
Future<bool> prepareVoice(ReaderVoice voice, bool Function(double) progress) async {
  if (voice.files.isEmpty || voice.files.any((file) => !file.verified)) return false;
  final total = voice.files.fold<int>(0, (sum, file) => sum + file.bytes);
  var done = 0;
  try {
    for (final file in voice.files) {
      await installAsset(
        file.url,
        file.bytes,
        file.digest,
        (fraction) => progress((done + fraction * file.bytes) / total),
      );
      done += file.bytes;
    }
    return true;
  } on Exception {
    // Includes cancellation during verification, transfer or commit.
    return false;
  }
}

class SpeechAssets {
  SpeechAssets(this.all);
  factory SpeechAssets.decode(String data) => SpeechAssets([
    for (final item in (jsonDecode(data) as List).cast<Map<String, dynamic>>()) SpeechAsset(item),
  ]);
  final List<SpeechAsset> all;
  late final languageCodes = {for (final item in all) ...item.languages};
  static Future<SpeechAssets>? _catalogue;
  static Future<SpeechAssets> load() =>
      _catalogue ??= rootBundle.loadString('assets/crispasr.json').then(SpeechAssets.decode);
  static const supported = {
    'af_heart': ('en', 'Heart'),
    'df_eva': ('de', 'Eva'),
    'df_victoria': ('de', 'Victoria'),
    'dm_bernd': ('de', 'Bernd'),
    'dm_martin': ('de', 'Martin'),
    'ef_dora': ('es', 'Dora'),
    'ff_siwis': ('fr', 'Siwis'),
  };

  late final voices = _voices();
  Map<String, ReaderVoice> _voices() {
    final byFile = {
      for (final item in all)
        if (item.verified) item.file: item,
    };
    final result = <String, ReaderVoice>{};
    for (final MapEntry(key: id, value: (language, name)) in supported.entries) {
      final names = [
        'kokoro-82m-q8_0.gguf',
        'cmudict.dict',
        if (language != 'en') ...['olaph_$language.txt', 'espeak_$language.tsv'],
        'kokoro-voice-$id.gguf',
      ];
      if (!names.every(byFile.containsKey)) continue;
      final files = [for (final file in names) byFile[file]!];
      final voice = files.last;
      result[voice.url] = ReaderVoice({language}, name, voice, files);
    }
    for (final model in byFile.values) {
      if (model.kind != 'tts') continue;
      if (model.backend == 'tiny-voca') {
        final tiny = RegExp(r'^tiny-voca-(f16|f32|q4_0)\.gguf$').firstMatch(model.file);
        if (tiny != null) {
          result[model.url] = ReaderVoice(
            model.languages,
            'Tiny-Voca · ${tiny[1]!.toUpperCase()}',
            model,
            [model],
          );
        }
        continue;
      }
      if (model.backend != 'pokka-tts') continue;
      final match = RegExp(r'^pokka(-mini)?-(q4_k|q8_0|f16)\.gguf$').firstMatch(model.file);
      if (match == null) continue;
      final family = match[1] == null ? 'Pokka' : 'Pokka Mini';
      result[model.url] = ReaderVoice(
        model.languages,
        '$family · ${match[2]!.toUpperCase()}',
        model,
        [model],
      );
    }
    return result;
  }

  late final nativeVoices = _nativeVoices();

  Map<String, ReaderVoice> nativeFor(Set<String> backends) => {
    for (final entry in nativeVoices.entries)
      if (backends.contains(entry.value.voice.backend)) entry.key: entry.value,
  };

  ({ReaderVoice voice, String? speaker})? nativeChoice(String language, String key) {
    for (final voice in nativeVoices.values) {
      if (!voice.supports(language)) continue;
      if (key == voice.key && voice.speakers.isEmpty) return (voice: voice, speaker: null);
      if (!key.startsWith('${voice.key}:')) continue;
      final speaker = key.substring(voice.key.length + 1);
      if (voice.speakers.containsKey(speaker)) return (voice: voice, speaker: speaker);
    }
    return null;
  }

  Map<String, ReaderVoice> _nativeVoices() {
    // Lahgtna and Chatterbox both publish chatterbox-t3-f16.gguf.
    final index = <(String, String), SpeechAsset>{};
    for (final item in all) {
      if (!item.verified || !item.gguf) continue;
      final path = Uri.parse(item.url).pathSegments;
      if (path.length == 5 && path.first == 'cstr') index[(path[1], item.file)] = item;
    }
    final result = <String, ReaderVoice>{};
    void add(
      String backend,
      String repo,
      String file,
      String title, {
      String? codec,
      String? codecRepo,
    }) {
      final model = index[(repo, file)];
      if (model == null || model.backend != backend || model.kind != 'tts') return;
      final files = [model];
      if (codec != null) {
        final companion = index[(codecRepo ?? repo, codec)];
        if (companion == null || companion.kind != 'codec' || companion.backend != backend) return;
        if (codecRepo == null && Uri.parse(model.url).resolve(codec).toString() != companion.url) {
          return;
        }
        files.add(companion);
      }
      result[model.url] = ReaderVoice(model.languages, title, model, files);
    }

    for (final voice in voices.values) {
      final model = voice.voice;
      if (model.backend != 'tiny-voca' && model.backend != 'pokka-tts') continue;
      final repo = model.backend == 'tiny-voca'
          ? 'tiny-voca-GGUF'
          : model.file.startsWith('pokka-mini-')
          ? 'pokka-mini-GGUF'
          : 'pokka-GGUF';
      if (index[(repo, model.file)] == model) result[model.url] = voice;
    }
    for (final (id, name) in const [
      ('de_DE-mls', 'MLS'),
      ('de_DE-thorsten_emotional', 'Thorsten Emotional'),
      ('en_GB-cori', 'Cori'),
    ]) {
      add('piper', 'piper-voices-GGUF', 'piper-$id-medium-f16.gguf', 'Piper · $name');
    }
    for (final quant in ['q4_k', 'q8_0', 'f16']) {
      add(
        'arktts',
        'Audio8-TTS-Realistic-0.6b-GGUF',
        'arktts-$quant.gguf',
        'Audio8 Realistic 0.6B · ${quant.toUpperCase()}',
      );
      for (final version in ['', '-v3']) {
        final prefix = 'chatterbox$version';
        add(
          'chatterbox',
          'chatterbox-GGUF',
          '$prefix-t3-$quant.gguf',
          'Chatterbox${version.isEmpty ? '' : ' v3'} · ${quant.toUpperCase()}',
          codec: '$prefix-s3gen-$quant.gguf',
        );
      }
    }
    for (final size in ['0.6b', '1.7b']) {
      for (final quant in ['q8_0', 'f16']) {
        add(
          'qwen3-tts',
          'qwen3-tts-$size-customvoice-GGUF',
          'qwen3-tts-12hz-$size-customvoice-$quant.gguf',
          'Qwen3 CustomVoice ${size.toUpperCase()} · ${quant.toUpperCase()}',
          codec: 'qwen3-tts-tokenizer-12hz.gguf',
          codecRepo: 'qwen3-tts-tokenizer-12hz-GGUF',
        );
      }
    }
    for (final (backend, name) in const [('moss-tts', 'MOSS'), ('moss-tts-local', 'MOSS Local')]) {
      for (final quant in ['q4_k', 'q6_k', 'q8_0', 'f16']) {
        add(
          backend,
          '$backend-v1.5-GGUF',
          '$backend-v1.5-$quant.gguf',
          '$name 1.5 · ${quant.toUpperCase()}',
          codec: '$backend-v1.5-codec.gguf',
        );
      }
    }
    return result;
  }

  List<SpeechAsset> select({
    Map<String, ReaderVoice>? availableVoices,
    String? language,
    String? task,
    String query = '',
    bool gguf = false,
    bool playable = false,
    Set<String> downloaded = const {},
    Set<String>? installed,
  }) {
    final choices = availableVoices ?? voices;
    final terms = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    return all.where((item) {
      if (language != null && !item.languages.contains(assetLanguage(language))) return false;
      if (task != null && task != item.kind) return false;
      if (gguf && !item.gguf || playable && !choices.containsKey(item.url)) return false;
      if (installed != null &&
          (!installed.contains(item.url) ||
              (playable && choices[item.url]!.missing(installed) != 0))) {
        return false;
      }
      return terms.isEmpty || item.matches(terms);
    }).toList()..sort((a, b) {
      if (playable) {
        final sizeA = choices[a.url]!.missing(downloaded);
        final sizeB = choices[b.url]!.missing(downloaded);
        if (sizeA != sizeB) return sizeA.compareTo(sizeB);
      }
      final rankA = choices.containsKey(a.url)
          ? 0
          : a.verified
          ? 1
          : 2;
      final rankB = choices.containsKey(b.url)
          ? 0
          : b.verified
          ? 1
          : 2;
      return rankA != rankB ? rankA.compareTo(rankB) : a.title.compareTo(b.title);
    });
  }
}
