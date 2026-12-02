# Orçamento real Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans.

**Goal:** Implementar orçamento real e sua integração com a decisão.
**Architecture:** Budgets owns scoped project budget inputs; Estimate calculates exact decimal amounts using worksheet references. Budget LiveView composes summary, cost details and editable parameters. Project owns optional capital; Decisions reads budget output.
**Tech Stack:** Elixir, Ecto/PostgreSQL, Phoenix LiveView, Money, Decimal.
**Spec:** docs/superpowers/specs/2026-12-02-orcamento-real.md

## Global Constraints
- No personal imports, new packages, JavaScript hooks or changes to app layout.
- Use worksheet reference values, not claims of current market quotes.
- Preserve exact calculations until display, own-resource scoping and saved-value summaries.

## Review Focus
- Wrong reference by state or standard: exercise all region/standard combinations.
- Rounding accumulation: verify worksheet total644114.707348 and zero costs.
- Missing capital versus0: require distinct missing, sufficient and shortfall states.
- Cross-owner, stale tab and first-save races: rejection with readable recovery.
- Land double count or wait recommendation: decision integration tests.

## Task 1 — Domain
Files: budgets.ex, budgets/budget.ex, budgets/estimate.ex, migration,
projects/project.ex, project forms, tests.
- [x] Tests first for formulas, enums, amounts, integrity and scoped access.
- [x] Implement optional project capital and budget defaults/rules.
- [x] Focused tests pass.

## Task 2 — UI and integration
Files: project_budget_live/{index.ex,index.html.heex,components.ex}, app.css,
router, project details, decisions context/calculation/components, tests/fixtures.
- [x] Write navigation, autosave, invalid edit, concurrent save, reference and comparison journeys.
- [x] Implement source-aware UI and update construction/recommendation states.
- [x] Verify real browser desktop/mobile; remove QA-only data after checking.

## Task 3 — Release
- [x] Fresh mix precommit, 100% coverage.
- [x] Independent review and resolve actionable findings.
- [x] Update existing PR after verification.

## Ledger
- Branch caminho starts at7d5c3b3, PR35 open; integrate budget into same requested feature.

## Validation
- `mix precommit`: 321 tests, zero failures, 100% coverage; Credo and Dialyzer passed.
- Browser: source sample total R$644,114.71; 390px viewport without horizontal overflow; autosave survived reload. Temporary QA account removed.
- Independent review: missing land warning moved beside construction amount; no remaining findings.
