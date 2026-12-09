CarplayControls = {}

local function now() return GetGameTimer() / 1000 end

local function position(data, time)
    local value = data.position or 0
    if data.playing then value = value + math.max(0, time - (data.updatedAt or time)) end
    if (data.duration or 0) > 0 then value = math.min(value, data.duration) end
    return math.max(0, value)
end

function CarplayControls.snapshot(netId, radio)
    local data = {}
    for key, value in pairs(radio.data) do data[key] = value end
    data.position = position(radio.data, now())
    data.updatedAt = nil
    return { netId = netId, data = data }
end

local function startTrack(radio, track, queue, index)
    radio.queue, radio.queueIndex = queue, index
    radio.data = {
        playing = true, paused = false, position = 0, duration = 0,
        updatedAt = now(), playbackId = radio.data.playbackId + 1, seekId = 0,
        track = track, volume = radio.data.volume,
        queueIndex = index, queueLength = queue and #queue or 0
    }
end

local function stopTrack(radio)
    radio.queue, radio.queueIndex = nil, nil
    local data = radio.data
    data.queueIndex, data.queueLength = nil, 0
    data.playing, data.paused, data.position = false, false, 0
    data.updatedAt = now()
end

function CarplayControls.advanceIfEnded(radio)
    local data = radio.data
    if not data.playing or data.duration <= 0 or position(data, now()) < data.duration then return false end
    local nextIndex = (radio.queueIndex or 0) + 1
    local track = radio.queue and radio.queue[nextIndex]
    if track then
        startTrack(radio, track, radio.queue, nextIndex)
    else
        stopTrack(radio)
    end
    return true
end

local function findPlaylist(library, id)
    for _, playlist in ipairs(library.playlists) do
        if playlist.id == id then return playlist end
    end
end

local function fail(message) return { ok = false, error = message } end

function CarplayControls.register(context)
    local prefix = context.prefix
    local sessions = {}
    local function invalidateSession(src)
        if src then sessions[tonumber(src) or src] = nil end
    end
    AddEventHandler('playerDropped', function() invalidateSession(source) end)
    AddEventHandler('esx:playerLogout', invalidateSession)
    AddEventHandler('QBCore:Server:OnPlayerUnload', invalidateSession)

    local function access(src, netId)
        local radio = type(netId) == 'number' and context.radios[netId]
        if not context.canInteract(src, radio) then return end
        local identifier = context.identity(context.getPlayer(src))
        if type(identifier) ~= 'string' or identifier == '' then return end
        -- Player exports can return a fresh table on every lookup.
        if not sessions[src] or sessions[src].identifier ~= identifier then
            sessions[src] = { identifier = identifier }
        end
        return radio, sessions[src]
    end
    local function stillAccessible(src, netId, radio, session)
        local currentRadio, currentSession = access(src, netId)
        return currentRadio == radio and currentSession == session
    end
    local function unavailable()
        return fail('CarPlay ist nicht mehr verfügbar. Prüfe Motor und Fahrersitz.')
    end

    lib.callback.register(prefix .. 'getSongs', function(src, netId)
        local radio, session = access(src, netId)
        if not radio then return unavailable() end
        if not context.allowedRate(src, 'library', 750) then return fail('Bitte kurz warten.') end
        local library, message = CarplayPlaylists.read(src)
        if not stillAccessible(src, netId, radio, session) then return unavailable() end
        if not library then return fail(message) end
        return { ok = true, playlists = library.playlists, songs = library.songs }
    end)

    lib.callback.register(prefix .. 'control', function(src, netId, request)
        local radio, session = access(src, netId)
        if not radio then return unavailable() end
        if type(request) ~= 'table' then return fail('Ungültige Anfrage.') end
        local data = radio.data
        local action = request.action
        if action == 'next' or action == 'previous' then
            local index = (radio.queueIndex or 1) + (action == 'next' and 1 or -1)
            local track = radio.queue and radio.queue[index]
            if not track then return fail('Kein weiterer Song in der Playlist.') end
            radio.loadRequest = (radio.loadRequest or 0) + 1
            startTrack(radio, track, radio.queue, index)
        elseif action == 'play' or action == 'playlist' then
            if not context.allowedRate(src, 'loadTrack', 750) then return fail('Bitte kurz warten.') end
            radio.loadRequest = (radio.loadRequest or 0) + 1
            local loadRequest = radio.loadRequest
            local track, queue, index, message
            if action == 'playlist' or request.songId ~= nil then
                local library
                library, message = CarplayPlaylists.read(src)
                if library and request.playlistId ~= nil then
                    local playlist = findPlaylist(library, request.playlistId)
                    queue = playlist and playlist.songs
                    if queue then
                        for i, song in ipairs(queue) do
                            if request.songId == nil or song.id == request.songId then
                                track, index = song, i
                                break
                            end
                        end
                    end
                    message = 'Der Song oder die Playlist ist in deiner Mediathek nicht verfügbar.'
                elseif library and action == 'play' then
                    track = library.byId[request.songId]
                    message = 'Der Song ist in deiner Mediathek nicht verfügbar.'
                end
            elseif request.link ~= nil then
                track, message = CarplayMedia.resolve(request.link)
            else
                track = data.track
            end
            if not stillAccessible(src, netId, radio, session) then return unavailable() end
            if loadRequest ~= radio.loadRequest then return fail('Ein neuerer Song wird bereits geladen.') end
            if not track then return fail(message or 'Die Playlist enthält keine abspielbaren Songs.') end
            startTrack(radio, track, queue, index)
        elseif action == 'pause' then
            if data.playing then
                data.position = position(data, now())
                data.playing, data.paused, data.updatedAt = false, true, now()
            end
        elseif action == 'resume' then
            if not data.paused then return fail('Es ist kein Song pausiert.') end
            data.playing, data.paused, data.updatedAt = true, false, now()
        elseif action == 'stop' then
            radio.loadRequest = (radio.loadRequest or 0) + 1
            stopTrack(radio)
        elseif action == 'seek' then
            if not context.isFinite(request.value) or not (data.playing or data.paused) or data.duration <= 0 then
                return fail('Die Länge des Songs ist noch nicht verfügbar.')
            end
            data.position = math.max(0, math.min(request.value, math.max(0, data.duration - 0.1)))
            data.updatedAt = now()
            data.seekId = (data.seekId or 0) + 1
        elseif action == 'volume' then
            if not context.isFinite(request.value) or request.value < 0 or request.value > 1 then
                return fail('Wert außerhalb des erlaubten Bereichs.')
            end
            data.volume = request.value
        else
            return fail('Unbekannte Aktion.')
        end
        context.sync(netId, radio)
        return { ok = true, radio = CarplayControls.snapshot(netId, radio) }
    end)

    RegisterNetEvent(prefix .. 'duration', function(netId, playbackId, duration)
        local radio = access(source, netId)
        if not radio or radio.data.playbackId ~= playbackId or radio.data.duration > 0 then return end
        if not (radio.data.playing or radio.data.paused) then return end
        if not context.isFinite(duration) or duration <= 0 or duration > 86400 then return end
        radio.data.duration = duration
        context.sync(netId, radio)
    end)
end
