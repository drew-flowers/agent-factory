---
name: godot-csharp
description: Build and verify 2D Godot 4 .NET games in C# from the command line, without the editor. Covers checks that catch failures Godot hides behind exit code 0, writing .tscn scene files by hand, version-exact C# API lookup, gdUnit4 tests, and frame capture for visual review. Use whenever the work touches a Godot C# project (project.godot, .tscn, .tres, or C# classes extending Node), including adding scenes or scripts or debugging engine errors, even if the user doesn't mention this skill.
---

# Godot C#

You can write everything in a Godot project as text, but Godot won't reliably tell you when it's wrong. It exits 0 on uncaught C# exceptions and missing scripts, and silently drops misspelled scene properties. So a clean launch proves nothing. This skill makes failures visible: **`tools/check.sh` is how you know the game works**, and capture is how you see it.

## Requirements

- Godot 4 **.NET build**, verified on 4.7.2. Tools find common installs; otherwise set `GODOT=/path/to/Godot_v*_mono_*_console.exe`.
- .NET 8 SDK, and bash (Git Bash on Windows).

Run every tool as `bash <skill>/tools/<tool> <project> ...`.

## Project layout

```
<project>/
  project.godot, <Name>.csproj
  scenes/          .tscn files
  src/             game C#
  test/            gdUnit4 tests (excluded from exports)
  check-ignore.txt optional: regexes for log lines check.sh should accept
  out/             regenerable captures; keep it out of git
```

For a new project run `tools/new.sh <dir> <Name>`. It pins the project to the installed Godot, sets up pixel-art rendering and a 320×180 viewport, adds tests that stay out of exports, and writes a short `CLAUDE.md`. Change the viewport if the project calls for another size. For an existing project, compare its `.csproj` with `templates/game.csproj` before relying on the test step.

## Workflow

1. **Look up the API before using it.** `tools/api.sh 'Tween\.TweenProperty'` searches the docs that shipped with the installed engine. Memory and web docs may describe a different version.
2. **Write the code and scenes.** See "Writing scenes" below and `references/godot-notes.md`.
3. **Check:** `tools/check.sh <project> [res://other_scene.tscn ...]`. It runs build, import, scene validation, a 60-frame smoke run and tests, and prints `CHECK: PASS` or `CHECK: FAIL`. Pass every scene you changed: the smoke run otherwise only covers the main scene, and validation never runs `_Ready`.
4. **Look at it** when the change is visible: `tools/capture.sh <project> [res://scene.tscn] [frames] [fps]`, then Read `out/capture/contact.png`. It opens a window, because headless mode renders nothing. Read individual frames when the sheet is too small to judge.
5. **Repeat** until the check passes and the capture looks right.

A `FAIL` names the stage and the log lines. If a warning is truly harmless, add a narrow regex to `check-ignore.txt` instead of working around the gate, and tell the owner.

## Analyzers

Every .NET analyzer rule is on, and every warning fails the build. A rule's advice can be wrong for Godot, but its warning is still telling you something. So never switch a rule off because it's loud. Fix the code, or suppress the one line with a `#pragma` and a comment saying why the rule is wrong there. Put a wider exception in `.editorconfig` only with a written reason.

Godot objects are all `IDisposable`, but disposal means two different things:

- **`RefCounted`** (`Resource`, `FileAccess`, `Image`, `Tween`), `StringName` and `NodePath`: `Dispose` drops C#'s reference. Use `using`. It's always safe, because the engine keeps its own references.
- **`Node`**: `Dispose` doesn't free the node. It cuts the C# wrapper loose, and on a node with a C# script it removes the script. Never dispose a node you're keeping. Free it with `QueueFree`, or give it to the tree with `AddChild` and suppress CA2000 at that line, saying the tree owns it.

## Writing scenes

Hand-written `.tscn` files work well. Follow the examples in `references/godot-notes.md`.

- Leave `uid=` off new `ext_resource` lines. Godot works from `path`, and an invented UID fails the check.
- Keep `load_steps` right or omit it; `id` values only need to be unique within the file.
- Use exact C# names for `[Export]` properties and connected methods (`Lives`, `OnPressed`), and engine snake_case for built-ins (`position`).
- After moving a `.cs` file, also move its `.cs.uid` and update `res://` paths in scenes.

## Tests

`dotnet test` works with gdUnit4Net and, unlike the game, gives a real exit code. Mark tests that touch engine objects with `[RequireGodotRuntime]`, and wrap nodes in `AutoFree`. Load scenes with `using var runner = ISceneRunner.Load(path, true)`: without `true` the scene leaks even when the runner is disposed. `check.sh` runs tests headless and fails if they leak nodes or engine objects, or if fewer tests ran than the code declares. The package versions in `templates/game.csproj` are a matched pair; see the notes before changing them.

## References

- `references/godot-notes.md`: verified CLI behaviour, failure table, scene examples, gdUnit4 versions, file handling.
- `templates/`: project files used by `new.sh`.
