# shellcheck shell=bash
# How lock-tests.sh asks for a lock: its comment on the issue, and the wait for the tag. lock-tests.sh sources it, and
# sets n, branch, marker and WAIT, and restart_push comes from first-lock.sh. Runs on macOS's bash 3.2.
: "${n-}" "${branch-}" "${marker-}" "${WAIT-}"

# push_lock <tag> [reason]: push the issue branch, set it to track itself on origin, comment "factory-lock: <HEAD>"
# on the issue, with the reason on the lines after it, and wait for the workflow to create <tag>. Exits. If an
# earlier run already posted that comment, wait for its tag instead of asking again.
push_lock() {
  git push -q origin "$branch"
  git config "branch.$branch.remote" origin
  git config "branch.$branch.merge" "refs/heads/$branch"
  ask_lock "$(git rev-parse HEAD)" "" "$@"
}

# ask_lock <commit> <again> <tag> [reason]: comment "factory-lock: <commit>" on the issue, with the reason on the
# lines after it, and wait for the workflow to create <tag>, as push_lock does. Exits. With <again> not empty, it
# posts the comment even if an earlier run posted one.
ask_lock() {
  local sha="$1" again="$2" tag="$3" id="" reply
  shift 2
  if [ -z "$again" ]; then find_request "$sha"; id="$request"; fi
  if [ -n "$id" ]; then
    echo "already asked for the lock of $sha on issue #$n: waiting for $tag"
  else
    id="$(printf 'factory-lock: %s\n%s' "$sha" "${2:+
$2}" | gh api "repos/{owner}/{repo}/issues/$n/comments" -F body=@- --jq .id)" \
      || { echo "couldn't comment on issue #$n to lock $sha: run lock-tests.sh again" >&2; exit 1; }
    echo "asked for $tag at $sha, in a comment on issue #$n"
  fi
  rm -f "$marker"
  local end=$((SECONDS + WAIT))
  while :; do
    if [ -n "$(git ls-remote --tags origin "refs/tags/$tag")" ]; then echo "locked: $tag"; exit 0; fi
    reply="$(gh api --paginate "repos/{owner}/{repo}/issues/$n/comments?per_page=100" \
      --jq ".[] | select(.id > $id and (.body | startswith(\"factory-lock refused:\"))) | .body" 2>/dev/null | head -n 20 || true)"
    if [ -n "$reply" ]; then
      printf '%s\n' "$reply" >&2
      if tr -d '\r' <<<"$reply" | LC_ALL=C grep -aqi 'start the branch again'; then restart_push; fi
      exit 1
    fi
    [ "$SECONDS" -lt "$end" ] || break
    sleep 3
  done
  echo "warning: no tag $tag on origin after ${WAIT}s. The factory-lock workflow may be slow or not installed:" \
    "check the issue's comments and the repo's Actions. The gate refuses the PR until $tag exists." >&2
  exit 0
}

# find_request <commit>: set request to the id of the issue's first "factory-lock: <commit>" comment, or to nothing.
# Exit 1 if the issue's comments can't be read.
find_request() {
  local ids
  ids="$(gh api --paginate "repos/{owner}/{repo}/issues/$n/comments?per_page=100" \
    --jq ".[] | select(.body | split(\"\\n\")[0] | rtrimstr(\"\\r\") == \"factory-lock: $1\") | .id")" \
    || { echo "couldn't read issue #$n's comments to lock $1: run lock-tests.sh again" >&2; exit 1; }
  request="${ids%%$'\n'*}"
}
