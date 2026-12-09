CarplayBridge.progressbars.lation_ui = {
    resource = 'lation_ui',
    run = function(data)
        if exports.lation_ui:progressActive() then return false end
        return exports.lation_ui:progressBar(data)
    end
}
