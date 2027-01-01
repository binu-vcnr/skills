---
name: vcnr-security
description: VCNR's security mandates for every project on any tech stack, web, mobile, API, database and AI. Read BEFORE touching authentication, sessions, roles and permissions, any endpoint that returns or changes a record, file uploads, webhooks, secrets, logging, third-party integrations, AI prompts, or infrastructure, and before calling any feature done. Baseline is OWASP ASVS level 2 and the OWASP Top 10 (web and API). Covers password and token handling, deny-by-default authorisation, object-level (IDOR) and tenant checks, input validation and output encoding, injection, XSS and CSP, CSRF and CORS, rate limits, uploads, webhook signatures, secrets, audit logging, dependency and container scanning, and AI prompt-injection defence.
---

# VCNR security mandates

These are requirements, not suggestions. A feature that breaks one is not done.
They hold on every stack; the project's own CLAUDE.md or project skill names the
libraries and wins where it differs. Personal-data obligations are in
`vcnr-pii-compliance`; payment rules in `vcnr-payments`.

## 1. Authentication and sessions

- Passwords hashed with **argon2id** (or bcrypt cost 12 where the project already
  uses it); never stored, logged or emailed in clear. Minimum 8 characters,
  checked against a breached-password list; no composition rules.
- Credentials live in exactly one place (the identity store, or the identity
  provider when one is used); other records reference the identity.
- Access token short-lived (15 min), refresh token long-lived (7 days),
  **rotated on every use**, stored server side (hash) so it can be revoked, sent
  in an **httpOnly, Secure, SameSite=Strict** cookie on web and in the platform's
  secure storage on mobile (Keychain, Keystore). Reuse of an old refresh token
  revokes the whole family.
- Logout, password change and role change revoke sessions.
- MFA (TOTP) available for admins and finance roles; OTP codes single use,
  expiring in minutes, rate limited, compared in constant time.
- Login, OTP and reset endpoints: rate limited per account and per IP, generic
  error messages ("invalid credentials"), no account enumeration, lockout with
  backoff.
- JWTs: explicit algorithm allowlist, verify issuer, audience and expiry; secrets
  at least 256 bits from the secret store; no sensitive data in the payload.

## 2. Authorisation: deny by default

- Every endpoint requires authentication unless marked public with a written
  reason; a test lists all public routes and fails on a new one.
- Role and permission checks on the server for every action. Hidden menus are
  not a boundary: a user who types the URL must still be refused.
- **Object-level checks on every record** (the most common real defect): load the
  record, then prove the caller may see THIS one (own record, own team, own
  tenant), not merely the same group. Test it as a peer in the same group, a
  different owner and a different tenant.
- Tenant isolation: tenant comes from the token or session, never from the
  request body; records of another tenant return 404.
- Global authentication and authorisation steps (middleware, filters, guards or
  interceptors, whatever the framework calls them) run in a pinned, tested order
  (authentication first); a check that runs before authentication silently
  admits everything.
- Elevated or cross-tenant access is time-boxed and audited.

## 3. Input, output and injection

- Validate every input at the edge with a schema (types, lengths, ranges,
  formats, allowlists); reject unknown fields.
- Parameterised queries only; no string-built SQL or NoSQL queries; dynamic
  identifiers through the driver's escaping. Same for shell commands (no user
  input in a shell), LDAP, XPath and template engines.
- Encode output for its context. Sanitise any rich HTML on input (allowlist) and
  again on render with a maintained sanitiser (for example DOMPurify, OWASP Java
  HTML Sanitizer, HtmlSanitizer, bleach). No dynamic code evaluation (`eval` and
  its equivalents) and no raw-HTML rendering of untrusted data (for example
  `dangerouslySetInnerHTML`, `v-html`, `[innerHTML]`, `Html.Raw`).
- Content Security Policy without `unsafe-inline` scripts (nonces or hashes),
  plus `frame-ancestors`, `X-Content-Type-Options: nosniff`, HSTS, a strict
  `Referrer-Policy` and a `Permissions-Policy`.
- SSRF: outbound URLs from users are allowlisted by host; block private and
  metadata IP ranges.
- Mass assignment: map request-model fields explicitly; never bind or spread a
  whole request body into an update.

## 4. CSRF, CORS and rate limits

- Cookie-authenticated state-changing requests need SameSite=Strict plus a CSRF
  token or a custom header check.
- CORS: explicit origin allowlist per environment, never `*` with credentials.
- Rate limits everywhere (e.g. 100/min general, 20/min AI, tighter on auth),
  keyed by user and IP; body size limits; pagination caps (max 50).

## 5. Files and storage

- Uploads: size limit, content type sniffed from bytes (not the extension or the
  client header), image re-encoding where possible, malware scan for documents,
  random object keys, never served from the app origin.
- Object storage buckets private; access only through short-lived pre-signed
  URLs (minutes, not days) issued after an authorisation check.
- Generated documents (PDF receipts, statements, certificates) are rendered
  server side with data URLs or allowlisted assets only, no fetching of
  arbitrary URLs.

## 6. Webhooks and integrations

- Verify every inbound webhook signature (HMAC-SHA256) with a constant-time
  compare over the raw body, reject stale timestamps (replay window ~5 min), and
  deduplicate by event id. Unsigned or invalid payloads are rejected outright.
- Sign outbound webhooks the same way.
- Service-to-service calls authenticate (internal token or mTLS) even inside the
  network.

## 7. Secrets and configuration

- No secrets in code, git, images, logs, client bundles or tickets. Load from
  environment or a secret manager through one validated config layer; the app
  refuses to start in production with a missing or default secret.
- Separate secrets per environment; rotate on staff exit and after any exposure;
  local secret files (such as `.env`) git-ignored, with an example file holding
  names only, no real values.
- Pre-commit and CI secret scanning (for example gitleaks or trufflehog).

## 8. Logging, audit and errors

- Structured logs with request id; never log passwords, tokens, OTPs, full card
  or bank numbers, national identity numbers (e.g. Aadhaar, PAN) or health notes
  (mask them).
- An append-only audit trail for security events (login, failed login, role
  change, export, delete, elevated access) and every money or record change.
- Errors to clients carry a code and a safe message; no stack traces, SQL or
  internal ids in production responses.
- Alert on spikes of 401/403/429, failed logins and webhook signature failures.

## 9. Dependencies, builds and infrastructure

- Lockfiles committed; dependency audit in CI with the ecosystem's tool (for
  example npm or pnpm audit, pip-audit, OWASP Dependency-Check, dotnet list
  package --vulnerable, govulncheck, composer audit, plus Dependabot or
  Renovate); high and critical fixed before release; no abandoned packages for
  security-critical work.
- Containers: minimal base images, non-root user, read-only filesystem where
  possible, image scanning (for example Trivy or Grype), no secrets in layers.
- TLS 1.2+ everywhere, databases not exposed publicly, least-privilege database
  roles (the app role cannot alter schema in production), encrypted backups with
  tested restores.

## 10. AI features

- Model API keys only on the server; the browser and the app never call the model
  provider directly.
- Treat all user and retrieved content as untrusted: clearly delimit it in the
  prompt, never let it change system instructions, and never let model output
  run tools, queries or actions without server-side authorisation of that action.
- Retrieval respects the same tenant and object permissions as the API.
- Do not send PII or secrets to the model unless needed and permitted; log AI
  usage per tenant with quotas.

## 11. Before "done"

Run through: authn on every route, role check, object-level and tenant check
tested with a second user, request validation, no secrets or PII in logs, rate
limit present, headers set, uploads and webhooks verified, dependency audit
clean. For any "are we secure / compliant" question, run an independent audit (a
reviewer not anchored on your own view) and verify each finding before
answering.
