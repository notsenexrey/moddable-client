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
    local callbackReturns = {}
    for hookName, hookCallback in next, events do
        callbackReturns[hookName] = { hookCallback(...) }
    end
    return callbackReturns
end

return hook