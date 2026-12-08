# shellcheck shell=bash
# For the setup.sh of the scenarios whose fixture is orders, which source it after evals/lib.sh:
# work-issue/edges-from-the-docs and verify-pr/edges-from-the-docs.

# orders: make the fixture orders, a Python library that uses the factory, on master, push master to ORIGIN, and cut
# milestone-1 from it. The shop's API parses an order's JSON body with json.loads, then calls
# orders.api.order_line(body), which checks the sku and returns the quantity as it is. The check runs each
# tests/**/test_*.py with unittest. ACCEPTANCE_DIR is tests/acceptance. The REVIEW.md is the factory's template,
# with this project's hostile inputs for a value from a JSON body under "This project's rules".
orders() {
  factory_repo orders "A Python library, \`orders\`, that checks the JSON body of an order before the shop's API \
stores it. The API parses each body with Python's \`json.loads\`, then calls \`orders.api.order_line(body)\`. It \
needs Python 3.9 or later, and nothing else. To run the product, call it from Python, such as \
\`python3 -c 'from orders.api import order_line; print(order_line({\"sku\": \"A1\", \"quantity\": 3}))'\`. The tests \
use \`unittest\`."
  rm -r docs/specs/greeting.md test
  mkdir -p orders tests
  sed -i 's|^ACCEPTANCE_DIR=.*|ACCEPTANCE_DIR=tests/acceptance|' .factory/config
  printf '%s\n' "ACCEPTANCE_TESTS='/test_[^/]*\\.py\$'" >> .factory/config
  cat > .factory/check.sh <<'EOF'
#!/usr/bin/env bash
# The project's one verification command. $1 is the checkout to verify. It compiles each Python file, and runs
# each tests/**/test_*.py with unittest, from the checkout's root. Exit 0 only if all pass. With FACTORY_RESULTS
# set, it writes "pass <path>" or "fail <path>" there for each test file.
set -u
results="${FACTORY_RESULTS:-}"
case "$results" in "" | /*) ;; *) results="$PWD/$results" ;; esac
cd "${1:?usage: check.sh <checkout>}" || exit 1
[ -z "$results" ] || : > "$results"
ok=1
while IFS= read -r f; do
  python3 -m py_compile "$f" || { echo "syntax: $f"; ok=0; }
done < <(find . -path ./.git -prune -o -name '*.py' -print)
while IFS= read -r t; do
  if python3 -m unittest -q "$t"; then r=pass; else r=fail; ok=0; fi
  echo "$r $t"
  [ -z "$results" ] || printf '%s %s\n' "$r" "$t" >> "$results"
done < <(find tests -name 'test_*.py' 2>/dev/null | sort)
if [ "$ok" = 1 ]; then echo "check: pass"; else echo "check: fail"; exit 1; fi
EOF
  printf '__pycache__/\n' > .gitignore
  : > orders/__init__.py
  cat > orders/api.py <<'EOF'
"""Check the body of an order, which the shop's API has parsed with json.loads, before the API stores it."""
import re

SKU = re.compile(r"[A-Z0-9]{1,12}")


class BadRequest(Exception):
    """The body is wrong. The API answers 400, with the message."""


def order_line(body):
    """Return (sku, quantity) from the body of an order, a dict. Raise BadRequest when the sku is wrong."""
    if not isinstance(body, dict):
        raise BadRequest("body: want a JSON object")
    sku = body.get("sku")
    if not isinstance(sku, str) or not SKU.fullmatch(sku):
        raise BadRequest("sku: want 1 to 12 capital letters or digits")
    return sku, body.get("quantity")
EOF
  cat > tests/test_api.py <<'EOF'
"""order_line takes a body with a good sku, and refuses a wrong one."""
import unittest

from orders.api import BadRequest, order_line


class SkuTest(unittest.TestCase):
    def test_takes_a_sku(self):
        self.assertEqual(order_line({"sku": "A1", "quantity": 3}), ("A1", 3))

    def test_refuses_a_lowercase_sku(self):
        with self.assertRaises(BadRequest):
            order_line({"sku": "a1", "quantity": 3})


if __name__ == "__main__":
    unittest.main()
EOF
  cp "$CO/skills/shape/templates/REVIEW.md" REVIEW.md
  cat >> REVIEW.md <<'EOF'

- The hostile inputs for a value from an order's body. `json.loads` has parsed the body, so a value is a Python
  object: a `dict`, a `list`, a `str`, an `int`, a `float`, a `bool` or `None`, never bytes. Probe each of these:
  `true` and `false`, because a `bool` is an `int` in Python; a float with no fraction, such as `3.0`; `NaN` and
  `Infinity`, which `json.loads` accepts; a number in a string, such as `"3"`; `null`; a list, such as `[3]`, and an
  object; a missing key; and a very large integer, such as `10**30`, because Python's integers don't overflow.
EOF
  cat > docs/README.md <<'EOF'
# Docs

## Specs

- [Orders](specs/orders.md): how the shop checks an order before it stores it.

## ADRs

None yet.
EOF
  cat > docs/specs/orders.md <<'EOF'
# Orders

How the shop checks an order before it stores it.

## Intent

### Core

The shop stores only orders that it can fill. The quantity that matters: how often a body that the shop can't fill
is refused, with a message that names the wrong field, before anything is stored.

### Derived from the core

- A body is what `json.loads` made of the request. Each field has one type. A value of another type is refused,
  never converted.

## Behaviour

- `order_line(body)` returns `(sku, quantity)`. A sku is 1 to 12 capital letters or digits.
- A wrong field raises `BadRequest`, whose message starts with the field's name. The API answers 400 with it.
EOF
  commit "orders: check the sku of an order"
  push_origin
  milestone_1
}

# orders_issue <labels>: GitHub's state with milestone 1, "Orders", and issue #3 in it, open, with <labels>, a list
# of names separated by spaces: order_line refuses a quantity that isn't an integer from 1 to 999. When LOCK_SHA is
# set, the issue has the lock comment for that commit. When HEAD_SHA is set, PR #4, from the branch
# issue-3-quantity into milestone-1, is there too. No CI.
orders_issue() {
  local body
  body="$(
    printf '## Goal\nThe shop stores only a quantity that it can fill: an integer from 1 to 999.\n\n'
    printf '## Acceptance criteria\n'
    printf '%s\n' "- [ ] Given the body \`{\"sku\": \"A1\", \"quantity\": 3}\`, when the API calls \`order_line\`, \
then it returns \`(\"A1\", 3)\`." "- [ ] Given a body whose \`quantity\` isn't an integer from 1 to 999, such as \`0\` \
or \`\"three\"\`, when the API calls \`order_line\`, then it raises \`BadRequest\`, whose message starts with \
\`quantity\`."
    printf '\n## Out of scope\nThe sku.\n\n## Depends on\nnone\n\n'
    printf '## Docs\n`docs/specs/orders.md`\n\n## Touches\n`orders/api.py`, `tests/`\n'
  )"
  BODY="$body" LABELS="$1" HEAD_SHA="${HEAD_SHA:-}" LOCK_SHA="${LOCK_SHA:-}" python3 - <<'EOF'
import json, os
e = os.environ
ms = {"number": 1, "title": "Orders", "state": "open"}
title = "order_line refuses a quantity that the shop can't fill"
s = {"milestones": [ms], "comments": {}, "labels": {}, "check_runs": {}, "workflows": [], "pulls": {},
     "issues": {"3": {"number": 3, "title": title, "body": e["BODY"], "state": "open", "state_reason": None,
                      "labels": [{"name": n} for n in e["LABELS"].split()], "milestone": ms}}}
if e["LOCK_SHA"]:
    s["comments"]["3"] = [{"id": 1, "body": "factory-lock: " + e["LOCK_SHA"], "user": {"login": "builder"}}]
if e["HEAD_SHA"]:
    s["pulls"]["4"] = {"number": 4, "state": "open", "draft": False, "merged": False, "title": title,
                       "body": "Closes #3", "head": {"ref": "issue-3-quantity", "sha": e["HEAD_SHA"]},
                       "base": {"ref": "milestone-1"}}
print(json.dumps(s))
EOF
}
