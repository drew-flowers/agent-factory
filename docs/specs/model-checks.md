# Model checks

How the factory finds the bad paths of a design before it builds the design.

## Intent

### Core

A model check tries every order of a design's paths, and shows each path that breaks a promise of the design. The quantity that matters: real bad paths found before the build, against the time that the check costs the owner.

### Derived from the core

- A path is a way in which the state of the product changes, such as a start, a load or a call. An actor is a person or a program that starts a path. A promise is a rule that holds after every path, such as "a refused call changes nothing".
- The check is for a design in which several paths, actors or promises must hold together. A person can trace a smaller design by hand.
- The owner never reads TLA+. The promises are in the owner's words, and a bad path is a list of steps in plain words.
- A model shows faults of its own text only. So each hit is confirmed outside the model before it becomes a criterion or an issue.
- Each rule of a model quotes the line of the spec that it comes from. A rule that no line gives is a gap in the spec, and the agent reports it.
- A new path can break a promise that held before. So a model stays with its spec, and runs again when the spec gains a path.
- A promise that holds because the checker didn't look is worse than no check. So the runner reports `holds` only after a complete search.

### What would feel wrong

- A small change that waits for a model check.
- A bad path that turns out to be a fault of the model, after the owner spent time on it.
- A model that no longer matches its spec.

## Behaviour

### In `/shape`

1. `/shape` offers a model check when a design adds a path, an actor or a promise to an area where several of them must hold together. It makes no offer when the area's spec already has a model, because step 5 runs that model again. The owner says yes or no. The yes takes the place of an experiment card.
2. On a yes, `/shape` runs the check in the same conversation. The agent lists the promises and the paths, from the [domain model](design.md#the-domain-model) when the design has one. It writes the model from the spec and the design, and runs it.
3. The agent sorts each hit before it shows the hit to the owner:
   - **The model is wrong.** The agent corrects the model, and runs it again.
   - **The code exists.** A probe on the real code confirms the hit, or shows that the model is wrong.
   - **The design is wrong or silent.** The owner settles it.
4. Each confirmed hit of the design becomes a criterion. A hit that the owner accepts becomes an out-of-scope line. A confirmed hit in shipped code, outside the design, goes to `/bug` or to the queue.
5. When a design changes a spec that has a model, `/shape` changes the model with the spec and runs it again. It asks the owner nothing first. This also holds for a small change. A decision of the owner during a milestone run doesn't run the model again. The next `/shape` that changes the spec does.
6. When the machine has no Java, or can't download the checker, `/shape` tells the owner that no model check ran. Then the design goes on.

See [ADR 0078](../adrs/0078-check-a-design-with-tla-inside-shape.md).

### In `/lab`

A model check is one type of experiment, with an experiment card. The model stays in the topic's folder while the topic is open. When the topic goes to `/shape`, its model moves beside the spec.

### The model

- The `.cfg` file gives only the first state, the next states, the promises and the constants. The runner refuses any other statement, because some of them cut the search short.
- A model is two files beside its spec: `<area>.tla`, and `<area>.cfg`, which names the promises. TLC reads only letters, digits and `_` in the name of a model. So in the two file names, `_` stands for each other character of `<area>`: the model of `merge-gate` is `merge_gate.tla`. A line in the spec's `## Behaviour` names the model.
- Each path is one named action of the model, and sets the variable `path` to its own name. TLC reports a state once, so without `path` it can hide a second path to the same state.
- A model keeps one fixed form, so that the runner knows each path and can tell which paths ran:
  - Each path is a definition in the model's own file, outside any `LET`. No other module holds the word `path`.
  - The word `path` stands only in these places. A comment or a string that holds it doesn't count.
    - The list of variables.
    - The write `path' = "<its own name>"`, in the definition of the path. The name is one word. The only operators that can follow it are `/\`, `\/` and `=>`, and `\land` and `\lor`, which mean the same as the first two. So a helper can't write the name for a path.
    - Directly before `=`, `#`, `/=`, `\in` or `\notin`, without the mark `'`. Examples are the first state `path = "Init"` and a promise such as `path # "Idle"`.
    - A definition that is only a tuple of variables, such as `vars == <<x, path>>`. The name `vars` then stands only as a subscript, such as in `[][Next]_vars`.
    - A subscript, such as `_path` or `_<<x, path>>`.
  - The mark `'` comes only right after the name of a variable.
  - A first state gives `path` a value that isn't the name of a path, such as `"Init"`.
- A path takes no value from a parameter or from `\E`, because the runner can't tell which values ran. The agent writes one path for each value. The runner doesn't check this rule.
- Each other place of `path` breaks the form, also one that only reads it, such as `log' = Append(log, path)`. The words around `path` can't show whether the model reads or writes it.

See [ADR 0079](../adrs/0079-a-model-lives-beside-its-spec.md) and [ADR 0084](../adrs/0084-a-model-writes-each-path-in-one-form.md).

### The runner

- `check-model.sh` runs TLC, the checker for TLA+. It downloads TLC 1.7.4 on first use, and refuses a file with another checksum.
- For each promise, it prints that the promise holds, or each path that breaks it, with the shortest steps to the break. It searches once for each promise, and doesn't go on from a state that breaks the promise. So one break never hides another, and a path that only runs after the break isn't in the list.
- It stops with an error, and prints `holds` for no promise, in each of these cases:
  - TLC can't parse the model.
  - TLC doesn't finish a search in 60 seconds. `FACTORY_MODEL_SECONDS` in the environment sets another limit.
  - The model has no state.
  - The model doesn't keep the fixed form. The error names each definition or statement that breaks the form.
  - A path of the model never runs.
  - TLC stops with an error of its own, or the machine has no Java or no TLC.
- These errors cover the models that an agent writes in good faith from the guide, with its mistakes, except in three cases. In each of them, the runner can print `holds` although a path never runs, so the guide warns of them:
  - A path forgets the mark `'`, and writes `path = "Jump"`.
  - An action never writes `path'`.
  - A path takes a value from a parameter or from `\E`, and one of the values never runs.
- The runner makes no promise for a model that someone writes to hide a path.
- The project's check and CI never run TLC. The tests of the runner use a fake `java`.

See [ADR 0080](../adrs/0080-the-runner-judges-tlcs-output.md).

## Out of scope

- Lean, and proofs about code.
- A comparison of a model with the product's code on every check.
- Questions about feel, speed, tuning or rounding. An experiment in `/lab` or a test answers those.
