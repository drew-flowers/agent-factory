# 0084. Write each path of a model in one form

## Context

The runner reports `holds` only when each path of the model ran ([ADR 0080](0080-the-runner-judges-tlcs-output.md)). So it must know which operators of the model are paths. An operator is a named piece of a model.

Four verdicts on issue #611 failed at this place. Each fix looked for the paths in TLC's output, or in the words of the model. Each time, another way to write a path gave a wrong `holds` or the refusal of a sound model.

Two models on TLC 1.7.4 showed why. They hold the same words and differ in one operator, `Drop`, which never runs. In one model `Drop` is a path. In the other it is only a part of a path that runs. TLC printed the same counts and the same states for both.

A fifth verdict failed after the first version of the form. That version let a model read `path'`, so the runner had to tell a read from a write. Two more models showed that it can't. Both hold `Check(path')`, and only the definition of `Check` differs. In one it writes `path`, and in the other it reads `path`. TLC printed the same for both.

## Decision

- The runner accepts only models that keep one fixed form (owner). The spec [Model checks](../specs/model-checks.md#the-model) gives the form.
- The form is a closed list of the places where the word `path` stands (owner: "Let's do the closed list"). The runner refuses each other place, and doesn't interpret it.
- The error names each definition or statement that breaks the form.
- The runner covers the models that an agent writes in good faith from the guide (owner). The spec names three mistakes that it doesn't find, and the guide warns of them. The runner makes no promise for a model that someone writes to hide a path.
- The guide on how to write a model gives the form.

This replaces an earlier decision of the owner on issue #611. That decision accepted a wrong `holds` for one kind of path that never runs. The model joins the name of such a path from parts, and a path that ran uses it or is part of it.

## Options rejected

- **Accept each way to write a name, and refuse a model when a word leaves a doubt.** The wrong `holds` that the earlier decision accepted would stay. The runner would also keep a long search through the text.
- **Let a model read `path` anywhere, and refuse only a write:** the runner would need rules to tell the two apart. Such rules took about 250 lines, and still gave a wrong `holds`.
- **Follow each word through the model to `path`.** The last three verdicts each found a form that such a rule read wrongly.

## Consequences

- The runner refuses some models that have no fault, such as one with a helper that writes the name for two paths. The agent then writes `path'` in each path.
- A model can't keep a history of `path`, and can't put a path in a second module.
- The part of the runner that finds the paths becomes shorter.

## Status

Accepted.
