CarplayBridge.progressbars.ZSX_UIV2 = {
    resource = 'ZSX_UIV2',
    run = function(data)
        local controls = {
            disable_walk = data.disable.move,
            disable_driving = data.disable.car,
            disable_mouse = data.disable.mouse or false,
            disable_combat = data.disable.combat
        }
        return CarplayBridge.awaitProgress(data.duration, function(finish)
            return exports.ZSX_UIV2:ProgressBar('fas fa-wrench', data.label, data.duration,
                function() finish(true) end, function() finish(false) end, data.canCancel, controls, data.anim)
        end)
    end
}
