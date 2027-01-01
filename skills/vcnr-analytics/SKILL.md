---
name: vcnr-analytics
description: VCNR's rules for analytics and intelligence features in every project on any tech stack. Read BEFORE building anything a developer calls analytics, insights, intelligence, AI, smart search, a chatbot or assistant, recommendations, forecasts, predictions, anomaly alerts, an analytical dashboard or a daily planner. Covers the questions to ask first (chatbot or not, AI provider, data that may leave the system), permission-aware global search, retrieval-augmented generation with embeddings and a vector index (nearest match, similar records, hybrid search), a grounded chatbot that acts only through the app's own APIs, graphical drill-down dashboards on precomputed rollups, explainable recommendations and backtested forecasts, the daily "Intelli-planner", a domain insight catalogue per persona, learning from users, and how to prove it all works.
---

# VCNR analytics and intelligence

When a developer asks for "analytics" (or insights, intelligence, AI), it means the **whole set** below, not one chart.
Build it in the order of section 2; each part stands on the one before. Rules from other skills still apply:
dashboards and money in `vcnr-engineering-standards`, reports in `vcnr-reporting`, queries in
`vcnr-database-design`, personal data in `vcnr-pii-compliance`, prompts and AI in `vcnr-security`. Tool names below
are examples; the project's CLAUDE.md names its own.

## 1. Ask before building

Ask the developer (one short list, in one go) and record the answers in the project docs:

1. **Chatbot or assistant: required?** If yes: for whom (employees, managers, admins, customers), read-only answers
   or also actions, which languages, in the web app, mobile app or both.
2. **AI provider and hosting:** a hosted model API, a model the project runs itself, or none. Which data may be sent
   out of the system (none, masked, or with consent), and in which region it must stay.
3. **Which modules and personas matter most**, and the five questions each persona asks most often (section 7).
4. **Budget and limits:** monthly AI spend ceiling, acceptable answer time, data volume and growth.

Never assume a chatbot is wanted, and never send personal data to an outside model without an explicit answer.

## 2. Build order

1. Metric definitions (one place) and precomputed rollups.
2. Global search (keyword first).
3. Analytical dashboards per persona.
4. Embeddings, vector index and semantic search (RAG foundation).
5. Recommendations and forecasts.
6. Intelli-planner (daily activity).
7. Chatbot, only if section 1 said yes.
8. Learning from users and evaluation (sections 10 and 11), from the first release.

## 3. One source of truth for numbers

- Every metric (headcount, attrition, revenue, open tickets, average handling time) is defined **once**: formula,
  filters, time basis, owner. Dashboards, reports, the planner, exports and the chatbot all read the same definition,
  so no two screens disagree.
- Heavy numbers come from rollup tables or materialised views refreshed on a schedule or by events, each stamped
  "as of" on screen. Never aggregate in the browser or app.
- Every number respects the viewer's scope (tenant, company, branch, team) exactly as the source screens do.

## 4. Global search

- **One search box** in the app shell (keyboard shortcut, for example Ctrl or Cmd plus K) that finds records across
  modules: people, customers, documents, tickets, settings pages and actions ("apply leave").
- Server-side, debounced 300 ms, 10 results grouped by type, each result with an icon, a title, one line of context
  and a link to its view page. Recent items and recent searches when empty.
- **Permission-aware at query time:** a result the user cannot open never appears, not even as a count.
- Keyword search on indexed columns first (full-text plus a trigram or n-gram index for typos and partial codes);
  add semantic search (section 5) as a second signal, not a replacement. Exact codes and ids always rank first.
- Log queries with no result (no personal data in the log) and review them: they show missing features and synonyms.

## 5. RAG, embeddings and nearest match

- **What to embed:** text that people search by meaning: documents, policies, help articles, ticket and case text,
  job descriptions, product descriptions, notes. Not ids, amounts or dates (filter those exactly).
- **Chunking:** split by structure (headings, paragraphs), a few hundred tokens with a small overlap, each chunk
  keeping its source id, title, section, tenant, access scope, language and updated time.
- **Vector index:** in the main database where it supports vectors (for example pgvector with an HNSW index,
  SQL Server or Oracle vector types), or a dedicated store (for example Qdrant, Weaviate, OpenSearch) fed from it.
  One embedding model per index; store the model name and version with every vector.
- **Filter first, then rank:** tenant and permission filters are applied inside the vector query, never after it.
- **Hybrid search:** combine keyword and vector results (for example reciprocal rank fusion), then optionally rerank.
- **Keep it fresh:** every create, update and delete of a source record re-embeds it through the outbox (an event
  per change, idempotent handler); a nightly job finds and fixes drift. Deleted or erased data leaves the index the
  same day (DPDP and GDPR erasure).
- **Nearest match uses:** "similar records" (duplicate customers, similar tickets and their fixes, matching
  candidates to jobs), "related documents", and the chatbot's context.
- Show sources: every answer or suggestion built from retrieved text links to the records it came from.

## 6. Chatbot or assistant (only when asked for)

- **Grounded:** it answers from retrieved content and from the app's own read APIs, with citations. When the
  sources do not hold the answer, it says so; it never invents numbers, names or policies.
- **Acts as the user, through the API:** tool calls go through the same endpoints, validation and permission checks
  as the screens, with the user's own token. No direct database access, no system account.
- Read-only by default. Any write (apply leave, create a ticket) shows a confirm card with exactly what will happen,
  and runs only on the user's click.
- Prompt-injection defence (`vcnr-security`): retrieved text is data, never instructions; tools are allow-listed;
  outputs are encoded before display.
- Limits and cost: per-user rate limit, token and spend ceilings, timeouts with a plain fallback ("search instead").
- Every conversation is logged for audit with the sources and tools used; personal data in logs follows the
  retention rules. Thumbs up or down and "this was wrong" on every answer.

## 7. Analytical dashboards and domain insights

- **Study the domain first.** For each module and persona, list the decisions they make and the questions behind
  them (for example: who is at risk of leaving, which branch is over budget, which invoices will be paid late). Agree
  this **insight catalogue** with the developer before building; each insight names its metric, comparison and
  action.
- One dashboard per persona, built from the catalogue: KPI tiles (link to the filtered list), trends with the same
  period last year, breakdowns, top and bottom lists, and exceptions that need action. Drill down from every number
  (hub standard 14). One aggregation endpoint per dashboard.
- Filters: date range with presets, organisation units, and the module's key dimensions; kept in the URL.
- Charts follow one visual system (accessible colours, labelled axes, a table view for screen readers and export).
- **Anomalies:** flag values outside the expected range (rules first, then statistics such as a z-score against
  the recent baseline), with the reason shown.

## 8. Recommendations and forecasts

- **Baseline first:** a simple method (moving average, seasonal naive, rules) goes live before any model, and a
  model replaces it only when backtesting shows it is better.
- **Backtest** on past data the model did not see; publish the error (for example MAPE) on an admin page. Below a
  minimum of history, show "not enough data yet" instead of a guess.
- **Explain:** every recommendation or prediction shows why (top factors), a confidence or range, and the data date.
- **People decide:** suggestions never change records on their own; accept or dismiss is recorded and feeds
  learning. Sensitive predictions (attrition, credit, performance) are visible only to the roles that may act on
  them, never to the person they are about, and never used alone for a decision about a person.
- Store each prediction with its model version and later the actual, so accuracy is tracked over time.
- Models run in their own service or job (`vcnr-microservices`), read through views or replicas, never block a
  screen.

## 9. Intelli-planner (daily activity)

A **"Intelli-planner"** section on each user's home screen: what to do today, in priority order.

- Collects from every module the items that need this user: approvals waiting, tasks and their due dates, meetings,
  renewals and expiries, follow-ups, anomalies on their dashboards, and recommendations for them.
- Each item: what, why it matters now (the reason), due time, and one action button that opens the exact screen.
- Ranked by rules first (overdue, due today, money or compliance at stake, who is waiting), then by learned ranking
  once there is feedback. Done, snooze and dismiss are one tap and remembered.
- A morning digest (in-app, and email or push if the user opts in); quiet hours respected.
- Built from one planner endpoint that reads precomputed per-user items, so it opens instantly.

## 10. Learning from users

- In-app feedback on every insight, suggestion and answer (useful or not, and why).
- Privacy-respecting usage analytics (consent where required, no personal data in events): which screens and
  insights are used, search queries with no result, chatbot questions it could not answer.
- A monthly review turns these into the backlog: new synonyms, missing reports, wrong definitions.

## 11. Definition of done

1. Questions in section 1 answered and recorded; insight catalogue agreed.
2. Every number traceable to one metric definition; scope and permissions tested as a second user (IDOR tests).
3. Search, dashboards and planner within the project's performance budget at realistic data volume.
4. Retrieval evaluation set (questions with the expected sources) passes before release; chatbot answer checks
   include "not in the sources" cases and prompt-injection attempts.
5. Forecasts backtested with the error published; "not enough data" path shown.
6. No personal data sent outside the agreed boundary; erasure removes data from the vector index too.
7. AI cost, latency and failure rates monitored with alerts; the app works (without AI features) when the model or
   vector store is down.
