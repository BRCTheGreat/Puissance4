local args = { ... }
local mainId = tonumber(args[1])
if #args ~= 1 or not mainId or mainId < 0 or mainId % 1 ~= 0 then
    error("Usage : boutons <ID ordinateur principal>", 0)
end

local modemSide = "back"
local buttonSide = "left"

if peripheral.getType(modemSide) ~= "modem" then
    error("Modem introuvable sur la face " .. modemSide, 0)
end
if not peripheral.call(modemSide, "isWireless") then
    error("Un modem sans fil est necessaire sur la face " .. modemSide, 0)
end
rednet.open(modemSide)

local pressed = redstone.getInput(buttonSide)

print("Bouton sans fil : ordinateur principal " .. mainId)
while true do
    os.pullEvent("redstone")
    local active = redstone.getInput(buttonSide)
    if active and not pressed then
        if not rednet.send(mainId, "press", "puissance4") then
            error("Envoi impossible : modem rednet ferme.", 0)
        end
    end
    pressed = active
end
