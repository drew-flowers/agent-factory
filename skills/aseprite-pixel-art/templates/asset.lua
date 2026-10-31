-- <name>: <subject, and what the animation does in one line>
local px, style = ...

-- One row per frame. Motion lives here; timing lives in `durations`.
-- { x-scale, y-scale, lift }
local poses = {
  { 1.00, 1.00, 0 },   -- rest
  { 1.15, 0.80, 0 },   -- anticipation
  { 0.90, 1.15, -3 },  -- launch
  { 1.00, 1.00, -5 },  -- apex (hold)
  { 0.92, 1.10, -2 },  -- fall
  { 1.20, 0.75, 0 },   -- land
  { 0.96, 1.05, 0 },   -- overshoot
  { 1.00, 1.00, 0 },   -- settle
}

return {
  tag = "<action>",
  roles = { primary = "<palette name>", secondary = "<palette name>", accent = "<palette name>" },
  durations = { 0.3, 0.1, 0.06, 0.15, 0.06, 0.1, 0.1, 0.12 },
  draw = function(img, f, C)
    local sx, sy, lift = table.unpack(poses[f])
    local G = style.size - 3            -- ground line
    local ry = 8 * sy
    local cy = G + lift - ry            -- base stays on the ground

    -- parts back to front: fills in the function, details in `after`
    px.part(img, { outline = true, shade = C.p, after = function(p)
      local ex = 3 * sx                          -- features move with the squash
      px.rect(p, 16 - ex - 1, cy - 2, 16 - ex, cy - 1, C.s)   -- eyes: rects, not tiny ellipses
      px.rect(p, 16 + ex, cy - 2, 16 + ex + 1, cy - 1, C.s)
      px.rect(p, 16 - ex - 3, cy + 1, 16 - ex - 2, cy + 1, C.a)   -- accent: focal detail only
    end }, function(p)
      px.ellipse(p, 16, cy, 9 * sx, ry, C.p)
    end)
  end,
}
