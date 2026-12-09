CarplayBridge.progressbars.ox_circle = {
    resource = 'ox_lib',
    run = function(data)
        if lib.progressActive() then return false end
        return lib.progressCircle(data)
    end
}
