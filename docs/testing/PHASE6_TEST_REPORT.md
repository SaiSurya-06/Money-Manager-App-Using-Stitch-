# Phase 6 Test Report — Core Ledger, Persistence & Security Remediation

**Execution Date:** 2026-11-29  
**Branch:** `feature/phase6-core-ledger`  
**Toolchain:** Flutter 3.27.4 / Dart 3.6.2  

---

## 1. Automated Test Summary

- **`flutter analyze --no-pub`**: **0 issues found**
- **`flutter test --no-pub`**: **41 / 41 tests passed** (0 failures, 0 skipped)

### Breakdown
| Test File | Scope | Status |
|---|---|:---:|
| `test/unit/ai_governance_test.dart` | PII redaction & Human-in-the-Loop policy (8 tests) | **PASS** |
| `test/unit/currency_formatter_test.dart` | INR paise formatting & parsing (5 tests) | **PASS** |
| `test/unit/phase4_financial_engine_test.dart` | Money VO, Task 4M fixture, lockout, budget (8 tests) | **PASS** |
| `test/unit/phase5_auth_test.dart` | Onboarding, profile, PIN, lockout, biometrics (4 tests) | **PASS** |
| `test/unit/phase6_sqlite_persistence_test.dart` | DatabaseKeyService key loss protection, PBKDF2-HMAC-SHA256 persistent lockout across restart, SQLite FFI close/reopen Master Financial Fixture, split reconciliation, recurring idempotency, month-end clamping, profile isolation, PDF export (4 tests) | **PASS** |
| `test/unit/theme_test.dart` | Stitch Light/Dark themes (2 tests) | **PASS** |
| `test/widget/shared_components_test.dart` | Stitch reusable UI components (4 tests) | **PASS** |
| `test/widget/navigation_shell_test.dart` | 5-tab navigation shell & theme switcher (3 tests) | **PASS** |
| `test/widget/phase6_accounts_ledger_widget_test.dart` | Live `AccountsScreen` (Light) & `LedgerScreen` (Dark) (2 tests) | **PASS** |
| `test/widget_test.dart` | App bootstrap smoke test (1 test) | **PASS** |

---

## 2. Master Financial Fixture Reconciliation (SQLite Close/Reopen Verified)

Verified in `test/unit/phase6_sqlite_persistence_test.dart` against real SQLite on disk (`SqliteDatabaseService` + `SqliteFinancialRepository`):

- Opening Bank Balance: `₹10,000.00`
- Opening Credit Card Liability: `₹0.00` (Limit: `₹20,000.00`)
- `+ Income`: `₹5,000.00`
- `- Bank Expense`: `₹1,500.00`
- `- Credit Card Purchase`: `₹1,000.00`
- `Transfer (Bank -> Credit Card Repayment)`: `₹600.00`
- **Database Closed & Reopened from Disk**:
  - Bank Balance: **`₹12,900.00`**
  - Credit Card Liability: **`₹400.00`**
  - Available Credit: **`₹19,600.00`**
  - Credit Utilization: **`2.0%`**
  - Total Income: **`₹5,000.00`**
  - Total Expenses: **`₹2,500.00`**
  - Net Cash Flow: **`₹2,500.00`**
  - Net Worth: **`₹12,500.00`**
- **Transaction Deletion Reversal**: Deleting the `₹1,500.00` bank expense restored Bank Balance to **`₹14,400.00`**.
