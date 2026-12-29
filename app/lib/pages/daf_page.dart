import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/daf.dart';
import '../data/notices.dart';
import '../data/shelf.dart';
import '../words/words.dart';

Future<void> openDaf(BuildContext context, Daf daf, List<String> local) async {
  final shelf = ShelfScope.maybeRead(context);
  if (shelf?.offlineOnly ?? false) {
    shelf!.notices.say(tr('Offline-only mode is enabled'), kind: NoticeKind.warning);
    return;
  }
  // The upstream API does not grant browser cross-origin access.
  if (kIsWeb) {
    await launchUrl(Uri.parse('https://talmud.dev${daf.route}'));
    return;
  }
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => DafPage(daf: daf, local: local),
    ),
  );
}

Future<void> copyDafLink(BuildContext context, Daf daf) async {
  final base = kIsWeb ? Uri.base : Uri.parse('https://crispstrobe.github.io/CrispFolio/');
  await Clipboard.setData(ClipboardData(text: base.replace(fragment: daf.route).toString()));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Link copied'))));
  }
}

/// Explicit online lookup. No transmission on selection in the local reader.
Future<void> dafWord(
  BuildContext context,
  Daf daf,
  String word, {
  String before = '',
  String after = '',
}) async {
  final shelf = ShelfScope.maybeRead(context);
  if (shelf?.offlineOnly ?? false) {
    shelf!.notices.say(tr('Offline-only mode is enabled'), kind: NoticeKind.warning);
    return;
  }
  final client = http.Client();
  try {
    final info = DafClient(client, daf).word(word, before, after);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(word, textDirection: TextDirection.rtl),
        content: FutureBuilder(
          future: info,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LinearProgressIndicator();
            }
            final result = fields(snapshot.data);
            final language = switch (result['language']) {
              'hebrew' => tr('Hebrew'),
              'aramaic' => tr('Aramaic'),
              _ => '—',
            };
            final root = stringOf(result['root']);
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (language == '—' && root.isEmpty)
                  Text(tr('No analysis available.'))
                else ...[
                  Text(language),
                  Text(tr('Root · {0}', [root.isEmpty ? '—' : root])),
                ],
                Text(
                  tr('AI suggestion from talmud.dev'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            );
          },
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close')))],
      ),
    );
  } finally {
    client.close();
  }
}

class DafPage extends StatefulWidget {
  const DafPage({super.key, required this.daf, required this.local, this.client});
  final Daf daf;
  final List<String> local;
  final http.Client? client;
  @override
  State<DafPage> createState() => _DafPageState();
}

class _DafPageState extends State<DafPage> {
  http.Client? _ownedClient;
  late final client = widget.client ?? (_ownedClient = http.Client());
  late final service = DafClient(client, widget.daf);
  late final notes = service.notes();
  late final printed = service.printed();
  final anchors = <int, GlobalKey>{};
  var tab = 0;
  bool law = false;
  @override
  void dispose() {
    _ownedClient?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final daf = widget.daf;
    if (ShelfScope.maybeOf(context)?.offlineOnly ?? false) {
      return Scaffold(
        appBar: AppBar(title: Text('${daf.tractate} ${daf.page}')),
        body: Center(child: Text(tr('Offline-only mode is enabled'))),
      );
    }
    final labels = [tr('Overview'), tr('Argument map'), tr('Background'), tr('Vilna page')];
    return Scaffold(
      appBar: AppBar(
        title: Text('${daf.tractate} ${daf.page}'),
        actions: [
          IconButton(
            tooltip: tr('Copy link'),
            icon: const Icon(Icons.link),
            onPressed: () => copyDafLink(context, daf),
          ),
          IconButton(
            tooltip: 'talmud.dev',
            icon: const Icon(Icons.open_in_new),
            onPressed: () => unawaited(launchUrl(Uri.parse('https://talmud.dev${daf.route}'))),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Wrap(
              spacing: 6,
              children: [
                for (final (i, label) in labels.indexed)
                  ChoiceChip(
                    label: Text(label),
                    selected: i == tab,
                    onSelected: (_) => setState(() => tab = i),
                  ),
              ],
            ),
            Expanded(
              child: ListView(
                key: PageStorageKey(tab),
                padding: const EdgeInsets.all(16),
                children: [
                  if (tab == 3)
                    FutureBuilder(
                      future: printed,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const LinearProgressIndicator();
                        }
                        final page = snapshot.data;
                        if (page == null) return fallback();
                        return Column(
                          children: [
                            Text(
                              tr(
                                'Vilna breaks · TorahApp via talmud.dev · HebrewBooks and Sefaria',
                              ),
                            ),
                            Text(
                              tr(
                                'Tap a word to send it and nearby words to talmud.dev for AI analysis.',
                              ),
                            ),
                            PrintedColumns(page: page, daf: daf),
                          ],
                        );
                      },
                    )
                  else ...[
                    Text(
                      tr('Cached AI notes from talmud.dev · Check against the text.'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    FutureBuilder(
                      future: notes,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState != ConnectionState.done) {
                          return const LinearProgressIndicator();
                        }
                        final n = snapshot.data;
                        if (n == null) return fallback();
                        final children = switch (tab) {
                          0 => [
                            if (n.summary.isNotEmpty)
                              SelectableText(
                                n.summary,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            if (n.synthesis('argument-overview').isNotEmpty)
                              SelectableText(n.synthesis('argument-overview')),
                          ],
                          1 => map(n),
                          _ => background(n),
                        };
                        if (children.isEmpty) return fallback();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 12,
                          children: children,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget fallback() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(tr('Unavailable for this page. Showing the installed text.')),
      for (final line in widget.local)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: SelectableText(line, textDirection: TextDirection.rtl),
        ),
    ],
  );
  List<Widget> background(DafNotes n) {
    final terms = n.concepts;
    Widget tile(JsonObject item) => ListTile(
      title: Text(
        [stringOf(item['term']), stringOf(item['termHe'])].where((s) => s.isNotEmpty).join(' · '),
      ),
      subtitle: Text(stringOf(item['gloss'])),
    );
    return [
      for (final term in terms.take(3)) tile(term),
      if (terms.length > 3)
        ExpansionTile(title: Text(tr('More concepts')), children: terms.skip(3).map(tile).toList()),
      if (n.synthesis('daf-background').isNotEmpty)
        ExpansionTile(
          title: Text(tr('Context')),
          children: [SelectableText(n.synthesis('daf-background'))],
        ),
    ];
  }

  List<Widget> map(DafNotes n) {
    final sections = n.sections;
    if (sections.isEmpty) return [];
    return [
      SwitchListTile(
        title: Text(tr('Halacha')),
        value: law,
        onChanged: (v) => setState(() => law = v),
      ),
      if (law) Text(tr('Period estimates use cited codes. They are not practical rulings.')),
      for (final (i, section) in sections.indexed)
        Card(
          key: anchors.putIfAbsent(i, () => GlobalKey()),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(
                  '${i + 1} · ${stringOf(fields(section["fields"])["title"])}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                SelectableText(stringOf(fields(section['fields'])['summary'])),
                if (stringOf(fields(section['fields'])['excerpt']).isNotEmpty)
                  SelectableText(
                    stringOf(fields(section['fields'])['excerpt']),
                    textDirection: TextDirection.rtl,
                  ),
                for (final edge in n.connections)
                  if (edge['to'] case final int target
                      when edge['from'] == i && target >= 0 && target < sections.length)
                    TextButton(
                      onPressed: () {
                        final destination = anchors[target]?.currentContext;
                        if (destination != null) {
                          unawaited(
                            Scrollable.ensureVisible(
                              destination,
                              duration: const Duration(milliseconds: 230),
                            ),
                          );
                        }
                      },
                      child: Text(
                        '↳ ${stringOf(edge["kind"])} §${target + 1} · ${stringOf(edge["note"])}',
                        style: TextStyle(color: Theme.of(context).colorScheme.primary),
                      ),
                    ),
                if (law)
                  for (final h in n.laws(section)) ruling(n, h),
              ],
            ),
          ),
        ),
    ];
  }

  Widget ruling(DafNotes n, JsonObject h) {
    final topic = stringOf(h['topic']), codes = n.codes(topic);
    final era = switch (eraOf(codes)) {
      'today' => tr('Practice today'),
      'court' => tr('Sanhedrin era'),
      'temple' => tr('Temple era'),
      'land' => tr('Land of Israel'),
      _ => tr('Period uncertain'),
    };
    return ExpansionTile(
      title: Text(topic),
      subtitle: Text(era, style: TextStyle(color: Theme.of(context).colorScheme.primary)),
      children: [
        SelectableText(stringOf(h['summary'])),
        for (final key in ['mishnehTorah', 'tur', 'shulchanAruch', 'rema'])
          if (codeRef(codes[key]).isNotEmpty)
            ListTile(
              title: Text(codeRef(codes[key])),
              subtitle: Text(stringOf(fields(codes[key])['ruling'])),
            ),
      ],
    );
  }
}

class PrintedColumns extends StatelessWidget {
  const PrintedColumns({super.key, required this.page, required this.daf});
  final PrintedDaf page;
  final Daf daf;
  @override
  Widget build(BuildContext context) {
    final names = {'main': tr('Gemara'), 'inner': tr('Rashi'), 'outer': tr('Tosafot')};
    final order = daf.page.endsWith('a') ? ['inner', 'main', 'outer'] : ['outer', 'main', 'inner'];
    Widget column(String key) => ClipRect(
      child: Column(
        children: [
          Text(names[key]!, style: Theme.of(context).textTheme.titleMedium),
          for (final line in page.columns[key]!)
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    for (final (i, word) in line.indexed)
                      InkWell(
                        onTap: () => unawaited(
                          dafWord(
                            context,
                            daf,
                            word,
                            before: line.take(i).join(' '),
                            after: line.skip(i + 1).join(' '),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
                          child: Text(
                            word,
                            textDirection: TextDirection.rtl,
                            style: TextStyle(fontSize: key == 'main' ? 22 : 18),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, size) {
        final keys = order.where(page.columns.containsKey);
        if (size.maxWidth < 760) {
          return Column(
            children: [
              for (final k in ['main', 'inner', 'outer'])
                if (keys.contains(k)) column(k),
            ],
          );
        }
        return Row(
          textDirection: TextDirection.ltr,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            for (final key in keys) Expanded(flex: key == 'main' ? 4 : 3, child: column(key)),
          ],
        );
      },
    );
  }
}
