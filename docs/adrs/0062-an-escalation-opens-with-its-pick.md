# 0062. An escalation opens with its pick

## Context

An escalation lists options and asks the owner to choose. It needn't say which option the builder would take. In milestone 11 of a project that uses the factory, the owner read escalations about the heat of vaporisation and the wet-bulb temperature, with no pick. The owner said: "It's a loop of 'I don't know, look into it and do something that seems reasonable' that I'm getting pretty tired of."

## Decision

- The line after an escalation's question is `Recommended: <option>`, with one sentence on what the owner would notice if they choose it, in everyday words.
- Each term of the domain, such as the wet-bulb temperature, gets a gloss in everyday words where it first appears.
- When the options differ in intent and the question is about how the real world works, the builder looks for the answer in a source before it escalates. The escalation says which option the source supports, and names the source.
- The pick doesn't change who decides. The owner chooses, and may choose another option.

The owner agreed to this on 2026-12-20.

## Options rejected

- **No pick, so that the builder doesn't steer the owner.** The owner then does the research that the builder could do.
- **A pick only when the options don't differ in intent.** Then the builder takes the option itself, as ADR 0050 says, and nothing reaches the owner.

## Consequences

- The owner can answer most escalations in one word.
- The `ste` skill reads the pick and the gloss with the rest of the comment.
- A pick can be wrong, and the owner may accept it without reading the rest. The options and the evidence stay in the comment.

## Status

Accepted. After this file merges, only this section changes, such as "Superseded by NNNN".
