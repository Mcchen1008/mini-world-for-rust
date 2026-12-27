
t_autojump_service = {
	autotype = "",

	play_together ={
		anchorUin = 0,--100032991,
		password = "",
		type = "";

		LoginRoomServer = function()
			print('kekeke play_together LoginRoomServer');
			if ClientMgr:isMobile() and CheckHasCrackTools() then  --安装了破解软件，禁止联机
				if t_autojump_service.play_together.anchorUin > 0 then
					t_autojump_service.play_together.OnRespPlayTogether('has_crack_tools');
				end
				return;
			end

			if AccountManager:isFreeze() then
				if t_autojump_service.play_together.anchorUin > 0 then
					t_autojump_service.play_together.OnRespPlayTogether('uin_is_freeze');
				end
				return;
			end

			AccountManager:logoutRoomServer();
			MultiplayerLobbyFrameRoom();
		end,

		OnRespLoginRoomServer = function(ret, detailreason)
			print('kekeke play_together OnRespLoginRoomServer');
			if ret == 3 then
				getglobal("LoadLoopFrame"):Hide();
				t_autojump_service.play_together.SeachRoom();
			elseif ret == 5 then
				if not ClientCurGame:isInGame() then
					t_autojump_service.play_together.OnRespPlayTogether('rs_connect_fail');
				end
			elseif ret == 9 then
				if not AccountManager:requestJoinWorld() then
					t_autojump_service.play_together.OnRespPlayTogether('rs_connect_fail');
					return;
				end
				
				t_autojump_service.play_together.OnRespPlayTogether('success');

				UIFrameMgr:hideAllFrame();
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
				if roomDesc ~= nil then
					ClientMgr:statisticsJoinRoom(IsLanRoom,roomDesc.gamelabel,SAID_JoinRoomEx);
				end
			elseif ret == 10 then	--人数已满
				t_autojump_service.play_together.OnRespPlayTogether('rs_connect_full');
			elseif ret == 11 then
				t_autojump_service.play_together.OnRespPlayTogether('rs_pw_fail');
			elseif ret == 12 then	--已经关闭房间
				t_autojump_service.play_together.OnRespPlayTogether('rs_connect_close');
			elseif ret == 13 then	--其它错误
				t_autojump_service.play_together.OnRespPlayTogether('rs_connect_other_fail', detailreason);
			elseif ret == 14 then
				t_autojump_service.play_together.OnRespPlayTogether('rs_connect_room_lock');
			else
				t_autojump_service.play_together.OnRespPlayTogether('rs_connect_fail');
			end
		end,

		SeachRoom = function()
			print('kekeke play_together SeachRoom');
			CancelAllDownloadingThumbnails();
			if not AccountManager:requestRoomListByUin(t_autojump_service.play_together.anchorUin) then
				t_autojump_service.play_together.OnRespPlayTogether('search_room_fail');
			else
				SetCurRoomListType("Search");
			end
		end,

		OnRespSeachRoom = function(ret)
			print('kekeke play_together OnRespSeachRoom');
			if ret == 1 then
				CurGetRoomNum = 0;
				CurChooseRoomIdx = 1;
				t_autojump_service.play_together.JoinRoom();
			elseif ret == 2 then
				t_autojump_service.play_together.OnRespPlayTogether('no_create_room');
			end
		end,

		JoinRoom = function()
			local curVersion = ClientMgr:clientVersion();
			local roomDesc = AccountManager:getIthRoom(CurChooseRoomIdx-1);
			if roomDesc == nil then
				t_autojump_service.play_together.OnRespPlayTogether('room_info_exception');
				return;
			end
			
			local t_extra = JSON:decode(roomDesc.extraData);
			if t_extra then
				local myVer = math.floor(curVersion/256);
				local roomVer = math.floor(ClientMgr:clientVersionFromStr(t_extra.version)/256);
				if myVer ~= roomVer then
					t_autojump_service.play_together.OnRespPlayTogether('version_mismatch');
					return;
				end		
			end

			ClientMgr:statisticsJoinRoom(IsLanRoom, roomDesc.gamelabel);

			if AccountManager:requestConnectWorld(roomDesc.owneruin, t_autojump_service.play_together.password, roomDesc.regionIp, roomDesc.maxplayers) then		
				EnterRoomType = roomDesc.gametype;
				LoginRoomClientIp = roomDesc.regionIp;
				
				WWW_ma_multigame();
				ns_ma.ma_play_map_set_enter( { where="join_room2" } )
			else
				t_autojump_service.play_together.OnRespPlayTogether('connect_world_fail');		
			end
		end,

		OnRespPlayTogether = function(ret, detailreason)
			print('kekeke play_together OnRespPlayTogether', ret, t_autojump_service.play_together.type);
			getglobal("LoadLoopFrame3"):Hide();
			t_autojump_service.play_together.anchorUin = 0;
			t_autojump_service.play_together.password = "";
			if ret == 'success' then
			--	ShowGameTips('加入主播房间成功', 3);
			else
				if ret == "login_fail" then	--登录失败
					ShowGameTips(GetS(1073), 3);
				elseif ret == "frist_login" then --第一次登录
					ShowGameTips(GetS(1106), 3);
				elseif ret == 'uin_is_freeze' then 	--uin被封了
					ShowGameTips(GetS(762), 3);
				elseif ret == 'rs_connect_fail' then	--房间服务器连接失败
					ShowGameTips(GetS(506), 3);
				elseif ret == 'search_room_fail'then	--查找房间失败
					if t_autojump_service.play_together.type == "inviteroom" then
						ShowGameTips(GetS(1299), 3);
					else
						ShowGameTips(GetS(1074), 3);
					end
				elseif ret == 'no_create_room' then 	--主播没有开房间
					if t_autojump_service.play_together.type == "inviteroom" then
						ShowGameTips(GetS(1300), 3);
					else
						ShowGameTips(GetS(1075), 3);
					end
				elseif ret == 'room_info_exception' then 	--主播房间信息异常
					if t_autojump_service.play_together.type == "inviteroom" then
						ShowGameTips(GetS(1301), 3);
					else
						ShowGameTips(GetS(1076), 3);
					end
				elseif ret == 'connect_world_fail' then		--连接房间失败
					if t_autojump_service.play_together.type == "inviteroom" then
						ShowGameTips(GetS(1303), 3);
					else
						ShowGameTips(GetS(1078), 3);
					end
				elseif ret == 'rs_connect_full' then		--人数已满
					if t_autojump_service.play_together.type == "inviteroom" then
						ShowGameTips(GetS(566), 3);
					else
						ShowGameTips(GetS(1079), 3);
					end
				elseif ret == 'rs_connect_close' then		--主播已经关闭房间
					if t_autojump_service.play_together.type == "inviteroom" then
						ShowGameTips(GetS(568), 3);
					else
						ShowGameTips(GetS(1100), 3);
					end
				elseif ret == 'rs_pw_fail' then
					ShowGameTips(GetS(567), 3);
				elseif ret == 'rs_connect_room_lock' then
					getglobal("LoadLoopFrame"):Hide();
					ShowGameTips(GetS(8033), 3);
				elseif ret == 'rs_connect_other_fail' and detailreason then
					if detailreason == -3 then
						if t_autojump_service.play_together.type == "inviteroom" then
							ShowGameTips(GetS(1303), 3);
						else
							ShowGameTips(GetS(1101), 3);
						end
					else
						ShowGameTips(GetS(4034, detailreason), 3);
					end
				else
					if t_autojump_service.play_together.type == "inviteroom" then
						ShowGameTips(GetS(1303), 3);
					else
						ShowGameTips(GetS(1102), 3);
					end
				end

				t_autojump_service.play_together.type = "";
			end
		end,
	},

	auz = {
		Login = function(needExit)			
			--getglobal("LoadLoopFrame"):Show();
			getglobal("LoginAUZFrame"):Show();
			local code, msg = AccountManager:requestEnterGame();        

			local ret = JSON:encode( {code="FAILED"} );
			if code == ErrorCode.OK and AccountManager.get_token_for_app then
				--TODO 获取token
				ret = AccountManager:get_token_for_app();

				Log("kekeke get_token_for_app ret:"..ret);
			end

			if ClientMgr:pullTPApp("miniapp", ret) then
				if needExit then
					Log("kekeke auz Game exit");
					ClientMgr:gameExit();
				end
			else
				ShowGameTips(GetS(1255), 3);
			end

			getglobal("LoginAUZFrame"):Hide();

			--getglobal("LoadLoopFrame"):Hide();
		end,
	},

	checkScheme = function()
		local jsonstr = ClientMgr:getSchemeJson();
		Log("kekeke t_scheme:"..jsonstr);
		local t_scheme = JSON:decode(jsonstr);
		--local t_scheme = {type = "test"};

		if t_scheme then 
			if t_scheme.type then
				t_autojump_service.autotype = t_scheme.type;
			end

			if t_scheme.type == 'join_room' then
				t_autojump_service.play_together.anchorUin = t_scheme.uin;
				t_autojump_service.play_together.password = t_scheme.password;
				t_autojump_service.play_together.type = "chushou";

				Log("kekeke play_together uin:"..t_autojump_service.play_together.anchorUin.." pw:"..t_autojump_service.play_together.password);
			elseif t_scheme.type == 'auz' then
				Log("kekeke t_autojump_service.auz.Login");
				--getglobal("LoginAUZFrame"):Show();
				--t_autojump_service.auz.Login(true);
			end

		end
	end,
}