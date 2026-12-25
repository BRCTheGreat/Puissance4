local args = { ... }
if #args > 2 then
    error("Usage : megademo [moniteur] [haut-parleur]", 0)
end

local function findDevice(kind, name)
    if name then
        if not peripheral.hasType(name, kind) then
            error("Peripherique " .. kind .. " introuvable : " .. name, 0)
        end
        return peripheral.wrap(name)
    end
    return peripheral.find(kind)
end

local monitor = findDevice("monitor", args[1])
if not monitor then error("Moniteur introuvable.", 0) end
if not monitor.isColor() then error("Un moniteur avance couleur est necessaire.", 0) end
local speaker = findDevice("speaker", args[2])
if not speaker then print("Pas de haut-parleur : demonstration sans musique.") end
if speaker and not speaker.playAudio then
    error("Ce haut-parleur ne prend pas en charge playAudio (CC:Tweaked 1.100 ou plus recent requis).", 0)
end
local musicUrl = "https://raw.githubusercontent.com/BRCTheGreat/Puissance4/main/MEGADEMO/music.dfpwm"

local oldScale = monitor.getTextScale()
monitor.setTextScale(0.5)
local width, height = monitor.getSize()
if width < 25 or height < 14 then
    monitor.setTextScale(oldScale)
    error("Moniteur trop petit : minimum 25 x 14 caracteres a l'echelle 0.5.", 0)
end

local oldBackground = monitor.getBackgroundColor()
local oldText = monitor.getTextColor()
local oldX, oldY = monitor.getCursorPos()
local oldBlink = monitor.getCursorBlink()

local black, white, gray, lightGray = "f", "0", "7", "8"
local rainbow = { "e", "1", "4", "5", "3", "b", "a", "2" }

local pixels, letters, inks
local function resetFrame()
    pixels, letters, inks = {}, {}, {}
    for y = 1, height do
        pixels[y], letters[y], inks[y] = {}, {}, {}
        for x = 1, width do
            pixels[y][x], letters[y][x], inks[y][x] = black, " ", white
        end
    end
end

local function pixel(x, y, color)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    if x >= 1 and x <= width and y >= 1 and y <= height then
        pixels[y][x] = color
    end
end

local function text(x, y, value, color)
    if y < 1 or y > height then return end
    for i = 1, #value do
        local column = x + i - 1
        if column >= 1 and column <= width then
            letters[y][column] = value:sub(i, i)
            inks[y][column] = color
        end
    end
end

local function flush()
    monitor.setCursorBlink(false)
    for y = 1, height do
        monitor.setCursorPos(1, y)
        monitor.blit(table.concat(letters[y]), table.concat(inks[y]), table.concat(pixels[y]))
    end
end

local font = {
    A = {"010","101","111","101","101"}, B = {"110","101","110","101","110"},
    C = {"011","100","100","100","011"}, D = {"110","101","101","101","110"},
    E = {"111","100","110","100","111"}, F = {"111","100","110","100","100"},
    G = {"011","100","101","101","011"}, H = {"101","101","111","101","101"},
    I = {"111","010","010","010","111"}, J = {"001","001","001","101","010"},
    K = {"101","101","110","101","101"}, L = {"100","100","100","100","111"},
    M = {"101","111","111","101","101"}, N = {"101","111","111","111","101"},
    O = {"010","101","101","101","010"}, P = {"110","101","110","100","100"},
    Q = {"010","101","101","111","011"}, R = {"110","101","110","101","101"},
    S = {"011","100","010","001","110"}, T = {"111","010","010","010","010"},
    U = {"101","101","101","101","111"}, V = {"101","101","101","101","010"},
    W = {"101","101","111","111","101"}, X = {"101","101","010","101","101"},
    Y = {"101","101","010","010","010"}, Z = {"111","001","010","100","111"},
    ["0"] = {"111","101","101","101","111"}, ["1"] = {"010","110","010","010","111"},
    ["2"] = {"110","001","010","100","111"}, ["3"] = {"110","001","010","001","110"},
    ["4"] = {"101","101","111","001","001"}, ["5"] = {"111","100","110","001","110"},
    ["6"] = {"011","100","110","101","010"}, ["7"] = {"111","001","010","010","010"},
    ["8"] = {"010","101","010","101","010"}, ["9"] = {"010","101","011","001","110"},
    ["!"] = {"010","010","010","000","010"}, ["."] = {"000","000","000","000","010"},
    ["-"] = {"000","000","111","000","000"}, [":"] = {"000","010","000","010","000"},
    [" "] = {"000","000","000","000","000"},
}
local scroll = "   WELCOME TO THE MEGADEMO !   VECTOR BALLS - STARS - TECHNO BEATS !   " ..
    "GREETINGS FROM CC TWEAKED !   KEEP THE PIXELS DANCING ...   "
local scrollWidth = #scroll * 8

local canvas, canvasWidth, canvasHeight
local palette = {
    ["0"] = { 240, 240, 240 }, ["1"] = { 242, 178, 51 }, ["2"] = { 229, 127, 216 },
    ["3"] = { 153, 178, 242 }, ["4"] = { 222, 222, 108 }, ["5"] = { 127, 204, 25 },
    ["6"] = { 242, 178, 204 }, ["7"] = { 76, 76, 76 }, ["8"] = { 153, 153, 153 },
    ["9"] = { 76, 153, 178 }, ["a"] = { 178, 102, 229 }, ["b"] = { 51, 102, 204 },
    ["c"] = { 127, 102, 76 }, ["d"] = { 87, 166, 78 }, ["e"] = { 204, 76, 76 },
    ["f"] = { 17, 17, 17 },
}
local colorDistance = {}
for a, ca in pairs(palette) do
    colorDistance[a] = {}
    for b, cb in pairs(palette) do
        colorDistance[a][b] = (ca[1] - cb[1]) ^ 2 + (ca[2] - cb[2]) ^ 2 + (ca[3] - cb[3]) ^ 2
    end
end

local function clearCanvas(sceneHeight)
    canvasWidth, canvasHeight = width * 2, sceneHeight * 3
    canvas = {}
    for y = 1, canvasHeight do
        local row = {}
        for x = 1, canvasWidth do row[x] = black end
        canvas[y] = row
    end
end

local function dot(x, y, color)
    x, y = math.floor(x + 0.5), math.floor(y + 0.5)
    if x >= 1 and x <= canvasWidth and y >= 1 and y <= canvasHeight then
        canvas[y][x] = color
    end
end

local function line(x1, y1, x2, y2, color)
    local steps = math.max(math.abs(x2 - x1), math.abs(y2 - y1))
    if steps < 1 then dot(x1, y1, color); return end
    for i = 0, math.ceil(steps) do
        local t = math.min(i / steps, 1)
        dot(x1 + (x2 - x1) * t, y1 + (y2 - y1) * t, color)
    end
end

local function disc(cx, cy, radius, color)
    local r = math.max(1, math.floor(radius + 0.5))
    for y = -r, r do
        for x = -r, r do
            if x * x + y * y <= r * r then
                dot(cx + x, cy + y, color)
            end
        end
    end
    dot(cx - r * 0.35, cy - r * 0.35, white)
end

-- Les caracteres graphiques CC portent 2 x 3 pixels en deux couleurs.
local function renderCanvas(sceneHeight, firstRow)
    firstRow = firstRow or 3
    for cy = 1, sceneHeight do
        for cx = 1, width do
            local x, y = cx * 2 - 1, cy * 3 - 2
            local samples = {
                canvas[y][x], canvas[y][x + 1], canvas[y + 1][x],
                canvas[y + 1][x + 1], canvas[y + 2][x], canvas[y + 2][x + 1],
            }
            local counts, first, second = {}, samples[1], nil
            for i = 1, 6 do counts[samples[i]] = (counts[samples[i]] or 0) + 1 end
            for i = 1, 6 do
                local c = samples[i]
                if counts[c] > counts[first] then first = c end
            end
            for i = 1, 6 do
                local c = samples[i]
                if c ~= first and (not second or counts[c] > counts[second]) then second = c end
            end
            local row = firstRow + cy - 1
            if not second then
                pixels[row][cx] = first
            else
                local bits, lastIsSecond = 0, false
                for i = 1, 6 do
                    local c = samples[i]
                    local useSecond = colorDistance[c][second] < colorDistance[c][first]
                    if i < 6 and useSecond then bits = bits + 2 ^ (i - 1) end
                    if i == 6 then lastIsSecond = useSecond end
                end
                if lastIsSecond then bits, first, second = 31 - bits, second, first end
                letters[row][cx] = string.char(128 + bits)
                inks[row][cx], pixels[row][cx] = second, first
            end
        end
    end
end

local function drawScroll(time)
    clearCanvas(5)
    local offset = math.floor(time * 20) % scrollWidth
    for x = 1, canvasWidth do
        local position = (x + offset - 1) % scrollWidth
        local index = math.floor(position / 8) + 1
        local column = math.floor(position % 8 / 2) + 1
        local glyph = font[scroll:sub(index, index)] or font[" "]
        if column <= 3 then
            local top = 3 + math.floor(math.sin(x * 0.085 - time * 1.6) * 1.5 + 0.5)
            for row = 1, 5 do
                if glyph[row]:sub(column, column) == "1" then
                    dot(x, top + (row - 1) * 2, "4")
                    dot(x, top + (row - 1) * 2 + 1, "4")
                end
            end
        end
    end
    for y = height - 4, height do
        for x = 1, width do
            pixels[y][x], letters[y][x], inks[y][x] = black, " ", white
        end
    end
    renderCanvas(5, height - 4)
end

local function flushScroll()
    for y = height - 4, height do
        monitor.setCursorPos(1, y)
        monitor.blit(table.concat(letters[y]), table.concat(inks[y]), table.concat(pixels[y]))
    end
end

local points = {}
local function addPoint(x, y, z, color)
    points[#points + 1] = { x, y, z, color }
end

local function createCube()
    points = {}
    for a = -2, 2 do
        for b = -2, 2 do
            for c = -2, 2 do
                local edges = (math.abs(a) == 2 and 1 or 0)
                    + (math.abs(b) == 2 and 1 or 0) + (math.abs(c) == 2 and 1 or 0)
                if edges >= 2 then addPoint(a / 2, b / 2, c / 2, (a + b + c + 12) % 8 + 1) end
            end
        end
    end
end

local function createGlobe()
    points = {}
    for lat = -3, 3 do
        local angle = lat * math.pi / 8
        for lon = 0, 11 do
            local phi = lon * math.pi / 6
            addPoint(math.cos(angle) * math.cos(phi), math.sin(angle),
                math.cos(angle) * math.sin(phi), (lat + lon + 16) % 8 + 1)
        end
    end
end

local function createTorus()
    points = {}
    for ring = 0, 15 do
        local a = ring * math.pi / 8
        for tube = 0, 5 do
            local b = tube * math.pi / 3
            local radius = 0.75 + 0.3 * math.cos(b)
            addPoint(radius * math.cos(a), 0.3 * math.sin(b),
                radius * math.sin(a), (ring + tube) % 8 + 1)
        end
    end
end

local function drawStars(time)
    for i = 1, 100 do
        local depth = ((i * 37 % 100) / 100 + time * 0.12) % 1 + 0.15
        local x = ((i * 73 % 101) / 50 - 1) / depth
        local y = ((i * 47 % 97) / 48 - 1) / depth
        local px = canvasWidth / 2 + x * canvasWidth * 0.48
        local py = canvasHeight / 2 + y * canvasHeight * 0.48
        dot(px, py, depth < 0.4 and white or (depth < 0.75 and lightGray or gray))
        if depth < 0.35 then dot(px - x * 1.5, py - y * 1.5, gray) end
    end
end

local function drawObject(time)
    local rotated = {}
    local ay, ax = time * 0.65, time * 0.47
    local cy, sy, cx, sx = math.cos(ay), math.sin(ay), math.cos(ax), math.sin(ax)
    for _, point in ipairs(points) do
        local x = point[1] * cy - point[3] * sy
        local z = point[1] * sy + point[3] * cy
        local y = point[2] * cx - z * sx
        z = point[2] * sx + z * cx
        rotated[#rotated + 1] = { x, y, z, point[4] }
    end
    table.sort(rotated, function(a, b) return a[3] > b[3] end)
    local scale = math.min(canvasWidth / 4.2, canvasHeight / 2.8)
    scale = scale * (0.85 + 0.12 * math.sin(time * 0.8))
    local centerX = (canvasWidth + 1) / 2 + math.sin(time * 0.45) * canvasWidth * 0.08
    local centerY = (canvasHeight + 1) / 2 + math.cos(time * 0.6) * canvasHeight * 0.06
    for _, point in ipairs(rotated) do
        local perspective = 3 / (3 + point[3])
        local x = centerX + point[1] * scale * perspective
        local y = centerY + point[2] * scale * perspective
        local color = rainbow[point[4]]
        disc(x, y, math.max(1, scale * 0.14 * perspective), color)
    end
end

local function drawLogo(time)
    drawStars(time)
    local value = math.floor(time / 4) % 2 == 0 and "MEGA" or "DEMO"
    local scale = math.max(1, math.min(3, math.floor(canvasHeight / 7), math.floor(canvasWidth / 17)))
    local startX = math.floor((canvasWidth - 15 * scale) / 2)
    local startY = math.floor((canvasHeight - 5 * scale) / 2)
    for i = 1, #value do
        local glyph = font[value:sub(i, i)]
        for row = 1, 5 do
            for column = 1, 3 do
                if glyph[row]:sub(column, column) == "1" then
                    for sy = 0, scale - 1 do
                        for sx = 0, scale - 1 do
                            local x = startX + ((i - 1) * 4 + column - 1) * scale + sx
                            local y = startY + (row - 1) * scale + sy
                            dot(x + 1, y + 1, "b")
                            dot(x, y, rainbow[(row + i) % #rainbow + 1])
                        end
                    end
                end
            end
        end
    end
end

local function drawPlasma(time)
    local plasmaColors = { "b", "b", "9", "3", "0", "3", "9" }
    local xs, ys = {}, {}
    for x = 1, canvasWidth do xs[x] = math.sin(x * 0.13 + time * 1.2) end
    for y = 1, canvasHeight do ys[y] = math.sin(y * 0.23 - time * 1.5) end
    for y = 1, canvasHeight do
        for x = 1, canvasWidth do
            local dx, dy = x - canvasWidth / 2, y - canvasHeight / 2
            local wave = xs[x] + ys[y] + math.sin(math.sqrt(dx * dx + dy * dy) * 0.17 - time * 2)
            canvas[y][x] = plasmaColors[math.min(#plasmaColors, math.floor(wave + 3) + 1)]
        end
    end
end

local function drawTunnel(time)
    local centerX = canvasWidth / 2 + math.sin(time * 0.5) * canvasWidth * 0.12
    local centerY = canvasHeight / 2 + math.cos(time * 0.7) * canvasHeight * 0.12
    for y = 1, canvasHeight do
        for x = 1, canvasWidth do
            local dx, dy = x - centerX, y - centerY
            local distance = math.sqrt(dx * dx + dy * dy) + 1
            local angle = math.atan2 and math.atan2(dy, dx) or math.atan(dy, dx)
            local rings = math.floor(60 / distance + time * 3)
            local spokes = math.floor((angle + math.pi) * 6 / math.pi + time * 0.8)
            canvas[y][x] = (rings + spokes) % 2 == 0 and "9" or "b"
        end
    end
end

local function drawCopper(time)
    drawStars(time)
    local ramps = {
        { "b", "9", "3", "0", "3", "9", "b" },
        { "e", "1", "4", "0", "4", "1", "e" },
        { "a", "2", "6", "0", "6", "2", "a" },
    }
    for band, ramp in ipairs(ramps) do
        local center = canvasHeight * band / 4 + math.sin(time * 0.9 + band * 1.7) * canvasHeight * 0.1
        for offset = -3, 3 do
            local y = math.floor(center + offset + 0.5)
            if y >= 1 and y <= canvasHeight then
                for x = 1, canvasWidth do canvas[y][x] = ramp[offset + 4] end
            end
        end
    end
end

local function drawRotozoom(time)
    local angle = time * 0.32
    local zoom = 0.55 + 0.2 * math.sin(time * 0.7)
    local c, s = math.cos(angle) * zoom, math.sin(angle) * zoom
    for y = 1, canvasHeight do
        for x = 1, canvasWidth do
            local dx, dy = x - canvasWidth / 2, y - canvasHeight / 2
            local u = math.floor(dx * c - dy * s + time * 2)
            local v = math.floor(dx * s + dy * c)
            local tileX, tileY = math.floor(u / 8), math.floor(v / 8)
            local localX, localY = u % 8, v % 8
            if localX == 0 or localY == 0 then
                canvas[y][x] = "0"
            elseif math.abs(localX - 4) + math.abs(localY - 4) < 3 then
                canvas[y][x] = "4"
            else
                canvas[y][x] = (tileX + tileY) % 2 == 0 and "9" or "b"
            end
        end
    end
end

local function drawShadebobs(time)
    local bobs = {}
    local radius = math.max(3, math.min(canvasWidth, canvasHeight) * 0.28)
    for i = 1, 7 do
        bobs[i] = {
            canvasWidth / 2 + math.sin(time * (0.36 + i * 0.06) + i * 2) * canvasWidth * 0.35,
            canvasHeight / 2 + math.cos(time * (0.51 + i * 0.04) + i * 1.7) * canvasHeight * 0.34,
        }
    end
    local ramp = { "f", "b", "a", "2", "6", "0" }
    for y = 1, canvasHeight do
        for x = 1, canvasWidth do
            local value = 0
            for _, bob in ipairs(bobs) do
                local dx, dy = x - bob[1], y - bob[2]
                local glow = math.max(0, 1 - (dx * dx + dy * dy) / (radius * radius))
                value = value + glow * glow
            end
            canvas[y][x] = ramp[math.min(#ramp, math.floor(value * 3) + 1)]
        end
    end
end

local fire
local function resetFire()
    fire = nil
end

local function drawFire(time)
    if not fire or #fire ~= canvasHeight or #fire[1] ~= canvasWidth then
        fire = {}
        for y = 1, canvasHeight do
            fire[y] = {}
            for x = 1, canvasWidth do fire[y][x] = 0 end
        end
    end
    for x = 1, canvasWidth do
        local fuel = 0.65 + 0.3 * math.sin(x * 0.29 + time * 5) * math.sin(x * 0.13 - time * 3)
        fire[canvasHeight][x], fire[canvasHeight - 1][x] = fuel, fuel
    end
    local ramp = { "f", "7", "e", "1", "4", "0" }
    for y = 1, canvasHeight - 2 do
        for x = 1, canvasWidth do
            local left, right = math.max(1, x - 1), math.min(canvasWidth, x + 1)
            local value = (fire[y + 1][left] + fire[y + 1][x] + fire[y + 1][right] + fire[y + 2][x]) / 4
            fire[y][x] = math.max(0, value - 0.022)
        end
    end
    for y = 1, canvasHeight do
        for x = 1, canvasWidth do
            canvas[y][x] = ramp[math.min(#ramp, math.floor(fire[y][x] * #ramp) + 1)]
        end
    end
end

local function drawExplosion(time)
    drawStars(time)
    local cx, cy = canvasWidth / 2, canvasHeight / 2
    for i = 1, 160 do
        local age = (time * 0.22 + math.floor(i / 40) * 0.25) % 1
        local angle = i * 2.399963
        local speed = 0.3 + (i * 37 % 100) / 100
        local dx, dy = math.cos(angle) * speed * canvasWidth * 0.65,
            math.sin(angle) * speed * canvasHeight * 0.65
        local x, y = cx + dx * age, cy + dy * age
        local color = ({ "4", "1", "3", "0" })[i % 4 + 1]
        dot(x - dx * 0.025, y - dy * 0.025, gray)
        dot(x, y, color)
    end
end

local function drawGlenz(time)
    drawStars(time)
    local points3d = {
        { -1, -1, -1 }, { 1, -1, -1 }, { 1, 1, -1 }, { -1, 1, -1 },
        { -1, -1, 1 }, { 1, -1, 1 }, { 1, 1, 1 }, { -1, 1, 1 },
    }
    local faces = {
        { 1, 2, 3, 4 }, { 5, 6, 7, 8 }, { 1, 2, 6, 5 },
        { 2, 3, 7, 6 }, { 3, 4, 8, 7 }, { 4, 1, 5, 8 },
    }
    local vertices, coverage = {}, {}
    local cy, sy, cx, sx = math.cos(time * 0.5), math.sin(time * 0.5),
        math.cos(time * 0.35), math.sin(time * 0.35)
    local scale = math.min(canvasWidth, canvasHeight) * 0.33
    for i, p in ipairs(points3d) do
        local x, z = p[1] * cy - p[3] * sy, p[1] * sy + p[3] * cy
        local y = p[2] * cx - z * sx
        z = p[2] * sx + z * cx
        local perspective = 4 / (4 + z)
        vertices[i] = { canvasWidth / 2 + x * scale * perspective, canvasHeight / 2 + y * scale * perspective }
    end
    for y = 1, canvasHeight do coverage[y] = {} end
    local faceGroups = { 1, 1, 2, 4, 2, 4 }
    for faceIndex, face in ipairs(faces) do
        local minX, maxX, minY, maxY = canvasWidth, 1, canvasHeight, 1
        for _, index in ipairs(face) do
            local point = vertices[index]
            minX, maxX = math.min(minX, point[1]), math.max(maxX, point[1])
            minY, maxY = math.min(minY, point[2]), math.max(maxY, point[2])
        end
        for y = math.max(1, math.floor(minY)), math.min(canvasHeight, math.ceil(maxY)) do
            for x = math.max(1, math.floor(minX)), math.min(canvasWidth, math.ceil(maxX)) do
                local positive, negative = false, false
                for edge = 1, 4 do
                    local a, b = vertices[face[edge]], vertices[face[edge % 4 + 1]]
                    local cross = (x - a[1]) * (b[2] - a[2]) - (y - a[2]) * (b[1] - a[1])
                    if cross > 0 then positive = true elseif cross < 0 then negative = true end
                end
                if not (positive and negative) then
                    local mask, group = coverage[y][x] or 0, faceGroups[faceIndex]
                    if math.floor(mask / group) % 2 == 0 then coverage[y][x] = mask + group end
                end
            end
        end
    end
    local shades = { "b", "9", "3", "a", "2", "6", "0" }
    for y = 1, canvasHeight do
        for x = 1, canvasWidth do
            local count = coverage[y][x]
            if count then canvas[y][x] = shades[count] end
        end
    end
    for _, face in ipairs(faces) do
        for edge = 1, 4 do
            local a, b = vertices[face[edge]], vertices[face[edge % 4 + 1]]
            line(a[1], a[2], b[1], b[2], "3")
        end
    end
end

-- Coordonnees du vaisseau : x transversal, y vertical, z du nez vers l'arriere.
local shipVertices = {
    { 0, 0, -2.25 }, { 0, -0.32, -0.65 }, { -0.48, 0, -0.5 },
    { 0.48, 0, -0.5 }, { 0, 0.28, -0.65 }, { -0.5, 0, 1.25 },
    { 0.5, 0, 1.25 }, { 0, -0.3, 1.2 }, { 0, 0.28, 1.2 },
    { -2.15, 0.03, 1.05 }, { -1.65, 0.03, 1.65 }, { 2.15, 0.03, 1.05 },
    { 1.65, 0.03, 1.65 }, { 0, -0.56, 0 }, { -0.28, -0.16, -0.45 },
    { 0.28, -0.16, -0.45 }, { -0.28, -0.16, 0.65 }, { 0.28, -0.16, 0.65 },
    { 0, -1.05, 1.35 }, { 0, -0.26, 0.2 }, { 0, -0.26, 1.65 },
    { -0.8, -0.08, 0.7 }, { 0.8, -0.08, 0.7 },
    { -0.35, -0.08, 1.27 }, { -0.12, -0.08, 1.27 }, { -0.24, 0.13, 1.27 },
    { 0.12, -0.08, 1.27 }, { 0.35, -0.08, 1.27 }, { 0.24, 0.13, 1.27 },
}
local shipFaces = {
    { 1, 2, 3, "0" }, { 1, 4, 2, "8" }, { 1, 3, 5, "8" }, { 1, 5, 4, "7" },
    { 2, 6, 3, "0" }, { 2, 8, 6, "8" }, { 2, 4, 7, "8" }, { 2, 7, 8, "0" },
    { 3, 6, 9, "7" }, { 3, 9, 5, "8" }, { 4, 5, 9, "7" }, { 4, 9, 7, "8" },
    { 6, 8, 9, "7" }, { 7, 9, 8, "7" },
    { 3, 10, 22, "3" }, { 3, 22, 6, "0" }, { 10, 11, 22, "b" }, { 11, 6, 22, "9" },
    { 4, 23, 12, "3" }, { 4, 7, 23, "0" }, { 12, 23, 13, "b" }, { 13, 23, 7, "9" },
    { 14, 15, 16, "9" }, { 14, 17, 15, "3" }, { 14, 16, 18, "b" },
    { 14, 18, 17, "9" }, { 17, 18, 16, "b" }, { 17, 16, 15, "9" },
    { 19, 20, 21, "e" },
    { 24, 25, 26, "1" }, { 27, 28, 29, "1" },
}

local function drawShip(time)
    drawStars(time)
    local yaw, pitch, roll = time * 0.3, -0.35 + math.sin(time * 0.4) * 0.2, math.sin(time * 0.3) * 0.15
    local cy, sy = math.cos(yaw), math.sin(yaw)
    local cp, sp, cr, sr = math.cos(pitch), math.sin(pitch), math.cos(roll), math.sin(roll)
    local vertices = {}
    local minX, maxX, minY, maxY
    for i, vertex in ipairs(shipVertices) do
        local x = vertex[1] * cy - vertex[3] * sy
        local z = vertex[1] * sy + vertex[3] * cy
        local y = vertex[2] * cp - z * sp
        z = vertex[2] * sp + z * cp
        x, y = x * cr - y * sr, x * sr + y * cr
        local inverse = 1 / (6 + z)
        local px, py = x * inverse, y * inverse
        vertices[i] = { px, py, inverse }
        minX, maxX = math.min(minX or px, px), math.max(maxX or px, px)
        minY, maxY = math.min(minY or py, py), math.max(maxY or py, py)
    end
    local scale = math.min((canvasWidth - 4) / (maxX - minX), (canvasHeight - 4) / (maxY - minY))
    for _, vertex in ipairs(vertices) do
        vertex[1] = (vertex[1] - (minX + maxX) / 2) * scale + (canvasWidth + 1) / 2
        vertex[2] = (vertex[2] - (minY + maxY) / 2) * scale + (canvasHeight + 1) / 2
    end

    local depth = {}
    for y = 1, canvasHeight do depth[y] = {} end
    for _, face in ipairs(shipFaces) do
        local a, b, c = vertices[face[1]], vertices[face[2]], vertices[face[3]]
        local area = (b[2] - c[2]) * (a[1] - c[1]) + (c[1] - b[1]) * (a[2] - c[2])
        if math.abs(area) > 0.0001 then
            local left = math.max(1, math.floor(math.min(a[1], b[1], c[1])))
            local right = math.min(canvasWidth, math.ceil(math.max(a[1], b[1], c[1])))
            local top = math.max(1, math.floor(math.min(a[2], b[2], c[2])))
            local bottom = math.min(canvasHeight, math.ceil(math.max(a[2], b[2], c[2])))
            for y = top, bottom do
                for x = left, right do
                    local wa = ((b[2] - c[2]) * (x - c[1]) + (c[1] - b[1]) * (y - c[2])) / area
                    local wb = ((c[2] - a[2]) * (x - c[1]) + (a[1] - c[1]) * (y - c[2])) / area
                    local wc = 1 - wa - wb
                    if wa >= 0 and wb >= 0 and wc >= 0 then
                        -- En perspective, le plus grand inverse de profondeur est le plus proche.
                        local inverse = wa * a[3] + wb * b[3] + wc * c[3]
                        if inverse > (depth[y][x] or 0) then
                            depth[y][x] = inverse
                            canvas[y][x] = face[4]
                        end
                    end
                end
            end
        end
    end
end

local scenes = {
    { "INTRO", drawLogo },
    { "PLASMA", drawPlasma },
    { "VECTOR CUBE", function(time) drawStars(time); drawObject(time) end, createCube },
    { "STARFIGHTER 3D", drawShip, nil, true },
    { "HYPER TUNNEL", drawTunnel },
    { "COSMIC GLOBE", function(time) drawStars(time); drawObject(time) end, createGlobe },
    { "COPPER WAVES", drawCopper },
    { "ROTOZOOM", drawRotozoom },
    { "TECHNO TORUS", function(time) drawStars(time); drawObject(time) end, createTorus },
    { "SHADEBOBS", drawShadebobs },
    { "GLENZ VECTORS", drawGlenz },
    { "FIRE", drawFire, resetFire },
    { "PARTICLE BURST", drawExplosion },
}
local currentScene
local sceneDuration, transitionDuration = 18, 1.2

local function transition(progress, sceneIndex)
    if progress >= 1 then return end
    local style = (sceneIndex - 1) % 8
    for y = 1, height do
        for x = 1, width do
            local position
            if style == 0 then
                position = (x + (y - 1) * width / height * 0.35) / (width * 1.35)
            elseif style == 1 then
                position = (((x * 53 + y * 97 + x * y * 17) % 101) + 1) / 101
            elseif style == 2 then
                position = ((x - 1) % 8 + 1) / 8
            elseif style == 3 then
                position = ((y - 1) % 4 + 1) / 4
            elseif style == 4 then
                local dx, dy = (2 * x - width - 1) / width, (2 * y - height - 1) / height
                position = math.sqrt((dx * dx + dy * dy) / 2)
            elseif style == 5 then
                position = math.abs(2 * x - width - 1) / width
            elseif style == 6 then
                local dx, dy = math.abs(2 * x - width - 1) / width, math.abs(2 * y - height - 1) / height
                position = (dx + dy) / 2
            else
                local tile = (math.floor((x - 1) / 5) + math.floor((y - 1) / 3)) % 2
                position = tile * 0.5 + ((x - 1) % 5 + 1) / 10
            end
            if progress <= 0 or position > progress then
                pixels[y][x], letters[y][x] = black, " "
            end
        end
    end
end

local function draw(time)
    local sceneIndex = math.floor(time / sceneDuration) % #scenes + 1
    local sceneTime = time % sceneDuration
    if currentScene ~= sceneIndex then
        if scenes[sceneIndex][3] then scenes[sceneIndex][3]() end
        currentScene = sceneIndex
    end
    resetFrame()
    local fullScreen = scenes[sceneIndex][4]
    local sceneHeight = fullScreen and height - 2 or height - 9
    clearCanvas(sceneHeight)
    scenes[sceneIndex][2](time)
    renderCanvas(sceneHeight)
    for x = 1, width do
        pixel(x, 2, rainbow[math.floor(x / 4) % #rainbow + 1])
        if not fullScreen then pixel(x, height - 6, rainbow[math.floor(x / 4) % #rainbow + 1]) end
    end
    local title = " MEGADEMO  /  " .. scenes[sceneIndex][1] .. " "
    text(math.max(1, math.floor((width - #title) / 2) + 1), 1, title, white)
    if not fullScreen then drawScroll(time) end
    if sceneTime < transitionDuration then
        transition(sceneTime / transitionDuration, sceneIndex)
    elseif sceneTime > sceneDuration - transitionDuration then
        local nextScene = sceneIndex % #scenes + 1
        transition((sceneDuration - sceneTime) / transitionDuration, nextScene)
    end
    flush()
end

local function animate()
    local start = os.clock()
    draw(0)
    local frameTimer = os.startTimer(0.1)
    local scrollTimer = os.startTimer(0.05)
    while true do
        local event, id = os.pullEvent()
        if event == "timer" and id == frameTimer then
            draw(os.clock() - start)
            frameTimer = os.startTimer(0.1)
        elseif event == "timer" and id == scrollTimer then
            local time = os.clock() - start
            local sceneIndex = math.floor(time / sceneDuration) % #scenes + 1
            local sceneTime = time % sceneDuration
            if not scenes[sceneIndex][4] and sceneTime >= transitionDuration
                and sceneTime <= sceneDuration - transitionDuration then
                drawScroll(time)
                flushScroll()
            end
            scrollTimer = os.startTimer(0.05)
        elseif event == "monitor_resize" then
            width, height = monitor.getSize()
            if width < 25 or height < 14 then
                error("Moniteur trop petit apres redimensionnement : minimum 25 x 14.", 0)
            end
            draw(os.clock() - start)
        end
    end
end

local function openMusic()
    for _, path in ipairs({ "music.dfpwm", "MEGADEMO/music.dfpwm" }) do
        if fs.exists(path) then
            local file, err = fs.open(path, "rb")
            if not file then error("Impossible d'ouvrir " .. path .. " : " .. tostring(err), 0) end
            return file
        end
    end
    if not http then error("API HTTP indisponible et music.dfpwm introuvable.", 0) end
    local stream, err = http.get(musicUrl, nil, true)
    if not stream then error("Telechargement de la musique impossible : " .. tostring(err), 0) end
    return stream
end

local musicSource
local function playMusic()
    local dfpwm = require("cc.audio.dfpwm")
    local speakerName = peripheral.getName(speaker)
    while true do
        musicSource = openMusic()
        local decode = dfpwm.make_decoder()
        local played = false
        while true do
            local chunk = musicSource.read(16 * 1024)
            if not chunk or #chunk == 0 then break end
            played = true
            local samples = decode(chunk)
            while not speaker.playAudio(samples, 3) do
                repeat
                    local _, name = os.pullEvent("speaker_audio_empty")
                until name == speakerName
            end
        end
        if not played then error("Le fichier music.dfpwm est vide.", 0) end
        -- Laisser finir le dernier tampon avant de relancer le morceau.
        repeat
            local _, name = os.pullEvent("speaker_audio_empty")
        until name == speakerName
        musicSource.close()
        musicSource = nil
    end
end

print("MEGADEMO en cours. Maintenez Ctrl+T pour arreter.")
local ok, err = pcall(function()
    if speaker then parallel.waitForAny(animate, playMusic) else animate() end
end)
if musicSource then musicSource.close() end
if speaker then speaker.stop() end
monitor.setTextScale(oldScale)
monitor.setBackgroundColor(oldBackground)
monitor.setTextColor(oldText)
monitor.clear()
monitor.setCursorPos(oldX, oldY)
monitor.setCursorBlink(oldBlink)
if not ok and err ~= "Terminated" then error(err, 0) end
