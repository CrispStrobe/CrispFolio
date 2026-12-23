import 'dart:async';
import 'dart:convert';

import 'package:folio_core/folio_core.dart';
import 'package:http/http.dart' as http;

import 'commands.dart' show Json;
import 'guide.dart';
import 'library.dart';
import 'machine.dart';

/// Kinds of services on the internet, or in the user's own network, that
/// translate. None is used unless the user chooses it.
enum ServiceKind {
  chat(
    'Language model with an interface like that of OpenAI',
    'OpenAI, Mistral, Groq and others with your own key, or Ollama on your own computer',
    'https://api.openai.com/v1',
    parallel: 4,
  ),
  claude('Claude', 'With your own key from Anthropic', 'https://api.anthropic.com/v1', parallel: 4),
  deepl(
    'DeepL',
    'With your own key. Few old languages. Web pages cannot reach it, so not in the browser',
    'https://api-free.deepl.com/v2',
    parallel: 2,
  ),
  libre(
    'LibreTranslate',
    'Modern languages only. libretranslate.com needs a key, your own server does not',
    'https://libretranslate.com',
  ),
  lingva(
    'Lingva',
    'Passes texts on to Google Translate, without a key. The address can be any server that runs '
        'Lingva, best your own',
    'https://lingva.ml',
  ),
  myMemory(
    'MyMemory',
    'Free without a key, a few thousand characters a day. Little known for old texts',
    'https://api.mymemory.translated.net',
  );

  const ServiceKind(this.title, this.about, this.address, {this.parallel = 1});

  final String title, about, address;

  /// How many requests may run at the same time.
  final int parallel;

  /// Whether it is a language model, which can be told more than the text.
  bool get listens => this == chat || this == claude;
  bool get takesKey => this != lingva && this != myMemory;

  /// How many characters of several passages go together, and how many bytes of
  /// a single one.
  (int, int) get _sizes => switch (this) {
    chat || claude => (3000, 6000),
    deepl => (6000, 6000),
    libre => (0, 4000),
    lingva => (0, 900),
    myMemory => (0, 450),
  };
}

/// A provider of language models or translations whose address is known.
/// [variable] is where its own programs look for the key.
typedef Provider = ({String id, String title, ServiceKind kind, String address, String? variable});

const List<Provider> providers = [
  (
    id: 'openai',
    title: 'OpenAI',
    kind: ServiceKind.chat,
    address: 'https://api.openai.com/v1',
    variable: 'OPENAI_API_KEY',
  ),
  (
    id: 'anthropic',
    title: 'Anthropic (Claude)',
    kind: ServiceKind.claude,
    address: 'https://api.anthropic.com/v1',
    variable: 'ANTHROPIC_API_KEY',
  ),
  (
    id: 'google',
    title: 'Google (Gemini)',
    kind: ServiceKind.chat,
    address: 'https://generativelanguage.googleapis.com/v1beta/openai',
    variable: 'GEMINI_API_KEY',
  ),
  (
    id: 'mistral',
    title: 'Mistral',
    kind: ServiceKind.chat,
    address: 'https://api.mistral.ai/v1',
    variable: 'MISTRAL_API_KEY',
  ),
  (
    id: 'groq',
    title: 'Groq',
    kind: ServiceKind.chat,
    address: 'https://api.groq.com/openai/v1',
    variable: 'GROQ_API_KEY',
  ),
  (
    id: 'cerebras',
    title: 'Cerebras',
    kind: ServiceKind.chat,
    address: 'https://api.cerebras.ai/v1',
    variable: 'CEREBRAS_API_KEY',
  ),
  (
    id: 'openrouter',
    title: 'OpenRouter',
    kind: ServiceKind.chat,
    address: 'https://openrouter.ai/api/v1',
    variable: 'OPENROUTER_API_KEY',
  ),
  (
    id: 'together',
    title: 'Together',
    kind: ServiceKind.chat,
    address: 'https://api.together.xyz/v1',
    variable: 'TOGETHER_API_KEY',
  ),
  (
    id: 'nebius',
    title: 'Nebius',
    kind: ServiceKind.chat,
    address: 'https://api.studio.nebius.ai/v1',
    variable: 'NEBIUS_API_KEY',
  ),
  (
    id: 'scaleway',
    title: 'Scaleway',
    kind: ServiceKind.chat,
    address: 'https://api.scaleway.ai/v1',
    variable: 'SCW_SECRET_KEY',
  ),
  (
    id: 'poe',
    title: 'Poe',
    kind: ServiceKind.chat,
    address: 'https://api.poe.com/v1',
    variable: 'POE_API_KEY',
  ),
  (
    id: 'ollama',
    title: 'Ollama on this computer',
    kind: ServiceKind.chat,
    address: 'http://localhost:11434/v1',
    variable: null,
  ),
  (
    id: 'deepl',
    title: 'DeepL, free key',
    kind: ServiceKind.deepl,
    address: 'https://api-free.deepl.com/v2',
    variable: 'DEEPL_API_KEY',
  ),
  (
    id: 'deepl-pro',
    title: 'DeepL, paid key',
    kind: ServiceKind.deepl,
    address: 'https://api.deepl.com/v2',
    variable: 'DEEPL_API_KEY',
  ),
  (
    id: 'libre',
    title: 'LibreTranslate',
    kind: ServiceKind.libre,
    address: 'https://libretranslate.com',
    variable: 'LIBRETRANSLATE_API_KEY',
  ),
  (
    id: 'lingva',
    title: 'Lingva',
    kind: ServiceKind.lingva,
    address: 'https://lingva.ml',
    variable: null,
  ),
  (
    id: 'mymemory',
    title: 'MyMemory',
    kind: ServiceKind.myMemory,
    address: 'https://api.mymemory.translated.net',
    variable: null,
  ),
];

/// What went wrong with a service. If it is [lasting], such as a wrong key, it
/// is no use to go on with other passages.
class ServiceError extends UserError {
  ServiceError(super.message, {this.lasting = false});

  final bool lasting;
}

/// A service as the user has set it up.
class TranslationService implements Machine {
  TranslationService(
    this.kind, {
    String? address,
    this.key = '',
    this.model = '',
    this.pause = const Duration(seconds: 2),
  }) : address = _clean(address, kind);

  static String _clean(String? address, ServiceKind kind) {
    final a = (address ?? '').trim().replaceFirst(RegExp(r'/+$'), '');
    return a.isEmpty ? kind.address : a;
  }

  static TranslationService? fromJson(Json? j) {
    final kind = ServiceKind.values.asNameMap()[j?['kind']];
    if (kind == null) return null;
    return TranslationService(
      kind,
      address: j!['address'] as String?,
      key: j['key'] as String? ?? '',
      model: j['model'] as String? ?? '',
    );
  }

  final ServiceKind kind;
  final String address, key, model;

  /// How long to wait before the second attempt. Each further wait is twice as
  /// long, unless the service says how long.
  final Duration pause;

  /// Units of text, as language models count them, that were sent and came back.
  int tokensSent = 0, tokensReceived = 0;

  Json toJson() => {'kind': kind.name, 'address': address, 'key': key, 'model': model};

  /// What is missing before it can be used.
  String? get missing =>
      kind.listens && model.isEmpty ? _unreachable ?? 'Name the model to use' : _unreachable;

  String? get _unreachable {
    final uri = Uri.tryParse(address);
    if (uri == null || !uri.hasAuthority || !const {'http', 'https'}.contains(uri.scheme)) {
      return 'The address must begin with https:// or http://';
    }
    if (key.isNotEmpty && uri.scheme == 'http' && !_isNear(uri.host)) {
      return 'A key may only be sent to an address that begins with https://';
    }
    return null;
  }

  /// Whether [host] is this computer or one in the user's own network.
  static bool _isNear(String host) =>
      host == 'localhost' ||
      host == '::1' ||
      host.endsWith('.local') ||
      RegExp(r'^(127|10)\.|^192\.168\.|^172\.(1[6-9]|2\d|3[01])\.').hasMatch(host) &&
          RegExp(r'^[\d.]+$').hasMatch(host);

  String get host => Uri.tryParse(address)?.host ?? address;

  @override
  String get title => model.isEmpty ? host : '$model at $host';

  @override
  String get credit => title;

  @override
  int get parallel => _isNear(host) ? 1 : kind.parallel;

  @override
  List<List<int>> batches(Pack pack, List<int> passages) =>
      batchesOf(pack, passages, characters: kind._sizes.$1, passages: 12);

  @override
  Stream<MachinePassage> translate(
    Pack pack,
    List<int> passages,
    String target, {
    Guide guide = const Guide(),
  }) async* {
    if (missing case final reason?) throw ServiceError(reason, lasting: true);
    final client = http.Client();
    try {
      for (final batch in batches(pack, passages)) {
        for (final (i, text) in (await _batch(client, pack, batch, target, guide)).indexed) {
          yield (passage: batch[i], text: text, links: const []);
        }
      }
    } finally {
      client.close();
    }
  }

  /// Translates several passages with one request. If the answer does not have
  /// exactly these, it tries again with fewer.
  Future<List<String>> _batch(
    http.Client client,
    Pack pack,
    List<int> passages,
    String target,
    Guide guide,
  ) async {
    final parts = [
      for (final p in passages)
        _pieces([for (final s in sentencesOf(pack, p)) s.text], kind._sizes.$2),
    ];
    if (passages.length > 1 && parts.every((p) => p.length <= 1)) {
      final texts = [for (final p in parts) p.join()];
      final filled = [
        for (final (i, t) in texts.indexed)
          if (t.isNotEmpty) i,
      ];
      if (filled.isEmpty) return texts;
      final answers = await _ask(
        client,
        [for (final i in filled) texts[i]],
        pack,
        passages.first,
        target,
        guide,
      );
      if (answers.length == filled.length && answers.every((a) => a.isNotEmpty)) {
        for (final (i, at) in filled.indexed) {
          texts[at] = answers[i];
        }
        return texts;
      }
      final half = passages.length ~/ 2;
      return [
        ...await _batch(client, pack, passages.sublist(0, half), target, guide),
        ...await _batch(client, pack, passages.sublist(half), target, guide),
      ];
    }
    final out = <String>[];
    for (final (i, pieces) in parts.indexed) {
      final done = <String>[];
      for (final piece in pieces) {
        final answer = await _ask(client, [piece], pack, passages[i], target, guide);
        if (answer.isEmpty) throw ServiceError('$host: the answer was cut off');
        done.add(answer.single);
      }
      out.add(done.join(' ').trim());
    }
    return out;
  }

  /// Joins sentences to pieces of at most [most] bytes; longer ones are cut
  /// between words.
  static List<String> _pieces(List<String> sentences, int most) {
    final out = <String>[];
    var piece = '';
    int size(String s) => utf8.encode(s).length;
    void add(String s) {
      final longer = piece.isEmpty ? s : '$piece $s';
      if (size(longer) > most && piece.isNotEmpty) {
        out.add(piece);
        piece = s;
      } else {
        piece = longer;
      }
    }

    for (final s in sentences) {
      size(s) <= most ? add(s) : s.split(' ').forEach(add);
    }
    if (piece.isNotEmpty) out.add(piece);
    return out;
  }

  /// The translations of [texts], which begin with [passage]. Not as many as
  /// were asked for if the service has mixed them up or stopped too early.
  Future<List<String>> _ask(
    http.Client client,
    List<String> texts,
    Pack pack,
    int passage,
    String target,
    Guide guide,
  ) async {
    final from = pack.info.language, text = texts.join('\n');
    final Object? j;
    switch (kind) {
      case ServiceKind.chat:
        j = await _send(
          client,
          'chat/completions',
          headers: {if (key.isNotEmpty) 'Authorization': 'Bearer $key'},
          body: {
            'model': model,
            'messages': [
              {'role': 'system', 'content': guide.system(pack.info, target, texts)},
              {'role': 'user', 'content': guide.request(pack, passage, texts)},
            ],
          },
        );
        if (j case {
          'usage': {'prompt_tokens': final int sent, 'completion_tokens': final int got},
        }) {
          tokensSent += sent;
          tokensReceived += got;
        }
        return switch (j) {
          {'choices': [{'finish_reason': 'length'}, ...]} => const [],
          {'choices': [{'message': {'content': final String s}}, ...]} => _numbered(
            s,
            texts.length,
          ),
          _ => throw _none(j),
        };
      case ServiceKind.claude:
        j = await _send(
          client,
          'messages',
          headers: _claude,
          body: {
            'model': model,
            'max_tokens': 16000,
            'system': guide.system(pack.info, target, texts),
            'messages': [
              {'role': 'user', 'content': guide.request(pack, passage, texts)},
            ],
          },
        );
        if (j case {'usage': {'input_tokens': final int sent, 'output_tokens': final int got}}) {
          tokensSent += sent;
          tokensReceived += got;
        }
        return switch (j) {
          {'stop_reason': 'refusal'} => throw ServiceError('$model declined to translate this'),
          {'stop_reason': 'max_tokens'} => const [],
          {'content': final List<Object?> parts} => _numbered(
            [
              for (final p in parts)
                if (p case {'type': 'text', 'text': final String s}) s,
            ].join(),
            texts.length,
          ),
          _ => throw _none(j),
        };
      case ServiceKind.deepl:
        j = await _send(
          client,
          'translate',
          headers: {'Authorization': 'DeepL-Auth-Key $key'},
          body: {
            'text': texts,
            'source_lang': _plain(from).toUpperCase(),
            'target_lang': _plain(target).toUpperCase(),
            // DeepL does not translate this, and does not charge for it.
            'context': ?guide.before(pack, passage, translated: false),
          },
        );
        return switch (j) {
          {'translations': final List<Object?> all} => [
            for (final t in all)
              if (t case {'text': final String s}) s.trim(),
          ],
          _ => throw _none(j),
        };
      case ServiceKind.libre:
        j = await _send(
          client,
          'translate',
          body: {
            'q': text,
            'source': _plain(from),
            'target': _plain(target),
            'format': 'text',
            if (key.isNotEmpty) 'api_key': key,
          },
        );
        return switch (j) {
          {'translatedText': final String s} => [s.trim()],
          _ => throw _none(j),
        };
      case ServiceKind.lingva:
        final path = [_plain(from), _plain(target), text].map(Uri.encodeComponent).join('/');
        j = await _send(client, 'api/v1/$path');
        return switch (j) {
          {'translation': final String s} => [s.trim()],
          _ => throw _none(j),
        };
      case ServiceKind.myMemory:
        final query = Uri(
          queryParameters: {'q': text, 'langpair': '${_plain(from)}|${_plain(target)}'},
        );
        j = await _send(client, 'get$query');
        // It reports mistakes in the place of the translation.
        return switch (j) {
          {'responseStatus': 200 || '200', 'responseData': {'translatedText': final String s}} => [
            s.trim(),
          ],
          {'responseStatus': 429 || '429'} => throw ServiceError(
            '$host: ${_reason(j)}',
            lasting: true,
          ),
          _ => throw _none(j),
        };
    }
  }

  late final _claude = {
    'x-api-key': key,
    'anthropic-version': '2026-10-21',
    // Without it, Anthropic refuses keys from web pages. The key is the user's
    // own, and is kept in their browser.
    if (const bool.fromEnvironment('dart.library.js_interop'))
      'anthropic-dangerous-direct-browser-access': 'true',
  };

  ServiceError _none(Object? j) =>
      ServiceError('$host: ${_reason(j) ?? 'the answer has no translation'}');

  static final _mark = RegExp(r'^[ \t]*\[\[(\d+)\]\]', multiLine: true);

  /// The passages of an answer, without the numbers before them.
  static List<String> _numbered(String answer, int count) {
    final text = answer.replaceAll(RegExp('<think>.*?</think>', dotAll: true), '').trim();
    final marks = _mark.allMatches(text).toList();
    if (count == 1 && marks.length <= 1) {
      return [text.substring(marks.firstOrNull?.end ?? 0).trim()];
    }
    if (marks.length != count) return const [];
    return [
      for (final (i, m) in marks.indexed)
        // Numbers in the wrong order are as bad as missing ones.
        if (m[1] == '${i + 1}')
          text.substring(m.end, i + 1 < count ? marks[i + 1].start : text.length).trim(),
    ];
  }

  /// Sends a request, a few times if the service is busy or out of reach.
  Future<Object?> _send(
    http.Client client,
    String path, {
    Map<String, String> headers = const {},
    Json? body,
  }) async {
    final uri = Uri.parse('$address/$path');
    for (var attempt = 1; ; attempt++) {
      ServiceError problem;
      Duration? asked;
      try {
        final r =
            await (body == null
                    ? client.get(uri, headers: headers)
                    : client.post(
                        uri,
                        headers: {'Content-Type': 'application/json', ...headers},
                        body: jsonEncode(body),
                      ))
                .timeout(const Duration(minutes: 5));
        Object? j;
        try {
          j = jsonDecode(utf8.decode(r.bodyBytes));
        } on FormatException {
          j = null;
        }
        if (r.statusCode == 200) return j;
        final code = r.statusCode;
        problem = ServiceError(
          '$host: ${_reason(j) ?? 'error $code'}',
          lasting: const {401, 402, 403, 404, 456}.contains(code),
        );
        if (code != 408 && code != 429 && code < 500) throw problem;
        if (int.tryParse(r.headers['retry-after'] ?? '') case final seconds?) {
          asked = Duration(seconds: seconds);
        }
      } on http.ClientException catch (e) {
        problem = ServiceError('$host could not be reached: ${e.message}');
      } on TimeoutException {
        problem = ServiceError('$host did not answer');
      }
      if (attempt == 5) throw problem;
      if (asked != null && asked.inMinutes >= 3) {
        throw ServiceError(
          '${problem.message}. It asks to wait for ${asked.inMinutes} minutes',
          lasting: true,
        );
      }
      await Future<void>.delayed(asked ?? pause * (1 << (attempt - 1)));
    }
  }

  static String? _reason(Object? j) => switch (j) {
    [final first, ...] => _reason(first),
    {'error': {'message': final String s}} ||
    {'error': final String s} ||
    {'message': final String s} ||
    {'responseDetails': final String s} ||
    {'responseData': {'translatedText': final String s}} when s.isNotEmpty => s,
    _ => null,
  };

  /// The models the provider offers for this key.
  Future<List<String>> models() async {
    if (_unreachable case final reason?) throw ServiceError(reason, lasting: true);
    if (!kind.listens) return const [];
    final client = http.Client();
    try {
      final j = await _send(
        client,
        kind == ServiceKind.claude ? 'models?limit=100' : 'models',
        headers: kind == ServiceKind.claude
            ? _claude
            : {if (key.isNotEmpty) 'Authorization': 'Bearer $key'},
      );
      final list = switch (j) {
        {'data': final List<Object?> l} || final List<Object?> l => l,
        _ => throw ServiceError('$host does not list its models'),
      };
      return [
        for (final m in list)
          if (m case {'id': final String id}) id,
      ]..sort();
    } finally {
      client.close();
    }
  }

  /// These services know only modern languages: Greek for Koine, and so on.
  String _plain(String language) => switch (language.split('-').first) {
    'grc' => 'el',
    'hbo' || 'he' => kind == ServiceKind.lingva ? 'iw' : 'he',
    final other => other,
  };
}

/// The English name of the language of a text.
String languageName(String code) =>
    const {
      'la': 'Latin',
      'grc': 'Ancient Greek',
      'el': 'Greek',
      'hbo': 'Biblical Hebrew',
      'he': 'Hebrew',
      'arc': 'Aramaic',
      'syc': 'Classical Syriac',
      'syr': 'Syriac',
      'cop': 'Coptic',
      'ar': 'Arabic',
      'fa': 'Persian',
      'ota': 'Ottoman Turkish',
      'tr': 'Turkish',
      'gmh': 'Middle High German',
      'goh': 'Old High German',
      'de': 'German',
      'en': 'English',
      'fr': 'French',
      'es': 'Spanish',
      'it': 'Italian',
      'nl': 'Dutch',
      'scx': 'Sicel',
      'xpu': 'Punic',
      'xly': 'Elymian',
    }[code.split('-').first] ??
    'the language with the code "$code"';
