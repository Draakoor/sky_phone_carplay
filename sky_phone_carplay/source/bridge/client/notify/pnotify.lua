local function text(value)
    return value:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;')
end

CarplayBridge.notifications.pnotify = {
    resource = 'pNotify',
    show = function(data)
        local kind = data.type == 'info' and 'information' or data.type
        exports.pNotify:SendNotification({
            text = ('<strong>%s</strong><br>%s'):format(text(data.title), text(data.message)),
            type = kind,
            timeout = data.duration,
            layout = 'centerRight'
        })
    end
}
