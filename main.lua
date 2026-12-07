-- Heart Catcher: A simple LÖVE (Love2D) arcade game

local player = {}
local items = {}
local particles = {}
local score = 0
local highScore = 0
local health = 3
local spawnTimer = 0
local spawnRate = 0.8
local gameState = "menu" -- "menu", "play", "gameover"
local shakeTime = 0
local pulseTime = 0

function love.load()
    love.window.setTitle("Heart Catcher")
    love.window.setMode(600, 800, { resizable = false, vsync = true })
    math.randomseed(os.time())
    resetGame()
    gameState = "menu"
end

function resetGame()
    player = {
        x = 300,
        y = 700,
        size = 22,
        speed = 480
    }
    items = {}
    particles = {}
    score = 0
    health = 3
    spawnTimer = 0
    spawnRate = 0.8
    shakeTime = 0
    gameState = "play"
end

-- Helper to draw a procedural heart
local function drawHeart(x, y, size, r, g, b, a)
    love.graphics.setColor(r, g, b, a or 1)
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.rotate(math.pi / 4)
    local s = size * 0.7
    love.graphics.rectangle("fill", -s / 2, -s / 2, s, s)
    love.graphics.circle("fill", -s / 2, 0, s / 2)
    love.graphics.circle("fill", 0, -s / 2, s / 2)
    love.graphics.pop()
end

-- Helper to create burst particles
local function spawnParticles(x, y, r, g, b, count)
    for i = 1, count do
        local angle = math.random() * math.pi * 2
        local speed = math.random(60, 260)
        table.insert(particles, {
            x = x,
            y = y,
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed,
            life = math.random(0.3, 0.7),
            maxLife = 0.7,
            size = math.random(3, 6),
            r = r, g = g, b = b
        })
    end
end

function love.keypressed(key)
    if key == "space" or key == "return" then
        if gameState == "menu" or gameState == "gameover" then
            resetGame()
        end
    elseif key == "escape" then
        love.event.quit()
    end
end

function love.update(dt)
    pulseTime = pulseTime + dt * 5

    -- Update particles in all states
    for i = #particles, 1, -1 do
        local p = particles[i]
        p.x = p.x + p.vx * dt
        p.y = p.y + p.vy * dt
        p.life = p.life - dt
        if p.life <= 0 then
            table.remove(particles, i)
        end
    end

    if shakeTime > 0 then
        shakeTime = shakeTime - dt
    end

    if gameState ~= "play" then return end

    -- Player movement (Arrow keys or WASD)
    local moveX, moveY = 0, 0
    if love.keyboard.isDown("left", "a") then moveX = moveX - 1 end
    if love.keyboard.isDown("right", "d") then moveX = moveX + 1 end
    if love.keyboard.isDown("up", "w") then moveY = moveY - 1 end
    if love.keyboard.isDown("down", "s") then moveY = moveY + 1 end

    -- Normalize diagonal speed
    if moveX ~= 0 and moveY ~= 0 then
        local len = math.sqrt(moveX * moveX + moveY * moveY)
        moveX, moveY = moveX / len, moveY / len
    end

    player.x = math.max(30, math.min(570, player.x + moveX * player.speed * dt))
    player.y = math.max(100, math.min(760, player.y + moveY * player.speed * dt))

    -- Spawn falling hearts and broken shards
    spawnTimer = spawnTimer + dt
    if spawnTimer >= spawnRate then
        spawnTimer = 0
        spawnRate = math.max(0.28, spawnRate * 0.985) -- Gradually speed up

        local isHazard = math.random() < 0.35 -- 35% chance of a broken shard
        table.insert(items, {
            x = math.random(40, 560),
            y = -20,
            size = isHazard and 16 or 18,
            speed = math.random(220, 360) + (score * 2),
            rot = math.random() * math.pi * 2,
            rotSpeed = math.random(-3, 3),
            hazard = isHazard
        })
    end

    -- Update falling items & check collisions
    for i = #items, 1, -1 do
        local item = items[i]
        item.y = item.y + item.speed * dt
        item.rot = item.rot + item.rotSpeed * dt

        local dx = player.x - item.x
        local dy = player.y - item.y
        local dist = math.sqrt(dx * dx + dy * dy)

        if dist < player.size + item.size then
            if item.hazard then
                health = health - 1
                shakeTime = 0.25
                spawnParticles(item.x, item.y, 0.4, 0.4, 0.5, 18)
                if health <= 0 then
                    gameState = "gameover"
                    if score > highScore then highScore = score end
                end
            else
                score = score + 10
                spawnParticles(item.x, item.y, 1, 0.4, 0.7, 14)
            end
            table.remove(items, i)
        elseif item.y > 830 then
            table.remove(items, i)
        end
    end
end

function love.draw()
    -- Deep romantic twilight background
    love.graphics.clear(0.11, 0.06, 0.14)

    -- Apply screen shake on hit
    love.graphics.push()
    if shakeTime > 0 then
        love.graphics.translate(math.random(-6, 6), math.random(-6, 6))
    end

    -- Draw particles
    for _, p in ipairs(particles) do
        love.graphics.setColor(p.r, p.g, p.b, p.life / p.maxLife)
        love.graphics.circle("fill", p.x, p.y, p.size)
    end

    if gameState == "play" then
        -- Draw falling items
        for _, item in ipairs(items) do
            if item.hazard then
                -- Jagged dark shard
                love.graphics.push()
                love.graphics.translate(item.x, item.y)
                love.graphics.rotate(item.rot)
                love.graphics.setColor(0.35, 0.38, 0.48)
                love.graphics.polygon("fill", 0, -16, 14, 10, 0, 4, -14, 10)
                love.graphics.pop()
            else
                -- Glowing pink love spark
                drawHeart(item.x, item.y, item.size, 1, 0.35, 0.65)
            end
        end

        -- Draw pulsing player heart
        local pulse = 1 + math.sin(pulseTime) * 0.08
        drawHeart(player.x, player.y, player.size * pulse, 1, 0.15, 0.35)

        -- HUD: Score & Health
        love.graphics.setColor(1, 0.9, 0.95)
        love.graphics.print("LOVE SCORE: " .. score, 20, 20, 0, 1.4, 1.4)

        for i = 1, health do
            drawHeart(560 - (i - 1) * 32, 30, 14, 1, 0.2, 0.4)
        end

    elseif gameState == "menu" then
        local pulse = 1 + math.sin(pulseTime) * 0.12
        drawHeart(300, 280, 55 * pulse, 1, 0.2, 0.45)

        love.graphics.setColor(1, 0.85, 0.92)
        love.graphics.printf("HEART CATCHER", 0, 380, 600, "center", 0, 1, 1)
        love.graphics.setColor(0.8, 0.65, 0.75)
        love.graphics.printf("Move with WASD or Arrow Keys\nCatch pink hearts  |  Dodge grey shards\n\nPress SPACE to Start", 0, 440, 600, "center")

    elseif gameState == "gameover" then
        love.graphics.setColor(1, 0.3, 0.5)
        love.graphics.printf("HEARTBROKEN!", 0, 300, 600, "center", 0, 1.2, 1.2)
        love.graphics.setColor(1, 0.9, 0.95)
        love.graphics.printf("Final Score: " .. score .. "\nBest Score: " .. highScore .. "\n\nPress SPACE to Play Again", 0, 380, 600, "center")
    end

    love.graphics.pop()
end
