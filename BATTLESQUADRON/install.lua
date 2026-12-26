local args = { ... }
if #args > 1 then error("Usage : install [moniteur]", 0) end
if not http or not http.get then error("L'API HTTP doit etre activee pour installer le jeu.", 0) end
local destination = shell.resolve("BATTLESQUADRON")
if fs.exists(destination) then
    error("Le repertoire BATTLESQUADRON existe deja ; aucun fichier n'a ete modifie.", 0)
end

local base = "https://raw.githubusercontent.com/BRCTheGreat/Puissance4/main/"
local files = {
    { source = "BATTLESQUADRON/battlesquadron.lua", target = "battlesquadron.lua" },
    { source = "BATTLESQUADRON/game.lua", target = "game.lua" },
    { source = "Libs/graphics.lua", target = "Libs/graphics.lua" },
    { source = "Libs/sprites.lua", target = "Libs/sprites.lua" },
    { source = "Libs/animation.lua", target = "Libs/animation.lua" },
    { source = "Libs/input.lua", target = "Libs/input.lua" },
    { source = "Libs/ui.lua", target = "Libs/ui.lua" },
    { source = "Libs/audio.lua", target = "Libs/audio.lua" },
    { source = "Libs/effects.lua", target = "Libs/effects.lua" },
}

for _, file in ipairs(files) do
    local response, err, failedResponse = http.get(base .. file.source)
    if not response then
        if failedResponse then failedResponse.close() end
        error("Telechargement impossible : " .. file.source .. " : " .. tostring(err), 0)
    end
    file.contents = response.readAll()
    response.close()
    if not file.contents or #file.contents == 0 then
        error("Fichier telecharge vide : " .. file.source, 0)
    end
end

fs.makeDir(fs.combine(destination, "Libs"))
for _, file in ipairs(files) do
    local path = fs.combine(destination, file.target)
    local handle, err = fs.open(path, "w")
    if not handle then error("Impossible d'ecrire " .. path .. " : " .. tostring(err), 0) end
    handle.write(file.contents)
    handle.close()
end
print("Jeu installe dans BATTLESQUADRON. Echap pour quitter.")
if not shell.run(fs.combine(destination, "battlesquadron"), table.unpack(args)) then
    error("Impossible de lancer le jeu.", 0)
end
