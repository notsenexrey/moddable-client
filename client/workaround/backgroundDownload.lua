local TaskManager = {
    queue = {},
    queued_urls = {},
    lastId = 0,
    read = love.thread.newChannel(),
    create = function(self, url, saveAs, onSucceed, onFailed)
        if self:isQueued(url) then return end
        self.lastId = self.lastId + 1
        local task = {
            id = self.lastId,
            url = url,
            read = self.read,
            write = love.thread.newChannel(),
            thread = love.thread.newThread('workaround/backgroundDownloadThread.lua'),
            onSucceed = onSucceed,
            onFailed = onFailed
        }
        self.queue[self.lastId] = task
        self.queued_urls[url] = true
        task.thread:start(task.id, task.read, task.write)
        task.write:push({
            url = task.url,
            name = saveAs
        })
    end,
    isQueued = function(self, url)
        return self.queued_urls[url]
    end,
    pull = function(self)
        local buffer = self.read:pop()
        if not buffer then return end

        local taskId = buffer.id
        local succeed = buffer.succeed
        local code = buffer.code
        local task = self.queue[taskId]

        print('Pulled a message from ' .. taskId .. '. Succeed: ' .. (succeed and 'yes' or 'no'))
        
        local callback = succeed and task.onSucceed or task.onFailed
        callback(buffer)

        self.queue[task.id] = nil
        self.queued_urls[task.url] = nil

        return true
    end,
    update = function(self)
        while self:pull(task) do end
    end
}

return TaskManager