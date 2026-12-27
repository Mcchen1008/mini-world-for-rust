CreateMapGuideStep = 0;
--断网提示是否被点击过 点击过后不在提示
local isOffNetworkHint = true;
---------------------------------------------------------Top---------------------------------
local isQQBlueVipBtnLongPressing = false;
local is7k7kBlueVipBtnLongPressing = false;

function MiniLobbyFrameTopMiniBean_OnClick()
	if getglobal("BeanConvertFrame"):IsShown() then
		getglobal("BeanConvertFrame"):Hide();
	else
		getglobal("BeanConvertFrame"):Show();
	end
	
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyMiniBeanBtn");
end

function MiniLobbyFrameTopMiniCoin_OnClick()
	--luoshun 判断是否绑定邮箱
	--getglobal("MiniLobbyFrameBirthSelect"):Show();

	if if_check_bind_email_recharge() and AccountManager.hasBindedEmail then
		local result = AccountManager:hasBindedEmail();
		if result == 0 then
			--未绑定邮箱
			-- getglobal("BindingPhoneEmailFrame"):Show();
			print("luoshun BindingPhoneEmailFrame hasBindedEmail: ", result);
			AccountFrameBindingEmailAcountBtn_OnClick();
		elseif result == -1 then
			--无法获取到信息
			print("BindingPhoneEmailFrame hasBindedEmail: ", result);
			-- Log("BindingPhoneEmailFrame 无法获取到信息");
		elseif result == 1 then
			--已绑定邮箱
			print("BindingPhoneEmailFrame hasBindedEmail: ", result);
			-- Log("BindingPhoneEmailFrame 已绑定邮箱");
		end
	end

	getglobal("MiniLobbyFrame"):Hide();

	if t_LLIsUseNewStoreRoleFrame then
		--LLDO:新商城
		NewStoreFrameTopMyMiniCoin_OnClick();
	else
		StoreFrameMiniCoinBtn_OnClick();
	end

	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyMiniCoinBtn");

end

function MiniLobbyFrameTopSetting_OnClick()
	GongNengFrameSetGNBtn_OnClick();

	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbySettingBtn");
end

function MiniLobbyFrameTopMail_OnClick()
	getglobal("MailFrame"):Show();
	--getglobal("ReplayTheaterFrame"):Show();
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyMailBtn");
end

function MiniLobbyFrameTopActivity_OnClick()
	--默认打开公告
	--getglobal("ReplayTheaterFrame"):Hide();
	

	local AdvertFrame = getglobal("AdvertFrame");
	if AdvertFrame:IsShown() then
		--opened
	else
		AdvertFrame:Show();
	end

	-- luoshun 从OPPO和VIVO游戏中心启动游戏时给予奖励
	if ClientMgr.isSdkToStartGame and ClientMgr.getApiId then
		local apiId = ClientMgr:getApiId();
		if (apiId == 13 or apiId == 36) and ClientMgr:isSdkToStartGame() then
			WWW_ma_start_game_out(apiId)
		end
	end

	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyActivityBtn");
end

function MiniLobbyFrameTopQQBlueVipBtn_OnClick()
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

function MiniLobbyFrameTopQQBlueVipBtn_OnMouseEnter()
	if ClientMgr:isPC() then
		getglobal("VipQQBtnTipsPC"):Show();
	end
end

function MiniLobbyFrameTopQQBlueVipBtn_OnMouseLeave()
	if ClientMgr:isPC() then
		getglobal("VipQQBtnTipsPC"):Hide();
	end
end

function MiniLobbyFrameQQBlueVipBtn_OnMouseDown()
	isQQBlueVipBtnLongPressing = false;
end

function MiniLobbyFrameQQBlueVipBtn_MouseDownUpdate()
	if arg1 > 0.7 and (not isQQBlueVipBtnLongPressing) then
		isQQBlueVipBtnLongPressing = true;
		getglobal("VipQQHelpTipsMobile"):Show();
	end
end

--LLTODO:7k7k
function MiniLobbyFrameTop7k7kBlueVipBtn_OnClick()
	if ClientMgr:isPC() then
		ShowVip7k7kFrame();
	else
		
	end
end

function MiniLobbyFrameTop7k7kBlueVipBtn_OnMouseEnter()
	if ClientMgr:isPC() then
		getglobal("Vip7k7kBtnTipsPC"):Show();
	end
end

function MiniLobbyFrameTop7k7kBlueVipBtn_OnMouseLeave()
	if ClientMgr:isPC() then
		getglobal("Vip7k7kBtnTipsPC"):Hide();
	end
end

function MiniLobbyFrame7k7kBlueVipBtn_OnMouseDown()
	is7k7kBlueVipBtnLongPressing = false;
end

function MiniLobbyFrame7k7kBlueVipBtn_MouseDownUpdate()
	if arg1 > 0.7 and (not is7k7kBlueVipBtnLongPressing) then
		is7k7kBlueVipBtnLongPressing = true;
		--getglobal("VipQQHelpTipsMobile"):Show();
	end
end
-------------------------------------------QQ会员----------------------------------------------------
WaitQQUserInfo = false;
WaitQQLoginResult = 0;	--0等待登录返回 1登录失败 2登录成功
WaitQQVipRewardState = false;
function MiniLobbyFrameTopQQVipBtn_OnClick()
	getglobal("MiniLobbyFrameTopQQVipBtnRedTag"):Hide();
	if not AccountManager:getNoviceGuideState("qqvip") then
		AccountManager:setNoviceGuideState("qqvip", true);
	end

	if next(vip.QQUserInfo) == nil then	--没有会员信息
		getglobal("LoadLoopFrame3"):Show();
		WaitQQUserInfo = true;
		WaitQQLoginResult = 0;
		WaitQQVipRewardState = true;
		local index = 0;
		if not SdkManager:checkQQLogin() then	--没登录	
			for i=1, 10 do
				index = i;
				if WaitQQLoginResult > 0 then
					if WaitQQLoginResult == 1 then		--登录失败
						Log("kekeke QQLogin is fail");
						ShowGameTips(GetS(1166), 3);
						ShowVipQQFrame();
						getglobal("LoadLoopFrame3"):Hide();
						return;
					else
						break;
					end
				end
				threadpool:wait(0.5);
			end
		end
		Log("kekeke QQLogin success:"..index);
		index = 0;
		for i=1, 10 do							--等用户信息
			index = i;
			if not WaitQQUserInfo then
				break;
			end
			threadpool:wait(0.5);
		end
	
		Log("kekeke QQUesrinfo success:"..index);

		if next(vip.QQUserInfo) == nil then	--还是没有会员信息
			ShowGameTips(GetS(1166), 3);
			Log("kekeke QQUesrinfo is nil");
		else
			Log("kekeke Vip is_qq_vip:"..vip.QQUserInfo.is_qq_vip);
			Log("kekeke Vip is_qq_year_vip:"..vip.QQUserInfo.is_qq_year_vip);
			Log("kekeke Vip is_svip:"..vip.QQUserInfo.is_svip);
	
			index = 0;
			if vip.isQQVip then 
				for i=1, 3 do					--等待奖励状态结果
					index = i;
					if not WaitQQVipRewardState then
						break;
					end
					threadpool:wait(1);
				end
			end
		end

		ShowVipQQFrame();
		getglobal("LoadLoopFrame3"):Hide();
	else
		ShowVipQQFrame();
	end

--	ShowVipQQFrame();
end
------------------------------------------------------------------------------------------------------

function MiniLobbyFrameTop4399LoginBtn_OnClick()
	if AccountManager:isBindTPAccount() or IsTPLogin() then
		getglobal("Login4399Frame"):Show();
	else
		TP4399LoginType = 1;
		ClientMgr:sdkLogin();
	end
end

-----------------------------------------------------------------------------------------------------

--LLDO:点击按钮, 则保存当天红点标记, 之后当天不显示红点.
--暂时去掉uin, 因为在onload()函数中获取到的uin==-1
function MiniLobbyFrameTopQQZoneExternalLink_HandleRedTagFlag(bFlag)
	local filename = "QQZoneExternalLinkSaveRedTagFlag";
	local uin = AccountManager:getUin();
	local timestamp = AccountManager:getSvrTime() or os.time();
	local day = math.floor(timestamp / (60 * 60 * 24) );

	Log("MiniLobbyFrameTopQQZoneExternalLink_HandleRedTagFlag:");
	if uin and day then
		filename = filename .. uin;
		Log("filename = " .. filename);
		Log("day = " .. day);
		Log("uin = " .. uin);

		if bFlag then
			Log("Save:");
			container:save_to_file(filename, day);
			getglobal("MiniLobbyFrameTopQQZoneExternalLinkBtnRedTag"):Hide();
		else
			Log("Get:");
			local day_FromFile = container:load_from_file(filename);

			if day_FromFile then
				Log("day_FromFile = " .. day_FromFile);

				if day_FromFile == day then
					--今天已经点击过了, 则不显示红点.
					getglobal("MiniLobbyFrameTopQQZoneExternalLinkBtnRedTag"):Hide();
				else
					--没点击, 需要显示
					getglobal("MiniLobbyFrameTopQQZoneExternalLinkBtnRedTag"):Show();
				end
			else
				getglobal("MiniLobbyFrameTopQQZoneExternalLinkBtnRedTag"):Show();
			end
		end
	end
end

function MiniLobbyFrameTopQQZoneExternalLink_IsShowRedTag()
	Log("MiniLobbyFrameTopQQZoneExternalLink_IsShowRedTag:");
end

-----------------------------------------------------------------------------------------------------
function MiniLobbyFrameTopQQZoneExternalLink_OnClick()
	--qq大厅版跳转连接
	SdkManager:BrowserShowWebpage(ns_version.qq_hall_btn.url);

	--保存红点显示标志
	MiniLobbyFrameTopQQZoneExternalLink_HandleRedTagFlag(true);
end

-----------------------------------------------------------------------------------------------------
function MiniLobbyFrameTopYYBForumBtn_OnClick()
	ClientMgr:sdkForum();
end
-----------------------------------------------------------------------------------------------------
function MiniLobbyFrameTopQQBuLuoBtn_OnClick()
	if SdkManager:openQQBuLuo() then
		WWW_ma_qq_member_action('nil', 'qq_member_buluo', 1, ns_ma.func.download_callback_empty);
	end
end
-----------------------------------------------------------------------------------------------------
function MiniLobbyFrameTopOppoForumBtn_OnClick()
	ClientMgr:sdkForum();
end

function MiniLobbyFrameTopVivoForumBtn_OnClick()
	SdkManager:BrowserShowWebpage("https://gamembbs.vivo.com.cn/mvc/module?id=316");
end
-----------------------------------------------------------------------------------------------------
function UpdateChannelRewardBtn()
	local apiId = ClientMgr:getApiId()
	local task = ns_ma.server_config_start_game_out;
	if task.task_conditions and task.task_conditions.start_game_out and task.task_conditions.start_game_out == apiId then
		getglobal("MiniLobbyFrameTopChannelRewardBtn"):Show();
		if apiId == 13 then  --oppo
			getglobal("MiniLobbyFrameTopChannelRewardBtnNormal"):SetTexUV("channel1");
			getglobal("MiniLobbyFrameTopChannelRewardBtnPushedBG"):SetTexUV("channel1");
		elseif apiId == 36 then --vivo
			getglobal("MiniLobbyFrameTopChannelRewardBtnNormal"):SetTexUV("channel2");
			getglobal("MiniLobbyFrameTopChannelRewardBtnPushedBG"):SetTexUV("channel2");
		end

		UpdateChannelRewardFrame(task.gift, task.id);
	end
end

function MiniLobbyFrameTopChannelRewardBtn_OnClick()
	-- luoshun 从OPPO和VIVO游戏中心启动游戏时给予奖励
	if ClientMgr.isSdkToStartGame and ClientMgr.getApiId then
		local apiId = ClientMgr:getApiId();
		if (apiId == 13 or apiId == 36) and ClientMgr:isSdkToStartGame() then
			WWW_ma_start_game_out(apiId)
		end
	end

	getglobal("ChannelRewardFrame"):Show();
end
-------------------------------------------------------Center-----------------------------------------
function MiniLobbyFrameCenterLocalMap_OnClick()
	Log999( "call MiniLobbyFrameCenterLocalMap_OnClick" )
	checkS2tAuth();

	if CreateMapGuideStep == 1 then
		CreateMapGuideStep = 2;
	end
	getglobal("MiniLobbyFrame"):Hide();
	getglobal("LobbyFrame"):Show();

	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyLocalMapBtn");
end

function MiniLobbyFrameCenterLocalMap_OnMouseDown()
	getglobal("MiniLobbyFrameCenterLocalMapPic"):SetSize(480, 470);
end

function MiniLobbyFrameCenterLocalMap_OnMouseUp()
	getglobal("MiniLobbyFrameCenterLocalMapPic"):SetSize(483, 473);
end

function MiniLobbyFrameCenterMultiplayer_OnClick()
	checkS2tAuth();
	RequestLoginRoomServer();
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyMultiplayerBtn");
end

t_client_info = {};
local IsStartCollcectionOverseasNetWorkInfo = false;
function OverseasNetworkInformationCollection(ip,delay)
	Log("Collect Overseas Network Information");

	local roomip = "";
	local mapip = "";
	local friendip = "";
	local accountip = "";
	if CSMgr.getResolveDnsInfo then 
		roomip = CSMgr:getResolveDnsInfo("hwopenroom.mini1.cn");
		mapip = CSMgr:getResolveDnsInfo("hwshequ.mini1.cn");
		friendip = CSMgr:getResolveDnsInfo("hwfriend.mini1.cn");
		accountip = CSMgr:getResolveDnsInfo("hwacchm.mini1.cn");
	else
		Log("CSMgr.getResolveDnsInfo is nil");
	end

	local room_ping = ReceiveRoomPakcageTime - SendPackageTime;
	if room_ping < 0 then
		room_ping = 0;
	end
	local friend_ping = ReceiveFriendPakcageTime - SendPackageTime;
	if friend_ping < 0 then
		friend_ping = 0;
	end
	t_client_info = 
	{
		local_ip = ip,
		ip_list = 
		{
			openroom=
			{
				ip = roomip,
				ping = room_ping
			},
			map=
			{
				ip = mapip,
				ping = 666
			},
			friend=
			{
				ip = friendip,
				ping = friend_ping
			},
			acchm=
			{
				ip = accountip,
				ping = delay
			}
		}
	};
	t_client_info.Operator_NetworkType =gFunc_getOperatorAndNetworkType();
	if ClientMgr:getApiId() == 303 then	--海外谷歌安卓
		t_client_info.area = gFunc_getCountry();
		t_client_info.system = "android";
	elseif ClientMgr:getApiId() == 345 then --海外苹果ios
		t_client_info.area = gFunc_getCountry();
		t_client_info.system = "ios";
	else									--海外官方pc，steam pc
		if ClientMgr.getCountryFromIpAddress == nil then t_client_info.area = ""
		else t_client_info.area = ClientMgr:getCountryFromIpAddress(t_client_info.local_ip) end
		t_client_info.system = "windows";
	end
	IsStartCollcectionOverseasNetWorkInfo = true;

	if AccountManager.on_network_status_calllback then
		AccountManager:on_network_status_calllback(client_info);
	else
		print("AccountManager.on_network_status_calllback failed",3);
	end

	--if if_test_route_info() then
		--TraceRouteInfoTest(t_client_info);
	--end
end

t_traceRoute = {};
local traceRouteRoomIsEnd = false;
local traceRouteMapIsEnd = false;
local traceRouteFriendIsEnd = false;
local traceRouteAccountIsEnd = false;

function OnTraceRouteInfoResult(index,info)
	if index == 0 then
		t_traceRoute.room =loadstring("return ".. info)();
		traceRouteRoomIsEnd = true;
	elseif index == 1 then
		t_traceRoute.map = loadstring("return ".. info)();
		traceRouteMapIsEnd = true;
	elseif index == 2 then
		t_traceRoute.friend = loadstring("return ".. info)();
		traceRouteFriendIsEnd = true;
	elseif index == 3 then
		t_traceRoute.account = loadstring("return ".. info)();
		traceRouteAccountIsEnd = true;
	end
end

local traceRouteIsEnd =false;
function TraceRouteInfoStart()
	traceRouteIsEnd =false;
	if IsStartCollcectionOverseasNetWorkInfo then
		if ClientMgr.StartTraceRouteInfo then
			local t_traceRoomInfo = {};
			threadpool:work(function ()
				ClientMgr:StartTraceRouteInfo(t_client_info.ip_list.openroom.ip,t_client_info.ip_list.map.ip,t_client_info.ip_list.friend.ip,t_client_info.ip_list.acchm.ip);
				for i=0,72 do
					if traceRouteRoomIsEnd == true and traceRouteMapIsEnd == true and traceRouteFriendIsEnd == true and  traceRouteAccountIsEnd == true then
						
						if ClientMgr.EndTraceRoute then
							ClientMgr:EndTraceRoute();
						end
						traceRouteIsEnd = true;
						break;
					else
						threadpool:wait(5);
					end
				end
				
				traceRouteRoomIsEnd = false;
				traceRouteMapIsEnd = false;
				traceRouteFriendIsEnd = false;
				traceRouteAccountIsEnd = false;
				
				var_dump(t_traceRoute);
				print("----EndTraceRoute----");
			end);

		else
			print("ClientMgr.StartTraceRouteInfo is nil")
		end
	else
		print("---Insufficient collection condition---");
	end
end

function QueryTraceRouteResult()
	if traceRouteIsEnd and t_traceRoute and next(t_traceRoute) ~= nil then
		return t_traceRoute;
	else
		return {};
	end
end
--[[

function TraceRouteInfoTest(client_info)
	Log("-----TraceRouteInfoTest-----")
	if ClientMgr.StartTraceRouteInfo then
		local t_traceRoomInfo = {};
		threadpool:work(function ()
			ClientMgr:StartTraceRouteInfo(client_info.ip_list.openroom.ip,client_info.ip_list.map.ip,client_info.ip_list.friend.ip,client_info.ip_list.acchm.ip);
			for i=0,72 do
				if traceRouteRoomIsEnd == true and traceRouteMapIsEnd == true and traceRouteFriendIsEnd == true and  traceRouteAccountIsEnd == true then
					Log("----EndTraceRoute----");
					client_info.traceroute = t_traceRoute;
					if ClientMgr.EndTraceRoute then
						ClientMgr:EndTraceRoute();
					end
					break;
				else
					threadpool:wait(5);
				end
			end
			var_dump(client_info);
			if AccountManager.on_network_status_calllback then
				AccountManager:on_network_status_calllback(client_info);
			else
				ShowGameTips("AccountManager.on_network_status_calllback failed",3);
			end
			traceRouteRoomIsEnd = false;
			traceRouteMapIsEnd = false;
			traceRouteFriendIsEnd = false;
			traceRouteAccountIsEnd = false;
		end);
	else
		ShowGameTips("get trace route info is nil",3);
	end
end
--]]



function RequestLoginRoomServer()
	if ClientMgr:isMobile() and CheckHasCrackTools() then  --安装了破解软件，禁止联机
		return;
	end

	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end

	RoomFrameRequestLoginRoomServer();
end

function MiniLobbyFrameCenterMultiplayer_OnMouseDown()
	getglobal("MiniLobbyFrameCenterMultiplayerPic"):SetSize(346, 470);
end

function MiniLobbyFrameCenterMultiplayer_OnMouseUp()
	getglobal("MiniLobbyFrameCenterMultiplayerPic"):SetSize(349, 473);
end

function MiniLobbyFrameCenterMiniWorksBtnGuide_OnLoad()
	this:setUpdateTime(0.05);
end

local FingerScale = 1;
local ScaleSpeed = 0.1;
function MiniLobbyFrameCenterMiniWorksBtnGuide_OnUpdate()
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
	getglobal("MiniLobbyFrameCenterMiniWorksGuideFinger"):SetSize(width, height);
end

function MiniLobbyFrameCenterMiniWorks_OnClick()
	--统计
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyMiniWorksBtn");

	getglobal("MiniLobbyFrame"):Hide();
	getglobal("MiniWorksFrame"):Show();
end

function MiniLobbyFrameCenterMiniWorks_OnMouseDown()
	getglobal("MiniLobbyFrameCenterMiniWorksPic"):SetSize(384, 220);
end

function MiniLobbyFrameCenterMiniWorks_OnMouseUp()
	getglobal("MiniLobbyFrameCenterMiniWorksPic"):SetSize(387, 223);
end

function MiniLobbyFrameCenterHomeChest_OnClick()
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end
	if ClientMgr:getVersionParamInt("HomeChest", 1) ~= 1 then
		ShowGameTips(GetS(780), 3);
		return;
	end
	if GetFcmRate() == 0 then
		ShowAntiAddictionMsg(GetS(3693));
		return;
	end
	ClientMgr:testForLogcat("MiniLobbyFrameCenterHomeChest_OnClick(): 3");
	local apiid = ClientMgr:getApiId()
	ClientMgr:testForLogcat("ClientMgr:getApiId() == " .. tostring(apiid));
	if ClientMgr and apiid == 54 then 
		ShowGameTips("请前往OPPO游戏中心下载", 3);
		MessageBox(5, "请前往OPPO游戏中心下载", JumpToOppoGameCenter);
		return;
	end

	HomeChestMgr:requestChestTreeReq(AccountManager:getUin())
	getglobal("LoadLoopFrame"):Show();	

	--[[
	if not AccountManager:getNoviceGuideState("guidechestbtn") then
		AccountManager:setNoviceGuideState("guidechestbtn", true);
		getglobal("LobbyFrameHomeChestBtnUVAnimationTex"):Hide();
	end
	]]

	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyHomeChestBtn");
end

function JumpToOppoGameCenter(btn)
	if btn == "left" and ClientMgr and ClientMgr.jumpToOppoGameCenter then 
		ClientMgr:testForLogcat("JumpToOppoGameCenter()");
		ClientMgr:jumpToOppoGameCenter();
	end
end

function MiniLobbyFrameCenterHomeChest_OnMouseDown()
	getglobal("MiniLobbyFrameCenterHomeChestPic"):SetSize(384, 220);
end

function MiniLobbyFrameCenterHomeChest_OnMouseUp()
	getglobal("MiniLobbyFrameCenterHomeChestPic"):SetSize(387, 223);
end

local androidState = nil
local state = 1
function OnAndroidNetwork(networkState)
	state = networkState or 1;
	androidState = networkState
end

function GetNetworkState()
	--获取网卡状态 0异常 
	if androidState then return state end 
	local networkCardState = ClientMgr and ClientMgr.getNetworkState and ClientMgr:getNetworkState() or 1;
	if networkCardState == nil then
        state = 1;
		return 1;
	else
        state = networkCardState;
		return networkCardState;
	end
end

--刷新网络信号
function UpdateNetworkSignal()
	--主页面
	local LobbyNetworkBkg = getglobal("MiniLobbyFrameBottomNetworkBkg")
	--断网提示按钮
	local LobbyNoNetworkHintBt = getglobal("MiniLobbyFrameBottomNoNetworkHint")
	local LobbyNoNetworkHintTx = getglobal("MiniLobbyFrameBottomNoNetworkHintText")
	
	--联机大厅
	local RoomFramNetworkBkg = getglobal("RoomFrameTopNetChangeBtnNetworkWifi")
	
	--创意工坊
	local MiniWorksNetworkBkg = getglobal("MiniWorksFrameNetworkWifi")
	local MiniWorksNetworkStateText = getglobal("MiniWorksFrameStateText")
	local MiniWorksNoNetworkHintTx = getglobal("MiniWorksFrameNoNetworkHintText");
	
	local isNoNetwork = 1;
	local delayed = nil;
	
	if threadpool then		
		threadpool:work(function ()
			while true do
			--获取网络延时速度  
				delayed = AccountManager and AccountManager.get_network_delay and AccountManager:get_network_delay() or 250;
				--获取网络延时速度异常  默认使用 网络不佳处理
				if delayed == nil or delayed == 0 then
					delayed = 450;
				end
				
				isNoNetwork = GetNetworkState();
				
				if isNoNetwork == 1 then	
					--1最强 4网络异常
					if delayed > 0 and delayed <= 200 then
						isOffNetworkHint = true;
						
						LobbyNetworkBkg:SetTexUV("icon_wifi_2");
						RoomFramNetworkBkg:SetTexUV("icon_wifi_2");
						MiniWorksNetworkBkg:SetTexUV("icon_wifi_2");
						
						MiniWorksNoNetworkHintTx:Hide();
						LobbyNoNetworkHintBt:Hide();
						LobbyNoNetworkHintTx:Hide();
						UpdateMiniWorksStateFrame();
				elseif delayed > 200 and delayed <= 400 then	
						isOffNetworkHint = true;
						
						LobbyNetworkBkg:SetTexUV("icon_wifi_3");			
						RoomFramNetworkBkg:SetTexUV("icon_wifi_3");
						MiniWorksNetworkBkg:SetTexUV("icon_wifi_3");
					
						MiniWorksNoNetworkHintTx:Hide();
						LobbyNoNetworkHintBt:Hide();
						LobbyNoNetworkHintTx:Hide();
						UpdateMiniWorksStateFrame();
					else
						isOffNetworkHint = true;

						LobbyNetworkBkg:SetTexUV("icon_wifi_4");			
						RoomFramNetworkBkg:SetTexUV("icon_wifi_4");
						MiniWorksNetworkBkg:SetTexUV("icon_wifi_4");
						
						MiniWorksNoNetworkHintTx:Hide();
						LobbyNoNetworkHintBt:Hide();
						LobbyNoNetworkHintTx:Hide();
						UpdateMiniWorksStateFrame();
					end
				elseif isNoNetwork==2 then
					--1最强 4网络异常
					if delayed > 0 and delayed <= 200 then
						isOffNetworkHint = true;
						
						LobbyNetworkBkg:SetTexUV("icon_4g_6");
						RoomFramNetworkBkg:SetTexUV("icon_4g_6");
						MiniWorksNetworkBkg:SetTexUV("icon_4g_6");

						MiniWorksNoNetworkHintTx:Hide();
						LobbyNoNetworkHintBt:Hide();
						LobbyNoNetworkHintTx:Hide();
						UpdateMiniWorksStateFrame();
					elseif delayed > 200 and delayed <= 400 then	
						isOffNetworkHint = true;
						
						LobbyNetworkBkg:SetTexUV("icon_4g_7");
						RoomFramNetworkBkg:SetTexUV("icon_4g_7");
						MiniWorksNetworkBkg:SetTexUV("icon_4g_7");
					
						MiniWorksNoNetworkHintTx:Hide();
						LobbyNoNetworkHintBt:Hide();
						LobbyNoNetworkHintTx:Hide();
						UpdateMiniWorksStateFrame();
					else
						isOffNetworkHint = true;

						LobbyNetworkBkg:SetTexUV("icon_4g_8");
						RoomFramNetworkBkg:SetTexUV("icon_4g_8");
						MiniWorksNetworkBkg:SetTexUV("icon_4g_8");

						MiniWorksNoNetworkHintTx:Hide();
						LobbyNoNetworkHintBt:Hide();
						LobbyNoNetworkHintTx:Hide();
						UpdateMiniWorksStateFrame();
					end
				else
					LobbyNetworkBkg:SetTexUV("icon_wifi_1");
					RoomFramNetworkBkg:SetTexUV("icon_wifi_1");
					MiniWorksNetworkBkg:SetTexUV("icon_wifi_1");
					
					MiniWorksNetworkStateText:SetText(GetS(7323));
					LobbyNoNetworkHintBt:Hide();
					LobbyNoNetworkHintTx:Hide();
							
					if isOffNetworkHint then
						LobbyNoNetworkHintBt:Show();
						LobbyNoNetworkHintTx:Show();
						
						local lnnhText = GetS(7321);
						LobbyNoNetworkHintTx:SetText(lnnhText, 0, 0, 0);
						LobbyNoNetworkHintTx:ScrollFirst();	
					end
				end
				threadpool:wait(5);
			end
		end)
	end
end

------------------------------------------------------Bottom---------------------------------------------
local MiniLobbyFrameBottomShrink = false;
function MiniLobbyFrameBottomShrink_OnClick()
	if MiniLobbyFrameBottomShrink then
		MiniLobbyFrameBottomShrink = false;
	else
		MiniLobbyFrameBottomShrink = true;
	end
	UpdateBottomBtnState()

	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyShrinkBtn");
end

function MiniLobbyFrameBottomShop_OnClick()
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end

	getglobal("MiniLobbyFrame"):Hide();
	if t_LLIsUseNewStoreRoleFrame then
		--LLTO:test:新商城
		IsResetTempSeta = true
		getglobal("NewStoreFrame"):Show();
	else
		getglobal("StoreFrame"):Show();
	end

	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyStoreBtn");

	if not getkv("skin_work_redtag1") then
		setkv("skin_work_redtag1", true);
		getglobal("MiniLobbyFrameBottomShopRedTag"):Hide();
	end
end

function MiniLobbyFrameBottomAR_OnClick()
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end

	if ARControl and ARControl.SetARInletTag then
		if getglobal("MiniLobbyFrame"):IsShown() then
			ARControl:SetARInletTag(1)
			getglobal("MiniLobbyFrame"):Hide()
		end
	end

	ARPhotographBtn_OnClick();
end

function MiniLobbyFrameBottomBuddy_OnClick()
	InteractiveBtn_OnClick();
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyBuddyBtn");
end

function MiniLobbyFrameBottomNotice_OnClick()
	--getglobal("ReplayTheaterFrame"):Hide()
	GameSetFrameNoticeBtn_OnClick();
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyNoticeBtn");
end
-------------------订阅----------------------
function MiniLobbyFrameBottomSubscribe_OnClick()
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyFrameBottomSubscribeBtn");
	getglobal("SubscribeFrame"):Show();
end

function SubscribeFrameCloseBtn_OnClick()
	getglobal("SubscribeFrame"):Hide();
end

function SubscribeFrameWeChatBtn_OnClick()
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "SubscribeFrameWeChatBtn");
	local ur1="http://www.mini1.cn/follow_mnsjfszd.html";
	g_openBrowserUrlAuth(ur1);
end

function SubscribeFrameWeiboBtn_OnClick()
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "SubscribeFrameWeiboBtn");
	local ur1="https://weibo.com/p/1006066096473252/home?from=page_100606&mod=TAB#place";
	g_openBrowserUrlAuth(ur1);
end
-----------------------------------------------
function MiniLobbyFrameBottomNoticeText_OnClick()
	print("kekeke MiniLobbyFrameBottomNoticeText_OnClick", arg1, arg2);
	if arg1 ~= "LeftButton" then
		SdkManager:BrowserShowWebpage(arg2);
	end
end

function MiniLobbyFrameBottomNoticeText_OnMouseUp()
	print("kekeke MiniLobbyFrameBottomNoticeText_OnMouseUp", arg1, arg2);
end

function MiniLobbyFrameBottomCommunity_OnClick()
	Log( "call MiniLobbyFrameBottomCommunity_OnClick" );
	statisticsGameEvent(701, "%s", "OnClick", "%lls", "ShequBtn");

	if  ns_version.shequ and ns_version.shequ.url then
		open_http_link( ns_version.shequ.url, "posting" );
	end
end


function MiniLobbyFrameBottomFacebookThumbUp_OnClick()
	Log("MiniLobbyFrameBottomFacebookThumbUp_OnClick");
	if if_open_facebook_prize() then
		g_openBrowserUrlAuth( ns_version.facebook_prize.url );
	end
end

function MiniLobbyFrameBottomNoNetworkOff_OnClick()
	isOffNetworkHint=false;
	getglobal("MiniLobbyFrameBottomNetworkBkg"):SetTexUV("icon_wifi_1");
	local networkState = getglobal("MiniLobbyFrameBottomNoNetworkHint");
	if networkState:IsShown() then
		networkState:Hide();
		getglobal("MiniLobbyFrameBottomNoNetworkHintText"):Hide();
	end
end

--跳到社区某个帖子id
function MiniLobbyFrameBottomCommunity_with_info( shequ_info )
	Log( "call MiniLobbyFrameBottomCommunity_with_info" );
	if  ns_version.shequ and ns_version.shequ.url then
		local url_ = ns_version.shequ.url;
		if  string.find( url_, '%?' ) then
			url_ = url_ .. '&';
		else
			url_ = url_ .. '?';
		end
		url_ = url_ .. shequ_info
		open_http_link( url_, "posting" );
	end
end

function MiniLobbyFrameBottomUnion_OnClick()

end
------------------------------------------------MiniFrameGuide----------------------------------------
local isFirstClickGuide = 0;   --标识用户第一次点击界面引导

function MiniLobbyFrameGuideContentCloseBtn_OnClick()
	getglobal("MiniLobbyFrameGuide"):Hide();
	getglobal("MiniLobbyFrameCenterLocalMap"):SetFrameLevel(1000);
	getglobal("MiniLobbyFrameCenterMultiplayer"):SetFrameLevel(1000);
	getglobal("MiniLobbyFrameCenterMiniWorks"):SetFrameLevel(1000);
	getglobal("MiniLobbyFrameCenterHomeChest"):SetFrameLevel(1000);

	GameUIGuideStep = 0;
	CreateMapGuideStep = 1;
	CreateMapGuide();
	
end

function MiniLobbyFrameGuideContentNextBtn_OnClick()
	if GameUIGuideStep == 4 then	--完成
		MiniLobbyFrameGuideContentCloseBtn_OnClick();
	else
		isFirstClickGuide = 0;
		GameUIGuideStep = GameUIGuideStep+1;
		UpdateGameUIGuide();
	end
end

function CreateMapGuide()
	getglobal("MiniLobbyFrameCenterLocalMapFinger"):Hide();
	getglobal("CreateArchiveCreateFinger"):Hide();
	if CreateMapGuideStep == 1 then
		getglobal("MiniLobbyFrameCenterLocalMapFinger"):Show();
		statisticsGameEvent(901, '%s', "UIGuideLocalMapFinger","%d",GuideLobby,"save",true);
	elseif CreateMapGuideStep == 2 then
		getglobal("CreateArchiveCreateFinger"):Show();
		statisticsGameEvent(901, '%s', "UIGuideCreateMapFinger","%d",GuideLobby,"save",true);
	elseif CreateMapGuideStep == 3 then
		statisticsGameEvent(901, "%s", "UIGuideStarGame","%d",GuideLobby,"save",true);
	elseif CreateMapGuideStep == 4 then
		statisticsGameEvent(901, '%s', "GuideStarGame","%d",GuideLobby,"save",true);
	end
end
------------------------------------------------------------MiniLobbyFrame-------------------------
function MiniLobbyFrame_OnLoad()
	this:setUpdateTime(0.05);

	this:RegisterEvent("GE_WATCH_AD_RESULT");
	this:RegisterEvent("GE_TRACE_ROUTE_PARAM");
	this:RegisterEvent("TP_SCREEN_IMAGE_CAPTURER");

	local apiId = ClientMgr:getApiId()
	--Vip
	if ShowQQVipBtn() then
		getglobal("MiniLobbyFrameTopQQBlueVipBtn"):Show();
		--MiniLobbyFrameTopQQZoneExternalLink_HandleRedTagFlag(false);
	else
		getglobal("MiniLobbyFrameTopQQBlueVipBtn"):Hide();
		getglobal("MiniLobbyFrameTopQQZoneExternalLinkBtn"):Hide();
	end

	MiniLobbyFrameBottomShrink = false;

	getglobal("MiniLobbyFrameCenterLocalMapView"):setCameraWidthFov(30);
	getglobal("MiniLobbyFrameCenterLocalMapView"):setCameraLookAt(0, 0, -1800, 0, 200, 0);
	getglobal("MiniLobbyFrameCenterLocalMapView"):setActorPosition(-220, 0, 0);

	getglobal("MiniLobbyFrameCenterMultiplayerView"):setCameraWidthFov(30);
	getglobal("MiniLobbyFrameCenterMultiplayerView"):setCameraLookAt(0, 0, -1800, 0, 200, 0);
	getglobal("MiniLobbyFrameCenterMultiplayerView"):setActorPosition(-220, 0, 0);

	if apiId == 2 then --4399
		getglobal("MiniLobbyFrameTop4399LoginBtn"):Show();
	else
		getglobal("MiniLobbyFrameTop4399LoginBtn"):Hide();
	end

	if IsShouQChannel(apiId) then
		if apiId == 47 then
			getglobal("MiniLobbyFrameTopQQVipBtn"):Hide();
			getglobal("MiniLobbyFrameTopQQBlueVipBtn"):SetPoint("right", "MiniLobbyFrameTopActivity", "left", -99, 0);
		else
			getglobal("MiniLobbyFrameTopQQVipBtn"):Show();
		end
		getglobal("MiniLobbyFrameTopQQBuLuoBtn"):Show();
	else
		getglobal("MiniLobbyFrameTopQQVipBtn"):Hide();
		getglobal("MiniLobbyFrameTopQQBuLuoBtn"):Hide();
	end

	if apiId == 21 then --应用宝
		getglobal("MiniLobbyFrameTopYYBForumBtn"):Show();
	else
		getglobal("MiniLobbyFrameTopYYBForumBtn"):Hide();
	end

	if apiId == 13 then
		getglobal("MiniLobbyFrameTopOppoForumBtn"):Show();
	else
		getglobal("MiniLobbyFrameTopOppoForumBtn"):Hide();
	end

end

function MiniLobbyFrame_OnEvent()
	if arg1 == "GE_WATCH_AD_RESULT" then
		local ge = GameEventQue:getCurEvent();
		OnWatchADResult(ge.body.watchadresult.result);
	elseif arg1 == "GE_TRACE_ROUTE_PARAM" then
		local ge = GameEventQue:getCurEvent();
		OnTraceRouteInfoResult(ge.body.traceroute.index,ge.body.traceroute.traceInfo);
	elseif TP_SCREEN_IMAGE_CAPTURER then
		SetSnapshottypeValue(101)
		SnapshotForShare:requestSaveSnapshot();
	end
end

--LLDO:资源包下载全局变量
local mSrcPackDownloadParam = {
	checkTime = 0,
	needCkeck = false;
	path = "",
	size = 0;
};

--资源包下载完成检测
function CheckSrcPathIsDownComplete()
	if mSrcPackDownloadParam.checkTime >= 40 then
		mSrcPackDownloadParam.checkTime = 0;

		if mSrcPackDownloadParam.needCkeck then
			--检测
			Log("CheckSrcPathIsDownComplete: 1111");
			if ClientMgr:IsAllFileDownloadComplete() then
				mSrcPackDownloadParam.needCkeck = false;
				Log("XXXXdownload Successful!!!");
				ShowGameTips(GetS(9173), 3);
				statisticsGameEvent(10001, '%d', 4);
			end
		end
	else
		mSrcPackDownloadParam.checkTime = mSrcPackDownloadParam.checkTime + 1;
	end
end

--LLDO:是否有资源包需要下载
local m_bCheckIsHavePackNeedDown_ShowFlag = true;
function CheckIsHavePackNeedDownload(bNotPopBox)
	Log("CheckIsHavePackNeedDownload:");
	if ClientMgr:isPC() then
		Log("IsPC, return!");
		return;
	end

	--移动网络才弹
	if ClientMgr:getNetworkState() ~= 2 then
		Log("NetworkState ~= 2, return!");
		return;
	end

	--一次游戏只弹一次
	if m_bCheckIsHavePackNeedDown_ShowFlag then
		m_bCheckIsHavePackNeedDown_ShowFlag = false;
	else
		Log("NotFirst, return!");
		return;
	end

	local packNum = DefMgr:getFileToLoadNum();

	Log("CheckIsHavePackNeedDownload: packNum = " .. packNum);

	local nSumSize = ClientMgr:GetAllModFileSumSize();
	local nSize = string.format("%0.1f", nSumSize / 1048576);

	if nSize < 0.1 then nSize = 0.1 end
	local text = GetS(9174, "(" .. nSize .. "M)");

	if nSumSize and nSumSize > 0 then
		--有文件需要下载
		statisticsGameEvent(10001, '%d', 1);	--统计埋点
		MessageBox(25, text, function(btn)
				if btn == 'right' then
					--下载
					statisticsGameEvent(10001, '%d', 3);
					Log("right: downloading");
					ClientMgr:BeginDownloadAllFile();
					mSrcPackDownloadParam.checkTime = 0;
					mSrcPackDownloadParam.needCkeck = true;
					ClientMgr:setDownloadStop(false);
				elseif btn == "left" then
					statisticsGameEvent(10001, '%d', 2);
					ClientMgr:setDownloadStop(true);
				end
			end
		);
	end
end

local getVipRewardInfoCountdown = 3;	--每3s本地查询一次vip领奖信息，持续1min
local getVipRewardInfoTotalTime = 60;	--每3s本地查询一次vip领奖信息，持续1min
local MOVE_WIDTH_TICK = 2;
function MiniLobbyFrame_OnUpdate()
	local rich = getglobal("MiniLobbyFrameBottomNoticeText");
	if rich:IsShown() then
		local disx = rich:GetDispPosX() + MOVE_WIDTH_TICK;
		rich:SetDispPosX( disx )
		if disx - 10 > rich:getLineWidth(0) then
			rich:SetDispPosX( -380 )
		end
	end

	CheckVersionParamsLoaded();

	if getVipRewardInfoTotalTime >= 0 then
		getVipRewardInfoTotalTime = getVipRewardInfoTotalTime - arg1;
		getVipRewardInfoCountdown = getVipRewardInfoCountdown - arg1;
		if getVipRewardInfoCountdown <=0 then
			GongNengFrameVipBtnRefresh();
			getVipRewardInfoCountdown = 3;

			--刷新7k7kvip按钮
			IsShowVip7k7kBtn(getglobal("MiniLobbyFrameTop7k7kBlueVipBtn"));
		end
	end
	
	--CreateMapGuide
	local finger = getglobal("MiniLobbyFrameCenterLocalMapFinger");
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

	--LLTODO:家园红点
	if true then
		local chestInfosNum = HomeChestMgr:getChestInfosNum();

		getglobal("MiniLobbyFrameCenterHomeChestRedTag"):Hide();
		for i=1, chestInfosNum do
			local chestInfo = HomeChestMgr:getChestInfo(i-1);
			
			--Log("(LLTODO:)type="..chestInfo.type);
			--Log("(LLTODO:)GetFruitRealState(chestInfo)="..GetFruitRealState(chestInfo));
			if nil ~= AccountManager.check_chest_bonus and AccountManager:check_chest_bonus() then
				--赠送给新手的金果实
				getglobal("MiniLobbyFrameCenterHomeChestRedTag"):Show();
			elseif chestInfo.type ~= 1 and GetFruitRealState(chestInfo) == 2 then
				--非金果实, 且成熟了, 显示红点
				getglobal("MiniLobbyFrameCenterHomeChestRedTag"):Show();
			end
		end
	end
	--if ClientMgr:MonitorCommunityProcessIsClose() == true then
		--ClientMgr:setPause(false);
		--Log("Update GameUI...............................");
	--end

	--LLDO:资源包下载完成检测
	CheckSrcPathIsDownComplete();
end

-- 深度链接
local m_bHasCalledDeepLinkFromLogin = false; 
function MiniLobbyFrameDeepLink()
	local schemejson = ClientMgr:getSchemeJson();
	if schemejson then
		local t_scheme = JSON:decode(schemejson);
		if t_scheme and m_bHasCalledDeepLinkFromLogin == false then
			m_bHasCalledDeepLinkFromLogin = true;
			GameNewIntent(schemejson);
		end
	end
end

local MiniLobbyFrame_FirstShow = true;
function MiniLobbyFrame_OnShow()
	MiniLobbyFrameDeepLink();
	--欧盟未成年人保护协议
	ShowOverseaPolisyFrame();

	--统计
	if StatisticsNewWorldType == 1 then
		statisticsGameEvent(901, '%s', 'G000032')
	end
	
	--公告滚动test
	local brief = DefMgr:getStringDef(20503) or ""
	local rich = getglobal("MiniLobbyFrameBottomNoticeText");
	if brief ~= '' then
		rich:Show();
		rich:resizeRect( rich:GetTextExtentWidth( brief ), 26 );
		rich:SetText(brief, 242, 225, 199);
		rich:ScrollFirst();	
		rich:SetDispPosX( -380 );
		rich:SetWidth( 373 );
	else
		rich:Hide();
	end

	--角色信息
	SetRoleInfo();
	--迷你币、迷你豆
	getglobal("MiniLobbyFrameTopMiniCoinNum"):SetText(AccountManager:getAccountData():getMiniCoin());
	getglobal("MiniLobbyFrameTopMiniBeanNum"):SetText(AccountManager:getAccountData():getMiniBean());

	--刷新网络信号强度图标
	UpdateNetworkSignal();

	--设置ar按钮状态
	if (if_open_AR_lobby() and not ClientMgr:isPC()) or ClientMgr:getApiId() == 999 then
		ARControl:SetLobbyInletBtnShowState(true);
		getglobal("MiniLobbyFrameBottomAR"):Show()
	else
		ARControl:SetLobbyInletBtnShowState(false);
		getglobal("MiniLobbyFrameBottomAR"):Hide()
	end

	--4399
	--如果没有拉取到活动数据，不显示按钮
	if  ns_a4399 and ns_a4399.server_config and ns_a4399.server_config.gift then
		--发现有数据
		getglobal("MiniLobbyFrameTopActivity4399Btn"):Show();
	end
	--4399登录按钮
	if ClientMgr:getApiId() == 2 then
		Update4399LoginBtn();
	end

	CheckVersionParamsLoaded();

	--拉取分享活动信息
	if ShareGetMiniBeanType == 0 then
		AccountManager:requestShareGiftInfo();
	end

	--工坊引导
	--[[
	if not AccountManager:getNoviceGuideState("guideworks") then
		getglobal("MiniLobbyFrameCenterMiniWorksGuide"):Show();
	else
		getglobal("MiniLobbyFrameCenterMiniWorksGuide"):Hide();
	end
	]]

	--QQ
	GongNengFrameVipBtnRefresh();

	if  MiniLobbyFrame_FirstShow then
		
		--有网时上传新手埋点离线数据
		if ClientMgr:getNetworkState() == 1 then
			GuideOfflineDataUpload()
		end

		--外挂检测
		if ClientMgr:isPC() then
			threadpool:work(function ()
				while true do 
					if CheckPCHasCrackTools() then
						return;
					end
					threadpool:wait(120)
				end 
			end)
		end

		MiniLobbyFrame_FirstShow = false;
		local ip="";
		local accountDelay=0;
		if AccountManager.get_outer_ip_and_delay then
			ip,accountDelay= AccountManager:get_outer_ip_and_delay();
		end
		--local ip = "203.69.66.102";
		if ClientMgr:getApiId() > 300 and ip ~= "" and LoginSuccess == true then
			OverseasNetworkInformationCollection(ip,accountDelay);
			LoginSuccess = false;
		else
			Log("ip or accountDelay is nil");
		end

		InitServerUrls();

		MapServiceInit();

		WWW_get_cf_info();

		WWW_get_self_profile();             --拉取自己的profile

		--上报破解工具（安卓）
		if ClientMgr:getApiId() < 100 and not IsIosPlatform() then
			ReportCrackToolsInfo();
		end

		if CheckUinLogin(true) then
			ReqGetMailList(false);
		end

		--首次登录,防沉迷提醒LLTODO
		FirstAntiAddictionTip();

		--防沉迷
		if not AccountManager:isLogin() then	--没登录成功，检查一次 否则等登录成功的时候去检查
			CheckFcmAccount = true;
		end

		if CheckFcmAccount then
			CheckFcmAccount = false;
			CheckFcmAccountAudit();
		end

		if IsShouQChannel(ClientMgr:getApiId()) then
			if not AccountManager:getNoviceGuideState("qqvip") then
				Log("kekeke getNoviceGuideState qqvip false");
				getglobal("MiniLobbyFrameTopQQVipBtnRedTag"):Show();
			end
			StarThreadpoolRemindOpenVip();
		end

		--LLDO:是否下载资源包, 改为进入商城弹框
		--CheckIsHavePackNeedDownload();

		--读取人物动作表
		loadActionBarData()
	else
		--主界面打开时的定期事件
		check_global_timed_event();
	end

	--LLTODO:7K7K贵族按钮
	Log("minilobby.lua:7k7k vipbtn");
	IsShowVip7k7kBtn(getglobal("MiniLobbyFrameTop7k7kBlueVipBtn"));

	
	--活动红点
	UpdateActivityGNBtnRedTag();

	--底部按钮
	UpdateBottomBtnState();

	--主界面引导
	if GameUIGuideStep > 0 then

		getglobal("MiniLobbyFrameGuide"):Show();
		UpdateGameUIGuide();
	else
		getglobal("MiniLobbyFrameGuide"):Hide();
	end

	--创建地图引导
	CreateMapGuide();

	--LLTODO:官网PC,快速登录设置密码
	MNSJPC_FirstLoginSetPassWord();

	--LLDO:qq版本是否显示红点
	if ShowQQVipBtn() then
		MiniLobbyFrameTopQQZoneExternalLink_HandleRedTagFlag(false);
	end
	
	if  if_show_qq_hall_btn() then
		Log("show1")
		getglobal("MiniLobbyFrameTopQQZoneExternalLinkBtn"):Show();
	else
		Log("show2")
		getglobal("MiniLobbyFrameTopQQZoneExternalLinkBtn"):Hide();
	end
	
	if ClientMgr:getApiId() == 36 then
		getglobal("MiniLobbyFrameTopVivoForumBtn"):Show();
	else
		getglobal("MiniLobbyFrameTopVivoForumBtn"):Hide();
	end

	--获取avatar默认配置表数据
	if g_AvatarPartInfo_Table.Official.PartNum <= 0 then
		UpdateAvatarPartDefInfo()
	end
	
	if not getkv("skin_num") then
		setkv("skin_num",45)
	end
	
	if g_AvatarPartInfo_Table.Official.PartNum and getkv("skin_num") and g_AvatarPartInfo_Table.Official.PartNum > (getkv("skin_num")) then
		setkv("skin_work_redtag1", false);
		setkv("skin_work_redtag3", false);
		setkv("skin_num",g_AvatarPartInfo_Table.Official.PartNum)
	end
	
	if not getkv("skin_work_redtag1") then
		getglobal("MiniLobbyFrameBottomShopRedTag"):Show();
	else
		getglobal("MiniLobbyFrameBottomShopRedTag"):Hide();
	end

	BreakLawMapControl:LoadBreakLawMapInfo();

	local env_ = get_game_env();
	Log( "call JumpEnvFrame_OnShow, " .. env_ );
	if env_==1 or env_==10 then
		if  AccountManager.get_user_birthday then	
			local t_tableInfo = AccountManager:get_user_birthday();
			if t_tableInfo and next(t_tableInfo) ~= nil then
				var_dump(t_tableInfo);
				
			else
				print("t_tableInfo is empty()--");
				getglobal("MiniLobbyFrameBirthSelect"):Show()
			end
		
		--print(t_tableInfo)
		--print("kkkkk");
		--if t_tableInfo==nil then
		
		--getglobal("MiniLobbyFrameBirthSelect"):Show()
		--else
		--	var_dump(t_tableInfo);
		--end
		end
	end
end

--官网PC版本apiid=110, 如果未设置密码则强制显示设置密码框(快速登录)
function MNSJPC_FirstLoginSetPassWord()
	if (ClientMgr:getApiId() == 110 or ClientMgr:getApiId() == 112 or ClientMgr:getApiId() == 113) and not AccountManager:isBindAccount() then
		--[[
		local account_login_frame = getglobal("ActivateAccountFrame");
		if nil ~= account_login_frame then
			account_login_frame:Show();

			local set_passwd_btn = getglobal("AccountLoginFrameActivateBtn");
			if nil ~= set_passwd_btn then
				set_passwd_btn:Show();
			end

			--隐藏关闭按钮
			--getglobal("AccountLoginFrameCloseBtn"):Hide();
		end
		]]
		SetAccountLoginFrame(1);
	end
end

--防沉迷:每天首次登录提醒
function FirstAntiAddictionTip()
	Log("FirstAntiAddictionTip:");
	--LLDO:20180125:不校验是否为同一天, 每次登陆, 只要没认证, 都弹框.
	--if ClientMgr:IsNeedAntiAddictionTip() then
		AntiAddictionTip();
	--end
end

--防沉迷提醒LLTODO
function AntiAddictionTip()
	Log("AntiAddictionTip:");
	if ClientMgr:getAudit() == 2 then
		Log("AntiAddictionTip: Don`t Audit !!! ApiId = " .. ClientMgr:getApiId());
		if ClientMgr:getApiId() == 101 or ClientMgr:getApiId() == 109 or (ClientMgr:getApiId() >= 121 and ClientMgr:getApiId() <=127) then
			MessageBox(17, DefMgr:getStringDef(4837));
			getglobal("MessageBoxFrame"):SetClientString("立即认证");
		end
	end
end

function UpdateGameUIGuide()
	getglobal("MiniLobbyFrameGuideContentNextBtnText"):SetText(GetS(3772));
	isFirstClickGuide = isFirstClickGuide+1;
	if GameUIGuideStep == 1 then
		getglobal("MiniLobbyFrameCenterLocalMap"):SetFrameLevel(2100);
		getglobal("MiniLobbyFrameGuideContent"):SetPoint("bottomleft", "MiniLobbyFrameCenterLocalMap", "bottom", 220, -100);
		getglobal("MiniLobbyFrameGuideContentText"):SetText(GetS(3773));

		-- 第一次点击才统计上报
		
		if isFirstClickGuide == 1 then
			statisticsGameEvent(901, '%s', "UIGuideLocalMap","%d",GuideLobby,"save",true);
		end
	elseif GameUIGuideStep == 2 then
		getglobal("MiniLobbyFrameCenterLocalMap"):SetFrameLevel(1000);
		getglobal("MiniLobbyFrameCenterMultiplayer"):SetFrameLevel(2100);
		getglobal("MiniLobbyFrameGuideContentBkg"):setUvType(4);
		getglobal("MiniLobbyFrameGuideContent"):SetPoint("bottomright", "MiniLobbyFrameCenterMultiplayer", "bottom", -120, -100);
		getglobal("MiniLobbyFrameGuideContentText"):SetText(GetS(3774));


		if isFirstClickGuide == 1 then
			statisticsGameEvent(901, '%s', "UIGuideMultiplayer","%d",GuideLobby,"save",true);
		end
	elseif GameUIGuideStep == 3 then
		getglobal("MiniLobbyFrameCenterMultiplayer"):SetFrameLevel(1000);
		getglobal("MiniLobbyFrameCenterMiniWorks"):SetFrameLevel(2100);
		getglobal("MiniLobbyFrameGuideContentBkg"):setUvType(2);
		getglobal("MiniLobbyFrameGuideContent"):SetPoint("topright", "MiniLobbyFrameCenterMiniWorks", "left", 25, 55);
		getglobal("MiniLobbyFrameGuideContentText"):SetText(GetS(3775));


		if isFirstClickGuide == 1 then
			statisticsGameEvent(901, '%s', "UIGuideMiniWorks","%d",GuideLobby,"save",true);
		end
	elseif GameUIGuideStep == 4 then
		getglobal("MiniLobbyFrameCenterMiniWorks"):SetFrameLevel(1000);
		getglobal("MiniLobbyFrameCenterHomeChest"):SetFrameLevel(2100);
		getglobal("MiniLobbyFrameGuideContentBkg"):setUvType(4);
		getglobal("MiniLobbyFrameGuideContent"):SetPoint("bottomright", "MiniLobbyFrameCenterHomeChest", "left", 25, 55);
		getglobal("MiniLobbyFrameGuideContentText"):SetText(GetS(3776));
		getglobal("MiniLobbyFrameGuideContentNextBtnText"):SetText(GetS(3777));


		if isFirstClickGuide == 1 then
			statisticsGameEvent(901, '%s', "UIGuideHomeChest","%d",GuideLobby,"save",true);
		end
	end
end

function UpdateBottomBtnState()


	if MiniLobbyFrameBottomShrink then
		Log("UpdateBottomBtnState Hide");
		getglobal("MiniLobbyFrameBottomShrinkNormal"):SetAngle(180);
		getglobal("MiniLobbyFrameBottomShrinkPushedBG"):SetAngle(180);
		getglobal("MiniLobbyFrameBottomShop"):Hide();
		getglobal("MiniLobbyFrameBottomBuddy"):Hide();
		getglobal("MiniLobbyFrameBottomCommunity"):Hide();
		getglobal("MiniLobbyFrameBottomFacebookThumbUp"):Hide();
		getglobal("MiniLobbyFrameBottomSubscribe"):Hide();
	else
		Log("UpdateBottomBtnState Show");
		getglobal("MiniLobbyFrameBottomShrinkNormal"):SetAngle(0);
		getglobal("MiniLobbyFrameBottomShrinkPushedBG"):SetAngle(0);
		getglobal("MiniLobbyFrameBottomShop"):Show();
		getglobal("MiniLobbyFrameBottomBuddy"):Show();
		
		--社区按钮
		CheckBottomCommunityShow();

		--facebook 点赞
		CheckBottomFacebookThumbUpShow();

		--订阅
		MiniLobbyFrameBottomSubscribeUpShow();
	end

end



--社区按钮
function CheckBottomCommunityShow()
	Log( "call CheckBottomCommunityShow" );
	if  ns_version and ns_version.btn and ns_version.btn.community == 1 then		
		--是否打开PC
		local apiId = ClientMgr:getApiId();
		if  apiId ==999 or (apiId>100 and apiId<200) or (apiId>300 and apiId<400) then
			--pc
			if  ns_version.shequ and ns_version.shequ.url_pc2 then
				--打开PC
				ns_version.shequ.url = ns_version.shequ.url_pc2;
			else
				Log( "pc not open" );
				--if  apiId ==999 then
					--ns_version.shequ.url_pc2 = ns_version.shequ.url_mb2;
				--end
				return;
			end
		else
			--mb
			if  ns_version.shequ and ns_version.shequ.url_mb2 then
				--打开mobile
				ns_version.shequ.url = ns_version.shequ.url_mb2;
			else
				Log( "mb not open" );
				return;
			end			
		end


		--标准检测开关
		if  not check_apiid_ver_conditions( ns_version.shequ ) then
			Log("check_apiid_ver_conditions shequ not open")
			return;
		end


		--是否登录成功
		local s2, s2t = get_login_sign();
		if  s2t and  #s2t > 10 then
			getglobal("MiniLobbyFrameBottomCommunity"):Show();
			getglobal("MiniLobbyFrameBottomCommunity"):SetPoint("left", "MiniLobbyFrameBottomBuddy", "right", 10, 0);
		else
			Log( "not login s2" );
		end
	else
		Log( "no community btn" );
	end
end

--facebook 点赞
function CheckBottomFacebookThumbUpShow()
	Log( "call CheckBottomFacebookThumbUpShow" );
	if if_open_facebook_prize() then
		--是否登录成功

		--[[
					local s2, s2t = get_login_sign();
		if  s2t and  #s2t > 10 then
			getglobal("MiniLobbyFrameBottomFacebookThumbUp"):Show();
		else
			Log( "not login s2" );
		end
		--]]


		getglobal("MiniLobbyFrameBottomFacebookThumbUp"):Show();
		
		--LLDO:13岁保护模式特殊处理: 不让点击, 点击飘字
		if IsProtectMode() then
			getglobal("MiniLobbyFrameBottomFacebookThumbUp"):Hide();			
		end
	else
		Log( "facebook_thumbup is not open" );
	end
end

-- 订阅按钮
function MiniLobbyFrameBottomSubscribeUpShow()
	ns_version.qq_share = ns_version.qq_share or {}
	local apiId = ClientMgr:getApiId();
	local ns_wx_wb=check_apiid_ver_conditions(ns_version.qq_share.wx_wb_pub);
	if  (apiId ==999 or apiId<300)  and  ns_wx_wb then
		if getglobal("MiniLobbyFrameBottomCommunity"):IsShown() or getglobal("MiniLobbyFrameBottomFacebookThumbUp"):IsShown() then
			if getglobal("MiniLobbyFrameBottomCommunity"):IsShown() then 
				getglobal("MiniLobbyFrameBottomSubscribe"):SetPoint("left", "MiniLobbyFrameBottomCommunity", "right", 10,0);
				getglobal("MiniLobbyFrameBottomSubscribe"):Show();
			end
			if getglobal("MiniLobbyFrameBottomFacebookThumbUp"):IsShown() then
				getglobal("MiniLobbyFrameBottomSubscribe"):SetPoint("left", "MiniLobbyFrameBottomFacebookThumbUp", "right", 10,0);
				getglobal("MiniLobbyFrameBottomSubscribe"):Show();
			end
		else
			if getglobal("MiniLobbyFrameBottomBuddy"):IsShown() then
				getglobal("MiniLobbyFrameBottomSubscribe"):SetPoint("left", "MiniLobbyFrameBottomBuddy", "right", 10,0);
				getglobal("MiniLobbyFrameBottomSubscribe"):Show();
			end
		end	
	end
end



local versionLoadChecked = false;
function CheckVersionParamsLoaded()	
	if versionLoadChecked==false and ClientMgr:hasVersionParamsLoaded() then
		Log("VersionParamsLoaded");
		versionLoadChecked = true;

		if ClientMgr:getApiId() == 2 and ClientMgr:getVersionParamInt("Account4399OpBtn", 1) == 1 then  --显示账号按钮
			getglobal("MiniLobbyFrameTop4399LoginBtn"):Show();
		else
			getglobal("MiniLobbyFrameTop4399LoginBtn"):Hide();
		end
	end
end

function Update4399LoginBtn()
	local normal = getglobal("MiniLobbyFrameTop4399LoginBtnNormal");	
	local push = getglobal("MiniLobbyFrameTop4399LoginBtnPushedBG");
	
	if AccountManager:isBindTPAccount() then	--绑定了
		normal:SetTexUV("4399_acc02");
		push:SetTexUV("4399_acc02");
	else
		normal:SetTexUV("4399_acc01");
		push:SetTexUV("4399_acc01");
	end
end



function SetRoleInfo()

	--头像
	if  ns_playercenter.head_frame_read_cache == 0 then	
		ns_playercenter.head_frame_read_cache = 1;	   --只读取一次cache

		--如果有自定义头像文件，先切换头像文件
		local head_path_ = getkv( "head_pic_cache" );
		if  head_path_ and #head_path_>0 and gFunc_isStdioFileExist( head_path_ ) then
			getglobal("MiniLobbyFrameTopRoleInfoHeadIcon"):SetTexture( head_path_ );
		else
			local index = GetHeadIconIndex();
			getglobal("MiniLobbyFrameTopRoleInfoHeadIcon"):SetTexture("ui/roleicons/"..index..".png");
			ns_playercenter.headIndexFile = "ui/roleicons/"..index..".png"  --记录头像文件
		end

		--头像框
		local head_frame_id_ = getkv( "head_frame_id_cache" );
		if  head_frame_id_ and head_frame_id_ > 0 then
			changeHeadFrameTxtPic( head_frame_id_, 'MiniLobbyFrameTopRoleInfoHeadNormal' );
			changeHeadFrameTxtPic( head_frame_id_, 'MiniLobbyFrameTopRoleInfoHeadPushedBG' );
		end
	end


	--昵称
	local name = getglobal("MiniLobbyFrameTopRoleInfoName");
	name:SetText(AccountManager:getBlueVipIconStr(AccountManager:getUin())..AccountManager:getNickName(), 98, 65, 48);
	
	--LLTODO:7k7kvip图标
	Set7k7kVipIconBeforName(name, AccountManager:getNickName(), 99, 65, 48);

	--uin
	getglobal("MiniLobbyFrameTopRoleInfoUin"):SetText(GetS(359).." "..GetMyUin());
end


--个人中心
function MiniLobbyFramePlayerCenter_OnClick()
	Log( "call MiniLobbyFramePlayerCenter_OnClick" );
	
	PlayerCenterFrame_setTarget();    --查看哪个玩家的资料
	--getglobal("MiniLobbyFrame"):Hide();
	getglobal("PlayerCenterFrame"):Show();

	statisticsGameEvent(701, "%s", "OnClick", "%lls", "MiniLobbyPlayerCenterBtn");
end

------------------------------------------------GameHelpFrame----------------------------------------------------
function GameHelpFrameClose_OnClick()
	getglobal("GameHelpFrame"):Hide();
end

function SetGameHelpFrame(title, content)
	getglobal("GameHelpFrameTitle"):SetText(title);
	getglobal("GameHelpBoxContent"):SetText(content, 140, 103, 84);
	
	local lines = getglobal("GameHelpBoxContent"):GetTextLines();
	if lines <= 14 then
		getglobal("GameHelpBoxPlane"):SetSize(890, 370)
	else
		getglobal("GameHelpBoxPlane"):SetSize(890, lines*27+25)
	end

	getglobal("GameHelpBox"):resetOffsetPos();
	getglobal("GameHelpFrame"):Show();
end

function GameHelpFrame_OnShow()

end

function GameHelpFrame_OnHide()

end

-----------------------------------------------------LLDO:注销账户:closeaccount-------------------------------------
function ShowCloseAccountBtn()
	Log("ShowCloseAccountBtn:");
	if isAbroadEvn() or 999 == ClientMgr:getApiId() then
		--海外服才有
		--if ClientMgr:isPC() then
			getglobal("CloseAccountFrameEdit"):Clear();
			getglobal("CloseAccountFrameAgreeBtn"):Disable();
			getglobal("CloseAccountFrameAgreeBtnNormal"):SetGray(true);
			getglobal("CloseAccountFrameAgreeBtnPushedBG"):SetGray(true);
		--end

		getglobal("CloseAccountFrameContentText"):SetText(GetS(9222), 98, 65, 48);
		getglobal("GameSetFrameOtherCloseAccountBtn"):Show();

	else
		getglobal("GameSetFrameOtherCloseAccountBtn"):Hide();
	end
end

function OverseaPolisyFrameEdit_OnFinishChar()
	local text = getglobal("CloseAccountFrameEdit"):GetText();
	Log("OverseaPolisyFrameEdit_OnFinishChar: text = " .. text);

	if text == "DELETE" then
		getglobal("CloseAccountFrameAgreeBtn"):Enable();
		getglobal("CloseAccountFrameAgreeBtnNormal"):SetGray(false);
		getglobal("CloseAccountFrameAgreeBtnPushedBG"):SetGray(false);
	else
		getglobal("CloseAccountFrameAgreeBtn"):Disable();
		getglobal("CloseAccountFrameAgreeBtnNormal"):SetGray(true);
		getglobal("CloseAccountFrameAgreeBtnPushedBG"):SetGray(true);
	end
end

function OverseaPolisyFrameEdit_OnFocusLost()
	Log("OverseaPolisyFrameEdit_OnFocusLost:");
	OverseaPolisyFrameEdit_OnFinishChar();
end

function GameSetFrameOtherCloseAccountBtn_OnClick()
	Log("GameSetFrameOtherCloseAccountBtn_OnClick:");

	getglobal("GameSetFrame"):Hide();
	getglobal("CloseAccountFrame"):Show();
	statisticsGameEvent(10021, '%d', 1);	--埋點: 打開主銷賬戶界面
end

function CloseAccountFrameCloseBtn_OnClick()
	getglobal("CloseAccountFrame"):Hide();
end

function CloseAccountFrameRefuseBtn_OnClick()
	Log("CloseAccountFrameRefuseBtn_OnClick:");
	CloseAccountFrameCloseBtn_OnClick();
	statisticsGameEvent(10021, '%d', 2);	--埋點: 左鍵取消
end

function CloseAccountFrameAgreeBtn_OnClick()
	Log("CloseAccountFrameAgreeBtn_OnClick:");
	local text = getglobal("CloseAccountFrameEdit"):GetText();

	if text == "DELETE" then
		if AccountManager.write_off then
			local code = AccountManager:write_off();
			Log("code = " .. code);
			CloseAccountFrameCloseBtn_OnClick();
			--ClientMgr:gameExit();

			--二级弹框
			MessageBox(26, GetS(9227), function()
					ClientMgr:gameExit();
				end
			);
		end

		statisticsGameEvent(10021, '%d', 3);	--埋點: 右鍵同意
	end
end


--玩家出生日期设置--
function MiniLobbyFrameBirthSelect_OnLoad(...)
	--初始化出生日期UI
	local name1="MiniLobbyFrameBirthSelectMonthListM"
	local name2="MiniLobbyFrameBirthSelectYearListY"
	local base=-11
	local months_btn={GetS(4861),GetS(4860),GetS(4859),GetS(4858),GetS(4857),GetS(4856),GetS(4855),GetS(4854),GetS(4853),GetS(4852),GetS(4851),GetS(4850)}
	for i=1,12 do
		getglobal(name1..i):SetPoint("bottom","MiniLobbyFrameBirthSelectMonthListPlane","bottom",0,base-51*(i-1))
		getglobal(name1..i.."Num"):SetText(months_btn[i])
	end

	getglobal("MiniLobbyFrameBirthSelectTitle2"):SetText(GetS(4845))
	--[[
	getglobal(name1.."1Num"):SetText("December")
	getglobal(name1.."2Num"):SetText("November")
	getglobal(name1.."3Num"):SetText("October")
	getglobal(name1.."4Num"):SetText("September")
	getglobal(name1.."5Num"):SetText("August")
	getglobal(name1.."6Num"):SetText("July")
	getglobal(name1.."7Num"):SetText("June")
	getglobal(name1.."8Num"):SetText("May")
	getglobal(name1.."9Num"):SetText("April")
	getglobal(name1.."10Num"):SetText("March")
	getglobal(name1.."11Num"):SetText("February")
	getglobal(name1.."12Num"):SetText("January")
	]]--

	for i=1,40 do
		local base_year=os.date("%Y")-40
		getglobal(name2..i):SetPoint("bottom","MiniLobbyFrameBirthSelectYearListPlane","bottom",0,base-51*(i-1))
		if i==1 then
			getglobal(name2..i.."Num"):SetText(GetS(4862).."1979")
		else
			getglobal(name2..i.."Num"):SetText(tostring(base_year+i-1))
		end
	end

	
	--local sliderFrame1=getglobal("MiniLobbyFrameBirthSelectYearList")
	--local sliderFrame2=getglobal("MiniLobbyFrameBirthSelectMonthList")
	--sliderFrame1:setCurOffsetY(-865)
	--sliderFrame1:setCurOffsetY(-151)

end

function BirthSelectOKBtn_OnClick( ... )
	local index=0;
	local month_number={GetS(4861),GetS(4860),GetS(4859),GetS(4858),GetS(4857),GetS(4856),GetS(4855),GetS(4854),GetS(4853),GetS(4852),GetS(4851),GetS(4850)}
	local user_birth={year=0,month=0}
	local frame="MiniLobbyFrameBirthSelect"
	local user_month=getglobal(frame.."MonthTitleName"):GetText()
	local user_year=getglobal(frame.."YearTitleName"):GetText()

	if user_year==GetS(4843) or user_month==GetS(4844) then
		local duration=0.5
		local interval=0.25
		if not (AnimMgr.playing and next(AnimMgr.playing)~=nil) then
		
			AnimMgr:playBlink("MiniLobbyFrameBirthSelectYearTitle", duration, interval);
			AnimMgr:playBlink("MiniLobbyFrameBirthSelectMonthTitle", duration, interval);
		
		end
		return
	else
		for i=1,12 do
			if month_number[i]==user_month then
				index=i;
				break;
			end
		end
		local u_year=tonumber(user_year)
		if u_year==nil then
			user_birth.year=tonumber(os.date("%Y")-41)
		else
			user_birth.year=u_year
		end
		
		user_birth.month=tonumber(index)
		if AccountManager.set_user_birthday then
			AccountManager:set_user_birthday(user_birth)
			
		end
		getglobal("MiniLobbyFrameBirthSelect"):Hide();
		--print("a_b1",AccountManager:get_user_birthday())
	end
end

function MonthSelect_OnClick( ... )
	local name=this:GetName()
	if name=="MiniLobbyFrameBirthSelectMonthTitle" then
		getglobal("MiniLobbyFrameBirthSelectMonthList"):setCurOffsetY(-151)
	elseif name=="MiniLobbyFrameBirthSelectYearTitle" then
		getglobal("MiniLobbyFrameBirthSelectYearList"):setCurOffsetY(-856)
	end
	local parent_name=this:GetParentFrame():GetName()
	if getglobal(name.."Down"):IsShown() then
		getglobal(name.."Down"):Hide()
		getglobal(name.."Up"):Show()
		getglobal(parent_name.."List"):Show()
		getglobal(parent_name.."ListBkg"):Show()
		getglobal(parent_name.."Bar"):Show()
	else
		getglobal(name.."Up"):Hide()
		getglobal(name.."Down"):Show()
		getglobal(parent_name.."List"):Hide()
		getglobal(parent_name.."ListBkg"):Hide()
		getglobal(parent_name.."Bar"):Hide()
	end

end


function BirthTime_OnClick( ... )
	
	
	local name=this:GetName()
	local parent=this:GetParentFrame():GetName()
	local time=getglobal(name.."Num"):GetText()
	if parent=="MiniLobbyFrameBirthSelectMonthList" then
		

		getglobal("MiniLobbyFrameBirthSelectMonthTitleName"):SetText(time)
		getglobal(parent):Hide()
		getglobal(parent.."Bkg"):Hide()
		getglobal("MiniLobbyFrameBirthSelectMonthBar"):Hide()
		getglobal("MiniLobbyFrameBirthSelectMonthTitleDown"):Show()
		getglobal("MiniLobbyFrameBirthSelectMonthTitleUp"):Hide()

	else
		getglobal("MiniLobbyFrameBirthSelectYearTitleName"):SetText(time)
		getglobal(parent):Hide()
		getglobal("MiniLobbyFrameBirthSelectYearBar"):Hide()
		getglobal(parent.."Bkg"):Hide()
		getglobal("MiniLobbyFrameBirthSelectYearTitleDown"):Show()
		getglobal("MiniLobbyFrameBirthSelectYearTitleUp"):Hide()
	end
end

function MonthBar_OnValueChanged(...)
	local value=this:GetValue()

	local bar=getglobal("MiniLobbyFrameBirthSelectMonthBar")
	if value>=299 then
		value=303
		bar:SetValue(value)
	elseif value<=4 then
		value=0
		bar:SetValue(value)
	end

	local sliderFrame=getglobal("MiniLobbyFrameBirthSelectMonthList")
	sliderFrame:setCurOffsetY(-value)
	--print("birthbarvaluem",value)
end

function YearBar_OnValueChanged( ... )
	local value=this:GetValue()

	local bar=getglobal("MiniLobbyFrameBirthSelectYearBar")
	if value>=1729 then
		value=1731
		bar:SetValue(value)
	elseif value<=4 then
		value=0
		bar:SetValue(value)
	end

	
	local sliderFrame=getglobal("MiniLobbyFrameBirthSelectYearList")
	sliderFrame:setCurOffsetY(-(value))
	--print("birthbarvaluey",value)
end

function MonthSlide_OnMouseWheel( ... )
	local sliderFrame=getglobal("MiniLobbyFrameBirthSelectMonthList")
	local bar=getglobal("MiniLobbyFrameBirthSelectMonthBar")
	local offsetY=sliderFrame:getCurOffsetY()
	--print("ossety",offsetY)
	
	bar:SetValue(-offsetY)

end

function YearSlide_OnMouseWheel( ... )
	local sliderFrame=getglobal("MiniLobbyFrameBirthSelectYearList")
	local bar=getglobal("MiniLobbyFrameBirthSelectYearBar")
	local offsetY=sliderFrame:getCurOffsetY()
	--print("ossety1",offsetY)
	
	bar:SetValue(-offsetY)
end


function MonthSlide_OnClick( ... )
	--print("kajdklajsd")
end

---------------------------------------------------------------------------------------------------------------------------------

--------------------------------------------------------BreakLawMapControl----------------------------------------------------------

BreakLawMapControl = {
	--BL == BreakLaw
	--[[违规地图id列表
	SetBLMapInfo(info)
	GetBLMapInfo()
	]]
	BLMapInfo = {};

	SetBLMapInfo = function(self, info)
		self.BLMapInfo = info;
	end;

	GetBLMapInfo = function(self)
		return self.BLMapInfo;
	end;

	--拉取违规地图id列表
	LoadBreakLawMapInfo = function(self)
		local blMapInfo = getkv("blMap_info", "blMap_info");
		local version = 0;
		if	blMapInfo and blMapInfo.version and blMapInfo.version > 0 then
			version = blMapInfo.version;
		end
		local myuin = AccountManager:getUin();
		local url = g_http_root_map.."miniw/map/?act=get_black_map_list&version="..version.."&"..http_getS1Map(myuin);
		print("LoadBreakLawMapInfo", url)
		function LSetBLMapInfo(ret)
			var_dump( ret )
			print("LoadBreakLawMapInfo info", ret)
			if ret.result == 0 then
				setkv("blMap_info", ret, "blMap_info")
				self:SetBLMapInfo(ret);
			else
				--使用旧版本
				print("LSetBLMapInfo result", blMapInfo)
				self:SetBLMapInfo(blMapInfo);
			end
		end

		ns_http.func.rpc(url, LSetBLMapInfo);
	end;

	--[[
	true 合法的  false 违法的
	]]
	VerifyMapID = function(self, fromowid)
		local bl = true;
		local blMapInfo = self:GetBLMapInfo();
		if fromowid then
			if blMapInfo and blMapInfo.wids then
				for k, v in pairs(blMapInfo.wids) do
					if tostring(fromowid) == tostring(k) then
						if v == 1 then
							bl = false;
						end
					end
				end
			end
		end
		
		return bl;
	end	
}
---------------------------------------------------------------------------------------------------------------------------------