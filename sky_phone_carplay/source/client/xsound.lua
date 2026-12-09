-- CarPlay-only adaptation of xSound's positional volume calculation (MIT, Xogy).
-- See THIRD_PARTY_NOTICES.md for the license and README.md for the upstream revision.
CarplayXSound = {}

local current, serial = nil, 0

function CarplayXSound.stop()
    if not current then return end
    current = nil
    SendNUIMessage({ event = 'carplay:audio', stop = true })
end

function CarplayXSound.sync(data, position, emitter, listener, range)
    if not data.track or not (data.playing or data.paused) then CarplayXSound.stop(); return end
    local distance = #(listener - emitter)
    local volume = data.volume * math.max(0, 1 - distance / math.max(range, 0.1))
    local same = current and data.playbackId == current.playbackId
    if same and data.seekId == current.seekId and data.paused == current.paused
        and math.abs(volume - current.volume) < 0.002 then return end

    if not same then serial = serial + 1 end
    current = {
        event = 'carplay:audio', token = serial, playbackId = data.playbackId,
        seekId = data.seekId, paused = data.paused, volume = volume, position = position,
        track = data.track
    }
    SendNUIMessage(current)
end

function CarplayXSound.accepts(token)
    return current and current.token == token
end
