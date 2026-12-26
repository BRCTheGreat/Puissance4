local sprites = {}

local function coordinate(value)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        error("La coordonnee doit etre un nombre fini.", 3)
    end
    return math.floor(value + 0.5)
end

function sprites.new(rows)
    if type(rows) ~= "table" or #rows == 0 or type(rows[1]) ~= "string" or #rows[1] == 0 then
        error("Un sprite doit contenir au moins une ligne non vide.", 2)
    end
    local width, height, image = #rows[1], #rows, {}
    for y = 1, height do
        local row = rows[y]
        if type(row) ~= "string" or #row ~= width or row:find("[^0-9a-f%.]") then
            error("Les lignes du sprite doivent avoir la meme largeur et contenir 0-9, a-f ou '.'.", 2)
        end
        for x = 1, width do
            local color = row:sub(x, x)
            if color ~= "." then
                local n = #image
                image[n + 1], image[n + 2], image[n + 3] = x - 1, y - 1, color
            end
        end
    end
    local sprite = {}

    function sprite:getSize()
        return width, height
    end

    function sprite:draw(canvas, x, y)
        if type(canvas) ~= "table" or type(canvas.setPixel) ~= "function" then
            error("Un canvas avec setPixel est requis.", 2)
        end
        x, y = coordinate(x), coordinate(y)
        for i = 1, #image, 3 do
            canvas:setPixel(x + image[i], y + image[i + 1], image[i + 2])
        end
    end

    function sprite:intersects(x, y, other, otherX, otherY)
        x, y, otherX, otherY = coordinate(x), coordinate(y), coordinate(otherX), coordinate(otherY)
        if type(other) ~= "table" or type(other.getSize) ~= "function" then
            error("Un autre sprite avec getSize est requis.", 2)
        end
        local otherWidth, otherHeight = other:getSize()
        return x < otherX + otherWidth and otherX < x + width
            and y < otherY + otherHeight and otherY < y + height
    end

    return sprite
end

function sprites.frame(frames, duration, elapsed)
    if type(frames) ~= "table" or #frames == 0 then
        error("L'animation doit contenir au moins une image.", 2)
    end
    if type(duration) ~= "number" or duration <= 0 or duration ~= duration or duration == math.huge then
        error("La duree d'une image doit etre un nombre fini positif.", 2)
    end
    if type(elapsed) ~= "number" or elapsed < 0 or elapsed ~= elapsed or elapsed == math.huge then
        error("Le temps ecoule doit etre un nombre fini positif ou nul.", 2)
    end
    local index = elapsed / duration
    if index == math.huge then error("Le temps ecoule est trop grand pour cette duree.", 2) end
    return frames[math.floor(index) % #frames + 1]
end

return sprites
