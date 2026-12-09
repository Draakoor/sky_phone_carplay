CarplayBridge.notifications['ZSX_UIV2'] = {
    resource = 'ZSX_UIV2',
    show = function(data)
        exports.ZSX_UIV2:Notification(data.title, data.message, CarplayBridge.notificationIcon(data.type), data.duration)
    end
}
