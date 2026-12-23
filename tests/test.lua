local stop = "end of test"
local events, inputs, screen, sent
local cursorX, cursorY, background, width, height, wireless

colors = {
    blue = "blue",
    white = "white",
    red = "red",
    yellow = "yellow",
    gray = "gray",
}

local monitor = {}
function monitor.isColor() return true end
function monitor.setTextScale() end
function monitor.getSize() return width, height end
function monitor.setBackgroundColor(color) background = color end
function monitor.setTextColor() end
function monitor.setCursorPos(x, y) cursorX, cursorY = x, y end
function monitor.clear() screen = {} end
function monitor.write(text)
    screen[cursorY] = screen[cursorY] or {}
    for i = 1, #text do
        screen[cursorY][cursorX] = { text:sub(i, i), background }
        cursorX = cursorX + 1
    end
end

peripheral = {
    getType = function(side)
        if side == "top" then return "monitor" end
        if side == "back" then return "modem" end
    end,
    wrap = function() return monitor end,
    call = function(side, method)
        assert(side == "back" and method == "isWireless")
        return wireless
    end,
}
redstone = { getInput = function(side) return inputs[side] or false end }
rednet = {
    open = function() end,
    send = function(id, message, protocol)
        sent[#sent + 1] = { id, message, protocol }
        return true
    end,
}
os.pullEvent = function()
    local event = table.remove(events, 1)
    if not event then error(stop, 0) end
    return event()
end

local function setup()
    events, inputs, screen, sent = {}, {}, {}, {}
    width, height = 28, 20
    wireless = true
end

local function queue(fn)
    events[#events + 1] = fn
end

local function signal(side, active)
    queue(function()
        inputs[side] = active
        return "redstone"
    end)
end

local function play(column)
    queue(function() return "rednet_message", 100 + column, "press", "puissance4" end)
end

local function message(sender, action, protocol)
    queue(function() return "rednet_message", sender, action, protocol end)
end

local function status()
    local text = ""
    for x = 1, width do
        text = text .. (screen[1][x] and screen[1][x][1] or " ")
    end
    return text:gsub("%s+$", "")
end

local function cell(row, column)
    local x = math.floor((column - 1) * width / 7) + 1
    local y = 3 + math.floor((row - 1) * (height - 2) / 6)
    return screen[y][x][2]
end

local function check(fn)
    queue(function()
        fn()
        return "test"
    end)
end

local function run(file, ...)
    local ok, err = pcall(assert(loadfile(file)), ...)
    assert(not ok and err == stop, tostring(err))
end

local function runGame()
    run("puissance4.lua", "101", "102", "103", "104", "105", "106", "107", "108")
end

setup()
for _, column in ipairs({ 1, 2, 1, 2, 1, 2, 1 }) do play(column) end
check(function()
    assert(status() == "Victoire du joueur 1 !")
    assert(cell(6, 1) == colors.red and cell(3, 1) == colors.red)
    assert(cell(6, 2) == colors.yellow)
end)
play(3)
check(function() assert(cell(6, 3) == colors.gray) end)
message(109, "press", "puissance4")
message(108, "press", "wrong")
message(108, "reset", "puissance4")
check(function() assert(status() == "Victoire du joueur 1 !") end)
message(108, "press", "puissance4")
check(function()
    assert(status() == "Joueur 1 : rouge" and cell(6, 1) == colors.gray)
end)
for _, column in ipairs({ 1, 1, 2, 2, 3, 3, 4 }) do play(column) end
check(function() assert(status() == "Victoire du joueur 1 !") end)
message(108, "press", "puissance4")
for _, column in ipairs({ 1, 2, 2, 3, 7, 3, 3, 4, 7, 4, 6, 4, 4 }) do play(column) end
check(function() assert(status() == "Victoire du joueur 1 !") end)
message(108, "press", "puissance4")
for _, column in ipairs({ 7, 6, 6, 5, 1, 5, 5, 4, 1, 4, 2, 4, 4 }) do play(column) end
check(function() assert(status() == "Victoire du joueur 1 !") end)
message(108, "press", "puissance4")
for _, column in ipairs({ 1, 2, 1, 2, 3, 2, 3, 2 }) do play(column) end
check(function() assert(status() == "Victoire du joueur 2 !") end)
runGame()

setup()
for _ = 1, 7 do play(1) end
check(function() assert(status() == "Colonne pleine ! Joueur 1") end)
play(2)
check(function()
    assert(cell(6, 2) == colors.red and status() == "Joueur 2 : jaune")
end)
message(104, 4, "puissance4")
message(109, "press", "puissance4")
check(function() assert(cell(6, 4) == colors.gray and cell(6, 5) == colors.gray) end)
runGame()

setup()
local drawMoves = {
    7, 5, 6, 4, 4, 2, 3, 2, 3, 2, 7, 3, 1, 5, 5, 1, 4, 7, 7, 3, 6,
    6, 2, 6, 7, 2, 3, 4, 2, 3, 1, 6, 5, 1, 1, 7, 6, 1, 5, 5, 4, 4,
}
for _, column in ipairs(drawMoves) do play(column) end
check(function() assert(status() == "Match nul !") end)
runGame()

setup()
signal("left", true)
signal("left", true)
signal("left", false)
signal("left", true)
signal("right", true)
signal("front", true)
signal("bottom", true)
check(function()
    assert(#sent == 2)
    assert(sent[1][1] == 7 and sent[1][2] == "press" and sent[1][3] == "puissance4")
    assert(sent[2][2] == "press")
end)
run("boutons.lua", "7")

setup()
inputs.left = true
signal("left", true)
signal("left", false)
signal("left", true)
check(function() assert(#sent == 1) end)
run("boutons.lua", "7")

setup()
local game = assert(loadfile("puissance4.lua"))
local ok, err = pcall(game, "101", "102", "103", "104", "105", "106", "107", "107")
assert(not ok and tostring(err):find("distincts", 1, true))
ok, err = pcall(game, "101")
assert(not ok and tostring(err):find("Usage", 1, true))
wireless = false
ok, err = pcall(game, "101", "102", "103", "104", "105", "106", "107", "108")
assert(not ok and tostring(err):find("sans fil", 1, true))
ok, err = pcall(assert(loadfile("boutons.lua")), "7")
assert(not ok and tostring(err):find("sans fil", 1, true))
print("Tous les tests ont reussi.")
