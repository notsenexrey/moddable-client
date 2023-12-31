local MessageBuilder = {}
MessageBuilder.ENUMS_CMD = {
    USER_INPUT = '\x0e',
    FRAME_RECEIVED = '\x0d', -- Responce to PING_ID_BANDWIDTH_CHECK (won't be implemented)
    CLIENT_STATUS = '\x16'
}
MessageBuilder.ENUM_INPUT = {
    KEYBOARD = '\x10',
    MOUSE = '\x13'
}
MessageBuilder.MOUSE_ACTION = {
    DOWN = '\x00',
    UP = '\x01'
}
MessageBuilder.KEYBOARD_ACTION = {
    PRESSED = '\x00',
    RELEASED = '\x01',
    TYPED = '\x02'
}

local char = string.char
function MessageBuilder.toByte(value)
    return string.char(value)
end

local toByte = MessageBuilder.toByte
function MessageBuilder.toShort(value)
    local b1 = math.floor( value / 256 )
    local b2 = math.floor( value % 256 )
    return toByte(b1) .. toByte(b2)
end

function MessageBuilder:packUserInput(commands)
    local commandListSize = #commands
    local cmd = table.concat({
        -- Command Identificator
        self.ENUMS_CMD.USER_INPUT,
        Graphics.Main.windowId,
        -- Command List Size (3 bytes in big endian format)
        string.char(math.floor( commandListSize / (256^2) ) % 256),
        string.char(math.floor( commandListSize / 256 ) % 256),
        string.char(commandListSize % 256),
        -- Sequence of commands
        table.concat(commands)
    })
    return cmd
end

function MessageBuilder:createUserInput(inputType, ...)
    if inputType == self.ENUM_INPUT.KEYBOARD then
        local action, key = ...
        -- key = string.upper(key)
        local cmd = table.concat({
            self.ENUM_INPUT.KEYBOARD,
            key,
            action
        })
        return cmd
    elseif inputType == self.ENUM_INPUT.MOUSE then
        local x, y, key, isPressed = ...
        local Main = Graphics.Main
        local layerId = Main:getHoveredPanel(x, y)
        local layer = Main.Layers[layerId]
        if layer then
            x = x - layer.x
            y = y - layer.y
        end
        x = math.floor(x)
        y = math.floor(y)
        x = MessageBuilder.toShort(x)
        y = MessageBuilder.toShort(y)
        local cmd = table.concat({
            self.ENUM_INPUT.MOUSE,
            char(layerId),
            char(key),
            isPressed,
            x,
            y
        })
        return cmd
    else
        return
    end
end

local heartbeat = MessageBuilder.toShort(65000)
function MessageBuilder:heartbeat()
    return self.ENUMS_CMD.CLIENT_STATUS .. heartbeat
end

return MessageBuilder