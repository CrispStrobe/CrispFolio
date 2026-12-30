import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/learning_voice.dart';
import '../data/read_aloud.dart';
import '../words/words.dart';

class ReadAloud extends StatefulWidget {
  const ReadAloud(this.columns, {super.key});
  final List<(Pack, int)> columns;

  @override
  State<ReadAloud> createState() => _ReadAloudState();
}

class _ReadAloudState extends State<ReadAloud> {
  int column = 0;
  bool running = false, extend = false;
  String? voice;
  String status = '';
  int ticket = 0;
  List<(String, String)> voices = [];
  bool loading = true;
  (Pack, int) get selected => widget.columns[column];
  String get language => selected.$1.info.language.split('-').first.toLowerCase();

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final current = ++ticket;
    final options = await localLearningVoices(language);
    if (!mounted || current != ticket) return;
    setState(() {
      voices = [
        ...options,
        if (kIsWeb && language == 'en') ('folio:kokoro', 'CrispASR · Kokoro · Heart · 160 MB'),
        if (kIsWeb && language == 'de') ('folio:kokoro', 'CrispASR · Kokoro · Eva · 226 MB'),
      ];
      voice = voices.firstOrNull?.$1;
      loading = false;
    });
  }

  void stop() {
    ++ticket;
    stopReading();
    setState(() {
      running = false;
      status = '';
    });
  }

  @override
  void dispose() {
    ++ticket;
    if (running) stopReading();
    super.dispose();
  }

  Future<void> play() async {
    final current = ++ticket;
    final (pack, start) = selected;
    final end = extend ? readingLimit(pack.passageCount, (i) => pack.refs[i], start) : start + 1;
    final text = [for (var p = start; p < end; p++) pack.passageText(p)].join('\n').trim();
    setState(() {
      running = true;
      status = '';
    });
    var ok = false;
    try {
      ok =
          text.isNotEmpty &&
          await readText(language, voice!, text, (s) {
            if (mounted && ticket == current) setState(() => status = s);
          });
    } catch (_) {
      stopReading();
    }
    if (mounted && current == ticket) {
      setState(() {
        running = false;
        status = ok ? '' : tr('Playback failed');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final (pack, start) = selected;
    final last = readingLimit(pack.passageCount, (i) => pack.refs[i], start) - 1;
    return AlertDialog(
      title: Text(tr('Read aloud')),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButton<int>(
                value: column,
                isExpanded: true,
                items: [
                  for (final (i, (book, _)) in widget.columns.indexed)
                    DropdownMenuItem(
                      value: i,
                      child: Text(book.info.shownTitle, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: running
                    ? null
                    : (i) {
                        if (i == null) return;
                        setState(() {
                          column = i;
                          extend = false;
                          status = '';
                          voice = null;
                          loading = true;
                        });
                        load();
                      },
              ),
              if (last > start)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${pack.refs[start]} – ${pack.refs[last]}'),
                  value: extend,
                  onChanged: running ? null : (v) => setState(() => extend = v ?? false),
                )
              else
                Text(pack.refs[start]),
              Text(pack.passageText(start), maxLines: 2, overflow: TextOverflow.ellipsis),
              if (loading)
                const LinearProgressIndicator()
              else if (voices.isEmpty)
                Text(tr('No local voice for {0}', [language]))
              else
                DropdownButton<String>(
                  value: voice,
                  isExpanded: true,
                  items: [
                    for (final (id, label) in voices)
                      DropdownMenuItem(
                        value: id,
                        child: Text(label, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: running
                      ? null
                      : (id) => setState(() {
                          voice = id;
                          status = '';
                        }),
                ),
              if (status.isNotEmpty) Text(status),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Close'))),
        FilledButton.icon(
          onPressed: running
              ? stop
              : voice == null
              ? null
              : play,
          icon: Icon(running ? Icons.stop : Icons.play_arrow),
          label: Text(running ? tr('Stop') : tr('Read aloud')),
        ),
      ],
    );
  }
}
