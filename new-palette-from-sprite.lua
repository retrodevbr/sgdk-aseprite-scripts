-- New palette from sprite → Sort by luminance → Sort by hue

local spr = app.activeSprite
if not spr then
  return app.alert("Abra um sprite primeiro.")
end

-- 1) New palette from sprite (ColorQuantization)
app.transaction(function()
  app.command.ColorQuantization{
    ui=false,
    withAlpha=true,
    maxColors=256,
    algorithm="octree"
  }
end)

-- Helpers
local function srgb_to_linear(c) if c <= 0.04045 then return c/12.92 else return ((c+0.055)/1.055)^2.4 end end
local function relative_luminance(r8,g8,b8)
  local r,g,b = srgb_to_linear(r8/255), srgb_to_linear(g8/255), srgb_to_linear(b8/255)
  return 0.2126*r + 0.7152*g + 0.0722*b
end
local function rgb_to_hsv(r8,g8,b8)
  local r,g,b = r8/255, g8/255, b8/255
  local maxc, minc = math.max(r,g,b), math.min(r,g,b)
  local v, d = maxc, (maxc - minc)
  local s = (maxc == 0) and 0 or (d/maxc)
  local h = 0
  if d ~= 0 then
    if maxc == r then h = 60 * (((g-b)/d) % 6)
    elseif maxc == g then h = 60 * (((b-r)/d) + 2)
    else h = 60 * (((r-g)/d) + 4) end
  end
  return h, s, v
end

-- 2) Sort palette by luminance
local pal = spr.palettes[1]
if not pal then
  return app.alert("Não encontrei paleta no sprite.")
end
local n = #pal
if n == 0 then
  return app.alert("A paleta está vazia.")
end

local keep0 = false
if n > 0 then
  local c0 = pal:getColor(0)
  keep0 = (c0.alpha == 0)
end

local function collect_entries()
  local entries = {}
  local startIdx = keep0 and 1 or 0
  for i = startIdx, n-1 do
    local c = pal:getColor(i)
    local r,g,b,a = c.red, c.green, c.blue, c.alpha
    local lum = relative_luminance(r,g,b)
    local h,s,v = rgb_to_hsv(r,g,b)
    entries[#entries+1] = { r=r, g=g, b=b, a=a, lum=lum, h=h, s=s, v=v }
  end
  return entries, startIdx
end

local entries, startIdx = collect_entries()

table.sort(entries, function(A,B)
  if A.lum == B.lum then
    if A.v == B.v then
      if A.s == B.s then return A.h < B.h end
      return A.s < B.s
    end
    return A.v < B.v
  end
  return A.lum < B.lum
end)

app.transaction(function()
  local k = startIdx
  if keep0 then pal:setColor(0, pal:getColor(0)) end
  for _,e in ipairs(entries) do
    pal:setColor(k, Color{ r=e.r, g=e.g, b=e.b, a=e.a })
    k = k + 1
  end
end)

-- 3) Sort palette by hue
table.sort(entries, function(A,B)
  if A.h == B.h then
    if A.s == B.s then
      if A.v == B.v then return A.lum < B.lum end
      return A.v < B.v
    end
    return A.s < B.s
  end
  return A.h < B.h
end)

app.transaction(function()
  local k = startIdx
  if keep0 then pal:setColor(0, pal:getColor(0)) end
  for _,e in ipairs(entries) do
    pal:setColor(k, Color{ r=e.r, g=e.g, b=e.b, a=e.a })
    k = k + 1
  end
end)

app.refresh()
