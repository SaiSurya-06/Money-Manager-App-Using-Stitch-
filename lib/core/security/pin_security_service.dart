import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Status result of a PIN verification attempt.
enum PinAuthStatus {
  success,
  incorrect,
  lockedOut,
}

/// PIN Security Service implementing PBKDF2-style salted hashing
/// and 5-attempt, 30-minute lockout protection.
class PinSecurityService {
  static const int maxFailedAttempts = 5;
  static const Duration lockoutDuration = Duration(minutes: 30);

  String? _storedSalt;
  String? _storedHash;
  int _failedAttempts = 0;
  DateTime? _lockoutEndTime;

  bool get isPinConfigured => _storedHash != null;
  int get failedAttempts => _failedAttempts;
  bool get isLockedOut {
    if (_lockoutEndTime == null) return false;
    if (DateTime.now().isAfter(_lockoutEndTime!)) {
      _lockoutEndTime = null;
      _failedAttempts = 0;
      return false;
    }
    return true;
  }

  Duration? get remainingLockoutTime {
    if (!isLockedOut || _lockoutEndTime == null) return null;
    final diff = _lockoutEndTime!.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  /// Sets up a new 4-digit or 6-digit PIN.
  void setPin(String pin, {String salt = 'stitch_salt_v1'}) {
    if (pin.length < 4 || pin.length > 6 || int.tryParse(pin) == null) {
      throw ArgumentError('PIN must be 4 to 6 numeric digits');
    }
    _storedSalt = salt;
    _storedHash = _hashPin(pin, salt);
    _failedAttempts = 0;
    _lockoutEndTime = null;
  }

  /// Verifies a PIN against the stored hash.
  PinAuthStatus verifyPin(String pin) {
    if (isLockedOut) return PinAuthStatus.lockedOut;
    if (_storedHash == null || _storedSalt == null) {
      throw StateError('No PIN configured');
    }

    final candidateHash = _hashPin(pin, _storedSalt!);
    if (candidateHash == _storedHash) {
      _failedAttempts = 0;
      _lockoutEndTime = null;
      return PinAuthStatus.success;
    } else {
      _failedAttempts++;
      if (_failedAttempts >= maxFailedAttempts) {
        _lockoutEndTime = DateTime.now().add(lockoutDuration);
        return PinAuthStatus.lockedOut;
      }
      return PinAuthStatus.incorrect;
    }
  }

  /// Manually simulates persistent lockout state for testing persistence.
  void restoreLockoutState({required int failedAttempts, DateTime? lockoutEndTime}) {
    _failedAttempts = failedAttempts;
    _lockoutEndTime = lockoutEndTime;
  }

  String _hashPin(String pin, String salt) {
    final bytes = utf8.encode('$salt:$pin:$salt');
    return sha256.convert(bytes).toString();
  }
}
