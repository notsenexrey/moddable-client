local hook = {
    list = {}
}

function hook.add(eventName, hookName, callback)
    local list = hook.list
    local events = list[eventName] or {}
    events[hookName] = callback
    list[eventName] = events
end

function hook.call(eventName, ...)
    local events = hook.list[eventName]
    if not events then return end
    for hookName, hookCallback in next, events do
        hookCallback(...)
    end
end

function hook.remove(eventName, hookName)
    local list = hook.list
    local event = list[eventName]
    if event and event[hookName] then
        event[hookName] = nil
    end
end

return hook