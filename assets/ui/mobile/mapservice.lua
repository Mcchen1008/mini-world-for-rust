
mapservice = {
	--搜索
	searchingUin = -1,
	searchedMaps = {},

	searchResultsPulledHttp = false,

	--首页
	pullingMainPage = false,
	mainPageDataPulled = false,

	pullingMainSpecialMaps = false,
	mainSpecialMapsPulled = false,

	mainPictures = {},

	--LLDO:每周推荐
	mainWeeklyMaps = {},
	mainWeeklyMapRander = nil,
	mainWeeklyMapsTitle = {},

	--主页鉴赏家推荐
	mainExpertMaps = {},
	mainExpertMapRander = nil,
	mainExpertMapsTitle = {},

	--LLDO:置顶
	mainTopSet = {};

	mainLatestMaps = {},
	mainLatestMapRander = nil,
	mainLatestMapsTitle = {},

	mainHotMaps = {},
	mainHotMapRander = nil,
	mainHotMapsTitle = {},

	mainRecommendMaps = {},
	mainRecommendRander = nil,
	mainRecommendTitle = nil,

	pullingDailyMaps = false,
	mainDaily = {},

	--LLTODO:好友在玩
	mainFriendPlay = {},
	mainFriendPlayOwids = {},
	mainFriendPlayTitle = {},

	--鉴赏家区
	pullingExpertMaps = false,
	expertMaps = {},
	expertOrderNames = nil,

	--精选
	pullingChosenMaps = false,
	chosenMaps = {},
	chosenOrderNames = nil,

	--审核区
	pullingReviewMaps = false,
	reviewMaps = {},
	reviewOrderNames = nil,

	--玩家地图区
	pullingPlayerMaps = false,
	playerMaps = {},
	playerOrderNames = nil;

	--玩家地图 活动/比赛版块
	pullingActivityMaps = false,
	activityMaps = {},

	curActivityType = 0;
	curActivityId = nil;
	curActivityName = "";

	--我的收藏
	pullingCollectMaps = false,
	collectMapAllOwids = {},
	collectMapPullingIndex = 1,
	collectMapsAll = {},

	collectMaps = {},
	collectMapsCurLabel = nil,
	collectOrderNames = nil,
	addingCollectMap = nil,
	removingCollectMap = nil,

	--查找的收藏
	pullingSearchCollectMaps = false,
	searchCollectMaps = {},
	searchCollectMapAllOwids = {},
	searchCollectMapPullingIndex = 1,

	--专题列表
	topics = {},
	topicsPulled = false,

	curTopic = nil,
	curTopicMaps = {},

	--材质包
	materialmods = {},
	materialmodsPulled = false,

	unlockedModUuids = {},
	unlockedModsPulling = false,
	unlockedModsPulled = false,
	unlockedModsWaitingUuids = {},

	unlockingMaterialMods = false,

	--查找的评测地图列表
	pullingSearchExpertMaps = false,
	searchExpertMaps = {},
	searchExpertAllMaps = {},
	searchExpertAllOwInfo = {},
	curExpertLabelOwids = {},
	searchExpertMapPullingIndex = 1,

	--邀请评测地图列表
	pullingExpertTaskMaps = false,
	expertTaskMaps = {},
	expertTaskMapsAllOwids = {},

	--下载
	downloadingMapOwid = nil,
	downloadingMapFromOwid = nil,
	downloadingMapProgress = 0,

	downloadLimit = 99,  --今天还可以下载多少个地图
	downloadLimitPulling = false,
	downloadLimitPulled = false,

	--通用的批量下载地图缩略图接口
	curDownloadingThumbnail = nil,
	curDownloadingCountdown = nil,
	waitDownloadThumbnails = {},
	thumbnailDefaultTexture = "ui/snap_empty.png",
	thumbnailServers = {},  --e.g."http://map%d.mini1.cn/map/"
	downloadThumbnailRoot = "data/http/thumbs/", --下载后写入路径png

	--通用的批量下载地图缩略图接口
	curDownloadingThumbnail = nil,
	curDownloadingCountdown = nil,
	waitDownloadThumbnails = {},
	thumbnailDefaultTexture = "ui/snap_empty.png",
	thumbnailServers = {},  --e.g."http://map%d.mini1.cn/map/"
	downloadThumbnailRoot = "data/http/thumbs/", --下载后写入路径png

	--通用的批量获取地图信息接口
	mapInfoCache = {},
	--记录自己的地图信息，用于提取图片封禁信息
	selfMapInfoList = {},
	selfMapInfoListBindUin = 0,

	net_flow = {},    --流控
	
	wait_down = {};		--等待下载的
	
	getserver = function()
		return CSMgr:getHttpMapServer();
	end,

	--buginfo的上传地址
	getserver_buginfo = function()
		if  isAbroadEvn() then
			return "http://hwshequ.mini1.cn:8087/"
		else
			return "http://indevelop.mini1.cn:8087/"
		end
	end,

	--下载的地图列表 盒子那边用的
	mapFromWidList = {};
}

function MapServiceInit()

	Log("MapServiceInit");

	ReqMapConfig();

	--索引与服务器order相同: 1=random 2=download_count 3=week_download_count 4=score
	mapservice.chosenOrderNames = {
		GetS(3852),
		GetS(3845),
		GetS(3846),
		GetS(3847),
	};

	--random, 日下载, score
	mapservice.reviewOrderNames = {
		GetS(3852),
		GetS(4040),
		GetS(3847),
	};

	mapservice.playerOrderNames = {
		GetS(3852)
	};

	mapservice.collectOrderNames = {
		GetS(3852)
	};

	mapservice.expertOrderNames = {
		GetS(3852)
	};

	math.randomseed(os.time());

	mapservice.searchType = 1
end

function MapServiceOnSwitchAccount()
	mapservice.pullingChosenMaps = false;
	mapservice.pullingReviewMaps = false;
	mapservice.pullingPlayerMaps = false;
	mapservice.pullingCollectMaps = false;
	mapservice.pullingExpertMaps = false;
	mapservice.topicsPulled = false;

	mapservice.pullingSearchCollectMaps = false;
	mapservice.pullingSearchExpertMaps = false;
	mapservice.pullingExpertTaskMaps = false;

	mapservice.materialmods = {};
	mapservice.materialmodsPulled = false;

	mapservice.unlockedModUuids = {};
	mapservice.unlockedModsPulling = false;
	mapservice.unlockedModsPulled = false;
	mapservice.unlockedModsWaitingUuids = {};

	mapservice.unlockingMaterialMods = false;

	mapservice.downloadLimit = 99;
	mapservicedownloadLimitPulling = false;
	mapservice.downloadLimitPulled = false;
end

function SetMapServers(urls)
	if #(mapservice.thumbnailServers)==0 then
		mapservice.thumbnailServers = urls;
	end

	if CSOWorld:getDownloadServerNum()==0 then
		for i = 1, #urls do
			Log("addDownloadServer '"..urls[i].."'");
			CSOWorld:addDownloadServer(urls[i]);
		end
	end
end

function CheckUinLogin(disableTips)
	local havelogin = false;

	if _G.check_use_new_server() then
		if AccountManager:isLogin() then
			havelogin = true;
		else
			if AccountManager:data_update()==0 then
				havelogin = true;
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
	
	if havelogin then
		return true;
	else
		if not disableTips then
			ShowGameTips(GetS(3272), 3);
		end
		return false;
	end
end

function CheckUin()
	local havelogin = false;

	Log("CheckUin()");

	if _G.check_use_new_server() then
		if AccountManager:isLogin() then
			havelogin = true;
		else
			if AccountManager:data_update()==0 then
				havelogin = true;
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

	if havelogin then
		return true;
	else
		ShowGameTips(GetS(3272), 3);
		return false;
	end
	--if (AccountManager:getUin() or 0)>=1000 then
	--	return true;
	--else
	--	ShowGameTips(GetS(3272), 3);
	--	return false;
	--end
end

--服务器列表
function ReqMapConfig()
	Log("ReqMapConfig");

	local url = mapservice.getserver().."/miniw/map/?act=get_map_config";
	url = UrlAddAuth(url);
	Log("  url = "..url);

	ns_http.func.rpc(url, RespMapConfig, nil, nil, true);
end

function RespMapConfig(ret)
	Log("RespMapConfig");

	var_dump(ret);

	if CheckHttpRpcRet(ret, true)==false then
		return;
	end
	
	if ret.urls then
		SetMapServers(ret.urls);
	end
end

--上传地图
function UploadMap(owid, open, archiveType, worldName, text, activity, canrecord)

	if not CheckUin() then
		return;
	end

	return AccountManager:requestOpenOWorld(owid, open, archiveType, worldName, text, activity, canrecord);
end


--预计上传地图，请求上传地址
function getUploadPreUrl( fn_wid, open)
	if  fn_wid and #fn_wid > 7 then
		local url_ =  mapservice.getserver() .. "/miniw/map/?act=upload_pre&v=3&fn=".. fn_wid .. addUploadNodeInfo();
		local owid = string.sub(fn_wid, 2, #fn_wid)
		if type(open) == 'number' and (open == 1 or open == 2) then
			url_ = url_.."&open="..open
		end

		local long_url_ = url_addParams(url_)
		long_url_ = UrlAddAuth(long_url_);
		long_url_ = ns_http_sec.encodeS7Url( long_url_ );    --encode
		return long_url_
	else
		return ""
	end	
end


--设置上传结果 upload_ret
function getUploadRetUrl( params_ )
	if  params_ and #params_ > 32 then
		local url_ =  mapservice.getserver() .. "/miniw/map/?act=upload_ret&v=3&".. params_ .. addUploadAchieveInfo();
		local long_url_ = url_addParams(url_);
		long_url_ = UrlAddAuth(long_url_) .. "&" .. http_getRealNameMobileSum()
		--Log( "call lua getUploadRetUrl url2=" .. long_url_ )

		long_url_ = ns_http_sec.encodeS7Url( long_url_ );    --encode
		return long_url_
	end	
	return ""
end




--设置下载结果--------------------------------------
g_download_ret_where = {}
function setDownloadWhere( from_wid_, where_ )
	if  from_wid_ and where_ then
		local ret_, fromowid_ = check_wid2( from_wid_ )
		if  ret_ then		
			g_download_ret_where[ fromowid_ ] = where_
		end
	end
end

function getDownloadRetUrl( from_wid_ )
	if  from_wid_ and #from_wid_ > 7 then
		--assert(g_download_ret_where[from_wid_]);    --打开这里查找遗漏点

		local url_ =  mapservice.getserver() .. "/miniw/map/?act=download_ret&v=2&fn=".. from_wid_;
		if  g_download_ret_where[ from_wid_ ] then
			url_ = url_ .. "&where=" .. g_download_ret_where[ from_wid_ ]
		end

		local long_url_ = url_addParams(url_);
		long_url_ = UrlAddAuth(long_url_);
		long_url_ = ns_http_sec.encodeS7Url( long_url_ );    --encode
		ClientMgr:setGameVar("download_map_url_ret" , long_url_);

		g_download_ret_where[ from_wid_ ] = nil
	end
end



function PauseUploadMap(owid)
	AccountManager:requestPauseOpenWorld(owid);
end

function ContinueUploadMap(owid)

	if not CheckUin() then
		return;
	end

	AccountManager:requestContinueOpenWorld(owid);
end



--下载地图失败， 打印报错
function lua_respDownload( error_code,  progress, url_, owid_ )
	Log( "call lua_respDownload code=" .. error_code )	
	local txt_ =  "";
	if     'error_md5'           == error_code then
		txt_ = GetS(9090)          -- 下载失败:地图校验出错
	elseif 'error_unzip'         == error_code then
		txt_ = GetS(9091)		   -- 下载失败:地图解压出错
	elseif 'error_update'        == error_code then
		txt_ = GetS(9092)          -- 下载失败:地图检测出错
	elseif 'error_httpcode'      == error_code then
		txt_ = GetS(9093)		   -- 下载失败:地图文件不存在
	elseif 'error_file_no_found' == error_code then
		txt_ = GetS(9094)          -- 下载失败:地图文件未能找到
	else   
		-- error_unknow
		txt_ = GetS(3851)          -- 地图下载失败
	end	

	MessageBox(4, txt_ );

	--上报错误
	if  progress and url_ and owid_ then
		lua_http_error_report( "download", progress, url_, owid_ )
	end
	
end


--下载地图
function DownloadMap(map, options)

	if not CheckUin() then
		return;
	end
	
	if map then
		--LLTODO:上报玩家喜好(下载)
		add_map_prefs( map.label, 1 );

		options = options or {};

		Log("DownloadMap: owid="..map.owid..", download_count="..map.download_count..", from_tdr="..tostring(map.from_tdr));
		var_dump(options);

		if map.client_ver>0 and ClientMgr:getVersionParamInt("DownMapCheckCltVer", 1) == 1 then
			if math.floor(map.client_ver / 256.0) > math.floor(ClientMgr:clientVersion() / 256.0) then
				ShowGameTips(GetS(4028));
				return;
			end
		end

		local btnstate = GetMapDownloadBtnState(map);
		Log("  btnstate.buttontype = "..tostring(btnstate.buttontype));
		if btnstate.buttontype == DOWNBTN_DOWNLOAD then  --下载
			if map.worldtype ~= 9 and AccountManager:getMyWorldList():getDownWorldNum() >= DownMapMaxNum() then
				ShowGameTips(GetS(28), 3);
				return false;
			end
			
			if map.worldtype == 9 and AccountManager:getMyWorldList():getDownRecordNum() >= DownRecordMapMaxNum() then
				ShowGameTips(GetS(7571), 3);
				return false;
			end

			if  getglobal("MiniWorksFrame"):IsShown() and mapservice.net_flow.wait and mapservice.net_flow.wait > 0 then
			
				if   ClientMgr:getApiId() == 999 then
					--999渠道不受速度限制
					mapservice.net_flow.wait = 2;
				end
				
				if t_ad_data.canShow(12) then
					OnReqWatchADDownMap();
				end
				SetWaitDownMapFrame(map, options, mapservice.net_flow.wait);
				return false;
			else
				ReqDownloadNewMap(map, options);
			end
			
		elseif btnstate.buttontype == DOWNBTN_CONTINUE_DOWNLOAD then  --继续下载
			CSOWorld:ContinueDownloadMap(map);
		end

		return true;
	else
		return false;
	end
end

function ReqDownloadNewMap(map, options)
	Log("ReqDownloadNewMap: "..map.owid);

	if mapservice.downloadLimitPulling then
		return;
	end

	local data = {map=map, options=options};

	if options.isqqmap or CSOWorld:isGmCommandsEnabled() then  --qq大厅同步地图、GM账号 都没有限制
		DoDownloadNewMap(data);
	end

	if mapservice.downloadLimitPulled then
		Log("mapservice.downloadLimit = "..mapservice.downloadLimit);
		if mapservice.downloadLimit >= 1 then
			mapservice.downloadLimit = mapservice.downloadLimit - 1;
			DoDownloadNewMap(data);
		else
			ShowGameTips(GetS(4522), 3);
		end

	else
		mapservice.downloadLimitPulling = true;

		local url = mapservice.getserver().."/miniw/map/?act=download_map_limit";
		url = UrlAddAuth(url);
		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc_string(url, RespDownloadNewMap, data, nil, true);
	end
end

function RespDownloadNewMap(ret, data)
	Log("RespDownloadNewMap '"..tostring(ret).."'");

	mapservice.downloadLimitPulling = false;
	getglobal("LoadLoopFrame"):Hide();

	mapservice.downloadLimitPulled = true;

	if string.find(ret, 'ok') then
		local num = tonumber(string.match(ret, "ok:(%d+)"));
		mapservice.downloadLimit = num or 0;
		mapservice.downloadLimit = mapservice.downloadLimit - 1;
		DoDownloadNewMap(data);
	else
		mapservice.downloadLimit = 0;
		ShowGameTips(GetS(4522), 3);
	end
end

function DoDownloadNewMap(data)

	local map = data.map;
	local options = data.options;

	ClientMgr:statisticsGameEvent("LoadWorld");
	if not map.from_tdr then
		ClientMgr:statisticsGameEvent("httpDownload_Start");
	end
	
	local isauthor = (map.author_uin == AccountManager:getUin());  --自己是原作者
	if map.from_tdr then
		if isauthor then
			AccountManager:requestDownWorld(map.owid, 4);  --自己是原作者
		else
			AccountManager:requestDownWorld(map.owid, 2);  --下载别人的地图
		end
	else
		local isqqmap = options.isqqmap or false;
		CSOWorld:DownloadMap(map, false, isqqmap);
	end

	if options.statisticsDownload then
		local fromUiLabel = options.fromUiLabel or -1;
		local fromUiPart = options.fromUiPart or "";
		ClientMgr:statisticsMiniworksDownMap(map.owid, map.author_uin, fromUiLabel, fromUiPart);
	end
end

function StopDownloadMap(map)
	if map then
		CSOWorld:PauseDownloadMap(map);
	end
end

function EnterDownloadedMap(map)
	if ClientCurGame:isInGame() then	--已经在存档内了
 		ShowGameTips(GetS(1204), 3);
 		return false;
 	end

	local worldtype = -1;
	local worldid = -1;
	local fromowid = -1;
	local gameLabel = -1;
	for i = 0, AccountManager:getMyWorldList():getNumWorld() - 1 do
		local wdesc = AccountManager:getMyWorldList():getWorldDesc(i);
		if wdesc == nil then return end
		local from_http = wdesc.ownerIconFrame;
		local from_tdr = (from_http == 0);
		if (wdesc.worldid == map.owid or wdesc.fromowid == map.owid) and from_tdr == map.from_tdr then
			worldid = wdesc.worldid;
			worldtype = wdesc.worldtype;
			fromowid = wdesc.fromowid;
			gameLabel = wdesc.gameLabel;
		end
	end

	if worldid > 0 then
		RequestEnterWorld(worldid, false, function(succeed)
			if succeed then
				getglobal("LobbyFrame"):Hide();	
				ShowLoadingFrame();
				statisticsGameEvent(8007,"%d",worldtype);
				statisticsGameEvent(8008,"%d",gameLabel);
			end
		end);
		
		ns_ma.ma_play_map_set_enter( { where="downloadUI" } )
		return true;
	else
		return false;
	end
end

--return table {buttontype=DOWNBTN_PAUSE_DOWNLOAD, progress=23}
function GetMapDownloadBtnState(map)
	local buttontype, progress = CSOWorld:getDownWorldBtnState(map, 0, 0);
	return {buttontype=buttontype, progress=progress};
end

--地图缩略图
function GetMapThumbnail(map, ui_obj_name)

	Log("GetMapThumbnail() owid="..map.owid.." thumb_md5="..tostring(map.download_thumb_md5).." node="..tostring(map.download_node).." dir="..tostring(map.download_dir).." ui_obj_name="..tostring(ui_obj_name));

	if map.download_dir==nil or map.download_node==nil or map.download_thumb_md5==nil or map.download_thumb_md5=="" then
		Log("thumbnail owid="..map.owid.." invalid params");
		getglobal(ui_obj_name):SetTexture(mapservice.thumbnailDefaultTexture);
		return;
	end

	local url_list = {};
	for i = 1, #(mapservice.thumbnailServers) do
		local server_url = mapservice.thumbnailServers[i];
		--e.g. http://map1.mini1.cn/map/1/20170302/1a5c4a60daeae1684e7ac7e8414ece53.png
		local url = ServerUrlReplaceNode(server_url, map.download_node)..tostring(map.download_node).."/"..map.download_dir.."/"..map.download_thumb_md5..".png";
		table.insert(url_list, url);
	end

	local cache_file_path = mapservice.downloadThumbnailRoot..map.download_thumb_md5..".png_";
	local check_md5 = map.download_thumb_md5;

	getglobal(ui_obj_name):SetTexture(mapservice.thumbnailDefaultTexture);
	DownloadThumbnail(url_list, cache_file_path, ui_obj_name, check_md5);
end

------------------------------------------------------------------------------------------------

--首页
function ReqMainPageData()

	if not CheckUin() then
		return;
	end

	if mapservice.pullingMainSpecialMaps==false and mapservice.mainSpecialMapsPulled==false then
		ReqMainSpecialMapsList();
	end
	if mapservice.pullingMainPage==false and mapservice.mainPageDataPulled==false then

		mapservice.mainPictures = {};
		mapservice.mainRecommendMaps = {};
		mapservice.mainDailyMaps = {};

		mapservice.pullingMainPage = true;
		getglobal("LoadLoopFrame"):Show();
		WWW_file_map_homepage();
	end
end

function RespMainPageData(ret)
	Log("RespMainPageData:");
	getglobal("LoadLoopFrame"):Hide();
	mapservice.pullingMainPage = false;
	mapservice.mainPageDataPulled = true;

	var_dump(ret);
	
	if  ret and ret.pic_list and ret.recomment then
		--数据正确
	else
		Log("can not get main page data")
		return
	end

	--轮播图片
	mapservice.mainPictures = {};
	local srcpic = ret.pic_list or {};
	for i = 1, #srcpic do
		local picture_data =
		{
			url = srcpic[i].pic,
			staytime = srcpic[i].staytime or 10,
			jump_type = srcpic[i].tp or nil,  --tp 1=存档 2=专题
			jump_id = srcpic[i].id or nil,
		};
		table.insert(mapservice.mainPictures, picture_data);
	end

	--编辑推荐
	mapservice.mainRecommendTitle = ret.recomment.title or "";
	mapservice.mainRecommendRander = OwidRander(ret.recomment.map_list or {});

	--每日精选
	mapservice.mainDaily = {};
	local srclist = ret.day_select or {};
	for i = 1, #srclist do
		local daily = 
		{
			title = srclist[i].title,
			owids = srclist[i].map_list,
			maps = {},
		};
		table.insert(mapservice.mainDaily, daily);
	end

	--LLDO:置顶
	mapservice.mainTopSet = {};
	mapservice.mainTopSet = ret.top_set;

	--notify to UI
	MiniWorksFrameMain_OnPicturesPulled();

	ReqMainRecommendMaps();

	ReqMainDaily(1);
end

--编辑推荐
function ReqMainRecommendMaps()	
	Log("ReqMainRecommendMaps");

	mapservice.mainRecommendMaps = {};

	--LLTODO:4张改为6张
	local owids = mapservice.mainRecommendRander:get_next(6);
	ReqMapInfo(owids, RespMainRecommendMaps);
end

function RespMainRecommendMaps(maps, userdata)
	Log("RespMainRecommendMaps");

	mapservice.mainRecommendMaps = maps;

	MiniWorksFrameMain_OnRecommendsUpdated();
end

--最新精选和当前最热
function ReqMainSpecialMapsList()
	Log("ReqMainSpecialMapsList");
	
	mapservice.mainLatestMaps = {};
	mapservice.mainHotMaps = {};
	mapservice.mainWeeklyMaps = {};	--LLDO:weekly, 每周推荐.
	mapservice.mainExpertMaps = {};

	local url = mapservice.getserver().."miniw/map/?act=get_fp_recomment_list";
	url = UrlAddAuth(url);
	Log("  url = "..url);

	mapservice.pullingMainSpecialMaps = true;
	getglobal("LoadLoopFrame"):Show();
	ns_http.func.rpc(url, RespMainSpecialMapsList, nil, nil, true);
end

function RespMainSpecialMapsList(ret)
	getglobal("LoadLoopFrame"):Hide();

	mapservice.pullingMainSpecialMaps = false;
	mapservice.mainSpecialMapsPulled = true;

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespMainSpecialMapsList");

	if ret.urls then
		SetMapServers(ret.urls);
	end

	--LLTODO:精彩推荐（不再使用）
	--local part1 = ret[1] or {};
	local part1 = {};
	if part1 then
		local owids = {};
		for i = 1, #part1 do
			local owid = tonumber(part1[i].wid);
			if owid then
				table.insert(owids, owid);
			end
		end
		mapservice.mainLatestMaps = {};
		mapservice.mainLatestMapRander = OwidRander(owids);

		--var_dump(part1);
		local title_ = part1.title or "";
		if  part1[ 'title_' .. get_game_lang() ] then
			title_ = part1[ 'title_' .. get_game_lang() ]
		end
		mapservice.mainLatestMapsTitle = title_;
	end


	--LLTODO:当前热门 s2-c3
	local part2 = ret[2] or {};
	if part2 then
		local owids = {};
		for i = 1, #part2 do
			local owid = tonumber(part2[i].wid);
			if owid then
				table.insert(owids, owid);
			end
		end
		mapservice.mainHotMaps = {};
		mapservice.mainHotMapRander = OwidRander(owids);

		local title_ = part2.title or "";
		--var_dump(part2);
		if  part2[ 'title_' .. get_game_lang() ] then
			title_ = part2[ 'title_' .. get_game_lang() ]
		end
		mapservice.mainHotMapsTitle = title_;
	end

	--LLTODO:好友在玩(新加)mainFriendPlay.(暂时去掉) 最新精选 s3-c4
	--[[
	local part3 = ret[3] or {};
	if part3 then
		local owids = {};
		for i = 1, #part3 do
			local owid = tonumber(part3[i].wid);
			if owid then
				table.insert(owids, owid);
			end
		end
		mapservice.mainFriendPlay = {};
		mapservice.mainFriendPlayOwids = owids;	--地图ID列表

		local title_ = part3.title or "";
		if  get_game_lang() == 1    and part3.title_1 then
			title_ = part3.title_1;
		elseif get_game_lang() == 2 and part3.title_2 then
			title_ = part3.title_2;
		else
			
		end
		mapservice.mainFriendPlayTitle = title_;
	end
	--]]

	--LLDO:每周推荐,weekly.(暂时拿laterMaps测试,即ret[1])
	local part3 = ret[3] or {};
	if part3 then
		local owids = {};
		for i = 1, #part3 do
			local owid = tonumber(part3[i].wid);
			if owid then
				table.insert(owids, owid);
			end
		end
		mapservice.mainWeeklyMaps = {};
		mapservice.mainWeeklyMapRander = OwidRander(owids);

		--var_dump(part3);
		local title_ = part3.title or "";
		if  part3[ 'title_' .. get_game_lang() ] then
			title_ = part3[ 'title_' .. get_game_lang() ]
		end
		mapservice.mainWeeklyMapsTitle = title_;
		--mapservice.mainWeeklyMapsTitle = "每周推荐"; --测试
	end

	--鉴赏家推荐 s4-c2
	local part4 = ret[4] or {};
	if part4 then
		local owids = {};
		for i = 1, #part4 do
			local owid = tonumber(part4[i].wid);
			if owid then
				table.insert(owids, owid);
			end
		end
		mapservice.mainExpertMaps = {};
		mapservice.mainExpertMapRander = OwidRander(owids);

		local title_ = part4.title or "";
		if  part4[ 'title_' .. get_game_lang() ] then
			title_ = part4[ 'title_' .. get_game_lang() ]
		end
		mapservice.mainExpertMapsTitle = title_;
	end

	--LLTODO:拉取地图信息()
	--ReqMainLatestMaps();    --最新精选   s1未使用
	--ReqMainHotMaps();       --当前热门   s2 c3
	--ReqMainWeeklyMaps();	  --最新精选   s3 c1 
	--ReqMainExpertMaps();    --鉴赏家     s4 c2

	ReqMainWeeklyMaps();	--最新精选 c1 s3
	ReqMainExpertMaps();    --鉴赏家   c2 s4
	ReqMainHotMaps();       --当前热门 c3 s2
	
	--精选玩法 c4 config homepage_config
	--RespMainPageData 
		-- ReqMainRecommendMaps 
			-- mainRecommendRander   
	
end

function ReqMainLatestMaps()	
	Log("ReqMainLatestMaps");

	--LLTODO:4张改为6张
	local owids = mapservice.mainLatestMapRander:get_next(6);
	ReqMapInfo(owids, RespMainLatestMaps);
end

function RespMainLatestMaps(maps, userdata)
	Log("RespMainLatestMaps");

	mapservice.mainLatestMaps = maps;

	MiniWorksFrameMain_OnLatestMapsPulled();
end

function ReqMainHotMaps()
	Log("ReqMainHotMaps");

	--LLTODO:4张改为6张
	local owids = mapservice.mainHotMapRander:get_next(6);
	ReqMapInfo(owids, RespMainHotMaps);
end

function RespMainHotMaps(maps, userdata)
	Log("RespMainHotMaps");

	mapservice.mainHotMaps = maps;

	MiniWorksFrameMain_OnHotMapsPulled();
end

--LLDO:weekly,拉取每周推荐地图列表
function ReqMainWeeklyMaps()	
	Log("ReqMainWeeklyMaps");

	local owids = {};	--mapservice.mainWeeklyMapRander:get_next(6);

	--如果有置顶, 则塞到前面
	local nRanderNum = 6;
	local nTopSetNum = 0;

	if mapservice.mainTopSet and #mapservice.mainTopSet > 0 then
		nTopSetNum = #mapservice.mainTopSet
		nRanderNum = nRanderNum - nTopSetNum;

		if nRanderNum < 0 then
			nRanderNum = 0;
		end

		owids = mapservice.mainTopSet;
	end

	--剩下的随机
	Log("nRanderNum = " .. nRanderNum);
	local randOwids = mapservice.mainWeeklyMapRander:get_next(nRanderNum);

	if nTopSetNum > 0 then
		Log("have top_set:");

		for i = 1, #randOwids do
			--去重
			local bCanInsert = true;
			for j = 1, nTopSetNum do
				if owids[j] == randOwids[i] then
					Log("repeat: owids[j] = " .. owids[j]);
					bCanInsert = false;
					break;
				end
			end

			--追加到后面.
			if bCanInsert then
				table.insert(owids, randOwids[i]);
			end
		end
	else
		Log("dont have top_set:");
		owids = randOwids;
	end

	Log("owids: ");
	var_dump(owids);
	ReqMapInfo(owids, RespMainWeeklyMaps);
end

function RespMainWeeklyMaps(maps, userdata)
	Log("RespMainWeeklyMaps");

	mapservice.mainWeeklyMaps = maps;
	--mapservice.mainWeeklyMaps = {};	--weekly, 测试设为空.

	MiniWorksFrameMain_OnWeeklyMapsPulled();
end

--拉取首页鉴赏家推荐地图详情
function ReqMainExpertMaps()	
	Log("ReqMainExpertMaps");

	local owids = mapservice.mainExpertMapRander:get_next(8);
	ReqMapInfo(owids, RespMainExpertMaps, nil, {'normal', 'select'}, true);
end

function RespMainExpertMaps(maps)
	Log("RespMainExpertMaps");

	--mapservice.mainExpertMaps = maps;
	mapservice.mainExpertMaps = {};
	for i=1, #maps do
		if  maps[i] and maps[i].push_comments and maps[i].push_comments[1] then
			mapservice.mainExpertMaps[ #mapservice.mainExpertMaps + 1 ] = maps[i]
		end
	end
	
	
	

	MiniWorksFrameMain_OnConnoisseurMapsPulled();
end

--每日精选
function ReqMainDaily(day_index)

	Log("ReqMainDaily "..day_index);

	local daily = mapservice.mainDaily[day_index];

	if daily==nil then
		return false;
	end

	if daily.maps and #daily.maps > 0 then
		MiniWorksFrameMain_OnDailyPulled(day_index);
		return true;
	end

	if not mapservice.pullingDailyMaps then

		mapservice.pullingDailyMaps = true;
		ReqMapInfo(daily.owids, RespMainDaily, day_index);
	end
end

function RespMainDaily(maps, day_index)
	mapservice.pullingDailyMaps = false;

	Log("RespMainDaily "..day_index);

	local daily = mapservice.mainDaily[day_index];
	daily.maps = maps;

	MiniWorksFrameMain_OnDailyPulled(day_index);
end

--地图精选
--标签 label: 1=综合, 2=生存, 3=创造, 4=对战, 5=电路, 6=解密, 7=跑酷, 8=其它
--排序 order: 1=random  2=download_count  3=week_download_count 4=score
function ReqChosenMaps(label, order, isrefresh)

	if not CheckUin() then
		return;
	end

	Log("ReqChosenMaps: label="..label..", order="..order);
	if not mapservice.pullingChosenMaps then

		local offset;

		mapservice.pullingChosenMaps = true;
		if isrefresh==true then
			mapservice.chosenMaps = {};
			offset = 0;
		else
			offset = #(mapservice.chosenMaps);
		end

		local url = mapservice.getserver().."/miniw/map/?act=get_rank_select_list";

		if label ~= nil and label ~= 1 then
			url = url.."&label="..tostring(label);
		end

		url = url .."&order="..tostring(order);

		if order ~= 1 then
			url = url.."&offset="..offset;
		end

		url = UrlAddAuth(url);
		if label == 1 then
			url = url .. get_map_prefs_string();
		end

		Log("ReqChosenMaps url = "..url);

		local user_data = isrefresh;
		CancelAllDownloadingThumbnails();
		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc(url, RespChosenMaps, user_data, nil, true);
	end
end

function RespChosenMaps(ret, user_data)
	getglobal("LoadLoopFrame"):Hide();
	mapservice.pullingChosenMaps = false;

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespChosenMaps");

	if ret.urls then
		SetMapServers(ret.urls);
	end

	for i = 1, #(ret) do
		local src = ret[i];

		local map = CreateMapInfoFromHttpResp(src, push_comments, src.push_up3);

		UpdateMapInfoFromHttpRespComment(map, src.comment);

		PrintMapInfo(map);

		table.insert(mapservice.chosenMaps, map);
	end

	local isrefresh = user_data;
	MiniWorksFrameChosen_OnChosenMapsPulled(#(ret), isrefresh);
end

--审核区
--标签 label: 1=综合, 2=生存, 3=创造, 4=对战, 5=电路, 6=解密, 7=跑酷, 8=其它
--排序 order: 1=random 3=日下载 4=评分
function ReqReviewMaps(label, order, isrefresh)

	if not CheckUin() then
		return;
	end

	Log("ReqReviewMaps: label="..label..", order="..order);
	if not mapservice.pullingReviewMaps then

		local offset;

		mapservice.pullingReviewMaps = true;
		if isrefresh==true then
			mapservice.reviewMaps = {};
			offset = 0;
		else
			offset = #(mapservice.reviewMaps);
		end

		local url = mapservice.getserver().."/miniw/map/?act=get_rank_post_list";

		if label ~= nil and label ~= 1 then
			url = url.."&label="..tostring(label);
		end

		local server_orders = {1, 3, 4};
		local serverorder = server_orders[order];

		url = url .."&order="..tostring(serverorder);

		if serverorder ~= 1 then
			url = url.."&offset="..offset;
		end

		url = UrlAddAuth(url);

		Log("  url = "..url);

		local user_data = isrefresh;
		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc(url, RespReviewMaps, user_data, nil, true);
	end
end

function RespReviewMaps(ret, user_data)
	getglobal("LoadLoopFrame"):Hide();
	mapservice.pullingReviewMaps = false;

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespReviewMaps");

	if ret.urls then
		SetMapServers(ret.urls);
	end

	for i = 1, #(ret) do
		local src = ret[i];

		local map = CreateMapInfoFromHttpResp(src, push_comments, src.push_up3);

		UpdateMapInfoFromHttpRespComment(map, src.comment);

		PrintMapInfo(map);

		table.insert(mapservice.reviewMaps, map);
	end

	local isrefresh = user_data;
	MiniWorksFrameReview_OnReviewMapsPulled(#(ret), isrefresh);
end

function GetReviewMapIndexByOwid(owid)
	for i = 1, #(mapservice.reviewMaps) do
		local map = mapservice.reviewMaps[i];
		if map.owid == owid then
			return i;
		end
	end
	return -1;
end

function GetReviewMapByOwid(owid)
	for i = 1, #(mapservice.reviewMaps) do
		local map = mapservice.reviewMaps[i];
		if map.owid == owid then
			return map;
		end
	end
	return nil;
end

--玩家地图区
--标签 label: 1=综合, 2=生存, 3=创造, 4=对战, 5=电路, 6=解密, 7=跑酷, 8=其它
function ReqPlayerMapsRand(label)

	if not CheckUin() then
		return;
	end

	Log("ReqPlayerMapsRand: label="..label);
	if not mapservice.pullingPlayerMaps then

		mapservice.pullingPlayerMaps = true;
		
		mapservice.playerMapsOffset = 0;
		mapservice.playerMaps = {};

		local url = mapservice.getserver().."/miniw/map/?act=get_rank_normal_list";

		if label ~= nil and label ~= 1 then
			url = url.."&label="..tostring(label);
		end

		url = url.."&order=5"  --order 5=随机

		url = UrlAddAuth(url);

		if  label == 1 then
			url = url .. get_map_prefs_string()
		end
		Log("  url = "..url);

		CancelAllDownloadingThumbnails();
		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc(url, RespPlayerMaps, nil, nil, true);
	end
end

function RespPlayerMaps(ret)
	getglobal("LoadLoopFrame"):Hide();
	mapservice.pullingPlayerMaps = false;

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespPlayerMaps");

	if ret.urls then
		SetMapServers(ret.urls);
	end

	for i = 1, #(ret) do
		local src = ret[i];

		local map = CreateMapInfoFromHttpResp(src, push_comments, src.push_up3);

		UpdateMapInfoFromHttpRespComment(map, src.comment);

		table.insert(mapservice.playerMaps, map);
	end

	MiniWorksFramePlayer_OnMapsPulled();
end

--玩家地图区 活动比赛版块
function FetchActivityInfo()

	--map_special2 = {
		--{
			--type = 2,  --外部投稿 1=普通活动 2=外部网页投稿活动
			--id   = 20180822,
			--name = '全民创造节',
		--},
	--},

	if  ns_advert and ns_advert.server_config and ns_advert.server_config.map_special2 and #(ns_advert.server_config.map_special2)>0 then
		local data = ns_advert.server_config.map_special2[1];
		mapservice.curActivityType = data.type or 0;
		mapservice.curActivityId   = data.id;
		mapservice.curActivityName = data.name;
	else
		mapservice.curActivityType = 0;
		mapservice.curActivityId   = nil;
		mapservice.curActivityName = "";
	end
	Log("FetchActivityInfo: id="..tostring(mapservice.curActivityId).." name='"..tostring(mapservice.curActivityName)
	                            .." type=" .. mapservice.curActivityType );
end

function ReqActivityMaps()
	Log("ReqActivityMaps");

	if  mapservice.curActivityId and mapservice.curActivityType==1 then  --1=普通活动 2=外部投稿
		--普通活动开启
	else
		return;
	end

	if  not mapservice.pullingActivityMaps then
		mapservice.pullingActivityMaps = true;

		--mapservice.activityMaps = {};

		local url = mapservice.getserver().."/miniw/map/?act=get_rank_normal_list";

		if  label ~= nil and label ~= 1 then
			url = url.."&label="..tostring(label);
		end

		url = url.."&order=5&special="..mapservice.curActivityId  --order 5=随机，

		url = UrlAddAuth(url);

		Log("  url = "..url);

		CancelAllDownloadingThumbnails();
		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc(url, RespActivityMaps, nil, nil, true);
	else
		Log("LLTODO:false, false, false");
	end
end

function RespActivityMaps(ret)
	getglobal("LoadLoopFrame"):Hide();
	mapservice.pullingActivityMaps = false;

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespActivityMaps");

	local tempmaps = {};

	for i = 1, #(ret) do
		local src = ret[i];

		local map = CreateMapInfoFromHttpResp(src, push_comments, src.push_up3);

		UpdateMapInfoFromHttpRespComment(map, src.comment);

		PrintMapInfo(map);

		table.insert(tempmaps, map);
	end

	--一次最多加载几张地图, 4 -> 8
	local MaxNum = 8;

	if #tempmaps > MaxNum then
		local index = math.random(1, #tempmaps - MaxNum + 1);
		mapservice.activityMaps = {};
		for i = index, (index + MaxNum - 1) do
			table.insert(mapservice.activityMaps, tempmaps[i]);
		end
	else
		if #tempmaps > 0 then
			--LLDO:有地图时才刷新, 没地图不刷新
			mapservice.activityMaps = {};
			mapservice.activityMaps = tempmaps;
		end
	end

	MiniWorksFramePlayer_OnActivityMapsPulled();
end

--我的收藏
function CollectMapsDoFilter(label)
	
	mapservice.collectMapsCurLabel = label;

	mapservice.collectMaps = {};

	for i = 1, #(mapservice.collectMapsAll) do
		local map = mapservice.collectMapsAll[i];

		if map.label == mapservice.collectMapsCurLabel or mapservice.collectMapsCurLabel == 1 then
			if BreakLawMapControl:VerifyMapID(map.owid) then
				table.insert(mapservice.collectMaps, map);
			end
		end
	end

	MiniWorksFrameCollect_OnMapsPulled();
end

function ReqCollectMaps()

	if not CheckUin() then
		return;
	end

	Log("ReqCollectMaps");

	if not mapservice.pullingCollectMaps then

		mapservice.pullingCollectMaps = true;
		
		mapservice.collectMapPullingIndex = 1;
		mapservice.collectMapAllOwids = {};
		mapservice.collectMapsAll = {};
		mapservice.collectMaps = {};

		local url = mapservice.getserver().."/miniw/map/?act=getCollectList";
		url = UrlAddAuth(url);
		Log("  url = "..url);

		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc(url, RespCollectMaps, nil, nil, true);
	end
end


--LLTODO:进入地图上报  where_ 从哪里进入游戏
function NotifyServerWhenEnterMap(fromowid, map_label, info_ )
	Log( "call NotifyServerWhenEnterMap" );
	var_dump( info_ )
	--Log( debug.traceback() );
	
	--避免重复上报
	local now_ = getServerNow()
	if  ns_data.play_select_map_history then
		if  ns_data.play_select_map_history.fromowid == fromowid then
			if  now_ - ns_data.play_select_map_history.last_time >= 30 then
				--可以再次上报
			else
				Log( "report same fromowid in 30 sec." )
				return
			end
		end
	else
		ns_data.play_select_map_history = {}
	end

	--记录最后地图id
	ns_data.play_select_map_history.fromowid  = fromowid
	ns_data.play_select_map_history.last_time = now_

	--url = "http://proxy_url:8080/miniw/recommend/?act=play_select_map1&fn=18899882233&in=1&(AUTH"
	local ret_, fromowid_ = check_wid2( fromowid )
	if  ret_ then
		--上报在玩地图和label
		if  ns_version and ns_version.proxy_url then
			local url =  ns_version.proxy_url .. "/miniw/recommend/?act=play_select_map";

			-- 地图ID,&fn
			url = url.."&fn="..fromowid;

			if  map_label then
				url = url.."&label="..map_label;
			end

			if  info_.where then
				url = url.."&where="..info_.where;
			end

			-- auth
			url = UrlAddAuth(url);
			ns_http.func.rpc_string(url);
		end

		--上报玩家喜好(进入游戏)
		add_map_prefs( map_label, 2 );
	end
end

function RespCollectMaps(ret)
	getglobal("LoadLoopFrame"):Hide();

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespCollectMaps #ret="..#(ret));
	var_dump(ret);

	--cdn
	if  ret.urls then
		SetMapServers(ret.urls);
	end

	--net_flow
	if  ret.net_flow then
		mapservice.net_flow = ret.net_flow;
		if 	mapservice and mapservice.net_flow and mapservice.net_flow.limit then
		
			if   ClientMgr:getApiId() == 999 then
				--999渠道不受速度限制
			else
				if  HttpFileUpDownMgr.setDownloadSpeed then
					HttpFileUpDownMgr:setDownloadSpeed( mapservice.net_flow.limit );
				end			
			end
		end
		UpdateMiniWorksStateFrame();
	end
	
	for i = 1, #(ret) do
		local src = ret[i];

		local owid = string.gsub(src.fn, "w", "");
		owid = tonumber(owid);

		table.insert(mapservice.collectMapAllOwids, owid);
	end

	mapservice.collectMapPullingIndex = 1;
	ReqCollectMapDetail();
end

function ReqCollectMapDetail()

	if not mapservice.pullingCollectMaps then
		return;
	end

	local first = mapservice.collectMapPullingIndex;
	local last = first + 10;
	if last > #(mapservice.collectMapAllOwids) then
		last = #(mapservice.collectMapAllOwids);
	end

	mapservice.collectMapPullingIndex = mapservice.collectMapPullingIndex + 10;

	Log("ReqCollectMapDetail ["..first..","..last.."]");

	if first > last then
		EndCollectMaps();
		return;
	end

	local owids = {};
	for i = first, last do
		table.insert(owids, mapservice.collectMapAllOwids[i]);
	end

	ReqMapInfo(owids, RespCollectMapDetail, nil, {'normal', 'select'});
end

function RespCollectMapDetail(maps)
	getglobal("LoadLoopFrame"):Hide();

	if not mapservice.pullingCollectMaps then
		return;
	end

	Log("RespCollectMapDetail");

	for i,v in ipairs(maps) do
		table.insert(mapservice.collectMapsAll, v);
	end

	CollectMapsDoFilter(mapservice.collectMapsCurLabel);
	ReqCollectMapDetail();
end

function EndCollectMaps()
	Log("EndCollectMaps");

	getglobal("LoadLoopFrame"):Hide();
	mapservice.pullingCollectMaps = false;

	CollectMapsDoFilter(mapservice.collectMapsCurLabel);
end

function ReqAddCollectMap(map)

	if not CheckUin() then
		return;
	end

	if IsMapCollected(map.owid) then
		return;
	end

	Log("ReqAddCollectMap: "..map.owid);
	if mapservice.addingCollectMap == nil then

		mapservice.addingCollectMap = map;

		local url = mapservice.getserver().."/miniw/map/?act=addCollect&fn=w"..tostring(map.owid);
		url = UrlAddAuth(url);
		Log("  url = "..url);

		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc_string(url, RespAddCollectMap, nil, nil, true);

		--收藏上报
		MapHandleReport(6, 0, map.owid);
	end
end

function RespAddCollectMap(ret)
	Log("RespAddCollectMap: '"..ret.."'");

	getglobal("LoadLoopFrame"):Hide();

	if mapservice.addingCollectMap ~= nil then

		if string.find(ret, "ok") or string.find(ret, "map_added") then
			ShowGameTips(GetS(3890), 3);
			UpdateArchiveInfoCollectBtnState(true);
		else
			ShowGameTips(GetS(3893), 3);
		end

		ReqCollectMaps(mapservice.collectMapsCurLabel, true);

		mapservice.addingCollectMap = nil;
	end
end

function ReqRemoveCollectMap(map)
	if not CheckUin() then
		return;
	end

	if not IsMapCollected(map.owid) then
		return;
	end

	Log("ReqRemoveCollectMap: "..map.owid);
	if mapservice.removingCollectMap == nil then

		mapservice.removingCollectMap = map;

		local url = mapservice.getserver().."/miniw/map/?act=delCollect&fn=w"..tostring(map.owid);
		url = UrlAddAuth(url);
		Log("  url = "..url);

		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc_string(url, RespRemoveCollectMap, nil, nil, true);

		--取消收藏上报
		MapHandleReport(7, 0, map.owid);
	end

end

function RespRemoveCollectMap(ret)
	Log("RespRemoveCollectMap: '"..ret.."'");

	getglobal("LoadLoopFrame"):Hide();

	if mapservice.removingCollectMap ~= nil then

		if string.find(ret, "ok") then
			ShowGameTips(GetS(3891), 3);
			UpdateArchiveInfoCollectBtnState(false);
		else
			ShowGameTips(GetS(3893), 3);
		end

		ReqCollectMaps(mapservice.collectMapsCurLabel, true);

		mapservice.removingCollectMap = nil;
	end
end

function GetCollectMapIndexByOwid(owid)
	for i = 1, #(mapservice.collectMaps) do
		local map = mapservice.collectMaps[i];
		if map.owid == owid then
			return i;
		end
	end
	return -1;
end

function GetCollectMapByOwid(owid)
	for i = 1, #(mapservice.collectMaps) do
		local map = mapservice.collectMaps[i];
		if map.owid == owid then
			return map;
		end
	end
	return nil;
end

--获取地图是否被收藏
function IsMapCollected(owid)
	for i = 1, #(mapservice.collectMapsAll) do
		local m = mapservice.collectMapsAll[i];
		if m.owid == owid then
			return true;
		end
	end
	return false;
end

--拉取某个人的收藏地图列表
function ReqSearchCollectMaps(target_uin)

	if not CheckUin() then
		return;
	end

	Log("ReqSearchCollectMaps");

	if not mapservice.pullingSearchCollectMaps then
		mapservice.pullingSearchCollectMaps = true;

		mapservice.searchCollectMaps = {};
		mapservice.searchCollectMapAllOwids = {};

		local url = mapservice.getserver().."/miniw/map/?act=getCollectList&op_uin="..target_uin;
		url = UrlAddAuth(url);
		Log("  url = "..url);

		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc(url, RespSearchCollectMaps, nil, nil, true);
	end
end

function RespSearchCollectMaps(ret)
	getglobal("LoadLoopFrame"):Hide();

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespSearchCollectMaps #ret="..#(ret));
	var_dump(ret);

	--cdn
	if  ret.urls then
		SetMapServers(ret.urls);
	end

	--flow
	if  ret.net_flow then
		mapservice.net_flow = ret.net_flow;
		if 	mapservice and mapservice.net_flow and mapservice.net_flow.limit then
		
			if   ClientMgr:getApiId() == 999 then
				--999渠道不受速度限制
			else
				if  HttpFileUpDownMgr.setDownloadSpeed then
					HttpFileUpDownMgr:setDownloadSpeed( mapservice.net_flow.limit );
				end			
			end
		end
	end
	
	for i = 1, #(ret) do
		local src = ret[i];
		print("===========================>", src)
		local owid = string.gsub(src.fn, "w", "");
		owid = tonumber(owid);
		if BreakLawMapControl:VerifyMapID(owid) then
			table.insert(mapservice.searchCollectMapAllOwids, owid);
		end
	end

	mapservice.searchCollectMapPullingIndex = 1;
	mapservice.pullingSearchCollectMaps = false;

	if next(mapservice.searchCollectMapAllOwids) == nil then
		SearchCollectResult();
	else
		ReqSearchCollectMapDetail();
	end
end

--每次拉取20个详细的信息
function ReqSearchCollectMapDetail()
	local first = mapservice.searchCollectMapPullingIndex;
	local last = first + 19;
	if last > #(mapservice.searchCollectMapAllOwids) then
		last = #(mapservice.searchCollectMapAllOwids);
	end

	mapservice.searchCollectMapPullingIndex = mapservice.searchCollectMapPullingIndex + 20;

	Log("ReqSearchCollectMapDetail ["..first..","..last.."]");

	if first > last then
		return "no_more";
	end

	getglobal("LoadLoopFrame"):Show();

	local owids = {};
	for i = first, last do
		table.insert(owids, mapservice.searchCollectMapAllOwids[i]);
	end

	ReqMapInfo(owids, RespSearchCollectMapDetail, nil, {'normal', 'select'});
end

function RespSearchCollectMapDetail(maps)
	getglobal("LoadLoopFrame"):Hide();

	Log("RespSearchCollectMapDetail");

	for i,v in ipairs(maps) do
		table.insert(mapservice.searchCollectMaps, v);
	end

	SearchCollectResult();
end

function SearchCollectResult()
	if getglobal("CenterCollectArchiveBox"):IsShown() then
		UpdateCenterCollectArchive();
	end
end

--拉取鉴赏家推荐的地图详情
--target_uin 拉取这个target_uin鉴赏家的评测
function ReqExpertMapInfo(owids, callback, userdata, version, target_uin)
	Log("ReqExpertMapInfo");
	var_dump(owids);

	local data = 
	{
		owids = owids,
		callback = callback,
		userdata = userdata,
		maps = {},
		version = version or {'select'},
	};

	local owids_str = "";
	for i = 1, #owids do

		local owid = owids[i];

		if #owids_str > 0 then
			owids_str = owids_str.."-";
		end
		owids_str = owids_str..owid;
	end

	if #owids_str > 0 then
		local url = mapservice.getserver().."/miniw/map/?act=get_map_list_info_expert&fn_list="..owids_str;
		if target_uin then
			url = url.."&op_uin="..target_uin;
		end
		url = UrlAddAuth(url);
		if ClientMgr:isPureServer() == false then
		getglobal("LoadLoopFrame"):Show();
		end
		ns_http.func.rpc(url, RespExpertMapInfo, data, nil, true);
	else
		data.maps = ReorderMapsByOwids(data.owids, data.maps);
		data.callback(data.maps, userdata);
	end
end

function RespExpertMapInfo(ret, data)
	if ClientMgr:isPureServer() == false then
		getglobal("LoadLoopFrame"):Hide();
	end

	Log("RespExpertMapInfo");
	
	if CheckHttpRpcRet(ret)==true then
	
		var_dump( ret );
		Log("RespExpertMapInfo data");
	
		for owid, src in pairs(ret) do

			local servermap = nil;

			for i,v in ipairs(data.version) do
				if v=='select' then
					servermap = src.select;
				elseif v=='normal' then
					servermap = src.normal;
				end
				if servermap then break end
			end

			local push_comments = src.push_comments;

			if servermap then
				print("kekeke servermap", servermap, src.comment);
				local map = CreateMapInfoFromHttpResp(servermap, push_comments, src.push_up3);
				map.owid = owid;

				UpdateMapInfoFromHttpRespComment(map, src.comment);

				if src.select then
					map.display_rank = src.select.rank;
				end

				table.insert(data.maps, map);
			end
		end
	end

	var_dump( data );
	data.maps = ReorderMapsByOwids(data.owids, data.maps);
	data.callback(data.maps, data.userdata);
end

--拉取某个人鉴赏家的评测列表
function ReqSearchExpertMaps(target_uin, cur_label)
	if not CheckUin() then
		return;
	end

	Log("ReqSearchExpertMaps");

	if not mapservice.pullingSearchExpertMaps then
		mapservice.pullingSearchExpertMaps = true;

		mapservice.searchExpertMaps = {};
		mapservice.searchExpertAllMaps = {};
		mapservice.searchExpertAllOwInfo = {};

		local url = mapservice.getserver().."/miniw/map/?act=getExpertList&op_uin="..target_uin;
		url = UrlAddAuth(url);
		Log("  url = "..url);

		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc(url, RespSearchExpertMaps, {uin=target_uin, label=cur_label}, nil, true);
	end
end

function RespSearchExpertMaps(ret, user_data)
	getglobal("LoadLoopFrame"):Hide();

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespSearchExpertMaps #ret="..#(ret));
	var_dump(ret);

	--cdn
	if  ret.urls then
		SetMapServers(ret.urls);
	end

	--flow
	if  ret.net_flow then
		mapservice.net_flow = ret.net_flow;
		if 	mapservice and mapservice.net_flow and mapservice.net_flow.limit then
		
			if   ClientMgr:getApiId() == 999 then
				--999渠道不受速度限制
			else
				if  HttpFileUpDownMgr.setDownloadSpeed then
					HttpFileUpDownMgr:setDownloadSpeed( mapservice.net_flow.limit );
				end			
			end
		end
	end
	
	for i = 1, #(ret) do
		local src = ret[i];

		local owid = string.gsub(src.fn, "w", "");
		owid = tonumber(owid);
		local label = src.label and tonumber(src.label) or 1;

		table.insert(mapservice.searchExpertAllOwInfo, {owid=owid, label=label});
	end

	print("kekeke searchExpertAllOwInfo", mapservice.searchExpertAllOwInfo);

	mapservice.searchExpertMapPullingIndex = 1;
	mapservice.pullingSearchExpertMaps  = false;

	if next(mapservice.searchExpertAllOwInfo) == nil then
		SearchExpertResult();
	else
		SetCurExpertLabelOwids(user_data.label);
		ReqSearchExpertMapDetail(user_data.uin);
	end
end

function SetCurExpertLabelOwids(label)
	mapservice.curExpertLabelOwids = {};

	print("kekeke SetCurExpertLabelOwids searchExpertAllOwInfo", mapservice.searchExpertAllOwInfo);
	for i=1, #mapservice.searchExpertAllOwInfo do
		if tonumber(mapservice.searchExpertAllOwInfo[i].label) == label or label == 1 then
			table.insert(mapservice.curExpertLabelOwids, mapservice.searchExpertAllOwInfo[i].owid);
		end
	end

	print("kekeke SetCurExpertLabelOwids", label, mapservice.curExpertLabelOwids);
end

function ExistExpertMap(owid)
	for i=1, #mapservice.searchExpertAllMaps do
		if mapservice.searchExpertAllMaps[i].owid == owid then
			table.insert(mapservice.searchExpertMaps, mapservice.searchExpertAllMaps[i]);

			return true;
		end
	end

	return false;
end

--一次拉12张评测
function ReqSearchExpertMapDetail(target_uin)
	local first = mapservice.searchExpertMapPullingIndex;
	local last = first + 5;
	if last > #(mapservice.curExpertLabelOwids) then
		last = #(mapservice.curExpertLabelOwids);
	end

	mapservice.searchExpertMapPullingIndex = mapservice.searchExpertMapPullingIndex + 6;

	Log("ReqSearchExpertMapDetail ["..first..","..last.."]");

	if first > last then
		return "no_more";
	end

	getglobal("LoadLoopFrame"):Show();

	local owids = {};
	for i = first, last do
		if not ExistExpertMap(mapservice.curExpertLabelOwids[i]) then
			table.insert(owids, mapservice.curExpertLabelOwids[i]);
		end
	end

	if next(owids) == nil then
		SearchExpertResult();
	else
		ReqExpertMapInfo(owids, RespSearchExpertMapDetail, nil, {'normal', 'select'}, target_uin);
	end
end

function RespSearchExpertMapDetail(maps)
	getglobal("LoadLoopFrame"):Hide();

	Log("RespSearchCollectMapDetail");

	var_dump(maps);
	for i,v in ipairs(maps) do
		print("kekeke RespSearchExpertMapDetail:", i, v.push_comments);
		table.insert(mapservice.searchExpertMaps, v);
		table.insert(mapservice.searchExpertAllMaps, v);
	end

	SearchExpertResult();
end

function SearchExpertResult()
	getglobal("LoadLoopFrame"):Hide();
	if getglobal("CenterConnoisseurArchiveBox"):IsShown() then
		UpdateCenterConnoisseurArchive();
	end
end

--拉取邀请评测的地图列表
function ReqExpertTaskMaps()
	if not CheckUin() then
		return;
	end

	Log("ReqExpertTaskMaps");

	if not mapservice.pullingExpertTaskMaps then
		mapservice.pullingExpertTaskMaps = true;

		mapservice.expertTaskMaps = {};
		mapservice.expertTaskMapsAllOwids = {};

		local url = mapservice.getserver().."/miniw/map/?act=getExpertTaskDay";
		url = UrlAddAuth(url);
		Log("  url = "..url);

		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc(url, RespExpertTaskMaps, nil, nil, true);
	end
end

function RespExpertTaskMaps(ret)
	getglobal("LoadLoopFrame"):Hide();

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespExpertTaskMaps #ret="..#(ret));
	var_dump(ret);

	--cdn
	if  ret.urls then
		SetMapServers(ret.urls);
	end

	--flow
	if  ret.net_flow then
		mapservice.net_flow = ret.net_flow;
		if 	mapservice and mapservice.net_flow and mapservice.net_flow.limit then
		
			if   ClientMgr:getApiId() == 999 then
				--999渠道不受速度限制
			else
				if  HttpFileUpDownMgr.setDownloadSpeed then
					HttpFileUpDownMgr:setDownloadSpeed( mapservice.net_flow.limit );
				end			
			end
		end
	end
	
	for i = 1, #(ret) do
		local src = ret[i];
		local owid = tonumber(src.fn);
		local star = tonumber(src.star);

		if star == 0 then	--自己没评测过的
			table.insert(mapservice.expertTaskMapsAllOwids, owid);
		end
	end

 	setkv("expert_task_owids", mapservice.expertTaskMapsAllOwids, "expert_task");

	mapservice.pullingExpertTaskMaps  = false;

	if next(mapservice.expertTaskMapsAllOwids) == nil then
		ExpertTaskResult();
	else
		ReqExpertTaskMapDetail();
	end
end

function ReqExpertTaskMapDetail()
	getglobal("LoadLoopFrame"):Show();
	if not mapservice.pullingExpertTaskMaps then
		mapservice.pullingExpertTaskMaps = true;

		if next(mapservice.expertTaskMapsAllOwids) == nil then
			ExpertTaskResult();
		else
			ReqMapInfo(mapservice.expertTaskMapsAllOwids, RespExpertTaskMapDetail, nil, {'normal', 'select'});
		end
	end
end

function RespExpertTaskMapDetail(maps)
	getglobal("LoadLoopFrame"):Hide();

	Log("RespExpertTaskMapDetail");
	mapservice.pullingExpertTaskMaps = false;

	var_dump(maps);
	for i,v in ipairs(maps) do
		table.insert(mapservice.expertTaskMaps, v);
	end

	ExpertTaskResult();
end

function ExpertTaskResult()
	if getglobal("EvaluationInviteBox"):IsShown() then
		UpdateEvaluationInviteArchive();
	end
end

function RemoveExpertTaskMapsById(owid)
	Log("RemoveExpertTaskMapsById:"..owid);

	for i=1, #mapservice.expertTaskMapsAllOwids do
		if mapservice.expertTaskMapsAllOwids[i] == owid then
			table.remove(mapservice.expertTaskMapsAllOwids, i);
			break;
		end
	end

	var_dump(mapservice.expertTaskMapsAllOwids);

	setkv("expert_task_owids", mapservice.expertTaskMapsAllOwids, "expert_task");

	for i=1, #mapservice.expertTaskMaps do
		local map = mapservice.expertTaskMaps[i];
		if map.owid == owid then
			table.remove(mapservice.expertTaskMaps, i);
			break;
		end
	end

	UpdateEvaluationInviteArchive();
end

--拉鉴赏家评测区的地图详情
--标签 label: 1=综合, 2=生存, 3=创造, 4=对战, 5=电路, 6=解密, 7=跑酷, 8=其它
--排序 order: 1=默认
function ReqExpertMaps(label, order, isrefresh)

	if not CheckUin() then
		return;
	end

	Log("ReqExpertMaps: label="..label..", order="..order);
	if not mapservice.pullingExpertMaps then

		local offset;

		mapservice.pullingExpertMaps = true;
		if isrefresh==true then
			mapservice.expertMaps = {};
			offset = 0;
		else
			offset = #(mapservice.expertMaps);
		end

		local url = mapservice.getserver().."/miniw/map/?act=get_rank_expert_list";

		if label ~= nil and label ~= 1 then
			url = url.."&label="..tostring(label);
		end

		url = url .."&order="..tostring(order);

		if order ~= 1 then
			url = url.."&offset="..offset;
		end

		url = UrlAddAuth(url);
		if label == 1 then
			url = url .. get_map_prefs_string();
		end

		Log("ReqExpertMaps url = "..url);

		local user_data = isrefresh;
		CancelAllDownloadingThumbnails();
		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc(url, RespExpertMaps, user_data, nil, true);
	end
end

function RespExpertMaps(ret, user_data)
	getglobal("LoadLoopFrame"):Hide();
	mapservice.pullingExpertMaps = false;

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespExpertMaps");

	if ret.urls then
		SetMapServers(ret.urls);
	end

	for i = 1, #(ret) do
		local src = ret[i];

		local map = CreateMapInfoFromHttpResp(src, src.push_comments, src.push_up3);

		UpdateMapInfoFromHttpRespComment(map, src.comment);

		table.insert(mapservice.expertMaps, map);
	end

	local isrefresh = user_data;
	MiniWorksFrameExpert_OnExpertMapsPulled(#(ret), isrefresh);
end

--获取拉取更多地图（地图分页）的参数
--排序 order: 1=默认, 2=最新, 3=本周热门, 4=评分, 5=下载次数
--[[
function GetMoreMapsParams(order, oldmaps)
	if order == nil or order == 1 or order == 2 then
		local index = -1;
		local value = 0;
		for i = 1, #(oldmaps) do
			local v = oldmaps[i].create_time;
			if index==-1 or v < value then
				index = i;
				value = v;
			end
		end
		if index >= 1 then
			return "&co_time="..value;
		else
			return "";
		end

	elseif order == 3 then

		local index = -1;
		local value = 0;
		for i = 1, #(oldmaps) do
			local v = oldmaps[i].week_download_count;
			if index==-1 or v < value then
				index = i;
				value = v;
			end
		end
		if index >= 1 then
			return "&co_time="..value;
		else
			return "";
		end

	elseif order == 4 then
		local index = -1;
		local value = 0;
		for i = 1, #(oldmaps) do
			local v = oldmaps[i].star;
			if index==-1 or v < value then
				index = i;
				value = v;
			end
		end
		if index >= 1 then
			return "&co_time="..(value*10);  --服务器端score是0~50之间的整数
		else
			return "";
		end

	elseif order == 5 then
		local index = -1;
		local value = 0;
		for i = 1, #(oldmaps) do
			local v = oldmaps[i].download_count;
			if index==-1 or v < value then
				index = i;
				value = v;
			end
		end
		if index >= 1 then
			return "&co_time="..value;
		else
			return "";
		end

	end
end
]]

function GetPlayerMapIndexByOwid(owid)
	for i = 1, #(mapservice.playerMaps) do
		local map = mapservice.playerMaps[i];
		if map.owid == owid then
			return i;
		end
	end
	return -1;
end

function GetPlayerMapByOwid(owid)
	for i = 1, #(mapservice.playerMaps) do
		local map = mapservice.playerMaps[i];
		if map.owid == owid then
			return map;
		end
	end
	return nil;
end

--搜索地图
function ReqSearchMapsByUin(target_uin, selcet)

	if not CheckUin() then
		return;
	end

	local uu_ = tonumber(target_uin) or 0
	if  uu_ < 1000 or uu_ >= ns_const.__INT32__ then
		ShowGameTips(GetS(6351), 3);        --输入的迷你号有误
		return;
	end
	
	target_uin = getLongUin( target_uin );
	
	Log("ReqSearchMapsByUin "..target_uin);

	mapservice.searchingUin = target_uin;
	mapservice.searchedMaps = {};
	mapservice.searchResultsPulledHttp = false;

	getglobal("LoadLoopFrame"):Show();

	local url = mapservice.getserver().."/miniw/map/?act=search_user_maps&op_uin="..target_uin;
	if selcet then
		url = mapservice.getserver().."/miniw/map/?act=search_user_select_maps&op_uin="..target_uin;
	end
	url = UrlAddAuth(url);
	ns_http.func.rpc(url, RespSearchMapsByUin);

	return true;
end

function RespSearchMapsByUin(ret)
	mapservice.searchResultsPulledHttp = true;
	getglobal("LoadLoopFrame"):Hide();

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespSearchMapsByUin");
	
	if ret.urls then
		SetMapServers(ret.urls);
	end

	if ret.map_info_list then
		for owid, src in pairs(ret.map_info_list) do
			if BreakLawMapControl:VerifyMapID(owid) then
				--remove tdr map with a same owid
				--local tdrmapindex = GetSearchedMapIndexByOwid(owid);
				--if tdrmapindex > 0 and mapservice.searchedMaps[tdrmapindex].from_tdr then
				--	table.remove(mapservice.searchedMaps, tdrmapindex);
				--end

				local map = CreateMapInfoFromHttpResp(src, src.push_comments, src.push_up3);
				map.owid = owid;

				UpdateMapInfoFromHttpRespComment(map, src.comment);

				PrintMapInfo(map);

				table.insert(mapservice.searchedMaps, map);
			end
		end
	end

	Log("RespSearchMapsByUin: map_sum = "..#mapservice.searchedMaps);

	if getglobal("PlayerCenterFrame"):IsShown() then
		--LLTODO:个人存挡结果处理
		PlayerCenterReqSelfInfo_OnResults();
	elseif getglobal("RoomFrame"):IsShown() then
		--房间
		RespRoomSearchMapsByUin();
	else
		MiniWorksFrameSearch_OnResultsPulled();
	end
end

function GetSearchedMapByOwid(owid)
	for i = 1, #(mapservice.searchedMaps) do
		local map = mapservice.searchedMaps[i];
		if map.owid == owid then
			return map;
		end
	end
	return nil;
end

function GetSearchedMapIndexByOwid(owid)
	for i = 1, #(mapservice.searchedMaps) do
		local map = mapservice.searchedMaps[i];
		if map.owid == owid then
			return i;
		end
	end
	return -1;
end

--专题列表
function ReqTopicList()

	if not CheckUin() then
		return;
	end

	Log("ReqTopicList");

	if not mapservice.topicsPulled then
		mapservice.topics = {};

		getglobal("LoadLoopFrame"):Show();
		WWW_file_map_topic();
	else
		MiniWorksFrameThemeList_OnThemeListPulled();
	end
end

function RespTopicList(ret)
	getglobal("LoadLoopFrame"):Hide();

	if CheckHttpRpcRet(ret)==false then
		return;
	end

	Log("RespTopicList");

	if ret.urls then
		SetMapServers(ret.urls);
	end

	mapservice.topicsPulled = true;

	for i = 1, #(ret) do
		local src = ret[i];

		local topic = CreateTopicInfoFromHttpResp(src);

		table.insert(mapservice.topics, topic);
	end

	MiniWorksFrameThemeList_OnThemeListPulled();	
end

--专题区
function ReqTopicMaps(topic)
	Log("ReqTopicMaps");
	ReqMapInfo(topic.map_owids, RespTopicMaps, topic);
end

function RespTopicMaps(maps, topic)
	getglobal("LoadLoopFrame"):Hide();

	Log("RespTopicMaps");

	topic.maps = maps;

	MiniWorksFrameThemeList_OnThemeMapsPulled();
end

--QQ大厅
function RespCollectQQModMapsTable(owid_str)
	Log("RespCollectQQModMapsTable");

	local owids = safe_string2table(owid_str);
	var_dump(owids);

	ReqMapInfo(owids, RespQQModMaps);
end

function RespQQModMaps(maps)
	Log("RespQQModMaps #maps="..#maps);

	for i, map in ipairs(maps) do
		Log("checking map:");
		PrintMapInfo(map);

		if DownloadMap(map, {isqqmap=true}) == false then
			return;
		end
	end
end

--GM命令
function SetMapChosen(map, ischosen)
	if CSOWorld:isGmCommandsEnabled() then
		Log("SetMapChosen: owid="..map.owid.."  ischosen="..tostring(ischosen));
		if map.from_tdr then
			ShowGameTips("Error! old map", 5);
			return;
		end
		if ischosen then
			ShowGameTips("Set Map Chosen", 5);
		else
			ShowGameTips("Cancel Map Chosen", 5);
		end
		CSOWorld:reqSetMapChosen(map.owid, ischosen);
	end
end

function SetMapBlack(map, isblack)
	if CSOWorld:isGmCommandsEnabled() then
		Log("SetMapBlack: owid="..map.owid.."  isblack="..tostring(isblack));
		if map.from_tdr then
			ShowGameTips("Error! old map", 5);
			return;
		end
		if isblack then
			ShowGameTips("Set Map Black", 5);
		else
			ShowGameTips("Cancel Map Black", 5);
		end
		CSOWorld:reqSetMapBlack(map.owid, isblack);
	end
end

--同步我的地图
function ReqSyncWorldListFromServer(uin)

	Log("ReqSyncWorldListFromServer uin = "..uin);

	--重新获得key
	reset_login_sign();

	local uu_ = tonumber(uin) or 0
	if  uu_ < 1000 or uu_ >= ns_const.__INT32__ then
		--ShowGameTips(GetS(6351), 3);        --输入的迷你号有误
		return false;
	end	

	local url = mapservice.getserver().."/miniw/map/?act=search_user_maps&op_uin="..uin;
	url = UrlAddAuth(url);
	ns_http.func.rpc(url, RespSyncWorldListFromServer, uin, nil, true);

	return true;
end

function RespSyncWorldListFromServer(ret, uin)
	if CheckHttpRpcRet(ret, true)==false then
		CSOWorld:onSyncMyWorldFromServerFinish();
		return;
	end

	Log("RespSyncWorldListFromServer");
	
	if ret.urls then
		SetMapServers(ret.urls);
	end

	if ret.map_info_list then
		for owid, src in pairs(ret.map_info_list) do

			local map = CreateMapInfoFromHttpResp(src, src.push_comments, src.push_up3);
			map.owid = owid;

			UpdateMapInfoFromHttpRespComment(map, src.comment);

			PrintMapInfo(map);

			CSOWorld:onSyncMyWorldFromServer(map);
		end
	end

	CSOWorld:onSyncMyWorldFromServerFinish();
end

---------------------------------------------- 材质包 --------------------------------------------------

--材质包列表
function ReqMaterialMods()
	Log("ReqMaterialMods");	
	if mapservice.materialmodsPulled then
		RespMaterialMods(ns_data.server_plugin);
	else
		getglobal("LoadLoopFrame"):Show();
		WWW_file_plugin();
	end
end

function RespMaterialMods(data)
	getglobal("LoadLoopFrame"):Hide();

	print("kekeke RespMaterialMods")
	print("kekeke RespMaterialMods", data)
	Log("RespMaterialMods");
	var_dump(data);

	if data and data.apk_packs then
		mapservice.materialmodsPulled = true;

		mapservice.materialmods = {};

		local t_prefix = {"", "en_", "tw_", "tha_", "esn_", "ptb_", "fra_", "jpn_", "ara_",
							  "kor_","vie_","rus_","tur_", "ita_","ger_", "ind_" }
		for i = 1, #data.apk_packs do
			local raw = data.apk_packs[i];

			local mod;
			local lang = get_game_lang()+1;
			local prefix = t_prefix[lang];

			if  prefix and #prefix > 0 then
				--先本国 再英文 再中文
				if  not raw[prefix.."name"] then
					prefix = "en_"
					if  not raw[prefix.."name"] then
						prefix = ""
					end
				end
			else
				if  get_game_lang() > 0 then
					prefix = "en_"   --国外默认为英文
				else
					prefix = ""      --国内默认中文
				end
			end

			--print("kekeke lang", lang);

			mod = {
				uuid = raw.uuid or "",
				author_uin = tonumber(raw.uin) or 0,

				author_name = raw[prefix.."author"] or "",

				name = raw[prefix.."name"] or "",

				desc = raw[prefix.."desc"] or "",

				thumb_url = raw.pic or "",
				download_count = 0,  --TODO
				cost_item_id = 0,
				cost_item_num = 0,
			};

			if raw.price then
				mod.cost_item_id = raw.price.id;
				mod.cost_item_num = raw.price.num;
			end

			table.insert(mapservice.materialmods, mod);
		end
	end

	MiniWorksFrameMaterial_OnMaterialModsPulled();

	ReqUnlockedMaterialMods();
end

--查询材质包是否解锁
function ReqUnlockedMaterialMods()
	Log("ReqUnlockedMaterialMods");

	if not mapservice.unlockedModsPulling then
		mapservice.unlockedModsPulling = true;
		mapservice.unlockedModsPulled = false;
		mapservice.unlockedModUuids = {};

		mapservice.unlockedModsWaitingUuids = {};
		for i = 1, #mapservice.materialmods do
			local mod = mapservice.materialmods[i];
			table.insert(mapservice.unlockedModsWaitingUuids, mod.uuid);
		end

		var_dump(mapservice.unlockedModsWaitingUuids);

		ReqPullNextUnlockedMatMod();
	end
end

function ReqPullNextUnlockedMatMod()
	Log("ReqPullNextUnlockedMatMod");

	if #mapservice.unlockedModsWaitingUuids == 0 then
		RespUnlockedMaterialMods();
		return;
	end

	local uuid = mapservice.unlockedModsWaitingUuids[1];
	table.remove(mapservice.unlockedModsWaitingUuids, 1);

	Log("uuid = "..uuid);

	local url = g_http_root_map .. 'miniw/profile?act=CheckMatUnlock'..
					'&uuid='..uuid..'&'..http_getS1Map();
	url = url_addParams(url)
	--Log(url);
	getglobal("LoadLoopFrame"):Show();
	ns_http.func.rpc_string_raw(url, RespPullNextUnlockedMatMod, uuid);
end

function RespPullNextUnlockedMatMod(retstr, uuid)
	getglobal("LoadLoopFrame"):Hide();

	Log("RespPullNextUnlockedMatMod");
	Log("retstr = "..tostring(retstr));
	Log("uuid = "..tostring(uuid));

	if retstr and tonumber(retstr)==1 then
		mapservice.unlockedModUuids[uuid] = true;
	else
		mapservice.unlockedModUuids[uuid] = false;
	end

	ReqPullNextUnlockedMatMod();
end

function RespUnlockedMaterialMods()
	Log("RespUnlockedMaterialMods");
	mapservice.unlockedModsPulled = true;
	MiniWorksFrameMaterial_OnUnlockStateUpdated();
end

--解锁材质包
function ReqUnlockMaterialMod(mod)
	Log("ReqUnlockMaterialMod "..mod.uuid);

	if not mapservice.unlockingMaterialMods then
		mapservice.unlockingMaterialMods = true;

		local url = g_http_root_map .. 'miniw/profile?act=unlock'..
						'&tp=unlock_mat'..'&uuid='..mod.uuid..'&'..http_getS1Map();
		
		url = url_addParams(url)		
		--Log(url);

		getglobal("LoadLoopFrame"):Show();
		ns_http.func.rpc_string_raw(url, RespUnlockMaterialMod, mod);
	end
end

function RespUnlockMaterialMod(retstr, mod)
	mapservice.unlockingMaterialMods = false;
	getglobal("LoadLoopFrame"):Hide();

	Log("RespUnlockMaterialMod");

	if retstr and string.find(retstr, 'ok') then
		ShowGameTips(GetS(4773), 3);
	else
		ShowGameTips(GetS(4774), 3);
	end

	ReqGetMaterialModUnlocked(mod.uuid, function()
		MiniWorksFrameMaterial_OnUnlockStateUpdated();
	end)
end

--查询是否已解锁
function ReqGetMaterialModUnlocked(uuid, callback, userdata)
	Log("ReqGetMaterialModUnlocked "..uuid);

	local url = g_http_root_map .. 'miniw/profile?act=CheckMatUnlock'..
					'&uuid='..uuid..'&'..http_getS1Map();

	url = url_addParams(url)
	--Log(url);

	getglobal("LoadLoopFrame"):Show();
	ns_http.func.rpc_string_raw(url, RespGetMaterialModUnlocked, {uuid=uuid, callback=callback, userdata=userdata});
end

function RespGetMaterialModUnlocked(retstr, data)
	getglobal("LoadLoopFrame"):Hide();

	Log("RespGetMaterialModUnlocked "..data.uuid);
	Log(retstr);

	if retstr and tonumber(retstr)==1 then
		mapservice.unlockedModUuids[data.uuid] = true;
		data.callback(true, data.userdata);
	else
		mapservice.unlockedModUuids[data.uuid] = true;
		data.callback(true, data.userdata);
	end
end

-----------------------------------------------------------------------------------------------------------

--通用的批量获取地图信息接口
--version: {'select'}, {'normal'}, {'select,normal'}, {'normal,select'}
--isExpert true：拉取评测过这张图的鉴赏家相关的信息
function ReqMapInfo(owids, callback, userdata, version, isExpert)

	Log("ReqMapInfo");

	local data = 
	{
		owids = owids,
		callback = callback,
		userdata = userdata,
		maps = {},
		version = version or {'select'},
	};

	local owids_str = "";
	for i = 1, #owids do

		local owid = owids[i];

		if mapservice.mapInfoCache[owid] ~= nil then  --load from cache
			local map = mapservice.mapInfoCache[owid];
			table.insert(data.maps, map);

		else  --load from http
			if #owids_str > 0 then
				owids_str = owids_str.."-";
			end
			owids_str = owids_str..owid;
		end
	end

	if #owids_str > 0 then
		local url = mapservice.getserver().."/miniw/map/?act=get_map_list_info&fn_list="..owids_str;
		if isExpert then
			url = url.."&expert=1";
		end
		url = UrlAddAuth(url);
		if ClientMgr:isPureServer() == false then
		getglobal("LoadLoopFrame"):Show();
		end
		ns_http.func.rpc(url, RespMapInfo, data, nil, true);
	else
		data.maps = ReorderMapsByOwids(data.owids, data.maps);
		data.callback(data.maps, userdata);
	end
end

function RespMapInfo(ret, data)
	if ClientMgr:isPureServer() == false then
	getglobal("LoadLoopFrame"):Hide();
	end

	Log("RespMapInfo");
	
	if CheckHttpRpcRet(ret)==true then
	
		var_dump( ret );
		Log("RespMapInfo data");
	
		for owid, src in pairs(ret) do

			local servermap = nil;

			for i,v in ipairs(data.version) do
				if v=='select' then
					servermap = src.select;
				elseif v=='normal' then
					servermap = src.normal;
				end
				if servermap then break end
			end

			if servermap then
				local map = CreateMapInfoFromHttpResp(servermap, src.push_comments, src.push_up3);
				map.owid = owid;

				UpdateMapInfoFromHttpRespComment(map, src.comment);

				if src.select then
					map.display_rank = src.select.rank;
				end

				table.insert(data.maps, map);

				mapservice.mapInfoCache[map.owid] = map;
			end
		end
	end

	var_dump( data );
	data.maps = ReorderMapsByOwids(data.owids, data.maps);
	data.callback(data.maps, data.userdata);
end

function ReorderMapsByOwids(owid_list, map_list)
	local maps = {};
	for i = 1, #owid_list do
		local owid = owid_list[i];
		for j = 1, #map_list do
			local map = map_list[j];
			-- if tonumber(map.owid) == tonumber(owid) then
			-- 	table.insert(maps, map);
			-- 	break;
			-- end
			if wid_compare(map.owid, owid) then
				table.insert(maps, map);
				break;
			end
		end
	end
	return maps;
end

--通用的缩略图下载接口
local thumbnail_taskid = 1;
function DownloadThumbnail(url_list, cache_file_path, ui_obj_name, check_md5, delay)

	if  cache_file_path and string.endswith(cache_file_path, ".png") then
		cache_file_path = cache_file_path.."_";  --abc.png->abc.png_
	end

	if url_list==nil or #(url_list)==0 or cache_file_path==nil or cache_file_path=="" then
		Log("DownloadThumbnail error: invalid params");
		return;
	end

	local obj = {
		taskid = thumbnail_taskid,
		file_path = cache_file_path,
		check_md5 = check_md5,
		url_list = url_list,
		url_index = 1,
		ui_obj_names = {ui_obj_name},
		delay = delay or 0.2,
	};

	thumbnail_taskid = thumbnail_taskid + 1;

	Log("DownloadThumbnail ["..obj.taskid.."] "..cache_file_path.." -> "..ui_obj_name);

	local downloading_obj = GetDownloadingThumbnailInfo(obj.file_path);

	if downloading_obj==nil then  --not downloading

		if gFunc_isStdioFileExist(obj.file_path) then
			Log("thumbnail ["..obj.taskid.."] load from cache file");
			local path2 = iif(ClientMgr:getPlatform()==PLATFORM_WIN32, obj.file_path, obj.file_path);
			getglobal(ui_obj_name):SetTexture(path2);

		else
			Log("thumbnail ["..obj.taskid.."] add to download queue");
			
			table.insert(mapservice.waitDownloadThumbnails, obj);

			if mapservice.curDownloadingThumbnail == nil then
				DownloadNextThumbnail();
			end
		end

	else  --already downloading
		Log("thumbnail ["..obj.taskid.."] already downloading ["..downloading_obj.taskid.."]");
		table.insert(downloading_obj.ui_obj_names, ui_obj_name);
	end
end

-- "http://xxxxxx:8080/miniw/ma/1115.png" -> "miniw_ma_1115.png"
function GetCacheFileNameFromUrl(url)
	local p1,p2 = url:find('//');
	if p1 then
		local q1 = url:find('/', p2 + 1);
		if q1 then
			return url:sub(q1 + 1):gsub('/', '_');
		end
	end
	return "";
end

function GetDownloadingThumbnailInfo(file_path)
	for i = 1, #(mapservice.waitDownloadThumbnails) do
		local obj = mapservice.waitDownloadThumbnails[i];
		if obj.file_path == file_path then
			return obj;
		end
	end
	return nil;
end

function DownloadNextThumbnail()
	--Log("DownloadNextThumbnail");

	if mapservice.curDownloadingThumbnail == nil then
		for i = 1, #(mapservice.waitDownloadThumbnails) do

			local obj = mapservice.waitDownloadThumbnails[i];

			if obj.url_index <= #(obj.url_list) then  -- Start download

				mapservice.curDownloadingThumbnail = obj;

				if obj.delay==nil or obj.delay<=0.01 then
					mapservice.curDownloadingCountdown = nil;
					ReqDownloadCurThumbnail();
				else
					mapservice.curDownloadingCountdown = obj.delay;
				end

				break;

			else  -- Download failed
				Log("thumbnail ["..obj.taskid.."] failed, all urls tried");
				table.remove(mapservice.waitDownloadThumbnails, i);
				i = i - 1;
			end
		end
	end
end

function ReqDownloadCurThumbnail()
	--Log("ReqDownloadCurThumbnail");

	if mapservice.curDownloadingThumbnail ~= nil then
		local obj = mapservice.curDownloadingThumbnail;

		Log("thumbnail ["..obj.taskid.."] start download");

		local download_url = obj.url_list[obj.url_index];

		
		
		ns_http.func.downloadFile(download_url, obj.file_path, obj.check_md5, RespDownloadThumbnail, obj);
	end
end

function RespDownloadThumbnail(obj, errcode)
	
	Log("thumbnail ["..obj.taskid.."] download finish. errcode=".. (errcode or 'nil') );

	local taskindex = -1;

	for i = 1, #(mapservice.waitDownloadThumbnails) do
		if mapservice.waitDownloadThumbnails[i].file_path == obj.file_path then
			taskindex = i;
			break;
		end
	end

	if taskindex >= 1 then
		if errcode==0 and gFunc_isStdioFileExist(obj.file_path) then  --succeed			
			--Log("thumbnail ["..obj.taskid.."] succeeded");
			for i = 1, #(obj.ui_obj_names) do
				local ui_obj_name = obj.ui_obj_names[i];
				local path2 = iif(ClientMgr:getPlatform()==PLATFORM_WIN32, obj.file_path, obj.file_path);
				getglobal(ui_obj_name):SetTexture(path2);
			end
		else  --failed
			Log("thumbnail ["..obj.taskid.."] failed, file not exist");
			obj.url_index = obj.url_index + 1;  --try next server
		end

		table.remove(mapservice.waitDownloadThumbnails, taskindex);
	end

	mapservice.curDownloadingThumbnail = nil;
	mapservice.curDownloadingCountdown = nil;
	DownloadNextThumbnail();
end

function CancelAllDownloadingThumbnails()
	Log("CancelAllDownloadingThumbnails()");
	mapservice.waitDownloadThumbnails = {};
	mapservice.curDownloadingThumbnail = nil;
end

function UpdateThumbnailDownload(deltatime)
	if mapservice.curDownloadingThumbnail and mapservice.curDownloadingCountdown then

		mapservice.curDownloadingCountdown = mapservice.curDownloadingCountdown - deltatime;
		if mapservice.curDownloadingCountdown <= 0 then
			mapservice.curDownloadingCountdown = nil;
			ReqDownloadCurThumbnail();
		end
	end
end

--
-- utils
--
function CreateMapInfoFromHttpResp(src, push_comments, push_up3)
	local map = MapInfoHttp();

	map.owid = tonumber(src.wid) or 0;

	map.size = tonumber(src.size) or 0;
	map.from_tdr = false;
	map.rank = tonumber(src.rank) or 0;  --地图工坊状态：0=已上传 1=已投稿 2=已精选 3=已推荐
	map.client_ver = tonumber(src.ver) or 0;

	map.display_rank = map.rank or 0;  --用于显示的地图工坊状态
	
	map.name = src.name or "";
	map.memo = src.memo or "";
	map.worldtype = tonumber(src.worldtype) or 0;
	map.label = tonumber(src.label) or 1;
	map.open = tonumber(src.open) or 0;
	map.download_count = tonumber(src.download_count) or 0;
	map.star = tonumber(src.score) or 30;  --服务器端score是0~50之间的整数，没人评论时服务器返回nil要显示成3分
	map.star = map.star / 10;
	map.share_version = tonumber(src.share_version) or 0;
	map.have_mod = tonumber(src.have_mod) or 0;
	map.activityId = tonumber(src.special) or -1;

	map.author_name = src.uin_name or "";
	
	--map.author_uin = tonumber(src.uin) or 0;
	map.author_uin =  tonumber(src.author_uin) or tonumber(src.uin) or 0;  --优先取原始作者
	
	map.author_icon = tonumber(src.uin_icon) or 0;
	map.author_vip = tonumber(src.vip) or 0;

	map.create_time = tonumber(src.create_time) or 0;
	map.week_download_count = tonumber(src.week_download_count) or 0;
	map.last_upload_time = tonumber(src.last_time) or 0;
	map.upload_count = tonumber(src.update_count) or 0;

	map.download_dir = src.dir or "";
	map.download_node = tonumber(src.node) or 0;
	map.download_md5 = src.md5 or "";
	map.download_thumb_md5 = src.thumb_md5 or "";
	map.push_comments = push_comments or {};
	map.push_up3 = push_up3 or 0;	
	map.canrecord = src.canrecord or 0;
	map.record_original_uin = src.record_original_uin or 0;

	--LLTODO:评论数
	map.comment_num = 0;
	if src.stars then
		for i = 1, 5 do
			map.comment_num = map.comment_num + (src.stars[i] or 0);
		end
	end

	--LLTODO:当前地图正在玩的人数
	map.play_cc = tonumber(src.play_cc) or 0;
	
	return map;
end

function CreateMapInfoFromTdrResp(wdesc)  --see struct WorldDesc in C++
	if wdesc == nil then return end
	local map = MapInfoHttp();
	
	map.owid = wdesc.worldid;
	map.size = wdesc.fileSize;
	map.from_tdr = true;
	map.rank = 0;  --地图工坊状态：0=已上传 1=已投稿 2=已精选 3=已推荐
	map.client_ver = ClientMgr:clientVersionFromStr(wdesc.ownerCltVer);
	
	map.display_rank = map.rank;  --用于显示的地图工坊状态

	map.name = wdesc.worldname;
	map.memo = wdesc.memo;
	map.worldtype = wdesc.worldtype;
	map.label = wdesc.gameLabel;
	map.open = wdesc.open;
	map.download_count = wdesc.downloadNum;
	map.star = wdesc.creditfloat;
	map.share_version = wdesc.shareVersion;
	map.have_mod = 0;
	map.activityId = -1;

	map.author_name = wdesc.realNickName;
	map.author_uin = wdesc.realowneruin;
	map.author_icon = wdesc.realModel;
	map.author_vip = wdesc.credit;

	map.create_time = wdesc.createtime;
	map.week_download_count = 0;
	map.last_upload_time = wdesc.shareVersion;
	map.upload_count = 1;

	map.download_dir = "";
	map.download_node = 0;
	map.download_md5 = "";
	map.download_thumb_md5 = "";

	map.push_up1 = 0;	--邀请鉴赏家评测的人数

	return map;
end

function UpdateMapInfoFromHttpRespComment(map, comment)
	
	if map == nil then
		return nil;
	end

	if comment == nil then
		return map;
	end

	map.download_count = tonumber(comment.download_count) or 0;
	map.push_up1 = tonumber(comment.push_up1) or 0;	--邀请鉴赏家评测的人数
	map.push_up3 = tonumber(comment.push_up3) or 0;	--鉴赏家推荐的人数

	return map;
end

function CreateWorldDescFromMap(map)
	local wdesc = WorldDesc();

	local from_http;
	if map.from_tdr then
		from_http = 0;
	else
		from_http = 1;
	end

	wdesc.worldid = map.owid;
	wdesc.fromowid = map.owid;

	wdesc.fileSize = map.size;
	wdesc.ownerIconFrame = from_http;
	wdesc.ownerIconParts = map.display_rank or 0;  --地图工坊状态 仅用于显示
	
	wdesc.worldname = map.name;
	wdesc.memo = map.memo;
	wdesc.worldtype = map.worldtype;
	wdesc.gameLabel = map.label;
	wdesc.open = map.open;
	wdesc.downloadNum = map.download_count;
	wdesc.creditfloat = map.star;
	wdesc.shareVersion = map.share_version;

	wdesc.realNickName = map.author_name;
	wdesc.realowneruin = map.author_uin;
	wdesc.realModel = map.author_icon;
	wdesc.credit = map.author_vip;

	changeAbroadRealowneruin(wdesc)   	--转换uin 海外代理
	return wdesc;
end

function CreateTopicInfoFromHttpResp(src)
	local topic = {
		id = src.id or -1,
		title = src.title or "",
		txt_big = src.txt1 or "",
		txt_small = src.txt2 or "",
		pic_big = src.pic1,
		pic_small = src.pic2,
		map_owids = src.map_list,
		maps = {},

		--LLDO:专题红点相关.
		red_version = src.red_version or 0,

	};

	--每天都显示一次红点
	if  topic.red_version == "everyday" then
		topic.red_version = tonumber( os.date( "%Y%m%d", getServerNow() ) )
		Log("red_version=" .. topic.red_version )
	end

	return topic;
end

function OwidRander(owid_list)

	local rander = {
		all = owid_list,
		notused = {},
		used = {},
	};
	rander.__index = rander;
	rander.reset = function(self)
		self.used = {};
		self.notused = {};
		for i = 1, #self.all do
			table.insert(self.notused, self.all[i]);
		end
	end
	rander.get_next = function(self, num)
		if #self.notused == 0 then
			self:reset();
		end
		local owids = {};
		for i = 1, num do
			if #self.notused == 0 then
				break;
			end

			local index = math.random(1, #self.notused);
			local owid = self.notused[index];
			table.remove(self.notused, index);

			table.insert(self.used, owid);

			table.insert(owids, owid);
		end

		return owids;
	end

	rander:reset();

	return rander;
end


function UrlAddAuth(url)
	local uin_ = AccountManager:getUin();
	return url .. "&" .. http_getS1Map();   --uin will be added in ns_http.func.rpc
end


function  UrlAddAuthAct(url, act_)
	return url .. "&" .. http_getS2Act( act_ );   --rpc for recommend
end


function CheckHttpRpcRet(ret, nogametips)
	if type(ret) == 'table' then
		return true;
	elseif ret == nil then
		if not nogametips  and ClientMgr:isPureServer() == false then
			ShowGameTips(GetS(282), 3);
		end
		return false;
	else
		Log("http rpc return format error");
		return false;
	end
end

--in: server_url="http://map%d.mini1.cn/map/", node=3
--out: "http://map3.mini1.cn/map/"
function ServerUrlReplaceNode(server_url, node)
	return string.gsub(server_url, "%%d", tostring(node));
end

function PrintMapInfo(map)

	if map==nil then
		Log(" map = nil");
		return;
	end

	Log(" map = { owid="..tostring(map.owid).." author="..tostring(map.author_uin).." activityId="..tostring(map.activityId).." }");

--	Log("map = {");

--	Log("  owid = '"..tostring(map.owid).."'");
--	Log("  size = '"..tostring(map.size).."'");
--	Log("  from_tdr = '"..tostring(map.from_tdr).."'");
--	Log("  rank = '"..tostring(map.rank).."'");
--	Log("  client_ver = '"..tostring(map.client_ver).."'");
	
--	Log("  name = '"..tostring(map.name).."'");
--	Log("  memo = '"..tostring(map.memo).."'");
--	Log("  worldtype = '"..tostring(map.worldtype).."'");
--	Log("  label = '"..tostring(map.label).."'");
--	Log("  open = '"..tostring(map.open).."'");
--	Log("  download_count = '"..tostring(map.download_count).."'");
--	Log("  star = '"..tostring(map.star).."'");
--	Log("  share_version = '"..tostring(map.share_version).."'");
--	Log("  have_mod = '"..tostring(map.have_mod).."'");

--	Log("  author_name = '"..tostring(map.author_name).."'");
--	Log("  author_uin = '"..tostring(map.author_uin).."'");
--	Log("  author_icon = '"..tostring(map.author_icon).."'");
--	Log("  author_vip = '"..tostring(map.author_vip).."'");
--
--	Log("  create_time = '"..tostring(map.create_time).."'");
--	Log("  week_download_count = '"..tostring(map.week_download_count).."'");
--	Log("  last_upload_time = '"..tostring(map.last_upload_time).."'");
--	Log("  upload_count = '"..tostring(map.upload_count).."'");
--
--	Log("  download_dir = '"..tostring(map.download_dir).."'");
--	Log("  download_node = '"..tostring(map.download_node).."'");
--	Log("  download_md5 = '"..tostring(map.download_md5).."'");
--	Log("  download_thumb_md5 = '"..tostring(map.download_thumb_md5).."'");

	Log("}");
end

function NoticeSeverConnoisseurFQAFinish()
	getglobal("LoadLoopFrame"):Show();
	local url = mapservice.getserver().."miniw/map/?act=expert_action&op=fqa_ok";
	url = UrlAddAuth(url);
	Log("  url = "..url);

	mapservice.pullingMainSpecialMaps = true;
	getglobal("LoadLoopFrame"):Show();
	ns_http.func.rpc(url, RespNoticeSeverConnoisseurFQAFinish, nil, nil, true);
end

function RespNoticeSeverConnoisseurFQAFinish(data)
	print("kekeke RespNoticeSeverConnoisseurFQAFinish", data);
	getglobal("LoadLoopFrame"):Hide();
	if data.ret == 0 then
		getglobal("ConnoisseurTestPassFrame"):Show();
		ns_data.self_profile.expert.stat = 2;
	elseif data.ret == 1 then
		if data.msg == 'no_invite' then
			ShowGameTips(GetS(1279), 3);
		end
	end
end

function EncodeFromWid(id)
	return tonumber(id) - 20150320;
end

function DecodeFromWid(id)
	return tonumber(id) + 20150320;
end

function RemoveRecordMapList(DeleteMapFormWid)
	Log("RemoveRecordMapList:"..DeleteMapFormWid);

	local recorded, t = CheckRecordedFromWidByUin(AccountManager:getUin());
	print("kekeke RemoveRecordMapList", recorded, t);
	if recorded and t then
		for i=1, #(t.map_time) do
			local id = DecodeFromWid(t.map_time[i]);
			print("kekeke id:", id);
			if id == tonumber(DeleteMapFormWid) then
				table.remove(t.map_time, i);
				SaveMapFromWidFile();
				return;
			end
		end
	end
end

function chkArrayValue(tab, val)
	for i=1,#tab do
      if tab[i] == val then 
         return true
      end
	end
	return false		
end


function CheckRecordedFromWidByUin(uin)
	if next(mapservice.mapFromWidList) == nil then
		local file_ = "data/play_map_time.plist";
		local s_ = gFunc_readTxtFile( file_ );
		if s_ == "" then return false; end

		mapservice.mapFromWidList = JSON:decode(s_);
	else
		local file_ = "data/play_map_time.plist";
		local s_ = gFunc_readTxtFile( file_ );
		if s_ == "" then return false; end
		local stempMapFromFilstList =  JSON:decode(s_);
		print("kekeke mapservice.mapFromWidList begin:", mapservice.mapFromWidList);
		print("kekeke stempMapFromFilstList:", stempMapFromFilstList);
		local bhasinserted = false 
		for i=1, #(stempMapFromFilstList) do
			for j=1, #(mapservice.mapFromWidList) do
				if tostring(stempMapFromFilstList[i].uin) == tostring(mapservice.mapFromWidList[j].uin) then
					for k=1, #(stempMapFromFilstList[i].map_time) do 
						if chkArrayValue(mapservice.mapFromWidList[j].map_time,tostring(stempMapFromFilstList[i].map_time[k])) == false then
							table.insert(mapservice.mapFromWidList[j].map_time, tostring(stempMapFromFilstList[i].map_time[k]))
						end 
					end 
					bhasinserted = true
				end 
			end
			if bhasinserted == false then 
				table.insert(mapservice.mapFromWidList, {uin=tostring(stempMapFromFilstList[i].uin), map_time=stempMapFromFilstList[i].map_time})
			end 
		end 
		print("kekeke mapservice.mapFromWidList end:", mapservice.mapFromWidList);
	end   

	for i=1, #(mapservice.mapFromWidList) do
		if uin ~= 0 and tostring(mapservice.mapFromWidList[i].uin) == tostring(uin) then
			return true, mapservice.mapFromWidList[i];
		end
	end

	return false;
end

function SaveMapFromWidFile()
	local file_ = "data/play_map_time.plist";

	local jsonStr = JSON:encode(mapservice.mapFromWidList);
	gFunc_writeTxtFile(file_, jsonStr);
	print("kekeke SaveMapFromWidFile:", mapservice.mapFromWidList);
end
