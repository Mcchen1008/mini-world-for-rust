
---------全局配置和变量---------

ns_const = {
	__INT32__   = 2147483648,  --2^31
	__UINT32__  = 4294967296,  --2^32	
};


--全局变量
ns_data = {
	cf_md5s = {};    --md5汇总

	-- topic
	server_map_topic     = {};
	server_map_homepage  = {};
	server_plugin        = {};

	mods_1000            = {};  --官方制作的mods部件
	
	self_profile           = nil;   --自己的profile
	player_map_prefs       = nil;
	prize_comment_history  = nil;

	needRefreshMarketActivityUI = false;
};


g_download_root  = "data/http/ma/";      --下载目录
g_photo_root     = "data/http/photo/";   --上传文件目录


g_http_root      = "";    --ma服
g_http_root_map  = "";    --map服
g_http_root_mail = "";    --mail服


g_server_interval  = 0;     --客户端与服务器的时间差
g_client_start     = 0;     --客户端打开时间

G_Battle_UI = {
	leftTitle 		= {text="", uiName="BattleEndFrameLeftTitle"},			--第1
	rightTitle 		= {text="", uiName="BattleEndFrameRightTitle"},			--/40
	leftDesc 		= {text="", uiName="BattleEndFrameLeftDesc"},			--大吉大利，我是第一
	leftLittleDesc 	= {text="", uiName="BattleEndFrameLeftLittleDesc"},		--排名1
	rightLittleDesc = {text="", uiName="BattleEndFrameRightLittleDesc"},	--战胜4
	battleBtn 		= {isShow=true, uiName="BattleBtn"},					--比分导航栏面板
	result 			= {isShow=true, uiName="BattleEndFrameResult"},			--结果
	resultBkg 		= {isShow=true, uiName="BattleEndFrameResultBkg"},		--结果底板
	reopen	 		= {isShow=true, uiName="BattleEndFrameReopen"},		--再来一局按钮
};


function InitServerUrls()
	Log("InitServerUrls");

	g_http_root = CSMgr:getHttpServer();
	Log("g_http_root = "..g_http_root);

	g_http_root_map = CSMgr:getHttpMapServer();
	Log("g_http_root_map = "..g_http_root_map);

	g_http_root_mail = CSMgr:getHttpMailServer();
	Log("g_http_root_mail = "..g_http_root_mail);
end



--获得环境
function get_game_env()
	return ClientMgr:getGameData("game_env");
end

--设置环境
function set_game_env(e_)
	ClientMgr:setGameData( "game_env", e_ )
end


--获得同步到服务器的时间---------------
function  getServerNow()
	return  os.time() - g_server_interval;
end


--  inter=200 = ( server=1000 = cl=1200 )
function  setServerNow( time_ )
	g_server_interval =  os.time() - time_;

	if  g_client_start == 0 then
		g_client_start = getServerNow();
	end
end


--获得语言
function get_game_lang()
	return ClientMgr:getGameData("lang");
end


--海外版UIN大于1亿转换 1000001234 -> 1234
function  getShortUin( uin_ )
	if  not isAbroadEvn() then
		return uin_;
	end

	if  uin_ then
		local uin = tonumber(uin_);
		if  uin and uin > 1000000000 then
			return  uin - 1000000000;
		end
	end
	return uin_;
end


--海外版UIN大于1亿转换 1234 -> 1000001234
function  getLongUin( uin_ )
	if  not isAbroadEvn() then
		return uin_;
	end

	if  uin_ then
		local uin = tonumber(uin_);
		if  uin and uin < 1000000000 then
			return  uin + 1000000000;
		end
	end
	return uin_;
end


--下载advert和ma_config的时候，是否需要增加_debug后缀
function  getDebugString()
	local env_ = get_game_env();
	if  env_ == 1 or env_ == 11 then
		return "_debug";
	elseif env_ == 2 or env_ == 12 then
		return "_test2";
	else
		return "";
	end
end


--根据传入的lua短名字，按环境和语言获得全称
function  getLuaConfigName( name_ )
	return  name_ .. getDebugString() .. ".lua"
end


--获得海外目录字符串
function  getForeignDirString()
	local env_ = get_game_env();
	if  env_ >= 10 then
		return "foreign/";
	else
		return "";
	end
end


--获得下载地址和下载存放位置
function   getLuaConfigFileInfo( name_ )
	Log( "call getLuaConfigFileInfo=" .. name_ );
	local  file_name_ = g_http_root .. "miniw/" .. getForeignDirString().. "ma/" .. getLuaConfigName(name_);    --下载url地址
	local  download_  = g_download_root                                          .. getLuaConfigName(name_);    --存储地址
	--Log( file_name_ );
	--Log( download_ );
	return file_name_, download_;
end


--是否是海外版本 海外环境=10 11 12
function  isAbroadEvn()
	if  get_game_env() >= 10 then
		return true
	else
		return false
	end
end


--海外版本 将国内的精选地图的realowneruin换成1000001002
function changeAbroadRealowneruin(wdesc)
	if  isAbroadEvn() and wdesc.realowneruin < 1000000000 then
		wdesc.realowneruin = 1000001002;
	end
end


--按语言重新设置字符串  table.title_1  table.title_2  table.title table.ttile_x
function  resetLangText( t, txt_name )
	local lang_now = get_game_lang();

	if  isAbroadEvn() then
	
		if  txt_name == 'txt' then
			Log("resetLangText ====================")
			var_dump( t )
		end
	
		local key_ = txt_name
		if  lang_now > 0 then
			key_ = txt_name .. "_" .. lang_now;
		end

		if  t[ key_ ] then
			--先取对应语言
			t[txt_name] = t[ key_ ];               --title_15
		elseif t[ txt_name .. "_x" ] then
			--再取_x默认
			t[txt_name] = t[ txt_name .. "_x" ];   --title_x
		elseif t[ txt_name .. "_1" ] then
			--最后取英语
			t[txt_name] = t[ txt_name .. "_1" ];   --title_1
		else
			--清理掉
			if  txt_name == 'title' then
				t[txt_name] = nil;                 --只有title才清理
			end
		end

	else
		if  lang_now > 0 then
			local lang_ = txt_name .. "_" .. lang_now;
			if  t[ lang_ ] then
				t[txt_name] = t[ lang_ ];
			end
		end
	end
end

----------------------------------------------------------
--进行全局跳转
function global_jump_ui( ui_id, params, string_code )

	if  g_debug_ui == true then
		do return end;
	end

	if  g_jump_ui_switch[ui_id] then
		g_jump_ui_switch[ui_id]( params, string_code );
	else
		if  ui_id > 100 and ui_id <= 120 then
			--福利指定的大块 101-120
			OpenMarketActivityFrame();
			jump_MAFFuli_OnClick( ui_id-100 );
		elseif ui_id > 200 and ui_id <= 220 then
			--迷你工坊-专区界面 指定页面  201-220

			getglobal("AdvertFrame"):Hide();
			getglobal("MarketActivityFrame"):Hide();

			getglobal("MiniWorksFrame"):Show();
			MiniworksGotoLabel(4);
			JumpToTopicByIndex(ui_id-200);
		else
			Log( "ERROR: unhandle btn_goto_type=" .. ui_id );			
		end
	end
end



g_jump_ui_switch = {

	--[[  	商城类型；1角色 2坐骑 3宠物 4道具 5迷你币 6仓库 7皮肤
	if SelectStoreType == 1 then
		StoreFrameRoleBtn_OnClick();
	elseif SelectStoreType == 2 then
		StoreFrameRideBtn_OnClick();
	elseif SelectStoreType == 3 then
	elseif SelectStoreType == 4 then
		StoreFramePropBtn_OnClick();
	elseif SelectStoreType == 5 then
		StoreFrameMiniCoinBtn_OnClick();
	elseif SelectStoreType == 6 then
		StoreFrameStashBtn_OnClick();
	elseif SelectStoreType == 7 then
		StoreFrameSkinBtn_OnClick();
	end
	--]]


	[1] = function()     --商城坐骑
		--SelectStoreType = 2;
		LobbyFrameCollectBtn_OnClick();
		--StoreFrameRideBtn_OnClick();
		NewStoreFrame_LeftBtnState(2);
	end,

	[2] = function()     --商城装扮
		--SelectStoreType = 7;
		LobbyFrameCollectBtn_OnClick();
		--StoreFrameSkinBtn_OnClick();
		NewStoreFrame_LeftBtnState(1);
	end,

	[3] = function()     --商城角色
		--SelectStoreType = 1;
		LobbyFrameCollectBtn_OnClick();
		--StoreFrameRoleBtn_OnClick();
		NewStoreFrame_LeftBtnState(3);
	end,

	[4] = function()     --商城道具
		--SelectStoreType = 4;
		LobbyFrameCollectBtn_OnClick();
		--StoreFramePropBtn_OnClick();
		NewStoreFrame_LeftBtnState(5);
	end,

	[5] = function()     --商城充值
		--SelectStoreType = 5;
		LobbyFrameCollectBtn_OnClick();
		--StoreFrameMiniCoinBtn_OnClick();
		NewStoreFrame_LeftBtnState(6);
	end,

	[6] = function()     --家园
		MiniLobbyFrameCenterHomeChest_OnClick();
	end,

	[7] = function()     --奖励登录
		GongNengFrameActivityGNBtn_OnClick();
		OpenActivityFrame();
		ActivitBtnFunc("ShareReservationBtn");
	end,

	[8] = function()     --奖励分享
		GongNengFrameActivityGNBtn_OnClick();
		OpenActivityFrame();
		ActivitBtnFunc("GetMiniBeanRewardBtn");
	end,

	[9] = function()     --奖励礼包
		GongNengFrameActivityGNBtn_OnClick();
		OpenActivityFrame();
		ActivitBtnFunc("ActivationCodeRewardBtn");
	end,

	[10] = function()     --存档下载
		getglobal("MiniLobbyFrame"):Hide();
		getglobal("MiniWorksFrame"):Show();
	end,

	[11] = function()     --多人联机WIFI
		LobbyFrameLanRoomBtn_OnClick();
	end,

	[12] = function()     --好友
		InteractiveBtn_OnClick();
	end,

	[13] = function()     --提交建议
		FeedBackBtn_OnClick();
	end,

	[15] = function()                    --下载存档
		getglobal("MiniWorksFrame"):Show();
	end,

	[16] = function()                    --领奖界面
		OpenMarketActivityFrame();
	end,

	[17] = function()                    --绑定界面
		LobbyFrameAccountBtn_OnClick();
		AccountSecuritySettingsBtn_OnClick();
	end,

	[18] = function()		--迷你工坊-材质包
		getglobal("MiniWorksFrame"):Show();
		MiniworksGotoLabel(8);
	end,

	[19] = function()		--个人中心
		MiniLobbyFramePlayerCenter_OnClick();
	end,

	[20] = function()     --好友召回
		GongNengFrameActivityGNBtn_OnClick();
		OpenActivityFrame();
		ActivitBtnFunc("FriendRecallBtn");
	end,

	[21] = function()     --迷你工坊-专区界面
		getglobal("MiniWorksFrame"):Show();
		MiniworksGotoLabel(4);
	end,

	[22] = function()     --打开社区url
		MiniLobbyFrameBottomCommunity_OnClick();
	end,

	[23] = function( shequ_info_ )     --打开社区url 带帖子id
		MiniLobbyFrameBottomCommunity_with_info( shequ_info_ );
	end,

	--手Q调用SDK, 如果非手Q跳转action_url
	[24] = function(url_)
		if  IsShouQChannel() then
			MiniLobbyFrameTopQQBuLuoBtn_OnClick();
		else
			g_openBrowserUrlAuth( url_ );
		end
	end,
	
	--跳转到某一张地图
	[25] = function( wid_ )
		Log("OpenMapInfo:woid_ = " .. wid_);
		ShowMiniWorksMapDetailByMapID(wid_);
	end,

	--跳转到avatar定制装扮界面
	[26] = function()
		Log("open_avatar");
		--LobbyFrameCollectBtn_OnClick();
		--StoreFrameSkinBtn_OnClick();
		--NewStoreFrame_LeftBtnState(1);
		NewStoreFrameSkinTabBtn_OnClick(3);
	end,	

	--好友界面 1000号对话
	[27] = function()
		InteractiveBtn_OnClick();
		press_btn( 'MyFriendsEntry1ChatBtn' );		
		press_btn( 'FriendFrameChatMiniCaptionTypeBtn1' );
	end,

	--开发者模式
	[28] = function()
		MiniLobbyFrameCenterLocalMap_OnClick();
		CreateArchive_OnClick();
		CreateWorldFrameCreateBtn_OnClick();
	end,

	--迷你宝库
	[29] = function()
		GongNengFrameActivityGNBtn_OnClick();
		OpenActivityFrame();
		ActivitBtnFunc("MiniTreasuryBtn");
	end,	
	

	-- 90到99跳转，带URL进行跳转	
	[94] = function(url_ )
		g_openBrowserUrlNoAuth( url_ );  --打开外部链接 不加任何附加参数
	end,

	--跳到vivo广告 不关闭界面
	[95] = function()
		StatisticsAD('onclick', 15);
		SdkAdOnClick();
	end,
	
	[96] = function(url_, code_ )	--登录、下载app盒子
		if not ClientMgr:CheckAppExist("com.app.Minibox") then
			g_openBrowserUrlAuth( url_ );   	--打开外部链接URL
		else
			if ClientMgr:pullTPApp("miniapp", "") then
				ns_data.needRefreshMarketActivityUI = true;
			end
		end   
	end,	

	[97] = function(url_, code_ )
		--getglobal("ActivityFrame"):Show();
		Zhishu201803_out_share_OnClick();       --公益分享
	end,	
	
	[98] = function(url_, code_ )
		g_openShareUrlAuth( url_, code_ );       --打开分享
	end,

	[99] = function(url_ )
		g_openBrowserUrlAuth( url_ );   	--打开外部链接URL
	end,
	
	
	-- [  90- 99 ] --点击后不关闭福利界面
	-- [ 101-120 ] --福利指定的大块 101-120
	-- [ 201-220 ] --迷你工坊-专区界面 指定页面  201-220

};



--点击一个按钮
function press_btn(name_)	
	local btn_ = getglobal(name_)	
	if  btn_ then
		getglobal(name_):OnMouseDown( 1, 1, 100, 100, 0 );
		getglobal(name_):OnMouseUp(   1, 0, 100, 100, 0 );
	end
end


--回调 玩家点击了一个按钮
function cb_press_btn( name_ )
	Log( "cb_press_btn: [ " .. (name_ or 'nil') .. " ]" )
end


--开打外部链接(不带任何其他消息)
function g_openBrowserUrlNoAuth( url )
	gFunc_openBrowserUrl( url, 1 )
end


--开打外部链接(带有鉴权信息)
function g_openBrowserUrlAuth( url, type_ )
	http_openBrowserUrl( url, type_ );
end


--打开分享链接98 url=分享的链接  string_code=文字描述多语言
function g_openShareUrlAuth( url, string_code )
	local uin_   = AccountManager:getUin() or 0;
	if  uin_ < 1000 then
		ShowGameTips(GetS(1073), 3);
		return
	end

	local long_url_ = url_addParams_share98(url);

	--增加自己的昵称
	local nickName = AccountManager:getNickName();
	long_url_ = long_url_ .. "&nickname=" .. gFunc_urlEscape(nickName)
	Log( "g_openShareUrlAuth=" .. long_url_ )

	if  ClientMgr:isShareEnabled() then
		StartShareUrl(long_url_, string_code);
	else
		ClientMgr:clickCopy(long_url_);
		ShowGameTips(GetS(739), 3);
	end

end


--开打外部链接
function http_openBrowserUrl( url_, type_ )
	type_ = type_ or 1;   --1=ie  2=自带浏览器
	Log( "try openBrowserUrl, url=" .. url_ .. ", type=" .. type_ );

	--是否需要增加安全验证 s1_ s2_
	if  string.sub( url_, 1, 1 ) == 's' and string.sub( url_, 3, 3 ) == "_" then
		url_ = url_addParams( url_ )
	end
	gFunc_openBrowserUrl( url_, type_ );
end


--php var_dump, show table
var_dump = function(t, level )
	if not t then
		Log("---------------- dump table empty ----");
		return;
	end

	if  type(t) == 'table' then
		--normal
	else
		Log("---------------- dump table not table =" .. t);
		return;
	end


	local lv = level or 0
	if lv == 0 then
		Log("---------------- dump table --------");
		--Log( debug.traceback() );
		Log("{");
	end

	local pre_ = "";
	for ll=1, lv do
		pre_ = pre_ .. '  ';
	end

	--Log( pre_ .. "{" );

	local same_line_ = "";
	for i, v in pairs(t) do

		local k=i;
		if  type(i) == 'number' then
			k = "[" .. i .. "]";
		end

		if  type(v) == 'table' then
			Log( pre_ .. '  ' .. k .. " = {" );
			var_dump( v, lv+1 );
		else
			same_line_ = same_line_ .. k .. "=" .. tostring(v) .. ', ';
		end
	end

	if  #same_line_ > 0 then
		Log( pre_ .. '  ' .. same_line_ );
		same_line_ = "";
	end

	Log( pre_ .. "}" );
end




--安全的把一个string转换成lua的table
function  safe_string2table( txt )
	local ret = {};

	local config_ = 'do local ret =\n' .. txt ..  '\nreturn ret end';

	--Log( "-----------------------------------------" );
	--Log( config_ );
	--Log( "-----------------------------------------" );

	local func = loadstring( config_ );
	Log( "type=" .. type(func) );

	if func and type(func) == 'function' then
		ret = func();
		if ret and type(ret) == 'table' then
			--var_dump( ret );
		else
			Log("ERROR: table data error = [" .. (txt or "nil") .. "]" .. debug.traceback() );
			return {};
		end
	end

	return ret or {};
end



-----------------------------------------------------
-------- add tostring and loadstring to table -------
table_tostring = function(t)
	local mark={}
	local assign={}
	local function ser_table(tbl,parent)
		mark[tbl]=parent
		local tmp={}
		for k,v in pairs(tbl) do
			local key= type(k)=="number" and "["..k.."]" or "[".. string.format("%q", k) .."]"
			if type(v)=="table" then
				local dotkey= parent .. key
				if mark[v] then
					table.insert(assign,dotkey .. "=" .. mark[v] .. "")
				else
					table.insert(tmp, key .. "=" .. ser_table(v,dotkey))
				end
			elseif type(v) == "string" then
				table.insert(tmp, key .. "=" .. string.format('%q', v))
			elseif type(v) == "number" or type(v) == "boolean" then
				table.insert(tmp, key .. "=" .. tostring(v))
			end
		end
		return "{" .. table.concat(tmp,",") .. "}"
	end
	return ser_table(t,"ret") .. table.concat(assign,"")
end

table_loadstring = function(strData)
	local f = loadstring("do local ret=" .. strData .. " return ret end")
	if f then
	   return f()
	end
end



--资料cache 减少读量
global_kv_cache = {}


--按uin取资料
function  getkv( k, pfilename_ )
	local uin_ = AccountManager:getUin();
	if uin_ >= 1000 then

		local filename_ = pfilename_ or "pic_cache"
		global_kv_cache[ filename_ ] = global_kv_cache[ filename_ ] or {}

		--先读cache
		if  global_kv_cache[ filename_ ][ uin_ ] and type(global_kv_cache[ filename_ ][ uin_ ])=='table' then
			return global_kv_cache[ filename_ ][ uin_ ][ k ]
		end

		local file_ = g_photo_root ..  filename_ .. "_" .. uin_ .. ".list";
		local s_ = gFunc_readTxtFile( file_ );
		local t_ = table_loadstring(s_);
		t_ = t_ or {};   --空表

		global_kv_cache[ filename_ ][ uin_ ] = t_    --记录cache

		--var_dump(t_);
		return t_[ k ];
	end
end


--按uin存资料
function  setkv(k, v, pfilename_ )
	local uin_ = AccountManager:getUin();
	if uin_ >= 1000 then

		local filename_ = pfilename_ or "pic_cache"
		global_kv_cache[ filename_ ] = global_kv_cache[ filename_ ] or {}

		--先写cache
		if  global_kv_cache[ filename_ ][ uin_ ] and type(global_kv_cache[ filename_ ][ uin_ ])=='table' then
			global_kv_cache[ filename_ ][ uin_ ][ k ] = v
		end

		local file_ = g_photo_root .. filename_ .. "_" .. uin_ .. ".list";
		local s_ = gFunc_readTxtFile( file_ );
		local t_ = table_loadstring(s_);

		t_ = t_ or {};   --空表
		t_[ k ] = v;

		--var_dump(t_);
		s_ = table_tostring( t_ );
		gFunc_writeTxtFile( file_, s_ );
	end
end


-------------------------------------------------------



--获得文件扩展名
function getFileExt( path_ )
	local ret_ = ""
	if  path_  then
		ret_ = path_:match( ".+%.(%w+)$" );
	end
	return ret_;
end


--string.trim
function string_trim(s)
	return string.gsub(s, "^%s*(.-)%s*$", "%1");
end


--获取url最后包含的文件名
function  getHttpUrlLastPart( str_ )
   local ts_  = string.reverse( str_ );
   local k, i = string.find( ts_, '/' );
   local m    = string.len( ts_ ) - i + 2;
   return string.sub(str_, m );
end


function copy_table(ori_tab)
    if (type(ori_tab) ~= "table") then
        return nil
    end
    local new_tab = {}
    for i,v in pairs(ori_tab) do
        local vtyp = type(v)
        if (vtyp == "table") then
            new_tab[i] = copy_table(v)
        elseif (vtyp == "thread") then
            new_tab[i] = v
        elseif (vtyp == "userdata") then
            new_tab[i] = v
        else
            new_tab[i] = v
        end
    end
    return new_tab
end


--table是否不为空
function tableNotEmpty(t)
	if  type(t) == 'table' then
		for k, v in pairs(t) do
			if k then
				return true;
			end
		end
	end
	return false;
end;



-----------------------------------------------------------------------
uu = {};   --utils functions


--显示英文版本剩余多少时间
uu.formatLeftTime = function( left_ )
	local ret = "time left: ";
	if  left_ then
		local left_num_ = 1;
		if      left_ > 86400 then
			left_num_ = math.floor(left_ / 86400);
			ret = ret .. left_num_ .. " day";
		elseif  left_ > 3600 then
			left_num_ = math.floor(left_ / 3600);
			ret = ret .. left_num_ .. " hour";
		elseif  left_ > 0 then
			left_num_ = math.ceil(left_ / 60);
			ret = ret .. left_num_ .. " min";
		else
			ret = ret .. 0;
		end

		if  left_num_ > 1 then
			ret = ret .. "s";
		end
	else
		ret = ret .. 0;
	end

	return ret;
end



uu.get_time_stamp = function( str_ )
	--{year,month,day,hour,min,sec}
	local s_ret = 0;

	if str_ then
		if type(str_) == 'number' then
			return str_;
		elseif type(str_) == 'string' and #str_ >= 19 then
			--"2016/11/01 00:00:00",

			local ret = {};
			ret.year  = tonumber( string.sub( str_, 1, 4 ) )  or 2016;
			ret.month = tonumber( string.sub( str_, 6, 7 ) )  or 1;
			ret.day   = tonumber( string.sub( str_, 9, 10 ) ) or 1;

			ret.hour = tonumber( string.sub( str_, 12, 13 ) ) or 0;
			ret.min  = tonumber( string.sub( str_, 15, 16 ) ) or 0;
			ret.sec  = tonumber( string.sub( str_, 18, 19 ) ) or 0;

			s_ret = os.time( ret );
		end

	end

	return s_ret;
end



---------------------------------------------------------------------

function WWW_get_cf_info_first()
	--只拉取一次
	if  ns_data.try_get_cf_info_first then
		do return end;
	end

	Log( "call WWW_get_cf_info_first" );

	--拉取config 进行对比
	local reward_list_url_ = g_http_root .. 'miniw/php_cmd?act=get_cf_info&' .. http_getS1();
	--Log( reward_list_url_ );
	ns_http.func.rpc( reward_list_url_, WWW_get_cf_info_first_callback );       --加载cf md5
	ns_data.try_get_cf_info_first = true;

end


function WWW_get_cf_info_first_callback(ret)
	Log( "call WWW_get_cf_info_first_callback" );
	if type(ret) == 'table' then
		ns_data.cf_md5s = ret;
		var_dump(ret);
		WWW_file_get_black_tools();  		--安全黑名单
	else
		Log( "WWW_get_cf_info_first_callback ret error." );
	end
end



function WWW_get_cf_info()
	Log( "call WWW_get_cf_info" );

	--debugPrintStack();

	if  tableNotEmpty(ns_data.cf_md5s)  then
		if ns_data.get_market_done then
			do return end;
		end

		WWW_file_version();                 --version
		WWW_file_tongji();                  --统计点
		WWW_file_getFQA();                  --fqa

		local uin_ = AccountManager:getUin();
		if  uin_ and uin_ >= 1000  then
			ns_data.get_market_done = true;

			--帐号相关
			WWW_file_AdvertFrame();             --广告
			WWW_file_MarketActivityFrame();     --福利任务
			WWW_file_get_qq_vip();  			--蓝钻 黄钻 7k7k
			WWW_file_player_report();           --玩家举报

			ReqMapConfig();                     --服务器列表
		else
			Log( "ERROR: WWW_get_cf_info can not get uin_=" .. (uin_ or "nil") );
		end

	else
		--只拉取一次
		if  ns_data.try_get_cf_info then
			do return end;
		end

		--拉取config 进行对比
		local uin_ = AccountManager:getUin();
		if  uin_ and uin_ >= 1000  then
			ns_data.try_get_cf_info = true;
			local cf_url_ = g_http_root .. 'miniw/php_cmd?act=get_cf_info&' .. http_getS1();        --加载cf md5
			--Log( cf_url_ );
			ns_http.func.rpc( cf_url_, WWW_get_cf_info_callback );
		else
			Log( "WWW_get_cf_info can not get uin_=" .. (uin_ or "nil") );
		end
	end
end




function WWW_get_cf_info_callback(ret)
	Log( "call WWW_get_cf_info_callback" );
	if type(ret) == 'table' then
		ns_data.cf_md5s = ret;
		var_dump(ret);

		WWW_file_version();                 --version
		WWW_file_tongji();                  --统计点
		WWW_file_getFQA();                  --fqa

		WWW_file_AdvertFrame();             --广告
		WWW_file_MarketActivityFrame();     --福利任务
		WWW_file_get_qq_vip();  			--蓝钻 黄钻 7k7k
		WWW_file_player_report();           --玩家举报

	else
		Log( "WWW_get_cf_info_callback ret error." );
	end
end


function WWW_file_version()
	local file_name_, download_  = getLuaConfigFileInfo( "version" );
	ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['version'],  WWW_file_version_callback );
end


function WWW_file_tongji()
	local file_name_, download_  = getLuaConfigFileInfo( "tongji" );
	ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['tongji'],  WWW_file_tongji_callback );
end


function WWW_file_player_report()
	local file_name_, download_  = getLuaConfigFileInfo( "player_report" );
	ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['player_report'],  WWW_file_player_report_callback );	
end


--版本管理
ns_version = {};

function WWW_file_version_callback(ret)
	Log( "call WWW_file_version_callback" );   --拉取version hf列表
	if  type(ret) == 'table' then
		var_dump(ret)
		ns_version = ret or {};

		if  ret.install then
			ret.install();
			Log( "version checked ok." );
		else
			Log( "version checked no." );
		end

		if  ns_version.gzip then
			gFunc_setGzipFlag( ns_version.gzip );   --gzip开关
		end

		if  ns_version.shequ then
			CheckBottomCommunityShow();  --社区按钮
		end

		MiniLobbyFrameBottomSubscribeUpShow();--订阅按钮
		
		if  ns_version.webp == 1 then  --是否开启webp
			if  gFunc_openWebp then
				gFunc_openWebp(1);
				Log( "webp=1" );
			else
				ns_version.webp = 0;   --无法开启
				Log( "webp=0" );
			end
		else
			Log( "webp=2" );
		end

		if  ns_version.login_btn then
			Log("have login_btn");
			if  func_show_login_btn then
				func_show_login_btn( ns_version.login_btn )
			end
		else
			Log("don`t have login_btn");
		end
		
		
		--最大可上报分享次数
		if  ns_version.share_ma_task_max then
			ns_ma.share_ma_task_max = ns_version.share_ma_task_max
		end
		
	else
		Log( "WWW_file_version_callback ret error." );
	end
end



ns_tongji = {};   --统计点
function WWW_file_tongji_callback(ret)
	Log( "call WWW_file_tongji_callback" );
	
	var_dump( ret )
	
	if  type(ret) == 'table' then	
		--计算map映射
		if  ret.action_id then
			ns_tongji.action_id = {};
			for k, v in pairs(ret.action_id) do
				ns_tongji.action_id [ v ] = 1;
				Log("add ignore tongji " .. v )
			end
		end

		if  ret.list_701 then
			ns_tongji.list_701 = {};
			for k, v in pairs(ret.list_701) do
				ns_tongji.list_701 [ v ] = 1;
				Log("add ignore tongji " .. v )
			end
		end
	end
end


--玩家举报配置
ns_player_report = {}
function WWW_file_player_report_callback( ret )
	Log( "call WWW_file_player_report_callback" );	
	var_dump( ret )
	if  type(ret) == 'table' then
	
		--多语言解析title和txt
		if  ret and ret.content then
			for i=1, #ret.content do
				if  type(ret.content[i])=='table' then
					resetLangText( ret.content[i], "title" )
				end

				for j=1, #ret.content[i] do
					if  type(ret.content[i][j])=='table' then
						resetLangText( ret.content[i][j], "text" )
					end
				end				
			end
		end

		ns_player_report = ret
	end
end


--本渠道是否需要进行密码提醒(用户没有设置密码)
function if_alert_no_pass()
	if  AccountManager:isBindAccount() then
		--已经设置了密码
		return false;
	end
	return check_apiid_ver_conditions( ns_version.alert_no_pass )
end


--是否打开二维码分享按钮
function if_ewm_share()
	return check_apiid_ver_conditions( ns_version.ewm_share )
end


--是否显示手机好友
function if_show_cellphone()
	return check_apiid_ver_conditions( ns_version.friend_cellphone, true)
end


--充值界面是否提醒玩家绑定邮箱
function if_check_bind_email_recharge()
	return check_apiid_ver_conditions( ns_version.check_bind_email_recharge, true)
end


--是否进行路由跟踪
function if_test_route_info()
	return check_apiid_ver_conditions( ns_version.test_route_info )
end


--是否打开facebook点赞
function if_open_facebook_prize()
	if  ns_version.facebook_prize and ns_version.facebook_prize.url then
		return check_apiid_ver_conditions( ns_version.facebook_prize  )		
	end
	return false
end


--是否显示鉴赏家地图
function if_show_experter_push_map()
	return check_apiid_ver_conditions( ns_version.experter_push_map )
end

--是否打开google翻译
function if_open_google_translate()
	return check_apiid_ver_conditions( ns_version.google_translate )
end

--是否打开live_omlet翻译
function if_open_live_omlet()
	return check_apiid_ver_conditions( ns_version.live_omlet )
end

function if_enable_deep_link()
	return check_apiid_ver_conditions( ns_version.deep_link )
end

--是否打开google翻译（好友聊天）
function if_open_google_translate_friend_chat()
	ns_version.google_translate2 = ns_version.google_translate2 or {}
	return check_apiid_ver_conditions(ns_version.google_translate2.friend_chat)
end

--是否打开google翻译（迷你工坊）
function if_open_google_translate_worker_shop()
	ns_version.google_translate2 = ns_version.google_translate2 or {}
	return check_apiid_ver_conditions(ns_version.google_translate2.worker_shop)
end

--是否打开google翻译（地图内信纸）
function if_open_google_translate_map_letter()
	ns_version.google_translate2 = ns_version.google_translate2 or {}
	return check_apiid_ver_conditions(ns_version.google_translate2.map_letter)
end

--是否打开google翻译（普通房间和服务器房间聊天）
function if_open_google_translate_room(num)
	ns_version.google_translate2 = ns_version.google_translate2 or {}
	if  num>2000 then
		return check_apiid_ver_conditions(ns_version.google_translate2.room)
	else
		return check_apiid_ver_conditions(ns_version.google_translate2.room_server)
	end
end


--是否打开AR lobby开关
function if_open_AR_lobby()
	return check_apiid_ver_conditions(ns_version.ARControl_lobby)
end

--是否打开AR AR store开关
function if_open_AR_store()
	return check_apiid_ver_conditions(ns_version.ARControl_store)
end



--是否打开avatar默认界面
function if_open_avatar1000()
	return check_apiid_ver_conditions( ns_version.avatar1000 )
end

--是否打开存档内的埋点
function if_open_statistic_by_world()
	return check_apiid_ver_conditions( ns_version.statisticByWorld);
end

--是否显示fps
function if_open_show_fps()
	return check_apiid_ver_conditions( ns_version.show_fps );
end


--是否显示QQ大厅按钮图标
--跳转的URL ns_version.qq_hall_btn.url
function if_show_qq_hall_btn()
	Log("call if_show_qq_hall_btn")
	if  ns_version.qq_hall_btn and ns_version.qq_hall_btn.url then
		return check_apiid_ver_conditions( ns_version.qq_hall_btn )
	end
	return false
end


--是否打开开发者内购
function if_open_creator_buy_inside()
	return check_apiid_ver_conditions( ns_version.creator_buy_inside )
end


--通用开关判断 是否显示一个开关
	--alert_no_pass = {
		--apiids      = '1,,2,3',
		--apiids_no   = 'dddd',
		--version_max = '0.20.8'
		--version_min = '0.20.8'		
	--},	
	--default_: 默认值	
function check_apiid_ver_conditions( condition_configs, default_ )

	if  condition_configs then

		if  condition_configs.apiids then
			--apiid 允许列表
			local finder_ = ',' .. ClientMgr:getApiId() .. ',';
			local ret     = string.find( ',' .. condition_configs.apiids .. ',', finder_ );
			if  ret then
				--可以显示
			else
				Log( "apiids check fail" )
				return false;   --不在列表中
			end
		elseif  condition_configs.apiids_no then
			--apiids 不开列表
			local finder_ = ',' .. ClientMgr:getApiId() .. ',';
			local ret     = string.find( ',' .. condition_configs.apiids_no .. ',', finder_ );
			if  ret then
				Log( "apiids_no check fail" )
				return false;   --在禁止列表中
			end
		end

		--ver
		if condition_configs.version_min then
			local version_min_ = ClientMgr:clientVersionFromStr( condition_configs.version_min );
			local version_now_ = ClientMgr:clientVersion();
			Log( "version=" .. version_min_ .. "/" .. version_now_ );
			if  version_min_ > version_now_ then
				Log( "version_min check fail" )
				return false;
			end
		end

		if condition_configs.version_max then
			local version_max_  = ClientMgr:clientVersionFromStr( condition_configs.version_max );
			local version_now_  = ClientMgr:clientVersion();
			Log( "version=" .. version_max_ .. "/" .. version_now_ );
			if  version_max_ < version_now_ then
				Log( "version_max check fail" )
				return false;
			end
		end

		--time
		if  condition_configs.start_time then
			local now_ = getServerNow()
			local start_time_ = uu.get_time_stamp( condition_configs.start_time );
			if  now_ < start_time_ then
				Log( "start_time check fail" )
				return false
			end
		end

		if  condition_configs.end_time then
			local now_ = getServerNow()
			local end_time_ = uu.get_time_stamp( condition_configs.end_time );
			if  now_ > end_time_ then
				Log( "end_time check fail" )
				return false
			end
		end

		--可以显示
		return true;

	else
		--配置为空
		if  default_ then
			return true
		else
			return false
		end
	end

end




-- profile ----------------------------------------------------------
function  WWW_get_self_profile()
	Log( "call WWW_get_self_profile" )

	--拉取自己的profile
	if  ns_data.self_profile then
		--已经获取
		Log("has set")
	else
		--首先读取历史缓存
		local profile_ = getkv( "profile" )
		local uin_ = AccountManager:getUin();
		if  profile_ and profile_.uin and uin_ == profile_.uin then			
			ns_data.self_profile = profile_
			Log("use profile cache")
			return
		end
	end


	--重新拉取
	Log("get profile from www")
	local uin_ = AccountManager:getUin();
	if  uin_ >= 1000 then
		ns_playercenter.func.WWW_get_player_profile(uin_, refresh_WWW_get_self_profile )
	end
end



--更新缓存
function  refresh_WWW_get_self_profile( ret )
	Log( "call refresh_WWW_get_self_profile" )
	--var_dump(ret)
	local uin_ = AccountManager:getUin();
	if  uin_ >= 1000 then
		if  ret and ret.profile and ret.profile.uin == uin_ then
			Log( "uin match. set new profile cache" )
			ns_data.self_profile = ret.profile
			setkv("profile", ns_data.self_profile )

			if  not ns_playercenter.server_ret_pool[ uin_ ] then
				ns_playercenter.server_ret_pool[ uin_ ] = ret   --设置缓存
			end

		else
			Log( "uin not match" )
			var_dump( ret )
		end
	end
end



--是否是鉴赏家  0=无 1=邀请 2=鉴赏家, score=鉴赏值 
function getExpert()
	local t_expert = {
		stat = 0,
		score = 0,
		points = 0,
		level = 0,
	}
	if  ns_data.self_profile and ns_data.self_profile.expert and ns_data.self_profile.expert.stat then
		t_expert.stat   = ns_data.self_profile.expert.stat
		t_expert.score = ns_data.self_profile.expert.score or 0
		t_expert.points = ns_data.self_profile.expert.points or 12
		t_expert.level = ns_data.self_profile.expert.level or 0
	end
	return t_expert;
end


-- topic ----------------------------------------------------------
--server_map_topic     = {};
function WWW_file_map_topic()
	Log( "call WWW_file_map_topic" );
	local file_name_, download_  = getLuaConfigFileInfo( "map_topic" );
	ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['map_topic'],  WWW_file_map_topic_callback );   --拉取专题列表
end


function WWW_file_map_topic_callback(ret)
	Log( "call WWW_file_map_topic_callback" );   --拉取专题列表
	var_dump(ret);
	RespTopicList(ret);
end


--server_map_homepage
function WWW_file_map_homepage()
	Log( "call WWW_file_map_homepage" );
	local file_name_, download_  = getLuaConfigFileInfo( "homepage" );
	ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['homepage'],  WWW_file_map_homepage_callback );
end


function WWW_file_map_homepage_callback(ret)
	Log( "call WWW_file_map_homepage_callback" );   --拉取首页
	ns_data.server_map_homepage = ret;
	RespMainPageData(ret);
end


--plugin
function WWW_file_plugin()
	Log( "call WWW_file_plugin" );
	local file_name_, download_  = getLuaConfigFileInfo( "plugin" );
	ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['plugin'],  WWW_file_plugin_callback );
end


function WWW_file_plugin_callback(ret)
	Log( "call WWW_file_plugin_callback" );   --拉取首页
	ns_data.server_plugin = ret;
	RespMaterialMods(ns_data.server_plugin);
end


--打开网页链接
function open_http_link( url, actname )
	local url = url_addParams( url ) .. '&' .. http_getS2Act( actname );
	print("open_http_link",url)

	--ClientMgr:OpenCommunityProcess(url)
	--是否打开pc版本exe
	local  open_by_pc_exe = false;
	if  ClientMgr.OpenCommunityProcess then
		ClientMgr:setPause(true);
		local ret_ = ClientMgr:OpenCommunityProcess( url );
		if  ret_ == 1 then
			--非pc不支持
		else
			open_by_pc_exe = true;			--正常打开
		end
		Log( "OpenCommunityProcess ret=" .. ret_ );
	else
		Log( "not sp OpenCommunityProcess" );
	end

	--普通跳转打开
	if  open_by_pc_exe==false then
		http_openBrowserUrl( url, 2 );   --自带浏览器
	end
end

function statisticsByCPP(event_id, worldtype, ...)
	local t_k = {};
	local t_p = {};
	for i=1, 4 do
		t_k[i] = nil;
		t_p[i] = nil;
		local param = select(i, ...);
		if param ~= ""  then
		 	if tonumber(param) then
		 		local v = tonumber(param);
		 		if v > math.pow(2, 32) then
		 			t_k[i] = "%lld";
		 		else
		 			t_k[i] = "%d";
		 		end
		 		t_p[i] = tonumber(param);
		 	else
		 		t_k[i] = "%s";
		 		t_p[i] = param;
		 	end
		end
	end

	print("kekeke statisticsByCPP event_id extend", event_id, extend);
	print("kekeke statisticsByCPP t_k", t_k);
	print("kekeke statisticsByCPP t_p", t_p);

    if worldtype >= 0 then
    	local activeDays = 0;
		if AccountManager.get_active_days then
			activeDays = AccountManager:get_active_days();
			if activeDays >= 15 then
				activeDays = 3;
			elseif activeDays >= 8 then
				activeDays = 2;
			elseif activeDays >= 2 then
				activeDays = 1;
			else
				activeDays = 0;
			end
		end


		local gameType = AccountManager:getMultiPlayer() > 0 and "multi" or "single"

		local ownMap = 0;
		local worldDesc = AccountManager:getCurWorldDesc();
		if AccountManager:getMultiPlayer() == 0 or IsRoomOwner() then
			if worldDesc and worldDesc.realowneruin == AccountManager:getUin() then
				ownMap = 1;
			end
		end

		if event_id == 30009 then --游戏时长 在退出游戏的时候才上报统计 这里先存在table表里
			AddStatictisSurviveGameTime(t_p[1], t_p[2], ownMap, activeDays, worldtype, gameType)
		else
			statisticsGameEvent(event_id, t_k[1], t_p[1], t_k[2], t_p[2], t_k[3], t_p[3], t_k[4], t_p[4], "%d", ownMap, "%d", activeDays, "%d", worldtype, "%s", gameType);
		end
    else
		statisticsGameEvent(event_id, t_k[1], t_p[1], t_k[2], t_p[2], t_k[3], t_p[3], t_k[4], t_p[4]);
	end
end


--
--usage: statisticsGameEvent(601, "%d", getuin(), "%lld", 127312, "%s", getUserName(), "%lls", getMapComment())
--
--%d     int32        iparam_1 ~ iparam_20
--%lld   int64        ireserve_1 ~ ireserve_5
--%s     string(32)   vparam_1 ~ vparam_20
--%lls   string(128)  vreserve_1 ~ vreserve_2
--
function statisticsGameEvent(event_id, ...)

	--过滤屏蔽列表
	if  ns_tongji.action_id and ns_tongji.action_id[ event_id ] then
		Log( "ignore statisticsGameEvent " .. event_id )
		return
	else
		print("statisticsGameEvent: ", event_id, ... );
	end


	local platform0 = ClientMgr:getPlatform();
	local platform;
	if platform0 == PLATFORM_WIN32 then
		platform = 3;
	elseif platform0 == PLATFORM_ANDROID then
		platform = 1;
	elseif platform0 == PLATFORM_APPLE then
		platform = 2;
	else
		platform = 0;
	end

	local params = {
		iappid = platform,
		idomain = ClientMgr:getApiId(),
		vuin = AccountManager:getUin(),
		iversion = ClientMgr:clientVersion(),
		vcountry = 'CN',
		ieventTime = os.time(),
		ioptype = 10000,
		iactionid = event_id,
	};

	if  gFunc_getCountry then
		params.vcountry = gFunc_getCountry();
	end

	local ind_i32 = 1;
	local ind_i64 = 1;
	local ind_s32 = 1;
	local ind_s128 = 1;


	local n = select('#', ...);
    for i = 1, n, 2 do
    	local raw_key = select(i, ...);
    	local value = select(i+1, ...);

		if  raw_key and value then
			local key;
			if raw_key == '%d' then
				key = 'iparam_'..ind_i32;
				ind_i32 = ind_i32 + 1;
			elseif raw_key == '%lld' then
				key = 'ireserve_'..ind_i64;
				ind_i64 = ind_i64 + 1;
			elseif raw_key == '%s' then
				key = 'vparam_'..ind_s32;
				ind_s32 = ind_s32 + 1;
			elseif raw_key == '%lls' then
				key = 'vreserve_'..ind_s128;
				ind_s128 = ind_s128 + 1;

			end

			if  key then
				--过滤701点击屏蔽列表
				if  event_id == 701 and key == "vreserve_1" then
					if  ns_tongji.list_701 and ns_tongji.list_701[ value ] then
						Log( "ignore 701 " .. value )
						return;
					else					
						--normal
					end
				end		
				params[key] = value;

			end
		end

		if raw_key == 'save' and value and ClientMgr:getNetworkState() == 0 then
    		saveStatisticsGameEventFile(params);
    	end
    end

	local datastr = JSON:encode(params) or "";

	if  datastr == "" then
		Log( "datastr josn empty===" .. debug.traceback() )
		assert(0)
		return;
	end	
	ClientMgr:postStatisticsData(datastr);
end



local g_params = {};

function saveStatisticsGameEventFile(jsonStr)
	table.insert(g_params,jsonStr)
	local file_ = "data/statistics_game_event.plist";
	local jsonFile = JSON:encode(g_params);
	
	gFunc_writeTxtFile(file_, jsonFile..os.time());
end

function GuideOfflineDataUpload()
	if readStatisTicsGameEventFile() then
		gFunc_deleteStdioFile("data/statistics_game_event.plist");
	end
end

function readStatisTicsGameEventFile()
	local file_ = "data/statistics_game_event.plist";
	local s_ = gFunc_readTxtFile( file_ );
	s_ = string.gsub(s_,"vuin[%p]+[0-9]","vuin"..'":'..AccountManager:getUin())
	local datas = s_ or "";
	
	if  datas == "" then
		Log( "datas josn empty===" .. debug.traceback() )
		return false;
	end		
	local time = tonumber(string.sub(datas,-10,-1))
	--超过3天，删除数据
	if os.time() - time > 259200  then
		gFunc_deleteStdioFile("data/statistics_game_event.plist");
		return false;
	end
	datas = string.sub(datas,2,-12);
	ClientMgr:postStatisticsData(datas);
	return true;
end

function OnFrameUpdate(deltatime)
	if AnimMgr then
		AnimMgr:update(deltatime);
	end
	if UpdateThumbnailDownload then
		UpdateThumbnailDownload(deltatime);
	end
	if FriendServiceUpdate then
		FriendServiceUpdate(deltatime);
	end
end



--清理临时文件
function check_clearThumbFile()
	--每次打开游戏只检测一次
	if  g_has_check_clearThumbFile then
		return;
	end
	g_has_check_clearThumbFile = true;

	if  ClientMgr.clearThumbFile then
		--每90天clear一次
		local now_ = getServerNow();
		local last_time = getkv( "clearThumbFile_day" ) or 0;
		if  math.abs(now_ - last_time) > 90*86400 then
			setkv( "clearThumbFile_day", now_ );
			local ret = ClientMgr:clearThumbFile(1);
			Log( "call clearThumbFile, ret=" .. ret );
		else
			Log( "clearThumbFile less 90 days" );
		end
	end
end


--用户点赞列表
--prize_comment_history
function load_prize_comment_history()
	if  ns_data.prize_comment_history then
		--loaded
	else
		ns_data.prize_comment_history = getkv( "pch",  "pch" ) or {};

		--清理30*24小时过期
		local now_ = os.time();
		for k, v in pairs( ns_data.prize_comment_history ) do
			v.last_time = v.last_time or now_;
			if  now_ - v.last_time > 30 * 86400 then
				v = nil
			end
		end

	end
end


--增加评论点赞
function  add_prize_comment_history( wid_, uin_, cai_ )
	if  wid_ and uin_ then
		load_prize_comment_history();
		ns_data.prize_comment_history[wid_] = ns_data.prize_comment_history[wid_] or {};
		
		--兼容旧数据
		if  ns_data.prize_comment_history[wid_][uin_] then
			if  type(ns_data.prize_comment_history[wid_][uin_]) == "table" then
				--ok
			else
				ns_data.prize_comment_history[wid_][uin_] = { d=1 };
			end
		else
			ns_data.prize_comment_history[wid_][uin_] = {}
		end

		if  cai_ and cai_ == 1 then
			ns_data.prize_comment_history[wid_][uin_].c = 1;   --踩
		else
			ns_data.prize_comment_history[wid_][uin_].d = 1;   --顶赞
		end

		ns_data.prize_comment_history[wid_].last_time = os.time();
		setkv( "pch", ns_data.prize_comment_history, "pch" );
	end
end


--获得评论是否已经点赞
function  get_prize_comment_history( wid_, uin_, cai_ )
	local ret_ = false;
	if  wid_ then
		load_prize_comment_history();


		if  ns_data.prize_comment_history[wid_] and  ns_data.prize_comment_history[wid_][uin_] then

			--兼容旧数据
			if  type(ns_data.prize_comment_history[wid_][uin_]) == "table" then
				--ok
			else
				ns_data.prize_comment_history[wid_][uin_] = { d=1, last_time=os.time() };
			end

			if  cai_ and cai_ == 1 then
				if  ns_data.prize_comment_history[wid_][uin_].c then
					ret_ = true;   --踩
				end
			else
				if  ns_data.prize_comment_history[wid_][uin_].d then
					ret_ = true;   --顶赞
				end
			end
		end

	end
	return ret_;
end


--加载地图喜好历史
function load_player_map_prefs()
	if  ns_data.player_map_prefs then
		--loaded
	else
		ns_data.player_map_prefs = getkv( "player_map_prefs" ) or {};

		--清理24小时过期
		local now_ = os.time();
		for k, v in pairs( ns_data.player_map_prefs ) do
			v.last_time = v.last_time or now_;
			if  now_ - v.last_time > 86400 then
				v = nil;
			end
		end
	end
end


--增加玩家喜好地图
function add_map_prefs( label_, score_ )
	load_player_map_prefs();

	ns_data.player_map_prefs[ label_ ]    = ns_data.player_map_prefs[ label_ ] or { cc=0 };
	ns_data.player_map_prefs[ label_ ].cc = ns_data.player_map_prefs[ label_ ].cc + score_;
	ns_data.player_map_prefs[ label_ ].last_time = os.time();

	setkv( "player_map_prefs", ns_data.player_map_prefs )
end


--获得地图喜好字符串  prefs=1,2,3,4,5,6
function get_map_prefs_string()
	local txt_ = "";
	load_player_map_prefs();
	if  ns_data.player_map_prefs then
		for k, v in pairs( ns_data.player_map_prefs ) do
			txt_ = txt_ .. k .. ',' .. v.cc .. ',';
		end
	end

	if  #txt_ > 0 then
		txt_ = "&prefs=" .. txt_
	end
	return txt_;
end

local useTpAuth = nil;
function UseTpRealNameAuth()
	if useTpAuth == nil then
		useTpAuth = ClientMgr:useTpRealNameAuth()
	else
		return useTpAuth;
	end
end


function check_global_timed_event()

	if  g_client_start == 0 then
		return;   	--系统时间未能获取
	end

	WWW_ma_online_time();	 --在线任务
	report_online_time();    --在线时间上报
end



g_game_passed_time = false;
function report_online_time()

	--首次调用上报上一次的在线时间
	if  not g_game_passed_time then
		g_game_passed_time = 0;
		local report_time_ =  getkv( "otr", "online_count" ) or 0;  --online_time_report
		if  report_time_ > 0 then
			report_to_td( report_time_ );
		end

		setkv( "otr", 0, "online_count" )
	else
		--只记录时间
		g_game_passed_time = getServerNow() - g_client_start;
		Log( "call report_online_time, setkv=" .. g_game_passed_time );
		setkv( "otr", g_game_passed_time, "online_count" )
	end
end


--上报td 8001
function report_to_td( report_time_ )
	Log( "call report_to_td=" .. report_time_ );
	statisticsGameEvent(8001, '%d', report_time_);
end


--在线任务描述 ( 11/30 )
function private_get_online_desc( task_, stat )
	local ret = "";
	if  task_ and task_.task_conditions and task_.task_conditions.online_time then
		local  online_time_cc_ =  getkv( "online_time_count", "online_count" ) or 0;

		if stat and stat > 0 then
			--已经完成或者领取了
			local t2 = math.ceil( task_.task_conditions.online_time / 60 );
			ret = "(" .. t2 .. "/" .. t2 .. ")"
		else
			local t1 = math.floor(online_time_cc_/60);
			local t2 = math.ceil( task_.task_conditions.online_time / 60 );
			if  t1 > t2 then
				t1 = t2
			end
			ret = "(" .. t1 .. "/" .. t2 .. ")"
		end
	end

	return ret;
end



--曝光和点击日志
ns_td_exposure_click = {
	td = {};
	cc = 0;   --计数
};


--全部上报
ns_td_exposure_click.report_all = function()
	Log999( "call ns_td_exposure_click.report_all" )
	for k, v in pairs(ns_td_exposure_click.td) do
		ns_td_exposure_click.report_once(k, v)
	end
	ns_td_exposure_click.td = {}
	ns_td_exposure_click.cc = 0
end


--上报一次
ns_td_exposure_click.report_once = function( action_id, t )
	if  t and t[1] then
		statisticsGameEvent( action_id, "%d", t[1],  "%d", t[2],  "%d", t[3],  "%d", t[4],  "%d", t[5],  
										"%d", t[6],  "%d", t[7],  "%d", t[8],  "%d", t[9],  "%d", t[10],  
										"%d", t[11], "%d", t[12], "%d", t[13], "%d", t[14], "%d", t[15],  
										"%d", t[16], "%d", t[17], "%d", t[18], "%d", t[19], "%d", t[20] );
	end
end


--增加td曝光记录
ns_td_exposure_click.add = function( action_id, ad_id )
	Log999( "call ns_td_exposure_click: " .. action_id .. " . " .. ad_id )

	--往上累加, 最多15个一条
	if not ns_td_exposure_click.td[action_id] then ns_td_exposure_click.td[action_id] = {} end	
	table.insert( ns_td_exposure_click.td[action_id], ad_id );	

	ns_td_exposure_click.cc = ns_td_exposure_click.cc + 1

	if #ns_td_exposure_click.td[action_id] >= 15 then
		ns_td_exposure_click.report_once( action_id, ns_td_exposure_click.td[action_id] )
		ns_td_exposure_click.td[action_id] = {};
	else
		if  ns_td_exposure_click.cc >= 50 then
			ns_td_exposure_click.report_all();
		end
	end
end


--分割函数
function split(s, delim)
    if type(delim) ~= "string" or string.len(delim) <= 0 then
        return
    end
    local start = 1
    local t = {}
    while true do
    local pos = string.find (s, delim, start, true) -- plain find
        if not pos then
          break
        end
        table.insert (t, string.sub (s, start, pos - 1))
        start = pos + string.len (delim)
    end
    table.insert (t, string.sub (s, start))
    return t
end



--检测地图WID的合法性 (成功返回【字符串】地图ID w1099512793976)
function  check_wid( wid_ )
	local  r1_, w1_ = check_wid2( wid_ )
	return r1_, "w" .. w1_;
end

--检测地图WID的合法性 (成功返回【数字】地图ID 1099512793976 )
function  check_wid2( wid_ )
	local ret
	if     type( wid_ ) == "number" then
		ret = wid_;
	elseif type( wid_ ) == "string" then
		--w1099512793976 先去掉w
		if  string.sub( wid_, 1, 1 ) == "w" then
			ret = tonumber( string.sub( wid_, 2 ) ) or 0;
		else
			ret = tonumber(wid_) or 0;
		end
	else
		--
	end

	if  ret <= ns_const.__INT32__ then
		Log( "wid error:" .. (wid_ or 'nil') )
		return false, 0
	else
		return true,  ret
	end
end


--两个wid是否相等
function wid_compare( pw1_, pw2_ )
	local r1_, w1_ = check_wid2( pw1_ )
	local r2_, w2_ = check_wid2( pw2_ )	
	if  r1_ and r2_ and (w1_ == w2_) then
		return true
	end
	return false
end

local productions_1000_model_list = nil;

--下载1000所有的mod作品
function WWW_down_1000_productions()	
	--获得1000的作品列表
	local url_ = g_http_root_map .. 'miniw/profile?act=get_user_productions&op_uin=1000&' .. http_getS1Map();
	Log("url_="..url_);
	ns_http.func.rpc( url_, cb_WWW_down_1000_productions );
end


-- function cb_WWW_down_1000_productions( ret )
-- 	var_dump( ret )

-- 	local list_ = "";
-- 	if  ret and ret.list then	
-- 		ns_data.mods_1000 = ret  --保存在全局变量中
-- 		for i=1, #ret.list do
-- 			if i == 1 then
-- 				list_ = "" .. ret.list[i].id
-- 			else
-- 				list_ = list_ .. "," .. ret.list[i].id
-- 			end
-- 		end
-- 		WWW_down_productions_by_list( list_ )
-- 	end
-- end

function cb_WWW_down_1000_productions( ret )
	var_dump( ret )
	
	local list_ = "";
	if ret and ret.list then
		local list ={};	
		for i=1, #ret.list do
			list_ = ret.list[i].id;
			list[i]=list_;
			SetRetList(""..ret.list[i].id,ret.list[i] );
		end
		SetAvatarModelPartList(list);
		DownloadAvatarModelFromServer();
	end
end


--下载指定列表的mod
function WWW_down_productions_by_list( plist_ )
	--获得1000的作品列表
	local url_ = g_http_root_map .. 'miniw/profile?act=get_production_detail_list&list=' .. plist_ .. '&' .. http_getS1Map();
	print("down url_="..url_);
	ns_http.func.rpc( url_, cb_WWW_down_productions_by_list );
end


local g_productions_root_path = "data/http/productions/"
local downloadErrorFile = {};

function cb_WWW_down_productions_by_list( ret )
	var_dump( ret )
	--[7]={["pos"]=7,["tp1"]=2,["url"]="http://indevelop.mini1.cn:8080/map/1/20180530/5c8030774fce3866a6bb7e4af5a9bdc9",
	     --["tp2"]=2,["_k_"]="1000_1500000007"}}
	if gFunc_getmd5(table.tostring(downloadErrorFile)) == gFunc_getmd5(table.tostring(ret)) then
		return;
	end

	downloadErrorFile = {};
	--获得文件中包含的md5
	local function get_url_last_md5( url_ )
		for i=#url_, 1, -1 do
			if  string.sub(url_, i, i) == '/' then
				return string.sub( url_, i+1 )
			end
		end
		return nil
	end

	if ret and #ret > 0 then
		local hint = getglobal("NewStoreFrameSkinPage3PartFilterTopDownloadHint");
		if not hint:IsShown() then
			hint:Show()
		end

		local tempNum = 0;
		for i=1, #ret do
			productions_1000_model_list = ret;
			if  ret[i] and ret[i].url and ret[i]._k_ then
				local md5_ = get_url_last_md5( ret[i].url )
				Log( "md5=" .. md5_ )
				
				--ns_http.func.downloadFile(download_url, obj.file_path, obj.check_md5, RespDownloadThumbnail, obj);
				local file_path = g_productions_root_path .. ret[i]._k_..".zip";
				
				local function cb_download_ok_( obj, errcode )
					print("cb_download_ok_=", i, errcode, obj)
					if errcode == 0 then
						var_dump(obj)
						unAvatarResFile(g_productions_root_path, ret[i]._k_)
					else
						table.insert(downloadErrorFile, obj);
					end 

					if i - tempNum > 9 then
						tempNum = i;
						updateAvatarPartInfoLayout();
					end

					if i >= #ret then
						hint:Hide();
						updateAvatarPartInfoLayout();
						
						if #downloadErrorFile > 0 then
							cb_WWW_down_productions_by_list(downloadErrorFile);
						end
					end	
				end

				if gFunc_isStdioFileExist(g_productions_root_path..ret[i]._k_..".zip") and gFunc_getSmallFileMd5(g_productions_root_path..ret[i]._k_..".zip") == md5_ then
					unAvatarResFile(g_productions_root_path, ret[i]._k_)
					if i >= #ret then
						hint:Hide();
					end
				else
					ns_http.func.downloadFile(ret[i].url, file_path, md5_, cb_download_ok_, ret[i])
				end
			end	
		end
	end	
end

function examine_assign_productions(uinInfo)
	print("examine_assign_productions=>", productions_1000_model_list);
	if productions_1000_model_list and #productions_1000_model_list > 10 then
		local uin = uinInfo.Uin;

		for i = 1, #(uinInfo.Info) do
			local modelID = uinInfo.Info[i].ModelID;
			AddAvatarPart(uin, modelID);
		end
		
	else
		examine_assign_productions_by_id(uinInfo);
	end
end

--下载指定列表的mod
function examine_assign_productions_by_id( uinInfo )
	print("examine_assign_productions_by_id", uinInfo)
	local list = "";
	for i = 1, #(uinInfo.Info) do
		if i == 1 then
			list = "1000_" .. uinInfo.Info[i].ModelID
		else
			list = list .. ",1000_" .. uinInfo.Info[i].ModelID
		end
	end

	print("examine_assign_productions_by_id==>", list)
    local url_ = g_http_root_map .. 'miniw/profile?act=get_production_detail_list&list=' .. list .. '&' .. http_getS1Map();
    ns_http.func.rpc( url_, cb_examine_assign_productions_by_list, uinInfo );
end

function cb_examine_assign_productions_by_list( ret, uinInfo )
	print("cb_examine_assign_productions_by_list", ret, uinInfo)
    var_dump( ret )
    --获得文件中包含的md5
    local function get_url_last_md5( url_ )
        for i=#url_, 1, -1 do
            if  string.sub(url_, i, i) == '/' then
                return string.sub( url_, i+1 )
            end
        end
        return nil
    end

    if ret and #ret > 0 then
		productions_1000_model_list = ret;
        for i=1, #ret do
            if  ret[i] and ret[i].url and ret[i]._k_ then
                local md5_ = get_url_last_md5( ret[i].url )

                local file_path = g_productions_root_path .. ret[i]._k_..".zip";

                local function cb_download_ok_( obj, errcode )
                	print("cb_download_ok_", obj, errcode)
                    var_dump(obj)
                    unAvatarResFile(g_productions_root_path, obj._k_)
                    AddAvatarPart(uinInfo.Uin, obj.pos)
                end

                if gFunc_isStdioFileExist(g_productions_root_path..ret[i]._k_..".zip") and gFunc_getSmallFileMd5(g_productions_root_path..ret[i]._k_..".zip") == md5_ then
                	unAvatarResFile(g_productions_root_path, ret[i]._k_)
                	AddAvatarPart(uinInfo.Uin, ret[i].pos)
                else
                    ns_http.func.downloadFile(ret[i].url, file_path, md5_, cb_download_ok_, ret[i] )
                end
            end
        end
    end
end
