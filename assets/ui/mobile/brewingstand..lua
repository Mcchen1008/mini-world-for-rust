--[[==================================================================================
    酿造台 / Brewing Stand
====================================================================================
  核心设计说明（重要，改代码前请先读这段）

  【为什么不用容器段】
  本项目里所有容器（储物箱/熔炉/漏斗/发射器/传感器/解析器/图纸…）的格子
  都由服务端通过 GE_OPEN_CONTAINER 事件打开，客户端自己无法打开新容器段。
  证据：playmain.lua 的 GE_OPEN_CONTAINER 分支里，合法 baseindex 只有
        FURNACE / STORAGE / FUNNEL / EMITTER / SENSOR / NPCTRADE /
        HORSE_EQUIP / FURNACE_OXY / BLUEPRINT / INTERPRETER / BUILDBLUEPRINT
        —— 没有酿造台。原版不存在酿造台容器段。

  因此本文件采用【纯客户端】实现：
        酿造区物品存放在 Lua 表 t_BrewingArea 中，
        与背包之间通过 addItem / removeItem 交互，完全不碰 9300 段。

  【已知的坑，勿重蹈】
  1. ClientBackpack 没有 attachContainer / detachContainer 方法，调用会报
     "attempt to call method 'attachContainer' a nil value"。
  2. GameEventQue 没有 postOpenContainer 方法。
  3. CurMainPlayer:moveItem 走服务端，目标段未被容器占用时请求会被丢弃。
  4. ClientBackpack:placeItem 虽纯客户端，但服务端不认识的段同样搬不动。
  以上四条都已在实测中确认。

  【已知限制】
  物品不落盘 —— 关闭界面或重新登录后酿造区会清空（物品自动退回背包，不会丢失）。
  若要像熔炉那样持久保存，必须由服务端实现 9300 段容器，客户端单独做不到。

  【物品 ID 待填】
  下面 t_brewingMaterialIds / BREWING_BLAZE_POWDER_ID / BREWING_WATER_BOTTLE_ID
  目前都是占位值，迷你世界真实 ID 需要查 DefMgr:getItemDef(物品id).ID 后替换。
  临时办法：把 SHOW_ALL_ITEMS 设为 true，左侧会显示背包里所有物品。
====================================================================================]]

------------------------- 可调参数 -------------------------
local DEBUG_BREWING   = false;   -- true 时聊天栏打印诊断信息
local SHOW_ALL_ITEMS  = true;    -- true = 左侧显示背包所有物品（调试用）
                                   -- false = 只显示 t_brewingMaterialIds 里的

------------------------- 基础常量 -------------------------
BREWING_MATERIAL_GRID_MAX = 30;              -- 左侧材料格数量
BREWING_AREA_GRID_MAX     = 5;               -- 右侧酿造位数量
BREWINGSTAND_START_INDEX  = 9300;            -- 服务端预留段（仅记录，本实现不用）

-- 引擎注入的鼠标悬停格，本地无定义，加兜底防 nil
MOUSE_PICKITEM_INDEX     = MOUSE_PICKITEM_INDEX or 16000;

------------------------- 布局参数 -------------------------
local BREWING_LEFT_COL  = 6;                -- 左侧每行列数
local BREWING_LEFT_CELL = 82;               -- 左侧每格边长

------------------------- 物品 ID 配置 --------------------
-- ★ 可酿造材料白名单：填入迷你世界的真实物品 ID
local t_brewingMaterialIds = {
    -- [1] = true,
    -- [3] = true,
    -- [376] = true,
};
local BREWING_BLAZE_POWDER_ID = 400;         -- ★ 烈焰粉真实 ID（待填）
local BREWING_WATER_BOTTLE_ID = 12701;       -- ★ 水瓶真实 ID（待填）

-- 右侧 5 格的控件名，数组下标 = 槽位号（1..5）
local t_brewingAreaNames = {
    "BrewingStandFrameBrewMaterial",          -- 1 材料
    "BrewingStandFrameBrewBlazePowder",       -- 2 烈焰粉
    "BrewingStandFrameBrewWaterBottleCenter", -- 3 水瓶（中）
    "BrewingStandFrameBrewWaterBottleLeft",   -- 4 水瓶（左）
    "BrewingStandFrameBrewWaterBottleRight",  -- 5 水瓶（右）
};

------------------------- 运行时状态 ----------------------
local BrewingSelectGrid    = -1;
local BrewingMaterialList  = {};   -- BrewingMaterialList[槽位] = 背包绝对索引
local BrewingMaterialCount = 0;

-- ★ 酿造区物品：t_BrewingArea[槽位号] = { id = 物品id, num = 数量 }
local t_BrewingArea        = {};

------------------------------------------------------- 诊断输出 ----------------
local function BDbg(fmt, ...)
    if not DEBUG_BREWING then return end
    local ok, s = pcall(string.format, fmt, ...)
    ClientCurGame:sendChat("[酿造台] " .. (ok and s or tostring(fmt)));
end

------------------------------------------------------- 物品判定 ----------------
local function IsBrewingMaterial(itemId)
    if not itemId or itemId <= 0 then return false end
    if SHOW_ALL_ITEMS then return true end
    if itemId == BREWING_BLAZE_POWDER_ID then return true end
    if itemId == BREWING_WATER_BOTTLE_ID then return true end
    return t_brewingMaterialIds[itemId] == true;
end

------------------------------------------------------- 酿造区读写 ----------------
local function Area_Get(k)
    return t_BrewingArea[k];
end

local function Area_Put(k, id, num)
    t_BrewingArea[k] = { id = id, num = num };
end

local function Area_Clear(k)
    t_BrewingArea[k] = nil;
end

-- 把某个槽位的全部物品退回背包（避免凭空消失）
local function Area_ReturnAll()
    for k = 1, BREWING_AREA_GRID_MAX do
        local slot = t_BrewingArea[k];
        if slot and slot.id and slot.id > 0 then
            ClientBackpack:addItem(slot.id, slot.num or 1);
            t_BrewingArea[k] = nil;
        end
    end
end

-- 鼠标悬停格上的残留物也退回背包
local function Area_ClearMouse()
    local pickId  = ClientBackpack:getGridItem(MOUSE_PICKITEM_INDEX);
    if pickId and pickId > 0 then
        local pickNum = ClientBackpack:getGridNum(MOUSE_PICKITEM_INDEX);
        ClientBackpack:addItem(pickId, pickNum);
        BDbg("清理鼠标格残留 item=%s num=%s", tostring(pickId), tostring(pickNum));
    end
end

------------------------------------------------------- 统一刷新 ----------------
function BrewingStand_RefreshAll()
    BrewingStand_RebuildMaterialList();
    BrewingStand_UpdateAllMaterialGrids();
    BrewingStand_UpdateAreaGrids();
end

------------------------------------------------------- Frame 生命周期 --------
function BrewingStandFrame_OnLoad()
    this:RegisterEvent("GE_BACKPACK_CHANGE");

    -- 左侧 30 格按 6 列排布
    for i = 1, BREWING_MATERIAL_GRID_MAX do
        local col = (i - 1) % BREWING_LEFT_COL;
        local row = math.floor((i - 1) / BREWING_LEFT_COL);
        local itembtn = getglobal("BrewingStandLeftBoxItem"..i);
        if itembtn then
            itembtn:SetPoint("topleft", "BrewingStandLeftBoxPlane", "topleft",
                col * BREWING_LEFT_CELL + 8,
                -(row * BREWING_LEFT_CELL + 8));
            itembtn:Show();
        end
    end

    local rows  = math.ceil(BREWING_MATERIAL_GRID_MAX / BREWING_LEFT_COL);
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

    -- 酿造区在 Lua 表里，关界面必须退回背包，否则物品凭空消失
    Area_ReturnAll();
    Area_ClearMouse();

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

------------------------------------------------------- 左侧材料列表 ------------
function BrewingStand_RebuildMaterialList()
    BrewingMaterialList  = {};
    BrewingMaterialCount = 0;

    -- 快捷栏 + 背包一起扫
    for base, max in pairs({
        [SHORTCUT_START_INDEX] = MAX_SHORTCUT,
        [BACKPACK_START_INDEX] = BACK_PACK_GRID_MAX,
    }) do
        for i = 1, max do
            local grid_index = base + i - 1;
            local itemId     = ClientBackpack:getGridItem(grid_index);
            if IsBrewingMaterial(itemId) then
                BrewingMaterialCount = BrewingMaterialCount + 1;
                BrewingMaterialList[BrewingMaterialCount] = grid_index;
                if BrewingMaterialCount >= BREWING_MATERIAL_GRID_MAX then
                    BDbg("材料列表：命中 %d 个（已满）", BrewingMaterialCount);
                    return;
                end
            end
        end
    end

    BDbg("材料列表：命中 %d 个", BrewingMaterialCount);
end

function BrewingStand_UpdateOneMaterialGrid(i)
    local btnName = "BrewingStandLeftBoxItem"..i;
    local btn  = getglobal(btnName);
    if not btn then return end

    local icon   = getglobal(btnName.."Icon");
    local num    = getglobal(btnName.."Count");
    local durbkg = getglobal(btnName.."DurBkg");
    local durbar = getglobal(btnName.."Duration");

    local grid_index = BrewingMaterialList[i];
    local itemId     = grid_index and ClientBackpack:getGridItem(grid_index) or 0;

    btn:Show();

    if grid_index and itemId and itemId > 0 then
        -- 有材料：SetClientID 存真实背包索引，点击时 GetClientID()-1 还原
        btn:SetClientID(grid_index + 1);
        if icon   then icon:Show();   UpdateGridContent(icon, num, durbkg, durbar, grid_index); end
        if num    then num:Show();    end
        if durbkg then durbkg:Hide(); end
        if durbar then durbar:Hide(); end
    else
        -- 空格子：清内容但保留底板
        btn:SetClientID(0);
        if icon   then icon:SetTextureHuires(ClientMgr:getNullItemIcon()); end
        if num    then num:SetText(""); end
        if durbkg then durbkg:Hide(); end
        if durbar then durbar:Hide(); end
    end
end

function BrewingStand_UpdateAllMaterialGrids()
    for i = 1, BREWING_MATERIAL_GRID_MAX do
        BrewingStand_UpdateOneMaterialGrid(i);
    end
end

------------------------------------------------------- 右侧酿造区刷新 ------------
function BrewingStand_UpdateAreaGrids()
    for k = 1, BREWING_AREA_GRID_MAX do
        local name = t_brewingAreaNames[k];
        local btn  = getglobal(name);
        if btn then
            local icon   = getglobal(name.."Icon");
            local num    = getglobal(name.."Count");
            local durbkg = getglobal(name.."DurBkg");
            local durbar = getglobal(name.."Duration");

            -- ClientID 直接编码槽位号，点击时 GetClientID() 即为槽位
            btn:SetClientID(k);

            local slot = Area_Get(k);
            if slot and slot.id and slot.id > 0 then
                SetItemIcon(icon, slot.id);
                if num    then num:SetText(tostring(slot.num)); end
                if durbkg then durbkg:Hide(); end
                if durbar then durbar:Hide(); end
            else
                if icon   then icon:SetTextureHuires(ClientMgr:getNullItemIcon()); end
                if num    then num:SetText(""); end
                if durbkg then durbkg:Hide(); end
                if durbar then durbar:Hide(); end
            end
        end
    end
end

------------------------------------------------------- 放入 / 取回 --------------
-- 放入：slot 参数是槽位号(1..5)，不是容器索引
function BrewingStand_MoveTo(srcIdx, slot)
    local itemId = ClientBackpack:getGridItem(srcIdx);
    local num    = ClientBackpack:getGridNum(srcIdx);
    if not itemId or itemId <= 0 or not num or num <= 0 then
        BDbg("放入失败：源格 %d 无物品", srcIdx);
        return false;
    end

    -- 目标槽已有东西：先退回背包
    local old = Area_Get(slot);
    if old then
        ClientBackpack:addItem(old.id, old.num);
        BDbg("槽%d 原物品 id=%s num=%s 已退回背包",
            slot, tostring(old.id), tostring(old.num));
    end

    -- 从背包扣 1 个
    local before = ClientBackpack:getGridNum(srcIdx);
    ClientBackpack:removeItem(srcIdx, 1);
    local after = ClientBackpack:getGridNum(srcIdx);

    if before and after and after >= before then
        -- removeItem 没生效，退回错误提示
        BDbg("removeItem 未生效：源格 %d 数量 %s → %s", srcIdx,
            tostring(before), tostring(after));
        ClientCurGame:sendChat("酿造台:放入失败（removeItem 无效）");
        return false;
    end

    Area_Put(slot, itemId, 1);
    BDbg("放入成功：背包格 %d → 槽%d（id=%s）", srcIdx, slot, tostring(itemId));
    return true;
end

-- 取回：k 是槽位号
function BrewingStand_TakeFrom(k)
    local slot = Area_Get(k);
    if not slot or not slot.id or slot.id <= 0 then
        BDbg("取回失败：槽%d 本来就是空的", k);
        return false;
    end

    BDbg("取回：槽%d id=%s num=%s → 背包",
        k, tostring(slot.id), tostring(slot.num));

    ClientBackpack:addItem(slot.id, slot.num);
    Area_Clear(k);
    return true;
end

------------------------------------------------------- 点击处理 ----------------
-- 左侧材料格点击 → 放入右侧第一个空位
function BrewingMaterialGrid_OnClick()
    local btn      = this;
    local clientId = btn:GetClientID();
    BDbg("左格点击 name=%s clientId=%s", btn:GetName(), tostring(clientId));

    if not clientId or clientId <= 0 then return end

    local srcIdx = clientId - 1;   -- 还原真实背包索引
    local itemId = ClientBackpack:getGridItem(srcIdx);
    BDbg("  srcIdx=%d itemId=%s", srcIdx, tostring(itemId));

    if not itemId or itemId <= 0 then return end

    local slot = BrewingStand_FindEmptyAreaSlot(itemId);
    BDbg("  FindEmptyAreaSlot=%d", slot);

    if slot <= 0 then
        ClientCurGame:sendChat("酿造区已满");
        return;
    end

    if not BrewingStand_MoveTo(srcIdx, slot) then
        return;
    end

    SetBrewingStandFrameBoxTexture(btn:GetName());
    BrewingStand_RefreshAll();
end

-- 右侧酿造格点击 → 取回背包
function BrewingAreaGrid_OnClick()
    local k = this:GetClientID();   -- UpdateAreaGrids 里设的就是槽位号
    BDbg("右格点击 槽位=%s", tostring(k));

    if not k or k < 1 or k > BREWING_AREA_GRID_MAX then return end
    if not BrewingStand_TakeFrom(k) then return end

    SetBrewingStandFrameBoxTexture(nil);
    BrewingStand_RefreshAll();
end

------------------------------------------------------- 辅助函数 ----------------
-- 槽位类型限制（暂时什么都能放，需要时在这里按 itemId 区分）
function BrewingStand_CanPlace(slot, itemId)
    return true;
end

-- 找右侧第一个空位（查 Lua 表）
function BrewingStand_FindEmptyAreaSlot(itemId)
    for k = 1, BREWING_AREA_GRID_MAX do
        if Area_Get(k) == nil and BrewingStand_CanPlace(k, itemId) then
            return k;
        end
    end
    return -1;
end

------------------------------------------------------- 选中框特效 ---------------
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
    for k = 1, BREWING_AREA_GRID_MAX do
        local box = getglobal(t_brewingAreaNames[k].."BoxTexture");
        if box then box:Hide() end
    end
end

------------------------------------------------------- 事件 --------------------
function BrewingStandFrame_OnEvent()
    if arg1 ~= "GE_BACKPACK_CHANGE" then return end

    local frame = getglobal("BrewingStandFrame");
    if not frame:IsShown() then return end

    -- 酿造区在 Lua 表里不随背包事件变化，只需重建左侧材料列表
    local ge         = GameEventQue:getCurEvent();
    local grid_index = ge.body.backpack.grid_index;
    if grid_index == nil then
        BrewingStand_RefreshAll();
        return;
    end

    if (grid_index >= BACKPACK_START_INDEX and grid_index < BACKPACK_START_INDEX + 1000)
       or (grid_index >= SHORTCUT_START_INDEX and grid_index < SHORTCUT_START_INDEX + 1000) then
        BrewingStand_RebuildMaterialList();
        BrewingStand_UpdateAllMaterialGrids();
    end
end
