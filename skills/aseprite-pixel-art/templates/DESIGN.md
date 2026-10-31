# <Project> — pixel art design doc

The human half of the design language. The machine half is `style.lua`. Mark every rule
**[checked]** (enforced by the build) or **[eyeballed]** (judged on the contact sheet), and keep the two files in sync.

## 1. Intent

- Mood: <3–5 words, e.g. "toybox, bouncy, bold">
- Touchstones: <games/artists/eras this should sit next to>
- Not this: <what to avoid, e.g. "no gritty realism, no gradients">

## 2. Canvas & grid

- Sprite size: <32×32> [checked]
- Margin: <1px> clear of the canvas edge in every frame [checked: edge]
- Viewpoint: <side / top-down / ¾> [eyeballed]
- Ground line: <y = 29>; anchor/pivot: <bottom-centre> [eyeballed]
- One pixel scale everywhere: no mixed resolutions, no rotation of pixel art [eyeballed]

## 3. Colour

- Palette: <name, n colours> [checked: palette]
- Colours per sprite: <n> [checked: colors]
- Roles and target shares: <primary 60% / secondary 30% / accent 10%> ± <7> [checked: ratio, warn]
  - primary: <main mass>
  - secondary: <outline + shadow>
  - accent: <focal detail only>
- Role assignments by asset class: <e.g. props use warm primaries>
- Banned pairings: <…>

## 4. Light & form

- Light from: <top-left> [checked via px.part shading]
- Shadow: <secondary role, 1px band on the far edges> [checked via px.part]
- Outline: <1px, secondary role, every part outlined separately> [checked: outline_gaps, warn]
- Highlights: <accent rim on raised edges facing the light> [eyeballed]
- Anti-aliasing: <none>; dithering: <none> [eyeballed]

## 5. Shape language

- <Rounded vs. angular>, <proportions, e.g. heads ≈ ½ body height> [eyeballed]
- Minimum feature size: <2px>; no stray 1px nubs [checked: protrusions/isolated, warn]
- Readable silhouette at 1× in every frame [eyeballed]

## 6. Motion

- Frames per loop: <8>; durations <0.06–0.45s> with holds on key poses [eyeballed]
- Principles: <anticipation, squash & stretch up to ±30%, overshoot> [eyeballed]
- Tags: <one tag per animation, named by action> [eyeballed]

## 7. Asset classes

| class | size | roles | motion | notes |
|---|---|---|---|---|
| <character> | <32²> | <…> | <idle loop> | |
| <prop> | <32²> | <…> | <reaction> | |

## 8. Output contract

- Files: `out/<name>.aseprite` (indexed, style palette), `.gif`, `_sheet_x8.png`
- <Engine-facing formats: sheet layout, JSON format, naming> (add when an engine is chosen)

## 9. Validation policy

| check | level | rationale |
|---|---|---|
| palette, colors | fail | non-negotiable |
| ratio, outline_gaps, protrusions, isolated, edge | warn | intent matters; accepted exceptions are logged below |

## 10. Canon

Approved by: <owner>. Files in `design/canon/`. Every new asset is compared side by side with these.

| asset | approved | notes |
|---|---|---|

## 11. Decisions & accepted exceptions

| date | decision / exception | why |
|---|---|---|
