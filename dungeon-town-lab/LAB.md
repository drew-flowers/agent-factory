# Lab: Dungeon Town

What every topic shares. `/lab` keeps this current; `/shape` reads it.

Items marked `(agent)` were added by Claude and are proposals, not the owner's decisions. Change or delete them freely. Text with no mark is the owner's.

## Intent

> I'm looking for a game in the engine, not building an engine to support the game.

> The player is put in charge of a far-off, ruined castle town. The town is near dangerous, ancient dungeons, full of valuable loot. More focus on adventure, colony sim more as set dressing.

> Some series of absurd challenges that must be met by mastering the game systems. Player feels like they're getting away with something when they do. Should take 6h to beat.

> Dungeons: legitimately dangerous, with monsters and traps. Emergent play from environment simulation. 2–4m to clear a dungeon floor. Old school D&D, chaotic encounters, easy to get in over your head. More akin to a puzzle than a hack n slash.

> Player character progression more tied to items and companions, than by traditional level up.

Depth: keep the simulation as shallow as the fun allows. Every system starts at the lowest fidelity that could work. (agent, from the first quote)

## Decisions

### Actions and previews

- **Every action has an effect.** "Previews should be exact. Actions always have an effect."
- **Results come in tiers.** "I might want some randomness within an action, but I do not want a 'null result' for most player actions. Something like Draw Steel: 3 tiers of results, based on a roll plus a bonus. Something always happens."
- **The preview covers only the player's action.** "Just the player. Monster intent should be telegraphed but abstract, to maintain some surprise."
- **Monster intent is abstract.** "Monster is moving in this direction, monster is going to harm/help/use item/interact with environment."
- **The preview shows all three tiers.** The roll happens when the player commits, so the preview is exact about what can happen, not about which tier happens.
- **The game hides the clock.** The player doesn't see the clock or the turn order, because they reveal hidden actors (`abilities` E1).
- **The preview and the target highlights come from what the player knows.** A hidden thing can change the result at commit, as a surprise. The full rules are in [the abilities topic](topics/abilities.md).
- **Turns use action points on a clock, as in Caves of Qud.** Each action costs action points, set per action and per actor. A clock decides which actor acts next, and an actor that spends fewer points acts again sooner. The full rules are in [the turns topic](topics/turns.md).

What this implies (agent):

- The tactical model is a pure function, `state + roll + action → state`. A preview runs the action on a copy of what the player knows, once for each tier. If no hidden thing takes part, each tier that the preview shows is exactly what that tier does.
- A seeded random source feeds generation (floors, loot, monster rosters), tier rolls, and the choices that monster intent hides. Nothing else is random.
- The environment acts on a fixed schedule of the clock. How much clock time passes between its actions is not decided yet: it waits for a milestone in progress that supports a variable time per tick.

### The town and the campaign

- **The town between visits:** "Maybe not 'running' per se, but at least the illusion of it." Proposal (agent): don't tick the town during an expedition. When the party returns, resolve the days away in one catch-up step, and show the result as a log of events.
- **The town can fall, and that ends the game. There is no deadline.**
- **Reputation is per faction.** The Notoriety system holds one value for each faction.
- **Factions are game content.** The lab and the game provide the machinery, and the content decides how many factions there are and who they are. The monsters of a dungeon can form a faction, but there is no single faction of all monsters.
- **Factions influence NPC AI.** An NPC's behaviour depends on its faction.
- Proposal (agent): a faction is data. It has its members, its relation to each other faction, and its reputation with the player. The sandbox uses two or three placeholder factions, so that `npc-ai` can show monsters of rival factions fighting each other.
- **Challenges** come as decrees from the monarch, "but some may also come up by going deep into dangerous areas & dungeons".
- **Dungeons:** "Let's say there are 5 big, static, main quest dungeons, and some amount of procedurally generated ones." Floors keep state between visits: "they may be 'restocked', or inhabitants may react to the player's actions."
- **Raiders come from the dungeons that the player has disturbed.**
- **Town buildings can change what the party can do on a floor,** "for example, using holy water because you built a church".

### Danger and death

- **Getting out:** "move out the dungeon, use abilities to assist with this, or reload from a checkpoint."
- **Death** "costs a character, who drops their gear. Characters may potentially be recovered for reviving."
- **Free reloads are accepted for now,** although with them death never has to cost a character.

### Pacing

- **The 2–4 minute floor is not a target.** "This metric is completely arbitrary." No topic measures floor length for now.

### Tools

- **Engine:** Godot with C#.
- **The lab lives in this repo for now** (`dungeon-town-lab/` in agent-factory).
- The sandbox is plain C# with no Godot references (a class library plus a console runner), so experiments run headless and fast. (agent)
- When the lab moves into the game repo, exclude it from Godot's C# project (`<Compile Remove="lab/**" />`), because Godot compiles every `.cs` file below the project, and add the lab path to `PROTECTED` in `.factory/config`. (agent)

## Systems

Statuses are proposals (agent) until the owner confirms them.

| system | state | status | topic |
|---|---|---|---|
| Floor | grid, the clock | adopted (agent) | turns |
| Turns | each actor's speed, action costs, the time it acts next | adopted | turns |
| Abilities | targets, action point cost, cooldown, fixed or three-tier result, preview; cards are only the look | adopted | abilities |
| Resources | ammunition, charges, cooldowns (separate from action point cost) | adopted | abilities |
| Characteristics | each actor's characteristics, one source of roll bonuses | adopted | abilities |
| Statuses | burning, hasted, slowed, stunned | stubbed: a tag with a duration on the clock; statuses don't interact (agent) | abilities |
| Deck | a hand of cards drawn from a deck | deferred: "intriguing", tabled for now | — |
| Environment | fire, gas, liquid, noise, light, doors, traps | adopted: start with doors, noise, fire (agent) | environment-interaction |
| Monsters | roster, goals, telegraphed intent | adopted (agent) | npc-ai |
| Factions | members, relations between factions, reputation with the player | adopted: machinery only, with placeholder factions (agent) | npc-ai |
| Items | inventory; each item grants abilities | stubbed: a few hand-made items (agent) | abilities |
| Dungeons | per dungeon: stock, how its inhabitants react to the player (agent) | stubbed: a disturbance number per dungeon (agent) | fame-and-raids |
| Party | companions, hires, injuries, the dead and their dropped gear | adopted (agent) | fame-and-raids |
| Economy | gold, resources, wages | adopted (agent) | fame-and-raids |
| Notoriety | reputation per faction | adopted (agent) | fame-and-raids |
| Raids | source faction or dungeon, frequency, strength | stubbed: a resolved number, not a battle (agent) | fame-and-raids |
| Monarch | tribute, decrees, upgrades for sale | stubbed (agent) | — |
| Town | buildings, residents | stubbed: buildings only (agent) | — |
| Overland | named places (town, dungeons, faction bases, POIs) and the distances between them | stubbed: no hexes, roads, weather or road events | fame-and-raids |
| Residents | relationships, conflicts | deferred (agent) | — |

## Interaction matrix

Row acts on column. Each cell holds a short rule and its fidelity (scripted, rule-based, simulated), `—` for none by decision, or `?` for not yet explored. Fidelity proposals are marked (agent).

There are two scales: the macro scale ticks once per day, and the tactical scale ticks once per turn. Each scale has its own matrix, and a list joins them.

### Macro (1 tick = 1 day)

|               | Town                                     | Economy                                              | Notoriety                                                | Monarch                                | Party                                                             | Raids                                                        | Overland                                                             |
| ------------- | ---------------------------------------- | ---------------------------------------------------- | -------------------------------------------------------- | -------------------------------------- | ----------------------------------------------------------------- | ------------------------------------------------------------ | -------------------------------------------------------------------- |
| **Town**      | —                                        | buildings produce resources (rule-based, agent)      | buildings may affect or reflect faction reputation       | —                                      | buildings house party members                                     | defenses reduce damage (agent)                               | roads start at town                                                  |
| **Economy**   | pays for buildings (scripted)            | —                                                    | attracts both merchants and thieves                      | economy buys upgrades from the monarch | wages cap party size (rule-based)                                 | certain economy level triggers starts to raids               | resources build roads (scripted)                                     |
| **Notoriety** | brings people and merchants (rule-based) | different merchants appear, with different goods     | —                                                        | —                                      | more adventurers to hire (rule-based)                             | raids of different kinds (simulated, agent)                  | factions may share secret locations on overworld                     |
| **Monarch**   | decrees set the challenges (agent)       | rewards for tribute                                  | —                                                        | —                                      | special treasure given as tribute brings adventurers (rule-based) | monarch upgrades add to defenses                             | —                                                                    |
| **Party**     | companions live in town                  | wages for active expeditions drain gold (rule-based) | faction reputation of active party influenced by members | —                                      | —                                                                 | defends the town if home (agent)                             | travels, may provide bonuses, or unlock new options to events        |
| **Raids**     | damage buildings (agent)                 | steal resources (agent)                              | raid results affect reputation with raiding faction      | —                                      | injure residents and companions (agent)                           | —                                                            | raiding parties come from / return to bases accessible from overland |
| **Overland**  | —                                        | gather resources                                     | discovered POIs, history, rumors raise it (rule-based)   | —                                      | road events, weather (deferred)                                   | raiding parties are also subject to overland effects (agent) | —                                                                    |

### Tactical (1 tick = 1 turn)

Actors act by action points on a clock, so "1 turn" is one step of the clock, not one action per actor. The environment acts on a fixed schedule of the clock, at an interval not decided yet.

|                 | Party                                             | Environment                                                      | Monsters                                    | Items                       |
| --------------- | ------------------------------------------------- | ---------------------------------------------------------------- | ------------------------------------------- | --------------------------- |
| **Party**       | companion bonuses and abilities                   | every action changes it (scripted, decision)                     | attack; signals draw attention (rule-based) | use; pick up                |
| **Environment** | hazards, traps (rule-based)                       | fire spreads, gas ignites, doors block noise (simulated, agent)  | same rules as for the party (agent)         | burns, breaks (agent)       |
| **Monsters**    | attack, ambush, retreat, call allies (rule-based) | use it: open doors, set traps (rule-based)                       | call allies of their faction, flee together, fight rival factions (agent) | carry and use items (agent) |
| **Items**       | grant abilities as cards (scripted)               | weird items act on the environment's systems (rule-based, agent) | interact via player actions                 | —                           |

### Between the scales

- An expedition's result gives the macro scale its loot, gold, injuries, deaths and reputation changes. In `fame-and-raids` it is a stub: a distribution by party strength and depth. (agent)
- Special treasure from a floor can go to the monarch as tribute.
- Disturbing a dungeon makes raids from it more likely. Proposal (agent): each expedition adds to the dungeon's disturbance, and a restock lowers it.
- Town buildings add items or abilities on a floor, e.g. a church supplies holy water.
- A dead character's gear stays on the floor where they fell. Recovering the body may make a revival possible.
- Going deep into dangerous areas and dungeons can start a challenge.

## Feedback loops

None of these is confirmed yet.

- **Fame engine** (reinforcing, ?): treasure → reputation → adventurers → party strength → deeper floors → treasure.
- **Raid brake** (balancing, ?): reputation → raids → lost resources → fewer wages paid → weaker party → less treasure → less reputation.
- **Wealth draws raiders** (balancing, ?, agent, from "certain economy level triggers raids"): gold → raids → less gold.
- **Bought defenses** (reinforcing, ?, agent): gold → monarch upgrades → defenses → smaller raid losses → more gold. Unchecked, this one makes raids harmless late in the game.
- **Disturbance** (reinforcing, ?, agent): expeditions → disturbed dungeon → raids from it → the player goes back to deal with it → more disturbance. What balances it: restocking, clearing the dungeon?
- **Feud** (?, agent): raid results → reputation with the raiding faction → more or fewer raids from it. Whether this reinforces or balances depends on which way a won raid moves reputation.
- **Payroll** (balancing, ?): party size → wages → less gold → smaller party.
- **Tribute trade-off** (?, agent): treasure given as tribute brings adventurers, but leaves less to sell.
- **Noise spiral** (reinforcing, ?, agent): fighting → noise → more monsters → more fighting. What balances it: doors, retreat, monsters that flee?
- **Fire burns out** (balancing, ?, agent): fire → less fuel → less fire.

```mermaid
flowchart LR
  T[treasure] -->|+| N[reputation]
  N -->|+| A[adventurers]
  A -->|+| P[party strength]
  P -->|+| T
  N -->|+| R[raids]
  G -->|+| R
  R -->|-| G[gold and resources]
  G -->|+| P
  P -->|+| W[wages]
  W -->|-| G
  G -->|+| D[defenses]
  D -->|-| R
```

## Topics

Work the tactical topics in this order: `turns`, because the others act on its clock, then `abilities`, then `npc-ai` and `environment-interaction`.

| topic | status |
|---|---|
| [turns](topics/turns.md): action points, the clock, and the environment's schedule. Decided without an experiment | ready |
| [abilities](topics/abilities.md): cards, targets, action point costs, three tiers of result and their preview. Cross-cutting: it touches turns, NPC AI and environment interaction, and abilities come from items, companions and town buildings | ready |
| npc-ai: monster goals and abstract telegraphed intent, so that monsters "want to win" and still surprise | open |
| environment-interaction: fire, gas, noise, doors and traps, and how the party, monsters and items act on them. Also owns the sweep of how often the environment acts compared with what actions cost, once the variable time per tick is ready | open |
| fame-and-raids: does the macro loop avoid both a runaway and a death spiral (the town falls and the game ends), and does it pace to about 6 hours? (agent) | open |

## Open questions

None at the moment.
