# shellcheck shell=bash
# The factory's labels on GitHub. setup.sh and github-write.sh source this file. Runs on macOS's bash 3.2.

# setup_labels: print the name of each label that setup.sh creates, one a line. It leaves out factory:light, which
# issue.sh creates on its first use.
setup_labels() {
  printf '%s\n' factory:ready factory:in-progress factory:review factory:needs-human factory:flagged \
    factory:needs-refinement factory:no-lock factory:refactor type:bug risk:low risk:high
}

# label_style <name>: print the colour of the label, a space, then its description. Returns 1 when the factory has no
# such label.
label_style() {
  case "$1" in
    factory:ready) echo "0E8A16 Shaped and ready to build" ;;
    factory:in-progress) echo "FBCA04 An agent is building this" ;;
    factory:review) echo "1D76DB PR open, awaiting verification or the gate" ;;
    factory:needs-human) echo "D93F0B Stopped: the owner needs to decide" ;;
    factory:flagged) echo "C5DEF5 Merged into a milestone; check it at the milestone review" ;;
    factory:needs-refinement) echo "5319E7 Waiting for /shape: not for builders" ;;
    factory:no-lock) echo "BFD4F2 Changes only prose: no locked tests, so the gate shows it to the owner" ;;
    factory:refactor) echo "D4C5F9 Changes structure and no behaviour: no lock of its own" ;;
    factory:light) echo "C5DEF5 Changes only the words of a skill, not what a reader does" ;;
    type:bug) echo "D73A4A Breaks behaviour the owner approved" ;;
    risk:low) echo "C2E0C6 Tests can prove it and mistakes are cheap" ;;
    risk:high) echo "B60205 Always needs the owner" ;;
    *) return 1 ;;
  esac
}

# send_label <name> <gh api argument>...: call gh api with the arguments, then the colour and the description of the
# label. Returns gh's exit status.
send_label() {
  local color description
  read -r color description <<<"$(label_style "$1")"
  shift
  gh api "$@" -f color="$color" -f description="$description"
}

# create_label <name>: create the label on GitHub, with its colour and description. Returns gh's exit status.
create_label() { send_label "$1" -X POST "repos/{owner}/{repo}/labels" -f name="$1"; }

# update_label <name>: give the label on GitHub its colour and description. Returns gh's exit status.
update_label() { send_label "$1" -X PATCH "repos/{owner}/{repo}/labels/$1"; }
