# Money Manager V2 — Development Task Tracker

| Task ID | Module / Area | Description | Assigned Branch | Status | Verification Evidence |
|---|---|---|---|:---:|---|
| **TSK-P1-01** | Toolchain | Pinned Flutter 3.27.4, Java 17, Android SDK 34/36 | `dev` | Done | `flutter doctor -v` clean report |
| **TSK-P2-01** | Greenfield App | Created `com.saisurya.money_manager` package | `dev` | Done | `flutter create` & debug APK built (86.7 MB) |
| **TSK-P2-02** | Git Hierarchy | Established `dev`, `qa`, `stage`, `prod`, `main` | `all` | Done | Local git branches aligned |
| **TSK-P2-03** | Security Config | Android allowBackup=false, HTTPS only, ProGuard | `dev` | Done | `AndroidManifest.xml`, `network_security_config.xml` |
| **TSK-P2-04** | AI Governance | Privacy guard PII sanitizer & Human-in-the-Loop policy | `dev` | Done | 8 automated unit tests passed |
| **TSK-P2-05** | CI/CD | GitHub Actions for dev, qa, stage, prod | `dev` | Done | `.github/workflows/*.yml` files created |
| **TSK-P3-01** | Requirements | Complete Requirements Traceability Matrix (F01–F16) | `feature/phase3-foundation` | Done | `docs/requirements/REQUIREMENTS_TRACEABILITY.md` |
| **TSK-P3-02** | Design Index | Google Stitch Design Reference Index | `feature/phase3-foundation` | Done | `docs/design/DESIGN_REFERENCE_INDEX.md` |
| **TSK-P3-03** | Stitch Tokens | Exact color palettes, Inter typography, 4dp grid | `feature/phase3-foundation` | In Progress | `lib/core/constants/` tokens implemented |
| **TSK-P3-04** | Architecture | Feature-first clean architecture specification & ADRs | `feature/phase3-foundation` | Done | `docs/architecture/SYSTEM_ARCHITECTURE.md` |
| **TSK-P3-05** | Database Design | Schema v1 proposal with integer paise & FKs | `feature/phase3-foundation` | Done | `docs/architecture/DATABASE_SCHEMA.md` |
| **TSK-P3-06** | Financial Math | Financial calculation rules & dependency mapping | `feature/phase3-foundation` | Done | `docs/architecture/FINANCIAL_ENGINE.md` |
| **TSK-P3-07** | UI Component Lib| Reusable Stitch buttons, cards, currency text, chips | `feature/phase3-foundation` | In Progress | `lib/shared/widgets/` component suite |
| **TSK-P3-08** | App Shell | GoRouter 5-tab shell (Dashboard, Ledger, Accounts, Map, More) | `feature/phase3-foundation` | In Progress | `lib/app/router/app_router.dart` |
| **TSK-P3-09** | Testing Suite | Widget, navigation, theme & currency tests | `feature/phase3-foundation` | In Progress | `test/widget/`, `test/unit/` |
