local animation = require("Libs.animation")

local game = {}
local weapons = { "LASER", "SPREAD", "PLASMA" }
local clamp = function(n, low, high) return math.max(low, math.min(high, n)) end

local function hit(a, b)
    return math.abs(a.x - b.x) < (a.w + b.w) / 2
        and math.abs(a.y - b.y) < (a.h + b.h) / 2
end

function game.new(width, height)
    local g = {
        width = width, height = height, time = 0, level = 1, phase = "wave1",
        phaseTime = 0, spawnTime = 0, spawned = 0, kills = 0, score = 0, lives = 3,
        weapon = 1, power = { 1, 1, 1 }, unlocked = { true, false, false },
        shots = {}, enemies = {}, bullets = {}, pickups = {}, boss = nil,
        player = { x = width / 2, y = height - 10, w = 5, h = 5, invulnerable = 2 },
        fireTime = 0, state = "playing", explosions = {},
    }

    function g:resize(w, h)
        self.width, self.height = w, h
        self.player.x = clamp(self.player.x, 4, w - 3)
        self.player.y = clamp(self.player.y, 10, h - 5)
    end

    function g:selectWeapon(index)
        if self.unlocked[index] then self.weapon = index end
    end

    function g:explode(x, y, large)
        self.explosions[#self.explosions + 1] = { x = x, y = y, large = large }
    end

    function g:damagePlayer()
        if self.player.invulnerable > 0 then return end
        self.lives = self.lives - 1
        self:explode(self.player.x, self.player.y, true)
        self.player.invulnerable = 2.5
        self.player.x, self.player.y = self.width / 2, self.height - 10
        if self.lives <= 0 then self.state = "gameover" end
    end

    function g:spawnBoss(final)
        local hp = (final and 75 or 40) + self.level * (final and 28 or 14)
        self.boss = {
            x = self.width / 2, y = 12, w = final and 21 or 17, h = 9,
            hp = hp, maxHp = hp, age = 0, fireTime = 1, final = final,
            entrance = animation.tween(-8, 15, 2, "outCubic"),
        }
        self.enemies = {}
        self.phase = final and "boss2" or "boss1"
        self.phaseTime = 0
    end

    function g:bossDefeated()
        local boss = self.boss
        self.score = self.score + (boss.final and 3000 or 1500) * self.level
        self:explode(boss.x, boss.y, true)
        self.boss, self.bullets = nil, {}
        self.pickups[#self.pickups + 1] = { x = boss.x, y = boss.y, w = 5, h = 5, kind = "power" }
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
        local function shot(dx, damage, color)
            self.shots[#self.shots + 1] = {
                x = p.x, y = p.y - 4, w = 2, h = 4,
                vx = dx, vy = -52, damage = damage, color = color,
            }
        end
        if weapon == 1 then
            shot(0, 2 + power, "3")
            if power >= 2 then shot(-5, 2, "3"); shot(5, 2, "3") end
        elseif weapon == 2 then
            shot(0, 2 + power, "1")
            shot(-10 - power * 3, 2, "1"); shot(10 + power * 3, 2, "1")
            if power == 3 then shot(-25, 2, "1"); shot(25, 2, "1") end
        else
            shot(0, 5 + power * 3, "d")
            if power == 3 then shot(-9, 4, "d"); shot(9, 4, "d") end
        end
        self.fireTime = weapon == 3 and 0.32 or 0.19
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
        p.x = clamp(p.x + dx * 27 * diagonal * dt, 4, self.width - 3)
        p.y = clamp(p.y + dy * 27 * diagonal * dt, 10, self.height - 5)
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
            b.x = self.width / 2 + math.sin(b.age * (b.final and 0.8 or 1.1)) * (self.width / 2 - b.w / 2 - 3)
            if b.fireTime <= 0 and b.age >= 2 then
                local speed = 16 + self.level * 2
                for n = -2, 2 do enemyBullet(b.x, b.y + 4, n * (b.final and 8 or 6), speed) end
                if b.final then enemyBullet(b.x, b.y + 4, (p.x - b.x) * 0.5, speed + 5) end
                b.fireTime = b.final and 1.15 or 1.6
            end
        end
        for i = #self.shots, 1, -1 do
            local s = self.shots[i]
            s.x, s.y = s.x + s.vx * dt, s.y + s.vy * dt
            local target, enemyIndex
            if self.boss and hit(s, self.boss) then target = self.boss end
            if not target then
                for j = #self.enemies, 1, -1 do
                    if hit(s, self.enemies[j]) then target, enemyIndex = self.enemies[j], j; break end
                end
            end
            if target then
                target.hp = target.hp - s.damage
                table.remove(self.shots, i)
                if target.hp <= 0 then
                    if enemyIndex then
                        self.score = self.score + 100 * self.level
                        self.kills = self.kills + 1
                        self:explode(target.x, target.y, false)
                        if self.kills % 4 == 0 then
                            local kind = self.unlocked[2] and (self.unlocked[3] and "power" or "weapon3") or "weapon2"
                            self.pickups[#self.pickups + 1] = { x = target.x, y = target.y, w = 5, h = 5, kind = kind }
                        end
                        table.remove(self.enemies, enemyIndex)
                    else
                        self:bossDefeated()
                    end
                end
            elseif s.y < 4 or s.x < 1 or s.x > self.width then
                table.remove(self.shots, i)
            end
        end
        for i = #self.bullets, 1, -1 do
            local b = self.bullets[i]
            b.x, b.y = b.x + b.vx * dt, b.y + b.vy * dt
            if hit(b, p) then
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
                if item.kind == "weapon2" or item.kind == "weapon3" then
                    local index = item.kind == "weapon2" and 2 or 3
                    self.unlocked[index], self.weapon = true, index
                else
                    self.power[self.weapon] = math.min(3, self.power[self.weapon] + 1)
                end
                table.remove(self.pickups, i)
            elseif item.y > self.height then
                table.remove(self.pickups, i)
            end
        end
    end

    function g:weaponName() return weapons[self.weapon] end
    return g
end

return game
