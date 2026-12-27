local BeforePlayer = nil;
Not_Active_Value 	= 0;			--不活跃
Active_Value		= 300;			--活跃
Very_Active_Value 	= 600;			--很活跃，能切换帐号的活跃度最小值
RequestCoolDown = 0;				--绑定获取验证码冷却时间
LoginRequestCoolDown = 0;			--登录获取验证妈冷却时间
ResetRequestCoolDown = 0;			--重置密码获取验证妈冷却时间
ResetRequestCoolDown_Email = 0;		--邮箱重置密码获取冷却时间

OpenId = 0;							--手Q的openId

-- 0 bingding mobile, 1 bingding email. -1 bingding nothing.
BindingType = -1;

function AccountLoginFrameCloseBtn_OnClick()

	local content = getglobal("SecuritySettingContent");
	if content:IsShown() then
		content:Hide();
	end

	getglobal("AccountLoginFrame"):Hide();

end

--进入激活界面
function AccountLoginFrameActivateBtn_OnClick()
	if AccountManager:isBindAccount() then
		getglobal("ActiveTipsFrame"):Show();
	else
		if ClientMgr:getVersionParamInt("AccEncode", 1) ~= 1 then
			ShowGameTips(GetS(779), 3);
			return;
		end
		AccountLoginFrameCloseBtn_OnClick();
		SetAccountLoginFrame(1);
	end
end

function AccountLoginFrame_OnLoad()
	this:RegisterEvent("GIE_SETACCOUNT_RESULT");
	this:RegisterEvent("GE_SYNC_WORLD_LIST");
	if ClientMgr:getVersionParamInt("SecurityBinding", 1) ~= 1 then
		getglobal("AccountSecuritySettingsBtn"):Hide();
	end

	--LLTODO:切换4399账号按钮
	if ClientMgr:getApiId() == 2 then
		--getglobal("AccountLoginFrameLoginContentChTo4399"):Show();
	end

	if ClientMgr:getApiId() == 999 then
		getglobal("AccountLoginFrameLoginContentPasswordEdit"):setMaxChar(8);
		getglobal("ActivateAccountFramePasswordEdit"):setMaxChar(8);
		getglobal("ActivateAccountFrameRepeatPWEdit"):setMaxChar(8);
	else
		getglobal("ActivateAccountFrameRepeatPWEdit"):setMaxChar(16);
		getglobal("ActivateAccountFramePasswordEdit"):setMaxChar(16);
		getglobal("AccountLoginFrameLoginContentPasswordEdit"):setMaxChar(16);
	end

	if ClientMgr:getApiId() == 3 or ClientMgr:getApiId() == 34 then
		getglobal("AccountLoginFrameLoginContentPasswordTitle"):SetText(GetS(1085));
	else
		getglobal("AccountLoginFrameLoginContentPasswordTitle"):SetText(GetS(3073));
	end
end

function HideAccountRelevantFrame()
	local t = {
				"NewStoreFrame",
				"HomeChestFrame",
				"CreateWorldFrame",
				"AdvancedSetFrame",
				"ChooseModsFrame",
				"CreateWorldRuleFrame",
				"MiniWorksFrame",
				"MultiplayerLobbyFrame",
				"MyModsFrame",
				"MyModsEditorFrame",
				"RoomFrame",
				"CreateRoomFrame",
				"SingleEditorFrame",
				"PlayerCenterFrame",
			}
	for i=1, #(t) do
		local frame = getglobal(t[i]);
		if frame:IsShown() then
			frame:Hide();
		end
	end
end

function AccountLoginFrame_OnEvent()
	if arg1 == "GIE_SETACCOUNT_RESULT" then
		Log("AccountLoginFrame_OnEvent GIE_SETACCOUNT_RESULT");
		if getglobal("LoadLoopFrame"):IsShown() then
			getglobal("LoadLoopFrame"):Hide();
		end
		local ge 	= GameEventQue:getCurEvent();
		local result 	= ge.body.setAccount.result;
		local text = "";
		Log("  result = "..result);
		if result == 0 then			--切换账号成功
			text = GetS(3114);
			local curPlayer = GetPlayer2Model();
			local body = getglobal("LobbyFrameRoleView"):getActorbody();
			if body then
				getglobal("LobbyFrameRoleView"):stopEffect(1038, 0);
				body:detachUIModelView(getglobal("LobbyFrameRoleView"));
				body:detachUIModelView(getglobal("PlayerCenterFrameModelView"));
			end
			--[[
			if BeforePlayer ~= nil and BeforePlayer ~= curPlayer then
				getglobal("LobbyFrameRoleView"):stopEffect(1038, 0);
				BeforePlayer:detachUIModelView(getglobal("LobbyFrameRoleView"));
				BeforePlayer:detachUIModelView(getglobal("PlayerCenterFrameModelView"));
			end
			]]
				
			--lobbyframe
			if getglobal("LobbyFrame"):IsShown() then
				SetDefaultArchiveBtn();
				UpdateArchive();					
				SetLobbyFrameHeadInfo();
				SetLobbyFrameModelView();
			else
				HideAccountRelevantFrame();
				--minilobbyframe
				getglobal("MiniLobbyFrame"):Show();
			end

			if getglobal("AccountLoginFrame"):IsShown() then
				getglobal("AccountLoginFrame"):Hide();
			end
			
			if getglobal("PhoneValidateFrame"):IsShown() then
				getglobal("PhoneValidateFrame"):Hide();
			end
			
			local uin = AccountManager:getUin();
			local nickName = AccountManager:getNickName();
			if uin > 1 then
				ClientMgr:setAccount(uin, nickName);

				if ClientMgr:getApiId() == 15 then	--360
					local coinNum = AccountManager:getAccountData():getMiniCoin();
					ClientMgr:setSdkRoleInfo(nickName, "enterServer", uin, coinNum);
				end
			end

			AccountBtnUpdate();
			--4399
			if ClientMgr:getApiId() == 2 then
				ClientMgr:sdkLogout();
				ClearTPInfo();
				Update4399LoginBtn();
			end
			MapServiceOnSwitchAccount();
			MailServiceOnSwitchAccount();
			FriendServiceRefreshOnSwitchAccount();
			CSMgr:onSwitchAccountSucceed(uin);
			AttentionConnoisseruOnSwitchAccount();
			if IsShouQChannel(ClientMgr:getApiId()) then
				BindOpenId(OpenId);
			end

			--植物等级设为默认
			CurPlaneLv = 0;

			--重新获得key
			reset_login_sign();
			
			--刷新福利
			ns_ma.clear_data();
			WWW_file_MarketActivityFrame();

			--LLDO:点赞记录清空
			if  ns_data then
				ns_data.self_profile          = nil;
				ns_data.player_map_prefs      = nil;
				ns_data.prize_comment_history = nil;
			end

			--刷自己的profile
			WWW_get_self_profile();

			--重置avatar数据
			ResetAvatarData()
			
			--防沉迷
			--CheckFcmAccountAudit();
		--网络错误由c++ addCSError处理
		elseif result < 0 then
			text = GetS(282);
		elseif result == 1 then
			text = GetS(3115);
		elseif result == 2 then	--45249726
			text = GetS(3108);
		elseif result == 3 then
			text = GetS(3109);
		elseif result == 4 then
			text = GetS(3113);
		elseif result == 5 then
			text = GetS(3116);
		elseif result == 6 then		--活跃度不足
			local phoneNum = ge.body.setAccount.phonenum;
			if phoneNum == nil or phoneNum == "" then
				text = GetS(356);
			else			--需要手机验证登录
				local uin = getglobal("AccountLoginFrameLoginContentMiniEdit"):GetText();				
				uin = getLongUin(uin);  --海外加10亿				
				local password = getglobal("AccountLoginFrameLoginContentPasswordEdit"):GetText();
				ShowPhoneValidateFrame(1, phoneNum, uin, password);
				getglobal("AccountLoginFrame"):Hide();
				return;
			end
		elseif result == 7 then
			text = GetS(357);
		elseif result == 8 then
			text = GetS(3570);
		elseif result == 99 then	--登录现在的号
			AccountBtnUpdate();
			--防沉迷
			--CheckFcmAccountAudit();
		elseif result == 999 then 	--注册成功
			local uin = AccountManager:getUin();
			local nickName = AccountManager:getNickName();
			if uin > 1 then
				ClientMgr:setAccount(uin, nickName);

				if ClientMgr:getApiId() == 15 then	--360
					local coinNum = AccountManager:getAccountData():getMiniCoin();
					ClientMgr:setSdkRoleInfo(nickName, "createRole", uin, coinNum);
				end
			end

			if FriendServiceRefreshOnLogin then
				FriendServiceRefreshOnLogin();
			end
		else
			text = GetS(282);
		end

		if result ~= 99  and result ~= 999 then	
			ShowGameTips(text, 3);
		end
	elseif arg1 == "GE_SYNC_WORLD_LIST" then
		--local ge = GameEventQue:getCurEvent();
		--local uin = ge.body.syncworldlist.uin;
		--ReqSyncWorldListFromServer(uin);
	end
end

function AccountLoginFrame_OnShow()
	getglobal("AccountLoginFrameMini"):SetText(GetMyUin());

	local activateBtn = getglobal("AccountLoginFrameActivateBtn");
	local normal = getglobal("AccountLoginFrameActivateBtnNormal");
	local activateBtnText = getglobal("AccountLoginFrameActivateBtnText");
	if AccountManager:isBindAccount() then
		--LLTODO:隐藏
		activateBtn:Hide();

		--[[
		local active = AccountManager:getActive();
		local level = 1;
		if active >= 800 then
			level = 9;
		elseif active >= 700 then
			level = 8;
		elseif active >= 600 then
			level = 7;
		elseif active >= 500 then
			level = 6;
		elseif active >= 400 then
			level = 5;
		elseif active >= 300 then
			level = 4;
		elseif active >= 200 then
			level = 3;
		elseif active >= 100 then
			level = 2;
		else
			level = 1;
		end
		activateBtnText:SetText(GetS(350)..level);	
		--]]
	else
		if ClientMgr:getApiId() == 3 or ClientMgr:getApiId() == 34 then
			activateBtnText:SetText(GetS(1080));
		else
			activateBtnText:SetText(GetS(3071));
		end
	end

	getglobal("AccountLoginFrameLoginContent"):Hide();
	SetArchiveDealMsg(false);


	--LLDO:启动页面打开特殊处理
	LoginScreenFrameSetSwitchUserFrame();

	--LLDO:保护模式Facebook按钮置灰
	ProtectModeFBBtnSetGray();
end

function AccountLoginFrame_OnHide()	
	local content = getglobal("AccountLoginFrameLoginContent");
	local miniEdit = getglobal(content:GetName().."MiniEdit");
	local passwordEdit = getglobal(content:GetName().."PasswordEdit");
	local MiniOrEmailEdit = getglobal("AccountLoginFrameLoginContentMiniOrEmailEdit");
	miniEdit:Clear();
	passwordEdit:Clear();
	content:Hide();
	MiniOrEmailEdit:Clear();

	SetArchiveDealMsg(true);
end

function AccountLoginFrameMiniEdit_OnEnterPressed()
	SetCurEditBox("AccountLoginFrameLoginContentPasswordEdit");
end

function AccountLoginFrameMiniEdit_OnTabPressed()
	SetCurEditBox("AccountLoginFrameLoginContentPasswordEdit");
end

function AccountLoginFramePasswordEdit_OnEnterPressed()
	AccountLoginFrameLoginBtn_OnClick();
end

--重设密码
function AccountLoginFrameResetPW_OnClick()
	getglobal("AccountLoginFrame"):Hide();
	ShowPhoneValidateFrame(2);
end

--luoshun 邮箱找回密码
function AccountLoginFrameEmailResetPW_OnClick()
	getglobal("AccountLoginFrame"):Hide();
	ShowEmailValidateFrame(3);
end

--LLTODO:切换4399账号
function AccountLoginFrameChTo4399_OnClick()
	--打开4399账号验证面板
	--[[
	getglobal("Check4399AccountFrame"):Show();
	getglobal("AccountLoginFrame"):Hide();
	]]

	--绑定了, 切换4399账号
	TP4399LoginType = 3;
	ClientMgr:sdkSwitch();
	getglobal("AccountLoginFrame"):Hide();

	--LLTEST：模拟调用
	--LoginResult4399(1, 1234567, 0, "test");
end

function AccountLoginFramePasswordEdit_OnTabPressed()
	SetCurEditBox("AccountLoginFrameLoginContentMiniEdit");
end

--登录二级确定
function AccountLoginFrameLoginBtn_OnClick()
	DestructFacebookAccountInfo();

	local content = getglobal("AccountLoginFrameLoginContent");
	local passwordEdit = getglobal(content:GetName().."PasswordEdit");

	local password = passwordEdit:GetText();
	if ClientMgr:getApiId() < 300 then
		local miniEdit = getglobal(content:GetName().."MiniEdit");
		local mini = miniEdit:GetText();

		if mini == "" then
			ShowGameTips(GetS(3104), 3);
			return;
		end

		if password == "" then
			ShowGameTips(GetS(3105), 3);
			return;
		end
	else
		local miniOrEmailEdit = getglobal(content:GetName().."MiniOrEmailEdit");
		local miniOrEmail = miniOrEmailEdit:GetText();

		if not (CheckMinihaoValid(miniOrEmail) or CheckEmailValid(miniOrEmail)) then
			ShowGameTips(GetS(6561), 3);
			return;
		end

		if password == "" then
			ShowGameTips(GetS(3105), 3);
			return;
		end
	end


	MessageBox(7, GetS(218));
	getglobal("MessageBoxFrame"):SetClientString( "切换帐号二级确定" );
end

--登录
function LoginAccount()
	local content = getglobal("AccountLoginFrameLoginContent");
	local passwordEdit = getglobal(content:GetName().."PasswordEdit");
	local password = passwordEdit:GetText();

	if ClientMgr:getApiId() < 300 then
		local miniEdit = getglobal(content:GetName().."MiniEdit");
		local mini = miniEdit:GetText();
		RequestLoginAccount(mini, password, "");
	else
		local miniOrEmailEdit = getglobal(content:GetName().."MiniOrEmailEdit");
		local miniOrEmail = miniOrEmailEdit:GetText();
		RequestLoginAccount(miniOrEmail, password, "");
	end
end

function RequestLoginAccount(mini, password, code)
	Log("RequestLoginAccount:");
	BeforePlayer = GetPlayer2Model();
	getglobal("LoadLoopFrame"):Show();
	
	if CheckMinihaoValid(mini) then
		mini = getLongUin(mini);
	end
    local result, errorcode = AccountManager:setAccountPasswd(mini, password, code)

    Log("RequestLoginAccount:1111");
    if errorcode then
    	Log("RequestLoginAccount: errorcode = " .. errorcode);
	end

    if not result then
    	Log("RequestLoginAccount:result = false");
        getglobal("LoadLoopFrame"):Hide();
        if errorcode and errorcode == ErrorCode.ACCOUNT_PASSWD_NOT_OK then if ShowSwitchEnvAndMailFrame then ShowSwitchEnvAndMailFrame(1); end end 
        if errorcode and errorcode == ErrorCode.ACCOUNT_UIN_NOT_EXIST then if ShowSwitchEnvAndMailFrame then ShowSwitchEnvAndMailFrame(2); end end 
    end 
    
    --[[
	if not AccountManager:setAccountPasswd(mini, password, code) then
		getglobal("LoadLoopFrame"):Hide();

		--LLDO:尝试切换服务器
		--Log("RequestLoginAccount: code = " .. code);
        --ShowSwitchEnvAndMailFrame(2);
        --功能挪到:setAccountPasswd()函数中.
	end]]
end
----------------------------------ActivateAccountFrame----------------------------
--保存密码到本地文件
local m_AccountPassword = 0;
function SavePassword2File()
	Log("SavePassword2File: m_AccountPassword = " .. m_AccountPassword);
	local uin = GetMyUin();
	local nickName = AccountManager:getNickName();

	if ClientMgr:isPC() then
		Log("111");
		local prefix = ClientMgr:GetPCDesktopDir();

		if prefix then
			local fileName = "MiniPassword" --uin .. "_Password";
			local title = nickName .. GetS(9167);
			local path = prefix .. "/"  .. fileName .. ".txt";
			local content = title .. "\n" .. GetS(4484) .. ": " .. uin .. "\n" .. GetS(3073) .. ": " .. m_AccountPassword;

			Log("path = " .. path .. ", content = " .. content);

			local ff = io.open(path, 'w+')
		    if ff then 
		    	Log("OK");
		        ff:write(content);
		        ff:close();

	        	--提示保存成功
				MessageBox(4, GetS(9165));
		    end
		end

	    getglobal("ActivateAccountFrame"):Hide();
	else
		Log("222");
		if not IsIosPlatform() then
			--Android平台
			Log("333");
			SetSnapshottypeValue(100);
			SnapshotForShare:requestSaveSnapshot();
		end
	end
end

local ActivateAccountType = 1;	--1设置密码 2重设密码
local ActivateAccountCode = ""; --重设密码所需的验证码
function ActivateAccountFrameCloseBtn_OnClick()
	--LLTODO:官网PC, 没有设置密码不能关闭设置密码窗口
	if ClientMgr:getApiId() == 110 and not AccountManager:isBindAccount() then
		--设置密码按钮设为不可用
		getglobal("ActivateAccountFrameActivateBtn"):Disable();
		getglobal("ActivateAccountFrameActivateBtnNormal"):SetGray(true);
		return;
	end

	getglobal("ActivateAccountFrame"):Hide();
end

--激活
function ActivateAccountFrameActivateBtn_OnClick()

	local netState = ClientMgr:getNetworkState();
	if netState ==  0 then
		ShowGameTips(GetS(161), 3);
		return; 
	end

	local edit = getglobal("ActivateAccountFramePasswordEdit"); 
	local password = edit:GetText();
	m_AccountPassword = password;

	local uin = tonumber( getglobal("ActivateAccountFrameMini"):GetText() );
	
	if ActivateAccountType == 1 then
		ActivateAccountCode = "";
	end  

	uin = getLongUin(uin);
	local result;
	if ActivateAccountType == 3 then
		result = AccountManager:reset_passwd_by_email(uin, password, ActivateAccountCode);
	else
		result = AccountManager:bindAccount(uin, password, ActivateAccountCode);
	end

	local text = ""
	if result == -1 then
		return;
	elseif result == 0 then
		text = GetS(3103);	
		--getglobal("ActivateAccountFrame"):Hide();
		--[[
		local accountBtnName = getglobal("LobbyFrameAccountBtnName");
		if AccountManager:isBindAccount() then
			accountBtnName:SetText(DefMgr:getStringDef(3131));
		else
			accountBtnName:SetText(DefMgr:getStringDef(3077));
		end
		]]
	elseif result == 1 then
		text = GetS(3107);
	elseif result == 2 then
		text = GetS(3108);
	elseif result == 3 then
		text = GetS(3109);
	elseif result == 4 then
		text = GetS(3110);
	elseif result == 5 then
		text = GetS(3111);
	elseif result == 6 then
		text = GetS(3112);
	elseif result == 7 then
		text = GetS(3113);
	else
		--LLTODO:官网PC,110
		if ClientMgr:getApiId() == 110 and AccountManager:isBindAccount() then
			text = GetS(3103);	
			getglobal("ActivateAccountFrame"):Hide();
		end
	end
	ShowGameTips(text, 3);

	--{{弹窗, 是否保存密码到本地
	if 0 == result then
		if ClientMgr:isPC() then
			Log("111");
			MessageBox(24, GetS(9163));
			getglobal("MessageBoxFrame"):SetClientString( "保存密码到本地" );
		else
			Log("222");
			if not IsIosPlatform() then
				--Android平台
				Log("333");
				MessageBox(24, GetS(9164));
				getglobal("MessageBoxFrame"):SetClientString( "保存密码到本地" );
			end
		end
	end
	--}}
end

function ActivateAccountFramePasswordEdit_OnFocusLost()
	local edit1 = getglobal("ActivateAccountFramePasswordEdit");
	local edit2 = getglobal("ActivateAccountFrameRepeatPWEdit");
	local password1 = edit1:GetText();
	local password2 = edit2:GetText();
	if password1 ~= nil then
		edit2:Show();
	else
		edit2:Hide();
	end
	CheckActivatePassWord(password1, password2);
end

function ActivateAccountFrameRepeatPWEdit_OnFocusLost()
	local edit1 = getglobal("ActivateAccountFramePasswordEdit");
	local edit2 = getglobal("ActivateAccountFrameRepeatPWEdit");	

	local password1 = edit1:GetText();
	local password2 = edit2:GetText();
	CheckActivatePassWord(password1, password2);
end

function ActivateAccountFramePasswordEdit_OnEnterPressed()
	SetCurEditBox("ActivateAccountFrameRepeatPWEdit");
end

function ActivateAccountFramePasswordEdit_OnTabPressed()
	SetCurEditBox("ActivateAccountFrameRepeatPWEdit");
end

function ActivateAccountFrameRepeatPWEdit_OnEnterPressed()
	local edit1 = getglobal("ActivateAccountFramePasswordEdit");
	local edit2 = getglobal("ActivateAccountFrameRepeatPWEdit");	

	local password1 = edit1:GetText();
	local password2 = edit2:GetText();
	if password1 == password2 then
		ActivateAccountFrameActivateBtn_OnClick();
	else
		SetCurEditBox("ActivateAccountFrameRepeatPWEdit");
	end
end

function ActivateAccountFrameRepeatPWEdit_OnTabPressed()
	SetCurEditBox("ActivateAccountFramePasswordEdit");
end

function ActivateAccountFrameRepeatPWEdit_OnFinishChar()
	local edit1 = getglobal("ActivateAccountFramePasswordEdit");
	local edit2 = getglobal("ActivateAccountFrameRepeatPWEdit");	

	local password1 = edit1:GetText();
	local password2 = edit2:GetText();
	CheckActivatePassWord(password1, password2);
end

function CheckActivatePassWord(password1, password2)
	local tips = getglobal("ActivateAccountFrameTips2");
	if password1 == password2 then
		tips:Hide();
		getglobal("ActivateAccountFrameActivateBtn"):Enable();
		getglobal("ActivateAccountFrameActivateBtnNormal"):SetGray(false);
	else
		getglobal("ActivateAccountFrameActivateBtn"):Disable();
		getglobal("ActivateAccountFrameActivateBtnNormal"):SetGray(true);
		if password2 ~= "" then
			tips:Show();
		else
			tips:Hide();
		end
	end
end

function ActivateAccountFrame_OnLoad()
	local apiId = ClientMgr:getApiId();
	if apiId == 3 or apiId == 34 then
		getglobal("ActivateAccountFrameTitle"):SetText(GetS(1080));
		getglobal("ActivateAccountFramePasswordTitle"):SetText(GetS(1081));
		getglobal("ActivateAccountFrameRepeatPWTitle"):SetText(GetS(1082));
		getglobal("ActivateAccountFrameTips1"):SetText(GetS(1083));
		getglobal("ActivateAccountFrameActivateBtnText"):SetText(GetS(1080));
		getglobal("ActivateAccountFrameTips2"):SetText(GetS(1086));
	else
		getglobal("ActivateAccountFrameTitle"):SetText(GetS(3071));
		getglobal("ActivateAccountFramePasswordTitle"):SetText(GetS(3075));
		getglobal("ActivateAccountFrameRepeatPWTitle"):SetText(GetS(3076));
		getglobal("ActivateAccountFrameTips1"):SetText(GetS(3101));
		getglobal("ActivateAccountFrameActivateBtnText"):SetText(GetS(3071));
		getglobal("ActivateAccountFrameTips2"):SetText(GetS(3102));
	end
end

function ActivateAccountFrame_OnEvent()

end

function SetAccountLoginFrame(type, uin, code)
	ActivateAccountType = type;

	local rich = getglobal("ActivateAccountFrameTips");
	local text = GetS(3078);
	local apiId = ClientMgr:getApiId();
	if apiId == 3 or apiId == 34 or apiId == 7 then
		text = GetS(1084);
	end
	rich:SetText(text, 114, 98, 71);
	rich:SetFontType(0);
	
	local miniFont = getglobal("ActivateAccountFrameMini");
	if ActivateAccountType == 1 then
		miniFont:SetText(GetMyUin());
	elseif ActivateAccountType == 2 then
		miniFont:SetText(uin)
		ActivateAccountCode = code;
	elseif ActivateAccountType == 3 then
		miniFont:SetText(uin);
		ActivateAccountCode = code;
	end

	getglobal("ActivateAccountFrameActivateBtn"):Disable();
	getglobal("ActivateAccountFrameActivateBtnNormal"):SetGray(true);
	getglobal("ActivateAccountFrameRepeatPWEdit"):Hide();
	getglobal("ActivateAccountFrameTips2"):Hide();
	getglobal("MiniCoinBox"):setDealMsg(false);

	SetArchiveDealMsg(false);
	
	if ClientMgr:isPC() then
		SetCurEditBox("ActivateAccountFramePasswordEdit");
	end

	getglobal("ActivateAccountFrame"):Show();
end

function ActivateAccountFrame_OnShow()
	
end

function ActivateAccountFrame_OnHide()
	local edit1 = getglobal("ActivateAccountFramePasswordEdit");
	local edit2 = getglobal("ActivateAccountFrameRepeatPWEdit");

	edit1:Clear();
	edit2:Clear();
	getglobal("MiniCoinBox"):setDealMsg(true);

	SetArchiveDealMsg(true);
end

--------------------------------------------------------ActiveTipsFrame--------------------------------------------
function ActiveTipsFrame_OnShow()
	local active = AccountManager:getActive();
	local text = "";
	if active >= 800 then
		text = GetS(349);
	elseif active >= 700 then
		text = GetS(348);
	elseif active >= 600 then
		text = GetS(347);
	elseif active >= 500 then
		text = GetS(346);
	elseif active >= 400 then
		text = GetS(345);
	elseif active >= 300 then
		text = GetS(344);
	elseif active >= 200 then
		text = GetS(343);
	elseif active >= 100 then
		text = GetS(342);
	else
		text = GetS(341);
	end
	getglobal("ActiveTipsFrameTips"):SetText(text, 255, 255, 255);
end

function ActiveTipsFrame_Onclick()
	getglobal("ActiveTipsFrame"):Hide();
end

--点击切换迷你号按钮
function AccountFrameSwitchAcountBtn_OnClick()
	local netState = ClientMgr:getNetworkState();
	if netState ==  0 then
		ShowGameTips(GetS(161), 3);
		do return end 
	end

	if ClientMgr:getVersionParamInt("AccSwitch", 1) ~= 1 then
		ShowGameTips(GetS(778), 3);
		return;
	end

	local content = getglobal("AccountLoginFrameLoginContent");
	if not content:IsShown() then
		content:Show();
		SetCurEditBox("AccountLoginFrameLoginContentMiniEdit");
	end

	-- luoshun:开关：邮箱找回
	local emailResetPW = getglobal("AccountLoginFrameLoginContentEmailResetPW");
	if check_apiid_ver_conditions( ns_version.email_find_back, true) then
		if not emailResetPW:IsShown() then
			emailResetPW:Show();
		end
	else
		if emailResetPW:IsShown() then
			emailResetPW:Hide();
		end
	end

	-- luoshun:邮箱达到登录账号的效果
	local loginTitle = getglobal("AccountLoginFrameLoginContentTitle");
	local loginMiniEdit = getglobal("AccountLoginFrameLoginContentMiniEdit");
	local loginMiniOrEmailEdit = getglobal("AccountLoginFrameLoginContentMiniOrEmailEdit");
	if ClientMgr:getApiId() > 300 then
		loginTitle:SetText(GetS(6560));
		loginMiniEdit:Hide();
		loginMiniOrEmailEdit:Show();
	else
		loginTitle:SetText(GetS(3070));
		loginMiniEdit:Show();
		loginMiniOrEmailEdit:Hide();
	end

	-- luoshun 开关：facebook登陆
	local FaceBookLoginBtn = getglobal("AccountLoginFrameFaceBookLoginBtn");
	if check_apiid_ver_conditions(ns_version.facebook_bind_btn, false) then
		if not FaceBookLoginBtn:IsShown() then
			FaceBookLoginBtn:Show();
		end
	else
		if FaceBookLoginBtn:IsShown() then
			FaceBookLoginBtn:Hide();
		end
	end

	--LLTODO:海外版本隐藏找回密码按钮
	if isAbroadEvn() then
		local ResetPWBtn = getglobal("AccountLoginFrameLoginContentResetPW");
		if ResetPWBtn:IsShown() then
			ResetPWBtn:Hide();
		end
	end

	if ClientMgr:getVersionParamInt("MobileBinding", 1) ~= 1 then
		getglobal("AccountLoginFrameLoginContentResetPW"):Hide();
	end

	local content = getglobal("SecuritySettingContent");
	if content:IsShown() then
		content:Hide();
	end
	if getkv("DropDown_OnClick") then
		DropDown_Hide();--隐藏切换账号面板
	end
end

--点击安全设置按钮
function  AccountSecuritySettingsBtn_OnClick()

	local netState = ClientMgr:getNetworkState();
	if netState ==  0 then
	--	ShowGameTips(DefMgr:getStringDef(161), 3);
		do return end 
	end

	local content = getglobal("SecuritySettingContent");
	if not content:IsShown() then
		content:Show();
	end

	local content = getglobal("AccountLoginFrameLoginContent");
	if content:IsShown() then
		content:Hide();
	end

	local result = nil;
	local result2 = nil;
	local result3 = nil;
	if AccountManager.hasBindedPhone then
		result = AccountManager:hasBindedPhone();
	else
		result = -2;
	end
	if AccountManager.hasBindedEmail then
		result2 = AccountManager:hasBindedEmail();
	else
		result2 = -2;
	end
	if AccountManager.hasBindedFacebook then
		result3 = AccountManager:hasBindedFacebook();
	else
		result3 = -2;
	end
	--local mobileText =  getglobal("SecuritySettingContentBindedMobile");
	local mobileText =  getglobal("SecuritySettingContentBindedMobile");
	local emailText =  getglobal("SecuritySettingContentBindedEmail");
	local faceBookText = getglobal("SecuritySettingContentBindedFaceBook");

	local bindedMobileIcon = getglobal("SecuritySettingContentBindedMobileIcon");
	local bindedEmailIcon = getglobal("SecuritySettingContentBindedEmailIcon");
	local bindedFaceBookIcon = getglobal("SecuritySettingContentBindedFaceBookIcon");

	local bindMobileButton = getglobal("SecuritySettingContentBindingMobileBtn");
	local bindEmailButton = getglobal("SecuritySettingContentBindingEmailBtn");
	local bindFaceBookButton = getglobal("SecuritySettingContentBindingFaceBookBtn");


	if result == -1 then
		--无法获取到信息
		mobileText:SetText(GetS(3433));
		bindedMobileIcon:Hide();
		bindMobileButton:Hide();
	elseif result == 0 then
		--未绑定手机
		mobileText:SetText(GetS(3434));
		bindedMobileIcon:Hide();

		--LLTODO:海外版, 隐藏掉绑定手机一栏
		if isAbroadEvn() then
			HideBindingPhone();
		end
	elseif result == 1 then
		--已绑定
		mobileText:SetText(AccountManager:getBindedPhoneWithEncryption());
		bindedMobileIcon:Show();
		bindMobileButton:Hide();
	end

	if result2 == -1 then
		--无法获取到信息
		emailText:SetText(GetS(3433));
		bindedEmailIcon:Hide();
		bindEmailButton:Hide();
	elseif result2 == 0 then
		--未绑定
		emailText:SetText(GetS(3434));
		bindedEmailIcon:Hide();
		bindEmailButton:Show();
	elseif result2 == 1 then
		--已绑定
		emailText:SetText(AccountManager:getBindedEmailWithEncryption());
		bindedEmailIcon:Show();
		bindEmailButton:Hide();
	end

	Log("hasBindedFacebook result3 : "..result3);
	if check_apiid_ver_conditions(ns_version.facebook_bind_btn, false) then
		if result3 == -1 then
			--无法获取到信息
			faceBookText:SetText(GetS(3433));
			bindedFaceBookIcon:Hide();
			bindFaceBookButton:Hide();
		elseif result3 == 0 then
			--未绑定
			faceBookText:SetText(GetS(3434));
			bindedFaceBookIcon:Hide();
			bindFaceBookButton:Show();
		elseif result3 == 1 then
			--已绑定
			local userId, nickName = AccountManager:getBindedFaceBookWithEncryption()
			if userId ~= nil and nickName ~= nil then
				faceBookText:SetText(nickName);
				bindedFaceBookIcon:Show();
				bindFaceBookButton:Hide();
			else
				Log.d("getBindedFaceBookWithEncryption return nil");
			end
		elseif result3 == -2 then
			--此功能暂未开放 （AccountManager.hasBindedFacebook 此接口不存在）
			faceBookText:SetText(GetS(3479));
			bindedFaceBookIcon:Hide();
			bindFaceBookButton:Hide();
		end
	else
		HideBindingFaceBookBtn();
	end

	if ClientMgr:getVersionParamInt("MobileBinding", 1) ~= 1 then
		HideBindingPhone()
	end
end

--隐藏绑定手机一栏(海外版不绑定手机)
function HideBindingPhone()
	local mobileNoTitle =  getglobal("SecuritySettingContentMobileNoTitle");
	local mobileNoBkg =  getglobal("SecuritySettingContentMobileNoBkg");
	local mobileText =  getglobal("SecuritySettingContentBindedMobile");
	local bindMobileButton = getglobal("SecuritySettingContentBindingMobileBtn");

	mobileNoTitle:Hide();
	mobileNoBkg:Hide();
	mobileText:Hide();
	bindMobileButton:Hide();

	--绑定邮箱的位置上移.移标题就够了，后面位置是相对于标题的
	local emailTitle =  getglobal("SecuritySettingContentEmailTitle");
	emailTitle:SetPoint("topright", "SecuritySettingContent", "topleft", 190, 0);
end


--------------------------------------------luoshun EmailValidateFrame---------------------------------
local ValidateResetUin_Email = 0;

function ShowEmailValidateFrame(type)
	ValidateType = type;
	local emailFont = getglobal("EmailValidateFrameEmail");
	local emailEdit = getglobal("EmailValidateFrameEmailEdit");
	emailEdit:Clear();
	getglobal("EmailValidateFrameVCEdit"):Clear();
	if type == 3 then
		ValidateResetUin_Email = 0;
		getglobal("EmailValidateFrameEmail"):Hide();
		getglobal("EmailValidateFrameEmailEdit"):Show();
		getglobal("EmailValidateFrameOkBtnText"):SetText(GetS(381));
	end

	if not getglobal("EmailValidateFrame"):IsShown() then
		getglobal("EmailValidateFrame"):Show();
	end
end

function EmailValidateFrame_OnShow()
	local text = getglobal("EmailValidateFrameRequestVCBtnText");
	if(ValidateType == 3 and ResetRequestCoolDown_Email <= 0) then
		text:SetText(GetS(3430));
		getglobal("EmailValidateFrameRequestVCBtn"):Enable();
		getglobal("EmailValidateFrameRequestVCBtnNormal"):SetGray(false);
	else
		getglobal("EmailValidateFrameRequestVCBtn"):Disable();
		getglobal("EmailValidateFrameRequestVCBtnNormal"):SetGray(true);
	end
end

function EmailValidateFrameCloseBtn_OnClick()
	getglobal("EmailValidateFrame"):Hide();
end

function EmailValidateFrameRequestVCBtn_OnClick()
	local email = getglobal("EmailValidateFrameEmailEdit"):GetText();
	if CheckEmailValid(email) then
		local result;
		result, ValidateResetUin_Email = AccountManager:send_email_verify_code(email)
		print("luoshun EmailValidateFrameRequestVCBtn_OnClick result=", result);
		if result == ErrorCode.OK then
			getglobal("EmailValidateFrameRequestVCBtn"):Disable();
			getglobal("EmailValidateFrameRequestVCBtnNormal"):SetGray(true);
			ShowGameTips(GetS(3431), 3);
			ResetRequestCoolDown_Email = 60;
			CoolTimeUpdate(ResetRequestCoolDown_Email, 3);
		else
		-- elseif result == ErrorCode.PRECHECK_EMAIL_NOT_BOUND then
			ShowGameTips(GetS(t_ErrorCodeToString[result]), 3);
		-- elseif result == ErrorCode.PRECHECK_EMAIL_HAS_ALREADY_BEAN_BOUND then
		-- 	ShowGameTips(GetS(t_ErrorCodeToString[retult]), 3);
		-- elseif result == ErrorCode.PRECHECK_EMAIL_VERIFY_CODE_TIMEOUT then
		-- 	ShowGameTips(GetS(t_ErrorCodeToString[retult]), 3);
		-- elseif result == ErrorCode.PRECHECK_EMAIL_VERIFY_CODE_MISMATCH then
		-- 	ShowGameTips(GetS(t_ErrorCodeToString[retult]), 3);
		-- else
		-- 	ShowGameTips(GetS(3433), 3);
		end
	else
		ShowGameTips(GetS(6087), 3);
	end

end

function EmailValidateFrameOkBtn_OnClick()
	local code = getglobal("EmailValidateFrameVCEdit"):GetText();
	if ValidateType == 3 then 			--修改迷你密码邮箱验证
		if CheckVCValid(code) then
			local email = getglobal("EmailValidateFrameEmailEdit"):GetText();
			if AccountManager:check_email_verify_code(email, code) then
				if ValidateResetUin_Email == 0 then
					ShowGameTips(GetS(6217), 3);
				else
					getglobal("EmailValidateFrame"):Hide();
					SetAccountLoginFrame(3, ValidateResetUin_Email, code);
					ShowGameTips(GetS(3575), 3);
				end
			else
				ShowGameTips(GetS(3421), 3);
			end
		else
			ShowGameTips(GetS(3421), 3);
		end
	end
end

--------------------------------------------PhoneValidateFrame---------------------------------
ValidateType = 0;

local ValidateLoginPhone;
local ValidateLoginUin;
local ValidateLoginPassword;
local ValidateResetUin=0;
function ShowPhoneValidateFrame(type, phoneNum, uin, password)
	ValidateType = type;
	local phoneFont = getglobal("PhoneValidateFramePhone");
	local phoneEdit = getglobal("PhoneValidateFramePhoneEdit");
	phoneEdit:Clear();
	getglobal("PhoneValidateFrameVCEdit"):Clear();
	if type == 1 then --登录手机验证
		----------StringBuilder-----
		local text = GetS(3566, uin);
		getglobal("PhoneValidateFrameDesc"):SetText(text);

		ValidateLoginPhone = phoneNum;
		local head = string.sub(phoneNum,1,3);
		local tail = string.sub(phoneNum,8,11);
		phoneFont:SetText(head.."****"..tail);
		phoneFont:Show();
		phoneEdit:Hide();

		getglobal("PhoneValidateFrameOkBtnText"):SetText(GetS(3565));
		ValidateLoginUin = uin;
		ValidateLoginPassword = password
	elseif type == 2 then --修改迷你手机验证
		getglobal("PhoneValidateFrameDesc"):SetText(GetS(3568));
		ValidateResetUin = 0;
		phoneEdit:Show();
		phoneFont:Hide();
		getglobal("PhoneValidateFrameOkBtnText"):SetText(GetS(381));
	end

	if not getglobal("PhoneValidateFrame"):IsShown() then
		getglobal("PhoneValidateFrame"):Show();
	end
end

function PhoneValidateFrame_OnShow()
	local text = getglobal("PhoneValidateFrameRequestVCBtnText");
	if (ValidateType == 1 and LoginRequestCoolDown <= 0) or (ValidateType == 2 and ResetRequestCoolDown <= 0) then
		text:SetText(GetS(3430));
		getglobal("PhoneValidateFrameRequestVCBtn"):Enable();
		getglobal("PhoneValidateFrameRequestVCBtnNormal"):SetGray(false);
	else
		getglobal("PhoneValidateFrameRequestVCBtn"):Disable();
		getglobal("PhoneValidateFrameRequestVCBtnNormal"):SetGray(true);
	end	
end

function PhoneValidateFrameCloseBtn_OnClick()
	getglobal("PhoneValidateFrame"):Hide();
end

function PhoneValidateFrameRequestVCBtn_OnClick()
	if ValidateType == 1 then	--登录手机验证
	--	local mobile = getglobal("PhoneValidateFramePhone"):GetText();
		if CheckMobileValid(ValidateLoginPhone) then
			local result = AccountManager:requestMobileCodeLogin(ValidateLoginPhone);
			if result == ErrorCode.OK then
				getglobal("PhoneValidateFrameRequestVCBtn"):Disable();
				getglobal("PhoneValidateFrameRequestVCBtnNormal"):SetGray(true);
				ShowGameTips(GetS(3431), 3);
				LoginRequestCoolDown = 60;
				CoolTimeUpdate(LoginRequestCoolDown, 1);
			else
				ShowGameTips(GetS(t_ErrorCodeToString[result]), 3);
			-- elseif result == 3 then
			-- 	ShowGameTips(GetS(3429).." "..result, 3);
			-- elseif result == 4 then
			-- 	ShowGameTips(GetS(3432).." "..result, 3);
			-- elseif result == 5 then
			-- 	ShowGameTips(GetS(3435).." "..result, 3);
			-- else
			-- 	ShowGameTips(GetS(3433).." "..result, 3);
			end
		else					
			ShowGameTips(GetS(3419), 3);
		end
	elseif ValidateType == 2 then	--修改迷你手机验证
		local mobile = getglobal("PhoneValidateFramePhoneEdit"):GetText();
		if CheckMobileValid(mobile) then
			local result;
			result, ValidateResetUin = AccountManager:requestMobileCodeResetPassword(mobile, ValidateResetUin);
			print("luoshun PhoneValidateFrameRequestVCBtn_OnClick result=", result);

			if result == 0 then
				getglobal("PhoneValidateFrameRequestVCBtn"):Disable();
				getglobal("PhoneValidateFrameRequestVCBtnNormal"):SetGray(true);
				ShowGameTips(GetS(3431), 3);
				ResetRequestCoolDown = 60
				CoolTimeUpdate(ResetRequestCoolDown, 2);
			else
				ShowGameTips(GetS(t_ErrorCodeToString[result]), 3);
			-- elseif result == 2 then
			-- 	ShowGameTips(GetS(3577).." "..result, 3);
			-- elseif result == 3 then
			-- 	ShowGameTips(GetS(3429).." "..result, 3);
			-- elseif result == 4 then
			-- 	ShowGameTips(GetS(3432).." "..result, 3);
			-- elseif result == 5 then
			-- 	ShowGameTips(GetS(3435).." "..result, 3);
			-- else
			-- 	ShowGameTips(GetS(3433).." "..result, 3);
			end
		else					
			ShowGameTips(GetS(3419), 3);
		end
	end
end

function PhoneValidateFrameOkBtn_OnClick()
	local code = getglobal("PhoneValidateFrameVCEdit"):GetText();
	if ValidateType == 1 then	--登录手机验证
		if CheckVCValid(code) then
			RequestLoginAccount(ValidateLoginUin, ValidateLoginPassword, code);
		else
			ShowGameTips(GetS(3421), 3);
		end
	elseif ValidateType == 2 then	--修改迷你手机验证
		if CheckVCValid(code) then
			local phone = getglobal("PhoneValidateFramePhoneEdit"):GetText();
			if AccountManager:checkResetPasswordCode(phone, code, ValidateResetUin) then
				if ValidateResetUin == 0 then
					ShowGameTips(GetS(6217), 3);
				else
					getglobal("PhoneValidateFrame"):Hide();
					SetAccountLoginFrame(2, ValidateResetUin, code);
					ShowGameTips(GetS(3575), 3);
				end
			else
				ShowGameTips(GetS(3421), 3);
			end
		else
			ShowGameTips(GetS(3421), 3);
		end
	end
end

function PhoneValidateFramePhoneEdit_OnEnterPressed()

end

function PhoneValidateFramePhoneEdit_OnTabPressed()

end

function PhoneValidateFrameVCEdit_OnEnterPressed()
end

function PhoneValidateFrameVCEdit_OnTabPressed()

end
-----------------------------------------------------------------------------------------------
-- 绑定面板

--点击了绑定手机按钮
function AccountFrameBindingMobileAcountBtn_OnClick()

	BindingType = 0;
	AccountLoginFrameCloseBtn_OnClick();
	local content = getglobal("BindingPhoneEmailFrame");
	if not content:IsShown() then
		content:Show();
	end

	ResetBindingPhoneEmailFrame(1);

	getglobal("BindingPhoneEmailFrameTitle"):SetText(GetS(3424));
	getglobal("BindingPhoneEmailFramePhoneOrEmailTitle"):SetText(GetS(3413));
	getglobal("BindingPhoneEmailFramePhoneEdit"):Show();
	getglobal("BindingPhoneEmailFrameEmailEdit"):Hide();

	SetCurEditBox("BindingPhoneEmailFramePhoneEdit");
end

--点击了绑定邮箱按钮
function AccountFrameBindingEmailAcountBtn_OnClick()
	BindingType = 1;
	AccountLoginFrameCloseBtn_OnClick();
	local content = getglobal("BindingPhoneEmailFrame");
	if not content:IsShown() then
		content:Show();
	end
	
	ResetBindingPhoneEmailFrame(2);

	getglobal("BindingPhoneEmailFrameTitle"):SetText(GetS(3425));
	getglobal("BindingPhoneEmailFramePhoneOrEmailTitle"):SetText(GetS(3414));
	getglobal("BindingPhoneEmailFramePhoneEdit"):Hide();
	getglobal("BindingPhoneEmailFrameEmailEdit"):Show();

	SetCurEditBox("BindingPhoneEmailFrameEmailEdit");

	if check_apiid_ver_conditions( ns_version.facebook_bind_btn, false) then
		getglobal("BindingPhoneEmailFrameFaceBookBindingBtn"):Show();
	else
		getglobal("BindingPhoneEmailFrameFaceBookBindingBtn"):Hide();
	end
end

-------------------------------------- luoshun 海外绑定账号 --------------------------------------------------------------------------------------------------------


local faceBook_LoginType = -1; 			--   1 FaceBook绑定 2 Facebook登录
local is_facebook_login = false;
local facebook_id = nil;
local facebook_token = nil;
local facebook_nickname = nil;

-- 初始化Facebook登录信息
function ConstructorFacebookAccountInfo(loginType)  -- loginType : 1 Facebook绑定； 2 Facebook登录
	faceBook_LoginType = loginType;
	is_facebook_login = false;
	facebook_id = nil;
	facebook_token = nil;
	facebook_nickname = nil;
end

--清理facebook登录信息
function DestructFacebookAccountInfo()
	faceBook_LoginType = -1;
	is_facebook_login = false;
	facebook_id = nil
	facebook_token = nil
	facebook_nickname = nil;
end

-- 获取Facebook登录信息
function GetFacebookLoginInfo()
	return is_facebook_login, facebook_token, facebook_id, facebook_nickname;
end

-- 点击了绑定FaceBook账号按钮
function AccountFrameBindingFaceBookAcountBtn_OnClick()
	--LLDO:13岁保护模式特殊处理: 不让点击, 点击飘字
	if IsProtectMode() then
		ShowGameTips(GetS(20211), 3);
		return;
	end

	ConstructorFacebookAccountInfo(1);
	ClientMgr:sdkAccountBinding(1);
end

function BindingFaceBookGoogleFrameCloseBtn_OnClick()
	getglobal("BindingFaceBookGoogleFrame"):Hide();
end

--切换FB账号按钮进行绑定
function BindingFrameSwitchBtn_OnClick()
	if 1 == faceBook_LoginType then
		ConstructorFacebookAccountInfo(1);
		ClientMgr:sdkAccountBinding(1);   				--1 FaceBook绑定  2 FaceBook登陆
	end
end

--确认绑定按钮
function BindingFaceBookGoogleFrameBindingBtn_OnClick()
	Log("luoshun BindingFaceBookGoogleFrameBindingBtn_OnClick faceBook_LoginType : "..faceBook_LoginType);
	--binding FaceBook
	if 1 == faceBook_LoginType then
		local nickName = getglobal("BindingFaceBookGoogleFrameFaceBookOrGoogleId"):GetText();
		local uin = getglobal("BindingFaceBookGoogleFrameUin"):GetText();
		if  AccountManager.bind_facebook then
			Log("luoshun BindingFaceBookGoogleFrameBindingBtn_OnClick AccountManager:bind_facebook facebook_id="..facebook_id..", facebook_token="..facebook_token.."\n nickName="..nickName);
			local code = AccountManager:bind_facebook(facebook_id, facebook_token, nickName);
			Log("AccountManager:bind_facebook result : "..code);
			if code == ErrorCode.OK then
				getglobal("BindingFaceBookGoogleFrame"):Hide();
				DestructFacebookAccountInfo();
				ShowGameTips(GetS(3428), 3);
			else
				if t_ErrorCodeToString then
					ShowGameTips(GetS(t_ErrorCodeToString[code]), 3);
				else
					ShowGameTips(GetS(3436), 3);
				end
			end
		end
	end
end

function BindingFaceBookGoogleFrame_OnHide()
	getglobal("BindingFaceBookGoogleFrameFaceBookOrGoogleId"):SetText("");
	if faceBook_LoginType == 1 then
		DestructFacebookAccountInfo();
	end
	facebook_token = nil;
end

function HideBindingFaceBookBtn()
	local faceBookTitle = getglobal("SecuritySettingContentFaceBookTitle");
	local faceBookBkg = getglobal("SecuritySettingContentFaceBookBkg");
	local faceBookText = getglobal("SecuritySettingContentBindedFaceBook");
	local bindFaceBookButton = getglobal("SecuritySettingContentBindingFaceBookBtn");
	local bindFaceBookIcon = getglobal("SecuritySettingContentBindedFaceBookIcon");

	faceBookTitle:Hide();
	faceBookBkg:Hide();
	faceBookText:Hide();
	bindFaceBookButton:Hide();
	bindFaceBookIcon:Hide();
end

function BindingPhoneEmailFrameFaceBookBindingBtn_OnClick()
	BindingPhoneEmailFrameCloseBtn_OnClick();
	AccountFrameBindingFaceBookAcountBtn_OnClick();
end

-------------------------------------- luoshun FaceBook账号登陆-----------------------------------------------
function AccountLoginFrameFaceBookLoginBtn_OnClick()
	--LLDO:13岁保护模式特殊处理: 不让点击, 点击飘字
	if IsProtectMode() then
		ShowGameTips(GetS(20211), 3);
		return;
	end
	
	ConstructorFacebookAccountInfo(2);							-- 1 绑定Facebook   2 登录Facebook
	MessageBox(7, GetS(6558));
	getglobal("MessageBoxFrame"):SetClientString( "海外切换帐号二级确定" );
end


-- 获取第三方登陆信息
function GetFaceBookInfo(jsonstr, token)
    threadpool:work(function ()
        if token == "onCancel" then
            ShowGameTips(GetS(6563), 3);
            return;
        elseif token == "onError" then
            ShowGameTips(GetS(6564), 3);
            return;
        end

        -- 隐藏 "切换FB账号" 按钮
        local FBSwitchBtn = getglobal("BindingFaceBookGoogleFrameSwitchBtn");
    	FBSwitchBtn:Hide();

        if nil ~= jsonstr and nil ~= token then
        	local userDates = JSON:decode(jsonstr);
        	local userId = userDates["userId"];
        	local nickName = userDates["nickName"];

            ShowGameTips(GetS(6562), 3); 
            local uin = AccountManager:getUin();
            Log("binding_info Token: "..token..", userId : "..userId..", Uin : "..uin..", faceBook_LoginType="..faceBook_LoginType);
            facebook_id = userId;
            facebook_token = token;
            facebook_nickname = nickName;
            if 1 == faceBook_LoginType then  			-- Facebook账号登录成功
                getglobal("BindingFaceBookGoogleFrameUin"):SetText(uin);
                getglobal("BindingFaceBookGoogleFrameFaceBookOrGoogleId"):SetText(nickName);
                getglobal("BindingFaceBookGoogleFrameChenDi"):SetHeight(460);
                AccountLoginFrameCloseBtn_OnClick();
                local content = getglobal("BindingFaceBookGoogleFrame");
                if not content:IsShown() then
                    content:Show();
                end

                getglobal("BindingFaceBookGoogleFrameTitle"):SetText(GetS(6554));
                getglobal("BindingFaceBookGoogleFrameFaceBookOrGoogleTitle"):SetText(GetS(6555));
                getglobal("BindingFaceBookGoogleFrameUinTitle"):SetText(GetS(3070));
                getglobal("BindingFaceBookGoogleFrameFaceBookGoogleTips"):SetText(GetS(6556))
            elseif 2 == faceBook_LoginType then
                is_facebook_login = true;
                Log("GetFaceBookInfo facebook_id="..facebook_id..", facebook_token="..facebook_token..",\nfacebook_nickname="..facebook_nickname);
                local result = AccountManager:switchAccountByOpenString(facebook_id, facebook_token, facebook_nickname);
                if result == ErrorCode.OK then
                    -- facebook账号切换成功
                    -- ShowGameTips()
                else
                    ShowGameTips(GetS(t_ErrorCodeToString[result]), 3);
                end
            end
        end
    end )
end

--type : 1 绑定手机. 2 绑定邮箱.
function ResetBindingPhoneEmailFrame(type)
	getglobal("BindingPhoneEmailFrameChenDi"):SetHeight(460);
	getglobal("BindingPhoneEmailFramePhoneOrEmailTips"):Show();
	if type == 1 then
		getglobal("BindingPhoneEmailFramePhoneOrEmailTips"):SetText(GetS(3571))
	elseif type == 2 then
		getglobal("BindingPhoneEmailFramePhoneOrEmailTips"):SetText(GetS(3567))
	end

	getglobal("BindingPhoneEmailFrameTitle"):SetPoint("topleft", "BindingPhoneEmailFrameTitleBkg", "topleft", 53, 6);
	getglobal("BindingPhoneEmailFramePhoneOrEmailTitle"):SetPoint("topright", "BindingPhoneEmailFramecontentBkg", "topleft", 220, 27);
	getglobal("BindingPhoneEmailFramePhoneOrEmailTips"):SetPoint("topleft", "BindingPhoneEmailFramecontentBkg", "bottomleft", 20, 15);
end

function BindingPhoneEmailFrameCloseBtn_OnClick()
	getglobal("BindingPhoneEmailFrame"):Hide();
end

function BindingPhoneEmailFramePhoneEdit_OnEnterPressed()
	SetCurEditBox("BindingPhoneEmailFrameVCEdit");
end

function BindingPhoneEmailFramePhoneEdit_OnTabPressed()
	SetCurEditBox("BindingPhoneEmailFrameVCEdit");
end

function BindingPhoneEmailFrameEmailEdit_OnEnterPressed()
	SetCurEditBox("BindingPhoneEmailFrameVCEdit");
end

function BindingPhoneEmailFrameEmailEdit_OnTabPressed()
	SetCurEditBox("BindingPhoneEmailFrameVCEdit");
end

--获取验证码按钮
function BindingFrameRequestVCBtn_OnClick()
	--request mobile vc
	if BindingType == 0 then
		local mobile = getglobal("BindingPhoneEmailFramePhoneEdit"):GetText();
		if CheckMobileValid(mobile) then
			--local result = AccountManager:requestMobileVerificationCode(mobile);
			-- -1获取失败
			--0成功 1 类型错误 2数据错误 3手机或邮箱已绑定过 4验证码已发出在冷却 5账号已绑定了手机或者邮箱

			local result = AccountManager:requestMobileVerificationCode(mobile);
			if result == ErrorCode.OK then
			--if AccountManager:requestMobileVerificationCode(mobile) then
				getglobal("BindingPhoneEmailFrameRequestVCBtn"):Disable();
				getglobal("BindingPhoneEmailFrameRequestVCBtnNormal"):SetGray(true);
				ShowGameTips(GetS(3431), 3);
				RequestCoolDown = 60;
				CoolTimeUpdate(RequestCoolDown, 0);
			else
				ShowGameTips(GetS(t_ErrorCodeToString[result]), 3);
			-- elseif result == 3 then
			-- 	ShowGameTips(GetS(3429).." "..result, 3);
			-- elseif result == 4 then
			-- 	ShowGameTips(GetS(3432).." "..result, 3);
			-- elseif result == 5 then
			-- 	ShowGameTips(GetS(3435).." "..result, 3);
			-- else
			-- 	ShowGameTips(GetS(3433).." "..result, 3);
			end
		else
			ShowGameTips(GetS(3419), 3);
		end

	--request email vc
	elseif BindingType == 1 then
		local email = getglobal("BindingPhoneEmailFrameEmailEdit"):GetText();
		if CheckEmailValid(email) then

			local result = AccountManager:requestEmailVerificationCode(email);
			if result == 0 then
			--if AccountManager:requestMobileVerificationCode(mobile) then
				getglobal("BindingPhoneEmailFrameRequestVCBtn"):Disable();
				getglobal("BindingPhoneEmailFrameRequestVCBtnNormal"):SetGray(true);
				ShowGameTips(GetS(3431), 3);
				RequestCoolDown = 60;
				CoolTimeUpdate(RequestCoolDown, 0);
			else
				ShowGameTips(GetS(t_ErrorCodeToString[result]), 3);
			-- elseif result == 3 then
			-- 	ShowGameTips(GetS(3429).." "..result, 3);
			-- elseif result == 4 then
			-- 	ShowGameTips(GetS(3432).." "..result, 3);
			-- elseif result == 5 then
			-- 	ShowGameTips(GetS(3435).." "..result, 3);
			-- else

			-- 	ShowGameTips(GetS(3307).." "..result, 3);
			end
		else
			ShowGameTips(GetS(3420), 3);
		end
	end
end

function BindingPhoneEmailFrameVCEdit_OnEnterPressed()
	BindingPhoneEmailFrameBindingBtn_OnClick();
end

function BindingPhoneEmailFrameVCEdit_OnTabPressed()
	local edit = getglobal("BindingPhoneEmailFramePhoneEdit");
	if edit:IsShown() then
		SetCurEditBox("BindingPhoneEmailFramePhoneEdit");
	else
		SetCurEditBox("BindingPhoneEmailFrameEmailEdit");
	end
end

--确认绑定按钮
function BindingPhoneEmailFrameBindingBtn_OnClick()
	--binding mobile 
	if BindingType == 0 then
		local mobile = getglobal("BindingPhoneEmailFramePhoneEdit"):GetText();
		if CheckMobileValid(mobile) then
			local vc = getglobal("BindingPhoneEmailFrameVCEdit"):GetText();

			if CheckVCValid(vc) then
				local code = AccountManager:requestBindingMobile(mobile, vc)
				if code == ErrorCode.OK then
					getglobal("BindingPhoneEmailFrame"):Hide();
					ShowGameTips(GetS(3428), 3);
				else
					if t_ErrorCodeToString then
						ShowGameTips(GetS(t_ErrorCodeToString[code]), 3)
					else
						ShowGameTips(GetS(3421), 3);
					end
				end
			else
				ShowGameTips(GetS(3421), 3);
			end
		else
			ShowGameTips(GetS(3419), 3);
		end
	--binding email
	elseif BindingType == 1 then
		local email = getglobal("BindingPhoneEmailFrameEmailEdit"):GetText();
		if CheckEmailValid(email) then
			local vc = getglobal("BindingPhoneEmailFrameVCEdit"):GetText();
			if CheckVCValid(vc) then
				local code = AccountManager:requestBindingEmail(email, vc);
				if code == ErrorCode.OK then
					getglobal("BindingPhoneEmailFrame"):Hide();
					ShowGameTips(GetS(3428), 3);
				else
					if t_ErrorCodeToString then
						ShowGameTips(GetS(t_ErrorCodeToString[code]), 3)
					else
						ShowGameTips(GetS(3421), 3);
					end
				end
			else
				ShowGameTips(GetS(3421), 3);
			end
		else
			ShowGameTips(GetS(3420), 3);
		end
	end
end


function BindingPhoneEmailFrame_OnLoad()

end

function BindingPhoneEmailFrame_OnShow()
	getglobal("BindingPhoneEmailFrameRequestVCBtn"):Enable();
	getglobal("BindingPhoneEmailFrameRequestVCBtnNormal"):SetGray(false);
	local buttonText = getglobal("BindingPhoneEmailFrameRequestVCBtnText");
	buttonText:SetText(GetS(3417));
	SetArchiveDealMsg(false);
	if RequestCoolDown > 0 then
		local buttonText = getglobal("BindingPhoneEmailFrameRequestVCBtnText");
		buttonText:SetText(GetS(3430).."("..math.floor(RequestCoolDown)..")");
		getglobal("BindingPhoneEmailFrameRequestVCBtn"):Disable();
		getglobal("BindingPhoneEmailFrameRequestVCBtnNormal"):SetGray(true);
	else
		buttonText:SetText(GetS(3430));
		getglobal("BindingPhoneEmailFrameRequestVCBtn"):Enable();
		getglobal("BindingPhoneEmailFrameRequestVCBtnNormal"):SetGray(false);
	end
end

function BindingPhoneEmailFrame_OnHide()
	getglobal("BindingPhoneEmailFramePhoneEdit"):Clear();
	getglobal("BindingPhoneEmailFrameEmailEdit"):Clear();
	getglobal("BindingPhoneEmailFrameVCEdit"):Clear();
	BindingType = -1;
	--IsInRequestCoolDown = false;
	--RequestCoolDown = 60;
	SetArchiveDealMsg(true);
end


function BindingPhoneEmailFrame_OnUpdate()
	--[[
	if IsInRequestCoolDown then
		RequestCoolDown = RequestCoolDown - arg1;
		local buttonText = getglobal("BindingPhoneEmailFrameRequestVCBtnText");
		buttonText:SetText(DefMgr:getStringDef(3430).."("..math.floor(RequestCoolDown)..")");

		if RequestCoolDown < 0 then
			buttonText:SetText(DefMgr:getStringDef(3430));
			IsInRequestCoolDown = false;
			RequestCoolDown = 60;
			getglobal("BindingPhoneEmailFrameRequestVCBtn"):Enable();
			getglobal("BindingPhoneEmailFrameRequestVCBtnNormal"):SetGray(false);
		end
	end]]
end

--获取手机验证码
function GetMobileVCBtn_OnClick()
	local mobile = getglobal("bindingMobileNumberEdit"):GetText();
	if CheckMobileValid(mobile) then
		if AccountManager:requestMobileVerificationCode(mobile) then
			ShowGameTips(GetS(3427), 3);
		end
	else
		ShowGameTips(GetS(3419), 3);
	end
end

--绑定手机
function  AccountBindingMobileBtn_OnClick()
	local mobile = getglobal("bindingMobileNumberEdit"):GetText();
	if CheckMobileValid(mobile) then
		local vc = getglobal("bindingMobileVCEdit"):GetText();

		if CheckVCValid(vc) then
			if AccountManager:requestBindingMobile(mobile, vc) then
				AccountManager:addFeedBack();
			end
		else
			ShowGameTips(GetS(3421), 3);
		end
	else
		ShowGameTips(GetS(3419), 3);
	end

end

--获取邮箱验证码
function GetEmailVCBtn_OnClick()
	local email = getglobal("bindingEmailAddressEdit"):GetText();
	if CheckEmailValid(email) then
		if AccountManager:requestEmailVerificationCode(email) then
			AccountManager:addFeedBack();
		end
	else
		ShowGameTips(GetS(3420), 3);
	end
end

--绑定邮箱
function  AccountBindingEmailBtn_OnClick()
	local email = getglobal("bindingEmailAddressEdit"):GetText();
	local vc = getglobal("bindingEmailVCEdit"):GetText();
	if CheckEmailValid(email) then
		if CheckVCValid(vc) then
			if AccountManager:requestBindingEmail(mobile, vc) then
				AccountManager:addFeedBack();
			else
			end
		else
			ShowGameTips(GetS(3421), 3);
		end
	else
		ShowGameTips(GetS(3420), 3);
	end
end


function CheckMobileValid(mobile)
	return string.match(mobile,"[1][3,4,5,7,8]%d%d%d%d%d%d%d%d%d") == mobile;
end

function CheckEmailValid(email)
	return string.match(email,"[A-Za-z0-9%_%.%%%+%-]+@[A-Za-z0-9%.%%%+%-]+%.%w%w%w?%w?") == email;
end

function CheckVCValid(vc)
	return string.match(vc,"%d%d%d%d%d%d") == vc;
end

function CheckMinihaoValid(minihao)
	return string.match(minihao, "[0-9]+") == minihao;
end

---------------------------------------------4399登录---------------------------
TP4399LoginType = 0; --0普通登录 1绑定登录 2充值登录 3切换账号

local tp_info = {};
function ClearTPInfo()
	tp_info = {};
end

function IsTPLogin()
	if next(tp_info) == nil then
		Log('IsTPLogin false');
		return false;
	else
		Log('IsTPLogin true');
		return true;
	end
end

function LoginResult4399(result, uid, token, userName)
	Log("LoginResult4399:"..result.." "..uid.." "..token.." "..userName);
	ClearTPInfo();
	if TP4399LoginType > 0 then
		if result == -1 then		--登录失败
			ShowGameTips(GetS(3740), 3);
		elseif result == 1 then		--登录成功
			tp_info = {["UID"]=uid, ["Token"]=token, ["UserName"]=userName};
			if TP4399LoginType == 1 then
				getglobal("Login4399Frame"):Show();
			elseif TP4399LoginType == 2 then
				--提示玩家继续充值
				if StorePayInfo.OnePayInfo then
					local t = StorePayInfo.OnePayInfo
					SdkPay(t.Name, t.Money, t.TradeId, t.Type);
				end
			elseif TP4399LoginType == 3 then
				--LLTODO:切换4399账号登录
				local md5 = gFunc_getmd5("4399Game"..tp_info.UID)
				local openString = "state="..md5.."&uid="..tp_info.UID;
				Log("4399:changeAccount: accoutname:"..tp_info.UserName.."  openString:"..openString);
				local m_userName = "4399Game"..tp_info.UserName;
				local result = AccountManager:switchAccountByOpenString(m_userName, openString);
			end
		end
	end
end

function Login4399FrameCloseBtn_OnClick()
	getglobal("Login4399Frame"):Hide();
end

function Login4399FrameBindingBtn_OnClick()
	if AccountManager:isBindTPAccount() then
		ShowGameTips(GetS(3751), 3);
		getglobal("Login4399Frame"):Hide();
	elseif IsTPLogin() then	
		local md5 = gFunc_getmd5("4399Game"..tp_info.UID)
		local openString = "state="..md5.."&uid="..tp_info.UID;
		Log("bindRealAccount: accoutname:"..tp_info.UserName.."  openString:"..openString);
		local userName = "4399Game"..tp_info.UserName;
		local result = CSMgr:bindRealAccount(userName, openString);
		Log("bindRealAccount result:"..result);
		if result == -1 then
			return;
		elseif result == 0 then
			text = GetS(3428);	
			getglobal("Login4399Frame"):Hide();
			Update4399LoginBtn();
		elseif result == 7 then	--此4399账号已经绑定了uin
			text = GetS(3744);
		else
			text = GetS(3272);
		end
		ShowGameTips(text, 3);
	else
		TP4399LoginType = 1;
		ClientMgr:sdkLogin();
	end
end

function Login4399FrameSwitchBtn_OnClick()
	TP4399LoginType = 1;
	ClientMgr:sdkSwitch();
	getglobal("Login4399Frame"):Hide();
end

function Login4399Frame_OnLoad()
	this:RegisterEvent("GE_TPLOGIN");
end

function Login4399Frame_OnEvent()
	if arg1 == "GE_TPLOGIN" then
		local ge 		= GameEventQue:getCurEvent();
		local result 	= ge.body.tplogin.result;
		local uid 	= ge.body.tplogin.uid;
		local token 	= ge.body.tplogin.token;
		local username 	= ge.body.tplogin.username;

		LoginResult4399(result, uid, token, username);
	end
end

function Login4399Frame_OnShow()
	getglobal("Login4399FrameSwitchBtn"):Hide();
	if AccountManager:isBindTPAccount() then
		getglobal("Login4399FrameBindingBtn"):SetPoint("bottom", "Login4399FrameContentBkg", "bottom", 0, -5);
		local name = string.gsub(AccountManager:getAccountName(), "4399Game", "");		
		getglobal("Login4399FrameDesc"):SetText(GetS(3742, name, AccountManager:getUin()), 98, 65, 48);
		getglobal("Login4399FrameBindingBtnText"):SetText(GetS(3010));
	elseif IsTPLogin() then
		getglobal("Login4399FrameDesc"):SetText(GetS(3743, tp_info.UserName, AccountManager:getUin()), 98, 65, 48);
		getglobal("Login4399FrameBindingBtnText"):SetText(GetS(3415));
		getglobal("Login4399FrameBindingBtn"):SetPoint("bottom", "Login4399FrameContentBkg", "bottom", -140, -5);
		getglobal("Login4399FrameSwitchBtn"):Show();
	else
		TP4399LoginType = 1;
		ClientMgr:sdkLogin();
	end
end

--LLTODO:4399账号验证
function Check4399AccountFrameCloseBtn_OnClick()
	getglobal("Check4399AccountFrame"):Hide();
end

function Check4399AccountFrame_OnShow()	
	local InfoText = getglobal("Check4399AccountFrameInfoText");
	if nil ~= InfoText then
		InfoText:SetText(GetS(5231), 98, 65, 48);
	end
end

function Check4399AccountFrameCheckBtn_OnClick()
	local EditText = getglobal("Check4399AccountFrameEdit"):GetText();

	if nil == EditText or 0 == #EditText then
		MessageBox(4, GetS(5234));
		return;
	end

	--查询4399账号是否绑定迷你号
	if AccountManager:bindcheck(EditText) then
		--绑定了, 切换4399账号
		TP4399LoginType = 3;
		ClientMgr:sdkSwitch();

		--LLTEST：模拟调用
		--LoginResult4399(1, 1234567, 0, "test");
	else
		MessageBox(4, GetS(5235));
	end
end

--刷新倒计时时间   
function CoolTimeUpdate(time, type_coro)   			-- type_coro  0绑定手机获取验证码冷却时间 1绑定获取验证码冷却时间 2手机重置密码获取验证码冷却时间 3邮箱重置密码获取验证码冷却时间
	threadpool:work(function ()
		while time >= 0 do
			time = time - 1;
			print("luoshun time", time, type_coro);
			UpdateVerifyCodeCoolDown(type_coro);

			threadpool:wait(1);
		end
	end)
end

function UpdateVerifyCodeCoolDown(type_coro)
	if RequestCoolDown > 0 and type_coro == 0 then
		RequestCoolDown = RequestCoolDown - 1;

		local content = getglobal("BindingPhoneEmailFrame");
		if content:IsShown() then
			local buttonText = getglobal("BindingPhoneEmailFrameRequestVCBtnText");
			buttonText:SetText(GetS(3430).."("..RequestCoolDown..")");

			if RequestCoolDown <= 0 then
				buttonText:SetText(GetS(3430));
				getglobal("BindingPhoneEmailFrameRequestVCBtn"):Enable();
				getglobal("BindingPhoneEmailFrameRequestVCBtnNormal"):SetGray(false);
			end
		end
	end

	if LoginRequestCoolDown > 0 and type_coro == 1 then  						-- and ValidateType == 1
		LoginRequestCoolDown = LoginRequestCoolDown - 1;
		
		if getglobal("PhoneValidateFrame") then
			local text = getglobal("PhoneValidateFrameRequestVCBtnText");
			if LoginRequestCoolDown <= 0 then
				text:SetText(GetS(3430));
				getglobal("PhoneValidateFrameRequestVCBtn"):Enable();
				getglobal("PhoneValidateFrameRequestVCBtnNormal"):SetGray(false);
			else
				text:SetText(GetS(3430).."("..LoginRequestCoolDown..")");
			end
		end
	end

	if ResetRequestCoolDown > 0 and type_coro == 2 then   						-- and ValidateType == 2
		ResetRequestCoolDown = ResetRequestCoolDown - 1;
		print("luoshun ResetRequestCoolDown=", ResetRequestCoolDown);
		
		-- if getglobal("PhoneValidateFrame") then
			local text = getglobal("PhoneValidateFrameRequestVCBtnText");
			if ResetRequestCoolDown <= 0 then
				text:SetText(GetS(3430));
				getglobal("PhoneValidateFrameRequestVCBtn"):Enable();
				getglobal("PhoneValidateFrameRequestVCBtnNormal"):SetGray(false);
			else
				text:SetText(GetS(3430).."("..ResetRequestCoolDown..")");
			end
		-- end
	end

	if ResetRequestCoolDown_Email > 0 and type_coro == 3 then 					-- and ValidateType == 3
		ResetRequestCoolDown_Email = ResetRequestCoolDown_Email - 1;

		-- if getglobal("EmailValidateFrame") then
			local text1 = getglobal("EmailValidateFrameRequestVCBtnText");
			if ResetRequestCoolDown_Email <= 0 then
				text1:SetText(GetS(3430));
				getglobal("EmailValidateFrameRequestVCBtn"):Enable();
				getglobal("EmailValidateFrameRequestVCBtnNormal"):SetGray(false);
				print("luoshun ResetRequestCoolDown_Email=", ResetRequestCoolDown_Email);
			else
				text1:SetText(GetS(3430).."("..ResetRequestCoolDown_Email..")");
				print("luoshun ResetRequestCoolDown_Email=", ResetRequestCoolDown_Email);
			end
		-- end
	end
end
function DropDown_Hide()
	setkv("DropDown_OnClick",false);
	getglobal("AccountLoginFrameLoginContentDropDownBkg"):Hide();
	getglobal("AccountLoginFrameLoginContentDropDownBox"):Hide();
	getglobal("AccountLoginFrameLoginBtn"):Show();
	getglobal("AccountLoginFrameLoginContentPasswordEdit"):Show();
	getglobal("AccountLoginFrameLoginContentPasswordEditBkg"):Show();
end



function DropDown_OnClick()
	local datadef = AccountManager:get_account_history_list();
	local mininum = #datadef;
	if mininum>10 then mininum=10 end
	if mininum<2 then 
		getglobal("AccountLoginFrameLoginContentDropDownBoxPlane"):SetSize(200,150);
	else
		getglobal("AccountLoginFrameLoginContentDropDownBoxPlane"):SetSize(200,mininum*80);
	end
	for i=1,mininum do
		getglobal("AccountLoginFrameLoginContentDropDownBoxDropDownBox"..i):SetPoint("topleft",
			"AccountLoginFrameLoginContentDropDownBoxPlane","topleft",0,(i-1)*68);
		if datadef[i].NickName~=nil and datadef[i].Uin~=nil then 
			getglobal("AccountLoginFrameLoginContentDropDownBoxDropDownBox"..i.."Title1"):SetText(datadef[i].NickName);
			getglobal("AccountLoginFrameLoginContentDropDownBoxDropDownBox"..i.."Title2"):SetText(datadef[i].Uin);
			getglobal("AccountLoginFrameLoginContentDropDownBoxDropDownBox"..i):Show();
		end
	end

	if getglobal("AccountLoginFrameLoginContentDropDownBkg"):IsShown() then
		setkv("DropDown_OnClick",false);
		getglobal("AccountLoginFrameLoginContentDropDownBkg"):Hide();
		getglobal("AccountLoginFrameLoginBtn"):Show();
		getglobal("AccountLoginFrameLoginContentPasswordEdit"):Show();
		getglobal("AccountLoginFrameLoginContentPasswordEditBkg"):Show();
		for i=1,10 do
			getglobal("AccountLoginFrameLoginContentDropDownBoxDropDownBox"..i):Hide();
		end
	else
		setkv("DropDown_OnClick",true);
		getglobal("AccountLoginFrameLoginContentDropDownBkg"):Show();
		getglobal("AccountLoginFrameLoginContentDropDownBox"):Show();
		getglobal("AccountLoginFrameLoginBtn"):Hide();
		getglobal("AccountLoginFrameLoginContentPasswordEdit"):Hide();
		getglobal("AccountLoginFrameLoginContentPasswordEditBkg"):Hide();
	end
end

function DropdownBox_OnClick()
	local btnName = this:GetName();
	local num=tonumber(string.sub(btnName,-1));
	if num==0 then	num=10 end
	local datadef = AccountManager:get_account_history_list();
	if datadef~=nil then 
		AccountManager:switch_account_by_history(datadef[num].Uin,datadef[num].Passwd);
	end 
end