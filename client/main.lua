function string:split( inSplitPattern, outResults )
    if not outResults then
      outResults = { }
    end
    local theStart = 1
    local theSplitStart, theSplitEnd = string.find( self, inSplitPattern, theStart )
    while theSplitStart do
      table.insert( outResults, string.sub( self, theStart, theSplitStart-1 ) )
      theStart = theSplitEnd + 1
      theSplitStart, theSplitEnd = string.find( self, inSplitPattern, theStart )
    end
    table.insert( outResults, string.sub( self, theStart ) )
    return outResults
end

function love.load()
    local function loadmodule(packetName, ...)
        local module = {}
        for _, name in ipairs({...}) do
            module[name] = require('classes/' .. packetName .. '/' .. name)
        end
        return module
    end

    socket = require('socket')

    TaskManager = require('workaround/backgroundDownload')
    hook = require('workaround/hooks')
    PluginHandler = require('plugins/loader')
    Packet = loadmodule('packet', 'Header', 'Controller', 'PacketBase', 'MessageDecomposer', 'MessageBuilder')
    Session = loadmodule('session', 'Session')
    Graphics = loadmodule('graphics', 'Main')
    UserInput = loadmodule('userinput', 'ScancodeAdapter', 'Handler')

    PluginHandler:initialize()
    Session.Session:initialize()
    Session.Session:login('34111', '1')
end

local KEYBOARD_REDIRECT_KEYS = {
    ['return'] = true,
    ['backspace'] = true,
}
function love.keypressed(key, scancode, isrepeat)
    if isrepeat then return end
    UserInput.Handler:keyboard(UserInput.ScancodeAdapter(scancode), Packet.MessageBuilder.KEYBOARD_ACTION.PRESSED)
    if KEYBOARD_REDIRECT_KEYS[key] then
        UserInput.Handler:keyboard(UserInput.ScancodeAdapter(scancode), Packet.MessageBuilder.KEYBOARD_ACTION.TYPED)
    end
end

function love.keyreleased(key, scancode)
    UserInput.Handler:keyboard(UserInput.ScancodeAdapter(scancode), Packet.MessageBuilder.KEYBOARD_ACTION.RELEASED)
end

function love.textinput(t)
    UserInput.Handler:keyboard(t, Packet.MessageBuilder.KEYBOARD_ACTION.TYPED)
end

function love.mousepressed(x, y, button)
    UserInput.Handler:mouse(button, Packet.MessageBuilder.MOUSE_ACTION.DOWN, x, y)
end

function love.mousereleased(x, y, button)
    UserInput.Handler:mouse(button, Packet.MessageBuilder.MOUSE_ACTION.UP, x, y)
end

function love.update(dt)
    if Session.Session.isLoggedIn then
        local code, resp = Session.Session:tick(dt)
        
        if resp then
            Graphics.Main:process(resp)
        end
        UserInput.Handler:heartbeat()
    end
    TaskManager:update()
    PluginHandler:tryHotReload()
end

local IGNORE_OFFSET = {
    [2] = true,
    [3] = true,
    [4] = true,
    [65001] = true,
    [65535] = true
}

local function clamp(x, min, max)
    return math.max(math.min(x, max), min)
end

local color_white = {1,1,1,1}
local color_black = {0,0,0,1}
local function drawShadowedText(font, text, x, y, color, ax, ay)
    local textObj = love.graphics.newText(font, text)
    
    ax = ax or 0
    ay = ay or 0

    x = math.floor(x - textObj:getWidth() * ax)
    y = math.floor(y - font:getHeight() * ay)

    x = clamp(x, 5, Graphics.Main.Layers[0].w - textObj:getWidth() - 5)
    y = clamp(y, 5, Graphics.Main.Layers[0].h - textObj:getHeight() - 5)

    love.graphics.setColor(color_black)

    love.graphics.draw(textObj, x - 1, y - 1)
    love.graphics.draw(textObj, x - 0, y - 1)
    love.graphics.draw(textObj, x + 1, y - 1)

    love.graphics.draw(textObj, x - 1, y)
    love.graphics.draw(textObj, x + 1, y)

    love.graphics.draw(textObj, x - 1, y + 1)
    love.graphics.draw(textObj, x - 0, y + 1)
    love.graphics.draw(textObj, x + 1, y + 1)

    love.graphics.setColor(color or color_white)
    love.graphics.draw(textObj, x, y)
end

function love.draw()
    love.graphics.setBlendMode("alpha", "alphamultiply")
    local font = love.graphics.getFont()
    local textHeight = font:getHeight()
    for layerId, layer in pairs(Graphics.Main.Layers) do
        love.graphics.setColor({1, 1, 1, 1})
        love.graphics.draw(layer.canvas, layer.x, layer.y)
        for textId, textContent in pairs(layer.textList) do
            local x, y = layer.x + textContent.x, layer.y + textContent.y
            if IGNORE_OFFSET[textId] then
                drawShadowedText(font, textContent.string, x, y, textContent.color, 0, textContent.shift)
            else
                local splittedText = textContent.string:split('\n')
                for lineId, lineString in ipairs(splittedText) do
                    drawShadowedText(font, lineString, x, y, textContent.color, 0.5, #splittedText - lineId + textContent.shift + 2) 
                end
            end
        end
    end
end