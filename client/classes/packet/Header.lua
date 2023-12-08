-- Class
local Header = {}
Header._CLASS = Header
Header._INSTANCEMETA = {
    __index = Header._CLASS,
    __tostring = function (self)
        local len = self:getPacketLength()
        if not len then
            return '[PacketHeader NotInitialized]'
        end
        local compressedStatus = (self:isCompressed() and '' or 'not ') .. 'compressed'
        return ('[PacketHeader %ib (%s)]'):format(len, compressedStatus)
    end
}
Header._META = {
    __call = function(self, controller)
        local headerInstance = {controller = controller}
        setmetatable(headerInstance, self._INSTANCEMETA)
        return headerInstance
    end,
}

-- Header initialization / reading header from stream
function Header:read()
    local connection = self.controller.connection
    local shit, err, _ = connection:receive(3)
    if not shit and err then
        return nil, err
    end
    local b1, b2, b3 = string.byte(shit, 1, 3)
    local isCompressed = b1 ~= 255
    self.compressedFlag = isCompressed
    self.length = b2 * 256 + b3
    if isCompressed then
        self.length = b1 * (256 ^ 2) + self.length
    end
    return self
end

function Header:getPacketLength()
    return self.length
end

function Header:isCompressed()
    return self.compressedFlag
end

setmetatable(Header, Header._META)
return Header