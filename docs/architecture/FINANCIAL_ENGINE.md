# Money Manager V2 — Financial Engine Specification

## 1. Core Principles of the Calculation Engine

The financial engine is an isolated, authoritative, deterministic Dart domain service. It guarantees zero floating-point drift, transfer conservation, and accurate credit card liability accounting.

---

## 2. Mathematical Invariants & Rules

### 2.1 Integer Minor Units (Paise)
- **Invariant:** All financial calculations operate on `int` (64-bit integer) representing paise.
- Conversion to display currency is strictly a presentation-layer operation:
  $$\text{Rupees} = \frac{\text{Paise}}{100}$$
- Rounding occurs only during final division operations using half-up Banker's rounding.

### 2.2 Account Balances & Ledger Invariant
For any standard asset account $A$ (Bank, Cash, Savings, Investment):
$$\text{Current Balance}(A) = \text{Opening Balance}(A) + \sum \text{Income}(A) - \sum \text{Expenses}(A) + \sum \text{Transfers In}(A) - \sum \text{Transfers Out}(A)$$

### 2.3 Transfer Conservation Law
Every transfer transaction pair $(T_{\text{out}}, T_{\text{in}})$ satisfies:
$$\text{Amount}(T_{\text{out}}) = \text{Amount}(T_{\text{in}})$$
$$\Delta \text{Net Worth}_{\text{Transfer}} = 0$$
Transfers are never categorized as Income or Expense.

### 2.4 Credit Card Accounting
- **Purchase:**
  - Increases credit card liability: $\text{Balance}_{\text{Card}} \leftarrow \text{Balance}_{\text{Card}} - \text{Amount}$
  - Records category expense.
  - $\Delta \text{Net Worth} = -\text{Amount}$.
- **Card Payment / Settlement:**
  - Executed as a Transfer: Bank Account $\rightarrow$ Credit Card Account.
  - $\text{Balance}_{\text{Bank}} \leftarrow \text{Balance}_{\text{Bank}} - \text{Amount}$
  - $\text{Balance}_{\text{Card}} \leftarrow \text{Balance}_{\text{Card}} + \text{Amount}$ (reducing liability towards 0).
  - $\Delta \text{Net Worth} = 0$.
  - **No Expense is double-counted.**
- **Available Credit & Utilization:**
  $$\text{Available Credit} = \text{Credit Limit} - |\text{Outstanding Balance}|$$
  $$\text{Utilization Percentage} = \frac{|\text{Outstanding Balance}|}{\text{Credit Limit}} \times 100$$

### 2.5 Net Worth Calculation
$$\text{Net Worth} = \sum \text{Asset Account Balances} - \sum |\text{Credit Card Liabilities}| - \sum \text{Debts Owed by Me}$$

### 2.6 Money Map Budget Engine & Daily Rollover
- **Budget Variance:**
  $$\text{Variance} = \text{Allocated Amount} - \text{Actual Spent}$$
- **Threshold Alerts:**
  - Warning alert triggered at $\ge 80\%$ of category allocation.
  - Breach alert triggered at $\ge 100\%$.
- **Daily Rollover Formula:**
  For day $d$ with $D$ total days in month ($d \in [1, D]$):
  $$\text{Daily Safe-to-Spend}(d) = \frac{\text{Remaining Monthly Budget}(d)}{D - d + 1}$$
  Any unspent amount on day $d$ rolls over seamlessly into day $d+1$.

---

## 3. Screen Calculation Dependency Map

| Screen | Required Metrics | Authoritative Engine Function |
|---|---|---|
| **Dashboard** | Total Net Worth, Monthly Income, Monthly Expense, Credit Card Utilization | `calculateNetWorth()`, `calculateMonthlyTotals(yearMonth)`, `calculateCreditUtilization()` |
| **Ledger** | Running Account Balance, Filtered Period Sums | `calculateRunningBalance(accountId)`, `aggregateFilteredTotals(filterCriteria)` |
| **Accounts** | Asset Total, Liability Total, Individual Card Utilization | `calculateAssetSummary()`, `calculateAccountBalances()` |
| **Money Map** | Category Allocation Variance, Daily Rollover, Safe-to-Spend | `calculateBudgetVariance(budgetId)`, `calculateDailyRollover(yearMonth, day)` |
| **Analytics** | Cash Runway, Burn Rate, Period-over-Period Delta | `calculateBurnRate(months)`, `calculateRunway(liquidAssets, burnRate)` |
