local args = { ... }
if #args > 0 then error("Usage : battlesquadron", 0) end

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

local screen = term.current()
if not screen.isColor() then error("Un ordinateur avance couleur est necessaire.", 0) end
local speaker = peripheral.find("speaker")
local musicPath = fs.combine(directory, "music.dfpwm")
local musicAvailable = speaker and fs.exists(musicPath)
if speaker and not musicAvailable and type(http) == "table" and type(http.get) == "function" then
    musicPath = "https://raw.githubusercontent.com/BRCTheGreat/Puissance4/main/BATTLESQUADRON/music.dfpwm"
    musicAvailable = true
end
local soundNotice = not speaker and "SANS HAUT-PARLEUR"
    or (not musicAvailable and "MUSIQUE ABSENTE"
        or (type(speaker.playNote) ~= "function" and "SANS BRUITAGES" or nil))

local oldX, oldY = screen.getCursorPos()
local oldBlink = screen.getCursorBlink()
local oldBackground, oldText = screen.getBackgroundColor(), screen.getTextColor()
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
local bossDesigns = {
    { "3", "0", { "##", "#####", ".######", ".########%", "#########%",
        "##########%", ".####.###%", "..##...##", ".##.....#" } },
    { "e", "4", { "##.....##", "###...####", "##########", "#######%%%%",
        "##########%", "#########%%", ".#######%%", "..###..###", "..##....##" } },
    { "a", "2", { "#........#", "##......##", "####...###", ".#########%",
        "..########%", ".####.####%", "###....###", "##......##", "#........#" } },
    { "9", "3", { "##", "#####", "########", "##########%", "########%%%",
        ".########%%", "...######%", "....###..#", ".....##..." } },
    { "c", "1", { "###...####", "####.######", "##########%", "###.######%",
        "###.####%%%", "##########%", "####.#####%", "###...####", "#......##" } },
    { "e", "a", { "##.......##", ".##.....###", "..#########", "##########%",
        ".#######%%%", "..########%", ".####.####%", "###....###", "##......##" } },
}
local bosses = {}
for i, design in ipairs(bossDesigns) do
    local rows = {}
    for j, half in ipairs(design[3]) do
        half = string.rep(".", 11 - #half) .. half
        half = half:gsub("#", design[1]):gsub("%%", design[2])
        rows[j] = half .. half:sub(1, 10):reverse()
    end
    if i % 2 == 0 then
        local enlarged = {}
        for y = 1, 15 do
            local source = rows[math.floor((y - 1) * 9 / 15) + 1]
            local line = {}
            for x = 1, 33 do
                local column = math.floor((x - 1) * 21 / 33) + 1
                line[x] = source:sub(column, column)
            end
            enlarged[y] = table.concat(line)
        end
        rows = enlarged
    end
    bosses[i] = sprites.new(rows)
end
local scenery = {
    sprites.new({ "...777...", ".7788877.", "778888877", ".7788877.", "...777..." }),
    sprites.new({ "...555...", ".55ddd55.", "5ddddddd5", "99bbbbb99", ".9999999." }),
    sprites.new({ "..77777..", ".77e1e77.", "77e11e777", "7ee11ee77", ".7e11e77.", "..77777.." }),
}
local itemSprites = {}
local function itemSprite(color)
    local rows = { "..###..", ".#####.", "##...##", "##.0.##", "##...##", ".#####.", "..###.." }
    for j, row in ipairs(rows) do rows[j] = row:gsub("#", color) end
    return sprites.new(rows)
end
for i, color in ipairs(game.weaponColors) do itemSprites[i] = itemSprite(color) end
for kind, color in pairs(game.bonusColors) do itemSprites[kind] = itemSprite(color) end
local shotSprites = {
    sprites.new({ ".3.", ".3.", "333", ".3.", ".3." }),
    sprites.new({ ".1.", "111", ".1." }),
    sprites.new({ ".a.", "aaa", "a0a", "aaa", ".1." }),
}
local satellite = sprites.new({ ".666.", "66066", "60006", "66066", ".666." })
local enemyShot = sprites.new({ "555", "505", "505", "505", "555" })
local weaponLabels = { "LAS", "DIV", "MIS" }
local soundSpecs = {
    { "hit", "snare", 0.8, 4, 0.25 },
    { "bossDeath", "basedrum", 1.2, 0, 0.5 },
    { "boss", "bass", 0.8, 3, 0.5 },
    { "pickup", "pling", 0.7, 20, 0.12 },
    { "shield", "hat", 0.5, 15, 0.15 },
    { "explosion", "basedrum", 0.6, 8, 0.2 },
    { "fire", "bit", 0.25, 20, 0.25 },
}
local firePitches = { 20, 15, 8 }

local function key(code) return "key:" .. tostring(code) end

local function run()
    screen.setCursorBlink(false)
    local canvas, width, height, columns, rows, g
    local mode, paused = "title", false
    local lastSound = {}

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
        lastSound = {}
        mode, paused = "playing", false
    end

    local function draw()
        local level = g and g.level or 1
        canvas:clear(level == 2 and "b" or "f")
        local t = g and g.time or os.clock()
        for i = 1, math.min(100, math.floor(width * height / 50)) do
            local x = 1 + (i * 47 + i * i * 7) % width
            local y = 7 + (i * 31 + math.floor(t * (3 + i % 4))) % (height - 7)
            local color = level == 2 and (i % 4 == 0 and "0" or "9")
                or (level == 3 and (i % 4 == 0 and "1" or "e")
                    or (i % 7 == 0 and "0" or (i % 3 == 0 and "b" or "8")))
            canvas:setPixel(x, y, color)
        end
        for i = 1, 5 do
            local x = 1 + (i * 29 + i * i * 3) % (width - 9)
            local y = 7 + (i * 23 + math.floor(t * (level + 2))) % (height - 7)
            scenery[level]:draw(canvas, x, y)
        end
        if g then
            for _, s in ipairs(g.shots) do
                shotSprites[s.weapon]:draw(canvas, s.x - 1, s.y - (s.weapon == 2 and 1 or 2))
            end
            for _, e in ipairs(g.enemies) do enemy:draw(canvas, e.x - 3, e.y - 3) end
            if g.boss then
                bosses[g.boss.kind]:draw(canvas, g.boss.x - (g.boss.w - 1) / 2, g.boss.y - (g.boss.h - 1) / 2)
            end
            for _, item in ipairs(g.pickups) do itemSprites[item.weapon or item.kind]:draw(canvas, item.x - 3, item.y - 3) end
            if g.player.invulnerable <= 0 or math.floor(g.time * 8) % 2 == 0 then
                ship:draw(canvas, g.player.x - 3, g.player.y - 4)
            end
            particles:draw(canvas)
            if g.satellite then satellite:draw(canvas, g.satellite.x - 2, g.satellite.y - 2) end
            for _, b in ipairs(g.bullets) do enemyShot:draw(canvas, b.x - 1, b.y - 2) end
        end
        canvas:render()
        if g then
            ui.text(screen, 1, 1, string.format("SCORE %06d  VIES %d  NIVEAU %d", g.score, g.lives, g.level), "0", "f")
            for i = 1, 3 do
                local status = (g.weapon == i and ">" or " ") .. i .. " " .. weaponLabels[i] .. " " .. g.power[i]
                ui.text(screen, 1 + (i - 1) * 9, 2, status, game.weaponColors[i], "f")
            end
            if g.boss then
                local barWidth = math.min(columns - #g.boss.name - 1, 24)
                local filled = math.max(0, math.ceil(barWidth * g.boss.hp / g.boss.maxHp))
                ui.text(screen, 1, 3, g.boss.name .. " "
                    .. string.rep("#", filled) .. string.rep("-", barWidth - filled), "e", "f")
            end
            ui.text(screen, 1, rows, string.format("VIT %d  MOD %s  P/ESC",
                g.speedLevel, g.satellite and "ON" or "--"), "8", "f")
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
            timer = os.startTimer(0.05)
            local now = os.clock()
            local dt = math.max(0, math.min(0.25, now - last))
            last = now
            if mode == "playing" and not paused then
                local movement = {
                    left = controls:isDown(key(keys.left)) or controls:isDown(key(keys.a)) or controls:isDown(key(keys.q)),
                    right = controls:isDown(key(keys.right)) or controls:isDown(key(keys.d)),
                    up = controls:isDown(key(keys.up)) or controls:isDown(key(keys.w)) or controls:isDown(key(keys.z)),
                    down = controls:isDown(key(keys.down)) or controls:isDown(key(keys.s)),
                }
                local remaining = dt
                while remaining > 0 do
                    local step = math.min(0.05, remaining)
                    g:update(step, movement)
                    remaining = math.max(0, remaining - step)
                end
                for _, explosion in ipairs(g.explosions) do
                    particles:emit(explosion.x, explosion.y, explosion.large and 30 or 10)
                end
                g.explosions = {}
                if speaker and type(speaker.playNote) == "function" then
                    for _, sound in ipairs(soundSpecs) do
                        if g.sounds[sound[1]] and g.time - (lastSound[sound[1]] or -math.huge) >= sound[5] then
                            local pitch = sound[1] == "fire" and firePitches[g.sounds.fire] or sound[4]
                            if speaker.playNote(sound[2], sound[3], pitch) then lastSound[sound[1]] = g.time end
                        end
                    end
                end
                g.sounds = {}
                particles:update(dt)
            end
            draw()
            controls:clearFrame()
        elseif name == "term_resize" then
            resize()
            draw()
        end
    end
end

local ok, err = pcall(function()
    if musicAvailable then
        parallel.waitForAny(run, function()
            audio.play(speaker, musicPath, {
                volume = 2, loop = true,
                yield = function()
                    os.queueEvent("battlesquadron_audio_yield")
                    os.pullEvent("battlesquadron_audio_yield")
                end,
            })
        end)
    else
        run()
    end
end)
local stopped, stopErr = true, nil
if musicAvailable then stopped, stopErr = pcall(audio.stop, speaker) end
local cleaned, cleanupErr = pcall(function()
    screen.setBackgroundColor(oldBackground)
    screen.setTextColor(oldText)
    screen.clear()
    screen.setCursorPos(oldX, oldY)
    screen.setCursorBlink(oldBlink)
end)
if not cleaned then error("Impossible de restaurer l'ecran : " .. tostring(cleanupErr), 0) end
if not stopped then error("Impossible d'arreter la musique : " .. tostring(stopErr), 0) end
if not ok and err ~= "Terminated" then error(err, 0) end
