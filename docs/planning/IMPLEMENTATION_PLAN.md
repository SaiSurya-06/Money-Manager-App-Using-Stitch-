# Money Manager V2 — Dependency-Based Implementation Plan

This roadmap organizes the development tasks into strict dependency order. Core financial math, security, and database storage must precede user-facing screens.

---

## Phase Sequence & Critical Path

```
Phase 1: Environment & Toolchain [COMPLETED]
   │
Phase 2: Project Setup, Security Baseline & Branching [COMPLETED]
   │
Phase 3: Architecture, Stitch Design System & App Shell [IN PROGRESS]
   │
Phase 4: Database v1, Migrations & Financial Calculation Engine
   │
Phase 5: Authentication (PIN/Biometric) & Accounts/Categories
   │
Phase 6: Ledger, Transactions, Recurrence & Bulk Speed Tools
   │
Phase 7: Dashboard & Money Map (4-Tab Planning Wizard)
   │
Phase 8: Savings Goals, Debt Payoff, Analytics & A4 PDF Reports
   │
Phase 9: AI Assistant, Partner Sharing & Cloud Adapters
   │
Phase 10: UAT, Hardening, Signed Production Release
```

---

## Phase 4 Breakdown (Next Immediate Phase)
- **Task 4.1:** Implement SQLite database bootstrap (`core/database/database_service.dart`) with schema v1.
- **Task 4.2:** Build deterministic DAOs (`AccountDao`, `TransactionDao`, `CategoryDao`, `BudgetDao`).
- **Task 4.3:** Implement pure Dart `FinancialEngine` with integer minor units (paise).
- **Task 4.4:** Write financial reconciliation test suite covering transfers, credit card payments, and daily rollover.
- **Task 4.5:** Build legacy backup importer to convert legacy schema v16 data into clean schema v1.
