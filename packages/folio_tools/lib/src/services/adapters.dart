part of '../services.dart';

final _passageMark = RegExp(r'^[ \t]*\[\[(\d+)\]\]', multiLine: true);

/// The passages of an answer, without the numbers before them.
List<String> _numbered(String answer, int count) {
  final text = answer.replaceAll(RegExp('<think>.*?</think>', dotAll: true), '').trim();
  final marks = _passageMark.allMatches(text).toList();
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

extension _ServiceAdapters on TranslationService {
  /// Sends a system + user prompt to a `chat` or `claude` LLM endpoint and
  /// returns the raw text reply (with any `<think>...</think>` block stripped).
  Future<String> _completeText(http.Client client, String system, String user) async {
    if (kind == ServiceKind.chat) {
      final j = await _send(
        client,
        'chat/completions',
        headers: {if (key.isNotEmpty) 'Authorization': 'Bearer $key'},
        body: {
          'model': model,
          'messages': [
            {'role': 'system', 'content': system},
            {'role': 'user', 'content': user},
          ],
        },
      );
      if (j case {'usage': {'prompt_tokens': final int sent, 'completion_tokens': final int got}}) {
        tokensSent += sent;
        tokensReceived += got;
      }
      return switch (j) {
        {'choices': [{'finish_reason': 'length'}, ...]} => '',
        {'choices': [{'message': {'content': final String s}}, ...]} =>
          s.replaceAll(RegExp('<think>.*?</think>', dotAll: true), '').trim(),
        _ => throw _none(j),
      };
    }
    if (kind == ServiceKind.claude) {
      final j = await _send(
        client,
        'messages',
        headers: _claude,
        body: {
          'model': model,
          'max_tokens': 16000,
          'system': system,
          'messages': [
            {'role': 'user', 'content': user},
          ],
        },
      );
      if (j case {'usage': {'input_tokens': final int sent, 'output_tokens': final int got}}) {
        tokensSent += sent;
        tokensReceived += got;
      }
      return switch (j) {
        {'stop_reason': 'refusal'} => throw ServiceError('$model declined to answer this'),
        {'stop_reason': 'max_tokens'} => '',
        {'content': final List<Object?> parts} => [
          for (final p in parts)
            if (p case {'type': 'text', 'text': final String s}) s,
        ].join().replaceAll(RegExp('<think>.*?</think>', dotAll: true), '').trim(),
        _ => throw _none(j),
      };
    }
    throw ServiceError('$title does not support general prompts', lasting: true);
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
  ) => switch (kind) {
    ServiceKind.chat => _askChat(client, texts, pack, passage, target, guide),
    ServiceKind.claude => _askClaude(client, texts, pack, passage, target, guide),
    ServiceKind.deepl => _askDeepl(client, texts, pack, passage, target, guide),
    ServiceKind.libre => _askLibre(client, texts.join('\n'), pack.info.language, target),
    ServiceKind.lingva => _askLingva(client, texts.join('\n'), pack.info.language, target),
    ServiceKind.myMemory => _askMyMemory(client, texts.join('\n'), pack.info.language, target),
  };

  Future<List<String>> _askChat(
    http.Client client,
    List<String> texts,
    Pack pack,
    int passage,
    String target,
    Guide guide,
  ) async {
    final j = await _send(
      client,
      'chat/completions',
      headers: {if (key.isNotEmpty) 'Authorization': 'Bearer $key'},
      body: {
        'model': model,
        'messages': [
          {'role': 'system', 'content': guide.system(pack.info, target, texts)},
          {'role': 'user', 'content': guide.request(pack, passage, texts, target: target)},
        ],
      },
    );
    if (j case {'usage': {'prompt_tokens': final int sent, 'completion_tokens': final int got}}) {
      tokensSent += sent;
      tokensReceived += got;
    }
    return switch (j) {
      {'choices': [{'finish_reason': 'length'}, ...]} => const [],
      {'choices': [{'message': {'content': final String s}}, ...]} => _numbered(s, texts.length),
      _ => throw _none(j),
    };
  }

  Future<List<String>> _askClaude(
    http.Client client,
    List<String> texts,
    Pack pack,
    int passage,
    String target,
    Guide guide,
  ) async {
    final j = await _send(
      client,
      'messages',
      headers: _claude,
      body: {
        'model': model,
        'max_tokens': 16000,
        'system': guide.system(pack.info, target, texts),
        'messages': [
          {'role': 'user', 'content': guide.request(pack, passage, texts, target: target)},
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
  }

  Future<List<String>> _askDeepl(
    http.Client client,
    List<String> texts,
    Pack pack,
    int passage,
    String target,
    Guide guide,
  ) async {
    final j = await _send(
      client,
      'translate',
      headers: {'Authorization': 'DeepL-Auth-Key $key'},
      body: {
        'text': texts,
        'source_lang': _plain(pack.info.language).toUpperCase(),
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
  }

  Future<List<String>> _askLibre(
    http.Client client,
    String text,
    String from,
    String target,
  ) async {
    final j = await _send(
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
  }

  Future<List<String>> _askLingva(
    http.Client client,
    String text,
    String from,
    String target,
  ) async {
    final path = [_plain(from), _plain(target), text].map(Uri.encodeComponent).join('/');
    final j = await _send(client, 'api/v1/$path');
    return switch (j) {
      {'translation': final String s} => [s.trim()],
      _ => throw _none(j),
    };
  }

  Future<List<String>> _askMyMemory(
    http.Client client,
    String text,
    String from,
    String target,
  ) async {
    final query = Uri(
      queryParameters: {'q': text, 'langpair': '${_plain(from)}|${_plain(target)}'},
    );
    final j = await _send(client, 'get$query');
    // It reports mistakes in the place of the translation.
    return switch (j) {
      {'responseStatus': 200 || '200', 'responseData': {'translatedText': final String s}} => [
        s.trim(),
      ],
      {'responseStatus': 429 || '429'} => throw ServiceError(
        '$host: ${TranslationService._reason(j)}',
        lasting: true,
      ),
      _ => throw _none(j),
    };
  }
}
