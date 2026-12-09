local colors = {
    info = '#3b82f6',
    success = '#22c55e',
    error = '#ef4444',
    warning = '#f59e0b'
}

CarplayBridge.notifications.vms_notifyv2 = {
    resource = 'vms_notifyv2',
    show = function(data)
        exports.vms_notifyv2:Notification({
            title = data.title,
            description = data.message,
            time = data.duration,
            color = colors[data.type] or colors.info,
            icon = CarplayBridge.notificationIcon(data.type)
        })
    end
}
