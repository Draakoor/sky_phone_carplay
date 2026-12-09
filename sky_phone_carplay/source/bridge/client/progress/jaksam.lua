CarplayBridge.progressbars.jaksam = {
    resource = { 'robberies_creator', 'jobs_creator', 'drugs_creator' },
    run = function(data, resource)
        TriggerEvent(resource .. ':startProgressBar', data.duration, data.label)
        Wait(data.duration)
        return GetResourceState(resource) == 'started'
    end
}
