Room_Data = {
	password_record = {},
	cur_password = "";
}

t_Province = {
		"未知",
		"山西",
		"辽宁",
		"吉林",
		"黑龙江",
		"江苏",
		"浙江",
		"安徽",
		"福建",
		"江西",
		"山东",
		"河南",
		"湖北",
		"湖南",
		"广东",
		"海南",
		"四川",
		"贵州",
		"云南",
		"陕西",
		"甘肃",
		"青海",
		"台湾",
		"北京",
		"天津",
		"上海",
		"重庆",
		"广西",
		"内蒙古",
		"西藏",
		"宁夏",
		"新疆",
		"香港",
		"澳门",
		"河北",
		"中国",
		}
t_Isp = {
		"未知";
		"电信";
		"联通";
		"移动";
		"网通";
		"铁通";
		"有线";
		"长江";
		"广电";
		"长城";
	}

CurGetRoomNum		= 0;
--local RoomThumbnailDir = "data/http/thumbs_room/"; --下载后写入路径png
local RoomThumbnailDir = "data/http/thumbs/"; --下载后写入路径png

----------------------------------------RoomArchiveTypeFrame-----------------------------------------
local CurChooseType = 0;  --房间筛选的类型 1热门 2历史 3分类
local CurChooseOwData = nil;	--房间筛选的地图

SearchSelectRoomOwUin = 0;


local t_HotOWList = {};				--热门地图
local t_RecommentOWList = {};		--推荐地图
local t_SelectOwList = {};			--查找地图
local t_HostoryOWList = {};
local mRoomFrameMapInfo = {};		--地图详情, 用于下载时用.

----------------------------------------New Filter--------------------------
--拉取地图详情
function ReqHotandRecommentMapInfo()
	Log("kekeke ReqHotandRecommentMapInfo")
	getglobal("LoadLoopFrame"):Show();

	local owids = {};
	mRoomFrameMapInfo = {};

	for i=1, #t_HotOWList do
		table.insert(owids, t_HotOWList[i].owid);
	end

	for i=1, #t_RecommentOWList do
		table.insert(owids, t_RecommentOWList[i].owid);
	end

	ReqMapInfo(owids, RespHotandRecommentMapInfo, nil, {'normal', 'select'});
end

--回调
function RespHotandRecommentMapInfo(maps)
	Log("kekeke RespHotandRecommentMapInfo")
	getglobal("LoadLoopFrame"):Hide();
	var_dump(maps);

	--暂时用不上, 直接用: mapservice.mapInfoCache[owid]
	mRoomFrameMapInfo = maps;
end

-----------------------------------RoomFrame------------------------------------------
CurChooseRoomIdx 			= 0;		--选中的房间的控件名
EnterRoomType				= 0;		--进入的房间的世界类型

local CurRoomListType		= "RoomLobby";	--RoomLobby房间大厅 Search搜索结果 Collect收藏
local GTSurviveGame			= 1;
local GTCreativeGame		= 2;
local GTExtremityGame		= 3;
local GTGameMakerGame		= 4;
local GTFreeSurviveGame		= 6;

LoginRoomClientIp		= 0;

function SetCurRoomListType(type)
	CurRoomListType = type;
end


--------------------------------------------CreateRoom------------------------------------------------------
local function GetWorldDesc(index)
	local myArchiveNum = AccountManager:getMyWorldList():getNumWorld();
	local worldInfo = nil;
	if index <= myArchiveNum then
		local worldInfo = AccountManager:getMyWorldList():getWorldDesc(index-1);
		if IsNewbieWorld(worldInfo.worldid) then
			if index < myArchiveNum then
				worldInfo = AccountManager:getMyWorldList():getWorldDesc(index);
				return worldInfo, 2;
			else
				return nil, 1;
			end
		elseif worldInfo.openpushtype >= 3 then	--正在下载或者空的地图过滤掉
			return nil, 1;
		else
			return worldInfo, 1;
		end
	else
		return nil, 1;
	end
end

------------------------------------CreateRoomFrameSet-----------------------------------------------
--暂时没用
function ReOpenRoom()
	print('kekeke ReOpenRoom');
	local info = EnterMainMenuInfo.ReopenRoomInfo;
	AccountManager:createRoom(info.WorldType, info.RoomName, info.CreateRoomNum, info.Passworld, info.RoomDescTex, info.Text, info.CreateType, info.CreateRoomLimit, info.IsLanRoom);

	if not AccountManager:requestEnterWorld(info.WorldId, true) then
		ShowGameTips(GetS(146), 3);
		getglobal("MiniLobbyFrame"):Show();
		RequestLoginRoomServer();
		return;
	end

	WWW_ma_multigame();
	ns_ma.ma_play_map_set_enter( { where="join_room3" } )

	SetAllDisableItemPermits(true);

	ShowLoadingFrame();

	if info.WorldType == 0 then
		ClientMgr:statisticsGameEvent("EnterSurviveWNum");
	elseif info.WorldType == 1 or info.WorldType == 3 then
		ClientMgr:statisticsGameEvent("EnterCreateWNum");
	end
	ClientMgr:statisticsGameEvent("CreateRoomNum");
end

------------------------------------------LLDO:新联机大厅---------------------------------------------------------------------------
--全局变量
local mIsLanRoom					= false;	--是否为局域网房间
local mIsOpenMapFrame				= false;	--是否展开地图框
local RoomListNeedResetPos 			= true;		--列表是否要拉到最上方;
local Room_List_Max_Num				= 1000;
local mRoomRoomBoxUI 				= "RoomRoomBox";	--房间滑动框
local mMapRoomBoxUI 				= "MapRoomBox";		--地图框下的房间滑动框
local mFilterType 					= 1;				--房间筛选的分类 1综合 2生存 3创造 4对战 5电路 6解密 7酷跑 8其他
local mIsAllFrameDraw				= false;			--是否为下拉状态.
local mIsOnekeyFastEnter			= false;			--是否是"一键快速进入"

--下拉框变量
local mAllRoomDropVar = {
							CurIndex = 1,
							Btns = {
								--type:0,全部; 1, 玩家; 2, 服务器
								{name=9068, type=0},
								{name=9069, type=1},
								{name=9070, type=2},
							},
		};

--房间列表滚动
local t_RoomDownThumbnail = {
	beginIndex = 0,
	list = {},
}

--地图类型
local t_RoomTypeInfo = {
		{nameId=427, uvname="ljdt_fl_icon05.png",},		--综合
		{nameId=418, uvname="ljdt_fl_icon03.png",},		--生存
		{nameId=419, uvname="ljdt_fl_icon06.png",},		--创造
		{nameId=420, uvname="ljdt_fl_icon07.png",},		--对战
		{nameId=421, uvname="ljdt_fl_icon013.png",},	--电路
		{nameId=422, uvname="ljdt_fl_icon011.png",},	--解密
		{nameId=423, uvname="ljdt_fl_icon09.png",},		--跑酷
		{nameId=3027, uvname="ljdt_fl_icon015.png",},	--其它
	};

--地图组
local mRoomMapVarStruct = {
	CurMapIndex = 0;
	{ID="Hot", nameID = 1063, titleIcon = "ljdt_fl_icon01", mapList = t_HotOWList, boxUI = "MapMapBoxGroup1", maxUINum = 40},					--热门
	{ID="Recomment", nameID = 1061, titleIcon = "ljdt_fl_icon023", mapList = t_RecommentOWList, boxUI = "MapMapBoxGroup2", maxUINum = 40},		--精彩推荐
	{ID="Select", nameID = 9071, titleIcon = "ljdt_fl_icon019", mapList = {}, boxUI = "MapMapBoxGroup3", maxUINum = 40},						--精彩推荐
};

--当前选中的地图, 用来更新下载按钮状态.
local m_RoomFrame_CurSelectedMap = nil;

--左侧导航按钮
local leftframebtnFirstName = "RoomFrameLeftFrameBox";
local mRoomFrameVar = {
	btnW = 128,
	btnH = 63,
	offsetY = 5,
	offsetTop = 0,
	CurLeftBtnIndex = 1,
	LastBtnIndex = 1,		--上一个按钮索引, 收藏按钮会用到, 没有房间, 则切换到之前的按钮.

	leftBtns = {
		{filterType = 1, bHide = false, nameID = 3864, normalIcon = "ljdt_fl_icon02", checkIcon = "ljdt_fl_icon01"},	--热门
		{filterType = 2, bHide = false, nameID = 418, normalIcon = "ljdt_fl_icon04", checkIcon = "ljdt_fl_icon03"},		--冒险
		{filterType = 3, bHide = false, nameID = 419, normalIcon = "ljdt_fl_icon06", checkIcon = "ljdt_fl_icon05"},		--创造
		{filterType = 4, bHide = false , nameID = 420, normalIcon = "ljdt_fl_icon08", checkIcon = "ljdt_fl_icon07"},	--对战
		{filterType = 7, bHide = false, nameID = 423, normalIcon = "ljdt_fl_icon010", checkIcon = "ljdt_fl_icon09"},	--酷跑
		{filterType = 6, bHide = false, nameID = 422, normalIcon = "ljdt_fl_icon012", checkIcon = "ljdt_fl_icon011"},	--解密
		{filterType = 5, bHide = false, nameID = 421, normalIcon = "ljdt_fl_icon014", checkIcon = "ljdt_fl_icon013"},	--电路
		{filterType = 8, bHide = false, nameID = 3027, normalIcon = "ljdt_fl_icon016", checkIcon = "ljdt_fl_icon015"},	--其它
		{filterType = 9, bHide = true, nameID = 897, normalIcon = "ljdt_fl_icon018", checkIcon = "ljdt_fl_icon017"},	--收藏, 特殊处理
	},
};

--搜索框
local mRoomFrame_SearchEditUI = "RoomFrameSearchEdit";
local mRoomFrame_NetNameIDs = {9086, 9087};

--网络信号强弱图标
function UpdateNetDelayUi(room_ui, pingms)
	--Log("UpdateNetDelayUi: "..room_ui:GetName());
	local delay = getglobal(room_ui:GetName().."NetDelay");
	local netIcon = getglobal(room_ui:GetName().."NetIcon");
	if pingms > 1000 or pingms <= 0 then
		delay:SetText("N/A");
	end

	if pingms >= 300 or pingms <= 0 then
		--一般
		delay:SetText(GetS(148));
		delay:SetTextColor(195, 49, 2);
		netIcon:SetTexUV("ljdt_xinhao03");

	elseif pingms >= 100 then
		--良好
		delay:SetText(GetS(149));
		delay:SetTextColor(231, 141, 0);
		netIcon:SetTexUV("ljdt_xinhao02");
	else
		--优秀
		delay:SetText(GetS(150));
		delay:SetTextColor(1, 194, 16);
		netIcon:SetTexUV("ljdt_xinhao01");
	end
end

function UpdateNetDelayByHostUin(uin, pingms)
	Log("UpdateNetDelayByHostUin: "..uin);
	for i=1, Room_List_Max_Num do
		local room = getglobal(mRoomRoomBoxUI .. "Btn" ..i);
		local index = room:GetClientID();

		if index > 0 and index <= AccountManager:getNumRoom() then
			local roomDesc = AccountManager:getIthRoom(index-1);
			if roomDesc.owneruin == uin then
				UpdateNetDelayUi(room, pingms);
			end
		end
	end
end

--这个接口别的文件也有用, 所以保持老的不变: 设置房间类型图标, 酷跑, 生存等
function SetRoomTag(icon, font, index)
	local TypeInfo = {
		{nameId=427, uvname="dtxx_icon_leixing02.png",},	--综合
		{nameId=418, uvname="dtxx_icon_leixing01.png",},	--生存
		{nameId=419, uvname="dtxx_icon_leixing03.png",},	--创造
		{nameId=420, uvname="dtxx_icon_leixing04.png",},	--对战
		{nameId=421, uvname="dtxx_icon_leixing05.png",},	--电路
		{nameId=422, uvname="dtxx_icon_leixing06.png",},	--解密
		{nameId=423, uvname="dtxx_icon_leixing07.png",},	--跑酷
		{nameId=3027, uvname="dtxx_icon_leixing09.png",},	--其它
		{nameId=7570,uvname="dtxx_icon_leixing08.png",},	--录像
	}


	if index == nil or index <= 0 or index > #(TypeInfo) then
		return;
	end

	if icon and HasUIFrame(icon:GetName()) then
		icon:SetTexUV(TypeInfo[index].uvname);
	end
	if font and HasUIFrame(font:GetName()) then
		font:SetText(GetS(TypeInfo[index].nameId)	);
	end
end

--新增房间用: 设置房间类型图标, 酷跑, 生存等
function RoomFrameSetRoomTag(icon, font, index)
	if index == nil or index <= 0 or index > #(t_RoomTypeInfo) then
		return;
	end
	icon:SetTexUV(t_RoomTypeInfo[index].uvname);
	font:SetText(GetS(t_RoomTypeInfo[index].nameId)	);
end

--房间框:存档条滑动, 下载房间截图
function RoomListBox_OnMouseMove()
	HandleRoomBoxMouseMove(mRoomRoomBoxUI);
end

--地图框:
function MapRoomBox_OnMouseMove()
	HandleRoomBoxMouseMove(mMapRoomBoxUI);
end

function HandleRoomBoxMouseMove(roomBoxUI)
	--下载房间截图
	if t_RoomDownThumbnail.beginIndex > 0 and next(t_RoomDownThumbnail.list) ~= nil then
		Log("beginIndex = " .. t_RoomDownThumbnail.beginIndex);
		local room = getglobal(roomBoxUI .. "Btn" .. t_RoomDownThumbnail.beginIndex);
		local box = getglobal(roomBoxUI);
		local top = room:GetRealTop();
		local boxtop = box:GetRealTop();
		if top - boxtop <= 510 then
			local t = t_RoomDownThumbnail.list;
			var_dump(t);
			local num = 0;

			for i=1, 8 do
				if t[i] then
					num = num+1;
					DownloadThumbnail(t[i].url, t[i].file_path, t[i].picName, t[i].md5, 0.3);
				end
			end

			for i=1, num do
				table.remove(t_RoomDownThumbnail.list, 1);
			end

			if next(t_RoomDownThumbnail.list) ~= nil then
				t_RoomDownThumbnail.beginIndex = t_RoomDownThumbnail.beginIndex + num;
			else
				t_RoomDownThumbnail.beginIndex = 0;
			end
		end
	end
end

function HandleRoomList()
	Log("HandleRoomList:");
	if mIsOpenMapFrame then
		--地图页面
		Log("MapFrame:");
		UpdateRoomList(mMapRoomBoxUI);
		Map_Box_Layout();

		--处理"快速进入"房间
		RoomFrame_OnekeyFastEnterRoom();
	else
		Log("RoomFrame:");
		--刷新房间
		UpdateRoomList(mRoomRoomBoxUI);
		--调整滑动框
		RoomBox_Layout();
	end
end

function UpdateRoomList(boxUI)
	Log("UpdateRoomList: Enter! boxUI = " .. boxUI);
	t_RoomDownThumbnail = {
		beginIndex = 0,
		list = {},
	};

	local num = AccountManager:getNumRoom();

	if num ~= 0 and num == CurGetRoomNum then
		ShowGameTips(GetS(569), 3);
	end

	if RoomListNeedResetPos then
		getglobal(boxUI):resetOffsetPos();
	else
		RoomListNeedResetPos = true;
	end

	local selfPing = AccountManager:getSelfPing();

	for i=1, Room_List_Max_Num do
		local roomUI = boxUI .. "Btn" .. i;
		local room = getglobal(roomUI);

		if i <= num then
			room:Show();
			--room:SetClientID(i);

			--房间数据
			local roomDesc = AccountManager:getIthRoom(i-1);

			local roomName 	= getglobal(roomUI.."RoomName");
			local passWord	= getglobal(roomUI.."PassWord");
			local uin	= getglobal(roomUI.."Uin");
			local numIcon	= getglobal(roomUI.."NumIcon");
			local enterBtnNormal = getglobal(roomUI .. "EnterBtnNormal");
			local enterBtn = getglobal(roomUI .. "EnterBtn");
			local playerNum	= getglobal(roomUI.."Num");
			local tag 	= getglobal(roomUI.."Tag");
			local tagIcon   = getglobal(roomUI.."TagIcon");
			local version 	= getglobal(roomUI.."Version");
			local netName 	= getglobal(roomUI.."NetName");
			local collocBtn = getglobal(roomUI.."Collect");
			local collectIcon = getglobal(roomUI.."CollectIcon");
			--local collectName = getglobal(roomUI.."CollectName");
			local foreRoom	= getglobal(roomUI.."ForeEnter");
			local pic	= getglobal(roomUI.."Pic");
			local platformIcon = getglobal(roomUI.."PlatformIcon");
			local gamestage = getglobal(roomUI .. "GameStage");

			--游戏状态
			if roomDesc.game_stage and roomDesc.game_stage == 1 then
				gamestage:Show();
				gamestage:SetText("准备中");
			else
				gamestage:Hide();
			end

			--人数>6:大房间
			if roomDesc.maxplayers > 6 then
				--numIcon:SetTexUV("drlj_renshu03.png");
				getglobal(roomUI.."PCHint"):Show();
			else
				--numIcon:SetTexUV("drlj_renshu01.png");
				getglobal(roomUI.."PCHint"):Hide();
			end

			--1. 房间名
			roomName:SetText(roomDesc.roomname);

			--2. uin
			uin:SetText( getShortUin(roomDesc.owneruin) );

			--3. 人数
			local text = roomDesc.nplayers.."/"..roomDesc.maxplayers;
			numIcon:SetGray(false);
			enterBtnNormal:SetGray(false);
			enterBtn:Enable();
			if roomDesc.nplayers >= roomDesc.maxplayers then
				--人满
				numIcon:SetGray(true);
				enterBtnNormal:SetGray(true);
				enterBtn:Disable();
				--text = "#c060606".. text .."#n";
			end
			playerNum:SetText(text);

			--版本, 平台信息
			local t_extra = JSON:decode(roomDesc.extraData);
			if t_extra then
				version:SetText(t_extra.version);
				local curVersion = ClientMgr:clientVersion();
				local myVer = math.floor(curVersion/256);
				local roomVer = math.floor(ClientMgr:clientVersionFromStr(t_extra.version)/256);
				if myVer ~= roomVer then
					--版本不同, 显示红色
					version:SetTextColor(238, 80, 18);
				else
					version:SetTextColor(255, 255, 255);
				end

				--手机还是pc
				if t_extra.platform == 1 then	--PC
					platformIcon:SetTexUV("drlj_pcbiaoshi");
				else
					platformIcon:SetTexUV("drlj_shouji");
				end
			else
				version:SetText("");
			end

			--地图类型:对战等.
			if roomDesc == nil then return end
			local gameLabel = 0
			if roomDesc ~= nil then
				gameLabel = roomDesc.gamelabel;
			end
			if gameLabel == 0 then
				if roomDesc.gametype == GTSurviveGame or roomDesc.gametype == GTFreeSurviveGame then
					gameLabel = 2;
				elseif roomDesc.gametype == GTCreativeGame or roomDesc.gametype == GTExtremityGame then
					gameLabel = 3;
				end
			end
			RoomFrameSetRoomTag(tagIcon, tag, gameLabel);

			--网络名(如:广东移动)
			netName:SetText(t_Province[roomDesc.province+1]..t_Isp[roomDesc.isp+1]);
			if roomDesc.province > 0 and roomDesc.province == AccountManager:getNetProvince()
			  and roomDesc.isp > 0 and roomDesc.isp == AccountManager:getNetIsp() then
				netName:SetTextColor(244, 178, 31);
			else
				netName:SetTextColor(255, 255, 255);
			end

			--收藏
			local AccountData = AccountManager:getAccountData();
			if AccountData ~= nil then
				if AccountData:isCollectUin(roomDesc.owneruin) then
					--已经收藏
					collectIcon:SetGray(false);
					collocBtn:Show();
				else
					collectIcon:SetGray(true);
					collocBtn:Hide();
				end
			end

			--密码
			-- if roomDesc.password ~= nil and roomDesc.password ~= "" then
			-- 	passWord:Show();
			-- else
			-- 	passWord:Hide();
			-- end

			--上次进入的房间
			-- if AccountManager:getForeRoomUin() == roomDesc.owneruin then
			-- 	foreRoom:Show();
			-- else
			-- 	foreRoom:Hide();
			-- end

			--首先设置默认截图
			pic:SetTexture(mapservice.thumbnailDefaultTexture);
			if roomDesc.thumbnail_url~="" and roomDesc.thumbnail_md5~="" then
				local url_list = {roomDesc.thumbnail_url};
				local cache_file_path = RoomThumbnailDir..roomDesc.thumbnail_md5..roomDesc.thumbnail_ext;
				if i <= 8 then
					DownloadThumbnail(url_list, cache_file_path, pic:GetName(), roomDesc.thumbnail_md5, 0.3);
				else
					table.insert(t_RoomDownThumbnail.list, {url=url_list, file_path=cache_file_path, picName=pic:GetName(), md5=roomDesc.thumbnail_md5})
				end
			end
			--线下载第一页的8张截图, 当向下滚动时, 下载剩下的截图
			t_RoomDownThumbnail.beginIndex = 9;

			--是否为服务器
			if roomDesc.isServer == true then
				platformIcon:SetTexUV("drlj_fuwuqi");
				getglobal(roomUI.."PCHint"):SetText(GetS(6338));
			else
				getglobal(roomUI.."PCHint"):SetText(GetS(6090));
			end

			--网络信号强弱:优秀, 良好...
			if not mIsLanRoom then
				UpdateNetDelayUi(room, roomDesc.lastPing);
			end
		else
			room:Hide();
		end
	end
end

function RoomFrame_OnLoad()
	this:setUpdateTime(0.05);

	this:RegisterEvent("GIE_UPDATE_ROOM");
	this:RegisterEvent("GIE_PING_RESULT");
	this:RegisterEvent("GIE_RSCONNECT_RESULT");
	this:RegisterEvent("GE_WORLD_CHANGE");

	RoomFrame_LeftBtnLayout();
	--RoomBox_Layout();
	Map_Box_Layout();
	MapGroup_Box_Layout("MapMapBox");
	MapGroup_Layout("MapMapBoxGroup1");
	MapGroup_Layout("MapMapBoxGroup2");
end

function RoomFrame_OnEvent()
	local RoomFrame = getglobal("RoomFrame")

	if arg1 == "GIE_UPDATE_ROOM" then
		--1. 刷新房间列表
		if t_autojump_service.play_together.anchorUin > 0 then
			if CurRoomListType == "Search" then
				getglobal("LoadLoopFrame"):Hide();
				local ge = GameEventQue:getCurEvent();
				t_autojump_service.play_together.OnRespSeachRoom(ge.body.room.result)
			end
		else
			if RoomFrame:IsShown() then
				Log("RoomFrame_OnEvent: GIE_UPDATE_ROOM");
				getglobal("LoadLoopFrame"):Hide();

				if CurRoomListType == "Collect" then
					local ge = GameEventQue:getCurEvent();
					if ge.body.room.result == 1 then
						CurGetRoomNum = 0;
					elseif ge.body.room.result == 2 then
						--关注的房间暂时没有开
						Log("RoomFrame_OnEvent: Room_owners you follow are all on vacation now...")
						CurRoomListType = "RoomLobby";
						ShowGameTips(GetS(151), 3);
						--左侧按钮选中状态切换到上一个按钮
						RoomFrame_LeftBtnState(mRoomFrameVar.LastBtnIndex);
					end
				elseif CurRoomListType == "Search" then
					local ge = GameEventQue:getCurEvent();
					Log("Search_Room: result = " .. ge.body.room.result);

					if ge.body.room.result == 1 then
						CurGetRoomNum = 0;
						--使左侧导航按钮都不选中
						RoomFrame_LeftBtnState(0)
						mRoomFrameVar.CurLeftBtnIndex = 0;
					elseif ge.body.room.result == 2 then
						--房主暂时没开房间
						CurRoomListType = "RoomLobby";
						ShowGameTips(GetS(152), 3);
						return;
					end
				else
					local ge = GameEventQue:getCurEvent();
					if ge.body.room.result == 2 then
						local reason = ge.body.room.failreason;
						if reason == -3 then
							ShowGameTips(GetS(282), 3);
						else
							ShowGameTips(GetS(146).."("..reason..")", 3);
						end
					end
				end

				--处理房间列表
				HandleRoomList();
			end
		end
	elseif arg1 == "GIE_PING_RESULT" then
		--网络信号强弱
		if RoomFrame:IsShown() then
			Log("GIE_PING_RESULT:");
			local ge = GameEventQue:getCurEvent();
			UpdateNetDelayByHostUin(ge.body.pingroom.uin, ge.body.pingroom.pingms);
		end
	elseif arg1 == "GIE_RSCONNECT_RESULT" then
		Log("room.lua: " .. "GIE_RSCONNECT_RESULT " .. t_autojump_service.play_together.anchorUin );

		if t_autojump_service.play_together.anchorUin > 0 then return end

		if getglobal("RoomFrame"):IsShown() then
			if mIsLanRoom and getglobal("LoadLoopFrame"):IsShown() then
				Log("RoomFrame_OnEvent GIE_RSCONNECT_RESULT");
				getglobal("LoadLoopFrame"):Hide();
			end

			local ge = GameEventQue:getCurEvent();
			local result = ge.body.roomseverdata.result;

			if result == 3 then
				--切换房间服务器
				Log("lldo: result = 3");
				getglobal("LoadLoopFrame"):Hide();
				ReqRoomByOwId();
			elseif result == 2 or result == 5 then
				ShowGameTips(GetS(146), 3);
			elseif result == 9 then
				--进入房间
				Log("lldo: result = 9");
				if not AccountManager:requestJoinWorld() then
					ShowGameTips(GetS(146), 3);
					return;
				end

				getglobal("RoomFrame"):Hide();

				ShowLoadingFrame();

				if EnterRoomType == GTSurviveGame then
					ClientMgr:statisticsGameEvent("EnterSurviveWNum");
				elseif EnterRoomType == GTCreativeGame then
					ClientMgr:statisticsGameEvent("EnterCreateWNum");
				elseif EnterRoomType == GTGameMakerGame then
					ClientMgr:statisticsGameEvent("EnterGameMakerWNum");
				end
				ClientMgr:statisticsGameEvent("EnterRoomNum");
				local roomDesc = AccountManager:getIthRoom(CurChooseRoomIdx-1);
				if roomDesc then
					ClientMgr:statisticsJoinRoom(mIsLanRoom,roomDesc.gamelabel,SAID_JoinRoomEx);

					--保存密码
					if Room_Data.cur_password ~= "" then
						Room_Data.password_record[roomDesc.owneruin] =Room_Data.cur_password;
						Room_Data.cur_password = "";
					end

					RoomInteractiveData.curRoomName = roomDesc.roomname;
					RoomInteractiveData.curRoomPW = Room_Data.password_record[roomDesc.owneruin] or "";
					RoomInteractiveData.cur_gameLabel = roomDesc.gamelabel;
				end
			elseif result == 10 then
				getglobal("LoadLoopFrame"):Hide();
				ShowGameTips(GetS(566), 3);
			elseif result == 11 then
				getglobal("LoadLoopFrame"):Hide();

				local roomDesc = AccountManager:getIthRoom(CurChooseRoomIdx-1);
				if not roomDesc or not Room_Data.password_record[roomDesc.owneruin] then
					ShowGameTips(GetS(567), 3);
				end

				getglobal("LinkRoomPassWordFrame"):Show();
			elseif result == 12 then
				getglobal("LoadLoopFrame"):Hide();
				ShowGameTips(GetS(568), 3);
			elseif result == 13 then
				getglobal("LoadLoopFrame"):Hide();
				local detailreason = ge.body.roomseverdata.detailreason;
				if detailreason == -3 then
					ShowGameTips(GetS(282), 3);
				else
					ShowGameTips(GetS(4034, detailreason), 3);
				end
			elseif result == 14 then
				getglobal("LoadLoopFrame"):Hide();
				ShowGameTips(GetS(8033), 3);
			elseif result == 15 then
				getglobal("LoadLoopFrame"):Hide();
				ShowGameTips(GetS(573), 3);
			elseif result == 16 then
				getglobal("LoadLoopFrame"):Hide();
				ShowGameTips(GetS(573), 3);
			elseif result == 17 then
				getglobal("LoadLoopFrame"):Hide();
				ShowGameTips(GetS(3630), 3);
			elseif result == 18 then
				getglobal("LoadLoopFrame"):Hide();
				ShowGameTips(GetS(3631), 3);
			end
		else
			Log( "room frame not IsShown" )
		end
	elseif arg1 == "GE_WORLD_CHANGE" then
		--更新下载按钮状态
		if getglobal("RoomFrame"):IsShown() then
			Log("RoomFrame: GE_WORLD_CHANGE: update download state:");
			if m_RoomFrame_CurSelectedMap then
				UpdateFuncBtnDownloadState(getglobal("MapRoomBoxDownloadBtn"), m_RoomFrame_CurSelectedMap);
			end
		end
	else

	end
end

function RoomFrame_OnUpdate()

end

function RoomFrame_OnShow()
    
	Log("RoomFrame_OnShow: Enter!");

	RoomFrameRoomLeftBtn_OnClick(2);		--初始化为房间框
	RoomFrameNetModeBtn_Init();			--初始化为网络联机
	ShowAllRoomItemFrame(false);
	RoomFrameServerChkBtn_Init();		--服务器勾选按钮: 初始化不勾选
	AccountManager:needGetRoomPic(true);

	--初始化房间列表
	InitRoomList();
end

function InitRoomList()
	Log("InitRoomList: Enter! CurChooseType = " .. CurChooseType);
	CurRoomListType = "RoomLobby";
	--getglobal(mRoomFrame_SearchEditUI):Clear();

	--左侧按钮切换到第一个: 热门
	RoomFrame_LeftBtnState(1);

	--如果是从工坊里面点击联机按钮, 相当于搜索地图
	if 0 ~= SearchSelectRoomOwUin then
		--切换到地图框
		RoomFrameRoomLeftBtn_OnClick(1);
		return;
	end

	--拉取房间列表:统一调:ReqRoomByOwId接口.
	-- if not ReqRoomByOwId() then
	-- 	getglobal("RoomFrame"):Hide();
	--  	getglobal("MiniLobbyFrame"):Show();
	-- end
end

function RoomFrame_Hide()
	AccountManager:needGetRoomPic(false);
	getglobal("LoadLoopFrame"):Hide();
	CurGetRoomNum = 0;
	CurChooseOwData = nil;
end

--关闭
function RoomFrameBackBtn_OnClick()
	getglobal("RoomFrame"):Hide();
	if not ClientCurGame:isInGame() then
		getglobal("MiniLobbyFrame"):Show();
	end
end

--版本信息
function UpdateRoomVersionTips()
	Log("UpdateRoomVersionTips:");
	local versionTips = getglobal("RoomFrameBottomVersionTxt");

	--if not IsLanRoom then
		local latestVersion 	= ClientMgr:clientVersionToStr(AccountManager:getRSLatestVersion());
		local curVersion 	= ClientMgr:clientVersionToStr(ClientMgr:clientVersion());
		local text = GetS(361) .. curVersion .. "\t\t" .. GetS(571) .. latestVersion;
		versionTips:SetText(text);
	--else
	--	versionTips:Clear();
	--end
end

--搜索房间
function RoomFrameListSearchEdit_OnFocusLost()
	if ClientMgr:isMobile() then
		SearchRoom();
	end
end

function RoomFrameListSearchEdit_OnEnterPressed()
	UIFrameMgr:setCurEditBox(nil);
	SearchRoom();
end

function RoomFrameTopSearchBtn()
	SearchRoom();
end

--搜索房间或地图
function SearchRoom()
	Log("SearchRoom:");
	-- local uin = getLongUin(tonumber(getglobal("RoomFrameListSearchEdit"):GetText()));

	-- if uin == nil then
	-- 	ShowGameTips(GetS(145), 3);
	-- 	return;
	-- end
	-- CancelAllDownloadingThumbnails();

	-- uin = getLongUin(uin);  --海外加10亿
	-- if not AccountManager:requestRoomListByUin(uin) then
	-- 	ShowGameTips(GetS(146), 3);
	-- else
	-- 	CurRoomListType = "Search";
	-- 	getglobal("RoomFrameBackBtn"):Hide();
	-- 	getglobal("RoomFrameListBackListBtn"):Show();
	-- 	getglobal("LoadLoopFrame"):Show();

	-- 	CurChooseOwData = nil;
	-- end

	local uin = getLongUin(tonumber(getglobal(mRoomFrame_SearchEditUI):GetText()));
	if uin == nil then
		ShowGameTips(GetS(145), 3);
		return;
	end

	CancelAllDownloadingThumbnails();

	uin = getLongUin(uin);  --海外加10亿

	--1. 搜索该uin的房间
	if not AccountManager:requestRoomListByUin(uin) then
		ShowGameTips(GetS(146), 3);
	else
		CurRoomListType = "Search";
		getglobal("LoadLoopFrame"):Show();

		CurChooseOwData = nil;
	end

	--2. 搜索改迷你号的地图:参考:RoomSelectMapFrameSearchBtn_OnClick()
	if mIsOpenMapFrame then
		if not CanUseNet() then
			return;
		end
		ReqSearchMapsByUin(uin, 'select');
	end
end

--搜索地图回调:被调函数:RespSearchMapsByUin()
function RespRoomSearchMapsByUin()
	Log("RespRoomSearchMapsByUin");
	-- if SearchSelectRoomOwUin > 0 and CurChooseOwData then
	-- 	SearchSelectRoomOwUin = 0;
	-- 	local map = GetSearchedMapByOwid(CurChooseOwData.owid);
	-- 	mapservice.searchedMaps = {map};
	-- 	UpdateRoomOwBtnCheckState("RoomSelectMapBoxAuthorSelect1");
	-- 	ReqRoomByOwId();
	-- end
	--UpdateRoomSelectMapBox();

	--LLDO:new
	UpdateRoomSelectMapBox();
end

function UpdateRoomSelectMapBox()
	Log("UpdateRoomSelectMapBox");

	local uin = tonumber(getglobal(mRoomFrame_SearchEditUI):GetText());
	var_dump(mapservice.searchedMaps);

	if uin ~= nil then
		uin = getLongUin(uin);
		Log("uin = " .. uin .. ", mapservice.searchingUin = " .. mapservice.searchingUin);

		if uin == mapservice.searchingUin then
			--当前查找的
			Log("has select");
			local searchNum = #mapservice.searchedMaps;

			if searchNum > 0 then
				--查找到有精选地图
				t_SelectOwList = {};
				for i = 1, searchNum do
					local _map = mapservice.searchedMaps[i];
					table.insert(t_SelectOwList, {map = _map});
				end

				SaveHotAndRecommentMapList("Select", t_SelectOwList);
				SaveHotAndRecommentMapList("Hot", {});
				SaveHotAndRecommentMapList("Recomment", {});
			else
				--没有查找到地图, 显示热门地图
				SaveHotAndRecommentMapList("Select", {});
				SaveHotAndRecommentMapList("Hot", {});
				SaveHotAndRecommentMapList("Recomment", {});
			end

			--更新地图列表布局
			UpdateFilterRoomOw(flushPos);
		else

		end
	else

	end
end

----------------------------------------------------网络模式按钮--------------------------------------------------
function RoomFrameNetModeBtn_Init()
	Log("RoomFrameNetModeBtn_Init: Enter!");

	for i = 1, 2 do
		local btnName = "RoomFrameTopNetBtn" .. i;
		getglobal(btnName .. "Name"):SetText(GetS(mRoomFrame_NetNameIDs[i]));
	end

	-- if mIsLanRoom then
	-- 	--局域网联机
	-- 	RoomFrameNetModeBtn_State(2);
	-- else
	-- 	--网络联机
	-- 	RoomFrameNetModeBtn_State(1);

	-- 	--开关状态:开
	-- 	SwitchBtn1_SetState("RoomFrameTopNetChangeBtn", true);
	-- end

	--开关状态:开
	SwitchBtn1_SetState("RoomFrameTopNetChangeBtn", true);
end

--局域网模式隐藏"热门地图"按钮and"服务器勾选”按钮
function LanModeHideSomeFrame()
	Log("LanModeHideSomeFrame:");
	local hotMapBtn = getglobal("RoomFrameOpenmapBtn");
	local serverChcekBtn = getglobal("RoomFrameServerChkBtn");

	if mIsLanRoom then
		hotMapBtn:Hide();
		serverChcekBtn:Hide();
	else
		hotMapBtn:Show();
		serverChcekBtn:Show();
	end
end

--网络切换按钮
function RoomFrameTopNetChangeBtn_OnClick()
	Log("RoomFrameTopNetChangeBtn_OnClick:");
	local id = 1;

	if mIsLanRoom then
		--局域网 --切换到--> 外网
		id = 1;
	else
		id = 2;
	end

	RoomFrameNetModeBtn_OnClick(id);
end

--id = 1: 左边, 网络联机; id = 2: 右边, 热点联机
function RoomFrameNetModeBtn_OnClick(id)
	if id then
		id = id;
	else
		id = this:GetClientID();
	end

	Log("RoomFrameNetModeBtn_OnClick: Enter!!!");

	if getglobal("LoadLoopFrame"):IsShown() then
		return;
	end

	--2. 登陆房间服务器
	if id == 1 then
		--网络联机
		IsLan = false;

		if AccountManager:isFreeze() then
			ShowGameTips(GetS(762), 3);
			return;
		end
	else
		--热点联机
		IsLan = true;

		--关闭地图框
		RoomFrameRoomLeftBtn_OnClick(2);

		--切换到热门.
		RoomFrame_LeftBtnState(1);
	end

	--登陆服务器
	if AccountManager:loginRoomServer(IsLan) then
		getglobal("LoadLoopFrame"):Show();
		mIsLanRoom = IsLan;


		--按钮状态
		RoomFrameNetModeBtn_State(id);

		--使筛选按钮可用/不可用
		--LanRoomDisableTypeBtn(IsLan);

		--显示或隐藏服务器勾选按钮
		LanModeHideSomeFrame();
	else
		--ShowGameTips(GetS(506), 3);
	end

	Log("RoomFrameNetModeBtn_OnClick: End:");
end

--热点联机, 使筛选按钮不可用
function LanRoomDisableTypeBtn(IsLan)
	Log("LanRoomDisableTypeBtn:");

	local openMapFrameBtn = getglobal("RoomFrameRoomLeftBtn");
	local openMapFrameBtnBkg = getglobal("RoomFrameRoomLeftBtnBkg");
	local hotMapBtn = getglobal("RoomFrameOpenmapBtn");

	if IsLan then
		openMapFrameBtn:Disable();
		openMapFrameBtnBkg:SetGray(true);

		hotMapBtn:Disable();
	else
		openMapFrameBtn:Enable();
		openMapFrameBtnBkg:SetGray(false);

		hotMapBtn:Enable();
	end

	for i = 1, #(mRoomFrameVar.leftBtns) do
		local leftFrame = leftframebtnFirstName;
		local btnName = leftFrame .. "Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end

		local btnObj = getglobal(btnName);
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");

		if IsLan then
			btnObj:Disable();
			normal:SetGray(true);
			checked:SetGray(true);
		else
			btnObj:Enable();
			normal:SetGray(false);
			checked:SetGray(false);
		end
	end
end

function RoomFrameNetModeBtn_State(id)
	Log("RoomFrameNetModeBtn_State: Enter! id = " .. id);

	for i = 1, 2 do
		local btnName = "RoomFrameTopNetBtn" .. i;
		local btnBkg = getglobal(btnName .. "Bkg");
		local btnText = getglobal(btnName .. "Name");
		local netChangeBtnTxt = getglobal("RoomFrameTopNetChangeBtnName");	--LLTODO:new

		if i == id then
			--选中
			btnBkg:Show();
			btnText:SetTextColor(255, 253, 233);

			netChangeBtnTxt:SetText(GetS(mRoomFrame_NetNameIDs[i]));
			netChangeBtnTxt:Show();
		else
			btnBkg:Hide();
			btnText:SetTextColor(178, 151, 107);
		end
	end
end
-----------------------------------------------------------------------------------------------------------

--被调函数: RequestLoginRoomServer();
function RoomFrameRequestLoginRoomServer()
	Log("RoomFrameRequestLoginRoomServer:");
	local id = 1;

	-- if mIsLanRoom then
	-- 	id = 2;
	-- else
	-- 	id = 1;
	-- end

	--初始化始终是网络联机
	RoomFrameNetModeBtn_OnClick(id);
end

--底部刷新按钮
function RoomFrameBottomFlashBtn_OnClick()
	Log("RoomFrameBottomFlashBtn_OnClick:");

	if CurRoomListType == "Search" then
		--上一步是搜索, 然后点击刷新, 左侧按钮切换到第一个
		CurRoomListType = "RoomLobby";
		RoomFrame_LeftBtnState(1);
	end

	UpdateMapOrRoomPage();
end

--2. 左侧按钮布局.------------------------------------------------------------------------------------------------
function RoomFrame_LeftBtnLayout()
	Log("NewStoreFrame_LeftBtnLayout: Enter!");

	local leftFrame = leftframebtnFirstName;
	local planeUI = leftFrame .. "Plane";
	local y = mRoomFrameVar.offsetTop;

	for i = 1, #(mRoomFrameVar.leftBtns) do
		local btnName = leftFrame .. "Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end

		local btnObj = getglobal(btnName);
		btnObj:SetPoint("top", planeUI, "top", 0, y);

		local nameObj = getglobal(btnName .. "Name");
		local nameText = GetS(mRoomFrameVar.leftBtns[i].nameID);
		nameObj:SetText(nameText);

		if mRoomFrameVar.leftBtns[i].bHide then
			--隐藏
			btnObj:Hide();
		else
			--显示
			btnObj:Show();
			y = y + mRoomFrameVar.offsetY + mRoomFrameVar.btnH;
		end
	end

	--首次打开, 切换到第一个按钮
	RoomFrame_LeftBtnState(1);
end

--3. 左侧按钮状态
function RoomFrame_LeftBtnState(id)
	Log("RoomFrame_LeftBtnState: id = " .. id);

	--1. 切换按钮状态
	for i = 1, #(mRoomFrameVar.leftBtns) do
		local btnName = leftframebtnFirstName .. "Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end

		local name = getglobal(btnName .. "Name");
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");
		local icon = getglobal(btnName .. "Icon");

		if id == i then
			--1. 记录前一次的索引
			mRoomFrameVar.LastBtnIndex = mRoomFrameVar.CurLeftBtnIndex

			--1. 记录当前索引
			mRoomFrameVar.CurLeftBtnIndex = id;

			--2. 按钮状态
			normal:Hide();
			checked:Show();
			name:SetTextColor(121, 89, 58);
			icon:SetTexUV(mRoomFrameVar.leftBtns[i].checkIcon);

			--3. 房间筛选类型
			mFilterType = mRoomFrameVar.leftBtns[i].filterType;
		else
			normal:Show();
			checked:Hide();
			name:SetTextColor(236, 204, 142);
			icon:SetTexUV(mRoomFrameVar.leftBtns[i].normalIcon);
		end
	end

	--2. 收藏按钮特殊处理
	RoomFrame_LeftFrameCollocBtnState(id);

	--显示快速进入按钮
	RoomFrame_ShowFastEnterBtn();
end

--左侧筛选按钮点击
function RoomFrameLeftBtn_OnClick(id)
	Log("RoomFrameLeftBtn_OnClick: Enter!");

	if id then
		id = id;
	else
		id = this:GetClientID();
	end

	if id == 9 then
		--收藏按钮可以重复点击

	elseif id == mRoomFrameVar.CurLeftBtnIndex then
		--已经在这个页面.
		return;
	end

	CurRoomListType = "RoomLobby";

	--切换
	RoomFrame_LeftBtnState(id);

	UpdateMapOrRoomPage("leftBtn");
end

--收藏按钮特殊处理
function RoomFrame_LeftFrameCollocBtnState(id)
	Log("RoomFrame_LeftFrameCollocBtnState: id = " .. id);

	local btnUI = "RoomFrameLeftFrameCollocBtn";
	local checked = getglobal(btnUI .. "Check");

	if id == 9 then
		--checked:Show();
	else
		--checked:Hide();
	end
end

--拉取地图或房间---------------------------------------------------------------------------------
function UpdateMapOrRoomPage(sType)
	Log("UpdateMapOrRoomPage:");

	if mFilterType == 9 then
		--1. 如果是收藏
		Log("Collect:");
		RoomFrameRoomLeftBtn_OnClick(2);
		GetCollectRoom();
	else
		if mIsOpenMapFrame then
			--地图页面, 拉取地图和房间
			if sType and sType == "leftBtn" then
				--点击左侧筛选按钮, 需要刷新地图
				CurChooseOwData = nil;
				ReqRoomFilter(0);
			end

			ReqRoomByOwId();	--刷新改为刷新当前选择的地图的房间
		else
			--拉取房间
			CurChooseOwData = nil;
			ReqRoomByOwId();
		end
	end
end

--4. 展开/关闭地图框
function RoomFrameRoomLeftBtn_OnClick(id)
	Log("RoomFrameRoomLeftBtn_OnClick: Enter!");

	if id then
		id = id;
	else
		if mIsOpenMapFrame then
			--地图框 --> 房间框
			id = 2;
		else
			id = 1;
		end
	end

	if id == 1 then
		--从房间框-->(打开) --> 地图框
		Log("1:");
		mIsOpenMapFrame = true;
		getglobal("RoomFrameRoom"):Hide();
		getglobal("RoomFrameMap"):Show();
		getglobal("RoomFrameOpenmapBtnIcon"):setUvType(5);

		--切换到网络联机
		RoomFrameNetModeBtn_OnClick(1);
		--拉取房间列表
		--ReqRoomByOwId();

		--拉取地图列表
		if 0 ~= SearchSelectRoomOwUin then
			--地图信息是传进来的, 所以直接刷新页面就好
			Log("RoomFrame_Minirowks:");
			SearchSelectRoomOwUin = 0;
			UpdateFilterRoomOw(0);
		else
			CurChooseOwData = nil;
			ReqRoomFilter(0);
		end
	else
		mIsOpenMapFrame = false;
		getglobal("RoomFrameRoom"):Show();
		getglobal("RoomFrameMap"):Hide();
		getglobal("RoomFrameOpenmapBtnIcon"):setUvType(0);
	end

	--显示快速进入按钮
	RoomFrame_ShowFastEnterBtn();
end

--5. 房间列表
function RoomBox_Layout()
	Log("RoomBox_Layout:");
	local maxRoomNum = 20;
	local roomBoxUI = mRoomRoomBoxUI;
	local planeUI = roomBoxUI .. "Plane";
	local height = 130;
	local topOffset = 0;
	local y = topOffset;
	local bIsShowNoRoomFrame = true;

	for i = 1, maxRoomNum do
		local itemName = roomBoxUI .. "Btn" .. i;

		if not HasUIFrame(itemName) then
			break;
		end

		local item = getglobal(itemName);

		if item:IsShown() then
			local row = math.floor((i + 1) / 2);
			y = (row - 1) * height;

			if (i % 2) == 1 then
				--左边
				item:SetPoint("topright", planeUI, "top", -5, y);
			else
				--右边
				item:SetPoint("topleft", planeUI, "top", 5, y);
			end

			--有房间
			bIsShowNoRoomFrame = false;
		else
			break;
		end
	end

	--无房间提示框
	ShowNoRoomFrame(bIsShowNoRoomFrame, "RoomFrameRoomNoRoom", "RoomRoomBoxFreshBtn");

	--调整滑动框
	local bottomOffset = 60;
	local plane = getglobal(planeUI);
	local planeWidth = plane:GetWidth();
	local boxHeight = getglobal(roomBoxUI):GetHeight();
	y = y + height;
	if y < boxHeight then
		y = boxHeight;
	else
		--加上刷新按钮的高度
		y = y + bottomOffset;
	end
	plane:SetSize(planeWidth, y);
end

--6. 地图框房间列表
function Map_Box_Layout()
	Log("Map_Box_Layout:");
	local maxRoomNum = 20;
	local roomBoxUI = "MapRoomBox"; --"MapRoomBox";
	local planeUI = roomBoxUI .. "Plane";
	local height = 130;
	local topOffset = 0;
	local y = topOffset;
	local bNoRoom = true;	--没有房间

	for i = 1, maxRoomNum do
		local itemName = roomBoxUI .. "Btn" .. i;

		if not HasUIFrame(itemName) then
			break;
		end

		local item = getglobal(itemName);

		if item:IsShown() then
			bNoRoom = false;
			item:SetPoint("top", planeUI, "top", 0, y);
			y = y + height;
		end
	end

	--无房间提示
	RoomFrame_HideOrShowSomeThing(bNoRoom, "MapRoomBoxNoRoomTxt");

	--下载按钮, 只有选择了地图,才显示.
	RoomFrame_HideOrShowSomeThing(false, "MapRoomBoxDownloadBtn");
	if 0 ~= mRoomMapVarStruct.CurMapIndex and m_RoomFrame_CurSelectedMap then
		Log("Select_A_Map:");
		RoomFrame_HideOrShowSomeThing(bNoRoom, "MapRoomBoxDownloadBtn");
		UpdateFuncBtnDownloadState(getglobal("MapRoomBoxDownloadBtn"), m_RoomFrame_CurSelectedMap);
	end

	--调整滑动框
	local bottomOffset = 60;
	local plane = getglobal(planeUI);
	local planeWidth = plane:GetWidth();
	local boxHeight = getglobal(roomBoxUI):GetHeight();
	Log("roomBoxUI = " .. roomBoxUI .. ", boxHeight = " .. boxHeight .. ", y = " .. y .. "height = " .. height);
	if y < boxHeight then
		y = boxHeight;
	else
		y = y + bottomOffset;
	end
	plane:SetSize(planeWidth, y);
end

--7. 地图组
--6. 地图框地图组列表
function MapGroup_Box_Layout(boxUI)
	Log("MapGroup_Box_Layout: boxUI = " .. boxUI);
	local maxRoomNum = 20;
	local roomBoxUI = boxUI; --"MapRoomBox";
	local planeUI = roomBoxUI .. "Plane";
	local height = 130;
	local topOffset = 0;
	local y = topOffset;
	local bNoMap = true;	--没有地图提示

	for i = 1, maxRoomNum do
		local itemName = roomBoxUI .. "Group" .. i;

		if not HasUIFrame(itemName) then
			break;
		end

		local group = getglobal(itemName);

		if group:IsShown() then
			if i <= #mRoomMapVarStruct then
				local title = getglobal(itemName .. "TopTitle");
				local titleIcon = getglobal(itemName .. "TopTitleIcon")

				bNoMap = false;
				title:SetText(GetS(mRoomMapVarStruct[i].nameID));
				titleIcon:SetTexUV(mRoomMapVarStruct[i].titleIcon);
				group:SetPoint("top", planeUI, "top", 0, y);

				--动态获取高度, 因为组的高度是变的
				height = group:GetHeight();
				y = y + height;
			end
		end
	end

	--无地图提示
	RoomFrame_HideOrShowSomeThing(bNoMap, "MapMapBoxNoMapTxt");

	--调整滑动框
	local plane = getglobal(planeUI);
	local planeWidth = plane:GetWidth();
	local boxHeight = getglobal(roomBoxUI):GetHeight();
	Log("boxUI = " .. boxUI .. ", boxHeight = " .. boxHeight .. ", y = " .. y .. ", height = " .. height);
	if y < boxHeight then
		y = boxHeight;
	end
	plane:SetSize(planeWidth, y);
end

--地租组内条目列表
function MapGroup_Layout(groupUI)
	Log("MapGroup_Layout:");
	local maxRoomNum = 20;
	local roomBoxUI = groupUI; --"MapRoomBox";
	local height = 100;
	local topOffset = 40;
	local y = topOffset;

	for i = 1, maxRoomNum do
		local itemName = roomBoxUI .. "Btn" .. i;

		if not HasUIFrame(itemName) then
			break;
		end

		local item = getglobal(itemName);

		if item:IsShown() then
			--item:SetPoint("top", roomBoxUI, "top", 0, y);
			--y = y + height;

			local row = math.floor((i + 1) / 2);
			y = (row - 1) * height + topOffset;

			if (i % 2) == 1 then
				--左边
				item:SetPoint("topright", roomBoxUI, "top", -5, y);
			else
				--右边
				item:SetPoint("topleft", roomBoxUI, "top", 5, y);
			end
		end

	end

	--调整组
	y = y + height;
	Log("y = " .. y);
	local frame = getglobal(roomBoxUI);
	local frameWidth = frame:GetWidth();
	frame:SetSize(frameWidth, y);

	--调整滑动框
	MapGroup_Box_Layout("MapMapBox");
end

--显示或隐藏控件
function RoomFrame_HideOrShowSomeThing(bIsShow, UIName)
	if bIsShow then
		getglobal(UIName):Show();
	else
		getglobal(UIName):Hide();
	end
end

--下载按钮相关: MapRoomBoxDownloadBtn;
function RoomFrameListDownloadBtn_OnClick()
	Log("RoomFrameListDownloadBtn_OnClick:");
	local btnName = this:GetName();
	local options = {};
	local map = m_RoomFrame_CurSelectedMap;

	var_dump(options);

	if map then
		if getglobal(btnName .. "Name1"):IsShown() then  --下载
			DownloadMap(map, options);

			--下载上报
			MapHandleReport(3, 15, map.owid);
			MapHandleReport(4, 15, map.owid);
		elseif getglobal(btnName .. "Name2"):IsShown() then  --创建
			local isRecommend = false;
			-- if string.find(funcBtnUi:GetName(), "Recomment") then
			-- 	isRecommend = true;
			-- end

			FastOpenOnLine(tonumber(map.owid), isRecommend);
		elseif getglobal(btnName .. "Name3"):IsShown() then  --暂停
			StopDownloadMap(map);
		end
	end
end

--刷新房间
function RoomFrameListFreshBtn_OnClick()
	Log("RoomFrameListFreshBtn_OnClick:");
	ReqRoomByOwId();
end

--拉取房间列表
function ReqRoomByOwId(owid)
	Log("ReqRoomByOwId:");
	AccountManager:clearRoomList();
	CancelAllDownloadingThumbnails();

	--1. 地图owid
	if owid then
		owid = owid;
	else
		owid = GetRoomCurChooseOwId();
	end

	Log("ReqRoomByOwId_owid = " .. owid);

	--2. 服务器还是玩家
	local host_type = mAllRoomDropVar.Btns[mAllRoomDropVar.CurIndex].type or 0;	--LLDO:加上host_type参数.

	statisticsGameEvent(605, "%d", mFilterType);

	if not AccountManager:requestRoomList(mFilterType, 0, owid, host_type) then
		ShowGameTips(GetS(146), 3);
		return false;
	else
		AccountManager:clearRoomList();
		CurGetRoomNum = 0;
		getglobal("LoadLoopFrame"):Show();
		return true;
	end
end

function GetRoomCurChooseOwId()
	if CurChooseOwData then
		return CurChooseOwData.owid;
	else
		return "";
	end
end

--是否显示"无房间框"
function ShowNoRoomFrame(bIsShow, NoRoomFrameUI, FlashBtnUI)
	--Log("ShowNoRoomFrame:");
	local frame = getglobal(NoRoomFrameUI);

	if bIsShow then
		if not frame:IsShown() then
			frame:Show();
		end

		--刷新按钮
		if FlashBtnUI then
			local flashBtn = getglobal(FlashBtnUI);

			if flashBtn:IsShown() then
				flashBtn:Hide();
			end
		end
	else
		if frame:IsShown() then
			frame:Hide();
		end

		if FlashBtnUI then
			local flashBtn = getglobal(FlashBtnUI);

			if not flashBtn:IsShown() then
				--flashBtn:Show();
			end
		end
	end
end

--服务器选择
function RoomFrameTopAllRoom_OnClick()
	Log("RoomFrameTopAllRoom_OnClick:");

	if mIsAllFrameDraw then
		--下拉->收起
		ShowAllRoomItemFrame(false);
	else
		ShowAllRoomItemFrame(true);
	end
end

function ShowAllRoomItemFrame(bIsShow)
	Log("ShowAllRoomItemFrame:");
	local allroomBtnUI = "RoomFrameTopAllRoom";
	local icon = getglobal(allroomBtnUI .. "Icon");
	local itemFrame = getglobal(allroomBtnUI .. "Item");

	if bIsShow then
		--下拉
		mIsAllFrameDraw = true;
		itemFrame:Show();
		AllRoomItemBtn_Layout();
		--icon:setUvType(5);
	else
		mIsAllFrameDraw = false;
		itemFrame:Hide();
		--icon:setUvType(0);
	end
end

function AllRoomItemBtn_Layout()
	Log("AllRoomItemBtn_Layout");
	local h = 52;
	local topOffset = 40;
	local y = topOffset;

	for i = 1, #(mAllRoomDropVar.Btns) do
		local drapFrameUI = "RoomFrameTopAllRoomItem";
		local btnUI = drapFrameUI .. "Server" .. i;
		local btn = getglobal(btnUI);
		local name = getglobal(btnUI .. "Name");

		btn:SetPoint("top", drapFrameUI, "top", 0, y);
		name:SetText(GetS(mAllRoomDropVar.Btns[i].name));

		y = y + h;
	end
end

--全部房间
function AllRoomItemBtn_OnClick(id)
	Log("AllRoomItemBtn_OnClick:");

	if id then
		id = id;
	else
		id = 1;--this:GetClientID() or 1;
	end

	Log("id = " .. id);
	mAllRoomDropVar.CurIndex = id;
	getglobal("RoomFrameTopAllRoomName"):SetText(GetS(mAllRoomDropVar.Btns[id].name));
	ShowAllRoomItemFrame(false);

	--拉取地图或房间
	UpdateMapOrRoomPage();
end

--服务器勾选按钮
function RoomCheckBtnTemplate_OnClick()
	Log("RoomCheckBtnTemplate_OnClick:");

	local btnName = this:GetName();
	local tick = getglobal(this:GetName().."Tick");


	if tick:IsShown() then
		--从勾选-->变为不勾选, 即所有房间
		tick:Hide();
		AllRoomItemBtn_OnClick(1);
	else
		--从不勾选-->变为勾选, 即只看服务器.
		tick:Show();
		AllRoomItemBtn_OnClick(3);
	end
end

--勾选按钮初始化:默认不勾选
function RoomFrameServerChkBtn_Init()
	Log("RoomFrameServerChkBtn_Init:");

	local tick = getglobal("RoomFrameServerChkBtnTick");

	mAllRoomDropVar.CurIndex = 1;
	tick:Hide();
end

--刷新地图
function RoomFrameMapFreshBtn_OnClick()
	local id = this:GetParentFrame():GetParentFrame():GetClientID();

	--id = 1: 刷新热门地图. id = 2:刷新推荐地图
	Log("RoomFrameMapFreshBtn_OnClick: id = " .. id);
	ReqRoomFilter(id);
end

--拉取地图列表
function ReqRoomFilter(flushPos)
	Log("ReqRoomFilter: FilterType = " .. mFilterType);
	local label = mFilterType;
	local host_type = mAllRoomDropVar.Btns[mAllRoomDropVar.CurIndex].type or 0;

	CancelAllDownloadingThumbnails();

	if AccountManager:requestHotRoomList(label, flushPos, host_type) then
		getglobal("LoadLoopFrame"):Show();
	else
		ShowGameTips(GetS(282), 3);
	end
end

--拉取地图回调
function RespHotRoomList(ret, flushPos)
	Log("RespHotRoomList, ret = " .. ret);
	getglobal("LoadLoopFrame"):Hide();
	t_HotOWList = {};
	t_RecommentOWList = {};
	--m_RoomFrame_CurSelectedMap = nil;
	--mRoomMapVarStruct.CurMapIndex = 0;


	if ret == 0 then
		local num = AccountManager:getNumHotRoom();

		for i=1, num do
			local desc = AccountManager:getHotRoomDesc(i-1);

			if desc.mark == 1 then 	--推荐
				table.insert(t_RecommentOWList, desc);
			else
				table.insert(t_HotOWList, desc);
			end
		end
	end

	--地图信息保存到:t_RecommentOWList[i].mapList.
	SaveHotAndRecommentMapList("Hot", t_HotOWList);
	SaveHotAndRecommentMapList("Recomment", t_RecommentOWList);
	SaveHotAndRecommentMapList("Select", {});

	--更新地图列表布局
	UpdateFilterRoomOw(flushPos);

	--拉取地图详情
	ReqHotandRecommentMapInfo();
end

--保存地图信息
function SaveHotAndRecommentMapList(ID, mapList)
	Log("SaveHotAndRecommentMapList:");

	for i = 1, #mRoomMapVarStruct do
		if mRoomMapVarStruct[i].ID == ID then
			Log("ID = " .. ID);
			mRoomMapVarStruct[i].mapList = {};
			mRoomMapVarStruct[i].mapList = mapList;
		end
	end
end

--更新地图布局
function UpdateFilterRoomOw(flushPos)
	Log("UpdateFilterRoomOw:");
	if flushPos == 0 then
		getglobal("MapMapBox"):resetOffsetPos();
	end

	for i = 1, #mRoomMapVarStruct do
		if mRoomMapVarStruct[i] then
			Log("i = " .. i);
			local groupUI = mRoomMapVarStruct[i].boxUI;
			local group = getglobal(groupUI);

			if #mRoomMapVarStruct[i].mapList > 0 then
				if not HasUIFrame(groupUI) then
					break;
				end

				group:Show();

				for j = 1, mRoomMapVarStruct[i].maxUINum do
					Log("j = " .. j);
					local mapItemUI = groupUI .. "Btn" .. j;

					if not HasUIFrame(mapItemUI) then
						break;
					end

					local mapItem = getglobal(mapItemUI);
					local FieryIcon  = getglobal(mapItemUI .. "FieryIcon");		--火热
					local checked = getglobal(mapItemUI .. "Checked");			--高亮

					if j <= #mRoomMapVarStruct[i].mapList then
						checked:Hide();
						mapItem:Show();
						UpdateSingleRoomOw(mapItem:GetName(), mRoomMapVarStruct[i].mapList[j]);

						--前五张显示火热图标
						FieryIcon:Hide();
						if j <= 5 then
							FieryIcon:Show();
						end

						if 1 == #mRoomMapVarStruct[i].mapList then
							--只有一个地图, 高亮显示
							checked:Show();
						end
					else
						mapItem:Hide();
					end
				end
			else
				group:Hide();
			end

			--调整组UI
			MapGroup_Layout(groupUI);
		end
	end

	--调整地图滑动框
	MapGroup_Box_Layout("MapMapBox");
end

--更新单个地图条目:名字和截图
function UpdateSingleRoomOw(owUI, t)
	local name 		= getglobal(owUI.."Name");
	local pic 		= getglobal(owUI.."Pic");

	if t.map then
		--查找地图
		Log("UpdateSingleRoomOw: SelectMap");
		name:SetText(t.map.name);
		GetMapThumbnail(t.map, pic:GetName());
	else
		--热门和推荐地图
		name:SetText(t.owname);
		--下载缩略图
		pic:SetTexture(mapservice.thumbnailDefaultTexture);
		if t.thumbnailurl~="" and t.thumbnailmd5~="" then
			local url_list = {t.thumbnailurl};
			local cache_file_path = RoomThumbnailDir..t.thumbnailmd5..".png_";
			DownloadThumbnail(url_list, cache_file_path, pic:GetName(), t.thumbnailmd5, 0.3);
		end
	end
end

--点击地图:
function RoomFrameMap_OnClick()
	Log("RoomFrameMap_OnClick:");
	local groupId = this:GetParentFrame():GetClientID();
	local index = this:GetClientID();
	local checked = getglobal(this:GetName() .. "Checked");		--高亮;
	local owid = nil;
	local map = nil;
	m_RoomFrame_CurSelectedMap = nil;

	--高亮
	for i = 1, #mRoomMapVarStruct do
		if mRoomMapVarStruct[i] then
			local groupUI = mRoomMapVarStruct[i].boxUI;

			if #mRoomMapVarStruct[i].mapList > 0 then
				if not HasUIFrame(groupUI) then
					break;
				end

				for j = 1, mRoomMapVarStruct[i].maxUINum do
					local mapItemUI = groupUI .. "Btn" .. j;

					if not HasUIFrame(mapItemUI) then
						break;
					end

					local checked = getglobal(mapItemUI .. "Checked");
					if j <= #mRoomMapVarStruct[i].mapList then
						checked:Hide();
					end
				end
			end
		end
	end
	checked:Show();

	for i = 1, #mRoomMapVarStruct do
		if i == groupId then
			if mRoomMapVarStruct[i] and #mRoomMapVarStruct[i].mapList > 0 and mRoomMapVarStruct[i].mapList[index] then
				if mRoomMapVarStruct[i].mapList[index].map then
					--查找地图
					Log("Select:");
					map = mRoomMapVarStruct[i].mapList[index].map;
					owid = map.owid;
				else
					--热门和推荐地图
					owid = tonumber(mRoomMapVarStruct[i].mapList[index].owid);
					map = mapservice.mapInfoCache[owid];
				end
			end
		end
	end

	--拉取地图
	if owid then
		Log("RoomFrameMap_OnClick: owid = " .. owid)
		CurChooseOwData = {owid=owid};
		mRoomMapVarStruct.CurMapIndex = index;

		--更新下载按钮状态, 这就是前面为什么要拉取地图详情的作用.
		m_RoomFrame_CurSelectedMap = map;

		--拉取对应地图owid的房间.
		ReqRoomByOwId(owid);
	end
end

--拉取收藏房间
function GetCollectRoom()
	Log("GetCollectRoom:");
	if AccountManager:getAccountData():getCollectUinNum() == 0 and AccountManager:getForeRoomUin() <= 0 then
		ShowGameTips(GetS(564), 3);
		return;
	end

	CancelAllDownloadingThumbnails();

	if not AccountManager:requestRoomListByCollect() then
		ShowGameTips(GetS(146), 3);
	else
		Log("OK:");
		CurRoomListType = "Collect";
		getglobal("LoadLoopFrame"):Show();
		CurChooseOwData = nil;
	end
end

--收藏房间
function RoomBtnCollect_OnClick(id)
	if id then
		id = id;
	else
		id = this:GetParentFrame():GetClientID();
	end

	--收藏按钮
	local collocBtnUI = "RoomRoomBoxBtn" .. id .. "Collect";

	if id > 0 then
		local collocBtn = getglobal(collocBtnUI);
		local collectIcon = getglobal(collocBtnUI.."Icon");
		local roomDesc = AccountManager:getIthRoom(id-1);
		local AccountData = AccountManager:getAccountData();

		if AccountData ~= nil and roomDesc ~= nil then
			if AccountData:isCollectUin(roomDesc.owneruin) then
				--已经收藏->取消收藏
				AccountData:delCollectUin(roomDesc.owneruin);

				collocBtn:Hide();
				collectIcon:SetGray(true);
				ShowGameTips(GetS(498), 3);
			else
				AccountData:addCollectUin(roomDesc.owneruin);
				statisticsGameEvent(604, '%d', roomDesc.gamelabel);

				collocBtn:Show();
				collectIcon:SetGray(false);
				ShowGameTips(GetS(499), 3);
			end
		end
	end
end

--进入房间按钮:
function RoomFrameEnterRoomBtn_OnClick()
	Log("RoomFrameEnterRoomBtn_OnClick:");
	CurChooseRoomIdx = this:GetParentFrame():GetClientID();

	if ClientMgr:getNetworkState() == 2 then
		--流量进房间提醒
		RoomUseDataTips(2);
	else
		JoinRoom();
	end
end

function JoinRoom()
	Log("JoinRoom:");
	if CurChooseRoomIdx ~= 0 then
		if not mIsLanRoom then
			if CheckUinLogin() == false then
				return;
			end
		end

		print(Room_Data.password_record);

		local roomDesc = AccountManager:getIthRoom(CurChooseRoomIdx-1);
		if roomDesc ~= nil and roomDesc.password and roomDesc.password ~= "" then
			Log("111:");
			--要密码
			if Room_Data.password_record[roomDesc.owneruin] then
				--已经进入过的房间, 不用再次输出密码, 密码保存在：Room_Data.password_record,中.
				Log("222:");
				LinkRoomStartGame(Room_Data.password_record[roomDesc.owneruin]);
			else
				--首次进入需要输入密码, 然后保存下来了.
				Log("333:");
				getglobal("LinkRoomPassWordFrame"):Show();
			end
		else
			--房间没有设置密码
			LinkRoomStartGame("");
		end
	end
end

--LLTODO: 房间使用数据流量提示   type 1开房间 2进房间
function RoomUseDataTips(type)
	MessageBox(7, GetS(21));
	if type == 1 then
		getglobal("MessageBoxFrame"):SetClientString( "开房间使用流量" );
	elseif type == 2 then
		getglobal("MessageBoxFrame"):SetClientString( "进房间使用流量" );
	end
end

function LinkRoomStartGame(password)
	Log("LinkRoomStartGame:");
	if CurChooseRoomIdx ~= 0 then
		Log("111:");
		local curVersion = ClientMgr:clientVersion();
		local roomDesc = AccountManager:getIthRoom(CurChooseRoomIdx-1);
		if roomDesc == nil then return end

		--为客机截图分享保存数据
		g_ScreenshotShareRoomDesc = roomDesc;
		
		ClientMgr:statisticsJoinRoom(mIsLanRoom, roomDesc.gamelabel);

		--保存密码
		Room_Data.cur_password = password;

		if AccountManager:requestConnectWorld(roomDesc.owneruin, password, roomDesc.regionIp, roomDesc.maxplayers) then
			getglobal("LoadLoopFrame"):Show()
			EnterRoomType = roomDesc.gametype;
			LoginRoomClientIp = roomDesc.regionIp;

			WWW_ma_multigame();
			--Log( "gamelabel=" .. roomDesc.gamelabel )
			ns_ma.ma_play_map_set_enter( { where="join_room1", fromowid=roomDesc.map_type, gamelabel=roomDesc.gamelabel } )
		else
			ShowGameTips(GetS(573), 3);
		end
		--客机记录地图fromowid
		DeveloperFromOwid = roomDesc.map_type;
	end
end

--一键快速进入房间按钮
function RoomFrameBottomFastEnterBtn_OnClick()
	Log("RoomFrameBottomFastEnterBtn_OnClick:");

	mIsOnekeyFastEnter = true;
	ReqRoomByOwId();
end

--显示、隐藏"快速进入"按钮
function RoomFrame_ShowFastEnterBtn()
	local fastenterBtn = getglobal("RoomFrameBottomFastEnterBtn");

	if mIsOpenMapFrame and 1 == mRoomFrameVar.CurLeftBtnIndex then
		--热门地图下的综合页面, 才显示
		fastenterBtn:Show();
	else
		fastenterBtn:Hide();
	end
end

--一键快速进入房间
function RoomFrame_OnekeyFastEnterRoom()
	Log("RoomFrame_OnekeyFastEnterRoom:");
	local fastenterBtn = getglobal("RoomFrameBottomFastEnterBtn");

	if fastenterBtn:IsShown() and mIsOnekeyFastEnter then
		Log("fastenterBtn Is Show, OK!");

		local num = AccountManager:getNumRoom();
		local descList = {};		--{{roomDesc, 1} , {roomDesc, 2} , ...}

		--获取房间信息
		for i = 1, num do
			local roomDesc = AccountManager:getIthRoom(i-1);
			if roomDesc then
				table.insert(descList, {desc = roomDesc, index = i});
			end
		end

		for i = 1, num do
			Log(" i = " .. i .. ", ping = " .. descList[i].desc.lastPing .. ", index = " .. descList[i].index);
		end

		--按ping值从小到大排序
		-- for i = 1, num - 1 do
		-- 	for j = i + 1, num do
		-- 		if descList[j].desc.lastPing < descList[i].desc.lastPing then
		-- 			local tempDesc = descList[i].desc;
		-- 			local tempIndex = descList[i].index;
		-- 			descList[i].desc = descList[j].desc;
		-- 			descList[i].index = descList[j].index;
		-- 			descList[j].desc = tempDesc;
		-- 			descList[j].index = tempIndex;
		-- 		end
		-- 	end
		-- end
		table.sort(descList,
			function(first, second)
				if first.desc.lastPing < second.desc.lastPing then
					return true;
				elseif first.desc.lastPing < second.desc.lastPing then
					return false;
				else
					return false;
				end
			end
		);

		for i = 1, num do
			Log(" i = " .. i .. ", ping = " .. descList[i].desc.lastPing .. ", index = " .. descList[i].index);
		end

		--找到ping值小, 且人数没满的房间
		for i = 1, num do
			if descList[i].desc.nplayers < descList[i].desc.maxplayers then
				--'CurChooseRoomIdx'是UI的索引, 即id, 'JoinRoom'根据这个值确定进入哪个房间.
				CurChooseRoomIdx = descList[i].index;
				Log("RoomFrame_OnekeyFastEnterRoom: i = " .. i .. ", CurChooseRoomIdx = " .. CurChooseRoomIdx .. ", ping = " .. descList[i].desc.lastPing);
				JoinRoom();
				break;
			end
		end
	end

	mIsOnekeyFastEnter = false;
end

---------------------------------------------LinkRoomPassWordFrame：密码输入框--------------------------------------------------
function LinkRoomPassWordCloseBtn_OnClick()
	getglobal("LinkRoomPassWordFrame"):Hide();
end

function LinkRoomPassWordFramePasswordEdit_OnEnterPressed()
	SetCurEditBox(nil);
	LinkRoomPassWordEnterBtn_OnClick();
end

function LinkRoomPassWordEnterBtn_OnClick()
	local password = getglobal("LinkRoomPassWordFramePasswordEdit"):GetText();
	LinkRoomStartGame(password);
	getglobal("LinkRoomPassWordFrame"):Hide();
end

function LinkRoomPassWord_OnShow()
	SetCurEditBox("LinkRoomPassWordFramePasswordEdit");
end

function LinkRoomPassWord_OnHide()
	getglobal("LinkRoomPassWordFramePasswordEdit"):Clear();
end

------------------------------------------------创建房间------------------------------------------------------------------------
local mCreateRoomVar = {
	--1. 模式选择
	Type = {
		CurIndex = 0,
		Infos = {
			{filterType = 2, bHide = false, nameID = 418, normalIcon = "ljdt_fl_icon04", checkIcon = "ljdt_fl_icon03"},		--冒险
			{filterType = 3, bHide = false, nameID = 419, normalIcon = "ljdt_fl_icon06", checkIcon = "ljdt_fl_icon05"},		--创造
			{filterType = 4, bHide = false , nameID = 420, normalIcon = "ljdt_fl_icon08", checkIcon = "ljdt_fl_icon07"},	--对战
			{filterType = 7, bHide = false, nameID = 423, normalIcon = "ljdt_fl_icon010", checkIcon = "ljdt_fl_icon09"},	--酷跑
			{filterType = 6, bHide = false, nameID = 422, normalIcon = "ljdt_fl_icon012", checkIcon = "ljdt_fl_icon011"},	--解密
			{filterType = 5, bHide = false, nameID = 421, normalIcon = "ljdt_fl_icon014", checkIcon = "ljdt_fl_icon013"},	--电路
			{filterType = 8, bHide = false, nameID = 3027, normalIcon = "ljdt_fl_icon016", checkIcon = "ljdt_fl_icon015"},	--其它
		},
	},

	--2. 地图存档
	Map = {
		mapBoxUI = "CreateRoomArchiveBox",
		CurChooseArchiveIdx = 0,		--当前选择的存档
	},

};

--创建房间
function RoomFrameBottomCreateRoom_OnClick()
	Log("RoomFrameBottomCreateRoom_OnClick:");
	local myArchiveNum = AccountManager:getMyWorldList():getNumWorld();

	if myArchiveNum <= 1 then
		if myArchiveNum == 1 then
			local worldInfo = AccountManager:getMyWorldList():getWorldDesc(0);
			if IsNewbieWorld(worldInfo.worldid) then
				getglobal("RoomFrameNoMapTips"):Show();
				return;
			end
		else
			--没有有存档, 不可以创建房间
			getglobal("RoomFrameNoMapTips"):Show();
			return;
		end
	end

	if ClientMgr:getApiId() == 303 and if_open_live_omlet() and if_enable_deep_link() then
		getglobal("CreatRoomSetFrameDeepLinkBtn"):Show();
	else
		getglobal("CreatRoomSetFrameDeepLinkBtn"):Hide();
	end

	--getglobal("RoomFrame"):Hide();
	--CreateRoomInit();
	getglobal(mCreateRoomVar.Map.mapBoxUI):resetOffsetPos();
	getglobal("CreateRoomFrame"):Show();
end

function CreateRoomFrameTopCloseBtn_OnClick()

	getglobal("CreateRoomFrame"):Hide();

	-- if not ClientCurGame:isInGame() then
	-- 	getglobal("RoomFrame"):Show();
	-- end
end

--快捷创建房间
function RoomFrameShortcutCreateBtn_OnClick()
	RoomFrameListCreateRoomBtn_OnClick();
end

function CreateRoomFrame_OnLoad()

end

function CreateRoomFrame_OnShow()
	CreateRoomInit();
end

function CreateRoomFrame_OnHide()
	CreateRoomIdle();
end

--[[
--默认的设置
function CreateRoomInit()
	local worldInfo = AccountManager:getMyWorldList():getWorldDesc(CurChooseArchiveIdx-1);

	--房名
	getglobal("CreateRoomFrameSetRoomNameEdit"):SetDefaultText(worldInfo.worldname);
	CreateRoomNum = 6;
	maxRoomNum = 6;
	--房间人数(手机版最多开6人房间)
	if ClientMgr:isPC() then
		local PasswordTitleName = getglobal("CreateRoomFrameSetPasswordTitle");
		local CreateRoomFrameSet = getglobal("CreateRoomFrameSet");
		PasswordTitleName:SetPoint("topleft", "CreateRoomFrameSetNumTitle", "topleft", 0, 99);
		CreateRoomFrameSet:SetSize(540, 650);
		CreateRoomFrameSet:SetPoint("topright", "CreateRoomFrameArchive", "topleft", -10, -30);
		maxRoomNum = 40;
		getglobal("CreateRoomFrameSetTestPCSpeedBtn"):Show();
	else
		getglobal("CreateRoomFrameSetTestPCSpeedBtn"):Hide();
	end
	if CurChooseArchiveIdx > 0 then
		if worldInfo.maxplayers > 0 then
			if ClientMgr:isPC() or worldInfo.maxplayers <= 6 then
				if maxRoomNum > worldInfo.maxplayers then
					maxRoomNum = worldInfo.maxplayers;
				end
			end
		end
	end

	if maxRoomNum >= 10 then
		maxRoomNum = math.floor(maxRoomNum/10) * 10;
	elseif  maxRoomNum > 6 and  maxRoomNum < 10 then
		maxRoomNum = 6;
 	end

	for i=1, 10 do
		local numTpye = getglobal("CreateRoomFrameSetNumType"..i);
		local check = getglobal("CreateRoomFrameSetNumType"..i.."Checked");
		local clientId = numTpye:GetClientID();
		numTpye:Show();
		if CreateRoomNum == clientId then
			check:Show();
		else
			check:Hide();
			if clientId > maxRoomNum then
				numTpye:Hide();
			end
		end
	end


	--密码
	getglobal("CreateRoomFrameSetPasswordEdit"):Clear();

	--随机描述语句 	--类型
	if CurChooseArchiveIdx > 0 then
		local text = ""
		CreateType = worldInfo.gameLabel;
		if CreateType == 0 then
			CreateType = GetLabel2Owtype(worldInfo.worldtype);
		end
		if worldInfo.worldtype == 0 then
			local randomNum = math.random(1, #(t_SurviveDescText));
			text = GetS(t_SurviveDescText[randomNum]);
		elseif worldInfo.worldtype == 1 or worldInfo.worldtype == 3 or worldInfo.worldtype == 4 then
			local randomNum = math.random(1, #(t_CreateDescText));
			text = GetS(t_CreateDescText[randomNum]);
		end
	--	getglobal("CreateRoomFrameSetDescRich"):SetText(text, 247, 214, 166);
		getglobal("CreateRoomFrameSetDescEdit"):SetText(text);
		RoomDescTex = text;
	else
	--	getglobal("CreateRoomFrameSetDescRich"):SetText("", 247, 214, 166);
		getglobal("CreateRoomFrameSetDescEdit"):Clear();
		RoomDescTex = "";
	end

	--房间权限
	CreateRoomLimit = 6;
	getglobal("CreateRoomFrameSetLimitType1Checked"):Show();
	getglobal("CreateRoomFrameSetLimitType2Checked"):Hide();
	getglobal("CreateRoomFrameSetLimitDesc"):SetText(GetS(415));
end
]]

--初始化
function CreateRoomInit()
	Log("CreateRoomInit:");
	--如果在游戏中键房间
	if ClientCurGame:isInGame() and not getglobal("CreateRoomFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end

	--0. 使滑动框无效
	CreateRoomSetDealMsg(false);

	--1. 模式选择按钮
	CreateRoomModeBtn_Layout();

	--2. 地图列表
	UpdateCreateRoomArchive();
	CreateRoomArchiveBtn_OnClick(mCreateRoomVar.Map.CurChooseArchiveIdx);
end

--结束
function CreateRoomIdle()
	Log("CreateRoomIdle");

	--游戏中
	ChooseRecommendMapId = 0;
	if ClientCurGame:isInGame() and not getglobal("CreateRoomFrame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end

	CreateRoomSetDealMsg(true);
	if IsOpeningRoom or getglobal("LoadLoopFrame"):IsShown() then

	else
		mCreateRoomVar.Map.CurChooseArchiveIdx = 0;
	end

end

--使滑动框有效/无效
function CreateRoomSetDealMsg(bFlag)
	Log("CreateRoomSetDealMsg:");

	local boxUIs = {"RoomRoomBox", "MapMapBox", "MapRoomBox"};

	for i = 1, #boxUIs do
		if HasUIFrame(boxUIs[i]) then
			getglobal(boxUIs[i]):setDealMsg(bFlag);
		end
	end
end

-----------------------------------------1. 模式选择-----------------------------------
function CreateRoomModeBtn_Layout()
	Log("CreateRoomModeBtn_Layout: Enter!");

	local frameUI = "CreatRoomTypeFrame";
	local topOffset = 15;
	local h = 60;
	local y = topOffset;

	for i = 1, #(mCreateRoomVar.Type.Infos) do
		local btnName = frameUI .. "Type" .. i;

		if not HasUIFrame(btnName) then
			break;
		end

		local btnObj = getglobal(btnName);
		btnObj:SetPoint("top", frameUI .. "Bkg", "top", 0, y);

		local nameObj = getglobal(btnName .. "Name");
		local nameText = GetS(mCreateRoomVar.Type.Infos[i].nameID);
		nameObj:SetText(nameText);

		if mCreateRoomVar.Type.Infos[i].bHide then
			--隐藏
			btnObj:Hide();
		else
			--显示
			btnObj:Show();
			y = y + h;
		end
	end

	--首次打开, 初始化按钮
	CreatRoomModeBtnTemplate_OnClick(0);
end

--模式选择按钮
function CreatRoomModeBtnTemplate_OnClick(id)
	Log("CreatRoomModeBtnTemplate_OnClick: Enter!");

	if id then
		id = id;
	else
		id = this:GetClientID();
	end

	if id == 0 then
		--初始化按钮布局, 谁也不选中

	elseif id == mCreateRoomVar.Type.CurIndex then
		--已经在这个页面.
		return;
	end

	--1. 切换按钮状态
	for i = 1, #(mCreateRoomVar.Type.Infos) do
		local btnName = "CreatRoomTypeFrameType" .. i;
		if not HasUIFrame(btnName) then
			break;
		end

		local name = getglobal(btnName .. "Name");
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");
		local icon = getglobal(btnName .. "Icon");

		if id == i then
			--选中
			--1. 记录当前索引
			mCreateRoomVar.Type.CurIndex = id;

			--2. 按钮状态
			normal:Hide();
			checked:Show();
			name:SetTextColor(254, 249, 209);

			--这里图标和房间页面用的相反
			icon:SetTexUV(mCreateRoomVar.Type.Infos[i].normalIcon);
			icon:SetBlendAlpha(1);
		else
			normal:Show();
			checked:Hide();
			name:SetTextColor(137, 93, 58);
			icon:SetTexUV(mCreateRoomVar.Type.Infos[i].checkIcon);
			icon:SetBlendAlpha(0.9);
		end
	end
end

--------------------------------------------------2. 地图选择--------------------------------------
function CreateRoom_MapLayout()
	Log("CreateRoom_MapLayout:");
	local boxUI = mCreateRoomVar.Map.mapBoxUI;
	local planeUI = boxUI .. "Plane";
	local topOffset = 0;
	local h = 110;
	local y = topOffset;

	--getglobal(boxUI):resetOffsetPos();

	for i=1, 60 do
		local archiveUI = boxUI .. "Archive" .. i;

		if not HasUIFrame(archiveUI) then
			break;
		end

		local archive = getglobal(archiveUI);

		if archive:IsShown() then
			Log("i = " .. i .. ", y = " .. y);
			archive:SetPoint("top", planeUI, "top", 0, y);
			y = y + h;
		end
	end

	--调整滑动框
	local plane = getglobal(planeUI);
	local planeWidth = plane:GetWidth();
	local boxHeight = getglobal(boxUI):GetHeight();
	if y < boxHeight then
		y = boxHeight;
	end
	plane:SetSize(planeWidth, y);
end

--加载地图存档
function UpdateCreateRoomArchive()
	local myArchiveNum = AccountManager:getMyWorldList():getNumWorld();
	local ArchiveIdx = 0;

	Log("UpdateCreateRoomArchive: myArchiveNum = " .. myArchiveNum);

	for i=1, 60 do
		local archiveUI = "CreateRoomArchiveBoxArchive" .. i;

		if not HasUIFrame(archiveUI) then
	 		break;
	 	end

	 	local archive = getglobal(archiveUI);

	 	if i <= myArchiveNum then
	 		local worldInfo = AccountManager:getMyWorldList():getWorldDesc(i-1);

			if FastOnlineWID > 0 and ClientCurGame:isInGame() then
				Log("1. FastCreate:");
				--1. 快速开房间
				if FastOnlineWID == worldInfo.worldid then
					ArchiveIdx = ArchiveIdx + 1;
					UpdateOneCreateRoomArchive(worldInfo, ArchiveIdx, i);
					archive:Show();
				else
					archive:Hide();
				end
			else
				--2. 常规开房间
				if IsNewbieWorld(worldInfo.worldid) or worldInfo.worldtype == 2 or worldInfo.worldtype == 9 then
					--过滤新手和极限地图
					archive:Hide();
				else
					Log("2. NormalCreate:");
					ArchiveIdx = ArchiveIdx + 1;
					UpdateOneCreateRoomArchive(worldInfo, ArchiveIdx, i);
					archive:Show();

					if 0 == mCreateRoomVar.Map.CurChooseArchiveIdx then
						--选择到第一个正常的存档.
						Log("ArchiveIdx = " .. i);
						mCreateRoomVar.Map.CurChooseArchiveIdx = i;
					end
				end
			end
		else
			archive:Hide();
		end
	end

	--刷新存档布局
	CreateRoom_MapLayout();
end

--更新单条存档信息
function UpdateOneCreateRoomArchive(worldInfo, ArchiveIdx, i)
	--local archive = getglobal("CreateRoomArchiveBoxArchive" .. ArchiveIdx);
	local archive = getglobal("CreateRoomArchiveBoxArchive" .. i);
	local name = getglobal(archive:GetName().."ArchiveName");
	local time = getglobal(archive:GetName().."ArchiveTime");
	local type = getglobal(archive:GetName().."ArchiveType");
	local pic = getglobal(archive:GetName().."Pic");

	archive:Show();
	--archive:SetClientID(i);
	name:SetText(worldInfo.worldname);

	local curTime = os.time();
	if curTime - worldInfo.logintime >= 86400 then
		time:SetText(GetS(511).."："..os.date("%x", worldInfo.logintime));
	else
		time:SetText(GetS(511).."："..os.date("%X", worldInfo.logintime));
	end

	SetGameModelIcon(type, worldInfo.worldtype);
	if worldInfo.worldtype == 0 then
		type:SetTexUV(822, 84, 76, 76);
	elseif worldInfo.worldtype == 1 or worldInfo.worldtype == 3 then
		type:SetTexUV(901, 84, 76, 76);
	end

	local huires = Snapshot:getSnapshotTexture(worldInfo.worldid);
	pic:SetTextureHuires(huires);
end

--存档列表滚动
function CreateRoomArchiveBox_OnMouseMove()

end

--点击存档条
function CreateRoomArchiveBtn_OnClick(id)
	if id then
		id = id;
	else
		id = this:GetClientID();
	end

	Log("CreateRoomArchiveBtn_OnClick: id = " .. id);
	if mCreateRoomVar.Map.CurChooseArchiveIdx == 0 then
		id = 1;
	end

	local archiveUI = "CreateRoomArchiveBoxArchive" .. id;

	CreateRoomChooseArchive(id, archiveUI);

	--刷新房间设置
	RoomSetInit();
end

function CreateRoomChooseArchive(index, btnName)
	Log("CreateRoomChooseArchive: index = " .. index .. ", btnName = " .. btnName);
	local worldInfo = AccountManager:getMyWorldList():getWorldDesc(index - 1);

	mCreateRoomVar.Map.CurChooseArchiveIdx = index;
	HideArchiveHightlightBox();
	local heightLight = getglobal(btnName .. "HightLight");
	heightLight:Show();
end

function HideArchiveHightlightBox()
	for i=1, ARCHIVE_MAX do
		local archiveUI = "CreateRoomArchiveBoxArchive"..i;

		if not HasUIFrame(archiveUI) then
			break;
		end

		local heightLight = getglobal(archiveUI .. "HightLight");
		heightLight:Hide();
	end
end

--快速创建房间
local ChooseRecommendMapId = 0;
function FastOpenOnLine(worldid, isRecommend)
	--根据当前地图反推存档条
	local index, btnName = GetCreateRoomUI2WorldId(worldid);

	if index then
		--切换到对应存档条
		--CreateRoomChooseArchive(index, btnName);
		mCreateRoomVar.Map.CurChooseArchiveIdx = index;

		if isRecommend then
			local worldInfo = AccountManager:getMyWorldList():getWorldDesc(index - 1);
			if worldInfo then
				ChooseRecommendMapId = worldInfo.worldid;
			end
		end
	end

	--打开创建房间窗口
	RoomFrameBottomCreateRoom_OnClick();

	--快速联机, 定位到选择的存档
	if index >= 5 then
		local offsetY = 0 - index * 110;
		Log("XXXXX, offsetY = " .. offsetY);
		getglobal(mCreateRoomVar.Map.mapBoxUI):setCurOffsetY(offsetY);
	end
end

--根据地图ID反推当前的存档条
function GetCreateRoomUI2WorldId(worldid)
	local myArchiveNum = AccountManager:getMyWorldList():getNumWorld();
	Log("GetCreateRoomUI2WorldId: myArchiveNum = " .. myArchiveNum);

	for i=1, ARCHIVE_MAX do
		if i <= myArchiveNum then
			local archiveUI = "CreateRoomArchiveBoxArchive"..i;

			if not HasUIFrame(archiveUI) then
				break;
			end

			local archive = getglobal(archiveUI);
			local index = archive:GetClientID();

			if index > 0 then
				local worldInfo = AccountManager:getMyWorldList():getWorldDesc(index - 1);
				Log("kekeke GetCreateRoomUI2WorldId:"..worldInfo.worldid.."  fromowid:"..worldInfo.fromowid);

				if (worldInfo and (tonumber(worldInfo.worldid) == tonumber(worldid) or worldInfo.fromowid == tonumber(worldid)) ) then
					Log("GetCreateRoomUI2WorldId: index = " .. index);
					return index, archive:GetName();
				end
			end
		end
	end

	return nil;
end

--无房间提示
function RoomFrameNoMapTipsCloseBtn_OnClick()
	getglobal("RoomFrameNoMapTips"):Hide();
end

function RoomFrameNoMapTipsCancelBtn_OnClick()
	getglobal("RoomFrameNoMapTips"):Hide();
end

function RoomFrameNoMapTipsOkBtn_OnClick()
	getglobal("RoomFrameNoMapTips"):Hide();
	getglobal("RoomFrame"):Hide();
	LobbyFrameCreateNewWorldBtn_OnClick();
end

------------------------------------------------房间设置----------------------------------------
local CreateRoomLimit = 6;  --6自由模式禁用危险品不允许互相攻击 7游客模式禁用危险品不允许互相攻击
local RoomDescTex = ""
--快来我的“生存”房间，不来捶你哦 27
local t_SurviveDescText = {106, 107, 108, 109, 110};
local t_CreateDescText = {111, 112, 113, 114, 115};

--初始化设置
function RoomSetInit()
	local worldInfo = AccountManager:getMyWorldList():getWorldDesc(mCreateRoomVar.Map.CurChooseArchiveIdx - 1);

	--1. 房名
	getglobal("CreatRoomSetFrameNameEdit"):SetDefaultText(worldInfo.worldname);

	--2. 人数
	RoomNumBtn_Layout(worldInfo);

	--3. 权限
	RoomLimitBtn_Layout();

	--4. 描述语句
	RoomSetDescInit(worldInfo);

	--5. 清空密码
	getglobal("CreatRoomSetFramePasswordEdit"):Clear();
end

--房间名--
function CreateRoomFrameSetRoomNameEdit_OnFocusLost()
	--[[
	if ReplaceFilterString(getglobal("CreateRoomFrameSetRoomNameEdit"):GetText()) then
		--提示房间名有敏感词
		getglobal("CreateRoomFrameSetRoomNameEdit"):Clear();
	end
	]]
end

function CreateRoomFrameSetRoomNameEdit_OnEnterPressed()
	UIFrameMgr:setCurEditBox(nil);
end

function CreateRoomFrameSetRoomNameEdit_OnTabPressed()
	SetCurEditBox("CreatRoomSetFramePasswordEdit");
end

--权限设置--
local mRoomLimitSetVar = {
		nCurIndex = 1,							--当前选中
		pointFrameUI = "CreatRoomSetFrameLimit",	--父窗口
		topOffset = 0,
		leftOffset = 70,
		w = 195,

		Btns = {
			{nameID = 413, descID = 9076, limit = 6},
			{nameID = 414, descID = 9077, limit = 7},
		},
};

function RoomLimitBtn_Layout()
	Log("RoomLimitBtn_Layout:");

	for i = 1, #(mRoomLimitSetVar.Btns) do
		local btnUI = mRoomLimitSetVar.pointFrameUI .. "Btn" .. i;

		if not HasUIFrame(btnUI) then
			break;
		end

		local btn = getglobal(btnUI);
		local name = getglobal(btnUI .. "Name");
		local desc = getglobal(btnUI .. "Desc");
		local x = mRoomLimitSetVar.leftOffset + (i - 1) * mRoomLimitSetVar.w;
		local y = mRoomLimitSetVar.topOffset;

		btn:SetPoint("topleft", mRoomLimitSetVar.pointFrameUI, "topleft", x, y);
		name:SetText("（" .. GetS(mRoomLimitSetVar.Btns[i].nameID) .. "）");
		desc:SetText("（" .. GetS(mRoomLimitSetVar.Btns[i].descID) .. "）");
	end

	RoomLimitBtnTempate_OnClick(1);
end

function RoomLimitBtnTempate_OnClick(id)
	Log("RoomLimitBtnTempate_OnClick:");
	if id then
		id = id;
	else
		id = this:GetClientID();
	end

	for i = 1, #(mRoomLimitSetVar.Btns) do
		local btnUI = mRoomLimitSetVar.pointFrameUI .. "Btn" .. i;

		if not HasUIFrame(btnUI) then
			break;
		end

		local btn = getglobal(btnUI);
		local checked = getglobal(btnUI .. "Checked");
		local name = getglobal(btnUI .. "Name");
		local desc = getglobal(btnUI .. "Desc");

		if id == i then
			checked:Show();
			name:SetTextColor(254, 249, 209);
			desc:SetTextColor(254, 249, 209);
			mRoomLimitSetVar.nCurIndex = i;
			CreateRoomLimit = mRoomLimitSetVar.Btns[i].limit;
		else
			checked:Hide();
			name:SetTextColor(137, 93, 58);
			desc:SetTextColor(137, 93, 58);
		end
	end
end

--房间人数设置--
local mRoomNumSetVar = {
		nCol = 6,								--列数
		nCurIndex = 1,							--当前选中
		pointFrameUI = "CreatRoomSetFrameNum",	--父窗口
		topOffset = 0,
		leftOffset = 70,
		w = 52,
		h = 36,

		Btns = {
			{text = "1", num = 1},
			{text = "2", num = 2},
			{text = "3", num = 3},
			{text = "4", num = 4},
			{text = "5", num = 5},
			{text = "6", num = 6},
			{text = "10", num = 10},
			{text = "20", num = 20},
			{text = "30", num = 30},
			{text = "40", num = 40},
		},
};

function RoomNumBtn_Layout(worldInfo)
	Log("RoomNumBtn_Layout:");

	for i = 1, #(mRoomNumSetVar.Btns) do
		local btnUI = mRoomNumSetVar.pointFrameUI .. "Btn" .. i;

		if not HasUIFrame(btnUI) then
			break;
		end

		local btn = getglobal(btnUI);
		local btnName = getglobal(btnUI .. "Name");
		local col = (i - 1) % mRoomNumSetVar.nCol;
		local row = math.floor((i - 1) / mRoomNumSetVar.nCol);
		local x = mRoomNumSetVar.leftOffset + (mRoomNumSetVar.w) * col;
		local y = mRoomNumSetVar.topOffset + (mRoomNumSetVar.h) * row;

		btn:SetPoint("topleft", mRoomNumSetVar.pointFrameUI, "topleft", x, y);
		btnName:SetText(mRoomNumSetVar.Btns[i].text);
	end

	RoomNumBtn_OnClick(6);
	RoomNumBtn_Init(worldInfo);
end

function RoomNumBtn_OnClick(id)
	Log("RoomNumBtn_OnClick:");

	if id then
		id = id;
	else
		id = this:GetClientID();
	end

	for i = 1, #(mRoomNumSetVar.Btns) do
		local btnUI = mRoomNumSetVar.pointFrameUI .. "Btn" .. i;

		if not HasUIFrame(btnUI) then
			break;
		end

		local btn = getglobal(btnUI);
		local checked = getglobal(btnUI .. "Checked");
		local btnName = getglobal(btnUI .. "Name");

		if id == i then
			checked:Show();
			btnName:SetTextColor(254, 249, 209);
			mRoomNumSetVar.nCurIndex = i;
		else
			checked:Hide();
			btnName:SetTextColor(137, 93, 58);
		end
	end
end

function RoomNumBtn_Init(worldInfo)
	Log("RoomNumBtn_Init:");
	--房间人数:
	--1. 手机版最多开6人房间)
	--2. 房间人数应该 <= 地图人数

	if worldInfo then
		--房间人数
		local maxPlayerNum = 6;

		if ClientMgr:isPC() then
			--1. pc版, 显示测速按钮, 房间最大人数40.
			maxPlayerNum = 40;
			getglobal("CreateRoomTestPCSpeedBtn"):Show();

			if mCreateRoomVar.Map.CurChooseArchiveIdx > 0 then
				if worldInfo.maxplayers > 0 and worldInfo.maxplayers <= 6 then
					if maxPlayerNum > worldInfo.maxplayers then
						--房间人数 < 小于地图人数
						maxPlayerNum = worldInfo.maxplayers;
					end
				end
			end
		else
			--2. 手机版
			getglobal("CreateRoomTestPCSpeedBtn"):Hide();
			maxPlayerNum = 40;
		end

		if maxPlayerNum >= 10 then
			maxPlayerNum = math.floor(maxPlayerNum / 10) * 10;
		elseif maxPlayerNum < 10 then
			maxPlayerNum = 6;
	 	end

		--哪些按钮需要隐藏.
		for i = 1, #(mRoomNumSetVar.Btns) do
			local btnUI = mRoomNumSetVar.pointFrameUI .. "Btn" .. i;

			if not HasUIFrame(btnUI) then
				break;
			end

			local btn = getglobal(btnUI);

			if mRoomNumSetVar.Btns[i].num <= maxPlayerNum then
				btn:Show();
			else
				btn:Hide();
			end
		end
	end
end

--PC测速--
local speed = 0;
local speedloadtime = 0;
function RespDownloadTestSpeedFile(obj, errcode)
	local timediff = ClientMgr:getCurTick() - speedloadtime;
	speed = 391852 / timediff;
	local maxplayers = math.ceil(speed * 10 / 1000.0 + 0.5);
	if maxplayers < 6 then
		maxplayers = 6;
	elseif maxplayers > 40 then
		maxplayers = 40;
	end
	local fpsMaxplayers = math.ceil((ClientMgr:getFps() * 40) / 950.0);
	if fpsMaxplayers < 6 then
		fpsMaxplayers = 6;
	end
	if fpsMaxplayers < maxplayers then
		maxplayers = fpsMaxplayers;
	end

	if maxplayers >= 10 then
		maxplayers = math.floor(maxplayers/10) * 10;
	elseif maxplayers > 6 and maxplayers < 10 then
		maxplayers = 6;
	end

	local s = DefMgr:getStringDef(6092)
	s = string.gsub(s, "@num", maxplayers);
	MessageBox(4, s);
	speedloadtime = 0;
	speed = 0;
end

function CreateRoomTestPCSpeedBtn_OnClick()
	if speedloadtime > 0 then
		MessageBox(4, GetS(6093));
	else
		MessageBox(4, GetS(6093));
		speedloadtime =  ClientMgr:getCurTick();
		gFunc_deleteStdioFile('testspeed');
		ns_http.func.downloadFile('http://mdownload.mini1.cn/testspeed/testspeedfile', 'testspeed', nil, RespDownloadTestSpeedFile, nil);
	end
end

--房间密码--
function CreateRoomFrameSetRoomPasswordEdit_OnEnterPressed()
	UIFrameMgr:setCurEditBox(nil);
end

function CreateRoomFrameSetRoomPasswordEdit_OnTabPressed()
	SetCurEditBox("CreatRoomSetFrameCommentEdit");
end

--房间介绍--
function RoomSetDescInit(worldInfo)
	Log("RoomSetDescInit: CurChooseArchiveIdx = " .. mCreateRoomVar.Map.CurChooseArchiveIdx);
	if worldInfo == nil then return end
	--随机描述语句 	--类型
	if mCreateRoomVar.Map.CurChooseArchiveIdx > 0 then
		local text = ""
		local gameLabel = worldInfo.gameLabel;

		if gameLabel == 0 then
			gameLabel = GetLabel2Owtype(worldInfo.worldtype);
		end

		if worldInfo.worldtype == 0 then
			local randomNum = math.random(1, #(t_SurviveDescText));
			text = GetS(t_SurviveDescText[randomNum]);
		elseif worldInfo.worldtype == 1 or worldInfo.worldtype == 3 or worldInfo.worldtype == 4 then
			local randomNum = math.random(1, #(t_CreateDescText));
			text = GetS(t_CreateDescText[randomNum]);
		end

		getglobal("CreatRoomSetFrameCommentEdit"):SetText(text);
		RoomDescTex = text;
	else
		getglobal("CreatRoomSetFrameCommentEdit"):Clear();
		RoomDescTex = "";
	end
end

function CreateRoomFrameSetDescEdit_OnFocusLost()

end

function CreateRoomFrameSetDescEdit_OnTabPressed()
	SetCurEditBox("CreatRoomSetFrameNameEdit");
end

------------------------------------------------开始游戏----------------------------------------
local IsOpeningRoom = false;
local IsUploadingRoomThumb = false;
local IsUploadingRoomMods = false;
local OpeningRoomModUrl = nil;
local OpeningRoomMatModUuid = nil;

local EnableDeepLink = false;

CreateRoomBackupTips = true;
function CreateRoomFrameSetStartGameBtn_OnClick()
	if IsOpeningRoom or getglobal("LoadLoopFrame"):IsShown() then
		--1. 正在转圈的时候不让重复点击开始按钮. 2. 正在创建房间时不让重复点击
	else
		if mCreateRoomVar.Map.CurChooseArchiveIdx > 0 then
			if ClientMgr:getNetworkState() == 2 then
				RoomUseDataTips(1);
			else
				if not CheckCreateRoomBackupTips() then
					Log("OpenRoom1");
					OpenRoom();
				end
			end
		end
	end
end

local FirstTimeOmletDeeplink = true;
function CreateRoomFrameSetDeepLinkBtn_OnClick()
	if ClientMgr:getApiId() == 303 then
		EnableDeepLink = true
	else
		EnableDeepLink = false
	end
	if ClientMgr then
		if FirstTimeOmletDeeplink then
			MessageBox(5, GetS(1120), OnFirstTimeOmletDeeplinkTips);
		end
		if FirstTimeOmletDeeplink ~= true and EnableDeepLink and ClientMgr.omletDeepLink then
			local uin = AccountManager:getUin();
			local password = getglobal("CreatRoomSetFramePasswordEdit"):GetText();
			ClientMgr:omletDeepLink(uin, password)
			EnableDeepLink = false
			CreateRoomFrameSetStartGameBtn_OnClick()
		end
	end
end

function OnFirstTimeOmletDeeplinkTips(btn)
	if btn == "left" then
		if EnableDeepLink and ClientMgr.omletDeepLink then
			FirstTimeOmletDeeplink = false
			local uin = AccountManager:getUin();
			local password = getglobal("CreatRoomSetFramePasswordEdit"):GetText();
			ClientMgr:omletDeepLink(uin, password)
			EnableDeepLink = false
		end
	end
end


--备份存档提示
function CheckCreateRoomBackupTips()
	if CreateRoomLimit == 6 and CreateRoomBackupTips then
		--CreateRoomBackupTips = false;
		MessageBox(5, GetS(4978), OnCreateRoomBackupTips);
		return true;
	end

	return false;
end

function OnCreateRoomBackupTips(btn)
	if btn == "left" then
		local worldInfo = AccountManager:getMyWorldList():getWorldDesc(mCreateRoomVar.Map.CurChooseArchiveIdx-1);
		OnlineWorldBackup(worldInfo.worldid);
	end

	OpenRoom();
end

--创建房间
function OpenRoom()
	Log("OpenRoom");

	if not mIsLanRoom then
		Log("OpenRoom CheckUinLogin");
		local havelogin = false;

		if _G.check_use_new_server() then
			if AccountManager:isLogin() then
				Log("OpenRoom isLogin");
				havelogin = true;
			else
				Log("OpenRoom try login...");
				if AccountManager:data_update() == 0 then
					Log("OpenRoom try login succeed");
					havelogin = true;

					AccountManager:tryRoomServerLoginHttp();
					ShowGameTips(GetS(3272), 3);
					return;
				else
					havelogin = false;
				end
			end

			if (AccountManager:getUin() or 0) < 1000 then
				havelogin = false;
			end
		else
			havelogin = (AccountManager:getUin() or 0)>=1000;
		end

		if not havelogin then
			ShowGameTips(GetS(3272), 3);
			return;
		end

		Log("OpenRoom CheckUinLogin B");
	end

	if ClientCurGame:isInGame() then
		EnterMainMenuInfo.OpenRoom = true;
		HideUI2GoMainMenu();
		ClientMgr:gotoGame("MainMenuStage");
		return;
	end

	if mCreateRoomVar.Map.CurChooseArchiveIdx <= 0 then
		return;
	end

	local worldInfo = AccountManager:getMyWorldList():getWorldDesc(mCreateRoomVar.Map.CurChooseArchiveIdx-1);

	--加载了插件的地图暂时不允许开房间
	--if ModMgr:isExistMod(worldInfo.worldid) then
	--	ShowGameTips(GetS(3810), 3);
	--	return;
	--end

	local verifyId = worldInfo.fromowid;
	if not verifyId or verifyId == 0 then
		verifyId = worldInfo.worldid;
	end

	local mapIsBreakLaw = BreakLawMapControl:VerifyMapID(verifyId);
	if not mapIsBreakLaw then
		ShowGameTips(GetS(3633), 3);
		return;
	end

	AccountManager:tryRoomServerLoginHttp();

	OpeningRoomMatModUuid = nil;

	local loadmodflags = LuaInterface:band(LMF_Default, LuaInterface:bnot(LMF_ParseComponents));
	ModMgr:loadWorldMods(worldInfo.worldid, loadmodflags);
	for i = 0, ModMgr:getMapModCount() - 1 do
		local moddesc = ModMgr:getMapModDescByIndex(i);
		if moddesc.modtype == 1 then
			OpeningRoomMatModUuid = moddesc.uuid;
		end
	end
	ModMgr:unLoadCurMods(worldInfo.worldid, false);

	ModMgr:clearDisableWorldMods();

	Log('OpeningRoomMatModUuid = '..tostring(OpeningRoomMatModUuid));

	if OpeningRoomMatModUuid then
		ReqGetMaterialModUnlocked(OpeningRoomMatModUuid, function(unlocked)
			if not unlocked then
				ShowGameTips(GetS(4782), 3);
				ModMgr:setDisableWorldMod(OpeningRoomMatModUuid, true);
				OpeningRoomMatModUuid = nil;
			end
			OpenRoomOnPermissionChecked();
		end)
	else
		OpenRoomOnPermissionChecked();
	end

end

function OpenRoomOnPermissionChecked()
	Log("OpenRoomOnPermissionChecked");

	if mCreateRoomVar.Map.CurChooseArchiveIdx > 0 then
		local worldInfo = AccountManager:getMyWorldList():getWorldDesc(mCreateRoomVar.Map.CurChooseArchiveIdx - 1);
		if worldInfo == nil then
		   return;
		end
		IsOpeningRoom = true;
		IsUploadingRoomThumb = true;
		IsUploadingRoomMods = true;
		getglobal("LoadLoopFrame"):Show();
		AccountManager:uploadRoomThumbnail(worldInfo.worldid);
		AccountManager:uploadRoomMods(worldInfo.worldid);

		--统计进入自己地图或下载地图
		Log("--------gamelabel----" .. worldInfo.gameLabel .. "  worldType:".. worldInfo.worldtype);
		if worldInfo.realowneruin > 1 and worldInfo.owneruin ~= worldInfo.realowneruin then --下载的地图
			statisticsGameEvent(8007,"%d",worldInfo.worldtype);
			statisticsGameEvent(8008,"%d",worldInfo.gameLabel);
		else                                                                           --自己创建的地图
			statisticsGameEvent(8006,"%d",worldInfo.worldtype);
		end
	end
end

function onRoomThumbnailUploaded()
	Log("onRoomThumbnailUploaded");
	IsUploadingRoomThumb = false;
	if IsUploadingRoomThumb==false and IsUploadingRoomMods==false then
		OnOpenRoomFinish();
	end
end

function onRoomModsUploaded(result, downloadurl)
	Log("onRoomModsUploaded: "..result.. ", '"..downloadurl.."'");
	IsUploadingRoomMods = false;

	OpeningRoomModUrl = downloadurl;

	if result == 0 then
		if IsUploadingRoomThumb==false and IsUploadingRoomMods==false then
			OnOpenRoomFinish();
		end
	end
end

--准备工作就绪, 正式创建房间
function OnOpenRoomFinish()
	Log("OnOpenRoomFinish()");
	if getglobal("LoadLoopFrame") then
		getglobal("LoadLoopFrame"):Hide();
	end

	if getglobal("CreateRoomFrame") and getglobal("CreatRoomSetFrameCommentEdit") and ClientMgr:isAppFront() then
		if IsOpeningRoom then
			IsOpeningRoom = false;
			if mCreateRoomVar.Map.CurChooseArchiveIdx <= 0 then return end
			local worldInfo = AccountManager:getMyWorldList():getWorldDesc(mCreateRoomVar.Map.CurChooseArchiveIdx - 1);
			if worldInfo == nil then
				return;
			end

			local curVersion = ClientMgr:clientVersion();

			--地图类型:
			local CreateType =  AccountManager:getMyWorldList():getWorldGameLabel(mCreateRoomVar.Map.CurChooseArchiveIdx - 1);
			-----local CreateType = worldInfo.gameLabel;
			if CreateType == 0 then
				CreateType = GetLabel2Owtype(worldInfo.worldtype);
			end
			if 0 ~= mCreateRoomVar.Type.CurIndex then
				CreateType = mCreateRoomVar.Type.Infos[mCreateRoomVar.Type.CurIndex].filterType;
			end

			--人数
			local CreateRoomNum = mRoomNumSetVar.Btns[mRoomNumSetVar.nCurIndex].num;

			--是否局域网
			local IsLanRoom = mIsLanRoom;

			--房间名
			local roomName = getglobal("CreatRoomSetFrameNameEdit"):GetText();
			if CheckFilterString(roomName) then return end
			if roomName == "" then
				roomName = getglobal("CreatRoomSetFrameNameEdit"):GetDefaultText();
			end

			--房间密码
			local password = getglobal("CreatRoomSetFramePasswordEdit"):GetText();

			local t_extra = {};
			t_extra.autoTag = GetS(t_RoomTypeInfo[CreateType].nameId);

			t_extra.version = ClientMgr:clientVersionToStr(curVersion);

			local vipinfo = AccountManager:getAccountData():getVipInfo();
			if vipinfo then
				t_extra.vipType = vipinfo.vipType;
				t_extra.vipLevel = vipinfo.vipLevel;
				t_extra.vipExp = vipinfo.vipExp;
			end

			--load mod info
			if OpeningRoomMatModUuid then
				t_extra.modUuids = {OpeningRoomMatModUuid};
			else
				t_extra.modUuids = {};
			end

			t_extra.modurl = OpeningRoomModUrl;
			t_extra.limit = CreateRoomLimit;
			t_extra.platform = ClientMgr:isPC() and 1 or 2;

			Log("t_extra = ");
			--var_dump(t_extra);
			local text = JSON:encode(t_extra);

			--房间介绍
			local roomdesctex = getglobal("CreatRoomSetFrameCommentEdit"):GetText();
			if CheckFilterString(roomdesctex) then return end
			if roomdesctex ~= nil and roomdesctex ~= "" then
				RoomDescTex = roomdesctex;
			end

			AccountManager:createRoom(worldInfo.worldtype, roomName, CreateRoomNum, password, RoomDescTex, text, CreateType, CreateRoomLimit, IsLanRoom);
			if not AccountManager:requestEnterWorld(worldInfo.worldid, true) then
				ShowGameTips(GetS(146), 3);
				return;
			end

			if worldInfo.worldtype == 5 then		--玩法运行模式,暂时没用
				EnterMainMenuInfo.ReopenRoomInfo = {};
				EnterMainMenuInfo.ReopenRoomInfo.WorldType = worldInfo.worldtype;
				EnterMainMenuInfo.ReopenRoomInfo.RoomName = roomName;
				EnterMainMenuInfo.ReopenRoomInfo.CreateRoomNum = CreateRoomNum;
				EnterMainMenuInfo.ReopenRoomInfo.Passworld = password;
				EnterMainMenuInfo.ReopenRoomInfo.RoomDescTex = RoomDescTex;
				EnterMainMenuInfo.ReopenRoomInfo.Text = text;
				EnterMainMenuInfo.ReopenRoomInfo.CreateType = CreateType;
				EnterMainMenuInfo.ReopenRoomInfo.CreateRoomLimit = CreateRoomLimit;
				EnterMainMenuInfo.ReopenRoomInfo.IsLanRoom = IsLanRoom;
				EnterMainMenuInfo.ReopenRoomInfo.WorldId = worldInfo.worldid;

				EnterSurviveGameInfo.PassWorld = password
			end

			WWW_ma_multigame();
			ns_ma.ma_play_map_set_enter( { where="create_room" } )

			SetAllDisableItemPermits(true);

			if worldInfo.worldtype == 0 then
				ClientMgr:statisticsGameEvent("EnterSurviveWNum");
			elseif worldInfo.worldtype == 1 or worldInfo.worldtype == 3 then
				ClientMgr:statisticsGameEvent("EnterCreateWNum");
			end
			ClientMgr:statisticsGameEvent("CreateRoomNum");
			local isPassword = true;
			if password == nil	or password== "" then
				isPassword = false;
			else
				isPassword = true;
			end
			ClientMgr:statisticsCreateRoom(IsLanRoom,CreateType,isPassword,CreateRoomLimit,SAID_CreateRoomEx);

			if ChooseRecommendMapId > 0 and ChooseRecommendMapId == worldInfo.worldid then
				statisticsGameEvent(SAID_CreateRecommendRoom, "%lld", ChooseRecommendMapId);
			end

			RoomInteractiveData.curRoomName = roomName;
			RoomInteractiveData.curRoomPW = password;
			RoomInteractiveData.cur_gameLabel = CreateType;

			getglobal("CreateRoomFrame"):Hide();
			getglobal("RoomFrame"):Hide();
			ShowLoadingFrame();
		end
	end
end

function OnOpenRoomFailed()
	Log("OnOpenRoomFailed()");
	if getglobal("LoadLoopFrame") then
		getglobal("LoadLoopFrame"):Hide();
	end

	IsOpeningRoom = false;
	IsUploadingRoomThumb = false;
	IsUploadingRoomMods = false;
	OpeningRoomMatModUuid = nil;
end

-----------------------------------------------------------------------其它补充--------------------------------------------
--工坊里面点击联机按钮
function SearchSelectRoomOWByUin(uin, _owid, _map)
	SearchSelectRoomOwUin = uin;

	if _owid then
		CurChooseOwData = {owid = _owid};

		t_SelectOwList = nil;
		t_SelectOwList = {};
		m_RoomFrame_CurSelectedMap = _map;
		table.insert(t_SelectOwList, {map = _map});
		SaveHotAndRecommentMapList("Select", t_SelectOwList);
		SaveHotAndRecommentMapList("Hot", {});
		SaveHotAndRecommentMapList("Recomment", {});
	end

	MultiplayerLobbyFrameRoom();
	--getglobal("RoomFrame"):Show();
end

-----------------------------------------------------------------------房间信息弹出框--------------------------------------
--点击房间条目:old:RoomBtn_OnClick()
function RoomFrameBtn_OnClick()
	Log("RoomFrameBtn_OnClick:");

	CurChooseRoomIdx = this:GetClientID();

	-- local check = getglobal(this:GetName() .."Check");
	-- local hightLight = getglobal(this:GetName() .."HightLight");
	-- HideRoomHightlightBox();
	-- check:Show();
	-- hightLight:Show();

	if not getglobal("RoomFrameInfo"):IsShown() then
		getglobal("RoomFrameInfo"):Show();
	else
		UpdateRoomFrameInfo();
	end

	-- if getglobal("RoomArchiveTypeFrame"):IsShown() then
	-- 	NeedShowArchiveTypeFrame = true;
	-- 	getglobal("RoomArchiveTypeFrame"):Hide();
	-- end
end

function RoomFrameInfoCloseBtn_OnClick()
	getglobal("RoomFrameInfo"):Hide();
end

function RoomFrameInfo_OnShow()
	UpdateRoomFrameInfo();
end

function RoomFrameInfo_OnHide()

end

function RoomFrameInfoStartGameBtn_OnClick()
	if CurChooseRoomIdx ~= 0 then
		if ClientMgr:getNetworkState() == 2 then
			RoomUseDataTips(2);
		else
			getglobal("RoomFrameInfo"):Hide();
			JoinRoom();
		end
	end
end

--收藏按钮:
function RoomFrameInfoIntroduceCollocBtn_OnClick()
	Log("RoomFrameInfoIntroduceCollocBtn_OnClick:");

	if CurChooseRoomIdx ~= 0 then
		RoomBtnCollect_OnClick(CurChooseRoomIdx);
		RoomFrameInfo_CollocBtnState(CurChooseRoomIdx);
	end
end

--收藏按钮状态设置
function RoomFrameInfo_CollocBtnState(id)
	Log("RoomFrameInfo_CollocBtnState:");
	if id > 0 then
		Log("id = " .. id);
		local roomDesc = AccountManager:getIthRoom(id-1);
		local AccountData = AccountManager:getAccountData();
		local btnUI = "RoomFrameInfoIntroduceCollocBtn";
		local btnName = getglobal(btnUI .. "Name");
		local icon = getglobal(btnUI .. "Icon");

		if AccountData ~= nil then
			if AccountData:isCollectUin(roomDesc.owneruin) then
				--已经收藏
				icon:SetTexUV("ljdt_aixin02");
			else
				icon:SetTexUV("ljdt_aixin01");
			end
		end
	end
end

function UpdateRoomFrameInfo()
	if CurChooseRoomIdx ~= 0 then
		local roomDesc = AccountManager:getIthRoom(CurChooseRoomIdx-1);
		if roomDesc == nil then return end

		local uin	= getglobal("RoomFrameInfoIntroduceUin");
		local icon 	= getglobal("RoomFrameInfoIntroduceIcon");
		local roleName	= getglobal("RoomFrameInfoIntroduceRoleName");
		local roleIcon  = getglobal("RoomFrameInfoIntroduceIcon")
		local tagIcon	= getglobal("RoomFrameInfoIntroduceTagIcon");
		local tag	= getglobal("RoomFrameInfoIntroduceTag");
		local desc 	= getglobal("RoomFrameInfoIntroduceDesc");
		local pic 	= getglobal("RoomFrameInfoIntroducePic");
		local uiVipIcon1 = getglobal("RoomFrameInfoIntroduceVipIcon1");
		local uiVipIcon2 = getglobal("RoomFrameInfoIntroduceVipIcon2");
		local quanxian = getglobal("RoomFrameInfoIntroducequanxian");

		uin:SetText( getShortUin(roomDesc.owneruin) );
		roleName:SetText(roomDesc.ownername);


		local gameLabel = roomDesc.gamelabel;
		if gameLabel == 0 then
			if roomDesc.gametype == GTSurviveGame or roomDesc.gametype == GTFreeSurviveGame then
				gameLabel = 2;
			elseif roomDesc.gametype == GTCreativeGame or roomDesc.gametype == GTExtremityGame then
				gameLabel = 3;
			end
		end
		SetRoomTag(tagIcon, tag, gameLabel);

		--头像
		local rolemodel = roomDesc.ownericon;
		roleIcon:SetTexture("ui/roleicons/"..rolemodel..".png");

		desc:SetText(roomDesc.desc, 247, 214, 166);

		pic:SetTexture(mapservice.thumbnailDefaultTexture);
		if roomDesc.thumbnail_url~="" and roomDesc.thumbnail_md5~="" then
			local url_list = {roomDesc.thumbnail_url};
			local cache_file_path = RoomThumbnailDir..roomDesc.thumbnail_md5..roomDesc.thumbnail_ext;
			DownloadThumbnail(url_list, cache_file_path, pic:GetName(), roomDesc.thumbnail_md5);
		end

		local t_extra = JSON:decode(roomDesc.extraData);

		quanxian:Show();
		getglobal("RoomFrameInfoIntroducequanxiantitle"):Show();

		if t_extra.limit ~= nil then
			quanxian:Show();
			getglobal("RoomFrameInfoIntroducequanxian"):Show();
			if t_extra.limit == 2 then
				quanxian:SetText(GetS(4998));
				quanxian:SetTextColor(0,255,127);

			elseif t_extra.limit == 3 then
				quanxian:SetText(GetS(4997));
				quanxian:SetTextColor(0,0,0);
			end
		end

		local vipinfo = nil;
		if t_extra and t_extra.vipType~=nil then
			vipinfo = {
				vipType = t_extra.vipType,
				vipLevel = t_extra.vipLevel,
				vipExp = t_extra.vipExp,
			};
		end

		local vipDispInfo = UpdateVipIcons(vipinfo, uiVipIcon1, uiVipIcon2);
		getglobal("RoomFrameInfoIntroduceRoleName"):SetPoint("left", "RoomFrameInfoIntroduceNameTitle", "left", 78+vipDispInfo.nextUiOffsetX, 0);

		--LLDO:新增
		--收藏按钮状态
		RoomFrameInfo_CollocBtnState(CurChooseRoomIdx);
	end
end

--查看地图, 从房间进入地图详情页
function RoomFrameInfoIntroduceGotoMapBtn_OnClick()
	Log("RoomFrameInfoIntroduceGotoMapBtn_OnClick:");

	getglobal("RoomFrameInfo"):Hide();

	statisticsGameEvent(701, "%s", "OnClick", "%lls", "RFIIGMB");

	if CurChooseRoomIdx ~= 0 then
		Log("CurChooseRoomIdx = " .. CurChooseRoomIdx);
		local roomDesc = AccountManager:getIthRoom(CurChooseRoomIdx-1);

		if roomDesc then
			Log("111:");
			local map_type = roomDesc.map_type;

			if map_type then
				--map_type就是owid, 拉取地图信息
				Log("map_type = " .. map_type);
				ShowMiniWorksMapDetailByMapID(map_type);
			end
		end
	end
end