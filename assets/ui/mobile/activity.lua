
local LoginRewardListMaxNum = 7;
local ActivityRewardListMaxNum = 30;
ShareGetMiniBeanType = 0;	--分享迷你豆活动的类型 1为普通类型 2为双倍 3为春节

local t_ActivityTypeBtnList = {
	{Name="Zhishu201803Btn",      StringId=944,  FrameName="ActivityFrameZhishu201803"},      --三周年公益活动(version zhishu201803配置)

	{Name="LoginRewardBtn",       StringId=3141, FrameName="ActivityFrameLoginReward"},       --登录奖励     (一定显示)
	{Name="GetMiniBeanRewardBtn", StringId=3143, FrameName="ActivityFrameGetMiniBeanReward"}, --分享得迷你豆 ("Share" 改成 get_minibean_no_apiids 配置 )
	{Name="ActivityRewardBtn",    StringId=794,  FrameName="ActivityFrameActivityReward"},    --官方版本活动 (官方和cps版本)
	{Name="ShareReservationBtn",  StringId=868,  FrameName="ActivityFrameShareReservation"},  --ios分享 (SR_invite_no_apiids配置)
	{Name="FriendRecallBtn",      StringId=941,  FrameName="ActivityFrameFriendRecall"}, --好友召回(friend_recall_no_apiids配置)
	{Name="MiniTreasuryBtn",      StringId=941,  FrameName="ActivityFrameTreasury"}, --2018国庆迷你宝库活动

	--{Name="AchievementRewardBtn", StringId=3145, FrameName=""},   	--已未使用
	{Name="ActivationCodeRewardBtn", StringId=273, FrameName="ActivityFrameActivationCode"},  --cdkey 策划要求放在最下
}


function ActivityFrame_OnLoad()
	for i=1, #(t_ActivityTypeBtnList) do
		local name = getglobal(t_ActivityTypeBtnList[i].Name.."Name");
		if t_ActivityTypeBtnList[i].Name == "MiniTreasuryBtn" then 
			
		else 
			name:SetText(GetS(t_ActivityTypeBtnList[i].StringId));
		end
	end

	this:RegisterEvent("GIE_SHARE_GIFT_INFO");
end

function ActivityFrame_OnEvent()
	if arg1 == "GIE_SHARE_GIFT_INFO" then
		if getglobal("LoadLoopFrame"):IsShown() then
			getglobal("LoadLoopFrame"):Hide();
		end
		local ge 		= GameEventQue:getCurEvent();
		local multiple		= ge.body.sharegiftinfo.multiple;

		if not getglobal("ActivityFrame"):IsShown() then
			ShareGetMiniBeanType = multiple;
		elseif getglobal("GetMiniBeanRewardBtnChecked"):IsShown() then
			local result 		= ge.body.sharegiftinfo.result;
			local dayTimes  	= ge.body.sharegiftinfo.dayTimes;
			local dayGetTimes  	= ge.body.sharegiftinfo.dayGetTimes;
			local weekGetTimes  	= ge.body.sharegiftinfo.weekGetTimes;
			local miniBean		= ge.body.sharegiftinfo.miniBean;
			local dayGetMax		= ge.body.sharegiftinfo.dayGetMax;

			UpdateGetMiniBeanReward(result, dayTimes, dayGetTimes, weekGetTimes, miniBean, multiple, dayGetMax);
		end
	end
end

local t_SlidingFrame = { "EnchantRandomBox", "EnchantTopBox", "EnchantBottomBox", "AchievementIconInfo",
			"MiniProductBox", "CreateBox", "NormalProductBox", "FurnaceStuffBox",
			"FurnaceFuelBox", "WaitRepairBox", "RepairStuffBox", "RoomRoomBox", "CreateRoomArchiveBox",
			"StorageLeftBox", "StorageRightBox", "PropBox", "StashBox", "MiniCoinBox", "ArchiveBox",
			}

function SetSlidingFrameState(state)
	for i=1, #(t_SlidingFrame) do
		local slidingFrame = getglobal(t_SlidingFrame[i]);
		if  slidingFrame and slidingFrame.setDealMsg then
			slidingFrame:setDealMsg(state);
		else
			Log("ERROR: can not find " .. t_SlidingFrame[i] )
			MessageBox(5, "ERROR: t_SlidingFrame not find " .. t_SlidingFrame[i] )
		end
	end
end


--if ClientMgr:getVersionParamInt("Share", 1) == 1 then
--GetMiniBeanRewardBtn
--用get_minibean_no_apiids来替换掉xml版本的配置
function getLuaFlagForShare()
	if  ns_advert and ns_advert.server_config and ns_advert.server_config.web and ns_advert.server_config.web.get_minibean_no_apiids then
		local finder_ = ClientMgr:getApiId();
		local ret     = string.find( ',' .. ns_advert.server_config.web.get_minibean_no_apiids .. ',',  ',' .. finder_ .. ',' );   --禁止列表
		if  ret then
			return false
		else
			return true
		end
	end
	return false
end


function ActivityFrame_OnShow()

	getglobal("ActivityFrameACTBtn"):Checked();
	getglobal("ActivityFrameACTBtn"):Disable();

	UpdateMarketActivityGNBtnRedTag();

	SetArchiveDealMsg(false);
	SetSlidingFrameState(false);
	
	
	UpdateActivityBtnRedTag();
	if  getLuaFlagForShare() then
		getglobal("GetMiniBeanRewardBtn"):Show();
		if ShareGetMiniBeanType >= 2 then	--春节活动
			local tagBkg		= getglobal("GetMiniBeanRewardBtnTagBkg");
			local tag		= getglobal("GetMiniBeanRewardBtnTag");

			tagBkg:Show();
			tag:Show();
			if ShareGetMiniBeanType == 2 then
				tag:SetText(GetS(792));
			else
				tag:SetText(GetS(3556));
			end
		end
	else
		getglobal("GetMiniBeanRewardBtn"):Hide();
	end


	--Zhishu201803Btn 三周年植树 version里配置
	if  check_apiid_ver_conditions( ns_version.zhishu201803_btn, false ) then
		getglobal("Zhishu201803Btn"):Show();
		local tagBkg	= getglobal("Zhishu201803BtnTagBkg");
		local tag		= getglobal("Zhishu201803BtnTag");
		tag:SetText(GetS(966));
		tagBkg:Show();
		tag:Show();
		ActivitBtnFunc("Zhishu201803Btn");
	else
		getglobal("Zhishu201803Btn"):Hide();
		ActivitBtnFunc("LoginRewardBtn");		--默认打开登录奖励界面
	end


	if  ns_advert and ns_advert.server_config and ns_advert.server_config.web and ns_advert.server_config.web.SR_invite_no_apiids then
		local finder_ = ClientMgr:getApiId();
		local ret     = string.find( ',' .. ns_advert.server_config.web.SR_invite_no_apiids .. ',',  ',' .. finder_ .. ',' );   --禁止列表
		if  ret then
			getglobal("ShareReservationBtn"):Hide();
		else
			getglobal("ShareReservationBtn"):Show();
			local tagBkg	= getglobal("ShareReservationBtnTagBkg");
			local tag		= getglobal("ShareReservationBtnTag");
			tag:SetText(GetS(893));
			tagBkg:Show();
			tag:Show();
		end
	else
		getglobal("ShareReservationBtn"):Hide();
	end


	--邀请ios
	if  ns_advert and ns_advert.server_config and ns_advert.server_config.web and ns_advert.server_config.web.SR_invite_no_apiids then
		local finder_ = ClientMgr:getApiId();
		local ret     = string.find( ',' .. ns_advert.server_config.web.SR_invite_no_apiids .. ',',  ',' .. finder_ .. ',' );   --禁止列表
		if  ret then
			getglobal("ShareReservationBtn"):Hide();
		else
			getglobal("ShareReservationBtn"):Show();
			local tagBkg	= getglobal("ShareReservationBtnTagBkg");
			local tag		= getglobal("ShareReservationBtnTag");
			tag:SetText(GetS(893));
			tagBkg:Show();
			tag:Show();
		end
	else
		getglobal("ShareReservationBtn"):Hide();
	end

	--好友召回
	if  ns_advert and ns_advert.server_config and ns_advert.server_config.web and ns_advert.server_config.web.friend_recall_no_apiids then
		local finder_ = ClientMgr:getApiId();
		local ret     = string.find( ',' .. ns_advert.server_config.web.friend_recall_no_apiids .. ',',  ',' .. finder_ .. ',' );   --禁止列表
		if  ret then
			getglobal("FriendRecallBtn"):Hide();
		else
			getglobal("FriendRecallBtn"):Show();
		end
	else
		getglobal("FriendRecallBtn"):Hide();
	end

		

	if ns_ma.ext_gift ~= false then 
		getglobal("MiniTreasuryBtnName"):SetText(ns_ma.ext_gift.guoqing201810.title);
		getglobal("MiniTreasuryBtn"):Show();
	else
		getglobal("MiniTreasuryBtn"):Hide();
	end


	if AccountManager:getAccountData():isActivity() then
		if ClientMgr:getApiId() == 1 or IsMiniCps(ClientMgr:getApiId()) then
			getglobal("ActivityRewardBtn"):Show();
		else
			getglobal("ActivityRewardBtn"):Hide();   --非官方版本不显示
		end
	else
		getglobal("ActivityRewardBtn"):Hide();
	end

	--激活码礼包
	if not ClientMgr:isActivationCodeRewardEnabled() then
		getglobal("ActivationCodeRewardBtn"):Hide();
	end


	--活动大分类按钮序列
	local hacActivityNum = 0;
	for i=1, #t_ActivityTypeBtnList do
		local btn_name_ = t_ActivityTypeBtnList[i].Name
		if  getglobal( btn_name_ ):IsShown() then
			if  i==1 then
				--首位置是Zhishu201803Btn，不用偏移位置
			else
				getglobal( btn_name_):SetPoint("center", "Zhishu201803Btn", "center", 0, 90*hacActivityNum);
			end
			hacActivityNum = hacActivityNum+1;
		end
	end


	if hacActivityNum < 6 then
		getglobal("RewardTypeBoxPlane"):SetSize(255, 448);
	else
		local height = (hacActivityNum-5) * 90 + 448
		getglobal("RewardTypeBoxPlane"):SetSize(255, height);
	end

	if  ClientCurGame:isInGame() then
		if not getglobal("ActivityFrame"):IsReshow() then
			ClientCurGame:setOperateUI(true);
		end
	end
end


function ActivityFrame_OnHide()
	if SetArchiveDealMsg then     --调试UI容错
		SetArchiveDealMsg(true);
		SetSlidingFrameState(true)
		HideAllActivitBtnCheck();
	end

	if  ClientCurGame:isInGame() then
		if not getglobal("ActivityFrame"):IsRehide() then
	   		ClientCurGame:setOperateUI(false);
		end
	end
end



function UpdateActivityBtnRedTag()

	--植树活动
	if  check_apiid_ver_conditions( ns_version.zhishu201803_btn, false ) then
		if 	NeedRemindZhishu() then
			getglobal("Zhishu201803BtnRedTag"):Show();
		else
			getglobal("Zhishu201803BtnRedTag"):Hide();
		end
	end

	--LoginRewardBtn
	local signInType = 1;
	local firstSevenDayGift = AccountManager:getAccountData():getFirstSeventDayGift();
	local firstSevenDayTimeGift = AccountManager:getAccountData():getFirstSeventDayTimeGift();
	local seventDayGiftFlag = AccountManager:getAccountData():getSevenDayGiftFlag();
	if not AccountManager:isSameWeek(firstSevenDayTimeGift, AccountManager:getSvrTime()) then
		seventDayGiftFlag = 0;
	end
	if firstSevenDayGift >= 7 then
		signInType = 2;
		if AccountManager:isSameDay(firstSevenDayTimeGift, AccountManager:getSvrTime()) and seventDayGiftFlag == 0 then
			signInType = 1;
		end
	end

	Log( "firstSevenDayGift=" .. firstSevenDayGift );
	Log( "firstSevenDayTimeGift=" .. firstSevenDayTimeGift );
	Log( "seventDayGiftFlag=" .. seventDayGiftFlag );
	Log( "signInType=" .. signInType );


	getglobal("LoginRewardBtnRedTag"):Hide();
	for i=1, LoginRewardListMaxNum do
		local signInDef = DefMgr:getSignInDef(signInType, i);
		if signInDef ~= nil then
			if signInType == 2 then
				--local whatDay = tonumber(os.date("%w", os.time()));
				--LLTODO:
				local whatDay = 1;
				if true then
					whatDay = (math.floor(AccountManager:get_time_since_create() / (24 * 60 * 60))) % 7;
				else
					whatDay = tonumber(os.date("%w", AccountManager:getSvrTime()));
				end

				if whatDay == 0 then whatDay = 7 end
				if whatDay == i and true and AccountManager:check_login_reward() then	--AccountManager:check_login_reward(); not bitband(seventDayGiftFlag, i)
					getglobal("LoginRewardBtnRedTag"):Show();
				end
			elseif signInType == 1 then
				if i == firstSevenDayGift+1 and not AccountManager:isSameDay(firstSevenDayTimeGift, AccountManager:getSvrTime()) then
					getglobal("LoginRewardBtnRedTag"):Show();
				end
			end
		end
	end

	--GetMiniBeanRewardBtn
	getglobal("GetMiniBeanRewardBtnRedTag"):Hide();
	if not AccountManager:getNoviceGuideState("sharelink") and getLuaFlagForShare() then
		getglobal("GetMiniBeanRewardBtnRedTag"):Show();
	end

	--ActivityRewardBtn
	getglobal("ActivityRewardBtnRedTag"):Hide();
	local activityGiftTime = AccountManager:getAccountData():getActivityGiftTime();
	local activityGift = AccountManager:getAccountData():getActivityGift();
	for i=1, ActivityRewardListMaxNum do
		if i == activityGift and not AccountManager:isSameDay(activityGiftTime, AccountManager:getSvrTime()) then
			getglobal("ActivityRewardBtnRedTag"):Show();
		end
	end

	--迷你宝库
	TreasuryFrame_dataSort(); ----排序
	if isTreasuryCanExchange() then
		getglobal("MiniTreasuryBtnRedTag"):Show();
	else
		getglobal("MiniTreasuryBtnRedTag"):Hide();
	end

	--[[
	if not AccountManager:getNoviceGuideState("nationalgift") then
		getglobal("ActivityRewardBtnRedTag"):Show();
	end
	]]
end

function ActivityFrameCloseBtn_OnClick()
	getglobal("ActivityFrame"):Hide();
	ns_td_exposure_click.report_all();
end

function ActivityBtnTemplate_OnClick()
	local btnName = this:GetName();
	local checked = getglobal(btnName.."Checked");
	if not checked:IsShown() then
		ActivitBtnFunc(btnName);
	end
end

function ActivitBtnFunc(btnName)
	HideAllActivitBtnCheck();
	local checked = getglobal(btnName.."Checked");
	checked:Show();

	local td_id_ = 0

	if string.find(btnName, "LoginReward") then	--登录奖励
		td_id_ = 1;
		getglobal("ActivityFrameLoginReward"):Show();
	elseif string.find(btnName, "GetMiniBeanRewardBtn") then	--分享奖励
		td_id_ = 2;
		AccountManager:requestShareGiftInfo();
		getglobal("LoadLoopFrame"):Show();
		if not AccountManager:getNoviceGuideState("sharelink") then
			getglobal("GetMiniBeanRewardBtnRedTag"):Hide();
			AccountManager:setNoviceGuideState("sharelink", true);
			UpdateActivityGNBtnRedTag();
		end
	elseif string.find(btnName, "Zhishu201803Btn") then		--植树201803公益
		td_id_ = 3;
		getglobal("ActivityFrameZhishu201803"):Show();
	elseif string.find(btnName, "ActivityRewardBtn") then		--活动奖励
		td_id_ = 4;
		getglobal("ActivityFrameActivityReward"):Show();
		--[[
		if not AccountManager:getNoviceGuideState("nationalgift") then
			getglobal("ActivityRewardBtnRedTag"):Hide();
			AccountManager:setNoviceGuideState("nationalgift", true);
			UpdateActivityGNBtnRedTag();
		end
		]]
	elseif string.find(btnName, "ShareReservationBtn") then		--ios分享
		td_id_ = 5;
		getglobal("ActivityFrameShareReservation"):Show();

	elseif string.find(btnName, "FriendRecallBtn") then		    --好友召回
		td_id_ = 6;
		getglobal("ActivityFrameFriendRecall"):Show();

	elseif string.find(btnName, "ActivationCodeRewardBtn") then
		td_id_ = 7;
		getglobal("ActivityFrameActivationCode"):Show();

	elseif string.find(btnName, "MiniTreasuryBtn") then
		td_id_ = 8;
		getglobal("ActivityFrameTreasury"):Show();
	end

	if  td_id_ > 0 then
		ns_td_exposure_click.add( 1501, td_id_ )   	--活动曝光点击上报
	end

end

function HideAllActivitBtnCheck()
	for i=1, #(t_ActivityTypeBtnList) do
		local checked = getglobal(t_ActivityTypeBtnList[i].Name.."Checked");
		checked:Hide();
		local frameName = t_ActivityTypeBtnList[i].FrameName;
		if frameName ~= "" then
			local frame = getglobal(frameName);
			frame:Hide();
		end
	end
end


--------------------------------------------LoginReward-----------------------------------------------
function LoginReward_OnLoad()
	for i=1, LoginRewardListMaxNum do
		local loginReward = getglobal("LoginReward"..i);
		loginReward:SetPoint("left", "LoginRewardBoxPlane", "left", (i-1)*188, 0);
	end
	this:setUpdateTime(0.1);
	this:RegisterEvent("GE_SIGNIN_CHANGE");
end

function LoginReward_OnEvent()
	if arg1 == "GE_SIGNIN_CHANGE" then
		UpdateActivityGNBtnRedTag();
		if getglobal("ActivityFrameLoginReward"):IsShown() then
			UpdateLoginRewardList();
		end
	end
end

function LoginReward_OnUpdate()
	--[[
	local leftArrow = getglobal("ActivityFrameLoginRewardLeftArrow");
	local rightArrow = getglobal("ActivityFrameLoginRewardRightArrow");
	local sliding = getglobal("LoginRewardBox");
	if sliding:getCanMoveLeftDistance() > 0 then
		leftArrow:Show();
	else
		leftArrow:Hide();
	end
	if sliding:getCanMoveRightDistance() > 0 then
		rightArrow:Show();
	else
		rightArrow:Hide();
	end
	--]]
end

function LoginReward_OnShow()
	getglobal("ActivityFrameLoginRewardAdTips"):SetText(GetS(3159), 98, 65, 48);
	UpdateLoginRewardList();
end

local t_DayStringId = {
			[1] = {3146, 3147, 3148, 3149, 3150, 3151, 3152},
			[2] = {3166, 3167, 3168, 3169, 3170, 3171, 3172},
			[3] = {796, 797, 798, 799, 800, 801, 802, 803, 804, 805, 911, 912, 913, 914, 915, 916, 917, 918, 919, 920, 921, 922, 923, 924, 925, 926, 927, 928, 929, 930 },
			}
local t_DayStringStatistics = {
				[1] = {"第一天", "第二天", "第三天", "第四天", "第五天", "第六天", "第七天"},
				[2] = {"星期一", "星期二", "星期三", "星期四", "星期五", "星期六", "星期日"},
				[3] = {"一天", "二天", "三天", "四天", "五天", "六天", "七天", "八天", "九天", "十天", "十一天", "十二天", "十三天", "十四天", "十五天", "十六天", "十七天", "十八天", "十九天", "二十天", "二十一", "二十二", "二十三", "二十四", "二十五", "二十六", "二十七", "二十八", "二十九", "三十天" },
				}

function UpdateActivityGNBtnRedTag()

	if AccountManager.get_time_since_create == nil then
	   return;
	end

	local signInType = 1;
	local firstSevenDayGift = AccountManager:getAccountData():getFirstSeventDayGift();
	local firstSevenDayTimeGift = AccountManager:getAccountData():getFirstSeventDayTimeGift();
	local seventDayGiftFlag = AccountManager:getAccountData():getSevenDayGiftFlag();
	if not AccountManager:isSameWeek(firstSevenDayTimeGift, AccountManager:getSvrTime()) then
		seventDayGiftFlag = 0;
	end
	if firstSevenDayGift >= 7 then
		signInType = 2;
		if AccountManager:isSameDay(firstSevenDayTimeGift, AccountManager:getSvrTime()) and seventDayGiftFlag == 0 then
			signInType = 1;
		end
	end

	ns_ma.activity_has_gift = false;

	--植树活动
	if  check_apiid_ver_conditions( ns_version.zhishu201803_btn, false ) then
		if  NeedRemindZhishu() then
			ns_ma.activity_has_gift = true;
		end
	end
	
	
	for i=1, LoginRewardListMaxNum do
		local signInDef = DefMgr:getSignInDef(signInType, i);
		if signInDef ~= nil then
			if signInType == 2 then
				--local whatDay = tonumber(os.date("%w", os.time()));
				--LLTODO:
				local whatDay = 1;
				if true then
					whatDay = (math.floor(AccountManager:get_time_since_create() / (24 * 60 * 60))) % 7
				else
					whatDay = tonumber(os.date("%w", AccountManager:getSvrTime()))
				end

				if whatDay == 0 then whatDay = 7 end
				if whatDay == i and true and AccountManager:check_login_reward() then	--暂时屏蔽外网,AccountManager:check_login_reward();  not bitband(seventDayGiftFlag, i)
					ns_ma.activity_has_gift = true;
				end
			elseif signInType == 1 then
				if i == firstSevenDayGift+1 and not AccountManager:isSameDay(firstSevenDayTimeGift, AccountManager:getSvrTime()) then
					ns_ma.activity_has_gift = true;
				end
			end
		end
	end

	if not AccountManager:getNoviceGuideState("sharelink") and getLuaFlagForShare() then
		ns_ma.activity_has_gift = true;
	end

	local activityGiftTime = AccountManager:getAccountData():getActivityGiftTime();
	local activityGift = AccountManager:getAccountData():getActivityGift();
	for i=1, ActivityRewardListMaxNum do
		if i == activityGift and not AccountManager:isSameDay(activityGiftTime, AccountManager:getSvrTime()) then
			if ClientMgr:getApiId() == 1 then
				ns_ma.activity_has_gift = true;
			end
		end
	end

	UpdateMarketActivityGNBtnRedTag();
end

function UpdateLoginRewardList()

	if AccountManager.get_time_since_create == nil then
	   return;
	end

	getglobal("LoginRewardBox"):resetOffsetPos();

	local signInType = 1;
	local firstSevenDayGift = AccountManager:getAccountData():getFirstSeventDayGift();
	local firstSevenDayTimeGift = AccountManager:getAccountData():getFirstSeventDayTimeGift();
	local seventDayGiftFlag = AccountManager:getAccountData():getSevenDayGiftFlag();
	if true and not AccountManager:isSameWeek(firstSevenDayTimeGift, AccountManager:get_time_since_create()) then
		seventDayGiftFlag = 0;
	end

	if firstSevenDayGift >= 7 then
		signInType = 2;
		if true and AccountManager:isSameDay(firstSevenDayTimeGift, AccountManager:get_time_since_create()) and seventDayGiftFlag == 0 then
			signInType = 1;
		end
	end


	if getglobal("ActivityFrameLoginReward"):IsShown() then
		if signInType == 1 then		--第一周
			getglobal("ActivityFrameLoginRewardAdBkg"):Show();
			getglobal("ActivityFrameLoginRewardAdHead"):Show();
			getglobal("ActivityFrameLoginRewardAdTips"):Show();
		else				--每周
			getglobal("ActivityFrameLoginRewardAdBkg"):Hide();
			getglobal("ActivityFrameLoginRewardAdHead"):Hide();
			getglobal("ActivityFrameLoginRewardAdTips"):Hide();
		end
	end

	Log( "UpdateLoginRewardList signInType=" .. signInType );

	local showNum = 1;
	for i=1, LoginRewardListMaxNum do
		local signInDef = DefMgr:getSignInDef(signInType, i);
		if signInDef ~= nil then
			local loginReward = getglobal("LoginReward"..i);
			local dayFont = getglobal(loginReward:GetName().."Day");
			local name = getglobal(loginReward:GetName().."Name");
			local iconBtn = getglobal(loginReward:GetName().."IconBtn");
			local icon = getglobal(loginReward:GetName().."IconBtnIcon");
			local iconBkg1 = getglobal(loginReward:GetName().."IconBtnIconBkg1");
			local iconBkg2 = getglobal(loginReward:GetName().."IconBtnIconBkg2");
			local getBtn = getglobal(loginReward:GetName().."GetBtn");
			local getBtnNormal = getglobal(loginReward:GetName().."GetBtnNormal");
			local getBtnName = getglobal(loginReward:GetName().."GetBtnName");

			local getBtnBkg = getglobal(loginReward:GetName().."Bkg");


			dayFont:SetText(GetS(t_DayStringId[signInType][i]));
			local itemDef = DefMgr:getItemDef(signInDef.RewardID);
			if itemDef ~= nil then
				name:SetText(itemDef.Name.."×"..signInDef.RewardNum);
			end
			SetItemIcon(icon, signInDef.RewardID);
			iconBtn:SetClientUserData(0, signInDef.RewardID);
			getBtn:SetClientUserData(0, signInDef.RewardID);
			getBtn:SetClientUserData(1, signInDef.RewardNum);
			getBtn:SetClientString(signInDef.RewardTips);

			--Log("XXXX:AccountManager:get_time_since_create()="..AccountManager:get_time_since_create());

			if signInType == 2 then
				--local whatDay = tonumber(os.date("%w", os.time()));
				--LLTODO:
				local whatDay = 1;
				if true then
					whatDay = (math.floor(AccountManager:get_time_since_create() / (24 * 60 * 60)) + 1) % 7;
				else
					whatDay = tonumber(os.date("%w", AccountManager:getSvrTime()));
				end

				if whatDay == 0 then whatDay = 7 end
				showNum = whatDay;
				if whatDay < i then		--还没到日期
				--	iconBkg1:Show();
				--	iconBkg2:Hide();
					getBtn:Disable();
					getBtnName:SetText(GetS(3153));
					getBtnName:SetTextColor( 118, 96, 64 );
					getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
					getBtnNormal:SetTexUV("dljl_ylq01.png");
					getBtnBkg:SetTexUV("dljl_mrdd_diban02.png");

				else
					if true and not AccountManager:check_login_reward() then --已经领取,bitband(seventDayGiftFlag, i),AccountManager:check_login_reward()
					--	iconBkg1:Hide();
					--	iconBkg2:Hide();
						getBtn:Disable();
						getBtnName:SetTextColor( 118, 96, 64 );
						getBtnName:SetText(DefMgr:getStringDef(3411));
						getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
						getBtnNormal:SetTexUV("dljl_ylq01.png");

						getBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
						getBtnBkg:SetTexUV("dljl_mrdd_diban01.png");

					else
						if whatDay == i then		--可以领取
						--	iconBkg1:Hide();
						--	iconBkg2:Show();
							getBtn:Enable();
							getBtnNormal:SetGray(false);
							getBtnName:SetText(GetS(3154));

							getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
							getBtnNormal:SetTexUV("dljl_btn01.png");
							getBtnName:SetTextColor( 10, 80, 10 );

							getBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
							getBtnBkg:SetTexUV("dljl_mrdd_diban02.png");
						else				--未领取
						--	iconBkg1:Hide();
						--	iconBkg2:Hide();
							getBtn:Disable();

							getBtnName:SetTextColor( 118, 96, 64 );
							getBtnName:SetText(DefMgr:getStringDef(3411));
							getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
							getBtnNormal:SetTexUV("dljl_ylq01.png");

							getBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
							getBtnBkg:SetTexUV("dljl_mrdd_diban01.png");

						end
					end
				end
			elseif signInType == 1 then

				Log( "UpdateLoginRewardList firstSevenDayGift=" .. firstSevenDayGift .. "/" .. i );

				if i <= firstSevenDayGift then	--已领取
				--	iconBkg1:Hide();
				--	iconBkg2:Hide();
					getBtn:Disable();
					getBtnName:SetText(DefMgr:getStringDef(3411));
					getBtnName:SetTextColor( 118, 96, 64 );
					getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
					getBtnNormal:SetTexUV("dljl_ylq01.png");

					getBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
					getBtnBkg:SetTexUV("dljl_mrdd_diban01.png");

				else
					--Log( "UpdateLoginRewardList firstSevenDayTimeGift=" .. firstSevenDayTimeGift .. "/" .. os.time() .. "/" .. AccountManager:getSvrTime() );

					if AccountManager:isSameDay(firstSevenDayTimeGift, AccountManager:getSvrTime() ) then --今天的已经领取了
					--	iconBkg1:Show();
					--	iconBkg2:Hide();
						getBtn:Disable();
						showNum = firstSevenDayGift;
						getBtnName:SetText(GetS(3153));
						getBtnName:SetTextColor( 118, 96, 64 );
						getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
						getBtnNormal:SetTexUV("dljl_ylq01.png");
						getBtnBkg:SetTexUV("dljl_mrdd_diban02.png");

					else
						if i == firstSevenDayGift + 1 then	--今天的可领取
						--	iconBkg1:Hide();
						--	iconBkg2:Show();
							getBtn:Enable();
							getBtnNormal:SetGray(false);
							getBtnName:SetText(GetS(3154));
							showNum = firstSevenDayGift + 1;

							getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
							getBtnNormal:SetTexUV("dljl_btn01.png");
							getBtnName:SetTextColor( 10, 80, 10 );
						else					--之后的尽请期待
						--	iconBkg1:Show();
						--	iconBkg2:Hide();
							getBtn:Disable();
							getBtnName:SetText(GetS(3153));
							getBtnName:SetTextColor( 118, 96, 64 );
							getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
							getBtnNormal:SetTexUV("dljl_ylq01.png");
						end
					end
				end
			end
		end
	end

	if showNum >= 3 then
		--LLTODO:将可领取的显示在中间
		local nOffset = -(showNum - 2) * 188;
		getglobal("LoginRewardBoxPlane"):SetPoint("left", "LoginRewardBox", "left", nOffset, 0);
		getglobal("LoginRewardBox"):setCurOffsetX(nOffset);
	end
end

function LoginRewardBtnGetBtn_OnClick()
    local this = this
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end

	if string.find(this:GetName(), "LoginReward") then
		local itemId = this:GetClientUserData(0);
		
		--检查仓库是否已满--超出仓库容量，请清理之后再领取奖励



		local t_loginRewardId={};
		table.insert(t_loginRewardId,itemId);--登录领取迷你豆不提示仓库满
		if AccountManager.itemlist_can_add and not AccountManager:itemlist_can_add(t_loginRewardId) and itemId ~= 10000 then
			StashIsFullTips();
			return;
		end
		if AccountManager:getAccountData():notifyServerSignReward() ~= 0 then
			--ShowGameTips(DefMgr:getStringDef(282), 3);
		else
			local itemNum = this:GetClientUserData(1);
			local itemDesc = this:GetClientString();

			local itemDef = DefMgr:getItemDef(itemId);
			if itemDef ~= nil then
				local t_Items = {};
				table.insert(t_Items, {id=itemId, num=itemNum});
				SetGameRewardFrameInfo(GetS(3141), t_Items, itemDesc);

				--统计签到事件
				local signInType = 1;
				local firstSevenDayGift = AccountManager:getAccountData():getFirstSeventDayGift();
				local firstSevenDayTimeGift = AccountManager:getAccountData():getFirstSeventDayTimeGift();
				local seventDayGiftFlag = AccountManager:getAccountData():getSevenDayGiftFlag();
				if true and not AccountManager:isSameWeek(firstSevenDayTimeGift, AccountManager:get_time_since_create()) then
					seventDayGiftFlag = 0;
				end
				if firstSevenDayGift >= 7 then
					signInType = 2;
					if AccountManager:isSameDay(firstSevenDayTimeGift, AccountManager:getSvrTime()) and seventDayGiftFlag == 0 then
						signInType = 1;
					end
				end
				local idx = this:GetParentFrame():GetClientID();
				local content1 = t_DayStringStatistics[signInType][idx];
				ClientMgr:statisticsGameEvent("LoginSignEvent", "登录签到", content1, "签到获得", itemDef.Name);
			end


			if getglobal("LoginRewardBtnRedTag"):IsShown() then
				getglobal("LoginRewardBtnRedTag"):Hide();
			end

			UpdateActivityGNBtnRedTag();
		end
	elseif string.find(this:GetName(), "ActivityReward") then
		if AccountManager:getAccountData():notifyServerActivityReward() ~= 0 then
			--ShowGameTips(DefMgr:getStringDef(282), 3);
		else
			local itemId = this:GetClientUserData(0);
			local itemNum = this:GetClientUserData(1);
			local itemDesc = this:GetClientString();

			local itemDef = DefMgr:getItemDef(itemId);
			if itemDef ~= nil then
				local t_Items = {};
				table.insert(t_Items, {id=itemId, num=itemNum});
				SetGameRewardFrameInfo(GetS(806), t_Items, itemDesc);
			end
			if getglobal("ActivityRewardBtnRedTag"):IsShown() then
				getglobal("ActivityRewardBtnRedTag"):Hide();
			end

			UpdateActivityReward();
			UpdateActivityGNBtnRedTag();
		end
	end
end

function LoginRewardBtnIconBtn_MouseDownUpdate()
	if arg1 < 0.6 then return end

	local itemId = this:GetClientUserData(0);

	if itemId > 0 then	--星星不显示tips
		SetMTipsInfo(-1, this:GetName(), true, itemId);
	end
end

function LoginRewardBtnIconBtn_OnMouseUp()
	local MItemTipsFrame = getglobal("MItemTipsFrame");
	if MItemTipsFrame:IsShown() and IsLongPressTips then
		MItemTipsFrame:Hide();
	end
end

function LoginReward_LeftArrow()
end

function LoginReward_RightArrow()
end

----------------------------------------GetMiniBeanReward---------------------------------------------
local MiniBeanDayGetTimes;
local MiniBeanWeekGetTimes;
function UpdateGetMiniBeanReward(result, dayTimes, dayGetTimes, weekGetTimes, miniBean, multiple, dayGetMax)
	local todayFont 	= getglobal("ActivityFrameGetMiniBeanRewardToday");
	local weekFont 		= getglobal("ActivityFrameGetMiniBeanRewardWeek");
	local linkFont 		= getglobal("ActivityFrameGetMiniBeanRewardLink");
	local getBtn 		= getglobal("ActivityFrameGetMiniBeanRewardGetBtn");
	local getBtnNormal	= getglobal("ActivityFrameGetMiniBeanRewardGetBtnNormal");
	local beanNum		= getglobal("ActivityFrameGetMiniBeanRewardGetBtnNum");
	local tagBkg		= getglobal("ActivityFrameGetMiniBeanRewardGetBtnTagBkg");
	local tag		= getglobal("ActivityFrameGetMiniBeanRewardGetBtnTag");

	tagBkg:Hide();
	tag:Hide();
	beanNum:SetTextColor(255, 255, 255);

	MiniBeanDayGetTimes = dayGetTimes;
	MiniBeanWeekGetTimes = weekGetTimes;
	if result == 0 then	--拉取到分享信息
		local descTitle 	= getglobal("ActivityFrameGetMiniBeanRewardDescTitle");
		local descIcon 	= getglobal("ActivityFrameGetMiniBeanRewardDescIcon");
		local desc		= getglobal("ActivityFrameGetMiniBeanRewardDesc");
		local clickNumTitle	= getglobal("ActivityFrameGetMiniBeanRewardClickNumTitle");
		local clickNumBkg	= getglobal("ActivityFrameGetMiniBeanRewardClickNumBkg");
		local clickNum		= getglobal("ActivityFrameGetMiniBeanRewardClickNum");
		local weekTitle		= getglobal("ActivityFrameGetMiniBeanRewardWeekTitle");

		ShareGetMiniBeanType = multiple;
		local scale = UIFrameMgr:GetScreenScale();
		local width;
		if ShareGetMiniBeanType == 3 then	--春节活动
			clickNumTitle:Show();
			clickNumBkg:Show();
			clickNum:Show();

			clickNum:SetText(dayTimes);

			descTitle:SetText(GetS(3557));
			width = descTitle:GetTextExtentWidth(GetS(3557))/scale + 10;
			desc:SetText(GetS(3558));

			weekTitle:SetText(GetS(3572));

			local hasTimes = dayGetMax - dayGetTimes;
			todayFont:SetText(hasTimes);
			weekFont:SetText(weekGetTimes);

			if hasTimes > 0 then
				getBtn:Enable();
				getBtnNormal:SetGray(false);
				beanNum:SetText(miniBean);
			else
				getBtn:Disable();
				getBtnNormal:SetGray(true);
				beanNum:SetText(0);
			end
		else
			clickNumTitle:Hide();
			clickNumBkg:Hide();
			clickNum:Hide();

			descTitle:SetText(GetS(732));
			width = descTitle:GetTextExtentWidth(GetS(732))/scale + 10;
			desc:SetText(GetS(733));

			weekTitle:SetText(GetS(735));

			if dayTimes > 5 then dayTimes = 5 end

			local times = dayTimes - dayGetTimes;
			MiniBeanDayGetTimes = dayTimes + dayGetTimes;
			todayFont:SetText(times);
			weekFont:SetText(weekGetTimes);
			if times > 0 then
				getBtn:Enable();
				getBtnNormal:SetGray(false);
			else
				getBtn:Disable();
				getBtnNormal:SetGray(true);
			end

			beanNum:SetText(miniBean);
			if multiple == 2 then
				tagBkg:Show();
				tag:Show();
				beanNum:SetTextColor(244, 178, 34);
			else

			end
		end

		descIcon:SetPoint("left", descTitle:GetName(), "left", width, 0);
	else
		ShowGameTips(GetS(761), 3);
		todayFont:SetText(0);
		weekFont:SetText(0);
		beanNum:SetText("20");
		getBtn:Disable();
		getBtnNormal:SetGray(true);
	end

	if not getglobal("ActivityFrameGetMiniBeanReward"):IsShown() then
		getglobal("ActivityFrameGetMiniBeanReward"):Show();
	end

	UpdateGetMiniBeanRewardADBtn();
end

function GetMiniBeanReward_OnShow()
	--getglobal("ActivityFrameTitleTitleFont"):SetText(DefMgr:getStringDef(731));

	local uin = AccountManager:getUin();
	local text = "";
	if uin == 1 then
		text = GetS(760);
	--elseif IsOverseasVer() then
		--text = "http://en.mini1.cn/";
	else
		text = ClientMgr:getShareLink().."?uin="..uin;
	end
	getglobal("ActivityFrameGetMiniBeanRewardLink"):SetText(text);

	if ClientMgr:isShareEnabled() then
		if ClientMgr:getApiId() == 410 then
			getglobal("ActivityFrameGetMiniBeanRewardCopyBtnName"):SetText(GetS(736));
		else
			getglobal("ActivityFrameGetMiniBeanRewardCopyBtnName"):SetText(GetS(3510));
		end

	end

	UpdateBeanRewardTime();
end

function UpdateGetMiniBeanRewardADBtn()
	local t = {dayTimes = MiniBeanDayGetTimes, weekTimes = MiniBeanWeekGetTimes}
	if t_ad_data.canShow(7, t) then	--广告
		getglobal("ActivityFrameGetMiniBeanRewardADBtn"):Show();
		StatisticsAD('show', 7);
		if AccountManager.ad_show then
			AccountManager:ad_show(7);
		end
	else
		getglobal("ActivityFrameGetMiniBeanRewardADBtn"):Hide();
	end
end

--LLTODO:更新时间,显示多久后可领取
function UpdateBeanRewardTime()
	local TimeTip = getglobal("ActivityFrameGetMiniBeanRewardTimeTip");

	local nTimestamp = getServerNow() % 86400 + 8 * 60 * 60;

	if nTimestamp / (60 * 60) >= 24 then
		nTimestamp = nTimestamp - 24 * 60 * 60;
	end

	--每天4点刷新
	if nTimestamp >= 4 * 60 * 60 then
		nTimestamp = 24 * 60 * 60 - (nTimestamp - 4 * 60 * 60);
	else
		nTimestamp = 4 * 60 * 60 - nTimestamp;
	end

	if true then
		--提示多久后能领取
		local nShowTime = 1;
		local TimeTipText = "";

		if nTimestamp / (60 * 60) >= 1 then
			--时
			TimeTipText = "（"..math.floor(nTimestamp / (60 * 60))..GetS(931).."）";
		elseif nTimestamp / (60) >= 1 then
			--分
			TimeTipText = "（"..math.floor(nTimestamp / (60))..GetS(932).."）";
		else
			--不足一分算一分
			TimeTipText = "（1"..GetS(932).."）";
		end

		TimeTip:SetText(TimeTipText);
		TimeTip:Show();
	else
		--可以领取
		TimeTip:Hide();
	end
end

function GetMiniBeanReward_OnHide()
	if getglobal("LoadLoopFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Hide();
	end
end

function GetMiniBeanRewardGetBtn_OnClick()
	local miniBean = AccountManager:requestShareGift();
	if miniBean == -1 then		--数据错误
		ShowGameTips(GetS(759), 3);
	elseif miniBean == -2 then	--每天次数限制
		ShowGameTips(GetS(756), 3);
	elseif miniBean == -3 then	--每周次数限制
		ShowGameTips(GetS(757), 3);
	elseif miniBean == -999 then	--网络异常
		--ShowGameTips(GetS(37), 3); ---异常提示tips在c++里已经发出
	else				--成功领取
		ShowGameTips(GetS(758), 3);
		AccountManager:getAccountData():setMiniBean(miniBean);
		UpdateGetMiniBeanRewardDay();

		--统计领取分享奖励
		ClientMgr:statisticsGameEvent("ShareRewardEvent",AccountManager:getUin());
	end
end

function UpdateGetMiniBeanRewardDay()
	local todayFont 	= getglobal("ActivityFrameGetMiniBeanRewardToday");
	local weekFont 		= getglobal("ActivityFrameGetMiniBeanRewardWeek");

	local num = todayFont:GetText() - 1;
	todayFont:SetText(num);

	if num == 0 then
		local getBtn 		= getglobal("ActivityFrameGetMiniBeanRewardGetBtn");
		local getBtnNormal	= getglobal("ActivityFrameGetMiniBeanRewardGetBtnNormal");
		getBtn:Disable();
		getBtnNormal:SetGray(true);
	end

	num = weekFont:GetText()+1;
	weekFont:SetText(num);
end

function GetMiniBeanRewardCopyBtn_OnClick()
	local text = getglobal("ActivityFrameGetMiniBeanRewardLink"):GetText();
	if text == "" or text == nil then return end

	if  ClientMgr:isShareEnabled() then
		Log("isShareEnabled");
		if  ClientMgr:getApiId() == 999 or ClientMgr:getApiId() == 410 then  --for test
			ClientMgr:clickCopy(text);
			ShowGameTips(GetS(739), 3);
		end

		StartShareUrl(text);
	else
		Log("not isShareEnabled");
		ClientMgr:clickCopy(text);
		ShowGameTips(GetS(739), 3);
	end
end

function GetMiniBeanRewardADBtn_OnClick()
	StatisticsAD('onclick', 7);
	if WatchADNetworkTips(OnReqWatchADGetMiniBean) then
		OnReqWatchADGetMiniBean();
	end
end
------------------------------------------------ActivityFrameActivityReward----------------------------------
function ActivityFrameActivityReward_OnLoad()
	for i=1, ActivityRewardListMaxNum do
		local activityReward = getglobal("ActivityReward"..i);
		activityReward:SetPoint("left", "ActivityRewardBoxPlane", "left", (i-1)*188, 0);
	end

	this:setUpdateTime(0.1);
end


function ActivityFrameActivityReward_OnUpdate()
	--[[
	local leftArrow = getglobal("ActivityFrameActivityRewardLeftArrow");
	local rightArrow = getglobal("ActivityFrameActivityRewardRightArrow");
	local sliding = getglobal("ActivityRewardBox");
	if sliding:getCanMoveLeftDistance() > 0 then
		leftArrow:Show();
	else
		leftArrow:Hide();
	end
	if sliding:getCanMoveRightDistance() > 0 then
		rightArrow:Show();
	else
		rightArrow:Hide();
	end
	--]]
end

function ActivityFrameActivityReward_OnShow()
	getglobal("ActivityFrameActivityRewardTitle"):SetText(GetS(793), 255, 255, 255)
	--getglobal("ActivityFrameTitleTitleFont"):SetText(GetS(795));

	UpdateActivityReward();
end


function UpdateActivityReward()

	Log( "UpdateActivityReward signInType=" .. signInType );

	local hasNum = 0;
	local activityGiftTime = AccountManager:getAccountData():getActivityGiftTime();
	local activityGift = AccountManager:getAccountData():getActivityGift();
	for i=1, ActivityRewardListMaxNum do
		local signInDef = DefMgr:getSignInDef(3, i);
		local activityReward = getglobal("ActivityReward"..i);
		if signInDef ~= nil then
			hasNum = hasNum + 1;
			activityReward:Show();

			local dayFont 		= getglobal(activityReward:GetName().."Day");
			local name 		= getglobal(activityReward:GetName().."Name");
			local iconBtn 		= getglobal(activityReward:GetName().."IconBtn");
			local icon 		= getglobal(activityReward:GetName().."IconBtnIcon");
			local iconBkg1 		= getglobal(activityReward:GetName().."IconBtnIconBkg1");
			local iconBkg2 		= getglobal(activityReward:GetName().."IconBtnIconBkg2");
			local getBtn 		= getglobal(activityReward:GetName().."GetBtn");
			local getBtnNormal 	= getglobal(activityReward:GetName().."GetBtnNormal");
			local getBtnName 	= getglobal(activityReward:GetName().."GetBtnName");

			local getBtnBkg = getglobal(activityReward:GetName().."Bkg");


			dayFont:SetText(GetS(t_DayStringId[3][i]));
			local itemDef = DefMgr:getItemDef(signInDef.RewardID);
			if itemDef ~= nil then
				name:SetText(itemDef.Name.."×"..signInDef.RewardNum);
			end
			SetItemIcon(icon, signInDef.RewardID);
			iconBtn:SetClientUserData(0, signInDef.RewardID);
			getBtn:SetClientUserData(0, signInDef.RewardID);
			getBtn:SetClientUserData(1, signInDef.RewardNum);
			getBtn:SetClientString(signInDef.RewardTips);

			if i < activityGift then	--已领取
				iconBkg1:Hide();
				iconBkg2:Hide();
				getBtn:Disable();

				--getBtnNormal:SetGray(true);
				--getBtnName:SetText(DefMgr:getStringDef(3029));
				getBtnName:SetTextColor( 118, 96, 64 );
				getBtnName:SetText(DefMgr:getStringDef(3411));
				getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
				getBtnNormal:SetTexUV("dljl_ylq01.png");

				--getBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
				getBtnBkg:SetTexUV("dljl_mrdd_diban01.png");

			else
				if AccountManager:isSameDay(activityGiftTime, AccountManager:getSvrTime()) then --今天的已经领取了
					iconBkg1:Show();
					iconBkg2:Hide();
					getBtn:Disable();
					--getBtnNormal:SetGray(true);
					--getBtnName:SetText(DefMgr:getStringDef(3153));
					getBtnName:SetText(GetS(3153));
					getBtnName:SetTextColor( 118, 96, 64 );
					getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
					getBtnNormal:SetTexUV("dljl_ylq01.png");


				else
					if i == activityGift then	--今天的可领取
						iconBkg1:Hide();
						iconBkg2:Show();
						getBtn:Enable();
						getBtnNormal:SetGray(false);
						getBtnName:SetText(GetS(3154));
					else					--之后的尽请期待
						iconBkg1:Show();
						iconBkg2:Hide();
						getBtn:Disable();
						--getBtnNormal:SetGray(true);
						--getBtnName:SetText(DefMgr:getStringDef(3153));
						getBtnName:SetText(GetS(3153));
						getBtnName:SetTextColor( 118, 96, 64 );
						getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
						getBtnNormal:SetTexUV("dljl_ylq01.png");
					end
				end
			end
		else
			activityReward:Hide();
		end
	end

	if activityGift >= 4 then
		getglobal("ActivityRewardBoxPlane"):SetPoint("left", "ActivityRewardBox", "left", -534, 0);
		getglobal("ActivityRewardBox"):setCurOffsetX(-534);
	end
end

------------------------------------------------ShareReservation----------------------------------
function ShareReservation_OnLoad()
	local scale = UIFrameMgr:GetScreenScale();
	local descTitle = getglobal("ActivityFrameShareReservationDescTitle");
	local descIcon = getglobal("ActivityFrameShareReservationDescIcon");
	local width = descTitle:GetTextExtentWidth(GetS(865))/scale + 10;
	descIcon:SetPoint("left", descTitle:GetName(), "left", width, 0);

	local apiId = ClientMgr:getApiId();
	local bindBtnName = getglobal("ActivityFrameShareReservationGotoBindBtnName");

	if apiId == 345 then
		--LLDO:海外ios版本, 绑定手机-->绑定邮箱
		bindBtnName:SetText(GetS(3425));
		getglobal('ActivityFrameShareReservationDesc'):SetText(GetS(6332), 98, 65, 48);
	else
		bindBtnName:SetText(GetS(3424));
		getglobal('ActivityFrameShareReservationDesc'):SetText(GetS(866), 98, 65, 48);
	end
end

function ShareReservation_OnShow()
	--getglobal("ActivityFrameTitleTitleFont"):SetText(DefMgr:getStringDef(867));

	local apiId = ClientMgr:getApiId();
	if  apiId == 45 or apiId == 345 or apiId == 999 then
		--可以去绑定
		getglobal("ActivityFrameShareReservationGotoBindBtn"):Show();
	end

	g_invite_ret_code = false;

	if  false then
		local uin = AccountManager:getUin();
		local text = "";
		if uin == 1 then
			text = GetS(760);
		else
			text =  g_http_root .. "oa/appoint.php?uin="..uin;
		end
		getglobal("ActivityFrameShareReservationLink"):SetText(text);


		if  ClientMgr:isShareEnabled() then
			getglobal("ActivityFrameShareReservationCopyBtnName"):SetText(GetS(3510));
		end

	end

end

function ShareReservation_OnHide()

end


function ShareReservationBindBtn_OnClick()
	--前去绑定
	getglobal("ActivityFrame"):Hide();
	LobbyFrameAccountBtn_OnClick();
	AccountSecuritySettingsBtn_OnClick();
end

--PC 回车
function ShareReservationEdit_OnEnterPressed()
	ShareReservationCopyBtn_OnClick();
end



g_invite_ret_code = false;   --历史服务器回复
function ShareReservationCopyBtn_OnClick()

	Log( "call ShareReservationCopyBtn_OnClick" );
	--检测apiid
	local apiId = ClientMgr:getApiId();
	if  apiId == 45 or apiId == 345 or apiId == 999 then
		--可以提交
	else
		ShowGameTips(GetS(6350), 3);     --您不是IOS新手玩家
		return;
	end

	if  g_invite_ret_code then
		cb_invite_ios_user( g_invite_ret_code );
		return;
	end

	--检测数字
	local text = getglobal("ActivityFrameShareReservationEdit"):GetText();
	local op_uin_ = tonumber( text or 0 ) or 0;
	if  op_uin_ < 1000 then
		ShowGameTips(GetS(6351), 3);        --输入的迷你号有误
	else
		local uin_ = AccountManager:getUin();
		if  uin_ == getLongUin(op_uin_) then
			ShowGameTips(GetS(6352), 3);    --你输入的是自己的迷你号，请输入好友的迷你号
			return;
		end

		--二次确认
		--MessageBox(5, "您输入的迷你号是" .. op_uin_ .. "，继续提交？" , function(btn)
		MessageBox(5, GetS(6353, op_uin_) , function(btn)
			if btn == 'left' then
				--rpc
				if  uin_ and uin_ >= 1000  then
					local reward_list_url_ = g_http_root .. 'miniw/php_cmd?act=invite_ios_user&op_uin=' .. getLongUin(op_uin_)  .. '&' .. http_getS1();
					Log( reward_list_url_ );
					ns_http.func.rpc_string( reward_list_url_, cb_invite_ios_user, nil, nil, true);
				else
					ShowGameTips(GetS(1073), 3);  --你还没有登录游戏
				end
			end
		end);

	end


	if  false  then
		local text = getglobal("ActivityFrameShareReservationLink"):GetText();
		if text == "" or text == nil then return end

		if ClientMgr:isShareEnabled() then
			StartShareUrl(text);
		else
			ClientMgr:clickCopy(text);
			ShowGameTips(GetS(739), 3);
		end
	end
end




function  cb_invite_ios_user( ret )
	Log( "call cb_invite_ios_user" );
	Log( "ret=" .. ret );

	if  ret and #ret > 2 then
		local code_ = tonumber( string.sub( ret, 1, 1 ) ) or -1;
		Log( "code=[" .. code_ .. "]" );

		if  not g_invite_ret_code then
			g_invite_ret_code = ret;  --保存结果cache
		end

		if     code_ == 0 then
			ShowGameTips(GetS(6354), 3);     --请求发送成功，稍后即可领取奖励
			ns_ma.func.MarketActivityFrame_get_reward_list();
			g_invite_ret_code = "6:has_get";
		elseif code_ == 1 then
			ShowGameTips(GetS(1073), 3);     --你还没有正确登录游戏，请检查网络后重试
		elseif code_ == 2 then
			ShowGameTips(GetS(6355), 3);     --你的帐号已经不是新手玩家啦
		elseif code_ == 3 then
			ShowGameTips(GetS(6356), 3);     --你还没有绑定手机号码或者邮箱呢
		elseif code_ == 4 then
			ShowGameTips(GetS(6352), 3);     --你输入的是自己的迷你号，请输入好友的迷你号
			g_invite_ret_code = false;
		elseif code_ == 5 then
			ShowGameTips(GetS(6358), 3);     --好友的迷你号输入错误
			g_invite_ret_code = false;
		elseif code_ == 6 then
			ShowGameTips(GetS(6357), 3);     --你已经获取该奖励啦
		elseif code_ == 7 then
			ShowGameTips(GetS(6359), 3);     --服务器被外星人抓走了，请稍后重试
		elseif code_ == 8 then
			ShowGameTips(GetS(6360), 3);     --您不是Ios手机玩家
		else
			ShowGameTips(GetS(6359), 3);     --服务器被外星人抓走了，请稍后重试
		end

		return;
	else
		ShowGameTips(GetS(6359), 3);         --服务器被外星人抓走了，请稍后重试
	end

end



------------------------------------植树-----------------------------------
function get_zhishu201803_energy()
	local energy = 0
	if 	ns_ma.reward_list and
	    ns_ma.reward_list.zhishu201803 and
		ns_ma.reward_list.zhishu201803.energy then
		energy = ns_ma.reward_list.zhishu201803.energy
		if  energy > 100 then
			energy = 100
		end
	end
	return energy
end


function get_zhishu201803_txt()
	local txt = ""
	if 	ns_ma.reward_list and
	    ns_ma.reward_list.zhishu201803 and
		ns_ma.reward_list.zhishu201803.txt then
		txt = ns_ma.reward_list.zhishu201803.txt
	end
	return txt
end


function get_zhishu201803_seq()
	local seq_ = 0
	if 	ns_ma.reward_list and
	    ns_ma.reward_list.zhishu201803 and
		ns_ma.reward_list.zhishu201803.seq then
		seq_ = ns_ma.reward_list.zhishu201803.seq
	end
	return seq_
end



function test_set_random_energy()
	if 	ns_ma.reward_list and
	    ns_ma.reward_list.zhishu201803 and
		ns_ma.reward_list.zhishu201803.energy then		
		ns_ma.reward_list.zhishu201803.energy = math.random(0, 200)
	end
end


--是否需要进行提醒植树
--已经设置了祝福语后不提醒，否则每天只提醒一次
function NeedRemindZhishu()	
	--获得提醒天
	local today_      = os.date( "%Y%m%d", os.time() )	
	local record_day_ = getkv("zhishu_redtag") or ""
	Log("NeedRemindZhishu:" .. today_ .. "/" .. record_day_ )	
	if  today_ == record_day_ then
		return false
	else
		return true
	end
end


--设置已经访问了植树活动
function SetHasRemindZhishu()
	local today_      = os.date( "%Y%m%d", os.time() )	
	local record_day_ = getkv("zhishu_redtag") or ""
	Log("SetHasRemindZhishu:" .. today_ .. "/" .. record_day_ )	
	if  today_ == record_day_ then
		--
	else
		setkv("zhishu_redtag", today_)
	end
end




function Zhishu201803Frame_OnShow()
	Log("Zhishu201803Frame_OnShow")
	var_dump( ns_ma.reward_list.zhishu201803 )
	
	checkS2tAuth();
	SetHasRemindZhishu();
	getglobal("Zhishu201803BtnRedTag"):Hide();

	--random test
	--test_set_random_energy()

	local energy = get_zhishu201803_energy()
	
	getglobal("ActivityFrameZhishu201803ProgressBar"):SetValue(energy/100);
	getglobal("ActivityFrameZhishu201803ProgressBarCursorTex"):SetPoint("left", "ActivityFrameZhishu201803ProgressBar", "left", 2.31*(energy)-22, 0);	
	getglobal("ActivityFrameZhishu201803ProgressBarInfo2"):SetText( energy .. "/100" )


	--是否已经完成
	local txt_ = get_zhishu201803_txt()
	if  #txt_ > 0 then

		getglobal("ActivityFrameZhishu201803Tree"):Hide();
		getglobal("ActivityFrameZhishu201803BigTree"):Show();
		getglobal("ActivityFrameZhishu201803BigTree"):SetUVAnimation(120, true);

		getglobal("ActivityFrameZhishu201803JoinZhishu"):Hide()

		getglobal("ActivityFrameZhishu201803ZhishuViewMap"):Show()
		if  ClientMgr:getApiId()==999 or ( ClientMgr:isShareEnabled() and not ClientMgr:isPC() ) then
			getglobal("ActivityFrameZhishu201803ZhishuOutShare"):Show()
			getglobal("ActivityFrameZhishu201803ZhishuViewMap"):SetPoint("center", "ActivityFrameZhishu201803", "center", -120,180);
			getglobal("ActivityFrameZhishu201803ZhishuOutShare"):SetPoint("center", "ActivityFrameZhishu201803", "center", 120,180);
		else
			getglobal("ActivityFrameZhishu201803ZhishuOutShare"):Hide()
			getglobal("ActivityFrameZhishu201803ZhishuViewMap"):SetPoint("center", "ActivityFrameZhishu201803", "center", 0,180);
		end
	else	
		getglobal("ActivityFrameZhishu201803JoinZhishu"):Show()
		getglobal("ActivityFrameZhishu201803ZhishuViewMap"):Hide()
		getglobal("ActivityFrameZhishu201803ZhishuOutShare"):Hide()

		if  energy >= 100 then
			--参与活动
			getglobal("ActivityFrameZhishu201803JoinZhishuName"):SetText( GetS(948) )
			getglobal("ActivityFrameZhishu201803JoinZhishuTxt"):SetText( GetS(936) )
			
			getglobal("ActivityFrameZhishu201803Tree"):Hide();		
			getglobal("ActivityFrameZhishu201803BigTree"):Show();
			getglobal("ActivityFrameZhishu201803BigTree"):SetUVAnimation(120, true);
		else	
			--去完成任务
			getglobal("ActivityFrameZhishu201803JoinZhishuName"):SetText( GetS(938) )
			getglobal("ActivityFrameZhishu201803JoinZhishuTxt"):SetText( GetS(947) )

			getglobal("ActivityFrameZhishu201803BigTree"):Hide();
			getglobal("ActivityFrameZhishu201803Tree"):Show();
			getglobal("ActivityFrameZhishu201803Tree"):SetUVAnimation(120, true);
		end
	end

end


--参加活动
function Zhishu201803_join_OnClick()
    Log("Zhishu201803_join_OnClick")
    
	local energy = get_zhishu201803_energy()
	if  energy >= 100 then
		--准备输入祝福语言
		local txt_ = get_zhishu201803_txt()
		if  #txt_ > 0 then
			--已经填写
			ShowGameTips( GetS(1024), 3);  --已经填写
		else
			--打开填写页面
			getglobal("ZhishuInputTextFrame"):Show()
			getglobal("ZhishuInputTextFrameContent"):SetText( GetS(1043), 173, 105, 72 )

			--3487 昵称
			--3070 迷你号
			local info_ = GetS(3487) .. ": " .. AccountManager:getNickName() .. "        " .. GetS(3070) .. ": " .. AccountManager:getUin();
			getglobal("ZhishuInputTextFrameNameMiniHao"):SetText( info_ );
		end
	else
		--跳到活动页面
		global_jump_ui(101)
	end
end

--确认提交祝福语
function ZhishuInputTextFrameConfirm_OnClick()
	Log("call ZhishuInputTextFrameConfirm_OnClick")
	local txt_ = get_zhishu201803_txt()
	if  #txt_ > 0 then
		ShowGameTips( GetS(1024), 3);  --已经填写
	else
		--发送填写请求
		WWW_set_zhishu201803txt()
	end
end


--发送填写请求
function WWW_set_zhishu201803txt()

	local uin_ = AccountManager:getUin();
	if  uin_ and uin_ >= 1000  then
		--normal
	else
		--未登录成功
		return
	end

	local nick_ = AccountManager:getNickName();
	local txt_  = getglobal("ZhishuInputTextFrameEdit"):GetText()
	if  #txt_>0 and #nick_>0 then
		--normal
	else
		ShowGameTips( GetS(1032), 3);
		return
	end

	--if  DefMgr:checkFilterString(txt_) then
		--Log("filtre!!!")
	--end

	--植树节活动特殊处理--检查仓库是否已满
	local zhishujieReward = 
	{
		{id=20216, num=1},     --专属头像
		{id=20035, num=100},   --梭梭碎片
		{id=12851, num=1},     --欢乐礼包
		{id=12988, num=1},     --装扮体验卡
	}

	local t_zhifhujieReward={};
	for i=1,#(zhishujieReward) do
		table.insert(t_zhifhujieReward,zhishujieReward[i].id);
	end

	if AccountManager.itemlist_can_add and not AccountManager:itemlist_can_add(t_zhifhujieReward) then
		StashIsFullTips();
		return;
	end
	
	ns_ma.zhishu_txt_record_base64 = ns_http.func.base64_encode(txt_)
	
	local zhishu_txt_url_ = g_http_root .. 'miniw/php_cmd?act=set_user_vars&ext_action=zhishu201803&txt='
										.. ns_ma.zhishu_txt_record_base64
										.. "&nickname=" .. ns_http.func.base64_encode(nick_)
										.. "&" .. http_getS1();
	Log( zhishu_txt_url_ );

	ns_http.func.rpc( zhishu_txt_url_, cb_WWW_set_zhishu201803txt, nil, nil, true );
end




--发送填写请求回调
function cb_WWW_set_zhishu201803txt(ret)
	var_dump( ret )

	if  ret.ret == 0 then
		ShowGameTips( GetS(1034), 3);  --成功
	    ns_ma.reward_list.zhishu201803     = ns_ma.reward_list.zhishu201803 or {}
		ns_ma.reward_list.zhishu201803.txt = ns_ma.zhishu_txt_record_base64 or ""
		ns_ma.reward_list.zhishu201803.seq = ret.seq or 0

		-- 刷新界面
		Zhishu201803Frame_OnShow()

		-- 奖励
		if  ret.gift then
			SetGameRewardFrameInfo( GetS(3403), ret.gift, "");
		end
		
	elseif ret.ret == 1 then
		ShowGameTips( GetS(947),  3);  --未完成
	elseif ret.ret == 2 then
		ShowGameTips( GetS(1024), 3);  --已经填写

		-- 刷新界面
		Zhishu201803Frame_OnShow()		
	else
		ShowGameTips( GetS(1033) .. (ret.ret or 'nil') , 3);  --失败
	end

	ZhishuInputTextFrameClose_OnClick()

end


--展示详情
function Zhishu201803_showInfo_OnClick()
	getglobal("CommSlideInfoFrame"):Show()
	getglobal("CommSlideInfoFrameTitle"):SetText( GetS(939) )
	--getglobal("CommSlideInfoFrameContentBoxContent"):SetText( GetS(937), 98, 65, 48 )
	
	--local txt = "#R" .. GetS(1039) .. "#n\n" .. GetS(1040) .. "\n\n#R" .. GetS(1041) .. "#n\n" .. GetS(1042)	
	--getglobal("CommSlideInfoFrameContentBoxContent"):SetText( txt, 98, 65, 48 )


	local function resetPic_( name_ )
		local pic_obj_ = getglobal("CommSlideInfoFrameContentBoxPic")
		if  pic_obj_ then
			Log( "resetPic_=" .. name_ )
			pic_obj_:SetTexture( name_ )
		end
	end

	--按渠道展示图片
	local apiId = ClientMgr:getApiId();
	if  ClientMgr:isPC() then
		if  apiId == 101 then			
			resetPic_( "ui/mobile/texture/bigtex_comm/zhishu_pc_101_p4.png" )
		else
			resetPic_( "ui/mobile/texture/bigtex_comm/zhishu_pc_p2.png" )
		end
	else
		if  apiId == 47 then
			resetPic_( "ui/mobile/texture/bigtex_comm/zhishu_m_47_p3.png" )
		end
	end

end


--跳URL
function CommSlideInfoFrameJumpUrl_OnClick()
	g_openBrowserUrlAuth( "http://gongyi.qq.com/succor/detail.htm?id=2437" );
	CommSlideInfoFrameClose_OnClick();
end


--关闭
function CommSlideInfoFrameClose_OnClick()
	getglobal("CommSlideInfoFrame"):Hide()
end

function ZhishuInputTextFrameClose_OnClick()
	getglobal("ZhishuInputTextFrame"):Hide()
end


--参与活动
function Zhishu201803_view_map_OnClick()
	Log("call Zhishu201803_view_map_OnClick")	
	getglobal("ActivityFrame"):Hide();
	getglobal("MiniWorksFrame"):Show();
	MiniworksGotoLabel(4);
	JumpToTopicByIndex(2);
end


--分享链接
function Zhishu201803_out_share_OnClick()
	
	--开始进行随机替换 默认sz0到sz9随机
	--http://map1.mini1.cn/zhishu/zs0.png
	local num_ = math.random( 0, 100 ) % 10   -- 0-9
	if num_ == 0 then
		--不替换
		StartShareOnScreenshot("zhishu", 0, 3);
		getglobal("ActivityFrameZhishuShare"):Show();
	else
		--先下载替换
		local file_name_ = g_photo_root .. "zs" .. num_ .. ".png_";	  -- zs5.png_

		local function downloadPng_cb_()
			Log( "call downloadPng_cb_, file=" .. file_name_ );			
			getglobal("ActivityFrameZhishuShare"):Show();
		end
		ns_http.func.downloadPng( "http://map1.mini1.cn/zhishu/zs" .. num_ .. ".png" , file_name_, nil, "ActivityFrameZhishuSharePic", downloadPng_cb_ );   --下载文件		
	end	
	
end


------------------------------------植树分享截图--------------------------
function ActivityFrameZhishuShare_OnShow()
	getglobal("ActivityFrameZhishuShareBtn"):Show();
	getglobal("ActivityFrameZhishuShareCloseBtn"):Show();

	local num = get_zhishu201803_seq();--第几位
	
	if  num > 0 then
		getglobal("ActivityFrameZhishuShareNum"):SetText(GetS(1037, num));
		getglobal("ActivityFrameZhishuShareTitle"):SetText( GetS(1038) );
	else	
		getglobal("ActivityFrameZhishuShareNum"):SetText( "" );
		getglobal("ActivityFrameZhishuShareTitle"):SetText( "" );
	end

	local offsetX = getglobal("ActivityFrameZhishuShareNum"):GetTextExtentWidth(GetS(1037, num))/UIFrameMgr:GetScreenScaleY()+2;
	getglobal("ActivityFrameZhishuShareTitle"):SetPoint("Left", "ActivityFrameZhishuShareNum", "Left", offsetX, 0);
end

function ActivityFrameZhishuShareCloseBtn_OnClick()
	getglobal("ActivityFrameZhishuShare"):Hide();
end


function ActivityFrameZhishuShareBtn_OnClick()
	ns_ma.server_task_events["share"] = 1;
	check_ma_share("zhishu201803");
	getglobal("ActivityFrameZhishuShareBtn"):Hide();
	getglobal("ActivityFrameZhishuShareCloseBtn"):Hide();
	StartShareOnScreenshot("zhishu", 0, 3);
end

------------------------------------好友召回-------------------------------
--PC 回车
function FriendRecallEdit_OnEnterPressed()
	FriendRecallCopyBtn_OnClick();
end


g_friendrecall_ret_code = false;   --历史服务器回复
function FriendRecallCopyBtn_OnClick()

	Log( "call FriendRecallCopyBtn_OnClick" ); 
	if  g_friendrecall_ret_code then
		cb_friend_recall_user( g_friendrecall_ret_code );
		return;
	end

	--检测数字
	local text = getglobal("ActivityFrameFriendRecallEdit"):GetText();
	local op_uin_ = tonumber( text or 0 ) or 0;
	if  op_uin_ < 1000 then
		ShowGameTips(GetS(6351), 3);          --输入的迷你号有误
	else
		local uin_ = AccountManager:getUin();

		if  uin_ == getLongUin(op_uin_) then
			ShowGameTips(GetS(6352), 3);       --你输入的是自己的迷你号，请输入好友的迷你号
			return;
		end

		--二次确认
		--MessageBox(5, "您输入的迷你号是" .. op_uin_ .. "，继续提交？" , function(btn)
		MessageBox(5, GetS(6353, op_uin_) , function(btn)
			if btn == 'left' then
				--rpc
				if  uin_ and uin_ >= 1000  then
					local reward_list_url_ = g_http_root .. 'miniw/php_cmd?act=friend_recall&op_uin=' .. getLongUin(op_uin_)  .. '&' .. http_getS1();
					Log( reward_list_url_ );
					ns_http.func.rpc_string( reward_list_url_, cb_friend_recall_user, nil, nil, true);
				else
					ShowGameTips(GetS(1073), 3);          --你还没有登录游戏
				end
			end
		end);

	end

end


function  cb_friend_recall_user( ret )
	Log( "call cb_friend_recall_user" );
	Log( "ret=" .. ret );

	if  ret and #ret > 2 then
		local code_ = tonumber( string.sub( ret, 1, 1 ) ) or -1;
		Log( "code=[" .. code_ .. "]" );

		if  not g_friendrecall_ret_code then
			g_friendrecall_ret_code = ret;  --保存结果cache
		end

		if     code_ == 0 then
			ShowGameTips(GetS(6354), 3);       --请求发送成功，稍后即可领取奖励
			ns_ma.func.MarketActivityFrame_get_reward_list();
			g_friendrecall_ret_code = "6:has_get";
		elseif code_ == 1 then
			ShowGameTips(GetS(1073), 3);        --你还没有正确登录游戏，请检查网络后重试
		elseif code_ == 2 then
			ShowGameTips(GetS(6361), 3);        --你输入的迷你号已经被其他玩家召回过一次了
		elseif code_ == 3 then
			ShowGameTips(GetS(6362), 3);        --你输入的迷你号回归时间已经超过24小时
		elseif code_ == 4 then
			ShowGameTips(GetS(6352), 3);        --你输入的是自己的迷你号，请输入好友的迷你号
			g_friendrecall_ret_code = false;
		elseif code_ == 5 then
			ShowGameTips(GetS(6358), 3);        --好友的迷你号输入错误
			g_friendrecall_ret_code = false;
		elseif code_ == 6 then
			ShowGameTips(GetS(6357), 3);        --你已经获取该奖励啦
		elseif code_ == 7 then
			ShowGameTips(GetS(6363), 3);        --你不满足被召回条件
		else
			ShowGameTips(GetS(6359), 3);        --服务器被外星人抓走了，请稍后重试
		end

		return;
	else
		ShowGameTips(GetS(6359), 3);            --服务器被外星人抓走了，请稍后重试
	end

end


------------------------------------------------FriendRecall----------------------------------
function FriendRecall_OnLoad()
	local scale = UIFrameMgr:GetScreenScale();
	local descTitle = getglobal("ActivityFrameFriendRecallDescTitle");
	--local descIcon = getglobal("ActivityFrameFriendRecallDescIcon");
	--local width = descTitle:GetTextExtentWidth(GetS(941))/scale + 10;
	--descIcon:SetPoint("left", descTitle:GetName(), "left", width, 0);
	getglobal('ActivityFrameFriendRecallDesc'):SetText(GetS(942), 98, 65, 48);
end


function FriendRecall_OnShow()
	--getglobal("ActivityFrameTitleTitleFont"):SetText(DefMgr:getStringDef(867));
	g_friendrecall_ret_code = false;
end

function FriendRecall_OnHide()

end



---------------------------------------ActivationCode---------------------------
function ActivationCode_OnShow()
	getglobal("ActivityFrameActivationCodeEdit"):Clear();
	SetCurEditBox("ActivityFrameActivationCodeEdit");
end

function ActivityFrameActivationCodeEdit_OnEnterPressed()
	ActivationBtn_OnClick();
end

--激活
function ActivationBtn_OnClick()

	if AccountManager.is_iteminfo_full and AccountManager:is_iteminfo_full() then
		StashIsFullTips();
		return;
	end
	local apiId = ClientMgr:getApiId();
	local cdkey = getglobal("ActivityFrameActivationCodeEdit"):GetText();
	if cdkey == "" then
		ShowGameTips(GetS(281), 3);
		return;
	end
	local ret = AccountManager:getAccountData():notifyServerActivationCodeReward(apiId, cdkey);
	if ret == 0 then
	--	ShowGameTips(GetS(285), 3);
		getglobal("ActivityFrameActivationCodeEdit"):Clear();
	end
end

function ActivationCodeStoreGNBtn_OnClick()
	getglobal("ActivityFrame"):Hide();
	GongNengFrameStoreGNBtn_OnClick();
end

function ActivationCodeStashBtn_OnClick()
	ActivationCodeStoreGNBtn_OnClick();
	--StoreFrameStashBtn_OnClick();
	NewStoreFrameStashBtn_OnClick();
end

---------------------------------------------GameRewardFrame----------------------------------------
local t_RewardItems = {};

function GameRewardFrame_OnLoad()
	this:setUpdateTime(0.05);
end

local GameRewardAngleSpeed = 5;
local GameRewardAngle = 0;
function GameRewardFrame_OnUpdate()
	GameRewardAngle = GameRewardAngle + GameRewardAngleSpeed;
	if GameRewardAngle > 360 then
		GameRewardAngle = GameRewardAngle - 360;
	end
	getglobal("GameRewardFrameEffect"):SetAngle(GameRewardAngle);
end

local PropsType = nil;
function SetGameRewardPropsType(type) --0 普通道具 1 解锁型道具
	PropsType = type;
end

function SetGameRewardFrameInfo(titleText, t_Items, itemDesc)
	t_RewardItems = t_Items;
	getglobal("GameRewardFrameTitleName"):SetText(titleText);
	getglobal("GameRewardFrameItemDesc"):SetText(itemDesc);

	if #(t_RewardItems) > 0 then
		UpdateRewardFrame();
	end
end

function UpdateRewardFrame()
	local icon = getglobal("GameRewardFrameIcon");
	local iconName = getglobal("GameRewardFrameIconName");
	local getBtn = getglobal("GameRewardFrameGetBtn");

	SetItemIcon(icon, t_RewardItems[1].id);
	local itemDef = DefMgr:getItemDef(t_RewardItems[1].id);
	if t_RewardItems[1].num ~= nil then
		iconName:SetText(itemDef.Name.."×"..t_RewardItems[1].num);
	else
		iconName:SetText(itemDef.Name);
	end

	if t_RewardItems[1].title ~= nil then
		getglobal("GameRewardFrameTitleName"):SetText(t_RewardItems[1].title);
	end
	if not getglobal("GameRewardFrame"):IsShown() then
		getglobal("GameRewardFrame"):Show();
	end

	getglobal("GameRewardFrameGetBtnEffect1"):SetUVAnimation(100, false);
	table.remove(t_RewardItems, 1);
end

function GameRewardFrame_OnShow()
end

function GameRewardFrameGetBtn_OnClick()
	if #(t_RewardItems) > 0 then
		UpdateRewardFrame();
	else
		--植物升级得到的奖励
		if IsChestTreeLevelUp then
			IsChestTreeLevelUp = false;
		end

		getglobal("GameRewardFrame"):Hide();
	end
	if getglobal("HomeChestFrame"):IsShown() and  PropsType~=nil then
		if PropsType == 0	then
			HomeChestFrameStashBtn_OnClick();
		else
			getglobal("PokedexFrame"):Show();
		end
		PropsType = nil;
	end
end


--回调
function cb_getZhishu201803OthersList( ret )
	Log( "call cb_getZhishu201803OthersList, size=" .. #ret )
	--var_dump( ret )
	local userlist_ = {};

	--如果自己已经完成，加在第一位
	if 	ns_ma.reward_list and
	    ns_ma.reward_list.zhishu201803 and
		ns_ma.reward_list.zhishu201803.txt then		

		local user_ = {};
		user_.seq      = ns_ma.reward_list.zhishu201803.seq
		user_.uin      = AccountManager:getUin()
		user_.nickname = AccountManager:getNickName()
		user_.txt      = ns_http.func.base64_decode(ns_ma.reward_list.zhishu201803.txt)

		--敏感词
		user_.nickname = ReplaceFilterString(user_.nickname)
		user_.txt      = ReplaceFilterString(user_.txt)

		userlist_[ #userlist_ + 1 ] = user_;
	end


	for i=1, #ret do
		Log( i .. " " .. ret[i] )
		local t_ = split( ret[i], "|" )		
		local user_ = {};
		user_.seq = t_[2]
		user_.uin = t_[3]
		user_.nickname =  ns_http.func.base64_decode( t_[4] )
		user_.txt      =  ns_http.func.base64_decode( t_[5] )

		--敏感词
		user_.nickname = ReplaceFilterString(user_.nickname)
		user_.txt      = ReplaceFilterString(user_.txt)

		userlist_[ #userlist_ + 1 ] = user_;
		--var_dump( user_ )
	end
	

	
	
	InitPlantTree(userlist_)
end	

--获得植树节其他玩家列表
function  WWW_getZhishu201803OthersList( num_ )
	local uin_ = AccountManager:getUin();
		if  uin_ and uin_ >= 1000  then
		local http_req_url = g_http_root.."miniw/php_cmd?act=get_zhishulist&read=" .. num_ .. "&" .. http_getS1()	
		--回调
		ns_http.func.rpc( http_req_url, cb_getZhishu201803OthersList, nil, nil, true );  --发送http请求	
	end
end

-------------------------------------------------------ChannelRewardFrame--------------------------------------------
_G.ChannelRewardData = {
	gift = {},
	taskId = 0,
}
function UpdateChannelRewardFrame(gift, taskId)
	local apiId = ClientMgr:getApiId()
	if apiId == 13 then -- oppo
		getglobal("ChannelRewardFrameTitleFont"):SetText(GetS(1326, "OPPO"));
		getglobal("ChannelRewardFrameContent"):SetText(GetS(1327, GetS(1328)));
		getglobal("ChannelRewardFrameGameCenterBtn"):Show();
	elseif apiId == 36 then -- vivo
		getglobal("ChannelRewardFrameTitleFont"):SetText(GetS(1326, "VIVO"));
		getglobal("ChannelRewardFrameContent"):SetText(GetS(1327, GetS(1329)));
		getglobal("ChannelRewardFrameGameCenterBtn"):Hide();
	end

	if gift and gift[1] then
		SetItemIcon(getglobal("ChannelRewardFrameReward"), gift[1].id);
		local itemDef = DefMgr:getItemDef(gift[1].id);
		if itemDef then
			local text = itemDef.Name.."×"..gift[1].num;
			getglobal("ChannelRewardFrameRewardName"):SetText(text);
		end
	end

	ChannelRewardData.gift = gift;
	ChannelRewardData.taskId = taskId;
end

function UpdateChannelRewardReceiveBtnState()
	-- body
	local list = ns_ma.reward_list[ChannelRewardData.taskId];
	
	if list and list.stat == 1 then
		getglobal("ChannelRewardFrameReceiveBtnNormal"):SetTexUV("hdfl_btn_lq01");
		getglobal("ChannelRewardFrameReceiveBtnName"):SetText(GetS(3028));
	elseif list and list.stat == 2 then
		getglobal("ChannelRewardFrameReceiveBtnNormal"):SetTexUV("hdfl_btn_ylq");
		getglobal("ChannelRewardFrameReceiveBtnName"):SetText(GetS(3029));
	else
		getglobal("ChannelRewardFrameReceiveBtnNormal"):SetTexUV("hdfl_btn_lq02");
		getglobal("ChannelRewardFrameReceiveBtnName"):SetText(GetS(3028));
	end
end

function ChannelRewardFrame_OnShow()
	print("ChannelRewardFrame_OnShow")
	UpdateChannelRewardReceiveBtnState();
end

function ChannelRewardFrameCloseBtn_OnClick()
	getglobal("ChannelRewardFrame"):Hide();
end

function ChannelRewardFrameReceiveBtn_OnClick()

	Log( "call ChannelRewardFrameReceiveBtn_OnClick" )

	local task_id = ChannelRewardData.taskId;
	local gift_   = ChannelRewardData.gift;

	--是否可以领取
	if  ns_ma.reward_list[task_id] and ns_ma.reward_list[task_id].stat and ns_ma.reward_list[task_id].stat == 1 then
		--可以领取
	else
		Log("stat not 1")
		return
	end

	--如果服务发来奖励
	if  ns_ma.reward_list[task_id] and ns_ma.reward_list[task_id].gift then
		gift_ = ns_ma.reward_list[task_id].gift;
	end

	--检查仓库是否已满
	local t_reward_id = {};
	for i=1,#(gift_) do
		table.insert(t_reward_id,gift_[i].id);
	end
	local true_or_false = AccountManager.itemlist_can_add and AccountManager:itemlist_can_add(t_reward_id) or true;
	if true_or_false == false then
		StashIsFullTips();
		return;
	end

	ns_ma.func.requestAward(task_id);

	--将这个任务设置为已经领取
	if  ns_ma.reward_list[task_id] and ns_ma.reward_list[task_id].stat then
		ns_ma.reward_list[task_id].stat = 2;  --已经领取
	end

	UpdateChannelRewardReceiveBtnState();
	getglobal("MiniLobbyFrameTopChannelRewardBtnRedTag"):Hide();
end

function ChannelRewardFrameGameCenterBtn_OnClick()
	ClientMgr:sdkGameCenter();
end


-----------------------------------------TreasuryFrame------------------------------------------
local exchangeItemNum=20;
local goodsItemNum = 5;
local exchangeItemIndex = 0;
local TS_giftList={};


function TreasuryFrame_OnShow() --迷你宝库界面显示

	TreasuryFrame_dataSort(); ----排序
	if isTreasuryCanExchange() then
		getglobal("MiniTreasuryBtnRedTag"):Show();
	else
		getglobal("MiniTreasuryBtnRedTag"):Hide();
	end

	TreasuryFrame_Layout();
	TreasuryFrame_ShowDetail();
	
end

function TFBtnTemplate_OnMouseEnter_PC()

	if getglobal("ExtractPropFrame"):IsShown() then
		return;
	end

	TreasuryFrame_GoodsItemOnClick();
end

function TFBtnTemplate_OnMouseLeave_PC()
	HideMTipsInfo();
end

function TreasuryFrame_GoodsItemOnClick() --物品按钮点击提示界面显示
	local id = this:GetClientID();
	local parentId = this:GetParentFrame():GetClientID();
	local treasuryData = TS_giftList;
	local itemId;

	if id ==1 then 
		itemId = treasuryData[parentId].id ;
	else 
		local giftId = id -1;
		itemId= treasuryData[parentId].gift[giftId].id;
	end

	SetMTipsInfo(-1, this:GetName(), true, itemId);
end

function ExchangeBtn_OnClick() --兑换按钮点击方法
	exchangeItemIndex = this:GetParentFrame():GetClientID();
	TreasuryItemExchange();
	ExchangeBtnState();
end

-------迷你宝库逻辑---------------------------------------

-- 获取宝库数据的共用函数
function GetTreasuryData()
    -- 先检查 ext_gift 是不是表格
    if type(ns_ma.ext_gift) ~= "table" then
        return nil, nil
    end
    
    -- 初始化 user_data
    if ns_ma.ext_gift.user_data == nil then
        ns_ma.ext_gift.user_data = {
            guoqing201810 = {
                score = 0,
                limit = {}
            }
        }
    end
    
    local userdata = ns_ma.ext_gift.user_data.guoqing201810
    local treasuryData = ns_ma.ext_gift.user_data.guoqing201810.trade  -- 修复：加上 user_data
    
    return userdata, treasuryData
end

function isTreasuryCanExchange()
    local userdata, treasuryData = GetTreasuryData()
    
    if treasuryData == nil then
        return false
    end
    
    if userdata.score >= 0 then
        for k, v in pairs(treasuryData) do
            if userdata.limit == nil then
                userdata.limit = {}
                userdata.limit[v.seq] = 0
            end
            
            if userdata.limit[v.seq] == nil then
                userdata.limit[v.seq] = 0
            end
            
            if v.num <= userdata.score and v.limit > userdata.limit[v.seq] then
                return true
            end
        end
    end
    
    return false
end

function TreasuryFrame_dataSort()
    local userdata, treasuryData = GetTreasuryData()
    
    if treasuryData == nil then
        return
    end
    
    local sortList = {}
    local index = 1
    
    -- 第一轮：积分足够且可兑换
    if userdata.score >= 0 then
        for k, v in pairs(treasuryData) do
            if userdata.limit == nil then
                userdata.limit = {}
                userdata.limit[v.seq] = 0
            end
            
            if userdata.limit[v.seq] == nil then
                userdata.limit[v.seq] = 0
            end
            
            if v.num <= userdata.score and v.limit > userdata.limit[v.seq] then
                sortList[index] = v
                index = index + 1
            end
        end
    end
    
    -- 第二轮：积分不足但还有兑换次数
    if userdata.score >= 0 then
        for k, v in pairs(treasuryData) do
            if userdata.limit == nil then
                userdata.limit = {}
                userdata.limit[v.seq] = 0
            end
            
            if userdata.limit[v.seq] == nil then
                userdata.limit[v.seq] = 0
            end
            
            if v.num > userdata.score and v.limit > userdata.limit[v.seq] then
                sortList[index] = v
                index = index + 1
            end
        end
    end
    
    -- 第三轮：兑换次数已用完
    for k, v in pairs(treasuryData) do
        if userdata.limit == nil then
            userdata.limit = {}
            userdata.limit[v.seq] = 0
        end
        
        if userdata.limit[v.seq] == nil then
            userdata.limit[v.seq] = 0
        end
        
        if v.limit <= userdata.limit[v.seq] then
            sortList[index] = v
            index = index + 1
        end
    end
    
    if #sortList ~= #treasuryData then
        Log("sort list is error:TreasuryFrame_dataSort()")
        return
    end
    
    TS_giftList = sortList
end

function TreasuryFrame_Layout() --迷你宝库界面布局
	local ui_exchangeItem;
	local ui_goodsItem;
	local exchangeItemName ="TreasuryExchangeItem";
	local goodsItemName="GoodsRight";

	local treasuryData = TS_giftList;

	local height = 0;

	for i =1,exchangeItemNum do
		ui_exchangeItem=getglobal(exchangeItemName..i);
		if #treasuryData>= i then
			ui_exchangeItem:Show();
			ui_exchangeItem:SetPoint("top","ActivityFrameTreasuryExchangeListPlane","top" ,0 ,height );
			height = ui_exchangeItem:GetHeight()+height + 15;
			ui_exchangeItem:SetClientID(i);
			local num = #treasuryData[i].gift;
			for j =1 ,goodsItemNum do
				ui_goodsItem=getglobal(exchangeItemName..i..goodsItemName..j);
				if j<= num then
					ui_goodsItem:Show();
					ui_goodsItem:SetClientID(j);
				else
					ui_goodsItem:Hide();
				end
			end

		else
			ui_exchangeItem:Hide();
		end
	end

	getglobal("ActivityFrameTreasuryExchangeListPlane"):SetHeight(height);
end

function TreasuryFrame_ShowDetail() --迷你宝库显示内容
	local ui_frame;

	local treasuryData = ns_ma.ext_gift.guoqing201810;
	if ns_ma.ext_gift.user_data==nil then
		ns_ma.ext_gift["user_data"]={
			guoqing201810={
				score=0;
				limit={};
			},
		};
	end
	local userdata = ns_ma.ext_gift.user_data.guoqing201810;

	ui_frame = getglobal("ActivityFrameTreasuryTime");
	ui_frame:SetText(treasuryData.txt1);

	ui_frame = getglobal("ActivityFrameTreasuryIntroduceTitle");
	ui_frame:SetText(treasuryData.txt2);

	local exchangeItemName="TreasuryExchangeItem";
	local goodsLItemName="GoodsLeft";
	local goodsRItemName="GoodsRight";

	local colorred="#cFF0000";
	local colorgreen="#c008000";
	local colorend="#n";

	for i = 1 ,#TS_giftList do 
		local index = 1;
		local seq = TS_giftList[i].seq;
		ui_frame=getglobal(exchangeItemName..i..goodsLItemName);
		ui_frame:SetClientID(index);
		index = index +1;

		ui_frame=getglobal(exchangeItemName..i..goodsLItemName.."Icon");
		SetItemIcon(ui_frame,TS_giftList[i].id);

		ui_frame=getglobal(exchangeItemName..i..goodsLItemName.."Num");
		local num;

		if userdata.score >= TS_giftList[i].num then 
			num =colorgreen.. userdata.score..colorend .."/".. TS_giftList[i].num;
		else
			num =colorred.. userdata.score..colorend.."/".. TS_giftList[i].num;
		end

		ui_frame:SetText(num);

		for j =1 ,#TS_giftList[i].gift do

			ui_frame=getglobal(exchangeItemName..i..goodsRItemName..j); 
			ui_frame:SetClientID(index);
			index = index +1;

			ui_frame=getglobal(exchangeItemName..i..goodsRItemName..j.."Icon");
			SetItemIcon(ui_frame,TS_giftList[i].gift[j].id);
			
			ui_frame=getglobal(exchangeItemName..i..goodsRItemName..j.."Num");
			ui_frame:SetTextColor(253,253,222);
			ui_frame:SetText(TS_giftList[i].gift[j].num);

		end

		ui_frame=getglobal(exchangeItemName..i.."EXNum");
		if userdata.limit==nil or  userdata.limit[seq]==nil then
			num = TS_giftList[i].limit.."/".. TS_giftList[i].limit;
		else
			local restNum=TS_giftList[i].limit - userdata.limit[seq]
			if restNum == 0 then 
				restNum = colorred..restNum..colorend;
			else 
				restNum= colorgreen..restNum..colorend;
			end
			num = restNum.."/".. TS_giftList[i].limit;
		end

		ui_frame:SetText(num);

		exchangeItemIndex=i;
		ExchangeBtnState();
	end

end

function TreasuryItemExchange() --兑换按钮点击
	local url; --合成接口

	local treasuryData = ns_ma.ext_gift.guoqing201810;
	local userdata = ns_ma.ext_gift.user_data.guoqing201810;
	local seq = TS_giftList[exchangeItemIndex].seq;

	if userdata == nil and userdata.limit[seq]==nil then return end
	if TS_giftList[exchangeItemIndex] == nil then return end
	if exchangeItemIndex == 0 then return end
	--判断满足条件
	if userdata.limit==nil or userdata.limit[seq]==nil or userdata.limit[seq]<TS_giftList[exchangeItemIndex].limit  then
		if TS_giftList[exchangeItemIndex].num<=userdata.score then
			url= g_http_root .. "miniw/php_cmd?act=do_trade_items&seq="..seq.."&atype=guoqing201810&"..http_getS1();
			ns_http.func.rpc(url, ExchangeItem_Cb);
		end
	end
	
end

function ExchangeItem_Cb(ret)
	var_dump( ret )
	if ret.ret==0 then
		ns_ma.ext_gift.user_data.guoqing201810=ret.guoqing201810;

		if ret.gift==nil then
			Log("trade gift is nil ");
		else
			if  AccountManager.notify_data_update then
				AccountManager:notify_data_update()
			end
			SetGameRewardFrameInfo("兑换奖励", ret.gift, "");
		end
	else 
		Log("trade is fail ,error:"..ret.msg);
		--TODO 提示信息
	end

	getglobal("ActivityFrameTreasury"):Show();

end

function ExchangeBtnState() -- 按钮状态改变

	if exchangeItemIndex == 0 then return end 
	local treasuryData = ns_ma.ext_gift.guoqing201810;
	if ns_ma.ext_gift.user_data==nil then
		ns_ma.ext_gift["user_data"]={
			guoqing201810={
				score=0;
				limit={};
			},
		};
	end
	local userdata = ns_ma.ext_gift.user_data.guoqing201810;
	local seq = TS_giftList[exchangeItemIndex].seq;

	local ui_btn1=getglobal("TreasuryExchangeItem"..exchangeItemIndex.."ExchangeBtn");
	local ui_btn1Text = getglobal("TreasuryExchangeItem"..exchangeItemIndex.."ExchangeBtnText");
	local ui_btn1Icon=getglobal("TreasuryExchangeItem"..exchangeItemIndex.."ExchangeBtnNormal");
	local ui_btn2=getglobal("TreasuryExchangeItem"..exchangeItemIndex.."FinishBtn");

	if userdata.limit[seq] >= TS_giftList[exchangeItemIndex].limit then
		ui_btn1:Hide();
		ui_btn2:Show();
	else
		ui_btn1:Show();
		ui_btn2:Hide();
		ui_btn2:Disable();

		ui_btn1Icon:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
		if TS_giftList[exchangeItemIndex].num>userdata.score then
			ui_btn1Text:SetText(GetS(609));	
			ui_btn1Icon:SetTexUV("hdfl_btn_lq02");
			ui_btn1:Disable();
		else
			ui_btn1Text:SetText(GetS(460));
			ui_btn1Icon:SetTexUV("hdfl_btn_lq01");
			ui_btn1:Enable();
		end	
		exchangeItemIndex = 0;
		return;
	end
	exchangeItemIndex = 0;
end
