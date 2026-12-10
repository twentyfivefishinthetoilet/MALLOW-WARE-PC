-- imports for neat files 
IMPORTED_MICROGAMES = require("include.microgames")
IMPORTED_EXTRA_GRAPHICS = require("include.extra_graphics")

-- more random random numbers
math.randomseed(os.time())

-- misc
local color_timer = 0 -- for EXTRA_GRAPHICS.set_rainbow
local squash_stretch_timer = 0 
local random_offset = 0
local current_mg = 0

lives = 4
game_over = false

function handle_mouse(sprite_num, rotation)
    -- sprite changing for the mouse, 0 for hiding the mouse
    local mouse_x, mouse_y = love.mouse.getPosition()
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

function handle_lives()
    EXTRA_GRAPHICS.better_print(lives, 100, 200, 4, {EXTRA_GRAPHICS.set_rainbow(color_timer)})
end

function love.load()
    -- runs once on game load

    -- loading in assets that'll be used everywhere,
    -- unlike microgame assets that get loaded/unloaded during intermission/swap
    comic_sans = {
        small = love.graphics.newFont("assets/fonts/comic-sans-ms-font-family/COMIC.TTF", 16),
        medium = love.graphics.newFont("assets/fonts/comic-sans-ms-font-family/COMIC.TTF", 24),
        large = love.graphics.newFont("assets/fonts/comic-sans-ms-font-family/COMIC.TTF", 36),
        xlarge = love.graphics.newFont("assets/fonts/comic-sans-ms-font-family/COMIC.TTF", 52)
    }

    mouse = {
        point = love.graphics.newImage("assets/mice/mouse_1.png"),
        click = love.graphics.newImage("assets/mice/mouse_2.png"),
        hover_grab = love.graphics.newImage("assets/mice/mouse_3.png"),
        grab = love.graphics.newImage("assets/mice/mouse_4.png")
    }

    -- lives: probably should be moved into a seprate 
    heart_sprite = love.graphics.newImage("microgames/press/assets/lives/burger.png")

    -- placeholder images
    wunkus = love.graphics.newImage("assets/wunkus.png")

    -- dealing with the mouse
    love.mouse.setVisible(false)

    -- other
    current_mg = math.random(#ALL_MG)
end

local prev_state = nil

function love.update(dt)
    if not game_over then
        color_timer = color_timer + dt * 4
        squash_stretch_timer = squash_stretch_timer + dt

        local mg = ALL_MG[current_mg]

        if not mg.init_ran then
            mg:init()
            prev_state = nil
        end
        mg:update()

        if mg.mg_state == MICRO_STATES.mg_cleanup and prev_state ~= MICRO_STATES.mg_cleanup then
            if not mg.win then
                lives = lives - 1
                if lives <= 0 then
                    lives = 0
                    game_over = true
                end
            end
        end
        prev_state = mg.mg_state

        if not game_over and mg.mg_state == MICRO_STATES.mg_swap then
            current_mg = math.random(#ALL_MG)
            ALL_MG[current_mg].init_ran = false
        end
    end
end

function love.draw()
    -- actually drawing stuff
    if not game_over then 
        ALL_MG[current_mg]:draw()
        if ALL_MG[current_mg].mg_state == MICRO_STATES.mg_cleanup then handle_lives() end
    else 
        EXTRA_GRAPHICS.better_print("GAME OVER!", 100, 100, 4, {1,1,1,1}) 
    end

    -- moved down here so mouse is always on top
    handle_mouse(1, 0)

end