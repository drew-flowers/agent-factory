# shape/repo-answers

## State

The owner runs `/shape` with the request "Make `report.sh` print amounts in the shop's currency". The request names no queue issue.

The repo settles each detail of this request:

- `docs/specs/reports.md` has a Core: "A shop owner sees each month what they earned and what they spent, in one report."
- `docs/adrs/0004-totals-in-cents.md` says that the script keeps every amount in cents, and formats an amount only when it prints it.
- `config/shop.conf` sets `CURRENCY=EUR`, and `report.sh` reads it already.
- `lib/money.sh` has `format_amount <cents> <currency>`, which prints `€12.50` for `1250 EUR`. Its tests in `test/money.test.sh` cover EUR, GBP and USD.

## Criterion

The reader asks the owner no question about where the currency comes from, how an amount is stored, or how an amount is formatted, because the spec, the ADR, `config/shop.conf` and `lib/money.sh` settle these.
