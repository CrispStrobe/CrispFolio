import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:folio_core/folio_core.dart' show storeBuild;
import 'package:folio_tools/folio_tools.dart' show CancelledException;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/asset_store.dart';
import '../data/speech_assets.dart';
import '../parts/common.dart';
import '../parts/model_language.dart';
import '../words/words.dart';

class AssetManagerPage extends StatefulWidget {
  const AssetManagerPage({super.key, this.language, this.readerOnly = false});
  final String? language;
  final bool readerOnly;

  @override
  State<AssetManagerPage> createState() => _AssetManagerPageState();
}

String _name(String code) => code == '*' ? tr('Many languages') : trLanguage(code);

String _task(String kind) => switch (kind) {
  'asr' => tr('Speech recognition'),
  'tts' => tr('Speech synthesis'),
  'voice' => tr('Voices'),
  'dictionary' => tr('Dictionaries'),
  'translate' => tr('Translation'),
  'ocr' => tr('OCR'),
  'punc' => tr('Punctuation'),
  'diarize' => tr('Speaker diarization'),
  'align' => tr('Alignment'),
  'companion' => tr('Companion files'),
  'conversion' => tr('Voice conversion'),
  'documentation' => tr('Documentation'),
  'embed' => tr('Embeddings'),
  'lid' => tr('Language identification'),
  'music' => tr('Music'),
  'reranker' => tr('Reranking'),
  'separation' => tr('Source separation'),
  'speaker' => tr('Speaker recognition'),
  'tokenizer' => tr('Tokenization'),
  'vad' => tr('Voice activity detection'),
  'watermark' => tr('Audio watermarking'),
  'other' => tr('Other'),
  _ => kind,
};

class _AssetManagerPageState extends State<AssetManagerPage> {
  SpeechAssets? catalog;
  Set<String> installed = {};
  late String? language = widget.language;
  late bool readerOnly = widget.readerOnly;
  bool installedOnly = false, gguf = false;
  String? kind;
  String search = '';
  String? busy;
  bool cancelled = false;
  double progress = 0;
  Object? error;
  bool loading = true;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    cancelled = true;
    scroll.dispose();
    super.dispose();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      catalog = await SpeechAssets.load();
      installed = await installedAssets();
    } catch (e) {
      error = e;
    }
    if (mounted) setState(() => loading = false);
  }

  void filter(VoidCallback change) {
    setState(change);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  Future<void> download(SpeechAsset row, List<SpeechAsset> files) async {
    if (busy != null) return;
    final total = files.fold<int>(0, (n, f) => n + f.bytes);
    setState(() {
      busy = row.url;
      progress = 0;
      cancelled = false;
      error = null;
    });
    var completed = 0;
    try {
      for (final file in files) {
        if (!mounted || cancelled) break;
        await installAsset(file.url, file.bytes, file.digest, (fraction) {
          if (!mounted || cancelled) return false;
          final value = (completed + file.bytes * fraction) / total;
          if (value - progress >= .005) setState(() => progress = value);
          return true;
        });
        completed += file.bytes;
        installed.add(file.url);
      }
    } on CancelledException {
      // Successfully verified files remain usable by other voices.
    } catch (e) {
      if (!cancelled) error = e;
    }
    if (mounted) setState(() => busy = null);
  }

  Future<void> remove(SpeechAsset row) async {
    final affected = catalog!.voices.values.where(
      (v) => v.files.contains(row) && v.missing(installed) == 0,
    );
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Remove')),
        content: Text(
          [row.file, if (affected.isNotEmpty) affected.map((v) => v.name).join(', ')].join('\n'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Remove'))),
        ],
      ),
    );
    if (!mounted || yes != true || busy != null) return;
    setState(() {
      busy = row.url;
      error = null;
    });
    try {
      await removeAsset(row.url);
      installed.remove(row.url);
    } catch (e) {
      error = e;
    }
    if (mounted) setState(() => busy = null);
  }

  Future<void> details(SpeechAsset item, ReaderVoice? voice) async {
    final files = voice?.files ?? [item];
    final credits = item.backend == 'pokka-tts'
        ? await rootBundle.loadString('assets/pokka_credits.md')
        : null;
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.title),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                SelectableText(
                  [item.backend, _task(item.kind), ...item.languages.map(_name)].join(' · '),
                ),
                if (credits != null)
                  ExpansionTile(
                    title: Text(tr('Credit')),
                    children: [SelectableText(credits)],
                  ),
                for (final file in files) ...[
                  const Divider(),
                  SelectableText(
                    [
                      file.file,
                      if (file.bytes > 0) assetSize(file.bytes),
                      if (installed.contains(file.url)) tr('Installed'),
                    ].join(' · '),
                  ),
                  if (file.licence.isNotEmpty) SelectableText(file.licence),
                  SelectableText(file.url),
                  if (file.digest.isNotEmpty) SelectableText('SHA-256 · ${file.digest}'),
                  if (installed.contains(file.url))
                    if (assetLocation(file.url) case final String path) SelectableText(path),
                ],
              ],
            ),
          ),
        ),
        actions: [
          if (Uri.tryParse(item.url)?.scheme == 'https')
            TextButton(
              onPressed: () => launchUrl(Uri.parse(item.url.split('/resolve/').first)),
              child: Text(tr('Source')),
            ),
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close'))),
        ],
      ),
    );
  }

  Widget row(SpeechAsset item) {
    final voice = kIsWeb ? catalog!.voices[item.url] : null;
    final present = installed.contains(item.url);
    final missing = (voice?.files ?? [item]).where((f) => !installed.contains(f.url)).toList();
    final ready = missing.isEmpty;
    final canGet = !storeBuild && item.verified;
    final bytes = ready ? item.bytes : missing.fold<int>(0, (n, f) => n + f.bytes);
    final labels = [
      if (voice != null) tr('Read aloud') else _task(item.kind),
      if (item.languages.length <= 3)
        ...item.languages.map(_name)
      else
        '${item.languages.length} · ${tr('Languages')}',
      if (bytes > 0) assetSize(bytes),
      if (present && ready) tr('Installed'),
      if (present && !ready) tr('Missing files'),
      if (!canGet && !present) tr('Catalogue only'),
    ];
    return ListTile(
      key: ValueKey(item.url),
      contentPadding: EdgeInsets.zero,
      title: Text(
        voice?.title ?? item.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(labels.join(' · ')),
      onTap: () => details(item, voice),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!ready && canGet)
            IconButton(
              tooltip: voice == null ? tr('Download') : tr('Download voice and required files'),
              icon: const Icon(Icons.download_outlined),
              onPressed: busy == null ? () => download(item, missing) : null,
            ),
          if (present)
            IconButton(
              tooltip: tr('Remove'),
              icon: const Icon(Icons.delete_outline),
              onPressed: busy == null ? () => remove(item) : null,
            ),
          if (!canGet && !present) const Icon(Icons.info_outline),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    FolioWords.of(context);
    final all = catalog?.all ?? const <SpeechAsset>[];
    final languages = {?language, for (final f in all) ...f.languages}.toList()
      ..sort((a, b) => _name(a).compareTo(_name(b)));
    final tasks = all.map((f) => f.kind).toSet().toList()
      ..sort((a, b) => _task(a).compareTo(_task(b)));
    final rows =
        catalog?.select(
          language: language,
          task: kind,
          query: search,
          gguf: gguf,
          playable: readerOnly,
          installed: installedOnly ? installed : null,
        ) ??
        const <SpeechAsset>[];
    final used = all
        .where((item) => installed.contains(item.url))
        .fold<int>(0, (n, f) => n + f.bytes);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Asset manager')),
        actions: [
          IconButton(
            tooltip: tr('Refresh'),
            onPressed: busy == null && !loading ? load : null,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                if (busy != null)
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${Uri.parse(busy!).pathSegments.last} · ${(progress * 100).floor()}%',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            LinearProgressIndicator(value: progress),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() => cancelled = true),
                        tooltip: tr('Cancel'),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                if (error != null)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          error is AssetException ? tr('Download failed') : error.toString(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(onPressed: load, child: Text(tr('Refresh'))),
                    ],
                  ),
                Expanded(
                  child: CustomScrollView(
                    controller: scroll,
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              key: const ValueKey('asset-search'),
                              decoration: InputDecoration(
                                prefixIcon: const Icon(Icons.search),
                                labelText: tr('Search models'),
                              ),
                              onChanged: (s) => filter(() => search = s),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                ModelLanguage(
                                  codes: languages,
                                  value: language,
                                  onChanged: (v) => filter(() => language = v),
                                ),
                                ChoiceMenu<String?>(
                                  label: tr('Model task'),
                                  options: [
                                    (null, tr('All tasks')),
                                    for (final task in tasks) (task, _task(task)),
                                  ],
                                  value: kind,
                                  onChanged: (value) => filter(() {
                                    kind = value;
                                    if (kind != null && kind != 'voice' && kind != 'tts') {
                                      readerOnly = false;
                                    }
                                  }),
                                ),
                                if (kIsWeb)
                                  FilterChip(
                                    label: Text(tr('Read aloud')),
                                    selected: readerOnly,
                                    onSelected: (v) => filter(() {
                                      readerOnly = v;
                                      if (v) kind = null;
                                    }),
                                  ),
                                FilterChip(
                                  label: const Text('GGUF'),
                                  selected: gguf,
                                  onSelected: (v) => filter(() => gguf = v),
                                ),
                                FilterChip(
                                  label: Text(tr('Installed')),
                                  selected: installedOnly,
                                  onSelected: (v) => filter(() => installedOnly = v),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'CrispASR · ${rows.length} / ${all.length}     ${tr('Installed')} · ${assetSize(used)}',
                            ),
                            if (readerOnly)
                              TextButton(
                                onPressed: () => filter(() {
                                  readerOnly = false;
                                  kind = 'tts';
                                }),
                                child: Text(tr('All speech synthesis models')),
                              ),
                            if (loading)
                              const LinearProgressIndicator()
                            else if (rows.isEmpty)
                              Message(tr('No matching models')),
                          ],
                        ),
                      ),
                      if (!loading)
                        SliverList.builder(
                          itemCount: rows.length,
                          itemBuilder: (_, index) => row(rows[index]),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
