--------------------------------------------------------------
-- 工具函数
--------------------------------------------------------------
local function readI32(str, pos)
    local b1, b2, b3, b4 = string.byte(str, pos, pos+3)
    return b1 + b2*256 + b3*65536 + b4*16777216
end

local function readU16(str, pos)
    local b1, b2 = string.byte(str, pos, pos+1)
    return b1 + b2*256
end

--------------------------------------------------------------
-- VMO 加载函数
--------------------------------------------------------------
function loadVMO(filepath)
    local f = io.open(filepath, "rb")
    if not f then return nil, "无法打开文件: " .. filepath end
    local data = f:read("*a")
    f:close()

    if #data < 20 then return nil, "文件太小" end
    if data:sub(1,4) ~= "VMOF" then return nil, "不是VMO文件" end

    local version = readI32(data, 5)
    local width   = readI32(data, 9)
    local depth   = readI32(data, 13)
    local height  = readI32(data, 17)

    local total = width * height * depth
    local voxels = {}
    local offset = 21
    for i = 0, total-1 do
        local val = readU16(data, offset + i*2)
        voxels[i] = {
            id    = val % 4096,
            flags = math.floor(val / 4096)
        }
    end
    return { x = width, y = depth, z = height, voxels = voxels }
end

--------------------------------------------------------------
-- VOX 加载函数
--------------------------------------------------------------
function loadVOX(filepath)
    local f = io.open(filepath, "rb")
    if not f then return nil, "无法打开文件: " .. filepath end
    local data = f:read("*a")
    f:close()

    if #data < 8 then return nil, "文件太小" end
    if data:sub(1,4) ~= "VOX " then return nil, "不是VOX文件" end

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
                    voxels[#voxels+1] = { x = vx, y = vy, z = vz, colorIndex = ci }
                end
            end
        end
    end

    -- 如果 SIZE 返回 0,0,0，则从体素坐标推算尺寸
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
        return nil, "未找到SIZE块"
    end
    return { x = sizeX, y = sizeY, z = sizeZ, voxels = voxels }
end

--------------------------------------------------------------
-- 加载模型并发送聊天提示
-- name: 文件名（不含路径和扩展名），例如 "house"
-- format: "vmo" 或 "vox"
-- 返回模型对象（可用于后续放置等操作），出错返回 nil
--------------------------------------------------------------
function loadModelAndChat(name, format)
    local filepath = "voxel/" .. name .. "." .. format
    local model, err

    if format == "vmo" then
        model, err = loadVMO(filepath)
    elseif format == "vox" then
        model, err = loadVOX(filepath)
    else
        ClientCurGame:sendChat("不支持的格式: " .. format)
        return nil
    end

    if not model then
        ClientCurGame:sendChat("加载失败: " .. (err or "未知错误"))
        return nil
    end

    local voxelCount
    if format == "vmo" then
        -- VMO 模型使用数组索引，统计非空气体素
        voxelCount = 0
        for _, v in ipairs(model.voxels) do
            if v.id ~= 0 then voxelCount = voxelCount + 1 end
        end
    else -- VOX
        voxelCount = #model.voxels
    end

    ClientCurGame:sendChat(string.format(
        "加载 %s 模型成功: 尺寸 %dx%dx%d, 体素 %d 个",
        string.upper(format), model.x, model.y, model.z, voxelCount
    ))
    return model
end

-- 加载 VMO 模型并显示信息
--local vmoModel = loadModelAndChat("house", "vmo")
--if vmoModel then
    -- 可以继续调用 placeVMO(world, vmoModel, ...)
--end

-- 加载 VOX 模型并显示信息
--local voxModel = loadModelAndChat("car", "vox")
--if voxModel then
    -- 使用体素数据生成到世界
--end