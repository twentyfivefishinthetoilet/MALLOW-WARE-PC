function love.conf(t)
    t.window.fullscreen = false
    t.window.title = "MAL-WARE! (PC port)"
    t.window.width = 1920 
    t.window.height = 1080

    -- "setting unused modules to false is encouraged" says the love2d documentation
    t.modules.joystick = false
    t.modules.physics = false

    -- identity for saving leaderboard files
    t.identity = "MAL-WARE!"
end