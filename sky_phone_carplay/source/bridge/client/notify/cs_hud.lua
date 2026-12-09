CarplayBridge.notifications['cs_hud'] = {
    resource = 'cs_hud',
    show = function(data)
        local kind = (data.type == 'info' or data.type == 'warning') and 'primary' or data.type
        exports.cs_hud:Alert(data.title, data.message, data.duration, kind)
    end
}
