CarplayBridge.notifications['aty_ui'] = {
    resource = 'aty_ui',
    show = function(data)
        local kind = data.type == 'warning' and 'info' or data.type
        local ui = exports.aty_ui:GetAtyUI()
        ui.sendNotify(data.title, data.message, kind, data.duration)
    end
}
