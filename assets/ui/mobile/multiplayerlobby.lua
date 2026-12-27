
function MultiplayerLobbyFrameHelpBtn_OnClick()
	SetGameHelpFrame(GetS(3748), GetS(3749));
end

function MultiplayerLobbyFrameCloseBtn_OnClick()
	getglobal("MultiplayerLobbyFrame"):Hide();
	getglobal("MiniLobbyFrame"):Show();
end

function MultiplayerLobbyFrameLanRoom()
	if getglobal("LoadLoopFrame"):IsShown() then
		return;
	end
	if AccountManager:loginRoomServer(true) then
		getglobal("LoadLoopFrame"):Show();
		IsLanRoom = true;
	else
		ShowGameTips(GetS(506), 3);
	end
end

function MultiplayerLobbyFrameRoom()
	Log("MultiplayerLobbyFrameRoom:");
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end
	if getglobal("LoadLoopFrame"):IsShown() then
		return;
	end

	if AccountManager:loginRoomServer(false) then
		getglobal("LoadLoopFrame"):Show();
		IsLanRoom = false;
	end
end

function MultiplayerLobbyFrame_OnLoad()
	this:RegisterEvent("GIE_RSCONNECT_RESULT");

	getglobal("MultiplayerLobbyFrameTips"):SetText(GetS(361)..ClientMgr:clientVersionStr());
end

function MultiplayerLobbyFrame_OnEvent()
	if arg1 == "GIE_RSCONNECT_RESULT" then
		print("kekeke GIE_RSCONNECT_RESULT", t_autojump_service.play_together.anchorUin);
		if t_autojump_service.play_together.anchorUin > 0 then
			local ge = GameEventQue:getCurEvent();
			t_autojump_service.play_together.OnRespLoginRoomServer(ge.body.roomseverdata.result, ge.body.roomseverdata.detailreason);
		elseif getglobal("FriendFrame"):IsShown() then
			--好友界面的追踪功能的情况, 过滤, 这里不要触发.
		elseif getglobal("MultiplayerLobbyFrame"):IsShown() or getglobal("MiniLobbyFrame"):IsShown() then
			Log("MultiplayerLobbyFrame_OnEvent: GIE_RSCONNECT_RESULT")
			if getglobal("LoadLoopFrame"):IsShown() then
				getglobal("LoadLoopFrame"):Hide();
			end
			local ge = GameEventQue:getCurEvent();
			if ge.body.roomseverdata.result == 3 then
				Log("MultiplayerLobbyFrame_OnEvent: ");
				getglobal("MultiplayerLobbyFrame"):Hide();
				getglobal("MiniLobbyFrame"):Hide();
				getglobal("RoomFrame"):Show();
			elseif ge.body.roomseverdata.result == 5 then
				if ClientCurGame:isInGame() then
					if IsRoomOwner() then	--主机
						MessageBox(8, GetS(219));
						getglobal("MessageBoxFrame"):SetClientString( "主机断连" );
					end 
				else
					ShowGameTips(GetS(146), 3);
					isNoNetwork = false;
				end
			elseif ge.body.roomseverdata.result < 5 then
				ShowGameTips(GetS(146), 3);
				isNoNetwork = false;
			end
		end
	end
end

function MultiplayerLobbyFrame_OnShow()
	AccountManager:logoutRoomServer();
end