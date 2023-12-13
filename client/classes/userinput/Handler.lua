local Handler = {
    keyboard = function(self, key, isPressed)
        local MessageBuilder = Packet.MessageBuilder
        local actions = MessageBuilder.KEYBOARD_ACTION
        local packet = MessageBuilder:packUserInput(isPressed and {
            MessageBuilder:createUserInput(Packet.MessageBuilder.ENUM_INPUT.KEYBOARD, actions.PRESSED, key)
        } or {
            MessageBuilder:createUserInput(Packet.MessageBuilder.ENUM_INPUT.KEYBOARD, actions.RELEASED, key)
        })
        Packet.Controller:send(packet)
    end
}

return Handler