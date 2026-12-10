#!/usr/bin/env bash
# The ban on a real sleep under test/, in this repo's .factory/bans, line by line: one throwaway repo with a file
# under test/ for each line, and one run of bans.sh on it. The ban fires for each line that runs a sleep of a second
# or more, and for no other line: not for a comment, a look-alike name, a short sleep, or a computed one.
source "$(dirname "$0")/../lib/factory.sh"

# The banned word, built in two parts, so that the ban doesn't match this file.
S=sl; S="${S}eep"
fires=("$S 3" "  $S 10" "x=1; $S 2" "($S 3)" "{ $S 3; }" "\$($S 3)" "env $S 3" "/usr/bin/$S 1" "$S	3" "$S \"7\""
  "$S 1.0" "$S 3s" "$S inf" "echo a | $S 3" "\`$S 3\`" "[ -n \"\${#a}\" ] && $S 3")
quiet=("# $S 3 seconds" "  # then $S 3" "#$S 3" "fake_$S 3" "x$S 3" "my-$S 3" "a.$S 3" "$S 0" "$S 00" "$S 0.9"
  "$S .25" "$S \"\$POLL\"" "$S \$((n + 1))" "$S \"\$(cat f)\"" "$S" "${S}s 3" "$S() { :; }" "echo ${S}ing 3")

git init -q "$WORK" || fail "git init"
mkdir -p "$WORK/.factory" "$WORK/test"
cp "$ROOT/.factory/bans" "$WORK/.factory/bans" || fail "copy the bans"
i=0
for l in "${fires[@]}"; do printf '%s\n' "$l" > "$WORK/test/fire-$i.txt"; i=$((i + 1)); done
i=0
for l in "${quiet[@]}"; do printf '%s\n' "$l" > "$WORK/test/quiet-$i.txt"; i=$((i + 1)); done
g add -A
g commit -q -m "Lines"

(cd "$FX" && bash "$ROOT/.factory/rules/bans.sh" "$WORK") > "$OUT" 2>&1
i=0
for l in "${fires[@]}"; do
  grep -qF "test/fire-$i.txt:1: " "$OUT" || fail "the ban didn't fire for: $l"
  i=$((i + 1))
done
i=0
for l in "${quiet[@]}"; do
  grep -qF "test/quiet-$i.txt:" "$OUT" && fail "the ban fired for: $l"
  i=$((i + 1))
done
exit 0
