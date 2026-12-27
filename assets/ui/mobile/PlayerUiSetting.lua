
local UIPOS_FILE = "/storage/emulated/0/miniplay/com.minitech.miniworld.v0_30_15.qazwsx/uipos.txt"

SCALE_MIN = 0.5
SCALE_MAX = 2.0

CustomPos_Default = {
    ["PlayMainFrameMyButtonBtn"] = {point="center",      relativeTo="Compass",        relativePoint="topleft",    x=-90,  y=105,   scale=1.0},
    ["GVoiceJoinRoomBtn"]        = {point="center",      relativeTo="Compass",        relativePoint="topleft",    x=-15,  y=140,   scale=1.0},
    ["MicSwitchBtn"]             = {point="center",      relativeTo="Compass",        relativePoint="topleft",    x=-20,  y=105,   scale=1.0},

    ["PlayMainFrameSneak"]       = {point="bottomright", relativeTo="PlayMainFrame",  relativePoint="bottomright", x=-8,  y=-170,  scale=1.0},
    ["PlayMainFrameFly"]         = {point="bottomright", relativeTo="PlayMainFrame",  relativePoint="bottomright", x=-10, y=-156,  scale=1.0},
    ["PlayAchievementBtn"]       = {point="topright",    relativeTo="PlayMainFrame",  relativePoint="topright",    x=-18, y=140,   scale=1.0},
    ["AdventureNoteBtn"]         = {point="topright",    relativeTo="PlayMainFrame",  relativePoint="topright",    x=-22, y=128,   scale=1.0},
    ["MultiChatBtn"]             = {point="center",      relativeTo="PlayMainFrame",  relativePoint="topright",    x=-140,y=232,   scale=1.0},
    ["Compass"]                  = {point="topright",    relativeTo="PlayMainFrame",  relativePoint="topright",    x=-10, y=0,     scale=1.0},
    ["SetSightingTelescopeBtn"]  = {point="bottomleft",  relativeTo="PlayMainFrame",  relativePoint="bottomleft",  x=9,   y=-250,  scale=1.0},
    ["AccRideCallBtn"]           = {point="bottomright", relativeTo="PlayMainFrame",  relativePoint="bottomright", x=-9,  y=-316,  scale=1.0},
    ["PlayMainFrameBackpack"]    = {point="center",      relativeTo="PlayShortcut",   relativePoint="right",       x=-44, y=0,     scale=1.0},

    ["GongNengFrameSettingBtn"]  = {point="topright",    relativeTo="GongNengFrame",  relativePoint="topright",    x=-7,  y=-8,    scale=1.0},
    ["GongNengFrameScreenshotBtn"]={point="topright",    relativeTo="GongNengFrameRuleSetGNBtn", relativePoint="topright", x=0, y=0, scale=1.0},
}

CustomPos = CustomPos or {}
for name, p in pairs(CustomPos_Default) do
    if not CustomPos[name] then
        CustomPos[name] = {
            point = p.point,
            relativeTo = p.relativeTo,
            relativePoint = p.relativePoint,
            x = p.x, y = p.y,
            scale = p.scale or 1.0,
        }
    else
        if CustomPos[name].scale == nil then
            CustomPos[name].scale = 1.0
        end
    end
end

LayoutTargets = {
    "PlayMainFrameMyButtonBtn",
    "GVoiceJoinRoomBtn",
    "MicSwitchBtn",
    "PlayMainFrameSneak",
    "PlayMainFrameFly",
    "PlayAchievementBtn",
    "AdventureNoteBtn",
    "MultiChatBtn",
    "Compass",
    "SetSightingTelescopeBtn",
    "AccRideCallBtn",
    "PlayMainFrameBackpack",
    "GongNengFrameSettingBtn",
    "GongNengFrameScreenshotBtn",
}

LayoutEditMode = false
LayoutEditPos  = {}
LayoutEditSel  = nil

--尺寸缩放

ButtonSizeCache = {}

local function _saveOrigSize(widget, list)
    if not widget then return end
    if not widget.GetWidth then return end

    local w = widget:GetWidth()
    local h = widget:GetHeight()
    if w and h then
        table.insert(list, {obj = widget, w = w, h = h})
    end

    local n = 0
    if widget.GetNumChildren then
        n = widget:GetNumChildren() or 0
    end
    for i = 1, n do
        local child = widget:GetChild(i - 1)
        if child then
            _saveOrigSize(child, list)
        end
    end
end

function ApplyButtonScale(name, scale)
    local btn = getglobal(name)
    if not btn then return end

    if not ButtonSizeCache[name] then
        ButtonSizeCache[name] = {}
        _saveOrigSize(btn, ButtonSizeCache[name])
    end

    local list = ButtonSizeCache[name]
    for i = 1, #list do
        local it = list[i]
        local w = it.w * scale
        local h = it.h * scale
        if w < 1 then w = 1 end
        if h < 1 then h = 1 end
        it.obj:SetSize(w, h)
    end
end

--读存和应用到界面位置

function CustomLayout_Apply()
    for name, p in pairs(CustomPos) do
        local btn = getglobal(name)
        if btn then
            btn:SetPoint(
                p.point or "center",
                p.relativeTo or "Compass",
                p.relativePoint or "topleft",
                p.x, p.y
            )
            if p.scale and p.scale ~= 1.0 then
                ApplyButtonScale(name, p.scale)
            end
        end
    end
end

function CustomLayout_Save()
    local f = io.open(UIPOS_FILE, "w")
    if not f then return end
    for name, p in pairs(CustomPos) do
        f:write(name, "|",
            p.point or "center", "|",
            p.relativeTo or "Compass", "|",
            p.relativePoint or "topleft", "|",
            p.x, "|", p.y, "|", (p.scale or 1.0), "\n")
    end
    f:close()
end

function CustomLayout_Load()
    local f = io.open(UIPOS_FILE, "r")
    if not f then
        local w = io.open(UIPOS_FILE, "w")
        if w then w:close() end
        return
    end
    for line in f:lines() do
        local name, point, relTo, relPoint, x, y, scale =
            string.match(line, "([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)")
        if not name then
            name, point, relTo, relPoint, x, y =
                string.match(line, "([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)|([^|]+)")
            scale = 1.0
        end
        if name and point and relTo and relPoint and x and y then
            CustomPos[name] = {
                point = point,
                relativeTo = relTo,
                relativePoint = relPoint,
                x = tonumber(x) or 0,
                y = tonumber(y) or 0,
                scale = tonumber(scale) or 1.0,
            }
        end
    end
    f:close()
end

--编辑

function LayoutEdit_Open()
    LayoutEditMode = true
    LayoutEditPos  = {}
    LayoutEditSel  = nil

    for i = 1, #LayoutTargets do
        local name = LayoutTargets[i]
        local p = CustomPos[name]
        if p then
            LayoutEditPos[name] = {
                point = p.point,
                relativeTo = p.relativeTo,
                relativePoint = p.relativePoint,
                x = p.x, y = p.y,
                scale = p.scale or 1.0,
            }
        else
            LayoutEditPos[name] = {
                point = "center", relativeTo = "Compass",
                relativePoint = "topleft", x = 0, y = 0, scale = 1.0,
            }
        end
        local btn = getglobal(name)
        if btn then btn:Show() end
    end

    -- 滑块归位到 1.0
    local slider = getglobal("CustomEditPadScaleSlider")
    if slider then
        slider:SetValue(100)
    end
    UpdateScaleBarVisual(1.0)

    local pad = getglobal("CustomEditPad")
    if pad then pad:Show() end

    ShowGameTips("编辑模式：点按钮选中，拖动滑块缩放", 3)
end

function LayoutEdit_Close(save)
    if save then
        for i = 1, #LayoutTargets do
            local name = LayoutTargets[i]
            local p = LayoutEditPos[name]
            if p then
                CustomPos[name] = {
                    point = p.point,
                    relativeTo = p.relativeTo,
                    relativePoint = p.relativePoint,
                    x = p.x, y = p.y,
                    scale = p.scale or 1.0,
                }
            end
        end
        CustomLayout_Apply()
        CustomLayout_Save()
        ShowGameTips("已保存", 3)
    else
        CustomLayout_Apply()
        ShowGameTips("已取消", 3)
    end

    LayoutEditMode = false
    LayoutEditSel  = nil

    local pad = getglobal("CustomEditPad")
    if pad then pad:Hide() end
end

function LayoutEdit_Select(name)
    if not LayoutEditMode then return end
    LayoutEditSel = name

    --同步滑块到选中按钮的 scale
    local p = LayoutEditPos[name]
    if p then
        local slider = getglobal("CustomEditPadScaleSlider")
        if slider then
            slider:SetValue(math.floor((p.scale or 1.0) * 100))
        end
        UpdateScaleBarVisual(p.scale or 1.0)
    end

    ShowGameTips("选中：" .. name, 3)
end

function LayoutEdit_Move(dx, dy)
    if not LayoutEditSel then return end
    local p = LayoutEditPos[LayoutEditSel]
    if not p then return end

    p.x = p.x + dx
    p.y = p.y + dy

    local btn = getglobal(LayoutEditSel)
    if btn then
        btn:SetPoint(p.point, p.relativeTo, p.relativePoint, p.x, p.y)
    end
end

local SCALEBAR_MAXW = 330

function UpdateScaleBarVisual(scale)
    if not scale then return end
    local ratio = (scale - SCALE_MIN) / (SCALE_MAX - SCALE_MIN)
    if ratio < 0 then ratio = 0 end
    if ratio > 1 then ratio = 1 end

    local w = math.floor(SCALEBAR_MAXW * ratio)
    if w < 1 then w = 1 end

    local pro = getglobal("CustomEditPadScaleSliderPro")
    if pro then
        pro:SetWidth(w)
        pro:ChangeTexUVWidth(w)
    end
end

function CustomEditScaleSlider_OnValueChanged()
    -- 更新进度条视觉
    local v = 100
    if this and this.GetValue then
        v = this:GetValue()
    end

    if not LayoutEditMode then return end
    if not LayoutEditSel then return end

    local p = LayoutEditPos[LayoutEditSel]
    if not p then return end

    local scale = v / 100
    if scale < SCALE_MIN then scale = SCALE_MIN end
    if scale > SCALE_MAX then scale = SCALE_MAX end
    p.scale = scale

    ApplyButtonScale(LayoutEditSel, scale)
    UpdateScaleBarVisual(scale)
end

--长按连续移动按钮

local HoldDir    = nil
local HoldStart  = nil
local HoldLast   = nil
local HOLD_DELAY = 2
local HOLD_INTERVAL = 0.1

local HoldDelta = {
    Up    = {  0,  5 },
    Down  = {  0, -5 },
    Left  = { -5,  0 },
    Right = {  5,  0 },
}

local function HoldBegin(dir)
    HoldDir   = dir
    HoldStart = nil
    HoldLast  = nil
end

local function HoldEnd(dir)
    if HoldDir == dir then
        HoldDir   = nil
        HoldStart = nil
        HoldLast  = nil
    end
end

local function HoldUpdate(dir)
    if HoldDir ~= dir then return end
    if type(arg1) ~= "number" then return end

    if HoldStart == nil then
        HoldStart = arg1
        HoldLast  = arg1
        return
    end

    if arg1 - HoldStart < HOLD_DELAY then return end

    if arg1 - HoldLast >= HOLD_INTERVAL then
        HoldLast = arg1
        local d = HoldDelta[dir]
        LayoutEdit_Move(d[1], d[2])
    end
end

--重置

function CustomLayout_Reset()
    -- 先恢复所有按钮尺寸
    for name, list in pairs(ButtonSizeCache) do
        for i = 1, #list do
            local it = list[i]
            it.obj:SetSize(it.w, it.h)
        end
    end
    ButtonSizeCache = {}

    CustomPos = {}
    for name, p in pairs(CustomPos_Default) do
        CustomPos[name] = {
            point = p.point,
            relativeTo = p.relativeTo,
            relativePoint = p.relativePoint,
            x = p.x, y = p.y,
            scale = p.scale or 1.0,
        }
    end

    if LayoutEditMode then
        LayoutEditPos = {}
        for name, p in pairs(CustomPos) do
            LayoutEditPos[name] = {
                point = p.point,
                relativeTo = p.relativeTo,
                relativePoint = p.relativePoint,
                x = p.x, y = p.y,
                scale = p.scale or 1.0,
            }
        end
        LayoutEditSel = nil

        local slider = getglobal("CustomEditPadScaleSlider")
        if slider then slider:SetValue(100) end
        UpdateScaleBarVisual(1.0)
    end

    CustomLayout_Apply()
    CustomLayout_Save()
    ShowGameTips("已重置键位", 3)
end

--方向类点击

function MyButton_OnClick()
    if LayoutEditMode then
        LayoutEdit_Select("PlayMainFrameMyButtonBtn")
    else
        LayoutEdit_Open()
    end
end

function CustomEditUp_OnClick()          LayoutEdit_Move( 0,  5) end
function CustomEditUp_MouseDown()        HoldBegin("Up")        end
function CustomEditUp_MouseUp()          HoldEnd("Up")          end
function CustomEditUp_MouseDownUpdate()  HoldUpdate("Up")       end

function CustomEditDown_OnClick()        LayoutEdit_Move( 0, -5) end
function CustomEditDown_MouseDown()      HoldBegin("Down")      end
function CustomEditDown_MouseUp()        HoldEnd("Down")        end
function CustomEditDown_MouseDownUpdate()HoldUpdate("Down")     end

function CustomEditLeft_OnClick()        LayoutEdit_Move(-5,  0) end
function CustomEditLeft_MouseDown()      HoldBegin("Left")      end
function CustomEditLeft_MouseUp()        HoldEnd("Left")        end
function CustomEditLeft_MouseDownUpdate()HoldUpdate("Left")     end

function CustomEditRight_OnClick()       LayoutEdit_Move( 5,  0) end
function CustomEditRight_MouseDown()     HoldBegin("Right")     end
function CustomEditRight_MouseUp()       HoldEnd("Right")       end
function CustomEditRight_MouseDownUpdate()HoldUpdate("Right")   end

function CustomEditSave_OnClick()   LayoutEdit_Close(true)  end
function CustomEditCancel_OnClick() LayoutEdit_Close(false) end
function CustomEditReset_OnClick()  CustomLayout_Reset()    end

function CustomEditPadClose_OnClick()
    LayoutEdit_Close(true)
end