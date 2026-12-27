
--参数
local m_FriendChatParam = {
	ListOffsetY = 105,
};

IsTrackBtnClick = false;
--[[----------------------------------------------------------------------------
函 数 名: FriendChat_OpenFrame
功    能: 外部接口, 打开聊天界面
输入参数: uin: 当前点击的好友uin
--]]----------------------------------------------------------------------------
function FriendChat_OpenFrame(uin)
	Log("FriendChat_OpenFrame:");

	getglobal("FriendChatFrame"):Show();
end

--[[----------------------------------------------------------------------------
函 数 名: FriendChat_LoginRoomServer
功    能: 外部接口, 登陆房间服
输入参数: bIsLan: true: 局域网; false:外网
--]]----------------------------------------------------------------------------
function FriendChat_LoginRoomServer(bIsLan)
	print("FriendChat_LoginRoomServer, bIsLan = ", bIsLan);

	if AccountManager:loginRoomServer(bIsLan) then
		print("Successful:");
	end
end

--关闭主界面
function FriendChatFrameClose_OnClick()
	getglobal("FriendChatFrame"):Hide();
	for i=1, 50 do 
		local uiModelView = getglobal("ChatMessagesMsg" .. i .. "ShareFrameModel");
		local tActorBody = uiModelView:getActorbody(0);
		if tActorBody then 
			tActorBody:detachUIModelView(uiModelView, 0);
		end
	end 
end

function FriendChatFrame_OnLoad()
	this:RegisterEvent("GIE_RSCONNECT_RESULT");
	this:RegisterEvent("GIE_UPDATE_ROOM");

	FriendChat_FriendListLayout();
	FriendChat_TabBtnLayout();
end

function FriendChatFrame_OnEvent()
	if getglobal("FriendFrame"):IsShown() then
		Log("FriendChatFrame_OnEvent:");

		if arg1 == "GIE_RSCONNECT_RESULT" then
			--连接房间
			Log("GIE_RSCONNECT_RESULT:");
			local ge = GameEventQue:getCurEvent();
			local result = ge.body.roomseverdata.result;

			if result == 9 then
				--连接成功, 进入房间
				if not AccountManager:requestJoinWorld() then
					ShowGameTips(GetS(146), 3);
					return;
				end

				if Room_Data.cur_password ~= "" then
					Room_Data.password_record[roomDesc.owneruin] =Room_Data.cur_password;
					Room_Data.cur_password = "";
				end

				UIFrameMgr:hideAllFrame();
				ShowLoadingFrame();
			elseif result == 11 then
				--密码错误
				getglobal("LoadLoopFrame"):Hide();
				ShowGameTips(GetS(567), 3);
				getglobal("LinkRoomPassWordFrame"):Show();
			end
		elseif arg1 == "GIE_UPDATE_ROOM" then
			if not IsTrackBtnClick then return end 
			--刷新房间列表:按uin搜索房间回调
			Log("GIE_UPDATE_ROOM:");
			local ge = GameEventQue:getCurEvent();
			local result = ge.body.room.result;

			if result == 1 then
				--获取好友房间详情成功
				FriendChat_OnRespFriendRoom();
			end
			IsTrackBtnClick = false
		end
	end
end

function FriendChatFrame_OnUpdate()
	if getglobal("FriendFrame"):IsShown() then
		if NeedUpdateMyFriendList and getglobal("FriendChatFrame"):IsShown() then
			--放到"UpdateMyFriendList"中刷新
			--FrameChat_UpdateFriendList(true);
		elseif NeedUpdateFollowingPlayers and getglobal("FollowingPlayers"):IsShown() then
			--UpdateFollowingPlayers();
		elseif NeedUpdateAddingFriends and getglobal("FriendFrameAddFriendFrame"):IsShown() then
			--UpdateAddingFriends();
		elseif NeedUpdateQQAuthOrize and getglobal("FriendFrameQQAuthorizeFrame"):IsShown() then
			--UpdateQQAuthorize();
		end

		if NeedUpdateChatMessages and getglobal("FriendChatFrame"):IsShown() then
			--UpdateChatMessages(true);
		end

		--LLTODO:刷新下载地图进度
		UpdateShareMapDownBtnUI();
	end
end

function FriendChatFrame_OnShow()
	FriendChat_FriendTabBtnTemplate_OnClick(1);
	FrameChat_UpdateFriendList();
	InitMiniCaption();

	if getglobal("FriendChatFrameMainFuncFrame"):IsShown() then
		getglobal("FriendChatFrameMainFuncFrame"):Hide();
	end
	UpdateCanShowSkinDef();
end

function FriendChatFrame_OnHide()
	for i=1, 50 do 
		local tActorBody = UIActorBodyManager:getChatShareBody(ChattingFriendUin, i);
		if tActorBody then 
			local uiModelView = getglobal("ChatMessagesMsg" .. i .. "ShareFrameModel");
			tActorBody:detachUIModelView(uiModelView, 0);
			tActorBody:detachUIModelView(uiModelView, 1);
		end
	end
	ChattingFriendUin = -1;
end

--列表布局
function FriendChat_FriendListLayout()
	Log("FriendChat_FriendListLayout:");
	local boxUI = "FriendChatFrameMainList";
	local planeUI = boxUI .. "Plane";
	local y = 10;

	for i = 1, 999 do
		local itemUI = boxUI .. "Item" .. i;
		if not HasUIFrame(itemUI) then break; end

		local item = getglobal(itemUI);

		item:SetPoint("top", planeUI, "top", 0, y);
		y = y + m_FriendChatParam.ListOffsetY;
	end
end

--tab按钮布局
function FriendChat_TabBtnLayout()
	local firstUI = "FriendChatFrameMainTab";
	local nameIDs = {209, 9315};

	for i = 1, 2 do
		local btnUI = firstUI .. i;
		local name = getglobal(btnUI .. "Name");

		name:SetText(GetS(nameIDs[i]));
	end
end

--点击头像
function FriendChat_BasicInfoTemplateeHead_OnClick()

end

--tab按钮
function FriendChat_FriendTabBtnTemplate_OnClick(id)
	if id then id = id; else id = this:GetClientID(); end

	for i = 1, 2 do
		local firstUI = "FriendChatFrameMainTab";
		local btnUI = firstUI .. i;
		local name = getglobal(btnUI .. "Name");
		local num = getglobal(btnUI .. "Num");
		local checked = getglobal(btnUI .. "Selected");

		if i == id then
			--选中
			checked:Show();
			name:SetTextColor(108, 75, 59);
			num:SetTextColor(108, 75, 59);
		else
			checked:Hide();
			name:SetTextColor(179, 147, 105);
			num:SetTextColor(179, 147, 105);
		end
	end
end

--刷新好友列表: "UpdateMyFriendList" / "UpdateFriendEntry"
function FrameChat_UpdateFriendList(sort)
	print("FrameChat_UpdateFriendList:", sort);
	print(friendservice.myfriends);

	local count = 0;

	for i = 1, 999 do
		local itemUI = "FriendChatFrameMainListItem" .. i;
		if HasUIFrame(itemUI) == false then
			break;
		end

		local fridUi = getglobal(itemUI);
		if i <= #friendservice.myfriends then
			count = count + 1;

			local fridData = friendservice.myfriends[i];
			fridUi:Show();

			--详情
			if fridData.needpull == 1 then
				UpdateFriendEntry(fridUi, nil);
				getglobal(itemUI.."BasicInfoUin"):SetText(fridData.uin);
			else
				UpdateFriendEntry(fridUi, fridData);
			end

			--离线置灰
			if (not fridData.is_online) and fridData.uin ~= 1000 then  --offline
				getglobal(itemUI.."BasicInfoGenderIcon"):SetGray(true);
				getglobal(itemUI.."BasicInfoHeadIcon"):SetGray(true);
				getglobal(itemUI.."BasicInfoHeadFrameNormal"):SetGray(true);
				getglobal(itemUI.."BasicInfoHeadFramePushedBG"):SetGray(true);
				getglobal(itemUI.."BasicInfoHeadBkg"):SetGray(true);
				getglobal(itemUI.."BasicInfoStatus"):SetTextColor(135, 132, 122);
				getglobal(itemUI.."BasicInfoName"):SetTextColor(135, 132, 122);
				getglobal(itemUI.."BasicInfoUin"):SetTextColor(135, 132, 122);
				getglobal(itemUI.."BasicInfoBkg"):SetTextureTemplate("TexTemplate_hyxt_diban03");
			else
				getglobal(itemUI.."BasicInfoGenderIcon"):SetGray(false);
				getglobal(itemUI.."BasicInfoHeadIcon"):SetGray(false);
				getglobal(itemUI.."BasicInfoHeadFrameNormal"):SetGray(false);
				getglobal(itemUI.."BasicInfoHeadFramePushedBG"):SetGray(false);
				getglobal(itemUI.."BasicInfoHeadBkg"):SetGray(false);
				getglobal(itemUI.."BasicInfoStatus"):SetTextColor(18, 162, 76);
				getglobal(itemUI.."BasicInfoName"):SetTextColor(108, 75, 59);
				getglobal(itemUI.."BasicInfoUin"):SetTextColor(108, 75, 59);
				getglobal(itemUI.."BasicInfoBkg"):SetTextureTemplate("TexTemplate_hyxt_diban09");
			end

			--迷你队长特殊处理
			if fridData.uin == 1000 then
				getglobal(itemUI.."BasicInfoGenderIcon"):Hide();
				getglobal(itemUI.."BasicInfoStatus"):Hide();
			else
				getglobal(itemUI.."BasicInfoGenderIcon"):Show();
				getglobal(itemUI.."BasicInfoStatus"):Show();
			end

			--当前聊天的高亮
			if ChattingFriendUin == fridData.uin then
				getglobal(itemUI.."BasicInfoChecked"):Show();
			else
				getglobal(itemUI.."BasicInfoChecked"):Hide();
			end
		else
			fridUi:Hide();
		end
	end

	local totalHeight = count * m_FriendChatParam.ListOffsetY + 10;
	getglobal("FriendChatFrameMainListPlane"):SetHeight(math.max(totalHeight, 580));

	--2. 刷新在线好友数量显示
	FriendChat_SetFriendNumTxt();
end

--打开聊天消息界面:"EnterChat()"
function FriendChat_EnterChat(fridData)
	Log("FriendChat_EnterChat:");

	Log("ChattingFriendUin = " .. ChattingFriendUin);
	Log("uin = " .. fridData.uin);

	if ChattingFriendUin ~= fridData.uin then
		Log("Enter:");
		ChattingFriendUin = fridData.uin;

		getglobal("FriendChatFrameMainChat"):Show();

		--迷你队长特殊处理
		if ChattingFriendUin == 1000 then
			getglobal("FriendChatFrameMainMiniCaption"):Show();
			getglobal("FriendChatFrameMainBottom"):Hide();
		else
			getglobal("FriendChatFrameMainMiniCaption"):Hide();
			getglobal("FriendChatFrameMainBottom"):Show();
		end

		friendservice.haveReadChatTips = true;

		FrameChat_UpdateFriendList();

		UpdateChatMessages(true);

		ReqChatMessages(ChattingFriendUin);

		UpdateRedTags();
		SetChatMessageReaded(ChattingFriendUin);

		friendservice.save();
	end
end

--点击好友条目, 打开聊天界面:"FriendEntryBasicInfoTemplate_OnClick"
function FriendChat_BasicInfoTemplate_OnClick()
	local parentFrame = this:GetParentFrame();
	local index = parentFrame:GetClientID();
	local nCurrentFriendEntry = GetCurrentFriendEntry();
	local fridData = friendservice.myfriends[index];
	if nCurrentFriendEntry ~= index then
		for i=1, 50 do 
			local uiModelView = getglobal("ChatMessagesMsg" .. i .. "ShareFrameModel");
			local udActorBody = uiModelView:getActorbody(0);
			if udActorBody then 
				udActorBody:detachUIModelView(uiModelView, 0);
			end
		end 
	end

	SetCurrentFriendEntry(index);

	print("kekeke FriendEntryBasicInfoTemplate_OnClick", fridData)

	if fridData and fridData.needpull then
		Log("222:");
		local uin = tonumber(fridData.uin);

		local code, ret = BuddyManager:query_friend_info(uin);
		if code == ErrorCode.OK then
			OnFriendInfo(ret);
		else
			ShowGameTips(GetS(t_ErrorCodeToString[code]), 3)
		end
	elseif string.find(parentFrame:GetName(), "MainListItem") then  --我的好友
		Log("333:");
		local fridData = friendservice.myfriends[index];
		if fridData.uin ~= ChattingFriendUin then
			-- QuitChat();
			FriendChat_EnterChat(fridData);
		end
	end
end

--底部功能按钮
function FriendChatFrameMainBottomFuncBtn_OnClick()     --打开功能面板
	--1. 追踪按钮
	for i = 1, #(friendservice.myfriends) do
		if friendservice.myfriends[i].uin == ChattingFriendUin then
			--在线且在游戏中才显示追踪按钮
			if friendservice.myfriends[i].is_online then --friendservice.myfriends[i].is_online and friendservice.myfriends[i].is_ingame
				getglobal("FriendChatFrameMainFuncFrameBkg"):SetWidth(254);
				getglobal("FriendChatFrameMainFuncFrameFollowBtn"):Show();

			else
				getglobal("FriendChatFrameMainFuncFrameBkg"):SetWidth(170);
				getglobal("FriendChatFrameMainFuncFrameFollowBtn"):Hide();
			end

			break;
		end
	end

	--2. 屏蔽按钮
	FriendChat_UpdateIgnoreBtnState();


	getglobal("FriendChatFrameMainFuncFrame"):Show();
end

--刷新屏蔽按钮状态
function FriendChat_UpdateIgnoreBtnState()
	Log("FriendChat_UpdateIgnoreBtnState:");
	local name = getglobal("FriendChatFrameMainFuncFrameIgnoreBtnName");
	if FriendFrame_GetIgnoreState(ChattingFriendUin) then
		name:SetText(GetS(9313));	--已屏蔽
		name:SetTextColor(108, 75, 59);
	else
		name:SetText(GetS(9311));	--屏蔽
		name:SetTextColor(108, 75, 59);
	end
end

function FriendChatFrameMainBottomSeeBtn_OnClick()		--一键已读
	local needSave = false;

	MessageBox(5, GetS(9317), function(btn)
		if btn == 'left' then
			for i = 1, #(friendservice.myfriends) do
				local fridData = friendservice.myfriends[i];

				if SetChatMessageReaded(fridData.uin, true) then
					needSave = true;
				end
			end

			if needSave then
				friendservice.save();
			end

			UpdateRedTags();	
		end
	end);
end

function FriendChatFrameMainBottomEmojiBtn_OnClick()	--表情
	getglobal("ChatEmojiFrameMask"):Show();
end

--编辑框
function FriendChatFrameMainBottomChatEdit_OnFocusLost()
	
end

function FriendChatFrameMainBottomChatEdit_OnEnterPressed()
	FriendChatFrameMainBottomSendBtn_OnClick();
end

--发送按钮: old:"FriendFrameChatSendBtn_OnClick()"
function FriendChatFrameMainBottomSendBtn_OnClick()
	local text = getglobal("FriendChatFrameMainBottomChatEdit"):GetText();

	if CheckFilterString(text) then	--敏感词
		return;
	end

	if string_trim(text) ~= "" and ChattingFriendUin > 1000 then
		ReqSendChatMessage(AccountManager:getUin(), ChattingFriendUin, text);
	end

	getglobal("FriendChatFrameMainBottomChatEdit"):SetText("");
end

--功能面板----------------------------------------------------------------------------------
function FriendChatFrameMainFuncFrame_OnClick()
	getglobal("FriendChatFrameMainFuncFrame"):Hide();
end

--删除好友
function FriendChatFrameMainFuncFrameDelBtn_OnClick()
	Log("ChattingFriendUin = " .. ChattingFriendUin);
	MyFriend_DeleteFriendByUin(ChattingFriendUin);
	getglobal("FriendChatFrameMainFuncFrame"):Hide();
end

--屏蔽好友
function FriendChatFrameMainFuncFrameIgnoreBtn_OnClick()
	if FriendFrame_GetIgnoreState(ChattingFriendUin) then
		--ShowGameTips(GetS(9314), 3);	--已取消屏蔽
		FriendChat_SetIgnoreState(ChattingFriendUin, false);
	else
		--ShowGameTips(GetS(9313), 3);	--已屏蔽
		FriendChat_SetIgnoreState(ChattingFriendUin, true);
	end

	FriendChat_UpdateIgnoreBtnState();
	NeedUpdateMyFriendList = true;
end

function FriendChat_LoadIgnoreHistory() --获取屏蔽列表
	Log("FriendChat_LoadIgnoreHistory:");

	if ns_data.friend_ignore_list then

	else
		ns_data.friend_ignore_list = getkv("fil", "fil") or {};
	end
end

function FriendChat_SetIgnoreState(uin, bState)	--设置屏蔽状态
	Log("FriendChat_SetIgnoreState:");

	if uin then
		Log("uin = " .. uin);
		FriendChat_LoadIgnoreHistory();
		ns_data.friend_ignore_list[uin] = {};
		ns_data.friend_ignore_list[uin].state = bState;
		setkv("fil", ns_data.friend_ignore_list, "fil");
	end
end

function FriendChat_ChangeIgnoreState(uin)	--改变状态
	Log("FriendChat_ChangeIgnoreState:");

	if uin then
		Log("uin = " .. uin);
		FriendChat_LoadIgnoreHistory();

		local state = FriendFrame_GetIgnoreState(uin);
		state = not state;
		FriendChat_SetIgnoreState(uin, state);
	end
end

function FriendFrame_GetIgnoreState(uin)	--获取状态
	Log("FriendFrame_GetIgnoreState:");

	if uin then
		FriendChat_LoadIgnoreHistory();
		if ns_data.friend_ignore_list then
			for k, v in pairs(ns_data.friend_ignore_list) do
				if k == uin then
					Log("finded:");
					return v.state;
				end
			end
		end
	end

	return false;
end

--追踪----------------------------------------------------------------------------------
function CreateFriendRoomRequest(_path)
    --{{{

	local _server = AccountManager:getRoomServerUrl();

	local builder = {
		server = _server,
		path = _path,
		url = _server.._path,
		authparams = "",

		addparam = function(self, name, value, url_escape)

			if #self.authparams > 0 then
				self.url = self.url.."&";
				self.authparams = self.authparams.."&";
			else
				self.url = self.url.."?";
			end

			if url_escape then
				self.url = self.url..name.."="..gFunc_urlEscape(value);
			else
				self.url = self.url..name.."="..value;
			end

			self.authparams = self.authparams..name.."="..value;

			return self;
		end,

		finish = function(self)
			local md5 = gFunc_getmd5(self.authparams.."f5711eb1640712de051e5aedc35329c3");
			self.url = self.url.."&auth="..md5;
			print("friend req = "..self.url);
			return self.url;
		end,
	};

	return builder;
    --}}}
end

function FriendChatFrameMainFuncFrameFollowBtn_OnClick()
	if ClientCurGame:isInGame() then	--已经在存档内了
		ShowGameTips(GetS(1204), 3);
		return;
	end
	IsTrackBtnClick = true;
	FriendChat_ReqFriendRoomByUin(ChattingFriendUin);

end

--查询好友所在联机房间信息
function FriendChat_ReqFriendRoomByUin(uin, userdata)
    --{{{
	print("FriendChat_ReqFriendRoomByUin: " .. uin);

	local url = CreateFriendRoomRequest("/server/room")
					:addparam("cmd", "query_friend_room")
					:addparam("des_uin", uin)
					:addparam("src_uin", AccountManager:getUin())
					:finish();

	getglobal("LoadLoopFrame"):Show();
	ns_http.func.rpc_string_raw(url, FriendChat_RespFriendRoomByUin, userdata);
    --}}}
end

function FriendChat_RespFriendRoomByUin(retstr, userdata)
	getglobal("LoadLoopFrame"):Hide();

	local ret = JSON:decode(retstr);
	print("FriendChat_RespFriendRoomByUin ", ret);

	if ret then
		if ret.result == 0 then
			--查询好友房间成功
			local map_type = ret.map_type;
			local owner_uin = ret.owner_uin;
			print("map_type = ", map_type, "owner_uin = ", owner_uin);

			--根据"owner_uin"请求房间详情, 结果在事件"GIE_UPDATE_ROOM"中处理
			getglobal("LoadLoopFrame"):Show();
			if AccountManager:requestRoomListByUin(owner_uin) then
				getglobal("LoadLoopFrame"):Hide();
			else
				ShowGameTips(GetS(146), 3); --网络不稳定,请检查网络
			end
			--加入房间
			-- if AccountManager:requestConnectWorld(owner_uin, "") then
			-- 	-- ShowGameTips("加入房间成功", 3);
			-- 	getglobal("LoadLoopFrame"):Show();
			-- 	return;
			-- end

			return;
		end
	end
	ShowGameTips(GetS(9319), 3); --你的好友正在单机挖穿地球
	IsTrackBtnClick = false;
	if userdata and userdata.btnUI then
		local btn = getglobal(userdata.btnUI);
		local parentUI = btn:GetParentFrame():GetName();
		local statue = getglobal(parentUI .. "BasicInfoStatus");

		statue:SetText(GetS(9316));
		btn:Hide();
		btn:SetClientID(1);	--1: 单机挖穿地球
	end
end

function FriendChat_OnRespFriendRoom()
	Log("FriendChat_OnRespFriendRoom:");
	local roomNum = AccountManager:getNumRoom();

	if roomNum > 0 then
		--得到好友所在的房间的信息, 应该只有一个房间
		Log("roomNum = " .. roomNum);
		roomDesc = AccountManager:getIthRoom(0);

		if roomDesc then
			Log("111:");
			CurChooseRoomIdx = 1;	--这个全局变量套用room.lua中的, 为了复用函数"LinkRoomStartGame"和输入房间密码一套
			if roomDesc.password and roomDesc.password ~= "" then
				--要密码
				Log("222:");
				print(Room_Data.password_record);
				if Room_Data.password_record[roomDesc.owneruin] then
					Log("444:");
					LinkRoomStartGame(Room_Data.password_record[roomDesc.owneruin]);
				else
					getglobal("LinkRoomPassWordFrame"):Show();
				end
			else
				--不要密码
				Log("333:");
				LinkRoomStartGame("");
			end
		end
	end
end

function MyFriendEntryTemplateTrackBtn_OnClick()
	statisticsGameEvent(6002);
	local index = this:GetParentFrame():GetClientID();
	local fridData = friendservice.myfriends[index];

	if ClientCurGame:isInGame() then	--已经在存档内了
		ShowGameTips(GetS(1204), 3);
		return;
	end

	if fridData then
		print("OK:");
		local userdata = {btnUI = this:GetName(), };
		IsTrackBtnClick = true;
		FriendChat_ReqFriendRoomByUin(fridData.uin, userdata);
	end
end

--迷你队长问题选项----------------------------------------------------------------------------------
local MiniCaptionTypeIndex = nil;

function MiniCaptionQuestionBtnTemplate_OnClick()
	local a = this:GetClientString();
	local msg = {
		uin = 1000,
		text = a,
		time = os.time(),
	};
	AddChatMessage(msg.uin, msg);
	NeedUpdateChatMessages = true;
	getglobal("FriendChatFrameMainMiniCaptionQuestion"):Hide();
end

function UpdateMiniCaptionQuestions()
	getglobal("LoadLoopFrame"):Hide();

	local typeindex = MiniCaptionTypeIndex;

	if ChattingFriendUin == 1000 then
		if ns_advert.server_fqa and #(ns_advert.server_fqa) > 0 then
			local t = ns_advert.server_fqa[typeindex];
			for i=1, 10 do
				local btn = getglobal("FriendChatFrameMainMiniCaptionQuestionBtn"..i);
				if i <= #(t) then
					btn:Show();
					getglobal(btn:GetName().."Name"):SetText(t[i].q);
					btn:SetClientString(t[i].a);
				else
					btn:Hide();
				end
			end
			getglobal("FriendChatFrameMainMiniCaptionQuestion"):Show();
			getglobal("FriendChatFrameMainMiniCaptionQuestionArrow"):SetPoint("topleft", "FriendChatFrameMainMiniCaptionQuestion", "bottomleft", 74+(typeindex-1)*210, -3);
		else
			ShowGameTips(GetS(146), 3);
		end
	end
end

function InitMiniCaption()
	local t_TypeSid =  {3519, 3520, 3521};
	for i=1, #t_TypeSid do
		getglobal("FriendChatFrameMainMiniCaptionTypeBtn"..i.."Name"):SetText(GetS(t_TypeSid[i]));
	end

	for i=1, 5 do
		for j=1, 2 do
			local index = 2*(i-1)+j;
			local btn = getglobal("FriendChatFrameMainMiniCaptionQuestionBtn"..index);
			btn:SetPoint("topleft", "FriendChatFrameMainMiniCaptionQuestion", "topleft", (j-1)*288+20, (i-1)*57+19);
		end
	end
end

function MiniCaptionTypeBtnTemplate_OnClick(index)
	if index then index = index; else index = this:GetClientID(); end
	--local index = this:GetClientID();
	MiniCaptionTypeIndex = index;

	if index then
		Log("MiniCaptionTypeBtnTemplate_OnClick: index = " .. index);
		if ns_advert.server_fqa then		--已经拉取
			UpdateMiniCaptionQuestions();
		else
			getglobal("LoadLoopFrame"):Show();
			WWW_file_getFQA(UpdateMiniCaptionQuestions);
		end
	end
end

--在线好友数
function FriendChat_GetOnlineNum()
	Log("FriendChat_GetOnlineNum:");

	local sumNum = 0;
	if friendservice and friendservice.myfriends then
		for i = 1, #friendservice.myfriends do
			if friendservice.myfriends[i].is_online then
				sumNum = sumNum + 1;
			end
		end
	end

	return sumNum;
end

--设置好友数量文字
function FriendChat_SetFriendNumTxt()
	local txt = getglobal("FriendChatFrameMainTab1Num");
	local onlineNum = FriendChat_GetOnlineNum();
	local sumNum = #(friendservice.myfriends);
	local str = onlineNum .. "/" .. sumNum;

	txt:SetText(str);
end