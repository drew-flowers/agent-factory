# Aseprite CLI & Lua notes

Verified against Aseprite 1.3.18 (Lua API 41).

## CLI

- Headless script: `aseprite -b --script-param k=v --script file.lua`. Params arrive in `app.params`. `print` goes to stdout.
- Scripts can't set an exit code. `render.lua` prints `STATUS: PASS|WARN|FAIL` instead, and `build.sh` greps for it.
- Upscaled sheet: `aseprite -b in.aseprite --scale 8 --sheet out.png --sheet-type horizontal`. Without `--data` the JSON goes to stdout, so redirect it.
- With several input files, `--sheet-type rows --sheet-columns N` only gives one row per sprite if every sprite has N frames. `tools/contact.lua` composes sheets in Lua instead.
- Always wrap calls in `timeout`. A prompt or a stray read from stdin hangs batch mode silently.

## Windows / Git Bash

- Aseprite isn't an MSYS program. Pass native paths (`pwd -W` gives `E:/x`). MSYS rewrites `/e/...` arguments, and arguments containing `;` turn into broken `E:\e\...` paths.
- The default install path is `<drive>/Program Files/Aseprite/Aseprite.exe`. Steam installs live under `steamapps/common/Aseprite`.

## Lua API

- `Sprite(w, h, ColorMode.RGB)` starts with one frame and one layer. Use `spr:newEmptyFrame()` for more, `spr:newCel(layer, frame, image, Point(0,0))` to place an image, and set `frame.duration` in seconds.
- `Image:drawSprite(spr, frameNumber)` flattens a frame, and it works for indexed sprites too. That's how the checks and contact sheets read pixels.
- `Image:drawImage(src, Point)` alpha-composites; `px.part` relies on it.
- `Sprite:resize(w, h)` scales with nearest-neighbour, which is safe for pixel art.
- Indexed conversion: `spr:setPalette(pal)`, then `app.sprite = spr`, then `app.command.ChangePixelFormat{ format = "indexed", dithering = "none" }`. Index 0 is transparent, so keep a transparent entry at 0 and never map a real colour (such as PICO-8 black) to it.
- `loadfile(path)(a, b)` passes arguments to a chunk, which is how asset scripts receive `px` and `style`. `dofile` can't.
- `table.unpack` is available (Lua 5.4).

## Export gotchas

- Saving a multi-frame sprite as `.png` silently writes `name1.png … nameN.png`. Use `--sheet`, or flatten a single frame first.
- `.gif` export keeps per-frame durations.
