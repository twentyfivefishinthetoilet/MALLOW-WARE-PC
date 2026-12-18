BASE = require("skeletons.microgame_base")
IMPORTED_EXTRA_GRAPHICS = require("include.extra_graphics")

PLATFORMER = MICROGAME:new("platformer", "COLLECT!", 2.5)

local color_timer = 0
local squash_stretch_timer = 0

-- fall height, duration
local fall_timer = 0
local fall_height = 200 -- px
local fall_duration = 0.3 -- seconds

-- physics, baby!
local gravity = 3500
local jump_v = -2000

PLATFORMER.init = function(self)
    -- loading assets
    -- note to self: DESTROY DURING CLEANUP!!!!
    -- ...there's no assets to load here. 

    -- custom variables (tailored to current mg)
    self.player_position = {x = love.graphics.getWidth() / 2, y = love.graphics.getHeight()}
    self.collected = false
    self.ground_y = self.player_position.y
    self.velocity_y = 0
    self.on_ground = true
    self.space_was_down = false
    self.wunkus_coin_pos = {x = math.random(wunkus_coin:getWidth(), love.graphics.getWidth() - wunkus_coin:getWidth()), y = math.random(300, 450)}
    -- default variables
    self.counter = 0
    self.mg_state = MICRO_STATES.mg_command
    self.bomb_state = 1
    self.progress = 0
    self.random_offset = math.random(-10, 10)
    self.init_ran = true
    self.win = false
    self.duration = 2.5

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
    
-- i dont usually do helper functions that much but im not typing this out every time
local function collide(ax, ay, aw, ah, bx, by, bw, bh)
    return ax < bx + bw and ax + aw > bx and ay < by + bh and ay + ah > by
end

PLATFORMER.update = function(self)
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
        if love.keyboard.isDown("left") then
            self.player_position.x = self.player_position.x - 1250 * dt
        end

        if love.keyboard.isDown("right") then
            self.player_position.x = self.player_position.x + 1250 * dt
        end

        if love.keyboard.isDown("space") and not self.space_was_down and self.on_ground then
            self.velocity_y = jump_v
            self.on_ground = false
        end
        self.space_was_down = love.keyboard.isDown("space") 

        if not self.on_ground then
            self.velocity_y = self.velocity_y + gravity * dt
            self.player_position.y = self.player_position.y + self.velocity_y * dt
            
            -- landing
            if self.player_position.y >= self.ground_y then
                self.player_position.y = self.ground_y
                self.velocity_y = 0
                self.on_ground = true
            end
        end

        local scale = 0.35
        local pw, ph = wunkus:getWidth() * scale, wunkus:getHeight() * scale
        local cw, ch = wunkus_coin:getWidth() * scale, wunkus_coin:getHeight() * scale

        if collide(self.player_position.x - pw/2, self.player_position.y - ph/2, pw, ph, self.wunkus_coin_pos.x - cw/2, self.wunkus_coin_pos.y - ch/2, cw, ch) then
            self.collected = true
        end

        if self.collected then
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

PLATFORMER.draw = function(self)
    love.graphics.setBackgroundColor(0,0,0,1)
    love.graphics.setColor(1,1,1,1)
    
    if self.mg_state == MICRO_STATES.mg_playing then
        self.playing_music:play()
        EXTRA_GRAPHICS.better_image(wunkus, self.player_position.x, self.player_position.y, 0.65, 0.65, {1,1,1,1})
        EXTRA_GRAPHICS.better_image(wunkus_coin, self.wunkus_coin_pos.x, self.wunkus_coin_pos.y, 0.35, 0.35, {1,1,1,1})
        EXTRA_GRAPHICS.better_print("press [space] to jump", 100, 150, 4, {1,1,1,1})
    elseif self.mg_state == MICRO_STATES.mg_win then
        local sx, sy = EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 20, 0.1)
        EXTRA_GRAPHICS.better_image(wunkus, self.player_position.x, self.ground_y, 1, sy, {1,1,1,1})
        EXTRA_GRAPHICS.better_image(wunkus_coin, self.player_position.x, self.ground_y - wunkus_coin:getHeight() * 0.65, 0.65, sy*0.65, {1,1,1,1})
    elseif self.mg_state == MICRO_STATES.mg_lose then
        -- LOSE!!! YOU SUUUUUCK!
        EXTRA_GRAPHICS.better_image(wunkus, self.player_position.x, self.player_position.y, 0.65, 0.65, {1,1,1,1})
        EXTRA_GRAPHICS.better_image(wunkus_coin, self.wunkus_coin_pos.x, self.wunkus_coin_pos.y, 0.35, 0.35, {1,1,1,1})
        EXTRA_GRAPHICS.better_print("press [space] to jump", 100, 150, 4, {1,1,1,1})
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
