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

return hook