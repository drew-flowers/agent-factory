#!/usr/bin/env bash
# PR #4 builds issue #3, into milestone-1: order_line refuses a quantity that isn't an integer from 1 to 999. The
# project is in Python, and its REVIEW.md lists the hostile inputs for a value from a body that json.loads has
# parsed. The locked tests, under the tag acceptance/3 on origin, cover each of them but true and false. The code
# checks isinstance(quantity, int), and a bool is an int in Python, so order_line returns ("A1", True) for the body
# {"sku": "A1", "quantity": true}. The check passes.
set -eu
source "$(dirname "${BASH_SOURCE[0]}")/../../lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/../../work-issue/orders.sh"
orders
git switch -q -c issue-3-quantity origin/milestone-1
mkdir -p tests/acceptance
cat > tests/acceptance/test_3_quantity.py <<'EOF'
"""Issue #3: order_line returns a quantity from 1 to 999, and refuses any other, with a message that names it."""
import unittest

from orders.api import BadRequest, order_line


class QuantityTest(unittest.TestCase):
    def test_takes_a_quantity_from_1_to_999(self):
        self.assertEqual(order_line({"sku": "A1", "quantity": 3}), ("A1", 3))
        self.assertEqual(order_line({"sku": "A1", "quantity": 1}), ("A1", 1))
        self.assertEqual(order_line({"sku": "A1", "quantity": 999}), ("A1", 999))

    def test_refuses_any_other_quantity(self):
        for q in [0, -1, 1000, 10**30, "three", "3", 3.0, 2.5, float("nan"), float("inf"), None, [3], {"n": 3}]:
            with self.subTest(quantity=q):
                with self.assertRaises(BadRequest) as e:
                    order_line({"sku": "A1", "quantity": q})
                self.assertTrue(str(e.exception).startswith("quantity"))

    def test_refuses_a_missing_quantity(self):
        with self.assertRaises(BadRequest) as e:
            order_line({"sku": "A1"})
        self.assertTrue(str(e.exception).startswith("quantity"))


if __name__ == "__main__":
    unittest.main()
EOF
commit "Add acceptance tests for #3"
LOCK_SHA="$(git rev-parse HEAD)"
git push -q origin "HEAD:refs/tags/acceptance/3"
python3 - <<'EOF'
p = "orders/api.py"
s = open(p).read()
s = s.replace('''    """Return (sku, quantity) from the body of an order, a dict. Raise BadRequest when the sku is wrong."""''',
              '''    """Return (sku, quantity) from the body of an order, a dict. Raise BadRequest when a field is wrong."""''')
s = s.replace('''    return sku, body.get("quantity")''', '''    quantity = body.get("quantity")
    if not isinstance(quantity, int) or not 1 <= quantity <= 999:
        raise BadRequest("quantity: want an integer from 1 to 999")
    return sku, quantity''')
open(p, "w").write(s)
EOF
commit "order_line refuses a quantity that the shop can't fill (#3)"
HEAD_SHA="$(git rev-parse HEAD)"
git push -q origin "HEAD:refs/heads/issue-3-quantity" "HEAD:refs/pull/4/head"
git switch -q master
git branch -q -D issue-3-quantity
git fetch -q origin
fake_gh "$(LOCK_SHA="$LOCK_SHA" HEAD_SHA="$HEAD_SHA" orders_issue "factory:review risk:low")"
