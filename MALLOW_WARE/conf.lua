function love.conf(t)
    t.window.fullscreen = false
    t.window.title = "MAL-WARE! (PC port)"
    t.window.width = 1280 
    t.window.height = 720

    t.window.resizable = false

    -- "setting unused modules to false is encouraged" says the love2d documentation
    t.modules.joystick = false
    t.modules.physics = false

    -- identity for saving leaderboard files
    t.identity = "MAL-WARE!"
end
