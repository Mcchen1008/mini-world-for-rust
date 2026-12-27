
Revive_Need_Star = 1;
StarConvertByRevive = false;
function UpdateDeath(id, otherName)
	local text = "";
	if id > 0 then
		text = GetS(id);	
		text = string.gsub(text, "@self", AccountManager:getNickName());
		if otherName ~= nil and otherName ~= "" then
			text = string.gsub(text, "@other", otherName);
		else
			text = string.gsub(text, "@other", GetS(465));
		end
	elseif id == 0 then
		text = GetS(464);
	end

	if CurWorld:isExtremityMode() then
		getglobal("ExtremityDeathFrameCause"):SetText(text);
	else
		getglobal("DeathFrameCause"):SetText(text);
	end
end

function DeathReviveBtn_OnClick()	
	if not CurWorld:isGameMakerRunMode() then  --玩法模式不加二级提示框
		MessageBox(5, GetS(968, op_uin_) , function(btn)
			if btn == 'left' then
				if ClientCurGame:getMainPlayer():revive(0) then
					local deathFrame = getglobal("DeathFrame");
					deathFrame:Hide();
				end
			end
		end);
	else
		if ClientCurGame:getMainPlayer():revive(0) then
			local deathFrame = getglobal("DeathFrame");
			deathFrame:Hide();
		end	
	end	
end

function DeathContinueBtn_OnClick()
	if t_ad_data.canShow(2) then --广告
		getglobal("DeathFrameChooseFrame"):Show();
		StatisticsAD('show', 2);
		if AccountManager.ad_show then
			AccountManager:ad_show(2);
		end
	else
		DeathContinueRevice();
	end	
end

function DeathContinueRevice()
	local starNum = math.floor(MainPlayerAttrib:getExp()/EXP_STAR_RATIO);
		if starNum < Revive_Need_Star then
			local needNum = Revive_Need_Star - starNum;
			local lackNum = math.ceil(needNum/MiniCoin_Star_Ratio)
			local text = GetS(466, needNum, lackNum);
			StoreMsgBox(5, text, GetS(469), -2, lackNum, Revive_Need_Star);
			getglobal("StoreMsgboxFrame"):SetClientString( "复活星星不足" );
			
			SetStatisticRechargeSrc(5003,"复活");
		else
			if ClientCurGame:getMainPlayer():revive(1) then
				local deathFrame = getglobal("DeathFrame");
				deathFrame:Hide();
				--ClientCurGame:setOperateUI(false);
			end
		end
end

--星星代替迷你币
function DeathMiniCoinConvertStar()
	StarConvertByRevive = false;

	local starNum = math.floor(MainPlayerAttrib:getExp()/EXP_STAR_RATIO);
	if starNum < Revive_Need_Star then
		local needNum = math.ceil((Revive_Need_Star-starNum)/MiniCoin_Star_Ratio);
		local hasNum = AccountManager:getAccountData():getMiniCoin();
		if needNum <= hasNum then
			if AccountManager:getAccountData():notifyServerConsumeMiniCoin(needNum) ~= 0 then
				--ShowGameTips(DefMgr:getStringDef(282), 3);
				return;
			end

			ClientCurGame:getMainPlayer():starConvert(needNum*MiniCoin_Star_Ratio);

			if AccountManager:getMultiPlayer() == 2 then
				StarConvertByRevive = true;
			else
				if ClientCurGame:getMainPlayer():revive(1) then
					local deathFrame = getglobal("DeathFrame");
					deathFrame:Hide();
				end
			end
		else
			local lackNum = needNum - hasNum;
			local cost, buyNum = GetPayRealCost(lackNum);
			local text = GetS(453, cost, buyNum);
			StoreMsgBox(6, text, GetS(456), -1, lackNum, needNum, nil, NotEnoughMiniCoinCharge, cost);
		end
	else
		if ClientCurGame:getMainPlayer():revive(1) then
			local deathFrame = getglobal("DeathFrame");
			deathFrame:Hide();
			--ClientCurGame:setOperateUI(false);
		end
	end
end

function DeathMainMenuBtn_OnClick()
	local deathFrame = getglobal("DeathFrame");
	deathFrame:Hide();
	ClientMgr:gotoGame("MainMenuStage");
end

function DeathBackMainMenuBtn_OnClick()
	local deathFrame = getglobal("DeathFrame");
	deathFrame:Hide();
	ClientMgr:gotoGame("MainMenuStage");
end

function DeathFrame_OnLoad()
	this:RegisterEvent("GE_MAINPLAYER_DIE")
	this:RegisterEvent("GE_PLAYERATTR_CHANGE")
end

function DeathFrame_OnEvent()
	local deathFrame = getglobal("DeathFrame");
	if arg1 == "GE_MAINPLAYER_DIE" then
		if ClientCurGame:isInGame() and (ClientCurGame:getGameStage() == 4 or (CurMainPlayer ~= nil and  CurMainPlayer:getGameResults() > 0)) then return end

		local s=0;
		local reviveMode=0;
		reviveMode, s = CurWorld:getReviveMode(s);
		if not CurWorld:isExtremityMode() and reviveMode == 0 then
			deathFrame:Show()
		end
	elseif arg1 == "GE_PLAYERATTR_CHANGE" then
		local starNum = math.floor(MainPlayerAttrib:getExp()/EXP_STAR_RATIO);
		local continueBtnStarNum = getglobal("DeathFrameContinueBtnStarNum");
		if starNum < Revive_Need_Star then
			continueBtnStarNum:SetTextColor(255, 0, 0);
		else
			continueBtnStarNum:SetTextColor(255, 246, 0);
		end

		if MainPlayerAttrib:getHP() > 0 then
			deathFrame:Hide();
			if getglobal("BattleDeathFrame"):IsShown() then
				getglobal("BattleDeathFrame"):Hide();
			end
			--ClientCurGame:setOperateUI(false);
		end
	end
end

t_DeathNeedHideFrame = {
					"MItemTipsFrame",
					"GameTipsFrame",
					"NickModifyFrame",
					"ChatInputFrame",
					"ChatContentFrame",
					"RoomUIFrame",
					"FriendUIFrame",
					"ActivityFrame",
					"GameRewardFrame",
					"SetMenuFrame",
					"GameSetFrame",
					"FeedBackFrame",
					"AchievementFinishTipsFrame",
					"CreateRoomFrame",
					"AdventureNoteFrame",
					"NpcTaskFrame",
				}

function DeathFrame_OnShow()
	HideAllFrame("DeathFrame", false);
	getglobal("GongNengFrame"):Hide();

	for i=1, #(t_DeathNeedHideFrame) do
		local frame = getglobal(t_DeathNeedHideFrame[i]);
		if frame:IsShown() then
			frame:Hide();
		end
	end

	local starNum = math.floor(MainPlayerAttrib:getExp()/EXP_STAR_RATIO);
	local deathFrameContinueBtn = getglobal("DeathFrameContinueBtn");
	local deathFrameContinueBtnNormal = getglobal("DeathFrameContinueBtnNormal");
	local continueBtnStarNum = getglobal("DeathFrameContinueBtnStarNum");
	
	if starNum < Revive_Need_Star then
		continueBtnStarNum:SetTextColor(255, 0, 0);
	else
		continueBtnStarNum:SetTextColor(255, 246, 0);
	end	
	if not getglobal("DeathFrame"):IsReshow() then
	   ClientCurGame:setOperateUI(true);
	end
	ClientMgr:playSound2D("sounds/ui/info/death.ogg", 1);

	getglobal("DeathFrameChooseFrame"):Hide();

--	local text = GetS(1056);
--	getglobal("DeathFrameContinueBtnActivityDesc"):SetText(text, 138, 91, 36);

	--LLDO:迷你队长提示
	if t_ad_data.canShow(2) then
		getglobal("DeathFrameContinueBtnADIcon"):Show();
		getglobal("DeathFrameContinueBtnActivityBkg"):Show();
		getglobal("DeathFrameContinueBtnActivityIcon"):Show();
	else
		getglobal("DeathFrameContinueBtnADIcon"):Hide();
		getglobal("DeathFrameContinueBtnActivityBkg"):Hide();
		getglobal("DeathFrameContinueBtnActivityDesc"):Hide();
		getglobal("DeathFrameContinueBtnActivityIcon"):Hide();
	end
end

function DeathFrame_OnHide()
	if not getglobal("DeathFrame"):IsRehide() then
	  	ClientCurGame:setOperateUI(false);
	end

	local worldDesc = AccountManager:getCurWorldDesc();

	if worldDesc and worldDesc.worldtype == 9 then
		--录像存档, 不要显示"GongNengFrame"
	else
		getglobal("GongNengFrame"):Show();
	end
end

function DeathFrameChooseFrame_OnShow()
	local continueBtnStarNum = getglobal("DeathFrameChooseFrameContentContinueBtnStarNum");
	local starNum = math.floor(MainPlayerAttrib:getExp()/EXP_STAR_RATIO);

	if starNum < Revive_Need_Star then
		continueBtnStarNum:SetTextColor(255, 0, 0);
	else
		continueBtnStarNum:SetTextColor(255, 246, 0);
	end	
end

function DeathFrameChooseFrame_OnClick()
	getglobal("DeathFrameChooseFrame"):Hide();
end

function DeathChooseFrameADContinueBtn_OnClick()
	StatisticsAD('onclick', 2);
	if WatchADNetworkTips(OnReqWatchADRevive) then
		OnReqWatchADRevive();
	end
end
-----------------------------------ExtremityDeathFrame-------------------------------------
function ExtremityDeathFrame_OnLoad()
	this:RegisterEvent("GE_MAINPLAYER_DIE");
end

function ExtremityDeathFrame_OnEvent()
	if arg1 == "GE_MAINPLAYER_DIE" then
		local s=0;
		local reviveMode=0;
		reviveMode, s = CurWorld:getReviveMode(s);
		if CurWorld:isExtremityMode() and reviveMode == 0 then
			getglobal("ExtremityDeathFrame"):Show();
		end
	end
end

function ExtremityDeathFrame_OnShow()
	HideAllFrame("ExtremityDeathFrame", false);
	getglobal("GongNengFrame"):Hide();

	for i=1, #(t_DeathNeedHideFrame) do
		local frame = getglobal(t_DeathNeedHideFrame[i]);
		if frame:IsShown() then
			frame:Hide();
		end
	end
	
	local score = AccountManager:getAccountData():getOWScore(CurWorld:getOWID());
	local highestScore = AccountManager:getAccountData():getOWHighestScore();
	getglobal("ExtremityDeathFrameTheScore"):SetText(GetS(3176).."：".."#cffffff"..score.."#n", 235, 182, 68);
	getglobal("ExtremityDeathFrameHighestScore"):SetText(GetS(3177).."：".."#cffffff"..highestScore.."#n", 235, 182, 68);

	if score == highestScore then
		getglobal("ExtremityDeathFrameDescTitle"):Show();
	else
		getglobal("ExtremityDeathFrameDescTitle"):Hide();
	end

	ClientMgr:playSound2D("sounds/ui/info/death.ogg", 1);

	EnterMainMenuInfo.t_RestarExtremity = {};
	if AccountManager:getMultiPlayer() == 0 then	--单机
		local worldDesc = AccountManager:getCurWorldDesc();
		if worldDesc ~= nil then
			table.insert(EnterMainMenuInfo.t_RestarExtremity, {worldType=worldDesc.worldtype, name=worldDesc.worldname,
							 terrType=worldDesc.createdata.terrtype, seed=worldDesc.createdata.seedstr,
							 roleModel=AccountManager:getRoleModel()}
					)
		end
		AccountManager:requestLockOWorld(CurWorld:getOWID());
	else 						--联机
	end
	
	if not getglobal("ExtremityDeathFrame"):IsReshow() then
	ClientCurGame:setOperateUI(true);
	end
end

function ExtremityDeathFrame_OnHide()
	getglobal("GongNengFrame"):Show();
	
	if not getglobal("ExtremityDeathFrame"):IsRehide() then
	ClientCurGame:setOperateUI(false);
	end
end

function ExtremityDeathFrameBackMainMenuBtn_OnClick()
	EnterMainMenuInfo.t_RestarExtremity = {};
	getglobal("ExtremityDeathFrame"):Hide();
	ClientMgr:gotoGame("MainMenuStage");
end

function ExtremityDeathFrameRestartBtn_OnClick()
	if AccountManager:getMyWorldList():getMyCreateWorldNum() >= GetCreateMapMax() then
		MessageBox(4, GetS(10));
		getglobal("MessageBoxFrame"):SetClientString( "创建地图上限" );
		return;
	end
	getglobal("ExtremityDeathFrame"):Hide();
	ClientMgr:gotoGame("MainMenuStage");
end
