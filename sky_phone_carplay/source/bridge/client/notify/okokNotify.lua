CarplayBridge.notifications.okokNotify = {
    resource = 'okokNotify',
    show = function(data)
        exports.okokNotify:Alert(data.title, data.message, data.duration, data.type, true)
    end
}
