
ChattingFriendUin = -1;

local emojis = {
	{code='#A106', icon='face1.png'},
	{code='#A101', icon='face2.png'},
	{code='#A104', icon='face3.png'},
	{code='#A102', icon='face4.png'},
	{code='#A103', icon='face5.png'},
	{code='#A105', icon='face6.png'},
};

MaxFriends = 120;
local MaxMessages = 50;

local FriendEntryHeight = 120;
local FriendFrame_FirstShow = true;
local m_nCurrentFriendEntry = 0; -- 当前聊天好友。跳转返回使用。
FriendFrame_CurTabIndex = nil;

NeedUpdateMyFriendList = false;
NeedUpdateChatMessages = false;
NeedUpdateFollowingPlayers = false;
NeedUpdateAddingFriends = false;
NeedUpdateQQAuthOrize = false;
NeedUpdateBlacklist = false;

IsFriendStatusRefrash = false;--判断是状态按钮点击
SelectFriendRefreshIndex = 0;
local refreshTime = 0;

local FriendEntryHeights = {
	["MyFriends"] = 98,
	["RecentPlaymate"] = 98,
	["NearbyFriends"] = 98,
	["FollowingPlayers"] = 98,
	["AddingFriends"] = 98,
	["QQAuthorizeBox"] = 110,
	["BlackListPanel"] = 98,
};

friendStatisticID = nil;
friendStatisticSrc = nil;

-- 最近玩伴
recentPlaymate = {
	player_Max = 20,
	playerUins = {},
	playersData = {},
	playersRoomName={},

	load = function ()
		if recentPlaymate.playerUins then
			recentPlaymate.getPlayersData();
		end
	end,

	setPlayerUin = function (uin)
		local isFriend = IsMyFriend(uin);
		if isFriend then return end;

		if recentPlaymate.playerUins then 
			for k,v in pairs(recentPlaymate.playerUins) do 
				if v == uin then 
					table.remove(recentPlaymate.playerUins,k);
					table.insert(recentPlaymate.playerUins,1,uin);
					recentPlaymate.playersRoomName[uin] = {};
					recentPlaymate.playersRoomName[uin] = RoomInteractiveData.curRoomName;
					var_dump(recentPlaymate.playersRoomName)
					return
				end
			end
		end

		local num = #recentPlaymate.playerUins;

		if num >=recentPlaymate.player_Max then 
			local t_uin = recentPlaymate.playerUins[recentPlaymate.player_Max];
			table.remove(recentPlaymate.playerUins,recentPlaymate.player_Max);
			table.remove(recentPlaymate.playersRoomName,t_uin);
		end

		table.insert(recentPlaymate.playerUins,1,uin);
		recentPlaymate.playersRoomName[uin] = {};
		recentPlaymate.playersRoomName[uin] = RoomInteractiveData.curRoomName;
		var_dump(recentPlaymate.playersRoomName)
	end,

	removePlayerByUin= function (uin)
		if recentPlaymate.playerUins then 
			for k,v in pairs(recentPlaymate.playerUins) do 
				if v == uin then
					table.remove(recentPlaymate.playerUins,k);
					recentPlaymate.playersRoomName[uin] ={};
					recentPlaymate.playersData[uin] ={};

					RecentPlaymate_SwitchIn();--重新刷新界面
				end
			end
		end
	end

}

function SetStatisticIdAndSrc(statisticid,str)
	friendStatisticID = statisticid;
	friendStatisticSrc = str;
end


function FriendFrame_OnLoad()
	RegisterServiceListeners();
	this:RegisterEvent("GIE_UPDATE_ROOM");

	if IsShouQChannel(ClientMgr:getApiId()) then
		getglobal("FriendFrameTabsQQAuthorizeBtn"):Show();
	else
		getglobal("FriendFrameTabsQQAuthorizeBtn"):Hide();
	end
end

function FriendFrame_OnEvent()
	if getglobal("FriendFrame"):IsShown() then
		if not IsFriendStatusRefrash then return end
		
		if arg1 == "GIE_UPDATE_ROOM" then
			local ge = GameEventQue:getCurEvent();
			local result = ge.body.room.result;

			if result == 1 then
				ShowFriendStatusRefresh();
			end
			SelectFriendRefreshIndex = 0;
			IsFriendStatusRefrash=false
		
		end
	end
end

function FriendFrame_OnShow()

	--游戏中调出界面时，显示鼠标
	if ClientCurGame:isInGame() and not getglobal("FriendFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end

	if FriendFrame_FirstShow then
		FriendFrame_FirstShow = false;

        if friendservice.is_show_fujin then
            if not friendservice.is_show_fujin() then
                getglobal("FriendFrameTabsTab3"):Hide();
            end
        else
            if ClientMgr:getPlatform() == PLATFORM_WIN32 or IsOverseasVer() then
                getglobal("FriendFrameTabsTab3"):Hide();
            end

        end
        -- if friendservice.is_show_cellphone then
        --     if not friendservice.is_show_cellphone() then
        --         getglobal("FriendFrameTabsTab2"):Hide();
        --     end
        -- else
        --     if ClientMgr:getPlatform() == PLATFORM_WIN32 or IsOverseasVer() then
        --         getglobal("FriendFrameTabsTab2"):Hide();
        --     end
        -- end

		local tabs = {"FriendFrameTabsTab1", "FriendFrameTabsTab2", "FriendFrameTabsTab3", "FriendFrameTabsTab4","FriendFrameTabsTab5"};
		DoLayout_ListV(tabs, 17);

		local tipsText = getglobal("FriendChatFrameMainChatTipsTxt");
		tipsText:SetText(GetS(4718), 168, 149, 121);

		if not friendservice.test then
			getglobal("FriendFrameTabsTab2Lock"):Show();
			getglobal("FriendFrameTabsTab3Lock"):Show();
			getglobal("FriendFrameTabsTab4Lock"):Show();
		end

		InitEmojis();
		InitFriendListLayout("MyFriends");
		InitFriendListLayout("RecentPlaymate");
		InitFriendListLayout("NearbyFriends");
		InitFriendListLayout("FollowingPlayers");
		InitFriendListLayout("AddingFriends");
		InitFriendListLayout("QQAuthorizeBox");
		InitFriendListLayout("BlackListPanel");

		FriendInitTabs();
		FriendSwitchTabs(1);
	end

	if not friendservice.myfriendsPulled then
		ReqMyFriendList(true);
	end

	UpdateRedTags();

	Log("LLDO:Sort:FriendList:begin:");
	var_dump(friendservice.myfriends);
	UpdateMyFriendList(true);
	var_dump(friendservice.myfriends);
	Log("LLDO:Sort:FriendList:end:");

	--自动刷新我的好友详细信息
	MyFriendsRefreshUpdate();

	UpdateQQAuthorizeBtnState();

	--LLDO:13岁保护模式特殊处理: 不让点击, 点击飘字
	if IsProtectMode() then
		getglobal("FriendFrameChatProtectTipFrame"):Show();
	else
		getglobal("FriendFrameChatProtectTipFrame"):Hide();
	end

	--LLDO:登陆房间服务器
	FriendChat_LoginRoomServer(false);

	ReqPlayerDatas(recentPlaymate.playerUins, respGetPlaymate, recentPlaymate.playerUins,{usecache=false})


end

function FriendFrame_OnHide()
	--游戏中关闭界面时，隐藏鼠标
	if ClientCurGame:isInGame() and not getglobal("FriendUIFrame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end

	friendservice.save();
	CancelAllDownloadingThumbnails();
	UpdateRedTags();
	-- m_nCurrentFriendEntry = 0;

	for i=1, 50 do 
		local uiModelView = getglobal("ChatMessagesMsg" .. i .. "ShareFrameModel");
		local udActorBody = uiModelView:getActorbody(0);
		if udActorBody then 
			udActorBody:detachUIModelView(uiModelView, 0);
		end
	end
	-- UIActorBodyManager:releaseFriendChatShareBody();

	-- SaveAvatarShareSeatInfo();
	SetOnNewStoreFramePostHide(nil);
end


function FriendFrame_OnUpdate()
	if getglobal("FriendFrame"):IsShown() then
		if NeedUpdateMyFriendList and getglobal("MyFriends"):IsShown() then
			UpdateMyFriendList(true);

		elseif NeedUpdateFollowingPlayers and getglobal("FollowingPlayers"):IsShown() then
			UpdateFollowingPlayers();

		elseif NeedUpdateAddingFriends and getglobal("ApplyAddFrame"):IsShown() then
			UpdateAddingFriends();
		elseif NeedUpdateQQAuthOrize and getglobal("FriendFrameQQAuthorizeFrame"):IsShown() then
			UpdateQQAuthorize();
		end

		if NeedUpdateChatMessages and getglobal("FriendChatFrame"):IsShown() then
			UpdateChatMessages(true);
		end

		--LLTODO:刷新下载地图进度
		UpdateShareMapDownBtnUI();

		
	end
end

function BlacklistFrame_OnUpdate()
	if NeedUpdateBlacklist and getglobal("BlacklistFrame"):IsShown() then
		ShowBlacklistDetail();
	end
end

function FriendFrameCloseBtn_OnClick()
	getglobal("FriendFrame"):Hide();
end

function UpdateQQAuthorizeBtnState()
	getglobal("FriendFrameTabsQQAuthorizeBtn"):Hide();
	if IsShouQChannel(ClientMgr:getApiId()) and not SdkManager:checkQQLogin(false) then
		getglobal("FriendFrameTabsQQAuthorizeBtn"):Show();
	end
end

function FriendEntryBasicInfoTemplate_OnClick()
	local parentFrame = this:GetParentFrame();
	local index = parentFrame:GetClientID();

	local fridData = friendservice.myfriends[index];
	if string.find(parentFrame:GetName(), "AddingFriends") then
		fridData = friendservice.askingAddFriendUsers[index];
	end
	print("kekeke FriendEntryBasicInfoTemplate_OnClick", fridData)
	if fridData and fridData.needpull then
		local uin = tonumber(fridData.uin);

		local code, ret = BuddyManager:query_friend_info(uin);
		if code == ErrorCode.OK then
			OnFriendInfo(ret);
		else
			ShowGameTips(GetS(t_ErrorCodeToString[code]), 3)
		end
	elseif string.find(parentFrame:GetName(), "MyFriendsEntry") then  --我的好友
		-- if ChattingFriendUin > 0 then
		-- 	local fridData = friendservice.myfriends[index];
		-- 	if fridData.uin ~= ChattingFriendUin then
		-- 		QuitChat();
		-- 		EnterChat(fridData);
		-- 	end
		-- end
	end
end

function FriendEntryBasicInfoTemplateHead_OnClick()
	local parentFrame = this:GetParentFrame():GetParentFrame();
	local index = parentFrame:GetClientID();
	if string.find(parentFrame:GetName(), "MyFriendsEntry") then  --我的好友
		local fridData = friendservice.myfriends[index];
		if fridData.uin ~= 1000 then
			SearchPlayerByUin(fridData.uin);
		end

	elseif string.find(parentFrame:GetName(), "NearbyFriendsEntry") then  --附近玩家
		local fridData = friendservice.nearbyFriends[index];
		SearchPlayerByUin(fridData.uin);
	elseif string.find(parentFrame:GetName(), "RecentPlaymateEntry") then  --最近玩伴
		local uin = recentPlaymate.playerUins[index];
		if uin then 
			SearchPlayerByUin(uin);
		end

	elseif string.find(parentFrame:GetName(), "FollowingPlayersEntry") then  --我的关注
		local fridData = friendservice.followingPlayers[index];
		SearchPlayerByUin(fridData.uin);

	elseif string.find(parentFrame:GetName(), "AddingFriendsEntry") then  --添加好友消息
		local fridData = friendservice.askingAddFriendUsers[index];
		if fridData then
			SearchPlayerByUin(fridData.uin);
		else
			local uin = friendservice.askingAddFriendUnreadUinSet[index];
			local code, ret = BuddyManager:query_friend_info(uin);
			if code == ErrorCode.OK then
				OnFriendInfo(ret);
			else
				ShowGameTips(GetS(t_ErrorCodeToString[code]), 3)
			end
		end
	end
end

--------------------------------------------- 标签栏 ---------------------------------------------

function FriendTabBtnTemplate_OnClick()
	local index = this:GetClientID();
	FriendSwitchTabs(index);
end

function FriendFrameTabsAddFriendBtn_OnClick()
	FriendSwitchTabs(5);
end

function FriendFrameTabsQQAuthorizeBtn_OnClick()
	FriendSwitchTabs(6);
end

function FriendInitTabs()
	getglobal("FriendFrameTabsTab1Txt"):SetText(GetS(4719));
	getglobal("FriendFrameTabsTab2Txt"):SetText(GetS(9326));
	getglobal("FriendFrameTabsTab3Txt"):SetText(GetS(4721));
	getglobal("FriendFrameTabsTab4Txt"):SetText(GetS(4722));
	getglobal("FriendFrameTabsTab5Txt"):SetText(GetS(3035));
end

function FriendSwitchTabs(index)

	if not friendservice.test then
		if index == 2 or index == 3 or index == 4 then
			ShowGameTips(GetS(4746), 3);
			index = FriendFrame_CurTabIndex;
		end
	end

	if FriendFrame_CurTabIndex ~= index then

		CancelAllDownloadingThumbnails();
		FriendFrame_CurTabIndex = index;

		getglobal("MyFriends"):Hide();
		getglobal("FriendFrameChat"):Hide();
		getglobal("FriendFrameTabsFriendCountText"):Hide();
		getglobal("RecentPlaymate"):Hide();
		getglobal("NearbyFriends"):Hide();
		getglobal("FollowingPlayers"):Hide();
		getglobal("FriendFrameAddFriendFrame"):Hide();
		getglobal("FriendFrameQQAuthorizeFrame"):Hide();

		if index == 1 then
			getglobal("MyFriends"):Show();
			if ChattingFriendUin > 0 then
				getglobal("FriendFrameChat"):Show();
			else
				getglobal("FriendFrameChat"):Hide();
			end
			getglobal("FriendFrameTabsFriendCountText"):Show();
			MyFriends_OnSwitchIn();
		elseif index == 2 then
			getglobal("RecentPlaymate"):Show();
			--PhonePlayers_OnSwitchIn();
			RecentPlaymate_SwitchIn();
			SetStatisticIdAndSrc(6000,"RecentPlaymate");
		elseif index == 3 then
			getglobal("NearbyFriends"):Show();
			NearbyFriend_OnSwitchIn();
			SetStatisticIdAndSrc(6000,"NearbyFriend");
		elseif index == 4 then
			getglobal("FollowingPlayers"):Show();
			FollowingPlayers_OnSwitchIn();
			SetStatisticIdAndSrc(6000,"FlollowingPlaysAddFriend");
		elseif index == 5 then
			getglobal("FriendFrameAddFriendFrame"):Show();
			AddingFriends_OnSwitchIn();
		elseif index == 6 then
			getglobal("FriendFrameQQAuthorizeFrame"):Show();
			QQAuthorize_OnSwitchIn();
		end

		for i = 1, 5 do
			if i == index then
				getglobal("FriendFrameTabsTab"..i.."Normal"):Hide();
				getglobal("FriendFrameTabsTab"..i.."Selected"):Show();
				getglobal("FriendFrameTabsTab"..i.."Txt"):SetTextColor(108, 75, 59);
			else
				getglobal("FriendFrameTabsTab"..i.."Normal"):Show();
				getglobal("FriendFrameTabsTab"..i.."Selected"):Hide();
				getglobal("FriendFrameTabsTab"..i.."Txt"):SetTextColor(179, 147, 105);
			end
		end
	end
end

--------------------------------------------- 迷你好友 ---------------------------------------------

function MyFriends_OnSwitchIn()
	UpdateMyFriendList();
end

function MyFriendEntryTemplateDeleteBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	local fridData = friendservice.myfriends[index];

	if fridData then
		MyFriend_DeleteFriendByUin(fridData.uin);
	end
end

function MyFriend_DeleteFriendByUin(uin)
	Log("MyFriend_DeleteFriendByIndex: uin = " .. uin);
	
	MessageBox(1, GetS(36), function(btn, uin)
		if btn == 'left' then
			ReqDeleteFriend(uin);
		end
	end, uin);
end

function MyFriendEntryTemplateChatBtn_OnClick(index)
	if index then index = index; else index = this:GetParentFrame():GetClientID(); end
	m_nCurrentFriendEntry = index;
	--local index = this:GetParentFrame():GetClientID();

	if index then
		Log("MyFriendEntryTemplateChatBtn_OnClick, index = " .. index);
		local fridData = friendservice.myfriends[index];
		--EnterChat(fridData);

		--new
		FriendChat_OpenFrame();
		FriendChat_EnterChat(fridData);
	end
end

function MyFriendListSorter(src, des)
	--Log("(LLTODO:)"..src.name..":".."src.last_chat = "..src.last_chat);
	--Log("(LLTODO:)"..des.name..":".."des.last_chat = "..des.last_chat);

	--if friendservice.myfriendsUnreadUinSet[src.uin] then
	--	Log("(LLTODO:)"..src.name..":".."有留言");
	--end

	-- 在线状态
	if src.is_online and (not des.is_online) then return true end
	if (not src.is_online) and des.is_online then return false end
	
	-- 最后留言
	if (src.last_chat or 0) > (des.last_chat or 0) then return true end
	if (src.last_chat or 0) < (des.last_chat or 0) then return false end

	--LLTODO:有留言放上面
	if friendservice.myfriendsUnreadUinSet[src.uin] and not friendservice.myfriendsUnreadUinSet[des.uin] then
		return true;
	end
	if not friendservice.myfriendsUnreadUinSet[src.uin] and friendservice.myfriendsUnreadUinSet[des.uin] then
		return false;
	end

	-- 游戏状态
	if src.is_ingame and (not des.is_ingame) then return true end
	if (not src.is_ingame) and des.is_ingame then return false end

	-- 名字排序
	return src.name < des.name;
end

--LLTODO:根据在线/离线排序
function MyFriendListSorterByLine(src, des)
	-- 在线状态
	if src.is_online and (not des.is_online) then return true end
	if (not src.is_online) and des.is_online then return false end

	-- 游戏状态
	if src.is_ingame and (not des.is_ingame) then return true end
	if (not src.is_ingame) and des.is_ingame then return false end

	-- 名字排序
	return src.name < des.name;
end


--LLTODO:是否有留言, 没有则按在线, 离线排序
function IsSortMyFriendsListByLine()
	local ListLen = #friendservice.myfriends;

	for i = 1, ListLen do
		local fridData = friendservice.myfriends[i];

		if friendservice.myfriendsUnreadUinSet[fridData.uin] then
			--有未读留言, 则不能按照在线/离线排序
			--Log("(LLTODO:)have un read msg. name = "..friendservice.myfriends[i].name);
			return;
		end
	end

	--按在线离线排序
	table.sort(friendservice.myfriends, MyFriendListSorterByLine);
end

function MergeNoPullFriendsUinList()
	local t = {};

	print("kekeke MergeNoPullFriendsUinList", friendservice.myfrienduins)
	--好友
	for uin, _ in pairs(friendservice.myfrienduins) do
		local fridData = GetFriendDataByUin(uin);
		if fridData == nil then
			local r = LuaInterface:lshift(1, friendservice.friend_relation.friend_eachother);  -- 双向好友(互为好友)

			local fridData = CreateFriendData();
			fridData.name = "???";
			fridData.uin = uin;
			fridData.gender = 0;
			fridData.is_online = false;
			fridData.is_ingame = false;
			fridData.headurl = nil;
			fridData.headskin = nil;
			fridData.headmodel = 0;
			fridData.headframe = nil;
			fridData.relation = DecodeRelation(r);
			fridData.needpull = 1;
			table.insert(t, fridData);
		else
			fridData.needpull = 2;
		end
	end

	for i=1, #t do
		table.insert(friendservice.myfriends, t[i]);
	end

	print("kekeke MergeNoPullFriendsUinList2222222222222", friendservice.myfriends)

	t = {};
	--申请列表
	for uin, _ in pairs(friendservice.askingAddFriendUnreadUinSet) do
		local fridData = GetAskingAddFriendUserByUin(uin);
		if fridData == nil then
			local r = LuaInterface:lshift(1, friendservice.friend_relation.friend_beapply);  -- 被申请(别人申请加我)

			local fridData = CreateFriendData();
			fridData.name = "???";
			fridData.uin = uin;
			fridData.gender = 0;
			fridData.is_online = false;
			fridData.is_ingame = false;
			fridData.headurl = nil;
			fridData.headskin = nil;
			fridData.headmodel = 0;
			fridData.headframe = nil;
			fridData.relation = DecodeRelation(r);
			fridData.needpull = 1;
			table.insert(t, fridData);
		end
	end

	for i=1, #t do
		table.insert(friendservice.askingAddFriendUsers, t[i]);
	end

	t = {};
	--我的关注
	if friendservice.followinguins then
		for uin, _ in pairs(friendservice.followinguins) do
			local fridData = GetFlowingPlayerData and GetFlowingPlayerData(uin) or nil;
			if fridData == nil then
				local r = LuaInterface:lshift(1, friendservice.friend_relation.friend_toattention);  -- 我关注别人

				local fridData = CreateFriendData();
				fridData.name = "???";
				fridData.uin = uin;
				fridData.gender = 0;
				fridData.is_online = false;
				fridData.is_ingame = false;
				fridData.headurl = nil;
				fridData.headskin = nil;
				fridData.headmodel = 0;
				fridData.headframe = nil;
				fridData.relation = DecodeRelation(r);
				fridData.needpull = 1;
				table.insert(t, fridData);
			end
		end

		for i=1, #t do
			table.insert(friendservice.followingPlayers, t[i]);
		end
	end
end

function MyFriendsRefreshUpdate()
	threadpool:work(function ()
		while getglobal("MyFriends"):IsShown() do
			--刷新好友的详细信息
			for i=1, 999 do
				if HasUIFrame("MyFriendsEntry"..i) == false then
					break;
				end
				local fridUi = getglobal("MyFriendsEntry"..i);

				local box = getglobal("MyFriends");
				local top = fridUi:GetRealTop();
				local boxtop = box:GetRealTop();

				if fridUi:IsShown() and top - boxtop <= 540 then
					local fridData = friendservice.myfriends[i];
					if fridData and fridData.needpull and fridData.needpull < 3 then
						fridData.needpull = fridData.needpull + 1;
						local code, ret = BuddyManager:query_friend_info(fridData.uin);
						if not getglobal("MyFriends"):IsShown() then return end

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

function UpdateMyFriendList(sort)
	print("UpdateMyFriendList:", sort);
	NeedUpdateMyFriendList = false;

	if sort then
		table.sort(friendservice.myfriends, MyFriendListSorter);
		-- IsSortMyFriendsListByLine();
	end
	EnsureHasMiniCaption();

	if sort then
		UpdateRedTags();
	end

	--MergeNoPullFriendsUinList();

	print("kekeke UpdateMyFriendList", friendservice.myfriends);

	getglobal("FriendFrameTabsFriendCountText"):SetText(#friendservice.myfriends.."/"..MaxFriends);

	local count = 0;

	for i = 1, 999 do
		if HasUIFrame("MyFriendsEntry"..i) == false then
			break;
		end

		local fridUi = getglobal("MyFriendsEntry"..i);
		if i <= #friendservice.myfriends then
			count = count + 1;

			local fridData = friendservice.myfriends[i];
			fridUi:Show();

			if fridData.needpull == 1 then 	--没有详细信息
				UpdateFriendEntry(fridUi, nil);
				getglobal(fridUi:GetName().."BasicInfoUin"):SetText(fridData.uin);
			else
				UpdateFriendEntry(fridUi, fridData);
			end

			if (not fridData.is_online) and fridData.uin ~= 1000 then  --offline
				getglobal(fridUi:GetName().."BasicInfoGenderIcon"):SetGray(true);
				getglobal(fridUi:GetName().."BasicInfoHeadIcon"):SetGray(true);
				getglobal(fridUi:GetName().."BasicInfoHeadFrameNormal"):SetGray(true);
				getglobal(fridUi:GetName().."BasicInfoHeadFramePushedBG"):SetGray(true);
				getglobal(fridUi:GetName().."BasicInfoHeadBkg"):SetGray(true);
				getglobal(fridUi:GetName().."BasicInfoStatus"):SetTextColor(135, 132, 122);
				getglobal(fridUi:GetName().."BasicInfoName"):SetTextColor(135, 132, 122);
				getglobal(fridUi:GetName().."BasicInfoUin"):SetTextColor(135, 132, 122);
				getglobal(fridUi:GetName().."BasicInfoBkg"):SetTextureTemplate("TexTemplate_hyxt_diban03");
			else
				getglobal(fridUi:GetName().."BasicInfoGenderIcon"):SetGray(false);
				getglobal(fridUi:GetName().."BasicInfoHeadIcon"):SetGray(false);
				getglobal(fridUi:GetName().."BasicInfoHeadFrameNormal"):SetGray(false);
				getglobal(fridUi:GetName().."BasicInfoHeadFramePushedBG"):SetGray(false);
				getglobal(fridUi:GetName().."BasicInfoHeadBkg"):SetGray(false);
				getglobal(fridUi:GetName().."BasicInfoStatus"):SetTextColor(18, 162, 76);
				getglobal(fridUi:GetName().."BasicInfoName"):SetTextColor(108, 75, 59);
				getglobal(fridUi:GetName().."BasicInfoUin"):SetTextColor(108, 75, 59);
				getglobal(fridUi:GetName().."BasicInfoBkg"):SetTextureTemplate("TexTemplate_hyxt_diban02");
			end

			--屏蔽图标
			local ignoreIcon = getglobal(fridUi:GetName() .. "ChatBtnIgnoreIcon");
			ignoreIcon:Hide();
			if fridData.uin ~= 1000 and FriendFrame_GetIgnoreState(fridData.uin) then
				ignoreIcon:Show();
			end

			local showDeleteBtn = true;
			local showChatBtn = true;

			if ChattingFriendUin > 0 or fridData.needpull == 1 then  --正在聊天
				--showDeleteBtn = false;
				--showChatBtn = false;
			end

			-- if fridData.is_online and fridData.uin ~= 1000 then 
			-- 	getglobal(fridUi:GetName().."TrackBtn"):Show();
			-- else
			-- 	getglobal(fridUi:GetName().."TrackBtn"):Hide();
			-- end

			if fridData.uin == 1000 then  --迷你队长
				getglobal(fridUi:GetName().."BasicInfoGenderIcon"):Hide();
				getglobal(fridUi:GetName().."BasicInfoStatus"):Hide();
				getglobal(fridUi:GetName().."RefreshBtn"):Hide();
				showDeleteBtn = false;
			else
				getglobal(fridUi:GetName().."BasicInfoGenderIcon"):Show();
				getglobal(fridUi:GetName().."BasicInfoStatus"):Show();
				getglobal(fridUi:GetName().."RefreshBtn"):Show();
			end

			if showDeleteBtn then
				getglobal(fridUi:GetName().."DeleteBtn"):Show();
			else
				getglobal(fridUi:GetName().."DeleteBtn"):Hide();
			end

			if showChatBtn then
				getglobal(fridUi:GetName().."ChatBtn"):Show();
			else
				getglobal(fridUi:GetName().."ChatBtn"):Hide();
			end

			getglobal(fridUi:GetName().."BasicInfoChecked"):Hide();

		else

			fridUi:Hide();
			UpdateFriendEntry(fridUi, nil);
		end
	end
	Log("好友显示个数"..count)
	local totalHeight = count * (FriendEntryHeights.MyFriends + 6);
	getglobal("MyFriendsPlane"):SetSize(1105, math.max(totalHeight, 551));

	--2. new:刷新上层的聊天界面
	if getglobal("FriendChatFrame"):IsShown() then
		FrameChat_UpdateFriendList(true);
	end
end

function UpdateRedTags()

	Log("UpdateRedTags");
	--print(friendservice.myfriendsUnreadUinSet);
	--print(friendservice.askingAddFriendUnreadUinSet);

	local needSave = false;

	for i = 1, 999 do
		if HasUIFrame("MyFriendsEntry"..i) == false then
			break;
		end

		if i <= #friendservice.myfriends then
			local fridData = friendservice.myfriends[i];

			--LLDO:处理屏蔽:屏蔽的好友不显示红点提示, 始终标为已读
			local bContinue = true;
			if FriendFrame_GetIgnoreState(fridData.uin) then
				Log("HaveIgnored:222:uin = " .. fridData.uin);
				if friendservice.myfriendsUnreadUinSet[fridData.uin] then
					friendservice.myfriendsUnreadUinSet[fridData.uin] = nil;
				end

				-- getglobal("MyFriendsEntry"..i.."ChatBtnRedTag"):Hide();
				-- getglobal("MyFriendsEntry"..i.."BasicInfoRedTag"):Hide();
				-- if getglobal("FriendChatFrame"):IsShown() then
				-- 	getglobal("FriendChatFrameMainListItem" .. i .. "BasicInfoRedTag"):Hide();
				-- end

				-- bContinue = false;
			end

			if bContinue then
				if getglobal("FriendFrame"):IsShown() and FriendFrame_CurTabIndex==1 and ChattingFriendUin==fridData.uin then
					if SetChatMessageReaded(fridData.uin, true) then
						needSave = true;
					end
				end

				if friendservice.myfriendsUnreadUinSet[fridData.uin] then
					if getglobal("MyFriendsEntry"..i.."ChatBtn"):IsShown() then
						getglobal("MyFriendsEntry"..i.."ChatBtnRedTag"):Show();
						getglobal("MyFriendsEntry"..i.."BasicInfoRedTag"):Hide()
					else
						getglobal("MyFriendsEntry"..i.."ChatBtnRedTag"):Show();
						getglobal("MyFriendsEntry"..i.."BasicInfoRedTag"):Show();
					end

					--LLDO:new:新聊天面板
					if getglobal("FriendChatFrame"):IsShown() then
						getglobal("FriendChatFrameMainListItem" .. i .. "BasicInfoRedTag"):Show();
					end
				else
					getglobal("MyFriendsEntry"..i.."ChatBtnRedTag"):Hide();
					getglobal("MyFriendsEntry"..i.."BasicInfoRedTag"):Hide();

					if getglobal("FriendChatFrame"):IsShown() then
						getglobal("FriendChatFrameMainListItem" .. i .. "BasicInfoRedTag"):Hide();
					end
				end
			end
		else
			getglobal("MyFriendsEntry"..i.."ChatBtnRedTag"):Hide();
		end
	end

	local count1 = 0;
	for uin, value in pairs(friendservice.myfriendsUnreadUinSet) do
		if value then
			count1 = count1 + 1;
		end
	end

	if getglobal("FriendFrame"):IsShown() and getglobal("ApplyAddFrame"):IsShown() then
		friendservice.askingAddFriendUnreadUinSet = {};
	end

	local count2 = 0;
	for uin, value in pairs(friendservice.askingAddFriendUnreadUinSet) do
		if value then
			count2 = count2 + 1;
		end
	end

	if count2 > 0 then
		getglobal("FriendFrameTabsAddFriendListBtnRedTag"):Show();
	else
		getglobal("FriendFrameTabsAddFriendListBtnRedTag"):Hide();
	end

	local count3 = 0;
	print("UpdateRedTags unreadQQAuthorize", friendservice.unreadQQAuthorize)
	if IsShouQChannel(ClientMgr:getApiId()) and not SdkManager:checkQQLogin(false) and friendservice.unreadQQAuthorize then
		count3 = 1;
	end

	if count3 > 0 then
		getglobal("FriendFrameTabsQQAuthorizeBtnRedTag"):Show();
	else
		getglobal("FriendFrameTabsQQAuthorizeBtnRedTag"):Hide();
	end

	if count1 + count2 + count3 > 0 then
		getglobal("MiniLobbyFrameBottomBuddyRedTag"):Show();
		getglobal("GongNengFrameFriendBtnRedTag"):Show();
	else
		getglobal("MiniLobbyFrameBottomBuddyRedTag"):Hide();
		getglobal("GongNengFrameFriendBtnRedTag"):Hide();
	end

	if needSave then
		friendservice.save();
	end
end


--------------------------------------------- LLTODO:好友分享处理 ---------------------------------------------
--全局变量, 保存地图信息
local g_FriendShareMaps = {};
local g_IsDownLoadingShareMaps = false;
local m_tFriendShareAvatarSeatInfos = {};
local m_nShareAvatarSeatId = 0;
local ACTOR_ATTACHED_TO_MODEL_INDEX=0;
-- 只记录[对方uin, map]映射表，而map则是[聊天信息(id∈[1,50], tableSeatInfo)]。
-- 切换好友，一条消息avatar信息为nil时拉取avatar，这两个场景会保存一次
local FILE_AVATAR_SHARE_SEAT_INFO="shareavatarseatinfo";
local MAP_SHARE_TYPE_MINIWORKS = 0;
local MAP_SHARE_TYPE_BATTLE_VICTORY = 1;
local MAP_SHARE_TYPE_BATTLE_FAILURE = 2;
local m_nCurrentMapShareType = MAP_SHARE_TYPE_MINIWORKS;
local SHARE_TYPE_TEXT=0;
local SHARE_TYPE_MAP=1;
local SHARE_TYPE_SKIN=2;
local SHARE_TYPE_RIDE=3;
local SHARE_TYPE_ROLE=4;
local SHARE_TYPE_AVATAR=5;
local SHARE_TYPE_SCREENSHOT =6;
local SHARE_TYPE_BATTLE_VICTORY=7;
local SHARE_TYPE_BATTLE_FAILURE=8;

-- 左侧切换好友是记录index
function SetCurrentFriendEntry(index)
	m_nCurrentFriendEntry = index;
end

-- 左侧切换好友是获取当前index，避开重复处理
function GetCurrentFriendEntry()
	return m_nCurrentFriendEntry;
end
 
--分享皮肤的消息
local function SkinShareMsgHandle(uiMsgFrame, tMsg)
	if not tMsg.extend_data then
		return false;
	end

	local url_decode_jsonStr = ns_http.func.url_decode(tMsg.extend_data);
	local base64_decode_jsonStr = ns_http.func.base64_decode(url_decode_jsonStr);
	local tShareParams = JSON:decode(base64_decode_jsonStr);

	if not (tShareParams and tShareParams.shareType == SHARE_TYPE_SKIN) then 
		return false;
	end

	local szUiMsgFrameName = uiMsgFrame:GetName();
	local szUiShareFrameName = szUiMsgFrameName .. "ShareFrame";
	local nMsgFrameId = tonumber(uiMsgFrame:GetClientID());
	print("SkinShareMsgHandle(): nMsgFrameId = ".. tostring(nMsgFrameId) .. " | " .. base64_decode_jsonStr);

	local uiShareFrame = getglobal(szUiShareFrameName);
	local uiShareText = getglobal(szUiShareFrameName .. "Text");
	local uiModelBkg = getglobal(szUiShareFrameName .. "ModelBkg");
	local uiModelView = getglobal(szUiShareFrameName .. "Model");
	local btnGoto = getglobal(szUiShareFrameName .. "GotoBtn");
	
	local nUin = friendservice.myfriends[m_nCurrentFriendEntry].uin;

	local nSkinId = tShareParams.skinId;
	if not nSkinId then
		return false;
	end

	local tSkinDef = DefMgr:getRoleSkinDef(nSkinId);
	if not tSkinDef then
		return false;
	end

	if nSkinId == 30 then 
		-- 柳仙儿背景
		-- uiModelBkg:SetTexture("ui/mobile/texture/bigtex_comm/dtxx_beijingtu01.png");
	end

	local udOldActorBody = UIActorBodyManager:getChatShareBody(nUin, nMsgFrameId);
	if udOldActorBody == nil then 
		udOldActorBody = uiModelView:getActorbody(ACTOR_ATTACHED_TO_MODEL_INDEX);
	end
	if udOldActorBody then 
		udOldActorBody:detachUIModelView(uiModelView, ACTOR_ATTACHED_TO_MODEL_INDEX);
	end

	local udSkinBody = UIActorBodyManager:newShareSkinBody(nUin, nMsgFrameId, nSkinId);	
	udSkinBody:attachUIModelView(uiModelView, ACTOR_ATTACHED_TO_MODEL_INDEX, false);	
	uiModelView:playActorAnim(100108, 0);

	if tSkinDef.ShowTimeEffect ~= nil then
		uiModelView:playEffect(tSkinDef.ShowTimeEffect, 0);
	end

	Log("SkinShareMsgHandle(): tostring(nMsgFrameId) = " .. tostring(nMsgFrameId));
	Log("SkinShareMsgHandle(): tostring(nSkinIndex) = " .. tostring(nSkinIndex));
	Log("SkinShareMsgHandle(): tostring(nSkinId) = " .. tostring(nSkinId));
	Log("SkinShareMsgHandle(): tostring(udOldActorBody) = " .. tostring(udOldActorBody));
	Log("SkinShareMsgHandle(): tostring(udSkinBody) = " .. tostring(udSkinBody));

	btnGoto:SetClientUserData(0, SHARE_TYPE_SKIN);
	btnGoto:SetPoint("bottomleft", szUiShareFrameName, "bottomleft", 101, -8);
	btnGoto:SetClientUserData(1, nSkinId);

	local szFormat = GetS(1511, tSkinDef.Name);
	szFormat = szFormat .. "\n" .. tSkinDef.Desc;
	-- szFormat = szFormat .. "\n" .. tostring(udSkinBody);
	uiShareText:SetText(szFormat);
	uiShareText:SetHeight(96);

	return true
end

--分享坐骑的消息
function RideShareMsgHandle(uiMsgFrame, tMsg)
	if not tMsg.extend_data then
		return false;
	end

	local url_decode_jsonStr = ns_http.func.url_decode(tMsg.extend_data);
	local base64_decode_jsonStr = ns_http.func.base64_decode(url_decode_jsonStr);
	local tShareParams = JSON:decode(base64_decode_jsonStr);

	if not (tShareParams and tShareParams.shareType == SHARE_TYPE_RIDE) then 
		return false;
	end

	local szUiMsgFrameName = uiMsgFrame:GetName();
	local szUiShareFrameName = szUiMsgFrameName .. "ShareFrame";	
	local nMsgFrameId = tonumber(uiMsgFrame:GetClientID());
	print("RideShareMsgHandle(): nMsgFrameId = ".. tostring(nMsgFrameId) .. " | " .. base64_decode_jsonStr);

	local uiShareFrame = getglobal(szUiShareFrameName);
	local uiShareText = getglobal(szUiShareFrameName .. "Text");
	local uiModelBkg = getglobal(szUiShareFrameName .. "ModelBkg");
	local uiModelView = getglobal(szUiShareFrameName .. "Model");
	local btnGoto = getglobal(szUiShareFrameName .. "GotoBtn");

	local uiHpIcon = getglobal(szUiShareFrameName .. "HpIcon");
	local uiHp = getglobal(szUiShareFrameName .. "Hp");
	local uiSpeedIcon = getglobal(szUiShareFrameName .. "SpeedIcon");
	local uiSpeed = getglobal(szUiShareFrameName .. "Speed");
	local uiJumpIcon = getglobal(szUiShareFrameName .. "JumpIcon");
	local uiJump = getglobal(szUiShareFrameName .. "Jump");

	local nUin = friendservice.myfriends[m_nCurrentFriendEntry].uin;

	local nHorseId = tShareParams.rideId;
	if nHorseId == nil or nHorseId <= 0 then 
		nHorseId = GetRideIdByIndex(1);
	end

	local nHorseLevel = tShareParams.rideLevel or AccountManager:getAccountData():getHorseLevel(nHorseId);
	if nHorseLevel == -1 then nHorseLevel = 1 end

	local udOldActorBody = UIActorBodyManager:getChatShareBody(nUin, nMsgFrameId);
	if udOldActorBody == nil then 
		udOldActorBody = uiModelView:getActorbody(ACTOR_ATTACHED_TO_MODEL_INDEX);
	end
	if udOldActorBody then 
		udOldActorBody:detachUIModelView(uiModelView, ACTOR_ATTACHED_TO_MODEL_INDEX);
	end

	local udHorseBody = UIActorBodyManager:newShareHorseBody(nUin, nMsgFrameId, nHorseId + nHorseLevel);
	udHorseBody:attachUIModelView(uiModelView, ACTOR_ATTACHED_TO_MODEL_INDEX, false);
	udHorseBody:setScale(0.5);
	uiModelView:setRotateAngle(40);
	uiModelView:playActorAnim(100108, 0);

	local tStoreHorseDef = DefMgr:getStoreHorseByID(nHorseId + nHorseLevel);
	if tStoreHorseDef == nil then 
		return false;
	end
	local tMonsterDef = DefMgr:getMonsterDef(tStoreHorseDef.BaseHorseID + nHorseLevel);
	local tHorseDef = DefMgr:getHorseDef(tStoreHorseDef.BaseHorseID + nHorseLevel);
	if tMonsterDef and tMonsterDef.Effect and tMonsterDef.Effect ~= "" then 
		uiModelView:playEffect(tMonsterDef.Effect, 0);
	end

	if tHorseDef then 
		uiHp:SetText(tHorseDef.MinHP);
		uiSpeed:SetText(tHorseDef.MinLandSpeed);
		uiJump:SetText(tHorseDef.MinJumpHeight);
		uiHpIcon:Show();
		uiHp:Show();
		uiSpeedIcon:Show();
		uiSpeed:Show();
		uiJumpIcon:Show();
		uiJump:Show();
	end

	for i=1, 3 do 
		local uiSkill = getglobal(szUiShareFrameName .. "Skill" .. i);
		local uiSkillIcon = getglobal(szUiShareFrameName .. "Skill" .. i .. "Icon");
		local uiSkillName = getglobal(szUiShareFrameName .. "Skill" .. i .. "Name");
		local tHorseAbilityDef = DefMgr:getHorseAbilityDef(tStoreHorseDef.Skill[i-1]);
		if tHorseAbilityDef then 
			uiSkill:SetClientID(tStoreHorseDef.Skill[i-1]);
			uiSkillIcon:SetTexture("ui/rideskillicons/" .. tHorseAbilityDef.Icon .. ".png");
			uiSkillName:SetText(tHorseAbilityDef.Name);
			uiSkill:Show();
			if i == 2 then 
				local uiSkillOne = getglobal(szUiShareFrameName .. "Skill1");
				uiSkillOne:SetPoint("topleft", uiHp:GetName(), "bottomright", -6, 2);
			elseif i == 3 then
				local uiSkillOne = getglobal(szUiShareFrameName .. "Skill1");
				uiSkillOne:SetPoint("topleft", uiHpIcon:GetName(), "bottomright", 2, 2);
			end
		else
			uiSkill:Hide();
		end
	end

	local szFormat = GetS(1513,  tMonsterDef.Name);
	-- szFormat = szFormat .. "\n" .. tostring(udHorseBody);
	uiShareText:SetText(szFormat);
	uiShareText:SetHeight(32);

	btnGoto:SetClientUserData(0, SHARE_TYPE_RIDE);
	btnGoto:SetClientUserData(1, nHorseId);
	btnGoto:SetClientUserData(2, nHorseLevel);
	btnGoto:SetPoint("bottomleft", szUiShareFrameName, "bottomleft", 101, -8);

	return true
end

local function HideRideShareFrameUi(szUiShareFrameName)
	local uiHpIcon = getglobal(szUiShareFrameName .. "HpIcon");
	local uiHp = getglobal(szUiShareFrameName .. "Hp");
	local uiSpeedIcon = getglobal(szUiShareFrameName .. "SpeedIcon");
	local uiSpeed = getglobal(szUiShareFrameName .. "Speed");
	local uiJumpIcon = getglobal(szUiShareFrameName .. "JumpIcon");
	local uiJump = getglobal(szUiShareFrameName .. "Jump");

	uiHpIcon:Hide();
	uiHp:Hide();
	uiSpeedIcon:Hide();
	uiSpeed:Hide();
	uiJumpIcon:Hide();
	uiJump:Hide();
	for i=1, 3 do 
		getglobal(szUiShareFrameName .. "Skill" .. i):Hide();
	end
end

--分享角色的消息
local function RoleShareMsgHandle(uiMsgFrame, tMsg)
	if not tMsg.extend_data then
		return false;
	end

	local url_decode_jsonStr = ns_http.func.url_decode(tMsg.extend_data);
	local base64_decode_jsonStr = ns_http.func.base64_decode(url_decode_jsonStr);
	local tShareParams = JSON:decode(base64_decode_jsonStr);

	if not (tShareParams and tShareParams.shareType == SHARE_TYPE_ROLE) then 
		return false;
	end

	local szUiMsgFrameName = uiMsgFrame:GetName();
	local szUiShareFrameName = szUiMsgFrameName .. "ShareFrame";
	local nMsgFrameId = tonumber(uiMsgFrame:GetClientID());
	print("RoleShareMsgHandle(): nMsgFrameId = ".. tostring(nMsgFrameId) .. " | " .. base64_decode_jsonStr);

	local uiShareFrame = getglobal(szUiShareFrameName);
	local uiShareText = getglobal(szUiShareFrameName .. "Text");
	local uiModelView = getglobal(szUiShareFrameName .. "Model");
	local btnGoto = getglobal(szUiShareFrameName .. "GotoBtn");
	local btnMore = getglobal(szUiShareFrameName .. "MoreBtn");

	local nUin = friendservice.myfriends[m_nCurrentFriendEntry].uin;
	
	local nRodeIndex = tShareParams.roleIndex;
	local nStorePlayerIndice = GetStorePlayerIndicesByIndex(nRodeIndex);
	local nGeniusLevel = AccountManager:getAccountData():getGenuisLv(nStorePlayerIndice);
	if nGeniusLevel < 0 then nGeniusLevel = 0 end

	local tRoleDef = DefMgr:getRoleDef(nStorePlayerIndice, nGeniusLevel);
	if tRoleDef == nil then
		return false;
	end

	local udOldActorBody = UIActorBodyManager:getChatShareBody(nUin, nMsgFrameId);
	if udOldActorBody == nil then 
		udOldActorBody = uiModelView:getActorbody(ACTOR_ATTACHED_TO_MODEL_INDEX);
	end
	if udOldActorBody then 
		udOldActorBody:detachUIModelView(uiModelView, ACTOR_ATTACHED_TO_MODEL_INDEX);
	end

	local udRoleBody = UIActorBodyManager:newShareRoleBody(nUin, nMsgFrameId, nStorePlayerIndice-1);
	udRoleBody:attachUIModelView(uiModelView, ACTOR_ATTACHED_TO_MODEL_INDEX, false);	
	uiModelView:playEffect(1038, 0);
	uiModelView:playActorAnim(100108, 0);

	local szFormat = GetS(1512, tRoleDef.Name);
	szFormat = szFormat .. "\n" .. tRoleDef.Name .. "：" .. tRoleDef.Desc;
	-- TODO
	-- 我拥有“读取角色技能名，技能描述（若角色没有技能，不出现该行）”
	-- 角色名：角色描述
	-- local szFormat = "我拥有“@1”特长的@2，可以将“@3”\n@4：@5"
	-- szFormat = string.gsub(szFormat, "@1", tRoleDef.GeniusName);
	-- szFormat = string.gsub(szFormat, "@2", tRoleDef.Name);
	-- szFormat = string.gsub(szFormat, "@3", tRoleDef.GeniusDesc);
	-- szFormat = string.gsub(szFormat, "@4", tRoleDef.Name);
	-- szFormat = string.gsub(szFormat, "@5", tRoleDef.Desc);	
	-- szFormat = szFormat .. "\n" .. tostring(udRoleBody);
	uiShareText:SetText(szFormat);
	uiShareText:SetHeight(120);

	btnGoto:SetClientUserData(0, SHARE_TYPE_ROLE);
	btnGoto:SetClientUserData(1, nRodeIndex);
	btnGoto:SetPoint("bottomleft", szUiShareFrameName, "bottomleft", 101, -8);

	return true
end

-- 分享Avatar消息
local function AvatarShareMsgHandle(uiMsgFrame, tMsg)
	if not tMsg.extend_data then
		return false;
	end

	local url_decode_jsonStr = ns_http.func.url_decode(tMsg.extend_data);
	local base64_decode_jsonStr = ns_http.func.base64_decode(url_decode_jsonStr);
	local tShareParams = JSON:decode(base64_decode_jsonStr);

	if not (tShareParams and tShareParams.shareType == SHARE_TYPE_AVATAR) then 
		return false;
	end

	local szUiMsgFrameName = uiMsgFrame:GetName();
	local szUiShareFrameName = szUiMsgFrameName .. "ShareFrame";
	local nMsgFrameId = tonumber(uiMsgFrame:GetClientID());
	print("AvatarShareMsgHandle(): nMsgFrameId = ".. tostring(nMsgFrameId) .. " | " .. base64_decode_jsonStr);

	local uiShareFrame = getglobal(szUiShareFrameName);
	local uiShareText = getglobal(szUiShareFrameName .. "Text");
	local uiModelView = getglobal(szUiShareFrameName .. "Model");
	local btnGoto = getglobal(szUiShareFrameName .. "GotoBtn");
	local btnMore = getglobal(szUiShareFrameName .. "MoreBtn");
	
	local nUin = friendservice.myfriends[m_nCurrentFriendEntry].uin;

	if not (tShareParams.seatInfo and tShareParams.avatarId) then
		return false;
	end
	local tAvatarSeatInfo = AvatarShareControl:SeatInfoRecover(tShareParams.seatInfo);
	print("AvatarShareMsgHandle(): tAvatarSeatInfo = ", tAvatarSeatInfo);

	local nAvatarId;
	if not tAvatarSeatInfo then 
		nAvatarId = tShareParams.avatarId;
		if not nAvatarId then 
			nAvatarId = 0; 
		end
		if tMsg.uin == AccountManager:getUin() then 
			-- 自己发出去的装扮，用自己的uin拉去数据
			tAvatarSeatInfo = deep_copy_table(AvatarShareControl:GetUinSeatInfo(tMsg.uin, nAvatarId));
		else
			-- 对方发过来的装扮，用对方的uin拉去数据
			tAvatarSeatInfo = deep_copy_table(AvatarShareControl:GetUinSeatInfo(nUin, nAvatarId));
		end
	end

	if m_tFriendShareAvatarSeatInfos == nil then 
		m_tFriendShareAvatarSeatInfos = {} 
	end
	local tShareAvatarSeatInfo = m_tFriendShareAvatarSeatInfos[nUin];
	if tShareAvatarSeatInfo == nil or next(tShareAvatarSeatInfo) == nil then 
		tShareAvatarSeatInfo = {} 
	end
	tShareAvatarSeatInfo[nMsgFrameId] = tAvatarSeatInfo;
	m_tFriendShareAvatarSeatInfos[nUin] = tShareAvatarSeatInfo;

	local udOldActorBody = UIActorBodyManager:getChatShareBody(nUin, nMsgFrameId);
	if udOldActorBody == nil then 
		udOldActorBody = uiModelView:getActorbody(ACTOR_ATTACHED_TO_MODEL_INDEX);
	end
	if udOldActorBody then 
		udOldActorBody:detachUIModelView(uiModelView, ACTOR_ATTACHED_TO_MODEL_INDEX);
	end

	local udAvatarBody = UIActorBodyManager:newShareAvatarBody(nUin, nMsgFrameId, nMsgFrameId);
	udAvatarBody = SeatInfoGetAvatarBody(udAvatarBody, deep_copy_table(tAvatarSeatInfo));
	uiModelView:setRotateAngle(40);
	udAvatarBody:attachUIModelView(uiModelView, ACTOR_ATTACHED_TO_MODEL_INDEX, false);

	-- local nRandomMotionIndex = (nMsgFrameId + nUin) %5 + 1;
	-- udAvatarBody:playAnimBySeqId(100400 + nRandomMotionIndex);

	local szFormat = GetS(1514);
	if tAvatarSeatInfo and tAvatarSeatInfo.skin and tAvatarSeatInfo.skin[0] and tAvatarSeatInfo.skin[0].cfg 
	and  tAvatarSeatInfo.skin[0].cfg.Sex and  tAvatarSeatInfo.skin[0].cfg.Sex == 2 then 
		szFormat = GetS(1515);
	else
		szFormat = GetS(1514);
	end
	-- szFormat = szFormat .. "\n" .. tostring(tAvatarSeatInfo) .. " | " .. tostring(nUin) .. " | " .. tostring(nAvatarId);
	-- szFormat = szFormat .. "\n" .. tostring(m_tFriendShareAvatarSeatInfos) .. "\n" .. tostring(tAvatarSeatInfo) .. "\n" .. tostring(tShareAvatarSeatInfo);
	-- szFormat = tostring(m_tFriendShareAvatarSeatInfos) .. "\n" .. tostring(tShareAvatarSeatInfo) .. "\n" .. tostring(tAvatarSeatInfo);
	uiShareText:SetText(szFormat);
	-- uiShareText:SetHeight(120);
	
	getglobal(szUiMsgFrameName .. "Text"):Hide();
	btnGoto:SetClientID(nMsgFrameId);
	btnGoto:SetClientUserData(0, SHARE_TYPE_AVATAR);
	btnGoto:SetClientUserData(2, nUin);
	btnGoto:SetPoint("bottomleft", szUiShareFrameName, "bottomleft", 16, -8);

	return true
end

-- 响应新消息
function OnSaveAvatarShareSeatInfo(nDesUin, tMsg, nMsgIndex)
	local szMsgHeadText = "ShareAvatar,id=";
	if tMsg and tMsg.text and string.len(tMsg.text) > 0 
	and string.find(tMsg.text, szMsgHeadText, 0, false) then 
		-- SaveAvatarShareSeatInfo(nDesUin);
		local nAvatarId = string.sub(tMsg.text, string.len(szMsgHeadText) + 1, -1);
		if not nAvatarId then 
			nAvatarId = 1;
		end
		if not m_tFriendShareAvatarSeatInfos then 
			m_tFriendShareAvatarSeatInfos = {};
		end
		local tShareAvatarSeatInfo = m_tFriendShareAvatarSeatInfos[nDesUin];
		if tShareAvatarSeatInfo == nil then 
			local jsonSeatInfo = getkv(nDesUin, FILE_AVATAR_SHARE_SEAT_INFO);
			Log("OnSaveAvatarShareSeatInfo(): jsonSeatInfo = " .. tostring(jsonSeatInfo));
			Log("\n");
			if jsonSeatInfo and string.len(jsonSeatInfo) > 0 then 
				tShareAvatarSeatInfo = JSON:decode(jsonSeatInfo);
			else
				tShareAvatarSeatInfo = {};
			end
		end

		local tAvatarSeatInfo;
		if AccountManager:getUin() == tMsg.uin then 
			tAvatarSeatInfo = deep_copy_table(AvatarShareControl:GetUinSeatInfo(tMsg.uin, nAvatarId));
		else
			tAvatarSeatInfo = deep_copy_table(AvatarShareControl:GetUinSeatInfo(nDesUin, nAvatarId));
		end
		-- 本地保存的映射表，存储的键是对方的uin
		tShareAvatarSeatInfo[nMsgIndex] = tAvatarSeatInfo;
		setkv(nDesUin, JSON:encode(tShareAvatarSeatInfo), FILE_AVATAR_SHARE_SEAT_INFO);
		Log("OnSaveAvatarShareSeatInfo(): nDesUin = " .. tostring(nDesUin) .. " | nMsgIndex = " .. tostring(nMsgIndex));
		Log("OnSaveAvatarShareSeatInfo(): tMsg.uin = " .. tostring(tMsg.uin));
		Log("OnSaveAvatarShareSeatInfo(): tostring(tShareAvatarSeatInfo) = " .. tostring(tShareAvatarSeatInfo));
		Log("OnSaveAvatarShareSeatInfo(): tostring(tAvatarSeatInfo) = " .. tostring(tAvatarSeatInfo));
		Log("OnSaveAvatarShareSeatInfo(): tostring(tShareAvatarSeatInfo[nMsgIndex]) = " .. tostring(tShareAvatarSeatInfo[nMsgIndex]));
		Log("OnSaveAvatarShareSeatInfo(): tostring(m_tFriendShareAvatarSeatInfos) = " .. tostring(m_tFriendShareAvatarSeatInfos));
		if m_tFriendShareAvatarSeatInfos then 
			m_tFriendShareAvatarSeatInfos[nDesUin] = tShareAvatarSeatInfo;
		end
	end
end

function ReleaseAvatarShareSeatInfo()
	print("ReleaseAvatarShareSeatInfo(): ");
	if friendservice and friendservice.myfriends then 
		for i=1, #friendservice.myfriends do 
			local nUin = friendservice.myfriends[i].uin;
			SaveAvatarShareSeatInfo(nUin);
			if m_tFriendShareAvatarSeatInfos[nUin] then
				m_tFriendShareAvatarSeatInfos[nUin] = nil;
			end
		end
	end

	m_tFriendShareAvatarSeatInfos = nil;
end

-- 左侧切换好友前，保存当前好友分享的avatar信息
function SaveAvatarShareSeatInfo(nUin)
	print("SaveAvatarShareSeatInfo(): nUin = " .. tostring(nUin));
	if nUin then 
		if m_tFriendShareAvatarSeatInfos and m_tFriendShareAvatarSeatInfos[nUin] then 
			setkv(nUin, JSON:encode(m_tFriendShareAvatarSeatInfos[nUin]), FILE_AVATAR_SHARE_SEAT_INFO);
		end
	else
		if friendservice and friendservice.myfriends then 
			for i=1, #friendservice.myfriends do 
				local nUin = friendservice.myfriends[i].uin;
				if m_tFriendShareAvatarSeatInfos and m_tFriendShareAvatarSeatInfos[nUin] then 
					setkv(nUin, JSON:encode(m_tFriendShareAvatarSeatInfos[nUin]), FILE_AVATAR_SHARE_SEAT_INFO);
				end
			end
		end
	end
end

-- 左侧切换好友后，更新切换好友分享的avatar信息
function UpdateAvatarShareSeatInfo(nUin)
	print("UpdateAvatarShareSeatInfo(): nUin = " .. tostring(nUin));
	if m_tFriendShareAvatarSeatInfos == nil then 
		m_tFriendShareAvatarSeatInfos = {}
	end

	local jsonSeatInfo = getkv(nUin, FILE_AVATAR_SHARE_SEAT_INFO);
	Log("UpdateAvatarShareSeatInfo(): jsonSeatInfo = " .. tostring(jsonSeatInfo));
	Log("\n");
	if jsonSeatInfo and string.len(jsonSeatInfo) > 0 then 
		m_tFriendShareAvatarSeatInfos[nUin] = JSON:decode(jsonSeatInfo);
	else
		m_tFriendShareAvatarSeatInfos[nUin] = {};
	end
end

local function VictoryMapShareMsgHandle(uiMsgFrame, tMsg)	
	m_nCurrentMapShareType = MAP_SHARE_TYPE_BATTLE_VICTORY;
	if not tMsg.extend_data then
		return false;
	end

	local url_decode_jsonStr = ns_http.func.url_decode(tMsg.extend_data);
	local base64_decode_jsonStr = ns_http.func.base64_decode(url_decode_jsonStr);
	local tShareParams = JSON:decode(base64_decode_jsonStr);

	if not (tShareParams and tShareParams.shareType == SHARE_TYPE_BATTLE_VICTORY) then 
		return false;
	end

	local szUiMsgFrameName = uiMsgFrame:GetName();
	local nMsgFrameId = tonumber(uiMsgFrame:GetClientID());
	print("VictoryMapShareMsgHandle(): nMsgFrameId = ".. tostring(nMsgFrameId) .. " | " .. base64_decode_jsonStr);

	local uiMsgText = getglobal(szUiMsgFrameName.."Text");
	local szUiShareMapFrameName = szUiMsgFrameName .. "ShareMapFrame";
	local uiShareMapFrame = getglobal(szUiShareMapFrameName);
	local uiPic = getglobal(szUiShareMapFrameName .. "Pic");

	local nFromowid = tShareParams.fromowid;
	if nFromowid == 0 then
		return false;
	end
	--先把文本设置一个初始值.
	uiMsgText:SetText(GetS(9327), 144, 101, 63);
	--拉取地图信息
	--Log("(LLTODO): msgData.text = "..msgData.text);
	--Log("(LLTODO): win = "..string.sub(msgData.text, string.len(szMsgHeadText) + 1, -1));
	owids = {nFromowid};
	local szUiShareMapFrameName = uiShareMapFrame:GetName();
	local userdata = {_ShareMapObjName = szUiShareMapFrameName, _msgData = msgData};

	ReqMapInfo(owids, RespFriendsShareMaps, userdata );  -- {'normal', 'select'} );

	return true;
end

local function FailureMapShareMsgHandle(uiMsgFrame, tMsg)
	m_nCurrentMapShareType = MAP_SHARE_TYPE_BATTLE_FAILURE;
	if not tMsg.extend_data then
		return false;
	end

	local url_decode_jsonStr = ns_http.func.url_decode(tMsg.extend_data);
	local base64_decode_jsonStr = ns_http.func.base64_decode(url_decode_jsonStr);
	local tShareParams = JSON:decode(base64_decode_jsonStr);

	if not (tShareParams and tShareParams.shareType == SHARE_TYPE_BATTLE_FAILURE) then 
		return false;
	end

	local szUiMsgFrameName = uiMsgFrame:GetName();
	local nMsgFrameId = tonumber(uiMsgFrame:GetClientID());
	print("FailureMapShareMsgHandle(): nMsgFrameId = ".. tostring(nMsgFrameId) .. " | " .. base64_decode_jsonStr);

	local uiMsgText = getglobal(szUiMsgFrameName.."Text");
	local szUiShareMapFrameName = szUiMsgFrameName .. "ShareMapFrame";
	local uiShareMapFrame = getglobal(szUiShareMapFrameName);
	local uiPic = getglobal(szUiShareMapFrameName .. "Pic");

	local nFromowid = tShareParams.fromowid;
	if nFromowid == 0 then
		return false;
	end
	--先把文本设置一个初始值.
	uiMsgText:SetText(GetS(9327), 144, 101, 63);
	--拉取地图信息
	--Log("(LLTODO): msgData.text = "..msgData.text);
	--Log("(LLTODO): win = "..string.sub(msgData.text, string.len(szMsgHeadText) + 1, -1));
	owids = {nFromowid};
	local szUiShareMapFrameName = uiShareMapFrame:GetName();
	local userdata = {_ShareMapObjName = szUiShareMapFrameName, _msgData = msgData};

	ReqMapInfo(owids, RespFriendsShareMaps, userdata );  -- {'normal', 'select'} );

	return true;
end

-- 分享地图
local function MapShareMsgHandle(uiMsgFrame, tMsg)
	m_nCurrentMapShareType = MAP_SHARE_TYPE_MINIWORKS;
	Log("MapShareMsgHandle:");
	Log("msgData.text = " .. tMsg.text);

	local ret = true;
	local szMsgHeadText = "ShareMap,wid=";		--协议头
	local szUiMsgFrameName = uiMsgFrame:GetName();
	local szUiShareMapFrameName = szUiMsgFrameName .. "ShareMapFrame";
	local uiShareMapFrame = getglobal(szUiShareMapFrameName);
	local uiHeadBkg = szUiMsgFrameName.."HeadBkg";
	local uiMsgText = getglobal(szUiMsgFrameName.."Text");

	-- msgData.text = "ShareMap,wid=1202591064106"; -- TODO
	if string.find(tMsg.text, szMsgHeadText) then --是分享地图消息
		--先把文本设置一个初始值.
		uiMsgText:SetText(GetS(9327), 144, 101, 63);

		--解析地图wid
		local wid = tonumber(string.sub(tMsg.text, string.len(szMsgHeadText) + 1, -1)) or 0;

		if 0 ~= wid then
			--拉取地图信息
			--Log("(LLTODO): msgData.text = "..msgData.text);
			--Log("(LLTODO): win = "..string.sub(msgData.text, string.len(szMsgHeadText) + 1, -1));
			owids = {wid};
			local szUiShareMapFrameName = uiShareMapFrame:GetName();
			local userdata = {_ShareMapObjName = szUiShareMapFrameName, _msgData = tMsg};

			ReqMapInfo(owids, RespFriendsShareMaps, userdata );  -- {'normal', 'select'} );
		else
			ret = false;
			getglobal(szUiMsgFrameName.."Bkg"):Show();
		end
	else
		ret = false;

		getglobal(szUiMsgFrameName.."Bkg"):Show();
	end

	return ret;
end

--拉取分享的地图信息回调
function RespFriendsShareMaps(aMaps, userdata)
	--maps即为获取的地图信息

	if aMaps and aMaps[1] and userdata then
		local map = aMaps[1];
		local szUiShareMapFrameName = userdata._ShareMapObjName;
		local msgData = userdata._msgData;
		local uiShareMapFrame = getglobal(szUiShareMapFrameName);
		local uiMsgFrame = uiShareMapFrame:GetParentFrame();
		local szUiMsgFrameName = uiMsgFrame:GetName();
		local uiTopText = getglobal(szUiShareMapFrameName .. "TopText");
		local uiBottomText = getglobal(szUiShareMapFrameName .. "BottomText");
		local uiPic = getglobal(szUiShareMapFrameName .. "Pic");

		--UI处理
		uiShareMapFrame:Show();
		getglobal(szUiMsgFrameName.."ArrowLeft"):Hide();
		getglobal(szUiMsgFrameName.."ArrowRight"):Hide();
		getglobal(szUiMsgFrameName.."Bkg"):Hide();

		--地图名
		local mapname = map.name or "";
		getglobal(szUiShareMapFrameName.."Name"):SetText(mapname);

		if m_nCurrentMapShareType == MAP_SHARE_TYPE_BATTLE_VICTORY then
			uiShareMapFrame:SetHeight(200);
			uiTopText:Show();
			uiTopText:SetText(GetS(1516, map.name));
			uiPic:SetPoint("topleft", uiTopText:GetName(), "bottomleft", 0, 0);

		elseif m_nCurrentMapShareType == MAP_SHARE_TYPE_BATTLE_FAILURE then
			uiShareMapFrame:SetHeight(200);
			uiTopText:Show();
			uiTopText:SetText(GetS(1517, map.name));
			uiPic:SetPoint("topleft", uiTopText:GetName(), "bottomleft", 0, 0);
			-- uiBottomText:Hide();
			-- uiBottomText:SetText("我在这个地图里被人欺负了！快来帮我呀~T.T");
			-- uiPic:SetPoint("topleft", szUiShareMapFrameName, "bottomleft", 0, 0);

		else
			uiTopText:Hide();
			uiShareMapFrame:SetHeight(137);
			uiPic:SetPoint("topleft", szUiShareMapFrameName, "topleft", 8, 8);
		end


		--标签:冒险/创造...
		local gameLabel = tonumber(map.label) or 0;
		if gameLabel == 0 then
			gameLabel = GetLabel2Owtype(map.worldtype or 0);
		end
		SetRoomTag(getglobal(szUiShareMapFrameName.."LabelIcon"), getglobal(szUiShareMapFrameName.."LabelName"), gameLabel);

		--缩略图
		GetMapThumbnail(map, szUiShareMapFrameName.."Pic");

		--作者名
		local authorName = map.author_name or "";
		getglobal(szUiShareMapFrameName.."AuthorName"):SetText(authorName);

		--下载量
		local download_num = map.download_count or 0;
		if  lang_show_as_K() and download_num > 1000 then
			getglobal(szUiShareMapFrameName.."Down"):SetText(string.format("%0.1f", download_num/1000).. 'K');
		elseif download_num > 10000 then
			getglobal(szUiShareMapFrameName.."Down"):SetText(string.format("%0.1f", download_num/10000)..GetS(3841)); --X.X万
		else
			getglobal(szUiShareMapFrameName.."Down"):SetText(tostring(download_num));
		end

		--更新下载按钮状态
		local funcBtn = getglobal(szUiShareMapFrameName.."FuncBtn");
		UpdateShareMapBtnDownloadState(funcBtn, map);
		--Log("szUiShareMapFrameName = "..szUiShareMapFrameName..",szUiMsgFrameName = "..szUiMsgFrameName..",mapName = "..mapname);

		--保存地图map
		local index = uiShareMapFrame:GetParentFrame():GetClientID();
		Log("LLTODO:RespFriendsShareMaps, index = "..index);
		table.insert(g_FriendShareMaps, {_map = map, _btnObj = funcBtn, _index = index, _friendUin = ChattingFriendUin})
	else
		--LLDO:拉取地图信息失败,20171021
	end
end

function UpdateShareMapBtnDownloadState(funcBtnUi, map)
	local funcBtnName = funcBtnUi:GetName();

	Log("UpdateShareMapBtnDownloadState "..funcBtnName);

	local state = GetMapDownloadBtnState(map);
	--Log("map owid="..map.owid.." download buttontype: "..state.buttontype..", state.progress:"..state.progress);

	getglobal(funcBtnName.."ProgressTex"):SetWidth(90 * (state.progress / 100.0));

	local size = map.size or 0;
	Log("UpdateFuncBtnDownloadState size:"..size);
	getglobal(funcBtnName.."Size"):SetText(string.format("%0.2f", size/1048576).."M"); --X.XXM

	local PicDown = getglobal(funcBtnName.."PicDown");	--LLTODO:下载、暂停图标
	local Normal = getglobal(funcBtnName.."Normal");
	local PushedBG = getglobal(funcBtnName.."PushedBG");
	local ProgressBarBkg = getglobal(funcBtnName.."ProgressBarBkg");
	local ProgressTex = getglobal(funcBtnName.."ProgressTex");
	local Size = getglobal(funcBtnName.."Size");
	local Enter = getglobal(funcBtnName.."Name1");
	local Down = getglobal(funcBtnName.."Name2");
	local Pause = getglobal(funcBtnName.."Name3");

	if state.buttontype == DOWNBTN_DOWNLOAD then  --显示下载按钮
		PicDown:Show();
		PicDown:SetTexUV("mngfg_jiantou02");
		Normal:SetTexUV("mngf_btn03");
		PushedBG:SetTexUV("mngf_btn03");
		ProgressBarBkg:Hide();
		ProgressTex:Hide();
		Size:Show();
		Down:Show();
		Enter:Hide();
		Pause:Hide();
	elseif state.buttontype == DOWNBTN_CONTINUE_DOWNLOAD then  --显示继续下载按钮
		PicDown:Show();
		PicDown:SetTexUV("mngfg_jiantou02");
		Normal:SetTexUV("mngf_btn03");
		PushedBG:SetTexUV("mngf_btn03");
		ProgressBarBkg:Show();
		ProgressTex:Show();
		Size:Show();
		Down:Show();
		Enter:Hide();
		Pause:Hide();
	elseif state.buttontype == DOWNBTN_PAUSE_DOWNLOAD then  --显示暂停按钮
		PicDown:Show();
		PicDown:SetTexUV("mngfg_zanting01");
		Normal:SetTexUV("mngf_btn04");
		PushedBG:SetTexUV("mngf_btn04");
		ProgressBarBkg:Show();
		ProgressTex:Show();
		Size:Show();
		Pause:Show();
		Down:Hide();
		Enter:Hide();
	elseif state.buttontype == DOWNBTN_ENTERWORLD then  --显示进入按钮
		PicDown:Hide();
		Normal:SetTexUV("mngf_btn05");
		PushedBG:SetTexUV("mngf_btn05");
		ProgressBarBkg:Hide();
		ProgressTex:Hide();
		Size:Hide();
		Enter:Show();
		Down:Hide();
		Pause:Hide();
	end
end

--根据UI索引查找保存的地图信息
function GetShareMapByUIIndex(index, firendUin)
	Log("GetShareMapByUIIndex, index = "..index..", firendUin="..firendUin);

	if index > 0 and g_FriendShareMaps and firendUin > 0 then
		local length = #g_FriendShareMaps;
		Log("length = "..length);
		for i = 1, length do
			if g_FriendShareMaps[i]._index == index and g_FriendShareMaps[i]._friendUin == firendUin then
				Log("GetShareMapByUIIndex Successful ");
				return g_FriendShareMaps[i]._map;
			end
		end
	end
end

--TODO : need to seperate skin, ride and role sharing
function ChatMsgShareFrameGotoBtn_OnClick()
	local nShareType = this:GetClientUserData(0);

	getglobal("MiniLobbyFrame"):Hide();
	if nShareType == 1 then
		--Map share
		-- MiniLobbyFrameCenterMiniWorks_OnClick();
		-- ShowMiniWorksMapDetailByMapID(nIndex);

	elseif nShareType == 2 then
		if not integer or integer < 0 then integer = 999 end
		NewStoreFrame_OnShow();
		NewStoreFrame_LeftBtnState(1);
		NewStoreFrameSkinTabBtn_OnClick(1);
		local nSkinId = this:GetClientUserData(1);
		local nSkinIndex = GetSkinIndexSkinID(nSkinId);
		local tSkinDef = GetCanShowSkinDef(nSkinIndex)
		if tSkinDef then 
			ShowNewSkinInfo(tSkinDef.ID);
		end

	elseif nShareType == 3 then
		NewStoreFrame_OnShow();
		NewStoreFrame_LeftBtnState(2);
		local nRideIndex = this:GetClientUserData(1);
		NewStoreFrame_SelectRide(GetRideTableIndex(nRideIndex));

	elseif nShareType == 4 then
		NewStoreFrame_OnShow();
		NewStoreFrame_LeftBtnState(3);
		local nRoleIndex = this:GetClientUserData(1);
		NewStoreFrame_SelectRoleHandle(nRoleIndex);

	elseif nShareType == 5 then
		NewStoreFrame_LeftBtnState(1);
		NewStoreFrameSkin_OpenAvator();
		local nMsgUin = this:GetClientUserData(2);
		AvatarShareControl:SetShareFromTag(1);

		SaveAvatarShareSeatInfo(nMsgUin);

		if m_tFriendShareAvatarSeatInfos then 
			local tShareAvatarSeatInfo = m_tFriendShareAvatarSeatInfos[nMsgUin];
			if tShareAvatarSeatInfo == nil then 
				tShareAvatarSeatInfo = {};
				m_tFriendShareAvatarSeatInfos[nMsgUin] = tShareAvatarSeatInfo;
			end
			if tShareAvatarSeatInfo then 
				local nMsgFrameId = this:GetClientID();
				local tAvatarSeatInfo = deep_copy_table(tShareAvatarSeatInfo[nMsgFrameId]);
				AvatarShareControl:SetStoreAvatarModel(tAvatarSeatInfo);
			end
		else
			m_tFriendShareAvatarSeatInfos = {};
			local tShareAvatarSeatInfo = {};
			local aMsgs = friendservice.chatMessages[nUin];
			local nMsgFrameId = this:GetClientID();
			local tMsg = aMsgs[nMsgFrameId];
			if tMsg and tMsg.extend_data then 

				local url_decode_jsonStr = ns_http.func.url_decode(tMsg.extend_data);
				local base64_decode_jsonStr = ns_http.func.base64_decode(url_decode_jsonStr);
				local tShareParams = JSON:decode(base64_decode_jsonStr);

				if not (tShareParams and tShareParams.shareType == SHARE_TYPE_AVATAR) then 
					return;
				end

				local tAvatarSeatInfo = AvatarShareControl:SeatInfoRecover(tShareParams.seatInfo);
				m_tFriendShareAvatarSeatInfos[nUin] = tShareAvatarSeatInfo;
				tShareAvatarSeatInfo[nMsgFrameId] = tAvatarSeatInfo;
				AvatarShareControl:SetStoreAvatarModel(tAvatarSeatInfo);
			end
		end

	end
	local nCurrentFriendEntry = m_nCurrentFriendEntry;
	local funcOnPostHide = function()	
		MyFriendEntryTemplateChatBtn_OnClick(nCurrentFriendEntry);
	end;
	SetOnNewStoreFramePostHide(funcOnPostHide);

	getglobal("FriendChatFrame"):Hide();
end

function ChatMsgShareFrameMoreBtn_OnClick()
	NewStoreFrame_LeftBtnState(1);
	NewStoreFrameSkin_OpenAvator();
	
	local nCurrentFriendEntry = m_nCurrentFriendEntry;
	local funcOnPostHide = function()	
		getglobal("FriendFrame"):Show();
		MyFriendEntryTemplateChatBtn_OnClick(nCurrentFriendEntry);
	end;
	SetOnNewStoreFramePostHide(funcOnPostHide);

	getglobal("FriendChatFrame"):Hide();
end

--地图下载按钮
function ChatMsgShareMapFrameFuncBtn_OnClick()
	Log("ChatMsgShareMapFrameFuncBtn_OnClick");

	local index = this:GetParentFrame():GetParentFrame():GetClientID();
	local map = GetShareMapByUIIndex(index, ChattingFriendUin);
	local funcBtnName = this:GetName();
	local Enter = getglobal(funcBtnName.."Name1");
	local Down = getglobal(funcBtnName.."Name2");
	local Pause = getglobal(funcBtnName.."Name3");

	if map then
		if Enter:IsShown() then
			if EnterDownloadedMap(map) then
				getglobal("ArchiveInfoFrame"):Hide();
				getglobal("LoadLoopFrame"):Hide();
				getglobal("MiniLobbyFrame"):Hide();			--LLTODO:主界面
				getglobal("FriendFrame"):Hide();			--LLTODO:好友
				getglobal("FriendChatFrame"):Hide();
				ShowLoadingFrame();
			end
		elseif Down:IsShown() then
			local options = {};
		 	DownloadMap(map, options);

		 	--下载上报
		 	MapHandleReport(3, 13, map.owid);
			MapHandleReport(4, 13, map.owid);
		elseif Pause:IsShown() then
			StopDownloadMap(map);
		end

		--刷新按钮状态
		UpdateShareMapBtnDownloadState(this, map);
	end
end

--刷新下载按钮
function UpdateShareMapDownBtnUI()
	if g_FriendShareMaps then
		local sum = #g_FriendShareMaps;

		for i = 1, sum do
			local map = g_FriendShareMaps[i]._map;
			local btnObj = g_FriendShareMaps[i]._btnObj;
			local funcBtnName = btnObj:GetName();

			if map and btnObj then
				local state = GetMapDownloadBtnState(map);
				local Enter = getglobal(funcBtnName.."Name1");
				local Down = getglobal(funcBtnName.."Name2");
				local Pause = getglobal(funcBtnName.."Name3");

				if Pause:IsShown() then
					--1. 正在下载, 则刷新下载进度
					--Log("LLTODO:111, friendUin = "..g_FriendShareMaps[i]._friendUin);
					UpdateShareMapBtnDownloadState(btnObj, map);
				elseif Down:IsShown() then
					--2. 如果状态和文字不匹配, 说明状态还没及时更新, 此时应该是正在下载, 需要刷新按钮
					if state.buttontype ~= DOWNBTN_DOWNLOAD then
						--Log("LLTODO:222, friendUin = "..g_FriendShareMaps[i]._friendUin);
						UpdateShareMapBtnDownloadState(btnObj, map);
					end
				else

				end
			end
		end
	end
end

function url_encode(s)
	s = string.gsub(s, "([^%w%.%- ])", function(c) return string.format("%%%02X", string.byte(c)) end)
	return string.gsub(s, " ", "+")
end

function url_decode(s)
	s = string.gsub(s, '%%(%x%x)', function(h) return string.char(tonumber(h, 16)) end)
	return s
end

function InviteJoinRoomMsgHandle(uiMsgFrame, msgData)
	Log("InviteJoinRoomMsgHandle")
	print("kekeke InviteJoinRoomMsgHandle", uiMsgFrame:GetName(), msgData);

	local ret = true;
	local szMsgHeadText = "ShareMap,wid=";		--协议头
	local szUiMsgFrameName 		= uiMsgFrame:GetName();
	local joinRoomUI	 	= getglobal(szUiMsgFrameName.."InviteJoinRoom");
	local uiHeadBkg 			= szUiMsgFrameName.."HeadBkg";
	local uiMsgText 			= getglobal(szUiMsgFrameName.."Text");


	if msgData.extend_data then
		local url_decode_jsonStr = ns_http.func.url_decode(msgData.extend_data);
		local base64_decode_jsonStr = ns_http.func.base64_decode(url_decode_jsonStr);
		local t_extend = JSON:decode(base64_decode_jsonStr);

		if t_extend and t_extend.Type == 'InviteJoinRoom' then --是邀请加入消息
			--UI处理
			joinRoomUI:Show();
			getglobal(szUiMsgFrameName.."ArrowLeft"):Hide();
			getglobal(szUiMsgFrameName.."ArrowRight"):Hide();
			getglobal(szUiMsgFrameName.."Bkg"):Hide();
			uiMsgText:SetText("", 144, 101, 63);

			--调整邀请条目位置
			if msgData.uin == AccountManager:getUin() then --自己说的话
				joinRoomUI:SetPoint("topright", szUiMsgFrameName.."HeadBkg", "topleft", -20, -5);
			else --别人说的话
				joinRoomUI:SetPoint("topleft", szUiMsgFrameName.."HeadBkg", "topright", 20, -5);
			end

			--标题
			local fridData = GetFriendDataByUin(msgData.uin);
			if fridData then
				getglobal(joinRoomUI:GetName().."Title"):SetText(GetS(1198, fridData.name));
			end

			--房间名
			getglobal(joinRoomUI:GetName().."RoomName"):SetText(GetS(1199, t_extend.RoomName));

			--房间号
			local uin = getShortUin(t_extend.RoomUin);
			getglobal(joinRoomUI:GetName().."RoomUin"):SetText(GetS(1200, uin));

			--房间版本
			local verText = GetS(1202);
			local myVer = math.floor(ClientMgr:clientVersion()/256);
			local roomVer = math.floor(t_extend.RoomVer/256);
			if myVer ~= roomVer then
				verText = verText.."#cEE5012"..ClientMgr:clientVersionToStr(t_extend.RoomVer).."#n";
			else
				verText = verText.."#c268F2E"..ClientMgr:clientVersionToStr(t_extend.RoomVer).."#n";
			end

			getglobal(joinRoomUI:GetName().."RoomVer"):SetText(verText);

			--房间人数
			local playerNumText = t_extend.PlayerNum.."/"..t_extend.PlayerMaxNum;
			getglobal(joinRoomUI:GetName().."PlayerNum"):SetText(GetS(1201, playerNumText));

			getglobal(joinRoomUI:GetName().."JoinBtn"):SetClientUserData(0, t_extend.RoomUin);
			getglobal(joinRoomUI:GetName().."JoinBtn"):SetClientUserData(1, t_extend.RoomVer);
			getglobal(joinRoomUI:GetName().."JoinBtn"):SetClientString(t_extend.Password);
		else
			ret = false;

			joinRoomUI:Hide();
			getglobal(szUiMsgFrameName.."Bkg"):Show();
		end
	else
		ret = false;

		joinRoomUI:Hide();
		getglobal(szUiMsgFrameName.."Bkg"):Show();
	end

	return ret;
end

function ChatMsgInviteJoinRoomJoinBtn_OnClick()
	local uin 		= this:GetClientUserData(0);
	local roomVer 	= this:GetClientUserData(1);
	local pw 		= this:GetClientString();
	print("kekeke ChatMsgInviteJoinRoomJoinBtn_OnClick", uin, pw, roomVer);

	local myVer = math.floor(ClientMgr:clientVersion()/256);
	local roomVer = math.floor(roomVer/256);

	if ClientCurGame:isInGame() then	--已经在存档内了
		ShowGameTips(GetS(1204), 3);
		return;
	end

	getglobal("LoadLoopFrame3"):Show();
    ShowGameTips(GetS(1205), 3);

	t_autojump_service.play_together.anchorUin = uin;
	t_autojump_service.play_together.password = pw;
	t_autojump_service.play_together.type = "inviteroom";
	t_autojump_service.play_together.LoginRoomServer();
end
--------------------------------------------- 好友聊天 ---------------------------------------------

function EnterChat(fridData)
	if ChattingFriendUin ~= fridData.uin then
		ChattingFriendUin = fridData.uin;

		getglobal("FriendFrameChat"):Show();
		if ChattingFriendUin == 1000 then
			getglobal("FriendFrameChatChatEdit"):Hide();
			getglobal("FriendFrameChatChatEditBkg"):Hide();
			getglobal("FriendFrameChatEmojiBtn"):Hide();
			getglobal("FriendFrameChatSendBtn"):Hide();
		else
			getglobal("FriendFrameChatChatEdit"):Show();
			getglobal("FriendFrameChatChatEditBkg"):Show();
			getglobal("FriendFrameChatEmojiBtn"):Show();
			getglobal("FriendFrameChatSendBtn"):Show();
		end

		getglobal("MyFriends"):SetSize(534, 551);

		for i = 1, 999 do
			if HasUIFrame("MyFriendsEntry"..i) == false then
				break;
			end

			local fridUi = getglobal("MyFriendsEntry"..i);
			fridUi:SetSize(534, FriendEntryHeights["MyFriends"]);

			getglobal("MyFriendsEntry"..i.."BasicInfoGenderIcon"):SetPoint("left", "MyFriendsEntry"..i.."BasicInfo", "left", 374, 0);
			getglobal("MyFriendsEntry"..i.."BasicInfoStatus"):SetPoint("left", "MyFriendsEntry"..i.."BasicInfo", "left", 409, 0);
		end

		if friendservice.haveReadChatTips then
			getglobal("FriendFrameChatTipsBkg"):Hide();
			getglobal("FriendFrameChatTipsIcon"):Hide();
			getglobal("FriendFrameChatTipsTxt"):Hide();
			getglobal("ChatMessages"):SetPoint("topleft", "FriendFrameChat", "topleft", 15, 15);
			getglobal("ChatMessages"):SetSize(624, 466);
		else
			getglobal("FriendFrameChatTipsBkg"):Show();
			getglobal("FriendFrameChatTipsIcon"):Show();
			getglobal("FriendFrameChatTipsTxt"):Show();
			getglobal("ChatMessages"):SetPoint("topleft", "FriendFrameChat", "topleft", 15, 61);
			getglobal("ChatMessages"):SetSize(624, 422);
		end

		friendservice.haveReadChatTips = true;

		UpdateMyFriendList();

		UpdateChatMessages(true);

		ReqChatMessages(ChattingFriendUin);

		UpdateRedTags();
		SetChatMessageReaded(ChattingFriendUin);

		friendservice.save();
	end
end

function QuitChat()
	if ChattingFriendUin > 0 then
		ChattingFriendUin = -1;

		getglobal("FriendFrameChat"):Hide();
		getglobal("ChatEmojiFrameMask"):Hide();

		getglobal("MyFriends"):SetSize(1105, 551);

		for i = 1, 999 do
			if HasUIFrame("MyFriendsEntry"..i) == false then
				break;
			end

			local fridUi = getglobal("MyFriendsEntry"..i);
			fridUi:SetSize(1105, FriendEntryHeights["MyFriends"]);

			getglobal("MyFriendsEntry"..i.."BasicInfoGenderIcon"):SetPoint("left", "MyFriendsEntry"..i.."BasicInfo", "left", 400, 0);
			getglobal("MyFriendsEntry"..i.."BasicInfoStatus"):SetPoint("left", "MyFriendsEntry"..i.."BasicInfo", "left", 555, 0);
		end

		UpdateMyFriendList();
	end
end


function UpdateChatMessages(scollToBottom)
	Log("UpdateChatMessages:");

	NeedUpdateChatMessages = false;

	local fridData = GetFriendDataByUin(ChattingFriendUin);

	local myheadpath = "";
	local myheadframe = getkv( "head_frame_id_cache" ) or 1;
	local head_path_ = getkv( "head_pic_cache" );
	if  head_path_ and #head_path_>0 and gFunc_isStdioFileExist( head_path_ ) then
		myheadpath = head_path_;
	else
		local index = GetHeadIconIndex();
		myheadpath = "ui/roleicons/"..index..".png";
	end

	local y = 0;
	local translatedTextHeight = 0;
	local translatedBkgHeight=0;

	local msglist = friendservice.chatMessages[ChattingFriendUin];
	msglist = msglist or {};

	local firstMsgIndex = math.max(#msglist - MaxMessages + 1, 1);
	local translateFrameIsShow = false;
	--LLTODO:清空分享地图列表
	g_FriendShareMaps = {};

	LoadRideHorseID();

	for i = 1, MaxMessages do
		local msgUi = getglobal("ChatMessagesMsg"..i);
		local msgIndex = firstMsgIndex + i - 1;

		if msgIndex <= #msglist then
			local msgData = msglist[msgIndex];
			msgUi:Show();

			local szUiMsgFrameName = msgUi:GetName();

			local bkg = getglobal(szUiMsgFrameName.."Bkg");
			local uiMsgText = getglobal(szUiMsgFrameName.."Text");
			local datetime = getglobal(szUiMsgFrameName.."DateTime");

			local time = os.date("*t", msgData.time or 0);
			local time_str = string.format("%d-%d-%d      %d:%02d:%02d", time.year, time.month, time.day, time.hour, time.min, time.sec);
			datetime:SetText(time_str);

			local translateSrcUI = getglobal(szUiMsgFrameName.."TranslateSrc");
			translateSrcUI:Hide();
			if if_open_google_translate_friend_chat() then
				if msgData.translate and next(msgData.translate) ~= nil then
					if msgData.translate[1].isShow then
						uiMsgText:SetText(msgData.translate[1].translatedText or "", 144, 101, 63);
						translateSrcUI:SetText(TranslateLanguageSource(msgData.translate[1].sourceLanguage));
						translateSrcUI:Show();
					else
						uiMsgText:SetText(msgData.text or "", 144, 101, 63);
					end
				else
					uiMsgText:SetText(msgData.text or "", 144, 101, 63);
				end
			else
				uiMsgText:SetText(msgData.text or "", 144, 101, 63);
			end

			local textHeight = uiMsgText:GetTotalHeight() / UIFrameMgr:GetScreenScaleY();
			if textHeight == 0 then
				textHeight = 26 / UIFrameMgr:GetScreenScaleY();
			end
			uiMsgText:SetSize(367, textHeight);
			bkg:SetSize(390, textHeight + 57);
			msgUi:SetSize(624, textHeight + 76);
			msgUi:SetPoint("top", "ChatMessagesPlane", "top", 0, y);

			local headBkg = getglobal(szUiMsgFrameName.."HeadBkg");

			if msgData.uin == AccountManager:getUin() then  --自己说的话

				headBkg:SetPoint("topright", szUiMsgFrameName, "topright", -10, 10);
				getglobal(szUiMsgFrameName.."ArrowLeft"):Hide();
				getglobal(szUiMsgFrameName.."ArrowRight"):Show();
				

				getglobal(szUiMsgFrameName.."HeadIcon"):SetTexture(myheadpath);
				changeHeadFrameTxtPic(myheadframe, szUiMsgFrameName.."HeadFrame");

			else  --对方说的话
				headBkg:SetPoint("topleft", szUiMsgFrameName, "topleft", 10, 10);
				getglobal(szUiMsgFrameName.."ArrowLeft"):Show();
				getglobal(szUiMsgFrameName.."ArrowRight"):Hide();

				if  fridData.headframe and fridData.headframe >0 then
					--normal
				else
					fridData.headframe = 1
				end

				UpdateFriendHead(szUiMsgFrameName.."HeadIcon", szUiMsgFrameName.."HeadFrame", fridData);
				changeHeadFrameTxtPic( fridData.headframe, szUiMsgFrameName.."HeadFrame");
			end

			--调整条目位置
			if msgData.uin == AccountManager:getUin() then --自己说的话
				getglobal(szUiMsgFrameName .. "ShareMapFrame"):SetPoint("topright", szUiMsgFrameName.."HeadBkg", "topleft", -24, 0);
				getglobal(szUiMsgFrameName .. "ShareFrame"):SetPoint("topright", szUiMsgFrameName.."HeadBkg", "topleft", -24, 0);
			else --别人说的话
				getglobal(szUiMsgFrameName .. "ShareMapFrame"):SetPoint("topleft", szUiMsgFrameName.."HeadBkg", "topright", 24, 0);
				getglobal(szUiMsgFrameName .. "ShareFrame"):SetPoint("topleft", szUiMsgFrameName.."HeadBkg", "topright", 24, 0);
			end

			-- 模型默认背景图。有需要更改柳仙儿的背景图就打开。
			-- local uiModelBkg = getglobal(szUiMsgFrameName .. "ShareFrameModelBkg");
			-- uiModelBkg:SetTextureHuiresXml("ui/mobile/texture/uitex.xml");
			-- uiModelBkg:SetTexUV("grzx_juesebj.png");


			if SkinShareMsgHandle(msgUi, msgData) then
				getglobal(szUiMsgFrameName .. "ShareFrame"):Show();
				getglobal(szUiMsgFrameName .. "ShareMapFrame"):Hide();
				getglobal(szUiMsgFrameName .. "InviteJoinRoom"):Hide();
				getglobal(szUiMsgFrameName .. "ShareFrameMoreBtn"):Hide();
				HideRideShareFrameUi(szUiMsgFrameName .. "ShareFrame");
				textHeight = 143;

			elseif RideShareMsgHandle(msgUi, msgData) then
				getglobal(szUiMsgFrameName .. "ShareFrame"):Show();
				getglobal(szUiMsgFrameName .. "ShareMapFrame"):Hide();
				getglobal(szUiMsgFrameName .. "InviteJoinRoom"):Hide();
				getglobal(szUiMsgFrameName .. "ShareFrameMoreBtn"):Hide();
				textHeight = 143;

			elseif RoleShareMsgHandle(msgUi, msgData) then
				getglobal(szUiMsgFrameName .. "ShareFrame"):Show();
				getglobal(szUiMsgFrameName .. "ShareMapFrame"):Hide();
				getglobal(szUiMsgFrameName .. "InviteJoinRoom"):Hide();
				getglobal(szUiMsgFrameName .. "ShareFrameMoreBtn"):Hide();
				HideRideShareFrameUi(szUiMsgFrameName .. "ShareFrame");
				textHeight = 143;

			elseif AvatarShareMsgHandle(msgUi, msgData) then
				getglobal(szUiMsgFrameName .. "ShareFrame"):Show();
				getglobal(szUiMsgFrameName .. "ShareMapFrame"):Hide();
				getglobal(szUiMsgFrameName .. "InviteJoinRoom"):Hide();
				getglobal(szUiMsgFrameName .. "ShareFrameMoreBtn"):Show();
				HideRideShareFrameUi(szUiMsgFrameName .. "ShareFrame");
				textHeight = 143;

			elseif VictoryMapShareMsgHandle(msgUi, msgData) then
				getglobal(szUiMsgFrameName .. "ShareFrame"):Hide();
				getglobal(szUiMsgFrameName .. "ShareMapFrame"):Show();
				getglobal(szUiMsgFrameName .. "InviteJoinRoom"):Hide();
				textHeight = 143;

			elseif FailureMapShareMsgHandle(msgUi, msgData) then
				getglobal(szUiMsgFrameName .. "ShareFrame"):Hide();
				getglobal(szUiMsgFrameName .. "ShareMapFrame"):Show();
				getglobal(szUiMsgFrameName .. "InviteJoinRoom"):Hide();
				textHeight = 143;

			elseif MapShareMsgHandle(msgUi, msgData) then
				getglobal(szUiMsgFrameName .. "ShareFrame"):Hide();
				getglobal(szUiMsgFrameName .. "ShareMapFrame"):Show();
				getglobal(szUiMsgFrameName .. "InviteJoinRoom"):Hide();
				textHeight = 137 - 57;

			elseif InviteJoinRoomMsgHandle(msgUi, msgData) then
				getglobal(szUiMsgFrameName .. "ShareFrame"):Hide();
				getglobal(szUiMsgFrameName .. "ShareMapFrame"):Hide();
				getglobal(szUiMsgFrameName .. "InviteJoinRoom"):Show();
				textHeight = 100;

			else
				-- getglobal(szUiMsgFrameName .. "Text"):SetText(msgData.text, 118, 90, 62);
				getglobal(szUiMsgFrameName .. "Text"):Show();
				getglobal(szUiMsgFrameName .. "ShareFrame"):Hide();
				getglobal(szUiMsgFrameName .. "ShareMapFrame"):Hide();
				getglobal(szUiMsgFrameName .. "InviteJoinRoom"):Hide();

			end

			y = y + math.max(textHeight + 76, 106);
		else
			msgUi:Hide();
		end
	end

	local chatMessagesFrame = getglobal("ChatMessages");
	local chatMessagesHeight = chatMessagesFrame:GetHeight();
	getglobal("ChatMessagesPlane"):SetHeight(math.max(y, chatMessagesHeight));

	if scollToBottom then
		chatMessagesFrame:setCurOffsetY(math.min(0, chatMessagesHeight - y));
	end
end

function get_game_lang_str(value)
	local game_Str="en";
	local index = value or get_game_lang();
	local t_gameStr = {"zh-cn","en","zh-tw", "th","es","pt","fr","ja","ar","ko","vi","ru","tr","it","de","id"};
	if index < #(t_gameStr) then
		return t_gameStr[index+1];
	else
		return game_Str;
	end
end


function TranslateLanguageSource(str)
	Log("sssss  " .. str);
	local t_gameStr = {
		["zh-CN"]=GetS(2040,GetS(2041)),
		en=GetS(2040,GetS(2042)),
		["zh-TW"]=GetS(2040,GetS(2043)),
		th=GetS(2040,GetS(2044)),
		es=GetS(2040,GetS(2045)),
		pt=GetS(2040,GetS(2046)),
		fr=GetS(2040,GetS(2047)),
		ja=GetS(2040,GetS(2048)),
		ar=GetS(2040,GetS(2049)),
		ko=GetS(2040,GetS(2050)),
		vi=GetS(2040,GetS(2051)),
		ru=GetS(2040,GetS(2052)),
		tr=GetS(2040,GetS(2053)),
		it=GetS(2040,GetS(2054)),
		de=GetS(2040,GetS(2055)),
		id=GetS(2040,GetS(2056)),};

		if t_gameStr[str] then
			Log("language source = " .. t_gameStr[str]);
			return t_gameStr[str];
		else
			return GetS(2040,GetS(2042));
		end

end

function MessageTextBtn_OnClick()
	local bkg = getglobal("ChatMessagesMsg2MessageFunctionBkg")
	local t_copy = getglobal("ChatMessagesMsg2MessageFunctionTextCopy")
	local t_translate = getglobal("ChatMessagesMsg2MessageFunctionTextTranslate")
	local btn_copy = getglobal("ChatMessagesMsg2MessageFunctionCopy")
	local btn_translate = getglobal("ChatMessagesMsg2MessageFunctionTranslate")

	

	local index = this:GetParentFrame():GetClientID();
	local msglist = friendservice.chatMessages[ChattingFriendUin];
	msglist = msglist or {};
	local firstMsgIndex = math.max(#msglist - MaxMessages + 1, 1);
	var_dump(msglist);
	for i = 1, MaxMessages do
		local msgUi = getglobal("ChatMessagesMsg"..i .. "MessageFunction");
		local textFrame = getglobal("ChatMessagesMsg"..i .. "Text");
		local msgIndex = firstMsgIndex + i - 1;

		local bkg = getglobal("ChatMessagesMsg"..i.."MessageFunctionBkg")
		local t_copy = getglobal("ChatMessagesMsg"..i.."MessageFunctionTextCopy")
		local t_translate = getglobal("ChatMessagesMsg"..i.."MessageFunctionTextTranslate")
		local btn_copy = getglobal("ChatMessagesMsg"..i.."MessageFunctionCopy")
		local btn_translate = getglobal("ChatMessagesMsg"..i.."MessageFunctionTranslate")

		if msgIndex <= #msglist then
			local msgData = msglist[msgIndex];
			if index == msgIndex then
				if msgUi:IsShown() then
					msgUi:Hide();
				else
					msgUi:Show();
					if not if_open_google_translate_friend_chat() then
						btn_translate:Show()
						t_translate:Show()
						bkg:SetWidth(100)
						msgUi:SetWidth(90)
						t_copy:SetPoint("topleft","ChatMessagesMsg"..i.."MessageFunctionBkg","topleft",22,69)
					else
						btn_translate:Show()
						t_translate:Show()
						bkg:SetWidth(200)
						msgUi:SetWidth(180)
						t_copy:SetPoint("top","ChatMessagesMsg"..i.."MessageFunctionCopy","bottom",0,2)
				
					end
				end
			else
				msgUi:Hide();
			end
		end
	end
end


function MessageTextCopyBtn_OnClick()
	local index = this:GetParentFrame():GetParentFrame():GetClientID();
	local msglist = friendservice.chatMessages[ChattingFriendUin];
	msglist = msglist or {};
	local firstMsgIndex = math.max(#msglist - MaxMessages + 1, 1);
	for i = 1, MaxMessages do
		local msgUi = getglobal("ChatMessagesMsg"..i);
		local msgIndex = firstMsgIndex + i - 1;
		if msgIndex <= #msglist then
			local msgData = msglist[msgIndex];
			if index == msgIndex then
				ClientMgr:clickCopy(msgData.text);
				ShowGameTips(GetS(739), 3);
				break;
			end
		end
	end
	local msgUi = getglobal("ChatMessagesMsg"..index .. "MessageFunction");
	if msgUi:IsShown() then
		msgUi:Hide();
	end
end

function MessageTextTranslateBtn_OnClick()
	local index = this:GetParentFrame():GetParentFrame():GetClientID();
	local msglist = friendservice.chatMessages[ChattingFriendUin];
	msglist = msglist or {};
	local firstMsgIndex = math.max(#msglist - MaxMessages + 1, 1);
	var_dump(msglist);
	for i = 1, MaxMessages do
		local msgUi = getglobal("ChatMessagesMsg"..i);
		local msgIndex = firstMsgIndex + i - 1;
		if msgIndex <= #msglist then
			local msgData = msglist[msgIndex];
			if index == msgIndex then
				local translateSrcUI = getglobal(msgUi:GetName().."TranslateSrc");
				if msgData.translate and next(msgData.translate) ~= nil and msgData.translate[1].translatedText ~= "" then --已翻译
					if msgData.translate[1].isShow then
						translateSrcUI:Hide();
						msgData.translate[1].isShow = false;
					else
						translateSrcUI:Show();
						msgData.translate[1].isShow = true;
					end
					break
				else
					msgData.translate={};
					local text,srcLang = Google_Language_Translate(msgData.text,get_game_lang_str());
					if text ~="" then
						table.insert(msgData.translate,{translatedText=text,sourceLanguage=srcLang,isShow = true});
					else
						ShowGameTips(GetS(2037),3);
					end
					break;
				end
			end						
		end
	end
	friendservice.save();
	UpdateChatMessages();

	local msgUi = getglobal("ChatMessagesMsg"..index .. "MessageFunction");
	if msgUi:IsShown() then
		msgUi:Hide();
	end
end


function ChatMsgTranslationDetectBtn_OnClick()
	--语言检测
	--[[
	local t_post_detect_data={};
	t_post_detect_data.q=msgData.text;
	local translateDetectText = JSON:encode(t_post_detect_data);
	ns_http.func.rpc_string_raw_https(translateDetectURL, sourceLanguageDetectCallback, nil, true,translateDetectText,https_header);

	local sourceLanguage = "";
	for i=1,50 do
		if languageDetectResult then
			sourceLanguage = languageDetectResult.data.detections.language;
			break;
		end
		threadpool:wait(0.1)
	end
	if sourceLanguage == "" then
		Log("Language detect fail");
		return;
	end
	--]]
end

function ChatMsgTranslationBtn_OnClick()
	Log("keke ChatMsgTranslationBtn");
	local index = this:GetParentFrame():GetClientID();
	local msglist = friendservice.chatMessages[ChattingFriendUin];
	msglist = msglist or {};
	local firstMsgIndex = math.max(#msglist - MaxMessages + 1, 1);
	var_dump(msglist);
	for i = 1, MaxMessages do
		local msgUi = getglobal("ChatMessagesMsg"..i);
		local msgIndex = firstMsgIndex + i - 1;
		if msgIndex <= #msglist then
			local msgData = msglist[msgIndex];
			if index == msgIndex then
				var_dump(msglist[msgIndex]);
				if msgData.translate and next(msgData.translate) ~= nil and msgData.translate[1].translatedText ~= "" then --已翻译
					if msgData.translate[1].isShow then
						msgData.translate[1].isShow = false;
					else
						msgData.translate[1].isShow = true;
					end
					break
				else
					msgData.translate={};
					local text,srcLang = Google_Language_Translate(msgData.text,get_game_lang_str());
					if text ~="" then
						table.insert(msgData.translate,{translatedText=text,sourceLanguage=srcLang,isShow = true});
					else
						ShowGameTips(GetS(2037),3);
					end
					break;
				end
			end						
		end
	end
	friendservice.save();
	UpdateChatMessages();
end

---------------------------------------------Google Translate API-----------------------------------------

--http header
local https_header = "Content-Type: application/json;charset=utf-8";
--google api key 
local google_api_key = "AIzaSyBwIWOdHfg1u7l3MVeFwsqAxBj8Y8TKV-U";
--语言检测url
local translateDetectURL = "https://translation.googleapis.com/language/translate/v2/detect" .. "?key=" .. google_api_key;
--翻译URL
local translateTextURL ="https://translation.googleapis.com/language/translate/v2" .. "?key=" .. google_api_key;

local languageDetectResult = {};
local languageTranslateResult = {};

function Google_Language_Translate(translateText,targetLanguage,srcLanguage)
	Log("------------------------google language translate begin----------------------");
	
	local postData={};
	local translated_text="";
	local detectedSourceLanguage="";
	if srcLanguage then
		postData.source = srcLanguage;
	else
		postData.source = "";
	end
	if targetLanguage then
		postData.target = targetLanguage;
	else
		postData.target = get_game_lang_str();--取当前游戏默认语言
	end

	postData.q=translateText;
	postData.format="text";

	if  HttpDownloader and HttpDownloader.downloadHttpFileHttps then
		ns_http.func.rpc_string_raw_https(translateTextURL, translateResultCallbakc, nil, true,JSON:encode(postData),https_header);
	else
		Log("HttpDownloader.downloadHttpFileHttps is nil");
		return;
	end
	if not ClientCurGame:isInGame() or getglobal("LettersFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Show();
	end
	for i=1,15 do
		if languageTranslateResult and next(languageTranslateResult) ~= nil and languageTranslateResult.data ~= nil then
			translated_text = languageTranslateResult.data.translations[1].translatedText;
			detectedSourceLanguage = languageTranslateResult.data.translations[1].detectedSourceLanguage;
			languageTranslateResult = {};
			break;
		end
		threadpool:wait(0.5);
	end
	if not ClientCurGame:isInGame() or getglobal("LettersFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Hide();
	end
	
	if translated_text == "" then 
		Log("translate text failure");
	end
	return ReplaceFilterString(translated_text),detectedSourceLanguage;
end

function sourceLanguageDetectCallback(ret)
	if ret then
		local result = JSON:decode(ret);
		var_dump(result);
		languageDetectResult = result;
		Log("language detect success");
	else
		Log("language detect failure");
	end
end

function translateResultCallbakc(ret)
	if ret then
		local result = JSON:decode(ret);
		var_dump(result);
		languageTranslateResult = result;
		Log("language translate success");
	else
		Log("language translate failure");
	end
end

---------------------------------------------Google Translate API-----------------------------------------


function InitEmojis()
	for i = 1, #emojis do
		if not HasUIFrame("ChatEmojiFrameEmojiBtn"..i) then
			break;
		end

		local e = emojis[i];

		getglobal("ChatEmojiFrameEmojiBtn"..i.."Normal"):SetTexUV(e.icon);
		getglobal("ChatEmojiFrameEmojiBtn"..i.."PushedBG"):SetTexUV(e.icon);
	end
end

function EmojiBtnTemplate_OnClick()
	local index = this:GetClientID();
	local e = emojis[index];
	getglobal("FriendChatFrameMainBottomChatEdit"):AddText(e.code);
	getglobal("ChatEmojiFrameMask"):Hide();

	statisticsGameEvent(1002, '%d', index);
end

function FriendFrameChatQuitChatBtn_OnClick()
	QuitChat();
end

function FriendFrameChatSendBtn_OnClick()
	local text = getglobal("FriendFrameChatChatEdit"):GetText();

	if CheckFilterString(text) then	--敏感词
		return;
	end

	if string_trim(text) ~= "" and ChattingFriendUin > 1000 then
		ReqSendChatMessage(AccountManager:getUin(), ChattingFriendUin, text);
	end
	getglobal("FriendFrameChatChatEdit"):SetText("");
end

function FriendFrameChatChatEdit_OnFocusLost()
	--FriendFrameChatSendBtn_OnClick();
end

function FriendFrameChatChatEdit_OnEnterPressed()
	FriendFrameChatSendBtn_OnClick();
end

function FriendFrameChatEmojiBtn_OnClick()
	getglobal("ChatEmojiFrameMask"):Show();
end

function ChatEmojiFrameCloseBtn_OnClick()
	getglobal("ChatEmojiFrameMask"):Hide();
end

function ChatEmojiFrameMask_OnClick()
	getglobal("ChatEmojiFrameMask"):Hide();
end

--------------------------------------------- 手机好友 ---------------------------------------------

function PhonePlayers_OnSwitchIn()
	if not Ogre__CheckHasPermission(DevicePermission_Contacts) then
		if ClientMgr:getPlatform() == PLATFORM_ANDROID then
			MessageBox(4, GetS(4760));
		else
			MessageBox(4, GetS(4761));
		end
	else
		ReqPhonePlayerData();
	end
	UpdatePhonePlayers();
end

function UpdatePhonePlayers()

	local count = 0;

	for i = 1, 999 do
		if HasUIFrame("PhonePlayersEntry"..i) == false then
			break;
		end

		local fridUi = getglobal("PhonePlayersEntry"..i);
		if i <= #friendservice.phonePlayers then
			count = count + 1;

			local fridData = friendservice.phonePlayers[i];
			fridUi:Show();

			UpdateFriendEntry(fridUi, fridData);

			if fridData.uin == nil or fridData.uin < 1000 then  --手机未绑定迷你号
				getglobal(fridUi:GetName().."BasicInfoUin"):SetText(GetS(4757));
				getglobal(fridUi:GetName().."InviteBtn"):Show();
				getglobal(fridUi:GetName().."ViewBtn"):Hide();
			else  --手机已绑定迷你号
				getglobal(fridUi:GetName().."InviteBtn"):Hide();
				getglobal(fridUi:GetName().."ViewBtn"):Show();
			end

			getglobal(fridUi:GetName().."BasicInfoGenderIcon"):Hide();
			getglobal(fridUi:GetName().."BasicInfoStatus"):Hide();
			getglobal(fridUi:GetName().."BasicInfoChecked"):Hide();
		else
			fridUi:Hide();
			UpdateFriendEntry(fridUi, nil);
		end
	end

	local totalHeight = count * (FriendEntryHeights.MyFriends + 6);

	if HasMorePhonePlayerData() then
		getglobal("PhonePlayersMoreBtn"):Show();
		getglobal("PhonePlayersMoreBtn"):SetPoint("top", "PhonePlayersPlane", "top", 0, totalHeight + 12);
		totalHeight = totalHeight + 74;
	else
		getglobal("PhonePlayersMoreBtn"):Hide();
	end

	getglobal("PhonePlayersPlane"):SetSize(1105, math.max(totalHeight, 551));

	if count == 0 then
		getglobal("PhonePlayersEmptyBkg"):Show();
		getglobal("PhonePlayersEmptyTxt"):Show();
	else
		getglobal("PhonePlayersEmptyBkg"):Hide();
		getglobal("PhonePlayersEmptyTxt"):Hide();
	end
end

function PhonePlayersMoreBtn_OnClick()
	ReqPhonePlayerData();
end

function PhoneFriendEntryTemplateInviteBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	local fridData = friendservice.phonePlayers[index];
	local phoneNumber = fridData.phone;
	local message = GetS(4766, fridData.name);
	Ogre__SendTextMessage(phoneNumber, message);
end

function PhoneFriendEntryTemplateViewBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	local fridData = friendservice.phonePlayers[index];
	SearchPlayerByUin(fridData.uin);
end

--------------------------------------------- 附近的人 ---------------------------------------------

function NearbyFriend_OnSwitchIn()
	if not Ogre__CheckHasPermission(DevicePermission_Location) then
		if ClientMgr:getPlatform() == PLATFORM_ANDROID then
			MessageBox(4, GetS(4762));
		else
			MessageBox(4, GetS(4763));
		end
	else
		ReqNearbyFriend(true);
	end

	UpdateNearbyFriendList();
end

function NearbyFriendEntryTemplateViewBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	local fridData = friendservice.nearbyFriends[index];
	SearchPlayerByUin(fridData.uin);
end

function UpdateNearbyFriendList(num_pulled)

	local count = 0;

	for i = 1, 999 do
		if HasUIFrame("NearbyFriendsEntry"..i) == false then
			break;
		end

		local fridUi = getglobal("NearbyFriendsEntry"..i);
		if i <= #friendservice.nearbyFriends then
			count = count + 1;

			local fridData = friendservice.nearbyFriends[i];
			fridUi:Show();

			UpdateFriendEntry(fridUi, fridData);
            --[[
            1~100m：你们相隔：100m内
            101~500m：你们相隔：500m内
            501~1000m：你们相隔：1km内
            1001~5000m：你们相隔：5km内
            5001~1w：你们相隔：10km内
            10km以上，你们相隔：10KM外
            ]]
            local distance = fridData.distance or 9999
            if distance <= 100 then
                getglobal(fridUi:GetName().."ContDistance"):SetText(GetS(5226, 100));
            elseif distance <= 500 then
                getglobal(fridUi:GetName().."ContDistance"):SetText(GetS(5226, 500));
            elseif distance <= 1000 then
                getglobal(fridUi:GetName().."ContDistance"):SetText(GetS(5226, '1k'));
            elseif distance <= 5000 then
                getglobal(fridUi:GetName().."ContDistance"):SetText(GetS(5226, '5k'));
            elseif distance <= 10000 then
                getglobal(fridUi:GetName().."ContDistance"):SetText(GetS(5226, '10k'));
            else
                getglobal(fridUi:GetName().."ContDistance"):SetText(GetS(5227, '10k'));
            end

			--getglobal(fridUi:GetName().."ContDistance"):SetText(GetS(4748, fridData.distance or 9999));

			--getglobal(fridUi:GetName().."BasicInfoStatus"):SetTextColor(18, 162, 76);
			--getglobal(fridUi:GetName().."BasicInfoName"):SetTextColor(108, 75, 59);
			--getglobal(fridUi:GetName().."BasicInfoUin"):SetTextColor(108, 75, 59);
			--getglobal(fridUi:GetName().."BasicInfoBkg"):SetTextureTemplate("TexTemplate_hyxt_diban02");

			--getglobal(fridUi:GetName().."BasicInfoGenderIcon"):Hide();
			getglobal(fridUi:GetName().."BasicInfoStatus"):Hide();
            getglobal(fridUi:GetName().."BasicInfoChecked"):Hide();
		else
			fridUi:Hide();
			UpdateFriendEntry(fridUi, nil);
		end
	end

	local totalHeight = count * (FriendEntryHeights.MyFriends + 6);

	if num_pulled then
		if num_pulled == 0 then
			getglobal("NearbyFriendsMoreBtn"):Hide();
		else
			getglobal("NearbyFriendsMoreBtn"):Show();
			getglobal("NearbyFriendsMoreBtn"):SetPoint("top", "NearbyFriendsPlane", "top", 0, totalHeight + 12);
			totalHeight = totalHeight + 74;
		end
	end

	getglobal("NearbyFriendsPlane"):SetSize(1105, math.max(totalHeight, 551));

	if count == 0 then
		getglobal("NearbyFriendsEmptyBkg"):Show();
		getglobal("NearbyFriendsEmptyTxt"):Show();
	else
		getglobal("NearbyFriendsEmptyBkg"):Hide();
		getglobal("NearbyFriendsEmptyTxt"):Hide();
	end
end

function NearbyFriendsMoreBtn_OnClick()
	if friendservice.nearbyFriendsPages == 0 then
		ReqNearbyFriend(true);
	else
		ReqNearbyFriend(false);
	end
end

--------------------------------------------- 我的关注 ---------------------------------------------

local FollowingPlayers_FirstShow = true;
local FollowingPlayers_ActionUin = -1;

function FollowingPlayers_OnSwitchIn()
	UpdateFollowingPlayers();
	if FollowingPlayers_FirstShow then
		FollowingPlayers_FirstShow = false;
		--ReqMyFollows();
	end
end

function UpdateFollowingPlayers()

	NeedUpdateFollowingPlayers = false;

	local count = 0;

	for i = 1, 999 do
		if HasUIFrame("FollowingPlayersEntry"..i) == false then
			break;
		end

		local fridUi = getglobal("FollowingPlayersEntry"..i);

		var_dump(friendservice.followingPlayers);

		if i <= #friendservice.followingPlayers then
			count = count + 1;

			local fridData = friendservice.followingPlayers[i];
			fridUi:Show();

			UpdateFriendEntry(fridUi, fridData);

			getglobal(fridUi:GetName().."BasicInfoGenderIcon"):Hide();
			getglobal(fridUi:GetName().."BasicInfoStatus"):Hide();
			getglobal(fridUi:GetName().."BasicInfoChecked"):Hide();
		else
			fridUi:Hide();
			UpdateFriendEntry(fridUi, nil);
		end
	end

	local totalHeight = count * (FriendEntryHeights.MyFriends + 6);

	getglobal("FollowingPlayersPlane"):SetSize(1105, math.max(totalHeight, 551));

	if count == 0 then
		getglobal("FollowingPlayersEmptyBkg"):Show();
		getglobal("FollowingPlayersEmptyTxt"):Show();
	else
		getglobal("FollowingPlayersEmptyBkg"):Hide();
		getglobal("FollowingPlayersEmptyTxt"):Hide();
	end
end

function FollowingPlayerEntryTemplateActionBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	local fridData = friendservice.followingPlayers[index];
	FollowingPlayers_ActionUin = fridData.uin;
	getglobal("FollowingPlayerActionFrameMask"):Show();

	local top = this:GetRealTop();
	local boxtop = getglobal("FollowingPlayers"):GetRealTop();
	if top - boxtop > 350 then
		getglobal("FollowingPlayerActionFrameArrow"):setUvType(5);
		getglobal("FollowingPlayerActionFrame"):SetPoint("bottomright", this:GetName(), "center", 42, -22);
		getglobal("FollowingPlayerActionFrameArrow"):SetPoint("bottomright", "FollowingPlayerActionFrame", "bottomright", -30, 6);
	else
		getglobal("FollowingPlayerActionFrameArrow"):setUvType(0);
		getglobal("FollowingPlayerActionFrame"):SetPoint("topright", this:GetName(), "center", 42, 22);
		getglobal("FollowingPlayerActionFrameArrow"):SetPoint("topright", "FollowingPlayerActionFrame", "topright", -30, -6);
	end
end

function FollowingPlayerActionFrameMask_OnClick()
	FollowingPlayers_ActionUin = -1;
	getglobal("FollowingPlayerActionFrameMask"):Hide();
end

function FollowingPlayerActionFrameUnfollowBtn_OnClick()
	if FollowingPlayers_ActionUin > 0 then

		ReqFollowPlayer(FollowingPlayers_ActionUin, false);

		--关注-1
		local txt_ = getglobal( "PlayerCenterFrameSubPage1Info2Txt");
		local text_ = GetS(210)..":".. (ns_playercenter.attention_count - 1);
		txt_:SetText( text_ );

		if  ns_playercenter.server_ret.profile and ns_playercenter.server_ret.profile.relation then
			ns_playercenter.server_ret.profile.relation.friend_beattention = ns_playercenter.attention_count - 1;
		end

		FollowingPlayers_ActionUin = -1;
		getglobal("FollowingPlayerActionFrameMask"):Hide();
	end
end

function FollowingPlayerActionFrameDetailBtn_OnClick()
	if FollowingPlayers_ActionUin > 0 then

		SearchPlayerByUin(FollowingPlayers_ActionUin);

		FollowingPlayers_ActionUin = -1;
		getglobal("FollowingPlayerActionFrameMask"):Hide();
	end
end

function FollowingPlayers_OnShow()
	FollowingPlayersRefreshUpdate();
end

function FollowingPlayersRefreshUpdate()
	threadpool:work(function ()
		while getglobal("FollowingPlayers"):IsShown() do
			--刷新好友的详细信息
			for i=1, 999 do
				if HasUIFrame("FollowingPlayersEntry"..i) == false then
					break;
				end
				local fridUi = getglobal("FollowingPlayersEntry"..i);

				local box = getglobal("FollowingPlayers");
				local top = fridUi:GetRealTop();
				local boxtop = box:GetRealTop();

				if fridUi:IsShown() and top - boxtop <= 510 then
					local fridData = friendservice.followingPlayers[i];
					if fridData and fridData.needpull and fridData.needpull < 3 then
						fridData.needpull = fridData.needpull + 1;
						local code, ret = BuddyManager:query_friend_info(fridData.uin);
						if not getglobal("FollowingPlayers"):IsShown() then return end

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

--------------------------------------------- 好友请求列表 ---------------------------------------------

function AddingFriends_OnSwitchIn()
	Log("AddingFriends_OnSwitchIn");

	if IsOverseasVer() then
		getglobal("FriendFrameAddFriendFrameText1"):Hide();
		getglobal("FriendFrameAddFriendFrameQRCode"):Hide();
	else
		GenerateMyQRCode();
	end

	if not friendservice.test then
		--getglobal("FriendFrameAddFriendFrameText1"):Hide();
		--getglobal("FriendFrameAddFriendFrameQRCode"):Hide();
		--getglobal("FriendFrameAddFriendFrameScanBtn"):Hide();
		--getglobal("FriendFrameAddFriendFrameShareBtn"):Hide();
		--getglobal("FriendFrameAddFriendFrameSplitter"):Hide();
		--getglobal("AddingFriends"):SetSize(1210, 439);
		--getglobal("AddingFriendsEmpty"):SetSize(1210, 439);
		--for i = 1, 30 do
		--	getglobal("AddingFriendsEntry"..i):SetSize(1210, 110);
		--end
		--getglobal("FriendFrameAddFriendFrameClearBtn"):SetPoint("topleft", "FriendFrameAddFriendFrame", "topleft", 9, 57);
	end

	if ClientMgr:getPlatform() == PLATFORM_WIN32 or IsOverseasVer() then
		getglobal("FriendFrameAddFriendFrameScanBtn"):Hide();
		getglobal("FriendFrameAddFriendFrameShareBtn"):Hide();
	end

	if not if_ewm_share() then
		getglobal("FriendFrameAddFriendFrameShareBtn"):Hide();
	end

	SetAddFriendMessagesReaded();

	--UpdateAddingFriends();
end

function FriendFrameAddFriendFrameSearchEdit_OnFocusLost()
	if ClientMgr:isMobile() then
		local uin = tonumber(getglobal("FriendFrameAddFriendFrameSearchEdit"):GetText());
		SearchPlayerByUin(uin);
		SetStatisticIdAndSrc(6000,"MiniIDAddFriend");
	end
end

function FriendFrameAddFriendFrameSearchEdit_OnEnterPressed()
	local uin = tonumber(getglobal("FriendFrameAddFriendFrameSearchEdit"):GetText());
	SearchPlayerByUin(uin);
	SetStatisticIdAndSrc(6000,"MiniIDAddFriend");
end

function FriendFrameAddFriendFrameSearchBtn_OnClick()
	local uin = tonumber(getglobal("FriendFrameAddFriendFrameSearchEdit"):GetText());
	SearchPlayerByUin(uin);
	SetStatisticIdAndSrc(6000,"MiniIDAddFriend");
end

function AddingFriendsRefreshUpdate()
	--刷新好友的申请详细信息
	threadpool:work( function()
		while getglobal("AddingFriends"):IsShown() do
			for i=1, 999 do
				if HasUIFrame("AddingFriendsEntry"..i) == false then
					break;
				end
				local fridUi = getglobal("AddingFriendsEntry"..i);
				local box = getglobal("AddingFriends");
				local top = fridUi:GetRealTop();
				local boxtop = box:GetRealTop();

				if fridUi:IsShown() and top - boxtop <= 430 then
					local fridData = friendservice.askingAddFriendUsers[i];
					if fridData and fridData.needpull and fridData.needpull < 3 then
						fridData.needpull = fridData.needpull + 1;
						local code, ret = BuddyManager:query_friend_info(fridData.uin);
						if not getglobal("AddingFriends"):IsShown() then return end

						if code == ErrorCode.OK then
							OnFriendInfo(ret);
						else
							ShowGameTips(GetS(t_ErrorCodeToString[code]), 3)
						end
					end
				end
			end

			threadpool:wait(1);
		end
	end )
end

function UpdateAddingFriends()

	NeedUpdateAddingFriends = false;

	--去掉已经是好友的申请
	print("kekeke UpdateAddingFriends", friendservice.askingAddFriendUnreadUinSet);
	for i=1, #friendservice.askingAddFriendUsers do
		local fridData = friendservice.askingAddFriendUsers[i];
		local uin = fridData.uin;
		if IsMyFriend(uin) then
			RemoveAskingAddFriendUsers(fridData.uin);
		end
	end

	print("kekeke UpdateAddingFriends2222222", friendservice.askingAddFriendUsers);

	if #friendservice.askingAddFriendUsers > 0 then  --有消息

		getglobal("AddingFriendsEmpty"):Hide();
		getglobal("AddingFriends"):Show();
		--getglobal("FriendFrameAddFriendFrameClearBtn"):Show();
		--getglobal("FriendFrameAddFriendFrameMsgCountText"):Show();

		--getglobal("FriendFrameAddFriendFrameMsgCountText"):SetText(GetS(4727, #friendservice.askingAddFriendUsers));

		for i = 1, 999 do
			if HasUIFrame("AddingFriendsEntry"..i) == false then
				break;
			end

			local fridUi = getglobal("AddingFriendsEntry"..i);

			if i <= #friendservice.askingAddFriendUsers then
				local fridData = friendservice.askingAddFriendUsers[i];
				fridUi:Show();
				if fridData.needpull then
					UpdateFriendEntry(fridUi, nil);
					getglobal(fridUi:GetName().."BasicInfoUin"):SetText(fridData.uin);
				else
					UpdateFriendEntry(fridUi, fridData);
				end

				getglobal(fridUi:GetName().."BasicInfoStatus"):Hide();
			else
				fridUi:Hide();
				UpdateFriendEntry(fridUi, nil);
			end
		end

		local totalHeight = #friendservice.askingAddFriendUsers * (FriendEntryHeights.AddingFriends + 6);
		getglobal("AddingFriendsPlane"):SetSize(1, math.max(totalHeight, 445));

	else  --没有消息
		getglobal("AddingFriendsEmpty"):Show();
		getglobal("AddingFriends"):Hide();
		--getglobal("FriendFrameAddFriendFrameClearBtn"):Hide();
		--getglobal("FriendFrameAddFriendFrameMsgCountText"):Hide();
	end
end

function AddingFriendEntryTemplateYesBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	local fridData = friendservice.askingAddFriendUsers[index];
	if fridData then
		ReqAgreeAddFriend(fridData.uin);
	end
end

function AddingFriendEntryTemplateNoBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	local fridData = friendservice.askingAddFriendUsers[index];
	if fridData then
		ReqRejectAddFriend(fridData.uin);
	end
end

function FriendFrameAddFriendFrameClearBtn_OnClick()
	MessageBox(5, GetS(4732), function(btn)
		if btn == 'left' then
			ReqRejectAllAddFriend();
		end
	end);
end

function AddUinAsFriend(uin)
	if CanAddUinAsFriend(uin) then
		ReqAddFriend(uin);
	end
end

function SearchPlayerByUin(uin)
	if  not uin then
		return false
	end

	uin = getLongUin(uin);  --海外加10亿

	--ReqAddFriend(uin);
	Log("SearchPlayerByUin " .. uin );

	getglobal("LoadLoopFrame"):Show();
	ns_playercenter.uin = AccountManager:getUin();  --强制ns_playercenter.uin初始化
	ns_playercenter.func.WWW_get_player_profile(uin, function(ret_)
		getglobal("LoadLoopFrame"):Hide();
		Log("SearchPlayerByUin resp = ");
		var_dump(ret_);
		if ret_ and ret_.ret == 0 and ret_.profile and ret_.profile.RoleInfo then  --player exists
			PlayerCenterFrame_setTarget(uin);
			--getglobal("FriendFrame"):Hide();
			getglobal("PlayerCenterFrame"):Show();
		else
			ShowGameTips(GetS(4737), 3);
		end
	end)

	return true;
end

function FriendFrameAddFriendFrame_OnShow()
	--自动刷新好友申请的详细信息
	AddingFriendsRefreshUpdate();
end
----------------------------------------------QQ授权通知------------------------------------------
function QQAuthorize_OnSwitchIn()
	Log("QQAuthorize_OnSwitchIn");

	SetQQAuthorizeReaded();
	UpdateQQAuthorize();
end

function UpdateQQAuthorize()
	NeedUpdateQQAuthOrize = false;
	print("UpdateQQAuthorize", friendservice.qq_authorize)
	if #friendservice.qq_authorize > 0 then  --有消息
		getglobal("QQAuthorizeEmpty"):Hide();
		getglobal("QQAuthorizeBox"):Show();
		getglobal("FriendFrameQQAuthorizeFrameClearBtn"):Show();
		getglobal("FriendFrameQQAuthorizeFrameMsgCountText"):Show();

		getglobal("FriendFrameQQAuthorizeFrameMsgCountText"):SetText(GetS(4727, #friendservice.qq_authorize));

		for i = 1, 999 do
			if HasUIFrame("QQAuthorizeBoxEntry"..i) == false then
				break;
			end

			local ui = getglobal("QQAuthorizeBoxEntry"..i);

			if i <= #(friendservice.qq_authorize) then
				ui:Show();
				local t_data = friendservice.qq_authorize[i].msg;

				local nameUi 		= getglobal(ui:GetName().."BasicInfoName");
				local uinUi 		= getglobal(ui:GetName().."BasicInfoUin");
				local basicInfoUi	= getglobal(ui:GetName().."BasicInfo");

				uinUi:SetText(GetS(4714, getShortUin(t_data.uin or 0)));
				nameUi:SetText(t_data.nickName or "");

				GetProductionPageIntroduce(t_data.uin, RespPersonalMsgByQQAuthorize, basicInfoUi:GetName())
			else
				ui:Hide();
			end
		end

		local totalHeight = #friendservice.qq_authorize * (FriendEntryHeights.AddingFriends + 6);
		getglobal("QQAuthorizeBoxPlane"):SetSize(1, math.max(totalHeight, 405));

	else  --没有消息
		getglobal("QQAuthorizeEmpty"):Show();
		getglobal("QQAuthorizeBox"):Hide();
		getglobal("FriendFrameQQAuthorizeFrameClearBtn"):Hide();
		getglobal("FriendFrameQQAuthorizeFrameMsgCountText"):Hide();
	end
end

function RespPersonalMsgByQQAuthorize(ret, extend)
	if ret then
		Log("Resp_GetProductionPageIntroduce: ".."ret = ");
		print(ret);
		print(t_extend);

		if ret.ret == 0 and ret.profile then
			local headIcon 			= getglobal(extend.."HeadIcon");
			local headFrameNormal 	= extend.."HeadFrameNormal";
			local headFramePushedBG = extend.."HeadFramePushedBG";
			local genderUi			= getglobal(extend.."GenderIcon");

			--头像
			if ret.profile.header and ret.profile.header.url then
				--自定义头像
				SetUserHeadIconByUrl(ret.profile.header.url, ret.profile.header.checked, uin, headIcon);
			else
				local model = ret.profile.RoleInfo.Model or 0;
				local skinid = ret.profile.RoleInfo.SkinID or 0;
				headIcon:SetTexture("ui/roleicons/"..GetHeadIconIndex( model, skinid )..".png");
			end

			--头像框
			changeHeadFrameTxtPic( (ret.profile.head_frame_id or 1) , headFrameNormal );
			changeHeadFrameTxtPic( (ret.profile.head_frame_id or 1) , headFramePushedBG );

			local gender = ret.profile.gender or 0;
			if gender == 1 then  --male
				genderUi:SetTexUV("txbj_icon01");
			elseif gender == 2 then  --female
				genderUi:SetTexUV("txbj_icon02");
			else  --secret
				genderUi:SetTexUV("txbj_icon03");
			end
		end
	end
end

function FriendFrameQQAuthorizeFrameClearBtn_OnClick()
	MessageBox(5, GetS(4732), function(btn)
		if btn == 'left' then
			friendservice.qq_authorize = {};
			NeedUpdateQQAuthOrize = true;
		end
	end);
end

--QQ授权
function FriendFrameQQAuthorizeFrameAuthorizeBtn_OnClick()
	friendservice.qq_authorize = {};
	NeedUpdateQQAuthOrize = true;
	ClientMgr:sdkLogin();
end
--------------------------------------------- 二维码 ---------------------------------------------

--二维码扫描
function FriendFrameAddFriendFrameScanBtn_OnClick()
	if not SdkManager:ShowCameraQRScanner() then
		ShowGameTips(GetS(4751), 3);
	end
end

--相机扫描到二维码后，C++会调用此函数
function OnCameraQRScaned(result, scanned_text)
	Log("OnCameraQRScaned:"..tostring(result)..", "..tostring(scanned_text));
	if result == 0 then
		local playeruin = string.match(scanned_text, "^miniw_player_(%d+)$");
		if playeruin then
			SearchPlayerByUin(tonumber(playeruin));
		end
	end
	SetStatisticIdAndSrc(6000,"QRScanedAddFriend");
end

--二维码生成
function GenerateMyQRCode()
	if not friendservice.myqrcode_generated then
		friendservice.myqrcode_generated = true;

		local text = "miniw_player_"..AccountManager:getUin();

		Log("GenerateMyQRCode: '"..text.."'");

		if QRCode:EncodeStringToPngFile(text, friendservice.myqrcode_path, 8, LuaColorRGBA(124, 98, 72, 255), LuaColorRGBA(0, 0, 0, 0)) then
			getglobal("FriendFrameAddFriendFrameQRCode"):SetTexture(friendservice.myqrcode_path, true);
		end
	end
end

--二维码分享
function FriendFrameAddFriendFrameShareBtn_OnClick()
	local str;

	str = ClientMgr:getVersionParamStrNoCheck("shareF_icon", GetS(3600));
	SnapshotForShare:setParam(SHARE_SHAREURLICON, str);

	str = ClientMgr:getVersionParamStrNoCheck("shareF_wechatTitle", GetS(4768));
	SnapshotForShare:setParam(SHARE_WECHATURLTITLE, str);

	str = ClientMgr:getVersionParamStrNoCheck("shareF_wechatText", GetS(4768));
	SnapshotForShare:setParam(SHARE_WECHATURLTEXT, str);

	str = ClientMgr:getVersionParamStrNoCheck("shareF_qqTitle", GetS(4767));
	SnapshotForShare:setParam(SHARE_QQURLTITLE, str);

	str = ClientMgr:getVersionParamStrNoCheck("shareF_qqText", GetS(4768));
	SnapshotForShare:setParam(SHARE_QQURLTEXT, str);

	str = ClientMgr:getVersionParamStrNoCheck("shareF_sinaTitle", GetS(4768));
	SnapshotForShare:setParam(SHARE_SINAURLTITLE, str);

	MiniwShare("", "http://www.mini1.cn/active/index.html");
end

--------------------------------------------- 通用 ---------------------------------------------

function InitFriendListLayout(container_name)

	local entryHeight = FriendEntryHeights[container_name];

	for i = 1, 999 do
		if HasUIFrame(container_name.."Entry"..i) == false then
			break;
		end

		local fridUi = getglobal(container_name.."Entry"..i);
		fridUi:SetPoint("topleft", container_name.."Plane", "topleft", 0, (entryHeight + 6) * (i - 1));
	end
end

function UpdateFriendEntry(fridUi, fridData)
	local fridUiName = fridUi:GetName();
	if fridData then
		print("UpdateFriendEntry:", fridData);
		getglobal(fridUiName.."BasicInfoName"):SetText(fridData.name or "");

		getglobal(fridUiName.."BasicInfoUin"):SetText(GetS(4714, getShortUin(fridData.uin or 0)));

		local gender = fridData.gender or 0;
		if gender == 1 then  --male
			getglobal(fridUiName.."BasicInfoGenderIcon"):SetTexUV("txbj_icon01");
		elseif gender == 2 then  --female
			getglobal(fridUiName.."BasicInfoGenderIcon"):SetTexUV("txbj_icon02");
		else  --secret
			getglobal(fridUiName.."BasicInfoGenderIcon"):SetTexUV("txbj_icon03");
		end

		if HasUIFrame(fridUiName.."TrackBtn") then
			getglobal(fridUiName.."TrackBtn"):Hide();
		end

		if fridData.is_online then
			if fridData.is_ingame then
				getglobal(fridUiName.."BasicInfoStatus"):SetText(GetS(4711));
			else
				getglobal(fridUiName.."BasicInfoStatus"):SetText(GetS(4715));
			end

			if HasUIFrame(fridUiName.."TrackBtn") and fridData.uin ~= 1000 then
				--单机挖穿地球
				Log("TrackBtn:111");
				local trackBtn = getglobal(fridUiName.."TrackBtn");
				local id = trackBtn:GetClientID();

				trackBtn:Show();	--LLDO:在线, 显示追踪按钮
				
				if fridData.is_ingame then
					Log("TrackBtn:222:");
					trackBtn:SetClientID(0);
				else
					Log("TrackBtn:333:");
					if id and id == 1 then
						Log("LLDO:djwcdq:");
						--单机挖穿地球
						trackBtn:Hide();
						getglobal(fridUiName.."BasicInfoStatus"):SetText(GetS(9316));
					end
				end
			end
		else
			getglobal(fridUiName.."BasicInfoStatus"):SetText(GetS(4716));

			if HasUIFrame(fridUiName.."TrackBtn") and fridData.uin ~= 1000 then
				local trackBtn = getglobal(fridUiName.."TrackBtn");
				trackBtn:SetClientID(0);
			end
		end

		UpdateFriendHeadButton(fridUiName.."BasicInfoHead", fridData);
	else
		getglobal(fridUiName.."BasicInfoName"):SetText("???");
		getglobal(fridUiName.."BasicInfoGenderIcon"):SetTexUV("txbj_icon03");
		getglobal(fridUiName.."BasicInfoStatus"):SetText(GetS(4716));
		getglobal(fridUiName.."BasicInfoHead".."Icon"):SetTexture("items/hand.png");
	end
end

function GetFriendHeadIconIndex(fridData)
	if fridData.headskin and fridData.headskin > 0 then
		local skinDef = DefMgr:getRoleSkinDef(fridData.headskin);
		if skinDef ~= nil then
			return skinDef.Head;
		end
	end

	if fridData.headmodel and fridData.headmodel > 0 then
		return fridData.headmodel;
	else
		return 1;
	end
end

function UpdateFriendHeadButton(headbutton, fridData)
	Log("UpdateFriendHeadButton "..headbutton);

	local head = GetFriendHeadIconIndex(fridData);
	getglobal(headbutton.."Icon"):SetTexture("ui/roleicons/"..head..".png");

	if fridData.headurl and fridData.headurl ~= "" then
		local cacheFilePath = friendservice.downloadThumbnailRoot..GetCacheFileNameFromUrl(fridData.headurl);
		DownloadThumbnail({fridData.headurl}, cacheFilePath, headbutton.."Icon");
	end

	if  fridData.headframe and fridData.headframe > 0 then
		changeHeadFrameTxtPic(fridData.headframe, headbutton.."FrameNormal");
		changeHeadFrameTxtPic(fridData.headframe, headbutton.."FramePushedBG");
	else
		changeHeadFrameTxtPic(1, headbutton.."FrameNormal");
		changeHeadFrameTxtPic(1, headbutton.."FramePushedBG");
	end
end

function UpdateFriendHead(headicon, headframe, fridData)
	Log("UpdateFriendHead "..headframe);

	fridData = fridData or {};

	local head = GetFriendHeadIconIndex(fridData);
	getglobal(headicon):SetTexture("ui/roleicons/"..head..".png");

	if fridData.headurl and fridData.headurl ~= "" then
		local cacheFilePath = friendservice.downloadThumbnailRoot..GetCacheFileNameFromUrl(fridData.headurl);
		DownloadThumbnail({fridData.headurl}, cacheFilePath, headicon);
	end

	if fridData.headframe and fridData.headframe > 0 then
		changeHeadFrameTxtPic(fridData.headframe, headframe);
	else
		changeHeadFrameTxtPic(1, headframe);
	end
end

--------------------------------------------- 帮助 ---------------------------------------------

function FriendFrameHelpBtn_OnClick()
	getglobal("FriendHelpFrame"):Show();
end

function FriendHelpFrame_OnLoad()
	getglobal("FriendHelpBoxContent"):SetText(GetS(4764), 140, 103, 84);
end

function FriendHelpFrame_OnShow()
	local lines = getglobal("FriendHelpBoxContent"):GetTextLines();
	if lines <= 14 then
		getglobal("FriendHelpBoxPlane"):SetSize(890, 370);
		getglobal("FriendHelpBoxContent"):SetSize(890, 370);
	else
		getglobal("FriendHelpBoxPlane"):SetSize(890, 370+(lines-14)*30);
		getglobal("FriendHelpBoxContent"):SetSize(890, 370+(lines-14)*30);
	end
end

function FriendHelpFrameClose_OnClick()
	getglobal("FriendHelpFrame"):Hide();
end


----------------------------------------------------------------------------------------


function ApplyAddFrameClose_OnClick()
	getglobal("ApplyAddFrame"):Hide();
end

function AddFriendListBtn_OnClick()
	getglobal("ApplyAddFrame"):Show();
end

function ApplyAddFrame_OnShow()
	UpdateAddingFriends();
	SetAddFriendMessagesReaded();
end

function BlacklistFrameClose_OnClick()
	getglobal("BlacklistFrame"):Hide();
end

function BlacklistBtn_OnClick()
	getglobal("BlacklistFrame"):Show();
end


function BlackListFrame_OnShow()
	-- ReqAddBlacklist(204956795);
	-- ReqAddBlacklist(204922313);
	-- ReqAddBlacklist(204966891);
	-- ReqAddBlacklist(204966931);
	ShowBlacklistDetail();
end

function BlackListFrame_OnHide()
end

function BlacklistRemoveTemplate_OnClick()
	local id = this:GetParentFrame():GetClientID();

	local blackData = friendservice.blacklist[id];
	if blackData then
		ReqRemoveBlacklist(blackData.uin);
	end

end

function BlacklistClear_OnClick()
	ReqClearBlacklist();
end

function BlacklistAdd_OnClick()
	
	if #friendservice.myfriends >=30 then 
		ShowGameTips(GetS(9324), 3);
		return;
	end

	MessageBox(5, GetS(9323), function(btn, uin)
		if btn == 'left' then
			local briefInfo = RoomInteractiveData.curOptionFuncBriefInfo;
			if briefInfo then
				ReqAddBlacklist(briefInfo.uin);
			end
		end
	end, uin);
end

function PlaymateAdd_OnClick()
	statisticsGameEvent(6004)
	local id = this:GetParentFrame():GetClientID();
	local playmateData = recentPlaymate.playerUins[id];
	if playmateData then
		ReqAddFriend(playmateData);
	end
end

-----------------------------------------------------------------------------------------



local l_RoomPlayerNum = 0;
local l_BlacklistNum = 0;

function QueryAndKickPlayerInBlackList()
	if not IsRoomOwner() then return end

	local num = ClientCurGame:getNumPlayerBriefInfo();
	local blackNum = #friendservice.blacklist;
	if num == l_RoomPlayerNum and blackNum == l_BlacklistNum then
		return;
	else 
		l_RoomPlayerNum = num;
		l_BlacklistNum= blackNum;
	end

	for i=1, num do
		if i <= RoomInteractiveData.maxPlayerNum-1 then
			local briefInfo = ClientCurGame:getPlayerBriefInfo(i-1);
			if briefInfo  then
				for i = 1,#friendservice.blacklist do 
					local blackData = friendservice.blacklist[i];
					if briefInfo.uin == blackData.uin then 
						BlacklistKickPlayer(blackData.uin);
					end
				end
			end
		end
	end
end

function BlacklistKickPlayer(uin)
	local briefInfo = ClientCurGame:findPlayerInfoByUin(uin);
	if briefInfo then
		AccountManager:sendToClientKickInfo(5, briefInfo.uin);
		table.insert(RoomInteractiveData.t_KickInfo, {uin=briefInfo.uin, name=briefInfo.nickname, time=0.5});
	end
end

local l_playmateNumInRoom = 0;

function UpdatePlaymateInGame()
	local num = ClientCurGame:getNumPlayerBriefInfo();
	if num == l_playmateNumInRoom then return end

	if not ClientCurGame:isInGame() and not  AccountManager:getMultiPlayer() > 0 then return end

	for i = 1,num do 
		local briefInfo = ClientCurGame:getPlayerBriefInfo(i-1);
		if briefInfo  then
			recentPlaymate.setPlayerUin(briefInfo.uin);
		end
	end
	l_playmateNumInRoom=num;
	
end

function respGetPlaymate(uin_datas, data)
	if data then 
		for i =1,#data do 
			local uin = data[i];

			local playmateData = uin_datas[uin];
			if playmateData then 
				recentPlaymate.playersData[uin]={};
				recentPlaymate.playersData[uin] = playmateData;
			end
		end
	end 

end

local blackNum_Max = 30;

function ShowBlacklistDetail() --黑名单面板显示
	if not getglobal("BlacklistFrame"):IsShown() then return end

	NeedUpdateBlacklist = false;

	local blcakNum = #friendservice.blacklist;
	local uiFrameName = "BlackListPanelEntry";

	if blcakNum > 0 then 
		getglobal("BlackListPanel"):Show();
		getglobal("BlacklistEmpty"):Hide();

		for i = 1,blackNum_Max do 
			if i>blcakNum then
				getglobal(uiFrameName..i):Hide();
			else
				local blackData = friendservice.blacklist[i];

				getglobal(uiFrameName..i.."BasicInfoName"):SetText(blackData.name);
				getglobal(uiFrameName..i.."BasicInfoUin"):SetText(GetS(4714, getShortUin(blackData.uin or 0)));

				if blackData.is_online then
					if blackData.is_ingame then
						getglobal(uiFrameName..i.."BasicInfoStatus"):SetText(GetS(4711));
					else
						getglobal(uiFrameName..i.."BasicInfoStatus"):SetText(GetS(4715));
					end
				else
					getglobal(uiFrameName..i.."BasicInfoStatus"):SetText(GetS(4716));
				end

				local gender = blackData.gender or 0;
				if gender == 1 then  --male
					getglobal(uiFrameName..i.."BasicInfoGenderIcon"):SetTexUV("txbj_icon01");
				elseif gender == 2 then  --female
					getglobal(uiFrameName..i.."BasicInfoGenderIcon"):SetTexUV("txbj_icon02");
				else  --secret
					getglobal(uiFrameName..i.."BasicInfoGenderIcon"):SetTexUV("txbj_icon03");
				end

				local headUI = uiFrameName..i.."BasicInfoHead";
				UpdateFriendHeadButton(headUI,blackData);

				getglobal(uiFrameName..i):Show();
			end
		end
	else
		getglobal("BlackListPanel"):Hide();
		getglobal("BlacklistEmpty"):Show();
	end
end

-- 判断对方是否在我的黑名单里
function Friend_Isblack(src_uin, des_uin)
	Log("src_uin:"..src_uin..",des_uin:"..des_uin);

	local l_uin = AccountManager:getUin();
	local t_blacklist = friendservice.blacklist;

	if t_blacklist ~=nil and l_uin == src_uin then 
		for k ,v in pairs(t_blacklist) do 
			if v.uin == des_uin and v.relation then 
				return v.relation.is_black;
			end
		end 
	end 
	return false
end

function RecentPlaymate_SwitchIn()
	local num = #recentPlaymate.playerUins;

	local emptyBkg = getglobal("RecentPlaymateEmptyBkg");
	local emptyText = getglobal("RecentPlaymateEmptyTxt");
	local entryName = "RecentPlaymateEntry";

	if num<= 0  then
		emptyBkg:Show();
		emptyText:Show();
		emptyText:SetText(GetS(9322))
	else 
		emptyText:Hide();
		emptyBkg:Hide();
	end

	local allPlayerData = recentPlaymate.playersData
	local currentUin ;

	for i =1,recentPlaymate.player_Max do
		if i>num then 
			getglobal(entryName..i):Hide();
		else
			currentUin = recentPlaymate.playerUins[i];
			local playmateData =allPlayerData[currentUin];
			if playmateData then 
				getglobal(entryName..i.."BasicInfoName"):SetText(playmateData.name);
				getglobal(entryName..i.."BasicInfoUin"):SetText(GetS(4714, getShortUin(playmateData.uin or 0)));

				local roomName = recentPlaymate.playersRoomName[currentUin];
				if roomName then
					getglobal(entryName..i.."BasicInfoStatus"):SetText(GetS(9321,roomName));
				else
					getglobal(entryName..i.."BasicInfoStatus"):SetText("之前与你一起玩耍");
				end
				
				

				local gender = playmateData.gender or 0;
				if gender == 1 then  --male
					getglobal(entryName..i.."BasicInfoGenderIcon"):SetTexUV("txbj_icon01");
				elseif gender == 2 then  --female
					getglobal(entryName..i.."BasicInfoGenderIcon"):SetTexUV("txbj_icon02");
				else  --secret
					getglobal(entryName..i.."BasicInfoGenderIcon"):SetTexUV("txbj_icon03");
				end

				local headUI = entryName..i.."BasicInfoHead";
				UpdateFriendHeadButton(headUI,playmateData);

				getglobal(entryName..i):Show();
			end
		end
	end

	local height = num*(98+10);
	getglobal("RecentPlaymatePlane"):SetHeight(math.max(551, height));

end


function FriendStatusRefrash_OnClick()
	-- if ClientCurGame:isInGame() then	--已经在存档内了
	-- 	ShowGameTips(GetS(1204), 3);
	-- 	return;
	-- end

	if not string.find(this:GetName(),"MyFriendsEntry") then return end
	local id = this:GetParentFrame():GetClientID();

	if id >0 then 
		SelectFriendRefreshIndex = id;
		FriendStatusRefresh(id);
	else 
		return
	end

end

function FriendStatusRefresh(index)
	if refreshTime == 0 then
		refreshTime= os.time();
	else 
		local spaceTime = os.time()-refreshTime;
		if spaceTime <10 then
			local content = GetS(9320,(10-spaceTime));
			ShowGameTips(content, 3);
			return
		else 
			refreshTime= os.time();
		end
	end

	local fridData = friendservice.myfriends[index];
	if fridData then 
		FriendRefresh_ReqFriendRoomByUin(fridData.uin,index);
	end
	IsFriendStatusRefrash=true;
end

function FriendRefresh_ReqFriendRoomByUin(uin,index)
	local url = CreateFriendRequest("/server/room")
					:addparam("cmd", "query_friend_room")
					:addparam("des_uin", uin)
					:addparam("src_uin", AccountManager:getUin())
					:finish();

	getglobal("LoadLoopFrame"):Show();
	ns_http.func.rpc_string_raw(url,FriendRefresh_RsepFriendRoom,index);
end

function FriendRefresh_RsepFriendRoom(retstr,index)
	getglobal("LoadLoopFrame"):Hide();
	local ret = JSON:decode(retstr);

	if ret then
		if ret.result == 0 then
			--查询好友房间成功
			local map_type = ret.map_type;
			local owner_uin = ret.owner_uin;

			getglobal("LoadLoopFrame"):Show();
			if AccountManager:requestRoomListByUin(owner_uin) then
				getglobal("LoadLoopFrame"):Hide();
			else
				ShowGameTips(GetS(146), 3);
			end
			return;
		end
		
	end

	ShowFriendStatus();
	IsFriendStatusRefrash=false
	SelectFriendRefreshIndex = 0;
end

function ShowFriendStatusRefresh()
	local roomNum = AccountManager:getNumRoom();
	local fridUi = getglobal("MyFriendsEntry"..SelectFriendRefreshIndex);
	if not fridUi then return end

	local fridData= friendservice.myfriends[SelectFriendRefreshIndex];
	local textFrame = getglobal(fridUi:GetName().."BasicInfoStatus");

	if roomNum and roomNum > 0 then
		roomDesc = AccountManager:getIthRoom(0);

		if roomDesc and SelectFriendRefreshIndex > 0 then
			local content = roomDesc.nplayers.."/"..roomDesc.maxplayers;
			
			if textFrame then 
				getglobal(fridUi:GetName().."TrackBtn"):Show();
				textFrame:SetText(GetS(9318,roomDesc.roomname,content));
				getglobal(fridUi:GetName().."BasicInfoGenderIcon"):SetGray(false);
				getglobal(fridUi:GetName().."BasicInfoHeadIcon"):SetGray(false);
				getglobal(fridUi:GetName().."BasicInfoHeadFrameNormal"):SetGray(false);
				getglobal(fridUi:GetName().."BasicInfoHeadFramePushedBG"):SetGray(false);
				getglobal(fridUi:GetName().."BasicInfoHeadBkg"):SetGray(false);
				getglobal(fridUi:GetName().."BasicInfoStatus"):SetTextColor(18, 162, 76);
				getglobal(fridUi:GetName().."BasicInfoName"):SetTextColor(108, 75, 59);
				getglobal(fridUi:GetName().."BasicInfoUin"):SetTextColor(108, 75, 59);
				getglobal(fridUi:GetName().."BasicInfoBkg"):SetTextureTemplate("TexTemplate_hyxt_diban02");
			end 
		end
	end	
end

function ShowFriendStatus()
	local fridData= friendservice.myfriends[SelectFriendRefreshIndex];
	local code, ret = BuddyManager:query_friend_info(fridData.uin,true);
	if  code == ErrorCode.OK then  
		fridData = ParseFriendData(ret);
		AddOrUpdateMyFriend(fridData);
	end  
	
	local fridUi = getglobal("MyFriendsEntry"..SelectFriendRefreshIndex);
	if not fridUi then return end
	local textFrame = getglobal(fridUi:GetName().."BasicInfoStatus");

	getglobal(fridUi:GetName().."TrackBtn"):Hide();
	if fridData then 
		if (not fridData.is_online) and fridData.uin ~= 1000 then  --offline
			textFrame:SetText(GetS(4716));
			NeedUpdateMyFriendList = true;
			getglobal(fridUi:GetName().."BasicInfoGenderIcon"):SetGray(true);
			getglobal(fridUi:GetName().."BasicInfoHeadIcon"):SetGray(true);
			getglobal(fridUi:GetName().."BasicInfoHeadFrameNormal"):SetGray(true);
			getglobal(fridUi:GetName().."BasicInfoHeadFramePushedBG"):SetGray(true);
			getglobal(fridUi:GetName().."BasicInfoHeadBkg"):SetGray(true);
			getglobal(fridUi:GetName().."BasicInfoStatus"):SetTextColor(135, 132, 122);
			getglobal(fridUi:GetName().."BasicInfoName"):SetTextColor(135, 132, 122);
			getglobal(fridUi:GetName().."BasicInfoUin"):SetTextColor(135, 132, 122);
			getglobal(fridUi:GetName().."BasicInfoBkg"):SetTextureTemplate("TexTemplate_hyxt_diban03");
		else
			textFrame:SetText(GetS(9316));
			getglobal(fridUi:GetName().."BasicInfoGenderIcon"):SetGray(false);
			getglobal(fridUi:GetName().."BasicInfoHeadIcon"):SetGray(false);
			getglobal(fridUi:GetName().."BasicInfoHeadFrameNormal"):SetGray(false);
			getglobal(fridUi:GetName().."BasicInfoHeadFramePushedBG"):SetGray(false);
			getglobal(fridUi:GetName().."BasicInfoHeadBkg"):SetGray(false);
			getglobal(fridUi:GetName().."BasicInfoStatus"):SetTextColor(18, 162, 76);
			getglobal(fridUi:GetName().."BasicInfoName"):SetTextColor(108, 75, 59);
			getglobal(fridUi:GetName().."BasicInfoUin"):SetTextColor(108, 75, 59);
			getglobal(fridUi:GetName().."BasicInfoBkg"):SetTextureTemplate("TexTemplate_hyxt_diban02");
		end

	end 
end
