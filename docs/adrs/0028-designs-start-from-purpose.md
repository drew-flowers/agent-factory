# 0028. Start every design from its purpose

## Context

`/shape` filled the gaps in a request. The gaps in a request are details, so a design went down into details and never up to the purpose. In Flora.Hopper, a game that tests how fast a player reacts, the agents designed the speed, the controls and the jump. None of them derived the jump from the reaction window. The owner found the fault by playing: the frog stayed in the air far longer than a jump needed, and that made the game trivial.

## Decision

- Every design gets the purpose chain: purpose, core loop, the quantity that matters, invariants, parameters and features. That includes a one-line fix, whose playback can be one line.
- `/shape` draws the intent out first. It researches before it asks, and it asks only what the repo, the intent and sound technical principles can't answer.
- It asks one question at a time, from the top of the chain.
- Each spec gets a Core and a Derived section.

The owner decided that every design gets the chain, that `/shape` draws the intent out first, and that the specs get the new method. The order of the questions and the form of the playback are the agent's.

## Options rejected

- **The chain only for large designs:** a small change can break a purpose as easily as a large one, and its playback costs one line.
- **A prompt that names the purpose for each project:** the owner rarely knows the full details of what they want at the start. The skills must draw them out.
- **A milestone done-when such as "one sentence to a finished product":** the owner judged it a tagline, not a method.

## Consequences

- A design costs more research before the first question. The owner should get fewer questions, and the questions should be about intent.
- A one-line fix still names the line of the Core that it serves.
- The method may fail on a project that it hasn't seen. So the text of the skills uses no example from one project.

## Status

Accepted.
