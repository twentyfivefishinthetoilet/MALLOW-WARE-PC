BASE = require("skeletons.microgame_base")
IMPORTED_EXTRA_GRAPHICS = require("include.extra_graphics")

PET = MICROGAME:new("pet_wunkus", "PET!", 3)

local color_timer = 0
local squash_stretch_timer = 0

local fall_timer = 0
local fall_height = 200 -- px
local fall_duration = 0.3 -- seconds

local WUNKUS_WIDTH = 400
local STROKES_NEEDED = 8
local MIN_STROKE = 80 -- how many pixels the mouse has to swipe across to count

PET.init = function(self)
    -- default variables
    self.counter = 0
    self.mg_state = MICRO_STATES.mg_command
    self.bomb_state = 1
    self.progress = 0
    self.random_offset = math.random(-10, 10)
    self.init_ran = true
    self.win = false
    self.duration = 3

    -- custom special variables idk what i called them in press.lua
    local screen_w, screen_h = love.graphics.getDimensions()
    self.scale = WUNKUS_WIDTH / wunkus:getWidth()
    self.half_w = WUNKUS_WIDTH / 2
    self.half_h = wunkus:getHeight() * self.scale / 2
    self.x = math.random(math.ceil(self.half_w), math.max(math.ceil(self.half_w), math.floor(screen_w - self.half_w)))
    self.y = screen_h / 2

    -- petting tracking
    self.strokes = 0
    self.stroke_dir = 0
    self.stroke_len = 0
    self.stroke_counted = false
    self.last_mx = love.mouse.getX()
    self.squish = 0

    -- borrowing the press game music from press again
    self.playing_music = love.audio.newSource("levels/intro_level/microgames/press/assets/audio/playing.wav", "static")
    self.sounds = {self.playing_music}

    fall_timer = 0
end

local function handle_bomb(startx, starty)
    local t = fall_timer / fall_duration
    local fall_offset = fall_height * (1 - t * t)

    local function layer(i, x, y)
        EXTRA_GRAPHICS.better_image(BURGER_BOMB[i], x, y, 1, EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 4, 0.05), {1, 1, 1, 1})
    end

    if PET.bomb_state == 1 then
        layer(1, startx, starty - fall_offset)
    elseif PET.bomb_state == 2 then
        layer(1, startx, starty)
        layer(2, startx - PET.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25 - fall_offset)
    elseif PET.bomb_state == 3 then
        layer(1, startx, starty)
        layer(2, startx - PET.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25)
        layer(3, startx - PET.random_offset, starty - BURGER_BOMB[3]:getHeight() - fall_offset)
    else
        layer(4, startx, starty - 75 - fall_offset)
        layer(1, startx, starty)
        layer(2, startx - PET.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25)
        layer(3, startx - PET.random_offset, starty - BURGER_BOMB[3]:getHeight())
    end
end

local function set_state(self, new_state)
    self.mg_state = new_state
    self.counter = 0
end

-- counts a stroke each time the mouse travels far enough one way while on the wunkler

-- this is some math i dont understand i just stole this part from a random resource online
-- and adapted it to this
local function is_hovering_over_wunk(self)
    local mx, my = love.mouse.getPosition()
    return math.abs(mx - self.x) <= self.half_w and math.abs(my - self.y) <= self.half_h
end

local function track_petting(self)
    local mx, my = love.mouse.getPosition()
    local dx = mx - self.last_mx
    self.last_mx = mx

    if not is_hovering_over_wunk(self) then
        self.stroke_dir = 0
        return
    end
    if dx == 0 then return end

    local dir = dx > 0 and 1 or -1
    if dir ~= self.stroke_dir then
        self.stroke_dir = dir
        self.stroke_len = 0
        self.stroke_counted = false
    end

    self.stroke_len = self.stroke_len + math.abs(dx)
    if not self.stroke_counted and self.stroke_len >= MIN_STROKE then
        self.stroke_counted = true
        self.strokes = self.strokes + 1
        self.squish = 1
    end
end

PET.update = function(self)
    local dt = love.timer.getDelta()
    local new_bomb_state = math.max(1, math.min(4, math.ceil(self.progress * 4)))
    if new_bomb_state ~= self.bomb_state then
        fall_timer = 0
    end
    self.bomb_state = new_bomb_state

    fall_timer = math.min(fall_timer + dt, fall_duration)
    color_timer = color_timer + dt * 4
    squash_stretch_timer = squash_stretch_timer + dt
    self.squish = math.max(0, self.squish - dt * 6)

    self.counter = self.counter + dt

    if self.mg_state == MICRO_STATES.mg_playing then
        track_petting(self)
        self.progress = math.min(self.counter / self.duration, 1)

        if self.strokes >= STROKES_NEEDED then
            self.win = true
            set_state(self, MICRO_STATES.mg_win)
        elseif self.counter >= self.duration then
            set_state(self, MICRO_STATES.mg_lose)
        end
    elseif self.mg_state == MICRO_STATES.mg_lose then
        if self.counter >= 2.5 then
            set_state(self, MICRO_STATES.mg_cleanup)
        end
    elseif self.mg_state == MICRO_STATES.mg_win then
        if self.counter >= 2 then
            set_state(self, MICRO_STATES.mg_cleanup)
        end
    elseif self.mg_state == MICRO_STATES.mg_command then
        if self.counter >= 2 then
            self.last_mx = love.mouse.getX()
            set_state(self, MICRO_STATES.mg_playing)
            self.playing_music:play()
        end
    elseif self.mg_state == MICRO_STATES.mg_cleanup then
        if self.counter >= 2.5 then
            set_state(self, MICRO_STATES.mg_swap)
        end
    end

    if self.mg_state == MICRO_STATES.mg_playing and is_hovering_over_wunk(self) then
        self.mouse_state = 3
        self.mouse_rotation = math.rad(45)
    else
        self.mouse_state = 1
        self.mouse_rotation = 0
    end
end

local function draw_wunkus(self, x, y, sx, sy, color)
    love.graphics.setColor(color)
    love.graphics.draw(wunkus, x, y, 0, self.scale * sx, self.scale * sy, wunkus:getWidth() / 2, wunkus:getHeight() / 2)
    love.graphics.setColor(1, 1, 1, 1)
end

PET.draw = function(self)
    love.graphics.setBackgroundColor(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1, 1)

    if self.mg_state == MICRO_STATES.mg_playing then
        EXTRA_GRAPHICS.better_print("PET HIM!", 100, 100, 4, {1, 1, 1, 1})
        EXTRA_GRAPHICS.better_print(self.strokes .. " / " .. STROKES_NEEDED, 100, 175, 3, {1, 1, 1, 1})

        -- he gets more pink the happier he is and squishes with each stroke
        local happy = self.strokes / STROKES_NEEDED
        draw_wunkus(self, self.x, self.y, 1 + 0.1 * self.squish, 1 - 0.15 * self.squish, {1, 1 - 0.4 * happy, 1 - 0.2 * happy, 1})

    elseif self.mg_state == MICRO_STATES.mg_win then
        EXTRA_GRAPHICS.better_print("meow.......", 100, 100, 4, {EXTRA_GRAPHICS.set_rainbow(color_timer * 2)})
        local sx, sy = EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 10, 0.15)
        draw_wunkus(self, self.x, self.y, sx, sy, {1, 0.6, 0.8, 1})

        -- jearts
        for i = -1, 1 do
            local rise = (self.counter * 150 + (i + 1) * 40) % 200
            EXTRA_GRAPHICS.better_print("<3", self.x + i * 150, self.y - self.half_h - rise, 4, {1, 0.3, 0.5, 1})
        end

    elseif self.mg_state == MICRO_STATES.mg_lose then
        EXTRA_GRAPHICS.better_print("he's blue because he's sad", 100, 100, 4, {1, 1, 1, 1})
        draw_wunkus(self, self.x, self.y, 1, 0.8, {0, 0.5, 0.5, 1})

    elseif self.mg_state == MICRO_STATES.mg_cleanup then
        EXTRA_GRAPHICS.better_print("intermission...", 100, 100, 4, {EXTRA_GRAPHICS.set_rainbow(color_timer * 2)})
    end

    if self.mg_state ~= MICRO_STATES.mg_cleanup and self.mg_state ~= MICRO_STATES.mg_swap and self.mg_state ~= MICRO_STATES.mg_command then
        handle_bomb(125, 980)
    end
end
