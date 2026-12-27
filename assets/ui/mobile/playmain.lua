

MAX_SHORTCUT = 8
ShortCut_SelectedIndex = -1
CurPlayerExpVal = 0;
ShowBallOperateTipsTime = 0;

local BattleCoundBlinkingTime = 0;

function PlayerBlocksIsWeb()
    if not (CurMainPlayer and CurWorld) then
        return false
    end
    
    local px = CurMainPlayer:getBlockX()
    local py = CurMainPlayer:getBlockY()
    local pz = CurMainPlayer:getBlockZ()
    
    -- 获取腿部和头部的方块ID
    local blockLeg = CurWorld:getBlockID(px, py, pz)       -- 腿部
    local blockHead = CurWorld:getBlockID(px, py + 1, pz)   -- 头部
    
    if blockLeg == 803 or blockHead == 803 then
        MainPlayerAttrib:addBuff(58, 1)
        return true
    else
        MainPlayerAttrib:removeBuff(58)
        return false
    end
end

function FindEnderBoxNearby()
    if not (CurMainPlayer and CurWorld) then return nil end

    local px = CurMainPlayer:getBlockX()
    local py = CurMainPlayer:getBlockY()
    local pz = CurMainPlayer:getBlockZ()
    if not px then return nil end

    local mgr = CurWorld:getContainerMgr()
    if not mgr then
        --ClientCurGame:sendChat("[EB] no ContainerMgr")
        return nil
    end

    local rx, ry = 12, 6
    local bestChest, bestX, bestY, bestZ = nil, nil, nil, nil
    local bestDist = 99999
    local hits = 0

    for dx = -rx, rx do
        for dy = -ry, ry do
            for dz = -rx, rx do
                local x, y, z = px + dx, py + dy, pz + dz
                local id = CurWorld:getBlockID(x, y, z)
                if id == ENDERBOX_BLOCK_ID then
                    hits = hits + 1
                    local dist = dx*dx + dy*dy + dz*dz
                    --ClientCurGame:sendChat("[Hit] " .. x .. "," .. y .. "," .. z .. " dist=" .. dist)
                    if dist < bestDist then
                        local chest = mgr:getStorageBox(x, y, z)
                        if chest then
                            bestChest = chest
                            bestX, bestY, bestZ = x, y, z
                            bestDist = dist
                        end
                    end
                end
            end
        end
    end

    --ClientCurGame:sendChat("[Scan] hits=" .. hits .. " best=" ..
        --tostring(bestX) .. "," .. tostring(bestY) .. "," .. tostring(bestZ))

    return bestChest
end

----------------------------------------------------UIHideFrame---------------------------------------------------
t_UIName = { "PlayMainFrame", "GongNengFrame"}

function UIHideFrame_OnLoad()
	-- this:setUpdateTime(0.05);
end

function UIHideFrame_OnShow()
	-- getglobal("UIHideFrameTex"):SetBlendAlpha(1);	
	if ClientMgr:isShareEnabled() then  														-- and not IsOverseasVer()
		getglobal("UIHideFrameScreenshotBtn"):Show();
	else
		getglobal("UIHideFrameScreenshotBtn"):Hide();
	end

	if ClientMgr:isPC() then
		getglobal("UIHideFrameScreenshotBtn"):Hide();
		getglobal("UIHideFrameExitBtn"):Hide();
	end
end

function UIHideFrame_OnClick()
	-- if getglobal("UIHideFrameTex"):GetBlendAlpha() <= 0.1 then
	-- 	getglobal("UIHideFrameTex"):SetBlendAlpha(1);
	-- else
		-- for i=1, #(t_UIName) do
		-- 	local frame = getglobal(t_UIName[i]);
		-- 	frame:Show();
		-- end
		-- getglobal("UIHideFrame"):Hide();
		-- CurMainPlayer:setUIHide(false);
		-- if CUR_WORLD_MAPID > 0 then
		-- 	if not getglobal("InstanceTaskFrame"):IsShown() then
		-- 		getglobal("InstanceTaskFrame"):Show();
		-- 	end
		-- end
		-- ClientMgr:setGameData("hideui", 0);
		-- ClientMgr:appalyGameSetData();
	-- end
end

function UIHideFrame_OnUpdate()
	-- local UIHideFrameTex = getglobal("UIHideFrameTex")
	-- if UIHideFrameTex:GetBlendAlpha() > 0.1 then
	-- 	local alpha = UIHideFrameTex:GetBlendAlpha() - 0.05;
	-- 	if alpha < 0.1 then
	-- 		alpha = 0.1;
	-- 	end
	-- --	UIHideFrameTex:SetBlendAlpha(alpha);
	-- 	local cVal = alpha*255;
	-- 	UIHideFrameTex:SetColor(cVal, cVal, cVal, cVal);
	-- end
end

function UnhideAllUI()
	ClientMgr:setGameData("hideui", 0);
	ClientMgr:appalyGameSetData();

	for i=1, #(t_UIName) do
		local frame = getglobal(t_UIName[i]);
		frame:Show();
	end
	getglobal("UIHideFrame"):Hide();
	CurMainPlayer:setUIHide(false);
	if CUR_WORLD_MAPID > 0 then
		if not getglobal("InstanceTaskFrame"):IsShown() then
			getglobal("InstanceTaskFrame"):Show();
		end
	end
end

function UIHideFrameExitBtn_OnClick()
	UnhideAllUI();
end

function SetGunMagazine(currentCount, maxCount)
	if currentCount == -1 then
		getglobal("GunMagazine"):Hide()
        getglobal("ColoreSelectedFrame"):Hide()
		getglobal("SetSightingTelescopeBtn"):Hide()
	else
        local tips = getglobal("GunMagazineTips")
        local background = getglobal("GunMagazineBackground")

        if CurMainPlayer:getCurToolID() == ITEM_COLORED_GUN or CurMainPlayer:getCurToolID() == ITEM_COLORED_EGG or CurMainPlayer:getCurToolID() == ITEM_COLORED_EGG_SMALL then
            
            local selection = getglobal("ColoreSelected")

            if CurMainPlayer:getSelectedColor() == -1 then
                tips:SetTextColor(255,255,255)
                selection:SetColor(255,255,255)
                selection:SetTexUV("tsb_dikuang03.png")
            else
                local r,g,b
                b = CurMainPlayer:getSelectedColor() % 256
                g = ((CurMainPlayer:getSelectedColor())/256) % 256
                r = ((CurMainPlayer:getSelectedColor())/(256*256)) % 256

                tips:SetTextColor(r,g,b)
                selection:SetColor(r,g,b)
                selection:SetTexUV("tsb_dikuang02.png")
            end

            getglobal("ColoreSelectedFrame"):Show()            
		    background:SetTexUV("tsb_background.png")
            tips:SetText(GetS(6034))
        else
            getglobal("ColoreSelectedFrame"):Hide()
		    background:SetTexUV("czjm_btn_magazine.png")
            tips:SetTextColor(255,255,255)
		    tips:SetText(currentCount.."/"..maxCount)
        end

		getglobal("GunMagazine"):Show()
	end

end

function UIHideFrameScreenshotBtn_OnClick()
	local id = CurWorld:getOWID();
	StartShareOnScreenshot('map', id);
end

----------------------------------------------------SurvivalGameNovice------------------------------------------------
--新手引导游戏内遮罩层点击事件处理
function SurvivalGameNovice_OnClick()
	if not NoviceClickSwitch then return end

	if not AccountManager:getNoviceGuideState("welcome") then
		getglobal("GuideTipsFrame"):Hide();
		AccountManager:setNoviceGuideState("welcome", true);
		AccountManager:setCurNoviceGuideTask(2);
		ShowCurNoviceGuideTask();
		this:Hide();		
	end
	
end
-------------------------------------------------ExtremityTipsFrame------------------------------
function ExtremityTipsFrame_OnShow()
	HideAllFrame("ExtremityTipsFrame", false);

	local descRich = getglobal("ExtremityTipsFrameDesc");
	if (CurWorld:getCurMapID() == 2)  then  --太空世界系统弹框设置
		descRich:SetText(GetS(20207), 216, 187, 142);
		getglobal("ExtremityTipsFrameTitle"):SetText(GetS(20206));
		getglobal("ExtremityTipsFrameFightIcon"):SetTexUV("xtc_icon06");
	elseif (CurWorld:getCurMapID() == 3)  then  --太空世界系统弹框设置
		descRich:SetText(GetS(21018), 216, 187, 142);
		getglobal("ExtremityTipsFrameTitle"):SetText(GetS(21017));
		getglobal("ExtremityTipsFrameFightIcon"):SetTexUV("xtc_icon01");
	else
		getglobal("ExtremityTipsFrameFightIcon"):SetTexUV("xtc_icon01");
		getglobal("ExtremityTipsFrameTitle"):SetText(GetS(3180));
	--	descRich:SetPoint("TOPLEFT", "ExtremityTipsFrameBkg", "TOPLEFT", 174, 58);
		descRich:SetText(GetS(3182), 216, 187, 142);
	end 

	if not getglobal("ExtremityTipsFrame"):IsReshow() and ClientCurGame.setOperateUI then
		ClientCurGame:setOperateUI(true);
	end
end

function ExtremityTipsFrame_OnHide()
--	HideAllFrame("ExtremityTipsFrame", false);

	if not getglobal("ExtremityTipsFrame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end
end

function ExtremityTipsFrame_OnClick()
	getglobal("ExtremityTipsFrame"):Hide();
end

function newTotemMsgbox(x, y, z, mapid)
	local totempos = {x = x, y= y, z =z, mapid=mapid};
	MessageBox(5, GetS(9002), function(btn, totempos)
		if btn == 'left' then
			WorldMgr:addTotemPoint(totempos.x, totempos.y, totempos.z, totempos.mapid);
		end
	end, totempos);
end
----------------------------------------------------PlayMainFrame-----------------------------------------------------
t_allFrame =  {
		"CreateBackpackFrame",
		"AdventureNoteFrame",
		"StorageBoxFrame",
		"FurnaceFrame",
		"BrewingstandFrame",
		"FurnaceOxyFrame",
		"RepairFrame", 
		"CraftingTableFrame",
		"AchievementFrame",
		"DeathFrame",
		"BuffFrame",
		"EnchantFrame",
		"IntroduceFrame",
		"MonumentFrame",
		"MapFrame",
		"NewStoreFrame",
		"NpcTradeFrame",
		"StarConvertFrame",
		"ExtremityDeathFrame",
		"ExtremityTipsFrame",
		"ArchiveGradeFrame",
		"RideFrame",
		"BattleDeathFrame",
		"BattleFrame",
		"BattleEndShadeFrame",
		"BattleEndFrame",
		"AccRideCallFrame",
		"FeedBackFrame",
		"RuleSetFrame",
		"NewRuleSetFrame",
		"RoleAttrFrame",
		"RoomUIFrame",
		"FriendUIFrame",
		"GameSetFrame",
		"ActivityFrame",
		"AdvertFrame",
		"MarketActivityFrame",
		"FeedBackFrame",
		"MessageBoxFrame",
		"KeyDescriptionFrame",
		"StarConvertFrame",
		"OutGameConfirmFrame",
		"NewStoreFrame",
		"ScreenEffectFrame",
		"InstructionParserFrame",
		"SignalParserFrame",
		"NpcDialogueFrame",
		"BlueprintFrame",
		"ActionLibraryFrame",
		"CharacterActionFrame",
		"MeasureDistanceFrame",
		"NpcTaskFrame",
		"DeveloperStoreFrame",
		"DeveloperStoreMapPurchaseFrame",
		"BluePrintDrawingFrame",
		"MyButtonBtn",
	}

local t_DeathFrames = {
			"DeathFrame", "ExtremityDeathFrame", "BattleDeathFrame",
			}

function HideAllFrame(frameName, isHideMain)
	local isDead = false;
	local isDeadFrame = false;
	for i=1, #(t_DeathFrames) do
		if not isDead and getglobal(t_DeathFrames[i]):IsShown() then
			isDead = true;
		end
		
		if not isDeadFrame and frameName == t_DeathFrames[i] then
			isDeadFrame = true;
		end
	end
	if isDead then
		if not isDeadFrame and frameName ~= nil then
			getglobal(frameName):Hide();
			return;
		end
		--[[
		if getglobal("SetMenuFrame"):IsShown() then
			getglobal("SetMenuFrame"):Hide();
			ClientCurGame:setInSetting(false);
		else

			getglobal("SetMenuFrame"):Show();
			ClientCurGame:setInSetting(true);
		end
		]]
	end
	for i=1, #(t_allFrame) do		
		if t_allFrame[i] ~= frameName then
			local frame = getglobal(t_allFrame[i]);
			if frame:IsShown() then
				frame:Hide();
			end
		end
	end

	if isHideMain then
		getglobal("GongNengFrame"):Hide();
		PlayMainFrameUIHide();
		--ClientCurGame:showOperateUI(false);
	end
end

function ShowMainFrame()
	if ClientMgr:getGameData("hideui") == 1 then return end
	
	getglobal("GongNengFrame"):Show();
	PlayMainFrameUIShow();
end

function HideAllUI()
	for i=1, #(t_UIName) do
		local frame = getglobal(t_UIName[i]);
		if frame:IsShown() then
			frame:Hide();
		end
	end
	for i=1, #(t_allFrame) do		
		local frame = getglobal(t_allFrame[i]);
		if frame:IsShown() then
			frame:Hide();
		end
	end

	if CUR_WORLD_MAPID > 0 then
		if getglobal("InstanceTaskFrame"):IsShown() then
			getglobal("InstanceTaskFrame"):Hide();
		end

		if getglobal("BossHpFrame"):IsShown() then
			getglobal("BossHpFrame"):Hide();
		end

		if getglobal("WitheredHpFrame"):IsShown() then
			getglobal("WitheredHpFrame"):Hide();
		end

		if getglobal("PlotFrame"):IsShown() then
			getglobal("PlotFrame"):Hide();
		end
	end
	CurMainPlayer:setUIHide(true);
	getglobal("UIHideFrame"):Show();
end
-----------------------------------------------------OpenGame----------------------------------------------------------
local NeedOpenMakerRunGame = false;
function OpenGameCloseBtn_OnClick()
	getglobal("OpenGame"):Hide();
	NeedOpenMakerRunGame = false;
end

function OpenGameOkBtnBtn_OnClick()
	ClientCurGame:hostStartGame();
	getglobal("OpenGame"):Hide();
	NeedOpenMakerRunGame = false;
end

function OpenGame_OnLoad()
	this:RegisterEvent("GIE_WAITHOST_STARTGAME")
	this:RegisterEvent("GIE_CLOSE_HOST_STARTGAME")
end

function OpenGame_OnEvent()
	if arg1 == "GIE_WAITHOST_STARTGAME" and IsRoomOwner() then
		NeedOpenMakerRunGame = true;
		getglobal("OpenGame"):Show();
	elseif arg1 == "GIE_CLOSE_HOST_STARTGAME" and IsRoomOwner() then
		NeedOpenMakerRunGame = false;
		getglobal("OpenGame"):Hide();
	end
end

function OpenGame_OnHide()
	if not getglobal("OpenGame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end
end

function OpenGame_OnShow()
	if not getglobal("OpenGame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end
end

-------------------------------------------------RocketUIFrame---------------------------------------------
local RocketInSpace = false;
function RocketUIFrameChange(isshow, posy)
	if isshow then
		if not getglobal("RocketUIFrame"):IsShown() then
			getglobal("RocketUIFrame"):Show();
		end

		if getglobal("MapFrame"):IsShown() then
			getglobal("RocketUIFrameLeft"):Hide();
		else
			getglobal("RocketUIFrameLeft"):Show();
		end

		if posy >= 25600 then
			posy = 25600;
			if not RocketInSpace then
				RocketInSpace = true;
				getglobal("RocketUIFrameMask"):Show();
				getglobal("RocketUIFrameMask"):SetBlendAlpha(0);
			end
		else
			if RocketInSpace then
				RocketInSpace = false;
			end
			getglobal("RocketUIFrameMask"):Hide();
		end
		
		local offsetY = math.ceil(posy/25600*190);
		getglobal("RocketUIFrameLeftIcon"):SetPoint("bottom", "RocketUIFrameLeftBkg", "bottom", 0, -3-offsetY);
	else
		getglobal("RocketUIFrame"):Hide();
		RocketInSpace = false;
	end
end

function RocketUIFrame_OnUpdate()
	if RocketInSpace then
		local alpha = getglobal("RocketUIFrameMask"):GetBlendAlpha() + 1/60;
		--print("kekeke RocketUIFrame_OnUpdate alpha", alpha);
		if alpha >= 1 then
			alpha = 1;
			RocketInSpace = false;
			getglobal("RocketUIFrameMask"):Hide();
			if CurMainPlayer then
				local rocket = CurMainPlayer:getRidingRocket();
				if rocket then
					local mapid = CurMainPlayer:getCurWorldMapId() == 0 and 2 or 0;
					rocket:teleportMap(mapid);
				end
			end
		end

		ClientMgr:setMusicVolume(1-alpha);

		getglobal("RocketUIFrameMask"):SetBlendAlpha(alpha);

	end
end

--------------------------------------------------PlayShortcut-----------------------------------------

function PlayShortcut_OnLoad()
	this:RegisterEvent("GE_BACKPACK_CHANGE");
	this:RegisterEvent("GE_SHORTCUT_SELECTED");
	this:setUpdateTime(0.1);
	for i=1,MAX_SHORTCUT do
		local ShortcutBtn = getglobal("ToolShortcut"..i);
		local ShortcutIcon = getglobal("ToolShortcut"..i.."Icon")
		if ClientMgr:isMobile() then
			ShortcutBtn:SetPoint("left", "PlayShortcut", "left", (i-1)*80+80, -2);
			ShortcutBtn:SetSize(80,80);
			ShortcutIcon:SetSize(68,68);
		else
			ShortcutBtn:SetPoint("left", "PlayShortcut", "left", (i-1)*57+50, -2);
			ShortcutBtn:SetSize(57,57)
		end
		
		-- ShortcutIcon:SetSize(0.935,0.935)
		local numFont = getglobal("ToolShortcut"..i.."Num");
		local numFontBG = getglobal("ToolShortcut"..i.."TagBkg");
		if ClientMgr:isPC() then
			numFont:Show();
			numFontBG:Show();
		else
			numFont:Hide();
			numFontBG:Hide();
		end
	end

	if ClientMgr:isPC() then
		for j=1,4 do
			local ShortcutDecorate = getglobal("PlayShortcutDecorate"..j);
			ShortcutDecorate:SetSize(65,62)
		end
		getglobal("PlayShortcutDecorate1"):SetPoint("left", "PlayShortcut", "left", 102, -1);
	else
		for j=1,4 do
			local ShortcutDecorate = getglobal("PlayShortcutDecorate"..j);
			ShortcutDecorate:SetSize(93,93);
		end
		getglobal("PlayShortcutDecorate1"):SetPoint("left", "PlayShortcut", "left", 153, -1);
		getglobal("CharacterActionBtn"):SetPoint("left", "PlayShortcut", "left", 5, -8);
	end
	
end

ShortCutNoviceShow 	= false;
ShortCutOffset 		= 0;
function PlayShortcut_OnUpdate()
	if getglobal("PlayShortcut"):IsShown() and ShortCutNoviceShow then
		ShortCutOffset = ShortCutOffset + 25;
		if ShortCutOffset > 100 then
			ShortCutOffset = 100;
			ShortCutNoviceShow = false;
		end
		getglobal("PlayShortcut"):SetPoint("bottom", "PlayMainFrame", "bottom", 0, 100-ShortCutOffset);
	end

	--skill cd
	for i=1, MAX_SHORTCUT do
		local cdBkg = getglobal("ToolShortcut"..i.."CoolingBkg");
		local cdPrecent = getglobal("ToolShortcut"..i.."CoolingPercent");
		
		local grid_index = SHORTCUT_START_INDEX + i - 1;
		local itemId = ClientBackpack:getGridItem(grid_index);
		local cd = CurMainPlayer:getSkillCD(itemId);
		if cd > 0 then
			cdBkg:Show();
			local totaltime = CurMainPlayer:getTotalSkillCD(itemId);
			if totaltime > 0 then
				local pro = cd/totaltime;
				
				local size = 85;
				if ClientMgr:isPC() then
					size = 60;
				end	
					
				if pro > 1.0 then
					pro = 1.0;
				end
				cdBkg:SetSize(size*0.82, size*pro*0.82);
				cdPrecent:SetText(string.format("%.1f",cd));
			end 
		else
			cdBkg:Hide();
			cdPrecent:SetText("");
		end
	end
end

function ShortCutFrame_UpdateOneGrid(grid_index)
	local n = grid_index+1;
	if grid_index >= SHORTCUT_START_INDEX then
		n = n - SHORTCUT_START_INDEX
	end

	local ShortcutBtn = getglobal("ToolShortcut"..n);
	local ShortcutIcon = getglobal("ToolShortcut"..n.."Icon");
	local ShortcutNum = getglobal("ToolShortcut"..n.."Count");
	local ShortDurBkg = getglobal("ToolShortcut"..n.."DurBkg");
	local ShortDur = getglobal("ToolShortcut"..n.."Duration");

	UpdateGridContent(ShortcutIcon, ShortcutNum, ShortDurBkg, ShortDur, grid_index);
	
	local ban = getglobal("ToolShortcut"..n.."Ban");
	CheckItemIsBan(grid_index, ban, ShortcutIcon);
end

function ShortCutFrame_UpdateAllGrids()

	local maxIndex = MAX_SHORTCUT-1;
	for i=0, maxIndex, 1 do
		ShortCutFrame_UpdateOneGrid(SHORTCUT_START_INDEX+i)
	end
end

function ShortCutFrame_Selected(index)
	if getglobal("BackpackFramePackFrame"):IsShown() or getglobal("StorageBoxFrame"):IsShown() then
		return;
	end

	if ShortCut_SelectedIndex >= 0 then
		local selbox = getglobal("ToolShortcut"..(ShortCut_SelectedIndex+1).."Check");
		selbox:Hide()
	end

	ShortCut_SelectedIndex = index;
	if getglobal("PlayMainFrame"):IsShown() and CurWorld ~= nil and CurWorld:getOWID() == NewbieWorldId then
		local taskId = AccountManager:getCurNoviceGuideTask();
		if taskId == 12 or taskId == 13 or taskId == 17 or taskId == 18 then
			SetGridEffectForNoviceGuide();
		end
	end

	local selbox = getglobal("ToolShortcut"..(ShortCut_SelectedIndex+1).."Check");
	selbox:Show();
end

function HideShortCutAllItemBoxTexture()
	for i=1, MAX_SHORTCUT do
		local boxTexture = getglobal("ToolShortcut"..i.."Check");
		boxTexture:Hide();
	end
end

function PlayShortcut_OnEvent()
	local ge = GameEventQue:getCurEvent();
	if arg1 == "GE_BACKPACK_CHANGE" then
		local grid_index = ge.body.backpack.grid_index;
		if grid_index>=SHORTCUT_START_INDEX and grid_index<SHORTCUT_START_INDEX+1000 then
			ShortCutFrame_UpdateOneGrid(grid_index);
			if getglobal("RoleFrame"):IsShown() then
				UpdateRoleFrameShortcutOneGrid(grid_index);
			elseif getglobal("CreateBackpackFrame"):IsShown() then
				UpdateCreateBackpackFrameShortcutOneGrid(grid_index);
			end
		elseif grid_index < 0 then
			ShortCutFrame_UpdateAllGrids();
			if getglobal("RoleFrame"):IsShown() then
				UpdateRoleFrameShortcutAllGrid()
			elseif getglobal("CreateBackpackFrame"):IsShown() then
				UpdateCreateBackpackFrameShortcutAllGrid();
			end
		end
		SetGridEffectForNoviceGuide();
	elseif arg1 == "GE_SHORTCUT_SELECTED" then
		ShortCutFrame_Selected(ge.body.shortcut.selectgrid);
	end
end

function PlayShortcut_OnShow()
	--临时方案
	updateLetters = MAX_SHORTCUT;
	SetGridEffectForNoviceGuide();
end

function HideGridEffectForNoviceGuide()
	for i=1, 6 do
		--[[
		local btnEffect = getglobal("ToolShortcut"..i.."Effect");
		local finger	= getglobal("ToolShortcut"..i.."Finger");				
		if btnEffect:IsShown() then
			btnEffect:Hide();
		end
		if finger:IsShown() then
			finger:Hide();
		end
		]]
	end

	for i=1, BACK_PACK_GRID_MAX do
		if i <= 30 then
			--[[
			local btnEffect = getglobal("BackpackFramePackFrameItem"..i.."Effect");
			local finger	= getglobal("BackpackFramePackFrameItem"..i.."Finger");					
			if btnEffect:IsShown() then
				btnEffect:Hide();
			end
			if finger:IsShown() then
				finger:Hide();
			end
			]]
		end
	end
end

function SetGridEffectForNoviceGuide()
	--[[
	if CurWorld:getOWID() == NewbieWorldId then
		local taskId = AccountManager:getCurNoviceGuideTask()	
		local goalId = 0;
		if taskId > 11 and taskId < 14 then
			goalId = 800;	
		elseif taskId > 16 and taskId < 19 then
			goalId = 12502;
		end

		if goalId > 0 then
			local hasGoalIdItem = false;
			for i=1, 6 do
				local grid_index = i + SHORTCUT_START_INDEX - 1;
				local itemId = ClientBackpack:getGridItem(grid_index);
				local btnEffect = getglobal("ToolShortcut"..i.."Effect");
				local finger	= getglobal("ToolShortcut"..i.."Finger");				
				if itemId == goalId then
					btnEffect:Show();
					btnEffect:SetUVAnimation(100, true);
					if ShortCut_SelectedIndex >= 0 then
						local shortcutId = ClientBackpack:getGridItem(ShortCut_SelectedIndex+SHORTCUT_START_INDEX);
						if shortcutId == goalId then
							finger:Hide();
						else
							finger:Show();
							finger:SetUVAnimation(100, true);
						end
					end
				elseif btnEffect:IsShown() then
					btnEffect:Hide();
					finger:Hide();
				end
			end
			for i=1, BACK_PACK_GRID_MAX do
				if i <= 30 then
					local grid_index = i + BACKPACK_START_INDEX - 1;
					local itemId = ClientBackpack:getGridItem(grid_index);
					local btnEffect = getglobal("BackpackFramePackFrameItem"..i.."Effect");
					local finger	= getglobal("BackpackFramePackFrameItem"..i.."Finger");					
					if itemId == goalId then
						btnEffect:Show();
						btnEffect:SetUVAnimation(100, true);
						if ShortCut_SelectedIndex >= 0 then
							local shortcutId = ClientBackpack:getGridItem(ShortCut_SelectedIndex+SHORTCUT_START_INDEX);
							if shortcutId == goalId then
								finger:Hide();
							else
								finger:Show();
								finger:SetUVAnimation(100, true);
							end
						end
					elseif btnEffect:IsShown() then
						btnEffect:Hide();
						finger:Hide();
					end
				end
			end
		end
	end
	]]
end

function ToolShortcutPlace(grid_index)
	if getglobal("StorageBoxFrame"):IsShown() then
		local itemId = ClientBackpack:getGridItem(grid_index);
		if itemId > 0 then
			CurMainPlayer:storeItem(grid_index, 1);
		end
	end
end

function SetToolShortcutTexture(btnName)
	HideShortCutAllItemBoxTexture()

	if btnName ~= nil then
		local texture = getglobal(btnName.."Check");
		texture:Show();
	end
end

--存档评分界面打开按钮
function ArchiveGradeBtn_OnClick()
	if not getglobal("ArchiveGradeFrame"):IsShown() then
		getglobal("ArchiveGradeFrame"):Show();
	else
		getglobal("ArchiveGradeFrame"):Hide();
	end
end

--成就界面打开按钮
function PlayAchievementBtn_OnClick()
    if LayoutEditMode then LayoutEdit_Select("PlayAchievementBtn") return end

    local AchievementFrame = getglobal("AchievementFrame")
    if not AchievementFrame:IsShown() then
        AchievementFrameType = 1;
        AchievementFrame:Show();
        AchievementFrame:SetPoint("center", "$parent", "center", 50, 0);
    else
        AchievementFrame:Hide();
    end
end

--坐骑信息界面打开按钮
function AccRideCallBtn_OnClick()
    if LayoutEditMode then LayoutEdit_Select("AccRideCallBtn") return end

    if getglobal("AccRideCallFrame"):IsShown() then
        getglobal("AccRideCallFrame"):Hide();
    else
        getglobal("AccRideCallFrame"):Show();
    end
end

--换弹夹按钮
function AccChangeMagazineCallBtn_OnClick()
	if ClientMgr:isMobile() then
        local itemid = CurMainPlayer:getCurToolID()
        if itemid == ITEM_COLORED_GUN or itemid == ITEM_COLORED_EGG or itemid == ITEM_COLORED_EGG_SMALL then
            local curOpId=0;
		    local val, val2=0,0;
		    curOpId, val = CurWorld:getRuleOptionID(33, curOpId, val);
		    curOpId, val2 = CurWorld:getRuleOptionID(12, curOpId, val2);
            if false == (CurWorld:isGameMakerRunMode() == true and val ~= 0 and val2 ~= 0) then
                ShowPaletteFrame()
            end
        else            
		    CurMainPlayer:setReloadMagazine();
        end
	end
end

--指针罗盘
function Compass_OnLoad()
	this:RegisterEvent("GIE_COMPASS_CHANGE");
end

function Compass_OnShow()
	getglobal("CompassCircle1"):Hide()
	getglobal("CompassCircle2"):Hide()
	getglobal("CompassHintLine"):Hide()
end

function Compass_OnEvent()
	if arg1 == "GIE_COMPASS_CHANGE" then
		local ge = GameEventQue:getCurEvent();
		local compassData = ge.body.compass;
		UpdateCompass(compassData);
	end
end
--  -1000表示没有这个点;
local Player_Max_Num = 40;
function UpdateCompass(compassData)
	local angle = 90 - compassData.angle;

	if compassData.rotmode == 0 then
		getglobal("CompassBkg"):SetAngle(angle);
		getglobal("CompassPointer"):SetAngle(0);
	else
		getglobal("CompassPointer"):SetAngle(90-angle);
		getglobal("CompassBkg"):SetAngle(90);
	end

	local CompassBoss = getglobal("CompassBoss")
	if compassData.bossx == -1000 then
		CompassBoss:Hide();
	else
		CompassBoss:Show();
		CompassBoss:SetPoint("center", "CompassBkg", "center", compassData.bossx, compassData.bossy);
	end

	getglobal("CompassBirthplace"):SetPoint("center", "CompassBkg", "center", compassData.spawnx, compassData.spawny);

	local CompassWitheredSpiritBoss = getglobal("CompassWitheredSpiritBoss")
	if compassData.witheredspiritbossx == -1000 then
		CompassWitheredSpiritBoss:Hide();
	else
		CompassWitheredSpiritBoss:Show();
		CompassWitheredSpiritBoss:SetPoint("center", "CompassBkg", "center", compassData.witheredspiritbossx, compassData.witheredspiritbossy);
	end

	getglobal("CompassBirthplace"):SetPoint("center", "CompassBkg", "center", compassData.spawnx, compassData.spawny);

	local CompassDeathplace = getglobal("CompassDeathplace")
	if compassData.deadx == -1000 then
		CompassDeathplace:Hide();
	else
		CompassDeathplace:Show();
		CompassDeathplace:SetPoint("center", "CompassBkg", "center", compassData.deadx, compassData.deady);
	end
	
	local totemnum = WorldMgr:getTotemPointNum();
	for i=1, MAX_TOTEM_NUM do
		local totem = getglobal("CompassTotem"..i);
		local totempos = compassData.totempos[i-1];
		if totempos.px == -1000 then
			totem:Hide();
		else
			totem:Show();
			totem:SetPoint("center", "CompassBkg", "center", totempos.px, totempos.py);
			local size = 22;
			size = size - math.ceil((totemnum - 1) * 1.7);
			if size < 8 then
			   size = 8;
			end
			totem:SetSize(size, size);		
		end
	end

	if ClientCurGame:isInGame() then
		local hour = ClientCurGame:getGameTimeHour();
		local surviveDay = CurMainPlayer:getSurviveDay();
		local CompassDay = getglobal("CompassDay")
		local CompassNight = getglobal("CompassNight")

		if surviveDay % 4 == 0 and (hour >=18 or  hour < 6) then
			getglobal("CompassSpecialNight"):Show();
			CompassNight:Hide();
			CompassDay:Hide();
		else
			getglobal("CompassSpecialNight"):Hide();

			if hour >= 6 and hour < 20 then 
				CompassDay:Show();
				CompassNight:Hide();
			else
				CompassDay:Hide();
				CompassNight:Show();
			end
		end
	end

	if ClientCurGame:isInGame() then
		local playerNum = ClientCurGame:getNumPlayerBriefInfo();
		for i=1, Player_Max_Num do
			local player = getglobal("CompassPlayer"..i);
			player:Hide();
			if i <= playerNum then
				local playerInfo = compassData.playerpos[i-1];
				if playerInfo.px ~= -1000 then
					player:Show();
					player:SetPoint("center", "CompassBkg", "center", playerInfo.px, playerInfo.py);
					local size = 16;
					if playerNum > 5 then
						size = size - math.ceil((playerNum - 5) * 0.3);
					end
					player:SetSize(size, size);
				end
			end
			
		end
	end
end

--打开小地图
function CompassOpenMap_OnClick()
    if LayoutEditMode then LayoutEdit_Select("Compass") return end

    for i=1, #(t_UIName) do
        local frame = getglobal(t_UIName[i]);
        if t_UIName[i] == 'PlayMainFrame' then
            PlayMainFrameUIHide();
        else
            frame:Hide();
        end
    end
    for i=1, #(t_allFrame) do
        local frame = getglobal(t_allFrame[i]);
        if frame:IsShown() then
            frame:Hide();
        end
    end

    getglobal("MItemTipsFrame"):Hide();

    ClientCurGame:enableMinimap(true);
    getglobal("MapFrame"):Show();

    CurMainPlayer:setUIHide(true, true);
end
------------------------------------------------------PlayerInfo-------------------------------------------------------
AutoOpenPlayerInfo = true;
local ApplyPermitsCD = -1;
function InitMultiPlayerInfoFrame()
	ApplyPermitsCD = -1;
	RoomInteractiveData.t_KickInfo = {};
	getglobal("MultiPlayerInfoInfoReceiveApply"):Hide();
	getglobal("MultiPlayerInfoSwitchRedTag"):Hide();
end
--踢人
function PlayerInfoKickPlayerBtn_OnClick()
	local index = this:GetClientUserData(0);
	if IsRoomOwner() and index > 0 then 	--主机才能踢人
		local briefInfo = ClientCurGame:getPlayerBriefInfo(index-1);
		if briefInfo ~= nil then
			MessageBox(5, GetS(446, briefInfo.nickname));
			getglobal("MessageBoxFrame"):SetClientUserData(0, briefInfo.uin);
			getglobal("MessageBoxFrame"):SetClientString( "房间踢人" );
		end
	else
		ShowGameTips(GetS(448), 3);
	end
end

--确认踢人
function ConfirmKickPlayer(uin)
	print("kekeke ConfirmKickPlayer", uin);
	local briefInfo = ClientCurGame:findPlayerInfoByUin(uin);
	if briefInfo then
		AccountManager:sendToClientKickInfo(0, briefInfo.uin);
		table.insert(RoomInteractiveData.t_KickInfo, {uin=briefInfo.uin, name=briefInfo.nickname, time=0.5});
	end
end

function getPlayerInfoUIByUin(uin)
	local num = ClientCurGame:getNumPlayerBriefInfo();
	for i=1, num do
		if i <= RoomInteractiveData.maxPlayerNum-1 then
			local briefInfo = ClientCurGame:getPlayerBriefInfo(i-1);
			if briefInfo and briefInfo.uin == uin then
				return getglobal("MultiPlayerInfoInfoInfoPlayer"..i);
			end
		end
	end

	return nil;
end

--收到申请权限
function OnReceiveApplyPermits(uin)
	if hasbit(PermitsMgr:getPlayerPermits(uin), 1) then	--没权限的时候
		local briefInfo = ClientCurGame:findPlayerInfoByUin(uin);
		if briefInfo then
			ChatDisplayTime = 10.0;
			local sp = AccountManager:getBlueVipIconStr(briefInfo.uin)..briefInfo.nickname;
			AddRoomChat({type="permits_msg", speaker=sp, uin=briefInfo.uin, id=RoomInteractiveData.msgId});

			UpdateRoomChat();

			if not getglobal("MultiPlayerInfoInfo"):IsShown() then
				getglobal("MultiPlayerInfoSwitchRedTag"):Show();
			end

			local player = getPlayerInfoUIByUin(uin);
			getglobal("MultiPlayerInfoInfoReceiveApply"):SetPoint("left", player:GetName(), "right", 11, 0);
			getglobal("MultiPlayerInfoInfoReceiveApply"):Show();
			getglobal("MultiPlayerInfoInfoReceiveApply"):SetClientUserData(0, uin);	--记录下申请权限的uin
		end
	end
end

--拒绝
function MultiPlayerInfoReceiveApplyRefuseBtn_OnClick()
	getglobal("MultiPlayerInfoInfoReceiveApply"):Hide();
	local uin = getglobal("MultiPlayerInfoInfoReceiveApply"):GetClientUserData(0);
	if uin > 1 then
		local permits = setbit(PermitsMgr:getPlayerPermits(uin), bit(1));
		PermitsMgr:setPlayerPermits(uin, permits);
		PermitsMgr:sendPermitMsg(uin);

		ClientCurGame:replyApplyPermits(uin, 0);
	end
end

--同意
function MultiPlayerInfoReceiveApplyAgreeBtn_OnClick()
	getglobal("MultiPlayerInfoInfoReceiveApply"):Hide();
	local uin = getglobal("MultiPlayerInfoInfoReceiveApply"):GetClientUserData(0);
	if uin > 1 then
		local permits = clearbit(PermitsMgr:getPlayerPermits(uin), bit(1));
		PermitsMgr:setPlayerPermits(uin, permits);
		PermitsMgr:sendPermitMsg(uin);

		ClientCurGame:replyApplyPermits(uin, 1);
	end
end

--申请权限
function MultiPlayerInfoApplyPermitsBtn_OnClick()
	if AccountManager:getMultiPlayer() == 2 and ClientCurGame:isInGame() then --客机才能申请
		if ApplyPermitsCD > 0 then
			ShowGameTips(GetS(4982), 3);
		else
			ApplyPermitsCD = 10;
			local uin = AccountManager:getUin();
			ClientCurGame:applyPermits(uin);
			ShowGameTips(GetS(1187), 3);
			getglobal("RoomUIFrameCenterFuncFrame"):Hide();
		end
	end
end

function OnRespApplyPermits(ret)
	if ret == 0 then
		ShowGameTips(GetS(4984), 3);
	elseif ret == 1 then
		ShowGameTips(GetS(4983), 3);
	end

	if not IsRoomOwner() and hasbit(PermitsMgr:getPlayerPermits(AccountManager:getUin()), 1) then
		getglobal("MultiPlayerInfoInfoApplyPermits"):Show();
	else
		getglobal("MultiPlayerInfoInfoApplyPermits"):Hide();
	end
	ApplyPermitsCD = -1;
end

function OnChangePermits()
	UpdateApplyPermitsFrame();
end

function UpdateApplyPermitsFrame()
	if not IsRoomOwner() and hasbit(PermitsMgr:getPlayerPermits(AccountManager:getUin()), 1) then
		getglobal("MultiPlayerInfoInfoApplyPermits"):Show();
	else
		getglobal("MultiPlayerInfoInfoApplyPermits"):Hide();
	end
end

function MultiPlayerInfoInfo_OnShow()
	UpdateApplyPermitsFrame()
end

function MultiPlayerInfoSwitch_OnClick()
	local MultiPlayerInfoSwitchOn = getglobal("MultiPlayerInfoSwitchOn")
	local MultiPlayerInfoSwitchOff = getglobal("MultiPlayerInfoSwitchOff")

	getglobal("MultiPlayerInfoSwitchRedTag"):Hide();

	if MultiPlayerInfoSwitchOn:IsShown() then
		MultiPlayerInfoSwitchOn:Hide();
		MultiPlayerInfoSwitchOff:Show();
	else
		MultiPlayerInfoSwitchOn:Show();
		MultiPlayerInfoSwitchOff:Hide();
	end
	SetPlayerInfoState();
end

function SetPlayerInfoState()
	local MultiPlayerInfoInfo = getglobal("MultiPlayerInfoInfo")
	if getglobal("MultiPlayerInfoSwitchOn"):IsShown() then
		MultiPlayerInfoInfo:Hide();
	else
		MultiPlayerInfoInfo:Show();
	end
end

function MultiPlayerInfo_OnLoad()
	this:setUpdateTime(0.1);
end

function MultiPlayerInfo_OnEvent()

end

function MultiPlayerInfo_OnUpdate()
	if not ClientCurGame:isInGame() then return end

	local num = ClientCurGame:getNumPlayerBriefInfo()

	local MultiPlayerInfoInfo = getglobal("MultiPlayerInfoInfo")
	if AutoOpenPlayerInfo and num > 0 then
		AutoOpenPlayerInfo = false;
		if not MultiPlayerInfoInfo:IsShown() then
			getglobal("MultiPlayerInfoSwitchOn"):Hide();
			getglobal("MultiPlayerInfoSwitchOff"):Show();
			SetPlayerInfoState();
		end
	end
	if MultiPlayerInfoInfo:IsShown() and ClientCurGame:isInGame() then
		local num = ClientCurGame:getNumPlayerBriefInfo();
		for i=1, 40 do
			local player = getglobal("MultiPlayerInfoInfoInfoPlayer"..i);
			if i <= num then
				player:Show();
				local briefInfo = ClientCurGame:getPlayerBriefInfo(i-1);
				if briefInfo ~= nil then
					local name 			= getglobal(player:GetName().."PlayerName");
					local hp 			= getglobal(player:GetName().."Hp");
					local hpBkg 		= getglobal(player:GetName().."HpBkg");
					local kick			= getglobal(player:GetName().."KickPlayerBtn");
					local speakerIcon	= getglobal(player:GetName().."SpeakerIcon");
					
					name:SetText(briefInfo.nickname);

					local ratio = briefInfo.hp/MainPlayerAttrib:getMaxHP();
					if ratio > 1 then ratio = 1 end
					if CurWorld:isGodMode() then
						hp:Hide();
						hpBkg:Hide();					
					else
						hpBkg:Show();
						hp:SetSize(ratio*196, 3);
						if briefInfo.hp >= 15 then
							hp:SetColor(0, 255, 0);
						elseif briefInfo.hp >= 8 then
							hp:SetColor(255, 255, 0);
						else
							hp:SetColor(255, 0, 0);
						end

						if briefInfo.hp <= 0 then
							hp:Hide();
						else
							hp:Show();
						end				
					end

					if IsRoomOwner() then 	--主机才显示踢人按钮
						kick:Show();
						kick:SetClientUserData(0, i);
					else
						kick:Hide();
						kick:SetClientUserData(0, 0);
					end

					local uiVipIcon1 = getglobal(player:GetName().."VipIcon1");
					local uiVipIcon2 = getglobal(player:GetName().."VipIcon2");
					local vipDisp = UpdateVipIcons(briefInfo.vipinfo, uiVipIcon1, uiVipIcon2);
					name:SetPoint("left", player:GetName(), "left", 27+vipDisp.nextUiOffsetX, 0);

					if briefInfo.GVspeakerswitch == 0 then
						speakerIcon:Hide()
					else
						speakerIcon:Show();
					end
				end
			else
				player:Hide();
			end
		end
	end
	
	local height = 255;
	if num > 5 then
		height = 255 + 51 * (num - 5);
	end
	getglobal("MultiPlayerInfoInfoInfoPlane"):SetSize(198, height);

	--踢人
	local t_RemoveIdx = {};
	for i=1, #(RoomInteractiveData.t_KickInfo) do
		if RoomInteractiveData.t_KickInfo[i].time < 0 then
			AccountManager:requestRoomKickPlayer(RoomInteractiveData.t_KickInfo[i].uin);
			local text = GetS(500, RoomInteractiveData.t_KickInfo[i].name);
			ShowGameTips(text, 3);			
			text = GetS(700, RoomInteractiveData.t_KickInfo[i].name);
			ClientCurGame:sendChat(text, 1);
			table.remove(RoomInteractiveData.t_KickInfo, i);
		else
			RoomInteractiveData.t_KickInfo[i].time = RoomInteractiveData.t_KickInfo[i].time - arg1;
		end
	end
end

function MultiPlayerInfo_OnShow()

	getglobal("MultiPlayerInfoSwitchOn"):Show();
	getglobal("MultiPlayerInfoSwitchOff"):Hide();
	SetPlayerInfoState();
end

local GVoiceGuideTime = 10;	--10s
function GVoiceGuide_OnUpdate()
	GVoiceGuideTime = GVoiceGuideTime - arg1;
	if GVoiceGuideTime < 0 then
		getglobal("GVoiceGuide"):Hide();
		AccountManager:setNoviceGuideState("gvoiceguide", true);
	end
end

function MultiChatBtn_OnClick()
    if LayoutEditMode then LayoutEdit_Select("MultiChatBtn") return end

    AccelKey_Chat();
end

function GVoiceJoinRoomBtn_OnClick()
	if LayoutEditMode then
		LayoutEdit_Select("GVoiceJoinRoomBtn")
		return
	end
	if GVoiceMgr:setMode(0) == 0 then
		local rst = GVoiceMgr:joinTeamRoom();
		if rst ~= 0 then
			ShowGameTips( GetS(3675, rst) );
		end
	else
		ShowGameTips( GetS(3675, -1) );
	end

	statisticsGameEvent(801);
end

function MicSwitchBtn_OnClick()
	if LayoutEditMode then
		LayoutEdit_Select("MicSwitchBtn")
		return
	end

	GVoiceMicSwitch();
end

function UpdateMicSwitchBtnTexture()
	local normal = getglobal("MicSwitchBtnNormal");
	local pushedBG = getglobal("MicSwitchBtnPushedBG");

	if ClientMgr:getGameData("micswitch") == 0 then
		normal:SetTexUV("speak_off");
		pushedBG:SetTexUV("speak_off");
	else
		normal:SetTexUV("speak_on");
		pushedBG:SetTexUV("speak_on");
	end
end

function SpeakerSwitchBtn_OnClick()
	GVoiceSpeakerSwitch();
end

function UpdateSpeakerSwitchBtnTexture()
	local normal = getglobal("SpeakerSwitchBtnNormal");
	local pushedBG = getglobal("SpeakerSwitchBtnPushedBG");

	if ClientMgr:getGameData("speakerswitch") == 0 then
		normal:SetTexUV("play_off");
		pushedBG:SetTexUV("play_off");
	else
		normal:SetTexUV("play_on");
		pushedBG:SetTexUV("play_on");
	end
end

function GVoiceMicSwitch(isOpen)
	if ClientMgr:getGameData("micswitch") == 0 then	--打开
		local rst = GVoiceMgr:openMic();
		if rst == 0 then
			ShowGameTips(GetS(3789, rst), 3);
			ClientMgr:setGameData("micswitch", 1);
			SetVoiceTipsInfo("speakicon_on");
		else
			ShowGameTips(GetS(3785, rst), 3);
		end
	else
		local rst = GVoiceMgr:closeMic();
		if rst == 0 then
			ShowGameTips(GetS(3790, rst), 3);
			ClientMgr:setGameData("micswitch", 0);	
			SetVoiceTipsInfo("speakicon_off");
		else
			ShowGameTips(GetS(3786, rst), 3);
		end
	end

	UpdateMicSwitchBtnTexture();
end

function GVoiceSpeakerSwitch(isOpen)
	local normal = getglobal("SpeakerSwitchBtnNormal");
	local pushedBG = getglobal("SpeakerSwitchBtnPushedBG");

	if ClientMgr:getGameData("speakerswitch") == 0 then	--打开
		local rst = GVoiceMgr:openSpeaker();
		if rst == 0 then
			ShowGameTips(GetS(3791, rst), 3);
			ClientMgr:setGameData("speakerswitch", 1);
			SetVoiceTipsInfo("playicon_on");
		else
			ShowGameTips(GetS(3787, rst), 3);
			return;
		end
	else
		local rst = GVoiceMgr:closeSpeaker();
		if rst == 0 then
			ShowGameTips(GetS(3792, rst), 3);
			ClientMgr:setGameData("speakerswitch", 0);
			SetVoiceTipsInfo("playicon_off");
		else
			ShowGameTips(GetS(3788, rst), 3);
			return;
		end
	end

	UpdateSpeakerSwitchBtnTexture();
	GVoiceMgr:sendToHostVoice(ClientMgr:getGameData("speakerswitch"));
end

function SetVoiceTipsInfo(uvName)
	getglobal("VoiceTipsFrameIcon"):SetTexUV(uvName);
	getglobal("VoiceTipsFrameIcon"):SetBlendAlpha(1.0);
	if not getglobal("VoiceTipsFrame"):IsShown() then
		getglobal("VoiceTipsFrame"):Show();
	end
end

function VoiceTipsFrame_OnLoad()
	this:setUpdateTime(0.05);
end

function VoiceTipsFrame_OnUpdate()
	local alpha = getglobal("VoiceTipsFrameIcon"):GetBlendAlpha() - 0.1;
	if alpha < 0 then 
		alpha = 0;
		getglobal("VoiceTipsFrame"):Hide();
	end

	getglobal("VoiceTipsFrameIcon"):SetBlendAlpha(alpha);
end

function ReceiveVoiceBtn_OnClick()
	--[[
	local state = not ClientMgr:getVoiceMute(false);
	SetVoiceState(state, "ReceiveVoiceBtn");
	ClientMgr:setVoiceMute(false, state);
	]]
end

function ReceiveVoiceBtn_OnMouseDown()
	YvMgr:recordStart("", "");
end

function ReceiveVoiceBtn_OnMouseUp()
	YvMgr:stopRecord();
end

function SetVoiceState(isMute, btnName)
	if isMute then
		if btnName == "MicSwitchBtn" then
		--	getglobal("MicSwitchBtnNormal"):SetTexUV(323, 339, 47, 46);
		--	getglobal("MicSwitchBtnPushedBG"):SetTexUV(323, 339, 47, 46);
		else
			getglobal("ReceiveVoiceBtnNormal"):SetTexUV(274, 388, 47, 46);
			getglobal("ReceiveVoiceBtnPushedBG"):SetTexUV(274, 388, 47, 46);
		end
	else
		if btnName == "MicSwitchBtn" then
		--	getglobal("MicSwitchBtnNormal"):SetTexUV(363, 285, 47, 46);
		--	getglobal("MicSwitchBtnPushedBG"):SetTexUV(363, 285, 47, 46);
		else
			getglobal("ReceiveVoiceBtnNormal"):SetTexUV(363, 234, 47, 46);
			getglobal("ReceiveVoiceBtnPushedBG"):SetTexUV(363, 234, 47, 46);
		end
	end
end

--战场信息面板
function BattleBtn_OnLoad()
	this:RegisterEvent("GE_CUSTOMGAME_STAGE");
end

function BattleBtn_OnEvent()
	if arg1 == "GE_CUSTOMGAME_STAGE" then
		if getglobal("BattleBtn"):IsShown() then			
			local ge = GameEventQue:getCurEvent();
			local stage = ge.body.cgstage.stage;
			local gametime = ge.body.cgstage.gametime;
			
			if stage == 3 or stage == 4 then
				if stage == 4 then
					getglobal("BattleBtnTime"):SetText(GetS(3191));
				end
								
				--击杀数量
				local teamNum = ClientCurGame:getNumTeam();
				if teamNum == 0 then	--无队伍
					local score = ClientCurGame:getTeamScore(0);
					getglobal("BattleBtnScore1"):SetText(score);
					getglobal("BattleBtnScore1"):SetTextColor(255, 249, 235);
				else
					for i=1, teamNum do
						local scoreFont = getglobal("BattleBtnScore"..i);
						local score = ClientCurGame:getTeamScore(i);
				
						scoreFont:SetText(score);
						if i == 1 then
							scoreFont:SetTextColor(237, 73, 22);
						end
					end
				end
				
				if stage == 4 and gametime ~= 0 then return end	
				if stage ~= 4 then
					local s = CurWorld:getCustonGameTime();
					local timeText = "";
					if s == 0 then
						timeText = GetS(680);
					else
						s = s - math.floor(ge.body.cgstage.gametime/20);
						local min = math.floor(s/60);
						s = s - min*60;
						timeText = min.."m"..s.."s";
					end
					
					getglobal("BattleBtnTime"):SetText(timeText);
				end
			else
				getglobal("BattleBtnTime"):SetText(GetS(741));
				local teamNum = ClientCurGame:getNumTeam();
				if teamNum == 0 then	--无队伍
					local score = ClientCurGame:getTeamScore(0);
					getglobal("BattleBtnScore1"):SetText(score);
					getglobal("BattleBtnScore1"):SetTextColor(255, 249, 235);
				else
					for i=1, teamNum do
						local scoreFont = getglobal("BattleBtnScore"..i);
						local score = ClientCurGame:getTeamScore(i);			
						scoreFont:SetText(score);

						if i == 1 then
							scoreFont:SetTextColor(237, 73, 22);
						end
					end
				end
			end
		end
	end
end

function BattleBtn_OnShow()
	getglobal("BattleBtn"):SetFrameStrataInt(2);
	getglobal("BattleBtn"):SetFrameLevel(3000);
	getglobal("BattleBtnTime"):Show();

	for i=1, Team_Max_Num do
		local scoreFont = getglobal("BattleBtnScore"..i);			
		scoreFont:SetText("0");
	end
	local type = ClientCurGame:getRuleOptionVal(22);	--时间结束的胜负
	if type == 0 then
		getglobal("BattleBtnTime"):SetTextColor(255, 255, 255);
	elseif type == 1 then
		getglobal("BattleBtnTime"):SetTextColor(0, 255, 0);
	elseif type == 2 then
		getglobal("BattleBtnTime"):SetTextColor(255, 0, 0);
	end
	getglobal("BattleBtnTime"):SetText("0");
end

function BattleBtn_OnClick()
	if getglobal("BattleFrame"):IsShown() then
		getglobal("BattleFrame"):Hide();
	else
		getglobal("BattleFrame"):Show();
	end

	if getglobal("BattleEndFrameScoreboardBtnUvA"):IsShown() then
		getglobal("BattleEndFrameScoreboardBtnUvA"):Hide();
	end
end

------------------------------------BattlePrepareFrame----------------------------------------------------------------
function BattlePrepareFrameStartGame_OnClick()
	ClientCurGame:hostStartGame();
end

function BattlePrepareFrame_OnLoad()
	this:setUpdateTime(0.1);
end

function BattlePrepareFrame_OnUpdate()
	if BattleCoundBlinkingTime > 0 then
		 if getglobal("BattlePrepareFrameTips"):IsShown() then
		 	getglobal("BattlePrepareFrameTips"):Hide();
		 else
		 	getglobal("BattlePrepareFrameTips"):Show();
		 end

		 BattleCoundBlinkingTime = BattleCoundBlinkingTime-1;
	end
end

function BattlePrepareFrame_OnShow()
	InitBattlePrepareFrame();
end

function InitBattlePrepareFrame()
	local num = ClientCurGame:getRuleOptionVal(11); -- 开启人数
	getglobal("BattlePrepareFrameStartMinimum"):SetText(GetS(1339, num));	
	getglobal("BattlePrepareFrameTips"):SetText(GetS(1343));
	getglobal("BattlePrepareFrameStartGame"):Hide();
	OnChangeNumOfPlayers();
end

function GetCurRoomPlayerNum()
	local myBriefInfo = ClientCurGame:getPlayerBriefInfo(-1);	--自己
	local num = myBriefInfo.teamid == 999 and 0 or 1; --裁判不算玩家人数

	local playernum = ClientCurGame:getNumPlayerBriefInfo();
	for i = 1, playernum do
		local BriefInfo = ClientCurGame:getPlayerBriefInfo(i-1);
		if BriefInfo ~= nil and BriefInfo.teamid ~= 999 then	
			num = num + 1;
		end	
	end

	return num;
end

function OnChangeNumOfPlayers()
	if getglobal("BattlePrepareFrame"):IsShown() then
		local num = GetCurRoomPlayerNum();	--房间现有人数
		getglobal("BattlePrepareFramePlayersNum"):SetText(GetS(1340, num, ClientCurGame:getMaxPlayerNum()));

		if ClientCurGame:getGameStage() > 1 or ClientCurGame:getRuleOptionVal(10) ~= 0 then return end 	--非准备阶段或不是房主开启房间

		if num >= ClientCurGame:getRuleOptionVal(11) then	--人满了
			if IsRoomOwner() then
				if not getglobal("BattlePrepareFrameStartGame"):IsShown() then
					getglobal("BattlePrepareFrameTips"):SetText("");
					getglobal("BattlePrepareFrameStartGame"):Show();

					NeedOpenMakerRunGame = true;
					getglobal("OpenGame"):Show();
				end
			else
				getglobal("BattlePrepareFrameTips"):SetText(GetS(1341));
			end
		elseif num < ClientCurGame:getRuleOptionVal(11) then 	--人数不足
			if IsRoomOwner() then
				if getglobal("BattlePrepareFrameStartGame"):IsShown() then
					getglobal("BattlePrepareFrameTips"):SetText(GetS(1343));
					getglobal("BattlePrepareFrameStartGame"):Hide();

					NeedOpenMakerRunGame = false;
					getglobal("OpenGame"):Hide();
				end
			else
				getglobal("BattlePrepareFrameTips"):SetText(GetS(1343));
			end
		end
	end
end

function OnChangeGameStage(stage)
	print("kekeke OnChangeGameStage", stage);
	if stage == 3 then --游戏开启阶段
		getglobal("BattlePrepareFrame"):Hide();

		threadpool:work(function ()
			local tryTime = 10;
			while not ClientCurGame.getRuleOptionVal and tryTime > 0 do
				threadpool:wait(1);
				tryTime = tryTime - 1;
			end

			if IsShowBattleBtn() then
				getglobal("BattleBtn"):Show();
				SetBattleBtn(ClientCurGame:getNumTeam());
			end
		end)
		
	end
end
-----------------------------------------------------------------------------------------------------------------------

function PlayerBuff_OnLoad()
	this:setUpdateTime(0.05);
	for i=1, 5 do
		local buffBtn = getglobal("PlayerBuff"..i);
		buffBtn:SetPoint("topleft", "PlayerBuff", "PlayerBuff", (i-1)*50, 0);
	end
end

function PlayerBuff_OnUpdate()
	if MainPlayerAttrib == nil then return end 
	local num = MainPlayerAttrib:getBuffNum();
	if num < 1 then
		for i=1, 5 do
			local buffBtn = getglobal("PlayerBuff"..i);
			if buffBtn:IsShown() then
				buffBtn:Hide();
			end
		end
		if getglobal("PlayerBuffMore"):IsShown() then
			getglobal("PlayerBuffMore"):Hide();
		end

		if getglobal("BuffFrame"):IsShown() then
			getglobal("BuffFrame"):Hide();
		end

	--	getglobal("PlayerFoodLevelBar"):ShowSpecialIcon(false);
		StarveBuffChange(false);
	 	return;
	end

	local t_buff = {};
	local t_buffScript = {};
	for i=1, num do
		local info = MainPlayerAttrib:getBuffInfo(i-1);
		local time = math.ceil( info.ticks*0.05 );
		table.insert(t_buff, {iconName=info.def.IconName, remaintime=time})
		
		if info.def.ScriptName ~= nil and info.def.ScriptName ~= "" then
			table.insert(t_buffScript, info.def.ScriptName);
		end
	end

	for i=1, 5 do
		local buffBtn = getglobal("PlayerBuff"..i);
		if i<=#(t_buff) then
			if t_buff[i].iconName ~= '' then
				buffBtn:Show();
				local icon = getglobal("PlayerBuff"..i.."Icon");
				local time  = getglobal("PlayerBuff"..i.."RemainTime");
		
				icon:SetTexture("ui/bufficons/"..t_buff[i].iconName..".png");
				local timetext = t_buff[i].remaintime.."s";
				if t_buff[i].remaintime > 60 then 
					if t_buff[i].remaintime >= 9999 then
						timetext = GetS(1350);
					else
						timetext = math.floor(t_buff[i].remaintime/60).."m";
					end
				end
				time:SetText(timetext);
			else
				buffBtn:Hide();
			end
		else
			buffBtn:Hide();
		end
	end

	if #(t_buff) > 5 then
		getglobal("PlayerBuffMore"):Show();
	else
		getglobal("PlayerBuffMore"):Hide();
	end

	local hasStarveBuff = false;
	for i=1, #(t_buffScript) do
		if string.find(t_buffScript[i], "StarveBuff") then
			hasStarveBuff = true;
		end
	end
	--[[
	if hasStarveBuff then
		getglobal("PlayerFoodLevelBar"):ShowSpecialIcon(true);
	else
		getglobal("PlayerFoodLevelBar"):ShowSpecialIcon(false);
	end
	]]
	StarveBuffChange(hasStarveBuff);
end

function StarveBuffChange(hasStarveBuff)
	local hpWidth = getglobal("PlayerHPBarHp"):GetWidth();
	local foodWidth = getglobal("PlayerFoodLevelBarFood"):GetWidth();

	if hasStarveBuff then
		getglobal("PlayerHPBarIcon"):SetTexUV("czjm_xuetiaoicon03");
		getglobal("PlayerHPBarHp"):SetTexUV("czjm_xuetiao02");

		getglobal("PlayerFoodLevelBarIcon"):SetTexUV("czjm_xuetiaoicon04");
		getglobal("PlayerFoodLevelBarFood"):SetTexUV("czjm_xuetiao02");
	else
		getglobal("PlayerHPBarIcon"):SetTexUV("czjm_xuetiaoicon01");
		getglobal("PlayerHPBarHp"):SetTexUV("czjm_xuetiao01");

		getglobal("PlayerFoodLevelBarIcon"):SetTexUV("czjm_xuetiaoicon02");
		getglobal("PlayerFoodLevelBarFood"):SetTexUV("czjm_xuetiao03");
	end
	getglobal("PlayerHPBarHp"):ChangeTexUVWidth(hpWidth);
	getglobal("PlayerFoodLevelBarFood"):ChangeTexUVWidth(foodWidth);
end

function PlayerBuff_OnClick()
	local BuffFrame = getglobal("BuffFrame")
	if BuffFrame:IsShown() then
		BuffFrame:Hide();
	else
		BuffFrame:Show();
	end
end

local CurPlayerHp = 0;
local OffsetPlayerHP = 0;
local LossPlayerHp = -1;
function PlayHPBar_OnLoad()
	this:RegisterEvent("GE_PLAYERATTR_CHANGE");
	this:setUpdateTime(0.05);
end

function PlayHPBar_OnUpdate()
	if LossPlayerHp >= 0 then
		LossPlayerHp = LossPlayerHp - OffsetPlayerHP;
		local width = math.ceil(LossPlayerHp/MainPlayerAttrib:getMaxHP()*268);
		if width < 0 then width = 0 end
		
		getglobal("PlayerHPBarLossHp"):SetWidth(width);
		getglobal("PlayerHPBarLossHp"):ChangeTexUVWidth(width);

		if LossPlayerHp <= CurPlayerHp then
			LossPlayerHp = -1;
			local CurWidth = getglobal("PlayerHPBarHp"):GetWidth();
			getglobal("PlayerHPBarLossHp"):SetWidth(CurWidth);
			getglobal("PlayerHPBarLossHp"):ChangeTexUVWidth(width);
			getglobal("PlayerHPBarCursor"):Hide();
		end
	end
end

function PlayHPBar_OnEvent()
	if arg1 == "GE_PLAYERATTR_CHANGE" then
		local hp = math.ceil(MainPlayerAttrib:getHP());	
		if hp < 0 then hp = 0 end

		if CurPlayerHp ~= hp then
			local curHp = CurPlayerHp;
			CurPlayerHp = hp;
			
			local width = math.ceil(hp/MainPlayerAttrib:getMaxHP()*268);
			if width < 0 then width = 0 end
			getglobal("PlayerHPBarHp"):SetWidth(width);
			getglobal("PlayerHPBarHp"):ChangeTexUVWidth(width);
			getglobal("PlayerHPBarFont"):SetText(hp.."/"..MainPlayerAttrib:getMaxHP());
			if curHp > hp then
				if LossPlayerHp < 0 then
					LossPlayerHp = curHp;
				end
				OffsetPlayerHP = (LossPlayerHp - hp)/10;
				getglobal("PlayerHPBarCursor"):Show();
			else
				LossPlayerHp = -1;
				getglobal("PlayerHPBarCursor"):Hide();
				getglobal("PlayerHPBarLossHp"):SetWidth(width);
				getglobal("PlayerHPBarLossHp"):ChangeTexUVWidth(width);
			end

			local lifeNum = CurMainPlayer:getLeftLifeNum();
			if lifeNum >= 0 then
				getglobal("PlayerHPBarLifeNum"):SetText(CurMainPlayer:getLeftLifeNum());
			else
				getglobal("PlayerHPBarLifeNum"):SetText("");
			end
		end
	end
end

local CurRideHp = 0;
local OffsetRideHP = 0;
local LossRideHp = -1;
function RideHpFrame_OnLoad()
	this:RegisterEvent("GE_PLAYERATTR_CHANGE");
	this:setUpdateTime(0.05);
end

function RideHpFrame_OnUpdate()
	if LossRideHp >= 0 then
		ride = CurMainPlayer:getRidingHorse();
		if ride == nil then return end

		local maxhp = ride:getMobAttrib():getMaxHP();
		LossRideHp = LossRideHp - OffsetRideHP;
		local width = math.ceil(LossRideHp/ride:getMobAttrib():getMaxHP()*268);
		if width < 0 then width = 0 end
		
		getglobal("RideHpFrameLossHp"):SetWidth(width);
		getglobal("RideHpFrameLossHp"):ChangeTexUVWidth(width);

		if LossRideHp <= CurRideHp then
			LossRideHp = -1;
			local CurWidth = getglobal("RideHpFrameHp"):GetWidth();
			getglobal("RideHpFrameLossHp"):SetWidth(CurWidth);
			getglobal("RideHpFrameLossHp"):ChangeTexUVWidth(width);
			getglobal("RideHpFrameCursor"):Hide();
		end
	end
end

function RideHpFrame_OnEvent()
	if arg1 == "GE_PLAYERATTR_CHANGE" then
		ride = CurMainPlayer:getRidingHorse();

		if ride ~= nil then
			local hp = math.ceil(ride:getMobAttrib():getHP());
			if hp < 0 then hp = 0 end

			if CurRideHp ~= hp then
				local curHp = CurRideHp;
				CurRideHp = hp;
			
				local maxhp = ride:getMobAttrib():getMaxHP();	
				local width = math.ceil(hp/maxhp*268);
				if width < 0 then width = 0 end
				getglobal("RideHpFrameHp"):SetWidth(width);
				getglobal("RideHpFrameHp"):ChangeTexUVWidth(width);
				getglobal("RideHpFrameFont"):SetText(hp.."/"..maxhp);

				if curHp > hp then
					if LossRideHp < 0 then
						LossRideHp = curHp;
					end
					OffsetRideHP = (LossRideHp - hp)/10;
					getglobal("RideHpFrameCursor"):Show();
				else
					LossRideHp = -1;
					getglobal("RideHpFrameCursor"):Hide();
					getglobal("RideHpFrameLossHp"):SetWidth(width);
					getglobal("RideHpFrameLossHp"):ChangeTexUVWidth(width);
				end
			end
		end
	end
end

function RideChargeFrame_OnLoad()
	this:RegisterEvent("GE_PLAYERATTR_CHANGE");

	for i=1, 5 do
		local line = getglobal("RideChargeFrameLine"..i);
		if ClientMgr:isPC() then
			line:SetSize(4, 14);
			line:SetPoint("lefe", "RideChargeFrameBkg", "left", 37+(i-1)*27, -9);
		else
			line:SetSize(4, 19);
			line:SetPoint("lefe", "RideChargeFrameBkg", "left", 48+(i-1)*43, -10);
		end

		local line = getglobal("BallChargeFrameLine"..i);
		if ClientMgr:isPC() then
			line:SetSize(4, 14);
			line:SetPoint("lefe", "BallChargeFrameBkg", "left", 37+(i-1)*27, -8);
		else
			line:SetSize(4, 19);
			line:SetPoint("lefe", "BallChargeFrameBkg", "left", 48+(i-1)*43, -10);
		end
	end
end

function RideChargeFrame_OnEvent()

	local width = 163;
	local height = 14;
	if ClientMgr:isMobile() then
		width = 257;
		height = 17;
	end


	if arg1 == "GE_PLAYERATTR_CHANGE" then
		ride = CurMainPlayer:getRidingHorse();
		if ride ~= nil then
			local curCharge = ride:getCurCharge();
			local maxCharge = ride:getMaxCharge();
			local ratio = curCharge/maxCharge;
			if curCharge > 0 and not getglobal("CharacterActionFrame"):IsShown() then
				getglobal("RideChargeFrame"):Show();
			else
				getglobal("RideChargeFrame"):Hide();
			end
			getglobal("RideChargeFrameCharge"):ChangeTexUVWidth(ratio*257);
			getglobal("RideChargeFrameCharge"):SetSize(ratio*width, height);
		else
			if getglobal("RideChargeFrame"):IsShown() then
				getglobal("RideChargeFrame"):Hide();
			end
		end
	end
end

function OnBallChargeChange(charge)
	local width = 168;
	local height = 14;
	if ClientMgr:isMobile() then
		width = 257;
		height = 17;
	end

	local ratio = charge/100;
	charge = charge == 0 and 1 or charge;
	if charge > 0 and not getglobal("CharacterActionFrame"):IsShown() then
		getglobal("BallChargeFrame"):Show();
		getglobal("BallChargeFrameCharge"):ChangeTexUVWidth(ratio*257);
		getglobal("BallChargeFrameCharge"):SetSize(ratio*width, height);
	else
		getglobal("BallChargeFrame"):Hide();
	end

	
end

--LLDO:是否在毒气区
function IsInsideStarDuqi()
	if MainPlayerAttrib == nil then return end 
	local bRet = true;
	local num = MainPlayerAttrib:getBuffNum();
	Log("IsInsideStarDuqi, num = " .. num);

	for i = 1, num do
		local info = MainPlayerAttrib:getBuffInfo(i-1);
		Log("IsInsideStarDuqi, id = " .. info.buffid);

		if info and info.buffid and (info.buffid == 65 or info.buffid == 66) then
			--氧气区buff
			Log("IsInsideStarDuqi: 1111");
			bRet = false;
			break;
		end
	end

	if true == bRet then
		if CurMainPlayer:isInsideNoOxygenBlock() then
			--在毒气区
			Log("IsInsideStarDuqi: 2222");
			bRet = true;
		else
			bRet = false;
		end
	end

	return bRet;
end

function PlayOxygenBar_OnLoad()
	this:RegisterEvent("GE_PLAYERATTR_CHANGE")
	this:RegisterEvent("GE_SHOW_OXYGEN")
end

local forceInWater = false;
local showDuqiIcon = false;
function PlayOxygenBar_OnEvent()
	local PlayerOxygenBar = getglobal("PlayerOxygenBar");
	local PlayerDuqiBar = getglobal("PlayerDuqiBar");
	local duqizhao = getglobal("StarDuqiZhao");

	if arg1 == "GE_PLAYERATTR_CHANGE" then
		Log("MainPlayerAttrib:getOxygen = " .. MainPlayerAttrib:getOxygen());
		PlayerOxygenBar:SetCurValue(MainPlayerAttrib:getOxygen()/10, false);

		--毒气泡
		local value = 10 - MainPlayerAttrib:getOxygen();
		if showDuqiIcon then
			showDuqiIcon = false;
			value = 0;
		end
		PlayerDuqiBar:SetCurValue(value / 10, false);
	elseif arg1 == "GE_SHOW_OXYGEN" then
		local ge = GameEventQue:getCurEvent()
		if ge.body.oxygen.show and not CurWorld:isGodMode()then
			PlayerOxygenBar:Show();
			PlayerOxygenBar:SetClientUserData(0, 1);

			--LLDO:毒气泡
			if IsInsideStarDuqi() then
				showDuqiIcon = true;
				PlayerDuqiBar:Show();
				PlayerDuqiBar:SetClientUserData(0, 1);
				duqizhao:Show();
			else
				if duqizhao:IsShown() then
					duqizhao:Hide();
				end
			end
		else
			PlayerOxygenBar:Hide();
			PlayerOxygenBar:SetClientUserData(0, 0);

			--毒气泡
			PlayerDuqiBar:Hide();
			PlayerDuqiBar:SetClientUserData(0, 0);
			duqizhao:Hide();
		end

		UpdateGuideSwim(ge.body.oxygen.show);
	end
end

function UpdateGuideSwim(inWater)
	local num = ClientMgr:getGameData("guideswim");
	if num < 3 then
		if ClientMgr:isPC() then
			getglobal("PlayerOxygenBarTips"):SetText(GetS(3560));
		else
			getglobal("PlayerOxygenBarTips"):SetText(GetS(3559));
		end
		getglobal("PlayerOxygenBarTipsBkg"):Show();
		getglobal("PlayerOxygenBarTips"):Show();
	else
		getglobal("PlayerOxygenBarTipsBkg"):Hide();
		getglobal("PlayerOxygenBarTips"):Hide();
	end

	if not inWater then
		if forceInWater and num < 3 then
			num = num + 1;
			ClientMgr:setGameData("guideswim", num);
		end
	else
		forceInWater = true;
	end
end

local CurPlayerFoodLevel = 0;
local OffsetPlayerFood = 0;
local LossPlayerFood = -1;
function PlayFoodLevelBar_OnLoad()
	this:RegisterEvent("GE_PLAYERATTR_CHANGE");	
	this:setUpdateTime(0.05)
end

function PlayFoodLevelBar_OnUpdate()
	if LossPlayerFood >= 0 then		
		LossPlayerFood = LossPlayerFood - OffsetPlayerFood;
		local width = math.ceil(LossPlayerFood/100*268); -- modify by null, 饥饿值从20变为100了 
		if width < 0 then width = 0 end
		
		getglobal("PlayerFoodLevelBarLossFood"):SetWidth(width);
		getglobal("PlayerFoodLevelBarLossFood"):ChangeTexUVWidth(width);

		if LossPlayerFood <= CurPlayerFoodLevel then
			LossPlayerFood = -1;
			local CurWidth = getglobal("PlayerFoodLevelBarFood"):GetWidth();
			getglobal("PlayerFoodLevelBarLossFood"):SetWidth(CurWidth);
			getglobal("PlayerFoodLevelBarLossFood"):ChangeTexUVWidth(width);
			getglobal("PlayerFoodLevelBarCursor"):Hide();
		end
	end
end

function PlayFoodLevelBar_OnEvent()
	if arg1 == "GE_PLAYERATTR_CHANGE" then
		local foodLv = MainPlayerAttrib:getFoodLevel();
		if foodLv > 100 then foodLv = 100 end -- modify by null, 饥饿值从20变为100了

		if CurPlayerFoodLevel ~= foodLv then
			local curFoodlv = CurPlayerFoodLevel;
			CurPlayerFoodLevel = foodLv;

			local width = math.ceil(foodLv/100*268); -- modify by null, 饥饿值从20变为100了
			if width <= 0 then width = 1 end
			getglobal("PlayerFoodLevelBarFood"):SetWidth(width);
			getglobal("PlayerFoodLevelBarFood"):ChangeTexUVWidth(width);
	
			if curFoodlv > foodLv then
				if LossPlayerFood < 0 then
					LossPlayerFood = curFoodlv;
				end
				OffsetPlayerFood = (LossPlayerFood - foodLv)/10;
				getglobal("PlayerFoodLevelBarCursor"):Show();
			else
				LossPlayerFood = -1;
				getglobal("PlayerFoodLevelBarCursor"):Hide();
				getglobal("PlayerFoodLevelBarLossFood"):SetWidth(width);
				getglobal("PlayerFoodLevelBarLossFood"):ChangeTexUVWidth(width);
			end

			--foodLv = foodLv*5 -- modify by null, 饥饿值从20变为100了
			getglobal("PlayerFoodLevelBarFont"):SetText(foodLv.."/100");
		end	
	end
end

local CurPlayerSaturateLevel = 0;
local OffsetPlayerSaturate = 0;
local LossPlayerSaturate = -1;
function PlaySaturateLevelBar_OnLoad()
	this:RegisterEvent("GE_PLAYERATTR_CHANGE");	
	this:setUpdateTime(0.05)
end

function PlaySaturateLevelBar_OnUpdate()
	if LossPlayerSaturate >= 0 then		
		LossPlayerSaturate = LossPlayerSaturate - OffsetPlayerSaturate;
		local width = math.ceil(LossPlayerSaturate/100*268); -- modify by null, 饥饿值从20变为100了 
		if width < 0 then width = 0 end
		
		getglobal("PlayerSaturateLevelBarLossSaturate"):SetWidth(width);
		getglobal("PlayerSaturateLevelBarLossSaturate"):ChangeTexUVWidth(width);

		if LossPlayerSaturate <= CurPlayerSaturateLevel then
			LossPlayerSaturate = -1;
			local CurWidth = getglobal("PlayerSaturateLevelBarSaturate"):GetWidth();
			getglobal("PlayerSaturateLevelBarLossSaturate"):SetWidth(CurWidth);
			getglobal("PlayerSaturateLevelBarLossSaturate"):ChangeTexUVWidth(width);
			getglobal("PlayerSaturateLevelBarCursor"):Hide();
		end
	end
end

function PlaySaturateLevelBar_OnEvent()
	if arg1 == "GE_PLAYERATTR_CHANGE" then
		local SaturateLv = MainPlayerAttrib:getFoodSatLevel();
		if SaturateLv > 100 then SaturateLv = 100 end -- modify by null, 饥饿值从20变为100了

		if CurPlayerSaturateLevel ~= SaturateLv then
			local curSaturatelv = CurPlayerSaturateLevel;
			CurPlayerSaturateLevel = SaturateLv;

			local width = math.ceil(SaturateLv/100*268); -- modify by null, 饥饿值从20变为100了
			if width <= 0 then width = 1 end
			getglobal("PlayerSaturateLevelBarSaturate"):SetWidth(width);
			getglobal("PlayerSaturateLevelBarSaturate"):ChangeTexUVWidth(width);
	
			if curSaturatelv > SaturateLv then
				if LossPlayerSaturate < 0 then
					LossPlayerSaturate = curSaturatelv;
				end
				OffsetPlayerSaturate = (LossPlayerSaturate - SaturateLv)/10;
				getglobal("PlayerSaturateLevelBarCursor"):Show();
			else
				LossPlayerSaturate = -1;
				getglobal("PlayerSaturateLevelBarCursor"):Hide();
				getglobal("PlayerSaturateLevelBarLossSaturate"):SetWidth(width);
				getglobal("PlayerSaturateLevelBarLossSaturate"):ChangeTexUVWidth(width);
			end
			getglobal("PlayerSaturateLevelBarFont"):SetText(SaturateLv.."/100");
		end	
	end
end
function PlayerExpBarStar_OnClick()
	local StarConvertFrame = getglobal("StarConvertFrame");
	if not StarConvertFrame:IsShown() then
		StarConvertFrame:Show();
	end
end

function PlayerExpBar_OnLoad()
	this:RegisterEvent("GE_PLAYERATTR_CHANGE");
end

function PlayerExpBar_OnEvent()
	if arg1 == "GE_PLAYERATTR_CHANGE" then
		SetExpBar();
	end
end

function SetExpBar()
	local exp = MainPlayerAttrib:getExp();
	if exp ~= CurPlayerExpVal then
		local starNum = math.floor(exp/EXP_STAR_RATIO);
		
		getglobal("PlayerExpBarStarText"):SetText(starNum);
		if starNum >= 1000 and not getglobal("StarConvertFrame"):IsShown() then
			getglobal("PlayerExpBarStarText"):SetText("999+");
		end

		local expBarVal = (exp - starNum * EXP_STAR_RATIO) / EXP_STAR_RATIO ;
		getglobal("PlayerExpBarExp"):SetWidth(578*expBarVal);
		
		local uv = getglobal("PlayerExpBarUVAnimationTex");
		uv:SetPoint("right", "PlayerExpBarExp", "right", 20, 0);
		uv:SetUVAnimation(80, false);
		uv:Show();		
		
		local curStarNum = math.floor(CurPlayerExpVal/EXP_STAR_RATIO);
		if starNum > curStarNum then
			--星星特效
			local starUV = getglobal("PlayerExpBarStarUV");
			starUV:SetUVAnimation(100, false);
			starUV:Show();
			ClientMgr:playSound2D("sounds/ui/info/experience_star.ogg", 1);	
		end

		CurPlayerExpVal = exp;
	end		
end

--潜行
function PlayMainFrameSneakBtn_OnClick()
    if LayoutEditMode then LayoutEdit_Select("PlayMainFrameSneak") return end

    if getglobal("PlayMainFrameSneak"):IsChecked() then
        CurMainPlayer:setSneaking(false);
        ShowGameTips(GetS(104), 3);
    else
        CurMainPlayer:setSneaking(true);
        ShowGameTips(GetS(105), 3);
    end
end

--坐骑
function PlayMainFrameRideBtn_OnClick()
	CurMainPlayer:dismountActor();
end

function PlayMainFrameFlyBtn_OnClick()
    if LayoutEditMode then LayoutEdit_Select("PlayMainFrameFly") return end
	--[[
	local PlayMainFrameFlyDown = getglobal("PlayMainFrameFlyDown")
	if PlayMainFrameFlyDown:IsShown() then
		PlayMainFrameFlyDown:Hide();
		CurMainPlayer:setFlying(false);
	else
		PlayMainFrameFlyDown:Show();		
		CurMainPlayer:setFlying(true);
	end
	]]

	CurMainPlayer:setFlying(not CurMainPlayer:getFlying());
	--[[
	local PlayMainFrameFlyUp = getglobal("PlayMainFrameFlyUp")
	if PlayMainFrameFlyUp:IsShown() then
		PlayMainFrameFlyUp:Hide()
	else
		PlayMainFrameFlyUp:Show()
	end
	]]
end

function PlayMainFrameFlyDown_OnMouseUp()
	CurMainPlayer:cancelMoveUp(-1)
end
function PlayMainFrameFlyDown_OnMouseDown()
	CurMainPlayer:setMoveUp(-1)
end
function PlayMainFrameFlyDown_OnClick()
end

local FrontFlyUpPosX = -1;
local FrontFlyUpPosY = -1;
function PlayMainFrameFlyUp_OnMouseUp()
	CurMainPlayer:cancelMoveUp(1);
	FrontFlyUpPosX = -1;
	FrontFlyUpPosY = -1;
end

function PlayMainFrameFlyUp_OnMouseDown()
	CurMainPlayer:setMoveUp(1)
end

function PlayMainFrameFlyUp_OnClick()
end

function CanOpenBackpack()
	if CurWorld:getOWID() ~= NewbieWorldId then return true end

	local lv = AccountManager:getCurGuideLevel();
	local step = AccountManager:getCurGuideStep();
	if lv == 1 then
		if step ~= 19 then
			return false;
		end
	end

	return true;
end

function PlayMainFrameBackpackBtn_OnClick()
    if LayoutEditMode then LayoutEdit_Select("PlayMainFrameBackpack") return end

    if not CanOpenBackpack() then return end

    if CurWorld:isGodMode() then
        local CreateBackpackFrame = getglobal("CreateBackpackFrame")
        if CreateBackpackFrame:IsShown() then
            CreateBackpackFrame:Hide();
        else
            CreateBackpackFrame:Show();
        end
    else
        if getglobal("RoleAttrFrame"):IsShown() then
            getglobal("RoleAttrFrame"):Hide();
        else
            getglobal("RoleAttrFrame"):Show();
        end
    end
end

function PlayMainFrameGuideSkip_OnClick()
	if getglobal("MessageBoxFrame"):IsShown() then
		--统计
		statisticsGameEvent(901, "%s", "HideNoviceGuideExitTips","save",true);
		getglobal("MessageBoxFrame"):Hide();
	else
		--统计
		statisticsGameEvent(901, "%s", "ShowNoviceGuideExitTips","save",true);

		MessageBox(16, GetS(3763));
		getglobal("MessageBoxFrame"):SetClientString( "新手引导退出" );
	end
end

function GuideSkip()
	--统计
	local step = AccountManager:getCurGuideStep();
	if IsFirstEnterNoviceGuide then
		if step ~= nil then
			statisticsGameEvent(901, "%s", "ExitNoiceGuide", "%d", step,"save",true);

		else
			statisticsGameEvent(901, "%s", "ExitNoiceGuide", "%d", 99,"save",true);
		end

		if step == 7 then
			statisticsGameEvent(901, "%s", "ExitNoiceGuidePlot", "%d", NewGuideInfo.statisticsPlotDialogIdx,"save",true);

		elseif step == 16 then
			statisticsGameEvent(901, "%s", "ExitNoiceGuidePlot", "%d", NewGuideInfo.statisticsPlotDialogIdx,"save",true);

		elseif step == 24 then
			statisticsGameEvent(901, "%s", "ExitNoiceGuidePlot", "%d", NewGuideInfo.statisticsPlotDialogIdx,"save",true);
		end
		--总的统计
		statisticsGameEvent(901, "%s", "ExitNoiceGuideSum","save",true);
	end
	IsFirstEnterNoviceGuide = false;

	GoToMainMenu();
	GongNengFrame_SetVipBtnForceHide(false);
	getglobal("GongNengFrameQQBlueVipBtn"):Show();
	getglobal("GongNengFrameStoreGNBtn"):Show();
	getglobal("GongNengFrameActivityGNBtn"):Show();
	--getglobal("GongNengFrameSetGNBtn"):Show();
	if friendservice.enabled then
		getglobal("GongNengFrameFriendBtn"):Show();
	else
		getglobal("InteractiveBtn"):Show();
	end
	AccountManager:setCurGuideStep(1);
	KillAllCutScene();
	ClearNoviceActor();
end

function PlayMainFrame_OnLoad()
    this:RegisterEvent("GIE_FLYMODE_CHANGE");
    this:RegisterEvent("GIE_INFO_TIPS");
    this:RegisterEvent("GIE_ENTER_WORLD");
    this:RegisterEvent("GIE_UPDATE_BOSS_STATE");
    this:RegisterEvent("GIE_UPDATE_WITHEREDSPIRITBOSS_STATE");
    this:RegisterEvent("GIE_LEAVE_WORLD");
    this:RegisterEvent("GE_OPEN_CONTAINER");
    this:RegisterEvent("GE_CLOSE_CONTAINER");
    this:RegisterEvent("GE_NEED_CONTAINER_PASSSWORD");
    this:RegisterEvent("GE_TOGGLE_GAMEMODE");
    this:RegisterEvent("GIE_RIDING_CHANGE");
    this:RegisterEvent("GE_STATISTIC");
    
    this:setUpdateTime(0.05);
    getglobal("BattleCountDownFrame"):setUpdateTime(0.05);
    getglobal("ScreenEffectFrame"):setUpdateTime(0.05);
    getglobal("OverLookArrowFrame"):setUpdateTime(0.05);    

    --PC和Mobile,MultiPlayerInfo的区别处理

    if ClientMgr:isPC() then
        getglobal("MultiPlayerInfoInfo"):SetHeight(285);
        getglobal("MultiPlayerInfoInfoTips"):Show();
    else
        getglobal("MultiPlayerInfoInfo"):SetHeight(269);
        getglobal("MultiPlayerInfoInfoTips"):Hide();
    end

    getglobal("RocketUIFrame"):setUpdateTime(0.05);
end

CUR_WORLD_MAPID = 0;		-- 0主世界 大于0为副本
function PlayMainFrame_OnEvent()
    if arg1 == "GIE_FLYMODE_CHANGE" then
        if CurWorld:isGodMode() or CurMainPlayer:isInSpectatorMode() then
            if not CurMainPlayer:getFlying() then
                CurMainPlayer:setMoveUp(0);

                local PlayMainFrameFlyDown = getglobal("PlayMainFrameFlyDown");
                local PlayMainFrameFlyUp = getglobal("PlayMainFrameFlyUp");

                if PlayMainFrameFlyDown:IsShown() then
                    PlayMainFrameFlyDown:ClearPushState();
                    UIFrameMgr:frameHide(PlayMainFrameFlyDown);
                end
                if PlayMainFrameFlyUp:IsShown() then
                    PlayMainFrameFlyDown:ClearPushState();
                    UIFrameMgr:frameHide(PlayMainFrameFlyUp);    
                end

                local PlayMainFrameFly = getglobal("PlayMainFrameFly")
                if PlayMainFrameFly:IsChecked() then
                    PlayMainFrameFly:SetChecked(false);
                end
            end
        end

        if CurWorld:getOWID() ~= NewbieWorldId and ClientMgr:isMobile() then
            if CurMainPlayer:isFlying() then
                if getglobal("AccRideCallBtn"):IsShown() and AccountManager:getAccountData():getHorseNum() > 0 then
                    getglobal("AccRideCallBtn"):Hide();
                end
            else
                if not getglobal("AccRideCallBtn"):IsShown() and AccountManager:getAccountData():getHorseNum() > 0 then
                    getglobal("AccRideCallBtn"):Show();
                end
            end
        end
        
    elseif arg1 == "GIE_INFO_TIPS" then
        local ge = GameEventQue:getCurEvent();
        local text = ge.body.infotips.info;
        ShowGameTips(text, 3);
        
    elseif arg1 == "GIE_ENTER_WORLD" then
        local ge = GameEventQue:getCurEvent();
        local mapid = ge.body.enterworld.mapid;
        CUR_WORLD_MAPID = mapid;
        EnterWorld(mapid);
        
    elseif arg1 == "GIE_UPDATE_BOSS_STATE" then
        local ge = GameEventQue:getCurEvent();
        local hp = ge.body.bossstate.hp;
        local monsterId = ge.body.bossstate.id;

    -- 判断是否为凋灵 (以ID 3066 为例，请根据实际配置调整)
        if monsterId == 3066 then   -- 凋灵
        -- 隐藏普通BOSS血条
            if getglobal("BossHpFrame"):IsShown() then
                getglobal("BossHpFrame"):Hide();
            end
        -- 更新凋灵血条
            UpdateWitheredHpFrame(hp, monsterId);
            ShowGameTips("monsterId: "..monsterId, 3);
        else
        -- 隐藏凋灵血条
            if getglobal("WitheredHpFrame"):IsShown() then
                getglobal("WitheredHpFrame"):Hide();
            end
        -- 更新普通BOSS血条
        UpdateBossHpFrame(hp, monsterId);
    end
        
        if monsterId == 3510 or monsterId == 3514 then
            PlayMusicByGiant(hp);
        else
            PlayMusicByEarthCode(hp);
        end
        
    elseif arg1 == "GIE_LEAVE_WORLD" then
        local ge = GameEventQue:getCurEvent();
        local mapid = ge.body.enterworld.mapid;
        if mapid > 0 then
            if getglobal("InstanceTaskFrame"):IsShown() then
                getglobal("InstanceTaskFrame"):Hide();
            end
            if getglobal("BossHpFrame"):IsShown() then
                getglobal("BossHpFrame"):Hide();
            end
            if getglobal("WitheredHpFrame"):IsShown() then
                getglobal("WitheredHpFrame"):Hide();
            end
            if getglobal("IntroduceFrame"):IsShown() then
                getglobal("IntroduceFrame"):Hide();
            end
        end
        
    elseif arg1 == "GE_OPEN_CONTAINER" then
        local ge = GameEventQue:getCurEvent();
        local baseindex = ge.body.opencontainer.baseindex;
        local blockId = ge.body.opencontainer.blockid;
        --离线补充：原版由原生层直接打开合成台界面，这里走容器事件
        if baseindex == CRAFT_START_INDEX then
            UIFrameMgr:frameShow(getglobal("CraftingTableFrame"));
        end
        --ClientCurGame:sendChat("★ GE_OPEN baseindex="..tostring(baseindex)
            --.." blockId="..tostring(blockId)
            --.." 我的常量="..tostring(BREWINGSTAND_START_INDEX));
        ---Log("GE_OPEN_CONTAINER"..baseindex..blockId);
        if baseindex == FURNACE_START_INDEX then
            UIFrameMgr:frameShow(getglobal("FurnaceFrame"));
            --ClientCurGame:setOperateUI(true);
        elseif baseindex == STORAGE_START_INDEX or baseindex == FUNNEL_START_INDEX  or baseindex == EMITTER_START_INDEX or baseindex == SENSOR_START_INDEX then
            SetBoxContainerInfo(baseindex, blockId);
        elseif baseindex == NPCTRADE_START_INDEX then
            UIFrameMgr:frameShow(getglobal("NpcTradeFrame"));
            --ClientCurGame:setOperateUI(true);
        elseif baseindex == HORSE_EQUIP_INDEX then
            UIFrameMgr:frameShow(getglobal("RideFrame"));
            --ClientCurGame:setOperateUI(true);
        elseif baseindex == FURNACE_OXY_START_INDEX then
            --LLDO:打开氧气炉
            UIFrameMgr:frameShow(getglobal("FurnaceOxyFrame"));
        elseif baseindex == BREWINGSTAND_START_INDEX then
            --LLDO:打开酿造台
            UIFrameMgr:frameShow(getglobal("BrewingStandFrame"));
        elseif baseindex == BLUEPRINT_START_INDEX then
            --打开"蓝图工作台"
            Log("OpenBlueprint:");
            UIFrameMgr:frameShow(getglobal("BlueprintFrame"));
        elseif baseindex == INTERPRETER_START_INDEX then
            --打开信号解析器
            UIFrameMgr:frameShow(getglobal("InstructionParserFrame"));
        elseif baseindex == BUILDBLUEPRINT_START_INDEX then
            --打开图纸建造方块
            UIFrameMgr:frameShow(getglobal("BluePrintDrawingFrame"));
        end
        
    elseif arg1 == "GE_NEED_CONTAINER_PASSSWORD" then
        local ge = GameEventQue:getCurEvent();
        local x = ge.body.needContainerpassword.pos_x
        local y = ge.body.needContainerpassword.pos_y
        local z = ge.body.needContainerpassword.pos_z
        local state = ge.body.needContainerpassword.state --0房主没有初始化密码 1请输入密码 2密码输入失败
        AirlinerOpenPasswordBox(state)
        
    elseif arg1 == "GE_CLOSE_CONTAINER" then
        local ge = GameEventQue:getCurEvent();
        local baseindex = ge.body.opencontainer.baseindex;
        
        if baseindex == FURNACE_START_INDEX then
            UIFrameMgr:frameHide(getglobal("FurnaceFrame"));
        elseif baseindex == STORAGE_START_INDEX or baseindex == FUNNEL_START_INDEX  or baseindex == INTERPRETER_START_INDEX or baseindex == EMITTER_START_INDEX or baseindex == SENSOR_START_INDEX then
            UIFrameMgr:frameHide(getglobal("StorageBoxFrame"));
        elseif baseindex == BREWINGSTAND_START_INDEX then      -- ★ 加这段
            UIFrameMgr:frameHide(getglobal("BrewingStandFrame"));
        elseif baseindex == NPCTRADE_START_INDEX then
            UIFrameMgr:frameHide(getglobal("NpcTradeFrame"));
        elseif baseindex == HORSE_EQUIP_INDEX then
            UIFrameMgr:frameHide(getglobal("RideFrame"));
        elseif baseindex == INTERPRETER_START_INDEX then
            UIFrameMgr:frameHide(getglobal("InstructionParserFrame"));
        end
        
    elseif arg1 == "GE_TOGGLE_GAMEMODE" then
        HideAllFrame(nil, false);
        if CurWorld:isGodMode() and not ClientMgr:isPC() then
            ClientBackpack:setCreateModeShortCut();
        else
            if CurMainPlayer:getFlying() then
                CurMainPlayer:setFlying(false);
            end
        end
        PlayMainFrameUIShow();
    --    getglobal("PlayMainFrame"):Show();
        
    elseif arg1 == "GIE_RIDING_CHANGE" then
        local ge = GameEventQue:getCurEvent();
        local rideType = ge.body.ridingchange.ridetype;
        UpdateMainFucBtn(rideType);
        
    elseif arg1 == "GE_STATISTIC" then
        local ge = GameEventQue:getCurEvent();
        local id = ge.body.statisticinfo.id;
        local worldtype = ge.body.statisticinfo.worldtype;
        local p1 = ge.body.statisticinfo.param1;
        local p2 = ge.body.statisticinfo.param2;
        local p3 = ge.body.statisticinfo.param3;
        local p4 = ge.body.statisticinfo.param4;

        statisticsByCPP(id, worldtype, p1, p2, p3, p4);

    end
end

function UpdateMainFucBtn(rideType)
	getglobal("PlayMainFrameFly"):Hide();
	getglobal("PlayMainFrameSneak"):Hide();	
	getglobal("RideHpFrame"):Hide();
	getglobal("PlayerHPBar"):Hide();
	getglobal("PlayMainFrameRide"):Hide();
	getglobal("ChickenEnergyFrame"):Hide();

	local type = CurMainPlayer:getMountType();
	
	if type > 0 then	--坐骑、椅子、床
		if CurMainPlayer:getOPWay() == 0 then
			getglobal("PlayMainFrameRide"):Show();
		end
		if type == MOUNT_RIDE then		--坐骑、矿车、船
			local ride = CurMainPlayer:getRidingHorse()
			
			if ride ~= nil then
				local hp = math.ceil(ride:getMobAttrib():getHP());
				local maxhp = ride:getMobAttrib():getMaxHP();
				getglobal("RideHpFrameHp"):SetWidth(266*hp/maxhp);
				getglobal("RideHpFrameFont"):SetText(hp.."/"..maxhp);
				getglobal("RideHpFrame"):Show();
				if ride:hasHorseSkill(HORSE_SKILL_MUTATE_FLY) then    --飞鸡坐骑
					getglobal("ChickenEnergyFrame"):Show();
				end
			end
			
		end
		
		if CurWorld:isGodMode() then
			if CurMainPlayer:isFlying() then
				CurMainPlayer:setFlying(false);
			end
		else
			local rocket = CurMainPlayer:getRidingRocket();
			if type ~= MOUNT_RIDE or rocket then
				getglobal("PlayerHPBar"):Show();
			end
		end
	else
		if CurWorld:isGodMode()  then
			if CurMainPlayer:getOPWay() == 0 and ClientMgr:isMobile() then 
				getglobal("PlayMainFrameFly"):Show();
			end
		else
			if ClientMgr:isMobile() and CurMainPlayer:getOPWay() == 0 then
				getglobal("PlayMainFrameSneak"):Show();
			end
			getglobal("PlayerHPBar"):Show();
		end
	end
end

function UpdateUIBtnByOPWayChange()
	if CurMainPlayer:getOPWay() == 1 then --球模式
		getglobal("PlayMainFrameSneak"):Hide();	
		getglobal("PlayMainFrameRide"):Hide();
		getglobal("PlayMainFrameFly"):Show();

		if ClientMgr:isPC() and not getkv("ball_operate_guide") then
			ShowBallOperateTipsTime = 10;
			getglobal("PcGuideKeySightModeTips"):SetText(GetS(1348));
			getglobal("PcGuideKeySightMode"):Show();
			setkv("ball_operate_guide", true);
		end

		if CurWorld and CurWorld:isGodMode() then
			if CurMainPlayer and CurMainPlayer:isFlying() then
				CurMainPlayer:setFlying(false);
			end
		end
	else
		if CurMainPlayer:getMountType() > 0 then
			getglobal("PlayMainFrameRide"):Show();
		else

			if CurWorld then 
				if CurWorld:isGodMode() then 
					if ClientMgr:isMobile() then
						getglobal("PlayMainFrameFly"):Show();
					end
				else
					if ClientMgr:isMobile() then
						getglobal("PlayMainFrameSneak"):Show();
					end
				end
			end
		end
	end
end

TraceBlockIsShow = false;
local t_BkgDayMusic = {
			"sounds/music/bgm_day_1.ogg",
			"sounds/music/bgm_day_2.ogg",
			"sounds/music/bgm_day_3.ogg",
			"sounds/music/bgm_day_4.ogg",
			"sounds/music/bgm_day_5.ogg",
			"sounds/music/bgm3.ogg",
			"sounds/music/bgm5.ogg",
		}

local t_BkgNightMusic = {
			"sounds/music/bgm_night_1.ogg",
			"sounds/music/bgm_night_2.ogg",
			"sounds/music/bgm_night_3.ogg",
			"sounds/music/bgm_night_4.ogg",
			"sounds/music/bgm_night_5.ogg",
			"sounds/music/earthcore_1.ogg",
			"sounds/music/bgm_day_planet_the waking period.ogg",
		}

local t_BkgDayPlanetMusic = {
			"sounds/music/bgm_planet_day_1.ogg",
			"sounds/music/bgm_planet_day_2.ogg",
			"sounds/music/bgm_planet_day_3.ogg",
			"sounds/music/bgm_planet_day_4.ogg",
		}

local t_BkgNightPlanetMusic = {
			"sounds/music/bgm_planet_night_1.ogg",
			"sounds/music/bgm_planet_night_2.ogg",
			"sounds/music/bgm_planet_night_3.ogg",
			"sounds/music/earthcore_1.ogg",
			"sounds/music/bgm_day_planet_the waking period.ogg",
		}

PlayBossMusic = false;
MusicFrequency = 300;
LeaveRoomType = 0;		--1主机关闭房间 2主机退出游戏
SendMsgWaitTime = 0;
if ClientMgr and ClientMgr:isPC() and not AccountManager:getNoviceGuideState("guidekey") then
	GuideKeyountdown = 60; --1分钟
end

function PlayMusicByEarthCode(code)
	print("kekeke PlayMusicByEarthCode", code);
	if code == -1 then	--地心
		ClientMgr:stopMusic();
		ClientMgr:playMusic("sounds/music/earthcore_1.ogg", true);
	elseif code == -2 then	--龙附近
		ClientMgr:stopMusic();
		ClientMgr:playMusic("sounds/music/earthcore_boss.ogg", true);
	end
end

function PlayMusicByGiant(code)
	print("kekeke PlayMusicByGiant", code);
	if code == -1 then	--远离石巨人
		ClientMgr:stopMusic();
		PlayBossMusic = false;
	elseif code == -2 then	--石巨人附近
		ClientMgr:stopMusic();
		ClientMgr:playMusic("sounds/music/star_bossmusic_final.ogg", true);
		PlayBossMusic = true;
	end
end

function PlayMusicByWitheredSpirit(code)
    print("kekeke PlayMusicByWitheredSpirit", code);
    if code == -1 then  -- 远离凋零
        ClientMgr:stopMusic();
        PlayBossMusic = false;
    elseif code == -2 then  -- 靠近凋零
        ClientMgr:stopMusic();
        ClientMgr:playMusic("sounds/music/star_bossmusic_final.ogg", true);
        PlayBossMusic = true;
    end
end

local genCounter = 0

function PlayMainFrame_OnUpdate()
	local musicMode = 0;
	local id = 0;
	musicMode,id = CurWorld:getBGMusicMode(id);
	if musicMode == 0 and CurWorld:getOWID() ~= NewbieWorldId and CurWorld:getCurMapID() ~= 1  and PlayBossMusic == false then
		MusicFrequency = MusicFrequency - arg1;
		if MusicFrequency < 0 then
			MusicFrequency = 300;
			
			local  t;
			local hour = ClientCurGame:getGameTimeHour();
			if hour>=7 and hour<=18 then
				t = t_BkgDayMusic;
				if CurWorld:getCurMapID() == 2  then
					t = t_BkgDayPlanetMusic;
				end
			else
				t = t_BkgNightMusic;
				if CurWorld:getCurMapID() == 2  then
					t = t_BkgNightPlanetMusic;
				end	
			end

			local randomIndex = math.random(1, #(t));
			ClientMgr:playMusic(t[randomIndex], false);
		end
	end

	-- 黑名单踢人
	QueryAndKickPlayerInBlackList();

	--最近玩伴添加
	UpdatePlaymateInGame();
    
	--新手
	if CurWorld:getOWID() == NewbieWorldId then
		if AccountManager:getCurNoviceGuideTask() == 4 and not TraceBlockIsShow then
			TraceBlockIsShow = CurMainPlayer:beginTraceBlock(650);
		elseif AccountManager:getCurNoviceGuideTask() == 6 and not TraceBlockIsShow then
			TraceBlockIsShow = CurMainPlayer:beginTraceBlock(200);
		end
		--临时方案
		getglobal("CharacterActionBtn"):Hide()
	end

	if SwapBlinkBtnName ~= nil then
		local blinkTexture = getglobal(SwapBlinkBtnName.."Check");
		if SwapBlinkTime > 0 then
			SwapBlinkTime =  SwapBlinkTime - 1;
			if blinkTexture:IsShown() then
				blinkTexture:Hide();
			else
				blinkTexture:Show();
			end
		else
			if blinkTexture:IsShown() then
				blinkTexture:Hide();
			end
			SwapBlinkBtnName = nil;
			SwapBlinkTime = 4;
		end
	end

	if ClientMgr:isPC() and not AccountManager:getNoviceGuideState("guidekey") then
		GuideKeyountdown = GuideKeyountdown - arg1;
		if GuideKeyountdown < 0 then
			AccountManager:setNoviceGuideState("guidekey", true);
			GuideKey_Finish();
		end
	end

	if ApplyPermitsCD > 0 then
		ApplyPermitsCD = ApplyPermitsCD - arg1;
		if ApplyPermitsCD <= 0 then
			ApplyPermitsCD = -1;
		end
	end

	--房间退出信息
	if SendMsgWaitTime > 0 then
		SendMsgWaitTime = SendMsgWaitTime - arg1;
		if SendMsgWaitTime <= 0 then
			if LeaveRoomType == 1 then
				GoToMainMenu();
			elseif LeaveRoomType == 2 then
				GameExit();
			elseif LeaveRoomType == 3 then
				
			end
		end
	end

	if ShowBallOperateTipsTime > 0 then
		ShowBallOperateTipsTime = ShowBallOperateTipsTime - arg1;
		if ShowBallOperateTipsTime < 0 then
			getglobal("PcGuideKeySightMode"):Hide();
		end
	end
	
	PlayerInWorldMove_OnUpdate()
	PlayerInWorld_OnUpdate()
end

local hasStartedGeneration = false   -- 添加在脚本顶部
local buildingGenChatDone = false     -- 建筑生成诊断只上报聊天框一次，避免每帧刷屏
local function bgChat(text)
    if not buildingGenChatDone and ClientCurGame ~= nil and ClientCurGame.sendChat ~= nil then
        ClientCurGame:sendChat(text)
        buildingGenChatDone = true
    end
end

function PlayerInWorldMove_OnUpdate()
    if not CurMainPlayer then return end

    UpdateMakFrameText()
    
    --世界建筑生成：读当前地图存档文件 file（true=生成，false=不生成）
    local buildingGenEnabled = false
    local base = getStoragePath ~= nil and getStoragePath() or nil
    local mapId = getCurrentMapId ~= nil and getCurrentMapId() or nil
    if base and mapId then
        local path = base .. "/" .. mapId .. "/file"
        local f = io.open(path, "r")
        if not f then
            --文件不存在：用创建世界时选定的全局状态补建；没有全局状态时默认 false（不生成）
            local state = (WorldBuildingGenerateEnabled ~= nil) and WorldBuildingGenerateEnabled or false
            local dir = path:match("(.-)[^\\/]+$")
            if dir and ensureDir ~= nil then ensureDir(dir) end
            local wf = io.open(path, "w")
            if wf then
                wf:write(state and "true" or "false")
                wf:close()
            end
            buildingGenEnabled = state
        else
            local content = f:read("*a") or ""
            f:close()
            buildingGenEnabled = not content:match("false")
        end
    elseif WorldBuildingGenerateEnabled ~= nil then
        --拿不到地图ID（极端情况）：退回全局开关状态
        buildingGenEnabled = WorldBuildingGenerateEnabled
    end
    if buildingGenEnabled then
        GenerateMushroomForestInNewWorld()
        GenerateCanyonInNewWorld()
        GenerateVillageInNewWorld()
    end
    --ClientCurGame:sendChat("生成完毕")
end

        
        --GenerateDesertTempleInNewWorld()
        --GenerateSwampHutTempleInNewWorld()
        --GenerateSavannaForestInNewWorld()        --树生成其实已经差不多搞好了但是这个也会在平坦世界生成
        
function PlayerInWorld_OnUpdate()
    if not CurMainPlayer then return end
    
    FindEnderBoxNearby()
	PlayerBlocksIsWeb()
    --GenerateJungleTempleInNewWorld()
    --GenerateCore_fortressInNewWorld()
end

function EnterWorld(mapid)
    local wdesc = AccountManager:getCurWorldDesc();
    
    if mapid == 0 or mapid == 2 then -- 进入了主世界或者太空
        UpdateTaskTrackFrame(); -- 刷新成就追踪面板

        -- 第一次进入主世界时刷新成就
        if mapid == 0 then
            local mainWorldFlag = "FirstEnterMainWorld_" .. wdesc.worldid;
            if not getkv(mainWorldFlag) then
                setkv(mainWorldFlag, true);
                RefreshAchievements(); -- 刷新成就
            end
        end

        if getglobal("InstanceTaskFrame"):IsShown() then
            getglobal("InstanceTaskFrame"):Hide();
        end
        if getglobal("BossHpFrame"):IsShown() then
            getglobal("BossHpFrame"):Hide();
        end
        if getglobal("WitheredHpFrame"):IsShown() then
            getglobal("WitheredHpFrame"):Hide();
        end
        if getglobal("IntroduceFrame"):IsShown() then
            getglobal("IntroduceFrame"):Hide();
        end
        
        if wdesc then
            local mapflage = "ExtremityTipsFrame_Space".."_"..wdesc.worldid;
            if (mapid == 2 or mapid == 3) and not getkv(mapflage) then -- 进入太空世界显示系统弹框
                setkv(mapflage, true);
                if RecordPkgMgr:isRecordPlaying() == false then
                    getglobal("ExtremityTipsFrame"):Show();
                end
            end
        end
        
        if mapid == 0 then
            PlayBGMusicByMainWorld();
            
        elseif mapid == 2 then
            MusicFrequency = 100; 
            ClientMgr:playMusic("sounds/music/bgm_planet_land.ogg", false);
        end
        
        
    elseif mapid == 1 then
        getglobal("TaskTrackFrame"):Hide(); -- 隐藏成就追踪面板
        SetCurIntanceGoal(mapid);
        getglobal("InstanceTaskFrame"):Show();
    end
    getglobal("CharacterActionBtn"):Show()
end

function SetMainUIState()
	local ride = CurMainPlayer:getRidingHorse();
	if CurWorld:isCreativeMode() then	--创造模式
		getglobal("Backup"):Show();				--备份
		getglobal("PlayMainFrameSneak"):Hide();				--潜行
		getglobal("PlayerHPBar"):Hide();				--血条
		getglobal("PlayerFoodLevelBar"):Hide();				--饥饿度
		getglobal("PlayerSaturateLevelBar"):Hide();				--饱和度
		getglobal("PlayerExpBar"):Show();				--经验条
		getglobal("GongNengFrameRuleSetGNBtn"):Hide();			--玩家编辑设置

		if CurMainPlayer:getMountType() > 0 then			--坐骑、矿车、床
			getglobal("PlayMainFrameFly"):Hide();			--飞行按钮
			getglobal("PlayMainFrameRide"):Show();			--上下坐骑按钮
		else
			getglobal("PlayMainFrameRide"):Hide();			--上下坐骑按钮
			if CurMainPlayer:getOPWay() == 0 then
				getglobal("PlayMainFrameFly"):Show();			--飞行按钮
			else
				getglobal("PlayMainFrameFly"):Hide();
			end
		end
		if ride ~= nil then						--骑着坐骑
			getglobal("RideHpFrame"):Show();			--坐骑血条
			local hp = math.ceil(ride:getMobAttrib():getHP());	
			local maxhp = ride:getMobAttrib():getMaxHP();
			getglobal("RideHpFrameHp"):SetWidth(266*hp/maxhp);
			getglobal("RideHpFrameFont"):SetText(hp.."/"..maxhp);
			if ride:hasHorseSkill(HORSE_SKILL_MUTATE_FLY) then    --飞鸡坐骑
				getglobal("ChickenEnergyFrame"):Show();
			end	
		else
			getglobal("RideHpFrame"):Hide();			--坐骑血条
			getglobal("ChickenEnergyFrame"):Hide();     --小鸡坐骑能量条
		end
	elseif CurWorld:isGameMakerMode() then	--玩家编辑模式
		getglobal("PlayMainFrameSneak"):Hide();				--潜行
		getglobal("PlayerHPBar"):Hide();				--血条
		getglobal("PlayerFoodLevelBar"):Hide();				--饥饿度
		getglobal("PlayerSaturateLevelBar"):Hide();				--饱和度
		getglobal("PlayerExpBar"):Hide();				--经验条
		local wdesc = AccountManager:getCurWorldDesc();
		if AccountManager:getMultiPlayer() ~= 0 or (wdesc and wdesc.realowneruin ~= AccountManager:getUin()) then --联机或者下载的地图
			getglobal("GongNengFrameRuleSetGNBtn"):Hide();		--玩家编辑设置
		else
			getglobal("GongNengFrameRuleSetGNBtn"):Show();
			
			--LLDO:红点,editmode
			local retTag = getglobal("GongNengFrameRuleSetGNBtnRedTag");
            if not AccountManager:getNoviceGuideState("editmode") then
                retTag:Show();
            else
                retTag:Hide();
            end
		end
		if ClientMgr:isMobile() then
			if CurMainPlayer:getMountType() > 0 then       			--坐骑、矿车、床
				getglobal("PlayMainFrameFly"):Hide();			--飞行按钮
				getglobal("PlayMainFrameRide"):Show();			--上下坐骑按钮
			else
				getglobal("PlayMainFrameRide"):Hide();			--上下坐骑按钮
				if CurMainPlayer:getOPWay() == 0 then
					getglobal("PlayMainFrameFly"):Show();			--飞行按钮
				else
					getglobal("PlayMainFrameFly"):Hide();
				end
			end
		end

		if ride ~= nil then						--骑着坐骑
			getglobal("RideHpFrame"):Show();			--坐骑血条
			local hp = math.ceil(ride:getMobAttrib():getHP());	
			local maxhp = ride:getMobAttrib():getMaxHP();
			getglobal("RideHpFrameHp"):SetWidth(266*hp/maxhp);
			getglobal("RideHpFrameFont"):SetText(hp.."/"..maxhp);	
			if ride:hasHorseSkill(HORSE_SKILL_MUTATE_FLY) then    --飞鸡坐骑
				getglobal("ChickenEnergyFrame"):Show();
			end			
		else
			getglobal("RideHpFrame"):Hide();			--坐骑血条
			getglobal("ChickenEnergyFrame"):Hide();     --小鸡坐骑能量条
		end
	else
		getglobal("PlayMainFrameFly"):Hide();				--飞行按钮
		getglobal("GongNengFrameRuleSetGNBtn"):Hide();			--玩家编辑设置
		getglobal("PlayerFoodLevelBar"):Show();				--饥饿度
		getglobal("PlayerSaturateLevelBar"):Show();				--饱和度
		if ClientMgr:isMobile() then

			if CurMainPlayer:getMountType() > 0 then				--坐骑、矿车、床
				getglobal("PlayMainFrameSneak"):Hide();			--潜行按钮
				getglobal("PlayMainFrameRide"):Show();			--上下坐骑按钮
			else
				getglobal("PlayMainFrameRide"):Hide();			--上下坐骑按钮
				getglobal("PlayMainFrameSneak"):Show();			--潜行按钮
			end
		end
		
		if ride ~= nil then						--骑着坐骑
			getglobal("RideHpFrame"):Show();			--坐骑血条
			local hp = math.ceil(ride:getMobAttrib():getHP());	
			local maxhp = ride:getMobAttrib():getMaxHP();
			getglobal("RideHpFrameHp"):SetWidth(266*hp/maxhp);
			getglobal("RideHpFrameFont"):SetText(hp.."/"..maxhp);

			getglobal("PlayerHPBar"):Hide();			--人物血条	
			if ride:hasHorseSkill(HORSE_SKILL_MUTATE_FLY) then    --飞鸡坐骑
				getglobal("ChickenEnergyFrame"):Show();
			end					
		else
			getglobal("RideHpFrame"):Hide();			--坐骑血条
			getglobal("PlayerHPBar"):Show();			--人物血条
			getglobal("ChickenEnergyFrame"):Hide();     --小鸡坐骑能量条
		end

		local starbkg1 = getglobal("PlayerExpBarStarBkg1");
			
		if CurMainPlayer ~= nil and CurMainPlayer:isInSpectatorMode() then
			starbkg1:Hide();
			getglobal("PlayerExpBar"):Show();				--经验条
		else
			starbkg1:Show();
			getglobal("PlayerExpBar"):Show();				--经验条
		end

		if CurWorld:isCreateRunMode() then
			starbkg1:SetTexUV("juese_xingxing03.png");
		elseif CurWorld:isExtremityMode() then
			starbkg1:SetTexUV("juese_xingxing02.png");
		elseif CurWorld:isFreeMode() then
			starbkg1:SetTexUV("juese_xingxing06.png");
		elseif CurWorld:isGameMakerRunMode() then
			starbkg1:SetTexUV("juese_xingxing04.png");
		elseif CurWorld:isSurviveMode() then 
			starbkg1:SetTexUV("juese_xingxing05.png");
		elseif CurWorld:isCreativeMode() or CurWorld:isGameMakerMode() then
			starbkg1:Show();
		end
	end

	if CurMainPlayer:getOPWay() == 1 then      --球模式下，下坐骑、潜行按钮隐藏
		getglobal("PlayMainFrameRide"):Show();			
		getglobal("PlayMainFrameSneak"):Hide();
	end

	GongNengFrame_OnBtnVisibleChange();
end

function SetAttriVal()
	--血量
	local lifeNum = CurMainPlayer:getLeftLifeNum();
	if lifeNum >= 0 then
		getglobal("PlayerHPBarLifeNum"):SetText(CurMainPlayer:getLeftLifeNum());
	else
		getglobal("PlayerHPBarLifeNum"):SetText("");
	end
	--getglobal("PlayerHPBar"):SetCurValue(math.ceil(MainPlayerAttrib:getHP())/MainPlayerAttrib:getMaxHP(), true)
	--CurPlayerHp = math.ceil(MainPlayerAttrib:getHP());
	--饥饿度
	--getglobal("PlayerFoodLevelBar"):SetCurValue(MainPlayerAttrib:getFoodLevel()/20, true);
	--CurPlayerFoodLevel = MainPlayerAttrib:getFoodLevel();
	--CurPlayerFoodSatLevel = MainPlayerAttrib:getFoodSatLevel();
	--经验值
	CurPlayerExpVal = MainPlayerAttrib:getExp();
	local starNum = math.floor(CurPlayerExpVal/EXP_STAR_RATIO);	
	if starNum < 1000 then
		getglobal("PlayerExpBarStarText"):SetText(starNum);
	else
		getglobal("PlayerExpBarStarText"):SetText("32767+");
	end	
	local expBarVal = (CurPlayerExpVal - starNum * EXP_STAR_RATIO) / EXP_STAR_RATIO ;
	getglobal("PlayerExpBarExp"):SetWidth(578*expBarVal);
end

function SetGVoiceBtnState()
	if GVoiceMgr:isJoinRoom() and ClientMgr:GVoiceEnable() then
		getglobal("MicSwitchBtn"):Show();
		getglobal("SpeakerSwitchBtn"):Show();
		--设置麦克风
		if ClientMgr:getGameData("micswitch") == 0 then
			local rst = GVoiceMgr:closeMic();
			if rst ~= 0 then
				ClientMgr:setGameData("micswitch", 1);
			end
		else
			local rst = GVoiceMgr:openMic();
			if rst ~= 0 then
				ClientMgr:setGameData("micswitch", 0);
			end
		end
		--设置扬声器		
		if ClientMgr:getGameData("speakerswitch") == 0 then
			local rst = GVoiceMgr:closeSpeaker();
			if rst ~= 0 then
				ClientMgr:setGameData("speakerswitch", 1);
			end
		else
			local rst = GVoiceMgr:openSpeaker();
			if rst ~= 0 then
				ClientMgr:setGameData("speakerswitch", 0);
			end
		end
		--更新贴图
		UpdateMicSwitchBtnTexture();
		UpdateSpeakerSwitchBtnTexture();
		--引导
		if not AccountManager:getNoviceGuideState("gvoiceguide") then
			GVoiceGuideTime = 10;
			if ClientMgr:isPC() then
				getglobal("GVoiceGuideText"):SetText(GetS(3793));
			else
				getglobal("GVoiceGuideText"):SetText(GetS(3794));
			end
			getglobal("GVoiceGuide"):Show();
		end
		--通知主机我的扬声器状态
		GVoiceMgr:sendToHostVoice(ClientMgr:getGameData("speakerswitch"));
	else
		getglobal("MicSwitchBtn"):Hide();
		getglobal("SpeakerSwitchBtn"):Hide();
	end
end

function HideUI2NewbieWorld()
	local lv = AccountManager:getCurGuideLevel();
	local step = AccountManager:getCurGuideStep();

	if lv == 1 and step == 23 then
		getglobal("PlayShortcut"):Show();
	else
		getglobal("PlayShortcut"):Hide();
	end

	getglobal("PlayerBuff"):Hide();
	if AccountManager:getCurNoviceGuideTask() < 17 then
		getglobal("PlayerHPBar"):Hide();
	else
		getglobal("PlayerHPBar"):Show();			
	end
	getglobal("PlayerExpBar"):Hide();
	getglobal("PlayerFoodLevelBar"):Hide();
	getglobal("PlayerOxygenBar"):Hide();		
	getglobal("TaskTrackFrame"):Hide();
	getglobal("PlayMainFrameSneak"):Hide();
	getglobal("PlayMainFrameFly"):Hide();
	getglobal("PlayMainFrameRide"):Hide();
	getglobal("RideHpFrame"):Hide();
	getglobal("Compass"):Hide();
	getglobal("ArchiveGradeBtn"):Hide();
	getglobal("PlayAchievementBtn"):Hide();
	getglobal("AdventureNoteBtn"):Hide();
	GongNengFrame_SetVipBtnForceHide(true);
	
	getglobal("AccRideCallBtn"):Hide();
	getglobal("MultiPlayerInfo"):Hide();
	getglobal("MultiChatBtn"):Hide();
	getglobal("MicSwitchBtn"):Hide();
	getglobal("SpeakerSwitchBtn"):Hide();
	getglobal("ReceiveVoiceBtn"):Hide();
	getglobal("GVoiceJoinRoomBtn"):Hide();

	if lv == 1 and step == 23 then
		getglobal("PlayMainFrameBackpack"):Show();
	else
		getglobal("PlayMainFrameBackpack"):Hide();
	end

	getglobal("BattleBtn"):Hide();
	
	if ClientMgr:isPC() then
		getglobal("PlayMainFrameGuideSkip"):Hide();
		getglobal("PlayMainFrameGuideSkipPc"):Show();
	else
		getglobal("PlayMainFrameGuideSkip"):Show();
		getglobal("PlayMainFrameGuideSkipPc"):Hide();
	end

	getglobal("PcGuideKeyTips"):Hide();
	getglobal("GongNengFrame"):Hide();
end

function PlayMainFrameUIShow()
	ClientCurGame:showOperateUI(true);
	getglobal("VoiceTipsFrame"):Hide();
	getglobal("PlayMainFrameFlyDown"):Hide();
	getglobal("PlayMainFrameFlyUp"):Hide();
	if CurWorld:getOWID() == NewbieWorldId then
		HideUI2NewbieWorld();
	else
		getglobal("PlayMainFrameGuideSkip"):Hide();
		getglobal("PlayMainFrameGuideSkipPc"):Hide();
		--getglobal("PlayShortcut"):Show();		--快捷栏
		getglobal("PlayerBuff"):Show();			--Buff
		--getglobal("PlayMainFrameBackpack"):Show();	--背包
		getglobal("Compass"):Show();			--小地图
		
		if CurMainPlayer ~= nil and CurMainPlayer:isInSpectatorMode() then
			getglobal("PlayShortcut"):Hide();		--快捷栏
			getglobal("PlayMainFrameBackpack"):Hide();	--背包
		else
			getglobal("PlayShortcut"):Show();		--快捷栏
			getglobal("PlayMainFrameBackpack"):Show();	--背包
		end

		getglobal("GongNengFrameStoreGNBtn"):Show();	--商店
		getglobal("GongNengFrameActivityGNBtn"):Show();	--活动
		
		getglobal("GongNengFrameFriendBtn"):Show();

		--开启追踪主线任务，显示追踪任务面板		
		if IsOpenTrack then
			local curTrack = AchievementMgr:getCurTrackID();
			if curTrack > 0 then
				AchievementMgr:setCurTrackID(curTrack);
			else
				local curMainTaskId = GetCurMainTaskId();
				AchievementMgr:setCurTrackID(curMainTaskId);
			end
			UpdateTaskTrackFrame();
		else
			getglobal("TaskTrackFrame"):Hide();
		end

		SetMainUIState();
		getglobal("MicSwitchBtn"):Hide();
		getglobal("SpeakerSwitchBtn"):Show()
		getglobal("GVoiceJoinRoomBtn"):Show();
		--房间		
		if AccountManager:getMultiPlayer() ~= 0 then 
			getglobal("InteractiveBtn"):Show();
			--getglobal("MultiPlayerInfo"):Show();
			getglobal("MultiChatBtn"):Show();
			getglobal("ArchiveGradeBtn"):Hide();
			getglobal("ArchiveGradeFinishBtn"):Hide();
			getglobal("PlayAchievementBtn"):Show();
			if PlayAdventureNoteBtnCanShow() then
				getglobal("AdventureNoteBtn"):Show();
			else
				getglobal("AdventureNoteBtn"):Hide();
			end
			if GVoiceMgr:isInit() and not GVoiceMgr:isJoinRoom() and ClientMgr:GVoiceEnable() then
				getglobal("GVoiceJoinRoomBtn"):Show();
			elseif GVoiceMgr:isJoinRoom() then
				getglobal("MicSwitchBtn"):Show();
				getglobal("SpeakerSwitchBtn"):Show();
			end
		else
			getglobal("InteractiveBtn"):Hide();
			getglobal("MultiPlayerInfo"):Show();
			getglobal("MultiChatBtn"):Show();
			getglobal("ReceiveVoiceBtn"):Hide();
			if PlayAchievementBtnCanShow() then
				getglobal("PlayAchievementBtn"):Show();
			else
				getglobal("PlayAchievementBtn"):Show();
			end
			if PlayAdventureNoteBtnCanShow() then
				getglobal("AdventureNoteBtn"):Show();
			else
				getglobal("AdventureNoteBtn"):Hide();
			end
			getglobal("GVoiceJoinRoomBtn"):Hide();
		end

		--坐骑召唤
		if AccountManager:getAccountData():getHorseNum() > 0 then
			getglobal("AccRideCallBtn"):Show();
		else
			getglobal("AccRideCallBtn"):Show();
		end
		if ClientMgr:isMobile() then
			if CurMainPlayer:isFlying() then
				if getglobal("AccRideCallBtn"):IsShown() and AccountManager:getAccountData():getHorseNum() > 0 then
					getglobal("AccRideCallBtn"):Hide();
				end
			else
				if not getglobal("AccRideCallBtn"):IsShown() and AccountManager:getAccountData():getHorseNum() > 0 then
					getglobal("AccRideCallBtn"):Show();
				end
			end
		end

		SetAttriVal();
		getglobal("GongNengFrame"):Show();

		UpdatePlaymainForIosReview();

		SwitchGongNengFrameMenu(false);

		--玩法模式队伍和比分
		getglobal("BattleBtn"):Hide();
		getglobal("BattlePrepareFrame"):Hide();

		local teamNum = ClientCurGame:getNumTeam();
		if CurWorld:isGameMakerRunMode() then
			if ClientCurGame:getGameStage() < 3 and AccountManager:getMultiPlayer() ~= 0 then --开始游戏前
				getglobal("BattlePrepareFrame"):Show();
			elseif IsShowBattleBtn() then
				getglobal("BattleBtn"):Show();
				SetBattleBtn(teamNum);
			end
		end
		
		--pc键位引导
		if ClientMgr:isPC() and not AccountManager:getNoviceGuideState("guidekey") then
			getglobal("PcGuideKeyTips"):Show();
		else
			getglobal("PcGuideKeyTips"):Hide();
		end

		if NeedOpenMakerRunGame then
			getglobal("OpenGame"):Show();
		end
		
		SpectatorModeChange();
	end
	
	if ClientMgr:isPC() then
	   	getglobal("PlayMainFrameFly"):Hide();
		getglobal("PlayMainFrameRide"):Hide();
	end
end

function UpdatePlaymainForIosReview()
	if IsInIosSpecialReview() then
		getglobal("GongNengFrameFriendBtn"):Hide();
		getglobal("InteractiveBtn"):Hide();
		--getglobal("GongNengFrameSetGNBtn"):Show();
		getglobal("GongNengFrameStoreGNBtn"):Hide();
		getglobal("GongNengFrameActivityGNBtn"):Hide();
		getglobal("SetMenuFrameLeftSetFrameCreateRoomBtn"):Hide();
	end
end


function GuideKey_Finish()
	getglobal("PcGuideKeyTips"):Hide();
end

function IsShowBattleBtn()
	local optionId=0;
	local val=0;
	optionId, val = CurWorld:getRuleOptionID(30, optionId, val);		--显示比分和时间的规则选项
	if val == 1 then
		return true;
	else
		return false;
	end
end

function  PlayMainFrameUIHide()
	getglobal("PlayShortcut"):Hide();
	getglobal("PlayerBuff"):Hide();
	getglobal("PlayerHPBar"):Hide();
	getglobal("PlayerExpBar"):Hide();
	getglobal("PlayerFoodLevelBar"):Hide();
	getglobal("PlayerSaturateLevelBar"):Hide();
--	getglobal("PlayerOxygenBar"):Hide();		
	getglobal("TaskTrackFrame"):Hide();
	getglobal("PlayMainFrameSneak"):Hide();
	getglobal("PlayMainFrameFly"):Hide();
	getglobal("PlayMainFrameRide"):Hide();
	getglobal("RideHpFrame"):Hide();
	getglobal("Compass"):Hide();
	getglobal("ArchiveGradeFinishBtn"):Hide();
	getglobal("ArchiveGradeBtn"):Hide();
	getglobal("PlayAchievementBtn"):Hide();
	getglobal("AdventureNoteBtn"):Hide();
	if friendservice.enabled then
		getglobal("GongNengFrameFriendBtn"):Hide();
	else
		getglobal("InteractiveBtn"):Hide();
	end
	getglobal("AccRideCallBtn"):Hide();	
	getglobal("MultiPlayerInfo"):Hide();
	getglobal("MultiChatBtn"):Hide();
	getglobal("MicSwitchBtn"):Hide();
	getglobal("SpeakerSwitchBtn"):Hide();
	getglobal("ReceiveVoiceBtn"):Hide();
	getglobal("PlayMainFrameBackpack"):Hide();
	getglobal("BattleBtn"):Hide();
	getglobal("RocketUIFrame"):Hide();
	getglobal("EncryptFrame"):Hide();

end

function PlayMainFrame_OnShow()
    CustomLayout_Load()
    CustomLayout_Apply()
	NeedOpenMakerRunGame = false;
	getglobal("OpenGame"):Hide();
	getglobal("RocketUIFrame"):Hide();

	PlayMainFrameUIShow();
	InitScreenEffect();
	if ClientMgr:isMobile() == false then
	   getglobal("PlayMainFrameSneak"):Hide();
	else
		local st = getglobal("SetSightingTelescopeBtn")
		if CurMainPlayer:hasSightingTelescope() then
			st:Show()
		else
			st:Hide()
		end
	end

	getglobal("BattleCountDownFrame"):Hide();
	getglobal("GasInfo"):Hide();

	--LLDO:初始化玩家profile
	KillInfoFrame_InitProfile();	
	
	if AccountManager:getMultiPlayer() ~= 0 then 
		SetAllForbidSpeakerBtnStatus();
	end
end

function PlayMainFrame_OnHide()
	if SwapBlinkBtnName ~= nil then
		local blinkTexture = getglobal(SwapBlinkBtnName.."Check");
		if blinkTexture:IsShown() then
			blinkTexture:Hide();
		end	
		SwapBlinkBtnName = nil;
	end

	BattleCoundBlinkingTime = 0;
end

function SetBattleBtn(teamNum)
	if teamNum == 0 then teamNum = 1 end

	local teamId = CurMainPlayer:getTeam();
	getglobal("BattleBtnMyTeamBkg"):Hide();
	local myTeamScoreName = nil;
	for i=1, Team_Max_Num do
		local score = getglobal("BattleBtnScore"..i);
		if i <= teamNum then
			score:Show();
			if i == teamId then
				myTeamScoreName = score:GetName();
			end
		else
			score:Hide();
		end

		local colon = nil;
		if i ~= 6 then
		 	colon = getglobal("BattleBtnColon"..i);
		end
		
		if colon ~= nil then
			if i <= teamNum-1 then
				colon:Show();
			else 
				colon:Hide();
			end
		end
	end
	
	local width = 100 + (teamNum-1)*80;
	getglobal("BattleBtn"):SetWidth(width);
	if myTeamScoreName then
		getglobal("BattleBtnMyTeamBkg"):SetPoint("Center", myTeamScoreName, "Center", 0, 0);
		getglobal("BattleBtnMyTeamBkg"):Show();
	end	
end

function OnChangeTeam()
	Log("OnChangeTeam");
	getglobal("BattleBtnMyTeamBkg"):Hide();
	local myTeamScoreName = nil;
	local teamId = CurMainPlayer:getTeam();
	for i=1, Team_Max_Num do
		local score = getglobal("BattleBtnScore"..i);

		if i == teamId then
			myTeamScoreName = score:GetName();
		end
	end
	
	if myTeamScoreName then
		getglobal("BattleBtnMyTeamBkg"):SetPoint("Center", myTeamScoreName, "Center", 0, 0);
		getglobal("BattleBtnMyTeamBkg"):Show();
	end	

	if GVoiceMgr:isJoinRoom() and not IsNationalVoice() and ClientCurGame:getMaxPlayerNum() > 20 then	--需要切换队伍语音房间				
		local rst = GVoiceMgr:quitRoom()
		if rst == 0 then
			RoomInteractiveData.waitSwitchVoiceRoom = true;
		end
	end
end


function BattleCountDownFrame_OnUpdate()
	if getglobal("BattleCountDownFrame"):IsShown() then
		local alpha = getglobal("BattleCountDownFrameIcon"):GetBlendAlpha() - 0.04;
		if alpha < 0 then
			getglobal("BattleCountDownFrame"):Hide();
		else
			getglobal("BattleCountDownFrameIcon"):SetBlendAlpha(alpha);
		end
	end
end

local t_BattleCoolDownIconInfo = {
	[10] = {iconName="wfms_shuzi010", width=238, height=176},
	[9] = {iconName="wfms_shuzi09", width=238, height=176},
	[8] = {iconName="wfms_shuzi08", width=238, height=176},
	[7] = {iconName="wfms_shuzi07", width=238, height=176},
	[6] = {iconName="wfms_shuzi06", width=238, height=176},
	[5] = {iconName="wfms_shuzi05", width=238, height=176},
	[4] = {iconName="wfms_shuzi04", width=238, height=176},
	[3] = {iconName="wfms_shuzi03", width=238, height=176},
	[2] = {iconName="wfms_shuzi02", width=238, height=176},
	[1] = {iconName="wfms_shuzi01", width=238, height=176},
	[0] = {iconName="wfms_go", width=294, height=131},
}

function BattleCountDown(code, isrocket)
	if getglobal("BattlePrepareFrame"):IsShown() then
		if getglobal("BattlePrepareFrameStartGame"):IsShown() then
			getglobal("BattlePrepareFrameStartGame"):Hide();
		end
		if code >= 0 then
			getglobal("BattlePrepareFrameTips"):SetText(GetS(1342, code));
		end
	end

	if code == 5 and not isrocket then 
		BattleCoundBlinkingTime = 4;
	else
		BattleCoundBlinkingTime = 0;
	end

	if code <= 3 or isrocket then
		if t_BattleCoolDownIconInfo[code] then
			getglobal("BattleCountDownFrameIcon"):SetBlendAlpha(1);
		--	getglobal("BattleCountDownFrameIcon"):SetTexUV(t_BattleCoolDownIconInfo[code].iconName);
			getglobal("BattleCountDownFrameIcon"):SetTexture("ui/mobile/texture/bigtex_comm/"..t_BattleCoolDownIconInfo[code].iconName..".png", false, false)
			getglobal("BattleCountDownFrameIcon"):SetSize(t_BattleCoolDownIconInfo[code].width, t_BattleCoolDownIconInfo[code].height);
			
			if not getglobal("BattleCountDownFrame"):IsShown() then
				getglobal("BattleCountDownFrame"):Show();
			end
		else
			getglobal("BattleCountDownFrame"):Hide();
		end
	end
end

function AdventureNoteBtn_OnClick()
    if LayoutEditMode then LayoutEdit_Select("AdventureNoteBtn") return end

    if getglobal("AdventureNoteFrame"):IsShown() then
        getglobal("AdventureNoteFrame"):Hide();
    else
        getglobal("AdventureNoteFrame"):Show();
    end
end


function PlayAdventureNoteBtnCanShow()
	
	if CurWorld:isGameMakerRunMode() or CurWorld:isFreeMode() then
		return true;
	else 
		return false;
	end
   
end

function PlayAchievementBtnCanShow()
	if CurWorld:isCreativeMode() then
		return false;
	end

	if CurWorld:isExtremityMode() then
		return false;
	end

	if CurWorld:isCreateRunMode() then
		return false;
	end

	if CurWorld:isGameMakerMode() then
		return false;
	end

	if CurWorld:isGameMakerRunMode() then
		return false;
	end
    
	if CurWorld:isFreeMode() then
		return false;
	end

	local worldDesc = AccountManager:findWorldDesc(CurWorld:getOWID());
	if worldDesc ~= nil and worldDesc.realowneruin ~= AccountManager:getUin() then
		return false;
	end

	return true;
end

local ScreenEffectFrameLoopShow = false;
local ScreenEffectFrameAlphaIncSpeed = 0.2;
function ScreenEffect_OnUpdate()
	if getglobal("ScreenEffectFrame"):IsShown() then
		local alpha = getglobal("ScreenEffectFrameBkg"):GetBlendAlpha() - ScreenEffectFrameAlphaIncSpeed;
		if ScreenEffectFrameLoopShow then			
			if alpha < 0.05 then
				alpha = 0.05;
				ScreenEffectFrameAlphaIncSpeed = 0-ScreenEffectFrameAlphaIncSpeed;
			elseif alpha > 0.95 then
				alpha = 0.95;
				ScreenEffectFrameAlphaIncSpeed = 0-ScreenEffectFrameAlphaIncSpeed;
			end
		else
			if alpha < 0 then
				alpha = 0;
				getglobal("ScreenEffectFrame"):Hide();
			end
		end

		getglobal("ScreenEffectFrameBkg"):SetBlendAlpha(alpha);
	end
end

function ShowScreenEffect(type, isLoop, incSpeed)
	if not getglobal("ScreenEffectFrame"):IsShown() then
		if isLoop ~= nil then
			ScreenEffectFrameLoopShow = isLoop;
		else
			ScreenEffectFrameLoopShow = false;
		end

		if incSpeed then
			ScreenEffectFrameAlphaIncSpeed = incSpeed;
		else
			ScreenEffectFrameAlphaIncSpeed = 0.2;
		end

		if type == 1 then
			--getglobal("ScreenEffectFrameBkg"):SetTexture("ui/mobile/texture/bigtex_comm/speedline.png");
			getglobal("ScreenEffectFrameBkg"):SetTextureHuiresXml("ui/mobile/texture/uitex.xml");
			getglobal("ScreenEffectFrameBkg"):SetTexUV("speedline.png");
		elseif type == 2 then
			--getglobal("ScreenEffectFrameBkg"):SetTexture("ui/mobile/texture/bigtex_comm/powerline.png");
			getglobal("ScreenEffectFrameBkg"):SetTextureHuiresXml("ui/mobile/texture/uitex.xml");
			getglobal("ScreenEffectFrameBkg"):SetTexUV("powerline.png");
		elseif type == 3 then
			getglobal("ScreenEffectFrameBkg"):SetTexture("ui/mobile/texture/bigtex_comm/fog.png");
			--getglobal("ScreenEffectFrameBkg"):SetTextureHuiresXml("ui/mobile/texture/uitex.xml");
			--getglobal("ScreenEffectFrameBkg"):SetTexUV("fog.png");
		end

		getglobal("ScreenEffectFrameBkg"):SetBlendAlpha(1.0);
		getglobal("ScreenEffectFrame"):Show();	
	end
end

function InitScreenEffect()
	getglobal("ScreenEffectFrame"):Hide();
end

function ViewModeChange()
	--锁定俯视角箭头
	if CurMainPlayer:getViewMode() ~= 3 then	
		getglobal("OverLookArrowFrame"):Hide();
	elseif not getglobal("OverLookArrowFrame"):IsShown() then
		getglobal("OverLookArrowFrame"):Show();
	end
end

function OverLookArrowFrame_OnUpdate()
	if CurMainPlayer then
		local angle = CurMainPlayer:getOverLookAngleToScreen();
		getglobal("OverLookArrowFrameBkg"):SetAngle(angle);
	end
end
-----------------------------------------------------TaskTrackFrame---------------------------------------------
function TaskTrackFrame_OnShow()
end

function TaskTrackFrame_OnClick()
	if not getglobal("AchievementFrame"):IsShown() then
		getglobal("AchievementFrame"):Show();
	end
	local achievementId = AchievementMgr:getCurTrackID();
	UpdateAchievementFrameById(achievementId);
end

--获取当前执行的主线任务ID
function GetCurMainTaskId()
	local t_MainTask = {1000,1001,1003,1006,1008,1009,1010,1012,1014,1015,1016,1017,1018,1022,1023,1024,1025,1138,1139,1040,1041,1042,1172,1173,1143};
	for i=1,#(t_MainTask) do
		local achievementId = t_MainTask[i];
		local achievementDef = AchievementMgr:getAchievementDef(achievementId);
		if achievementDef ~= nil and 2 == achievementDef.Group then	--主线任务
			if AchievementMgr:getAchievementState(achievementDef.ID) == ACTIVATE_UNCOMPLETE then
				local num = achievementDef.GoalNum;
				local arryNum = AchievementMgr:getAchievementArryNum(achievementDef.ID);
				if arryNum < num then	
					return achievementDef.ID;
				end				
			end
		end
	end

	return 0;
end

function UpdateTaskTrackFrame()
	local achievementId = AchievementMgr:getCurTrackID();
	local achievementDef = DefMgr:getAchievementDef(achievementId);
	local TaskTrackFrame = getglobal("TaskTrackFrame")
	if achievementId > 0 and achievementDef ~= nil then
		TaskTrackFrame:Show();	
		local num = achievementDef.GoalNum;
		local arryNum = AchievementMgr:getAchievementArryNum(achievementDef.ID);
		local szText = achievementDef.TrackDesc.."#n("..arryNum.."/"..num..")";
		if arryNum >= num then	
		--	szText = achievementDef.TrackDesc.."#n(已完成)";
		--	getglobal("AchievementFinishTipsFrame"):Show();
		end
		getglobal("TaskTrackFrameDesc"):SetText(szText, 255, 255, 255);

		SetItemIcon(getglobal("TaskTrackFrameIcon"), achievementDef.IconID);
	else
		TaskTrackFrame:Show();
	end
end

function SetSightingTelescopeFrame(visible)
    local set_btn = getglobal("SetSightingTelescopeBtn")

    if ClientMgr:isMobile() and CurMainPlayer:hasSightingTelescope() then
        set_btn:Show()
    else
        set_btn:Hide()
    end
end

function SetSightingTelescopeFrame_OnClick()
    if LayoutEditMode then LayoutEdit_Select("SetSightingTelescopeBtn") return end

    CurMainPlayer:setSightingTelescope();
end

--LLDO:展示击杀信息--------------------------------------------------------------------------------------------
local KillInfoFrameDisplayTime = 0;
local KillInfoFrame_CWKills = 1;
local KillInfoFrame_DescStrID = {6365, 6366, 6367, 6368, 6369, 6370, 6371, 6372, 6373, 6374};
local KillInfoFrame_TeamInfo ={
		{name=748, r=255, g=249, b=235},--白
		{name=713, r=237, g=73, b=22},	--红
		{name=714,r=4, g=255, b=246},	--蓝
		{name=715,r=26, g=238, b=22},	--绿
		{name=716,r=194, g=22, b=237},	--紫
		{name=717,r=237, g=223, b=22},	--黄
		{name=718,r=237, g=144, b=22},	--橙
		};

function KillInfoFrame_OnUpdate()
	KillInfoFrameDisplayTime = KillInfoFrameDisplayTime - arg1
	local bkg = getglobal("KillInfoFrameTxBkg");

	if KillInfoFrameDisplayTime <= 3 then
		Log("KillInfoFrame_OnUpdate: KillInfoFrameDisplayTime = " .. KillInfoFrameDisplayTime);

		local alpha1 = bkg:GetBlendAlpha();
		alpha1 = alpha1 - 0.25*arg1/3;
		if alpha1 < 0 then
			alpha1 = 0;
		end
	
		bkg:SetBlendAlpha(alpha1);

		if KillInfoFrameDisplayTime <= 0 then
			this:Hide();
			bkg:SetBlendAlpha(0.25);
		end
	end
end

function ShowKillInfoFrame(beKillUin, CWKills)
	--beKillUin:被击杀者的uin, CWKills:连杀数量
	Log("ShowKillInfoFrame:");
	Log("beKillUin = " .. beKillUin);
	Log("CWKills = " .. CWKills);

	local myUin = GetMyUin();
	local otherUin = beKillUin;
	KillInfoFrame_CWKills = CWKills or 1;

	--拉取自己个人信息。
	KillInfoFrame_GetProfile(myUin, Resp_ShowKillInfoFrame_GetMyProfile, otherUin);
end

--获取击杀用户信息
-- function KillInfoFrame_GetPlayerInfo(myUin, otherUin, CWKills)
-- 	if myUin and otherUin and CWKills then
-- 		Log("KillInfoFrame_GetPlayerInfo:");
-- 		Log("myUin = " .. myUin .. ", otherUin = " .. otherUin .. ", CWKills = " .. CWKills);

-- 		if AccountManager.other_baseinfo then
-- 			local errCode1, myBaseInfo = AccountManager:other_baseinfo(myUin);
-- 			var_dump(myBaseInfo);
-- 			local errCode2, otherBaseInfo = AccountManager:other_baseinfo(otherUin);

-- 			if errCode1 and errCode2 and errCode1 == 0 and errCode2 == 0 then
-- 				var_dump(myBaseInfo);
-- 				var_dump(otherBaseInfo);

-- 				--1. 设置头像
-- 				KillInfoFrame_SetHead(myUin, "KillInfoFrameOtherHead", myBaseInfo);
-- 				KillInfoFrame_SetHead(otherUin, "KillInfoFrameMyHead", otherBaseInfo);
-- 			end
-- 		end
-- 	end
-- end

--拉取个人信息
g_KillInfoFrame_AllProfile = {};

--开房间或加入房间的时候, 将g_KillInfoFrame_AllProfile清空
function KillInfoFrame_InitProfile()
	g_KillInfoFrame_AllProfile = nil;
	g_KillInfoFrame_AllProfile = {};
end

function KillInfoFrame_GetProfile(_op_uin, _callback, _userdata)
	local uin_ = _op_uin;
	local url_ = g_http_root_map .. 'miniw/profile?act=getProfile&op_uin=' .. uin_.. '&' .. 'fast=110' .. '&' .. http_getS1Map();
	Log( "url_ = "..url_ );

	if _callback then
		--如果个人信息已经有了, 则不用重复拉取?????????????????
		local data = {userdata = _userdata, bFlag = false, otherUin = _op_uin};
		if g_KillInfoFrame_AllProfile and #g_KillInfoFrame_AllProfile > 0 then
			for i = 1, #g_KillInfoFrame_AllProfile do
				if _op_uin == g_KillInfoFrame_AllProfile[i].profile.uin then
					data.bFlag = true;	--已经存在.
					Log("KillInfoFrame_GetProfile: Have Existed!!!uin = " .. _op_uin);
					_callback(g_KillInfoFrame_AllProfile[i], data);				
					return;
				end
			end
		end

		ns_http.func.rpc( url_, _callback, data);
	end
end

--拉取自己个人信息回调
function Resp_ShowKillInfoFrame_GetMyProfile(ret, data)
	Log("Resp_ShowKillInfoFrame_GetMyProfileInfo:");
	--data = {userdata = _userdata, bFlag = true};
	local bFlag = data.bFlag;
	local _otherUin = data.userdata;

	if ret and ret.ret == 0 and ret.profile then
		Log("_otherUin = " .. _otherUin);
		if bFlag == false then
			--不存在, 存入全局变量中.
			Log("LLLOG:Don`t Existed !!");
			table.insert(g_KillInfoFrame_AllProfile, ret);
		end

		--拉取自己的信息成功, 再拉取别人的.
		KillInfoFrame_GetProfile(_otherUin, Resp_ShowKillInfoFrame_GetOtherProfile, ret);
	end
end

--拉取被杀者的个人信息回调
function Resp_ShowKillInfoFrame_GetOtherProfile(ret, data)
	Log("Resp_ShowKillInfoFrame_GetOtherProfile:");
	--data = {userdata = _userdata, bFlag = true};
	local myRet = data.userdata;
	local bFlag = data.bFlag;
	local otherUin = data.otherUin;

	local killinfoFrame = getglobal("KillInfoFrame");
	local myName = getglobal("KillInfoFrameMyName");
	local otherName = getglobal("KillInfoFrameOtherName");

	if ret and ret.ret == 0 and ret.profile then
		Log("myRet:");
		var_dump(myRet);
		Log("ret:");
		var_dump(ret.profile);

		if bFlag == false then
			--不存在, 存入全局变量中.
			Log("LLLOG:Don`t Existed !!");
			table.insert(g_KillInfoFrame_AllProfile, ret);
		end
		--var_dump(g_KillInfoFrame_AllProfile);

		if killinfoFrame:IsShown() then
			killinfoFrame:Hide()
		end
		killinfoFrame:Show();
		KillInfoFrameDisplayTime = 5.0;

		--拉取玩家信息, 参考函数:UpdateBattleInfo();
		local num = ClientCurGame:getNumPlayerBriefInfo();
		local myBriefInfo = ClientCurGame:getPlayerBriefInfo(-1);	--自己
		local otherBriefInfo = nil;
		for i=1, num do
			otherBriefInfo = ClientCurGame:getPlayerBriefInfo(i-1);
			if otherBriefInfo.uin == otherUin then
				break;
			end
		end

		--1. 名字
		local myNameStr = myRet.profile.RoleInfo.NickName or "";
		local otherNameStr = ret.profile.RoleInfo.NickName or "";
		KillInfoFrame_SetName("KillInfoFrameMyName", myNameStr, myBriefInfo.teamid + 1);
		KillInfoFrame_SetName("KillInfoFrameOtherName", otherNameStr, otherBriefInfo.teamid + 1);

		--2. 头像
		KillInfoFrame_SetHead(ret.profile.uin, "KillInfoFrameOtherHead", ret);
		KillInfoFrame_SetHead(GetMyUin(), "KillInfoFrameMyHead", myRet);

		--3. 击杀描述
		local descObj = getglobal("KillInfoFrameDesc");
		local strDesc = "";
		if KillInfoFrame_CWKills <= #KillInfoFrame_DescStrID then
			strDesc = GetS(KillInfoFrame_DescStrID[KillInfoFrame_CWKills]);
		else
			strDesc = GetS(KillInfoFrame_DescStrID[#KillInfoFrame_DescStrID]);
		end
		descObj:SetText(strDesc);
	end
end

--设置头像
function KillInfoFrame_SetHead(uin, strHeadBtn, ret)
	local uin = ret.profile.uin or uin or 1;
	local model = ret.profile.RoleInfo.Model or 0;
	local skinid = ret.profile.RoleInfo.SkinID or 0;
	local strHeadIcon = strHeadBtn .. "Icon";
	local strHeadFrame = strHeadBtn .. "IconFrame"
	local headObj = getglobal(strHeadIcon);


	if ret.profile.header and ret.profile.header.url then
		SetUserHeadIconByUrl(ret.profile.header.url, ret.profile.header.checked, uin, headObj);
	else
		headObj:SetTexture("ui/roleicons/"..GetHeadIconIndex( model, skinid )..".png");
	end
	--头像框
	changeHeadFrameTxtPic( (ret.profile.head_frame_id or 1) , strHeadFrame);
end

--设置名字
function KillInfoFrame_SetName(nameUi, nameStr, teamId)
	Log("KillInfoFrame_SetName: nameStr = " .. nameStr .. ", teamId = " .. teamId);
	local nameObj = getglobal(nameUi);
	nameObj:SetText(nameStr);
	nameObj:SetTextColor(KillInfoFrame_TeamInfo[teamId].r, KillInfoFrame_TeamInfo[teamId].g, KillInfoFrame_TeamInfo[teamId].b);
end

--LLDO:展示击杀信息:end--------------------------------------------------------------------------------------------

function GasInfo_OnLoad()
	this:RegisterEvent("GE_SYNC_GAS_TIME");
	this:RegisterEvent("GE_SYNC_PLAYER_NUM");
end

function GasInfo_OnEvent()
    local ge = GameEventQue:getCurEvent();
    local gasframe = getglobal("GasInfo")

    --检查是否显示
    if CurWorld ~= nil and CurWorld:isGameMakerRunMode() then
        local curOpId, val = 0, 0;
        curOpId, val = CurWorld:getRuleOptionID(35, curOpId, val);
        if not val then
            gasframe:Hide()
            return
        end
    else
        gasframe:Hide()
        return
    end    

    gasframe:Show()

    if arg1 == "GE_SYNC_GAS_TIME" then
        local stage = ge.body.gastimeinfo.stage;
        local cur_t = ge.body.gastimeinfo.cur_time;
        local beg_t = ge.body.gastimeinfo.beg_time;
        local end_t = ge.body.gastimeinfo.end_time;

        --设置时间标题
        if stage == 1 then
            getglobal("GasInfoTimeTitle"):SetText(GetS(8011))
        elseif stage == 2 then        
            getglobal("GasInfoTimeTitle"):SetText(GetS(8012))
        elseif stage == 3 then        
            getglobal("GasInfoTimeTitle"):SetText(GetS(8015))
	elseif stage == 4 then       
		getglobal("GasInfoTimeTitle"):SetText(GetS(8019))
	elseif stage == 5 then
		getglobal("GasInfoTimeTitle"):SetText(GetS(8020));
		getglobal("GasInfoTime"):SetText("");
        end

        --设置时间和进度条
	if stage ~= 5 then
		local s, m;
		local ratio;
		s = end_t - cur_t;
		ratio = s / (end_t - beg_t)
		if s >= 0 then
		    m = math.floor(s/60);
		    s = s - m*60;

		    getglobal("GasInfoTime"):SetText(m..":"..s)
		    --getglobal("GasInfoRemainTime"):SetWidth(getglobal("GasInfoFullTime"):GetWidth()*ratio);
		end
	end
    elseif arg1 == "GE_SYNC_PLAYER_NUM" then
        local alive = ge.body.playerinfo.alive;
        local all = ge.body.playerinfo.all;

        getglobal("GasInfoPlayerNumber"):SetText(alive.."/"..all)
    end
end

function GasInfo_OnUpdate()
    local gasframe = getglobal("GasInfo")

    --检查是否显示
    if CurWorld == nil or not CurWorld:isGameMakerRunMode() then
        gasframe:Hide()
    end    

end



--LLDO:小鸡坐骑能量条--------------------------------------------------------------------------------------------
function ChickenEnergyFrame_OnUpdate()

	local ride = CurMainPlayer:getRidingHorse();
	if ride == nil then
	   return;
	end
	
	local energy = ride:getEnergy();
	local isFatigue = ride:isTired();
	
	local energyBar = getglobal("ChickenEnergyFrameBar");
	if not isFatigue then
		energyBar:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
		energyBar:SetTexUV("zq_jindu.png");

		if ClientMgr:isMobile() then
			energyBar:SetSize(energy*2.46,13);
		else
			energyBar:SetSize(energy*1.66,13);
		end
	else
		energyBar:SetTextureHuiresXml("ui/mobile/texture/uitex4.xml");
		energyBar:SetTexUV("sjb_jindu.png");
		
		if ClientMgr:isMobile() then
			energyBar:SetSize(energy*2.46,13);
		else
			energyBar:SetSize(energy*1.66,13);
		end
	end
end



--人物动作表情
function CharacterActionBtn_OnClick()
	
	if getglobal("CharacterActionFrame"):IsShown() then
		getglobal("ActionLibraryFrame"):Hide();
		getglobal("CharacterActionFrame"):Hide();

	else
		getglobal("CharacterActionFrame"):Show();

	end
end

function MyButton_OnClick()
    if LayoutEditMode then
        -- 编辑模式下，点自己就是选中自己
        LayoutEdit_Select("PlayMainFrameMyButtonBtn")
    else
        LayoutEdit_Open()
    end
end