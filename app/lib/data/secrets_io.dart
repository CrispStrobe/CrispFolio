import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'secrets.dart';

SecretStore? openSecretStore() => SecureSecretStore();

/// Stores secrets in the OS key store (Keychain on iOS/macOS, Keystore on
/// Android, Credential Manager on Windows, libsecret on Linux).
class SecureSecretStore implements SecretStore {
  SecureSecretStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final _fallback = <String, String>{};

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key) ?? _fallback[key];
    } on MissingPluginException {
      return _fallback[key];
    } on PlatformException {
      return _fallback[key];
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
      _fallback.remove(key);
    } on MissingPluginException {
      _fallback[key] = value;
    } on PlatformException {
      _fallback[key] = value;
    }
  }

  @override
  Future<void> delete(String key) async {
    _fallback.remove(key);
    try {
      await _storage.delete(key: key);
    } on MissingPluginException {
      // Nothing stored in platform key store.
    } on PlatformException {
      // Keyring unavailable on this host.
    }
  }
}
