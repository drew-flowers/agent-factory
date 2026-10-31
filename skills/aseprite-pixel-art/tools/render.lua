-- Aseprite-side runner: renders one asset of a project. Invoked by build.sh:
--   aseprite -b --script-param skill=<skill dir> --script-param project=<project dir>
--            --script-param asset=<name> --script render.lua
local P = app.params
local px = dofile(P.skill .. "/lib/px.lua")
local style = dofile(P.project .. "/design/style.lua")

local chunk, err = loadfile(P.project .. "/assets/" .. P.asset .. ".lua")
if not chunk then
  print(err)
  print("STATUS: FAIL")
  return
end
local asset = chunk(px, style)
asset.name = asset.name or P.asset
asset.out = P.project .. "/out/" .. P.asset
px.build(asset, style)
