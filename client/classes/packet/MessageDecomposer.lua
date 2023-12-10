local MessageDecomposer = {
    ENUMS_CMD = {
        UNKNOWN = 0,

        -- Window Control (negative IDs so render commands dont conflict with window control commands)
        CREATE_WINDOW = -1,
        ONE_FRAME_NO_INFO = -2,
        ONE_FRAME_WITH_INFO = -3,
        USER_INPUT = -4,
        FRAME_RECEIVED = -5,
        CLIENT_STATUS = -6,
        CONTROL_SUBWINDOWS = -7,

        -- Testing Network
        PING_ID_BANDWIDTH_CHECK = 1,

        -- Graphics
        DRAW_FILLED_RECT_AT_Y_PLUS_ONE = 2,
        DRAW_FILLED_RECT_AT_X_PLUS_ONE = 3,
        DRAW_FILLED_RECT_AT_DY = 4,
        DRAW_FILLED_RECT_AT_DX = 5,
        DRAW_FILLED_RECT_AT_BLOCK_XY = 6,
        DRAW_FILLED_RECT_AT_XY = 7,
        DRAW_FILLED_RECT_AT_Y_PLUS_ONE_REPEAT = 8,
        SET_FILLED_RECT_SIZE = 9,
        DRAW_PIXEL = 10,
        COPY_AREA = 11,
        SET_COLOR = 12,
        SET_COLOR_WITH_ALPHA = 13,
        CACHE_CURRENT_COLOR = 14,
        SET_COLOR_BASED_ON_CACHE = 15,
        LOAD_COLOR_FROM_CACHE = 31,

        -- Text
        SET_ON_SCREEN_TEXT = 16,
        MOVE_ON_SCREEN_TEXT = 17,

        -- Sub Window Commands
        CREATE_SUB_WINDOW = 18,
        SWITCH_TO_SUB_WINDOW = 19,
        SWITCH_BACK_TO_PREVIOUS_SUB_WINDOW = 20,
        DESTROY_SUB_WINDOW = 21,

        -- Global Resources
        RESOURCE_TYPE_IMAGE_NO_DATA = 22,
        RESOURCE_TYPE_PNG = 23,
        RESOURCE_TYPE_IMAGE_RAW = 24,
        RESOURCE_TYPE_SOUND_EFFECT_NO_DATA = 25,
        RESOURCE_TYPE_SOUND_EFFECT = 26,
        RESOURCE_TYPE_STOP_SOUND_EFFECT = 27,

        -- Sending inputs
        MOUSE_INPUT = 28,
        KEYBOARD_INPUT = 29,
        DATA_INPUT = 30,
    },
    DataTypes = {},
    R_ENUMS_CMD = {},
}
local D = MessageDecomposer.DataTypes
local E = MessageDecomposer.ENUMS_CMD
local IE = MessageDecomposer.R_ENUMS_CMD

-- invert enums table for faster indexing
do
    for k, v in pairs(E) do
        IE[v] = k
    end
end

function MessageDecomposer.DataTypes.ReadByte(buffer, ptr)
    return 1, string.byte(buffer, ptr, ptr)
end

function MessageDecomposer.DataTypes.ReadShort(buffer, ptr)
    local b1, b2 = string.byte(buffer, ptr, ptr + 1)
    return 2, b1 * 256 + b2
end

function MessageDecomposer.DataTypes.ReadString(buffer, ptr)
    local l, b = MessageDecomposer.DataTypes.ReadShort(buffer, ptr)
    local str = string.sub(buffer, ptr + l, ptr + l + b - 1)
    return l + b, str
end

function MessageDecomposer.DataTypes.ReadCommand(buffer, ptr, instrSet)
    local l = 1
    local commandId = string.sub(buffer, ptr, ptr)
    local ptr = ptr + l

    if string.byte(commandId) > 29 then
        -- print('LOAD_COLOR_FROM_CACHE')
        return 1, {
            id = E.LOAD_COLOR_FROM_CACHE,
            data = {
                cacheid = string.byte(commandId) - 30
            }
        }
    end

    local commandDefinition = instrSet[commandId]
    if not commandDefinition then
        print('undefined command', commandId, string.byte(commandId))
        return false
    end
    -- todo: drops some undefined commands with id 0x01 for like 6 times
    -- print(IE[commandDefinition.id])

    local data = {
        id = commandDefinition.id,
        data = {}
    }
    for k, v in ipairs(commandDefinition.args) do
        local fieldName = v[1]
        local parseFunc = v[2]
        local len, value = parseFunc(buffer, ptr, v[3])
        if not len then return 0 end
        ptr = ptr + len
        l = l + len
        data.data[fieldName] = value
    end
    return l, data
end

function MessageDecomposer.DataTypes.ReadCommandList(buffer, ptr)
    -- cmd list length
    local b1 = string.byte(buffer, ptr, ptr)
    local b2 = string.byte(buffer, ptr + 1)
    local b3 = string.byte(buffer, ptr + 2)
    local len = b1 * (256^2) + b2 * 256 + b3
    local pl = 3
    local commandRead = 0
    local commands = {}
    while commandRead < len do
        local l, c = D.ReadCommand(buffer, ptr + pl, MessageDecomposer.WindowMessages)
        pl = pl + l
        commandRead = commandRead + 1
        table.insert(commands, c)
    end
    return pl, commands
end

function MessageDecomposer.DataTypes.ReadData(buffer, ptr)
    local l, b = MessageDecomposer.DataTypes.ReadShort(buffer, ptr)
    return l + b, string.sub(buffer, ptr + l, ptr + l + b - 1)
end

MessageDecomposer.SubWindowMessages = {
    ['\x00'] = {
        id = E.CREATE_SUB_WINDOW,
        args = {
            { 'subwindowId', D.ReadByte },
            { 'x', D.ReadShort },
            { 'y', D.ReadShort },
            { 'w', D.ReadShort },
            { 'h', D.ReadShort },
        }
    },
    ['\x01'] = {
        id = E.SWITCH_TO_SUB_WINDOW,
        args = {
            { 'subwindowId', D.ReadByte }
        }
    },
    ['\x02'] = {
        id = E.SWITCH_BACK_TO_PREVIOUS_SUB_WINDOW,
        args = {
            { 'subwindowId', D.ReadByte }
        }
    },
    ['\x03'] = {
        id = E.DESTROY_SUB_WINDOW,
        args = {
            { 'subwindowId', D.ReadByte }
        }
    }
}

MessageDecomposer.GResourceMessage = {
    {
        ['\x00'] = {
            name = E.RESOURCE_TYPE_IMAGE_NO_DATA,
            args = {
                { 'x', D.ReadShort },
                { 'y', D.ReadShort },
            }
        },
        ['\x01'] = {
            name = E.RESOURCE_TYPE_PNG,
            args = {
                { 'x', D.ReadShort },
                { 'y', D.ReadShort },
                { 'data', D.ReadData }
            }
        },
        ['\x05'] = {
            name = E.RESOURCE_TYPE_IMAGE_RAW,
            args = {
                { 'x', D.ReadShort },
                { 'y', D.ReadShort },
                { 'data', D.ReadData }
            }
        },
        ['\x02'] = {
            name = E.RESOURCE_TYPE_SOUND_EFFECT_NO_DATA,
            args = {
                { 'pan', D.ReadByte },
                { 'volume', D.ReadByte },
                { 'instance', D.ReadShort }
            }
        },
        ['\x03'] = {
            name = E.RESOURCE_TYPE_SOUND_EFFECT,
            args = {
                { 'pan', D.ReadByte },
                { 'volume', D.ReadByte },
                { 'instance', D.ReadShort },
                { 'data', D.ReadData }
            }
        },
        ['\x06'] = {
            name = E.RESOURCE_TYPE_STOP_SOUND_EFFECT,
            args = {
                { 'pan', D.ReadByte },
                { 'volume', D.ReadByte },
                { 'instance', D.ReadShort }
            }
        }
    }    
}

MessageDecomposer.WindowMessages = {
    [-1] = {
        id = E.LOAD_COLOR_FROM_CACHE,
        args = {}
    },
    ['\x1e'] = {
        id = E.UNKNOWN,
        args = {
            { 'b1', D.ReadByte },
            { 'b2', D.ReadByte },
        }
    },
    ['\x1a'] = {
        id = E.RESOURCE_TYPE_IMAGE_NO_DATA,
        args = {
            { 'rsrcId', D.ReadShort },
            { 'rsrcData', D.ReadCommand, MessageDecomposer.GResourceMessage }
        }
    },
    ['\x14'] = {
        id = E.CREATE_WINDOW,
        args = {
            { 'winid', D.ReadByte },
            { 'name', D.ReadString },
            { 'w', D.ReadShort },
            { 'h', D.ReadShort },
            { 'imode', D.ReadByte }
        }
    },
    ['\x17'] = {
        id = E.ONE_FRAME_NO_INFO,
        args = {
            { 'render', D.ReadCommandList }
        }
    },
    ['\x0c'] = {
       id = E.ONE_FRAME_WITH_INFO,
        args = {
            { 'render', D.ReadCommandList },
            { 'nwtest', function(...) print('nwtest', ...) end }
        }
    },
    ['\x0b'] = {
        id = E.PING_ID_BANDWITH_CHECK,
        args = {
            { 'unknown1', D.ReadByte },
            { 'unknown2', D.ReadByte },
            { 'length', D.ReadByte }
        }
    },

    ['\x00'] = {
        id = E.DRAW_FILLED_RECT_AT_Y_PLUS_ONE,
        args = {}
    },
    ['\x03'] = {
        id = E.DRAW_FILLED_RECT_AT_X_PLUS_ONE,
        args = {}
    },
    ['\x02'] = {
        id = E.DRAW_FILLED_RECT_AT_DY,
        args = {
            { 'delta', D.ReadByte } 
        }
    },
    ['\x04'] = {
        id = E.DRAW_FILLED_RECT_AT_DX,
        args = {
            { 'delta', D.ReadByte }
        }
    },
    ['\x01'] = {
        id = E.DRAW_FILLED_RECT_AT_BLOCK_XY,
        args = {
            { 'x', D.ReadByte },
            { 'y', D.ReadByte },
        }
    },
    ['\x05'] = {
        id = E.DRAW_FILLED_RECT_AT_XY,
        args = {
            { 'x', D.ReadShort },
            { 'y', D.ReadShort },
        }
    },
    ['\x1b'] = {
        id = E.DRAW_FILLED_RECT_AT_Y_PLUS_ONE_REPEAT,
        args = {
            { 'repc', D.ReadByte }
        }
    },
    ['\x19'] = {
        id = E.SET_FILLED_RECT_SIZE,
        args = {
            { 'w', D.ReadShort },
            { 'h', D.ReadShort },
            { 'round', D.ReadByte } 
        }
    },
    ['\x12'] = {
        id = E.DRAW_PIXEL,
        args = {
            { 'x', D.ReadShort },
            { 'y', D.ReadShort }
        }
    },
    ['\x15'] = {
        id = E.COPY_AREA,
        args = {
            { 'srcx', D.ReadShort },
            { 'srcy', D.ReadShort },
            { 'w', D.ReadShort },
            { 'h', D.ReadShort },
            { 'destx', D.ReadShort },
            { 'desty', D.ReadShort },
            { 'destxsign', D.ReadByte },
            { 'destysign', D.ReadByte },
        }
    },
    ['\x06'] = {
        id = E.SET_COLOR,
        args = {
            { 'r', D.ReadByte },
            { 'g', D.ReadByte },
            { 'b', D.ReadByte },
        }
    },
    ['\x1d'] = {
        id = E.SET_COLOR_WITH_ALPHA,
        args = {
            { 'r', D.ReadByte },
            { 'g', D.ReadByte },
            { 'b', D.ReadByte },
            { 'a', D.ReadByte },
        }
    },
    ['\x07'] = {
        id = E.CACHE_CURRENT_COLOR,
        args = {
            { 'cacheid', D.ReadByte }
        }
    },
    ['\x1c'] = {
        id = E.SET_COLOR_BASED_ON_CACHE,
        args = {
            { 'cacheid', D.ReadByte },
            { 'colorDelta', D.ReadByte }
        }
    },
    ['\x08'] = {
        id = E.SET_ON_SCREEN_TEXT,
        args = {
            { 'textId', D.ReadShort },
            { 'x', D.ReadShort },
            { 'y', D.ReadShort },
            { 'lineShift', D.ReadByte },
            { 'style', D.ReadByte },
            { 'font', D.ReadByte },
            { 'textContent', D.ReadString }
        }
    },
    ['\x09'] = {
        id = E.MOVE_ON_SCREEN_TEXT,
        args = {
            { 'textId', D.ReadShort },
            { 'x', D.ReadShort },
            { 'y', D.ReadShort },
            { 'lineShift', D.ReadByte }
        }
    },
    ['\x18'] = {
        id = E.CONTROL_SUBWINDOWS,
        args = {
            { 'instructions', D.ReadCommand, MessageDecomposer.SubWindowMessages }
        }
    }
}

return MessageDecomposer