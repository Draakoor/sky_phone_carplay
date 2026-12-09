local cfg = Config.CarPlay
if not cfg.Enabled or not lib then
    RegisterNUICallback('carplayReady', function(_, cb) cb({ ok = true }) end)
    return
end
local prefix = 'sky_phone_carplay:'
local vehicle, netId, driver, radio, visible = 0, nil, 0, nil, false
local camera, cameraMode, autopilot, pilotPed, pilotVehicle, destination
local cameraMinimum, cameraMaximum, guideAngle, guideSegments
local mapOpen, mapSeen, mapDeadline = false, false, 0
local lockFlashes = {}
local lastAttach, opening, installing = 0, false, false
local windows, hazards = {}, false
local focused, focusChangedAt = false, -1000
local savedMini = GetResourceKvpString('carplay:miniEnabled')
local miniEnabled = savedMini == '1' or (savedMini == nil and cfg.MiniPlayerEnabled ~= false)
local function setFocus(value)
    if value or focused then SetNuiFocus(value, value) end
    focused = value
    SendNUIMessage({ event = 'carplay:focus', focused = focused })
end

local notify = CarplayBridge.notify
local function server(name, ...)
    local ok, response = pcall(lib.callback.await, prefix .. name, false, ...)
    return ok and response or { ok = false, error = 'Keine Antwort vom Server.' }
end
local function stopCamera()
    if camera then RenderScriptCams(false, false, 0, true, true); DestroyCam(camera, false) end
    camera, cameraMode = nil, nil
    cameraMinimum, cameraMaximum, guideAngle, guideSegments = nil, nil, nil, nil
    SendNUIMessage({ event = 'carplay:camera', mode = false })
end
local function stopPilot()
    if autopilot and pilotPed and DoesEntityExist(pilotPed) then ClearPedTasks(pilotPed) end
    if autopilot and pilotVehicle and DoesEntityExist(pilotVehicle) and NetworkHasControlOfEntity(pilotVehicle) then
        Entity(pilotVehicle).state:set('skyPhoneCarplayAutopilot', false, true)
    end
    autopilot, destination, pilotPed, pilotVehicle = nil, nil, nil, nil
end
local function closeUi()
    visible = false
    stopCamera()
    setFocus(false)
    SendNUIMessage({ event = 'carplay:close' })
end
local function shutdown()
    lastAttach = GetGameTimer()
    if visible then closeUi() else stopCamera() end
    stopPilot()
    CarplayXSound.stop()
    vehicle, netId, driver, radio = 0, nil, 0, nil
    setFocus(false)
    SendNUIMessage({ event = 'carplay:session', active = false, miniEnabled = miniEnabled, focused = false })
end
local function valid()
    local ped = PlayerPedId()
    return vehicle ~= 0 and DoesEntityExist(vehicle) and GetVehiclePedIsIn(ped, false) == vehicle
        and not IsEntityDead(ped) and GetIsVehicleEngineRunning(vehicle)
        and driver ~= 0 and GetPedInVehicleSeat(vehicle, -1) == driver and not IsEntityDead(driver)
end
local function hasSurface()
    return not mapOpen and not IsPauseMenuActive() and valid() and (visible or miniEnabled)
end
local function toggleFocus()
    if not hasSurface() or (not focused and IsNuiFocused()) then return end
    -- One Alt press can reach both FiveM and the newly focused CEF page.
    if GetGameTimer() - focusChangedAt < 250 then return end
    focusChangedAt = GetGameTimer()
    setFocus(not focused)
end
RegisterCommand('+carplay_focus', toggleFocus, false)
RegisterCommand('-carplay_focus', function() end, false)
RegisterKeyMapping('+carplay_focus', 'CarPlay / Musik-Widget bedienen', 'keyboard', cfg.FocusKey or 'LMENU')
local function position()
    if not radio then return 0 end
    local elapsed = (radio.data.position or 0) + (radio.data.playing and (GetGameTimer() - radio.receivedAt) / 1000 or 0)
    if radio.data.duration > 0 then elapsed = math.min(elapsed, radio.data.duration) end
    return math.max(0, elapsed)
end
local function syncAudio()
    if not radio or not valid() then CarplayXSound.stop(); return end
    CarplayXSound.sync(radio.data, position(), GetEntityCoords(vehicle), GetEntityCoords(PlayerPedId()), cfg.AudioDistance)
end
local function apply(snapshot)
    if not snapshot or snapshot.netId ~= netId or not valid() then return end
    radio = snapshot
    radio.receivedAt = GetGameTimer()
    syncAudio()
    SendNUIMessage({ event = 'carplay:music', radio = snapshot })
end
local function fuelLevel()
    if cfg.FuelResource and GetResourceState(cfg.FuelResource) == 'started' then
        local ok, value = pcall(function() return exports[cfg.FuelResource]:GetFuel(vehicle) end)
        if ok and type(value) == 'number' then return math.max(0, math.min(100, value)) end
    end
    return math.max(0, math.min(100, GetVehicleFuelLevel(vehicle)))
end
local function telemetry()
    local seats, doors, availableWindows = {}, {}, {}
    local ped = PlayerPedId()
    for index = -1, GetVehicleMaxNumberOfPassengers(vehicle) - 1 do
        seats[#seats + 1] = { index = index, occupied = not IsVehicleSeatFree(vehicle, index), own = GetPedInVehicleSeat(vehicle, index) == ped }
    end
    for index = 0, 5 do
        if GetIsDoorValid(vehicle, index) then doors[#doors + 1] = { index = index, open = GetVehicleDoorAngleRatio(vehicle, index) > 0.1 } end
    end
    local state = Entity(vehicle).state.skyPhoneCarplayControls or {}
    windows, hazards = state.windows or windows, state.hazards == true
    for index = 0, 3 do
        if GetIsDoorValid(vehicle, index) then availableWindows[#availableWindows + 1] = { index = index, open = windows[tostring(index)] == true } end
    end
    local _, lights = GetVehicleLightsState(vehicle)
    local coords = GetEntityCoords(vehicle)
    local street = GetStreetNameFromHashKey(GetStreetNameAtCoord(coords.x, coords.y, coords.z))
    local model = GetLabelText(GetDisplayNameFromVehicleModel(GetEntityModel(vehicle)))
    return { plate = GetVehicleNumberPlateText(vehicle), model = model ~= 'NULL' and model or 'Fahrzeug',
        fuel = fuelLevel(), body = math.max(0, GetVehicleBodyHealth(vehicle) / 10), engine = math.max(0, GetVehicleEngineHealth(vehicle) / 10),
        speed = math.floor(GetEntitySpeed(vehicle) * 3.6 + 0.5), driver = ped == driver,
        locked = GetVehicleDoorLockStatus(vehicle) >= 2, lights = lights == true or lights == 1,
        interior = IsVehicleInteriorLightOn(vehicle), hazards = hazards, doors = doors, windows = availableWindows, seats = seats,
        autopilot = Entity(vehicle).state.skyPhoneCarplayAutopilot == true, maxSpeed = cfg.Autopilot.MaxSpeed, autopilotEnabled = cfg.Autopilot.Enabled,
        waypoint = IsWaypointActive(), street = street,
        distance = destination and math.floor(#(coords - destination)) or nil,
        time = ('%02d:%02d'):format(GetClockHours(), GetClockMinutes()) }
end
local function attach(current)
    if current == 0 or not NetworkGetEntityIsNetworked(current) then return { ok = false, error = 'Kein Fahrzeug gefunden.' } end
    local id = VehToNet(current)
    local result = server('attach', id)
    if GetVehiclePedIsIn(PlayerPedId(), false) ~= current or not GetIsVehicleEngineRunning(current) then return { ok = false, error = 'Fahrzeug oder Motorzustand geändert.' } end
    if result.ok then
        if netId ~= id then CarplayXSound.stop(); windows = {} end
        vehicle, netId, driver = current, id, GetPedInVehicleSeat(current, -1)
        apply(result.radio)
        SendNUIMessage({ event = 'carplay:session', active = true, miniEnabled = miniEnabled, focused = focused, radio = radio })
    end
    return result
end
local function openUi()
    if mapOpen or IsPauseMenuActive() then return end
    if visible then closeUi(); return end
    if opening or (IsNuiFocused() and not focused) then return end
    opening = true
    local result = attach(GetVehiclePedIsIn(PlayerPedId(), false))
    opening = false
    if not result.ok then notify(result.error); return end
    if not valid() or (IsNuiFocused() and not focused) then return end
    visible = true
    setFocus(true)
    SendNUIMessage({ event = 'carplay:open', radio = radio, vehicle = telemetry(), focused = true, miniEnabled = miniEnabled })
end
RegisterCommand(cfg.Command, openUi, false)
RegisterKeyMapping(cfg.Command, 'CarPlay öffnen / schließen', 'keyboard', cfg.Key)
exports('openCarPlay', openUi)

RegisterNetEvent(prefix .. 'sync', function(snapshot) if source == 65535 then apply(snapshot) end end)
RegisterNetEvent(prefix .. 'shutdown', function(id) if source == 65535 and id == netId then shutdown() end end)
RegisterNetEvent(prefix .. 'notify', function(message, kind) if source == 65535 then notify(message, kind) end end)

local function install()
    local ped = PlayerPedId()
    local current = GetVehiclePedIsIn(ped, false)
    if current == 0 then current = lib.getClosestVehicle(GetEntityCoords(ped), cfg.InstallDistance, false) or 0 end
    if current == 0 or not NetworkGetEntityIsNetworked(current) then notify('Kein Fahrzeug in Reichweite.'); return end
    local id = VehToNet(current)
    local result = server('beginInstall', id)
    if not result.ok then notify(result.error); return end
    local finished = CarplayBridge.progress({ duration = cfg.InstallDuration, label = 'CarPlay wird eingebaut', position = 'bottom',
        canCancel = true, useWhileDead = false, disable = { move = true, car = true, combat = true },
        anim = { dict = 'mini@repair', clip = 'fixing_a_ped' } })
    if not finished or PlayerPedId() ~= ped or IsEntityDead(ped) then return end
    result = server('finishInstall', id)
    notify(result.ok and 'CarPlay eingebaut. Starte den Motor und öffne /' .. cfg.Command .. '.' or result.error, result.ok and 'success' or 'error')
end

RegisterNetEvent(prefix .. 'install', function()
    if source ~= 65535 or installing then return end
    installing = true
    local ok, err = pcall(install)
    installing = false
    if not ok then
        print(('[sky_phone_carplay] Installation error: %s'):format(err))
        notify('Der Einbau konnte nicht gestartet werden.')
    end
end)

local function updateCameraRotation()
    local rot = GetEntityRotation(vehicle, 2)
    local rear = cameraMode == 'rear'
    SetCamRot(camera, -12.0 + (rear and -rot.x or rot.x), rear and -rot.y or rot.y,
        rot.z + (rear and 180.0 or 0.0), 2)
end
local function startCamera(mode)
    stopCamera()
    if mode ~= 'front' and mode ~= 'rear' then return end
    cameraMode = mode
    local minimum, maximum = GetModelDimensions(GetEntityModel(vehicle))
    cameraMinimum, cameraMaximum = minimum, maximum
    local y = mode == 'front' and maximum.y + 0.12 or minimum.y - 0.12
    camera = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    AttachCamToEntity(camera, vehicle, 0.0, y, 0.65, true)
    SetCamFov(camera, 80.0)
    updateCameraRotation()
    RenderScriptCams(true, false, 0, true, true)
    SendNUIMessage({ event = 'carplay:camera', mode = mode })
end
local function togglePilot()
    if autopilot then stopPilot(); return { ok = true } end
    if not valid() then
        local result = attach(GetVehiclePedIsIn(PlayerPedId(), false))
        if not result.ok then return result end
    end
    local result = server('vehicleAction', netId, { action = 'autopilot' })
    if not result.ok then return result end
    if not valid() or GetPedInVehicleSeat(vehicle, -1) ~= PlayerPedId() then return { ok = false, error = 'Nur für den Fahrer verfügbar.' } end
    local blip = GetFirstBlipInfoId(8)
    if not IsWaypointActive() or not DoesBlipExist(blip) then return { ok = false, error = 'Setze zuerst einen Wegpunkt auf der normalen Karte.' } end
    destination = GetBlipInfoIdCoord(blip)
    local found, road = GetClosestVehicleNode(destination.x, destination.y, destination.z, 1, 3.0, 0.0)
    if found then destination = road end
    pilotPed, pilotVehicle, autopilot = PlayerPedId(), vehicle, true
    Entity(vehicle).state:set('skyPhoneCarplayAutopilot', true, true)
    TaskVehicleDriveToCoordLongrange(pilotPed, vehicle, destination.x, destination.y, destination.z,
        cfg.Autopilot.MaxSpeed / 3.6, cfg.Autopilot.DriveStyle, cfg.Autopilot.StopRange)
    SetDriveTaskCruiseSpeed(pilotPed, cfg.Autopilot.MaxSpeed / 3.6)
    return { ok = true }
end
RegisterCommand(cfg.Autopilot.Command, function()
    local result = togglePilot()
    if not result.ok then notify(result.error) else notify(autopilot and 'Autopilot aktiviert.' or 'Autopilot beendet.', 'inform') end
end, false)
RegisterKeyMapping(cfg.Autopilot.Command, 'CarPlay Autopilot starten / stoppen', 'keyboard', cfg.Autopilot.Key)

local function lockFeedback(target, locked)
    PlaySoundFromEntity(-1, 'Remote_Control_Fob', target, 'PI_Menu_Sounds', false, 0)
    local previous = lockFlashes[target]
    if previous then previous.restore() end
    local token = {}
    local _, originalLights, originalHighbeam = GetVehicleLightsState(target)
    originalLights = originalLights == true or originalLights == 1
    originalHighbeam = originalHighbeam == true or originalHighbeam == 1
    local originalBag = Entity(target).state
    local originalGarageMode = originalBag.keyFobExteriorLights
    local carplayLights = (originalBag.skyPhoneCarplayControls or {}).lights
    local restoreMode = 0
    if type(carplayLights) == 'boolean' and carplayLights == originalLights then
        restoreMode = carplayLights and 2 or 1
    elseif originalGarageMode then
        restoreMode = originalGarageMode == 'off' and 1 or 2
    end
    function token.restore()
        if lockFlashes[target] ~= token then return end
        lockFlashes[target] = nil
        if not DoesEntityExist(target) or not NetworkHasControlOfEntity(target) then return end
        local bag = Entity(target).state
        local selected = bag.keyFobExteriorLights
        if selected ~= originalGarageMode then
            SetVehicleLights(target, selected == 'off' and 1 or (selected == 'low' or selected == 'high') and 2 or 0)
            SetVehicleFullbeam(target, selected == 'high')
        else
            SetVehicleLights(target, restoreMode)
            SetVehicleFullbeam(target, originalHighbeam)
        end
    end
    lockFlashes[target] = token
    CreateThread(function()
        for pulse = 1, locked and 2 or 1 do
            if lockFlashes[target] ~= token or not DoesEntityExist(target) or not NetworkHasControlOfEntity(target) then break end
            SetVehicleFullbeam(target, false)
            SetVehicleLights(target, 2)
            Wait(200)
            if lockFlashes[target] ~= token or not DoesEntityExist(target) or not NetworkHasControlOfEntity(target) then break end
            SetVehicleLights(target, 0)
            if locked and pulse == 1 then Wait(200) end
        end
        token.restore()
    end)
end

RegisterNetEvent(prefix .. 'applyAction', function(id, request)
    if source ~= 65535 or not NetworkDoesEntityExistWithNetworkId(id) then return end
    local target = NetToVeh(id)
    if not DoesEntityExist(target) or not NetworkHasControlOfEntity(target) then return end
    local action, enabled, index = request.action, request.enabled, request.index
    local state = Entity(target).state.skyPhoneCarplayControls or {}
    if action == 'door' and GetIsDoorValid(target, index) then
        if enabled then SetVehicleDoorOpen(target, index, false, false) else SetVehicleDoorShut(target, index, false) end
    elseif action == 'window' then
        if enabled then RollDownWindow(target, index) else RollUpWindow(target, index) end
        state.windows = state.windows or {}; state.windows[tostring(index)] = enabled
    elseif action == 'lock' then
        SetVehicleDoorsLocked(target, enabled and 2 or 1)
    elseif action == 'lights' then
        lockFlashes[target] = nil
        SetVehicleLights(target, enabled and 2 or 1); state.lights = enabled
    elseif action == 'interior' then SetVehicleInteriorlight(target, enabled); state.interior = enabled
    elseif action == 'hazards' then
        SetVehicleIndicatorLights(target, 0, enabled); SetVehicleIndicatorLights(target, 1, enabled)
        state.hazards = enabled
    elseif action == 'engine' and not enabled then SetVehicleEngineOn(target, false, true, true)
    end
    if action == 'window' or action == 'lights' or action == 'interior' or action == 'hazards' then
        Entity(target).state:set('skyPhoneCarplayControls', state, true)
    end
    if action == 'lock' then lockFeedback(target, enabled) end
end)

-- These visual natives do not all replicate themselves. Replay on stream-in and owner changes.
AddStateBagChangeHandler('skyPhoneCarplayControls', nil, function(bagName, _, value)
    if type(value) ~= 'table' then return end
    local target = GetEntityFromStateBagName(bagName)
    local delayed = target == 0
    local deadline = GetGameTimer() + 2000
    while target == 0 and GetGameTimer() < deadline do
        Wait(100)
        target = GetEntityFromStateBagName(bagName)
    end
    if target == 0 or not DoesEntityExist(target) or GetEntityType(target) ~= 2 then return end
    -- During the immediate callback the bag still exposes the previous value.
    if delayed then value = Entity(target).state.homestoryCarplayControls or value end
    if type(value.lights) == 'boolean' then SetVehicleLights(target, value.lights and 2 or 1) end
    if type(value.interior) == 'boolean' then SetVehicleInteriorlight(target, value.interior) end
    if type(value.hazards) == 'boolean' then
        SetVehicleIndicatorLights(target, 0, value.hazards); SetVehicleIndicatorLights(target, 1, value.hazards)
    end
    for index, down in pairs(value.windows or {}) do
        local window = tonumber(index)
        if window and window % 1 == 0 and window >= 0 and window <= 3 then
            if down then RollDownWindow(target, window) else RollUpWindow(target, window) end
        end
    end
end)

RegisterNUICallback('carplayClose', function(_, cb) closeUi(); cb({ ok = true }) end)
RegisterNUICallback('carplayReady', function(_, cb)
    if camera then stopCamera() end
    local active = valid()
    SendNUIMessage({ event = 'carplay:session', active = active, miniEnabled = miniEnabled, focused = focused, radio = active and radio or nil })
    if visible and active then SendNUIMessage({ event = 'carplay:open', radio = radio, vehicle = telemetry(), focused = focused }) end
    SendNUIMessage({ event = 'carplay:map', open = mapOpen or IsPauseMenuActive() })
    CarplayXSound.stop()
    if active then syncAudio() end
    cb({ ok = true })
end)
RegisterNUICallback('carplayAudio', function(data, cb)
    if type(data) == 'table' and valid() and radio and CarplayXSound.accepts(data.token) then
        if radio.data.duration <= 0 and type(data.duration) == 'number' and data.duration > 0 and data.duration <= 86400 then
            TriggerServerEvent(prefix .. 'duration', netId, radio.data.playbackId, data.duration)
        elseif data.error == 'media' then
            notify('Dieser Titel konnte nicht geladen werden.')
        elseif data.error == 'autoplay' then
            notify('Die Wiedergabe wurde blockiert. Pausiere den Titel kurz und starte ihn erneut.')
        end
    end
    cb({ ok = true })
end)
RegisterNUICallback('carplayFocus', function(_, cb)
    toggleFocus()
    cb({ ok = true, focused = focused })
end)
RegisterNUICallback('carplayOpen', function(_, cb)
    if not hasSurface() or not focused then cb({ ok = false, error = 'Drücke Alt, um CarPlay zu bedienen.' }); return end
    if not visible then openUi() end
    cb({ ok = true })
end)
RegisterNUICallback('carplayPreferences', function(data, cb)
    if not visible or not valid() or not focused or type(data.enabled) ~= 'boolean' then cb({ ok = false }); return end
    miniEnabled = data.enabled
    SetResourceKvp('carplay:miniEnabled', miniEnabled and '1' or '0')
    cb({ ok = true })
end)
RegisterNUICallback('carplayCamera', function(data, cb)
    -- Teardown must remain possible after Alt releases focus or a route unmounts.
    if data.mode == false then stopCamera(); cb({ ok = true }); return end
    if not visible or not valid() or not focused then cb({ ok = false, error = 'CarPlay ist nicht im Fokus.' }); return end
    if data.mode ~= 'front' and data.mode ~= 'rear' then cb({ ok = false }); return end
    startCamera(data.mode)
    cb({ ok = true })
end)
RegisterNUICallback('carplayMap', function(_, cb)
    if not visible or not valid() or not focused then cb({ ok = false, error = 'CarPlay ist nicht im Fokus.' }); return end
    closeUi()
    mapOpen, mapSeen, mapDeadline = true, false, GetGameTimer() + 5500
    SendNUIMessage({ event = 'carplay:map', open = true })
    CreateThread(function()
        ActivateFrontendMenu(GetHashKey('FE_MENU_VERSION_MP_PAUSE'), false, -1)
        while (not IsPauseMenuActive() or IsPauseMenuRestarting()) and GetGameTimer() < mapDeadline do Wait(0) end
        if IsPauseMenuActive() and not IsPauseMenuRestarting() then PauseMenuceptionGoDeeper(149) end
    end)
    cb({ ok = true })
end)
RegisterNUICallback('carplayVehicleAction', function(data, cb)
    if not visible or not valid() or not focused then cb({ ok = false, error = 'CarPlay ist nicht im Fokus.' }); return end
    if data.action == 'autopilot' then cb(togglePilot()); return end
    local current, currentNet = vehicle, netId
    local result = server('vehicleAction', currentNet, data)
    if result.ok and data.action == 'seat' and valid() and vehicle == current then
        if data.index >= GetVehicleMaxNumberOfPassengers(current) or not IsVehicleSeatFree(current, data.index) or GetEntitySpeed(current) > 0.5 then
            result = { ok = false, error = 'Der Sitz ist nicht mehr frei oder das Fahrzeug bewegt sich.' }
        else
            if PlayerPedId() == driver then TriggerServerEvent(prefix .. 'driverLeft', currentNet); stopPilot() end
            SetPedIntoVehicle(PlayerPedId(), current, data.index)
        end
    end
    if result.ok and data.action == 'engine' then shutdown() end
    cb(result)
end)
for _, name in ipairs({ 'control', 'getSongs' }) do
    RegisterNUICallback('carplay_' .. name, function(data, cb)
        if not hasSurface() or not focused or (name ~= 'control' and not visible) then cb({ ok = false, error = 'Drücke Alt, um CarPlay zu bedienen.' }); return end
        local currentNet = netId
        local result = server(name, currentNet, data)
        if currentNet ~= netId or not valid() then cb({ ok = false, error = 'CarPlay wurde ausgeschaltet.' }); return end
        if result.radio then apply(result.radio) end
        cb(result)
    end)
end

CreateThread(function()
    while true do
        Wait(250)
        local pauseActive = IsPauseMenuActive()
        if mapOpen then
            mapSeen = mapSeen or pauseActive
            if not pauseActive and (mapSeen or GetGameTimer() >= mapDeadline) then
                mapOpen = false
                SendNUIMessage({ event = 'carplay:map', open = false })
            end
        elseif pauseActive then
            if visible then closeUi() else setFocus(false) end
            mapOpen, mapSeen = true, true
            SendNUIMessage({ event = 'carplay:map', open = true })
        end
        local current = GetVehiclePedIsIn(PlayerPedId(), false)
        if netId and not valid() then
            if driver == PlayerPedId() then TriggerServerEvent(prefix .. 'driverLeft', netId) end
            shutdown()
        end
        if current ~= 0 and not netId and not opening and GetIsVehicleEngineRunning(current) and GetGameTimer() - lastAttach > 3000 then
            lastAttach = GetGameTimer()
            attach(current)
        end
        if valid() then
            if hasSurface() then SendNUIMessage({ event = 'carplay:telemetry', vehicle = visible and telemetry() or nil, position = position() }) end
        end
    end
end)
CreateThread(function()
    while true do
        Wait((camera or autopilot or visible or focused) and 0 or 250)
        if focused then DisableControlAction(0, 75, true); DisableControlAction(0, 24, true); DisableControlAction(0, 25, true) end
        if camera and valid() then
            updateCameraRotation()
            if cameraMode == 'rear' then
                local angle = GetVehicleSteeringAngle(vehicle)
                if not guideAngle or math.abs(angle - guideAngle) > 0.1 then
                    guideAngle = angle
                    guideSegments = CarplayCamera.path(angle, cameraMinimum, cameraMaximum)
                end
                CarplayCamera.draw(vehicle, guideSegments)
            end
        end
        if autopilot then
            local cancel = not valid() or PlayerPedId() ~= pilotPed or vehicle ~= pilotVehicle or GetPedInVehicleSeat(vehicle, -1) ~= pilotPed
            for _, key in ipairs({ 59, 60, 71, 72, 75, 76 }) do
                if math.abs(GetControlNormal(0, key)) > 0.15 or IsControlJustPressed(0, key) then cancel = true end
            end
            if cancel or (destination and #(GetEntityCoords(pilotVehicle) - destination) <= cfg.Autopilot.StopRange + 2.0) then stopPilot() end
        end
    end
end)
CreateThread(function()
    while true do
        local runningAudio = radio and (radio.data.playing or radio.data.paused)
        Wait(runningAudio and math.max(50, cfg.AudioPositionInterval) or 500)
        if runningAudio then syncAudio() end
    end
end)
RegisterNetEvent('esx:onPlayerLogout', shutdown)
RegisterNetEvent('QBCore:Client:OnPlayerUnload', shutdown)
AddEventHandler('onClientResourceStop', function(resource)
    if resource == GetCurrentResourceName() then
        shutdown()
        for _, token in pairs(lockFlashes) do token.restore() end
    end
end)
