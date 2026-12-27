-------------动态刷新一个xml或者lua文件--------------------
-------------此功能已经移到accelkeys.xml文件中-------------	



-----------------------------------------------------------------------
t_DefaultSetData = {configure=2, view=1, peacemodel=0, volume=80, musicopen=1, soundopen=1, voiceopen=1, sensitivity=50,
			reversalY=0, lefthanded=0, sight=0, autojump=1, radarSteering=0,camerashake=1,screenbright=0, view_distance=2, fog=0,treeshape=1, vibrate=1,
			classical=0, rocker=1, reflect=0, shadow=0,
			}
t_HighterSetData 	= {view_distance=3,};
t_MediumSetData 	= {view_distance=2,};
t_LowSetData 		= {view_distance=1,};

--改名卡
g_ChangeNameCard 	= {
	callback = nil,
};

local limit_fps_config = {
	PC_LIMIT_ON = 80,
	PC_LIMIT_OFF = 760,
	MOBILE_LIMIT_ON = 30,
	MOBILE_LIMIT_OFF = 50,
}

function GetPCLimitOn()
	return limit_fps_config.PC_LIMIT_ON
end

function GetPCLimitOff()
	return limit_fps_config.PC_LIMIT_OFF
end

function GetMobileLimitOn()
	return limit_fps_config.MOBILE_LIMIT_ON
end

function GetMobileLimitOff()
	return limit_fps_config.MOBILE_LIMIT_OFF
end

---------------------------------------SetMenuFrame---------------------------------------------------------
function CanChangeGameMode()
	if not CurWorld:isCreativeMode() and not CurWorld:isCreateRunMode() 
	   and not CurWorld:isGameMakerMode() and not CurWorld:isGameMakerRunMode() then 			
		return false;
	end

	if AccountManager:getMultiPlayer() > 0 then	--房间
		return false;
	end

	local worldDesc = AccountManager:findWorldDesc(CurWorld:getOWID());
	if worldDesc ~= nil and worldDesc.realowneruin ~= 0 and worldDesc.owneruin ~= worldDesc.realowneruin then --下载的存档
		return false;
	end

	return true;
end

function CanShowScreenShot()
	return true;
end

function CanShowLeftSet()
	local gameType = AccountManager:getMultiPlayer();
	if gameType == 2 then
		return false;
	end

	return true;
end

local SetMenuFrame_LayoutButtons = {
	"SetMenuFrameContinueBtn",
	"SetMenuFrameContinueBtn2",
	"SetMenuFrameGameSetBtn",
	"SetMenuFrameGameSetBtn2",
	"SetMenuFrameGotoQQForum",
	"SetMenuFrameGotoQQForum2",
	"SetMenuFrameFeedBackBtn",
	"SetMenuFrameFeedBackBtn2",
	"SetMenuFrameMainMenuBtn",
	"SetMenuFrameGameEndBtn",
};

function SetMenuFrame_OnClick()
	getglobal("SetMenuFrame"):Hide();
end

function SetMenuFrame_OnShow()
	SetArchiveDealMsg(false);
	local result = GameSnapshot(true);

	local SetMenuFrameChenDi = getglobal("SetMenuFrameChenDi")
	local SetMenuFrameGameEndBtn = getglobal("SetMenuFrameGameEndBtn")
	--LLTODO:继续游戏按钮
	local SetMenuFrameGameContinueBtn = getglobal("SetMenuFrameGameContinueBtn")
	local SetMenuFrameMainMenuBtn = getglobal("SetMenuFrameMainMenuBtn")
	local leftSet = getglobal("SetMenuFrameLeftSetFrame");
	local buttonDesc = getglobal("SetMenuFrameButtonDesc");

	if ClientCurGame:isInGame() then
		SetMenuFrameGameEndBtn:Hide();
		SetMenuFrameGameContinueBtn:Hide();
		SetMenuFrameMainMenuBtn:Show();
		getglobal("SetMenuFrameAccountSetBtnNormal"):SetGray(true);

		if CanShowLeftSet() then
			SetMenuFrameChenDi:SetPoint("left", "SetMenuFrame", "center", -100, 0);
			leftSet:Show();		 	

			if result == 'no_thumb' then	
				local huires = Snapshot:getSnapshotTexture(99);
				getglobal("ScreenShotFramePic"):SetTextureHuires(huires);
			else
				local huires = Snapshot:getSnapshotTexture(CurWorld:getOWID());
				getglobal("ScreenShotFramePic"):SetTextureHuires(huires);
			end
			--[[
			if AccountManager:isOWSnapLocked(CurWorld:getOWID()) then
				local huires = Snapshot:getSnapshotTexture(CurWorld:getOWID());
				getglobal("ScreenShotFramePic"):SetTextureHuires(huires);
				getglobal("ScreenShotFrameLockChecked"):Show();
			else
				local huires = Snapshot:getSnapshotTexture(99);
				getglobal("ScreenShotFramePic"):SetTextureHuires(huires);
				getglobal("ScreenShotFrameLockChecked"):Hide();
			end	
			]]

			local modeBtn = getglobal("SetMenuFrameLeftSetFrameChangeGameModeBtn");
			local modeBtnNormal = getglobal("SetMenuFrameLeftSetFrameChangeGameModeBtnNormal");
			if CanChangeGameMode() then
				modeBtn:Enable();
				modeBtnNormal:SetGray(false);
			else
				modeBtn:Disable();
				modeBtnNormal:SetGray(true);
				modeBtn:SetClientUserData(0, 0);
			end

			local changeName = getglobal("SetMenuFrameLeftSetFrameChangeGameModeBtnName");
			if CurWorld:isCreativeMode() then
				changeName:SetText(GetS(3193));
			elseif CurWorld:isCreateRunMode() then
				changeName:SetText(GetS(3194));
			elseif CurWorld:isGameMakerMode() then
				changeName:SetText(GetS(719));
			elseif CurWorld:isGameMakerRunMode() then
				changeName:SetText(GetS(720));
			end
			--if AccountManager:isExistMod(CurWorld:getOWID()) or CurWorld:isExtremityMode() or AccountManager:getMultiPlayer() > 0 then
			-- 让极限冒险模式也可以显示多人联机按钮
if AccountManager:getMultiPlayer() > 0 then
                getglobal("SetMenuFrameLeftSetFrameCreateRoomBtn"):Hide();
            else
                getglobal("SetMenuFrameLeftSetFrameCreateRoomBtn"):Show();
            end
		else
			SetMenuFrameChenDi:SetPoint("center", "SetMenuFrame", "center", 0, 0);
			leftSet:Hide();
		end
		if ClientMgr:isPC() then
			buttonDesc:Show();
		end		
	else
		SetMenuFrameChenDi:SetPoint("center", "SetMenuFrame", "center", 0, 0);
		leftSet:Hide();
		buttonDesc:Hide();
		SetMenuFrameMainMenuBtn:Hide();
		getglobal("SetMenuFrameAccountSetBtnNormal"):SetGray(false);

		if IsIosPlatform() then	--苹果系统：隐藏“退出游戏”按钮
			SetMenuFrameGameEndBtn:Hide();
			SetMenuFrameGameContinueBtn:Hide();
		else
			SetMenuFrameGameEndBtn:Show();
		end
	end	

	--LLTODO:显示"继续游戏"按钮
	SetMenuFrameGameContinueBtn:Show();
	
	if IsIosPlatform() and (not ClientCurGame:isInGame()) then
		SetMenuFrameGameContinueBtn:Hide();
	end
	
	--反馈
	if ClientMgr:getVersionParamInt("FeedBack", 1) == 1 then
		if ClientMgr:getApiId() == 101 or ClientMgr:getApiId() == 116 then	--QQ大厅PC 显示短的意见反馈按钮
			getglobal("SetMenuFrameFeedBackBtn"):Show();
			getglobal("SetMenuFrameFeedBackBtn2"):Show();
		else
			getglobal("SetMenuFrameFeedBackBtn"):Show();
			getglobal("SetMenuFrameFeedBackBtn2"):Show();
		end
	else
		getglobal("SetMenuFrameFeedBackBtn"):Show();
		getglobal("SetMenuFrameFeedBackBtn2"):Show();
	end
	--账号设置
	if ClientMgr:getVersionParamInt("AccountOpBtn", 1) == 1 and not getglobal("LoginScreenFrame"):IsShown() and not getglobal("SelectRoleFrame"):IsShown() then  --显示账号按钮
		getglobal("SetMenuFrameGameSetBtn2"):Show();
		getglobal("SetMenuFrameAccountSetBtn"):Show();
		getglobal("SetMenuFrameGameSetBtn"):Show();
	else
		getglobal("SetMenuFrameAccountSetBtn"):Show();
		getglobal("SetMenuFrameGameSetBtn"):Show();
		getglobal("SetMenuFrameGameSetBtn2"):Show();
	end

	--PC大厅，跳转到论坛
	if ClientMgr:getApiId() == 101 or ClientMgr:getApiId() == 116 then
		if ClientMgr:getVersionParamInt("FeedBack", 1) == 1 then
			getglobal("SetMenuFrameGotoQQForum2"):Show();
			getglobal("SetMenuFrameGotoQQForum"):Show();
		else
			--getglobal("SetMenuFrameGotoQQForum"):Show();
			--getglobal("SetMenuFrameGotoQQForum2"):Show();
			--LLTODO:论坛按钮缩小一半, 添加查询资料按钮
			getglobal("SetMenuFrameGotoQQForum2"):Show();
			getglobal("SetMenuFrameGotoQQForum"):Show();
			getglobal("SetMenuFrameQueryData"):Show();
		end
	else
		getglobal("SetMenuFrameGotoQQForum"):Show();

		--LLTODO:7k7k和4399没有论坛则显示长的"查询资料"
		if ClientMgr:getApiId() == 121 or ClientMgr:getApiId() == 122 then
			getglobal("SetMenuFrameQueryData2"):Show();
		end
	end

	--海外版布局, 增加FAQ
	getglobal("SetMenuFrameFAQBtn"):Hide();
	if isAbroadEvn() then
		getglobal("SetMenuFrameFeedBackBtn2"):Hide();
		getglobal("SetMenuFrameFeedBackBtn"):Show();
		getglobal("SetMenuFrameFeedBackBtn"):SetPoint("top", "SetMenuFrameChenDi", "top", -117, 160);
		getglobal("SetMenuFrameFAQBtn"):Show();
	end

	-- update layout
	local frameHeight;
	if not ClientCurGame:isInGame() and IsIosPlatform() then
		SetMenuFrameChenDi:SetSize(546, 310);
	else
		SetMenuFrameChenDi:SetSize(546, 405);
	end
	--[[
	if leftSet:IsShown() then
		leftSet:SetHeight(frameHeight);
	end
	]]
	--DoLayout_ListV(SetMenuFrame_LayoutButtons, btnSpacing);

	sendEventReports();

	if ClientCurGame:isInGame() and not getglobal("SetMenuFrame"):IsReshow() then
		Log("SetMenuFrame_OnShow: setOperateUI(true)");
		ClientCurGame:setOperateUI(true);
	end

	if CSOWorld:isGmCommandsEnabled() then
		getglobal("ScreenShotFrameScreenshotHighRes"):Show();
	else
		getglobal("ScreenShotFrameScreenshotHighRes"):Show();
	end

	if IsInIosSpecialReview() then
		getglobal("SetMenuFrameLeftSetFrameCreateRoomBtn"):Hide();
	end
end

--录像开关按钮显示/隐藏
function LeftSetFrame_OnShow( ... )
	local ScreenShotBtn=getglobal("ScreenShotFrameLock");
	local RecordSwitchBtn=getglobal("SetMenuFrameLeftSetFrameRecordSwitchBtn");
	local roomType = AccountManager:getMultiPlayer();
	if 2 ~= roomType then
		ScreenShotBtn:SetPoint("center","ScreenShotFrame","bottom",-50,0);
		RecordSwitchBtn:SetPoint("center","ScreenShotFrame","bottom",50,2);
	else
		ScreenShotBtn:SetPoint("center","ScreenShotFrame","bottom",0,0);
		RecordSwitchBtn:Hide();
	end
end


--LLDO:跳转FAQ
function SetMenuFrameFAQBtn()
	Log("SetMenuFrameFAQBtn:");
	getglobal("SetMenuFrame"):Hide();
	InteractiveBtn_OnClick("faq");							--1. 打开好友界面
	MyFriendEntryTemplateChatBtn_OnClick(1);			--2. 打开迷你队长聊天框
	MiniCaptionTypeBtnTemplate_OnClick(1);				--3. 打开常见问题
end

function SetArchiveDealMsg(isDeal)
	getglobal("ArchiveBox"):setDealMsg(isDeal);
	for i=1, ARCHIVE_MAX do 
		local slidingFrame 	= getglobal("ArchiveBtn"..i.."SlidingFrame");
		slidingFrame:setDealMsg(isDeal);
	end
end

function SetMenuFrame_OnHide()
	if ClientCurGame then
		SetArchiveDealMsg(true);
		if ClientCurGame:isInGame() and not getglobal("SetMenuFrame"):IsRehide() then
			Log("SetMenuFrame_OnHide: setOperateUI(false)");
			ClientCurGame:setOperateUI(false);
		end
		ClientCurGame:setInSetting(false);
	end
end

function SetContinueBtn_OnClick()
	getglobal("SetMenuFrame"):Hide();
end

function AccountSet_OnClick()
	if ClientCurGame:isInGame() then
		ShowGameTips(GetS(3446), 3);
	else
		getglobal("SetMenuFrame"):Hide();
		getglobal("AccountLoginFrame"):Show();
	end
end

function GameSet_OnClick()
	if getglobal("GameSetFrameChenDi2"):IsShown() then
		getglobal("GameSetFrameChenDi2"):SetHeight(560); --设置土黄色底板大小
	else
		getglobal("GameSetFrameChenDi2"):SetHeight(510); --设置土黄色底板大小
	end
	
	getglobal("SetMenuFrame"):Hide();
	getglobal("GameSetFrame"):Show();
end

function GotoQQForum_OnClick()
	--qq大厅版"论坛"跳转连接
	SdkManager:BrowserShowWebpage("http://qqgame.qq.com/gameinfo/10610.html");
	--SdkManager:BrowserShowWebpage("http://qqgame.gamebbs.qq.com/forum.php?mod=forumdisplay&fid=31049");
end

--LLTODO:查询资料按钮,跳转链接
function QueryData_OnClick()
	if ClientMgr:getApiId() == 101 or ClientMgr:getApiId() == 116 then
		--qq大厅版跳转连接
		SdkManager:BrowserShowWebpage("http://mn.qq.com/index.shtml");
	elseif ClientMgr:getApiId() == 0 then
		--4399
		SdkManager:BrowserShowWebpage("http://news.4399.com/mnsj/");
	elseif ClientMgr:getApiId() == 0 then
		SdkManager:BrowserShowWebpage("http://news.7k7k.com/mnsj/?ss");
	end
end

t_BackMainMenuNeedHideFrame = {
					"MItemTipsFrame",
					"NewStoreFrame",
					"GameTipsFrame",
					"NickModifyFrame",
					"ChatInputFrame",
					"ChatContentFrame",
					"RoomUIFrame",
					"FriendUIFrame",
					"ActivityFrame",
					"GameRewardFrame",
					"TaskTrackFrame",
					"BattleDeathFrame",
					"HomeChestFrame",
					"OverLookArrowFrame",
                    "PaletteFrame",
                    "LettersFrame",
                    "CameraFrame",
					"SpectatorFrame",
					"SpectatorPlayerName",
					"EncryptFrame",
					"ReplayTheaterFrame",
					"VideoHandleFrame",
					"VideoRecordStringFrame",
					"AdventureNoteFrame",
					"NpcTaskFrame",
				}
function MainMenuBtn_OnClick()
	if  CurWorld:getOWID() == NewbieWorldId then	--从新手地图返回
		GuideSkipConfirm();
	else
		if RecordPkgMgr:isRecordPlaying() then
			GoToMainMenu();
			return;
		end
		if IsRoomOwner() then	--主机
			getglobal("SetMenuFrame"):Hide();
			MessageBox(5, GetS(220));
			getglobal("MessageBoxFrame"):SetClientString( "主机关闭房间" );
		else
			if not IsCommended then
				getglobal("SetMenuFrame"):Hide();
				MessageBox(23, GetS(3860));
				getglobal("MessageBoxFrame"):SetClientString( "离开地图时评分" );
			else
				GoToMainMenu();
			end
		end
	end
end

function GoToMainMenu()
	if not AccountManager:isOWSnapLocked(CurWorld:getOWID()) then
		Snapshot:saveCurSnapshot(99);
	end

	ns_LongTimeShareMap.set_play_time( CurWorld:getOWID() )	 	--记录地图玩过多久
	
	if ClientMgr:getGameData("hideui") ~= 0 then
		UnhideAllUI();
	end
	
	HideUI2GoMainMenu();

	ClearInstanceData();
	
	if AccountManager:getMultiPlayer() == 0 then
		if isMiniWorkEnterWorld then
			EnterMainMenuInfo.EnterMainMenuBy = 'MiniWork';
		else
			EnterMainMenuInfo.EnterMainMenuBy = 'standalone';
		end
	else
		EnterMainMenuInfo.EnterMainMenuBy = 'multiplayer';
	end
	ClientMgr:gotoGame("MainMenuStage");

	getglobal("SetMenuFrame"):Hide();
end

function HideNoviceGuideUI()
	getglobal("GuideOperateFrame"):Hide();
	getglobal("TaskFrame"):Hide();
	getglobal("NoviceStoryFrame"):Hide();
	getglobal("TaskGetEffectFrame"):Hide();
	getglobal("BlackBorderFrame"):Hide();
	getglobal("GuideHollowShade"):Hide();
	getglobal("GuideTargetFrame"):Hide();
	getglobal("PCGuideOperateFrame"):Hide();
	getglobal("PCInstructionsFrame"):Hide();
	getglobal("NoviceGuideEndFrame"):Hide();
end

function HideUI2GoMainMenu()
	if CurWorld:getOWID() == NewbieWorldId then
		HideNoviceGuideUI();
	end
	for i=1, #(t_BackMainMenuNeedHideFrame) do
		local frame = getglobal(t_BackMainMenuNeedHideFrame[i]);
		if frame:IsShown() then
			frame:Hide();
		end
	end
	HideAllFrame(nil, false);
end

function GameEndBtn_OnClick()
	if ClientCurGame:isInGame() then
		if IsRoomOwner() then	--主机
			getglobal("SetMenuFrame"):Hide();
			MessageBox(5, GetS(221));
			getglobal("MessageBoxFrame"):SetClientString( "主机退出游戏" );
		else
			SetOutGameConfirm(2);
			--GameExit();
		end
	else
		SetOutGameConfirm(2);
	--	GameExit();
	end

end

--LLTODO:继续游戏按钮
function GameContinueBtn_OnClick()
	getglobal("SetMenuFrame"):Hide();
end

--反馈
function FeedBackBtn_OnClick()
	getglobal("SetMenuFrame"):Hide();
	getglobal("FeedBackFrame"):Show();
end

function GameExit()
	check_global_timed_event()  --在线任务

	if ClientCurGame:isInGame() and not AccountManager:isOWSnapLocked(CurWorld:getOWID()) then
		Snapshot:saveCurSnapshot(99);
	end

	-- 保存聊天记录中的avatar装扮信息
	-- ReleaseAvatarShareSeatInfo();

	getglobal("SetMenuFrame"):Hide();
	ClientMgr:gameExit();
end

--锁定截图
function ScreenShotFrame_OnClick()
	GameSnapshot();
	ClientMgr:playSound2D("sounds/ui/button/camera.ogg", 1);
	--[[
	if AccountManager:isOWSnapLocked(CurWorld:getOWID()) then
		AccountManager:setOWSnapLock(CurWorld:getOWID(), false);
		getglobal("ScreenShotFrameLockChecked"):Hide();
	else
		AccountManager:setOWSnapLock(CurWorld:getOWID(), true);
		getglobal("ScreenShotFrameLockChecked"):Show();
		Snapshot:saveCurSnapshot(99);
	end
	]]
end

--录像按钮显示/隐藏开关
function RecordSwitchBtn_OnClick( ... )
	Log("RecordSwitchBtn_OnClick:");
	local stopTexture = getglobal("GongNengFrameStartRecordBtnStop");
	local startTexture = getglobal("GongNengFrameStartRecordBtnStart");
	local bkgTexture=getglobal("GongNengFrameStartRecordBtnBk");
	local timeRecord=getglobal("GongNengFrameStartRecordBtnRecordTime");

	local state=AccountManager:getCurWorldRecordButton();
	local index=0;
	local btn=getglobal("GongNengFrameStartRecordBtn");
	if state==true then

		if stopTexture:IsShown() then
			VideoRecordStop()
		end
		AccountManager:setCurWorldRecordButton(false)
		index=0
		ShowGameTips(GetS(7537))

	else
		AccountManager:setCurWorldRecordButton(true)
		index=1
		ShowGameTips(GetS(7538));
	end

	--ClientMgr:setGameData("recordingInterface", state);

	if index==0 then
		statisticsGameEvent(40004, '%d', 0);  --录像关闭埋点
	end

	ShowVideoRecordBtn()
end

--转换游戏模式
function ChangeGameModeBtn_OnClick()
	if CurWorld:isCreateRunMode() and CurMainPlayer:getSneaking() then
		CurMainPlayer:setSneaking(false);
		getglobal("PlayMainFrameSneak"):DisChecked();
	end

	if CurWorld:isCreativeMode() and CurMainPlayer:isFlying() then	--创造模式
		CurMainPlayer:setFlying(false);
		getglobal("PlayMainFrameFly"):DisChecked();
	end

	CurMainPlayer:changeGameMode();
	if CurWorld:isGodMode() then
		LoadCreateBackpackDef();
	end
    if CurWorld:isGameMakerRunMode() then
        if CurMainPlayer:getCurToolID() == ITEM_COLORED_GUN or CurMainPlayer:getCurToolID() == ITEM_COLORED_EGG or CurMainPlayer:getCurToolID() == ITEM_COLORED_EGG_SMALL then
		    local curOpId=0;
		    local val=0;
		    curOpId, val = CurWorld:getRuleOptionID(33, curOpId, val);
            if val ~= 0 and CurMainPlayer:getTeam() ~= 0 then
                --切换当前手上tool的颜色为队伍颜色
                CurMainPlayer:setSelectedColor(GetTeamColor(CurMainPlayer:getTeam()))
                SetGunMagazine(0,0)
            end
        end
    end

	local hp = MainPlayerAttrib:getHP();
	if CurWorld:isGodMode() and MainPlayerAttrib:getHP() < 0 then	
		Log("kekeke ChangeGameMode revive");
		ClientCurGame:getMainPlayer():revive(0);
	else
		Log("kekeke ChangeGameMode revive hp:"..hp);
	end
	getglobal("SetMenuFrame"):Hide();
	if getglobal("BattleCountDownFrame"):IsShown() then
        getglobal("BattleCountDownFrame"):Hide();
    end

	--重新加载地图
	--[[
	if CurWorld:isGameMakerRunMode() or CurWorld:isGameMakerMode() then --玩法模式或者玩法编辑模式 重新加载地图
		HideUI2GoMainMenu();
		for i=1, #(t_UIName) do
			local frame = getglobal(t_UIName[i]);
			frame:Hide();
		end
		IsCustomGameEnd = false;
		ClientMgr:gotoGame("MainMenuStage", SINGLE_RELOAD);
		ShowLoadingFrame();
	end	
	]]	
end

function InGameCreateRoomBtn_OnClick()
	FastOnlineWID = CurWorld:getOWID();
	local mapIsBreakLaw = BreakLawMapControl:VerifyMapID(FastOnlineWID);
	if not mapIsBreakLaw then
		ShowGameTips(GetS(3633), 3);
		return;
	end

	MultiplayerLobbyFrameRoom();

	--隐藏动作栏
	getglobal("ActionLibraryFrame"):Hide();
	getglobal("CharacterActionFrame"):Hide();
end
-----------------------------------------------------FeedBackFrame----------------------------------------
local FeedBackTex = ""
function FeedBackFrameCloseBtn_OnClick()
	getglobal("FeedBackFrame"):Hide();
end

function FeedBackFrameSubmitBtn_OnClick()
	local text = getglobal("FeedBackFrameTextEdit"):GetText();
	if text == "" then
		ShowGameTips(GetS(663), 3);
		return;
	end 
	
	local qq = getglobal("FeedBackFrameQQEdit"):GetText();
	local phoneNum = getglobal("FeedBackFramePhoneNumEdit"):GetText();

	AccountManager:initHistoryData();
	if AccountManager:getFeedBack() >= 3 then
		ShowGameTips(GetS(662), 3);
	else
		if AccountManager:requestFeedBackReq(text, qq, phoneNum) then
			ShowGameTips(GetS(664), 3);
			ClearFeedBack();
			AccountManager:addFeedBack();
			getglobal("FeedBackFrame"):Hide();
		else
			ShowGameTips(GetS(665), 3);
		end
	end
end

function ClearFeedBack()
	getglobal("FeedBackFrameQQEdit"):Clear();
	getglobal("FeedBackFramePhoneNumEdit"):Clear();
	getglobal("FeedBackFrameTextEdit"):Clear();
	FeedBackTex = "";
end

function FeedBackFrame_OnLoad()
	getglobal("FeedBackFrameContent"):SetText(GetS(656), 195, 178, 136);
end

function FeedBackFrame_OnShow()
	local text = getglobal("FeedBackFrameTextEdit"):GetText();	
	if text == "" then
		getglobal("FeedBackFrameContent"):Show();
	else
		getglobal("FeedBackFrameContent"):Hide();
	end
	if ClientCurGame:isInGame() then
		Log("FeedBackFrame_OnShow setOperateUI(true)");
		if not getglobal("FeedBackFrame"):IsReshow() then
		   ClientCurGame:setOperateUI(true);
		end
	end

	--LLTODO:海外版显示邮箱
	if isAbroadEvn() then
		FeedBackFrameShowEmail();
	end

	 ClientCurGame:setInSetting(true);
end

--LLTODO:海外版显示邮箱, 不显示QQ和手机
function FeedBackFrameShowEmail()
	local QQIcon = getglobal("FeedBackFrameQQIcon");
	local QQBkg = getglobal("FeedBackFrameQQBkg");
	local QQEdit = getglobal("FeedBackFrameQQEdit");

	local PhoneIcon = getglobal("FeedBackFramePhoneIcon");
	local PhoneBkg = getglobal("FeedBackFramePhoneNumBkg");
	local PhoneEdit = getglobal("FeedBackFramePhoneNumEdit");

	local EmailIcon = getglobal("FeedBackFrameEmailIcon");
	local EmailBkg = getglobal("FeedBackFrameEmailBkg");
	local EmailEdit = getglobal("FeedBackFrameEmailEdit");

	QQIcon:Show();
	QQBkg:Show();
	QQEdit:Show();
	PhoneIcon:Show();
	PhoneBkg:Show();
	PhoneEdit:Show();

	EmailIcon:Show();
	EmailBkg:Show();
	EmailEdit:Show();
end

function FeedBackFrame_OnHide()
	if ClientCurGame:isInGame() then
		Log("FeedBackFrame_OnHide setOperateUI(false)");
		if not getglobal("FeedBackFrame"):IsRehide() then
			ClientCurGame:setOperateUI(false);
		end
	end

	 ClientCurGame:setInSetting(false);

end

function FeedBackTextEdit_OnFocusLost()
	local text = ReplaceFilterString(this:GetText());
	this:SetText(text);
	if text == "" then
		getglobal("FeedBackFrameContent"):Show();
	else
		getglobal("FeedBackFrameContent"):Hide();
	end
end

function FeedBackTextEdit_OnFocusGained()
	getglobal("FeedBackFrameContent"):Hide();
end

function FeedBackTextEdit_OnTabPressed()
	if isAbroadEvn() then
		--LLTODO:海外版跳到邮箱
		SetCurEditBox("FeedBackFrameEmailEdit");
	else
		SetCurEditBox("FeedBackFrameQQEdit");
	end
end

function FeedBackFrameQQEdit_OnTabPressed()
	SetCurEditBox("FeedBackFramePhoneNumEdit");
end

function FeedBackFramePhoneNumEdit_OnTabPressed()
	SetCurEditBox("FeedBackFrameTextEdit");
end

--LLTODO:邮箱
function FeedBackFrameEmailEdit_OnTabPressed()
	SetCurEditBox("FeedBackFrameTextEdit");
end
----------------------------------------------------GameSetFrame---------------------------------------------------

function CalculateRotateOffset(offsetX,offsetY,angle)
	local rotateOffsetX = offsetX*math.cos(math.rad(angle))-offsetY*math.sin(math.rad(angle));
	local rotateOffsetY = offsetX*math.sin(math.rad(angle)) - offsetY*math.cos(math.rad(angle));
	return keepTwoDecimalPlaces(rotateOffsetX),keepTwoDecimalPlaces(rotateOffsetY);
end

function keepTwoDecimalPlaces(decimal)
        decimal = decimal * 10
        if decimal % 10 >= 5 then 
                decimal=math.ceil(decimal)
        else
                decimal=math.floor(decimal)
        end
		local temp1,temp2;
		temp1,temp2 =math.modf(decimal/10);
		if decimal > 0 and temp2 >= 0.5 then
			temp1 = temp1+1;
		elseif temp2 <= -0.5 then
			temp1 = temp1-1;
		end
		return temp1;
end

-- classical="1" rocker="0"
local Player_Max_Num = 40;
function SwitchBtn_OnMouseDown()
	local switchName 	= this:GetName();
	local state		= 0;
	local bkg 		= getglobal(this:GetName().."Bkg");
	local point 		= getglobal(switchName.."Point");	
	local treetitle = getglobal("GameSetFrameAdvancedTreeTitle");
	local radarSteeringWarning = getglobal("GameSetFrameControlRadarSteeringWarning");

	if point:GetRealLeft() - bkg:GetRealLeft() > 20  then			--先前状态：开
		point:SetPoint("left", this:GetName(), "left", 4, -3);
		state = 0;
	else								--先前状态：关
		point:SetPoint("right", this:GetName(), "right", -6, -3);
		state = 1;
	end

	if string.find(switchName, "PeaceSwitch") then			--和平模式
		ClientMgr:setGameData("peacemodel", state);
	elseif string.find(switchName, "MusicSwitch") then		--音乐开关
		ClientMgr:setGameData("musicopen", state);
	elseif string.find(switchName, "SoundSwitch") then		--音效开关
		ClientMgr:setGameData("soundopen", state);
	elseif string.find(switchName, "BaseVoiceSwitch") then		--音效开关
		ClientMgr:setGameData("voiceopen", state);	
	elseif string.find(switchName, "ReversalYSwitch") then		--反转Y轴
		ClientMgr:setGameData("reversalY", state);
	elseif string.find(switchName, "LeftHandedSwitch") then		--左撇子模式
		ClientMgr:setGameData("lefthanded", state);
	elseif string.find(switchName, "QHeartSwitch") then		--准心模式
		ClientMgr:setGameData("sight", state);
	elseif string.find(switchName, "AutoJumpSwitch") then		--自动跳跃
		ClientMgr:setGameData("autojump", state);
	elseif string.find(switchName, "CameraShakeSwitch") then	--镜头摇晃
		ClientMgr:setGameData("camerashake", state);
	elseif string.find(switchName,"RadarSteeringSwitch") then	--雷达转向
		if state == 0	then
			radarSteeringWarning:SetText(GetS(3908));
			getglobal("CompassPointer"):SetAngle(0);
		else
			radarSteeringWarning:SetText(GetS(3909));
			getglobal("CompassBkg"):SetAngle(90);
		end
		ClientMgr:setGameData("radarSteering",state);
	elseif string.find(switchName, "HideUISwitch") then		--隐藏界面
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
	elseif string.find(switchName,"TreeShapeSwitch")	then		--树（方形）树（圆形)
		if state == 0	then
			treetitle:SetText(GetS(6011));
		else
			treetitle:SetText(GetS(6012));
		end
		ClientMgr:setGameData("treeshape",state);
		if ClientCurGame:isInGame() then
			local messageboxframe = getglobal("MessageBoxFrame");
			messageboxframe:SetFrameLevel(6500);
			MessageBox(5,GetS(3899));
			messageboxframe:SetClientString( "ReloadMap" );
		end
	elseif string.find(switchName, "VibrateSwitch") then		--震动开关
		ClientMgr:setGameData("vibrate", state);
	elseif string.find(switchName, "PermissionModeSwitch") then			--房间权限开关
		UpdatePermissionModeSwitchState(state);
		local content = GetS(1227);
		if state == 0 then
			content = GetS(1226);
		end
		ClientCurGame:sendChat(content, 1);

		return;
	elseif string.find(switchName, "RoomDisableItemSwitch") then		--房间危险物品使用开关
		UpdateDisableItemSwitchState(state);
		local content = GetS(1228);
		if state == 0 then
			content = GetS(1229);
		end
		ClientCurGame:sendChat(content, 1);
		return;
	elseif string.find(switchName, "RoomBanAttackSwitch") then			--房间禁止玩家间攻击开关
		UpdateBanAttackSwitchState(state);
		local content = GetS(1069);
		if state == 0 then
			content = GetS(1068);
		end
		ClientCurGame:sendChat(content, 1);
		return;
	elseif string.find(switchName, "RandSpawnModeSwitch") then			--生存地图随机出生点开关
		UpdateOwnerRandSpawnModeState(state);
		local content = GetS(6123);
		if state == 0 then
			content = GetS(6122);
		end
		ClientCurGame:sendChat(content, 1);
		return;
	elseif string.find(switchName, "RoomVoiceSwitch") then			--加入语音房间开关
		UpdateRoomVoiceState(state);
		return;
	elseif string.find(switchName, "MicSwitch") then				--语音麦克风开关
		UpdateRoomMicState(state);
		return;
	elseif string.find(switchName, "SpeakerSwitch") then			--语音扬声器开关
		UpdateRoomSpeakerState(state);
		return;
	--elseif string.find(switchName, "ChipShowSwitch") then		--仓库显示碎片开关
		--ClientMgr:setGameData("showchip", state);
		--LoadStashPropList();
		--UpdateStashProp();	
	elseif string.find(switchName, "ShadowSwitch") then		--LLTODO:实时光影
		ClientMgr:setGameData("shadow", state);
	elseif string.find(switchName, "ReflectSwitch") then		--LLTODO:水面反射
		ClientMgr:setGameData("reflect", state);
		if ClientCurGame:isInGame() then
			local messageboxframe = getglobal("MessageBoxFrame");
			messageboxframe:SetFrameLevel(6500);
			MessageBox(5,GetS(3899));
			messageboxframe:SetClientString( "ReloadMap" );
		end
	elseif string.find(switchName, "PopUpsSwitch") then		--邀请弹窗
		ClientMgr:setGameData("popups", state);
		if state == 0 then
			CliearGamePopUps();
		end
	elseif string.find(switchName, "SwitchFPS") then        --FPS
		ClientMgr:setGameData("fpsbuttom", state);
		--[[
	elseif string.find(switchName, "RecordingInterfaceSwitch") then        --录像
		ClientMgr:setGameData("recordingInterface", state);
		if state == 0 then
			statisticsGameEvent(40004, '%d', 0);  --录像关闭埋点
		end]]
		
		--ShowVideoRecordBtn();
	end


	if string.find(switchName, "SingleEditor") then
		EditorSwitchOnClick(switchName, state);
	elseif string.find(switchName, "MultiOption") then
		EditorMultiSwitchOnClick(switchName, state);
	else
		ClientMgr:appalyGameSetData();
	end
end

function SetSwitchBtnState(switchName, state)
	local point = getglobal(switchName.."Point");

	if state == 1 then
		point:SetPoint("right", switchName, "right", -6, -3);	
	else
		point:SetPoint("left", switchName, "left", 4, -3);
	end
end

--声音
function VolumeBar_OnValueChanged()
	local value = getglobal("GameSetFrameBaseVolumeBar"):GetValue();
	local ratio = value/100;
	local width   = math.floor(338*ratio)

	getglobal("GameSetFrameBaseVolumeBkg1"):ChangeTexUVWidth(width);
	getglobal("GameSetFrameBaseVolumeBkg1"):SetWidth(width);

	ClientMgr:setGameData("volume", value);
	ClientMgr:appalyGameSetData();
end

--敏感度
function SensitivityBar_OnValueChanged()
	local value = getglobal("GameSetFrameControlSensitivityBar"):GetValue();
	local ratio = value/100
	local width = math.floor(338*ratio);

	getglobal("GameSetFrameControlSensitivityBkg1"):ChangeTexUVWidth(width);
	getglobal("GameSetFrameControlSensitivityBkg1"):SetWidth(width);

	ClientMgr:setGameData("sensitivity", value);
	ClientMgr:appalyGameSetData();
end

--亮度
function BrightnessBar_OnValueChanged()
	local value = getglobal("GameSetFrameBaseBrightnessBar"):GetValue();
	local ratio = value/100;
	local width   = math.floor(338*ratio);

	getglobal("GameSetFrameBaseBrightnessBkg1"):ChangeTexUVWidth(width)
	getglobal("GameSetFrameBaseBrightnessBkg1"):SetWidth(width);

	ClientMgr:setGameData("screenbright", value);
	ClientMgr:appalyGameSetData();
end

--配置
function ConfigureBar_OnValueChanged()
	local value = getglobal("GameSetFrameBaseConfigureBar"):GetValue();
	local uvWidth = math.floor(195*value/100)
	local width   = math.floor(316*value/100);

	local GameSetFrameBaseConfigureBkg1 = getglobal("GameSetFrameBaseConfigureBkg1")
	GameSetFrameBaseConfigureBkg1:SetTexUV(391, 892, uvWidth, 21);
	GameSetFrameBaseConfigureBkg1:SetWidth(width);

end

function ConfigureBar_OnMouseUp()
	local GameSetFrameBaseConfigureBar = getglobal("GameSetFrameBaseConfigureBar")
	local GameSetFrameBaseConfigureTitle = getglobal("GameSetFrameBaseConfigureTitle")
	local GameSetFrameAdvanced = getglobal("GameSetFrameAdvanced")

	local value = GameSetFrameBaseConfigureBar:GetValue();
	if value > 75 then
		GameSetFrameBaseConfigureBar:SetValue(100);
		ClientMgr:setGameData("configure", 3);
		ClientMgr:setGameData("view_distance", t_HighterSetData["view_distance"]);
		GameSetFrameBaseConfigureTitle:SetText(GetS(47));
		if GameSetFrameAdvanced:IsShown() then
			UpdateAdvancedSet();
		end
	elseif value > 25 then
		GameSetFrameBaseConfigureBar:SetValue(50);
		ClientMgr:setGameData("configure", 2);
		ClientMgr:setGameData("view_distance", t_MediumSetData["view_distance"]);
		GameSetFrameBaseConfigureTitle:SetText(GetS(48));
		if GameSetFrameAdvanced:IsShown() then
			UpdateAdvancedSet();
		end
	else
		GameSetFrameBaseConfigureBar:SetValue(0);
		ClientMgr:setGameData("configure", 1);
		ClientMgr:setGameData("view_distance", t_LowSetData["view_distance"]);
		GameSetFrameBaseConfigureTitle:SetText(GetS(49));
		if GameSetFrameAdvanced:IsShown() then
			UpdateAdvancedSet();
		end
	end
	ClientMgr:appalyGameSetData();
end

--视角
function ViewBar_OnValueChanged()
	local value = getglobal("GameSetFrameBaseViewBar"):GetValue();

	local ratio = value/100;
	local width   = math.floor(339*ratio);

	getglobal("GameSetFrameBaseViewBkg1"):ChangeTexUVWidth(width);	
	getglobal("GameSetFrameBaseViewBkg1"):SetWidth(width);
end

function ViewBar_OnMouseUp()
	local bar = getglobal("GameSetFrameBaseViewBar")
	local title = getglobal("GameSetFrameBaseViewTitle")

	local view = ClientMgr:getGameData("view");
	if ClientCurGame:isInGame() and CurWorld ~= nil and CurWorld:isGameMakerRunMode() and ClientCurGame:getRuleOptionVal(9) >= 3 then
		if view == 1 then
			bar:SetValue(0);
		elseif view == 2 then
			bar:SetValue(100);
		elseif view == 3 then
			bar:SetValue(50);
		end
		ShowGameTips(GetS(4897), 3);
		return;
	end
	

	local value = bar:GetValue();
	if value > 75 then
		bar:SetValue(100);
		ClientMgr:setGameData("view", 2);
		title:SetText(GetS(50));
	elseif value > 25 then
		bar:SetValue(50);
		ClientMgr:setGameData("view", 3);
		title:SetText(GetS(51));
	else
		bar:SetValue(0);
		ClientMgr:setGameData("view", 1);
		title:SetText(GetS(52));
	end

	local viewChange = view ~= ClientMgr:getGameData("view");
	ClientMgr:appalyGameSetData(viewChange);
end

--视野
function VDistanceBar_OnValueChanged()
	local value = getglobal("GameSetFrameAdvancedVDistanceBar"):GetValue();
	local ratio = value/100;
	local width   = math.floor(336*ratio);

	local bkg1 = getglobal("GameSetFrameAdvancedVDistanceBkg1")
	bkg1:ChangeTexUVWidth(width);
	bkg1:SetWidth(width);

	local t_PcSid = {3550, 3551, 3552, 3553, 3554};
	local t_MobileSid = {857, 856, 860, 859, 858};
	local index;
	if value >= 100 then
		index = 1;
	elseif value >= 75 then
		index = 2;
	elseif value >= 50 then
		index = 3;
	elseif value >= 25 then
		index = 4;
	else
		index = 5;
	end

	if ClientMgr:isPC() then
		getglobal("GameSetFrameAdvancedWarning"):SetText(GetS(t_PcSid[index]));
	else
		getglobal("GameSetFrameAdvancedWarning"):SetText(GetS(t_MobileSid[index]));
	end
end

function VDistanceBar_OnMouseUp()
	local GameSetFrameAdvancedVDistanceBar = getglobal("GameSetFrameAdvancedVDistanceBar")
	local GameSetFrameAdvancedVDistanceTitle = getglobal("GameSetFrameAdvancedVDistanceTitle")

	local value = GameSetFrameAdvancedVDistanceBar:GetValue();
	if value > 86 then
		GameSetFrameAdvancedVDistanceBar:SetValue(100);
		ClientMgr:setGameData("view_distance", 8);
		GameSetFrameAdvancedVDistanceTitle:SetText(GetS(855));
		if not ClientMgr:isPC() then
			getglobal("MessageBoxFrame"):SetFrameLevel(6500);
			MessageBox(4, GetS(1314));
		end
	elseif value > 63 then
		GameSetFrameAdvancedVDistanceBar:SetValue(75);
		ClientMgr:setGameData("view_distance", 5);
		GameSetFrameAdvancedVDistanceTitle:SetText(GetS(854));
		if not ClientMgr:isPC() then
			getglobal("MessageBoxFrame"):SetFrameLevel(6500);
			MessageBox(4, GetS(1314));
		end
	elseif value > 40 then
		GameSetFrameAdvancedVDistanceBar:SetValue(50);
		ClientMgr:setGameData("view_distance", 3);
		GameSetFrameAdvancedVDistanceTitle:SetText(GetS(53));
	elseif value > 20 then
		GameSetFrameAdvancedVDistanceBar:SetValue(25);
		ClientMgr:setGameData("view_distance", 2);
		GameSetFrameAdvancedVDistanceTitle:SetText(GetS(54));
	else
		GameSetFrameAdvancedVDistanceBar:SetValue(0);
		ClientMgr:setGameData("view_distance", 1);
		GameSetFrameAdvancedVDistanceTitle:SetText(GetS(55));
	end
	ClientMgr:appalyGameSetData();
end

--雾效
function Fogbar_OnValueChanged()
	local value = getglobal("GameSetFrameAdvancedFogBar"):GetValue();
	local ratio = value/100;
	local width  = math.floor(339*ratio);

	local bkg1 = getglobal("GameSetFrameAdvancedFogBkg1")
	bkg1:ChangeTexUVWidth(width);
	bkg1:SetWidth(width);
end

function FogBar_OnMouseUp()
	local bar = getglobal("GameSetFrameAdvancedFogBar")
	local title = getglobal("GameSetFrameAdvancedFogTitle")

	local value = bar:GetValue();
	if value > 75 then
		bar:SetValue(100);
		ClientMgr:setGameData("fog", 2);
		title:SetText(GetS(877));
	elseif value > 25 then
		bar:SetValue(50);
		ClientMgr:setGameData("fog", 1);
		title:SetText(GetS(876));
	else
		bar:SetValue(0);
		ClientMgr:setGameData("fog", 0);
		title:SetText(GetS(875));
	end
	ClientMgr:appalyGameSetData();
end

function SeedCopyBtn_OnClick()
	local text = getglobal("GameSetFrameAdvancedSeed"):GetText();
	if text == "" or text == nil then return end

	ClientMgr:clickCopy(text);
	ShowGameTips(GetS(739), 3);
end

--恢复默认
function GameSetFrameResetBtn_OnClick()
	if getglobal("GameSetFrameHotkey"):IsShown() then
		RecoveryDefaultHotKey();
	else
		if getglobal("GameSetFrameBase"):IsShown() then
			ClientMgr:setGameData("configure", t_DefaultSetData["configure"]);
			ClientMgr:setGameData("view", t_DefaultSetData["view"]);
			ClientMgr:setGameData("peacemodel", t_DefaultSetData["peacemodel"]);
			ClientMgr:setGameData("volume", t_DefaultSetData["volume"]);
			ClientMgr:setGameData("musicopen", t_DefaultSetData["musicopen"]);
			ClientMgr:setGameData("soundopen", t_DefaultSetData["soundopen"]);
			ClientMgr:setGameData("voiceopen", t_DefaultSetData["voiceopen"]);
			UpdateBaseSet();
		elseif getglobal("GameSetFrameControl"):IsShown() then		
			ClientMgr:setGameData("sensitivity", t_DefaultSetData["sensitivity"]);
			ClientMgr:setGameData("reversalY", t_DefaultSetData["reversalY"]);
			ClientMgr:setGameData("lefthanded", t_DefaultSetData["lefthanded"]);
			ClientMgr:setGameData("sight", t_DefaultSetData["sight"]);
			ClientMgr:setGameData("autojump", t_DefaultSetData["autojump"]);
			ClientMgr:setGameData("camerashake", t_DefaultSetData["camerashake"]);
			ClientMgr:setGameData("vibrate", t_DefaultSetData["vibrate"]);
			ClientMgr:setGameData("classical", t_DefaultSetData["classical"]);
			ClientMgr:setGameData("rocker", t_DefaultSetData["rocker"]);
			ClientMgr:setGameData("radarSteering",t_DefaultSetData["radarSteering"]);
			getglobal("CompassPointer"):SetAngle(0);
			UpdateControlSet();
		elseif getglobal("GameSetFrameAdvanced"):IsShown() then
			ClientMgr:setGameData("screenbright", t_DefaultSetData["screenbright"]);
			ClientMgr:setGameData("view_distance", t_DefaultSetData["view_distance"]);
			ClientMgr:setGameData("shadow",t_DefaultSetData["shadow"]);
			ClientMgr:setGameData("reflect",t_DefaultSetData["reflect"]);
			ClientMgr:setGameData("fog", t_DefaultSetData["fog"]);
			ClientMgr:setGameData("treeshape",t_DefaultSetData["treeshape"]);
			UpdateAdvancedSet();
		end
		ClientMgr:appalyGameSetData();
	end	
end

--系统公告
function GameSetFrameNoticeBtn_OnClick()

	if  ns_start_notice.txt and #ns_start_notice.txt > 0 then
		getglobal("GameSetFrame"):Hide();
		SetNoticeInfoLua()
	else
		ShowGameTips(GetS(242), 3);
	end

	--local content = ClientMgr:getGameNoticeContent();
	--if content == "" then
		--ShowGameTips(GetS(242), 3);
	--else
		--getglobal("GameSetFrame"):Hide();
		--SetNoticeInfo();
	--end
end


function GameSetOfficialWebBtn_OnClick()
	if  ns_advert and ns_advert.server_config and ns_advert.server_config.official_web then
		g_openBrowserUrlAuth( ns_advert.server_config.official_web );
	end
end


--官方网站按钮是否可见
function setOfficialWeb()
	local apiid = ClientMgr:getApiId();	
	
	if  ns_advert and ns_advert.server_config and ns_advert.server_config.official_web then
		--Log( "" );
	else
		local web_jump_url = "";	
		if ns_advert and ns_advert.server_config and ns_advert.server_config.web then
			if  ns_advert.server_config.web[ apiid ] then
				web_jump_url = ns_advert.server_config.web[ apiid ];
			else
				web_jump_url = ns_advert.server_config.web.all or "";
			end
		end	

		if  type(web_jump_url)=='string' and #web_jump_url > 5 then  --http://mini1
			ns_advert.server_config.official_web = web_jump_url;
			getglobal("GameSetFrameOfficialWebBtn"):Show();
		else
			getglobal("GameSetFrameOfficialWebBtn"):Hide();
		end
	end

end


function GameSetFrame_OnShow()
	getglobal("GameSetFrameBaseBtn"):Checked();
	UpdateGameSetFrameLable("GameSetFrameBaseBtn");
	ShowCurGameSetFrame("GameSetFrameBase");
	getglobal("GameSetFrameBase"):Show();
	getglobal("GameSetFrameControl"):Hide();
	getglobal("GameSetFrameAdvanced"):Hide();
	getglobal("GameSetFrameHotkey"):Hide();
	--[[
	if ClientMgr:isPC() then
		getglobal("GameSetFrameHotkeyBtn"):Show();
	else
		getglobal("GameSetFrameHotkeyBtn"):Hide();
	end
	]]

	if ClientCurGame:isInGame() and not getglobal("GameSetFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end
	setOfficialWeb();

	ClientCurGame:setInSetting(true);


	--改为读取配置文件 或者999渠道
	local apiid = ClientMgr:getApiId()
	if  ( ns_version and ns_version.btn and ns_version.btn.langbtn == 1) or (apiid == 999) then
		getglobal('GameSetFrameBaseLangBtn'):Show();
		getglobal('GameSetFrameBaseLangTitle'):Show();	
	end

end


function GameSetFrame_OnHide()
	if ClientCurGame:isInGame() and not getglobal("GameSetFrame"):IsRehide()  then
		Log("GameSetFrame_OnShow setOperateUI(false)");
		ClientCurGame:setOperateUI(false);
	end

	ClientCurGame:setInSetting(false);
	ClearHotkey();
end

function GameSetFrameCloseBtn_OnClick()		
	getglobal("GameSetFrame"):Hide();
end

function GameSetFrameBaseBtn_OnClick()
	if not getglobal("GameSetFrameBase"):IsShown() then
		UpdateGameSetFrameLable("GameSetFrameBaseBtn");
		ShowCurGameSetFrame("GameSetFrameBase");
		getglobal("GameSetFrameChenDi2"):SetHeight(510); --设置土黄色底板大小
	else
		this:SetChecked(false);
	end
end

function GameSetFrameControlBtn_OnClick()
	if not getglobal("GameSetFrameControl"):IsShown() then
		UpdateGameSetFrameLable("GameSetFrameControlBtn");
		ShowCurGameSetFrame("GameSetFrameControl");
		getglobal("GameSetFrameChenDi2"):SetHeight(560); --设置土黄色底板大小
	else
		this:SetChecked(false);
	end
end

function GameSetFrameAdvancedBtn_OnClick()
	if not getglobal("GameSetFrameAdvanced"):IsShown() then
		UpdateGameSetFrameLable("GameSetFrameAdvancedBtn");
		ShowCurGameSetFrame("GameSetFrameAdvanced");
		getglobal("GameSetFrameChenDi2"):SetHeight(510); --设置土黄色底板大小
	else
		this:SetChecked(false);
	end
end

function GameSetFrameOtherBtn_OnClick()
	if not getglobal("GameSetFrameOther"):IsShown() then
		UpdateGameSetFrameLable("GameSetFrameOtherBtn");
		ShowCurGameSetFrame("GameSetFrameOther");
		getglobal("GameSetFrameChenDi2"):SetHeight(510); --设置土黄色底板大小
		if IsOverseasVer() then
			getglobal("GameSetFrameOtherNetworkDiagnose"):Show();
		else
			getglobal("GameSetFrameOtherNetworkDiagnose"):Hide();
		end
	else
		this:SetChecked(false);
	end
end

function GameSetFrameHotkeyBtn_OnClick()
	if not getglobal("GameSetFrameHotkey"):IsShown() then
		UpdateGameSetFrameLable("GameSetFrameHotkeyBtn");
		ShowCurGameSetFrame("GameSetFrameHotkey");
		getglobal("GameSetFrameChenDi2"):SetHeight(510); --设置土黄色底板大小
	else
		this:SetChecked(false);
	end
end

function UpdateGameSetFrameLable(btnName)
	local t_GameSetLabel = {"GameSetFrameBaseBtn", "GameSetFrameControlBtn", "GameSetFrameAdvancedBtn", "GameSetFrameOtherBtn", "GameSetFrameHotkeyBtn",}

	for i=1,#(t_GameSetLabel) do
		if HasUIFrame(t_GameSetLabel[i]) then
			local btn = getglobal(t_GameSetLabel[i]);
			local name = getglobal(t_GameSetLabel[i].."Name");		
			if t_GameSetLabel[i] == btnName then
				name:SetTextColor(98, 65, 48);
			else
				btn:SetChecked(false);
				name:SetTextColor(205, 174, 129);
			end
		end
	end
end

function ShowCurGameSetFrame(frameName)
	local t_GameSetFrame = {"GameSetFrameBase", "GameSetFrameControl", "GameSetFrameAdvanced", "GameSetFrameOther", "GameSetFrameHotkey",}

	for i=1,#(t_GameSetFrame) do
		if t_GameSetFrame[i] == frameName then
			getglobal(t_GameSetFrame[i]):Show();
		else
			getglobal(t_GameSetFrame[i]):Hide();
		end
	end
end

--“基础”设置
function GameSetFrameBase_OnShow()
	getglobal("GameSetFrameTitle"):SetText(GetS(584));
	UpdateBaseSet();
	if ClientCurGame:isInGame() and not getglobal("GameSetFrameBase"):IsReshow() then
		Log("GameSetFrameBase_OnShow setOperateUI(true)");
		ClientCurGame:setOperateUI(true);
	end
end

function GameSetFrameBase_OnHide()
	if ClientCurGame:isInGame() and not getglobal("GameSetFrameBase"):IsRehide() then
		Log("GameSetFrameBase_OnHide setOperateUI(false)");
		ClientCurGame:setOperateUI(false);
	end
end

--修改名字
function BaseMotifyName_OnClick()
	if AccountManager:getUin() == 0 then return end

	if ClientCurGame:isInGame() then
		ShowGameTips(GetS(125), 3);
	else
		getglobal("NickModifyFrame"):Show();
	end
end

function UpdateBaseSet()
	local uin = GetMyUin();
	getglobal("GameSetFrameBaseMini"):SetText(uin);
	uin = tonumber(uin);

	if uin and uin > 0 then
		getglobal("GameSetFrameBaseName"):SetText(AccountManager:getNickName());
	else
		getglobal("GameSetFrameBaseName"):SetText("");
	end

	local GameSetFrameBaseConfigureTitle = getglobal("GameSetFrameBaseConfigureTitle")
	local GameSetFrameBaseConfigureBar = getglobal("GameSetFrameBaseConfigureBar")
	local cfgVal = ClientMgr:getGameData("configure");						--配置
	if cfgVal == 1 then
		GameSetFrameBaseConfigureTitle:SetText(GetS(49));
		GameSetFrameBaseConfigureBar:SetValue(0);
	elseif cfgVal == 2 then
		GameSetFrameBaseConfigureTitle:SetText(GetS(48));
		GameSetFrameBaseConfigureBar:SetValue(50);
	else
		GameSetFrameBaseConfigureTitle:SetText(GetS(47));
		GameSetFrameBaseConfigureBar:SetValue(100);
	end

	local GameSetFrameBaseViewTitle = getglobal("GameSetFrameBaseViewTitle")
	local GameSetFrameBaseViewBar = getglobal("GameSetFrameBaseViewBar")
	local viewVal = ClientMgr:getGameData("view");	--视角
	local GameSetFrameBaseHideUITitle = getglobal("GameSetFrameBaseHideUITitle")
	local GameSetFrameBaseHideUISwitch = getglobal("GameSetFrameBaseHideUISwitch");	
	if viewVal == 1 then
		GameSetFrameBaseViewTitle:SetText(GetS(52));
		GameSetFrameBaseViewBar:SetValue(1);
	elseif viewVal == 3 then
		GameSetFrameBaseViewTitle:SetText(GetS(51));
		GameSetFrameBaseViewBar:SetValue(50);
	else
		GameSetFrameBaseViewTitle:SetText(GetS(50));
		GameSetFrameBaseViewBar:SetValue(100);
	end

	if ClientCurGame:isInGame() then
		GameSetFrameBaseHideUISwitch:Show();
		GameSetFrameBaseHideUITitle:Show();
		SetSwitchBtnState("GameSetFrameBaseHideUISwitch", ClientMgr:getGameData("hideui"));
	else
		GameSetFrameBaseHideUISwitch:Hide();
		GameSetFrameBaseHideUITitle:Hide();
	end

	getglobal("GameSetFrameBaseBrightnessBar"):SetValue(ClientMgr:getGameData("screenbright"));			--画面亮度
	
	SetSwitchBtnState("GameSetFrameBasePeaceSwitch", ClientMgr:getGameData("peacemodel"));		--和平模式
	getglobal("GameSetFrameBaseVolumeBar"):SetValue(ClientMgr:getGameData("volume"));				--音量
	SetSwitchBtnState("GameSetFrameBaseMusicSwitch", ClientMgr:getGameData("musicopen"));		--音乐开关
	SetSwitchBtnState("GameSetFrameBaseSoundSwitch", ClientMgr:getGameData("soundopen"));		--音效开关
	SetSwitchBtnState("GameSetFrameBaseVoiceSwitch", ClientMgr:getGameData("voiceopen"));		--语音开关

	-- LLDO:是否显示环境切换按钮
	SettingFrameIsShowSwitchEnvBtn();
end

--“控制”设置
function GameSetFrameControl_OnLoad()
	if ClientMgr:isPC() then
		getglobal("GameSetFrameControlClassicalTitle"):Hide();
		getglobal("GameSetFrameControlClassicalSwitch"):Hide();
		getglobal("GameSetFrameControlRockerTitle"):Hide();
		getglobal("GameSetFrameControlRockerSwitch"):Hide();

		getglobal("GameSetFrameControlSensitivityTitle"):SetPoint("topleft", "GameSetFrameChenDi2", "topleft", 33, 30);	
	else
		getglobal("GameSetFrameControlClassicalTitle"):Show();
		getglobal("GameSetFrameControlClassicalSwitch"):Show();
		getglobal("GameSetFrameControlRockerTitle"):Show();
		getglobal("GameSetFrameControlRockerSwitch"):Show();

		getglobal("GameSetFrameControlSensitivityTitle"):SetPoint("topleft", "GameSetFrameChenDi2", "topleft", 33, 315);
	end
end

function GameSetFrameControl_OnShow()
	getglobal("GameSetFrameTitle"):SetText(GetS(585));
	UpdateControlSet();
	if ClientCurGame:isInGame() and not getglobal("GameSetFrameControl"):IsReshow() then
		Log("GameSetFrameControl_OnShow setOperateUI(true)");
		ClientCurGame:setOperateUI(true);
	end

	if ClientMgr:isMobile() then
		getglobal("GameSetFrameControlQHeartTitle"):Show()
		getglobal("GameSetFrameControlQHeartSwitch"):Show()
	else
		getglobal("GameSetFrameControlQHeartTitle"):Show()
		getglobal("GameSetFrameControlQHeartSwitch"):Show()
	end
end

function GameSetFrameControl_OnHide()
	if ClientCurGame:isInGame() and not getglobal("GameSetFrameControl"):IsRehide() then
		Log("GameSetFrameControl_OnHide setOperateUI(false)");
		ClientCurGame:setOperateUI(false);
	end
end

function UpdateControlSet()
	getglobal("GameSetFrameControlSensitivityBar"):SetValue(ClientMgr:getGameData("sensitivity"));		--灵敏度
	SetSwitchBtnState("GameSetFrameControlReversalYSwitch", ClientMgr:getGameData("reversalY"));	--反转Y轴
	SetSwitchBtnState("GameSetFrameControlLeftHandedSwitch", ClientMgr:getGameData("lefthanded"));	--左撇子模式
	SetSwitchBtnState("GameSetFrameControlQHeartSwitch", ClientMgr:getGameData("sight"));		--准心模式
	SetSwitchBtnState("GameSetFrameControlAutoJumpSwitch", ClientMgr:getGameData("autojump"));	--自动跳跃
	SetSwitchBtnState("GameSetFrameControlCameraShakeSwitch", ClientMgr:getGameData("camerashake"));	--镜头摇晃
	SetSwitchBtnState("GameSetFrameControlRadarSteeringSwitch",ClientMgr:getGameData("radarSteering"));	--雷达转向
--	SetSwitchBtnState("GameSetFrameControlClassicalSwitch", ClientMgr:getGameData("classical"));
--	SetSwitchBtnState("GameSetFrameControlRockerSwitch", ClientMgr:getGameData("rocker"));

	SetControlMoveSwithState();
end

function ControlMoveSwitch_OnClick()
	if ClientMgr:getGameData("classical") > 0 then	--经典模式
		ClientMgr:setGameData("classical", 0);
		ClientMgr:setGameData("rocker", 1);
	else
		ClientMgr:setGameData("classical", 1);
		ClientMgr:setGameData("rocker", 0);
	end

	SetControlMoveSwithState();
	ClientMgr:appalyGameSetData();
end

function SetControlMoveSwithState()
	local classicalCheck 	= getglobal("GameSetFrameControlClassicalSwitchCheck");
	local rockerCheck	 = getglobal("GameSetFrameControlRockerSwitchCheck");
	if ClientMgr:getGameData("classical") > 0 then	--经典模式
		rockerCheck:Hide();
		classicalCheck:Show();
	else
		classicalCheck:Hide();
		rockerCheck:Show();
	end

	local radarSteeringVal = ClientMgr:getGameData("radarSteering");	
	local radarSteeringWarning = getglobal("GameSetFrameControlRadarSteeringWarning");
	if radarSteeringVal == 0 then
		radarSteeringWarning:SetText(GetS(3908));
	else
		radarSteeringWarning:SetText(GetS(3909));
	end
end

--“高级”设置
function GameSetFrameAdvanced_OnShow()
	getglobal("GameSetFrameTitle"):SetText(GetS(586));
	UpdateAdvancedSet();

	if ClientCurGame:isInGame() and not getglobal("GameSetFrameAdvanced"):IsReshow() then
		Log("GameSetFrameAdvanced_OnShow setOperateUI(true)");
		ClientCurGame:setOperateUI(true);
	end
end

function GameSetFrameAdvanced_OnHide()
	if ClientCurGame:isInGame() and not getglobal("GameSetFrameAdvanced"):IsRehide() then
		Log("GameSetFrameAdvanced_OnHide setOperateUI(false)");
		ClientCurGame:setOperateUI(false);
	end
end

function UpdateAdvancedSet()
	local GameSetFrameAdvancedVDistanceTitle = getglobal("GameSetFrameAdvancedVDistanceTitle")
	local GameSetFrameAdvancedVDistanceBar = getglobal("GameSetFrameAdvancedVDistanceBar")
	
	local viewDval = ClientMgr:getGameData("view_distance");					--视野距离
	if viewDval == 1 then
		GameSetFrameAdvancedVDistanceTitle:SetText(GetS(55));
		GameSetFrameAdvancedVDistanceBar:SetValue(1);
	elseif viewDval == 2 then
		GameSetFrameAdvancedVDistanceTitle:SetText(GetS(54));
		GameSetFrameAdvancedVDistanceBar:SetValue(25);
	elseif viewDval == 3 then
		GameSetFrameAdvancedVDistanceTitle:SetText(GetS(53));
		GameSetFrameAdvancedVDistanceBar:SetValue(100);
	elseif viewDval == 5 then
		GameSetFrameAdvancedVDistanceTitle:SetText(GetS(853));
		GameSetFrameAdvancedVDistanceBar:SetValue(750);
	else
		GameSetFrameAdvancedVDistanceTitle:SetText(GetS(854));
		GameSetFrameAdvancedVDistanceBar:SetValue(1000);
	end

	local fogVal = ClientMgr:getGameData("fog");
	local bar = getglobal("GameSetFrameAdvancedFogBar")
	local title = getglobal("GameSetFrameAdvancedFogTitle")						
	if fogVal == 2 then										--雾效
		title:SetText(GetS(877));
		bar:SetValue(100);
	elseif fogVal == 1 then
		title:SetText(GetS(876));
		bar:SetValue(50);
	else
		title:SetText(GetS(875));
		bar:SetValue(0);
	end
	
	local treeShapeVal = ClientMgr:getGameData("treeshape");
	local treeShapeTitle =  getglobal("GameSetFrameAdvancedTreeTitle");
	if treeShapeVal == 0 then
		treeShapeTitle:SetText(GetS(6011));
	else
		treeShapeTitle:SetText(GetS(6012));
	end
	SetSwitchBtnState("GameSetFrameAdvancedTreeShapeSwitch",ClientMgr:getGameData("treeshape"));

	if ClientMgr:isMobile() then
		getglobal("GameSetFrameAdvancedVibrateTitle"):Show();
		getglobal("GameSetFrameAdvancedVibrateSwitch"):Show();
		SetSwitchBtnState("GameSetFrameAdvancedVibrateSwitch", ClientMgr:getGameData("vibrate"));		--震动开关

		--实时光影/水面特效
		--[[
		if ClientMgr:getPlatform() == PLATFORM_APPLE then
			getglobal("GameSetFrameAdvancedShadowTitle"):Hide();
			getglobal("GameSetFrameAdvancedReflectTitle"):Hide();
			getglobal("GameSetFrameAdvancedShadowReflectTip"):Hide();
			getglobal("GameSetFrameAdvancedShadowSwitch"):Hide();
			getglobal("GameSetFrameAdvancedReflectSwitch"):Hide();
		else
			getglobal("GameSetFrameAdvancedShadowTitle"):Show();
			getglobal("GameSetFrameAdvancedReflectTitle"):Show();
			getglobal("GameSetFrameAdvancedShadowReflectTip"):Show();
			getglobal("GameSetFrameAdvancedShadowSwitch"):Show();
			getglobal("GameSetFrameAdvancedReflectSwitch"):Show();
		end
		]]
		getglobal("GameSetFrameAdvancedShadowTitle"):Show();
		getglobal("GameSetFrameAdvancedReflectTitle"):Show();
		getglobal("GameSetFrameAdvancedShadowReflectTip"):Show();
		getglobal("GameSetFrameAdvancedShadowSwitch"):Show();
		getglobal("GameSetFrameAdvancedReflectSwitch"):Show();
	else
		getglobal("GameSetFrameAdvancedVibrateTitle"):Hide();
		getglobal("GameSetFrameAdvancedVibrateSwitch"):Hide();

		--实时光影/水面特效
		if true then
			getglobal("GameSetFrameAdvancedShadowTitle"):Show();
			getglobal("GameSetFrameAdvancedReflectTitle"):Show();
			getglobal("GameSetFrameAdvancedShadowReflectTip"):Show();
			getglobal("GameSetFrameAdvancedShadowSwitch"):Show();
			getglobal("GameSetFrameAdvancedReflectSwitch"):Show();
		else
			--暂时屏蔽
			getglobal("GameSetFrameAdvancedShadowTitle"):Hide();
			getglobal("GameSetFrameAdvancedReflectTitle"):Hide();
			getglobal("GameSetFrameAdvancedShadowReflectTip"):Hide();
			getglobal("GameSetFrameAdvancedShadowSwitch"):Hide();
			getglobal("GameSetFrameAdvancedReflectSwitch"):Hide();
		end
	end
	
	--读取配置文件, 设置按钮状态
	SetSwitchBtnState("GameSetFrameAdvancedShadowSwitch", ClientMgr:getGameData("shadow"));		--实时光影
	SetSwitchBtnState("GameSetFrameAdvancedReflectSwitch", ClientMgr:getGameData("reflect"));	--水面特效

	--[[
	local GameSetFrameAdvancedVibrateTitle = getglobal("GameSetFrameAdvancedVibrateTitle")
	local GameSetFrameAdvancedVibrateSwitch = getglobal("GameSetFrameAdvancedVibrateSwitch")
	if ClientCurGame:isInGame() then
		GameSetFrameAdvancedVibrateTitle:Show();
		GameSetFrameAdvancedVibrateSwitch:Show();
		SetSwitchBtnState("GameSetFrameAdvancedVibrateSwitch", ClientMgr:getGameData("vibrate"));	--震动开关
	else

		GameSetFrameAdvancedVibrateTitle:Hide();
		GameSetFrameAdvancedVibrateSwitch:Hide();
	end
	]]

	--种子	
	local seedFont 	= getglobal("GameSetFrameAdvancedSeed");
	local seedBkg	= getglobal("GameSetFrameAdvancedSeedBkg");
	local seedTitle	= getglobal("GameSetFrameAdvancedSeedTitle");

	seedFont:Show();
	seedBkg:Show();
	seedTitle:Show();
	if ClientCurGame:isInGame() then
		local gameType = AccountManager:getMultiPlayer();
		if gameType == 2 then --客机
			seedFont:Hide();
			seedBkg:Hide();
			seedTitle:Hide();
		end
		local seed = AccountManager:getCurWorldSeed()
		if seed ~= "" then
			seedFont:SetText(seed);
		else		
			seedFont:SetText(GetS(58));
		end
	else
		seedFont:SetText(GetS(3592))
	end
end

function SeedNetworkDiagnose_OnClick()
	-- body
end

function FPS_OnClick()
	DebugMgr:renderInfoSwitchFPS();
end

--其它设置
function  GameSetFrameOther_OnLoad()
	local appid = ClientMgr:getApiId();
	if appid < 300 then
		getglobal("GameSetFrameOtherAgreement"):SetText(GetS(3866), 109, 109, 109);
		getglobal("GameSetFrameOtherAgreement3"):SetText(GetS(3868), 98, 65, 48);
	elseif appid > 300 then
		getglobal("GameSetFrameOtherAgreement"):SetText(GetS(9225), 109, 109, 109);
		getglobal("GameSetFrameOtherAgreement3"):SetText(GetS(9226), 98, 65, 48);
	end
	getglobal("GameSetFrameOtherAgreement2"):Show();
	getglobal("GameSetFrameOtherAgreement3"):Show();


	if ClientMgr:getGameData("fpsbuttom") == 1 then
		DebugMgr:setRenderInfoFPS(false);
	else
		DebugMgr:setRenderInfoFPS(true);
	end

end
function GameSetFrameOther_OnShow()
	getglobal("GameSetFrameTitle"):SetText(GetS(6212));
	UpdateOtherSet();

	if ClientMgr:getApiId() == 6 then	--电信
		getglobal("GameSetFrameOtherAbout"):Show();

		local version = ClientMgr:clientVersionToStr(ClientMgr:clientVersion())
		getglobal("GameSetFrameOtherAboutTitle"):SetText("迷你世界("..version..")");
		local text = "超好玩沙盒创造手游，随时随地联机大战\n联系客服：官方QQ群  238888083\n本游戏版权归深圳市迷你玩科技有限公司所有，游戏中的文字、图片等内容均为游戏版权所有者的个人态度或立场，炫彩互动（中国电信）对此不承担任何法律责任。"
		getglobal("GameSetFrameOtherAboutContent"):SetText(text, 255, 255, 255);
	else
		getglobal("GameSetFrameOtherAbout"):Show();
	end

	if ClientCurGame:isInGame() and not getglobal("GameSetFrameOther"):IsReshow() then
		Log("GameSetFrameOther setOperateUI(true)");
		ClientCurGame:setOperateUI(true);
	end

	if IsOverseasVer() then
		getglobal("GameSetFrameOtherNetworkDiagnose"):Show();
	else
		getglobal("GameSetFrameOtherNetworkDiagnose"):Show();
	end
	

	-- FPS按钮
	if(if_open_show_fps()) then
		getglobal("GameSetFrameOtherSwitchFPS"):Show();
		getglobal("GameSetFrameOtherTitleFPS"):Show();
	else
		getglobal("GameSetFrameOtherSwitchFPS"):Hide();
		getglobal("GameSetFrameOtherTitleFPS"):Hide();
	end
	--LLDO:注销账户按钮
	ShowCloseAccountBtn();

	--欧盟隐私条款
	ShowOverseaPolisyFrameFont();
end

function GameSetFrameOther_OnHide()
	if ClientCurGame:isInGame() and not getglobal("GameSetFrameOther"):IsRehide() then
		Log("GameSetFrameOther_OnHide setOperateUI(false)");
		ClientCurGame:setOperateUI(false);
	end
end

function GameSetFrameOtherAboutMoreGameBtn_OnClick()
	ClientMgr:moreGameEgame();
end

function UpdateOtherSet()
	SetSwitchBtnState("GameSetFrameOtherPopUpsSwitch",ClientMgr:getGameData("popups"));
	SetSwitchBtnState("GameSetFrameOtherSwitchFPS",ClientMgr:getGameData("fpsbuttom"));

	--录像开关
	SetSwitchBtnState("GameSetFrameOtherRecordingInterfaceSwitch", ClientMgr:getGameData("recordingInterface"));


end



------------------------------------GameSetFrameHotkey----------------------
local Hotkey_Type_Max_Num = 5;
local Hotkey_Item_Max_Num = 15
local t_HotKeyType = {};
local t_HotKey = {};
local CurSetHotKey = nil;	--当前要设置的热键控件名
function ModifyKey(keycode)
--	ShowGameTips(keycode, 3);
	if keycode == 27 and ClientCurGame:isInModifyKey() then	--按esc键 退出改键状态
		ClearHotkey();
		return;
	end

	local keyName = DefMgr:getKeyName(keycode);
	if keyName == "" then
		ShowGameTips(GetS(3586), 3);
	else
		local keyName = getglobal(CurSetHotKey):GetClientString();

		local conflictKeyName = ClientMgr:getHotkeyName(keycode);
		if conflictKeyName ~= "" and keyName ~= conflictKeyName then	--有冲突的热键
			local hotkeyDef = DefMgr:getHotkeyDefByKey(conflictKeyName);
			if hotkeyDef ~= nil then
				ShowGameTips(GetS(3587)..hotkeyDef.Name);
				ClientMgr:setOneKeyBindCode(conflictKeyName, 0);
			end
		end

		ClientMgr:setOneKeyBindCode(keyName, keycode);
		UpdateHotkeyBox();
		ClearHotkey();
	end
end

function HotkeyItemTemplateChooseBtn_OnClick()
	local checkBkg = getglobal(this:GetName().."CheckBkg");
	local name = getglobal(this:GetName().."Name");
	if ClientCurGame:isInModifyKey() then
		local frameName = CurSetHotKey;
		ClearHotkey();
		if frameName == nil or this:GetParent() ~= frameName then			
			checkBkg:Show();
			name:SetTextColor(90, 62, 28);
			ShowGameTips(GetS(3591), 3);
			ClientCurGame:setInModifyKey(true);
			CurSetHotKey = this:GetParent();
		end
	else
		checkBkg:Show();
		name:SetTextColor(90, 62, 28);
		ShowGameTips(GetS(3591), 3);
		ClientCurGame:setInModifyKey(true);
		CurSetHotKey = this:GetParent();
	end
end

function RecoveryDefaultHotKey()
	local num = DefMgr:getHotkeyNum();
	for i=1, num do
		local hotkeyDef = DefMgr:getHotkeyDef(i);
		if hotkeyDef ~= nil then
			ClientMgr:setOneKeyBindCode(hotkeyDef.FuncName, hotkeyDef.DefaultCode);
		end
	end

	UpdateHotkeyBox();
end

function UpdateHotkeyBox()
	local height = 0;

	local typeNum = #(t_HotKeyType);
	for i=1, Hotkey_Type_Max_Num do
		local type = getglobal("HotkeyBoxType"..i);
		if i <= typeNum then
			type:Show();
			local title = getglobal(type:GetName().."Title");
			title:SetText(t_HotKeyType[i].Name);

			height = height + UpdateHotkey2Type(t_HotKeyType[i].Type, i);
		else
			type:Hide();
		end
	end

	if height < 480 then
		getglobal("HotkeyBoxPlane"):SetSize(523, 480);
	else
		getglobal("HotkeyBoxPlane"):SetSize(523, height);
	end
end

function GetHotkey2Type(type)
	local t_hotkey = {};
	for i=1, #(t_HotKey) do
		if t_HotKey[i].Type == type then
			table.insert(t_hotkey, t_HotKey[i]);
		end
	end

	return t_hotkey;
end 

function UpdateHotkey2Type(type, index)
	local typeName = getglobal("HotkeyBoxType"..index);
	local t_hotkey = GetHotkey2Type(type);
	local num = #(t_hotkey);

	for i=1, Hotkey_Item_Max_Num do
		local hotkeyItem = getglobal(typeName:GetName().."Item"..i);
		if i <= num then
			hotkeyItem:Show();
			hotkeyItem:SetClientString(t_hotkey[i].FuncName);

			local desc 		= getglobal(hotkeyItem:GetName().."Desc");
			local chooseName	= getglobal(hotkeyItem:GetName().."ChooseBtnName");
				
			desc:SetText(t_hotkey[i].Name);	
			local code = ClientMgr:getGameHotkey(t_hotkey[i].FuncName);
			if code < 0 then
				code = t_hotkey[i].DefaultCode;
			end

			local keyName = DefMgr:getKeyName(code);
			if keyName == "" then
				chooseName:SetText(GetS(3585));
			else
				chooseName:SetText(keyName);
			end
		else
			hotkeyItem:SetClientString("");
			hotkeyItem:Hide();
		end
	end

	local height = 0;
	if num > 1 then
		height = 110+(num-1)*55	
	else	
		height = 110;
	end
	typeName:SetSize(523, height);

	return height+13;
end

function GameSetFrameHotkey_OnLoad()
	for i=1, Hotkey_Type_Max_Num do
		local type = getglobal("HotkeyBoxType"..i);
		if i == 1 then
			type:SetPoint("top", "HotkeyBoxPlane", "top", 0, 0);
		else
			local index = i-1;
			local preType = getglobal("HotkeyBoxType"..index);
			type:SetPoint("top", preType:GetName(), "bottom", 0, 13);
		end
	end

	LoadHotkeyTable();
end

function GameSetFrameHotkey_OnShow()
	getglobal("GameSetFrameTitle"):SetText(GetS(1338));
	if ClientCurGame:isInGame() and not getglobal("GameSetFrameHotkey"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end
	SetArchiveDealMsg(false);
	ClearHotkey();
	getglobal("HotkeyBox"):resetOffsetPos();
	UpdateHotkeyBox();
end

function ClearHotkey()
	if CurSetHotKey ~= nil then
		local bkg = getglobal(CurSetHotKey.."ChooseBtnCheckBkg");
		local name = getglobal(CurSetHotKey.."ChooseBtnName");
		bkg:Hide();
		name:SetTextColor(23, 234, 17);
	end

	ClientCurGame:setInModifyKey(false);
	CurSetHotKey = nil;
end

function GameSetFrameHotkey_OnHide()
	if ClientCurGame:isInGame() and not getglobal("GameSetFrameHotkey"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end
	SetArchiveDealMsg(true);
	ClearHotkey();
end

function GetHotkeyType(type)
	for i=1, #(t_HotKeyType) do
		if t_HotKeyType[i].Type == type then
			return i, true;
		end
	end

	return 0, false;
end

function HasHotkey(index, id)
	for i=1, #(t_HotKeyType[index].KeyIDs) do
		if id == t_HotKeyType[index].KeyIDs[i] then
			return true;
		end
	end

	return false;
end

function LoadHotkeyType(hotkeyDef)
	local index, hasType = GetHotkeyType(hotkeyDef.Type);
	if not hasType then
		table.insert(t_HotKeyType, {Type=hotkeyDef.Type, Name=hotkeyDef.TypeName, KeyIDs={hotkeyDef.ID}});
	else
		if not HasHotkey(index, hotkeyDef.ID) then
			table.insert(t_HotKeyType[index].KeyIDs, hotkeyDef.ID);
		end
	end
end

function LoadHotkeyTable()
	t_HotKeyType = {};
	t_HotKey = {};
	local num = DefMgr:getHotkeyNum();
	for i=1, num do
		local hotkeyDef = DefMgr:getHotkeyDef(i);
		if hotkeyDef ~= nil then
			LoadHotkeyType(hotkeyDef);
			table.insert(t_HotKey, hotkeyDef);
		end
	end
end
---------------------------------NickModifyFrame-------------------------------
local Free_Modify_Num 	= 1;
--local ModifyCost	= 300;
function NickModifyFrame_OnShow()
	local edit 	= getglobal("NickModifyFrameContentNameEdit");
	local costFont 	= getglobal("NickModifyFrameContentNeedCost");
	local modifyNum = AccountManager:getAccountData():getNickModify();
	edit:Clear();
	local cost 	= 0;
	if modifyNum < Free_Modify_Num then
		costFont:SetText(0);
		cost = 0;
	else
		local renameCost = AccountManager:getAccountData():getNickModifyCost();
		costFont:SetText(renameCost);
		cost = renameCost;
	end
	local hasMini	= AccountManager:getAccountData():getMiniCoin();

	if ClientCurGame:isInGame() and not getglobal("NickModifyFrame"):IsReshow() then
		Log("NickModifyFrame_OnShow setOperateUI(true)");
		ClientCurGame:setOperateUI(true);
	end

	SetCurEditBox("NickModifyFrameContentNameEdit");
end

function NickModifyFrame_OnHide()
	if ClientCurGame:isInGame() and not getglobal("NickModifyFrame"):IsRehide() then
		Log("NickModifyFrame_OnHide setOperateUI(false)");
		ClientCurGame:setOperateUI(false);
	end
end

function NickModifyNameEdit_OnEnterPressed()
	NickModifyFrameModifyBtn_OnClick();
end

function NickModifyFrameModifyBtn_OnClick()
	local costMini 	= 0;
	local modifyNum = AccountManager:getAccountData():getNickModify();
	if modifyNum < Free_Modify_Num then
		costMini = 0;
	else
		costMini = AccountManager:getAccountData():getNickModifyCost();
	end
	local hasMini	= AccountManager:getAccountData():getMiniCoin();
	if hasMini >= costMini then
		local edit = getglobal("NickModifyFrameContentNameEdit");
		local editText = edit:GetText();
		
		if CheckFilterString(editText) then	--提示角色名有敏感词
			return;
		end

		if editText == "" then			--提示角色名不能为空			
			ShowGameTips(GetS(45), 3)
			return;
		end
		if not AccountManager:requestCheckNickname(editText) then		--提示角色名已存在
			ShowGameTips(GetS(46), 3)
			return;
		end
		if string.find(editText, "#") then		--提示“#”号
			ShowGameTips(GetS(358), 3);
			return
		end

		if AccountManager:getAccountData():notifyServerAddNickModify(costMini) ~= 0 then
			--ShowGameTips(DefMgr:getStringDef(282), 3);
			return;
		end
		
		if AccountManager:requestModifyRole(editText, AccountManager:getRoleModel(), AccountManager:getRoleSkinModel(), false) then			
			ShowGameTips(GetS(126)..editText, 3);
			getglobal("NickModifyFrame"):Hide();

			getglobal("LobbyFrameHeadInfoRoleName"):SetText(AccountManager:getNickName());
			getglobal("MiniLobbyFrameTopRoleInfoName"):SetText(AccountManager:getBlueVipIconStr(AccountManager:getUin())..AccountManager:getNickName(), 98, 65, 48);
			getglobal("GameSetFrameBaseName"):SetText(AccountManager:getNickName());
			
			PlayerCenterFrame_dataChange(2);  --名字修改			

			--统计消耗迷你币
			if costMini > 0 then
				local name = "修改名字";
				ClientMgr:statisticsGamePurchaseMiniCoin(name, 1, costMini);
			end
		end
	else
		local lackMiniNum = costMini - hasMini;
		--[[
		local cost = math.ceil(lackMiniNum/10);
		local buyNum = cost * 10;
		cost,buyNum = GetPayRealCost(cost);
		]]
		local cost, buyNum = GetPayRealCost(lackMiniNum);
		local text = GetS(453, cost, buyNum);
		StoreMsgBox(6, text, GetS(456), -1, lackMiniNum, costMini, nil, NotEnoughMiniCoinCharge, cost);
	end
end

function NickModifyFrameCancelBtn_OnClick()

	local edit = getglobal("NickModifyFrameContentNameEdit");
	local editText = edit:GetText();

	--检测cmd
	if string.find(editText, "#") then		--提示#号
		if  editText == "#mini" .. "w1006" then
			getglobal( "GameSetFrame" ):Hide();
			getglobal( "JumpEnvFrame" ):Show();
		else
			local msg_ = ClientMgr:checkCmd( editText );
			if msg_ and #msg_ > 0 then
				ShowGameTips(msg_, 3);
			end
		end
	end

	getglobal("NickModifyFrame"):Hide();	
end

-------------------------------------OutGameConfirmFrame-------------------------------------------------
local WaitTimeOutGameConfirm = 10;
local OutGameType;	--1返回主菜单 2退出整个游戏
function SetOutGameConfirm(type)
	OutGameType = type;
	getglobal("SetMenuFrame"):Hide();
	getglobal("OutGameConfirmFrame"):Show();
end

function OutGameConfirmFrameLeftBtn_OnClick()
	if OutGameType == 1 then
		GoToMainMenu();
	elseif OutGameType == 2 then
		GameExit();
	end
end

function OutGameConfirmFrameRightBtn_OnClick()
	getglobal("OutGameConfirmFrame"):Hide();
end

function OutGameConfirmFrame_OnLoad()
	this:setUpdateTime(1);
	getglobal("OutGameConfirmFrameDesc"):SetText(GetS(3590), 98, 65, 48);
end

function OutGameConfirmFrame_OnShow()
	WaitTimeOutGameConfirm = 10;
	local text = GetS(3588, WaitTimeOutGameConfirm);
	getglobal("OutGameConfirmFrameCloseTips"):SetText(text);
	ClientMgr:sendStatistics(false, true);
	if ClientCurGame:isInGame() and not getglobal("OutGameConfirmFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end
end

function OutGameConfirmFrame_OnHide()
	if ClientCurGame:isInGame() and not getglobal("OutGameConfirmFrame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end
end

function OutGameConfirmFrame_OnUpdate()
	WaitTimeOutGameConfirm = WaitTimeOutGameConfirm - arg1;
	if WaitTimeOutGameConfirm <= 0 then
		this:Hide();
	else
		local text = GetS(3588, WaitTimeOutGameConfirm);
		getglobal("OutGameConfirmFrameCloseTips"):SetText(text);
	end
end
-------------------------------------CrashToolsOutGameFrame-------------------------------------------------
local WaitTimeCrashToolsOutGameConfirm = 10;

function CrashToolsOutGame(str)
	WaitTimeCrashToolsOutGameConfirm = 10;
	local text = GetS(3588, WaitTimeCrashToolsOutGameConfirm);
	local desc = GetS(3724, str);
	getglobal("CrashToolsOutGameFrameDesc"):SetText(desc, 98, 65, 48);
	getglobal("CrashToolsOutGameFrameCloseTips"):SetText(text);
	getglobal("CrashToolsOutGameFrame"):Show();
	ClientMgr:sendStatistics(false, true);
end

function CrashToolsOutGameFrame_OnLoad()
	this:setUpdateTime(1);
end

function CrashToolsOutGameFrame_OnUpdate()
	WaitTimeCrashToolsOutGameConfirm = WaitTimeCrashToolsOutGameConfirm - arg1;
	if WaitTimeCrashToolsOutGameConfirm <= 0 then
		ReportCrackToolsInfo();
		ClientMgr:gameExit();
	else
		local text = GetS(3588, WaitTimeCrashToolsOutGameConfirm);
		getglobal("CrashToolsOutGameFrameCloseTips"):SetText(text);
	end
end

function CrashToolsOutGameFrame_OnShow()

end
function CrashToolsOutGameFrame_OnHide()

end


function QQGameLogoFrame_OnLoad()
	this:setUpdateTime(0.1);
end
function QQGameLogoFrame_OnShow()

end
function QQGameLogoFrame_OnHide()

end
function QQGameLogoFrame_OnUpdate()
	if ClientMgr:getApiId() == 101 or ClientMgr:getApiId() == 116 then
		if ClientCurGame:isInGame() then
			getglobal("QQGameLogoFrame"):SetPoint("bottomleft", "GongNengFrame", "bottomleft", 0, 0);
		else
			getglobal("QQGameLogoFrame"):SetPoint("top", "GongNengFrame", "top", 0, 26);
		end
	end
end

function ScreenshotHighRes_OnClick()
	if ClientCurGame:isInGame() then
		if CSOWorld:isGmCommandsEnabled() then
			Snapshot:requestSnapshot(674, 377, true);
		end
	end
end


--
function SettingFrameLangBtn_OnClick()
	getglobal("GameSetFrame"):Hide();
	getglobal("SwitchLangFrame"):Show();
end

-----------------------------------------------------LLDO:切换环境--------------------------------------------------------------------
-- 是否是ios版
function SettingFrameIsIosVersion()
	local apiid = ClientMgr:getApiId();
	Log("SettingFrameIsIosVersion: apiid = " .. apiid);

	-- 测试:  or apiid == 999
	if apiid == 45 or apiid == 345 or apiid == 999 then
		--测试时把999也当ios环境.
		return true;
	else
		return false;
	end
end

-- 是否显示切换环境按钮(仅ios显示, apiid == 45 or 345.)
function SettingFrameIsShowSwitchEnvBtn()
	Log("SettingFrameIsShowSwitchEnvBtn:");
	local btn = getglobal("GameSetFrameBaseSwitchEnvBtn");

	if SettingFrameIsIosVersion() then
		btn:Show();
	else
		btn:Show();
	end

end

-- 点击切换环境按钮
function SettingFrameSwitchEnvBtn_OnClick()
	Log("SettingFrameSwitchEnvBtn_OnClick:");

	ShowSwitchEvnConfirmBox();
end

-- 获取待切换的环境的env号和描述信息
function GetEnvInfoOfSwitch()
	local env = get_game_env();
	local text = GetS(1117);

	--测试加上测试服: or env == 1
	if env == 0 or env == 1 then
		--当前是正式服
		env = 10;
		text = GetS(1118);
	elseif env == 10 then
		--当前是海外服
		env = 0;
		text = GetS(1117);
	else

	end

	return env, text;
end

-- 切换环境二级确认框
function ShowSwitchEvnConfirmBox()
	Log("ShowSwitchEvnConfirmBox:");

	local env = -1;
	local text = "";

	env, text = GetEnvInfoOfSwitch();
	Log("env=" .. env .. "text=" ..text);

	--回调, 设置环境.
	local Fun = function(btn)
					if  btn == 'left' then
						--切换服务器成功上报
						SwitchEvnBtnConfirmEvent();

						set_game_env(env);
						ClientMgr:gameExit();
					end
				end

	if env >= 0 then
		getglobal("GameSetFrame"):Hide();
		MessageBox(5, GetS(1116, text), Fun);
	end
end

-- 切换环境事件上报, isNew = 0:老号, =1:新号.
function SwitchEvnBtnConfirmEvent()
	Log("SwitchEvnBtnConfirmEvent:");
	local isNew = 0;
	local t = AccountManager:getSvrTime() - CSMgr:getAccountCreateTime();

	if t > 0 and t < 24 * 60 * 60 then
		Log("new!");
		isNew = 1;
	end

	Log("isNew = " .. isNew .. ", time = " .. t);
	statisticsGameEvent(9010, "%d", isNew);
	ClientMgr:sendStatistics(false, true);

	local tag = nil;
	local switchEvnDatas = container.load_from_file_by_account and container:load_from_file_by_account("switch_evn") or nil;

	if switchEvnDatas then
		print("kekeke load_from_file_by_account:", switchEvnDatas);
		if AccountManager:isSameDay(switchEvnDatas.last_switch_time, os.time()) then
			print("kekeke load_from_file is isSameDay");
			if switchEvnDatas.tag == "switched" then
				tag = "statistics";
				statisticsGameEvent(9011);
				ClientMgr:sendStatistics(false, true);
			end
		else
			tag = "switched";
		end
	else
		print("kekeke load_from_file_by_account is nil");
		tag = "switched";
	end


	if tag then
		switchEvnDatas = {last_switch_time=os.time(), tag=tag};
		print("kekeke save_to_file_by_account:", switchEvnDatas);
		if container.save_to_file_by_account then
			container:save_to_file_by_account("switch_evn", switchEvnDatas);
		end
	end
end

-- 切换账号失败, 弹出切换环境/邮箱找回窗口.
function ShowSwitchEnvAndMailFrame(nType)
	Log("SwitchMiniFailed_ShowSwitchEnvFrame: nType = " .. nType);
	--nType == 1: 密码错误
	--nType == 2: 账号不存在或服务器错误.

	if SettingFrameIsIosVersion() then
		local frame = getglobal("SwitchEnvAndMailFrame");
		local leftBtn = getglobal("SwitchEnvAndMailFrameLeftBtnName");
		local rightBtn = getglobal("SwitchEnvAndMailFrameRightBtnName");
		local desc = getglobal("SwitchEnvAndMailFrameDesc");

		if nType == 1 then
			--left: 切换服务器, right: 邮箱找回
			frame:SetClientString("密码错误");
			leftBtn:SetText(GetS(1115));
			--rightBtn:SetText(GetS(6083)); --暂时改为取消.
			rightBtn:SetText(GetS(3018));
			desc:SetText(GetS(1113));
		elseif nType == 2 then
			--left: 切换服务器, right: 取消
			frame:SetClientString("账号不存在或服务器错误");
			leftBtn:SetText(GetS(1115));
			rightBtn:SetText(GetS(3018));
			desc:SetText(GetS(1114));
		else
			frame:SetClientString("密码错误");
			leftBtn:SetText(GetS(1115));
			rightBtn:SetText(GetS(3018));
			desc:SetText(GetS(1113));
		end

		getglobal("SwitchEnvAndMailFrame"):Show();
	end
end

function SwitchEnvAndMailFrame_Show()
	
end

-- left: 切换环境
function SwitchEnvAndMailFrameLeftBtn_OnClick()
	getglobal("SwitchEnvAndMailFrame"):Show();

	ShowSwitchEvnConfirmBox();
end

-- right: 1.取消, 2. 邮箱找回
function SwitchEnvAndMailFrameRightBtn_OnClick()
	getglobal("SwitchEnvAndMailFrame"):Show();

	--getglobal("AccountLoginFrame"):Show();

	local frame = getglobal("SwitchEnvAndMailFrame");
	local clientString = frame:GetClientString();
	
	if clientString == "密码错误" then
		--邮箱找回. 暂时改为取消.
		--ShowEmailValidateFrame(3);
	elseif clientString == "账号不存在或服务器错误" then
		--取消.
	else
		--取消.
	end
end

