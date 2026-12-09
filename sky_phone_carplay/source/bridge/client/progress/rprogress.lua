CarplayBridge.progressbars.rprogress = {
    resource = 'rprogress',
    run = function(data)
        return CarplayBridge.awaitProgress(data.duration, function(finish)
            return exports.rprogress:Custom({
                Async = true,
                Duration = data.duration,
                Label = data.label,
                canCancel = data.canCancel,
                DisableControls = { Player = data.disable.move, Vehicle = data.disable.car },
                Animation = { animationDictionary = data.anim.dict, animationName = data.anim.clip, flag = 1 },
                onComplete = function(cancelled) finish(not cancelled) end
            })
        end)
    end
}
