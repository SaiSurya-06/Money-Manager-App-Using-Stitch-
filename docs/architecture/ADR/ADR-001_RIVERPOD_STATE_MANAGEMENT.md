# ADR-001: Riverpod for Application State Management

## Status
Accepted

## Context
Money Manager V2 requires a reactive, testable, and compile-time safe state management framework that supports multi-layer clean architecture without tight coupling to the Flutter widget tree.

## Decision
We adopt **Riverpod** (`flutter_riverpod`) as the universal state management and dependency injection engine.

## Consequences
- **Pros:**
  - Compile-time safe dependencies (no `ProviderNotFoundException`).
  - Native support for asynchronous data streams via `AsyncValue`.
  - Seamless test overrides without mocking the entire widget tree.
  - Automatic disposal of off-screen state via `.autoDispose`.
- **Cons:**
  - Requires developers to learn `ref.watch` and `ConsumerWidget` paradigms.
