
-- 地形高度检测函数
function GetRealTerrainHeight(x, z)
    for y = 256, 0, -1 do
        local blockId = CurWorld:getBlockID(x, y, z)
        if blockId ~= 0 and blockId ~= 5 and blockId ~= 6 then
            return y + 1
        end
    end
    return 128
end

function GetRealTerrainHeightCore(x, z, ctx, px, pz)
    -- 可选：未加载范围判定（传了 px/pz 才启用）
    if px and pz and LOADED_REACH then
        if math.abs(x - px) > LOADED_REACH or math.abs(z - pz) > LOADED_REACH then
            return nil          -- 未加载，交给补齐逻辑
        end
    end

    -- 可选：缓存
    if ctx and ctx.heightCache then
        local key = x..":"..z
        local v = ctx.heightCache[key]
        if v ~= nil then return v end
        local h = GetRealTerrainHeight(x, z)   -- 递归走无缓存分支
        ctx.heightCache[key] = h
        return h
    end

    -- 扫描范围：只在你要求的 34~108 附近找
    -- 上限取 160（世界最大高度内），下限取 1，避免漏掉低洼地形
    for y = 160, 1, -1 do
        local blockId = CurWorld:getBlockID(x, y, z)
        if blockId ~= 0 and blockId ~= 5 and blockId ~= 6 then
            return y + 1
        end
    end

    return 128
end

function GetTopBlockID(x, z)
    if not (CurWorld and CurWorld.getBlockID) then
        return 0
    end
    for y = 256, 0, -1 do
        local blockId = CurWorld:getBlockID(x, y, z)
        if blockId ~= 0 and blockId ~= 5 and blockId ~= 6 then
            return blockId
        end
    end
    return 0
end

function getStoragePath()
    if ClientMgr and ClientMgr.isMobile and ClientMgr:isMobile() then
        return "/storage/emulated/0/miniplay/com.minitech.miniworld.v0_30_15.qazwsx/data"
    elseif ClientMgr and ClientMgr.isPC and ClientMgr:isPC() then
        local apiId = ClientMgr:getApiId()
        local mapId = getCurrentMapId()  -- 返回 "w123" 形式
        if mapId then
            return "C:\\Users\\Administrator\\AppData\\Roaming\\miniworlddata" .. tostring(apiId) .. "\\data\\" .. mapId
        else
            return "C:\\Users\\Administrator\\AppData\\Roaming\\miniworlddata" .. tostring(apiId) .. "\\data"
        end
    end
    return nil
end

function getCurrentMapId()
    if CurWorld and CurWorld.getOWID then
        local owid = CurWorld:getOWID()
        if owid then
            local idStr = tostring(owid)
            if idStr:match("^w") then return idStr else return "w"..idStr end
        end
    end
    return nil
end

function ensureDir(dir)
    if not dir then return false end
    if ClientMgr and ClientMgr.isMobile and ClientMgr:isMobile() then
        os.execute('mkdir -p "'..dir:gsub('"','\\%0')..'" 2>/dev/null')
    elseif ClientMgr and ClientMgr.isPC and ClientMgr:isPC() then
        os.execute('if not exist "'..dir..'" mkdir "'..dir..'" 2>nul')
    end
    return true
end