/// Authoritative SQLite Schema v1 DDL definitions for Money Manager V2.
///
/// Standards:
/// - All monetary fields are 64-bit signed integer minor units (`*_paise INTEGER NOT NULL`).
/// - All timestamps are UTC epoch milliseconds (`INTEGER NOT NULL`).
/// - Foreign keys enforced on every connection (`PRAGMA foreign_keys = ON;`).
class SchemaV1 {
  static const int version = 1;

  static const List<String> createTablesSql = [
    // 1. PROFILES
    '''
    CREATE TABLE IF NOT EXISTS profiles (
      id TEXT PRIMARY KEY NOT NULL,
      name TEXT NOT NULL,
      profile_type TEXT NOT NULL DEFAULT 'personal' CHECK (profile_type IN ('personal', 'business')),
      default_currency TEXT NOT NULL DEFAULT 'INR',
      is_active INTEGER NOT NULL DEFAULT 1,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL
    );
    ''',

    // 2. ACCOUNTS
    '''
    CREATE TABLE IF NOT EXISTS accounts (
      id TEXT PRIMARY KEY NOT NULL,
      profile_id TEXT NOT NULL,
      name TEXT NOT NULL,
      account_type TEXT NOT NULL CHECK (account_type IN ('bank', 'cash', 'credit_card', 'savings', 'investment')),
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
    ''',

    // 3. CREDIT CARD METADATA
    '''
    CREATE TABLE IF NOT EXISTS credit_card_metadata (
      account_id TEXT PRIMARY KEY NOT NULL,
      credit_limit_paise INTEGER NOT NULL CHECK (credit_limit_paise >= 0),
      billing_cycle_day INTEGER NOT NULL CHECK (billing_cycle_day BETWEEN 1 AND 31),
      payment_due_day INTEGER NOT NULL CHECK (payment_due_day BETWEEN 1 AND 31),
      minimum_due_percentage REAL NOT NULL DEFAULT 5.0,
      FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE CASCADE
    );
    ''',

    // 4. CATEGORIES
    '''
    CREATE TABLE IF NOT EXISTS categories (
      id TEXT PRIMARY KEY NOT NULL,
      profile_id TEXT NOT NULL,
      name TEXT NOT NULL,
      category_type TEXT NOT NULL CHECK (category_type IN ('income', 'expense')),
      icon_name TEXT NOT NULL,
      color_hex TEXT NOT NULL,
      is_system_default INTEGER NOT NULL DEFAULT 0,
      is_archived INTEGER NOT NULL DEFAULT 0,
      sort_order INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
    );
    ''',

    // 5. SUBCATEGORIES
    '''
    CREATE TABLE IF NOT EXISTS subcategories (
      id TEXT PRIMARY KEY NOT NULL,
      category_id TEXT NOT NULL,
      name TEXT NOT NULL,
      is_archived INTEGER NOT NULL DEFAULT 0,
      sort_order INTEGER NOT NULL DEFAULT 0,
      FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE CASCADE
    );
    ''',

    // 6. TRANSACTIONS
    '''
    CREATE TABLE IF NOT EXISTS transactions (
      id TEXT PRIMARY KEY NOT NULL,
      profile_id TEXT NOT NULL,
      account_id TEXT NOT NULL,
      destination_account_id TEXT,
      category_id TEXT,
      subcategory_id TEXT,
      transaction_type TEXT NOT NULL CHECK (transaction_type IN ('income', 'expense', 'transfer')),
      amount_paise INTEGER NOT NULL CHECK (amount_paise > 0),
      fee_paise INTEGER NOT NULL DEFAULT 0 CHECK (fee_paise >= 0),
      timestamp INTEGER NOT NULL,
      title TEXT,
      note TEXT,
      tags_json TEXT,
      person_tag TEXT,
      receipt_image_path TEXT,
      is_private INTEGER NOT NULL DEFAULT 0,
      deduct_from_budget INTEGER NOT NULL DEFAULT 1,
      is_split INTEGER NOT NULL DEFAULT 0,
      is_reconciled INTEGER NOT NULL DEFAULT 1,
      is_excluded_from_analytics INTEGER NOT NULL DEFAULT 0,
      recurrence_rule_id TEXT,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
      FOREIGN KEY (destination_account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
      FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
      FOREIGN KEY (subcategory_id) REFERENCES subcategories(id) ON DELETE SET NULL
    );
    ''',

    // 7. SPLIT ALLOCATIONS
    '''
    CREATE TABLE IF NOT EXISTS split_allocations (
      id TEXT PRIMARY KEY NOT NULL,
      transaction_id TEXT NOT NULL,
      category_id TEXT NOT NULL,
      subcategory_id TEXT,
      amount_paise INTEGER NOT NULL CHECK (amount_paise > 0),
      note TEXT,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE,
      FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT,
      FOREIGN KEY (subcategory_id) REFERENCES subcategories(id) ON DELETE SET NULL
    );
    ''',

    // 8. TRANSFERS
    '''
    CREATE TABLE IF NOT EXISTS transfers (
      id TEXT PRIMARY KEY NOT NULL,
      profile_id TEXT NOT NULL,
      transaction_id TEXT NOT NULL UNIQUE,
      from_account_id TEXT NOT NULL,
      to_account_id TEXT NOT NULL,
      amount_paise INTEGER NOT NULL CHECK (amount_paise > 0),
      fee_paise INTEGER NOT NULL DEFAULT 0 CHECK (fee_paise >= 0),
      timestamp INTEGER NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE CASCADE,
      FOREIGN KEY (from_account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
      FOREIGN KEY (to_account_id) REFERENCES accounts(id) ON DELETE RESTRICT
    );
    ''',

    // 9. TRANSACTION TEMPLATES
    '''
    CREATE TABLE IF NOT EXISTS transaction_templates (
      id TEXT PRIMARY KEY NOT NULL,
      profile_id TEXT NOT NULL,
      name TEXT NOT NULL,
      account_id TEXT NOT NULL,
      destination_account_id TEXT,
      category_id TEXT,
      subcategory_id TEXT,
      transaction_type TEXT NOT NULL CHECK (transaction_type IN ('income', 'expense', 'transfer')),
      default_amount_paise INTEGER,
      default_note TEXT,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
      FOREIGN KEY (destination_account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
      FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT
    );
    ''',

    // 10. RECURRING RULES
    '''
    CREATE TABLE IF NOT EXISTS recurring_rules (
      id TEXT PRIMARY KEY NOT NULL,
      profile_id TEXT NOT NULL,
      account_id TEXT NOT NULL,
      destination_account_id TEXT,
      category_id TEXT,
      subcategory_id TEXT,
      transaction_type TEXT NOT NULL CHECK (transaction_type IN ('income', 'expense', 'transfer')),
      amount_paise INTEGER NOT NULL CHECK (amount_paise > 0),
      frequency TEXT NOT NULL CHECK (frequency IN ('daily', 'weekly', 'biweekly', 'monthly', 'quarterly', 'yearly')),
      start_date TEXT NOT NULL,
      end_date TEXT,
      next_due_date TEXT NOT NULL,
      is_active INTEGER NOT NULL DEFAULT 1,
      auto_record INTEGER NOT NULL DEFAULT 1,
      note TEXT,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE,
      FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE RESTRICT,
      FOREIGN KEY (destination_account_id) REFERENCES accounts(id) ON DELETE RESTRICT
    );
    ''',

    // 11. RECURRING OCCURRENCES
    '''
    CREATE TABLE IF NOT EXISTS recurring_occurrences (
      id TEXT PRIMARY KEY NOT NULL,
      rule_id TEXT NOT NULL,
      occurrence_date TEXT NOT NULL,
      transaction_id TEXT,
      status TEXT NOT NULL CHECK (status IN ('generated', 'skipped', 'pending')),
      created_at INTEGER NOT NULL,
      UNIQUE (rule_id, occurrence_date),
      FOREIGN KEY (rule_id) REFERENCES recurring_rules(id) ON DELETE CASCADE,
      FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE SET NULL
    );
    ''',

    // 12. BUDGETS
    '''
    CREATE TABLE IF NOT EXISTS budgets (
      id TEXT PRIMARY KEY NOT NULL,
      profile_id TEXT NOT NULL,
      year_month TEXT NOT NULL,
      total_planned_income_paise INTEGER NOT NULL DEFAULT 0,
      total_budget_limit_paise INTEGER NOT NULL DEFAULT 0,
      rollover_enabled INTEGER NOT NULL DEFAULT 1,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      UNIQUE (profile_id, year_month),
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
    );
    ''',

    // 13. BUDGET ALLOCATIONS
    '''
    CREATE TABLE IF NOT EXISTS budget_allocations (
      id TEXT PRIMARY KEY NOT NULL,
      budget_id TEXT NOT NULL,
      category_id TEXT NOT NULL,
      allocated_amount_paise INTEGER NOT NULL CHECK (allocated_amount_paise >= 0),
      rollover_amount_paise INTEGER NOT NULL DEFAULT 0,
      UNIQUE (budget_id, category_id),
      FOREIGN KEY (budget_id) REFERENCES budgets(id) ON DELETE CASCADE,
      FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE RESTRICT
    );
    ''',

    // 14. WEEKLY CHECKINS
    '''
    CREATE TABLE IF NOT EXISTS weekly_checkins (
      id TEXT PRIMARY KEY NOT NULL,
      budget_id TEXT NOT NULL,
      week_number INTEGER NOT NULL CHECK (week_number BETWEEN 1 AND 5),
      mood TEXT NOT NULL,
      reflection_notes TEXT,
      created_at INTEGER NOT NULL,
      FOREIGN KEY (budget_id) REFERENCES budgets(id) ON DELETE CASCADE
    );
    ''',

    // 15. SAVINGS GOALS
    '''
    CREATE TABLE IF NOT EXISTS savings_goals (
      id TEXT PRIMARY KEY NOT NULL,
      profile_id TEXT NOT NULL,
      name TEXT NOT NULL,
      target_amount_paise INTEGER NOT NULL CHECK (target_amount_paise > 0),
      current_saved_paise INTEGER NOT NULL DEFAULT 0 CHECK (current_saved_paise >= 0),
      target_date INTEGER,
      icon_name TEXT NOT NULL,
      color_hex TEXT NOT NULL,
      is_completed INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
    );
    ''',

    // 16. GOAL CONTRIBUTIONS
    '''
    CREATE TABLE IF NOT EXISTS goal_contributions (
      id TEXT PRIMARY KEY NOT NULL,
      goal_id TEXT NOT NULL,
      transaction_id TEXT,
      amount_paise INTEGER NOT NULL,
      timestamp INTEGER NOT NULL,
      note TEXT,
      FOREIGN KEY (goal_id) REFERENCES savings_goals(id) ON DELETE CASCADE,
      FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE SET NULL
    );
    ''',

    // 17. DEBTS
    '''
    CREATE TABLE IF NOT EXISTS debts (
      id TEXT PRIMARY KEY NOT NULL,
      profile_id TEXT NOT NULL,
      title TEXT NOT NULL,
      debt_type TEXT NOT NULL CHECK (debt_type IN ('owed_by_me', 'owed_to_me')),
      counterparty TEXT NOT NULL,
      total_amount_paise INTEGER NOT NULL CHECK (total_amount_paise > 0),
      remaining_balance_paise INTEGER NOT NULL CHECK (remaining_balance_paise >= 0),
      interest_rate_percent REAL NOT NULL DEFAULT 0.0,
      minimum_monthly_payment_paise INTEGER NOT NULL DEFAULT 0,
      due_date INTEGER,
      is_settled INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
    );
    ''',

    // 18. DEBT PAYMENTS
    '''
    CREATE TABLE IF NOT EXISTS debt_payments (
      id TEXT PRIMARY KEY NOT NULL,
      debt_id TEXT NOT NULL,
      transaction_id TEXT,
      amount_paise INTEGER NOT NULL CHECK (amount_paise > 0),
      timestamp INTEGER NOT NULL,
      note TEXT,
      FOREIGN KEY (debt_id) REFERENCES debts(id) ON DELETE CASCADE,
      FOREIGN KEY (transaction_id) REFERENCES transactions(id) ON DELETE SET NULL
    );
    ''',

    // 19. APP SETTINGS (Persistent Security Metadata & Preferences)
    '''
    CREATE TABLE IF NOT EXISTS app_settings (
      key TEXT PRIMARY KEY NOT NULL,
      value TEXT NOT NULL,
      updated_at INTEGER NOT NULL
    );
    ''',

    // 20. AI AUDIT LOG
    '''
    CREATE TABLE IF NOT EXISTS ai_audit_log (
      id TEXT PRIMARY KEY NOT NULL,
      profile_id TEXT NOT NULL,
      model_identifier TEXT NOT NULL,
      is_cloud_request INTEGER NOT NULL,
      user_consent_granted INTEGER NOT NULL,
      prompt_token_count INTEGER NOT NULL,
      proposal_id TEXT,
      proposal_status TEXT,
      timestamp INTEGER NOT NULL,
      FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
    );
    ''',
  ];

  static const List<String> createIndexesSql = [
    'CREATE INDEX IF NOT EXISTS idx_accounts_profile ON accounts(profile_id, is_archived);',
    'CREATE INDEX IF NOT EXISTS idx_categories_profile ON categories(profile_id, category_type);',
    'CREATE INDEX IF NOT EXISTS idx_subcategories_category ON subcategories(category_id);',
    'CREATE INDEX IF NOT EXISTS idx_tx_timestamp ON transactions(profile_id, timestamp DESC);',
    'CREATE INDEX IF NOT EXISTS idx_tx_account ON transactions(account_id);',
    'CREATE INDEX IF NOT EXISTS idx_tx_dest_account ON transactions(destination_account_id);',
    'CREATE INDEX IF NOT EXISTS idx_tx_category ON transactions(category_id);',
    'CREATE INDEX IF NOT EXISTS idx_split_allocations_txn ON split_allocations(transaction_id);',
    'CREATE INDEX IF NOT EXISTS idx_recurring_rules_due ON recurring_rules(is_active, next_due_date);',
    'CREATE INDEX IF NOT EXISTS idx_budgets_lookup ON budgets(profile_id, year_month);',
    'CREATE INDEX IF NOT EXISTS idx_savings_goals_profile ON savings_goals(profile_id, is_completed);',
    'CREATE INDEX IF NOT EXISTS idx_debts_profile ON debts(profile_id, is_settled);',
    'CREATE INDEX IF NOT EXISTS idx_ai_audit_timestamp ON ai_audit_log(profile_id, timestamp DESC);',
  ];
}
