CarplayPlaylists = {}

local unavailable = {
    device_changed = 'Das aktive Handy hat sich geändert. Bitte lade die Mediathek erneut.',
    device_not_equipped = 'Du benötigst ein aktives Sky Phone.',
    equipped_device_ambiguous = 'Wähle zuerst ein aktives Handy in Sky Phone.'
}

function CarplayPlaylists.read(src)
    local ok, library, reason = pcall(function() return exports.sky_phone:GetMusicLibrary(src) end)
    if not ok then
        return nil, 'Die Sky-Phone-Mediathek ist gerade nicht verfügbar. Benötigt wird Sky Phone ab 1.7.0.'
    end
    if type(library) ~= 'table' then
        return nil, unavailable[reason] or 'Wähle ein aktives Handy in Sky Phone und lade die Mediathek erneut.'
    end

    local songs, byId, playlists = {}, {}, {}
    local function addTracks(source, records)
        for _, record in ipairs(records or {}) do
            if type(record.id) == 'string' then
                local id = source .. ':' .. record.id
                local track = CarplayMedia.fromPhone(source, record)
                if track and not byId[id] then
                    track.id = id
                    byId[id] = track
                    songs[#songs + 1] = track
                end
            end
        end
    end
    addTracks('server', library.serverTracks)
    addTracks('youtube', library.youtubeTracks)

    for _, record in ipairs(library.playlists or {}) do
        if type(record.id) == 'string' and record.id ~= '' then
            local playlist = { id = record.id, name = record.name, songs = {} }
            for _, entry in ipairs(record.entries or {}) do
                local track = byId[('%s:%s'):format(entry.source, entry.songId)]
                if track then
                    playlist.songs[#playlist.songs + 1] = track
                    playlist.cover = playlist.cover or track.thumbnail
                end
            end
            playlists[#playlists + 1] = playlist
        end
    end
    return { playlists = playlists, songs = songs, byId = byId }
end
