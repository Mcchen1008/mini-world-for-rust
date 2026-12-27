local FcmSwitch = true;				--防沉迷开关
RealNameAuthSwitch = true;			--实名认证开关
ForceRealNameAuthSwitch = true;	--强制认证开关

local FcmRate = 100;				--防沉迷收益比例
local t_fcmDatas = {};
local LastTotalOnlineTime = 0;
local IsAdult = false;				--是否成年

CheckFcmAccount = false;
sdkRealNameFlag = false; 			--是否获取到了渠道实名认证的回调结果

function LoadAntiAddictionFile()
	--[[
	local jsonstr = gFunc_readTxtFile("data/antiaddiction.fcm");
	if jsonstr == "" then
		return;
	end

	local fcmDatas = JSON:decode(jsonstr);
	
	local uin = AccountManager:getUin();
	for i=1, #(fcmDatas) do
		table.insert(t_fcmDatas, fcmDatas[i]);

		if uin == fcmDatas[i].uin then
			LastTotalOnlineTime = fcmDatas[i].totalOnlineTime
		end
	end
	]]
	
	local fcmDatas = container:load_from_file("fcm");
	if fcmDatas then
		local uin = AccountManager:getUin();
		for i=1, #(fcmDatas) do
			table.insert(t_fcmDatas, fcmDatas[i]);

			if uin == fcmDatas[i].uin then
				LastTotalOnlineTime = fcmDatas[i].totalOnlineTime
			end
		end
	end

	print("kekeke LoadAntiAddictionFile", t_fcmDatas);
end

function SaveAntiAddictionFile()
	local fcmDatas = {};

	local hasUin = false;
	local uin = AccountManager:getUin();

	for i = 1, #(t_fcmDatas) do
		if t_fcmDatas[i].uin == uin then
			hasUin = true;
			if  AccountManager.get_time_since_online then
				t_fcmDatas[i].totalOnlineTime = LastTotalOnlineTime + AccountManager:get_time_since_online();
			else
				t_fcmDatas[i].totalOnlineTime = LastTotalOnlineTime;
			end

			t_fcmDatas[i].saveTime = AccountManager:getSvrTime();

			print("kekeke cur t_fcmDatas", t_fcmDatas[i], LastTotalOnlineTime);
		end
		
		table.insert(fcmDatas, t_fcmDatas[i]);
	end

	if not hasUin then
		local onlineTime = 0;
		if AccountManager.get_time_since_online then
			onlineTime = AccountManager:get_time_since_online();
		end
		table.insert(t_fcmDatas, {uin=uin, totalOnlineTime=onlineTime, totalOfflineTime=0, saveTime=AccountManager:getSvrTime() });
		table.insert(fcmDatas, {uin=uin, totalOnlineTime=onlineTime, totalOfflineTime=0, saveTime=AccountManager:getSvrTime()});
	end

	print("kekeke SaveAntiAddictionFile", fcmDatas);
	container:save_to_file("fcm", fcmDatas);

	--[[
	local jsonstr = JSON:encode(fcmDatas);
	gFunc_writeTxtFile("data/antiaddiction.fcm", jsonstr);
	]]
end

function CountOfflineTime()
	local uin = AccountManager:getUin();
	for i = 1, #(t_fcmDatas) do
		if t_fcmDatas[i].uin == uin then
			local lastOfflineTime = AccountManager:getSvrTime() - t_fcmDatas[i].saveTime;
			print("kekeke lastOfflineTime", lastOfflineTime);
			t_fcmDatas[i].totalOfflineTime = t_fcmDatas[i].totalOfflineTime + lastOfflineTime;
			if t_fcmDatas[i].totalOfflineTime < 0 then	--玩家修改时间 可能会导致离线时长是一个负数
				t_fcmDatas[i].totalOfflineTime = 0;
			end

			if  t_fcmDatas[i].totalOfflineTime > 5*60*60 then	--累计离线时间大于5个小时，数据清0;
				LastTotalOnlineTime = 0;
				t_fcmDatas[i].totalOfflineTime = 0;
			end
			break;
		end		
	end
end
LoginSuccess = false;
SendPackageTime = 0;
ReceiveRoomPakcageTime = 0;
ReceiveFriendPakcageTime = 0;

function SendPackageForTestOverseasNetworkDelay()
	LoginSuccess = true;
	Log("keke SendPackageForTestOverseasNetworkDelay");
	local roomip = "";
	local friendip = "";
	if CSMgr.getResolveDnsFriendip and CSMgr.getResolveDnsRoomip then
		roomip = CSMgr:getResolveDnsRoomip();
		friendip = CSMgr:getResolveDnsFriendip();
	else
		Log("getResolveDnsFriendip and getResolveDnsRoomip is nil");
	end

	if ClientMgr:getApiId() > 300 and  roomip ~= "" and friendip ~= "" then
		local friend_url = "http://" .. friendip .. ":8280/server/friend?cmd=ping_server";
		local room_url ="http://" .. roomip .. ":8080/server/room?cmd=ping_server";
		SendPackageTime = threadpool:msec();
		ns_http.func.rpc_string_raw(room_url,ReceiveRoomPackageCallback,nil,nil,true);
		ns_http.func.rpc_string_raw(friend_url,ReceiveFriendPackageCallback,nil,nil,true);
		Log("send http request to servers  time=" .. SendPackageTime);
	else
		Log("Send http request failed");
	end
end

function ReceiveRoomPackageCallback(retstr)
	Log("ReceiveRoomPackage");
	local ret = JSON:decode(retstr);
	var_dump(ret);
	if ret and ret.result == 0 then
		--成功
		Log("ReceiveRoomPackage Success");
		ReceiveRoomPakcageTime = threadpool:msec();
	else
		Log("ReceiveRoomPackage Failed");
	end
end

function ReceiveFriendPackageCallback(retstr)
	Log("ReceiveFriendPackage");
	local ret = JSON:decode(retstr);
	var_dump(ret);
	if ret and ret.result == 0 then
		Log("ReceiveFriendPakcage Success");
		ReceiveFriendPakcageTime = threadpool:msec();
	else
		Log("ReceiveFriendPakcage Failed");
	end
end





function OnLoginAccountSvrSuccess()
	print("kekeke OnLoginAccountSvrSuccess");
	if ClientMgr:getApiId() > 300 then
		SendPackageForTestOverseasNetworkDelay();
	end
	if not getglobal("SelectRoleFrame"):IsShown() then
		CheckFcmAccountAudit();
	else
		CheckFcmAccount = true;
	end
end

function CheckFcmAccountAudit()
	if AccountManager.get_antiaddiction_def then
		local def = AccountManager:get_antiaddiction_def();
		print("kekeke CheckFcmAccountAudit", def);
		if def then
			FcmSwitch = def.AntiAddiction == 1;
			RealNameAuthSwitch = def.Auth == 1;
			ForceRealNameAuthSwitch = def.ForceAuth == 2;

			print("kekeke CheckFcmAccountAudit", FcmSwitch, RealNameAuthSwitch, ForceRealNameAuthSwitch);
		end
	end


	UpdateRealNameAuthFrameState();
	if  isSdkRealName() then
		ClientMgr:setAdult(true);
		FcmSwitch = true;
	else
		UpdateAdultState();
	end

	if not IsAdult then
		if next(t_fcmDatas) == nil then
			LoadAntiAddictionFile();
		end

		CountOfflineTime();
		SaveAntiAddictionFile();
	end

	CountFcmRate();
end

function UpdateRealNameAuthFrameState()
	getglobal("RealNameAuthFrame"):Hide();

	if not UseTpRealNameAuth() then
		local idCardInfo = AccountManager:idcard_info();
		if isSdkRealName() and ClientMgr.sdkRealNameAuth then
			ClientMgr:sdkRealNameAuth();
		elseif (idCardInfo == nil or idCardInfo.name == '') and RealNameAuthSwitch then	--调用认证界面
			getglobal("RealNameAuthFrame"):Show();
		end
	end
end

function UpdateAdultState()
	local idCardInfo = AccountManager:idcard_info();
	
	print("kekeke idCardInfo", idCardInfo, FcmSwitch);
	if FcmSwitch then	--防沉迷
		if idCardInfo and idCardInfo.age >= 18 then	--认证满18岁了
			IsAdult = true;
		end
	else
		IsAdult = true;
	end

	ClientMgr:setAdult(IsAdult);
end

function sdkRealNameCallback(age)
	if age >=18 then
		IsAdult = true;
		FcmSwitch = false;
	else
		IsAdult = false
	end
	ClientMgr:setAdult(IsAdult);

	CountFcmRate()
	sdkRealNameFlag = true
end

function CountFcmRate()
	if not UseTpRealNameAuth() then
		if not IsAdult then	--未成年
			local time = GetTimeOnline();
			if time > 3*60*60 then	--3小时，沉迷状态
				SetFcmRate(0);
			else
				SetFcmRate(100);
			end
		else
			SetFcmRate(100);
		end
	end
end

function GetFcmRate()
	if UseTpRealNameAuth() then
		return ClientMgr:getFcmRate();
	else
		return FcmRate;
	end
end

function SetFcmRate(rate)
	FcmRate = rate;
	ClientMgr:setFcmRate(rate);
end

function GetTimeOnline()
	if UseTpRealNameAuth() then	
		return ClientMgr:timeAntiaddictionStartup()
	else
		if AccountManager.get_time_since_online then
			local t = LastTotalOnlineTime + AccountManager:get_time_since_online();
			return t;
		else
			return 0;
		end
	end
end

-- 使用渠道的实名认证
function isSdkRealName()
	if ClientMgr:getApiId() == 7 then
		return true
	else
		return false
	end
end
