Player = {
    maxOffset = 4,

    init = function(self, name, id, x, y)
        local isInit = not self.name
        self.name = name or self.name
        self.id = id

        -- absolute mapping
        self.x = 0
        self.y = 0

        -- relative mapping
        self.initX = x
        self.initY = y

        self.cameraOffsetX = 0
        self.cameraOffsetY = 0

        -- lost the absolute position
        self.isLost = false
        self.lastChangedLocation = love.timer.getTime()

        if isInit then
            hook.call('Player_Init', self)
        end
    end,
    isInitialized = function(self)
        return self.name ~= nil
    end,
    move = function(self, offx, offy, isCameraMoved)
        if not self:isInitialized() then return end
        self.x = self.x + offx
        self.y = self.y + offy

        if isCameraMoved then
            self.cameraOffsetX = self.cameraOffsetX + offx
            self.cameraOffsetY = self.cameraOffsetY + offy
        end

        hook.call('Player_Moved', self, offx, offy, isCameraMoved)
    end,

    drawDebugInfo = function(self, x, y)
        local font = love.graphics.getFont()
        if self:isInitialized() then
            for k, v in ipairs {
                'Name: ' .. self.name,
                'ID: ' .. self.id,
                'Relative: ' .. self.x .. ' : ' .. self.y,
                'Absolute: ' .. self.initX .. ' : ' .. self.initY,
                'Last Zone Change: ' .. math.floor( love.timer.getTime() - self.lastChangedLocation ) .. 's ago',
                'Is Lost: ' .. (self.isLost and 'yes' or 'no'),
            } do
                drawShadowedText(font, v, x, y + font:getHeight() * k, {1, 1, 1, 1}, 0, 0)
            end
        end
    end
}

local function isPlayerName(textData)
    for _, clrValue in ipairs(textData.color) do
        if clrValue ~= 1 then return false end
    end
    return true
end

hook.add('onRemoveText', 'trackingPlayer', function(textId, textData)
    -- remove + set -> zone change
    -- set + remove -> update local name id
    if Player:isInitialized() then
        if textId == Player.id then
            Player.id = -1
            Player.cachedTextData = textData
        end
    end
end)

hook.add('onSetText', 'trackingPlayer', function(textId, textData)
    if not isPlayerName(textData) then return end

    if Player:isInitialized() then
        if textData.string == Player.name then
            local oldId = Player.id
            local oldWorldPosition = { x = Player.x, y = Player.y }

            if oldId == -1 then
                Player:init(Session.Session.username, textId, textData.x, textData.y)
                Player.lastChangedLocation = love.timer.getTime()
                hook.call('Player_ChangedLocation', Player, oldWorldPosition.x, oldWorldPosition.y)
            else
                Player.id = textId
            end
        end
    else
        if textData.string == Session.Session.username then
            Player:init(Session.Session.username, textId, textData.x, textData.y)
        end
    end
end)

-- track pixels in each window corner, if changed in #here - ply is lost
hook.add('onMoveText', 'trackingPlayer', function(textId, textData, oldX, oldY)
    if Player:isInitialized() and textId == Player.id then
        local offsetX, offsetY = textData.x - oldX, textData.y - oldY
        -- #here
        if math.abs(offsetX) > Player.maxOffset or math.abs(offsetY) > Player.maxOffset then
            print('lost player\'s position', offsetX, offsetY)
            Player.isLost = true
            hook.call('Player_LostPosition', Player, offsetX, offsetY)
        else
            Player:move(offsetX, offsetY)
        end
    end
end)

hook.add('onCameraMove', 'trackingPlayer', function(ox, oy)
    if Player:isInitialized() then
        Player:move(-ox, -oy, true)
    end
end)

hook.add('PostRenderFrame', 'playerDebug', function()
    Player:drawDebugInfo(10, 40)
end)