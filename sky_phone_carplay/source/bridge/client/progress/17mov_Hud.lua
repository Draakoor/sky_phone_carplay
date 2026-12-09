CarplayBridge.progressbars['17mov_Hud'] = {
    resource = '17mov_Hud',
    run = function(data, resource)
        return CarplayBridge.awaitProgress(data.duration, function(finish)
            return exports[resource]:StartProgress(CarplayBridge.progressAction(data), nil, nil,
                function(cancelled) finish(not cancelled) end)
        end)
    end
}
