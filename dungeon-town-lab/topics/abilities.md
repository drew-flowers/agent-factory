# Abilities

Status: open
Systems: Abilities, Items, Party, Turns, Monsters, Environment, Factions, Town

## Question

What is an ability made of, so that one shape covers every action (a move, an attack, wait, reload, a weird item, holy water from the church), each one previews exactly in three tiers, and monsters can use the same abilities?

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
- **Stacking.** Bonuses from several items and companions can stack until tier 3 is certain. That may be exactly the "getting away with something" fantasy, or it may make the roll pointless. With Draw Steel's dice (agent: 2d10 plus the bonus; tier 1 at 11 or less, tier 2 at 12 to 16, tier 3 at 17 or more), the odds are arithmetic and need no experiment:

  | bonus | tier 1 | tier 2 | tier 3 |
  |---|---|---|---|
  | +0 | 55% | 35% | 10% |
  | +1 | 45% | 40% | 15% |
  | +2 | 36% | 43% | 21% |
  | +3 | 28% | 44% | 28% |
  | +4 | 21% | 43% | 36% |
  | +5 | 15% | 40% | 45% |
  | +6 | 10% | 35% | 55% |

  Tier 1 becomes impossible only at +10, and tier 3 certain only at +15. So stacking shifts the odds steadily, and a cap on the bonus is a choice of content, not a need.
- **Moving targets.** A target cell or actor can change between the preview and the commit only if something acts in between. With no reactions, nothing does, so the preview stays valid until the player commits.
- **Cards and a hand.** "Cards" could be only the look, with every ability always available, or there could be a hand drawn from a deck, which adds randomness before the action. Which is it?

### Expansion

New systems that abilities pull in (agent), and the owner's choice for each:

- **Statuses** (burning, hasted, slowed, stunned): stubbed. Proposal for the stub (agent): a status is a tag on an actor with a duration on the clock. It can change speed or block some actions. Statuses don't interact with each other.
- **Ammunition and charges** ("reload"): adopted.
- **Cooldowns:** adopted, separate from the action point cost.
- **Characteristics** (a source of the roll's bonus): adopted.
- **A deck and a hand of cards:** deferred. "That's an intriguing idea. Let's table it for now."

## Fidelity

| interaction | fidelity | why |
|---|---|---|
| ability → turns | scripted | decided in `turns` |
| tier roll → result | scripted (agent) | a roll plus the bonuses picks a tier by fixed thresholds |
| hidden attribute → preview | rule-based (agent) | the preview hides effects on hidden things |
| resources → ability | rule-based (agent) | no ammunition, no charge, or a running cooldown makes an ability unusable |
| ability → environment | ? | owned by `environment-interaction` |
| NPC AI → abilities | ? | owned by `npc-ai` |

## Experiments

### E1: Does one ability shape express a sample of abilities, with exact three-tier previews that hide hidden things?

Agreed: the owner asked for no changes to the card.

- **Question:** can one shape (`IAction`, with `Action` and `TieredAction`) and a small set of effect primitives express each ability in the sample below, with a preview of each tier that equals the committed result and reveals nothing hidden?
- **Derivation:** the owner's answer to "which number in the specs does E1 test?" was "None". The experiment tests no number of the specs.
- **Expect:** if the idea holds, each sample ability is data: a target rule, a cost, a cooldown or resource, and an effect list per tier, built from primitives the others share. If not, some abilities need their own code, or each needs a new primitive.
- **Model:** in: a grid; actors with characteristics, speed and action points; the clock with the rules of `turns`; `IAction`, `Action` and `TieredAction`; target rules; ammunition, charges and cooldowns; statuses as the stub; the "hidden from player" attribute; cells with a fire flag, a door and a noise value, which effects can set but which don't spread. Faked: monsters stand still and don't choose actions. Left out: environment spreading (`environment-interaction`), NPC AI (`npc-ai`), the deck, the UI.
- **Sample abilities (agent):**
  1. Move one cell (Action).
  2. Wait (Action).
  3. Reload (Action; refills ammunition).
  4. Strike an adjacent actor (Tiered; damage).
  5. Shoot (Tiered; uses ammunition; range and line of sight).
  6. Shove (Tiered; pushes an actor 1–3 cells, possibly into fire).
  7. Kick a door (Action; opens it; makes noise).
  8. Light a torch on a cell (Action; sets fire).
  9. Throw holy water (Tiered; a consumable charge from the church; area; puts out fire, harms some monsters).
  10. Haste a companion (Tiered; status stub; rescales the companion's wait).
  11. Echo bell (weird; cooldown; makes noise at a distant cell).
  12. Swap places with a target you can see (weird; cooldown; a hidden monster in the path must not show in the preview).
- **Variants:** none.
- **Evidence:** for each ability, an ASCII picture of the state before, each tier's preview, and the committed result. A table of the primitives and which abilities use each. A list of each ability that didn't fit, and why.
- **Checks:** across 100 seeds of random states for each ability: the committed result equals the preview of the rolled tier; no preview contains a hidden thing; ammunition, charges and cooldowns never go below zero; the rules of `turns` hold after each action. Control: the same check with the hidden attribute ignored must find leaks, which shows that the leak check works.
- **Time-box:** one session. Stop after the twelfth ability, or at the first ability that needs a mechanism the Model line doesn't name.
- **Deviations:**
  - Entering a burning cell costs 2 hp (`Rules.Enter`). Shove "possibly into fire" needs a rule for what fire does, and the Model line names none. Move, Shove and Swap all use it.
  - `Wait` has no category among the owner's intent categories, so the sandbox adds `Idle`.
  - Shove can target any actor, an ally too. Holy water covers a radius of 0, 1 and 1 by tier, and its damage rises by tier. Haste doubles speed for 100, 200 or 300 clock units by tier. Echo bell has a cooldown of 500, Swap 300.
  - The view shows cooldowns and statuses as absolute clock times, so that a difference in the clock doesn't look like a difference on the board.
  - Added measures, not mechanisms: the indirect leaks are counted in four ways (the set of valid targets, the chosen target, the board, the clock). For each one, the sandbox runs the same preview on the player's knowledge (hidden actors removed, hidden cells taken as plain floor) and compares the player's view of the two.
- **Result:** run at commit `RESULT_COMMIT`. Evidence: `out/e1/summary.md` and `out/e1/evidence.md` (`dotnet run -c Release` in `experiments/e1-ability-shape`).
  - **The shape fits.** All 12 abilities are data: a target rule, a cost, a resource or a cooldown, and an effect list for each tier. They use 10 primitives: AddStatus, Area, Damage, MoveSelf, Noise, OpenDoor, Push, RefillAmmo, SetFire, Swap. No ability needed its own code. Two things didn't fit cleanly: waiting has no intent category, and AddStatus has to call the clock to rescale the wait, so the status stub touches Turns.
  - **Previews are exact:** 1,200 of 1,200 committed results equal the preview of the rolled tier, both in the player's view and in the full state. This holds by construction, because the preview runs the same function on a copy. The run confirms that nothing outside the state, such as a global random source, changes the result.
  - **The preview never shows a hidden thing directly:** 0 leaks. The control shows that the check works: with the hidden attribute ignored, 71–78 states in 100 show a hidden thing.
  - **Surprise: the preview leaks hidden things indirectly, in three ways.**
    1. **The clock.** In 19–37 states in 100, the time at which the next actor acts differs from what the player's knowledge gives. The jump reveals that a hidden actor acts sooner. This matters only if the game shows the clock or the turn order.
    2. **Target highlights.** In up to 20 states in 100, the set of valid targets differs from what the player can see: a hidden cell holds a wall, a door or a monster. For Kick door, 7 in 100 chosen targets were doors inside hidden cells.
    3. **The board.** In 4 Shove states in 100, the push stops early against a hidden blocker, and the preview shows the stop.
  - Ammunition and charges never went below zero. The rules of `turns` held after every action, the haste rescale included.
- **Decision:** waits for the owner.

## Decisions

- **Hidden things stay hidden in the preview.** Anything in the state can have a "hidden from player" attribute, and the preview doesn't reveal it.
- **A reload doesn't reroll.** The checkpoint saves the random source's state, so the same action after a reload gets the same roll.
- **Which actions roll is game content.** In OOP terms, "Action" and "Tiered Action" both implement "IAction". An Action has one result. A Tiered Action has three tiers.
- **The bonus can have several sources:** "actor characteristics, items, etc."
- **Cards are only the look.** Every ability the actor has is available. A deck is deferred.
- **Statuses** are stubbed. **Ammunition, charges and cooldowns** are adopted, and a cooldown is separate from the action point cost. **Characteristics** are adopted.
