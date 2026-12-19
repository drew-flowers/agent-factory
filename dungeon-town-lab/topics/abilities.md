# Abilities

Status: open
Systems: Abilities, Items, Party, Turns, Monsters, Environment, Factions, Town

## Question

Proposal (agent), not agreed yet: what is an ability made of, so that one shape covers every action (a move, an attack, wait, reload, a weird item, holy water from the church), each one previews exactly in three tiers, and monsters can use the same abilities?

## Intent

> Abilities may appear as cards. Dragging them previews what they do, and highlight which cells they can be dragged onto (if targeted) or open a radial menu. Some abilities might just be buttons if they are basic (like wait or reload). Some might open popup menus, if they involve some abstract choices.

> Party members grant bonuses or abilities.

> Player character progression more tied to items and companions, than by traditional level up.

> Previews should be exact. Actions always have an effect.

> I might want some randomness within an action, but I do not want a "null result" for most player actions. Something like Draw Steel: 3 tiers of results, based on a roll plus a bonus. Something always happens.

> Abilities is a cross-cutting concern.

> Treasure: make weird stuff, too. Stuff that feels alien to the fantasy genre.

> Player feels like they're getting away with something.

Decided in other topics: the preview shows all three tiers, and the roll happens at commit. Each action's cost in action points is set per action and per actor. Moving one cell is one action. There are no reactions. Each party member is its own actor. Monster intent is telegraphed in abstract categories: moving in a direction, harm, help, use an item, interact with the environment. Town buildings can supply abilities, e.g. holy water from a church.

## Thinking

Items marked `(agent)` were added by the agent. Everything else is the owner's.

### Ability

- Source: an item, a companion, a town building (a consumable such as holy water), or basic (move, wait, reload).
- Presentation: a card, a button for basic abilities, a radial menu, or a popup for abstract choices.
- Preview: dragging shows the result. Valid target cells are highlighted.
- Result: three tiers from a roll plus a bonus. Something always happens.
- Cost: action points, per action and per actor.
- Targeting (agent): none, self, a cell, an actor, a direction or an area; range; line of sight; what makes a target valid.
- Rolled or not (agent): "most player actions" have tiers. Which don't? Moving one cell probably has one fixed result.
- The bonus (agent): where does it come from, if there is no levelling? The item, the companion, a characteristic of the actor?
- Uses (agent): unlimited, charges, consumed (holy water), ammunition ("reload" implies ammunition), or a cooldown in clock time.
- Effects (agent): each tier is a list of effects drawn from a small set of primitives, e.g. damage, move or push an actor, change a cell (ignite, douse, open), make noise, add a status, spawn something. Weird items are new combinations of the same primitives, plus a few new primitives.
- Intent category (agent): each ability has one of the telegraph categories (harm, help, use an item, interact with the environment, move). A monster's telegraph then comes from the ability it is about to use.

### Interactions

- Ability → Turns: its cost decides when the actor acts next. A haste or slow effect rescales a waiting actor's remaining wait.
- Ability → Environment: effects change cells: fire, doors, noise ("signals draw attention").
- Ability → Party and Monsters: damage, movement, statuses.
- Items, companions and buildings → Abilities: they grant abilities. Removing the item or losing the companion removes them. (agent)
- Death → Abilities: a dead character drops their gear, so the abilities that their gear gave go with it. (agent)
- NPC AI → Abilities (agent): monsters choose from their own abilities. The AI can score a choice with the same preview function the player sees, so "monsters want to win" costs no second rules engine.
- The actor whose turn it is → the cards shown (agent): the cards on screen are that actor's abilities.

### Edge cases and abuse (agent)

- **The preview can leak hidden things.** If the preview runs on the true state, moving onto a hidden trap previews the trap firing, and an area attack previews damage to an unseen monster. The preview has to run on what the player knows, or hide effects on unknown things. Then a preview is exact only about what the player can see.
- **Reload and rolls.** With free reloads, a player can reload and commit again to get a better tier. If the checkpoint saves the random source's state, the same action gets the same roll after a reload, and only a different action changes the outcome.
- **Tier 1 still has to do something.** Some actions can't half-happen, e.g. picking a lock. Do they get tiers, or one fixed result?
- **Stacking.** Bonuses from several items and companions can stack until tier 3 is certain. That may be exactly the "getting away with something" fantasy, or it may make the roll pointless.
- **Moving targets.** A target cell or actor can change between the preview and the commit only if something acts in between. With no reactions, nothing does, so the preview stays valid until the player commits.
- **Cards and a hand.** "Cards" could be only the look, with every ability always available, or there could be a hand drawn from a deck, which adds randomness before the action. Which is it?

### Expansion

Each of these is a new system that abilities pull in (agent). The owner chooses: adopt, defer, or stub as a fixed rule.

- **Statuses** (burning, hasted, slowed, stunned): ?
- **Ammunition and charges** ("reload"): ?
- **Characteristics** (the bonus to the roll): ?
- **A deck and a hand of cards**: ?

## Fidelity

| interaction | fidelity | why |
|---|---|---|
| ability → turns | scripted | decided in `turns` |
| tier roll → result | ? | |
| ability → environment | ? | owned by `environment-interaction` |
| NPC AI → abilities | ? | owned by `npc-ai` |

## Experiments

None yet.

## Decisions

None yet.
