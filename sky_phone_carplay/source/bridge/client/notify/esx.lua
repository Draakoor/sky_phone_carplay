CarplayBridge.notifications.esx = {
    resource = 'es_extended',
    show = function(data)
        local core = exports.es_extended:getSharedObject()
        core.ShowNotification(data.message, data.type, data.duration, data.title)
    end
}
