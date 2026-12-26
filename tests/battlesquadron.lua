local game = assert(loadfile("BATTLESQUADRON/game.lua"))()
local g = game.new(78, 57)
assert(g.lives == 3 and g.weapon == 1 and g.power[1] == 1)
g:selectWeapon(2)
assert(g.weapon == 1)
local x = g.player.x
g:update(0.1, { left = true })
assert(g.player.x < x and #g.shots > 0)
g.player.x = 4
g:update(0.1, { left = true })
assert(g.player.x == 4)

g.pickups = { { x = g.player.x, y = g.player.y, w = 5, h = 5, kind = "weapon2" } }
g:update(0.01)
assert(g.unlocked[2] and g.weapon == 2)
g.pickups = { { x = g.player.x, y = g.player.y, w = 5, h = 5, kind = "weapon3" } }
g:update(0.01)
assert(g.unlocked[3] and g.weapon == 3)
for _ = 1, 4 do
    g.pickups = { { x = g.player.x, y = g.player.y, w = 5, h = 5, kind = "power" } }
    g:update(0.01)
end
assert(g.power[3] == 3 and g.power[1] == 1)
g.shots, g.fireTime = {}, 0
g:update(0.01)
assert(#g.shots == 3 and g.shots[1].damage == 14)
g:selectWeapon(1)
assert(g.weapon == 1 and g.power[1] == 1)

g = game.new(78, 57)
g.player.invulnerable = 0
g.bullets = {
    { x = g.player.x, y = g.player.y, vx = 0, vy = 0, w = 3, h = 3 },
    { x = g.player.x, y = g.player.y, vx = 0, vy = 0, w = 3, h = 3 },
}
g:update(0.01)
assert(g.lives == 2 and g.player.invulnerable > 0)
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
assert(#g.pickups == 1 and g.pickups[1].kind == "weapon2")

g = game.new(78, 57)
for level = 1, 3 do
    assert(g.level == level and g.phase == "wave1")
    g.phaseTime = 17.99
    g:update(0.02)
    assert(g.phase == "boss1" and g.boss and not g.boss.final)
    for _ = 1, 30 do g:update(0.1) end
    assert(#g.bullets > 0, "le boss doit tirer")
    g.boss.hp, g.fireTime = 1, 100
    g.shots = { { x = g.boss.x, y = g.boss.y, vx = 0, vy = 0, w = 2, h = 4, damage = 3 } }
    g:update(0)
    assert(g.phase == "wave2" and not g.boss)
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

local function simulate(options)
    options = options or {}
    local s = { time = 0, width = options.small and 25 or 51, height = 19, x = 2, y = 3, blink = true,
        background = 32768, text = 1, frames = 0, titles = {}, timer = 0 }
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
        if text:find("BATTLE SQUADRON", 1, true) then s.titles.title = true end
        if text:find("SCORE", 1, true) then s.titles.game = true end
        if text:find("PAUSE - P", 1, true) then s.titles.pause = true end
        if text:find("SANS HAUT-PARLEUR", 1, true) then s.titles.silent = true end
        if text:find("MUSIQUE ABSENTE", 1, true) then s.titles.missing = true end
    end
    local speaker = { stop = function() s.stopped = true end }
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
        startTimer = function() s.timer = s.timer + 1; return s.timer end,
        pullEvent = function(filter)
            if options.music or options.stream then return coroutine.yield(filter) end
            local ev = table.remove(events, 1)
            assert(ev, "boucle non terminee")
            if ev[1] == "term_resize" then s.width, s.height = 32, 18 end
            s.time = s.time + 0.05
            return table.unpack(ev)
        end,
    }
    package.loaded["Libs.audio"] = {
        play = function(device, path, config)
            local expected = options.music and "BATTLESQUADRON/music.dfpwm"
                or "https://raw.githubusercontent.com/BRCTheGreat/Puissance4/main/BATTLESQUADRON/music.dfpwm"
            assert(device == speaker and path == expected and config.loop)
            s.audio = true
            if options.audioError then error("erreur audio") end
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
    local ok, err = pcall(program)
    os, term, peripheral, fs, shell, keys, parallel, http =
        realOS, realTerm, realPeripheral, realFs, realShell, realKeys, realParallel, realHttp
    package.loaded["Libs.audio"] = previousAudio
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
    assert(s.cleared and s.x == 2 and s.y == 3 and s.blink and not s.monitorAccessed)
    return s
end

local silent = simulate()
assert(silent.titles.silent)
local missing = simulate({ speaker = true })
assert(missing.titles.missing)
local sound = simulate({ speaker = true, music = true, monitor = true })
assert(sound.audio and sound.stopped)
local stream = simulate({ speaker = true, stream = true })
assert(stream.audio and stream.stopped)
local localFirst = simulate({ speaker = true, music = true, stream = true })
assert(localFirst.audio)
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
