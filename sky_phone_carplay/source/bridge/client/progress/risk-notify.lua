CarplayBridge.progressbars['risk-notify'] = {
    resource = 'risk-notify',
    run = function(data, resource)
        return CarplayBridge.awaitProgress(data.duration, function(finish)
            return exports[resource]:startProgress(data.duration, data.label, {
                freeze = data.disable.move,
                anim = { dict = data.anim.dict, lib = data.anim.clip },
                onFinish = function() finish(true) end,
                onCancel = function() finish(false) end
            })
        end)
    end
}
