CarplayBridge.notifications.qb = {
    resource = 'qb-core',
    show = function(data)
        local core = exports['qb-core']:GetCoreObject()
        local kind = data.type == 'info' and 'primary' or data.type
        core.Functions.Notify({ text = data.title, caption = data.message }, kind, data.duration)
    end
}
