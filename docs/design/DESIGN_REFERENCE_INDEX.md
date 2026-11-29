# Money Manager V2 — Design Reference Index

This document maps all approved Google Stitch design specifications, layout structures, and tokens to corresponding Flutter feature modules.

---

## 1. Primary Screen & Destination Map

| Stitch Screen Destination | Target Route | Purpose | Key Stitch Components | Flutter Module |
|---|---|---|---|---|
| **Dashboard** | `/dashboard` | Executive financial health overview, current net worth, card balances, quick actions. | Header card, Net Worth Pill, Income vs Expense mini-bar, Recent Activity list, Quick Add FAB. | `features/dashboard/presentation/screens/dashboard_screen.dart` |
| **Ledger** | `/ledger` | Chronological transaction register with search, type/date/category filtering. | Search Bar, Filter Chips (Income, Expense, Transfer), Sticky Date Headers, Transaction List Tile, Summary Header. | `features/ledger/presentation/screens/ledger_screen.dart` |
| **Accounts** | `/accounts` | Unified account balances, interactive tilt cards, credit utilization meters. | 3D Perspective Tilt Card, Account List Item, Add Account Action, Total Assets vs Liabilities Header. | `features/accounts/presentation/screens/accounts_screen.dart` |
| **Money Map** | `/money-map` | Comprehensive budgeting system with 4 lifecycle tabs (Plan, Track, Adjust, Review). | Segmented 4-Tab Control, Progress Bars, Daily Rollover Calendar, Alert Badges (80%/100%), Safe-to-Spend Callout. | `features/money_map/presentation/screens/money_map_screen.dart` |
| **More** | `/more` | Centralized feature hub, settings, partner sharing, reports, guide, theme switcher. | Hub Section Headers, Icon Grid / List Tiles, Theme Switcher Card, App Version Footer, Security PIN Action. | `features/more/presentation/screens/more_screen.dart` |
| **Component Gallery** | `/gallery` | Development-only showcase of all Stitch tokens, typography, and atomic widgets. | Buttons, Cards, Inputs, Chips, Bottom Sheet trigger, Dialog trigger, Theme switch toggle. | `features/gallery/presentation/screens/component_gallery_screen.dart` |

---

## 2. Interactive & Modal Elements

| Component | Trigger | Stitch Visual Specifications | Flutter Implementation |
|---|---|---|---|
| **Transaction Entry Sheet** | Bottom Navigation FAB | Draggable bottom sheet, amount hero display with integer keypad, category selector chips. | `showModalBottomSheet` with `AppBottomSheet` wrapper |
| **Account Tilt Card** | Accounts Tab Carousel | 16:9 card ratio, gradient surface, metallic chip visual, dynamic sensor-based tilt on gesture. | Custom `Transform` widget with perspective matrix |
| **Category Selector** | Transaction Entry | Grid of circular icons with color rings and badge indicators. | `Wrap` with `AppCategoryChip` |
| **Confirmation Dialog** | Destructive Actions (Delete, Wipe) | Centered modal with red accent action, secondary outline cancel, explicit action warning. | `showDialog` with `AppConfirmationDialog` |
| **Weekly Check-In** | Money Map -> Review | Mood selector (emojis/icons), spend variance cards, reflective notes input. | Scrollable form sheet with validation |
