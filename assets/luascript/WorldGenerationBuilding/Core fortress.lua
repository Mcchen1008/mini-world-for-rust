local CORE_FORTRESS_GRID_SIZE = 128        -- 网格间距（格数）
local CORE_FORTRESS_OFFSET_RATIO = 0.4     -- 网格内偏移范围比例

local CORE_FORTRESS_MIN_HEIGHT = 34        -- 最低生成高度
local CORE_FORTRESS_MAX_HEIGHT = 108       -- 最高生成高度

-- 获取世界种子数值
local function GetWorldSeedNum()
    local seed = AccountManager:getCurWorldSeed() or ""
    if seed == "" then seed = "0" end
    local num = 0
    for i = 1, #seed do
        num = num * 37 + string.byte(seed, i)
    end
    if num == 0 then num = 1 end
    return num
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
    return r / 10007
end

local function getCore_fortressMarkerPath(gridX, gridZ)
    local base = getStoragePath()
    local mapId = getCurrentMapId()
    if not base or not mapId then return nil end
    return base.."/"..mapId.."/worlddata/Core_fortress_"..gridX.."_"..gridZ..".dat"
end

-- 检查是否已生成
function IsCore_fortressGenerated(gridX, gridZ)
    local path = getCore_fortressMarkerPath(gridX, gridZ)
    if not path then return false end
    local f = io.open(path, "r")
    if f then 
        f:close() 
        return true 
    end
    return false
end

-- 标记已生成
function MarkCore_fortressGenerated(gridX, gridZ)
    local path = getCore_fortressMarkerPath(gridX, gridZ)
    if not path then return end
    
    local dir = path:match("(.-)[^\\/]+$")
    if dir then
        ensureDir(dir)
    end
    
    local f = io.open(path, "w")
    if f then
        --f:write(os.date("%Y-%m-%d %H:%M:%S").."\n")
        f:close()
    end
end

function GenerateCore_fortressInNewWorld()
    if not (CurMainPlayer and CurWorld) then
        return
    end
    
    local px = CurMainPlayer:getBlockX() or 0
    local pz = CurMainPlayer:getBlockZ() or 0
    local seedNum = GetWorldSeedNum()
    local hash = StringHash("Core_fortress")
    local rand = DeterministicRandom(seedNum, 123, 456, 789)
    local groundY = GetRealTerrainHeight(px, pz)
    
    if CurWorld.getHeat and CurWorld.getHumidity then
        local heat = CurWorld:getHeat(px, pz)
        local humidity = CurWorld:getHumidity(px, pz)
        if not (heat == 100 and humidity == 0) then
            --ClientCurGame:sendChat("温湿度不符，跳过生成")
            return
        end
    else
        return
    end
    
    local gridX = math.floor(px / CORE_FORTRESS_GRID_SIZE)
    local gridZ = math.floor(pz / CORE_FORTRESS_GRID_SIZE)
    
    if IsCore_fortressGenerated(gridX, gridZ) then
        return
    end
    
    local range = CORE_FORTRESS_GRID_SIZE * CORE_FORTRESS_OFFSET_RATIO
    local offsetX = DeterministicRandom(seedNum, 73856093 + (StringHash("Core_fortress") % 100000), gridX, gridZ)
    local offsetZ = DeterministicRandom(seedNum, 39275903 + (math.floor(StringHash("Core_fortress") / 100000) % 100000), gridX, gridZ)
    local worldX = gridX * CORE_FORTRESS_GRID_SIZE + math.floor((offsetX - 0.5) * 2 * range)
    local worldZ = gridZ * CORE_FORTRESS_GRID_SIZE + math.floor((offsetZ - 0.5) * 2 * range)
    
    local realGroundY = GetRealTerrainHeight(worldX, worldZ)
    if realGroundY <= 0 then realGroundY = 128 end

    if realGroundY < CORE_FORTRESS_MIN_HEIGHT or realGroundY > CORE_FORTRESS_MAX_HEIGHT then
        return
    end
    
    local dir = math.floor(DeterministicRandom(seedNum, 123456789, gridX, gridZ) * 4)
    
    --ClientCurGame:sendChat(string.format("正在生成丛林遗迹于 (%d, %d, %d)", 
        --worldX, realGroundY, worldZ))
    
    MarkCore_fortressGenerated(gridX, gridZ)
    --ClientCurGame:sendChat("生成完毕")
end

function GenerateCore_fortress(world, x, groundY, z, dir)
    if world:getCurMapID() ~= 1 then
        return true
    end
	for i = 9, 18 do
		for j = 0, 28 do
			for k = 22, 26 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 12, 18 do
		for j = 0, 28 do
			for k = 9, 15 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 22, 32 do
		for j = 0, 28 do
			for k = -18, -15 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -10, -5 do
		for j = 0, 30 do
			for k = 22, 26 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -10, -5 do
		for j = 0, 24 do
			for k = 10, 14 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -16, -12 do
		for j = 0, 35 do
			for k = 28, 30 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -20, -18 do
		for j = 0, 34 do
			for k = 22, 26 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 13, 17 do
		for j = 0, 28 do
			for k = -26, -24 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -26, -24 do
		for j = 0, 24 do
			for k = 10, 14 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 9, 11 do
		for j = 0, 24 do
			for k = 10, 14 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 25, 31 do
		for j = 0, 25 do
			for k = -20, -19 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 6, 8 do
		for j = 0, 28 do
			for k = -18, -15 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 12, 18 do
		for j = 0, 35 do
			CurWorld:setBlockAll(x+i, y+j, z+27, 537, 0)
		end
	end
	for i = 13, 17 do
		for j = 0, 24 do
			for k = -9, -8 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 13, 17 do
		for j = 0, 24 do
			for k = 7, 8 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 12, 18 do
		for j = 0, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+21, 537, 0)
		end
	end
	for i = -16, -12 do
		for j = 0, 39 do
			CurWorld:setBlockAll(x+i, y+j, z+18, 537, 0)
		end
	end
	for i = -16, -12 do
		for j = 0, 36 do
			CurWorld:setBlockAll(x+i, y+j, z+19, 537, 0)
		end
	end
	for i = 25, 31 do
		for j = 0, 25 do
			CurWorld:setBlockAll(x+i, y+j, z-14, 537, 0)
		end
	end
	for i = -16, -12 do
		for j = 0, 35 do
			CurWorld:setBlockAll(x+i, y+j, z+20, 537, 0)
		end
	end
	for i = -17, 12 do
		for j = 33, 34 do
			for k = 23, 25 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -29, 11 do
		for j = 27, 28 do
			for k = 12, 13 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 13, 17 do
		for j = 0, 28 do
			CurWorld:setBlockAll(x+i, y+j, z-10, 537, 0)
		end
	end
	for i = 13, 17 do
		for j = 0, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+6, 537, 0)
		end
	end
	for i = -14, -9 do
		for j = 41, 42 do
			for k = 19, 29 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 6, 8 do
		for j = 0, 29 do
			CurWorld:setBlockAll(x+i, y+j, z-19, 537, 0)
		end
	end
	for i = 22, 24 do
		for j = 0, 29 do
			CurWorld:setBlockAll(x+i, y+j, z-19, 537, 0)
		end
	end
	for i = -2, 6 do
		for j = 28, 29 do
			for k = 6, 10 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 13, 17 do
		for j = 27, 28 do
			for k = -5, 3 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -2, 12 do
		for k = 10, 14 do
			CurWorld:setBlockAll(x+i, y+33, z+k, 537, 0)
		end
	end
	for i = 28, 32 do
		for j = 29, 31 do
			for k = -19, -15 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -9, -8 do
		for j = 33, 39 do
			for k = 18, 22 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 9, 21 do
		for k = -19, -15 do
			CurWorld:setBlockAll(x+i, y+28, z+k, 537, 0)
		end
	end
	for i = -17, -7 do
		for k = 22, 26 do
			CurWorld:setBlockAll(x+i, y+32, z+k, 537, 0)
		end
	end
	for i = -9, -8 do
		for j = 33, 39 do
			for k = 27, 30 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -20, -10 do
		for j = 36, 39 do
			CurWorld:setBlockAll(x+i, y+j, z+30, 537, 0)
		end
	end
	for i = -29, 11 do
		CurWorld:setBlockAll(x+i, y+27, z+11, 537, 0)
	end
	for i = -11, -4 do
		for j = 25, 26 do
			for k = 11, 13 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 13, 17 do
		for j = 26, 28 do
			for k = -23, -21 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 13, 17 do
		for j = 26, 28 do
			for k = -13, -11 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -19, -15 do
		for j = 41, 42 do
			for k = 19, 22 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -19, -15 do
		for j = 41, 42 do
			for k = 26, 29 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 13, 17 do
		for j = 25, 28 do
			for k = -8, -7 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -31, 0 do
		CurWorld:setBlockAll(x+i, y+29, z+14, 537, 0)
	end
	for i = -20, -17 do
		for j = 33, 35 do
			for k = 28, 30 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 8, 11 do
		for j = 30, 32 do
			for k = 23, 25 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for j = 0, 28 do
		CurWorld:setBlockAll(x+32, y+j, z-19, 537, 0)
	end
	for i = 13, 17 do
		for k = 16, 21 do
			CurWorld:setBlockAll(x+i, y+33, z+k, 537, 0)
		end
	end
	for i = 13, 18 do
		for k = 21, 25 do
			CurWorld:setBlockAll(x+i, y+34, z+k, 537, 0)
		end
	end
	for i = 18, 23 do
		for k = 10, 14 do
			CurWorld:setBlockAll(x+i, y+33, z+k, 537, 0)
		end
	end
	for i = -27, -23 do
		for j = 25, 26 do
			for k = 11, 13 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -27, -2 do
		CurWorld:setBlockAll(x+i, y+28, z+11, 537, 0)
	end
	for i = -20, -17 do
		for j = 33, 39 do
			CurWorld:setBlockAll(x+i, y+j, z+18, 537, 0)
		end
	end
	for i = 9, 11 do
		for j = 26, 27 do
			for k = -19, -15 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 13, 17 do
		for j = 26, 27 do
			for k = -29, -27 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 19, 21 do
		for j = 26, 27 do
			for k = -19, -15 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -21, -13 do
		for j = 27, 29 do
			CurWorld:setBlockAll(x+i, y+j, z+10, 537, 0)
		end
	end
	for i = -2, 6 do
		for k = 8, 10 do
			CurWorld:setBlockAll(x+i, y+27, z+k, 537, 0)
		end
	end
	for i = -2, 6 do
		for j = 33, 35 do
			CurWorld:setBlockAll(x+i, y+j, z+22, 537, 0)
		end
	end
	for i = -2, 6 do
		for j = 33, 35 do
			CurWorld:setBlockAll(x+i, y+j, z+26, 537, 0)
		end
	end
	for k = -15, 9 do
		CurWorld:setBlockAll(x+13, y+29, z+k, 537, 0)
	end
	for k = -15, 9 do
		CurWorld:setBlockAll(x+17, y+29, z+k, 537, 0)
	end
	for i = -11, -7 do
		for k = 22, 26 do
			CurWorld:setBlockAll(x+i, y+31, z+k, 537, 0)
		end
	end
	for i = 3, 5 do
		for j = 26, 28 do
			for k = -17, -15 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 13, 17 do
		for j = 24, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+5, 537, 0)
		end
	end
	for i = 13, 17 do
		for k = 16, 20 do
			CurWorld:setBlockAll(x+i, y+28, z+k, 537, 0)
		end
	end
	for i = 19, 23 do
		for k = 10, 14 do
			CurWorld:setBlockAll(x+i, y+28, z+k, 537, 0)
		end
	end
	for j = 33, 40 do
		for k = 19, 21 do
			CurWorld:setBlockAll(x-19, y+j, z+k, 537, 0)
		end
	end
	for i = -20, -19 do
		for j = 36, 39 do
			for k = 27, 29 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = -11, -10 do
		for j = 33, 35 do
			for k = 27, 30 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 8, 11 do
		for j = 25, 26 do
			for k = 11, 13 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for i = 14, 16 do
		for j = 25, 28 do
			for k = 7, 8 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 537, 0)
			end
		end
	end
	for j = 33, 39 do
		for k = 19, 21 do
			CurWorld:setBlockAll(x-20, y+j, z+k, 537, 0)
		end
	end
	for i = 25, 31 do
		for j = 26, 28 do
			CurWorld:setBlockAll(x+i, y+j, z-19, 537, 0)
		end
	end
	for i = -5, -2 do
		for k = 22, 26 do
			CurWorld:setBlockAll(x+i, y+32, z+k, 537, 0)
		end
	end
	for i = 9, 12 do
		for k = 22, 26 do
			CurWorld:setBlockAll(x+i, y+29, z+k, 537, 0)
		end
	end
	for i = -21, -13 do
		for j = 27, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+14, 537, 0)
		end
	end
	for i = -18, -10 do
		for j = 39, 40 do
			CurWorld:setBlockAll(x+i, y+j, z+19, 537, 0)
		end
	end
	for i = -18, -10 do
		for j = 39, 40 do
			CurWorld:setBlockAll(x+i, y+j, z+29, 537, 0)
		end
	end
	for i = -5, 9 do
		CurWorld:setBlockAll(x+i, y+28, z+14, 537, 0)
	end
	for i = -17, -10 do
		for k = 21, 22 do
			CurWorld:setBlockAll(x+i, y+33, z+k, 537, 0)
		end
	end
	for i = -20, -8 do
		CurWorld:setBlockAll(x+i, y+42, z+18, 537, 0)
	end
	for i = -20, -8 do
		CurWorld:setBlockAll(x+i, y+42, z+30, 537, 0)
	end
	for i = -16, -12 do
		for j = 31, 33 do
			CurWorld:setBlockAll(x+i, y+j, z+27, 537, 0)
		end
	end
	for k = -31, -19 do
		CurWorld:setBlockAll(x+13, y+29, z+k, 537, 0)
	end
	for i = -11, -10 do
		for j = 33, 39 do
			CurWorld:setBlockAll(x+i, y+j, z+18, 537, 0)
		end
	end
	for i = 1, 12 do
		CurWorld:setBlockAll(x+i, y+29, z-15, 537, 0)
	end
	for k = 19, 29 do
		CurWorld:setBlockAll(x-20, y+42, z+k, 537, 0)
	end
	for i = -17, -7 do
		CurWorld:setBlockAll(x+i, y+33, z+26, 537, 0)
	end
	for k = 19, 29 do
		CurWorld:setBlockAll(x-9, y+40, z+k, 537, 0)
	end
	for k = 19, 29 do
		CurWorld:setBlockAll(x-8, y+42, z+k, 537, 0)
	end
	for i = -31, -26 do
		for j = 27, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+14, 537, 0)
		end
	end
	for i = -29, -26 do
		for j = 26, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+10, 537, 0)
		end
	end
	for i = -20, -17 do
		for j = 33, 35 do
			CurWorld:setBlockAll(x+i, y+j, z+27, 537, 0)
		end
	end
	for i = -20, -19 do
		for j = 35, 40 do
			CurWorld:setBlockAll(x+i, y+j, z+22, 537, 0)
		end
	end
	for i = -20, -19 do
		for j = 35, 40 do
			CurWorld:setBlockAll(x+i, y+j, z+26, 537, 0)
		end
	end
	for i = -20, -17 do
		for k = 23, 25 do
			CurWorld:setBlockAll(x+i, y+39, z+k, 537, 0)
		end
	end
	for i = -16, -13 do
		for k = 23, 25 do
			CurWorld:setBlockAll(x+i, y+35, z+k, 537, 0)
		end
	end
	for i = -12, -3 do
		CurWorld:setBlockAll(x+i, y+29, z+10, 537, 0)
	end
	for i = 7, 9 do
		for j = 26, 29 do
			CurWorld:setBlockAll(x+i, y+j, z+10, 537, 0)
		end
	end
	for i = 11, 12 do
		for j = 30, 35 do
			CurWorld:setBlockAll(x+i, y+j, z+22, 537, 0)
		end
	end
	for i = 11, 12 do
		for j = 30, 35 do
			CurWorld:setBlockAll(x+i, y+j, z+26, 537, 0)
		end
	end
	for i = 14, 16 do
		for j = 25, 28 do
			CurWorld:setBlockAll(x+i, y+j, z-9, 537, 0)
		end
	end
	for i = 15, 18 do
		for j = 29, 31 do
			CurWorld:setBlockAll(x+i, y+j, z+26, 537, 0)
		end
	end
	for i = 18, 27 do
		CurWorld:setBlockAll(x+i, y+29, z-15, 537, 0)
	end
	for i = -18, -10 do
		CurWorld:setBlockAll(x+i, y+36, z+29, 537, 0)
	end
	for i = 4, 12 do
		CurWorld:setBlockAll(x+i, y+29, z+14, 537, 0)
	end
	for i = 4, 12 do
		CurWorld:setBlockAll(x+i, y+32, z+14, 537, 0)
	end
	for i = -24, -23 do
		for j = 25, 29 do
			CurWorld:setBlockAll(x+i, y+j, z+10, 537, 0)
		end
	end
	for i = -22, -21 do
		for k = 10, 14 do
			CurWorld:setBlockAll(x+i, y+26, z+k, 537, 0)
		end
	end
	for i = -16, -12 do
		for j = 31, 32 do
			CurWorld:setBlockAll(x+i, y+j, z+21, 537, 0)
		end
	end
	for j = 34, 41 do
		CurWorld:setBlockAll(x-8, y+j, z+26, 537, 0)
	end
	for i = -5, -4 do
		for k = 22, 26 do
			CurWorld:setBlockAll(x+i, y+31, z+k, 537, 0)
		end
	end
	for j = 24, 28 do
		for k = -19, -18 do
			CurWorld:setBlockAll(x+5, y+j, z+k, 537, 0)
		end
	end
	for i = 8, 9 do
		for j = 31, 35 do
			CurWorld:setBlockAll(x+i, y+j, z+22, 537, 0)
		end
	end
	for i = 6, 7 do
		for k = 22, 26 do
			CurWorld:setBlockAll(x+i, y+32, z+k, 537, 0)
		end
	end
	for i = 8, 9 do
		for j = 31, 35 do
			CurWorld:setBlockAll(x+i, y+j, z+26, 537, 0)
		end
	end
	for j = 24, 25 do
		for k = -19, -15 do
			CurWorld:setBlockAll(x+9, y+j, z+k, 537, 0)
		end
	end
	for j = 25, 32 do
		CurWorld:setBlockAll(x+11, y+j, z+10, 537, 0)
	end
	for i = 12, 13 do
		for j = 29, 33 do
			CurWorld:setBlockAll(x+i, y+j, z+15, 537, 0)
		end
	end
	for i = 13, 17 do
		for j = 24, 25 do
			CurWorld:setBlockAll(x+i, y+j, z-27, 537, 0)
		end
	end
	for i = 13, 17 do
		for j = 24, 25 do
			CurWorld:setBlockAll(x+i, y+j, z-23, 537, 0)
		end
	end
	for i = 13, 17 do
		for j = 24, 25 do
			CurWorld:setBlockAll(x+i, y+j, z-11, 537, 0)
		end
	end
	for i = 13, 17 do
		for k = -6, -5 do
			CurWorld:setBlockAll(x+i, y+26, z+k, 537, 0)
		end
	end
	for i = 13, 17 do
		for k = 3, 4 do
			CurWorld:setBlockAll(x+i, y+26, z+k, 537, 0)
		end
	end
	for k = -26, -19 do
		CurWorld:setBlockAll(x+17, y+29, z+k, 537, 0)
	end
	for i = 17, 18 do
		for j = 29, 33 do
			CurWorld:setBlockAll(x+i, y+j, z+15, 537, 0)
		end
	end
	for j = 29, 33 do
		for k = 21, 22 do
			CurWorld:setBlockAll(x+18, y+j, z+k, 537, 0)
		end
	end
	for j = 24, 25 do
		for k = -19, -15 do
			CurWorld:setBlockAll(x+21, y+j, z+k, 537, 0)
		end
	end
	for i = -18, -16 do
		for k = 23, 25 do
			CurWorld:setBlockAll(x+i, y+38, z+k, 537, 0)
		end
	end
	for i = -5, -3 do
		for j = 26, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+10, 537, 0)
		end
	end
	for j = 29, 35 do
		CurWorld:setBlockAll(x+12, y+j, z+21, 537, 0)
	end
	for i = 12, 18 do
		CurWorld:setBlockAll(x+i, y+33, z+9, 537, 0)
	end
	for i = 13, 15 do
		for k = -29, -27 do
			CurWorld:setBlockAll(x+i, y+28, z+k, 537, 0)
		end
	end
	for i = 25, 27 do
		for j = 29, 31 do
			CurWorld:setBlockAll(x+i, y+j, z-19, 537, 0)
		end
	end
	for k = -20, -14 do
		CurWorld:setBlockAll(x+33, y+32, z+k, 537, 0)
	end
	for i = -29, -28 do
		for k = 11, 14 do
			CurWorld:setBlockAll(x+i, y+26, z+k, 537, 0)
		end
	end
	for i = -24, -23 do
		for j = 25, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+14, 537, 0)
		end
	end
	for j = 33, 38 do
		CurWorld:setBlockAll(x-18, y+j, z+19, 537, 0)
	end
	for i = -13, -12 do
		for k = 11, 14 do
			CurWorld:setBlockAll(x+i, y+26, z+k, 537, 0)
		end
	end
	for i = -11, -10 do
		for j = 25, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+10, 537, 0)
		end
	end
	for i = -11, -10 do
		for j = 25, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+14, 537, 0)
		end
	end
	for i = -11, -10 do
		for j = 33, 36 do
			CurWorld:setBlockAll(x+i, y+j, z+19, 537, 0)
		end
	end
	for j = 34, 39 do
		CurWorld:setBlockAll(x-9, y+j, z+26, 537, 0)
	end
	for i = -8, -7 do
		for j = 25, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+10, 537, 0)
		end
	end
	for i = -8, -7 do
		for j = 25, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+14, 537, 0)
		end
	end
	for i = 6, 11 do
		CurWorld:setBlockAll(x+i, y+28, z+11, 537, 0)
	end
	for j = 29, 32 do
		for k = 9, 10 do
			CurWorld:setBlockAll(x+12, y+j, z+k, 537, 0)
		end
	end
	for k = 16, 21 do
		CurWorld:setBlockAll(x+13, y+29, z+k, 537, 0)
	end
	for k = 16, 21 do
		CurWorld:setBlockAll(x+13, y+32, z+k, 537, 0)
	end
	for i = 13, 18 do
		CurWorld:setBlockAll(x+i, y+35, z+21, 537, 0)
	end
	for k = 16, 21 do
		CurWorld:setBlockAll(x+17, y+29, z+k, 537, 0)
	end
	for k = 16, 21 do
		CurWorld:setBlockAll(x+17, y+32, z+k, 537, 0)
	end
	for j = 29, 32 do
		for k = 9, 10 do
			CurWorld:setBlockAll(x+18, y+j, z+k, 537, 0)
		end
	end
	for i = 18, 23 do
		CurWorld:setBlockAll(x+i, y+29, z+14, 537, 0)
	end
	for i = 18, 23 do
		CurWorld:setBlockAll(x+i, y+32, z+14, 537, 0)
	end
	for k = 10, 14 do
		CurWorld:setBlockAll(x-27, y+24, z+k, 537, 0)
	end
	for k = 10, 14 do
		CurWorld:setBlockAll(x-23, y+24, z+k, 537, 0)
	end
	for k = 22, 26 do
		CurWorld:setBlockAll(x-17, y+31, z+k, 537, 0)
	end
	for k = 10, 14 do
		CurWorld:setBlockAll(x-11, y+24, z+k, 537, 0)
	end
	for i = -7, -3 do
		CurWorld:setBlockAll(x+i, y+35, z+22, 537, 0)
	end
	for i = -7, -3 do
		CurWorld:setBlockAll(x+i, y+35, z+26, 537, 0)
	end
	for k = 10, 14 do
		CurWorld:setBlockAll(x-4, y+24, z+k, 537, 0)
	end
	for k = 22, 26 do
		CurWorld:setBlockAll(x-4, y+30, z+k, 537, 0)
	end
	for i = 6, 10 do
		CurWorld:setBlockAll(x+i, y+32, z+10, 537, 0)
	end
	for k = 10, 14 do
		CurWorld:setBlockAll(x+8, y+24, z+k, 537, 0)
	end
	for i = 13, 17 do
		CurWorld:setBlockAll(x+i, y+24, z-7, 537, 0)
	end
	for i = 13, 17 do
		CurWorld:setBlockAll(x+i, y+28, z-20, 537, 0)
	end
	for i = 13, 17 do
		CurWorld:setBlockAll(x+i, y+28, z-14, 537, 0)
	end
	for k = 22, 26 do
		CurWorld:setBlockAll(x+18, y+35, z+k, 537, 0)
	end
	for i = 28, 32 do
		CurWorld:setBlockAll(x+i, y+32, z-20, 537, 0)
	end
	for i = 28, 32 do
		CurWorld:setBlockAll(x+i, y+32, z-14, 537, 0)
	end
	for i = -19, -18 do
		for k = 23, 25 do
			CurWorld:setBlockAll(x+i, y+40, z+k, 537, 0)
		end
	end
	for i = -18, -17 do
		for j = 33, 35 do
			CurWorld:setBlockAll(x+i, y+j, z+20, 537, 0)
		end
	end
	for j = 33, 36 do
		CurWorld:setBlockAll(x-17, y+j, z+19, 537, 0)
	end
	for j = 36, 37 do
		for k = 23, 25 do
			CurWorld:setBlockAll(x-16, y+j, z+k, 537, 0)
		end
	end
	for i = -11, -10 do
		for j = 33, 35 do
			CurWorld:setBlockAll(x+i, y+j, z+20, 537, 0)
		end
	end
	for i = -9, -8 do
		for k = 23, 25 do
			CurWorld:setBlockAll(x+i, y+39, z+k, 537, 0)
		end
	end
	for j = 31, 32 do
		for k = 23, 25 do
			CurWorld:setBlockAll(x-6, y+j, z+k, 537, 0)
		end
	end
	for i = -5, -4 do
		for j = 25, 27 do
			CurWorld:setBlockAll(x+i, y+j, z+14, 537, 0)
		end
	end
	for k = 11, 14 do
		CurWorld:setBlockAll(x-3, y+26, z+k, 537, 0)
	end
	for i = 1, 3 do
		for j = 28, 29 do
			CurWorld:setBlockAll(x+i, y+j, z+11, 537, 0)
		end
	end
	for i = 3, 4 do
		for j = 26, 28 do
			CurWorld:setBlockAll(x+i, y+j, z-19, 537, 0)
		end
	end
	for i = 4, 7 do
		CurWorld:setBlockAll(x+i, y+30, z+10, 537, 0)
	end
	for j = 24, 25 do
		for k = -17, -15 do
			CurWorld:setBlockAll(x+5, y+j, z+k, 537, 0)
		end
	end
	for k = 11, 14 do
		CurWorld:setBlockAll(x+7, y+26, z+k, 537, 0)
	end
	for i = 8, 9 do
		for j = 25, 27 do
			CurWorld:setBlockAll(x+i, y+j, z+14, 537, 0)
		end
	end
	for i = 9, 12 do
		CurWorld:setBlockAll(x+i, y+29, z-19, 537, 0)
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x+11, y+j, z+14, 537, 0)
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x+13, y+j, z+8, 537, 0)
	end
	for i = 14, 16 do
		for j = 27, 28 do
			CurWorld:setBlockAll(x+i, y+j, z-6, 537, 0)
		end
	end
	for i = 14, 16 do
		for j = 27, 28 do
			CurWorld:setBlockAll(x+i, y+j, z+4, 537, 0)
		end
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x+17, y+j, z+8, 537, 0)
	end
	for i = 18, 21 do
		CurWorld:setBlockAll(x+i, y+29, z-19, 537, 0)
	end
	for k = 23, 26 do
		CurWorld:setBlockAll(x+18, y+33, z+k, 537, 0)
	end
	for j = 29, 32 do
		CurWorld:setBlockAll(x+19, y+j, z+10, 537, 0)
	end
	for j = 29, 32 do
		CurWorld:setBlockAll(x+23, y+j, z+10, 537, 0)
	end
	for j = 29, 32 do
		CurWorld:setBlockAll(x+23, y+j, z+12, 537, 0)
	end
	for i = 25, 27 do
		for j = 30, 31 do
			CurWorld:setBlockAll(x+i, y+j, z-15, 537, 0)
		end
	end
	for i = 26, 27 do
		for k = -18, -16 do
			CurWorld:setBlockAll(x+i, y+29, z+k, 537, 0)
		end
	end
	CurWorld:setBlockAll(x-32, y+28, z+14, 537, 0)
	CurWorld:setBlockAll(x-31, y+28, z+12, 537, 0)
	CurWorld:setBlockAll(x-30, y+28, z+12, 537, 0)
	CurWorld:setBlockAll(x-27, y+25, z+10, 537, 0)
	CurWorld:setBlockAll(x-27, y+25, z+14, 537, 0)
	CurWorld:setBlockAll(x-27, y+26, z+14, 537, 0)
	CurWorld:setBlockAll(x-26, y+25, z+10, 537, 0)
	CurWorld:setBlockAll(x-26, y+25, z+14, 537, 0)
	CurWorld:setBlockAll(x-26, y+26, z+14, 537, 0)
	CurWorld:setBlockAll(x-26, y+29, z+10, 537, 0)
	CurWorld:setBlockAll(x-25, y+29, z+10, 537, 0)
	CurWorld:setBlockAll(x-22, y+29, z+10, 537, 0)
	CurWorld:setBlockAll(x-20, y+40, z+18, 537, 0)
	CurWorld:setBlockAll(x-20, y+40, z+20, 537, 0)
	CurWorld:setBlockAll(x-20, y+40, z+24, 537, 0)
	CurWorld:setBlockAll(x-20, y+40, z+28, 537, 0)
	CurWorld:setBlockAll(x-20, y+40, z+30, 537, 0)
	CurWorld:setBlockAll(x-20, y+41, z+18, 537, 0)
	CurWorld:setBlockAll(x-20, y+41, z+20, 537, 0)
	CurWorld:setBlockAll(x-20, y+41, z+22, 537, 0)
	CurWorld:setBlockAll(x-20, y+41, z+24, 537, 0)
	CurWorld:setBlockAll(x-20, y+41, z+26, 537, 0)
	CurWorld:setBlockAll(x-20, y+41, z+28, 537, 0)
	CurWorld:setBlockAll(x-20, y+41, z+30, 537, 0)
	CurWorld:setBlockAll(x-20, y+43, z+19, 537, 0)
	CurWorld:setBlockAll(x-20, y+43, z+21, 537, 0)
	CurWorld:setBlockAll(x-20, y+43, z+23, 537, 0)
	CurWorld:setBlockAll(x-20, y+43, z+25, 537, 0)
	CurWorld:setBlockAll(x-20, y+43, z+27, 537, 0)
	CurWorld:setBlockAll(x-20, y+43, z+29, 537, 0)
	CurWorld:setBlockAll(x-19, y+40, z+27, 537, 0)
	CurWorld:setBlockAll(x-19, y+40, z+28, 537, 0)
	CurWorld:setBlockAll(x-19, y+40, z+29, 537, 0)
	CurWorld:setBlockAll(x-19, y+41, z+23, 537, 0)
	CurWorld:setBlockAll(x-19, y+41, z+24, 537, 0)
	CurWorld:setBlockAll(x-19, y+41, z+25, 537, 0)
	CurWorld:setBlockAll(x-19, y+43, z+18, 537, 0)
	CurWorld:setBlockAll(x-19, y+43, z+30, 537, 0)
	CurWorld:setBlockAll(x-18, y+33, z+21, 537, 0)
	CurWorld:setBlockAll(x-18, y+34, z+21, 537, 0)
	CurWorld:setBlockAll(x-18, y+35, z+21, 537, 0)
	CurWorld:setBlockAll(x-18, y+37, z+29, 537, 0)
	CurWorld:setBlockAll(x-18, y+38, z+29, 537, 0)
	CurWorld:setBlockAll(x-18, y+40, z+18, 537, 0)
	CurWorld:setBlockAll(x-18, y+40, z+30, 537, 0)
	CurWorld:setBlockAll(x-18, y+41, z+18, 537, 0)
	CurWorld:setBlockAll(x-18, y+41, z+30, 537, 0)
	CurWorld:setBlockAll(x-17, y+34, z+21, 537, 0)
	CurWorld:setBlockAll(x-17, y+34, z+22, 537, 0)
	CurWorld:setBlockAll(x-17, y+34, z+26, 537, 0)
	CurWorld:setBlockAll(x-17, y+35, z+21, 537, 0)
	CurWorld:setBlockAll(x-17, y+43, z+18, 537, 0)
	CurWorld:setBlockAll(x-17, y+43, z+30, 537, 0)
	CurWorld:setBlockAll(x-16, y+37, z+19, 537, 0)
	CurWorld:setBlockAll(x-16, y+37, z+29, 537, 0)
	CurWorld:setBlockAll(x-16, y+38, z+19, 537, 0)
	CurWorld:setBlockAll(x-16, y+38, z+29, 537, 0)
	CurWorld:setBlockAll(x-16, y+40, z+18, 537, 0)
	CurWorld:setBlockAll(x-16, y+40, z+30, 537, 0)
	CurWorld:setBlockAll(x-16, y+41, z+18, 537, 0)
	CurWorld:setBlockAll(x-16, y+41, z+30, 537, 0)
	CurWorld:setBlockAll(x-15, y+36, z+24, 537, 0)
	CurWorld:setBlockAll(x-15, y+37, z+24, 537, 0)
	CurWorld:setBlockAll(x-15, y+42, z+23, 537, 0)
	CurWorld:setBlockAll(x-15, y+42, z+24, 537, 0)
	CurWorld:setBlockAll(x-15, y+42, z+25, 537, 0)
	CurWorld:setBlockAll(x-15, y+43, z+18, 537, 0)
	CurWorld:setBlockAll(x-15, y+43, z+30, 537, 0)
	CurWorld:setBlockAll(x-14, y+36, z+23, 537, 0)
	CurWorld:setBlockAll(x-14, y+36, z+24, 537, 0)
	CurWorld:setBlockAll(x-14, y+36, z+25, 537, 0)
	CurWorld:setBlockAll(x-14, y+37, z+19, 537, 0)
	CurWorld:setBlockAll(x-14, y+37, z+29, 537, 0)
	CurWorld:setBlockAll(x-14, y+38, z+19, 537, 0)
	CurWorld:setBlockAll(x-14, y+38, z+29, 537, 0)
	CurWorld:setBlockAll(x-14, y+40, z+18, 537, 0)
	CurWorld:setBlockAll(x-14, y+40, z+30, 537, 0)
	CurWorld:setBlockAll(x-14, y+41, z+18, 537, 0)
	CurWorld:setBlockAll(x-14, y+41, z+30, 537, 0)
	CurWorld:setBlockAll(x-13, y+26, z+10, 537, 0)
	CurWorld:setBlockAll(x-13, y+43, z+18, 537, 0)
	CurWorld:setBlockAll(x-13, y+43, z+30, 537, 0)
	CurWorld:setBlockAll(x-12, y+26, z+10, 537, 0)
	CurWorld:setBlockAll(x-12, y+37, z+19, 537, 0)
	CurWorld:setBlockAll(x-12, y+37, z+29, 537, 0)
	CurWorld:setBlockAll(x-12, y+38, z+19, 537, 0)
	CurWorld:setBlockAll(x-12, y+38, z+29, 537, 0)
	CurWorld:setBlockAll(x-12, y+40, z+18, 537, 0)
	CurWorld:setBlockAll(x-12, y+40, z+30, 537, 0)
	CurWorld:setBlockAll(x-12, y+41, z+18, 537, 0)
	CurWorld:setBlockAll(x-12, y+41, z+30, 537, 0)
	CurWorld:setBlockAll(x-11, y+34, z+21, 537, 0)
	CurWorld:setBlockAll(x-11, y+34, z+22, 537, 0)
	CurWorld:setBlockAll(x-11, y+34, z+26, 537, 0)
	CurWorld:setBlockAll(x-11, y+35, z+21, 537, 0)
	CurWorld:setBlockAll(x-11, y+43, z+18, 537, 0)
	CurWorld:setBlockAll(x-11, y+43, z+30, 537, 0)
	CurWorld:setBlockAll(x-10, y+34, z+21, 537, 0)
	CurWorld:setBlockAll(x-10, y+34, z+22, 537, 0)
	CurWorld:setBlockAll(x-10, y+34, z+26, 537, 0)
	CurWorld:setBlockAll(x-10, y+35, z+21, 537, 0)
	CurWorld:setBlockAll(x-10, y+37, z+19, 537, 0)
	CurWorld:setBlockAll(x-10, y+37, z+29, 537, 0)
	CurWorld:setBlockAll(x-10, y+38, z+19, 537, 0)
	CurWorld:setBlockAll(x-10, y+38, z+29, 537, 0)
	CurWorld:setBlockAll(x-10, y+40, z+18, 537, 0)
	CurWorld:setBlockAll(x-10, y+40, z+30, 537, 0)
	CurWorld:setBlockAll(x-10, y+41, z+18, 537, 0)
	CurWorld:setBlockAll(x-10, y+41, z+30, 537, 0)
	CurWorld:setBlockAll(x-9, y+43, z+18, 537, 0)
	CurWorld:setBlockAll(x-9, y+43, z+30, 537, 0)
	CurWorld:setBlockAll(x-8, y+40, z+18, 537, 0)
	CurWorld:setBlockAll(x-8, y+40, z+20, 537, 0)
	CurWorld:setBlockAll(x-8, y+40, z+22, 537, 0)
	CurWorld:setBlockAll(x-8, y+40, z+24, 537, 0)
	CurWorld:setBlockAll(x-8, y+40, z+28, 537, 0)
	CurWorld:setBlockAll(x-8, y+40, z+30, 537, 0)
	CurWorld:setBlockAll(x-8, y+41, z+18, 537, 0)
	CurWorld:setBlockAll(x-8, y+41, z+20, 537, 0)
	CurWorld:setBlockAll(x-8, y+41, z+22, 537, 0)
	CurWorld:setBlockAll(x-8, y+41, z+24, 537, 0)
	CurWorld:setBlockAll(x-8, y+41, z+28, 537, 0)
	CurWorld:setBlockAll(x-8, y+41, z+30, 537, 0)
	CurWorld:setBlockAll(x-8, y+43, z+19, 537, 0)
	CurWorld:setBlockAll(x-8, y+43, z+21, 537, 0)
	CurWorld:setBlockAll(x-8, y+43, z+23, 537, 0)
	CurWorld:setBlockAll(x-8, y+43, z+25, 537, 0)
	CurWorld:setBlockAll(x-8, y+43, z+27, 537, 0)
	CurWorld:setBlockAll(x-8, y+43, z+29, 537, 0)
	CurWorld:setBlockAll(x-7, y+33, z+22, 537, 0)
	CurWorld:setBlockAll(x-7, y+34, z+22, 537, 0)
	CurWorld:setBlockAll(x-7, y+34, z+26, 537, 0)
	CurWorld:setBlockAll(x-5, y+25, z+10, 537, 0)
	CurWorld:setBlockAll(x-5, y+33, z+22, 537, 0)
	CurWorld:setBlockAll(x-5, y+33, z+26, 537, 0)
	CurWorld:setBlockAll(x-5, y+34, z+22, 537, 0)
	CurWorld:setBlockAll(x-5, y+34, z+26, 537, 0)
	CurWorld:setBlockAll(x-4, y+25, z+10, 537, 0)
	CurWorld:setBlockAll(x-4, y+33, z+22, 537, 0)
	CurWorld:setBlockAll(x-4, y+33, z+26, 537, 0)
	CurWorld:setBlockAll(x-4, y+34, z+22, 537, 0)
	CurWorld:setBlockAll(x-4, y+34, z+26, 537, 0)
	CurWorld:setBlockAll(x-3, y+27, z+14, 537, 0)
	CurWorld:setBlockAll(x-2, y+29, z+11, 537, 0)
	CurWorld:setBlockAll(x-2, y+30, z+10, 537, 0)
	CurWorld:setBlockAll(x-2, y+30, z+11, 537, 0)
	CurWorld:setBlockAll(x-2, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x-2, y+31, z+10, 537, 0)
	CurWorld:setBlockAll(x-2, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x-2, y+32, z+10, 537, 0)
	CurWorld:setBlockAll(x-2, y+32, z+14, 537, 0)
	CurWorld:setBlockAll(x-1, y+30, z+10, 537, 0)
	CurWorld:setBlockAll(x-1, y+32, z+14, 537, 0)
	CurWorld:setBlockAll(x+0, y+28, z-15, 537, 0)
	CurWorld:setBlockAll(x+0, y+30, z+10, 537, 0)
	CurWorld:setBlockAll(x+0, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x+0, y+31, z+10, 537, 0)
	CurWorld:setBlockAll(x+0, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x+0, y+32, z+10, 537, 0)
	CurWorld:setBlockAll(x+0, y+32, z+14, 537, 0)
	CurWorld:setBlockAll(x+1, y+27, z-15, 537, 0)
	CurWorld:setBlockAll(x+1, y+28, z-17, 537, 0)
	CurWorld:setBlockAll(x+1, y+28, z-15, 537, 0)
	CurWorld:setBlockAll(x+2, y+27, z-15, 537, 0)
	CurWorld:setBlockAll(x+2, y+28, z-17, 537, 0)
	CurWorld:setBlockAll(x+2, y+28, z-15, 537, 0)
	CurWorld:setBlockAll(x+3, y+26, z-18, 537, 0)
	CurWorld:setBlockAll(x+3, y+27, z-18, 537, 0)
	CurWorld:setBlockAll(x+4, y+26, z-18, 537, 0)
	CurWorld:setBlockAll(x+4, y+27, z-18, 537, 0)
	CurWorld:setBlockAll(x+4, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x+4, y+31, z+10, 537, 0)
	CurWorld:setBlockAll(x+4, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x+4, y+32, z+10, 537, 0)
	CurWorld:setBlockAll(x+6, y+29, z+11, 537, 0)
	CurWorld:setBlockAll(x+6, y+30, z+11, 537, 0)
	CurWorld:setBlockAll(x+6, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x+6, y+31, z+10, 537, 0)
	CurWorld:setBlockAll(x+6, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x+7, y+27, z+14, 537, 0)
	CurWorld:setBlockAll(x+7, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x+7, y+31, z+10, 537, 0)
	CurWorld:setBlockAll(x+7, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x+7, y+35, z+22, 537, 0)
	CurWorld:setBlockAll(x+7, y+35, z+26, 537, 0)
	CurWorld:setBlockAll(x+8, y+25, z+10, 537, 0)
	CurWorld:setBlockAll(x+8, y+30, z+22, 537, 0)
	CurWorld:setBlockAll(x+8, y+30, z+26, 537, 0)
	CurWorld:setBlockAll(x+9, y+25, z+10, 537, 0)
	CurWorld:setBlockAll(x+9, y+30, z+10, 537, 0)
	CurWorld:setBlockAll(x+9, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x+9, y+30, z+22, 537, 0)
	CurWorld:setBlockAll(x+9, y+30, z+26, 537, 0)
	CurWorld:setBlockAll(x+9, y+31, z+10, 537, 0)
	CurWorld:setBlockAll(x+9, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x+10, y+29, z+10, 537, 0)
	CurWorld:setBlockAll(x+10, y+30, z+22, 537, 0)
	CurWorld:setBlockAll(x+10, y+30, z+26, 537, 0)
	CurWorld:setBlockAll(x+10, y+35, z+22, 537, 0)
	CurWorld:setBlockAll(x+10, y+35, z+26, 537, 0)
	CurWorld:setBlockAll(x+11, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x+11, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x+12, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x+12, y+30, z+24, 537, 0)
	CurWorld:setBlockAll(x+12, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x+12, y+31, z+24, 537, 0)
	CurWorld:setBlockAll(x+12, y+32, z+24, 537, 0)
	CurWorld:setBlockAll(x+13, y+26, z-9, 537, 0)
	CurWorld:setBlockAll(x+13, y+27, z-31, 537, 0)
	CurWorld:setBlockAll(x+13, y+27, z-30, 537, 0)
	CurWorld:setBlockAll(x+13, y+28, z-32, 537, 0)
	CurWorld:setBlockAll(x+13, y+28, z-31, 537, 0)
	CurWorld:setBlockAll(x+13, y+28, z-30, 537, 0)
	CurWorld:setBlockAll(x+13, y+29, z+26, 537, 0)
	CurWorld:setBlockAll(x+13, y+30, z+9, 537, 0)
	CurWorld:setBlockAll(x+13, y+30, z+16, 537, 0)
	CurWorld:setBlockAll(x+13, y+30, z+18, 537, 0)
	CurWorld:setBlockAll(x+13, y+30, z+20, 537, 0)
	CurWorld:setBlockAll(x+13, y+30, z+21, 537, 0)
	CurWorld:setBlockAll(x+13, y+31, z+9, 537, 0)
	CurWorld:setBlockAll(x+13, y+31, z+16, 537, 0)
	CurWorld:setBlockAll(x+13, y+31, z+18, 537, 0)
	CurWorld:setBlockAll(x+13, y+31, z+20, 537, 0)
	CurWorld:setBlockAll(x+13, y+31, z+21, 537, 0)
	CurWorld:setBlockAll(x+13, y+32, z+9, 537, 0)
	CurWorld:setBlockAll(x+14, y+29, z+26, 537, 0)
	CurWorld:setBlockAll(x+14, y+30, z+26, 537, 0)
	CurWorld:setBlockAll(x+14, y+33, z+15, 537, 0)
	CurWorld:setBlockAll(x+15, y+28, z-31, 537, 0)
	CurWorld:setBlockAll(x+15, y+28, z-30, 537, 0)
	CurWorld:setBlockAll(x+15, y+33, z+15, 537, 0)
	CurWorld:setBlockAll(x+16, y+28, z-27, 537, 0)
	CurWorld:setBlockAll(x+16, y+32, z+26, 537, 0)
	CurWorld:setBlockAll(x+16, y+33, z+15, 537, 0)
	CurWorld:setBlockAll(x+17, y+26, z-9, 537, 0)
	CurWorld:setBlockAll(x+17, y+28, z-29, 537, 0)
	CurWorld:setBlockAll(x+17, y+28, z-28, 537, 0)
	CurWorld:setBlockAll(x+17, y+28, z-27, 537, 0)
	CurWorld:setBlockAll(x+17, y+30, z+9, 537, 0)
	CurWorld:setBlockAll(x+17, y+30, z+16, 537, 0)
	CurWorld:setBlockAll(x+17, y+30, z+18, 537, 0)
	CurWorld:setBlockAll(x+17, y+30, z+20, 537, 0)
	CurWorld:setBlockAll(x+17, y+30, z+21, 537, 0)
	CurWorld:setBlockAll(x+17, y+31, z+9, 537, 0)
	CurWorld:setBlockAll(x+17, y+31, z+16, 537, 0)
	CurWorld:setBlockAll(x+17, y+31, z+18, 537, 0)
	CurWorld:setBlockAll(x+17, y+31, z+20, 537, 0)
	CurWorld:setBlockAll(x+17, y+31, z+21, 537, 0)
	CurWorld:setBlockAll(x+17, y+32, z+9, 537, 0)
	CurWorld:setBlockAll(x+17, y+32, z+26, 537, 0)
	CurWorld:setBlockAll(x+17, y+33, z+26, 537, 0)
	CurWorld:setBlockAll(x+18, y+29, z+23, 537, 0)
	CurWorld:setBlockAll(x+18, y+29, z+24, 537, 0)
	CurWorld:setBlockAll(x+18, y+29, z+25, 537, 0)
	CurWorld:setBlockAll(x+18, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x+18, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x+18, y+32, z+26, 537, 0)
	CurWorld:setBlockAll(x+18, y+34, z+26, 537, 0)
	CurWorld:setBlockAll(x+19, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x+19, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x+21, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x+21, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x+23, y+29, z+11, 537, 0)
	CurWorld:setBlockAll(x+23, y+29, z+13, 537, 0)
	CurWorld:setBlockAll(x+23, y+30, z+14, 537, 0)
	CurWorld:setBlockAll(x+23, y+31, z+14, 537, 0)
	CurWorld:setBlockAll(x+23, y+32, z+11, 537, 0)
	CurWorld:setBlockAll(x+23, y+32, z+13, 537, 0)
	CurWorld:setBlockAll(x+27, y+30, z-18, 537, 0)
	CurWorld:setBlockAll(x+27, y+30, z-17, 537, 0)
	CurWorld:setBlockAll(x+27, y+30, z-16, 537, 0)
	CurWorld:setBlockAll(x+27, y+32, z-19, 537, 0)
	CurWorld:setBlockAll(x+27, y+32, z-15, 537, 0)
	CurWorld:setBlockAll(x+28, y+32, z-19, 537, 0)
	CurWorld:setBlockAll(x+28, y+32, z-15, 537, 0)
	for i = 28, 32 do
		CurWorld:setBlockAll(x+i, y+33, z-14, 538, 1)
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x-25, y+j, z+10, 538, 1)
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x-9, y+j, z+10, 538, 1)
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x-6, y+j, z+10, 538, 1)
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x+10, y+j, z+14, 538, 1)
	end
	for j = 31, 34 do
		CurWorld:setBlockAll(x+10, y+j, z+26, 538, 1)
	end
	CurWorld:setBlockAll(x-20, y+40, z+21, 538, 1)
	CurWorld:setBlockAll(x-20, y+40, z+23, 538, 1)
	CurWorld:setBlockAll(x-20, y+40, z+25, 538, 1)
	CurWorld:setBlockAll(x-20, y+40, z+27, 538, 1)
	CurWorld:setBlockAll(x-20, y+40, z+29, 538, 1)
	CurWorld:setBlockAll(x-20, y+41, z+21, 538, 1)
	CurWorld:setBlockAll(x-20, y+41, z+23, 538, 1)
	CurWorld:setBlockAll(x-20, y+41, z+25, 538, 1)
	CurWorld:setBlockAll(x-20, y+41, z+27, 538, 1)
	CurWorld:setBlockAll(x-20, y+41, z+29, 538, 1)
	CurWorld:setBlockAll(x-20, y+43, z+26, 538, 1)
	CurWorld:setBlockAll(x-20, y+43, z+28, 538, 1)
	CurWorld:setBlockAll(x-18, y+43, z+30, 538, 1)
	CurWorld:setBlockAll(x-17, y+37, z+29, 538, 1)
	CurWorld:setBlockAll(x-17, y+38, z+29, 538, 1)
	CurWorld:setBlockAll(x-16, y+43, z+30, 538, 1)
	CurWorld:setBlockAll(x-15, y+36, z+25, 538, 1)
	CurWorld:setBlockAll(x-15, y+37, z+29, 538, 1)
	CurWorld:setBlockAll(x-15, y+38, z+29, 538, 1)
	CurWorld:setBlockAll(x-13, y+37, z+29, 538, 1)
	CurWorld:setBlockAll(x-13, y+38, z+29, 538, 1)
	CurWorld:setBlockAll(x-12, y+27, z+10, 538, 1)
	CurWorld:setBlockAll(x-12, y+27, z+14, 538, 1)
	CurWorld:setBlockAll(x-12, y+28, z+10, 538, 1)
	CurWorld:setBlockAll(x-12, y+28, z+14, 538, 1)
	CurWorld:setBlockAll(x-11, y+37, z+29, 538, 1)
	CurWorld:setBlockAll(x-11, y+38, z+29, 538, 1)
	CurWorld:setBlockAll(x+6, y+30, z+8, 538, 1)
	CurWorld:setBlockAll(x+6, y+30, z+9, 538, 1)
	CurWorld:setBlockAll(x+7, y+33, z+22, 538, 1)
	CurWorld:setBlockAll(x+7, y+33, z+26, 538, 1)
	CurWorld:setBlockAll(x+7, y+34, z+22, 538, 1)
	CurWorld:setBlockAll(x+7, y+34, z+26, 538, 1)
	CurWorld:setBlockAll(x+13, y+27, z-6, 538, 1)
	CurWorld:setBlockAll(x+13, y+28, z-6, 538, 1)
	CurWorld:setBlockAll(x+17, y+25, z-9, 538, 1)
	CurWorld:setBlockAll(x+17, y+27, z-9, 538, 1)
	CurWorld:setBlockAll(x+17, y+27, z-6, 538, 1)
	CurWorld:setBlockAll(x+17, y+28, z-9, 538, 1)
	CurWorld:setBlockAll(x+17, y+28, z-6, 538, 1)
	CurWorld:setBlockAll(x+18, y+32, z+24, 538, 1)
	CurWorld:setBlockAll(x+27, y+33, z-15, 538, 1)
	CurWorld:setBlockAll(x+28, y+33, z-15, 538, 1)
	for i = 28, 32 do
		CurWorld:setBlockAll(x+i, y+33, z-20, 538, 0)
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x-25, y+j, z+14, 538, 0)
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x-9, y+j, z+14, 538, 0)
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x-6, y+j, z+14, 538, 0)
	end
	CurWorld:setBlockAll(x-22, y+27, z+10, 538, 0)
	CurWorld:setBlockAll(x-22, y+27, z+14, 538, 0)
	CurWorld:setBlockAll(x-22, y+28, z+10, 538, 0)
	CurWorld:setBlockAll(x-22, y+28, z+14, 538, 0)
	CurWorld:setBlockAll(x-20, y+43, z+18, 538, 0)
	CurWorld:setBlockAll(x-18, y+43, z+18, 538, 0)
	CurWorld:setBlockAll(x-17, y+37, z+19, 538, 0)
	CurWorld:setBlockAll(x-17, y+38, z+19, 538, 0)
	CurWorld:setBlockAll(x-16, y+43, z+18, 538, 0)
	CurWorld:setBlockAll(x-15, y+37, z+19, 538, 0)
	CurWorld:setBlockAll(x-15, y+37, z+23, 538, 0)
	CurWorld:setBlockAll(x-15, y+38, z+19, 538, 0)
	CurWorld:setBlockAll(x-14, y+43, z+18, 538, 0)
	CurWorld:setBlockAll(x-13, y+37, z+19, 538, 0)
	CurWorld:setBlockAll(x-13, y+38, z+19, 538, 0)
	CurWorld:setBlockAll(x-12, y+43, z+18, 538, 0)
	CurWorld:setBlockAll(x-11, y+37, z+19, 538, 0)
	CurWorld:setBlockAll(x-11, y+38, z+19, 538, 0)
	CurWorld:setBlockAll(x-10, y+43, z+18, 538, 0)
	CurWorld:setBlockAll(x-9, y+40, z+18, 538, 0)
	CurWorld:setBlockAll(x-9, y+41, z+18, 538, 0)
	CurWorld:setBlockAll(x-8, y+40, z+19, 538, 0)
	CurWorld:setBlockAll(x-8, y+40, z+21, 538, 0)
	CurWorld:setBlockAll(x-8, y+40, z+23, 538, 0)
	CurWorld:setBlockAll(x-8, y+40, z+25, 538, 0)
	CurWorld:setBlockAll(x-8, y+40, z+27, 538, 0)
	CurWorld:setBlockAll(x-8, y+40, z+29, 538, 0)
	CurWorld:setBlockAll(x-8, y+41, z+19, 538, 0)
	CurWorld:setBlockAll(x-8, y+41, z+21, 538, 0)
	CurWorld:setBlockAll(x-8, y+41, z+23, 538, 0)
	CurWorld:setBlockAll(x-8, y+41, z+25, 538, 0)
	CurWorld:setBlockAll(x-8, y+41, z+27, 538, 0)
	CurWorld:setBlockAll(x-8, y+41, z+29, 538, 0)
	CurWorld:setBlockAll(x-8, y+43, z+18, 538, 0)
	CurWorld:setBlockAll(x-8, y+43, z+20, 538, 0)
	CurWorld:setBlockAll(x-8, y+43, z+22, 538, 0)
	CurWorld:setBlockAll(x-8, y+43, z+24, 538, 0)
	CurWorld:setBlockAll(x-8, y+43, z+26, 538, 0)
	CurWorld:setBlockAll(x-3, y+33, z+22, 538, 0)
	CurWorld:setBlockAll(x-3, y+33, z+26, 538, 0)
	CurWorld:setBlockAll(x-3, y+34, z+22, 538, 0)
	CurWorld:setBlockAll(x-3, y+34, z+26, 538, 0)
	CurWorld:setBlockAll(x-1, y+31, z+10, 538, 0)
	CurWorld:setBlockAll(x-1, y+32, z+10, 538, 0)
	CurWorld:setBlockAll(x+5, y+31, z+10, 538, 0)
	CurWorld:setBlockAll(x+5, y+32, z+10, 538, 0)
	CurWorld:setBlockAll(x+12, y+32, z+11, 538, 0)
	CurWorld:setBlockAll(x+12, y+32, z+12, 538, 0)
	CurWorld:setBlockAll(x+12, y+32, z+13, 538, 0)
	CurWorld:setBlockAll(x+13, y+27, z+4, 538, 0)
	CurWorld:setBlockAll(x+13, y+28, z+4, 538, 0)
	CurWorld:setBlockAll(x+14, y+32, z+21, 538, 0)
	CurWorld:setBlockAll(x+15, y+32, z+21, 538, 0)
	CurWorld:setBlockAll(x+16, y+32, z+9, 538, 0)
	CurWorld:setBlockAll(x+16, y+32, z+21, 538, 0)
	CurWorld:setBlockAll(x+17, y+27, z+4, 538, 0)
	CurWorld:setBlockAll(x+17, y+28, z+4, 538, 0)
	CurWorld:setBlockAll(x+18, y+32, z+11, 538, 0)
	CurWorld:setBlockAll(x+18, y+32, z+12, 538, 0)
	CurWorld:setBlockAll(x+18, y+32, z+13, 538, 0)
	CurWorld:setBlockAll(x+27, y+33, z-19, 538, 0)
	CurWorld:setBlockAll(x+28, y+33, z-19, 538, 0)
	for j = 31, 34 do
		CurWorld:setBlockAll(x-6, y+j, z+22, 538, 3)
	end
	for j = 31, 34 do
		CurWorld:setBlockAll(x-6, y+j, z+26, 538, 3)
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x+13, y+j, z+7, 538, 3)
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x+17, y+j, z+7, 538, 3)
	end
	for j = 30, 31 do
		for k = 23, 25 do
			CurWorld:setBlockAll(x+18, y+j, z+k, 538, 3)
		end
	end
	CurWorld:setBlockAll(x-20, y+40, z+19, 538, 3)
	CurWorld:setBlockAll(x-20, y+41, z+19, 538, 3)
	CurWorld:setBlockAll(x-20, y+43, z+20, 538, 3)
	CurWorld:setBlockAll(x-20, y+43, z+22, 538, 3)
	CurWorld:setBlockAll(x-20, y+43, z+24, 538, 3)
	CurWorld:setBlockAll(x-20, y+43, z+30, 538, 3)
	CurWorld:setBlockAll(x-19, y+40, z+18, 538, 3)
	CurWorld:setBlockAll(x-19, y+41, z+18, 538, 3)
	CurWorld:setBlockAll(x-17, y+40, z+18, 538, 3)
	CurWorld:setBlockAll(x-17, y+41, z+18, 538, 3)
	CurWorld:setBlockAll(x-15, y+37, z+25, 538, 3)
	CurWorld:setBlockAll(x-15, y+40, z+18, 538, 3)
	CurWorld:setBlockAll(x-15, y+41, z+18, 538, 3)
	CurWorld:setBlockAll(x-13, y+40, z+18, 538, 3)
	CurWorld:setBlockAll(x-13, y+41, z+18, 538, 3)
	CurWorld:setBlockAll(x-11, y+40, z+18, 538, 3)
	CurWorld:setBlockAll(x-11, y+41, z+18, 538, 3)
	CurWorld:setBlockAll(x+12, y+30, z+23, 538, 3)
	CurWorld:setBlockAll(x+12, y+30, z+25, 538, 3)
	CurWorld:setBlockAll(x+12, y+31, z+23, 538, 3)
	CurWorld:setBlockAll(x+12, y+31, z+25, 538, 3)
	CurWorld:setBlockAll(x+12, y+32, z+23, 538, 3)
	CurWorld:setBlockAll(x+12, y+32, z+25, 538, 3)
	CurWorld:setBlockAll(x+13, y+30, z+17, 538, 3)
	CurWorld:setBlockAll(x+13, y+30, z+19, 538, 3)
	CurWorld:setBlockAll(x+13, y+31, z+17, 538, 3)
	CurWorld:setBlockAll(x+13, y+31, z+19, 538, 3)
	CurWorld:setBlockAll(x+14, y+32, z+9, 538, 3)
	CurWorld:setBlockAll(x+14, y+32, z+15, 538, 3)
	CurWorld:setBlockAll(x+15, y+32, z+9, 538, 3)
	CurWorld:setBlockAll(x+15, y+32, z+15, 538, 3)
	CurWorld:setBlockAll(x+16, y+32, z+15, 538, 3)
	for i = -2, 6 do
		CurWorld:setBlockAll(x+i, y+30, z+6, 538, 2)
	end
	for j = 33, 34 do
		for k = -19, -15 do
			CurWorld:setBlockAll(x+33, y+j, z+k, 538, 2)
		end
	end
	for j = 25, 28 do
		CurWorld:setBlockAll(x+10, y+j, z+10, 538, 2)
	end
	for j = 31, 34 do
		CurWorld:setBlockAll(x+10, y+j, z+22, 538, 2)
	end
	CurWorld:setBlockAll(x-19, y+40, z+30, 538, 2)
	CurWorld:setBlockAll(x-19, y+41, z+30, 538, 2)
	CurWorld:setBlockAll(x-17, y+40, z+30, 538, 2)
	CurWorld:setBlockAll(x-17, y+41, z+30, 538, 2)
	CurWorld:setBlockAll(x-15, y+36, z+23, 538, 2)
	CurWorld:setBlockAll(x-15, y+40, z+30, 538, 2)
	CurWorld:setBlockAll(x-15, y+41, z+30, 538, 2)
	CurWorld:setBlockAll(x-14, y+43, z+30, 538, 2)
	CurWorld:setBlockAll(x-13, y+40, z+30, 538, 2)
	CurWorld:setBlockAll(x-13, y+41, z+30, 538, 2)
	CurWorld:setBlockAll(x-12, y+43, z+30, 538, 2)
	CurWorld:setBlockAll(x-11, y+40, z+30, 538, 2)
	CurWorld:setBlockAll(x-11, y+41, z+30, 538, 2)
	CurWorld:setBlockAll(x-10, y+43, z+30, 538, 2)
	CurWorld:setBlockAll(x-9, y+40, z+30, 538, 2)
	CurWorld:setBlockAll(x-9, y+41, z+30, 538, 2)
	CurWorld:setBlockAll(x-8, y+43, z+28, 538, 2)
	CurWorld:setBlockAll(x-8, y+43, z+30, 538, 2)
	CurWorld:setBlockAll(x-2, y+30, z+7, 538, 2)
	CurWorld:setBlockAll(x-2, y+30, z+8, 538, 2)
	CurWorld:setBlockAll(x-2, y+30, z+9, 538, 2)
	CurWorld:setBlockAll(x+6, y+30, z+7, 538, 2)
	CurWorld:setBlockAll(x+8, y+30, z+10, 538, 2)
	CurWorld:setBlockAll(x+8, y+30, z+14, 538, 2)
	CurWorld:setBlockAll(x+8, y+31, z+10, 538, 2)
	CurWorld:setBlockAll(x+8, y+31, z+14, 538, 2)
	CurWorld:setBlockAll(x+10, y+30, z+10, 538, 2)
	CurWorld:setBlockAll(x+10, y+30, z+14, 538, 2)
	CurWorld:setBlockAll(x+10, y+31, z+10, 538, 2)
	CurWorld:setBlockAll(x+10, y+31, z+14, 538, 2)
	CurWorld:setBlockAll(x+13, y+25, z-9, 538, 2)
	CurWorld:setBlockAll(x+13, y+27, z-9, 538, 2)
	CurWorld:setBlockAll(x+13, y+28, z-9, 538, 2)
	CurWorld:setBlockAll(x+17, y+30, z+17, 538, 2)
	CurWorld:setBlockAll(x+17, y+30, z+19, 538, 2)
	CurWorld:setBlockAll(x+17, y+31, z+17, 538, 2)
	CurWorld:setBlockAll(x+17, y+31, z+19, 538, 2)
	CurWorld:setBlockAll(x+18, y+32, z+23, 538, 2)
	CurWorld:setBlockAll(x+18, y+32, z+25, 538, 2)
	CurWorld:setBlockAll(x+33, y+33, z-20, 538, 2)
	CurWorld:setBlockAll(x+33, y+33, z-14, 538, 2)
	CurWorld:setBlockAll(x+33, y+35, z-18, 538, 2)
	CurWorld:setBlockAll(x+33, y+35, z-17, 538, 2)
	CurWorld:setBlockAll(x+33, y+35, z-16, 538, 2)
	CurWorld:setBlockAll(x-19, y+42, z+23, 532, 1)
	CurWorld:setBlockAll(x-19, y+42, z+24, 532, 1)
	CurWorld:setBlockAll(x-19, y+42, z+25, 532, 1)
	CurWorld:setBlockAll(x-18, y+41, z+23, 532, 1)
	CurWorld:setBlockAll(x-18, y+41, z+24, 532, 1)
	CurWorld:setBlockAll(x-18, y+41, z+25, 532, 1)
	CurWorld:setBlockAll(x-17, y+40, z+23, 532, 1)
	CurWorld:setBlockAll(x-17, y+40, z+24, 532, 1)
	CurWorld:setBlockAll(x-17, y+40, z+25, 532, 1)
	CurWorld:setBlockAll(x-16, y+39, z+23, 532, 1)
	CurWorld:setBlockAll(x-16, y+39, z+24, 532, 1)
	CurWorld:setBlockAll(x-16, y+39, z+25, 532, 1)
	CurWorld:setBlockAll(x-15, y+38, z+23, 532, 1)
	CurWorld:setBlockAll(x-15, y+38, z+24, 532, 1)
	CurWorld:setBlockAll(x-15, y+38, z+25, 532, 1)
	CurWorld:setBlockAll(x-14, y+37, z+23, 532, 1)
	CurWorld:setBlockAll(x-14, y+37, z+24, 532, 1)
	CurWorld:setBlockAll(x-14, y+37, z+25, 532, 1)
	CurWorld:setBlockAll(x-13, y+36, z+23, 532, 1)
	CurWorld:setBlockAll(x-13, y+36, z+24, 532, 1)
	CurWorld:setBlockAll(x-13, y+36, z+25, 532, 1)
	CurWorld:setBlockAll(x-12, y+35, z+23, 532, 1)
	CurWorld:setBlockAll(x-12, y+35, z+24, 532, 1)
	CurWorld:setBlockAll(x-12, y+35, z+25, 532, 1)
	CurWorld:setBlockAll(x-18, y+35, z+22, 532, 3)
	CurWorld:setBlockAll(x-17, y+35, z+22, 532, 3)
	CurWorld:setBlockAll(x-11, y+35, z+22, 532, 3)
	CurWorld:setBlockAll(x-10, y+35, z+22, 532, 3)
	CurWorld:setBlockAll(x-18, y+35, z+26, 532, 2)
	CurWorld:setBlockAll(x-17, y+35, z+26, 532, 2)
	CurWorld:setBlockAll(x-11, y+35, z+26, 532, 2)
	CurWorld:setBlockAll(x-10, y+35, z+26, 532, 2)
	for i = -16, -12 do
		for k = 21, 22 do
			CurWorld:setBlockAll(x+i, y+34, z+k, 125, 0)
		end
	end
	for i = -16, -12 do
		for k = 26, 27 do
			CurWorld:setBlockAll(x+i, y+34, z+k, 125, 0)
		end
	end
	for i = -16, -12 do
		for k = 21, 22 do
			CurWorld:setBlockAll(x+i, y+35, z+k, 1755, 0)
		end
	end
	for i = -16, -12 do
		for k = 26, 27 do
			CurWorld:setBlockAll(x+i, y+35, z+k, 1755, 0)
		end
	end
	CurWorld:setBlockAll(x+22, y+29, z+13, 810, 2)
	CurWorld:setBlockAll(x+30, y+32, z-17, 908, 0)
    return true
end