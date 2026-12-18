BASE = require("skeletons.microgame_base")
IMPORTED_EXTRA_GRAPHICS = require("include.extra_graphics")

VOYAGE = MICROGAME:new("voyage", "RESPOND!", 3)

local color_timer = 0
local squash_stretch_timer = 0

-- fall height, duration
local fall_timer = 0
local fall_height = 200 -- px
local fall_duration = 0.3 -- seconds

local base_dir = "levels/intro_level/microgames/voyage/"

-- where dialogue gets drawn
local function sprite_origin()
    return love.graphics.getWidth() - 479, -25
end

-- pannel pos
local PANELS = {
    up_choice   = { x = 97, y = 357, w = 314, h = 183 }, -- load.png, top panel
    down_choice = { x = 97, y = 583, w = 314, h = 163 }, -- load.png, bottom panel
    up_reply    = { x = 100, y = 465, w = 314, h = 185 }, -- up.png
    down_reply  = { x = 97, y = 440, w = 314, h = 163 }, -- down.png
}

-- dialogue options and answers
local dialogue = {
    {
        npc = "i LOVE your hat!",
        win = "thank you!!!",
        lose = "where's yours, baldy?"
    },
    {
        npc = "hey, what time is it?",
        -- the time would be stale if i did this: win = "oh, it's " .. tostring(os.date("%I:%M:%S")) .. "!",
        win = function() return "oh, it's " .. os.date("%I:%M:%S") .. "!" end,
        lose = "time for you to get a watch"
    },
    {
        npc = "isn't the guy who made this game SUPER cool?",
        win = "of course, yes, 100%",
        lose = "no"
    },
}

local function resolve(line)
    return type(line) == "function" and line() or line
end

local function npc_origin()
    return 0, -25
end

PANELS.npc_text = { x = 46, y = 78, w = 342, h = 942 }

local function print_in_rect(text, font, rect, origin_fn)
    local ox, oy = (origin_fn or sprite_origin)()
    local pad = 12
    local w, h = rect.w - pad * 2, rect.h - pad * 2

    love.graphics.setFont(font)
    local _, lines = font:getWrap(text, w)
    local text_h = #lines * font:getHeight() * font:getLineHeight()
    local scale = math.min(1, h / text_h)

    local y = oy + rect.y + pad + (h - text_h * scale) / 2
    love.graphics.printf(text, ox + rect.x + pad, y, w / scale, "center", 0, scale, scale)
end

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
        background = love.graphics.newImage(base_dir .. "assets/background.png"),
        player = {
            idle = love.graphics.newImage(base_dir .. "assets/player/idle.png"),
            load = love.graphics.newImage(base_dir .. "assets/player/load.png"),
            speak = love.graphics.newImage(base_dir .. "assets/player/speak.png"),
        },
        npc = {
            idle = love.graphics.newImage(base_dir .. "assets/npc/npc_close.png"),
            speak = love.graphics.newImage(base_dir .. "assets/npc/npc_speak.png"),
            sad = love.graphics.newImage(base_dir .. "assets/npc/npc_sad.png"),
            happy = love.graphics.newImage(base_dir .. "assets/npc/npc_happy.png")
        },
        dialogue = {
            player = {
                options = love.graphics.newImage(base_dir .. "assets/dialogue_player/load.png"),
                down = love.graphics.newImage(base_dir .. "assets/dialogue_player/down.png"),
                up = love.graphics.newImage(base_dir .. "assets/dialogue_player/up.png")
            },
            npc = {
                load = love.graphics.newImage(base_dir .. "assets/dialogue_npc/load.png"),
                happy = love.graphics.newImage(base_dir .. "assets/dialogue_npc/happy.png"),
                sad = love.graphics.newImage(base_dir .. "assets/dialogue_npc/sad.png")
            }
        }
    }
    self.current_npc_state = self.assets.npc.happy
    self.current_player_state = self.assets.player.load
    self.frame_counter = 0
    self.anim_timer = 0
    self.trigger_player_speak_animation = false -- long variable name that im not changing. seriously, who's really reading this other than me?
    self.timeout = false
    self.current_dialogue = dialogue[math.random(#dialogue)]
    self.win_on_top = math.random() < 0.5   -- true: win is "up" or false: win is "down"
    self.choice = nil

    local d = self.current_dialogue
    local win_text, lose_text = resolve(d.win), resolve(d.lose)
    self.top_text = self.win_on_top and win_text or lose_text
    self.bottom_text = self.win_on_top and lose_text or win_text

    -- default variables
    self.counter = 0
    self.mg_state = MICRO_STATES.mg_command
    self.bomb_state = 1
    self.progress = 0
    self.random_offset = math.random(-10, 10)
    self.init_ran = true
    self.win = false
    self.duration = 3
    -- self.win_sfx_path = "levels/intro_level/microgames/press/assets/audio/win.wav"
    -- self.win_sfx = love.audio.newSource(self.win_sfx_path, "static")

    -- self.lose_sfx_path = "levels/intro_level/microgames/press/assets/audio/lose.wav"
    -- self.lose_sfx = love.audio.newSource(self.lose_sfx_path, "static")

    self.playing_music_path = "levels/intro_level/microgames/press/assets/audio/playing.wav"
    self.playing_music = love.audio.newSource(self.playing_music_path, "static")

    self.sounds = {self.playing_music, self.win_sfx, self.lose_sfx}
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

-- since readability is actually important, im moving the choosing mechanics here
local function choose(self, dir)
    local won = (dir == "up") == self.win_on_top
    self.choice = dir
    self.win = won
    self.mg_state = won and MICRO_STATES.mg_win or MICRO_STATES.mg_lose
    self.current_npc_state = won and self.assets.npc.happy or self.assets.npc.sad
    self.current_player_state = self.assets.player.idle
    self.frame_counter = 0
    self.trigger_player_speak_animation = true
    self.counter = 0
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
            choose(self, "up")
        elseif love.keyboard.isDown("down") then
            choose(self, "down")
        elseif love.mouse.isDown(1) then
            local mx, my = love.mouse.getPosition()
            if mx >= 1540 and mx <= 1853 then
                if my >= 355 and my <= 565 then
                    choose(self, "up")
                elseif my >= 585 and my <= 764 then
                    choose(self, "down")
                end
            end
        end

        self.progress = math.min(self.counter / self.duration, 1)
    end

    local function hit(rect, mx, my)
        local ox, oy = sprite_origin()
        return mx >= ox + rect.x and mx <= ox + rect.x + rect.w
        and my >= oy + rect.y and my <= oy + rect.y + rect.h
    end

    if love.mouse.isDown(1) and (self.mg_state == MICRO_STATES.mg_playing or self.mg_state == MICRO_STATES.mg_win or self.mg_state == MICRO_STATES.mg_lose) then
        self.mouse_state = 2
        self.mouse_rotation = 0
    elseif love.mouse.isDown(1) then
        local mx, my = love.mouse.getPosition()
        if hit(PANELS.up_choice, mx, my) then choose(self, "up")
        elseif hit(PANELS.down_choice, mx, my) then choose(self, "down") end
    else 
        self.mouse_state = 1
        self.mouse_rotation = 0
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
            self.current_npc_state = self.assets.npc.sad
            self.timeout = true
            set_state(self, MICRO_STATES.mg_lose)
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
            set_state(self, MICRO_STATES.mg_cleanup)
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
        if self.counter >= 2 then
            set_state(self, MICRO_STATES.mg_cleanup)
        end

    elseif self.mg_state == MICRO_STATES.mg_command then
        if self.counter >= 2 then
            set_state(self, MICRO_STATES.mg_playing)
        end

    elseif self.mg_state == MICRO_STATES.mg_cleanup then
        if self.counter >= 2.5 then
            release_assets(self.assets)
            set_state(self, MICRO_STATES.mg_swap)
        end
    end
end

local function player_box(self)
    if self.choice == "up" then return self.assets.dialogue.player.up
    elseif self.choice == "down" then return self.assets.dialogue.player.down
    else return self.assets.dialogue.player.options end  -- still choosing, or timed out
end

-- helper function for drawing player replys because I KEEP INVERTING LOGIC :rage:
local function draw_player_reply(self)
    love.graphics.draw(player_box(self), sprite_origin())

    if self.choice then
        local up = self.choice == "up"
        love.graphics.setColor(0.882, 0.812, 0.282, 1) 
        print_in_rect(up and self.top_text or self.bottom_text, comic_sans.xlarge, up and PANELS.up_reply or PANELS.down_reply)
    end

    love.graphics.setColor(1, 1, 1, 1)
end
VOYAGE.draw = function(self)
    love.graphics.setBackgroundColor(0,0,0,1)
    love.graphics.setColor(1,1,1,1)

    love.graphics.draw(self.assets.background, 0, 0)

    if self.mg_state == MICRO_STATES.mg_playing then
        self.playing_music:play()
        love.graphics.draw(self.assets.dialogue.npc.load, 0, -25)
        love.graphics.draw(self.assets.dialogue.player.options, love.graphics.getWidth() - 479, -25)

        -- 386, 255
        love.graphics.draw(self.current_npc_state, 386, 255 + 100, 0, 0.85, 0.85)
        -- 1060, 112
        love.graphics.draw(self.current_player_state, 1060, 112 + 50, 0, 0.85, 0.85)

        -- drawong dialogue
        love.graphics.setColor(0.882, 0.812, 0.282, 1) -- https://rgbcolorpicker.com/0-1
        love.graphics.setFont(comic_sans.EVEN_BIGGER)
        -- npc
        print_in_rect(self.current_dialogue.npc, comic_sans.EVEN_BIGGER, PANELS.npc_text, npc_origin)
        love.graphics.setFont(comic_sans.xlarge)

        print_in_rect(self.top_text, comic_sans.xlarge, PANELS.up_choice)
        print_in_rect(self.bottom_text, comic_sans.xlarge, PANELS.down_choice)

    elseif self.mg_state == MICRO_STATES.mg_win then
        love.graphics.setColor(1,1,1,1)
        love.graphics.draw(self.assets.dialogue.npc.happy, 0, -25)
        draw_player_reply(self)

        love.graphics.draw(self.current_npc_state, 386, 255 + 100, 0, 0.85, 0.85)
        love.graphics.draw(self.current_player_state, 1060, 112 + 50, 0, 0.85, 0.85)

    elseif self.mg_state == MICRO_STATES.mg_lose then
        love.graphics.setColor(1,1,1,1)
        love.graphics.draw(self.assets.dialogue.npc.sad, 0, -25)
        draw_player_reply(self)

        love.graphics.draw(self.current_npc_state, 386, 255 + 100, 0, 0.85, 0.85)
        love.graphics.draw(self.current_player_state, 1060, 112 + 50, 0, 0.85, 0.85)
    end

    love.graphics.setFont(comic_sans.large)

    if self.mg_state ~= MICRO_STATES.mg_cleanup and self.mg_state ~= MICRO_STATES.mg_swap and self.mg_state ~= MICRO_STATES.mg_command and self.mg_state ~= MICRO_STATES.mg_win and self.mg_state ~= MICRO_STATES.mg_lose then
        handle_bomb(125, 980)
    end
end