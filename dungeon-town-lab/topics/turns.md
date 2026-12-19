# Turns

Status: ready
Systems: Floor, Turns, Party, Monsters, Environment

## Question

How does the tactical scale decide who acts next, and when does the environment act?

## Intent

> Actions and movement take a certain number of action points, determined per action, per actor. Fewer points means the actor may act again sooner.

> A pseudo-clock determines which actor in a scene may act next.

> The environment takes "turns" on a set schedule. We have a milestone in progress to support a variable time per tick, so the amount of time to advance per environment action is currently TBD.

## Thinking

Items marked `(agent)` were added by the agent. Everything else is the owner's.

### Actors

- Each party member is an actor on the clock. So is each monster.
- Each action has a cost in action points, set per action and per actor.

### Interactions

- Actor → clock: an action moves the actor's next turn later by the action's cost.
- Clock → actors: the actor whose next turn is earliest acts next.
- Clock → environment: the environment acts on a fixed schedule.
- Speed effects → actor: a change of speed while the actor waits rescales its remaining wait.

### Expansion

- Abilities that move more than one cell: game content, to be decided. Not part of this topic.
- How often the environment acts compared with action costs: moved to `environment-interaction`.

## Fidelity

| interaction | fidelity | why |
|---|---|---|
| actor → clock | scripted | the rules are decided; nothing in them needs an experiment |
| clock → environment | scripted, interval to be decided | waits for the variable time per tick |

## Experiments

None. Every question in this topic had an answer without one.

## Decisions

- Each party member is its own actor on the clock.
- Ties: when two or more actors are ready at the same time, the faster actor acts first, then the player's actor, then the actor with the lower ID.
- Moving one cell is one action. An ability may let an actor move further, but that is game content and is not decided.
- There are no reactions. No actor acts outside its turn: no attacks of opportunity, no overwatch, no traps that interrupt a move.
- A change of speed rescales the remaining wait of an actor that is waiting.
- When nothing hostile is near, the turn order stays as it is. The party members follow the leader, so the player controls only the leader.
- The game doesn't show the clock or the turn order to the player. The `abilities` topic decided this, because E1 found that the clock reveals hidden actors.

## Handoff

- **Intent:** see Intent above.
- **Decisions:** see Decisions above. All interactions are scripted. There is no stubbed or deferred interaction, except that abilities that move more than one cell are game content.
- **Invariants:**
  - The next actor is always the actor with the earliest next turn. Measure: in any state, compare the actor that acts with the next turn of every actor.
  - Ties: when actors are ready at the same time, they act in this order: higher speed, then the player's actor, then lower ID.
  - After an actor does an action, its next turn is the current time plus the cost of that action for that actor.
  - Moving one cell costs one action.
  - Only the actor whose turn it is changes the state, except the environment on its schedule.
  - The game doesn't show the clock or the turn order to the player.
  - When an actor's speed changes from s1 to s2 while it waits, its remaining wait is multiplied by s1 / s2. (agent: the formula is a proposal.)
  - The same seed and the same inputs give the same order of actions.
  - When nothing hostile is near, each party member follows the leader, and the order of turns doesn't change.
- **Parameters:** none known. The interval between the environment's actions waits for the variable time per tick.
- **Judged by feel:** none yet.
- **Reference:** none.
- **Open, each cheap to change:**
  - What "nothing hostile is near" means: a distance, line of sight, or no monster that is aware of the party. (agent)
  - The interval between the environment's actions.
