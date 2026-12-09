CarplayBridge.notifications['zenit_hud'] = {
    resource = 'zenit_hud',
    show = function(data)
        exports.zenit_hud:showNotify(data.title, data.message, data.type, data.duration)
    end
}
