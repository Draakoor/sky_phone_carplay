CarplayBridge.notifications.mythic_notify = {
    resource = 'mythic_notify',
    show = function(data)
        local kind = (data.type == 'info' or data.type == 'warning') and 'inform' or data.type
        exports.mythic_notify:DoCustomHudText(kind, CarplayBridge.notificationText(data), data.duration)
    end
}
