CarplayBridge.notifications['wasabi_uikit'] = {
    resource = 'wasabi_uikit',
    show = function(data)
        exports.wasabi_uikit:Notification(data.title, data.message, data.type, data.duration)
    end
}
