--[[
Copyright © 2018-2026, Sjshovan (LoTekkie)
All rights reserved.

Redistribution and use in source and binary forms, with or without
modification, are permitted provided that the following conditions are met:

    * Redistributions of source code must retain the above copyright
      notice, this list of conditions and the following disclaimer.
    * Redistributions in binary form must reproduce the above copyright
      notice, this list of conditions and the following disclaimer in the
      documentation and/or other materials provided with the distribution.
    * Neither the name of Battle Stations nor the
      names of its contributors may be used to endorse or promote products
      derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
DISCLAIMED. IN NO EVENT SHALL Sjshovan (LoTekkie) BE LIABLE FOR ANY
DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
(INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
(INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
]]

addon.name      = 'battlestations';
addon.author    = 'Sjshovan (LoTekkie) sjshovan@gmail.com';
addon.version   = '0.9.2';
addon.desc      = 'Change or remove the default battle music.';
addon.link      = 'https://github.com/Sjshovan/Battle-Stations';

require('common');
local chat = require('chat');
local settings = require('settings');

require('constants')
require('helpers')

local default_settings = T{
    stations = T{
        solo = 107.3,
        party = 107.3
    }
};

local battlestations_settings = settings.load(default_settings);
local needs_inject = false;

local help = {
    commands = {
        buildHelpSeperator('=', 28),
        buildHelpTitle('Commands'),
        buildHelpSeperator('=', 28),
        buildHelpCommandEntry('list [radios|stations] [category#]', 'Display the available radios and or stations.'),
        buildHelpCommandEntry('set <station> [radio]', 'Set radio(s) to the given station.'),
        buildHelpCommandEntry('get [radio]', 'Display currently set station on the given radio(s).'),
        buildHelpCommandEntry('try <station>', 'Play the given stations music without making any changes.'),
        buildHelpCommandEntry('default [radio]', 'Set radio(s) to the default station (Current Zone Music).'),
        buildHelpCommandEntry('normal [radio]', 'Set radio(s) to the original game music.'),
        buildHelpCommandEntry('reload', 'Reload Battle Stations.'),
        buildHelpCommandEntry('about', 'Display information about Battle Stations.'),
        buildHelpCommandEntry('help', 'Display Battle Stations commands.'),
        buildHelpSeperator('=', 28),
    },

    radios = {
        buildHelpSeperator('=', 25),
        buildHelpTitle('Radios'),
        buildHelpSeperator('=', 25),
        buildHelpRadioEntry(ucFirst(stations.receivers.solo), 'Plays Solo Battle Music'),
        buildHelpRadioEntry(ucFirst(stations.receivers.party), 'Plays Party Battle Music'),
        buildHelpSeperator('=', 25),
    },
    
     about = {
        buildHelpSeperator('=', 23),
        buildHelpTitle('About'),
        buildHelpSeperator('=', 23),
        buildHelpTypeEntry('Name', addon.name),
        buildHelpTypeEntry('Description', addon.desc),
        buildHelpTypeEntry('Author', addon.author),
        buildHelpTypeEntry('Version', addon.version),
        buildHelpSeperator('=', 23),
    },
    
    aliases = {
        list = {
            stations = T{
                's', 
                'station',
                'stations',
            },
            radios = T{
                'r',
                'radio', 
                'radios',
                'receiver',
                'receivers'
            },
            categories = T{
                'c',
                'cat',
                'category',
                'categories'
            },
            all = T{
                '*',
                'a',
                'all',
            }
        } 
    }
}

function displayHelp(table_help)
    for index, command in pairs(table_help) do
        displayResponse(command)
    end
end

function displayStations(range)
    displayResponse(buildHelpSeperator('=', 27))
    displayResponse(buildHelpTitle('Stations'))
    displayResponse(buildHelpSeperator('=', 27))
    
    if range ~= nil then 
        if categoryValid(range) then
            displayRangeFrequencies(range)
        end
    else
        for i=100, 107, 1 do
            range = tostring(i)
            displayRangeFrequencies(range)
       end
    end
    displayResponse(buildHelpSeperator('=', 26))    
end

function displayRangeFrequencies(range, name)
    local categories = stations.categories
    
    if categoryValid(range) then
        local name = categories[range]
        displayResponse(buildHelpStationCategoryEntry(range, name))
        displayFrequencies(range)
    end
end

function displayFrequencies(range)
    for i=1, 9, 1 do
        local frequency = string.format('%s.%s', range, tostring(i))
        if frequencyValid(frequency) then
            local frequencyObj = getFrequencyObjByValue(frequency)
            local response = buildHelpStationEntry(frequency, frequencyObj.callSign)
            displayResponse(response)
        end
    end
end

function displayCategories()
    displayResponse(buildHelpSeperator('=', 27))
    displayResponse(buildHelpTitle('Categories'))
    displayResponse(buildHelpSeperator('=', 27))
    for i=100, 107, 1 do
        local range = tostring(i)
        if categoryValid(range) then
            local name = stations.categories[range]
            displayResponse(buildHelpStationCategoryEntry(range, name))
        end
    end
    displayResponse(buildHelpSeperator('=', 27))  
end 

function getStations()
    return battlestations_settings.stations
end

function setStation(radio, frequency)
    if radio == stations.receivers.solo then
        battlestations_settings.stations.solo = frequency
    elseif radio == stations.receivers.party then
        battlestations_settings.stations.party = frequency
    else
        battlestations_settings.stations.solo = frequency
        battlestations_settings.stations.party = frequency
    end

    settings.save();
end

function resolveCurrentStations()
    local current_stations = getStations()
    local radio = 'solo'
    local frequency = tostring(default_settings.stations.solo)
    local message_template = '%s station found in settings was not valid and was set to the default %s (%s).'

    if not frequencyValid(current_stations.solo) then
        current_stations.solo = frequency
        setStation(radio, frequency)

        displayResponse(
            buildWarningMessage(
                string.format(message_template,
                    ucFirst(radio),
                    frequency,
                    getFrequencyObjByValue(frequency).callSign
                )
            )
        )
    end

    if not frequencyValid(current_stations.party) then
        radio = 'party'
        frequency = tostring(default_settings.stations.party)
        current_stations.party = frequency

        setStation(radio, frequency)

        displayResponse(
            buildWarningMessage(
                string.format(message_template,
                    ucFirst(radio),
                    frequency,
                    getFrequencyObjByValue(frequency).callSign
                )
            )
        )
    end

    return current_stations
end

function injectBattleMusic()
    local current_stations = resolveCurrentStations()
    local song = getFrequencyObjByValue(current_stations.solo).song
    local music_type = music.types.battle_solo

    if playerInParty() then
        music_type = music.types.battle_party
        song = getFrequencyObjByValue(current_stations.party).song
    end

    local error_msg
    song, error_msg = getConditionalSongTranslation(song)

    -- If zone music isn't ready yet, silently skip injection
    if song == nil then
        return
    end

    -- Create packet structure for music change (0x05F)
    local packet = struct.pack('bbbbHHH', 0x5F, 0x00, 0x00, 0x00, music_type, song, 0):totable();
    AshitaCore:GetPacketManager():AddIncomingPacket(0x05F, packet);
end

function injectMusic(song_id, music_type)
    -- Inject music immediately with specified type
    -- If no type specified, detect current state
    if music_type == nil then
        local entity = GetPlayerEntity();
        if entity and entity.Status == player.statuses.fighting then
            -- In combat - use battle music type
            if playerInParty() then
                music_type = music.types.battle_party
            else
                music_type = music.types.battle_solo
            end
        else
            -- Not in combat - use idle music based on time of day
            if timeIsDaytime() then
                music_type = music.types.idle_day
            else
                music_type = music.types.idle_night
            end
        end
    end

    -- Create and inject the music change packet
    local packet = struct.pack('bbbbHHH', 0x5F, 0x00, 0x00, 0x00, music_type, song_id, 0):totable();
    AshitaCore:GetPacketManager():AddIncomingPacket(0x05F, packet);
end

function getFrequencyObjByValue(frequency)
    return stations.frequencies[tostring(frequency)]
end

function getCurrentTime(formatted)
    -- Get Vana'diel time using the time library
    local timelib = require('ffxi.time');
    local timestamp = timelib.get_game_time_raw();

    -- Convert to minutes
    local vana_minutes = timelib.get_game_minutes(timestamp);
    local vana_hours = timelib.get_game_hours(timestamp);

    -- Calculate total minutes from start of day
    local total_minutes = (vana_hours * 60) + vana_minutes;

    if formatted then
        return string.format("%d:%02d", vana_hours, vana_minutes)
    end
    return total_minutes
end

local zone_bgm_cache = T{
    day = 0,
    night = 0,
    solo = 0,
    party = 0
};

-- Memory pointer for zone BGM data
local zone_bgm_ptr = nil;

function initializeZoneBGMPointer()
    -- Try to find the zone BGM data in memory
    -- This signature should point to the zone music structure
    zone_bgm_ptr = ashita.memory.find('FFXiMain.dll', 0, 'A1????????85C074??8B88', 0, 0);
    if zone_bgm_ptr ~= 0 then
        -- Read the pointer from the found address
        zone_bgm_ptr = ashita.memory.read_uint32(zone_bgm_ptr + 1);
        return true;
    end
    return false;
end

function readZoneBGMFromMemory()
    if zone_bgm_ptr == nil or zone_bgm_ptr == 0 then
        return false;
    end

    local base_ptr = ashita.memory.read_uint32(zone_bgm_ptr);
    if base_ptr == 0 then
        return false;
    end

    -- Read BGM IDs from memory offsets
    zone_bgm_cache.day = ashita.memory.read_uint16(base_ptr + 0x10);
    zone_bgm_cache.night = ashita.memory.read_uint16(base_ptr + 0x12);
    zone_bgm_cache.solo = ashita.memory.read_uint16(base_ptr + 0x14);
    zone_bgm_cache.party = ashita.memory.read_uint16(base_ptr + 0x16);

    return (zone_bgm_cache.day ~= 0 or zone_bgm_cache.night ~= 0 or
            zone_bgm_cache.solo ~= 0 or zone_bgm_cache.party ~= 0);
end

function getZoneBGMTable()
    -- Try to read from memory first if available
    if zone_bgm_ptr ~= nil and zone_bgm_ptr ~= 0 then
        readZoneBGMFromMemory();
    end
    return zone_bgm_cache
end

function getConditionalSongTranslation(song)
    local zone_bgm_table = getZoneBGMTable()

    -- Handle "zone" placeholder - use current zone's day/night music
    if song == music.songs.others.zone then
        if playerInReive() then
            song = music.songs.seekers_of_adoulin.breaking_ground
        elseif timeIsDaytime() then
            song = zone_bgm_table.day
        else
            song = zone_bgm_table.night
        end

        -- Check if cache is empty and return nil to indicate it needs initialization
        if song == 0 or song == nil then
            return nil, 'Zone BGM cache not initialized. Please zone once to populate.'
        end

    -- Handle "normal" placeholder - use zone's original battle music
    elseif song == music.songs.others.normal then
        if playerInParty() then
            song = zone_bgm_table.party
        else
            song = zone_bgm_table.solo
        end

        -- Check if cache is empty and return nil to indicate it needs initialization
        if song == 0 or song == nil then
            return nil, 'Zone BGM cache not initialized. Please zone once to populate.'
        end
    end

    return song, nil
end

function getPlayerBuffs()
    local player = AshitaCore:GetMemoryManager():GetPlayer();
    if player == nil then
        return T{};
    end

    -- GetBuffs() returns an array, convert to proper table
    local buffs = T{};
    local buff_array = player:GetBuffs();
    for i = 1, 32 do
        local buff_id = buff_array[i];
        if buff_id and buff_id ~= 0 and buff_id ~= 255 then
            table.insert(buffs, buff_id);
        end
    end
    return buffs;
end

function timeIsDaytime()
    local current_time = tonumber(getCurrentTime())
    return current_time >= 6*60 and current_time <= 18*60
end

function playerIsFighting()
    local entity = GetPlayerEntity();
    if entity == nil then
        return false;
    end
    return entity.Status == player.statuses.fighting;
end

function playerInParty()
    local party = AshitaCore:GetMemoryManager():GetParty();
    if party == nil then
        return false;
    end

    -- Check if any alliance member exists beyond slot 0 (self)
    for i = 1, 17 do
        if party:GetMemberIsActive(i) == 1 then
            return true;
        end
    end
    return false;
end

function playerInReive()
    return getPlayerBuffs():contains(player.buffs.reiveMark)
end

function frequencyValid(frequency)
    return stations.frequencies[tostring(frequency)] ~= nil
end

function radioValid(radio)
    return stations.receivers[radio] ~= nil or radio == '*'
end

function categoryValid(category) 
    return stations.categories[category] ~= nil
end

function listTypeValid(list_type) 
    return help.lists[list_type] ~= nil
end

function handleInjectionNeeds()
    if needs_inject then
        injectBattleMusic()
        needs_inject = false;
    end
end

--[[
* event: load
* desc : Event called when the addon is being loaded.
--]]
ashita.events.register('load', 'load_cb', function ()
    -- Try to initialize memory pointer for direct BGM reading
    if initializeZoneBGMPointer() then
        if readZoneBGMFromMemory() then
            print(string.format('[Battle Stations] Loaded. BGM cache initialized from memory: day=%d night=%d solo=%d party=%d',
                zone_bgm_cache.day, zone_bgm_cache.night, zone_bgm_cache.solo, zone_bgm_cache.party));
        else
            print('[Battle Stations] Loaded. Zone BGM cache will populate on zone change.');
        end
    else
        print('[Battle Stations] Loaded. Using packet-based BGM cache (will populate on zone change).');
    end
end);

--[[
* event: unload
* desc : Event called when the addon is being unloaded.
--]]
ashita.events.register('unload', 'unload_cb', function ()
    local music_type = music.types.battle_solo
    local zone_bgm_table = getZoneBGMTable()
    local song = zone_bgm_table.solo

    if playerInParty() then
       music_type = music.types.battle_party
       song = zone_bgm_table.party
    end

    -- Restore original battle music
    local packet = struct.pack('bbbbHHH', 0x5F, 0x00, 0x00, 0x00, music_type, song, 0):totable();
    AshitaCore:GetPacketManager():AddIncomingPacket(0x05F, packet);
end);

--[[
* event: packet_in
* desc : Event called when the addon is processing incoming packets.
--]]
ashita.events.register('packet_in', 'packet_in_cb', function (e)
    -- Zone update packet (0x00A) - cache BGM info
    if e.id == packets.inbound.zone_update then
        zone_bgm_cache.day = struct.unpack('H', e.data, 0x10);
        zone_bgm_cache.night = struct.unpack('H', e.data, 0x12);
        zone_bgm_cache.solo = struct.unpack('H', e.data, 0x14);
        zone_bgm_cache.party = struct.unpack('H', e.data, 0x16);
    end
end);

--[[
* event: packet_out
* desc : Event called when the addon is processing outgoing packets.
--]]
ashita.events.register('packet_out', 'packet_out_cb', function (e)
    if e.id == packets.outbound.action.id then
        local packet = e.data:bytes();
        local category = packet[0x0B];
        if category == packets.outbound.action.categories.engage then
            injectBattleMusic()
        end
    end
end); 

--[[
* event: command
* desc : Event called when the addon is processing a command.
--]]
ashita.events.register('command', 'command_cb', function (e)
    -- Parse the command arguments..
    local args = e.command:args();
    if (#args == 0 or args[1] ~= '/battlestations' and args[1] ~= '/stations' and args[1] ~= '/bs') then
        return;
    end

    -- Block all related commands..
    e.blocked = true;

    -- Get command
    local command = args[2];
    if command then
        command = command:lower()
    else
        displayHelp(help.commands)
        return
    end

    local command_args = {};
    for i = 3, #args do
        table.insert(command_args, args[i]);
    end
    
    local respond = false
    local response_message = ''
    local success = true

    if command == 'list' or command == 'l' then
        local list_type = (command_args[1] or '*'):lower()
        local category = command_args[2]
        
        if help.aliases.list.stations:contains(list_type) then
            if category then
                if categoryValid(category) then
                    displayStations(category)
                
                else
                   respond = true
                   success = false
                   response_message = 'Category not recognized.'
                end
            else 
                displayStations()
            end       
        
        elseif help.aliases.list.radios:contains(list_type) then 
            displayHelp(help.radios)
            
        elseif help.aliases.list.categories:contains(list_type) then
            displayCategories()
        
        elseif help.aliases.list.all:contains(list_type) then
            displayHelp(help.radios)
            displayStations()
        
        else 
            respond = true
            success = false
            response_message = 'List type not recognized.'
        end
        
    elseif command == 'set' or command == 's' then
        respond = true
        
        local frequency = command_args[1]:lower()
     
        local radio = (command_args[2] or '*'):lower()
        
        if not frequencyValid(frequency) then
            success = false
            response_message = 'Frequency not recognized.'
        
        elseif not radioValid(radio) then
            success = false
            response_message = 'Radio not recognized.'           
        else 
            needs_inject = true
            
            local context = 'radio'
            
            setStation(radio, tonumber(frequency))
            
            if radio == '*' then
                context = 'radios'
                radio = 'Solo and Party'
            end
            
            response_message = buildSetResponseMessage(
                radio:ucfirst(), 
                context, 
                frequency, 
                getFrequencyObjByValue(frequency).callSign
            )..'.'
        end

    elseif command == 'get' or command == 'g' then
        respond = true
        
        local current_stations = resolveCurrentStations()
        local radio = (command_args[1] or '*'):lower()
        local frequency = current_stations[radio]
        local frequency2 = current_stations.party
        local individual = false
        
        if not radioValid(radio) then
            success = false
            response_message = 'Radio not recognized.'
        else
            local context = 'radio is'
            
            if radio == '*' then
                frequency = current_stations.solo
                
                if current_stations.party ~= current_stations.solo then
                   individual = true
                else 
                   context = 'radios are'
                   radio = 'Solo and Party'    
                end  
            end
            
            if not individual then
                response_message = buildGetResponseMessage(
                    ucFirst(radio), 
                    context, 
                    frequency, 
                    getFrequencyObjByValue(frequency).callSign
                )..'.'
   
            else
                local solo_message = buildGetResponseMessage(
                    ucFirst(stations.receivers.solo), 
                    context, 
                    frequency, 
                    getFrequencyObjByValue(frequency).callSign
                )
                
                local party_message = buildGetResponseMessage(
                   ucFirst(stations.receivers.party), 
                   context, 
                   frequency2, 
                   getFrequencyObjByValue(frequency2).callSign
                )
                
                response_message = solo_message..' and '..party_message..'.'
            end    
        end
    elseif command == 'try' or command == 't' then
        respond = true

        local frequency = command_args[1]:lower()

        if not frequencyValid(frequency) then
            success = false
            response_message = 'Frequency not recognized.'

        else
            -- Get the song for this frequency
            local frequencyObj = getFrequencyObjByValue(frequency)
            local song = frequencyObj.song

            -- Apply conditional translations if needed
            local error_msg
            song, error_msg = getConditionalSongTranslation(song)

            if song == nil then
                success = false
                response_message = error_msg
            else
                -- Inject the music immediately
                injectMusic(song)

                response_message = buildTryResponseMessage(
                    frequency,
                    frequencyObj.callSign
                )..'.'
            end
        end
    elseif command == 'default' or command == 'd' then
        respond = true 
        
        local radio = (command_args[1] or '*'):lower()
        
        if not radioValid(radio) then
            success = false
            response_message = 'Radio not recognized.'           
        else 
            needs_inject = true
            
            local frequency = default_settings.stations.solo
            local context = 'radio'
            
            setStation(radio, tonumber(frequency))
            
            if radio == '*' then
                context = 'radios'
                radio = 'Solo and Party'
            end
            
            response_message = buildSetResponseMessage(
                radio:ucfirst(), 
                context, 
                frequency, 
                getFrequencyObjByValue(frequency).callSign
            )..'.'
        end
       
    elseif command == 'normal' or command == 'n' then
        respond = true 
        
        local radio = (command_args[1] or '*'):lower()
        
        if not radioValid(radio) then
            success = false
            response_message = 'Radio not recognized.'           
        else
            needs_inject = true
        
            local frequency = '107.2'
            local context = 'radio'
            
            setStation(radio, tonumber(frequency))
            
            if radio == '*' then
                context = 'radios'
                radio = 'Solo and Party'
            end
            
            response_message = buildSetResponseMessage(
                radio:ucfirst(), 
                context, 
                frequency, 
                getFrequencyObjByValue(frequency).callSign
            )..'.'
        end
        
    elseif command == 'reload' or command == 'r' then
        AshitaCore:GetChatManager():QueueCommand(1, '/addon reload battlestations');

    elseif command == 'about' or command == 'a' then
        displayHelp(help.about)

    elseif command == 'help' or command == 'h' then
        displayHelp(help.commands)
             
    else
        displayHelp(help.commands)
    end

    if respond then
        displayResponse(
            buildCommandResponse(response_message, success)
        )
    end

    handleInjectionNeeds()
end);