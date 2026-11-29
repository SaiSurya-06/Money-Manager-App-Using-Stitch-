import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:money_manager/core/database/database_service.dart';

/// Status result of a PIN verification attempt.
enum PinAuthStatus {
  success,
  incorrect,
  lockedOut,
}

/// Persistent storage contract for PIN verifier and lockout metadata.
abstract class SecurityMetadataStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// In-memory store for isolated unit tests.
class InMemorySecurityMetadataStore implements SecurityMetadataStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async => _data[key] = value;
}

/// SQLite-backed store persisting security metadata in `app_settings`.
class SqliteSecurityMetadataStore implements SecurityMetadataStore {
  final AppDatabaseService _db;
  SqliteSecurityMetadataStore(this._db);

  @override
  Future<String?> read(String key) async {
    final rows = await _db.rawQuery(
      'SELECT value FROM app_settings WHERE key = ? LIMIT 1',
      [key],
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  @override
  Future<void> write(String key, String value) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await _db.rawInsert(
      '''
      INSERT INTO app_settings (key, value, updated_at)
      VALUES (?, ?, ?)
      ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at
      ''',
      [key, value, now],
    );
  }
}

/// PIN Security Service implementing RFC 2898 PBKDF2-HMAC-SHA256
/// with unique random 32-byte salts, constant-time comparison,
/// and persistent 5-attempt / 30-minute lockout protection.
class PinSecurityService {
  static const int maxFailedAttempts = 5;
  static const Duration lockoutDuration = Duration(minutes: 30);
  static const int defaultIterations = 100000;

  static const String _keyVerifier = 'sec_pin_verifier';
  static const String _keyFailedAttempts = 'sec_pin_failed_attempts';
  static const String _keyLockoutEndMs = 'sec_pin_lockout_end_ms';

  final SecurityMetadataStore _store;
  final DateTime Function() _clock;
  final int iterations;

  String? _storedVerifier;
  int _failedAttempts = 0;
  DateTime? _lockoutEndTime;

  PinSecurityService({
    SecurityMetadataStore? store,
    DateTime Function()? clock,
    this.iterations = defaultIterations,
  })  : _store = store ?? InMemorySecurityMetadataStore(),
        _clock = clock ?? DateTime.now;

  bool get isPinConfigured => _storedVerifier != null;
  int get failedAttempts => _failedAttempts;

  bool get isLockedOut {
    if (_lockoutEndTime == null) return false;
    if (_clock().isAfter(_lockoutEndTime!)) {
      _lockoutEndTime = null;
      _failedAttempts = 0;
      return false;
    }
    return true;
  }

  Duration? get remainingLockoutTime {
    if (!isLockedOut || _lockoutEndTime == null) return null;
    final diff = _lockoutEndTime!.difference(_clock());
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Loads persisted verifier and lockout state from storage (call on app startup).
  Future<void> loadPersistedState() async {
    _storedVerifier = await _store.read(_keyVerifier);
    final attemptsStr = await _store.read(_keyFailedAttempts);
    _failedAttempts = attemptsStr != null ? (int.tryParse(attemptsStr) ?? 0) : 0;

    final lockoutMsStr = await _store.read(_keyLockoutEndMs);
    if (lockoutMsStr != null && lockoutMsStr.isNotEmpty) {
      final ms = int.tryParse(lockoutMsStr);
      if (ms != null) {
        _lockoutEndTime = DateTime.fromMillisecondsSinceEpoch(ms);
        if (_clock().isAfter(_lockoutEndTime!)) {
          _lockoutEndTime = null;
          _failedAttempts = 0;
          await _persistLockoutState();
        }
      }
    }
  }

  /// Sets up a new 4-digit or 6-digit PIN with a unique 32-byte random salt.
  Future<void> setPinAsync(String pin) async {
    setPin(pin);
    await _store.write(_keyVerifier, _storedVerifier!);
    await _persistLockoutState();
  }

  /// Synchronous variant for in-memory/stateful callers.
  void setPin(String pin, {String? customSaltHex}) {
    if (pin.length < 4 || pin.length > 6 || int.tryParse(pin) == null) {
      throw ArgumentError('PIN must be 4 to 6 numeric digits');
    }
    final saltBytes = customSaltHex != null
        ? _hexToBytes(customSaltHex)
        : _generateRandomSalt(32);
    final derived = _pbkdf2HmacSha256(
      utf8.encode(pin),
      saltBytes,
      iterations,
      32,
    );
    _storedVerifier =
        'pbkdf2_sha256\$$iterations\$${_bytesToHex(saltBytes)}\$${_bytesToHex(derived)}';
    _failedAttempts = 0;
    _lockoutEndTime = null;
  }

  /// Verifies a PIN and persists lockout state on failure.
  Future<PinAuthStatus> verifyPinAsync(String pin) async {
    final status = verifyPin(pin);
    await _persistLockoutState();
    return status;
  }

  /// Verifies a PIN against the stored PBKDF2-HMAC-SHA256 verifier.
  PinAuthStatus verifyPin(String pin) {
    if (isLockedOut) return PinAuthStatus.lockedOut;
    if (_storedVerifier == null) {
      throw StateError('No PIN configured');
    }

    final parts = _storedVerifier!.split('\$');
    if (parts.length != 4 || parts[0] != 'pbkdf2_sha256') {
      throw const FormatException('Unsupported PIN verifier format');
    }

    final iter = int.parse(parts[1]);
    final saltBytes = _hexToBytes(parts[2]);
    final expectedHash = _hexToBytes(parts[3]);

    final candidateHash = _pbkdf2HmacSha256(
      utf8.encode(pin),
      saltBytes,
      iter,
      expectedHash.length,
    );

    if (_constantTimeEquals(candidateHash, expectedHash)) {
      _failedAttempts = 0;
      _lockoutEndTime = null;
      return PinAuthStatus.success;
    } else {
      _failedAttempts++;
      if (_failedAttempts >= maxFailedAttempts) {
        _lockoutEndTime = _clock().add(lockoutDuration);
        return PinAuthStatus.lockedOut;
      }
      return PinAuthStatus.incorrect;
    }
  }

  /// Restores lockout state (for testing restart persistence).
  void restoreLockoutState({required int failedAttempts, DateTime? lockoutEndTime}) {
    _failedAttempts = failedAttempts;
    _lockoutEndTime = lockoutEndTime;
  }

  Future<void> _persistLockoutState() async {
    await _store.write(_keyFailedAttempts, _failedAttempts.toString());
    await _store.write(
      _keyLockoutEndMs,
      _lockoutEndTime?.millisecondsSinceEpoch.toString() ?? '',
    );
  }

  /// RFC 2898 PBKDF2-HMAC-SHA256 key derivation.
  static Uint8List _pbkdf2HmacSha256(
    List<int> password,
    Uint8List salt,
    int iterations,
    int keyLength,
  ) {
    final hmac = Hmac(sha256, password);
    const hashLen = 32;
    final numBlocks = (keyLength + hashLen - 1) ~/ hashLen;
    final result = BytesBuilder();

    for (var blockIndex = 1; blockIndex <= numBlocks; blockIndex++) {
      final blockInput = Uint8List(salt.length + 4)
        ..setRange(0, salt.length, salt)
        ..[salt.length] = (blockIndex >> 24) & 0xff
        ..[salt.length + 1] = (blockIndex >> 16) & 0xff
        ..[salt.length + 2] = (blockIndex >> 8) & 0xff
        ..[salt.length + 3] = blockIndex & 0xff;

      var u = Uint8List.fromList(hmac.convert(blockInput).bytes);
      final t = Uint8List.fromList(u);

      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < hashLen; j++) {
          t[j] ^= u[j];
        }
      }
      result.add(t);
    }

    return Uint8List.fromList(result.toBytes().sublist(0, keyLength));
  }

  static Uint8List _generateRandomSalt(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => random.nextInt(256)),
    );
  }

  static bool _constantTimeEquals(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static String _bytesToHex(Uint8List bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  static Uint8List _hexToBytes(String hex) {
    final result = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < result.length; i++) {
      result[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return result;
  }
}
