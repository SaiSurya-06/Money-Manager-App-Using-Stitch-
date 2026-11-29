# Money Manager V2 — Enterprise Branching & Environment Strategy

This document governs the Git branching workflow, environment promotion gates, and release safety protocols for the Money Manager application.

---

## 1. Branch Hierarchy & Promotion Flow

```
+--------------------------------------------------------------------------------+
|                               PROD (or MAIN)                                   |
|                Production Releases • Signed Obfuscated APK                     |
+--------------------------------------------------------------------------------+
                                       ^
                                       | Pull Request (Release Gate / Sign-off)
+--------------------------------------------------------------------------------+
|                                    STAGE                                       |
|               Pre-Production UAT • Release Candidate Verification              |
+--------------------------------------------------------------------------------+
                                       ^
                                       | Pull Request (QA Pass Sign-off)
+--------------------------------------------------------------------------------+
|                                     QA                                         |
|                  Integration Testing • Automated Test Fixtures                 |
+--------------------------------------------------------------------------------+
                                       ^
                                       | Pull Request (PR Review + Lint + Unit Tests)
+--------------------------------------------------------------------------------+
|                                     DEV                                        |
|                     Active Integration & Sprint Development                    |
+--------------------------------------------------------------------------------+
        ^                                  ^                                 ^
        |                                  |                                 |
 [feature/f01-auth]              [feature/f02-dashboard]             [fix/sec-hardening]
```

### 1.1 Branch Definitions & Responsibilities

| Branch | Target Environment | Purpose | Push Policy |
|---|---|---|---|
| `feature/*` | Local / Dev | Feature-specific tasks based on build spec (F01–F16). | Direct push by author. |
| `dev` | Development (`.dev`) | Primary working branch where all reviewed feature PRs land. | Protected branch: PR required with passing CI. |
| `qa` | Quality Assurance (`.qa`) | Stable integration testing environment. Automated widget & integration tests run here. | Protected branch: PR from `dev` only. |
| `stage` | Staging (`.stage`) | Release candidate branch with production-like security and performance profiling. | Protected branch: PR from `qa` only. |
| `prod` / `main` | Production (Clean ID) | Production release source. Every commit is tagged (`vX.Y.Z`). | Strictly protected: Requires sign-off + passing release CI. |

---

## 2. Multi-Flavor Environment Matrix

| Parameter | Dev (`dev`) | QA (`qa`) | Stage (`stage`) | Prod (`prod`) |
|---|---|---|---|---|
| **App Name** | Money Manager Dev | Money Manager QA | Money Manager Stage | Money Manager |
| **Package ID** | `com.saisurya.money_manager.dev` | `com.saisurya.money_manager.qa` | `com.saisurya.money_manager.stage` | `com.saisurya.money_manager` |
| **Database** | `money_manager_dev.db` | `money_manager_qa.db` | `money_manager_stage.db` | `money_manager_prod.db` |
| **Verbose Logging** | Enabled (`true`) | Enabled (`true`) | Disabled (`false`) | Disabled (`false`) |
| **Mock Data Allowed**| Yes | Yes (Deterministic fixtures) | No | No (Real ledger only) |
| **Cleartext HTTP** | Blocked (`false`) | Blocked (`false`) | Blocked (`false`) | Blocked (`false`) |
| **ADB Backup** | Disabled (`false`) | Disabled (`false`) | Disabled (`false`) | Disabled (`false`) |
| **R8 / Obfuscation** | Disabled | Disabled | Enabled | Enabled (`--obfuscate`) |
| **AI Cloud Adapter** | Enabled (Opt-in) | Disabled (Local Only) | Enabled (Opt-in) | Enabled (Opt-in) |

---

## 3. Release Checklist & Promotion Gate

1. **Dev Gate:**
   - 100% unit tests pass.
   - Zero static analysis warnings (`flutter analyze`).
   - `dart format` verified.

2. **QA Gate:**
   - Automated financial calculation suites pass without drift.
   - Negative testing (denied permissions, offline airplane mode) passes.
   - QA APK generated via automated CI workflow.

3. **Stage Gate:**
   - Regression test across legacy schema upgrade / migration fixtures.
   - ProGuard mapping generated and archived.
   - Release candidate UAT verified.

4. **Production Release:**
   - Semantic versioning tag applied (`git tag v1.0.0`).
   - Obfuscated APK with symbols split to `build/app/outputs/symbols`.
   - SHA-256 checksum published and verified.
