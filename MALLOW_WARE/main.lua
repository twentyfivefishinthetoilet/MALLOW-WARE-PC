-- imports for neat files
-- IMPORTED_MICROGAMES = require("include.microgames") -- replaced with just all_levels.lua
IMPORTED_BACKGROUND_BASE = require("skeletons.background_base")
IMPORTED_EXTRA_GRAPHICS = require("include.extra_graphics")
IMPORTED_LEVEL_BASE = require("include.all_levels")

IMPORTED_LEADERBOARD = require("include.leaderboard_system")

-- more random of random numbers
math.randomseed(os.time())

-- for resizing the window
local WINDOW_WIDTH, WINDOW_HEIGHT = 1920, 1080
local scale, offsetx, offsety = 1, 0, 0

-- misc
local color_timer = 0 -- for EXTRA_GRAPHICS.set_rainbow

local current_game_speed = 0
local previous_game_speed = 0

-- general game states
local state = "start"
local level_index = 1

-- more window resizing stuff
local function update_scale()
    local w, h = love.graphics.getDimensions()
    scale = math.min(w / WINDOW_WIDTH, h / WINDOW_HEIGHT)
    offsetx = (w - WINDOW_WIDTH * scale)/2
    offsety = (h - WINDOW_HEIGHT * scale)  / 2
end

local original_mouse_getPosition = love.mouse.getPosition
function get_game_mouse()
    local mx, my = original_mouse_getPosition()
    return (mx - offsetx) / scale, (my - offsety) / scale
end

local function start_level()
    ALL_LEVELS[level_index].game_over_music:stop()
    ALL_LEVELS[level_index]:start()
    state = "playing"
end

function handle_mouse(sprite_num, rotation)
    -- sprite changing for the mouse, 0 for hiding the mouse
    local mouse_x, mouse_y = get_game_mouse()

    love.graphics.setColor(1, 1, 1, 1)
    if sprite_num == 1 then
        love.graphics.draw(mouse.point, mouse_x, mouse_y, rotation, 1, 1, 85, 27)
    elseif sprite_num == 2 then
        love.graphics.draw(mouse.click, mouse_x, mouse_y, rotation, 1, 1, 93, 46)
    elseif sprite_num == 3 then
        love.graphics.draw(mouse.hover_grab, mouse_x, mouse_y, rotation, 1, 1, 71, 20)
    elseif sprite_num == 4 then
        love.graphics.draw(mouse.grab, mouse_x, mouse_y, rotation, 1, 1, 56, 67)
    end
end

function love.resize()
    update_scale()
end

function love.load()
    -- runs once on game load

    -- general assets that are used everywhere
    comic_sans = {
        small = love.graphics.newFont("assets/fonts/comic-sans-ms-font-family/COMIC.TTF", 16),
        medium = love.graphics.newFont("assets/fonts/comic-sans-ms-font-family/COMIC.TTF", 24),
        large = love.graphics.newFont("assets/fonts/comic-sans-ms-font-family/COMIC.TTF", 36),
        xlarge = love.graphics.newFont("assets/fonts/comic-sans-ms-font-family/COMIC.TTF", 52),
        EVEN_BIGGER = love.graphics.newFont("assets/fonts/comic-sans-ms-font-family/COMIC.TTF", 100),
    }

    mouse = {
        point = love.graphics.newImage("assets/mice/mouse_1.png"),
        click = love.graphics.newImage("assets/mice/mouse_2.png"),
        hover_grab = love.graphics.newImage("assets/mice/mouse_3.png"),
        grab = love.graphics.newImage("assets/mice/mouse_4.png")
    }

    -- placeholder images
    wunkus = love.graphics.newImage("assets/wunkus.png")
    wunkus_coin = love.graphics.newImage("levels/intro_level/microgames/platformer/assets/coin.png")

    love.mouse.setVisible(false)

    -- load the current level assets
    ALL_LEVELS[level_index]:load()
    load_scores()

    update_scale()

    love.graphics.getWidth = function() return WINDOW_WIDTH end
    love.graphics.getHeight = function() return WINDOW_HEIGHT end
    love.graphics.getDimensions = function() return WINDOW_WIDTH, WINDOW_HEIGHT end

    love.mouse.getPosition = get_game_mouse
    love.mouse.getX = function() return (get_game_mouse()) end
    love.mouse.getY = function() local _, y = get_game_mouse() return y end
end

-- ok so apparently theres this love function called keypressed
-- its in the name, it just checks if a key has been pressed, compared to isDown() which
-- sends feedback if a key is pressed for x amount of time
function love.keypressed(key)
    if key == "space" and (state == "start" or state == "game_over") then
        start_level()
    end
end

function love.update(dt)
    color_timer = color_timer + dt * 4

    if state == "playing" then
        local level = ALL_LEVELS[level_index]
        level:update(dt)
        if level.game_over then
            state = "game_over"
            add_score(level.points, level.lives, tostring(os.date("%Y-%m-%d %H:%M:%S", os.time())))
        end
    end
end

function love.draw()
    love.graphics.push()
    love.graphics.translate(offsetx, offsety)
    love.graphics.scale(scale, scale)

    if state == "playing" then
        ALL_LEVELS[level_index]:draw()
    elseif state == "start" then
        EXTRA_GRAPHICS.better_print("PRESS [SPACE] TO START!!!", 250, 100, "I WANT BIGGER!", {EXTRA_GRAPHICS.set_rainbow(color_timer)})
        draw_leaderboard(250, 275, color_timer)
    elseif state == "game_over" then
        EXTRA_GRAPHICS.better_print("GAME OVER!", 100, 100, 4, {1,1,1,1})
        EXTRA_GRAPHICS.better_print("PRESS [SPACE] TO START!!!", 100, 175, 3, {EXTRA_GRAPHICS.set_rainbow(color_timer)})

        draw_leaderboard(100, 320, color_timer)

        ALL_LEVELS[level_index].game_over_music:play()
    end

    -- drew mouse last so it stays on top
    handle_mouse(ALL_LEVELS[level_index].mouse_handling[1], ALL_LEVELS[level_index].mouse_handling[2])

    love.graphics.setScissor()
    love.graphics.pop()
end
