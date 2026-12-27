

local CANYON_GRID_SIZE    = 32
local CANYON_OFFSET_RATIO = 0.3
local CANYON_MIN_LENGTH   = 19
local CANYON_MAX_LENGTH   = 26
local CANYON_MIN_WIDTH    = 5
local CANYON_MAX_WIDTH    = 8

local CANYON_MIN_DEPTH    = 28
local CANYON_MAX_DEPTH    = 45

local CANYON_SPAWN_CHANCE = 0.1

local WIDMOD_MIN          = 0.55
local WIDMOD_MAX          = 1.45
local WIDMOD_FREQ         = 1 / 40

-- 轴线弯曲
local AXIS_BEND_FREQ      = 1 / 30
local AXIS_BEND_AMP       = 12

-- 边界整体扰动
local EDGE_FREQ           = 1 / 18
local EDGE_AMP            = 0.35

local LOADED_REACH        = 25
local NEARBY_GRIDS        = 1

local CANYON_REQUIRE_LAND      = true
local CANYON_MIN_SURFACE_Y     = 55
local CANYON_MAX_SURFACE_Y     = 200
local CANYON_CHECK_RADIUS      = 6
local CANYON_LAND_RATIO        = 0.7

local CANYON_CHECK_CLIMATE     = true
local CANYON_TARGET_HEAT       = 65
local CANYON_TARGET_HUMIDITY   = 40

local SAFE_M = 999983

local function GetWorldSeedNum()
    local seed = AccountManager:getCurWorldSeed() or ""
    if seed == "" then seed = "0" end
    local num = 0
    for i = 1, #seed do
        num = (num * 31 + string.byte(seed, i)) % SAFE_M
    end
    if num == 0 then num = 1 end
    return num
end

local function StringHash(str)
    local hash = 0
    for i = 1, #str do
        hash = (hash * 131 + string.byte(str, i)) % SAFE_M
    end
    return hash
end

local function DeterministicRandom(seed, a, b, c)
    local m = SAFE_M
    local h = (seed % m) * 4801 % m
    h = (h + (a % m) * 7013) % m
    h = (h + (b % m) * 3253) % m
    h = (h + (c % m) * 9137) % m
    h = (h * 3907 + 17) % m
    return h / m
end

local function ShouldSpawnAtGrid(seedNum, gridX, gridZ)
    local r = DeterministicRandom(seedNum, 314159265, gridX, gridZ)
    return r < CANYON_SPAWN_CHANCE
end

local function MakeNoiseContext()
    return { cache = {} }
end

local function HashNoise2D(seed, x, z)
    local m = SAFE_M
    local h = (seed or 0) % m
    h = (h + (x or 0) % m * 6151) % m
    h = (h + (z or 0) % m * 9001) % m
    h = (h * 6653 + 29) % m
    return h / m
end

local function CachedHash(ctx, seed, x, z)
    if not ctx then return HashNoise2D(seed, x, z) end
    local key = seed..":"..x..":"..z
    local v = ctx.cache[key]
    if v == nil then
        v = HashNoise2D(seed, x, z)
        ctx.cache[key] = v
    end
    return v
end

local function SmoothNoise2D(ctx, seed, x, z)
    local x0 = math.floor(x)
    local z0 = math.floor(z)
    local fx = x - x0
    local fz = z - z0
    fx = fx * fx * (3 - 2 * fx)
    fz = fz * fz * (3 - 2 * fz)

    local n00 = CachedHash(ctx, seed, x0,     z0)
    local n10 = CachedHash(ctx, seed, x0 + 1, z0)
    local n01 = CachedHash(ctx, seed, x0,     z0 + 1)
    local n11 = CachedHash(ctx, seed, x0 + 1, z0 + 1)

    local nx0 = n00 * (1 - fx) + n10 * fx
    local nx1 = n01 * (1 - fx) + n11 * fx
    return nx0 * (1 - fz) + nx1 * fz
end

local function FBMNoise2D(ctx, seed, x, z, octaves, freqScale)
    local total, amp, freq, maxVal = 0, 1, 1, 0
    for i = 1, octaves do
        total = total + SmoothNoise2D(ctx, seed + i * 1000,
                    (x * freq) * freqScale,
                    (z * freq) * freqScale) * amp
        maxVal = maxVal + amp
        amp  = amp * 0.5
        freq = freq * 2
    end
    return total / maxVal
end

local function FBMNoise1D(ctx, seed, u, octaves, freqScale)
    return FBMNoise2D(ctx, seed, u, 0, octaves, freqScale)
end

local function IsLoadedAt(x, z, px, pz)
    return math.abs(x - px) <= LOADED_REACH
       and math.abs(z - pz) <= LOADED_REACH
end

local function GetRealTerrainHeight(ctx, x, z, px, pz)
    local key = x..":"..z
    local v = ctx.heightCache[key]
    if v ~= nil then return v end

    if not IsLoadedAt(x, z, px, pz) then
        return nil
    end

    for y = 160, 1, -1 do
        local blockId = CurWorld:getBlockID(x, y, z)
        if blockId ~= 0 and blockId ~= 5 and blockId ~= 6 then
            ctx.heightCache[key] = y + 1
            return y + 1
        end
    end
    ctx.heightCache[key] = 0
    return 0
end

function GetTopBlockID(x, z)
    if not (CurWorld and CurWorld.getBlockID) then return 0 end
    for y = 160, 1, -1 do
        local blockId = CurWorld:getBlockID(x, y, z)
        if blockId ~= 0 and blockId ~= 5 and blockId ~= 6 then
            return blockId
        end
    end
    return 0
end

local function IsValidTerrainAt(worldX, worldZ, px, pz)
    if not IsLoadedAt(worldX, worldZ, px, pz) then
        return nil, 0
    end

    local landCount, totalCount = 0, 0
    for dx = -CANYON_CHECK_RADIUS, CANYON_CHECK_RADIUS do
        for dz = -CANYON_CHECK_RADIUS, CANYON_CHECK_RADIUS do
            local x = worldX + dx
            local z = worldZ + dz
            if not IsLoadedAt(x, z, px, pz) then
                return nil, 0
            end
            totalCount = totalCount + 1
            local topId = GetTopBlockID(x, z)
            if topId ~= 5 and topId ~= 6 and topId ~= 0 then
                landCount = landCount + 1
            end
        end
    end

    if totalCount == 0 then return false, 0 end

    if CANYON_REQUIRE_LAND then
        if landCount / totalCount < CANYON_LAND_RATIO then
            return false, 0
        end
    end

    local ctxTmp = { heightCache = {} }
    local centerY = GetRealTerrainHeight(ctxTmp, worldX, worldZ, px, pz)
    if not centerY or centerY <= 1 then return false, 0 end
    if centerY < CANYON_MIN_SURFACE_Y or centerY > CANYON_MAX_SURFACE_Y then
        return false, 0
    end

    if CANYON_CHECK_CLIMATE then
        if CurWorld.getHeat and CurWorld.getHumidity then
            local heat = CurWorld:getHeat(worldX, worldZ)
            local humidity = CurWorld:getHumidity(worldX, worldZ)
            if heat == nil or humidity == nil then return nil, 0 end
            if heat ~= CANYON_TARGET_HEAT then return false, 0 end
            if humidity ~= CANYON_TARGET_HUMIDITY then return false, 0 end
        end
    end

    return true, centerY
end

local function getCanyonMarkerPath(gridX, gridZ)
    local base = getStoragePath()
    local mapId = getCurrentMapId()
    if not base or not mapId then return nil end
    return base.."/"..mapId.."/worlddata/Canyon_"..gridX.."_"..gridZ..".dat"
end

function IsCanyonGenerated(gridX, gridZ)
    local path = getCanyonMarkerPath(gridX, gridZ)
    if not path then return false end
    local f = io.open(path, "r")
    if f then f:close(); return true end
    return false
end

function MarkCanyonGenerated(gridX, gridZ, tag)
    local path = getCanyonMarkerPath(gridX, gridZ)
    if not path then return end
    local dir = path:match("(.-)[^\\/]+$")
    if dir then ensureDir(dir) end
    local f = io.open(path, "w")
    if f then
        f:write((tag or "ok").."\n")
        f:close()
    end
end

local function TryGenerateCanyonAtGrid(gridX, gridZ, px, pz, seedNum)
    if IsCanyonGenerated(gridX, gridZ) then return end

    if not ShouldSpawnAtGrid(seedNum, gridX, gridZ) then
        --MarkCanyonGenerated(gridX, gridZ, "skip")
        return
    end

    -- 网格内偏移选点
    local range = CANYON_GRID_SIZE * CANYON_OFFSET_RATIO
    local offsetX = DeterministicRandom(seedNum, 73856093 + (StringHash("Canyon") % 100000), gridX, gridZ)
    local offsetZ = DeterministicRandom(seedNum, 39275903 + (math.floor(StringHash("Canyon") / 100000) % 100000), gridX, gridZ)
    local worldX = gridX * CANYON_GRID_SIZE + math.floor((offsetX - 0.5) * 2 * range)
    local worldZ = gridZ * CANYON_GRID_SIZE + math.floor((offsetZ - 0.5) * 2 * range)

    local valid, centerY = IsValidTerrainAt(worldX, worldZ, px, pz)
    if valid == nil then return end
    if valid == false then
        MarkCanyonGenerated(gridX, gridZ, "badterrain")
        return
    end

    -- 深度
    local depthRand = DeterministicRandom(seedNum, 13572468, gridX, gridZ)
    local depth = CANYON_MIN_DEPTH + math.floor(depthRand * (CANYON_MAX_DEPTH - CANYON_MIN_DEPTH))
    local canyonY = centerY - depth
    if canyonY < 1 then canyonY = 1 end

    -- 方向
    local angle = DeterministicRandom(seedNum, 55555555, gridX, gridZ) * math.pi
    local dirX  = math.cos(angle)
    local dirZ  = math.sin(angle)

    -- 半长
    local lenRand = DeterministicRandom(seedNum, 24681357, gridX, gridZ)
    local halfLen = CANYON_MIN_LENGTH + math.floor(lenRand * (CANYON_MAX_LENGTH - CANYON_MIN_LENGTH))

    -- 基础半宽
    local widRand = DeterministicRandom(seedNum, 86421357, gridX, gridZ)
    local baseHalfWid = CANYON_MIN_WIDTH + widRand * (CANYON_MAX_WIDTH - CANYON_MIN_WIDTH)

    -- 各通道种子
    local seedWall   = (seedNum * 13 + gridX * 17 + gridZ * 23) % SAFE_M
    local seedDepth  = (seedNum * 29 + gridX * 31 + gridZ * 37) % SAFE_M
    local seedWidMod = (seedNum * 53 + gridX * 59 + gridZ * 61) % SAFE_M
    local seedBend   = (seedNum * 67 + gridX * 71 + gridZ * 73) % SAFE_M
    local seedEdge   = (seedNum * 79 + gridX * 83 + gridZ * 89) % SAFE_M

    local WALL_FREQ  = 1 / 8
    local WALL_OCT   = 2
    local WALL_AMP   = 0.25

    -- 谷底起伏
    local DEPTH_FREQ = 1 / 28
    local DEPTH_OCT  = 2
    local DEPTH_AMP  = 5

    local ctx = MakeNoiseContext()
    ctx.heightCache = {}

    local searchR = math.floor(halfLen + baseHalfWid * WIDMOD_MAX * (1 + WALL_AMP) * (1 + EDGE_AMP)
                                + AXIS_BEND_AMP + 4)

    local dugCount    = 0
    local hasUnloaded = false

    for dx = -searchR, searchR do
        for dz = -searchR, searchR do
            local ex = worldX + dx
            local ez = worldZ + dz

            local u = dx * dirX + dz * dirZ
            local au = math.abs(u)

            if au <= halfLen then
                -- 轴线弯曲
                local bendNoise = FBMNoise1D(ctx, seedBend, u * AXIS_BEND_FREQ, 2, 1.0)
                local axisBend = (bendNoise - 0.5) * 2 * AXIS_BEND_AMP

                local v = -dx * dirZ + dz * dirX - axisBend
                local av = math.abs(v)

                -- 两端不对称收窄
                local t = au / halfLen
                local taper
                if u >= 0 then
                    taper = 1 - t * t
                else
                    taper = 1 - t * t * t
                end
                if taper < 0 then taper = 0 end

                -- 沿轴宽度调制
                local widModNoise = FBMNoise1D(ctx, seedWidMod, u * WIDMOD_FREQ, 2, 1.0)
                local widMod = WIDMOD_MIN + widModNoise * (WIDMOD_MAX - WIDMOD_MIN)

                -- 侧壁细节（高频）
                local wallNoise = FBMNoise2D(ctx, seedWall, ex, ez, WALL_OCT, WALL_FREQ)
                -- 边界整体扰动（低频）
                local edgeNoise = FBMNoise2D(ctx, seedEdge, ex, ez, 2, EDGE_FREQ)

                local localWid = baseHalfWid * taper * widMod
                                 * (1 + (wallNoise - 0.5) * 2 * WALL_AMP)
                                 * (1 + (edgeNoise - 0.5) * 2 * EDGE_AMP)

                if av < localWid then
                    local gY = GetRealTerrainHeight(ctx, ex, ez, px, pz)

                    if gY == nil then
                        hasUnloaded = true
                    elseif gY > 1 then
                        local topId = GetTopBlockID(ex, ez)
                        if topId ~= 5 and topId ~= 6 then
                            -- 谷底高度（微起伏）
                            local depthNoise = FBMNoise2D(ctx, seedDepth, ex, ez, DEPTH_OCT, DEPTH_FREQ)
                            local localBottom = canyonY + math.floor((depthNoise - 0.5) * 2 * DEPTH_AMP)

                            if localBottom > gY - 3 then localBottom = gY - 3 end
                            if localBottom < 1 then localBottom = 1 end

                            -- 横截面 宽平底 + 陡壁
                            local widT = 0
                            if localWid > 0.01 then widT = av / localWid end
                            local depthFactor
                            if widT < 0.8 then
                                depthFactor = 1              -- 中间 80% 完全平底
                            else
                                local k = (widT - 0.8) / 0.2
                                depthFactor = 1 - k * k      -- 外侧 20% 陡壁
                            end

                            local bottomY = gY - math.floor((gY - localBottom) * depthFactor)
                            if bottomY < localBottom then bottomY = localBottom end

                            if bottomY < gY - 1 then
                                for y = bottomY, gY - 1 do
                                    CurWorld:setBlockAll(ex, y, ez, 0, 0)
                                    dugCount = dugCount + 1
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    --ClientCurGame:sendChat(string.format(
        --"[Canyon] 格(%d,%d) 中心(%d,%d) 深度=%d 谷底Y=%d 挖%d 未完成=%s",
        --gridX, gridZ, worldX, worldZ, depth, canyonY, dugCount, tostring(hasUnloaded)))

    if not hasUnloaded then
        MarkCanyonGenerated(gridX, gridZ, "ok")
    end
end

-- =========================================================
--  入口
-- =========================================================

local _lastGridX, _lastGridZ = nil, nil

function GenerateCanyonInNewWorld()
    if not (CurMainPlayer and CurWorld) then return end

    local px = CurMainPlayer:getBlockX() or 0
    local pz = CurMainPlayer:getBlockZ() or 0
    local seedNum = GetWorldSeedNum()

    local cgx = math.floor(px / CANYON_GRID_SIZE)
    local cgz = math.floor(pz / CANYON_GRID_SIZE)

    if cgx == _lastGridX and cgz == _lastGridZ then return end
    _lastGridX, _lastGridZ = cgx, cgz

    for gx = cgx - NEARBY_GRIDS, cgx + NEARBY_GRIDS do
        for gz = cgz - NEARBY_GRIDS, cgz + NEARBY_GRIDS do
            TryGenerateCanyonAtGrid(gx, gz, px, pz, seedNum)
        end
    end
end