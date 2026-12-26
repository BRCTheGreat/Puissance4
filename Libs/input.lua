local input = {}

local function number(value, name, level)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        error(name .. " doit etre un nombre fini.", level or 3)
    end
end

local function checkControl(value, name)
    if type(value) ~= "string" then error(name .. " doit etre une chaine.", 3) end
end

function input.new()
    local down, pressed, released = {}, {}, {}
    local state = { pointer = nil, character = nil, scroll = nil }
    local controller = {}

    function controller:update(event, ...)
        if type(event) ~= "string" then error("Le nom de l'evenement doit etre une chaine.", 2) end
        local args = { ... }
        if event == "key" then
            number(args[1], "Le code de touche", 2)
            local control = "key:" .. tostring(args[1])
            if not down[control] then pressed[control] = true end
            down[control] = true
        elseif event == "key_up" then
            number(args[1], "Le code de touche", 2)
            local control = "key:" .. tostring(args[1])
            if down[control] then released[control] = true end
            down[control] = nil
        elseif event == "mouse_click" then
            number(args[1], "Le bouton souris", 2)
            number(args[2], "La colonne du pointeur", 2)
            number(args[3], "La ligne du pointeur", 2)
            local control = "mouse:" .. tostring(args[1])
            state.pointer = { x = args[2], y = args[3] }
            if not down[control] then pressed[control] = true end
            down[control] = true
        elseif event == "mouse_up" then
            number(args[1], "Le bouton souris", 2)
            number(args[2], "La colonne du pointeur", 2)
            number(args[3], "La ligne du pointeur", 2)
            local control = "mouse:" .. tostring(args[1])
            state.pointer = { x = args[2], y = args[3] }
            if down[control] then released[control] = true end
            down[control] = nil
        elseif event == "monitor_touch" then
            if type(args[1]) ~= "string" then error("Le nom du moniteur doit etre une chaine.", 2) end
            number(args[2], "La colonne du pointeur", 2)
            number(args[3], "La ligne du pointeur", 2)
            state.pointer = { x = args[2], y = args[3], monitor = args[1] }
            pressed.touch = true
        elseif event == "mouse_drag" or event == "mouse_scroll" then
            if event == "mouse_drag" then
                number(args[1], "Le bouton souris", 2)
                number(args[2], "La colonne du pointeur", 2)
                number(args[3], "La ligne du pointeur", 2)
                state.pointer = { x = args[2], y = args[3] }
            else
                number(args[1], "Le sens de defilement", 2)
                number(args[2], "La colonne du pointeur", 2)
                number(args[3], "La ligne du pointeur", 2)
                state.scroll = args[1]
                state.pointer = { x = args[2], y = args[3] }
            end
        elseif event == "char" then
            if type(args[1]) ~= "string" then error("Le caractere doit etre une chaine.", 2) end
            state.character = args[1]
        end
    end

    function controller:isDown(control)
        checkControl(control, "Le controle")
        return not not down[control]
    end

    function controller:wasPressed(control)
        checkControl(control, "Le controle")
        return not not pressed[control]
    end

    function controller:wasReleased(control)
        checkControl(control, "Le controle")
        return not not released[control]
    end

    function controller:getPointer()
        return state.pointer
    end

    function controller:getCharacter()
        return state.character
    end

    function controller:getScroll()
        return state.scroll
    end

    function controller:clearFrame()
        pressed, released = {}, {}
        state.character, state.scroll = nil, nil
    end

    return controller
end

return input
