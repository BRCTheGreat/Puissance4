local args = { ... }
if #args ~= 8 then
    error("Usage : puissance4 <ID colonne 1> ... <ID colonne 7> <ID reset>", 0)
end
local buttonIds = {}
for index, value in ipairs(args) do
    local id = tonumber(value)
    if not id or id < 0 or id % 1 ~= 0 or buttonIds[id] then
        error("Les huit ID doivent etre des entiers positifs ou nuls et distincts.", 0)
    end
    buttonIds[id] = index
end

local monitorSide = "top"
local modemSide = "back"
local protocol = "puissance4"

if peripheral.getType(monitorSide) ~= "monitor" then
    error("Moniteur introuvable sur la face " .. monitorSide, 0)
end
if peripheral.getType(modemSide) ~= "modem" then
    error("Modem introuvable sur la face " .. modemSide, 0)
end
if not peripheral.call(modemSide, "isWireless") then
    error("Un modem sans fil est necessaire sur la face " .. modemSide, 0)
end

local monitor = peripheral.wrap(monitorSide)
if not monitor.isColor() then
    error("Un moniteur avance couleur est necessaire.", 0)
end
monitor.setTextScale(0.5)
rednet.open(modemSide)

local board, player, moves, finished, status

local function reset()
    board = {}
    for row = 1, 6 do
        board[row] = {}
    end
    player = 1
    moves = 0
    finished = false
    status = "Joueur 1 : rouge"
end

local function draw()
    local width, height = monitor.getSize()
    if width < 14 or height < 14 then
        error("Moniteur trop petit : minimum 14 colonnes et 14 lignes.", 0)
    end

    monitor.setBackgroundColor(colors.blue)
    monitor.setTextColor(colors.white)
    monitor.clear()
    monitor.setCursorPos(1, 1)
    monitor.write(status:sub(1, width))

    for column = 1, 7 do
        local x1 = math.floor((column - 1) * width / 7) + 1
        local x2 = math.floor(column * width / 7)
        monitor.setCursorPos(math.floor((x1 + x2) / 2), 2)
        monitor.write(tostring(column))

        for row = 1, 6 do
            local y1 = 3 + math.floor((row - 1) * (height - 2) / 6)
            local y2 = 2 + math.floor(row * (height - 2) / 6)
            local piece = board[row][column]
            local color = piece == 1 and colors.red
                or piece == 2 and colors.yellow
                or colors.gray
            monitor.setBackgroundColor(color)
            for y = y1, y2 - 1 do
                monitor.setCursorPos(x1, y)
                monitor.write(string.rep(" ", x2 - x1))
            end
        end
        monitor.setBackgroundColor(colors.blue)
    end
end

local function hasWon(row, column)
    local directions = { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 1, -1 } }
    for _, direction in ipairs(directions) do
        local count = 1
        for _, sign in ipairs({ -1, 1 }) do
            local r = row + sign * direction[1]
            local c = column + sign * direction[2]
            while board[r] and board[r][c] == player do
                count = count + 1
                r = r + sign * direction[1]
                c = c + sign * direction[2]
            end
        end
        if count >= 4 then
            return true
        end
    end
    return false
end

local function play(column)
    if finished then
        return
    end

    local row = 6
    while row >= 1 and board[row][column] do
        row = row - 1
    end
    if row == 0 then
        status = "Colonne pleine ! Joueur " .. player
    else
        board[row][column] = player
        moves = moves + 1
        if hasWon(row, column) then
            finished = true
            status = "Victoire du joueur " .. player .. " !"
        elseif moves == 42 then
            finished = true
            status = "Match nul !"
        else
            player = player == 1 and 2 or 1
            status = player == 1 and "Joueur 1 : rouge" or "Joueur 2 : jaune"
        end
    end
    draw()
end

reset()
draw()
print("Puissance 4 : attente des huit boutons sans fil.")

while true do
    local event, a, b, c = os.pullEvent()
    if event == "rednet_message" and c == protocol and b == "press" then
        local action = buttonIds[a]
        if action == 8 then
            reset()
            draw()
        elseif action then
            play(action)
        end
    elseif event == "monitor_resize" and a == monitorSide then
        draw()
    end
end
