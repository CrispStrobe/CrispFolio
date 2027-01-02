import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../words/words.dart';

enum Reciter {
  alafasy('Mishary Alafasy', 'Alafasy_128kbps'),
  husary('Mahmoud Khalil Al-Husary', 'Husary_128kbps');

  const Reciter(this.name, this.folder);
  final String name, folder;

  Uri audio(String ref) {
    final parts = ref.split('.');
    final sura = int.tryParse(parts.first);
    final ayah = int.tryParse(parts.last);
    if (parts.length != 2 ||
        sura == null ||
        sura < 1 ||
        sura > suras.length ||
        ayah == null ||
        ayah < 1 ||
        ayah > suras[sura - 1].verses) {
      throw ArgumentError.value(ref);
    }
    String pad(int n) => n.toString().padLeft(3, '0');
    return Uri.https('everyayah.com', '/data/$folder/${pad(sura)}${pad(ayah)}.mp3');
  }
}

/// One recording per verse. A translation follows the same Hafs reference.
/// Never advance from the last verse into another sura without a new play action.
int? nextRecitation(Pack pack, int at, {required bool repeat}) {
  if (repeat) return at;
  if (at + 1 >= pack.passageCount) return null;
  final parts = pack.refs[at].split('.');
  if (pack.refs[at + 1] != '${parts.first}.${int.parse(parts.last) + 1}') return null;
  return at + 1;
}

class QuranAudio extends StatefulWidget {
  const QuranAudio({
    super.key,
    required this.pack,
    required this.current,
    required this.onVerse,
    required this.close,
  });
  final Pack pack;
  final ValueListenable<int> current;
  final ValueChanged<int> onVerse;
  final VoidCallback close;
  @override
  State<QuranAudio> createState() => _QuranAudioState();
}

class _QuranAudioState extends State<QuranAudio> {
  AudioPlayer? player;
  StreamSubscription<void>? completion;
  int? playing;
  bool repeat = false, failed = false;
  double speed = 1;
  Reciter reciter = Reciter.alafasy;

  @override
  void initState() {
    super.initState();
    widget.current.addListener(_moved);
  }

  void _moved() {
    if (playing != null && widget.current.value != playing) _stop();
  }

  void _stop() {
    playing = null;
    final old = player;
    player = null;
    unawaited(completion?.cancel());
    completion = null;
    if (old != null) unawaited(old.dispose());
  }

  @override
  void dispose() {
    widget.current.removeListener(_moved);
    _stop();
    super.dispose();
  }

  Future<void> _play(int at) async {
    _stop();
    final device = player = AudioPlayer();
    setState(() {
      playing = at;
      failed = false;
    });
    widget.onVerse(at);
    completion = device.onPlayerComplete.listen((_) {
      if (!mounted || player != device) return;
      final next = nextRecitation(widget.pack, at, repeat: repeat);
      if (next == null) {
        setState(_stop);
      } else {
        unawaited(_play(next));
      }
    });
    try {
      await device.play(UrlSource(reciter.audio(widget.pack.refs[at]).toString()));
      if (player == device && speed != 1) await device.setPlaybackRate(speed);
    } catch (_) {
      if (mounted && player == device) {
        setState(() {
          _stop();
          failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: widget.current,
    builder: (context, at, _) => Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (failed) Text(tr('Playback failed')),
          Row(
            children: [
              IconButton(
                tooltip: playing == null ? tr('Play ayah') : tr('Stop'),
                icon: Icon(playing == null ? Icons.play_arrow : Icons.stop),
                onPressed: () => playing == null ? unawaited(_play(at)) : setState(_stop),
              ),
              Expanded(
                child: PopupMenuButton<Reciter>(
                  tooltip: tr('Reciter'),
                  initialValue: reciter,
                  onSelected: (r) => setState(() {
                    _stop();
                    reciter = r;
                  }),
                  itemBuilder: (_) => [
                    for (final r in Reciter.values) PopupMenuItem(value: r, child: Text(r.name)),
                  ],
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.pack.refs[at].replaceAll('.', ':')} · ${reciter.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text('EveryAyah.com', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
              PopupMenuButton<double>(
                tooltip: tr('Playback speed'),
                initialValue: speed,
                onSelected: (rate) async {
                  setState(() => speed = rate);
                  final device = player;
                  try {
                    await device?.setPlaybackRate(rate);
                  } catch (_) {
                    if (mounted && player == device) {
                      setState(() {
                        _stop();
                        failed = true;
                      });
                    }
                  }
                },
                itemBuilder: (_) => [
                  for (final rate in [0.75, 1.0, 1.25, 1.5])
                    PopupMenuItem(value: rate, child: Text('$rate×')),
                ],
                child: Padding(padding: const EdgeInsets.all(10), child: Text('$speed×')),
              ),
              IconButton(
                tooltip: tr('Repeat ayah'),
                isSelected: repeat,
                icon: const Icon(Icons.repeat_one),
                onPressed: () => setState(() => repeat = !repeat),
              ),
              IconButton(
                tooltip: tr('Close'),
                icon: const Icon(Icons.close),
                onPressed: widget.close,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
