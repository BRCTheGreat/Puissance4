local demo = assert(loadfile("MEGADEMO/megademo.lua"))
local realOS = os
local realPrint = print

local function simulate(options)
    options = options or {}
    local state = {
        time = 0, scale = 1, background = 32768, foreground = 1,
        x = 2, y = 3, blink = true, frames = 0, notes = {},
        scenes = {}, scrollPixels = false, timers = {}, nextTimer = 0,
        width = options.width or 39, height = options.height or 19,
    }
    local monitor = {}
    function monitor.isColor() return not options.monochrome end
    function monitor.getTextScale() return state.scale end
    function monitor.setTextScale(scale) state.scale = scale end
    function monitor.getSize() return state.width, state.height end
    function monitor.getBackgroundColor() return state.background end
    function monitor.setBackgroundColor(color) state.background = color end
    function monitor.getTextColor() return state.foreground end
    function monitor.setTextColor(color) state.foreground = color end
    function monitor.getCursorPos() return state.x, state.y end
    function monitor.setCursorPos(x, y) state.x, state.y = x, y end
    function monitor.getCursorBlink() return state.blink end
    function monitor.setCursorBlink(blink) state.blink = blink end
    function monitor.clear() state.cleared = true end
    function monitor.blit(text, foreground, background)
        if options.blitError then error("affichage interrompu", 0) end
        assert(#text == state.width and #foreground == state.width and #background == state.width)
        assert(not foreground:find("[^0-9a-f]") and not background:find("[^0-9a-f]"))
        if state.y == 1 then
            state.frames = state.frames + 1
            for _, scene in ipairs({ "VECTOR CUBE", "COSMIC GLOBE", "TECHNO TORUS" }) do
                if text:find(scene, 1, true) then state.scenes[scene] = true end
            end
        elseif state.y > state.height - 5 and background:find("[^f]") then
            state.scrollPixels = true
        end
    end
    local speaker = {
        playNote = function(instrument, volume, pitch)
            assert(volume >= 0 and volume <= 3 and pitch >= 0 and pitch <= 24)
            state.notes[instrument] = (state.notes[instrument] or 0) + 1
        end,
    }
    peripheral = {
        find = function(kind)
            if kind == "monitor" and not options.noMonitor then return monitor end
            if kind == "speaker" and not options.noSpeaker then return speaker end
        end,
        hasType = function(name, kind)
            return (name == "top" and kind == "monitor")
                or (name == "speaker_0" and kind == "speaker" and not options.noSpeaker)
        end,
        wrap = function(name)
            if name == "top" then return monitor end
            if name == "speaker_0" then return speaker end
        end,
    }
    os = {
        clock = function() return state.time end,
        startTimer = function(delay)
            state.nextTimer = state.nextTimer + 1
            state.timers[state.nextTimer] = state.time + delay
            return state.nextTimer
        end,
        pullEvent = function()
            local nextId, nextTime
            for id, time in pairs(state.timers) do
                if not nextTime or time < nextTime then nextId, nextTime = id, time end
            end
            assert(nextId)
            state.time = nextTime
            if options.resize and state.time >= 0.3 and not state.resized then
                state.resized = true
                state.width, state.height = options.resize[1], options.resize[2]
                return "monitor_resize", "top"
            end
            state.timers[nextId] = nil
            if state.time >= (options.duration or 0.5) then error("Terminated", 0) end
            return "timer", nextId
        end,
    }
    print = function() end
    local ok, err = pcall(demo, table.unpack(options.args or {}))
    os, print = realOS, realPrint
    return state, ok, err
end

local state, ok, err = simulate({ duration = 46, args = { "top", "speaker_0" } })
assert(ok, tostring(err))
assert(state.scenes["VECTOR CUBE"] and state.scenes["COSMIC GLOBE"] and state.scenes["TECHNO TORUS"])
assert(state.frames > 400 and state.scrollPixels)
for _, instrument in ipairs({ "basedrum", "snare", "hat", "bass", "bit" }) do
    assert(state.notes[instrument] and state.notes[instrument] > 1)
end
assert(state.scale == 1 and state.background == 32768 and state.foreground == 1)
assert(state.x == 2 and state.y == 3 and state.blink and state.cleared)

state, ok, err = simulate({ width = 25, height = 14, noSpeaker = true })
assert(ok, tostring(err))
assert(state.frames > 1 and next(state.notes) == nil and state.scrollPixels)

state, ok, err = simulate({ resize = { 24, 14 } })
assert(not ok and tostring(err):find("redimensionnement", 1, true))
assert(state.scale == 1 and state.cleared)

state, ok, err = simulate({ resize = { 25, 14 }, duration = 1 })
assert(ok, tostring(err))
assert(state.resized and state.frames > 3 and state.scale == 1)

state, ok, err = simulate({ width = 24 })
assert(not ok and tostring(err):find("trop petit", 1, true) and state.scale == 1)

state, ok, err = simulate({ blitError = true })
assert(not ok and tostring(err):find("affichage interrompu", 1, true))
assert(state.scale == 1 and state.cleared)

state, ok, err = simulate({ args = { "missing" } })
assert(not ok and tostring(err):find("introuvable", 1, true))
state, ok, err = simulate({ noMonitor = true })
assert(not ok and tostring(err):find("Moniteur introuvable", 1, true))
state, ok, err = simulate({ monochrome = true })
assert(not ok and tostring(err):find("couleur", 1, true))

print("Tous les tests MEGADEMO ont reussi.")
