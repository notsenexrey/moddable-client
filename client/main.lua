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
    Packet = loadmodule('packet', 'Header', 'Controller', 'PacketBase', 'MessageDecomposer')
    Session = loadmodule('session', 'Session')
    Graphics = loadmodule('graphics', 'Main')

    Session.Session:initialize()
    Session.Session:login('34111', '1')
end

function love.update(dt)
    if Session.Session.isLoggedIn then
        local code, resp = Session.Session:tick(dt)
        
        if resp then
            Graphics.Main:process(resp)
        end
    end
end

function love.draw()
    local font = love.graphics.getFont()
    TaskManager:update()
    for layerId, layer in pairs(Graphics.Main.Layers) do
        love.graphics.setColor({1, 1, 1, 1})
        love.graphics.draw(layer.canvas, layer.x, layer.y)

        for textId, textContent in pairs(layer.textList) do
            love.graphics.setColor(textContent.color)
            
            local text = love.graphics.newText(font, textContent.string)
            love.graphics.draw(text, textContent.x - text:getWidth() * .5, textContent.y - text:getHeight() - text:getHeight() * (textContent.shift + 1))
        end
    end
end