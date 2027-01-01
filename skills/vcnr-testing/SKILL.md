---
name: vcnr-testing
description: VCNR's testing rules for every project on any tech stack, from unit tests up. Read BEFORE writing or changing tests and before calling any feature done. Covers the layer order (unit, integration and API, frontend component, end-to-end, live smoke), coverage floors (higher for money, tax, auth, payments), golden and property tests for calculations, API tests through the real validation and dependency-injection pipeline against a real test database, contract tests between frontend and API, user-centred component tests with network-level API mocks, browser e2e at 375 and 1440 px, accessibility, visual regression, performance and load tests, security tests (IDOR as a second user), UI/UX verification (a click sweep of every button and link per role with writes blocked, a measured uniformity audit, a memory probe), test data isolation, and why a check that cannot run is a failure.
---

# VCNR testing

Every change goes through the layers **in this order**; each answers a different
question and none replaces another. The rules hold on every stack; the project's
own CLAUDE.md or project skill names the tools and commands and wins where it
differs. Tools below are examples only. Android and iOS apps add the layers,
device matrix and release gates in `vcnr-mobile-testing`.

| Layer | Question | Example tools (pick the stack's own) |
|---|---|---|
| 1. Unit | Is this function right? | JUnit, xUnit or NUnit, pytest, Jest or Vitest, go test, PHPUnit |
| 2. Integration and API | Is the module wired: real DI, real validation, real DB? | the framework's in-process test host (e.g. Spring Boot test, ASP.NET WebApplicationFactory, Supertest, httpx + pytest, httptest), Testcontainers |
| 3. Frontend component | Does the screen behave for a user? | Testing Library (React, Vue, Angular), Flutter widget tests, Espresso or XCTest UI, plus network-level mocks (MSW, WireMock, the framework's HTTP test double) |
| 4. End-to-end | Does the journey work in a browser or on a device? | Playwright, Cypress or Selenium; Detox, Maestro or Appium on mobile |
| 5. Smoke | Does the PRODUCT behave, on a running server, as a real seeded user? | script against the live API |
| Extra | Accessibility, visual, performance, security | axe, e2e screenshots, k6, Gatling or JMeter, Lighthouse |

## 1. Unit tests

- Pure domain functions and services with dependencies mocked at the boundary
  (DB, queue, HTTP, AI, storage), not deep inside.
- **Golden tests** for every calculation that matters (fees, tax, discounts,
  round-off, grades, payroll): input files with expected outputs to the last
  minor unit, reviewed by a human once and then frozen. When two stacks compute
  the same thing (server and client), they share one set of golden files.
- **Property tests** (for example jqwik, FsCheck, Hypothesis, fast-check, gopter)
  for invariants: totals reconcile, rounded splits sum to the rounded total,
  state machines never reach an invalid state, parse(format(x)) == x.
- One behaviour per test, named as a sentence; arrange-act-assert; no logic in
  tests; no sleeping (fake or injected clocks and timers).
- Coverage floors: **80%** business logic overall; **95%** for money, tax, auth
  and permissions; **100%** of branches for payment verification, refunds,
  payouts and ledger posting. Coverage is a floor, not the goal: assert outcomes.

## 2. Integration and API tests

- Boot the real application or module in process (real dependency-injection
  container, real global middleware, filters, guards and error handlers) and
  call it over HTTP. Unit tests that construct a guard or middleware by hand
  cannot see ordering or wiring mistakes; these can.
- **Use the real validation pipeline and the real request models (DTOs)** so
  client payloads that the server would reject are caught (contract drift has
  shipped dead features).
- Real database (the same engine as production, not an in-memory substitute) in a
  dedicated test database or schema built by the same migration runner as
  production; each test in a transaction rolled back, or cleaned up after each
  test. Avoid updating shared seed rows (a row lock held for the whole run blocks
  other suites).
- For every endpoint test: success shape and envelope, validation 422, 401
  without token, 403 for the wrong role, 404 for another tenant's or another
  owner's record, 409 for in-use deletes, pagination meta.
- Mock only third parties (payment gateway, SMS, AI) with recorded fixtures and
  known signatures; never call live providers.

## 3. Contract tests

- Frontend and mobile request and response types come from the shared schema or
  OpenAPI; a test validates real API responses against the schema, and the
  client's request payloads against the server's request models.
- When a page reads a field, the contract test proves the API sends it.

## 4. Frontend component tests

- Query by role and label (what the user sees, as Testing Library and its
  equivalents do), never by class or test-id unless unavoidable. Test behaviour,
  not implementation.
- Mock the API at the network level, including error responses: assert a failed
  load shows an error, not an empty state.
- Cover: loading, empty, error, success, validation messages, permission-hidden
  actions, confirm dialogs, toasts on write.
- i18n: load translations the way production does (do not preload everything,
  or missing-bundle bugs hide); fail on raw translation keys in the output.
- Automated accessibility check (for example axe) inside component tests for
  interactive components.

## 5. End-to-end

- Use a browser e2e runner (for example Playwright, Cypress or Selenium), and a
  device runner for native mobile.
- Critical journeys per role: sign in, open a list, search, create, view, edit,
  a state change, delete, sign out; plus the money journeys end to end.
- Run at **375 px and 1440 px**; assert no horizontal scroll
  (`scrollWidth <= clientWidth`) and screenshot both.
- Stable selectors (role, label), auto-waiting, no fixed sleeps; seed data via
  API or fixtures, never by clicking through setup.
- Visual regression snapshots for key screens in light and dark themes.

## 6. Smoke tests (live)

- A script that signs in as real seeded users of each role and hits every route
  on a running server, including the permission matrix (allowed and refused).
- It starts with the schema drift check. A check that cannot run (server down,
  missing seed, skipped step) is a **failure**, never a silent skip.
- Extend the smoke matrix **last**, after unit and integration pass, for every
  new route.
- Smokes never damage real data: use dedicated accounts, snapshot and restore any
  setting they change, delete only rows created since the run started, and guard
  each cleanup step so one failure does not leave the rest undone.

## 7. Security tests

- IDOR: for each per-user resource, request it as a peer in the same group, a
  different owner and a different tenant: expect 403/404.
- Authorisation matrix test generated from the route list: every route x every
  role, compared against the expected table.
- Public-route allowlist test; middleware and guard order test; webhook tests
  with tampered signature, stale timestamp and replayed event id.
- Injection and XSS payloads in text fields of the main forms.

## 8. Performance and load

- Bundle-size and FCP budgets in the build (see `vcnr-frontend-engineering`).
- Load test for the hot endpoints (for example k6, Gatling, JMeter or Locust;
  target set by the project, e.g. 500 concurrent users, p95 under the latency
  targets in `vcnr-api-layer`).
- Query-count assertions on list endpoints (no N+1) where the stack allows.

## 9. UI/UX verification (every role, every control)

Unit, API and e2e tests prove the paths someone thought to write. These prove
the rest: every button and link a person can reach, and that the interface is
uniform. Run them on the production build, as each real role, before "done".

- **Click sweep.** For every role, on every page in their menu plus the first
  record behind each list, click every button and follow every internal link.
  - Intercept and block every write (POST, PUT, PATCH, DELETE to the API, except
    sign-in and token refresh) and record it as proof the button is wired. This
    makes the sweep safe on real data.
  - A button must visibly do something: navigate, open a dialog, menu or new
    tab, toggle `aria-expanded`, change the page, download a file, or send a
    write. A button that does nothing, throws, logs an error, makes a failing
    call or opens a native `alert/confirm/prompt` is a failure. Skip options
    already selected (`aria-pressed/aria-selected="true"`, `aria-current`).
  - A followed link must not reach the not-found page, bounce to home or
    sign-in (index routes that forward a role to its home are fine), render
    blank, show an error, make a failing call or show a raw i18n key.
  - Read every finding before fixing: a harness false positive (a download it
    cannot see, a redirect by design) is fixed in the harness, never by
    weakening the check.
- **Measured uniformity audit.** On every route, read computed styles, not
  screenshots: page heading size and weight, filled and outlined button colour,
  radius and weight, field height, card radius, page container and gutters.
  Each must have ONE value app-wide; every outlier is a defect to fix in the
  shared class or token, not locally.
- **Screenshot review** at 375 and 1440 px for spacing, alignment and
  placement, plus the phone checks: 44 px targets, 16 px field text, no
  sideways scroll (`scrollWidth <= clientWidth`).
- **Memory probe.** Visit every page twice in one tab (or every screen twice in
  one app session), logging heap size, DOM or view node count and event
  listeners after each: they must stay flat. A long session that grows is a
  leak someone using the app all day will hit.
- **One heavy browser suite at a time.** On a small machine a crashed headless
  browser is an environment result, not an app result: reproduce the page alone
  before blaming it, and never run test suites alongside a browser sweep.

## 10. Rules for every test change

- A bug fix starts with a failing test that reproduces it.
- Never weaken an assertion, skip a test or raise a budget to get green; fix the
  cause or report the failure honestly with its output.
- Tests are deterministic: fixed clock, seeded randomness, no order dependence.
- Compare timestamps against the clock that wrote them (DB vs app clock).
- Finally verify the built artifact runs (production build served and opened in a
  browser or installed on a device); green tests are not proof the product
  works.
