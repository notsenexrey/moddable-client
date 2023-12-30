local Handler = {
    keyboard = function(self, key, action)
        local MessageBuilder = Packet.MessageBuilder
        local packet = MessageBuilder:packUserInput(isPressed and {
            MessageBuilder:createUserInput(Packet.MessageBuilder.ENUM_INPUT.KEYBOARD, action, key)
        } or {
            MessageBuilder:createUserInput(Packet.MessageBuilder.ENUM_INPUT.KEYBOARD, action, key)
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