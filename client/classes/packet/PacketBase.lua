local function stringifyTable(t, indent, lstr)
    lstr = lstr or ""
    indent = indent or 0
    local spaces = string.rep("  ", indent)
    for key, value in pairs(t) do
        if type(value) == "table" then
            lstr = lstr .. '\n' .. spaces .. key .. " = {"
            lstr = lstr .. '\n' .. stringifyTable(value, indent + 1, lstr)
            lstr = lstr .. '\n' .. spaces .. "}"
        else
            lstr = lstr .. '\n' .. spaces .. key .. " = " .. tostring(value)
        end
    end
    return lstr
end

local Base = {}
Base._CLASS = Base
Base._INSTANCEMETA = {
    __index = Base._CLASS,
    __tostring = function (self)
        if not self.content then
            return '[PacketBase NotInitialized]'
        end
        if not self.parsed then
            return '[PacketBase NotParsed]'
        end
        if self.parsed.data.render then
            local renderCmds = self.parsed.data.render and #self.parsed.data.render or 0
            return ('[PacketBase render:%i]'):format(renderCmds)
        end
        return ('[PacketBase %s]'):format(stringifyTable(self.parsed.data, 1))
    end
}
Base._META = {
    __call = function (self, controller, header)
        local PacketBaseInstance = {controller = controller, header = header}
        setmetatable(PacketBaseInstance, self._INSTANCEMETA)
        return PacketBaseInstance
    end
}

function Base:read()
    local header = self.header
    local connection = self.controller.connection
    local content, err = connection:receive(header:getPacketLength())
    if not content then
        print('failed reading socket stream', err)
        return
    end
    self.content = content
    self:decompress()
    return self
end

function Base:compress()
    local header = self.header
    if header.compressedFlag then
        return self.content
    else
        self.content = love.data.compress('string', 'zlib', self.content)
        header.compressedFlag = true
        header.length = #self.content
        return self.content
    end
end

function Base:decompress()
    local header = self.header
    if header.compressedFlag then
        self.content = love.data.decompress('string', 'zlib', self.content)
        header.compressedFlag = false
        header.length = #self.content
        return self.content
    else
        return self.content
    end
end

function Base:getPacketLength()
    return self.header:getPacketLength()
end

function Base:parseContent()
    local l, parsed = Packet.MessageDecomposer.DataTypes.ReadCommand(self.content, 1, Packet.MessageDecomposer.WindowMessages)
    if not l then return false end
    self.parsed = parsed
    return true
end

setmetatable(Base, Base._META)
return Base