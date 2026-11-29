import 'dart:math';
import 'dart:typed_data';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:money_manager/core/database/database_exceptions.dart';

/// Abstraction for platform-backed secure storage.
abstract class SecureStorageAdapter {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Production adapter backed by Android Keystore / iOS Keychain via [FlutterSecureStorage].
class FlutterSecureStorageAdapter implements SecureStorageAdapter {
  final FlutterSecureStorage _storage;

  FlutterSecureStorageAdapter([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Manages the 256-bit SQLCipher database encryption key independently from the user's PIN.
///
/// Key Loss Protection:
/// If [databaseFileExists] is true and no key exists in secure storage,
/// throws [DatabaseKeyMissingException] rather than generating a replacement key
/// that would silently overwrite or corrupt existing financial data.
class DatabaseKeyService {
  static const String _dbKeyStorageKey = 'mm_v2_sqlcipher_master_key_v1';
  final SecureStorageAdapter _storage;

  DatabaseKeyService(this._storage);

  /// Retrieves the existing 256-bit hex key or generates a new one on first install.
  Future<String> getOrCreateDatabaseKey({required bool databaseFileExists}) async {
    final existing = await _storage.read(_dbKeyStorageKey);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    if (databaseFileExists) {
      throw const DatabaseKeyMissingException(
        'Encrypted database exists on disk, but its master key is missing from secure storage. '
        'Refusing to overwrite financial data.',
      );
    }

    final newKey = _generate256BitHexKey();
    await _storage.write(_dbKeyStorageKey, newKey);
    return newKey;
  }

  /// Generates a cryptographically secure 32-byte (256-bit) random key as 64 hex chars.
  static String _generate256BitHexKey() {
    final random = Random.secure();
    final bytes = Uint8List(32);
    for (var i = 0; i < bytes.length; i++) {
      bytes[i] = random.nextInt(256);
    }
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}
