import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'secrets.dart';

SecretStore? openSecretStore() => SecureSecretStore();

/// Stores secrets in the OS key store (Keychain on iOS/macOS, Keystore on
/// Android, Credential Manager on Windows, libsecret on Linux).
class SecureSecretStore implements SecretStore {
  SecureSecretStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          // The other keychain of macOS needs an entitlement with a provisioning
          // profile, and refuses everything without it.
          const FlutterSecureStorage(mOptions: MacOsOptions(usesDataProtectionKeychain: false));

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) => _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}
