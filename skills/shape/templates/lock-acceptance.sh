#!/usr/bin/env bash
# PreToolUse hook: once an issue's acceptance tests are locked, block writes to them on that branch.
# Reading and running them stays allowed. This gives instant feedback. merge-gate.sh is the real
# enforcement, because no hook can read every shell command. Fails open, so a broken hook can't stop all work.
input="$(cat)"
# Windows paths arrive with escaped backslashes.
flat="$(printf '%s' "$input" | sed -E 's#\\+#/#g')"
# Judge the checkout the agent is working in, which may be a worktree.
cwd="$(printf '%s' "$flat" | sed -nE 's/.*"cwd"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -1)"
cd "${cwd:-${CLAUDE_PROJECT_DIR:-.}}" 2>/dev/null || exit 0
cd "$(git rev-parse --show-toplevel 2>/dev/null)" 2>/dev/null || exit 0
[ -f .factory/config ] || exit 0
source <(sed 's/\r$//' .factory/config)
branch="$(git branch --show-current 2>/dev/null)"
[[ "$branch" =~ ^issue-([0-9]+) ]] || exit 0
n="${BASH_REMATCH[1]}"; tag="acceptance/$n"
# lock-tests.sh locks with a branch acceptance/<N>; issues locked earlier have a tag of that name. Only refs
# already in the checkout count: the hook runs on every tool call, so it never asks origin.
[ -n "$(git for-each-ref --count=1 --format=x "refs/heads/$tag" "refs/remotes/*/$tag" "refs/tags/$tag")" ] || exit 0
# lock-tests.sh --amend opens the tests for fixing; the lock branches and tags stay guarded.
amending=""; [ -e "$(git rev-parse --git-path "factory-amend-$n")" ] && amending=1

block() {
  echo "Blocked: $1. Tests in $ACCEPTANCE_DIR are locked for this issue ($tag), because its criteria can't change once work starts." >&2
  echo "If you were asked for different behaviour, that's a new issue: finish this one as specified and add the request to the PR's 'For /shape' notes." >&2
  echo "If a test itself is wrong (it doesn't build, leaks, or misreads its criterion), unlock it with lock-tests.sh --amend \"<reason>\". If the criteria are wrong, escalate as work-issue step 7 says." >&2
  exit 2
}

case "$flat" in
  *'"tool_name":"Bash"'*|*'"tool_name": "Bash"'*|*'"tool_name":"PowerShell"'*|*'"tool_name": "PowerShell"'*)
    # Read the command from the raw JSON and undo its escapes, so quotes, tabs and line breaks reach the rules as
    # the shell sees them. Backslashes left over, as in Windows paths, become /, as in the rest of the input.
    raw="$(printf '%s' "$input" | sed -nE 's/.*"command"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p' | head -1)"
    bs="\\"; q='"'; bt='`'; sl=/; nl=$'\n'; tab=$'\t'; esc=$'\001'
    cmd=${raw//"$bs$bs"/$esc}; cmd=${cmd//"$bs$q"/$q}; cmd=${cmd//"${bs}r"/}; cmd=${cmd//"${bs}n"/$nl}
    cmd=${cmd//"${bs}t"/$tab}; cmd=${cmd//"$bs"/$sl}
    # A line that ends in \ (bash) or ` (PowerShell) continues on the next line, so join the two.
    cmd=${cmd//"$esc$nl"/ }; cmd=${cmd//"$bt$nl"/ }; cmd=${cmd//"$esc"/$sl}
    d="$(printf '%s' "$ACCEPTANCE_DIR" | sed 's/[.[\*^$/]/\\&/g')"
    w='(^|[;&|({`[:space:]])'
    # git, with any options before its subcommand, such as git -C <dir>, git -c <name>=<value> or git --no-pager.
    G="${w}([^[:space:];&|]*/)?git(\.exe)?([[:space:]]+(-[Cc]|--git-dir|--work-tree|--namespace|--config-env)[[:space:]]+[^[:space:]]+|[[:space:]]+-[^[:space:]]+)*[[:space:]]+"
    if [ -z "$amending" ] && grep -qE "$d" <<<"$cmd"; then
      # Only commands that write: redirection into the dir, in-place edits, and file or git operations that change files.
      grep -qE ">>?[[:space:]]*[^[:space:]]*$d" <<<"$cmd" && block "this command writes to the locked tests"
      grep -qE "${w}(rm|mv|cp|tee|touch|truncate|ln|Remove-Item|Move-Item|Copy-Item|Set-Content|Add-Content|Out-File|New-Item)[[:space:]][^;&|]*$d" <<<"$cmd" && block "this command changes the locked tests"
      grep -qE "${w}(sed|perl|ruby)[[:space:]][^;&|]*-i[^;&|]*$d" <<<"$cmd" && block "this command edits the locked tests in place"
      grep -qE "${G}(rm|mv|checkout|restore|reset|stash|apply|am|cherry-pick|revert)[[:space:]][^;&|]*$d" <<<"$cmd" && block "this git command changes the locked tests"
    fi
    grep -qE "${G}tag[[:space:]]+(-d|-f|--delete|--force|[^-[:space:]])" <<<"$cmd" && block "this command changes tags"
    grep -qE "${G}(update-ref|push[[:space:]].*(--delete|--force|-f[[:space:]]|:refs/tags|\+refs/tags))" <<<"$cmd" \
      && grep -qE "acceptance/|refs/tags|update-ref" <<<"$cmd" && block "this command changes the lock tag"
    # Each command of a list is judged on its own.
    cmds=${cmd//[;&|]/$nl}
    # A ref under acceptance/ in a command that takes refs, not files: acceptance/12, refs/heads/acceptance/12.1,
    # origin/acceptance/12 or acceptance/*.
    R="(^|[[:space:]:+'\"])([^[:space:]:+'\"]*/)?acceptance/"
    grep -qE "${G}(push|update-ref).*$R" <<<"$cmds" && block "this command changes a lock branch"
    grep -qE "${G}(checkout|switch)[[:space:]].*-[bBcC][[:space:]]+['\"]?(refs/heads/)?acceptance/" <<<"$cmds" \
      && block "this command makes a branch named like a lock"
    # git branch that names a lock, unless it only lists branches.
    segs="$(grep -E "${G}branch.*$R" <<<"$cmds" | sed -E 's/^.*[[:space:]]branch[[:space:]]/ /')"
    listing='[[:space:]](-[a-zA-Z]*l|--(list|contains|no-contains|merged|no-merged|points-at))([[:space:]=]|$)'
    changing='[[:space:]](-[a-zA-Z]*[dDmMcCfu]|--(delete|move|copy|force|set-upstream|unset-upstream|edit-description|track|no-track|create-reflog))'
    { grep -vE "$listing" <<<"$segs" | grep -q . || grep -qE "$changing" <<<"$segs"; } && block "this command changes a lock branch"
    ;;
  *)
    path="$(printf '%s' "$flat" | sed -nE 's/.*"(file_path|notebook_path)"[[:space:]]*:[[:space:]]*"([^"]*)".*/\2/p' | head -1)"
    [ -n "$amending" ] && exit 0
    case "$path" in */"$ACCEPTANCE_DIR"/*|"$ACCEPTANCE_DIR"/*) block "this edit targets a locked test" ;; esac
    ;;
esac
exit 0
