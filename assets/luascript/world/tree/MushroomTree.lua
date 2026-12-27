
local MUSHROOM_GRID_SIZE       = 16      -- 网格间距
local MUSHROOM_OFFSET_RATIO    = 0.4     -- 网格内偏移比例
local MUSHROOM_DENSITY         = 0.5     -- 密度
local MUSHROOM_MIN_PER_GRID    = 2       -- 每格最少蘑菇
local MUSHROOM_MAX_PER_GRID    = 4       -- 每格最多蘑菇
local MUSHROOM_BROWN_RATIO     = 0.4     -- 棕蘑菇占比（0.4 = 40% 棕 / 60% 红）

-- 间距限制
local MUSHROOM_MIN_HORIZ_DIST  = 5       -- 水平最小间距（格）
local MUSHROOM_MIN_VERT_DIST   = 6       -- 上下最大允许高度差（格）

local function GetWorldSeedNum()
    local seed = AccountManager:getCurWorldSeed() or ""
    if seed == "" then seed = "0" end
    local num = tonumber(seed)
    if num and num ~= 0 then return num end
    local hash = 0
    for i = 1, #seed do
        hash = (hash * 31 + string.byte(seed, i)) % 0x7FFFFFFF
    end
    return hash == 0 and 1 or hash
end

local function DeterministicRandom(seed, a, b, c)
    local r = (seed * a + b * 19349663 + c * 83492791) % 10007
    if r < 0 then r = r + 10007 end
    return r / 10007
end

-- 检查地形是否适合长蘑菇
local function IsTerrainSuitableForMushroom(x, y, z, seedNum, index)
    if not (CurWorld and CurWorld.getBlockID) then return false end

    if y <= 0 then return false end
    local topBlock = CurWorld:getBlockID(x, y - 1, z)
    if topBlock ~= 233 then return false end

    -- 附近有水不放
    for dx = -2, 2 do
        for dz = -2, 2 do
            if math.abs(dx) + math.abs(dz) <= 2 then
                local b = CurWorld:getBlockID(x + dx, y - 1, z + dz)
                if b == 8 or b == 9 then return false end
            end
        end
    end

    -- 概率稀疏化
    local shouldPlant = DeterministicRandom(seedNum, 555666777 + index * 100,
                                            math.floor(x / 10), math.floor(z / 10))
    if shouldPlant < 0.20 then return false end

    return true
end

-- 生成单个蘑菇
local function GenerateOneMushroom(world, x, y, z, seedNum, index)

    if not world.getCurMapID or tonumber(world:getCurMapID()) ~= 0 then
        return false
    end

    -- 选红/棕
    local typeRand = DeterministicRandom(seedNum, 111222333 + index * 100, x, z)
    local isBrown  = typeRand < MUSHROOM_BROWN_RATIO

    -- 高度
    local heightRand = DeterministicRandom(seedNum, 222333444 + index * 100, x, z)
    local height
    if isBrown then
        height = 5 + math.floor(heightRand * 4)   -- 5 ~ 8
    else
        height = 4 + math.floor(heightRand * 3)   -- 4 ~ 6
    end

    -- 清空柄上方
    for dy = 1, height + 2 do
        world:setBlockAll(x, y + dy, z, 0, 0)
    end

    if isBrown then
        PlaceBigMushroomBrown(x, y, z, height, 316, 317, 318)
    else
        PlaceBigMushroom(x, y, z, height, 325, 326, 327)
    end
    return true
end

local function getMushroomMarkerPath(gridX, gridZ)
    local base  = getStoragePath()
    local mapId = getCurrentMapId()
    if not base or not mapId then return nil end
    return base .. "/" .. mapId .. "/worlddata/Mushroomx" .. gridX .. "z" .. gridZ .. ".dat"
end

local function IsMushroomGridGenerated(gridX, gridZ)
    local path = getMushroomMarkerPath(gridX, gridZ)
    if not path then return false end
    local f = io.open(path, "r")
    if f then f:close(); return true end
    return false
end

local function MarkMushroomGridGenerated(gridX, gridZ)
    local path = getMushroomMarkerPath(gridX, gridZ)
    if not path then return end
    local dir = path:match("(.-)[^\\/]+$")
    if dir then ensureDir(dir) end
    local f = io.open(path, "w")
    if f then f:close() end
end

function GenerateMushroomForestInNewWorld()
    if not (CurMainPlayer and CurWorld) then return end

    local px = CurMainPlayer:getBlockX() or 0
    local pz = CurMainPlayer:getBlockZ() or 0
    local seedNum = GetWorldSeedNum()

    if CurWorld.getHeat and CurWorld.getHumidity then
        local heat     = CurWorld:getHeat(px, pz)
        local humidity = CurWorld:getHumidity(px, pz)
        if not (heat >= 70 and humidity <= 70) then return end
    else
        return
    end

    local gridX = math.floor(px / MUSHROOM_GRID_SIZE)
    local gridZ = math.floor(pz / MUSHROOM_GRID_SIZE)

    if IsMushroomGridGenerated(gridX, gridZ) then return end

    -- 每格蘑菇数量
    local countRand = DeterministicRandom(seedNum, 999888777, gridX, gridZ)
    local count = MUSHROOM_MIN_PER_GRID
                + math.floor(countRand * (MUSHROOM_MAX_PER_GRID - MUSHROOM_MIN_PER_GRID + 1))

    if MUSHROOM_DENSITY < 1.0 then
        local densityRand = DeterministicRandom(seedNum, 888777666, gridX, gridZ)
        count = math.max(MUSHROOM_MIN_PER_GRID,
                math.floor(count * MUSHROOM_DENSITY * (0.8 + 0.4 * densityRand)))
    end

    -- 已放置位置缓存，用于间距判断
    local placedPositions = {}
    local MIN_HORIZ_SQ = MUSHROOM_MIN_HORIZ_DIST * MUSHROOM_MIN_HORIZ_DIST

    local successCount = 0
    for i = 1, count do
        local offsetX = DeterministicRandom(seedNum, 73856093 + i * 1000, gridX, gridZ)
        local offsetZ = DeterministicRandom(seedNum, 39275903 + i * 1000, gridX, gridZ)
        local range   = MUSHROOM_GRID_SIZE * MUSHROOM_OFFSET_RATIO

        local worldX = gridX * MUSHROOM_GRID_SIZE + math.floor((offsetX - 0.5) * 2 * range)
        local worldZ = gridZ * MUSHROOM_GRID_SIZE + math.floor((offsetZ - 0.5) * 2 * range)

        local groundY = GetRealTerrainHeight(worldX, worldZ)
        if groundY <= 0 then groundY = 128 end

        -- 间距检查：水平近 + 上下差 ≤ 4 → 跳过
        local tooClose = false
        for _, pos in ipairs(placedPositions) do
            local dx = worldX - pos.x
            local dz = worldZ - pos.z
            local dy = groundY - pos.y
            if dy < 0 then dy = -dy end

            if dx * dx + dz * dz < MIN_HORIZ_SQ
               and dy <= MUSHROOM_MIN_VERT_DIST then
                tooClose = true
                break
            end
        end

        if not tooClose then
            if IsTerrainSuitableForMushroom(worldX, groundY, worldZ, seedNum, i) then
                if GenerateOneMushroom(CurWorld, worldX, groundY, worldZ, seedNum, i) then
                    successCount = successCount + 1
                    table.insert(placedPositions, {x = worldX, y = groundY, z = worldZ})
                end
            end
        end
    end

    if successCount > 0 then
        MarkMushroomGridGenerated(gridX, gridZ)
    end
end