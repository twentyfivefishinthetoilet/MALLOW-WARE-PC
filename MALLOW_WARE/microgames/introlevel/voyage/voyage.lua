BASE = require("skeletons.microgame_base")
IMPORTED_EXTRA_GRAPHICS = require("include.extra_graphics")

VOYAGE = MICROGAME:new("voyage", "THANK!", 3)

local color_timer = 0
local squash_stretch_timer = 0

-- fall height, duration
local fall_timer = 0
local fall_height = 200 -- px
local fall_duration = 0.3 -- seconds

local function release_assets(assets)
    for _, asset in pairs(assets) do
        if type(asset) == "table" then
            release_assets(asset)
        elseif asset.release then
            asset:release()
        end
    end
end

VOYAGE.init = function(self)
    -- loading assets
    -- note to self: DESTROY DURING CLEANUP!!!!
    -- ...there's no assets to load here. 
    self.assets = {
        background = love.graphics.newImage("microgames/introlevel/voyage/assets/background.png"),
        player = {
            idle = love.graphics.newImage("microgames/introlevel/voyage/assets/player/idle.png"),
            load = love.graphics.newImage("microgames/introlevel/voyage/assets/player/load.png"),
            speak = love.graphics.newImage("microgames/introlevel/voyage/assets/player/speak.png"),
        },
        npc = {
            idle = love.graphics.newImage("microgames/introlevel/voyage/assets/npc/npc_close.png"),
            speak = love.graphics.newImage("microgames/introlevel/voyage/assets/npc/npc_speak.png"),
            sad = love.graphics.newImage("microgames/introlevel/voyage/assets/npc/npc_sad.png"),
            happy = love.graphics.newImage("microgames/introlevel/voyage/assets/npc/npc_happy.png")
        },
        dialogue = {
            player = {
                options = love.graphics.newImage("microgames/introlevel/voyage/assets/dialogue_player/load.png"),
                down = love.graphics.newImage("microgames/introlevel/voyage/assets/dialogue_player/down.png"),
                up = love.graphics.newImage("microgames/introlevel/voyage/assets/dialogue_player/up.png")
            },
            npc = {
                load = love.graphics.newImage("microgames/introlevel/voyage/assets/dialogue_npc/load.png"),
                happy = love.graphics.newImage("microgames/introlevel/voyage/assets/dialogue_npc/happy.png"),
                sad = love.graphics.newImage("microgames/introlevel/voyage/assets/dialogue_npc/sad.png")
            }
        }
    }
    self.current_npc_state = self.assets.npc.happy
    self.current_player_state = self.assets.player.load
    self.frame_counter = 0
    self.anim_timer = 0
    self.trigger_player_speak_animation = false -- long variable name that im not changing. seriously, who's really reading this other than me?
    self.timeout = false

    -- default variables
    self.counter = 0
    self.mg_state = MICRO_STATES.mg_command
    self.bomb_state = 1
    self.progress = 0
    self.random_offset = math.random(-10, 10)
    self.init_ran = true
    self.win = false
    self.duration = 3
end

local function handle_bomb(startx, starty)
    local t = fall_timer / fall_duration
    local fall_offset = fall_height * (1 - t * t)

    local function layer(i, x, y)
        EXTRA_GRAPHICS.better_image(BURGER_BOMB[i], x, y, 1, EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 4, 0.05), {1, 1, 1, 1})
    end

    if VOYAGE.bomb_state == 1 then
        layer(1, startx, starty - fall_offset)
    elseif VOYAGE.bomb_state == 2 then
        layer(1, startx, starty)
        layer(2, startx - VOYAGE.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25 - fall_offset)
    elseif VOYAGE.bomb_state == 3 then
        layer(1, startx, starty)
        layer(2, startx - VOYAGE.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25)
        layer(3, startx - VOYAGE.random_offset, starty - BURGER_BOMB[3]:getHeight() - fall_offset)
    else
        layer(4, startx, starty - 75 - fall_offset)
        layer(1, startx, starty)
        layer(2, startx - VOYAGE.random_offset, starty - BURGER_BOMB[2]:getHeight() + 25)
        layer(3, startx - VOYAGE.random_offset, starty - BURGER_BOMB[3]:getHeight())
    end
end

VOYAGE.update = function(self)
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
        if love.keyboard.isDown("up") then
            self.mg_state = MICRO_STATES.mg_win
            self.frame_counter = 0
            self.trigger_player_speak_animation = true
            self.current_npc_state = self.assets.npc.happy
            self.current_player_state = self.assets.player.idle
            self.win = true
            self.counter = 0
        elseif love.keyboard.isDown("down") then
            self.mg_state = MICRO_STATES.mg_lose
            self.current_npc_state = self.assets.npc.sad
            self.current_player_state = self.assets.player.idle
            self.frame_counter = 0
            self.trigger_player_speak_animation = true
            self.win = false
            self.counter = 0
        end

        self.progress = self.counter / self.duration
        if self.progress >= 1 then
            self.progress = 1.0
        end
    end

    self.counter = self.counter + dt
    self.anim_timer = self.anim_timer + dt

    if self.mg_state == MICRO_STATES.mg_playing then
        if self.anim_timer >= 0.15 and self.frame_counter < 6 then
            if self.frame_counter % 2 == 0 then
                self.current_npc_state = self.assets.npc.speak
            else
                self.current_npc_state = self.assets.npc.idle
            end
            self.frame_counter = self.frame_counter + 1
            self.anim_timer = 0
        end
        if self.counter >= self.duration then
            self.mg_state = MICRO_STATES.mg_lose
            self.current_npc_state = self.assets.npc.sad
            self.timeout = true
            self.counter = 0
        end

    elseif self.mg_state == MICRO_STATES.mg_lose then
        if self.anim_timer >= 0.15 and self.frame_counter < 6 and self.trigger_player_speak_animation then
            if self.frame_counter % 2 == 0 then
                self.current_player_state = self.assets.player.speak
            else
                self.current_player_state = self.assets.player.idle
            end
            self.frame_counter = self.frame_counter + 1
            self.anim_timer = 0
        end
        if self.counter >= self.duration then
            self.mg_state = MICRO_STATES.mg_cleanup
            self.counter = 0
        end

    elseif self.mg_state == MICRO_STATES.mg_win then
        if self.anim_timer >= 0.15 and self.frame_counter < 6 and self.trigger_player_speak_animation then
            if self.frame_counter % 2 == 0 then
                self.current_player_state = self.assets.player.speak
            else
                self.current_player_state = self.assets.player.idle
            end
            self.frame_counter = self.frame_counter + 1
            self.anim_timer = 0
        end
        if self.counter >= 3.5 then
            self.mg_state = MICRO_STATES.mg_cleanup
            self.counter = 0
        end

    elseif self.mg_state == MICRO_STATES.mg_command then
        if self.counter >= 2 then
            self.mg_state = MICRO_STATES.mg_playing
            self.counter = 0
        end

    elseif self.mg_state == MICRO_STATES.mg_cleanup then
        if self.counter >= 2.5 then
            release_assets(self.assets)
            self.mg_state = MICRO_STATES.mg_swap
            self.counter = 0
        end
    end
end

VOYAGE.draw = function(self)
    love.graphics.setBackgroundColor(0,0,0,1)
    love.graphics.setColor(1,1,1,1)

    love.graphics.draw(self.assets.background, 0, 0)

    if self.mg_state == MICRO_STATES.mg_playing then
        love.graphics.draw(self.assets.dialogue.npc.load, 0, -25)
        love.graphics.draw(self.assets.dialogue.player.options, love.graphics.getWidth() - 479, -25)

        -- 386, 255
        love.graphics.draw(self.current_npc_state, 386, 255 + 100, 0, 0.85, 0.85)
        -- 1060, 112
        love.graphics.draw(self.current_player_state, 1060, 112 + 50, 0, 0.85, 0.85)

    elseif self.mg_state == MICRO_STATES.mg_win then
        love.graphics.draw(self.assets.dialogue.npc.happy, 0, -25)
        love.graphics.draw(self.assets.dialogue.player.up, love.graphics.getWidth() - 479, -25)

        -- 386, 255
        love.graphics.draw(self.current_npc_state, 386, 255 + 100, 0, 0.85, 0.85)
        -- 1060, 112
        love.graphics.draw(self.current_player_state, 1060, 112 + 50, 0, 0.85, 0.85)
    elseif self.mg_state == MICRO_STATES.mg_lose then
        love.graphics.draw(self.assets.dialogue.npc.sad, 0, -25)
        if self.timeout then
            love.graphics.draw(self.assets.dialogue.player.options, love.graphics.getWidth() - 479, -25)
        else 
            love.graphics.draw(self.assets.dialogue.player.down, love.graphics.getWidth() - 479, -25)
        end
        -- 386, 255
        love.graphics.draw(self.current_npc_state, 386, 255 + 100, 0, 0.85, 0.85)
        -- 1060, 112
        love.graphics.draw(self.current_player_state, 1060, 112 + 50, 0, 0.85, 0.85)
    end

    if self.mg_state ~= MICRO_STATES.mg_cleanup and self.mg_state ~= MICRO_STATES.mg_swap and self.mg_state ~= MICRO_STATES.mg_lose and self.mg_state ~= MICRO_STATES.mg_win then handle_bomb(125, 980) end
end
