# Model checks

A model check tries every order of a design's paths, and shows each path that breaks a promise of the design. The model is written in TLA+, and TLC checks it. The owner never reads TLA+.

## When a model check fits

- A **path** is a way in which the state of the product changes, such as a start, a load or a call.
- An **actor** is a person or a program that starts a path.
- A **promise** is a rule that holds after every path, such as "a refused call changes nothing".

A model check fits a design in which several paths, actors or promises must hold together. A person can trace a smaller design by hand.

A model check doesn't answer a question about feel, speed, tuning or rounding. An experiment with a runner of its own, or a test, answers those.

## Write the model

A model is two files with one name, in the folder of its topic or beside its spec:

- `<Name>.tla` holds the paths and the promises. Its first line is `---- MODULE <Name> ----`. `<Name>` is letters, digits and `_`, with at least one letter.
- `<Name>.cfg` names the first state, the next states, the promises and the values of the constants.

Write the model in TLA+ itself, not in PlusCal. The runner refuses the translation of many PlusCal algorithms.

- Each path is one named action, which sets the variable `path` to its own name. TLC reports a state once, so without `path` it can hide a second path to the same state.
- Above each promise, quote the owner's words for it.
- Above each rule of a path, quote the line of the spec that it comes from. A rule that no line of a spec gives is a gap: write `Gap:` and the rule there, and report the gap to the owner.

The `.cfg` file holds only `INIT`, `NEXT`, `SPECIFICATION`, `INVARIANT`, `INVARIANTS`, `CONSTANT` and `CONSTANTS`. The runner refuses each other statement, because some of them cut the search short. Each promise is an `INVARIANT`.

## The form that the runner accepts

The runner reads the model to know each path and to tell which paths ran. So it takes only this form:

- Each path is a definition in the model's own `.tla` file, outside any `LET`. No other module holds the word `path`.
- The word `path` stands only in these places. A comment or a string that holds the word doesn't count.
  - The list of variables.
  - The write `path' = "<its own name>"`, in the definition of the path. The name is one word. The only operators that can follow the write are `/\`, `\/` and `=>`, and `\land` and `\lor`, which mean the same as the first two.
  - Directly before `=`, `#`, `/=`, `\in` or `\notin`, without the mark `'`. Examples are the first state `path = "Init"` and a promise such as `path # "Idle"`.
  - A definition that is only a tuple of variables, such as `vars == <<x, path>>`. The name `vars` then stands only as a subscript, as in `[][Next]_vars`.
  - A subscript, such as `_path` or `_<<x, path>>`.
- The mark `'` comes only right after the name of a variable.
- A first state gives `path` a value that isn't the name of a path, such as `"Init"`.

The form refuses some usual TLA+. Write it this way instead:

| refused | write |
|---|---|
| `UNCHANGED vars`, where `vars` holds `path`, such as in a step for "done" | `UNCHANGED <<x, y>>`, with each other variable that stays. A "done" step that stays in the model also writes `path'` with its own name, such as `path' = "Done"`. A step that only says "done" needs no place in the model: the runner accepts a state in which no path can run. |
| A history such as `log' = Append(log, path)` | A history of the path's own name: `log' = Append(log, "Edit")` |
| `path` on the right side of a comparison, as in `"Edit" = path` | `path = "Edit"` |
| A tuple inside a tuple: `vars == <<in, path>>` with `in == <<x>>` | One flat tuple of variables: `vars == <<in, path>>` |
| A path in a `LET` or in a second module | A definition in the model's own file |

When the runner refuses a model that breaks the form, its error names the parts that break it. Change the operators that the runner names, and run it again. For example, a helper that writes `path` for two paths breaks the form. Each of the two paths then writes `path'` itself.

The runner prints `holds` for some models in which a path never runs. Keep to these rules, and check each path against them before you run the model:

- Each path writes `path'`, with the mark `'`. An action with `path = "Jump"` only reads `path`, so the runner doesn't know it as a path.
- Each action of the next states writes `path'`. The runner doesn't know an action without it as a path, and says nothing about one that never runs.
- A path takes no value from a parameter or from `\E`. The runner sees that `Jump` ran, not that the jump of 60 ran. Write one path for each value, such as `Jump3` and `Jump60`.

## Keep the model small

Use the fewest values that can show a break. Take two users where a break needs a second user. Take two versions where it needs an old one and a new one. Give each count a bound in the path that raises it, because a search with no end stops the runner at its time limit. A model that hits the limit needs fewer values.

## Run it

The runner is `tools/check-model.sh` in the lab skill's folder, the folder that holds `references/`:

```bash
bash <lab skill folder>/tools/check-model.sh <folder>/<Name>.tla > <folder>/<Name>.out
```

It downloads TLC on first use. For each promise it prints that the promise holds, or each path that breaks it, with the shortest steps to the break. It doesn't go on from a state that breaks a promise, so a path that runs only after a break isn't in the list. After a fix, run it again.

| exit status | meaning |
|---|---|
| 0 | Each promise holds. |
| 1 | A promise is broken. The output names the path and the steps. |
| 2 | The runner can't say. It prints the cause on stderr, and no result. |

On exit 2, no promise counts as checked. Fix the cause and run it again. When the cause is that the machine has no Java or can't download TLC, tell the owner that no model check ran, and go on without it. `FACTORY_MODEL_SECONDS` in the environment sets another time limit than 60 seconds for each search.

## Run a control

A `holds` counts only when the model can show a break. Copy the model's two files to a temporary folder. In the copy, remove one rule that a promise needs. Where the rule is a write of a variable, write `UNCHANGED` for that variable in its place. Run the runner on the copy, and save its output as `<Name>-control.out` beside `<Name>.out`.

The runner must report the break, with exit status 1. On `holds`, the model doesn't test that promise: correct the model, and run both again.

## Sort each hit

A model shows faults of its own text only. So sort each hit before you show it to the owner:

- **The model is wrong.** Correct the model, and run it again.
- **The code exists.** A probe on the real code confirms the hit, or shows that the model is wrong.
- **The design is wrong or silent.** The owner settles it.

## Show a hit

Give the owner the promise in the owner's words, and the steps in plain words, with no TLA+. For the break that the control below shows: "You said that readers never see text that the reviewer didn't approve. The reviewer approves the text. Then the author edits it. Then a release shows the new text to readers."

## A complete model

The design: an author edits a text, a reviewer approves it, and anyone releases it to the readers. Two versions are the fewest that can show a break: one that the reviewer approved, and one that came after.

`Release.tla`:

```tla
---- MODULE Release ----
EXTENDS Naturals

CONSTANT Last     \* the last version that the author writes

VARIABLES draft,      \* the version that the author works on
          approved,   \* TRUE while an approval stands
          seen,       \* the versions that the reviewer approved
          live,       \* the version that readers see, 0 for none
          path        \* the path that ran last

vars == <<draft, approved, seen, live, path>>

Init == /\ draft = 1
        /\ approved = FALSE
        /\ seen = {}
        /\ live = 0
        /\ path = "Init"

\* The author writes a new version.
Edit == /\ draft < Last     \* a bound of the model, not a rule
        \* Spec: "An edit makes a new version of the draft."
        /\ draft' = draft + 1
        \* Spec: "An edit removes the approval."
        /\ approved' = FALSE
        /\ UNCHANGED <<seen, live>>
        /\ path' = "Edit"

\* The reviewer approves the draft.
Approve == \* Spec: "The reviewer approves the current version."
           /\ approved' = TRUE
           /\ seen' = seen \cup {draft}
           /\ UNCHANGED <<draft, live>>
           /\ path' = "Approve"

\* Anyone releases the draft.
Release == \* Spec: "A release needs an approval."
           /\ approved
           \* Spec: "A release shows readers the current version."
           /\ live' = draft
           /\ UNCHANGED <<draft, approved, seen>>
           /\ path' = "Release"

Next == Edit \/ Approve \/ Release

\* Owner: "Readers never see text that the reviewer didn't approve."
OnlyApprovedIsLive == live = 0 \/ live \in seen
====
```

`Release.cfg`:

```
INIT Init
NEXT Next
CONSTANT Last = 2
INVARIANT OnlyApprovedIsLive
```

The runner's output, with exit status 0:

```
OnlyApprovedIsLive: holds
```

The control removes the rule "An edit removes the approval": in the copy, `/\ approved' = FALSE` becomes `/\ UNCHANGED approved`. The runner's output, with exit status 1:

```
OnlyApprovedIsLive: broken by Release: Approve > Edit > Release
```
