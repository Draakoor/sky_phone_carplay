CarplayBridge.progressbars.prism_uipack = {
    resource = 'prism_uipack',
    run = function(data)
        if exports.prism_uipack:ProgressActive() then return false end
        return exports.prism_uipack:ProgressBar(data)
    end
}
