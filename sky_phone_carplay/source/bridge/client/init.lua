CarplayBridge = { notifications = {}, progressbars = {} }

local notifyAliases = { default = 'ox_lib', okok_notify = 'okokNotify' }
local progressAliases = { ox = 'ox_bar', mythic = 'mythic_progbar' }
local notifyPriority = {
    'zenit_hud', 'hex_4_hud', 'hex_2_hud', 'hex_1_hud', 'hex_final_hud', 'hex_finalhud_v2',
    'hex_future_hud', 'hex_genesis_hud', 'hex_hud_prem', 'codem-supreme-notification',
    'codem-notification', 'Venice-Notification', '17mov_Hud', 'ZSX_UIV2', 'prims_hud',
    'aty_uikitv2', 'aty_ui', 'risk-notify', 'prism_uipack', 'core_notify', 'cp_notify',
    'rtx_notify', 'vms_notifyv2', 'brutal_notify', 'lation_ui', 'frkn-uikit', 'msk_core',
    'RxNotify', 'okokNotify', 'qs-interface', 'wasabi_notify', 'wasabi_uikit', 'cs_hud',
    'mythic_notify', 'pnotify', 'esx_notify', 'esx', 'qbox', 'qb'
}
local progressPriority = {
    'codem-supreme-hud', 'aty_uikitv2', '17mov_Hud', 'ZSX_UIV2', 'risk-notify', 'lation_ui',
    'prism_uipack', 'frkn-uikit', 'msk_core', 'esx', 'qb', 'mythic_progbar', 'jaksam', 'wasabi', 'hex', 'rprogress'
}
local kindAliases = { inform = 'info', warn = 'warning' }
local icons = {
    info = 'fa-solid fa-circle-info',
    success = 'fa-solid fa-circle-check',
    error = 'fa-solid fa-circle-xmark',
    warning = 'fa-solid fa-triangle-exclamation'
}

local reported = {}
local function report(message)
    if reported[message] then return end
    reported[message] = true
    print('[sky_phone_carplay] ' .. message)
end

local function startedResource(adapter)
    if not adapter then return end
    local resources = adapter.resource
    if type(resources) == 'string' then
        if GetResourceState(resources) == 'started' and (not adapter.available or adapter.available()) then return resources end
        return
    end
    for _, resource in ipairs(resources) do
        if GetResourceState(resource) == 'started' then return resource end
    end
end

local function provider(registry, name, default, aliases, priority)
    if name == 'auto' then
        for _, key in ipairs(priority) do
            local adapter = registry[key]
            local resource = startedResource(adapter)
            if resource then return adapter, resource end
        end
    else
        local adapter = registry[aliases[name] or name or default]
        local resource = startedResource(adapter)
        if resource then return adapter, resource end
        report(('UI provider %q is unavailable. Using %s.'):format(tostring(name), default))
    end
    return registry[default], registry[default].resource
end

function CarplayBridge.notificationText(data)
    return ('%s – %s'):format(data.title, data.message)
end

function CarplayBridge.notificationIcon(kind)
    return icons[kind] or icons.info
end

function CarplayBridge.notify(message, kind)
    local adapter, resource = provider(CarplayBridge.notifications, Config.Notify, 'ox_lib', notifyAliases, notifyPriority)
    local data = { title = 'CarPlay', message = message, type = kindAliases[kind] or kind or 'error', duration = 5000 }
    local ok, err = pcall(adapter.show, data, resource)
    if not ok then
        report(('Notify adapter %q failed: %s'):format(resource, err))
        if resource ~= 'ox_lib' then CarplayBridge.notifications.ox_lib.show(data) end
    end
end

function CarplayBridge.progress(data)
    if IsEntityDead(PlayerPedId()) then return false end
    local adapter, resource = provider(CarplayBridge.progressbars, Config.Progress, 'ox_circle', progressAliases, progressPriority)
    local ok, result = pcall(adapter.run, data, resource)
    if not ok then report(('Progress adapter %q failed: %s'):format(resource, result)) end
    return ok and result == true
end

-- Callback-based providers may refuse a busy action or stop before answering.
function CarplayBridge.awaitProgress(duration, start)
    local pending = promise.new()
    local settled = false
    local function finish(success)
        if settled then return end
        settled = true
        pending:resolve(success)
    end
    if start(finish) == false then finish(false) end
    if not settled then SetTimeout(duration + 5000, function() finish(false) end) end
    return Citizen.Await(pending)
end

function CarplayBridge.progressAction(data)
    return {
        name = 'sky_phone_carplay_install',
        label = data.label,
        duration = data.duration,
        useWhileDead = data.useWhileDead,
        canCancel = data.canCancel,
        controlDisables = {
            disableMovement = data.disable.move,
            disableCarMovement = data.disable.car,
            disableMouse = data.disable.mouse or false,
            disableCombat = data.disable.combat
        },
        animation = { animDict = data.anim.dict, anim = data.anim.clip, flags = data.anim.flag or 1 }
    }
end

function CarplayBridge.exportProgress(resource, data)
    return CarplayBridge.awaitProgress(data.duration, function(finish)
        return exports[resource]:Progress(CarplayBridge.progressAction(data),
            function(cancelled) finish(not cancelled) end)
    end)
end
