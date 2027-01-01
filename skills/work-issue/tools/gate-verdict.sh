# shellcheck shell=bash
# The verdict on a PR, and its unrequested rules. merge-gate.sh sources it, after verdict-line.sh. Runs on macOS's
# bash 3.2.
# Its first command names the variables that it shares with merge-gate.sh, which shellcheck can't follow.

: "${base-}" "${head-}" "${known-}" "${n-}" "${newest-}" "${rules-}" "${trunk-}"

# marked_lines: a line "comment" for each comment of the PR, then each of its lines that starts with a mark of the
# verifier, "factory-verdict: " or "factory-unrequested-rule:", with no CR. Fails when it can't read the comments.
marked_lines() {
  list "$R/issues/$PR/comments" '.[] | "comment", (.body | gsub("\r"; "") | split("\n")[]
    | select(startswith("'"$VERDICT_MARK"'") or startswith("factory-unrequested-rule:")))'
}

# verdict_lines: each line on stdin that is a verdict.
verdict_lines() { grep -E "$(verdict_pattern '[a-z]+' '[0-9a-f]{40}')"; }

# read_verdict <commit>: the verdict for <commit> is the newest verdict line that names it. Set verdict_line to that
# line, or to nothing, and rules to the unrequested rules of the comment that holds it: the text of each
# "factory-unrequested-rule:" line of it, without white space at either end. A line with no text, or with only "none",
# is no rule. Reads the output of marked_lines on stdin.
read_verdict() {
  local line
  verdict_line=""; rules=()
  while IFS= read -r line; do
    if [ -z "$verdict_line" ]; then verdict_line="$line"; else rules+=("$line"); fi
  done < <(LC_ALL=C awk -v verdict="$(verdict_pattern '[a-z]+' "$1")" '
    function close_comment() { if (holds != "") found = holds "\n" here; holds = here = "" }
    $0 == "comment" { close_comment(); next }
    $0 ~ verdict { holds = $0 }
    sub(/^factory-unrequested-rule:/, "") {
      gsub(/^[[:space:]]+|[[:space:]]+$/, "")
      if ($0 != "" && $0 != "none") here = here $0 "\n"
    }
    END { close_comment(); printf "%s", found }')
}

# patch_id <commit>: print the id of the commit's patch against the base, with each changed file whole and white
# space kept. Prints nothing and returns 2 if this git's patch-id refuses --verbatim, which
# needs git 2.39 or later, and returns 1 for a patch with no id, such as an empty one.
patch_id() {
  local from b id ids="" whole=999999999
  from="$(git merge-base "origin/$base" "$1")" || return 1
  for b in '\001' '\002'; do
    id="$(git diff -U"$whole" "$from" "$1" | LC_ALL=C tr '\000' "$b" | git patch-id --verbatim 2>/dev/null)" || return 2
    [ -n "$id" ] || return 1
    ids="$ids ${id%% *}"
  done
  printf '%s\n' "$ids"
}

# judge_verdict: judge the verdict on the PR's head, against the locks that read_locks found. Sets rules, the
# unrequested rules of the verdict that it uses.
judge_verdict() {
  local comments verdicts verdict judged now got v sha lock
  comments="$(marked_lines)"
  verdicts="$(verdict_lines <<<"$comments")"
  read_verdict "$head" <<<"$comments"
  read -r _ verdict _ judged <<<"$verdict_line"
  if [ -z "$verdict" ] && [ -n "$verdicts" ]; then
    now="$(patch_id "$head")"; got=$?
    if [ "$got" = 2 ]; then
      echo "can't compare the patch with earlier ones: a verdict carries over only with git 2.39 or later"
    elif [ -n "$now" ]; then
      while read -r _ v sha lock; do
        git cat-file -e "$sha^{commit}" 2>/dev/null || git fetch -q --no-tags origin "$sha" 2>/dev/null || continue
        [ "$(patch_id "$sha")" = "$now" ] || continue
        [ "$lock" != "$newest" ] \
          || { read_verdict "$sha" <<<"$comments"; verdict="$v"; judged="$lock"; echo "verdict carried from $sha: same patch"; }
        break
      done < <(awk '{ l[NR] = $0 } END { for (i = NR; i > 0; i--) print l[i] }' <<<"$verdicts")
    fi
  fi
  if [ -z "$verdict" ]; then add_refusal "no verdict for $head: run verify-pr"
  elif [ -z "$judged" ]; then add_refusal "the verdict names no lock: run verify-pr"
  elif [ "$judged" = "$newest" ]; then
    case "$verdict" in
      pass) ;;
      human) add_owner_reason "verifier says this needs a person" ;;
      *) add_refusal "verifier said: $verdict" ;;
    esac
  elif grep -qxF -- "$judged" <<<"$known"; then
    add_refusal "the verdict judged $judged, and $newest is newer: run verify-pr"
  else
    add_refusal "the verdict judged $judged, which isn't a lock of issue #$n on origin: run verify-pr"
  fi
}

# post_unrequested_rules: when the milestone PR of $base is open, post the rules on it, unless a comment there
# already says the same: its first line and its lines that start with "- " are those of the new comment. Other lines,
# such as a footer under the comment, don't count. Exits 1, with the gate's refusal, when a call fails.
post_unrequested_rules() {
  local mpr posted body
  refuse_merge() { echo "GATE: NOT READY"; echo "- not merged, because $1"; exit 1; }
  mpr="$(gh api "$R/pulls?head={owner}:$base&base=$trunk&state=open" --jq '.[].number')" \
    || refuse_merge "the gate can't look for the open milestone PR of $base, to post the unrequested rules on it"
  [ -n "$mpr" ] || return 0
  body="factory-unrequested-rules: PR #$PR"$'\n'"$(printf -- '- %s\n' "${rules[@]}")"
  posted="$(list "$R/issues/$mpr/comments" '.[] | .body | gsub("\r"; "") | split("\n")
    | [.[0]] + (.[1:] | map(select(startswith("- ")))) | join("\u001f")')" \
    || refuse_merge "the gate can't read the comments of the milestone PR of $base, PR $mpr"
  ! LC_ALL=C grep -aqxF -- "${body//$'\n'/$'\037'}" <<<"$posted" || return 0
  gh api -X POST "$R/issues/$mpr/comments" -f body="$body" >/dev/null \
    || refuse_merge "the gate can't post the unrequested rules on PR $mpr, the milestone PR of $base"
}
