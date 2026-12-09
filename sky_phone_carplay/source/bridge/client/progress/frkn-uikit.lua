CarplayBridge.progressbars['frkn-uikit'] = {
    resource = 'frkn-uikit',
    run = function(data, resource)
        local action = CarplayBridge.progressAction(data)
        return CarplayBridge.awaitProgress(data.duration, function(finish)
            return exports[resource]:Progressbar('progressbar-1', action.label, action.duration,
                action.useWhileDead, action.canCancel, action.controlDisables, action.animation, {}, {},
                function() finish(true) end, function() finish(false) end)
        end)
    end
}
