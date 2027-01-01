---
name: vcnr-india-gst
description: India GST rules for any VCNR project, in any tech stack, that issues invoices, quotes, orders, receipts, credit notes or payouts with tax. Read BEFORE computing GST, splitting CGST/SGST/UTGST vs IGST, validating a GSTIN or deriving a state code, numbering tax invoices, building GSTR-1, GSTR-3B, HSN summary or ITC reports, or deciding whether a fee is taxable. Uses exact decimals (never floats) and treats rates as dated configuration.
---

# India GST

Arithmetic follows `vcnr-engineering-standards` section 2 (an exact decimal type,
exact numeric database columns, decimals as strings on the wire, explicit
round-off). Each project keeps ONE GST module (for example a `gst` module in the
shared money or tax package); import it, never reimplement.

> Tax law changes. Rates, thresholds and dates below were correct to the best of
> knowledge in late 2026; confirm against current CBIC/GST Council notifications
> before relying on them, and keep them as data, not code.

## 1. Rates are dated configuration

- Rates come from a table keyed by HSN (goods) or SAC (services) with
  `effective_from` / `effective_to`, never hard-coded. The rate on a document is
  the one in force on its tax point, and is stored on the line.
- From 22 Sep 2025 (GST rationalisation) the main slabs are **0% (nil/exempt),
  5% and 18%**, with **40%** for specified luxury and sin goods, plus special
  rates (e.g. 3% gold, 0.25% rough diamonds) and compensation cess where still
  applicable. Documents dated before that keep the older 12% and 28% slabs, so
  old rates stay in the table.
- Exempt, nil-rated, zero-rated (exports, SEZ) and non-GST supplies are different
  categories; store the category, not just `rate = 0`.
- **Education:** services by an educational institution to its students
  (school tuition and fees, up to higher secondary) are generally exempt. Some
  items a school sells or charges for may be taxable; configure per fee head,
  default exempt for school fees, and let finance decide.

## 2. The split

- Compare the supplier's state code with the **place of supply** state code.
  - Same state: **CGST + SGST**, each half the rate (UTGST instead of SGST in a
    Union Territory without a legislature).
  - Different state, or export/SEZ: **IGST** at the full rate.
- Place of supply follows the IGST Act rules (for goods usually the delivery
  location; for services usually the recipient's registered location); store it
  on the document.
- Reverse-charge supplies are flagged and the recipient pays; show it on the
  invoice.

```
# pseudocode: exact decimals in, exact decimals out, via the project's money package
splitGst(taxable: Money, rate: Rate, interState: bool) -> GstSplit
  tax = taxable * rate / 100                        # full precision, no rounding yet
  if interState: return { cgst: 0, sgst: 0, igst: round(tax) }
  half = round(tax / 2)
  return { cgst: half, sgst: half, igst: 0 }        # CGST == SGST always
```

- Round per line or per document as the project's tax profile says (per line is
  common for GST invoices). CGST and SGST are each rounded so they are equal;
  the rupee round-off of the grand total is a separate **Round off** line.
- Discounts given on the invoice reduce the taxable value; tax applies after
  discount.

## 3. GSTIN

- Format (15 characters): 2-digit state code, 10-character PAN, entity number
  (1-9, A-Z), `Z`, check character.
  Regex: `^(0[1-9]|[1-2][0-9]|3[0-8]|97|99)[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$`
- Also verify the **check character** (mod-36 checksum over the first 14
  characters); the regex alone accepts typos.
- Normalise to uppercase and trim before storing; the first two digits give the
  state for place-of-supply logic.
- Keep the state code list as data (01 Jammu and Kashmir ... 37 Andhra Pradesh,
  38 Ladakh, 97 Other Territory, 99 Centre Jurisdiction).

## 4. Invoices and notes

- Tax invoice number: at most 16 characters, unique within a financial year
  (April-March) per GSTIN, consecutive in a series (letters, digits, `-` and `/`
  allowed). Generate from a per-series sequence inside the transaction.
- Mandatory fields: supplier name, address, GSTIN; invoice number and date;
  recipient name, address and GSTIN if registered; place of supply with state
  name and code; HSN/SAC per line (4 digits up to Rs 5 crore turnover, 6 digits
  above); description, quantity, unit, value, discount, taxable value; rate and
  amount of each tax; total in figures and in words (Indian system: lakh,
  crore; add a regional language where the product requires); reverse-charge
  flag; signature or digital signature.
- **E-invoicing** (IRN and signed QR from the IRP) applies above the turnover
  threshold (currently Rs 5 crore aggregate); **e-way bill** for goods movement
  above Rs 50,000. Make both switchable per organisation.
- Issued invoices are immutable. Corrections are **credit notes** or **debit
  notes** referencing the original, reported in returns.
- B2C invoices below the threshold may be summarised in returns; keep the detail.

## 5. Returns and reports

- GSTR-1 (outward supplies: B2B, B2CL, B2CS, exports, credit/debit notes, HSN
  summary, document summary), GSTR-3B (summary and payment), ITC ledger, HSN
  summary. Export as the portal's JSON schema plus Excel.
- Reports aggregate in the database (SQL or the store's equivalent) from the
  stored line values; never recompute old documents with today's rates.

## 6. Tests

- Golden files per rate, intra vs inter state, UT, reverse charge, discounts,
  per-line vs per-document rounding, round-off, credit notes.
- Property tests: CGST == SGST; sum of line taxes equals document tax under the
  chosen rounding; totals reconcile.
- GSTIN tests for valid, wrong checksum, wrong state code, lowercase input.
- Coverage floor 95% for the GST module.
