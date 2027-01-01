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
  bool matches(Iterable<String> terms) {
    final text = [
      title,
      backend,
      kind,
      file,
      aliases,
      licence,
      for (final code in languages) ...[trLanguage(code), languageNames[code] ?? code],
    ].join(' ').toLowerCase();
    return terms.every((term) => languages.contains(term) || text.contains(term));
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
  Iterable<(String, String)> options(Set<String> installed) sync* {
    if (voice.backend == 'tiny-voca') {
      yield ('$key:arcs_male', label(installed, speaker: tr('Male voice')));
      yield ('$key:arcs_female', label(installed, speaker: tr('Female voice')));
    } else {
      yield (key, label(installed));
    }
  }

  String label(Set<String> installed, {String? speaker}) {
    final remaining = missing(installed);
    final size = remaining == 0 ? tr('Installed') : assetSize(remaining);
    if (speaker != null) return '$title · $speaker · $size';
    return 'CrispASR · $title · $size';
  }
}

class SpeechAssets {
  SpeechAssets(this.all);
  factory SpeechAssets.decode(String data) => SpeechAssets([
    for (final item in (jsonDecode(data) as List).cast<Map<String, dynamic>>()) SpeechAsset(item),
  ]);
  final List<SpeechAsset> all;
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

  List<SpeechAsset> select({
    String? language,
    String? task,
    String query = '',
    bool gguf = false,
    bool playable = false,
    Set<String> downloaded = const {},
    Set<String>? installed,
  }) {
    final terms = query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    return all.where((item) {
      if (language != null && !item.languages.contains(assetLanguage(language))) return false;
      if (task != null && task != item.kind) return false;
      if (gguf && !item.gguf || playable && !voices.containsKey(item.url)) return false;
      if (installed != null &&
          (!installed.contains(item.url) ||
              (playable && voices[item.url]!.missing(installed) != 0))) {
        return false;
      }
      return terms.isEmpty || item.matches(terms);
    }).toList()..sort((a, b) {
      if (playable) {
        final sizeA = voices[a.url]!.missing(downloaded);
        final sizeB = voices[b.url]!.missing(downloaded);
        if (sizeA != sizeB) return sizeA.compareTo(sizeB);
      }
      final rankA = voices.containsKey(a.url)
          ? 0
          : a.verified
          ? 1
          : 2;
      final rankB = voices.containsKey(b.url)
          ? 0
          : b.verified
          ? 1
          : 2;
      return rankA != rankB ? rankA.compareTo(rankB) : a.title.compareTo(b.title);
    });
  }
}
