-- ===== 配置参数 =====
local SAVANNA_TREE_GRID_SIZE = 16        -- 网格间距（格数）
local SAVANNA_TREE_OFFSET_RATIO = 0.4    -- 网格内偏移范围比例
local SAVANNA_TREE_DENSITY = 1           -- 树林密度
local SAVANNA_TREE_MIN_TREES = 8         -- 每个网格最少树数量
local SAVANNA_TREE_MAX_TREES = 12        -- 每个网格最多树数量

-- ===== 工具函数 =====

-- 获取世界种子数值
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

-- 计算字符串的哈希值
local function StringHash(str)
    local hash = 0
    for i = 1, #str do
        hash = (hash * 131 + string.byte(str, i)) % 0x7FFFFFFF
    end
    return hash
end

-- 基于种子的确定性随机
local function DeterministicRandom(seed, a, b, c)
    local r = (seed * a + b * 19349663 + c * 83492791) % 10007
    if r < 0 then r = r + 10007 end
    return r / 10007
end

-- 检查地形是否适合种树
local function IsTerrainSuitableForTree(x, y, z, seedNum, index)
    if not (CurWorld and CurWorld.getBlockID) then
        return false
    end

    if y > 0 then
        local topBlock = CurWorld:getBlockID(x, y - 1, z)
        if topBlock ~= 100 and topBlock ~= 101 then
            return false
        end
    else
        return false
    end

    for dx = -2, 2 do
        for dz = -2, 2 do
            if math.abs(dx) + math.abs(dz) <= 2 then
                local blockID = CurWorld:getBlockID(x + dx, y - 1, z + dz)
                if blockID == 8 or blockID == 9 then
                    return false
                end
            end
        end
    end
    
    local shouldPlant = DeterministicRandom(seedNum, 555666777 + index * 100, math.floor(x/10), math.floor(z/10))
    if shouldPlant < 0.15 then
        return false
    end
    
    local heights = {}
    for dx = -1, 1 do
        for dz = -1, 1 do
            local h = GetRealTerrainHeight(x + dx, z + dz)
            if h > 0 then
                table.insert(heights, h)
            end
        end
    end
    
    if #heights > 0 then
        local avgHeight = 0
        for _, h in ipairs(heights) do
            avgHeight = avgHeight + h
        end
        avgHeight = avgHeight / #heights
        
        for _, h in ipairs(heights) do
            if math.abs(h - avgHeight) > 2 then
                return false
            end
        end
    end
    
    return true
end

-- 生成单棵金合欢树
local function GenerateSavannaTree(world, x, y, z, dir, seedNum, treeIndex)
    if world:getCurMapID() ~= 0 then
        return true
    end
    
    local ACACIA_LOG = 204
    local ACACIA_LEAVES = 222
    local center_x, ground_y, center_z = x, y, z
    
    local heightRand = DeterministicRandom(seedNum, 111222333 + treeIndex * 100, center_x, center_z)
    local height = 7 + math.floor(heightRand * 6)
    
    for dy = 1, height + 5 do
        world:setBlockAll(center_x, ground_y + dy, center_z, 0, 0)
    end
    
    local trunk_top_x, trunk_top_y, trunk_top_z = center_x, ground_y, center_z
    
    local bendRand = DeterministicRandom(seedNum, 222333444 + treeIndex * 100, center_x, center_z)
    local bend_at = 0
    if height > 8 then
        bend_at = 5 + math.floor(bendRand * (height - 6))
    end
    
    local bend_dir = dir
    
    for dy = 1, height do
        local current_y = ground_y + dy
        if dy >= bend_at and bend_at > 0 then
            if bend_dir == 0 then trunk_top_x = trunk_top_x + 1
            elseif bend_dir == 1 then trunk_top_z = trunk_top_z + 1
            elseif bend_dir == 2 then trunk_top_x = trunk_top_x - 1
            elseif bend_dir == 3 then trunk_top_z = trunk_top_z - 1
            end
        end
        world:setBlockAll(trunk_top_x, current_y, trunk_top_z, ACACIA_LOG, 0)
        trunk_top_y = current_y
    end
    
    local layersRand = DeterministicRandom(seedNum, 333444555 + treeIndex * 100, center_x, center_z)
    local canopy_layers = 2 + math.floor(layersRand * 2)
    
    for layer = 0, canopy_layers - 1 do
        local layer_y = trunk_top_y + layer
        local radius = 4 - layer
        if radius < 2 then radius = 2 end
        
        for dx = -radius, radius do
            for dz = -radius, radius do
                local dist = math.sqrt(dx*dx + dz*dz)
                if dist <= radius then
                    local place_chance = 1.0
                    if dist > radius - 1 then
                        local leafRand = DeterministicRandom(seedNum, 444555666 + treeIndex * 100 + dx * 1000 + dz, center_x, center_z)
                        if leafRand < 0.6 then
                            place_chance = 1.0
                        else
                            place_chance = 0.0
                        end
                    end
                    
                    if place_chance > 0 then
                        local leaf_x = trunk_top_x + dx
                        local leaf_z = trunk_top_z + dz
                        if not (leaf_x == trunk_top_x and leaf_z == trunk_top_z) then
                            if world:getBlockID(leaf_x, layer_y, leaf_z) == 0 then
                                world:setBlockAll(leaf_x, layer_y, leaf_z, ACACIA_LEAVES, 0)
                            end
                        end
                    end
                end
            end
        end
    end
    
    for dy = 0, 3 do
        local check_y = trunk_top_y + dy
        if world:getBlockID(trunk_top_x, check_y, trunk_top_z) == ACACIA_LEAVES then
            world:setBlockAll(trunk_top_x, check_y, trunk_top_z, 0, 0)
        end
    end
    
    world:setBlockAll(trunk_top_x, trunk_top_y + 1, trunk_top_z, ACACIA_LOG, 0)
    
    if bend_at > 0 then
        for dy = bend_at, height do
            local trunk_y = ground_y + dy
            local trunk_x, trunk_z = center_x, center_z
            if dy >= bend_at then
                if bend_dir == 0 then trunk_x = center_x + 1
                elseif bend_dir == 1 then trunk_z = center_z + 1
                elseif bend_dir == 2 then trunk_x = center_x - 1
                elseif bend_dir == 3 then trunk_z = center_z - 1
                end
            end
            for dx = -1, 1 do
                for dz = -1, 1 do
                    if math.abs(dx) + math.abs(dz) == 1 then
                        if world:getBlockID(trunk_x + dx, trunk_y, trunk_z + dz) == ACACIA_LEAVES then
                            world:setBlockAll(trunk_x + dx, trunk_y, trunk_z + dz, 0, 0)
                        end
                    end
                end
            end
        end
    end
    
    return true
end

-- 生成标记文件路径
local function getSavannaTreeMarkerPath(gridX, gridZ)
    local base = getStoragePath()
    local mapId = getCurrentMapId()
    if not base or not mapId then return nil end
    return base.."/"..mapId.."/worlddata/SavannaTreex"..gridX.."z"..gridZ..".dat"
end

-- 检查某网格是否已生成过金合欢树林
local function IsSavannaTreeGridGenerated(gridX, gridZ)
    local path = getSavannaTreeMarkerPath(gridX, gridZ)
    if not path then return false end
    local f = io.open(path, "r")
    if f then
        f:close()
        return true
    end
    return false
end

-- 标记某网格的金合欢树林已生成
local function MarkSavannaTreeGridGenerated(gridX, gridZ)
    local path = getSavannaTreeMarkerPath(gridX, gridZ)
    if not path then return end
    local dir = path:match("(.-)[^\\/]+$")
    if dir then ensureDir(dir) end
    local f = io.open(path, "w")
    if f then
        f:close()
    end
end

function GenerateSavannaForestInNewWorld()
    if not (CurMainPlayer and CurWorld) then
        return
    end
    
    local px = CurMainPlayer:getBlockX() or 0
    local pz = CurMainPlayer:getBlockZ() or 0
    local seedNum = GetWorldSeedNum()
    
    if CurWorld.getHeat and CurWorld.getHumidity then
        local heat = CurWorld:getHeat(px, pz)
        local humidity = CurWorld:getHumidity(px, pz)
        if not (heat >= 65 and humidity <= 40) then-- 这个是温度和湿度
            return
        end
    else
        return
    end
    
    local gridX = math.floor(px / SAVANNA_TREE_GRID_SIZE)
    local gridZ = math.floor(pz / SAVANNA_TREE_GRID_SIZE)
    
    if IsSavannaTreeGridGenerated(gridX, gridZ) then
        return
    end
    
    local treeCountRand = DeterministicRandom(seedNum, 999888777, gridX, gridZ)
    local treeCount = SAVANNA_TREE_MIN_TREES + math.floor(treeCountRand * (SAVANNA_TREE_MAX_TREES - SAVANNA_TREE_MIN_TREES + 1))
    
    if SAVANNA_TREE_DENSITY < 1.0 then
        local densityRand = DeterministicRandom(seedNum, 888777666, gridX, gridZ)
        local adjustedCount = math.floor(treeCount * SAVANNA_TREE_DENSITY * (0.8 + 0.4 * densityRand))
        treeCount = math.max(SAVANNA_TREE_MIN_TREES, adjustedCount)
    end
    
    local successCount = 0
    for i = 1, treeCount do
        local offsetX = DeterministicRandom(seedNum, 73856093 + i * 1000, gridX, gridZ)
        local offsetZ = DeterministicRandom(seedNum, 39275903 + i * 1000, gridX, gridZ)
        local range = SAVANNA_TREE_GRID_SIZE * SAVANNA_TREE_OFFSET_RATIO
        
        local worldX = gridX * SAVANNA_TREE_GRID_SIZE + math.floor((offsetX - 0.5) * 2 * range)
        local worldZ = gridZ * SAVANNA_TREE_GRID_SIZE + math.floor((offsetZ - 0.5) * 2 * range)
        
        local groundY = GetRealTerrainHeight(worldX, worldZ)
        if groundY <= 0 then groundY = 128 end
        
        if IsTerrainSuitableForTree(worldX, groundY, worldZ, seedNum, i) then
            local dir = math.floor(DeterministicRandom(seedNum, 123456789 + i * 500, gridX, gridZ) * 4)
            
            local success = GenerateSavannaTree(CurWorld, worldX, groundY, worldZ, dir, seedNum, i)
            if success then
                successCount = successCount + 1
            end
        end
    end
    
    if successCount > 0 then
        MarkSavannaTreeGridGenerated(gridX, gridZ)
    end
end