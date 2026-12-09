local function supportedVersion()
    local version = GetResourceMetadata('msk_core', 'version', 0) or ''
    local major, minor = version:match('^v?(%d+)%.(%d+)')
    major, minor = tonumber(major), tonumber(minor)
    return major ~= nil and (major > 4 or (major == 4 and minor >= 1))
end

CarplayBridge.progressbars.msk_core = {
    resource = 'msk_core',
    available = supportedVersion,
    run = function(data)
        return exports.msk_core:Progressbar({
            label = data.label,
            duration = data.duration,
            useWhileDead = data.useWhileDead,
            canCancel = data.canCancel,
            disable = data.disable,
            animation = data.anim
        })
    end
}
