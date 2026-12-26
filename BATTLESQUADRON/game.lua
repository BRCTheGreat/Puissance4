local animation = require("Libs.animation")

local game = {}
game.weaponColors = { "3", "1", "a" }
game.bonusColors = { speed = "4", module = "6" }
local bossTypes = {
    { name = "SENTINEL", speed = 0.9, interval = 1.4 },
    { name = "DREADNOUGHT", speed = 0.7, interval = 1.25 },
    { name = "RAIDER", speed = 1.35, interval = 1.25 },
    { name = "MANTA", speed = 0.95, interval = 1.2 },
    { name = "BASTION", speed = 0.65, interval = 1.25 },
    { name = "OVERLORD", speed = 1.05, interval = 1.3 },
}
local clamp = function(n, low, high) return math.max(low, math.min(high, n)) end

local function hit(a, b)
    return math.abs(a.x - b.x) < (a.w + b.w) / 2
        and math.abs(a.y - b.y) < (a.h + b.h) / 2
end

local function positionSatellite(g)
    if not g.satellite then return end
    g.satellite.x = clamp(g.player.x + math.cos(g.time * 2.2) * 8, 3, g.width - 2)
    g.satellite.y = clamp(g.player.y + math.sin(g.time * 2.2) * 8, 12, g.height - 5)
end

local function guideMissile(g, shot, dt)
    local target, closest
    local boss = g.boss
    if boss and boss.y + boss.h / 2 >= 5 and boss.y - boss.h / 2 <= g.height then
        target = boss
        closest = (boss.x - shot.x) ^ 2 + (boss.y - shot.y) ^ 2
    end
    for _, enemy in ipairs(g.enemies) do
        if enemy.y + enemy.h / 2 >= 5 and enemy.y - enemy.h / 2 <= g.height then
            local dx, dy = enemy.x - shot.x, enemy.y - shot.y
            local distance = dx * dx + dy * dy
            if not closest or distance < closest then target, closest = enemy, distance end
        end
    end
    if not target or closest == 0 then return end
    local speed = math.sqrt(shot.vx * shot.vx + shot.vy * shot.vy)
    if speed == 0 then return end
    local vx, vy = shot.vx / speed, shot.vy / speed
    local distance = math.sqrt(closest)
    local dx, dy = (target.x - shot.x) / distance, (target.y - shot.y) / distance
    local angle = math.min(math.acos(clamp(vx * dx + vy * dy, -1, 1)), 4 * dt)
    if vx * dy - vy * dx < 0 then angle = -angle end
    local cosine, sine = math.cos(angle), math.sin(angle)
    shot.vx, shot.vy = (vx * cosine - vy * sine) * speed, (vx * sine + vy * cosine) * speed
end

function game.new(width, height)
    local g = {
        width = width, height = height, time = 0, level = 1, phase = "wave1",
        phaseTime = 0, spawnTime = 0, spawned = 0, kills = 0, score = 0, lives = 3,
        weapon = 1, power = { 1, 1, 1 }, speedLevel = 1, satellite = nil, drops = 0,
        shots = {}, enemies = {}, bullets = {}, pickups = {}, boss = nil,
        player = { x = width / 2, y = height - 10, w = 5, h = 5, invulnerable = 2 },
        fireTime = 0, state = "playing", explosions = {}, sounds = {},
    }

    function g:resize(w, h)
        self.width, self.height = w, h
        self.player.x = clamp(self.player.x, 4, w - 3)
        self.player.y = clamp(self.player.y, 10, h - 5)
        positionSatellite(self)
    end

    function g:selectWeapon(index)
        if self.power[index] then self.weapon = index end
    end

    function g:drop(x, y)
        self.drops = self.drops + 1
        local variant = (self.drops - 1) % 5 + 1
        local pickup = { x = x, y = y, w = 7, h = 7 }
        if variant <= 3 then pickup.weapon = variant
        else pickup.kind = variant == 4 and "speed" or "module" end
        self.pickups[#self.pickups + 1] = pickup
    end

    function g:explode(x, y, large)
        self.explosions[#self.explosions + 1] = { x = x, y = y, large = large }
    end

    function g:damagePlayer()
        if self.player.invulnerable > 0 then return end
        self.lives = self.lives - 1
        self.sounds.hit = true
        self:explode(self.player.x, self.player.y, true)
        self.player.invulnerable = 2.5
        self.player.x, self.player.y = self.width / 2, self.height - 10
        positionSatellite(self)
        if self.lives <= 0 then self.state = "gameover" end
    end

    function g:spawnBoss(final)
        local kind = (self.level - 1) * 2 + (final and 2 or 1)
        local spec = bossTypes[kind]
        local hp = final and (240 + self.level * 120) or (40 + self.level * 14)
        self.boss = {
            x = self.width / 2, y = 12, w = final and 33 or 21, h = final and 15 or 9,
            kind = kind, name = spec.name,
            hp = hp, maxHp = hp, age = 0, fireTime = 1, final = final,
            entrance = animation.tween(-8, 15, 2, "outCubic"),
        }
        self.sounds.boss = true
        self.enemies = {}
        self.phase = final and "boss2" or "boss1"
        self.phaseTime = 0
    end

    function g:bossDefeated()
        local boss = self.boss
        self.score = self.score + (boss.final and 3000 or 1500) * self.level
        self.sounds.bossDeath = true
        self:explode(boss.x, boss.y, true)
        self.boss, self.bullets = nil, {}
        self:drop(boss.x, boss.y)
        if boss.final then
            if self.level == 3 then
                self.state = "victory"
            else
                self.level = self.level + 1
                self.phase, self.phaseTime, self.spawnTime = "wave1", 0, 0
            end
        else
            self.phase, self.phaseTime, self.spawnTime = "wave2", 0, 0
        end
    end

    function g:fire()
        local p, power, weapon = self.player, self.power[self.weapon], self.weapon
        self.sounds.fire = weapon
        local function shot(offset, dx, speed, damage)
            self.shots[#self.shots + 1] = {
                x = p.x + offset, y = p.y - 4, w = weapon == 3 and 3 or 2, h = weapon == 3 and 5 or 4,
                vx = dx, vy = -speed, damage = damage, weapon = weapon, age = 0,
            }
        end
        if weapon == 1 then
            if power ~= 2 then shot(0, 0, 55, 2 + power) end
            if power >= 2 then
                shot(-3, 0, 55, 2 + power)
                shot(3, 0, 55, 2 + power)
            end
            self.fireTime = 0.12
        elseif weapon == 2 then
            for n = -power, power do shot(0, n * 14, 44, 2 + math.floor(power / 2)) end
            self.fireTime = 0.23
        else
            if power ~= 2 then shot(0, 0, 38, 8 + power * 2) end
            if power >= 2 then
                shot(-3, 0, 38, 8 + power * 2)
                shot(3, 0, 38, 8 + power * 2)
            end
            self.fireTime = 0.45
        end
    end

    function g:update(dt, controls)
        if self.state ~= "playing" then return end
        controls = controls or {}
        self.time, self.phaseTime = self.time + dt, self.phaseTime + dt
        local p = self.player
        p.invulnerable = math.max(0, p.invulnerable - dt)
        local dx = (controls.right and 1 or 0) - (controls.left and 1 or 0)
        local dy = (controls.down and 1 or 0) - (controls.up and 1 or 0)
        local diagonal = dx ~= 0 and dy ~= 0 and 0.7071 or 1
        local speed = 27 + (self.speedLevel - 1) * 6
        p.x = clamp(p.x + dx * speed * diagonal * dt, 4, self.width - 3)
        p.y = clamp(p.y + dy * speed * diagonal * dt, 10, self.height - 5)
        positionSatellite(self)
        self.fireTime = self.fireTime - dt
        if self.fireTime <= 0 then self:fire() end

        if self.phase == "wave1" or self.phase == "wave2" then
            self.spawnTime = self.spawnTime - dt
            if self.spawnTime <= 0 then
                self.spawned = self.spawned + 1
                local kind = self.spawned % 3
                self.enemies[#self.enemies + 1] = {
                    x = 7 + math.random() * (self.width - 14), y = 6, w = 7, h = 5,
                    origin = 0, age = 0, hp = 5 + self.level * 2,
                    kind = kind, fireTime = 1.2 + math.random(),
                }
                self.enemies[#self.enemies].origin = self.enemies[#self.enemies].x
                self.spawnTime = math.max(0.55, 1.2 - self.level * 0.13)
            end
            if self.phaseTime >= 18 then self:spawnBoss(self.phase == "wave2") end
        end

        local function enemyBullet(x, y, vx, vy)
            self.bullets[#self.bullets + 1] = { x = x, y = y, vx = vx, vy = vy, w = 3, h = 3 }
        end
        for i = #self.enemies, 1, -1 do
            local e = self.enemies[i]
            e.age = e.age + dt
            e.y = e.y + (9 + self.level * 2 + e.kind * 2) * dt
            e.x = clamp(e.origin + math.sin(e.age * 2 + e.kind) * (e.kind * 5), 4, self.width - 3)
            e.fireTime = e.fireTime - dt
            if e.fireTime <= 0 and e.y < self.height - 12 then
                enemyBullet(e.x, e.y + 3, (p.x - e.x) * 0.25, 18 + self.level * 2)
                e.fireTime = 2.3
            end
            if e.y > self.height + 5 then table.remove(self.enemies, i) end
        end
        if self.boss then
            local b = self.boss
            b.age, b.fireTime = b.age + dt, b.fireTime - dt
            b.y = b.entrance:at(b.age)
            b.x = self.width / 2 + math.sin(b.age * bossTypes[b.kind].speed) * (self.width / 2 - b.w / 2 - 3)
            if b.fireTime <= 0 and b.age >= 2 then
                local speed = 16 + self.level * 2
                local aimed = clamp((p.x - b.x) * 0.45, -20, 20)
                local muzzle = b.y + b.h / 2
                if b.kind == 1 then
                    for n = -1, 1 do enemyBullet(b.x, muzzle, n * 8, speed) end
                elseif b.kind == 2 then
                    for n = -2, 2 do enemyBullet(b.x, muzzle, n * 8, speed) end
                elseif b.kind == 3 then
                    for n = -1, 1 do enemyBullet(b.x, muzzle, aimed + n * 7, speed + 3) end
                elseif b.kind == 4 then
                    local sweep = math.sin(b.age * 2) * 12
                    for n = -2, 2 do enemyBullet(b.x, muzzle, sweep + n * 6, speed) end
                elseif b.kind == 5 then
                    for side = -1, 1, 2 do
                        for n = -1, 1 do enemyBullet(b.x + side * 8, muzzle, n * 7 + side * 3, speed) end
                    end
                else
                    for n = -3, 3 do enemyBullet(b.x, muzzle, n * 7, speed) end
                    enemyBullet(b.x - 6, muzzle, aimed - 4, speed + 5)
                    enemyBullet(b.x + 6, muzzle, aimed + 4, speed + 5)
                end
                b.fireTime = bossTypes[b.kind].interval
            end
        end
        for i = #self.shots, 1, -1 do
            local s = self.shots[i]
            if s.weapon == 3 then
                s.age = s.age + dt
                guideMissile(self, s, dt)
            end
            s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt
            local target, enemyIndex
            if self.boss and hit(s, self.boss) then target = self.boss end
            if not target then
                for j = #self.enemies, 1, -1 do
                    if hit(s, self.enemies[j]) then target, enemyIndex = self.enemies[j], j; break end
                end
            end
            if target then
                table.remove(self.shots, i)
                target.hp = target.hp - s.damage
                if target.hp <= 0 then
                    if enemyIndex then
                        self.score = self.score + 100 * self.level
                        self.kills = self.kills + 1
                        self.sounds.explosion = true
                        self:explode(target.x, target.y, false)
                        if self.kills % 4 == 0 then self:drop(target.x, target.y) end
                        table.remove(self.enemies, enemyIndex)
                    else
                        self:bossDefeated()
                    end
                end
            elseif s.y < 4 or s.y > self.height or s.x < 1 or s.x > self.width
                or (s.weapon == 3 and s.age >= 4.5) then
                table.remove(self.shots, i)
            end
        end
        for i = #self.bullets, 1, -1 do
            local b = self.bullets[i]
            b.x, b.y = b.x + b.vx * dt, b.y + b.vy * dt
            if self.satellite and hit(b, self.satellite) then
                table.remove(self.bullets, i)
                self:explode(self.satellite.x, self.satellite.y, false)
                self.sounds.shield = true
            elseif hit(b, p) then
                table.remove(self.bullets, i)
                self:damagePlayer()
            elseif b.y > self.height or b.x < 1 or b.x > self.width then
                table.remove(self.bullets, i)
            end
        end
        for _, e in ipairs(self.enemies) do
            if hit(e, p) then self:damagePlayer(); break end
        end
        if self.boss and hit(self.boss, p) then self:damagePlayer() end
        for i = #self.pickups, 1, -1 do
            local item = self.pickups[i]
            item.y = item.y + 8 * dt
            if hit(item, p) then
                if item.kind == "speed" then
                    self.speedLevel = math.min(3, self.speedLevel + 1)
                elseif item.kind == "module" then
                    if not self.satellite then self.satellite = { x = p.x, y = p.y, w = 5, h = 5 } end
                    positionSatellite(self)
                else
                    self.power[item.weapon] = math.min(3, self.power[item.weapon] + 1)
                end
                self.sounds.pickup = true
                table.remove(self.pickups, i)
            elseif item.y > self.height then
                table.remove(self.pickups, i)
            end
        end
    end

    return g
end

return game
