CarplayBridge.notifications.qbox = {
    resource = 'qbx_core',
    show = function(data)
        local kind = data.type == 'info' and 'inform' or data.type
        exports.qbx_core:Notify({ text = data.title, caption = data.message }, kind, data.duration)
    end
}
