# Financial engine

## Money and rounding

`Money` stores an integer number of minor units. UZS, USD, EUR and RUB use two decimal places; additional currencies can declare zero to six places. Supported monetary values and guarded stored money fields have an absolute limit of `9,000,000,000,000,000` minor units. Exceeding the supported range is an error, not a truncated value.

Decimal input and FX use `DecimalRatio` with `BigInt` numerator/denominator. Currency conversion is:

`targetMinor = roundHalfEven(sourceMinor × rateNumerator × targetFactor / (rateDenominator × sourceFactor))`.

There is no floating-point accounting. Doubles are used only for chart coordinates, progress rendering and benchmark milliseconds. Split allocations round at an explicit currency boundary and allocate the final remainder to the last split so the total is preserved.

## Journal convention

Positive postings are debits; negative postings are credits. Every posted transaction must have at least two postings, zero book-currency sum, and zero native-unit sum for each currency. Accounts are assets, liabilities, equity, income or expense. Asset balances are debit-normal; displayed borrowed principal is the negated liability balance.

| Operation | Debit | Credit | Ordinary income/expense effect |
|---|---|---|---|
| Opening balance | Wallet asset | Opening equity | None |
| Income | Wallet asset | Income account | Income |
| Expense | Expense account(s) | Wallet asset | Expense |
| Refund | Wallet asset | Original expense category | Reduces recorded expenses |
| Same-currency transfer | Destination wallet | Source wallet | None |
| Transfer fee | Fee expense | Source wallet | Fee only |
| Savings contribution | Savings wallet | Source wallet | None |
| Borrow principal | Wallet asset | Debt liability | None |
| Lend principal | Debt receivable | Wallet asset | None |
| Borrowed principal repayment | Debt liability | Wallet asset | None |
| Interest/loan service fee | Separate expense accounts | Wallet asset | Interest and fee only |
| Installment asset purchase | Asset at recorded purchase cost | Financed liability plus down-payment wallet | None |
| Balance reconciliation | Wallet/equity | Equity/wallet | None |

Foreign-currency transfers use per-currency clearing accounts and dated manual-rate snapshots. Reducing an asset or liability settles its proportional recorded carrying value. When its native balance reaches zero, its book balance reaches zero. Valuation differences balance through equity and do not inflate income or expenses. Net worth is assets minus liabilities, with current native balances converted using the selected dated local rate. An installment asset is carried at its recorded value; adjust that value manually when appropriate.

## Status and revision rules

Planned occurrences do not enter the ledger. New future-dated financial postings are rejected. The quick editor stores future income/expense entries as pending one-off rules. A manual confirmation can record an operation early; automatic recurrence waits until its scheduled time.

Posted entries and financial metadata are immutable. Editing an ordinary transaction creates a new journal and marks its predecessor `superseded`. Cancellation changes the status to `void`, removing its contributions from balances and summaries; restoration is validated before reactivation. A debt origin cannot be cancelled while dependent principal payments would leave an invalid position. Historical revisions remain inspectable.

## Budgets and goals

Eligible expenses come from posted expense accounts, net of refunds. Net negative eligible expenses are treated as zero for budget consumption. Transfers, opening equity and principal movements are excluded. A scoped budget can intersect category descendants/merged categories, a wallet and a member. A member's portion of a categorized split is allocated proportionally.

`remaining = limit + carry − spent`.

`safeDaily = remaining <= 0 or remainingDays <= 0 ? 0 : floor(remaining / remainingDays)`.

Days include the ending day. Thresholds are configurable percentages. Rollover creates closed-period snapshots and a carried remainder. These are closing snapshots, not retroactively reallocated cash: a later correction of an old transaction does not automatically redistribute previously allocated carry across every later budget period.

Goals own savings wallets in the profile's base currency. An initial existing savings balance is equity, while later contributions and withdrawals are wallet transfers. Daily/weekly/monthly plans use integer ceiling arithmetic. A completion estimate requires at least 28 observed days and positive net contributions; it is omitted otherwise.

## Debt and credit

Private debt tracks currency, counterparty, principal, optional stated annual rate and actual manual principal/interest payments. It does not infer bank terms or automatically accrue a private lender's interest. Borrowing is a liability; lending is a receivable.

The loan calculator supports annuity and differentiated schedules, zero interest, down payments and monthly fees. The annuity formula is evaluated as exact integer/rational arithmetic; interest is rounded per period and the last principal installment absorbs the residual. Principal sums to the financed amount. Bounds: 1–600 months, nonnegative APR up to 1,000%, and representable totals. A prepayment reduces principal and replaces unpaid estimates while preserving paid installments. Mathematical schedules do not claim to reproduce every lender's day-count or contract convention.

## Recurrence and time

Occurrence identity is `ruleId:YYYY-MM-DD`. A unique database constraint and transactional status check prevent double posting. Monthly/yearly rules retain the original anchor day, clamp to the final valid day and recover the anchor after February. Civil dates determine identity so changing time zone does not duplicate a civil occurrence.

A reconciliation creates pending due occurrences and retries pending/failed automatic occurrences. Missing FX or invalid archived entities leave a reviewable failure. Paused rules do not create/automatically post more occurrences. The bounded engine protects against excessive catch-up workloads; at most 5,000 candidate occurrences are generated in a single rule evaluation. Notifications are inexact and background execution depends on the OS.

## Parser and categorization

The parser tokenizes and applies local dictionaries, regexes, explicit date rules and edit distance. It handles Uzbek Latin/Cyrillic, Russian and English; thousands/millions/billions, abbreviated units and currency markers. Every result opens an editable review form. Missing or ambiguous amounts/dates are never silently committed.

Personal rules precede approved corrections; dictionary matches precede fuzzy suggestions. Conflicts remain a manual choice. Correction learning is explicitly selected by the user and stores a deterministic phrase rule. It does not train a model or use a network.

## Analytics and optional habits

Moving/weighted averages, exact linear forecasts, rounded standard deviation, IQR and frequency analysis are deterministic. The trend projection requires 28 tracked days and at least 14 active days within its recent 28-day window. It excludes future planned obligations and is labelled as a trend estimate. Health scoring additionally requires 90 days, 30 active days and recorded income; an insufficient sample shows no score.

Repeated-expense suggestions require equal titles/currency/amounts on at least three dates and regular adjacent gaps. They never create a subscription or transaction automatically. Analysis distinguishes category-marked essential/discretionary spending and unclassified fees. A frequency sample over 5,000 entries asks for a shorter period rather than returning a claim from a silently truncated sample.

Optional challenges use actual net transfers into goals during their date window. No award depends on foregoing food, medicine or other necessities. A no-spend day requires a user check-in and no positive posted expense entry for that day; untracked days are not assumed to be successful days.
