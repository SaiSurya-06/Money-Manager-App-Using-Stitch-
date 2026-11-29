# ADR-003: SQLite Schema v1 with Integer Minor Units (Paise)

## Status
Accepted

## Context
Financial calculations using IEEE 754 floating-point types (`double`) suffer from precision drift (e.g. `0.1 + 0.2 = 0.30000000000000004`). In fintech, even fractional paise errors accumulate into reconciliation failures.

## Decision
1. All monetary values are stored in SQLite strictly as 64-bit signed integers representing minor units (`amount_paise INTEGER NOT NULL`).
2. Greenfield SQLite schema starts at **Version 1** with versioned incremental migrations.

## Consequences
- **Pros:**
  - 100% exact mathematical operations (addition, subtraction, summation).
  - Clean database indexing on integer columns.
  - Zero rounding drift during cross-account transfers.
- **Cons:**
  - Requires explicit multiplication / division by 100 at the UI boundary.
