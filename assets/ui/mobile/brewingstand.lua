BREWING_MATERIAL_GRID_MAX = 30;
BREWING_AREA_GRID_MAX     = 5;
BREWINGSTAND_START_INDEX  = 9300;

-- ★ 借箱子段：5 个酿造位指向箱子的前 5 格
BREWING_AREA_START_INDEX  = STORAGE_START_INDEX;

-- 左侧布局
local BREWING_LEFT_COL  = 6;
local BREWING_LEFT_CELL = 82;

-- 右侧 5 格控件名（顺序即语义）
local t_brewingAreaNames = {
    "BrewingStandFrameBrewMaterial",
    "BrewingStandFrameBrewBlazePowder",
    "BrewingStandFrameBrewWaterBottleCenter",
    "BrewingStandFrameBrewWaterBottleLeft",
    "BrewingStandFrameBrewWaterBottleRight",
};

-- ★ 可酿造材料白名单（迷你世界真实 ID 待替换）
local t_brewingMaterialIds = {
    [1] = true, [3] = true, [376] = true, [377] = true,
    [378] = true, [379] = true, [380] = true, [381] = true,
    [382] = true, [383] = true, [384] = true, [385] = true,
    [386] = true, [387] = true, [388] = true, [389] = true,
    [390] = true,
};

-- ★ 烈焰粉、水瓶 ID（迷你世界真实 ID 待替换）
local BREWING_BLAZE_POWDER_ID = 400;
local BREWING_WATER_BOTTLE_ID = 12701;

-- 运行时状态
local BrewingSelectGrid    = -1;
local BrewingMaterialList  = {};
local BrewingMaterialCount = 0;

-------------------------------------------------------工具函数--------------------------------------------------------------------------------
function IsBrewingMaterial(itemId)
    if not itemId or itemId <= 0 then return false end
    return t_brewingMaterialIds[itemId] == true;
end

-- ★ 统一刷新
function BrewingStand_RefreshAll()
    BrewingStand_RebuildMaterialList();
    BrewingStand_UpdateAllMaterialGrids();
    BrewingStand_UpdateAreaGrids();
end

-------------------------------------------------------Frame 生命周期--------------------------------------------------------------------------------
function BrewingStandFrame_OnLoad()
    this:RegisterEvent("GE_BACKPACK_CHANGE");

    for i = 1, BREWING_MATERIAL_GRID_MAX do
        local col = (i - 1) % BREWING_LEFT_COL;
        local row = math.floor((i - 1) / BREWING_LEFT_COL);
        local itembtn = getglobal("BrewingStandLeftBoxItem"..i);
        if itembtn then
            itembtn:SetPoint("topleft", "BrewingStandLeftBoxPlane", "topleft",
                col * BREWING_LEFT_CELL + 8,
                -(row * BREWING_LEFT_CELL + 8));
            itembtn:Show();   -- ★ 底板常驻显示
        end
    end

    local rows = math.ceil(BREWING_MATERIAL_GRID_MAX / BREWING_LEFT_COL);
    local plane = getglobal("BrewingStandLeftBoxPlane");
    if plane then
        plane:SetSize(503, rows * BREWING_LEFT_CELL + 16);
    end
end

function BrewingStandFrame_OnShow()
    HideBrewingStandFrameAllBoxTexture();
    BrewingSelectGrid = -1;

    BrewingStand_RefreshAll();

    if not getglobal("BrewingStandFrame"):IsReshow() then
        ClientCurGame:setOperateUI(true);
    end
end

function BrewingStandFrame_OnHide()
    HideBrewingStandFrameAllBoxTexture();
    BrewingSelectGrid = -1;

    -- ★ 解绑借来的箱子容器
    if CurAttachedBrewing ~= nil then
        ClientBackpack:detachContainer(CurAttachedBrewing);
        CurAttachedBrewing = nil;
    end
    CurMainPlayer:closeContainer();

    local mItemTipsFrame = getglobal("MItemTipsFrame");
    if mItemTipsFrame:IsShown() then
        mItemTipsFrame:Hide();
    end

    if not getglobal("BrewingStandFrame"):IsRehide() then
        ClientCurGame:setOperateUI(false);
    end
end
function BrewingStandFrameCloseBtn_OnClick()
    HideBrewingStandFrameAllBoxTexture();
    BrewingSelectGrid = -1;
    getglobal("BrewingStandFrame"):Hide();
end

-------------------------------------------------------材料列表重建--------------------------------------------------------------------------------
function BrewingStand_RebuildMaterialList()
    BrewingMaterialList  = {};
    BrewingMaterialCount = 0;

    for i = 1, BACK_PACK_GRID_MAX do
        local grid_index = i + BACKPACK_START_INDEX - 1;
        local itemId = ClientBackpack:getGridItem(grid_index);
        if IsBrewingMaterial(itemId) then
            BrewingMaterialCount = BrewingMaterialCount + 1;
            BrewingMaterialList[BrewingMaterialCount] = grid_index;
            if BrewingMaterialCount >= BREWING_MATERIAL_GRID_MAX then
                return;
            end
        end
    end
end

-------------------------------------------------------左侧刷新--------------------------------------------------------------------------------
function BrewingStand_UpdateOneMaterialGrid(i)
    local btn    = getglobal("BrewingStandLeftBoxItem"..i);
    local icon   = getglobal("BrewingStandLeftBoxItem"..i.."Icon");
    local num    = getglobal("BrewingStandLeftBoxItem"..i.."Count");
    local durbkg = getglobal("BrewingStandLeftBoxItem"..i.."DurBkg");
    local durbar = getglobal("BrewingStandLeftBoxItem"..i.."Duration");

    local grid_index = BrewingMaterialList[i];

    -- ★ 底板永远显示
    btn:Show();

    if grid_index and ClientBackpack:getGridItem(grid_index) > 0 then
        -- 有材料：填内容
        btn:SetClientID(grid_index + 1);
        icon:Show();
        num:Show();
        UpdateGridContent(icon, num, durbkg, durbar, grid_index);
    else
        -- 空格子：只清内容，不隐藏底板
        btn:SetClientID(0);
        icon:SetTextureHuires(ClientMgr:getNullItemIcon());
        num:SetText("");
        durbkg:Hide();
        durbar:Hide();
    end
end

function BrewingStand_UpdateAllMaterialGrids()
    for i = 1, BREWING_MATERIAL_GRID_MAX do
        BrewingStand_UpdateOneMaterialGrid(i);
    end
end

-------------------------------------------------------右侧刷新--------------------------------------------------------------------------------
function BrewingStand_UpdateAreaGrids()
    for k, name in ipairs(t_brewingAreaNames) do
        local btn = getglobal(name);
        if btn then
            local grid_index = BREWING_AREA_START_INDEX + k - 1;   -- 9300 ~ 9304
            local icon   = getglobal(name.."Icon");
            local num    = getglobal(name.."Count");
            local durbkg = getglobal(name.."DurBkg");
            local durbar = getglobal(name.."Duration");

            if icon then
                UpdateGridContent(icon, num, durbkg, durbar, grid_index);
            end
            -- 不再调 SetClientID，XML 里 id=9301~9305 生效
        end
    end
end

-------------------------------------------------------移动接口--------------------------------------------------------------------------------
-- ★ 真正的移动接口：moveItem(src, dst, num)
function BrewingStand_MoveTo(srcIdx, dstIdx)
    local num = ClientBackpack:getGridNum(srcIdx);
    if num <= 0 then return false end

    -- 目标格有同类先清理/合并（照熔炉，如果没这个函数就去掉）
    if PutGridBeforeClearSameGrid then
        PutGridBeforeClearSameGrid(srcIdx, dstIdx);
    end

    CurMainPlayer:moveItem(srcIdx, dstIdx, num);
    return true;
end

-------------------------------------------------------点击逻辑--------------------------------------------------------------------------------
-- 左侧材料格点击：放入右侧空位
function BrewingMaterialGrid_OnClick()
    local btn = this;
    local clientId = btn:GetClientID();
    if not clientId or clientId <= 0 then return end
    local srcIdx = clientId - 1;   -- 还原真实背包索引

    local itemId  = ClientBackpack:getGridItem(srcIdx);
    local itemNum = ClientBackpack:getGridNum(srcIdx);
    if itemId <= 0 or itemNum <= 0 then return end

    local slot = BrewingStand_FindEmptyAreaSlot(itemId);
    if slot <= 0 then
        ClientCurGame:sendChat("酿造区已满");
        return;
    end
    local dstIdx = BREWING_AREA_START_INDEX + slot - 1;

    --ClientCurGame:sendChat(("★ move %d(id=%d x%d) → %d")
        --:format(srcIdx, itemId, itemNum, dstIdx));

    BrewingStand_MoveTo(srcIdx, dstIdx);

    SetBrewingStandFrameBoxTexture(btn:GetName());
    BrewingStand_RefreshAll();
end

-- 右侧酿造格点击：取回背包
function BrewingAreaGrid_OnClick()
    local clientId = this:GetClientID();   -- XML 里的 id（9301~9305）
    if not clientId or clientId <= 0 then return end
    local srcIdx = clientId - 1;           -- 9300 ~ 9304

    local num = ClientBackpack:getGridNum(srcIdx);
    if num <= 0 then return end

    BackPackAddItem(srcIdx, num, 1);

    SetBrewingStandFrameBoxTexture(nil);
    BrewingStand_RefreshAll();
end

-------------------------------------------------------辅助函数--------------------------------------------------------------------------------
-- ★ 临时：什么都能放（后续要做类型限制再改回）
function BrewingStand_CanPlace(slot, itemId)
    return true;
end

-- 找右侧第一个空位
function BrewingStand_FindEmptyAreaSlot(itemId)
    for k = 1, BREWING_AREA_GRID_MAX do
        local grid_index = BREWING_AREA_START_INDEX + k - 1;
        if ClientBackpack:getGridItem(grid_index) == 0
           and BrewingStand_CanPlace(k, itemId) then
            return k;
        end
    end
    return -1;
end

function SetBrewingStandFrameBoxTexture(btnName)
    HideBrewingStandFrameAllBoxTexture();
    if btnName ~= nil then
        local box = getglobal(btnName.."BoxTexture");
        if box then box:Show() end
    end
end

function HideBrewingStandFrameAllBoxTexture()
    for i = 1, BREWING_MATERIAL_GRID_MAX do
        local box = getglobal("BrewingStandLeftBoxItem"..i.."BoxTexture");
        if box then box:Hide() end
    end
    for k, name in ipairs(t_brewingAreaNames) do
        local box = getglobal(name.."BoxTexture");
        if box then box:Hide() end
    end
end

-------------------------------------------------------事件--------------------------------------------------------------------------------
function BrewingStandFrame_OnEvent()
    local ge = GameEventQue:getCurEvent();
    if arg1 ~= "GE_BACKPACK_CHANGE" then return end

    local frame = getglobal("BrewingStandFrame");
    if not frame:IsShown() then return end

    local grid_index = ge.body.backpack.grid_index;

    -- 酿造区变动 → 只刷右侧
    if grid_index >= BREWING_AREA_START_INDEX
       and grid_index < BREWING_AREA_START_INDEX + 1000 then
        BrewingStand_UpdateAreaGrids();
        return;
    end

    -- 整体变动 → 全刷
    if grid_index < 0 then
        BrewingStand_RefreshAll();
        return;
    end

    -- 单格变动（背包/快捷栏） → 重建左侧
    if (grid_index >= BACKPACK_START_INDEX and grid_index < BACKPACK_START_INDEX + 1000)
       or (grid_index >= SHORTCUT_START_INDEX and grid_index < SHORTCUT_START_INDEX + 1000) then
        BrewingStand_RebuildMaterialList();
        BrewingStand_UpdateAllMaterialGrids();
    end
end