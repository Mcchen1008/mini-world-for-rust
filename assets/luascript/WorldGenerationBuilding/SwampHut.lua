local SPAWN_CHANCE = 0.125   -- 1/8，原版沼泽小屋生成概率

function getChunkMarkerPath(chunkX, chunkZ)
    local base = getStoragePath()
    local mapId = getCurrentMapId()
    if not base or not mapId then return nil end
    return base.."/"..mapId.."/worlddata/SwampHut_chunk_"..chunkX.."_"..chunkZ..".dat"
end

function IsChunkProcessed(chunkX, chunkZ)
    local path = getChunkMarkerPath(chunkX, chunkZ)
    if not path then return false end
    local f = io.open(path, "r")
    if f then 
        f:close() 
        return true 
    end
    return false
end

function MarkChunkProcessed(chunkX, chunkZ)
    local path = getChunkMarkerPath(chunkX, chunkZ)
    if not path then return end
    local dir = path:match("(.-)[^\\/]+$")
    if dir then ensureDir(dir) end
    local f = io.open(path, "w")
    if f then
        f:close()
    end
end

function GenerateSwampHutTempleInNewWorld()
    if not (CurMainPlayer and CurWorld) then
        return
    end

    local px = CurMainPlayer:getBlockX() or 0
    local pz = CurMainPlayer:getBlockZ() or 0

    local chunkX = math.floor(px / 16) * 16
    local chunkZ = math.floor(pz / 16) * 16

    if IsChunkProcessed(chunkX, chunkZ) then
        --ClientCurGame:sendChat("该区块已尝试过生成，跳过")
        return
    end

    -- 获取地面高度
    local groundY = GetRealTerrainHeight(chunkX, chunkZ)
    if groundY <= 0 then groundY = 128 end

    -- 温湿度检查
    if CurWorld.getHeat and CurWorld.getHumidity then
        local heat = CurWorld:getHeat(chunkX, chunkZ)
        local humidity = CurWorld:getHumidity(chunkX, chunkZ)
        --if not (heat == 65 and humidity == 40) then
        if not (heat == 62 and humidity == 87) then
            --ClientCurGame:sendChat("温湿度不符，跳过生成")
            return
        end
    else
        -- 若无法获取温湿度，也标记并返回
        MarkChunkProcessed(chunkX, chunkZ)
        return
    end

    if math.random() > SPAWN_CHANCE then
        --ClientCurGame:sendChat(string.format("概率判定未通过（%.1f%%），该区块不再尝试", SPAWN_CHANCE * 100))
        MarkChunkProcessed(chunkX, chunkZ)
        return
    end

    local dir = 0   -- 0=东, 1=南, 2=西, 3=北
    local dirNames = {"East", "South", "West", "North"}
    local funcName = "GenerateSwampHutTemple_" .. dirNames[dir + 1]

    --ClientCurGame:sendChat(string.format("正在区块西北角 (%d, %d, %d) 生成沼泽小屋，朝向：%s",
--        chunkX, groundY, chunkZ, dirNames[dir + 1]))

    if _G[funcName] then
        _G[funcName](CurWorld, chunkX, groundY, chunkZ, dir)
    else
        if GenerateSwampHutTemple then
            GenerateSwampHutTemple(CurWorld, chunkX, groundY, chunkZ, dir)
        else
            --ClientCurGame:sendChat("错误：找不到生成函数 " .. funcName .. " 或通用函数")
            MarkChunkProcessed(chunkX, chunkZ)
            return
        end
    end

    local mob = ClientCurGame:addmob(3160, "0")
    if mob ~= nil then
        mob:setPersistance(true)
    end

    MarkChunkProcessed(chunkX, chunkZ)
    --ClientCurGame:sendChat("沼泽小屋及女巫生成完毕，已标记该区块")
end
