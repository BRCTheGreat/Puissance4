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

-- Chaque caractere du moniteur sert de pixel, sauf pour les textes.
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
local scrollWidth = #scroll * 4

local function drawScroll(time)
    local offset = math.floor(time * 10) % scrollWidth
    for x = 1, width do
        local position = (x + offset - 1) % scrollWidth
        local character = scroll:sub(math.floor(position / 4) + 1, math.floor(position / 4) + 1)
        local column = position % 4 + 1
        local glyph = font[character] or font[" "]
        if column <= 3 then
            for row = 1, 5 do
                if glyph[row]:sub(column, column) == "1" then
                    pixel(x, height - 5 + row, rainbow[(row + math.floor(time * 3)) % #rainbow + 1])
                end
            end
        end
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

local scenes = {
    { "VECTOR CUBE", createCube },
    { "COSMIC GLOBE", createGlobe },
    { "TECHNO TORUS", createTorus },
}
local currentScene

local function drawStars(time, sceneHeight)
    for i = 1, 55 do
        local x = (i * 73 + i * i * 19) % width + 1
        local y = (i * 37 + i * i * 11) % sceneHeight + 3
        local shift = math.floor(time * (1 + i % 3))
        x = (x + shift - 1) % width + 1
        pixel(x, y, (i + math.floor(time * 2)) % 5 == 0 and lightGray or gray)
    end
end

local function drawObject(time, sceneHeight)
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
    local scale = math.min(width / 4.5, sceneHeight / 2.8)
    local centerX, centerY = (width + 1) / 2, 3 + (sceneHeight - 1) / 2
    for _, point in ipairs(rotated) do
        local perspective = 3 / (3 + point[3])
        local x = centerX + point[1] * scale * 1.65 * perspective
        local y = centerY + point[2] * scale * perspective
        local color = rainbow[(point[4] + math.floor(time * 2)) % #rainbow + 1]
        local px, py = math.floor(x + 0.5), math.floor(y + 0.5)
        if py >= 3 and py <= height - 7 then
            pixel(px, py, color)
            if perspective > 1.05 and scale >= 3 then
                pixel(px + 1, py, color)
                pixel(px - 1, py, color)
                if py > 3 then pixel(px, py - 1, color) end
                if py < height - 7 then pixel(px, py + 1, color) end
                pixel(px, py, white)
            end
        end
    end
end

local function draw(time)
    local sceneIndex = math.floor(time / 15) % #scenes + 1
    if currentScene ~= sceneIndex then
        scenes[sceneIndex][2]()
        currentScene = sceneIndex
    end
    resetFrame()
    local sceneHeight = height - 9
    drawStars(time, sceneHeight)
    drawObject(time, sceneHeight)
    for x = 1, width do
        pixel(x, 2, rainbow[(math.floor(x / 4 + time * 4)) % #rainbow + 1])
        pixel(x, height - 6, rainbow[(math.floor(x / 4 - time * 4)) % #rainbow + 1])
    end
    local title = " MEGADEMO  /  " .. scenes[sceneIndex][1] .. " "
    text(math.max(1, math.floor((width - #title) / 2) + 1), 1, title, white)
    drawScroll(time)
    flush()
end

local bass = { 6, 6, 9, 6, 11, 6, 13, 9, 6, 6, 9, 6, 4, 4, 1, 4 }
local lead = { 18, 21, 23, 21, 18, 16, 13, 16, 18, 21, 23, 24, 23, 21, 16, 13 }
local step = 0
local function playBeat()
    if not speaker then return end
    local index = step % 16 + 1
    if step % 4 == 0 then speaker.playNote("basedrum", 2, 6) end
    if step % 8 == 4 then speaker.playNote("snare", 1, 12) end
    if step % 2 == 0 then speaker.playNote("hat", 0.5, 18) end
    if step % 2 == 0 then speaker.playNote("bass", 1, bass[index]) end
    if step % 2 == 1 then speaker.playNote("bit", 0.7, lead[index]) end
    step = step + 1
end

local function run()
    local start = os.clock()
    draw(0)
    playBeat()
    local frameTimer = os.startTimer(0.1)
    local musicTimer = speaker and os.startTimer(0.125)
    while true do
        local event, id = os.pullEvent()
        if event == "timer" and id == frameTimer then
            draw(os.clock() - start)
            frameTimer = os.startTimer(0.1)
        elseif event == "timer" and id == musicTimer then
            playBeat()
            musicTimer = os.startTimer(0.125)
        elseif event == "monitor_resize" then
            width, height = monitor.getSize()
            if width < 25 or height < 14 then
                error("Moniteur trop petit apres redimensionnement : minimum 25 x 14.", 0)
            end
        end
    end
end

print("MEGADEMO en cours. Maintenez Ctrl+T pour arreter.")
local ok, err = pcall(run)
monitor.setTextScale(oldScale)
monitor.setBackgroundColor(oldBackground)
monitor.setTextColor(oldText)
monitor.clear()
monitor.setCursorPos(oldX, oldY)
monitor.setCursorBlink(oldBlink)
if not ok and err ~= "Terminated" then error(err, 0) end
