---
name: vcnr-reporting
description: VCNR's reporting rules for every project on any tech stack. Read BEFORE building or changing a report, register, statement, MIS pack, export, report builder, scheduled or emailed report, or any screen that lists figures for a period. Covers the report catalogue and what to ask, the date range on every report with presets (Indian financial year included), the filters each report type needs, server pagination with totals over the whole result, Excel, PDF and CSV exports of the full filtered result (typed cells, letterhead, large exports as background jobs, formula-injection guard), views and rollups for reports that join many tables, query budgets, report security and audit, scheduling, drill-down and tests.
---

# VCNR reporting

A report answers a question for a period, for the people allowed to see it, fast, and gives the same numbers on
screen, in Excel and in PDF. Rules in `vcnr-engineering-standards` (pagination, money, fast reports) and
`vcnr-database-design` (views, indexes, EXPLAIN) apply; this skill adds what every report must have.

## 1. Before building: the report catalogue

Keep one catalogue (a page in the project docs, and the report list in the app). For each report, ask the developer
or the owner and record:

- the question it answers and who reads it (persona, permission);
- its type (section 3) and its grain (one row per what);
- columns, grouping and subtotals, grand totals, sort order;
- filters and their defaults; the date the range applies to (invoice date, posting date, joining date);
- expected volume (rows per month) and how far back people look;
- export formats needed, and whether it is scheduled or emailed;
- any statutory format it must match exactly (cite the form and the rule).

Do not guess columns or statutory layouts; ask.

## 2. Date range on every report

- Every report has a date range, shown first, with presets: today, yesterday, this week, last week, this month,
  last month, this quarter, last quarter, this financial year, last financial year (India: April to March; use the
  company's own year where configured), calendar year, and custom from-to.
- A sensible default (usually this month), kept in the URL with the other filters, so a report can be bookmarked and
  shared.
- Dates are interpreted in the company's time zone; "to" includes the whole last day.
- A maximum range per report where volume needs it (for example 13 months on screen), with a clear message; larger
  ranges go to a background export. "As on" reports (balances, stock, headcount) take a single date instead.

## 3. Filters by report type

Offer the filters the type needs, and no dead ones (every filter changes the result):

| Report type | Filters beyond the date range |
|---|---|
| Register or transaction list | organisation unit (company, branch, location, department), status, type or category, party (customer, supplier, employee), created by, amount range, text search |
| Summary or MIS | organisation unit, group by (month, unit, category), compare with (previous period, same period last year, budget) |
| Ageing or outstanding | as-on date, ageing buckets (configurable, for example 0-30, 31-60, 61-90, 90+), party, unit |
| Statutory or compliance | the legal entity and registration, the return period, the form; layout fixed by the rule |
| People and HR | unit, designation, grade, employment type, status (active, notice, left), joining or leaving period |
| Stock or inventory | as-on date, warehouse, item group, valuation method |
| Audit or activity | user, action, record type, source (web, mobile, API) |

- Filters are server-side and indexed; pickers are typeaheads (10 results, 300 ms).
- Dependent filters narrow each other (choosing a company limits branches).
- Users can save a filter set as a named view, private or shared with a role.
- The applied filters are printed in the report header on screen and in every export.

## 4. Pagination and totals

- Every report on screen is server-paginated (default 10 rows, up to 50), sorted on the server.
- Totals and subtotals are computed over the **whole filtered result**, never just the visible page, and labelled
  as such. Page totals, if shown, are labelled "this page".
- Deep pages use keyset pagination where offset becomes slow.
- Empty results say why ("no invoices in this period for this branch") and offer to widen the range.

## 5. Exports: Excel, PDF and CSV

- Every report exports to **Excel and PDF**, and CSV where people feed other systems.
- An export contains the **full filtered result**, the same columns and order as the screen, the filters, who
  generated it, when, and the company name. Never just the current page.
- **Excel:** real typed cells (numbers as numbers with number formats, dates as dates, money with the currency
  format and Indian grouping where the company is in India), a frozen bold header row, column widths set, totals
  row, one sheet per report plus a "filters" sheet. Cells that start with `=`, `+`, `-`, `@` are escaped (formula
  injection).
- **PDF:** the company letterhead and logo, title, period and filters on the first page, repeating table headers,
  page "n of N", landscape for wide reports, fonts that render the rupee sign and Indian languages in use, numbers
  right-aligned.
- **Large exports** (beyond a few thousand rows or a few seconds) run as a background job: the user gets a
  notification and a download link that expires; the file is generated by streaming, not in memory.
- Exports respect the same permissions and field masking as the screen, and every export is audited (who, which
  report, filters, row count).

## 6. Performance: views, rollups and budgets

- A report that joins many tables reads from a **view** built for it (one place for the joins and column names),
  tested with EXPLAIN on realistic data. Repeated heavy aggregates read from a **materialised view or rollup
  table**, refreshed on a schedule or by events, and the report shows "data as of ...".
- Indexes match the report's filters and sort (date range plus unit first, as the database skill says).
- No N+1: one query for the page and one for the totals. Lookups (names of units, people) are joined, not fetched
  per row.
- Budgets: a screen report answers in under 2 seconds at the 95th percentile on realistic volume; queries have a
  timeout; heavy reports may read from a replica. Anything slower becomes a rollup or a background export.
- Money is summed exactly (decimal types) and rounded once, at the report's rounding point.

## 7. Security, scheduling and trust

- Each report has a permission; rows are scoped to the viewer's tenant and units; personal fields are masked for
  viewers without the right (and in exports too).
- Scheduled reports (daily, weekly, monthly) go by email as Excel or PDF to named users who still have the
  permission at send time; recipients outside the system are not allowed without an explicit setting.
- Every total drills down to the rows behind it, and dashboard tiles and reports use the same metric definitions
  (`vcnr-analytics` section 3), so the numbers always match.
- Reports state their basis where it matters (cash or accrual, gross or net, including or excluding tax).

## 8. Definition of done for a report

1. In the catalogue with its answers from section 1.
2. Date range with presets, the type's filters, URL state, saved views.
3. Server-paginated, totals over the whole result, drill-down.
4. Excel and PDF (and CSV if needed) of the full result, filters in the header, large exports in the background.
5. View or rollup where the joins or volume need it; EXPLAIN checked; within the 2 second budget.
6. Permission, row scope and masking tested as a second user; exports audited.
7. Golden test: a fixed dataset with the expected rows and totals, for the screen and each export format.
