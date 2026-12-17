
BASE = require("skeletons.microgame_base")
IMPORTED_EXTRA_GRAPHICS = require("include.extra_graphics")

FIND = MICROGAME:new("find_wunkus", "FIND!", 3)

local LIGHT_RADIUS = 500
local WUNKUS_WIDTH = 150 -- size of HIM.............
local FADE_DISTANCE = 350 -- visible at x distance
local FADE_SPEED = 3 -- how quickly alpha catches up

FIND.init = function(self)
    local screen_w, screen_h = love.graphics.getDimensions()

    self.counter = 0
    self.mg_state = MICRO_STATES.mg_command
    self.bomb_state = 1
    self.progress = 0
    self.random_offset = math.random(-10, 10)
    self.init_ran = true
    self.win = false

    self.scale = WUNKUS_WIDTH / wunkus:getWidth()
    self.half_w = WUNKUS_WIDTH / 2
    self.half_h = wunkus:getHeight() * self.scale / 2

    self.mouse_state = 1
    self.mouse_rotation = 0

    self.x = math.random(
        math.ceil(self.half_w),
        math.floor(screen_w - self.half_w)
    )

    self.y = math.random(
        math.ceil(self.half_h),
        math.floor(screen_h - self.half_h)
    )

    self.mx = love.mouse.getX()
    self.my = love.mouse.getY()

    -- light
    self.light_radius = LIGHT_RADIUS
    self.found = false

    self.playing_music_path = "levels/intro_level/microgames/find/assets/audio/playing.wav"
    self.playing_music = love.audio.newSource(self.playing_music_path, "static")

    self.sounds = {self.playing_music, self.win_sfx, self.lose_sfx}

    self.wunkus_alpha = 0

    self.init_ran = true
end

local function is_hovering_over_wunk(self)
    local mx, my = love.mouse.getPosition()

    return math.abs(mx - self.x) <= self.half_w
       and math.abs(my - self.y) <= self.half_h
end

FIND.update = function(self)
    local dt = love.timer.getDelta()

    self.counter = self.counter + dt

    self.mx, self.my = love.mouse.getPosition()

    -- distance between mouse and HIM...............
    local dx = self.mx - self.x
    local dy = self.my - self.y
    local distance = math.sqrt(dx * dx + dy * dy)

    local target_alpha = 1 - math.min(distance / FADE_DISTANCE, 1)

    -- approach target alpha
    self.wunkus_alpha = self.wunkus_alpha +
    (target_alpha - self.wunkus_alpha) * math.min(dt * FADE_SPEED, 1)

    if self.mg_state == MICRO_STATES.mg_command then
        if self.counter >= 2 then
            self.mg_state = MICRO_STATES.mg_playing
            self.counter = 0
            self.playing_music:play()
            end

    elseif self.mg_state == MICRO_STATES.mg_playing then
        if is_hovering_over_wunk(self) then
            self.found = true
            self.win = true
            self.mg_state = MICRO_STATES.mg_win
            self.counter = 0

        elseif self.counter >= self.duration then
            self.mg_state = MICRO_STATES.mg_lose
            self.counter = 0
        end

    elseif self.mg_state == MICRO_STATES.mg_win then
        if self.counter >= 2 then
            self.mg_state = MICRO_STATES.mg_cleanup
            self.counter = 0
        end

    elseif self.mg_state == MICRO_STATES.mg_lose then
        if self.counter >= 2 then
            self.mg_state = MICRO_STATES.mg_cleanup
            self.counter = 0
        end

    elseif self.mg_state == MICRO_STATES.mg_cleanup then
        if self.counter >= 2.5 then
            self.mg_state = MICRO_STATES.mg_swap
            self.counter = 0
        end
    end
end

-- draw the light
local function draw_light(self)
    local segments = 64

    love.graphics.setBlendMode("add")

    for i = 5, 1, -1 do
        local radius = LIGHT_RADIUS * (i / 5)
        local alpha = 0.025

        love.graphics.setColor(1, 0.8, 0.1, alpha)

        love.graphics.circle(
            "fill",
            self.mx,
            self.my,
            radius,
            segments
        )
    end

    -- brighter inner light
    love.graphics.setColor(1, 0.9, 0.4, 0.12)

    love.graphics.circle("fill", self.mx, self.my, LIGHT_RADIUS * 0.55, segments)

    love.graphics.setBlendMode("alpha")
    love.graphics.setColor(1, 1, 1, 1)
end

FIND.draw = function(self)
    love.graphics.setBackgroundColor(0, 0, 0, 1)

    if self.mg_state == MICRO_STATES.mg_command then
        EXTRA_GRAPHICS.better_print("FIND!", 100, 100, 4, {1, 1, 1, 1})

    elseif self.mg_state == MICRO_STATES.mg_playing then
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())

        love.graphics.setColor(1, 1, 1, self.wunkus_alpha)

        love.graphics.draw(wunkus, self.x, self.y, 0, self.scale, self.scale, wunkus:getWidth() / 2, wunkus:getHeight() / 2)

        love.graphics.setColor(1, 1, 1, 1)

        draw_light(self)

        EXTRA_GRAPHICS.better_print("FIND YOUR CAT!!", 100, 100, 3,{1, 1, 1, 1})
    elseif self.mg_state == MICRO_STATES.mg_win then
        EXTRA_GRAPHICS.better_print("hi kitty", 100, 100, 4, {1, 0.8, 0.2, 1})

        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(wunkus, self.x, self.y, 0, self.scale, self.scale, wunkus:getWidth() / 2, wunkus:getHeight() / 2)

    elseif self.mg_state == MICRO_STATES.mg_lose then
        EXTRA_GRAPHICS.better_print("come home wunkus.... :-(",100, 100, 4,{1, 1, 1, 1})

    elseif self.mg_state == MICRO_STATES.mg_cleanup then
        EXTRA_GRAPHICS.better_print("intermission...", 100, 100, 4, {1, 1, 1, 1})
    end
end
