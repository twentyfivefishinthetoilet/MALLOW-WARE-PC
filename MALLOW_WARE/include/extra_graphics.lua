EXTRA_GRAPHICS = {
    better_print = function(text, x, y, font, color, stroke)
        -- defaults
        text = text or "TEXT PLACEHOLDER"
        x = x or 10
        y = y or 10
        font = font or 4
        color = color or {1, 1, 1, 1}
        stroke = stroke or false

        -- theres probably a better way to handle this
        -- ...one that i havent found yet.
        -- you would think you could just for loop your way out of it, right?
        if font == "small" or font == 1 then
            love.graphics.setFont(comic_sans.small)
        elseif font == "medium" or font == 2 then
            love.graphics.setFont(comic_sans.medium)
        elseif font == "large" or font == 3 then
            love.graphics.setFont(comic_sans.large)
        elseif font == "xlarge" or font == 4 then
            love.graphics.setFont(comic_sans.xlarge)
        elseif font == "I WANT BIGGER!" or font == 5 then
            love.graphics.setFont(comic_sans.EVEN_BIGGER)
        else
            error("[better_print] not a valid font (1-4)")
        end

        if stroke then
            love.graphics.setColor(1,1,1,1)
            -- the dumbest but simpliest way to do a text stroke
            love.graphics.print(text, x - 3, y)
            love.graphics.print(text, x, y - 3)
            love.graphics.print(text, x + 3, y)
            love.graphics.print(text, x, y + 3)
        end

        love.graphics.setColor(color[1], color[2], color[3], color[4])
        love.graphics.print(text, x, y)
    end,

    better_image = function(image, x, y, sx, sy, color)
        x = x or 0
        y = y or 0
        color = color or {1, 1, 1, 1}

        love.graphics.setColor(color[1], color[2], color[3], color[4])
        love.graphics.draw(image, x, y, 0, sx, sy, image:getWidth()/2, image:getHeight())
    end,

    set_rainbow = function(timer)
        local r = 0.5 + 0.5 * math.sin(timer)
        local g = 0.5 + 0.5 * math.sin(timer + 2.094)
        local b = 0.5 + 0.5 * math.sin(timer + 4.188)
        
        love.graphics.setColor(r, g, b, 1)
        return {r, g, b, 1}
    end,
    handle_stretch = function(squash_stretch_timer, speed, intensity) 
        local speed = speed or 10
        local intensity = intensity or 0.25 -- ex. 25% size change

        local wave = math.sin(squash_stretch_timer * speed) * intensity
        local sx = 1 + wave
        local sy = 1 - wave

        return sx, sy
    end
}