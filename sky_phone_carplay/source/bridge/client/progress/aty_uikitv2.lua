CarplayBridge.progressbars.aty_uikitv2 = {
    resource = 'aty_uikitv2',
    run = function(data)
        local action = CarplayBridge.progressAction(data)
        action.anim = { dict = data.anim.dict, name = data.anim.clip, flag = action.animation.flags }
        action.animation = nil
        return CarplayBridge.awaitProgress(data.duration, function(finish)
            return exports.aty_uikitv2:StartProgress(action, function(success) finish(success == true) end)
        end)
    end
}
