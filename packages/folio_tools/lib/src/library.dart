import 'package:folio_core/folio_core.dart';

/// The packs a user has. The app, the command line and the web each provide
/// their own storage behind this interface.
abstract interface class Library {
  List<PackInfo> get packs;
  Future<Pack> open(String id);
}

/// A library of packs already in memory.
class MemoryLibrary implements Library {
  MemoryLibrary(Iterable<Pack> packs) : _packs = {for (final p in packs) p.info.id: p};

  final Map<String, Pack> _packs;

  @override
  List<PackInfo> get packs => [for (final p in _packs.values) p.info];

  @override
  Future<Pack> open(String id) async => _packs[id] ?? (throw UserError('No text "$id"'));
}

/// A mistake in the request, worded for the person who made it.
class UserError implements Exception {
  UserError(this.message);

  final String message;

  @override
  String toString() => message;
}
