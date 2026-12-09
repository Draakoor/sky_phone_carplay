CarplayMedia = {}
local cache = {}

local function validVideoId(id)
    return type(id) == 'string' and #id == 11 and id:match('^[%w_-]+$') ~= nil
end

function CarplayMedia.videoId(link)
    if type(link) ~= 'string' or #link > 2048 then return end
    link = link:match('^%s*(.-)%s*$')
    local host, path = link:match('^https?://([^/]+)(/.*)$')
    if not host then return end
    host = host:lower()
    local id
    if host == 'youtu.be' then
        id = path:match('^/([^/?#]+)')
    elseif host == 'youtube.com' or host == 'www.youtube.com' or host == 'm.youtube.com' or host == 'music.youtube.com' then
        if path:match('^/watch%?') then
            id = path:match('[?&]v=([^&#]+)')
        else
            id = path:match('^/shorts/([^/?#]+)') or path:match('^/embed/([^/?#]+)') or path:match('^/live/([^/?#]+)')
        end
    end
    if validVideoId(id) then return id end
end

local function youtubeTrack(id, title, artist)
    return {
        source = 'youtube', videoId = id,
        link = 'https://www.youtube.com/watch?v=' .. id,
        title = title, author = artist,
        thumbnail = 'https://i.ytimg.com/vi/' .. id .. '/hqdefault.jpg'
    }
end

local function phoneAsset(url)
    return type(url) == 'string' and url:match('^https://cfx%-nui%-sky_phone/config/music/[^%c?#]+$') and url or nil
end

function CarplayMedia.fromPhone(source, record)
    local title, artist = record.title or record.id, record.artist or ''
    if source == 'youtube' and validVideoId(record.videoId) then
        return youtubeTrack(record.videoId, title, artist)
    end
    if source == 'server' and phoneAsset(record.url) then
        return {
            source = 'server', link = record.url,
            title = title, author = artist, thumbnail = phoneAsset(record.artwork)
        }
    end
end

function CarplayMedia.resolve(link)
    local id = CarplayMedia.videoId(link)
    if not id then return nil, 'Bitte gib einen gültigen YouTube-Link ein.' end
    if cache[id] and cache[id].expires > os.time() then return cache[id].track end
    local pending = promise.new()
    local settled = false
    local function finish(value)
        if settled then return end
        settled = true
        pending:resolve(value)
    end
    SetTimeout(10000, function() finish(false) end)
    -- The request host is fixed; user input can only supply an 11-character video ID.
    PerformHttpRequest('https://www.youtube.com/oembed?format=json&url=https%3A%2F%2Fwww.youtube.com%2Fwatch%3Fv%3D' .. id,
        function(status, body)
            if status ~= 200 then finish(false) return end
            local ok, metadata = pcall(json.decode, body)
            if not ok or type(metadata) ~= 'table' or type(metadata.title) ~= 'string'
                or type(metadata.author_name) ~= 'string' then finish(false) return end
            finish(youtubeTrack(id, metadata.title, metadata.author_name))
        end, 'GET', '', {})
    local track = Citizen.Await(pending)
    if not track then return nil, 'Das Video ist nicht verfügbar oder YouTube antwortet gerade nicht.' end
    cache[id] = { track = track, expires = os.time() + 21600 }
    return track
end
