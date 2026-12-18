require("skeletons.level_base")

local ASSETS = "levels/intro_level/microgames/press/assets/"

IMPORTED_PRESS = require("levels.intro_level.microgames.press.press")
IMPORTED_VOYAGE = require("levels.intro_level.microgames.voyage.voyage")
IMPORTED_BONK = require("levels.intro_level.microgames.odd.odd")
IMPORTED_PET = require("levels.intro_level.microgames.pet.pet")
IMPORTED_FIND = require("levels.intro_level.microgames.find.find")
IMPORTED_PLATFORMER = require("levels.intro_level.microgames.platformer.platformer")
-- removed platformer until i get THAT under control
-- i fixed voyage though so there's that
ALL_MG = {PRESS, VOYAGE, BONK, FIND, PET}

-- slaps together two paths
local function img(path)
    return love.graphics.newImage(ASSETS .. path)
end

local function numbered(folder, name, count)
    local frames = {}
    for i = 1, count do
        frames[i] = img(folder .. "/" .. name .. "_" .. i .. ".png")
    end
    return frames
end

local intro = LEVEL:new({
    microgames = ALL_MG,

    lives = 4,
    speeds = {1.0, 1.20, 1.30},
    zooms = {1.0, 1.25, 1.35},
    points_per_speedup = 3,
    intermission_music_audio_path = "levels/intro_level/general_assets/intermission.wav",
    game_over_music_audio_path = "general_assets/audio/game_over/game_over.wav",

    load = function()
        local sidewalk = img("background/sidewalk.png")
        return {
            sky = img("background/sky.png"),
            ground_height = sidewalk:getHeight(),
            heart = img("lives/burger.png"),
            layers = {
                { 
                    image = img("background/storefronts.png"),
                    speed = 50 },
                { 
                    image = sidewalk, 
                    speed = 100 
                },
            },

            characters = {
                {
                    frames = numbered("characters/mallow", "mallow", 4),
                    frame_time = 0.15,
                    x = function(zoom) return 450 * zoom end,
                },
                {
                    frames = numbered("characters/big_moneys", "big_moneys", 6),
                    frame_time = 0.15,
                    slow_frames = { [2] = true, [4] = true }, -- lingering frames
                    slow_time = 0.20,
                    x = function(zoom) return 1500 / zoom end,
                },
            },
        }
    end,
})

return intro
