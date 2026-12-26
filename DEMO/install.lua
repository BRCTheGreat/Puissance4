local destination = shell.resolve("DEMO")
if not http then error("L'API HTTP doit etre activee pour installer la demo.", 0) end
if fs.exists(destination) then
    error("Le repertoire DEMO existe deja ; aucun fichier n'a ete modifie.", 0)
end

local base = "https://raw.githubusercontent.com/BRCTheGreat/Puissance4/main/"
local files = {
    { source = "DEMO/demo.lua", target = fs.combine(destination, "demo.lua") },
    { source = "Libs/graphics.lua", target = fs.combine(destination, "Libs/graphics.lua") },
    { source = "Libs/sprites.lua", target = fs.combine(destination, "Libs/sprites.lua") },
    { source = "Libs/animation.lua", target = fs.combine(destination, "Libs/animation.lua") },
    { source = "Libs/input.lua", target = fs.combine(destination, "Libs/input.lua") },
    { source = "Libs/ui.lua", target = fs.combine(destination, "Libs/ui.lua") },
    { source = "Libs/audio.lua", target = fs.combine(destination, "Libs/audio.lua") },
    { source = "Libs/assets.lua", target = fs.combine(destination, "Libs/assets.lua") },
    { source = "Libs/effects.lua", target = fs.combine(destination, "Libs/effects.lua") },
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
    local handle, err = fs.open(file.target, "w")
    if not handle then error("Impossible d'ecrire " .. file.target .. " : " .. tostring(err), 0) end
    handle.write(file.contents)
    handle.close()
end
print("Demo installee dans DEMO. Maintenez Ctrl+T ou appuyez sur Q pour quitter.")
if not shell.run("DEMO/demo") then error("Impossible de lancer la demo.", 0) end
