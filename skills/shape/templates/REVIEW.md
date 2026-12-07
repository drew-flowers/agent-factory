# Review

The rubric for a review of a change to this project. The verifier reads it from the PR's base branch, so a PR can't change the rubric that judges it. `/code-review` reads it too.

## Findings

- A finding is only what would make the product wrong: a bug, a missed failure case, or a change outside the issue. Skip style. A reviewer told to find problems always finds something, and a fix for every remark adds needless code.
- A `fail` finding includes the command or test that shows the fault, and what it printed. A command shows a fault only when it runs the product as it really runs. A stand-in that you write for a tool or a system, such as a fake of another platform's command, shows only what you expect that tool to do. A fault that no command or test shows is a suspicion, not a finding. Write it as a note, or give `human` and say what the owner should check.

## This project's rules
