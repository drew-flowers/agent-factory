#!/usr/bin/env bash
# usage-part.sh <issue numbers>: print the part "### Usage" of counts.sh's section, after a blank line, from the facts
# on standard input, as counts.sh collects them. <issue numbers> is the milestone's, lowest first, with a space after
# each. The dollars are at the list prices in ../prices, beside this script. With no "usage-comment" fact, which marks a
# "factory-usage:" comment, it prints nothing. counts.sh's header says what the part holds. Runs on macOS's bash 3.2.
set -u
numbers="$1"
list="$(cd "$(dirname "$0")/.." && pwd)/prices"
facts="$(cat)"
grep -q '^usage-comment' <<<"$facts" || exit 0
prices=""
if [ -r "$list" ]; then
  prices="$(awk '{ sub(/\r$/, ""); n = split($0, f, " ") }
    n == 2 && f[1] == "date:" && f[2] ~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ { print "price-date\t" f[2] }
    n == 5 && f[2] ~ /^input=[0-9]+(\.[0-9]+)?$/ && f[3] ~ /^cache_write=[0-9]+(\.[0-9]+)?$/ \
      && f[4] ~ /^cache_read=[0-9]+(\.[0-9]+)?$/ && f[5] ~ /^output=[0-9]+(\.[0-9]+)?$/ {
        print "price\t" f[1] "\t" substr(f[2], 7) "\t" substr(f[3], 13) "\t" substr(f[4], 12) "\t" substr(f[5], 8) }' \
    "$list")"
fi
echo
echo "### Usage"
echo
awk -F '\t' -v issues="$numbers" '
  function readable(s) { return s ~ /^[0-9]+$/ && length(s) <= 15 }
  function add(scope, model,   i) {
    if (!((scope, model) in seen)) { seen[scope, model] = 1; models[scope] = models[scope] model "\n" }
    for (i = 1; i <= 4; i++) tok[scope, model, i] += v[i]
  }
  # line(scope): the models of the scope, sorted, each with its tokens and its dollars. Sets sum and unlisted.
  function line(scope,   k, list, i, j, t, m, d, out) {
    k = split(models[scope], list, "\n")
    for (i = 2; i < k; i++) { t = list[i]; for (j = i - 1; j >= 1 && list[j] > t; j--) list[j + 1] = list[j]; list[j + 1] = t }
    sum = 0; unlisted = 0; out = ""
    for (i = 1; i < k; i++) {
      m = list[i]
      out = out (out == "" ? "" : ", ") sprintf("%s input=%.0f cache_write=%.0f cache_read=%.0f output=%.0f", m,
        tok[scope, m, 1], tok[scope, m, 2], tok[scope, m, 3], tok[scope, m, 4])
      if (m in pin) {
        d = (tok[scope, m, 1] * pin[m] + tok[scope, m, 2] * pcw[m] + tok[scope, m, 3] * pcr[m] + tok[scope, m, 4] * pout[m]) / 1000000
        sum += d
        out = out sprintf(" $%.2f", d)
      } else { unlisted = 1; out = out " unknown" }
    }
    return out
  }
  function dollars() { return (unlisted ? "at least " : "") sprintf("$%.2f", sum) }
  $1 == "price-date" { date = $2 }
  $1 == "price" { pin[$2] = $3; pcw[$2] = $4; pcr[$2] = $5; pout[$2] = $6 }
  $1 == "fail" { fails[$2] += $3; tf += $3 }
  $1 == "usage" {
    n = split($3, f, " ")
    if (n == 3 && f[2] == "usage:" && f[3] == "unknown") { if (f[1] != "coordination") partial[$2]++; next }
    if (n != 6 || f[1] !~ /^[A-Za-z][A-Za-z0-9_-]*$/ || f[3] !~ /^input=/ || f[4] !~ /^cache_write=/ \
      || f[5] !~ /^cache_read=/ || f[6] !~ /^output=/) next
    v[1] = substr(f[3], 7); v[2] = substr(f[4], 13); v[3] = substr(f[5], 12); v[4] = substr(f[6], 8)
    for (i = 1; i <= 4; i++) if (!readable(v[i])) next
    for (i = 1; i <= 4; i++) v[i] += 0
    if (f[1] == "coordination") { add("coordination", f[2]); coord = 1 }
    else { add("#" $2, f[2]); has[$2] = 1 }
    add("total", f[2]); any = 1
  }
  END {
    if (date != "") printf "Dollars are estimates at the list prices of %s, from skills/run-milestone/prices.\n\n", date
    ni = split(issues, is, " ")
    for (i = 1; i <= ni; i++) {
      n = is[i]
      if (!has[n]) { printf "- #%s: usage unknown\n", n; continue }
      s = line("#" n)
      printf "- #%s: %s; fail verdicts %d%s; %s\n", n, s, fails[n], (partial[n] ? "; some usage unknown" : ""), dollars()
    }
    if (coord) { s = line("coordination"); printf "- coordination: %s; %s\n", s, dollars() }
    else print "- coordination: usage unknown"
    if (any) { s = line("total"); printf "- total: %s; fail verdicts %d; %s\n", s, tf, dollars() }
    else print "- total: usage unknown"
  }' <<<"$prices
$facts"
