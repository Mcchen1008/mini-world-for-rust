-- Runtime exercise of the binding groups added in `more_impls.rs`: every
-- call runs inside `pcall` with realistic arguments; failures are returned
-- as a list so `--lua-at` prints them (`lua[F]> ...`).
local fails = {}
local function try_(name, f)
    local ok, err = pcall(f)
    if not ok then
        fails[#fails + 1] = name .. ": " .. tostring(err)
    end
end
local function is(v, ty) return type(v) == ty end

-- world / mob APIs
local px, py, pz = CurMainPlayer:getPosition()
try_("addmob", function()
    local m = ClientCurGame:addmob(3001, px + 2, py, pz + 2)
    assert(m, "mob handle")
    assert(m:addAiTaskWander(), "addAiTaskWander")
    assert(m:addAiTaskLookIdle(), "addAiTaskLookIdle")
    assert(m:addAITaskHungry(), "addAITaskHungry")
    assert(m:getDefID() == 3001, "def id")
    assert(is(m:getMonsterDef(), "userdata"), "monster def")
    m:setColor(255); assert(m:getColor() == 255, "color")
    m:mobTamed(); assert(m:getTamed(), "tamed")
    m:setGrowingAge(10); assert(m:getGrowingAge() == 10, "age")
    assert(is(m:getMobAttrib(), "userdata"), "mob attrib")
    m:playBlockPlaceSound()
    m:ClearMob()
end)
try_("attrib", function()
    local a = MainPlayerAttrib
    a:addEnchant(1, 2)
    a:removeEnchant(1)
    a:addOxygen(5)
    a:staminaUsed(1)
    assert(a:getBuffIndex(1) == -1, "buff index")
end)
-- defs
try_("defs", function()
    assert(DefMgr:getHorseDef(1) == nil or is(DefMgr:getHorseDef(1), "userdata"), "horse def")
    assert(DefMgr:getEnchantMentDef(1) == nil or is(DefMgr:getEnchantMentDef(1), "userdata"), "enchant def")
    local it = DefMgr:getItemDef(5); assert(it and is(ModEditorMgr:getItemDefById(it.ID), "userdata"), "item def by id"); assert(ModEditorMgr:getItemKey(it.ID) == "StaticLava", "item key value")
    assert(is(ModEditorMgr:getMonsterDefById(3001), "userdata"), "monster def by id")
    assert(type(ModEditorMgr:getItemKey(it.ID)) == "string", "item key")
    assert(ModEditorMgr:getCustomItemCount() == 0, "custom count")
    assert(ModEditorMgr:isModEditing() == false, "editing")
    local s = DefMgr:getBookSeriesDef(1)
    assert(s and s.RewardNum == 20, "book series RewardNum " .. tostring(s and s.RewardNum))
end)
-- account / client
try_("account", function()
    local w = AccountManager:findWorldDesc(CurWorld:getOWID())
    assert(w and w.realowneruin == AccountManager:getUin(), "world desc owner")
    assert(AccountManager:getNumRoom() == 0, "rooms")
    local v = AccountManager:getAccountData():getVipInfo()
    assert(is(v, "table") and v.vipType ~= nil, "vip info")
    assert(ClientMgr:IsAllFileDownloadComplete() == true, "download complete")
    assert(ClientMgr:WriteMemFile("k", "hello"), "write mem")
    assert(ClientMgr:ReadMemFile("k") == "hello", "read mem")
    ClientMgr:statisticsGameEvent("EnterCreateWNum")
    assert(ClientMgr:playSound2D("sounds/ui/button/button_click.ogg", 1) == nil, "sound")
    assert(ClientMgr:getDeviceID() ~= "", "device id")
end)
try_("backpack", function()
    assert(type(ClientBackpack:updateCraftContainer(800, 2000, 1)) == "number", "craft container")
    assert(ClientBackpack:getGridEnchantNum(0) == 0, "enchant num")
    assert(type(ClientBackpack:getCurCraftId(0)) == "number" or ClientBackpack:getCurCraftId(0) == nil, "craft id")
end)
try_("stage", function()
    assert(ClientCurGame:getMainPlayer() ~= nil, "main player")
    assert(ClientCurGame:getGameStage() == "SurviveGame", "stage")
    local b = ClientCurGame:getPlayerBriefInfo(CurMainPlayer:getUin())
    assert(is(b, "table") and b.nickname ~= nil, "brief")
    ClientCurGame:showOperateUI(false)
    GameEventQue:postCurPlayerNum(1)
end)
-- UI
try_("ui", function()
    local f = getglobal("PlayMainFrame")
    assert(f, "frame")
    f:UpdateLayout()
    f:SetBlendAlpha(0.5)
    f:resizeRect(100, 50)
    f:ScrollDown()
    local v = getglobal("SelectRoleView")
    if v then
        v:setActorPosition(1, 2, 3)
        v:setCameraLookAt(0, 220, -1200, 0, 128, 0)
        v:setCameraWidthFov(30)
        v:setRotateAngle(40)
        v:playActorAnim("idle")
    end
    local b = getglobal("PlayMainFrameBackpackBtn")
    if b then
        b:SetAngle(10); assert(b:GetAngle() == 10, "angle")
        if b.SetChecked then b:SetChecked(true); assert(b:IsChecked(), "checked") end
        if b.ClearPushState then b:ClearPushState() end
        b:SetTextColor(255, 0, 0)
    end
    local r = tagRect_ToLua:new_local()
    r.m_nLeft = 0; r.m_nTop = 0; r.m_nRight = 10; r.m_nBottom = 20
    assert(r:getWidth() == 10 and r:getHeight() == 20 and r.m_nRight == 10, "rect")
    r.m_nRight = 0; assert(r:empty() == true, "rect empty")
end)
try_("model view", function()
    local p = CurMainPlayer:getBody()
    if p then p:getBodyType(); p:attachUIModelView(0); p:detachUIModelView() end
    assert(CustomModelMgr:getCustomModelNum() == 0, "custom models")
    assert(CustomModelMgr:getActorBody() ~= nil, "actor body")
end)
try_("misc", function()
    LuaInterface.io_open("ui/mobile/offline_patch.lua")
    assert(LuaInterface:io_line(1) ~= nil, "io line")
    LuaInterface:io_close(1)
    DebugDataMgr:getCameraInfo()
    RecordPkgMgr:setCharacter(1, "n", 0, 1, 0)
    assert(RecordPkgMgr:getCharacterNum() >= 1, "record character")
    assert(HomeChest:getBuddyChestTreeLevel() == 0, "home chest")
    MapMarkingMgr:updateCircle()
    WorldRenderer:addGlobalEffect("x")
    CutSceneMgr:spawnNoAIMob(3001, px, py, pz)
end)
if #fails == 0 then
    return "api-exercise: all ok"
end
return "api-exercise: " .. #fails .. " failures: " .. table.concat(fails, " | ")
