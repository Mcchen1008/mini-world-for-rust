-- ============================================================
-- StrongholdVanilla.lua —— 严格按 MC 1.12.2
--   net.minecraft.world.gen.structure.StructureStrongholdPieces (SSP.java)
--   1:1 复刻的 Lua 版末地要塞生成器。
--
-- 与旧 StrongholdGen.lua 的区别：
--   * 完全采用原版 boundingBox 递归拼接（getComponentToAddBoundingBox /
--     findIntersecting），而不是自创的"网格 cell + level*12"。
--   * 连续世界 Y 坐标：楼梯房 createPiece 偏移 -7、高 11，高门 y+7 / 低门 y+1，
--     天然跨层（这是"楼梯能真正上下"的根本）。
--   * 房间布局逐条照抄 addComponentParts；门用 placeDoor 四种门型。
--   * Java Random (LCG) 保证随机的统计行为与原版一致。
--
-- 对外接口与旧文件一致：GenerateStrongholdInNewWorld() + ROOM_TEMPLATES/ROOM_SIZE。
-- 用法：游戏里把本文件作为 StrongholdGen.lua 加载即可；预览脚本改 GEN_FILE 指向本文件。
-- ============================================================

-- ---------------- 方块 ID（沿用项目已核对的 Mini World 映射） ----------------
local B = {
    AIR=0, WALL=501, CRACKED=502, MOSSY=503, SILVERFISH=504, COBBLE=505,
    PLANK=206, BOOKSHELF=820, CHEST=801, TORCH=817, SLAB=511, DSLAB=511,
    IRONBAR=526, LADDER=813, FENCE=553, LAVA=6, WATER=4,
    OAKDOOR=812, IRONDOOR=814, BUTTON=715, STONESTAIRS=531,
    WEB=803, FRAME=8, PORTAL=9, SPAWNER=801,
}
local DSLAB_DATA = 2   -- 双层半砖 = 完整方块（半砖 data=2）
local DOOR_UPPER = 4   -- 门上半（引擎源码：上半 4 不镜像）

-- ---------------- Java java.util.Random（LCG，1:1） ----------------
local RNG = {}
RNG.__index = RNG
local MULT, ADD, MASK = 25214903917, 11, 281474976710656  -- 0x5DEECE66D, 0xB, 2^48
local function jseed(s) return (s % MASK + MASK) % MASK end
function RNG.new(seed)
    return setmetatable({ s = jseed(seed) }, RNG)
end
function RNG:next(bits)
    self.s = (self.s * MULT + ADD) % MASK
    return math.floor(self.s / (2 ^ (48 - bits)))
end
function RNG:nextInt(bound)
    if bound <= 0 then return 0 end
    -- 统一走拒绝采样（对 2 的幂也正确），不依赖 Lua 5.3 的位运算，兼容 5.1
    local bits, val
    repeat
        bits = self:next(31); val = bits % bound
    until bits - val + (bound - 1) < 2147483648
    return val
end
function RNG:nextFloat() return self:next(24) / 16777216 end
function RNG:nextBoolean() return self:next(1) == 1 end

-- ---------------- EnumFacing（水平四向） ----------------
-- 用字符串 N/S/E/W；coordBaseMode 即房间的朝向。
local OPPOSITE = { N="S", S="N", E="W", W="E" }
local function rotateY(f) return ({ N="E", E="S", S="W", W="N" })[f] end
local function facingAxisDir(f)  -- 该朝向指向的世界轴单位向量
    return ({ N={0,-1}, S={0,1}, E={1,0}, W={-1,0} })[f]
end

-- ---------------- StructureBoundingBox ----------------
local BB = {}
BB.__index = BB
local function bb(minX,minY,minZ,maxX,maxY,maxZ)
    return setmetatable({minX=minX,minY=minY,minZ=minZ,maxX=maxX,maxY=maxY,maxZ=maxZ}, BB)
end
function BB:intersects(o)
    return self.minX <= o.maxX and self.maxX >= o.minX
       and self.minY <= o.maxY and self.maxY >= o.minY
       and self.minZ <= o.maxZ and self.maxZ >= o.minZ
end

-- 源码 StructureBoundingBox.getComponentToAddBoundingBox(x,y,z, ox,oy,oz, sx,sy,sz, facing)
local function getComponentToAddBoundingBox(x,y,z, ox,oy,oz, sx,sy,sz, f)
    if not f then return bb(x, y, z, x+sx-1, y+sy-1, z+sz-1) end
    if f=="N" then return bb(x+ox, y+oy, z-oz-sz+1, x+ox+sx-1, y+oy+sy-1, z-oz) end
    if f=="S" then return bb(x+ox, y+oy, z+oz, x+ox+sx-1, y+oy+sy-1, z+oz+sz-1) end
    if f=="W" then return bb(x-oz-sz+1, y+oy, z+ox, x-oz, y+oy+sy-1, z+ox+sx-1) end
    if f=="E" then return bb(x+oz, y+oy, z+ox, x+oz+sz-1, y+oy+sy-1, z+ox+sx-1) end
end

-- 世界方块写入（由外部注入；预览/游戏各自实现）
local SET = function(x,y,z,id,data) end
local function setWorld(x,y,z,id,data) SET(x,y,z,id or 0,data or 0) end

-- 组件上下文：局部坐标 -> 世界坐标（源码 getXWithOffset/getYWithOffset/getZWithOffset）
local function worldPos(c, x, y, z)
    local b, f = c.bb, c.facing
    local wx, wz
    -- 修正：原版 getXWithOffset/getZWithOffset 的 N/S/W/E 镜像必须成对正确，
    -- 否则门洞画在错误墙面，bbox 虽贴合但房间彼此断开。
    if     f=="N" then wx, wz = b.maxX - x,     b.minZ + z
    elseif f=="S" then wx, wz = b.minX + x,     b.maxZ - z
    elseif f=="W" then wx, wz = b.maxX - z,     b.minZ + x
    else              wx, wz = b.minX + z,     b.maxZ - x end
    return wx, b.minY + y, wz
end

-- fillWithBlocks / fillWithRandomizedBlocks 的局部填充器
local function fill(c, x1,y1,z1, x2,y2,z2, id, data)
    for x=x1,x2 do for y=y1,y2 do for z=z1,z2 do
        local wx,wy,wz = worldPos(c, x,y,z)
        setWorld(wx,wy,wz, id, data)
    end end end
end
local function fillRandom(c, x1,y1,z1, x2,y2,z2, wall)
    -- 原版 fillWithRandomizedBlocks + Stones.selectBlocks(wall=edge)：
    -- 遍历整盒，边界(edge)放石砖，内部放 AIR。此前误把 wall 当成"整盒填墙"，
    -- 导致房间内部全是实心石砖、进不去人。真正决定石砖/AIR 的是格子是否在边界。
    for x=x1,x2 do for y=y1,y2 do for z=z1,z2 do
        local edge = (x==x1 or x==x2 or y==y1 or y==y2 or z==z1 or z==z2)
        local id
        if edge then
            local f = c.rng:nextFloat()
            if     f < 0.20 then id = B.CRACKED
            elseif f < 0.50 then id = B.MOSSY
            elseif f < 0.55 then id = B.SILVERFISH
            else              id = B.WALL end
        else id = B.AIR end
        local wx,wy,wz = worldPos(c, x,y,z)
        setWorld(wx,wy,wz, id, 0)
    end end end
end
local function put(c, x,y,z, id, data)
    local wx,wy,wz = worldPos(c, x,y,z)
    setWorld(wx,wy,wz, id, data)
end

-- ---------------- placeDoor（源码 1496-1540，四种门型，1:1） ----------------
local function placeDoor(c, door, x, y, z)
    if door=="OPENING" then
        fill(c, x,y,z, x+2,y+2,z, B.AIR, 0)
    elseif door=="WOOD_DOOR" then
        put(c,x,y,z,B.WALL); put(c,x,y+1,z,B.WALL); put(c,x,y+2,z,B.WALL)
        put(c,x+1,y+2,z,B.WALL); put(c,x+2,y+2,z,B.WALL)
        put(c,x+2,y+1,z,B.WALL); put(c,x+2,y,z,B.WALL)
        put(c,x+1,y,z,B.OAKDOOR,0); put(c,x+1,y+1,z,B.OAKDOOR,DOOR_UPPER)
    elseif door=="GRATES" then
        put(c,x+1,y,z,B.AIR); put(c,x+1,y+1,z,B.AIR)
        put(c,x,y,z,B.IRONBAR); put(c,x,y+1,z,B.IRONBAR); put(c,x,y+2,z,B.IRONBAR)
        put(c,x+1,y+2,z,B.IRONBAR); put(c,x+2,y+2,z,B.IRONBAR)
        put(c,x+2,y+1,z,B.IRONBAR); put(c,x+2,y,z,B.IRONBAR)
    elseif door=="IRON_DOOR" then
        put(c,x,y,z,B.WALL); put(c,x,y+1,z,B.WALL); put(c,x,y+2,z,B.WALL)
        put(c,x+1,y+2,z,B.WALL); put(c,x+2,y+2,z,B.WALL)
        put(c,x+2,y+1,z,B.WALL); put(c,x+2,y,z,B.WALL)
        put(c,x+1,y,z,B.IRONDOOR,0); put(c,x+1,y+1,z,B.IRONDOOR,DOOR_UPPER)
        put(c,x+2,y+1,z+1,B.BUTTON); put(c,x+2,y+1,z-1,B.BUTTON)
    end
end
local function randomDoor(rng)  -- 源码 getRandomDoor
    local i = rng:nextInt(5)
    if i==2 then return "WOOD_DOOR" end
    if i==3 then return "GRATES" end
    if i==4 then return "IRON_DOOR" end
    return "OPENING"
end

-- ============================================================
-- 各房间 addComponentParts（源码逐条照抄）
--   c = { bb=..., facing=..., rng=..., entryDoor=..., roomType=... }
-- ============================================================
local PARTS = {}

PARTS.Straight = function(c)
    local cx=c.co
    fillRandom(c,0,0,0, 4,4,6, true)
    placeDoor(c, c.entryDoor, 1,1,0)
    placeDoor(c, "OPENING", 1,1,6)
    -- 源码 4 处 10% 概率火把（朝东 data=1 / 朝西 data=0）
    if c.rng:nextFloat()<0.1 then put(c,1,2,1,B.TORCH,1) end
    if c.rng:nextFloat()<0.1 then put(c,3,2,1,B.TORCH,0) end
    if c.rng:nextFloat()<0.1 then put(c,1,2,5,B.TORCH,1) end
    if c.rng:nextFloat()<0.1 then put(c,3,2,5,B.TORCH,0) end
    if cx.expandsX then fill(c,0,1,2, 0,3,4, B.AIR,0) end
    if cx.expandsZ then fill(c,4,1,2, 4,3,4, B.AIR,0) end
end

PARTS.ChestCorridor = function(c)
    fillRandom(c,0,0,0, 4,4,6, true)
    placeDoor(c, c.entryDoor, 1,1,0)
    placeDoor(c, "OPENING", 1,1,6)
    fill(c,3,1,2, 3,1,4, B.WALL,0)
    put(c,3,1,1,B.SLAB,0); put(c,3,1,5,B.SLAB,0)
    put(c,3,2,2,B.SLAB,0); put(c,3,2,4,B.SLAB,0)
    for i=2,4 do put(c,2,1,i,B.SLAB,0) end
    put(c,3,2,3,B.CHEST,0)
end

PARTS.Corridor = function(c)
    local steps = c.co and c.co.steps or 1
    for i=0,steps-1 do
        for x=0,4 do put(c,x,0,i,B.WALL,0) end
        for j=1,3 do
            put(c,0,j,i,B.WALL,0); put(c,4,j,i,B.WALL,0)
            for x=1,3 do put(c,x,j,i,B.AIR,0) end
        end
        for x=0,4 do put(c,x,4,i,B.WALL,0) end
    end
end

PARTS.LeftTurn = function(c)
    fillRandom(c,0,0,0, 4,4,4, true)
    placeDoor(c, c.entryDoor, 1,1,0)
    if c.facing~="N" and c.facing~="E" then fill(c,4,1,1, 4,3,3, B.AIR,0)
    else fill(c,0,1,1, 0,3,3, B.AIR,0) end
end
PARTS.RightTurn = function(c)
    fillRandom(c,0,0,0, 4,4,4, true)
    placeDoor(c, c.entryDoor, 1,1,0)
    if c.facing~="N" and c.facing~="E" then fill(c,0,1,1, 0,3,3, B.AIR,0)
    else fill(c,4,1,1, 4,3,3, B.AIR,0) end
end

PARTS.Prison = function(c)
    fillRandom(c,0,0,0, 8,4,10, true)
    placeDoor(c, c.entryDoor, 1,1,0)
    fill(c,1,1,10, 3,3,10, B.AIR,0)
    for _,z in ipairs({1,3,7,9}) do fillRandom(c,4,1,z, 4,3,z, false); fill(c,4,1,z,4,3,z,B.WALL,0) end
    fill(c,4,1,4, 4,3,6, B.IRONBAR,0)
    fill(c,5,1,5, 7,3,5, B.IRONBAR,0)
    put(c,4,3,2,B.IRONBAR); put(c,4,3,8,B.IRONBAR)
    for _,z in ipairs({2,8}) do put(c,4,1,z,B.IRONDOOR,0); put(c,4,2,z,B.IRONDOOR,DOOR_UPPER) end
end

PARTS.Crossing = function(c)
    local ll,lh,rl,rh = c.co.leftLow,c.co.leftHigh,c.co.rightLow,c.co.rightHigh
    fillRandom(c,0,0,0, 9,8,10, true)
    placeDoor(c, c.entryDoor, 4,3,0)
    if ll then fill(c,0,3,1, 0,5,3, B.AIR,0) end
    if rl then fill(c,9,3,1, 9,5,3, B.AIR,0) end
    if lh then fill(c,0,5,7, 0,7,9, B.AIR,0) end
    if rh then fill(c,9,5,7, 9,7,9, B.AIR,0) end
    fill(c,5,1,10, 7,3,10, B.AIR,0)
    fillRandom(c,1,2,1, 8,2,6, false)
    fillRandom(c,4,1,5, 4,4,9, false)
    fillRandom(c,8,1,5, 8,4,9, false)
    fillRandom(c,1,4,7, 3,4,9, false)
    fillRandom(c,1,3,5, 3,3,6, false)
    fill(c,1,3,4, 3,3,4, B.SLAB,0); fill(c,1,4,6, 3,4,6, B.SLAB,0)
    fillRandom(c,5,1,7, 7,1,8, false)
    fill(c,5,1,9, 7,1,9, B.SLAB,0); fill(c,5,2,7, 7,2,7, B.SLAB,0)
    fill(c,4,5,7, 4,5,9, B.SLAB,0); fill(c,8,5,7, 8,5,9, B.SLAB,0)
    fill(c,5,5,7, 7,5,9, B.SLAB, DSLAB_DATA)
    put(c,6,5,6,B.TORCH,2)  -- 朝南
end

PARTS.RoomCrossing = function(c)
    local t = c.co.roomType or 0
    fillRandom(c,0,0,0, 10,6,10, true)
    placeDoor(c, c.entryDoor, 4,1,0)
    fill(c,4,1,10, 6,3,10, B.AIR,0)
    fill(c,0,1,4, 0,3,6, B.AIR,0)
    fill(c,10,1,4, 10,3,6, B.AIR,0)
    if t==0 then
        for y=1,3 do put(c,5,y,5,B.WALL) end
        put(c,4,3,5,B.TORCH,0); put(c,6,3,5,B.TORCH,1)
        put(c,5,3,4,B.TORCH,2); put(c,5,3,6,B.TORCH,3)
        for _,x in ipairs({4,5,6}) do for _,z in ipairs({4,5,6}) do
            if not (x==5 and z==5) then put(c,x,1,z,B.SLAB) end
        end end
    elseif t==1 then
        for i=0,4 do
            put(c,3,1,3+i,B.WALL); put(c,7,1,3+i,B.WALL)
            put(c,3+i,1,3,B.WALL); put(c,3+i,1,7,B.WALL)
        end
        for y=1,3 do put(c,5,y,5,B.WALL) end
        put(c,5,4,5,B.WATER)
    elseif t==2 then
        for i=1,9 do put(c,1,3,i,B.COBBLE); put(c,9,3,i,B.COBBLE) end
        for i=1,9 do put(c,i,3,1,B.COBBLE); put(c,i,3,9,B.COBBLE) end
        for _,p in ipairs({{5,4},{5,6},{4,5},{6,5}}) do put(c,p[1],1,p[2],B.COBBLE); put(c,p[1],3,p[2],B.COBBLE) end
        for k=1,3 do for _,x in ipairs({4,6}) do for _,z in ipairs({4,6}) do put(c,x,k,z,B.COBBLE) end end end
        put(c,5,3,5,B.TORCH)
        for l=2,8 do
            put(c,2,3,l,B.PLANK); put(c,3,3,l,B.PLANK)
            if l<=3 or l>=7 then for x=4,6 do put(c,x,3,l,B.PLANK) end end
            put(c,7,3,l,B.PLANK); put(c,8,3,l,B.PLANK)
        end
        for y=1,3 do put(c,9,y,3,B.LADDER,3) end
        put(c,3,4,8,B.CHEST)
    end
    -- t=3/4 源码无装饰 => 空房
end

PARTS.Library = function(c)
    local big = c.co.isLargeRoom
    local i = big and 11 or 6
    fillRandom(c,0,0,0, 13,i-1,14, true)
    placeDoor(c, c.entryDoor, 4,1,0)
    -- 蜘蛛网（源码 7%）略：装饰，不影响结构
    for l=1,13 do
        if (l-1)%4==0 then
            fill(c,1,1,l, 1,4,l, B.PLANK); fill(c,12,1,l, 12,4,l, B.PLANK)
            put(c,2,3,l,B.TORCH,1); put(c,11,3,l,B.TORCH,0)
            if big then fill(c,1,6,l,1,9,l,B.PLANK); fill(c,12,6,l,12,9,l,B.PLANK) end
        else
            fill(c,1,1,l, 1,4,l, B.BOOKSHELF); fill(c,12,1,l, 12,4,l, B.BOOKSHELF)
            if big then fill(c,1,6,l,1,9,l,B.BOOKSHELF); fill(c,12,6,l,12,9,l,B.BOOKSHELF) end
        end
    end
    for k1=3,12,2 do
        fill(c,3,1,k1, 4,3,k1, B.BOOKSHELF)
        fill(c,6,1,k1, 7,3,k1, B.BOOKSHELF)
        fill(c,9,1,k1, 10,3,k1, B.BOOKSHELF)
    end
    if big then
        fill(c,1,5,1, 3,5,13, B.PLANK); fill(c,10,5,1, 12,5,13, B.PLANK)
        fill(c,4,5,1, 9,5,2, B.PLANK); fill(c,4,5,12, 9,5,13, B.PLANK)
        for _,p in ipairs({{9,5,11},{8,5,11},{9,5,10}}) do put(c,p[1],p[2],p[3],B.PLANK) end
        fill(c,3,6,2, 3,6,12, B.FENCE); fill(c,10,6,2, 10,6,10, B.FENCE)
        fill(c,4,6,2, 9,6,2, B.FENCE); fill(c,4,6,12, 8,6,12, B.FENCE)
        for _,p in ipairs({{9,6,11},{8,6,11},{9,6,10}}) do put(c,p[1],p[2],p[3],B.FENCE) end
        fill(c,10,1,13, 10,7,13, B.LADDER,2)  -- 朝南
        for _,p in ipairs({{6,9,7},{7,9,7},{6,8,7},{7,8,7},{6,7,7},{7,7,7},
                           {5,7,7},{8,7,7},{6,7,6},{6,7,8},{7,7,6},{7,7,8}}) do
            put(c,p[1],p[2],p[3],B.FENCE)
        end
        for _,p in ipairs({{5,8,7},{8,8,7},{6,8,6},{6,8,8},{7,8,6},{7,8,8}}) do
            put(c,p[1],p[2],p[3],B.TORCH,4)
        end
    end
    put(c,3,3,5,B.CHEST)
end

PARTS.PortalRoom = function(c)
    fillRandom(c,0,0,0, 10,7,15, false)
    placeDoor(c, "GRATES", 4,1,0)
    local y=6
    -- 源码 838-847
    fillRandom(c,1,y,1, 1,y,14, false); fillRandom(c,9,y,1, 9,y,14, false)
    fillRandom(c,2,y,1, 8,y,2, false); fillRandom(c,2,y,14, 8,y,14, false)
    fillRandom(c,1,1,1, 2,1,4, false); fillRandom(c,8,1,1, 9,1,4, false)
    fill(c,1,1,1, 1,1,3, B.LAVA); fill(c,9,1,1, 9,1,3, B.LAVA)
    fillRandom(c,3,1,8, 7,1,12, false); fill(c,4,1,9, 6,1,11, B.LAVA)
    for j=3,14,2 do fill(c,0,3,j, 0,4,j, B.IRONBAR); fill(c,10,3,j, 10,4,j, B.IRONBAR) end
    for i=2,8,2 do fill(c,i,3,15, i,4,15, B.IRONBAR) end
    -- 入口石砖阶梯（源码 860-870，石砖楼梯朝北 data=3）
    fillRandom(c,4,1,5, 6,1,7, false); fillRandom(c,4,2,6, 6,2,7, false)
    fillRandom(c,4,3,7, 6,3,7, false)
    for k=4,6 do
        put(c,k,1,4,B.STONESTAIRS,3); put(c,k,2,5,B.STONESTAIRS,3); put(c,k,3,6,B.STONESTAIRS,3)
    end
    -- 12 个末地门框（源码 885-896）
    local frames={{4,3,8},{5,3,8},{6,3,8},{4,3,12},{5,3,12},{6,3,12},
                  {3,3,9},{3,3,10},{3,3,11},{7,3,9},{7,3,10},{7,3,11}}
    for _,p in ipairs(frames) do put(c,p[1],p[2],p[3],B.FRAME,0) end
    -- 门心（源码 898-910：flag 全 true 才填；这里按原版填 portal）
    for x=4,6 do for z=9,11 do put(c,x,3,z,B.PORTAL) end end
    put(c,5,3,6,B.SPAWNER)  -- 蠹虫刷怪笼（占位）
end

-- ★ 楼梯：源码 1252-1271（螺旋）+ 1326-1343（直）——严格逐格
PARTS.Stairs = function(c)
    fillRandom(c,0,0,0, 4,10,4, true)
    placeDoor(c, c.entryDoor, 1,7,0)   -- 高门（上层）
    placeDoor(c, "OPENING", 1,1,4)     -- 低门（下层）
    local W, S = B.WALL, B.SLAB
    put(c,2,6,1,W); put(c,1,5,1,W); put(c,1,6,1,S)
    put(c,1,5,2,W); put(c,1,4,3,W); put(c,1,5,3,S)
    put(c,2,4,3,W); put(c,3,3,3,W); put(c,3,4,3,S)
    put(c,3,3,2,W); put(c,3,2,1,W); put(c,3,3,1,S)
    put(c,2,2,1,W); put(c,1,1,1,W); put(c,1,2,1,S)
    put(c,1,1,2,W); put(c,1,1,3,S)
end

PARTS.StairsStraight = function(c)
    fillRandom(c,0,0,0, 4,10,7, true)
    placeDoor(c, c.entryDoor, 1,7,0)
    placeDoor(c, "OPENING", 1,1,7)
    for i=0,5 do
        for x=1,3 do put(c,x,6-i,1+i,B.STONESTAIRS,2) end  -- 朝南
        if i<5 then for x=1,3 do put(c,x,5-i,1+i,B.WALL) end end
    end
end

-- ---------------- RoomCrossing 变体（hall/vault/room/roomEmpty） ----------------
local ROOMTYPE_OF = { hall=0, vault=1, room=2, roomEmpty=3 }
local function roomPart(t) return function(c) c.co = c.co or {}; c.co.roomType=t; PARTS.RoomCrossing(c) end end

-- ============================================================
-- 组件工厂：createPiece（包围盒 + 碰撞检测）
-- ============================================================
local components, startComp
local function findIntersecting(query)
    for _,c in ipairs(components) do if c.bb:intersects(query) then return c end end
    return nil
end
local function canGoDeeper(query) return query ~= nil and query.minY > 10 end

local PIECE_SIZES = {  -- createPiece 的 (ox,oy,oz, sx,sy,sz)
    Straight       = {-1,-1,0, 5,5,7},
    ChestCorridor  = {-1,-1,0, 5,5,7},
    Prison         = {-1,-1,0, 9,5,11},
    LeftTurn       = {-1,-1,0, 5,5,5},
    RightTurn      = {-1,-1,0, 5,5,5},
    Crossing       = {-4,-3,0, 10,9,11},
    RoomCrossing   = {-4,-1,0, 11,7,11},
    PortalRoom     = {-4,-1,0, 11,8,16},
    LibraryBig     = {-4,-1,0, 14,11,15},
    LibrarySmall   = {-4,-1,0, 14,6,15},
    Stairs         = {-1,-7,0, 5,11,5},
    StairsStraight = {-1,-7,0, 5,11,8},
}

local function newPiece(kind, rng, x,y,z, facing, ctype, extra)
    local sz = PIECE_SIZES[kind]
    if not sz then return nil end
    local q = getComponentToAddBoundingBox(x,y,z, sz[1],sz[2],sz[3], sz[4],sz[5],sz[6], facing)
    if not canGoDeeper(q) or findIntersecting(q) then return nil end
    local c = { kind=kind, bb=q, facing=facing, rng=rng, ctype=ctype,
                entryDoor=extra and extra.entryDoor or randomDoor(rng), co=extra or {} }
    c.co.isLargeRoom = (kind=="LibraryBig")
    return c
end

-- Library 特例：先大后小
local function makeLibrary(rng,x,y,z,facing,ctype)
    local c = newPiece("LibraryBig",rng,x,y,z,facing,ctype)
    if not c then c = newPiece("LibrarySmall",rng,x,y,z,facing,ctype) end
    if c then c.kind="Library"; c.part=PARTS.Library end
    return c
end

-- ============================================================
-- 权重表（源码 PIECE_WEIGHTS，1:1）
-- ============================================================
local PIECE_WEIGHTS = {
    {kind="Straight",       w=40, limit=0,  part=PARTS.Straight},
    {kind="Prison",         w=5,  limit=5,  part=PARTS.Prison},
    {kind="LeftTurn",       w=20, limit=0,  part=PARTS.LeftTurn},
    {kind="RightTurn",      w=20, limit=0,  part=PARTS.RightTurn},
    {kind="RoomCrossing",   w=10, limit=6,  part=ROOMTYPE_OF and PARTS.RoomCrossing},
    {kind="StairsStraight", w=5,  limit=5,  part=PARTS.StairsStraight},
    {kind="Stairs",         w=5,  limit=5,  part=PARTS.Stairs},
    {kind="Crossing",       w=5,  limit=4,  part=PARTS.Crossing},
    {kind="ChestCorridor",  w=5,  limit=4,  part=PARTS.ChestCorridor},
    {kind="Library",        w=10, limit=2,  part=PARTS.Library, minDepth=4},
    {kind="PortalRoom",     w=20, limit=1,  part=PARTS.PortalRoom, minDepth=5},
}
local pieceList, totalWeight, strongComponentType, lastPlaced = {}, 0, nil, nil
local function prepareStructurePieces()
    pieceList = {}
    for _,pw in ipairs(PIECE_WEIGHTS) do pw.spawned=0; pw.active=true; pieceList[#pieceList+1]=pw end
    strongComponentType, lastPlaced = nil, nil
end
local function canAddStructurePieces()
    local flag=false; totalWeight=0
    for _,pw in ipairs(pieceList) do
        if pw.limit>0 and pw.spawned<pw.limit then flag=true end
        totalWeight = totalWeight + pw.w
    end
    return flag
end

local function createByKind(kind, rng,x,y,z,facing,ctype,depth)
    if kind=="Straight"      then return newPiece("Straight",rng,x,y,z,facing,ctype) end
    if kind=="Prison"        then return newPiece("Prison",rng,x,y,z,facing,ctype) end
    if kind=="LeftTurn"      then return newPiece("LeftTurn",rng,x,y,z,facing,ctype) end
    if kind=="RightTurn"     then return newPiece("RightTurn",rng,x,y,z,facing,ctype) end
    if kind=="RoomCrossing"  then
        local c=newPiece("RoomCrossing",rng,x,y,z,facing,ctype,{roomType=rng:nextInt(5)})
        if c then c.part=PARTS.RoomCrossing end return c
    end
    if kind=="StairsStraight" then return newPiece("StairsStraight",rng,x,y,z,facing,ctype) end
    if kind=="Stairs"        then return newPiece("Stairs",rng,x,y,z,facing,ctype) end
    if kind=="Crossing"      then
        return newPiece("Crossing",rng,x,y,z,facing,ctype,
            {leftLow=rng:nextBoolean(),leftHigh=rng:nextBoolean(),
             rightLow=rng:nextBoolean(),rightHigh=(rng:nextInt(3)>0)})
    end
    if kind=="ChestCorridor" then return newPiece("ChestCorridor",rng,x,y,z,facing,ctype) end
    if kind=="Library"       then return makeLibrary(rng,x,y,z,facing,ctype) end
    if kind=="PortalRoom"    then
        local c=newPiece("PortalRoom",rng,x,y,z,facing,ctype)
        if c then startComp.strongholdPortalRoom=c end
        return c
    end
    return nil
end

local function findCorridorBox(rng,x,y,z,facing)
    local i=3
    local q=getComponentToAddBoundingBox(x,y,z,-1,-1,0, 5,5,4, facing)
    local hit=findIntersecting(q)
    if not hit then return nil end
    if hit.bb.minY==q.minY then
        for j=3,1,-1 do
            local t=getComponentToAddBoundingBox(x,y,z,-1,-1,0, 5,5,j-1, facing)
            if not hit.bb:intersects(t) then
                return getComponentToAddBoundingBox(x,y,z,-1,-1,0, 5,5,j, facing)
            end
        end
    end
    return nil
end

local function generatePieceFromSmallDoor(rng,x,y,z,facing,depth,ctype)
    if not canAddStructurePieces() then return nil end
    if strongComponentType then
        local t=strongComponentType; strongComponentType=nil
        local c=createByKind(t,rng,x,y,z,facing,ctype,depth)
        if c then return c end
    end
    for _=1,5 do
        local i=rng:nextInt(totalWeight)
        for _,pw in ipairs(pieceList) do
            i=i-pw.w
            if i<0 then
                local canMore = (pw.limit==0 or pw.spawned<pw.limit)
                if pw.minDepth then canMore = canMore and depth>pw.minDepth end
                if not canMore or pw==lastPlaced then break end
                local c=createByKind(pw.kind,rng,x,y,z,facing,ctype,depth)
                if c then
                    pw.spawned=pw.spawned+1; lastPlaced=pw
                    if pw.limit==0 or pw.spawned>=pw.limit then pw.active=false end
                    return c
                end
            end
        end
    end
    local q=findCorridorBox(rng,x,y,z,facing)
    if q and q.minY>1 then
        local c={kind="Corridor",bb=q,facing=facing,rng=rng,ctype=ctype,
                 co={steps=(facing=="E" or facing=="W") and (q.maxX-q.minX+1) or (q.maxZ-q.minZ+1)}}
        c.part=PARTS.Corridor
        return c
    end
    return nil
end

local function generateAndAddPiece(rng,x,y,z,facing,ctype)
    if ctype>50 then return nil end
    local sx,sz=startComp.bb.minX,startComp.bb.minZ
    if math.abs(x-sx)<=112 and math.abs(z-sz)<=112 then
        local c=generatePieceFromSmallDoor(rng,x,y,z,facing,ctype+1,ctype)
        if c then components[#components+1]=c; startComp.pendingChildren[#startComp.pendingChildren+1]=c end
        return c
    end
    return nil
end

-- ============================================================
-- 各房间 buildComponent（源码开门树）
--   getNextComponentNormal(fr,rand,p4,p5) / X(p4,p5) / Z(p4,p5)
--   p4=横向偏移, p5=入口Y偏移(1低 / 7高)
-- ============================================================
local function nextNormal(rng,c,p4,p5)
    local f=c.facing; local b=c.bb
    if f=="N" then return generateAndAddPiece(rng,b.minX+p4, b.minY+p5, b.minZ-1, f, c.ctype) end
    if f=="S" then return generateAndAddPiece(rng,b.minX+p4, b.minY+p5, b.maxZ+1, f, c.ctype) end
    if f=="W" then return generateAndAddPiece(rng,b.minX-1, b.minY+p5, b.minZ+p4, f, c.ctype) end
    if f=="E" then return generateAndAddPiece(rng,b.maxX+1, b.minY+p5, b.minZ+p4, f, c.ctype) end
end
local function nextX(rng,c,p4,p5)  -- 侧向 X：新房朝向 W/N
    local f=c.facing; local b=c.bb
    if f=="N" or f=="S" then return generateAndAddPiece(rng,b.minX-1, b.minY+p5, b.minZ+p4, "W", c.ctype)
    else return generateAndAddPiece(rng,b.minX+p4, b.minY+p5, b.minZ-1, "N", c.ctype) end
end
local function nextZ(rng,c,p4,p5)  -- 侧向 Z：新房朝向 E/S
    local f=c.facing; local b=c.bb
    if f=="N" or f=="S" then return generateAndAddPiece(rng,b.maxX+1, b.minY+p5, b.minZ+p4, "E", c.ctype)
    else return generateAndAddPiece(rng,b.minX+p4, b.minY+p5, b.maxZ+1, "S", c.ctype) end
end

local BUILD = {}
BUILD.Straight = function(rng,c)
    nextNormal(rng,c,1,1)
    if c.co.expandsX then nextX(rng,c,1,2) end
    if c.co.expandsZ then nextZ(rng,c,1,2) end
end
BUILD.ChestCorridor = function(rng,c) nextNormal(rng,c,1,1) end
BUILD.Prison = function(rng,c) nextNormal(rng,c,1,1) end
BUILD.StairsStraight = function(rng,c) nextNormal(rng,c,1,1) end
BUILD.Stairs = function(rng,c)
    if c.co.source then strongComponentType="Crossing" end
    nextNormal(rng,c,1,1)
end
BUILD.Crossing = function(rng,c)
    local i,j=3,5
    if c.facing=="W" or c.facing=="N" then i,j=8-i,8-j end
    nextNormal(rng,c,5,1)
    if c.co.leftLow  then nextX(rng,c,i,1) end
    if c.co.leftHigh then nextX(rng,c,j,7) end
    if c.co.rightLow then nextZ(rng,c,i,1) end
    if c.co.rightHigh then nextZ(rng,c,j,7) end
end
BUILD.LeftTurn = function(rng,c)
    if c.facing~="N" and c.facing~="E" then nextZ(rng,c,1,1) else nextX(rng,c,1,1) end
end
BUILD.RightTurn = function(rng,c)
    if c.facing~="N" and c.facing~="E" then nextX(rng,c,1,1) else nextZ(rng,c,1,1) end
end
BUILD.RoomCrossing = function(rng,c)
    nextNormal(rng,c,4,1); nextX(rng,c,1,4); nextZ(rng,c,1,4)
end
BUILD.Library = function(rng,c) end
BUILD.PortalRoom = function(rng,c) end
BUILD.Corridor = function(rng,c) end

-- ============================================================
-- 主生成：复刻 MapGenStronghold 的组件树展开
-- ============================================================
local function generateTree(rng, wx, by, wz)
    prepareStructurePieces()
    components = {}
    -- 起点 Stairs2：boundingBox (wx,by,wz)-(wx+4,by+10,wz+4)，随机水平朝向，ctype=0
    local f = ({"N","S","E","W"})[rng:nextInt(4)+1]
    startComp = { kind="Stairs2", bb=bb(wx,by,wz, wx+4,by+10,wz+4), facing=f,
                  rng=rng, ctype=0, co={source=true}, part=PARTS.Stairs,
                  pendingChildren={} }
    components[1]=startComp
    startComp.pendingChildren[1]=startComp
    -- 处理队列
    local i=1
    while i<=#startComp.pendingChildren and #components<200 do
        local c=startComp.pendingChildren[i]; i=i+1
        local bk = (c.kind=="Stairs2") and "Stairs" or c.kind
        local b=BUILD[bk]
        if b then b(rng,c) end
    end
    return components
end

-- ---------------- 写入世界：先组件布局，后门互不覆盖（原版顺序即组件顺序） ----------------
local function writeWorld()
    -- 每种组件的构建器：createByKind 只挂了 RoomCrossing/Library/Corridor 的 part，
    -- 其余必须在写入时按 kind 补齐，否则 Straight/Turn/楼梯等走廊房间根本不落方块。
    local KIND_PART = {
        Straight=PARTS.Straight, ChestCorridor=PARTS.ChestCorridor, Prison=PARTS.Prison,
        LeftTurn=PARTS.LeftTurn, RightTurn=PARTS.RightTurn, Crossing=PARTS.Crossing,
        RoomCrossing=PARTS.RoomCrossing, Library=PARTS.Library, PortalRoom=PARTS.PortalRoom,
        Stairs=PARTS.Stairs, StairsStraight=PARTS.StairsStraight, Corridor=PARTS.Corridor,
        Stairs2=PARTS.Stairs,
    }
    for _,c in ipairs(components) do
        local part = c.part or KIND_PART[c.kind]
        if part then pcall(part, c) end
    end
end

-- ============================================================
-- 对外：ROOM_TEMPLATES / ROOM_SIZE（供预览展示单独房间，局部坐标）
-- ============================================================
ROOM_TEMPLATES = {}
ROOM_SIZE = {
    spiralStair={w=5,h=11,d=5}, straightStair={w=5,h=11,d=8},
    junction={w=10,h=9,d=11}, portal={w=11,h=8,d=16},
    library={w=14,h=11,d=15}, librarySmall={w=14,h=6,d=15},
    hall={w=11,h=7,d=11}, vault={w=11,h=7,d=11}, room={w=11,h=7,d=11}, roomEmpty={w=11,h=7,d=11},
    storage={w=5,h=5,d=7}, prison={w=9,h=5,d=11}, straight={w=5,h=5,d=7},
    leftTurn={w=5,h=5,d=5}, rightTurn={w=5,h=5,d=5}, corridor={w=5,h=5,d=4},
}
local function localRoom(part, co, facing, size)
    return function(set)
        local old=SET
        SET=function(x,y,z,id,data) set(x,y,z,id,data) end
        local fake={bb=bb(-math.floor((size.w or 5)/2),0,-math.floor((size.d or 5)/2),
                         100,100,100), facing=facing or "N",
                    rng=RNG.new(12345), co=co or {}, entryDoor="OPENING"}
        pcall(part, fake)
        SET=old
    end
end
-- 楼梯入口门四变体
local function stairTpl(part,size,door)
    return localRoom(part,nil,"N",size)  -- 门型由下方覆盖
end
for _,door in ipairs({"WOOD_DOOR","IRON_DOOR","GRATES","OPENING"}) do
    local suf=({WOOD_DOOR="a",IRON_DOOR="b",GRATES="c",OPENING="d"})[door]
    ROOM_TEMPLATES["spiralStair_"..suf]=localRoom(function(c) c.entryDoor=door; PARTS.Stairs(c) end,nil,"N",ROOM_SIZE.spiralStair)
    ROOM_TEMPLATES["straightStair_"..suf]=localRoom(function(c) c.entryDoor=door; PARTS.StairsStraight(c) end,nil,"N",ROOM_SIZE.straightStair)
end
ROOM_TEMPLATES.junction   = localRoom(PARTS.Crossing,{leftLow=true,leftHigh=true,rightLow=true,rightHigh=true},"N",ROOM_SIZE.junction)
ROOM_TEMPLATES.portal     = localRoom(PARTS.PortalRoom,nil,"N",ROOM_SIZE.portal)
ROOM_TEMPLATES.library    = localRoom(function(c)c.co.isLargeRoom=true;PARTS.Library(c)end,nil,"N",ROOM_SIZE.library)
ROOM_TEMPLATES.librarySmall=localRoom(function(c)c.co.isLargeRoom=false;PARTS.Library(c)end,nil,"N",ROOM_SIZE.librarySmall)
for n,t in pairs(ROOMTYPE_OF) do ROOM_TEMPLATES[n]=localRoom(roomPart(t),nil,"N",ROOM_SIZE[n]) end
ROOM_TEMPLATES.storage    = localRoom(PARTS.ChestCorridor,nil,"N",ROOM_SIZE.storage)
ROOM_TEMPLATES.prison     = localRoom(PARTS.Prison,nil,"N",ROOM_SIZE.prison)
ROOM_TEMPLATES.straight   = localRoom(PARTS.Straight,nil,"N",ROOM_SIZE.straight)
ROOM_TEMPLATES.leftTurn   = localRoom(PARTS.LeftTurn,nil,"N",ROOM_SIZE.leftTurn)
ROOM_TEMPLATES.rightTurn  = localRoom(PARTS.RightTurn,nil,"N",ROOM_SIZE.rightTurn)
ROOM_TEMPLATES.corridor   = localRoom(PARTS.Corridor,{steps=4},"N",ROOM_SIZE.corridor)

-- ============================================================
-- 游戏入口
-- ============================================================
local SH_FIXED_Y = 128
local function getWorldSeedNum()
    local s = ""
    local ok = pcall(function() s = AccountManager:getCurWorldSeed() or "" end)
    if not ok or s=="" then s="0" end
    local h=0
    for i=1,#s do h=(h*37+string.byte(s,i))%2147483647 end
    if h==0 then h=1 end
    return h
end

function GenerateStrongholdInNewWorld()
    local px = (CurMainPlayer and CurMainPlayer.getBlockX and CurMainPlayer:getBlockX()) or 0
    local pz = (CurMainPlayer and CurMainPlayer.getBlockZ and CurMainPlayer:getBlockZ()) or 0
    local seed = getWorldSeedNum()
    SET = function(x,y,z,id,data)
        if CurWorld and CurWorld.setBlockAll then CurWorld:setBlockAll(x,y,z,id,data) end
    end
    local rng = RNG.new(seed)
    local comps = generateTree(rng, px, SH_FIXED_Y, pz)
    writeWorld()
    local nStair=0
    for _,c in ipairs(comps) do if c.kind=="Stairs" or c.kind=="Stairs2" then nStair=nStair+1 end end
    pcall(function()
        ClientCurGame:sendChat("地下要塞生成完毕 坐标 X="..px.." Y="..SH_FIXED_Y.." Z="..pz
            .."（组件"..#comps.." 楼梯"..nStair.."）")
    end)
    return comps
end

-- 供诊断/预览直接调用（注入 setter）
function GenerateVanillaAt(setter, seed, wx, by, wz)
    SET = setter
    local rng = RNG.new(seed or 12345)
    local comps = generateTree(rng, wx or 0, by or 128, wz or 0)
    writeWorld()
    return comps
end
