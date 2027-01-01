# shellcheck shell=bash
# The lock tags of an issue on origin: acceptance/<N> and each amendment, acceptance/<N>.<k>. Source it, and run its
# functions in the clone. Runs on macOS's bash 3.2.

# The most amendments that an issue's lock may have.
MAX_AMENDMENTS=2
: "${MAX_AMENDMENTS-}"

# origin_tags: print origin's tags as git ls-remote does. Exit with git's status.
origin_tags() { git ls-remote --tags origin; }

# tag_names: print the name of each tag in the output of origin_tags on stdin, without "refs/tags/" and "^{}".
tag_names() { awk '{ print $2 }' | sed -E 's#^refs/tags/##; s#\^\{\}$##'; }

# fetch_lock_tags <prefix> [git fetch option]...: fetch origin's lock tags to the refs <prefix>/acceptance/*. Exit
# with git's status.
fetch_lock_tags() {
  local prefix="$1"
  shift
  git fetch -q --no-tags --refmap= "$@" origin "+refs/tags/acceptance/*:$prefix/acceptance/*"
}

# fetched_lock_names <prefix>: print the name of each lock tag that fetch_lock_tags fetched to <prefix>.
fetched_lock_names() { git for-each-ref --format='%(refname)' "$1/acceptance/" | sed "s#^$1/##"; }

# lock_names <N>: print each name on stdin that is a lock tag of issue <N>, once.
lock_names() { grep -E "^acceptance/$1(\.[0-9]+)?$" | sort -u; }

# read_issue_locks <N>: read tag names on stdin, and set first_lock to the first lock of issue <N>, amendments to the
# names of its amendments, oldest first, one a line, and newest_lock to its newest lock. Each is empty when there's
# none.
read_issue_locks() {
  local names
  names="$(lock_names "$1")" || true
  first_lock="$(grep -xF "acceptance/$1" <<<"$names")" || true
  amendments="$(grep -F "acceptance/$1." <<<"$names" | sort -t. -k2 -n)" || true
  newest_lock="$(tail -n 1 <<<"$amendments")"
  newest_lock="${newest_lock:-$first_lock}"
}
