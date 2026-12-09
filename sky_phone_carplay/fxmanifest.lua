fx_version 'cerulean'
game 'gta5'

name 'sky_phone_carplay'
description 'Vehicle CarPlay with Sky Phone music'
version '1.1.0'
author 'Draakoor'

dependencies {
    '/onesync',
    'oxmysql',
    'sky_phone'
}

shared_scripts {
    'config/config.lua',
    'source/shared/init.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'source/server/media.lua',
    'source/bridge/server/playlist.lua',
    'source/server/controls.lua',
    'source/server/carplay.lua'
}

client_scripts {
    'source/bridge/client/init.lua',
    'source/bridge/client/notify/*.lua',
    'source/bridge/client/progress/*.lua',
    'source/client/xsound.lua',
    'source/client/carplay_camera.lua',
    'source/client/carplay.lua'
}

ui_page 'source/html/index.html'

files {
    'source/html/index.html',
    'source/html/assets/**'
}
