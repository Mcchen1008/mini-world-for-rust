
IsOpenTrack 	= true;

FastOnlineWID = 0;	--快速联机的存档ID 

local MiniWorksMapShare_CurrentWid = 0;		--当前要分享的地图ID
local MiniWorksMapShare_CurrentUserUin = 0;	--LLTODO:当前地图详情页的作者uin, 访问个人中心的时候用
local MiniWorksMapShare_CurrentMap = {};	--当前地图
local MiniWorksMap_CommentNumForOnce = 15;  --一次加载评论的条数

local FristScreenshotRedTagTips = true;

function DownMapMaxNum() --下载存档的最大数量
	if ClientMgr:getApiId() == 999 then
		return 999;
	end

	return 20;
end

function DownRecordMapMaxNum() --下载存档的最大数量
	if ClientMgr:getApiId() == 999 then
		return 999;
	end

	return 20;
end
function IsNoArchiveLimitUser( uId ) --迷你号2000以下的玩家不限制存档位
	local uin = uId or AccountManager:getUin()
	return uin <= 10000000000
end

function IsNoArchiveLimitApiId( api ) --指定apiId不做存档位限制
	do return false end --PC测试的时候可以打开这里注释，走限制存档位流程
	-- local apiId = api or ClientMgr:getApiId()
	-- return (apiId == 999)
end

-------------------------------------------------GongNengFrame--------------------------------------------------------------
local isQQBlueVipBtnLongPressing = false;

function GongNengFrameQQBlueVipBtn_OnMouseEnter()
	if ClientMgr:isPC() then
		getglobal("VipQQBtnTipsPC"):Show();
	end
end

function GongNengFrameQQBlueVipBtn_OnMouseLeave()
	if ClientMgr:isPC() then
		getglobal("VipQQBtnTipsPC"):Hide();
	end
end

function GongNengFrameQQBlueVipBtn_OnMouseDown()
	isQQBlueVipBtnLongPressing = false;
end

function GongNengFrameQQBlueVipBtn_MouseDownUpdate()
	if arg1 > 0.7 and (not isQQBlueVipBtnLongPressing) then
		isQQBlueVipBtnLongPressing = true;
		getglobal("VipQQHelpTipsMobile"):Show();
	end
end

function GongNengFrameQQBlueVipBtn_OnClick()
	if ClientMgr:isPC() then
		ShowVipQQFrame();
	else
		if isQQBlueVipBtnLongPressing then
			isQQBlueVipBtnLongPressing = false;
		else
			ShowVipQQFrame();
		end
	end
end

function GongNengFrameVipBtnRefresh()
	local apiId = ClientMgr:getApiId();
	if (apiId==47 or apiId==101) then  --qq大厅渠道
		getglobal("GongNengFrameQQBlueVipBtn"):Show();
		getglobal("MiniLobbyFrameTopQQBlueVipBtn"):Show();
		if VipQQ_CanTakeAnyReward() then
			getglobal("GongNengFrameQQBlueVipBtnNormal"):SetTexUV("gztq_icon02");
			getglobal("GongNengFrameQQBlueVipBtnPushedBG"):SetTexUV("gztq_icon02");
			getglobal("GongNengFrameQQBlueVipBtnUVAnimationTex"):Show();

			getglobal("MiniLobbyFrameTopQQBlueVipBtnNormal"):SetTexUV("gztq_icon02");
			getglobal("MiniLobbyFrameTopQQBlueVipBtnPushedBG"):SetTexUV("gztq_icon02");
		else
			getglobal("GongNengFrameQQBlueVipBtnNormal"):SetTexUV("gztq_icon04");
			getglobal("GongNengFrameQQBlueVipBtnPushedBG"):SetTexUV("gztq_icon04");
			getglobal("GongNengFrameQQBlueVipBtnUVAnimationTex"):Hide();

			getglobal("MiniLobbyFrameTopQQBlueVipBtnNormal"):SetTexUV("gztq_icon04");
			getglobal("MiniLobbyFrameTopQQBlueVipBtnPushedBG"):SetTexUV("gztq_icon04");
		end
	elseif apiId==109 then  --qq空间渠道
		getglobal("GongNengFrameQQBlueVipBtn"):Show();
		getglobal("MiniLobbyFrameTopQQBlueVipBtn"):Show();
		if VipQQ_CanTakeNewComerReward() then
			getglobal("GongNengFrameQQBlueVipBtnNormal"):SetTexUV("gztq_icon02_yellow");
			getglobal("GongNengFrameQQBlueVipBtnPushedBG"):SetTexUV("gztq_icon02_yellow");
			getglobal("GongNengFrameQQBlueVipBtnUVAnimationTex"):Show();

			getglobal("MiniLobbyFrameTopQQBlueVipBtnNormal"):SetTexUV("gztq_icon02_yellow");
			getglobal("MiniLobbyFrameTopQQBlueVipBtnPushedBG"):SetTexUV("gztq_icon02_yellow");
		elseif VipQQ_CanTakeAnyReward() then
			getglobal("GongNengFrameQQBlueVipBtnNormal"):SetTexUV("gztq_icon06");
			getglobal("GongNengFrameQQBlueVipBtnPushedBG"):SetTexUV("gztq_icon06");
			getglobal("GongNengFrameQQBlueVipBtnUVAnimationTex"):Show();

			getglobal("MiniLobbyFrameTopQQBlueVipBtnNormal"):SetTexUV("gztq_icon06");
			getglobal("MiniLobbyFrameTopQQBlueVipBtnPushedBG"):SetTexUV("gztq_icon06");
		else
			getglobal("GongNengFrameQQBlueVipBtnNormal"):SetTexUV("gztq_icon05");
			getglobal("GongNengFrameQQBlueVipBtnPushedBG"):SetTexUV("gztq_icon05");
			getglobal("GongNengFrameQQBlueVipBtnUVAnimationTex"):Hide();

			getglobal("MiniLobbyFrameTopQQBlueVipBtnNormal"):SetTexUV("gztq_icon05");
			getglobal("MiniLobbyFrameTopQQBlueVipBtnPushedBG"):SetTexUV("gztq_icon05");
		end
	elseif IsShouQChannel(apiId) then
		
	else
		getglobal("GongNengFrameQQBlueVipBtn"):Hide();
		getglobal("MiniLobbyFrameTopQQBlueVipBtn"):Hide();
	end
end

function GongNengFrameStoreGNBtn_OnClick()
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end

	local StoreFrame = getglobal("NewStoreFrame")
	if StoreFrame:IsShown() then return end

	GongNengFrameMenuArrow_OnClick();

	StoreFrame:Show();
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "GongNengStoreBtn");
end

function GongNengFrameFriendBtn_OnClick()
	GongNengFrameMenuArrow_OnClick();

	local friendFrame = getglobal("FriendFrame");
	if friendFrame:IsShown() then return end

	friendFrame:Show();
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "GongNengFriendBtn");
end

function GongNengFrameActivityGNBtn_OnClick()
	GongNengFrameMenuArrow_OnClick();
	--默认打开公告
	local AdvertFrame = getglobal("AdvertFrame")
	if AdvertFrame:IsShown() then
		--opened
	else
		AdvertFrame:Show();
	end

	statisticsGameEvent(701, "%s", "OnClick", "%lls", "GongNengActivityBtn");
end

--点击游戏资料图标, 打开连接
function GongNengFrameGamedataGNBtn_OnClick()
	--qq大厅版
	if ClientMgr:getApiId() == 101 then
		SdkManager:BrowserShowWebpage("http://mn.qq.com/app/gamedetail_inner.shtml?appid=10610");
	end

	--4399
	if ClientMgr:getApiId() == 121 then
		SdkManager:BrowserShowWebpage("http://news.4399.com/mnsj/");
	end

	--7k7k
	if ClientMgr:getApiId() == 122 then
		SdkManager:BrowserShowWebpage("http://news.7k7k.com/mnsj/?ss");
	end
end

--打开交互界面
function InteractiveBtn_OnClick(type)
	if ClientCurGame:isInGame() then
		if AccountManager:getMultiPlayer() > 0 then	--房间
			if type and "faq" == type then
				--LLDO:联机房间跳转faq
				if friendservice.enabled then
					getglobal("FriendFrame"):Show();
				else
					getglobal("FriendUIFrame"):Show();
				end
				getglobal("FriendUIFrameLeftAttention"):Show();
			else
				getglobal("RoomUIFrame"):Show();
			end
		else
			if friendservice.enabled then
				getglobal("FriendFrame"):Show();
			else
				getglobal("FriendUIFrame"):Show();
			end
			getglobal("FriendUIFrameLeftAttention"):Show();
		end
	else
		if friendservice.enabled then
			getglobal("FriendFrame"):Show();
		else
			getglobal("FriendUIFrame"):Show();
		end
		getglobal("FriendUIFrameLeftAttention"):Show();
	end
end

function GongNengFrameSetGNBtn_OnClick()
    if LayoutEditMode then LayoutEdit_Select("GongNengFrameSettingBtn") return end
	--GameSnapshot();
	--GongNengFrameMenuArrow_OnClick();
	getglobal("SetMenuFrame"):Show();
end

function GongNengFrameRuleSetGNBtn_OnClick()
	if false then
		if getglobal("RuleSetFrame"):IsShown() then
			getglobal("RuleSetFrame"):Hide();
		else
			getglobal("RuleSetFrame"):Show();
		end
	else
		--LLDO:新页面.
		getglobal("NewRuleSetFrame"):Show();
	end
end

function GongNengFrameScreenshotBtn_OnClick()
    if LayoutEditMode then LayoutEdit_Select("GongNengFrameScreenshotBtn") return end
	--LLDO:13岁保护模式特殊处理: 不让点击, 点击飘字
	if IsProtectMode() then
		ShowGameTips(GetS(20211), 3);
		return;
	end
	
	--植树活动
	local worldDesc = AccountManager:findWorldDesc(CurWorld:getOWID());
	if  worldDesc.fromowid == 1752346657768 or CurWorld:getOWID()== 1752346657768 then
		--getglobal("ActivityFrame"):Show();
		Zhishu201803_out_share_OnClick();       --公益分享
		return
	end

	HideAllUI();
	local id = CurWorld:getOWID();
	local shareUrl = GetDefaultShareUrl();
	local shareTitle = "";
	local shareContent = GetS(1505);
	StartShareOnScreenshot('map', id, 2, shareUrl, shareTitle, shareContent);

	if FristScreenshotRedTagTips then
		getglobal("GongNengFrameScreenshotBtnRedTag"):Hide();
		FristScreenshotRedTagTips = false;
	end
	
	
end


function GongNengFrameDeveloperStoreBtn_OnClick()

	local code, info, cfg = AccountManager:dev_developer_info(AccountManager:getUin())
	if code == ErrorCode.OK then
		if  getglobal("DeveloperStoreMapPurchaseFrame"):IsShown() then
			getglobal("DeveloperStoreMapPurchaseFrame"):Hide();
		else
			getglobal("DeveloperStoreMapPurchaseFrame"):Show();
		end	
	else
		if  getglobal("DeveloperStoreFrame"):IsShown() then
			getglobal("DeveloperStoreFrame"):Hide();
		else
			getglobal("DeveloperStoreFrame"):Show();
		end
	end	
end

function SaveRecordingVideo()
	local text=""
	if true then	--存档未达到上限
		text="录像保存成功";
		ShowGameTips(text,3);
	else
		text="录像存储位置已满，保存失败"
		ShowGameTips(text,3);
	end
end
function GongNengFrameModBtn_OnClick()

end

function GongNengFrameActivity4399Btn_OnClick()
	if  getglobal("Activity4399Frame"):IsShown() then
		getglobal("Activity4399Frame"):Hide();
	else
		getglobal("Activity4399Frame"):Show();
	end	
end


function GongNengFrame_OnLoad()
	this:setUpdateTime(0.1);
end


local getOfflineChatTime = 60;	--没打开聊天面板时60s拉取一次聊天信息
local getVipRewardInfoCountdown = 3;	--每3s本地查询一次vip领奖信息，持续1min
local getVipRewardInfoTotalTime = 60;	--每3s本地查询一次vip领奖信息，持续1min
local updateRedTagFrames = 5;  --每5帧更新一下菜单按钮上的红点
function GongNengFrame_OnUpdate()
	if not getglobal("FriendUIFrameRightChat"):IsShown() then
		getOfflineChatTime = getOfflineChatTime - arg1;
		if getOfflineChatTime <= 0 then
			BuddyManager:getOfflineChat()
			getOfflineChatTime = 60;
		end
	end
	
	if getVipRewardInfoTotalTime >= 0 then
		getVipRewardInfoTotalTime = getVipRewardInfoTotalTime - arg1;
		getVipRewardInfoCountdown = getVipRewardInfoCountdown - arg1;
		if getVipRewardInfoCountdown <=0 then
			GongNengFrameVipBtnRefresh();
			getVipRewardInfoCountdown = 3;
		end
	end

	updateRedTagFrames = updateRedTagFrames - 1;
	if updateRedTagFrames <= 0 then
		updateRedTagFrames = 5;

		local showRedTag = false;
		if getglobal("GongNengFrameActivityGNBtnRedTag"):IsShownSelf()
			or getglobal("GongNengFrameFriendBtnRedTag"):IsShownSelf() then
			showRedTag = true;
		end
		if showRedTag then
			getglobal("GongNengFrameMenuArrowRedTag"):Show();
		else
			getglobal("GongNengFrameMenuArrowRedTag"):Hide();
		end
	end

	--LLDO:更新录像时间
	if IsVideoRecording() then
		UpdateVideoRecordTime();
	end
end


local GNFrame_VipBtnForceHide = false;

function GongNengFrame_SetVipBtnForceHide(forcehide)
	GNFrame_VipBtnForceHide = forcehide;
end

function GongNengFrame_OnBtnVisibleChange()
	if ShowQQVipBtn() then
		if getglobal("GongNengFrame"):IsShown() then
			getglobal("GongNengFrameQQBlueVipBtn"):Show();
		else
			getglobal("GongNengFrameQQBlueVipBtn"):Hide();
		end
	else
		getglobal("GongNengFrameQQBlueVipBtn"):Hide();
	end

	GongNengFrame_DoLayout();

	if GNFrame_VipBtnForceHide then
		getglobal("GongNengFrameQQBlueVipBtn"):Hide();
	end
end

local GongNengFrameMenu_Buttons = {
	"GongNengFrameFriendBtn",
	"GongNengFrameActivityGNBtn",
	"GongNengFrameStoreGNBtn",
	"GongNengFrameGameDataBtn",
	"GongNengFrameQQBlueVipBtn",
	"GongNengFrame7k7kBlueVipBtn",
	"GongNengFrameModBtn",
};

function GongNengFrame_DoLayout()
	local count = CountShownObjs(GongNengFrameMenu_Buttons);

	local spacing = 0;

	getglobal("GongNengFrameMenu"):SetSize(73, (count + 1) * (80 + spacing) - 10);

	DoLayout_ListV_InContainer("GongNengFrameMenu", GongNengFrameMenu_Buttons, 70, spacing);

	--[[
	--商店->好友/玩法模式->游戏资料->蓝钻
	if getglobal("GongNengFrameRuleSetGNBtn"):IsShown() then
		getglobal("GongNengFrameGameDataBtn"):SetPoint("bottomright", "GongNengFrameRuleSetGNBtn", "bottomleft", -7, 0);
	else
		if getglobal("GongNengFrameFriendBtn"):IsShown() then
			getglobal("GongNengFrameGameDataBtn"):SetPoint("bottomright", "GongNengFrameFriendBtn", "bottomleft", -5, 0);
		else
			getglobal("GongNengFrameGameDataBtn"):SetPoint("bottomright", "GongNengFrameStoreGNBtn", "bottomleft", -5, 0);
		end
	end

	if getglobal("GongNengFrameQQBlueVipBtn"):IsShown() then
		getglobal("GongNengFrameQQBlueVipBtn"):SetPoint("bottomright", "GongNengFrameGameDataBtn", "bottomleft", -5, 0);
	end
	]]
end

function SwitchGongNengFrameMenu(show)
	if show then
		getglobal("GongNengFrameMenuArrowNormal"):SetTexUV("czjm_icon08");
		getglobal("GongNengFrameMenuArrowPushedBG"):SetTexUV("czjm_icon08");

		getglobal("GongNengFrameMenu"):Show();
		GongNengFrame_DoLayout();
	else
		getglobal("GongNengFrameMenuArrowNormal"):SetTexUV("czjm_icon07");
		getglobal("GongNengFrameMenuArrowPushedBG"):SetTexUV("czjm_icon07");

		getglobal("GongNengFrameMenu"):Hide();
	end
end

function GongNengFrameMenuArrow_OnClick()
	if getglobal("GongNengFrameMenu"):IsShown() then
		SwitchGongNengFrameMenu(false);
	else
		SwitchGongNengFrameMenu(true);
	end
end




function GongNengFrame_OnShow()
    
	Log( "call GongNengFrame_OnShow" );
	if  ClientCurGame:isInGame() and CurWorld and CurWorld:getOWID() == NewbieWorldId then
		getglobal("GongNengFrame"):Hide();
		return;
	end
	
	if ClientMgr:getGameData("hideui") == 1 and ClientCurGame:isInGame() then
		this:Hide();
		return
	end
	
	getglobal("GongNengFrameStoreGNBtnUVAnimationTex"):SetUVAnimation(200, true);
	getglobal("GongNengFrameStoreGNBtnUVAnimationTex"):Show();

	--游戏资料按钮, 101, 121, 122(PC版) 才显示
	if ClientMgr:getApiId() == 101 or ClientMgr:getApiId() == 121 or ClientMgr:getApiId() == 122 then
		getglobal("GongNengFrameGameDataBtn"):Show();
	end

	--LLTODO:7k7k vip按钮
	IsShowVip7k7kBtn(getglobal("GongNengFrame7k7kBlueVipBtn"));

	refreshAdMarket();

	GongNengFrame_OnBtnVisibleChange();

	getglobal("GongNengFrameQQBlueVipBtnUVAnimationTex"):SetUVAnimation(200, true);
	GongNengFrameVipBtnRefresh();

	-- if ClientCurGame:isInGame() then
	-- 	if CurWorld:isGameMakerRunMode() or  CurWorld:isSurviveMode() then 
	-- 		getglobal("GongNengFrameAdventrueNoteBtn"):Show();
	-- 	else
	-- 		getglobal("GongNengFrameAdventrueNoteBtn"):Hide();
	-- 	end
	-- end

	--截图分享按钮
	if  ClientMgr:getApiId()==999  or  ClientMgr:isShareEnabled() and not ClientMgr:isPC() then
		if ClientCurGame:isInGame() and CurWorld:isGameMakerMode() and AccountManager:getMultiPlayer() == 0 then
			getglobal("GongNengFrameScreenshotBtn"):SetPoint("right", "GongNengFrameRuleSetGNBtn", "left", -7, 0);
		else
			getglobal("GongNengFrameScreenshotBtn"):SetPoint("topright", "GongNengFrameRuleSetGNBtn", "topright", 0, 0);
		end
		getglobal("GongNengFrameScreenshotBtn"):Show();
		if FristScreenshotRedTagTips then
			getglobal("GongNengFrameScreenshotBtnRedTag"):Show();
		else
			getglobal("GongNengFrameScreenshotBtnRedTag"):Hide();
		end
	else
		getglobal("GongNengFrameScreenshotBtn"):Hide();
	end
	
	--LLDO:录像按钮显示
	ShowVideoRecordBtn();

	--开发者商城
	if if_open_creator_buy_inside() then
		getglobal("GongNengFrameDeveloperStoreBtn"):Show();
	end

end


function refreshAdMarket()
	--如果在游戏中，不显示 
	Log( "stage=" .. ClientCurGame:getName() );
	if  ClientCurGame:getName() == "MainMenuStage" then
		WWW_get_cf_info();  --拉取config文件列表，只拉取一次
	end

	UpdateActivityGNBtnRedTag();
end
---------------------------------------------------下载相关------------------------------------------------------------------
FirstOpenLobbyFrame = true;		--登录游戏后第一次打开lobbyframe标记

--worldId 	根据下载的世界创建的新世界的id
--state 	1正在下载 2等待下载 3暂停下载 4下载完成
--name 捆绑的存档条名字 
t_LoadWorldList = {}; 

--------------------------------------------------------LobbyFrame-------------------------------------------------------------
ARCHIVE_MAX 		= 96;
SelectArchiveIndex 	= 0;
DeleteMapIndex		= 0;
DeleteMapFormWid 	= 0;
ShareingMapIndex 	= 0;			--当前正在上传分享的地图
IsDownWorld		= false;		--标识一下如果刚下载地图，打开存档的时候用默认选择刚下载的地图		
IsNeedReset 		= false;		--更新存档的时候滑动条是否要重置;

ArchiveWorldDesc = nil;			--存档的信息
CurArchiveMap = nil;			--存档的信息
CurArchiveMapOptions = {};

local CurArchiveConnoisseurUin = nil;
local ArchiveForBtnName = nil;			--存档条名字
local ChooseArchiveBtnName = nil;		--选中的存档条名字

local WatchUinType = 0;		--0 没有查看的uin 1 搜索uin的存档 2 我的分享
local FilterState = 1;

t_LobbyFrameData = {
	switchown = true,	--自己的存档显示开关
	switchother = true,	--下载别人的存档显示开关
	switchownVideo = true, --自己的录像显示开关
	switchotherVideo = true,	--下载别人的录像显示开关
}

function updateLobbyFrameData()
	if FilterState == 1 then 
		t_LobbyFrameData.switchown = true;
		t_LobbyFrameData.switchother = true;
		t_LobbyFrameData.switchownVideo = true;
		t_LobbyFrameData.switchotherVideo = true;
	elseif FilterState == 2 then
		t_LobbyFrameData.switchown = true;
		t_LobbyFrameData.switchother = false;
		t_LobbyFrameData.switchownVideo = false;
		t_LobbyFrameData.switchotherVideo = false;
	elseif FilterState == 3 then
		t_LobbyFrameData.switchown = false;
		t_LobbyFrameData.switchother = true;
		t_LobbyFrameData.switchownVideo = false;
		t_LobbyFrameData.switchotherVideo = false;
	elseif FilterState == 4 then
		t_LobbyFrameData.switchown = false;
		t_LobbyFrameData.switchother = false;
		t_LobbyFrameData.switchownVideo = true;
		t_LobbyFrameData.switchotherVideo = false;
	elseif FilterState == 5 then
		t_LobbyFrameData.switchown = false;
		t_LobbyFrameData.switchother = false;
		t_LobbyFrameData.switchownVideo = false;
		t_LobbyFrameData.switchotherVideo = true;
	end
end

function Record_Filter_OnClick( ... )
	local name=this:GetName()
	local parent=this:GetParentFrame():GetName()
	local filter = getglobal(name.."Name"):GetText()
	if parent == "LobbyFrameArchiveFrameRecordList" then
		getglobal("LobbyFrameArchiveFrameRecordTitleName"):SetText(filter)
		getglobal(parent):Hide()
		getglobal(parent.."Bkg"):Hide()
		getglobal("LobbyFrameArchiveFrameRecordTitleDown"):Show()
		getglobal("LobbyFrameArchiveFrameRecordTitleUp"):Hide()
		FilterState = this:GetClientID();
		--搜索
		updateLobbyFrameData();
		UpdateArchive();
		SetDefaultArchiveBtn();
	end
end

function RecordBar_OnValueChanged(...)
	local value=this:GetValue()
	local bar=getglobal("LobbyFrameArchiveFrameRecordBar")
	if value>=299 then
		value=303
		bar:SetValue(value)
	elseif value<=4 then
		value=0
		bar:SetValue(value)
	end
	local sliderFrame=getglobal("LobbyFrameArchiveFrameRecordList")
	sliderFrame:setCurOffsetY(-value)
end

function RecordSlide_OnMouseWheel( ... )
	local sliderFrame=getglobal("LobbyFrameArchiveFrameRecordList")
	local bar=getglobal("LobbyFrameArchiveFrameRecordBar")
	local offsetY = sliderFrame:getCurOffsetY()
	bar:SetValue(-offsetY)
end

function RecordSelect_OnClick( ... )
	local name=this:GetName()
	local parent_name=this:GetParentFrame():GetName()
	if getglobal(name.."Down"):IsShown() then
		getglobal(name.."Down"):Hide()
		getglobal(name.."Up"):Show()
		getglobal(parent_name.."List"):Show()
		getglobal(parent_name.."ListBkg"):Show()
	else
		getglobal(name.."Up"):Hide()
		getglobal(name.."Down"):Show()
		getglobal(parent_name.."List"):Hide()
		getglobal(parent_name.."ListBkg"):Hide()
	end

end
--------------------------------------ArchiveInfoFilterFrame---------------------------------
local ArchiveInfoFilterFrameSwitch=
{
	"MyArchiveSwitch",
	"DownArchiveSwitch",
	"MyVideotapeSwitch",
	"DownVideoSwitch",
}

--筛选
function ArchiveFrameFilterBtn_OnClick()
	getglobal("ArchiveInfoFilterFrame"):Show();
end


function ArchiveInfoFilterFrame_OnLoad()
	-- body
end


function ArchiveInfoFilterFrameOKBtn_OnClick()
	--[[
	for i=1,4 do	
		local switchName 	= "ArchiveInfoFilterFrame" .. ArchiveInfoFilterFrameSwitch[i];
		local state			= 0;
		local bkg 			= getglobal(switchName.."Bkg");
		local point 		= getglobal(switchName.."Point");
		if point:GetRealLeft() - bkg:GetRealLeft() > 35  then			--先前状态：开
			point:SetPoint("left", this:GetName(), "left", 4, -3);
			state = false;
		else									--先前状态：关
			point:SetPoint("right", this:GetName(), "right", -6, -3);
			state = true;
		end
		if i == 1 then
			t_LobbyFrameData.switchown = state;
		elseif i == 2 then
			t_LobbyFrameData.switchother = state;
		elseif i == 3 then
			t_LobbyFrameData.switchownVideo = state;
		else
			t_LobbyFrameData.switchotherVideo = state;
		end
	end

	]]
	getglobal("ArchiveInfoFrame"):Hide();
	UpdateArchive();
	SetDefaultArchiveBtn();
	getglobal("ArchiveInfoFilterFrame"):Hide();
end
function ArchiveInfoFilterFrame_OnShow()
	
end

function ArchiveInfoFilterFrame_OnHide()
	-- body
end

function CanShowArchive(worldInfo)
	if t_LobbyFrameData.switchown then
		if (worldInfo.realowneruin == 0 or worldInfo.realowneruin == 1 or worldInfo.owneruin == worldInfo.realowneruin) and worldInfo.worldtype ~= 9 then
			return true;
		end
	end
	if t_LobbyFrameData.switchother then
		if worldInfo.realowneruin ~= 0 and worldInfo.realowneruin ~= 1 and worldInfo.owneruin ~= worldInfo.realowneruin and worldInfo.worldtype ~= 9 then
			return true;
		end
	end
	if t_LobbyFrameData.switchownVideo then
		if (worldInfo.realowneruin == 0 or worldInfo.realowneruin == 1 or worldInfo.owneruin == worldInfo.realowneruin) and worldInfo.worldtype == 9 then
			return true;
		end
	end
	if t_LobbyFrameData.switchotherVideo then
		if worldInfo.realowneruin ~= 0 and worldInfo.realowneruin ~= 1 and worldInfo.owneruin ~= worldInfo.realowneruin and worldInfo.worldtype == 9 then
			return true;
		end
	end
	return false;
end

function GetArchiveData()
	local t_ArvhiveData = {};

	local num = AccountManager:getMyWorldList():getNumWorld();
	for i=1, ARCHIVE_MAX do
		if i <= num then
			local worldInfo = AccountManager:getMyWorldList():getWorldDesc(i-1);
			if worldInfo and CanShowArchive(worldInfo) then
				table.insert(t_ArvhiveData, {index = i, info=worldInfo});
			end
		end
	end

	return t_ArvhiveData;
end

function GetOneArchiveData(index)
	local t_ArchiveData = GetArchiveData();
	if t_ArchiveData and next(t_ArchiveData) ~= nil then
		if index <= #(t_ArchiveData) then
			return t_ArchiveData[index];
		end
	end

	return nil;
end

--clientId 为getWorldDesc的index+1;
function GetIndexForClientId(clientId)
	for i=1, ARCHIVE_MAX do
		local archiveBtn = getglobal("ArchiveBtn"..i);
		local curId = archiveBtn:GetClientID();
		if curId == clientId then
			return i;
		end
	end

	return -1;
end

function GetIndexForWorldId(worldId)
	local t_ArchiveData = GetArchiveData();
	local num = #(t_ArchiveData);
	for i=1, ARCHIVE_MAX do
		if i <= num then
			local worldInfo = t_ArchiveData[i].info;
			if worldInfo and worldId == worldInfo.worldid then
				return i
			end
		end
	end

	return -1;
end

function ArchiveLeftArrowBtn_OnClick()
	local frameBox = this:GetParent();
	local plane = this:GetParent().."Plane";

	getglobal(plane):SetPoint("left", frameBox, "left", -295, 0);
	getglobal(frameBox):setCurOffsetX(-295);

	local archive = this:GetParentFrame():GetParentFrame();
	local index = archive:GetClientID();
	if SelectArchiveIndex == 0 or SelectArchiveIndex ~= index then
		ArchiveContent_OnClick();
	end
end

function ArchiveRightArrowBtn_OnClick()
	local frameBox = this:GetParent();
	local plane = this:GetParent().."Plane";

	getglobal(plane):SetPoint("left", frameBox, "left", 0, 0);
	getglobal(frameBox):setCurOffsetX(0);

	local archive = this:GetParentFrame():GetParentFrame();
	local index = archive:GetClientID();
	if SelectArchiveIndex == 0 or SelectArchiveIndex ~= index then
		ArchiveContent_OnClick();
	end
end

function ArchiveContent_OnClick()
	local parent = this:GetParentFrame()
	if parent ~= nil and parent:GetParent() ~= nil then
		local archive = parent:GetParentFrame();
		if archive ~= nil then
			SetHightLightArchiveBtn(parent:GetParent());
			local archiveData = GetOneArchiveData(archive:GetClientID());
			if archiveData then
				ArchiveWorldDesc = archiveData.info;

				local offsetY = archive:GetRealTop();			
				local ArchiveInfoFrame = getglobal("ArchiveInfoFrame")
				ArchiveInfoFrame:SetClientUserData(0, offsetY);
				ArchiveForBtnName = archive:GetName();
				ArchiveInfoFrame:Show();


				--材质包
				local materialBtnName = getglobal("ArchiveInfoFrameEditMaterialBtnName");
				local materialType = 0;
				local materialPackUUID = "";
				materialPackUUID,materialType=AccountManager:GetNotDefaultModMaterialUUID(ArchiveWorldDesc.worldid,materialPackUUID,materialType);
				if materialPackUUID == "" then
					materialBtnName:Hide();
				else
					local modDesc = AccountManager:getModDescByUUID(materialPackUUID);
					if modDesc and materialType == 1 then
						getglobal("ArchiveInfoFrameEditMaterialBtnNameTitle"):SetText(modDesc.name);
						materialBtnName:Show();
					else
						materialBtnName:Hide();
					end
				end	
			end	
			local materialBtn = getglobal("ArchiveInfoFrameEditMaterialBtnGuide");
			if materialBtn:IsShown() then
				materialBtn:Hide();
			end
		end
	end
end


function AccountBtnUpdate()
	local active = AccountManager:getActive();
	local normal = getglobal("LobbyFrameAccountBtnNormal");	
	local push = getglobal("LobbyFrameAccountBtnPushedBG");	
	if active >= Very_Active_Value then
		normal:SetTexUV("dtxx_button_jiami02.png");
		push:SetTexUV("dtxx_button_jiami02.png");
	else
		normal:SetTexUV("dtxx_button_jiami.png");
		push:SetTexUV("dtxx_button_jiami.png");
	end
end

function LobbyFrame_OnLoad()
	this:setUpdateTime(0.05);

	this:RegisterEvent("GE_WORLDLIST_CHANGE");
	this:RegisterEvent("GIE_NET_CHANGE");
	this:RegisterEvent("GIE_APPBACK_PRESSED");
	this:RegisterEvent("GIE_RSCONNECT_RESULT");
	this:RegisterEvent("GE_WORLD_CHANGE");
	this:RegisterEvent("GIE_NET_ANOMALY");
	this:RegisterEvent("GE_MAP_LOADED_RESULT");
	this:RegisterEvent("GE_GAME_RESUME_FRONT");
	
	for i=1, ARCHIVE_MAX do
		local archive = getglobal("ArchiveBtn"..i);
		archive:SetPoint("top", "ArchiveBoxPlane", "top", 0, (i-1)*112+4);
	end	

	FirstOpenLobbyFrame = true;
	IsNeedReset = false;

	local roleview = getglobal("LobbyFrameRoleView")
	roleview:setCameraWidthFov(30);
	roleview:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	roleview:setActorPosition(0, 0, -320);

	local apiId = ClientMgr:getApiId();
	if apiId == 3 then	--uc
		getglobal("LobbyFrameAccountBtn"):Hide();
	else
		getglobal("LobbyFrameAccountBtn"):Show();
	end

	--PC版存档条不能横着滑动
	local canSlide = true;
	if ClientMgr:isPC() then
		canSlide = false;	
	end

	for i=1, ARCHIVE_MAX do 
		local slidingFrame 	= getglobal("ArchiveBtn"..i.."SlidingFrame");
		slidingFrame:setSlidingX(canSlide);
	end

	ClientMgr:setGameData("hideui", 0);
	local namefliter = "LobbyFrameArchiveFrameRecordListF";
	for i=1,5 do
		getglobal(namefliter..i):SetPoint("top","LobbyFrameArchiveFrameRecordList","top", 8, 41*(i-1))
	end

end

function LobbyFrame_OnEvent()
	local lobbyframe = getglobal("LobbyFrame")
	if arg1 == "GE_WORLDLIST_CHANGE" then
		if lobbyframe:IsShown() then
			local ge = GameEventQue:getCurEvent();
			UpdateArchive();
			--设置高亮
			if SelectArchiveIndex == 0 or DeleteMapIndex == SelectArchiveIndex then
				SelectArchiveIndex = 0;
				SetHightLightArchiveBtn(nil);
			else
				if DeleteMapIndex ~= 0 and DeleteMapIndex < SelectArchiveIndex then
					SelectArchiveIndex = SelectArchiveIndex - 1;
				end
				local btnName = "ArchiveBtn"..SelectArchiveIndex;
				SetHightLightArchiveBtn(btnName);
			end

			if DeleteMapIndex > 0 then
				RemoveRecordMapList(DeleteMapFormWid);
				DeleteMapIndex = 0;
				DeleteMapFormWid = 0;
				ClientMgr:statisticsGameEvent("DelMap");
			end
			--存档数
			--local text = GetS(289).." "..AccountManager:getMyWorldList():getMyCreateWorldNum().."/"..GetCreateMapMax();
			--getglobal("LobbyFrameArchiveFrameMyArchive"):SetText(text);
			--text = GetS(888).." "..AccountManager:getMyWorldList():getDownWorldNum().."/"..DownMapMaxNum();
			--getglobal("LobbyFrameArchiveFrameDownArchive"):SetText(text)	
			local maxworld = GetCreateMapMax() + DownMapMaxNum() + GetCreateRecordMapMax() + DownRecordMapMaxNum();
			getglobal('LobbyFrameArchiveFrameRecordListF1Name'):SetText(GetS(7516).." "..AccountManager:getMyWorldList():getNumWorld()..'/'..maxworld)
			getglobal('LobbyFrameArchiveFrameRecordListF2Name'):SetText(GetS(289).." "..AccountManager:getMyWorldList():getMyCreateWorldNum().."/"..GetCreateMapMax())
			getglobal('LobbyFrameArchiveFrameRecordListF3Name'):SetText(GetS(888).." "..AccountManager:getMyWorldList():getDownWorldNum().."/"..DownMapMaxNum())
			getglobal('LobbyFrameArchiveFrameRecordListF4Name'):SetText(GetS(7514).." "..AccountManager:getMyWorldList():getMyCreateRecordNum().."/"..GetCreateRecordMapMax())
			getglobal('LobbyFrameArchiveFrameRecordListF5Name'):SetText(GetS(7515).." "..AccountManager:getMyWorldList():getDownRecordNum().."/"..DownRecordMapMaxNum())
			--刷新
			local filter = getglobal('LobbyFrameArchiveFrameRecordListF'..FilterState.."Name"):GetText()
			getglobal("LobbyFrameArchiveFrameRecordTitleName"):SetText(filter)		
		end
	elseif arg1 == "GE_WORLD_CHANGE" then
		local ge = GameEventQue:getCurEvent();
		local owid = ge.body.worldchange.owid;
		UpdateWorld(owid);
	elseif arg1 == "GIE_NET_ANOMALY" then
	--	WatchUinType = 0;
		if getglobal("LoadLoopFrame"):IsShown() then
			getglobal("LoadLoopFrame"):Hide();
			--ShowGameTips(DefMgr:getStringDef(37), 3);
		end
	elseif arg1 == "GIE_NET_CHANGE" then
		if CanUseNet() then
			local netState = ClientMgr:getNetworkState();
			if netState ==  0 then
				ShowGameTips(GetS(161), 3)
			end
		end
	elseif arg1 == "GIE_APPBACK_PRESSED" then
		if getglobal("GameSetFrame"):IsShown() then
			getglobal("GameSetFrame"):Hide();
		elseif getglobal("FeedBackFrame"):IsShown() then
			getglobal("FeedBackFrame"):Hide();
		else
			if getglobal("SetMenuFrame"):IsShown() then
				getglobal("SetMenuFrame"):Hide();
			else	
			--	GameSnapshot();
				getglobal("SetMenuFrame"):Show();
			end
		end
	elseif arg1 == "GIE_RSCONNECT_RESULT" then
		Log("lobby: GIE_RSCONNECT_RESULT:");
		if t_autojump_service.play_together.anchorUin > 0 then return end
		
		if lobbyframe:IsShown() or ClientCurGame:isInGame() or getglobal("MiniWorksArchiveInfoFrame"):IsShown() or getglobal("MiniWorksFrame"):IsShown() then
			if getglobal("LoadLoopFrame"):IsShown() then
				getglobal("LoadLoopFrame"):Hide();
			end
			local ge = GameEventQue:getCurEvent();
			if ge.body.roomseverdata.result == 3 then
				if not ClientCurGame:isInGame() then
					--游戏外

					--LLDO:从工坊进入
					if SearchSelectRoomOwUin > 0 then
						Log("2. LLDO: GIE_RSCONNECT_RESULT: 222");
						getglobal("MiniWorksFrame"):Hide();
						getglobal("MiniWorksArchiveInfoFrame"):Hide();
					end

					Log("lobby:GIE_RSCONNECT_RESULT: 1111");
					lobbyframe:Hide();
					getglobal("RoomFrame"):Show();
				else
					getglobal("SetMenuFrame"):Hide();
					--游戏中
				end

				if FastOnlineWID > 0 then
					--快速联机
					Log("1. LLDO:GIE_RSCONNECT_RESULT:CreateRoom: FastOnlineWID = " .. FastOnlineWID);
					FastOpenOnLine(FastOnlineWID);
				end
			elseif ge.body.roomseverdata.result == 5 then
				if ClientCurGame:isInGame() then
					if IsRoomOwner() then	--主机
						MessageBox(8, GetS(219));
						getglobal("MessageBoxFrame"):SetClientString( "主机断连" );
					end 
				else
					ShowGameTips(GetS(146), 3);
				end
			elseif ge.body.roomseverdata.result == 14 and ClientCurGame:isInGame() then
				getglobal("LoadLoopFrame"):Hide();
				ShowGameTips(GetS(8033), 3);
			elseif ge.body.roomseverdata.result == 99 and ClientCurGame:isInGame() then
				ClientAcceptInviteJoinRoom();
			elseif ge.body.roomseverdata.result < 5 then
				ShowGameTips(GetS(506), 3);
			end
		end
		FastOnlineWID = 0;
	elseif arg1 == "GE_MAP_LOADED_RESULT" then
		local ge = GameEventQue:getCurEvent();
		local ret = ge.body.maploadedresult.result;
		local fromowid = ge.body.maploadedresult.fromowid;
		print("kekeke GE_MAP_LOADED_RESULT", ret, fromowid);
		local recorded, t = CheckRecordedFromWidByUin(AccountManager:getUin());
		if ret == 1 and fromowid and tonumber(fromowid) > 1 and type(t) == 'table' then
			local id = tostring( EncodeFromWid(fromowid) );
			if id ~= nil then 
				table.insert(t.map_time, id);
				print("kekeke GE_MAP_LOADED_RESULT2:", t.map_time,id);
				print("kekeke GE_MAP_LOADED_RESULT3:", mapservice.mapFromWidList);
				SaveMapFromWidFile();
			end 
		end
	elseif arg1 == "GE_GAME_RESUME_FRONT" then
	    AccountManager:performResumeUpdateMyWorldList();
	end
end

function UpdateWorld(owid)
	if getglobal("LobbyFrameArchiveFrame"):IsShown() then
		local t_ArchiveData = GetArchiveData();

		for i=1,#(t_ArchiveData) do
			local worldInfo = t_ArchiveData[i].info;
			if worldInfo.worldid == owid then
				UpdateArchiveBtnInfo({index=i, data=t_ArchiveData[i]}, false);			
			end
		end
	end
end

function OnlineBackupUpdateWorld(owid)
	local t_ArchiveData = GetArchiveData();

	for i=1,#(t_ArchiveData) do
		local worldInfo = t_ArchiveData[i].info;
		if worldInfo.worldid == owid then
			UpdateArchiveBtnInfo({index=i, data=t_ArchiveData[i]}, false);			
		end
	end
end

--获取最新的存档条index
function GetNewestIndex()
	for i=1, ARCHIVE_MAX do
		if i == AccountManager:getMyWorldList():getNumWorld() then
			return i;
		end
	end

	return nil;
end

local ArchiveBackupGuideIndex = nil;

function UpdateArchiveBackupGuideDisp()
	if AccountManager:getNoviceGuideState("guidebackup") or ArchiveBackupGuideIndex == nil then
		getglobal("ArchiveBackupGuide1"):Hide();
		getglobal("ArchiveBackupGuide2"):Hide();
		return;
	end
	local offsetY = getglobal("ArchiveBox"):getCurOffsetY();
	if math.abs(offsetY) < 108 * UIFrameMgr:GetScreenScaleY() then

		local archiveBtnName = "ArchiveBtn"..ArchiveBackupGuideIndex;

		if getglobal(archiveBtnName.."SlidingFrame"):getCurOffsetX() ~= 0 then
			getglobal("ArchiveBackupGuide2"):SetPoint("topright", archiveBtnName.."Backup", "bottom", 28, 0);
			getglobal("ArchiveBackupGuide2"):Show();
			getglobal("ArchiveBackupGuide1"):Hide();
		else
			getglobal("ArchiveBackupGuide1"):SetPoint("topright", archiveBtnName.."SlidingFrameLeftArrowBtn", "bottom", 29, 5);
			getglobal("ArchiveBackupGuide2"):Hide();
			getglobal("ArchiveBackupGuide1"):Show();
		end
	else
		getglobal("ArchiveBackupGuide1"):Hide();
		getglobal("ArchiveBackupGuide2"):Hide();
	end
end

function UpdateArchiveBackupGuideAll()
	ArchiveBackupGuideIndex = nil;
	if not AccountManager:getNoviceGuideState("guidebackup") then
		
		for i = 1, AccountManager:getMyWorldList():getNumWorld() do
			local worldInfo = AccountManager:getMyWorldList():getWorldDesc(i-1);

			if not IsNewbieWorld(worldInfo.worldid) then
				if CSOWorld:checkWorldHasBackup(worldInfo.worldid) then
					AccountManager:setNoviceGuideState("guidebackup", true);
					break;
				else
					ArchiveBackupGuideIndex = i;
					break;
				end
			end
		end
	end
	UpdateArchiveBackupGuideDisp();
end

function LobbyFrame_OnShow()
    
	SetLobbyFrameModelView();
	SetLobbyFrameHeadInfo();

	UpdateArchive();
	SetDefaultArchiveBtn();
	--[[
	if not AccountManager:getNoviceGuideState("guidechestbtn") then
		getglobal("LobbyFrameHomeChestBtnUVAnimationTex"):SetUVAnimation(120, true);
		getglobal("LobbyFrameHomeChestBtnUVAnimationTex"):Show();
	end
	
	插件引导
	if not AccountManager:getNoviceGuideState("guidemods") then
		getglobal("LobbyFrameArchiveFrameMyModsBtnGuide"):Show();
		getglobal("ArchiveBackupGuide1"):Hide();
		getglobal("ArchiveBackupGuide2"):Hide();
	else
		getglobal("LobbyFrameArchiveFrameMyModsBtnGuide"):Hide();
		存档备份引导
		UpdateArchiveBackupGuideAll();
	end

	创建地图选择插件引导
	if not AccountManager:getNoviceGuideState("guidechoosemod") then
		getglobal("CreateArchiveCreateRedTag"):Show();
	else
		getglobal("CreateArchiveCreateRedTag"):Hide();
	end
	]]


	--LLDO:创建地图红点.
	if not AccountManager:getNoviceGuideState("createmap") then
		getglobal("CreateArchiveCreateRedTag"):Show();
	else
		getglobal("CreateArchiveCreateRedTag"):Hide();
	end

	--存档数
	--local text = GetS(289).." "..AccountManager:getMyWorldList():getMyCreateWorldNum().."/"..GetCreateMapMax();
	--getglobal("LobbyFrameArchiveFrameMyArchive"):SetText(text);
	--text = GetS(888).." "..AccountManager:getMyWorldList():getDownWorldNum().."/"..DownMapMaxNum();
	--getglobal("LobbyFrameArchiveFrameDownArchive"):SetText(text);
	local maxworld = GetCreateMapMax() + DownMapMaxNum() + GetCreateRecordMapMax() + DownRecordMapMaxNum();
	getglobal('LobbyFrameArchiveFrameRecordListF1Name'):SetText(GetS(7516).." "..AccountManager:getMyWorldList():getNumWorld()..'/'..maxworld)
	getglobal('LobbyFrameArchiveFrameRecordListF2Name'):SetText(GetS(289).." "..AccountManager:getMyWorldList():getMyCreateWorldNum().."/"..GetCreateMapMax())
	getglobal('LobbyFrameArchiveFrameRecordListF3Name'):SetText(GetS(888).." "..AccountManager:getMyWorldList():getDownWorldNum().."/"..DownMapMaxNum())
	getglobal('LobbyFrameArchiveFrameRecordListF4Name'):SetText(GetS(7514).." "..AccountManager:getMyWorldList():getMyCreateRecordNum().."/"..GetCreateRecordMapMax())
	getglobal('LobbyFrameArchiveFrameRecordListF5Name'):SetText(GetS(7515).." "..AccountManager:getMyWorldList():getDownRecordNum().."/"..DownRecordMapMaxNum())
	
	local filter = getglobal('LobbyFrameArchiveFrameRecordListF'..FilterState.."Name"):GetText()
	getglobal("LobbyFrameArchiveFrameRecordTitleName"):SetText(filter)
	updateLobbyFrameData();
	--显示账号按钮
	if ClientMgr:getVersionParamInt("AccountOpBtn", 1) == 1 then  
		getglobal("LobbyFrameAccountBtn"):Show();
	else
		getglobal("LobbyFrameAccountBtn"):Hide();
	end

	--创建地图引导
	CreateMapGuide();

	UpdateLobbyForIosReview();
end

--ios分包审核用
function UpdateLobbyForIosReview()
	if IsInIosSpecialReview() then
		getglobal("LobbyFrameCloseBtn"):Hide();
		getglobal("LobbyFrameRoleView"):Hide();
		getglobal("LobbyFrameAccountBtn"):Hide();
		getglobal("LobbyFrameBkg"):SetTexture("ui/login_bg2.png");
		getglobal("LobbyFrameArchiveFrameMyModsBtn"):Hide();
		getglobal("InteractiveBtn"):Hide();
		getglobal("GongNengFrame"):Show();
		getglobal("GongNengFrameStoreGNBtn"):Show();
		getglobal("GongNengFrameStoreGNBtn"):SetPoint("topright", "GongNengFrame", "topright", -10, 9);
		getglobal("GongNengFrameActivityGNBtn"):Hide();
		--getglobal("GongNengFrameSetGNBtn"):Hide();
		getglobal("LobbyFrameArchiveFrameDownArchive"):Hide();
	end
end


function LobbyFrameRotateView_OnMouseDown()
	InitModelViewAngle =  getglobal("LobbyFrameRoleView"):getRotateAngle();

	getglobal("LobbyFrameViewJumpStore"):Hide();
end

function LobbyFrameRotateView_OnMouseUp()
	getglobal("LobbyFrameViewJumpStore"):Show();
end

function LobbyFrameRotateView_OnMouseMove()
	local posX = getglobal("LobbyFrameRoleView"):getActorPosX();
	local posY = getglobal("LobbyFrameRoleView"):getActorPosY();

	if arg1 > posX-170 and arg1 < posX+170 and arg2 > posY-410 and arg2 < posY+30 then	--按下的位置是角色范围内
		local angle = (arg1 - arg3)*1;

		if angle > 360 then
			angle = angle - 360;
		end
		if angle < -360 then
			angle = angle + 360;
		end

		angle = angle + InitModelViewAngle;	
		getglobal("LobbyFrameRoleView"):setRotateAngle(angle);
	end
end

function SetLobbyFrameModelView()
	local roleview = getglobal("LobbyFrameRoleView")

	local player = GetPlayer2Model();
	if player == nil then return end
	player:attachUIModelView(roleview, 0, false);
	player:setScale(1.2);	--roleview:setActorScale(1.2, 1.2, 1.2);
	--roleview:playActorAnim(100100,0);
	--roleview:playEffect(1038, 0);
	roleview:playActorAnim(100108, 0);
	roleview:playEffect(1038, 0);
	local skinModel = AccountManager:getRoleSkinModel();
	if skinModel > 0 then
		local skinDef = DefMgr:getRoleSkinDef(skinModel);
		if skinDef ~= nil then
			--ClientMgr:playStoreSound2D("sounds/skin/"..skinDef.Sound..".ogg");
			if skinDef.ShowTimeEffect ~= nil then
			   roleview:playEffect(skinDef.ShowTimeEffect, 0);
			end
		end
	end
end

function SetLobbyFrameHeadInfo()
	local headIndex = AccountManager:getRoleModel();
	local skinModel = AccountManager:getRoleSkinModel();
	if skinModel > 0 then
		local skinDef = DefMgr:getRoleSkinDef(skinModel);
		if skinDef ~= nil then
			headIndex = skinDef.Head;
		end
	end
	
	--如果有自定义头像文件，先切换头像文件
	local head_path_ = getkv( "head_pic_cache" );
	if  head_path_ and #head_path_>0 and gFunc_isStdioFileExist( head_path_ ) then
		getglobal("LobbyFrameHeadBtnIcon"):SetTexture( head_path_ );
	else
		getglobal("LobbyFrameHeadBtnIcon"):SetTexture("ui/roleicons/"..headIndex..".png");	
	end		
	--getglobal("LobbyFrameHeadBtnIcon"):SetTexture("ui/roleicons/"..headIndex..".png");
	
	getglobal("LobbyFrameHeadInfoRoleName"):SetText(AccountManager:getNickName());
	getglobal("LobbyFrameHeadInfoUin"):SetText(GetS(359)..GetMyUin());

	local uiVipIcon1 = getglobal("LobbyFrameHeadInfoVipIcon1");
	local uiVipIcon2 = getglobal("LobbyFrameHeadInfoVipIcon2");
	local vipDispInfo = UpdateAccountVipIcons(uiVipIcon1, uiVipIcon2);

	getglobal("LobbyFrameHeadInfoRoleName"):SetPoint("topleft", "LobbyFrameHeadInfo", "topleft", 80+vipDispInfo.nextUiOffsetX, 16);

	--LLTODO:7k7kvip图标
	if ClientMgr:getApiId() == 122 or ClientMgr:getApiId() == 999 then
		if ClientMgr.is7k7kVip and ClientMgr:is7k7kVip() then
			getglobal("LobbyFrameHeadInfo7k7kVipIcon"):SetTexUV("vip_7k7k_1");
			getglobal("LobbyFrameHeadInfo7k7kVipIcon"):Show();
			getglobal("LobbyFrameHeadInfoRoleName"):SetPoint("topleft", "LobbyFrameHeadInfo", "topleft", 104, 16);
		elseif ClientMgr.is7k7kYearVip and ClientMgr:is7k7kYearVip() then
			getglobal("LobbyFrameHeadInfo7k7kVipIcon"):SetTexUV("vip_7k7k_2");
			getglobal("LobbyFrameHeadInfo7k7kVipIcon"):Show();
			getglobal("LobbyFrameHeadInfoRoleName"):SetPoint("topleft", "LobbyFrameHeadInfo", "topleft", 104, 16);
		else
			
		end
	end
end

function LobbyFrame_OnHide()
	sendEventReports();	
	if getglobal("LoadLoopFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Hide();
	end

	local player = GetPlayer2Model();
	getglobal("LobbyFrameRoleView"):stopEffect(1038, 0);
	if player == nil then return end
	player:detachUIModelView(getglobal("LobbyFrameRoleView"));

	local seatID = AccountManager:avatar_seat_current();
	if seatID and seatID > 0 and seatID <= 20 then
		UIActorBodyManager:releaseAvatarBody(seatID);
	end
--	getglobal("LobbyFrameRoleView"):stopEffect(1038, 0);
	if getglobal("ArchiveInfoFrame"):IsShown() then
		getglobal("ArchiveInfoFrame"):Hide();
	end
end

function SetDefaultArchiveBtn()
	local archiveNum = 23;
	local recentlyTime = 0;
	local index = 0;

	local t_ArchiveData = GetArchiveData();

	if IsDownWorld then		--选择刚下载的地图为默认
		for i=1, ARCHIVE_MAX do 
			if i == #(t_ArchiveData) then
				index = i;
			end
		end
	else				--选择最近登录的地图为默认
		for i=1, ARCHIVE_MAX do 
			if i <= #(t_ArchiveData) then
				local worldInfo = t_ArchiveData[i].info;
				if worldInfo.logintime > recentlyTime then
					recentlyTime = worldInfo.logintime;
					index = i;
				end
			end
		end
	end
		
	if index > 0 then
		local btnName = "ArchiveBtn"..index;
		SetHightLightArchiveBtn(btnName);

		index = index+1;
		if index <= 4 then
			getglobal("ArchiveBoxPlane"):SetPoint("top", "ArchiveBox", "top", 0, 0);
			getglobal("ArchiveBox"):setCurOffsetY(0);
		else
			local i = index - 5;
			getglobal("ArchiveBoxPlane"):SetPoint("top", "ArchiveBox", "top", 0, -i*(112+index) );
			getglobal("ArchiveBox"):setCurOffsetY(-i*(112+index));
		end		
	else
		SetHightLightArchiveBtn(nil);
	end
end

function UpdateArchive()
	--设置滚动层大小
	local t_ArchiveData = GetArchiveData();

	local archiveNum = #(t_ArchiveData)+1;
	local height = getglobal("ArchiveBox"):GetRealHeight() / UIFrameMgr:GetScreenScaleY();
	local planeheight = archiveNum*112+20
	if planeheight < height then planeheight = height end

	getglobal("ArchiveBoxPlane"):SetSize(646,planeheight);

	--更新存档信息
	local myArchiveNum = #(t_ArchiveData);

	local t_mapFromWid = {};
	local recordedFromWid = CheckRecordedFromWidByUin(AccountManager:getUin());

	for i=1, ARCHIVE_MAX do 
		local archiveBtn 	= getglobal("ArchiveBtn"..i);
		local slidingFrame 	= getglobal("ArchiveBtn"..i.."SlidingFrame");

		if i <= myArchiveNum then
			archiveBtn:Show();
			if IsNeedReset then
				slidingFrame:resetOffsetPos();
			end
			if i <= myArchiveNum then
				archiveBtn:Show();
				UpdateArchiveBtnInfo({index=i, data=t_ArchiveData[i]}, true);

				if not recordedFromWid then
					local worldInfo = t_ArchiveData[i].info;
					if worldInfo.fromowid > 1 then
						local sWid = tostring( EncodeFromWid(worldInfo.fromowid) );
						if sWid ~= nil then
						     table.insert(t_mapFromWid, sWid);
					    end 
					end
				end
			else
				archiveBtn:Hide();
			end
			
		else
			archiveBtn:Hide();
		end
	end

	if not recordedFromWid then
		print("kekeke table.insert mapservice.mapFromWidList:", AccountManager:getUin(),t_mapFromWid);
		table.insert(mapservice.mapFromWidList, {uin=tostring(AccountManager:getUin()), map_time=t_mapFromWid})
		SaveMapFromWidFile();
	end

	getglobal("CreateArchive"):SetPoint("top", "ArchiveBoxPlane", "top", "0", myArchiveNum*(112)+8);
	if AccountManager:isLogin() and (AccountManager:getUin() or 0)>=1000 then	--账号登录成功
		getglobal("CreateArchiveCreate"):SetWidth(424);
		getglobal("CreateArchiveJumpWorks"):Show();
	else
		getglobal("CreateArchiveCreate"):SetWidth(646);
		getglobal("CreateArchiveJumpWorks"):Hide();
	end
end

--把选中的设置高亮
function SetHightLightArchiveBtn(btnName)
	if btnName ~= nil then
		local archive = getglobal(btnName);
		SelectArchiveIndex = archive:GetClientID();
	else 
		SelectArchiveIndex = 0;
	end

	for i=1,AccountManager:getMyWorldList():getNumWorld() do
		local heightlightBkg	= getglobal("ArchiveBtn"..i.."SlidingFrameHeightlight");
		heightlightBkg:Hide();
	end

	if SelectArchiveIndex == 0 or btnName == nil then return; end
	getglobal(btnName.."SlidingFrameHeightlight"):Show();
end

function UpdateArchiveBtnInfo(worldData, isSetName)
--	local worldInfo = AccountManager:getMyWorldList():getWorldDesc(index-1);

	local worldInfo = worldData.data.info;
	local index = worldData.index;

	local shareTag		= getglobal("ArchiveBtn"..index.."ShareTag");
	local downTag		= getglobal("ArchiveBtn"..index.."DownTag");
	local restrict		= getglobal("ArchiveBtn"..index.."RestrictTag");
	local modelIcon 	= getglobal("ArchiveBtn"..index.."SlidingFrameContentModelIcon");
	local nameRich 		= getglobal("ArchiveBtn"..index.."SlidingFrameContentName");
	local fail		= getglobal("ArchiveBtn"..index.."SlidingFrameContentFail");
	local headIcon 		= getglobal("ArchiveBtn"..index.."SlidingFrameContentHeadIcon");
	local timeFont		= getglobal("ArchiveBtn"..index.."SlidingFrameContentTime");
	local loadDesc		= getglobal("ArchiveBtn"..index.."SlidingFrameContentLoadDesc");
	local delBtn		= getglobal("ArchiveBtn"..index.."Delete");			--删除存档
	local shareBtn		= getglobal("ArchiveBtn"..index.."Share");			--分享存档
	local authorBtn		= getglobal("ArchiveBtn"..index.."Author");			--查看作者
	local calUpload		= getglobal("ArchiveBtn"..index.."CancelUpload");		--取消上传
	local uploadBtn 	= getglobal("ArchiveBtn"..index.."Upload");			--上传
	local pauseBtn		= getglobal("ArchiveBtn"..index.."UploadPause");		--暂停上传
	local cancelBtn 	= getglobal("ArchiveBtn"..index.."Cancel");			--取消分享
	local updateBtn 	= getglobal("ArchiveBtn"..index.."Update");			--更新上传
	local backupBtn     = getglobal("ArchiveBtn"..index.."Backup");         --备份存档
	--local editModBtn    = getglobal("ArchiveBtn"..index.."EditMod");         --编辑Mod
	local loadBtn 		= getglobal("ArchiveBtn"..index.."Load");			--下载
	local pauseLoad 	= getglobal("ArchiveBtn"..index.."LoadPause");			--暂停下载
	local proBkg		= getglobal("ArchiveBtn"..index.."ProgressBarBkg");		--上传进度条背景
	local bar		= getglobal("ArchiveBtn"..index.."UploadProgressTex");		--上传进度条
	local loadBkg		= getglobal("ArchiveBtn"..index.."LoadProgressBarBkg");		--下载进度条背景
	local loadBar		= getglobal("ArchiveBtn"..index.."LoadProgressTex");		--下载进度条
	local opDesc		= getglobal("ArchiveBtn"..index.."SlidingFrameContentOpDesc")	--操作提示
	local tag 		= getglobal("ArchiveBtn"..index.."SlidingFrameContentTag");	
	local tagIcon 		= getglobal("ArchiveBtn"..index.."SlidingFrameContentTagIcon");
	local modIcon 		= getglobal("ArchiveBtn"..index.."SlidingFrameContentModIcon");
	local bakupStat		= getglobal("ArchiveBtn"..index.."SlidingFrameContentBackupState");
	local materialIcon = getglobal("ArchiveBtn" .. index .. "SlidingFrameContentMaterialIcon");
	local slidingFrame = getglobal("ArchiveBtn"..index.."SlidingFrame");

	local mapIsBreakLaw = BreakLawMapControl:VerifyMapID(worldInfo.fromowid);

	if mapIsBreakLaw then
		restrict:Hide();
		if worldInfo.open == 1 or worldInfo.open == 2 then
			shareTag:Show();
		else
			shareTag:Hide();
		end
	else
		shareTag:Hide();
		restrict:Show();
	end
	
	loadBar:SetWidth(0);
	bar:SetWidth(0);
	fail:Hide();
	downTag:Hide();
	
	if IsNewbieWorld(worldInfo.worldid) then
		delBtn:Show();
		opDesc:Show();
		if ClientMgr:isPC() then
			opDesc:SetText(GetS(3898));
		else
			opDesc:SetText(GetS(507));
		end
		timeFont:Hide();
		shareBtn:Hide();
		authorBtn:Hide();
		calUpload:Hide();
		uploadBtn:Hide();
		backupBtn:Hide();
		pauseBtn:Hide();
		cancelBtn:Hide();
		loadBtn:Hide();
		pauseLoad:Hide();
		proBkg:Hide();
		bar:Hide();
		loadBkg:Hide();
		loadBar:Hide();
		headIcon:Show();
		loadDesc:Hide();
	elseif worldInfo.realowneruin ~= 0 and worldInfo.owneruin ~= worldInfo.realowneruin then   		--下载别人的地图
		if mapIsBreakLaw then
			restrict:Hide();
			downTag:Show();
		else
			downTag:Hide();
			restrict:Show();
		end

		if worldInfo.openpushtype < 4 then --没在下载任务中
			authorBtn:Show();
			timeFont:Show();
			loadBtn:Hide();
			pauseLoad:Hide();
			loadBkg:Hide();
			loadBar:Hide();
			loadDesc:Hide();
		else
			authorBtn:Hide();
			timeFont:Hide();
			loadDesc:Show();
			loadBkg:Show();
			loadBar:Show();	
			local process = worldInfo.openpushprocess;
			loadBar:SetWidth(0.68*process);
			if worldInfo.openpushtype == 4 or worldInfo.openpushtype == 5 then
				pauseLoad:Show();
				loadBtn:Hide();
				if worldInfo.openpushtype == 4 then			--下载中				
					local text = GetS(508)..process.."%";
					loadDesc:SetText(text);
				else							--等待下载
					loadDesc:SetText(GetS(509));
				end	
			elseif worldInfo.openpushtype == 6 then 			--暂停下载
				loadBtn:Show();
				pauseLoad:Hide();

				local process = AccountManager:checkLoadWorld(worldInfo.worldid);
				local text = GetS(510)..process.."%";
				loadDesc:SetText(text);
			end	
		end

		delBtn:Show();
		loadBtn:Show();
		headIcon:Show();
		proBkg:Hide();
		bar:Hide();
		shareBtn:Hide();		
		cancelBtn:Hide();
		updateBtn:Hide();
		calUpload:Hide();
		uploadBtn:Hide();
		backupBtn:Show();
		pauseBtn:Hide();
		opDesc:Hide();	
	else						--自己的地图
		if worldInfo.openpushtype == 1 then --正在上传分享
			shareBtn:Hide();
			authorBtn:Hide();				
			uploadBtn:Hide();				
			cancelBtn:Hide();
			updateBtn:Hide();
			loadBtn:Hide();
			pauseLoad:Hide();
			loadBkg:Hide();
			loadBar:Hide();
			loadDesc:Hide();
			delBtn:Hide();
			timeFont:Show();
			calUpload:Show();
			pauseBtn:Show();
			proBkg:Show();
			bar:Show();
			bar:SetWidth(0.68*worldInfo.openpushprocess);
		elseif worldInfo.openpushtype == 2 then --暂停分享
			shareBtn:Hide();
			authorBtn:Hide();				
			pauseBtn:Hide();				
			cancelBtn:Hide();
			updateBtn:Hide();
			loadBtn:Hide();
			pauseLoad:Hide();
			loadBkg:Hide();
			loadBar:Hide();
			loadDesc:Hide();
			delBtn:Hide();
			uploadBtn:Show();
			timeFont:Show();
			calUpload:Show();
			proBkg:Show();
			bar:Show();
			bar:SetWidth(0.68*worldInfo.openpushprocess);
		elseif worldInfo.open == 1 or worldInfo.open == 2 then
			if worldInfo.openpushtype == 0 then --已分享
				delBtn:Hide();
				shareBtn:Hide();
				authorBtn:Hide();
				calUpload:Hide();
				uploadBtn:Hide();
				pauseBtn:Hide();
				loadBtn:Hide();
				pauseLoad:Hide();
				proBkg:Hide();
				bar:Hide();
				loadBkg:Hide();
				loadBar:Hide();
				loadDesc:Hide();
				cancelBtn:Show();
				updateBtn:Show();
				timeFont:Show();
			elseif worldInfo.openpushtype == 3 then --分享了没数据
				shareBtn:Hide();
				authorBtn:Hide();
				calUpload:Hide();
				uploadBtn:Hide();
				pauseBtn:Hide();
				cancelBtn:Hide();
				updateBtn:Hide();
				loadBtn:Hide();
				pauseLoad:Hide();
				proBkg:Hide();
				bar:Hide();
				loadBkg:Hide();
				loadBar:Hide();
				loadDesc:Hide();
				delBtn:Show();
				timeFont:Show();
			elseif worldInfo.openpushtype >= 4 then --下载
				shareBtn:Hide();
				authorBtn:Hide();
				calUpload:Hide();
				uploadBtn:Hide();
				pauseBtn:Hide();
				cancelBtn:Hide();
				updateBtn:Hide();
				proBkg:Hide();
				bar:Hide();
				timeFont:Hide();
				loadDesc:Show();				
				delBtn:Show();
				loadBkg:Show();
				loadBar:Show();


				local process = AccountManager:checkLoadWorld(worldInfo.worldid);
				loadBar:SetWidth(0.68*process);
				if worldInfo.openpushtype == 4 or worldInfo.openpushtype == 5 then
					pauseLoad:Show();
					loadBtn:Hide();
					if worldInfo.openpushtype == 4 then			--下载中				
						local text = GetS(508)..process.."%";
						loadDesc:SetText(text);
					else							--等待下载
						loadDesc:SetText(GetS(509));
					end	
				elseif worldInfo.openpushtype == 6 then 			--暂停下载
					loadBtn:Show();
					pauseLoad:Hide();

					local process = AccountManager:checkLoadWorld(worldInfo.worldid);
					local text = GetS(510)..process.."%";
					loadDesc:SetText(text);
				end
			end
		elseif worldInfo.open == 0 then
			if worldInfo.openpushtype == 0 then	--什么都不干				
				authorBtn:Hide();				
				uploadBtn:Hide();				
				cancelBtn:Hide();
				updateBtn:Hide();
				loadBtn:Hide();
				pauseLoad:Hide();
				loadBkg:Hide();
				loadBar:Hide();
				loadDesc:Hide();								
				calUpload:Hide();
				pauseBtn:Hide();
				proBkg:Hide();
				bar:Hide();
				delBtn:Show();
				shareBtn:Show();
				timeFont:Show();
			elseif worldInfo.openpushtype == 3 then --未分享且没数据
				shareBtn:Hide();
				authorBtn:Hide();				
				pauseBtn:Hide();				
				cancelBtn:Hide();
				updateBtn:Hide();
				loadBtn:Hide();
				pauseLoad:Hide();
				loadBkg:Hide();
				loadBar:Hide();
				loadDesc:Hide();				
				uploadBtn:Hide();
				calUpload:Hide();
				proBkg:Hide();
				bar:Hide();
				delBtn:Show();
				timeFont:Show();
			elseif worldInfo.openpushtype >= 4 then --下载
				shareBtn:Hide();
				authorBtn:Hide();
				calUpload:Hide();
				uploadBtn:Hide();
				pauseBtn:Hide();
				cancelBtn:Hide();
				updateBtn:Hide();
				proBkg:Hide();
				bar:Hide();
				timeFont:Hide();
				loadDesc:Show();				
				delBtn:Show();
				loadBkg:Show();
				loadBar:Show();

				local process = AccountManager:checkLoadWorld(worldInfo.worldid);
				loadBar:SetWidth(0.68*process);
				if worldInfo.openpushtype == 4 or worldInfo.openpushtype == 5 then
					pauseLoad:Show();
					loadBtn:Hide();
					if worldInfo.openpushtype == 4 then			--下载中				
						local text = GetS(508)..process.."%";
						loadDesc:SetText(text);
					else							--等待下载
						loadDesc:SetText(GetS(509));
					end	
				elseif worldInfo.openpushtype == 6 then 			--暂停下载
					loadBtn:Show();
					pauseLoad:Hide();

					local process = AccountManager:checkLoadWorld(worldInfo.worldid);
					local text = GetS(510)..process.."%";
					loadDesc:SetText(text);
				end
			end
		end
		opDesc:Hide();
		backupBtn:Show();
	end

	local time = GetS(511).."   ";

	--Label
	if IsNewbieWorld(worldInfo.worldid) then
		tagIcon:Hide();
		tag:Hide();

		local headIndex = AccountManager:getRoleModel();
		local skinModel = AccountManager:getRoleSkinModel();
		if skinModel > 0 then
			local skinDef = DefMgr:getRoleSkinDef(skinModel);
			if skinDef ~= nil then
				headIndex = skinDef.Head;
			end
		end

		local h = AccountManager:getRoleIcon(headIndex);
		headIcon:SetTextureHuires(h);
	else
		tagIcon:Show();
		tag:Show();
		if worldInfo == nil then return end 
		local gameLabel = 0;
		if worldInfo ~= nil then 
			gameLabel = worldInfo.gameLabel;
		end
		if gameLabel == 0 or worldInfo.worldtype == 9 then
			gameLabel = GetLabel2Owtype(worldInfo.worldtype);
		end
		SetRoomTag(tagIcon, tag, gameLabel);

		if worldInfo.owneruin == worldInfo.realowneruin then
			if worldInfo.worldtype == 4 then
				tag:SetText(GetS(3807));
			elseif worldInfo.worldtype == 5 then
				tag:SetText(GetS(3806));
			end
		end

		if worldInfo.realowneruin ~= AccountManager:getUin() then  --downloaded map
			local h = AccountManager:getRoleIcon(worldInfo.realModel);
			headIcon:SetTextureHuires(h);
		else  --my own map
			local h = AccountManager:getRoleIcon(worldInfo.realModel);
			headIcon:SetTextureHuires(h);
		end
	end
	--图标
	SetGameModelIcon(modelIcon, worldInfo.worldtype);
	--极限模式
	if worldInfo.worldtype == 2 then 	
		shareBtn:Hide();
		if worldInfo.flag == 32 then	--已经失败
			fail:Show();
		end
	end

	--存档名
	nameRich:SetText(worldInfo.worldname, 98, 65, 48);

	--备份状态
	local nameWidth = nameRich:getLineWidth(0);
	local scaleX = UIFrameMgr:GetScreenScaleX();
	bakupStat:SetPoint("left", nameRich:GetName(), "left", (nameWidth + 4)/scaleX, 0);
	if (not IsNewbieWorld(worldInfo.worldid)) and CSOWorld:checkWorldHasBackup(worldInfo.worldid) then
		bakupStat:Show();
		bakupStat:SetText(GetS(4030));
	else
		bakupStat:Hide();
	end
	
	--登录时间
	if worldInfo.logintime == 0 then
		timeFont:SetText(time..GetS(512));
	else
		local curTime 	= os.time();
		local times	= math.floor(worldInfo.logintime/86400) * 86400
		if curTime - times >= 86400 then		--大于一天，显示日期天数。
			if GetApartDay(curTime, times) == 1 then
				timeFont:SetText(time..GetS(513));
			else
				timeFont:SetText(time..GetApartDay(curTime, times)..GetS(514));
			end
		else
			timeFont:SetText(time..os.date("%H", worldInfo.logintime)..":"..os.date("%M", worldInfo.logintime));
		end
	end

	--插件	
	if AccountManager:isExistMod(worldInfo.worldid) then
		modIcon:Show();
		--editModBtn:Show();
	else
		modIcon:Hide();
		--editModBtn:Hide();
	end


	--材质包
	local materialType = 0;
	local materialUUID = "";
	materialUUID,materialType=AccountManager:GetNotDefaultModMaterialUUID(worldInfo.worldid,materialUUID,materialType);
	if materialUUID == "" then
		materialIcon:Hide();
	else 
		if IsNewbieWorld(worldInfo.worldid) or worldInfo.owneruin ~= AccountManager:getUin() or materialType == 0 then
			materialIcon:Hide();
		else
			materialIcon:Show();
		end
	end
end

function GetApartDay(time1, time2)
	local day = math.floor( (time1-time2)/86400 );
	if day > 7 then day = 7 end;
	return day;
end

--选中箭头
local CAchangeSpeed = 2;
local CAchangeOffset = CAchangeSpeed;
local CAcurOffset = 0;

local FingerScale = 1;
local ScaleSpeed = 0.1;

function LobbyFrame_OnUpdate()
	UpdateArchiveBackupGuideDisp();

	sendEventReports();
	--更新存档条的箭头
	UpdateArchiveArrow();

	-- UpdateVerifyCodeCoolDown(arg1);

	--CreateMapGuide
	local finger = getglobal("CreateArchiveCreateFinger");
	if finger:IsShown() then
		FingerScale = FingerScale + ScaleSpeed;
		if FingerScale > 1.3 then
			FingerScale = 1.3;
			ScaleSpeed = -0.05;
		elseif FingerScale < 1.0 then
			FingerScale = 1.0;
			ScaleSpeed = 0.05;
		end
		local width = 100 * FingerScale;
		local height = 100 * FingerScale;
		finger:SetSize(width, height);
	end	
end


function UpdateArchiveArrow()
	for i=1, ARCHIVE_MAX do 
		local slidingFrame 	= getglobal("ArchiveBtn"..i.."SlidingFrame");
		local leftArrow 	= getglobal("ArchiveBtn"..i.."SlidingFrameLeftArrowBtn");
		local rightArrow 	= getglobal("ArchiveBtn"..i.."SlidingFrameRightArrowBtn");
		if slidingFrame:getCurOffsetX() < 0 then
			leftArrow:Hide();
			rightArrow:Show();
		else
			leftArrow:Show();
			rightArrow:Hide();
		end
	end
end

function GetCreateMapMax()
	if ClientMgr:getApiId() == 999 then
		return 999;
	end

	if HomeChestMgr.getSelfChestTreeLevel then
		local level = HomeChestMgr:getSelfChestTreeLevel();
		if level == 0 then
			return 5;
		else
			return 5+level-1;
		end
	else
		return 5;
	end
end

function GetCreateRecordMapMax()
	if ClientMgr:getApiId() == 999 then
		return 999;
	end

	if HomeChestMgr.getSelfChestTreeLevel then
		local level = HomeChestMgr:getSelfChestTreeLevel();
		if level == 0 then
			return 5;
		else
			return 5+level-1;
		end
	else
		return 5;
	end
end

--创建存档
function LobbyFrameCreateNewWorldBtn_OnClick()
	local num = GetCreateMapMax();				--玩家可创建地图的最大数目
	if AccountManager:getMyWorldList():getMyCreateWorldNum() >= 999 then
		local text = GetS(10);
		MessageBox(4, text);
		getglobal("MessageBoxFrame"):SetClientString( "创建地图上限" );

		return;
	end

	ResetCreateWorldMods();
	getglobal("CreateWorldFrame"):Show();
	getglobal("LobbyFrame"):Hide();

	--LLDO:红点
	if not AccountManager:getNoviceGuideState("createmap") then
		Log("createmap: Set True !!!");
		AccountManager:setNoviceGuideState("createmap", true);
	end
end
----------------------------------------Regulations tips control--------------------------------
IsShowRegulationsTips = true;
------------------------------------------------------------------------------------------------
function CreateArchive_OnClick()
	if CreateMapGuideStep > 0 then
		statisticsGameEvent(901, '%s', 'UIGuideCreateMapFrame',"%d",GuideLobby,"save",true)
	end
	if CreateMapGuideStep==2 then
		CreateMapGuideStep = 3;
	end
	LobbyFrameCreateNewWorldBtn_OnClick();
	IsShowRegulationsTips = true;
	getglobal("RegulationsTipsFrame"):Show();
end

function CreateArchiveJumpWorks_OnClick()
	MessageBox(5, GetS(4971), function(btn)
		if btn == 'left' then
			getglobal("LobbyFrame"):Hide();
			getglobal("MiniWorksFrame"):Show();
		end
	end);
end

function LobbyFrameStartBtn_OnClick()
	
end

--从服务器下载自己分享过的存档
function DownMyWorld2Net(index)
	local netState = ClientMgr:getNetworkState();
	if netState == 0 then
		ShowGameTips(GetS(19), 3);
		return;
	end

	local archiveData = GetOneArchiveData(index);
	if archiveData == nil then return end

	local worldDesc = archiveData.info;
	if worldDesc == nil then return end
	if ClientMgr:clientVersion() < ClientMgr:clientVersionFromStr(worldDesc.ownerCltVer) then
		ShowGameTips(GetS(426), 3);
		return;
	end
	
	IsNeedReset = false;
	
	ClientMgr:statisticsGameEvent("LoadWorld");

	--加入下载列表中
	AccountManager:requestDownWorld(worldDesc.worldid, 4);
end

--商城
function LobbyFrameCollectBtn_OnClick()
	getglobal("LobbyFrame"):Hide();
	getglobal("NewStoreFrame"):Show();
end

--房间
function LobbyFrameRoomBtn_OnClick()
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end
	if getglobal("LoadLoopFrame"):IsShown() then
		return;
	end
	if AccountManager:loginRoomServer(false) then
		getglobal("LoadLoopFrame"):Show();
		IsLanRoom = false;
	else
		--ShowGameTips(GetS(506), 3);
	end
end

--局域网房间
function LobbyFrameLanRoomBtn_OnClick()
	if getglobal("LoadLoopFrame"):IsShown() then
		return;
	end
	if AccountManager:loginRoomServer(true) then
		getglobal("LoadLoopFrame"):Show();
		IsLanRoom = true;
	else
		ShowGameTips(GetS(506), 3);
	end
end

function LobbyFrameCloseBtn_OnClick()
	getglobal("LobbyFrame"):Hide();
	getglobal("MiniLobbyFrame"):Show();

	--统计 新手引导 -继续冒险-返回首页
	if StatisticsNewWorldType == 1 then
		statisticsGameEvent(901, "%s", "GameHomepage","save",true)
		StatisticsNewWorldType = 0;
	end
end

--激活或者切换帐号
function LobbyFrameAccountBtn_OnClick()
	getglobal("AccountLoginFrame"):Show();
--	getglobal("PhoneValidateFrame"):Show();
end

--删除存档
function ArchiveDelete_OnClick()
	if not CanUseNet() then
		return;
	end
	local MessageBoxFrame = getglobal("MessageBoxFrame");

	local clientId = this:GetParentFrame():GetClientID();
	if clientId > 0 then
		local archiveData = GetOneArchiveData(clientId);
		if archiveData == nil then return end

		local worldInfo = archiveData.info;
		local process = AccountManager:checkLoadWorld(worldInfo.worldid);

		local MessageBoxFrame = getglobal("MessageBoxFrame")
		if worldInfo.openpushtype >= 4 then
			IsNeedReset = true;
			MessageBox(1, GetS(16));
			MessageBoxFrame:SetClientUserData(0, clientId);
			MessageBoxFrame:SetClientString( "删除未下载完成地图" );
		else
			IsNeedReset = true;
			MessageBox(1, GetS(17));
			MessageBoxFrame:SetClientUserData(0,clientId);
			MessageBoxFrame:SetClientString( "删除地图" );
		end

		local mapflage="ExtremityTipsFrame_Space".."_"..worldInfo.worldid;--之前setkv里的东西删除
		setkv( mapflage, nil );	
	end
end

--放弃上传
function ArchiveCancelUpload_OnClick()	
	local archiveData = GetOneArchiveData(this:GetParentFrame():GetClientID());
	if archiveData == nil then return end

	local worldInfo = archiveData.info;
	IsNeedReset = false;
	ShareingMapIndex = 0;
	AccountManager:requestAbortOpenWorld(worldInfo.worldid);
end

--分享存档
function ArchiveShare_OnClick()

	if ClientMgr:isMobile() and CheckHasCrackTools() then  --安装了破解软件
		return;
	end

	local archiveIndex = this:GetParentFrame():GetClientID();

	local archiveData = GetOneArchiveData(archiveIndex);
	if archiveData == nil then return end

	local worldDesc = archiveData.info;
	if ClientMgr:getVersionParamInt("ShareExsitMod", 1) ~= 1 and worldDesc ~= nil and AccountManager:isExistMod(worldDesc.worldid) then
		ShowGameTips(GetS(3809), 3);
		return;
	end

	getglobal("ShareArchiveInfoFrame"):SetClientUserData(0, archiveIndex);
	getglobal("ShareArchiveInfoFrame"):SetClientUserData(1, 1);
	getglobal("ShareArchiveInfoFrame"):Show();
end

--上传地图
function ArchiveUpload_OnClick()
	if not CanUseNet() then
		return;
	end

	if ClientMgr:isMobile() and CheckHasCrackTools() then  --安装了破解软件
		return;
	end

	local MessageBoxFrame = getglobal("MessageBoxFrame");

	local clientId = this:GetParentFrame():GetClientID();
	if clientId > AccountManager:getMyWorldList():getNumWorld() then return end


	local netState = ClientMgr:getNetworkState();
	if netState == 0 then
		ShowGameTips(GetS(18), 3);
	elseif netState == 2 then		
		if clientId > 0 then
			MessageBox(2, GetS(21));
			MessageBoxFrame:SetClientUserData(0, clientId);
			MessageBoxFrame:SetClientString( "继续分享" );
		end
	else
		ContunueShare(clientId);
	end
end

--继续上传
function ContunueShare(clientId)
	local archiveData = GetOneArchiveData(clientId);
	if archiveData == nil then return end

	local worldInfo = archiveData.info;
	ContinueUploadMap(worldInfo.worldid);
	ShareingMapIndex = clientId;
end

--暂停上传地图
function ArchiveUploadPause_OnClick()
	local clientId = this:GetParentFrame():GetClientID();
	if clientId > AccountManager:getMyWorldList():getNumWorld() then return end

	PauseShare(clientId);
end

--备份地图
function ArchiveBackup_OnClick()
	local clientId = this:GetParentFrame():GetClientID();
	if clientId > 0 then
		local archiveData = GetOneArchiveData(clientId);
		if archiveData == nil then return end

		local worldInfo = archiveData.info;
		local owid = worldInfo.worldid;
		ShowWorldBackupFrame(owid);
	end
end

--编辑地图材质包
function ArchiveInfoFrameEditMaterialBtn_OnClick()
	AccountManager:setNoviceGuideState("guidematmod", true);
	getglobal("ArchiveInfoFrameEditMaterialBtnGuide"):Hide();

	if ArchiveWorldDesc then
		MapMaterialFrame_BeginEdit(ArchiveWorldDesc.worldid);
		getglobal("ArchiveInfoFrame"):Hide();
	end
end

--编辑地图Mod
function ArchiveInfoFrameEditModBtn_OnClick()
	if ArchiveWorldDesc then
		local worldInfo = ArchiveWorldDesc;
		local owid = worldInfo.worldid;

		Log("EditMod "..owid);

		if ModEditorMgr:ensureMapHasDefualtMod(owid) then
			if ModMgr:loadWorldMods(owid) then
				Log("loadWorldMods ok");

				ClearSelectedMods();
			
				for i = 1, ModMgr:getMapModCount() do
					local moddesc = ModMgr:getMapModDescByIndex(i-1);
					table.insert(MapLoadedMods, moddesc.uuid);
				end

				local uuid = ModMgr:getMapDefaultModUUID();
				Log("uuid = "..uuid);

				--LLTODO:去掉
				--FrameStack.reset("LobbyFrame");

				getglobal("ArchiveInfoFrame"):Hide();
				local args = {
					editmode = 4,
					uuid = uuid,
					isMapMod = true,
					owid=owid,
				};
				FrameStack.enterNewFrame("MyModsEditorFrame", args, OnEditModFinish, owid);
			end
		end
	end
end

function OnEditModFinish(leavingframe, owid)
	Log("OnEditModFinish");
	ModMgr:unLoadCurMods(owid);
end

function PauseShare(clientId)
	local archiveData = GetOneArchiveData(clientId);
	if archiveData == nil then return end

	local worldInfo = archiveData.info;
	PauseUploadMap(worldInfo.worldid);

	ShareingMapIndex = 0;	
end

--取消分享
function ArchiveCancel_OnClick()
	local clientId = this:GetParentFrame():GetClientID();
	if clientId > AccountManager:getMyWorldList():getNumWorld() then return end

	MessageBox(5, GetS(776));
	getglobal("MessageBoxFrame"):SetClientUserData(0,clientId);
	getglobal("MessageBoxFrame"):SetClientString( "取消分享" );
end

--分享更新
function ArchiveUpdate_OnClick()
	local archiveIndex = this:GetParentFrame():GetClientID();
	local archiveData = GetOneArchiveData(archiveIndex);
	if archiveData == nil then return end

	local worldDesc = archiveData.info;
	if ClientMgr:getVersionParamInt("ShareExsitMod", 1) ~= 1 and worldDesc ~= nil and AccountManager:isExistMod(worldDesc.worldid) then
		ShowGameTips(GetS(3809), 3);
		return;
	end

	getglobal("ShareArchiveInfoFrame"):SetClientUserData(0, archiveIndex);
	getglobal("ShareArchiveInfoFrame"):SetClientUserData(1, 2);
	getglobal("ShareArchiveInfoFrame"):Show();
end

--查看作者
function ArchiveAuthor_OnClick()
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end

	local clientId = this:GetParentFrame():GetClientID();
	local archiveData = GetOneArchiveData(clientId);
	if archiveData == nil then return end

	local worldInfo = archiveData.info;
	if BuddyManager:requestBuddyWatch(worldInfo.realowneruin) then
		SearchWatchUin = worldInfo.realowneruin;
	end
end

--下载
function ArchiveLoad_OnClick()
	local MessageBoxFrame = getglobal("MessageBoxFrame");

	local clientId = this:GetParentFrame():GetClientID(); 
	local archiveData = GetOneArchiveData(clientId);
	if archiveData == nil then return end

	local worldInfo = archiveData.info;

	local netState = ClientMgr:getNetworkState();
	if netState == 0 then
		ShowGameTips(GetS(19), 3);
	elseif netState == 2 then		
		if clientId > 0 then
			MessageBox(11, GetS(21));
			MessageBoxFrame:SetClientUserDataLL(0, worldInfo.worldid);
			MessageBoxFrame:SetClientString( "恢复下载地图网络提示" );
		end
	else
		AccountManager:continueDownloadWorld(worldInfo.worldid);
		IsNeedReset = false;
	end	
end

--暂停下载
function ArchiveLoadPause_OnClick()
	local clientId = this:GetParentFrame():GetClientID();
	local archiveData = GetOneArchiveData(clientId);
	if archiveData == nil then return end

	local worldInfo = archiveData.info;

	AccountManager:pauseDownloadWorld(worldInfo.worldid);
	IsNeedReset = false
end

function LobbyFrameArchiveFrame_OnShow()	
	UpdateArchive();
	SetDefaultArchiveBtn();
end

function LobbyFrameArchiveFrame_OnHide()
	if getglobal("ArchiveInfoFrame"):IsShown() then
		getglobal("ArchiveInfoFrame"):Hide();
	end
end


EnterMainMenuInfo = {
	DelNoviceMap = false;
	GoToGame = false;
	GoToNoviceTheme = false;
	GoToGameWorldName = "";
	t_RestarExtremity = {};	
	OpenRoom = false;
	LoginRoomServer	= false;

	EnterMainMenuBy = 'standalone';

	ReopenRoomInfo = nil;
}	

local FirstEnterMainMenuStage = true;
function MainMenuStage_Enter()
	Log( "call MainMenuStage_Enter" );
	IsCustomGameEnd = false;
	getglobal("GongNengFrame"):Hide();
	--getglobal("SpectatorFrame"):Hide();
	--getglobal("SpectatorPlayerNameContent"):Hide();
	if EnterMainMenuInfo.DelNoviceMap then
		EnterMainMenuInfo.DelNoviceMap = false;
		DeleteMapIndex = GetIndexForWorldId(NewbieWorldId);
		DeleteMapFormWid = 0;
		if DeleteMapIndex >= 0 and AccountManager:requestDeleteWorld(NewbieWorldId) then
		end
	end

	local isEnterGame = false;

	if EnterMainMenuInfo.GoToGame then
		if AccountManager:requestCreateWorld(0, EnterMainMenuInfo.GoToGameWorldName, 1, "", AccountManager:getRoleModel()) then
			StatisticsWorldCreationEvent(0);
		end
		ShowLoadingFrame();	
		EnterMainMenuInfo.GoToGame = false;
		EnterMainMenuInfo.GoToGameWorldName = "";
	elseif #(EnterMainMenuInfo.t_RestarExtremity) > 0 then
		local info = EnterMainMenuInfo.t_RestarExtremity[1];
		if AccountManager:requestCreateWorld(info.worldType, info.name, info.terrType, info.seed, info.roleModel) then
			StatisticsWorldCreationEvent(info.worldType);
			isEnterGame = true;
		end
		ShowLoadingFrame();
		EnterMainMenuInfo.t_RestarExtremity = {};
	elseif EnterMainMenuInfo.OpenRoom then
		EnterMainMenuInfo.OpenRoom = false;
		Log("OpenRoom5");
		OpenRoom();
		isEnterGame = true;
	elseif EnterMainMenuInfo.LoginRoomServer then	--回到房间列表
		getglobal("MiniLobbyFrame"):Show();
		RequestLoginRoomServer();
		EnterMainMenuInfo.LoginRoomServer = false;
	elseif EnterMainMenuInfo.ReopenRoomInfo and EnterMainMenuInfo.ReopenRoomInfo.ReOpen then	--再来一局,暂时没用
		getglobal("LoadLoopFrame3"):Show();
	--	ReOpenRoom();
	--	EnterMainMenuInfo.ReopenRoomInfo = nil;
	--	getglobal("LobbyFrame"):Show();
	else				
		if not FirstEnterMainMenuStage then		--不是第一次进主界面

			if EnterMainMenuInfo.GoToNoviceTheme then						--新手引导结束选择继续教程
				EnterMainMenuInfo.GoToNoviceTheme = false;
				SetMiniWorksCurLabel(4);	--打开专题区
				getglobal("MiniWorksFrame"):Show();
				ClientMgr:statisticsGameEvent("GoToMiniWorksNoviceTheme");
			elseif EnterMainMenuInfo.EnterMainMenuBy == 'standalone' then	--回到存档列表
				getglobal("LobbyFrame"):Show();
				--统计
				if StatisticsNewWorldType == 1 then
					statisticsGameEvent(901, '%s', 'G000031',"save",true)
				end
			elseif EnterMainMenuInfo.EnterMainMenuBy == 'NewbieWorld' then
				getglobal("MiniLobbyFrame"):Show();
			elseif EnterMainMenuInfo.EnterMainMenuBy == 'MiniWork' then     --回到迷你工坊
				getglobal("MiniWorksFrame"):Show();

			else															--回到房间列表
				getglobal("MiniLobbyFrame"):Show();
				RequestLoginRoomServer();
			end
			ClientMgr:playMusic("sounds/music/theme1.ogg");

			TApmMarkLevelLoad();
		else
			FirstEnterMainMenuStage = false;
		end
	end

	if HasUIFrame("GongNengFrameRuleSetGNBtn") then
		getglobal("GongNengFrameRuleSetGNBtn"):Hide();
		refreshAdMarket();
		GongNengFrame_OnBtnVisibleChange();
	end

	--引导评分
	if TamedAnimal_RequestReview == 0 then
		ClientMgr:RequestReview();
		TamedAnimal_RequestReview = -1;
		statisticsGameEvent(8002,"%d",0);
	elseif TamedAnimal_RequestReview == 1 then	
		ClientMgr:RequestReview();
		TamedAnimal_RequestReview = -1;
		statisticsGameEvent(8002,"%d",1);
	elseif TamedAnimal_RequestReview == 2 then
		ClientMgr:RequestReview();
		TamedAnimal_RequestReview = -1;
		statisticsGameEvent(8002,"%d",2);
	elseif TamedAnimal_RequestReview == 3	then
		ClientMgr:RequestReview();
		TamedAnimal_RequestReview = -1;
		statisticsGameEvent(8002,"%d",3);
	end
	
	--弹窗
	threadpool:work(function() 
		if not FirstEnterMainMenuStage and not isEnterGame and g_PopUpsData.curIndex < #(g_PopUpsData.msg) then
			g_PopUpsData.curIndex = g_PopUpsData.curIndex + 1;
			UpdateGamePopUpsFrame();
		end
	end);
end



function MainMenuStage_Quit()
	getglobal("LoadingFrame"):Hide();
	getglobal("BackgroundFrame"):Hide();

	local id = ClientMgr:getApiId();
	if id == 38 or id == 39 or id == 41 or id == 42 then
		ClientMgr:setSdkFloatMenu(2);  									-- 1 退出游戏地图; 2 进入游戏地图
	end
end

function MainMenuStage_Reload()

end


local t_BGMusic = {
		"sounds/music/bgm1.ogg",
		"sounds/music/bgm2.ogg",
		"sounds/music/bgm3.ogg",
		"sounds/music/bgm4.ogg",
		"sounds/music/bgm5.ogg",
		"sounds/music/bgm6.ogg",
		"sounds/music/bgm7.ogg",
		"sounds/music/bgm8.ogg",
	}

EnterSurviveGameInfo = {
	ReopenRoomInvitePlayers = nil;
	StatisticsData = {
		InGame = false;
	};
}

function PlayBGMusicByMainWorld()
	ClientMgr:stopMusic();
	local musicMode = 0;
	local id = 0;
	musicMode,id = CurWorld:getBGMusicMode(id);
	if musicMode == 2 then
		ClientMgr:playMusic(t_BGMusic[id], true);
	else
		if CurWorld:getOWID() == NewbieWorldId then
			ClientMgr:playMusic("sounds/music/bgm5.ogg", true);
		else
			MusicFrequency = 10;
		end
	end
end

function SurviveGame_Enter()
	Log( "call SurviveGame_Enter=============" );

	threadpool:work(function() 
		if getglobal("LoadingFrame"):IsShown() then
			getglobal("LoadingFrame"):Hide();
		end
		
		IsCustomGameEnd = false;

		--邀请再来一局初始化
		InitInvitedReopenRoomData();
		
		--设置公益活动祝福语
		LoadPlantTreeData();

		--存档评论
		IsCommended = true; 
		getglobal("ArchiveGradeBtn"):Hide();
		getglobal("ArchiveGradeFinishBtn"):Hide();

		--成就
		if CurWorld:getOWID() ~= NewbieWorldId and PlayAchievementBtnCanShow() then
			AchievementFrameType = 1;
			IsOpenTrack = true;
			AchievementMgr:setCurTrackID(0)
			getglobal("PlayAchievementBtnRewardTag"):Hide();
		else
			IsOpenTrack = false;
		end

		--存档主界面
		getglobal("PlayMainFrame"):Show()

--        threadpool:work(function()
--            threadpool:wait(5)
--            if CurMainPlayer and CurWorld and CurWorld:isSurviveMode() then
--                generateVillage(CurWorld, math.random(), CurMainPlayer:getBlockX(), CurMainPlayer:getBlockZ())
--            end
--        end)
                
		if CurWorld:getOWID() == NewbieWorldId then
			NewbieWorldId_Enter();
		else
			if CurWorld:isExtremityMode() then
				getglobal("ExtremityTipsFrame"):Show();
			else
				if not (CurWorld:getCurMapID() == 2) then --判断是否是太空世界
					getglobal("ExtremityTipsFrame"):Hide();
				end
			end
			
			--pc按键引导
			if ClientMgr:isPC() and not AccountManager:getNoviceGuideState("guidekey") then
				GuideKeyountdown = 60;
			end
		end

		
		if CurMainPlayer:getCurShortcut() == 0 then
			CurMainPlayer:setCurShortcut(0);
		end

		--聊天面板清空
		local systips = getglobal( "ChatContentText" );
		systips:Clear();
		systips:clearHistory();
		RoomInteractiveData.Init();

		--背景音乐
		PlayBGMusicByMainWorld();

		--可以评论的存档，查询一下是否评论过了
		if AccountManager:getMultiPlayer() == 0 then
			local worldDesc = AccountManager:findWorldDesc(CurWorld:getOWID());
			if worldDesc.realowneruin > 1 and worldDesc.owneruin ~= worldDesc.realowneruin then
				RequestCheckMapsComment(worldDesc.fromowid);
			end
		else
			if not IsRoomOwner() then
				ClientMgr:statisticsJoinRoomSucceed();
			end
		end

		--新手引导的相关统计
		if StatisticsNewWorldType == 1 then
			statisticsGameEvent(901, "%s", "G000029","save",true);
		elseif StatisticsNewWorldType == 2 then
			ClientMgr:statisticsGameEvent("G000033");
			StatisticsNewWorldType = 0;
		end
		
		refreshAdMarket();

		--新创建的插件标记初始化
		if CurWorld:isGameMakerMode() then
			t_CreateNewItemTag = {};
		end

		ClearExtractPropTag();

		InitGodModeItemIconLoadState();
		if CurWorld:isGodMode() then
			LoadCreateBackpackDef();
		end

		--通知客机，主机加载好了 客机可以进来了
		if CurWorld:isGameMakerRunMode() and EnterSurviveGameInfo.NeedInvite and EnterSurviveGameInfo.ReopenRoomInvitePlayers then		
			for i=1, #(EnterSurviveGameInfo.ReopenRoomInvitePlayers) do
				local uin = EnterSurviveGameInfo.ReopenRoomInvitePlayers[i];
				AccountManager:route('InviteJoinRoom', uin, {RoomState='load_end',Msg=GetS(4888), PassWorld=EnterSurviveGameInfo.PassWorld});
			end
			EnterSurviveGameInfo.ReopenRoomInvitePlayers = nil;
			EnterSurviveGameInfo.NeedInvite = false;
		end

		if AccountManager:getMultiPlayer() == 2 then	--客机联进房间成功，清0联机失败次数
			t_ad_data.onlineRoomFailNum = 0;
		end

		--联机初始化
		if AccountManager:getMultiPlayer() > 0 then
			InitMultiPlayerInfoFrame();
		end

		if t_autojump_service and t_autojump_service.play_together.anchorUin > 0 then
			t_autojump_service.play_together.OnRespPlayTogether('success');	
		end

		--TApm
		TApmMarkLevelLoad();

		--统计信息的记录		
		EnterSurviveGameInfo.StatisticsData.GameType = AccountManager:getMultiPlayer() > 0 and "multi" or "single"; --游戏类型（单机、联机）
		EnterSurviveGameInfo.StatisticsData.GameMode = GetGameMapDesc();
		EnterSurviveGameInfo.StatisticsData.Host = IsRoomOwner() and 1 or 0;

		local ownMap = 0;
		local worldDesc = AccountManager:getCurWorldDesc();
		if AccountManager:getMultiPlayer() == 0 or IsRoomOwner() then
			if worldDesc and worldDesc.realowneruin == AccountManager:getUin() then
				ownMap = 1;
			end
		end
		EnterSurviveGameInfo.StatisticsData.OwnMap = ownMap;
		EnterSurviveGameInfo.StatisticsData.GameLabel = nil;
		if AccountManager:getMultiPlayer() == 0 then
			if worldDesc then
				EnterSurviveGameInfo.StatisticsData.GameLabel = worldDesc.gameLabel;
			end
		end

		EnterSurviveGameInfo.StatisticsData.MultiGameLabel = nil;
		if AccountManager:getMultiPlayer() > 0 then
			EnterSurviveGameInfo.StatisticsData.MultiGameLabel = RoomInteractiveData.cur_gameLabel;
		end

		EnterSurviveGameInfo.StatisticsData.OWID = 0;
		if worldDesc then
			EnterSurviveGameInfo.StatisticsData.OWID = worldDesc.fromowid;
		end

		EnterSurviveGameInfo.StatisticsData.EnterTime = 0;--AccountManager:getSvrTime();
		CalcEnterGameTime();
		
		ns_ma.play_map_report()   --触发福利活动和上报

		--迷你队长提示
		ChatContentFrameEvent(nil, 2, "", GetS(3637));
	end);
end

function TApmMarkLevelLoad()
	if ClientMgr:isMobile() then
		local sceneName = GetSceneName()
		local viewDval = 0;
		if ClientCurGame:isInGame() then
			viewDval = ClientMgr:getGameData("view_distance");					--视野距离
		end

		if TApmMgr then
			TApmMgr:markLevelLoad(sceneName, viewDval);
		end
	end
end

function GetSceneName()
	if ClientCurGame:isInGame() then
		if CurWorld:getOWID() == NewbieWorldId then
			return "NewbieWorld";
		else
			local sceneName = ""
			if CurWorld:isSurviveMode() or CurWorld:isExtremityMode() then
				sceneName = sceneName.."SurviveMode";
			elseif CurWorld:isCreativeMode() then
				sceneName = sceneName.."CreateMode";
			elseif CurWorld:isCreateRunMode() then
				sceneName = sceneName.."CreateRunMode";
			elseif CurWorld:isGameMakerMode() then
				sceneName = sceneName.."GameMakerMode";
			elseif CurWorld:isGameMakerRunMode() then
				sceneName = sceneName.."GameMakerRunMode";
			end

			local gameType = AccountManager:getMultiPlayer();
			if gameType == 0 then
				sceneName = sceneName.."_StandAlone";
			elseif gameType == 2 then
				sceneName = sceneName.."_Client";
			else
				sceneName = sceneName.."_Host";
			end

			local days = 0;
			if CurMainPlayer then
				days = CurMainPlayer:getSurviveDay();
				if days <= 2 then
					sceneName = sceneName.."_2Days";
				elseif days <= 5 then
					sceneName = sceneName.."_5Days";
				elseif days <= 10 then
					sceneName = sceneName.."_10Days";
				elseif days <=30 then
					sceneName = sceneName.."_30Days";
				else 
					sceneName = sceneName.."_MoreThan30Days";
				end
			end			
			
			return sceneName;
		end
	else
		return "MainMenuStage";
	end
end

function CalcEnterGameTime()
	threadpool:work(function() 
		while true do
			local code = threadpool:wait('InGame', 30);
			if code == ErrorCode.TIMEOUT then
				EnterSurviveGameInfo.StatisticsData.EnterTime = EnterSurviveGameInfo.StatisticsData.EnterTime + 30;
			else
				break;
			end	
		end
	end);
end

g_tStatictisSurviveGameTime = {
	
}

--worldId 存档id
--mapId 副本id
function AddStatictisSurviveGameTime(worldId, mapId, ownMap, activeDays, worldtype, gameType)
	for i=1, #g_tStatictisSurviveGameTime do
		if g_tStatictisSurviveGameTime[i].WorldId == worldId and g_tStatictisSurviveGameTime[i].MapId == mapId then
			g_tStatictisSurviveGameTime[i].Time = g_tStatictisSurviveGameTime[i].Time + 1;
			return;
		end
	end

	table.insert(g_tStatictisSurviveGameTime, {WorldId=worldId, MapId=mapId, OwnMap=ownMap, ActiveDays=activeDays, WorldType=worldtype, GameType=gameType, Time=1});
end

function SurviveGame_Quit()
    Log( "call SurviveGame_Quit=============" );

	getglobal("PlayMainFrame"):Hide()

	AutoOpenPlayerInfo = true;
	GVoiceMgr:quitRoom();

	local id = ClientMgr:getApiId();
	if id == 38 or id == 39 or id == 41 or id == 42 then
		ClientMgr:setSdkFloatMenu(1);  									-- 1 退出游戏地图; 2 进入游戏地图
	end

	--30009 
	for i=1, #g_tStatictisSurviveGameTime do
		local t = g_tStatictisSurviveGameTime[i];
		statisticsGameEvent(30009, "%lld", t.WorldId, "%d", t.MapId, "%d", t.OwnMap, "%d", t.ActiveDays, "%d", t.WorldType, "%d", t.Time, "%s", t.GameType);
	end

	g_tStatictisSurviveGameTime = {};

	--统计存档数据
	if EnterSurviveGameInfo.StatisticsData then
		local totalTime = EnterSurviveGameInfo.StatisticsData.EnterTime; --AccountManager:getSvrTime() - EnterSurviveGameInfo.StatisticsData.EnterTime;
		if threadpool:waitting('InGame') then threadpool:notify('InGame', ErrorCode.FAILED); end
		print("kekeke SurviveGame_Quit totalTime:", totalTime);

		if totalTime < 30 or totalTime > 86400 then return end

		local activeDays = 0;
		if AccountManager.get_active_days then
			activeDays = AccountManager:get_active_days();
			if activeDays >= 15 then
				activeDays = 3;
			elseif activeDays >= 8 then
				activeDays = 2;
			elseif activeDays >= 2 then
				activeDays = 1;
			else
				activeDays = 0;
			end
		end

		--9000 单机自己的地图  游戏模式 活跃天    时长                        3|CN|1|7|232287600|6411|3|survive|4440
		--9001 单机下载地图    label    活跃天    时长   mapid                2|CN|1|36|230571984|6411|2|2272078562324|3|330
		--9002 联机地图        label    是否主机  是否自己的图 活跃天  时长   2|CN|1|13|383660732|6411|2|0|0|0|1260
		if EnterSurviveGameInfo.StatisticsData.GameType == 'single' then
			if EnterSurviveGameInfo.StatisticsData.OwnMap == 1 then
				statisticsGameEvent(9000, '%s', EnterSurviveGameInfo.StatisticsData.GameMode, '%d', activeDays,  '%d', totalTime);
			elseif EnterSurviveGameInfo.StatisticsData.GameLabel then
				if EnterSurviveGameInfo.StatisticsData.OWID > 0 then
					statisticsGameEvent(9001, '%d', EnterSurviveGameInfo.StatisticsData.GameLabel, '%d', activeDays,  '%d', totalTime, "%lld", EnterSurviveGameInfo.StatisticsData.OWID);
				else
					statisticsGameEvent(9001, '%d', EnterSurviveGameInfo.StatisticsData.GameLabel, '%d', activeDays,  '%d', totalTime);
				end
			end
		else
			if EnterSurviveGameInfo.StatisticsData.MultiGameLabel then
				statisticsGameEvent(9002, '%d', EnterSurviveGameInfo.StatisticsData.MultiGameLabel, '%d', EnterSurviveGameInfo.StatisticsData.Host, '%d', EnterSurviveGameInfo.StatisticsData.OwnMap, '%d', activeDays,  '%d', totalTime);
			end
		end
	end
end
	
function NewbieWorldId_Enter()	
	RunCutscene(0);
end

function ShowCurNoviceGuideTask()
	--[[
	local NoviceAwardFrame = getglobal("NoviceAwardFrame")
	if not AccountManager:getNoviceGuideState("welcome") then		--欢迎进入游戏
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(304), 1);
		getglobal("SurvivalGameNovice"):Show();		
	elseif not AccountManager:getNoviceGuideState("rotationview") then	--转动视角	
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(305), 2);
		SetGuideFingerInfo(600, 250, 100, 1, false, 0);
	elseif not AccountManager:getNoviceGuideState("move") then		--人物移动
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(306), 3);
		SetGuideFingerInfo(215, 530, 100, 4, false, 0);
	elseif not AccountManager:getNoviceGuideState("destroy") then		--破坏方块
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(307), 4);
	--	ClientCurGame:playEffect(-150, 950, -150, "1033.ent");
		ClientCurGame:playEffect(-150, 850, -170, "1035.ent");
	elseif not AccountManager:getNoviceGuideState("finishone") then		--完成了第一次任务
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(308), 5);
		NoviceAwardFrame:Show();
	elseif not AccountManager:getNoviceGuideState("lumber") then		--伐木
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(309), 6);
		ShortCutNoviceShow = true;	
		getglobal("PlayShortcut"):SetPoint("bottom", "PlayMainFrame", "bottom", 0, 100);
		getglobal("PlayShortcut"):Show();
		ClientCurGame:playEffect(-150, 850, 780, "1035.ent");
	elseif not AccountManager:getNoviceGuideState("finishtwo") then		--完成第二个任务
		ClientCurGame:stopEffect();
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(310));
		NoviceAwardFrame:Show();
	elseif not AccountManager:getNoviceGuideState("openBP") then		--打开背包
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(311), 7);
		getglobal("PlayMainFrameBackpack"):Show();
		SetGuideFingerInfo(882, 660, 0, 5, true, 120);
	elseif not AccountManager:getNoviceGuideState("chooseBPmake") then	--选择制作面板
		SetGuideTipsInfo(-260, 130, 1, DefMgr:getStringDef(312), 8);
		SetGuideFingerInfo(78, 403, 0, 5, true, 100);
	elseif not AccountManager:getNoviceGuideState("makeCT") then		--制作制作台
		local grid_index = CheckProductId(800, 0);
		if grid_index > 0 then
			if ClientBackpack:getGridEnough(grid_index) == 0 then
				SetGuideTipsInfo(-260, 130, 1, DefMgr:getStringDef(300));
			else
				SetGuideTipsInfo(-260, 30, 1, DefMgr:getStringDef(301), 9);
				local index = grid_index+1-PRODUCT_LIST_TWO_INDEX;
				local indexX = index - math.floor((index-1)/5)*5;
				local indexY = math.floor((index-1)/5);
				x = 200 + (indexX-1)*106;
				y = 150 + indexY*106;	
				SetGuideFingerInfo(x, y, 0, 5, true, 100);
			end
		else
			SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(300));
		end
	elseif not AccountManager:getNoviceGuideState("finishthree") then	--完成第三个任务
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(313), 10);
		NoviceAwardFrame:Show();
	elseif not AccountManager:getNoviceGuideState("chooseCT") then		--选择合成台
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(314), 11);
	elseif not AccountManager:getNoviceGuideState("placeCT") then		--放置合成台
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(315), 12);
	elseif not AccountManager:getNoviceGuideState("openCT") then		--打开合成台
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(316), 13);
		HideGridEffectForNoviceGuide();			
	elseif not AccountManager:getNoviceGuideState("makeWP") then		--合成台制作
		local grid_index = CheckNormalProductId(11011, 0);
		if grid_index > 0 then
			if ClientBackpack:getGridEnough(grid_index) == 0 then
				SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(302));
			else
				SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(303), 14);
				local index = grid_index+1-COMMON_PRODUCT_LIST_INDEX;
				local indexX = index - math.floor((index-1)/5)*5;
				local indexY = math.floor((index-1)/5);
				x = 240 + (indexX-1)*92;
				y = 115 + indexY*94;	
				SetGuideFingerInfo(x, y, 0, 5, true, 100);
			end
		else
			SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(300));
		end
	elseif not AccountManager:getNoviceGuideState("finishfour") then	--完成第四个任务
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(317));
		NoviceAwardFrame:Show();
	elseif not AccountManager:getNoviceGuideState("chooseBread") then	--选中面包
		MainPlayerAttrib:addHP(-4);
		getglobal("PlayerHPBar"):Show();
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(318), 15);
	elseif not AccountManager:getNoviceGuideState("eatBread") then		--吃面包
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(319), 16);
		SetGuideFingerInfo(1182, 457, 0, 7, true, 140, true);
	elseif not AccountManager:getNoviceGuideState("finishfive") then	--完成第五个任务
		HideGridEffectForNoviceGuide();
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(320), 17);
		NoviceAwardFrame:Show();
	elseif not AccountManager:getNoviceGuideState("wearEP1") then		--穿装备1-打开背包
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(321), 18);
		SetGuideFingerInfo(882, 660, 0, 5, true, 120);
	elseif not AccountManager:getNoviceGuideState("wearEP2") then		--穿装备2-打开角色面板
		SetGuideTipsInfo(-260, 130, 1, DefMgr:getStringDef(322), 19);
		SetGuideFingerInfo(80, 530, 0, 5, true, 120);
	elseif not AccountManager:getNoviceGuideState("wearEP3") then		--穿装备3-点击装备
		SetGuideTipsInfo(-260, 130, 1, DefMgr:getStringDef(323), 20);
		SetGuideFingerInfo(222, 315, 0, 5, true, 120);
	elseif not AccountManager:getNoviceGuideState("wearEP4") then		--穿装备4-放置装备
		SetGuideTipsInfo(-260, 130, 1, DefMgr:getStringDef(324), 21);
		SetGuideFingerInfo(997, 290, 0, 5, true, 120);
	elseif not AccountManager:getNoviceGuideState("wearEP5") then		--穿装备5-装备完成
		SetGuideTipsInfo(-260, 130, 1, DefMgr:getStringDef(325), 22);
		SetGuideFingerInfo(65, 85, 0, 5, true, 120);
	elseif not AccountManager:getNoviceGuideState("killzombie") then	--击杀僵尸
		SetGuideTipsInfo(-260, 65, 1, DefMgr:getStringDef(326), 23);
		MainPlayerAttrib:addBuff(61, 1);
		MainPlayerAttrib:addBuff(62, 1);
		ClientCurGame:addmob(3102, "1035");
	elseif not AccountManager:getNoviceGuideState("end") then	--击杀僵尸
		getglobal("NoviceGuideEndFrame"):Show();
		ClientMgr:playSound2D("sounds/ui/guide/guide_24.ogg", 1);
	end

	UpdateGuideTaskFrame();
	]]
end
-----------------------------------------筛选相关----------------------------------------------------
RankFlag = 1;			--1默认 2推荐 3赞 4下载量 5最新
local DownArchiveType  = 1;	--筛选下载存档的类型 ......
function ShowArchiveFilterFrame(label, order, orderNames)
	for i = 1, 4 do
		local filter = getglobal("ArchiveFilterFrameType"..i);
		local filterText = getglobal("ArchiveFilterFrameType"..i.."Font");
		if i <= #orderNames then
			filter:Show();
			filterText:SetText(orderNames[i]);
		else
			filter:Hide();
			filterText:SetText("");
		end
	end

	DownArchiveType = label;
	RankFlag = order;
	getglobal("ArchiveFilterFrame"):Show();
end

--点击筛选按钮
function DownArchiveFilterBtn_OnClick()
	if not CanUseNet() then
		return;		
	end

	local clientId = this:GetClientID();

	if clientId >= 1 and clientId <= 9 then
		if DownArchiveType ~= clientId then
			DownArchiveType = clientId;
			SetDownArchiveFilterBtnCheck(1, clientId);
		end	
	end	
end

function DownArchiveFilterBtn2_OnClick()
	if not CanUseNet() then
		return;		
	end

	local clientId = this:GetClientID();

	if clientId >= 1 and clientId <= 4 then
		if RankFlag ~= clientId then
			RankFlag = clientId;
			SetDownArchiveFilterBtnCheck(2, clientId);
		end	
	end
end

function SetDownArchiveFilterBtnCheck(type, id)
	if type == 1 then 	--存档类型筛选
		for i=1, 9 do
			local filter = getglobal("ArchiveFilterFrameFilter"..i);
			local check = getglobal("ArchiveFilterFrameFilter"..i.."Checked");

			local clientId = filter:GetClientID();
			if id == clientId then
				check:Show();
			else
				check:Hide();
			end	
		end
	else			--存档排行筛选
		for i=1, 4 do
			local filter = getglobal("ArchiveFilterFrameType"..i);
			local check = getglobal("ArchiveFilterFrameType"..i.."Checked");

			local clientId = filter:GetClientID();
			if id == clientId then
				check:Show();
			else
				check:Hide();
			end
		end
	end
end

function ArchiveFilterFrame_OnLoad()
	for i=1, 9 do
		local icon = getglobal("ArchiveFilterFrameFilter"..i.."Icon");
		local name = getglobal("ArchiveFilterFrameFilter"..i.."Font");
		local gameLabel = getglobal("ArchiveFilterFrameFilter"..i):GetClientID();
		SetRoomTag(icon, name, gameLabel);
	end

	t_TypeNameId = {524, 194, 3844, 193, 192};
	for i=1, 4 do
		local name = getglobal("ArchiveFilterFrameType"..i.."Font");
		name:SetText(GetS(t_TypeNameId[i]));
	end
end

function ArchiveFilterFrame_OnShow()
	SetDownArchiveFilterBtnCheck(1, DownArchiveType);
	SetDownArchiveFilterBtnCheck(2, RankFlag);
	
	--getglobal("ArchiveFilterFrame"):SetClientUserData(0, DownArchiveType);
	--getglobal("ArchiveFilterFrame"):SetClientUserData(1, RankFlag);

	SetMiniWorksBoxsDealMsg(false);
end

function ArchiveFilterFrame_OnHide()
	SetMiniWorksBoxsDealMsg(true);
end

function ArchiveFilterFrameCloseBtn_OnClick()
	getglobal("ArchiveFilterFrame"):Hide();
end

function ArchiveFilterFrameConfirmBtn_OnClick()
	getglobal("ArchiveFilterFrame"):Hide();
	--local type = getglobal("ArchiveFilterFrame"):GetClientUserData(0);
	--local rank = getglobal("ArchiveFilterFrame"):GetClientUserData(1);
	if getglobal("PlayerCenterFrame"):IsShown() then
		PlayerCenterFrame_SetFilter(DownArchiveType, RankFlag);
	else
		MiniWorksFrame_SetFilter(DownArchiveType, RankFlag);
	end
	--if type ~= DownArchiveType or rank ~= RankFlag then
	--	MoreGameWatchOWLis();
	--end
end
---------------------------------------------------ArchiveInfoFrame---------------------------------------------------
local Comment_Max_Num = 150;
local DelCommentIdx = -1;
local t_CommentList = {};	--评论列表
local CurCommentTime = 0;	--评论列表里最后一条评论的时间
local t_GoodCommentList = {};		--LLTODO:精彩评论列表
local t_ConnoisseurCommentList = {}; --鉴赏家评论列表
local t_DeleteCommentHistory = {};	--LLDO:删除的评论记录

--parent UserData0 uin
function CommentTemplateName_OnClick()	
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end

	local uin = this:GetParentFrame():GetClientUserData(0);
	if uin == AccountManager:getUin() then
		ShowGameTips(GetS(775), 3);
		return;
	end
	if BuddyManager:requestBuddyWatch(uin) then
		SearchWatchUin = uin;
		getglobal("ArchiveInfoFrame"):Hide();
	end
end

--UserData0 uin;
--UserData1 commentIdx;
function CommentTemplateDel_OnClick()
	if DelCommentIdx < 0 then
		local uin = this:GetClientUserData(0);
		DelCommentIdx = this:GetClientUserData(1);
		AccountManager:requestOwCommentDel(ArchiveWorldDesc.worldid, uin);
		getglobal("LoadLoopFrame"):IsShown();
	end
end

function ArchiveInfoFrame_OnLoad()
	for i=1, Comment_Max_Num do
		local comment = getglobal("Comment"..i);
		if i == 1 then
			comment:SetPoint("top", "OwCommentBoxPlane", "top", 0, 0);
		else
			local foreIndex = i-1;
			local foreComment = getglobal("Comment"..foreIndex);
			comment:SetPoint("top", foreComment:GetName(), "bottom", 0, 0);
		end
	
		local bkg1 = getglobal("Comment"..i.."Bkg1");
		local bkg2 = getglobal("Comment"..i.."Bkg2");
		if i % 2 == 1 then
			bkg1:Show();
			bkg2:Hide();
		else
			bkg2:Show();
			bkg1:Hide();
		end
	end

	this:RegisterEvent("GIE_OWCOMMENTLIST");
	this:RegisterEvent("GIE_OWCOMMENTDEL");
end

function ArchiveInfoFrame_OnEvent()
	if arg1 == "GIE_OWCOMMENTLIST" then
		if getglobal("ArchiveInfoFrame"):IsShown() then
			if getglobal("LoadLoopFrame"):IsShown() then
				getglobal("LoadLoopFrame"):Hide();
			end

			local ge = GameEventQue:getCurEvent();
			if ge.body.gameevent.result == -2 then	
				if AccountManager:getNumOwCommentList() == 0 then	--没有评论
					ShowGameTips(GetS(769), 3);
				else							--没有更多评论
					ShowGameTips(GetS(770), 3);
				end
			elseif ge.body.gameevent.result == 0 then			--拉取评论成功
				UpdateShareArchiveInfoComment(true);
			else								--失败
			--	ShowGameTips(GetS(771), 3);
			end
		end
	elseif arg1 == "GIE_OWCOMMENTDEL" then
		if getglobal("ArchiveInfoFrame"):IsShown() then
			if getglobal("LoadLoopFrame"):IsShown() then
				getglobal("LoadLoopFrame"):Hide();
			end
			
			local ge 	= GameEventQue:getCurEvent();
			local result 	= ge.body.gameevent.result;
			if result == 0 then			--删除评论成功
				ShowGameTips(GetS(772), 3);
				AccountManager:delOwComment(DelCommentIdx);
				UpdateShareArchiveInfoComment(false);				
			elseif result == -1 then		--网络原因
				ShowGameTips(GetS(771), 3);
			else					--删除失败
				ShowGameTips(GetS(773), 3);
			end
		end
		DelCommentIdx = -1;
	end
end

function ArchiveInfoFrame_OnShow()

	if getglobal("MiniWorksFrame"):IsShown() then
		getglobal("ArchiveInfoFrame"):SetPoint("center", "MiniWorksFrame", "center", 0, 0);
		getglobal("ArchiveInfoFrameMask"):Show();
	else
		getglobal("ArchiveInfoFrame"):SetPoint("right", "LobbyFrameArchiveFrame", "left", -20, 5);
		getglobal("ArchiveInfoFrameMask"):Hide();
	end

	if ArchiveWorldDesc ~= nil then
		UpdateShareArchiveInfoIntroduce();
	else
		getglobal("ArchiveInfoFrame"):Hide();
	end

	if getglobal("MiniWorksFrame"):IsShown() then
		SetMiniWorksBoxsDealMsg(false);
	end

	if IsInIosSpecialReview() then		
		getglobal("ArchiveInfoFrameIntroduceStarGameBtn"):SetPoint("bottom", "ArchiveInfoFrame", "bottom", 0, -7);
		getglobal("ArchiveInfoFrameIntroduceStarOnlineBtn"):Hide();
	end

	if not getglobal("MiniWorksFrame"):IsShown() then
		--材质包
		if  getglobal("PlayerCenterFrame"):IsShown() then
			getglobal("ArchiveInfoFrameEditMaterialBtn"):Hide();
			getglobal("ArchiveInfoFrameIntroduceStarGameBtn"):Hide();
			getglobal("ArchiveInfoFrameIntroduceStarOnlineBtn"):Hide();
		else
			getglobal("ArchiveInfoFrameEditMaterialBtn"):Show();
		end

		if not AccountManager:getNoviceGuideState("guidematmod") then
			getglobal("ArchiveInfoFrameEditMaterialBtnGuide"):Show();
		else
			getglobal("ArchiveInfoFrameEditMaterialBtnGuide"):Hide();
		end

		--插件
		if AccountManager:canEditMod(ArchiveWorldDesc.worldid) then
			getglobal("ArchiveInfoFrameEditModBtn"):Show();
		else
			getglobal("ArchiveInfoFrameEditModBtn"):Hide();
		end
	else
		getglobal("ArchiveInfoFrameEditMaterialBtn"):Hide();
	    getglobal("ArchiveInfoFrameEditModBtn"):Hide();
	end

	if IsInIosSpecialReview() then
		getglobal("ArchiveInfoFrameEditMaterialBtn"):Hide();
		getglobal("ArchiveInfoFrameEditMaterialBtnGuide"):Hide();
		getglobal("ArchiveInfoFrameEditModBtn"):Hide();
	end
	
	if ArchiveWorldDesc.worldtype == 9 then
		--getglobal("ArchiveInfoFrameEditMaterialBtn"):Hide();
		--getglobal("ArchiveInfoFrameEditModBtn"):Hide();
	end
end

function ArchiveInfoFrameEditMaterialBtnGuide_OnShow()
	getglobal("ArchiveInfoFrameEditMaterialBtnGuideEffect"):SetUVAnimation(100, true);
end

function ArchiveInfoFrameEditMaterialBtnGuide_OnClick()
	AccountManager:setNoviceGuideState("guidematmod", true);
	getglobal("ArchiveInfoFrameEditMaterialBtnGuide"):Hide();
end

function ArchiveInfoFrame_OnHide()
	getglobal("ArchiveInfoFrameMask"):Hide();

	CurArchiveMap = nil;
	CurArchiveMapOptions = {};

	if getglobal("MiniWorksFrame"):IsShown() then
		SetMiniWorksBoxsDealMsg(true);
	end
end

function MyModsBtn_OnClick()
	FrameStack.reset("LobbyFrame");
	local args = {
		editmode = 2,
		uuid = ModMgr:getUserDefaultModUUID(),
		isMapMod = false,
	};
	FrameStack.enterNewFrame("MyModsEditorFrame", args);
	
	--td统计
	statisticsGameEvent(501);

	ClientMgr:statisticsGameEvent("ModEvent", "点击插件库按钮");

	if not AccountManager:getNoviceGuideState("guidemods") then
		AccountManager:setNoviceGuideState("guidemods", true);
	end
end

function MyModsBtnGuide_OnClick()
	AccountManager:setNoviceGuideState("guidemods", true);
	getglobal("LobbyFrameArchiveFrameMyModsBtnGuide"):Hide();
end

function ArchiveInfoFrameMask_OnClick()
	getglobal("ArchiveInfoFrame"):Hide();
end

function ArchiveInfoFrameCloseBtn_OnClick()
	getglobal("ArchiveInfoFrame"):Hide();
end

function ArchiveInfoFrameIntroduceBtn_OnClick()
	if getglobal("ArchiveInfoFrameIntroduce"):IsShown() then return end
	UpdateShareArchiveInfoIntroduce();
end

local StartGameMatModUuid = nil;

--开始编辑录像
function ArchiveInfoFrameIntroduceRecordEditBtn_OnClick()
	if SelectArchiveIndex == 0 then
		--提示选择存档
		ShowGameTips(GetS(13), 3);
		return;
	end
	
	local archiveData = GetOneArchiveData(SelectArchiveIndex);
	if archiveData == nil then return end
	local worldInfo = archiveData.info;
	if worldInfo.openpushtype >= 4 then
		ShowGameTips(GetS(15), 3);
		return;
	end
	
	if worldInfo.realowneruin == AccountManager:getUin() then
		RequestEnterWorld(worldInfo.worldid, false, function(succeed)
			if succeed then
			  RecordPkgMgr:setEdit(true)
			  ShowLoadingFrame();
			  getglobal("LobbyFrame"):Hide();	
			end
		end);
	else
		ReqSearchMapsByUin(worldInfo.downloaduin);
		getglobal("MiniLobbyFrame"):Hide();
		getglobal("LobbyFrame"):Hide();
		getglobal("MiniWorksFrame"):Show();
		MiniworksGotoLabel(6);
	end
	statisticsGameEvent(40002, "%lld", worldInfo.worldid);  --编辑录像埋点
end

--开始播放录像
function ArchiveInfoFrameIntroduceRecordPlayBtn_OnClick()
	if SelectArchiveIndex == 0 then
		--提示选择存档
		ShowGameTips(GetS(13), 3);
		return;
	end
	
	local archiveData = GetOneArchiveData(SelectArchiveIndex);
	if archiveData == nil then return end
	local worldInfo = archiveData.info;
	if worldInfo.openpushtype >= 4 then
		ShowGameTips(GetS(15), 3);
		return;
	end

	RequestEnterWorld(worldInfo.worldid, false, function(succeed)
		if succeed then
		  RecordPkgMgr:setEdit(false)
		  ShowLoadingFrame();
		  getglobal("LobbyFrame"):Hide();	
		end
	end);
end

--开始单机游戏
function ArchiveInfoFrameIntroduceStarGameBtn_OnClick()
	TamedAnimal_RequestReview = -1;
	isMiniWorkEnterWorld = false;
	if AccountManager:getMyWorldList():getNumWorld() == 0 then
		--没有存档，去创建存档
		LobbyFrameCreateNewWorldBtn_OnClick();
		return;
	end

	if SelectArchiveIndex == 0 then
		--提示选择存档
		ShowGameTips(GetS(13), 3);
		return;
	end

	if SelectArchiveIndex == ShareingMapIndex and ClientMgr:isSharingOWorld() then
		--正在分享，提示分享完成才能进入
		ShowGameTips(GetS(14), 3);
		return;
	end
	
	local archiveData = GetOneArchiveData(SelectArchiveIndex);
	if archiveData == nil then return end
	local worldInfo = archiveData.info;
	if worldInfo.openpushtype >= 4 then
		ShowGameTips(GetS(15), 3);
		return;
	end

	local mapIsBreakLaw = BreakLawMapControl:VerifyMapID(worldInfo.fromowid);
	print("ArchiveInfoFrameIntroduceStarGameBtn_OnClick", worldInfo.fromowid)
	if not mapIsBreakLaw then
		ShowGameTips(GetS(3632), 3);
		return;
	end

	if worldInfo.openpushtype == 3 and IsNewbieWorld(worldInfo.worldid) == false then	--没有数据
		if worldInfo.open == 0 then	--提示删除存档
			local text = GetS(159);
			MessageBox(4, text);
			getglobal("MessageBoxFrame"):SetClientString( "切换帐号未分享地图" );
			return;
		elseif worldInfo.open == 1 or worldInfo.open == 2 then
			local text = GetS(160);
			MessageBox(5, text);
			getglobal("MessageBoxFrame"):SetClientUserData(0, SelectArchiveIndex);
			getglobal("MessageBoxFrame"):SetClientString( "切换帐号分享下载地图" );
			return;
		end
	end


	local function RequestEnterWorld_callback()
		RequestEnterWorld(worldInfo.worldid, false, function(succeed)
			if succeed then
				getglobal("LobbyFrame"):Hide();	
				ShowLoadingFrame();
				ns_ma.ma_play_map_set_enter( { where="single"} )

				if worldInfo.realowneruin > 1 and worldInfo.owneruin ~= worldInfo.realowneruin then --下载的地图
					statisticsGameEvent(8007,"%d",worldInfo.worldType);
					statisticsGameEvent(8008,"%d",worldInfo.gameLabel);
				else                                                                           --自己创建的地图
					statisticsGameEvent(8006,"%d",worldInfo.worldType);
				end
			end
		end);
	end


	--判断是否提醒玩家分享地图
	if  ns_LongTimeShareMap.warning( worldInfo.worldid ) then
		Log("self map LongTimeShareMap need warning ")
		MessageBox( 21, GetS(9139), function(btn)
			if btn == 'left' then
				Log("press left")  --直接开始
				RequestEnterWorld_callback();
			else
				Log("press right")   --前往分享
				
				local frameBox 	= "ArchiveBtn"..SelectArchiveIndex.."SlidingFrame";				
				local plane_    = "ArchiveBtn"..SelectArchiveIndex.."SlidingFramePlane";
				
				getglobal(plane_):SetPoint("left", frameBox, "left", -295, 0);
				getglobal(frameBox):setCurOffsetX(-295);

				local archiveData = GetOneArchiveData(SelectArchiveIndex);
				if archiveData == nil then return end
				local worldDesc = archiveData.info;
				if ClientMgr:getVersionParamInt("ShareExsitMod", 1) ~= 1 and worldDesc ~= nil and AccountManager:isExistMod(worldDesc.worldid) then
					ShowGameTips(GetS(3809), 3);
					return;
				end				
				getglobal("ShareArchiveInfoFrame"):SetClientUserData(0, SelectArchiveIndex);
				getglobal("ShareArchiveInfoFrame"):SetClientUserData(1, 2);
				getglobal("ShareArchiveInfoFrame"):Show();

			end
		end );
	else
		RequestEnterWorld_callback();
	end

end


--提醒曾经备份的玩家 上传该地图
ns_LongTimeShareMap = {}


--设置有备份操作
ns_LongTimeShareMap.set_backup_time = function( worldInfo )
	--通过备份操作触发行为
	if  worldInfo.realowneruin >= 1000 and worldInfo.owneruin == worldInfo.realowneruin then
		local history_ =  getkv("play_history", "self_map_play") or {}
		var_dump( history_ )
		history_[ worldInfo.worldid ] = history_[ worldInfo.worldid ] or {};
		history_[ worldInfo.worldid ].backup_time = getServerNow()
		setkv("play_history", history_, "self_map_play" )
	end
end


-- 判断是否需要提醒文件share地图
ns_LongTimeShareMap.warning = function( worldid_id )
	local history_ = getkv("play_history", "self_map_play") or {}
	var_dump( history_ )	

	-- 玩家如果备份过地图，且地图时间玩的时间超过10天
	if  history_[ worldid_id ] and history_[ worldid_id ].backup_time and history_[ worldid_id ].play_time and  history_[ worldid_id ].play_time >= 30*60 then
		if  history_[ worldid_id ].backup_time then
			history_[ worldid_id ] = nil   --已经提醒，取消备份时间
			setkv("play_history", history_, "self_map_play" )
			return true
		end
	end
	return false
end


--设置游戏总玩的时间
ns_LongTimeShareMap.set_play_time = function( worldid_id )
	local history_ =  getkv("play_history", "self_map_play") or {}
	var_dump( history_ )
	if  history_[ worldid_id ] and history_[ worldid_id ].backup_time then
		local play_time_ = 0
		if  WorldMgr and WorldMgr.getWorldTime then
			play_time_ = WorldMgr:getWorldTime() + 30*60*20  --增加30分钟预留时间
		else
			play_time_ = 30*60*20   --30分钟预留时间
		end

		if  play_time_ >= 30*60*20 then
			history_[ worldid_id ].play_time = math.floor(play_time_ * 0.05)  --1秒=20tick
			setkv("play_history", history_, "self_map_play" )
		end
	end
end



function RequestEnterWorld(worldid, isMultiplayer, callback, userdata)
	isMultiplayer = isMultiplayer or false;
	Log('RequestEnterWorld worldid='..worldid..' isMultiplayer='..tostring(isMultiplayer));

	local matmodUuid = nil;

	--是否有材质包
	local loadmodflags = LuaInterface:band(LMF_Default, LuaInterface:bnot(LMF_ParseComponents));
	ModMgr:loadWorldMods(worldid, loadmodflags);
	for i = 0, ModMgr:getMapModCount() - 1 do
		local moddesc = ModMgr:getMapModDescByIndex(i);
		if moddesc.modtype == 1 then
			matmodUuid = moddesc.uuid;
		end
	end
	ModMgr:unLoadCurMods(worldid, false);

	local tmpdata = {
		worldid = worldid,
		isMultiplayer = isMultiplayer,
		matmodUuid = matmodUuid,
		callback = callback,
		userdata = userdata,
	};

	if matmodUuid then
		--检查材质包是否解锁
		ReqGetMaterialModUnlocked(matmodUuid, OnRespGetMatModState, tmpdata);
	else
		OnRespGetMatModState(true, tmpdata);
	end
end

function OnRespGetMatModState(unlocked, tmpdata)
	Log("OnRespGetMatModState unlocked="..tostring(unlocked));

	local worldid = tmpdata.worldid;
	local isMultiplayer = tmpdata.isMultiplayer;

	ModMgr:clearDisableWorldMods();

	if not unlocked then  --材质包未解锁
		ShowGameTips(GetS(4782), 3);
		ModMgr:setDisableWorldMod(tmpdata.matmodUuid, true);
	end

	if AccountManager:requestEnterWorld(worldid, isMultiplayer) then
		if tmpdata.callback then
			tmpdata.callback(true, tmpdata.userdata);
		end
		local worldtype = CSMgr:getWorldType(worldid);
		if worldtype == 0 then
			ClientMgr:statisticsGameEvent("EnterSurviveWNum");
		elseif worldtype == 1 or worldtype == 3 then
			ClientMgr:statisticsGameEvent("EnterCreateWNum");
		elseif worldtype == 2 then
			ClientMgr:statisticsGameEvent("EnterExtremityWNum");
		elseif worldtype == 4 then
			ClientMgr:statisticsGameEvent("EnterGameMakerWNum");
		end
	else
		if tmpdata.callback then
			tmpdata.callback(false, tmpdata.userdata);
		end
	end
end

--快速联机
function ArchiveInfoFrameIntroduceStarOnlineBtn_OnClick()
	FastOnlineWID = ArchiveWorldDesc.worldid;
	local mapIsBreakLaw = BreakLawMapControl:VerifyMapID(ArchiveWorldDesc.fromowid);
	if not mapIsBreakLaw then
		ShowGameTips(GetS(3633), 3);
		return;
	end

	MultiplayerLobbyFrameRoom();
end

--收藏/取消收藏
function ArchiveInfoFrameIntroduceCollectBtn_OnClick()
	if ( getglobal("MiniWorksFrame"):IsShown() or getglobal("MiniWorksArchiveInfoFrame"):IsShown() ) and CurArchiveMap then
		if IsMapCollected(CurArchiveMap.owid) then
			ReqRemoveCollectMap(CurArchiveMap);
		else
			ReqAddCollectMap(CurArchiveMap);
		end
	end
end

--筛选出此地图的房间
function ArchiveInfoFrameTopFilterRoomOWBtn_OnClick()
	if ClientCurGame:isInGame() then
		ShowGameTips(GetS(1330), 3);
		return;
	end

	if CurArchiveMap then
		SearchSelectRoomOWByUin(CurArchiveMap.author_uin, CurArchiveMap.owid, CurArchiveMap);
	end

	if getglobal("PlayerCenterFrame"):IsShown() then
		getglobal("PlayerCenterFrame"):Hide();
	end
end

--地图功能按钮：下载/暂停/进入
function ArchiveInfoFrameIntroduceMiniworksFuncBtn_OnClick()
	if getglobal("MiniWorksFrame"):IsShown() and CurArchiveMap then
		local funcBtnUi = getglobal("ArchiveInfoFrameIntroduceMiniworksFuncBtn");
		MapFuncBtn_OnClick(funcBtnUi, CurArchiveMap, CurArchiveMapOptions);
	end
end

function ArchiveInfoFrameCommentBtn_OnClick()
	if (ArchiveWorldDesc.open ~= 1 and ArchiveWorldDesc.open ~= 2) and ArchiveWorldDesc.realowneruin == ArchiveWorldDesc.owneruin then
		ShowGameTips(GetS(766), 3);
		return;
	end

	local mapIsBreakLaw = BreakLawMapControl:VerifyMapID(ArchiveWorldDesc.fromowid);
	if not mapIsBreakLaw then
		ShowGameTips(GetS(3636), 3);
		return;
	end

	if getglobal("ArchiveInfoFrameComment"):IsShown() then return end

	local owid = 0;
	if ArchiveWorldDesc.realowneruin == ArchiveWorldDesc.owneruin then
		owid = ArchiveWorldDesc.worldid;
	else
		owid = ArchiveWorldDesc.fromowid;
	end

	t_CommentList = {};
	CurCommentTime = 0;

	local rank = 0;
	local uin = 0;

	if getglobal("MiniWorksArchiveInfoFrame"):IsShown() and CurArchiveMap then
		rank = CurArchiveMap.rank;
		uin = CurArchiveConnoisseurUin;
	end

	RequestOwCommentList(owid, rank, uin);
end

function UpdateShareArchiveInfoIntroduce()
	getglobal("ArchiveInfoFrameComment"):Hide();
	getglobal("ArchiveInfoFrameCommentBtnName"):SetTextColor(158, 132, 94);
	getglobal("ArchiveInfoFrameCommentBtnNormal"):SetTexUV("wdcc_fenye02.png");
	getglobal("ArchiveInfoFrameCommentBtnPushedBG"):SetTexUV("wdcc_fenye02.png");

	getglobal("ArchiveInfoFrameIntroduce"):Show();
	getglobal("ArchiveInfoFrameIntroduceBtnName"):SetTextColor(255, 233, 195);
	getglobal("ArchiveInfoFrameIntroduceBtnNormal"):SetTexUV("wdcc_fenye01.png");
	getglobal("ArchiveInfoFrameIntroduceBtnPushedBG"):SetTexUV("wdcc_fenye01.png");

	Log("UpdateShareArchiveInfoIntroduce");
	Log("   worldid = "..tostring(ArchiveWorldDesc.worldid));
	Log("   fromowid = "..tostring(ArchiveWorldDesc.fromowid));
	Log("   owneruin = "..tostring(ArchiveWorldDesc.owneruin));
	Log("   realowneruin = "..tostring(ArchiveWorldDesc.realowneruin));
	--Log("   worldtype = "..tostring(ArchiveWorldDesc.worldtype));
	--Log("   worldname = "..tostring(ArchiveWorldDesc.worldname));
	--Log("   ownernick = "..tostring(ArchiveWorldDesc.ownernick));
	--Log("   logintime = "..tostring(ArchiveWorldDesc.logintime));
	--Log("   createtime = "..tostring(ArchiveWorldDesc.createtime));
	--Log("   credit = "..tostring(ArchiveWorldDesc.credit));
	--Log("   open = "..tostring(ArchiveWorldDesc.open));
	--Log("   closepermits = "..tostring(ArchiveWorldDesc.closepermits));
	--Log("   normalpermits = "..tostring(ArchiveWorldDesc.normalpermits));
	--Log("   otherpermits = "..tostring(ArchiveWorldDesc.otherpermits));
	--Log("   curplayers = "..tostring(ArchiveWorldDesc.curplayers));
	--Log("   maxplayers = "..tostring(ArchiveWorldDesc.maxplayers));
	--Log("   memo = "..tostring(ArchiveWorldDesc.memo));
	--Log("   openpushtype = "..tostring(ArchiveWorldDesc.openpushtype));
	--Log("   openpushprocess = "..tostring(ArchiveWorldDesc.openpushprocess));
	--Log("   shareVersion = "..tostring(ArchiveWorldDesc.shareVersion));
	--Log("   active = "..tostring(ArchiveWorldDesc.active));
	--Log("   flag = "..tostring(ArchiveWorldDesc.flag));
	--Log("   downloadNum = "..tostring(ArchiveWorldDesc.downloadNum));
	--Log("   ownerCltVer = "..tostring(ArchiveWorldDesc.ownerCltVer));
	--Log("   fileSize = "..tostring(ArchiveWorldDesc.fileSize));
	--Log("   realNickName = "..tostring(ArchiveWorldDesc.realNickName));
	--Log("   realModel = "..tostring(ArchiveWorldDesc.realModel));
	--Log("   ownerIconFrame = "..tostring(ArchiveWorldDesc.ownerIconFrame));
	--Log("   ownerIconParts = "..tostring(ArchiveWorldDesc.ownerIconParts));
	--Log("   gameLabel = "..tostring(ArchiveWorldDesc.gameLabel));
	--Log("   creditfloat = "..tostring(ArchiveWorldDesc.creditfloat));

	--头像
	local rolemodel = ArchiveWorldDesc.realModel;
	getglobal("ArchiveInfoFrameIntroduceHeadBtnIcon"):SetTexture("ui/roleicons/"..rolemodel..".png");
	--玩家名称
	if AccountManager:getUin() == ArchiveWorldDesc.realowneruin then
		getglobal("ArchiveInfoFrameIntroduceLinkName"):Hide();
		getglobal("ArchiveInfoFrameIntroduceName"):Show();
		getglobal("ArchiveInfoFrameIntroduceName"):SetText(ArchiveWorldDesc.realNickName);
	else
		getglobal("ArchiveInfoFrameIntroduceName"):Hide();
		getglobal("ArchiveInfoFrameIntroduceLinkName"):Show();
		getglobal("ArchiveInfoFrameIntroduceLinkName"):SetText("#L#c71c531"..ArchiveWorldDesc.realNickName.."#n", 247, 214, 166);
	end
	

	--mini号
	changeAbroadRealowneruin(ArchiveWorldDesc)  	--转换海外版本
	getglobal("ArchiveInfoFrameIntroduceMini"):SetText( getShortUin(ArchiveWorldDesc.realowneruin) );

	local vipinfo = VipInfo();
	vipinfo:LoadFromBriefInfo(ArchiveWorldDesc.credit);

	--版本号
	if hasUpdate2ShareVersion(ArchiveWorldDesc.worldid, ArchiveWorldDesc.shareVersion) then
		getglobal("ArchiveInfoFrameIntroduceShareVersion"):SetText(GetS(503));
	else
		getglobal("ArchiveInfoFrameIntroduceShareVersion"):SetText("");
	end
	--地图描述
	if ArchiveWorldDesc.memo == "" then
		getglobal("ArchiveInfoFrameIntroduceDesc"):SetText(GetS(178), 255, 255, 255);
	else
		getglobal("ArchiveInfoFrameIntroduceDesc"):SetText(ArchiveWorldDesc.memo, 255, 255, 255);
	end
	
	--需求最低的游戏版本号
	local needCltVer = getglobal("ArchiveInfoFrameIntroduceNeedCltVer");
	local needCltVerBkg = getglobal("ArchiveInfoFrameIntroduceNeedCltVerBkg");
	needCltVerBkg:Hide();
	needCltVer:SetText("");	

	--标签
	local labelIcon = getglobal("ArchiveInfoFrameIntroduceLabelIcon")
	local label = getglobal("ArchiveInfoFrameIntroduceLabel")
	--Label
	local gameLabel = ArchiveWorldDesc.gameLabel;
	if gameLabel == 0 then
		gameLabel = GetLabel2Owtype(ArchiveWorldDesc.worldtype);
	end
	SetRoomTag(labelIcon, label, gameLabel);
	--评分
	local grade = getglobal("ArchiveInfoFrameIntroduceGrade");
	local gradeBkg = getglobal("ArchiveInfoFrameIntroduceGradeBkg");
	if getglobal("LobbyFrameArchiveFrame"):IsShown() and ArchiveWorldDesc.realowneruin == ArchiveWorldDesc.owneruin then
		grade:Hide();
		gradeBkg:Hide();
	else
		grade:Show();
		gradeBkg:Show();
		SetArchiveGradeUI(grade, ArchiveWorldDesc.creditfloat);	
	end
	--Tag
	local tagBkg = getglobal("ArchiveInfoFrameIntroduceTagBkg");
	local tagName = getglobal("ArchiveInfoFrameIntroduceTagName");
	SetRankTag(tagBkg, tagName, ArchiveWorldDesc.ownerIconParts); 

	--截图
	local mapIsBreakLaw = BreakLawMapControl:VerifyMapID(ArchiveWorldDesc.fromowid);
	if mapIsBreakLaw then
		if getglobal("MiniWorksFrame"):IsShown() and CurArchiveMap then
			GetMapThumbnail(CurArchiveMap, "ArchiveInfoFrameIntroducePic");
		else
			local huires = Snapshot:getSnapshotTexture(ArchiveWorldDesc.worldid);
			getglobal("ArchiveInfoFrameIntroducePic"):SetTextureHuires(huires);
		end
	else
		getglobal("ArchiveInfoFrameIntroducePic"):SetTexture("ui/snap_jubao.png");
	end

	--单人游戏、快速联机
	local starBtn = getglobal("ArchiveInfoFrameIntroduceStarGameBtn");
	local onlineBtn = getglobal("ArchiveInfoFrameIntroduceStarOnlineBtn");
	--编辑录像、播放录像
	local editBtn = getglobal("ArchiveInfoFrameIntroduceRecordEditBtn");
	local playBtn = getglobal("ArchiveInfoFrameIntroduceRecordPlayBtn");
	local editBtnName = getglobal("ArchiveInfoFrameIntroduceRecordEditBtnName");
	
	if ArchiveWorldDesc.worldtype == 9 then	
		starBtn:Hide();
		onlineBtn:Hide();
		if ArchiveWorldDesc.realowneruin == AccountManager:getUin() then
			editBtnName:SetText(GetS(7517));
			if CSMgr:isWorldRecordHaveCamera(ArchiveWorldDesc.worldid) then
				editBtn:Show();
				playBtn:Show();
				editBtn:SetPoint("bottom", "ArchiveInfoFrameIntroduce", "bottom", -115, -8);
				playBtn:SetPoint("bottom", "ArchiveInfoFrameIntroduce", "bottom", 115, -8);
			else
				editBtn:SetPoint("bottom", "ArchiveInfoFrameIntroduce", "bottom", 0, -8);
				editBtn:Show()
				playBtn:Hide();
			end
		else
			editBtn:Show();
			playBtn:Show();
			editBtnName:SetText(GetS(7562));
			editBtn:SetPoint("bottom", "ArchiveInfoFrameIntroduce", "bottom", -115, -8);
			playBtn:SetPoint("bottom", "ArchiveInfoFrameIntroduce", "bottom", 115, -8);
		end
	else
		editBtn:Hide();
		playBtn:Hide();
		if getglobal("LobbyFrameArchiveFrame"):IsShown() then
			starBtn:Show();
			
			if ArchiveWorldDesc.worldid == NewbieWorldId or ArchiveWorldDesc.worldtype == 2 then
				starBtn:SetPoint("bottom", "ArchiveInfoFrameIntroduce", "bottom", 0, -8);
				onlineBtn:Hide();
			else
				starBtn:SetPoint("bottom", "ArchiveInfoFrameIntroduce", "bottom", -115, -8);
				onlineBtn:SetPoint("bottom", "ArchiveInfoFrameIntroduce", "bottom", 115, -8);
				onlineBtn:Show();
				if ClientMgr:getNetworkState() == 0 then	--无网络时
					onlineBtn:Disable();
					getglobal("ArchiveInfoFrameIntroduceStarOnlineBtnNormal"):SetGray(true);
				else
					onlineBtn:Enable();
					getglobal("ArchiveInfoFrameIntroduceStarOnlineBtnNormal"):SetGray(false);
				end
			end
		else
			starBtn:Hide();
			onlineBtn:Hide();
		end
	end

	--收藏按钮
	if getglobal("MiniWorksFrame"):IsShown() and CurArchiveMap then
		if not CurArchiveMap.from_tdr then
			getglobal("ArchiveInfoFrameIntroduceCollectBtn"):Show();

			if IsMapCollected(CurArchiveMap.owid) then  --已收藏
				getglobal("ArchiveInfoFrameIntroduceCollectBtnCancel"):Show();
				getglobal("ArchiveInfoFrameIntroduceCollectBtnCollect"):Hide();
				getglobal("ArchiveInfoFrameIntroduceCollectBtnNormal"):SetTexUV("mngf_btn04");
				getglobal("ArchiveInfoFrameIntroduceCollectBtnPushedBG"):SetTexUV("mngf_btn04");
			else  --未收藏
				getglobal("ArchiveInfoFrameIntroduceCollectBtnCancel"):Hide();
				getglobal("ArchiveInfoFrameIntroduceCollectBtnCollect"):Show();
				getglobal("ArchiveInfoFrameIntroduceCollectBtnNormal"):SetTexUV("mngf_btn05");
				getglobal("ArchiveInfoFrameIntroduceCollectBtnPushedBG"):SetTexUV("mngf_btn05");
			end
		else
			getglobal("ArchiveInfoFrameIntroduceCollectBtn"):Hide();
		end

		local funcBtnUi = getglobal("ArchiveInfoFrameIntroduceMiniworksFuncBtn");
		funcBtnUi:Show();
		UpdateFuncBtnDownloadState(funcBtnUi, CurArchiveMap);

	else
		getglobal("ArchiveInfoFrameIntroduceCollectBtn"):Hide();
		getglobal("ArchiveInfoFrameIntroduceMiniworksFuncBtn"):Hide();
	end

	--Vip
	local uiVipIcon1 = getglobal("ArchiveInfoFrameIntroduceVipIcon1");
	local uiVipIcon2 = getglobal("ArchiveInfoFrameIntroduceVipIcon2");
	local vipDispInfo = UpdateVipIcons(vipinfo, uiVipIcon1, uiVipIcon2);
	getglobal("ArchiveInfoFrameIntroduceName"):SetPoint("left", "ArchiveInfoFrameIntroduceNameTitle", "left", 78+vipDispInfo.nextUiOffsetX, 0);
end

function SetRankTag(bkg, name, rank)
	local mapIsBreakLaw = BreakLawMapControl:VerifyMapID(ArchiveWorldDesc.fromowid);
	if mapIsBreakLaw then
		if rank > 0 then
			bkg:Show();
			name:Show();
			if rank == 1 then
				bkg:SetTexUV("mngf_biaoqian02");
				name:SetText(GetS(3842));
				name:SetTextColor(3, 74, 123);
				name:SetShadowColor(1, 255, 228);
			elseif rank == 2 then
				bkg:SetTexUV("mngf_biaoqian01");
				name:SetText(GetS(3843));
				name:SetTextColor(123, 82, 3);
				name:SetShadowColor(255, 230, 1);
			elseif rank == 3 then
				--[[
				name:SetText(GetS(191));  --推荐
				name:SetTextColor(38, 89, 54);	 --设置颜色
				name:SetShadowColor(255, 230, 1);
				]]
				bkg:Hide();
				name:Hide();
			end
		else
			bkg:Hide();
			name:Hide();
		end
	else
		bkg:Show();
		name:Show();

		bkg:SetTexUV("mngf_biaoqian03");
		name:SetText(GetS(3635));
		name:SetTextColor(255, 233, 85);
		name:SetShadowColor(79, 58, 35);
	end
end

function UpdateShareArchiveInfoComment(reset, hasMore)
	getglobal("ArchiveInfoFrameIntroduce"):Hide();
	getglobal("ArchiveInfoFrameIntroduceBtnName"):SetTextColor(158, 132, 94);
	getglobal("ArchiveInfoFrameIntroduceBtnNormal"):SetTexUV("wdcc_fenye02.png");
	getglobal("ArchiveInfoFrameIntroduceBtnPushedBG"):SetTexUV("wdcc_fenye02.png");
	
	getglobal("ArchiveInfoFrameComment"):Show();
	getglobal("ArchiveInfoFrameCommentBtnName"):SetTextColor(255, 233, 195);
	getglobal("ArchiveInfoFrameCommentBtnNormal"):SetTexUV("wdcc_fenye01.png");
	getglobal("ArchiveInfoFrameCommentBtnPushedBG"):SetTexUV("wdcc_fenye01.png");	

	local num = #(t_CommentList);
	if reset then
		getglobal("OwCommentBox"):resetOffsetPos();
	end
	local height = 0;
	for i=1, Comment_Max_Num do
		local index = i+1;
		local comment = getglobal("Comment"..i);
		if i <= num then
			comment:Show();
			local name 			= getglobal("Comment"..i.."Name");
			local content		= getglobal("Comment"..i.."Content");
			local del			= getglobal("Comment"..i.."Del");
			local time 			= getglobal("Comment"..i.."Time");
			local bar 			= getglobal("Comment"..i.."Bar");
			local head 			= getglobal("Comment"..i.."Head");
			local connoisseur 	= getglobal("Comment"..i.."Connoisseur");

			local commentInfo = t_CommentList[i];--AccountManager:getOwCommentInfo(i);
			
			content:clearHistory();
			content:Clear();

			comment:SetClientUserData(0, commentInfo.uin);
			local text = "#L#cfba940"..commentInfo.nickName.."#n";
			name:SetText(text, 255, 255, 255);
			content:SetText(commentInfo.msg, 235, 227, 216);
			local lines = content:GetTextLines();
			content:SetSize(315, (lines-1)*26+19);
			local h = 92 +(lines-1) * 26;
			comment:SetSize(402, h);
			
			height = height + h;
			--[[ 不允许删除了
			if ArchiveWorldDesc.realowneruin == AccountManager:getUin() then
				del:Show();
				del:SetClientUserData(0, commentInfo.uin);
				del:SetClientUserData(1, i);
			else
				del:Hide();
			end
			]]
			del:Hide();
			local text = os.date("%Y", commentInfo.time).."/"..os.date("%m", commentInfo.time).."/"..os.date("%d", commentInfo.time);
			time:SetText(text);

			bar:SetCurValue(commentInfo.star/5, false);

			head:SetTexture("ui/roleicons/"..commentInfo.headIndex..".png");

			--鉴赏家
			if commentInfo.expert then
				connoisseur:Show();
			else
				connoisseur:Hide();
			end
		else
			comment:Hide();
		end
	end

	if hasMore ~= nil then
		if hasMore then
			getglobal("OwCommentBoxMore"):Show();
		else	
			getglobal("OwCommentBoxMore"):Hide();
		end
	end

	if getglobal("OwCommentBoxMore"):IsShown() then
		height = height + 30;
	else	
		height = height + 8;
	end
	height = math.max(height, 495);	
	getglobal("OwCommentBoxPlane"):SetSize(402, height);
end

function OwCommentBoxMore_OnClick()
	RequestMoreComment();
end

function OwCommentBox_OnMovieFinished()	
	RequestMoreComment();
end

function RequestOwCommentList(owid, rank, uin)

	local  wid_ = "w" .. owid  	--地图ID容错1104011102600
	if  #wid_ >= 10 then

		local url = mapservice.getserver().."/miniw/map/?act=get_map_comment";
		--owid
		url = url.."&fn=w"..owid;
		--ctime
		if CurCommentTime > 0 then
			url = url.."&co_time="..CurCommentTime;
		else
			url = url.."&top=1";   --首次请求加3条神评
			if rank and (rank == 3 or rank == 2) then	--评测图(rank=2)和精选图(rank=3)都拉鉴赏家评测
				url = url.."&expert=1";
				if uin and uin > 0 then
					url = url.."&op_uin="..uin;
				end
			end
		end
		--auth
		url = UrlAddAuth(url);

		--LLTODO:新地图详情页另外处理:
		if getglobal("ArchiveInfoFrame"):IsShown() then
			--老的
			ns_http.func.rpc(url, RespMapCommentList, nil, nil, true);
		elseif getglobal("MiniWorksArchiveInfoFrame"):IsShown() then
			--新加的
			ns_http.func.rpc(url, RespNewMapInfoCommentList, nil, nil, true);
		else
			
		end
	end

	getglobal("LoadLoopFrame"):Show();
end

function RespMapCommentList(t_list)
	if getglobal("LoadLoopFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Hide();
	end

	if type(t_list) ~= 'table' then
		ShowGameTips(GetS(771), 3);
		return;
	end

	local hasMore = false;
	local reset = false;
	if #(t_list) <= 0 and (not t_list.expert or #t_list.expert <= 0) then
		if #(t_CommentList) > 0 then	--没有更多评论
			ShowGameTips(GetS(770), 3);
		else				--没有评论
			ShowGameTips(GetS(769), 3);
		end
		return;
	else
		if #(t_list) >= MiniWorksMap_CommentNumForOnce then
			hasMore = true;
		end

		if #(t_CommentList) == 0 then
			reset = true;
		end
	end


	--鉴赏家评论列表：t_ConnoisseurCommentList
	if t_list.expert and #t_list.expert > 0 then
		local ExpertList = t_list.expert;
		for i=1, #ExpertList do
			if ExpertList[i].nickname ~= nil then
				table.insert(t_CommentList, {
													uin=ExpertList[i].uin, 
													star=ExpertList[i].star,
													msg=unescape(ExpertList[i].msg),
													nickName=unescape(ExpertList[i].nickname), 
													headIndex=ExpertList[i].uin_icon,
													time=ExpertList[i].create_time,
													expert=true, 
												}
							);
			end
		end
	end

	for i=1, #(t_list) do
		if t_list[i].nickname ~= nil then
			table.insert(t_CommentList, {uin=t_list[i].uin, star=t_list[i].star,msg=unescape(t_list[i].msg),
				nickName=unescape(t_list[i].nickname), headIndex=t_list[i].uin_icon,time=t_list[i].create_time});

			if CurCommentTime == 0 or CurCommentTime > t_list[i].create_time then
				CurCommentTime = t_list[i].create_time;
			end
		end
	end

	UpdateShareArchiveInfoComment(reset, hasMore);
end

-- LLTODO:加载更多评论
function RequestMoreComment()
	if  not getglobal("MiniWorksMapCommentBoxMore"):IsShown() and 
	    not getglobal("OwCommentBoxMore"):IsShown() then
		Log("RequestMoreComment: XXX! #t_CommentList " .. #t_CommentList);
		return;
	end

	if  getglobal("LoadLoopFrame"):IsShown() then
		Log("LoadLoopFrame IsShown");
		return;
	end

	local owid = 0;
	if ArchiveWorldDesc.realowneruin == ArchiveWorldDesc.owneruin then
		owid = ArchiveWorldDesc.worldid;
	else
		owid = ArchiveWorldDesc.fromowid;
	end

	Log("LoadLoopFrame1");
	
	RequestOwCommentList(owid);
end

function ArchiveInfoFrameComment_OnHide()
	if getglobal("LoadLoopFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Hide();
	end
end

function ArchiveInfoFrame_OnClick()
	getglobal("ArchiveInfoFrame"):Hide();
end

--分享存档信息的头像
function ArchiveInfoFrameHeadBtn_OnClick()
	if AccountManager:getUin() ~= 1 and AccountManager:getUin() == ArchiveWorldDesc.realowneruin then
		return;
	end
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end

	--跳到工坊作者页面
	--LLTODO:以前是调到工坊的搜索页面, 现在调到个人中心, 即改为和点击链接名一样.
	--MiniWorksFrame_ShowSearchUinUI(ArchiveWorldDesc.realowneruin);
	ArchiveInfoFrameIntroduceLinkName_OnClick();
	
--[[--不在工坊中，查看玩家信息
	if not BuddyManager:requestBuddyWatch(ArchiveWorldDesc.realowneruin) then
		--观察失败		
	else
		getglobal("ArchiveInfoFrame"):Hide();
		SearchWatchUin = ArchiveWorldDesc.realowneruin;
		local LoadLoopFrame = getglobal("LoadLoopFrame")
		if getglobal("LobbyFrameArchiveFrame"):IsShown() then
			LoadLoopFrame:Show();
		end
	end
]]--
end

--查看玩家
function ArchiveInfoFrameIntroduceLinkName_OnClick()
	if arg1 ~= 'LeftButton' then
		if BuddyManager:requestBuddyWatch(ArchiveWorldDesc.realowneruin) then
			SearchWatchUin = ArchiveWorldDesc.realowneruin;
			getglobal("ArchiveInfoFrame"):Hide();
		end

	end
end

--LLTODO:新地图详情页查看玩家
function NewArchiveInfoFrameIntroduceLinkName_OnClick()
	if arg1 ~= 'LeftButton' then
		--LLTODO:ArchiveWorldDesc.realowneruin这个新界面和旧界面都用, 会导致交错的问题.MiniWorksMapShare_CurrentUserUin
		-- if BuddyManager:requestBuddyWatch(MiniWorksMapShare_CurrentUserUin) then
		-- 	SearchWatchUin = ArchiveWorldDesc.realowneruin;
		-- end

		--从个人中心退回来的时候会重新加载地图详情页，所以这里不用使用全局变量
		if BuddyManager:requestBuddyWatch(ArchiveWorldDesc.realowneruin) then
			SearchWatchUin = ArchiveWorldDesc.realowneruin;
		end
		----getglobal("MiniWorksArchiveInfoFrame"):Hide();
		
	end
end

--------------------------------------ShareArchiveInfoFrame---------------------------------
local ShareArchiveDescTex = ""
local ShareArchiveType = 0;

--UserData0 存档的Index
--UserData1 1分享存档 2更新分享

function ShareArchiveInfoFrame_OnLoad()
	for i=1, 8 do
		local icon = getglobal("ShareArchiveInfoFrameTypeFrameBtn"..i.."Icon");
		local name = getglobal("ShareArchiveInfoFrameTypeFrameBtn"..i.."Name");
		local gameLabel = getglobal("ShareArchiveInfoFrameTypeFrameBtn"..i):GetClientID();
		SetRoomTag(icon, name, gameLabel);
	end
end

function ShareArchiveInfoFrame_OnShow()
	SetArchiveDealMsg(false);

	local archiveIndex = getglobal("ShareArchiveInfoFrame"):GetClientUserData(0);
	local archiveData = GetOneArchiveData(archiveIndex);
	local worldDesc = archiveData.info;
	if worldDesc == nil then
		getglobal("ShareArchiveInfoFrame"):Hide();
		return;
	end

	getglobal("ShareArchiveInfoFrameMapNameEdit"):SetText(worldDesc.worldname);
	
	ShareArchiveType = GetLabel2Owtype(worldDesc.worldtype);
	SetShareArchiveTypeState(ShareArchiveType);

	ShareArchiveDescTex = "";

	local shareBtnName = GetS(3042);
	if getglobal("ShareArchiveInfoFrame"):GetClientUserData(1) == 2 then
		shareBtnName = GetS(173);
	end
	getglobal("ShareArchiveInfoFrameShareBtnText"):SetText(shareBtnName);

	getglobal("ShareArchiveInfoFrameMapDescEdit"):Clear();
	if string_trim(worldDesc.memo)=="" then
		getglobal("ShareArchiveInfoFrameMapDescGuide"):Show();
	else
		getglobal("ShareArchiveInfoFrameMapDescGuide"):Hide();
		getglobal("ShareArchiveInfoFrameMapDescEdit"):SetText(worldDesc.memo);
	end

	--此地图之前分享时选择的选项
	local k = tostring(worldDesc.worldid);
	local data = getkv(k, "sharemap_option");
	local t_data = nil;
	if data then
		t_data = JSON:decode(data);
	end

	--默认不投稿
	getglobal("ShareArchiveInfoFrameNoContributeBtnChecked"):Show();
	getglobal("ShareArchiveInfoFrameContributeActivityBtnChecked"):Hide();
	
	FetchActivityInfo();
	if mapservice.curActivityId~=nil then
		getglobal("ShareArchiveInfoFrameContributeActivityBtn"):Show();
		getglobal("ShareArchiveInfoFrameContributeActivityBtnName"):SetText(mapservice.curActivityName);
		if t_data and t_data.activityid > 0 then	--投稿
			getglobal("ShareArchiveInfoFrameNoContributeBtnChecked"):Hide();
			getglobal("ShareArchiveInfoFrameContributeActivityBtnChecked"):Show();
		end
	else
		getglobal("ShareArchiveInfoFrameContributeActivityBtn"):Hide();
	end

	getglobal("ShareArchiveInfoFrameAgreementContent"):SetText(GetS(4075), 109, 109, 109);

	--分享类型
	local open = 3;
	if t_data and t_data.open then
		open = t_data.open;
	end

	if open == 1 then
		SetShareArchivePrivacy("ShareArchiveInfoFrameContributeBtn");
	elseif open == 2 then
		SetShareArchivePrivacy("ShareArchiveInfoFrameOnlyUploadBtn");
		getglobal("ShareArchiveInfoFrameSelfTickIcon"):Show();
	elseif open == 3 then
		SetShareArchivePrivacy("ShareArchiveInfoFrameOnlyUploadBtn");
		getglobal("ShareArchiveInfoFrameSelfTickIcon"):Hide();
	end
	
	if worldDesc.worldtype ~= 9 then
		getglobal("ShareArchiveInfoFrameAllowRecord"):Show();
		getglobal("ShareArchiveInfoFrameAllowRecordTickIcon"):Hide();
		getglobal("ShareArchiveInfoFrameTypeFrameBtn8"):Hide();
		for i=1, 7 do
			getglobal("ShareArchiveInfoFrameTypeFrameBtn"..i):Show();
		end
	else
		getglobal("ShareArchiveInfoFrameTypeFrameBtn8"):Show();
		getglobal("ShareArchiveInfoFrameAllowRecord"):Hide();
		for i=1, 7 do
			getglobal("ShareArchiveInfoFrameTypeFrameBtn"..i):Hide();
		end
	end
end

function ShareArchiveInfoFrameNoContributeBtn_OnClick()
	getglobal("ShareArchiveInfoFrameNoContributeBtnChecked"):Show();
	getglobal("ShareArchiveInfoFrameContributeActivityBtnChecked"):Hide();
end

function ShareArchiveInfoFrameContributeActivityBtn_OnClick()
	getglobal("ShareArchiveInfoFrameNoContributeBtnChecked"):Hide();
	getglobal("ShareArchiveInfoFrameContributeActivityBtnChecked"):Show();
end

function ShareArchiveInfoFrameAgreementContent_OnClick()
	getglobal("AgreementFrame"):Show();
end

function ShareArchiveInfoFrameAgreementTick_OnClick()
	if getglobal("ShareArchiveInfoFrameAgreementTickIcon"):IsShown() then
		getglobal("ShareArchiveInfoFrameAgreementTickIcon"):Hide();
	else
		getglobal("ShareArchiveInfoFrameAgreementTickIcon"):Show();
	end
end

function ShareArchiveInfoFrameAllowRecordTick_OnClick()
	if getglobal("ShareArchiveInfoFrameAllowRecordTickIcon"):IsShown() then
		getglobal("ShareArchiveInfoFrameAllowRecordTickIcon"):Hide();
	else
		getglobal("ShareArchiveInfoFrameAllowRecordTickIcon"):Show();
	end
end

function ShareArchiveInfoFrame_OnHide()
	SetArchiveDealMsg(true);
	getglobal("ShareArchiveInfoFrame"):SetClientUserData(0, 0);
	getglobal("ShareArchiveInfoFrameMapDesc"):Clear();
end

function SetShareArchivePrivacy(btnName)
	local t_ShareArchivePrivacy= {"ShareArchiveInfoFrameContributeBtn", "ShareArchiveInfoFrameOnlyUploadBtn"}

	for i=1, #(t_ShareArchivePrivacy) do
		local checked = getglobal(t_ShareArchivePrivacy[i].."Checked");
		local name = getglobal(t_ShareArchivePrivacy[i].."Name");
		name:SetTextColor(255, 255, 255);
		checked:Hide();
	end
	local checked = getglobal(btnName.."Checked");
	local name = getglobal(btnName.."Name");
	checked:Show();
	name:SetTextColor(255, 255, 0);

	if btnName == "ShareArchiveInfoFrameOnlyUploadBtn" then
		getglobal("ShareArchiveInfoFrameSelfTick"):Show();
		if getglobal("ShareArchiveInfoFrameSelfTickIcon"):IsShown() then
			getglobal("ShareArchiveInfoFrameOnlyUploadDesc"):SetText(GetS(1284));
		else
			getglobal("ShareArchiveInfoFrameOnlyUploadDesc"):SetText(GetS(1283));
		end
	else
		getglobal("ShareArchiveInfoFrameSelfTick"):Hide();
		getglobal("ShareArchiveInfoFrameOnlyUploadDesc"):SetText(GetS(1337));
	end


end

function ShareArchiveInfoFrameMapNameEdit_OnFocusLost()
	local text = ReplaceFilterString(getglobal("ShareArchiveInfoFrameMapNameEdit"):GetText());
	getglobal("ShareArchiveInfoFrameMapNameEdit"):SetText(text);


end

function ShareArchiveInfoFrameMapNameEdit_OnEnterPressed()
	UIFrameMgr:setCurEditBox(nil);
end

function ShareArchiveInfoFrameMapNameEdit_OnTabPressed()
	SetCurEditBox("ShareArchiveInfoFrameMapDescEdit");
end

function ShareArchiveInfoFrameMapDescEdit_OnFocusLost()
	local text = ReplaceFilterString(this:GetText());
	this:SetText(text);
	if text == "" then
	else
		getglobal("ShareArchiveInfoFrameMapDescEdit"):SetText(text);
	end
end

function ShareArchiveInfoFrameMapDescEdit_OnEnterPressed()
	UIFrameMgr:setCurEditBox(nil);
end

function ShareArchiveInfoFrameMapDescEdit_OnTabPressed()
	SetCurEditBox("ShareArchiveInfoFrameMapNameEdit");
end

function ShareArchiveInfoFrameMapDescEdit_OnFocusGained()
--	getglobal("ShareArchiveInfoFrameMapDescEdit"):SetText(ShareArchiveDescTex);
	getglobal("ShareArchiveInfoFrameMapDescGuide"):Hide();
--	getglobal("ShareArchiveInfoFrameMapDesc"):Clear();
end

--存档投稿
function ShareArchiveInfoFrameContributeBtn_OnClick()
	SetShareArchivePrivacy(this:GetName());
end

--存档仅上传
function ShareArchiveInfoFrameOnlyUploadBtn_OnClick()
	SetShareArchivePrivacy(this:GetName());
end

--存档仅自己可见
function ShareArchiveInfoFrameSelfTick_OnClick()
	if getglobal("ShareArchiveInfoFrameSelfTickIcon"):IsShown() then
		getglobal("ShareArchiveInfoFrameSelfTickIcon"):Hide();
		getglobal("ShareArchiveInfoFrameOnlyUploadDesc"):SetText(GetS(1283));
	else
		getglobal("ShareArchiveInfoFrameSelfTickIcon"):Show();
		getglobal("ShareArchiveInfoFrameOnlyUploadDesc"):SetText(GetS(1284));
	end
end

function SetShareArchiveTypeState(gameLabel)
	ShareArchiveType = gameLabel;
	if ShareArchiveType == 9 then
		getglobal("ShareArchiveInfoFrameTypeFrameBtn8"):Show();
		getglobal("ShareArchiveInfoFrameTypeFrameBtn8Check"):Show();
	else
		getglobal("ShareArchiveInfoFrameTypeFrameBtn8"):Hide();
		for i=1, 7 do
			local check 	= getglobal("ShareArchiveInfoFrameTypeFrameBtn"..i.."Check");
			local clientId 	= getglobal("ShareArchiveInfoFrameTypeFrameBtn"..i):GetClientID();
			if gameLabel == clientId then
				check:Show();
			else
				check:Hide();
			end
		end
	end
end

--分享地图
function ShareArchiveInfoFrameShareBtn_OnClick()
	if not CanUseNet() then
		return;
	end

	local hasAgreed = getglobal("ShareArchiveInfoFrameAgreementTickIcon"):IsShown();
	if not hasAgreed then
		ShowGameTips(GetS(4523),3);
		return;
	end		

	if getglobal("ShareArchiveInfoFrameMapNameEdit"):GetText() == "" then
		ShowGameTips(GetS(181),3);
		return;
	end
	local MessageBoxFrame = getglobal("MessageBoxFrame");

	local archiveIndex = getglobal("ShareArchiveInfoFrame"):GetClientUserData(0);
	if archiveIndex > AccountManager:getMyWorldList():getNumWorld() then return end

	local netState = ClientMgr:getNetworkState();
	if netState == 0 then
		ShowGameTips(GetS(18), 3);
	elseif netState == 2 then		
		if archiveIndex > 0 then
			MessageBox(2, GetS(21));
			MessageBoxFrame:SetClientUserData(0, archiveIndex);
			MessageBoxFrame:SetClientString( "网络提示" );
		end
	else
		IsNeedReset = false;

		--分享二次确认
		MessageBox(28, GetS(3639), function(btn)
			if btn == 'left' then 	--确认
				ShareMap(archiveIndex, getglobal("ShareArchiveInfoFrame"):GetClientUserData(0));
			elseif btn == 'right' then 	--取消
				
			end
		end)
	end
end

--分享 type 1分享 2更新分享 
function ShareMap(clientId, type)
	local archiveData = GetOneArchiveData(clientId);
	local worldInfo = archiveData.info;
	local worldName = getglobal("ShareArchiveInfoFrameMapNameEdit"):GetText();

	local verifyId = worldInfo.fromowid;

	if not verifyId or verifyId == 0 then
		verifyId = worldInfo.worldid;
	end

	local mapIsBreakLaw = BreakLawMapControl:VerifyMapID(verifyId)
	if not mapIsBreakLaw then
		ShowGameTips(GetS(3634), 3);
		return;
	end

	--open  1=公开投稿 2=不可见 3=仅搜索可见
	local open = 1;
	if getglobal("ShareArchiveInfoFrameOnlyUploadBtnChecked"):IsShown() then
		open = 2;
		if not getglobal("ShareArchiveInfoFrameSelfTickIcon"):IsShown() then
			open = 3;
		end
	end			

	local text = getglobal("ShareArchiveInfoFrameMapDescEdit"):GetText();

	local activity = -1;
	if mapservice.curActivityId~=nil and getglobal("ShareArchiveInfoFrameContributeActivityBtnChecked"):IsShown() then
		activity = mapservice.curActivityId;
	end
	
	local canrecord = 0;
	if getglobal("ShareArchiveInfoFrameAllowRecordTickIcon"):IsShown() then
		canrecord = 1;
	end

	if UploadMap(worldInfo.worldid, open, ShareArchiveType, worldName, text, activity, canrecord) then
		IsNeedReset = false;
		ShareingMapIndex = clientId;
		
		if ShareArchiveType == 9 then
			statisticsGameEvent(40003, "%lld", worldInfo.worldid);  --录像上传埋点
		end

		if type == 1 then
			ClientMgr:statisticsGameEvent("ShareWorld");
		elseif type == 2 then
			ClientMgr:statisticsGameEvent("UpdateShareWorld");
		end

		--把分享选择的选项记录下来
		local k = tostring(worldInfo.worldid);
		local v = JSON:encode {open=open, activityid=activity};
		setkv(k, v, "sharemap_option");

	end

	getglobal("ShareArchiveInfoFrame"):Hide();	
end

function ShareArchiveInfoFrameCloseBtn_OnClick()
	getglobal("ShareArchiveInfoFrame"):Hide();
end

--------------------------------------------- 存档备份 begin ---------------------------------------------

local WorldBackupFrame_CurOwid = nil;
local WorldBackupFrame_MaxSlots = 4;

function ShowWorldBackupFrame(owid)
	WorldBackupFrame_CurOwid = owid;
	getglobal("WorldBackupFrame"):Show();
	AccountManager:setNoviceGuideState("guidebackup", true);
	UpdateArchiveBackupGuideAll();
end

function OnlineWorldBackup(owid)
	WorldBackupFrame_CurOwid = owid;
	CSOWorld:loadWorldBackupInfos(WorldBackupFrame_CurOwid);
	for i=1,CSOWorld:getWorldBackupInfoNum() do
		local info = CSOWorld:getWorldBackupInfo(i-1);
		if info.isOnlineBackup then
			CSOWorld:deleteWorldBackup(info);
		end
	end	

	WorldBackupMsgBox_Mode = 3;
	WorldBackupMsgBox_CurBackupInfo = nil;
	WorldBackupMsgBox_CurOwid = owid;

	if CSOWorld:createWorldBackup(WorldBackupMsgBox_CurOwid, GetS(3732),true) then
		ShowGameTips(GetS(4016), 3);
	else
		ShowGameTips(GetS(4017), 3);
	end
	SingleUpdateOnlineBackup();
	OnlineBackupUpdateWorld(WorldBackupMsgBox_CurOwid);
	AccountManager:setNoviceGuideState("guidebackup", true);
	UpdateArchiveBackupGuideAll();
end

function WorldBackupFrame_OnLoad()

end

function WorldBackupFrame_OnHide()
	--[[

	if getglobal("CreateRoomFrame"):IsShown() then
		Log("OpenRoom4");
		OpenRoom();
	end

	--]]

end

function WorldBackupFrame_OnShow()
	Log("WorldBackupFrame_OnShow");
	getglobal("WorldBackupFrameBackupBtn"):Show();
	getglobal("WorldBackupFrameOrdinaryBackupBtn"):Checked();
	getglobal("WorldBackupFrameOrdinaryBackupBtnName"):SetTextColor(98, 65, 48);
	getglobal("WorldBackupFrameOrdinaryBackupBtn"):Disable();
	getglobal("WorldBackupFrameOnlineBackupBtnName"):SetTextColor(205, 174, 129);
	getglobal("WorldBackupFrameOnlineBackupBtn"):DisChecked();
	getglobal("WorldBackupFrameOnlineBackupBtn"):Enable();
	getglobal("ArchiveInfoFrame"):Hide();
	UpdateBackupSlots();
	--[[
	if getglobal("ArchiveInfoFrame"):IsShown() then
		getglobal("WorldBackupFrameOrdinaryBackupBtn"):Checked();
		getglobal("WorldBackupFrameOrdinaryBackupBtnName"):SetTextColor(98, 65, 48);
		getglobal("WorldBackupFrameOrdinaryBackupBtn"):Disable();
		getglobal("WorldBackupFrameOnlineBackupBtnName"):SetTextColor(205, 174, 129);
		getglobal("WorldBackupFrameOnlineBackupBtn"):DisChecked();
		getglobal("WorldBackupFrameOnlineBackupBtn"):Enable();
		getglobal("ArchiveInfoFrame"):Hide();
		UpdateBackupSlots();
	else
		if getglobal("CreateRoomFrame"):IsShown() then
			getglobal("WorldBackupFrameBackupBtn"):Show();
		else
			getglobal("WorldBackupFrameBackupBtn"):Hide();
		end
		getglobal("WorldBackupFrameOnlineBackupBtn"):Checked();
		getglobal("WorldBackupFrameOnlineBackupBtnName"):SetTextColor(98, 65, 48);
		getglobal("WorldBackupFrameOnlineBackupBtn"):Disable();
		getglobal("WorldBackupFrameOrdinaryBackupBtnName"):SetTextColor(205, 174, 129);
		getglobal("WorldBackupFrameOrdinaryBackupBtn"):DisChecked();
		getglobal("WorldBackupFrameOrdinaryBackupBtn"):Enable();
		UpdateOnlineBackupSlots();
	end
	--]]
end

function WorldBackupFrameCloseBtn_OnClick()
	getglobal("WorldBackupFrame"):Hide();
end

function WorldBackupFrameOrdinaryBackupBtn_OnClick()
	if getglobal("LobbyFrameArchiveFrame"):IsShown() then
		getglobal("WorldBackupFrameBackupBtn"):Show();
	end
	getglobal("WorldBackupFrameNoticeBody"):SetText(GetS(4005));
	getglobal("WorldBackupFrameOrdinaryBackupBtnName"):SetTextColor(98, 65, 48);
	getglobal("WorldBackupFrameOrdinaryBackupBtn"):Disable();

	getglobal("WorldBackupFrameOnlineBackupBtn"):Enable();
	getglobal("WorldBackupFrameOnlineBackupBtnName"):SetTextColor(205, 174, 129);
	getglobal("WorldBackupFrameOnlineBackupBtn"):DisChecked();
	UpdateBackupSlots();
end

function WorldBackupFrameOnlineBackupBtn_OnClick()
	if getglobal("LobbyFrameArchiveFrame"):IsShown() then
		getglobal("WorldBackupFrameBackupBtn"):Hide();
	end
	getglobal("WorldBackupFrameNoticeBody"):SetText(GetS(4036));
	getglobal("WorldBackupFrameOnlineBackupBtnName"):SetTextColor(98, 65, 48);
	getglobal("WorldBackupFrameOnlineBackupBtn"):Disable();
	getglobal("WorldBackupFrameOrdinaryBackupBtn"):Enable();
	getglobal("WorldBackupFrameOrdinaryBackupBtnName"):SetTextColor(205, 174, 129);
	getglobal("WorldBackupFrameOrdinaryBackupBtn"):DisChecked();
	UpdateOnlineBackupSlots();
end


function WorldBackupFrameBackupBtn_OnClick()
	--[[
	if getglobal("WorldBackupFrameOrdinaryBackupBtn"):IsChecked() then
		if CSOWorld:getWorldOrdinaryBackupInfoNum() >= 3 then
			ShowGameTips(GetS(4020), 5);
			return;
		end
	else
		CSOWorld:loadWorldBackupInfos(WorldBackupFrame_CurOwid);
		for i=1,CSOWorld:getWorldBackupInfoNum() do
			local info = CSOWorld:getWorldBackupInfo(i-1);
			if info.isOnlineBackup then
				CSOWorld:deleteWorldBackup(info);
			end
		end	
	end
	--]]

	if CSOWorld:getWorldOrdinaryBackupInfoNum() >= 3 then
			ShowGameTips(GetS(4020), 5);
			return;
	end
	Log("ShowBackupConfirm")
	ShowBackupConfirm(WorldBackupFrame_CurOwid);
end

function BackupSlotTemplateDeleteBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	if index == 4 then				--联机备份
		for i=1,CSOWorld:getWorldBackupInfoNum() do
			local info = CSOWorld:getWorldBackupInfo(i-1);
			if info.isOnlineBackup then
				ShowBackupDeleteConfirm(info);
			end
		end
	else
		local ordinaryBackupIndex = 0;
		for i=1,CSOWorld:getWorldBackupInfoNum() do
			local info = CSOWorld:getWorldBackupInfo(i-1);
			if not info.isOnlineBackup then
				ordinaryBackupIndex = ordinaryBackupIndex + 1;
			end
			if index == ordinaryBackupIndex then
				ShowBackupDeleteConfirm(info);
				break;
			end
		end
	end
end


function BackupSlotTemplateRestoreBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	if index == 4 then				--联机备份
		for i=1,CSOWorld:getWorldBackupInfoNum() do
			local info = CSOWorld:getWorldBackupInfo(i-1);
			if info.isOnlineBackup then
				ShowBackupRestoreConfirm(info);
			end
		end
	else
		local ordinaryBackupIndex = 0;
		for i=1,CSOWorld:getWorldBackupInfoNum() do
			local info = CSOWorld:getWorldBackupInfo(i-1);
			if not info.isOnlineBackup then
				ordinaryBackupIndex = ordinaryBackupIndex + 1;
			end
			if index == ordinaryBackupIndex then
				ShowBackupRestoreConfirm(info);
				break;
			end
		end
	end
end

function UpdateBackupSlots()
	CSOWorld:loadWorldBackupInfos(WorldBackupFrame_CurOwid);

	--[[
	for i = 1, WorldBackupFrame_MaxSlots do
		local slotui = getglobal("WorldBackupFrameSlot"..i);
		if i - 1 < CSOWorld:getWorldBackupInfoNum() then
			local info = CSOWorld:getWorldBackupInfo(i - 1);
			if info.isOnlineBackup then
				getglobal("WorldBackupFrameSlot4"):Hide();
			else
				UpdateSingleBackupSlot(slotui, info);
				slotui:Show();
			end
		else
			UpdateSingleBackupSlot(slotui, nil);
			slotui:Hide();
		end
	end
	--]]
	local index = 1;
	for i = 1, WorldBackupFrame_MaxSlots do
		local slotui = getglobal("WorldBackupFrameSlot" .. index);
		if i - 1 < CSOWorld:getWorldBackupInfoNum() then
			local info = CSOWorld:getWorldBackupInfo(i-1);
			if info.isOnlineBackup then
				local slotui4 = getglobal("WorldBackupFrameSlot4");
				UpdateSingleBackupSlot(slotui4, nil);
				slotui4:Hide();
			else
				UpdateSingleBackupSlot(slotui, info);
				slotui:Show();
				index = index + 1;
			end
		else
			UpdateSingleBackupSlot(slotui, nil);
			slotui:Hide();
			index = index + 1;
		end
	end

	if CSOWorld:getWorldBackupInfoNum() == 0 then
		getglobal("WorldBackupFrameDecorate"):Show();
	else
		getglobal("WorldBackupFrameDecorate"):Hide();
	end
end

function UpdateOnlineBackupSlots()
	CSOWorld:loadWorldBackupInfos(WorldBackupFrame_CurOwid);
	local index = 1;
	for i = 1, WorldBackupFrame_MaxSlots do
		local slotui = getglobal("WorldBackupFrameSlot" .. index);
		if i-1 < CSOWorld:getWorldBackupInfoNum() then
			local info = CSOWorld:getWorldBackupInfo(i-1);
			if info.isOnlineBackup then
				local slotui4 = getglobal("WorldBackupFrameSlot4");
				UpdateSingleBackupSlot(slotui4, info);
				slotui4:Show();
			else
				UpdateSingleBackupSlot(slotui, nil);
				slotui:Hide();
				index = index + 1;
			end
		else
			UpdateSingleBackupSlot(slotui, nil);
			slotui:Hide();
			index = index + 1;
		end
	end

	if CSOWorld:getWorldBackupInfoNum() == 0 then
		getglobal("WorldBackupFrameDecorate"):Show();
	else
		getglobal("WorldBackupFrameDecorate"):Hide();
	end
end

function SingleUpdateOnlineBackup()
	CSOWorld:loadWorldBackupInfos(WorldBackupFrame_CurOwid);
	local index = 1;
	for i = 1, WorldBackupFrame_MaxSlots do
		local slotui = getglobal("WorldBackupFrameSlot" .. index);
		if i-1 < CSOWorld:getWorldBackupInfoNum() then
			local info = CSOWorld:getWorldBackupInfo(i-1);
			if info.isOnlineBackup then
				local slotui4 = getglobal("WorldBackupFrameSlot4");
				UpdateSingleBackupSlot(slotui4, info);
				slotui4:Hide();
			else
				UpdateSingleBackupSlot(slotui, nil);
				slotui:Hide();
				index = index + 1;
			end
		else
			UpdateSingleBackupSlot(slotui, nil);
			slotui:Hide();
			index = index + 1;
		end
	end

	if CSOWorld:getWorldBackupInfoNum() == 0 then
		getglobal("WorldBackupFrameDecorate"):Show();
	else
		getglobal("WorldBackupFrameDecorate"):Hide();
	end
end


function UpdateSingleBackupSlot(slotui, info)
	local slotuiname = slotui:GetName();
	Log("SlotuiName=" .. slotui:GetName());

	if info then
		
		getglobal(slotuiname.."Name"):SetText(info.name);

		local time = os.date("*t", info.time);
		local timestr = string.format("%d-%d-%d %02d:%02d:%02d", time.year, time.month, time.day, time.hour, time.min, time.sec);
		getglobal(slotuiname.."Time"):SetText(timestr);

		local sizestr = string.format("%0.2f", info.size/1048576).."M"; --X.XXM
		getglobal(slotuiname.."Size"):SetText(sizestr);

		getglobal(slotuiname.."CltVer"):SetText(ClientMgr:clientVersionToStr(info.clientVer));

		getglobal(slotuiname.."Pic"):SetTexture(info.thumb_path);

	else
		getglobal(slotuiname.."Pic"):SetTexture("");

	end
end

local WorldBackupMsgBox_Mode = nil;
local WorldBackupMsgBox_CurBackupInfo = nil;
local WorldBackupMsgBox_CurOwid = nil;

function ShowBackupRestoreConfirm(info)
	WorldBackupMsgBox_Mode = 1;
	WorldBackupMsgBox_CurBackupInfo = info;
	WorldBackupMsgBox_CurOwid = info.owid;
	getglobal("WorldBackupMsgBoxNotice1"):Show();
	getglobal("WorldBackupMsgBoxNotice1"):SetText(GetS(4009, info.name));
	getglobal("WorldBackupMsgBoxNotice2"):Show();
	getglobal("WorldBackupMsgBoxNotice2"):SetText(GetS(4010));
	getglobal("WorldBackupMsgBoxNotice3"):Show();
	getglobal("WorldBackupMsgBoxNotice3"):SetText(GetS(4011));
	getglobal("WorldBackupMsgBoxTitle"):SetText(GetS(4008));
	getglobal("WorldBackupMsgBoxEdit1"):Hide();
	getglobal("WorldBackupMsgBoxEditBkg"):Hide();
	getglobal("WorldBackupMsgBoxThumb"):Hide();
	getglobal("WorldBackupMsgBoxOkBtnLeft"):Show();
	getglobal("WorldBackupMsgBoxCancelBtnRight"):Show();
	getglobal("WorldBackupMsgBoxOkBtnRight"):Hide();
	getglobal("WorldBackupMsgBoxCancelBtnLeft"):Hide();
	getglobal("WorldBackupMsgBox"):Show();
end

function ShowBackupDeleteConfirm(info)
	WorldBackupMsgBox_Mode = 2;
	WorldBackupMsgBox_CurBackupInfo = info;
	WorldBackupMsgBox_CurOwid = info.owid;
	getglobal("WorldBackupMsgBoxNotice1"):Show();
	getglobal("WorldBackupMsgBoxNotice1"):SetText(GetS(4014));
	getglobal("WorldBackupMsgBoxNotice2"):Hide();
	getglobal("WorldBackupMsgBoxNotice3"):Show();
	getglobal("WorldBackupMsgBoxNotice3"):SetText(GetS(4015));
	getglobal("WorldBackupMsgBoxTitle"):SetText(GetS(4022));
	getglobal("WorldBackupMsgBoxEdit1"):Hide();
	getglobal("WorldBackupMsgBoxEditBkg"):Hide();
	getglobal("WorldBackupMsgBoxThumb"):Hide();
	getglobal("WorldBackupMsgBoxOkBtnLeft"):Show();
	getglobal("WorldBackupMsgBoxCancelBtnRight"):Show();
	getglobal("WorldBackupMsgBoxOkBtnRight"):Hide();
	getglobal("WorldBackupMsgBoxCancelBtnLeft"):Hide();
	getglobal("WorldBackupMsgBox"):Show();
end

function ShowBackupConfirm(owid)
	WorldBackupMsgBox_Mode = 3;
	WorldBackupMsgBox_CurBackupInfo = nil;
	WorldBackupMsgBox_CurOwid = owid;
	getglobal("WorldBackupMsgBoxNotice1"):Hide();
	getglobal("WorldBackupMsgBoxNotice2"):Hide();
	getglobal("WorldBackupMsgBoxNotice3"):Hide();
	getglobal("WorldBackupMsgBoxEdit1"):Show();
	getglobal("WorldBackupMsgBoxEditBkg"):Show();
	getglobal("WorldBackupMsgBoxThumb"):Show();
	getglobal("WorldBackupMsgBoxOkBtnLeft"):Hide();
	getglobal("WorldBackupMsgBoxCancelBtnRight"):Hide();
	getglobal("WorldBackupMsgBoxOkBtnRight"):Show();
	getglobal("WorldBackupMsgBoxCancelBtnLeft"):Show();
	getglobal("WorldBackupMsgBoxTitle"):SetText(GetS(4023));

	if getglobal("WorldBackupFrameOrdinaryBackupBtn"):IsChecked() then
		getglobal("WorldBackupMsgBoxEdit1"):SetText(GetS(3731));
	else
		getglobal("WorldBackupMsgBoxEdit1"):SetText(GetS(3732));
	end
	getglobal("WorldBackupMsgBox"):Show();

	local huires = Snapshot:getSnapshotTexture(owid);
	getglobal("WorldBackupMsgBoxThumb"):SetTextureHuires(huires);
end

function WorldBackupFrameMsgBox_OnHide()
	WorldBackupMsgBox_Mode = nil;
	WorldBackupMsgBox_CurBackupInfo = nil;
end

function WorldBackupMsgBoxOkBtn_OnClick()
	if WorldBackupMsgBox_Mode == 1 then
		if CSOWorld:resotreWorldBackup(WorldBackupMsgBox_CurBackupInfo) then			
			ShowGameTips(GetS(4018), 3);
		else
			ShowGameTips(GetS(4019), 3);
		end

	elseif WorldBackupMsgBox_Mode == 2 then
		CSOWorld:deleteWorldBackup(WorldBackupMsgBox_CurBackupInfo);
		if getglobal("WorldBackupFrameOrdinaryBackupBtn"):IsChecked() then	
			UpdateBackupSlots();
			UpdateWorld(WorldBackupMsgBox_CurOwid);
		else
			UpdateOnlineBackupSlots();
			getglobal("WorldBackupFrameSlot4"):Hide();
			OnlineBackupUpdateWorld(WorldBackupMsgBox_CurOwid);
		end

	elseif WorldBackupMsgBox_Mode == 3 then
		local name = getglobal("WorldBackupMsgBoxEdit1"):GetText();
		if CheckFilterString(name) then return end

		if getglobal("WorldBackupFrameOrdinaryBackupBtn"):IsChecked() then
			if CSOWorld:createWorldBackup(WorldBackupMsgBox_CurOwid, name) then
				ShowGameTips(GetS(4016), 3);
			else
				ShowGameTips(GetS(4017), 3);
			end
			UpdateBackupSlots();
			UpdateWorld(WorldBackupMsgBox_CurOwid);
		else
			if CSOWorld:createWorldBackup(WorldBackupMsgBox_CurOwid, name,true) then
				ShowGameTips(GetS(4016), 3);
			else
				ShowGameTips(GetS(4017), 3);
			end
			UpdateOnlineBackupSlots();
			OnlineBackupUpdateWorld(WorldBackupMsgBox_CurOwid);
		end

		--备份统计
		Log("---------Backup Statistics-----------------");
		local t_ArchiveData = GetArchiveData();

		for i=1,#(t_ArchiveData) do
			local worldInfo = t_ArchiveData[i].info;
			if  worldInfo.worldid == WorldBackupMsgBox_CurOwid then

				ns_LongTimeShareMap.set_backup_time( worldInfo )  		--是否备份了自己的地图 设置分享提醒

				Log("worldInfo.worldid:" .. worldInfo.worldid .. "   " .. "WorldBackupMsgBox_CurOwid:" .. WorldBackupMsgBox_CurOwid .. "  worldInfo.worldtype:" .. worldInfo.worldtype);
				statisticsGameEvent(8005,"%d",worldInfo.worldtype);		
			end
		end
	end
	getglobal("WorldBackupMsgBox"):Hide();
end

function WorldBackupMsgBoxEdit1_OnEnterPressed()
	WorldBackupMsgBoxOkBtn_OnClick();
end

function WorldBackupMsgBoxCancelBtn_OnClick()
	getglobal("WorldBackupMsgBox"):Hide();
end

--------------------------------------------- 存档备份 end ---------------------------------------------

---------------------------------------------LLTODO:新地图详情页begin----------------------------------------
local t_CommentFuncData = {
	authUin = 0;
	commentObj = nil;
	nickName = "";
}

--LLTODO:显示工坊地图详情, 被调函数:WorksArchive_OnClick()
function ShowMiniWorksMapDetail(map, options, connoisseur_uin)
	Log("ShowMiniWorksMapDetail:");
	if map then
		Log("Detail: 111");
		options = options or {};
		local wdesc = CreateWorldDescFromMap(map);
		PrintMapInfo(map);
		ArchiveWorldDesc = wdesc;
		CurArchiveMap = map;
		CurArchiveMapOptions = options;
		CurArchiveConnoisseurUin = connoisseur_uin;

		getglobal("MiniWorksArchiveInfoFrame"):Show();

		--保存当前地图
		MiniWorksMapShare_CurrentMap = map;
	end
end

--LLTODO:退出个人中心时重新加载地图详情页
function ReLoadMiniWorksMapDetail()
	if MiniWorksMapShare_CurrentMap then
		ShowMiniWorksMapDetail(MiniWorksMapShare_CurrentMap);
	end
end

function MiniWorksArchiveInfoFrame_OnHide()
	--工坊窗口返回按钮改为关闭
	--getglobal("MiniWorksFrameBackBtn"):Hide();
	--getglobal("MiniWorksFrameCloseBtn"):Show();

	--0. 使迷你工坊的滑动窗口都生效
	MiniWorksArchiveInfoFrameCommentMask_OnClick();
	SetMiniWorksBoxsDealMsg(true);
end

function MiniWorksArchiveInfoFrame_OnLoad()
	--getglobal("MiniWorksMapCommentBoxCommentFuncReportBtnNormal"):SetGray(true);
	--getglobal("MiniWorksMapCommentBoxCommentFuncReportBtn"):Disable();
end

--LLTODO:工坊地图详情页
function MiniWorksArchiveInfoFrame_OnShow()
	--ui层级
	if getglobal("PlayerCenterFrame"):IsShown() then
		getglobal("MiniWorksArchiveInfoFrame"):SetFrameLevel(2500);
	else
		getglobal("MiniWorksArchiveInfoFrame"):SetFrameLevel(2000);
	end

	--评论列表相关
	t_CommentList = {};
	CurCommentTime = 0;
	t_GoodCommentList = {};
	t_ConnoisseurCommentList = {};

	--工坊窗口关闭按钮改为返回
	--getglobal("MiniWorksFrameBackBtn"):Show();
	--getglobal("MiniWorksFrameCloseBtn"):Hide();

	--当前查看的地图wid
	MiniWorksMapShare_CurrentWid = 0;
	MiniWorksMapShare_CurrentWid = ArchiveWorldDesc.worldid or 0;

	--当前作者uin
	MiniWorksMapShare_CurrentUserUin = 0;
	MiniWorksMapShare_CurrentUserUin = ArchiveWorldDesc.realowneruin or 0;

	--0. 则将"我的"隐藏掉
	if getglobal("MiniWorksArchiveInfoFrame"):IsShown() then
		getglobal("MiniWorksSelfCenterProductionPage"):Hide();
	end

	--0. 使迷你工坊的滑动窗口都无效, 且使自己有效
	SetMiniWorksBoxsDealMsg(false);
	getglobal("MiniWorksMapCommentBox"):setDealMsg(true);

	--1. 个人信息:
	MiniWorksMapInfoIntroduce();

	--2. 评论:
	MiniWorksCommentInfoLayoutComment();

	--加载详情
	MiniWorksLoadCommentList();

	--3. 分享、解锁按钮使不可用
	--getglobal("MiniWorksMapCommentBoxIntroduceShareBtn"):Disable();
	--getglobal("MiniWorksMapCommentBoxIntroduceShareBtnNormal"):SetGray(true);
	--getglobal("MiniWorksMapCommentBoxIntroduceShareBtnPushedBG"):SetGray(true);
	getglobal("MiniWorksMapCommentBoxIntroduceUnlockBtn"):Disable();
	getglobal("MiniWorksMapCommentBoxIntroduceUnlockBtnNormal"):SetGray(true);
	getglobal("MiniWorksMapCommentBoxIntroduceUnlockBtnPushedBG"):SetGray(true);
end

--加载地图描述详情, 参考:UpdateShareArchiveInfoIntroduce().
function MiniWorksMapInfoIntroduce()
	if ArchiveWorldDesc == nil then return end
	--头像
	local rolemodel = ArchiveWorldDesc.realModel;
	getglobal("MiniWorksArchiveInfoFrameTopHeadBtnIcon"):SetTexture("ui/roleicons/"..rolemodel..".png");

	--玩家名称
	if AccountManager:getUin() == ArchiveWorldDesc.realowneruin then
		--自己
		getglobal("MiniWorksArchiveInfoFrameTopLinkName"):Hide();
		getglobal("MiniWorksArchiveInfoFrameTopName"):Show();
		getglobal("MiniWorksArchiveInfoFrameTopName"):SetText(ArchiveWorldDesc.realNickName);
	else
		--别人
		getglobal("MiniWorksArchiveInfoFrameTopName"):Hide();
		getglobal("MiniWorksArchiveInfoFrameTopLinkName"):Show();
		getglobal("MiniWorksArchiveInfoFrameTopLinkName"):SetText("#c62442a"..ArchiveWorldDesc.realNickName.."#n", 255, 255, 255);
	end
	
	--mini号
	local ShortUin = getShortUin(ArchiveWorldDesc.realowneruin);
	local textUin = ""..ShortUin;
	if ShortUin == 1002 then
		textUin = textUin..GetS(6065);
	end
	getglobal("MiniWorksArchiveInfoFrameTopMini"):SetText(textUin);

	if CurArchiveMap then
		getglobal("MiniWorksMapCommentBoxIntroduceMapName"):SetText(CurArchiveMap.name)
	else
		getglobal("MiniWorksMapCommentBoxIntroduceMapName"):SetText("");
	end

	--地图描述
	if ArchiveWorldDesc.memo == "" then
		getglobal("MiniWorksMapCommentBoxIntroduceInfo"):SetText(GetS(178));
	else
		getglobal("MiniWorksMapCommentBoxIntroduceInfo"):SetText(ArchiveWorldDesc.memo);
	end

	--下载人数
	if CurArchiveMap then
		getglobal("MiniWorksMapCommentBoxIntroduceDownIcon"):Show();
		getglobal("MiniWorksMapCommentBoxIntroduceDown"):Show();

		local download_num = CurArchiveMap.download_count or 0;		
		if  lang_show_as_K() and download_num > 1000 then
			getglobal("MiniWorksMapCommentBoxIntroduceDown"):SetText(string.format("%0.1f", download_num/1000).. 'K');
		elseif download_num > 10000 then
			getglobal("MiniWorksMapCommentBoxIntroduceDown"):SetText(string.format("%0.1f", download_num/10000)..GetS(3841)); --X.X万
		else
			getglobal("MiniWorksMapCommentBoxIntroduceDown"):SetText(tostring(download_num));
		end
	else
		getglobal("MiniWorksMapCommentBoxIntroduceDownIcon"):Hide();
		getglobal("MiniWorksMapCommentBoxIntroduceDown"):Hide();
	end

	--鉴赏家推荐人数
	if CurArchiveMap and CurArchiveMap.push_up3 and CurArchiveMap.push_up3 > 0 then
		getglobal("MiniWorksMapCommentBoxIntroduceLikeIcon"):Show();
		getglobal("MiniWorksMapCommentBoxIntroduceLike"):Show();

		getglobal("MiniWorksMapCommentBoxIntroduceLike"):SetText(GetS(1336, CurArchiveMap.push_up3));
	else
		getglobal("MiniWorksMapCommentBoxIntroduceLikeIcon"):Hide();
		getglobal("MiniWorksMapCommentBoxIntroduceLike"):Hide();
	end
	
	--标签
	local labelIcon = getglobal("MiniWorksMapCommentBoxIntroduceLabelIcon");
	local label = getglobal("MiniWorksMapCommentBoxIntroduceLabelName");
	--label类型
	local gameLabel = ArchiveWorldDesc.gameLabel;
	if gameLabel == 0 then
		gameLabel = GetLabel2Owtype(ArchiveWorldDesc.worldtype);
	end
	--设置label
	SetRoomTag(labelIcon, label, gameLabel);
	
	--[[
	--Tag:精选/人气
	local tagBkg = getglobal("ArchiveInfoFrameIntroduceTagBkg");
	local tagName = getglobal("ArchiveInfoFrameIntroduceTagName");
	SetRankTag(tagBkg, tagName, ArchiveWorldDesc.ownerIconParts);
	]]

	--缩略图
	if (getglobal("MiniWorksFrame"):IsShown() or getglobal("MiniWorksArchiveInfoFrame"):IsShown()) and CurArchiveMap then
		GetMapThumbnail(CurArchiveMap, "MiniWorksMapCommentBoxIntroducePic");
	else
		local huires = Snapshot:getSnapshotTexture(ArchiveWorldDesc.worldid);
		getglobal("MiniWorksMapCommentBoxIntroducePic"):SetTextureHuires(huires);
	end

	--点赞评分
	local gradeObj = getglobal("MiniWorksMapCommentBoxIntroduceGrade");
	SetArchiveGradeUI(gradeObj, ArchiveWorldDesc.creditfloat or 3);

	--更新时间
	local shareVersion = tostring(ArchiveWorldDesc.shareVersion);
	shareVersion = os.date("%Y-%m-%d    %H:%M:%S",shareVersion);
	getglobal("MiniWorksMapCommentBoxIntroduceTime"):SetText(shareVersion);

	--收藏按钮
	if (getglobal("MiniWorksFrame"):IsShown() or getglobal("MiniWorksArchiveInfoFrame"):IsShown() ) and CurArchiveMap then
		if not CurArchiveMap.from_tdr then
			getglobal("MiniWorksMapCommentBoxIntroduceCollectBtn"):Show();

			if IsMapCollected(CurArchiveMap.owid) then  --已收藏
				getglobal("MiniWorksMapCommentBoxIntroduceCollectBtnNormal"):SetTexUV("mngfg_btn05");
				getglobal("MiniWorksMapCommentBoxIntroduceCollectBtnPushedBG"):SetTexUV("mngfg_btn05");
			else  --未收藏
				getglobal("MiniWorksMapCommentBoxIntroduceCollectBtnNormal"):SetTexUV("mngfg_btn06");
				getglobal("MiniWorksMapCommentBoxIntroduceCollectBtnPushedBG"):SetTexUV("mngfg_btn06");
			end
		else
			getglobal("MiniWorksMapCommentBoxIntroduceCollectBtn"):Hide();
		end
	else
		getglobal("MiniWorksMapCommentBoxIntroduceCollectBtn"):Hide();
	end

	--筛选此图的房间
	getglobal("MiniWorksArchiveInfoFrameTopFilterRoomOWBtn"):Show();
	if CurArchiveMap.display_rank == 2 then
		getglobal("MiniWorksArchiveInfoFrameTopFilterRoomOWBtn"):Show();
		getglobal("MiniWorksArchiveInfoFrameTopFilterRoomOWBtnSuoIcon"):Hide();
		getglobal("MiniWorksArchiveInfoFrameTopFilterRoomOWBtnNormal"):SetGray(false);
		getglobal("MiniWorksArchiveInfoFrameTopFilterRoomOWBtnPushedBG"):SetGray(false);
	else
		getglobal("MiniWorksArchiveInfoFrameTopFilterRoomOWBtn"):Show();
		getglobal("MiniWorksArchiveInfoFrameTopFilterRoomOWBtnSuoIcon"):Hide();
		getglobal("MiniWorksArchiveInfoFrameTopFilterRoomOWBtnNormal"):SetGray(false);
		getglobal("MiniWorksArchiveInfoFrameTopFilterRoomOWBtnPushedBG"):SetGray(false);
	end

	if CurArchiveMap.worldtype == 9 then	--录像存档不能快速联机
		getglobal("MiniWorksArchiveInfoFrameTopFilterRoomOWBtn"):Hide();
	end

	--订阅按钮
	local takeBtn01 = getglobal("MiniWorksArchiveInfoFrameTopTakeBtn01");	--订阅
	local takeBtn02 = getglobal("MiniWorksArchiveInfoFrameTopTakeBtn02");	--取消订阅
	takeBtn01:Hide();
	takeBtn02:Hide();
	if ShortUin == GetMyUin() then
		--自己的地图
	else
		--别人的地图
		if ArchiveWorldDesc.ownerIconParts == 2 then
			--是精选地图.
			local fansNum = 0;
			local SubscribeNum = 0;
			local ret = false;
			ret, fansNum, SubscribeNum = MiniworksGetSubscribeStateByUin(ShortUin);

			if ret then
				--已订阅
				Log("MiniWorksMapInfoIntroduce: Have Subscribed");
				takeBtn01:Hide();
				takeBtn02:Show();
			else
				Log("MiniWorksMapInfoIntroduce: Dow`t Have Subscribed");
				takeBtn01:Show();
				takeBtn02:Hide();
			end
		end
	end

	--funcbtn
	local funcBtnUi = getglobal("MiniWorksArchiveInfoFrameTopFuncBtn");
	if CurArchiveMap then
		funcBtnUi:Show();
		UpdateFuncBtnDownloadState(funcBtnUi, CurArchiveMap);
	else
		funcBtnUi();
	end

	--地图介绍翻译按钮
	MapIntroduceDeleteOldTranslation();
	if  if_open_google_translate_worker_shop() then
		getglobal("MiniWorksMapCommentBoxIntroduceTranslateBtn"):Show();
		getglobal("MiniWorksMapCommentBoxIntroduceMapName"):SetPoint("topleft", "MiniWorksMapCommentBoxIntroducePic", "topright", 65, 6);
	else
		getglobal("MiniWorksMapCommentBoxIntroduceTranslateBtn"):Hide();
		getglobal("MiniWorksMapCommentBoxIntroduceMapName"):SetPoint("topleft", "MiniWorksMapCommentBoxIntroducePic", "topright", 13, 6);
	end
end

function UpdateArchiveInfoCollectBtnState(isCollect)
	if isCollect then  --已收藏
		getglobal("MiniWorksMapCommentBoxIntroduceCollectBtnNormal"):SetTexUV("mngfg_btn05");
		getglobal("MiniWorksMapCommentBoxIntroduceCollectBtnPushedBG"):SetTexUV("mngfg_btn05");
	else  --未收藏
		getglobal("MiniWorksMapCommentBoxIntroduceCollectBtnNormal"):SetTexUV("mngfg_btn06");
		getglobal("MiniWorksMapCommentBoxIntroduceCollectBtnPushedBG"):SetTexUV("mngfg_btn06");
	end
end

--关闭按钮
function MiniWorksArchiveInfoFrameCloseBtn_OnClick()
	--SetMiniWorksBoxsDealMsg(true);
	ShowCurWorksFrame(true);--关闭详情页时刷新
	getglobal("MiniWorksArchiveInfoFrame"):Hide();
end

--查看个人信息
function MiniWorksArchiveInfoFrameSelfInfoBtn_OnClick()
	--暂时跟点击头像功能一样
	--NewArchiveInfoFrameIntroduceLinkName_OnClick();

	--进入"我的作品"页面
	OpenProductionPage(ArchiveWorldDesc.realowneruin, false);
end

--举报存档
function MiniWorksArchiveInfoFrameTopReportBtn_OnClick()
	-- body
	SetReportOptionFrame("map", ArchiveWorldDesc.realowneruin, ArchiveWorldDesc.realNickName);
end

function MiniWorksArchiveInfoFrameTopFuncBtn_OnClick()
	if getglobal("MiniWorksArchiveInfoFrame"):IsShown() and CurArchiveMap then
		local funcBtnUi = getglobal("MiniWorksArchiveInfoFrameTopFuncBtn");
		MapFuncBtn_OnClick(funcBtnUi, CurArchiveMap, CurArchiveMapOptions);
	end
end

local g_CommentGroupInfo = {
		{name = "MiniWorksMapCommentBoxConnoisseurComment", top_offset = 40, title = 1304, height=0, commentY = 80, comment_num = 0},	--精彩评论
		{name = "MiniWorksMapCommentBoxWonderfulComment", top_offset = 40, title = 6061, height=0, commentY = 80, comment_num = 0},	--精彩评论
		{name = "MiniWorksMapCommentBoxNewComment", top_offset = 40, title = 6062, height=0, commentY = 80, comment_num = 0}, -- 最新评论
	};

--评论布局
function MiniWorksCommentInfoLayoutComment()
	local name = "Comment";
	local offsetY = 0;			--每条间的间隔
	local offsetX = 30;			--X偏移

	for j = 1, 3 do
		local parent_ui_name = g_CommentGroupInfo[j].name;
		local top_offset = g_CommentGroupInfo[j].top_offset;		--标题高度
		local title = g_CommentGroupInfo[j].title;				--标题, 表中的文字ID
		local CommentHeight = g_CommentGroupInfo[j].commentY;	--每条的高

		--标题
		if title then
			local text = GetS(title);
			getglobal(parent_ui_name.."Title"):SetText(text);
		end

		for i = 1, 999 do
			local CommentUIName = parent_ui_name..name..i;	--评论条目的名字

			if not HasUIFrame(CommentUIName) then
				break;
			end

			local Comment = getglobal(CommentUIName);
			Comment:SetPoint("topleft", parent_ui_name, "topleft", offsetX, top_offset + offsetY + (i-1) * CommentHeight);
		end

		--先把评论框隐藏掉, 加载完再显示
		getglobal(parent_ui_name):Hide();
	end
end

--加载评论列表
function MiniWorksLoadCommentList()
	--拉取评论列表:直接用老的接口
	t_GoodCommentList = {};
	t_ConnoisseurCommentList = {};
	t_CommentList = {};
	CurCommentTime = 0;
	ArchiveInfoFrameCommentBtn_OnClick();
end

--请求地图评论列表回调,参考:RespMapCommentList();
function RespNewMapInfoCommentList(t_list)
	if getglobal("LoadLoopFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Hide();
	end
	
	if type(t_list) ~= 'table' then
		--"请检查网络链接"
		ShowGameTips(GetS(771), 3);
		return;
	end

	local hasMore = false;
	local reset = false;

	if #(t_list) <= 0 then
		if #(t_CommentList) > 0 then	--没有更多评论
			--ShowGameTips(GetS(770), 3);
		else				--没有评论
			--ShowGameTips(GetS(769), 3);
			getglobal("MiniWorksMapCommentBoxNoComment"):Show();
		end
	else
		if #(t_list) >= MiniWorksMap_CommentNumForOnce then
			hasMore = true;
		end

		if #(t_CommentList) == 0 then
			reset = true;
		end
	end

	--鉴赏家评论列表：t_ConnoisseurCommentList
	if t_list.expert and #t_list.expert > 0 then
		local ExpertList = t_list.expert;
		for i=1, #ExpertList do
			if ExpertList[i].nickname ~= nil then
				table.insert(t_ConnoisseurCommentList, {
													uin=ExpertList[i].uin, 
													star=ExpertList[i].star,
													msg=unescape(ExpertList[i].msg),
													nickName=unescape(ExpertList[i].nickname), 
													headIndex=ExpertList[i].uin_icon,
													time=ExpertList[i].create_time,
													prize_count=ExpertList[i].prize_count, 
													tread_count = ExpertList[i].tread_count
												}
							);
			end
		end
	end

	--精彩评论列表:t_GoodCommentList
	if t_list.top and #t_list.top > 0 then
		local TopList = t_list.top;
		for i=1, #TopList do
			if TopList[i].nickname ~= nil then
				table.insert(t_GoodCommentList, {
													uin=TopList[i].uin, 
													star=TopList[i].star,
													msg=unescape(TopList[i].msg),
													nickName=unescape(TopList[i].nickname), 
													headIndex=TopList[i].uin_icon,
													time=TopList[i].create_time,
													prize_count=TopList[i].prize_count, 
													tread_count = TopList[i].tread_count
												}
							);
			end
		end
	end

	for i=1, #(t_list) do
		if t_list[i].nickname ~= nil then
			table.insert(t_CommentList, {
											uin=t_list[i].uin, 
											star=t_list[i].star,
											msg=unescape(t_list[i].msg),
											nickName=unescape(t_list[i].nickname), 
											headIndex=t_list[i].uin_icon,
											time=t_list[i].create_time,
											prize_count=t_list[i].prize_count,
											tread_count = t_list[i].tread_count
										}
						);

			if CurCommentTime == 0 or CurCommentTime > t_list[i].create_time then
				CurCommentTime = t_list[i].create_time;
			end
		end
	end

	--清理已经被删除的评论
	MiniWorksDeleteCommentInHistory(t_ConnoisseurCommentList);
	MiniWorksDeleteCommentInHistory(t_GoodCommentList);
	MiniWorksDeleteCommentInHistory(t_CommentList);

	--更新评论UI,
	--MiniWorksUpdateCommentInfoUI(t_list);
	MiniWorksUpdateCommentInfoUI(t_CommentList, hasMore, reset);
end

-- 更新评论UI
--t_list:评论列表,参考:UpdateShareArchiveInfoComment();
function MiniWorksUpdateCommentInfoUI(t_list, hasMore, reset)
	local num = #t_list;		--评论总数
	local name = "Comment";
	local offsetY = 10;

	--"更多评论"按钮
	if hasMore then
		getglobal("MiniWorksMapCommentBoxMore"):Show();

		--LLDO:评论大于150条, 多余的不要再显示了.
		if num >= Comment_Max_Num then
			getglobal("MiniWorksMapCommentBoxMore"):Hide();
		end
	else
		getglobal("MiniWorksMapCommentBoxMore"):Hide();
	end

	--各类评论条数统计
	g_CommentGroupInfo[1].comment_num = #t_ConnoisseurCommentList;
	g_CommentGroupInfo[2].comment_num = #t_GoodCommentList;
	g_CommentGroupInfo[3].comment_num = num;

	for i = 1, 3 do
		local parent_ui_name = g_CommentGroupInfo[i].name;
		local parentUI = getglobal(parent_ui_name);
		local comment_num = g_CommentGroupInfo[i].comment_num;

		Log("comment_num"..i.."="..comment_num);

		--有评论才显示评论外框
		if comment_num <= 0 or comment_num == nil then
			parentUI:Hide();
		else
			parentUI:Show();

			--没有评论框隐藏
			getglobal("MiniWorksMapCommentBoxNoComment"):Hide();
		end

		--设置大小
		g_CommentGroupInfo[i].height = g_CommentGroupInfo[i].top_offset + comment_num * g_CommentGroupInfo[i].commentY;
		local section_width = parentUI:GetWidth();
		--Log("(LLTODO:)width="..section_width..", height = "..g_CommentGroupInfo[i].height);
		parentUI:SetSize(section_width, g_CommentGroupInfo[i].height);

		for j = 1, 200 do
			--评论条目的名字
			local CommentUIName = parent_ui_name..name..j;

			if not HasUIFrame(CommentUIName) then
				break;
			end

			local UIObj = getglobal(CommentUIName);

			if j <= comment_num then
				--显示评论条目
				UIObj:Show();
				
				if i == 1 then
					--鉴赏家评论
					MiniWorksUpdateGroupComment(CommentUIName, t_ConnoisseurCommentList[j]);
				elseif i == 2 then
					--精彩评论
					--Log("LLTEST:good comment"..j);
					--var_dump(t_GoodCommentList[j]);
					MiniWorksUpdateGroupComment(CommentUIName, t_GoodCommentList[j]);
				elseif i == 3 then
					--最新评论
					MiniWorksUpdateGroupComment(CommentUIName, t_list[j]);
				end
			else
				UIObj:Hide();
			end
		end
	end

	--更新滑动窗口高.
	local AllFrames = {
		"MiniWorksMapCommentBoxIntroduce",
		"MiniWorksMapCommentBoxConnoisseurComment",
		"MiniWorksMapCommentBoxWonderfulComment",
		"MiniWorksMapCommentBoxNewComment",
		"MiniWorksMapCommentBoxMore",
	};

	--重置滑动框
	if reset then
		getglobal("MiniWorksMapCommentBox"):resetOffsetPos();
	end

	local plane_name = "MiniWorksMapCommentBoxPlane";
	local plane_obj = getglobal(plane_name);

	local y = 10;
	local totalHeight = 0;

	for k = 1, #AllFrames do
		local ui_name = AllFrames[k];
		local ui_obj = getglobal(ui_name);
		local ui_height = ui_obj:GetHeight();

		ui_obj:SetPoint("top", plane_name, "top", 0,  totalHeight);
		if ui_obj:IsShown() then
			--Log("(LLTODO:height)"..k.."="..ui_height);
			totalHeight = totalHeight + y + ui_height;
		end
	end

	local plane_width = plane_obj:GetWidth();
	local containerHeight = getglobal("MiniWorksMapCommentBox"):GetRealHeight();
	totalHeight = clamp(totalHeight, containerHeight, nil);
	plane_obj:SetSize(plane_width, totalHeight);
end

--更新一条评论
function MiniWorksUpdateGroupComment(frame_name, info)
	if "" ~= frame_name and nil ~= frame_name and nil ~= info then
		local name 	= getglobal(frame_name.."Name");
		local head = getglobal(frame_name.."HeadBtnIcon");
		local time = getglobal(frame_name.."Time");
		local content = getglobal(frame_name.."Content");
		local zan = getglobal(frame_name.."Zan");
		local tread = getglobal(frame_name .. "Tread");
		local delete = getglobal(frame_name .. "DeleteBtn");

		--[[:参考这一段
		for i=1, #(t_list) do
			if t_list[i].nickname ~= nil then
				table.insert(t_CommentList, {uin=t_list[i].uin, star=t_list[i].star,msg=unescape(t_list[i].msg),
					nickName=unescape(t_list[i].nickname), headIndex=t_list[i].uin_icon,time=t_list[i].create_time});

				if CurCommentTime == 0 or CurCommentTime > t_list[i].create_time then
					CurCommentTime = t_list[i].create_time;
				end
			end
		end
		]]

		--uin
		local CommentObj = getglobal(frame_name);
		CommentObj:SetClientUserData(0, info.uin);
		CommentObj:SetClientString(info.nickName);

		--名字
		local NameText = info.nickName;
		name:SetText("#c268fc0"..NameText.."#n", 255, 255, 255);

		--头像
		local HeadIndex = info.headIndex;
		head:SetTexture("ui/roleicons/"..HeadIndex..".png");

		-- 内容
		local ContentText =string.gsub(info.msg, "\n", " ");
		ContentText = MiniWorksComment_CleanContent(ContentText);
		if info.isShowTranslated ~= nil and info.isShowTranslated and info.translateText ~= "" then
			content:SetText(info.translateText, 159, 124, 82);
		else
			content:SetText(ContentText, 159, 124, 82);
		end

		--时间
		local nTime = info.time;
		local TimeText = os.date("%Y", nTime).."-"..os.date("%m", nTime).."-"..os.date("%d", nTime);
		time:SetText(TimeText);

		--点赞数
		local nZan = info.prize_count or 0;
		local ZanText = "("..nZan..")";
		zan:SetText(ZanText);

		--"踩"数量
		local nTread = info.tread_count or 0;
		local TreadText = "(" .. nTread .. ")";
		tread:SetText(TreadText);

		--是否点赞过赞
		local zanBtnNormal = getglobal(frame_name.."PrizeBtnNormal");
		local zanBtnPushed = getglobal(frame_name.."PrizeBtnPushedBG");
		if get_prize_comment_history(MiniWorksMapShare_CurrentWid, info.uin) then
			--点过赞
			zanBtnNormal:SetTexUV("mngfg_dianzan02");
			zanBtnPushed:SetTexUV("mngfg_dianzan02");
		else
			--没点过赞
			zanBtnNormal:SetTexUV("mngfg_dianzan01");
			zanBtnPushed:SetTexUV("mngfg_dianzan01");
		end

		--是否"踩"过
		local treadBtnNormal = getglobal(frame_name .. "TreadBtnNormal");
		local treadBtnPushed = getglobal(frame_name .. "TreadBtnPushedBG");
		if get_prize_comment_history(MiniWorksMapShare_CurrentWid, info.uin, 1) then
			treadBtnNormal:SetTexUV("mngfg_dianzan02");
			treadBtnPushed:SetTexUV("mngfg_dianzan02");
		else
			treadBtnNormal:SetTexUV("mngfg_dianzan01");
			treadBtnPushed:SetTexUV("mngfg_dianzan01");
		end

		--删除按钮, gm账号、或地图作者, 才显示
		--[[
		if CSOWorld:isGmCommandsEnabled() or (ArchiveWorldDesc.realowneruin == GetMyUin()) then
			delete:Show();
		else
			delete:Hide();
		end
		]]

		--Log("(LLTODO)");
		--var_dump(info);
	end
end

-- 去掉评论内容中的闪烁和颜色.
function MiniWorksComment_CleanContent(content)
	--Log("LLcontent1 = " .. content);

	if false then
		--1. 方法一: 直接去掉所有#
		content = string.gsub(content, "#", "");
	else
		--2. 方法二: 去掉所有#和后面的参数
		local formatString = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz";
		local cChar = "";
		local cRep = "";

		for i = 1, #formatString do
			cChar = string.sub(formatString, i, i);
			cRep = "#" .. cChar;

			if string.find(content, cRep) then
				--替换成"".
				content = string.gsub(content, cRep, "");
			end
		end
	end

	--Log("LLcontent2 = " .. content);

	return content;
end

-- 点击评论条目的名字, 进入个人中心
function MiniWorksCommentName_OnClick()	
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end

	local uin = this:GetParentFrame():GetClientUserData(0);
	if uin == AccountManager:getUin() then
		ShowGameTips(GetS(775), 3);
		return;
	end
	--Log("(LLTODO:uin = "..uin);
	if BuddyManager:requestBuddyWatch(uin) then
		--getglobal("MiniWorksArchiveInfoFrame"):Hide();
		SearchWatchUin = uin;
	end
end

--设置点赞数
function MiniWorksSetPrizeNum(frame_name, bIsAdd, bTread)
	--bIsAdd == true: 点赞+1;
	--bIsAdd == false: 点赞-1;
	--bTread = true: 踩; else, 赞
	Log("MiniWorksSetPrizeNum:");
	
	local zanObj = nil;
	if bTread then
		--踩
		zanObj = getglobal(frame_name .. "Tread");
	else
		--赞
		zanObj = getglobal(frame_name .. "Zan");
	end

	local strNumText = zanObj:GetText();
	local strNum = string.sub(strNumText, 2, -2);	--去掉括号, 只取数字.
	local nNum = tonumber(strNum) or 0;

	print("old num = " .. nNum);

	if bIsAdd then
		nNum = nNum + 1;
	else

	end

	local ZanText = "("..nNum..")";
	zanObj:SetText(ZanText);
end

--点赞回调
function MiniWorksRespPrizeMap(ret, userdata)
	Log("(LLTODO:MiniWorksRespPrizeMap):");

	if nil ~= ret.ret then
		if 0 == ret.ret then
			--点赞成功
			Log("OK, ret = 0");

			if userdata and userdata.wid and userdata.comment_uin and userdata._CommentObj then
				local frame_obj = userdata._CommentObj;
				local frame_name = frame_obj:GetName();
				local zanBtnNormal = getglobal(frame_name.."PrizeBtnNormal");
				local zanBtnPushed = getglobal(frame_name.."PrizeBtnPushedBG");
				local treadBtnNormal = getglobal(frame_name .. "TreadBtnNormal");
				local treadBtnPushed = getglobal(frame_name .. "TreadBtnPushedBG");

				if userdata._dc == 1 then
					--赞
					add_prize_comment_history( userdata.wid, userdata.comment_uin )
					zanBtnNormal:SetTexUV("mngfg_dianzan02");
					zanBtnPushed:SetTexUV("mngfg_dianzan02");

					--点赞数+1.
					MiniWorksSetPrizeNum(frame_name, true);
				elseif userdata._dc == 2 then
					--踩
					add_prize_comment_history( userdata.wid, userdata.comment_uin, 1)
					treadBtnNormal:SetTexUV("mngfg_dianzan02");
					treadBtnPushed:SetTexUV("mngfg_dianzan02");

					--"踩"数量+1.
					MiniWorksSetPrizeNum(frame_name, true, true);
				else

				end

				
			end
		elseif 1 == ret.ret then
			--已经点过赞
			Log("OK, ret = 1");
		else
			Log("Error, ret = ");
		end
	end
end

--点赞评论/踩评论
--dc == 1: 点赞; dc == 2: 踩
function MiniWorksReqPrizeMap(uin, fn_wid, comment_uin, CommentObj, dc)
	if  uin and fn_wid and comment_uin then
		local url =  mapservice.getserver() .. "/miniw/map/?act=prize_map_comment";
		url = url.."&fn="..fn_wid;
		url = url.."&comment_uin="..comment_uin;
		url = url.."&dc="..dc;

		if string.find(CommentObj:GetName(), "ConnoisseurComment") then
			url = url.."&expert=1";
		end


		url = UrlAddAuth(url);
		Log("(LLTODO:MiniWorksReqPrizeMap, url = )"..url);

		if dc and dc == 1 then
			if get_prize_comment_history(fn_wid, comment_uin) then
				--已经点过赞.
				Log("Have Prized! Can`t Prize Again!");
				return;
			end
		elseif dc and dc == 2 then
			if get_prize_comment_history(fn_wid, comment_uin, 1) then
				--已经"踩"过.
				Log("Have Tread! Can`t Tread Again!");
				return;
			end
		else

		end

		local userdata = {wid = fn_wid, comment_uin = comment_uin, _CommentObj = CommentObj, _dc = dc};
		ns_http.func.rpc(url, MiniWorksRespPrizeMap, userdata);
	end
end

--点赞按钮
function MiniWorksCommentPrizeBtn_OnClick()
	local uin = AccountManager:getUin();
	local fn_wid = MiniWorksMapShare_CurrentWid;
	local comment_uin = this:GetParentFrame():GetClientUserData(0);	--此条评论的作者uin
	local CommentObj = this:GetParentFrame();

	MiniWorksReqPrizeMap(uin, fn_wid, comment_uin, CommentObj, 1);
end

--"踩"按钮
function MiniWorksCommentTreadBtn_OnClick()
	local uin = AccountManager:getUin();
	local fn_wid = MiniWorksMapShare_CurrentWid;
	local comment_uin = this:GetParentFrame():GetClientUserData(0);	--此条评论的作者uin
	local CommentObj = this:GetParentFrame();

	MiniWorksReqPrizeMap(uin, fn_wid, comment_uin, CommentObj, 2);
end

--删除评论按钮
function MiniWorksCommentDeleteBtn_OnClick()
	local uin = AccountManager:getUin() or get_default_uin();
	local fn_wid = MiniWorksMapShare_CurrentWid;
	local comment_uin = this:GetParentFrame():GetClientUserData(0);	--此条评论的作者uin
	local CommentObj = this:GetParentFrame();

	local url =  mapservice.getserver() .. "/miniw/map/?act=rm_map_comment";
	url = url.."&fn="..fn_wid;
	url = url.."&comment_uin="..comment_uin;
	url = UrlAddAuth(url);

	local auth2 = "";
	if CSOWorld:isGmCommandsEnabled() then
		--gm账号要额外加上auth2.
		--sprintf(auth2buf, "w%lld#miniw_op_907#%u#%u", owid, curtimestamp, uin);
		auth2 = auth2 .. fn_wid .. "#miniw_op_907#" .. os.time() .. "#" .. uin;
		Log("before md5 auth2 = " .. auth2);
		auth2 = gFunc_getmd5(auth2);
		url = url .. "&auth2=" .. auth2;
	end

	Log("(MiniWorksCommentDeleteBtn_OnClick: url = )"..url);

	--local userdata = {wid = fn_wid, comment_uin = comment_uin, _CommentObj = CommentObj};
	ns_http.func.rpc(url, MiniWorksRespDeleteComment);

	--删除的评论的信息记录起来, 因为服务器有缓存, 不是立即删除.
	table.insert(t_DeleteCommentHistory, {owid = fn_wid, uin = comment_uin});
end

--删除评论回调
function MiniWorksRespDeleteComment(ret, userdata)
	Log("MiniWorksRespDeleteComment:");
	Log("ret:");
	var_dump(ret);

	if ret and ret.ret and ret.ret == 0 then
		--清理已经被删除的评论
		MiniWorksDeleteCommentInHistory(t_ConnoisseurCommentList);
		MiniWorksDeleteCommentInHistory(t_GoodCommentList);
		MiniWorksDeleteCommentInHistory(t_CommentList);

		--冲洗拉取评论列表
		MiniWorksUpdateCommentInfoUI(t_CommentList, nil, false);
		--MiniWorksLoadCommentList();
	end
end

--删选出评论列表中被删除的评论
function MiniWorksDeleteCommentInHistory(commentList)
	if commentList and #commentList > 0 and t_DeleteCommentHistory and #t_DeleteCommentHistory > 0 then
		Log("t_DeleteCommentHistory = ");
		var_dump(t_DeleteCommentHistory);

		--Log("commentList = ");
		--var_dump(commentList);

		--需要对table做删除的时候, 注意从后往前遍历.
		for i = #commentList, 1, -1 do
			local uin = commentList[i].uin;
			local owid = MiniWorksMapShare_CurrentWid;
			Log("i = " .. i .. ", uin = " .. uin);

			for j = 1, #t_DeleteCommentHistory do
				if (uin == t_DeleteCommentHistory[j].uin) and (owid == t_DeleteCommentHistory[j].owid) then
					--该评论已被删除
					Log("Delete Comment Is: owid = " .. owid .. ", uin = " .. uin);
					table.remove(commentList, i);

					break;
				end
			end
		end
	end
end

function MNGF_CommentTemplate_OnClick()	
	local authUin = this:GetClientUserData(0);
	local reportBtn = getglobal("MiniWorksMapCommentBoxCommentFuncReportBtn");
	local deleteBtn = getglobal("MiniWorksMapCommentBoxCommentFuncDelBtn");
	local copyBtn = getglobal("MiniWorksMapCommentBoxCommentFuncCopyBtn")
	local translateBtn = getglobal("MiniWorksMapCommentBoxCommentFuncTranslateBtn");

	t_CommentFuncData.authUin = authUin;
	t_CommentFuncData.commentObj = this;

	if CSOWorld:isGmCommandsEnabled() or (ArchiveWorldDesc.realowneruin == GetMyUin() and not string.find(this:GetName(), "ConnoisseurComment") ) or ( getExpert().stat == 2 and authUin == GetMyUin() ) then
		getglobal("MiniWorksMapCommentBoxMask"):Show();
		local uiName = this:GetName();
		getglobal("MiniWorksMapCommentBoxCommentFunc"):SetPoint("bottomright", uiName, "top", 130, 20);

		if if_open_google_translate_worker_shop() then

			t_CommentFuncData.authUin = authUin;
			t_CommentFuncData.commentObj = this;

			if string.find(this:GetName(), "ConnoisseurComment") then
				getglobal("MiniWorksMapCommentBoxCommentFunc"):SetClientUserData(0, 1);
			else
				getglobal("MiniWorksMapCommentBoxCommentFunc"):SetClientUserData(0, 0);
			end
			getglobal("MiniWorksMapCommentBoxCommentFunc"):SetSize(360,114);

			reportBtn:Show();
			deleteBtn:Show();
			copyBtn:SetAnchorOffset(25,2);
			copyBtn:Show();
			translateBtn:Show();
			
		else
			t_CommentFuncData.authUin = authUin;
			t_CommentFuncData.commentObj = this;

			if string.find(this:GetName(), "ConnoisseurComment") then
				getglobal("MiniWorksMapCommentBoxCommentFunc"):SetClientUserData(0, 1);
			else
				getglobal("MiniWorksMapCommentBoxCommentFunc"):SetClientUserData(0, 0);
			end
			getglobal("MiniWorksMapCommentBoxCommentFunc"):SetSize(180,114);
			reportBtn:Show();
			deleteBtn:Show();
			copyBtn:Hide();
			translateBtn:Hide();
		end
		getglobal("MiniWorksMapCommentBoxCommentFunc"):Show();
	else
		local uiName = this:GetName();
		getglobal("MiniWorksMapCommentBoxCommentFunc"):SetPoint("bottomright", uiName, "top", 130, 20);
		getglobal("MiniWorksMapCommentBoxMask"):Show();
		getglobal("MiniWorksMapCommentBoxCommentFunc"):Show();
		getglobal("MiniWorksMapCommentBoxCommentFunc"):SetSize(90,114);
		reportBtn:Show();

		if if_open_google_translate_worker_shop() then
			t_CommentFuncData.authUin = authUin;
			t_CommentFuncData.commentObj = this;

			getglobal("MiniWorksMapCommentBoxCommentFunc"):SetSize(270,114);
			deleteBtn:Hide();
			copyBtn:SetAnchorOffset(-150,2);
			copyBtn:Show();
			translateBtn:Show();
		end
	end

	--LLDO:根据实际情况调整四个按钮的位置--------------------------------------
	local childBtnList = {	"MiniWorksMapCommentBoxCommentFuncReportBtn",
							"MiniWorksMapCommentBoxCommentFuncDelBtn",
							"MiniWorksMapCommentBoxCommentFuncCopyBtn",
							"MiniWorksMapCommentBoxCommentFuncTranslateBtn",
						};

	local index = 0;
	local offsetX = 12
	for i = 1, #childBtnList do
		local btn = getglobal(childBtnList[i]);
		if btn:IsShown() then
			btn:SetPoint("left", "MiniWorksMapCommentBoxCommentFunc", "left", offsetX, -16);
			index = index + 1;
			offsetX = offsetX + btn:GetWidth() + 12;
		end
	end

	getglobal("MiniWorksMapCommentBoxCommentFunc"):SetSize(offsetX, 114);
	----------------------------------------------------------------------------
end

function MiniWorksArchiveInfoFrameCommentMask_OnClick()
	getglobal("MiniWorksMapCommentBoxCommentFunc"):Hide();
end

----------------------------------------------------MiniWorksArchiveInfoFrameCommentFunc----------------------
function MiniWorksArchiveInfoFrameCommentFunc_OnHide()
	getglobal("MiniWorksMapCommentBoxMask"):Hide();
end

--举报评论
function MiniWorksArchiveInfoFrameCommentFuncReportBtn_OnClick()
	getglobal("MiniWorksMapCommentBoxCommentFunc"):Hide();
	local comment_uin = t_CommentFuncData.authUin;	--此条评论的作者uin
	local CommentObj = t_CommentFuncData.commentObj;

	Log("comment_uin = " .. comment_uin);

	if CommentObj then
		Log("1111")
		local nickName = CommentObj:GetClientString();
		Log("comment_uin = " .. comment_uin);
		Log("nickName = " .. nickName);
		SetReportOptionFrame("comment", comment_uin, nickName);
	end
end

function MiniWorksArchiveInfoFrameCommentFuncDelBtn_OnClick()
	MessageBox(5, GetS(1333), function(btn)
		if btn == 'left' then
			getglobal("MiniWorksMapCommentBoxCommentFunc"):Hide();
			local expert = nil;
			if getglobal("MiniWorksMapCommentBoxCommentFunc"):GetClientUserData(0) == 1 then
				expert = 1;
			end

			local uin = AccountManager:getUin() or get_default_uin();
			local fn_wid = MiniWorksMapShare_CurrentWid;
			local comment_uin = t_CommentFuncData.authUin;	--此条评论的作者uin
			local CommentObj = t_CommentFuncData.commentObj;

			local url =  mapservice.getserver() .. "/miniw/map/?act=rm_map_comment";
			url = url.."&fn="..fn_wid;
			url = url.."&comment_uin="..comment_uin;
			if expert then
				url = url.."&expert=1";
			end
			url = UrlAddAuth(url);

			local auth2 = "";
			if CSOWorld:isGmCommandsEnabled() then
				--gm账号要额外加上auth2.
				--sprintf(auth2buf, "w%lld#miniw_op_907#%u#%u", owid, curtimestamp, uin);
				auth2 = auth2 .. fn_wid .. "#miniw_op_907#" .. os.time() .. "#" .. uin;
				Log("before md5 auth2 = " .. auth2);
				auth2 = gFunc_getmd5(auth2);
				url = url .. "&auth2=" .. auth2;
			end

			Log("(MiniWorksCommentDeleteBtn_OnClick: url = )"..url);

			--local userdata = {wid = fn_wid, comment_uin = comment_uin, _CommentObj = CommentObj};
			ns_http.func.rpc(url, MiniWorksRespDeleteComment);

			--删除的评论的信息记录起来, 因为服务器有缓存, 不是立即删除.
			table.insert(t_DeleteCommentHistory, {owid = fn_wid, uin = comment_uin});
		end
	end);
end


--copy
function MiniWorksArchiveInfoFrameCommentFuncCopyBtn_OnClick()
	local comment_uin = t_CommentFuncData.authUin;	--此条评论的作者uin
	local CommentObj = t_CommentFuncData.commentObj;

	if t_CommentList and #t_CommentList > 0 then
		for i=1,#t_CommentList do
			if t_CommentList[i].uin == comment_uin then
				local ContentText =string.gsub(t_CommentList[i].msg, "\n", " ");
				ClientMgr:clickCopy(ContentText);
				ShowGameTips(GetS(739), 3);
				getglobal("MiniWorksMapCommentBoxCommentFunc"):Hide();
				return;
			end
		end
	end

	if t_GoodCommentList and #t_GoodCommentList > 0 then
		for i=1,#t_GoodCommentList do
			if t_GoodCommentList[i].uin == comment_uin then
				local ContentText =string.gsub(t_GoodCommentList[i].msg, "\n", " ");
				ClientMgr:clickCopy(ContentText);
				ShowGameTips(GetS(739), 3);
				getglobal("MiniWorksMapCommentBoxCommentFunc"):Hide();
				return;
			end
		end
	end

	if t_ConnoisseurCommentList and #t_ConnoisseurCommentList > 0 then
		for i=1,#t_ConnoisseurCommentList do
			if t_ConnoisseurCommentList[i].uin == comment_uin then
				local ContentText =string.gsub(t_ConnoisseurCommentList[i].msg, "\n", " ");
				ClientMgr:clickCopy(ContentText);
				ShowGameTips(GetS(739), 3);
				getglobal("MiniWorksMapCommentBoxCommentFunc"):Hide();
				return;
			end
		end
	end
	getglobal("MiniWorksMapCommentBoxCommentFunc"):Hide();
end

--translate
function MiniWorksArchiveInfoFrameCommentFuncTranslateBtn_OnClick()
	local comment_uin = t_CommentFuncData.authUin;	--此条评论的作者uin
	local CommentObj = t_CommentFuncData.commentObj;

	if t_CommentList and #t_CommentList > 0 then
		for i =1, #t_CommentList do
			if t_CommentList[i].uin == comment_uin then
				if t_CommentList[i].translateText ~= nil and t_CommentList[i].translateText ~= "" then --已翻译
					if t_CommentList[i].isShowTranslated then
						t_CommentList[i].isShowTranslated = false;
					else
						t_CommentList[i].isShowTranslated = true;
					end
				else					
					local context = string.gsub(t_CommentList[i].msg, "\n", " ");
					local translateText = Google_Language_Translate(context,get_game_lang_str());
					if translateText ~= "" then
						t_CommentList[i].translateText = translateText; 
						t_CommentList[i].isShowTranslated = true;
					else
						ShowGameTips(GetS(2037),3);
					end
				end

				break;
			end
		end
	end


	if t_GoodCommentList and #t_GoodCommentList > 0 then
		for i =1, #t_GoodCommentList do
			if (t_GoodCommentList[i].uin == comment_uin) then
				if t_GoodCommentList[i].translateText ~= nil and t_GoodCommentList[i].translateText ~= "" then --已翻译
					if t_GoodCommentList[i].isShowTranslated then
						t_GoodCommentList[i].isShowTranslated = false;
					else
						t_GoodCommentList[i].isShowTranslated = true;
					end
				else
					local context = string.gsub(t_GoodCommentList[i].msg, "\n", " ");
					local translateText = Google_Language_Translate(context,get_game_lang_str());
					if translateText ~= "" then
						t_GoodCommentList[i].translateText = translateText; 
						t_GoodCommentList[i].isShowTranslated = true;
						
					else
						ShowGameTips(GetS(2037),3);
					end		
				end
				break;
			end
		end
	end

	if t_ConnoisseurCommentList and #t_ConnoisseurCommentList > 0 then
		for i =1, #t_ConnoisseurCommentList do
			if (t_ConnoisseurCommentList[i].uin == comment_uin) then
				if t_ConnoisseurCommentList[i].translateText ~= nil and t_ConnoisseurCommentList[i].translateText ~= "" then --已翻译
					if t_ConnoisseurCommentList[i].isShowTranslated then
						t_ConnoisseurCommentList[i].isShowTranslated = false;
					else
						t_ConnoisseurCommentList[i].isShowTranslated = true;
					end
				else
					local context = string.gsub(t_ConnoisseurCommentList[i].msg, "\n", " ");
					local translateText = Google_Language_Translate(context,get_game_lang_str());
					if translateText ~= "" then
						t_ConnoisseurCommentList[i].translateText = translateText; 
						t_ConnoisseurCommentList[i].isShowTranslated = true;
					else
						ShowGameTips(GetS(2037),3);
					end

				end

				break;
			end
		end
	end
	MiniWorksUpdateCommentInfoUI(t_CommentList, nil, false);--翻译过后刷新评论
	getglobal("MiniWorksMapCommentBoxCommentFunc"):Hide();
				
end

-- 分享地图
function ArchiveInfoFrameIntroduceShareBtn_OnClick()
	if ClientMgr and ClientMgr.isPC and ClientMgr:isPC() then 
		getglobal("MiniWorksShareMapFrame"):Show();
	else 
		StartMiniworksMapShare(MiniWorksMapShare_CurrentMap);
	end
end

function MiniWorksShareMapFrameBackBtn_OnClick()
	getglobal("MiniWorksShareMapFrame"):Hide();
end

function MiniWorksShareMapFrame_OnShow()
	--好友信息
	MiniWorksShareMapLoadFriendInfo();

	--滑动窗口重叠, 使地图信息面板的滑动窗口无效
	getglobal("MiniWorksMapCommentBox"):setDealMsg(false);
end

function MiniWorksShareMapFrame_OnHide()
	getglobal("MiniWorksMapCommentBox"):setDealMsg(true);
end

function MiniWorksShareMapLoadFriendInfo()
	local FriendNum = 0;
	if friendservice.enabled then
		FriendNum = #friendservice.myfriends - 1;
	else
		FriendNum = BuddyManager:getBuddyNum();
	end

	--没有好友, 显示空白页
	local nothingBkgObj = getglobal("MiniWorksShareMapFrameNoThingBkg");
	local nothingTxtObj = getglobal("MiniWorksShareMapFrameNoThingTxt");
	if FriendNum <= 0 then
		nothingBkgObj:Show();
		nothingTxtObj:Show();
	else
		nothingBkgObj:Hide();
		nothingTxtObj:Hide();
	end

	local topOffset = 0;
	local offsetY = 10;
	local ArchiveHeight = 109;
	local totalHeight = topOffset + offsetY;
	local planeName = "MiniWorksShareMapFrameBoxPlane";

	for i = 1, 200 do
		local ArchiveName = nil;
		local ArchiveObj = nil;

		ArchiveName = "MiniWorksShareMapFrame".."Archive"..i;

		if not HasUIFrame(ArchiveName) then
			break;
		end

		--好友信息
		local buddyDetail = nil;
		if not friendservice.enabled then
			buddyDetail = BuddyManager:getBuddyDetail(i-1);
		else
			buddyDetail = friendservice.myfriends[i + 1];  --第一个好友是迷你队长
		end

		ArchiveObj = getglobal(ArchiveName);

		if i <= FriendNum then
			ArchiveObj:Show();

			ArchiveObj:SetPoint("top", "MiniWorksShareMapFrameBoxPlane", "top", 0,  totalHeight);
			totalHeight = totalHeight + offsetY + ArchiveHeight;
			--加载好友信息
			--1. 头像
			local headIcon = getglobal(ArchiveName.."HeadBtn".."Icon");
			local btnHeadFrame = getglobal(ArchiveName.."HeadBtn".."IconFrame");

			if not friendservice.enabled then
				local headIndex = buddyDetail.model;
				local skinModel = buddyDetail.skinid;
				if skinModel > 0 then
					local skinDef = DefMgr:getRoleSkinDef(skinModel);
					if skinDef ~= nil then
						headIndex = skinDef.Head;
					end
				end

				headIcon:SetTexture("ui/roleicons/"..headIndex..".png");
			else
				UpdateFriendHead(headIcon:GetName(), btnHeadFrame:GetName(), buddyDetail);
			end		

			-- if not friendservice.enabled then
			-- 	local headIndex = buddyDetail.model;
			-- 	local skinModel = buddyDetail.skinid;
			-- 	if skinModel > 0 then
			-- 		local skinDef = DefMgr:getRoleSkinDef(skinModel);
			-- 		if skinDef ~= nil then
			-- 			headIndex = skinDef.Head;
			-- 		end
			-- 	end
			-- 	headIcon:SetTexture("ui/roleicons/"..headIndex..".png");
			-- else
			-- 	local head = GetFriendHeadIconIndex(buddyDetail);
			-- 	headIcon:SetTexture("ui/roleicons/"..head..".png");

			-- 	if buddyDetail.headurl and buddyDetail.headurl ~= "" then
			-- 		local cacheFilePath = friendservice.downloadThumbnailRoot..GetCacheFileNameFromUrl(buddyDetail.headurl);
			-- 		DownloadThumbnail({buddyDetail.headurl}, cacheFilePath, headIcon:GetName());
			-- 	end
			-- end

			-- 名字
			local nameObj = getglobal(ArchiveName.."Name");
			nameObj:SetText(buddyDetail.name);

			--迷你号
			local uinObj = getglobal(ArchiveName.."Mini");
			uinObj:SetText(buddyDetail.uin);

			--分享按钮:使可点击
			local shareBtnName = ArchiveName.."ShareBtn";
			local shareBtnObj = getglobal(shareBtnName);
			local shareBtnNarmal = getglobal(shareBtnName.."Normal");
			local shareBtnPushed = getglobal(shareBtnName.."PushedBG");
			shareBtnObj:Enable();
			shareBtnNarmal:SetGray(false);
			shareBtnPushed:SetGray(false);
		else
			ArchiveObj:Hide();
		end

		--滑动窗口高
		if totalHeight > 440 then
			local plane = getglobal(planeName);
			plane:SetSize(plane:GetWidth(), totalHeight);
		end
	end
end

--分享地图按钮
function MiniWorksShareMapArchiveTemplateShareBtn_OnClick()
	--local clientID = this:GetParentFrame():GetClientID();

	--好友uin
	local parentObj = this:GetParentFrame();
	local parentName = parentObj:GetName();
	local uinObj = getglobal(parentName.."Mini");
	local frientUin = uinObj:GetText();

	--发消息给好友
	local msg = "ShareMap,wid="..MiniWorksMapShare_CurrentWid;
	Log("LLTODO:msg = "..msg);
	ReqSendShareMapMessage(AccountManager:getUin(), frientUin, msg, RespSendShareMapMessage_UIHandle, parentObj);
end

--发分享地图消息给好友,参考函数:ReqSendChatMessage().
function ReqSendShareMapMessage(src_uin, des_uin, text, callback, userdata)
	print("ReqSendShareMapMessage");

	local url = CreateFriendRequest("/server/friend")
					:addparam("cmd", "send_chat_msg")
					:addparam("des_uin", des_uin)
					:addparam("msg", text, true)
					:addparam("src_uin", src_uin)
					:finish();

	local data = {
		src_uin = src_uin,
		des_uin = des_uin,
		text = text,

		--新增回调函数和用户参数
		_callback = callback;
		_userdata = userdata;
	};

	getglobal("LoadLoopFrame"):Show();
	ns_http.func.rpc_string_raw(url, RespSendShareMapMessage, data);
end

--发送地图消息完成的回调,参考函数:RespSendChatMessage();
function RespSendShareMapMessage(retstr, data)
	getglobal("LoadLoopFrame"):Hide();

	print("RespSendShareMapMessage");
	Log("RespSendShareMapMessage");

	local ret = JSON:decode(retstr);
	var_dump(ret);

	if ret and ret.result == 0 then
		Log("Successful!!!");
		local msg = {
			uin = data.src_uin,
			text = data.text,
			time = tonumber(ret.send_time),
		};

		friendservice.myfriendsLastReadTimes[data.des_uin] = msg.time;  --自己发出去的消息是已读的
		AddChatMessage(data.des_uin, msg);
		NeedUpdateChatMessages = true;
		friendservice.save();

		--成功回调处理
		Log("11111");
		if data and data._callback and data._userdata then
			Log("Callback!!!");
			data._callback(data._userdata);
		end
	else
		Log("Error!!!");
		if ret then
			ShowGameTips(GetS(4736).."("..ret.result..")", 3);
		else
			ShowGameTips(GetS(4736), 3);
		end
	end
end

--发送成功回调处理, 处理UI.
function RespSendShareMapMessage_UIHandle(data)
	--data:条目的对象
	if data then
		local shareBtnName = data:GetName().."ShareBtn";
		local shareBtnObj = getglobal(shareBtnName);
		local shareBtnNarmal = getglobal(shareBtnName.."Normal");
		local shareBtnPushed = getglobal(shareBtnName.."PushedBG");

		--使不能重复点击
		shareBtnObj:Disable();
		shareBtnNarmal:SetGray(true);
		shareBtnPushed:SetGray(true);
	end
end

--订阅/取消订阅按钮
function MiniWorksArchiveInfoFrameTopTakeBtn_OnClick(index)
	local uin = getShortUin(ArchiveWorldDesc.realowneruin);
	TakeOrCancleSubscribeCommonHandle(index, uin);
end

--LLDO:点击模型中间小块区域, 跳转商城
function LobbyFrameViewJumpStore_OnClick()
	Log("LobbyFrameViewJumpStore_OnClick:");
	getglobal("LobbyFrame"):Hide();
	NewStoreFrameSkin_OpenMySkin(2);
end

--全局变量保存翻译的信息
local m_MapIntroduceTranslateParam = {
	-- 结构示例
	-- [204507528] = {
	-- 	originalName = "";
	-- 	originalInfo = "";
	-- 	translatedName = "";
	-- 	translateInfo = "";
	-- 	bIsShowOriginal = true;	--当前显示的是原文.
	-- },
};

--翻译地图介绍和地图名
function MapIntroduceTranslateBtn()
	Log("MapIntroduceTranslateBtn:");

	local nameObj = getglobal("MiniWorksMapCommentBoxIntroduceMapName");

	local infoObj = getglobal("MiniWorksMapCommentBoxIntroduceInfo");
	local uin = tonumber(getglobal("MiniWorksArchiveInfoFrameTopMini"):GetText()) or 0;	

	if 0 ~= uin then
		local param = m_MapIntroduceTranslateParam[uin];

		if param then
			--已存在, 直接用
			Log("translate:111:");
		else
			Log("translate:222:");
			local mapName = nameObj:GetText();		--地图名
			local mapinfo = infoObj:GetText();		--地图描述

			local name, srcLang = Google_Language_Translate(mapName, get_game_lang_str());
			local info, srcLang = Google_Language_Translate(mapinfo, get_game_lang_str());
			Log("translate: name = " .. name .. ", info" .. info);

			m_MapIntroduceTranslateParam[uin] = {
				originalName = mapName,
				originalInfo = mapinfo,
				translatedName = name,
				translatedInfo = info,
				bIsShowOriginal = true,
			};
		end

		if m_MapIntroduceTranslateParam[uin] then
			Log("translate:333:");
			local param = m_MapIntroduceTranslateParam[uin];

			var_dump(param);

			if param.bIsShowOriginal == true then
				--当前是原文, 需要显示译文
				Log("translate:444:");
				param.bIsShowOriginal = false;
				nameObj:SetText(param.translatedName);
				infoObj:SetText(param.translatedInfo);
			else
				Log("translate:555:");
				param.bIsShowOriginal = true;
				nameObj:SetText(param.originalName);
				infoObj:SetText(param.originalInfo);
			end
		end
	end
end

--删除旧的翻译信息
function MapIntroduceDeleteOldTranslation(uin)
	if m_MapIntroduceTranslateParam[uin] then
		m_MapIntroduceTranslateParam[uin] = nil;
		m_MapIntroduceTranslateParam[uin] = {};
	end
end

--根据地图的'owid'进入地图详情页
function ShowMiniWorksMapDetailByMapID(owid)
	Log("ShowMiniWorksMapDetailByMapID");
	ClientMgr:testForLogcat("ShowMiniWorksMapDetailByMapID: owid = " .. tostring(owid));
	if owid then
		Log("ShowMiniWorksMapDetailByMapID: owid = " .. owid);
		ReqMapInfo({owid}, RespShowMiniWorksMapDetailByMapID);
	end
end

function RespShowMiniWorksMapDetailByMapID(maps)
	Log("RespShowMiniWorksMapDetailByMapID:");
	if maps and #maps > 0 then
		Log("ByMapID: 111");
		var_dump(maps);
		local map = maps[1];

		if getglobal("RoomFrame"):IsShown() then
			--联机大厅, 需要判断地图是否设置了仅自己可见
			if map.open == 2 then
				--仅自己可见
				ShowGameTips(GetS(9170));	--该地图未上传或不开放下载
			else
				ShowMiniWorksMapDetail(map);
			end
		else
			ShowMiniWorksMapDetail(map);
		end
	else
		--没有上传地图
		ShowGameTips(GetS(9170));	--该地图未上传或不开放下载
	end
end
---------------------------------------------LLTODO:新地图详情页end----------------------------------------
