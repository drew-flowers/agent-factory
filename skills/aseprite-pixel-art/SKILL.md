---
name: aseprite-pixel-art
description: Create pixel-art sprites and animations with Aseprite's headless Lua scripting, held to a project design language (palette, colour roles and ratios, light, outlines, motion) with automated style checks and side-by-side comparison against approved canon assets. Use when asked to make, revise or batch-produce sprites, icons, props or animations with Aseprite, or to set up or apply a pixel-art style guide.
---

# Aseprite pixel art

You can't paint, but you can write code that places pixels, render it in Aseprite, and look at the result. This skill turns that into a repeatable pipeline. The project's **design doc** is the source of truth, **code enforces** what can be checked, and **you judge** the rest by looking at the art next to the approved set.

## Requirements

- Aseprite ≥ 1.3 (Lua API). `tools/find-aseprite.sh` finds common installs. Otherwise set `ASEPRITE=/path/to/aseprite`.
- bash (Git Bash on Windows). Wrap any direct Aseprite call in `timeout`, because a script waiting on input hangs forever.

## Project layout

```
<project>/
  design/DESIGN.md     human half of the design doc: intent, rules, rationale, decisions
  design/style.lua     machine half: palette, roles, ratios, light, outline, check levels
  design/canon/        approved .aseprite files that new work is compared against
  assets/<name>.lua    one script per asset
  out/                 build output: regenerable, keep it out of git (.gitignore: out/)
```

If the project has no `design/`, bootstrap it from `templates/` before drawing anything, and add `out/` to its `.gitignore`. Ask the owner only for what the templates can't default: intent/mood, palette, sprite size, viewpoint. Then fill in DESIGN.md and style.lua together.

## Workflow

1. **Read the design doc.** Read `DESIGN.md` and `style.lua` in full. The rules marked *[eyeballed]* are the ones you judge yourself.
2. **Write the asset** in `assets/<name>.lua`, starting from `templates/asset.lua`. Put pose numbers in a table at the top and keep drawing code below it. Draw with `px.part` so every piece gets the style's outline and shading.
3. **Build:** `bash <skill>/tools/build.sh <project> <name>`. It renders the asset, runs the checks, writes `.aseprite`, `.gif` and `_sheet_x8.png`, and builds `out/contact_x6.png` with the canon rows above a grey divider and this run below.
4. **Read the check report.** A `FAIL` blocks the asset. A `WARN` is a question: either fix it, or decide it's intentional and note it in DESIGN.md. Look at the counts, not just the first three sample coordinates.
5. **Look at the contact sheet** (Read the PNG). Judge the asset next to canon: does it read at 1×? Does its silhouette hold in every frame? Does the motion carry from frame to frame? Does it belong to the set? Never judge from a single frame.
6. **Iterate.** Steps 3–5 repeat until the checks and your eye agree. Expect 2–5 passes.
7. **Report and propose.** Show the owner the contact sheet result and any accepted warnings. Approving into canon (`tools/approve.sh <project> <name>`) is **the owner's decision**, never yours. Canon is what every future asset is held to.

## Rules of thumb

- **Treat ratio targets as guidance, not a gate.** When a ratio fails, fix shape size first: bigger, simpler masses have less outline per pixel of area. Recolouring details to hit a number usually hurts readability.
- **Budget for the outline.** At 32×32 a 1px outline is about 20–25% of opaque pixels. If the outline colour also has a 30% budget, little is left for shadow and detail.
- **Outline each part separately** (`px.part`). That's what keeps overlapping limbs, beaks and lids readable.
- **Light consistently.** Shade with `px.part{ shade = fill }` and highlight raised edges with `px.rim` on the side facing the light. A recessed panel is the reverse: shadow on the edges facing the light.
- **Avoid tiny circles.** Ellipses under about 2.5px radius come out as plus signs, so use `px.rect` for eyes and sockets.
- **Leave room for the motion.** The widest squash and the highest jump must stay inside the canvas margin. The `edge` check catches clipping you will miss by eye.
- **Exaggerate in time as well as shape.** Use anticipation, overshoot, and holds via longer per-frame `durations`.
- **Don't let details read as something else.** A crease on a belly can look like a smile. Check each detail on the contact sheet.

## Checks

These are configured in `style.checks` with levels `fail`, `warn` or `off`:

| check | catches |
|---|---|
| palette | pixels outside the style palette |
| colors | more distinct colours than `colors_per_sprite` |
| ratio | each colour role's share vs. target ± `tolerance` (across all frames) |
| outline_gaps | non-outline pixels on the silhouette (unoutlined parts; deliberate effects like squeak marks show here too) |
| protrusions | 1px-wide tips: rasterisation nubs, and also ends of deliberate 1px lines |
| isolated | lone pixels with no neighbours |
| edge | opaque pixels inside the canvas `margin` (clipping risk) |

## References

- `references/px-api.md`: the asset-script API (`px.*`, the asset table, colour roles).
- `references/aseprite-notes.md`: Aseprite CLI and Lua gotchas.
- `templates/`: DESIGN.md, style.lua, asset.lua.

For use in a Godot game, use the `aseprite-to-godot` skill.
