BASE = require("skeletons.microgame_base")
IMPORTED_EXTRA_GRAPHICS = require("include.extra_graphics")

PRESS = MICROGAME:new("press_key", "TYPE!", 1.5)

local color_timer = 0
local squash_stretch_timer = 0

-- fall height, duration
local fall_timer = 0
local fall_height = 200 -- px
local fall_duration = 0.3 -- seconds

PRESS.init = function(self)
    -- loading assets
    -- note to self: DESTROY DURING CLEANUP!!!!
    -- ...there's no assets to load here. 

    -- custom variables (tailored to current mg)
    self.key_to_press = string.char(math.random(97, 122))
    -- default variables
    self.counter = 0
    self.mg_state = MICRO_STATES.mg_command
    self.bomb_state = 1
    self.progress = 0
    self.random_offset = math.random(-10, 10)
    self.init_ran = true
    self.win = false
    self.duration = 1.5

    -- self.win_sfx_path = "levels/intro_level/microgames/press/assets/audio/win.wav"
    -- self.win_sfx = love.audio.newSource(self.win_sfx_path, "static")

    -- self.lose_sfx_path = "levels/intro_level/microgames/press/assets/audio/lose.wav"
    -- self.lose_sfx = love.audio.newSource(self.lose_sfx_path, "static")

    self.playing_music_path = "levels/intro_level/microgames/press/assets/audio/playing.wav"
    self.playing_music = love.audio.newSource(self.playing_music_path, "static")

    self.sounds = {self.playing_music, self.win_sfx, self.lose_sfx}
end

local function handle_bomb(startx, starty)
    local t = fall_timer / fall_duration
    local fall_offset = fall_height * (1 - t * t)

    local function layer(i, x, y)
        EXTRA_GRAPHICS.better_image(BURGER_BOMB[i], x, y, 1, EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 4, 0.05), {1, 1, 1, 1})
    end

    if PRESS.bomb_state == 1 then
        layer(1, startx, starty - fall_offset)
    elseif PRESS.bomb_state == 2 then
        layer(1, startx, starty)
        layer(2, startx - PRESS.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25 - fall_offset)
    elseif PRESS.bomb_state == 3 then
        layer(1, startx, starty)
        layer(2, startx - PRESS.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25)
        layer(3, startx - PRESS.random_offset, starty - BURGER_BOMB[3]:getHeight() - fall_offset)
    else
        layer(4, startx, starty - 75 - fall_offset)
        layer(1, startx, starty)
        layer(2, startx - PRESS.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25)
        layer(3, startx - PRESS.random_offset, starty - BURGER_BOMB[3]:getHeight())
    end
end

-- local state_sounds = {
--     [MICRO_STATES.mg_playing] = "playing_music",
--     -- [MICRO_STATES.mg_win] = "win_sfx",
--     -- [MICRO_STATES.mg_lose] = "lose_sfx"
-- }

-- originally i was going to have win and lose sfx but
-- i just want to have playing audio rn
local function set_state(self, new_state) 
    -- local old = state_sounds[self.mg_state]
    -- if old then self[old]:stop() end

    self.mg_state = new_state
    self.counter = 0

    -- local new = state_sounds[new_state]
    -- if new then self[new]:play() end
end
    

PRESS.update = function(self)
    local dt = love.timer.getDelta() -- getting dt outside of love.update
    local new_state = math.max(1, math.min(4, math.ceil(self.progress * 4)))
    if new_state ~= self.bomb_state then
        fall_timer = 0
    end
    self.bomb_state = new_state

    fall_timer = math.min(fall_timer + dt, fall_duration)

    color_timer = color_timer + dt * 4
    squash_stretch_timer = squash_stretch_timer + dt 

    if self.mg_state == MICRO_STATES.mg_playing then
        if love.keyboard.isDown(self.key_to_press) then
            set_state(self, MICRO_STATES.mg_win) 
            self.win = true
        end

        self.progress = self.counter / self.duration
        if self.progress >= 1 then
            self.progress = 1.0
        end
    end

    self.counter = self.counter + dt

    if self.mg_state == MICRO_STATES.mg_playing then
        if self.counter >= self.duration then
            set_state(self, MICRO_STATES.mg_lose)
        end

    elseif self.mg_state == MICRO_STATES.mg_lose then
        if self.counter >= self.duration then
            set_state(self, MICRO_STATES.mg_cleanup)
        end

    elseif self.mg_state == MICRO_STATES.mg_win then
        if self.counter >= 2.5 then
            set_state(self, MICRO_STATES.mg_cleanup)
        end

    elseif self.mg_state == MICRO_STATES.mg_command then
        if self.counter >= 2 then
            set_state(self, MICRO_STATES.mg_playing)
        end

    elseif self.mg_state == MICRO_STATES.mg_cleanup then
        -- i dont think i need to release music here
        if self.counter >= 2.5 then
            set_state(self, MICRO_STATES.mg_swap)
        end
    end
end

PRESS.draw = function(self)
    love.graphics.setBackgroundColor(0,0,0,1)
    love.graphics.setColor(1,1,1,1)
    
    if self.mg_state == MICRO_STATES.mg_playing then
        self.playing_music:play()
        EXTRA_GRAPHICS.better_print("press " .. self.key_to_press, 100, 100, 4, {1, 1, 1, 1})
        EXTRA_GRAPHICS.better_image(wunkus, 750, 750, 0.5, 0.5, {1,1,1,1})

    elseif self.mg_state == MICRO_STATES.mg_win then
        -- self.win_sfx:play()
        EXTRA_GRAPHICS.better_print("YOU WIN!", 100, 100, 4, {EXTRA_GRAPHICS.set_rainbow(color_timer * 2)})
        local sx, sy = EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 12, 0.2)
        EXTRA_GRAPHICS.better_image(wunkus, 750, 750, sx - 0.5, sy - 0.5, {EXTRA_GRAPHICS.set_rainbow(color_timer * 2)})
        love.graphics.setColor(EXTRA_GRAPHICS.set_rainbow(color_timer * 2))
        love.graphics.draw(wunkus, 1000, 800, 10, sx - 0.35, sy - 0.35)
        love.graphics.draw(wunkus, 1500, 500, 20, sx - 0.35, sy - 0.35)
        love.graphics.draw(wunkus, 500, 200, -45, sx - 0.35, sy - 0.35)

    elseif self.mg_state == MICRO_STATES.mg_lose then
        -- self.lose_sfx:play()
        EXTRA_GRAPHICS.better_print("YOU LOSE!", 100, 100, 4, {1, 1, 1, 1})
        EXTRA_GRAPHICS.better_print("he's blue because he's sad", 650, wunkus:getHeight()/2, 3, {0, 0.5, 0.5, 1})
        local sx, sy = EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 2, 0.025)
        EXTRA_GRAPHICS.better_image(wunkus, 750, 750, sx - 0.5, sy - 0.5, {0, 0.5, 0.5, 1})

    elseif self.mg_state == MICRO_STATES.mg_cleanup then
        EXTRA_GRAPHICS.better_print("intermission...", 100, 100, 4, {EXTRA_GRAPHICS.set_rainbow(color_timer * 2)})
    end

    if self.mg_state ~= MICRO_STATES.mg_cleanup and self.mg_state ~= MICRO_STATES.mg_swap and self.mg_state ~= MICRO_STATES.mg_command then
        self.mouse_state = 0
        handle_bomb(125, 980)
    else 
        self.mouse_state = 1
    end
end
