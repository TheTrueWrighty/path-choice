fx_version 'cerulean'
game 'gta5'

author 'SPRTN Development'
description 'Character legal/illegal life-path access system for Qbox'
version '1.0.0'

lua54 'yes'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua'
}

client_script 'client.lua'
server_script '@oxmysql/lib/MySQL.lua'
server_script 'server.lua'

dependencies {
    'qbx_core',
    'ox_lib',
    'ox_target',
    'oxmysql'
}

