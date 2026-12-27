curSelectGridIndex = -1;

function CancelOperateUI(level)
	local chatinput = getglobal("ChatInputFrame")
	if chatinput:IsShown() then
		chatinput:Hide()
		return true
	end

	local craftframe = getglobal("CraftingTableFrame");
	if craftframe:IsShown() then
		craftframe:Hide();
		return true
	end

	local FurnaceFrame = getglobal("FurnaceFrame");
	if FurnaceFrame:IsShown() then
		FurnaceFrame:Hide();
		return true
	end

	local bpframe = getglobal("BackpackFrame");
	if bpframe:IsShown() then
		bpframe:Hide();
		return true
	end

	local StorageBoxFrame = getglobal("StorageBoxFrame");
	if StorageBoxFrame:IsShown() then
		StorageBoxFrame:Hide()
		return true
	end

	return false
end

function AccelKey_Backpack()
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
	if ClientCurGame:isInGame() then
		if CurMainPlayer:isInSpectatorMode() == true then
			return;
		end
		if ClientCurGame:isOperateUI() then
			if CancelOperateUI(0) then 
			end
		end
		if CurWorld:isGodMode() then
			local CreateBackpackFrame = getglobal("CreateBackpackFrame")
			if CreateBackpackFrame:IsShown() then
				CreateBackpackFrame:Hide();
			else
				CreateBackpackFrame:Show();
			end
		else

			if getglobal("RoleAttrFrame"):IsShown() then
				RoleAttrFrameCloseBtn_OnClick()
				--[[
				getglobal("RoleAttrFrame"):Hide();
				getglobal("RoleFrame"):Hide();
				getglobal("BackpackFrameMakeFrame"):Hide();
				getglobal("EnchantFrame"):Hide();
				]]
			else
				getglobal("RoleAttrFrame"):Show();
				if AccountManager:getCurGuideLevel() == 1 and AccountManager:getCurGuideStep() == 19 then
					FinishNoviceGuideStep(19);
				end
			end
		end
	end
end

function AccelKey_SortBackpack()
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
	if getglobal("RoleAttrFrame"):IsShown() then
		RoleFrameBackpackSortBtn_OnClick();
	elseif getglobal("StorageBoxFrame"):IsShown() then
		StorageBoxFrameTidyBtn_OnClick();
	end
end

--潜行
function AccelKey_Shift()
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
	if CurMainPlayer:getOPWay() ~= 0 then return end

	if CurMainPlayer:getSneaking() then
		CurMainPlayer:setSneaking(false);
		--ShowGameTips(DefMgr:getStringDef(104), 3);
		getglobal("PlayMainFrameSneak"):DisChecked();
	else	
		CurMainPlayer:setSneaking(true);	
		--ShowGameTips(DefMgr:getStringDef(105), 3);
		getglobal("PlayMainFrameSneak"):Checked();
	end	
end

function AccelKey_G()
	Log("AccelKey_G");
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
	if ClientCurGame:isInGame() then
		local player = ClientCurGame:getMainPlayer()
		CurMainPlayer:setCurShortcut(player:getCurShortcut());
		--player:throwItem(player:getCurShortcut()+SHORTCUT_START_INDEX, 1)
		CurMainPlayer:discardItem(player:getCurShortcut()+SHORTCUT_START_INDEX, ClientBackpack:getGridNum(player:getCurShortcut()+SHORTCUT_START_INDEX));
	end
	--[[
	if ClientCurGame:isOperateUI() then
		if CurSelectGridIndex >= 0 then player:throwItem(CurSelectGridIndex, 1) end
	else
		player:throwItem(player:getCurShortcut()+SHORTCUT_START_INDEX, 1)
	end]]
end

function AccelKey_Q()
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
	Log("AccelKey_Q");
	if getglobal("DoluaUIFrame"):IsShown() then
		getglobal("DoluaUIFrame"):Hide();
        DoluaUIFrame_OnHide()
		if ClientCurGame:isInGame() then
			ClientCurGame:setOperateUI(false);
		end
	else
        DoluaUIFrame_OnShow()
		getglobal("DoluaUIFrame"):Show();
		if ClientCurGame:isInGame() then
			ClientCurGame:setOperateUI(true);
		end
	end
end


function AccelKey_Chat()
	if  ClientCurGame:isInGame() then 
		if getglobal("RoomUIFrameCenterChatEdit"):IsShown() then
			UIFrameMgr:setCurEditBox(getglobal("RoomUIFrameCenterChatEdit"));
		elseif not ClientCurGame:isOperateUI() then
			local chatframe = getglobal("ChatInputFrame");
			chatframe:Show();
		end
	end
end

function AccelKey_Slash()
	AccelKey_Chat()
end


function AccelKey_ScreenShot()
	--local filePath = .. 
	SnapshotPC:requestSaveSnapshot();
end

function OnSnapshotForPCFinished(date)
	ClientCurGame:sendChat(GetS(3628).." "..date);
end

function IsHideMainMenuFrames()
	local t_MainMenuFrames = {
					"StoreMsgboxFrame",
					"MessageBoxFrame",
					"BeanConvertFrame",
					"AccountLoginFrame",
					"BindingPhoneEmailFrame",
					"ActivateAccountFrame",
					"FeedBackFrame",
					"NickModifyFrame",
					"GameSetFrame",
					"FriendUIFrame",
					"HomeChestFrameFruitInfo",
					"HomeChestFrameFriend",
					"PokedexFrame",
					"ShareArchiveInfoFrame",
					"ArchiveFilterFrame",
					"RoomFrame",
					"OutGameConfirmFrame",
					}
	
	for i=1, #(t_MainMenuFrames) do
		local frame = getglobal(t_MainMenuFrames[i]);
		if frame:IsShown() then
			if t_MainMenuFrames[i] == "RoomFrame" then
				RoomFrameBackBtn_OnClick();
			else
				frame:Hide();
			end
			
			return true;
		end
	end

	return false;
end

function OnWindowLostFocus()
	if ClientCurGame:isInGame() and not ClientCurGame:isOperateUI() then
		if CurWorld:getOWID() ~= NewbieWorldId then
			--[[
			getglobal("SetMenuFrame"):Show();
			ClientCurGame:setInSetting(true);
			]]
			MessageBox(4, GetS(3784), nil, nil, true);
			getglobal("MessageBoxFrame"):SetClientString( "丢失窗口焦点" );
		end
	end
end

function AccelKey_OEM_3()
	if ShowBallOperateTipsTime > 0 then return end
	
	--如果不是星标模式就退出星标模式
	local sightmode = getglobal("PcGuideKeySightMode");
	if not CurMainPlayer:isSightMode() then
		if getglobal("PcGuideKeyTips"):IsShown() then
			getglobal("PcGuideKeyTips"):Hide();
		end
		--如果动作快捷栏显示，就不显示提示
		if not getglobal("CharacterActionFrame"):IsShown() then
			sightmode:Show();
		end
	else
		sightmode:Hide();
	end		
end

function AccelKey_Escape(isDead)
	if ClientCurGame == nil then
		return;
	end

	--LLDO:录像系统窗口
	VideoRecordEscCloseFrame();
	
	if RecordPkgMgr:isRecordPlaying() then

		return;
	end
	if isDead then
		if getglobal("SetMenuFrame"):IsShown() then
			getglobal("SetMenuFrame"):Hide();
			ClientCurGame:setInSetting(false);
		else
			getglobal("SetMenuFrame"):Show();
			ClientCurGame:setInSetting(true);
		end
		return;
	end

	--LLTODO:关闭交互界面：好友界面
	if getglobal("FriendChatFrame"):IsShown() then
		getglobal("FriendChatFrame"):Hide();
		return;
	end
	
	if getglobal("FriendFrame"):IsShown() then
		getglobal("FriendFrame"):Hide();
		return;
	end




	if ClientCurGame:getName() == "SurviveGame" or ClientCurGame:getName() == "GameSurviveRecord"  then
		if CurWorld:getOWID() == NewbieWorldId then
			PlayMainFrameGuideSkip_OnClick();
		elseif ClientMgr:getGameData("hideui") == 1 then
			AccelKey_HideUIToggle();
			return;
		elseif getglobal("PaletteFrame"):IsShown() then
            getglobal("PaletteFrame"):Hide()
		elseif getglobal("LettersFrame"):IsShown() then
            getglobal("LettersFrame"):Hide()
		elseif getglobal("BattleEndFrame"):IsShown() then
        	--getglobal("SetMenuFrame"):Show();
			--ClientCurGame:setInSetting(true);
			return;
		elseif getglobal("CameraFrame"):IsShown() then
            getglobal("CameraFrame"):Hide()
        elseif getglobal("InstructionParserFrame"):IsShown() then
        	getglobal("InstructionParserFrame"):Hide()
        	if getglobal("MItemTipsFrame"):IsShown() then
        		getglobal("MItemTipsFrame"):Hide()	--隐藏名字框
        	end
        elseif getglobal("SignalParserFrame"):IsShown() then
        	SignalParserFrameCloseBtn_OnClick();
        elseif getglobal("EncryptFrame"):IsShown() then
        	EncryptFrameCloseBtn_OnClick();
		elseif getglobal("SetMenuFrame"):IsShown() then
			getglobal("SetMenuFrame"):Hide()
		  	ClientCurGame:setInSetting(false);
		elseif getglobal("ActionLibraryFrame"):IsShown() then
			getglobal("ActionLibraryFrame"):Hide();
			if not CurMainPlayer:isSightMode() then
				CurMainPlayer:setSightMode(true);
			end
		else
			if ClientCurGame:isOperateUI() then
				if getglobal("RoleFrame"):IsShown() then
					getglobal("RoleFrame"):Hide();
				end

				HideAllFrame(nil, false);				
				getglobal("RoleAttrFrame"):Hide();
				getglobal("BackpackFrameMakeFrame"):Hide();
				getglobal("EnchantFrame"):Hide();
				getglobal("CreateRoomFrame"):Hide();
			else
				--如果不是星标模式就退出星标模式
				if not CurMainPlayer:isSightMode() then
					CurMainPlayer:setSightMode(true);
				else
			   		getglobal("SetMenuFrame"):Show();
			   		ClientCurGame:setInSetting(true);
				end
				getglobal("PcGuideKeySightMode"):Hide();
			end
		end
	elseif ClientCurGame:getName() == "MainMenuStage" then
		if getglobal("SetMenuFrame"):IsShown() then
			getglobal("SetMenuFrame"):Hide()
		else
			if not IsHideMainMenuFrames() then
				getglobal("SetMenuFrame"):Show()
			end 
		end
	end
end

function AccelKey_Space()
	if ClientCurGame:isInGame() and CurWorld:getOWID() == NewbieWorldId then	--新手引导			
		if getglobal("NoviceStoryFrame"):IsShown() then
			ConinuePlot();
		elseif getglobal("GuideHollowShade"):IsShown()then
			GuideHollowShade_OnClick();
		elseif getglobal("PCInstructionsFrame"):IsShown()then
			PCInstructionsFrameContentCloseBtn_OnClick();
		end
	end
end

function AccelKey_Left()
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
	if ClientCurGame:isInGame() and CurWorld:getOWID() == NewbieWorldId then	--新手引导			
		if getglobal("PCInstructionsFrame"):IsShown()then
			PCInstructionsFrameContentLeftBtn_OnClick();
		end
	end
end

function AccelKey_HideUIToggle()
	local state = ClientMgr:getGameData("hideui");
	if state==1 then
		state = 0;
	else
		state = 1;
	end
	
	ClientMgr:setGameData("hideui", state);
	if state == 1 then
		getglobal("GameSetFrame"):Hide();
		HideAllUI();
	elseif state == 0 then
		for i=1, #(t_UIName) do
			local frame = getglobal(t_UIName[i]);
			frame:Show();
		end
		getglobal("GameSetFrame"):Hide();
		getglobal("UIHideFrame"):Hide();
		CurMainPlayer:setUIHide(false);
		if CUR_WORLD_MAPID > 0 then
			if not getglobal("InstanceTaskFrame"):IsShown() then
				getglobal("InstanceTaskFrame"):Show();
			end
		end


	end

	ClientMgr:appalyGameSetData();
end

function AccelKey_Right()
	if ClientCurGame:isInGame() and CurWorld:getOWID() == NewbieWorldId then	--新手引导			
		if getglobal("PCInstructionsFrame"):IsShown()then
			PCInstructionsFrameContentRightBtn_OnClick();
		end
	end
end

function AccelKey_Alt()
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
	if getglobal("MItemTipsFrame"):IsShown() then
		if getglobal("MItemTipsFrameAltTitle"):IsShown() then
			getglobal("MItemTipsFrame"):SetClientID(1);
			UpdateMItemTipsFrameInfo();
		else
			getglobal("MItemTipsFrame"):Hide();
		end
	end
end

function AccelKey_Map()
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
    if getglobal("MapFrame"):IsShown() then 
		getglobal("MapFrame"):Hide();
	else
		CompassOpenMap_OnClick();
	end		
end

function AccelKey_RuleSet()
	if false then
		if getglobal("RuleSetFrame"):IsShown() then
			getglobal("RuleSetFrame"):Hide();
		else
			if getglobal("GongNengFrameRuleSetGNBtn"):IsShown() then
				getglobal("RuleSetFrame"):Show();
			end
		end
	else
		--LLDO:新规则界面
		--"J"键是快捷键
		if getglobal("NewRuleSetFrame"):IsShown() then
			getglobal("NewRuleSetFrame"):Hide();
		else
			if getglobal("GongNengFrameRuleSetGNBtn"):IsShown() then
				getglobal("NewRuleSetFrame"):Show();
			end
		end
	end
end


function AccelKey_Number(n)
	if not ClientCurGame:isInGame() then return end

	local worldDesc = AccountManager:getCurWorldDesc();
	if worldDesc and worldDesc.worldtype == 9 then
		--录像存档
		Log("Is Record Map:");
		if n <= 7 then
			if RecordPkgMgr:isEdit() then
				--编辑模式才可用快捷键1-6
				Log("LLDO: AccelKey_Number: n = " .. n);
				if n == 2 then
				   PreviewVideo = true;
				else
				   press_btn("VideoShortcutItem" .. n);
				end
			else
				if n == 1 then
				   press_btn("VideoHandleFramePlayBtn");
				end
			end

			return;
		end
	end
	
	if ClientCurGame:isOperateUI() then
		if CurSelectGridIndex < 0 then return end
		
		srcindex = n-1+SHORTCUT_START_INDEX
		if getglobal("CreateBackpackFrame"):IsShown() then
			local itemId = CurSelectGridIndex + 1;
			local itemDef = DefMgr:getItemDef(itemId);
			if itemDef.UnlockFlag > 0 and not AccountManager:getAccountData():isItemUnlock(itemDef.UnlockFlag) then
				ShowGameTips(DefMgr:getStringDef(390), 3);
				return;
			end

			CurMainPlayer:setItem(itemId, srcindex);
			SwapBlinkBtnName = "CreateBackpackFrameShortcutGrid"..n;
		elseif getglobal("RoleFrame"):IsShown() then
			srcnum = ClientBackpack:getGridNum(srcindex)
		
			if srcnum >0 or ClientBackpack:getGridNum(CurSelectGridIndex) > 0 then
				if srcnum > 0 and IsGridIndexType(CurSelectGridIndex, EQUIP_START_INDEX) and not CanPutEquipItem(srcindex, CurSelectGridIndex) then
					return false
				end
				CurMainPlayer:swapItem(srcindex, CurSelectGridIndex)
			end
			CurSelectGridIndex = -1;
		end

		if getglobal("MItemTipsFrame"):IsShown() then
			getglobal("MItemTipsFrame"):Hide();
		end
	else
		if CurMainPlayer:isInSpectatorMode() == true then
			if n == 1 then
				SpectatorLastPlayerBtn_OnClick();
			elseif n == 2 then
				SpectatorNextPlayerBtn_OnClick();
			elseif n == 3 and (ClientCurGame:getRuleOptionVal(41) == 2 or CurMainPlayer:getSpectatorMode() == 2)then
				SpectatorSwitchTypeBtn_OnClick();
			end
		else
			CurMainPlayer:setCurShortcut(n-1)

			if CurWorld:getOWID() == NewbieWorldId and  n == 1 then
				CheckNoviceGuideProcess();
			end
		end
	end
end

function AccelKey_Num0()
	AccelKey_Number(10)	
end
function AccelKey_Num1()
	AccelKey_Number(1)
end
function AccelKey_Num2()
	AccelKey_Number(2)
end
function AccelKey_Num3()
	AccelKey_Number(3)
end
function AccelKey_Num4()
	AccelKey_Number(4)
end
function AccelKey_Num5()
	AccelKey_Number(5)
end
function AccelKey_Num6()
	AccelKey_Number(6)
end
function AccelKey_Num7()
	AccelKey_Number(7)
end
function AccelKey_Num8()
	AccelKey_Number(8)
end
function AccelKey_Num9()
	AccelKey_Number(9)
end

function AccelKey_MicSwitch()
	if ClientMgr:getVersionParamInt("GVoiceSDKEnabled", 1) == 1 then
		if GVoiceMgr:isJoinRoom() then
			GVoiceMicSwitch();
		else
			GVoiceJoinRoomBtn_OnClick();
		end
	end
end

function AccelKey_SpeakerSwitch()
	if GVoiceMgr:isJoinRoom() and ClientMgr:getVersionParamInt("GVoiceSDKEnabled", 1) == 1 then
		GVoiceSpeakerSwitch();
	end
end

---- 动态刷新一个xml或者lua文件--------------------------------
---- 这里的改动只会在PC版本下生效
---- 对其他手机版本无影响，对PC版本也是安全的



g_fresh_file = {};        -- 放到了 ui/accelkeysF12.toc 文件中

g_fresh_time = 0;

function AccelKey_F12()
	refresh_xml_or_lua();
end



--按F11切换全屏
function AccelKey_F11()
	if ClientMgr:isFullscreen() then
		getglobal("QQGameLogoFrame"):Hide();
		ClientMgr:setFullscreen(false);
	else
		if ClientMgr:getApiId() == 101 or ClientMgr:getApiId() == 116 then
			getglobal("QQGameLogoFrame"):Show();
		end
		ClientMgr:setFullscreen(true);
	end
end

function AccelKey_KeyDescription()

end

--新手引导帮助/键位图
function AccelKey_F1()
	if CurWorld == nil then
		if getglobal("KeyDescriptionFrame"):IsShown() then
			getglobal("KeyDescriptionFrame"):Hide();
		else
			getglobal("KeyDescriptionFrame"):Show();
		end
	else
		if CurWorld:getOWID() == NewbieWorldId then
			--统计
			statisticsGameEvent(901, '%s', 'F3_NoviceGuideOnClick',"save",true);

			if getglobal("PCInstructionsFrameContent"):IsShown() then
				PCInstructionsFrameContentCloseBtn_OnClick();
			else
				getglobal("PCInstructionsFrameContent"):Show();
			end
		else
			if getglobal("KeyDescriptionFrame"):IsShown() then
				getglobal("KeyDescriptionFrame"):Hide();
			else
				getglobal("KeyDescriptionFrame"):Show();
			end
		end
	end
	
end

--开始/停止录像
function AccelKey_F2()
	Log("AccelKey_F2:");
	if getglobal("GongNengFrameStartRecordBtn"):IsShown() then
		local worldDesc = AccountManager:getCurWorldDesc();
		if worldDesc and worldDesc.worldtype ~= 9 then
			--非录像存档
			GongNengFrameVideoRecordBtn_OnClick();
		end
	end
end

function AccelKey_PlayerList()
--	MultiPlayerInfoSwitch_OnClick();
end

function AccelKey_Store()
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
	Log("LLLOG: AccelKey_Store:");
	GongNengFrameStoreGNBtn_OnClick();
end

function AccelKey_StoreSkin()
	Log("LLLOG: AccelKey_StoreSkin: O : Skin: 皮肤");
	if not getglobal("NewStoreFrameSkin"):IsShown() then
		getglobal("HomeChestFrame"):Hide();
		GongNengFrameStoreGNBtn_OnClick();
		--StoreFrameSkinBtn_OnClick();
		NewStoreFrameSkin_OpenMySkin();
	else
		StoreFrameBackBtn_OnClick();
	end
end

function AccelKey_StoreInventory()
	Log("LLLOG: AccelKey_StoreInventory: I : Stash: 仓库");
	if not getglobal("StoreFrameStash"):IsShown() then
		getglobal("HomeChestFrame"):Hide();
		getglobal("ActivityFrame"):Hide();
		getglobal("MarketActivityFrame"):Hide();
		getglobal("MailFrame"):Hide();
		--Show2HomeChestFrame = true;
		GongNengFrameStoreGNBtn_OnClick();--打开仓库界面
		--StoreFrameStashBtn_OnClick();
		NewStoreFrameStashBtn_OnClick();
	else
		StoreFrameBackBtn_OnClick();
	end
end

function AccelKey_StoreChargeMoney()
	Log("LLLOG: AccelKey_StoreChargeMoney: P : Buy MiniBean: 迷你币");
	--GongNengFrameStoreGNBtn_OnClick();
	--StoreFrameRoleBtn_OnClick();
	if not getglobal("StoreFrameMiniCoin"):IsShown() then
		getglobal("HomeChestFrame"):Hide();	
		GongNengFrameStoreGNBtn_OnClick();--打开迷你币购买界面
		--StoreFrameMiniCoinBtn_OnClick();
		--LLDO新商城, 迷你币界面
		NewStoreFrameTopMyMiniCoin_OnClick();
	else
		StoreFrameBackBtn_OnClick();
	end
end

function AccelKey_Friends()
	if getglobal("RoomUIFrame"):IsShown() then
			getglobal("RoomUIFrame"):Hide();
	elseif getglobal("FriendUIFrame"):IsShown() then 
		getglobal("FriendUIFrame"):Hide();
	elseif getglobal("FriendFrame"):IsShown() then
		--LLTODO:关闭好友界面
		getglobal("FriendFrame"):Hide();
	else
		InteractiveBtn_OnClick();
	end
end

function AccelKey_Mount()
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
	if AccountManager:getAccountData():getHorseNum() > 0 then
		AccRideCallBtn_OnClick();
	end
end

function AccelKey_Battle()
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
	if getglobal("BattleBtn"):IsShown() then
		if getglobal("BattleFrame"):IsShown() then
			getglobal("BattleFrame"):Hide();
		else
			getglobal("BattleFrame"):Show();
		end
	end
end

function AccelKey_BuffStatus()
	if RecordPkgMgr:isRecordPlaying() then
	   return;
	end
	local num = MainPlayerAttrib:getBuffNum();
	if num > 0 then
		local BuffFrame = getglobal("BuffFrame")
		if BuffFrame:IsShown() then
			BuffFrame:Hide();
		else
			BuffFrame:Show();
		end
	end
end

function AccelKey_Achievement()
	if  PlayAdventureNoteBtnCanShow() then 
		AdventureNoteBtn_OnClick();
	end

	if PlayAchievementBtnCanShow() then
		PlayAchievementBtn_OnClick();
	end
end


g_loaded_list = {}
--检查一个xml文件是否已经加载
function checkLoadOnce( xml_file_name )
	if 	g_loaded_list[xml_file_name] then
		--已经加载
	else
		gFunc_reloadXML( xml_file_name );
		g_loaded_list[xml_file_name] = 1;
	end		
end


function refresh_xml_or_lua()
	Log( "call refresh_xml_or_lua" );


	g_fresh_file = {};
	
	local file = io.open("res/ui/accelkeysF12.toc", "r");
    assert(file);
	for line in file:lines() do
    	Log(line);
    	Log( string.sub(line,1,2) );
    	
    	if  string.sub(line,1,2) == "--" then
    		--是注释
    	elseif  string.find( line, ".xml") == nil and  string.find( line, ".lua") == nil then
			--非xml和lua
    	else
    	    table.insert( g_fresh_file, line );
    	end
    	
	end
	file:close();


	if g_fresh_file and #g_fresh_file>0 then
		--(1)重新加载一个XML文件，和其包含的lua文件			
		for i=1, #g_fresh_file do
			if string.find(g_fresh_file[i], "luascript/survivegameconfig.lua") then
				gFunc_reloadLUA( g_fresh_file[i] );
				ApplySurviveGameConfig();
			else
				gFunc_reloadXML( g_fresh_file[i] );
			end		
		end
	end



	--(2)重新加载一个lua文件，几乎不会被用到
	--gFunc_reloadLUA( "ui/mobile/xxxxx.lua" );	
	--RuleFrame_OnLoad();
	--RuleOptionFrame_OnLoad();	d
	
	
	--(3)加载TOC，重加载所有的xml和lua，非常慢，也容易出错，不推荐
	--gFunc_reloadGameUI();
	--getglobal("LoginScreenFrame"):Hide();			
end


-- 每秒自动加载
function auto_refresh_xml( file_name )
	g_fresh_file = file_name;
	if ( os.time() > g_fresh_time ) then
		g_fresh_time = os.time()
		gFunc_reloadXML( g_fresh_file );
	end
end



function AccelKey_CtrlNum1()
	AccelKey_CtrlNumber(1);
end
function AccelKey_CtrlNum2()
	AccelKey_CtrlNumber(2);
end
function AccelKey_CtrlNum3()
	AccelKey_CtrlNumber(3);
end
function AccelKey_CtrlNum4()
	AccelKey_CtrlNumber(4);
end
function AccelKey_CtrlNum5()
	AccelKey_CtrlNumber(5);
end
function AccelKey_CtrlNum6()
	AccelKey_CtrlNumber(6);
end
function AccelKey_CtrlNum7()
	AccelKey_CtrlNumber(7);
end
function AccelKey_CtrlNum8()
	AccelKey_CtrlNumber(8);
end

function AccelKey_CtrlNumber(n)
	print("ctrl+",n)
	PlayActionExpression(n)
end


function AccelKey_X()
	--展开动作栏
	CharacterActionBtn_OnClick();
	if getglobal("CharacterActionFrame"):IsShown() then
		CurMainPlayer:setSightMode(false);
	else
		CurMainPlayer:setSightMode(true);
	end
end
