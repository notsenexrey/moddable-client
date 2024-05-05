local Main = { Commands = {}, WinCommands = {}, Layers = {} }
Main.Enums = Packet.MessageDecomposer.ENUMS_CMD
local E = Main.Enums
local C = Main.Commands

-- Looking up for top subwin under mouse
local function isBetween(x, min, max)
    return x >= min and x <= max
end

function compare_colors(a, b)
    for k, v in next, a do
        if v ~= b[k] then return false end
    end
    return true
end

function Main:getHoveredPanel(x, y)
    local top = 0
    for k, v in pairs(self.Layers) do
        if k > top and isBetween(x, v.x, v.x + v.w) and isBetween(y, v.y, v.y + v.h) then
            top = k
        end
    end
    return top
end

-- Window Control Commands
do

C[E.CREATE_WINDOW] = function(data)
    love.window.setTitle(data.name)
    love.window.setMode(data.w, data.h, {
        vsync = 1,
        stencil = false,
        msaa = 0
    })
    print('!!! Graphics.main.lua CREATE_WINDOW func: set eventsListener mode to passed value')
    C[E.CREATE_SUB_WINDOW]({
        subwindowId = 0,
        w = data.w,
        h = data.h,
        x = 0,
        y = 0
    })
    Main.windowId = data.winid
    Main.cursorX = 0
    Main.cursorY = 0
    Main.colorCache = {}
    Main.resourceCache = {}
    Main.playingSounds = {}
    hook.call('onStart', data.winid, data.w, data.h)
end

C[E.ONE_FRAME_NO_INFO] = function(data)
    Main.activeId = 0
    Main.active = Main.Layers[0]
    local layer = Main.active
    if layer then
        love.graphics.setColor(layer.currentColor)
        love.graphics.setCanvas(layer.canvas)
    end

    local frameStartedAt = love.timer.getTime()
    hook.call('preFrame', #data.render)
    for orderedId, cmdData in ipairs(data.render) do
        local foo = C[cmdData.id]
        if foo then
            -- print(Packet.MessageDecomposer.R_ENUMS_CMD[cmdData.id] or ('wtf'..cmdData.id))
            foo(cmdData.data)
        else
            local errMsg = 'unregistered command id (packet id: %s, command id: %s, orderedId: %s)'
            print(errMsg:format(packetId, cmdData.id, orderedId))
            -- Session.Session:shutdown()
        end
    end
    hook.call('postFrame', #data.render, love.timer.getTime() - frameStartedAt)

    love.graphics.setCanvas()
end

-- same as no info, but excluding network bandwidth
C[E.ONE_FRAME_WITH_INFO] = function(data)
    -- that's PING_ID_BANDWIDTH_CHECK command which is unnecessary to be sent to the server
    C[E.ONE_FRAME_NO_INFO](data)
end

C[E.CONTROL_SUBWINDOWS] = function(data)
    C[data.instructions.id](data.instructions.data)
end

C[E.USE_GLOBAL_RESOURCE] = function(data)
    C[data.rsrcData.id](data.rsrcData.data, data.rsrcId)
end

end

-- Render Commands
do
    C[E.DRAW_FILLED_RECT_AT_Y_PLUS_ONE] = function(data)
        Main.cursorY = Main.cursorY + Main.active.rectSizeH
        love.graphics.rectangle('fill', Main.cursorX, Main.cursorY, Main.active.rectSizeW, Main.active.rectSizeH)
    end

    C[E.DRAW_FILLED_RECT_AT_X_PLUS_ONE] = function(data)
        Main.cursorX = Main.cursorX + Main.active.rectSizeW
        love.graphics.rectangle('fill', Main.cursorX, Main.cursorY, Main.active.rectSizeW, Main.active.rectSizeH)
    end

    C[E.DRAW_FILLED_RECT_AT_DY] = function(data)
        Main.cursorY = Main.cursorY + Main.active.rectSizeH * data.delta
        love.graphics.rectangle('fill', Main.cursorX, Main.cursorY, Main.active.rectSizeW, Main.active.rectSizeH)
    end

    C[E.DRAW_FILLED_RECT_AT_DX] = function(data)
        Main.cursorX = Main.cursorX + Main.active.rectSizeW * data.delta
        love.graphics.rectangle('fill', Main.cursorX, Main.cursorY, Main.active.rectSizeW, Main.active.rectSizeH)
    end

    C[E.DRAW_FILLED_RECT_AT_BLOCK_XY] = function(data)
        Main.cursorX = data.x * Main.active.rectSizeW
        Main.cursorY = data.y * Main.active.rectSizeH
        love.graphics.rectangle('fill', Main.cursorX, Main.cursorY, Main.active.rectSizeW, Main.active.rectSizeH)
    end

    -- Other colors used in the health bar layer's palette:
    -- 'border': {1, 176/255, 176/255, 1}
    -- 'health': {1, 64/255, 64/255, 1}
    -- 'background': {64/255, 64/255, 64/255, 1}
    -- 'white': {1, 1, 1, 1}

    local health_color = {1, 64/255, 64/255, 1}
    local hp_bar_height = nil
    local hp_segment_height = nil
    local hp_current = 0
    local hp_max = 0
    local hud_font = love.graphics.newFont(24)

    hook.add('PostRenderFrame', 'health', function()
        local w, h, fl = love.window.getMode()
        drawShadowedText(hud_font, ('%i/%i'):format(hp_current, hp_max), w * 0.5, 10, {1, 0.2, 0.2, 1}, 1, 1)
    end)

    C[E.DRAW_FILLED_RECT_AT_XY] = function(data)
        Main.cursorX = data.x
        Main.cursorY = data.y
        love.graphics.rectangle('fill', Main.cursorX, Main.cursorY, Main.active.rectSizeW, Main.active.rectSizeH)

        -- Health Bar tracking here
        if Main.activeId == 1 then
            local currentColor = Main.active.currentColor
            if compare_colors(currentColor, health_color) then
                local w, h = Main.active.rectSizeW, Main.active.rectSizeH
                local current_bar_size = Main.active.h
                if not hp_bar_height or hp_bar_height ~= current_bar_size then
                    hp_bar_height = current_bar_size
                    hp_segment_height = h
                    hp_max = math.floor(hp_bar_height / (hp_segment_height + 1))
                end
                local prev_hp = hp_current
                local new_hp = math.floor((hp_bar_height - data.y) / (hp_segment_height + 1))
                if prev_hp == new_hp then return end
                hp_current = new_hp
                hook.call('HealthChanged', prev_hp, new_hp)
            end
        end
    end

    C[E.DRAW_FILLED_RECT_AT_Y_PLUS_ONE_REPEAT] = function(data)
        for i = 1, data.repc do
            C[E.DRAW_FILLED_RECT_AT_Y_PLUS_ONE]()
        end
    end

    C[E.SET_FILLED_RECT_SIZE] = function(data)
        Main.active.rectSizeW = data.w
        Main.active.rectSizeH = data.h
    end

    C[E.DRAW_PIXEL] = function(data)
        love.graphics.points(data.x, data.y)
    end

    C[E.COPY_AREA] = function(data)
        local signX = (data.destxsign == 0) and 1 or -1
        local offsetX = data.destx * signX
        local signY = (data.destysign == 0) and 1 or -1
        local offsetY = data.desty * signY

        local r,g,b,a = love.graphics.getColor()
        love.graphics.setColor({1,1,1,1})

        local buffer = love.graphics.newCanvas(data.w, data.h)
        local prevCanvas = love.graphics.getCanvas()

        love.graphics.setCanvas(buffer)
        love.graphics.draw(prevCanvas, -data.srcx, -data.srcy)

        love.graphics.setCanvas(prevCanvas)
        love.graphics.draw(buffer, offsetX, offsetY)

        buffer:release()
        love.graphics.setColor({r,g,b,a})

        if Main.activeId == 0 and data.destx == 4 or data.desty == 4 then
            hook.call('onCameraMove', offsetX, offsetY)
        end
    end

    local function normalizeColor(colorTable)
        for k, v in pairs(colorTable) do
            colorTable[k] = v / 255
        end
    end

    C[E.SET_COLOR] = function(data)
        local layer = Main.active
        local color = {data.r, data.g, data.b, 255}
        normalizeColor(color)
        layer.currentColor = color
        love.graphics.setColor(color)
        love.graphics.setBlendMode("alpha", "alphamultiply")
    end

    C[E.SET_COLOR_WITH_ALPHA] = function(data)
        local layer = Main.active
        local color = {data.r, data.g, data.b, data.a}
        normalizeColor(color)
        layer.currentColor = color
        love.graphics.setColor(color)
        love.graphics.setBlendMode("replace", "premultiplied")
    end

    -- Bitwise right shift
    local function right_shift(num, shift)
        return math.floor(num / 2 ^ shift)
    end

    -- Bitwise left shift
    local function left_shift(num, shift)
        return num * 2 ^ shift
    end

    -- Bitwise AND
    local function bitwise_and(num1, num2)
        local result = 0
        local bit_mask = 1

        while num1 > 0 and num2 > 0 do
            local bit1 = num1 % 2
            local bit2 = num2 % 2

            if bit1 == 1 and bit2 == 1 then
                result = result + bit_mask
            end

            num1 = math.floor(num1 / 2)
            num2 = math.floor(num2 / 2)
            bit_mask = bit_mask * 2
        end

        return result
    end

    C[E.SET_COLOR_BASED_ON_CACHE] = function(data)
        local layer = Main.active
        local colorDelta = data.colorDelta
        local r = right_shift(colorDelta, 5) - 4
        local g = right_shift(bitwise_and(colorDelta, 31), 2) - 4
        local b = bitwise_and(colorDelta, 3) - 2
        local cachedColor = Main.colorCache[data.cacheid]
        if not cachedColor then
            print('cachedColor is nil')
            return
        end
        local color = {
            cachedColor[1] + r/255,
            cachedColor[2] + g/255,
            cachedColor[3] + b/255,
            1
        }
        -- normalizeColor(color)
        layer.currentColor = color
        love.graphics.setColor(color)
        love.graphics.setBlendMode("alpha", "alphamultiply")
    end

    C[E.CACHE_CURRENT_COLOR] = function(data)
        local cacheId = data.cacheid
        local layer = Main.active
        local color = layer.currentColor
        Main.colorCache[cacheId] = color
    end

    C[E.LOAD_COLOR_FROM_CACHE] = function(data)
        local cacheId = data.cacheid
        local layer = Main.active
        local color = Main.colorCache[cacheId]
        layer.currentColor = color  
        if color then
            love.graphics.setColor(color)
        else
            love.graphics.setColor({1,1,1,1})
            print('trying to set an invalid color')
        end
        love.graphics.setBlendMode("alpha", "alphamultiply")
    end

end

-- Draw Text Commands
do
    local color_white = {1, 1, 1, 1}
    local STATIC_IDS = {
        [2] = 'CHARACTER_STATS',
        [3] = 'LEFT_BOTTOM',
        [4] = 'BROADCAST_MSG',
        [100] = 'HP_BAR_TARGET_NAME',
        [65001] = 'LEFT_TOP',
        [65535] = 'CENTERIZED',
    }
    local STATIC_NAMES = {
        CHARACTER_STATS = 2,
        LEFT_BOTTOM = 3,
        BROADCAST_MSG = 4,
        HP_BAR_TARGET_NAME = 100,
        LEFT_TOP = 65001,
        CENTERIZED = 65535,
    }
    local STATIC_HOOK_NAMES = {
        [2] = 'Game_CharacterStatsUpdate',
        [3] = 'Game_HintChange',
        [4] = 'Game_OnBroadcastMessage',
        [100] = 'Game_OnFocusTarget',
        [65001] = 'Game_OnStatusMessage',
        [65535] = 'Game_OnCenterizedMessage'
    }
    local STATIC_COLOR = {
        [2] = color_white,
        [3] = {1, 252/255, 191/255, 1},
        [4] = color_white,
        [5] = color_white,
        [65001] = color_white,
        [65535] = color_white
    }
    local STATIC_POSITION = {
        [2] = function(layer, text, x, y)
            x = 10
            y = layer.h - text:getHeight() - 5
            return x, y
        end,
        [3] = function(layer, text, x, y)
            x = 10
            y = layer.h - 10
            return x, y
        end,
        [4] = function(layer, text, x, y)
            x = (layer.w - text:getWidth()) * 0.5
            y = 10
            return x, y
        end,
        [100] = function(layer, text, x, y)
            x = layer.w * 0.5
            y = 2 + text:getHeight() * 2
            return x, y
        end,
        [65001] = function(layer, text, x, y)
            x = 10
            y = 10
            return x, y
        end,
        [65535] = function(layer, text, x, y)
            x = x
            y = (layer.h - text:getHeight()) * 0.5
            return x, y
        end
    }

    C[E.SET_ON_SCREEN_TEXT] = function(data)
        local str = data.textContent
        local textId = data.textId

        if textId == 0 then
            Main.active.textList = {
                [4] = Main.active.textList[4]
            }
            hook.call('onCleanupText')
            return
        end

        if str == '' then
            local textData = Main.active.textList[textId]
            Main.active.textList[textId] = nil
            hook.call('onRemoveText', textId, textData)
            return
        end

        local color = STATIC_COLOR[textId] or Main.active.currentColor

        local x = data.x
        local y = data.y
        local shift = data.lineShift
        local style = data.style
        local font = love.graphics.getFont()

        if STATIC_POSITION[textId] then
            local text = love.graphics.newText(font, str)
            x, y = STATIC_POSITION[textId](Main.active, text, x, y)
        end

        local styleTypes = {
            [0] = 'plain',
            [1] = 'italics',
            [2] = 'bold',
            [3] = 'small' -- potency conceal
        }

        local text = {
            x = x,
            y = y,
            string = str,
            font = font,
            style = styleTypes[style],
            shift = shift,
            color = color
        }
        if STATIC_HOOK_NAMES[textId] then
            hook.call(STATIC_HOOK_NAMES[textId], textId, text.string)
        else
            hook.call('onSetText', textId, text)
        end
        Main.active.textList[textId] = text
    end

    C[E.MOVE_ON_SCREEN_TEXT] = function(data)
        local textId = data.textId
        local x = data.x
        local y = data.y
        local shift = data.lineShift

        if textId == 0 then
            Main.active.textList = {
                [4] = Main.active.textList[4]
            }
            return
        end

        if str == '' then
            Main.active.textList[textId] = nil
            return
        end

        if STATIC_POSITION[textId] then
            local text = love.graphics.newText(font, str)
            x, y = STATIC_POSITION[textId](Main.active, text, x, y)
        end

        local text = Main.active.textList[textId]
        if not text then
            print('trying to move an invalid text')
            return
        end
        local oldX, oldY = text.x, text.y
        text.x = x
        text.y = y
        text.shift = shift

        if STATIC_HOOK_NAMES[textId] then
            hook.call(STATIC_HOOK_NAMES[textId], text)
        else
            hook.call('onMoveText', textId, text, oldX, oldY)
        end
    end
end

-- Sub Window Commands
do
    C[E.CREATE_SUB_WINDOW] = function(data)
        C[E.DESTROY_SUB_WINDOW](data)

        local canvas = love.graphics.newCanvas(data.w, data.h)
        canvas:setFilter("nearest", "nearest")

        local layer = {
            canvas = canvas,
            x = data.x,
            y = data.y,
            w = data.w,
            h = data.h,
            currentColor = {0,0,0,1},
            rectSizeW = 1,
            rectSizeH = 1,
            textList = {}
        }
        Main.Layers[data.subwindowId] = layer
        hook.call('onCreateSubwindow', data.subwindowId, layer)
        
        C[E.SWITCH_TO_SUB_WINDOW](data)
    end

    C[E.SWITCH_TO_SUB_WINDOW] = function(data)
        local prev = Main.activeId
        local new = data.subwindowId
        local layer = Main.Layers[new]
        Main.prevActiveID = prev
        Main.activeId = new
        Main.active = layer
        love.graphics.setCanvas(layer.canvas)
        hook.call('onSwitchFocus', prev, new)
    end

    C[E.SWITCH_BACK_TO_PREVIOUS_SUB_WINDOW] = C[E.SWITCH_TO_SUB_WINDOW]

    C[E.DESTROY_SUB_WINDOW] = function(data)
        local layer = Main.Layers[data.subwindowId]
        if layer then
            layer.canvas:release()
            Main.Layers[data.subwindowId] = nil
            hook.call('onDestroySubwindow', data.subwindowId, layer)
        end
    end
end

-- Global Resources
do
    C[E.RESOURCE_TYPE_IMAGE_NO_DATA] = function(data, resourceId)
        local resource = Main.resourceCache[resourceId]
        local color = { love.graphics.getColor() }
        love.graphics.setColor { 1, 1, 1, 1 }
        love.graphics.draw(resource.texture, data.x, data.y)
        love.graphics.setColor(color)
        hook.call('onDrawImage', resourceId, data.x, data.y)
    end

    C[E.RESOURCE_TYPE_PNG] = function(data, resourceId)
        local resources = Main.resourceCache
        local resource = resources[resourceId]
        if not (resource and resource.texture) then
            local t = love.graphics.newImage(love.filesystem.newFileData(data.data,'a.png'))
            resource = {
                texture = t,
                w = t:getWidth(),
                h = t:getHeight()
            }
            resources[resourceId] = resource
            local imageHash = love.data.hash('md5', data.data)
            print(#imageHash, imageHash)
        end
        
        C[E.RESOURCE_TYPE_IMAGE_NO_DATA](data, resourceId)
    end

    C[E.RESOURCE_TYPE_IMAGE_RAW] = function(data, resourceId)
        local prevCanvas = love.graphics.getCanvas()
        local pic = data.data
        local w = string.byte(pic, 1)
        local h = string.byte(pic, 2)
        local l = #pic
        local rt = love.graphics.newCanvas(w, h)
        love.graphics.setCanvas(rt)
            local c = 0
            while c < (l - 2) / 4 do	
                local x = 3 + c * 4
                local r, g, b, a = string.byte(pic, x, x + 3)
                love.graphics.setColor { r / 255, g / 255, b / 255, a / 255 }
                love.graphics.rectangle('fill', c % w, math.floor(c / w), 1, 1)
                c = c + 1
            end
        love.graphics.setCanvas(prevCanvas)
        Main.resourceCache[resourceId] = {
            texture = rt,
            w = w,
            h = h
        }
        local imageFile = rt:getImageData():encode()
        local imageHash = love.data.hash('md5', imageFile:getString())
        print(#imageHash, imageHash)
        -- love.filesystem.write()

        C[E.RESOURCE_TYPE_IMAGE_NO_DATA](data, resourceId)
    end

    C[E.RESOURCE_TYPE_SOUND_EFFECT_NO_DATA] = function(data, resourceId)
        local resources = Main.resourceCache
        local sound = resources[resourceId]
        if not sound then return end
        local volume = data.volume / 255
        local src = love.audio.newSource(sound.sdata)
        src:setVolume(volume)
        src:play()
        Main.playingSounds[data.instance] = { src = src, resourceId = resourceId }
        hook.call('onPlaySound', resourceId, data.instance)
    end

    C[E.RESOURCE_TYPE_SOUND_EFFECT] = function(data, resourceId)
        if Main.resourceCache[resourceId] then
            C[E.RESOURCE_TYPE_SOUND_EFFECT_NO_DATA](data, resourceId)
        else
            local name = data.data .. '.ogg'
            if love.filesystem.getInfo( 'cache/' .. name ) then
                local sound = assert(love.sound.newSoundData('cache/' .. name))
                Main.resourceCache[resourceId] = { sdata = sound }
                C[E.RESOURCE_TYPE_SOUND_EFFECT_NO_DATA](data, resourceId)
            else
                local url = 'https://www.aberoth.com/resource/' .. name
                local onSucceed = function(responce)
                    print('Downloaded sound ' .. name)
                    local sound = love.sound.newSoundData('cache/' .. name)
                    Main.resourceCache[resourceId] = {
                        sdata = sound
                    }
                    C[E.RESOURCE_TYPE_SOUND_EFFECT_NO_DATA](data, resourceId)
                end
                local onFailed = function(responce)
                    print('Failed downloading audio ' .. name .. ' with error code ' .. responce.code)
                end
                TaskManager:create(url, name, onSucceed, onFailed)
            end
        end
    end

    C[E.RESOURCE_TYPE_STOP_SOUND_EFFECT] = function(data, resourceId)
        local playingSounds = Main.playingSounds
        local sound = playingSounds[data.instance]
        if not (sound and sound.src) then return end
        local src = sound.src
        src:stop()
        src:release()
        playingSounds[data.instance] = nil
        hook.call('onStopSound', sound.resourceId, data.instance)
    end
end

function Main:process(data)
    -- wasnt successfully decomposed
    if not data.parsed then
        return
    end

    local winCtrlCmdId = data.parsed.id
    local winCtrlCmds = data.parsed.data

    if winCtrlCmdId < 0 and C[winCtrlCmdId] then
        -- print(Packet.MessageDecomposer.R_ENUMS_CMD[winCtrlCmdId])
        C[winCtrlCmdId](winCtrlCmds)
    end

    love.graphics.setCanvas()
end

local IGNORE_OFFSET = {
    [2] = true,
    [3] = true,
    [4] = true,
    [65001] = true,
    [65535] = true
}

local function clamp(x, min, max)
    return math.max(math.min(x, max), min)
end

local color_white = {1,1,1,1}
local color_black = {0,0,0,1}
function drawShadowedText(font, text, x, y, color, ax, ay)
    local textObj = love.graphics.newText(font, text)
    
    ax = ax or 0
    ay = ay or 0

    x = math.floor(x - textObj:getWidth() * ax)
    y = math.floor(y - font:getHeight() * ay)

    local w, h, fl = love.window.getMode()
    if Graphics.Main.Layers and Graphics.Main.Layers[0] then
        w = Graphics.Main.Layers[0].w
        h = Graphics.Main.Layers[0].h
    end

    x = clamp(x, 5, w - textObj:getWidth() - 5)
    y = clamp(y, 5, h - textObj:getHeight() - 5)

    love.graphics.setColor(color_black)

    love.graphics.draw(textObj, x - 1, y - 1)
    love.graphics.draw(textObj, x - 0, y - 1)
    love.graphics.draw(textObj, x + 1, y - 1)

    love.graphics.draw(textObj, x - 1, y)
    love.graphics.draw(textObj, x + 1, y)

    love.graphics.draw(textObj, x - 1, y + 1)
    love.graphics.draw(textObj, x - 0, y + 1)
    love.graphics.draw(textObj, x + 1, y + 1)

    love.graphics.setColor(color or color_white)
    love.graphics.draw(textObj, x, y)
end

hook.add('RenderFrame', 'MainFrame', function()
    love.graphics.setBlendMode("alpha", "alphamultiply")
    local font = love.graphics.getFont()
    for layerId, layer in pairs(Graphics.Main.Layers) do
        love.graphics.setColor({1, 1, 1, 1})
        love.graphics.draw(layer.canvas, layer.x, layer.y)
        for textId, textContent in pairs(layer.textList) do
            local x, y = layer.x + textContent.x, layer.y + textContent.y
            if IGNORE_OFFSET[textId] then
                drawShadowedText(font, textContent.string, x, y, textContent.color, 0, textContent.shift)
            else
                local splittedText = textContent.string:split('\n')
                for lineId, lineString in ipairs(splittedText) do
                    drawShadowedText(font, '(' .. textId .. ') ' .. lineString, x, y, textContent.color, 0.5, #splittedText - lineId + textContent.shift + 2) 
                end
            end
        end
    end
end)

return Main