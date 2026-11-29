# Money Manager V2 — SQLite Schema v1 Proposal

## 1. Schema Baseline Decision
The Greenfield application starts at **Schema Version 1**. Legacy databases from the reference repository (schema v16) are treated as import sources via a dedicated migration/import adapter rather than forcing the greenfield app to adopt legacy schema quirks.

---

## 2. Global Constraints & Standards
1. **Foreign Key Enforcement:** `PRAGMA foreign_keys = ON;` is executed on every database connection open.
2. **Monetary Representation:** Stored strictly as **64-bit signed integer minor units** (`amount_paise INTEGER NOT NULL`). For INR: `₹100.50` is stored as `10050`. Floating-point types are strictly forbidden for financial columns.
3. **Timestamps:** UTC epoch milliseconds (`INTEGER NOT NULL`) for deterministic sorting and time-zone conversions.
4. **Soft Deletion / Archival:** Financial accounts and categories support `is_archived INTEGER NOT NULL DEFAULT 0` to preserve transaction history integrity.
5. **Multi-Profile Partitioning:** Every record is scoped to a `profile_id` to ensure strict profile boundary isolation.

---

## 3. Entity-Relationship Blueprint (DDL)

```sql
-- 1. Profiles Table
CREATE TABLE profiles (
    id TEXT PRIMARY KEY NOT NULL,
    name TEXT NOT NULL,
    default_currency TEXT NOT NULL DEFAULT 'INR',
    is_active INTEGER NOT NULL DEFAULT 1,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL
);

-- 2. Accounts Table
CREATE TABLE accounts (
    id TEXT PRIMARY KEY NOT NULL,
    profile_id TEXT NOT NULL,
    name TEXT NOT NULL,
    account_type TEXT NOT NULL, -- 'bank', 'cash', 'credit_card', 'savings', 'investment'
    opening_balance_paise INTEGER NOT NULL DEFAULT 0,
    current_balance_paise INTEGER NOT NULL DEFAULT 0,
    currency TEXT NOT NULL DEFAULT 'INR',
    color_hex TEXT NOT NULL,
    icon_name TEXT NOT NULL,
    is_credit_card INTEGER NOT NULL DEFAULT 0,
    is_archived INTEGER NOT NULL DEFAULT 0,
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
);
CREATE INDEX idx_accounts_profile ON accounts(profile_id, is_archived);

-- 3. Credit Card Metadata Table
CREATE TABLE credit_card_metadata (
    account_id TEXT PRIMARY KEY NOT NULL,
    credit_limit_paise INTEGER NOT NULL,
    billing_cycle_day INTEGER NOT NULL, -- 1-31
    payment_due_day INTEGER NOT NULL,   -- 1-31
    minimum_due_percentage REAL NOT NULL DEFAULT 5.0,
    FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE CASCADE
);

-- 4. Categories Table
CREATE TABLE categories (
    id TEXT PRIMARY KEY NOT NULL,
    profile_id TEXT NOT NULL,
    name TEXT NOT NULL,
    category_type TEXT NOT NULL, -- 'income', 'expense'
    icon_name TEXT NOT NULL,
    color_hex TEXT NOT NULL,
    is_system_default INTEGER NOT NULL DEFAULT 0,
    is_archived INTEGER NOT NULL DEFAULT 0,
    sort_order INTEGER NOT NULL DEFAULT 0,
    created_at INTEGER NOT NULL,
    FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
);
CREATE INDEX idx_categories_profile ON categories(profile_id, category_type);

-- 5. Subcategories Table
CREATE TABLE subcategories (
    id TEXT PRIMARY KEY NOT NULL,
    category_id TEXT NOT NULL,
    name TEXT NOT NULL,
    is_archived INTEGER NOT NULL DEFAULT 0,
    sort_order INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
);

-- 6. Transactions Table
CREATE TABLE transactions (
    id TEXT PRIMARY KEY NOT NULL,
    profile_id TEXT NOT NULL,
    account_id TEXT NOT NULL,
    category_id TEXT, -- NULL for transfers
    subcategory_id TEXT,
    amount_paise INTEGER NOT NULL, -- Absolute value in minor units
    transaction_type TEXT NOT NULL, -- 'income', 'expense', 'transfer'
    timestamp INTEGER NOT NULL,
    note TEXT,
    tags TEXT, -- JSON array of string tags
    receipt_image_path TEXT,
    is_reconciled INTEGER NOT NULL DEFAULT 1,
    created_at INTEGER NOT NULL,
    updated_at INTEGER NOT NULL,
    FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE,
    FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
    FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
    FOREIGN KEY (subcategory_id) REFERENCES subcategories(id) ON DELETE SET NULL
);
CREATE INDEX idx_tx_timestamp ON transactions(profile_id, timestamp);
CREATE INDEX idx_tx_account ON transactions(account_id);
CREATE INDEX idx_tx_category ON transactions(category_id);

-- 7. Transfers Table (Atomic dual-entry link)
CREATE TABLE transfers (
    id TEXT PRIMARY KEY NOT NULL,
    from_transaction_id TEXT NOT NULL UNIQUE,
    to_transaction_id TEXT NOT NULL UNIQUE,
    from_account_id TEXT NOT NULL,
    to_account_id TEXT NOT NULL,
    amount_paise INTEGER NOT NULL,
    timestamp INTEGER NOT NULL,
    FOREIGN KEY (from_transaction_id) REFERENCES transactions(id) ON DELETE CASCADE,
    FOREIGN KEY (to_transaction_id) REFERENCES transactions(id) ON DELETE CASCADE,
    FOREIGN KEY (from_account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
    FOREIGN KEY (to_account_id) REFERENCES accounts(id) ON DELETE RESTRICT
);

-- 8. Transaction Templates Table
CREATE TABLE transaction_templates (
    id TEXT PRIMARY KEY NOT NULL,
    profile_id TEXT NOT NULL,
    name TEXT NOT NULL,
    account_id TEXT NOT NULL,
    category_id TEXT NOT NULL,
    default_amount_paise INTEGER,
    default_note TEXT,
    FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE,
    FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
    FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT
);

-- 9. Budgets Table
CREATE TABLE budgets (
    id TEXT PRIMARY KEY NOT NULL,
    profile_id TEXT NOT NULL,
    year_month TEXT NOT NULL, -- 'YYYY-MM'
    total_planned_income_paise INTEGER NOT NULL,
    total_budget_limit_paise INTEGER NOT NULL,
    rollover_enabled INTEGER NOT NULL DEFAULT 1,
    created_at INTEGER NOT NULL,
    FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE,
    UNIQUE(profile_id, year_month)
);

-- 10. Budget Category Allocations Table
CREATE TABLE budget_allocations (
    id TEXT PRIMARY KEY NOT NULL,
    budget_id TEXT NOT NULL,
    category_id TEXT NOT NULL,
    allocated_amount_paise INTEGER NOT NULL,
    rollover_amount_paise INTEGER NOT NULL DEFAULT 0,
    FOREIGN KEY (budget_id) REFERENCES budgets(id) ON DELETE CASCADE,
    FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
    UNIQUE(budget_id, category_id)
);

-- 11. Weekly Check-Ins Table
CREATE TABLE weekly_checkins (
    id TEXT PRIMARY KEY NOT NULL,
    budget_id TEXT NOT NULL,
    week_number INTEGER NOT NULL, -- 1-5
    mood TEXT NOT NULL, -- 'great', 'on_track', 'stressed', 'overspent'
    reflection_notes TEXT,
    created_at INTEGER NOT NULL,
    FOREIGN KEY (budget_id) REFERENCES budgets(id) ON DELETE CASCADE
);

-- 12. Savings Goals Table
CREATE TABLE savings_goals (
    id TEXT PRIMARY KEY NOT NULL,
    profile_id TEXT NOT NULL,
    name TEXT NOT NULL,
    target_amount_paise INTEGER NOT NULL,
    current_saved_paise INTEGER NOT NULL DEFAULT 0,
    target_date INTEGER,
    icon_name TEXT NOT NULL,
    color_hex TEXT NOT NULL,
    is_completed INTEGER NOT NULL DEFAULT 0,
    created_at INTEGER NOT NULL,
    FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
);

-- 13. Goal Contributions Table
CREATE TABLE goal_contributions (
    id TEXT PRIMARY KEY NOT NULL,
    goal_id TEXT NOT NULL,
    transaction_id TEXT, -- Optional link to ledger expense/transfer
    amount_paise INTEGER NOT NULL,
    timestamp INTEGER NOT NULL,
    note TEXT,
    FOREIGN KEY (goal_id) REFERENCES savings_goals(id) ON DELETE CASCADE,
    FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE SET NULL
);

-- 14. Debts & Loans Table
CREATE TABLE debts (
    id TEXT PRIMARY KEY NOT NULL,
    profile_id TEXT NOT NULL,
    title TEXT NOT NULL,
    debt_type TEXT NOT NULL, -- 'owed_by_me', 'owed_to_me'
    counterparty TEXT NOT NULL,
    total_amount_paise INTEGER NOT NULL,
    remaining_balance_paise INTEGER NOT NULL,
    interest_rate_percent REAL NOT NULL DEFAULT 0.0,
    minimum_monthly_payment_paise INTEGER NOT NULL DEFAULT 0,
    due_date INTEGER,
    is_settled INTEGER NOT NULL DEFAULT 0,
    created_at INTEGER NOT NULL,
    FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
);

-- 15. Debt Payments Table
CREATE TABLE debt_payments (
    id TEXT PRIMARY KEY NOT NULL,
    debt_id TEXT NOT NULL,
    transaction_id TEXT,
    amount_paise INTEGER NOT NULL,
    timestamp INTEGER NOT NULL,
    note TEXT,
    FOREIGN KEY (debt_id) REFERENCES debts(id) ON DELETE CASCADE,
    FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE SET NULL
);

-- 16. Generated Reports Audit Table
CREATE TABLE generated_reports (
    id TEXT PRIMARY KEY NOT NULL,
    profile_id TEXT NOT NULL,
    report_type TEXT NOT NULL, -- 'income_expense_a4', 'budget_performance_a4'
    month_year TEXT NOT NULL,
    file_path TEXT NOT NULL,
    file_size_bytes INTEGER NOT NULL,
    checksum_sha256 TEXT NOT NULL,
    generated_at INTEGER NOT NULL,
    FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
);

-- 17. Partner Snapshots Table (Read-only isolation)
CREATE TABLE partner_snapshots (
    id TEXT PRIMARY KEY NOT NULL,
    profile_id TEXT NOT NULL,
    partner_identifier TEXT NOT NULL,
    snapshot_payload_json TEXT NOT NULL, -- Encrypted or signed JSON
    imported_at INTEGER NOT NULL,
    FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
);

-- 18. AI Governance Audit Log Table
CREATE TABLE ai_audit_log (
    id TEXT PRIMARY KEY NOT NULL,
    profile_id TEXT NOT NULL,
    model_identifier TEXT NOT NULL,
    is_cloud_request INTEGER NOT NULL,
    user_consent_granted INTEGER NOT NULL,
    prompt_token_count INTEGER NOT NULL,
    proposal_id TEXT,
    proposal_status TEXT, -- 'pending', 'approved', 'rejected'
    timestamp INTEGER NOT NULL,
    FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
);
```
