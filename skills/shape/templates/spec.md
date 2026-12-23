# <Area>

What this area of the product does, as it will be once the milestone merges. A change edits this file in place.

## Intent

What must be true, and what would feel wrong, in words the owner approved. No quotes: say what the owner meant.

### Core

What this area is for, in one or two sentences, with the quantity that matters: the one or two measures that its purpose depends on.

### Derived from the core

A list of each invariant and parameter that follows from the Core, with its reasoning.

## Domain model

The things and the rules of this area, as they are true of the product, whatever the code does. A spec with no model leaves this section out. A thing has its model in one spec. A spec links a thing whose model is in another spec.

| Thing | States | What changes them | What it refuses |
|---|---|---|---|
| <thing> | <each state> | <each change> | <each refusal> |

Then the rules, one line for each, with its keeper: the one thing that makes sure the rule holds.

- <rule> Keeper: <thing>.

## Behaviour

What a user or another part of the product can observe. Link the ADRs that decided it.

## Out of scope

What this area doesn't do, and where that goes instead.
