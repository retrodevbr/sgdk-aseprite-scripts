local spr = app.activeSprite
if not spr then return app.alert("Open a sprite first.") end

local function ensureRGB()
  if spr.colorMode ~= ColorMode.RGB then
    app.command.ChangePixelFormat{ format=ColorMode.RGB }
  end
end

local steps = {0,49,87,119,146,174,206,255}
local isStep = {}; for _,v in ipairs(steps) do isStep[v] = true end

-- ============ OKLab functions ============
local srgb2lin = {}
for i=0,255 do
  local c = i/255.0
  srgb2lin[i] = (c <= 0.04045) and (c/12.92) or (((c+0.055)/1.055)^2.4)
end

local function cbrt(x) if x>=0 then return x^(1/3) else return -((-x)^(1/3)) end end

local function rgb8_to_oklab(r8,g8,b8)
  local r = srgb2lin[r8]; local g = srgb2lin[g8]; local b = srgb2lin[b8]
  local l = 0.4122214708*r + 0.5363325363*g + 0.0514459929*b
  local m = 0.2119034982*r + 0.6806995451*g + 0.1073969566*b
  local s = 0.0883024619*r + 0.2817188376*g + 0.6299787005*b
  if l<0 then l=0 end; if m<0 then m=0 end; if s<0 then s=0 end
  local l_,m_,s_ = cbrt(l), cbrt(m), cbrt(s)
  local L =  0.2104542553*l_ + 0.7936177850*m_ - 0.0040720468*s_
  local A =  1.9779984951*l_ - 2.4285922050*m_ + 0.4505937099*s_
  local B =  0.0259040371*l_ + 0.7827717662*m_ - 0.8086757660*s_
  return L,A,B
end

local function dist2_oklab(L1,A1,B1, L2,A2,B2)
  local dL = L1-L2; local dA = A1-A2; local dB = B1-B2
  return dL*dL + dA*dA + dB*dB
end

-- ============ RGB functions ============
local function dist2_rgb(r1,g1,b1, r2,g2,b2)
  local dr = r1 - r2; local dg = g1 - g2; local db = b1 - b2
  return dr*dr + dg*dg + db*db
end

-- ============ Generate Genesis palette ============
local N = 512
local genR, genG, genB = {}, {}, {}
local genL, genA, genB2 = {}, {}, {}
do
  local idx = 1
  for ri=1,8 do
    local r = steps[ri]
    for gi=1,8 do
      local g = steps[gi]
      for bi=1,8 do
        local b = steps[bi]
        genR[idx], genG[idx], genB[idx] = r,g,b
        local L,A,B = rgb8_to_oklab(r,g,b)
        genL[idx], genA[idx], genB2[idx] = L,A,B
        idx = idx + 1
      end
    end
  end
end

-- ============ Quantization functions ============
local cache = {}

local function quantize_rgb_oklab(r,g,b)
  if isStep[r] and isStep[g] and isStep[b] then return r,g,b end
  local key = "oklab:"..r..","..g..","..b
  local hit = cache[key]; if hit then return hit[1],hit[2],hit[3] end
  local Lp,Ap,Bp = rgb8_to_oklab(r,g,b)
  local best = math.huge
  local br,bg,bb
  for i=1,N do
    local d2 = dist2_oklab(Lp,Ap,Bp, genL[i],genA[i],genB2[i])
    if d2 < best then best = d2; br,bg,bb = genR[i],genG[i],genB[i]; if d2==0 then break end end
  end
  cache[key] = {br,bg,bb}
  return br,bg,bb
end

local function quantize_rgb_euclid(r,g,b)
  if isStep[r] and isStep[g] and isStep[b] then return r,g,b end
  local key = "rgb:"..r..","..g..","..b
  local hit = cache[key]; if hit then return hit[1],hit[2],hit[3] end
  local best = math.huge
  local br,bg,bb
  for i=1,N do
    local d2 = dist2_rgb(r,g,b, genR[i],genG[i],genB[i])
    if d2 < best then best = d2; br,bg,bb = genR[i],genG[i],genB[i]; if d2==0 then break end end
  end
  cache[key] = {br,bg,bb}
  return br,bg,bb
end

-- ============ Dialog ============
local dlg = Dialog("Genesis Compression")
dlg:combobox{
  id="method",
  label="Method:",
  option="OKLAB",
  options={"OKLAB", "RGB"}
}
dlg:button{id="ok", text="OK"}
dlg:button{id="cancel", text="Cancel"}
dlg:show()

local data = dlg.data
if not data.ok then return end

local quantize_fn = (data.method == "OKLAB") and quantize_rgb_oklab or quantize_rgb_euclid

local function process_into(imgDst)
  local rgba   = app.pixelColor.rgba
  local rgbaA  = app.pixelColor.rgbaA
  local rgbaR  = app.pixelColor.rgbaR
  local rgbaG  = app.pixelColor.rgbaG
  local rgbaB  = app.pixelColor.rgbaB
  local it = imgDst:pixels()
  for p in it do
    local px = p()
    local a = rgbaA(px)
    if a ~= 0 then
      local r = rgbaR(px); local g = rgbaG(px); local b = rgbaB(px)
      local rr,gg,bb = quantize_fn(r,g,b)
      p(rgba(rr,gg,bb,a))
    end
  end
end

app.transaction(function()
  ensureRGB()
  for _, layer in ipairs(spr.layers) do
    if layer.isImage and layer.isEditable and layer.isVisible then
      for _, cel in ipairs(layer.cels) do
        local imgCopy = Image(cel.image)
        process_into(imgCopy)
        cel.image = imgCopy
      end
    end
  end
end)

app.refresh()

