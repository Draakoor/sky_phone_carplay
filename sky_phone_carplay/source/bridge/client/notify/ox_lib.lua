CarplayBridge.notifications.ox_lib = {
    resource = 'ox_lib',
    show = function(data)
        local kind = data.type == 'info' and 'inform' or data.type
        lib.notify({ title = data.title, description = data.message, type = kind, duration = data.duration })
    end
}
