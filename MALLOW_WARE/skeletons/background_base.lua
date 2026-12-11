-- to make it easier for scrolling backgrounds
BACKGROUND = {}
BACKGROUND.__index = BACKGROUND

-- setting a metatable is another way to do classes
function BACKGROUND:new(image, speed)
    local bg = {
        image = image,
        speed = speed or 200,
        x = 0,
        width = image:getWidth(),
        height = image:getHeight()
    }
    return setmetatable(bg, self)
end

function BACKGROUND:update(dt)
    self.x = self.x - self.speed * dt
    -- once the first sprite leaves the screen, reset it
    if self.x <= -self.width then
        self.x = self.x + self.width
    end
end

function BACKGROUND:draw()
    love.graphics.draw(self.image, self.x, 0)
    love.graphics.draw(self.image, self.x + self.width, 0)
end

return BACKGROUND