---
name: vcnr-api-layer
description: VCNR's rules for the API, business-logic and middleware layer in every backend project, on any stack (for example Spring, ASP.NET Core, NestJS, Express, Django, FastAPI, Go, Laravel). Read BEFORE adding or changing an endpoint, controller, service, repository, DTO, guard or filter, middleware, interceptor, background job, or shared helper. Covers controller-service-repository layering, reusable pure functions and shared packages, DTO validation at the edge, one response and error envelope, HTTP semantics, idempotency, transactions, pagination and filtering, middleware and guard order, outbound call resilience, background jobs, caching, config, OpenAPI, and observability.
---

# VCNR API and logic layer

Database rules are in `vcnr-database-design`, security mandates in
`vcnr-security`, service splitting in `vcnr-microservices`, platform standards in
`vcnr-engineering-standards`. The project's CLAUDE.md or project skill wins on
framework specifics. Framework names below are examples, not requirements.

## 1. Layering (one direction only)

```
middleware/guards -> controller -> service (use cases) -> repository -> DB
                                   \-> domain functions (pure) / shared packages
```

- **Controller (or handler, endpoint):** HTTP only. Parse with a DTO, call ONE
  service method, shape the response. No queries, no business rules, no
  try/catch soup.
- **Service:** the use case. Owns the transaction, authorisation of the object
  (is this record the caller's?), orchestration, events. Returns plain objects.
- **Repository / data access:** every query for a resource lives here, through
  the project's chosen data access (ORM, query builder or hand-written SQL);
  batched, no N+1.
- **Domain functions:** pure, deterministic business rules (fee totals, tax
  splits, grade calculation, state transitions) with no I/O, unit tested with
  golden cases. This is where reuse happens.
- One module per domain; modules talk through each other's service interface,
  never by reaching into another module's tables.

## 2. Reusable functions and shared packages

- **Rule of two:** the second time logic appears, extract it. Candidates:
  money (the project's money package on an exact decimal type), dates and
  academic or financial years, pagination, sorting and filter parsing, error
  factories, number sequences (receipt, invoice codes), audit logging, file
  storage, PDF render, notification send.
- Shared packages are framework-free code in the project's language(s),
  versioned with the codebase (monorepo package, library module or internal
  artifact), with their own tests. Where API, web and mobile share a language
  they use one package; otherwise keep one implementation per language, proven
  equal by shared golden fixtures.
- Prefer small composable functions with explicit inputs over base classes and
  inheritance. No "utils" junk drawer: name packages by purpose.

## 3. Contract at the edge

- **Every input through a DTO** validated by the framework's declarative
  validation or a schema (for example Bean Validation, data annotations or
  FluentValidation, class-validator, zod, Pydantic, Laravel form requests).
  Whitelist and forbid unknown properties; transform types explicitly. Never
  read the raw request body.
- Money and quantities as decimal strings; ids as UUIDs (validate format);
  dates as ISO 8601 with timezone.
- **One response envelope** for the whole API, e.g.
  `{ success, data, meta?: { page, limit, total }, error?: { code, message, details? } }`.
  Make sure a payload that itself has a `success` key cannot skip the envelope.
- **One error model:** stable machine codes (`FEE_HEAD_IN_USE`,
  `STUDENT_NOT_FOUND`), human message (translatable), field details for 422. A
  global exception handler maps known errors; unknown errors log with a trace id
  and return a generic 500 with no stack or SQL.
- **HTTP semantics:** GET safe, PUT/PATCH idempotent, POST create (201 +
  Location or id), DELETE 204; 400 malformed, 401 unauthenticated, 403 forbidden,
  404 not found (also for other tenants' records), 409 conflict (in use,
  version clash), 422 validation, 429 rate limited.
- Version the API (`/v1`); additive changes only within a version; deprecate
  with a header and a date.
- Generate OpenAPI from the code and keep it accurate; the frontend contract
  types come from it or from the shared schema package.
- Non-JSON responses (CSV, PDF) set their own `Content-Type` and
  `Content-Disposition` and bypass the JSON envelope.

## 4. Lists, search and reports

- Shared pagination DTO: `page` (default 1), `limit` (default 10, max 50),
  `sort` from an allowlist, `order`; response `meta.total`.
- Filters are explicit, typed DTO fields mapped to indexed columns; free-text
  search server side. Keyset (cursor) pagination for feeds and exports.
- Reports call one aggregation query (GROUP BY or a rollup/materialised view),
  never loop rows in application code.
- Do not let a helper's reserved field names (e.g. `total`) collide with
  selected columns.

## 5. Writes, transactions and idempotency

- A use case that writes more than one row runs in ONE transaction, opened in
  the service; no external calls (HTTP, email) inside a DB transaction: emit an
  event or outbox row and do it after commit.
- **Idempotency keys** (`Idempotency-Key` header, stored with the result) on
  every POST that creates money movement, receipts, orders or messages; webhook
  handlers deduplicate by provider event id.
- Optimistic concurrency on editable documents (`version` column, 409 on clash).
- Deletes check references and return 409 with the reason; financial records are
  never deleted, they are reversed.
- Every state-changing action writes an audit entry (who, what, before, after,
  when, request id).

## 6. Middleware and guard order

Order matters and must be pinned by a test:

```
request id -> structured logging -> security headers -> CORS allowlist
-> body size limit -> rate limit -> authentication (token) -> tenant / branch
context -> roles and permissions -> feature or plan gates -> input validation
-> controller -> response wrapper (envelope) -> exception handler
```

- **Deny by default:** every route needs authentication unless explicitly marked
  public with a reason.
- A global guard, filter or policy that reads the current user must run AFTER
  authentication. If it runs first it sees no user, decides "public" and admits
  everything, and its unit tests still pass. Register it where the order is
  guaranteed and add a guard-order test plus a smoke check.
- Tenant context is set once per request (request-scoped context, for example
  AsyncLocalStorage in Node, a scoped service in Spring or .NET, `contextvars`
  in Python, `context.Context` in Go) and every query uses it; never take a
  tenant id from the client body.

## 7. Outbound calls and background work

- Every outbound HTTP call has a timeout, bounded retries with exponential
  backoff and jitter (only for idempotent operations), and a circuit breaker for
  flaky providers. Wrap each provider in one adapter module.
- Slow or bulk work (PDFs, imports, notifications, AI, reindexing) goes to a
  durable job queue (for example BullMQ, Celery, Hangfire, Sidekiq, Laravel
  queues, or a broker such as RabbitMQ or SQS) with retries, dead-letter
  handling, and job status the UI can poll. Jobs are idempotent.
- Scheduled jobs are idempotent per period and safe to run twice.

## 8. Config, caching and observability

- Config through one typed, validated config object that fails fast at boot;
  no environment variable reads scattered in code; no secrets in code.
- Cache with explicit keys and TTLs (a shared cache such as Redis or
  Memcached), invalidated on write; cache tenant data under tenant-prefixed keys
  only.
- Structured JSON logs with request id, tenant, user id, route, latency; never
  log secrets or PII (see `vcnr-pii-compliance`).
- Health (`/health`) and readiness (`/ready`, checks DB, cache, queues)
  endpoints; metrics for latency, error rate, queue depth.
- p95 latency targets: reads < 200 ms, list pages < 300 ms, reports < 1 s.

## 9. Done

Unit tests for domain functions and services, integration tests through the real
validation pipeline and dependency injection container, smoke against a running
server (see `vcnr-testing`), OpenAPI updated, no N+1 (check the query log),
audit entries written, and errors return the envelope with a stable code.
