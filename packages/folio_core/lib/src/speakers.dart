import 'pack.dart';

/// The layer that says whose words a passage has: at the words that name them, and empty
/// everywhere else. `speaker:Origen θεός` finds the extracts from Origen with this word.
const speakerLayer = 'speaker';

/// Whose words the [passage] has, as the text itself says: nobody if it names no one, and
/// two if it is ascribed to both.
Set<String> speakersOf(Pack pack, int passage) {
  final names = pack.layer(speakerLayer);
  if (names == null) return const {};
  return {
    for (var t = pack.start(passage); t < pack.end(passage); t++)
      if (names.value(t) case final name when name.isNotEmpty) name,
  };
}

/// Everybody whose words are in the text, and in how many passages: the most frequent first.
Map<String, int> speakersIn(Pack pack) {
  if (!pack.layerNames.contains(speakerLayer)) return const {};
  final found = <String, int>{};
  for (var p = 0; p < pack.passageCount; p++) {
    for (final name in speakersOf(pack, p)) {
      found.update(name, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  return Map.fromEntries(found.entries.toList()..sort((a, b) => b.value - a.value));
}

/// The query [source] limited to the words of [speaker], or of anybody if that is null.
String withSpeaker(String source, String? speaker) => [
  source.replaceAll(_speaker, ' ').trim().replaceAll(RegExp(' {2,}'), ' '),
  if (speaker != null) '$speakerLayer:${speaker.contains(' ') ? '"$speaker"' : speaker}',
].where((s) => s.isNotEmpty).join(' ');

/// The speaker to whose words the query [source] is limited.
String? speakerIn(String source) {
  final found = _speaker.firstMatch(source);
  return found == null ? null : found[2] ?? found[3];
}

final _speaker = RegExp('(^|\\s)$speakerLayer:(?:"([^"]*)"|(\\S+))');
