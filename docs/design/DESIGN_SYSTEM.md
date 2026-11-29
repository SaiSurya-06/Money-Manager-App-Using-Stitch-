# Money Manager V2 — Google Stitch Design System Specification

This specification defines the exact design tokens, color palettes, typography scale, spacing grid, component standards, and accessibility criteria for the application.

---

## 1. Color Palette & Tonal Hierarchy

### 1.1 Brand & Accent Tokens
- **Primary Brand Accent:** `#F5B800` (Google Stitch Golden Yellow)
- **On-Primary:** `#1A1A1A` (High-contrast dark charcoal for text and icons placed on gold surfaces)
- **Primary Container (Light):** `#FFF4D4`
- **Primary Container (Dark):** `#3A2E00`

### 1.2 Dark Mode Tonal Surfaces (Charcoal Slate)
- **Background:** `#121212` (True deep slate background)
- **Surface (Level 1):** `#1E1E1E` (Cards, list items, sheets)
- **Surface Container (Level 2):** `#252525` (Hovered cards, inputs, secondary blocks)
- **Surface Container High (Level 3):** `#2D2D2D` (Dialogs, elevated menus, chips)
- **Outline / Border:** `#383838` (Subtle 1dp card borders and dividers)
- **Text Primary:** `#FFFFFF` (High emphasis, 87% opacity equivalent)
- **Text Secondary:** `#A0A0A0` (Medium emphasis, 60% opacity)
- **Text Tertiary / Disabled:** `#6E6E6E` (38% opacity)

### 1.3 Light Mode Tonal Surfaces (Crisp Off-White)
- **Background:** `#F8F9FA` (Soft off-white canvas)
- **Surface (Level 1):** `#FFFFFF` (Clean white cards, sheets)
- **Surface Container (Level 2):** `#F1F3F5` (Inputs, secondary container)
- **Surface Container High (Level 3):** `#E9ECEF` (Interactive chips, active tabs)
- **Outline / Border:** `#DEE2E6` (Light subtle card borders)
- **Text Primary:** `#1A1A1A` (Near black, high contrast)
- **Text Secondary:** `#6C757D` (Neutral secondary text)
- **Text Tertiary / Disabled:** `#ADB5BD`

### 1.4 Semantic Financial Colors
| Semantic State | Light Value | Dark Value | Purpose |
|---|---|---|---|
| **Income / Positive** | `#00C853` | `#00E676` | Credits, savings growth, positive cash flow. |
| **Expense / Negative** | `#D32F2F` | `#FF5252` | Debits, overspending, liabilities. |
| **Transfer / Neutral** | `#1E88E5` | `#42A5F5` | Account-to-account movements, rebalancing. |
| **Warning / Alert** | `#FFA000` | `#FFB300` | 80% budget threshold, approaching card limit. |

---

## 2. Typography Scale (Inter Font Family)

All typography uses **Inter** with fallbacks to system sans-serif:

| Style Name | Weight | Size (sp) | Line Height | Tracking | Usage |
|---|---|---|---|---|---|
| `displayLarge` | Bold (700) | 32 | 40 | -0.5 | Hero Net Worth display |
| `headlineMedium` | SemiBold (600) | 24 | 32 | 0 | Screen top headers |
| `titleLarge` | SemiBold (600) | 20 | 28 | 0.15 | Section titles, card headers |
| `titleMedium` | Medium (500) | 16 | 24 | 0.15 | Account names, transaction titles |
| `bodyLarge` | Regular (400) | 16 | 24 | 0.5 | Explanatory text, forms |
| `bodyMedium` | Regular (400) | 14 | 20 | 0.25 | Descriptions, table details |
| `labelLarge` | SemiBold (600) | 14 | 20 | 0.1 | Button labels, chip text |
| `labelSmall` | Medium (500) | 11 | 16 | 0.5 | Micro badges, status timestamps |

---

## 3. Spacing Grid (4dp / 8dp Base Scale)

- `AppSpacing.xxs` = `2.0`
- `AppSpacing.xs`  = `4.0`
- `AppSpacing.sm`  = `8.0`
- `AppSpacing.md`  = `16.0` (Standard content padding)
- `AppSpacing.lg`  = `24.0` (Section spacing)
- `AppSpacing.xl`  = `32.0` (Page separation)
- `AppSpacing.xxl` = `48.0` (Hero layout padding)

---

## 4. Corner Radii & Elevation

- `AppRadii.xs`   = `4.0`  (Micro badges, progress bar caps)
- `AppRadii.sm`   = `8.0`  (Inputs, action buttons, chips)
- `AppRadii.md`   = `12.0` (Cards, list tiles)
- `AppRadii.lg`   = `16.0` (Financial summary cards, modal sheets)
- `AppRadii.xl`   = `24.0` (Bottom sheet top corners, dialogs)
- `AppRadii.full` = `999.0` (Pill buttons, circular avatars)

---

## 5. Indian Currency (INR) Formatting Rules

- Currency Symbol: **₹** (`\u20B9`).
- Minor Unit: **Paise** (`1 Rupee = 100 Paise`).
- Indian Digit Grouping: Format using `en_IN` rules (`₹1,23,456.78` rather than western millions `₹123,456.78`).
- Positive / Negative formatting:
  - Income: `+₹12,500.00` in emerald green.
  - Expense: `-₹3,200.50` in crimson red.
  - Zero / Neutral: `₹0.00` in secondary text.

---

## 6. Accessibility & Touch Targets

- Minimum touch target: **48 x 48 dp** for all clickable items.
- Contrast ratio: Minimum **4.5:1** for regular text, **3:1** for large text and icons against surface backgrounds.
- High-contrast Golden Yellow button text is always dark charcoal (`#1A1A1A`) for readability.
