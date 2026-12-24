import 'secrets_io.dart' if (dart.library.js_interop) 'secrets_web.dart' as platform;

/// Small key-value store for sensitive values such as service API keys.
///
/// [write] and [delete] throw if the platform refuses, as Linux does without a
/// keyring. Whoever stores a value has to know that it is not kept.
///
/// Backed by platform secure storage on iOS, Android, macOS, Windows, and
/// Linux; null on web where browser storage is used instead.
abstract interface class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Opens platform secure storage when available on the current platform.
SecretStore? openSecretStore() => platform.openSecretStore();

/// In-memory [SecretStore] for tests.
class MemorySecretStore implements SecretStore {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}
