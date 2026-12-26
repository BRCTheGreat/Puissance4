local args = { ... }
if #args > 1 then error("Usage : battlesquadron [moniteur]", 0) end

local directory = fs.getDir(shell.getRunningProgram())
package.path = fs.combine(directory, "?.lua") .. ";"
    .. fs.combine(directory, "../?.lua") .. ";" .. package.path
local graphics = require("Libs.graphics")
local sprites = require("Libs.sprites")
local input = require("Libs.input")
local ui = require("Libs.ui")
local audio = require("Libs.audio")
local effects = require("Libs.effects")
local game = require("game")

local monitor
if args[1] then
    if not peripheral.hasType(args[1], "monitor") then error("Moniteur introuvable : " .. args[1], 0) end
    monitor = peripheral.wrap(args[1])
else
    monitor = peripheral.find("monitor")
end
local screen = monitor or term.current()
local monitorName = monitor and peripheral.getName(monitor)
if not screen.isColor() then error("Un ecran avance couleur est necessaire.", 0) end
local speaker = peripheral.find("speaker")
local musicPath = fs.combine(directory, "music.dfpwm")
local musicAvailable = speaker and fs.exists(musicPath)
if speaker and not musicAvailable and type(http) == "table" and type(http.get) == "function" then
    musicPath = "https://raw.githubusercontent.com/BRCTheGreat/Puissance4/main/BATTLESQUADRON/music.dfpwm"
    musicAvailable = true
end
local soundNotice = not speaker and "SANS HAUT-PARLEUR"
    or (not musicAvailable and "MUSIQUE ABSENTE" or nil)

local oldX, oldY = screen.getCursorPos()
local oldBlink = screen.getCursorBlink()
local oldBackground, oldText = screen.getBackgroundColor(), screen.getTextColor()
local oldScale = monitor and monitor.getTextScale()
local controls = input.new()
local particles = effects.emitter({ colors = { "0", "1", "4", "e" }, speed = 16, lifetime = 0.8, maxParticles = 160 })

local ship = sprites.new({
    "...3...",
    "..030..",
    "..030..",
    ".03330.",
    "0333330",
    "0333330",
    ".30.03.",
    ".1...1.",
})
local enemy = sprites.new({
    "e.....e",
    ".e...e.",
    ".eeeee.",
    "ee4e4ee",
    ".eeeee.",
    "..e.e..",
})
local boss = sprites.new({
    "ee.................ee",
    "eee...............eee",
    "eeeee...........eeeee",
    ".eeeeee.44444.eeeeee.",
    "..eeeeee44444eeeeee..",
    "...eeeee40404eeeee...",
    "....eeee44444eeee....",
    ".....ee..eee..ee.....",
    ".....e...e.e...e.....",
})
local itemSprite = sprites.new({ ".444.", "4fff4", "4f0f4", "4fff4", ".444." })

local function key(code) return "key:" .. tostring(code) end

local function run()
    if monitor then monitor.setTextScale(0.5) end
    screen.setCursorBlink(false)
    local canvas, width, height, columns, rows, g
    local mode, paused = "title", false

    local function resize()
        columns, rows = screen.getSize()
        if columns < 26 or rows < 16 then
            error("Ecran trop petit : minimum 26 x 16 caracteres.", 0)
        end
        canvas = graphics.new(screen, "f")
        width, height = canvas:getSize()
        if g then g:resize(width, height) end
    end

    local function start()
        g = game.new(width, height)
        particles:clear()
        mode, paused = "playing", false
    end

    local function draw()
        canvas:clear("f")
        local t = g and g.time or os.clock()
        for i = 1, math.min(100, math.floor(width * height / 50)) do
            local x = 1 + (i * 47 + i * i * 7) % width
            local y = 7 + (i * 31 + math.floor(t * (3 + i % 4))) % (height - 7)
            canvas:setPixel(x, y, i % 7 == 0 and "0" or (i % 3 == 0 and "b" or "8"))
        end
        if g then
            for _, s in ipairs(g.shots) do
                canvas:setPixel(s.x, s.y, s.color)
                canvas:setPixel(s.x, s.y + 1, s.color)
                canvas:setPixel(s.x, s.y + 2, s.color)
            end
            for _, e in ipairs(g.enemies) do enemy:draw(canvas, e.x - 3, e.y - 3) end
            if g.boss then boss:draw(canvas, g.boss.x - 10, g.boss.y - 4) end
            for _, b in ipairs(g.bullets) do
                canvas:setPixel(b.x, b.y, "e")
                canvas:setPixel(b.x, b.y + 1, "1")
            end
            for _, item in ipairs(g.pickups) do itemSprite:draw(canvas, item.x - 2, item.y - 2) end
            if g.player.invulnerable <= 0 or math.floor(g.time * 8) % 2 == 0 then
                ship:draw(canvas, g.player.x - 3, g.player.y - 4)
            end
            particles:draw(canvas)
        end
        canvas:render()
        if g then
            ui.text(screen, 1, 1, string.format("SCORE %06d  VIES %d  NIVEAU %d", g.score, g.lives, g.level), "0", "f")
            local status = g:weaponName() .. " " .. g.power[g.weapon] .. "/3  [1-3] ARMES"
            ui.text(screen, 1, 2, status, "3", "f")
            if g.boss then
                local barWidth = math.min(columns - 8, 30)
                local filled = math.max(0, math.ceil(barWidth * g.boss.hp / g.boss.maxHp))
                ui.text(screen, 1, 3, (g.boss.final and "BOSS " or "MID  ")
                    .. string.rep("#", filled) .. string.rep("-", barWidth - filled), "e", "f")
            end
            ui.text(screen, 1, rows, "P PAUSE  ECHAP QUITTER", "8", "f")
        end
        if mode == "title" then
            local y = math.floor(rows / 2) - 4
            ui.centerText(screen, y, "BATTLE SQUADRON", "1", "f")
            ui.centerText(screen, y + 2, "3 NIVEAUX - 6 BOSS", "0", "f")
            ui.centerText(screen, y + 4, "FLECHES / ZQSD : BOUGER", "3", "f")
            ui.centerText(screen, y + 5, "TIR AUTO - 1 2 3 : ARMES", "3", "f")
            ui.centerText(screen, y + 7, "ENTREE : DECOLLER", "4", "f")
            if soundNotice then ui.centerText(screen, rows, soundNotice, "e", "f") end
        elseif paused then
            ui.centerText(screen, math.floor(rows / 2), "PAUSE - P POUR REPRENDRE", "4", "f")
        elseif g.state ~= "playing" then
            local message = g.state == "victory" and "MISSION ACCOMPLIE !" or "GAME OVER"
            ui.centerText(screen, math.floor(rows / 2) - 1, message, "4", "f")
            ui.centerText(screen, math.floor(rows / 2) + 1, "ENTREE : REJOUER  ECHAP : QUITTER", "0", "f")
        end
    end

    resize()
    draw()
    local last = os.clock()
    local timer = os.startTimer(0.05)
    while true do
        local event = { os.pullEvent() }
        local name, value = event[1], event[2]
        local wasDown = name == "key" and controls:isDown(key(value))
        controls:update(table.unpack(event))
        if name == "key" and not wasDown then
            if value == keys.escape then return end
            if value == keys.enter and (mode == "title" or (g and g.state ~= "playing")) then
                start()
            elseif value == keys.p and mode == "playing" and g.state == "playing" then
                paused = not paused
            elseif g and mode == "playing" then
                if value == keys.one then g:selectWeapon(1)
                elseif value == keys.two then g:selectWeapon(2)
                elseif value == keys.three then g:selectWeapon(3) end
            end
        elseif name == "timer" and value == timer then
            local now = os.clock()
            local dt = math.max(0, math.min(0.1, now - last))
            last = now
            if mode == "playing" and not paused then
                g:update(dt, {
                    left = controls:isDown(key(keys.left)) or controls:isDown(key(keys.a)) or controls:isDown(key(keys.q)),
                    right = controls:isDown(key(keys.right)) or controls:isDown(key(keys.d)),
                    up = controls:isDown(key(keys.up)) or controls:isDown(key(keys.w)) or controls:isDown(key(keys.z)),
                    down = controls:isDown(key(keys.down)) or controls:isDown(key(keys.s)),
                })
                for _, explosion in ipairs(g.explosions) do
                    particles:emit(explosion.x, explosion.y, explosion.large and 30 or 10)
                end
                g.explosions = {}
                particles:update(dt)
            end
            draw()
            controls:clearFrame()
            timer = os.startTimer(0.05)
        elseif (name == "monitor_resize" and monitor and value == monitorName)
            or (name == "term_resize" and not monitor) then
            resize()
            draw()
        end
    end
end

local ok, err = pcall(function()
    if musicAvailable then
        parallel.waitForAny(run, function() audio.play(speaker, musicPath, { volume = 2, loop = true }) end)
    else
        run()
    end
end)
local stopped, stopErr = true, nil
if musicAvailable then stopped, stopErr = pcall(audio.stop, speaker) end
local cleaned, cleanupErr = pcall(function()
    if monitor then monitor.setTextScale(oldScale) end
    screen.setBackgroundColor(oldBackground)
    screen.setTextColor(oldText)
    screen.clear()
    screen.setCursorPos(oldX, oldY)
    screen.setCursorBlink(oldBlink)
end)
if not cleaned then error("Impossible de restaurer l'ecran : " .. tostring(cleanupErr), 0) end
if not stopped then error("Impossible d'arreter la musique : " .. tostring(stopErr), 0) end
if not ok and err ~= "Terminated" then error(err, 0) end
