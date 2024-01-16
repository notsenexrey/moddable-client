local PluginHandler = {
    rootPath = 'plugins/',
    -- [pluginName] = lastChange
    plugins = {},
    fetch = function(self)
        local files = love.filesystem.getDirectoryItems(self.rootPath)
        for k, v in ipairs(files) do
            local filedata = love.filesystem.getInfo(self.rootPath .. v)
            if v ~= 'loader.lua' and filedata and filedata.type == 'file' then
                self.plugins[v] = filedata.modtime or 0
            end
        end
        return self.plugins
    end,
    LOAD_STATUSES = {
        READ_CODE_ERROR = 1,
        READ_FILE_ERROR = 2,
        EXEC_ERROR = 3,
        SUCCESS = 4
    },
    load = function(self, name)
        local sc = self.LOAD_STATUSES
        local pluginFilePath = self.rootPath .. name
        local chunk
        do -- safe reading code
            local isSucceed, err
            isSucceed, chunk, err = pcall(love.filesystem.load, pluginFilePath)
            if not isSucceed then
                return sc.READ_CODE_ERROR, chunk
            end
            if not chunk then
                return sc.READ_FILE_ERROR, err
            end
        end
        do -- safe executing code
            local isSucceed, chunk = pcall(chunk)
            if not isSucceed then
                return sc.EXEC_ERROR, tostring(chunk)
            end
            return sc.SUCCESS, chunk
        end
    end,
    hotReloadRate = 1,
    hotReloadLast = 0,
    tryHotReload = function(self)
        if love.timer.getTime() - self.hotReloadLast < self.hotReloadRate then
            return
        end
        self.hotReloadLast = love.timer.getTime()
        local sc = self.LOAD_STATUSES
        for pluginName, lastEdited in pairs( self.plugins ) do
            local isUpdated, lastFileEdit = self:isUpdated(pluginName)
            if isUpdated then
                local status, err = self:load(pluginName)
                self.plugins[pluginName] = lastFileEdit
                if status == sc.SUCCESS then
                    print('Hotreload succeed ' .. pluginName)
                else
                    print('Hotreload failed ' .. pluginName .. ' with an error code ' .. status .. '\n' .. err)
                end
            end
        end
    end,
    isUpdated = function(self, name)
        local pluginFilePath = self.rootPath .. name
        local filedata = love.filesystem.getInfo(pluginFilePath)
        if not self.plugins[name] or not filedata then
            return false
        end
        return filedata.modtime ~= self.plugins[name], filedata.modtime
    end,
    initialize = function(self)
        self.hotReloadLast = love.timer.getTime()
        local sc = self.LOAD_STATUSES
        for pluginName, lastEdited in pairs( PluginHandler:fetch() ) do
            local status, err = PluginHandler:load(pluginName)
            if status == sc.SUCCESS then
                print('Loaded plugin ' .. pluginName)
            else
                print('Loading plugin failed ' .. pluginName .. ' with an error code ' .. status .. '\n' .. err)
            end
        end
    end
}

return PluginHandler