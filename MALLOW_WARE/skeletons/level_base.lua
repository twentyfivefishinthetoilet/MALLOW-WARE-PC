IMPORTED_SKELETON_BACKGROUND = require("skeletons.background_base")

LEVEL = {}
LEVEL.__index = LEVEL

local current_game_speed = 0
local previous_game_speed = 0

function LEVEL:new(config)
    local lvl = {
        config = config,
        microgames = config.microgames,
        start_lives = config.lives or 4,
        speeds = config.speeds or { 1.0, 1.20, 1.30 },
        zooms = config.zooms or { 1.0, 1.25, 1.35 },
        points_per_speedup = config.points_per_speedup or 3,
        faster_duration = config.faster_duration or 2.0,
        intermission_music_audio_path = config.intermission_music_audio_path,
        game_over_music_audio_path = config.game_over_music_audio_path,

        assets = nil,
        layers = {},
        characters = {},

        tile_x = 0,
        tile_y = 0,

        current = nil,
        prev_state = nil,

        lives = 0,
        points = 0,
        speed_index = 1,
        game_over = false,

        faster_active = false,
        faster_timer = 0,
        stretch_timer = 0,

        intermission_music = nil,
        game_over_music = nil,

        mouse_handling = {1, 0},
    }
    return setmetatable(lvl, self)
end

function LEVEL:load()
    self.assets = self.config.load()

    self.layers = {}
    for _, l in ipairs(self.assets.layers or {}) do
        local bg = BACKGROUND:new(l.image, l.speed)
        bg.base_speed = l.speed
        table.insert(self.layers, bg)
    end

    self.characters = {}
    for _, c in ipairs(self.assets.characters) do
        c.frame = 1
        c.timer = 0
        table.insert(self.characters, c)
    end

    self.intermission_music = love.audio.newSource(self.intermission_music_audio_path, "stream")
    self.intermission_music:setLooping(true)
    self.intermission_music:setVolume(0.75)

    self.game_over_music = love.audio.newSource(self.game_over_music_audio_path, "stream")
    self.game_over_music:setLooping(true)
    self.game_over_music:setVolume(0.75)
end

-- fresh start to the level
function LEVEL:start()
    self.lives = self.start_lives
    self.points = 0
    self.speed_index = 1
    self.game_over = false
    self.faster_active = false
    self.faster_timer = 0
    self:_apply_speed()
    self:next_microgame()
end

function LEVEL:speed()
    return self.speeds[self.speed_index]
end

function LEVEL:zoom()
    return self.zooms[self.speed_index]
end


-- microgames
-- FINALLY all of the jumbled up code in main.lua is moved here
-- AND, hear me out, MORE NEATER THAN EVER
-- a few syntax notes: "_<name>" means private member,
--                     "_" on its own in a for loop is just a nameless variable. i could replace it with "i" but this is fancier
--
function LEVEL:_init_microgame(mg)
    mg:init()
    self.mouse_handling = {mg.mouse_state, mg.mouse_rotation}
    mg.base_duration = mg.base_duration or mg.duration
    mg.duration = mg.base_duration / self:speed()
    self.music = mg.playing_music

    for _, source in ipairs(mg.sounds or {}) do
        source:setPitch(self:speed())
    end

    if mg.music then
        mg.music:setPitch(mg.music:getDuration("seconds") / mg.duration)
    end

    self.prev_state = nil
end

function LEVEL:next_microgame()
    local list = self.microgames
    local pick = list[math.random(#list)]

    while #list > 1 and pick == self.current do
        pick = list[math.random(#list)]
    end
    self.current = pick
    self:_init_microgame(pick)
end

function LEVEL:_score(won)
    if won then
        self.points = self.points + 1
    else
        self.lives = self.lives - 1
        if self.lives <= 0 then
            self.lives = 0
            self.game_over = true
        end
    end
end

function LEVEL:_apply_speed()
    for _, bg in ipairs(self.layers) do
        bg.speed = bg.base_speed * self:speed()
    end
    self.intermission_music:setPitch(self:speed())
end

-- moves the tiled background, wrapping every one tile so it loops forever
function LEVEL:_update_tiles(dt)
    local a = self.assets
    if not a.tile then return end
    local scale = a.tile_scale or 1
    local tw, th = a.tile:getWidth() * scale, a.tile:getHeight() * scale
    self.tile_x = (self.tile_x + (a.tile_speed_x or 0) * self:speed() * dt) % tw
    self.tile_y = (self.tile_y + (a.tile_speed_y or 0) * self:speed() * dt) % th
end

-- update stuff
function LEVEL:_update_intermission(dt)
    -- stopping music that's already playing from last microgame
    -- i think im just gonna have the music longer than the mg, so this is so it doesnt stack
    self.current.playing_music:stop()
    -- character animation
    for _, c in ipairs(self.characters) do
        local frame_time = c.frame_time or 0.15
        if c.slow_frames and c.slow_frames[c.frame] then
            frame_time = c.slow_time or frame_time
        end
        c.timer = c.timer + dt
        if c.timer >= frame_time / self:speed() then
            c.frame = (c.frame % #c.frames) + 1
            c.timer = 0
        end
    end

    -- scrolling
    self:_update_tiles(dt)
    for _, bg in ipairs(self.layers) do
        bg:update(dt)
    end

    -- speeding up
    if self.points >= self.speed_index * self.points_per_speedup
        and self.speed_index < #self.speeds then
        self.speed_index = self.speed_index + 1
        self.faster_active = true
        self.faster_timer = 0
        self:_apply_speed()
    end
    if self.faster_active then
        self.faster_timer = self.faster_timer + dt
        if self.faster_timer >= self.faster_duration then
            self.faster_active = false
        end
    end
end

function LEVEL:update(dt)
    if self.game_over then return end
    self.stretch_timer = self.stretch_timer + dt

    local mg = self.current
    if not mg.init_ran then self:_init_microgame(mg) end
    mg:update()
    self.mouse_handling = {mg.mouse_state, mg.mouse_rotation}

    local state = mg.mg_state
    if state == MICRO_STATES.mg_cleanup and self.prev_state ~= MICRO_STATES.mg_cleanup then
        self:_score(mg.win)
    end
    self.prev_state = state

    if state == MICRO_STATES.mg_cleanup or state == MICRO_STATES.mg_command then
        self:_update_intermission(dt)
    end

    if not self.game_over and state == MICRO_STATES.mg_swap then
        self:next_microgame()
    end
end

-- draw
-- fills the screen with a grid of the tile image
function LEVEL:_draw_tiles()
    local a = self.assets
    local scale = a.tile_scale or 1
    local tw, th = a.tile:getWidth() * scale, a.tile:getHeight() * scale
    local w, h = love.graphics.getWidth(), love.graphics.getHeight()

    -- solid color
    love.graphics.setColor(a.tile_backdrop or { 1, 1, 1, 0.50 })
    love.graphics.rectangle("fill", 0, 0, w, h)
    love.graphics.setColor(1, 1, 1, 0.5)

    for x = self.tile_x - tw, w, tw do
        for y = self.tile_y - th, h, th do
            love.graphics.draw(a.tile, x, y, 0, scale, scale)
        end
    end
end

-- a lot of these are private members because i dont need to call them anywhere else.
-- same with update
function LEVEL:_draw_border()
    local w, h = love.graphics.getWidth(), love.graphics.getHeight()
    local bh = 25 * (self:zoom() * 2.5)
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", 0, 0, w, bh)
    love.graphics.rectangle("fill", 0, h - bh * 1.5, w, bh * 1.5)
    love.graphics.setColor(1, 1, 1, 1)
end

function LEVEL:_draw_characters()
    local zoom = self:zoom()
    local _, sy = EXTRA_GRAPHICS.handle_stretch(self.stretch_timer, 10 * self:speed(), 0.025)
    local y = self.assets.ground_height * zoom - 150
    for _, c in ipairs(self.characters) do
        EXTRA_GRAPHICS.better_image(c.frames[c.frame], c.x(zoom), y, zoom, sy * zoom, { 1, 1, 1, 1 })
    end
end

function LEVEL:_draw_lives(x, y)
    local heart = self.assets.heart
    local sx, sy = EXTRA_GRAPHICS.handle_stretch(self.stretch_timer, 5 * self:speed(), 0.05)
    for i = 1, self.lives do
        EXTRA_GRAPHICS.better_image(heart, x + (heart:getWidth() * i) + 5, y, sx, sy)
    end
end

function LEVEL:draw_intermission()
    self.intermission_music:play()
    love.graphics.setColor(1, 1, 1, 1)
    if self.assets.tile then
        self:_draw_tiles()
    else
        love.graphics.draw(self.assets.sky, 0, 0)
        for _, bg in ipairs(self.layers) do
            bg:draw()
        end
    end
    self:_draw_characters()
    self:_draw_border()
    self:_draw_lives(525, 1000)
    EXTRA_GRAPHICS.better_print(self.points, 10, 10, 3, { 1, 1, 1, 1 })
end

function LEVEL:draw()
    local mg = self.current
    local in_command = mg.mg_state == MICRO_STATES.mg_command
    local in_cleanup = mg.mg_state == MICRO_STATES.mg_cleanup

    if not in_command then
        if not in_cleanup then
            self.intermission_music:pause()
        end
        mg:draw()
    end

    if in_command or in_cleanup then
        self:draw_intermission()
        if in_command then
            EXTRA_GRAPHICS.better_print(mg.command, 750, 500, "I WANT BIGGER!", { 0, 0, 0, 1 }, true)
        end
    end
end

return LEVEL
