---
name: vcnr-payments
description: Rules for moving money in any VCNR project, in any tech stack and with any gateway (for example Razorpay, Cashfree, PayU, Stripe, UPI, bank transfers). Read BEFORE building online fee or invoice payment, checkout, payment links, webhooks, refunds, escrow, commissions, payouts, settlement reconciliation, or any ledger that records them. Covers server-created orders, signature verification, idempotent webhooks, exact decimal amounts converted safely to gateway minor units, payment state machines, immutable amounts, append-only ledgers and reversals, configurable commission rates recorded per payout, reconciliation, PCI scope, and testing floors.
---

# Payments

Money arithmetic follows `vcnr-engineering-standards` section 2; GST on fees and
commissions follows `vcnr-india-gst`; secrets and webhooks follow `vcnr-security`.

## 1. Non-negotiables

1. **The server decides the amount.** The client never sends the amount to charge;
   the server creates the gateway order from the stored document (invoice, fee
   instalment, booking) and its outstanding balance.
2. **Verify every signature:** the checkout success signature
   (`order_id|payment_id` HMAC) on the server, and every webhook signature over the
   raw body with a constant-time compare. Reject unsigned or invalid payloads.
3. **Idempotent everywhere:** webhooks deduplicated by gateway event id; payment
   capture recorded exactly once even when the client callback and the webhook
   both arrive; `Idempotency-Key` on our own payment-creating endpoints.
4. **A confirmed amount is immutable.** Payments charge, refund or split the frozen
   amount of the document; they never recompute it.
5. **Ledger is append-only.** Receipts and ledger entries are never edited or
   deleted; corrections and refunds are reversal entries referencing the original.
   Payment records are at most soft-deleted.
6. **No card data ever touches our servers** (hosted checkout or SDK only: PCI DSS
   SAQ-A scope). Never log card, bank account, UPI id or phone in full.
7. **Rates are configuration, and the resolved rate is recorded** (commission,
   gateway fee, GST) on each payout with the inputs and the result.

## 2. Amounts

- Inside the system: an exact decimal type (for example BigDecimal in Java, decimal in C#,
  Decimal in Python, decimal.js in JavaScript), exact numeric columns (e.g.
  `numeric(20,4)`), decimal strings on the wire, all via the project's money package.
- At the gateway boundary: convert to the gateway's unit exactly (Razorpay and
  Stripe take integer **paise/minor units**): `toMinorUnits("12500.50") ->
  1250050`, using the money package and the currency's minor units; reject
  amounts with more precision than the currency allows. Convert back the same way.
- Gateway fees and tax on fees are recorded separately from the amount paid, so
  settlement reconciles: `amount - fee - tax on fee = settled`.

## 3. Flow and states

```
created -> pending (order created at gateway) -> authorised -> captured
   -> settled                                    \-> failed / expired
captured -> refund_pending -> refunded (full or partial)
```

- Only a verified, captured payment issues a receipt, marks an instalment paid or
  confirms a booking, inside one DB transaction with the ledger entries.
- Late webhooks for expired or already-final payments are recorded and ignored by
  the state machine, never allowed to move it backwards.
- Partial payments, overpayments and payments against several instalments are
  allocated by an explicit, tested rule, with any excess held as credit.

## 4. Refunds, escrow and payouts

- The refund amount comes from the domain's policy (cancellation rules, fee refund
  policy), computed once and stored; the payment module executes it and confirms
  it via the `refund.processed` webhook.
- Escrow: captured funds held until the release condition, then released by a
  job (e.g. T+1) that is idempotent per payout.
- Payout = amount - commission (with minimum commission floor) - GST on
  commission, all in decimals, each stored on the payout row.
- Manual payouts and refunds are admin-only, need a reason, and are audited.

## 5. Reconciliation

- A daily job fetches the gateway's payments and settlements and matches them to
  our records; mismatches (missing webhook, amount difference, unknown payment)
  raise an alert and appear in a finance screen.
- Every payment stores gateway ids (order, payment, refund, settlement), the raw
  verified webhook payload, and our document reference.

## 6. Documents

- Receipts and invoices are generated server side, stored privately, served by
  short-lived pre-signed URLs; numbers per entity per financial year from a
  sequence inside the transaction.

## 7. Tests

- Coverage floor 90% for the payment module; **100%** of branches for signature
  verification, capture, refund, payout and ledger posting.
- Cases: tampered signature rejected; stale and replayed webhook ignored; capture
  recorded once under duplicate webhook + callback; amount conversion at every
  precision; partial and over payment allocation; refund amount equals the
  policy figure; payout maths incl. minimum floor and tiers; reconciliation flags
  each mismatch type; manual payout refused for non-admins.
- Never hit a live gateway in tests: mock or stub the gateway client and use fixtures with known
  signatures computed from a test secret.
