import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_selector/file_selector.dart' show openFiles;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:folio_core/folio_core.dart';
import 'package:material_ui/material_ui.dart';

import '../data/quran_recording.dart';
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

typedef RecitationRange = ({int start, int end});

/// Only loop contiguous intervals within one sura. A selection made by Go to
/// may span multiple chapters, in which case that loop option stays hidden.
bool canLoop(Pack pack, RecitationRange span) {
  if (span.start < 0 || span.end >= pack.passageCount || span.start > span.end) return false;
  final first = ayahSpan(pack.refs[span.start]);
  if (first == null || first.first != first.last) return false;
  for (var p = span.start; p <= span.end; p++) {
    if (pack.refs[p] != '${first.sura}.${first.first + p - span.start}') return false;
  }
  return true;
}

/// One recording per verse. A translation follows the same Hafs reference.
/// Never advance from the last verse into another sura without a new play action.
int? nextRecitation(Pack pack, int at, {required bool repeat, RecitationRange? loop}) {
  if (at < 0 || at >= pack.passageCount) return null;
  if (loop != null) {
    if (!canLoop(pack, loop) || at < loop.start || at > loop.end) return null;
    return at == loop.end ? loop.start : at + 1;
  }
  if (repeat) return at;
  if (at + 1 >= pack.passageCount) return null;
  return canLoop(pack, (start: at, end: at + 1)) ? at + 1 : null;
}

enum _LoopMode { off, ayah, sura, selection }

class QuranAudio extends StatefulWidget {
  const QuranAudio({
    super.key,
    required this.pack,
    required this.current,
    required this.onVerse,
    required this.close,
    this.selection,
    this.offlineOnly = false,
    this.word,
  });
  final Pack pack;
  final ValueListenable<int> current;
  final ValueChanged<int> onVerse;
  final VoidCallback close;
  final RecitationRange? selection;
  final bool offlineOnly;
  final ValueNotifier<int?>? word;
  @override
  State<QuranAudio> createState() => _QuranAudioState();
}

class _QuranAudioState extends State<QuranAudio> {
  AudioPlayer? player;
  StreamSubscription<void>? completion;
  StreamSubscription<Duration>? positions;
  QuranRecording? recording;
  RecitationRange? loop;
  int? playing;
  bool repeat = false, failed = false, paused = false;
  double speed = 1;
  Reciter reciter = Reciter.alafasy;

  @override
  void initState() {
    super.initState();
    widget.current.addListener(_moved);
  }

  @override
  void didUpdateWidget(QuranAudio oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.current != widget.current) {
      oldWidget.current.removeListener(_moved);
      widget.current.addListener(_moved);
    }
    if (oldWidget.pack != widget.pack || oldWidget.current != widget.current) {
      _stop(clear: false);
      // A replacement edition can arrive while rows are rebuilding.
      // Clear any token from the previous pack after that frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && playing == null) widget.word?.value = null;
      });
      loop = null;
      recording = null;
    } else if (widget.offlineOnly && recording == null) {
      _stop(clear: false);
      loop = null;
    }
  }

  void _moved() {
    final at = widget.current.value;
    if (playing != null && at != playing) _stop();
    if (loop case final span? when at < span.start || at > span.end) loop = null;
  }

  void _stop({bool clear = true}) {
    unawaited(positions?.cancel());
    positions = null;
    if (clear) widget.word?.value = null;
    paused = false;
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
    _stop(clear: false);
    super.dispose();
  }

  Future<void> _loadRecording() async {
    final pack = widget.pack;
    try {
      final files = await openFiles();
      if (!mounted || files.isEmpty || widget.pack != pack) return;
      if (files.length != 2) throw const FormatException();
      final audio = files.singleWhere((f) => f.name.toLowerCase().endsWith('.mp3'));
      final json = files.singleWhere((f) => f.name.toLowerCase().endsWith('.json'));
      if (await audio.length() > QuranRecording.audioLimit ||
          await json.length() > QuranRecording.jsonLimit) {
        throw const FormatException();
      }
      final clip = QuranRecording.verify(pack, await audio.readAsBytes(), await json.readAsBytes());
      if (!mounted || widget.pack != pack) return;
      setState(() {
        _stop();
        failed = false;
        loop = null;
        recording = clip;
      });
      widget.onVerse(clip.passage);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr('Choose an ayah MP3 and its matching word timings JSON for this Arabic edition.'),
            ),
          ),
        );
      }
    }
  }

  Future<void> _play(int at) async {
    final clip = recording;
    if (clip == null && widget.offlineOnly) return;
    if (clip != null) at = clip.passage;
    _stop();
    final device = player = AudioPlayer();
    setState(() {
      playing = at;
      failed = false;
    });
    widget.onVerse(at);
    completion = device.onPlayerComplete.listen((_) {
      if (!mounted || player != device) return;
      final next = clip != null && !repeat
          ? null
          : nextRecitation(widget.pack, at, repeat: repeat, loop: loop);
      if (next == null) {
        setState(_stop);
      } else {
        unawaited(_play(next));
      }
    });
    try {
      if (clip == null) {
        await device.play(UrlSource(reciter.audio(widget.pack.refs[at]).toString()));
      } else {
        positions = device.onPositionChanged.listen((time) {
          if (mounted && player == device) widget.word?.value = clip.tokenAt(time);
        });
        await device.play(BytesSource(clip.audio, mimeType: 'audio/mpeg'));
      }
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

  Future<void> _pause() async {
    final device = player;
    if (device == null) return;
    final resume = paused;
    try {
      if (resume) {
        await device.resume();
      } else {
        await device.pause();
      }
      if (mounted && device == player) setState(() => paused = !resume);
    } catch (_) {
      if (mounted && device == player) {
        setState(() {
          _stop();
          failed = true;
        });
      }
    }
  }

  Widget _repeat(int at) {
    final s = suraOf(widget.pack, at);
    final first = widget.pack.find('${s.number}.1').firstOrNull;
    final last = widget.pack.find('${s.number}.${s.verses}').firstOrNull;
    final range = widget.selection;
    final sura = first != null && last != null ? (start: first, end: last) : null;
    return PopupMenuButton<_LoopMode>(
      tooltip: tr('Repeat'),
      icon: Icon(
        repeat ? Icons.repeat_one : Icons.repeat,
        color: repeat || loop != null ? Theme.of(context).colorScheme.primary : null,
      ),
      onSelected: (mode) {
        final span = switch (mode) {
          _LoopMode.sura => sura,
          _LoopMode.selection => range,
          _ => null,
        };
        setState(() {
          repeat = mode == _LoopMode.ayah;
          loop = span;
        });
        if (span != null && (at < span.start || at > span.end)) {
          _stop();
          widget.onVerse(span.start);
        }
      },
      itemBuilder: (_) => [
        CheckedPopupMenuItem(
          value: _LoopMode.off,
          checked: !repeat && loop == null,
          child: Text(tr('No repeat')),
        ),
        CheckedPopupMenuItem(
          value: _LoopMode.ayah,
          checked: repeat,
          child: Text(tr('Repeat ayah')),
        ),
        if (recording == null && sura != null && canLoop(widget.pack, sura))
          CheckedPopupMenuItem(
            value: _LoopMode.sura,
            checked: loop == sura,
            child: Text(tr('Repeat sura')),
          ),
        if (recording == null &&
            range != null &&
            range.start < range.end &&
            canLoop(widget.pack, range) &&
            range != sura)
          CheckedPopupMenuItem(
            value: _LoopMode.selection,
            checked: loop == range,
            child: Text(tr('Repeat selection')),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: widget.current,
    builder: (context, at, _) => Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loop case final span?)
            Text('${tr('Repeat')} · ${widget.pack.refs[span.start]}–${widget.pack.refs[span.end]}'),
          if (failed) Text(tr('Playback failed')),
          if (widget.offlineOnly && recording == null)
            Row(
              children: [
                Expanded(
                  child: widget.pack.info.language == 'ar'
                      ? TextButton.icon(
                          icon: const Icon(Icons.file_open_outlined),
                          label: Text(tr('Open ayah MP3 and timings JSON')),
                          onPressed: _loadRecording,
                        )
                      : Text(tr('Offline-only mode is enabled')),
                ),
                IconButton(
                  tooltip: tr('Close'),
                  icon: const Icon(Icons.close),
                  onPressed: widget.close,
                ),
              ],
            )
          else
            Row(
              children: [
                IconButton(
                  tooltip: playing == null ? tr('Play ayah') : tr('Stop'),
                  icon: Icon(playing == null ? Icons.play_arrow : Icons.stop),
                  onPressed: () => playing == null ? unawaited(_play(at)) : setState(_stop),
                ),
                if (playing != null)
                  IconButton(
                    tooltip: paused ? tr('Resume playback') : tr('Pause'),
                    icon: Icon(paused ? Icons.play_arrow : Icons.pause),
                    onPressed: _pause,
                  ),
                Expanded(
                  child: PopupMenuButton<String>(
                    tooltip: tr('Reciter'),
                    initialValue: recording == null ? reciter.folder : 'local',
                    onSelected: (id) {
                      if (id == 'local') {
                        unawaited(_loadRecording());
                      } else {
                        setState(() {
                          _stop();
                          failed = false;
                          recording = null;
                          reciter = Reciter.values.singleWhere((r) => r.folder == id);
                        });
                      }
                    },
                    itemBuilder: (_) => [
                      if (!widget.offlineOnly)
                        for (final r in Reciter.values)
                          PopupMenuItem(value: r.folder, child: Text(r.name)),
                      if (widget.pack.info.language == 'ar')
                        PopupMenuItem(
                          value: 'local',
                          child: Text(tr('Open ayah MP3 and timings JSON')),
                        ),
                    ],
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.pack.refs[recording?.passage ?? at].replaceAll('.', ':')} · ${recording?.manifest.narrator ?? reciter.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          recording?.manifest.credit ?? 'EveryAyah.com',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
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
                _repeat(at),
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
