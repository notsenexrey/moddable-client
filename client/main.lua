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
    hook.call('Tick', dt)
end

function love.draw()
    hook.call('RenderFrame')
    hook.call('PostRenderFrame')
end