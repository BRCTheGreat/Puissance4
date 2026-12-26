local demo = assert(loadfile("DEMO/demo.lua"))
local install = assert(loadfile("DEMO/install.lua"))
local realOS = os
local realPrint = print

local function simulate(options)
    options = options or {}
    local state = {
        width = options.width or 26, height = 14, scale = 1, blink = true,
        x = 2, y = 3, background = 32768, text = 1, time = 0,
        frame = "", frames = {}, titles = {}, nextTimer = 0,
    }
    local screen = {}
    function screen.isColor() return not options.monochrome end
    function screen.getSize() return state.width, state.height end
    function screen.getTextScale() return state.scale end
    function screen.setTextScale(value) state.scale = value end
    function screen.getCursorPos() return state.x, state.y end
    function screen.setCursorPos(x, y) state.x, state.y = x, y end
    function screen.getCursorBlink() return state.blink end
    function screen.setCursorBlink(value) state.blink = value end
    function screen.getBackgroundColor() return state.background end
    function screen.setBackgroundColor(value) state.background = value end
    function screen.getTextColor() return state.text end
    function screen.setTextColor(value) state.text = value end
    function screen.clear() state.cleared = true end
    function screen.blit(text, foreground, background)
        if options.blitError then error("erreur de dessin", 0) end
        assert(#text == #foreground and #text == #background)
        if text:find("DEMO SPRITES", 1, true) then
            state.titles[#state.titles + 1] = text
        else
            assert(#text == state.width)
            state.frame = state.frame .. text .. foreground .. background
            if state.y == state.height then
                state.frames[#state.frames + 1] = state.frame
                state.frame = ""
            end
        end
    end
    peripheral = {
        find = function(kind)
            assert(kind == "monitor")
            if not options.terminal then return screen end
        end,
        hasType = function(name, kind) return name == "top" and kind == "monitor" end,
        wrap = function(name) assert(name == "top"); return screen end,
        getName = function(device) assert(device == screen); return "top" end,
    }
    term = { current = function() return screen end }
    keys = { q = 16 }
    local events = options.events or {
        { "timer", 1, 0.1 },
        { "monitor_resize", "other", 0.2 },
        { options.terminal and "term_resize" or "monitor_resize", "top", 0.3, 30 },
        { "timer", 2, 2.4 },
        { "key", 16, 2.4 },
    }
    os = {
        clock = function() return state.time end,
        startTimer = function(delay)
            assert(delay == 0.05)
            state.nextTimer = state.nextTimer + 1
            return state.nextTimer
        end,
        pullEvent = function()
            local event = assert(table.remove(events, 1), "evenements epuises")
            state.time = event[3] or state.time
            if event[4] then state.width = event[4] end
            if event[1] == "terminate" then error("Terminated", 0) end
            return event[1], event[2]
        end,
    }
    local ok, err = pcall(options.program or demo, options.arg)
    assert(state.scale == 1 and state.blink and state.x == 2 and state.y == 3)
    assert(state.background == 32768 and state.text == 1)
    if options.error then
        assert(not ok and tostring(err):find(options.error, 1, true), tostring(err))
    else
        assert(ok, tostring(err))
        assert(state.cleared)
    end
    return state
end

local state = simulate()
assert(#state.frames == 4 and state.frames[1] ~= state.frames[2])
assert(state.titles[#state.titles]:find("CONTACT", 1, true))
assert(state.frames[1]:find("[\128-\159]"))
state = simulate({ terminal = true })
assert(#state.frames == 4)
simulate({ events = { { "terminate" } } })
simulate({ width = 17, error = "trop petit" })
simulate({ blitError = true, error = "erreur de dessin" })
simulate({ arg = "missing", error = "Moniteur introuvable" })
simulate({ monochrome = true, error = "avance couleur" })

local function installDemo(options)
    options = options or {}
    local state = { files = {}, downloads = 0, directories = 0, launched = false }
    local destination = (options.cwd and options.cwd .. "/" or "") .. "DEMO"
    fs = {
        combine = function(first, second) return first .. "/" .. second end,
        exists = function(path) assert(path == destination); return options.exists end,
        makeDir = function(path) assert(path == destination .. "/Libs"); state.directories = state.directories + 1 end,
        open = function(path, mode)
            assert(mode == "w")
            return {
                write = function(contents) state.files[path] = contents end,
                close = function() end,
            }
        end,
    }
    http = {
        get = function(url)
            state.downloads = state.downloads + 1
            if options.downloadError and state.downloads == 2 then return nil, "HTTP 404" end
            local path = url:match("/main/(.+)$")
            assert(path)
            local file = assert(io.open(path, "rb"))
            local contents = file:read("*a")
            file:close()
            return { readAll = function() return contents end, close = function() end }
        end,
    }
    shell = {
        resolve = function(path) assert(path == "DEMO"); return destination end,
        run = function(path) assert(path == "DEMO/demo"); state.launched = true; return true end,
    }
    print = function() end
    local ok, err = pcall(install)
    print = realPrint
    if options.error then
        assert(not ok and tostring(err):find(options.error, 1, true), tostring(err))
    else
        assert(ok, tostring(err))
    end
    return state
end

state = installDemo()
assert(state.downloads == 9 and state.directories == 1 and state.launched)
local installedFiles = state.files
for _, path in ipairs({
    "DEMO/demo.lua",
    "DEMO/Libs/graphics.lua",
    "DEMO/Libs/sprites.lua",
    "DEMO/Libs/animation.lua",
    "DEMO/Libs/input.lua",
    "DEMO/Libs/ui.lua",
    "DEMO/Libs/audio.lua",
    "DEMO/Libs/assets.lua",
    "DEMO/Libs/effects.lua",
}) do
    assert(installedFiles[path] and #installedFiles[path] > 0, "Fichier non installe : " .. path)
end
local savedRequire, savedPath = require, package.path
local function testLayout(files)
    package.path = "?.lua;?/init.lua"
    require = function(name)
        local moduleName = name:gsub("%.", "/")
        for pattern in package.path:gmatch("[^;]+") do
            local path = ("/DEMO/" .. pattern:gsub("%?", moduleName))
                :gsub("/[^/]+/%.%./", "/"):gsub("^/", "")
            if files[path] then return assert((loadstring or load)(files[path], "@" .. path))() end
        end
        error("Module introuvable : " .. name)
    end
    local program = assert((loadstring or load)(files["DEMO/demo.lua"], "@DEMO/demo.lua"))
    local ok, result = pcall(simulate, { program = program })
    require, package.path = savedRequire, savedPath
    assert(ok, tostring(result))
    assert(#result.frames == 4)
end
testLayout(installedFiles)
testLayout({
    ["DEMO/demo.lua"] = installedFiles["DEMO/demo.lua"],
    ["Libs/graphics.lua"] = installedFiles["DEMO/Libs/graphics.lua"],
    ["Libs/sprites.lua"] = installedFiles["DEMO/Libs/sprites.lua"],
})
state = installDemo({ cwd = "games" })
assert(state.files["games/DEMO/demo.lua"] and state.files["games/DEMO/Libs/graphics.lua"])
assert(state.files["games/DEMO/Libs/sprites.lua"] and state.launched)
state = installDemo({ exists = true, error = "existe deja" })
assert(state.downloads == 0 and state.directories == 0)
state = installDemo({ downloadError = true, error = "HTTP 404" })
assert(state.directories == 0 and not state.launched)
os = realOS
print("Tests de la demo reussis.")
