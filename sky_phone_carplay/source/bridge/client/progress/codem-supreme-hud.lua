CarplayBridge.progressbars['codem-supreme-hud'] = {
    resource = 'codem-supreme-hud',
    run = function(data, resource)
        local hud = exports[resource]
        if hud:isDoingSomething() then return false end
        return CarplayBridge.awaitProgress(data.duration, function(finish)
            return hud:Progress({ label = data.label, duration = data.duration, canCancel = data.canCancel },
                function() finish(true) end, function() finish(false) end)
        end)
    end
}
