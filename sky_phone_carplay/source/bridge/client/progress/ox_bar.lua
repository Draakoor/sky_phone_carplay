CarplayBridge.progressbars.ox_bar = {
    resource = 'ox_lib',
    run = function(data)
        if lib.progressActive() then return false end
        return lib.progressBar(data)
    end
}
