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
    TaskManager:update()
    love.graphics.setColor({1, 1, 1, 1})
    for k, v in pairs(Graphics.Main.Layers) do
        
        love.graphics.draw(v.canvas, v.x, v.y)
    end
end