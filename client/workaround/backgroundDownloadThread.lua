local taskId, writeChannel, readChannel = ...
print(taskId, writeChannel, readChannel)
local https = require('https')

local _print = print
local function print(...)
    _print('[Task#' .. taskId .. ']', ...)
end

local task = readChannel:demand(10)

if not task then
    print('Failed receiving a download URL. Thread will be terminated.')
    return
end

local url = task.url
local saveAs = task.name

local code, body, headers = https.request(url, { method = 'GET' })

if code == 200 then
    print('Successfully downloaded ' .. url)
    if saveAs then
        local file = io.open('client/cache/' .. saveAs, 'wb')
        file:write(body)
        file:close()
    end
    writeChannel:push({ id = taskId, succeed = true, code = code })
else
    print('Failed downloading a sound ' .. url)
    writeChannel:push({ id = taskId, succeed = false, code = code })
end