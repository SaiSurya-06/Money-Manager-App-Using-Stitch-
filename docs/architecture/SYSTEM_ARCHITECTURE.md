# Money Manager V2 — System Architecture Specification

## 1. Architectural Philosophy: Feature-First Clean Architecture

The application is structured into four explicit concentric layers with a unidirectional dependency flow:

```
┌──────────────────────────────────────────────────────────┐
│                   Presentation Layer                     │
│    Flutter Widgets • Stitch Components • Screens • State │
└────────────────────────────┬─────────────────────────────┘
                             │ calls
┌────────────────────────────▼─────────────────────────────┐
│                    Application Layer                     │
│    Riverpod Notifiers • Controllers • Use Cases          │
└────────────────────────────┬─────────────────────────────┘
                             │ interacts with
┌────────────────────────────▼─────────────────────────────┐
│                      Domain Layer                        │
│    Entities • Value Objects • Repository Contracts • Math│
└────────────────────────────┬─────────────────────────────┘
                             │ implemented by
┌────────────────────────────▼─────────────────────────────┐
│                       Data Layer                         │
│    SQLite DAOs • Secure Storage • External Adapters      │
└──────────────────────────────────────────────────────────┘
```

---

## 2. Layer Responsibilities & Isolation Rules

1. **Presentation Layer (`lib/features/*/presentation/` and `lib/shared/widgets/`):**
   - Contains pure Flutter widgets, screens, and view controllers.
   - Depends only on the Application layer via Riverpod providers.
   - **Rule:** Zero business or financial formulas inside widgets. All values arrive pre-formatted or as strongly typed domain models.

2. **Application Layer (`lib/features/*/application/`):**
   - Coordinates user intent with domain use cases.
   - Manages asynchronous states (`AsyncValue`), error boundaries, and cross-feature orchestration.
   - Uses Riverpod for dependency injection and lifecycle scoping.

3. **Domain Layer (`lib/features/*/domain/` and `lib/core/financial_engine/`):**
   - Pure Dart code with zero Flutter or framework dependencies.
   - Contains business entities (`Account`, `Transaction`, `Budget`), domain exceptions, and repository interfaces (`AccountRepository`).
   - The authoritative calculation engine lives here.

4. **Data Layer (`lib/features/*/data/` and `lib/core/database/`):**
   - Implements repository contracts.
   - Performs SQLite transactions, query mapping, JSON serialization, and encrypted keychain access.

---

## 3. Directory Layout Blueprint

```
lib/
├── app/
│   ├── app.dart                   # MaterialApp.router configuration
│   ├── bootstrap.dart             # Dependency initialization
│   ├── router/
│   │   ├── app_router.dart        # GoRouter shell and route definitions
│   │   └── route_names.dart       # Type-safe route paths
│   └── theme/
│       ├── app_theme.dart         # Light & Dark ThemeData builders
│       └── theme_provider.dart    # Riverpod ThemeMode controller
│
├── core/
│   ├── config/                    # Multi-flavor environment configs
│   ├── constants/                 # Stitch tokens, spacing, radii
│   ├── currency/                  # Currency formatting & minor units
│   ├── database/                  # SQLite schema v1, migrations
│   ├── security/                  # Keystore, PIN verifier, biometric
│   ├── financial_engine/          # Calculation engine, balances, rollover
│   ├── ai_governance/             # Privacy guard, policy, audit log
│   └── errors/                    # Domain failures and exceptions
│
├── shared/
│   ├── widgets/                   # Reusable Stitch UI components
│   └── models/                    # Shared value objects
│
└── features/
    ├── dashboard/
    ├── ledger/
    ├── accounts/
    ├── money_map/
    ├── more/
    ├── categories/
    ├── authentication/
    ├── savings_goals/
    ├── debt_tracker/
    ├── analytics/
    ├── reports/
    └── partner_sharing/
```

---

## 4. State Management with Riverpod

- **Declarative & Testable:** All business logic is enclosed in `Notifier` or `AsyncNotifier` classes.
- **Auto-Disposal:** Feature-scoped providers use `autoDispose` to reclaim memory when routes exit.
- **Override in Tests:** All providers can be overridden with mock implementations in unit and widget tests without touching production code.
