local LOCATION = {
    NONE = 0,
    NEW = 1,
    MEADOW = 2,
    NOOB_CAVE = 3,
    INALA = 4,
    RECOVERY = 5,
    TOWNV = 6,
    TAVELOR = 7,
    INN = 8,
    GOMALD = 9,
    PVAULT = 10,
    GVAULT = 11,
    TOWNH = 12,
    GRASSY = 13,
    ROGUES = 14,
    RATINGAR = 15,
    STONY = 16,
    ORC_LAIR = 17,
    DARKLOW = 18,
    GRAND_SHAMAN = 19,
    MAGERLIN = 20,
    ALCHEMIST = 21,
    DEEP_ALCHEMIST = 22,
    CAVE = 23,
    GURUN = 24,
    ORBS = 25,
    VAMP_CAVE = 26,
    FOREST = 27,
    WOLF_CAVE = 28,
    WODON = 29,
    MAZE = 30,
    DESERT = 31,
    GURUN_OLD = 32,
    TOMB = 33,
    CRYPT = 34,
    SHOLOP = 35,
    LYSIS = 36,
}

-- PORTALS contains all available entrances for each location
-- portal data contains:
-- > current location id
-- > where the portal goes to (target location id)
-- > position where player spawns at after changing location through THIS portal
-- > direction from where you may enter the portal (from which side basically)

local PORTALS = {
    list = {},
    DIRECTIONS = {
        UP = 0,
        LEFT = 1,
        DOWN = 2,
        RIGHT = 3
    },
    create = function(self, pos, spawnpos, dir, cZone, tZone)
        local portals = self.list
        local id = #portals + 1
        local portalData = {
            id = id,
            pos = pos,
            spawnpos = spawnpos,
            dir = dir,
            cZone = cZone,
            tZone = tZone
        }
        portals[id] = portalData
    end,
    createLinked = function(self, pos, spawnpos, dir, cZone, tZone)
        self:create(pos, spawnpos, dir, cZone, tZone)
        self:create(spawnpos, pos, (dir + 2) % 4, tZone, cZone)
    end
}

PORTALS:createLinked({x = 0, y = 0}, {x = 0, y = 0}, PORTALS.DIRECTIONS.DOWN, LOCATION.PVAULT, LOCATION.GOMALD) -- pvault -> gomald
PORTALS:createLinked({x = 156, y = 260}, {x = 0, y = 0}, PORTALS.DIRECTIONS.DOWN, LOCATION.GOMALD, LOCATION.TOWNH) -- gomald -> horizontal
PORTALS:createLinked({x = -336, y = 120}, {x = 0, y = 0}, PORTALS.DIRECTIONS.DOWN, LOCATION.TOWNH, LOCATION.TOWNV) -- horizontal -> vertical
PORTALS:createLinked({x = 56, y = 56}, {x = 0, y = 0}, PORTALS.DIRECTIONS.RIGHT, LOCATION.TOWNH, LOCATION.TAVELOR) -- horizontal -> tavelor
PORTALS:createLinked({x = -200, y = 120}, {x = 0, y = 0}, PORTALS.DIRECTIONS.DOWN, LOCATION.TOWNH, LOCATION.SHOLOP) -- horizontal -> sholop
PORTALS:createLinked({x = -408, y = 0}, {x = 0, y = 0}, PORTALS.DIRECTIONS.UP, LOCATION.TOWNH, LOCATION.INALA) -- horizontal -> inala
PORTALS:createLinked({x = -188, y = -164}, {x = 0, y = 0}, PORTALS.DIRECTIONS.UP, LOCATION.INALA, LOCATION.RECOVERY) -- inala -> recovery room
PORTALS:createLinked({x = -524, y = -0}, {x = 0, y = 0}, PORTALS.DIRECTIONS.DOWN, LOCATION.INALA, LOCATION.MEADOW) -- inala -> meadow
PORTALS:createLinked({x = -1436, y = -184}, {x = 0, y = 0}, PORTALS.DIRECTIONS.UP, LOCATION.MEADOW, LOCATION.NOOB_CAVE) -- meadow -> noob cave
PORTALS:createLinked({x = 0, y = 260}, {x = 0, y = 0}, PORTALS.DIRECTIONS.DOWN, LOCATION.TOWNV, LOCATION.GRASSY) -- vertical -> grassy
PORTALS:createLinked({x = -288, y = 2148}, {x = 0, y = 0}, PORTALS.DIRECTIONS.UP, LOCATION.GRASSY, LOCATION.LYSIS) -- grassy -> lysis
PORTALS:createLinked({x = -2564, y = 2376}, {x = 0, y = 0}, PORTALS.DIRECTIONS.LEFT, LOCATION.GRASSY, LOCATION.STONY) -- grassy -> stony
PORTALS:createLinked({x = -2116, y = -424}, {x = 0, y = 0}, PORTALS.DIRECTIONS.UP, LOCATION.STONY, LOCATION.ORC_LAIR) -- stony -> orc lair
PORTALS:createLinked({x = -576, y = -1292}, {x = 0, y = 0}, PORTALS.DIRECTIONS.LEFT, LOCATION.ORC_LAIR, LOCATION.ALCHEMIST) -- orc lair -> m1

-- hot function for movement call
-- argument 'dir' is clockwise defined int for each direction

-- how to use:
-- i want to go right-top:
-- MovementController:startWalking(2)
local MovementController = {
    dirKeys = {'W','E','D','C','S','Z','A','Q'}, -- keys
    walkingTo = false,
    startWalking = function(self, dir)
        local curWalk = self.walkingTo
        if dir == curWalk then return end 
        if curWalk then
            UserInput.Handler:keyboard(UserInput.ScancodeAdapter(self.dirKeys[curWalk]), Packet.MessageBuilder.KEYBOARD_ACTION.RELEASED)
            self.walkingTo = false
        end
        UserInput.Handler:keyboard(UserInput.ScancodeAdapter(self.dirKeys[dir]), Packet.MessageBuilder.KEYBOARD_ACTION.PRESSED)
        self.walkingTo = dir
    end,
}

-- NOTE:
-- vars 'textData' in onSetText, onRemoveText, onMoveText are tables
-- vars named 'text' like in Game_EVENTNAME kind of events are strings

-- called when player instance is initialized (look up in plugins/PlayerController.lua)
hook.add('Player_Init', 'bot', function(ply)

end)

-- 'isCameraMoved' is true when player goes out of visible view so camera is shifting with dx dy offsets
-- not really worth using that variable, it's existing for no reason
hook.add('Player_Moved', 'bot', function(self, dx, dy, isCameraMoved)
end)

-- called if player zoned. i want to get bot saving current location when he logs out or find a way to detect current location after bot logged on
hook.add('Player_ChangedLocation', 'bot', function(ply, x, y)
end)

-- called, when player lose his current position due getting begoned or casting teleport scroll
-- it almost works good, but there's a glitch when player steps on some object in world and he moves up
-- and that triggers this hook
-- todo: i know how to fix it, i was just lazy
hook.add('Player_LostPosition', 'bot', function(ply, x, y)
end)

-- player's stats in left bottom corner
-- Attack: X(Y) Defense: Z Gold: N
-- variable 'text' is a plain text
hook.add('Game_CharacterStatsUpdate', 'bot', function(textId, text)
end)

-- messages appearing in left bottom above stats
-- may contain different messages:
-- 1. hints
-- 2. tos
-- 3. trade menu
-- 4. guildinfo
-- 5. skills
hook.add('Game_HintChange', 'bot', function(textId, text)
end)

-- Centerized message at the top
hook.add('Game_OnBroadcastMessage', 'bot', function(textId, text)
end)

-- Basically, when player is attacking some creature,
-- the health bar appears on screen
-- but it ONLY appears, when creature has 5 levels less in life skill
hook.add('Game_OnFocusTarget', 'bot', function(textId, text)
end)

-- Messages appearing in left top
-- ex: while typing, or drinking potions, or resisting some spell
hook.add('Game_OnStatusMessage', 'bot', function(textId, text)
end)

-- This shit is defined in original client, but technically never been used
hook.add('Game_OnCenterizedMessage', 'bot', function(textId, text)
end)