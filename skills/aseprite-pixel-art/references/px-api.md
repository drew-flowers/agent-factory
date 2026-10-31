# Asset-script API

## The asset file

`assets/<name>.lua` is a Lua chunk. It receives `px` and `style` and returns a table:

```lua
local px, style = ...

return {
  name = "duck",                 -- optional; defaults to the file name
  tag = "squeak",                -- optional; animation tag spanning all frames
  roles = { primary = "yellow", secondary = "brown", accent = "orange" },  -- palette names
  durations = { 0.4, 0.1, ... }, -- seconds per frame; the frame count is #durations
  draw = function(img, f, C) ... end,   -- draw frame f (1-based) into a blank RGB image
}
```

`C` holds the role colours as pixel values: `C.primary`, `C.secondary`, `C.accent` (also written `C.p`, `C.s`, `C.a`), plus `C.outline` and `C.shadow`, which are the roles named by `style.outline` and `style.shadow`. Use only `C.*` colours. Raw hex in an asset script bypasses the design language.

## Primitives

Every primitive clips to the image, and coordinates may be fractional (they're rounded).

| call | does |
|---|---|
| `px.set(img, x, y, c)` | one pixel |
| `px.rect(img, x0, y0, x1, y1, c)` | filled rect, inclusive corners |
| `px.line(img, x0, y0, x1, y1, c, w)` | Bresenham line; `w` = stamp size (default 1) |
| `px.ellipse(img, cx, cy, rx, ry, c, fn)` | filled ellipse; `fn(nx, ny)` returns a colour per pixel or nil to skip, where nx and ny run -1..1 (domes: `ny <= 0.3`, arcs: ring test on `nx²+ny²`) |
| `px.outline(img, c)` | 1px 4-neighbour outline around everything opaque |
| `px.shade(img, fill, shadow, depth, light)` | recolour `fill` pixels near the edge facing away from the light |
| `px.rim(img, fill, c, dx, dy)` | recolour `fill` pixels whose (dx,dy) neighbour is empty; a 1px rim on one side |
| `px.alpha(img, x, y)` | alpha at a point (0 outside the image) |
| `px.hex("ff004d")` / `px.rgb(...)` | colour helpers (for style and tooling code, not assets) |

## Parts

```lua
px.part(img, { outline = true, shade = C.p, after = function(p) ... end }, function(p)
  -- fills only
end)
```

The fill function draws on a private layer. Then the part is finished in this order: `shade` (style shadow colour, `shade_depth`, `light`), `after` (interior details, which therefore aren't shaded), then `outline`. Finally it's pasted over `img`. Draw parts back to front.

- `outline`: `true` uses the style outline colour, a colour value overrides it, and nil means no outline. Use nil for things that sit inside another part, like a crate brace lit with `px.rim`.
- `shade`: a fill colour uses the style's shadow settings; `{fill, shadow, depth}` sets them explicitly.

## Patterns

- **Pose tables:** one row per frame at the top of the file (`{ sx, sy, lift, ... }`), unpacked in `draw`. Timing lives in `durations`, motion lives in the table, and the drawing code is shared by every frame.
- **Squash and stretch:** scale radii by `sx`/`sy` and keep the base on the ground line (`centre y = ground - ry`).
- **Ground shadow:** a short `C.s` line at the ground line that shrinks as `lift` grows.
