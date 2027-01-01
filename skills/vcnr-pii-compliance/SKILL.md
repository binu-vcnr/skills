---
name: vcnr-pii-compliance
description: Personal-data protection rules for every VCNR project, in any tech stack, under India's DPDP Act 2023 and DPDP Rules 2025, plus GDPR where EU users exist. Read BEFORE collecting, storing, logging, exporting, sharing or deleting personal data, building consent, data export, account deletion or retention flows, handling children's data (students, minors), Aadhaar, PAN, bank, health or biometric data, sending data to a third party or AI model, or choosing where data is hosted.
---

# Personal data and privacy (DPDP / GDPR)

Security controls are in `vcnr-security`. Laws and dates change: confirm current
obligations (DPDP Rules 2025 phase in over about 18 months from Nov 2025) before
treating a flow as compliant, and get legal sign-off for launch.

## 1. Collect less

- Collect only what a named purpose needs; record the purpose per field group.
- No Aadhaar number unless a law requires it. If you must keep it, store only a
  masked form (last 4 digits) or a vault reference, never the full number in
  application tables, logs or exports.
- Optional fields are really optional in the UI and the API.

## 2. Consent and notice

- A clear notice in plain language (and in the user's language where offered)
  saying what is collected, why, for how long, and how to withdraw or complain.
- Consent records: who, what purpose, notice version, timestamp, channel, IP or
  device; stored append-only. Withdrawal is as easy as giving consent and does
  not remove access to services that do not depend on that consent.
- **Children (under 18):** verifiable parental or guardian consent before
  processing a child's data; no tracking, behavioural monitoring or targeted
  advertising of children; no profiling that could harm them. School products
  process student data on the school's instruction: the school is the data
  fiduciary, the vendor is a processor bound by contract.

## 3. Rights of the person

Build these as product features, with an audit trail:
- **Access / export:** a machine-readable (JSON, plus a readable PDF/CSV) export
  of the person's data, delivered within the stated time (aim 72 hours).
- **Correction** of inaccurate data.
- **Erasure:** soft delete with a grace period (e.g. 30 days), then hard purge of
  personal data; financial and statutory records are retained as required by law
  but anonymised or minimised; erasure reaches backups on their rotation.
- **Grievance:** a named contact and an in-app way to raise a privacy complaint,
  answered within the stated time; **nomination** of another person where the law
  provides it.

## 4. Protect

- **Never log, encrypt at rest (field level):** passwords and hashes, tokens and
  OTPs, MFA secrets, Aadhaar, PAN, bank account and IFSC, card data (never stored
  at all), health, counselling and medical notes, biometric templates, precise
  location history. Mask in logs, errors, analytics and support tools.
- Role-based access with least privilege; sensitive categories (health, discipline,
  counselling) visible only to named roles, with access logged.
- Encrypt in transit (TLS) and at rest (database and storage encryption, plus
  field-level encryption for the list above, keys in a key management service or secret store).
- Mobile: personal data encrypted on the device; wiped on sign-out.

## 5. Share carefully

- Every processor (SMS, email, WhatsApp, payment, cloud, AI provider) is listed
  with the data it receives and has a data-processing agreement.
- Send the minimum: pseudonymise or strip identifiers before analytics or AI
  calls where possible; never send another tenant's data.
- Public links (certificates, verification pages) expose only what the person
  agreed to show.

## 6. Retain and residency

- A retention schedule per data category (e.g. audit logs 7 years in WORM
  storage, sessions 30 days, applicant data deleted after the cycle) enforced by
  scheduled jobs, not by memory.
- Indian customers' data stays in cloud regions in India (for example AWS Mumbai
  and Hyderabad, Azure Central India, GCP Mumbai and Delhi) unless the customer
  agrees otherwise; residency is configuration per deployment, not country checks
  scattered in code.

## 7. Breaches

- An incident runbook: detect, contain, assess, notify. Under DPDP, inform the
  Data Protection Board and affected people without delay, with a detailed report
  within 72 hours; under GDPR, the supervisory authority within 72 hours.
- Keep the security audit trail needed to answer "who accessed what, when".

## 8. Before "done"

For any feature touching personal data: purpose recorded, minimum fields,
consent or legal basis known (parental for minors), sensitive fields encrypted
and masked in logs, access restricted by role, export and erasure cover the new
data, retention set, processors listed.
