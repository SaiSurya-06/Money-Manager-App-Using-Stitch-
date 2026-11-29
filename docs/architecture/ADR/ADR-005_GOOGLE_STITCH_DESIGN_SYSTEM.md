# ADR-005: Google Stitch Design System & Inter Typography

## Status
Accepted

## Context
The legacy application used standard Material Design widgets with generic themes. The new application requires a premium, bespoke fintech aesthetic defined by Google Stitch design specifications.

## Decision
1. Implement custom Stitch design tokens (`#F5B800` Golden Yellow, Charcoal Slate dark hierarchy, Crisp Off-white light hierarchy).
2. Standardize on **Inter** typography with strict 4dp spacing grid.
3. Build a reusable, atomic component library (`lib/shared/widgets/`).

## Consequences
- **Pros:**
  - High-end, distinctive visual identity tailored for finance management.
  - Consistent component usage across all 16 feature modules.
  - Full WCAG 2.1 AA accessibility compliance.
