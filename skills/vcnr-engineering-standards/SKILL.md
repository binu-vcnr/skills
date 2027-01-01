---
name: vcnr-engineering-standards
description: VCNR's engineering standards and per-screen definition of done, for every project on any tech stack (web, mobile, backend, database). Read BEFORE building or changing any module, screen, list, form, dashboard, report, API endpoint, migration, or anything that touches money (prices, quotes, invoices, fees, discounts, tax, ledgers, payroll, payouts). Covers no N+1, server pagination (10), server search and debounced typeaheads, uniform cards and pages, in-app confirms, create-to-view, edit and delete with integrity, write acknowledgement, fast aggregated reports, 375 px no-horizontal-scroll, exact decimal money with explicit round-off, and drill-down dashboards. If the project has its own CLAUDE.md or standards skill, read that too: it adds the stack specifics and wins where they differ.
---

# VCNR engineering standards

These are **acceptance criteria**, not advice: a screen or endpoint that breaks
one is not done. They apply to every VCNR project, whatever the stack.

**Precedence:** the project's CLAUDE.md and any project-level standards skill
win over this file where they disagree (they know the stack, the tenancy model
and the shared component names). Where a project says nothing, this file holds.
The names used below (components, packages, tools) describe a role; each
project maps them to its own stack.

## 0. The VCNR skill set

This file is the hub. Read the layer skills for the work in hand:

| Group | Skill | Read before |
|---|---|---|
| Frontend | `vcnr-frontend-design` | any visual work: identity, tokens, fluid type and space, 4 px grid, responsive, motion, a11y, uniform controls and announced state |
| Frontend | `vcnr-frontend-engineering` | screens, routes, data hooks, forms, i18n, budgets, mobile, honest UI (no mock controls, no faked data, copy, validation wording, CSV) |
| API / logic | `vcnr-api-layer` | endpoints, services, DTOs, middleware and guards, jobs, reusable functions |
| Database | `vcnr-database-design` | tables, migrations, indexes, views, triggers, functions, slow queries |
| Security | `vcnr-security` | auth, permissions, uploads, webhooks, secrets, AI prompts |
| Testing | `vcnr-testing` | any test, and before calling anything done; UI/UX verification (click sweep per role, uniformity audit, memory probe) |
| Architecture | `vcnr-microservices` | new services, events, queues, cross-service calls |
| Domain | `vcnr-india-gst` | GST, GSTIN, tax invoices, returns |
| Domain | `vcnr-pii-compliance` | personal data, consent, children, export, erasure |
| Domain | `vcnr-payments` | gateways, webhooks, refunds, payouts, reconciliation |
| Mobile | `vcnr-mobile` | any Android or iOS app work: server-driven UI shell and registry, native-only features, platform conventions, offline sync, releases and over-the-air updates |
| Mobile | `vcnr-mobile-testing` | mobile tests and release gates: contract tests across app versions, device matrix, offline, permissions, lifecycle, TalkBack and VoiceOver |
| Data | `vcnr-analytics` | analytics, insights or AI: global search, chatbot (ask first), RAG and vectors, dashboards, recommendations, forecasts, the Intelli-planner |
| Data | `vcnr-reporting` | any report or export: date range and filters, pagination with full totals, Excel and PDF, views and rollups |
| Data | `vcnr-setup-templates` | masters, imports, seed data, setup wizard: standard data packs, Excel import templates, validate-preview-commit |
| Delivery | `vcnr-video-production` | narrated demo and training videos recorded from the product: script shape, voice, sync proof, toolchain setup, long batches |

## 1. The standards

| # | Standard | What it means |
|---|---|---|
| 1 | **No N+1 queries** | One query per list, joined or batched (`WHERE id IN (...)` or an array parameter), never a query per row. Fix any N+1 you touch in the same commit. |
| 2 | **Server pagination, page size 10** | Every list endpoint takes `page` and `limit` (default 10, max 50) and returns the total count. The client never loads a whole table to page or filter it. Page and filters live in the URL (or the screen's route state on mobile). |
| 3 | **Server search and filters, debounced typeaheads** | Search runs on the server against indexed columns (full-text or an indexed case-insensitive match). Typeaheads and pickers request 10 results, debounced 300 ms. No "fetch 1000 then filter". |
| 4 | **Standard card heights** | KPI and stat cards come from one shared component with fixed height variants. No ad hoc card markup on dashboards. |
| 5 | **No unnecessary API calls** | Use a shared client-side cache with request dedupe and a sensible stale time (for example TanStack Query or SWR in React, the HttpClient with a caching layer in Angular, TanStack Query for Vue, Riverpod in Flutter). One combined endpoint per view when a screen would otherwise fire several. No refetch loops, no fetching data the screen does not show. |
| 6 | **Uniform confirms** | Every destructive or state-changing action uses the app's one in-app confirm dialog component. The platform's native `confirm`, `alert` and `prompt` dialogs are banned, ideally by a lint rule. |
| 7 | **Create redirects to the view page** | After a successful create, navigate to the new record's view page (`/<module>/<id>`). |
| 8 | **Edit and delete everywhere, with integrity** | Every record has edit and delete. A delete of a referenced record is refused or archived, and the dialog shows the API's reason ("in use by ..."). Never cascade-delete business records. |
| 9 | **Acknowledge every write** | Success and failure toast on every mutation, translated. Prefer one global mutation handler over per-screen banners. Never swallow an error. |
| 10 | **Fast reports** | Reports and dashboards call aggregation endpoints (SQL `GROUP BY`, or precomputed rollups). Never aggregate in the browser or app. Chart libraries are lazy-loaded. |
| 11 | **Uniform, responsive pages** | Every screen is built from the shared page layouts (page header, view layout, form layout) inside the app shell. |
| 12 | **No horizontal scroll** | Tables and line editors reflow into stacked, labelled cards below the medium (tablet) breakpoint. Checked at 375 px. |
| 13 | **Exact decimal money and round-off** | See section 2. |
| 14 | **Rich, drill-down dashboards** | Every counter links to the filtered list behind it. Charts (bar, area, donut) from one shared chart card. Numbers come from ONE server aggregation endpoint per dashboard. Each module's list page opens with its own counters. |

## 2. Money and quantities

The rule: no room for even a minute calculation mistake.

- **Storage:** an exact decimal/numeric column with fixed precision and scale,
  never a binary float (and never a database "money" type).
  | Kind | Precision (total digits, decimals) |
  |---|---|
  | Quantity | (20,6) |
  | Unit price, rate, cost | (20,6) |
  | Line and document amounts | (20,4) |
  | Percentages (discount, tax, margin, concession) | (9,6) |
  | Exchange rates | (20,10), stored with the document that used them |
- **Arithmetic:** one shared money package per project, built on an exact
  decimal type with at least 28 significant digits of working precision, 40
  where the type is configurable (for example `BigDecimal` in Java, `decimal` in C#, `Decimal` in Python, a decimal
  library such as decimal.js in JavaScript and TypeScript, shopspring/decimal in
  Go). Every client (API, web, mobile) gets the same answer, offline included:
  share one package where the languages allow, otherwise keep one implementation
  per language and prove them equal with the same golden fixtures. Binary
  floating point on money or quantities is banned (in JavaScript that means
  `parseFloat`, `Number()`, `toFixed` and `Math.round`; in other languages
  `float`, `double` and their rounding helpers), ideally by a lint rule.
  Division keeps full precision until the defined rounding point; nothing is
  rounded mid-calculation.
- **API:** money and quantities travel as decimal strings (`"1234.50"`),
  validated in the DTO / schema. Many database drivers already return decimal
  columns as strings or exact decimals; keep them exact and hand them to the
  money package, never through a float.
- **Rounding policy is configuration, never implicit:**
  - currency minor units from ISO 4217 (INR 2, KWD 3, JPY 0);
  - rounding mode configured (half-up default, or half-even);
  - rounding point configured: per line or per document total;
  - optional round-off on totals (nearest 0.01 / 0.05 / ... / 1 / 10 ..., direction
    nearest, up or down), shown as an explicit **Round off** line so that
    `sum(lines) - discounts + charges + tax + round off = total` always holds.
- **Ledgers:** financial documents and receipts are append-only; corrections are
  reversal entries; document numbers run per entity (branch, company) per year.
- **Proof:** golden test files with expected totals to the last minor unit (tax
  splits, stacked discounts, FX, each round-off mode); property tests that totals
  reconcile and rounded tax splits sum to the rounded tax total (largest-remainder
  method); every financial document stores its inputs, the rounding settings used
  and the computed totals.

## 3. Per-screen definition of done

1. Built from the shared layouts and components, inside the app shell, with
   types from the shared schemas or API contract.
2. Meets every standard in section 1, including the 375 px check.
3. No hardcoded text; strings externalised in the project's i18n setup, in the
   languages the project currently ships; no raw translation keys on screen.
4. Money uses the shared money package with golden tests for the module's
   totals; dates and numbers formatted in the user's locale (India: `en-IN`
   grouping, 1,25,000).
5. Edit and delete exist; deletes respect references.
6. Tests: unit, then integration through the real validation layer and DTOs,
   then a live smoke / e2e pass: open, search, create, edit, a state change,
   delete.
7. API gaps found while building (missing pagination, client-side filtering,
   N+1, wrong-domain wording) are fixed in the same commit.
8. Data isolation holds: every query runs in the right tenant / branch scope,
   and per-user records check ownership before returning anything.
9. Passes the UI/UX verification in `vcnr-testing` section 9 for every role
   that reaches the screen: the click sweep (every button does something real,
   every link lands on a working page, writes blocked so real data is safe) and
   the measured uniformity audit (one value per style, phone checks).

## 4. Shared building blocks each project needs

Build these once, before the first screen that needs them, then reuse. Names
are roles; use the project's own naming convention:

| Building block | Standard |
|---|---|
| Data table (server `page`/`limit` from the URL, sort, column config, stacked cards below the medium breakpoint) | 2, 12 |
| Debounced search helper and entity picker (limit 10, 300 ms) | 3 |
| KPI card and stat card (fixed heights, link to filtered list), chart card (lazy-loaded) | 4, 14 |
| In-app confirm dialog service + lint ban on native `confirm`/`alert`/`prompt` | 6 |
| Create action helper (navigates to the new record) | 7 |
| Page header, view layout, form layout | 11 |
| Money input, decimal input, round-off control, the money package | 13 |
| API: shared pagination DTO (`page`, `limit` default 10 max 50) and response meta | 2 |

## 5. Working with existing code

Fix violations you find in code you touch, in the same commit (definition of
done item 7). Do not start a big-bang rewrite of untouched code unless asked.
