# Lab: Dungeon Town

What every topic shares. `/lab` keeps this current; `/shape` reads it.

Items marked `(agent)` were added by Claude and are proposals, not the owner's decisions. Change or delete them freely.

## Intent

> I'm looking for a game in the engine, not building an engine to support the game.

> The player is put in charge of a far-off, ruined castle town. The town is near dangerous, ancient dungeons, full of valuable loot. More focus on adventure, colony sim more as set dressing.

> Some series of absurd challenges that must be met by mastering the game systems. Player feels like they're getting away with something when they do. Should take 6h to beat.

> Dungeons: legitimately dangerous, with monsters and traps. Emergent play from environment simulation. 2–4m to clear a dungeon floor. Old school D&D, chaotic encounters, easy to get in over your head. More akin to a puzzle than a hack n slash.

> Player character progression more tied to items and companions, than by traditional level up.

Depth: keep the simulation as shallow as the fun allows. Every system starts at the lowest fidelity that could work. (agent, from the first quote)

### Decisions so far

- **Previews are exact.** "Previews should be exact. Actions always have an effect." No misses, and no hidden rolls when an action resolves.
- **The town while you're away:** "Maybe not 'running' per se, but at least the illusion of it." Proposal (agent): don't tick the town during an expedition. When the party returns, resolve the days away in one catch-up step, and show the result as a log of events.
- **Fail state:** "I'm not certain yet." Open.
- **Engine:** Godot with C#.

### What exact previews imply (agent)

- The tactical model is a pure function, `state + action → state`. A preview runs the action on a copy of the state, so the preview and the result can't differ.
- Randomness goes into generation (floors, loot, monster rosters) and into choices that are shown before the player acts. It never goes into how an action resolves.
- Open: does the preview cover only the player's action, or the monsters' reply as well? If it covers only the player's action, monster intent has to be telegraphed so the floor still reads as a puzzle.

### Where the code goes (agent)

- The sandbox is plain C# with no Godot references (a class library plus a console runner), so experiments run headless and fast.
- Godot's C# project compiles every `.cs` file below it. If the lab is inside the game repo, exclude it in the `.csproj` (`<Compile Remove="lab/**" />`) and add the lab path to `PROTECTED` in `.factory/config`.
- Open: does the lab go in a folder of the game repo, or in its own repo?

## Systems

Statuses are proposals (agent) until the owner confirms them.

| system | state | status | topic |
|---|---|---|---|
| Floor | grid, turn order, preview | adopted (agent) | dungeon-floor |
| Environment | fire, gas, liquid, noise, light, doors, traps | adopted: start with doors, noise, fire (agent) | dungeon-floor |
| Monsters | roster, goals, intent | adopted (agent) | dungeon-floor |
| Items | inventory, abilities as cards | stubbed: a few hand-made items (agent) | dungeon-floor |
| Party | companions, hires, injuries | adopted (agent) | fame-and-raids |
| Economy | gold, resources, wages | adopted (agent) | fame-and-raids |
| Notoriety | one number, or one per faction? | adopted (agent) | fame-and-raids |
| Raids | frequency, strength | stubbed: a resolved number, not a battle (agent) | fame-and-raids |
| Monarch | tribute, decrees | stubbed (agent) | — |
| Town | buildings, residents | stubbed: buildings only (agent) | — |
| Overland | hexes, roads, POIs, weather, road events | deferred (agent) | — |
| Residents | relationships, conflicts | deferred (agent) | — |

## Interaction matrix

Row acts on column. Each cell holds a short rule and its fidelity (scripted, rule-based, simulated), `—` for none by decision, or `?` for not yet explored. Fidelity proposals are marked (agent).

There are two scales: the macro scale ticks once per day, and the tactical scale ticks once per turn. Each scale has its own matrix, and a list joins them.

### Macro (1 tick = 1 day)

| | Town | Economy | Notoriety | Monarch | Party | Raids | Overland |
|---|---|---|---|---|---|---|---|
| **Town** | — | buildings produce resources, cost upkeep? (rule-based, agent) | ? | — | buildings give services: heal, repair? (agent) | defenses reduce damage? (agent) | roads start at town |
| **Economy** | pays for buildings (scripted) | — | ? | — | wages cap party size (rule-based) | ? | resources build roads (scripted) |
| **Notoriety** | brings people and merchants (rule-based) | merchants change prices? (agent) | decays? (agent) | ? | more adventurers to hire (rule-based) | more and stronger raids (simulated, agent) | ? |
| **Monarch** | decrees set the challenges? (agent) | rewards for tribute? | ? | — | special treasure given as tribute brings adventurers (rule-based) | ? | ? |
| **Party** | companions live in town? | wages drain gold (rule-based) | ? | — | — | defends the town if home? (agent) | travels |
| **Raids** | damage buildings? (agent) | steal resources? (agent) | ? | ? | injure residents and companions? (agent) | — | ? |
| **Overland** | — | gather resources | discovered POIs, history, rumors raise it (rule-based) | — | road events, weather (deferred) | roads make raids easier? (agent) | — |

### Tactical (1 tick = 1 turn)

| | Party | Environment | Monsters | Items |
|---|---|---|---|---|
| **Party** | companion bonuses and abilities | every action changes it (scripted, decision) | attack; noise draws them (rule-based) | use; pick up |
| **Environment** | hazards, traps (rule-based) | fire spreads, gas ignites, doors block noise (simulated, agent) | same rules as for the party (agent) | burns, breaks? (agent) |
| **Monsters** | attack, ambush, retreat, call allies (rule-based) | use it: open doors, set traps (rule-based) | call allies, flee together (agent) | carry and use items? (agent) |
| **Items** | grant abilities as cards (scripted) | weird items act on the environment's systems (rule-based, agent) | ? | — |

### Between the scales

- An expedition's result gives the macro scale its loot, gold, injuries, deaths and notoriety. In `fame-and-raids` it is a stub: a distribution by party strength and depth. (agent)
- Special treasure from a floor can go to the monarch as tribute.
- Do raiders come from the dungeons the player has disturbed? (agent) `?`
- Does a building in town change what the party can do on a floor? (agent) `?`

## Feedback loops

None of these is confirmed yet.

- **Fame engine** (reinforcing, ?): treasure → notoriety → adventurers → party strength → deeper floors → treasure.
- **Raid brake** (balancing, ?): notoriety → raids → lost resources → fewer wages paid → weaker party → less treasure → less notoriety.
- **Payroll** (balancing, ?): party size → wages → less gold → smaller party.
- **Tribute trade-off** (?): treasure given as tribute brings adventurers, but leaves less to sell. (agent)
- **Noise spiral** (reinforcing, ?, agent): fighting → noise → more monsters → more fighting. What balances it: doors, retreat, monsters that flee?
- **Fire burns out** (balancing, ?, agent): fire → less fuel → less fire.

```mermaid
flowchart LR
  T[treasure] -->|+| N[notoriety]
  N -->|+| A[adventurers]
  A -->|+| P[party strength]
  P -->|+| T
  N -->|+| R[raids]
  R -->|-| G[gold and resources]
  G -->|+| P
  P -->|+| W[wages]
  W -->|-| G
```

## Topics

| topic | status |
|---|---|
| dungeon-floor: does a small set of systems with exact previews give a 2–4 minute floor that reads as a puzzle and still surprises? (agent) | open |
| fame-and-raids: does the macro loop avoid both a runaway and a death spiral, and does it pace to about 6 hours? (agent) | open |

## Open questions

- Is there a fail state: can the town fall? Is there a deadline?
- Does the preview show the monsters' reply, or only the player's action?
- How does a party get out when it's in over its head, and what does death cost?
- Do floors keep their state between visits? How many dungeons and floors in 6 hours?
- Is notoriety one number or one per faction?
- How are the absurd challenges given to the player: decrees from the monarch? (agent)
- Does the lab go in the game repo or in its own repo?
