# Decisão de caminho Implementation Plan

> **For agentic workers:** Use superpowers:executing-plans, task by task.

**Goal:** Implementar o mockup aprovado com referências vivas de Terreno e Ambientes.
**Architecture:** Decisions owns a project decision, calculations and scoped persistence. LiveView orchestrates an autosave form; page-local function components render the approved layout.
**Tech Stack:** Elixir, Phoenix LiveView, Ecto, PostgreSQL, Money, Decimal, existing CSS.
**Spec:** docs/superpowers/specs/2026-12-02-decisao-caminho.md

## Global Constraints
- Current branch caminho; area is its dependency. Do not alter private data.
- Keep current_scope first, existing authenticated live session and shared inputs.
- Enum strings, unique project relation, foreign-key cascade, optimistic locking.
- Construir and final recommendation pending; no artificial zero for missing data.

## Review Focus
- Missing sources versus legitimate zero: context/calculation and UI tests.
- Source tampering: protected read-only references tested in context/UI.
- Changes in source data: reload through navigation must show fresh values.
- Invalid autosave and stale tabs: preserve prior record, explicit errors.
- Ownership: anonymous, foreign, missing project read/write/navigation tests.

## Task 1: Domain and persistence
Files: decisions.ex, decisions/decision.ex, decisions/comparison.ex,
projects/project.ex, create_project_decisions migration; matching context/schema tests.
Interfaces: get_decision(scope, project), change_decision(scope, decision, attrs),
save_decision(scope, decision, attrs), references(scope, project),
Comparison.calculate(decision, references, project).
- [x] Add failing tests for casts, constraints, source references, formula amounts and ownership.
- [x] Implement schema, migration, context and calculation with no duplicated reference fields.
- [x] Run focused domain tests.

## Task 2: User journey
Files: project_decision_live/index.ex, index.html.heex, components.ex;
router.ex, project_live/show.html.heex, app.css, fixture, LiveView tests.
- [x] Add failing user journeys for navigation, autosave, invalid input, source links and concurrent tabs.
- [x] Implement approved UI, existing inputs and stable DOM IDs; use readonly fields for references.
- [x] Run focused LiveView tests, then inspect desktop and 390px layout.

## Task 3: Verification
- [x] Update release migration assertion; run mix precommit, preserving 100% coverage.
- [x] Review entire delta against spec and resolve findings.

## Ledger
- Dependency area fast-forwarded into caminho (04f84d3).
- User explicitly chose pending construction estimates instead of manual temporary inputs.

- Task 1 complete: schema/context/calculation tests passed, source fields protected.
- Task 2 complete: 7 LiveView journeys passed; browser verified desktop and 390px, autosave after reload, read-only references, no overflow.
- Task 3 complete: mix precommit passed with 311 tests, 0 failures, 100% coverage.
- Review finding resolved: display project_id conflict when two draft tabs race on first save; regression observed red then green. Independent reviewer confirmed resolution.
- Temporary QA account and associated project data removed; existing user records preserved.
