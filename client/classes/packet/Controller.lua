-- Class
local Controller = {}
Controller._CLASS = Controller
Controller._INSTANCEMETA = {
    __index = Controller._CLASS,
    __tostring = function (self)
        return '[PacketController NotInitialized]'
    end
}
Controller._META = {
    __call = function(self, connection)
        local ControllerInstance = {connection = connection, _connection = {connection}}
        setmetatable(ControllerInstance, self._INSTANCEMETA)
        return ControllerInstance
    end,
}

function printTable(t, indent)
    indent = indent or 0
    local spaces = string.rep("  ", indent)

    for key, value in pairs(t) do
        if type(value) == "table" then
            print(spaces .. key .. " = {")
            printTable(value, indent + 1)
            print(spaces .. "}")
        else
            print(spaces .. key .. " = " .. tostring(value))
        end
    end
end

Controller.States = {
    CLOSED = 0,
    TIMEOUT = 1,
    EMPTY = 2,
    ERROR = 3,
    SUCCEED = 4
}

function Controller:read()
    local read, _, __ = socket.select(self._connection, nil, 0)
    if #read == 0 then return self.States.EMPTY, 'No answer' end

    local header = Packet.Header(self)
    header, err = header:read()
    if err == 'closed' then return self.States.CLOSED, 'Connection was closed' end
    if err then return self.States.ERROR, err end
    
    local packet = Packet.PacketBase(self, header)
    if not packet:read() then
        return self.States.ERROR, 'failed reading packet'
    end
    packet:parseContent()

    return self.States.SUCCEED, packet
end

function Controller:send(commands)

end

setmetatable(Controller, Controller._META)
return Controller