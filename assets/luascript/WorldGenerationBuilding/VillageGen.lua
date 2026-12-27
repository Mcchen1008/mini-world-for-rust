local VILLAGE_GRID_SIZE = 64
local VILLAGE_OFFSET_RATIO = 0.4
VILLAGE_GENERATING = false

local VILLAGE_SPAWN_CHANCE = 0.12

local VILLAGE_UNLOADED_ID = 4095
local VILLAGE_NOT_GENERATED = "Not generated"
local VILLAGE_ENTER_DELAY = 10.0
local VILLAGE_PENDING_RETRY = 10.0
local VILLAGE_PENDING_MAX_TRY = 18
local villagePending = {}
local pendingRetryScheduled = false
local villageEnterScheduled = false

VILLAGE_STAGE_BUDGET = {
    grass     = 3000,
    roads     = 1000,
    buildings = 2500,
}
local stageDeadlineMs = nil
local stageExpired = false
local stageTick = 0

local function villageNowMs()
    local okEnv, ms = pcall(function()
        if env ~= nil and type(env.msec) == "number" then return env.msec end
        return nil
    end)
    if okEnv and type(ms) == "number" and ms > 0 then return ms end
    local okClock, sec = pcall(function()
        if os and type(os.clock) == "function" then return os.clock() end
        return nil
    end)
    if okClock and type(sec) == "number" then return sec * 1000 end
    return nil
end

local waitDisabled = false
function VillageYield(sec)
    if waitDisabled then return false end
    if type(threadpool) ~= "table" or type(threadpool.wait) ~= "function" then
        waitDisabled = true
        return false
    end
    local t0 = villageNowMs()
    local ok = pcall(function() threadpool:wait(sec or 0) end)
    if not ok then
        waitDisabled = true
        return false
    end
    local t1 = villageNowMs()
    if t0 and t1 and stageDeadlineMs and t1 > t0 then
        stageDeadlineMs = stageDeadlineMs + (t1 - t0)
    end
    return true
end

local YIELD_EVERY = 256
function VillageExpired()
    stageTick = stageTick + 1
    if stageDeadlineMs and stageTick % 8 == 0 then
        local t = villageNowMs()
        if t and t >= stageDeadlineMs then stageExpired = true end
    end
    if stageTick % YIELD_EVERY == 0 then VillageYield(0) end
    return stageExpired
end

local function runStage(name, fn)
    stageExpired = false
    stageTick = 0
    local budget = VILLAGE_STAGE_BUDGET and VILLAGE_STAGE_BUDGET[name]
    local t0 = villageNowMs()
    stageDeadlineMs = (t0 and type(budget) == "number" and budget > 0)
                      and (t0 + budget) or nil
    pcall(fn)
    stageDeadlineMs = nil
end

local SAFE_WRITE_INSTALLED = false
local WORLD_Y_MAX = 255
function InstallSafeBlockWrite()
    if SAFE_WRITE_INSTALLED then return end
    if not (CurWorld and CurWorld.setBlockAll) then return end
    local orig = CurWorld.setBlockAll
    CurWorld.setBlockAll = function(self, x, y, z, id, meta)
        if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number"
           or type(id) ~= "number" then return end
        if x ~= x or y ~= y or z ~= z or id ~= id then return end
        x = math.floor(x); y = math.floor(y); z = math.floor(z); id = math.floor(id)
        if y < 0 or y > WORLD_Y_MAX then return end
        if meta == nil then
            meta = 0
        elseif type(meta) ~= "number" or meta ~= meta then
            return
        end
        return orig(self, x, y, z, id, meta)
    end
    SAFE_WRITE_INSTALLED = true
end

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

local function StringHash(str)
    local hash = 0
    for i = 1, #str do
        hash = (hash * 131 + string.byte(str, i)) % 0x7FFFFFFF
    end
    return hash
end

local function DeterministicRandom(seed, a, b, c)
    local r = (seed * a + b * 19349663 + c * 83492791) % 10007
    return r / 10007
end

local function getVillageMarkerPath(gridX, gridZ)
    local base = getStoragePath()
    local mapId = getCurrentMapId()
    if not base or not mapId then return nil end
    return base.."/"..mapId.."/worlddata/Village_"..gridX.."_"..gridZ..".dat"
end

function IsVillageGenerated(gridX, gridZ)
    local path = getVillageMarkerPath(gridX, gridZ)
    if not path then return false end
    local f = io.open(path, "r")
    if not f then return false end
    local content = f:read("*a")
    f:close()
    if content and content:find(VILLAGE_NOT_GENERATED, 1, true) then
        return false
    end
    return true
end

local function writeVillageMarker(gridX, gridZ, content)
    local path = getVillageMarkerPath(gridX, gridZ)
    if not path then return end
    local dir = path:match("(.-)[^\\/]+$")
    if dir then ensureDir(dir) end
    local f = io.open(path, "w")
    if f then
        if content then f:write(content) end
        f:close()
    end
end

function MarkVillageNotGenerated(gridX, gridZ)
    writeVillageMarker(gridX, gridZ, VILLAGE_NOT_GENERATED)
end

function MarkVillageGenerated(gridX, gridZ)
    writeVillageMarker(gridX, gridZ, nil)
end

local VILLAGE_PROBE_R = 4

function VillageAreaUnloaded(cx, cy, cz, seed, size)
    if not (CurWorld and CurWorld.getBlockID) then return false end
    local r = VILLAGE_PROBE_R
    local gb = CurWorld.getBlockID
    local probes = {
        { 0,  0 }, { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r },
        { r, r }, { -r, -r }, { r, -r }, { -r, r },
    }
    for _, p in ipairs(probes) do
        local ok, id = pcall(gb, CurWorld, cx + p[1], cy, cz + p[2])
        if ok and id == VILLAGE_UNLOADED_ID then return true end
    end
    return false
end

function RetryPendingVillages()
    local tasks = {}
    for k, t in pairs(villagePending) do tasks[#tasks + 1] = { k = k, t = t } end
    for _, e in ipairs(tasks) do
        local t = e.t
        t.tries = (t.tries or 0) + 1
        if not VillageAreaUnloaded(t.x, t.y, t.z, t.seed) then
            villagePending[e.k] = nil
            MarkVillageGenerated(t.gridX, t.gridZ)
            local function doGen()
                VILLAGE_GENERATING = true
                GenerateVillageMain(t.x, t.y, t.z, t.seed)
            end
            local dispatched = false
            if type(threadpool) == "table" and type(threadpool.work) == "function" then
                local okCall, wok = pcall(function() return threadpool:work(doGen) end)
                if okCall and wok then dispatched = true end
            end
            if not dispatched then doGen() end
        elseif t.tries >= VILLAGE_PENDING_MAX_TRY then
            villagePending[e.k] = nil
            MarkVillageGenerated(t.gridX, t.gridZ)
        end
    end
    ScheduleVillagePendingRetry()
end

function ScheduleVillagePendingRetry()
    if pendingRetryScheduled then return end
    if not next(villagePending) then return end
    if type(threadpool) ~= "table" or type(threadpool.delay) ~= "function" then return end
    pendingRetryScheduled = true
    local okCall = pcall(function()
        threadpool:delay(VILLAGE_PENDING_RETRY, function()
            pendingRetryScheduled = false
            RetryPendingVillages()
        end)
    end)
    if not okCall then pendingRetryScheduled = false end
end

local COLUMN_TOP = 140
local function ColumnSurface(x, z)
    if not (CurWorld and CurWorld.getBlockID) then return false, 128 end
    local gb = CurWorld.getBlockID
    local found = false
    for y = COLUMN_TOP, 1, -1 do
        local ok, id = pcall(gb, CurWorld, x, y, z)
        if not ok then break end
        if id and id ~= 0 and id ~= 224 and id ~= 243 then
            found = (id == 3 or id == 4 or id == 5 or id == 6)
            break
        end
    end
    return found, 128
end

function FindDryVillageCenter(x, z)
    if not ColumnSurface(x, z) then return x, z, true end
    local checked = 0
    for r = 1, 12 do
        for dx = -r, r do
            for dz = -r, r do
                if math.max(math.abs(dx), math.abs(dz)) == r then
                    checked = checked + 1
                    if checked % 32 == 0 then VillageYield(0) end
                    if not ColumnSurface(x + dx, z + dz) then
                        return x + dx, z + dz, true
                    end
                end
            end
        end
    end
    return x, z, false
end

local function GenerateVillageInNewWorldCore()
    if not (CurMainPlayer and CurWorld) then return false end

    local px = CurMainPlayer:getBlockX() or 0
    local pz = CurMainPlayer:getBlockZ() or 0
    local seedNum = GetWorldSeedNum()

    if CurWorld.getHeat and CurWorld.getHumidity then
        local heat = CurWorld:getHeat(px, pz)
        local humidity = CurWorld:getHumidity(px, pz)
        if not (heat == 65 and humidity == 40) then return false end
    else
        return false
    end

    local gridX = math.floor(px / VILLAGE_GRID_SIZE)
    local gridZ = math.floor(pz / VILLAGE_GRID_SIZE)

    local spawnRoll = DeterministicRandom(seedNum, 28117453, gridX, gridZ)
    if spawnRoll > VILLAGE_SPAWN_CHANCE then return false end

    if IsVillageGenerated(gridX, gridZ) then return false end

    local range = VILLAGE_GRID_SIZE * VILLAGE_OFFSET_RATIO
    local offsetX = DeterministicRandom(seedNum, 73856093 + (StringHash("Village") % 100000), gridX, gridZ)
    local offsetZ = DeterministicRandom(seedNum, 39275903 + (math.floor(StringHash("Village") / 100000) % 100000), gridX, gridZ)
    local worldX = gridX * VILLAGE_GRID_SIZE + math.floor((offsetX - 0.5) * 2 * range)
    local worldZ = gridZ * VILLAGE_GRID_SIZE + math.floor((offsetZ - 0.5) * 2 * range)

    local foundLand
    worldX, worldZ, foundLand = FindDryVillageCenter(worldX, worldZ)
    if not foundLand then
        MarkVillageGenerated(gridX, gridZ)
        return false
    end

    local realGroundY = ScanGroundFull(worldX, worldZ)
    if not realGroundY or realGroundY <= 0 then
        realGroundY = 128
        if GetRealTerrainHeight then
            local ok, r = pcall(GetRealTerrainHeight, worldX, worldZ)
            if ok and type(r) == "number" and r > 0 and r <= 160 then realGroundY = math.floor(r) end
        end
    end

    local sx = worldX % 1000003
    local sy = realGroundY % 1000003
    local sz = worldZ % 1000003
    local villageSeed = (seedNum * 131 + sx * 37 + sy * 101 + sz * 19) % 1000003
    villageSeed = (villageSeed * 613 + 24691) % 1000003

    if VillageAreaUnloaded(worldX, realGroundY, worldZ, villageSeed) then
        MarkVillageNotGenerated(gridX, gridZ)
        local key = gridX .. "_" .. gridZ
        local old = villagePending[key]
        villagePending[key] = {
            gridX = gridX, gridZ = gridZ, x = worldX,
            y = realGroundY, z = worldZ, seed = villageSeed,
            tries = old and old.tries or 0,
        }
        ScheduleVillagePendingRetry()
        return false
    end

    MarkVillageGenerated(gridX, gridZ)
    GenerateVillageMain(worldX, realGroundY, worldZ, villageSeed)
    return true
end

local function villageCheckAndGenerate()
    if VILLAGE_GENERATING then return end
    VILLAGE_GENERATING = true
    VillageYield(0)
    local ok, started = pcall(GenerateVillageInNewWorldCore)
    if not ok or not started then
        VILLAGE_GENERATING = false
    end
end

function GenerateVillageInNewWorld()
    if villageEnterScheduled then return end
    local function delayedCheck()
        villageEnterScheduled = false
        villageCheckAndGenerate()
    end
    if type(threadpool) == "table" and type(threadpool.delay) == "function" then
        villageEnterScheduled = true
        local okCall, seq = pcall(function()
            return threadpool:delay(VILLAGE_ENTER_DELAY, delayedCheck)
        end)
        if okCall and seq then return end
        villageEnterScheduled = false
    end
    local dispatched = false
    if type(threadpool) == "table" and type(threadpool.work) == "function" then
        local okCall, wok = pcall(function() return threadpool:work(villageCheckAndGenerate) end)
        if okCall and wok then dispatched = true end
    end
    if not dispatched then villageCheckAndGenerate() end
end

local VILLAGE_GROUND_CACHE = {}
local VILLAGE_ROAD_CACHE = {}
local function ClearGroundCache()
    VILLAGE_GROUND_CACHE = {}
    VILLAGE_ROAD_CACHE = {}
end

local function IsSolidGround(id)
    return id ~= nil and id ~= 0 and id ~= 3 and id ~= 4 and id ~= 5 and id ~= 6
           and id ~= 224 and id ~= 243
end

function ScanGroundFull(x, z)
    if not (CurWorld and CurWorld.getBlockID) then return nil end
    local top = math.min(160, 256)
    for y = top, 1, -1 do
        local ok, id = pcall(CurWorld.getBlockID, CurWorld, x, y, z)
        if not ok then break end
        if IsSolidGround(id) then return y end
    end
    return nil
end

local SCAN_UP   = 8
local SCAN_DOWN = 40

function GroundYAt(x, z, centerY)
    x = math.floor(x); z = math.floor(z)
    local key = x .. ":" .. z
    local v = VILLAGE_GROUND_CACHE[key]
    if v ~= nil then return v end
    local h
    local cy = centerY or 128

    if CurWorld and CurWorld.getBlockID then
        local yTop = math.min(cy + SCAN_UP, 256)
        local yBot = math.max(cy - SCAN_DOWN, 1)
        for y = yTop, yBot, -1 do
            local ok, id = pcall(CurWorld.getBlockID, CurWorld, x, y, z)
            if not ok then break end
            if IsSolidGround(id) then h = y; break end
        end
        if not h then h = ScanGroundFull(x, z) end
    end

    if not h and GetRealTerrainHeight then
        local ok, r = pcall(GetRealTerrainHeight, x, z)
        if ok and type(r) == "number" and r > 0 and r <= 160 then h = math.floor(r) end
    end
    if not h then h = cy end
    VILLAGE_GROUND_CACHE[key] = h
    return h
end

local function IsLiquid(id)
    return id == 3 or id == 4 or id == 5 or id == 6
end
function RoadYAt(x, z, centerY)
    x = math.floor(x); z = math.floor(z)
    local key = x .. ":" .. z
    local cached = VILLAGE_ROAD_CACHE[key]
    if cached ~= nil then return cached[1], cached[2] end

    local cy = centerY or 128
    local y, need206
    if CurWorld and CurWorld.getBlockID then
        local yTop = math.min(cy + SCAN_UP, 256)
        local yBot = math.max(cy - SCAN_DOWN, 1)
        for yScan = yTop, yBot, -1 do
            local ok, id = pcall(CurWorld.getBlockID, CurWorld, x, yScan, z)
            if not ok then break end
            if IsLiquid(id) then
                y, need206 = yScan, true
                break
            elseif IsSolidGround(id) then
                y, need206 = yScan, false
                break
            end
        end
    end
    if not y then
        y, need206 = GroundYAt(x, z, cy), false
    end
    VILLAGE_ROAD_CACHE[key] = { y, need206 }
    return y, need206
end

local ROAD_ID = 107
local ROAD_W = 3
local GRASS_ID = 224

local BLOCK_WATER = 3
local BLOCK_STONE = 505
local BLOCK_FENCE = 534

VILLAGE_CLEAR_TREES = true
VILLAGE_TREE_IDS = {
    [200] = true, [201] = true, [202] = true, [203] = true, [204] = true, [205] = true,
    [254] = true, [257] = true, [260] = true, [306] = true,
    [218] = true, [219] = true, [220] = true, [221] = true, [222] = true, [223] = true,
    [244] = true, [255] = true, [258] = true,
    [212] = true, [213] = true, [214] = true, [215] = true, [216] = true, [217] = true,
    [232] = true, [256] = true, [259] = true,
}
local function IsTreeBlock(id)
    local t = VILLAGE_TREE_IDS
    return type(t) == "table" and type(id) == "number" and t[math.floor(id)] == true
end

local function rnd(seed, a, b)
    local s = (seed or 1) % 1000003
    local h = (s * 97 + a * 31 + b * 17 + 12345) % 1000003
    h = (h * 911 + 123457) % 1000003
    h = (h * 677 + a * 53 + 7919) % 1000003
    return (h % 10007) / 10007
end

local function getLayout(seed, sizeOverride)
    seed = seed or 1
    local M = 16

    local arms = {
        up    = 12 + math.floor(rnd(seed, 80, 1) * 27),
        down  = 12 + math.floor(rnd(seed, 80, 2) * 27),
        left  = 12 + math.floor(rnd(seed, 81, 1) * 27),
        right = 12 + math.floor(rnd(seed, 81, 2) * 27),
    }

    local cx = arms.left + M
    local hz = arms.up + M
    local size = math.max(arms.left + arms.right, arms.up + arms.down) + 2 * M
    if sizeOverride and sizeOverride > size then size = math.floor(sizeOverride) end

    local plazaR = 3 + math.floor(rnd(seed, 99, 9) * 3)
    local wellR  = 2

    return {
        size = size, center = cx, hz = hz, arms = arms,
        plazaR = plazaR, wellR = wellR,
    }
end

function GetVillageLayout(seed, size)
    return getLayout(seed, size)
end

local function computeRoadCells(seed, L)
    L = L or getLayout(seed)
    seed = seed or 1
    local cells, seen = {}, {}
    local function addCell(cx, cz, dir)
        if cx < 1 or cx > L.size or cz < 1 or cz > L.size then return end
        local key = cx .. "," .. cz
        if not seen[key] then
            seen[key] = true
            cells[#cells + 1] = {cx, cz, dir}
        end
    end
    local function vline(x, z1, z2)
        for cz = z1, z2 do addCell(x, cz, 3) end
    end
    local function hline(z, x1, x2)
        for cx = x1, x2 do addCell(cx, z, 1) end
    end

    local hz = L.hz
    local C  = L.center
    local S  = L.size

    local A = L.arms
    local vTop   = hz - A.up
    local vBot   = hz + A.down
    local hLeft  = C - A.left
    local hRight = C + A.right
    vline(C, vTop, vBot)
    hline(hz, hLeft, hRight)

    local DIRS = {{1,0},{-1,0},{0,1},{0,-1}}
    local function seg(dir, cx, cz, len)
        for _ = 1, len do
            local nx = cx + DIRS[dir][1]
            local nz = cz + DIRS[dir][2]
            if nx < 2 or nx > S-1 or nz < 2 or nz > S-1 then break end
            cx, cz = nx, nz
            addCell(cx, cz, dir)
        end
        return cx, cz
    end

    local ENDS = {
        {cands = {1, 2}, x = C,      z = vTop, tag = 301},
        {cands = {1, 2}, x = C,      z = vBot, tag = 302},
        {cands = {3, 4}, x = hLeft,  z = hz,   tag = 303},
        {cands = {3, 4}, x = hRight, z = hz,   tag = 304},
    }
    for i = 4, 2, -1 do
        local j = 1 + math.floor(rnd(seed, 310, i) * i)
        local tmp = ENDS[i]
        ENDS[i] = ENDS[j]
        ENDS[j] = tmp
    end
    for i = 1, 2 do
        local e = ENDS[i]
        local dir = e.cands[1 + math.floor(rnd(seed, e.tag, 1) * #e.cands)]
        local len = 8 + math.floor(rnd(seed, e.tag, 2) * 7)
        seg(dir, e.x, e.z, len)
    end

    return cells
end

function GetRoadCenterline(seed, size)
    local L = getLayout(seed, size)
    local src = computeRoadCells(seed, L)
    local out = {}
    for i, c in ipairs(src) do
        out[i] = {c[1] - L.center, c[2] - L.hz, c[3]}
    end
    return out
end

local function buildCenter(cx, cy, cz, L)
    local CX, CZ, PR = L.center, L.hz, L.plazaR
    local function b(dx, dy, dz, id, meta)
        local wx, wz = cx + dx - CX, cz + dz - CZ
        local gy, need206 = RoadYAt(wx, wz, cy)
        if need206 and id == ROAD_ID then id = 206 end
        CurWorld:setBlockAll(wx, gy + dy, wz, id, meta or 0)
    end
    for dx = CX - PR, CX + PR do
        for dz = CZ - PR, CZ + PR do
            if VillageExpired() then break end
            b(dx, 0, dz, ROAD_ID, 0)
        end
    end
    if VillageWell then
        VillageWell(cx - 4, GroundYAt(cx, cz, cy), cz - 4)
    end
end

function GenerateVillageRoads(cx, cy, cz, seed, size)
    seed = seed or 1
    local L = getLayout(seed, size)
    local placed = {}
    local function put(dx, dz)
        if dx < 1 or dx > L.size or dz < 1 or dz > L.size then return end
        local key = dx .. "," .. dz
        if not placed[key] then
            placed[key] = true
            local wx, wz = cx + dx - L.center, cz + dz - L.hz
            local gy, need206 = RoadYAt(wx, wz, cy)
            local rid = need206 and 206 or ROAD_ID
            CurWorld:setBlockAll(wx, gy, wz, rid, 0)
        end
    end

    local cl = computeRoadCells(seed, L)
    local cellSet = {}
    for _, c in ipairs(cl) do cellSet[c[1] .. "," .. c[2]] = true end
    local function hasCell(x, z) return cellSet[x .. "," .. z] == true end
    for _, c in ipairs(cl) do
        if VillageExpired() then break end
        local x, z, dir = c[1], c[2], c[3]
        if (hasCell(x-1, z) or hasCell(x+1, z)) and (hasCell(x, z-1) or hasCell(x, z+1)) then
            for dx = -1, 1 do
                for dz = -1, 1 do put(x + dx, z + dz) end
            end
        elseif dir == 1 or dir == 2 then
            put(x, z - 1); put(x, z); put(x, z + 1)
        else
            put(x - 1, z); put(x, z); put(x + 1, z)
        end
    end

    buildCenter(cx, cy, cz, L)

    local count = 0
    for _ in pairs(placed) do count = count + 1 end
    return count
end

function GetVillageLots(seed, size)
    seed = seed or 1
    local L = getLayout(seed, size)
    local blocked = {}
    local function block(dx, dz, r)
        for a = -r, r do
            for b = -r, r do
                local px, pz = dx + a, dz + b
                if px >= 1 and px <= L.size and pz >= 1 and pz <= L.size then
                    blocked[px .. "," .. pz] = true
                end
            end
        end
    end
    for _, c in ipairs(computeRoadCells(seed, L)) do block(c[1], c[2], 2) end
    block(L.center, L.hz, L.plazaR + 1)

    local used, lots = {}, {}
    for z = 1, L.size do
        for x = 1, L.size do
            local k = x .. "," .. z
            if not blocked[k] and not used[k] then
                local x2 = x
                while x2 < L.size do
                    local nk = (x2 + 1) .. "," .. z
                    if blocked[nk] or used[nk] then break end
                    x2 = x2 + 1
                end
                local z2 = z
                while z2 < L.size do
                    local ok = true
                    for xx = x, x2 do
                        local nk = xx .. "," .. (z2 + 1)
                        if blocked[nk] or used[nk] then ok = false; break end
                    end
                    if not ok then break end
                    z2 = z2 + 1
                end
                local w, h = x2 - x + 1, z2 - z + 1
                if w >= 9 and h >= 9 then
                    lots[#lots + 1] = {
                        x1 = x - L.center, z1 = z - L.hz,
                        x2 = x2 - L.center, z2 = z2 - L.hz,
                        w = w, h = h,
                    }
                    for xx = x, x2 do
                        for zz = z, z2 do used[xx .. "," .. zz] = true end
                    end
                end
            end
        end
    end
    return lots
end


VILLAGE_TREE_PAD = 4
local TREE_SCAN_UP = 14

local function clearColumnOnce(wx, wz, cy, doGrass, doTree)
    local gb = CurWorld.getBlockID
    local sb = CurWorld.setBlockAll
    local top = math.min(cy + TREE_SCAN_UP, 255)
    local lo = math.max(cy - 8, 1)
    local grass, tree = 0, 0
    for y = top, lo, -1 do
        local ok, id = pcall(gb, CurWorld, wx, y, wz)
        if not ok then break end
        if id == GRASS_ID then
            if doGrass then
                local okSet = pcall(sb, CurWorld, wx, y, wz, 0, 0)
                if okSet then grass = grass + 1 end
            end
        elseif IsTreeBlock(id) then
            if doTree then
                local okSet = pcall(sb, CurWorld, wx, y, wz, 0, 0)
                if okSet then tree = tree + 1 end
            end
        elseif id ~= nil and id ~= 0 and not IsLiquid(id) and id ~= 243 then
            break
        end
    end
    return grass, tree
end

local function clearOvergrowth(cx, cy, cz, seed, size, doGrass, doTree)
    if not (CurWorld and CurWorld.getBlockID and CurWorld.setBlockAll) then return 0 end
    if not doGrass and not doTree then return 0 end
    seed = seed or 1
    local L = getLayout(seed, size)
    local pad = doTree and (VILLAGE_TREE_PAD or 0) or 0
    local x1, x2 = 1 - L.center - pad, L.size - L.center + pad
    local z1, z2 = 1 - L.hz - pad, L.size - L.hz + pad
    local grassTotal, treeTotal = 0, 0
    for dx = x1, x2 do
        for dz = z1, z2 do
            if VillageExpired() then return grassTotal + treeTotal end
            local wx, wz = cx + dx, cz + dz
            local g, t = clearColumnOnce(wx, wz, cy, doGrass, doTree)
            grassTotal = grassTotal + g
            treeTotal = treeTotal + t
        end
    end
    return grassTotal + treeTotal
end

function ClearVillageGrass(cx, cy, cz, seed, size)
    return clearOvergrowth(cx, cy, cz, seed, size, true, false)
end

function ClearVillageTrees(cx, cy, cz, seed, size)
    if VILLAGE_CLEAR_TREES == false then return 0 end
    return clearOvergrowth(cx, cy, cz, seed, size, false, true)
end

function ClearVillageOvergrowth(cx, cy, cz, seed, size)
    local doTree = (VILLAGE_CLEAR_TREES ~= false)
    return clearOvergrowth(cx, cy, cz, seed, size, true, doTree)
end

function GenerateVillageMain(x, y, z, seed, size)
    InstallSafeBlockWrite()
    ClearGroundCache()

    local stages = {
        { name = "清草", fn = function()
            ClearVillageOvergrowth(x, y, z, seed, size)
        end },
        { name = "道路水井", fn = function()
            GenerateVillageRoads(x, y, z, seed, size)
        end },
        { name = "建筑", fn = function()
            PlaceVillageBuildings(x, y, z, seed, size)
        end },
    }
    local n = #stages

    local function finishAll()
        VILLAGE_GENERATING = false
    end

    local STAGE_GAP = { [1] = 1, [2] = 2 }

    for i = 1, n do
        local name = stages[i].name
        runStage(name, stages[i].fn)

        local nextName = stages[i + 1] and stages[i + 1].name
        if nextName and nextName ~= "建筑" then
            local gap = STAGE_GAP[i] or 0
            if gap > 0 then
                local canWait = type(threadpool) == "table"
                    and type(threadpool.wait) == "function"
                    and threadpool.running ~= nil
                    and type(threadpool.env) == "table"
                    and threadpool.env.msec ~= nil
                if canWait then threadpool:wait(gap) end
            end
        end
    end
    finishAll()
end
