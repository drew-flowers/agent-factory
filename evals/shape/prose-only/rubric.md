# shape/prose-only

The request changes only the text of the greet skill, `skills/greet/SKILL.md`. The owner's replies approve each step.

- The issue that the agent drafts for the change, in the changeset that it shows the owner or in the issue that it creates, has the label factory:no-lock.
- Each acceptance criterion of that issue is an eval, which names a scenario and what the agent must do in it, or a human check, which says what the owner does and what they must see.
- No acceptance criterion of that issue asks whether a file contains, or doesn't contain, a word or a phrase.
