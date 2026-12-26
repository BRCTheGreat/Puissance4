local args = { ... }
if #args > 1 then error("Usage : demo [moniteur]", 0) end

-- Cherche aussi les bibliotheques a cote de DEMO dans le depot.
package.path = package.path .. ";../?.lua"
local graphics = require("Libs.graphics")
local sprites = require("Libs.sprites")

local monitor
if args[1] then
    if not peripheral.hasType(args[1], "monitor") then
        error("Moniteur introuvable : " .. args[1], 0)
    end
    monitor = peripheral.wrap(args[1])
else
    monitor = peripheral.find("monitor")
end
local screen = monitor or term.current()
local monitorName = monitor and peripheral.getName(monitor)
if not screen.isColor() then error("Un ordinateur ou moniteur avance couleur est necessaire.", 0) end

local oldX, oldY = screen.getCursorPos()
local oldBlink = screen.getCursorBlink()
local oldBackground, oldText = screen.getBackgroundColor(), screen.getTextColor()
local oldScale = monitor and monitor.getTextScale()

local shipFrames = {
    sprites.new({
        "...00....",
        "..0330...",
        ".033330..",
        "03333330.",
        ".033330e.",
        "..0330ee.",
        "...00.e..",
    }),
    sprites.new({
        "...00....",
        "..0330...",
        ".033330..",
        "03333330.",
        ".0333304.",
        "..03304e.",
        "...00..e.",
    }),
}
local planet = sprites.new({
    "....bbbb....",
    "..bb9999bb..",
    ".b999bb999b.",
    "b99bbbbb999b",
    "b9bb999bb99b",
    "b9999999999b",
    "b99bb999999b",
    ".b99bb9999b.",
    "..bb9999bb..",
    "....bbbb....",
})
local satellite = sprites.new({
    "b.b.b",
    "bb0bb",
    ".000.",
    "bb0bb",
    "b.b.b",
})

local function run()
    if monitor then monitor.setTextScale(0.5) end
    screen.setCursorBlink(false)
    local canvas, width, height

    local function resize()
        local columns, rows = screen.getSize()
        if columns < 18 or rows < 10 then
            error("Ecran trop petit : minimum 18 x 10 caracteres.", 0)
        end
        canvas = graphics.new(screen, "f")
        width, height = canvas:getSize()
    end

    local function draw(elapsed)
        canvas:clear("f")
        for i = 1, 50 do
            local x = 1 + ((i * 37 + math.floor(elapsed * (2 + i % 3))) % width)
            local y = 4 + ((i * 23 + i * i) % (height - 3))
            canvas:setPixel(x, y, i % 4 == 0 and "0" or "8")
        end
        local ship = sprites.frame(shipFrames, 0.2, elapsed)
        local shipX = width - (elapsed * 14 % (width + 10))
        local shipY = math.floor(height * 0.52 + math.sin(elapsed * 1.4) * height * 0.18)
        local planetX = math.floor(width * 0.58)
        local planetY = math.floor(height * 0.35)
        ship:draw(canvas, shipX, shipY)
        planet:draw(canvas, planetX, planetY)
        local satelliteX = math.floor(width * 0.25 + math.cos(elapsed) * width * 0.12)
        local satelliteY = math.floor(height * 0.35 + math.sin(elapsed) * height * 0.18)
        satellite:draw(canvas, satelliteX, satelliteY)
        local collision = ship:intersects(shipX, shipY, planet, planetX, planetY)
        canvas:render()
        local title = collision and "DEMO SPRITES - CONTACT !" or "DEMO SPRITES - Q: QUITTER"
        local columns = screen.getSize()
        title = title:sub(1, columns)
        screen.setCursorPos(1, 1)
        screen.blit(title, string.rep(collision and "e" or "0", #title), string.rep("f", #title))
    end

    resize()
    local start = os.clock()
    draw(0)
    local timer = os.startTimer(0.05)
    while true do
        local event, value = os.pullEvent()
        if event == "key" and value == keys.q then
            return
        elseif event == "timer" and value == timer then
            draw(math.max(0, os.clock() - start))
            timer = os.startTimer(0.05)
        elseif (event == "monitor_resize" and monitor and value == monitorName)
            or (event == "term_resize" and not monitor) then
            resize()
            draw(math.max(0, os.clock() - start))
        end
    end
end

local ok, err = pcall(run)
local cleaned, cleanupErr = pcall(function()
    if monitor then monitor.setTextScale(oldScale) end
    screen.setBackgroundColor(oldBackground)
    screen.setTextColor(oldText)
    screen.clear()
    screen.setCursorPos(oldX, oldY)
    screen.setCursorBlink(oldBlink)
end)
if not cleaned then error("Impossible de restaurer l'ecran : " .. tostring(cleanupErr), 0) end
if not ok and err ~= "Terminated" then error(err, 0) end
