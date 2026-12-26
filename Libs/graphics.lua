local graphics = {}

local function checkColor(color)
    if type(color) ~= "string" or not color:match("^[0-9a-f]$") then
        error("La couleur doit etre un chiffre blit de 0 a 9 ou de a a f.", 3)
    end
end

local function coordinate(value)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        error("La coordonnee doit etre un nombre fini.", 3)
    end
    return math.floor(value + 0.5)
end

function graphics.new(target, background)
    if type(target) ~= "table" or type(target.getSize) ~= "function"
        or type(target.setCursorPos) ~= "function" or type(target.blit) ~= "function" then
        error("Un terminal ou moniteur avec getSize, setCursorPos et blit est requis.", 2)
    end
    if background == nil then background = "f" end
    checkColor(background)
    local columns, rows = target.getSize()
    if type(columns) ~= "number" or type(rows) ~= "number"
        or columns < 1 or rows < 1 or columns % 1 ~= 0 or rows % 1 ~= 0 then
        error("Dimensions de terminal invalides.", 2)
    end
    local width, height = columns * 2, rows * 3
    local pixels = {}
    local canvas = {}

    function canvas:getSize()
        return width, height
    end

    function canvas:clear(color)
        checkColor(color)
        for y = 1, height do
            local row = pixels[y] or {}
            for x = 1, width do row[x] = color end
            pixels[y] = row
        end
    end

    function canvas:setPixel(x, y, color)
        x, y = coordinate(x), coordinate(y)
        checkColor(color)
        if x >= 1 and x <= width and y >= 1 and y <= height then
            pixels[y][x] = color
        end
    end

    function canvas:getPixel(x, y)
        x, y = coordinate(x), coordinate(y)
        if x >= 1 and x <= width and y >= 1 and y <= height then
            return pixels[y][x]
        end
        return nil
    end

    function canvas:render()
        local currentColumns, currentRows = target.getSize()
        if currentColumns ~= columns or currentRows ~= rows then
            error("Le terminal a change de taille : recreez le canvas.", 2)
        end
        for cy = 1, rows do
            local chars, foreground, backgroundColors = {}, {}, {}
            for cx = 1, columns do
                local x, y = cx * 2 - 1, cy * 3 - 2
                local a, b, c, d, e, f = pixels[y][x], pixels[y][x + 1],
                    pixels[y + 1][x], pixels[y + 1][x + 1], pixels[y + 2][x], pixels[y + 2][x + 1]
                if a == b and a == c and a == d and a == e and a == f then
                    chars[cx], foreground[cx], backgroundColors[cx] = " ", a, a
                else
                    local samples = { a, b, c, d, e, f }
                    local counts, first, second = {}, a, nil
                    for i = 1, 6 do counts[samples[i]] = (counts[samples[i]] or 0) + 1 end
                    for i = 1, 6 do
                        local color = samples[i]
                        if counts[color] > counts[first] then first = color end
                    end
                    for i = 1, 6 do
                        local color = samples[i]
                        if color ~= first and (not second or counts[color] > counts[second]) then
                            second = color
                        end
                    end
                    local bits = 0
                    for i = 1, 5 do
                        if samples[i] == second then bits = bits + 2 ^ (i - 1) end
                    end
                    if samples[6] == second then
                        bits, first, second = 31 - bits, second, first
                    end
                    chars[cx] = string.char(128 + bits)
                    foreground[cx], backgroundColors[cx] = second, first
                end
            end
            target.setCursorPos(1, cy)
            target.blit(table.concat(chars), table.concat(foreground), table.concat(backgroundColors))
        end
    end

    canvas:clear(background)
    return canvas
end

return graphics
