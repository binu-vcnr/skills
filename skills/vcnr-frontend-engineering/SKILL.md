---
name: vcnr-frontend-engineering
description: VCNR's frontend engineering rules for web and mobile clients on any stack (any web framework or server-rendered pages; cross-platform or native mobile) in every project. Read BEFORE building or changing a screen, route, component, form, data-fetching layer or client-side state. Covers component architecture and reuse, server-state caching, URL state, forms and validation, error and loading handling that never fakes an empty state, global write and read acknowledgement, i18n and Indian formatting, performance budgets and bundle chunking, route-level code splitting, offline-first mobile, honest UI, and verifying the built artifact actually runs.
---

# VCNR frontend engineering

Visual rules live in `vcnr-frontend-design`; platform standards (pagination 10,
debounce 300 ms, confirms, create-to-view, drill-down) in
`vcnr-engineering-standards`. These rules hold on any stack. The project's own
CLAUDE.md or project skill names the actual framework and libraries, and wins
where it differs. Library names below are examples only.

## 1. Architecture and reuse

- Layers: routes or pages (composition only) -> features by domain (screens,
  state logic, domain components) -> shared UI (design-system primitives) ->
  a pure helper layer (money, dates, formatting, API client).
- **Build primitives once, reuse everywhere:** a data table, an entity picker,
  KPI, stat and chart cards, a page header, view and form layouts, money and
  decimal inputs, an in-app confirm dialog service, a debounced search helper,
  and a create-then-navigate write helper. A second copy of any of these is a
  defect.
- Shared types come from the API contract (a shared schema package or types
  generated from OpenAPI); never hand-type a response shape in a page.
- Components are small and pure; side effects live in the stack's reusable
  logic unit (hooks, composables, services, stores, view models, blocs); no
  business rules in templates or view code (put them in the helper layer with
  unit tests).
- Do not shadow the translation function (a loop variable named `t` hides
  `t()`); name loop variables after the thing.

## 2. Data and state

- **Server state** in one shared server-state cache (e.g. TanStack Query or SWR
  in React, TanStack Query for Vue or Svelte, an HttpClient-based cache or NgRx
  in Angular, Riverpod or Bloc in Flutter, a repository with a cache on native):
  cache keys by resource + params, a sensible stale time, request dedupe, and
  precise invalidation after writes. Never mirror server data into a global store.
- **URL state** for anything shareable: page, filters, search, tab, selected id
  (deep-link parameters on mobile).
- **Global client state** (a small store such as Zustand, Pinia, a signal store,
  a provider) only for session, theme, UI shell.
- Read the API's real field names (check the network response or contract), the
  most common cause of "blank" screens. Snake/camel conversion happens in ONE
  place (the API client or interceptor).
- One combined endpoint per view instead of a waterfall of calls.

## 3. Errors, loading and acknowledgement

- **Every write is acknowledged** by one global write handler (success and
  failure toast, translated, with the server's reason). Never hand-roll a banner
  per screen; never swallow an error.
- **Every failed read is visible**: a global read error handler warns with the
  server's reason (skip 401, which redirects to sign-in). A 404 or 500 must
  never render as "No records found".
- An error boundary (or the framework's route-level error handling) per route
  with a retry; skeletons while loading.

## 4. Forms

- A form library where the stack has one, plus a form schema validator shared
  with the API's request contract where possible (e.g. zod, Yup or Valibot in
  TypeScript, Angular reactive-form validators, Flutter form validators);
  validate on blur and submit; server errors mapped back to fields.
- Money and quantity fields are decimal strings end to end (the shared money
  input), never converted to a binary float (`Number()`, `parseFloat`,
  `double`).
- Disable submit while pending; idempotent submit (no double create on double tap).
- Destructive actions through the in-app confirm dialog, never the browser's
  or OS's bare alert; after create, navigate to the view.

## 5. i18n and Indian formatting

- No hardcoded user-facing text: every string through the i18n layer, sentences
  with interpolation (`t('key', { name })`), never concatenation.
- Numbers and money formatted for `en-IN` (1,25,000; INR symbol) through the
  platform's locale formatter (`Intl.NumberFormat` on the web, `intl` in
  Flutter, the native number formatters); dates stored UTC, shown in the
  user's timezone (default `Asia/Kolkata`).
- Split locale bundles per route area; do not translate at module or static
  load time (it freezes the first language). Never show a raw `namespace.key`
  on screen: test with the real chunk loading, not with every locale preloaded.
- Ship only the languages the project currently enables; translate last.

## 6. Performance budgets

- Targets on throttled 4G mid-range Android: FCP < 2.0 s, LCP < 2.5 s,
  INP < 200 ms, CLS < 0.1. Per-route gzipped JS budgets enforced in the build.
  Native and mobile apps: a cold start and first-screen budget set by the
  project, measured on the same class of device.
- **Never raise a budget to pass the build**; find the leak.
- Route-level code splitting; the entry chunk holds only the shell and hot
  routes. Admin areas get their own lazily loaded route modules.
- A catch-all vendor chunk loads on every route: assign transitive
  dependencies of heavy libraries (charts, editors, markdown, validation) to
  their feature chunks. Audit with a sourcemap or bundle-analyser build when a
  route grows.
- Lazy-load charts, editors, maps and PDF viewers. Virtualise long lists.
- Make sure production builds run in production mode (no development flag such
  as `NODE_ENV=development` or a debug build setting leaking from a root env file).

## 7. Mobile (React Native / Expo, Flutter, native)

- Same tokens, palette and fonts as the web; every screen uses the shared UI kit
  (pressable with spring + haptic, buttons, skeletons, avatars, icon tiles, info
  rows, stat stubs) laid out on the mobile pattern in `vcnr-frontend-design`
  section 11 (header band, raised hero card, floating tab bar, icon-grid More).
  A screen in the framework's default styling is never shipped.
- Fonts bundled with the app and loaded before the first screen (fall back to
  the system face on error, never block start); one text and text-input
  wrapper or text theme maps weight to family. Icons from one vector set (e.g.
  Lucide, available for React Native, Flutter and as SVG for native), never
  emoji or text glyphs.
- Offline first where the project needs it: a local database (e.g. SQLite
  through the stack's binding, WatermelonDB, Drift, Room, Core Data), a write
  queue synced when online, explicit conflict rules, PII encrypted at rest.
- Server-driven UI is the default mobile architecture: versioned screen
  documents rendered from a component registry, writes still through the normal
  API. The full rules (shell, negotiation, what stays native, platform
  conventions, releases) are in `vcnr-mobile`; mobile tests in
  `vcnr-mobile-testing`.
- Know your runtime's limits: check that features such as Unicode property
  regex classes (`\p{L}`) are supported by the JS engine (Hermes lacks them) or
  platform in use; animate only transform and opacity; test on a real device,
  and clear the build or bundler cache after native or config edits.
- Secure storage for tokens (Keychain on iOS, Keystore-backed storage on
  Android, through the stack's secure-storage wrapper), biometrics optional,
  deep links validated.

## 8. Security on the client

- No secrets or third-party AI keys in the frontend; all AI calls go through the
  backend.
- Sanitise any rendered HTML with a vetted sanitiser (e.g. DOMPurify); never
  inject raw input as HTML (React's `dangerouslySetInnerHTML`, Vue's `v-html`,
  Angular's bypass APIs, a webview's string loader). Tokens in memory or
  httpOnly cookies on the web, secure storage on mobile, never localStorage.
- Hidden navigation is not a boundary: the server enforces every permission; the
  client only hides what the user cannot do.

## 9. Honest UI: every control real, every value true

- **No mock controls.** Every visible control does something real. A feature
  that is not self-serve shows its status and a contact link; never a form or
  "Save" that saves nothing, a "Regenerate" with an empty handler, or a fake key
  shown as a row of dots.
- **Never fake data.** Missing data says so ("Not assessed yet", "No result
  yet"), never a default band, tier, score or 0% that reads as a real result.
- **Only offer what the role can do.** Never link or point a role to a page or
  action it will be refused. A list and the detail page it links to use ONE
  access rule (the same service), so a row you can see is a row you can open.
- **Copy goes through one helper** that tries the platform clipboard API (on the
  web the Clipboard API, falling back to `execCommand('copy')`) and shows a
  toast on failure. Never show "Copied" unless it was; a guard test forbids
  direct clipboard calls outside the helper.
- **Acknowledgements say what happened.** A toggle says which way it went
  ("Pinned", "Unpinned"), never a generic "Saved".
- **Validation errors read as sentences.** The API's validation layer rewords
  framework defaults ("dateOfBirth must be a valid ISO 8601 date string") into
  "Date of birth must be a real date.", keeps hand-written messages, and sends
  structured `details` (field, rule, limit) with a stable `VALIDATION_FAILED`
  code so the client can re-word them in the reader's language. Empty optional
  fields ("") mean "cleared", never a validation error.
- **CSV exports** quote every cell (a comma or quote in a name must not shift
  columns), translate the headers, and start with a UTF-8 byte-order mark so
  spreadsheet apps read Indian scripts correctly.
- **Budgets under pressure.** Strings only a rare path needs (an error
  re-worder, an admin-only panel) load lazily with that path. Delete unused keys
  before considering anything else; a budget is never raised.

## 10. Done means the built artifact runs

Green tests and a clean typecheck have shipped blank pages before. Before
claiming done: make the production build, serve its output (or install the
release build on a device), open the changed routes in a real browser at
375 px and 1440 px (a real phone for mobile), check the console and network
log are clean, then follow `vcnr-testing` for the test layers.
Then run the click sweep and uniformity audit from `vcnr-testing` section 9 for
every role the change touches.
