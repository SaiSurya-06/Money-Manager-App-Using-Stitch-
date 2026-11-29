# ADR-002: GoRouter for Declarative Shell Navigation

## Status
Accepted

## Context
The application requires a persistent five-tab bottom navigation shell (Dashboard, Ledger, Accounts, Money Map, More) that preserves tab scroll position and state, handles deep links, supports Android physical back buttons, and enforces authentication route guards.

## Decision
We adopt **GoRouter** (`go_router`) utilizing `StatefulShellRoute.indexedStack`.

## Consequences
- **Pros:**
  - Standardized declarative routing with type-safe URL matching.
  - State preservation across tab switches without rebuilding view trees.
  - Centralized redirect logic for authentication and PIN verification.
- **Cons:**
  - Complex nested routes require careful path modeling.
