# Casa em Dia agent instructions

Casa em Dia is an Elixir 1.18 application built with Phoenix 1.7, LiveView, Ecto, Tailwind CSS 3, and PostgreSQL.

## Project facts

- Reuse the existing Finch HTTP client; Req is not installed.
- Persist enum fields as `:string` columns and declare allowed values with `Ecto.Enum` in schemas. Never use native PostgreSQL enums or integer-backed enum mappings.
- Inspect `lib/casa_em_dia_web/router.ex` before placing routes; preserve existing pipelines and live sessions.
- Authentication assigns `current_scope` (`Accounts.Scope`) through UserAuth. Pass the scope first to owned-resource contexts; access the account through `current_scope.user`. Phoenix 1.7 generators require manual scoping despite the configured scope metadata.
- Preserve the app.html.heex layout. Shared components are grouped into CoreComponents, FormComponents, InputComponents, FeedbackComponents, ModalComponents and DataComponents; import them through CasaEmDiaWeb.
- There is no JavaScript test runner or hook registry yet; add them with the first custom hook and wire their tests into CI.
- Run `mix precommit` before reporting Elixir/Phoenix work complete.
- The precommit alias runs in MIX_ENV=test and requires PostgreSQL. See docs/HARNESS.md.

## Skill routing

Read every applicable skill before changing code. Tasks often require more than one skill.

- Use `$elixir-development` for Elixir modules, OTP, concurrency, Mix commands, and general Elixir code review.
- Use `$phoenix-development` for Phoenix routes, function components, HEEx, layouts, inputs, icons, Tailwind, and frontend assets.
- Use `$phoenix-authentication` for authentication, authorization, protected routes, `live_session`, `current_scope`, and scoped context APIs.
- Use `$phoenix-liveview` for LiveViews, navigation, socket state, streams, events, LiveComponents, and forms.
- Use `$phoenix-js-hooks` whenever adding or changing `phx-hook`, colocated hooks, `assets/js` hook code, client-owned DOM, or client/server events.
- Use `$phoenix-liveview-testing` for LiveView tests, HEEx selectors, form interactions, navigation, stream assertions, and hook markup integration.
- Use `$ecto-development` for schemas, migrations, queries, changesets, associations, ownership fields, seeds, and data-integrity tests.

## UI standard

Follow [docs/UI.md](docs/UI.md) for visual tokens, component reuse, accessible forms, responsive layouts, and Portuguese product copy.

## Working agreement

- Follow the user's requested scope and preserve unrelated changes.
- Prefer existing project patterns and dependencies.
- Add stable DOM IDs to interactive elements and test targets.
- LiveView tests interact through `live`, `element`, `form` and rendered DOM/navigation. Never call application contexts or Repo for assertions; fixtures establish Given state only. Group LiveView scenarios in `describe` by user journey or QA behavior, not by callback names. Use readable scenario titles and explicit form inputs. Exercise navigation through the actual links or submit buttons (`element`/`render_click`, or `form`/`put_submitter`/`render_submit`); assert both the destination URL and visible content. Direct `render_patch` is only for explicit URL manipulation scenarios, never a substitute for testing navigation controls. Express DOM hierarchy with Emmet-style planning and executable CSS selectors.
- Run the narrowest relevant checks while iterating, then the project completion checks above.

- Keep estimates, quotations, contracts and payments distinct.
- Do not infer verified documents or completed work from uploaded files alone.
- Never commit private property documents, personal spreadsheets or secrets.
