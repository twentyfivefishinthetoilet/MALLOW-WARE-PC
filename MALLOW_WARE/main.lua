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

local lives = 4
local points = 0
local game_over = false

local game_speed = {
    1.0, 1.20, 1.30
}
local speed_index = 1

local faster_cutscene_timer = 0
local faster_cutscene_duration = 2.0
local played_faster_cutscene = false
local faster_cutscene_active = false

local intermission_frame_timer = 0
local intermission_frame = 0

local mallow_intermission_frame_timer = 0
local mallow_intermission_frame = 0

local start_screen = true
local just_started = false

local zoom_factor = {
    1.0, 1.25, 1.35
}
local zoom_index = 1

function cinematic_border(speed_index)
    local width = love.graphics.getWidth()
    local height = love.graphics.getHeight()
    local border_height = 25 * (zoom_factor[speed_index] * 2.5)

    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.rectangle("fill", 0, 0, width, border_height)
    love.graphics.rectangle("fill", 0, height - border_height*1.5, width, border_height*1.5)
    love.graphics.setColor(1, 1, 1, 1)
end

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
    EXTRA_GRAPHICS.better_image(intro_level_assets.characters.mallow[mallow_intermission_frame + 1], 450 * zoom_factor[speed_index], intro_level_assets.bg.sidewalk:getHeight() * zoom_factor[speed_index] - 150, 1*zoom_factor[speed_index], sy*zoom_factor[speed_index], {1,1,1,1})
    EXTRA_GRAPHICS.better_image(intro_level_assets.characters.big_moneys[intermission_frame + 1], 1500 / zoom_factor[speed_index], intro_level_assets.bg.sidewalk:getHeight() * zoom_factor[speed_index] - 150 , 1*zoom_factor[speed_index], sy*zoom_factor[speed_index], {1,1,1,1})
end

function love.load()
    -- runs once on game load

    -- loading in assets that'll be used everywhere,
    -- unlike microgame assets that get loaded/unloaded during intermission/swap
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
                love.graphics.newImage("microgames/introlevel/press/assets/characters/mallow/mallow_1.png"),
                love.graphics.newImage("microgames/introlevel/press/assets/characters/mallow/mallow_2.png"),
                love.graphics.newImage("microgames/introlevel/press/assets/characters/mallow/mallow_3.png"),
                love.graphics.newImage("microgames/introlevel/press/assets/characters/mallow/mallow_4.png"),
            },
            big_moneys = {
                love.graphics.newImage("microgames/introlevel/press/assets/characters/big_moneys/big_moneys_1.png"),
                love.graphics.newImage("microgames/introlevel/press/assets/characters/big_moneys/big_moneys_2.png"),
                love.graphics.newImage("microgames/introlevel/press/assets/characters/big_moneys/big_moneys_3.png"),
                love.graphics.newImage("microgames/introlevel/press/assets/characters/big_moneys/big_moneys_4.png"),
                love.graphics.newImage("microgames/introlevel/press/assets/characters/big_moneys/big_moneys_5.png"),
                love.graphics.newImage("microgames/introlevel/press/assets/characters/big_moneys/big_moneys_6.png"),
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
    ALL_MG[current_mg]:init()
    ALL_MG[current_mg].duration = ALL_MG[current_mg].duration / game_speed[speed_index]
    just_started = true
    prev_state = nil
end

function love.update(dt)
    color_timer = color_timer + dt * 4
    squash_stretch_timer = squash_stretch_timer + dt
    if not game_over and not start_screen then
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

        if ALL_MG[current_mg].mg_state == MICRO_STATES.mg_cleanup or ALL_MG[current_mg].mg_state == MICRO_STATES.mg_command or just_started then
            -- character animation frame handling 
            -- seriously, make a level library (and an animation one while you're at it)
            intermission_frame_timer = intermission_frame_timer + dt

            local frame_duration = 0.15 / game_speed[speed_index]

            if intermission_frame == 1 or intermission_frame == 3 then
                frame_duration = 0.20 / game_speed[speed_index]
            end

            if intermission_frame_timer >= frame_duration then
                intermission_frame = (intermission_frame + 1) % 6
                intermission_frame_timer = 0
            end

            mallow_intermission_frame_timer = mallow_intermission_frame_timer + dt

            if mallow_intermission_frame_timer >= 0.15 / game_speed[speed_index] then
                mallow_intermission_frame = mallow_intermission_frame + 1
                mallow_intermission_frame = (mallow_intermission_frame % 4)
                mallow_intermission_frame_timer = 0
            end

            storefronts:update(dt)
            sidewalk:update(dt)

            -- FASTER!!!!!!
            if points >= speed_index * 3 and speed_index < #game_speed then
                faster_cutscene_active = true
                faster_cutscene_timer = 0

                speed_index = speed_index + 1
                sidewalk.speed = sidewalk.speed * game_speed[speed_index]
                storefronts.speed = storefronts.speed * game_speed[speed_index]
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
            ALL_MG[current_mg]:init()
            ALL_MG[current_mg].duration = ALL_MG[current_mg].duration / game_speed[speed_index]
            prev_state = nil
        end
    end
    if not game_over and start_screen then
        if love.keyboard.isDown("space") then
            just_started = true
            start_screen = false

            current_mg = math.random(#ALL_MG)
            ALL_MG[current_mg]:init()
            prev_state = nil
        end
    end
    if game_over and not start_screen then
        if love.keyboard.isDown("space") then
            points = 0
            lives = 4
            just_started = true
            game_over = false
            start_screen = false
        end
    end

end

function love.draw()
    -- actually drawing stuff
    if not game_over and not start_screen then
        local mg = ALL_MG[current_mg]
        local in_command = mg.mg_state == MICRO_STATES.mg_command
        local in_cleanup = mg.mg_state == MICRO_STATES.mg_cleanup

        if not in_command then mg:draw() end

        if in_cleanup or in_command then
            love.graphics.setColor(1,1,1,1)
            love.graphics.draw(intro_level_assets.bg.sky, 0, 0, 0, 1, 1)
            storefronts:draw()
            sidewalk:draw()
            handle_characters()
            cinematic_border(speed_index)
            handle_lives(525, 1000, lives)
            EXTRA_GRAPHICS.better_print(points, 10, 10, 3, {1,1,1,1})

            if in_command then
                EXTRA_GRAPHICS.better_print(mg.command, 750, 500, "I WANT BIGGER!", {0,0,0,1})
            end
        end
    elseif start_screen and not game_over then
        EXTRA_GRAPHICS.better_print("PRESS [SPACE] TO START!!!", 250, 100, "I WANT BIGGER!", {EXTRA_GRAPHICS.set_rainbow(color_timer)})
    else
        EXTRA_GRAPHICS.better_print("GAME OVER!", 100, 100, 4, {1,1,1,1})
        EXTRA_GRAPHICS.better_print("final score: " .. points, 100, 175, 3, {1,1,1,1})
        EXTRA_GRAPHICS.better_print("PRESS [SPACE] TO START!!!", 100, 245, 3, {EXTRA_GRAPHICS.set_rainbow(color_timer)})
    end

    -- moved down here so mouse is always on top
    handle_mouse(1, 0)

end
