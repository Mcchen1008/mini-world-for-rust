--------------------------------------------------------------
-- 小端序读取 int32
--------------------------------------------------------------
local function readI32(str, pos)
    local b1, b2, b3, b4 = string.byte(str, pos, pos+3)
    return b1 + b2*256 + b3*65536 + b4*16777216
end

--------------------------------------------------------------
-- 加载 VOX 文件并发送聊天信息
-- 参数：name  文件名（不含路径和扩展名），如 "house"
-- 返回：模型表 { x, y, z, voxels }，失败返回 nil
--------------------------------------------------------------
function loadVOXAndChat(name)
    local filepath = "voxel/" .. name .. ".vox"
    local f = io.open(filepath, "rb")
    if not f then
        ClientCurGame:sendChat("无法打开文件: " .. filepath)
        return nil
    end
    local data = f:read("*a")
    f:close()

    if #data < 8 or data:sub(1,4) ~= "VOX " then
        ClientCurGame:sendChat("不是有效的 VOX 文件: " .. filepath)
        return nil
    end

    local pos = 5
    pos = pos + 4  -- 跳过主块大小

    local sizeX, sizeY, sizeZ
    local voxels = {}

    while pos < #data do
        if pos + 4 > #data then break end
        local chunkId = data:sub(pos, pos+3)
        pos = pos + 4
        if pos + 4 > #data then break end
        local chunkSize = readI32(data, pos)
        pos = pos + 4
        local chunkEnd = pos + chunkSize - 1
        if chunkEnd > #data then break end
        local chunkData = data:sub(pos, chunkEnd)
        pos = pos + chunkSize

        if chunkId == "SIZE" then
            if #chunkData >= 12 then
                sizeX = readI32(chunkData, 1)
                sizeY = readI32(chunkData, 5)
                sizeZ = readI32(chunkData, 9)
            end
        elseif chunkId == "XYZI" then
            if #chunkData >= 4 then
                local count = readI32(chunkData, 1)
                local dp = 5
                for i = 1, count do
                    local vx = string.byte(chunkData, dp); dp = dp + 1
                    local vy = string.byte(chunkData, dp); dp = dp + 1
                    local vz = string.byte(chunkData, dp); dp = dp + 1
                    local ci = string.byte(chunkData, dp); dp = dp + 1
                    voxels[#voxels+1] = {
                        x = vx,
                        y = vy,
                        z = vz,
                        colorIndex = ci
                    }
                end
            end
        end
    end

    -- 如果 SIZE 为 0，则根据体素坐标推算尺寸
    if sizeX == 0 and sizeY == 0 and sizeZ == 0 and #voxels > 0 then
        local maxX, maxY, maxZ = 0, 0, 0
        for _, v in ipairs(voxels) do
            if v.x > maxX then maxX = v.x end
            if v.y > maxY then maxY = v.y end
            if v.z > maxZ then maxZ = v.z end
        end
        sizeX, sizeY, sizeZ = maxX+1, maxY+1, maxZ+1
    end

    if not sizeX or not sizeY or not sizeZ then
        ClientCurGame:sendChat("未找到 SIZE 块: " .. filepath)
        return nil
    end

    ClientCurGame:sendChat(string.format(
        "加载 VOX 模型成功: 尺寸 %dx%dx%d, 体素 %d 个",
        sizeX, sizeY, sizeZ, #voxels
    ))
    return { x = sizeX, y = sizeY, z = sizeZ, voxels = voxels }
end

-- 加载名为 "bingwu" 的 VOX 模型（实际路径：voxel/house.vox）
--local model = loadVOXAndChat("bingwu")
--if model then
    -- 生成到世界（示例）
--    local ox, oy, oz = 100, 64, 200
--    for _, v in ipairs(model.voxels) do
--        world:setBlockAll(ox + v.x, oy + v.z, oz + v.y, v.colorIndex, 0)
--    end
--end