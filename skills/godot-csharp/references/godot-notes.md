# Godot notes

Verified against Godot 4.7.2 .NET on Windows, and the test and analyzer notes on Linux too, with .NET SDK 8, gdUnit4.api 5.1.0-rc6 and gdUnit4.test.adapter 3.2.0.

## How failures show up

| fault | Godot exit | log | caught by |
|---|---|---|---|
| C# compile error, non-`partial` Node class | n/a | Godot runs the **previous** DLL | build |
| Exception in `_Ready`, `_Process` | 0 | `ERROR` | smoke |
| Missing script, unknown node type | 0 | `ERROR` | import or validate |
| Bad `parent=` path: the node disappears | 0 | `WARNING` | import or validate |
| Invalid UID with a good path | 0 | `WARNING` | import |
| Misspelled property, engine or `[Export]` | 0 | **nothing** | validate |
| Broken `[connection]` | 0 | varies | validate |
| Malformed scene, bad resource id, missing main scene | 1 | `ERROR` | import, validate or smoke |
| A test leaks a node or engine object | 0, test passes | `Detected <N> orphan nodes`, `WARNING: ... leaked` | test |
| A test suite gdUnit4 can't discover, such as a `static` class | 0, others pass | nothing | test, by counting `[TestCase]` |

`--import` always logs `Unable to start the timer because it's not inside the scene tree` with a C# backtrace. It's harmless, and `check.sh` ignores it.

## CLI

- Use the `_console.exe` binary on Windows. Output goes to stdout there.
- `--headless` is needed for import, scripts and smoke runs, but `--write-movie` produces no frames under it (`Parameter "t" is null`).
- Movie capture with `--fixed-fps` is byte-identical between runs. The first capture of a project took 26s, later ones about 1s.
- Frames are written at viewport size. The first frames of an animation can be one frame out, so don't assert exact timing at startup.
- `--script` accepts a path outside the project, so skill tools don't need copying in. Pass tool arguments after `--` and read them with `OS.get_cmdline_user_args()`.
- Unknown arguments are ignored with no warning.
- `--import` needs nothing built first, but `dotnet build` must run before any launch or Godot uses a stale DLL.
- Pass the `.csproj` to `dotnet`, not the directory. Opening the project in the editor adds a `.sln`.

## Writing scenes

```
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://src/Hud.cs" id="1"]
[ext_resource type="PackedScene" path="res://scenes/sub.tscn" id="2"]

[node name="Hud" type="Control"]
layout_mode = 3
anchors_preset = 15
script = ExtResource("1")
Lives = 5

[node name="Button" type="Button" parent="."]
theme_override_font_sizes/font_size = 8

[node name="Sub" parent="." instance=ExtResource("2")]
position = Vector2(4, 4)

[connection signal="pressed" from="Button" to="." method="OnPressed"]
```

- The root has no `parent`; direct children use `parent="."`; deeper nodes use a path such as `parent="Sub"`.
- Instanced scenes use `instance=` and no `type`. To override a child of an instance: `[node name="Inner" parent="Sub" index="0"]`.
- StringName values use `&`, as in `animation = &"walk"`.

## C#

- Every class that extends a Godot type must be `partial`.
- `[Signal] public delegate void HitEventHandler();` creates the signal `Hit`. Emit with `EmitSignal(SignalName.Hit)`.
- C# APIs are PascalCase versions of the snake_case docs (`global_position` becomes `GlobalPosition`). `tools/api.sh` searches `GodotSharp/Api/Release/GodotSharp.xml`, which uses the C# names. `--doctool` output uses the engine names.

## gdUnit4

- `gdUnit4.test.adapter 3.2.0` needs `gdUnit4.api 5.1.0-rc6`, a prerelease built for GodotSharp 4.7. The latest stable API, 5.0.0, gives `Method not found: ...set_GodotConnectTimeout`. Floating versions (`*`) resolve to that broken pair.
- Check dependencies in the adapter's `.nuspec` before changing versions.
- `dotnet test` needs `GODOT_BIN`; the tools set it.
- gdUnit generates `gdunit4_testadapter_v5/` inside the project. Keep it out of git and export builds. It compiles cleanly with every analyzer rule on.
- `ISceneRunner.Load(path)` leaks its scene, one orphan node and one canvas item, even inside `using`. `ISceneRunner.Load(path, true)` frees it at the end of the test, with or without `using`.
- CA2000 doesn't flag an undisposed `ISceneRunner`. For methods from another library it only tracks objects returned by methods named `Create*` or `Open*`, so the leak check is what catches it.
- Tests open a window unless Godot gets `--headless`. `check.sh` passes it through `tools/headless.runsettings` (`<GdUnit4><Parameters>--headless</Parameters></GdUnit4>`) unless the project has its own `.runsettings`.
- gdUnit4 runs `static` test methods, but only in non-static classes.

## Exports

Without the conditions in `templates/game.csproj`, `ExportRelease` builds contained the tests and packages: 40 files and 28 MB, against 5 files and 5.7 MB with them. This was checked with `dotnet build -c ExportRelease`, not a full export, because full exports need export templates installed.

## Files

- Commit `.uid` and `.import` files. Godot generates them beside sources, and they hold identity and import settings. Don't commit `.godot/`.
- A `.gdignore` in a directory hides it from Godot's importer. `capture.sh` adds one to `out/`, otherwise captured frames get imported.
- `FileAccess.GetFileAsString` decodes as UTF-8 and logs `Unicode parsing error` once per invalid byte, before your code sees the text. To read a file that may hold anything, such as a save, read it with `FileAccess.GetFileAsBytes` and decode it yourself.
- A gdUnit4 logger that overrides only `_LogError` doesn't see that `Unicode parsing error` output, which arrives through `_LogMessage` with `error` true. Override both, or a "no error is logged" test can pass while errors print.
- .NET's `int.TryParse` accepts trailing NUL characters, even with `NumberStyles.None`, and `string.Trim()` doesn't remove them. To accept only a plain non-negative integer, check that every character is an ASCII digit (`char.IsAsciiDigit`) before parsing.
- Import defaults suit pixel art: `compress/mode=0` (Lossless), no mipmaps. Nearest filtering comes from `rendering/textures/canvas_textures/default_texture_filter=0`.
