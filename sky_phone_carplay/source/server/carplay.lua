local cfg = Config.CarPlay
if not cfg.Enabled or not lib then return end

local prefix = 'sky_phone_carplay:'
local framework = cfg.Framework
if framework == 'auto' then
    if GetResourceState('es_extended') == 'started' then framework = 'esx'
    elseif GetResourceState('qbx_core') == 'started' then framework = 'qbox'
    elseif GetResourceState('qb-core') == 'started' then framework = 'qb' end
end
local resource = ({ esx = 'es_extended', qb = 'qb-core', qbox = 'qbx_core' })[framework]
assert(resource and GetResourceState(resource) == 'started', '[sky_phone_carplay] Start your ESX, QBCore or Qbox framework first.')
local ESX = framework == 'esx' and exports.es_extended:getSharedObject()
local QBCore = framework == 'qb' and exports['qb-core']:GetCoreObject()
local ownedTable = cfg.OwnedTable or (framework == 'esx' and 'owned_vehicles' or 'player_vehicles')
assert(ownedTable:match('^[%w_]+$') and cfg.OwnedPlateColumn:match('^[%w_]+$'), 'Invalid CarPlay owned table configuration')
local ownedQuery = ('SELECT 1 FROM `%s` WHERE `%s` = ? LIMIT 1'):format(ownedTable, cfg.OwnedPlateColumn)
local installed, radios, installations, plateLocks, rateLimits = {}, {}, {}, {}, {}
local databaseReady = false
local function fail(message) return { ok = false, error = message } end
local function finite(value) return type(value) == 'number' and value == value and math.abs(value) < math.huge end
local function plateOf(vehicle)
    return (GetVehicleNumberPlateText(vehicle) or ''):match('^%s*(.-)%s*$'):upper()
end
local function player(src)
    if framework == 'esx' then return ESX.GetPlayerFromId(src) end
    if framework == 'qb' then return QBCore.Functions.GetPlayer(src) end
    return exports.qbx_core:GetPlayer(src)
end
local function identity(p)
    if not p then return end
    if framework == 'esx' then return p.identifier end
    return p.PlayerData.citizenid
end
local function mechanic(p)
    if not p then return false end
    local job
    if framework == 'esx' then job = p.job else job = p.PlayerData.job end
    local minimum = job and cfg.MechanicJobs[job.name]
    local grade = job and (type(job.grade) == 'table' and job.grade.level or job.grade)
    return minimum ~= nil and (tonumber(grade) or 0) >= minimum
end
local function count(src, p, item)
    if GetResourceState('ox_inventory') == 'started' then return exports.ox_inventory:Search(src, 'count', item) or 0 end
    if framework == 'esx' then local entry = p.getInventoryItem(item); return entry and entry.count or 0 end
    if framework == 'qbox' then return 0 end
    local entry = p.Functions.GetItemByName(item)
    return entry and entry.amount or 0
end
local function removeModule(src, p)
    if GetResourceState('ox_inventory') == 'started' then return exports.ox_inventory:RemoveItem(src, cfg.Item, 1) end
    if count(src, p, cfg.Item) < 1 then return false end
    if framework == 'esx' then p.removeInventoryItem(cfg.Item, 1); return true end
    return p.Functions.RemoveItem(cfg.Item, 1)
end
local function vehicleFrom(netId)
    if not finite(netId) or netId % 1 ~= 0 or netId <= 0 then return end
    local vehicle = NetworkGetEntityFromNetworkId(netId)
    if vehicle ~= 0 and DoesEntityExist(vehicle) and GetEntityType(vehicle) == 2 then return vehicle end
end
local function sameBucket(src, vehicle)
    return GetPlayerRoutingBucket(src) == GetEntityRoutingBucket(vehicle)
end
local function nearby(src, vehicle)
    local ped = GetPlayerPed(src)
    return ped ~= 0 and DoesEntityExist(ped) and GetEntityHealth(ped) > 0 and sameBucket(src, vehicle)
        and #(GetEntityCoords(ped) - GetEntityCoords(vehicle)) <= cfg.InstallDistance
end
local function running(vehicle)
    local driver = GetPedInVehicleSeat(vehicle, -1)
    return driver ~= 0 and DoesEntityExist(driver) and GetEntityHealth(driver) > 0
        and GetIsVehicleEngineRunning(vehicle), driver
end
local function occupied(src, vehicle)
    local ped = GetPlayerPed(src)
    return ped ~= 0 and GetEntityHealth(ped) > 0 and sameBucket(src, vehicle)
        and GetVehiclePedIsIn(ped, false) == vehicle
end
local function allowedRate(src, key, interval)
    rateLimits[src] = rateLimits[src] or {}
    local time = GetGameTimer()
    if rateLimits[src][key] and time - rateLimits[src][key] < interval then return false end
    rateLimits[src][key] = time
    return true
end

local function loadInstalled()
    local schema = assert(LoadResourceFile(GetCurrentResourceName(), 'sql/install.sql'), 'sql/install.sql is missing')
    MySQL.query.await(schema)
    local legacyTable = MySQL.scalar.await(
        'SELECT 1 FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name = ?',
        { 'homestory_carplay' }
    )
    if legacyTable then
        MySQL.update.await([[
            INSERT IGNORE INTO sky_phone_carplay (plate, installed_by, installed_at)
            SELECT plate, installed_by, installed_at FROM homestory_carplay
        ]])
    end
    return MySQL.query.await('SELECT plate FROM sky_phone_carplay')
end

MySQL.ready(function()
    local ok, rows = pcall(loadInstalled)
    if not ok or type(rows) ~= 'table' then
        print(('[sky_phone_carplay] Database setup failed: %s'):format(tostring(rows)))
        return
    end
    for _, row in ipairs(rows) do installed[row.plate] = true end
    databaseReady = true
end)

local function useInstaller(src)
    local p = player(src)
    if not mechanic(p) then
        TriggerClientEvent(prefix .. 'notify', src, 'Du bist kein autorisierter Mechaniker.', 'error')
        return
    end
    if count(src, p, cfg.InstallerItem) > 0 then TriggerClientEvent(prefix .. 'install', src) end
end
if framework == 'esx' then
    ESX.RegisterUsableItem(cfg.InstallerItem, useInstaller)
elseif framework == 'qb' then
    QBCore.Functions.CreateUseableItem(cfg.InstallerItem, useInstaller)
end
AddEventHandler('ox_inventory:usedItem', function(src, item)
    if item == cfg.InstallerItem and type(src) == 'number' then useInstaller(src) end
end)

local function installAccess(src, netId)
    local p, vehicle = player(src), vehicleFrom(netId)
    if not databaseReady then return nil, nil, 'Die Fahrzeugdatenbank ist noch nicht bereit.' end
    if not mechanic(p) then return nil, nil, 'Dein Job darf kein CarPlay einbauen.' end
    if not vehicle or not nearby(src, vehicle) then return nil, nil, 'Stelle dich direkt neben das Fahrzeug.' end
    if GetVehicleType(vehicle) ~= 'automobile' then return nil, nil, 'CarPlay kann nur in Autos eingebaut werden.' end
    if GetIsVehicleEngineRunning(vehicle) or GetEntitySpeed(vehicle) > 0.5 then return nil, nil, 'Motor ausschalten und Fahrzeug anhalten.' end
    if count(src, p, cfg.InstallerItem) < 1 or count(src, p, cfg.Item) < 1 then return nil, nil, 'Du brauchst einen Radioinstaller und ein CarPlay.' end
    local plate = plateOf(vehicle)
    if plate == '' or #plate > 16 or installed[plate] then return nil, nil, 'Kein gültiges Kennzeichen oder CarPlay bereits eingebaut.' end
    return p, vehicle
end

lib.callback.register(prefix .. 'beginInstall', function(src, netId)
    if not allowedRate(src, 'install', 1500) then return fail('Bitte kurz warten.') end
    local p, vehicle, message = installAccess(src, netId)
    if not p then return fail(message) end
    local plate, character = plateOf(vehicle), identity(p)
    if not character then return fail('Dein Charakter ist nicht verfügbar.') end
    if plateLocks[plate] then return fail('An diesem CarPlay wird bereits gearbeitet.') end
    if cfg.RequireOwnedVehicle then
        local ok, exists = pcall(MySQL.scalar.await, ownedQuery, { plate })
        if not ok then return fail('Die Fahrzeugdatenbank ist gerade nicht erreichbar.') end
        if not exists then return fail('Das Fahrzeug ist nicht als Eigentumsfahrzeug registriert.') end
    end
    local current, currentVehicle = installAccess(src, netId)
    if not current or currentVehicle ~= vehicle or identity(current) ~= character or plateOf(vehicle) ~= plate then return fail('Der Einbau ist nicht mehr möglich.') end
    installations[src] = { vehicle = vehicle, netId = netId, plate = plate, character = character, started = GetGameTimer() }
    return { ok = true }
end)

lib.callback.register(prefix .. 'finishInstall', function(src, netId)
    local ticket = installations[src]
    installations[src] = nil
    local p, vehicle, message = installAccess(src, netId)
    if not p then return fail(message) end
    if not ticket or ticket.netId ~= netId or ticket.vehicle ~= vehicle or ticket.plate ~= plateOf(vehicle)
        or ticket.character ~= identity(p) or GetGameTimer() - ticket.started < cfg.InstallDuration
        or GetGameTimer() - ticket.started > cfg.InstallDuration + 60000 then return fail('Bitte starte den Einbau erneut.') end
    local plate = ticket.plate
    if plateLocks[plate] then return fail('An diesem CarPlay wird bereits gearbeitet.') end
    plateLocks[plate] = true
    local wrote, affected = pcall(MySQL.update.await, 'INSERT IGNORE INTO sky_phone_carplay (plate, installed_by) VALUES (?, ?)', {
        plate, ticket.character
    })
    if not wrote or affected ~= 1 then plateLocks[plate] = nil; return fail('Der Einbau konnte nicht gespeichert werden.') end
    -- Revalidate after the database yield, before consuming inventory. Failed completion rolls back the row.
    local current, currentVehicle = installAccess(src, netId)
    local canFinish = current and currentVehicle == vehicle and identity(current) == ticket.character and plateOf(vehicle) == plate
    local removedOk, removed = false, false
    if canFinish then removedOk, removed = pcall(removeModule, src, current) end
    if not removedOk or not removed then
        local cleaned, deleted = pcall(MySQL.update.await,
            'DELETE FROM sky_phone_carplay WHERE plate = ? AND installed_by = ?', { plate, ticket.character })
        plateLocks[plate] = nil
        if not cleaned or deleted ~= 1 then
            print(('[sky_phone_carplay] Could not roll back installation for plate %s.'):format(plate))
            return fail('Der abgebrochene Einbau konnte nicht zurückgesetzt werden. Informiere das Serverteam.')
        end
        return fail('Einbau abgebrochen. Es wurde kein CarPlay verbraucht.')
    end
    installed[plate], plateLocks[plate] = true, nil
    return { ok = true }
end)

local function accessible(src, radio)
    if not radio or not DoesEntityExist(radio.entity) or plateOf(radio.entity) ~= radio.plate then return false end
    local active, driver = running(radio.entity)
    return active and driver == radio.driver and occupied(src, radio.entity)
end
local function sendRadio(netId, radio)
    local snapshot = CarplayControls.snapshot(netId, radio)
    for _, value in ipairs(GetPlayers()) do
        local src = tonumber(value)
        if occupied(src, radio.entity) then TriggerClientEvent(prefix .. 'sync', src, snapshot) end
    end
end
local function stopRadio(netId)
    local radio = radios[netId]
    if not radio then return end
    radio.loadRequest = (radio.loadRequest or 0) + 1
    radios[netId] = nil
    if DoesEntityExist(radio.entity) then Entity(radio.entity).state:set('skyPhoneCarplayAutopilot', false, true) end
    TriggerClientEvent(prefix .. 'shutdown', -1, netId)
end

lib.callback.register(prefix .. 'attach', function(src, netId)
    if not allowedRate(src, 'attach', 500) then return fail('Bitte kurz warten.') end
    local vehicle = vehicleFrom(netId)
    if not vehicle or not occupied(src, vehicle) then return fail('Du musst im Fahrzeug sitzen.') end
    if not databaseReady then return fail('Die Fahrzeugdatenbank ist noch nicht bereit.') end
    if not installed[plateOf(vehicle)] then return fail('In diesem Fahrzeug ist kein CarPlay eingebaut.') end
    local active, driver = running(vehicle)
    if not active then return fail('CarPlay benötigt einen laufenden Motor und einen Fahrer.') end
    if radios[netId] and (radios[netId].entity ~= vehicle or radios[netId].driver ~= driver or radios[netId].plate ~= plateOf(vehicle)) then stopRadio(netId) end
    if not radios[netId] then
        radios[netId] = { entity = vehicle, plate = plateOf(vehicle), driver = driver,
            data = { playing = false, paused = false, position = 0, duration = 0, volume = 0.35, playbackId = 0 } }
    end
    return { ok = true, radio = CarplayControls.snapshot(netId, radios[netId]) }
end)

CarplayControls.register({ prefix = prefix, radios = radios, sync = sendRadio, getPlayer = player,
    canInteract = accessible, isFinite = finite, identity = identity, allowedRate = allowedRate })

-- Vehicle mutations run on the current network owner, after server-side occupant validation.
local actions = { door = true, window = true, lock = true, lights = true, interior = true, hazards = true, engine = true, seat = true, autopilot = true }
lib.callback.register(prefix .. 'vehicleAction', function(src, netId, request)
    local radio = radios[netId]
    if not accessible(src, radio) or type(request) ~= 'table' or not actions[request.action] then return fail('Fahrzeug nicht erreichbar oder ungültige Aktion.') end
    if not allowedRate(src, 'action', 180) then return fail('Bitte kurz warten.') end
    local vehicle, action = radio.entity, request.action
    local ped = GetPlayerPed(src)
    if action == 'seat' then
        if not finite(request.index) or request.index % 1 ~= 0 or request.index < -1 or request.index > 15
            or GetEntitySpeed(vehicle) > 0.5 or GetPedInVehicleSeat(vehicle, request.index) ~= 0 then return fail('Der Sitz ist belegt oder das Fahrzeug bewegt sich.') end
        return { ok = true }
    end
    if action == 'autopilot' then
        if not cfg.Autopilot.Enabled or ped ~= radio.driver or GetVehicleType(vehicle) ~= 'automobile' then return fail('Nur der Fahrer kann den Autopiloten bedienen.') end
        return { ok = true }
    end
    if action == 'engine' and ped ~= radio.driver then return fail('Nur der Fahrer kann den Motor ausschalten.') end
    if type(request.enabled) ~= 'boolean' then return fail('Ungültiger Schaltzustand.') end
    if action == 'engine' and request.enabled then return fail('Starte den Motor über die normale Fahrzeugsteuerung.') end
    if action == 'door' or action == 'window' then
        local maximum = action == 'door' and 5 or 3
        if not finite(request.index) or request.index % 1 ~= 0 or request.index < 0 or request.index > maximum then return fail('Ungültige Tür oder ungültiges Fenster.') end
    end
    local owner = NetworkGetEntityOwner(vehicle)
    if not owner or owner < 1 then return fail('Fahrzeugsteuerung ist gerade nicht verfügbar.') end
    TriggerClientEvent(prefix .. 'applyAction', owner, netId, { action = action, index = request.index, enabled = request.enabled })
    if action == 'engine' then stopRadio(netId) end
    return { ok = true }
end)

RegisterNetEvent(prefix .. 'driverLeft', function(netId)
    local radio = radios[netId]
    if radio and radio.driver == GetPlayerPed(source) then stopRadio(netId) end
end)
AddEventHandler('playerDropped', function()
    local src = source
    for netId, radio in pairs(radios) do if radio.driver == GetPlayerPed(src) then stopRadio(netId) end end
    installations[src], rateLimits[src] = nil, nil
end)
CreateThread(function()
    while true do
        Wait(250)
        for netId, radio in pairs(radios) do
            local active, driver = false, 0
            if DoesEntityExist(radio.entity) then active, driver = running(radio.entity) end
            if not active or driver ~= radio.driver or plateOf(radio.entity) ~= radio.plate then
                stopRadio(netId)
            elseif CarplayControls.advanceIfEnded(radio) then
                sendRadio(netId, radio)
            end
        end
    end
end)
