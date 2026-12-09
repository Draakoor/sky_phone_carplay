CarplayBridge.progressbars.qb = {
    resource = 'progressbar',
    run = function(data)
        if exports.progressbar:isDoingSomething() then return false end
        return CarplayBridge.exportProgress('progressbar', data)
    end
}
