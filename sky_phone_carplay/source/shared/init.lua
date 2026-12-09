if not Config.CarPlay.Enabled then return end

assert(GetResourceState('ox_lib') == 'started', '[sky_phone_carplay] Start ox_lib before sky_phone_carplay.')
local init = assert(LoadResourceFile('ox_lib', 'init.lua'), '[sky_phone_carplay] ox_lib/init.lua could not be loaded.')
assert(load(init, '@@ox_lib/init.lua', 't', _ENV))()
