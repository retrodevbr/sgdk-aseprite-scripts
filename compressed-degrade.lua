local function compress_color_channel(c)
    if c < 25 then
        return 0
    elseif c < 67 then
        return 49
    elseif c < 104 then
        return 87
    elseif c < 133 then
        return 119
    elseif c < 161 then
        return 146
    elseif c < 191 then
        return 174
    elseif c < 231 then
        return 206
    else
        return 255
    end
end

local function compress(color)
    local a = app.pixelColor.rgbaA(color)
    local cr = compress_color_channel(app.pixelColor.rgbaR(color))
    local cg = compress_color_channel(app.pixelColor.rgbaG(color))
    local cb = compress_color_channel(app.pixelColor.rgbaB(color))
    return app.pixelColor.rgba(cr, cg, cb, 255)
end

local function compress_colors(color_list)
    local compressed = {}
    for i, color in ipairs(color_list) do
        compressed[i] = compress(color)
    end
    return compressed
end

local function unique_colors(color_list)
    local seen = {}
    local unique = {}
    for _, color in ipairs(color_list) do
        if not seen[color] then
            seen[color] = true
            table.insert(unique, color)
        end
    end
    return unique
end

local function rgb_degrade(start_rgb, end_rgb, steps)
    steps = steps or 16
    local colors = {}
    for i = 0, steps - 1 do
        local start_r = app.pixelColor.rgbaR(start_rgb)
        local start_g = app.pixelColor.rgbaG(start_rgb)
        local start_b = app.pixelColor.rgbaB(start_rgb)
        local end_r = app.pixelColor.rgbaR(end_rgb)
        local end_g = app.pixelColor.rgbaG(end_rgb)
        local end_b = app.pixelColor.rgbaB(end_rgb)
        local t = (steps > 1) and (i / (steps - 1)) or 0.0
        local r = math.floor(start_r + (end_r - start_r) * t + 0.5)
        local g = math.floor(start_g + (end_g - start_g) * t + 0.5)
        local b = math.floor(start_b + (end_b - start_b) * t + 0.5)
        r = math.max(0, math.min(255, r))
        g = math.max(0, math.min(255, g))
        b = math.max(0, math.min(255, b))
        colors[i + 1] = app.pixelColor.rgba(r, g, b, 255)
    end
    return colors
end

local function rgb_to_oklab(r, g, b)
    -- Normalize RGB to [0, 1]
    r = r / 255.0
    g = g / 255.0
    b = b / 255.0

    -- Convert to linear RGB
    local function to_linear(c)
        if c <= 0.04045 then
            return c / 12.92
        else
            return ((c + 0.055) / 1.055) ^ 2.4
        end
    end

    r = to_linear(r)
    g = to_linear(g)
    b = to_linear(b)

    -- RGB linear to LMS
    local l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    local m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    local s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b

    -- LMS to LMS^(1/3)
    l = l ^ (1/3)
    m = m ^ (1/3)
    s = s ^ (1/3)

    -- LMS^(1/3) to Oklab
    local L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    local a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    local b_oklab = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s

    return L, a, b_oklab
end

local function oklab_to_rgb(L, a, b_oklab)
    -- Oklab to LMS^(1/3)
    local l = L + 0.3963377774 * a + 0.2158037573 * b_oklab
    local m = L - 0.1055613458 * a - 0.0638541728 * b_oklab
    local s = L - 0.0894841775 * a - 1.2914855480 * b_oklab

    -- LMS^(1/3) to LMS
    l = l * l * l
    m = m * m * m
    s = s * s * s

    -- LMS to RGB linear
    local r = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
    local g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
    local b = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s

    -- Convert from linear RGB to sRGB
    local function to_srgb(c)
        if c <= 0.0031308 then
            return 12.92 * c
        else
            return 1.055 * (c ^ (1/2.4)) - 0.055
        end
    end

    r = to_srgb(r)
    g = to_srgb(g)
    b = to_srgb(b)

    -- Clamp and denormalize to [0, 255]
    r = math.floor(math.max(0, math.min(1, r)) * 255 + 0.5)
    g = math.floor(math.max(0, math.min(1, g)) * 255 + 0.5)
    b = math.floor(math.max(0, math.min(1, b)) * 255 + 0.5)

    return r, g, b
end

local function oklab_degrade(start_rgb, end_rgb, steps)
    steps = steps or 16
    local colors = {}

    -- Extract RGB components
    local start_r = app.pixelColor.rgbaR(start_rgb)
    local start_g = app.pixelColor.rgbaG(start_rgb)
    local start_b = app.pixelColor.rgbaB(start_rgb)
    local end_r = app.pixelColor.rgbaR(end_rgb)
    local end_g = app.pixelColor.rgbaG(end_rgb)
    local end_b = app.pixelColor.rgbaB(end_rgb)

    -- Convert to OKLAB
    local lab_start_L, lab_start_a, lab_start_b = rgb_to_oklab(start_r, start_g, start_b)
    local lab_end_L, lab_end_a, lab_end_b = rgb_to_oklab(end_r, end_g, end_b)

    -- Generate gradient in OKLAB color space
    for i = 0, steps - 1 do
        local t = (steps > 1) and (i / (steps - 1)) or 0.0
        local L = lab_start_L + (lab_end_L - lab_start_L) * t
        local a = lab_start_a + (lab_end_a - lab_start_a) * t
        local b = lab_start_b + (lab_end_b - lab_start_b) * t

        -- Convert back to RGB
        local r, g, b_rgb = oklab_to_rgb(L, a, b)
        colors[i + 1] = app.pixelColor.rgba(r, g, b_rgb, 255)
    end

    return colors
end

-- Get active sprite
local sprite = app.activeSprite
if not sprite then
    app.alert("No active sprite found")
    return
end

-- Create dialog to ask for number of colors
local dlg = Dialog("Gradient Configuration")
dlg:color{
    id="start_color",
    label="Start color:",
    color=app.fgColor
}
dlg:color{
    id="end_color",
    label="End color:",
    color=app.bgColor
}
dlg:combobox{
    id="method",
    label="Gradient method:",
    option="RGB",
    options={"RGB", "OKLAB"}
}
dlg:slider{
    id="steps",
    label="Number of colors:",
    min=2,
    max=16,
    value=16
}
dlg:button{
    id="ok",
    text="OK"
}
dlg:button{
    id="cancel",
    text="Cancel"
}
dlg:show()

local data = dlg.data
if not data.ok then
    return
end

local steps = data.steps
local method = data.method

-- Get selected colors from dialog
local fg_color = data.start_color.rgbaPixel
local bg_color = data.end_color.rgbaPixel

-- Generate gradient with the chosen number of steps
local gradient_colors
if method == "OKLAB" then
    gradient_colors = oklab_degrade(fg_color, bg_color, steps)
else
    gradient_colors = rgb_degrade(fg_color, bg_color, steps)
end

-- Compress gradient colors
local compressed_colors = compress_colors(gradient_colors)

-- Remove duplicate colors
local final_colors = unique_colors(compressed_colors)

-- Get active palette
local palette = sprite.palettes[1]

-- Fill palette positions up to position 64 with transparent color
local current_palette_size = #palette
local transparent_color = app.pixelColor.rgba(0, 0, 0, 0)

-- If palette has less than 65 colors (index 64), expand and fill with transparent
if current_palette_size < 65 then
    palette:resize(65)
    for i = current_palette_size, 63 do
        palette:setColor(i, transparent_color)
    end
end

-- Expand palette if necessary to accommodate new gradient colors
-- Palette indices start at 0, so position 65 is index 64
local start_index = 64
local required_size = start_index + #final_colors
if #palette < required_size then
    palette:resize(required_size)
end

-- Insert gradient colors at positions 65 onwards (index 64+)
for i, color in ipairs(final_colors) do
    palette:setColor(start_index + i - 1, color)
end

-- Fill remaining positions with transparent color only if they already exist in the palette
local last_gradient_index = start_index + #final_colors - 1
for i = last_gradient_index + 1, #palette - 1 do
    palette:setColor(i, transparent_color)
end
