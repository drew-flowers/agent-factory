---
name: aseprite-to-godot
description: Bring Aseprite sprites into a Godot project as SpriteFrames with tags, per-frame timing and playback direction preserved. Use whenever .aseprite art needs to reach a Godot game, including adding or updating a sprite, wiring an animation to an AnimatedSprite2D, or fixing art that looks wrong or plays at the wrong speed in-game.
---

# Aseprite to Godot

This connects two skills: `aseprite-pixel-art` makes the art, and `godot-csharp` builds the game. Both must be installed, along with Aseprite and the Godot .NET build.

## Workflow

1. **Export:** `bash <skill>/tools/sprites.sh <project> [file.aseprite ...]`. With no files it uses all of `design/canon/`, so only approved art reaches the game. It writes a 1× sheet, its JSON and `<name>.tres` to `art/sprites/`, with one animation per Aseprite tag. Commit these.
2. **Reference it** from an `AnimatedSprite2D`:

   ```
   [ext_resource type="SpriteFrames" path="res://art/sprites/hero.tres" id="1"]

   [node name="Hero" type="AnimatedSprite2D" parent="."]
   sprite_frames = ExtResource("1")
   animation = &"walk"
   autoplay = "walk"
   ```

3. **Verify** with `godot-csharp`'s check and capture.

Rerun the tool when art changes rather than editing `.tres` files. The output is stable, so diffs stay meaningful.

## What carries over

- Per-frame durations, and forward, reverse and ping-pong playback. Ping-pong is expanded into a plain frame list.
- A tag with no repeat count loops. A repeat count of N plays N times and stops.
- A file with no tags gets one `default` animation.
- Frames aren't trimmed, so the sprite's anchor stays put between frames.

## Notes

- Generated `SpriteFrames` use speed 1000 with durations in ms. `AnimatedSprite2D.SpeedScale` works normally, but `GetFrameDuration` returns ms rather than a relative value.
- The tool adds `.gdignore` to `out/` and `design/`, otherwise Godot imports preview PNGs.
- Godot's import defaults suit these sheets (Lossless, no mipmaps). Crisp pixels depend on nearest filtering, which `godot-csharp`'s `new.sh` sets in `project.godot`.
- Don't use `aseprite-pixel-art`'s `_sheet_x8.png`. It's an upscaled preview.
