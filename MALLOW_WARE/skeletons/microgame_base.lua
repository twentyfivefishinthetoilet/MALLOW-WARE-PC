-- what kind of programming language doesnt have classes?
-- lua apparently. this is how you make a class
-- (learned from some kid on youtube)
MICROGAME = {}
MICROGAME.__index = MICROGAME

MICRO_STATES = {
    mg_command = 0,
    mg_init = 1, mg_playing = 2,
    mg_win = 3, mg_lose = 4,
    mg_cleanup = 5, mg_swap = 6,
}

BURGER_BOMB = {
    love.graphics.newImage("microgames/burger_bomb/bb_1.png"),
    love.graphics.newImage("microgames/burger_bomb/bb_2.png"),
    love.graphics.newImage("microgames/burger_bomb/bb_3.png"),
    love.graphics.newImage("microgames/burger_bomb/bb_4.png")
}

function MICROGAME:new(game_name, command, duration)
    return {
        -- functions
        init = function() end, -- load images, new variables, etc
        update = function() end, -- update variables and stuff
        draw = function() end, -- display things to the screen
        cleanup = function() end, -- unload everything that was loaded in
        -- other/misc variables
        game_name = game_name or "GAME NAME PLACEHOLDER",
        command = command or "COMMAND PLACEHOLDER",

        -- timing
        duration = duration or 2.5,
        counter = 0, -- delta time/frame counter
        mg_state = MICRO_STATES.mg_init,
        bomb_state = 1,
        init_ran = false,
        win = false,

        -- AUDIO!
        win_sfx_path = "PLACEHOLDER",
        win_sfx = nil,

        lose_sfx_path = "PLACEHOLDER",
        lose_sfx = nil,

        playing_music_path = "PLACEHOLDER",
        playing_music = nil,

        mouse_state = 1,
        mouse_rotation = 0,
    }
end

return MICROGAME
