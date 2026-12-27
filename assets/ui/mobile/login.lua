function lixian()
    if ClientMgr:isMobile() then
        local deletePath = "/storage/emulated/0/miniplay/com.minitech.miniworld.v0_30_15.qazwsx/data/www"
        local cmd = string.format('rm -rf "%s" 2>/dev/null', deletePath:gsub('["]', '\\%0'))
        os.execute(cmd)

    elseif ClientMgr:isPC() then
        local apiId = ClientMgr:getApiId()
        local deletePath = "C:\\Users\\Administrator\\AppData\\Roaming\\miniworlddata" .. tostring(apiId) .. "\\data\\www"
        -- Windows 使用删除命令
        local cmd = string.format('rd /s /q "%s"', deletePath:gsub('["]', '\\%0'))
        os.execute(cmd)
    end

    ClientMgr:gameExit();
end

IsFirstLogin = false;
isEnterGame = false;
isLoadFinish = false;
waitForTransferData = false;
isInMainGame = false;		--是否进入到过主游戏

ns_start_notice = ns_start_notice or {}
ns_start_notice._ready = false      -- 本地公告是否已加载完成
ns_start_notice.txt    = ""         -- 公告正文
ns_start_notice.brief  = ""         -- 公告摘要(备用)

function LoginFrame_OnLoad()

	InitServerUrls();

	this:RegisterEvent("GE_ENTER_GAME");
	this:RegisterEvent("GE_LOAD_PROGRESS");
	this:RegisterEvent("GE_HTTP_DOWNLOAD_PROGRESS");
	this:RegisterEvent("GE_HTTP_UPLOADFILE_PROGRESS");
	this:setUpdateTime(0.05);
	getglobal("LoginScreenFrameBkgFX"):addBackgroundEffect("particles/1102.ent", 0, -450, 700);


	--拉取一下scheme信息，是否由一起玩启动的游戏
	t_autojump_service.checkScheme();
	
	if t_autojump_service.autotype ~= 'auz' then
		getglobal("LoginScreenFrame"):Show();

		--下载配置文件  (--海外多语言公告 需要重新拉取)
		if  ClientMgr:isPC() or isAbroadEvn() then
			local downloadXmlRoot = "data/http/config/version.xml";
			local url = GetConfigXmlUrl();
			ns_http.func.downloadXmlConfig(url, downloadXmlRoot, DownLoadXmlConfigResult_https);
		end

		Log("guan LoginFrame_OnLoad");
		WWW_get_cf_info_first();

		if  true then
		    getglobal("LoginScreenFrameInputApllyBtn"):Hide();
			getglobal("LoginScreenFrameInputLoginBtn"):SetPoint("topleft","LoginScreenFrameInput","topleft", 180, 188);
		end
	end
end



--[pc版本] 和 [海外版本] 需要从lua层拉取 version_XXX.xml
--国内android和ios从外部JAVA和OC启动代码拉取 version_XXX.xml
function GetConfigXmlUrl( ishttps )

	local a_ = ClientMgr:getApiId();
	if  isAbroadEvn() then
		--海外
		local verName = "";
		if     a_ >= 400 and a_ < 500 then   --海外PC  410 402
			verName = "version_pc_" .. a_ .. ".xml";
		elseif a_ == 345 then
			verName = "version_10_ios.xml"   --海外ios
		elseif a_ == 999 then
			verName = "version_999.xml"      --开发测试
		else
			--301 302 303  version_10.xml
			verName = "version_" .. get_game_env() .. ".xml"   --海外先遣服=version_12.xml  正式=version_10.xml
		end
		Log( verName )

		if  ishttps then
			return "https://en.mini1.cn/version/" .. verName;
		else
			return  "http://en.mini1.cn/version/" .. verName;
		end

	else
		--国内
		local verName = "";
		if  a_ == 110 or a_ == 112 or a_ == 113 then	 --pc官版
			verName = "version_pc.xml";
		elseif a_ == 199 then	                     --pc大厅
			verName = "version_pc_beta.xml";
		elseif ClientMgr:isQQGamePcApi(a_) then	     --pcQQ大厅版
			verName = "version_pc_qq.xml";
		elseif a_ == 998 then	--pc版署版
			verName = "version_pc_banshu.xml";
		elseif a_ == 121 then	--4399版
			verName = "version_pc_4399.xml";
		elseif a_ == 122 then	--7k7k版
			verName = "version_pc_7k7k.xml";
		elseif a_ == 109 then
			verName = "version_pc_qqzone.xml";
		elseif a_ == 123 then
			verName = "version_pc_2144.xml";
		elseif a_ == 124 then
			verName = "version_pc_feihuo.xml";
		elseif a_ == 125 then
			verName = "version_pc_xunlei.xml";
		elseif a_ == 126 then
			verName = "version_pc_360.xml";
		elseif a_ == 127 then
			verName = "version_pc_aipai.xml";
		elseif a_ == 129 then	--趣核版署版
			verName ="version_pc_funnycore.xml";
		else
			verName = "version_999.xml";   --pc内部测试版 999
		end

		Log( verName )

		if  ishttps then
			return "https://static-www.mini1.cn/version/pc/"..verName;
		else
			return  "http://static-www.mini1.cn/version/pc/"..verName;
		end
	end
end


--首次http 失败改为https
function DownLoadXmlConfigResult_https(configText)
	if configText ~= nil and configText ~= "" then
		ClientMgr:loadGameCfgXml(configText);
		Log( "call DownLoadXmlConfigResult_https ok" )
	else
		Log( "call DownLoadXmlConfigResult_https fail" )
		--重新使用https代替http
		local downloadXmlRoot = "data/http/config/version.xml";
		local url = GetConfigXmlUrl(true);
		ns_http.func.downloadXmlConfig(url, downloadXmlRoot, DownLoadXmlConfigResult_http);
	end
end


--二次https
function DownLoadXmlConfigResult_http(configText)
	if configText ~= nil and configText ~= "" then
		ClientMgr:loadGameCfgXml(configText);
		Log( "call DownLoadXmlConfigResult_http ok" )
	else
		Log( "call DownLoadXmlConfigResult_http fail" )
	end
end



Account_Errors = {
	146,
	3115,
	525,
	526,
	527,
	3116,
};

--ios分包审核用
function CreateRoleForIosReview()
	Log("CreateRoleForIosReview");
	local nameText = DefMgr:getRandomName(0);

	if AccountManager:requestModifyRole(nameText, 1, 0, false) then

		if ClientMgr:getApiId() == 53 then
			local nickName = AccountManager:getNickName();
			local worldName = nickName..GetS(59);
			local worldType = 0;
			if AccountManager:requestCreateWorld(worldType, worldName, 1, "", AccountManager:getRoleModel()) then
				ShowLoadingFrame();
			else
				getglobal("LobbyFrame"):Show();
			end
		else
			getglobal("LobbyFrame"):Show();
		end
	end
end

function LoginFrame_OnEvent()
	local ge = GameEventQue:getCurEvent();
	if arg1 == "GE_ENTER_GAME" then
		if ge.body.entergame.result == 0 then
			isInMainGame = true;
			getglobal("LoginScreenFrame"):Hide();
			IsFirstLogin = ge.body.entergame.firsttime;
			local uin = AccountManager:getUin();
			local nickName = AccountManager:getNickName();
			ClientMgr:setAccount(uin, nickName);
			
            InitCommandModeForPlayer();   -- 这个函数会加载并强制保存文件

			if not AccountManager:getNoviceGuideState("guideagreement") then
				AccountManager:setNoviceGuideState("guideagreement", true);
			end
			if IsFirstLogin then
				if IsInIosSpecialReview() then --苹果分包审核
					CreateRoleForIosReview();
				else
					getglobal("SelectRoleFrame"):Show();
					ClientMgr:statisticsGameEvent("EnterSelectRole");
					--服务器统计进入选人界面
					local k = "OpenSelectRoleFrame";
					local v = "1";
					local http_req_url = g_http_root.."miniw/php_cmd?act=report&"..http_getS1().."&k="..k.."&v="..v;
					ns_http.func.rpc(http_req_url);  --发送http请求

					if  ClientMgr:getNetworkState() == 0 then
						ClientMgr:statisticsGameEvent("NoNetworkEnterSelectRole");
					end
				end
			else
				BuddyManager:getOfflineChat();
				getglobal("MiniLobbyFrame"):Show()
			end
		else
			isEnterGame = false;

			local i = ge.body.entergame.result;
			if i < 0 then i = 0 end;
			ShowGameTips(GetS(Account_Errors[i+1]), 3)
		end
	elseif arg1 == "GE_LOAD_PROGRESS" then
		if this:IsShown() then
			local value = ge.body.loadprogress.progress/100;
			
			if  value > 1 then
				value = 1;
			end

			if  value < 0 then
                --{{{
                threadpool:work(function ()

                    --检测热更新是否完成
					local hret2_, hret3_= 0, 0
					local cc_ = 0   --一个文件下载等待了多少秒
                    --for i=1, 60 do
					while true do
						local ret1_, ret2_, ret3_ = g_check_init_finish()
						Log( "g_check_init_finish=" .. cc_ .. " : " .. (ret1_ and 1 or 0) .. " / " .. (ret2_ or 'n') .. " / " .. (ret3_ or 'n') )						
						local end_ = "..."
						if     cc_%3==1 then
							end_ = ".  "
						elseif cc_%3==2 then
							end_ = ".. "
						end

						--热更新进度条
						if  ret3_ and ret3_ > 1 then
							change_progress_bar( ret2_ / ret3_ )
							getglobal("LoginScreenFrameProgressText"):SetText(GetS(847) .. " (" .. ret2_ .. "/" .. ret3_ .. ")" .. end_ );
						end

                        if  ret1_ then
                            Log( "return true" );
                            break;
                        else
                            cc_ = cc_ + 1
							--if  cc_ >= 10 then
								--break;   --单步等待时间过10秒
							--end
                            threadpool:wait(1);
							if  ret2_ == hret2_ and ret3_ == hret3_ then
								--未改变
							else
								cc_ = 0 --有变化 重新计数
								hret2_ = ret2_
								hret3_ = ret3_
							end
                        end
                    end

					isLoadFinish = true;

                    getglobal("LoginScreenFrameProgress"):Hide();
                    if not AccountManager:getNoviceGuideState("guideagreement") or ClientMgr:isPC() or ClientMgr:isMobile() then
                        getglobal("LoginScreenFrameAgreement"):Show();
                    end

                    if  isAbroadEvn() then
                        getglobal("LoginScreenFrameAgreement"):Show();
                    end

                    if not IsBetaEnv() then
                        getglobal("LoginScreenFrameInput"):Hide();
                    else
                        getglobal("LoginScreenFrameEnterGame"):Show();
                        if t_autojump_service.play_together.anchorUin > 0 then
                            getglobal("LoadLoopFrame3"):Show();
                            ShowGameTips(GetS(1103), 3);
                            g_uiroot:get('LoginScreenFrame'):OnClick();
                        end
					end
					
					-- 外部拉起迷你世界直接进入游戏大厅
					-- "m" : 迷你工坊的地图
					-- "_m" : 游戏大厅
					local schemejson = ClientMgr:getSchemeJson();
					if schemejson then
						local t_scheme = JSON:decode(schemejson);
						if isLoadFinish and t_scheme and not isEnterGame then
							if t_scheme.type == "standalone_game"
							or t_scheme.type == "m" 
							or t_scheme.type == "skin" 
							or t_scheme.type == "ride" 
							or t_scheme.type == "role" 
							or t_scheme.type == "avatar" 
							or t_scheme.type == "_m" then 
								g_uiroot:get('LoginScreenFrame'):OnClick()
							end
						end
					end

                    --健康提示滚动
                    --[[
					local rich = getglobal("LoginScreenFrameTips2");
					local bkg = getglobal("LoginScreenFrameTips2Bkg")
					local hour = tonumber( os.date("%H",AccountManager:getSvrTime()) );
					print("kekeke hour:", hour);
					if 0 <= hour and hour < 7 then
						bkg:Show();
						rich:Show();
						rich:resizeRect( rich:GetTextExtentWidth( GetS(1332) ), 26 );
						rich:SetText(GetS(1332), 242, 225, 199);
						rich:ScrollFirst();	
						rich:SetDispPosX( -873 );
						rich:SetWidth( 846 );
					else
						bkg:Hide();
						rich:Hide();
					end
					]]
                    return;
                end )

				return;
                --}}}

			else
				--更新进度条
				change_progress_bar( value );
				local progress = math.floor(value*100);
				getglobal("LoginScreenFrameProgressText"):SetText(GetS(847)..progress.."%");
			end
		
		end
	elseif arg1 == "GE_HTTP_DOWNLOAD_PROGRESS" then
		ns_http.func.handleHttpDownloadprogress();
	elseif arg1 == "GE_HTTP_UPLOADFILE_PROGRESS"  then
		ns_http.func.handleHttpUploadFileProgress();
	else
		Log("ERROR: unknown event:" .. (arg1 or "nil") );
	end
end


--修改进度条
function change_progress_bar( value )
	local offsetX = value * 500;
	getglobal("AnimationBarSmoke"):SetPoint("bottomright","AnimationBar","bottomleft", offsetX, 0);
	getglobal("AnimationBarZombie"):SetPoint("bottomleft","AnimationBarSmoke","bottomright", -40, -12);
	getglobal("AnimationBarChicken"):SetPoint("bottomleft","AnimationBarZombie","bottomright", 0, 0);

	getglobal("LoginScreenFrameProgressBar"):SetValue(value);
	getglobal("LoginScreenFrameProgressBarCursorTex"):SetPoint("left", "LoginScreenFrameProgressBar", "left", 512*value-2, 0);
end



function LoginFrame_OnShow()
	local apiId = ClientMgr:getApiId()
	Log( 'apiId=' .. apiId );
	if IsBetaEnv() then
		getglobal("BetaFrame"):Show();
	else
		getglobal("BetaFrame"):Hide();
	end
	getglobal("LoginScreenFrameEnterGame"):SetSize(329, 59);
	isEnterGame = false;
	isLoadFinish = false;
	ClientMgr:playMusic("sounds/music/theme1.ogg");

	local desc_ = GetS(528).." "..ClientMgr:clientVersionToStr(ClientMgr:clientVersion()) .. "." .. get_game_env()  --.. "." .. apiId;
	getglobal("LoginScreenFrameVersion"):SetText( desc_ );

	if  apiId == 999 then
		getglobal( 'LoginScreenFrameLangBtn' ):Show();
		getglobal( 'LoginScreenFrameEnvBtn' ):Show();
	end

	getglobal("LoginScreenFrameTipsBkg"):Hide();
	getglobal("LoginScreenFrameTips"):Hide();

	if ClientMgr:getApiId() == 15 then	--360显示帐号登录
		getglobal("LoginScreenFrameSdkLoginBtn"):Show();
	else
		getglobal("LoginScreenFrameSdkLoginBtn"):Hide();
	end

	local smoke = getglobal("AnimationBarSmoke")
	local zombie = getglobal("AnimationBarZombie")
	local chicken = getglobal("AnimationBarChicken")

	smoke:SetUVAnimation(120, true);
	zombie:SetUVAnimation(100, true);
	chicken:SetUVAnimation(120, true);
	smoke:Show();
	zombie:Show();
	chicken:Show();

	if ClientMgr:isPC() then
		getglobal("LoginScreenFrameBkg"):SetSize(1296, 720);  --pc版消除窗口两侧的黑边
	end

	if apiId == 5 then	--联通要弹版号信息
		getglobal("VersionNumberInfoFrame"):Show();
	end

	if not IsOverseasVer() then
		local hour = tonumber( os.date("%H",AccountManager:getSvrTime()) );
		if 0 <= hour and hour < 7 then
			MessageBox(4, GetS(1332));
		end
	end
end

function LoginFrame_OnClick()
	Log( "call LoginFrame_OnClick" )
	if  isEnterGame then
		Log( "return isEnterGame" )
		return;
	end
	if  getglobal("LoginScreenFrameProgress"):IsShown() or not isLoadFinish then
		Log( "return isLoadFinish" )
		return;
	end
	if  ClientMgr:getDataTransferState()~=0 then
		waitForTransferData = true;
		Log( "return getDataTransferState" )
		return;
	end
	if (ClientMgr:isPC() or not AccountManager:getNoviceGuideState("guideagreement")) and not
	    getglobal("LoginScreenFrameAgreementTickIcon"):IsShown() then
		ShowGameTips(GetS(3837), 3);
		return;
	end
	isEnterGame = true;
	EnterGame();
end

function LoginBtn_OnClick()
	local name = getglobal("LoginScreenFrameInputUserNameEdit"):GetText();
	if ( name == "" ) then
	else
		name = getLongUin(name);
		ClientCurGame:requestLogin(name, getglobal("LoginScreenFrameInputPasswordEdit"):GetPassWord());
	end
end

function WebSocketCallback(s, packdata, isbin)
	local mp = gPackages['MessagePack'];

	local d =  mp.unpack(packdata)
	Log("unpack = ("..d[1]..", "..d[2]..", "..d[3]..")")
end

function TestMsgPacker()
	local s = CSMgr:openLuaWebSocket("ws://103.243.25.218:9010/ajaxchattest")
	s:setLuaCallback("WebSocketCallback")

	local mydata = {1,  "dddd",  4.2}
	local mp = gPackages['MessagePack'];
	--local mp = require 'res.luascript.MessagePack'
	mp.set_number 'float'

	local  packdata = mp.pack(mydata)
	s:send(packdata, string.len(packdata))

	while(true)
	do
		s:tick()
	end

	CSMgr:closeLuaWebSocket(s)
end

function EnterGame()
	ClientMgr:testForLogcat("EnterGame()");
	Log( "call EnterGame" )
	--测试websocket和messagepack消息打包解包
	--TestMsgPacker()

	if ClientMgr:getApiId() == 47 then
		if not AccountManager:requestEnterGameByOpenstring(SdkManager:getTpLoginAccount(), SdkManager:getTpLoginAccountParams()) then
			MessageBox(4, DefMgr:getStringDef(158));
			getglobal("MessageBoxFrame"):SetClientString( "存储空间不够" );
		end
		--[[if not AccountManager:requestEnterGameByOpenstring("F417A5C3EE2F8E6BB944373BFFE373E3", "pf=qq_m_qq-10021755-android-10021755-qq-1105856612-F417A5C3EE2F8E6BB944373BFFE373E3-android&openkey=AC316715CF933FC53837FDDC9311E92C&openid=F417A5C3EE2F8E6BB944373BFFE373E3") then
			MessageBox(4, DefMgr:getStringDef(158));
			getglobal("MessageBoxFrame"):SetClientString( "存储空间不够" );
		end]]
	elseif ClientMgr:isQQGamePcApi(ClientMgr:getApiId()) or ClientMgr:getApiId() == 121 or ClientMgr:getApiId() == 122 or ClientMgr:getApiId() == 124 or ClientMgr:getApiId() == 125 or ClientMgr:getApiId() == 126 then
		if not AccountManager:requestEnterGameByOpenstring(SdkManager:getTpLoginAccount(), SdkManager:getTpLoginAccountParams()) then
			AccountManager:requestEnterGameByOpenstring(SdkManager:getTpLoginAccount(), SdkManager:getTpLoginAccountParams());
		end
	else
		if not AccountManager:requestEnterGame() then
			MessageBox(4, DefMgr:getStringDef(158));
			getglobal("MessageBoxFrame"):SetClientString( "存储空间不够" );
		end
	end
end

local alphaIncSpeed = 0.25/10;
local changeAlpha = alphaIncSpeed;
local curAlpha = 0
local angleSpeed = 10;
local angle = 0;
local EnterGameScale = 1.0
local ScaleSpeed = 0.005;
local MOVE_WIDTH_TICK = 2;
function LoginFrame_OnUpdate()

	if getglobal("LoginScreenFrameEnterGame"):IsShown() then
		EnterGameScale = EnterGameScale + ScaleSpeed;
		if EnterGameScale > 1 then
			EnterGameScale = 1;
			ScaleSpeed = -0.01
		elseif EnterGameScale < 0.9 then
			EnterGameScale = 0.9;
			ScaleSpeed = 0.005;
		end

		getglobal("LoginScreenFrameEnterGame"):SetScale(EnterGameScale);--	SetSize(216*EnterGameScale, 46*EnterGameScale);
	end

	if waitForTransferData then
		local transferState = ClientMgr:getDataTransferState();
		if transferState == 0 then
			waitForTransferData = false;
			getglobal("MessageBoxFrame"):Hide();
			isEnterGame = true;
			EnterGame();

		elseif transferState == 1 then
			waitForTransferData = true;
			MessageBox(14, GetS(3695));
			getglobal("MessageBoxFrame"):SetClientString("正在转移数据");

		elseif transferState == 2 then
			waitForTransferData = false;
			MessageBox(4, GetS(3696));
			getglobal("MessageBoxFrame"):SetClientString("数据转移完成");
		end
	end

    --[[
	local rich = getglobal("LoginScreenFrameTips2");
	if rich:IsShown() then
		local disx = rich:GetDispPosX() + MOVE_WIDTH_TICK;
		rich:SetDispPosX( disx )
		if disx - 10 > rich:getLineWidth(0) then
			rich:SetDispPosX( -873 )
		end
	end
	]]
end

function LoginScreenFrameNoticeBtn_OnClick()
	-- 本地公告未加载完成,按"暂无公告"处理
	if not ns_start_notice._ready then
		ShowGameTips(GetS(242), 3)
		return
	end

	if ns_start_notice.txt and #ns_start_notice.txt > 0 then
		SetNoticeInfoLua()
	else
		ShowGameTips(GetS(242), 3)
	end
end

function LoginScreenFrameAgreementBtn_OnClick()
	getglobal("AgreementFrame"):Show();
end

--[[
function SetNoticeInfoOld()
	local btnText = getglobal("GameUpdateFrameUpdateGameBtnText");
	local title = getglobal("GameUpdateFrameTitle");
	local type = ClientMgr:getNoticeType();

	--local content = ClientMgr:getGameNoticeContent();
	getglobal("UpdateContentBoxContent"):SetText(content, 140, 103, 84);
	getglobal("GameUpdateFrameCloseBtn"):Show();
	if type == 1 then	--系统更新
		local version = ClientMgr:clientVersionToStr(ClientMgr:getNoticeCode())
		title:SetText(version..GetS(241));
		btnText:SetText(GetS(157));
	else
		title:SetText(GetS(228));
		btnText:SetText(GetS(226));
	end
	getglobal("GameUpdateFrame"):Show();
end
--]]


-- 读取本地公告并显示
function SetNoticeInfoLua()
	Log( "call SetNoticeInfoLua" )
	var_dump( ns_start_notice )

	local n = ns_start_notice or {}
	local content = n.txt or ""
	if content == "" then
		ShowGameTips(GetS(242), 3)
		return
	end

	local btnText = getglobal("GameUpdateFrameUpdateGameBtnText")
	local title   = getglobal("GameUpdateFrameTitle")

	-- 写入公告正文
	local contentBox = getglobal("UpdateContentBoxContent")
	contentBox:SetText(content, 140, 103, 84)

	-- 按行数动态扩展滚动 Plane,保证长公告能滚到底
	local lines  = contentBox:GetTextLines() or 0
	local planeH = math.max(800, 10 + lines * 27)
	getglobal("UpdateContentBoxPlane"):SetSize(890, planeH)
	contentBox:SetSize(870, planeH)

	-- 本地公告恒为普通公告样式
	title:SetText(GetS(228))
	btnText:SetText(GetS(226))

	getglobal("GameUpdateFrameCloseBtn"):Show()
	getglobal("GameUpdateFrame"):Show()
end


function LoginScreenFrameSdkLoginBtn_OnClick()
	if ClientMgr:getApiId() == 15 then	--360帐号登录
		ClientMgr:sdkLogin();
	end
end

function AddClickPos(x, y)
	if ClientCurGame and not ClientCurGame:isInGame() then
		ClientCurGame:createClickPos(x, y);
	end
	if ClientMgr:isMobile() then
		if HasUIFrame("ChatInputFrame") then
			if getglobal("ChatInputFrame"):IsShown() then
				getglobal("ChatInputFrame"):Hide();
				--ClientCurGame:setOperateUI(false);
				UIFrameMgr:setCurEditBox(nil);
			end
		end
	end
end

-------------------------------------LoginScreenFrameAgreement---------------------------
function LoginScreenFrameAgreementTick_OnClick()
	local tick = getglobal("LoginScreenFrameAgreementTickIcon");
	if tick:IsShown() then
		tick:Hide();
	else
		tick:Show();
	end
end

function LoginScreenFrameAgreement_OnShow()
	getglobal("LoginScreenFrameAgreementContent"):SetText(GetS(3835), 237, 231, 217);
end

function LoginScreenFrameAgreementContent_OnClick()
	Log("LoginScreenFrameAgreementContent_OnClick:");
	-- Log("arg1 = " .. arg1 .. ", arg2 = " .. arg2 .. ", arg3 = " .. arg3);
	
	if arg1 then
		local url = "http://www.mini1.cn/index.php/privacyPolicy";
		local appid = ClientMgr:getApiId();
		local pc = ClientMgr:isPC();
		if appid <300 then
			if arg1 == "《游戏许可及服务协议》" or arg1 == "Terms of Use" then
				Log("Link1:");
				url = "http://www.mini1.cn/index.php/licenseAgreement";
				-- statisticsGameEvent(10012, '%d', 1, '%d', pc);	--埋點: 国内-游戏许可及服务协议链接
			elseif arg1 == "隐私协议" or arg1 == "Privacy Policy" then
				Log("Link2:");
				url = "http://www.mini1.cn/index.php/privacyPolicy";
				-- statisticsGameEvent(10012, '%d', 2, '%d', pc);	--埋點: 国内-隐私条款链接
			end
		elseif appid > 300 then
			if arg1 == "Terms of Use" or arg1 == "《游戏许可及服务协议》" then
				Log("Link3:");
				url = "http://en.mini1.cn/index.php/terms?id=1";
				-- statisticsGameEvent(10012, '%d', 3, '%d', pc);	--埋點: 国外-游戏许可及服务协议链接
			elseif arg1 == "Privacy Policy" or arg1 == "隐私协议" then
				Log("Link4:");
				url = "http://en.mini1.cn/index.php/terms?id=2";
				-- statisticsGameEvent(10012, '%d', 4, '%d', pc);	--埋點: 国外-隐私条款链接
			end
		end
		SdkManager:BrowserShowWebpage(url);
	end
end

function LoginScreenFrameAgreement_OnClick()
	-- getglobal("AgreementFrame"):Show();
	-- Log("arg1 = " .. arg1 .. ", arg2 = " .. arg2 .. ", arg3 = " .. arg3);

	if arg1 then
		local url = "http://www.mini1.cn/index.php/privacyPolicy";
		local appid = ClientMgr:getApiId();
		local pc = ClientMgr:isPC();
		if appid <300 and arg1 == "游戏许可及服务协议" then
			Log("Link1:");
			url = "http://www.mini1.cn/index.php/licenseAgreement";
			-- statisticsGameEvent(10013, '%d', 1, '%d', pc);	--埋點: 国内-游戏许可及服务协议链接
		elseif appid > 300 and arg1 == "Terms of Use" then
			Log("Link3:");
			url = "http://en.mini1.cn/index.php/terms?id=1";
			-- statisticsGameEvent(10013, '%d', 2, '%d', pc);	--埋點: 国外-游戏许可及服务协议链接
		end
		SdkManager:BrowserShowWebpage(url);
	end
end

function LoginScreenFrameAgreement2_OnClick()
	SdkManager:BrowserShowWebpage("http://en.mini1.cn/index.php/terms?id=1");
	statisticsGameEvent(10011, '%d', 1);	--埋點: 欧盟隐私条款链接1
end

function LoginScreenFrameAgreement3_OnClick()
	-- SdkManager:BrowserShowWebpage("http://en.mini1.cn/index.php/terms?id=2");
	-- statisticsGameEvent(10011, '%d', 2);	--埋點: 欧盟隐私条款链接2
	-- Log("arg1 = " .. arg1 .. ", arg2 = " .. arg2 .. ", arg3 = " .. arg3);
	if arg1 then
		local url = "http://www.mini1.cn/index.php/privacyPolicy";
		local appid = ClientMgr:getApiId();
		local pc = ClientMgr:isPC();
		if appid <300 and arg1 == "隐私协议" then
			Log("Link2:");
			url = "http://www.mini1.cn/index.php/privacyPolicy";
			-- statisticsGameEvent(10014, '%d', 1, '%d', pc);	--埋點: 国内-隐私条款链接
		elseif appid > 300 and arg1 == "Privacy Policy" then
			Log("Link4:");
			url = "http://en.mini1.cn/index.php/terms?id=2";
			-- statisticsGameEvent(10014, '%d', 2, '%d', pc);	--埋點: 国外-隐私条款链接
		end
		SdkManager:BrowserShowWebpage(url);
	end
end

----------------------------------GameUpdateFrame-------------------------------------
IsNotSetUpdateContent = true;

function GameUpdateFrameClose_OnClick()
	getglobal("GameUpdateFrame"):Hide();
end

function GameUpdateFrameUpdateGameBtn_OnClick()
	getglobal("GameUpdateFrame"):Hide();
	local text = getglobal("GameUpdateFrameUpdateGameBtnText");
	local name = text:GetText();
	if string.find(name, GetS(157)) then
		ClientMgr:startUpdate();
	elseif string.find(name, GetS(226)) then
		if getglobal("LoginScreenFrameProgress"):IsShown() then return end
		if getglobal("LoginScreenFrame"):IsShown() then
			EnterGame();
		end
	end
end

function GameUpdateFrame_OnLoad()
	--不再使用旧版本公告
	--this:RegisterEvent("GE_GAME_NOTICE");
end

function GameUpdateFrame_OnEvent()
	if arg1 == "GE_GAME_NOTICE" then

		local ge = GameEventQue:getCurEvent();
		local type             = ge.body.gameNotice.type;
		local versionCode      = ge.body.gameNotice.code;
		local notice_showcount = ge.body.gameNotice.showcount or 0;
		local notice_interval  = ge.body.gameNotice.interval  or 86400;
		
		
		local function show_GameUpdateFrame()
			getglobal("GameUpdateFrame"):Show();		
			local title = 0;
			local close = getglobal("GameUpdateFrameCloseBtn");
			local text = getglobal("GameUpdateFrameUpdateGameBtnText");
			close:Hide();
			if type == 1 then
				local version = ClientMgr:clientVersionToStr(versionCode)
				title = version..GetS(241);
				if ge.body.gameNotice.forceupdate == 0 then
					close:Show();
				end

				text:SetText(GetS(157));
			elseif type == 2 then
				close:Show();
				title = GetS(228);
				ClientMgr:setNoticeCode(versionCode);
				text:SetText(GetS(226));
			end
			getglobal("GameUpdateFrameTitle"):SetText(title);
		end

		Log( "noticetype="       .. type )
		Log( "versionCode="      .. versionCode )
		Log( "notice_showcount=" .. notice_showcount )
		Log( "notice_interval="  .. notice_interval )

		if  notice_showcount > 0 then
			--判断展示次数和间隔			
			if  ClientMgr.getGameDataPath then
				local showcount_ = ClientMgr:getGameDataPath( "GameData.Notice", "showcount" )
				local last_time_ = ClientMgr:getGameDataPath( "GameData.Notice", "last_time" )
				
				Log( "GameData showcount=" .. showcount_ )
				Log( "GameData last_time=" .. last_time_ )


				--版本号是否有变化
				local ver_old_ = ClientMgr:getNoticeCode()
				if  ver_old_ ~= versionCode then
					Log( "versioncode changed" )
					last_time_ = 0;
				end

				local now_ = os.time()   --不能取服务器，只能取自己的时间
				if  IsSameDay( now_, last_time_ ) then
					Log( "same day" )
				else
					Log( "not same day" )
					showcount_ = 0;  	--非同一天
				end

				if  showcount_ < notice_showcount then
					--还有显示次数
					--是否跨interval
					if  now_ - last_time_ >= notice_interval then
						showcount_ = showcount_ + 1
						ClientMgr:setGameDataPath( "GameData.Notice", "showcount", showcount_ );
						ClientMgr:setGameDataPath( "GameData.Notice", "last_time", now_ );
						show_GameUpdateFrame()
					else
						Log( "can not show again. notice_interval=" .. now_ - last_time_ .. " / " .. notice_interval )
					end
				else
					Log( "can not show again. showcount_=" .. showcount_ .. " / " .. notice_showcount )
				end
			end
		else
			show_GameUpdateFrame()  --旧版本
		end
		
	end
end

function GameUpdateFrame_OnShow()
	if ClientCurGame and ClientCurGame:isInGame() and not getglobal("GameUpdateFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end
end

function GameUpdateFrame_OnHide()
	if ClientCurGame and ClientCurGame:isInGame() and not getglobal("GameUpdateFrame"):IsRehide()  then
		ClientCurGame:setOperateUI(false);
	end
end

function GameUpdateFrame_OnUpdate()
	--[[if IsNotSetUpdateContent then
		getglobal("UpdateContentBox"):resetOffsetPos();
		getglobal("UpdateContentBoxContent"):clearHistory();
		getglobal("UpdateContentBoxContent"):Clear();
		local content = ClientMgr:getGameNoticeContent();
		getglobal("UpdateContentBoxContent"):SetText(content, 140, 103, 84);
		local lines = getglobal("UpdateContentBoxContent"):GetTextLines();
		if lines > 0 then
			IsNotSetUpdateContent = false;
			local lines = getglobal("UpdateContentBoxContent"):GetTextLines();
			if lines <= 14 then
				getglobal("UpdateContentBoxPlane"  ):SetSize(890, 561);
				getglobal("UpdateContentBoxContent"):SetSize(890, 561);
			else
				getglobal("UpdateContentBoxPlane"  ):SetSize(890, 561+(lines-14)*27);
				getglobal("UpdateContentBoxContent"):SetSize(890, 561+(lines-14)*27);
			end
		end
	end]]
end

function UpdateContentBoxContent_OnClick()
	if arg1 ~= "LeftButton" then
		SdkManager:BrowserShowWebpage(arg2);
	end
end
----------------------------------------AgreementFrame-------------------------------------------------
function AgreementFrameClose_OnClick()
	getglobal("UpdateContentBox"):setDealMsg(true);
	getglobal("AgreementFrame"):Hide();
end

function AgreementFrame_OnLoad()
end

function AgreementFrame_OnShow()
	if getglobal("GameSetFrame"):IsShown() then
		getglobal("GameSetFrame"):Hide();
	end
	getglobal("UpdateContentBox"):setDealMsg(false);
	if getglobal("ShareArchiveInfoFrame"):IsShown() then
		getglobal("AgreementBoxContent"):SetText(GetS(4076), 140, 103, 84);
	else
		getglobal("AgreementBoxContent"):SetText(GetS(3836), 140, 103, 84);
	end
	local lines = getglobal("AgreementBoxContent"):GetTextLines();
	getglobal("AgreementBoxPlane"):SetSize(890, 10+lines*27);
	getglobal("AgreementBoxContent"):SetSize(890, 10+lines*27);
end


function LoginScreenFrameLangBtn_OnClick()
	getglobal("SwitchLangFrame"):Show();
end


function LoginScreenFrameEnvBtn_OnClick()
	getglobal( "JumpEnvFrame" ):Show();
end


lang_now = 999;
lang_list = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15 };

function SwithLangFrame_OnShow()
	if  lang_now == 999 then
		--首次记录
		lang_now = get_game_lang();
	end

	getglobal( 'SwitchLangFrameLang' .. lang_now ):Checked();
	setLangChecked( lang_now );

	Log( "call SwithLangFrame_OnShow, lang_now=" .. lang_now );


	--"cn",  //简体 0   3495
	--"en",  //英语 1   3496
	--"tw",  //繁体 2   3497
	--"tha", //泰语 3      975
	--"esn", //西班牙 4    976
	--"ptb", //葡萄牙 5    977
	--"fra", //法语 6      978
	--"jpn", //日语 7      979
	--"ara", //阿拉伯 8    980
	--"kor", //韩语 9      981
	--"vie", //越南 10     982
	--"rus", //俄语 11     983
	--"tur", //土耳其 12   984
	--"ita", //意大利 13   985
	--"ger"  //德语 14 	   986
	--"ind"  //印尼语 15   987

	--排序
	local column_ = 0	
	local row_    = 0
	
	local show_cc = 0

	for i=0, 15 do	
		if  i==8 then
			--隐藏
			local btn_ = getglobal( 'SwitchLangFrameLang' .. i )
			if  btn_ then
				btn_:Hide()
			end
		else	
			row_    = math.floor(show_cc / 3)

			column_ = show_cc % 3
			show_cc = show_cc + 1
			
			local btn_ = getglobal( 'SwitchLangFrameLang' .. i )
			local txt_ = getglobal( 'SwitchLangFrameLang' .. i .. "Tips" )
			if  btn_ then
				btn_:SetPoint("left", "SwitchLangFrameBkg", "left",  30 + column_*300 , row_ * 100 - 200);
				if i < 3 then
					txt_:SetText( GetS(3495+i) )
				else
					txt_:SetText( GetS(975-3+i) )
				end
			end
		end
	end
	
	
end


function setLangChecked( op )
	for k,v in pairs(lang_list) do
		local btn = getglobal( 'SwitchLangFrameLang' .. v );
		if  v == op then
			Log( "v==" .. op )
			btn:Disable();
		else
			Log( "v!=" .. op )
			btn:Enable();
			btn:DisChecked();
		end
	end
end


--切换语言 lang_set
function SwithLangFrame_OnClick( op )
	Log( "call SwithLangFrame_OnClick=" .. op .. "/" .. lang_now );

	if  op == 999 then
		getglobal("SwitchLangFrame"):Hide();   --关闭
	else
		if  lang_now == op then
			--没有切换
		else
			getglobal("SwitchLangFrame"):Hide();
			MessageBox(5, GetS(3498) , function(btn)
				if  btn == 'left' then
					ClientMgr:setGameData( "lang", op);    --0=cn 1=en 2=tw
					ClientMgr:gameExit();
				end
			end);
		end

		--setLangChecked( op );
	end
end







function VersionNumberInfoFrameOkBtn_OnClick()
	getglobal("VersionNumberInfoFrame"):Hide();
end

-- LLDO:是否显示登陆界面的切换账号按钮.-------------------------------------------------------------------------
local m_IsShowLoginBtnOnLodingPage = false	--是否在启动页面显示登陆按钮

function func_show_login_btn(data_)
	Log("func_show_login_btn:");
	Log("data_:");
	var_dump(data_);

	if  data_.apiids and  type(data_.apiids) == 'string' then
		local finder_ = ',' .. ClientMgr:getApiId() .. ',';
		local ret     = string.find( ',' .. data_.apiids .. ',', finder_ );
		Log( "appids= " .. finder_ .. " | " ..  data_.apiids  .. " | " .. (ret or "nil" ) );
		if ret then
			--匹配
			LoginFrameIsShowLoginBtn(true);
		else
			LoginFrameIsShowLoginBtn(false);
			return false;
		end
	end
end

function LoginFrameIsShowLoginBtn(bShow)
	ClientMgr:testForLogcat("LoginFrameIsShowLoginBtn");
	--登陆按钮
	if bShow then
		getglobal("LoginScreenFrameSwitchUserBtn"):Show();
		m_IsShowLoginBtnOnLodingPage = true;

	else
		getglobal("LoginScreenFrameSwitchUserBtn"):Hide();
		m_IsShowLoginBtnOnLodingPage = false;
	end

	--"国际版"字样
	if true and isAbroadEvn() then
		--国际版字样不受,bShow,开关影响.
		getglobal("LoginScreenFrameAbroad"):Show();
	else
		getglobal("LoginScreenFrameAbroad"):Hide();
	end
end

--打开切换迷你号界面
function LoginScreenFrameSwitchUserBtn_OnClick()
	Log("LoginScreenFrameSwitchUserBtn_OnClick:");

	getglobal("AccountLoginFrame"):Show();

	--模拟点击"切换迷你号"按钮
	AccountFrameSwitchAcountBtn_OnClick();
end

--设置"切换迷你号页面".如果在启动页面打开, 则要使找回密码按钮和绑定按钮不可用.
--被调函数: AccountFrameSwitchAcountBtn_OnClick().
function LoginScreenFrameSetSwitchUserFrame()
	local mini = getglobal("AccountLoginFrameMini");
	local setPDBtn = getglobal("AccountLoginFrameActivateBtn");
	local setPDBtnNormal = getglobal("AccountLoginFrameActivateBtnNormal");
	local setPDBtnPushed = getglobal("AccountLoginFrameActivateBtnPushedBG");
	local bindBtn = getglobal("AccountSecuritySettingsBtn");
	local bindBtnNormal = getglobal("AccountSecuritySettingsBtnNormal");
	local bindBtnPushed = getglobal("AccountSecuritySettingsBtnPushedBG");

	if getglobal("LoginScreenFrame"):IsShown() and m_IsShowLoginBtnOnLodingPage then
		setPDBtn:Disable();
		bindBtn:Disable();
		setPDBtnNormal:SetGray(true);
		bindBtnNormal:SetGray(true);
		setPDBtnPushed:SetGray(true);
		bindBtnPushed:SetGray(true);
		mini:SetText("");
	else
		setPDBtn:Enable();
		bindBtn:Enable();
		setPDBtnNormal:SetGray(false);
		bindBtnNormal:SetGray(false);
		setPDBtnPushed:SetGray(false);
		bindBtnPushed:SetGray(false);
	end
end



-----------------------------------------------------------------------------其它------------------------------------

--欧盟隐私条款相关----------------------------------------------------begin---------------------------
function ShowOverseaPolisyFrame()
	Log("ShowOverseaPolisyFrame:");
	if isAbroadEvn() or 999 == ClientMgr:getApiId() then
		--local curVersion = ClientMgr:clientVersion();		--LLDO:20180721:去掉版本信息, 不用每次更新都提示
		local k = "PrivacyPolicy"; -- .. curVersion;
		local v = getkv(k);

		Log("k = " .. k);

		if v then
			--已经同意过条款
			Log("Have Agreed!");
		else
			--当前版本未曾同意
			Log("Have not Agree!");

			--因为ios不能退游戏，所以只有确认按钮
			if IsIosPlatform() then
				local okBtn = getglobal("OverseaPolisyFrameAgreeBtn");
				getglobal("OverseaPolisyFrameRefuseBtn"):Hide();
				okBtn:SetPoint("bottom", "OverseaPolisyFrameChenDi", "bottom", 0, -20);
			end

			getglobal("OverseaPolisyFrame"):Show();
			getglobal("OverseaPolisyFrameContentText"):SetText(GetS(9215), 98, 65, 48);
			statisticsGameEvent(10010, '%d', 1);	--埋點: 打开条款界面
		end
	end
end

function ShowOverseaPolisyFrameFont()
	Log("ShowOverseaPolisyFrameFont:");
	if isAbroadEvn() or 999 == ClientMgr:getApiId() then
		-- getglobal("GameSetFrameOtherAgreement2"):Show();
		-- getglobal("GameSetFrameOtherAgreement3"):Show();
		-- getglobal("GameSetFrameOtherAgreement2"):SetText(GetS(9225), 98, 65, 48);
		-- getglobal("GameSetFrameOtherAgreement3"):SetText(GetS(9226), 98, 65, 48);
	end
end

function OverseaPolisyFrameCloseBtn_OnClick()
	this:GetParentFrame():Hide();
end

function OverseaPolisyFrameContentText_OnClick()
	Log("OverseaPolisyFrameContentText_OnClick:");
	-- Log("arg1 = " .. arg1 .. ", arg2 = " .. arg2 .. ", arg3 = " .. arg3);
	
	if arg1 then
		local url = "http://en.mini1.cn/index.php/terms?id=2";
		if arg1 == "Terms of Use" then
			Log("Link1:");
			url = "http://en.mini1.cn/index.php/terms?id=1"
		elseif arg1 == "Privacy Policy" then
			Log("Link2:");
			url = "http://en.mini1.cn/index.php/terms?id=2"
		end

		http_openBrowserUrl(url);
	end
end

function OverseaPolisyFrameRefuseBtn_OnClick()
	Log("OverseaPolisyFrameRefuseBtn_OnClick:");
	--放弃二次确认
	if GuideLobby > 0 then
		statisticsGameEvent(901, '%s', "GiveUpAgreement","%d",GuideLobby,"save",true);
	end
	MessageBox(5, GetS(2035), function(btn)
		if btn == 'left' then 	--确认
			Log("left:");
			this:GetParentFrame():Hide();
			statisticsGameEvent(10010, '%d', 2);	--埋點: 左键拒绝
			if GuideLobby > 0 then
				statisticsGameEvent(901, '%s', "AgreeUserAgreement","%d",GuideLobby,"save",true);
				ClientMgr:sendStatistics(false, true);
			end
			setkv("no_privacy_policy",true);      -- 标记用户拒绝协议
			ClientMgr:gameExit();
		elseif btn == 'right' then  --取消
			if GuideLobby > 0 then
				statisticsGameEvent(901, '%s', "CancelAgreementButom","%d",GuideLobby,"save",true);
			end
		end
	end);
end

function OverseaPolisyFrameAgreeBtn_OnClick()
	Log("OverseaPolisyFrameAgreeBtn_OnClick:");
	--local curVersion = ClientMgr:clientVersion();
	local k = "PrivacyPolicy"; -- .. curVersion;		--LLDO:20180721:去掉版本信息, 不用每次更新都提示
	local v = true;	--同意则设为true

	Log("k = " .. k);
	setkv( k, v);
	this:GetParentFrame():Hide();
	ShowGameTips(GetS(9220), 3);
	statisticsGameEvent(10010, '%d', 3);	--埋點: 右键同意
	if GuideLobby > 0 then
		statisticsGameEvent(901, '%s', "NoUserAgreement","%d",GuideLobby,"save",true);
	end
end

--欧盟隐私条款相关----------------------------------------------------end--------------------------------

threadpool:work(function()
    local txt   = DefMgr:getStringDef(20504) or ""
    local brief = DefMgr:getStringDef(20503) or ""
    ns_start_notice.txt    = txt
    ns_start_notice.brief  = brief
    ns_start_notice._ready = true
end)


function InitMakFrame()
    local fontPOS = getglobal("MakFrameFontPOS")
    local fontY = getglobal("MakFrameFonty")
    
    if fontPOS and fontY then
        fontPOS:SetPoint("CENTER", "MakFrame", "CENTER", -100, 0)
        fontY:SetPoint("CENTER", fontPOS:GetName(), "CENTER", 0, 0)  -- 5像素间隔
    end
end

function UpdateMakFrameText()
    local fontPOS = getglobal("MakFrameFontPOS")
    local fontY = getglobal("MakFrameFonty")
    
    if not fontPOS or not fontY then
        return
    end
    
    if not CurMainPlayer or not MainPlayerAttrib then
        return
    end
    
    local x = CurMainPlayer:getBlockX()
    local y = CurMainPlayer:getBlockY()
    local z = CurMainPlayer:getBlockZ()
    
    local posText = "POS: " .. x .. "," .. y .. "," .. z
    fontPOS:SetText(posText)
    fontY:SetText("y坐标：" .. y)
    
    -- 根据文本长度计算偏移
    local textLength = string.len(posText)
    local offset = textLength * -32  -- 根据实际字体大小调整
    
    fontPOS:SetPoint("CENTER", "MakFrame", "CENTER", -100, 0)
    fontY:SetPoint("LEFT", "MakFrame", "CENTER", -100 + offset, 0)
end

-- ====== OnLoad ======
function MakFrame_OnLoad()
    InitMakFrame()
    UpdateMakFrameText()
end