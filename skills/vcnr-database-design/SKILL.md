---
name: vcnr-database-design
description: VCNR's database rules for every project, on any relational database (for example PostgreSQL, MySQL, SQL Server, Oracle), with notes for document stores. Read BEFORE designing tables, writing a migration, adding an index, view, trigger or function, writing a heavy query or report, or diagnosing a slow query. Covers complete normalisation (3NF/BCNF) and when denormalising is allowed, keys and UUIDs, foreign keys with delete rules, constraints, data types (exact decimal money, UTC timestamps), indexing strategy (composite order, partial or filtered, covering, full-text, inverted, block-range, trigram), SQL optimisation with the engine's actual execution plan, views and materialised views, triggers (what they may and may not do), reusable SQL functions, multi-tenancy, partitioning, and one-source forward-only migrations.
---

# VCNR database design

API-layer rules are in `vcnr-api-layer`; money rules in
`vcnr-engineering-standards` section 2. The project's CLAUDE.md or project
skill names the engine and wins where it is stricter (e.g. "ORM only, no raw
SQL": then views, triggers and functions still live as DDL in migrations, and
application queries use the ORM).

The rules are engine-neutral. Syntax examples use PostgreSQL where it is
compact; each section says what to use on MySQL, SQL Server or Oracle. Where an
engine lacks a feature, use the named fallback; never drop the rule. On a
document store (e.g. MongoDB) the same intent holds: schema validation, unique
and compound indexes, explain plans, one migration source.

## 1. Normalisation first

- Design to **3NF, BCNF where practical**: every non-key column depends on the
  key, the whole key and nothing but the key. One fact in one place.
- Repeating groups become child tables (no `phone1, phone2, phone3`; no
  comma-separated ids; no arrays of foreign keys).
- Reference data (statuses, categories, fee heads, units) is a lookup table or a
  CHECK-constrained column, never free text.
- JSON columns (`jsonb`, MySQL `JSON`, SQL Server `nvarchar` with JSON checks,
  Oracle `JSON`) only for genuinely schemaless data (provider payloads, user
  settings, form definitions). If you filter, join or report on a field, it is
  a column.
- **Denormalise only with a measured reason** (a query that cannot meet its
  latency target otherwise), and then the copy is maintained by the database
  (trigger or materialised view), documented in the migration, and verifiable
  by a reconciliation query. Snapshots that must not change (a price on an
  issued invoice, a name on a certificate) are not denormalisation: they are
  history, and are stored deliberately.

## 2. Keys, types and constraints

- Primary keys: UUID, preferably time-ordered (UUIDv7) for insert locality where
  the project allows (PostgreSQL `gen_random_uuid()` or `uuidv7()` on 18+, SQL
  Server `uniqueidentifier` with sequential generation, MySQL/Oracle `BINARY(16)`
  / `RAW(16)` generated in the app). Human codes (receipt numbers, student
  codes, invoice numbers) are separate UNIQUE columns.
- **Every reference is a foreign key.** Default `ON DELETE RESTRICT` (or `NO
  ACTION`); `CASCADE` only for pure child rows that have no meaning alone (line
  items of a draft); never cascade-delete business records. `SET NULL` only when
  the column is genuinely optional.
- **Index every foreign key column** unless the engine does it for you (MySQL
  InnoDB does; PostgreSQL, SQL Server and Oracle do not); deletes and joins on
  the parent otherwise scan the child.
- `NOT NULL` by default; nullable only with a meaning for null.
- CHECK constraints for ranges and states (`amount >= 0`, `status IN (...)`,
  `end_date >= start_date`); UNIQUE constraints for business uniqueness. Where
  soft-deleted rows exist, make uniqueness ignore them (a partial or filtered
  unique index, `NULLS NOT DISTINCT` on PostgreSQL 15+, or a generated column in
  the key on engines without partial indexes).
- Types: money decimal/numeric `(20,4)`, rates `(20,6)`, percentages `(9,6)`;
  never float, real, double or a database `money` type. Time as a UTC timestamp
  with time zone semantics (`timestamptz`, SQL Server `datetimeoffset` or
  `datetime2` in UTC, Oracle `TIMESTAMP WITH TIME ZONE`, MySQL `DATETIME`
  stored in UTC); dates without time as `date`. Text as the engine's unbounded
  or sized Unicode text type with a CHECK on length if needed. Booleans as a
  real boolean (or `bit` / `NUMBER(1)` with a CHECK), not `'Y'/'N'`.
- Standard columns: `id`, `created_at`, `updated_at`, `created_by`,
  `updated_by`; `version` for optimistic locking on editable documents;
  `deleted_at` only where soft delete is a real requirement (and then every
  query and unique index accounts for it).
- Naming: `snake_case`, plural tables, `<table>_id` for FKs, constraint and index
  names spelled out (`fk_receipts_student`, `ix_receipts_student_date`). A
  project on an engine with another strong convention may override this in its
  own CLAUDE.md, consistently.

## 3. Indexing strategy

- Index for the queries you actually run; list them in the migration comment.
- **Composite order:** equality columns first, then the range column, then the
  sort column; tenant or owner id leads where every query filters on it.
- **Covering** indexes for hot list queries (index-only scans): `INCLUDE (...)`
  on PostgreSQL and SQL Server; on MySQL and Oracle, add the columns to the
  index key.
- **Partial / filtered** indexes for hot subsets (`WHERE deleted_at IS NULL`,
  `WHERE status = 'open'`): PostgreSQL partial, SQL Server filtered; on MySQL
  and Oracle use a functional index on an expression that is null outside the
  subset.
- **Specialised kinds** where the engine has them: inverted indexes (PostgreSQL
  GIN) for JSON containment and full-text; trigram indexes (`pg_trgm`) for
  fuzzy or contains (`'%x%'`) search, otherwise the engine's full-text index
  (MySQL FULLTEXT, SQL Server Full-Text, Oracle Text); block-range indexes
  (PostgreSQL BRIN) or partitioning plus clustered order for huge append-only
  time series; vector indexes (for example HNSW) for embeddings.
- Expression / functional indexes when you must filter on an expression
  (`lower(email)`); on SQL Server, index a computed column. Or store a
  normalised copy with a case-insensitive collation.
- Do not over-index: each index taxes every write. Review the engine's index
  usage statistics for unused indexes and its query statistics for the top
  queries (PostgreSQL `pg_stat_user_indexes` and `pg_stat_statements`, MySQL
  `performance_schema` / `sys`, SQL Server DMVs and Query Store, Oracle AWR).
- Build indexes on live tables without blocking writes (PostgreSQL `CREATE
  INDEX CONCURRENTLY` outside a transaction, SQL Server `ONLINE = ON`, MySQL
  online DDL, Oracle `ONLINE`).

## 4. Writing fast SQL

- Measure with the engine's actual execution plan on realistic data volumes
  before and after (PostgreSQL `EXPLAIN (ANALYZE, BUFFERS)`, MySQL `EXPLAIN
  ANALYZE`, SQL Server actual execution plan with `SET STATISTICS IO`, Oracle
  `DBMS_XPLAN` with runtime statistics); a full scan of a large table in a hot
  path is a defect.
- Select only the columns you need; never `SELECT *` in application queries.
- Keep predicates sargable: no functions or casts on the indexed column
  (`WHERE created_at >= $1`, not `WHERE date(created_at) = $1`).
- No N+1: one query with joins, or a batched `WHERE id IN (...)` (or an array
  parameter such as `= ANY($1)` where supported).
- Aggregate in SQL (`GROUP BY`, conditional aggregates such as `FILTER (WHERE
  ...)` or `SUM(CASE WHEN ...)`, window functions), never in application loops.
  Watch join fan-out inflating sums and counts: aggregate in a subquery or CTE
  before joining.
- `EXISTS` over `IN (subquery)` for large sets; `UNION ALL` unless duplicates
  must go; avoid `OR` across different columns on hot paths (split or use
  `UNION ALL`).
- Offset pagination for UI pages; keyset (`WHERE (created_at, id) < ($1, $2)`,
  or the expanded `AND`/`OR` form where row comparison is not supported) for
  feeds, exports and deep pages. Use estimated counts for very large tables.
- Bulk writes with multi-row insert and the engine's upsert (`INSERT ... ON
  CONFLICT`, `ON DUPLICATE KEY UPDATE`, `MERGE`) or its bulk loader (`COPY`,
  `LOAD DATA`, `BULK INSERT`, SQL*Loader), not row loops.
- Keep transactions short; take row locks in a consistent order to avoid
  deadlocks; for job queues claim rows with skip-locked semantics (`FOR UPDATE
  SKIP LOCKED` on PostgreSQL, MySQL 8 and Oracle; `READPAST` on SQL Server).
- Parameterise everything. Dynamic identifiers (schema names) go through the
  driver's identifier escaping, never string concatenation.

## 5. Views and materialised views

- **Views** give reusable, named read shapes (e.g. `v_student_fee_balance`) so
  ten queries do not repeat the same joins. Make views run with the caller's
  rights so row security and permissions apply to the caller (PostgreSQL 15+
  `security_invoker = true`; check the equivalent on other engines).
- Views are read models: no business writes through views.
- **Materialised views** for heavy reports and dashboards (PostgreSQL and Oracle
  materialised views, SQL Server indexed views; on MySQL a rollup table
  rebuilt by a job): give each a UNIQUE index and refresh without blocking
  readers (e.g. `REFRESH MATERIALIZED VIEW CONCURRENTLY`) on a schedule or after
  the events that change it; record and show the refresh time.
- Rollup tables (e.g. daily metrics) when a report must stay fast as data grows,
  rebuilt idempotently per period.

## 6. Triggers: invariants only

**Allowed** (small, fast, deterministic, inside the transaction):
- `updated_at` stamping; audit-log rows (old and new values, actor from a
  session setting or context); generating human codes (receipt and student
  numbers) from a sequence table; maintaining a documented denormalised value
  or counter; enforcing immutability (block UPDATE/DELETE on posted ledger rows,
  issued receipts); validating cross-row rules a CHECK cannot express.

**Not allowed:** sending email or HTTP, business workflows, calling external
services, anything slow, anything the API needs to know about but cannot see.
Those go through the application (outbox, events, queue).

Rules: one trigger function per purpose, named for it; `BEFORE` triggers (or
`INSTEAD OF` / validation in `AFTER` on engines without `BEFORE`) for row
changes, `AFTER` for audit; statement-level with transition tables (or the
engine's `inserted`/`deleted` sets) for bulk work; guard against recursion;
every trigger has a test that proves it fires.

## 7. Reusable SQL functions

- Put a calculation in a database function (SQL or the engine's procedural
  language: PL/pgSQL, T-SQL, PL/SQL, MySQL stored routines) when many queries,
  views or triggers need exactly the same rule (academic year of a date,
  balance as at a date, next receipt number) and it belongs with the data.
- Declare determinism correctly: PostgreSQL `IMMUTABLE` (pure, indexable),
  `STABLE` (reads tables, same result within a statement), otherwise
  `VOLATILE`; MySQL `DETERMINISTIC`; Oracle `DETERMINISTIC`; SQL Server
  `SCHEMABINDING` for deterministic functions. A wrong "deterministic" flag
  gives wrong answers from indexes.
- Prefer plain SQL functions that the planner can inline over procedural code
  for simple expressions.
- Definer-rights functions (PostgreSQL `SECURITY DEFINER`, SQL Server `EXECUTE
  AS OWNER`, Oracle `AUTHID DEFINER`, MySQL `SQL SECURITY DEFINER`) only when
  essential, always with a pinned schema search path and minimal grants.
- Business rules that the API, web and mobile all need still live in the shared
  application package; do not duplicate the same rule in SQL and application
  code unless one is the documented source and a test compares them.

## 8. Multi-tenancy and isolation

- Pick ONE model per product and enforce it everywhere: schema (or database)
  per tenant, selected per request, or shared tables with `tenant_id` plus row
  level security. Never mix.
- With shared tables: `tenant_id NOT NULL` on every tenant table, leading column
  of every composite index and unique constraint, and row security enforced by
  the database where the engine supports it (PostgreSQL RLS with `FORCE ROW
  LEVEL SECURITY`, SQL Server Row-Level Security, Oracle VPD). On an engine
  without it (e.g. MySQL), enforce the tenant filter in one shared data-access
  layer and prove it with cross-tenant tests. The app role is never a superuser
  or the table owner.
- Cross-tenant reads happen only in a designated reporting layer.

## 9. Scale and operations

- Partition large time-series tables (attendance, logs, events) by range on the
  date; plan retention by dropping old partitions.
- Connection pooling (an external pooler such as PgBouncer or ProxySQL, or the
  driver pool) sized to the server; set a statement timeout and an idle-in-
  transaction (or lock wait) timeout.
- Routine maintenance tuned for hot tables (PostgreSQL autovacuum, statistics
  updates and index maintenance elsewhere); monitor bloat or fragmentation and
  long transactions.
- Backups with point-in-time recovery, tested restores, encrypted at rest.

## 10. Migrations: one source, forward only

- ONE migration set and ONE runner create and migrate every database and every
  tenant schema. Never put DDL anywhere else (seed scripts, app boot, tests).
- Numbered files, immutable once applied; every change is a new file. A ledger
  table records what ran; a drift check compares live schemas with a reference
  built from the files, and runs in CI and smoke.
- Zero downtime with **expand and contract**: add nullable column -> backfill in
  batches -> add the constraint without a full-table lock, then validate it
  (PostgreSQL `NOT VALID` then `VALIDATE`, SQL Server `WITH NOCHECK` then
  `CHECK`, or the engine's online equivalent) -> switch code -> drop old. Build
  indexes online. Never rename or drop in the same release as the code change.
- A "baselined" migration can lie: after adopting an existing schema, verify
  columns in the catalog (`information_schema` or the engine's system views),
  not just the ledger.

## 11. Review checklist for any schema change

Normalised? FKs with explicit delete rules and indexes? NOT NULL and CHECKs? Money
in exact decimal? Indexes match the real queries (execution plan shown)? Unique
rules incl. soft delete? Tenant isolation holds? Trigger and view tests?
Migration is additive, online where needed, and passes the drift check?
