local demo = assert(loadfile("MEGADEMO/megademo.lua"))
local realOS, realPrint, realMath = os, print, math
local previousDecoder = package.loaded["cc.audio.dfpwm"]

local function simulate(options)
    options = options or {}
    local state = {
        time = 0, scale = 1, background = 32768, foreground = 1,
        x = 2, y = 3, blink = true, frames = 0,
        scenes = {}, timers = {}, nextTimer = 0, samples = {}, motion = {}, snapshots = {},
        openingMasks = {}, closingMasks = {}, laterMasks = {}, boundaryMasks = {},
        width = options.width or 39, height = options.height or 19,
        available = true, opened = 0, closed = 0, decoders = 0,
    }
    local sceneNames = {
        "INTRO", "PLASMA", "VECTOR CUBE", "STARFIGHTER 3D", "HYPER TUNNEL", "COSMIC GLOBE",
        "COPPER WAVES", "ROTOZOOM", "TECHNO TORUS", "SHADEBOBS", "GLENZ VECTORS",
        "FIRE", "PARTICLE BURST",
    }
    if options.freezeMotion then
        math = {}
        for key, value in pairs(realMath) do math[key] = value end
        math.sin, math.cos = function() return 0 end, function() return 1 end
    end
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
            state.sceneFrame = ""
            state.scenePixels = ""
            state.modelCells = 0
            for _, scene in ipairs(sceneNames) do
                if text:find(scene, 1, true) then state.scenes[scene] = true end
            end
            if text:find("MEGADEMO", 1, true) then state.visibleTitle = true end
        elseif state.y > state.height - 5 and background:find("[^f]") then
            state.scrollPixels = true
        end
        if options.checkScroll and state.y >= state.height - 4 and state.time >= 2.5 and state.time < 5 then
            if state.y == state.height - 4 then state.scrollRows = {} end
            for subY = 0, 2 do
                local row = ""
                for i = 1, #text do
                    local code = text:byte(i)
                    for subX = 0, 1 do
                        local bit = subY * 2 + subX
                        local on = code >= 128 and code <= 159 and bit < 5
                            and math.floor((code - 128) / 2 ^ bit) % 2 == 1
                        local color = on and foreground:sub(i, i) or background:sub(i, i)
                        row = row .. (color == "f" and "0" or "1")
                    end
                end
                state.scrollRows[#state.scrollRows + 1] = row
            end
            if state.y == state.height then
                local previous = state.previousScroll
                if previous and math.abs(state.time - previous.time - 0.05) < 0.0001 then
                    local match, visible = true, 0
                    for row = 1, #state.scrollRows do
                        local old, current = previous.rows[row], state.scrollRows[row]
                        if old:sub(2) ~= current:sub(1, -2) then match = false end
                        visible = visible + select(2, current:gsub("1", ""))
                    end
                    if match and visible > 10 then state.smoothScroll = true end
                end
                if not previous or state.time > previous.time then
                    state.previousScroll = { rows = state.scrollRows, time = state.time }
                end
            end
        end
        local scene = math.floor(state.time / 18) % #sceneNames + 1
        if options.sparse and state.y == 2 then
            local elapsed = state.time % 18
            local mask = background:gsub("[^f]", "1"):gsub("f", "0")
            if math.abs(elapsed - 0.5) < 0.001 then state.openingMasks[scene] = mask end
            if math.abs(elapsed - 1) < 0.001 then state.laterMasks[scene] = mask end
            if math.abs(elapsed - 17.5) < 0.001 then state.closingMasks[scene] = mask end
            if math.abs(elapsed) < 0.001 then state.boundaryMasks[scene] = mask end
        end
        local sceneBottom = sceneNames[scene] == "STARFIGHTER 3D" and state.height or state.height - 7
        if state.y >= 3 and state.y <= sceneBottom then
            state.sceneFrame = state.sceneFrame .. text .. foreground .. background
            for i = 1, #text do
                local code = text:byte(i)
                if code >= 129 and code <= 158 and foreground:sub(i, i) ~= background:sub(i, i) then
                    state.subpixels = true
                end
                if options.freezeMotion and scene == 3 then
                    for bit = 0, 5 do
                        local on = code >= 128 and code <= 159 and bit < 5
                            and math.floor((code - 128) / 2 ^ bit) % 2 == 1
                        state.scenePixels = state.scenePixels .. (on and foreground:sub(i, i) or background:sub(i, i))
                    end
                end
                if sceneNames[scene] == "STARFIGHTER 3D" then
                    local bg, fg = background:sub(i, i), foreground:sub(i, i)
                    if not bg:find("[f078]") or (code >= 128 and not fg:find("[f078]")) then
                        state.modelCells = state.modelCells + 1
                    end
                end
            end
            if state.y == sceneBottom then
                local elapsed = state.time % 18
                state.maxModelCells = math.max(state.maxModelCells or 0, state.modelCells)
                if elapsed >= 3 and elapsed < 4 and not state.snapshots[scene] then
                    state.snapshots[scene] = state.sceneFrame
                elseif elapsed >= 9 and elapsed < 10 and state.snapshots[scene]
                    and state.sceneFrame ~= state.snapshots[scene] then
                    state.motion[scene] = true
                end
                if options.freezeMotion and scene == 3 then
                    if elapsed >= 3 and elapsed < 3.2 and not state.firstColors then
                        state.firstColors = state.scenePixels
                    elseif elapsed >= 4.3 and elapsed < 4.5 and not state.secondColors then
                        state.secondColors = state.scenePixels
                    end
                end
            end
        end
        if state.time > 16.8 and state.time < 18 and background:find("f")
            and background:find("[^f]") then
            state.transition = true
        end
    end
    local speaker = {
        playAudio = function(samples, volume)
            assert(volume == 3)
            if not state.available then state.retries = (state.retries or 0) + 1; return false end
            state.available = false
            state.samples[#state.samples + 1] = samples
            state.audioTime = state.time + 0.3
            state.foreignTime = state.time + 0.1
            return true
        end,
        stop = function() state.stopped = true end,
    }
    if options.oldSpeaker then speaker.playAudio = nil end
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
        getName = function(device) assert(device == speaker); return "speaker_0" end,
    }
    local function source()
        state.opened = state.opened + 1
        local count = 0
        return {
            read = function(size)
                assert(size == 16 * 1024)
                count = count + 1
                if options.emptyMusic or count > 2 then return nil end
                return "chunk" .. count
            end,
            close = function() state.closed = state.closed + 1 end,
        }
    end
    fs = {
        exists = function(path) return options.localMusic and path == "MEGADEMO/music.dfpwm" end,
        open = function(path, mode)
            assert(path == "MEGADEMO/music.dfpwm" and mode == "rb")
            return source()
        end,
    }
    http = {
        get = function(url, headers, binary)
            assert(url:find("music.dfpwm", 1, true) and headers == nil and binary)
            state.httpCalls = (state.httpCalls or 0) + 1
            if options.httpError then return nil, "HTTP 404" end
            return source()
        end,
    }
    package.loaded["cc.audio.dfpwm"] = {
        make_decoder = function()
            state.decoders = state.decoders + 1
            local id = state.decoders
            return function(chunk) return { chunk = chunk, decoder = id } end
        end,
    }
    local function nextEvent()
        local nextId, nextTime
        for id, time in pairs(state.timers) do
            if not nextTime or time < nextTime then nextId, nextTime = id, time end
        end
        local event = "timer"
        if state.audioTime and (not nextTime or state.audioTime < nextTime) then
            event, nextTime = "speaker_audio_empty", state.audioTime
        end
        if state.foreignTime and (not nextTime or state.foreignTime < nextTime) then
            event, nextTime = "foreign", state.foreignTime
        end
        assert(nextTime)
        state.time = nextTime
        if state.time >= (options.duration or 0.8) then return "terminate" end
        if options.resize and state.time >= 0.3 and not state.resized then
            state.resized = true
            state.width, state.height = options.resize[1], options.resize[2]
            return "monitor_resize", "top"
        end
        if event == "speaker_audio_empty" then
            state.audioTime, state.available = nil, true
            return event, "speaker_0"
        elseif event == "foreign" then
            state.foreignTime = nil
            return "speaker_audio_empty", "other_speaker"
        end
        state.timers[nextId] = nil
        return "timer", nextId
    end
    local inParallel = false
    os = {
        clock = function() return state.time end,
        startTimer = function(delay)
            state.nextTimer = state.nextTimer + 1
            if options.sparse then delay = math.max(delay, 0.5) end
            state.timers[state.nextTimer] = state.time + delay
            return state.nextTimer
        end,
        pullEvent = function(filter)
            while true do
                local event
                if inParallel then event = { coroutine.yield(filter) } else event = { nextEvent() } end
                if event[1] == "terminate" then error("Terminated", 0) end
                if not filter or event[1] == filter then return table.unpack(event) end
            end
        end,
    }
    parallel = {
        waitForAny = function(...)
            inParallel = true
            local threads, filters = {}, {}
            for i, fn in ipairs({ ... }) do
                threads[i] = coroutine.create(fn)
                local ok, filter = coroutine.resume(threads[i])
                if not ok then error(filter, 0) end
                filters[i] = filter
            end
            while true do
                local event = { nextEvent() }
                for i, thread in ipairs(threads) do
                    if not filters[i] or filters[i] == event[1] or event[1] == "terminate" then
                        local ok, filter = coroutine.resume(thread, table.unpack(event))
                        if not ok then error(filter, 0) end
                        if coroutine.status(thread) == "dead" then return i end
                        filters[i] = filter
                    end
                end
            end
        end,
    }
    print = function() end
    local ok, err = pcall(demo, table.unpack(options.args or {}))
    os, print, math = realOS, realPrint, realMath
    package.loaded["cc.audio.dfpwm"] = previousDecoder
    return state, ok, err, sceneNames
end

local state, ok, err, scenes = simulate({ duration = 235, args = { "top", "speaker_0" }, sparse = true })
assert(ok, tostring(err))
for _, scene in ipairs(scenes) do assert(state.scenes[scene], scene) end
local masks = {}
for i = 1, #scenes do
    local opening, later = state.openingMasks[i], state.laterMasks[i]
    assert(opening and later and state.boundaryMasks[i] == string.rep("0", state.width))
    assert(state.closingMasks[i] == state.openingMasks[i % #scenes + 1], "transition non raccordee")
    for x = 1, state.width do
        assert(opening:sub(x, x) ~= "1" or later:sub(x, x) == "1", "transition non progressive")
    end
    if i <= 8 then masks[opening] = true end
end
local distinctMasks = 0
for _ in pairs(masks) do distinctMasks = distinctMasks + 1 end
assert(distinctMasks >= 6, "transitions insuffisamment variees")
assert(state.frames > 400 and state.scrollPixels and state.transition and state.maxModelCells > 50)
assert(state.subpixels)
for i, scene in ipairs(scenes) do assert(state.motion[i], "scene immobile : " .. scene) end
assert(state.httpCalls > 1 and state.decoders > 1 and state.retries > 1)
assert(state.samples[1].chunk == "chunk1" and state.samples[2].chunk == "chunk2")
assert(state.samples[3].chunk == "chunk1" and state.samples[3].decoder ~= state.samples[1].decoder)
assert(state.opened == state.closed and state.stopped)
assert(state.scale == 1 and state.background == 32768 and state.foreground == 1)
assert(state.x == 2 and state.y == 3 and state.blink and state.cleared)

state, ok, err = simulate({ width = 25, height = 14, noSpeaker = true, duration = 3 })
assert(ok, tostring(err))
assert(state.frames > 1 and state.scrollPixels and not state.httpCalls)

state, ok, err = simulate({ width = 25, height = 14, noSpeaker = true, duration = 235, sparse = true })
assert(ok, tostring(err))
assert(state.frames > 400 and state.transition and state.maxModelCells > 15)

state, ok, err = simulate({ noSpeaker = true, duration = 42, freezeMotion = true, checkScroll = true })
assert(ok, tostring(err))
assert(state.smoothScroll, "defilement non progressif au sous-pixel")
assert(state.firstColors and state.secondColors)
local colored, stable = 0, 0
for i = 1, #state.firstColors do
    local color = state.firstColors:sub(i, i)
    if not color:find("[f078]") then
        colored = colored + 1
        if color == state.secondColors:sub(i, i) then stable = stable + 1 end
    end
end
assert(colored > 20 and stable / colored > 0.85, "couleurs des vector balls instables")

state, ok, err = simulate({ localMusic = true, duration = 2 })
assert(ok, tostring(err))
assert(not state.httpCalls and state.opened == state.closed and state.opened > 1)

state, ok, err = simulate({ httpError = true })
assert(not ok and tostring(err):find("HTTP 404", 1, true))
assert(state.scale == 1 and state.cleared and state.stopped)
state, ok, err = simulate({ emptyMusic = true })
assert(not ok and tostring(err):find("vide", 1, true))
assert(state.opened == state.closed and state.stopped)

state, ok, err = simulate({ resize = { 24, 14 } })
assert(not ok and tostring(err):find("redimensionnement", 1, true))
assert(state.scale == 1 and state.cleared and state.opened == state.closed)
state, ok, err = simulate({ resize = { 25, 14 }, duration = 1 })
assert(ok, tostring(err))
assert(state.resized and state.frames > 3 and state.scale == 1)
state, ok, err = simulate({ width = 25, height = 14, resize = { 39, 19 }, duration = 2 })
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
state, ok, err = simulate({ oldSpeaker = true })
assert(not ok and tostring(err):find("playAudio", 1, true))

print("Tous les tests MEGADEMO ont reussi.")
