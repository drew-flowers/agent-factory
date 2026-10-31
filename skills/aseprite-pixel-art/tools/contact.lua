-- Contact sheet: one row per sprite, one column per frame, upscaled with nearest-neighbour.
-- Rows before `split` are canon (approved reference assets); a grey divider separates them
-- from the assets under review, so new work is always judged next to the existing set.
--   --script-param files="a.aseprite;b.aseprite" --script-param out=sheet.png
--   --script-param scale=6 --script-param split=<number of canon rows>
local P = app.params
local scale = tonumber(P.scale or "6")
local split = tonumber(P.split or "0")

local sprites, W, H, cols = {}, 0, 0, 0
for path in P.files:gmatch("[^;]+") do
  local s = app.open(path)
  sprites[#sprites + 1] = s
  W, H, cols = math.max(W, s.width), math.max(H, s.height), math.max(cols, #s.frames)
end
if #sprites == 0 then return end

local gap = (split > 0 and split < #sprites) and 3 or 0
local sheet = Image(cols * W, #sprites * H + gap, ColorMode.RGB)
for r, s in ipairs(sprites) do
  local y = (r - 1) * H + (r > split and gap or 0)
  for f = 1, #s.frames do
    local frame = Image(s.width, s.height, ColorMode.RGB)
    frame:drawSprite(s, f)
    sheet:drawImage(frame, Point((f - 1) * W, y))
  end
  s:close()
end
if gap > 0 then
  for x = 0, sheet.width - 1 do sheet:drawPixel(x, split * H + 1, app.pixelColor.rgba(150, 150, 150, 255)) end
end

local out = Sprite(sheet.width, sheet.height, ColorMode.RGB)
out.cels[1].image = sheet
out:resize(sheet.width * scale, sheet.height * scale)
out:saveCopyAs(P.out)
out:close()
