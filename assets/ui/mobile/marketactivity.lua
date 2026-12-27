
-------market activity--------运营活动-----(utf-8)----------



ns_ma = {      -- namespace market activity

	CELL_HEIGHT      = 151,

	_GOTO_BTN_TYPE_  = 0,             --按钮类型

	_GET_BTN_TASK_ID_  = 1,           --任务ID

	open_cell_id     = 1,             --当前打开哪一页

	server_config    = {},
	ext_gift         = false,         --国庆2018活动配置

	reward_list      = {},
	server_config_start_game_out = {},    --oppo vivo需求

	reward_map       = {},            --奖励id到物品对应表

	activity_has_gift = false,

	server_qq_blue   = {},          --qq蓝钻
	server_qq_yellow = {},          --qq黄钻
	server_qq_member = {},          --qq会员
	server_7k7k      = {},          --7k7k vip

	need_press_action_task_id  = {},  --需要点击后才能领取的任务列表

	share_ma_task      = 0,           --share共享次数
	share_ma_task_max  = 2,           --默认最多两次 ns_version配置

	--任务完成后，可触发事件的事件列表
	--如果玩家的福利任务里有浇水 联网 在线时间任务，则会触发后续事件
	server_task_events = {};      --water  multigame  online_time

};


--切换账号后，清理数据
ns_ma.clear_data = function()

	ns_ma.reward_list = {}
	ext_gift = {}	
	
	server_config_start_game_out = {}
	reward_map = {}
	activity_has_gift = false
	
	need_press_action_task_id = {}
	server_task_events = {}
	
end


----xml functions-----------------------------------------------------------

---------------拉取次序----
-- advert

-- 1 奖励列表 reward_list
-- 2 ma_config
-- 3 qq_blue qq_yellow


--首次加载
function MarketActivityFrame_OnLoad()
	Log( "call MarketActivityFrame_OnLoad" );

	--this:setUpdateTime(1);

	--if  g_debug_ui == true then
		--g_debug_ui_hide = getglobal("MarketActivityFrame");
	--end
end


g_switch_uin = 0;   --用来统计切帐号

function WWW_file_MarketActivityFrame()
	Log("call WWW_file_MarketActivityFrame");

	--等待判断登录成功
	local cc = 0;
	while ( true )	do
		Log( "wait_sign cc=" .. cc );
		cc = cc+1;
		if  container and container.conn and container.conn.sign and container.conn.sign and #container.conn.sign > 32 then
			Log( "wait_sign cc=" .. cc .. ", sign=" .. container.conn.sign );
			break;
		end

		if cc > 10 then
			Log( "wait_sign cc=" .. cc .. ", sign=nil" );
			break;
		end

		threadpool:wait(1);
	end

	--设置全局s2
	local s2_, s2t_, pure_s2t_ = get_login_sign();
	CSOWorld:setS2(s2_, pure_s2t_);

	local uin_ = AccountManager:getUin();
	if  uin_ and uin_ >= 1000 then

		--统计切号事件
		if  g_switch_uin == 0 then
			g_switch_uin = uin_;
		elseif g_switch_uin == uin_ then
			--同样的号登录
		else
			--切号
			ns_ma.first_login_called = false;  --切号算首次登录

			local k = "switch_uin";
			local v = g_switch_uin .. '_' .. uin_;
			local http_req_url = g_http_root.."miniw/php_cmd?act=report&"..http_getS1(uin_).."&k="..k.."&v="..v;
			ns_http.func.rpc( http_req_url);  --发送http请求

			g_switch_uin = uin_;
		end

		ns_ma.func.MarketActivityFrame_get_reward_list();                       --先拉取奖励列表
	else
		Log( "MarketActivityFrame can not get uin_=" .. (uin_ or "nil") );
	end

end



function WWW_file_get_qq_vip()
	-- QQ大厅移动版 apiid = 47   QQ大厅PC版 apiid = 101
	local appid_ = ClientMgr:getApiId();
	if  appid_ == 47 or appid_ == 101 or appid_ == 116 then
		local file_name_, download_  = getLuaConfigFileInfo( "qq_blue" );
		ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['qq_blue'],    WWW_file_get_qq_blue_callback, "cdn" );      --拉取蓝钻config
	elseif appid_ == 109 then
		local file_name_, download_  = getLuaConfigFileInfo( "qq_yellow" );
		ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['qq_yellow'],  WWW_file_get_qq_yellow_callback, "cdn" );      --拉取黄钻config
	elseif IsShouQChannel(appid_) then
		local file_name_, download_  = getLuaConfigFileInfo( "qq_member" );
		ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['qq_member'],  WWW_file_get_qq_member_callback, "cdn" );      --拉取qq会员
	elseif appid_ == 122 then
		local file_name_, download_  = getLuaConfigFileInfo( "7k7k" );
		ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['7k7k'],       WWW_file_get_7k7k_callback, "cdn" );      --拉取7k7k
	else
		--没有vip
	end
end


function WWW_file_get_qq_blue_callback( server_data_ )
	Log("call WWW_file_get_qq_blue_callback");
	ns_ma.server_qq_blue = server_data_;
end

function WWW_file_get_qq_yellow_callback( server_data_ )
	Log("call WWW_file_get_qq_yellow_callback");
	ns_ma.server_qq_yellow = server_data_;
end

function WWW_file_get_qq_member_callback( server_data_ )
	Log("call WWW_file_get_qq_member_callback");
	ns_ma.server_qq_member = server_data_;
	var_dump( ns_ma.server_qq_member )
end

function WWW_file_get_7k7k_callback( server_data_ )
	Log("call WWW_file_get_7k7k_callback");
	ns_ma.server_7k7k = server_data_;
end


--完成浇水任务
function WWW_ma_water()
	if  ns_ma.server_task_events["water"] then
		--有浇水任务
	else
		return;
	end

	--只浇水一次
	if  ns_ma.water_ma_task then
		do return end;
	end
	ns_ma.water_ma_task = true;


	local uin_ = AccountManager:getUin();
	if  uin_ and uin_ >= 1000  then
		local reward_list_url_ = g_http_root .. 'miniw/php_cmd?act=set_ma_task&user_action=water&' .. http_getS1();
		Log( reward_list_url_ );
		ns_http.func.rpc_string( reward_list_url_, ns_ma.func.download_callback_empty, nil, nil, true );           --加载lua内容
	else
		Log( "water can not get uin_=" .. (uin_ or "nil") );
	end
end


--完成进入联网游戏任务
function  WWW_ma_multigame()
	if  ns_ma.server_task_events["multigame"] then
		--有联网任务
	else
		return;
	end

	--只上报一次
	if  ns_ma.multigame_ma_task then
		do return end;
	end
	ns_ma.multigame_ma_task = true;

	local uin_ = AccountManager:getUin();
	if  uin_ and uin_ >= 1000  then
		local reward_list_url_ = g_http_root .. 'miniw/php_cmd?act=set_ma_task&user_action=multigame&' .. http_getS1();
		Log( reward_list_url_ );
		ns_http.func.rpc_string( reward_list_url_, ns_ma.func.download_callback_empty, nil, nil, true );           --加载lua内容
	else
		Log( "multigame can not get uin_=" .. (uin_ or "nil") );
	end
end



--从游戏中心调起游戏完成活动任务  out:外部调用者名称
function  WWW_ma_start_game_out( out )
	--只能调用一次
	if  ns_ma.start_game_out then
		do return end;
	end
	ns_ma.start_game_out = true;

	local uin_ = AccountManager:getUin();
	if  uin_ and uin_ >= 1000  then
		local reward_list_url_ = g_http_root .. 'miniw/php_cmd?act=set_ma_task&user_action=start_game_out&out=' .. out .. '&' .. http_getS1();
		Log( reward_list_url_ );
		ns_http.func.rpc_string( reward_list_url_, ns_ma.func.download_callback_empty, nil, nil, true );           --加载lua内容
	else
		Log( "start_game_out can not get uin_=" .. (uin_ or "nil") );
	end
end



--点击一次分享
function  WWW_ma_press_share(msg)
	if  ns_ma.server_task_events["share"] then
		--有share任务
	else
		Log("no share task")
		return;
	end

	if  ns_ma.share_ma_task >= ns_ma.share_ma_task_max then
		Log("share task max")
		do return end;
	end

	local uin_ = AccountManager:getUin();
	if  uin_ and uin_ >= 1000  then
		local reward_list_url_ = g_http_root .. 'miniw/php_cmd?act=set_ma_task&user_action=share&share_msg=' .. msg .. "&" .. http_getS1();
		Log( reward_list_url_ );
		ns_http.func.rpc_string( reward_list_url_, ns_ma.func.download_callback_empty, nil, nil, true );           --加载lua内容
		ns_ma.share_ma_task = ns_ma.share_ma_task + 1
	else
		Log( "share can not get uin_=" .. (uin_ or "nil") );
	end
end



--完成在线时长任务
function  WWW_ma_online_time()
	Log( "call WWW_ma_online_time" );

	if  ns_ma.server_task_events["online_time"] then
		--有在线时长任务
	else
		return;
	end

	--计算在线时长
	local now_        = getServerNow();
	local time_start_ = getkv( "online_time_start", "online_count" ) or g_client_start;
	local time_count_ = getkv( "online_time_count", "online_count" ) or 0;

	if  now_ - time_start_ < 86400 then
		--未跨天
		time_count_  = time_count_ + (now_ - time_start_);
	else
		--跨天清零
		time_count_  = now_ - g_client_start;
	end

	setkv( "online_time_start", now_, "online_count" )   --记录下次计时时间

	if  time_count_ < ns_ma.server_task_events["online_time"] then
		-- 未完成
		Log( "unfinish online_time:" .. time_count_ .. "/" .. ns_ma.server_task_events["online_time"] );
		setkv( "online_time_count", time_count_, "online_count" ) ;
		do return end;
	end

	--完成
	setkv( "online_time_start", nil, "online_count" );
	setkv( "online_time_count", nil, "online_count" );


	local uin_ = AccountManager:getUin();
	if  uin_ and uin_ >= 1000  then
		local reward_list_url_ = g_http_root .. 'miniw/php_cmd?act=set_ma_task&user_action=online_time&online_time=' .. time_count_ .. '&' .. http_getS1();
		Log( reward_list_url_ );
		ns_http.func.rpc_string( reward_list_url_, ns_ma.func.download_callback_empty, nil, nil, true );           --加载lua内容
	else
		Log( "multigame can not get uin_=" .. (uin_ or "nil") );
	end

end


--玩指定的地图任务 (世界杯地图)
function  WWW_ma_play_map( from_wid_ )
	local ret_, wid_ = check_wid( from_wid_ )
	if  not ret_ then
		return
	end

	if  ns_ma.server_task_events.play_map and ns_ma.server_task_events.play_map[wid_] then
		--有play_map任务
		ns_ma.server_task_events.play_map[wid_] = ns_ma.server_task_events.play_map[wid_] + 1
		if  ns_ma.server_task_events.play_map[wid_] > 1 then   --0+1
			Log("ignore play_map " .. wid_ .. ", cc=" .. ns_ma.server_task_events.play_map[wid_] )
			return   --已经完成
		end
	else
		return  --没有该地图任务
	end


	local uin_ = AccountManager:getUin();
	if  uin_ and uin_ >= 1000  then
		local reward_list_url_ = g_http_root .. 'miniw/php_cmd?act=set_ma_task&user_action=play_map&wid='..wid_..'&' .. http_getS1();
		Log( reward_list_url_ );
		ns_http.func.rpc_string( reward_list_url_, ns_ma.func.download_callback_empty, nil, nil, true );           --加载lua内容
	else
		Log( "play_map can not get uin_=" .. (uin_ or "nil") );
	end
end







--设置QQ会员事件 (当有会员的时候)
--WWW_ma_qq_member_action( open_id, is_qq_member_vip,  1, call_back ) 设置会员
--WWW_ma_qq_member_action( open_id, share,      1, call_back ) 分享
--WWW_ma_qq_member_action( open_id, add_friend, 1, call_back ) 加好友
function  WWW_ma_qq_member_action( open_id, k, v, call_back )
	local uin_ = AccountManager:getUin() or get_default_uin();
	if  uin_ and uin_ >= 1000  then
		--user_action=qq_member openId=XXXX is_member=1

		--open_id 和 uin加密
		local openIdA = gFunc_getmd5( open_id .. '#ou#' .. uin_ )
		local reward_list_url_ = g_http_root .. 'miniw/php_cmd?act=set_ma_task&user_action=qq_member&openId=' .. open_id
											 .. '&' .. k .. '=' .. v
		                                     .. '&openIdA=' .. openIdA
		                                     .. '&' .. http_getS1();
		Log( reward_list_url_ );
		if  k == 'is_qq_member_vip' then
			ns_http.func.rpc       ( reward_list_url_, call_back, nil, nil, true );   --return table
		else
			ns_http.func.rpc_string( reward_list_url_, call_back, nil, nil, true );   --return string
		end
	else
		Log( "multigame can not get uin_=" .. (uin_ or "nil") );
	end
end



function sort_table_gift()
	if  ns_ma.server_config and ns_ma.reward_list then

		function sort_gift( a, b )
			local aa = 1;
			local bb = 1;
			if  ns_ma.reward_list[a.id]  and  ns_ma.reward_list[a.id].stat  then
				if     ns_ma.reward_list[a.id].stat == 2 then
					aa = 0
				elseif ns_ma.reward_list[a.id].stat == 1 then
					aa = 2
				else
					aa = 1
				end
			end

			if  ns_ma.reward_list[b.id]  and  ns_ma.reward_list[b.id].stat  then
				if     ns_ma.reward_list[b.id].stat == 2 then
					bb = 0
				elseif ns_ma.reward_list[b.id].stat == 1 then
					bb = 2
				else
					bb = 1
				end
			end


			if  aa == bb then
				return a.id < b.id
			else
				return aa > bb
			end

		end


		for page=1,   #ns_ma.server_config do
			table.sort(ns_ma.server_config[page], sort_gift )  	--table排序
		end

	end

end






function MarketActivityFrame_OnShow()
	Log( "call MarketActivityFrame_OnShow" );

	if  false and ClientMgr:getApiId() == 999 then
		if  HttpDownloader and HttpDownloader.downloadHttpFileHttps then
			Log( "call downloadHttpFileHttps" )
			local function cb_( ret )
				Log( "downloadHttpFileHttps cb=" .. (ret or 'nil') )
			end

			local https_header = "Content-Type: application/json; charset=utf-8";
			local t_needTranslate_data={};
			t_needTranslate_data.q="qq" .. math.random(1000000,2000000);
			t_needTranslate_data.target = "zh-cn";
			local postData = JSON:encode(t_needTranslate_data);

											  --url_, callback_, user_data_, pri_, post_, header_, ca_path_
			ns_http.func.rpc_string_raw_https( "https://www.sogou.com/", cb_, nil, true, postData, https_header )
		end
	end


	getglobal("MarketActivityFrameMABtn"):Checked();
	getglobal("MarketActivityFrameMABtn"):Disable();

	if  SetSlidingFrameState then
		SetSlidingFrameState(false);
	end

	--parentFuli1
	for i=1, 10 do
		-- <Anchor point="topleft" relativePoint="topleft" relativeTo="$parentLeftBkg" >  --MarketActivityFrameContentSliderBoxPlane
		getglobal("MarketActivityFrameFuli" .. i):SetPoint("topleft", "MarketActivityFrameFuliSliderBoxPlaneFuli", "topleft", 5, (i-1)*90);
	end

	ns_ma.func.resetMAUI();
	UpdateMarketActivityGNBtnRedTag();

	if  ClientCurGame:isInGame() then
		if not getglobal("MarketActivityFrame"):IsReshow() then
			ClientCurGame:setOperateUI(true);
		end
	end

	local page = ns_ma.open_cell_id or 1
	if  ns_ma.server_config[page] then
		local id_
		if  ns_ma.server_config[page].id then
			id_ = ns_ma.server_config[page].id
		elseif ns_ma.server_config[page][1] and ns_ma.server_config[page][1].id then
			id_ = ns_ma.server_config[page][1].id
		end

		if  id_ then
			ns_td_exposure_click.add( 1601, id_ )  --福利点击 上报大分类
		end
	end

	for i=1, #ns_ma.server_config do
		if  ns_ma.server_config[i].id then
			ns_td_exposure_click.add( 1602, ns_ma.server_config[i].id )  --福利曝光 上报大分类
		end
	end

end



function MarketActivityFrame_OnHide()
	if  SetSlidingFrameState then
		SetSlidingFrameState(true);
	end

	if  ClientCurGame:isInGame() then
		if not getglobal("MarketActivityFrame"):IsRehide() then
		   ClientCurGame:setOperateUI(false);
		end
	end
end


function MarketActivityFrame_OnEvent()
end


function MarketActivityFrame_OnUpdate()
	--auto_refresh_xml( "ui/mobile/marketactivity.xml" );
end

---------------------------------------------------------------------------

--关闭活动页面
function MarketActivityFrameBackBtn_OnClick()
	Log( "call MarketActivityFrameBackBtn_OnClick" );
	getglobal("MarketActivityFrame"):Hide();
	ns_td_exposure_click.report_all();
end


--切换活动
function MAFFuli_OnClick()
	local id = this:GetClientID();
	Log( "call MAFFuli_OnClick, id=" .. id );
	ns_ma.func.resetMAUI(id);
	UpdateMarketActivityGNBtnRedTag();


	if  ns_ma.server_config[id] then
		local id_
		if  ns_ma.server_config[id].id then
			id_ = ns_ma.server_config[id].id
		elseif ns_ma.server_config[id][1] and ns_ma.server_config[id][1].id then
			id_ = ns_ma.server_config[id][1].id
		end

		if  id_ then
			ns_td_exposure_click.add( 1601, id_ )  --福利点击 上报大分类
		end


		--是否有广告(统计上报)
		for i=1, #ns_ma.server_config[id] do
			if  ns_ma.server_config[id][i] and ns_ma.server_config[id][i].id then
				local task_id_ = ns_ma.server_config[id][i].id
				if  ns_ma.reward_list[task_id_] then
					if  ns_ma.reward_list[task_id_].has_ad then
						StatisticsAD('show', 9);
						break;
					elseif  ns_ma.reward_list[task_id_].has_ad15 then
						StatisticsAD('show', 15);
						break;
					end
				end
			end
		end
	end

end


--用来做活动跳转
function jump_MAFFuli_OnClick(id_)
	ns_ma.func.resetMAUI(id_);
	UpdateMarketActivityGNBtnRedTag();
	local slide_ = getglobal("MarketActivityFrameContentSliderBox");
	slide_:resetOffsetPos();
end


--function MAFCellBtn_OnClick()
	--Log( this:GetName() .. ", id=" .. this:GetClientID() );
--end


--跳转商店按钮
function MAFBtnGoto_OnClick()

	local btn_goto_type = this:GetClientUserData( ns_ma._GOTO_BTN_TYPE_ );

	local task_id_ = this:GetClientID()

	Log( this:GetName() .. ", id=" .. task_id_ .. ", btn_type=" .. btn_goto_type );

	--是否有id事件
	if  task_id_ > 0 then
		if  ns_ma.need_press_action_task_id[ task_id_ ] then
			ns_ma.need_press_action_task_id[ task_id_ ].pressed = 1
			--需要刷新UI
			UpdateMarketActivityGNBtnRedTag()
		end
	end

	if  tonumber(btn_goto_type) < 90 then   --99 98
		--隐藏奖励frame
		getglobal("MarketActivityFrame"):Hide();
	end
	global_jump_ui( btn_goto_type, this:GetClientString() );

end


--完成了购买事件
function MAFB_finish_buy()
	if  ns_ma.server_task_events and ns_ma.server_task_events.buy then
		ns_ma.func.MarketActivityFrame_get_reward_list();
	end
end



--领取奖励按钮
function MAFBtnGet_OnClick()
    local this = this
	--ns_ma.func.resetMAUI(id);

	local task_id = this:GetClientUserData( ns_ma._GET_BTN_TASK_ID_ );


	local gift_ = ns_ma.server_config[ns_ma.open_cell_id][this:GetParentFrame():GetClientID()].gift;
	--如果服务发来奖励
	if  ns_ma.reward_list[task_id] and ns_ma.reward_list[task_id].gift then
		gift_ = ns_ma.reward_list[task_id].gift;
	end

	--检查仓库是否已满
	local t_reward_id = {};
	for i=1,#(gift_) do
		table.insert(t_reward_id,gift_[i].id);
	end
	if AccountManager.itemlist_can_add and not AccountManager:itemlist_can_add(t_reward_id) then
		StashIsFullTips();
		return;
	end

	local function cb_requestAward()
		ns_ma.func.requestAward( task_id, ns_ma.open_cell_id, this:GetParentFrame():GetClientID() );

		--将这个任务设置为已经领取
		if  ns_ma.reward_list[task_id] and ns_ma.reward_list[task_id].stat then
			ns_ma.reward_list[task_id].stat = 2;  --已经领取
		end

		--this:Disable();
		this:SetChecked(false);
		UpdateMarketActivityGNBtnRedTag();

		--如果是continued任务 再次拉取福利
		if  ns_ma.reward_list[task_id].static and ns_ma.reward_list[task_id].static.continued then
			ns_ma.func.MarketActivityFrame_get_reward_list( "continued=1" );
		end
	end


	local function cb_requestAward_ad_got()
		Log("call cb_requestAward_ad_got")
		StatisticsAD('finish', 9);
		cb_requestAward()
	end

	if  ns_ma.reward_list[task_id].has_ad then
		Log("has_ad pressed")
		local curWatchADType, id = t_ad_data.getWatchADIDAndType(9);
		if  curWatchADType then
			Log( "curWatchADType=" .. curWatchADType .. ", id=" .. id )
			t_ad_data.curADCallBack = cb_requestAward_ad_got;
			StatisticsAD('onclick', 9);
			ClientMgr:reqSdkAD(curWatchADType, id, 9)
		else
			Log("no curWatchADType")   	--无广告
		end
	elseif  ns_ma.reward_list[task_id].has_ad15 then
		--点击了vivo广告 15
		Log("has_ad15 pressed Get")
		cb_requestAward();
	else
		Log("has_ad false")
		cb_requestAward();
	end

end



--增加或者减少积分 10003
function add_guoqing201810_score( add_ )
	if  ns_ma.ext_gift and	
		ns_ma.ext_gift.user_data and 
		ns_ma.ext_gift.user_data.guoqing201810 and
		ns_ma.ext_gift.user_data.guoqing201810.score then		
		ns_ma.ext_gift.user_data.guoqing201810.score = ns_ma.ext_gift.user_data.guoqing201810.score + add_	
	end
end





--红点提示
function UpdateMarketActivityGNBtnRedTag()
	Log( "call UpdateMarketActivityGNBtnRedTag" );
	--lobby上的按钮
	local has_gift_ = false;

	--var_dump( ns_ma.server_config );

	--左侧五个按钮 page
	if  #ns_ma.server_config > 0  then
		for i=1, 10 do
			if i <= #ns_ma.server_config then
				getglobal( "MarketActivityFrameFuli" .. i .. "RedTag"):Hide();

				for j=1, #ns_ma.server_config[i] do
					for k, v in pairs(ns_ma.reward_list) do
						if k == ns_ma.server_config[i][j].id then
							--Log( "task=" .. k .. " / stat=" .. (v.stat or "0") );
							if v.stat == 1 then
								getglobal( "MarketActivityFrameFuli" .. i .. "RedTag"):Show();
								has_gift_ = true;   --右侧条有红点，需要展示入口红点
							end
						end
					end
				end
			end
		end
	end



	-- 如果page左侧按钮有红点，则图标也显示红点
	if  has_gift_ then
		getglobal(        "AdvertFrameMABtnRedTag"):Show();         --福利
		getglobal("MarketActivityFrameMABtnRedTag"):Show();         --福利
		getglobal(      "ActivityFrameMABtnRedTag"):Show();         --福利
	else
		getglobal(        "AdvertFrameMABtnRedTag"):Hide();
		getglobal("MarketActivityFrameMABtnRedTag"):Hide();
		getglobal(      "ActivityFrameMABtnRedTag"):Hide();
	end


	--活动按钮
	if  ns_ma.activity_has_gift == true or isTreasuryCanExchange() then
		getglobal(        "AdvertFrameACTBtnRedTag"):Show();         --活动
		getglobal("MarketActivityFrameACTBtnRedTag"):Show();         --活动
		getglobal(      "ActivityFrameACTBtnRedTag"):Show();         --活动
	else
		getglobal(        "AdvertFrameACTBtnRedTag"):Hide();
		getglobal("MarketActivityFrameACTBtnRedTag"):Hide();
		getglobal(      "ActivityFrameACTBtnRedTag"):Hide();
	end


	if has_gift_ or ns_ma.activity_has_gift or isTreasuryCanExchange() then
		getglobal("GongNengFrameActivityGNBtnRedTag"):Show();
		getglobal("MiniLobbyFrameTopActivityRedTag"):Show();
	else
		getglobal("GongNengFrameActivityGNBtnRedTag"):Hide();
		getglobal("MiniLobbyFrameTopActivityRedTag"):Hide();
	end


	--右侧按钮列表
	local page = ns_ma.open_cell_id;
	if  ns_ma.server_config and #ns_ma.server_config > 0 then

		--第几个按钮
		if ns_ma.server_config[page] and #ns_ma.server_config[page] > 0 then

			for i=1, 20 do
				if i <= #ns_ma.server_config[page] then

					getglobal( "MAFSlideCell" .. i .. "Get"):SetChecked(true);
					getglobal( "MAFSlideCell" .. i .. "Get"):Disable();
					getglobal( "MAFSlideCell" .. i .. "GetText"):SetTextColor(150, 150, 150);

					local getBtnName   = getglobal( "MAFSlideCell" .. i .. "GetText");
					local getBtnNormal = getglobal( "MAFSlideCell" .. i .. "GetChecked");

					getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
					getBtnNormal:SetTexUV("hdfl_btn_lq02.png");


					local time_out_ = false;
					local end_time_ = uu.get_time_stamp( ns_ma.server_config[page][i].end_time );
					if  end_time_ < os.time() then	--过期
						getglobal( "MAFSlideCell" .. i .. "GetText"):SetTextColor(150, 160, 150);
						getglobal( "MAFSlideCell" .. i .. "GetText"):SetText(DefMgr:getStringDef(3412) );   --已过期
						time_out_ = true;
					else
						--goto按钮文字和领取按钮文字
						if  ns_ma.server_config[page][i].action_txt then
							getglobal("MAFSlideCell" .. i  .. "GotoText"):SetText( ns_ma.server_config[page][i].action_txt );
						end

						if  ns_ma.server_config[page][i].get_txt then
							getglobal("MAFSlideCell" .. i  .. "GetText"):SetText( ns_ma.server_config[page][i].get_txt );
						else
							getglobal( "MAFSlideCell" .. i .. "GetText"):SetText(DefMgr:getStringDef(3028));       --领取奖励
						end

						local gotoBtnNormal = getglobal( "MAFSlideCell" .. i .. "GotoNormal");
						if  gotoBtnNormal then
							gotoBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
							gotoBtnNormal:SetTexUV("hdfl_btn_tz.png");
						end

					end


					--red tag
					for k, v in pairs(ns_ma.reward_list) do

						--Log( "1=" .. k .. " / " .. ns_ma.server_config[page][i].id .. " / stat2=" .. (v.stat or "") );

						if k == ns_ma.server_config[page][i].id then
							--var_dump( v );
							if  v.show_txt then
								getglobal("MAFSlideCell" .. i .. "Title"):SetText( ns_ma.server_config[page][i].title .. " " .. v.show_txt );
							end

							--是否需要点击后才能领取
							local stat_ = v.stat
							if  ns_ma.server_config[page][i].need_press_action == 1 then
								--var_dump( ns_ma.need_press_action_task_id )
								if  stat_ == 1 then
									if  ns_ma.need_press_action_task_id[ k ] and ns_ma.need_press_action_task_id[ k ].pressed == 1 then
										--已经点击
									else
										--未点
										stat_ = 0
										local gotoBtnNormal = getglobal( "MAFSlideCell" .. i .. "GotoNormal");
										if  gotoBtnNormal then
											gotoBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
											gotoBtnNormal:SetTexUV("hdfl_btn_lq01.png");
										end
									end
								end
							end

							--Log( "2=" .. k .. " / " .. ns_ma.server_config[page][i].id .. " / stat2=" .. (stat_ or "") );

							if  stat_ == 1 then			--可领
								getglobal( "MAFSlideCell" .. i .. "Get"):SetChecked(false);
								getglobal( "MAFSlideCell" .. i .. "Get"):Enable();
								getglobal( "MAFSlideCell" .. i .. "GetText"):SetTextColor(255, 255, 255);

								if  time_out_ == true then
									getglobal( "MAFSlideCell" .. i .. "GetText"):SetText(DefMgr:getStringDef(3028));       --领取奖励
								end

							elseif stat_ == 2 then		--已领
								--getglobal( "MAFSlideCell" .. i .. "GetText"):SetTextColor(150, 160, 150);
								--getglobal( "MAFSlideCell" .. i .. "GetText"):SetText(DefMgr:getStringDef(3411));           --已领取

								getBtnName:SetTextColor( 118, 96, 64 );
								getBtnName:SetText(DefMgr:getStringDef(3411));
								getBtnNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
								getBtnNormal:SetTexUV("dljl_ylq01.png");

							else
								--不能领取
							end

							break;
						end
					end


				end
			end
		end
	end


	if  if_showOppoVivoRedTag() then
		getglobal("MiniLobbyFrameTopChannelRewardBtnRedTag"):Show();
	else
		getglobal("MiniLobbyFrameTopChannelRewardBtnRedTag"):Hide();
	end

end



--是否显示红点 oppo和vivo渠道单独奖励
function  if_showOppoVivoRedTag()
	var_dump(ns_ma.server_config_start_game_out);
	if  ns_ma.server_config_start_game_out and ns_ma.server_config_start_game_out.id then
		local id_ = ns_ma.server_config_start_game_out.id
		if  ns_ma.reward_list and ns_ma.reward_list[ id_ ] and ns_ma.reward_list[ id_ ].stat == 1 then
			return true
		end
	end
	return false
end


--设置玩地图info 描述信息
function ns_ma.ma_play_map_set_enter( info_ )
	--Log("call ma_play_map_set_enter")
	--var_dump( info_ )
	ns_ma.play_map_info = info_
end


--开始玩某一个地图
function ns_ma.play_map_report()
	local fromowid, gameLabel = 0, 0
	local worldDesc = AccountManager:getCurWorldDesc();
	if  worldDesc then
		--自建游戏(单机或联网) 能拿到 worldDesc
		Log( "ma_play_map: worldDesc fromowid=" .. worldDesc.fromowid .. ", worldid="  .. worldDesc.worldid )
		fromowid, gameLabel = worldDesc.fromowid, worldDesc.gameLabel
	else
		--联网游戏模式
		--fromowid, gameLabel 在ns_ma.play_map_info里设置
		if  ns_ma.play_map_info then
			if  ns_ma.play_map_info.fromowid then
				fromowid = ns_ma.play_map_info.fromowid
			end

			if  ns_ma.play_map_info.gamelabel then
				gameLabel = ns_ma.play_map_info.gamelabel
			end
		end
	end

	--进行任务上报
	WWW_ma_play_map( fromowid )

	--进入游戏上报
	if  not ns_ma.play_map_info and worldDesc ~= nil then
		Log( "ERROR: play_map can not set where enter" )
		if  worldDesc.fromowid == 0  then
			--新建立的图 未分享
		elseif  worldDesc.fromowid == worldDesc.worldid then
			--玩家还没上传的图
		else
			Log( debug.traceback())
			assert( false )   --ma_play_map_set_enter
		end
	else
		NotifyServerWhenEnterMap(fromowid, gameLabel, ns_ma.play_map_info );
		ns_ma.play_map_info = nil  --上报完成后清理
	end

end


-----------------------------------逻辑函数部分--------------------



ns_ma.func =         --避免和其他全局函数冲突
{
	MarketActivityFrame_get_reward_list = function( add_string_ )
		--Log( debug.traceback() )

		--Log("call MarketActivityFrame_get_reward_list--------------");
		local uin_ = AccountManager:getUin();
		if  uin_ and uin_ >= 1000  then
			local reward_list_url_ = g_http_root .. 'miniw/php_cmd?act=get_reward_list&' .. http_getS1();
			if  add_string_ then
				reward_list_url_ = reward_list_url_ .. "&" .. add_string_
			end

			if  not ns_ma.first_login_called then
				ns_ma.first_login_called = true;

				--first login add lg=1 and acc info
				reward_list_url_ = reward_list_url_ .. '&lg=1&phe=' .. (ns_data.patch_hotfix_error or 0)

				local check_sum_str_ = ""

				if  AccountManager.recharge_minicoin_total then
					local minicoin_ = AccountManager:recharge_minicoin_total() or 0
					if  minicoin_ > 0 then
						reward_list_url_ = reward_list_url_ .. '&tk1=' .. minicoin_
						check_sum_str_ = check_sum_str_ .. "_" .. minicoin_
					end
				end

				if  AccountManager.get_account_create_time then
					local t_ = AccountManager:get_account_create_time() or 0
					if  t_ > 0 then
						reward_list_url_ = reward_list_url_ .. '&tk2=' .. t_
						check_sum_str_ = check_sum_str_ .. "_" .. t_
					end
				end

				if  #check_sum_str_ > 0 then
					reward_list_url_ = reward_list_url_ .. '&tks=' .. ns_http_sec.get_tk_sum(check_sum_str_)
				end

			end
			--Log( "============" .. reward_list_url_ );
			ns_http.func.rpc( reward_list_url_, ns_ma.func.downloadRewardList_callback, nil, nil, true );           --加载lua内容
		else
			Log( "can not get uin_=" .. (uin_ or "nil") );
		end

	end,



	downloadRewardList_callback = function( reward_data_ )
		Log( "call downloadRewardList_callback" );
		--var_dump( reward_data_ );
		if  reward_data_ then
			if  reward_data_.s_time then
				local s_time_ = tonumber( reward_data_.s_time ) or 0;
				if  s_time_ and s_time_>1000000000 then
					setServerNow(s_time_);
					local st_ = getServerNow();
					Log( "server_time=" .. st_ .. ", cnow=" .. os.time() .. ", int=" .. g_server_interval );

					--成功获得了服务器时间，进行定期任务
					check_clearThumbFile();
				end
			end

			ns_ma.reward_list = reward_data_;

			ns_ma.s2 = reward_data_.s2 or "null";
			ns_ma.s3 = reward_data_.s3 or "null";
			UpdateMarketActivityGNBtnRedTag();   --运营福利任务红点
			UpdateVipRewards();  --蓝钻vip
			UpdateChannelRewardReceiveBtnState();
		else
			Log( "ret is not a table." );
		end

		local file_name_, download_  = getLuaConfigFileInfo( "ma_config" );
		ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['ma_config'], ns_ma.func.downloadLua_callback, "cdn" );      --拉取福利列表
	end,




	downloadLua_callback = function( server_data_ )
		Log( "call ma downloadLua_callback" );

		if  not server_data_ then
			return
		end

		if  server_data_.ext_gift then
			ns_ma.ext_gift = server_data_.ext_gift   --各种活动配置 国庆2018
			Log( "ns_ma.ext_gift==========" )
			--国庆活动记录 服务器玩家数据
			if  ns_ma.reward_list and  ns_ma.reward_list.guoqing201810 then
				ns_ma.ext_gift.user_data = ns_ma.ext_gift.user_data or {}
				ns_ma.ext_gift.user_data.guoqing201810 = ns_ma.reward_list.guoqing201810
			end

			--过滤语言
			if  get_game_lang() > 0 then
				if  ns_ma.ext_gift.guoqing201810 then
					resetLangText( ns_ma.ext_gift.guoqing201810, "title" );
					resetLangText( ns_ma.ext_gift.guoqing201810, "txt1" );
					resetLangText( ns_ma.ext_gift.guoqing201810, "txt2" );					
				end
			end
		end

		local now_ = getServerNow();

		--过滤语言
		if  get_game_lang() > 0 then
			for i=1, #server_data_ do
				resetLangText( server_data_[i], "title" );
				for j=1, #server_data_[i] do
					resetLangText( server_data_[i][j], "title" );
					resetLangText( server_data_[i][j], "content" );
					resetLangText( server_data_[i][j], "time" );
					resetLangText( server_data_[i][j], "action_txt" );
					resetLangText( server_data_[i][j], "get_txt" );
					if  server_data_[i][j].gift and server_data_[i][j].gift.txt then
						resetLangText( server_data_[i][j].gift, "txt" );
					end
				end
			end
		end


		--按时间，号码，渠道号过滤一次
		local  can_show_data_= {};
		for i=1, #server_data_ do
			local new_page = {};

			for j=1, #server_data_[i] do
				local task_ = server_data_[i][j];
				if  ns_ma.func.check_can_show( task_ ) then
					table.insert( new_page, task_ );
				end
			end

			if #new_page > 0 then
				new_page.title = server_data_[i].title;
				new_page.color = server_data_[i].color;
				new_page.id    = server_data_[i].id;
				table.insert( can_show_data_, new_page );
			end

		end

		ns_ma.server_config = can_show_data_;
		print("kekeke ns_ma.server_config")
		var_dump(ns_ma.server_config)
		--var_dump( ns_ma.server_config );

		sort_table_gift();

		ns_ma.server_task_events = {};

		--过滤一次奖励, 并找出可能触发后续时间的task
		--local  can_show_reward_list_ = {};
		for i=1, #ns_ma.server_config do
			for j=1, #ns_ma.server_config[i] do

				local stat_ = 0;

				local id_ = ns_ma.server_config[i][j].id;
				if  id_ and ns_ma.reward_list[ id_ ] then

					--need_press_action 未点击领取按钮的情况下，不能领取
					if  ns_ma.server_config[i][j].need_press_action == 1 then
						--raw_stat not set
						if  ns_ma.reward_list[ id_ ].stat == 1 then
							if  not ns_ma.need_press_action_task_id[ id_ ] then
								ns_ma.need_press_action_task_id[ id_ ] = { pressed=0 }
							end
						end
					end

					stat_ = ns_ma.reward_list[ id_ ].stat or 0;

				end

				--check server_task_events
				local task_ = ns_ma.server_config[i][j];
				if  task_ and task_.task_conditions then
					if  stat_ == 0 then
						--未完成状态
						for k, v in pairs( task_.task_conditions ) do
							--if  k == "water" or k=="multigame" or k=="online_time" or k=="share" or k=="play_map" then
							if  k then
								--时间范围内
								if  task_.start_time and task_.end_time then
									local start_time_ = uu.get_time_stamp( task_.start_time );
									local end_time_   = uu.get_time_stamp( task_.end_time );

									if  start_time_ <= now_ and now_ <= end_time_ then
										Log( "add new server_task_events=" .. k .. ", task_id=" .. task_.id );
										--有事件任务
										if  k == "play_map" then
											--每个地图ID需要区分
											ns_ma.server_task_events.play_map = ns_ma.server_task_events.play_map or {}
											local ret_, wid_ = check_wid( v )
											if  ret_ then
												ns_ma.server_task_events.play_map[ wid_ ] = 0  --完成了0次
											end
										else
											ns_ma.server_task_events[ k ] = v;
										end
									end

								end
							end
						end
					end
				end
			end
		end


		Log( "show server_task_events===========" );
		var_dump( ns_ma.server_task_events );
		--ns_ma.reward_list = can_show_reward_list_;


		--左侧十个按钮
		if  #ns_ma.server_config > 0  then

			for i=1, 10 do
				if i <= #ns_ma.server_config then
					getglobal( "MarketActivityFrameFuli" .. i ):Show();

					if  ns_ma.server_config[i].title then
						getglobal( "MarketActivityFrameFuli" .. i .. "Title"):SetText( ns_ma.server_config[i].title );						
					end
				else
					getglobal( "MarketActivityFrameFuli" .. i ):Hide();
				end

			end
		end

		ns_ma.func.resetMAUI();

		GongNengFrame_OnShow();              --刷新图标
		UpdateMarketActivityGNBtnRedTag();   --运营福利任务红点

		--刷新渠道特权奖励按钮
		UpdateChannelRewardBtn();
	end,


	--请求服务器获得第 open_cell_id 项活动的第 item_id 个项奖励
	requestAward = function( task_id, open_cell_id, item_id )
		Log( "requestAward: task_id=" .. (task_id or "nil") .. ", page=" .. (open_cell_id or "nil") .. ", itemid=" .. (item_id or "nil") );

		if task_id and task_id > 0 then
			local result, avatorList = AccountManager:getAccountData():notifyServerReceiveAward( task_id );
			if result == 0 then

				Log("award unlocked!");
				--ShowGameTips(GetS(3401), 5);
				ClientMgr:playSound2D("sounds/ui/info/book_seriesunlock.ogg", 1);


				local reward_list = ns_ma.reward_map[task_id] or {};

				var_dump(reward_list);
				--local num = tostring(#(reward_list));
				--ShowGameTips("award unlocked! num:"..num, 3);

				--LLDO:已拥有的avator装扮转化为迷你豆
				if avatorList then
					Log("award, avatorList:");
					var_dump(avatorList);
					for i = 1, #avatorList do
						for j = 1, #reward_list do
							if reward_list[j].id == avatorList[i][1] then
								--需要转化为迷你豆
								reward_list[j].id = 10000;
								reward_list[j].num = avatorList[i][2];
							end
						end
					end
				end

				--增加积分 10003
				for j = 1, #reward_list do
					if reward_list[j].id == 10003 then
						--转化为迷你盒子积分
						add_guoqing201810_score( reward_list[j].num )
					end
				end

				SetGameRewardFrameInfo( GetS(3403), reward_list, "");

			else
				ShowGameTips(GetS(3402), 5);
				Log("unlock award failed! ret=" .. (result or "nil") );
			end
		end

	end,

	getTimeFormat	= function ( config_ )
		local AbroadEvnMounth = {"Jan.", "Feb.", "Mar.", "Apr.", "May", "Jun.", "Jul.", "Aug.", "Sept.", "Oct.", "Nov.", "Dec."};

		if  config_.start_time and config_.end_time then
			if  get_game_lang() > 0  then
				--LLTODO:海外版时间显示的月份用英文缩写
				--return  AbroadEvnMounth[tonumber(string.sub(config_.start_time, 6, 7 ))] .. string.sub(config_.start_time, 9, 10 ) .. ","..string.sub(config_.start_time, 1, 4 ).. '~' .. AbroadEvnMounth[tonumber(string.sub(config_.end_time, 6, 7 ))] .. string.sub(config_.end_time, 9, 10)..","..string.sub(config_.end_time, 1, 4 );
				local end_time_  = uu.get_time_stamp( config_.end_time );
				local end_int_   = end_time_ - getServerNow();

				return   uu.formatLeftTime( end_int_ );
			else
				return  string.sub(config_.start_time, 6, 7 ) .. '月' .. string.sub(config_.start_time, 9, 10 ) .. '日~' .. string.sub(config_.end_time, 6, 7) .. '月' .. string.sub(config_.end_time, 9, 10) .. '日';
			end
		end
		return "";
	end,


	--按照服务器返回的数据刷新第i个活动UI
	resetMAUI = function( page )
		page = page or ns_ma.open_cell_id or 1
	
		local high_ = 150 + #ns_ma.server_config * 90;
		if  high_ < 420 then
			high_ = 420
		end
		getglobal("MarketActivityFrameFuliSliderBoxPlaneFuli"):SetSize(300, high_ );

		for i=1, 10 do
			if  i <= #ns_ma.server_config then
				local btn_   = getglobal( "MarketActivityFrameFuli" .. i );
				local light_ = getglobal( "MarketActivityFrameFuli" .. i .. "Icon1Light" );
				if  i == page then
					btn_:SetChecked(false);
					btn_:Disable();

					if  ns_ma.server_config[i].color then
						getglobal( "MarketActivityFrameFuli" .. i .. "Title" ):SetTextColor( ns_ma.server_config[i].color[1],
																							 ns_ma.server_config[i].color[2],
																							 ns_ma.server_config[i].color[3] );
					else
						getglobal( "MarketActivityFrameFuli" .. i .. "Title" ):SetTextColor(255, 255, 255);
					end
					light_:Show();
				else
					btn_:SetChecked(false);
					btn_:Enable();

					if  ns_ma.server_config[i].color then
						getglobal( "MarketActivityFrameFuli" .. i .. "Title" ):SetTextColor( ns_ma.server_config[i].color[1],
																							 ns_ma.server_config[i].color[2],
																							 ns_ma.server_config[i].color[3] );
					else
						getglobal( "MarketActivityFrameFuli" .. i .. "Title" ):SetTextColor(230, 230, 220);
					end

					light_:Hide();
				end
			end
		end

		--更新内容
		if  ns_ma.server_config and #ns_ma.server_config > 0 then

			ns_ma.open_cell_id = page;

			--右侧第几个按钮
			if ns_ma.server_config[page] and #ns_ma.server_config[page] > 0 then


				local high_ = 150 + #ns_ma.server_config[page] * ns_ma.CELL_HEIGHT;
				if  high_ < 500 then
					high_ = 500
				end
				getglobal("MarketActivityFrameContentSliderBoxPlane"):SetSize(600, high_ );

				for i=1, 20 do
					if i <= #ns_ma.server_config[page] then
						local btn_name = "MAFSlideCell" .. i;
						getglobal(btn_name):Show();


						--goto按钮类型
						if  ns_ma.server_config[page][i].action and ns_ma.server_config[page][i].action>0 then

							getglobal(btn_name .. "Goto" ):Show();
							getglobal(btn_name .. "Goto" ):SetClientUserData( ns_ma._GOTO_BTN_TYPE_,   ns_ma.server_config[page][i].action );

							if  ns_ma.server_config[page][i].need_press_action == 1 then
								getglobal(btn_name .. "Goto" ):SetClientID( ns_ma.server_config[page][i].id );
							end

							if  ns_ma.server_config[page][i].action == 99 or ns_ma.server_config[page][i].action == 98 then
								local url_ = ns_ma.server_config[page][i].action_url or "";
								getglobal(btn_name .. "Goto" ):SetClientString( url_ );

							elseif ns_ma.server_config[page][i].action == 23 then
								--23=带帖子ID跳社区   (like xxx=yy&totid=22 )
								local info_ = ns_ma.server_config[page][i].action_url or "";
								getglobal(btn_name .. "Goto" ):SetClientString( info_ );
							else
								if  ns_ma.server_config[page][i].action_url then
									getglobal(btn_name .. "Goto" ):SetClientString( ns_ma.server_config[page][i].action_url );
								end
							end

						else
							getglobal(btn_name .. "Goto" ):Hide();
						end

						--goto按钮文字和领取按钮文字
						if  ns_ma.server_config[page][i].action_txt then
							getglobal(btn_name .. "GotoText"):SetText( ns_ma.server_config[page][i].action_txt );
						end

						if  ns_ma.server_config[page][i].get_txt then
							getglobal(btn_name .. "GetText"):SetText( ns_ma.server_config[page][i].get_txt );
						end


						--如果是在线任务，计算在线时间
						getglobal(btn_name .. "Title"):SetText( ns_ma.server_config[page][i].title .. private_get_online_desc( ns_ma.server_config[page][i], getVipRewardStat( ns_ma.server_config[page][i].id ) ) );
						getglobal(btn_name .. "Date" ):SetText( ns_ma.func.getTimeFormat( ns_ma.server_config[page][i] ) );


						--处理礼物列表
						local gift_ = ns_ma.server_config[page][i].gift or {};

						--奖励frame排序和隐藏
						for cc=1, 5 do
							local reword_node_ = getglobal( btn_name .. "Reward" .. cc );
							reword_node_:SetPoint("left", btn_name, "left", (cc-1)*100 + 30, -20);
							reword_node_:Hide()  --先隐藏全部奖励frame

							--还原位置 广告可能改动
							getglobal( btn_name .. "GiftTxt"):SetPoint("topleft", btn_name, "topleft", 40, 45);
							getglobal( btn_name .. "Reward1Name" ):Hide();
							getglobal( btn_name .. "PressAD"):Hide();
						end
						getglobal( "MAFSlideCell" .. i .. "Get"):Show()


						if  ns_ma.reward_list[ ns_ma.server_config[page][i].id ] then						
							if ns_ma.reward_list[ ns_ma.server_config[page][i].id ].gift then
								--如果服务器发来奖励
								gift_ = ns_ma.reward_list[ ns_ma.server_config[page][i].id ].gift;
							end
						
							--vivo广告
							if  ns_ma.reward_list[ ns_ma.server_config[page][i].id ].has_ad15 then
								--ad15隐藏奖励标志
								gift_.has_ad15 = ns_ma.reward_list[ ns_ma.server_config[page][i].id ].has_ad15

								Log( "==========gift15============" )
								--var_dump( ns_ma.reward_list[ ns_ma.server_config[page][i].id ] )
								--var_dump( ns_ma.server_config[page][i] )

								local iconUrl_ad15_ = ns_ma.server_config[page][i].iconUrl
								if  iconUrl_ad15_ then

									getglobal( btn_name .. "Reward1" ):Show();
									local icon_ = getglobal( btn_name .. "Reward1Icon" );
									if  ns_ma.server_config[page][i].iconPath and #ns_ma.server_config[page][i].iconPath>0 then
										--有png文件
										icon_:SetTexture( ns_ma.server_config[page][i].iconPath )
									else
										--下载广告图片
										local icon_file_name_ = g_download_root .. ns_advert.func.trimUrlFile(iconUrl_ad15_) .."_";		--加上"_"后缀
										ns_http.func.downloadPng( iconUrl_ad15_, icon_file_name_, nil, btn_name .. "Reward1Icon" );
									end

									local numf_ = getglobal( btn_name .. "Reward1Num" );
									local chip_ = getglobal( btn_name .. "Reward1IconChip" );
									numf_:SetText("")
									chip_:Hide();

									--显示广告字符串
									local name_ = getglobal( btn_name .. "Reward1Name" );
									name_:SetText(GetS(1125));
									name_:Show();									
									
									
									--偏移位置
									local gt_ = getglobal( btn_name .. "GiftTxt")
									gt_:SetPoint("topleft", btn_name, "topleft", 110, 55);

									if  ns_ma.server_config[page][i].gift and ns_ma.server_config[page][i].gift.txt then
										gift_.txt = ns_ma.server_config[page][i].gift.txt
									end

									--大按钮
									getglobal( btn_name .. "PressAD"):Show();
									getglobal( btn_name .. "PressAD"):SetClientUserData( ns_ma._GET_BTN_TASK_ID_, ns_ma.server_config[page][i].id );
								end

								--没有礼物，隐藏
								if  ns_ma.server_config[page][i].gift and ns_ma.server_config[page][i].gift.has_gift == 0 then
									getglobal( "MAFSlideCell" .. i .. "Get"):Hide()
								end								
							end
						end


						if  gift_.txt then
							getglobal( btn_name .. "GiftTxt"):SetText( gift_.txt );
						else
							getglobal( btn_name .. "GiftTxt"):SetText( "" );
						end

						--Log("=========================== gift ");
						--var_dump( gift_ );

						getglobal(btn_name .. "Get" ):SetClientUserData( ns_ma._GET_BTN_TASK_ID_, ns_ma.server_config[page][i].id );
						if  ns_ma.reward_map[ ns_ma.server_config[page][i].id ] then
							--记录礼物
							--如果没有礼物，取一次gift的礼物
							if  not ns_ma.reward_map[ ns_ma.server_config[page][i].id ][1] and gift_[1] then
								ns_ma.reward_map[ ns_ma.server_config[page][i].id ] = copy_table(gift_);
							end

						else
							ns_ma.reward_map[ ns_ma.server_config[page][i].id ] = copy_table(gift_);
						end

						--Log("=========================== reward_map ");
						--var_dump( ns_ma.reward_map );

						if  gift_ and #gift_ > 0 and (not gift_.has_ad15) then
							--礼物列表
							for j=1, 5 do

								if j <= #gift_ then

									getglobal( btn_name .. "Reward" .. j ):Show();

									local id_  = gift_[j].id;
									local num_ = gift_[j].num;

									if id_ and num_ then

										local name_ = getglobal( btn_name .. "Reward" .. j .. "Name" );
										local numf_ = getglobal( btn_name .. "Reward" .. j .. "Num" );
										local icon_ = getglobal( btn_name .. "Reward" .. j .. "Icon" );
										local chip_ = getglobal( btn_name .. "Reward" .. j .. "IconChip" );


										local itemDef = DefMgr:getItemDef(id_);
										if itemDef then
											name_:SetText(itemDef.Name);
											numf_:SetText("×".. num_ );
										end

										if itemDef and itemDef.Chip == 1 then
											chip_:Show();
										else
											chip_:Hide();
										end

										--Log( "pic_file_name=" .. "items/" .. itemDef.Icon .. ".png" .. ", pos=" .. j*110-80 );
										--icon_:SetTexture( "items/" .. itemDef.Icon .. ".png"  );

										g_SetItemTexture( icon_, id_ );

									end

								end

							end
						end

					else
						local btn_name = "MAFSlideCell" .. i;
						getglobal(btn_name):Show();
					end
				end
			end

		end


		--更新位置
		ns_ma.func.updateCellPos( page );
	end,



	--设置条目的宽度和位置
	updateCellPos = function ( page )
		local start_pos = 0

		for i=1, 20 do
			local btn_name = "MAFSlideCell" .. i;

			if ns_ma.server_config and #ns_ma.server_config > 0 and ns_ma.server_config[page] and ns_ma.server_config[page][i] then
				getglobal(btn_name):SetPoint("top", "MarketActivityFrameContentSliderBoxPlane", "top", 10, start_pos + (i-1)*ns_ma.CELL_HEIGHT);
				getglobal ( btn_name ):Show();
			else
				getglobal ( btn_name ):Hide();
			end

		end
	end,


	download_callback_empty = function( ret )
		Log( "call download_callback_empty" );
		if  ret then
			Log(  "msg=" .. ret );
			if  string.find( ret, "|ma|" ) then
				-- 重新拉取福利
				ns_ma.func.MarketActivityFrame_get_reward_list();
			end

		end
	end,


	check_can_show = function( task_data )
		local ret_ = ns_ma.func.__check_can_show( task_data )
		if  not ret_ then
			Log( "======ma_check_show_conditions_false=====ma====" .. (task_data.id or "no_id") .. " / " .. (task_data.title or "no_title") )
		end
		return ret_
	end,

	__check_can_show = function( task_data )

		--过滤图片和公告 日期 渠道 版本
		--show_time  = "2016/11/01 00:00:00",  --可以展示 不能完成
		--start_time = "2016/11/01 00:00:00",
		--end_time   = "2016/11/02 23:59:59",
		--apiids     = "1,2,3,4,5",
		--ver        = 9.4

		if  task_data then
			if  task_data.id then
				--ok
			else
				Log( "call check_can_show ========task_no_id============= "  );
				var_dump( task_data )
			end

			if  task_data.show_time  then
				local show_time_ = uu.get_time_stamp( task_data.show_time );
				if  show_time_ > os.time() then
					Log( "show_time_="  ..  show_time_ .. " / " .. os.time()  );
					return false;
				end
			elseif  task_data.start_time then
				local start_time_ = uu.get_time_stamp( task_data.start_time );
				if  start_time_ > os.time() then
					Log( "start_time="  ..  start_time_ .. " / " .. os.time()  );
					return false;
				end
			end


			if  task_data.close_time then
				local close_time_ = uu.get_time_stamp( task_data.close_time );
				if  close_time_ < os.time() then
					Log( "close_time="  .. close_time_  .. " / " .. os.time()  );
					return false;
				end
			end


			--是否已经领取
			--Log( "task_data id=" ..  task_data.id .. ", hide=" .. (task_data.hide or "nil") );
			--1=领奖后隐藏  2=未完成隐藏+领奖后隐藏  3=未完成隐藏+领奖后不隐藏
			if  task_data.hide == 1 then
				if  ns_ma.reward_list[task_data.id] and ns_ma.reward_list[task_data.id].stat == 2 then
					Log( "hide cell task_id=" .. task_data.id .. ", v.stat=2" );
					return false  --已经领取
				end
			elseif  task_data.hide == 2 then
				if  ns_ma.reward_list[task_data.id] and ns_ma.reward_list[task_data.id].stat == 1 then
					--可领的时候显示
				else
					Log( "hide cell task_id=" .. task_data.id .. ", v.stat~=1" );
					return false  --不能领取或者已经领取
				end
			elseif  task_data.hide == 3 then

				if  ns_ma.reward_list[task_data.id] and
				    ns_ma.reward_list[task_data.id].stat and
				    ns_ma.reward_list[task_data.id].stat >= 1 then
					--可领和领奖后显示
				else
					Log( "hide cell task_id=" .. task_data.id .. ", v.stat<1" );
					return false  --无法领取
				end
			else
				--一直显示
			end


			--广告按钮事件
			if  task_data.get_btn_action then
				if  task_data.get_btn_action == 'ad' then    --9号广告位
					if  t_ad_data.canShow(9) then
						Log("get_btn_action ad9, t_ad_data.canShow true")
						if  ns_ma.reward_list[task_data.id] then
							ns_ma.reward_list[task_data.id].has_ad = 1   --有广告
						end
					else
						Log("get_btn_action ad9, t_ad_data.canShow false")
						return false
					end

				elseif task_data.get_btn_action == 'ad15' then    --vivo自定义广告
				
					local function set_test_data_ad15( title_ )
						--测试环境 更改描述字段
						--adType = 2,
						--appStatus = 0
						task_data.title    = title_;
						task_data.iconUrl  = 'http://imgwsdl.vivo.com.cn/appstore/developer/icon/20180807/20180807121104553016.png';

						local txt_ad15_    = '广告位十五测试数据换行1换行2换行3换行4换行5换行6换行7换行8vivo15';
						task_data.gift     = task_data.gift or {}
						task_data.gift.txt = Utf8StringSub(txt_ad15_, 27)
						task_data.gift.txt = Utf8StringInsert(task_data.gift.txt, 14, "\n")
					end


					if  t_ad_data.canShow(15) then
						Log("get_btn_action ad15, t_ad_data.canShow true")
						if  ns_ma.reward_list[task_data.id] then
							ns_ma.reward_list[task_data.id].has_ad15 = 1   --有广告
						end

						local info_ = getSdkAdInfo()
						Log( "call getSdkAdInfo=[" .. (info_ or 'nil') .. "]" )
						if  info_ and #info_ > 10 then
							local ret = JSON:decode(info_);	
							if  ret and type(ret) == 'table' then
								if  not (task_data.title and #task_data.title > 0) then
									task_data.title   = Utf8StringSub(ret.title   or "", 22);
								end
								task_data.iconUrl = ret.iconUrl or "";

								--直接从url拉取
								--if #task_data.iconUrl > 0 and ret.iconPath then
									--Log( "iconPath1=" .. ret.iconPath )
									--local i_path_ = ret.iconPath  --下载文件地址
									--去掉前置目录
									--local pos_ = string.find(i_path_, "data/http/" )
									--if  pos_ then
										--task_data.iconPath = string.sub( i_path_, pos_ )
										--Log( "iconPath2=" .. task_data.iconPath )
									--end
								--end

								task_data.gift    = task_data.gift or {}
								if  not (task_data.gift.txt and #task_data.gift.txt > 0) then
									task_data.gift.txt = Utf8StringSub( ret.desc or "", 27)
									task_data.gift.txt = Utf8StringInsert( task_data.gift.txt, 14, "\n")
								end
							end
						end

						if  task_data.iconUrl and  #task_data.iconUrl > 5 then
							--取到了广告
						else
							Log("get_btn_action ad15, t_ad_data.canShow true, but iconUrl is nil")
							return false
						end

					else						
						--if  get_game_env() == 1 then  --广告测试使用
						if  false then
							if  ns_ma.reward_list[task_data.id] then
								ns_ma.reward_list[task_data.id].has_ad15 = 1   --有广告
							end
							set_test_data_ad15( 'PC测试 未能获取到任何广告' )
						else
							Log("get_btn_action ad15, t_ad_data.canShow false")
							return false
						end

					end

				end
			end


			--其他条件判断 apiids  version  uin等
			if  not ma_check_show_conditions( task_data, "ma" ) then
				return false
			end


			--渠道vivo和oppo另外做了面板领取 ( 一定放在最后判断 )
			local data_ = task_data.task_conditions
			if  data_ and data_.start_game_out then
				local apiid_ = ClientMgr:getApiId()
				if  apiid_ == 13 or apiid_ == 36 then
					Log( "hide start_game_out 13 or 36 ==" .. data_.start_game_out )
					if  type(data_.start_game_out)=='number' and data_.start_game_out == apiid_ then
						--存放到 server_config_start_game_out
						ns_ma.server_config_start_game_out = task_data
						ns_ma.reward_map[ task_data.id ] = task_data.gift or {};

						--var_dump(ns_ma.server_config_start_game_out);
					end

					return false;
				end
			end

			Log("can show:" .. task_data.id );
			return true;
		end

		Log( "call ma check_can_show no task_data" );
		return false;
	end,


};     --end func



-- data.conditions
function ma_check_show_conditions( task_data_, type_ )

	local data_
	--限制条件配置在conditions或者配在外面都可以生效
	if  task_data_.conditions then
		data_ = task_data_.conditions
	else
		data_ = task_data_
	end

	if  data_ then

		if  data_.uin_min then
			local uin = AccountManager:getUin();
			if  uin and uin >= data_.uin_min then
				--匹配
			else
				Log("uin_min");
				return false;
			end
		end


		if  data_.uin_max then
			local uin = AccountManager:getUin();
			if  uin and uin <= data_.uin_max then
				--匹配
			else
				Log("uin_max");
				return false;
			end
		end


		if  data_.lang then
			local lang_ = get_game_lang()
			if  data_.lang == lang_ then
				--语言匹配
			else
				Log( "lang not match= " .. data_.lang .. " / " .. lang_ )
				return false;
			end
		end


		if  data_.langs then
			local lang_ = get_game_lang()
			local finder_ = ',' .. lang_ .. ',';
			local ret     = string.find( ',' .. data_.langs .. ',', finder_ );
			Log( finder_ .. " | " ..  data_.langs  .. " | " .. (ret or "nil" ) );
			if  ret then
				--匹配
			else
				Log("langs=" .. data_.langs .. " / " .. lang_ );
				return false;
			end
		end


		if  data_.apiid and  data_.apiid > 0 then
			if  data_.apiid == 	ClientMgr:getApiId() then
				--匹配
			else
				Log("apiid");
				return false;
			end
		end


		if  data_.apiids and  type(data_.apiids) == 'string' then
			local finder_ = ',' .. ClientMgr:getApiId() .. ',';
			local ret     = string.find( ',' .. data_.apiids .. ',', finder_ );
			Log( finder_ .. " | " ..  data_.apiids  .. " | " .. (ret or "nil" ) );
			if  ret then
				--匹配
			else
				Log("apiids");
				return false;
			end
		end


		if  data_.apiids_no and  type(data_.apiids_no) == 'string' then
			local finder_ = ',' .. ClientMgr:getApiId() .. ',';
			local ret     = string.find( ',' .. data_.apiids_no .. ',', finder_ );
			Log( "appids= " .. finder_ .. " | " ..  data_.apiids_no  .. " | " .. (ret or "nil" ) );
			if  ret then
				--匹配 禁止显示
				return false;
			end
		end


		if  data_.version_min then
			local version_min_ = ClientMgr:clientVersionFromStr( data_.version_min );
			local version_now_ = ClientMgr:clientVersion();
			if  version_min_ > version_now_ then
				Log( "version_min_=" .. version_min_ .. "/" .. version_now_ );
				return false;
			end
		end


		if  data_.version_max then
			local version_max_  = ClientMgr:clientVersionFromStr( data_.version_max );
			local version_now_  = ClientMgr:clientVersion();

			if  version_max_ < version_now_ then
				Log( "version_max_=" .. version_max_ .. "/" .. version_now_ );
				return false;
			end
		end


		--至少注册N天
		if  data_.reg_day_min then
			if  AccountManager.get_account_create_time then
				local time_ = AccountManager:get_account_create_time() or 0
				if  time_ > 0 then
					local day_ =  math.floor ( (getServerNow() - time_) / 86400 )
					if  day_ >= data_.reg_day_min then
						--正常
					else
						Log( "reg_day_min check fail: " .. day_ .. "/" .. data_.reg_day_min )
						return false
					end
				end
			else
				Log( "reg_day_min check fail: not get_account_create_time" )
				return false  --无接口
			end
		end


		--最多注册N天
		if  data_.reg_day_max then
			if  AccountManager.get_account_create_time then
				local time_ = AccountManager:get_account_create_time() or 0
				if  time_ > 0 then
					local day_ =  math.floor ( (getServerNow() - time_) / 86400 )
					if  day_ <= data_.reg_day_max then
						--正常
					else
						Log( "reg_day_max check fail: " .. day_ .. "/" .. data_.reg_day_max )
						return false
					end
				end
			else
				Log( "reg_day_max check fail: not get_account_create_time" )
				return false  --无接口
			end
		end


		--至少流失N天
		if  data_.afk_day_min then
			if  ns_ma.reward_list and ns_ma.reward_list.afk_time then
				if  ns_ma.reward_list.afk_time >= data_.afk_day_min * 86400 then
					--满足条件
				else
					Log("afk_day_min: afk_time check fail:" .. data_.afk_day_min )
					return false
				end
			else
				Log("afk_day_min: no afk_time")
				return false
			end
		end


		--最多流失N天 在N天内有登录过
		if  data_.afk_day_max then
			if  ns_ma.reward_list and ns_ma.reward_list.afk_time then
				if  ns_ma.reward_list.afk_time <= data_.afk_day_max * 86400 then
					--满足条件
				else
					Log("afk_day_max: afk_time check fail:" .. data_.afk_day_max )
					return false
				end
			end
		end


		--至少充值N迷你币
		if  data_.recharge_total_min then
			if  AccountManager.recharge_minicoin_total then
				local minicoin_ = AccountManager:recharge_minicoin_total() or 0
				if  minicoin_ >= data_.recharge_total_min then
					--正常
				else
					Log( "recharge_total_min check fail: " .. minicoin_ .. "/" .. data_.recharge_total_min )
					return false
				end
			else
				Log( "recharge_total_min check fail: not recharge_minicoin_total" )
				return false  --无接口
			end

		end

		--最多充值N迷你币
		if  data_.recharge_total_max then
			if  AccountManager.recharge_minicoin_total then
				local minicoin_ = AccountManager:recharge_minicoin_total() or 0
				if  minicoin_ <= data_.recharge_total_max then
					--正常
				else
					Log( "recharge_total_max check fail: " .. minicoin_ .. "/" .. data_.recharge_total_max )
					return false
				end
			else
				Log( "recharge_total_max check fail: not recharge_minicoin_total" )
				return false  --无接口
			end
		end


		--lang_x
		--海外版本只显示对应的语言
		if  type_ == "ma" then
			--活动无title不显示
			if  isAbroadEvn() then
				if  not task_data_.title then
					Log( "no_title" )
					return false   --处理后没有title
				end
			end
		elseif type_ == "ad" then
			--
		else

		end

	end


	return true

end



----------------------------------------------------------------LLDO:奖励物品详情页------------------------------------------------------------------
--点击礼物, 打开详情页
function MARewardBtnTemplate_OnClick()
	Log("MARewardBtnTemplate_OnClick:");

	local gift_ = ns_ma.server_config[ns_ma.open_cell_id][this:GetParentFrame():GetClientID()].gift;
	local index = this:GetClientID();

	Log("index = " .. index);
	var_dump(gift_);

	if gift_ and gift_[index] then
		--OpenRewordDetailFrame(gift_[index]);

		--LLDO:新方法
		SetMTipsInfo(-1, this:GetName(), true, gift_[index].id);
	end
end


--点击广告vivo15
function MAFBtnPressAD_OnClick()
	local task_id_ = this:GetClientUserData( ns_ma._GET_BTN_TASK_ID_ );
	Log( "press MAFBtnPressAD_OnClick " .. (task_id_ or 'nil') )
	StatisticsAD('onclick', 15);
	SdkAdOnClick();
end


--鼠标进入, 显示详情页
function MARewardBtnTemplate_OnMouseEnter_PC()
	Log("MARewardBtnTemplate_OnMouseEnter_PC:");
	if getglobal("ExtractPropFrame"):IsShown() then
		return;
	end

	MARewardBtnTemplate_OnClick();
end

--鼠标移出, 关闭
function MARewardBtnTemplate_OnMouseLeave_PC()
	--Log("MARewardBtnTemplate_OnMouseLeave_PC:");
	HideMTipsInfo();
end

--打开礼物详情页
function OpenRewordDetailFrame(oneGift)
	Log("OpenRewordDetailFrame:");
	var_dump(oneGift);

	if oneGift then
		local id_  = oneGift.id;
		local num_ = oneGift.num;

		if id_ and num_ then
			local itemDef = DefMgr:getItemDef(id_);

			if itemDef then
				local icon 	= getglobal("ExtractPropFrameIcon");
				local num 	= getglobal("ExtractPropFrameNum");
				local name 	= getglobal("ExtractPropFrameName");
				local chipIcon 	= getglobal("ExtractPropFrameChipIcon");
				local proTitle 	= getglobal("ExtractPropFrameProTitle");
				local proBkg 	= getglobal("ExtractPropFrameProBkg");
				local pro 	= getglobal("ExtractPropFramePro");
				local count 	= getglobal("ExtractPropFrameCount");
				local desc = getglobal("ExtractPropFrameDesc");

				proTitle:Hide();
				proBkg:Hide();
				pro:Hide();
				count:Hide();

				SetItemIcon(icon, itemDef.ID);
				num:SetText(itemDef.num);
				name:SetText(itemDef.Name);
				desc:SetText(itemDef.Desc, 255, 255, 255);

				if itemDef and itemDef.Chip == 1 then
					chipIcon:Show();
				else
					chipIcon:Hide();
				end

				getglobal("ExtractPropFrame"):Show();
			end
		end
	end
end


