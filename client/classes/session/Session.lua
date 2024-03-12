local Session = {}
Session._META = {
    __tostring = function (self)
        return '[Session]'
    end
}

function Session:initialize()
    local connection = socket.tcp()

    if not connection then
        print('failed creating a tcp connection')
        return
    end

    connection:settimeout(10)
    local status, err = connection:connect('192.99.201.128', 21103)
    if err then
        print('failed connecting to aberoth server')
        return false
    end
    connection:setoption('tcp-nodelay', true)

    print('connection established')
    self.connection = connection
    return true
end

function Session:login(name, password)
    local loginString = table.concat({
        '%s', 'encryptMD5', -- login/pass
        '0', -- widescreen
        '1', '1', -- proportions w / h
        '14', -- font,
        'Windows 10 10.0 amd64', -- architecture
        '1.8.0_321 Oracle Corporation (Stand Alone):JGVAFLNCEh131355724551265', -- environment
        'true', -- is java client? if false -> js
        'true', -- hardware acceleration
        '\x2d\x31\x30\x34\x38\x35\x37\x36', -- i've no clue the hell is this
        'true', -- signature
    }, '\x00') .. '\x00'

    local connection = self.connection
    local err, msg = connection:send(loginString:format(name))
    if not err then
        print('err while logging in', msg)
        return false
    end

    local function readFollowingMessage(connection)
        local message = ''
        local byte = connection:receive(1)
        while byte and byte ~= '\x00' do
            message = message .. byte
            byte = connection:receive(1)
        end
        return message
    end

    local loginCode = string.byte(connection:receive(1))

    -- hashing password
    if loginCode == 5 then
        print('salting password')
        local salt = readFollowingMessage(connection)
        local saltedPassword = love.data.encode("string", "hex", love.data.hash('md5', password .. salt))
        connection:send(saltedPassword)
        connection:send('\x00')
        loginCode = string.byte(connection:receive(1))
    end

    -- 2fa
    if loginCode == 6 then
        local message = readFollowingMessage(connection)
    end

    if loginCode == 0 then
        local failReason = readFollowingMessage(connection)
        print('Error on login:', failReason)
    elseif loginCode == 1 then
        print('successfully logged in ' .. name)
        connection:receive(1)
        self.username = name
        connection:send('\x00')
        self:setupController()
        self.isLoggedIn = true
    elseif loginCode == 2 then
        local shouldBeShown = readFollowingMessage(connection)
        print(shouldBeShown)
    elseif loginCode == 3 then
        local fullServerMessage = readFollowingMessage(connection)
        self:shutdown()
    elseif loginCode == 4 then
        local fullServerMessage = readFollowingMessage(connection)
        self:shutdown()
    else
        print('unhandled login code')
        self:shutdown()
    end
end

local codes = Packet.Controller.States
function Session:setupController()
    self.connection:settimeout(0.5)
    self.controller = Packet.Controller(self.connection)
end

local stateMessage = {
    [codes.CLOSED] = 'connection has been closed',
    [codes.ERROR] = 'error: %s',
    [codes.TIMEOUT] = 'timed out receiving func'
}

-- todo: implement some hook module like in gmod with hooks like: predraw, ondraw (may supress rendering), postdraw
function Session:tick(dt)
    local code, resp = self.controller:read(dt)
    -- print(code, resp)
    if code == codes.CLOSED or code == codes.ERROR or code == codes.TIMEOUT then
        print(stateMessage[code]:format(tostring(resp)))
        return code, nil
    end
    
    return code, resp
end

function Session:shutdown()
    if not self.isLoggedIn then return end
    print('shutting down the connection')
    self.isLoggedIn = false
    self.connection:shutdown()
end

setmetatable(Session, Session._META)
return Session