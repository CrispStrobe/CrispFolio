import 'pack.dart';
import 'usage_rights.dart';

/// Provider-qualified identity avoids accidentally switching translations when
/// an upstream uses the same edition ID. No network provider is implicit.
class ProviderEdition {
  const ProviderEdition(this.provider, this.edition);
  final String provider;
  final PackInfo edition;
}

class PassageResult {
  const PassageResult(this.edition, this.passages, this.usage);
  final ProviderEdition edition;
  final List<({String reference, String text})> passages;
  final UsageReport usage;

  /// A result covers only the edition's actual rows, not every canonical verse
  /// between its endpoints. No guessed or borrowed rows are inserted.
  Map<String, Object?> toJson() => {
    'provider': edition.provider,
    'edition': edition.edition.toJson(),
    'coverage': 'edition-local',
    'passages': [
      for (final p in passages) {'ref': p.reference, 'text': p.text},
    ],
    'usage': usage.toJson(),
  };
}

abstract interface class PassageProvider {
  String get id;
  Future<List<ProviderEdition>> editions();
  Future<UsageReport> usage(String edition);
  Future<PassageResult> passage(String edition, String first, {String? last});
}

/// Installed packs are a provider. Exact endpoints and bounded ranges avoid
/// silent truncation, cross-edition substitution and unrequested bulk reads.
class LocalPassageProvider implements PassageProvider {
  LocalPassageProvider({required this.list, required this.open, this.maxPassages = 500}) {
    if (maxPassages <= 0) throw ArgumentError.value(maxPassages);
  }
  final List<PackInfo> Function() list;
  final Future<Pack> Function(String) open;
  final int maxPassages;

  @override
  String get id => 'local';

  @override
  Future<List<ProviderEdition>> editions() async => [
    for (final info in list()) ProviderEdition(id, info),
  ];

  PackInfo _info(String edition) =>
      list().where((p) => p.id == edition).firstOrNull ??
      (throw ArgumentError.value(edition, 'edition', 'Not installed'));

  @override
  Future<UsageReport> usage(String edition) async => UsageReport(_info(edition));

  @override
  Future<PassageResult> passage(String edition, String first, {String? last}) async {
    _info(edition);
    final pack = await open(edition);
    if (pack.info.id != edition) throw StateError('Provider returned a different edition');
    int exact(String ref) {
      final match = pack.find(ref).where((p) => pack.refs[p] == ref).firstOrNull;
      if (match == null) throw ArgumentError.value(ref, 'reference', 'Not present in edition');
      return match;
    }

    final start = exact(first), end = exact(last ?? first);
    if (end < start || end - start + 1 > maxPassages) {
      throw RangeError('Reversed or oversized passage range');
    }
    return PassageResult(
      ProviderEdition(id, pack.info),
      List.unmodifiable([
        for (var p = start; p <= end; p++) (reference: pack.refs[p], text: pack.passageText(p)),
      ]),
      UsageReport(pack.info),
    );
  }
}
