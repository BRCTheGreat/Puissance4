local animation = {}

local function finite(value, name, level)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        error(name .. " doit etre un nombre fini.", level or 3)
    end
end

local easing = {
    linear = function(t) return t end,
    inQuad = function(t) return t * t end,
    outQuad = function(t) return t * (2 - t) end,
    inOutQuad = function(t)
        if t < 0.5 then return 2 * t * t end
        return -1 + (4 - 2 * t) * t
    end,
    inCubic = function(t) return t * t * t end,
    outCubic = function(t) return 1 - (1 - t) ^ 3 end,
    smoothstep = function(t) return t * t * (3 - 2 * t) end,
}

animation.easing = easing

function animation.tween(from, to, duration, curve)
    finite(from, "La valeur initiale", 2)
    finite(to, "La valeur finale", 2)
    finite(duration, "La duree", 2)
    if duration <= 0 then error("La duree doit etre positive.", 2) end
    if curve == nil then curve = easing.linear end
    if type(curve) == "string" then
        curve = easing[curve]
    end
    if type(curve) ~= "function" then error("Fonction d'easing inconnue.", 2) end

    local tween = {}
    function tween:at(seconds)
        finite(seconds, "Le temps ecoule", 2)
        if seconds <= 0 then return from end
        if seconds >= duration then return to end
        local progress = curve(seconds / duration)
        finite(progress, "La progression", 2)
        local value = from + (to - from) * progress
        finite(value, "La valeur interpolee", 2)
        return value
    end
    function tween:done(seconds)
        finite(seconds, "Le temps ecoule", 2)
        return seconds >= duration
    end
    return tween
end

return animation
