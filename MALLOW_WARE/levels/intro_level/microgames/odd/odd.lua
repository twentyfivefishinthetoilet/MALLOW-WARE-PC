BASE = require("skeletons.microgame_base")
IMPORTED_EXTRA_GRAPHICS = require("include.extra_graphics")

BONK = MICROGAME:new("bonk_wunkus", "CLICK!", 2.5)

local color_timer = 0
local squash_stretch_timer = 0

local fall_timer = 0
local fall_height = 200 -- px
local fall_duration = 0.3 -- seconds

local WUNKUS_WIDTH = 165
local NUM_CATS = 7
local MIN_SPEED = 700
local MAX_SPEED = 1400

local TARGET_COLOR = {0, 0, 1, 1}
local DECOY_COLOR = {1, 0, 0, 1}

local death_by_timeout = false

local function random_sign()
    return math.random(2) == 1 and 1 or -1
end

-- makes one cat with its own position, speed and direction
local function new_cat(half_w, half_h)
    local screen_w, screen_h = love.graphics.getDimensions()
    local speed = math.random(MIN_SPEED, MAX_SPEED)
    -- 25 to 65 degrees
    local angle = math.rad(math.random(25, 65))

    return {
        x = math.random(math.ceil(half_w), math.floor(screen_w - half_w)),
        y = math.random(math.ceil(half_h), math.floor(screen_h - half_h)),
        vx = speed * math.cos(angle) * random_sign(),
        vy = speed * math.sin(angle) * random_sign(),
    }
end

BONK.init = function(self)
    self.counter = 0
    self.mg_state = MICRO_STATES.mg_command
    self.bomb_state = 1
    self.progress = 0
    self.random_offset = math.random(-10, 10)
    self.init_ran = true
    self.win = false
    self.duration = 2.5

    self.scale = WUNKUS_WIDTH / wunkus:getWidth()
    self.half_w = WUNKUS_WIDTH / 2
    self.half_h = wunkus:getHeight() * self.scale / 2

    self.cats = {}
    for i = 1, NUM_CATS do
        self.cats[i] = new_cat(self.half_w, self.half_h)
    end
    self.which_cat = math.random(1, NUM_CATS)

    -- mouse debounce
    self.mouse_was_down = love.mouse.isDown(1)

    -- borrowed music from press game because i didnt make an assets folder for this yet
    -- self.playing_music = love.audio.newSource("levels/intro_level/microgames/press/assets/audio/playing.wav", "static")
    -- nevermind finally added playing music
    self.playing_music = love.audio.newSource("levels/intro_level/microgames/odd/assets/audio/playing.wav", "static")
    self.sounds = {self.playing_music}

    death_by_timeout = false
end

local function handle_bomb(startx, starty)
    local t = fall_timer / fall_duration
    local fall_offset = fall_height * (1 - t * t)

    local function layer(i, x, y)
        EXTRA_GRAPHICS.better_image(BURGER_BOMB[i], x, y, 1, EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 4, 0.05), {1, 1, 1, 1})
    end

    if BONK.bomb_state == 1 then
        layer(1, startx, starty - fall_offset)
    elseif BONK.bomb_state == 2 then
        layer(1, startx, starty)
        layer(2, startx - BONK.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25 - fall_offset)
    elseif BONK.bomb_state == 3 then
        layer(1, startx, starty)
        layer(2, startx - BONK.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25)
        layer(3, startx - BONK.random_offset, starty - BURGER_BOMB[3]:getHeight() - fall_offset)
    else
        layer(4, startx, starty - 75 - fall_offset)
        layer(1, startx, starty)
        layer(2, startx - BONK.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25)
        layer(3, startx - BONK.random_offset, starty - BURGER_BOMB[3]:getHeight())
    end
end

local function set_state(self, new_state)
    self.mg_state = new_state
    self.counter = 0
end

-- moves HIM and bounces off the screen edges
local function move_wunkus(self, cat, dt)
    local screen_w, screen_h = love.graphics.getDimensions()
    cat.x = cat.x + cat.vx * dt
    cat.y = cat.y + cat.vy * dt

    if cat.x < self.half_w then
        cat.x, cat.vx = self.half_w, math.abs(cat.vx)
    elseif cat.x > screen_w - self.half_w then
        cat.x, cat.vx = screen_w - self.half_w, -math.abs(cat.vx)
    end

    if cat.y < self.half_h then
        cat.y, cat.vy = self.half_h, math.abs(cat.vy)
    elseif cat.y > screen_h - self.half_h then
        cat.y, cat.vy = screen_h - self.half_h, -math.abs(cat.vy)
    end
end

local function is_over(self, cat, mx, my)
    return math.abs(mx - cat.x) <= self.half_w and math.abs(my - cat.y) <= self.half_h
end

BONK.update = function(self)
    local dt = love.timer.getDelta()
    local new_bomb_state = math.max(1, math.min(4, math.ceil(self.progress * 4)))
    if new_bomb_state ~= self.bomb_state then
        fall_timer = 0
    end
    self.bomb_state = new_bomb_state

    fall_timer = math.min(fall_timer + dt, fall_duration)
    color_timer = color_timer + dt * 4
    squash_stretch_timer = squash_stretch_timer + dt

    local mouse_down = love.mouse.isDown(1)
    local clicked = mouse_down and not self.mouse_was_down
    self.mouse_was_down = mouse_down

    if self.mg_state == MICRO_STATES.mg_playing then
        for _, cat in ipairs(self.cats) do
            move_wunkus(self, cat, dt)
        end
        self.progress = math.min(self.counter / self.duration, 1)

        if clicked then
            local mx, my = love.mouse.getPosition()
            -- makes sure the HIM to click is on top
            if is_over(self, self.cats[self.which_cat], mx, my) then
                self.win = true
                set_state(self, MICRO_STATES.mg_win)
            else
                for _, cat in ipairs(self.cats) do
                    if is_over(self, cat, mx, my) then
                        set_state(self, MICRO_STATES.mg_lose)
                        break
                    end
                end
            end
        end
    end

    if love.mouse.isDown(1) and (self.mg_state == MICRO_STATES.mg_playing or self.mg_state == MICRO_STATES.mg_win or self.mg_state == MICRO_STATES.mg_lose) then
        self.mouse_state = 2
        self.mouse_rotation = 0
    else 
        self.mouse_state = 1
        self.mouse_rotation = 0
    end

    self.counter = self.counter + dt

    if self.mg_state == MICRO_STATES.mg_playing then
        if self.counter >= self.duration then
            death_by_timeout = true
            set_state(self, MICRO_STATES.mg_lose)
        end
    elseif self.mg_state == MICRO_STATES.mg_lose then
        if self.counter >= self.duration then
            set_state(self, MICRO_STATES.mg_cleanup)
        end
    elseif self.mg_state == MICRO_STATES.mg_win then
        if self.counter >= 2 then
            set_state(self, MICRO_STATES.mg_cleanup)
        end
    elseif self.mg_state == MICRO_STATES.mg_command then
        if self.counter >= 2 then
            set_state(self, MICRO_STATES.mg_playing)
        end
    elseif self.mg_state == MICRO_STATES.mg_cleanup then
        if self.counter >= 2.5 then
            set_state(self, MICRO_STATES.mg_swap)
        end
    end
end

local function draw_wunkus(self, cat, rotation, sx, sy, color)
    love.graphics.setColor(color[1], color[2], color[3], color[4])
    love.graphics.draw(wunkus, cat.x, cat.y, rotation, self.scale * sx, self.scale * sy, wunkus:getWidth() / 2, wunkus:getHeight() / 2)
    love.graphics.setColor(1, 1, 1, 1)
end

BONK.draw = function(self)
    love.graphics.setBackgroundColor(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1, 1)

    if self.mg_state == MICRO_STATES.mg_playing then
        self.playing_music:play()
        EXTRA_GRAPHICS.better_print("GET BLUE!!", 100, 100, 4, {1, 1, 1, 1})
        -- decoys first, right cat last so it's never hidden
        for i, cat in ipairs(self.cats) do
            if i ~= self.which_cat then
                draw_wunkus(self, cat, 0, 1, 1, DECOY_COLOR)
            end
        end
        draw_wunkus(self, self.cats[self.which_cat], 0, 1, 1, TARGET_COLOR)

    elseif self.mg_state == MICRO_STATES.mg_win then
        local sx, sy = EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 10, 0.5)
        EXTRA_GRAPHICS.better_print("excellent.....", 100, 100, 4, {EXTRA_GRAPHICS.set_rainbow(color_timer * 2)})
        for i, cat in ipairs(self.cats) do
            if i ~= self.which_cat then
                draw_wunkus(self, cat, squash_stretch_timer * 10, 1, sy, EXTRA_GRAPHICS.set_rainbow(color_timer))
            end
        end
        draw_wunkus(self, self.cats[self.which_cat], 0, 1, 0.5, {TARGET_COLOR})
    elseif self.mg_state == MICRO_STATES.mg_lose then
        local sx, sy = EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 10, 0.5)
        if death_by_timeout then EXTRA_GRAPHICS.better_print("YOU TOOK TOO LONG!", 100, 100, 4, {1,0,0,1}) else EXTRA_GRAPHICS.better_print("WRONG ONE!", 100, 100, 4, {1,0,0,1}) end
        for i, cat in ipairs(self.cats) do
            if i ~= self.which_cat then
                draw_wunkus(self, cat, 0, 1, 0.5, {1, 0, 0, 0.5})
            end
        end
        draw_wunkus(self, self.cats[self.which_cat], squash_stretch_timer * 10, 1, sy, EXTRA_GRAPHICS.set_rainbow(color_timer))

    elseif self.mg_state == MICRO_STATES.mg_cleanup then
        EXTRA_GRAPHICS.better_print("intermission...", 100, 100, 4, {EXTRA_GRAPHICS.set_rainbow(color_timer * 2)})
    end

    if self.mg_state ~= MICRO_STATES.mg_cleanup and self.mg_state ~= MICRO_STATES.mg_swap and self.mg_state ~= MICRO_STATES.mg_command then
        handle_bomb(125, 980)
    end
end
