/// Approved SQLite Schema v1 DDL definitions for all 18 tables.
///
/// Every monetary field is stored strictly as integer minor units (paise).
/// All foreign keys enforce referential integrity and profile isolation.
class SchemaV1 {
  static const int version = 1;

  static const List<String> createTablesSql = [
    // 1. PROFILES
    '''
    CREATE TABLE IF NOT EXISTS profiles (
      id TEXT PRIMARY KEY,
      name TEXT NOT NULL,
      type TEXT NOT NULL CHECK (type IN ('personal', 'business')),
      currency_code TEXT NOT NULL DEFAULT 'INR',
      currency_symbol TEXT NOT NULL DEFAULT '₹',
      is_active INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
    ''',

    // 2. ACCOUNTS
    '''
    CREATE TABLE IF NOT EXISTS accounts (
      id TEXT PRIMARY KEY,
      profile_id TEXT NOT NULL,
      name TEXT NOT NULL,
      type TEXT NOT NULL CHECK (type IN ('bank', 'credit_card', 'cash', 'e_wallet', 'savings', 'loan')),
      opening_balance INTEGER NOT NULL DEFAULT 0,
      current_balance INTEGER NOT NULL DEFAULT 0,
      credit_limit INTEGER,
      billing_day INTEGER,
      payment_due_day INTEGER,
      color_hex TEXT NOT NULL,
      icon_key TEXT NOT NULL,
      is_archived INTEGER NOT NULL DEFAULT 0,
      display_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
    );
    ''',

    // 3. CATEGORIES
    '''
    CREATE TABLE IF NOT EXISTS categories (
      id TEXT PRIMARY KEY,
      profile_id TEXT NOT NULL,
      name TEXT NOT NULL,
      type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
      icon_key TEXT NOT NULL,
      color_hex TEXT NOT NULL,
      is_system INTEGER NOT NULL DEFAULT 0,
      is_active INTEGER NOT NULL DEFAULT 1,
      display_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
    );
    ''',

    // 4. SUBCATEGORIES
    '''
    CREATE TABLE IF NOT EXISTS subcategories (
      id TEXT PRIMARY KEY,
      category_id TEXT NOT NULL,
      name TEXT NOT NULL,
      icon_key TEXT NOT NULL,
      display_order INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
    );
    ''',

    // 5. TRANSACTIONS
    '''
    CREATE TABLE IF NOT EXISTS transactions (
      id TEXT PRIMARY KEY,
      profile_id TEXT NOT NULL,
      source_account_id TEXT NOT NULL,
      destination_account_id TEXT,
      category_id TEXT,
      subcategory_id TEXT,
      type TEXT NOT NULL CHECK (type IN ('income', 'expense', 'transfer')),
      amount INTEGER NOT NULL CHECK (amount > 0),
      fee INTEGER NOT NULL DEFAULT 0 CHECK (fee >= 0),
      currency_code TEXT NOT NULL DEFAULT 'INR',
      transaction_date TEXT NOT NULL,
      note TEXT,
      is_recurring INTEGER NOT NULL DEFAULT 0,
      recurrence_rule_id TEXT,
      is_split INTEGER NOT NULL DEFAULT 0,
      deduct_from_budget INTEGER NOT NULL DEFAULT 1,
      is_reconciled INTEGER NOT NULL DEFAULT 0,
      is_excluded_from_analytics INTEGER NOT NULL DEFAULT 0,
      person_tag TEXT,
      attachment_path TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (source_account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
      FOREIGN KEY (destination_account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
      FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
      FOREIGN KEY (subcategory_id) REFERENCES subcategories(id) ON DELETE SET NULL
    );
    ''',

    // 6. SPLIT ALLOCATIONS
    '''
    CREATE TABLE IF NOT EXISTS split_allocations (
      id TEXT PRIMARY KEY,
      transaction_id TEXT NOT NULL,
      category_id TEXT NOT NULL,
      subcategory_id TEXT,
      amount INTEGER NOT NULL CHECK (amount > 0),
      note TEXT,
      created_at TEXT NOT NULL,
      FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE,
      FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
      FOREIGN KEY (subcategory_id) REFERENCES subcategories(id) ON DELETE SET NULL
    );
    ''',

    // 7. TRANSACTION TAGS
    '''
    CREATE TABLE IF NOT EXISTS transaction_tags (
      transaction_id TEXT NOT NULL,
      tag TEXT NOT NULL,
      PRIMARY KEY (transaction_id, tag),
      FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE
    );
    ''',

    // 8. TRANSACTION TEMPLATES
    '''
    CREATE TABLE IF NOT EXISTS transaction_templates (
      id TEXT PRIMARY KEY,
      profile_id TEXT NOT NULL,
      name TEXT NOT NULL,
      source_account_id TEXT NOT NULL,
      destination_account_id TEXT,
      category_id TEXT,
      subcategory_id TEXT,
      type TEXT NOT NULL CHECK (type IN ('income', 'expense', 'transfer')),
      amount INTEGER,
      note TEXT,
      created_at TEXT NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (source_account_id) REFERENCES accounts(id) ON DELETE CASCADE
    );
    ''',

    // 9. RECURRING RULES
    '''
    CREATE TABLE IF NOT EXISTS recurring_rules (
      id TEXT PRIMARY KEY,
      profile_id TEXT NOT NULL,
      source_account_id TEXT NOT NULL,
      destination_account_id TEXT,
      category_id TEXT,
      subcategory_id TEXT,
      type TEXT NOT NULL CHECK (type IN ('income', 'expense', 'transfer')),
      amount INTEGER NOT NULL CHECK (amount > 0),
      frequency TEXT NOT NULL CHECK (frequency IN ('daily', 'weekly', 'biweekly', 'monthly', 'quarterly', 'yearly')),
      start_date TEXT NOT NULL,
      end_date TEXT,
      next_due_date TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1,
      auto_record INTEGER NOT NULL DEFAULT 0,
      note TEXT,
      created_at TEXT NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (source_account_id) REFERENCES accounts(id) ON DELETE RESTRICT
    );
    ''',

    // 10. RECURRING OCCURRENCES
    '''
    CREATE TABLE IF NOT EXISTS recurring_occurrences (
      id TEXT PRIMARY KEY,
      rule_id TEXT NOT NULL,
      occurrence_date TEXT NOT NULL,
      transaction_id TEXT,
      status TEXT NOT NULL CHECK (status IN ('generated', 'skipped', 'pending')),
      created_at TEXT NOT NULL,
      UNIQUE (rule_id, occurrence_date),
      FOREIGN KEY (rule_id) REFERENCES recurring_rules(id) ON DELETE CASCADE,
      FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE SET NULL
    );
    ''',

    // 11. MONTHLY BUDGETS
    '''
    CREATE TABLE IF NOT EXISTS monthly_budgets (
      id TEXT PRIMARY KEY,
      profile_id TEXT NOT NULL,
      month_year TEXT NOT NULL, -- YYYY-MM
      total_planned_income INTEGER NOT NULL DEFAULT 0,
      total_budget_limit INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE (profile_id, month_year),
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
    );
    ''',

    // 12. CATEGORY BUDGET ALLOCATIONS
    '''
    CREATE TABLE IF NOT EXISTS category_budget_allocations (
      id TEXT PRIMARY KEY,
      budget_id TEXT NOT NULL,
      category_id TEXT NOT NULL,
      allocated_amount INTEGER NOT NULL CHECK (allocated_amount >= 0),
      rollover_amount INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE (budget_id, category_id),
      FOREIGN KEY (budget_id) REFERENCES monthly_budgets(id) ON DELETE CASCADE,
      FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
    );
    ''',

    // 13. SAVINGS GOALS
    '''
    CREATE TABLE IF NOT EXISTS savings_goals (
      id TEXT PRIMARY KEY,
      profile_id TEXT NOT NULL,
      name TEXT NOT NULL,
      target_amount INTEGER NOT NULL CHECK (target_amount > 0),
      current_amount INTEGER NOT NULL DEFAULT 0 CHECK (current_amount >= 0),
      target_date TEXT,
      color_hex TEXT NOT NULL,
      icon_key TEXT NOT NULL,
      is_completed INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
    );
    ''',

    // 14. SAVINGS GOAL CONTRIBUTIONS
    '''
    CREATE TABLE IF NOT EXISTS savings_goal_contributions (
      id TEXT PRIMARY KEY,
      goal_id TEXT NOT NULL,
      transaction_id TEXT,
      amount INTEGER NOT NULL,
      contribution_date TEXT NOT NULL,
      note TEXT,
      created_at TEXT NOT NULL,
      FOREIGN KEY (goal_id) REFERENCES savings_goals(id) ON DELETE CASCADE,
      FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE SET NULL
    );
    ''',

    // 15. LOANS AND DEBTS
    '''
    CREATE TABLE IF NOT EXISTS loans_debts (
      id TEXT PRIMARY KEY,
      profile_id TEXT NOT NULL,
      person_name TEXT NOT NULL,
      type TEXT NOT NULL CHECK (type IN ('lent', 'borrowed')),
      initial_amount INTEGER NOT NULL CHECK (initial_amount > 0),
      remaining_amount INTEGER NOT NULL CHECK (remaining_amount >= 0),
      due_date TEXT,
      note TEXT,
      is_settled INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
    );
    ''',

    // 16. DEBT PAYMENTS
    '''
    CREATE TABLE IF NOT EXISTS debt_payments (
      id TEXT PRIMARY KEY,
      loan_id TEXT NOT NULL,
      transaction_id TEXT,
      amount INTEGER NOT NULL CHECK (amount > 0),
      payment_date TEXT NOT NULL,
      note TEXT,
      created_at TEXT NOT NULL,
      FOREIGN KEY (loan_id) REFERENCES loans_debts(id) ON DELETE CASCADE,
      FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE SET NULL
    );
    ''',

    // 17. APP SETTINGS
    '''
    CREATE TABLE IF NOT EXISTS app_settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
    ''',

    // 18. AUDIT LOGS
    '''
    CREATE TABLE IF NOT EXISTS audit_logs (
      id TEXT PRIMARY KEY,
      profile_id TEXT NOT NULL,
      action TEXT NOT NULL,
      entity_type TEXT NOT NULL,
      entity_id TEXT NOT NULL,
      payload_json TEXT,
      timestamp TEXT NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
    );
    '''
  ];

  static const List<String> createIndexesSql = [
    'CREATE INDEX IF NOT EXISTS idx_accounts_profile ON accounts(profile_id, is_archived);',
    'CREATE INDEX IF NOT EXISTS idx_categories_profile ON categories(profile_id, type);',
    'CREATE INDEX IF NOT EXISTS idx_subcategories_category ON subcategories(category_id);',
    'CREATE INDEX IF NOT EXISTS idx_transactions_profile_date ON transactions(profile_id, transaction_date DESC);',
    'CREATE INDEX IF NOT EXISTS idx_transactions_source_acc ON transactions(source_account_id);',
    'CREATE INDEX IF NOT EXISTS idx_transactions_dest_acc ON transactions(destination_account_id);',
    'CREATE INDEX IF NOT EXISTS idx_transactions_category ON transactions(category_id);',
    'CREATE INDEX IF NOT EXISTS idx_split_allocations_txn ON split_allocations(transaction_id);',
    'CREATE INDEX IF NOT EXISTS idx_recurring_rules_due ON recurring_rules(is_active, next_due_date);',
    'CREATE INDEX IF NOT EXISTS idx_monthly_budgets_lookup ON monthly_budgets(profile_id, month_year);',
    'CREATE INDEX IF NOT EXISTS idx_savings_goals_profile ON savings_goals(profile_id, is_completed);',
    'CREATE INDEX IF NOT EXISTS idx_loans_debts_profile ON loans_debts(profile_id, is_settled);',
    'CREATE INDEX IF NOT EXISTS idx_audit_logs_timestamp ON audit_logs(profile_id, timestamp DESC);',
  ];
}
