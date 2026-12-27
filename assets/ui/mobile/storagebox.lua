
ENDERBOX_BLOCK_ID = 832
ENDERBOX_GRID_MAX = 27
STORAGEBOX_GRID_MAX = 60
FUNNEL_GRID_MAX = 5
EMITTER_GRID_MAX = 10
SENSOR_GRID_MAX = 5
INTERPRETER_GRID_MAX = 8

CurAttachedStorage = nil
MoveStorageItemIndex = -1

-- EnderBox 模块

local EnderBoxState = {
    isOpen = false,
    chest = nil,
}

function GetEnderBoxDir()
    local base = getStoragePath()
    local mapId = getCurrentMapId()
    if not base or not mapId then return nil end
    local sep = (ClientMgr and ClientMgr.isPC and ClientMgr:isPC()) and "\\" or "/"
    return base .. sep .. mapId .. sep .. "worlddata"
end

function GetEnderBoxFilePath()
    local uin = AccountManager:getUin()
    if not uin or uin <= 0 then return nil end
    local dir = GetEnderBoxDir()
    if not dir then return nil end
    local sep = (ClientMgr and ClientMgr.isPC and ClientMgr:isPC()) and "\\" or "/"
    return dir .. sep .. "enderbox_" .. tostring(uin) .. ".dat"
end

function ReadFileText(path)
    local f = io.open(path, "r")
    if not f then return nil end
    local content = f:read("*a")
    f:close()
    return content
end

function WriteFileText(path, content)
    -- 确保父目录存在
    local dir = path:match("^(.*)[/\\][^/\\]+$")
    if dir then ensureDir(dir) end
    local f = io.open(path, "w")
    if not f then return false end
    f:write(content)
    f:close()
    return true
end

-- 序列化格式：slot\tid\tnum  每行一条
function SerializeEnderBox(slots)
    local lines = {}
    for slot = 1, ENDERBOX_GRID_MAX do
        local item = slots[slot]
        if item and item.id and item.id > 0 and item.num and item.num > 0 then
            table.insert(lines, slot .. "\t" .. item.id .. "\t" .. item.num)
        end
    end
    return table.concat(lines, "\n")
end

function DeserializeEnderBox(text)
    local slots = {}
    if not text or #text == 0 then return slots end
    for line in text:gmatch("[^\r\n]+") do
        local parts = StringSplit(line, "\t")
        if parts and #parts >= 3 then
            local slot = tonumber(parts[1])
            local id   = tonumber(parts[2])
            local num  = tonumber(parts[3])
            if slot and id and id > 0 and num and num > 0 then
                slots[slot] = { id = id, num = num }
            end
        end
    end
    return slots
end

function IsCurrentEnderBox()
    return EnderBoxState.isOpen
end

function OnEnderBoxOpen()
    if EnderBoxState.isOpen then return end
    EnderBoxState.isOpen = true

    local px = CurMainPlayer:getBlockX()
    local py = CurMainPlayer:getBlockY()
    local pz = CurMainPlayer:getBlockZ()

    local mgr = CurWorld:getContainerMgr()
    if not mgr then return end

    --从文件读
    local path = GetEnderBoxFilePath()
    local text = path and ReadFileText(path) or nil
    local slots = DeserializeEnderBox(text)
    --ClientCurGame:sendChat("[EB] file slots=" .. #slots)

    --同一个 chest 只处理一次
    local rx, ry = 6, 3
    local processed = {}
    local count = 0

    for dx = -rx, rx do
        for dy = -ry, ry do
            for dz = -rx, rx do
                local x, y, z = px+dx, py+dy, pz+dz
                local id = CurWorld:getBlockID(x, y, z)
                if id == ENDERBOX_BLOCK_ID then
                    local chest = mgr:getStorageBox(x, y, z)
                    if chest and not processed[chest] then
                        processed[chest] = true

                        -- 清空
                        for i = 0, ENDERBOX_GRID_MAX - 1 do
                            chest:setItem(i, 0, 0)
                        end
                        -- 写入
                        for slot, item in pairs(slots) do
                            if slot <= ENDERBOX_GRID_MAX then
                                chest:setItem(slot - 1, item.id, item.num)
                            end
                        end
                        count = count + 1
                    end
                end
            end
        end
    end

    --ClientCurGame:sendChat("[EB] wrote to " .. count .. " unique boxes")
    EnderBoxState.chest = nil
end

function ClearAllNearbyEnderChests()
    local px = CurMainPlayer:getBlockX()
    local py = CurMainPlayer:getBlockY()
    local pz = CurMainPlayer:getBlockZ()
    local mgr = CurWorld:getContainerMgr()
    if not mgr then return 0 end

    local rx, ry = 6, 3
    local processed = {}
    local count = 0

    for dx = -rx, rx do
        for dy = -ry, ry do
            for dz = -rx, rx do
                local x, y, z = px+dx, py+dy, pz+dz
                if CurWorld:getBlockID(x, y, z) == ENDERBOX_BLOCK_ID then
                    local chest = mgr:getStorageBox(x, y, z)
                    if chest and not processed[chest] then
                        processed[chest] = true
                        for i = 0, ENDERBOX_GRID_MAX - 1 do
                            chest:setItem(i, 0, 0)
                        end
                        count = count + 1
                    end
                end
            end
        end
    end
    return count
end

function OnEnderBoxClose()
    if not EnderBoxState.isOpen then return end
    EnderBoxState.isOpen = false

    -- 1. 从 STORAGE 段读，写文件
    local slots = {}
    for i = 0, ENDERBOX_GRID_MAX - 1 do
        local idx = STORAGE_START_INDEX + i
        local id = ClientBackpack:getGridItem(idx)
        local num = ClientBackpack:getGridNum(idx)
        if id and id > 0 and num and num > 0 then
            slots[i + 1] = { id = id, num = num }
        end
    end

    local path = GetEnderBoxFilePath()
    if path then
        ensureDir(GetEnderBoxDir())
        WriteFileText(path, SerializeEnderBox(slots))
    end

    -- 2. 清空所有神秘箱（防止挖掉掉落）
    local n = ClearAllNearbyEnderChests()
    --ClientCurGame:sendChat("[Close] saved " .. #slots .. " items, cleared " .. n .. " boxes")
end

function OpenEnderBox()
    if IsCurrentEnderBox() then return end

    local boxFrame = getglobal("StorageBoxFrame");
    boxFrame:SetClientString("ender");
    boxFrame:SetClientUserData(0, ENDERBOX_BLOCK_ID);

    UIFrameMgr:frameShow(boxFrame);
end

-- 检查物品是否可以被存入神秘箱
function CanStoreToEnderBox(grid_index)
    if not IsCurrentEnderBox() then
        return true
    end

    local itemId = ClientBackpack:getGridItem(grid_index)
    if itemId <= 0 then return false end

    -- 检查附魔
    local en = ClientBackpack:getGridEnchantNum(grid_index)
    if en and en > 0 then
        ShowGameTips("神秘箱不能存放带附魔的物品", 3)
        return false
    end

    -- 检查耐久
    local maxDur = ClientBackpack:getGridMaxDuration(grid_index)
    local curDur = ClientBackpack:getGridDuration(grid_index)
    if maxDur and maxDur > 0 and curDur and curDur < maxDur then
        ShowGameTips("神秘箱不能存放已损耗的物品", 3)
        return false
    end

    return true
end

function SetBoxContainerInfo(baseindex, blockId)
    if blockId == TRAPCHEST_BLOCK_ID then
        local x, y, z = GetOpenContainerCoord()   -- 你引擎里拿坐标的方式
        TrapChest_OnOpen(CurMainPlayer, x, y, z)

        local boxFrame = getglobal("StorageBoxFrame")
        boxFrame:SetClientString("storage")
        boxFrame:SetClientUserData(0, TRAPCHEST_BLOCK_ID)
        boxFrame:SetClientUserData(1, x)
        boxFrame:SetClientUserData(2, y)
        boxFrame:SetClientUserData(3, z)

        for i=1, STORAGEBOX_GRID_MAX do
            local itembtn = getglobal("StorageRightBoxStorageItem"..i)
            itembtn:SetClientID(baseindex + i)
        end
        UIFrameMgr:frameShow(boxFrame)
        return
    end

    if blockId == ENDERBOX_BLOCK_ID then
        OpenEnderBox(); return;
    end
    --ClientCurGame:sendChat("[SBCI] base=" .. tostring(baseindex) .. " block=" .. tostring(blockId))

    local boxFrame = getglobal("StorageBoxFrame");

    if blockId == ENDERBOX_BLOCK_ID then
        OpenEnderBox();
        return;
    end

    if baseindex == STORAGE_START_INDEX then
        boxFrame:SetClientString("storage");
    elseif baseindex == FUNNEL_START_INDEX then
        boxFrame:SetClientString("funnel");
    elseif baseindex == EMITTER_START_INDEX then
        boxFrame:SetClientString("emitter");
    elseif baseindex == SENSOR_START_INDEX then
        boxFrame:SetClientString("sensor");
    elseif baseindex == INTERPRETER_START_INDEX then
        boxFrame:SetClientString("rediointerpreter");
    end
    for i=1, STORAGEBOX_GRID_MAX do
        local itembtn = getglobal("StorageRightBoxStorageItem"..i);
        itembtn:SetClientID(baseindex+i);
    end

    boxFrame:SetClientUserData(0, blockId);
    UIFrameMgr:frameShow(boxFrame);
end

function StorageBoxFrame_Onload()
    this:RegisterEvent("GE_BACKPACK_CHANGE");
    this:RegisterEvent("GE_UPDATE_STORAGEBOX_POINT");

    for i=1,5 do
        for j=1,6 do
            local itembtn = getglobal("StorageLeftBoxItem"..((i-1)*6+j));
            itembtn:SetPoint("topleft", "StorageLeftBoxPlane", "topleft", (j-1)*85, (i-1)*83);
        end
    end

    for i=1,10 do
        for j=1,6 do
            local itembtn = getglobal("StorageRightBoxStorageItem"..((i-1)*6+j));
            itembtn:SetPoint("topleft", "StorageRightBoxPlane", "topleft", (j-1)*85, (i-1)*83);
        end
    end

    local leftTitle = getglobal("StorageBoxFrameLeftTitle");
    leftTitle:SetText(GetS(3003));
    local rightTitle = getglobal("StorageBoxFrameRightTitle");
    rightTitle:SetText(GetS(3004));
end

function StorageBoxFrame_OnEvent()
    local ge = GameEventQue:getCurEvent();
    local grid_index = ge.body.backpack.grid_index;

    if arg1 == "GE_BACKPACK_CHANGE" then
        if getglobal("StorageBoxFrame"):IsShown() then
            if grid_index >= BACKPACK_START_INDEX and grid_index < BACKPACK_START_INDEX + 1000 then
                UpdateLeftBoxOneItem(grid_index);
            end
            local n = 0;
            if grid_index >= STORAGE_START_INDEX and grid_index < STORAGE_START_INDEX + 1000 then
                n = grid_index - STORAGE_START_INDEX + 1;
            elseif grid_index >= FUNNEL_START_INDEX and grid_index < FUNNEL_START_INDEX + 1000  then
                n = grid_index - FUNNEL_START_INDEX + 1;
            elseif grid_index >= EMITTER_START_INDEX and grid_index < EMITTER_START_INDEX + 1000 then
                n = grid_index - EMITTER_START_INDEX + 1;
            elseif grid_index >= SENSOR_START_INDEX and grid_index < SENSOR_START_INDEX + 1000 then
                n = grid_index - SENSOR_START_INDEX + 1;
            end
            if n > 0 then
                UpdateRightBoxOneStorageItem(grid_index, n);
            end
        end
    end

    if arg1 == "GE_UPDATE_STORAGEBOX_POINT" then
        if getglobal("StorageBoxFrame"):IsShown() then
            UpdateRightBoxPoint(grid_index);
        end
    end
end

function UpdateLeftBoxAllItem()
    for i=1,BACK_PACK_GRID_MAX do
        if i <= 30 then
            UpdateLeftBoxOneItem(BACKPACK_START_INDEX+i-1);
        end
    end
end

function UpdateLeftBoxOneItem(grid_index)
    local n = grid_index+1;
    if grid_index >= BACKPACK_START_INDEX then
        n = n - BACKPACK_START_INDEX
    end

    local icon = getglobal("StorageLeftBoxItem"..n.."Icon");
    local num = getglobal("StorageLeftBoxItem"..n.."Count");
    local durbkg = getglobal("StorageLeftBoxItem"..n.."DurBkg");
    local durbar = getglobal("StorageLeftBoxItem"..n.."Duration");

    UpdateGridContent(icon, num, durbkg, durbar, grid_index);
end

function GetStorageBoxInfo( boxframe )
    local containerName = boxframe:GetClientString();
    local grid_num = 0;
    local baseindex = 0;

    if string.find(containerName, "ender") then
        return STORAGE_START_INDEX, ENDERBOX_GRID_MAX;
    end

    if string.find(containerName, "storage") then
        grid_num = ClientBackpack:getGridCount(STORAGE_START_INDEX);
        baseindex = STORAGE_START_INDEX;
    elseif string.find(containerName, "funnel") then
        grid_num = FUNNEL_GRID_MAX;
        baseindex = FUNNEL_START_INDEX;
    elseif string.find(containerName, "emitter") then
        grid_num = EMITTER_GRID_MAX;
        baseindex = EMITTER_START_INDEX
    elseif string.find(containerName, "sensor") then
        grid_num = SENSOR_GRID_MAX;
        baseindex = SENSOR_START_INDEX
    elseif string.find(containerName, "rediointerpreter") then
        grid_num = INTERPRETER_GRID_MAX;
        baseindex = INTERPRETER_START_INDEX
    end

    return baseindex,  grid_num;
end

local hasItemNum = 0;
function UpdateRightBoxAllStorageItem()
    local baseindex, grid_num  = GetStorageBoxInfo( getglobal("StorageBoxFrame") );

    for i=1, grid_num do
        UpdateRightBoxOneStorageItem(baseindex+i-1, i);
    end
end

function UpdateRightBoxPoint(grid_index)
    Log("kekeke UpdateRightBoxPoint:"..grid_index);
    local grid_num 	= ClientBackpack:getGridCount(STORAGE_START_INDEX);
    local rows	= 5;
    if grid_num > 30 then
        rows		= 10;
    end

    if grid_index >= STORAGE_START_INDEX and grid_index < STORAGE_START_INDEX+grid_num then
        local index = grid_index - STORAGE_START_INDEX + 1;
        if index > 30 then
            offsetY = math.ceil((index - 30)/6) * 83;
        else
            offsetY = 0;
        end
        getglobal("StorageRightBoxPlane"):SetPoint("topleft", "StorageRightBox", "topleft", 0, -offsetY);
        getglobal("StorageRightBox"):setCurOffsetY(-offsetY);
    end
end

function UpdateRightBoxOneStorageItem(grid_index, n)
    local icon = getglobal("StorageRightBoxStorageItem"..n.."Icon");
    local num = getglobal("StorageRightBoxStorageItem"..n.."Count");
    local durbkg = getglobal("StorageRightBoxStorageItem"..n.."DurBkg");
    local durbar = getglobal("StorageRightBoxStorageItem"..n.."Duration");

    UpdateGridContent(icon, num, durbkg, durbar, grid_index);
end

function StorageBoxFrame_OnShow()
    HideAllFrame("StorageBoxFrame", false);

    local StorageRightBoxPlane = getglobal("StorageRightBoxPlane")
    local gridNum = 0;
    local containerName = getglobal("StorageBoxFrame"):GetClientString();
    local title = getglobal("StorageBoxFrameTitle");
    local rightTitle = getglobal("StorageBoxFrameRightTitle");
    getglobal("StorageBoxFrameDesc"):SetText("");

    --ClientCurGame:sendChat("[SHOW] name=" .. tostring(containerName) ..
        --" OC=" .. tostring(OpenContainer))

    --读文件灌进 OpenContainer
    if string.find(containerName, "ender") then
        OnEnderBoxOpen();
    end

    if string.find(containerName, "ender") then
        title:SetText("神秘箱");
        rightTitle:SetText("神秘箱");
        getglobal("StorageBoxFrameTidyBtn"):Show();
        gridNum = ENDERBOX_GRID_MAX;        
        getglobal("StorageBoxFrameDesc"):SetText("提示：不保留耐久和附魔");

    elseif string.find(containerName, "storage") then
        title:SetText(GetS(3004));
        local blockId = getglobal("StorageBoxFrame"):GetClientUserData(0);
        if blockId ~= nil then
            local itemdef = DefMgr:getItemDef(blockId)
            if itemdef then
                rightTitle:SetText(itemdef.Name);
            end
        end

        if blockId == 998 then
            getglobal("StorageBoxFrameDesc"):SetText(GetS(744));
        elseif blockId == 999 then
            getglobal("StorageBoxFrameDesc"):SetText(GetS(745));
        end

        if blockId == 801 then
            rightTitle:SetText(GetS(3004));
        elseif blockId == 998 then
            rightTitle:SetText(GetS(742));
            getglobal("StorageBoxFrameDesc"):SetText(GetS(744));
        elseif blockId == 999 then
            rightTitle:SetText(GetS(743));
            getglobal("StorageBoxFrameDesc"):SetText(GetS(745));
        elseif blockId == 1035 then
            rightTitle:SetText(GetS(1241));
            getglobal("StorageBoxFrameDesc"):SetText(GetS(1242));
        elseif OpenContainer:needSetPassword() then
            rightTitle:SetText(GetS(3004));
            getglobal("StorageBoxFrameEncryptBtn"):Show();
        end
        getglobal("StorageBoxFrameTidyBtn"):Show();
        gridNum = ClientBackpack:getGridCount(STORAGE_START_INDEX);

    elseif string.find(containerName, "funnel") then
        title:SetText(GetS(3188));
        rightTitle:SetText(GetS(3188));
        getglobal("StorageBoxFrameTidyBtn"):Hide();
        gridNum = FUNNEL_GRID_MAX;

    elseif string.find(containerName, "emitter") then
        title:SetText(GetS(3189));
        if bUpdateEmitterStorageBoxRightTitle == true then
            rightTitle:SetText(GetS(1349));
        else
            rightTitle:SetText(GetS(3189));
        end
        getglobal("StorageBoxFrameTidyBtn"):Hide();
        gridNum = EMITTER_GRID_MAX;

    elseif string.find(containerName, "sensor") then
        title:SetText(GetS(1067));
        rightTitle:SetText(GetS(1067));
        getglobal("StorageBoxFrameTidyBtn"):Hide();
        gridNum = SENSOR_GRID_MAX;

    elseif string.find(containerName, "rediointerpreter") then
        title:SetText(GetS(1067));
        rightTitle:SetText(GetS(1067));
        getglobal("StorageBoxFrameTidyBtn"):Hide();
        gridNum = INTERPRETER_GRID_MAX;
    end

    if gridNum > 30 then
        local rows = math.ceil(gridNum/6);
        StorageRightBoxPlane:SetSize(503, rows*83);
    else
        StorageRightBoxPlane:SetSize(503, 414);
    end
    for i=1, STORAGEBOX_GRID_MAX do
        local itembtn = getglobal("StorageRightBoxStorageItem"..i);
        if i <= gridNum then
            itembtn:Show();
        else
            itembtn:Hide();
        end
    end

    UpdateLeftBoxAllItem();
    UpdateRightBoxAllStorageItem();

    if ShortCut_SelectedIndex >= 0 then
        local selbox = getglobal("ToolShortcut"..(ShortCut_SelectedIndex+1).."Check");
        selbox:Hide()
    end

    if CurWorld:getOWID() == NewbieWorldId then
        local taskId = AccountManager:getCurNoviceGuideTask();
        if taskId == 18 then
            HideGuideFingerFrame();
        end
    end
    if not getglobal("StorageBoxFrame"):IsReshow() then
        ClientCurGame:setOperateUI(true);
    end
end

function StorageBoxFrame_OnHide()
    -- 兜底保存
    if IsCurrentEnderBox() then
        OnEnderBoxClose();
    end
    
    local blockId = getglobal("StorageBoxFrame"):GetClientUserData(0)
    if blockId == TRAPCHEST_BLOCK_ID then
        local x = getglobal("StorageBoxFrame"):GetClientUserData(1)
        local y = getglobal("StorageBoxFrame"):GetClientUserData(2)
        local z = getglobal("StorageBoxFrame"):GetClientUserData(3)
        TrapChest_OnClose(CurMainPlayer, x, y, z)
    end

    getglobal("StorageBoxFrame"):SetClientString("");
    CurAttachedStorage = nil
    getglobal("StorageRightBox"):resetOffsetPos();
    getglobal("StorageLeftBox"):resetOffsetPos();

    if not getglobal("StorageBoxFrame"):IsRehide() then
        ClientCurGame:setOperateUI(false);
    end

    if not IsCurrentEnderBox() then
        CurMainPlayer:closeContainer();
    end

    HideShortCutAllItemBoxTexture();

    if ShortCut_SelectedIndex >= 0 then
        CurMainPlayer:setCurShortcut(ShortCut_SelectedIndex);
        local selbox = getglobal("ToolShortcut"..(ShortCut_SelectedIndex+1).."Check");
        selbox:Show()
    end

    if getglobal("MItemTipsFrame"):IsShown() then
        getglobal("MItemTipsFrame"):Hide();
        SetStorageBoxTexture(nil);
    end

    if CurWorld:getOWID() == NewbieWorldId then
        local taskId = AccountManager:getCurNoviceGuideTask();
        if taskId == 18 then
            ShowCurNoviceGuideTask();
        end
    end

    getglobal("MoveProgressBarFrame"):Hide()
end

bUpdateEmitterStorageBoxRightTitle = false
function updateStorageBoxFrameRightTitle(bflag)
    local rightTitle = getglobal("StorageBoxFrameRightTitle");
    if rightTitle ~= nil then
        if tonumber(bflag) == 1  then
            bUpdateEmitterStorageBoxRightTitle = true
        else
            bUpdateEmitterStorageBoxRightTitle = false
        end
    end
end

function StorageBoxFrameCloseBtn_OnClick()
    -- 先落盘再关闭
    if IsCurrentEnderBox() then
        OnEnderBoxClose();
    end

    getglobal("StorageBoxFrame"):Hide();
    getglobal("StorageBoxFrameEncryptBtn"):Hide();
    if getglobal("EncryptFrame"):IsShown() then
        EncryptFrameCloseBtn_OnClick()
    end
end

function StorageBoxFrameStashBtn_OnClick()
    StorageBoxFrameCloseBtn_OnClick();
    getglobal("NewStoreFrame"):Show();
    StoreFrameStashBtn_OnClick();
end

function StorageBoxFrameTidyBtn_OnClick()
    CurMainPlayer:sortStorageBox();
    UpdateRightBoxAllStorageItem();
end

function StorageBoxFrameEncryptBtn_OnClick()
    getglobal("EncryptFrame"):Show();
end

function SetMoveStorageItemIndex(grid_index)
    MoveStorageItemIndex = grid_index;
end

function StorageLeftBoxPlace(grid_index)
    local itemId = ClientBackpack:getGridItem(grid_index);
    if itemId > 0 then
        if not CanStoreToEnderBox(grid_index) then
            return
        end

        CurMainPlayer:storeItem(grid_index, 1);
        SetStorageBoxTexture(nil);
    end
end

function StorageRightBoxPlace(grid_index)
    local itemId = ClientBackpack:getGridItem(grid_index);
    if itemId > 0 then
        BackPackAddItem(grid_index, 1, 2);
        SetStorageBoxTexture(nil);
    end
end

function SetStorageBoxTexture(btnName)
    if ClientMgr:isMobile() then
        for i=1, BACK_PACK_GRID_MAX do
            if i<=30 then
                local texture = getglobal("StorageLeftBoxItem"..i.."BoxTexture");
                texture:Hide();
            end
        end

        for i=1,STORAGEBOX_GRID_MAX do
            local texture = getglobal("StorageRightBoxStorageItem"..i.."BoxTexture");
            texture:Hide();
        end

        if btnName ~= nil then
            local texture = getglobal(btnName.."BoxTexture");
            texture:Show();
        end
    end
end

---------------------------------------------------------MoveProgressBarFrame--------------------------------------------------------
function MoveProgressBarFrame_OnHide()
    if MoveStorageItemIndex < 0 then return end
    if not ClientCurGame:isInGame() then return end

    local num = math.floor(ClientBackpack:getGridNum(MoveStorageItemIndex) * getglobal("MoveProgressBar"):GetValue());
    local durable =	ClientBackpack:getGridDuration(MoveStorageItemIndex);

    if FF_GetFurnaceBtnClickSign() then
        if getFurnaceGridIndex() == -1 then
            FurnaceItemOnclick(MoveStorageItemIndex,num);
        elseif getFurnaceGridIndex()== 9001 then
            PutGridBeforeClearSameGrid(MoveStorageItemIndex, FURNACE_START_INDEX);
            CurMainPlayer:moveItem(MoveStorageItemIndex, FURNACE_START_INDEX,num);
        elseif getFurnaceGridIndex() == 9002 then
            PutGridBeforeClearSameGrid(MoveStorageItemIndex, FURNACE_START_INDEX+1)
            CurMainPlayer:moveItem(MoveStorageItemIndex, FURNACE_START_INDEX +1,num);
        end

        setFurnaceGridIndex(-1);
        FF_SetFurnaceBtnClickSign(false);
    end

    if MoveStorageItemIndex >= BACKPACK_START_INDEX and MoveStorageItemIndex < SHORTCUT_START_INDEX+1000 then

        if BF_GetDrawingBtnClickSign() then
            BF_PutinGridMobile(MoveStorageItemIndex, num);
            BF_SetDrawingBtnClickSign(false);
        else
            if CurWorld:isGodMode() then
                num = math.floor(ClientBackpack:getGridMaxStack(MoveStorageItemIndex) * getglobal("MoveProgressBar"):GetValue());
            end
            if num > 0 then
                if not CanStoreToEnderBox(MoveStorageItemIndex) then
                else
                    CurMainPlayer:storeItem(MoveStorageItemIndex, num);
                end
            end
        end
    elseif num > 0 then
        if (MoveStorageItemIndex >= STORAGE_START_INDEX and MoveStorageItemIndex < STORAGE_START_INDEX+1000)
           or (MoveStorageItemIndex >= FUNNEL_START_INDEX and MoveStorageItemIndex < FUNNEL_START_INDEX+1000)
           or (MoveStorageItemIndex >= EMITTER_START_INDEX and MoveStorageItemIndex < EMITTER_START_INDEX+1000)
           or (MoveStorageItemIndex >= SENSOR_START_INDEX and MoveStorageItemIndex < SENSOR_START_INDEX+1000) then
            BackPackAddItem(MoveStorageItemIndex, num, 2);
        end
    end

    MoveStorageItemIndex = -1;
    getglobal("MoveProgressBarFrameDesc"):SetText("");

    if getglobal("MItemTipsFrame"):IsShown() then
        getglobal("MItemTipsFrame"):Hide();
        SetStorageBoxTexture(nil);
        SetToolShortcutTexture(nil);
    end
end

---------------------------------------------------------EncryptFrame--------------------------------------------------------
local ismove = true;
local PasswordBoxState = 0;

local EncryptPassword = {99,99,99,99}
local ComparedPassword = {99,99,99,99}
local EnterPassword = {99,99,99,99}
local UesrPassword = {99,99,99,99}

function EncryptFrame_Load()
    for i =1,4 do
        for j=0,9 do
            local item = getglobal("EncryptNumber"..i.."Item"..j);
            local number = getglobal("EncryptNumber"..i.."Item"..j.."N")
            number:SetTexUV("font_pd_"..j..".png");
            item:SetPoint("topleft","EncryptNumber"..i.."Plane","topleft",23,(j)*67+12);
            item:SetSize(54,54);
        end
    end
    ClearNumberBkg();
end

function EncryptFrameCloseBtn_OnClick()
    ClearNumberBkg();
    ClearPassword();
    if PasswordBoxState == 1 then
        PasswordBoxState = 0;
    elseif PasswordBoxState == 2 then
        PasswordBoxState = 2;
    else
        PasswordBoxState = 0;
    end
    getglobal("EncryptFrame"):Hide();
end

function NumberOfDigits(number)
    if number == -1 then return number end
    local n = string.len(number);
    local password
    if n == 1 then password = "1".."000"..number;
    elseif n == 2 then password = "1".."00"..number;
    elseif n == 3 then password = "1".."0"..number;
    elseif n == 4 then password = "1"..number; end
    return password;
end

function AirlinerOpenPasswordBox(state)
    if  state  == 0 then
        ShowGameTips(GetS(1048), 3); return
    elseif state == 1 then
        PasswordBoxState = 2;
        getglobal("EncryptFrame"):Show();
    elseif state == 2 then
        ShowGameTips(GetS(1049), 3);
    end
end

function EncryptFrame_OnShow()
    getglobal("EncryptFrameTitle"):SetText(GetS(1044));
    if PasswordBoxState == 2 then
        getglobal("EncryptFrameTitle"):SetText(GetS(1046));
        if not getglobal("EncryptFrame"):IsReshow() then
            ClientCurGame:setOperateUI(true);
        end
        return
    end
    local value =  NumberOfDigits(OpenContainer:getPassword());
    if  tonumber(value)  == -1 then
        ClearNumberBkg();
        for i=1,4 do
            getglobal("EncryptNumber"..i):setCurOffsetY(0);
        end
    elseif tonumber(value) >= 10000 then
        local password = StringSplit(OpenContainer:getPassword(),"");
        local _,_,a,one,two,three,four = string.find(value, "(%d)(%d)(%d)(%d)(%d)");
        local password = {tonumber(one),tonumber(two),tonumber(three),tonumber(four) };
        if next(password) ~= nil then
            for i=1,4 do
                UesrPassword[i] = password[i]
            end
        end
        MoveNumBerBTN()
    end
end

function EncryptFrame_OnHide()
    if PasswordBoxState == 2 then
        if not getglobal("EncryptFrame"):IsRehide() then
            ClientCurGame:setOperateUI(false);
        end
    end
end

function EncryptLabelBtn_OnClick()
    local digit = tonumber(string.sub(this:GetName(),-6,-6));
    local number = tonumber(string.sub(this:GetName(),-1,-1));
    print(getglobal("EncryptNumber1"):getCurOffsetY())
    for i=0,9 do
        getglobal("EncryptNumber"..digit.."Item"..i.."D"):Hide();
        if i == number then
            getglobal("EncryptNumber"..digit.."Item"..i.."D"):Show();
        end
    end
    if PasswordBoxState == 0 then
        ComparedPassword[digit] = number;
    elseif PasswordBoxState == 1 then
        EncryptPassword[digit] = number;
    elseif PasswordBoxState == 2 then
        EnterPassword[digit] = number;
    end
end

function EncryptFrameConfirmtBtn_OnClick()
    if PasswordBoxState == 0 then
        for k,v in ipairs(ComparedPassword) do
            if v == 99 then ShowGameTips(GetS(1128), 3); return end
        end
        for i=1,4 do getglobal("EncryptNumber"..i):setCurOffsetY(0); end
        getglobal("EncryptFrameTitle"):SetText(GetS(1045));
        PasswordBoxState = 1;
        ClearNumberBkg();
        return
    elseif PasswordBoxState ==  1 then
        for k,v in ipairs(EncryptPassword) do
            if v == 99 then ShowGameTips(GetS(1128), 3); return end
        end
        for i= 1,4 do
            if EncryptPassword[i] ~= ComparedPassword[i] then
                ShowGameTips(GetS(1126), 3); return
            end
        end
        for i=1,4 do getglobal("EncryptNumber"..i):setCurOffsetY(0); end
        OpenContainer:setPassword(table.concat(EncryptPassword));
        for i =1,4 do EncryptPassword[i] = 99; end
        PasswordBoxState = 0;
        ClearNumberBkg();
        getglobal("EncryptFrame"):Hide();
        return
    elseif PasswordBoxState == 2 then
        for k,v in ipairs(EnterPassword) do
            if v == 99 then ShowGameTips(GetS(1128), 3); return end
        end
        for i= 1,4 do getglobal("EncryptNumber"..i):setCurOffsetY(0); end
        OpenContainer:setPassword(table.concat(EnterPassword));
        ClearNumberBkg();
        PasswordBoxState = 0;
        getglobal("EncryptFrame"):Hide();
        if not getglobal("EncryptFrame"):IsRehide() then
            ClientCurGame:setOperateUI(false);
        end
        return
    end
    ConfirmPassword();
end

function MoveNumBerBTN()
    for k,v in ipairs(UesrPassword) do
        local move = getglobal("EncryptNumber"..k.."Item"..v.."D"):Show();
        getglobal("EncryptNumber"..k):setCurOffsetY(-(68*v-68));
        ComparedPassword[k] = UesrPassword[k];
    end
end

function ClearPassword()
    for i =1,4 do
        EncryptPassword[i] = 99;
        ComparedPassword[i] = 99;
        EnterPassword[i] = 99;
    end
end

function ClearNumberBkg()
    for i =1,4 do
        for j=0,9 do
            getglobal("EncryptNumber"..i.."Item"..j.."D"):Hide();
        end
    end
end

function ConfirmPassword() end

function EncryptFrameZeroBtn_OnClick()
    for i=1,4 do getglobal("EncryptNumber"..i):setCurOffsetY(0); end
    ClearNumberBkg();
    if PasswordBoxState == 1 then
        for i =1,4 do EncryptPassword[i] = 99; EnterPassword[i] = 99; end
        return
    end
    ClearPassword();
end

function EncryptFrame_OnEvent() end
function EncryptFrame_OnUpdate() end

-- ============================================================
-- 陷阱箱 TrapChest  (BLOCK ID = 811)
-- 打开时：检测周围是否有电能线 → 有就 setBlockData(15)
-- 关闭时：不做任何处理
-- ============================================================

TRAPCHEST_BLOCK_ID = 811
TRAPCHEST_GRID_MAX = STORAGEBOX_GRID_MAX or 60

-- 电能线方块ID（按你工程里实际的改）
TRAPCHEST_WIRE_ID = 706   -- ← 换成你的电能线ID

-- 检测范围：上下 + 同层 8 向
local TRAPCHEST_WIRE_OFFSETS = {
    {0, 1, 0}, {0, -1, 0},
    {1,0,0}, {-1,0,0}, {0,0,1}, {0,0,-1},
    {1,0,1}, {1,0,-1}, {-1,0,1}, {-1,0,-1},
}

-- 防止同一个箱子被 UI 反复 OnShow 重复扫描
local TrapChestOpened = {}

-- ============================================================
-- 打开：扫一圈电能线，是就改成 15
-- ============================================================
function TrapChest_OnOpen(player, x, y, z)
    if CurWorld:getBlockID(x, y, z) ~= TRAPCHEST_BLOCK_ID then return end

    local key = x..","..y..","..z
    if TrapChestOpened[key] then return end
    TrapChestOpened[key] = true

    for _, off in ipairs(TRAPCHEST_WIRE_OFFSETS) do
        local nx, ny, nz = x + off[1], y + off[2], z + off[3]
        if CurWorld:getBlockID(nx, ny, nz) == TRAPCHEST_WIRE_ID then
            CurWorld:setBlockData(nx, ny, nz, 15)
        end
    end

    player:playSound("random.chestopen", 0.8, 0.5)
end

-- ============================================================
-- 关闭：什么都不用做
-- ============================================================
function TrapChest_OnClose(player, x, y, z)
    local key = x..","..y..","..z
    TrapChestOpened[key] = nil
    player:playSound("random.chestclosed", 0.8, 0.5)
end
