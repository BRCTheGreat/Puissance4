local graphics = require("Libs.graphics")
local sprites = require("Libs.sprites")

local columns, rows, cursorY = 2, 2, 1
local output = {}
local target = {
    getSize = function() return columns, rows end,
    setCursorPos = function(x, y) assert(x == 1); cursorY = y end,
    blit = function(text, foreground, background)
        assert(#text == columns and #foreground == columns and #background == columns)
        output[cursorY] = { text, foreground, background }
    end,
}

local function displayed(x, y)
    local cellX, cellY = math.ceil(x / 2), math.ceil(y / 3)
    local cell = assert(output[cellY])
    local code = cell[1]:byte(cellX)
    local bit = ((y - 1) % 3) * 2 + (x - 1) % 2
    local on = code >= 128 and code <= 159 and bit < 5
        and math.floor((code - 128) / 2 ^ bit) % 2 == 1
    return cell[on and 2 or 3]:sub(cellX, cellX)
end

local canvas = graphics.new(target)
local w, h = canvas:getSize()
assert(w == 4 and h == 6)

-- Every two-colour pattern must survive encoding, including the sixth pixel.
for mask = 0, 63 do
    canvas:clear("f")
    for bit = 0, 5 do
        if math.floor(mask / 2 ^ bit) % 2 == 1 then
            canvas:setPixel(bit % 2 + 1, math.floor(bit / 2) + 1, "e")
        end
    end
    canvas:render()
    for bit = 0, 5 do
        local expected = math.floor(mask / 2 ^ bit) % 2 == 1 and "e" or "f"
        assert(displayed(bit % 2 + 1, math.floor(bit / 2) + 1) == expected)
    end
end

local palette = { "f", "e", "a" }
for pattern = 0, 3 ^ 6 - 1 do
    local samples, counts, value = {}, {}, pattern
    canvas:clear("f")
    for bit = 0, 5 do
        local color = palette[value % 3 + 1]
        value = math.floor(value / 3)
        samples[bit + 1] = color
        counts[color] = (counts[color] or 0) + 1
        canvas:setPixel(bit % 2 + 1, math.floor(bit / 2) + 1, color)
    end
    local first, second = samples[1], nil
    for _, color in ipairs(samples) do
        if counts[color] > counts[first] then first = color end
    end
    for _, color in ipairs(samples) do
        if color ~= first and (not second or counts[color] > counts[second]) then second = color end
    end
    canvas:render()
    for bit = 0, 5 do
        local color = samples[bit + 1]
        local expected = (color == first or color == second) and color or first
        assert(displayed(bit % 2 + 1, math.floor(bit / 2) + 1) == expected)
    end
end

canvas:clear("f")
canvas:setPixel(1, 1, "e")
canvas:setPixel(2, 1, "e")
canvas:setPixel(1, 2, "a")
canvas:render()
assert(displayed(1, 1) == "e" and displayed(1, 2) == "f")
assert(canvas:getPixel(1, 2) == "a")
canvas:setPixel(-1, 1, "e")
assert(canvas:getPixel(-1, 1) == nil)
assert(not pcall(function() canvas:setPixel(1, 1, "z") end))
assert(not pcall(function() canvas:setPixel(0 / 0, 1, "e") end))
assert(not pcall(function() graphics.new(target, false) end))

local sprite = sprites.new({ "e.", ".a" })
local other = sprites.new({ "0" })
local rowsToCopy = { ".e", "a." }
local sparse = sprites.new(rowsToCopy)
rowsToCopy[1] = "ff"
canvas:clear("f")
sparse:draw(canvas, 1, 1)
assert(canvas:getPixel(1, 1) == "f" and canvas:getPixel(2, 1) == "e")
assert(canvas:getPixel(1, 2) == "a" and canvas:getPixel(2, 2) == "f")
w, h = sprite:getSize()
assert(w == 2 and h == 2)
canvas:clear("f")
sprite:draw(canvas, 0.6, 1.4)
assert(canvas:getPixel(1, 1) == "e" and canvas:getPixel(2, 1) == "f")
assert(canvas:getPixel(1, 2) == "f" and canvas:getPixel(2, 2) == "a")
canvas:clear("f")
sprite:draw(canvas, 0, 1)
assert(canvas:getPixel(1, 2) == "a" and canvas:getPixel(1, 1) == "f")
assert(sprite:intersects(1, 1, other, 2, 2))
assert(not sprite:intersects(1, 1, other, 3, 1))
assert(sprites.frame({ sprite, other }, 0.5, 0) == sprite)
assert(sprites.frame({ sprite, other }, 0.5, 0.5) == other)
assert(sprites.frame({ sprite, other }, 0.5, 1) == sprite)
assert(not pcall(function() sprites.new({ "ff", "f" }) end))
assert(not pcall(function() sprites.new({ "x" }) end))
assert(not pcall(function() sprites.frame({ sprite }, 0, 0) end))
assert(not pcall(function() sprites.frame({ sprite }, 1, -1) end))
assert(not pcall(function() sprites.frame({ sprite }, 1e-300, 1e300) end))

columns = 3
assert(not pcall(function() canvas:render() end))
print("Tests graphics et sprites reussis.")
