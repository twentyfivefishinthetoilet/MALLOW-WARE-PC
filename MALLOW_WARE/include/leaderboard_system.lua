-- top 5 local leaderboard system
-- dkajfkdfjdkfj

local json = require("include.json")

local leaderboard_file = "leaderboard.json"
local entrynum = 5
local leaderboard = {}
local new_entry = nil

local function scoresorting(a, b)
    if a.score ~= b.score then
        return a.score > b.score
    end
    return a.lives > b.lives
end

function load_scores()
    leaderboard = {}
    if love.filesystem.getInfo(leaderboard_file) then
        local contents = love.filesystem.read(leaderboard_file)
        local ok, data = pcall(json.decode, contents)
        if ok and type(data) == "table" then
            leaderboard = data
        end
    end
end

function save_score()
    love.filesystem.write(leaderboard_file, json.encode(leaderboard))
end

function add_score(score, lives)
    local entry = {score = score, lives = lives}
    table.insert(leaderboard,entry)
    table.sort(leaderboard, scoresorting)

    new_entry = nil
    for i, e in ipairs(leaderboard) do
        if e == entry then new_entry = i break end
    end

    while #leaderboard > entrynum do
        table.remove(leaderboard)
    end
    if new_entry and new_entry > entrynum then
        new_entry = nil
    end
    save_score()
end

function draw_leaderboard(x,y, color_timer)
    EXTRA_GRAPHICS.better_print("LEADERBOARD!!!", x, y, 4, {EXTRA_GRAPHICS.set_rainbow(color_timer)})
    for i = 1, entrynum do
        local e = leaderboard[i]
        local line = i .. ". " .. (e and (e.score .. "pts, " .. e.lives .. " lives") or "- - -") .. "   "

        if i == new_entry then
            colors = {EXTRA_GRAPHICS.set_rainbow(color_timer)}
            love.graphics.setColor(colors[1], colors[2], colors[3], colors[4])
        else 
            love.graphics.setColor(1,1,1,1)
        end

        EXTRA_GRAPHICS.better_print(line, x, y + 5 + 75 * i, 3, {1,1,1,1})
    end 
    love.graphics.setColor(1,1,1,1)
end