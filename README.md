# VCNR engineering skills

VCNR's engineering standards as [Claude Code skills](https://docs.claude.com/en/docs/claude-code/skills). They are
**acceptance criteria**, not advice: a screen, endpoint, migration or video that breaks one is not done. They apply to
every VCNR project **whatever the tech stack**. Each rule is stated in stack-neutral terms; tool names appear only as
examples across several stacks. A project's own `CLAUDE.md` or project skill adds its stack specifics and wins where
the two differ.

| Group | Skill | Read before |
|---|---|---|
| Hub | `vcnr-engineering-standards` | any module, screen, list, form, report, endpoint, migration or money logic: the 14 standards, money rules, per-screen definition of done, the skill map |
| Frontend | `vcnr-frontend-design` | any visual work: design identity, tokens, fluid type and space, 4 px grid, responsive 320 to 2560 px, colour, motion, accessibility, the mobile app pattern |
| Frontend | `vcnr-frontend-engineering` | screens, routes, components, forms, data fetching, state, i18n, performance budgets, offline mobile, honest UI |
| API and logic | `vcnr-api-layer` | endpoints, services, DTOs and validation, middleware and guards, jobs, reusable functions |
| Database | `vcnr-database-design` | tables, migrations, keys, constraints, indexes, views, triggers, functions, slow queries |
| Security | `vcnr-security` | authentication, permissions, object-level checks, uploads, webhooks, secrets, logging, AI prompts |
| Testing | `vcnr-testing` | any test, and before calling anything done: unit, integration, contract, e2e, accessibility, performance, UI/UX verification |
| Architecture | `vcnr-microservices` | splitting a service, events and queues, the outbox, idempotent consumers, sagas, observability |
| Domain | `vcnr-india-gst` | GST, GSTIN, tax invoices, returns |
| Domain | `vcnr-pii-compliance` | personal data under the DPDP Act and GDPR: consent, children, export, erasure, retention |
| Domain | `vcnr-payments` | gateways, checkout, webhooks, refunds, payouts, ledgers, reconciliation |
| Mobile | `vcnr-mobile` | Android and iOS apps: server-driven UI architecture, what stays native, platform design conventions, offline sync, security, releases and over-the-air updates |
| Mobile | `vcnr-mobile-testing` | mobile test layers and release gates: contract tests across app versions, device matrix, offline, permissions, lifecycle, accessibility, performance |
| Data | `vcnr-analytics` | analytics and intelligence: global search, chatbot (asked first), RAG and vectors, dashboards, recommendations, forecasts, the daily Intelli-planner |
| Data | `vcnr-reporting` | reports and exports: date range and filters, pagination with full totals, Excel and PDF, views and rollups for speed |
| Data | `vcnr-setup-templates` | zero-data setup: standard data packs, setup wizard, Excel import templates for every master |
| Delivery | `vcnr-video-production` | narrated demo and training videos recorded from the running product |

## Install

**Easiest:** open Claude Code on the machine and say: *"Install the VCNR skills: follow SKILL-INSTALL.md in
github.com/binu-vcnr/skills"* (or, after cloning, *"follow SKILL-INSTALL.md"*). It is a step-by-step runbook for
Claude: clone or update, run the right installer for the operating system, verify, and report. The same file covers
later syncs.

**By hand:**

Claude Code loads a skill from `~/.claude/skills/<name>/SKILL.md` (personal, every project) or from a project's
`.claude/skills/<name>/SKILL.md` (that repository only). The installers link this repo into your personal skills, so a
`git pull` updates them. Anything already at the destination is moved to a backup folder, never deleted.

**macOS / Linux**
```bash
git clone https://github.com/binu-vcnr/skills.git ~/vcnr-skills
~/vcnr-skills/install.sh                       # into ~/.claude
~/vcnr-skills/install.sh ~/.claude-account2    # another Claude config folder
```

**Windows (PowerShell, no admin needed)**
```powershell
git clone https://github.com/binu-vcnr/skills.git $env:USERPROFILE\vcnr-skills
cd $env:USERPROFILE\vcnr-skills
powershell -ExecutionPolicy Bypass -File .\install.ps1
```
Skills are linked with directory junctions. Use the PowerShell installer on Windows, not `install.sh`: Git Bash makes
copies instead of links, so later updates would not reach the skills.

**One project only:** copy (or add as a git submodule) the `skills/vcnr-*` folders into that project's
`.claude/skills/` and commit them, so everyone who clones the project gets the same skills.

Start a new Claude Code session after installing; `/skills` lists what is loaded.

## Update

```bash
cd ~/vcnr-skills && git pull        # Windows: cd $env:USERPROFILE\vcnr-skills; git pull
```
Re-run the installer only when a new skill folder was added.

## Changing a skill

- Keep every skill **tech agnostic**: state the rule, then give tools only as examples spanning several stacks
  ("for example JUnit, xUnit, pytest or Jest"). Stack specifics belong in a project's own `CLAUDE.md`.
- Never weaken a standard without agreement: the numbers (page size 10, max 50, 300 ms debounce, 375 px, WCAG 2.2 AA,
  exact decimal money) are the contract.
- Writing style: plain, short sentences. **Never use the em dash or en dash**; use a hyphen, comma, colon or brackets.
- Each `SKILL.md` starts with frontmatter: `name` (the folder name) and a one-line `description` that says when to read
  it. The description is what makes Claude pick the skill up, so keep it specific.
- Run `bash scripts/check.sh` before you push (the same check runs on every push and pull request).
