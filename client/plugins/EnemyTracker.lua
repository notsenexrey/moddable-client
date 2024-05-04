local unfriendly = {1, 175/255, 175/255, 1}
local friendly = {1, 1, 1, 1}
local harmony = {220/255, 1, 220/255, 1}
local summon = {192/255, 192/255, 192/255, 1}

local npcs_set = {'Inala', 'Gomald', 'Tavelor', 'Sholop', 'Darklow', 'Wodon', 'Magerlin', 'Gurun'}
local npcs = {}

local creatures_set = {
    'Rogue', 'Thief', 'Ratingar',
    'Wolf', 'White Wolf', 'Satyr', 'Elder Satyr', 'Forstyll',
    'Orc', 'Alchemist', 'Master Alchemist', 'Disciple', 'Shaman', 'Ourik', 'Grand Shaman',
    'Rat', 'Master Thief', 'Minotaur',
    'Plague Rat',
    'Rattlesnake',
    'Bat', 'Black Bat', 'Vampire Bat',
    'Skeleton Wolf', 'Skeleton', 'Skaldor', 'Lich',
    'Werewolf'
}
local creatures = {}

local function set_to_kv(s, t)
    for i, key in ipairs(s) do
        t[key] = true
    end
end

set_to_kv(npcs_set, npcs)
set_to_kv(creatures_set, creatures)

local function recognize(str)
    local t
    local n, nc, w = str:match('(%a+)(*?)(!?)')
    if creatures[n] then
        t = 'mob'
    elseif npcs[n] then
        t = 'npc'
    else
        t = 'player'
    end
    return n, t, w, nc
end

local function compare_colors(a, b)
    for k, v in next, a do
        if v ~= b[k] then return false end
    end
    return true
end

-- all detected creatures
local detected_all = {}

-- by types
local detected_npcs = {}
local detected_players = {}
local detected_creatures = {}
local detected_summon = {}

-- by status
local detected_friendly = {}
local detected_wanted = {}
local detected_unfriendly = {}
local detected_harmony = {}

local function set_up_linked_categories()
    return {
        all = detected_all,
        player = detected_players,
        mob = detected_creatures,
        summon = detected_summon,
        unfriendly = detected_unfriendly,
        wanted = detected_wanted,
        harmony = detected_harmony,
        friendly = detected_friendly,
        npc = detected_npcs,
    }
end

local linked_categories = set_up_linked_categories()

function GetDetectedCreatures(listName)
    return linked_categories[listName] or linked_categories.all
end

local color_white = {1, 1, 1, 1}

local function get_table_size(t)
    local c = 0
    for k, v in next, t do
        c = c + 1
    end
    return c
end

hook.add('PostRenderFrame', 'enemyTracker', function()
    local y = 200
    local font = love.graphics.getFont()
    drawShadowedText(font, ('Detected players (%i):'):format(get_table_size(detected_players)), 10, y, color_white)
    for k, v in next, detected_players do
        y = y + 16
        drawShadowedText(font, v.name, 16, y, v.status == 'friend' and friendly or (v.status == 'enemy' and unfriendly or harmony))
    end
    if get_table_size(detected_unfriendly) > 0 then
        y = y + 16
        drawShadowedText(font, ('(%i) unfriendly players'):format(get_table_size(detected_unfriendly)), 10, y, unfriendly)
    end
    if get_table_size(detected_wanted) > 0 then
        y = y + 16
        drawShadowedText(font, ('(%i) wanted players'):format(get_table_size(detected_wanted)), 10, y, unfriendly)
    end

    y = y + 32
    drawShadowedText(font, ('Detected creatures (%i):'):format(get_table_size(detected_creatures)), 10, y, color_white)
    for k, v in next, detected_creatures do
        y = y + 16
        drawShadowedText(font, v.name, 16, y, v.status == 'friend' and friendly or (v.status == 'enemy' and unfriendly or summon))
    end
    if get_table_size(detected_summon) > 0 then
        y = y + 16
        drawShadowedText(font, ('(%i) summons'):format(get_table_size(detected_summon)), 10, y, summon)
    end
    y = y + 32
    drawShadowedText(font, ('Detected NPCs (%i):'):format(get_table_size(detected_npcs)), 10, y, color_white)
    for k, v in next, detected_npcs do
        y = y + 16
        drawShadowedText(font, v.name, 16, y, v.status == 'friend' and friendly or (v.status == 'enemy' and unfriendly or harmony))
    end
end)

local function register_creature(id, name, type, status, isWanted, isNameChanged)
    local linked_containers = {}
    if type == 'mob' then
        table.insert(linked_containers, detected_creatures)
        if status == 'summon' then
            table.insert(linked_containers, detected_summon)
        end
    elseif type == 'npc' then
        table.insert(linked_containers, detected_npcs)
    elseif type == 'player' then
        table.insert(linked_containers, detected_players)
    end
    if type == 'player' and status == 'friend' then
        table.insert(linked_containers, detected_friendly)
    end
    if type == 'player' and status == 'enemy' then
        table.insert(linked_containers, detected_unfriendly)
    end
    if type == 'player' and status == 'harmony' then
        table.insert(linked_containers, detected_harmony)
    end
    if isWanted then
        table.insert(linked_containers, detected_wanted)
    end

    local creature_data = {
        id = id,
        name = name,
        type = type,
        isWanted = isWanted,
        isNameChanged = isNameChanged,
        status = status,
        linked_containers = linked_containers
    }

    detected_all[creature_data.id] = creature_data
    for _, container in next, creature_data.linked_containers do
        container[creature_data.id] = creature_data
    end
end

local function remove_creature(id)
    local creature_data = detected_all[id]
    if creature_data then
        local containers = creature_data.linked_containers
        if containers then
            for _, container in next, containers do
                container[id] = nil
            end
            detected_all[id] = nil
        end
    end
end

hook.add('onCleanupText', 'enemyTracker', function()
    detected_all = {}
    detected_npcs = {}
    detected_players = {}
    detected_creatures = {}
    detected_friendly = {}
    detected_wanted = {}
    detected_unfriendly = {}
    detected_harmony = {}
    detected_summon = {}
    linked_categories = set_up_linked_categories()
    hook.call('OnEnemyReset')
end)

hook.add('onRemoveText', 'enemyTracker', function(textId, textData)
    remove_creature(textId)
end)

local status_order_check = {'friendly', 'unfriendly', 'harmony', 'summon'}
local status_value = {'friend', 'enemy', 'harmony', 'summon'}

hook.add('onSetText', 'enemyTracker', function(textId, textData)
    local color = textData.color
    if
        not compare_colors(color, friendly) and
        not compare_colors(color, unfriendly) and
        not compare_colors(color, harmony) and
        not compare_colors(color, summon)
    then return end

    local text = textData.string
    if #text:split(' ') > 2 then return end

    local style = textData.style
    local name, type, isWanted, nameChange = recognize(text)
    local status_pairs = {
        friendly = compare_colors(color, friendly),
        unfriendly = compare_colors(color, unfriendly),
        harmony = compare_colors(color, harmony),
        summon = compare_colors(color, summon)
    }
    isWanted = isWanted == '!'
    nameChange = nameChange == '*'

    local status
    for ind, k in ipairs(status_order_check) do
        if status_pairs[k] == true then
            status = status_value[ind]
            break
        end
    end

    register_creature(textId, name, type, status, isWanted, nameChange)
end)

hook.add('onMoveText', 'enemyTracker', function(textId, textData, oldX, oldY)

end)