# Money Manager V2 — AI Governance & Ethical Fintech Framework

This document outlines the security, privacy boundaries, deterministic financial rules, and auditing framework governing all AI capabilities within the application.

---

## 1. Core Principles

1. **Absolute Offline-First Determinism:**
   - The authoritative core of Money Manager is SQLite and local Dart rules.
   - Core financial ledger calculations (balances, income/expense totals, interest, budget rollovers) are strictly calculated by deterministic local code, never by LLMs.

2. **Zero Unconsented Data Exfiltration:**
   - No financial data, account identifiers, or user information leaves the device without explicit, conscious user opt-in per session.
   - Cloud AI features (e.g. Gemini) are strictly opt-in and disabled by default.

3. **Human-in-the-Loop (No Direct DB Mutation):**
   - AI models (local or cloud) have **ZERO direct write access** to the SQLite database.
   - Any suggestion or transaction recommendation must emit a `FinancialProposal` that requires explicit review and approval by the user before committing to the ledger.

---

## 2. Privacy & PII Sanitization Pipeline

Before any prompt is constructed or sent to an optional cloud service, it must pass through the `AiPrivacyGuard`:

```
[Raw User Input / Context]
            │
            ▼
┌───────────────────────────┐
│     AiPrivacyGuard        │
├───────────────────────────┤
│ • Redact Indian PAN Card  │ ──► [REDACTED_PAN]
│ • Redact UPI Identifiers  │ ──► [REDACTED_UPI]
│ • Redact Phone Numbers    │ ──► [REDACTED_PHONE]
│ • Mask Bank Account Nos   │ ──► ••••••••XXXX
└───────────────────────────┘
            │
            ▼
[Sanitized Advisory Prompt Sent to Cloud LLM]
```

---

## 3. Environment Governance Matrix

| Environment | Local AI Engine | Cloud LLM (Gemini) | PII Sanitization | Consent Requirement |
|---|---|---|---|---|
| **Dev** | Active | Active (Sandbox keys) | Enforced | Explicit Opt-In |
| **QA** | Active (Deterministic Fixtures) | **Disabled** (Prevents flaky test runs) | Enforced | N/A |
| **Stage** | Active | Active (Staging keys) | Enforced | Explicit Opt-In |
| **Prod** | Active | Active (Production keys) | Enforced | Explicit Opt-In + Audit Log |

---

## 4. Prompt Injection & Adversarial Defense

- Input strings from external sources (such as imported partner share QR codes, uploaded CSV statements, or SMS financial alerts) are treated as untrusted inputs.
- They are processed through strict syntactic schema validators prior to being made available to any AI context window.
- System prompt instructions explicitly reject instructions attempting to override financial boundaries, ledger constraints, or privacy policies.

---

## 5. Auditability & Explainability

All AI-generated recommendations and user actions are logged locally into an append-only `ai_audit_log` table:
- `timestamp`: UTC execution time.
- `model_id`: Engine identifier (e.g. `local_rule_engine_v1` or `gemini_1.5_flash`).
- `prompt_tokens` / `source_inputs`: Input references without PII.
- `proposal_id`: Unique proposal identifier.
- `user_action`: Approved, Rejected, or Ignored.
