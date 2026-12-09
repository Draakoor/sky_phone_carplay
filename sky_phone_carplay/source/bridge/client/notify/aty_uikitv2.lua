CarplayBridge.notifications['aty_uikitv2'] = {
    resource = 'aty_uikitv2',
    show = function(data)
        exports.aty_uikitv2:AddNotify({ title = data.title, message = data.message, type = data.type, duration = data.duration })
    end
}
