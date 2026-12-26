local ui = {}

local function integer(value, name, level)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge
        or value % 1 ~= 0 then
        error(name .. " doit etre un entier fini.", level or 3)
    end
end

local function color(value, name)
    if type(value) ~= "string" or not value:match("^[0-9a-f]$") then
        error(name .. " doit etre une couleur blit de 0 a 9 ou de a a f.", 3)
    end
end

local function defaultColor(value, default)
    if value == nil then return default end
    return value
end

local function targetSize(target)
    if type(target) ~= "table" or type(target.getSize) ~= "function"
        or type(target.setCursorPos) ~= "function" or type(target.blit) ~= "function" then
        error("Un terminal avec getSize, setCursorPos et blit est requis.", 3)
    end
    local width, height = target.getSize()
    integer(width, "La largeur du terminal", 3)
    integer(height, "La hauteur du terminal", 3)
    if width < 1 or height < 1 then error("Les dimensions du terminal doivent etre positives.", 3) end
    return width, height
end

function ui.text(target, x, y, value, foreground, background)
    integer(x, "La colonne", 2)
    integer(y, "La ligne", 2)
    if type(value) ~= "string" then error("Le texte doit etre une chaine.", 2) end
    foreground, background = defaultColor(foreground, "0"), defaultColor(background, "f")
    color(foreground, "Le texte")
    color(background, "Le fond")
    local width, height = targetSize(target)
    if y < 1 or y > height or #value == 0 then return end
    local first, last = math.max(1, 2 - x), math.min(#value, width - x + 1)
    if first > last then return end
    local text = value:sub(first, last)
    target.setCursorPos(x + first - 1, y)
    target.blit(text, string.rep(foreground, #text), string.rep(background, #text))
end

function ui.centerText(target, y, value, foreground, background)
    if type(value) ~= "string" then error("Le texte doit etre une chaine.", 2) end
    local width = targetSize(target)
    return ui.text(target, math.floor((width - #value) / 2) + 1, y, value, foreground, background)
end

function ui.panel(target, x, y, width, height, options)
    integer(x, "La colonne", 2)
    integer(y, "La ligne", 2)
    integer(width, "La largeur", 2)
    integer(height, "La hauteur", 2)
    if width < 2 or height < 2 then error("Un panneau doit mesurer au moins 2 par 2.", 2) end
    if options == nil then options = {} end
    if type(options) ~= "table" then error("Les options doivent etre une table.", 2) end
    local fg, bg = defaultColor(options.foreground, "0"), defaultColor(options.background, "f")
    local borderFg = defaultColor(options.borderForeground, fg)
    local borderBg = defaultColor(options.borderBackground, bg)
    color(fg, "Le texte")
    color(bg, "Le fond")
    color(borderFg, "La bordure")
    color(borderBg, "Le fond de bordure")

    for row = 0, height - 1 do
        local chars, textFg, textBg
        if row == 0 or row == height - 1 then
            chars = "+" .. string.rep("-", width - 2) .. "+"
            textFg, textBg = borderFg, borderBg
        else
            chars = "|" .. string.rep(" ", width - 2) .. "|"
            textFg, textBg = fg, bg
        end
        ui.text(target, x, y + row, chars, textFg, textBg)
    end

    if options.title ~= nil then
        if type(options.title) ~= "string" then error("Le titre doit etre une chaine.", 2) end
        ui.text(target, x + 1, y, options.title:sub(1, width - 2), borderFg, borderBg)
    end
    if options.message ~= nil then
        if type(options.message) ~= "string" then error("Le message doit etre une chaine.", 2) end
        ui.text(target, x + 1, y + math.floor((height - 1) / 2),
            options.message:sub(1, width - 2), fg, bg)
    end
    return { x = x, y = y, width = width, height = height }
end

function ui.button(target, x, y, width, label, options)
    integer(width, "La largeur", 2)
    if width < 4 then error("Un bouton doit mesurer au moins 4 colonnes.", 2) end
    if type(label) ~= "string" then error("Le libelle doit etre une chaine.", 2) end
    if options == nil then options = {} end
    if type(options) ~= "table" then error("Les options doivent etre une table.", 2) end
    local foreground = defaultColor(options.foreground, "0")
    local background = defaultColor(options.background, "f")
    local rect = ui.panel(target, x, y, width, 3, {
        foreground = foreground,
        background = background,
        borderForeground = defaultColor(options.borderForeground, "e"),
        borderBackground = defaultColor(options.borderBackground, background),
    })
    local text = " " .. label:sub(1, width - 4) .. " "
    local padded = text .. string.rep(" ", width - 2 - #text)
    ui.text(target, x + 1, y + 1, padded, foreground, background)
    return rect
end

function ui.contains(rect, x, y)
    if type(rect) ~= "table" or type(rect.x) ~= "number" or type(rect.y) ~= "number"
        or type(rect.width) ~= "number" or type(rect.height) ~= "number"
        or type(x) ~= "number" or type(y) ~= "number" then
        error("Un rectangle et des coordonnees numeriques sont requis.", 2)
    end
    integer(rect.x, "La colonne du rectangle", 2)
    integer(rect.y, "La ligne du rectangle", 2)
    integer(rect.width, "La largeur du rectangle", 2)
    integer(rect.height, "La hauteur du rectangle", 2)
    integer(x, "La colonne du pointeur", 2)
    integer(y, "La ligne du pointeur", 2)
    if rect.width < 1 or rect.height < 1 then error("Les dimensions du rectangle doivent etre positives.", 2) end
    return x >= rect.x and x < rect.x + rect.width
        and y >= rect.y and y < rect.y + rect.height
end

return ui
