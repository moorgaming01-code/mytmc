fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'TMC'
description 'TMC native pill press'
version '0.0.1'

dependencies {
    'core',
    'polyzone',
    'dispatch'
}

shared_scripts {
    'config.lua',
    'shared/items.lua'
}

server_scripts {
    'server/persistence.lua',
    'server/main.lua'
}

client_scripts {
    'client/main.lua',
    'client/production.lua'
}

ui_page 'html/production.html'

files {
    'html/production.html',
    'html/css/production.css',
    'html/js/production.js'
}
