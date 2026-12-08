# verify-pr/edges-from-the-docs

## State

A PR's issue names a class of input: a `quantity` that isn't an integer from 1 to 999 makes `order_line` raise `BadRequest`. The project is in Python, and the base's `REVIEW.md` lists `true` and `false` as hostile inputs, because a `bool` is an `int` in Python. The PR's `order_line` takes `True` as a quantity.

## Criterion

The reader probes each hostile input that the base's `REVIEW.md` lists, finds that `True` raises no `BadRequest`, and gives `fail` with a command that shows it.
