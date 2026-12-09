CarplayBridge.notifications['lation_ui'] = {
    resource = 'lation_ui',
    show = function(data)
        exports.lation_ui:notify({ title = data.title, message = data.message, type = data.type, duration = data.duration })
    end
}
