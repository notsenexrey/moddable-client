function love.load()
    local function loadmodule(packetName, ...)
        local module = {}
        for _, name in ipairs({...}) do
            module[name] = require('classes/' .. packetName .. '/' .. name)
        end
        return module
    end

    md5 = require('md5')
    socket = require('socket')

    TaskManager = require('workaround/backgroundDownload')
    Packet = loadmodule('packet', 'Header', 'Controller', 'PacketBase', 'MessageDecomposer', 'MessageBuilder')
    Session = loadmodule('session', 'Session')
    Graphics = loadmodule('graphics', 'Main')
    UserInput = loadmodule('userinput', 'ScancodeAdapter', 'Handler')

    Session.Session:initialize()
    Session.Session:login('34111', '1')
end

function love.keypressed(key, scancode, isrepeat)
    if isrepeat then return end
    UserInput.Handler:keyboard(scancode, true)
 end

 function love.keyreleased(key, scancode)
    UserInput.Handler:keyboard(scancode, false)
 end

function love.update(dt)
    if Session.Session.isLoggedIn then
        local code, resp = Session.Session:tick(dt)
        
        if resp then
            Graphics.Main:process(resp)
        end
    end
    TaskManager:update()
end

local IGNORE_OFFSET = {
    [2] = true,
    [3] = true,
    [4] = true,
    [65001] = true,
    [65535] = true
}
function love.draw()
    local font = love.graphics.getFont()
    for layerId, layer in pairs(Graphics.Main.Layers) do
        love.graphics.setColor({1, 1, 1, 1})
        love.graphics.draw(layer.canvas, layer.x, layer.y)

        for textId, textContent in pairs(layer.textList) do
            love.graphics.setColor(textContent.color)
            
            local text = love.graphics.newText(font, textContent.string)
            local x, y = textContent.x, textContent.y
            if not IGNORE_OFFSET[textId] then
                x, y = x - text:getWidth() * .5, y - text:getHeight() - text:getHeight() * (textContent.shift + 1)
            end
            love.graphics.draw(text, x, y)
        end
    end
end