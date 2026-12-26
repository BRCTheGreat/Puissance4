local game = assert(loadfile("BATTLESQUADRON/game.lua"))()
local g = game.new(78, 57)
assert(g.lives == 3 and g.weapon == 1 and g.power[1] == 1)
g:selectWeapon(2)
assert(g.weapon == 2)
local x = g.player.x
g:update(0.1, { left = true })
assert(g.player.x < x and #g.shots > 0)
g.player.x = 4
g:update(0.1, { left = true })
assert(g.player.x == 4)

for weapon = 1, 3 do
    g.pickups = { { x = g.player.x, y = g.player.y, w = 7, h = 7, weapon = weapon } }
    g:update(0.01)
    assert(g.power[weapon] == 2 and g.weapon == 2 and g.sounds.pickup)
end
for _ = 1, 3 do
    g.pickups = { { x = g.player.x, y = g.player.y, w = 7, h = 7, weapon = 3 } }
    g:update(0.01)
end
assert(g.power[3] == 3 and g.power[1] == 2 and g.power[2] == 2)
local expectedShots = { { 1, 2, 3 }, { 3, 5, 7 }, { 1, 2, 3 } }
for weapon = 1, 3 do
    g:selectWeapon(weapon)
    local oldDamage = 0
    for level = 1, 3 do
        g.power[weapon], g.shots = level, {}
        g:fire()
        assert(#g.shots == expectedShots[weapon][level])
        assert(g.sounds.fire == weapon)
        assert(g.shots[1].weapon == weapon and g.shots[1].damage >= oldDamage)
        if weapon == 1 then
            for _, shot in ipairs(g.shots) do assert(shot.vx == 0 and not shot.splash) end
        elseif weapon == 2 then
            assert(g.shots[1].vx < 0 and g.shots[#g.shots].vx > 0 and not g.shots[1].splash)
        else
            assert(g.shots[1].vx == 0 and g.shots[1].vy < 0 and not g.shots[1].splash)
        end
        oldDamage = g.shots[1].damage
    end
end
g:selectWeapon(1)
assert(g.weapon == 1)

g = game.new(78, 57)
g.player.invulnerable = 0
g.bullets = {
    { x = g.player.x, y = g.player.y, vx = 0, vy = 0, w = 3, h = 3 },
    { x = g.player.x, y = g.player.y, vx = 0, vy = 0, w = 3, h = 3 },
}
g:update(0.01)
assert(g.lives == 2 and g.player.invulnerable > 0)
assert(g.sounds.hit)
g:damagePlayer()
assert(g.lives == 2)
g.player.invulnerable = 0
g:damagePlayer()
g.player.invulnerable = 0
g:damagePlayer()
assert(g.state == "gameover" and g.lives == 0)

g = game.new(78, 57)
g.fireTime = 100
g.spawnTime = 100
g.kills = 3
g.enemies = { { x = 20, y = 20, origin = 20, age = 0, kind = 0, hp = 1, w = 7, h = 5, fireTime = 100 } }
g.shots = { { x = 20, y = 20, vx = 0, vy = 0, w = 2, h = 4, damage = 3 } }
g:update(0.01)
assert(g.kills == 4 and g.score == 100 and #g.enemies == 0)
assert(g.sounds.explosion)
assert(#g.pickups == 1 and g.pickups[1].weapon == 1)
g:drop(20, 20)
g:drop(20, 20)
g:drop(20, 20)
g:drop(20, 20)
g:drop(20, 20)
assert(g.pickups[2].weapon == 2 and g.pickups[3].weapon == 3)
assert(g.pickups[4].kind == "speed" and g.pickups[5].kind == "module" and g.pickups[6].weapon == 1)

g = game.new(200, 150)
g.fireTime, g.spawnTime = 100, 100
local startX = g.player.x
g:update(0.1, { right = true })
assert(math.abs(g.player.x - startX - 2.7) < 0.001)
for level = 2, 4 do
    g.pickups = { { x = g.player.x, y = g.player.y, w = 7, h = 7, kind = "speed" } }
    g:update(0)
    assert(g.speedLevel == math.min(level, 3) and g.sounds.pickup)
    if level == 2 then
        startX = g.player.x
        g:update(0.1, { right = true })
        assert(math.abs(g.player.x - startX - 3.3) < 0.001)
    end
end
startX = g.player.x
g:update(0.1, { right = true })
assert(math.abs(g.player.x - startX - 3.9) < 0.001)
local startY = g.player.y
startX = g.player.x
g:update(0.1, { right = true, up = true })
local dx, dy = g.player.x - startX, g.player.y - startY
assert(math.abs(math.sqrt(dx * dx + dy * dy) - 3.9) < 0.001)

g.pickups = { { x = g.player.x, y = g.player.y, w = 7, h = 7, kind = "module" } }
g:update(0)
assert(g.satellite and g.sounds.pickup)
local module = g.satellite
local moduleX, moduleY = module.x, module.y
g:update(0.2)
assert(module.x ~= moduleX or module.y ~= moduleY, "le satellite doit tourner")
g.pickups = { { x = g.player.x, y = g.player.y, w = 7, h = 7, kind = "module" } }
g:update(0)
assert(g.satellite == module, "un deuxieme bonus ne doit pas creer de satellite")
g.player.invulnerable = 0
g.bullets = { { x = module.x, y = module.y, vx = 0, vy = 0, w = 3, h = 3 } }
g:update(0)
assert(#g.bullets == 0 and g.lives == 3 and g.sounds.shield)
local futureTime = g.time + 0.05
local interceptX = g.player.x + math.cos(futureTime * 2.2) * 8
local interceptY = math.min(g.height - 5, g.player.y + math.sin(futureTime * 2.2) * 8)
g.bullets = { { x = interceptX, y = interceptY - 1, vx = 0, vy = 20, w = 3, h = 3 } }
g:update(0.05)
assert(#g.bullets == 0 and g.lives == 3, "le satellite doit intercepter les tirs en mouvement")
g.bullets = { { x = g.player.x, y = g.player.y, vx = 0, vy = 0, w = 3, h = 3 } }
g:update(0)
assert(g.lives == 2 and g.satellite == module and g.speedLevel == 3)
assert(math.abs(module.x - g.player.x) <= 8 and math.abs(module.y - g.player.y) <= 8)
g:resize(52, 48)
assert(module.x >= 3 and module.x <= 50 and module.y >= 12 and module.y <= 43)

g = game.new(78, 57)
g:selectWeapon(3)
g:fire()
g.fireTime, g.spawnTime = 100, 100
g.shots[1].x, g.shots[1].y, g.shots[1].vx, g.shots[1].vy = 20, 20, 0, 0
g.enemies = {
    { x = 20, y = 20, origin = 20, age = 0, kind = 0, hp = 10, w = 7, h = 5, fireTime = 100 },
    { x = 26, y = 20, origin = 26, age = 0, kind = 0, hp = 5, w = 7, h = 5, fireTime = 100 },
    { x = 45, y = 20, origin = 45, age = 0, kind = 0, hp = 5, w = 7, h = 5, fireTime = 100 },
}
g:update(0)
assert(g.kills == 1 and g.score == 100 and #g.enemies == 2 and g.enemies[1].x == 26)

g = game.new(100, 90)
g:selectWeapon(3)
g:fire()
g.fireTime, g.spawnTime = 100, 100
local missile = g.shots[1]
missile.x, missile.y = 25, 65
g.enemies = { { x = 65, y = 25, origin = 65, age = 0, kind = 0, hp = 100,
    w = 7, h = 5, fireTime = 100 } }
g:update(0.05)
assert(missile.vx > 0 and missile.vy < 0, "le missile doit virer vers l'ennemi")
assert(math.abs(math.sqrt(missile.vx ^ 2 + missile.vy ^ 2) - 38) < 0.001)
for _ = 1, 60 do
    if #g.shots == 0 then break end
    g:update(0.05)
end
assert(g.enemies[1].hp < 100, "le missile doit atteindre une cible en mouvement")

g = game.new(100, 90)
g:selectWeapon(3)
g:fire()
g.fireTime, g.spawnTime = 100, 100
missile = g.shots[1]
missile.x, missile.y = 50, 60
g:update(0.05)
assert(missile.vx == 0 and missile.vy == -38, "sans cible le missile continue tout droit")
g.enemies = { { x = 25, y = 20, origin = 25, age = 0, kind = 0, hp = 100,
    w = 7, h = 5, fireTime = 100 } }
g:update(0.05)
assert(missile.vx < 0)
g.enemies = {}
local vx, vy = missile.vx, missile.vy
g:update(0.05)
assert(missile.vx == vx and missile.vy == vy, "une cible disparue ne doit pas bloquer le missile")
g.enemies = { { x = 80, y = 20, origin = 80, age = 0, kind = 0, hp = 100,
    w = 7, h = 5, fireTime = 100 } }
for _ = 1, 6 do g:update(0.05) end
assert(missile.vx > vx, "le missile doit pouvoir changer de cible")

g = game.new(100, 90)
g:spawnBoss(false)
g.boss.age, g.boss.fireTime = 2, 100
g:selectWeapon(3)
g:fire()
g.fireTime = 100
missile = g.shots[1]
missile.x, missile.y = 15, 50
g:update(0.05)
assert(missile.vx > 0, "le missile doit aussi viser les boss")
for _ = 1, 80 do
    if #g.shots == 0 then break end
    g:update(0.05)
end
assert(g.boss.hp < g.boss.maxHp, "le missile doit pouvoir toucher un boss")
g:fire()
missile = g.shots[1]
missile.age, missile.x, missile.y, missile.vx, missile.vy = 4.5, 50, 60, 0, 0
g:update(0.05)
assert(#g.shots == 0, "les missiles ont une duree de vie limitee")

g = game.new(100, 90)
g:selectWeapon(3)
g:fire()
g.fireTime, g.spawnTime = 100, 100
missile = g.shots[1]
missile.x, missile.y = 50, 60
g.enemies = {
    { x = 25, y = 40, origin = 25, age = 0, kind = 0, hp = 100, w = 7, h = 5, fireTime = 100 },
    { x = 80, y = 15, origin = 80, age = 0, kind = 0, hp = 100, w = 7, h = 5, fireTime = 100 },
}
g:update(0.05)
assert(missile.vx < 0, "le missile doit privilegier la cible visible la plus proche")

local patterns, names = {}, {}
for level = 1, 3 do
    local middle
    for _, final in ipairs({ false, true }) do
        local bossGame = game.new(78, 57)
        bossGame.level = level
        bossGame:spawnBoss(final)
        local boss = bossGame.boss
        if final then
            assert(boss.w > middle.w and boss.h > middle.h and boss.maxHp >= middle.maxHp * 3)
        else
            middle = boss
        end
        assert(boss.kind == (level - 1) * 2 + (final and 2 or 1))
        assert(not names[boss.name] and bossGame.sounds.boss)
        names[boss.name] = true
        boss.age, boss.fireTime, bossGame.fireTime = 2, 0, 100
        bossGame:update(0.05)
        local pattern = {}
        for _, bullet in ipairs(bossGame.bullets) do
            pattern[#pattern + 1] = string.format("%.1f:%.1f", bullet.vx, bullet.vy)
            assert(bullet.vy > 0)
        end
        local signature = table.concat(pattern, ",")
        assert(#pattern >= 3 and not patterns[signature], "chaque boss doit avoir son propre tir")
        patterns[signature] = true
    end
end

local finalFight = game.new(52, 48)
finalFight.level = 3
finalFight:spawnBoss(true)
for _ = 1, 1600 do
    if finalFight.state == "victory" then break end
    local boss = finalFight.boss
    assert(boss.x - (boss.w - 1) / 2 >= 1 and boss.x + (boss.w - 1) / 2 <= finalFight.width)
    finalFight.player.x, finalFight.player.invulnerable = boss.x, 10
    finalFight.bullets = {}
    finalFight:update(0.05)
end
assert(finalFight.state == "victory", "le boss final doit rester battable avec le laser de base")

g = game.new(78, 57)
for level = 1, 3 do
    assert(g.level == level and g.phase == "wave1")
    g.phaseTime = 17.99
    g:update(0.02)
    assert(g.phase == "boss1" and g.boss and not g.boss.final)
    for _ = 1, 30 do g:update(0.1) end
    assert(#g.bullets > 0, "le boss doit tirer")
    local dropsBefore = g.drops
    g.boss.hp, g.fireTime = 1, 100
    g.shots = { { x = g.boss.x, y = g.boss.y, vx = 0, vy = 0, w = 2, h = 4, damage = 3 } }
    g:update(0)
    assert(g.phase == "wave2" and not g.boss)
    assert(g.sounds.bossDeath)
    local variant = (g.drops - 1) % 5 + 1
    local pickup = g.pickups[#g.pickups]
    assert(g.drops == dropsBefore + 1)
    assert((variant <= 3 and pickup.weapon == variant)
        or (variant == 4 and pickup.kind == "speed") or (variant == 5 and pickup.kind == "module"))
    g.phaseTime = 17.99
    g:update(0.02)
    assert(g.phase == "boss2" and g.boss.final)
    g.boss.hp, g.fireTime = 1, 100
    g.shots = { { x = g.boss.x, y = g.boss.y, vx = 0, vy = 0, w = 2, h = 4, damage = 3 } }
    g:update(0)
end
assert(g.state == "victory" and g.level == 3)
g:resize(52, 48)
assert(g.player.x <= 49 and g.player.y <= 43)

local program = assert(loadfile("BATTLESQUADRON/battlesquadron.lua"))
local realOS, realTerm, realPeripheral, realFs, realShell, realKeys, realParallel, realHttp =
    os, term, peripheral, fs, shell, keys, parallel, http
local previousAudio = package.loaded["Libs.audio"]
local previousGame = package.loaded["game"]
local previousEffects = package.loaded["Libs.effects"]

local function simulate(options)
    options = options or {}
    local s = { time = 0, width = options.small and 25 or 51, height = 19, x = 2, y = 3, blink = true,
        background = 32768, text = 1, frames = 0, titles = {}, timer = 0,
        timerFrames = {}, updates = {}, pickupColors = {}, hudColors = {}, notes = {} }
    local screen = {}
    function screen.isColor() return not options.monochrome end
    function screen.getSize() return s.width, s.height end
    function screen.getCursorPos() return s.x, s.y end
    function screen.setCursorPos(x, y) s.x, s.y = x, y end
    function screen.getCursorBlink() return s.blink end
    function screen.setCursorBlink(v) s.blink = v end
    function screen.getBackgroundColor() return s.background end
    function screen.setBackgroundColor(v) s.background = v end
    function screen.getTextColor() return s.text end
    function screen.setTextColor(v) s.text = v end
    function screen.clear() s.cleared = true end
    function screen.blit(text, fg, bg)
        assert(#text == #fg and #fg == #bg)
        if s.x == 1 and s.y == 1 and #text == s.width then s.frames = s.frames + 1 end
        if s.started and s.x == 1 and #text == s.width and not s.image then
            s.imageRows = s.imageRows or {}
            s.rawRows = s.rawRows or {}
            s.imageRows[s.y] = text .. fg .. bg
            s.rawRows[s.y] = { text, fg, bg }
            if s.y == s.height then s.image = table.concat(s.imageRows) end
        end
        if text:find("BATTLE SQUADRON", 1, true) then s.titles.title = true end
        if text:find("SCORE", 1, true) then s.titles.game = true end
        if text:find("PAUSE - P", 1, true) then s.titles.pause = true end
        if text:find("SANS HAUT-PARLEUR", 1, true) then s.titles.silent = true end
        if text:find("MUSIQUE ABSENTE", 1, true) then s.titles.missing = true end
        if text:find("SANS BRUITAGES", 1, true) then s.titles.noNotes = true end
        if s.y == 2 then
            for i, label in ipairs({ "LAS", "DIV", "MIS" }) do
                if text:find(label, 1, true) and fg:sub(1, 1) == game.weaponColors[i] then
                    s.hudColors[i] = true
                end
            end
        end
        if options.pickups and s.started and s.x == 1 and #text == s.width and s.y >= 5 and s.y <= 8 then
            local pickupColors = { game.weaponColors[1], game.weaponColors[2], game.weaponColors[3],
                game.bonusColors.speed, game.bonusColors.module }
            for i, x in ipairs({ 14, 30, 46, 62, 78 }) do
                for column = math.floor((x - 3) / 2), math.ceil((x + 3) / 2) do
                    if fg:sub(column, column) == pickupColors[i]
                        or bg:sub(column, column) == pickupColors[i] then
                        s.pickupColors[i] = true
                    end
                end
            end
        end
    end
    local speaker = { stop = function() s.stopped = true end }
    if not options.noNotes then
        speaker.playNote = function(instrument, volume, pitch)
            assert(type(instrument) == "string" and volume >= 0 and volume <= 3 and pitch >= 0 and pitch <= 24)
            s.notes[#s.notes + 1] = { instrument = instrument, duringMusic = s.audio }
            return not options.notesBusy
        end
    end
    term = { current = function() return screen end }
    peripheral = {
        find = function(kind)
            if kind == "monitor" then s.monitorAccessed = true; return options.monitor and {} end
            if kind == "speaker" and options.speaker then return speaker end
        end,
        getName = function() return "top" end,
    }
    fs = {
        getDir = function() return "BATTLESQUADRON" end,
        combine = function(a, b) return a .. "/" .. b end,
        exists = function(path) return options.music and path == "BATTLESQUADRON/music.dfpwm" end,
    }
    shell = { getRunningProgram = function() return "BATTLESQUADRON/battlesquadron.lua" end }
    http = options.stream and { get = function() end } or nil
    keys = { escape = 1, enter = 2, p = 3, one = 4, two = 5, three = 6,
        left = 7, right = 8, up = 9, down = 10, a = 11, q = 12, d = 13, w = 14, z = 15, s = 16 }
    local events = {
        { "key", keys.enter }, { "key_up", keys.enter }, { "timer", 1 },
        { "key", keys.p }, { "key_up", keys.p }, { "timer", 2 },
        { "key", keys.p }, { "key_up", keys.p }, { "key", keys.q },
        { "key_up", keys.q }, { "monitor_resize", "top" }, { "term_resize" },
        { "timer", 3 }, { "key", keys.escape },
    }
    os = {
        clock = function() return s.time end,
        queueEvent = function(name) table.insert(events, 1, { name }) end,
        startTimer = function()
            s.timer = s.timer + 1
            s.timerFrames[s.timer] = s.frames
            return s.timer
        end,
        pullEvent = function(filter)
            if options.music or options.stream then return coroutine.yield(filter) end
            local ev = table.remove(events, 1)
            assert(ev, "boucle non terminee")
            if ev[1] == "term_resize" then s.width, s.height = 32, 18 end
            s.time = s.time + ((options.slow and ev[1] == "timer" and ev[2] == 1) and 0.3 or 0.05)
            return table.unpack(ev)
        end,
    }
    package.loaded["Libs.audio"] = {
        play = function(device, path, config)
            local expected = options.music and "BATTLESQUADRON/music.dfpwm"
                or "https://raw.githubusercontent.com/BRCTheGreat/Puissance4/main/BATTLESQUADRON/music.dfpwm"
            assert(device == speaker and path == expected and config.loop and type(config.yield) == "function")
            s.audio = true
            if options.audioError then error("erreur audio") end
            if options.checkYield then config.yield(); s.audioYielded = true end
            while true do os.pullEvent("speaker_audio_empty") end
        end,
        stop = function(device) device.stop() end,
    }
    parallel = {
        waitForAny = function(...)
            local threads, filters = {}, {}
            for i, fn in ipairs({ ... }) do
                threads[i] = coroutine.create(fn)
                local ok, filter = coroutine.resume(threads[i])
                assert(ok, filter)
                filters[i] = filter
            end
            while #events > 0 do
                local ev = table.remove(events, 1)
                if ev[1] == "term_resize" then s.width, s.height = 32, 18 end
                s.time = s.time + 0.05
                for i, thread in ipairs(threads) do
                    if not filters[i] or filters[i] == ev[1] then
                        local ok, filter = coroutine.resume(thread, table.unpack(ev))
                        assert(ok, filter)
                        if coroutine.status(thread) == "dead" then return i end
                        filters[i] = filter
                    end
                end
            end
            error("boucle parallele non terminee")
        end,
    }
    if options.overlap then
        package.loaded["Libs.effects"] = {
            emitter = function()
                return {
                    clear = function() end,
                    emit = function() end,
                    update = function() end,
                    draw = function(_, canvas)
                        for y = options.enemyShot.y - 2, options.enemyShot.y + 2 do
                            for x = options.enemyShot.x - 1, options.enemyShot.x + 1 do
                                canvas:setPixel(x, y, "e")
                            end
                        end
                    end,
                }
            end,
        }
    end
    package.loaded["game"] = {
        weaponColors = game.weaponColors,
        bonusColors = game.bonusColors,
        new = function(...)
            local instance = game.new(...)
            s.started = true
            if options.level then
                instance.level = options.level
                instance.spawnTime, instance.fireTime = 100, 100
            end
            if options.bossFinal ~= nil then
                instance:spawnBoss(options.bossArt and options.bossArt % 2 == 0 or options.bossFinal)
                instance.boss.age = 2
                if options.bossArt then instance.boss.kind = options.bossArt end
            end
            if options.sounds then
                instance.sounds = { hit = true, bossDeath = true, boss = true,
                    pickup = true, explosion = true, shield = true }
            end
            if options.pickups then
                instance:drop(14, 18)
                instance:drop(30, 18)
                instance:drop(46, 18)
                instance:drop(62, 18)
                instance:drop(78, 18)
            end
            if options.satellite then
                instance.satellite = { x = 20, y = 30, w = 5, h = 5 }
            end
            if options.missile then
                instance:selectWeapon(3)
                instance:fire()
                instance.shots[1].x, instance.shots[1].y = 30, 30
                instance.shots[1].vx, instance.shots[1].vy = 0, 0
                instance.fireTime, instance.spawnTime = 100, 100
            end
            if options.enemyShot then
                instance.bullets = { {
                    x = options.enemyShot.x, y = options.enemyShot.y, vx = 0, vy = 0, w = 3, h = 3,
                } }
            end
            local update = instance.update
            instance.update = function(self, dt, movement)
                s.updates[#s.updates + 1] = dt
                update(self, dt, movement)
                if options.bossArt and self.boss then
                    self.boss.x, self.boss.y = self.width / 2, 15
                end
                if options.satellite and self.satellite then
                    self.satellite.x, self.satellite.y = 20, 30
                end
            end
            return instance
        end,
    }
    local ok, err = pcall(program)
    os, term, peripheral, fs, shell, keys, parallel, http =
        realOS, realTerm, realPeripheral, realFs, realShell, realKeys, realParallel, realHttp
    package.loaded["Libs.audio"] = previousAudio
    package.loaded["game"] = previousGame
    package.loaded["Libs.effects"] = previousEffects
    if options.monochrome then
        assert(not ok and tostring(err):find("ordinateur avance", 1, true))
        assert(not s.cleared and not s.monitorAccessed)
        return s
    end
    if options.small or options.audioError then
        assert(not ok and tostring(err):find(options.small and "trop petit" or "erreur audio", 1, true))
        assert(s.cleared and s.x == 2 and s.y == 3 and s.blink and not s.monitorAccessed)
        if options.audioError then assert(s.stopped) end
        return s
    end
    assert(ok, tostring(err))
    assert(s.frames >= 4 and s.titles.title and s.titles.game and s.titles.pause)
    assert(s.timerFrames[2] == s.timerFrames[1], "le prochain timer doit commencer avant le rendu")
    assert(s.cleared and s.x == 2 and s.y == 3 and s.blink and not s.monitorAccessed)
    return s
end

local silent = simulate()
assert(silent.titles.silent)
local missing = simulate({ speaker = true })
assert(missing.titles.missing)
local sound = simulate({ speaker = true, music = true, monitor = true })
assert(sound.audio and sound.stopped)
assert(#sound.notes > 0 and sound.notes[1].duringMusic)
local yieldingAudio = simulate({ speaker = true, music = true, checkYield = true })
assert(yieldingAudio.audioYielded and yieldingAudio.stopped)
local soundEvents = simulate({ speaker = true, music = true, sounds = true })
local instruments = {}
for _, note in ipairs(soundEvents.notes) do instruments[note.instrument] = true end
assert(instruments.snare and instruments.basedrum and instruments.bass
    and instruments.pling and instruments.bit and instruments.hat)
simulate({ speaker = true, music = true, notesBusy = true })
local noNotes = simulate({ speaker = true, music = true, noNotes = true })
assert(noNotes.titles.noNotes and noNotes.audio)
local stream = simulate({ speaker = true, stream = true })
assert(stream.audio and stream.stopped)
local localFirst = simulate({ speaker = true, music = true, stream = true })
assert(localFirst.audio)
local slow = simulate({ slow = true })
local total = 0
for _, dt in ipairs(slow.updates) do
    assert(dt <= 0.05)
    total = total + dt
end
assert(total >= 0.25, "le retard doit etre simule par petits pas")
local colors = simulate({ pickups = true })
for i = 1, 3 do
    assert(colors.pickupColors[i] and colors.hudColors[i], "couleur manquante pour l'arme " .. i)
end
assert(colors.pickupColors[4] and colors.pickupColors[5], "couleur des nouveaux bonus manquante")
local function displayed(scene, x, y)
    local cellX, cellY = math.ceil(x / 2), math.ceil(y / 3)
    local row = scene.rawRows[cellY]
    local code = row[1]:byte(cellX)
    local bit = ((y - 1) % 3) * 2 + (x - 1) % 2
    local on = code >= 128 and code <= 159 and bit < 5
        and math.floor((code - 128) / 2 ^ bit) % 2 == 1
    return row[on and 2 or 3]:sub(cellX, cellX)
end
local satelliteScene = simulate({ satellite = true })
local visibleSatellite = 0
for y = 28, 32 do
    for x = 18, 22 do
        if displayed(satelliteScene, x, y) == game.bonusColors.module then
            visibleSatellite = visibleSatellite + 1
        end
    end
end
assert(visibleSatellite >= 5, "le satellite doit etre visible")
local missileScene = simulate({ missile = true })
local visibleMissile = 0
for y = 28, 32 do
    for x = 29, 31 do
        if displayed(missileScene, x, y) == game.weaponColors[3] then
            visibleMissile = visibleMissile + 1
        end
    end
end
assert(visibleMissile >= 4, "le missile violet doit etre visible")
for level = 1, 3 do
    for dx = 0, 1 do
        for dy = 0, 2 do
            local x, y = 32 + dx, 24 + dy
            local scene = simulate({ level = level, enemyShot = { x = x, y = y }, overlap = true })
            local visible = 0
            for py = y - 2, y + 2 do
                for px = x - 1, x + 1 do
                    if displayed(scene, px, py) == "5" then visible = visible + 1 end
                end
            end
            assert(visible >= 4, "tir ennemi peu visible au niveau " .. level)
        end
    end
end
local scenes = {}
for level = 1, 3 do
    local scene = simulate({ level = level })
    assert(scene.image and not scenes[scene.image], "decor non distinct pour le niveau " .. level)
    scenes[scene.image] = true
end
local bossImages = {}
for kind = 1, 6 do
    local scene = simulate({ level = 1, bossFinal = false, bossArt = kind })
    assert(scene.image and not bossImages[scene.image], "boss non distinct : " .. kind)
    bossImages[scene.image] = true
end
local background = simulate({ level = 1 })
local middleImage = simulate({ level = 1, bossFinal = false, bossArt = 1 })
local finalImage = simulate({ level = 1, bossFinal = true, bossArt = 2 })
local function bossBounds(image)
    local left, right, top, bottom = 51, 0, 19, 0
    for y = 1, 19 do
        for x = 1, 51 do
            local changed = false
            for layer = 1, 3 do
                if image.rawRows[y][layer]:sub(x, x) ~= background.rawRows[y][layer]:sub(x, x) then
                    changed = true
                end
            end
            if changed then
                left, right = math.min(left, x), math.max(right, x)
                top, bottom = math.min(top, y), math.max(bottom, y)
            end
        end
    end
    return right - left + 1, bottom - top + 1
end
local middleWidth, middleHeight = bossBounds(middleImage)
local finalWidth, finalHeight = bossBounds(finalImage)
assert(finalWidth > middleWidth and finalHeight > middleHeight, "le boss final doit etre visiblement plus gros")
simulate({ small = true, monitor = true })
simulate({ speaker = true, music = true, audioError = true, monitor = true })
simulate({ monochrome = true, monitor = true })

local installer = assert(loadfile("BATTLESQUADRON/install.lua"))
local function testInstaller(options)
    options = options or {}
    local state = { downloads = {}, files = {}, closed = 0 }
    fs = {
        exists = function(path) assert(path == "BATTLESQUADRON"); return options.existing end,
        combine = function(a, b) return a .. "/" .. b end,
        makeDir = function(path) assert(path == "BATTLESQUADRON/Libs"); state.created = true end,
        open = function(path, mode)
            assert(mode == "w")
            return { write = function(contents) state.files[path] = contents end, close = function() end }
        end,
    }
    shell = {
        resolve = function(path) return path end,
        run = function(path, ...)
            assert(path == "BATTLESQUADRON/battlesquadron" and select("#", ...) == 0)
            state.ran = true
            return true
        end,
    }
    http = {
        get = function(url)
            state.downloads[#state.downloads + 1] = url
            if options.failure and #state.downloads == 3 then return nil, "HTTP 404" end
            return { readAll = function() return "contenu" end, close = function() state.closed = state.closed + 1 end }
        end,
    }
    local ok, err = pcall(installer)
    fs, shell, http = realFs, realShell, realHttp
    if options.existing then
        assert(not ok and tostring(err):find("existe deja", 1, true))
        assert(#state.downloads == 0 and not state.created)
    elseif options.failure then
        assert(not ok and tostring(err):find("HTTP 404", 1, true))
        assert(not state.created and state.closed == 2)
    else
        assert(ok, tostring(err))
        assert(#state.downloads == 9 and state.closed == 9 and state.created and state.ran)
        assert(state.files["BATTLESQUADRON/battlesquadron.lua"] == "contenu")
        assert(state.files["BATTLESQUADRON/Libs/audio.lua"] == "contenu")
    end
end
testInstaller({})
testInstaller({ existing = true })
testInstaller({ failure = true })
print("Tous les tests BATTLESQUADRON ont reussi.")
