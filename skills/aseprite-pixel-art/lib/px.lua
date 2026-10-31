-- px.lua: pixel-art primitives, build pipeline and style checks for headless Aseprite scripting.
-- Loaded by tools/render.lua; asset scripts receive it as their first argument.
local px = {}
local pc = app.pixelColor

-- Set by px.build while an asset draws: { C = role colours, style = style spec }
px.ctx = nil

---------------------------------------------------------------------------
-- Colour
---------------------------------------------------------------------------

function px.rgb(h)
  h = h:gsub("#", "")
  return tonumber(h:sub(1,2),16), tonumber(h:sub(3,4),16), tonumber(h:sub(5,6),16),
         #h == 8 and tonumber(h:sub(7,8), 16) or 255
end

function px.hex(h)
  return pc.rgba(px.rgb(h))
end

---------------------------------------------------------------------------
-- Primitives (all clip to the image; coordinates may be fractional)
---------------------------------------------------------------------------

local function round(v) return math.floor(v + 0.5) end

function px.set(img, x, y, c)
  if x >= 0 and y >= 0 and x < img.width and y < img.height then img:drawPixel(x, y, c) end
end

function px.alpha(img, x, y)
  if x < 0 or y < 0 or x >= img.width or y >= img.height then return 0 end
  return pc.rgbaA(img:getPixel(x, y))
end

function px.rect(img, x0, y0, x1, y1, c)
  for y = round(y0), round(y1) do for x = round(x0), round(x1) do px.set(img, x, y, c) end end
end

-- Bresenham line; w>1 stamps a w×w square per step
function px.line(img, x0, y0, x1, y1, c, w)
  w = w or 1
  x0, y0, x1, y1 = round(x0), round(y0), round(x1), round(y1)
  local dx, dy = math.abs(x1 - x0), -math.abs(y1 - y0)
  local sx, sy = x0 < x1 and 1 or -1, y0 < y1 and 1 or -1
  local err = dx + dy
  while true do
    px.rect(img, x0, y0, x0 + w - 1, y0 + w - 1, c)
    if x0 == x1 and y0 == y1 then break end
    local e2 = 2 * err
    if e2 >= dy then err = err + dy; x0 = x0 + sx end
    if e2 <= dx then err = err + dx; y0 = y0 + sy end
  end
end

-- Filled ellipse. shade(nx,ny) -> colour overrides c per pixel; returning nil skips the pixel
-- (when c is nil), which allows clipped shapes such as domes and arcs.
-- Samples at pixel centres (+0.5) so integer centres don't leave single-pixel nubs at the extremes.
-- Radii under ~2.5 rasterise as plus signs; use px.rect for tiny round things.
function px.ellipse(img, cx, cy, rx, ry, c, shade)
  for y = math.floor(cy - ry - 1), math.ceil(cy + ry) do
    for x = math.floor(cx - rx - 1), math.ceil(cx + rx) do
      local nx, ny = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
      if nx * nx + ny * ny <= 1.0 then
        local col = shade and shade(nx, ny) or c
        if col then px.set(img, x, y, col) end
      end
    end
  end
end

---------------------------------------------------------------------------
-- Edge treatments
---------------------------------------------------------------------------

-- 1px outline around all opaque pixels (4-neighbour), drawn into transparent pixels
function px.outline(img, c)
  local pts = {}
  for y = 0, img.height - 1 do for x = 0, img.width - 1 do
    if px.alpha(img, x, y) == 0 and (px.alpha(img, x+1, y) > 0 or px.alpha(img, x-1, y) > 0
       or px.alpha(img, x, y+1) > 0 or px.alpha(img, x, y-1) > 0) then
      pts[#pts + 1] = {x, y}
    end
  end end
  for _, p in ipairs(pts) do img:drawPixel(p[1], p[2], c) end
end

-- Recolour `fill` pixels within `depth` of the silhouette edge facing away from the light.
-- light = {lx, ly} points *from* the light, e.g. {-1,-1} = lit from top-left (shadows bottom/right).
function px.shade(img, fill, shadow, depth, light)
  depth = depth or 1
  local lx, ly = (light or {-1, -1})[1], (light or {-1, -1})[2]
  local sx = lx < 0 and 1 or (lx > 0 and -1 or 0)
  local sy = ly < 0 and 1 or (ly > 0 and -1 or 0)
  local pts = {}
  for y = 0, img.height - 1 do for x = 0, img.width - 1 do
    if img:getPixel(x, y) == fill then
      for d = 1, depth do
        if (sx ~= 0 and px.alpha(img, x + sx * d, y) == 0) or (sy ~= 0 and px.alpha(img, x, y + sy * d) == 0) then
          pts[#pts + 1] = {x, y}; break
        end
      end
    end
  end end
  for _, p in ipairs(pts) do img:drawPixel(p[1], p[2], shadow) end
end

-- Recolour `fill` pixels whose neighbour at (x+dx, y+dy) is transparent: a 1px rim on one side.
-- e.g. rim(img, wood, light, 0, -1) highlights top edges; (0, 1) shadows bottom edges.
function px.rim(img, fill, color, dx, dy)
  local pts = {}
  for y = 0, img.height - 1 do for x = 0, img.width - 1 do
    if img:getPixel(x, y) == fill and px.alpha(img, x + dx, y + dy) == 0 then pts[#pts + 1] = {x, y} end
  end end
  for _, p in ipairs(pts) do img:drawPixel(p[1], p[2], color) end
end

---------------------------------------------------------------------------
-- Parts: draw on a private layer, finish it, paste over dst.
-- Each part gets its own outline, so overlapping parts stay readable.
--   opts.outline = true (style outline colour) | colour | nil
--   opts.shade   = fill colour to shade with style shadow/depth/light | {fill, shadow, depth} | nil
--   opts.after   = function(img) for interior details (drawn after shading, before outline)
---------------------------------------------------------------------------

function px.part(dst, opts, fn)
  local ctx = px.ctx or { C = {}, style = {} }
  local img = Image(dst.width, dst.height, ColorMode.RGB)
  fn(img)
  local sh = opts.shade
  if type(sh) == "number" then
    px.shade(img, sh, ctx.C.shadow, ctx.style.shade_depth or 1, ctx.style.light)
  elseif type(sh) == "table" then
    px.shade(img, sh[1], sh[2], sh[3], ctx.style.light)
  end
  if opts.after then opts.after(img) end
  local ol = opts.outline == true and ctx.C.outline or opts.outline
  if ol then px.outline(img, ol) end
  dst:drawImage(img, Point(0, 0))
end

---------------------------------------------------------------------------
-- Checks
---------------------------------------------------------------------------

local DEFAULT_LEVELS = {
  palette = "fail", colors = "fail", ratio = "warn",
  outline_gaps = "warn", protrusions = "warn", isolated = "warn", edge = "warn",
}

-- Analyse every frame of spr against the style. Returns status ("PASS"|"WARN"|"FAIL") and a report.
function px.check(spr, style, roles)
  local levels = {}
  for k, v in pairs(DEFAULT_LEVELS) do levels[k] = v end
  for k, v in pairs(style.checks or {}) do levels[k] = v end

  local pal = {}
  for _, h in pairs(style.palette) do pal[px.hex(h)] = true end
  local outline = style.outline and roles[style.outline] and px.hex(style.palette[roles[style.outline]])
  local margin = style.margin or 1

  local counts, total = {}, 0
  local found = { palette = {}, outline_gaps = {}, protrusions = {}, isolated = {}, edge = {} }
  for f = 1, #spr.frames do
    local img = Image(spr.spec)
    img:drawSprite(spr, f)
    local w, h = img.width, img.height
    local function op(x, y) return px.alpha(img, x, y) > 0 end
    for y = 0, h - 1 do for x = 0, w - 1 do
      if op(x, y) then
        local v = img:getPixel(x, y)
        counts[v] = (counts[v] or 0) + 1
        total = total + 1
        local at = string.format("f%d(%d,%d)", f, x, y)
        local l, r, u, d = op(x - 1, y), op(x + 1, y), op(x, y - 1), op(x, y + 1)
        if not pal[v] then table.insert(found.palette, at) end
        if x < margin or y < margin or x >= w - margin or y >= h - margin then table.insert(found.edge, at) end
        if outline and v ~= outline and not (l and r and u and d) then table.insert(found.outline_gaps, at) end
        local n8 = 0
        for dy = -1, 1 do for dx = -1, 1 do
          if (dx ~= 0 or dy ~= 0) and op(x + dx, y + dy) then n8 = n8 + 1 end
        end end
        if n8 == 0 then
          table.insert(found.isolated, at)
        elseif (not l and not r and u ~= d) or (not u and not d and l ~= r) then
          table.insert(found.protrusions, at)   -- 1px-wide tip attached on one side only
        end
      end
    end end
  end

  local results = {}
  local function add(name, ok, msg)
    if levels[name] ~= "off" then results[#results + 1] = { name = name, ok = ok, level = levels[name], msg = msg } end
  end
  local function locs(t)
    if #t == 0 then return "0" end
    local s = {}
    for i = 1, math.min(3, #t) do s[i] = t[i] end
    return #t .. "  e.g. " .. table.concat(s, " ")
  end

  add("palette", #found.palette == 0, "off-palette pixels: " .. locs(found.palette))
  local distinct = 0
  for _ in pairs(counts) do distinct = distinct + 1 end
  if style.colors_per_sprite then
    add("colors", distinct <= style.colors_per_sprite,
      string.format("%d colours used (max %d)", distinct, style.colors_per_sprite))
  end
  if style.ratio then
    local order = {}
    for role in pairs(style.ratio) do order[#order + 1] = role end
    table.sort(order, function(a, b) return style.ratio[a] > style.ratio[b] end)
    for _, role in ipairs(order) do
      local share = (counts[px.hex(style.palette[roles[role]])] or 0) / math.max(total, 1)
      add("ratio", math.abs(share - style.ratio[role]) <= (style.tolerance or 0.05),
        string.format("%-9s %-11s %5.1f%%  (target %d%%)", role, roles[role], share * 100,
          round(style.ratio[role] * 100)))
    end
  end
  if outline then add("outline_gaps", #found.outline_gaps == 0, "unoutlined edge pixels: " .. locs(found.outline_gaps)) end
  add("protrusions", #found.protrusions == 0, "1px tips: " .. locs(found.protrusions))
  add("isolated", #found.isolated == 0, "isolated pixels: " .. locs(found.isolated))
  add("edge", #found.edge == 0, string.format("pixels within %dpx of canvas edge: ", margin) .. locs(found.edge))

  local status, lines = "PASS", {}
  for _, r in ipairs(results) do
    if not r.ok and r.level == "fail" then status = "FAIL"
    elseif not r.ok and r.level == "warn" and status == "PASS" then status = "WARN" end
    lines[#lines + 1] = string.format("  %-4s %-12s %s", r.ok and "ok" or r.level:upper(), r.name, r.msg)
  end
  return status, table.concat(lines, "\n")
end

---------------------------------------------------------------------------
-- Build: asset table + style -> checked, palette-locked .aseprite and .gif
--   asset = { name, out, roles = {role = palette name}, durations = {seconds...},
--             tag = optional animation tag name, draw = function(img, f, C) }
--   C = role colours by role name, plus C.p/C.s/C.a shorthands and C.outline/C.shadow from the style.
---------------------------------------------------------------------------

function px.build(o, style)
  local W = style.width or style.size
  local H = style.height or style.size
  local C = {}
  for role, nm in pairs(o.roles) do
    C[role] = px.hex(assert(style.palette[nm], "unknown palette colour '" .. tostring(nm) .. "' for role " .. role))
  end
  C.p, C.s, C.a = C.primary, C.secondary, C.accent
  C.outline = style.outline and C[style.outline]
  C.shadow = style.shadow and C[style.shadow]
  px.ctx = { C = C, style = style }

  local spr = Sprite(W, H, ColorMode.RGB)
  for _ = 2, #o.durations do spr:newEmptyFrame() end
  local layer = spr.layers[1]
  layer.name = o.name
  for f, d in ipairs(o.durations) do
    spr.frames[f].duration = d
    local img = Image(W, H, ColorMode.RGB)
    o.draw(img, f, C)
    spr:newCel(layer, spr.frames[f], img, Point(0, 0))
  end
  if o.tag then
    local tag = spr:newTag(1, #spr.frames)
    tag.name = o.tag
  end

  local status, report = px.check(spr, style, o.roles)
  print(string.format("[%s] %s", status, o.name))
  print(report)
  print("STATUS: " .. status)

  -- lock to the style palette: index 0 transparent, then the palette in style.order
  local pal = Palette(#style.order + 1)
  pal:setColor(0, Color{ r = 0, g = 0, b = 0, a = 0 })
  for i, nm in ipairs(style.order) do
    local r, g, b = px.rgb(style.palette[nm])
    pal:setColor(i, Color{ r = r, g = g, b = b })
  end
  spr:setPalette(pal)
  app.sprite = spr
  app.command.ChangePixelFormat{ format = "indexed", dithering = "none" }
  spr.transparentColor = 0

  spr:saveAs(o.out .. ".aseprite")
  spr:saveCopyAs(o.out .. ".gif")
  spr:close()
  px.ctx = nil
  return status
end

return px
