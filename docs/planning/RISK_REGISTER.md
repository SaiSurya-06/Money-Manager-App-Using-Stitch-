# Money Manager V2 — Risk Register

| Risk ID | Category | Risk Description | Severity | Likelihood | Mitigation Strategy | Status |
|---|---|---|:---:|:---:|---|:---:|
| **RSK-01** | Financial | Precision drift when performing balance or currency calculations with `double`. | High | High | Enforce 64-bit integer minor units (`paise`) across database and domain logic. Forbid floating-point in ledger math. | Mitigated by Design |
| **RSK-02** | Security | Extraction of plain SQLite database from unlocked device via Android Debug Bridge. | High | Medium | Explicitly set `android:allowBackup="false"`. Plan SQLCipher database encryption at rest using Android Keystore. | Mitigated |
| **RSK-03** | Privacy | Accidental leakage of Indian financial identifiers (PAN, UPI IDs) to cloud AI models. | High | Medium | Implement mandatory `AiPrivacyGuard` regex sanitization pipeline before prompt construction. | Active Guardrail Verified |
| **RSK-04** | AI Integrity | AI hallucinations modifying accounts or inserting unauthorized ledger records. | Critical | Low | Enforce strict Human-in-the-Loop policy. AI can only emit `FinancialProposal` requiring explicit user confirmation. | Active Policy Verified |
| **RSK-05** | Legacy Data | Corrupted import when restoring legacy backup files from old MoneyManager-App. | Medium | Medium | Maintain a separate legacy import parser with file checksum and schema validation rather than coupling v1 schema to legacy. | Planned for Phase 4 |
| **RSK-06** | UX / Performance | UI jank when querying thousands of historical transactions on the Ledger. | Medium | Medium | SQLite indexing on `timestamp`, `account_id`, `category_id` and limit-offset pagination in DAOs. | Mitigated in Schema |
| **RSK-07** | DevOps | Remote GitHub repository `SaiSurya-06/MoneyManager-V2` currently returns 404. | Low | High | Local Git history and branch flow (`dev`, `qa`, `stage`, `prod`) are preserved locally; will push when repo is created. | Pending User Action |
