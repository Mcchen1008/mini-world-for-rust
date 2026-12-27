SearchWatchUin = 0;	--通过搜索查看的或者是查看好友的 打开search面板
FRIEND_NUM_MAX = 31;	--最大好友数
FANS_NUM_MAX = 30;	--最大粉丝数

RoomInteractiveData = {
	maxMsg = 100,
	msgId = 0,
	chatMsg = {},		--房间聊天信息
	lastMsgTime = 0,

	maxPlayerNum = 40,

	maxTeamNum = 6,

	teamData = {
		{uvName="fjxx_diban07", bkgColor={r=225, g=69, b=83}, nameSID=713, iconUvName="fjxx_icon019", num=0},		--红
		{uvName="fjxx_diban08", bkgColor={r=69, g=120, b=255}, nameSID=714, iconUvName="fjxx_icon020", num=0},	--蓝
		{uvName="fjxx_diban09", bkgColor={r=69, g=255, b=84}, nameSID=715, iconUvName="fjxx_icon021", num=0},		--绿
		{uvName="fjxx_diban010", bkgColor={r=225, g=212, b=69}, nameSID=717, iconUvName="fjxx_icon022", num=0},	--黄
		{uvName="fjxx_diban011", bkgColor={r=250, g=90, b=10}, nameSID=718, iconUvName="fjxx_icon023", num=0},	--橙
		{uvName="fjxx_diban012", bkgColor={r=225, g=69, b=216}, nameSID=716, iconUvName="fjxx_icon024", num=0},	--紫
		[998] = {uvName="fjxx_diban011", bkgColor={r=250, g=255, b=255}, nameSID=6033, iconUvName="fjxx_icon019", num=0},
		[999] = {uvName="fjxx_diban011", bkgColor={r=250, g=255, b=255}, nameSID=9089, iconUvName="tlwrq_icon02", num=0},
	},
	curHightlightName = "",
	curOptionFuncBriefInfo = nil,
	curRoomName = "",
	curRoomPW	= "",
	waitChangeRoleResult = false;
	waitGrabMicResult = false;
	waitSwitchVoiceRoom = false;

	t_KickInfo = {},		--踢出房间的房员列表

	alreadyInviteUins = {},	--已经邀请的好友uin列表

	Init = function()
		RoomInteractiveData.msgId = 0;
		RoomInteractiveData.chatMsg = {};
		RoomInteractiveData.lastMsgTime = 0;
		RoomInteractiveData.curHightlightName = "";
		RoomInteractiveData.curOptionFuncBriefInfo = nil;
		RoomInteractiveData.waitChangeRoleResult = false;
		RoomInteractiveData.waitGrabMicResult = false;
		RoomInteractiveData.waitSwitchVoiceRoom = false;

		RoomInteractiveData.t_KickInfo = {};
		RoomInteractiveData.alreadyInviteUins = {};

		getglobal("RoomChatBox"):resetOffsetPos();
		UpdateRoomChat();
	end,

	FindMsgInfoById = function(msgId)
		for i=1, #RoomInteractiveData.chatMsg do
			local msgInfo  = RoomInteractiveData.chatMsg[i];
			if msgInfo.id == msgId then
				return msgInfo;
			end
		end

		return nil;
	end,

	FindPermitsMsgInfosByUin = function(uin)
		local t_msgInfos = {};
		for i=1, #RoomInteractiveData.chatMsg do
			local msgInfo  = RoomInteractiveData.chatMsg[i];
			if msgInfo.uin == uin and msgInfo.type == "permits_msg" and not msgInfo.result then
				table.insert(t_msgInfos, msgInfo);
			end
		end

		return t_msgInfos;
	end
}

function getSpectatorIconStr(uin)
	Log('getSpectatorIconStr');
	if ClientCurGame:isInGame() == false then
		Log('getSpectatorIconStr1');
		return "";
	else
		local briefInfo
		if uin ~= AccountManager:getUin() then
			briefInfo = ClientCurGame:findPlayerInfoByUin(uin);
		else
			briefInfo = ClientCurGame:getPlayerBriefInfo(-1);
		end
		if briefInfo ~= nil and briefInfo.teamid == 999 then
			return '#A114';
		elseif briefInfo ~= nil and briefInfo.inSpectator == 1 then
			return '#A113';
		else
			return '';
		end
	end
end
----------------------------------------------RoomUIFrame---------------------------------------
--打开好友面板
function RoomUIFrameLeftFriendBtn_OnClick()

	getglobal("RoomUIFrame"):Hide();
	getglobal("FriendUIFrame"):Show();
	getglobal("FriendUIFrameLeftAttention"):Show();
end

--打开邮箱面板
function RoomUIFrameLeftMailBtn_OnClick()
end

function RoomUIFrame_OnLoad()
	SetRoomUIBtn("RoomUIFrameLeftListBtn");
	SetRoomUIBtn("RoomUIFrameLeftSetBtn");
end

function SetRoomUIBtn(btnName)
	local name = getglobal(btnName.."Name");
	if string.find(btnName, "ListBtn") then
		name:SetText(GetS(1173));
	elseif string.find(btnName, "SetBtn") then
		name:SetText(GetS(3093));
	end
end

function RoomUIFrame_OnEvent()

end

function RoomUIFrame_OnShow()
	if not getglobal("RoomUIFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end
	HideAllFrame("RoomUIFrame", true);
	RoomUIBtnFunc2BtnName("ListBtn");

	--[[del
	local miniFont = getglobal("RoomUIFrameLeftMini");
	if IsRoomOwner() then
		miniFont:SetText(GetMyUin());
	end
	]]

	SetArchiveDealMsg(false);
	UpdateChatRedTag();

	--13岁保护模式处理
	if IsProtectMode() then
		getglobal("RoomUIFrameCenterProtectTipFrame"):Show();
	end
end

function RoomUIFrame_OnHide()
	if not getglobal("RoomUIFrame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end
	getglobal("RoomUIFrameFuncOption"):Hide();
	getglobal("RoomUIFrameCenterFuncFrame"):Hide();
	getglobal("RoomUIFrameInviteFriendFrame"):Hide();
	SetArchiveDealMsg(true);
	ShowMainFrame();
	--[[del
	getglobal("RoomUIFrameLeftMini"):SetText("");
	]]
end


--加好友
function RoomUIPlayerAddFriend_OnClick()
end

function RoomUIBtn_OnClick()
	local btnName = this:GetName();
	if string.find(btnName, "ListBtn") then
		RoomUIBtnFunc2BtnName("ListBtn");
	elseif string.find(btnName, "SetBtn") then
		RoomUIBtnFunc2BtnName("SetBtn");
	end
end

function RoomUIBtnFunc2BtnName(btnName)
	HideAllRoomUIBtnCheck();
	if string.find(btnName, "ListBtn") then
		getglobal("RoomUIFrameLeftListBtnChecked"):Show();
		getglobal("RoomUIFrameSet"):Hide();
		getglobal("RoomUIFramePlayer"):Show();
		getglobal("RoomUIFrameLeftListBtnName"):SetTextColor(108, 75, 59);
		getglobal("RoomUIFrameLeftSetBtnName"):SetTextColor(179, 147, 105);
	elseif string.find(btnName, "SetBtn") then
		getglobal("RoomUIFrameLeftSetBtnChecked"):Show();
		getglobal("RoomUIFramePlayer"):Hide();
		getglobal("RoomUIFrameSet"):Show();
		getglobal("RoomUIFrameLeftSetBtnName"):SetTextColor(108, 75, 59);
		getglobal("RoomUIFrameLeftListBtnName"):SetTextColor(179, 147, 105);
	end
end

function HideAllRoomUIBtnCheck()
	getglobal("RoomUIFrameLeftListBtnChecked"):Hide();
	getglobal("RoomUIFrameLeftSetBtnChecked"):Hide();
end

--房间聊天
function RoomUIFrameLeftRoomChat()
end

function RoomUIFrameCloseBtn_OnClick()
	getglobal("RoomUIFrame"):Hide();
end

------------------------------------RoomUIFramePlayer-------------------------------------
function RoomUIFramePlayer_OnLoad()
	this:setUpdateTime(0.1);

	for i=1, RoomInteractiveData.maxPlayerNum/2 do
		for j=1, 2 do
			local index = (i-1)*2+j
			local playerUI = getglobal("RoomUIFramePlayerInfoPlayer"..index);
			playerUI:SetPoint("topleft", "RoomUIFramePlayerInfoPlane", "topleft", (j-1)*307, (i-1)*72)
		end
	end

	for i=1, RoomInteractiveData.maxTeamNum do
		local teamBtn = getglobal("AdjustTeamBtn"..i);
		teamBtn:SetPoint("top", "RoomUIFrameFuncOptionAdjustTeamFrame", "top", 0, 14+(i-1)*54);
		local teamIcon = getglobal("AdjustTeamBtn"..i.."Icon");
		teamIcon:SetTexUV(RoomInteractiveData.teamData[i].iconUvName);
	end
	--玩家
	local teamBtn = getglobal("AdjustTeamBtn998");
	teamBtn:SetPoint("top", "RoomUIFrameFuncOptionAdjustTeamFrame", "top", 0, 14+RoomInteractiveData.maxTeamNum*54);
	local teamIcon = getglobal("AdjustTeamBtn998Icon");
	teamIcon:SetTexUV(RoomInteractiveData.teamData[998].iconUvName);	
	--裁判
	teamBtn = getglobal("AdjustTeamBtn999");
	teamBtn:SetPoint("top", "RoomUIFrameFuncOptionAdjustTeamFrame", "top", 0, 14+RoomInteractiveData.maxTeamNum*54+54);
	teamIcon = getglobal("AdjustTeamBtn999Icon");
	teamIcon:SetTexUV(RoomInteractiveData.teamData[999].iconUvName);	
end

function RoomUIFramePlayer_OnShow()
	getglobal("RoomUIFramePlayerHostMini"):SetText(ClientCurGame:getHostUin());

	RoomUIFramePlayerInfo_OnUpdate();
end

function RoomUIFramePlayer_OnUpdate()
	if HasUIFrame(RoomInteractiveData.curHightlightName) and not getglobal(RoomInteractiveData.curHightlightName):GetParentFrame():IsShown() then
		if getglobal("RoomUIFrameFuncOption"):IsShown() then
			getglobal("RoomUIFrameFuncOption"):Hide();
		end
	end

	--踢人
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
-----------------------------------RoomUIFramePlayerInfo---------------------------------------------
function RoomUIPlayer_OnClick()
end

function RoomUIFramePlayerInviteFriendBtn_OnClick()
	UpdateRoomInviteFriendFrame(true);
	getglobal("RoomUIFrameInviteFriendFrame"):Show();
end

function RoomUIFramePlayerInfo_OnLoad()
	this:setUpdateTime(1.0);
	this:RegisterEvent("GIE_LAST_PING");
--	this:RegisterEvent("GE_ADDBUDDY_SUCCESS");
end

function RoomUIFramePlayerInfo_OnEvent()
end

function RoomUIFramePlayerInfo_OnUpdate()
	if not ClientCurGame:isInGame() then return end

	local t = {};	--所有的玩家的信息
	local myBriefInfo = ClientCurGame:getPlayerBriefInfo(-1);	--自己
	if myBriefInfo ~= nil then
		table.insert(t, myBriefInfo);
	end

	local num = ClientCurGame:getNumPlayerBriefInfo();
	for i=1, num do
		local briefInfo = ClientCurGame:getPlayerBriefInfo(i-1);
		if briefInfo ~= nil then
			table.insert(t, briefInfo);
		end
	end

	local teamNum = ClientCurGame:getNumTeam();
	--if teamNum > 1 then
		table.sort(t,
			function(a, b)
				return a.teamid < b.teamid;
			end
		)
	--end

	for i=1, RoomInteractiveData.maxTeamNum do
		local teamMark = getglobal("RoomUIFramePlayerInfoTeamMark"..i);
		teamMark:Hide();
	end
	getglobal("RoomUIFramePlayerInfoTeamMark999"):Hide();

	local curY = 0;
	local curX = 0;

	if teamNum >= 1 then
		local curTeamId = 0;

		for i=1, #t do
			local player = getglobal("RoomUIFramePlayerInfoPlayer"..i);
			local briefInfo = t[i];
			if briefInfo.teamid ~= curTeamId then
				if curX ~= 0 then
					curX = 0;
					curY = curY + 72;
				end

				curTeamId = briefInfo.teamid
				local teamMark = getglobal("RoomUIFramePlayerInfoTeamMark"..curTeamId);
				teamMark:SetPoint("top", "RoomUIFramePlayerInfoPlane", "top", 0, curY);

				local teamIcon = getglobal("RoomUIFramePlayerInfoTeamMark"..curTeamId.."Icon");
				teamIcon:SetTexUV(RoomInteractiveData.teamData[curTeamId].uvName);
				
				if briefInfo.teamid == 999 then
					teamIcon:SetGray(true);
				end

				local teamName = getglobal("RoomUIFramePlayerInfoTeamMark"..curTeamId.."Name");
				teamName:SetText(GetS(RoomInteractiveData.teamData[curTeamId].nameSID));

				teamMark:Show();

				curY = curY + 37;
			end

			local bkg = getglobal("RoomUIFramePlayerInfoPlayer"..i.."Bkg");
			if curTeamId == 999 then
				bkg:SetColor(255, 255 ,255, 255);
			else
				bkg:SetColor(RoomInteractiveData.teamData[curTeamId].bkgColor.r, RoomInteractiveData.teamData[curTeamId].bkgColor.g, RoomInteractiveData.teamData[curTeamId].bkgColor.b, 128);
			end
			player:SetPoint("topleft", "RoomUIFramePlayerInfoPlane", "topleft", curX, curY);
			if curX == 0 then
				curX = 307;
			else
				curX = 0;
				curY = curY + 72;
			end
		end
	else
		for i=1, #t do
			local player = getglobal("RoomUIFramePlayerInfoPlayer"..i);
			local briefInfo = t[i];

			local bkg = getglobal("RoomUIFramePlayerInfoPlayer"..i.."Bkg");
			bkg:SetColor(255, 255, 255, 255);

			if briefInfo.teamid == 999 then
				if curX ~= 0 then
					curX = 0;
					curY = curY + 72;
				end

				curTeamId = briefInfo.teamid
				local teamMark = getglobal("RoomUIFramePlayerInfoTeamMark"..curTeamId);
				teamMark:SetPoint("top", "RoomUIFramePlayerInfoPlane", "top", 0, curY);

				local teamIcon = getglobal("RoomUIFramePlayerInfoTeamMark"..curTeamId.."Icon");
				teamIcon:SetTexUV(RoomInteractiveData.teamData[curTeamId].uvName);
				teamIcon:SetGray(true);

				local teamName = getglobal("RoomUIFramePlayerInfoTeamMark"..curTeamId.."Name");
				teamName:SetText(GetS(RoomInteractiveData.teamData[curTeamId].nameSID));

				teamMark:Show();

				curY = curY + 37;
			end
			
			player:SetPoint("topleft", "RoomUIFramePlayerInfoPlane", "topleft", curX, curY);
			
			if curX == 0 then
				curX = 307;
			else
				curX = 0;
				curY = curY + 72;
			end
		end
	end

	local canJoinHalfway = true;
	if CurWorld:isGameMakerRunMode() and ClientCurGame:getRuleOptionVal(38) == 0 and ClientCurGame:getGameStage() >= 3 then
		canJoinHalfway = false;
	end

	if ClientCurGame:getMaxPlayerNum() > num+1 and canJoinHalfway then --有空位并且中途能加入游戏
		getglobal("RoomUIFramePlayerInviteFriendBtn"):Enable();
		getglobal("RoomUIFramePlayerInviteFriendBtnNormal"):SetGray(false);
	else
		getglobal("RoomUIFramePlayerInviteFriendBtn"):Disable();
		getglobal("RoomUIFramePlayerInviteFriendBtnNormal"):SetGray(true);
	end

	curY = curY < 486 and 486 or curY;

	getglobal("RoomUIFramePlayerInfoPlane"):SetSize(610, curY);

	local isShowSpeakerBtn = false;
	if GVoiceMgr:isJoinRoom() and ClientMgr:GVoiceEnable() then
		isShowSpeakerBtn = true;
	end


	for i=1, RoomInteractiveData.maxPlayerNum do
		local player = getglobal("RoomUIFramePlayerInfoPlayer"..i);
		local content = getglobal(player:GetName().."Content");

		local icon = getglobal(player:GetName().."Icon");
		if i <= #t then
			player:Show();
			content:Show();
			icon:Hide();
			local briefInfo = t[i];
			content:SetClientID(briefInfo.uin);

			local head 			= getglobal(player:GetName().."ContentHeadIcon");
			local name 			= getglobal(player:GetName().."ContentName");
			local mini 			= getglobal(player:GetName().."ContentMini");
			local hpBkg 		= getglobal(player:GetName().."ContentHpBkg");
			local hp 			= getglobal(player:GetName().."ContentHp");
			local kick 			= getglobal(player:GetName().."ContentKickBtn");
			local unLockLimit	= getglobal(player:GetName().."ContentUnLockLimitBtn");
			local lockLimit		= getglobal(player:GetName().."ContentLockLimitBtn");
			local add			= getglobal(player:GetName().."ContentAddFriendBtn");
			local addNormal		= getglobal(player:GetName().."ContentAddFriendBtnNormal");

			local forbidBtn		= getglobal(player:GetName().."ContentForbidSpeakerBtn");

			local moreOptionBtn	= getglobal(player:GetName().."ContentMoreOptionBtn");
			local ownTag	= getglobal(player:GetName().."ContentHeadOwnTag");
			local hostIcon 		= getglobal(player:GetName().."ContentHeadHostIcon");
			local SpectatorIcon = getglobal(player:GetName().."ContentHeadSpectatorIcon");
			
			local skinDef = DefMgr:getRoleSkinDef(briefInfo.skinid);
			if skinDef ~= nil then
				head:SetTexture("ui/roleicons/"..skinDef.Head..".png");
			else
				head:SetTexture("ui/roleicons/"..briefInfo.model..".png");
			end
			
			Log(briefInfo.nickname.." briefInfo.inSpectator ="..briefInfo.inSpectator)
			if briefInfo.inSpectator == 1 then
				if briefInfo.teamid ~= 999 then
					head:SetGray(true);	
					hp:SetGray(true);
					SpectatorIcon:SetTexUV('tlwrq_icon01');
				else
					head:SetGray(false);	
					hp:SetGray(false);
					SpectatorIcon:SetTexUV('tlwrq_icon02');
				end
				SpectatorIcon:Show();
			else 
				head:SetGray(false);	
				hp:SetGray(false);
				SpectatorIcon:Hide();
			end
			
			name:SetText(briefInfo.nickname);
			mini:SetText(briefInfo.uin);

			local uiVipIcon1 = getglobal(player:GetName().."ContentVipIcon1");
			local uiVipIcon2 = getglobal(player:GetName().."ContentVipIcon2");
			local vipDisp = UpdateVipIcons(briefInfo.vipinfo, uiVipIcon1, uiVipIcon2);
			name:SetPoint("left", player:GetName().."Content", "left", 64+vipDisp.nextUiOffsetX, -4);

			local hpVal = briefInfo.hp;
			if briefInfo.uin == AccountManager:getUin() then		--自己
				hpVal = MainPlayerAttrib:getHP();
				--if ClientCurGame:getHaveJudge() == true or IsRoomOwner() == false then
				--	moreOptionBtn:Hide();
				--else 
				moreOptionBtn:Show();
				--end
			else
				moreOptionBtn:Show();
			end

			local ratio = hpVal/MainPlayerAttrib:getMaxHP();

			if ratio > 1 then ratio = 1 end
			if CurWorld:isGodMode() then
				hp:Hide();
				hpBkg:Hide();
			else
				hpBkg:Show();
				hp:SetWidth(ratio*287);

				if hpVal <= 0 then
					hp:Hide();
				else
					hp:Show();
				end
			end

			forbidBtn:SetClientUserData(0, i);

			if ClientCurGame:isHost(briefInfo.uin) then
				hostIcon:Show();
			else
				hostIcon:Hide();
			end

			local isOpenMic = false;
			if briefInfo.GVMicswitch == 1 or (briefInfo.uin == AccountManager:getUin() and ClientMgr:getGameData("micswitch") == 1) then
				isOpenMic = true;
			end

			local GVmemberrole = 2;
			if briefInfo.GVmemberrole == 1 or (briefInfo.uin == AccountManager:getUin() and GVoiceMgr:getNationalRole() == 1) then
				GVmemberrole = 1;
			end

			if isShowSpeakerBtn and isOpenMic then --加入了语音房间开了麦克风
				if IsNationalVoice() or briefInfo.uin ~= AccountManager:getUin() then --国战语音或者不是自己
					forbidBtn:Show();
					getglobal(forbidBtn:GetName()):Enable();
					if briefInfo.uin == AccountManager:getUin() then --自己的时候按钮功能失效
						getglobal(forbidBtn:GetName()):Disable();
					end

					if getglobal(forbidBtn:GetName().."On"):IsShown() then
						if IsNationalVoice() and GVmemberrole == 2 then --国战语音没有语音权限
							getglobal(forbidBtn:GetName().."On"):SetGray(true);
						else
							getglobal(forbidBtn:GetName().."On"):SetGray(false);
						end
					end
				else
					forbidBtn:Hide();
				end			
			else
				forbidBtn:Hide();
			end

			if briefInfo.uin == AccountManager:getUin() then --自己
			--if ClientCurGame:isHost(briefInfo.uin) or briefInfo.GVmemberrole == 1 then	--国战语音有麦克风权限
				ownTag:Show();
			else
				ownTag:Hide();
			end
		else
			content:Hide();
			icon:Show();
			player:Hide();
		end
	end

	--刷新队伍人数相关的面板
	if getglobal("RoomUIFrameFuncOptionAdjustTeamFrame"):IsShown() then
		UpdateAdjustTeamFrame();
	end

	local num = num+1;
	getglobal("RoomUIFramePlayerNum"):SetText(num);
end

--设置讲话人
function SetSpeakerBtnUvA(memberId, status)
	if not ClientCurGame.getNumPlayerBriefInfo then return end  -- 死了再来一局的时候会抛异常

	local num = ClientCurGame:getNumPlayerBriefInfo();

	for i=1, RoomInteractiveData.maxPlayerNum do
		local uva = getglobal("RoomUIFramePlayerInfoPlayer"..i.."ContentForbidSpeakerBtnPlaying");
		if i <= num+1 then
			local uin = getglobal("RoomUIFramePlayerInfoPlayer"..i.."Content"):GetClientID();
			local briefInfo = ClientCurGame:findPlayerInfoByUin(uin);
			if briefInfo then
				if briefInfo.GVmemberid >= 0 and memberId == briefInfo.GVmemberid then
					if status > 0 then		--这个人在说话
						if not uva:IsShown() then
							uva:Show();
						end
					else
						uva:Hide();
					end

					return;
				end
			end
		else
			uva:Hide();
		end
	end
end

function SetAllForbidSpeakerBtnStatus()
	local isShow = false;
	if GVoiceMgr:isJoinRoom() and ClientMgr:GVoiceEnable() then
		isShow = true;
	end

	for i=1, RoomInteractiveData.maxPlayerNum do
		local btn = getglobal("RoomUIFramePlayerInfoPlayer"..i.."ContentForbidSpeakerBtn");
		local onIcon = getglobal("RoomUIFramePlayerInfoPlayer"..i.."ContentForbidSpeakerBtnOn");
		local offIcon = getglobal("RoomUIFramePlayerInfoPlayer"..i.."ContentForbidSpeakerBtnOff");

		if isShow then
			btn:Show();
			onIcon:Show();
			offIcon:Hide();
		else
			btn:Hide();
			onIcon:Hide();
			offIcon:Hide();
		end
	end
end

--屏蔽此房员的语音
function RoomUIPlayerForbidSpeakerBtn_OnClick()
	local uin = this:GetParentFrame():GetClientID();
	local briefInfo = ClientCurGame:findPlayerInfoByUin(uin);
	if briefInfo == nil then return end

	local onIcon = getglobal(this:GetName().."On");
	local offIcon = getglobal(this:GetName().."Off");
	local uva = getglobal(this:GetName().."Playing");

	if onIcon:IsShown() then
		if GVoiceMgr:forbidMemberVoice(briefInfo.GVmemberid, true) then
			onIcon:Hide();
			offIcon:Show();
			uva:Hide();
		end
	else
		if GVoiceMgr:forbidMemberVoice(briefInfo.GVmemberid, false) then
			onIcon:Show();
			offIcon:Hide();
		end
	end
end

--更多操作选项
function RoomUIPlayerMoreOptionBtn_OnClick()
	local briefInfo
	local uin = this:GetParentFrame():GetClientID();
	if uin == AccountManager:getUin() then
		briefInfo = ClientCurGame:getPlayerBriefInfo(-1);
	else
		briefInfo = ClientCurGame:findPlayerInfoByUin(uin);
	end
	if briefInfo then
		if RoomInteractiveData.curHightlightName ~= "" then
			getglobal(RoomInteractiveData.curHightlightName):Hide();
		end

		local name = this:GetParentFrame():GetParent().."HightLight";
		RoomInteractiveData.curHightlightName = name;
		RoomInteractiveData.curOptionFuncBriefInfo = briefInfo;
		getglobal(name):Show();

		UpdateFuncOptionFrame(briefInfo, this:GetParent());
		if not getglobal("RoomUIFrameFuncOption"):IsShown() then
			getglobal("RoomUIFrameFuncOption"):Show();
		end
	end
end

--踢人
function RoomUIPlayerKickBtn_OnClick()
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

--房间权限
function RoomUIPlayerUnLockLimitBtn_OnClick()
	local uin = this:GetClientUserData(0);
	local permits = PermitsMgr:getPlayerPermits(uin);
	if not hasbit(permits, bit(1)) then
		permits = setbit(permits, bit(1));
		PermitsMgr:setPlayerPermits(uin, permits);
		this:Hide();
		getglobal(this:GetParent().."LockLimitBtn"):Show();
		PermitsMgr:sendPermitMsg(uin);
	end
end

function RoomUIPlayerLockLimitBtn_OnClick()
	local uin = this:GetClientUserData(0);
	local permits = PermitsMgr:getPlayerPermits(uin);
	local uin = this:GetClientUserData(0);
	if hasbit(permits, bit(1)) then
		permits = clearbit(permits, bit(1));
		PermitsMgr:setPlayerPermits(uin, permits);
		this:Hide();
		getglobal(this:GetParent().."UnLockLimitBtn"):Show();
		PermitsMgr:sendPermitMsg(uin);
	end
end

--加人
function RoomUIPlayerAddFriend_OnClick()
	local index = this:GetClientUserData(0);
	if index > 0 then
		local briefInfo = ClientCurGame:getPlayerBriefInfo(index-1);
		if briefInfo == nil then
			return;
		end
		local uin = briefInfo.uin;

		if friendservice and friendservice.enabled then
			if GetFriendDataByUin(uin)~=nil then
				ShowGameTips(GetS(38), 3);
				return;
			end
			if #friendservice.myfriends >= MaxFriends then
				ShowGameTips(GetS(39), 3);
				return;
			end

			AddUinAsFriend(uin);
		else
			if IsBuddy(uin) then
				ShowGameTips(GetS(38), 3);
				return;
			end
			if BuddyManager:getBuddyNum() >= FRIEND_NUM_MAX-1 then
				ShowGameTips(GetS(39), 3);
				return;
			end
			if BuddyManager:requestBuddyAttention(uin) then
				getglobal("LoadLoopFrame"):Show();
			end
		end
	else
		ShowGameTips(GetS(41), 3);
	end
end

------------------------------------------RoomUIFrameFuncOption------------------------------------
function IsNationalVoice()
	return GVoiceMgr:isNationalVoice();
end

function GVoiceInfoChange()
	if getglobal("RoomUIFrameFuncOption"):IsShown() and RoomInteractiveData.curOptionFuncBriefInfo and HasUIFrame(RoomInteractiveData.curHightlightName) then
		local parentName = getglobal(RoomInteractiveData.curHightlightName):GetParent().."Content";
		UpdateFuncOptionFrame(RoomInteractiveData.curOptionFuncBriefInfo, parentName);
	end
end

function UpdateFuncOptionFrame(briefInfo, parentName)
	--开启\屏蔽语音
	if GVoiceMgr:isJoinRoom() and ClientMgr:GVoiceEnable() and briefInfo.GVMicswitch == 1 and briefInfo.uin ~= AccountManager:getUin() then
		getglobal("RoomUIFrameFuncOptionVoiceSwitchBtnNormal"):SetGray(false);
		getglobal("RoomUIFrameFuncOptionVoiceSwitchBtn"):Enable();
		local onIcon = getglobal(parentName.."ForbidSpeakerBtnOn");
		if onIcon:IsShown() then
			getglobal("RoomUIFrameFuncOptionVoiceSwitchBtnNormal"):SetTexUV("szjm_btn_hongse02");
			getglobal("RoomUIFrameFuncOptionVoiceSwitchBtnPushedBG"):SetTexUV("szjm_btn_hongse02");
			getglobal("RoomUIFrameFuncOptionVoiceSwitchBtnName"):SetText(GetS(1176));

			--getglobal(parentName.."ForbidSpeakerBtnPlaying")
		else
			getglobal("RoomUIFrameFuncOptionVoiceSwitchBtnNormal"):SetTexUV("szjm_btn_hdyx");
			getglobal("RoomUIFrameFuncOptionVoiceSwitchBtnPushedBG"):SetTexUV("szjm_btn_hdyx");
			getglobal("RoomUIFrameFuncOptionVoiceSwitchBtnName"):SetText(GetS(1177));
		end
	else
		getglobal("RoomUIFrameFuncOptionVoiceSwitchBtnNormal"):SetGray(true);
		getglobal("RoomUIFrameFuncOptionVoiceSwitchBtn"):Disable();
	end

	--设置国战语音权限
	print("kekeke briefInfo.GVmemberid", briefInfo.GVmemberid);
	if IsRoomOwner() and IsNationalVoice() and briefInfo.GVmemberid >= 0 and briefInfo.uin ~= AccountManager:getUin()then
		getglobal("RoomUIFrameFuncOptionVoicePermitBtnNormal"):SetGray(false);
		getglobal("RoomUIFrameFuncOptionVoicePermitBtn"):Enable();

		if briefInfo and briefInfo.GVmemberrole == 1 then		--国战语音有麦克风权限
			getglobal("RoomUIFrameFuncOptionVoicePermitBtnNormal"):SetTexUV("szjm_btn_hongse02");
			getglobal("RoomUIFrameFuncOptionVoicePermitBtnPushedBG"):SetTexUV("szjm_btn_hongse02");
			getglobal("RoomUIFrameFuncOptionVoicePermitBtnName"):SetText(GetS(1179));
		else
			getglobal("RoomUIFrameFuncOptionVoicePermitBtnNormal"):SetTexUV("szjm_btn_hdyx");
			getglobal("RoomUIFrameFuncOptionVoicePermitBtnPushedBG"):SetTexUV("szjm_btn_hdyx");
			getglobal("RoomUIFrameFuncOptionVoicePermitBtnName"):SetText(GetS(1178));
		end
	else
		getglobal("RoomUIFrameFuncOptionVoicePermitBtnNormal"):SetGray(true);
		getglobal("RoomUIFrameFuncOptionVoicePermitBtn"):Disable();
	end

	--设置房间权限
	if IsRoomOwner() and not CurWorld:ignoreSave() and briefInfo.uin ~= AccountManager:getUin()then
		getglobal("RoomUIFrameFuncOptionPermitSwitchBtnNormal"):SetGray(false);
		getglobal("RoomUIFrameFuncOptionPermitSwitchBtn"):Enable();

		local permits = PermitsMgr:getPlayerPermits(briefInfo.uin);
		if not hasbit(permits, bit(1)) then
			getglobal("RoomUIFrameFuncOptionPermitSwitchBtnNormal"):SetTexUV("szjm_btn_hongse02");
			getglobal("RoomUIFrameFuncOptionPermitSwitchBtnPushedBG"):SetTexUV("szjm_btn_hongse02");
			getglobal("RoomUIFrameFuncOptionPermitSwitchBtnName"):SetText(GetS(1180));
		else
			getglobal("RoomUIFrameFuncOptionPermitSwitchBtnNormal"):SetTexUV("szjm_btn_hdyx");
			getglobal("RoomUIFrameFuncOptionPermitSwitchBtnPushedBG"):SetTexUV("szjm_btn_hdyx");
			getglobal("RoomUIFrameFuncOptionPermitSwitchBtnName"):SetText(GetS(1181));
		end
	else
		getglobal("RoomUIFrameFuncOptionPermitSwitchBtnNormal"):SetGray(true);
		getglobal("RoomUIFrameFuncOptionPermitSwitchBtn"):Disable();
	end

	--调整队伍
	local teamNum = ClientCurGame:getNumTeam();
	if IsRoomOwner() and ClientCurGame:getGameStage() == 1 then	--准备阶段才能调整队伍
		getglobal("RoomUIFrameFuncOptionAdjustTeamBtnNormal"):SetGray(false);
		getglobal("RoomUIFrameFuncOptionAdjustTeamBtn"):Enable();
	else
		getglobal("RoomUIFrameFuncOptionAdjustTeamBtnNormal"):SetGray(true);
		getglobal("RoomUIFrameFuncOptionAdjustTeamBtn"):Disable();
	end

	--踢出房间
	if IsRoomOwner() and briefInfo.uin ~= AccountManager:getUin() then
		getglobal("RoomUIFrameFuncOptionKickBtnNormal"):SetGray(false);
		getglobal("RoomUIFrameFuncOptionKickBtn"):Enable();
	else
		getglobal("RoomUIFrameFuncOptionKickBtnNormal"):SetGray(true);
		getglobal("RoomUIFrameFuncOptionKickBtn"):Disable();
	end

	--黑名单
	if IsRoomOwner() and briefInfo.uin ~= AccountManager:getUin() then
		getglobal("RoomUIFrameFuncOptionAddBlackBtnNormal"):SetGray(false);
		getglobal("RoomUIFrameFuncOptionAddBlackBtn"):Enable();
	else
		getglobal("RoomUIFrameFuncOptionAddBlackBtnNormal"):SetGray(true);
		getglobal("RoomUIFrameFuncOptionAddBlackBtn"):Disable();
	end

	--举报
	if briefInfo.uin ~= AccountManager:getUin() then
		getglobal("RoomUIFrameFuncOptionReportBtnNormal"):SetGray(false);
		getglobal("RoomUIFrameFuncOptionReportBtn"):Enable();
	else
		getglobal("RoomUIFrameFuncOptionReportBtnNormal"):SetGray(true);
		getglobal("RoomUIFrameFuncOptionReportBtn"):Disable();
	end
end

function RoomUIFrameFuncOption_OnHide()
	RoomInteractiveData.curOptionFuncBriefInfo = nil;
	getglobal("RoomUIFrameFuncOptionAdjustTeamFrame"):Hide();
	if HasUIFrame(RoomInteractiveData.curHightlightName) then
		getglobal(RoomInteractiveData.curHightlightName):Hide();
		RoomInteractiveData.curHightlightName = "";
	end
end

function RoomUIFrameFuncOption_OnClick()
	getglobal("RoomUIFrameFuncOption"):Hide();
end

--查看信息
function RoomUIFrameFuncOptionWatchInfoBtn_OnClick()
	if RoomInteractiveData.curOptionFuncBriefInfo then
		SearchPlayerByUin(RoomInteractiveData.curOptionFuncBriefInfo.uin);
	end
end

--开启/屏蔽语音
function RoomUIFrameFuncOptionVoiceSwitchBtn_OnClick()
	if RoomInteractiveData.curOptionFuncBriefInfo and HasUIFrame(RoomInteractiveData.curHightlightName) then
		local parentName = getglobal(RoomInteractiveData.curHightlightName):GetParent().."Content";
		print("kekeke parentName:", parentName, RoomInteractiveData.curHightlightName);
		local onIcon = getglobal(parentName.."ForbidSpeakerBtnOn");
		local offIcon = getglobal(parentName.."ForbidSpeakerBtnOff");
		local uva = getglobal(parentName.."ForbidSpeakerBtnPlaying");

		if onIcon:IsShown() then
			if GVoiceMgr:forbidMemberVoice(RoomInteractiveData.curOptionFuncBriefInfo.GVmemberid, true) then
				onIcon:Hide();
				offIcon:Show();
				uva:Show();
			end
		else
			if GVoiceMgr:forbidMemberVoice(RoomInteractiveData.curOptionFuncBriefInfo.GVmemberid, false) then
				onIcon:Show();
				offIcon:Hide();
			end
		end

		UpdateFuncOptionFrame(RoomInteractiveData.curOptionFuncBriefInfo, parentName);
	end
end

--语音权限
function RoomUIFrameFuncOptionVoicePermitBtn_OnClick()
	if RoomInteractiveData.curOptionFuncBriefInfo then
		threadpool:work(function ()
			getglobal("LoadLoopFrame3"):Show();
			local voiceRole = 1;
			if RoomInteractiveData.curOptionFuncBriefInfo.GVmemberrole == 1 then
				voiceRole = 2;
			end

			GVoiceMgr:sendToClientChangeRole(RoomInteractiveData.curOptionFuncBriefInfo.uin, voiceRole);

			RoomInteractiveData.waitChangeRoleResult = true;
			local index = 0;
			for i=1, 6 do							--等结果
				if not RoomInteractiveData.waitChangeRoleResult then
					break;
				end

				index = index + 1;
				threadpool:wait(0.5);
			end

			getglobal("LoadLoopFrame3"):Hide();

			if index == 6 then	--超时
				RoomInteractiveData.waitChangeRoleResult = false;
				ShowGameTips(GetS(3752), 3);
			end
		end);
	end
end

function RespGVChangeRole(result)
	if result == 0 then
		if getglobal("RoomUIFrameFuncOption"):IsShown() and RoomInteractiveData.curOptionFuncBriefInfo and HasUIFrame(RoomInteractiveData.curHightlightName) then
			local parentName = getglobal(RoomInteractiveData.curHightlightName):GetParent().."Content";
			UpdateFuncOptionFrame(RoomInteractiveData.curOptionFuncBriefInfo, parentName);
		end

	else
		if RoomInteractiveData.waitChangeRoleResult then
			ShowGameTips(GetS(1206, result), 3);
		end
	end

	RoomInteractiveData.waitChangeRoleResult = false;
end

--权限开关
function RoomUIFrameFuncOptionPermitSwitchBtn_OnClick()
	if RoomInteractiveData.curOptionFuncBriefInfo then
		local uin = RoomInteractiveData.curOptionFuncBriefInfo.uin;
		local permits = PermitsMgr:getPlayerPermits(uin);
		local text;
		if not hasbit(permits, bit(1)) then
			permits = setbit(permits, bit(1));
			text = GetS(1224);
		else
			permits = clearbit(permits, bit(1));
			text = GetS(1225);
		end

		PermitsMgr:setPlayerPermits(uin, permits);
		PermitsMgr:sendPermitMsg(uin);
		ClientCurGame:sendChat(text, 1, uin);

		if HasUIFrame(RoomInteractiveData.curHightlightName) then
			local parentName = getglobal(RoomInteractiveData.curHightlightName):GetParentFrame():GetParent();
			UpdateFuncOptionFrame(RoomInteractiveData.curOptionFuncBriefInfo, parentName);
		end
	end
end

--调整队伍面板
function RoomUIFrameFuncOptionAdjustTeamBtn_OnClick()
	UpdateAdjustTeamFrame();
	getglobal("RoomUIFrameFuncOptionAdjustTeamFrame"):Show();
end

--踢出房间
function RoomUIFrameFuncOptionKickBtn_OnClick()
	if IsRoomOwner() and RoomInteractiveData.curOptionFuncBriefInfo then 	--主机才能踢人
		MessageBox(5, GetS(446, RoomInteractiveData.curOptionFuncBriefInfo.nickname));
		getglobal("MessageBoxFrame"):SetClientUserData(0, RoomInteractiveData.curOptionFuncBriefInfo.uin);
		getglobal("MessageBoxFrame"):SetClientString( "房间踢人" );
	else
		ShowGameTips(GetS(448), 3);
	end
end

--LLDO:举报
function RoomUIFrameFuncOptionReport_OnClick()
	SetReportOptionFrame("game", RoomInteractiveData.curOptionFuncBriefInfo.uin, RoomInteractiveData.curOptionFuncBriefInfo.nickname);
end

-------------------------------------------AdjustTeamFrame----------------------------------------
function CalcAllTeamPlayerNum()
	for i=1, RoomInteractiveData.maxTeamNum do
		RoomInteractiveData.teamData[i].num = 0;
	end
	RoomInteractiveData.teamData[999].num = 0;

	local num = ClientCurGame:getNumPlayerBriefInfo();
	for i=1, num do
		local briefInfo = ClientCurGame:getPlayerBriefInfo(i-1);
		if briefInfo and briefInfo.teamid > 0 then
			RoomInteractiveData.teamData[briefInfo.teamid].num = RoomInteractiveData.teamData[briefInfo.teamid].num + 1;
		end
	end

	local myBriefInfo = ClientCurGame:getPlayerBriefInfo(-1);	--自己
	if myBriefInfo ~= nil and myBriefInfo.teamid > 0 then
		RoomInteractiveData.teamData[myBriefInfo.teamid].num = RoomInteractiveData.teamData[myBriefInfo.teamid].num + 1;
	end
end

function UpdateAdjustTeamFrame()
	CalcAllTeamPlayerNum();

	local teamNum = ClientCurGame:getNumTeam();
	local maxTeamPlayerNum = math.ceil(ClientCurGame:getMaxPlayerNum()/teamNum);
	for i=1, RoomInteractiveData.maxTeamNum do
		local teamUI = getglobal("AdjustTeamBtn"..i);
		if i <= teamNum then
			teamUI:Show();
			if RoomInteractiveData.curOptionFuncBriefInfo and RoomInteractiveData.curOptionFuncBriefInfo.teamid == i then
				getglobal("AdjustTeamBtn"..i.."Bkg"):SetColor(50, 220, 100, 180);
			else
				getglobal("AdjustTeamBtn"..i.."Bkg"):SetColor(255, 255, 255, 255);
			end

			local color = "#c46d441";

			local t_data = RoomInteractiveData.teamData[i];
			if t_data then
				if t_data.num >= maxTeamPlayerNum then
					color = "#cff523b";
				end

				local text = GetS(t_data.nameSID)..color.."  ("..t_data.num..")#n";
				getglobal("AdjustTeamBtn"..i.."Name"):SetText(text);
			end
		else
			teamUI:Hide();
		end
	end
	Log('UpdateAdjustTeamFrame');
	--设置玩家
	if teamNum == 0 then
		local briefnum = ClientCurGame:getNumPlayerBriefInfo() + 1;
		if ClientCurGame:getHaveJudge() then
			briefnum = briefnum - 1;
		end
		local t_data = RoomInteractiveData.teamData[998];
		local teamUI = getglobal("AdjustTeamBtn998");
		teamUI:Show();
		getglobal("AdjustTeamBtn998Bkg"):SetColor(255, 255, 255, 255);
		local color = "#c46d441";
		local text = GetS(t_data.nameSID)..color.."  ("..briefnum..")#n";
		getglobal("AdjustTeamBtn998Name"):SetText(text);
		teamUI:SetPoint("top", "RoomUIFrameFuncOptionAdjustTeamFrame", "top", 0, 14+(teamNum)*54);
		teamNum = 1;
	else
		local teamUI = getglobal("AdjustTeamBtn998");
		teamUI:Hide();
	end
	--设置裁判
	local t_data = RoomInteractiveData.teamData[999];
	local teamUI = getglobal("AdjustTeamBtn999");
	teamUI:Show();
	local color = "#c46d441";
	local judge_num = 0;
	if ClientCurGame:getHaveJudge() then
		getglobal("AdjustTeamBtn999Bkg"):SetColor(50, 220, 100, 180);
		judge_num = 1;
		color = "#cff523b";
	else
		getglobal("AdjustTeamBtn999Bkg"):SetColor(255, 255, 255, 255);
	end	
	local text = GetS(t_data.nameSID)..color.."  ("..judge_num..")#n";
	getglobal("AdjustTeamBtn999Name"):SetText(text);
	teamUI:SetPoint("top", "RoomUIFrameFuncOptionAdjustTeamFrame", "top", 0, 14+(teamNum)*54);
end

--调整队伍
function AdjustTeamBtn_OnClick()
	local teamId = this:GetClientID();
	if teamId > 0 and RoomInteractiveData.curOptionFuncBriefInfo and ClientCurGame:getGameStage() == 1 then
		if teamId == 998 then
			teamId = 0;
		end
		if ClientCurGame:changePlayerTeam(RoomInteractiveData.curOptionFuncBriefInfo.uin, teamId) then

		end
	end
end
------------------------------------------RoomUIFrameSet-------------------------------------------
function RoomUIFrameSet_OnShow()
--	local setTitle 				= getglobal("RoomUIFrameSetTitle");
	local modeSwitch			= getglobal("RoomPermissionModeSwitch");
	local disableItemSwitch		= getglobal("RoomDisableItemSwitch");
	local banAttackSwitch		= getglobal("RoomBanAttackSwitch");
	local RandSpawnModeSwitch 	= getglobal("RandSpawnModeSwitch");
	local RoomBlacklistView 	= getglobal("RoomBlacklistView");

	local randSpawnFrame 		= getglobal("RoomUIFrameSetOptionRandSpawn");
	local roomVoiceFrame		= getglobal("RoomUIFrameSetOptionRoomVoice");
	

	local createMode = false;
	if ClientCurGame:isInGame() and CurWorld:isGodMode() then    --LLTODO:如果在游戏中, 且是创造模式
		createMode = true;
	end

	if IsRoomOwner() then
--		setTitle:SetText(GetS(869));
		modeSwitch:Show();
		disableItemSwitch:Show();
		banAttackSwitch:Show();
		RandSpawnModeSwitch:Show();
		RoomBlacklistView:Show();
		UpdateOwnerPermissionModeInfo();
		UpdateOwnerDisableItemInfo();
		UpdateOwnerBanAttackInfo();
		UpdateOwnerRandSpawnModeInfo();
	else
--		setTitle:SetText(GetS(870));
		modeSwitch:Hide();
		disableItemSwitch:Hide();
		banAttackSwitch:Hide();
		RandSpawnModeSwitch:Hide();
		RoomBlacklistView:Hide()
		UpdateOwnerRandSpawnModeInfo();
		UpdateMemberSetInfo();
	end

	if GVoiceMgr:isInit() and ClientMgr:GVoiceEnable() then
		roomVoiceFrame:Show();
	else
		roomVoiceFrame:Show();
	end

	 if createMode then
		print("kekeke randSpawnFrame Hide");
		randSpawnFrame:Hide();
		roomVoiceFrame:SetPoint("top", "RoomUIFrameSetOptionBanAttack", "bottom", 0, 10);
	 else
		print("kekeke randSpawnFrame Show");
		randSpawnFrame:Show();
		roomVoiceFrame:SetPoint("top", "RoomUIFrameSetOptionRandSpawn", "bottom", 0, 10);
	 end

	UpdateRoomSetVoiceInfo()
end

function UpdatePermissionModeSwitchState(state)
	if state == 0 then
		PermitsMgr:setGuestMode(false);
	else
		PermitsMgr:setGuestMode(true);
	end
	UpdateOwnerPermissionModeInfo();
	SetAllPlayerPermits(state);
	PermitsMgr:sendPermitMsg(0)
	if CurWorld:ignoreSave() then
		ShowGameTips(GetS(4969));
	end
end

function SetAllPlayerPermits(state)
	local num = ClientCurGame:getNumPlayerBriefInfo();
	for i=1, RoomInteractiveData.maxPlayerNum do
		local player = getglobal("MultiPlayerInfoInfoInfoPlayer"..i);
		if i <= num then
			local briefInfo = ClientCurGame:getPlayerBriefInfo(i-1);
			PermitsMgr:setPlayerPermits(briefInfo.uin, state);
		end
	end
end

function UpdateOwnerPermissionModeInfo()
	local modeName 	= getglobal("RoomUIFrameSetOptionRoomPermitsName");
	local state;
	if not PermitsMgr:getGuestMode() then	--自由
		modeName:SetText(GetS(871));
		state = 0;
	else						--游客
		modeName:SetText(GetS(872));
		state = 1;
	end

	SetSwitchBtnState("RoomPermissionModeSwitch", state);
end

function UpdateDisableItemSwitchState(state)
	if state == 0 then
		PermitsMgr:setBanDangerMode(false);
	else
		PermitsMgr:setBanDangerMode(true);
	end
	UpdateOwnerDisableItemInfo();
	SetAllDisableItemPermits(PermitsMgr:getBanDangerMode());
	PermitsMgr:sendPermitMsg(0);
	ShortCutFrame_UpdateAllGrids();

	if CurWorld:ignoreSave() then
		ShowGameTips(GetS(4969));
	end
end

function SetAllDisableItemPermits(state)
	for i=1, #(g_DangerItemsForBan) do
		PermitsMgr:banItem(g_DangerItemsForBan[i], state);
	end
end

function UpdateOwnerDisableItemInfo()
	local disableItemName 	= getglobal("RoomUIFrameSetOptionDisableItemName");

	local state;
	if not PermitsMgr:getBanDangerMode() then	--不禁用
		disableItemName:SetText(GetS(873));
		state = 0;
	else						--禁用危险物品
		disableItemName:SetText(GetS(874));
		state = 1;
	end


	SetSwitchBtnState("RoomDisableItemSwitch", state);
end

function isguest(permit)
	return hasbit(permit, bit(1));
end

function UpdateOwnerBanAttackInfo()
	Log("kekeke UpdateOwnerBanAttackInfo");

	local banAttackName 	= getglobal("RoomUIFrameSetOptionBanAttackName");
	local state;
	if not PermitsMgr:getBanAttackMode() then	--不禁用
		banAttackName:SetText(GetS(963));
		state = 0;
	else										--禁用
		banAttackName:SetText(GetS(962));
		state = 1;
	end

	SetSwitchBtnState("RoomBanAttackSwitch", state);
end

function UpdateBanAttackSwitchState(state)
	if state == 0 then
		PermitsMgr:setBanAttackMode(false);
	else
		PermitsMgr:setBanAttackMode(true);
	end
	UpdateOwnerBanAttackInfo();
	PermitsMgr:sendPermitMsg(0);

	if CurWorld:ignoreSave() then
		ShowGameTips(GetS(4969));
	end
end

function UpdateOwnerRandSpawnModeInfo()
	Log("kekeke UpdateOwnerBanAttackInfo");

	local randSpawnName 	= getglobal("RoomUIFrameSetOptionRandSpawnName");
	local state;
	if not PermitsMgr:getRandSpawnMode() then	--不禁用
		randSpawnName:SetText(GetS(6125));
		state = 0;
	else										--禁用
		randSpawnName:SetText(GetS(6124));
		state = 1;
	end

	SetSwitchBtnState("RandSpawnModeSwitch", state);
end

function UpdateOwnerRandSpawnModeState(state)
	if state == 0 then
		PermitsMgr:setRandSpawnMode(false);
	else
		PermitsMgr:setRandSpawnMode(true);
	end
	UpdateOwnerRandSpawnModeInfo();
	PermitsMgr:sendPermitMsg(0);

	if CurWorld:ignoreSave() then
		ShowGameTips(GetS(4969));
	end
end

function UpdateRoomSetVoiceInfo()
	Log("kekeke UpdateRoomSetVoiceInfo");

	local voiceSwitch 		= getglobal("RoomVoiceSwitch");
	local voiceSwitchBkg	= getglobal("RoomVoiceSwitchBkg");
	local voiceSwitchPoint	= getglobal("RoomVoiceSwitchPoint");
	local voiceName			= getglobal("RoomUIFrameSetOptionRoomVoiceName");
	local roomBlacklistFrame= getglobal("RoomUIFrameSetOptionBlacklist");

	local micFrame			= getglobal("RoomUIFrameSetOptionMic");
	local speakerFrame			= getglobal("RoomUIFrameSetOptionSpeaker");

	local state;
	if GVoiceMgr:isJoinRoom() and ClientMgr:GVoiceEnable() then	--已经加入了语音房间
	--	voiceName:SetText(GetS(6125));
		voiceSwitch:Disable();
		voiceSwitchBkg:SetGray(true);
		voiceSwitchPoint:SetGray(true);

		micFrame:Show();
		speakerFrame:Show();
		roomBlacklistFrame:SetPoint("top", "RoomUIFrameSetOptionSpeaker", "bottom", 0, 10);


		SetSwitchBtnState("MicSwitch", ClientMgr:getGameData("micswitch"));
		SetSwitchBtnState("SpeakerSwitch", ClientMgr:getGameData("speakerswitch"));

		state = 1;

		if IsNationalVoice() then
			voiceName:SetText(GetS(1208));
		else
			voiceName:SetText(GetS(1188));
		end
	else														--还没加入语音房间
		voiceName:SetText(GetS(1209));
		voiceSwitch:Enable();
		voiceSwitchBkg:SetGray(false);
		voiceSwitchPoint:SetGray(false);

		micFrame:Show();
		speakerFrame:Show();
		roomBlacklistFrame:SetPoint("top", "RoomUIFrameSetOptionRoomVoice", "bottom", 0, 10);

		state = 0;
	end

	SetSwitchBtnState("RoomVoiceSwitch", state);

	--LLDO:13岁保护模式
	local MicSwitchBkg	= getglobal("MicSwitchBkg");
	local MicSwitchPoint	= getglobal("MicSwitchPoint");
	if IsProtectMode() then
		Log("ProtectMode: MicSwitch, SetGray!!!");
		MicSwitchBkg:SetGray(true);
		MicSwitchPoint:SetGray(true);
		SetSwitchBtnState("MicSwitch", false);
	else
		MicSwitchBkg:SetGray(false);
		MicSwitchPoint:SetGray(false);
	end
end

function UpdateRoomVoiceState(state)
	print("kekeke UpdateRoomVoiceState", state);
	if state == 1 then
		GVoiceJoinRoomBtn_OnClick();
	end
end

function UpdateRoomMicState(state)
	Log("UpdateRoomMicState:");

	--LLDO:13岁保护模式特殊处理
	if IsProtectMode() then
		--房间语音开关不可用, 点击飘字
		Log("UpdateRoomMicState: MicSwitch, OnClick!!!");
		SetSwitchBtnState("MicSwitch", false);

		ShowGameTips(GetS(20211), 3);
		return;
	end

	if GVoiceMicSwitch() then
		SetSwitchBtnState("MicSwitch", ClientMgr:getGameData("micswitch"));
	end
end

function UpdateRoomSpeakerState(state)
	if GVoiceSpeakerSwitch() then
		SetSwitchBtnState("SpeakerSwitch", ClientMgr:getGameData("speakerswitch"));
	end
end

function UpdateMemberSetInfo()
	local roomPermitsName	= getglobal("RoomUIFrameSetOptionRoomPermitsName");
	local disableItemName 	= getglobal("RoomUIFrameSetOptionDisableItemName");
	local banAttackName 	= getglobal("RoomUIFrameSetOptionBanAttackName");
	local randSpawnName 	= getglobal("RoomUIFrameSetOptionRandSpawnName");

	--权限
	local permit = PermitsMgr:getPlayerPermits(AccountManager:getUin());
	if not PermitsMgr:getGuestMode() then
--	if not isguest(permit) then
		roomPermitsName:SetText(GetS(871));  --自由
	else
		roomPermitsName:SetText(GetS(872));  --游客
	end
	--危险物品
	if not PermitsMgr:getBanDangerMode() then
		disableItemName:SetText(GetS(873));
	else
		disableItemName:SetText(GetS(874));
	end
	--禁止玩家间攻击
	if not PermitsMgr:getBanAttackMode() then
		banAttackName:SetText(GetS(963));
	else
		banAttackName:SetText(GetS(962));
	end
	--随机出生点
	if not PermitsMgr:getRandSpawnMode() then	--不随机
		randSpawnName:SetText(GetS(6125));
		state = 0;
	else										--随机
		randSpawnName:SetText(GetS(6124));
		state = 1;
	end
end

function RoomPermitsTipsBtn_OnClick()
	RoomUIFrameSetTips(1191, this:GetName());
end

function DisableItemTipsBtn_OnClick()
	RoomUIFrameSetTips(1192, this:GetName());
end

function BanAttackTipsBtn_OnClick()
	RoomUIFrameSetTips(1193, this:GetName());
end

function RandSpawnTipsBtn_OnClick()
	RoomUIFrameSetTips(1194, this:GetName());
end

function RoomUIFrameSetTips(sId, btnName)
	getglobal("RoomUIFrameSetTipsText"):SetText(GetS(sId), 247, 227, 166)
	local height = getglobal("RoomUIFrameSetTipsText"):GetTotalHeight() / UIFrameMgr:GetScreenScaleY();

	getglobal("RoomUIFrameSetTipsBkg"):SetPoint("topright", btnName, "topleft", -20, 0)
	getglobal("RoomUIFrameSetTipsBkg"):SetHeight(height+24);
	getglobal("RoomUIFrameSetTips"):Show();
end

function RoomUIFrameSetTips_OnClick()
	getglobal("RoomUIFrameSetTips"):Hide();
end
----------------------------------------RoomUIFrameCenter-------------------------------------------
function RoomUIFrameCenter_OnLoad()
	this:RegisterEvent("GE_UPDATE_CHATMSG");
end



function RoomUIFrameCenter_OnEvent()
	if arg1 == "GE_UPDATE_CHATMSG" then
		Log("RoomUIFrameCenter_OnEvent");

		local ge = GameEventQue:getCurEvent();

		local chattype = ge.body.chat.chattype;
		local speaker = ge.body.chat.speaker;
		local content = ge.body.chat.content;
		local uin = ge.body.chat.uin;
		local language = ge.body.chat.language;

		local t_tanslate={};
		if content ~= "" and (chattype==0 or chattype==1) then
			content = DefMgr:filterString(content);	--过滤敏感词
			if chattype == 0 then
				if speaker == "" or uin == AccountManager:getUin() then
					local nickName = AccountManager:getNickName();
					local sp = AccountManager:getBlueVipIconStr(AccountManager:getUin())..nickName..getSpectatorIconStr(uin);
					AddRoomChat({type='own_msg', content=content, speaker=sp, uin=uin, id=RoomInteractiveData.msgId});
				else
					if string.sub(content, 1, 6) == "@audio" then return end

					local msgType = 'other_msg';
					if AccountManager:getNickName() == speaker or uin == AccountManager:getUin()then
						msgType = 'own_msg';
					end

					local sp = speaker;
					if uin ~= 0 then
						sp = AccountManager:getBlueVipIconStr(uin)..sp..getSpectatorIconStr(uin);
					end
					
					if if_open_google_translate_room(ClientCurGame:getHostUin()) and language ~= get_game_lang() then
						local transText,srcLang = Google_Language_Translate(content,get_game_lang_str());
						if transText ~= "" then
							t_tanslate.translatedText = transText;
							t_tanslate.translateSrc = srcLang;
							t_tanslate.IsTranslated = true;

							AddRoomChat({type=msgType, content=content, speaker=sp, uin=uin, id=RoomInteractiveData.msgId,translateText=transText,translateSrc=srcLang,IsTranslated=true});
						else
							ShowGameTips(GetS(2037),3);
							AddRoomChat({type=msgType, content=content, speaker=sp, uin=uin, id=RoomInteractiveData.msgId});
						end
					else
						AddRoomChat({type=msgType, content=content, speaker=sp, uin=uin, id=RoomInteractiveData.msgId});
					end
				end
			else
				local text = content;
				AddRoomChat({type='sys_msg', content=text, id=RoomInteractiveData.msgId});
			end
		end
		ChatContentFrameEvent(t_tanslate,chattype,speaker,content);
	end

end



function AddRoomChat(chatMsg)
	Log("add room chat ");
	local curTime = AccountManager:getSvrTime();
	local hour = os.date("%H", curTime);
	local minute = os.date("%M", curTime);

	if curTime - RoomInteractiveData.lastMsgTime > 3600 then
		local text = hour..":"..minute;
		RoomInteractiveData.msgId = RoomInteractiveData.msgId + 1;
		table.insert(RoomInteractiveData.chatMsg, {type='sys_msg', content=text, id=RoomInteractiveData.msgId});
	end
	RoomInteractiveData.lastMsgTime = curTime;

	RoomInteractiveData.msgId = RoomInteractiveData.msgId + 1;
	table.insert(RoomInteractiveData.chatMsg, chatMsg);

	--超出最大消息数量的，移除最早的消息
	for i=RoomInteractiveData.maxMsg+1, #(RoomInteractiveData.chatMsg) do
		table.remove(RoomInteractiveData.chatMsg, 1);
	end

	UpdateRoomChat();
end

function RoomCharMsgTemplateHead_OnClick()

end

--拒绝权限申请
function RoomChatMsgTemplatePermitsRefuseBtn_OnClick()
	local uin = this:GetParentFrame():GetClientID();
	print("kekeke RoomCharMsgTemplatePermitsRefuseBtn_OnClick:", uin);

	if uin > 1 then
		ClientCurGame:replyApplyPermits(uin, 0);

		local t_msgInfos = RoomInteractiveData.FindPermitsMsgInfosByUin(uin);
		for i=1, #t_msgInfos do
			t_msgInfos[i].result = 'refuse';
		end

		if #t_msgInfos > 0 then
			UpdateRoomChat();
		end
	end
end

--同意权限申请
function RoomChatMsgTemplatePermitsAgreeBtn_OnClick()
	local uin = this:GetParentFrame():GetClientID();

	if uin > 1 then
		local permits = clearbit(PermitsMgr:getPlayerPermits(uin), bit(1));
		PermitsMgr:setPlayerPermits(uin, permits);
		PermitsMgr:sendPermitMsg(uin);
		ClientCurGame:replyApplyPermits(uin, 1);

		local t_msgInfos = RoomInteractiveData.FindPermitsMsgInfosByUin(uin);
		for i=1, #t_msgInfos do
			t_msgInfos[i].result = 'agree';
		end

		if #t_msgInfos > 0 then
			UpdateRoomChat();
		end
	end
end

function UpdateRoomChat()
	local height = 0;
	for i=1, RoomInteractiveData.maxMsg do
		local msgUI = getglobal("RoomChatBoxMsg"..i);
		if i <= #RoomInteractiveData.chatMsg then
			msgUI:Show();
			local sysMsgUI 		= getglobal("RoomChatBoxMsg"..i.."SystemMsg");
			local normalMsgUI 	= getglobal("RoomChatBoxMsg"..i.."NormalMsg");

			msgUI:SetPoint("top", "RoomChatBoxPlane", "top", 0, height)
			local msg = RoomInteractiveData.chatMsg[i];

			if msg.type == 'sys_msg' then	--系统消息
				sysMsgUI:Show();
				normalMsgUI:Hide();

				local textWidth = getglobal(sysMsgUI:GetName().."Text"):GetTextExtentWidth(msg.content);

				local width = getglobal(sysMsgUI:GetName().."Text"):GetTextExtentWidth(msg.content) / UIFrameMgr:GetScreenScaleX() + 30;

				width = width > 600 and 600 or width;
				getglobal(sysMsgUI:GetName()):SetSize(width, 28);

				getglobal(sysMsgUI:GetName().."Text"):SetText(msg.content);
				msgUI:SetSize(610, 28);
				height = height + 40;
			else
				sysMsgUI:Hide();
				normalMsgUI:Show();

				local headUI 	= getglobal(normalMsgUI:GetName().."Head");
				local headIcon 	= getglobal(normalMsgUI:GetName().."HeadIcon");
				local bkg		= getglobal(normalMsgUI:GetName().."Bkg");
				local arrow		= getglobal(normalMsgUI:GetName().."Arrow");
				local textUI 	= getglobal(normalMsgUI:GetName().."Text");
				local speakerUI	= getglobal(normalMsgUI:GetName().."Speaker");
				local permitsUI	= getglobal(normalMsgUI:GetName().."Permits");
				local SpectatorIcon = getglobal(normalMsgUI:GetName().."HeadSpectatorIcon");
				
				if msg.uin then
					local briefInfo = nil;
					if msg.type == 'own_msg' then 
						briefInfo = ClientCurGame.getPlayerBriefInfo and ClientCurGame:getPlayerBriefInfo(-1);
					else
						briefInfo = ClientCurGame.getPlayerBriefInfo and ClientCurGame:findPlayerInfoByUin(msg.uin);
					end
					if briefInfo and briefInfo.inSpectator == 1 then
						if briefInfo.teamid ~= 999 then
							headIcon:SetGray(true);	
							SpectatorIcon:SetTexUV('tlwrq_icon01');
						else
							headIcon:SetGray(false);	
							SpectatorIcon:SetTexUV('tlwrq_icon02');
						end
						SpectatorIcon:Show();
					else
						headIcon:SetGray(false);	
						SpectatorIcon:Hide();
					end
				end

				local msgUIHeight = 0;
				if msg.type == 'permits_msg' then
					permitsUI:SetClientID(msg.uin);

					permitsUI:Show();
					textUI:Hide();

					headUI:SetPoint("topleft", normalMsgUI:GetName(),"topleft", 0, 0);
					bkg:SetPoint("topleft", normalMsgUI:GetName(), "topleft", 105, 30);
					bkg:SetSize(500, 60);
					arrow:SetTexUV("fjxx_jiantou01");
					arrow:SetPoint("topleft", bkg:GetName(), "topleft", -14, 13)
					speakerUI:SetText(msg.speaker, 118, 90, 62);
					speakerUI:Show();

					msgUIHeight = 100;
					if msg.uin then
						local briefInfo = ClientCurGame:findPlayerInfoByUin(msg.uin);
						if briefInfo then
							headIcon:SetTexture("ui/roleicons/"..GetHeadIconIndex(briefInfo.model, briefInfo.skinid)..".png");
						end
					end

					bkg:ChangeTextureTemplate("TexTemplate_fjxx_diban04");

					local permitsIcon 	= getglobal(permitsUI:GetName().."Icon");
					local agreeBtn 		= getglobal(permitsUI:GetName().."AgreeBtn");
					local refuseBtn 	= getglobal(permitsUI:GetName().."RefuseBtn");
					local resultText 	= getglobal(permitsUI:GetName().."Result");
					if msg.result then
						agreeBtn:Hide();
						refuseBtn:Hide();
						resultText:Show();
						if msg.result == 'agree' then	--同意
							resultText:SetText("#c309d12"..GetS(1185).."#n");
							permitsIcon:SetTexUV("fjxx_icon07");
						elseif msg.result == 'refuse' then	--拒绝
							resultText:SetText("#ce33141"..GetS(1186).."#n");
							permitsIcon:SetTexUV("fjxx_icon08");
						end
					else
						agreeBtn:Show();
						refuseBtn:Show();
						resultText:Hide();
						permitsIcon:SetTexUV("fjxx_icon06");
					end
				else
					textUI:Show();
					permitsUI:Hide();

					if msg.type == 'own_msg' then		--自己说话
						headUI:SetPoint("topright", normalMsgUI:GetName(),"topright", 0, 0);
						bkg:SetPoint("topright", normalMsgUI:GetName(), "topright", -105, 10);
						arrow:SetTexUV("fjxx_jiantou02");
						arrow:SetPoint("topright", bkg:GetName(), "topright", 14, 13);
						speakerUI:Hide();
						msgUIHeight = 10;

						local index = GetHeadIconIndex();
						headIcon:SetTexture("ui/roleicons/"..index..".png");
						bkg:ChangeTextureTemplate("TexTemplate_fjxx_diban05");
					elseif msg.type == 'other_msg' then	--别人说话
						headUI:SetPoint("topleft", normalMsgUI:GetName(),"topleft", 0, 0);
						bkg:SetPoint("topleft", normalMsgUI:GetName(), "topleft", 105, 30);
						arrow:SetTexUV("fjxx_jiantou01");
						arrow:SetPoint("topleft", bkg:GetName(), "topleft", -14, 13);

						speakerUI:SetText(msg.speaker, 118, 90, 62);
						speakerUI:Show();
						msgUIHeight = 30;
						if msg.uin and ClientCurGame.findPlayerInfoByUin then
							local briefInfo = ClientCurGame:findPlayerInfoByUin(msg.uin);
							if briefInfo then
								headIcon:SetTexture("ui/roleicons/"..GetHeadIconIndex(briefInfo.model, briefInfo.skinid)..".png");
							end
						end

						bkg:ChangeTextureTemplate("TexTemplate_fjxx_diban04");
					end

					local textWidth = textUI:GetTextExtentWidth(msg.content)  + 5; 
					textWidth = textWidth >=470 and 470 or textWidth;
					textUI:resizeRect(textWidth, 400);
					
					if ClientCurGame.getHostUin and ClientCurGame:getHostUin() then
						if if_open_google_translate_room(ClientCurGame:getHostUin()) and msg.type == 'other_msg' then
							if msg.translateText ~= "" and msg.IsTranslated then
								textUI:SetText(msg.translateText, 118, 90, 62);
							else
								textUI:SetText(msg.content, 118, 90, 62);
							end
						else
							textUI:SetText(msg.content, 118, 90, 62);
						end
					else
						textUI:SetText(msg.content, 118, 90, 62);
					end
					print("show chat:",msg.content)
					local textHeight = textUI:GetTotalHeight() / UIFrameMgr:GetScreenScaleY();
					textUI:resizeRichHeight(textHeight+1);
					print("kekeke UpdateRoomChat:", textWidth, textHeight, msg.content);

					local bkgWidth = textWidth/UIFrameMgr:GetScreenScaleX() + 20;
					local bkgHeight = textHeight + 16;
					bkg:SetSize(bkgWidth, bkgHeight);


					msgUIHeight = msgUIHeight + bkgHeight;
					msgUIHeight = msgUIHeight <= 91 and 91 or msgUIHeight;
				end

				msgUI:SetSize(610, msgUIHeight);

				height = height+msgUIHeight + 5;
			end
		else
			msgUI:Hide();
		end
	end

	getglobal("RoomChatBoxPlane"):SetSize(610, math.max(getglobal("RoomChatBox"):GetHeight(), height));
	getglobal("RoomChatBox"):setCurOffsetY(math.min(0, getglobal("RoomChatBox"):GetHeight() - height));
end

--房间内聊天
function AutomaticTranslation(msgData)
	Log("---AutomaticTranslation-")
	var_dump(msgData);
	
	if msgData.translate and next(msgData.translate) ~= nil and msgData.translate[1].translatedText ~= "" then --已翻译
		return msgData.translate[1].translatedText;
	else
		msgData.translate={};
		local text,srcLang = Google_Language_Translate(msgData.content,get_game_lang_str());
		if text ~="" then
			table.insert(msgData.translate,{translatedText=text,sourceLanguage=srcLang,isShow = true});
			return msgData.translate[1].translatedText;
		else
			print("Translate Fail");
			return msgData.content;
		end
	end
end

function RoomMessageTextBtn_OnClick()
    if not if_open_google_translate_room(ClientCurGame:getHostUin()) then
		return;
	end
	local index = this:GetParentFrame():GetParentFrame():GetClientID();
	for i=1, RoomInteractiveData.maxMsg do
		local msgUI = getglobal("RoomChatBoxMsg"..i);
		if i <= #RoomInteractiveData.chatMsg then
			var_dump(RoomInteractiveData.chatMsg);
			local normalMsgUI 	= getglobal("RoomChatBoxMsg"..i.."NormalMsg");
			local msg = RoomInteractiveData.chatMsg[i];
			local translateUI 	= getglobal(normalMsgUI:GetName().."MessageFunction");
			if index == i then
				if msg.type == 'other_msg' then	--别人说的话，即可以翻译
					if translateUI:IsShown() then
						translateUI:Hide();
					else
						translateUI:Show();
					end
				else
					translateUI:Hide();
				end
			else
				translateUI:Hide();
			end
		end
	end
end

function RoomMessageTextTranslateBtn_OnClick()
	local index = this:GetParentFrame():GetParentFrame():GetParentFrame():GetClientID();
	for i=1, RoomInteractiveData.maxMsg do
		local msgUI = getglobal("RoomChatBoxMsg"..i);
		if i <= #RoomInteractiveData.chatMsg then
			
			local normalMsgUI 	= getglobal("RoomChatBoxMsg"..i.."NormalMsg");
			local msg = RoomInteractiveData.chatMsg[i];
			local translateUI 	= getglobal(normalMsgUI:GetName().."MessageFunction");
			if index == i then
				if msg.type == 'other_msg' and msg.translatedText ~= "" and  msg.IsTranslated then	--别人说的话，即可以翻译
					msg.IsTranslated = false;
				else
					msg.IsTranslated = true;
				end
				translateUI:Hide();
				break;
			end
		end
	end
	UpdateRoomChat();
end

function RoomUIFrameCenterChatEdit_OnFocusLost()
	if ClientMgr:isMobile() then
		local editbox = getglobal("RoomUIFrameCenterChatEdit");
		local text = editbox:GetText();
		editbox:AddStringToHistory(text);

		if if_open_google_translate_room(ClientCurGame:getHostUin()) then 
			ClientCurGame:sendChat(text,0,0,get_game_lang());
		else
			ClientCurGame:sendChat(text);
		end

		--[[
		local host_language = GetHostCurrehntLanguage();
		if if_open_google_translate() and get_game_lang() ~= host_language then --语言与本地语言不一致，自动翻译玩家对话。
			local targetLanguage = get_game_lang_str(host_language);
			print("get_game_lang:",get_game_lang()," host language:",host_language," target:",targetLanguage);
			local translateText,srcLang = Google_Language_Translate(text,targetLanguage);
			if translateText ~="" then
				ClientCurGame:sendChat(text,0,0,translateText,srcLang);
			else
				ClientCurGame:sendChat(text);
			end
		else
			ClientCurGame:sendChat(text);
		end
		--]]


		editbox:Clear();
	end
end

function RoomUIFrameCenterChatEdit_OnFocusGained()
--	UIFrameMgr:setCurEditBox(getglobal("RoomUIFrameCenterChatEdit"));
end

function RoomUIFrameCenterChatEdit_OnEnterPressed()
	local editbox = getglobal("RoomUIFrameCenterChatEdit");

	local text = editbox:GetText();
	editbox:AddStringToHistory(text);

	print("text:",text,"lang:",get_game_lang());
	if if_open_google_translate_room(ClientCurGame:getHostUin()) then 
		print("text:",text,"lang:",get_game_lang());
		ClientCurGame:sendChat(text,0,0,get_game_lang());
	else
		ClientCurGame:sendChat(text);
	end
	editbox:Clear();

	UIFrameMgr:setCurEditBox(nil);
end

function RoomUIFrameCenterFuncBtn_OnClick()
	if getglobal("RoomUIFrameCenterFuncFrame"):IsShown() then
		getglobal("RoomUIFrameCenterFuncFrame"):Hide();
	else
		getglobal("RoomUIFrameCenterFuncFrame"):Show();
	end
end

function RoomUIFrameCenterFuncFrame_OnShow()
	UpdateRoomUIFrameCenterFuncFrame();
end

function UpdateRoomUIFrameCenterFuncFrame()
	if IsRoomOwner() or not hasbit(PermitsMgr:getPlayerPermits(AccountManager:getUin()), 1) then	--不能申请房间权限
		getglobal("RoomUIFrameCenterFuncFrameApplyPermits"):Disable();
		getglobal("RoomUIFrameCenterFuncFrameApplyPermitsNormal"):SetGray(true);
	else
		getglobal("RoomUIFrameCenterFuncFrameApplyPermits"):Enable();
		getglobal("RoomUIFrameCenterFuncFrameApplyPermitsNormal"):SetGray(false);
	end

	if IsRoomOwner() or not IsNationalVoice() then	--不能申请麦克风权限
		getglobal("RoomUIFrameCenterFuncFrameGrabMic"):Disable();
		getglobal("RoomUIFrameCenterFuncFrameGrabMicNormal"):SetGray(true);
	else
		getglobal("RoomUIFrameCenterFuncFrameGrabMic"):Enable();
		getglobal("RoomUIFrameCenterFuncFrameGrabMicNormal"):SetGray(false);
	end
end

--申请权限
function RoomUIFrameCenterFuncFrameApplyPermits_OnClick()
	MultiPlayerInfoApplyPermitsBtn_OnClick();
end

function GetHasVoicePermitNum()
	local num = ClientCurGame:getNumPlayerBriefInfo();
	for i=1, num do
		local briefInfo = ClientCurGame:getPlayerBriefInfo(i-1);
		if briefInfo and briefInfo.GVmemberrole == 1 then
			num = num + 1;
		end
	end

	if GVoiceMgr:getNationalRole() == 1 then
		num = num + 1;
	end

	return num;
end

--抢麦
function RoomUIFrameCenterFuncFrameGrabMic_OnClick()
	if not GVoiceMgr:isJoinRoom() then
		ShowGameTips(GetS(1213));
		return;
	end

	if IsNationalVoice() then
		if GVoiceMgr:getNationalRole() == 1 then
			ShowGameTips(GetS(1210));
			return;
		end

		if GetHasVoicePermitNum() >= 5 then
			ShowGameTips(GetS(1211));
			return;
		end


		threadpool:work(function()
			getglobal("LoadLoopFrame3"):Show();
			RoomInteractiveData.waitGrabMicResult = true;
			local rst = GVoiceMgr:changeNationalRole(1);
			if rst ~= 0 then
				ShowGameTips(GetS(1212, rst));
			else
				local index = 0;
				for i=1, 6 do							--等结果
					if not RoomInteractiveData.waitGrabMicResult then
						break;
					end

					index = index + 1;
					threadpool:wait(0.5);
				end

				if index == 6 then	--超时
					RoomInteractiveData.waitGrabMicResult = false;
					ShowGameTips(GetS(3752), 3);
				end
			end

			getglobal("LoadLoopFrame3"):Hide();
		end);
	end
end

function RespGrabMic(result)
	if result == 0 then
		--[[
		if getglobal("RoomUIFrameCenterFuncFrame"):IsShown() then
			getglobal("RoomUIFrameCenterFuncFrameGrabMic"):Disable();
			getglobal("RoomUIFrameCenterFuncFrameGrabMicNormal"):SetGray(true);
		end
		]]

		if RoomInteractiveData.waitGrabMicResult then
			ShowGameTips(GetS(1214), 3);
		end
	else
		if RoomInteractiveData.waitGrabMicResult then
			ShowGameTips(GetS(1212, result), 3);
		end
	end

	RoomInteractiveData.waitGrabMicResult = false;
end

-------------------------------------------InviteFriendFrame---------------------------------------------
local WaitInviteInfoResult = false;
local InviteType = "single";
--邀请好友
function RoomInviteFriendTemplateInviteBtn_OnClick()
	local uin = this:GetParentFrame():GetClientID();
	print("kekeke RoomInviteFriendTemplateInviteBtn_OnClick", uin)
	if uin > 1 then
		InviteType = 'single_invite';
		ReqInviteFriendJoinRoom(uin, this:GetParent());
	end
end

--一键邀请
function RoomUIFrameInviteFriendFrameAllInviteBtn_OnClick()
	local t_InviteList = {};
	for i=1, MaxFriends do
		local inviteFriend 	= getglobal("RoomInviteFriend"..i);
		local inviteBtn 	= getglobal("RoomInviteFriend"..i.."InviteBtn");
		local uin = inviteFriend:GetClientID();
		if uin > 1 and inviteBtn:IsEnable() then
			table.insert(t_InviteList, {uin=uin, uiName=inviteFriend:GetName()});
		end
	end

	for i=1, #(t_InviteList) do
		InviteType =  i == #(t_InviteList) and "all_invite_end" or "all_invite_begin";
		ReqInviteFriendJoinRoom(t_InviteList[i].uin, t_InviteList[i].uiName);
	end
end

function ReqInviteFriendJoinRoom(frientUin, uiName)
	Log("ReqInviteFriendJoinRoom");

	local url;
	local src_uin = AccountManager:getUin();

	local fridData = GetFriendDataByUin(frientUin);
	print("kekeke ReqInviteFriendJoinRoom", fridData)

	local showType = friendservice.MSG_SHOW_TYPE and friendservice.MSG_SHOW_TYPE.except_self or 1;
	if fridData and fridData.clt_ver and fridData.clt_ver <= 256*23 then
		local text = GetS(1197, AccountManager:getNickName(), ClientCurGame:getHostUin());

		url = CreateFriendRequest("/server/friend")
					:addparam("cmd", "send_chat_msg")
					:addparam("des_uin", frientUin)
					:addparam("msg", text, true)
					:addparam("show_type", showType)
					:addparam("src_uin", AccountManager:getUin())
					:finish();
	else
		local text = GetS(1251);

		local t_extendData = {};
		t_extendData.InviterName	= AccountManager:getNickName();
		t_extendData.RoomName 		= RoomInteractiveData.curRoomName;
		t_extendData.RoomUin 		= ClientCurGame:getHostUin();
		t_extendData.PlayerNum 		= ClientCurGame:getNumPlayerBriefInfo()+1;
		t_extendData.PlayerMaxNum 	= ClientCurGame:getMaxPlayerNum();
		t_extendData.RoomVer		= ClientMgr:clientVersion();
		t_extendData.Password		= RoomInteractiveData.curRoomPW;
		t_extendData.Type			= 'InviteJoinRoom';

		local jsonStr = JSON:encode(t_extendData)
		local base64_encode_jsonStr = ns_http.func.base64_encode(jsonStr);
		local encode_jsonStr = ns_http.func.url_encode(base64_encode_jsonStr);

		url = CreateFriendRequest("/server/friend")
						:addparam("cmd", "send_chat_msg")
						:addparam("des_uin", frientUin)
						:addparam("extend_data", encode_jsonStr)
						:addparam("msg", text, true)
						:addparam("show_type", showType)
						:addparam("src_uin", AccountManager:getUin())
						:finish();
	end

	local data = {
		des_uin = frientUin,

		--新增回调函数和用户参数
		_callback = RespInviteFriendJoinRoom_UIHandle;
		_userdata = uiName;
	};

	getglobal("LoadLoopFrame"):Show();

	 
	ns_http.func.rpc_string_raw(url, RespInviteFriendJoinRoom, data);

	WaitInviteInfoResult = true;

	for i=1, 10 do
		if WaitInviteInfoResult then
			print("kekeke WaitInviteInfoResult", i);
			threadpool:wait(0.1);
		end
	end

	WaitInviteInfoResult = false;
end

function RespInviteFriendJoinRoom(retstr, data)
	Log("RespInviteFriendJoinRoom");
	WaitInviteInfoResult = false;

	getglobal("LoadLoopFrame"):Hide();
	local ret = JSON:decode(retstr);
	var_dump(ret);

	if InviteType == 'all_invite_end' then
		ShowGameTips(GetS(1312), 3);
		getglobal("RoomUIFrameInviteFriendFrame"):Hide();
	end

	if ret and ret.result == 0 then
		if data and data._callback and data._userdata then
			data._callback(data._userdata, data.des_uin);
			if InviteType == 'single_invite' then
				ShowGameTips(GetS(1311), 3);
			end
		end
	else
		if ret then
			ShowGameTips(GetS(4736).."("..ret.result..")", 3);
		else
			ShowGameTips(GetS(4736), 3);
		end
	end
end

function RespInviteFriendJoinRoom_UIHandle(data, des_uin)
	Log("RespInviteFriendJoinRoom_UIHandle");
	print("RespInviteFriendJoinRoom_UIHandle", data, des_uin);

	if getglobal("RoomUIFrameInviteFriendFrame"):IsShown() then
		local inviteBtn 		= getglobal(data.."InviteBtn");
		local inviteBtnNomal 	= getglobal(data.."InviteBtnNormal");

		inviteBtn:Disable();
		inviteBtnNomal:SetGray(true);
	end

	RoomInteractiveData.alreadyInviteUins[des_uin] = true;
	UpdateAllInviteState();
end

function UpdateAllInviteState()
	local canInviteNum = 0;
	for i = 1, MaxFriends do
		local fridUi = getglobal("RoomInviteFriend"..i);
		local inviteBtn = getglobal("RoomInviteFriend"..i.."InviteBtn");
		if fridUi:IsShown() and inviteBtn:IsEnable() then
			canInviteNum = canInviteNum + 1;
		end
	end

	if canInviteNum <= 0 then
		getglobal("RoomUIFrameInviteFriendFrameAllInviteBtn"):Disable();
		getglobal("RoomUIFrameInviteFriendFrameAllInviteBtnNormal"):SetGray(true);
	end
end

function RoomUIFrameInviteFriendFrameCloseBtn_OnClick()
	getglobal("RoomUIFrameInviteFriendFrame"):Hide();
end

function RoomUIFrameInviteFriendFrame_OnLoad()
	for i=1, MaxFriends do
		local inviteFriend = getglobal("RoomInviteFriend"..i);
		inviteFriend:SetPoint("top", "RoomInviteFriendBoxPlane", "top", 0, (i-1)*119)
	end
end

function RoomUIFrameInviteFriendFrame_OnShow()
	getglobal("RoomUIFramePlayerInfo"):setDealMsg(false);
	getglobal("RoomChatBox"):setDealMsg(false);

	MyOnlineFriendsRefreshUpdate();
end

function RoomUIFrameInviteFriendFrame_OnHide()
	getglobal("RoomUIFramePlayerInfo"):setDealMsg(true);
	getglobal("RoomChatBox"):setDealMsg(true);
end

function MyOnlineFriendsRefreshUpdate()
	threadpool:work(function ()
		while getglobal("RoomInviteFriendBox"):IsShown() do
			--刷新好友的详细信息
			for i=1, MaxFriends do
				local fridUi = getglobal("RoomInviteFriend"..i);
				local box = getglobal("RoomInviteFriendBox");
				local top = fridUi:GetRealTop();
				local boxtop = box:GetRealTop();

				if fridUi:IsShown() and top - boxtop <= 410 then
					local uin = fridUi:GetClientID();
					local fridData = GetFriendDataByUin(uin);
					if fridData and fridData.is_online and fridData.needpull and fridData.needpull < 3 then
						print("kekeke MyOnlineFriendsRefreshUpdate", fridData.uin);
						fridData.needpull = fridData.needpull + 1;
						local code, ret = BuddyManager:query_friend_info(fridData.uin);
						if not getglobal("RoomInviteFriendBox"):IsShown() then return end

						if code == ErrorCode.OK then
							OnFriendInfo(ret);
						else
							ShowGameTips(GetS(t_ErrorCodeToString[code]), 3)
						end
					end
				end
			end
		
			threadpool:wait(2);
		end
	end)
end

function UpdateRoomInviteFriendFrame(needReset)
	if needReset then
		getglobal("RoomInviteFriendBox"):resetOffsetPos();
	end

	local t_OnLineFriends = {};
	local myVer = math.floor(ClientMgr:clientVersion()/256);

	for i=1, #friendservice.myfriends do
		local fridData = friendservice.myfriends[i];

		if fridData.uin ~= 1000 then
			local friendVer = math.floor(fridData.clt_ver/256);
			if fridData.is_online and ( fridData.needpull or (fridData.clt_ver > 256*23 and friendVer == myVer) ) then --在线 并且版本号大于0.23.0并且版本号能匹配
				table.insert(t_OnLineFriends, fridData);
			end
		end
	end

	local canInvite = false;
	for i = 1, MaxFriends do
		local fridUi = getglobal("RoomInviteFriend"..i);
		if i <= #t_OnLineFriends then
			local fridData = t_OnLineFriends[i];
			print("kekeke UpdateRoomInviteFriendFrame data", fridData.is_online, fridData.needpull);
			fridUi:Show();
			fridUi:SetClientID(fridData.uin);

			if fridData.needpull == 1 then
				getglobal(fridUi:GetName().."Name"):SetText("???");
				getglobal(fridUi:GetName().."HeadIcon"):SetTexture("items/hand.png");
				getglobal(fridUi:GetName().."InviteBtn"):Disable();
				getglobal(fridUi:GetName().."InviteBtnNormal"):SetGray(true);
			else
				UpdateFriendHeadButton(fridUi:GetName().."Head", fridData);
				getglobal(fridUi:GetName().."Name"):SetText(fridData.name or "");

				local briefInfo = ClientCurGame:findPlayerInfoByUin(fridData.uin);
				if RoomInteractiveData.alreadyInviteUins[fridData.uin] or briefInfo then
					getglobal(fridUi:GetName().."InviteBtn"):Disable();
					getglobal(fridUi:GetName().."InviteBtnNormal"):SetGray(true);
				else
					getglobal(fridUi:GetName().."InviteBtn"):Enable();
					getglobal(fridUi:GetName().."InviteBtnNormal"):SetGray(false);

					canInvite = true;
				end
			end

			getglobal(fridUi:GetName().."Uin"):SetText(GetS(4714, getShortUin(fridData.uin or 0)));
		else
			fridUi:Hide();
		end
	end

	--	动态设置好友滑动框高度
	local planeHight = #t_OnLineFriends*119
	if planeHight<427 then
		planeHight = 427
	end
	getglobal("RoomInviteFriendBoxPlane"):SetSize(773,planeHight);

	if canInvite then
		getglobal("RoomUIFrameInviteFriendFrameAllInviteBtn"):Enable();
		getglobal("RoomUIFrameInviteFriendFrameAllInviteBtnNormal"):SetGray(false);
		getglobal("RoomUIFrameInviteFriendFrameNoPlayer"):Hide();
	else
		getglobal("RoomUIFrameInviteFriendFrameAllInviteBtn"):Disable();
		getglobal("RoomUIFrameInviteFriendFrameAllInviteBtnNormal"):SetGray(true);
		getglobal("RoomUIFrameInviteFriendFrameNoPlayer"):Show();
	end
end
-------------------------------------------FriendUIFrame-------------------------------------------------
function FriendUIFrame_OnShow()
	if ClientCurGame:isInGame() and not getglobal("FriendUIFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end
	if getglobal("LobbyFrame"):IsShown() then
		local roleView = getglobal("LobbyFrameRoleView")
		local player = GetPlayer2Model()
		if player == nil then return end
		roleView:stopEffect(1038, 0);
		player:detachUIModelView(roleView);
	end
	if getglobal("StoreFrameSkin"):IsShown() then
		DetachAllSkinModel();
	elseif getglobal("StoreFrameRole"):IsShown() then
		DetachAllRoleModel();
	end

	--getglobal("FriendUIFrameLeftAttention"):Show();	--默认打开关注的界面

	SetArchiveDealMsg(false);
	if getglobal("MiniWorksFrame"):IsShown() then
		SetMiniWorksBoxsDealMsg(false);
	end

	--房间面板是否能打开
	local roomBtnNormal = getglobal("FriendUIFrameLeftRoomBtnNormal");
	local roomBtnPushedBG = getglobal("FriendUIFrameLeftRoomBtnPushedBG");
	if ClientCurGame:isInGame() and AccountManager:getMultiPlayer() ~= 0 then
		roomBtnNormal:SetGray(false);
		roomBtnPushedBG:SetGray(false);
	else
		roomBtnNormal:SetGray(true);
		roomBtnPushedBG:SetGray(true);
	end

	--存档内隐藏主界面
	if ClientCurGame:isInGame() then
		HideAllFrame("FriendUIFrame", true);
	end
end

function FriendUIFrameCloseBtn_OnClick()
	getglobal("FriendUIFrame"):Hide();
end

function FriendUIFrame_OnHide()
	if ClientCurGame:isInGame() and not getglobal("FriendUIFrame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end
	SetArchiveDealMsg(true);
	if getglobal("MiniWorksFrame"):IsShown() then
		SetMiniWorksBoxsDealMsg(true);
	end
	getglobal("FriendUIFrameLeftAttention"):Hide();
	getglobal("FriendUIFrameLeftFans"):Hide();
	getglobal("FriendUIFrameLeftSearch"):Hide();
	getglobal("FriendUIFrameRightDownAchive"):Hide();

	if getglobal("LobbyFrame"):IsShown() then
		local roleView = getglobal("LobbyFrameRoleView")
		local player = GetPlayer2Model()
		if player == nil then return end
		player:attachUIModelView(roleView, 0, false);
		roleView:playEffect(1038, 0);
		player:setScale(1.2);	--	roleView:setActorScale(1.2, 1.2, 1.2);
	end
	if getglobal("StoreFrameSkin"):IsShown() then
		UpdateStoreSkin();
	elseif getglobal("StoreFrameRole"):IsShown() then
		UpdateStoreRole();
	end
	--[[
	if getglobal("BackpackFrameRoleFrame"):IsShown() then
		AttachEquipActorView();
	end
	]]

	if ClientCurGame:isInGame() then
		ShowMainFrame();
	end

	HideFAQ()
end

------------------------------------------FriendUIFrameLeft--------------------------------------------
--打开房间面板
function FriendUIFrameLeftRoomBtn_OnClick()
	if ClientCurGame:isInGame() and AccountManager:getMultiPlayer() ~= 0 then
		getglobal("FriendUIFrame"):Hide();
		getglobal("RoomUIFrame"):Show();
	else
		ShowGameTips(GetS(3136), 3)
	end
end

--打开邮箱面板
function FriendUIFrameLeftMailBtn_OnClick()
end

function FriendUIFrameLeftEditUin_OnEnterPressed()
	FriendUIFrameLeftSearchBtn_OnClick();
end

--搜索玩家（相当于查看这个玩家）
function FriendUIFrameLeftSearchBtn_OnClick()
	local edit = getglobal("FriendUIFrameLeftEditUin");
	local uin = tonumber(edit:GetText());
	if uin == nil then
		ShowGameTips(GetS(3132), 3);
		return
	end
	if IsBuddy(uin) then
		ShowGameTips(GetS(38), 3);
		return;
	end
	if uin == AccountManager:getUin() then
		ShowGameTips(GetS(3766), 3);
		return;
	end
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end

	DetachSearchModelView();
	if BuddyManager:requestBuddyWatch(uin) then
		SearchWatchUin = uin;
	end
	edit:Clear();
end

function FriendUIFrameLeftTitleLeftBtn_OnClick()
	if getglobal("FriendUIFrameLeftFans"):IsShown() then
		getglobal("FriendUIFrameLeftFans"):Hide();
	end

	if not getglobal("FriendUIFrameLeftAttention"):IsShown() then
		getglobal("FriendUIFrameLeftAttention"):Show();
	end
end

function FriendUIFrameLeftTitleRightBtn_OnClick()
	if getglobal("FriendUIFrameLeftAttention"):IsShown() then
		getglobal("FriendUIFrameLeftAttention"):Hide();
	end

	if not getglobal("FriendUIFrameLeftFans"):IsShown() then
		getglobal("FriendUIFrameLeftFans"):Show();
	end
end

function FriendUIFrameLeftTitleSearchBtn_OnClick()
	getglobal("FriendUIFrameLeftSearch"):Hide();
	getglobal("FriendUIFrameLeftAttention"):Show();
end

function FriendUITitleBtn_OnClick()

end

-------------------------------------FriendUIFrameLeftAttention-------------------------------------
CurSelectAttentionUin 	= 0;	--当前选择的好友uin
DelAttentionUin		= 0;	--删除的好友uin
t_DelAttentionInfo 	= {};	--删除的好友信息，收到删除成功的回调后根据这个来做相应的处理

function GetAttentionNum()
	local num = BuddyManager:getBuddyNum();
	if not BuddyManager:isBuddy(1000) then
		num = num + 1;
	end

	return num;
end

function Attention_OnLoad()
	this:RegisterEvent("GE_ADDBUDDY_SUCCESS");
	for i=1, FRIEND_NUM_MAX do
		local attention = getglobal("Attention"..i);
		attention:SetPoint("top", "AttentionBoxPlane", "top", 0, 110*(i-1));
	end
end

function Attention_OnEvent()
	if arg1 == "GE_ADDBUDDY_SUCCESS" then
		local ge = GameEventQue:getCurEvent();
		if getglobal("LoadLoopFrame"):IsShown() then
			getglobal("LoadLoopFrame"):Hide();
		end

		if ge.body.addBuddy.nickName ~= "" then	--添加好友成功
			ShowGameTips(GetS(64, ge.body.addBuddy.nickName), 3);
			BuddyManager:getOfflineChat();
			if getglobal("FriendUIFrameLeftAttention"):IsShown() then
				UpdateFriendUIFrameLeftTitleRich(1);
				UpdateAttentionList();
				if CurSelectAttentionUin == 0 then
					AttentionInit();
				end
			elseif getglobal("FriendUIFrameLeftSearch"):IsShown() then
				UpdateSearchAddBtnState();
			elseif getglobal("FriendUIFrameLeftFans"):IsShown() then
				UpdateFans2AddFriend(ge.body.addBuddy.uin);
			end
		else					--删除好友
			if getglobal("FriendUIFrameLeftAttention"):IsShown() then
				DelAttentionHandle(ge.body.addBuddy.uin);
			else
				for i=1, #(t_DelAttentionInfo) do
					if t_DelAttentionInfo[i].Uin == uin then
						table.remove(t_DelAttentionInfo, i);
						break;
					end
				end
			end
			UpdateChatRedTag();
		end
	end
end

function UpdateAttentionState(uin, online)
	for i=1, FRIEND_NUM_MAX do
		if getglobal("Attention"..i):GetClientUserData(0) == uin then
			local head = getglobal("Attention"..i.."Head");
			head:SetGray(not online);
			--[[
			if online then
				head:SetGray(false);
			else
				head:SetGray(true);
			end
			]]
		end
	end
end

function Attention_OnShow()
	BuddyManager:getOfflineChat()
	getglobal("AttentionBox"):resetOffsetPos();
	UpdateFriendUIFrameLeftTitleRich(1);
	UpdateAttentionList();
	UpdateChatRedTag();
	AttentionInit();
end

--titleType 1好友列表 2搜索结果 3粉丝列表
function UpdateFriendUIFrameLeftTitleRich(titleType)
	local leftBtn = getglobal("FriendUIFrameLeftTitleLeftBtn");
	local rightBtn = getglobal("FriendUIFrameLeftTitleRightBtn");
	local searchBtn = getglobal("FriendUIFrameLeftTitleSearchBtn");
	local titleRich = getglobal("FriendUIFrameLeftTitleName");
	local scale = UIFrameMgr:GetScreenScaleY();

	if titleType == 1 or titleType == 3 then
		local num = GetAttentionNum();
		local text = GetS(209).."("..num.."/"..FRIEND_NUM_MAX..")";

		getglobal("FriendUIFrameLeftTitleLeftBtnName"):SetText(text);
		num = AccountManager:getFansNum();
		text = GetS(210).."("..num..")";
		getglobal("FriendUIFrameLeftTitleRightBtnName"):SetText(text);
		searchBtn:Hide();
		leftBtn:Show();
		rightBtn:Show();
		if titleType == 1 then
			getglobal("FriendUIFrameLeftTitleRightBtnChecked"):Hide();
			getglobal("FriendUIFrameLeftTitleLeftBtnChecked"):Show();
		else
			getglobal("FriendUIFrameLeftTitleLeftBtnChecked"):Hide();
			getglobal("FriendUIFrameLeftTitleRightBtnChecked"):Show();
		end
	elseif titleType == 2 then
		local text = GetS(3198);
		getglobal("FriendUIFrameLeftTitleSearchBtnName"):SetText(text);
		rightBtn:Hide();
		leftBtn:Hide();
		searchBtn:Show();
	end
end

function AttentionInit()
	local num = GetAttentionNum();--BuddyManager:getBuddyNum();
	if num > 0 then
		getglobal("Attention1Checked"):Show();
		CurSelectAttentionUin = 1000;

		if getglobal("FriendUIFrameRightDownAchive"):IsShown() then
			getglobal("FriendUIFrameRightDownAchive"):Hide();
		end
		getglobal("FriendUIFrameRight"):Show();

		local apiId = ClientMgr:getApiId();
		if apiId ~= 122 then
			getglobal("FriendUIFrameRightFAQInput"):Show();
		else
			getglobal("FriendUIFrameRightFAQInput"):Hide();
		end

		getglobal("FriendUIFrameRightChatInput"):Hide();
		UpdateFriendChatInfo();
		UpdateCaptainNoticeRedTag();
	else
		CurSelectAttentionUin = 0;
		getglobal("FriendUIFrameRight"):Hide();
	end
end

function Attention_OnHide()
	HideAllAttentionCheck();

	if CurSelectAttentionUin > 0 then
		local roleView = getglobal("FriendUIFrameCenterRoleView");
		local player = GetOtherPlayer2Uin(CurSelectAttentionUin, 1);
		player:detachUIModelView(roleView);
	end
	CurSelectAttentionUin = 0;

	HideFAQ()
end

function UpdateAttentionList()
	local t_AttentionInfo = {};
	table.insert(t_AttentionInfo, {uin=1000, headIndex=1000, name="迷你队长", online=true});

	local num = BuddyManager:getBuddyNum();
	for i=1, num do
		local buddyDetail = BuddyManager:getBuddyDetail(i-1);
		if buddyDetail ~= nil and buddyDetail.uin ~= 1000 then
			local index = buddyDetail.model;
			local skinModel = buddyDetail.skinid;
			if skinModel > 0 then
				local skinDef = DefMgr:getRoleSkinDef(skinModel);
				if skinDef ~= nil then
					index = skinDef.Head;
				end
			end

			local nickName = buddyDetail.nickname;

			local vipInfo = buddyDetail.vipinfo;
			table.insert(t_AttentionInfo, {uin=buddyDetail.uin, headIndex=index, name=nickName, vipInfo=vipInfo, online=buddyDetail.isonline});
		end
	end

	local AttentionBoxPlane = getglobal("AttentionBoxPlane");
	num = #(t_AttentionInfo);
	if num-4 > 0 then
		AttentionBoxPlane:SetSize(415, 110*num);
	else
		AttentionBoxPlane:SetSize(415, 511);
	end

	local tips = getglobal("FriendUIFrameLeftAttentionTips");
	local netState = ClientMgr:getNetworkState();
	if num <= 0 then
		tips:Show();
		if netState == 0 then
			tips:SetText(GetS(3099));
		else
			tips:SetText(GetS(3100));
		end
	else
		tips:Hide();
	end

	for i=1, FRIEND_NUM_MAX do
		local attention = getglobal("Attention"..i);
		if i <= num then
			attention:Show();
			local head = getglobal(attention:GetName().."Head");
			local name = getglobal(attention:GetName().."Name");
			local uinFont  = getglobal(attention:GetName().."Uin");
			local delBtn  = getglobal(attention:GetName().."DelBtn");

			local uin = t_AttentionInfo[i].uin;
			if uin == 1000 then
				delBtn:Hide();
			else
				delBtn:Show();
			end

			local vipinfo = t_AttentionInfo[i].vipInfo;
			local uiVipIcon1 = getglobal(attention:GetName().."VipIcon1");
			local uiVipIcon2 = getglobal(attention:GetName().."VipIcon2");
			local vipDisp = UpdateVipIcons(vipinfo, uiVipIcon1, uiVipIcon2);
			name:SetPoint("topleft", attention:GetName(), "topleft", 102+vipDisp.nextUiOffsetX, 22);

			head:SetTexture("ui/roleicons/"..t_AttentionInfo[i].headIndex..".png");
			if t_AttentionInfo[i].online then
				head:SetGray(false);
			else
				head:SetGray(true);
			end
			name:SetText(t_AttentionInfo[i].name);
			uinFont:SetText(t_AttentionInfo[i].uin);
			delBtn:SetClientUserData(0, uin);
			attention:SetClientUserData(0, uin);
		else
			attention:SetClientUserData(0, 0);
			attention:Hide();
		end
	end
end

function AttentionBtn_OnClick()
	HideAllAttentionCheck();
	getglobal(this:GetName().."Checked"):Show();
--	getglobal(this:GetName().."HightLight"):Show();

	local uin = this:GetClientUserData(0);

	local roleView = getglobal("FriendUIFrameCenterRoleView");
	local player = GetOtherPlayer2Uin(CurSelectAttentionUin, 1);
	player:detachUIModelView(roleView);

	CurSelectAttentionUin = uin;
	player = GetOtherPlayer2Uin(CurSelectAttentionUin, 1);
	player:attachUIModelView(roleView);
	roleView:stopEffect(1038, 0);
	player:setScale(1.0);--	roleView:setActorScale(1.0, 1.0, 1.0);

--	UpdateFrientChatBox();
	UpdateFriendChatInfo();
	if not getglobal("FriendUIFrameRight"):IsShown() then
		getglobal("FriendUIFrameRight"):Show();
	end

	if uin == 1000 then
		--getglobal("FriendUIFrameRightFAQInput"):Show();
		local apiId = ClientMgr:getApiId();
		if apiId ~= 122 then
			getglobal("FriendUIFrameRightFAQInput"):Show();
		else
			getglobal("FriendUIFrameRightFAQInput"):Hide();
		end
		getglobal("FriendUIFrameRightChatInput"):Hide();
		UpdateCaptainNoticeRedTag();
	else
		getglobal("FriendUIFrameRightFAQInput"):Hide();
		getglobal("FriendUIFrameRightChatInput"):Show();
	end
end

function UpdateCaptainNoticeRedTag()
	if GetCaptainNoticeMaxCode() > ClientMgr:getCaptainNoticeCode() then	--有红点
		ClientMgr:setCaptainNoticeCode(GetCaptainNoticeMaxCode());
		UpdateChatRedTag();
	end
end

--删除好友
function AttentionDelBtn_OnClick()
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end
	local uin = this:GetClientUserData(0);
	MessageBox(1,GetS(36));
	local MessageBoxFrame = getglobal("MessageBoxFrame");
	MessageBoxFrame:SetClientUserData(0, uin);
	MessageBoxFrame:SetClientString( "删除好友" );
end

function DelAttentionHandle(uin)
	DetachPlayer2DelUin(uin);
	SelectDefaultAttention(uin);
	UpdateFriendUIFrameLeftTitleRich(1);
end

function DetachPlayer2DelUin(uin)
	local roleView = getglobal("FriendUIFrameCenterRoleView");
	local delPlayer = nil;
	for i=1, #(t_DelAttentionInfo) do
		if t_DelAttentionInfo[i].Uin == uin then
			delPlayer = t_DelAttentionInfo[i].Player;
			table.remove(t_DelAttentionInfo, i);
			break;
		end
	end
	if delPlayer ~= nil then
		if CurSelectAttentionUin == uin then	--删掉的跟当前显示的是一样的uin，detach
			delPlayer:detachUIModelView (roleView);
		end
	end
end

function SelectDefaultAttention(uin)
	HideAllAttentionCheck();
	UpdateAttentionList();
	if CurSelectAttentionUin == uin then	--删掉的好友是当前选择的
		AttentionInit();
	else
		local num = GetAttentionNum();
		for i=1, num do
			local attention = getglobal("Attention"..i);
			if attention:GetClientUserData(0) == CurSelectAttentionUin then
				getglobal("Attention"..i.."Checked"):Show();
			end
		end
	end
end

function HideAllAttentionCheck()
	for i=1, FRIEND_NUM_MAX do
		local checked = getglobal("Attention"..i.."Checked");
		local hightLight = getglobal("Attention"..i.."HightLight");
		checked:Hide();
	--	hightLight:Hide();
	end
end

------------------------------------------FriendUIFrameLeftFans--------------------------------------
CurSelectFansUin 	= 0;	--当前选择的粉丝uin

function Fans_OnLoad()
	for i=1, FANS_NUM_MAX do
		local fans = getglobal("Fans"..i);
		fans:SetPoint("top", "FansBoxPlane", "top", 0, 110*(i-1));
	end
end


function HideAllFansCheck()
	for i=1, FANS_NUM_MAX do
		local checked = getglobal("Fans"..i.."Checked");
		checked:Hide();
	end
end

function FansAddBtn_OnClick()
	local uin = this:GetParentFrame():GetClientUserData(0);

	if IsBuddy(tonumber(uin)) then
		ShowGameTips(GetS(38), 3);
		return;
	end
	if BuddyManager:getBuddyNum() >= FRIEND_NUM_MAX-1 then
		ShowGameTips(GetS(39), 3);
		return;
	end
	if BuddyManager:requestBuddyAttention(tonumber(uin)) then
		getglobal("LoadLoopFrame"):Show();
	end
end

function UpdateFans2AddFriend(uin)
	if CurSelectFansUin > 0 then
		if CurSelectFansUin == uin then
			local player = GetOtherPlayer2Uin(CurSelectFansUin, 3);
			local roleView = getglobal("FriendUIFrameCenterRoleView");
			player:detachUIModelView (roleView);
		end
		AccountManager:removeFans(uin);
		SelectDefaultFans(uin);
		UpdateFriendUIFrameLeftTitleRich(3);
	end
end

function SelectDefaultFans(uin)
	HideAllFansCheck();
	UpdateFansInfo();
	if CurSelectFansUin == uin then
		FansInit();
	else
		local num = AccountManager:getFansMsgNum();
		for i=1, num do
			local fans = getglobal("Fans"..i);
			if fans:GetClientUserData(0) == CurSelectFansUin then
				getglobal("Fans"..i.."Checked"):Show();
			end
		end
	end
end

function FansBtn_OnClick()
	HideAllFansCheck();
	local checked = getglobal(this:GetName().."Checked");
	checked:Show();

	local uin = this:GetClientUserData(0);

	local roleView = getglobal("FriendUIFrameCenterRoleView");
	local player = GetOtherPlayer2Uin(CurSelectFansUin, 3);
	player:detachUIModelView(roleView);

	CurSelectFansUin = uin;
	player = GetOtherPlayer2Uin(CurSelectFansUin, 3);
	player:attachUIModelView(roleView);
	roleView:stopEffect(1038, 0);
	player:setScale(1.0);--	roleView:setActorScale(1.0, 1.0, 1.0);

--	UpdateFrientChatBox();
	if not getglobal("FriendUIFrameRight"):IsShown() then
		getglobal("FriendUIFrameRight"):Show();
	end

	UpdateFriendChatInfo();
end

function Fans_OnShow()
	getglobal("FriendUIFrameRightFAQInput"):Hide();
	getglobal("FriendUIFrameRightChatInput"):Show();

	BuddyManager:getOfflineChat()
	getglobal("FansBox"):resetOffsetPos();
	UpdateFriendUIFrameLeftTitleRich(3);
	UpdateFansInfo();
	FansInit();
	UpdateChatRedTag();
end

function FansInit()
	local num = AccountManager:getFansMsgNum();
	if num > 0 then
		local checked = getglobal("Fans1Checked");
		checked:Show();
		CurSelectFansUin = getglobal("Fans1"):GetClientUserData(0);

		--新逻辑 默认打开聊天信息
		if getglobal("FriendUIFrameRightDownAchive"):IsShown() then
			getglobal("FriendUIFrameRightDownAchive"):Hide();
		end
		getglobal("FriendUIFrameRight"):Show();
		UpdateFriendChatInfo();
		local player = GetOtherPlayer2Uin(CurSelectFansUin, 3);

		local roleView = getglobal("FriendUIFrameCenterRoleView");
		player:attachUIModelView(roleView);
		roleView:stopEffect(1038, 0);
		player:setScale(1.0);	--	roleView:setActorScale(1.0, 1.0, 1.0);
	else
		CurSelectFansUin = 0;
		getglobal("FriendUIFrameRight"):Hide();
	end
end

function Fans_OnHide()
	HideAllFansCheck();

	if CurSelectFansUin > 0 then
		local roleView = getglobal("FriendUIFrameCenterRoleView");
		local player = GetOtherPlayer2Uin(CurSelectFansUin, 3);
		player:detachUIModelView(roleView);
	end
	CurSelectFansUin = 0;
end

function UpdateFansInfo()
	local plane = getglobal("FansBoxPlane");
	local num = AccountManager:getFansMsgNum();
	if num-4 > 0 then
		plane:SetSize(415, 110*num);
	else
		plane:SetSize(415, 511);
	end


	for i=1, FANS_NUM_MAX do
		local fans = getglobal("Fans"..i);
		if i <= num then
			fans:Show();
			local head = getglobal(fans:GetName().."Head");
			local name = getglobal(fans:GetName().."Name");
			local uinFont  = getglobal(fans:GetName().."Uin");

			local fansInfo = AccountManager:getFansInfo(i-1);
			if fansInfo ~= nil then
				local headIndex	= fansInfo.model;
				local skinModel = fansInfo.skin;
				if skinModel > 0 then
					local skinDef = DefMgr:getRoleSkinDef(skinModel);
					if skinDef ~= nil then
						headIndex = skinDef.Head;
					end
				end

				local uiVipIcon1 = getglobal(fans:GetName().."VipIcon1");
				local uiVipIcon2 = getglobal(fans:GetName().."VipIcon2");
				local vipDisp = UpdateVipIcons(fansInfo.vipinfo, uiVipIcon1, uiVipIcon2);
				name:SetPoint("topleft", fans:GetName(), "topleft", 102+vipDisp.nextUiOffsetX, 22);

				head:SetTexture("ui/roleicons/"..headIndex..".png");
				name:SetText(fansInfo.nickname);
				uinFont:SetText(fansInfo.uin);

				fans:SetClientUserData(0, fansInfo.uin);
			end
		else
			fans:Hide();
		end
	end
end

-------------------------------------------FriendUIFrameLeftSearch-------------------------------------
function Search_OnLoad()
end

function Search_OnEvent()
end

function Search_OnShow()
	UpdateFriendUIFrameLeftTitleRich(2);
	getglobal("FriendUIFrameRight"):Hide();
	--[[
	if getglobal("FriendUIFrameRightChat"):IsShown() then
		getglobal("FriendUIFrameRightChat"):Hide();
	end
	getglobal("FriendUIFrameRightDownAchiveChatBtn"):Hide();
	]]
end

function UpdateSearchInfo()
	local  buddyInfo =  BuddyManager:getWatchBuddyInfo();
	if buddyInfo == nil then return; end;

	local headIcon = getglobal("FriendUIFrameLeftSearchResultBtnHead");
	local name = getglobal("FriendUIFrameLeftSearchResultBtnName");
	local uin = getglobal("FriendUIFrameLeftSearchResultBtnUin");

	local headIndex = buddyInfo:getModel();
	local skinModel = buddyInfo:getSkinMode();
	if skinModel > 0 then
		local skinDef = DefMgr:getRoleSkinDef(skinModel);
		if skinDef ~= nil then
			headIndex = skinDef.Head;
		end
	end
	headIcon:SetTexture("ui/roleicons/"..headIndex..".png");
	name:SetText(buddyInfo:getNickName());
	uin:SetText(buddyInfo:getUin());

	local roleView = getglobal("FriendUIFrameCenterRoleView");
	local player = GetOtherPlayer2Uin(buddyInfo:getUin(), 2);
	player:attachUIModelView(roleView);
	roleView:stopEffect(1038, 0);
	player:setScale(1.0);	--roleView:setActorScale(1.0, 1.0, 1.0);

	UpdateSearchAddBtnState();
end

function UpdateSearchAddBtnState()
	local  buddyInfo =  BuddyManager:getWatchBuddyInfo();
	if buddyInfo == nil then return; end;

	local uin = buddyInfo:getUin();
	if IsBuddy(tonumber(uin)) then
		getglobal("FriendUIFrameLeftSearchResultBtnAddBtn"):Disable();
		getglobal("FriendUIFrameLeftSearchResultBtnAddBtnNormal"):SetGray(true);
		AccountManager:removeFans(tonumber(uin));
	else
		getglobal("FriendUIFrameLeftSearchResultBtnAddBtn"):Enable();
		getglobal("FriendUIFrameLeftSearchResultBtnAddBtnNormal"):SetGray(false);
	end
end

function SearchAddBtn_OnClick()
	local  buddyInfo =  BuddyManager:getWatchBuddyInfo();
	if buddyInfo == nil then return; end;

	local uin = buddyInfo:getUin();
	if IsBuddy(tonumber(uin)) then
		ShowGameTips(GetS(38), 3);
		return;
	end
	if BuddyManager:getBuddyNum() >= FRIEND_NUM_MAX-1 then
		ShowGameTips(GetS(39), 3);
		return;
	end
	if BuddyManager:requestBuddyAttention(tonumber(uin)) then
		getglobal("LoadLoopFrame"):Show();
	end
end

function Search_OnHide()
	DetachSearchModelView();
	ClearDownAchive();
end

function DetachSearchModelView()
	local buddyInfo =  BuddyManager:getWatchBuddyInfo();
	if buddyInfo ~= nil then
		local roleView = getglobal("FriendUIFrameCenterRoleView");
		local player = GetOtherPlayer2Uin(buddyInfo:getUin(), 2);
		player:detachUIModelView(roleView);
	end
end
--------------------------------------FriendUIFrameRight----------------------------------------------
function FriendUIFrameRight_OnLoad()
	local t_TypeSid =  {3519, 3520, 3521};
	for i=1, #(t_TypeSid) do
		local btn = getglobal("FriendUIFrameRightFAQInputTypeBtn"..i);
		btn:SetPoint("left", "FriendUIFrameRightFAQInput", "left", 8+(i-1)*226, 0);

		local name = getglobal(btn:GetName().."Name");
		name:SetText(GetS(t_TypeSid[i]));
	end

	for i=1, 5 do
		for j=1, 2 do
			local index = 2*(i-1)+j;
			local btn = getglobal("FriendUIFrameRightFAQInputShortcutBtn"..index);
			btn:SetPoint("topleft", "FriendUIFrameRightFAQInputShortcut", "topleft", (j-1)*306+20, (i-1)*56+19);
		end
	end
end

function FriendUIFrameRight_OnShow()
	--[[
	if getglobal("FriendUIFrameLeftAttention"):IsShown() and CurSelectAttentionUin ~= 0 then
		BuddyManager:removeNewChatUin(CurSelectAttentionUin);
		UpdateChatRedTag();
	end
	if getglobal("FriendUIFrameLeftFans"):IsShown() and CurSelectFansUin ~= 0 then
		BuddyManager:removeNewChatUin(CurSelectFansUin);
		UpdateChatRedTag();
	end

	UpdateFrientChatBox();
	]]
	local apiId = ClientMgr:getApiId();
	if apiId == 3 or apiId == 34 then
		getglobal("FriendUIFrameRightFAQInputTypeBtn2"):Hide();
	end
end

function FriendUIFrameRightChatEdit_OnFocusLost()
	if ClientMgr:isMobile() then
		SendFriendUIFrameRightChat();
	end
end

function FriendUIFrameRightChatEdit_OnEnterPressed()
	SendFriendUIFrameRightChat();
end

function SendFriendUIFrameRightChat()
	local content = getglobal("FriendUIFrameRightChatInputChatEdit"):GetText();
	if content == nil or content == "" then return end

	if CheckFilterString(content) then	--敏感词
		return;
	end

	getglobal("FriendUIFrameRightChatInputChatEdit"):Clear();
	local uin = 0;
	if getglobal("FriendUIFrameLeftAttention"):IsShown() then
		uin = CurSelectAttentionUin;
	elseif getglobal("FriendUIFrameLeftFans"):IsShown() then
		uin = CurSelectFansUin;
	end
	if uin ~= 0 then
		content = content.."#n\n\n";
		GamePrivateChat(content, uin);
		local time = "("..os.date("%Y", os.time()).."-"..os.date("%m", os.time()).."-"..os.date("%d", os.time()).." "..os.date("%X", os.time())..")";
		content = AccountManager:getBlueVipIconStr(AccountManager:getUin()).."#c00ff00"..AccountManager:getNickName()..time..":#n\n"..content;
		AccountManager:addMyChat(uin, content);
		UpdateFrientChatBox();
	end
end

function GamePrivateChat(content, uin)
	AccountManager:buddyNotifyChat(content, uin)
end

function UpdateFriendChatInfo()
	if getglobal("FriendUIFrameLeftAttention"):IsShown() and CurSelectAttentionUin ~= 0 then
		BuddyManager:removeNewChatUin(CurSelectAttentionUin);
		UpdateChatRedTag();
	end
	if getglobal("FriendUIFrameLeftFans"):IsShown() and CurSelectFansUin ~= 0 then
		BuddyManager:removeNewChatUin(CurSelectFansUin);
		UpdateChatRedTag();
	end

	UpdateFrientChatBox();
end

------------------------------------------------------FAQ--------------------------------------------
local FAQ_Type = 1;		--1常见问题 2 账号问题 3充值问题
function FAQBtn_OnClick()
	getglobal("FriendUIFrameRightFAQInputShortcut"):Hide();
	local content = this:GetClientString().."#n#r\n";
	content = "#cf4b222"..GetS(3522)..":#n "..content;
	AccountManager:addMyChat(1000, content);
	UpdateFrientChatBox();
end

function FAQTypeBtn_OnClick()
	local type =  this:GetClientID();
	if getglobal("FriendUIFrameRightFAQInputShortcut"):IsShown() and type == FAQ_Type then
		getglobal("FriendUIFrameRightFAQInputShortcut"):Hide();
	else
		FAQ_Type = type   ;
		if ns_advert.server_fqa then		--已经拉取
			UpdateFAQ();
		else
			WWW_file_getFQA(UpdateFAQ);
			getglobal("LoadLoopFrame"):Show();
		end
	end
end

function UpdateFAQ()
	if getglobal("LoadLoopFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Hide();
	end

	if getglobal("FriendUIFrameLeftAttention"):IsShown() and CurSelectAttentionUin == 1000 then
		if #(ns_advert.server_fqa) > 0 then
			local type = this:GetClientID();
			local t = ns_advert.server_fqa[FAQ_Type];
			for i=1, 10 do
				local btn = getglobal("FriendUIFrameRightFAQInputShortcutBtn"..i);
				if i <= #(t) then
					btn:Show();
					local name = getglobal(btn:GetName().."Name");
					name:SetText(t[i].q);
					btn:SetClientString(t[i].a);
				else
					btn:Hide();
				end
			end
			getglobal("FriendUIFrameRightFAQInputShortcut"):Show();
			getglobal("FriendUIFrameRightFAQInputShortcutArrow"):SetPoint("topleft", "FriendUIFrameRightFAQInputShortcut", "bottomleft", 45+(FAQ_Type-1)*226, -3);
		else
			ShowGameTips("拉取错误", 3);
		end
	end
end

function FriendUIFrameRightFAQInput_OnHide()
	HideFAQ();
end

function HideFAQ()
	if getglobal("LoadLoopFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Hide();
	end

	getglobal("FriendUIFrameRightFAQInputShortcut"):Hide();
end

function UpdateCaptainNotice()
	local code = ClientMgr:getCaptainNoticeCode();
	for i=1, #(ns_advert.server_config.msg1000) do
		if code < ns_advert.server_config.msg1000[i].id then
			local content = ns_advert.server_config.msg1000[i].txt.."#n#r\n";
			content = "#cf4b222"..GetS(3522)..":#n "..content;
			AccountManager:addMyChat(1000, content);
		end
	end
end

function GetCaptainNoticeMaxCode()
	if  ns_advert and ns_advert.server_config and ns_advert.server_config.msg1000 then
		--normal
	else
		return 0;
	end

	local noticeCode = 1;
	for i=1, #(ns_advert.server_config.msg1000) do
		if  noticeCode < ns_advert.server_config.msg1000[i].id then
			noticeCode = ns_advert.server_config.msg1000[i].id;
		end

	end

	return noticeCode;
end
------------------------------------FriendUIFrameRightChat-------------------------------------------
function FriendUIFrameRightChat_OnLoad()
	this:setUpdateTime(1);
	this:RegisterEvent("GE_OFFLINE_CHAT");
end

local getOfflineChatTime = 3;	--打开聊天面板时3s拉取一次聊天信息
function FriendUIFrameRightChat_OnUpdate()
	getOfflineChatTime = getOfflineChatTime - arg1;
	if getOfflineChatTime <= 0 then
		BuddyManager:getOfflineChat();
		getOfflineChatTime = 3;
	end
end

function FriendUIFrameRightChat_OnEvent()
	if arg1 == "GE_OFFLINE_CHAT" then
		if getglobal("FriendUIFrameRightChat"):IsShown() then
			UpdateFrientChatBox();
			if getglobal("FriendUIFrameLeftAttention"):IsShown() and CurSelectAttentionUin ~= 0 then
				BuddyManager:removeNewChatUin(CurSelectAttentionUin);
			end
			if getglobal("FriendUIFrameLeftFans"):IsShown() and CurSelectFansUin ~= 0 then
				BuddyManager:removeNewChatUin(CurSelectFansUin);
			end
		end
		UpdateChatRedTag();
	end
end

function UpdateChatRedTag()
	--[[
	local redTag = getglobal("InteractiveBtnRedTag");
	local redTag1 = getglobal("MiniLobbyFrameBottomBuddyRedTag");

	local newChatTpye = BuddyManager:getNewChatType();
	--迷你队长公告
	if ClientMgr:getCaptainNoticeCode() < GetCaptainNoticeMaxCode() then
		newChatTpye = newChatTpye + 4;
	end
	if newChatTpye > 0 then
		redTag:Show();

		if not friendservice.enabled then
			redTag1:Show();
		end
	else
		redTag:Hide();

		if not friendservice.enabled then
			redTag1:Hide();
		end
	end

	if getglobal("RoomUIFrame"):IsShown() then
		redTag = getglobal("RoomUIFrameLeftFriendBtnRedTag");
		if newChatTpye > 0 then
			redTag:Show();
		else
			redTag:Hide();
		end
	elseif getglobal("FriendUIFrame"):IsShown() then
		redTag = getglobal("FriendUIFrameLeftRedTag");
		if newChatTpye > 0 then
			redTag:Show();
		else
			redTag:Hide();
		end

		local rightRedTag = getglobal("FriendUIFrameLeftTitleRightBtnRedTag");
		local leftRedTag = getglobal("FriendUIFrameLeftTitleLeftBtnRedTag");

		--粉丝
		if hasbit(newChatTpye, bit(2)) then
			rightRedTag:Show();
		else
			rightRedTag:Hide();
		end
		--好友或者队长公告
		if hasbit(newChatTpye, bit(1)) or hasbit(newChatTpye, bit(3)) then
			leftRedTag:Show();
		else
			leftRedTag:Hide();
		end
	end

	if getglobal("FriendUIFrameLeftAttention"):IsShown() then
		local num = GetAttentionNum();
		for i=1, num  do
			redTag = getglobal("Attention"..i.."RedTag");
			local uin = getglobal("Attention"..i):GetClientUserData(0);
			if BuddyManager:isNewChatUin(uin) or ( hasbit(newChatTpye, bit(3)) and uin == 1000 )then
				if not redTag:IsShown() then
					redTag:Show();
				end
			else
				redTag:Hide();
			end
		end
	end

	if getglobal("FriendUIFrameLeftFans"):IsShown() then
		local num = AccountManager:getFansMsgNum();
		if num > FANS_NUM_MAX then
			num = FANS_NUM_MAX;
		end
		for i=1, num  do
			redTag = getglobal("Fans"..i.."RedTag");
			local fansInfo = AccountManager:getFansInfo(i-1);
			if fansInfo ~= nil then
				if BuddyManager:isNewChatUin(fansInfo.uin) then
					if not redTag:IsShown() then
						redTag:Show();
					end
				else
					redTag:Hide();
				end
			else
				redTag:Hide();
			end
		end
	end

	if getglobal("FriendUIFrameLeftSearch"):IsShown() then
		local buddyInfo = BuddyManager:getWatchBuddyInfo();
		if buddyInfo == nil then return; end;

		redTag = getglobal("FriendUIFrameLeftSearchResultBtnRedTag");
		if BuddyManager:isNewChatUin(buddyInfo:getUin()) then
			if not redTag:IsShown() then
				redTag:Show();
			end
		else
			redTag:Hide();
		end
	end
	]]
end

function FriendUIFrameRightChat_OnShow()
	local chatEditBkg = getglobal("FriendUIFrameRightChatInputChatEditBkg");
	local chatEdit	= getglobal("FriendUIFrameRightChatInputChatEdit");
	local downAchiveTitle = getglobal("FriendUIFrameRightDownAchiveTitle");
	chatEditBkg:Show();
	chatEdit:Show();
	downAchiveTitle:Hide();

	--[[
	if getglobal("FriendUIFrameLeftAttention"):IsShown() and CurSelectAttentionUin ~= 0 then
		BuddyManager:removeNewChatUin(CurSelectAttentionUin);
		UpdateChatRedTag();
	end
	if getglobal("FriendUIFrameLeftFans"):IsShown() and CurSelectFansUin ~= 0 then
		BuddyManager:removeNewChatUin(CurSelectFansUin);
		UpdateChatRedTag();
	end

	UpdateFrientChatBox();
	]]
end

function UpdateFrientChatBox()
	local uin = 0;
	if getglobal("FriendUIFrameLeftAttention"):IsShown() then
		uin = CurSelectAttentionUin;
	elseif getglobal("FriendUIFrameLeftFans"):IsShown() then
		uin = CurSelectFansUin;
	end
	local text = BuddyManager:getFriendChat(uin);
	local chatRich = getglobal("FriendChatBoxContent");
	chatRich:SetText(text, 255, 255, 255);
	local lines = chatRich:GetTextLines();
	if lines <= 16 then
		getglobal("FriendChatBoxPlane"):SetSize(640, 500);
		getglobal("FriendChatBoxContent"):SetSize(640, 500);
	else
		getglobal("FriendChatBoxPlane"):SetSize(640, 500+(lines-16)*31);
		getglobal("FriendChatBoxContent"):SetSize(640, 500+(lines-16)*31);
	end

	getglobal("FriendChatBoxPlane"):SetPoint("bottom", "FriendChatBox", "bottom", 0, 0);
	if lines <= 16 then
		getglobal("FriendChatBox"):setCurOffsetY(0);
	else
		getglobal("FriendChatBox"):setCurOffsetY(-(lines-16)*31);
	end
end

--送花
function FriendUIFrameRightChatFlowerBtn_OnClick()
end

--邀请
function FriendUIFrameRightChatInviteBtn_OnClick()
end

--切换到好友下载
--[[
function FriendUIFrameRightChatDownBtn_OnClick()
	getglobal("FriendUIFrameRightChat"):Hide();

	local uin = 0
	if getglobal("FriendUIFrameLeftAttention"):IsShown() then
		uin = CurSelectAttentionUin;
	elseif getglobal("FriendUIFrameLeftFans"):IsShown() then
		uin = CurSelectFansUin;
	end
	if uin > 0 then
		SetCurFriendAchiveInfo(uin);
	else
		getglobal("FriendUIFrameRightDownAchive"):Show();
	end
end
]]

-------------------------------------FriendUIFrameRightDownAchive-------------------------------
local FRIEND_ACHIVE_MAX = 10;
local CurSelectAchiveIndex = 0;
local t_friendShareAchiveList = {};

function SetCurFriendAchiveInfo(uin)
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end
	if BuddyManager:requestBuddyWatch(uin) then
		if not getglobal("FriendUIFrameRightDownAchive"):IsShown() then
			getglobal("FriendUIFrameRightDownAchive"):Show();
		end
	end
end

function FriendUIFrameRightDownAchive_OnLoad()
	this:RegisterEvent("GE_WATCHBUDDY_SUCCESS");
	for i=1, FRIEND_ACHIVE_MAX do
		local attention = getglobal("Achive"..i);
		attention:SetPoint("topleft", "DownAchiveBoxPlane", "topleft", 0, 8+100*(i-1));
	end
end

function FriendUIFrameRightDownAchive_OnEvent()
	if arg1 == "GE_WATCHBUDDY_SUCCESS" then
		if getglobal("LoadLoopFrame"):IsShown() then
			getglobal("LoadLoopFrame"):Hide();
		end
		UpdateFriendShareAchiveList();
		local tips = getglobal("FriendUIFrameRightDownAchiveTips");
		if #(t_friendShareAchiveList) <= 0 then
			tips:Show();
			tips:SetText(GetS(3125));
		else
			tips:Hide();
		end
		if CurSelectAchiveIndex == 0 then
			CurSelectAchiveIndex = 1;
		end

	--	UpdateCheckAchive();
	--	UpdateDownAchive();

		if not getglobal("FriendUIFrame"):IsShown() then
			getglobal("FriendUIFrame"):Show();
		end
		--[[
		if not getglobal("FriendUIFrameRightDownAchive"):IsShown() then
			getglobal("FriendUIFrameRightDownAchive"):Show();
		end
		[]]

		local buddyInfo = BuddyManager:getWatchBuddyInfo();

		print("kekeke GE_WATCHBUDDY_SUCCESS", buddyInfo, SearchWatchUin);
		if buddyInfo == nil then return; end;

		local searchFrame = getglobal("FriendUIFrameLeftSearch");
		if buddyInfo:getUin() == SearchWatchUin then
			SearchWatchUin = 0;
			if not searchFrame:IsShown() then
				if getglobal("FriendUIFrameLeftAttention"):IsShown() then
					getglobal("FriendUIFrameLeftAttention"):Hide();
				elseif getglobal("FriendUIFrameLeftFans"):IsShown() then
					getglobal("FriendUIFrameLeftFans"):Hide();
				end

				searchFrame:Show();
			end
			UpdateSearchInfo();
		end
	end
end

function UpdateCheckAchive()
	for i=1, FRIEND_ACHIVE_MAX do
		local check = getglobal("Achive"..i.."Checked");
		if i == CurSelectAchiveIndex then
			check:Show();
		else
			check:Hide();
		end
	end
end

function UpdateFriendShareAchiveList()
	t_friendShareAchiveList = {};
	local buddyInfo = BuddyManager:getWatchBuddyInfo();
	if buddyInfo == nil then return; end;

	for i=1, buddyInfo:getWorldNum() do
		local worldDesc = buddyInfo:getWorldDesc(i-1);
		if worldDesc ~= nil and worldDesc.open == 1 then
			table.insert(t_friendShareAchiveList, worldDesc);
		end
	end
end

function FriendUIFrameRightDownAchive_OnShow()
	local chatEditBkg = getglobal("FriendUIFrameRightChatInputChatEditBkg");
	local chatEdit	= getglobal("FriendUIFrameRightChatInputChatEdit");
	local downAchiveTitle = getglobal("FriendUIFrameRightDownAchiveTitle");
	chatEditBkg:Hide();
	chatEdit:Hide();
	downAchiveTitle:Show();

	if not getglobal("FriendUIFrameRightDownAchiveChatBtn"):IsShown() then
		getglobal("FriendUIFrameRightDownAchiveChatBtn"):Show();
	end

	UpdateFriendShareAchiveList();
	getglobal("FriendUIFrameRightDownAchiveTips"):Hide();

	--[[
	local tips = getglobal("FriendUIFrameRightDownAchiveTips");
	local buddyNum = BuddyManager:getBuddyNum();
	if buddyNum <= 0 then
		tips:Show();
		tips:SetText(DefMgr:getStringDef(3124));
	else
		tips:Hide();
	end
	]]

	UpdateDownAchive();
end

function UpdateDownAchive()
	local DownAchiveBoxPlane = getglobal("DownAchiveBoxPlane");
	local achiveNum = #(t_friendShareAchiveList);
	if achiveNum-3 > 0 then
		DownAchiveBoxPlane:SetSize(275, 303+100*(achiveNum-3));
	else
		DownAchiveBoxPlane:SetSize(344, 303);
	end

	for i=1, FRIEND_ACHIVE_MAX do
		local achive = getglobal("Achive"..i);
		if i <= achiveNum then
			achive:Show();
			local gameModel = getglobal(achive:GetName().."GameModel");
			local name 	= getglobal(achive:GetName().."Name");

			local worldDesc = t_friendShareAchiveList[i];
			if worldDesc.owtype == 0 then
				gameModel:SetTexUV(822, 84, 76, 76);
			elseif worldDesc.owtype == 1 then
				gameModel:SetTexUV(901, 84, 76, 76);
			end
			name:SetText(worldDesc.owname);
			achive:SetClientUserData(0, i);
		else
			achive:Hide();
		end
	end

	UpdateDownAchiveInfo();
end

function UpdateDownAchiveInfo()
	local achiveNum = #(t_friendShareAchiveList);
	local achiveInfo = getglobal("FriendUIFrameRightDownAchiveAchiveInfo");
	if achiveNum <= 0 then
		achiveInfo:Hide();
	elseif CurSelectAchiveIndex <= achiveNum then
		achiveInfo:Show();
		local gameModel	= getglobal(achiveInfo:GetName().."GameModel");
		local fileSize 	= getglobal(achiveInfo:GetName().."FileSize");
		local downNum 	= getglobal(achiveInfo:GetName().."DownNum");
		local desc 	= getglobal(achiveInfo:GetName().."Desc");
		local version 	= getglobal(achiveInfo:GetName().."Version");
		local grade 	= getglobal(achiveInfo:GetName().."Grade");
		local tagIcon 	= getglobal(achiveInfo:GetName().."TagIcon");
		local tag 	= getglobal(achiveInfo:GetName().."Tag");
		local worldDesc = t_friendShareAchiveList[CurSelectAchiveIndex];
		if worldDesc == nil then return end
		
		SetGameModelIcon(gameModel, worldDesc.owtype);

		fileSize:SetText(string.format("%0.2f", worldDesc.fileSize/1048576).."M");
		----------StringBuilder-----
		downNum:SetText(GetS(3123).."#cffff00"..worldDesc.downloadNum.."#n"..GetS(502), 255, 255, 255);
		if worldDesc.memo ~= "" then
			desc:SetText(GetS(3015)..worldDesc.memo, 255, 255, 255);
		else
			desc:SetText(GetS(178), 255, 255, 255);
		end
		--版本号
		if hasUpdate2ShareVersion(worldDesc.owid, worldDesc.shareVersion) then
			version:SetText(GetS(503), 255, 255, 255);
		else
			version:Clear();
		end
		--评分
		SetArchiveGradeUI(grade, worldDesc.creditfloat);
		--Label
		local gameLabel = worldDesc.gameLabel;
		if gameLabel == 0 then
			gameLabel = GetLabel2Owtype(worldDesc.owtype);
		end
		SetRoomTag(tagIcon, tag, gameLabel);
	else
		achiveInfo:Hide();
	end
end

function FriendUIFrameRightDownAchive_OnHide()
	getglobal("LoadLoopFrame"):Hide();
	ClearDownAchive();
end

function ClearDownAchive()
	getglobal("DownAchiveBox"):resetOffsetPos();
	getglobal("FriendUIFrameRightDownAchiveAchiveInfo"):Hide();
	for i=1, FRIEND_ACHIVE_MAX do
		local achive = getglobal("Achive"..i);
		achive:Hide();
	end
	t_friendShareAchiveList = {};
	BuddyManager:ClearWatchBuddy();
end

--切换到好友聊天
function FriendUIFrameRightDownChatBtn_OnClick()
	getglobal("FriendUIFrameRightDownAchive"):Hide();
	getglobal("FriendUIFrameRightChat"):Show();
end

--点击好友存档
function AchiveBtnTemplate_OnClick()
	CurSelectAchiveIndex = this:GetClientUserData(0);
	UpdateCheckAchive();
	UpdateDownAchiveInfo();
end

--下载存档
function RoomUIFrameAchiveInfoDownBtn_OnClick()
	if getglobal("LoadLoopFrame"):IsShown() then
		return;
	end
	if ClientCurGame:isInGame() then
		ShowGameTips(GetS(43), 3);
		return;
	end

	if AccountManager:getMyWorldList():getDownWorldNum() >= DownMapMaxNum() then
		MessageBox(5, GetS(28));
		getglobal("MessageBoxFrame"):SetClientString( "下载存档满" );
		return;
	end
	
	if map.worldtype == 9 and AccountManager:getMyWorldList():getDownRecordNum() >= DownRecordMapMaxNum() then
		MessageBox(5, GetS(7571));
		getglobal("MessageBoxFrame"):SetClientString( "下载存档满" );
		return;
	end

	local netState = ClientMgr:getNetworkState();
	if netState == 0 then
		ShowGameTips(GetS(19), 3);
	elseif netState == 2 then
		MessageBox(11, GetS(21));
		getglobal("MessageBoxFrame"):SetClientString( "下载地图网络提示" );
	else
		AttentionDownAchive();
	end
end

function AttentionDownAchive()
	--[[
	if #(t_friendShareAchiveList) > 0 and CurSelectAchiveIndex <= #(t_friendShareAchiveList) then
		local worldInfo = t_friendShareAchiveList[CurSelectAchiveIndex];
		if ClientMgr:clientVersion() < ClientMgr:clientVersionFromStr(worldInfo.ownerCltVer) then
			ShowGameTips(GetS(426), 3);
			return;
		end
		if CheckShareVersion(worldInfo.owuin, worldInfo.createTime, worldInfo.shareVersion) then
			if AccountManager:requestDownWorld(worldInfo.owid) then
				IsNeedReset = true;
				IsDownWorld = true;

				ClientMgr:statisticsGameEvent("LoadWorld");

				getglobal("FriendUIFrame"):Hide();
				getglobal("LobbyFrame"):Show();
				getglobal("LobbyFrameArchiveFrame"):Show();
			else
				ShowGameTips(GetS(29), 3);
			end
		else
			ShowGameTips(GetS(504), 3);
		end
	end
	]]
end

function RoomBlacklistView_OnClick()
	BlacklistBtn_OnClick();
end