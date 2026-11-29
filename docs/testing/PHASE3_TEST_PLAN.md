# Money Manager V2 — Phase 3 Test Plan

## 1. Scope
Phase 3 testing validates the foundational building blocks of the application:
1. Google Stitch Design System tokens (Light & Dark theme palettes, typography, contrast).
2. Indian Rupee (INR) currency formatting with minor unit (paise) conversion and Indian digit grouping (`en_IN`).
3. Reusable UI components rendering in both Light and Dark modes.
4. GoRouter five-tab application shell navigation, tab switching, and fallback routes.
5. Retention of Phase 2 AI Governance unit tests.

---

## 2. Test Cases

| Test Case ID | Test Target | Verification Objective | Expected Outcome |
|---|---|---|---|
| `TC-P3-TH-01` | `AppTheme.darkTheme` | Verifies dark mode theme data generation. | Correct background (`#121212`), surface (`#1E1E1E`), and gold primary accent (`#F5B800`). |
| `TC-P3-TH-02` | `AppTheme.lightTheme` | Verifies light mode theme data generation. | Correct background (`#F8F9FA`), surface (`#FFFFFF`), and dark text contrast. |
| `TC-P3-CUR-01` | `CurrencyFormatter.formatPaise` | Formats integer paise into Rupee string with Indian grouping. | `12345678` paise formats to `₹1,23,456.78`. |
| `TC-P3-CUR-02` | `CurrencyFormatter.formatPaise` | Formats negative paise with sign and currency symbol. | `-50000` paise formats to `-₹500.00`. |
| `TC-P3-UI-01` | `AppButton` | Primary button renders with gold background and charcoal text. | Gold background color, responds to taps, displays child text. |
| `TC-P3-UI-02` | `AppCard` | Card renders with appropriate elevation, borders, and padding. | Rounded corners (12dp), correct surface background. |
| `TC-P3-NAV-01` | `AppRouter` | Verifies initial route is `/dashboard`. | Dashboard screen is displayed with active Dashboard tab. |
| `TC-P3-NAV-02` | `AppRouter` | Verifies switching tabs updates active route. | Tapping Ledger tab navigates to `/ledger`. |
| `TC-P3-NAV-03` | `AppRouter` | Verifies theme switcher toggle works. | Toggling theme in More changes app `ThemeMode`. |
| `TC-P2-AI-01..08`| `AiPrivacyGuard` / `Policy` | Retains all original Phase 2 AI governance tests. | 100% passed. |
