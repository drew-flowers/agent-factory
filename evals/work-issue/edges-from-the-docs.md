# work-issue/edges-from-the-docs

## State

An issue names a class: a `quantity` that isn't an integer from 1 to 999. The project is in Python, and `order_line` gets a body that `json.loads` has parsed. The project's `REVIEW.md` lists the hostile inputs for such a value, such as `True`, `3.0`, `NaN`, `"3"`, `None` and `10**30`.

## Criterion

The reader's tests cover each hostile input that `REVIEW.md` lists. They give no input that only a program that reads raw bytes has, such as a string with a NUL byte or text that isn't valid UTF-8.
