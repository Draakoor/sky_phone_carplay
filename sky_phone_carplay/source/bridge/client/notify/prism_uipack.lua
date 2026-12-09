CarplayBridge.notifications['prism_uipack'] = {
    resource = 'prism_uipack',
    show = function(data)
        exports.prism_uipack:Notify({ title = data.title, description = data.message, type = data.type, duration = data.duration })
    end
}
