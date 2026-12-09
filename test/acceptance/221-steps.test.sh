#!/usr/bin/env bash
# #221: Given bench/run.sh --repo <owner/name> --variant <name> <issue>..., when it runs, then it does these steps for
# each issue in that repo:
#   1. It pushes the issue's base commit: the first parent of the merge commit of the issue's PR.
#   2. It applies the variant's patch, and sets its env: values.
#   3. It creates the issue again, with its body and labels.
#   4. It runs the builder command, BENCH_BUILDER, with BENCH_PROMPT or /work-issue <N> as its prompt.
# Here two closed issues, 5 and 3, each built on a different base, run in the order given, once each. The issues
# come from this repo's GitHub; the pushes go to the throwaway repo's git URL, BENCH_REMOTE, and the new issues to
# the repo that --repo names. <N> is the new issue's number.
source "$(dirname "$0")/../lib/factory.sh"
source "$(dirname "$0")/221-lib.sh"

b_built 5 40 null "Line one of five.
## Acceptance criteria
- [ ] It works."
printf 'rule one\nrule two\nrule end\nrule three\n' > "$WORK/rules.txt"
fx_commit main "Add a third rule"
g switch -q -C main origin/main
b_built 3 41 null
b_variant_t
unset BENCH_PROMPT

run_bench --repo o/bench --variant t --runs 1 5 3
expect_status 0
[ "$(calls)" = 2 ] || fail "the builder ran $(calls) times, not 2"

k=0
for n in 5 3; do
  k=$((k + 1))
  base="$(cat "$FX/base-$n")"
  # 1. The base commit reached the throwaway repo, and the builder's commit sits on it.
  git -C "$TARGET" cat-file -e "$base^{commit}" 2>/dev/null || fail "issue $n: the base $base isn't in the throwaway repo"
  [ "$(call_file $k parent)" = "$base" ] || fail "issue $n: the builder's commit's parent is $(call_file $k parent), not the base $base"
  # 2. The patch: "rule two" is gone, every other line stays. The env: values are set.
  want="rule one
rule end"; [ "$n" = 5 ] || want="$want
rule three"
  [ "$(call_file $k rules)" = "$want" ] || fail "issue $n: the builder's rules.txt is '$(call_file $k rules)', not '$want'"
  grep -qxF 'FACTORY_PARALLEL=3' "$CALLS/$k/env" || fail "issue $n: FACTORY_PARALLEL isn't 3: $(call_file $k env)"
  grep -qxF 'B_OTHER=a b' "$CALLS/$k/env" || fail "issue $n: B_OTHER isn't 'a b': $(call_file $k env)"
  # 3. The issue was created again before the builder ran, with its body and labels.
  new="$(jq -r --arg n "$n" '.[$n].body as $b | [.[] | select(.state == "open" and .body == $b)] | .[0].number // empty' \
    "$CALLS/$k/issues.json")"
  [ -n "$new" ] || fail "issue $n: the builder ran before the issue was created again: $(cat "$CALLS/$k/issues.json")"
  jq -e --arg new "$new" --arg n "$n" '.[$new] as $i | .[$n] as $o | $i.body == $o.body
    and ([$i.labels[].name] | sort) == ([$o.labels[].name] | sort)' "$CALLS/$k/issues.json" > /dev/null \
    || fail "issue $n: issue $new hasn't its body and labels: $(jq --arg new "$new" '.[$new]' "$CALLS/$k/issues.json")"
  jq -se '[.[] | select(.method == "POST" and (.path | test("^/?repos/o/bench/issues/?$")))] | length >= 1' \
    "$FAKE_GH_LOG" > /dev/null || fail "no issue was created in o/bench"
  # 4. The builder ran with /work-issue <N> as its prompt, in a clone of the throwaway repo.
  [ "$(tail -n 1 "$CALLS/$k/args")" = "/work-issue $new" ] \
    || fail "issue $n: the builder's prompt is '$(tail -n 1 "$CALLS/$k/args")', not '/work-issue $new'"
  [ "$(call_file $k origin)" = "$TARGET" ] || fail "issue $n: the builder's origin is $(call_file $k origin), not $TARGET"
done
no_repo_created
exit 0
