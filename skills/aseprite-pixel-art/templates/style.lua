-- Machine half of DESIGN.md. Every rule marked [checked] there is enforced from here.
return {
  name = "<style-name>",
  size = 32,              -- square canvas; or width = .., height = ..
  margin = 1,             -- px kept clear of the canvas edge (edge check)

  -- Palette by name. `order` fixes the indexed palette; index 0 is reserved for transparency.
  palette = {
    -- ink = "1d2b53", paper = "fff1e8", ...
  },
  order = { --[[ "ink", "paper", ... ]] },

  -- Colour roles: each asset maps role -> palette name. Shares are of opaque pixels across all frames.
  colors_per_sprite = 3,
  ratio = { primary = 0.60, secondary = 0.30, accent = 0.10 },
  tolerance = 0.07,

  -- Light & form (used by px.part)
  outline = "secondary",  -- role for outline = true
  shadow = "secondary",   -- role for shade = <fill>
  shade_depth = 1,
  light = { -1, -1 },     -- direction the light comes from: {-1,-1} = top-left

  -- "fail" blocks, "warn" reports, "off" skips
  checks = {
    palette = "fail", colors = "fail", ratio = "warn",
    outline_gaps = "warn", protrusions = "warn", isolated = "warn", edge = "warn",
  },
}
