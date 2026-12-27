local t_share_data = {
	platformName = {},
	--{{{ 每次分享时调用 SetShareData 同时刷新以下值
	imgPath = nil,
	url = nil,
	title = nil,
	text = nil,
	--}}}

	shareScene = nil,		-- 分享场景 埋点用

	--{{{ 地图分享时作者的信息
	worldName = "",
	authorNmae = "",
	authorUin = "",
	thumb_md5 = ""
	--}}}
}

local m_szShareType = nil;
local m_nShareId = nil;
function QQShareResult(result)
	Log("QQShareResult:"..result);
	if result == 0 then	--分享成功
		if m_szShareType then
			Log("QQShareResult m_szShareType:"..m_szShareType);
			if m_szShareType == 'ride' then
				WWW_ma_qq_member_action('nil', 'qq_member_share_ride', m_nShareId, ns_ma.func.download_callback_empty);
			elseif m_szShareType == 'skin' then
				WWW_ma_qq_member_action('nil', 'qq_member_share_skin', m_nShareId, ns_ma.func.download_callback_empty);
			elseif m_szShareType == 'role' then
				WWW_ma_qq_member_action('nil', 'qq_member_share_role', m_nShareId, ns_ma.func.download_callback_empty);
			elseif m_szShareType == 'map' then
				WWW_ma_qq_member_action('nil', 'qq_member_share_map', m_nShareId, ns_ma.func.download_callback_empty);
			elseif m_szShareType == 'battle' then
				WWW_ma_qq_member_action('nil', 'qq_member_share_battle', m_nShareId, ns_ma.func.download_callback_empty);
			end
		end
	end 
end

-- 为原先的shareSDK加个开关：四个开关组合
function GetSharePlatformJsonStr(bShareToMiniFriends)
	if bShareToMiniFriends == nil then bShareToMiniFriends = false end
	ns_version.qq_share = ns_version.qq_share or {}
	
	-- facebook share for blockark
	local t_shareEnable = {minifriends=bShareToMiniFriends, wxfriends=false, wx=false, qq=false, qzone=false, facebook=not IsProtectMode()}
	if check_apiid_ver_conditions(ns_version.qq_share.wxfriends) then
		t_shareEnable.wxfriends = true
	end
	if check_apiid_ver_conditions(ns_version.qq_share.wx) then
		t_shareEnable.wx = true
	end
	if check_apiid_ver_conditions(ns_version.qq_share.qq) then
		t_shareEnable.qq = true
	end
	if check_apiid_ver_conditions(ns_version.qq_share.qzone) then
		t_shareEnable.qzone = true
	end
	-- local jsonStr = JSON:encode(t_extendData)
	local jsonStr = JSON:encode(t_shareEnable)
	return jsonStr
end

--info_str 自定义字段
function SaveShareParams()
	local str;	
	str = ClientMgr:getVersionParamStrNoCheck("shareUrlIcon", (info_str or GetS(3600)));
	SnapshotForShare:setParam(SHARE_SHAREURLICON, str);

	str = ClientMgr:getVersionParamStrNoCheck("wechatUrlTitle", (info_str or GetS(3601)));
	SnapshotForShare:setParam(SHARE_WECHATURLTITLE, str);

	str = ClientMgr:getVersionParamStrNoCheck("wechatUrlText", (info_str or GetS(3602)));
	SnapshotForShare:setParam(SHARE_WECHATURLTEXT, str);

	str = ClientMgr:getVersionParamStrNoCheck("qqUrlTitle", (info_str or GetS(3603)));
	SnapshotForShare:setParam(SHARE_QQURLTITLE, str);

	str = ClientMgr:getVersionParamStrNoCheck("qqUrlText", (info_str or GetS(3604)));
	SnapshotForShare:setParam(SHARE_QQURLTEXT, str);

	str = ClientMgr:getVersionParamStrNoCheck("sinaUrlTitle", (info_str or GetS(3605)));
	SnapshotForShare:setParam(SHARE_SINAURLTITLE, str);

	-- str = ClientMgr:getVersionParamStrNoCheck("googleplusUrlTitle", (info_str or GetS(3601)));
	-- SnapshotForShare:setParam(SHARE_GOOGLEPLUSURLTITLE, str);

	str = ClientMgr:getVersionParamStrNoCheck("googleplusUrlText", (info_str or GetS(3602)));
	SnapshotForShare:setParam(SHARE_GOOGLEPLUSURLTEXT, str);

	str = ClientMgr:getVersionParamStrNoCheck("facebookUrlText", (info_str or GetS(3602)));
	SnapshotForShare:setParam(SHARE_FACEBOOKURLTEXT, str);

	str = ClientMgr:getVersionParamStrNoCheck("twitterUrlText", (info_str or GetS(3602)));
	SnapshotForShare:setParam(SHARE_TWITTERURLTEXT, str);	
end

function GetDefaultShareUrl()
	return (IsAndroidBlockark() or IsIosPlatform()) and GetBaseShareUrl() .. "&type=_m" or "";
end

function GetBaseShareUrl()
	return "http://www.miniworldgame.com/openMiniWorld.html?l=" .. get_game_lang_str();
end

function MiniwShare(imgPath, url, title, content)
	--[[
		参考一下两种形式，不能同时分享图片和链接
		MiniwShare(imgPath, "", ...)
		MiniwShare("", url, ...)
	]]
	if title == nil then title = "" end
	if content == nil then content = "" end
	
	SetShareData(imgPath, url, title, content)
	if (ClientMgr.isPC and ClientMgr:isPC()) or (IsAndroidBlockark() and IsProtectMode()) then
		getglobal("MiniWorksShareMapFrame"):Show();
	else
		getglobal("ShareOnOptionMenuFrame"):Show();
	end
end

local m_szShareUrl = nil;
local m_szShareTitle = nil;
local m_szShareContent = nil;
function StartShareOnGetItem(type, id, url, title, content)
	if IsAndroidBlockark() and IsProtectMode() then 
		ShowGameTips(GetS(4842), 3);
		return
	end
	check_ma_share("item_" .. type);
	m_szShareType = type;
	m_nShareId = id;
	m_szShareUrl = (IsAndroidBlockark() or IsIosPlatform()) and url or "";
	m_szShareContent = content and content or GetS(1504);
	m_szShareContent = content;

	getglobal("ShareOnGetItem"):Show();
end

local m_nSnapshotType = -1;
function StartShareOnScreenshot(type, id, snapshotType, url, title, content)
	if IsAndroidBlockark() and IsProtectMode() then 
		ShowGameTips(GetS(4842), 3);
		return
	end
	check_ma_share("screenshot_" .. type);
	m_szShareType = type;
	m_nShareId = id;
	m_szShareUrl = (IsAndroidBlockark() or IsIosPlatform()) and url or "";
	m_szShareTitle = title and title or "";
	m_szShareContent = content and content or GetS(1505);
	m_nSnapshotType = snapshotType and snapshotType or 2;
	if  ClientMgr.isPC and  ClientMgr:isPC() then 
		MiniwShare("", "");
	else
		getglobal("ShareOnScreenshot"):Show();
	end
end

function StartShareUrl(url, stringId)
	if IsAndroidBlockark() and IsProtectMode() then 
		ShowGameTips(GetS(4842), 3);
		return
	end
	check_ma_share("url");
	if bShareToMiniFriends == nil then bShareToMiniFriends = false end
	local str = nil;
	if  stringId then
		str = GetS(stringId);
	end
	
	SaveShareParams();
	MiniwShare("", url, str);
end

-- 迷你工坊地图分享（参数：地图table）
function StartMiniworksMapShare(map)
	if IsAndroidBlockark() and IsProtectMode() then 
		ShowGameTips(GetS(4842), 3);
		return
	end

	local map = MiniWorksMapShare_CurrentMap;
	local worldDesc = AccountManager:findWorldDesc(map.owid);
	local imgPath = ClientMgr:getDataDir() .. "data/http/thumbs/" .. map.download_thumb_md5 .. ".png_";
	local url = "http://www.miniworldgame.com/openMiniWorld.html?type=m&i=" .. tostring(map.owid);
	local title = "";
	local connoisseurCount = tonumber(map.push_up3);
	local content = "";
	if  connoisseurCount > 0 then 
		content = GetS(1501, map.name, map.download_count, map.push_up3);
	else
		content = GetS(1500, map.name, map.download_count);
	end
	connoisseurCount = nil;

	MiniwShare(imgPath, url, title, content);
end

function OnSnapshotForShareFinished()
	ClientMgr:setClickEffectEnabled(true);

	if m_nSnapshotType == 1 then
		getglobal("UnlockRoleShowFrameBkg"):Show();
		getglobal("UnlockRoleShowFrameConfirmBtn"):Show();
		getglobal("UnlockRoleShowFrameShareBtn"):Show();
--		getglobal("UnlockRoleShowFrameEffect"):Show();
		getglobal("UnlockRoleShowFrameTitle"):Show();
		getglobal("UnlockRoleShowFrameTitleBkg"):Show();

		getglobal("BuyRoleSkinShowFrameBkg"):Show();
		getglobal("BuyRoleSkinShowFrameConfirmBtn"):Show();
		getglobal("BuyRoleSkinShowFrameShareBtn"):Show();
--		getglobal("BuyRoleSkinShowFrameEffect"):Show();
		getglobal("BuyRoleSkinShowFrameTitle"):Show();
		getglobal("BuyRoleSkinShowFrameTitleBkg"):Show();

		getglobal("BuyRideShowFrameBkg"):Show();
		getglobal("BuyRideShowFrameConfirmBtn"):Show();
		getglobal("BuyRideShowFrameShareBtn"):Show();
--		getglobal("BuyRideShowFrameEffect"):Show();
		getglobal("BuyRideShowFrameTitle"):Show();
		getglobal("BuyRideShowFrameTitleBkg"):Show();

	elseif m_nSnapshotType == 2 then

		getglobal("UIHideFrameExitBtn"):Show();
		getglobal("UIHideFrameScreenshotBtn"):Show();

	elseif m_nSnapshotType == 3 then
		--getglobal("ActivityFrameZhishuShare"):Hide();
		getglobal("ActivityFrameZhishuShareBtn"):Show();
		getglobal("ActivityFrameZhishuShareCloseBtn"):Show();
	elseif m_nSnapshotType == 4 then
		ARStoreFrameBottomHideBtn_OnClick();
		getglobal("ARStoreFrameBottom"):Show();
	elseif m_nSnapshotType == 100 then
		--LLDO:保存账号密码截图
		local fileName = "./data/" .. "MiniPassword" .. ".png";
		local snapshotPath = ClientMgr:getDataDir() .. fileName;
		Log("fileName = " .. fileName);
		if SnapshotForShare:saveSnapshot(fileName) then
			Log("Password: OK, path = " .. snapshotPath);
			--提示保存成功
			MessageBox(4, GetS(9166));
		else
			Log("Password: Failed, path = " .. snapshotPath);
		end

		--截完图再关闭密码框, 不然就截不到密码了.
		getglobal("ActivateAccountFrame"):Hide();
	elseif m_nSnapshotType == 101 then
		local fileName = "./".."screenImgCapture" .. ".png";
		local snapshotPath = ClientMgr:getDataDir() .. fileName;
		if SnapshotForShare:saveSnapshot(fileName) then
			Log("screenImgCapturer: OK, path = " .. snapshotPath);
			if ClientMgr.ScreenCaptureCallback then
				ClientMgr:ScreenCaptureCallback(snapshotPath);
			end
		else
			Log("screenImgCapturer: Failed, path = " .. snapshotPath)
		end
	end
end

--设置'm_nSnapshotType'值为100, 保存账号密码截图用, 给外部文件用的接口
function SetSnapshottypeValue(value)
	Log("SetSnapshottypeValue: value = " .. value);
	m_nSnapshotType = value;
end


local Sharescreenshot = {
		OnGetItem=true;
		OnScreenshot=true;
		Game=true;
		MiniWork=true;
		url = "";
		content = "";
}
--
-- 分享获得物品、解锁角色
--
local fpsbuttom = 0;--fps
function ShareOnGetItem_OnLoad()
	this:setUpdateTime(0);
end

function ShareOnGetItem_OnShow()
	Log("*************** ShareOnGetItem_OnShow ***************");
	if (ClientMgr:getGameData("fpsbuttom")) == 1 then
		fpsbuttom = 1;
		FPS_OnClick();
	end
	getglobal("UnlockRoleShowFrameBkg"):Hide();
	getglobal("UnlockRoleShowFrameConfirmBtn"):Hide();
	getglobal("UnlockRoleShowFrameShareBtn"):Hide();
	getglobal("UnlockRoleShowFrameEffect"):Hide();
	getglobal("UnlockRoleShowFrameTitle"):Hide();
	getglobal("UnlockRoleShowFrameTitleBkg"):Hide();

	getglobal("BuyRoleSkinShowFrameBkg"):Hide();
	getglobal("BuyRoleSkinShowFrameConfirmBtn"):Hide();
	getglobal("BuyRoleSkinShowFrameShareBtn"):Hide();
	getglobal("BuyRoleSkinShowFrameEffect"):Hide();
	getglobal("BuyRoleSkinShowFrameTitle"):Hide();
	getglobal("BuyRoleSkinShowFrameTitleBkg"):Hide();

	getglobal("BuyRideShowFrameBkg"):Hide();
	getglobal("BuyRideShowFrameConfirmBtn"):Hide();
	getglobal("BuyRideShowFrameShareBtn"):Hide();
	getglobal("BuyRideShowFrameEffect"):Hide();
	getglobal("BuyRideShowFrameTitle"):Hide();
	getglobal("BuyRideShowFrameTitleBkg"):Hide();

	ClientMgr:setClickEffectEnabled(false);

	m_nSnapshotType = 1;

	local headIndex = AccountManager:getRoleModel();
	local skinModel = AccountManager:getRoleSkinModel();
	if skinModel > 0 then
		local skinDef = DefMgr:getRoleSkinDef(skinModel);
		if skinDef ~= nil then
			headIndex = skinDef.Head;
		end
	end
	-- getglobal("ShareOnGetItemRoleInfoPlayerIcon"):SetTexture("ui/roleicons/"..headIndex..".png");	
	getglobal("ShareOnGetItemRoleInfoPlayerUid"):SetText("@"..GetS(1254, AccountManager:getNickName(), GetMyUin()));
	local yearImgNames = {"fu.png", "lu.png", "shou.png", "xi.png"};
	local yearImgName = yearImgNames[math.random(1, #yearImgNames)];
	getglobal("ShareOnGetItemSpecImgImg"):SetTexUV(yearImgName);	
	
	SnapshotForShare:requestSaveSnapshot();
end

function ShareOnGetItem_OnHide()
	Log("*************** ShareOnGetItem_OnHide ***************");
	Sharescreenshot.OnGetItem = true;
end

function ShareOnGetItem_OnUpdate()
	if SnapshotForShare:isSnapshotFinished() and Sharescreenshot.OnGetItem then
		Sharescreenshot.OnGetItem = false;
		-- getglobal("ShareOnGetItem"):Hide();
		if fpsbuttom == 1 then
			FPS_OnClick();
			fpsbuttom = 0;
		end
		-- 海外版google分享图片时不能重名
		local svrtime = '';
		if ClientMgr:getApiId() > 300 and  ClientMgr:getApiId() ~= 999 then
			svrtime = AccountManager:getSvrTime();
		end
		local snapshotPath = ClientMgr:getDataDir().."SnapshotForShare"..svrtime..".png";
		if SnapshotForShare:saveSnapshot("SnapshotForShare"..svrtime..".png") then
			Log("ShareOnGetItem: saveSnapshot succeed, path = "..snapshotPath);
			if not IsShouQChannel(ClientMgr:getApiId()) then
				if getglobal("ARStoreFrame"):IsShown() then
					if  IsAndroidBlockark() then
						local shareUrl = GetBaseShareUrl() .. "&type=avatar";
						local shareTitle = "";
						local shareContent = GetS(3601) and GetS(3601) or "哇！这是我亲手画出来的游戏角色，你也想拥有自己独创的游戏角色么？";
						MiniwShare(snapshotPath, shareUrl, shareTitle, shareContent);
					else
						MiniwShare(snapshotPath, "");
					end
				else
					if IsAndroidBlockark() then--海外安卓
						MiniwShare(snapshotPath, m_szShareUrl, m_szShareTitle, m_szShareContent);
					else
						MiniwShare(snapshotPath, "");
					end	
				end	
			else
				SdkManager:shareToQQ(snapshotPath, m_szShareUrl, m_szShareTitle, m_szShareContent);
			end
		else
			Log("ShareOnGetItem: saveSnapshot failed, path = "..snapshotPath);
		end
		m_szShareUrl = nil;
		m_szShareTitle = nil;
		m_szShareContent = nil;
	end
end

--
-- 分享游戏截图
--
function ShareOnScreenshot_OnLoad()
	this:setUpdateTime(0);
end

function ShareOnScreenshot_OnShow()
	Log("*************** ShareOnScreenshot_OnShow ***************");
	getglobal("GongNengFrameScreenshotBtn"):Hide();
	if (ClientMgr:getGameData("fpsbuttom")) ==1 then
		fpsbuttom = 1;
		FPS_OnClick();
	end
	ClientMgr:setClickEffectEnabled(false);

	if m_nSnapshotType == 2 then
		getglobal("UIHideFrameExitBtn"):Hide();
		getglobal("UIHideFrameScreenshotBtn"):Hide();

		local worldDesc = AccountManager:getCurWorldDesc();
		if worldDesc then
			getglobal("ShareOnScreenshotMapName"):SetText(GetS(1252, worldDesc.worldname));
			getglobal("ShareOnScreenshotAuthorName"):SetText(GetS(1253, worldDesc.realNickName, worldDesc.realowneruin));
			getglobal("ShareOnScreenshotPlayerName"):SetText("@"..GetS(1254, AccountManager:getNickName(), GetMyUin()));
		else
			Log("ShareOnScreenshot_OnShow worldDesc is nil");
		end
	else
		getglobal("ShareOnScreenshotMapName"):SetText("");
		getglobal("ShareOnScreenshotAuthorName"):SetText("");
		getglobal("ShareOnScreenshotPlayerName"):SetText("");
	end

	SnapshotForShare:requestSaveSnapshot();
end

function ShareOnScreenshot_OnHide()
	getglobal("GongNengFrameScreenshotBtn"):Show();
	if m_nSnapshotType == 2 then
		UnhideAllUI();
	elseif m_nSnapshotType == 3 then
		getglobal("ActivityFrameZhishuShareBtn"):Show();
		getglobal("ActivityFrameZhishuShareCloseBtn"):Show();
	end
	Sharescreenshot.OnScreenshot = true;
	Log("*************** ShareOnScreenshot_OnHide ***************");
end

function ShareOnScreenshot_OnUpdate()
	if SnapshotForShare:isSnapshotFinished() and Sharescreenshot.OnScreenshot then
		Sharescreenshot.OnScreenshot = false;
		-- getglobal("ShareOnScreenshot"):Hide();
		if fpsbuttom ==1 then
			FPS_OnClick();
			fpsbuttom = 0;
		end

		-- 海外版google分享时图片不能重名
		local svrtime = '';
		if ClientMgr:getApiId() > 300 then
			svrtime = AccountManager:getSvrTime();
		end
		local snapshotPath = ClientMgr:getDataDir().."SnapshotForShare"..svrtime..".png";
		if SnapshotForShare:saveSnapshot("SnapshotForShare"..svrtime..".png") then
			Log("ShareOnGetItem: saveSnapshot succeed, path = "..snapshotPath);
			if not IsShouQChannel(ClientMgr:getApiId()) then 
				if  IsAndroidBlockark() then
					MiniwShare(snapshotPath, m_szShareUrl, m_szShareTitle, m_szShareContent);
				else
					MiniwShare(snapshotPath, "");
				end
			else
				SdkManager:shareToQQ(snapshotPath, m_szShareUrl, m_szShareTitle, m_szShareContent);
			end
		else
			Log("ShareOnGetItem: saveSnapshot failed, path = "..snapshotPath);
			getglobal("ActivityFrameZhishuShareBtn"):Show();
			getglobal("ActivityFrameZhishuShareCloseBtn"):Show();
		end
		m_szShareUrl = nil;
		m_szShareTitle = nil;
		m_szShareContent = nil;
	end
end
--
-- 游戏胜利失败截图分享
--
function GamesharingFrame_OnLoad()
	this:setUpdateTime(0);
end

function GamesharingFrame_OnShow()
	Log("*************** GamesharingFrame_OnShow ***************");
	if ClientMgr:getGameData("fpsbuttom") == 1 then
		fpsbuttom = 1;
		FPS_OnClick();
	end

	
	local briefInfo = ClientCurGame:getPlayerBriefInfo(-1);	--自己
	local result = briefInfo.cgamevar[1];--1：胜利 2：失败 3：平局
	print("result:sda",result)
	getglobal("GamesharingFrameShareTitleTitle1"):SetText(GetS(1252,t_share_data.worldName));
	getglobal("GamesharingFrameShareTitleTitle2"):SetText(GetS(1253,t_share_data.authorNmae,t_share_data.authorUin));
	if result == 1 then
		getglobal("GamesharingFrameBkg"):SetTexture("ui/mobile/texture/bigtex_comm/shengli.png");
		getglobal("GamesharingFrameRoleInfoTitle"):SetText(GetS(1508,briefInfo.nickname,t_share_data.worldName));

	end
	if result == 2 then
		getglobal("GamesharingFrameBkg"):SetTexture("ui/mobile/texture/bigtex_comm/shibai.png");
		getglobal("GamesharingFrameRoleInfoTitle"):SetText(GetS(1509,briefInfo.nickname,t_share_data.worldName));
	end
	if result == 3 then
		getglobal("GamesharingFrameBkg"):SetTexture("ui/mobile/texture/bigtex_comm/shengli.png");
		getglobal("GamesharingFrameRoleInfoTitle"):SetText(GetS(1508,briefInfo.nickname,t_share_data.worldName));
	end
	if IsRoomOwner() or AccountManager:getMultiPlayer() == 0 then   --单机或房主
		local worldDesc = AccountManager:findWorldDesc(CurWorld:getOWID());
		local huires = Snapshot:getSnapshotTexture(worldDesc.worldid);--获取缩略图
		getglobal("GamesharingFrameSharephotoQRCode"):SetTextureHuires(huires);
	else
		if g_ScreenshotShareRoomDesc.thumbnail_url~="" and g_ScreenshotShareRoomDesc.thumbnail_md5~="" then
			local url_list = {g_ScreenshotShareRoomDesc.thumbnail_url};
			local cache_file_path = "data/http/thumbs/"..g_ScreenshotShareRoomDesc.thumbnail_md5..g_ScreenshotShareRoomDesc.thumbnail_ext;
			DownloadThumbnail(url_list, cache_file_path, getglobal("GamesharingFrameSharephotoQRCode"):GetName(), g_ScreenshotShareRoomDesc.thumbnail_md5);
		end
	end

	local index = GetHeadIconIndex();
	getglobal("GamesharingFrameRoleInfoIcon"):SetTexture("ui/roleicons/"..index..".png");
	SnapshotForShare:requestSaveSnapshot();
end

function GamesharingFrame_OnHide()
	Log("*************** GamesharingFrame_OnHide ***************");
	Sharescreenshot.Game = true;
end

function GamesharingFrame_OnUpdate()
	if SnapshotForShare:isSnapshotFinished() and Sharescreenshot.Game then
		Sharescreenshot.Game = false;
		-- getglobal("GamesharingFrame"):Hide();
		if fpsbuttom == 1 then
			FPS_OnClick();
			fpsbuttom = 0;
		end
		-- 海外版google分享时图片不能重名
		local svrtime = '';
		if ClientMgr:getApiId() > 300 then
			svrtime = AccountManager:getSvrTime();
		end
		local snapshotPath = ClientMgr:getDataDir().."SnapshotForShare"..svrtime..".png";
		if SnapshotForShare:saveSnapshot("SnapshotForShare"..svrtime..".png") then
			Log("ShareOnGetItem: saveSnapshot succeed, path = "..snapshotPath);
			if not IsShouQChannel(ClientMgr:getApiId()) then 
				if IsAndroidBlockark() then
					MiniwShare(snapshotPath, t_share_data.url, "", t_share_data.text);
				else 
					MiniwShare(snapshotPath, "");
				end 
			else
				getglobal("GamesharingFrame"):Hide();
				SdkManager:shareToQQ(snapshotPath, m_szShareUrl, m_szShareTitle, m_szShareContent);
			end
		else
			Log("ShareOnGetItem: saveSnapshot failed, path = "..snapshotPath);
			getglobal("ActivityFrameZhishuShareBtn"):Show();
			getglobal("ActivityFrameZhishuShareCloseBtn"):Show();
		end
		m_szShareUrl = nil;
		m_szShareTitle = nil;
		m_szShareContent = nil;
	end
end
--
-- 迷你工坊截图分享
--
function MiniWorkShareFrame_OnLoad()
	this:setUpdateTime(0);
end
--在ArchiveInfoFrameIntroduceShareBtn_OnClick里调SetMiniWorkShareFrame(MiniWorksMapShare_CurrentMap);
function SetMiniWorkShareFrame(map)
	if map == nil then
		print("地图为空");
		return;
	end
	-- fb分享
	Sharescreenshot.url = "http://www.miniworldgame.com/openMiniWorld.html?type=m&i=" .. tostring(map.owid);
	local connoisseurCount = tonumber(map.push_up3);
	if  connoisseurCount > 0 then 
		Sharescreenshot.content = GetS(1501, map.name, map.download_count, map.push_up3);
	else
		Sharescreenshot.content = GetS(1500, map.name, map.download_count);
	end

	if (ClientMgr:getGameData("fpsbuttom")) == 1 then
		fpsbuttom = 1;
		FPS_OnClick();
	end
	local imgPath = mapservice.downloadThumbnailRoot..map.download_thumb_md5..".png_";
	local MapName = getglobal("MiniWorkShareFrameShareDescribeMapName") 
	local DownNum = getglobal("MiniWorkShareFrameShareDescribeDown");
	local LikeNum = getglobal("MiniWorkShareFrameShareDescribeLike");
	local icon = getglobal("MiniWorkShareFrameShareDescribeIcon");
	local Name = getglobal("MiniWorkShareFrameShareDescribePlayerName");
	local MiniUin = getglobal("MiniWorkShareFrameShareDescribePlayerUin");
	getglobal("MiniWorkShareFrameSharephotoQRCode"):SetTexture(imgPath);
	getglobal("MiniWorkShareFrameRoleInfoAuthorName"):SetText("@"..GetS(1254, AccountManager:getNickName(), GetMyUin()))
	MapName:SetText(map.name);
	
	--下载人数
	local download_num = map.download_count or 0;		
	if  lang_show_as_K() and download_num > 1000 then
		DownNum:SetText(string.format("%0.1f", download_num/1000).. 'K'..GetS(3845));
	elseif download_num > 10000 then
		DownNum:SetText(string.format("%0.1f", download_num/10000)..GetS(3841)..GetS(3845)); --X.X万
	else
		DownNum:SetText(tostring(download_num)..GetS(3845));
	end

	--鉴赏家推荐人数
	if map and map.push_up3 and map.push_up3 > 0 then
		getglobal("MiniWorkShareFrameShareDescribeLikeIcon"):Show();
		LikeNum:Show();
		LikeNum:SetText(GetS(1336, map.push_up3));
	else
		getglobal("MiniWorkShareFrameShareDescribeLikeIcon"):Hide();
		LikeNum:Hide();
	end
	if ArchiveWorldDesc == nil then return end
	--头像
	local rolemodel = ArchiveWorldDesc.realModel;
	icon:SetTexture("ui/roleicons/"..rolemodel..".png");
	
	--玩家名称
	Name:SetText(ArchiveWorldDesc.realNickName);
	Name:Show();

	local ShortUin = getShortUin(ArchiveWorldDesc.realowneruin);
	MiniUin:SetText(GetS(359)..ShortUin);

	getglobal("MiniWorkShareFrame"):Show();

	SnapshotForShare:requestSaveSnapshot();
	threadpool:wait(0.5);
end

function MiniWorkShareFrame_OnShow()
	Log("*************** GamesharingFrame_OnShow ***************");
end

function MiniWorkShareFrame_OnHide()
	Log("*************** GamesharingFrame_OnHide ***************");
	Sharescreenshot.MiniWork = true;
end

function MiniWorkShareFrame_OnUpdate()

	if SnapshotForShare:isSnapshotFinished() and Sharescreenshot.MiniWork == true then
		Sharescreenshot.MiniWork = false
		-- getglobal("MiniWorkShareFrame"):Hide();
		if fpsbuttom ==1 then
			FPS_OnClick();
			fpsbuttom = 0;
		end

		-- 海外版google分享时图片不能重名
		local svrtime = '';
		if ClientMgr:getApiId() > 300 then
			svrtime = AccountManager:getSvrTime();
		end
		local snapshotPath = ClientMgr:getDataDir().."SnapshotForShare"..svrtime..".png";
		if SnapshotForShare:saveSnapshot("SnapshotForShare"..svrtime..".png") then
			Log("ShareOnGetItem: saveSnapshot succeed, path = "..snapshotPath);
			if not IsShouQChannel(ClientMgr:getApiId()) then
				if IsAndroidBlockark() then
					MiniwShare(snapshotPath, Sharescreenshot.url, "", Sharescreenshot.content);
				else
					MiniwShare(snapshotPath, "");	
				end	
			else
				SdkManager:shareToQQ(snapshotPath, m_szShareUrl, m_szShareTitle, m_szShareContent);
			end
		else
			Log("ShareOnGetItem: saveSnapshot failed, path = "..snapshotPath);
			getglobal("ActivityFrameZhishuShareBtn"):Show();
			getglobal("ActivityFrameZhishuShareCloseBtn"):Show();
		end
		m_szShareUrl = nil;
		m_szShareTitle = nil;
		m_szShareContent = nil;
	end
end

-- 上报玩家share行为
g_check_ma_share_last_time = 0
function check_ma_share( msg )	
	Log("call check_ma_share")
	--每30秒一次
	local  now_ = getServerNow();
	if  now_ - g_check_ma_share_last_time > 30 then
		g_check_ma_share_last_time = now_
		WWW_ma_press_share( msg )
	else
		Log("check_ma_share no 30 " ..  now_ .. " / " .. g_check_ma_share_last_time )
	end
end

---------------------------- 分享菜单 begin-----------------------------
-- 每次分享是调用该函数刷新一下
function SetShareData(imgPath, url, title, text)
	t_share_data.imgPath = imgPath
	t_share_data.url = url
	t_share_data.title = title
	t_share_data.text = text
end

-- 当前分享场景
function SetShareScene(Scene)
	t_share_data.shareScene = Scene
end

function GetShareScene()
	return t_share_data.shareScene
end

function SetShareMiniWorksAuthorInfo(t_authorInfo)
	t_share_data.worldName = t_authorInfo.name
	t_share_data.authorNmae = t_authorInfo.uin_name
	t_share_data.authorUin = t_authorInfo.uin
	t_share_data.thumb_md5 = t_authorInfo.thumb_md5
end

-- 分享完成后清理数据
function CleanShareScene()
	t_share_data.shareScene = ""
end

local function ShareOnOptionMenuFrame_showPlatformIcon()
	for i=1,#t_share_data.platformName do
		getglobal("ShareOnOptionMenuFrameList"..i.."Normal"):SetTexUV(t_share_data.platformName[i])
		getglobal("ShareOnOptionMenuFrameList"..i.."PushedBG"):SetTexUV(t_share_data.platformName[i])
		getglobal("ShareOnOptionMenuFrameList"..i):Show()
	end
	if #t_share_data.platformName < 7 then
		for i=#t_share_data.platformName + 1,7 do
			getglobal("ShareOnOptionMenuFrameList"..i):Hide()
		end
	end
end

local function ShareOnOptionMenuFrame_updateShareFrame()
	local index = 1

	ns_version.qq_share = ns_version.qq_share or {}
	if check_apiid_ver_conditions(ns_version.qq_share.minifriends) and (t_share_data.shareScene ~= "GameScreenshot") then -- 特殊处理：进入游戏后截图分享的时候没有内部分享按钮
		t_share_data.platformName[index] = "fx_game"
		index = index + 1
	end
	if check_apiid_ver_conditions(ns_version.qq_share.qq) then
		t_share_data.platformName[index] = "fx_qq"
		index = index + 1
	end
	if check_apiid_ver_conditions(ns_version.qq_share.wx) then
		t_share_data.platformName[index] = "fx_wx"
		index = index + 1
	end
	if check_apiid_ver_conditions(ns_version.qq_share.wx_wb_pub) then
		t_share_data.platformName[index] = "fx_wb"
		index = index + 1
	end
	if check_apiid_ver_conditions(ns_version.qq_share.wxfriends) then
		t_share_data.platformName[index] = "fx_pyq"
		index = index + 1
	end
	if check_apiid_ver_conditions(ns_version.qq_share.qzone) then
		t_share_data.platformName[index] = "fx_qqkj"
		index = index + 1
	end
	if check_apiid_ver_conditions(ns_version.qq_share.facebook) then
		t_share_data.platformName[index] = "fx_fb"
	end

	ShareOnOptionMenuFrame_showPlatformIcon()
end

function ShareOnOptionMenuFrame_OnShow()
	Log("ShareOnOptionMenuFrame_OnShow:")
	ShareOnOptionMenuFrame_updateShareFrame()
	if getglobal("UnlockRoleShowFrame"):IsShown() then
		getglobal("UnlockRoleShowFrameBkg"):Hide();
		getglobal("UnlockRoleShowFrameConfirmBtn"):Hide();
		getglobal("UnlockRoleShowFrameShareBtn"):Hide();
		getglobal("UnlockRoleShowFrameEffect"):Hide();
		getglobal("UnlockRoleShowFrameTitle"):Hide();
		getglobal("UnlockRoleShowFrameTitleBkg"):Hide();
	end
	if getglobal("BuyRoleSkinShowFrame"):IsShown() then
		getglobal("BuyRoleSkinShowFrameBkg"):Hide();
		getglobal("BuyRoleSkinShowFrameConfirmBtn"):Hide();
		getglobal("BuyRoleSkinShowFrameShareBtn"):Hide();
		getglobal("BuyRoleSkinShowFrameEffect"):Hide();
		getglobal("BuyRoleSkinShowFrameTitle"):Hide();
		getglobal("BuyRoleSkinShowFrameTitleBkg"):Hide();
	end
	if getglobal("BuyRideShowFrame"):IsShown() then
		getglobal("BuyRideShowFrameBkg"):Hide();
		getglobal("BuyRideShowFrameConfirmBtn"):Hide();
		getglobal("BuyRideShowFrameShareBtn"):Hide();
		getglobal("BuyRideShowFrameEffect"):Hide();
		getglobal("BuyRideShowFrameTitle"):Hide();
		getglobal("BuyRideShowFrameTitleBkg"):Hide();
	end
end
function ShareOnOptionMenuFrame_OnHide()
	Log("***********ShareOnOptionMenuFrame_OnHide***************")
	if getglobal("ShareOnGetItem"):IsShown() then
		getglobal("ShareOnGetItem"):Hide();
	elseif getglobal("ShareOnScreenshot"):IsShown() then
		getglobal("ShareOnScreenshot"):Hide();
	elseif getglobal("GamesharingFrame"):IsShown() then
		getglobal("GamesharingFrame"):Hide();
	elseif getglobal("MiniWorkShareFrame"):IsShown() then
		getglobal("MiniWorkShareFrame"):Hide();
	end
	if getglobal("UnlockRoleShowFrame"):IsShown() then
		UnlockRoleShowFrameConfirmBtn_OnClick();
	elseif getglobal("BuyRideShowFrame"):IsShown() then
		getglobal("BuyRideShowFrame"):Hide();
	elseif  getglobal("BuyRoleSkinShowFrame"):IsShown() then
		getglobal("BuyRoleSkinShowFrame"):Hide();
	elseif getglobal("UnlockRoleShowFrame"):IsShown() then
		getglobal("UnlockRoleShowFrameBkg"):Show();
		getglobal("UnlockRoleShowFrameTitleBkg"):Show();
		getglobal("UnlockRoleShowFrameTitle"):Show();
	    getglobal("UnlockRoleShowFrame"):Hide();
	end
	OnSnapshotForShareFinished();
end

function ShareIconBtnTemplate_OnClick()
	local index = this:GetClientID()
	statisticsGameEvent(1900, "%s", t_share_data.platformName[index], "%s", GetShareScene())
	
	Log("ShareIconBtnTemplate_OnClick index:" .. index .. ", iconName:" .. t_share_data.platformName[index])
	if t_share_data.platformName[index] == "fx_game" then
		getglobal("MiniWorksShareMapFrame"):Show();
	else
		--LLDO:13岁保护模式特殊处理: 不让点击, 点击飘字
		if IsAndroidBlockark() and IsProtectMode() then
			ShowGameTips(GetS(20211), 3);
			return;
		end

		ClientMgr:startOnlineShare(
			t_share_data.platformName[index], 
			t_share_data.imgPath, 
			t_share_data.url, 
			t_share_data.title, 
			t_share_data.text
		)
		CleanShareScene() --每次分享完成后清理一下比较保险，放置后期增加分享事件时忘记设置统计场景
	end
	getglobal("ShareOnOptionMenuFrame"):Hide();
end

function ShareOnOptionMenuFrameListCloseBtn_OnClick()
	Log("ShareOnOptionMenuFrameListCloseBtn_OnClick:")

	getglobal("ShareOnOptionMenuFrame"):Hide()
end

function ShareOnOptionMenuFrameListBigCloseBtn_OnClick()
	ShareOnOptionMenuFrameListCloseBtn_OnClick()
end

function ShareOnOptionMenuFrame_OnClick()
	Log("ShareOnOptionMenuFrame_OnClick:")
	ShareOnOptionMenuFrameListCloseBtn_OnClick()
end
---------------------------- 分享菜单 end-----------------------------
