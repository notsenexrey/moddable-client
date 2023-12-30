local Handler = {
    keyboard = function(self, key, isPressed)
        local MessageBuilder = Packet.MessageBuilder
        local actions = MessageBuilder.KEYBOARD_ACTION
        local initialKey = key
        local adaptedKey = UserInput.ScancodeAdapter(key)
        local packet = MessageBuilder:packUserInput(isPressed and {
            MessageBuilder:createUserInput(Packet.MessageBuilder.ENUM_INPUT.KEYBOARD, actions.PRESSED, adaptedKey)
        } or {
            MessageBuilder:createUserInput(Packet.MessageBuilder.ENUM_INPUT.KEYBOARD, actions.RELEASED, adaptedKey)
        })
        Packet.Controller:send(packet)
    end,

    lastBeat = 0,
    heartbeatCooldown = 30,
    heartbeat = function(self)
        if love.timer.getTime() - self.lastBeat <= self.heartbeatCooldown then return end
        print('heartbeat')
        self.lastBeat = love.timer.getTime()
        Packet.Controller:send(Packet.MessageBuilder:heartbeat())
    end,
}

return Handler