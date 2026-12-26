local animation = require("Libs.animation")
local input = require("Libs.input")
local ui = require("Libs.ui")
local audio = require("Libs.audio")
local assets = require("Libs.assets")
local effects = require("Libs.effects")

local tween = animation.tween(2, 10, 4, "linear")
assert(tween:at(-1) == 2 and tween:at(2) == 6 and tween:at(5) == 10)
assert(not tween:done(3) and tween:done(4))
assert(animation.tween(0, 1, 2, "inQuad"):at(1) == 0.25)
assert(animation.tween(0, 1, 2, "outQuad"):at(1) == 0.75)
assert(animation.tween(0, 1, 2, "inOutQuad"):at(1) == 0.5)
assert(animation.tween(0, 1, 2, "inCubic"):at(1) == 0.125)
assert(animation.tween(0, 1, 2, "outCubic"):at(1) == 0.875)
assert(animation.tween(0, 1, 2, "smoothstep"):at(1) == 0.5)
assert(animation.tween(4, 8, 2, function(t) return t * 0.5 end):at(1) == 5)
assert(not pcall(function() animation.tween(0, 1, 0) end))
assert(not pcall(function() animation.tween(0 / 0, 1, 1) end))
assert(not pcall(function() animation.tween(0, 1, 1, "unknown") end))
assert(not pcall(function() tween:at(math.huge) end))
assert(not pcall(function() animation.tween(-1e308, 1e308, 2):at(1) end))

local controls = input.new()
controls:update("key", 17)
assert(controls:isDown("key:17") and controls:wasPressed("key:17"))
controls:update("key", 17)
assert(controls:wasPressed("key:17"))
controls:clearFrame()
assert(controls:isDown("key:17") and not controls:wasPressed("key:17"))
controls:update("key_up", 17)
assert(not controls:isDown("key:17") and controls:wasReleased("key:17"))
controls:update("mouse_click", 1, 4, 5)
assert(controls:isDown("mouse:1") and controls:wasPressed("mouse:1"))
local pointer = controls:getPointer()
assert(pointer.x == 4 and pointer.y == 5)
controls:update("mouse_drag", 1, 6, 7)
pointer = controls:getPointer()
assert(pointer.x == 6 and pointer.y == 7 and controls:isDown("mouse:1"))
controls:update("mouse_up", 1, 6, 7)
assert(not controls:isDown("mouse:1") and controls:wasReleased("mouse:1"))
controls:update("monitor_touch", "left", 8, 9)
assert(controls:wasPressed("touch"))
pointer = controls:getPointer()
assert(pointer.x == 8 and pointer.y == 9 and pointer.monitor == "left")
controls:update("char", "q")
controls:update("mouse_scroll", -1, 3, 4)
assert(controls:getCharacter() == "q" and controls:getScroll() == -1)
controls:clearFrame()
assert(controls:getCharacter() == nil and controls:getScroll() == nil)
assert(controls:wasPressed("touch") == false)
assert(not pcall(function() controls:update(nil) end))
assert(not pcall(function() controls:update("key") end))
assert(not pcall(function() controls:isDown(nil) end))

local columns, rows, cursorX, cursorY = 12, 7, 1, 1
local screen = {}
for y = 1, rows do
    screen[y] = {}
    for x = 1, columns do screen[y][x] = { " ", "0", "f" } end
end
local target = {
    getSize = function() return columns, rows end,
    setCursorPos = function(x, y) cursorX, cursorY = x, y end,
    blit = function(text, foreground, background)
        assert(#text == #foreground and #text == #background)
        for i = 1, #text do
            screen[cursorY][cursorX + i - 1] = {
                text:sub(i, i), foreground:sub(i, i), background:sub(i, i),
            }
        end
    end,
}
ui.text(target, 2, 1, "hello", "e", "f")
assert(screen[1][2][1] == "h" and screen[1][2][2] == "e")
ui.text(target, -1, 2, "ABCD")
assert(screen[2][1][1] == "C" and screen[2][2][1] == "D")
ui.centerText(target, 3, "x")
assert(screen[3][6][1] == "x")
local panel = ui.panel(target, 2, 2, 8, 5, { title = "MENU", message = "OK" })
assert(screen[2][2][1] == "+" and screen[2][3][1] == "M")
assert(screen[4][3][1] == "O")
assert(panel.x == 2 and panel.y == 2 and panel.width == 8 and panel.height == 5)
local button = ui.button(target, 3, 3, 6, "GO")
assert(screen[3][3][1] == "+" and screen[4][4][1] == " ")
assert(ui.contains(button, 3, 3) and ui.contains(button, 8, 5))
assert(not ui.contains(button, 9, 5) and not ui.contains(button, 4, 6))
ui.text(target, 2, 8, "outside")
assert(not pcall(function() ui.panel(target, 1, 1, 1, 1) end))
assert(not pcall(function() ui.button(target, 1, 1, 3, "x") end))
assert(not pcall(function() ui.text(target, 1, 1, "x", "z") end))
assert(not pcall(function() ui.panel(target, 1, 1, 4, 3, false) end))
assert(not pcall(function() ui.contains(button, 0 / 0, 1) end))

local previousAssetsFs = fs
local assetRows = { "e.", ".a" }
local assetOpened, assetClosed = 0, 0
fs = {
    open = function(path, mode)
        assert(path == "sprites/ship.txt" and mode == "r")
        assetOpened = assetOpened + 1
        local row = 0
        return {
            readLine = function()
                row = row + 1
                return assetRows[row]
            end,
            close = function() assetClosed = assetClosed + 1 end,
        }
    end,
}
local loadedSprite = assets.sprite("sprites/ship.txt")
assert(loadedSprite:getSize() == 2)
assert(assets.sprite("sprites/ship.txt") == loadedSprite)
assert(assetOpened == 1 and assetClosed == 1)
assets.clear("sprites/ship.txt")
assert(assets.sprite("sprites/ship.txt") ~= loadedSprite)
assets.clear()
assert(assets.sprite("sprites/ship.txt") ~= loadedSprite)
assert(assetOpened == 3 and assetClosed == 3)
assert(not pcall(function() assets.sprite("") end))
assetRows = { "bad!" }
assets.clear()
assert(not pcall(function() assets.sprite("sprites/ship.txt") end))
assert(assetOpened == 4 and assetClosed == 4)
assert(not pcall(function() assets.clear(false) end))
fs = previousAssetsFs

local previousRandom = math.random
math.random = function(limit)
    if limit then return limit end
    return 0
end
local emitter = effects.emitter({
    colors = { "e", "a" }, speed = 2, lifetime = 1, gravity = 2, maxParticles = 3,
})
assert(emitter:emit(2, 4, 5) == 3 and emitter:count() == 3)
local drawn = {}
emitter:update(0.5)
emitter:draw({ setPixel = function(_, x, y, color) drawn[#drawn + 1] = { x, y, color } end })
assert(#drawn == 3 and drawn[1][1] == 3 and drawn[1][2] == 4.25 and drawn[1][3] == "a")
emitter:update(0.5)
assert(emitter:count() == 0)
assert(emitter:emit(1, 1, 1) == 1)
emitter:clear()
assert(emitter:count() == 0)
assert(not pcall(function() emitter:emit(1, 1, -1) end))
assert(not pcall(function() emitter:update(-1) end))
assert(not pcall(function() effects.emitter({ color = "z" }) end))
math.random = previousRandom

local previousOs, previousFs, previousHttp, previousPeripheral = os, fs, http, peripheral
local previousDecoder = package.loaded["cc.audio.dfpwm"]
local opened, closed, decoded, submitted, stopped = 0, 0, 0, {}, 0
local reads, events, busy = 0, {}, true
local function source()
    opened = opened + 1
    reads = 0
    return {
        read = function(size)
            assert(size == 16 * 1024)
            reads = reads + 1
            if reads <= 2 then return "chunk" .. reads end
        end,
        close = function() closed = closed + 1 end,
    }
end
local speaker = {
    playAudio = function(samples, volume)
        assert(volume == 2)
        if busy then busy = false; return false end
        submitted[#submitted + 1] = samples
        return true
    end,
    stop = function() stopped = stopped + 1 end,
}
package.loaded["cc.audio.dfpwm"] = {
    make_decoder = function()
        return function(chunk)
            decoded = decoded + 1
            return { chunk = chunk }
        end
    end,
}
peripheral = { getName = function(device) assert(device == speaker); return "speaker_0" end }
os = {
    pullEvent = function(filter)
        assert(filter == "speaker_audio_empty")
        local event = assert(table.remove(events, 1), "evenements audio epuises")
        return event[1], event[2]
    end,
}
fs = { open = function(path, mode) assert(path == "music.dfpwm" and mode == "rb"); return source() end }
http = {
    get = function(url, headers, binary)
        assert(url == "https://example.test/music.dfpwm" and headers == nil and binary)
        return source()
    end,
}
events = {
    { "speaker_audio_empty", "speaker_other" },
    { "speaker_audio_empty", "speaker_0" },
    { "speaker_audio_empty", "speaker_0" },
}
audio.play(speaker, "music.dfpwm", { volume = 2 })
assert(opened == 1 and closed == 1 and decoded == 2 and #submitted == 2)
events = { { "speaker_audio_empty", "speaker_0" } }
audio.play(speaker, "https://example.test/music.dfpwm", { volume = 2 })
assert(opened == 2 and closed == 2 and #submitted == 4)
audio.stop(speaker)
assert(stopped == 1)
assert(not pcall(function() audio.play(speaker, "", {}) end))
assert(not pcall(function() audio.play(speaker, "music.dfpwm", { volume = 4 }) end))
assert(not pcall(function() audio.play(speaker, "music.dfpwm", false) end))
assert(not pcall(function() audio.play(speaker, "music.dfpwm", { yield = true }) end))

local failedClosed = 0
http.get = function()
    return nil, "HTTP 404", { close = function() failedClosed = failedClosed + 1 end }
end
assert(not pcall(function() audio.play(speaker, "https://example.test/missing") end))
assert(failedClosed == 1)
local emptyClosed = 0
fs.open = function()
    return { read = function() return nil end, close = function() emptyClosed = emptyClosed + 1 end }
end
assert(not pcall(function() audio.play(speaker, "empty.dfpwm") end))
assert(emptyClosed == 1 and stopped == 1)
local terminateClosed = 0
fs.open = function()
    return { read = function() return "chunk" end, close = function() terminateClosed = terminateClosed + 1 end }
end
busy = true
events = { { "terminate" } }
assert(not pcall(function() audio.play(speaker, "music.dfpwm", { volume = 2 }) end))
assert(terminateClosed == 1 and stopped == 1)
local loopOpened, loopClosed = 0, 0
fs.open = function()
    loopOpened = loopOpened + 1
    local readsForFile = 0
    return {
        read = function()
            readsForFile = readsForFile + 1
            if loopOpened == 1 and readsForFile == 1 then return "chunk" end
            if loopOpened > 1 then error("Terminated", 0) end
        end,
        close = function() loopClosed = loopClosed + 1 end,
    }
end
local loopOk, loopError = pcall(function() audio.play(speaker, "music.dfpwm", { loop = true, volume = 2 }) end)
assert(not loopOk and loopOpened == 2 and loopClosed == 2,
    tostring(loopOpened) .. "/" .. tostring(loopClosed) .. " " .. tostring(loopError))
assert(stopped == 2)

local data = string.rep("abc", 5461) .. "d"
local partSizes, yields, streamClosed, decoderCount = {}, 0, 0, 0
package.loaded["cc.audio.dfpwm"] = {
    make_decoder = function()
        decoderCount = decoderCount + 1
        return function(chunk)
            partSizes[#partSizes + 1] = #chunk
            local samples = {}
            for i = 1, #chunk do samples[i] = chunk:byte(i) end
            return samples
        end
    end,
}
fs.open = function()
    local read = false
    return {
        read = function(size)
            assert(size == 16 * 1024)
            if read then return nil end
            read = true
            return data
        end,
        close = function() streamClosed = streamClosed + 1 end,
    }
end
busy, submitted = false, {}
events = { { "speaker_audio_empty", "speaker_0" } }
local worker = coroutine.create(function()
    audio.play(speaker, "music.dfpwm", {
        volume = 2,
        yield = function()
            yields = yields + 1
            coroutine.yield("frame")
        end,
    })
end)
local frames = 0
while coroutine.status(worker) ~= "dead" do
    local ok, event = coroutine.resume(worker)
    assert(ok, tostring(event))
    if coroutine.status(worker) ~= "dead" then
        assert(event == "frame")
        frames = frames + 1
    end
end
assert(decoderCount == 1 and #partSizes == 16 and yields == 15 and frames == 15)
assert(#submitted == 1 and #submitted[1] == #data)
for i = 1, #data do assert(submitted[1][i] == data:byte(i)) end
assert(streamClosed == 1)
local interrupted = pcall(function()
    audio.play(speaker, "music.dfpwm", { volume = 2, yield = function() error("Terminated", 0) end })
end)
assert(not interrupted and streamClosed == 2)
os, fs, http, peripheral = previousOs, previousFs, previousHttp, previousPeripheral
package.loaded["cc.audio.dfpwm"] = previousDecoder

print("Tests des bibliotheques animation, input, ui, audio, assets et effects reussis.")
