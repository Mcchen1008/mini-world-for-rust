
local function ChestRng(x, y, z)
    local s = (math.floor(x) * 73856093 + math.floor(y) * 19349663
               + math.floor(z) * 83492791) % 2147483647
    if s <= 0 then s = s + 2147483646 end
    return function()
        s = (s * 16807) % 2147483647
        return (s - 1) / 2147483646
    end
end

local function selectRandomItem(itemsTable, rng)
    if not itemsTable or #itemsTable == 0 then return nil end
    rng = rng or math.random
    local total = 0
    for _, it in ipairs(itemsTable) do total = total + (it.weight or 0) end
    if total <= 0 then return itemsTable[math.ceil(rng() * #itemsTable)] end
    local r = rng() * total
    local acc = 0
    for _, it in ipairs(itemsTable) do
        acc = acc + (it.weight or 0)
        if r <= acc then return it end
    end
    return itemsTable[#itemsTable]
end


function RandomItemsInVillage(chest, itemsTable, numSlots, x, y, z)
    if not chest or not chest.setItem then
        return false
    end
    if not itemsTable or #itemsTable == 0 then
        return false
    end
    local rng
    if type(x) == "number" and type(y) == "number" and type(z) == "number" then
        rng = ChestRng(x, y, z)
    end
    local rand = rng or math.random
    local totalSlots = 27
    if not numSlots then
        numSlots = 3 + math.floor(rand() * 4)
    end
    numSlots = math.min(numSlots, totalSlots)

    local slots = {}
    for i = 1, totalSlots do slots[i] = i - 1 end
    for i = #slots, 1, -1 do
        local j = 1 + math.floor(rand() * i)
        slots[i], slots[j] = slots[j], slots[i]
    end

    for i = 1, numSlots do
        local slot = slots[i]
        local item = selectRandomItem(itemsTable, rng)
        if slot ~= nil and item then
            local cmin = item.minCount or 1
            local cmax = item.maxCount or cmin
            if cmax < cmin then cmax = cmin end
            local count = cmin + math.floor(rand() * (cmax - cmin + 1))
            if type(item.id) == "number" and item.id == item.id and item.id > 0
               and type(slot) == "number" and slot >= 0 and slot <= 26
               and type(count) == "number" and count > 0 then
                pcall(function()
                    return chest:setItem(slot, math.floor(item.id), math.floor(count))
                end)
            end
        end
    end
    return true
end

local templeLoot = {
    { id = 11207, minCount = 2, maxCount = 7, weight = 50.98 },
    { id = 11209, minCount = 1, maxCount = 5, weight = 37.38 },
    { id = 11810, minCount = 1, maxCount = 1, weight = 12.85 },
    { id = 11203, minCount = 1, maxCount = 3, weight = 12.85 },
    { id = 11204, minCount = 1, maxCount = 3, weight = 8.74 },
    { id = 12201, minCount = 1, maxCount = 1, weight = 8 },
    { id = 12202, minCount = 1, maxCount = 1, weight = 8 },
    { id = 12203, minCount = 1, maxCount = 1, weight = 8 },
    { id = 12204, minCount = 1, maxCount = 1, weight = 8 },
    { id = 12211, minCount = 1, maxCount = 1, weight = 6 },
    { id = 12212, minCount = 1, maxCount = 1, weight = 6 },
    { id = 12213, minCount = 1, maxCount = 1, weight = 6 },
    { id = 12214, minCount = 1, maxCount = 1, weight = 6 },
    { id = 12221, minCount = 1, maxCount = 1, weight = 4 },
    { id = 12222, minCount = 1, maxCount = 1, weight = 4 },
    { id = 12223, minCount = 1, maxCount = 1, weight = 4 },
    { id = 12224, minCount = 1, maxCount = 1, weight = 4 },
    { id = 12231, minCount = 1, maxCount = 1, weight = 3 },
    { id = 12232, minCount = 1, maxCount = 1, weight = 3 },
    { id = 12233, minCount = 1, maxCount = 1, weight = 3 },
    { id = 12234, minCount = 1, maxCount = 1, weight = 3 },
    { id = 12241, minCount = 1, maxCount = 1, weight = 2 },
    { id = 12242, minCount = 1, maxCount = 1, weight = 2 },
    { id = 12243, minCount = 1, maxCount = 1, weight = 2 },
    { id = 12244, minCount = 1, maxCount = 1, weight = 2 },
    { id = 11001, minCount = 1, maxCount = 1, weight = 8 },
    { id = 11002, minCount = 1, maxCount = 1, weight = 6 },
    { id = 11003, minCount = 1, maxCount = 1, weight = 4 },
    { id = 11004, minCount = 1, maxCount = 1, weight = 3 },
    { id = 11005, minCount = 1, maxCount = 1, weight = 2 },
    { id = 11011, minCount = 1, maxCount = 1, weight = 8 },
    { id = 11012, minCount = 1, maxCount = 1, weight = 6 },
    { id = 11013, minCount = 1, maxCount = 1, weight = 4 },
    { id = 11014, minCount = 1, maxCount = 1, weight = 3 },
    { id = 11015, minCount = 1, maxCount = 1, weight = 2 },
}


function SimpleHouse_East(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
    for i = 2, 6 do
        CurWorld:setBlockAll(x+i, y+0, z+2, 505, 0)
    end
    CurWorld:setBlockAll(x+2, y+0, z+3, 505, 0)
    CurWorld:setBlockAll(x+2, y+0, z+4, 505, 0)
    for i = 2, 6 do
        CurWorld:setBlockAll(x+i, y+0, z+5, 505, 0)
    end
    CurWorld:setBlockAll(x+6, y+0, z+3, 505, 0)
    CurWorld:setBlockAll(x+6, y+0, z+4, 505, 0)
    
    CurWorld:setBlockAll(x+2, y+1, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+1, z+5, 200, 0)
    CurWorld:setBlockAll(x+2, y+2, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+2, z+5, 200, 0)
    CurWorld:setBlockAll(x+2, y+3, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+3, z+5, 200, 0)
    CurWorld:setBlockAll(x+2, y+4, z+3, 200, 0)
    CurWorld:setBlockAll(x+2, y+4, z+4, 200, 0)
    CurWorld:setBlockAll(x+3, y+4, z+2, 200, 0)
    CurWorld:setBlockAll(x+3, y+4, z+5, 200, 0)
    for i = 3, 5 do
        for k = 3, 4 do
            CurWorld:setBlockAll(x+i, y+5, z+k, 200, 0)
        end
    end
    CurWorld:setBlockAll(x+4, y+4, z+2, 200, 0)
    CurWorld:setBlockAll(x+4, y+4, z+5, 200, 0)
    CurWorld:setBlockAll(x+5, y+4, z+2, 200, 0)
    CurWorld:setBlockAll(x+5, y+4, z+5, 200, 0)
    CurWorld:setBlockAll(x+6, y+1, z+2, 200, 0)
    CurWorld:setBlockAll(x+6, y+1, z+5, 200, 0)
    CurWorld:setBlockAll(x+6, y+2, z+2, 200, 0)
    CurWorld:setBlockAll(x+6, y+2, z+5, 200, 0)
    CurWorld:setBlockAll(x+6, y+3, z+2, 200, 0)
    CurWorld:setBlockAll(x+6, y+3, z+5, 200, 0)
    CurWorld:setBlockAll(x+6, y+4, z+3, 200, 0)
    CurWorld:setBlockAll(x+6, y+4, z+4, 200, 0)
    
    for j = 1, 3 do
        for k = 3, 4 do
            CurWorld:setBlockAll(x+2, y+j, z+k, 206, 0)
        end
    end
    CurWorld:setBlockAll(x+3, y+1, z+2, 206, 0)
    CurWorld:setBlockAll(x+3, y+1, z+5, 206, 0)
    CurWorld:setBlockAll(x+3, y+2, z+2, 206, 0)
    CurWorld:setBlockAll(x+3, y+2, z+5, 206, 0)
    CurWorld:setBlockAll(x+3, y+3, z+2, 206, 0)
    CurWorld:setBlockAll(x+3, y+3, z+5, 206, 0)
    CurWorld:setBlockAll(x+4, y+1, z+2, 206, 0)
    CurWorld:setBlockAll(x+4, y+1, z+5, 206, 0)
    CurWorld:setBlockAll(x+4, y+3, z+2, 206, 0)
    CurWorld:setBlockAll(x+4, y+3, z+5, 206, 0)
    CurWorld:setBlockAll(x+5, y+1, z+2, 206, 0)
    CurWorld:setBlockAll(x+5, y+1, z+5, 206, 0)
    CurWorld:setBlockAll(x+5, y+2, z+2, 206, 0)
    CurWorld:setBlockAll(x+5, y+2, z+5, 206, 0)
    CurWorld:setBlockAll(x+5, y+3, z+2, 206, 0)
    CurWorld:setBlockAll(x+5, y+3, z+5, 206, 0)
    CurWorld:setBlockAll(x+6, y+1, z+4, 206, 0)
    CurWorld:setBlockAll(x+6, y+2, z+4, 206, 0)
    CurWorld:setBlockAll(x+6, y+3, z+3, 206, 0)
    CurWorld:setBlockAll(x+6, y+3, z+4, 206, 0)
    
    for i = 3, 5 do
        for k = 3, 4 do
            CurWorld:setBlockAll(x+i, y+0, z+k, 101, 0)
        end
    end
    
    CurWorld:setBlockAll(x+4, y+2, z+2, 649, 0)
    CurWorld:setBlockAll(x+4, y+2, z+5, 649, 0)
    
    CurWorld:setBlockAll(x+6, y+1, z+3, 812, 1)
    CurWorld:setBlockAll(x+6, y+2, z+3, 812, 5)
    CurWorld:setBlockAll(x+7, y+0, z+3, 529, 1)
    
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3023, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function SimpleHouse_West(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
    CurWorld:setBlockAll(x+1, y+0, z+4, 529, 0)
    for i = 2, 6 do
        CurWorld:setBlockAll(x+i, y+0, z+2, 505, 0)
    end
    CurWorld:setBlockAll(x+2, y+0, z+3, 505, 0)
    CurWorld:setBlockAll(x+2, y+0, z+4, 505, 0)
    for i = 2, 6 do
        CurWorld:setBlockAll(x+i, y+0, z+5, 505, 0)
    end
    CurWorld:setBlockAll(x+6, y+0, z+3, 505, 0)
    CurWorld:setBlockAll(x+6, y+0, z+4, 505, 0)
    CurWorld:setBlockAll(x+2, y+1, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+1, z+5, 200, 0)
    CurWorld:setBlockAll(x+2, y+2, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+2, z+5, 200, 0)
    CurWorld:setBlockAll(x+2, y+3, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+3, z+5, 200, 0)
    CurWorld:setBlockAll(x+2, y+4, z+3, 200, 0)
    CurWorld:setBlockAll(x+2, y+4, z+4, 200, 0)
    CurWorld:setBlockAll(x+3, y+4, z+2, 200, 0)
    CurWorld:setBlockAll(x+3, y+4, z+5, 200, 0)
    for i = 3, 5 do
        for k = 3, 4 do
            CurWorld:setBlockAll(x+i, y+5, z+k, 200, 0)
        end
    end
    CurWorld:setBlockAll(x+4, y+4, z+2, 200, 0)
    CurWorld:setBlockAll(x+4, y+4, z+5, 200, 0)
    CurWorld:setBlockAll(x+5, y+4, z+2, 200, 0)
    CurWorld:setBlockAll(x+5, y+4, z+5, 200, 0)
    CurWorld:setBlockAll(x+6, y+1, z+2, 200, 0)
    CurWorld:setBlockAll(x+6, y+1, z+5, 200, 0)
    CurWorld:setBlockAll(x+6, y+2, z+2, 200, 0)
    CurWorld:setBlockAll(x+6, y+2, z+5, 200, 0)
    CurWorld:setBlockAll(x+6, y+3, z+2, 200, 0)
    CurWorld:setBlockAll(x+6, y+3, z+5, 200, 0)
    CurWorld:setBlockAll(x+6, y+4, z+3, 200, 0)
    CurWorld:setBlockAll(x+6, y+4, z+4, 200, 0)
    CurWorld:setBlockAll(x+2, y+1, z+3, 206, 0)
    CurWorld:setBlockAll(x+2, y+2, z+3, 206, 0)
    CurWorld:setBlockAll(x+2, y+3, z+3, 206, 0)
    CurWorld:setBlockAll(x+2, y+3, z+4, 206, 0)
    CurWorld:setBlockAll(x+3, y+1, z+2, 206, 0)
    CurWorld:setBlockAll(x+3, y+1, z+5, 206, 0)
    CurWorld:setBlockAll(x+3, y+2, z+2, 206, 0)
    CurWorld:setBlockAll(x+3, y+2, z+5, 206, 0)
    CurWorld:setBlockAll(x+3, y+3, z+2, 206, 0)
    CurWorld:setBlockAll(x+3, y+3, z+5, 206, 0)
    CurWorld:setBlockAll(x+4, y+1, z+2, 206, 0)
    CurWorld:setBlockAll(x+4, y+1, z+5, 206, 0)
    CurWorld:setBlockAll(x+4, y+3, z+2, 206, 0)
    CurWorld:setBlockAll(x+4, y+3, z+5, 206, 0)
    CurWorld:setBlockAll(x+5, y+1, z+2, 206, 0)
    CurWorld:setBlockAll(x+5, y+1, z+5, 206, 0)
    CurWorld:setBlockAll(x+5, y+2, z+2, 206, 0)
    CurWorld:setBlockAll(x+5, y+2, z+5, 206, 0)
    CurWorld:setBlockAll(x+5, y+3, z+2, 206, 0)
    CurWorld:setBlockAll(x+5, y+3, z+5, 206, 0)
    for j = 1, 3 do
        for k = 3, 4 do
            CurWorld:setBlockAll(x+6, y+j, z+k, 206, 0)
        end
    end
    CurWorld:setBlockAll(x+2, y+1, z+4, 812, 0)
    CurWorld:setBlockAll(x+2, y+2, z+4, 812, 5)
    for i = 3, 5 do
        for k = 3, 4 do
            CurWorld:setBlockAll(x+i, y+0, z+k, 101, 0)
        end
    end
    CurWorld:setBlockAll(x+4, y+2, z+2, 649, 0)
    CurWorld:setBlockAll(x+4, y+2, z+5, 649, 0)
    return true
end

function SimpleHouse_North(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
    for k = 2, 6 do
        CurWorld:setBlockAll(x+2, y+0, z+k, 505, 0)
    end
    CurWorld:setBlockAll(x+3, y+0, z+2, 505, 0)
    CurWorld:setBlockAll(x+3, y+0, z+6, 505, 0)
    CurWorld:setBlockAll(x+4, y+0, z+2, 505, 0)
    CurWorld:setBlockAll(x+4, y+0, z+6, 505, 0)
    for k = 2, 6 do
        CurWorld:setBlockAll(x+5, y+0, z+k, 505, 0)
    end
    
    CurWorld:setBlockAll(x+2, y+1, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+1, z+6, 200, 0)
    CurWorld:setBlockAll(x+2, y+2, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+2, z+6, 200, 0)
    CurWorld:setBlockAll(x+2, y+3, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+3, z+6, 200, 0)
    CurWorld:setBlockAll(x+2, y+4, z+3, 200, 0)
    CurWorld:setBlockAll(x+2, y+4, z+4, 200, 0)
    CurWorld:setBlockAll(x+2, y+4, z+5, 200, 0)
    CurWorld:setBlockAll(x+3, y+4, z+2, 200, 0)
    CurWorld:setBlockAll(x+3, y+4, z+6, 200, 0)
    for i = 3, 4 do
        for k = 3, 5 do
            CurWorld:setBlockAll(x+i, y+5, z+k, 200, 0)
        end
    end
    CurWorld:setBlockAll(x+4, y+4, z+2, 200, 0)
    CurWorld:setBlockAll(x+4, y+4, z+6, 200, 0)
    CurWorld:setBlockAll(x+5, y+1, z+2, 200, 0)
    CurWorld:setBlockAll(x+5, y+1, z+6, 200, 0)
    CurWorld:setBlockAll(x+5, y+2, z+2, 200, 0)
    CurWorld:setBlockAll(x+5, y+2, z+6, 200, 0)
    CurWorld:setBlockAll(x+5, y+3, z+2, 200, 0)
    CurWorld:setBlockAll(x+5, y+3, z+6, 200, 0)
    CurWorld:setBlockAll(x+5, y+4, z+3, 200, 0)
    CurWorld:setBlockAll(x+5, y+4, z+4, 200, 0)
    CurWorld:setBlockAll(x+5, y+4, z+5, 200, 0)
    
    CurWorld:setBlockAll(x+2, y+1, z+3, 206, 0)
    CurWorld:setBlockAll(x+2, y+1, z+4, 206, 0)
    CurWorld:setBlockAll(x+2, y+1, z+5, 206, 0)
    CurWorld:setBlockAll(x+2, y+2, z+3, 206, 0)
    CurWorld:setBlockAll(x+2, y+2, z+5, 206, 0)
    CurWorld:setBlockAll(x+2, y+3, z+3, 206, 0)
    CurWorld:setBlockAll(x+2, y+3, z+4, 206, 0)
    CurWorld:setBlockAll(x+2, y+3, z+5, 206, 0)
    for i = 3, 4 do
        for j = 1, 3 do
            CurWorld:setBlockAll(x+i, y+j, z+2, 206, 0)
        end
    end
    CurWorld:setBlockAll(x+3, y+1, z+6, 206, 0)
    CurWorld:setBlockAll(x+3, y+2, z+6, 206, 0)
    CurWorld:setBlockAll(x+3, y+3, z+6, 206, 0)
    CurWorld:setBlockAll(x+4, y+3, z+6, 206, 0)
    CurWorld:setBlockAll(x+5, y+1, z+3, 206, 0)
    CurWorld:setBlockAll(x+5, y+1, z+4, 206, 0)
    CurWorld:setBlockAll(x+5, y+1, z+5, 206, 0)
    CurWorld:setBlockAll(x+5, y+2, z+3, 206, 0)
    CurWorld:setBlockAll(x+5, y+2, z+5, 206, 0)
    CurWorld:setBlockAll(x+5, y+3, z+3, 206, 0)
    CurWorld:setBlockAll(x+5, y+3, z+4, 206, 0)
    CurWorld:setBlockAll(x+5, y+3, z+5, 206, 0)
    
    CurWorld:setBlockAll(x+2, y+2, z+4, 649, 0)
    CurWorld:setBlockAll(x+5, y+2, z+4, 649, 0)
    
    for i = 3, 4 do
        for k = 3, 5 do
            CurWorld:setBlockAll(x+i, y+0, z+k, 101, 0)
        end
    end
    
    CurWorld:setBlockAll(x+4, y+0, z+7, 529, 3)
    CurWorld:setBlockAll(x+4, y+1, z+6, 812, 3)
    CurWorld:setBlockAll(x+4, y+2, z+6, 812, 5)
    
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3024, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function SimpleHouse_South(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
    for k = 2, 6 do
        CurWorld:setBlockAll(x+2, y+0, z+k, 505, 0)
    end
    CurWorld:setBlockAll(x+3, y+0, z+2, 505, 0)
    CurWorld:setBlockAll(x+3, y+0, z+6, 505, 0)
    CurWorld:setBlockAll(x+4, y+0, z+2, 505, 0)
    CurWorld:setBlockAll(x+4, y+0, z+6, 505, 0)
    for k = 2, 6 do
        CurWorld:setBlockAll(x+5, y+0, z+k, 505, 0)
    end
    
    CurWorld:setBlockAll(x+2, y+1, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+1, z+6, 200, 0)
    CurWorld:setBlockAll(x+2, y+2, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+2, z+6, 200, 0)
    CurWorld:setBlockAll(x+2, y+3, z+2, 200, 0)
    CurWorld:setBlockAll(x+2, y+3, z+6, 200, 0)
    CurWorld:setBlockAll(x+2, y+4, z+3, 200, 0)
    CurWorld:setBlockAll(x+2, y+4, z+4, 200, 0)
    CurWorld:setBlockAll(x+2, y+4, z+5, 200, 0)
    CurWorld:setBlockAll(x+3, y+4, z+2, 200, 0)
    CurWorld:setBlockAll(x+3, y+4, z+6, 200, 0)
    for i = 3, 4 do
        for k = 3, 5 do
            CurWorld:setBlockAll(x+i, y+5, z+k, 200, 0)
        end
    end
    CurWorld:setBlockAll(x+4, y+4, z+2, 200, 0)
    CurWorld:setBlockAll(x+4, y+4, z+6, 200, 0)
    CurWorld:setBlockAll(x+5, y+1, z+2, 200, 0)
    CurWorld:setBlockAll(x+5, y+1, z+6, 200, 0)
    CurWorld:setBlockAll(x+5, y+2, z+2, 200, 0)
    CurWorld:setBlockAll(x+5, y+2, z+6, 200, 0)
    CurWorld:setBlockAll(x+5, y+3, z+2, 200, 0)
    CurWorld:setBlockAll(x+5, y+3, z+6, 200, 0)
    CurWorld:setBlockAll(x+5, y+4, z+3, 200, 0)
    CurWorld:setBlockAll(x+5, y+4, z+4, 200, 0)
    CurWorld:setBlockAll(x+5, y+4, z+5, 200, 0)
    
    CurWorld:setBlockAll(x+2, y+1, z+3, 206, 0)
    CurWorld:setBlockAll(x+2, y+1, z+4, 206, 0)
    CurWorld:setBlockAll(x+2, y+1, z+5, 206, 0)
    CurWorld:setBlockAll(x+2, y+2, z+3, 206, 0)
    CurWorld:setBlockAll(x+2, y+2, z+5, 206, 0)
    CurWorld:setBlockAll(x+2, y+3, z+3, 206, 0)
    CurWorld:setBlockAll(x+2, y+3, z+4, 206, 0)
    CurWorld:setBlockAll(x+2, y+3, z+5, 206, 0)
    for i = 3, 4 do
        for j = 1, 3 do
            CurWorld:setBlockAll(x+i, y+j, z+6, 206, 0)
        end
    end
    CurWorld:setBlockAll(x+3, y+3, z+2, 206, 0)
    CurWorld:setBlockAll(x+4, y+1, z+2, 206, 0)
    CurWorld:setBlockAll(x+4, y+2, z+2, 206, 0)
    CurWorld:setBlockAll(x+4, y+3, z+2, 206, 0)
    CurWorld:setBlockAll(x+5, y+1, z+3, 206, 0)
    CurWorld:setBlockAll(x+5, y+1, z+4, 206, 0)
    CurWorld:setBlockAll(x+5, y+1, z+5, 206, 0)
    CurWorld:setBlockAll(x+5, y+2, z+3, 206, 0)
    CurWorld:setBlockAll(x+5, y+2, z+5, 206, 0)
    CurWorld:setBlockAll(x+5, y+3, z+3, 206, 0)
    CurWorld:setBlockAll(x+5, y+3, z+4, 206, 0)
    CurWorld:setBlockAll(x+5, y+3, z+5, 206, 0)
    
    CurWorld:setBlockAll(x+2, y+2, z+4, 649, 0)
    CurWorld:setBlockAll(x+5, y+2, z+4, 649, 0)
    
    for i = 3, 4 do
        for k = 3, 5 do
            CurWorld:setBlockAll(x+i, y+0, z+k, 101, 0)
        end
    end
    
    CurWorld:setBlockAll(x+3, y+0, z+1, 529, 2)
    CurWorld:setBlockAll(x+3, y+1, z+2, 812, 2)
    CurWorld:setBlockAll(x+3, y+2, z+2, 812, 5)
    
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3023, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function OrdinaryChurch_East(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 1, 9 do
		for k = 2, 4 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for j = 1, 4 do
		CurWorld:setBlockAll(x+1, y+j, z+2, 505, 0)
	end
	CurWorld:setBlockAll(x+1, y+1, z+3, 505, 0)
	for j = 1, 4 do
		CurWorld:setBlockAll(x+1, y+j, z+4, 505, 0)
	end
	CurWorld:setBlockAll(x+1, y+2, z+3, 505, 0)
	CurWorld:setBlockAll(x+1, y+4, z+3, 505, 0)
	for i = 2, 5 do
		for j = 0, 2 do
			CurWorld:setBlockAll(x+i, y+j, z+1, 505, 0)
		end
	end
	for i = 2, 5 do
		for j = 0, 2 do
			CurWorld:setBlockAll(x+i, y+j, z+5, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+4, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+5, 505, 0)
	for i = 2, 9 do
		CurWorld:setBlockAll(x+i, y+4, z+1, 505, 0)
	end
	for i = 2, 9 do
		CurWorld:setBlockAll(x+i, y+4, z+5, 505, 0)
	end
	for i = 2, 5 do
		for k = 2, 4 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+3, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+3, y+1, z+4, 505, 0)
	CurWorld:setBlockAll(x+4, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+4, y+3, z+5, 505, 0)
	CurWorld:setBlockAll(x+5, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+5, y+3, z+5, 505, 0)
	CurWorld:setBlockAll(x+5, y+4, z+2, 505, 0)
	for i = 5, 9 do
		for k = 3, 4 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 505, 0)
		end
	end
	for j = 6, 9 do
		CurWorld:setBlockAll(x+5, y+j, z+2, 505, 0)
	end
	for j = 6, 9 do
		CurWorld:setBlockAll(x+5, y+j, z+4, 505, 0)
	end
	for i = 5, 9 do
		CurWorld:setBlockAll(x+i, y+8, z+1, 505, 0)
	end
	for i = 5, 9 do
		CurWorld:setBlockAll(x+i, y+8, z+3, 505, 0)
	end
	for i = 5, 9 do
		CurWorld:setBlockAll(x+i, y+8, z+5, 505, 0)
	end
	CurWorld:setBlockAll(x+5, y+9, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y+10, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+1, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y+2, z+1, 505, 0)
	CurWorld:setBlockAll(x+6, y+2, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+6, y+3, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y+5, z+1, 505, 0)
	CurWorld:setBlockAll(x+6, y+5, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y+6, z+1, 505, 0)
	CurWorld:setBlockAll(x+6, y+6, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y+7, z+1, 505, 0)
	CurWorld:setBlockAll(x+6, y+7, z+5, 505, 0)
	for i = 6, 9 do
		CurWorld:setBlockAll(x+i, y+8, z+4, 505, 0)
	end
	CurWorld:setBlockAll(x+6, y+9, z+1, 505, 0)
	CurWorld:setBlockAll(x+6, y+9, z+5, 505, 0)
	CurWorld:setBlockAll(x+7, y+1, z+1, 505, 0)
	CurWorld:setBlockAll(x+7, y+1, z+5, 505, 0)
	CurWorld:setBlockAll(x+7, y+4, z+2, 505, 0)
	CurWorld:setBlockAll(x+7, y+5, z+1, 505, 0)
	CurWorld:setBlockAll(x+7, y+5, z+5, 505, 0)
	CurWorld:setBlockAll(x+7, y+8, z+2, 505, 0)
	CurWorld:setBlockAll(x+7, y+9, z+1, 505, 0)
	CurWorld:setBlockAll(x+7, y+9, z+5, 505, 0)
	CurWorld:setBlockAll(x+7, y+10, z+1, 505, 0)
	CurWorld:setBlockAll(x+7, y+10, z+5, 505, 0)
	CurWorld:setBlockAll(x+8, y+1, z+1, 505, 0)
	CurWorld:setBlockAll(x+8, y+1, z+5, 505, 0)
	CurWorld:setBlockAll(x+8, y+2, z+1, 505, 0)
	CurWorld:setBlockAll(x+8, y+2, z+5, 505, 0)
	CurWorld:setBlockAll(x+8, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+8, y+3, z+5, 505, 0)
	CurWorld:setBlockAll(x+8, y+4, z+2, 505, 0)
	CurWorld:setBlockAll(x+8, y+5, z+1, 505, 0)
	CurWorld:setBlockAll(x+8, y+5, z+5, 505, 0)
	CurWorld:setBlockAll(x+8, y+6, z+1, 505, 0)
	CurWorld:setBlockAll(x+8, y+6, z+5, 505, 0)
	CurWorld:setBlockAll(x+8, y+7, z+1, 505, 0)
	CurWorld:setBlockAll(x+8, y+7, z+5, 505, 0)
	CurWorld:setBlockAll(x+8, y+8, z+2, 505, 0)
	CurWorld:setBlockAll(x+8, y+9, z+1, 505, 0)
	CurWorld:setBlockAll(x+8, y+9, z+5, 505, 0)
	for j = 1, 9 do
		CurWorld:setBlockAll(x+9, y+j, z+2, 505, 0)
	end
	CurWorld:setBlockAll(x+9, y+1, z+4, 505, 0)
	CurWorld:setBlockAll(x+9, y+2, z+4, 505, 0)
	CurWorld:setBlockAll(x+9, y+3, z+3, 505, 0)
	CurWorld:setBlockAll(x+9, y+3, z+4, 505, 0)
	CurWorld:setBlockAll(x+9, y+5, z+3, 505, 0)
	CurWorld:setBlockAll(x+9, y+5, z+4, 505, 0)
	CurWorld:setBlockAll(x+9, y+6, z+4, 505, 0)
	CurWorld:setBlockAll(x+9, y+7, z+4, 505, 0)
	CurWorld:setBlockAll(x+9, y+9, z+3, 505, 0)
	CurWorld:setBlockAll(x+9, y+9, z+4, 505, 0)
	CurWorld:setBlockAll(x+9, y+10, z+3, 505, 0)
	CurWorld:setBlockAll(x+1, y+3, z+3, 649, 0)
	CurWorld:setBlockAll(x+3, y+3, z+1, 649, 0)
	CurWorld:setBlockAll(x+3, y+3, z+5, 649, 0)
	CurWorld:setBlockAll(x+5, y+6, z+3, 649, 0)
	CurWorld:setBlockAll(x+5, y+7, z+3, 649, 0)
	CurWorld:setBlockAll(x+7, y+2, z+1, 649, 0)
	CurWorld:setBlockAll(x+7, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+7, y+3, z+1, 649, 0)
	CurWorld:setBlockAll(x+7, y+3, z+5, 649, 0)
	CurWorld:setBlockAll(x+7, y+6, z+1, 649, 0)
	CurWorld:setBlockAll(x+7, y+6, z+5, 649, 0)
	CurWorld:setBlockAll(x+7, y+7, z+1, 649, 0)
	CurWorld:setBlockAll(x+7, y+7, z+5, 649, 0)
	CurWorld:setBlockAll(x+9, y+6, z+3, 649, 0)
	CurWorld:setBlockAll(x+9, y+7, z+3, 649, 0)
	CurWorld:setBlockAll(x+2, y+2, z+2, 529, 1)
	CurWorld:setBlockAll(x+2, y+2, z+4, 529, 1)
	CurWorld:setBlockAll(x+3, y+1, z+3, 529, 1)
	CurWorld:setBlockAll(x+4, y+1, z+2, 529, 1)
	CurWorld:setBlockAll(x+4, y+1, z+4, 529, 1)
	CurWorld:setBlockAll(x+10, y+0, z+3, 529, 1)
	CurWorld:setBlockAll(x+2, y+4, z+3, 298, 0)
	CurWorld:setBlockAll(x+3, y+4, z+2, 298, 2)
	CurWorld:setBlockAll(x+3, y+4, z+4, 298, 3)
	for j = 1, 8 do
		CurWorld:setBlockAll(x+6, y+j, z+2, 813, 2)
	end
	CurWorld:setBlockAll(x+9, y+1, z+3, 812, 1)
	CurWorld:setBlockAll(x+9, y+2, z+3, 812, 5)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3021, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function OrdinaryChurch_West(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	CurWorld:setBlockAll(x+1, y+0, z+3, 529, 0)
	CurWorld:setBlockAll(x+7, y+1, z+2, 529, 0)
	CurWorld:setBlockAll(x+7, y+1, z+4, 529, 0)
	CurWorld:setBlockAll(x+8, y+1, z+3, 529, 0)
	CurWorld:setBlockAll(x+9, y+2, z+2, 529, 0)
	CurWorld:setBlockAll(x+9, y+2, z+4, 529, 0)
	for i = 2, 10 do
		for k = 2, 4 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for j = 1, 9 do
		CurWorld:setBlockAll(x+2, y+j, z+2, 505, 0)
	end
	for j = 1, 9 do
		CurWorld:setBlockAll(x+2, y+j, z+4, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+3, z+3, 505, 0)
	for i = 2, 9 do
		CurWorld:setBlockAll(x+i, y+4, z+1, 505, 0)
	end
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+3, 505, 0)
	end
	for i = 2, 9 do
		CurWorld:setBlockAll(x+i, y+4, z+5, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+5, z+3, 505, 0)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+8, z+1, 505, 0)
	end
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+8, z+3, 505, 0)
	end
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+8, z+5, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+9, z+3, 505, 0)
	CurWorld:setBlockAll(x+2, y+10, z+3, 505, 0)
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+1, z+1, 505, 0)
	end
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+1, z+5, 505, 0)
	end
	CurWorld:setBlockAll(x+3, y+2, z+1, 505, 0)
	CurWorld:setBlockAll(x+3, y+2, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+3, y+3, z+5, 505, 0)
	for i = 3, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+2, 505, 0)
	end
	CurWorld:setBlockAll(x+3, y+4, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y+5, z+1, 505, 0)
	CurWorld:setBlockAll(x+3, y+5, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y+6, z+1, 505, 0)
	CurWorld:setBlockAll(x+3, y+6, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y+7, z+1, 505, 0)
	CurWorld:setBlockAll(x+3, y+7, z+5, 505, 0)
	for i = 3, 6 do
		CurWorld:setBlockAll(x+i, y+8, z+2, 505, 0)
	end
	CurWorld:setBlockAll(x+3, y+8, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y+9, z+1, 505, 0)
	CurWorld:setBlockAll(x+3, y+9, z+5, 505, 0)
	CurWorld:setBlockAll(x+4, y+4, z+4, 505, 0)
	CurWorld:setBlockAll(x+4, y+5, z+1, 505, 0)
	CurWorld:setBlockAll(x+4, y+5, z+5, 505, 0)
	CurWorld:setBlockAll(x+4, y+8, z+4, 505, 0)
	CurWorld:setBlockAll(x+4, y+9, z+1, 505, 0)
	CurWorld:setBlockAll(x+4, y+9, z+5, 505, 0)
	CurWorld:setBlockAll(x+4, y+10, z+1, 505, 0)
	CurWorld:setBlockAll(x+4, y+10, z+5, 505, 0)
	for i = 5, 9 do
		CurWorld:setBlockAll(x+i, y+2, z+1, 505, 0)
	end
	for i = 5, 9 do
		CurWorld:setBlockAll(x+i, y+2, z+5, 505, 0)
	end
	CurWorld:setBlockAll(x+5, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+5, y+3, z+5, 505, 0)
	CurWorld:setBlockAll(x+5, y+5, z+1, 505, 0)
	CurWorld:setBlockAll(x+5, y+5, z+5, 505, 0)
	CurWorld:setBlockAll(x+5, y+6, z+1, 505, 0)
	CurWorld:setBlockAll(x+5, y+6, z+5, 505, 0)
	CurWorld:setBlockAll(x+5, y+7, z+1, 505, 0)
	CurWorld:setBlockAll(x+5, y+7, z+5, 505, 0)
	CurWorld:setBlockAll(x+5, y+9, z+1, 505, 0)
	CurWorld:setBlockAll(x+5, y+9, z+5, 505, 0)
	for i = 6, 9 do
		CurWorld:setBlockAll(x+i, y+0, z+1, 505, 0)
	end
	for i = 6, 9 do
		CurWorld:setBlockAll(x+i, y+0, z+5, 505, 0)
	end
	CurWorld:setBlockAll(x+6, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+6, y+3, z+5, 505, 0)
	for j = 4, 9 do
		CurWorld:setBlockAll(x+6, y+j, z+4, 505, 0)
	end
	for i = 6, 9 do
		for k = 2, 3 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+6, y+6, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+7, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+9, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+9, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y+10, z+3, 505, 0)
	CurWorld:setBlockAll(x+7, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+7, y+3, z+5, 505, 0)
	CurWorld:setBlockAll(x+7, y+5, z+4, 505, 0)
	CurWorld:setBlockAll(x+8, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+8, y+1, z+4, 505, 0)
	CurWorld:setBlockAll(x+8, y+5, z+4, 505, 0)
	for i = 9, 10 do
		for k = 2, 4 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+9, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+9, y+3, z+5, 505, 0)
	CurWorld:setBlockAll(x+9, y+5, z+4, 505, 0)
	CurWorld:setBlockAll(x+10, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+10, y+2, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+2, z+4, 505, 0)
	CurWorld:setBlockAll(x+10, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+10, y+3, z+4, 505, 0)
	CurWorld:setBlockAll(x+10, y+4, z+2, 505, 0)
	CurWorld:setBlockAll(x+10, y+4, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+4, z+4, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+3, 812, 0)
	CurWorld:setBlockAll(x+2, y+2, z+3, 812, 5)
	CurWorld:setBlockAll(x+2, y+6, z+3, 649, 0)
	CurWorld:setBlockAll(x+2, y+7, z+3, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+1, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+4, y+3, z+1, 649, 0)
	CurWorld:setBlockAll(x+4, y+3, z+5, 649, 0)
	CurWorld:setBlockAll(x+4, y+6, z+1, 649, 0)
	CurWorld:setBlockAll(x+4, y+6, z+5, 649, 0)
	CurWorld:setBlockAll(x+4, y+7, z+1, 649, 0)
	CurWorld:setBlockAll(x+4, y+7, z+5, 649, 0)
	CurWorld:setBlockAll(x+6, y+6, z+3, 649, 0)
	CurWorld:setBlockAll(x+6, y+7, z+3, 649, 0)
	CurWorld:setBlockAll(x+8, y+3, z+1, 649, 0)
	CurWorld:setBlockAll(x+8, y+3, z+5, 649, 0)
	CurWorld:setBlockAll(x+10, y+3, z+3, 649, 0)
	for j = 1, 8 do
		CurWorld:setBlockAll(x+5, y+j, z+4, 813, 3)
	end
	CurWorld:setBlockAll(x+8, y+4, z+2, 298, 2)
	CurWorld:setBlockAll(x+8, y+4, z+4, 298, 3)
	CurWorld:setBlockAll(x+9, y+4, z+3, 298, 1)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3021, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function OrdinaryChurch_North(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 1, 5 do
		for k = 2, 5 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for k = 2, 8 do
		CurWorld:setBlockAll(x+1, y+1, z+k, 505, 0)
	end
	for k = 2, 6 do
		CurWorld:setBlockAll(x+1, y+2, z+k, 505, 0)
	end
	for j = 2, 9 do
		CurWorld:setBlockAll(x+1, y+j, z+8, 505, 0)
	end
	CurWorld:setBlockAll(x+1, y+3, z+2, 505, 0)
	for j = 3, 4 do
		for k = 4, 6 do
			CurWorld:setBlockAll(x+1, y+j, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+1, y+4, z+2, 505, 0)
	CurWorld:setBlockAll(x+1, y+4, z+3, 505, 0)
	for i = 1, 5 do
		CurWorld:setBlockAll(x+i, y+4, z+7, 505, 0)
	end
	for i = 1, 5 do
		CurWorld:setBlockAll(x+i, y+4, z+9, 505, 0)
	end
	for j = 5, 9 do
		CurWorld:setBlockAll(x+1, y+j, z+6, 505, 0)
	end
	CurWorld:setBlockAll(x+1, y+5, z+7, 505, 0)
	for i = 1, 5 do
		CurWorld:setBlockAll(x+i, y+8, z+5, 505, 0)
	end
	for i = 1, 5 do
		CurWorld:setBlockAll(x+i, y+8, z+7, 505, 0)
	end
	for i = 1, 5 do
		CurWorld:setBlockAll(x+i, y+8, z+9, 505, 0)
	end
	CurWorld:setBlockAll(x+1, y+9, z+7, 505, 0)
	CurWorld:setBlockAll(x+1, y+10, z+7, 505, 0)
	for i = 2, 4 do
		for j = 0, 2 do
			CurWorld:setBlockAll(x+i, y+j, z+1, 505, 0)
		end
	end
	for i = 2, 4 do
		for k = 6, 9 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for i = 2, 5 do
		CurWorld:setBlockAll(x+i, y+1, z+2, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+9, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+9, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+9, 505, 0)
	CurWorld:setBlockAll(x+2, y+4, z+1, 505, 0)
	for i = 2, 5 do
		CurWorld:setBlockAll(x+i, y+4, z+5, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+4, z+6, 505, 0)
	for i = 2, 5 do
		CurWorld:setBlockAll(x+i, y+4, z+8, 505, 0)
	end
	for i = 2, 4 do
		for k = 2, 5 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+5, z+9, 505, 0)
	CurWorld:setBlockAll(x+2, y+6, z+5, 505, 0)
	CurWorld:setBlockAll(x+2, y+6, z+9, 505, 0)
	CurWorld:setBlockAll(x+2, y+7, z+5, 505, 0)
	CurWorld:setBlockAll(x+2, y+7, z+9, 505, 0)
	CurWorld:setBlockAll(x+2, y+8, z+6, 505, 0)
	for i = 2, 5 do
		CurWorld:setBlockAll(x+i, y+8, z+8, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+9, z+5, 505, 0)
	CurWorld:setBlockAll(x+2, y+9, z+9, 505, 0)
	CurWorld:setBlockAll(x+3, y+3, z+9, 505, 0)
	CurWorld:setBlockAll(x+3, y+4, z+1, 505, 0)
	CurWorld:setBlockAll(x+3, y+4, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y+5, z+9, 505, 0)
	CurWorld:setBlockAll(x+3, y+8, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y+9, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y+9, z+9, 505, 0)
	CurWorld:setBlockAll(x+3, y+10, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y+10, z+9, 505, 0)
	CurWorld:setBlockAll(x+4, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y+1, z+9, 505, 0)
	CurWorld:setBlockAll(x+4, y+2, z+9, 505, 0)
	CurWorld:setBlockAll(x+4, y+3, z+1, 505, 0)
	CurWorld:setBlockAll(x+4, y+3, z+9, 505, 0)
	CurWorld:setBlockAll(x+4, y+4, z+1, 505, 0)
	CurWorld:setBlockAll(x+4, y+5, z+9, 505, 0)
	CurWorld:setBlockAll(x+4, y+6, z+5, 505, 0)
	CurWorld:setBlockAll(x+4, y+6, z+9, 505, 0)
	CurWorld:setBlockAll(x+4, y+7, z+5, 505, 0)
	CurWorld:setBlockAll(x+4, y+7, z+9, 505, 0)
	CurWorld:setBlockAll(x+4, y+9, z+5, 505, 0)
	CurWorld:setBlockAll(x+4, y+9, z+9, 505, 0)
	for k = 3, 8 do
		CurWorld:setBlockAll(x+5, y+1, z+k, 505, 0)
	end
	for k = 2, 6 do
		CurWorld:setBlockAll(x+5, y+2, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+5, y+2, z+8, 505, 0)
	CurWorld:setBlockAll(x+5, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+5, y+3, z+4, 505, 0)
	CurWorld:setBlockAll(x+5, y+3, z+5, 505, 0)
	for j = 3, 9 do
		CurWorld:setBlockAll(x+5, y+j, z+6, 505, 0)
	end
	CurWorld:setBlockAll(x+5, y+3, z+8, 505, 0)
	CurWorld:setBlockAll(x+5, y+4, z+2, 505, 0)
	CurWorld:setBlockAll(x+5, y+4, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y+4, z+4, 505, 0)
	CurWorld:setBlockAll(x+5, y+5, z+7, 505, 0)
	CurWorld:setBlockAll(x+5, y+5, z+8, 505, 0)
	CurWorld:setBlockAll(x+5, y+6, z+8, 505, 0)
	CurWorld:setBlockAll(x+5, y+7, z+8, 505, 0)
	CurWorld:setBlockAll(x+5, y+9, z+7, 505, 0)
	CurWorld:setBlockAll(x+5, y+9, z+8, 505, 0)
	CurWorld:setBlockAll(x+5, y+10, z+7, 505, 0)
	CurWorld:setBlockAll(x+1, y+2, z+7, 649, 0)
	CurWorld:setBlockAll(x+1, y+3, z+3, 649, 0)
	CurWorld:setBlockAll(x+1, y+3, z+7, 649, 0)
	CurWorld:setBlockAll(x+1, y+6, z+7, 649, 0)
	CurWorld:setBlockAll(x+1, y+7, z+7, 649, 0)
	CurWorld:setBlockAll(x+3, y+3, z+1, 649, 0)
	CurWorld:setBlockAll(x+3, y+6, z+5, 649, 0)
	CurWorld:setBlockAll(x+3, y+6, z+9, 649, 0)
	CurWorld:setBlockAll(x+3, y+7, z+5, 649, 0)
	CurWorld:setBlockAll(x+3, y+7, z+9, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+7, 649, 0)
	CurWorld:setBlockAll(x+5, y+3, z+3, 649, 0)
	CurWorld:setBlockAll(x+5, y+3, z+7, 649, 0)
	CurWorld:setBlockAll(x+5, y+6, z+7, 649, 0)
	CurWorld:setBlockAll(x+5, y+7, z+7, 649, 0)
	CurWorld:setBlockAll(x+2, y+1, z+4, 529, 3)
	CurWorld:setBlockAll(x+2, y+2, z+2, 529, 3)
	CurWorld:setBlockAll(x+3, y+0, z+10, 529, 3)
	CurWorld:setBlockAll(x+3, y+1, z+3, 529, 3)
	CurWorld:setBlockAll(x+4, y+1, z+4, 529, 3)
	CurWorld:setBlockAll(x+4, y+2, z+2, 529, 3)
	CurWorld:setBlockAll(x+2, y+4, z+3, 298, 0)
	CurWorld:setBlockAll(x+3, y+1, z+9, 812, 3)
	CurWorld:setBlockAll(x+3, y+2, z+9, 812, 5)
	CurWorld:setBlockAll(x+3, y+4, z+2, 298, 2)
	for j = 1, 8 do
		CurWorld:setBlockAll(x+4, y+j, z+6, 813, 1)
	end
	CurWorld:setBlockAll(x+4, y+4, z+3, 298, 1)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3021, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function OrdinaryChurch_South(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 1, 5 do
		for k = 6, 9 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for j = 1, 9 do
		CurWorld:setBlockAll(x+1, y+j, z+3, 505, 0)
	end
	for k = 4, 9 do
		CurWorld:setBlockAll(x+1, y+1, z+k, 505, 0)
	end
	for j = 2, 9 do
		CurWorld:setBlockAll(x+1, y+j, z+5, 505, 0)
	end
	for k = 6, 9 do
		CurWorld:setBlockAll(x+1, y+2, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+1, y+3, z+6, 505, 0)
	CurWorld:setBlockAll(x+1, y+3, z+7, 505, 0)
	CurWorld:setBlockAll(x+1, y+3, z+9, 505, 0)
	for i = 1, 5 do
		CurWorld:setBlockAll(x+i, y+4, z+2, 505, 0)
	end
	for i = 1, 5 do
		CurWorld:setBlockAll(x+i, y+4, z+4, 505, 0)
	end
	for i = 1, 5 do
		CurWorld:setBlockAll(x+i, y+4, z+6, 505, 0)
	end
	CurWorld:setBlockAll(x+1, y+4, z+7, 505, 0)
	CurWorld:setBlockAll(x+1, y+4, z+8, 505, 0)
	CurWorld:setBlockAll(x+1, y+4, z+9, 505, 0)
	CurWorld:setBlockAll(x+1, y+5, z+4, 505, 0)
	for i = 1, 5 do
		CurWorld:setBlockAll(x+i, y+8, z+2, 505, 0)
	end
	for i = 1, 5 do
		CurWorld:setBlockAll(x+i, y+8, z+4, 505, 0)
	end
	for i = 1, 5 do
		CurWorld:setBlockAll(x+i, y+8, z+6, 505, 0)
	end
	CurWorld:setBlockAll(x+1, y+9, z+4, 505, 0)
	CurWorld:setBlockAll(x+1, y+10, z+4, 505, 0)
	for i = 2, 4 do
		for k = 2, 5 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for i = 2, 4 do
		for j = 0, 2 do
			CurWorld:setBlockAll(x+i, y+j, z+10, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+8, 505, 0)
	for i = 2, 5 do
		CurWorld:setBlockAll(x+i, y+1, z+9, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+10, 505, 0)
	for i = 2, 5 do
		CurWorld:setBlockAll(x+i, y+4, z+3, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+4, z+10, 505, 0)
	CurWorld:setBlockAll(x+2, y+5, z+2, 505, 0)
	for i = 2, 4 do
		for k = 6, 9 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+6, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+6, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+7, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+7, z+6, 505, 0)
	for i = 2, 5 do
		CurWorld:setBlockAll(x+i, y+8, z+3, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+9, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+9, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+3, y+4, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y+4, z+10, 505, 0)
	CurWorld:setBlockAll(x+3, y+5, z+2, 505, 0)
	CurWorld:setBlockAll(x+3, y+8, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y+9, z+2, 505, 0)
	CurWorld:setBlockAll(x+3, y+9, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y+10, z+2, 505, 0)
	CurWorld:setBlockAll(x+3, y+10, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+4, y+1, z+8, 505, 0)
	CurWorld:setBlockAll(x+4, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+4, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+4, y+3, z+10, 505, 0)
	CurWorld:setBlockAll(x+4, y+4, z+5, 505, 0)
	CurWorld:setBlockAll(x+4, y+4, z+10, 505, 0)
	CurWorld:setBlockAll(x+4, y+5, z+2, 505, 0)
	CurWorld:setBlockAll(x+4, y+6, z+2, 505, 0)
	CurWorld:setBlockAll(x+4, y+6, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y+7, z+2, 505, 0)
	CurWorld:setBlockAll(x+4, y+7, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y+8, z+5, 505, 0)
	CurWorld:setBlockAll(x+4, y+9, z+2, 505, 0)
	CurWorld:setBlockAll(x+4, y+9, z+6, 505, 0)
	for k = 3, 8 do
		CurWorld:setBlockAll(x+5, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+5, y+2, z+3, 505, 0)
	for j = 2, 9 do
		CurWorld:setBlockAll(x+5, y+j, z+5, 505, 0)
	end
	for k = 6, 9 do
		CurWorld:setBlockAll(x+5, y+2, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+5, y+3, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y+3, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y+3, z+7, 505, 0)
	CurWorld:setBlockAll(x+5, y+3, z+9, 505, 0)
	CurWorld:setBlockAll(x+5, y+4, z+7, 505, 0)
	CurWorld:setBlockAll(x+5, y+4, z+8, 505, 0)
	CurWorld:setBlockAll(x+5, y+4, z+9, 505, 0)
	CurWorld:setBlockAll(x+5, y+5, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y+5, z+4, 505, 0)
	CurWorld:setBlockAll(x+5, y+6, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y+7, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y+9, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y+9, z+4, 505, 0)
	CurWorld:setBlockAll(x+5, y+10, z+4, 505, 0)
	CurWorld:setBlockAll(x+1, y+2, z+4, 649, 0)
	CurWorld:setBlockAll(x+1, y+3, z+4, 649, 0)
	CurWorld:setBlockAll(x+1, y+3, z+8, 649, 0)
	CurWorld:setBlockAll(x+1, y+6, z+4, 649, 0)
	CurWorld:setBlockAll(x+1, y+7, z+4, 649, 0)
	CurWorld:setBlockAll(x+3, y+3, z+10, 649, 0)
	CurWorld:setBlockAll(x+3, y+6, z+2, 649, 0)
	CurWorld:setBlockAll(x+3, y+6, z+6, 649, 0)
	CurWorld:setBlockAll(x+3, y+7, z+2, 649, 0)
	CurWorld:setBlockAll(x+3, y+7, z+6, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+4, 649, 0)
	CurWorld:setBlockAll(x+5, y+3, z+4, 649, 0)
	CurWorld:setBlockAll(x+5, y+3, z+8, 649, 0)
	CurWorld:setBlockAll(x+5, y+6, z+4, 649, 0)
	CurWorld:setBlockAll(x+5, y+7, z+4, 649, 0)
	for j = 1, 8 do
		CurWorld:setBlockAll(x+2, y+j, z+5, 813, 0)
	end
	CurWorld:setBlockAll(x+2, y+1, z+7, 529, 2)
	CurWorld:setBlockAll(x+2, y+2, z+9, 529, 2)
	CurWorld:setBlockAll(x+3, y+0, z+1, 529, 2)
	CurWorld:setBlockAll(x+3, y+1, z+8, 529, 2)
	CurWorld:setBlockAll(x+4, y+1, z+7, 529, 2)
	CurWorld:setBlockAll(x+4, y+2, z+9, 529, 2)
	CurWorld:setBlockAll(x+2, y+4, z+8, 298, 0)
	CurWorld:setBlockAll(x+3, y+1, z+2, 812, 2)
	CurWorld:setBlockAll(x+3, y+2, z+2, 812, 5)
	CurWorld:setBlockAll(x+3, y+4, z+9, 298, 3)
	CurWorld:setBlockAll(x+4, y+4, z+8, 298, 1)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3021, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Residence_East(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for j = 0, 3 do
		for k = 2, 8 do
			CurWorld:setBlockAll(x+2, y+j, z+k, 505, 0)
		end
	end
	for i = 3, 12 do
		for j = 0, 1 do
			CurWorld:setBlockAll(x+i, y+j, z+2, 505, 0)
		end
	end
	for i = 3, 7 do
		for j = 0, 1 do
			CurWorld:setBlockAll(x+i, y+j, z+8, 505, 0)
		end
	end
	for i = 3, 12 do
		CurWorld:setBlockAll(x+i, y+3, z+2, 505, 0)
	end
	for i = 3, 6 do
		CurWorld:setBlockAll(x+i, y+3, z+8, 505, 0)
	end
	CurWorld:setBlockAll(x+7, y+0, z+9, 505, 0)
	for i = 7, 12 do
		for j = 0, 1 do
			CurWorld:setBlockAll(x+i, y+j, z+10, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+7, y+1, z+9, 505, 0)
	CurWorld:setBlockAll(x+7, y+2, z+10, 505, 0)
	for i = 7, 12 do
		CurWorld:setBlockAll(x+i, y+3, z+10, 505, 0)
	end
	for j = 0, 1 do
		for k = 3, 7 do
			CurWorld:setBlockAll(x+12, y+j, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+12, y+0, z+8, 505, 0)
	CurWorld:setBlockAll(x+12, y+0, z+9, 505, 0)
	CurWorld:setBlockAll(x+12, y+1, z+9, 505, 0)
	CurWorld:setBlockAll(x+12, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+12, y+2, z+10, 505, 0)
	for i = 2, 5 do
		CurWorld:setBlockAll(x+i, y+3, z+9, 520, 3)
	end
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+8, 520, 3)
	end
	for i = 2, 8 do
		CurWorld:setBlockAll(x+i, y+5, z+7, 520, 3)
	end
	for i = 2, 8 do
		CurWorld:setBlockAll(x+i, y+6, z+6, 520, 3)
	end
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+2, 520, 2)
	end
	for i = 2, 7 do
		CurWorld:setBlockAll(x+i, y+5, z+3, 520, 2)
	end
	for i = 2, 8 do
		CurWorld:setBlockAll(x+i, y+6, z+4, 520, 2)
	end
	for i = 2, 11 do
		CurWorld:setBlockAll(x+i, y+4, z+3, 206, 0)
	end
	for i = 2, 8 do
		CurWorld:setBlockAll(x+i, y+4, z+7, 206, 0)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+4, 206, 0)
	end
	CurWorld:setBlockAll(x+2, y+5, z+5, 206, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+6, 206, 0)
	end
	for i = 2, 9 do
		CurWorld:setBlockAll(x+i, y+6, z+5, 206, 0)
	end
	for i = 3, 11 do
		for k = 3, 7 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+7, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+9, 206, 0)
	CurWorld:setBlockAll(x+7, y+3, z+8, 206, 0)
	CurWorld:setBlockAll(x+7, y+3, z+9, 206, 0)
	for i = 8, 11 do
		for k = 8, 9 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	for i = 8, 11 do
		CurWorld:setBlockAll(x+i, y+4, z+2, 206, 0)
	end
	CurWorld:setBlockAll(x+8, y+4, z+8, 206, 0)
	CurWorld:setBlockAll(x+8, y+4, z+9, 206, 0)
	for i = 8, 11 do
		CurWorld:setBlockAll(x+i, y+4, z+10, 206, 0)
	end
	CurWorld:setBlockAll(x+9, y+5, z+2, 206, 0)
	CurWorld:setBlockAll(x+9, y+5, z+3, 206, 0)
	CurWorld:setBlockAll(x+9, y+5, z+5, 206, 0)
	for i = 9, 10 do
		for k = 7, 10 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+9, y+6, z+4, 206, 0)
	CurWorld:setBlockAll(x+9, y+6, z+6, 206, 0)
	CurWorld:setBlockAll(x+10, y+5, z+2, 206, 0)
	CurWorld:setBlockAll(x+10, y+5, z+3, 206, 0)
	CurWorld:setBlockAll(x+10, y+5, z+5, 206, 0)
	for k = 4, 9 do
		CurWorld:setBlockAll(x+11, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+12, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+12, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+12, y+2, z+9, 206, 0)
	for k = 3, 9 do
		CurWorld:setBlockAll(x+12, y+3, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+2, y+4, z+4, 200, 0)
	CurWorld:setBlockAll(x+2, y+4, z+6, 200, 0)
	CurWorld:setBlockAll(x+3, y+2, z+2, 200, 0)
	CurWorld:setBlockAll(x+3, y+2, z+8, 200, 0)
	CurWorld:setBlockAll(x+6, y+2, z+2, 200, 0)
	CurWorld:setBlockAll(x+6, y+2, z+8, 200, 0)
	CurWorld:setBlockAll(x+8, y+2, z+2, 200, 0)
	CurWorld:setBlockAll(x+8, y+2, z+10, 200, 0)
	CurWorld:setBlockAll(x+11, y+2, z+2, 200, 0)
	CurWorld:setBlockAll(x+11, y+2, z+10, 200, 0)
	CurWorld:setBlockAll(x+12, y+2, z+4, 200, 0)
	CurWorld:setBlockAll(x+12, y+2, z+6, 200, 0)
	CurWorld:setBlockAll(x+2, y+4, z+5, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+8, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+8, 649, 0)
	CurWorld:setBlockAll(x+9, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+9, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+12, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+6, y+3, z+9, 520, 0)
	CurWorld:setBlockAll(x+6, y+3, z+10, 520, 0)
	CurWorld:setBlockAll(x+7, y+4, z+2, 520, 0)
	CurWorld:setBlockAll(x+7, y+4, z+8, 520, 0)
	CurWorld:setBlockAll(x+7, y+4, z+9, 520, 0)
	CurWorld:setBlockAll(x+7, y+4, z+10, 520, 0)
	CurWorld:setBlockAll(x+8, y+5, z+2, 520, 0)
	CurWorld:setBlockAll(x+8, y+5, z+3, 520, 0)
	CurWorld:setBlockAll(x+8, y+5, z+8, 520, 0)
	CurWorld:setBlockAll(x+8, y+5, z+9, 520, 0)
	CurWorld:setBlockAll(x+8, y+5, z+10, 520, 0)
	CurWorld:setBlockAll(x+9, y+6, z+2, 520, 0)
	CurWorld:setBlockAll(x+9, y+6, z+3, 520, 0)
	for k = 7, 10 do
		CurWorld:setBlockAll(x+9, y+6, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+10, y+6, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+11, y+5, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+12, y+4, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+13, y+3, z+k, 520, 1)
	end
	CurWorld:setBlockAll(x+11, y+3, z+8, 298, 1)
	CurWorld:setBlockAll(x+12, y+1, z+8, 812, 1)
	CurWorld:setBlockAll(x+12, y+2, z+8, 812, 5)
	CurWorld:setBlockAll(x+13, y+0, z+8, 529, 1)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3022, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Residence_North(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for k = 7, 12 do
		CurWorld:setBlockAll(x+1, y+0, z+k, 505, 0)
	end
	for k = 7, 12 do
		CurWorld:setBlockAll(x+1, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+1, y+2, z+7, 505, 0)
	CurWorld:setBlockAll(x+1, y+2, z+12, 505, 0)
	for k = 7, 12 do
		CurWorld:setBlockAll(x+1, y+3, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+0, z+7, 505, 0)
	for i = 2, 9 do
		CurWorld:setBlockAll(x+i, y+0, z+12, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+1, z+7, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+12, 505, 0)
	for i = 3, 9 do
		for j = 0, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+2, 505, 0)
		end
	end
	for j = 0, 1 do
		for k = 3, 7 do
			CurWorld:setBlockAll(x+3, y+j, z+k, 505, 0)
		end
	end
	for k = 3, 6 do
		CurWorld:setBlockAll(x+3, y+3, z+k, 505, 0)
	end
	for i = 4, 9 do
		CurWorld:setBlockAll(x+i, y+1, z+12, 505, 0)
	end
	for j = 0, 1 do
		for k = 3, 11 do
			CurWorld:setBlockAll(x+9, y+j, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+9, y+2, z+12, 505, 0)
	for k = 3, 12 do
		CurWorld:setBlockAll(x+9, y+3, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+1, y+2, z+8, 200, 0)
	CurWorld:setBlockAll(x+1, y+2, z+11, 200, 0)
	CurWorld:setBlockAll(x+3, y+2, z+3, 200, 0)
	CurWorld:setBlockAll(x+3, y+2, z+6, 200, 0)
	CurWorld:setBlockAll(x+5, y+2, z+12, 200, 0)
	CurWorld:setBlockAll(x+5, y+4, z+2, 200, 0)
	CurWorld:setBlockAll(x+7, y+2, z+12, 200, 0)
	CurWorld:setBlockAll(x+7, y+4, z+2, 200, 0)
	CurWorld:setBlockAll(x+9, y+2, z+3, 200, 0)
	CurWorld:setBlockAll(x+9, y+2, z+6, 200, 0)
	CurWorld:setBlockAll(x+9, y+2, z+8, 200, 0)
	CurWorld:setBlockAll(x+9, y+2, z+11, 200, 0)
	CurWorld:setBlockAll(x+1, y+2, z+9, 649, 0)
	CurWorld:setBlockAll(x+1, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+3, y+2, z+4, 649, 0)
	CurWorld:setBlockAll(x+3, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+12, 649, 0)
	CurWorld:setBlockAll(x+6, y+4, z+2, 649, 0)
	CurWorld:setBlockAll(x+9, y+2, z+4, 649, 0)
	CurWorld:setBlockAll(x+9, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+9, y+2, z+9, 649, 0)
	CurWorld:setBlockAll(x+9, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+1, y+3, z+6, 520, 2)
	CurWorld:setBlockAll(x+1, y+4, z+7, 520, 2)
	CurWorld:setBlockAll(x+1, y+5, z+8, 520, 2)
	for i = 1, 4 do
		CurWorld:setBlockAll(x+i, y+6, z+9, 520, 2)
	end
	CurWorld:setBlockAll(x+2, y+3, z+6, 520, 2)
	CurWorld:setBlockAll(x+2, y+4, z+7, 520, 2)
	CurWorld:setBlockAll(x+2, y+5, z+8, 520, 2)
	CurWorld:setBlockAll(x+3, y+4, z+7, 520, 2)
	CurWorld:setBlockAll(x+3, y+5, z+8, 520, 2)
	CurWorld:setBlockAll(x+8, y+5, z+8, 520, 2)
	CurWorld:setBlockAll(x+8, y+6, z+9, 520, 2)
	CurWorld:setBlockAll(x+9, y+4, z+7, 520, 2)
	CurWorld:setBlockAll(x+9, y+5, z+8, 520, 2)
	CurWorld:setBlockAll(x+9, y+6, z+9, 520, 2)
	for i = 1, 9 do
		CurWorld:setBlockAll(x+i, y+3, z+13, 520, 3)
	end
	for i = 1, 9 do
		CurWorld:setBlockAll(x+i, y+4, z+12, 520, 3)
	end
	for i = 1, 9 do
		CurWorld:setBlockAll(x+i, y+5, z+11, 520, 3)
	end
	for i = 1, 9 do
		CurWorld:setBlockAll(x+i, y+6, z+10, 520, 3)
	end
	for i = 1, 4 do
		CurWorld:setBlockAll(x+i, y+4, z+8, 206, 0)
	end
	CurWorld:setBlockAll(x+1, y+4, z+9, 206, 0)
	CurWorld:setBlockAll(x+1, y+4, z+10, 206, 0)
	for i = 1, 9 do
		CurWorld:setBlockAll(x+i, y+4, z+11, 206, 0)
	end
	for i = 1, 9 do
		for k = 9, 10 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 206, 0)
		end
	end
	for i = 2, 8 do
		for k = 8, 11 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+12, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+7, 206, 0)
	for i = 2, 8 do
		CurWorld:setBlockAll(x+i, y+3, z+12, 206, 0)
	end
	CurWorld:setBlockAll(x+3, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+7, 206, 0)
	for i = 4, 8 do
		for k = 3, 7 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+4, y+2, z+12, 206, 0)
	for k = 2, 7 do
		CurWorld:setBlockAll(x+4, y+4, z+k, 206, 0)
	end
	for k = 2, 8 do
		CurWorld:setBlockAll(x+5, y+5, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+5, y+6, z+9, 206, 0)
	CurWorld:setBlockAll(x+6, y+5, z+2, 206, 0)
	for k = 2, 9 do
		CurWorld:setBlockAll(x+6, y+6, z+k, 206, 0)
	end
	for k = 2, 8 do
		CurWorld:setBlockAll(x+7, y+5, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+7, y+6, z+9, 206, 0)
	CurWorld:setBlockAll(x+8, y+2, z+12, 206, 0)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+8, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+9, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+9, y+4, z+8, 206, 0)
	CurWorld:setBlockAll(x+9, y+4, z+9, 206, 0)
	CurWorld:setBlockAll(x+9, y+4, z+10, 206, 0)
	for k = 2, 5 do
		CurWorld:setBlockAll(x+2, y+3, z+k, 520, 0)
	end
	for k = 2, 6 do
		CurWorld:setBlockAll(x+3, y+4, z+k, 520, 0)
	end
	for k = 2, 8 do
		CurWorld:setBlockAll(x+4, y+5, z+k, 520, 0)
	end
	for k = 2, 8 do
		CurWorld:setBlockAll(x+5, y+6, z+k, 520, 0)
	end
	CurWorld:setBlockAll(x+3, y+0, z+13, 529, 3)
	CurWorld:setBlockAll(x+3, y+1, z+12, 812, 3)
	CurWorld:setBlockAll(x+3, y+2, z+12, 812, 5)
	CurWorld:setBlockAll(x+3, y+3, z+11, 298, 3)
	for k = 2, 8 do
		CurWorld:setBlockAll(x+7, y+6, z+k, 520, 1)
	end
	for k = 2, 7 do
		CurWorld:setBlockAll(x+8, y+5, z+k, 520, 1)
	end
	for k = 2, 6 do
		CurWorld:setBlockAll(x+9, y+4, z+k, 520, 1)
	end
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3022, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Residence_South(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for k = 3, 13 do
		CurWorld:setBlockAll(x+2, y+0, z+k, 505, 0)
	end
	for k = 3, 13 do
		CurWorld:setBlockAll(x+2, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+2, z+3, 505, 0)
	for i = 2, 8 do
		for j = 2, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+13, 505, 0)
		end
	end
	for k = 3, 12 do
		CurWorld:setBlockAll(x+2, y+3, z+k, 505, 0)
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+0, z+3, 505, 0)
	end
	for i = 3, 8 do
		for j = 0, 1 do
			CurWorld:setBlockAll(x+i, y+j, z+13, 505, 0)
		end
	end
	for i = 3, 7 do
		CurWorld:setBlockAll(x+i, y+1, z+3, 505, 0)
	end
	for j = 0, 1 do
		for k = 8, 12 do
			CurWorld:setBlockAll(x+8, y+j, z+k, 505, 0)
		end
	end
	for k = 9, 12 do
		CurWorld:setBlockAll(x+8, y+3, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+9, y+0, z+8, 505, 0)
	CurWorld:setBlockAll(x+9, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+9, y+1, z+8, 505, 0)
	for j = 0, 1 do
		for k = 4, 8 do
			CurWorld:setBlockAll(x+10, y+j, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+10, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+2, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+2, z+8, 505, 0)
	for k = 3, 8 do
		CurWorld:setBlockAll(x+10, y+3, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+2, z+4, 200, 0)
	CurWorld:setBlockAll(x+2, y+2, z+7, 200, 0)
	CurWorld:setBlockAll(x+2, y+2, z+9, 200, 0)
	CurWorld:setBlockAll(x+2, y+2, z+12, 200, 0)
	CurWorld:setBlockAll(x+4, y+2, z+3, 200, 0)
	CurWorld:setBlockAll(x+4, y+4, z+13, 200, 0)
	CurWorld:setBlockAll(x+6, y+2, z+3, 200, 0)
	CurWorld:setBlockAll(x+6, y+4, z+13, 200, 0)
	CurWorld:setBlockAll(x+8, y+2, z+9, 200, 0)
	CurWorld:setBlockAll(x+8, y+2, z+12, 200, 0)
	CurWorld:setBlockAll(x+10, y+2, z+4, 200, 0)
	CurWorld:setBlockAll(x+10, y+2, z+7, 200, 0)
	CurWorld:setBlockAll(x+2, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+2, y+2, z+6, 649, 0)
	CurWorld:setBlockAll(x+2, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+2, y+2, z+11, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+3, 649, 0)
	CurWorld:setBlockAll(x+5, y+4, z+13, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+11, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+6, 649, 0)
	CurWorld:setBlockAll(x+2, y+2, z+8, 206, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+4, 206, 0)
	end
	for i = 2, 3 do
		for k = 5, 7 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 206, 0)
		end
	end
	for i = 2, 10 do
		for k = 5, 6 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 206, 0)
		end
	end
	for i = 3, 9 do
		for k = 4, 7 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	for i = 3, 7 do
		for k = 8, 12 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+3, y+2, z+3, 206, 0)
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+3, z+3, 206, 0)
	end
	for k = 8, 13 do
		CurWorld:setBlockAll(x+3, y+4, z+k, 206, 0)
	end
	for k = 7, 13 do
		CurWorld:setBlockAll(x+4, y+5, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+4, y+6, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+5, z+13, 206, 0)
	for k = 6, 13 do
		CurWorld:setBlockAll(x+5, y+6, z+k, 206, 0)
	end
	for k = 7, 13 do
		CurWorld:setBlockAll(x+6, y+5, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+6, y+6, z+6, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+3, 206, 0)
	for k = 7, 13 do
		CurWorld:setBlockAll(x+7, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+8, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+8, y+3, z+8, 206, 0)
	CurWorld:setBlockAll(x+8, y+4, z+7, 206, 0)
	CurWorld:setBlockAll(x+9, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+9, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+9, y+3, z+8, 206, 0)
	CurWorld:setBlockAll(x+9, y+4, z+7, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+6, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+7, 206, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+3, z+2, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+3, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+4, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+6, z+5, 520, 2)
	end
	CurWorld:setBlockAll(x+2, y+4, z+8, 520, 3)
	CurWorld:setBlockAll(x+2, y+5, z+7, 520, 3)
	CurWorld:setBlockAll(x+2, y+6, z+6, 520, 3)
	CurWorld:setBlockAll(x+3, y+5, z+7, 520, 3)
	CurWorld:setBlockAll(x+3, y+6, z+6, 520, 3)
	for i = 7, 10 do
		CurWorld:setBlockAll(x+i, y+6, z+6, 520, 3)
	end
	CurWorld:setBlockAll(x+8, y+4, z+8, 520, 3)
	CurWorld:setBlockAll(x+8, y+5, z+7, 520, 3)
	CurWorld:setBlockAll(x+9, y+3, z+9, 520, 3)
	CurWorld:setBlockAll(x+9, y+4, z+8, 520, 3)
	CurWorld:setBlockAll(x+9, y+5, z+7, 520, 3)
	CurWorld:setBlockAll(x+10, y+3, z+9, 520, 3)
	CurWorld:setBlockAll(x+10, y+4, z+8, 520, 3)
	CurWorld:setBlockAll(x+10, y+5, z+7, 520, 3)
	for k = 9, 13 do
		CurWorld:setBlockAll(x+2, y+4, z+k, 520, 0)
	end
	for k = 8, 13 do
		CurWorld:setBlockAll(x+3, y+5, z+k, 520, 0)
	end
	for k = 7, 13 do
		CurWorld:setBlockAll(x+4, y+6, z+k, 520, 0)
	end
	for k = 7, 13 do
		CurWorld:setBlockAll(x+6, y+6, z+k, 520, 1)
	end
	for k = 7, 13 do
		CurWorld:setBlockAll(x+7, y+5, z+k, 520, 1)
	end
	for k = 9, 13 do
		CurWorld:setBlockAll(x+8, y+4, z+k, 520, 1)
	end
	for k = 10, 13 do
		CurWorld:setBlockAll(x+9, y+3, z+k, 520, 1)
	end
	CurWorld:setBlockAll(x+8, y+0, z+2, 529, 2)
	CurWorld:setBlockAll(x+8, y+1, z+3, 812, 2)
	CurWorld:setBlockAll(x+8, y+2, z+3, 812, 5)
	CurWorld:setBlockAll(x+8, y+3, z+4, 298, 2)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3022, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Residence_West(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	CurWorld:setBlockAll(x+2, y+0, z+3, 529, 0)
	for k = 1, 9 do
		CurWorld:setBlockAll(x+2, y+3, z+k, 520, 0)
	end
	for k = 1, 9 do
		CurWorld:setBlockAll(x+3, y+4, z+k, 520, 0)
	end
	for k = 1, 9 do
		CurWorld:setBlockAll(x+4, y+5, z+k, 520, 0)
	end
	for k = 1, 9 do
		CurWorld:setBlockAll(x+5, y+6, z+k, 520, 0)
	end
	for i = 3, 8 do
		for j = 0, 1 do
			CurWorld:setBlockAll(x+i, y+j, z+1, 505, 0)
		end
	end
	for k = 2, 9 do
		CurWorld:setBlockAll(x+3, y+0, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+3, y+1, z+2, 505, 0)
	for k = 4, 9 do
		CurWorld:setBlockAll(x+3, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+3, y+2, z+1, 505, 0)
	CurWorld:setBlockAll(x+3, y+2, z+9, 505, 0)
	for i = 3, 8 do
		CurWorld:setBlockAll(x+i, y+3, z+1, 505, 0)
	end
	for i = 3, 13 do
		CurWorld:setBlockAll(x+i, y+3, z+9, 505, 0)
	end
	for i = 4, 13 do
		for j = 0, 1 do
			CurWorld:setBlockAll(x+i, y+j, z+9, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+8, y+0, z+2, 505, 0)
	for i = 8, 13 do
		for j = 0, 1 do
			CurWorld:setBlockAll(x+i, y+j, z+3, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+8, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+8, y+2, z+1, 505, 0)
	for i = 9, 13 do
		CurWorld:setBlockAll(x+i, y+3, z+3, 505, 0)
	end
	for j = 0, 3 do
		for k = 4, 8 do
			CurWorld:setBlockAll(x+13, y+j, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+13, y+2, z+3, 505, 0)
	CurWorld:setBlockAll(x+13, y+2, z+9, 505, 0)
	CurWorld:setBlockAll(x+3, y+1, z+3, 812, 0)
	CurWorld:setBlockAll(x+3, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+4, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+8, 206, 0)
	for k = 2, 8 do
		CurWorld:setBlockAll(x+3, y+3, z+k, 206, 0)
	end
	for i = 4, 7 do
		for k = 2, 8 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	for k = 1, 9 do
		CurWorld:setBlockAll(x+4, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+5, y+4, z+1, 206, 0)
	for i = 5, 13 do
		CurWorld:setBlockAll(x+i, y+4, z+8, 206, 0)
	end
	CurWorld:setBlockAll(x+5, y+4, z+9, 206, 0)
	for i = 5, 6 do
		for k = 1, 9 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+6, y+4, z+1, 206, 0)
	CurWorld:setBlockAll(x+6, y+4, z+9, 206, 0)
	CurWorld:setBlockAll(x+6, y+6, z+5, 206, 0)
	for i = 6, 13 do
		CurWorld:setBlockAll(x+i, y+6, z+6, 206, 0)
	end
	CurWorld:setBlockAll(x+6, y+6, z+7, 206, 0)
	for k = 1, 4 do
		CurWorld:setBlockAll(x+7, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+7, y+4, z+9, 206, 0)
	for i = 7, 13 do
		CurWorld:setBlockAll(x+i, y+5, z+5, 206, 0)
	end
	for i = 7, 13 do
		CurWorld:setBlockAll(x+i, y+5, z+7, 206, 0)
	end
	for i = 8, 12 do
		for k = 4, 8 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+8, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+8, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+8, y+2, z+9, 206, 0)
	CurWorld:setBlockAll(x+8, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+8, y+3, z+3, 206, 0)
	for i = 8, 13 do
		CurWorld:setBlockAll(x+i, y+4, z+4, 206, 0)
	end
	CurWorld:setBlockAll(x+13, y+5, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+3, 812, 5)
	CurWorld:setBlockAll(x+3, y+2, z+5, 200, 0)
	CurWorld:setBlockAll(x+3, y+2, z+7, 200, 0)
	CurWorld:setBlockAll(x+4, y+2, z+1, 200, 0)
	CurWorld:setBlockAll(x+4, y+2, z+9, 200, 0)
	CurWorld:setBlockAll(x+7, y+2, z+1, 200, 0)
	CurWorld:setBlockAll(x+7, y+2, z+9, 200, 0)
	CurWorld:setBlockAll(x+9, y+2, z+3, 200, 0)
	CurWorld:setBlockAll(x+9, y+2, z+9, 200, 0)
	CurWorld:setBlockAll(x+12, y+2, z+3, 200, 0)
	CurWorld:setBlockAll(x+12, y+2, z+9, 200, 0)
	CurWorld:setBlockAll(x+13, y+4, z+5, 200, 0)
	CurWorld:setBlockAll(x+13, y+4, z+7, 200, 0)
	CurWorld:setBlockAll(x+3, y+2, z+6, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+1, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+9, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+1, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+9, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+3, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+9, 649, 0)
	CurWorld:setBlockAll(x+11, y+2, z+3, 649, 0)
	CurWorld:setBlockAll(x+11, y+2, z+9, 649, 0)
	CurWorld:setBlockAll(x+13, y+4, z+6, 649, 0)
	CurWorld:setBlockAll(x+4, y+3, z+3, 298, 0)
	for k = 1, 4 do
		CurWorld:setBlockAll(x+6, y+6, z+k, 520, 1)
	end
	CurWorld:setBlockAll(x+6, y+6, z+8, 520, 1)
	CurWorld:setBlockAll(x+6, y+6, z+9, 520, 1)
	CurWorld:setBlockAll(x+7, y+5, z+1, 520, 1)
	CurWorld:setBlockAll(x+7, y+5, z+2, 520, 1)
	CurWorld:setBlockAll(x+7, y+5, z+3, 520, 1)
	CurWorld:setBlockAll(x+7, y+5, z+8, 520, 1)
	CurWorld:setBlockAll(x+7, y+5, z+9, 520, 1)
	CurWorld:setBlockAll(x+8, y+4, z+1, 520, 1)
	CurWorld:setBlockAll(x+8, y+4, z+2, 520, 1)
	CurWorld:setBlockAll(x+8, y+4, z+3, 520, 1)
	CurWorld:setBlockAll(x+8, y+4, z+9, 520, 1)
	CurWorld:setBlockAll(x+9, y+3, z+1, 520, 1)
	CurWorld:setBlockAll(x+9, y+3, z+2, 520, 1)
	for i = 7, 13 do
		CurWorld:setBlockAll(x+i, y+5, z+4, 520, 2)
	end
	for i = 7, 13 do
		CurWorld:setBlockAll(x+i, y+6, z+5, 520, 2)
	end
	for i = 9, 13 do
		CurWorld:setBlockAll(x+i, y+4, z+3, 520, 2)
	end
	for i = 10, 13 do
		CurWorld:setBlockAll(x+i, y+3, z+2, 520, 2)
	end
	for i = 7, 13 do
		CurWorld:setBlockAll(x+i, y+6, z+7, 520, 3)
	end
	for i = 8, 13 do
		CurWorld:setBlockAll(x+i, y+5, z+8, 520, 3)
	end
	for i = 9, 13 do
		CurWorld:setBlockAll(x+i, y+4, z+9, 520, 3)
	end
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3022, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Library_East(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+2, y+5, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+3, y+6, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+4, y+7, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+5, y+8, z+k, 520, 0)
	end
	for i = 3, 8 do
		for k = 2, 10 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+3, y+1, z+k, 505, 0)
	end
	for j = 2, 5 do
		CurWorld:setBlockAll(x+3, y+j, z+2, 505, 0)
	end
	for j = 2, 5 do
		CurWorld:setBlockAll(x+3, y+j, z+10, 505, 0)
	end
	for i = 3, 8 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 505, 0)
		end
	end
	for i = 4, 8 do
		CurWorld:setBlockAll(x+i, y+1, z+2, 505, 0)
	end
	for i = 4, 8 do
		CurWorld:setBlockAll(x+i, y+1, z+10, 505, 0)
	end
	for i = 4, 8 do
		CurWorld:setBlockAll(x+i, y+5, z+2, 505, 0)
	end
	for i = 4, 8 do
		CurWorld:setBlockAll(x+i, y+5, z+10, 505, 0)
	end
	for i = 4, 7 do
		for k = 2, 10 do
			CurWorld:setBlockAll(x+i, y+6, z+k, 505, 0)
		end
	end
	for i = 5, 6 do
		for k = 2, 10 do
			CurWorld:setBlockAll(x+i, y+7, z+k, 505, 0)
		end
	end
	for k = 3, 8 do
		CurWorld:setBlockAll(x+8, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+8, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+8, y+2, z+10, 505, 0)
	CurWorld:setBlockAll(x+8, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+8, y+3, z+10, 505, 0)
	CurWorld:setBlockAll(x+8, y+4, z+2, 505, 0)
	CurWorld:setBlockAll(x+8, y+4, z+10, 505, 0)
	CurWorld:setBlockAll(x+3, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+9, 206, 0)
	for j = 3, 4 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+3, y+j, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+4, y+1, z+3, 206, 0)
	CurWorld:setBlockAll(x+4, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+4, y+2, z+10, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+10, 206, 0)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+4, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+5, y+4, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+4, z+10, 206, 0)
	CurWorld:setBlockAll(x+6, y+4, z+2, 206, 0)
	CurWorld:setBlockAll(x+6, y+4, z+10, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+10, 206, 0)
	CurWorld:setBlockAll(x+7, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+7, y+3, z+10, 206, 0)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+7, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+8, y+2, z+3, 206, 0)
	for j = 2, 4 do
		for k = 7, 8 do
			CurWorld:setBlockAll(x+8, y+j, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+8, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+8, y+3, z+9, 206, 0)
	for k = 3, 6 do
		CurWorld:setBlockAll(x+8, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+8, y+4, z+9, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+4, 649, 0)
	CurWorld:setBlockAll(x+3, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+3, y+2, z+7, 649, 0)
	CurWorld:setBlockAll(x+3, y+2, z+8, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+5, y+3, z+2, 649, 0)
	CurWorld:setBlockAll(x+5, y+3, z+10, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+6, y+3, z+2, 649, 0)
	CurWorld:setBlockAll(x+6, y+3, z+10, 649, 0)
	for j = 2, 3 do
		for k = 4, 6 do
			CurWorld:setBlockAll(x+8, y+j, z+k, 649, 0)
		end
	end
	for k = 4, 7 do
		CurWorld:setBlockAll(x+4, y+1, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+6, y+8, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+7, y+7, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+8, y+6, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+9, y+5, z+k, 520, 1)
	end
	for k = 3, 9 do
		CurWorld:setBlockAll(x+4, y+3, z+k, 820, 2)
	end
	CurWorld:setBlockAll(x+5, y+1, z+3, 520, 3)
	CurWorld:setBlockAll(x+5, y+1, z+4, 534, 3)
	CurWorld:setBlockAll(x+5, y+1, z+6, 534, 1)
	CurWorld:setBlockAll(x+5, y+2, z+4, 621, 9)
	CurWorld:setBlockAll(x+5, y+2, z+6, 621, 9)
	CurWorld:setBlockAll(x+7, y+1, z+3, 797, 1)
	CurWorld:setBlockAll(x+8, y+1, z+9, 812, 1)
	CurWorld:setBlockAll(x+8, y+2, z+9, 812, 5)
	CurWorld:setBlockAll(x+9, y+0, z+9, 529, 1)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3020, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Library_North(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 2, 10 do
		for k = 3, 8 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+1, z+3, 505, 0)
	end
	for k = 4, 8 do
		CurWorld:setBlockAll(x+2, y+1, z+k, 505, 0)
	end
	for j = 2, 5 do
		CurWorld:setBlockAll(x+2, y+j, z+3, 505, 0)
	end
	for j = 2, 5 do
		CurWorld:setBlockAll(x+2, y+j, z+8, 505, 0)
	end
	for i = 2, 10 do
		for j = 5, 6 do
			for k = 4, 7 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 505, 0)
			end
		end
	end
	for i = 2, 10 do
		for k = 5, 6 do
			CurWorld:setBlockAll(x+i, y+7, z+k, 505, 0)
		end
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+3, 505, 0)
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+8, 505, 0)
	end
	for i = 4, 10 do
		CurWorld:setBlockAll(x+i, y+1, z+8, 505, 0)
	end
	for k = 4, 7 do
		CurWorld:setBlockAll(x+10, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+10, y+2, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+2, z+8, 505, 0)
	CurWorld:setBlockAll(x+10, y+3, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+3, z+8, 505, 0)
	CurWorld:setBlockAll(x+10, y+4, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+4, z+8, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+4, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+7, 206, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+4, 206, 0)
	end
	CurWorld:setBlockAll(x+2, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+4, z+6, 206, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+7, 206, 0)
	end
	CurWorld:setBlockAll(x+3, y+2, z+3, 206, 0)
	for i = 3, 9 do
		for j = 3, 4 do
			CurWorld:setBlockAll(x+i, y+j, z+3, 206, 0)
		end
	end
	for i = 3, 5 do
		for j = 3, 4 do
			CurWorld:setBlockAll(x+i, y+j, z+8, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+4, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+5, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+3, 206, 0)
	for i = 6, 9 do
		CurWorld:setBlockAll(x+i, y+4, z+8, 206, 0)
	end
	CurWorld:setBlockAll(x+9, y+1, z+4, 206, 0)
	CurWorld:setBlockAll(x+9, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+9, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+9, y+3, z+8, 206, 0)
	CurWorld:setBlockAll(x+10, y+2, z+4, 206, 0)
	CurWorld:setBlockAll(x+10, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+10, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+10, y+3, z+7, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+6, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+2, y+2, z+6, 649, 0)
	CurWorld:setBlockAll(x+2, y+3, z+5, 649, 0)
	CurWorld:setBlockAll(x+2, y+3, z+6, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+3, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+3, 649, 0)
	for i = 6, 8 do
		for j = 2, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+8, 649, 0)
		end
	end
	CurWorld:setBlockAll(x+7, y+2, z+3, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+3, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+6, 649, 0)
	CurWorld:setBlockAll(x+10, y+3, z+5, 649, 0)
	CurWorld:setBlockAll(x+10, y+3, z+6, 649, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+2, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+6, z+3, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+7, z+4, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+8, z+5, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+9, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+6, z+8, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+7, z+7, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+8, z+6, 520, 3)
	end
	for i = 5, 8 do
		CurWorld:setBlockAll(x+i, y+1, z+4, 520, 3)
	end
	CurWorld:setBlockAll(x+3, y+0, z+9, 529, 3)
	CurWorld:setBlockAll(x+3, y+1, z+8, 812, 3)
	CurWorld:setBlockAll(x+3, y+2, z+8, 812, 5)
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+3, z+4, 820, 2)
	end
	CurWorld:setBlockAll(x+6, y+1, z+5, 534, 1)
	CurWorld:setBlockAll(x+6, y+2, z+5, 621, 9)
	CurWorld:setBlockAll(x+8, y+2, z+5, 621, 9)
	CurWorld:setBlockAll(x+8, y+1, z+5, 534, 3)
	CurWorld:setBlockAll(x+9, y+1, z+5, 520, 0)
	CurWorld:setBlockAll(x+9, y+1, z+7, 797, 1)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3020, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Library_South(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 2, 10 do
		for k = 3, 8 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for i = 2, 8 do
		CurWorld:setBlockAll(x+i, y+1, z+3, 505, 0)
	end
	for k = 4, 8 do
		CurWorld:setBlockAll(x+2, y+1, z+k, 505, 0)
	end
	for j = 2, 5 do
		CurWorld:setBlockAll(x+2, y+j, z+3, 505, 0)
	end
	for j = 2, 5 do
		CurWorld:setBlockAll(x+2, y+j, z+8, 505, 0)
	end
	for i = 2, 10 do
		for j = 5, 6 do
			for k = 4, 7 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 505, 0)
			end
		end
	end
	for i = 2, 10 do
		for k = 5, 6 do
			CurWorld:setBlockAll(x+i, y+7, z+k, 505, 0)
		end
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+1, z+8, 505, 0)
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+3, 505, 0)
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+8, 505, 0)
	end
	for k = 3, 7 do
		CurWorld:setBlockAll(x+10, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+10, y+2, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+2, z+8, 505, 0)
	CurWorld:setBlockAll(x+10, y+3, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+3, z+8, 505, 0)
	CurWorld:setBlockAll(x+10, y+4, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+4, z+8, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+4, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+7, 206, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+4, 206, 0)
	end
	CurWorld:setBlockAll(x+2, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+4, z+6, 206, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+7, 206, 0)
	end
	CurWorld:setBlockAll(x+3, y+1, z+7, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+3, 206, 0)
	for i = 3, 9 do
		for j = 3, 4 do
			CurWorld:setBlockAll(x+i, y+j, z+8, 206, 0)
		end
	end
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+4, z+3, 206, 0)
	end
	CurWorld:setBlockAll(x+6, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+7, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+8, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+8, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+9, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+9, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+10, y+2, z+4, 206, 0)
	CurWorld:setBlockAll(x+10, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+10, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+10, y+3, z+7, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+6, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+2, y+2, z+6, 649, 0)
	CurWorld:setBlockAll(x+2, y+3, z+5, 649, 0)
	CurWorld:setBlockAll(x+2, y+3, z+6, 649, 0)
	for i = 4, 6 do
		for j = 2, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+3, 649, 0)
		end
	end
	CurWorld:setBlockAll(x+4, y+2, z+8, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+8, 649, 0)
	CurWorld:setBlockAll(x+7, y+2, z+8, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+8, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+6, 649, 0)
	CurWorld:setBlockAll(x+10, y+3, z+5, 649, 0)
	CurWorld:setBlockAll(x+10, y+3, z+6, 649, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+2, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+6, z+3, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+7, z+4, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+8, z+5, 520, 2)
	end
	for i = 4, 7 do
		CurWorld:setBlockAll(x+i, y+1, z+7, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+9, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+6, z+8, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+7, z+7, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+8, z+6, 520, 3)
	end
	CurWorld:setBlockAll(x+3, y+1, z+4, 797, 1)
	CurWorld:setBlockAll(x+3, y+1, z+6, 520, 1)
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+3, z+7, 820, 2)
	end
	CurWorld:setBlockAll(x+4, y+1, z+6, 534, 3)
	CurWorld:setBlockAll(x+4, y+2, z+6, 621, 9)
	CurWorld:setBlockAll(x+6, y+2, z+6, 621, 9)
	CurWorld:setBlockAll(x+6, y+1, z+6, 534, 1)
	CurWorld:setBlockAll(x+9, y+0, z+2, 529, 2)
	CurWorld:setBlockAll(x+9, y+1, z+3, 812, 2)
	CurWorld:setBlockAll(x+9, y+2, z+3, 812, 5)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3020, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Library_West(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	CurWorld:setBlockAll(x+2, y+0, z+3, 529, 0)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+2, y+5, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+3, y+6, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+4, y+7, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+5, y+8, z+k, 520, 0)
	end
	for k = 5, 8 do
		CurWorld:setBlockAll(x+7, y+1, z+k, 520, 0)
	end
	for i = 3, 8 do
		for k = 2, 10 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for i = 3, 8 do
		CurWorld:setBlockAll(x+i, y+1, z+2, 505, 0)
	end
	for k = 4, 10 do
		CurWorld:setBlockAll(x+3, y+1, z+k, 505, 0)
	end
	for j = 2, 5 do
		CurWorld:setBlockAll(x+3, y+j, z+2, 505, 0)
	end
	for j = 2, 5 do
		CurWorld:setBlockAll(x+3, y+j, z+10, 505, 0)
	end
	for i = 3, 8 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 505, 0)
		end
	end
	for i = 4, 8 do
		CurWorld:setBlockAll(x+i, y+1, z+10, 505, 0)
	end
	for i = 4, 8 do
		CurWorld:setBlockAll(x+i, y+5, z+2, 505, 0)
	end
	for i = 4, 8 do
		CurWorld:setBlockAll(x+i, y+5, z+10, 505, 0)
	end
	for i = 4, 7 do
		for k = 2, 10 do
			CurWorld:setBlockAll(x+i, y+6, z+k, 505, 0)
		end
	end
	for i = 5, 6 do
		for k = 2, 10 do
			CurWorld:setBlockAll(x+i, y+7, z+k, 505, 0)
		end
	end
	for k = 3, 9 do
		CurWorld:setBlockAll(x+8, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+8, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+8, y+2, z+10, 505, 0)
	CurWorld:setBlockAll(x+8, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+8, y+3, z+10, 505, 0)
	CurWorld:setBlockAll(x+8, y+4, z+2, 505, 0)
	CurWorld:setBlockAll(x+8, y+4, z+10, 505, 0)
	CurWorld:setBlockAll(x+3, y+1, z+3, 812, 0)
	CurWorld:setBlockAll(x+3, y+2, z+3, 812, 5)
	for j = 2, 4 do
		for k = 4, 5 do
			CurWorld:setBlockAll(x+3, y+j, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+3, y+2, z+9, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+9, 206, 0)
	CurWorld:setBlockAll(x+3, y+4, z+3, 206, 0)
	for i = 3, 4 do
		for k = 6, 9 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+4, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+4, y+2, z+10, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+10, 206, 0)
	for i = 4, 7 do
		CurWorld:setBlockAll(x+i, y+4, z+2, 206, 0)
	end
	CurWorld:setBlockAll(x+4, y+4, z+3, 206, 0)
	CurWorld:setBlockAll(x+4, y+4, z+4, 206, 0)
	CurWorld:setBlockAll(x+4, y+4, z+5, 206, 0)
	for i = 4, 7 do
		CurWorld:setBlockAll(x+i, y+4, z+10, 206, 0)
	end
	CurWorld:setBlockAll(x+7, y+1, z+9, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+10, 206, 0)
	CurWorld:setBlockAll(x+7, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+7, y+3, z+10, 206, 0)
	for i = 7, 8 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+8, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+8, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+8, y+2, z+9, 206, 0)
	for k = 3, 9 do
		CurWorld:setBlockAll(x+8, y+3, z+k, 206, 0)
	end
	for j = 2, 3 do
		for k = 6, 8 do
			CurWorld:setBlockAll(x+3, y+j, z+k, 649, 0)
		end
	end
	CurWorld:setBlockAll(x+5, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+5, y+3, z+2, 649, 0)
	CurWorld:setBlockAll(x+5, y+3, z+10, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+6, y+3, z+2, 649, 0)
	CurWorld:setBlockAll(x+6, y+3, z+10, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+4, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+7, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+8, 649, 0)
	CurWorld:setBlockAll(x+4, y+1, z+9, 797, 1)
	CurWorld:setBlockAll(x+6, y+1, z+6, 534, 1)
	CurWorld:setBlockAll(x+6, y+1, z+8, 534, 3)
	CurWorld:setBlockAll(x+6, y+1, z+9, 520, 2)
	CurWorld:setBlockAll(x+6, y+2, z+6, 621, 9)
	CurWorld:setBlockAll(x+6, y+2, z+8, 621, 9)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+6, y+8, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+7, y+7, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+8, y+6, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+9, y+5, z+k, 520, 1)
	end
	for k = 3, 9 do
		CurWorld:setBlockAll(x+7, y+3, z+k, 820, 2)
	end
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3020, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Cottage_East(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 2, 6 do
		for k = 2, 6 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+2, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+3, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+1, z+4, 206, 0)
	CurWorld:setBlockAll(x+2, y+1, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+5, 206, 0)
	CurWorld:setBlockAll(x+3, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+6, 206, 0)
	for i = 3, 5 do
		for k = 3, 4 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+4, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+4, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+6, 206, 0)
	CurWorld:setBlockAll(x+4, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+5, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+3, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+5, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+4, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+6, 649, 0)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+2, 200, 0)
	end
	for k = 3, 6 do
		CurWorld:setBlockAll(x+2, y+4, z+k, 200, 0)
	end
	for i = 3, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+6, 200, 0)
	end
	CurWorld:setBlockAll(x+6, y+4, z+3, 200, 0)
	CurWorld:setBlockAll(x+6, y+4, z+4, 200, 0)
	CurWorld:setBlockAll(x+6, y+4, z+5, 200, 0)
	for k = 2, 6 do
		CurWorld:setBlockAll(x+2, y+5, z+k, 534, 3)
	end
	for j = 1, 4 do
		CurWorld:setBlockAll(x+3, y+j, z+5, 813, 0)
	end
	for i = 3, 6 do
		CurWorld:setBlockAll(x+i, y+5, z+2, 534, 2)
	end
	for k = 3, 6 do
		CurWorld:setBlockAll(x+6, y+5, z+k, 534, 2)
	end
	CurWorld:setBlockAll(x+3, y+5, z+6, 534, 1)
	CurWorld:setBlockAll(x+4, y+5, z+6, 534, 1)
	CurWorld:setBlockAll(x+5, y+5, z+6, 534, 1)
	CurWorld:setBlockAll(x+5, y+3, z+4, 298, 1)
	CurWorld:setBlockAll(x+7, y+0, z+4, 529, 1)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3023, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Cottage_North(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 2, 6 do
		for k = 2, 6 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+2, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+3, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+1, z+4, 206, 0)
	CurWorld:setBlockAll(x+2, y+1, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+5, 206, 0)
	CurWorld:setBlockAll(x+3, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+6, 206, 0)
	for i = 3, 5 do
		for k = 4, 5 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+4, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+6, 206, 0)
	CurWorld:setBlockAll(x+4, y+4, z+3, 206, 0)
	CurWorld:setBlockAll(x+5, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+3, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+4, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+4, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+5, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+4, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+4, 649, 0)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+2, 200, 0)
	end
	for k = 3, 6 do
		CurWorld:setBlockAll(x+2, y+4, z+k, 200, 0)
	end
	for i = 3, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+6, 200, 0)
	end
	CurWorld:setBlockAll(x+6, y+4, z+3, 200, 0)
	CurWorld:setBlockAll(x+6, y+4, z+4, 200, 0)
	CurWorld:setBlockAll(x+6, y+4, z+5, 200, 0)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+5, z+2, 534, 3)
	end
	CurWorld:setBlockAll(x+2, y+5, z+3, 534, 1)
	CurWorld:setBlockAll(x+2, y+5, z+4, 534, 1)
	CurWorld:setBlockAll(x+2, y+5, z+5, 534, 1)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+5, z+6, 534, 2)
	end
	CurWorld:setBlockAll(x+6, y+5, z+3, 534, 2)
	CurWorld:setBlockAll(x+6, y+5, z+4, 534, 2)
	CurWorld:setBlockAll(x+6, y+5, z+5, 534, 2)
	for j = 1, 4 do
		CurWorld:setBlockAll(x+3, y+j, z+3, 813, 2)
	end
	CurWorld:setBlockAll(x+4, y+0, z+7, 529, 3)
	CurWorld:setBlockAll(x+4, y+3, z+5, 298, 3)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3023, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Cottage_South(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 2, 6 do
		for k = 2, 6 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+2, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+3, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+1, z+4, 206, 0)
	CurWorld:setBlockAll(x+2, y+1, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+5, 206, 0)
	CurWorld:setBlockAll(x+3, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+6, 206, 0)
	for i = 3, 5 do
		for k = 3, 4 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+3, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+4, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+6, 206, 0)
	CurWorld:setBlockAll(x+4, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+5, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+3, z+6, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+4, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+5, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+4, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+6, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+4, 649, 0)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+2, 200, 0)
	end
	for k = 3, 6 do
		CurWorld:setBlockAll(x+2, y+4, z+k, 200, 0)
	end
	for i = 3, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+6, 200, 0)
	end
	CurWorld:setBlockAll(x+6, y+4, z+3, 200, 0)
	CurWorld:setBlockAll(x+6, y+4, z+4, 200, 0)
	CurWorld:setBlockAll(x+6, y+4, z+5, 200, 0)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+5, z+2, 534, 2)
	end
	CurWorld:setBlockAll(x+2, y+5, z+3, 534, 2)
	CurWorld:setBlockAll(x+2, y+5, z+4, 534, 2)
	CurWorld:setBlockAll(x+2, y+5, z+5, 534, 2)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+5, z+6, 534, 3)
	end
	CurWorld:setBlockAll(x+4, y+0, z+1, 529, 2)
	CurWorld:setBlockAll(x+4, y+3, z+3, 298, 2)
	for j = 1, 4 do
		CurWorld:setBlockAll(x+5, y+j, z+5, 813, 3)
	end
	CurWorld:setBlockAll(x+6, y+5, z+3, 534, 1)
	CurWorld:setBlockAll(x+6, y+5, z+4, 534, 1)
	CurWorld:setBlockAll(x+6, y+5, z+5, 534, 1)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3024, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Cottage_West(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	CurWorld:setBlockAll(x+1, y+0, z+4, 529, 0)
	for i = 2, 6 do
		for k = 2, 6 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+2, y+3, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+2, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+3, z+2, 505, 0)
	CurWorld:setBlockAll(x+6, y+3, z+6, 505, 0)
	CurWorld:setBlockAll(x+2, y+1, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+1, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+2, y+3, z+5, 206, 0)
	CurWorld:setBlockAll(x+3, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+6, 206, 0)
	for i = 3, 4 do
		for k = 3, 5 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+4, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+4, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+3, z+6, 206, 0)
	CurWorld:setBlockAll(x+5, y+4, z+4, 206, 0)
	CurWorld:setBlockAll(x+5, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+4, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+5, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+6, y+3, z+5, 206, 0)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+2, 200, 0)
	end
	for k = 3, 6 do
		CurWorld:setBlockAll(x+2, y+4, z+k, 200, 0)
	end
	for i = 3, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+6, 200, 0)
	end
	CurWorld:setBlockAll(x+6, y+4, z+3, 200, 0)
	CurWorld:setBlockAll(x+6, y+4, z+4, 200, 0)
	CurWorld:setBlockAll(x+6, y+4, z+5, 200, 0)
	for k = 2, 6 do
		CurWorld:setBlockAll(x+2, y+5, z+k, 534, 2)
	end
	CurWorld:setBlockAll(x+3, y+5, z+6, 534, 2)
	CurWorld:setBlockAll(x+4, y+5, z+6, 534, 2)
	CurWorld:setBlockAll(x+5, y+5, z+6, 534, 2)
	CurWorld:setBlockAll(x+3, y+3, z+4, 298, 0)
	CurWorld:setBlockAll(x+3, y+5, z+2, 534, 1)
	CurWorld:setBlockAll(x+4, y+5, z+2, 534, 1)
	CurWorld:setBlockAll(x+5, y+5, z+2, 534, 1)
	CurWorld:setBlockAll(x+4, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+6, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+4, 649, 0)
	for j = 1, 4 do
		CurWorld:setBlockAll(x+5, y+j, z+3, 813, 1)
	end
	for k = 2, 6 do
		CurWorld:setBlockAll(x+6, y+5, z+k, 534, 3)
	end
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3024, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Butcher_East(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 2, 6 do
		for k = 4, 7 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 101, 0)
		end
	end
	for i = 2, 5 do
		for k = 8, 10 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 101, 0)
		end
	end
	CurWorld:setBlockAll(x+6, y+0, z+9, 101, 0)
	CurWorld:setBlockAll(x+6, y+0, z+10, 101, 0)
	for k = 4, 10 do
		CurWorld:setBlockAll(x+2, y+1, z+k, 534, 3)
	end
	for i = 3, 6 do
		CurWorld:setBlockAll(x+i, y+1, z+4, 534, 3)
	end
	for i = 3, 6 do
		CurWorld:setBlockAll(x+i, y+1, z+10, 534, 3)
	end
	CurWorld:setBlockAll(x+4, y+1, z+6, 822, 0)
	CurWorld:setBlockAll(x+6, y+0, z+8, 505, 0)
	for i = 7, 12 do
		for j = 0, 1 do
			CurWorld:setBlockAll(x+i, y+j, z+2, 505, 0)
		end
	end
	for k = 3, 10 do
		CurWorld:setBlockAll(x+7, y+0, z+k, 505, 0)
	end
	for k = 3, 7 do
		CurWorld:setBlockAll(x+7, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+7, y+1, z+9, 505, 0)
	for i = 7, 12 do
		CurWorld:setBlockAll(x+i, y+1, z+10, 505, 0)
	end
	CurWorld:setBlockAll(x+7, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+7, y+2, z+10, 505, 0)
	for i = 7, 12 do
		CurWorld:setBlockAll(x+i, y+3, z+2, 505, 0)
	end
	for i = 7, 12 do
		CurWorld:setBlockAll(x+i, y+3, z+10, 505, 0)
	end
	for i = 8, 12 do
		CurWorld:setBlockAll(x+i, y+0, z+10, 505, 0)
	end
	for k = 3, 9 do
		CurWorld:setBlockAll(x+12, y+0, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+12, y+1, z+3, 505, 0)
	for k = 5, 9 do
		CurWorld:setBlockAll(x+12, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+12, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+12, y+2, z+10, 505, 0)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+6, y+3, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+7, y+4, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+8, y+5, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+9, y+6, z+k, 520, 0)
	end
	CurWorld:setBlockAll(x+7, y+1, z+8, 812, 1)
	CurWorld:setBlockAll(x+12, y+1, z+4, 812, 1)
	CurWorld:setBlockAll(x+7, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+9, 206, 0)
	for k = 3, 9 do
		CurWorld:setBlockAll(x+7, y+3, z+k, 206, 0)
	end
	for i = 8, 11 do
		for k = 3, 6 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+8, y+0, z+7, 206, 0)
	CurWorld:setBlockAll(x+8, y+0, z+8, 206, 0)
	CurWorld:setBlockAll(x+8, y+0, z+9, 206, 0)
	CurWorld:setBlockAll(x+8, y+1, z+3, 206, 0)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+8, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+9, y+4, z+2, 206, 0)
	CurWorld:setBlockAll(x+9, y+4, z+10, 206, 0)
	for i = 9, 10 do
		for k = 2, 10 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+10, y+4, z+2, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+10, 206, 0)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+11, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+12, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+12, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+12, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+12, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+12, y+2, z+9, 206, 0)
	for k = 3, 9 do
		CurWorld:setBlockAll(x+12, y+3, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+7, y+2, z+4, 649, 0)
	CurWorld:setBlockAll(x+7, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+9, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+9, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+12, y+2, z+7, 649, 0)
	CurWorld:setBlockAll(x+7, y+2, z+8, 812, 5)
	CurWorld:setBlockAll(x+12, y+2, z+4, 812, 5)
	CurWorld:setBlockAll(x+8, y+1, z+4, 520, 1)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+10, y+6, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+11, y+5, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+12, y+4, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+13, y+3, z+k, 520, 1)
	end
	CurWorld:setBlockAll(x+8, y+2, z+2, 200, 0)
	CurWorld:setBlockAll(x+8, y+2, z+10, 200, 0)
	CurWorld:setBlockAll(x+11, y+2, z+2, 200, 0)
	CurWorld:setBlockAll(x+11, y+2, z+10, 200, 0)
	CurWorld:setBlockAll(x+8, y+3, z+8, 298, 0)
	for i = 9, 11 do
		for k = 7, 9 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 506, 2)
		end
	end
	CurWorld:setBlockAll(x+10, y+1, z+8, 506, 2)
	CurWorld:setBlockAll(x+11, y+1, z+8, 506, 2)
	CurWorld:setBlockAll(x+9, y+1, z+3, 520, 3)
	CurWorld:setBlockAll(x+9, y+1, z+4, 534, 1)
	CurWorld:setBlockAll(x+9, y+2, z+4, 621, 9)
	CurWorld:setBlockAll(x+11, y+3, z+4, 298, 1)
	CurWorld:setBlockAll(x+13, y+0, z+4, 529, 1)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3022, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Butcher_North(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 2, 8 do
		for k = 2, 5 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 101, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+0, z+6, 101, 0)
	CurWorld:setBlockAll(x+3, y+0, z+6, 101, 0)
	for i = 5, 8 do
		CurWorld:setBlockAll(x+i, y+0, z+6, 101, 0)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+0, z+7, 505, 0)
	end
	for j = 0, 1 do
		for k = 8, 12 do
			CurWorld:setBlockAll(x+2, y+j, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+1, z+7, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+7, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+12, 505, 0)
	for k = 7, 12 do
		CurWorld:setBlockAll(x+2, y+3, z+k, 505, 0)
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+0, z+12, 505, 0)
	end
	CurWorld:setBlockAll(x+3, y+1, z+7, 505, 0)
	for i = 3, 7 do
		CurWorld:setBlockAll(x+i, y+1, z+12, 505, 0)
	end
	CurWorld:setBlockAll(x+4, y+0, z+6, 505, 0)
	for i = 5, 10 do
		CurWorld:setBlockAll(x+i, y+1, z+7, 505, 0)
	end
	CurWorld:setBlockAll(x+9, y+1, z+12, 505, 0)
	for j = 0, 1 do
		for k = 8, 11 do
			CurWorld:setBlockAll(x+10, y+j, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+10, y+1, z+12, 505, 0)
	CurWorld:setBlockAll(x+10, y+2, z+7, 505, 0)
	CurWorld:setBlockAll(x+10, y+2, z+12, 505, 0)
	for k = 7, 12 do
		CurWorld:setBlockAll(x+10, y+3, z+k, 505, 0)
	end
	for i = 2, 8 do
		CurWorld:setBlockAll(x+i, y+1, z+2, 534, 3)
	end
	for k = 3, 6 do
		CurWorld:setBlockAll(x+2, y+1, z+k, 534, 3)
	end
	for k = 3, 6 do
		CurWorld:setBlockAll(x+8, y+1, z+k, 534, 3)
	end
	CurWorld:setBlockAll(x+2, y+2, z+8, 200, 0)
	CurWorld:setBlockAll(x+2, y+2, z+11, 200, 0)
	CurWorld:setBlockAll(x+10, y+2, z+8, 200, 0)
	CurWorld:setBlockAll(x+10, y+2, z+11, 200, 0)
	CurWorld:setBlockAll(x+2, y+2, z+9, 649, 0)
	CurWorld:setBlockAll(x+2, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+12, 649, 0)
	CurWorld:setBlockAll(x+7, y+2, z+7, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+7, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+9, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+10, 649, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+3, z+6, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+7, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+8, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+6, z+9, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+3, z+13, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+12, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+11, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+6, z+10, 520, 3)
	end
	CurWorld:setBlockAll(x+8, y+1, z+8, 520, 3)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+8, 206, 0)
	end
	CurWorld:setBlockAll(x+2, y+4, z+9, 206, 0)
	CurWorld:setBlockAll(x+2, y+4, z+10, 206, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+11, 206, 0)
	end
	for i = 2, 10 do
		for k = 9, 10 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 206, 0)
		end
	end
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+0, z+8, 206, 0)
	end
	CurWorld:setBlockAll(x+3, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+12, 206, 0)
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+3, z+7, 206, 0)
	end
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+3, z+12, 206, 0)
	end
	CurWorld:setBlockAll(x+4, y+2, z+12, 206, 0)
	CurWorld:setBlockAll(x+5, y+2, z+7, 206, 0)
	for i = 6, 9 do
		for k = 9, 11 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+6, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+12, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+12, 206, 0)
	CurWorld:setBlockAll(x+9, y+1, z+8, 206, 0)
	CurWorld:setBlockAll(x+9, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+9, y+2, z+12, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+9, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+10, 206, 0)
	for i = 3, 5 do
		for k = 9, 11 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 506, 2)
		end
	end
	CurWorld:setBlockAll(x+4, y+1, z+10, 506, 2)
	CurWorld:setBlockAll(x+4, y+1, z+11, 506, 2)
	CurWorld:setBlockAll(x+4, y+1, z+7, 812, 3)
	CurWorld:setBlockAll(x+8, y+1, z+12, 812, 3)
	CurWorld:setBlockAll(x+4, y+2, z+7, 812, 5)
	CurWorld:setBlockAll(x+8, y+2, z+12, 812, 5)
	CurWorld:setBlockAll(x+4, y+3, z+8, 298, 2)
	CurWorld:setBlockAll(x+6, y+1, z+4, 822, 0)
	CurWorld:setBlockAll(x+8, y+0, z+13, 529, 3)
	CurWorld:setBlockAll(x+8, y+1, z+9, 534, 1)
	CurWorld:setBlockAll(x+8, y+2, z+9, 621, 9)
	CurWorld:setBlockAll(x+8, y+3, z+11, 298, 3)
	CurWorld:setBlockAll(x+9, y+1, z+9, 520, 0)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3022, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Butcher_South(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+0, z+3, 505, 0)
	end
	for j = 0, 1 do
		for k = 4, 8 do
			CurWorld:setBlockAll(x+2, y+j, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+3, 505, 0)
	CurWorld:setBlockAll(x+2, y+2, z+8, 505, 0)
	for k = 3, 8 do
		CurWorld:setBlockAll(x+2, y+3, z+k, 505, 0)
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+0, z+8, 505, 0)
	end
	CurWorld:setBlockAll(x+3, y+1, z+3, 505, 0)
	for i = 3, 7 do
		CurWorld:setBlockAll(x+i, y+1, z+8, 505, 0)
	end
	for i = 5, 10 do
		CurWorld:setBlockAll(x+i, y+1, z+3, 505, 0)
	end
	CurWorld:setBlockAll(x+8, y+0, z+9, 505, 0)
	CurWorld:setBlockAll(x+9, y+1, z+8, 505, 0)
	for j = 0, 1 do
		for k = 4, 7 do
			CurWorld:setBlockAll(x+10, y+j, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+10, y+1, z+8, 505, 0)
	CurWorld:setBlockAll(x+10, y+2, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+2, z+8, 505, 0)
	for k = 3, 8 do
		CurWorld:setBlockAll(x+10, y+3, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+2, z+4, 200, 0)
	CurWorld:setBlockAll(x+2, y+2, z+7, 200, 0)
	CurWorld:setBlockAll(x+10, y+2, z+4, 200, 0)
	CurWorld:setBlockAll(x+10, y+2, z+7, 200, 0)
	CurWorld:setBlockAll(x+2, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+2, y+2, z+6, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+8, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+8, 649, 0)
	CurWorld:setBlockAll(x+7, y+2, z+3, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+6, 649, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+3, z+2, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+3, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+4, 520, 2)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+6, z+5, 520, 2)
	end
	CurWorld:setBlockAll(x+4, y+1, z+7, 520, 2)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+3, z+9, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+8, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+7, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+6, z+6, 520, 3)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+4, 206, 0)
	end
	CurWorld:setBlockAll(x+2, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+2, y+4, z+6, 206, 0)
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+7, 206, 0)
	end
	for i = 2, 10 do
		for k = 5, 6 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 206, 0)
		end
	end
	for i = 3, 6 do
		for k = 4, 7 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+3, y+1, z+7, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+8, 206, 0)
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+3, z+3, 206, 0)
	end
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+3, z+8, 206, 0)
	end
	CurWorld:setBlockAll(x+5, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+7, y+0, z+7, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+8, y+0, z+7, 206, 0)
	CurWorld:setBlockAll(x+8, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+9, y+0, z+7, 206, 0)
	CurWorld:setBlockAll(x+9, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+9, y+2, z+8, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+5, 206, 0)
	CurWorld:setBlockAll(x+10, y+4, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+1, z+6, 520, 1)
	CurWorld:setBlockAll(x+4, y+0, z+2, 529, 2)
	for i = 4, 7 do
		for k = 9, 13 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 101, 0)
		end
	end
	for i = 8, 10 do
		for k = 10, 13 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 101, 0)
		end
	end
	CurWorld:setBlockAll(x+9, y+0, z+9, 101, 0)
	CurWorld:setBlockAll(x+10, y+0, z+9, 101, 0)
	CurWorld:setBlockAll(x+4, y+1, z+3, 812, 2)
	CurWorld:setBlockAll(x+8, y+1, z+8, 812, 2)
	CurWorld:setBlockAll(x+4, y+1, z+6, 534, 1)
	for k = 9, 13 do
		CurWorld:setBlockAll(x+4, y+1, z+k, 534, 3)
	end
	for i = 5, 10 do
		CurWorld:setBlockAll(x+i, y+1, z+13, 534, 3)
	end
	for k = 9, 12 do
		CurWorld:setBlockAll(x+10, y+1, z+k, 534, 3)
	end
	CurWorld:setBlockAll(x+4, y+2, z+3, 812, 5)
	CurWorld:setBlockAll(x+8, y+2, z+8, 812, 5)
	CurWorld:setBlockAll(x+4, y+2, z+6, 621, 9)
	CurWorld:setBlockAll(x+4, y+3, z+4, 298, 2)
	CurWorld:setBlockAll(x+6, y+1, z+11, 822, 0)
	for i = 7, 9 do
		for k = 4, 6 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 506, 2)
		end
	end
	CurWorld:setBlockAll(x+8, y+1, z+4, 506, 2)
	CurWorld:setBlockAll(x+8, y+1, z+5, 506, 2)
	CurWorld:setBlockAll(x+8, y+3, z+7, 298, 3)

    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3022, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Butcher_West(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	CurWorld:setBlockAll(x+2, y+0, z+8, 529, 0)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+2, y+3, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+3, y+4, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+4, y+5, z+k, 520, 0)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+5, y+6, z+k, 520, 0)
	end
	CurWorld:setBlockAll(x+7, y+1, z+8, 520, 0)
	for i = 3, 8 do
		for j = 0, 1 do
			CurWorld:setBlockAll(x+i, y+j, z+2, 505, 0)
		end
	end
	for k = 3, 10 do
		CurWorld:setBlockAll(x+3, y+0, z+k, 505, 0)
	end
	for k = 3, 7 do
		CurWorld:setBlockAll(x+3, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+3, y+1, z+9, 505, 0)
	for i = 3, 8 do
		CurWorld:setBlockAll(x+i, y+1, z+10, 505, 0)
	end
	CurWorld:setBlockAll(x+3, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+3, y+2, z+10, 505, 0)
	for i = 3, 8 do
		CurWorld:setBlockAll(x+i, y+3, z+2, 505, 0)
	end
	for i = 3, 8 do
		CurWorld:setBlockAll(x+i, y+3, z+10, 505, 0)
	end
	for i = 4, 8 do
		CurWorld:setBlockAll(x+i, y+0, z+10, 505, 0)
	end
	for k = 3, 9 do
		CurWorld:setBlockAll(x+8, y+0, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+8, y+1, z+3, 505, 0)
	for k = 5, 9 do
		CurWorld:setBlockAll(x+8, y+1, z+k, 505, 0)
	end
	CurWorld:setBlockAll(x+8, y+2, z+2, 505, 0)
	CurWorld:setBlockAll(x+8, y+2, z+10, 505, 0)
	CurWorld:setBlockAll(x+9, y+0, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y+1, z+8, 812, 0)
	CurWorld:setBlockAll(x+8, y+1, z+4, 812, 0)
	CurWorld:setBlockAll(x+3, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+4, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+9, 206, 0)
	for k = 3, 9 do
		CurWorld:setBlockAll(x+3, y+3, z+k, 206, 0)
	end
	for i = 4, 7 do
		for k = 6, 9 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 206, 0)
		end
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+4, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+5, y+4, z+2, 206, 0)
	CurWorld:setBlockAll(x+5, y+4, z+10, 206, 0)
	for i = 5, 6 do
		for k = 2, 10 do
			CurWorld:setBlockAll(x+i, y+5, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+6, y+4, z+2, 206, 0)
	CurWorld:setBlockAll(x+6, y+4, z+10, 206, 0)
	CurWorld:setBlockAll(x+7, y+0, z+3, 206, 0)
	CurWorld:setBlockAll(x+7, y+0, z+4, 206, 0)
	CurWorld:setBlockAll(x+7, y+0, z+5, 206, 0)
	CurWorld:setBlockAll(x+7, y+1, z+9, 206, 0)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+7, y+4, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+8, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+8, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+8, y+2, z+6, 206, 0)
	CurWorld:setBlockAll(x+8, y+2, z+9, 206, 0)
	for k = 3, 9 do
		CurWorld:setBlockAll(x+8, y+3, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+3, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+2, 649, 0)
	CurWorld:setBlockAll(x+6, y+2, z+10, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+7, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+8, 649, 0)
	CurWorld:setBlockAll(x+3, y+2, z+8, 812, 5)
	CurWorld:setBlockAll(x+8, y+2, z+4, 812, 5)
	for i = 4, 6 do
		for k = 3, 5 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 506, 2)
		end
	end
	CurWorld:setBlockAll(x+4, y+1, z+4, 506, 2)
	CurWorld:setBlockAll(x+5, y+1, z+4, 506, 2)
	CurWorld:setBlockAll(x+4, y+2, z+2, 200, 0)
	CurWorld:setBlockAll(x+4, y+2, z+10, 200, 0)
	CurWorld:setBlockAll(x+7, y+2, z+2, 200, 0)
	CurWorld:setBlockAll(x+7, y+2, z+10, 200, 0)
	CurWorld:setBlockAll(x+4, y+3, z+8, 298, 0)
	CurWorld:setBlockAll(x+6, y+1, z+8, 534, 1)
	CurWorld:setBlockAll(x+6, y+1, z+9, 520, 2)
	CurWorld:setBlockAll(x+6, y+2, z+8, 621, 9)
	for k = 2, 10 do
		CurWorld:setBlockAll(x+6, y+6, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+7, y+5, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+8, y+4, z+k, 520, 1)
	end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+9, y+3, z+k, 520, 1)
	end
	CurWorld:setBlockAll(x+7, y+3, z+4, 298, 1)
	for i = 9, 13 do
		for k = 2, 3 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 101, 0)
		end
	end
	for i = 9, 13 do
		for k = 5, 8 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 101, 0)
		end
	end
	for i = 10, 13 do
		CurWorld:setBlockAll(x+i, y+0, z+4, 101, 0)
	end
	for i = 9, 13 do
		CurWorld:setBlockAll(x+i, y+1, z+2, 534, 3)
	end
	for i = 9, 13 do
		CurWorld:setBlockAll(x+i, y+1, z+8, 534, 3)
	end
	for k = 3, 7 do
		CurWorld:setBlockAll(x+13, y+1, z+k, 534, 3)
	end
	CurWorld:setBlockAll(x+11, y+1, z+6, 822, 0)

	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3022, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Blacksmith_East(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 1, 10 do
		for k = 1, 7 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for i = 1, 10 do
		for k = 2, 6 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 505, 0)
		end
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+1, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+4, z+7, 505, 0)
	CurWorld:setBlockAll(x+3, y+4, z+7, 505, 0)
	for i = 5, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+7, 505, 0)
	end
	for i = 7, 10 do
		for j = 1, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+1, 505, 0)
		end
	end
	for j = 1, 3 do
		for k = 2, 3 do
			CurWorld:setBlockAll(x+7, y+j, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+7, y+1, z+4, 505, 0)
	CurWorld:setBlockAll(x+8, y+1, z+3, 505, 0)
	for i = 8, 10 do
		for k = 2, 3 do
			CurWorld:setBlockAll(x+i, y+3, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+9, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+10, y+1, z+3, 505, 0)
	for j = 1, 4 do
		CurWorld:setBlockAll(x+1, y+j, z+1, 200, 0)
	end
	for j = 1, 4 do
		CurWorld:setBlockAll(x+1, y+j, z+7, 200, 0)
	end
	for j = 1, 4 do
		CurWorld:setBlockAll(x+4, y+j, z+7, 200, 0)
	end
	for k = 2, 6 do
		CurWorld:setBlockAll(x+1, y+1, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+1, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+1, y+2, z+4, 206, 0)
	CurWorld:setBlockAll(x+1, y+2, z+6, 206, 0)
	for k = 2, 6 do
		CurWorld:setBlockAll(x+1, y+3, z+k, 206, 0)
	end
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+1, z+1, 206, 0)
	end
	CurWorld:setBlockAll(x+2, y+1, z+2, 206, 0)
	for i = 2, 3 do
		for j = 1, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+7, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+2, z+1, 206, 0)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+3, z+1, 206, 0)
	end
	CurWorld:setBlockAll(x+4, y+1, z+5, 206, 0)
	CurWorld:setBlockAll(x+4, y+2, z+1, 206, 0)
	CurWorld:setBlockAll(x+4, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+5, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+6, 206, 0)
	for i = 5, 6 do
		for j = 1, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+4, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+6, y+2, z+1, 206, 0)
	CurWorld:setBlockAll(x+1, y+2, z+3, 649, 0)
	CurWorld:setBlockAll(x+1, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+3, y+2, z+1, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+1, 649, 0)
	for i = 1, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+1, 506, 0)
	end
	for k = 2, 7 do
		CurWorld:setBlockAll(x+1, y+5, z+k, 506, 0)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+7, 506, 0)
	end
	for k = 2, 6 do
		CurWorld:setBlockAll(x+10, y+5, z+k, 506, 0)
	end
	CurWorld:setBlockAll(x+2, y+1, z+3, 520, 1)
	CurWorld:setBlockAll(x+3, y+1, z+2, 520, 3)
	CurWorld:setBlockAll(x+3, y+1, z+3, 534, 1)
	CurWorld:setBlockAll(x+6, y+1, z+7, 534, 1)
	CurWorld:setBlockAll(x+6, y+2, z+7, 534, 1)
	CurWorld:setBlockAll(x+6, y+3, z+7, 534, 1)
	CurWorld:setBlockAll(x+10, y+1, z+7, 534, 1)
	CurWorld:setBlockAll(x+10, y+2, z+7, 534, 1)
	CurWorld:setBlockAll(x+10, y+3, z+7, 534, 1)
	CurWorld:setBlockAll(x+3, y+2, z+3, 621, 9)
	CurWorld:setBlockAll(x+6, y+1, z+2, 801, 0)
    local mgr = CurWorld:getContainerMgr()
    if mgr then
        local chest = mgr:getStorageBox(x+6, y+1, z+2)
        if chest then
            RandomItemsInVillage(chest, templeLoot, 5, x+6, y+1, z+2)
        end
    end
	CurWorld:setBlockAll(x+7, y+0, z+8, 529, 3)
	CurWorld:setBlockAll(x+8, y+0, z+8, 529, 3)
	CurWorld:setBlockAll(x+9, y+0, z+8, 529, 3)
	CurWorld:setBlockAll(x+7, y+2, z+4, 802, 3)
	CurWorld:setBlockAll(x+7, y+3, z+4, 802, 3)
	CurWorld:setBlockAll(x+8, y+1, z+2, 5, 0)
	CurWorld:setBlockAll(x+9, y+1, z+2, 5, 0)
	CurWorld:setBlockAll(x+9, y+1, z+6, 506, 2)
	CurWorld:setBlockAll(x+10, y+2, z+2, 526, 0)
	CurWorld:setBlockAll(x+10, y+2, z+3, 526, 0)
	
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3019, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Blacksmith_North(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 1, 10 do
		for k = 1, 7 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for i = 1, 10 do
		for k = 2, 6 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 505, 0)
		end
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+1, 505, 0)
	end
	CurWorld:setBlockAll(x+2, y+4, z+7, 505, 0)
	CurWorld:setBlockAll(x+3, y+4, z+7, 505, 0)
	for i = 5, 10 do
		CurWorld:setBlockAll(x+i, y+4, z+7, 505, 0)
	end
	for i = 7, 10 do
		for j = 1, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+1, 505, 0)
		end
	end
	for j = 1, 3 do
		for k = 2, 3 do
			CurWorld:setBlockAll(x+7, y+j, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+7, y+1, z+4, 505, 0)
	CurWorld:setBlockAll(x+8, y+1, z+3, 505, 0)
	for i = 8, 10 do
		for k = 2, 3 do
			CurWorld:setBlockAll(x+i, y+3, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+9, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+10, y+1, z+2, 505, 0)
	CurWorld:setBlockAll(x+10, y+1, z+3, 505, 0)
	for j = 1, 4 do
		CurWorld:setBlockAll(x+1, y+j, z+1, 200, 0)
	end
	for j = 1, 4 do
		CurWorld:setBlockAll(x+1, y+j, z+7, 200, 0)
	end
	for j = 1, 4 do
		CurWorld:setBlockAll(x+4, y+j, z+7, 200, 0)
	end
	for k = 2, 6 do
		CurWorld:setBlockAll(x+1, y+1, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+1, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+1, y+2, z+4, 206, 0)
	CurWorld:setBlockAll(x+1, y+2, z+6, 206, 0)
	for k = 2, 6 do
		CurWorld:setBlockAll(x+1, y+3, z+k, 206, 0)
	end
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+1, z+1, 206, 0)
	end
	CurWorld:setBlockAll(x+2, y+1, z+2, 206, 0)
	for i = 2, 3 do
		for j = 1, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+7, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+2, y+2, z+1, 206, 0)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+3, z+1, 206, 0)
	end
	CurWorld:setBlockAll(x+4, y+1, z+5, 206, 0)
	CurWorld:setBlockAll(x+4, y+2, z+1, 206, 0)
	CurWorld:setBlockAll(x+4, y+2, z+5, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+5, 206, 0)
	CurWorld:setBlockAll(x+4, y+3, z+6, 206, 0)
	for i = 5, 6 do
		for j = 1, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+4, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+6, y+2, z+1, 206, 0)
	CurWorld:setBlockAll(x+1, y+2, z+3, 649, 0)
	CurWorld:setBlockAll(x+1, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+3, y+2, z+1, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+1, 649, 0)
	for i = 1, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+1, 506, 0)
	end
	for k = 2, 7 do
		CurWorld:setBlockAll(x+1, y+5, z+k, 506, 0)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+7, 506, 0)
	end
	for k = 2, 6 do
		CurWorld:setBlockAll(x+10, y+5, z+k, 506, 0)
	end
	CurWorld:setBlockAll(x+2, y+1, z+3, 520, 1)
	CurWorld:setBlockAll(x+3, y+1, z+2, 520, 3)
	CurWorld:setBlockAll(x+3, y+1, z+3, 534, 1)
	CurWorld:setBlockAll(x+6, y+1, z+7, 534, 1)
	CurWorld:setBlockAll(x+6, y+2, z+7, 534, 1)
	CurWorld:setBlockAll(x+6, y+3, z+7, 534, 1)
	CurWorld:setBlockAll(x+10, y+1, z+7, 534, 1)
	CurWorld:setBlockAll(x+10, y+2, z+7, 534, 1)
	CurWorld:setBlockAll(x+10, y+3, z+7, 534, 1)
	CurWorld:setBlockAll(x+3, y+2, z+3, 621, 9)
	CurWorld:setBlockAll(x+6, y+1, z+2, 801, 0)
	
    local mgr = CurWorld:getContainerMgr()
    if mgr then
        local chest = mgr:getStorageBox(x+6, y+1, z+2)
        if chest then
            RandomItemsInVillage(chest, templeLoot, 5, x+6, y+1, z+2)
        end
    end
	CurWorld:setBlockAll(x+7, y+0, z+8, 529, 3)
	CurWorld:setBlockAll(x+8, y+0, z+8, 529, 3)
	CurWorld:setBlockAll(x+9, y+0, z+8, 529, 3)
	CurWorld:setBlockAll(x+7, y+2, z+4, 802, 3)
	CurWorld:setBlockAll(x+7, y+3, z+4, 802, 3)
	CurWorld:setBlockAll(x+8, y+1, z+2, 5, 0)
	CurWorld:setBlockAll(x+9, y+1, z+2, 5, 0)
	CurWorld:setBlockAll(x+9, y+1, z+6, 506, 2)
	CurWorld:setBlockAll(x+10, y+2, z+2, 526, 0)
	CurWorld:setBlockAll(x+10, y+2, z+3, 526, 0)

    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3019, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Blacksmith_South(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 1, 10 do
		for k = 1, 7 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for i = 1, 4 do
		CurWorld:setBlockAll(x+i, y+1, z+5, 505, 0)
	end
	CurWorld:setBlockAll(x+1, y+1, z+6, 505, 0)
	for i = 1, 4 do
		for j = 1, 4 do
			CurWorld:setBlockAll(x+i, y+j, z+7, 505, 0)
		end
	end
	for i = 1, 4 do
		for j = 3, 4 do
			for k = 5, 6 do
				CurWorld:setBlockAll(x+i, y+j, z+k, 505, 0)
			end
		end
	end
	for i = 1, 6 do
		for k = 1, 4 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+4, y+1, z+4, 505, 0)
	CurWorld:setBlockAll(x+4, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y+2, z+5, 505, 0)
	CurWorld:setBlockAll(x+4, y+2, z+6, 505, 0)
	for i = 5, 10 do
		for k = 5, 6 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 505, 0)
		end
	end
	for i = 5, 9 do
		CurWorld:setBlockAll(x+i, y+4, z+7, 505, 0)
	end
	for i = 7, 10 do
		for k = 2, 4 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+8, y+4, z+1, 505, 0)
	CurWorld:setBlockAll(x+9, y+4, z+1, 505, 0)
	CurWorld:setBlockAll(x+1, y+1, z+1, 534, 1)
	CurWorld:setBlockAll(x+1, y+2, z+1, 534, 1)
	CurWorld:setBlockAll(x+1, y+3, z+1, 534, 1)
	CurWorld:setBlockAll(x+5, y+1, z+1, 534, 1)
	CurWorld:setBlockAll(x+5, y+2, z+1, 534, 1)
	CurWorld:setBlockAll(x+5, y+3, z+1, 534, 1)
	CurWorld:setBlockAll(x+8, y+1, z+5, 534, 1)
	CurWorld:setBlockAll(x+1, y+2, z+5, 526, 1)
	CurWorld:setBlockAll(x+1, y+2, z+6, 526, 1)
	for i = 1, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+1, 506, 0)
	end
	for k = 2, 7 do
		CurWorld:setBlockAll(x+1, y+5, z+k, 506, 0)
	end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+5, z+7, 506, 0)
	end
	for k = 2, 6 do
		CurWorld:setBlockAll(x+10, y+5, z+k, 506, 0)
	end
	CurWorld:setBlockAll(x+2, y+0, z+0, 529, 2)
	CurWorld:setBlockAll(x+3, y+0, z+0, 529, 2)
	CurWorld:setBlockAll(x+4, y+0, z+0, 529, 2)
	CurWorld:setBlockAll(x+2, y+1, z+2, 506, 2)
	CurWorld:setBlockAll(x+2, y+1, z+6, 5, 0)
	CurWorld:setBlockAll(x+3, y+1, z+6, 5, 0)
	CurWorld:setBlockAll(x+4, y+2, z+4, 802, 2)
	CurWorld:setBlockAll(x+4, y+3, z+4, 802, 2)
	for i = 5, 6 do
		for j = 1, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+4, 206, 0)
		end
	end
	for i = 5, 9 do
		CurWorld:setBlockAll(x+i, y+1, z+7, 206, 0)
	end
	CurWorld:setBlockAll(x+5, y+2, z+7, 206, 0)
	for i = 5, 9 do
		CurWorld:setBlockAll(x+i, y+3, z+7, 206, 0)
	end
	CurWorld:setBlockAll(x+7, y+1, z+3, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+3, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+7, 206, 0)
	CurWorld:setBlockAll(x+7, y+3, z+2, 206, 0)
	CurWorld:setBlockAll(x+7, y+3, z+3, 206, 0)
	for i = 8, 9 do
		for j = 1, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+1, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+9, y+1, z+6, 206, 0)
	CurWorld:setBlockAll(x+9, y+2, z+7, 206, 0)
	for k = 2, 6 do
		CurWorld:setBlockAll(x+10, y+1, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+10, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+10, y+2, z+4, 206, 0)
	CurWorld:setBlockAll(x+10, y+2, z+6, 206, 0)
	for k = 2, 6 do
		CurWorld:setBlockAll(x+10, y+3, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+5, y+1, z+6, 801, 1)
    local mgr = CurWorld:getContainerMgr()
    if mgr then
        local chest = mgr:getStorageBox(x+5, y+1, z+6)
        if chest then
            RandomItemsInVillage(chest, templeLoot, 5, x+5, y+1, z+6)
        end
    end
	CurWorld:setBlockAll(x+6, y+2, z+7, 649, 0)
	CurWorld:setBlockAll(x+8, y+2, z+7, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+3, 649, 0)
	CurWorld:setBlockAll(x+10, y+2, z+5, 649, 0)
	for j = 1, 4 do
		CurWorld:setBlockAll(x+7, y+j, z+1, 200, 0)
	end
	for j = 1, 4 do
		CurWorld:setBlockAll(x+10, y+j, z+1, 200, 0)
	end
	for j = 1, 4 do
		CurWorld:setBlockAll(x+10, y+j, z+7, 200, 0)
	end
	CurWorld:setBlockAll(x+8, y+1, z+6, 520, 2)
	CurWorld:setBlockAll(x+8, y+2, z+5, 621, 9)
	CurWorld:setBlockAll(x+9, y+1, z+5, 520, 0)

    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3019, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function Blacksmith_West(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	CurWorld:setBlockAll(x+0, y+0, z+7, 529, 0)
	CurWorld:setBlockAll(x+0, y+0, z+8, 529, 0)
	CurWorld:setBlockAll(x+0, y+0, z+9, 529, 0)
	for i = 1, 7 do
		for k = 1, 10 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 505, 0)
		end
	end
	for i = 1, 7 do
		for k = 2, 3 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 505, 0)
		end
	end
	for i = 1, 7 do
		for k = 5, 10 do
			CurWorld:setBlockAll(x+i, y+4, z+k, 505, 0)
		end
	end
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+4, z+1, 505, 0)
	end
	for i = 2, 7 do
		CurWorld:setBlockAll(x+i, y+4, z+4, 505, 0)
	end
	for i = 4, 7 do
		CurWorld:setBlockAll(x+i, y+1, z+7, 505, 0)
	end
	CurWorld:setBlockAll(x+5, y+1, z+8, 505, 0)
	CurWorld:setBlockAll(x+5, y+1, z+9, 505, 0)
	CurWorld:setBlockAll(x+5, y+1, z+10, 505, 0)
	for i = 5, 7 do
		for j = 2, 3 do
			CurWorld:setBlockAll(x+i, y+j, z+7, 505, 0)
		end
	end
	for i = 5, 7 do
		for k = 8, 10 do
			CurWorld:setBlockAll(x+i, y+3, z+k, 505, 0)
		end
	end
	CurWorld:setBlockAll(x+6, y+1, z+10, 505, 0)
	for j = 1, 2 do
		for k = 8, 10 do
			CurWorld:setBlockAll(x+7, y+j, z+k, 505, 0)
		end
	end
	for j = 1, 4 do
		CurWorld:setBlockAll(x+1, y+j, z+1, 200, 0)
	end
	for j = 1, 4 do
		CurWorld:setBlockAll(x+1, y+j, z+4, 200, 0)
	end
	for j = 1, 4 do
		CurWorld:setBlockAll(x+7, y+j, z+1, 200, 0)
	end
	for j = 1, 3 do
		for k = 2, 3 do
			CurWorld:setBlockAll(x+1, y+j, z+k, 206, 0)
		end
	end
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+1, z+1, 206, 0)
	end
	CurWorld:setBlockAll(x+2, y+2, z+1, 206, 0)
	for i = 2, 6 do
		CurWorld:setBlockAll(x+i, y+3, z+1, 206, 0)
	end
	CurWorld:setBlockAll(x+2, y+3, z+4, 206, 0)
	CurWorld:setBlockAll(x+3, y+1, z+4, 206, 0)
	CurWorld:setBlockAll(x+3, y+2, z+4, 206, 0)
	CurWorld:setBlockAll(x+3, y+3, z+4, 206, 0)
	for j = 1, 3 do
		for k = 5, 6 do
			CurWorld:setBlockAll(x+4, y+j, z+k, 206, 0)
		end
	end
	CurWorld:setBlockAll(x+4, y+2, z+1, 206, 0)
	CurWorld:setBlockAll(x+6, y+1, z+2, 206, 0)
	CurWorld:setBlockAll(x+6, y+2, z+1, 206, 0)
	for k = 2, 6 do
		CurWorld:setBlockAll(x+7, y+1, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+7, y+2, z+2, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+4, 206, 0)
	CurWorld:setBlockAll(x+7, y+2, z+6, 206, 0)
	for k = 2, 6 do
		CurWorld:setBlockAll(x+7, y+3, z+k, 206, 0)
	end
	CurWorld:setBlockAll(x+1, y+1, z+6, 534, 1)
	CurWorld:setBlockAll(x+1, y+1, z+10, 534, 1)
	CurWorld:setBlockAll(x+1, y+2, z+6, 534, 1)
	CurWorld:setBlockAll(x+1, y+2, z+10, 534, 1)
	CurWorld:setBlockAll(x+1, y+3, z+6, 534, 1)
	CurWorld:setBlockAll(x+1, y+3, z+10, 534, 1)
	CurWorld:setBlockAll(x+5, y+1, z+3, 534, 1)
	for k = 1, 10 do
		CurWorld:setBlockAll(x+1, y+5, z+k, 506, 0)
	end
	for i = 2, 7 do
		CurWorld:setBlockAll(x+i, y+5, z+1, 506, 0)
	end
	for i = 2, 7 do
		CurWorld:setBlockAll(x+i, y+5, z+10, 506, 0)
	end
	for k = 2, 9 do
		CurWorld:setBlockAll(x+7, y+5, z+k, 506, 0)
	end
	CurWorld:setBlockAll(x+2, y+1, z+9, 506, 2)
	CurWorld:setBlockAll(x+3, y+2, z+1, 649, 0)
	CurWorld:setBlockAll(x+5, y+2, z+1, 649, 0)
	CurWorld:setBlockAll(x+7, y+2, z+3, 649, 0)
	CurWorld:setBlockAll(x+7, y+2, z+5, 649, 0)
	CurWorld:setBlockAll(x+4, y+2, z+7, 802, 0)
	CurWorld:setBlockAll(x+4, y+3, z+7, 802, 0)
	CurWorld:setBlockAll(x+5, y+1, z+2, 520, 3)
	CurWorld:setBlockAll(x+5, y+2, z+3, 621, 9)
	CurWorld:setBlockAll(x+5, y+2, z+10, 526, 2)
	CurWorld:setBlockAll(x+6, y+2, z+10, 526, 2)
	CurWorld:setBlockAll(x+6, y+1, z+3, 520, 0)
	CurWorld:setBlockAll(x+6, y+1, z+6, 801, 2)
    local mgr = CurWorld:getContainerMgr()
    if mgr then
        local chest = mgr:getStorageBox(x+6, y+1, z+6)
        if chest then
            RandomItemsInVillage(chest, templeLoot, 5, x+6, y+1, z+6)
        end
    end
	CurWorld:setBlockAll(x+6, y+1, z+8, 5, 0)
	CurWorld:setBlockAll(x+6, y+1, z+9, 5, 0)

    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3019, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

function FarmLarge_EW(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for k = 2, 14 do
		CurWorld:setBlockAll(x+2, y+0, z+k, 200, 0)
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+0, z+2, 200, 0)
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+0, z+8, 200, 0)
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+0, z+14, 200, 0)
	end
	for k = 3, 7 do
		CurWorld:setBlockAll(x+10, y+0, z+k, 200, 0)
	end
	for k = 9, 13 do
		CurWorld:setBlockAll(x+10, y+0, z+k, 200, 0)
	end
	for i = 3, 9 do
		for k = 3, 4 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 3, 9 do
		for k = 6, 7 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 3, 9 do
		for k = 9, 10 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 3, 9 do
		for k = 12, 13 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+0, z+5, 3, 0)
	end
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+0, z+11, 3, 0)
	end
	for i = 3, 9 do
		for k = 3, 4 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
	for i = 3, 9 do
		for k = 6, 7 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
	for i = 3, 9 do
		for k = 9, 10 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
	for i = 3, 9 do
		for k = 12, 13 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
end

function FarmLarge_NS(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 2, 14 do
		CurWorld:setBlockAll(x+i, y+0, z+2, 200, 0)
	end
	for k = 3, 10 do
		CurWorld:setBlockAll(x+2, y+0, z+k, 200, 0)
	end
	for i = 3, 14 do
		CurWorld:setBlockAll(x+i, y+0, z+10, 200, 0)
	end
	for k = 3, 9 do
		CurWorld:setBlockAll(x+8, y+0, z+k, 200, 0)
	end
	for k = 3, 9 do
		CurWorld:setBlockAll(x+14, y+0, z+k, 200, 0)
	end
	for i = 3, 4 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 6, 7 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 9, 10 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 12, 13 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 3, 4 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
	for i = 6, 7 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
	for i = 9, 10 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
	for i = 12, 13 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
	for k = 3, 9 do
		CurWorld:setBlockAll(x+5, y+0, z+k, 3, 0)
	end
	for k = 3, 9 do
		CurWorld:setBlockAll(x+11, y+0, z+k, 3, 0)
	end
end

function FarmSmall_EW(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for i = 2, 10 do
		CurWorld:setBlockAll(x+i, y+0, z+2, 200, 0)
	end
	for k = 3, 8 do
		CurWorld:setBlockAll(x+2, y+0, z+k, 200, 0)
	end
	for i = 3, 10 do
		CurWorld:setBlockAll(x+i, y+0, z+8, 200, 0)
	end
	for k = 3, 7 do
		CurWorld:setBlockAll(x+10, y+0, z+k, 200, 0)
	end
	for i = 3, 9 do
		for k = 3, 4 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 3, 9 do
		for k = 6, 7 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 3, 9 do
		CurWorld:setBlockAll(x+i, y+0, z+5, 3, 0)
	end
	for i = 3, 9 do
		for k = 3, 4 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
	for i = 3, 9 do
		for k = 6, 7 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
end

function FarmSmall_NS(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	for k = 2, 10 do
		CurWorld:setBlockAll(x+2, y+0, z+k, 200, 0)
	end
	for i = 3, 8 do
		CurWorld:setBlockAll(x+i, y+0, z+2, 200, 0)
	end
	for i = 3, 8 do
		CurWorld:setBlockAll(x+i, y+0, z+10, 200, 0)
	end
	for k = 3, 9 do
		CurWorld:setBlockAll(x+8, y+0, z+k, 200, 0)
	end
	for i = 3, 4 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 6, 7 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+0, z+k, 102, 7)
		end
	end
	for i = 3, 4 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
	for i = 6, 7 do
		for k = 3, 9 do
			CurWorld:setBlockAll(x+i, y+1, z+k, 229, 7)
		end
	end
	for k = 3, 9 do
		CurWorld:setBlockAll(x+5, y+0, z+k, 3, 0)
	end
end

function VillageWell(x, y, z)
    if CurWorld:getCurMapID() ~= 0 then
        return true
    end
	CurWorld:setBlockAll(x+2, y, z+2, 107, 0)
	CurWorld:setBlockAll(x+2, y, z+3, 107, 0)
	CurWorld:setBlockAll(x+2, y, z+4, 107, 0)
	CurWorld:setBlockAll(x+2, y, z+5, 107, 0)
	CurWorld:setBlockAll(x+2, y, z+6, 107, 0)
	CurWorld:setBlockAll(x+2, y, z+7, 107, 0)
	CurWorld:setBlockAll(x+3, y-10, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y-10, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y-10, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y-10, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y-9, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y-9, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y-9, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y-9, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y-8, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y-8, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y-8, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y-8, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y-7, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y-7, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y-7, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y-7, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y-6, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y-6, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y-6, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y-6, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y-5, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y-5, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y-5, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y-5, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y-4, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y-4, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y-4, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y-4, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y-3, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y-3, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y-3, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y-3, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y-2, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y-2, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y-2, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y-2, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y-1, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y-1, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y-1, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y-1, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y, z+2, 107, 0)
	CurWorld:setBlockAll(x+3, y, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y, z+7, 107, 0)
	CurWorld:setBlockAll(x+3, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y+1, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y+1, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+3, y+2, z+3, 534, 0)
	CurWorld:setBlockAll(x+3, y+2, z+6, 534, 1)
	CurWorld:setBlockAll(x+3, y+3, z+3, 534, 0)
	CurWorld:setBlockAll(x+3, y+3, z+6, 534, 1)
	CurWorld:setBlockAll(x+3, y+4, z+3, 505, 0)
	CurWorld:setBlockAll(x+3, y+4, z+4, 505, 0)
	CurWorld:setBlockAll(x+3, y+4, z+5, 505, 0)
	CurWorld:setBlockAll(x+3, y+4, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y-10, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y-10, z+4, 505, 0)
	CurWorld:setBlockAll(x+4, y-10, z+5, 505, 0)
	CurWorld:setBlockAll(x+4, y-10, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y-9, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y-9, z+4, 3, 0)
	CurWorld:setBlockAll(x+4, y-9, z+5, 3, 0)
	CurWorld:setBlockAll(x+4, y-9, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y-8, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y-8, z+4, 3, 0)
	CurWorld:setBlockAll(x+4, y-8, z+5, 3, 0)
	CurWorld:setBlockAll(x+4, y-8, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y-7, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y-7, z+4, 3, 0)
	CurWorld:setBlockAll(x+4, y-7, z+5, 3, 0)
	CurWorld:setBlockAll(x+4, y-7, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y-6, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y-6, z+4, 3, 0)
	CurWorld:setBlockAll(x+4, y-6, z+5, 3, 0)
	CurWorld:setBlockAll(x+4, y-6, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y-5, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y-5, z+4, 3, 0)
	CurWorld:setBlockAll(x+4, y-5, z+5, 3, 0)
	CurWorld:setBlockAll(x+4, y-5, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y-4, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y-4, z+4, 3, 0)
	CurWorld:setBlockAll(x+4, y-4, z+5, 3, 0)
	CurWorld:setBlockAll(x+4, y-4, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y-3, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y-3, z+4, 3, 0)
	CurWorld:setBlockAll(x+4, y-3, z+5, 3, 0)
	CurWorld:setBlockAll(x+4, y-3, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y-2, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y-2, z+4, 3, 0)
	CurWorld:setBlockAll(x+4, y-2, z+5, 3, 0)
	CurWorld:setBlockAll(x+4, y-2, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y-1, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y-1, z+4, 3, 0)
	CurWorld:setBlockAll(x+4, y-1, z+5, 3, 0)
	CurWorld:setBlockAll(x+4, y-1, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y, z+2, 107, 0)
	CurWorld:setBlockAll(x+4, y, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y, z+4, 3, 0)
	CurWorld:setBlockAll(x+4, y, z+5, 3, 0)
	CurWorld:setBlockAll(x+4, y, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y, z+7, 107, 0)
	CurWorld:setBlockAll(x+4, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+4, y+4, z+3, 505, 0)
	CurWorld:setBlockAll(x+4, y+4, z+4, 505, 0)
	CurWorld:setBlockAll(x+4, y+4, z+5, 505, 0)
	CurWorld:setBlockAll(x+4, y+4, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y-10, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y-10, z+4, 505, 0)
	CurWorld:setBlockAll(x+5, y-10, z+5, 505, 0)
	CurWorld:setBlockAll(x+5, y-10, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y-9, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y-9, z+4, 3, 0)
	CurWorld:setBlockAll(x+5, y-9, z+5, 3, 0)
	CurWorld:setBlockAll(x+5, y-9, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y-8, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y-8, z+4, 3, 0)
	CurWorld:setBlockAll(x+5, y-8, z+5, 3, 0)
	CurWorld:setBlockAll(x+5, y-8, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y-7, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y-7, z+4, 3, 0)
	CurWorld:setBlockAll(x+5, y-7, z+5, 3, 0)
	CurWorld:setBlockAll(x+5, y-7, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y-6, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y-6, z+4, 3, 0)
	CurWorld:setBlockAll(x+5, y-6, z+5, 3, 0)
	CurWorld:setBlockAll(x+5, y-6, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y-5, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y-5, z+4, 3, 0)
	CurWorld:setBlockAll(x+5, y-5, z+5, 3, 0)
	CurWorld:setBlockAll(x+5, y-5, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y-4, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y-4, z+4, 3, 0)
	CurWorld:setBlockAll(x+5, y-4, z+5, 3, 0)
	CurWorld:setBlockAll(x+5, y-4, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y-3, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y-3, z+4, 3, 0)
	CurWorld:setBlockAll(x+5, y-3, z+5, 3, 0)
	CurWorld:setBlockAll(x+5, y-3, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y-2, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y-2, z+4, 3, 0)
	CurWorld:setBlockAll(x+5, y-2, z+5, 3, 0)
	CurWorld:setBlockAll(x+5, y-2, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y-1, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y-1, z+4, 3, 0)
	CurWorld:setBlockAll(x+5, y-1, z+5, 3, 0)
	CurWorld:setBlockAll(x+5, y-1, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y, z+2, 107, 0)
	CurWorld:setBlockAll(x+5, y, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y, z+4, 3, 0)
	CurWorld:setBlockAll(x+5, y, z+5, 3, 0)
	CurWorld:setBlockAll(x+5, y, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y, z+7, 107, 0)
	CurWorld:setBlockAll(x+5, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+5, y+4, z+3, 505, 0)
	CurWorld:setBlockAll(x+5, y+4, z+4, 505, 0)
	CurWorld:setBlockAll(x+5, y+4, z+5, 505, 0)
	CurWorld:setBlockAll(x+5, y+4, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y-10, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y-10, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y-10, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y-10, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y-9, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y-9, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y-9, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y-9, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y-8, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y-8, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y-8, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y-8, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y-7, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y-7, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y-7, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y-7, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y-6, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y-6, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y-6, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y-6, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y-5, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y-5, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y-5, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y-5, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y-4, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y-4, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y-4, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y-4, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y-3, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y-3, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y-3, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y-3, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y-2, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y-2, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y-2, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y-2, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y-1, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y-1, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y-1, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y-1, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y, z+2, 107, 0)
	CurWorld:setBlockAll(x+6, y, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y, z+7, 107, 0)
	CurWorld:setBlockAll(x+6, y+1, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y+1, z+6, 505, 0)
	CurWorld:setBlockAll(x+6, y+2, z+3, 534, 0)
	CurWorld:setBlockAll(x+6, y+2, z+6, 534, 1)
	CurWorld:setBlockAll(x+6, y+3, z+3, 534, 0)
	CurWorld:setBlockAll(x+6, y+3, z+6, 534, 1)
	CurWorld:setBlockAll(x+6, y+4, z+3, 505, 0)
	CurWorld:setBlockAll(x+6, y+4, z+4, 505, 0)
	CurWorld:setBlockAll(x+6, y+4, z+5, 505, 0)
	CurWorld:setBlockAll(x+6, y+4, z+6, 505, 0)
	CurWorld:setBlockAll(x+7, y, z+2, 107, 0)
	CurWorld:setBlockAll(x+7, y, z+3, 107, 0)
	CurWorld:setBlockAll(x+7, y, z+4, 107, 0)
	CurWorld:setBlockAll(x+7, y, z+5, 107, 0)
	CurWorld:setBlockAll(x+7, y, z+6, 107, 0)
	CurWorld:setBlockAll(x+7, y, z+7, 107, 0)
	
    local actorMgr = CurWorld:getActorMgr()
    if actorMgr then
        local BLOCK_SIZE = 100
        local spawnX = (x + 3.5) * BLOCK_SIZE
        local spawnY = (y + 1) * BLOCK_SIZE + BLOCK_SIZE / 2
        local spawnZ = (z + 4) * BLOCK_SIZE
        
        local mob = actorMgr:spawnMonster(spawnX, spawnY, spawnZ, 3070, 0)
        if mob then
            mob:setPersistance(true)
        end
    end
    return true
end

local BUILDINGS = {
    {fn=SimpleHouse_East, side="E", kind="house", w=6, d=4, minX=2, minZ=2, ndX=5, ndZ=1, dx=1, dz=0},
    {fn=SimpleHouse_West, side="W", kind="house", w=6, d=4, minX=1, minZ=2, ndX=0, ndZ=2, dx=-1, dz=0},
    {fn=SimpleHouse_North, side="S", kind="house", w=4, d=6, minX=2, minZ=2, ndX=2, ndZ=5, dx=0, dz=1},
    {fn=SimpleHouse_South, side="N", kind="house", w=4, d=6, minX=2, minZ=1, ndX=1, ndZ=0, dx=0, dz=-1},
    {fn=OrdinaryChurch_East, side="E", kind="church", w=10, d=5, minX=1, minZ=1, ndX=9, ndZ=2, dx=1, dz=0},
    {fn=OrdinaryChurch_West, side="W", kind="church", w=10, d=5, minX=1, minZ=1, ndX=0, ndZ=2, dx=-1, dz=0},
    {fn=OrdinaryChurch_North, side="S", kind="church", w=5, d=10, minX=1, minZ=1, ndX=2, ndZ=9, dx=0, dz=1},
    {fn=OrdinaryChurch_South, side="N", kind="church", w=5, d=10, minX=1, minZ=1, ndX=2, ndZ=0, dx=0, dz=-1},
    {fn=Residence_East, side="E", kind="residence", w=12, d=9, minX=2, minZ=2, ndX=11, ndZ=6, dx=1, dz=0},
    {fn=Residence_North, side="S", kind="residence", w=9, d=12, minX=1, minZ=2, ndX=2, ndZ=11, dx=0, dz=1},
    {fn=Residence_South, side="N", kind="residence", w=9, d=12, minX=2, minZ=2, ndX=6, ndZ=0, dx=0, dz=-1},
    {fn=Residence_West, side="W", kind="residence", w=12, d=9, minX=2, minZ=1, ndX=0, ndZ=2, dx=-1, dz=0},
    {fn=Library_East, side="E", kind="library", w=8, d=9, minX=2, minZ=2, ndX=7, ndZ=7, dx=1, dz=0},
    {fn=Library_North, side="S", kind="library", w=9, d=8, minX=2, minZ=2, ndX=1, ndZ=7, dx=0, dz=1},
    {fn=Library_South, side="N", kind="library", w=9, d=8, minX=2, minZ=2, ndX=7, ndZ=0, dx=0, dz=-1},
    {fn=Library_West, side="W", kind="library", w=8, d=9, minX=2, minZ=2, ndX=0, ndZ=1, dx=-1, dz=0},
    {fn=Cottage_East, side="E", kind="cottage", w=6, d=5, minX=2, minZ=2, ndX=5, ndZ=2, dx=1, dz=0},
    {fn=Cottage_North, side="S", kind="cottage", w=5, d=6, minX=2, minZ=2, ndX=2, ndZ=5, dx=0, dz=1},
    {fn=Cottage_South, side="N", kind="cottage", w=5, d=6, minX=2, minZ=1, ndX=2, ndZ=0, dx=0, dz=-1},
    {fn=Cottage_West, side="W", kind="cottage", w=6, d=5, minX=1, minZ=2, ndX=0, ndZ=2, dx=-1, dz=0},
    {fn=Butcher_East, side="E", kind="butcher", w=12, d=9, minX=2, minZ=2, ndX=11, ndZ=2, dx=1, dz=0},
    {fn=Butcher_North, side="S", kind="butcher", w=9, d=12, minX=2, minZ=2, ndX=6, ndZ=11, dx=0, dz=1},
    {fn=Butcher_South, side="N", kind="butcher", w=9, d=12, minX=2, minZ=2, ndX=2, ndZ=0, dx=0, dz=-1},
    {fn=Butcher_West, side="W", kind="butcher", w=12, d=9, minX=2, minZ=2, ndX=0, ndZ=6, dx=-1, dz=0},
    {fn=Blacksmith_East, side="S", kind="blacksmith", w=10, d=8, minX=1, minZ=1, ndX=6, ndZ=7, dx=0, dz=1},
    {fn=Blacksmith_North, side="S", kind="blacksmith", w=10, d=8, minX=1, minZ=1, ndX=6, ndZ=7, dx=0, dz=1},
    {fn=Blacksmith_South, side="N", kind="blacksmith", w=10, d=8, minX=1, minZ=0, ndX=1, ndZ=0, dx=0, dz=-1},
    {fn=Blacksmith_West, side="W", kind="blacksmith", w=8, d=10, minX=0, minZ=1, ndX=0, ndZ=6, dx=-1, dz=0},
    {fn=FarmLarge_EW, side="E", kind="farm", w=9,  d=13, minX=2, minZ=2, ndX=8, ndZ=6, dx=1,  dz=0},
    {fn=FarmLarge_EW, side="W", kind="farm", w=9,  d=13, minX=2, minZ=2, ndX=0, ndZ=6, dx=-1, dz=0},
    {fn=FarmLarge_NS, side="N", kind="farm", w=13, d=9,  minX=2, minZ=2, ndX=6, ndZ=0, dx=0,  dz=-1},
    {fn=FarmLarge_NS, side="S", kind="farm", w=13, d=9,  minX=2, minZ=2, ndX=6, ndZ=8, dx=0,  dz=1},
    {fn=FarmSmall_EW, side="E", kind="farm", w=9,  d=7,  minX=2, minZ=2, ndX=8, ndZ=3, dx=1,  dz=0},
    {fn=FarmSmall_EW, side="W", kind="farm", w=9,  d=7,  minX=2, minZ=2, ndX=0, ndZ=3, dx=-1, dz=0},
    {fn=FarmSmall_NS, side="N", kind="farm", w=7,  d=9,  minX=2, minZ=2, ndX=3, ndZ=0, dx=0,  dz=-1},
    {fn=FarmSmall_NS, side="S", kind="farm", w=7,  d=9,  minX=2, minZ=2, ndX=3, ndZ=8, dx=0,  dz=1},
}

local function hrnd(seed, a, b)
    local s = (seed or 1) % 1000003
    local h = (s * 131 + a * 37 + b * 19 + 777) % 1000003
    h = (h * 613 + 24691) % 1000003
    h = (h * 457 + a * 71 + 104729) % 1000003
    return (h % 10007) / 10007
end

local function roadNearBorder(cl, lot)
    local gap = 4
    local side = { N=0, S=0, W=0, E=0 }
    for _, c in ipairs(cl) do
        local x, z = c[1], c[2]
        if x >= lot.x1 - gap and x <= lot.x2 + gap and z >= lot.z1 - gap and z <= lot.z2 + gap then
            if z < lot.z1 then side.N = side.N + 1 end
            if z > lot.z2 then side.S = side.S + 1 end
            if x < lot.x1 then side.W = side.W + 1 end
            if x > lot.x2 then side.E = side.E + 1 end
        end
    end
    return side
end

local KIND_WEIGHT = {
    house      = 34,
    cottage    = 22,
    residence  = 12,
    butcher    = 8,
    blacksmith = 8,
    farm       = 12,
    library    = 12,
    church     = 4,
}

local function pickBuilding(lot, sideWant, seed, tag)
    local byKind = {}
    for _, b in ipairs(BUILDINGS) do
        if b.side == sideWant and b.w <= lot.w - 2 and b.d <= lot.h - 2 then
            byKind[b.kind] = byKind[b.kind] or {}
            table.insert(byKind[b.kind], b)
        end
    end
    local total = 0
    for k, kinds in pairs(byKind) do total = total + (KIND_WEIGHT[k] or 1) end
    if total == 0 then return nil end
    local pick = hrnd(seed, tag, 7) * total
    local chosenKind = nil
    for k, kinds in pairs(byKind) do
        local wt = KIND_WEIGHT[k] or 1
        if pick < wt then chosenKind = k; break end
        pick = pick - wt
    end
    local pool = chosenKind and byKind[chosenKind] or nil
    if not pool or #pool == 0 then return nil end
    return pool[1 + math.floor(hrnd(seed, tag, 3) * #pool)]
end

local function placeOrigin(b, lot)
    local ox, oz
    if b.side == "E" then
        ox = lot.x2 - b.w + 1
        oz = lot.z1 + math.floor((lot.h - b.d) / 2)
    elseif b.side == "W" then
        ox = lot.x1
        oz = lot.z1 + math.floor((lot.h - b.d) / 2)
    elseif b.side == "S" then
        oz = lot.z2 - b.d + 1
        ox = lot.x1 + math.floor((lot.w - b.w) / 2)
    else
        oz = lot.z1
        ox = lot.x1 + math.floor((lot.w - b.w) / 2)
    end
    return ox, oz
end

function PlaceVillageBuildings(cx, cy, cz, seed, size)
    if type(InstallSafeBlockWrite) == "function" then
        pcall(InstallSafeBlockWrite)
    end

    seed = seed or 1
    local L = GetVillageLayout(seed, size)
    local cl = GetRoadCenterline(seed, size)
    local lots = GetVillageLots(seed, size)
    local placedCount = 0

    local function key(x, z) return x .. "," .. z end
    local roadSet = {}
    for _, c in ipairs(cl) do roadSet[key(c[1], c[2])] = true end
    local occupied = {}
    local plaza = L.plazaR + 1
    for bx = L.center - plaza, L.center + plaza do
        for bz = L.hz - plaza, L.hz + plaza do occupied[key(bx, bz)] = true end
    end

    local function worldSet(lx, dy, lz, id, meta)
        local wx, wz = cx + lx, cz + lz
        local gy, need206 = RoadYAt(wx, wz, cy)
        if need206 and id == 107 then id = 206 end
        CurWorld:setBlockAll(wx, gy + dy, wz, id, meta or 0)
    end

    local function connectDoor(mx, mz, ddx, ddz)
        local sx, sz = mx + ddx, mz + ddz
        if occupied[key(sx, sz)] or roadSet[key(sx, sz)] then return end
        local S = L.size
        local prev, visited, q = {}, {}, {{sx, sz}}
        visited[key(sx, sz)] = true
        local head, found = 1, nil
        while head <= #q do
            if VillageExpired() then return end
            local cur = q[head]; head = head + 1
            local x, z = cur[1], cur[2]
            if roadSet[key(x, z)] then found = key(x, z); break end
            for _, d in ipairs({{1,0},{-1,0},{0,1},{0,-1}}) do
                local nx, nz = x + d[1], z + d[2]
                if nx >= -S and nx <= S and nz >= -S and nz <= S then
                    local nk = key(nx, nz)
                    if not visited[nk] and not occupied[nk] then
                        visited[nk] = true
                        prev[nk] = key(x, z)
                        q[#q + 1] = {nx, nz}
                    end
                end
            end
        end
        if not found then return end
        local k = found
        while k do
            local x, z = string.match(k, "(-?%d+),(-?%d+)")
            x, z = tonumber(x), tonumber(z)
            for ox = -1, 1 do
                for oz = -1, 1 do
                    local bx, bz = x + ox, z + oz
                    if not occupied[key(bx, bz)] then worldSet(bx, 0, bz, 107, 0) end
                end
            end
            k = prev[k]
        end
    end

    local doorQueue = {}
    for i, lot in ipairs(lots) do
        if VillageExpired() then break end
        local sides = roadNearBorder(cl, lot)
        local order = {"N","S","W","E"}
        table.sort(order, function(a,b) return sides[a] > sides[b] end)
        local chosen, b, nx, nz = nil, nil, nil, nil
        for _, s in ipairs(order) do
            if sides[s] > 0 then
                local cand = pickBuilding(lot, s, seed, i*13)
                if cand then
                    local cx0, cz0 = placeOrigin(cand, lot)
                    if cx0 >= lot.x1 and cx0 + cand.w - 1 <= lot.x2 and
                       cz0 >= lot.z1 and cz0 + cand.d - 1 <= lot.z2 then
                        b, nx, nz, chosen = cand, cx0, cz0, s
                        break
                    end
                end
            end
        end
        if not b then
            b = pickBuilding(lot,"E",seed,i*13) or pickBuilding(lot,"W",seed,i*13)
               or pickBuilding(lot,"S",seed,i*13) or pickBuilding(lot,"N",seed,i*13)
            if b then nx, nz = placeOrigin(b, lot) end
        end
        if b then
            local fx, fz = cx + nx - b.minX, cz + nz - b.minZ
            local hw, hd = math.floor(b.w / 2), math.floor(b.d / 2)
            local roadHs = {}
            local gap = 6
            for _, rc in ipairs(cl) do
                local rx, rz = rc[1], rc[2]
                if rx >= nx - gap and rx <= nx + b.w - 1 + gap and
                   rz >= nz - gap and rz <= nz + b.d - 1 + gap then
                    roadHs[#roadHs + 1] = GroundYAt(cx + rx, cz + rz, cy)
                end
            end
            local roadY = cy
            if #roadHs > 0 then
                table.sort(roadHs)
                roadY = roadHs[math.ceil(#roadHs / 2)]
            end
            local groundTop = math.max(
                GroundYAt(cx + nx, cz + nz, cy),
                GroundYAt(cx + nx + b.w - 1, cz + nz, cy),
                GroundYAt(cx + nx, cz + nz + b.d - 1, cy),
                GroundYAt(cx + nx + b.w - 1, cz + nz + b.d - 1, cy),
                GroundYAt(cx + nx + hw, cz + nz + hd, cy)
            )
            local by = math.max(roadY, groundTop)
            local BASE_ID = 101
            local BASE_MAX = 48
            local function isLiquid(id)
                return id == 3 or id == 4 or id == 5 or id == 6
            end
            local function isVoid(id)
                return id == 0 or isLiquid(id) or id == 224 or id == 243
            end
            local timedOut = false
            for lx = nx, nx + b.w - 1 do
                if VillageExpired() then timedOut = true; break end
                for lz = nz, nz + b.d - 1 do
                    if VillageExpired() then timedOut = true; break end
                    local wx, wz = cx + lx, cz + lz
                    for k = 0, BASE_MAX do
                        local fy = by - k
                        if fy < 1 then break end
                        local ok, bid = pcall(CurWorld.getBlockID, CurWorld, wx, fy, wz)
                        if not ok then break end
                        if isVoid(bid) then
                            CurWorld:setBlockAll(wx, fy, wz, BASE_ID, 0)
                        else
                            break
                        end
                    end
                    for k = 1, 16 do
                        local fy = by + k
                        if fy > 160 then break end
                        local ok, bid = pcall(CurWorld.getBlockID, CurWorld, wx, fy, wz)
                        if not ok then break end
                        if isLiquid(bid) then
                            CurWorld:setBlockAll(wx, fy, wz, 0, 0)
                        end
                    end
                end
                if timedOut then break end
            end
            if timedOut then break end

            local origSet = CurWorld.setBlockAll
            CurWorld.setBlockAll = function(self, x, y, z, id, meta)
                if id == 298 then id = 0 end
                if y == by then occupied[key(x - cx, z - cz)] = true end
                return origSet(self, x, y, z, id, meta)
            end
            pcall(b.fn, fx, by, fz)
            CurWorld.setBlockAll = origSet
            doorQueue[#doorQueue + 1] = { nx + b.ndX, nz + b.ndZ, b.dx, b.dz }
            placedCount = placedCount + 1
        end
    end

    for _, d in ipairs(doorQueue) do
        if VillageExpired() then break end
        connectDoor(d[1], d[2], d[3], d[4])
    end
    return placedCount
end

