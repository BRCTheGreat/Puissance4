local sprites = require("Libs.sprites")
local assets = {}
local cache = {}

function assets.sprite(path)
    if type(path) ~= "string" or #path == 0 then
        error("Le chemin du sprite doit etre une chaine non vide.", 2)
    end
    if cache[path] then return cache[path] end
    if type(fs) ~= "table" or type(fs.open) ~= "function" then
        error("L'API de fichiers est indisponible pour lire " .. path, 2)
    end
    local file, err = fs.open(path, "r")
    if not file then error("Impossible d'ouvrir " .. path .. " : " .. tostring(err), 2) end
    if type(file.readLine) ~= "function" or type(file.close) ~= "function" then
        if type(file.close) == "function" then file.close() end
        error("Le fichier ne fournit pas readLine et close : " .. path, 2)
    end

    local rows = {}
    local ok, readError = pcall(function()
        while true do
            local line = file.readLine()
            if line == nil then break end
            rows[#rows + 1] = line
        end
    end)
    local closeOk, closeError = pcall(function() file.close() end)
    if not ok then error(readError, 0) end
    if not closeOk then error(closeError, 0) end

    local sprite = sprites.new(rows)
    cache[path] = sprite
    return sprite
end

function assets.clear(path)
    if path == nil then
        cache = {}
    elseif type(path) == "string" and #path > 0 then
        cache[path] = nil
    else
        error("Le chemin a invalider doit etre une chaine non vide ou nil.", 2)
    end
end

return assets
