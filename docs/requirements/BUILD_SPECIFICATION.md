# Money Manager | AI Agent Build Specification

**Target:** Android personal finance app. **Source baseline:** [MoneyManager-App main at b03bd19](https://github.com/SaiSurya-06/MoneyManager-App/tree/b03bd19fb6c032c686664b69caa792e486d5d101). The checkout identifies app version `1.1.2+7` and SQLite schema version 16. Treat version labels in historical guides as historical.

**How to use this document:** Give the AI agent this file and access to the pinned source. Build in the order in §16. Use the feature IDs as acceptance criteria and the pinned code for exact UI strings, style tokens, database columns, payload formats, and existing behavior. Preserve legacy data and compatible backups. If a requirement improves the baseline, add it with migration and test coverage. Where source and guides disagree, record the discrepancy and use the reachable implementation and its tests as the baseline. Report each feature as implemented and verified, incomplete, or blocked with evidence. Never claim a run or a deployment that did not happen.

**Evidence:** Static source review of routing, feature files, database schema, Android integration, test inventory, CI, and sync implementations. Android behavior and third-party integrations require runtime verification. The reference image supplies the coverage checklist, not the UI design.

## 1. System design

Build an offline-first, single-device finance ledger with optional external integrations. The user can create a local profile, track accounts and transactions, plan and review budgets, manage goals and debts, view analytics and reports, and recover or share data. SQLite is authoritative for the personal ledger. Imported partner data is a separate, read-only view. Treat uploaded files, QR content, sync payloads, and cloud assistant responses as untrusted inputs. Android permissions and optional sign-ins must never block core ledger access.

| User journey | Acceptance outcome |
|---|---|
| First launch → setup → Dashboard | Create a usable profile and display currency correctly, including INR. Restart opens the lock screen. |
| Sign in → add account → add income, expense and transfer | Balances, recent activity, charts and budgets reconcile against the same ledger after restart and in airplane mode. |
| Plan → Track → Adjust → Review | Chosen month persists through the workflow. Eligible expenses drive progress, daily rollover and threshold alerts. |
| Back up → upgrade or restore | Opening balances, transfer relationships and history survive. A failed restore leaves the prior ledger usable. |
| Share → import or sync → disconnect | Recipient sees only intentionally shared data. Imported rows never change personal balances. |
| Ask assistant → inspect result | Offline questions work without cloud consent. Derived numbers can be traced to local inputs and assumptions. |

## 2. System architecture

Use Flutter/Dart, Riverpod providers, GoRouter, sqflite/DAOs, Freezed and JSON serialization, fl_chart, intl, and services for local notifications, reports, backups, sharing and finance logic. Prefer the checked-in lockfile and Android Gradle configuration. Keep presentation → providers/use cases → finance rules/DAOs → SQLite. Route imports, recurring posting, bulk operations and entry forms through shared validation and writes. Keep charts and exports on common metric definitions. Use a single DB transaction for ledger changes with side effects and refresh providers after commit. Deliver notifications after commit, with deduplication.

Flutter invokes Android-native features through platform channels as needed. Inspect `MainActivity.kt`, `MoneyWidgetProvider.kt` and `FinanceAgent.kt` for widget actions and optional Gemini planning. Keep Drive, sync and cloud assistant behind separate adapters. Use stable IDs, injected clock/time zone and deterministic snapshot inputs so tests can reproduce calculations. Initialize auth, DB and migrations before protected widgets can render.

## 3. Frontend and feature parity

| ID and entry point | Implementation and acceptance |
|---|---|
| F01 PIN setup, login, Settings | Name, currency, four-digit PIN and confirmation. Lock/unlock, biometric opt-in and fallback, local profile switching, theme and available language/currency settings. Gate all protected navigation while auth loads. Verify shortcut and back-stack behavior while locked. |
| F02 Dashboard | Greeting, financial summaries, balance/net-worth view, income/expense comparison, category breakdown, calendar and day detail, credit-card usage and details, quick access to analytics/settings and lock. Refresh after any ledger edit. |
| F03 Accounts and account comparison | Create/edit bank, cash, credit card, savings and investment accounts. Show balances, icons/colors, ordering and sharing status. Implement interactive tilt cards, account ledger and side-by-side comparison. Preserve history for archived accounts and use dependency checks before permanent deletion. |
| F04 Credit cards | Capture opening liability, limit, billing-cycle/day, due day and minimum due. Show available credit, utilization, statement context, card detail and combined usage. Purchase is an expense. Payment is a transfer. Verify limits, positive credit balances and short months. |
| F05 Transactions | Create/edit/delete income, expenses and transfers, with amount/date, title, category/subcategory, accounts, notes, tags, recurrence, private flag and budget inclusion. Provide transaction details, sorting, search, type/account/date/category/tag filters and saved filter presets. Preserve undo where offered. |
| F06 Ledger speed tools | Bulk add, multi-select, bulk edit details/category, bulk delete, reusable templates showing account name, and ledger PDF export. Preserve date/filter context where appropriate. Handle malformed rows and archived targets before commit. |
| F07 Categories | Seed income/expense defaults, allow custom categories and subcategories, manage icons, colors, type and applicable limits. Keep references valid when editing or deleting. |
| F08 Budgets / Money Map / Budget Blueprint | Monthly/category/group planning and recurring limits. Month selector, planning wizard and Plan, Track, Adjust, Review tabs. Preserve estimated income and allocation strategy, daily calendar/rollover, budget suggestions and weekly check-ins (mood, reasons, notes). Route `/budget-blueprint` to Budgets as the baseline does. Verify any separate legacy blueprint widget or PDF/Excel action through a reachable screen before counting it as shipped. |
| F09 Goals and debts | Savings goal create/edit/delete, target amount/date, progress, contributions and withdrawals and related budget optimization where offered. Debt/loan amounts, interest rate, monthly payment, repayment recording, payoff progress and stop tracking. Respect source behavior for any linked ledger entry and update related state atomically. |
| F10 Trend and Advanced Analytics | Period selection, overview and charts, trends, projections/scenarios, budget analysis, monthly report views, merchant/tag drilldowns and lifestyle inflation. Advanced views include period comparison, year-over-year and category timeline. Show financial health, burn rate, runway and safe-to-spend with meaningful empty/zero-baseline states. |
| F11 Assistant / intelligence | Offline analysis and question/answer UI. Reuse local finance engine, snapshot builder, planner/executor and analyzers for spending, income, recurring/subscription patterns, cash flow, goal progress, risk, affordability, coaching, visualizations and scenarios where exposed. Clearly mark estimates and insufficient data. Cloud Gemini is opt-in and uses local, validated finance operations. Test offline fallback and consent withdrawal. Core modules by themselves do not establish a reachable screen, so check diagnostic/report helpers against actual callers. |
| F12 Reports | From More → Monthly Financial Reports, list, generate/regenerate, view and share both A4 PDFs. Income & Expense covers totals, category/account breakdowns, major expenses, balances and observations. Budget Performance covers eligible spend, variance, adherence and Money Map rollover. Record type/month/checksum/path/size/time in history and avoid duplicate catch-up generation. Keep transaction and other analytics exports accessible at their source entry points. |
| F13 Partner sharing | Create filtered snapshot and export text code or QR. Import pasted code or scan QR with camera permission. View partner accounts, transactions and card usage separately. Support online server setup, status, refresh and disconnect where enabled. Test private rows, unshared accounts, invalid codes and disconnect. |
| F14 Backup, restore and destructive settings | SQLite, JSON and transaction CSV backup/restore through local file/share or Google Drive. Distinguish complete restore and ledger-only import. Verify source and destination before replace. PIN-gate reset/wipe, confirm destructive intent, and reset local state coherently. |
| F15 Reminders and Android surfaces | Configurable local daily reminder (baseline default 20:00), budget warnings at 80%/100%, and month-end/report flows. Test notification settings, permission denial, exact-alarm fallback, boot and app upgrade. Verify Android home widget and app shortcuts against platform handlers, including locked sessions. |
| F16 Help and polish | More menu, bundled guide and source-backed theme assets. Use light/dark styles from the code. Provide loading, empty, retry, error and permission states. Use labels for charts/controls, TalkBack, text scaling, readable INR, and small-screen/landscape checks. |

**Route map.** Bottom shell: Dashboard `/dashboard`, Ledger `/transactions`, Accounts `/accounts`, Money Map `/budgets`, More `/partners`. Settings is a shell route at `/settings`. Additional routes: `/pin-setup`, `/login`, `/analytics`, `/analytics-advanced`, `/user-guide`, `/account-comparison`, `/partner-sharing`, `/partner-sharing/account-detail`, `/chatbot`, `/budget-blueprint`, `/monthly-reports`. Categories, goals and debts are also reached through More. Preserve route behavior on invalid partner detail arguments. Primary evidence: [routes and auth guard](https://github.com/SaiSurya-06/MoneyManager-App/blob/b03bd19/lib/app.dart), [pages](https://github.com/SaiSurya-06/MoneyManager-App/tree/b03bd19/lib/pages).

## 4. APIs and backend logic

**Local commands.** Implement typed commands for ledger create/update/delete/bulk post, account archive, budget upsert, recurring processing, report generation, restore and sharing. Return stable validation, conflict, permission and recoverable I/O outcomes. Analytics reads use account/category/date/budget scopes. A successful write returns committed state. Failed operations leave balances unchanged.

**Accounting.** Parse and store monetary values in integer minor units. INR ₹499.99 is 49,999 paise. Preserve currency display preference and never treat a currency switch as foreign-exchange conversion. Balance = opening balance + income − expenses + incoming transfers − outgoing transfers. Transfers move value between distinct accounts and do not count as income, expense or budget spend. Edit/delete reverse the previous effect before applying a new one. Credit-card purchase increases debt once. Card settlement decreases liability without adding another expense. Available credit = limit − max(0, −balance). Document sign rules for debt and credit. Reject invalid account combinations and out-of-range amounts.

**Recurring items and budgets.** Daily, weekly, monthly and yearly rules use an end date if supplied and support forecast views. Match the source distinction between posted occurrences and projections. Enforce the database uniqueness invariant on recurrence template and scheduled date. Test cold-start catch-up, February and repeat processing. Budget spend includes only expenses with `is_budget_included` enabled. Allocate the monthly minor-unit limit evenly across actual calendar days, giving the earliest days one extra minor unit until the remainder is exhausted. Carry forward daily allowance minus spending, including negative carry. Reset at month boundaries. Test alerts crossing 80%/100%, repeats and edits to previous days.

**Optional remote adapters.**

| Integration | Baseline and production requirement |
|---|---|
| Partner offline codec | Gzip + Base64Url payload and QR/text transport. Use source format and compatibility fixtures. Filter accounts and rows before serialization, including transfer relationships and derived fields that might reveal hidden values. Validate schema/version/size and import to an isolated read-only snapshot. Gzip is compression. |
| Partner sync | Node Express or Google Apps Script option. Node exposes GET `/` for health/info, GET `/sync` or `/api` for room reads and POST `/` for writes (including chunks). Existing compatibility uses room key, token, optional `since_version` and checksum. Document legacy payload/response fixtures and build hardened production contracts with header credentials, authenticated room access and bounded bodies. Keep version/conflict reconciliation deterministic and test replay, interrupted chunks and retry. |
| Google Drive | Optional OAuth limited to required app-file access. Show explicit sign-in/backup/restore outcomes. Validate downloads before restore and handle revoked credentials, offline and quota errors. |
| Gemini | User-initiated opt-in. Source contains Flutter planner and Android ADK bridge. Keep finance calculations local and validate any cloud-produced plan against an allowlist and typed inputs. Minimize sent fields, isolate sessions, define fallback and prohibit financial writes from generated output. Provision credentials outside distributable assets. |

Evidence: [finance rules](https://github.com/SaiSurya-06/MoneyManager-App/blob/b03bd19/FINANCIAL_CALCULATION_RULES.md), [core services](https://github.com/SaiSurya-06/MoneyManager-App/tree/b03bd19/lib/core), [sync server](https://github.com/SaiSurya-06/MoneyManager-App/tree/b03bd19/sync-server).

## 5. Databases and storage

Use SQLite `money_manager.db`, schema v16 at the reviewed commit, with DAOs and explicit migrations. Use the DDL in `lib/core/database/database.dart` as the exact SQL contract. Verify profile ownership boundaries in reads, derived state, files and notifications. Treat local profile switching as a source behavior to inspect and test. Do not assume it already provides independent household ledgers. If independent ledgers are required, use a separately scoped database or explicit ownership keys and a migration plan.

| Group | Tables and relationships |
|---|---|
| Identity/settings | `user_profile` stores local identity, currency, PIN verifier, theme, biometrics and reminder settings. Persist lockout metadata securely. |
| Ledger | `account` (opening/current balance, archived, shareable, card metadata), `category` (parent relation/type), `transaction_log` (account, category, optional destination/subcategory, privacy, budget inclusion, recurrence metadata). |
| Planning | `budget` (category/month), `planning_meta`, `weekly_checkins`, `savings_goal`, `debt_loan`. |
| User workflow | `filter_preset`, `transaction_template`, `health_score_history`, `diagnostic_profile`, `intelligence_report_history`. |
| Sharing and integrity | `partner_snapshot`, `sync_queue`, `report_history`, `backup_metadata`, `balance_audit_log`, and migration audit where created by upgrade. |

Maintain foreign keys and the recurrence uniqueness constraint. Keep legacy REAL columns compatible where needed while financial arithmetic uses INTEGER minor fields. Use versioned fixtures. Derive missing legacy opening balance from stored balance minus net ledger activity. SQLite replacement requires source validation, an intact safety copy, proper close/checkpoint, migration, reconciliation and rollback on failure. Never overwrite the original import file. JSON requires schema/version validation and dependency-ordered imports. CSV applies ledger semantics with explicit duplicate handling. Store PDFs in app-private `reports/monthly/` and track checksum/history. Use scoped file selection and controlled sharing. Check that reports still open after restore or can be regenerated. Evidence: [database](https://github.com/SaiSurya-06/MoneyManager-App/blob/b03bd19/lib/core/database/database.dart), [backup guide](https://github.com/SaiSurya-06/MoneyManager-App/blob/b03bd19/BACKUP_RESTORE_MIGRATION_GUIDE.md).

## 6. Auth and permissions

Source PIN auth uses versioned salted PBKDF2-HMAC-SHA256 (100,000 iterations for the existing format), secure device storage and persisted failed-attempt control, with migration on successful verification of older PINs. Preserve verifier compatibility. Compare safely, serialize verification, keep lockout across restarts and apply the same checks to destructive actions. The verified PIN path applies a 30-minute lockout on the fifth failed attempt. Allow explicit session lock, clear protected navigation state when locked, and decide/test background auto-lock behavior as a production control. Use OS biometric prompts where enabled, with fallback for unsupported or unenrolled devices.

Request camera only for QR scanning, notifications for alerts, exact alarms only if needed with inexact fallback, and Drive OAuth only for Drive operations. Android widget/app shortcuts must not bypass auth. Use separate consent and privilege boundaries for app unlock, Drive, partner access and Gemini. Evidence: [auth provider](https://github.com/SaiSurya-06/MoneyManager-App/blob/b03bd19/lib/providers/auth_provider.dart), [Android manifest](https://github.com/SaiSurya-06/MoneyManager-App/blob/b03bd19/android/app/src/main/AndroidManifest.xml).

## 7. Hosting and cloud

Core app ships as a signed Android APK from GitHub Releases, with device-local SQLite and no required server. Choose Android as the delivery target. Treat web scaffolding as out of scope until plugin support is separately verified. For upgrades, keep the existing package ID and authorized signing lineage. For a separately installed rebuild, choose package identity deliberately and plan backup-based transfer if needed.

Host optional production sync behind HTTPS with separate environments, durable storage, service health checks and server backups. The source Node adapter uses JSON files and is a single-instance reference. For managed hosting, use persistent volumes on a controlled pilot or a transactional datastore before adding replicas. Treat Apps Script as a user-operated compatibility option and verify its auth, retention and quotas. Optional Drive and Gemini require separately provisioned credentials and privacy settings. Test mixed online/offline use and provider outage. Publish nothing or enable any deployment until its release owner approves the channel and credentials.

## 8. CI/CD and version control

Mirror `.github/workflows/flutter_ci.yml`: Flutter 3.27.4, Java 17, Android 34 build tools/SDK, pinned NDK and lockfile, SQLite test deps, static analysis, tests and debug APK. Verify Gradle and source Dart constraints. Use branches and reviewed PRs, protected main, reproducible build inputs and versioned migration fixtures. Use a manual protected release job, approved signing secrets, signature/certificate and package/version validation, SHA-256 artifact checksum and release notes. Compare build version against prior published codes before release. Keep signing material outside the repo. If an app store channel is requested, define a separate AAB/store pipeline and check its current requirements before submission.

    flutter pub get --enforce-lockfile
    flutter analyze --no-pub --fatal-infos
    flutter test --no-pub
    flutter build apk --debug --no-pub --android-skip-build-dependency-validation

Use forward fixes for broken migrations and keep verified backups for recovery. Reinstalling an older APK may be incompatible with upgraded data. Evidence: [CI workflow](https://github.com/SaiSurya-06/MoneyManager-App/blob/b03bd19/.github/workflows/flutter_ci.yml).

## 9. Security

Threat-model a lost phone, exposed backup, malicious import, leaked room credential, compromised sync service and unnecessary transmission of financial data. Keep secrets in platform-backed storage, enforce device backup exclusions, keep temp exports private and remove them after handoff, and avoid financial content in lock-screen notifications or widgets unless explicitly enabled. A PIN does not encrypt SQLite. Decide database/backup encryption based on exposure, test key loss/recovery, and make plaintext export explicit. Use authenticated encryption with versioned key/nonce handling for confidential online snapshots. Verify legacy codec and cipher behavior before stating any encryption guarantee.

Require authenticated room creation and retrieval for production, high-entropy credentials, TLS and revocation. Replace legacy query-string credentials with headers for production adapters. Scope all reads and writes to the authenticated room. Bound compressed and decompressed sizes, record counts and chunk assembly. Parameterize SQL and validate imported fields, dates, IDs and enums. Validate cloud plans as data and keep cloud features disabled until consent. Prevent logging of PINs, keys, tokens, complete prompts, notes and raw ledgers. Add dependency review and release signing controls. Document which protections are verified by tests and which require operator configuration.

## 10. Rate limiting

Use the existing persisted PIN controls for local login and throttle concurrent biometric/prompt processing. Node reference sets 60 requests per minute per IP in process memory. For production use configurable per-IP and authenticated per-room limits, plus caps on upload bytes, active chunks and polling. Return 429 with Retry-After and back off with jitter. Retry only transient failures, with bounded attempts. Use idempotency for publication, atomic snapshots for partial uploads, and timeouts to prevent retry storms. Keep Gemini and Drive within provider quotas. No network quota affects local ledger writes.

## 11. Caching and CDN

SQLite is the local record and Riverpod can cache computed views in memory. Recompute after DB writes, changing filters/currency/profile, restore, or a relevant calendar rollover. Avoid stale totals and clear protected cached state on lock/profile change. Cache PDFs by period/type with explicit regenerate and existing checksum validation. Cache rules should distinguish historical snapshots from visible data that must reflect changes. A CDN is optional for public APKs, checksums and help assets only. Private APIs and files need no shared caching. Prefer `Cache-Control: no-store` on partner responses, with redacted logs and authenticated access.

## 12. Error tracking and logs

Use `AppLogger`, Flutter error handlers and a user-friendly recovery screen. Produce stable event codes for migrations, failed restores, recurring processing, notification scheduling, report creation and sync. Record operation, duration, app/schema version, result and non-sensitive correlation ID. Never log secret values or raw financial data. Show what the user can recover, whether the operation committed and whether retry is safe. Keep local log retention bounded. Remote crash reporting is a production option with opt-in, payload redaction and documented retention. Make support diagnostics manually shareable with preview.

## 13. Monitoring and alerts

Monitor CI and release readiness, restore and migration success from QA fixtures, app crashes, report generation time and reminder scheduling. Where deployed, add endpoint availability/latency, 5xx and 429 rates, queue age, stale or failed chunks, tenant-isolated storage growth and provider auth/quota errors. For local-only users, use on-device status and reproducible synthetic tests. Keep telemetry optional and aggregate without balances or transaction details. Assign a release owner, app maintainer and sync operator. Document thresholds as provisional until baseline testing. Alert operator on sustained sync failures or storage saturation and block release for any reproducible restore or balance corruption.

## 14. Testing

Start with repository tests and add integration checks where repository unit tests cannot prove end-to-end behavior. Record customer-visible results per F01–F16 with source commit, Android version, steps, expected/actual and evidence. Use synthetic ledgers and clean temporary databases.

| Layer | Required acceptance cases |
|---|---|
| Unit | Exact paise rounding, negative/invalid amounts, transfer conservation, settlement once, archive safety, recurrence uniqueness on restart, leap month rollover, budget exclusion, threshold dedup, PIN migration/lockout, codec limits, forecasts and zero-denominator metrics. |
| DB / migrations | Fresh v16, representative supported older backups, corrupted/truncated files and interruption. Open/close and integrity checks. Compare opening and final balances, linked references and row counts before/after. Include SQLite/JSON and CSV-specific expectations. |
| Widget and navigation | Guard all routes, PIN/bio fallback, forms and bulk transactions, calendar, account grid, dark/light, large fonts, localization, TalkBack and deliberate empty/error states. |
| Android device | Install fresh and upgrade test release; airplane mode ledger; permissions denied/re-enabled; alarm fallback, reboot, DST and month boundary; widget/shortcut auth; QR scan; share/open generated PDFs. |
| Optional integrations | Staging Drive auth revocation, partner isolation and credential revocation, chunks/replay/conflicts/size limits and rate limiting, Gemini consent/check fallback. Verify core stays functional during simulated outage. |
| Performance and distribution | Measure on representative mid-range Android device with sample and large ledgers. Verify signed artifact, checksum, release notes and compatible upgrade/recovery path. |

Concrete reconciliation fixture: open Bank at ₹10,000 and Credit Card at ₹0 with ₹20,000 limit. Buy ₹1,000 on the card, then pay ₹600 from Bank to Card as a transfer. Bank must end at ₹9,400, Card at −₹400, available credit at ₹19,600, and expense total at ₹1,000. The ₹600 payment must not increase spend. Repeat with the expense excluded from budget, after edit/delete, and after backup/restore. Evidence: [test suite](https://github.com/SaiSurya-06/MoneyManager-App/tree/b03bd19/test).

## 15. Scaling

Index measured account/date, type/date and category/date query paths as needed after examining SQLite query plans. Use pagination or bounded reads on long lists, aggregate SQL where practical and move costly reports/analytics or parsing off the UI thread. Benchmark cold start, ledger reads, bulk entry, month rollover, large PDFs and restore on 1k/10k/100k synthetic rows. Record device specs and latency/memory results, then agree thresholds before release. Avoid unbounded projections or import buffers. For remote scale, replace JSON writes and process-local quota counters with durable transactional storage and shared limits, shard by room if proven necessary and run tests for concurrent publication. Use bounded history/retention appropriate to partner snapshots.

## 16. And more — execution plan and release checklist

1. **Foundation.** Pin source, toolchain and Android target. Inventory reachable screens, routes, database versions, formats and tests. Set up synthetic INR fixtures, schema bootstrap/migrations and reproducible CI.
2. **Ledger parity.** Deliver local auth, setup, accounts/categories, transaction CRUD/bulk/templates/filters, transfers, recurrence and credit cards. Pass the reconciliation fixture and archive/upgrade tests.
3. **User workflows.** Build Dashboard, budgets/Money Map/weekly check-in, goals/debts, analytics, local assistant, PDF exports, reminders, settings, help and Android surfaces. Verify parity by F01–F16 including denied permissions.
4. **Data portability.** Build backup/restore, offline partner sharing, validation, reconciliation and recovery. Test actual upgrade from representative older backups and isolate personal from partner views.
5. **Opt-in integrations.** Implement the optional sync, Drive and Gemini adapters as separate toggles. Add credentials, consent, quota handling, configuration docs and deployment verification where enabled. Keep dev/staging fixtures synthetic.
6. **Release handoff.** Deliver source, lockfile, synthetic fixtures, PR/CI results, signed APK and checksum from the approved pipeline, known issues and upgrade/recovery instructions. Record F01–F16 acceptance, performance measurements, privacy flows for exports and third parties, accessibility checks and any unresolved scope. Release gate: no known accounting or restore corruption, no authentication bypass, and a verified upgrade/recovery path.

**Decisions for the build record.** Android-first and INR as a primary acceptance currency with existing currency selection preserved. Offline features are release-critical. Integrations are parity features whose activation depends on provider configuration and consent. Keep actual app theme/color tokens from the repository. Clarify household/profile data isolation before claiming separate ledgers. Record release ownership, package/signing choice, retention, optional telemetry and server hosting choices.

**Coverage check.** Sections 1–16 map in order to all 16 reference-image topics: system design, system architecture, frontend, APIs & backend logic, databases & storage, auth & permissions, hosting & cloud, CI/CD & version control, security, rate limiting, caching & CDN, error tracking & logs, monitoring & alerts, testing, scaling, and more. The final section includes implementation order, accessibility, privacy, migration/recovery and release handoff.
