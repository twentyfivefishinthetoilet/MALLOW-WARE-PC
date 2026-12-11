-- imports for neat files 
IMPORTED_MICROGAMES = require("include.microgames")
IMPORTED_BACKGROUND_BASE = require("skeletons.background_base")
IMPORTED_EXTRA_GRAPHICS = require("include.extra_graphics")

-- more random random numbers
math.randomseed(os.time())

-- misc
local color_timer = 0 -- for EXTRA_GRAPHICS.set_rainbow
local squash_stretch_timer = 0 
local random_offset = 0
local current_mg = 0

local prev_state = nil

lives = 4
points = 0
game_over = false

game_speed = {
    1.0, 1.20, 1.30
}
speed_index = 1

faster_cutscene_timer = 0
faster_cutscene_duration = 2.0
played_faster_cutscene = false
faster_cutscene_active = false

function handle_mouse(sprite_num, rotation)
    -- sprite changing for the mouse, 0 for hiding the mouse
    local mouse_x, mouse_y = love.mouse.getPosition()

    love.graphics.setColor(1,1,1,1)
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

function handle_lives(x, y, lives)
    local sx, sy = EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 5*game_speed[speed_index], 0.05)
    for i = 1, lives, 1 do
        EXTRA_GRAPHICS.better_image(heart_sprite, x + (heart_sprite:getWidth()*i) + 5, y, sx, sy)
    end
end

function handle_characters()
    local sx, sy = EXTRA_GRAPHICS.handle_stretch(squash_stretch_timer, 10*game_speed[speed_index], 0.025)
    EXTRA_GRAPHICS.better_image(intro_level_assets.characters.mallow.walk_1, 450, intro_level_assets.bg.sidewalk:getHeight() - 150, 1, sy, {1,1,1,1})
    EXTRA_GRAPHICS.better_image(intro_level_assets.characters.big_moneys.frolick_1, 1500, intro_level_assets.bg.sidewalk:getHeight() - 150, 1, sy, {1,1,1,1})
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

    -- lives: probably should be moved into a seprate level handler
    heart_sprite = love.graphics.newImage("microgames/introlevel/press/assets/lives/burger.png")

    -- level background... again, should probably be placed in a level handler
    intro_level_assets = {
        bg = {
            sidewalk = love.graphics.newImage("microgames/introlevel/press/assets/background/sidewalk.png"),
            sky = love.graphics.newImage("microgames/introlevel/press/assets/background/sky.png"),
            storefronts = love.graphics.newImage("microgames/introlevel/press/assets/background/storefronts.png")
        },
        characters = {
            mallow = {
                walk_1 = love.graphics.newImage("microgames/introlevel/press/assets/characters/mallow/mallow_1.png")
            },
            big_moneys = {
                frolick_1 = love.graphics.newImage("microgames/introlevel/press/assets/characters/big_moneys/big_moneys_1.png")
            }
        }
    }
    storefronts = BACKGROUND:new(intro_level_assets.bg.storefronts, 50)
    sidewalk = BACKGROUND:new(intro_level_assets.bg.sidewalk, 100)

    -- placeholder images
    wunkus = love.graphics.newImage("assets/wunkus.png")

    -- dealing with the mouse
    love.mouse.setVisible(false)

    -- other
    current_mg = math.random(#ALL_MG)
end

function love.update(dt)
    if not game_over then
        color_timer = color_timer + dt * 4
        squash_stretch_timer = squash_stretch_timer + dt
        if points > 3 then faster_cutscene_timer = faster_cutscene_timer + dt end

        if not ALL_MG[current_mg].init_ran then
            ALL_MG[current_mg]:init()
            ALL_MG[current_mg].duration = ALL_MG[current_mg].duration / game_speed[speed_index]
            prev_state = nil
        end
        ALL_MG[current_mg]:update()

        if ALL_MG[current_mg].mg_state == MICRO_STATES.mg_cleanup and prev_state ~= MICRO_STATES.mg_cleanup then
            if not ALL_MG[current_mg].win then
                lives = lives - 1
                if lives <= 0 then
                    lives = 0
                    game_over = true
                end
            else 
                points = points + 1
            end
        end
        prev_state = ALL_MG[current_mg].mg_state

        if ALL_MG[current_mg].mg_state == MICRO_STATES.mg_cleanup then
            storefronts:update(dt)
            sidewalk:update(dt)
            -- FASTER!!!!!!
            if points >= speed_index * 3 and speed_index < #game_speed then
                faster_cutscene_active = true
                faster_cutscene_timer = 0

                speed_index = speed_index + 1
            end
            if faster_cutscene_active then
                faster_cutscene_timer = faster_cutscene_timer + dt

                if faster_cutscene_timer >= faster_cutscene_duration then
                    faster_cutscene_active = false
                    faster_cutscene_timer = 0
                end
            end
        end
        if not game_over and ALL_MG[current_mg].mg_state == MICRO_STATES.mg_swap then
            current_mg = math.random(#ALL_MG)
            ALL_MG[current_mg].init_ran = false
        end
    end
end

function love.draw()
    -- actually drawing stuff
    if not game_over then 
        ALL_MG[current_mg]:draw()
        if ALL_MG[current_mg].mg_state == MICRO_STATES.mg_cleanup then
            love.graphics.setColor(1,1,1,1)
            love.graphics.draw(intro_level_assets.bg.sky, 0, 0, 0, 1, 1)
            storefronts:draw()
            sidewalk:draw()
            handle_characters()
            handle_lives(525, 1000, lives)
            EXTRA_GRAPHICS.better_print(points, 1850, 20, 4, {0,0,0,1})

            if faster_cutscene_active then
                EXTRA_GRAPHICS.better_print("FASTER!", 850, 350, 4, {0,0,0,1})
            end
        end
    else 
        EXTRA_GRAPHICS.better_print("GAME OVER!", 100, 100, 4, {1,1,1,1})
        EXTRA_GRAPHICS.better_print("final score: " .. points, 100, 175, 3, {1,1,1,1})
    end

    -- moved down here so mouse is always on top
    handle_mouse(1, 0)

end