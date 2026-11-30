---
name: ecto-development
description: Use when adding or reviewing Ecto schemas, migrations, queries, changesets, associations, ownership boundaries, seeds, or data-integrity tests.
---

# Ecto Development

Enforce invariants at the changeset and database layers, and enforce ownership at the context/query boundary.

## Schema and changeset

- For ordinary text fields, use `:string` in `Ecto.Schema`; migrations choose `:string` or `:text`. Enum fields follow the convention below.
- Cast only user-editable fields. Set trusted ownership or system fields such as `user_id`, status transitions, and audit values explicitly from trusted context.
- In changeset implementation code, use `Ecto.Changeset.get_field/2` for the effective value and `Ecto.Changeset.get_change/2` only when behavior must distinguish a submitted change from existing data. Never use Access syntax such as `changeset[:field]`.
- Do not pass unsupported options such as `allow_nil` to `validate_number/3`; validations run only for present non-nil changes unless presence is separately required.
- Mirror important uniqueness and referential invariants with database constraints and translate them through changeset constraint functions.

## Enum convention

- Persist enum fields as `:string` columns; never use native PostgreSQL enums or integer-backed mappings.
- Declare allowed values using `Ecto.Enum` in schemas and cast through changesets, not validation only in the UI.
- Use atom lists (which dump to strings) or explicit string mappings. Defaults are strings in migrations and corresponding atoms in schemas.
- Check generator output: `enum` syntax is allowed when it generates string storage and `Ecto.Enum`.
- Test accepted values, rejection of unknown values, and persistence/loading.

```elixir
# Migration
add :construction_standard, :string, null: false
# Schema
field :construction_standard, Ecto.Enum, values: [:low, :normal, :high]
```

## Schema documentation and tests

- Give every schema module an ExDoc-compatible `@moduledoc` that explains what the schema represents, why it matters to the domain, and its principal invariants and relationships. Do not use `@moduledoc false` for domain schemas.
- Define and document `@type t :: %__MODULE__{...}` for every schema. Include the schema's real persisted and construction states, including `nil` where the database or lifecycle permits it.
- Define one documented type alias for every schema field represented in `t()`. Each `@typedoc` explains the field's domain meaning and relevant nullability or lifecycle state, while its `@type` holds the complete value type. Reference only those aliases from `t()`; do not inline field types there (for example, use `stripe_product_id: stripe_product_id()`, not `stripe_product_id: String.t() | nil`).
- Give every public changeset function an ExDoc `@doc` that states its purpose. When the project includes `:ex_doc`, or the user explicitly requests executable documentation, add `iex>` examples and `doctest SchemaModule` to the schema's test module.
- Give every public changeset function a precise spec such as `@spec changeset(t(), map()) :: Ecto.Changeset.t()`. Context functions that accept or return schemas must reference `Schema.t()` in their specs.
- Database-backed doctests run from a test module using the project's `DataCase` and SQL Sandbox. Keep examples self-contained and generate deterministic unique values so they remain isolated.
- Create a dedicated `*_test.exs` module for every schema. Cover the valid changeset and every distinct observable behavior: each required field, validation and exact boundary, normalization, database constraint, declared association, default, protected/non-cast field, and public changeset variant. Internal branches with identical public results do not require duplicate cases.
- When a test must prove which values were recorded as changes, assert against the changes map directly, such as `assert changeset.changes.name == "Elixir Patterns"` and `assert changeset.changes.slug == "elixir-patterns"`. Do not call `Ecto.Changeset.get_change/2` for these assertions.
- Test every declared database constraint both as a translated changeset error and by proving the database rejects an invalid direct operation. Keep exhaustive schema tests even when context tests cover the same happy path.

## Context and ownership

- Keep persistence and business validation in context functions rather than templates or controllers.
- For user-scoped resources, accept `current_scope` (`Accounts.Scope`) first and apply it to list, get, create, update, and delete operations.
- Query ownership before returning the record. Avoid fetching globally by ID and checking ownership afterward when that reveals existence or risks a missed check.
- Derive foreign ownership fields from the trusted scope, never submitted params.
- Give system/admin bypasses separate explicit APIs with tests; do not silently disable scope filters.

## Queries and associations

- Preload associations before templates or serializers access them; avoid hidden per-row queries.
- Select only the fields and preloads needed for the caller when result volume matters.
- Use composable query functions for filters and authorization boundaries.
- Import `Ecto.Query` and required helpers explicitly in seeds or standalone data scripts.

## Migrations

- Add foreign keys, nullability, indexes, and database constraints that match the domain invariants.
- Add unique indexes for uniqueness guarantees; use composite indexes when uniqueness is scoped by an owner or tenant.
- Choose `on_delete` behavior deliberately rather than relying on an accidental default.
- Keep migrations reversible when practical. For irreversible data transformations, document the recovery path and verify a backup or rollback strategy before execution.
- Review the target environment and database before migrate, rollback, reset, or drop operations.

## Verification

When ExDoc is present, run schema doctests. Run dedicated schema tests for valid changes, validation errors, database constraints, association behavior, and query shape. For scoped resources, include own-resource, other-user/tenant, missing-resource, and explicit admin/system cases. Verify rejected operations do not mutate data.
