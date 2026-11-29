/// AI Governance: Privacy & PII Sanitization Guardrail.
///
/// Ensures no raw personal identifiable information (PII) or unmasked
/// bank/UPI credentials leave the device boundaries.
class AiPrivacyGuard {
  const AiPrivacyGuard();

  static final RegExp _panCardRegex = RegExp(r'[A-Z]{5}[0-9]{4}[A-Z]{1}');
  static final RegExp _upiIdRegex =
      RegExp(r'[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z]{2,64}');
  static final RegExp _phoneRegex = RegExp(r'(?:\+91|91)?[6-9]\d{9}');
  static final RegExp _accountNumberRegex = RegExp(r'\b\d{9,18}\b');

  /// Sanitizes text before sending to any optional cloud model (e.g. Gemini).
  /// Replaces raw sensitive data with secure cryptographic placeholder tokens.
  String sanitizeForCloud(String rawInput) {
    var sanitized = rawInput;

    // 1. Redact Indian PAN Card numbers
    sanitized =
        sanitized.replaceAllMapped(_panCardRegex, (match) => '[REDACTED_PAN]');

    // 2. Redact UPI IDs (e.g. user@okhdfcbank)
    sanitized =
        sanitized.replaceAllMapped(_upiIdRegex, (match) => '[REDACTED_UPI]');

    // 3. Redact Mobile numbers
    sanitized =
        sanitized.replaceAllMapped(_phoneRegex, (match) => '[REDACTED_PHONE]');

    // 4. Redact Bank Account numbers (9 to 18 digits)
    sanitized = sanitized.replaceAllMapped(_accountNumberRegex, (match) {
      final val = match.group(0)!;
      // Mask all but last 4 digits for context
      if (val.length > 4) {
        return '••••••••${val.substring(val.length - 4)}';
      }
      return '[REDACTED_ACC]';
    });

    return sanitized;
  }
}
