CarplayBridge.notifications['msk_core'] = {
    resource = 'msk_core',
    show = function(data)
        exports.msk_core:Notification({ title = data.title, message = data.message, type = data.type, duration = data.duration })
    end
}
