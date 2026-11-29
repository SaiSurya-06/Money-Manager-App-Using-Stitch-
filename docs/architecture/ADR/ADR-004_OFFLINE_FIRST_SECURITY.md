# ADR-004: Offline-First Architecture & Local Security Boundary

## Status
Accepted

## Context
Personal finance data is sensitive. Network dependencies, cloud accounts, or third-party outages must never prevent users from recording expenses or viewing their financial balances.

## Decision
1. SQLite on the local device is the single authoritative source of truth.
2. All core ledger features function 100% offline in airplane mode.
3. External integrations (Google Drive, Gemini AI, Partner Sync) are strictly optional adapters disabled by default.
4. ADB backups are disabled and cleartext HTTP is blocked system-wide.

## Consequences
- **Pros:**
  - Zero server hosting costs for core application usage.
  - Zero latency on transaction entry and navigation.
  - Maximum user privacy and compliance.
- **Cons:**
  - Multi-device sync requires explicit snapshot exports or opt-in peer sync.
