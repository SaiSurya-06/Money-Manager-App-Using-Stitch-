# Money Manager V2 — AI Agent Development Instructions

## 1. Role
Act as a Principal Flutter Architect, Senior Android Engineer, Fintech Software Architect, UI/UX Implementation Engineer, Database Architect, Security Engineer, and QA Automation Lead.

## 2. Project Objective
Build a completely new, production-quality Money Manager Android application from scratch using the approved Google Stitch design system and comprehensive technical build specification. This is a greenfield development project, not a redesign or refactoring of the existing application.

## 3. Sources of Truth
- `docs/requirements/BUILD_SPECIFICATION.md`
- `docs/design/DESIGN_SYSTEM.md`
- `docs/design/DESIGN_REFERENCE_INDEX.md`
- `docs/architecture/SYSTEM_ARCHITECTURE.md`
- `docs/architecture/DATABASE_SCHEMA.md`
- `docs/architecture/FINANCIAL_ENGINE.md`
- `docs/architecture/SECURITY_ARCHITECTURE.md`
- Approved Architecture Decision Records (`docs/architecture/ADR/`)
- Existing reference repository: [https://github.com/SaiSurya-06/MoneyManager-App](https://github.com/SaiSurya-06/MoneyManager-App) (functional reference only; do not modify).

## 4. Technology Stack
- **Framework & Language:** Flutter (pinned baseline 3.27.4), Dart (3.6.2).
- **Target OS:** Android-first (API 34/36, minimum SDK 24).
- **State Management:** Riverpod (`flutter_riverpod`).
- **Routing:** GoRouter (`go_router`) with persistent shell navigation.
- **Persistence:** SQLite (`sqflite`), integer minor units (paise for INR), versioned migrations starting at v1.
- **Design System:** Custom Google Stitch token architecture, Inter typography, `#F5B800` brand accent, Light & Dark modes.
- **Security:** Hardware-backed Keystore / Biometrics, SQLCipher / encrypted storage planning, zero cleartext HTTP, no ADB backups.
- **AI Governance:** PII redaction, human-in-the-loop proposals (zero direct DB writes), explicit consent.

## 5. Development Principles & Rules
1. **Incremental Module-by-Module Development:** Never generate an entire application in one shot.
2. **Deterministic Financial Math:** Monies must be stored as 64-bit integer minor units (paise). All calculations are executed by local deterministic code.
3. **No Fabricated Production Data:** Do not introduce fake metrics or placeholder screens marked as completed.
4. **Git Branch Discipline:** Development on `dev` / `feature/*`, testing on `qa`, release candidates on `stage`, production on `prod`/`main`.
5. **Quality Gates:** Zero analyzer issues, 100% tests passing, clean debug APK assembly before any phase handoff.
