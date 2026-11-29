# ADR-006: AI Governance, PII Redaction & Human-in-the-Loop Policy

## Status
Accepted

## Context
Integrating artificial intelligence into personal finance introduces severe risks of financial hallucination and sensitive PII leakage (PAN, UPI IDs, bank accounts).

## Decision
1. **Zero Direct DB Mutations:** AI models can never directly insert, update, or delete rows in the SQLite ledger. They may only emit `FinancialProposal` objects.
2. **Mandatory Human-in-the-Loop:** All AI proposals require explicit confirmation by the human user.
3. **PII Sanitization Guardrail:** All text sent to cloud LLMs must pass through `AiPrivacyGuard` to redact PAN, phone numbers, and UPI IDs, and mask bank account numbers.
4. **Deterministic QA Mode:** Cloud AI is disabled in the QA test environment.

## Consequences
- **Pros:**
  - Complete protection against AI ledger corruption.
  - Zero accidental leakage of Indian financial identifiers.
  - Provable compliance with fintech auditing standards.
