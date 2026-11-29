# Money Manager V2 — Security & Data Protection Architecture

## 1. Verified Controls (Phase 2 & Phase 3 Baseline)

| Security Control | Implementation | Verification Status |
|---|---|---|
| **No ADB Database Extraction** | `android:allowBackup="false"` in `AndroidManifest.xml` | Verified (prevents `adb backup` extraction) |
| **Strict TLS / HTTPS Enforced** | `network_security_config.xml` (`cleartextTrafficPermitted="false"`) | Verified (plaintext HTTP traffic blocked) |
| **Release Code Obfuscation** | R8 / ProGuard rules (`proguard-rules.pro`) | Verified (strips log calls, mangles classes) |
| **Keystore / Secret Commit Shield** | Hardened `.gitignore` | Verified (blocks keys, .jks, .env, DB dumps) |
| **AI PII Sanitization Guardrail** | `AiPrivacyGuard` (redacts PAN, UPI, Phone, masks Account) | Verified by 4 automated unit tests |
| **AI Human-in-the-Loop Barrier** | `AiExecutionPolicy` (AI cannot write directly to SQLite) | Verified by 4 automated unit tests |

---

## 2. Planned Security Implementations (Phase 4 & Phase 5)

### 2.1 Database Encryption Architecture (SQLCipher / OS Keystore)
- The raw SQLite database will be encrypted at rest using **AES-256 CBC** via SQLCipher (`sqflite_sqlcipher`).
- The 256-bit encryption key will be generated dynamically on first run using a cryptographically secure random number generator (`Random.secure()`).
- The master key is stored in the **Android Keystore** via `flutter_secure_storage` with hardware-backed security (StrongBox / TEE).

### 2.2 PIN Verifier & Biometric Protection Model
- **No Plaintext PIN Storage:** The user's 4-digit PIN is never stored directly.
- **Key Derivation:** The PIN is hashed using **PBKDF2-HMAC-SHA256** (with 100,000 iterations and a unique 32-byte salt).
- **Biometric Authentication:** Uses `local_auth` with `biometricOnly: true`. Successful biometric validation unlocks the Keystore key without re-prompting for PIN.
- **Lockout Policy:** 5 consecutive failed PIN attempts trigger a 30-second exponential backoff lockout.

### 2.3 Route Guard & Session Lifecycle
- An authentication state notifier monitors app lifecycle changes via `AppLifecycleListener`.
- When the application enters `AppLifecycleState.paused` or `detached`, the session token is immediately cleared in memory.
- Returning to the app triggers a GoRouter redirect to `/login` if auth is enabled.

### 2.4 Android Screen Privacy (`FLAG_SECURE`)
- On production and staging flavors, `FLAG_SECURE` is set on the Android window to block screenshots and prevent financial balances from showing in the Android recent apps overview carousel.

### 2.5 Data Export & Import Integrity
- Exported JSON and CSV backups contain a SHA-256 digest signature.
- Prior to overwriting the active SQLite database during restore, the file header, checksum, and schema version are validated. A restore failure automatically rolls back to the prior working ledger state.
