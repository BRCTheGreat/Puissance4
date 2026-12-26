local effects = {}

local function finite(value, name, level)
    if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
        error(name .. " doit etre un nombre fini.", level or 3)
    end
end

local function color(value)
    if type(value) ~= "string" or not value:match("^[0-9a-f]$") then
        error("Chaque couleur doit etre un chiffre blit de 0 a 9 ou de a a f.", 3)
    end
end

function effects.emitter(options)
    if options == nil then options = {} end
    if type(options) ~= "table" then error("Les options de particules doivent etre une table.", 2) end
    local colors
    if options.colors == nil then
        local particleColor = options.color
        if particleColor == nil then particleColor = "e" end
        colors = { particleColor }
    else
        if type(options.colors) ~= "table" or #options.colors == 0 then
            error("colors doit etre une liste non vide de couleurs.", 2)
        end
        colors = {}
        for i = 1, #options.colors do colors[i] = options.colors[i] end
    end
    for i = 1, #colors do color(colors[i]) end

    local speed = options.speed
    if speed == nil then speed = 3 end
    local lifetime = options.lifetime
    if lifetime == nil then lifetime = 1 end
    local gravity = options.gravity
    if gravity == nil then gravity = 0 end
    local maxParticles = options.maxParticles
    if maxParticles == nil then maxParticles = 256 end
    finite(speed, "La vitesse", 2)
    finite(lifetime, "La duree de vie", 2)
    finite(gravity, "La gravite", 2)
    finite(maxParticles, "La limite de particules", 2)
    if speed < 0 or lifetime <= 0 or maxParticles < 1 or maxParticles % 1 ~= 0 then
        error("Vitesse positive ou nulle, duree positive et limite entiere positive requises.", 2)
    end

    local particles = {}
    local emitter = {}

    function emitter:emit(x, y, count)
        finite(x, "La colonne d'emission", 2)
        finite(y, "La ligne d'emission", 2)
        finite(count, "Le nombre de particules", 2)
        if count < 0 or count % 1 ~= 0 then error("Le nombre de particules doit etre un entier positif ou nul.", 2) end
        local amount = math.min(count, maxParticles - #particles)
        for _ = 1, amount do
            local angle = math.random() * math.pi * 2
            local particleSpeed = speed
            particles[#particles + 1] = {
                x = x,
                y = y,
                vx = math.cos(angle) * particleSpeed,
                vy = math.sin(angle) * particleSpeed,
                age = 0,
                color = colors[math.random(#colors)],
            }
        end
        return amount
    end

    function emitter:update(delta)
        finite(delta, "Le temps ecoule", 2)
        if delta < 0 then error("Le temps ecoule doit etre positif ou nul.", 2) end
        for i = #particles, 1, -1 do
            local particle = particles[i]
            particle.age = particle.age + delta
            if particle.age >= lifetime then
                table.remove(particles, i)
            else
                particle.x = particle.x + particle.vx * delta
                particle.y = particle.y + particle.vy * delta + gravity * delta * delta * 0.5
                particle.vy = particle.vy + gravity * delta
            end
        end
    end

    function emitter:draw(canvas)
        if type(canvas) ~= "table" or type(canvas.setPixel) ~= "function" then
            error("Un canvas avec setPixel est requis.", 2)
        end
        for i = 1, #particles do
            local particle = particles[i]
            canvas:setPixel(particle.x, particle.y, particle.color)
        end
    end

    function emitter:count()
        return #particles
    end

    function emitter:clear()
        particles = {}
    end

    return emitter
end

return effects
