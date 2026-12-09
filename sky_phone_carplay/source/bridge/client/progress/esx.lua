CarplayBridge.progressbars.esx = {
    resource = 'esx_progressbar',
    run = function(data)
        return CarplayBridge.awaitProgress(data.duration, function(finish)
            return exports.esx_progressbar:Progressbar(data.label, data.duration, {
                FreezePlayer = data.disable.move,
                animation = { type = 'anim', dict = data.anim.dict, lib = data.anim.clip },
                onFinish = function() finish(true) end,
                onCancel = function() finish(false) end
            })
        end)
    end
}
