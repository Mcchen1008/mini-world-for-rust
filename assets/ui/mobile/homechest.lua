local Dry_Water_Max = 9;		--干涸状态最大露水值
local Lack_Water_Max = 9960;		--缺水状态最大露水值
local Full_Water_Max = 100000;		--饱满状态最大露水值	

local IsInFriendChest = false;
local ShowChestFriendUin = 0;		--当前显示的好友家园的好友Uin;
IsChestTreeModelLevelUp = false;  --模型是否升级
local IsChestTreeExpChange = false;  	--是否经验值改变
local IsLoveLevelProgressChange=false;	--是否爱心进度改变
local CurPlantExp = -1;	
CurPlaneLv = 0;
local ChestReqType = 0;
local CurModelID = 15001;
IsChestTreeLevelUp = false;	--是否升级
local LevelLoveDelayTime = 0.5	--等级爱心延迟显示时间
local IsDelayTime = false;
local IsShowLevelLove = false;
local EnterFriendChestPre_LevelLoveIsShow = false;
local IsSetLoveRightPosition = false;	--已经设置好爱心位置
RechargeSrc = nil;
RechargeStr = nil;
function SetStatisticRechargeSrc(src,str)
	RechargeSrc = src;
	RechargeStr = str;
end

--返回
function HomeChestFrameBackBtn_OnClick()
	if IsInFriendChest then
		IsInFriendChest = false;
		SetPlantLevelProcess();
		ShowChestFriendUin = 0;
		local level = this:GetClientUserData(0);
		this:SetClientUserData(0, 0);
		UpdateHomeChestInfo2BackFriend(level)
		--LLTODO:隐藏
		EnterFriendChestHideRoleInfo();
		ShowNextFriendChestBtn(false);
		--显示游商
		HomeChestFrameShowNpcView();
		--显示等级爱心
		if EnterFriendChestPre_LevelLoveIsShow == true  then 
			getglobal("HomeChestFrameLove"):Show();
			EnterFriendChestPre_LevelLoveIsShow = false;
		end
	else
		getglobal("HomeChestFrame"):Hide();
		if not ClientCurGame:isInGame() then
			getglobal("MiniLobbyFrame"):Show();
		else
			getglobal("GongNengFrame"):Show();
		end
	end
end

--迷你豆
function HomeChestFrameMiniBean_OnClick()
	if getglobal("BeanConvertFrame"):IsShown() then
		getglobal("BeanConvertFrame"):Hide();
	else
		getglobal("BeanConvertFrame"):Show();
	end
end

--迷你币
function HomeChestFrameMiniCoin_OnClick()
	getglobal("HomeChestFrame"):Hide();	

	if t_LLIsUseNewStoreRoleFrame then
		--LLDO:新商城
		NewStoreFrameTopMyMiniCoin_OnClick();
	else
		GongNengFrameStoreGNBtn_OnClick();--打开迷你币购买界面
		StoreFrameMiniCoinBtn_OnClick();
	end
end

--图鉴
function HomeChestFramePokedexBtn_OnClick()
	getglobal("PokedexFrame"):Show();
end

--仓库
function HomeChestFrameStashBtn_OnClick()
	getglobal("HomeChestFrame"):Hide();
	Show2HomeChestFrame = true;

	if t_LLIsUseNewStoreRoleFrame then
		--LLDO:打开新商城
		getglobal("NewStoreFrame"):Show();
		NewStoreFrameStashBtn_OnClick();
	else
		GongNengFrameStoreGNBtn_OnClick();--打开仓库界面
		StoreFrameStashBtn_OnClick();
	end
end


--好友植物
function HomeChestFrameFriendBtn_OnClick()
	this:Hide();
	getglobal("HomeChestFrameFriend"):Show();	
end

local t_InteractivePos = {
				{angle=-144, wx=-9, wy=-5, addOffset=2, scale = 1.0, addScale = -0.1},
				{angle=-136, wx=-3, wy=-5, addOffset=2, scale = 1.0, addScale = -0.1},
				{angle=-6, wx=8, wy=-8, addOffset=2, scale = 1.0, addScale = -0.1},
				{angle=16, wx=10, wy=0, addOffset=2, scale = 1.0, addScale = -0.1},
			}
function HomeChestFrame_OnLoad()
	local progressBar=getglobal("HomeChestFrameLoveProgressBar");
	progressBar:SetValue(0);

	local plantView = getglobal("HomeChestFramePlantView")

	plantView:setCameraWidthFov(30);
	plantView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	plantView:setActorPosition(-220, 0, -320);
	
	for i=1, 4 do
		local interactive = getglobal("HomeChestFrameInteractive"..i);
		local bkg = getglobal("HomeChestFrameInteractive"..i.."Bkg");
		local water = getglobal("HomeChestFrameInteractive"..i.."Water");
		local worms = getglobal("HomeChestFrameInteractive"..i.."Worms");
		bkg:SetAngle(t_InteractivePos[i].angle);
		water:SetPoint("center", interactive:GetName(), "center", t_InteractivePos[i].wx, t_InteractivePos[i].wy);
		worms:SetPoint("center", interactive:GetName(), "center", t_InteractivePos[i].wx, t_InteractivePos[i].wy);
	end

	this:RegisterEvent("GE_UPDATE_CHEST_TREE");
	this:RegisterEvent("GE_VISIT_BUDDY_CHEST");
	this:RegisterEvent("GIE_MINIBEAN_CHANGE");
	this:RegisterEvent("GIE_MINICOIN_CHANGE");

	this:setUpdateTime(0.05);
end

function HomeChestFrame_OnEvent()
	if arg1 == "GE_UPDATE_CHEST_TREE" then
		local ges = GameEventQue:getCurEvent();
		local results = ges.body.updatechesttree.result;
		if (getglobal("NewStoreFrame"):IsShown() and not getglobal("StoreFrameStash"):IsShown()) or getglobal("MiniLobbyFrame"):IsShown() then
			if getglobal("LoadLoopFrame"):IsShown() then
				getglobal("LoadLoopFrame"):Hide();
			end
			local ge = GameEventQue:getCurEvent();
			local result = ge.body.updatechesttree.result;
			if result == 1 then
				if GetFcmRate() == 0 then
					ShowAntiAddictionMsg(GetS(3693));
				else
					getglobal("NewSkinInfo"):Hide();
					getglobal("NewStoreFrame"):Hide();
					getglobal("MiniLobbyFrame"):Hide();
					getglobal("HomeChestFrame"):Show();
				end		
			elseif result == 0 then
				if t_ErrorCodeToString then
					ShowGameTips(GetS(t_ErrorCodeToString[result]), 3);
				else
					ShowGameTips(DefMgr:getStringDef(146), 3);	
				end
			end
		elseif getglobal("HomeChestFrame"):IsShown() then
			local ge = GameEventQue:getCurEvent();
			local result = ge.body.updatechesttree.result;
		
			if result == 1 then
				if getglobal("LoadLoopFrame"):IsShown() then
					getglobal("LoadLoopFrame"):Hide();
				end
				UpdateHomeChestInfo(false);	
			else
				if t_ErrorCodeToString then
					ShowGameTips(GetS(t_ErrorCodeToString[result]), 3);
				else
					ShowGameTips(DefMgr:getStringDef(146), 3);
				end				
			end
		end
	elseif arg1 == "GE_VISIT_BUDDY_CHEST" then
		if getglobal("HomeChestFrameFriend"):IsShown() or getglobal("HomeChestFrameNextFriendBtn"):IsShown() then
			local ge = GameEventQue:getCurEvent();
			local uin = ge.body.buddychest.uin;
			if uin == 0 then
				if getglobal("LoadLoopFrame"):IsShown() then
					getglobal("LoadLoopFrame"):Hide();
				end
				if not IsInFriendChest then
					ShowChestFriendUin = 0;
				end
				ShowGameTips(GetS(384), 3);
			elseif uin == ShowChestFriendUin then
				if getglobal("LoadLoopFrame"):IsShown() then
					getglobal("LoadLoopFrame"):Hide();
				end
				IsInFriendChest = true;
				HideAllChestAttentionCheck();
				getglobal("HomeChestFrameFriend"):Hide();
				local curLevel = HomeChestMgr:getBuddyChestTreeLevel();
				getglobal("HomeChestFrameBackBtn"):SetClientUserData(0, curLevel);
				UpdateFriendHomeChestInfo(ge.body.buddychest.level, uin);
				--LLTODO:显示下翻按钮
				ShowNextFriendChestBtn(true);
			end
		end
	elseif arg1 == "GIE_MINICOIN_CHANGE" then
		if getglobal("HomeChestFrame"):IsShown() then
			local num = AccountManager:getAccountData():getMiniCoin();
			local oldNum = tonumber( getglobal("HomeChestFrameMiniCoinFont"):GetText() );
			getglobal("HomeChestFrameMiniCoinFont"):SetText(num);
			if oldNum < num then
				getglobal("HomeChestFrameMiniCoinUvA"):SetUVAnimation(60, false);
			end
		end
	elseif arg1 == "GIE_MINIBEAN_CHANGE" then
		if getglobal("HomeChestFrame"):IsShown() then
			local beanNum = AccountManager:getAccountData():getMiniBean();
			local oldNum = tonumber( getglobal("HomeChestFrameMiniBeanFont"):GetText() );
			getglobal("HomeChestFrameMiniBeanFont"):SetText(beanNum);
			if oldNum < beanNum then
				getglobal("HomeChestFrameMiniBeanUvA"):SetUVAnimation(60, false);
			end
		end
	end
end

--等级宝箱
function ShowLevelLoveFrame()
	Log("ShowLevelLoveFrame---")
	if getglobal("HomeChestFrame"):IsShown()	then
		local content = getglobal("HomeChestFrameLove");
		local baoxiangInfo = AccountManager:get_chest_baoxianginfo();
		local progressBar=getglobal("HomeChestFrameLoveProgressBar");

		if baoxiangInfo.status == "weilingqu"	then
			if not content:IsShown()	then
				Log("weilingqu--Show-");
				content:Show();
			end
			Log("weilingqu---");
			local CurHomeChestDef = baoxiangInfo.def;
			Log("InvolvedID:" .. CurHomeChestDef.InvolvedID .. " Type:" .. CurHomeChestDef.Type .. " OpenLevel:" .. CurHomeChestDef.OpenLevel .. " Time:" .. CurHomeChestDef.Time ..  " Tick:" .. baoxiangInfo.tick .. " Status:" .. baoxiangInfo.status);
			local progressPencent = string.format("%0.2f", baoxiangInfo.tick/CurHomeChestDef.Time);
			progressBar:SetValue(progressPencent);

		elseif baoxiangInfo.status == "kelingqu"	then
			if not content:IsShown()	then
				content:Show();
			end
			Log("kelingqu--");
			progressBar:SetValue(1.0);
			local loveUvA = getglobal("HomeChestFrameLoveProgressBarUvA");
				if not loveUvA:IsShown() then
				loveUvA:Show();
				loveUvA:SetSize(129,129);
				loveUvA:SetUVAnimation(30, true);
			end
		else
			content:Hide();
		end
	end
end

function UpdateHomeChestInfo2BackFriend(level)
	--角色信息
	local headIndex = AccountManager:getRoleModel();
	local skinModel = AccountManager:getRoleSkinModel();
	if skinModel > 0 then
		local skinDef = DefMgr:getRoleSkinDef(skinModel);
		if skinDef ~= nil then
			headIndex = skinDef.Head;
		end
	end


	--如果有自定义头像文件，先切换头像文件
	local head_path_ = getkv( "head_pic_cache" );
	if  head_path_ and #head_path_>0 and gFunc_isStdioFileExist( head_path_ ) then
		getglobal("HomeChestFrameRoleInfoHeadBtnIcon"):SetTexture( head_path_ );
	else
		getglobal("HomeChestFrameRoleInfoHeadBtnIcon"):SetTexture("ui/roleicons/"..headIndex..".png");
	end	

	getglobal("HomeChestFrameRoleInfoName"):SetText(AccountManager:getNickName());
	getglobal("HomeChestFrameRoleInfoUin"):SetText(GetS(359)..GetMyUin());

	local uiVipIcon1 = getglobal("HomeChestFrameRoleInfoVipIcon1");
	local uiVipIcon2 = getglobal("HomeChestFrameRoleInfoVipIcon2");
	local vipDispInfo = UpdateAccountVipIcons(uiVipIcon1, uiVipIcon2);

	getglobal("HomeChestFrameRoleInfoName"):SetPoint("topleft", "HomeChestFrameRoleInfo", "topleft", 80+vipDispInfo.nextUiOffsetX, 16);

	--植物等级经验		
	getglobal("HomeChestFrameLevel"):Show();
	getglobal("HomeChestFramePlantInfo"):Show();

	--模型
	local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();
	if level ~= chestTreeInfo.level then
		local view = getglobal("HomeChestFramePlantView");
		local plantBody = view:getActorbody(1);
		if plantBody then
			plantBody:detachUIModelView(view, 1);
		end

		plantBody = UIActorBodyManager:getPlantBody(GetPlantModelID(chestTreeInfo.level), false);
		if plantBody then
			plantBody:attachUIModelView(view, 1);
			view:playActorAnim(100200,1);
		end
	end

	--水滴
	local water = chestTreeInfo.water;
	local waterNum = 0;
	if water <= 20 then 
		waterNum = 3;
	elseif water <= 40 then
		waterNum = 2;
	elseif water <= 60 then
		waterNum = 1;
	end
	for i=1, 4 do
		local interactive = getglobal("HomeChestFrameInteractive"..i);
		local waterIcon = getglobal("HomeChestFrameInteractive"..i.."Water");
		local wormsIcon = getglobal("HomeChestFrameInteractive"..i.."Worms");

		if i<= waterNum then
			interactive:Show();
			waterIcon:Show();
			wormsIcon:Hide();
		else
			interactive:Hide();
		end
	end

	--宝箱
	for i=1, 5 do
		local fruit = getglobal("HomeChestFrameFruit"..i);
		if i <= chestTreeInfo.chestNum then
			fruit:Show();
		else
			fruit:Hide();
		end
	end
end

function UpdateFriendHomeChestInfo(level, uin)
	--角色信息
	local buddyDetail = BuddyManager:getBuddyDetailByUin(uin);
	if buddyDetail ~= nil then
		local headIndex = buddyDetail.model;
		local skinModel = buddyDetail.skinid;
		if skinModel > 0 then
			local skinDef = DefMgr:getRoleSkinDef(skinModel);
			if skinDef ~= nil then
				headIndex = skinDef.Head;
			end
		end

		--如果有自定义头像文件，先切换头像文件
		local head_path_ = getkv( "head_pic_cache" );
		if  head_path_ and #head_path_>0 and gFunc_isStdioFileExist( head_path_ ) then
			getglobal("HomeChestFrameRoleInfoHeadBtnIcon"):SetTexture( head_path_ );
		else
			getglobal("HomeChestFrameRoleInfoHeadBtnIcon"):SetTexture("ui/roleicons/"..headIndex..".png");
		end
		
		--getglobal("HomeChestFrameRoleInfoHeadBtnIcon"):SetTexture("ui/roleicons/"..headIndex..".png");	
		getglobal("HomeChestFrameRoleInfoName"):SetText(buddyDetail.nickname);
		getglobal("HomeChestFrameRoleInfoUin"):SetText(GetS(359)..uin);

		local vipInfo = buddyDetail.vipinfo;
		local uiVipIcon1 = getglobal("HomeChestFrameRoleInfoVipIcon1");
		local uiVipIcon2 = getglobal("HomeChestFrameRoleInfoVipIcon2");
		local vipDispInfo = UpdateVipIcons(vipInfo, uiVipIcon1, uiVipIcon2);

		getglobal("HomeChestFrameRoleInfoName"):SetPoint("topleft", "HomeChestFrameRoleInfo", "topleft", 80+vipDispInfo.nextUiOffsetX, 16);
	end

	--植物等级经验		
	getglobal("HomeChestFrameLevel"):Hide();
	getglobal("HomeChestFramePlantInfo"):Hide();

	--模型
	local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();
	local curLevel = HomeChestMgr:getBuddyChestTreeLevel();
	local view = getglobal("HomeChestFramePlantView");

	if level ~= 0 and curLevel ~= level then	--上一个查看的好友的家园植物模型
		local plantBody = view:getActorbody(1);	
		if plantBody then	
			plantBody:detachUIModelView(view, 1);
		end
	end
	if curLevel ~= chestTreeInfo.level then		--自己的家园植物模型
		local plantBody = view:getActorbody(1);
		if plantBody then
			plantBody:detachUIModelView(view, 1);
		end
	end

	local plantBody = UIActorBodyManager:getPlantBody(GetPlantModelID(curLevel), false);
	plantBody:attachUIModelView(view, 1);
	view:playActorAnim(100200,1);

	--水滴
	local waterNum 	= AccountManager:getWater(uin);
	local wormsNum	= AccountManager:getWorms(uin);

	for i=1, 4 do
		local interactive = getglobal("HomeChestFrameInteractive"..i);
		local water = getglobal("HomeChestFrameInteractive"..i.."Water");
		local worms = getglobal("HomeChestFrameInteractive"..i.."Worms");

		interactive:Show();
		if i<= waterNum then		
			water:Show();
			worms:Hide();
		elseif i<= waterNum+wormsNum then
			water:Hide();
			worms:Show();
		else
			interactive:Hide();
		end
	end

	--宝箱
	for i=1, 5 do
		local fruit = getglobal("HomeChestFrameFruit"..i);
		fruit:Hide();
	end


	--LLTODO:进入好友家园, 显示好友角色信息
	EnterFriendChestShowRoleInfo();
end

local ModelLevelUpEffectTime = 1;	--模型升级时播放动作的时间
local LevelUpUvA1Time = 1.2;		--经验特效1播放的时间
local LevelLoveTime = 2.0;			--爱心特效播放时间
local WaitSetExpTime = 0;		--特效播完再设置经验数字
local t_OpenGrowUpAddOffset = {1, 1, 1, 1, 1}
local t_ADTipsAddOffset = {1, 1, 1, 1, 1}
local t_FruitRipeAddOffset = {1, 1, 1, 1, 1};

function HomeChestFrame_OnUpdate()
	local chestInfosNum = HomeChestMgr:getChestInfosNum();
	for i=1, chestInfosNum do
		local chestInfo = HomeChestMgr:getChestInfo(i-1);
		if chestInfo.type ~= 1 and chestInfo.state == 1 then 	--非金果实的倒计时中
			local timeFont = getglobal("HomeChestFrameFruit"..i.."TimeFont");
			local time = chestInfo.time - AccountManager:getSvrTime();
			if time > 0 then
				local hour = math.floor(time/3600);
				local remain = time-hour*3600;
				local minute = math.floor(remain/60);
				local seconds = remain - minute*60;
				
				if hour > 0 and hour < 10 then
					hour = "0"..hour;
				end
				if minute >= 0 and minute < 10 then
					minute = "0"..minute;
				end
				if seconds >= 0 and seconds < 10 then
					seconds = "0"..seconds;
				end			
				local text = hour..":"..minute;
				if hour == 0 then
					text = minute..":"..seconds;
				end
				timeFont:SetText(text);
			else				--成熟了
				UpdateFruit2Ripe(i);
			end
		end
		local fruit = getglobal("HomeChestFrameFruit"..i);
		local openGrowUp = getglobal(fruit:GetName().."OpenGrowUp");
		if openGrowUp:IsShown() then
			local offsetY = openGrowUp:GetAnchorOffsetY() + t_OpenGrowUpAddOffset[i];
			if offsetY + 40 > 2 then
				t_OpenGrowUpAddOffset[i] = -1;
			elseif offsetY + 40 < -2 then
				t_OpenGrowUpAddOffset[i] = 2;
			end

			openGrowUp:SetPoint("top", fruit:GetName(), "top", 0, offsetY);
		end

		local adTips = getglobal(fruit:GetName() .. "ADTips");
		if adTips:IsShown() then 
			--	local offsetY = adTips:GetAnchorOffsetY() + t_ADTipsAddOffset[i];
			-- 此处隐藏 再显示 可能其他位移会不一致，所以统一用第一个的ADTips的位移了
			local offsetY =  getglobal("HomeChestFrameFruit1ADTips"):GetAnchorOffsetY() + t_ADTipsAddOffset[i];
			if offsetY > 2 then
				t_ADTipsAddOffset[i] = -1;
			elseif offsetY < -16 then
				t_ADTipsAddOffset[i] = 2;
			end

			adTips:SetPoint("bottom", fruit:GetName() .. "Time", "top", 0, offsetY);
		end

		if chestInfo.type ~= 1 and GetFruitRealState(chestInfo) == 2 then 	--非金果实成熟时
			local icon = getglobal(fruit:GetName().."Icon");
			local offsetY = icon:GetAnchorOffsetY() + t_FruitRipeAddOffset[i];
			if offsetY + 20 > 2 then
				t_FruitRipeAddOffset[i] = -1;
			elseif offsetY + 20 < -2 then
				t_FruitRipeAddOffset[i] = 1;
			end

			icon:SetPoint("center", fruit:GetName(), "center", 0, offsetY);
			SetMatureFruit(fruit:GetName(),true,nil)
		end

		--LLTODO:赠送给新手的成熟金果实,上下跳动
		if chestInfo.type == 1 then
			--家园信息
			local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();
			--Log("(LLTODO:)等级:"..chestTreeInfo.level);
			--Log("(LLTODO:)经验:"..chestTreeInfo.exp);
			--新手:等级=1，经验=0.
			if nil ~= AccountManager.check_chest_bonus and AccountManager:check_chest_bonus() then
				local icon = getglobal(fruit:GetName().."Icon");
				local offsetY = icon:GetAnchorOffsetY() + t_FruitRipeAddOffset[i];
				if offsetY + 20 > 2 then
					t_FruitRipeAddOffset[i] = -1;
				elseif offsetY + 20 < -2 then
					t_FruitRipeAddOffset[i] = 1;
				end

				icon:SetPoint("center", fruit:GetName(), "center", 0, offsetY);
			end
		end
	end

	if ModelLevelUpEffectTime < 1 then
		ModelLevelUpEffectTime = ModelLevelUpEffectTime + arg1;
		if ModelLevelUpEffectTime >= 1 then
			ModelLevelUpEffectTime = 1;
			if not IsInFriendChest then
				local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();
				if chestTreeInfo ~= nil and chestTreeInfo.level <= 50 then
					local view = getglobal("HomeChestFramePlantView");
					local plantBody = view:getActorbody(1);
					if plantBody then
						plantBody:detachUIModelView(view, 1);
					end

					CurModelID = GetPlantModelID(chestTreeInfo.level);
					plantBody = UIActorBodyManager:getPlantBody(CurModelID, false);
					plantBody:attachUIModelView(view, 1);
					view:playActorAnim(100200,1);
					IsDelayTime = true;
					LevelLoveDelayTime = 0.5;
				end
			end
		end
	end

	--LLTODO:吐迷你豆动画结束, 播放特效"获取迷你豆"特效
	if ModelGetBeanEffectTime < 1 then
		ModelGetBeanEffectTime = ModelGetBeanEffectTime + arg1;
		if ModelGetBeanEffectTime >= 1 then
			ModelGetBeanEffectTime = 1;
			--getglobal("HomeChestFrameTXGetBeans"):SetUVAnimation(60, false);	--播放特效:流星(暂时去掉特效20170811)
			--getglobal("HomeChestFrameMiniBeanUvA"):SetUVAnimation(60, false);	--迷你豆闪烁

			local view = getglobal("HomeChestFramePlantView");
			view:playActorAnim(100200,1);
		end
	end

	--水滴、除虫
	for i=1, 4 do
		local interactive = getglobal("HomeChestFrameInteractive"..i);		
		local icon = nil;
		local water = getglobal("HomeChestFrameInteractive"..i.."Water");
		local worms = getglobal("HomeChestFrameInteractive"..i.."Worms");
		if water:IsShown() then
			icon = getglobal("HomeChestFrameInteractive"..i.."Water");
		elseif worms:IsShown() then
			icon = getglobal("HomeChestFrameInteractive"..i.."Worms");
		end

		if icon ~= nil then
			t_InteractivePos[i].scale = t_InteractivePos[i].scale + t_InteractivePos[i].addScale;
			if t_InteractivePos[i].scale >= 1 then
				t_InteractivePos[i].addScale = - 0.02;
			elseif t_InteractivePos[i].scale < 0.84 then
				t_InteractivePos[i].addScale = 0.04;
			end
			icon:SetSize(55*t_InteractivePos[i].scale, 70*t_InteractivePos[i].scale);
		end
	end

	if IsChestTreeLevelUp then
		UpdatePlantLvUpReward();
	end
	if IsChestTreeModelLevelUp then
		UpdatePlant2ModelLevelUp()
	end
	
	if IsChestTreeExpChange then
		if not getglobal("HomeChestFrameFruitInfo"):IsShown() and 
		   not getglobal("OpenFruitFrame"):IsShown() then
	--	   not getglobal("PokedexFrame"):IsShown() then
			if LevelUpUvA1Time == 1.2 then
				local process = getglobal("HomeChestFrameLevel"):GetClientUserData(0);
				local x = 248*process/100 - 5;
				local y = math.abs(process-50)*55/100 - 50;
				getglobal("HomeChestFrameLevelUvA"):SetPoint("center", "HomeChestFrameLevel", "bottomleft", x, y);
			--	getglobal("HomeChestFrameLevelUvA"):Show();
				getglobal("HomeChestFrameLevelUvA"):SetUVAnimation(80, false);
				getglobal("HomeChestFrameLevel"):SetClientUserData(0, 0);
			end
			LevelUpUvA1Time = LevelUpUvA1Time - arg1;
			if LevelUpUvA1Time < 0 then
				--[[
				LevelUpUvA1Time = 1.2;
				getglobal("HomeChestFrameLevelUvA2"):Show();
				getglobal("HomeChestFrameLevelUvA2"):SetUVAnimation(50, false);

				WaitSetExpTime = 1.2;
				]]
				LevelUpUvA1Time = 1.2;
				SetPlantExpPercent();
				IsChestTreeExpChange = false;
			end
			--[[
			if WaitSetExpTime > 0 then
				WaitSetExpTime = WaitSetExpTime - arg1;
				if WaitSetExpTime < 0 then
					SetPlantExpPercent();
					IsChestTreeExpChange = false;
				end
			end
			]]
		end
	end
	if IsLoveLevelProgressChange	then
		if not getglobal("HomeChestFrameFruitInfo"):IsShown()	and
		   not getglobal("OpenFruitFrame"):IsShown()	and 
		   getglobal("HomeChestFrameLove"):IsShown()	then
		   	if LevelLoveTime == 2.0	then
				getglobal("HomeChestFrameLoveUnlockFruitUvA"):SetUVAnimation(30, true);
			end
			LevelLoveTime = LevelLoveTime - arg1;
			if LevelLoveTime < 0	then
				getglobal("HomeChestFrameLoveUnlockFruitUvA"):StopUVAnim();
				LevelLoveTime = 2.0
				IsLoveLevelProgressChange = false;
			end
		end

	end
    if IsShowLevelLove == true then
		if LevelLoveDelayTime < 0	then
			if IsDelayTime == true then

				SetLevelLovePosition()
				IsDelayTime = false;
			end
			LevelLoveDelayTime = 0.5;
		end
		LevelLoveDelayTime = LevelLoveDelayTime - arg1
		if IsSetLoveRightPosition == true then
			ShowLevelLoveFrame();
			IsShowLevelLove = false;
		end
	end
	if get_chest_baoxiang_statics_id ~= nil then
		statisticsGameEvent(7000,"%s","HomeChestOpen");
	end

	-- 游商显示倒计时
	local showTimeOut = AccountManager:get_chest_traderdef().ShowTimeOut;
	goodsInfo = AccountManager:get_chest_trader_info();
    traderShowTime = showTimeOut + goodsInfo.ShowTime - AccountManager:getSvrTime();
    if traderShowTime > 0 then
        local tipsTime = getglobal("HomeChestFrameNpcTraderInfoTipsTime");
        local btnTimeFont = getglobal("HomeChestFrameNpcCheckClickBtnTimeFont");
        local hour = math.floor(traderShowTime/3600);
        local remain = traderShowTime - hour*3600;
        local minute = math.floor(remain/60);
        local seconds = remain - minute*60;

        if hour >= 0 and hour < 10 then
            hour = "0"..hour;
        end
        if minute >= 0 and minute < 10 then
            minute = "0"..minute;
        end
        if seconds >= 0 and seconds < 10 then
            seconds = "0"..seconds;
        end
        -- local text = hour..":"..minute..":"..seconds; 
        local text = minute..":"..seconds; 
        tipsTime:SetText(text);
        btnTimeFont:SetText(GetS(3179).." "..text);
    elseif traderShowTime <=0 then
        if getglobal("BeanConvertFrame"):IsShown() and getglobal("PurchaseItem"):IsShown() then
        	getglobal("BeanConvertFrame"):Hide();
        end
        HomeChestNpcTradeFramePurchaseItem_OnHide();
        HomeChestFrameNpcTraderInfoCloseBtn_OnClick();
        if getglobal("HomeChestFrameNpcView"):IsShown() then
	        HomeChestFrameNpcViewHide();
	        if traderShowTime == 0 then
		        ShowGameTips(GetS(262), 3);
		    end
	    end
    end
end

function UpdateFruit2Ripe(index)	
	if index > HomeChestMgr:getChestInfosNum() then return end

	local fruit = getglobal("HomeChestFrameFruit"..index);
	local ripeUvA = getglobal(fruit:GetName().."RipeUvA");
	if ripeUvA:IsShown() or IsInFriendChest then
		return;
	end
	
	local price = getglobal(fruit:GetName().."Price");
	local beanIcon = getglobal(fruit:GetName().."BeanIcon");
	local descBkg = getglobal(fruit:GetName().."DescBkg");
	local open = getglobal(fruit:GetName().."Open");
	local ripening = getglobal(fruit:GetName().."Ripening");		--立即成熟
	local openGrowUp = getglobal(fruit:GetName().."OpenGrowUp");		--开启成长
	local time = getglobal(fruit:GetName().."Time");			--倒计时时间
	

	price:Hide();
	beanIcon:Hide();
	ripening:Hide();
	openGrowUp:Hide();
	time:Hide();
	descBkg:Show();
	open:Show();
	open:SetText(GetS(198));
	ripeUvA:SetUVAnimation(120, true);
	UpdateFruitInfo2Ripe(index);
	ClientMgr:playSound2D("sounds/ui/plant/plant_fruit_ripe.ogg", 1);
end

ModelGetBeanEffectTime = 1;	--迷你豆增加动画时间
function HomeChestFrame_OnShow()
	ModelLevelUpEffectTime = 1;
	ShowChestFriendUin = 0;
	IsInFriendChest = false;
	getglobal("HomeChestFramePlantInfoContent"):Hide();
	InitHomeChestFrame();
	UpdateHomeChestInfo(true);
	HomeChestNoviceGuide();

	InitPokedexRedTag();

	if ClientCurGame:isInGame() and not getglobal("HomeChestFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end

	--LLTODO:生成好友家园水滴和虫子数量
	CreateFriendHomeWaterAndWormsByTime();

	--LLTODO:弹出设置密码窗口
	if if_alert_no_pass() and AccountManager:getNoviceGuideState("wlcmhomechest") then
		SetAccountLoginFrame(1);
	end

	--进入家园时刷新家园游商
	local showTimeOut = AccountManager:get_chest_traderdef().ShowTimeOut;
	goodsInfo = AccountManager:get_chest_trader_info();
    traderShowTime = showTimeOut + goodsInfo.ShowTime - AccountManager:getSvrTime();
	local list = goodsInfo and goodsInfo.list or {};
	if #list ~= 0 and traderShowTime > 0 then
		HomeChestFrameNpcViewShow();
		GetGoodsList();
	else
		HomeChestFrameNpcViewHide();
	end
	
	-- 统计游商出现事件
	if AccountManager:get_chest_trader_statics_id() ~= nil then
		statisticsGameEvent(7100)
	end

	--节日奖励横幅

	local harvestDef = AccountManager:get_homeharvestupdef();
	local curtime = AccountManager:getSvrTime();
	Log("StartTime:" .. harvestDef.StartTime .. " EndTime:" .. harvestDef.EndTime .. " Open:" .. harvestDef.Open
		 .. " CurTime:" .. curtime);
	if curtime >= harvestDef.StartTime and curtime <= harvestDef.EndTime and harvestDef.Open == 1	then
		getglobal("HomeChestFrameHolidayAwards"):Show();
		local content = getglobal("HomeChestFrameHolidayAwardsContent");
		content.SetText(GetS(1021));--福利周活动，家园双丰收
	end
end

function HomeChestNoviceGuide()
	if not AccountManager:getNoviceGuideState("wlcmhomechest") then
		SetGuideTipsInfo(-260, 115, 1, GetS(399));
		SetGuideFingerInfo(640, 340, 0, 5, true, 100);
		getglobal("HomeChestGuideFrame"):Show();
	elseif not AccountManager:getNoviceGuideState("openfruit") then

	end
end

function InitHomeChestFrame()
	ModelLevelUpEffectTime = 1;
	ShowChestFriendUin = 0;
	IsInFriendChest = false;
	IsChestTreeLevelUp = false;
	IsChestTreeModelLevelUp = false;
	IsChestTreeExpChange = false;
	IsLoveLevelProgressChange = false;
	IsSetLoveRightPosition = false;
	IsShowLevelLove = false;
	IsDelayTime = false;
	LevelUpUvA1Time = 1.2;
	LevelLoveTime = 2.0;
	getglobal("HomeChestFrameLoveUnlockFruitUvA"):StopUVAnim();
	if getglobal("HomeChestFrameLove"):IsShown()	then
		getglobal("HomeChestFrameLove"):Hide();
	end
	LevelLoveDelayTime = 0.5;
	WaitSetExpTime = 0;
	for i=1, 5 do
		local fruit = getglobal("HomeChestFrameFruit"..i);
		local openGrowUp = getglobal(fruit:GetName().."OpenGrowUp");
		openGrowUp:SetPoint("top", fruit:GetName(), "top", 0, -30);
	end

	getglobal("HomeChestFramePlantInfoContentStateRich2"):SetText(GetS(884), 255, 255, 255);

	--LLTODO:隐藏
	EnterFriendChestHideRoleInfo();
	ShowNextFriendChestBtn(false);
end

function HomeChestFrame_OnHide()	
	if not IsInFriendChest then
		local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();
		if chestTreeInfo ~= nil then
			local view = getglobal("HomeChestFramePlantView");
			local plantBody = view:getActorbody(1);
			if plantBody then
				plantBody:detachUIModelView(view, 1);
			end
		end
	else
		IsInFriendChest = false;
		ShowChestFriendUin = 0;
		local level = HomeChestMgr:getBuddyChestTreeLevel();
		UpdateHomeChestInfo2BackFriend(level)
	end

	if getglobal("BeanConvertFrame"):IsShown() then
		getglobal("BeanConvertFrame"):Hide();
	end

	if ClientCurGame:isInGame() and not getglobal("HomeChestFrame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end
end

function HomeChestFrame_OnMouseUp()
	local plantView = getglobal("HomeChestFramePlantView")
	local index = plantView:getActorOnScreenPoint(GetCursorPosX(),GetCursorPosY());
	if index ~= -1 then		--挑逗
		plantView:playActorAnim(100202, index);
		ClientMgr:playSound2D("sounds/ui/plant/plant_say.ogg", 1);
	end
end

--家园游商的商品信息
local Page_Goods_Max_Num = 50;
local t_GoodsList = {};						--存游商现有的商品信息
local goodsInfo = {};						--存从服务器获取的商品，在进入家园时刷新
local goodsIndex = 0;						--当前选择的商品
local traderShowTime = 0;					--npc显示的剩余时间，在家园的OnUpdate赋值

--获取商品
function GetGoodsList()
	local allGoodsList = AccountManager:get_chest_traderdef(); 				-- 获取商品的详细信息
	print("luoshun get_chest_traderdef allGoodsList : ", allGoodsList);

	t_GoodsList = {};
	local num = #(goodsInfo.list)
	for i=1, num do
		local homeTraderDef = allGoodsList.ByItemID[goodsInfo.list[i]]
		if homeTraderDef then
			table.insert(t_GoodsList, homeTraderDef)
		end
	end
end

--编辑商品界面
function LoadGoods()
	print("luoshun t_GoodsList", t_GoodsList);
	if #(t_GoodsList) <= 4 then
		getglobal("GoodsBoxPlane"):SetSize(972, 352)
	elseif #(t_GoodsList) > 4 then
		getglobal("GoodsBoxPlane"):SetSize(972, (#(t_GoodsList)/2)*133)
	end
	for i=1, Page_Goods_Max_Num do
		local item = getglobal("GoodsItem"..i)
		local bkg = getglobal("GoodsItem"..i.."Bkg")
		local icon = getglobal("GoodsItem"..i.."Icon")
		local chip = getglobal("GoodsItem"..i.."Chip")
		local name = getglobal("GoodsItem"..i.."Name")
		local surplus = getglobal("GoodsItem"..i.."Surplus")
		local surplusNum = getglobal("GoodsItem"..i.."SurplusNum")
		local cost = getglobal("GoodsItem"..i.."Cost")
		local currencyIcon = getglobal("GoodsItem"..i.."CurrencyIcon")
		local sellOut = getglobal("GoodsItem"..i.."SellOut")
		if i <= #(t_GoodsList) then 										
			item:Show()
			local itemID = t_GoodsList[i].ItemID
			local itemDef = DefMgr:getItemDef(itemID)
			local maxNum = t_GoodsList[i].MaxNum
			local goodsBuyNum = goodsInfo.history[itemID].BuyNum - 1

			if itemDef ~= nil then 														-- 判断商品是否存在
				SetItemIcon(icon, itemID)
				name:SetText(itemDef.Name)
				surplusNum:SetText(maxNum - goodsBuyNum)
				local totalPrice = goodsInfo.history[itemID].Price*(t_GoodsList[i].PriceAdd^goodsBuyNum)
				totalPrice = math.ceil(totalPrice)
				cost:SetText(totalPrice)
				if itemDef.Chip == 1 then 													-- 判断是否属于碎片
					chip:Show()
				end
			end

			-- 判断商品是否售罄
			if maxNum > goodsBuyNum then						
				cost:Show()
				currencyIcon:Show()
				sellOut:Hide()
			else
				cost:Hide()
				currencyIcon:Hide()
				sellOut:Show()
			end

			bkg:Show()
			icon:Show()
			name:Show()
			surplusNum:Show()
		else
			bkg:Hide()
			icon:Hide()
			chip:Hide()
			name:Hide()
			surplus:Hide()
			surplusNum:Hide()
			cost:Hide()
			currencyIcon:Hide()
		end
	end

end

-- 由好友家园切换回自己家园的判断游商是否存在
function HomeChestFrameShowNpcView()
	goodsInfo = AccountManager:get_chest_trader_info();
	local showTimeOut = AccountManager:get_chest_traderdef().ShowTimeOut;
	traderShowTime = showTimeOut + goodsInfo.ShowTime - AccountManager:getSvrTime(); 	-- 手动刷新时间
	local list = goodsInfo and goodsInfo.list or {}
	if #list ~= 0 and traderShowTime > 0 then									
		HomeChestFrameNpcViewShow();
	else
		HomeChestFrameNpcViewHide();
	end
end

-- 显示游商
function HomeChestFrameNpcViewShow()
	goodsInfo = AccountManager:get_chest_trader_info();
	local showTimeOut = AccountManager:get_chest_traderdef().ShowTimeOut;
	traderShowTime = showTimeOut + goodsInfo.ShowTime - AccountManager:getSvrTime();
	local list = goodsInfo and goodsInfo.list or {}
	if #list ~= 0 and traderShowTime > 0 then
		getglobal("HomeChestFrameNpcCheckClickBtn"):Enable();
		getglobal("HomeChestFrameNpcCheckClickBtnTips"):SetText(GetS(261));
		getglobal("HomeChestFrameNpcView"):Show();
		getglobal("HomeChestFrameNpcCheckClickBtnTips"):Show();
		getglobal("HomeChestFrameNpcCheckClickBtnIcon"):Show();
		getglobal("HomeChestFrameNpcCheckClickBtnTimeFont"):Show();
	end
end

-- 关闭游商
function HomeChestFrameNpcViewHide()
	getglobal("HomeChestFrameNpcCheckClickBtn"):Disable();
	getglobal("HomeChestFrameNpcView"):Hide();
	getglobal("HomeChestFrameNpcCheckClickBtnTips"):Hide();
	getglobal("HomeChestFrameNpcCheckClickBtnIcon"):Hide();
	getglobal("HomeChestFrameNpcCheckClickBtnTimeFont"):Hide();
end

-- 点击游商显示游商出售的商品界面	
function HomeChestFrameNpcCheckClickBtn_OnClick()
	print("luoshun GetMyUin : ", GetMyUin());
	if getglobal("HomeChestFrameNpcView"):IsShown() then
		ClientMgr:playSound2D("sounds/ui/plant/plant_businessman_open.ogg", 1);
		getglobal("HomeChestFrameNpcTraderInfo"):Show();
		HomeChestFrameNpcTraderInfo_OnShow();
	end
end

-- 关闭游商的商品界面
function HomeChestFrameNpcTraderInfoCloseBtn_OnClick()
	if getglobal("HomeChestFrameNpcTraderInfo"):IsShown() then
		getglobal("HomeChestFrameNpcTraderInfo"):Hide()
	end
end

-- 找出固定长度的中文字符串里面的颜色符号
-- function GetFixedLenString(s, FixedLen)
-- 	local len = FixedLen
-- 	local dstString = s
-- 	local index = 0
-- 	while string.len(s) > len do
-- 		dstString = string.sub(s, 1, len)

-- 		local i = index
-- 		local j = 0
-- 		while true do   							
-- 			index = i
-- 			i = string.find(dstString, "#", i+1)
-- 			if i == nil then break end
-- 			j = j + 1
-- 		end
-- 		if j%2 == 0 then
-- 			len = len + 10*j/2
-- 		else
-- 			len = len + 10*(j - 1)/2 + 8
-- 		end

-- 		print("luoshun len : "..len..", FixedLen : "..FixedLen..", maxLen : "..string.len(s))
-- 		if len == FixedLen then break end
-- 		FixedLen = len
-- 	end

-- 	if string.find(dstString, "-", 1) then
-- 		len = len -2
-- 	end

-- 	dstString = string.sub(s, 1, len)
-- 	dstString = dstString.."#n..."
-- 	return dstString
-- end

function SetStringByLine()
	local lines = getglobal("PurchaseItemDesc"):GetTextLines()
	if lines > 1 then
		--getglobal("PurchaseItemDesc"):SetSize(360, 32);--	resizeRichHeight(32)
		getglobal("PurchaseItemDescBkg"):Show()
	else
		if getglobal("PurchaseItemDescBkg"):IsShown() then
			getglobal("PurchaseItemDescBkg"):Hide()
		end
	end
end

--编辑购买界面
function HomeChestFrameGoodsItem_OnClick()
	goodsIndex = this:GetClientID()
	local itemID = t_GoodsList[goodsIndex].ItemID;

	local icon = getglobal("PurchaseItemIcon")
	local chipIcon = getglobal("PurchaseItemChipIcon")
	local name = getglobal("PurchaseItemName")
	local explainTips = getglobal("PurchaseItemExplainTips")
	local desc = getglobal("PurchaseItemDesc")
	local surplusNum = getglobal("PurchaseItemSurplusNum")
	local btnName = getglobal("PurchaseItemPurchaseBtnName");
	local cost = getglobal("PurchaseItemPurchaseBtnCost");
	local currencyIcon = getglobal("PurchaseItemPurchaseBtnCurrencyIcon");
	local PurchaseBtn = getglobal("PurchaseItemPurchaseBtn");
	local btnNormal = getglobal("PurchaseItemPurchaseBtnNormal");
	local btnPushedBG = getglobal("PurchaseItemPurchaseBtnPushedBG");
	local sellOut = getglobal("PurchaseItemPurchaseBtnSellOut");
	local itemDef = DefMgr:getItemDef(itemID);
	local description = itemDef.Desc
	-- description = GetFixedLenString(description, 54)

	SetItemIcon(icon, itemID)
	if itemDef.Chip == 1 then
		chipIcon:Show()
	end
	name:SetText(itemDef.Name)
	desc:SetText(description, 231, 212, 153)
	SetStringByLine()
	local goodsBuyNum = goodsInfo.history[itemID].BuyNum - 1; 											--已卖数量
	local totalPrice = goodsInfo.history[itemID].Price*(t_GoodsList[goodsIndex].PriceAdd^goodsBuyNum);
	totalPrice = math.ceil(totalPrice)
	-- cost:SetText(t_GoodsList[goodsIndex].Price + t_GoodsList[goodsIndex].PriceAdd*goodsBuyNum)		--价格随购买的次数递增
	cost:SetText(totalPrice)
	surplusNum:SetText(t_GoodsList[goodsIndex].MaxNum - goodsBuyNum)

	icon:Show()
	name:Show()
	desc:Show()
	surplusNum:Show()
	cost:Show()
	getglobal("PurchaseItem"):Show()

	--判断商品是否售完
	goodsInfo = AccountManager:get_chest_trader_info();
	local maxNum = t_GoodsList[goodsIndex].MaxNum;
	local surplusNum = maxNum - goodsInfo.history[itemID].BuyNum + 1;
	if surplusNum > 0 then
		PurchaseBtn:Enable();
		btnNormal:SetGray(false);
		currencyIcon:Show();
		cost:Show();
		btnName:Show();
		sellOut:Hide();
	else
		btnNormal:SetGray(true);
		PurchaseBtn:Disable();
		cost:Hide();
		btnName:Hide();
		sellOut:SetText(GetS(260));
		sellOut:Show();
		currencyIcon:Hide();
	end
end

-- 点击购买按钮
function HomeChestNpcTradeFramePurchaseItemPurchaseBtn_OnClick()
	local itemID = t_GoodsList[goodsIndex].ItemID;
	local price = goodsInfo.history[itemID].Price;
	local priceAdd = t_GoodsList[goodsIndex].PriceAdd;
	local buyNum = goodsInfo.history[itemID].BuyNum - 1;
	local needNum = price * (priceAdd^buyNum);

	-- 检测是否需要自动兑换迷你豆
	local state = CheckMiniBean(needNum);
	if state == 0 then
		HomeChestFrameMiniBean_OnClick();  										--迷你豆不足
	elseif state == 1 then
		local code = AccountManager:chest_trader_buy(itemID);						--向服务器申请购买
		if code == 0 then
			ShowGameTips(GetS(627), 3);
			goodsInfo = AccountManager:get_chest_trader_info();						--购买后刷新商品信息
			buyNum = goodsInfo.history[itemID].BuyNum - 1;
			UpdateSurplusNum(buyNum);
		else
			print("luoshun buyerror code : ", code);
		end
	else
		print("luoshun buyerror state : ", state);
	end
end

-- 刷新购买后的剩余数量
function UpdateSurplusNum(buyNum)
	local surplusNum1 = getglobal("GoodsItem"..goodsIndex.."SurplusNum");		--商品界面
	local surplusNum2 = getglobal("PurchaseItemSurplusNum");					--购买界面
	local cost1 = getglobal("GoodsItem"..goodsIndex.."Cost");
	local cost2 = getglobal("PurchaseItemPurchaseBtnCost");
	local btnName = getglobal("PurchaseItemPurchaseBtnName");	
	local sellOut1 = getglobal("GoodsItem"..goodsIndex.."SellOut");
	local sellOut2 = getglobal("PurchaseItemPurchaseBtnSellOut");
	local currencyIcon1 = getglobal("GoodsItem"..goodsIndex.."CurrencyIcon");
	local currencyIcon2 = getglobal("PurchaseItemPurchaseBtnCurrencyIcon");
	local PurchaseBtn = getglobal("PurchaseItemPurchaseBtn");
	local btnNormal = getglobal("PurchaseItemPurchaseBtnNormal");
	local btnPushedBG = getglobal("PurchaseItemPurchaseBtnPushedBG");
	local maxNum = t_GoodsList[goodsIndex].MaxNum;
	local itemID = t_GoodsList[goodsIndex].ItemID;
	local price = goodsInfo.history[itemID].Price;
	local priceAdd = t_GoodsList[goodsIndex].PriceAdd;

	local surplusNum = maxNum - buyNum;											--商品剩余数量 = 商品总数 - 已卖数量
	local totalPrice = price * (priceAdd^buyNum);										--商品当前价格 = 初始价格 - 递增的价格
	print("luoshun totalPrice : "..totalPrice..", price : "..price..", priceAdd : "..priceAdd..", buyNum : "..buyNum);
	totalPrice = math.ceil(totalPrice)

	-- 统计家园游商道具购买记录  购买的道具ItemID  消耗的迷你豆
	statisticsGameEvent(7101, "%d", itemID, "%d", (totalPrice - priceAdd))
	-- print("luoshun HomeTraderPropBuyEvent : GetMyUin() : "..GetMyUin()..", ItemID : "..t_GoodsList[goodsIndex].ItemID..", cost : "..(cost - priceAdd))

	surplusNum1:SetText(surplusNum);
	surplusNum2:SetText(surplusNum);
	cost1:SetText(totalPrice);
	cost2:SetText(totalPrice);
	if surplusNum > 0 then
		PurchaseBtn:Enable();
		btnNormal:SetGray(false);
		btnName:Show();
		sellOut2:Hide();
		-- cost1:SetText(totalPrice);
		-- cost2:SetText(totalPrice);
	else
		btnNormal:SetGray(true);
		PurchaseBtn:Disable();
		btnName:Hide();
		cost1:Hide();
		cost2:Hide();
		sellOut1:Show();
		sellOut2:Show();
		currencyIcon1:Hide();
		currencyIcon2:Hide();
	end
end

function HomeChestNpcTradeFramePurchaseItemCloseBtn_OnClick()
	HomeChestNpcTradeFramePurchaseItem_OnHide()
end

function HomeChestNpcTradeFramePurchaseItem_OnClick()
	HomeChestNpcTradeFramePurchaseItem_OnHide()
end

function HomeChestNpcTradeFramePurchaseItem_OnHide()
	if getglobal("PurchaseItem"):IsShown() then
		getglobal("PurchaseItem"):Hide()
	end
end

function HomeChestFrameGoods_OnLoad()

	for i=1, Page_Goods_Max_Num/2 do
		for j=1, 2 do
			local Goods = getglobal("GoodsItem"..(i-1)*2+j);
			Goods:SetPoint("topleft", "GoodsBoxPlane", "topleft", (j-1)*493, (i-1)*133);
		end
	end	
end

function HomeChestFrameNpcTraderInfo_OnShow()
	print('kekeke HomeChestFrameNpcTraderInfo_OnShow');
	LoadGoods()
end

local IsOpenChest = false;

function UpdateHomeChestInfo(IsAttachModel)
	getglobal("HomeChestFrameFruitInfo"):Hide()
	--角色信息
	local headIndex = AccountManager:getRoleModel();
	local skinModel = AccountManager:getRoleSkinModel();
	if skinModel > 0 then
		local skinDef = DefMgr:getRoleSkinDef(skinModel);
		if skinDef ~= nil then
			headIndex = skinDef.Head;
		end
	end
	
	--如果有自定义头像文件，先切换头像文件
	local head_path_ = getkv( "head_pic_cache" );
	if  head_path_ and #head_path_>0 and gFunc_isStdioFileExist( head_path_ ) then
		getglobal("HomeChestFrameRoleInfoHeadBtnIcon"):SetTexture( head_path_ );
	else
		getglobal("HomeChestFrameRoleInfoHeadBtnIcon"):SetTexture("ui/roleicons/"..headIndex..".png");
	end	
	
	--getglobal("HomeChestFrameRoleInfoHeadBtnIcon"):SetTexture("ui/roleicons/"..headIndex..".png");	
	getglobal("HomeChestFrameRoleInfoName"):SetText(AccountManager:getNickName());
	getglobal("HomeChestFrameRoleInfoUin"):SetText(GetS(359)..GetMyUin());

	local uiVipIcon1 = getglobal("HomeChestFrameRoleInfoVipIcon1");
	local uiVipIcon2 = getglobal("HomeChestFrameRoleInfoVipIcon2");
	local vipDispInfo = UpdateAccountVipIcons(uiVipIcon1, uiVipIcon2);

	getglobal("HomeChestFrameRoleInfoName"):SetPoint("topleft", "HomeChestFrameRoleInfo", "topleft", 80+vipDispInfo.nextUiOffsetX, 16);

	--迷你豆
	local beanNum = AccountManager:getAccountData():getMiniBean();
	getglobal("HomeChestFrameMiniBeanFont"):SetText(beanNum);

	--迷你币
	local num = AccountManager:getAccountData():getMiniCoin();
	getglobal("HomeChestFrameMiniCoinFont"):SetText(num);

	local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();

	if chestTreeInfo == nil then return end
	
	--经验值
	SetPlantLevelProcess();


	local baoxiangInfo = AccountManager:get_chest_baoxianginfo();
	if baoxiangInfo ~= nil then
		local levelchestDef = baoxiangInfo.def;
		if chestTreeInfo.level == levelchestDef.OpenLevel or chestTreeInfo.level > levelchestDef.OpenLevel	then
			IsShowLevelLove = true;
		end
	end
	--植物的状态信息
	local water = chestTreeInfo.water;
	local text = "";
	local icon = getglobal("HomeChestFramePlantInfoContentStateIcon");
	if water > Lack_Water_Max then
		icon:SetTexUV("jyzw_icon_shizhong02.png");
		text = GetS(200);
	elseif water > Dry_Water_Max then
		icon:SetTexUV("jyzw_icon_shizhong01.png");
		text = GetS(201);
	else
		icon:SetTexUV("jyzw_icon_shizhong03.png");
		text = GetS(202);
	end

	getglobal("HomeChestFramePlantInfoContentStateRich"):SetText(text, 255, 255, 255);

	text = "";
	local num = HomeChestMgr:getVisitInfosNum();
	local showVisitNum = 0;
	for i=1, num do
		local visitInfo = HomeChestMgr:getVisitInfo(i-1);
		if visitInfo.action == 2 or visitInfo.action == 5 then --浇水或除虫
			text = text.."#L#cffff00"..visitInfo.nickName.."#n\n";
			showVisitNum = showVisitNum + 1;
		end

		if showVisitNum > 4 then
			break;
		end
	end
	getglobal("HomeChestFramePlantInfoContentWateringRich"):SetText(text, 255, 255, 0);
	
	--是否升级了
	local plantDef = DefMgr:getPlantDef(chestTreeInfo.level);
	--Log("kekeke---------------------"..chestTreeInfo.level.."----"..chestTreeInfo.addLevel.."-----"..CurPlaneLv);
	
	local addLevel = (chestTreeInfo.level-CurPlaneLv) > chestTreeInfo.addLevel and (chestTreeInfo.level-CurPlaneLv) or chestTreeInfo.addLevel;
	if CurPlaneLv == 0 then
		addLevel = chestTreeInfo.addLevel;
	end
	if addLevel > 0 then
		IsChestTreeLevelUp = true;
		UpdatePlantLvUpReward();
		ClientMgr:statisticsGameEvent("ChestPlantLvUpEvent", "升级等级", chestTreeInfo.level);

		local plantForeDef = DefMgr:getPlantDef(chestTreeInfo.level-addLevel);
		
		if plantForeDef ~= nil and plantDef~= nil and plantForeDef.ModelID ~=  plantDef.ModelID then
			IsChestTreeModelLevelUp = true;
			UpdatePlant2ModelLevelUp();
		end
	else
		CurPlaneLv = chestTreeInfo.level;
		if plantDef ~= nil then
			CurModelID = plantDef.ModelID;
		end
		if chestTreeInfo.isLevelUp == 2 then	--第一次进入家园送200迷你豆
			AccountManager:getAccountData():notifyServerOpChestTreeGift(1);
		end
	end

	--模型
	if IsAttachModel and not IsChestTreeModelLevelUp then
		local modelid =  GetPlantModelID(chestTreeInfo.level);
		local plantBody = UIActorBodyManager:getPlantBody( GetPlantModelID(chestTreeInfo.level), false);
		local view = getglobal("HomeChestFramePlantView");
		view:bindActorToAnchor(4, 1);
		plantBody:attachUIModelView(view, 1);
		IsDelayTime = true;
		LevelLoveDelayTime = 0.5;
		--plantBody:setScale(1.0);	--	view:setActorScale(1.0, 1.0, 1.0, 1);
		--LLTODO:根据等级设置大小,每级增加0.2倍
		local bodySize = 1;
		if false then
			--暂时屏蔽变大功能
			if chestTreeInfo.level < 5 then
				bodySize = 0.8 + (chestTreeInfo.level % 5) * 0.1;
			else
				bodySize = 1.0 + (chestTreeInfo.level % 5) * 0.1;
			end
			--Log("(LLTODO:) bodySize = "..bodySize);
		else
			bodySize = 1;
		end
		plantBody:setScale(bodySize);

		view:playActorAnim(100200,1);

		-- 游商刷新判断
		goodsInfo = AccountManager:get_chest_trader_info();
		local showTimeOut = AccountManager:get_chest_traderdef().ShowTimeOut;
		traderShowTime = showTimeOut + goodsInfo.ShowTime - AccountManager:getSvrTime(); 	-- 手动刷新时间
		local list = goodsInfo and goodsInfo.list or {}
		if #list ~= 0  and traderShowTime > 0 then
			local npcView = getglobal("HomeChestFrameNpcView");
			local npcBody = UIActorBodyManager:getMonsterBody( 3010 , false);
		

			npcBody:attachUIModelView(npcView, 1);

			npcView:setRotateAngle(30, 1);
			npcView:playEffect(1038, 1);
		end
	end
	--水滴
	local waterNum = 0;
	if water < 20 then 
		waterNum = 3;
	elseif water < 40 then
		waterNum = 2;
	elseif water < 60 then
		waterNum = 1;
	end
	for i=1, 4 do
		local interactive = getglobal("HomeChestFrameInteractive"..i);
		local water = getglobal("HomeChestFrameInteractive"..i.."Water");
		local worms = getglobal("HomeChestFrameInteractive"..i.."Worms");

		if i<= waterNum then
			interactive:Show();
			water:Show();
			worms:Hide();
		else
			interactive:Hide();
		end
	end

	local chestInfosNum = HomeChestMgr:getChestInfosNum();
	if chestInfosNum > 0 then
		UpdateFruitPosition(chestInfosNum);
	end

	--果实信息
	UpdateAllFruit(chestInfosNum);
end

function SetPlantLevelProcess()
	local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();

	if chestTreeInfo == nil then return end
	
	--经验值
	if chestTreeInfo.level + 1 > 25 then
		getglobal("HomeChestFrameLevelProcess"):Hide();
		getglobal("HomeChestFrameLevelFont"):SetText(GetS(934)..chestTreeInfo.level);
	else
		local plantDef = DefMgr:getPlantDef(chestTreeInfo.level);
		local plantNextDef = DefMgr:getPlantDef(chestTreeInfo.level + 1);
		if plantDef ~= nil and plantNextDef ~= nil then
			--植物等级经验		
			local Process = (chestTreeInfo.exp-plantDef.Exp)/(plantNextDef.Exp-plantDef.Exp);
			getglobal("HomeChestFrameLevelProcess"):Show();
			if Process > 1 then
				Process = 1;
			end
			getglobal("HomeChestFrameLevelProcess"):SetValue(Process);
		--	getglobal("HomeChestFrameLevelProcess"):SetSize(248*Process, 55);
			getglobal("HomeChestFrameLevelFont"):SetText(GetS(934)..chestTreeInfo.level);

			getglobal("HomeChestFrameLevel"):SetClientUserData(0, Process*100);
			if CurPlantExp == -1 then
				CurPlantExp = chestTreeInfo.exp;
			else
				if CurPlantExp ~= chestTreeInfo.exp then
					CurPlantExp = chestTreeInfo.exp;
					IsChestTreeExpChange = true;
					LevelUpUvA1Time = 1.2;
					WaitSetExpTime = 0;
				end
			end
			if not IsChestTreeExpChange then
				SetPlantExpPercent();
			end	
		end
	end
end

function SetPlantExpPercent()
	local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();
	if chestTreeInfo == nil then return end
	
	local plantDef = DefMgr:getPlantDef(chestTreeInfo.level);
	local plantNextDef = DefMgr:getPlantDef(chestTreeInfo.level + 1);
	if plantDef ~= nil and plantNextDef ~= nil then
		--植物等级经验		
		local Process = (chestTreeInfo.exp-plantDef.Exp)/(plantNextDef.Exp-plantDef.Exp);
		if Process > 1 then Process = 1 end
		local text = string.format("%0.2f", Process*100) .. "%";
		if Process >= 0 then
			getglobal("HomeChestFrameLevelExp"):SetText(text);
		else
			getglobal("HomeChestFrameLevelExp"):SetText("");
		end
	end
end

function GetPlantModelID(plantLv)
	local plantDef = DefMgr:getPlantDef(plantLv);
	if plantDef ~= nil then
		return plantDef.ModelID;
	end
	return 150001;
end

function GetWateringUin(nickName)
	local num = HomeChestMgr:getVisitInfosNum();
	local showVisitNum = 0;
	for i=1, num do
		local visitInfo = HomeChestMgr:getVisitInfo(i-1);
		if visitInfo.action == 2 or visitInfo.action == 5 then --浇水或除虫
			if nickName == visitInfo.nickName then
				return visitInfo.uin;
			end
			showVisitNum = showVisitNum + 1;
		end

		if showVisitNum > 4 then
			break;
		end
	end
	
	return 0;
end	

function WateringRich_OnClick()
	if arg1 ~= "LeftButton" then
		local uin = GetWateringUin(arg1);

		if AccountManager:isFreeze() then
			ShowGameTips(GetS(762), 3);
			return;
		end

		if BuddyManager:requestBuddyWatch(uin) then
			SearchWatchUin = uin;
		end
	end
end

function UpdateAllFruit(num)
	for i=1, 5 do
		local fruit = getglobal("HomeChestFrameFruit"..i);
		if i <= num then
			fruit:Show();
			UpdateOneFruit(i)
		else
			fruit:Hide();
		end
	end
end


function UpdateOneFruit(index)
	local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();
	if chestTreeInfo == nil then return end
	local chestInfosNum = HomeChestMgr:getChestInfosNum();
	if index > chestInfosNum then return end
	local chestInfo = HomeChestMgr:getChestInfo(index-1);

	local fruit = getglobal("HomeChestFrameFruit"..index);
	local bkg = getglobal(fruit:GetName().."Bkg");
	local ripeUvA = getglobal(fruit:GetName().."RipeUvA");
	local icon = getglobal(fruit:GetName().."Icon");
	local price = getglobal(fruit:GetName().."Price");
	local beanIcon = getglobal(fruit:GetName().."BeanIcon");
	local descBkg = getglobal(fruit:GetName().."DescBkg");
	local open = getglobal(fruit:GetName().."Open");
	local ripening = getglobal(fruit:GetName().."Ripening");		--立即成熟
	local openGrowUp = getglobal(fruit:GetName().."OpenGrowUp");		--开启成长
	local time = getglobal(fruit:GetName().."Time");			--倒计时时间
	local timeIcon = getglobal(fruit:GetName().."TimeIcon");		--倒计时图标
	local adIcon = getglobal(fruit:GetName() .. "ADIcon"); --广告位图标
	local adTipsBkg = getglobal(fruit:GetName() .. "ADTipsBkg"); --广告位提示气泡
	local adTipsDesc = getglobal(fruit:GetName() .. "ADTipsDesc"); --广告位提示文字

	local type = chestInfo.type;
	local fruitDef = DefMgr:getFruitDef(type);
	if fruitDef == nil then return end

	ripeUvA:Hide();
	--果实ICON
	icon:SetTexture("items/"..fruitDef.Icon..".png");

	descBkg:Hide();
	if type == 1 then		--金果实
		bkg:ChangeTextureTemplate("FruitBkgTemplate5");
		openGrowUp:Hide();
		time:Hide();
		price:Show();
		beanIcon:Show();
		ripening:Hide();
		open:Hide();
		adIcon:Hide();
		adTipsBkg:Hide();
		adTipsDesc:Hide();
		if not ripeUvA:IsShown() then
			ripeUvA:Show();
			ripeUvA:SetSize(250, 300);
			ripeUvA:SetUVAnimation(120, true);
		end
		price:SetText(fruitDef.OpCost);

		--LLTODO:新号, 赠送一次成熟的金果实
		if nil ~= AccountManager.check_chest_bonus and  AccountManager:check_chest_bonus() then
			price:Hide();
			beanIcon:Hide();
			descBkg:Show();
			open:Show();
			open:SetText(GetS(198));
		end
	else
		--背景
		local water = chestTreeInfo.water;
		if water > Lack_Water_Max then
			bkg:ChangeTextureTemplate("FruitBkgTemplate2");
		elseif water > Dry_Water_Max then
			bkg:ChangeTextureTemplate("FruitBkgTemplate3");
		else
			bkg:ChangeTextureTemplate("FruitBkgTemplate4");
		end

		local state = chestInfo.state;
		if state == 2 then							--倒计时，果实可开
			openGrowUp:Hide();
			time:Hide();
			price:Hide();
			beanIcon:Hide();
			ripening:Hide();
			descBkg:Show();
			open:Show();
			open:SetText(GetS(198));
			adIcon:Hide();
			adTipsBkg:Hide();
			adTipsDesc:Hide();

			if not ripeUvA:IsShown() then
				ripeUvA:Show();
				ripeUvA:SetSize(180, 200);
				ripeUvA:SetUVAnimation(120, true);
				ClientMgr:playSound2D("sounds/ui/plant/plant_fruit_ripe.ogg", 1);
			end
			SetMatureFruit(fruit:GetName(),true,chestInfo);
		elseif state == 1 then							--倒计时中
			openGrowUp:Hide();
			open:Hide()
			time:Show();
			price:Show();
			beanIcon:Show()
			ripening:Show();
		
			if water > Lack_Water_Max then
				timeIcon:SetTexUV("jyzw_icon_shizhong02.png");
			elseif water > Dry_Water_Max then
				timeIcon:SetTexUV("jyzw_icon_shizhong01.png");
			else
				timeIcon:SetTexUV("jyzw_icon_shizhong03.png");
			end
			
			local cost = getUnlockCost(chestInfo, fruitDef);
			price:SetText(cost);
			--广告位
			if t_ad_data.canShow(5) then
				adIcon:Show();
				adTipsBkg:Show();
				adTipsDesc:Show();
			else
				adIcon:Hide();
				adTipsBkg:Hide();
				adTipsDesc:Hide();
			end
			SetMatureFruit(fruit:GetName(),false,chestInfo);
		else									--待开启
			time:Hide();
			ripening:Hide();
			openGrowUp:Show();
			bkg:ChangeTextureTemplate("FruitBkgTemplate1");
			adIcon:Hide();
			adTipsBkg:Hide();
			adTipsDesc:Hide();
			if true then --if HomeChestMgr:isFreeOpenGrowUp() then		--免费开启成长
				price:Hide();
				beanIcon:Hide();
				descBkg:Show();
				open:Show();
				open:SetText(GetS(362));
			else
				open:Hide();
				price:Show();
				beanIcon:Show();
				price:SetText(fruitDef.OpCost);	
			end
		end
	end
end
-- 成熟果实进行设置 el
function SetMatureFruit(fruitName,isDirect,chestInfo)
	local adTips = getglobal(fruitName .. "ADTips")
	local adIcon = getglobal(fruitName .. "ADIcon")
	if isDirect then
		if adTips:IsShown() then 
			adTips:Hide()
		end
		if adIcon:IsShown() then
			adIcon:Hide()
		end
	else
		adTips:Hide()
		adIcon:Hide()
		-- 未成熟 在倒计时中
		if GetFruitRealState(chestInfo) == 1 then
			if t_ad_data.canShow(5) then
				if not adTips:IsShown() then 
					adTips:Show()
				end
				if not adIcon:IsShown() then
					adIcon:Show()
				end
			end
		end
	end
end

local t_FruitPositon = {0, -100, -194, -285, -375}

function UpdateFruitPosition(num)
	local fruit = getglobal("HomeChestFrameFruit1");
	fruit:SetPoint("top", "HomeChestFrameFruit", "top", t_FruitPositon[num], 0);
end

--植物模型升级的表现
function UpdatePlant2ModelLevelUp()
	if getglobal("HomeChestFrameFruitInfo"):IsShown() then return end;
	if getglobal("OpenFruitFrame"):IsShown() then return end;
	if getglobal("PokedexFrame"):IsShown() then return end;
	if IsChestTreeLevelUp then return end;

	if IsInFriendChest then return end;

	IsChestTreeModelLevelUp = false;
	ModelLevelUpEffectTime = 0;

	local plantView = getglobal("HomeChestFramePlantView")		
	plantView:playActorAnim(100204, 1);
	plantView:playEffect("plant_levelup_1", 1);
	ClientMgr:playSound2D("sounds/ui/plant/plant_levelup_1.ogg", 1);
end

--植物升级获得奖励
function UpdatePlantLvUpReward()
	if getglobal("HomeChestFrameFruitInfo"):IsShown() then return end;
	if getglobal("OpenFruitFrame"):IsShown() then return end;
--	if getglobal("PokedexFrame"):IsShown() then return end;
	if getglobal("GameRewardFrame"):IsShown() then return end;
	
	local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();
	
	local lv;
	if chestTreeInfo ~= nil then
		lv = chestTreeInfo.level;
	else
		IsChestTreeLevelUp = false;
	end

	local addLevel = (lv-CurPlaneLv) > chestTreeInfo.addLevel and (lv-CurPlaneLv) or chestTreeInfo.addLevel;
	CurPlaneLv = lv;
	local beginLv = lv-addLevel+1;
	local t_GetItems = {};
	for i=beginLv, lv do
		local plantDef = DefMgr:getPlantDef(i);
		if plantDef ~= nil and plantDef.RewardID[0] ~= 0 then
			for j=1, 5 do
				if plantDef.RewardID[j-1] > 0 then 
					local itemId 	= plantDef.RewardID[j-1]
					local itemNum 	= plantDef.RewardNum[j-1]; 
					local rewardTitle = string.gsub(GetS(882), "@level", i)
					table.insert(t_GetItems, {id=itemId, num=itemNum, title=rewardTitle});
				end
			end
		end
	end

	if #(t_GetItems) > 0 then
		local title = string.gsub(GetS(882), "@level", lv);
		SetGameRewardFrameInfo(title, t_GetItems, "");
		AccountManager:getAccountData():notifyServerOpChestTreeGift(1);
	else
		IsChestTreeLevelUp = false;
	end

	HomeChestMgr:afterGotChestTreeLevelUpBonus();
end

function PlantInfoSwitchBtn_OnClick()
	local content = getglobal("HomeChestFramePlantInfoContent");
	if content:IsShown() then
		content:Hide();
	else
		content:Show();
	end
end

--点击水滴、除虫
function ChestInteractiveBtnTemplate_OnClick()
    local this = this
	ClientMgr:playSound2D("sounds/ui/plant/plant_water_click.ogg", 1);

	if not IsInFriendChest then
		if HomeChestMgr:requestActionReq(AccountManager:getUin(), 1) then
			ShowGameTips(GetS(398), 3);
			ClientMgr:playSound2D("sounds/ui/plant/plant_water_get.ogg", 1);
			local plantView = getglobal("HomeChestFramePlantView")		
			plantView:playActorAnim(100203, 1);		
		end
	else
		local action = 2;
		if getglobal(this:GetName().."Worms"):IsShown() then
			action = 5;
		end

		if HomeChestMgr:requestActionReq(ShowChestFriendUin, action) then
			this:Hide();
			if action == 2 then
				ShowGameTips(GetS(393), 3);
				if friendservice.enabled then
					local homeinfo = GetMyFriendHomeInfo(ShowChestFriendUin);
					if homeinfo then
						homeinfo.water = homeinfo.water - 1;
					end
				else
					AccountManager:addWater(ShowChestFriendUin, -1);
				end
				AccountManager:getAccountData():notifyServerOpChestTreeGift(1);

				WWW_ma_water();  --完成浇水任务

				--LLTODO:水滴-1
				--FriendsWaterAndWormsInfo[ShowChestFriendUin].water = FriendsWaterAndWormsInfo[ShowChestFriendUin].water - 1;
				FriendsWaterAndWormsSum.water = FriendsWaterAndWormsSum.water - 1;
				HomeChestSaveWaterAndWormsNum2File(FriendsWaterAndWormsSum);
			else
				ShowGameTips(GetS(394), 3);
				if friendservice.enabled then
					local homeinfo = GetMyFriendHomeInfo(ShowChestFriendUin);
					if homeinfo then
						homeinfo.worms = homeinfo.worms - 1;
					end
				else
					AccountManager:addWorms(ShowChestFriendUin, -1);
				end
				AccountManager:getAccountData():notifyServerOpChestTreeGift(1);

				--LLTODO:虫子-1
				--FriendsWaterAndWormsInfo[ShowChestFriendUin].worms = FriendsWaterAndWormsInfo[ShowChestFriendUin].worms - 1;
				FriendsWaterAndWormsSum.worms = FriendsWaterAndWormsSum.worms - 1;
				HomeChestSaveWaterAndWormsNum2File(FriendsWaterAndWormsSum);
			end

			--LLTODO:获取迷你豆动画
			local plantView = getglobal("HomeChestFramePlantView")
			--plantView:playActorAnim(100207, 1);	--(暂时去掉特效动画)
			ModelGetBeanEffectTime = 0;
		end
	end

	--[[
	if result == -1 then
		--ShowGameTips(DefMgr:getStringDef(282), 3);
	elseif result == 2 then
		--ShowGameTips(DefMgr:getStringDef(409), 3);
	elseif result ~= 0 then
		--ShowGameTips(DefMgr:getStringDef(386).."("..result..")", 3);	
	end]]
end

--点击果实
local CurSelectFruitIndex = 0;
function FruitBtnTemplate_OnClick()
	local index = this:GetClientID();
	local chestInfo = HomeChestMgr:getChestInfo(index-1);
	--print(chestInfo.type, GetFruitRealState(chestInfo), index);
	if chestInfo.type == 1 or GetFruitRealState(chestInfo) == 1 then	--金果实or成长中
		UpdateFruitInfo(index);
		--LLTODO:如果是新用户，收获免费赠送的金果实
		if chestInfo.type == 1 then
			local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();
			--Log("(LLTODO:)等级:"..chestTreeInfo.level);
			--Log("(LLTODO:)经验:"..chestTreeInfo.exp);
			if nil ~= AccountManager.check_chest_bonus and AccountManager:check_chest_bonus() then
				--LLTEST:第一个参数待定
				--HomeChestMgr:requestChestReq(3, CurSelectFruitIndex-1);
				local code = AccountManager:chest_bonus();
				if code == ErrorCode.OK then
					UpdateHomeChestInfo(true);
					if AccountManager:check_chest_bonus() then
						--MessageBox(17, "可领取");
						Log("(LLTODO:)可领取");
					else
						Log("(LLTODO:)不可领取");
					end
				end
				return;
			end
		end

		if not getglobal("HomeChestFrameFruitInfo"):IsShown() then
			getglobal("HomeChestFrameFruitInfo"):Show()
		end
	else
		CurSelectFruitIndex = index;
		if GetFruitRealState(chestInfo) == 0 then		--待开启
			HomeChestFrameFruitInfoOpenGrowUpBtn_OnClick();
		elseif GetFruitRealState(chestInfo) == 2 then	--成熟
			HomeChestFrameFruitInfoOpenFruitBtn_OnClick();
		end
	end
end
-------------------------------------------------HomeChestFrameLevelChestInfo-------------------------------------
--等级宝箱
function HomeChestFrameLevelLove_OnClick()
	local CurHomeChestInfo = AccountManager:get_chest_baoxianginfo();
	local CurHomeChestDef = CurHomeChestInfo.def;
	Log("InvolvedID:" .. CurHomeChestDef.InvolvedID .. " Type:" .. CurHomeChestDef.Type .. " OpenLevel:" .. CurHomeChestDef.OpenLevel .. " ID:" .. CurHomeChestDef.ID .. " IconName" .. CurHomeChestDef.IconName .. " Tick:" .. CurHomeChestInfo.tick .. " Status:" .. CurHomeChestInfo.status);

	if CurHomeChestInfo.tick < CurHomeChestDef.Time then
		getglobal("HomeChestFrameLevelChestInfo"):Show();
	else
		AccountManager:chest_lingqu_baoxiang();
		getglobal("HomeChestFrameLevelChestInfo"):Hide();
		IsSetLoveRightPosition = false;
		IsLoveLevelProgressChange = false;
		local loveUvA = getglobal("HomeChestFrameLoveProgressBarUvA");
		if loveUvA:IsShown()	then
			loveUvA:Hide();
		end
		getglobal("HomeChestFrameLove"):Hide();
		if CurHomeChestDef.Type == 1	then	--解锁型道具
			local t_Items = {};
 			table.insert(t_Items, {id=CurHomeChestDef.InvolvedID, num=1});
 			SetGameRewardPropsType(CurHomeChestDef.Type);
			SetGameRewardFrameInfo(GetS(4892), t_Items, "");
			UpdatePokedexFrame(CurHomeChestDef.InvolvedID);
		elseif CurHomeChestDef.Type ==2 	then	--角色
			SetUnlockRoleShowFremInfo2(CurHomeChestDef.InvolvedID,CurHomeChestDef.Level);
			local roleDef = DefMgr:getRoleDef(CurHomeChestDef.InvolvedID,CurHomeChestDef.Level);
			SetCurrentHomeChestRewardID(roleDef.Model);
		elseif CurHomeChestDef.Type == 3	then	--皮肤
			SetRoleSkinShow2UseItem(3,CurHomeChestDef.InvolvedID);
			local skinDef = DefMgr:getRoleSkinDef(CurHomeChestDef.InvolvedID);
			SetCurrentHomeChestRewardID(skinDef.ID);
		elseif CurHomeChestDef.Type == 4    then    --坐骑
			local storeHorseDef = DefMgr:getStoreHorseByID(CurHomeChestDef.InvolvedID+CurHomeChestDef.Level); 
			SetBuyRideShowFrame(storeHorseDef,1);
			SetCurrentHomeChestRewardID(CurHomeChestDef.InvolvedID);
		else                                         --普通道具
			local t_Items = {};
 			table.insert(t_Items, {id=CurHomeChestDef.InvolvedID, num=1});
 			SetGameRewardPropsType(CurHomeChestDef.Type);
			SetGameRewardFrameInfo(GetS(4892), t_Items, "");
		end
		statisticsGameEvent(7001,"%s","MiniID:","%d",AccountManager:getUin(),"%s","RewardType:","%d",CurHomeChestDef.Type,"%s","InvolvedID:","%d",CurHomeChestDef.InvolvedID);
	end
end
function SetLevelLovePosition()
	IsSetLoveRightPosition = true;
	local plantView = getglobal("HomeChestFramePlantView");
	local ScreenX = 0;
	local ScreenY = 0;
	local anchorID = 555;--两个挂点554,555
	local plantBody = plantView:getActorbody(1);
	if plantBody then
		ScreenX, ScreenY =plantView:getPointToScreen(ScreenX,ScreenY,plantBody,anchorID, 1);
		local scale = UIFrameMgr:GetScreenScale();
		ScreenX = math.ceil(ScreenX/scale);
		ScreenY = math.ceil(ScreenY/scale);

		Log("ScreenX:"..ScreenX.." ScreenY:"..ScreenY);
		local levelloveFrame = getglobal("HomeChestFrameLove");
		levelloveFrame:SetPoint("center","HomeChestFrame","topleft",ScreenX,ScreenY);
	end
end


function HomeChestFrameLevelChestInfoCloseBtn_OnClick()
	--local rewardView = getglobal("HomeChestFrameLevelChestInfoRewardView");
	--rewardView:deleteBackgroundEffect("particles/shop_unlock.ent");
	getglobal("HomeChestFrameLevelChestInfo"):Hide();
end

function RewardModelDisplay(type,id,level)
	local rewardView = getglobal("HomeChestFrameLevelChestInfoRewardView");
	if type == 2	then		--Role
		local roleDef = DefMgr:getRoleDef(id, level);
		local player = UIActorBodyManager:getRoleBody(id-1,false);
		if roleDef ~= nil then
			player:attachUIModelView(rewardView);
			rewardView:playActorAnim(100100,0);
		end
		rewardView:stopEffect(1038, 0);
		rewardView:addBackgroundEffect("particles/shop_unlock.ent", 0, 80, 150);
		rewardView:playActorAnim(100108, 0);
		RoleViewScale = 0.8;
		--getglobal("UnlockRoleShowFrameEffect"):SetSize(600*RoleViewScale, 360*RoleViewScale);
		player:setScale(RoleViewScale);
	elseif type == 3	then              --skin
		rewardView:playActorAnim(100108,0);
		rewardView:stopEffect(1038, 0);
		rewardView:addBackgroundEffect("particles/shop_unlock.ent", 0, 80, 150);
		SkinViewScale = 0.8;
		--getglobal("BuyRoleSkinShowFrameEffect"):SetSize(600*SkinViewScale, 360*SkinViewScale);
		local player = UIActorBodyManager:getSkinBody(id,false);
		player:attachUIModelView(rewardView);
		player:setScale(SkinViewScale);
	else                                   --Ride
		local horse = UIActorBodyManager:getHorseBody(id+level,false);
		horse:detachUIModelView(getglobal("StoreFrameRoleView"));
		local monsterDef = DefMgr:getMonsterDef(id+level);
		rewardView:playActorAnim(100108,0);
		rewardView:stopEffect(1038, 0);
		rewardView:addBackgroundEffect("particles/shop_unlock.ent", 0, 80, 150);
		RideViewScale = 0.6;
		--getglobal("BuyRideShowFrameEffect"):SetSize(600*RideViewScale, 360*RideViewScale);
		local horse = UIActorBodyManager:getHorseBody(id+level,false);
		horse:attachUIModelView(rewardView, 0, false);
		horse:setScale(RideViewScale);
		rewardView:setRotateAngle(40);
	end
end

function HomeChestFrameLevelChestInfo_OnShow()
	if getglobal("HomeChestFrameLevelChestInfo"):IsShown()	then
		local CurHomeChestInfo = AccountManager:get_chest_baoxianginfo();
		local CurHomeChestDef = CurHomeChestInfo.def;
		Log("InvolvedID:" .. CurHomeChestDef.InvolvedID .. " Type:" .. CurHomeChestDef.Type .. 
			" OpenLevel:" .. CurHomeChestDef.OpenLevel .. " Time:" .. CurHomeChestDef.Time .. 
			" IconName" .. CurHomeChestDef.IconName .. " Tick:" .. CurHomeChestInfo.tick .. 
			" Status:" .. CurHomeChestInfo.status);
		Log(" Name:" .. CurHomeChestDef.Name ..	" Desc:" .. CurHomeChestDef.Desc);

		local icon = getglobal("HomeChestFrameLevelChestInfoIcon");
		local iconName="ui/";
		if CurHomeChestDef.Type == 1	then
			SetItemIcon(icon,CurHomeChestDef.InvolvedID);
		elseif CurHomeChestDef.Type == 2	then			--role
			iconName = iconName .. "roleicons/" .. CurHomeChestDef.IconName .. ".png";
			icon:SetTexture(iconName,true);
			RewardModelDisplay(2,CurHomeChestDef.InvolvedID,CurHomeChestDef.Level)
		elseif CurHomeChestDef.Type == 3	then		--skin
			iconName = iconName .. "roleicons/" .. CurHomeChestDef.IconName .. ".png";
			icon:SetTexture(iconName,true);
			RewardModelDisplay(3,CurHomeChestDef.InvolvedID,CurHomeChestDef.Level)
		elseif CurHomeChestDef.Type == 4     then            --ride
			iconName = iconName .. "rideicons/" .. CurHomeChestDef.IconName .. ".png";
			icon:SetTexture(iconName,true);
			RewardModelDisplay(4,CurHomeChestDef.InvolvedID,CurHomeChestDef.Level);
		else
			SetItemIcon(icon,CurHomeChestDef.InvolvedID);
		end

		local title = getglobal("HomeChestFrameLevelChestInfoName");
		local desc = getglobal("HomeChestFrameLevelChestInfoDesc");
		title:SetText(GetS(CurHomeChestDef.NameStringID));
		desc:SetText(GetS(CurHomeChestDef.DescStringID));

		title:SetTextColor(247,227,166);
		desc:SetTextColor(199,154,104);

		local text = getglobal("HomeChestFrameLevelChestInfoGet");
		text:SetTextColor(247,227,166);

		local c=":" .. "#c52c8ff" .. CurHomeChestInfo.tick .."#n" .. "/" .. "#cf7e3a6" .. CurHomeChestDef.Time .."#n";
		text:SetText(GetS(6009) .. c);
	end
end


--------------------------------------------------HomeChestFrameFruitInfo-----------------------------------------
function HomeChestFrameFruitInfoCloseBtn_OnClick()
	getglobal("HomeChestFrameFruitInfo"):Hide();
	CurSelectFruitIndex = 0;
end

function HomeChestFrameFruitInfoTips_OnMouseEnter()
	Log("HomeChestFrameFruitInfoTipsBtn_OnMouseEnter");
	if ClientMgr:isPC() then
		SetHomeChestFrameFruitInfoTipsFrame();
	end
end

function HomeChestFrameFruitInfoTips_OnMouseLeave()
	Log("HomeChestFrameFruitInfoTipsBtn_OnMouseLeave");
	if ClientMgr:isPC() then
		getglobal("HomeChestFrameFruitInfoTipsFrame"):Hide();
	end
end

function HomeChestFrameFruitInfoTips_OnMouseDown()
	Log("HomeChestFrameFruitInfoTipsBtn_OnMouseDown");
	FruitInfoTipsBtnLongPressing = false;
end

function HomeChestFrameFruitInfoTips_OnMouseUp()
	FruitInfoTipsBtnLongPressing = true;
	getglobal("HomeChestFrameFruitInfoTipsFrame"):Hide();
end

function HomeChestFrameFruitInfoTips_MouseDownUpdate()
	Log("HomeChestFrameFruitInfoTipsBtn_MouseDownUpdate");
	if arg1 > 0.6 and (not FruitInfoTipsBtnLongPressing) then
		FruitInfoTipsBtnLongPressing = true;
		SetHomeChestFrameFruitInfoTipsFrame();
	end
end

function SetHomeChestFrameFruitInfoTipsFrame()
	local chestInfosNum = HomeChestMgr:getChestInfosNum();
	if CurSelectFruitIndex > 0 and CurSelectFruitIndex <= chestInfosNum then
		local chestInfo = HomeChestMgr:getChestInfo(CurSelectFruitIndex-1);
		
		if chestInfo then
			local text = "";
			if chestInfo.type == 1 or chestInfo.type == 4 then	--金果实
				text = GetS(1220);
			elseif chestInfo.type == 2 then						--小果实
				text = GetS(1218);
			elseif chestInfo.type == 3 then						--大果实
				text = GetS(1219);
			end

			getglobal("HomeChestFrameFruitInfoTipsFrameText"):SetText(text, 247, 227, 166);
			local height = getglobal("HomeChestFrameFruitInfoTipsFrameText"):GetTotalHeight() / UIFrameMgr:GetScreenScaleY();
			print("kekeke SetHomeChestFrameFruitInfoTipsFrame height", height);
			getglobal("HomeChestFrameFruitInfoTipsFrameBkg"):SetHeight(height+43);

			if not getglobal("HomeChestFrameFruitInfoTipsFrame"):IsShown() then
				getglobal("HomeChestFrameFruitInfoTipsFrame"):Show();
			end
		end
	end
end

function HomeChestFrameFruitInfoTipsFrame_OnClick()
	getglobal("HomeChestFrameFruitInfoTipsFrame"):Hide();
end

function HomeChestFrameFruitInfo_OnClick()
	getglobal("HomeChestFrameFruitInfo"):Hide();
	CurSelectFruitIndex = 0;
end

function HomeChestFrameFruitInfo_OnLoad()
	this:setUpdateTime(1.0);
	getglobal("HomeChestFrameFruitInfoTips"):SetText(GetS(1221), 254, 239, 194);
end

function HomeChestFrameFruitInfo_OnUpdate()
	local chestInfosNum = HomeChestMgr:getChestInfosNum();
	if CurSelectFruitIndex > 0 and CurSelectFruitIndex <= chestInfosNum then
		local chestInfo = HomeChestMgr:getChestInfo(CurSelectFruitIndex-1);
		local time = chestInfo.time - AccountManager:getSvrTime();
		if time > 0 then
			local timeFont = getglobal("HomeChestFrameFruitInfoUnLockTime");
			local hour = math.floor(time/3600);
			local remain = time-hour*3600;
			local minute = math.floor(remain/60);
			local seconds = remain - minute*60;
			
			if hour > 0 and hour < 10 then
				hour = "0"..hour;
			end
			if minute > 0 and minute < 10 then
				minute = "0"..minute;
			end
			if seconds > 0 and seconds < 10 then
				seconds = "0"..seconds;
			end
			local text = hour..":"..minute..":"..seconds;
			timeFont:SetText(text);
		end
	end
end

function UpdateFruitInfo(index)
	local chestInfosNum = HomeChestMgr:getChestInfosNum();
	if index > chestInfosNum then return end;

	local chestInfo = HomeChestMgr:getChestInfo(index-1);

	CurSelectFruitIndex = index;
	--箭头位置
	local fruit 		= getglobal("HomeChestFrameFruit"..index);

	local fruitCenter 	= (fruit:GetRealLeft() + fruit:GetRealRight())/2;
	local chenDi 		= getglobal("HomeChestFrameFruitInfoChenDi");
	local chenDiLeft	= chenDi:GetRealLeft();
	local chenDiRight	= chenDi:GetRealRight();
	local leftArrow		= getglobal("HomeChestFrameFruitInfoLeftArrow");
	local midArrow		= getglobal("HomeChestFrameFruitInfoMidArrow");
	local rightArrow	= getglobal("HomeChestFrameFruitInfoRightArrow");
	local scale = UIFrameMgr:GetScreenScaleY();

	if fruitCenter < chenDiLeft+38 then
		midArrow:Hide();
		rightArrow:Hide();
		leftArrow:SetPoint("topright", chenDi:GetName(), "bottomLeft", 43, -44);		
	--	leftArrow:Show();
	elseif fruitCenter > chenDiRight-38 then
		leftArrow:Hide();
		midArrow:Hide();
		rightArrow:SetPoint("topleft", chenDi:GetName(), "bottomright", -57, -52);
	--	rightArrow:Show();
	else
		leftArrow:Hide();
		rightArrow:Hide();
		midArrow:SetPoint("top", chenDi:GetName(), "bottomleft", fruitCenter-chenDiLeft, -22);		
	--	midArrow:Show();
	end

	local fruitDef = DefMgr:getFruitDef(chestInfo.type);
	if fruitDef == nil then return end;
	--名字
	getglobal("HomeChestFrameFruitInfoName"):SetText(fruitDef.Name);
	--图标
	getglobal("HomeChestFrameFruitInfoIcon"):SetTexture("items/"..fruitDef.Icon..".png");
	--获得
	getglobal("HomeChestFrameFruitInfoGet"):SetText(fruitDef.Desc, 199, 154, 104);

	--立即解锁
	local unLock 		= getglobal("HomeChestFrameFruitInfoUnLock");
	local unLockTimeTitle	= getglobal(unLock:GetName().."TimeTitle");
	local unLockTimeIcon	= getglobal(unLock:GetName().."TimeIcon");
	local unLockTime	= getglobal(unLock:GetName().."Time");
	local unLockBtn		= getglobal(unLock:GetName().."Btn");
	local unLockPrice	= getglobal(unLock:GetName().."BtnPrice");
	local unLockName	= getglobal(unLock:GetName().."BtnName");
	local unLockBtn1	= getglobal(unLock:GetName().."Btn1");
	local unLockPrice1	= getglobal(unLock:GetName().."Btn1Price");
	local unLockName1	= getglobal(unLock:GetName().."Btn1Name");
	local adBtn 		= getglobal(unLock:GetName().."ADBtn");

	--开启成长
	local openGrowUp 	= getglobal("HomeChestFrameFruitInfoOpenGrowUp");
	local growUpBeanIcon	= getglobal(openGrowUp:GetName().."BtnBeanIcon");
	local growUpPrice	= getglobal(openGrowUp:GetName().."BtnPrice");

	--打开果实
	local openFruit 	= getglobal("HomeChestFrameFruitInfoOpenFruit");

	unLockBtn1:Hide();
	adBtn:Hide();
	if chestInfo.type == 1 then	--金果实
		openGrowUp:Hide();
		openFruit:Hide();
		unLock:Show();
		unLockTimeTitle:Hide();
		unLockTimeIcon:Hide();
		unLockTime:Hide();
		unLockBtn1:Show();

		unLockBtn:SetPoint("right", "HomeChestFrameFruitInfoUnLock", "right", "-30", "-18");
		unLockPrice:SetText(fruitDef.OpCost)
		unLockName:SetText(GetS(364));
		local fruitDef1 = DefMgr:getFruitDef(5);
		if fruitDef1 ~= nil then
			unLockPrice1:SetText(fruitDef1.OpCost)
			unLockName1:SetText(GetS(365));
		end
	elseif GetFruitRealState(chestInfo) == 0 then	--待开启
		openFruit:Hide();
		unLock:Hide();
		openGrowUp:Show();
		
		if true then	--if HomeChestMgr:isFreeOpenGrowUp() then
			growUpBeanIcon:Hide();
			growUpPrice:SetText(GetS(3518));
		else
			growUpBeanIcon:Show();
			growUpPrice:SetText(fruitDef.OpCost);
		end
	elseif GetFruitRealState(chestInfo) == 1 then	--成长中
		openGrowUp:Hide();
		openFruit:Hide();
		unLock:Show();
		unLockTimeTitle:Show();
		unLockTimeIcon:Show();
		unLockTime:Show();

		unLockBtn:SetPoint("bottom", "HomeChestFrameFruitInfoUnLock", "bottom", "0", "-45");
		local chestTreeInfo = HomeChestMgr:getSelfChestTreeInfo();
		if chestTreeInfo ~= nil then
			local water = chestTreeInfo.water;

			if water > Lack_Water_Max then
				unLockTimeIcon:SetTexUV("jyzw_icon_shizhong03.png");
			elseif water > Dry_Water_Max then
				unLockTimeIcon:SetTexUV("jyzw_icon_shizhong01.png");
			else
				unLockTimeIcon:SetTexUV("jyzw_icon_shizhong02.png");
			end
		end
		local cost = getUnlockCost(chestInfo, fruitDef);
		unLockPrice:SetText(cost)
		unLockName:SetText(GetS(205));

		if t_ad_data.canShow(5) then	--广告显示
			unLockBtn:SetPoint("bottom", "HomeChestFrameFruitInfoUnLock", "bottom", -130, -45);
			adBtn:Show();
			if AccountManager.ad_show then
				AccountManager:ad_show(5);
			end
			StatisticsAD('show', 5);
			local ad_info = AccountManager.ad_position_info and AccountManager:ad_position_info(5) or nil;
			if ad_info and ad_info.extra then
				local text = GetS(4979)..SecondTransforDesc(ad_info.extra.value);
				getglobal("HomeChestFrameFruitInfoUnLockADBtnName"):SetText(text);
			end
		else
			unLockBtn:SetPoint("bottom", "HomeChestFrameFruitInfoUnLock", "bottom", 0, -45);
			adBtn:Hide();
			local chestInfosNum = HomeChestMgr:getChestInfosNum();
			if chestInfosNum > 0 then
				for i=1, chestInfosNum do
					SetMatureFruit("HomeChestFrameFruit"..i, true, nil)
				end
			end
		end
		
	elseif GetFruitRealState(chestInfo) == 2 then	--成熟
		openGrowUp:Hide();

		unLock:Hide();
		openFruit:Show();
	end
end

function GetFruitRealState(chestInfo)
	if chestInfo.state == 1 then
		local time = chestInfo.time - AccountManager:getSvrTime();
		if time > 0 then
			return 1;
		else
			return 2;
		end
	else
		return chestInfo.state;
	end
end

function UpdateFruitInfo2Ripe(index)
	if not getglobal("HomeChestFrameFruitInfo"):IsShown() then return end
	if index ~= CurSelectFruitIndex then return end

	local unLock 		= getglobal("HomeChestFrameFruitInfoUnLock");
	local openGrowUp 	= getglobal("HomeChestFrameFruitInfoOpenGrowUp");
	local openFruit 	= getglobal("HomeChestFrameFruitInfoOpenFruit");

	unLock:Hide();
	openGrowUp:Hide();
	openFruit:Show();
end

function getUnlockCost(chestInfo, fruitDef)
	if chestInfo.type == 1 then	 
		return fruitDef.OpCost;
	elseif chestInfo.state == 1 then
		local time = chestInfo.time - AccountManager:getSvrTime();
		if time > 0 then
			local ripeCost = fruitDef.RipeCost1;
			local cost = math.ceil(time/600) * ripeCost;
			return cost;
		end
	end

	return 0;
end

--解锁果实
function HomeChestFrameFruitInfoUnLockBtn_OnClick()
	local chestInfosNum = HomeChestMgr:getChestInfosNum();
	if CurSelectFruitIndex <=0 or CurSelectFruitIndex > chestInfosNum then return end;

	local chestInfo = HomeChestMgr:getChestInfo(CurSelectFruitIndex-1);
	local fruitDef = DefMgr:getFruitDef(chestInfo.type);

	if fruitDef == nil then return end;

	local chestInfo = HomeChestMgr:getChestInfo(CurSelectFruitIndex-1);
	
	local cost = getUnlockCost(chestInfo, fruitDef);

	local state = CheckMiniBean(cost);
	if state == 0 then
		if chestInfo.type == 1	then
			SetStatisticRechargeSrc(2001,"GloldFruitOnePump");
		elseif chestInfo.type == 2	then
			SetStatisticRechargeSrc(2020,"LittleFruitRipe");
		elseif	chestInfo.type == 3	then
			SetStatisticRechargeSrc(2030,"LargeFruitRipe");
		elseif	chestInfo.type == 4	then
			SetStatisticRechargeSrc(2040,"GoldFruitRipe");
		end
		getglobal("BeanConvertFrame"):Show();
		return;
	elseif state > 1 then
		return;
	end

	local opType = 2;
	if chestInfo.type == 1 then
		opType = 3;
	end

	if opType == 3 and ClientMgr:getGameData("againnottips2") == 0 then
		SetConfirmAgainOpenFruitInfo(3, false);
	elseif AccountManager.is_iteminfo_full and AccountManager:is_iteminfo_full() then
		StashIsFullTips();
		return;
	elseif HomeChestMgr:requestChestReq(opType, CurSelectFruitIndex-1) then
		--统计家园果实事件
		if chestInfo.type == 1 then		
			ClientMgr:statisticsGameEvent("ChestFruitEvent", "果实1连抽", "金果实");
		elseif chestInfo.type == 2 then
			ClientMgr:statisticsGameEvent("ChestFruitEvent", "果实立即成熟", "小果实");
		elseif chestInfo.type == 3 then
			ClientMgr:statisticsGameEvent("ChestFruitEvent", "果实立即成熟", "大果实");
		elseif chestInfo.type == 4 then
			ClientMgr:statisticsGameEvent("ChestFruitEvent", "果实立即成熟", "金果实");
		end
		FruitInfoRequestChestReqResult();
	end
end

--看广告获取奖励
function HomeChestFrameFruitInfoADBtn_OnClick()
	Log("HomeChestFrameFruitInfoADBtn_OnClick");
	local chestInfosNum = HomeChestMgr:getChestInfosNum();
	if CurSelectFruitIndex <=0 or CurSelectFruitIndex > chestInfosNum then return end;

	local callback_data = {fruitIndex = CurSelectFruitIndex-1};
	StatisticsAD('onclick', 5);
	if WatchADNetworkTips(OnReqWatchADShortenFruitTime, callback_data) then
		OnReqWatchADShortenFruitTime(callback_data);
	end
end

--解锁10次果实
function HomeChestFrameFruitInfoUnLockBtn1_OnClick()
	if AccountManager.is_iteminfo_full and AccountManager:is_iteminfo_full() then
		StashIsFullTips();
		return;
	end

	if CurSelectFruitIndex ~= 1 then
		ShowGameTips(GetS(495), 3);
	else
		local fruitDef = DefMgr:getFruitDef(5);
		if fruitDef == nil then return end;

		local state = CheckMiniBean(fruitDef.OpCost);
		if state == 0 then
			SetStatisticRechargeSrc(2010,"GoldFruit10Pump");
			getglobal("BeanConvertFrame"):Show();
			return;
		elseif state > 1 then
			return;
		end

	--	if not IsMiniBeanEnough(fruitDef.OpCost) then return end
		--统计家园果实事件
		if ClientMgr:getGameData("againnottips") == 0 then
			SetConfirmAgainOpenFruitInfo(4, false);
		elseif HomeChestMgr:requestChestReq(4, CurSelectFruitIndex-1) then
			ClientMgr:statisticsGameEvent("ChestFruitEvent", "果实10连抽", "金果实");
			FruitInfoRequestChestReqResult();
		end
	end
end

--开启果实成长
function HomeChestFrameFruitInfoOpenGrowUpBtn_OnClick()
	local chestInfosNum = HomeChestMgr:getChestInfosNum();
	print('kekeke1', CurSelectFruitIndex, chestInfosNum);
	if CurSelectFruitIndex <=0 or CurSelectFruitIndex > chestInfosNum then return end;

	local chestInfo = HomeChestMgr:getChestInfo(CurSelectFruitIndex-1);
	local fruitDef = DefMgr:getFruitDef(chestInfo.type);
	print('kekeke2', chestInfo, fruitDef);
	if fruitDef == nil then return end;

	local isFree = true; --HomeChestMgr:isFreeOpenGrowUp();
	if not isFree and not IsMiniBeanEnough(fruitDef.OpCost) then return end

	if AccountManager.is_iteminfo_full and AccountManager:is_iteminfo_full() and not isFree then
		StashIsFullTips();
		return;
	end
	if HomeChestMgr:requestChestReq(1, CurSelectFruitIndex-1) then
		FruitInfoRequestChestReqResult();
		if not isFree then
			AccountManager:getAccountData():notifyServerOpChestTreeGift(1);
		end
		--统计家园果实事件
		local name1 = "果实开启";
		if chestInfo.type == 2 then
			ClientMgr:statisticsGameEvent("ChestFruitEvent", name1, "小果实");
		elseif chestInfo.type == 3 then
			ClientMgr:statisticsGameEvent("ChestFruitEvent", name1, "大果实");
		elseif chestInfo.type == 4 then
			ClientMgr:statisticsGameEvent("ChestFruitEvent", name1, "金果实");
		end
	end
end

--打开果实
function HomeChestFrameFruitInfoOpenFruitBtn_OnClick()
	local chestInfosNum = HomeChestMgr:getChestInfosNum();
	if CurSelectFruitIndex <=0 or CurSelectFruitIndex > chestInfosNum then return end

	if AccountManager.is_iteminfo_full and AccountManager:is_iteminfo_full() then
		StashIsFullTips();
		return;
	end

	if HomeChestMgr:requestChestReq(3, CurSelectFruitIndex-1) then
		FruitInfoRequestChestReqResult(result);
	end
end


function FruitInfoRequestChestReqResult()
	if getglobal("HomeChestFrameFruitInfo"):IsShown() then
		getglobal("HomeChestFrameFruitInfo"):Hide();
	end
end
-------------------------------------------------------HomeChestFrameFriend----------------------------------------------------
local ChestAttentionMax = 120;
function HideAllChestAttentionCheck()
	for i=1, ChestAttentionMax do
		local check = getglobal("FriendChestBox"..i.."Checked");
		if check:IsShown() then
			local normal = getglobal("FriendChestBox"..i.."Normal");
			local name = getglobal("FriendChestBox"..i.."Name");
			local uin = getglobal("FriendChestBox"..i.."Uin");
			check:Hide();
			normal:Show();
			name:SetTextColor(98, 65, 48);
			uin:SetTextColor(98, 65, 48);
		end
	end
end

function FriendChestBtnTemplate_OnClick()
	
	--显示好友界面时先隐藏游商
	if getglobal("HomeChestFrameNpcView"):IsShown() then
	 	HomeChestFrameNpcViewHide();
	 end

	 --隐藏等级爱心
	 if getglobal("HomeChestFrameLove"):IsShown()	then
	 	EnterFriendChestPre_LevelLoveIsShow = true;
	 	getglobal("HomeChestFrameLove"):Hide()
	 end

	local uin = tonumber(getglobal(this:GetName().."Uin"):GetText());	
	uin = getLongUin(uin);
	
	if ShowChestFriendUin == uin then
		ShowGameTips(GetS(366), 3);
		return;
	end
	
	HideAllChestAttentionCheck();
	local checked 	= getglobal(this:GetName().."Checked");
	local normal 	= getglobal(this:GetName().."Normal");
	local name 	= getglobal(this:GetName().."Name");
	local uinFont 	= getglobal(this:GetName().."Uin");
	
	normal:Hide();
	checked:Show();

	HomeChestMgr:requestChestTreeReq(uin);
	getglobal("LoadLoopFrame"):Show();
	ShowChestFriendUin = uin;
end

--LLTODO:进入好友家园, 显示好友角色信息
function EnterFriendChestShowRoleInfo()

	--好友数量
	local num = 0;
	if friendservice.enabled then
		num = #friendservice.myfriends;
	else
		num = BuddyManager:getBuddyNum();
	end

	if num == 1 then
		return;
	end

	--找到当前所在的位置
	local nSelf = 1;
	for i = 1, num do
		if ShowChestFriendUin == friendservice.myfriends[i].uin then
			nSelf = i;
		end
	end

	--获取好友信息
	local buddyDetail = nil;
	buddyDetail = friendservice.myfriends[nSelf]

	if nil ~= buddyDetail then
		local FriendFrame = getglobal("HomeChestFrameFriendRoleInfo");
		local FriendName = getglobal("HomeChestFrameFriendRoleInfo".."Name");
		local FriendUin = getglobal("HomeChestFrameFriendRoleInfo".."Uin");
		local btnHead = getglobal("HomeChestFrameFriendRoleInfo".."HeadBtn".."Icon");
		local btnHeadFrame = getglobal("HomeChestFrameFriendRoleInfo".."HeadBtn".."IconFrame");

		local FriendLevel = getglobal("HomeChestFrameFriendLevel");
		local FriendLevelExp = getglobal("HomeChestFrameFriendLevel".."Exp");
		local FriendLevelFont = getglobal("HomeChestFrameFriendLevel".."Font");
		local FriendLevelprocess = getglobal("HomeChestFrameFriendLevel".."Process");
		local FriendLevelExptex = getglobal("FriendExptex");
		local FriendLevelExpCursorTex = getglobal("FriendExpCursorTex");
		local buddyLevel = HomeChestMgr:getBuddyChestTreeLevel();
		Log("buddyLevel : "..buddyLevel);

		FriendFrame:Show();

		if FriendFrame:IsShown() then
			FriendName:SetText(buddyDetail.name);
			FriendUin:SetText(GetS(359)..buddyDetail.uin);

			--头像
			if not friendservice.enabled then
				local headIndex = buddyDetail.model;
				local skinModel = buddyDetail.skinid;
				if skinModel > 0 then
					local skinDef = DefMgr:getRoleSkinDef(skinModel);
					if skinDef ~= nil then
						headIndex = skinDef.Head;
					end
				end

				btnHead:SetTexture("ui/roleicons/"..headIndex..".png");
			else
				UpdateFriendHead(btnHead:GetName(), btnHeadFrame:GetName(), buddyDetail);
			end

			--等级
			FriendLevel:Show();
			setBuddyPlantLevel(buddyLevel);
		end
	end
end

function setBuddyPlantLevel(buddyLevel)
	if buddyLevel +1 > 25 then
		Log("luoshun buddyLevel : ");
		Log(buddyLevel);
		getglobal("HomeChestFrameFriendLevelProcess"):Hide();
		getglobal("HomeChestFrameFriendLevelFont"):SetText(GetS(934)..buddyLevel);
		getglobal("HomeChestFrameFriendLevelExp"):SetText("")
	else
		local plantDef = DefMgr:getPlantDef(buddyLevel);
		local plantNextDef = DefMgr:getPlantDef(buddyLevel + 1);
		if plantDef ~= nil and plantNextDef ~= nil then
			local FriendExp = HomeChestMgr:getBuddyChestTreeExp();
			local process = (FriendExp - plantDef.Exp)/(plantNextDef.Exp - plantDef.Exp);
			Log("process : "..process..", FriendExp : "..FriendExp..", plantDef.Exp : "..plantDef.Exp..", plantNextDef.Exp : "..plantNextDef.Exp)
			getglobal("HomeChestFrameFriendLevelProcess"):Show();
			if process > 1 then
				process = 1;
			end
			getglobal("HomeChestFrameFriendLevelProcess"):SetValue(process);
			getglobal("HomeChestFrameFriendLevelFont"):SetText(GetS(934)..buddyLevel);
			getglobal("HomeChestFrameFriendLevel"):SetClientUserData(0, process*100);

			-- 好友经验百分数
			local text = string.format("%0.2f", process*100).."%";
			if process >= 0 then
				getglobal("HomeChestFrameFriendLevelExp"):SetText(text);
			else
				getglobal("HomeChestFrameFriendLevelExp"):SetText("");
			end
			getglobal("HomeChestFrameFriendLevelExp"):Show();
		end
	end
end


--隐藏
function EnterFriendChestHideRoleInfo()
	local FriendFrame = getglobal("HomeChestFrameFriendRoleInfo");
	local FriendLevel = getglobal("HomeChestFrameFriendLevel");

	FriendFrame:Hide();
	FriendLevel:Hide();
end

--LLTODO:显示/隐藏好友家园下翻按钮
function ShowNextFriendChestBtn(bIsShow)
	if bIsShow then
		--没有需要浇水的好友了, 就隐藏下翻按钮
		if IsHaveFriendNeedWater() then
			getglobal("HomeChestFrameNextFriendBtn"):Show();
		else
			getglobal("HomeChestFrameNextFriendBtn"):Hide();
		end
		
	else
		getglobal("HomeChestFrameNextFriendBtn"):Hide();
	end
end

--LLTODO:是否有可以浇水的好友
function IsHaveFriendNeedWater()
	--好友数量
	local num = 0;
	if friendservice.enabled then
		num = #friendservice.myfriends;
	else
		num = BuddyManager:getBuddyNum();
	end

	if num == 1 then
		return false;
	end

	--需要浇水的好友数量
	local needNum = 0;

	for i = 1, num do
		local buddyDetail = nil;
		if not friendservice.enabled then
			buddyDetail = BuddyManager:getBuddyDetail(i-1);
		else
			buddyDetail = friendservice.myfriends[i + 1];  --第一个好友是迷你队长
		end
		
		if buddyDetail and buddyDetail.uin ~= 1000 and buddyDetail.uin ~= ShowChestFriendUin then
			--是否需要浇水
			local waterNum = AccountManager:getWater(buddyDetail.uin);
			local wormsNum = AccountManager:getWorms(buddyDetail.uin);

			if waterNum ~= 0 or wormsNum ~= 0 then
				--找到了需要浇水的好友
				needNum = needNum + 1;
			end
		end
	end

	Log("IsHaveFriendNeedWater: needNum = "..needNum);
	if needNum == 0 then
		return false;
	else
		return true;
	end
end

--LLTODO：转到下一个可以浇水的好友家园按钮
function HomeChestFrameNextFriendBtn_OnClick()
	--好友数量
	local num = 0;
	if friendservice.enabled then
		num = #friendservice.myfriends;
	else
		num = BuddyManager:getBuddyNum();
	end

	--Log("(LLTODO:num = "..num);
	if num == 1 then
		return;
	end

	--找到当前所在的位置
	local nSelf = 1;
	for i = 1, num do
		if ShowChestFriendUin == friendservice.myfriends[i].uin then
			nSelf = i;
		end
	end
	--Log("(LLTODO:self = "..nSelf);

	--从自己开始往后找
	for i = nSelf, num do
		local buddyDetail = nil;
		if not friendservice.enabled then
			buddyDetail = BuddyManager:getBuddyDetail(i-1);
		else
			buddyDetail = friendservice.myfriends[i + 1];  --第一个好友是迷你队长
		end
		
		if buddyDetail and buddyDetail.uin ~= 1000 and buddyDetail.uin ~= ShowChestFriendUin then
			--是否需要浇水
			local waterNum = AccountManager:getWater(buddyDetail.uin);
			local wormsNum = AccountManager:getWorms(buddyDetail.uin);

			if waterNum ~= 0 or wormsNum ~= 0 then
				--找到了需要浇水的好友, 切换
				Switch2NextFriendHome(buddyDetail.uin);
				return;
			end
		end
	end

	--从头开始找到自己为止
	for i = 1, nSelf do
		local buddyDetail = nil;
		if not friendservice.enabled then
			buddyDetail = BuddyManager:getBuddyDetail(i-1);
		else
			buddyDetail = friendservice.myfriends[i + 1];  --第一个好友是迷你队长
		end
		
		if buddyDetail and buddyDetail.uin ~= 1000 and buddyDetail.uin ~= ShowChestFriendUin then
			--是否需要浇水
			local waterNum = AccountManager:getWater(buddyDetail.uin);
			local wormsNum = AccountManager:getWorms(buddyDetail.uin);

			if waterNum ~= 0 or wormsNum ~= 0 then
				--找到了需要浇水的好友, 切换
				Switch2NextFriendHome(buddyDetail.uin);
				return;
			end
		end
	end
end

--LLTODO:切换到下一个可以浇水的好友家园
function Switch2NextFriendHome(uin)
	Log("LLTODO:Switch2NextFriendHome, uin = "..uin);
	if ShowChestFriendUin == uin then
		ShowGameTips(GetS(366), 3);
		return;
	end
	
	HideAllChestAttentionCheck();

	HomeChestMgr:requestChestTreeReq(uin);
	ShowChestFriendUin = uin;
	getglobal("LoadLoopFrame"):Show();
end

--LLTODO:根据间隔时间, 生成好友家园水滴和虫子数量
local FriendsWaterAndWormsInfo = nil;			--记录好友水滴和虫子信息
local FriendsWaterAndWormsInfo_OldAccount = 0;	--如果切换了账号, 则应该重新生成水滴信息
FriendsWaterAndWormsSum = {water = 0, worms = 0};				--总数
FriendsWaterAndWormsFromFile = {water = 0, worms = 0};		--文件保存的数量

function CreateFriendHomeWaterAndWormsByTime()
	--20170816:处理新加的好友
	if true then
		--好友数量
		local num = 0;
		if friendservice.enabled then
			--Log("(LLTODO:) 1. friendservice");
			--20170819注意了:当只有迷你队长时#friendservice.myfriends==0, 当不止迷你队长时#friendservice.myfriends==好友数量(包括迷你队长)???
			--所以会造成当只有迷你队长时num = #friendservice.myfriends - 1得到num==-1.
			num = #friendservice.myfriends - 1;
		else
			--Log("(LLTODO:) 2. BuddyManager");
			num = BuddyManager:getBuddyNum();
		end

		if num >= 0 then
			Log("(LLTODO:new num = )"..num);
			for i = 1, num do
				--FriendsWaterAndWormsInfo[i] = {water = 0, worms = 0};
				local buddyDetail = nil;
				if not friendservice.enabled then
					buddyDetail = BuddyManager:getBuddyDetail(i-1);
				else
					buddyDetail = friendservice.myfriends[i + 1];  --第一个好友是迷你队长
				end

				if FriendsWaterAndWormsInfo and nil == FriendsWaterAndWormsInfo[buddyDetail.uin] then
					Log("(LLTODO:new friend uin = )"..buddyDetail.uin);
					FriendsWaterAndWormsInfo[buddyDetail.uin] = {water = 0, worms = 0};
					friendservice.myfriendHomes[buddyDetail.uin] = FriendsWaterAndWormsInfo[buddyDetail.uin];
				else
					Log("(LLTODO:not nil, new uin = )"..buddyDetail.uin);
				end
			end
		end
	end

	--保证每次程序运行只进来一次
	if FriendsWaterAndWormsInfo == nil or FriendsWaterAndWormsInfo_OldAccount ~= GetMyUin() then
		--定义
		FriendsWaterAndWormsInfo = {};

		--设置当前账号
		FriendsWaterAndWormsInfo_OldAccount = GetMyUin();

		--获取、保存时间
		local nLastVisitTime = HomeChestGetLastVisitTime();
		HomeChestSaveFirstVisitTime(nLastVisitTime);

		if 0 == nLastVisitTime then
			nLastVisitTime = AccountManager:getSvrTime() or os.time();
		end

		--好友数量
		local num = 0;
		if friendservice.enabled then
			num = #friendservice.myfriends - 1;
		else
			num = BuddyManager:getBuddyNum();
		end

		Log("(LLTODO:num = "..num);
		if num <= 0 then
			return;
		end

		local nLastTime = AccountManager:getSvrTime() - nLastVisitTime;			--距上次登录时间差(S)
		local nWaterTime = 2.4 * 60 * 60;	--2.4小时生成1滴水
		local nWormsTime = 12 * 60 * 60;	--12小时生成一只虫子
		-- local nWaterTime = 10;		-- luoshun test
		-- local nWormsTime = 20;		-- luoshun test
		local nWaterAmount = 0;
		local nWormsAmount = 0;
		local nWaterMax = 10;				--最多10滴水
		local nWormsMax = 2;				--最多2只虫
		
		--计算共积累了多少水、虫
		nWaterAmount = math.floor(nLastTime / nWaterTime);
		nWormsAmount = math.floor(nLastTime / nWormsTime);

		--20170815:加上文件中保存的水滴数量
		HomeChestGetWaterAndWormsNumFromFile();
		if FriendsWaterAndWormsFromFile then
			nWaterAmount = nWaterAmount + FriendsWaterAndWormsFromFile.water or 0;
			nWormsAmount = nWormsAmount + FriendsWaterAndWormsFromFile.worms or 0;
		end

		--LLTEST:
		--nWaterAmount = 10;
		--nWormsAmount = 2;

		--控制水滴、虫子的数量上限
		if nWaterAmount > nWaterMax then
			nWaterAmount = nWaterMax;
		end

		if nWormsAmount > nWormsMax then
			nWormsAmount = nWormsMax;
		end

		--20170815:多余的水不要
		if nWaterAmount > num * 3 then
			nWaterAmount = num * 3;
		end

		--保存总数
		FriendsWaterAndWormsSum.water = nWaterAmount;
		FriendsWaterAndWormsSum.worms = nWormsAmount;
		HomeChestSaveWaterAndWormsNum2File(FriendsWaterAndWormsSum);

		Log("(LLTODO:nLastTime = "..nLastTime);
		Log("(LLTODO:nWaterAmount = "..nWaterAmount);
		Log("(LLTODO:nWormsAmount = "..nWormsAmount);
		
		--随机分配给所有好友
		local nWitch = 1;			--好友列表序号
		math.randomseed(os.time())

		--初始化
		local WaterFromFile = HomeChestGetWaterAndWormsNumFromFile();
		for i = 1, num do
			--FriendsWaterAndWormsInfo[i] = {water = 0, worms = 0};
			local buddyDetail = nil;
			if not friendservice.enabled then
				buddyDetail = BuddyManager:getBuddyDetail(i-1);
			else
				buddyDetail = friendservice.myfriends[i + 1];  --第一个好友是迷你队长
			end

			FriendsWaterAndWormsInfo[buddyDetail.uin] = {water = 0, worms = 0};
		end

		--随机分配水滴
		for i = 1, nWaterAmount do
			for j = 1, 20 do
				nWitch = math.random(1, num);

				local buddyDetail = nil;
				if not friendservice.enabled then
					buddyDetail = BuddyManager:getBuddyDetail(nWitch-1);
				else
					buddyDetail = friendservice.myfriends[nWitch + 1];  --第一个好友是迷你队长
				end

				if FriendsWaterAndWormsInfo[buddyDetail.uin].water < 3 then
					--FriendsWaterAndWormsInfo[nWitch].water = FriendsWaterAndWormsInfo[nWitch].water + 1;
					FriendsWaterAndWormsInfo[buddyDetail.uin].water = FriendsWaterAndWormsInfo[buddyDetail.uin].water + 1;
					break;
				end
				--如果已经有3滴水了, 则重新分配给别人, 最多尝试20次重新分配
			end
		end

		--随机分配虫子
		for i = 1, nWormsAmount do
			for j = 1, 20 do
				nWitch = math.random(1, num);

				local buddyDetail = nil;
				if not friendservice.enabled then
					buddyDetail = BuddyManager:getBuddyDetail(nWitch-1);
				else
					buddyDetail = friendservice.myfriends[nWitch + 1];  --第一个好友是迷你队长
				end

				if FriendsWaterAndWormsInfo[buddyDetail.uin].worms < 1 then
					FriendsWaterAndWormsInfo[buddyDetail.uin].worms = FriendsWaterAndWormsInfo[buddyDetail.uin].worms + 1; 
					break;
				end
				--如果已经有1只虫了, 则重新分配给别人, 最多尝试20次重新分配
			end
		end
		
		--20170811赋值, 本来水滴信息friendservice.myfriendHomes[buddyDetail.uin]是在GetMyFriendHomeInfo中生成的, 这里相当于截断了.
		for i = 1, num do
			local buddyDetail = nil;
			if not friendservice.enabled then
				buddyDetail = BuddyManager:getBuddyDetail(i-1);
			else
				buddyDetail = friendservice.myfriends[i + 1];  --第一个好友是迷你队长
			end

			friendservice.myfriendHomes[buddyDetail.uin] = FriendsWaterAndWormsInfo[buddyDetail.uin];
		end

		--20170811:给自己分配水???
		--friendservice.myfriendHomes[GetMyUin()] = {water = 1, worms = 1};--{ water = math.random(0, 3), worms = math.random(0, 1) };
	end
end

--LLTODO:保存首次访问家园的时间(用服务器时间),lastTime:上次分配时间
local strHomeChestFirstVisitTimeFilename = "FirstVisitTime"
local strHomeChestWaterFilename = "FriendsWaterNum"
local strHomeChestWormsFilename = "FriendsWormsNum"

function HomeChestSaveFirstVisitTime(lastTime)
	local time = AccountManager:getSvrTime() or os.time();
	local uin = GetMyUin();
	local path = strHomeChestFirstVisitTimeFilename;

	--没有保存时间的文件, 即是历史第一次
	if 0 == LastTime then
		if nil ~= uin then
			Log("(LLTODO:first)path = "..path..uin..",LastTime = 0; now_save_time = "..time);

			container:save_to_file(path..uin, time);
		end
	end

	local nWaterTime = 2.4 * 60 * 60;	--2.4小时生成1滴水

	if time - lastTime < nWaterTime then
		--不刷新时间
		return
	end

	--刷新文件中的时间
	if nil ~= uin then
		Log("(LLTODO:first)path = "..path..uin..", now_save_time = "..time);

		container:save_to_file(path..uin, time);
	end
end

--获取上次访问家园时间
function HomeChestGetLastVisitTime()
	local path = strHomeChestFirstVisitTimeFilename..GetMyUin();
	local time = container:load_from_file(path);

	if nil == time then
		Log("(LLTODO:last)path = "..path..",time = nil, load_from_file Failed");
		time = 0;
	end

	Log("(LLTODO:last)path = "..path..",time = "..time);

	return time;
end

--加载好友水滴/虫子数
function HomeChestGetWaterAndWormsNumFromFile()
	--水滴
	local path_water = strHomeChestWaterFilename..GetMyUin();

	local water = container:load_from_file(path_water);

	Log("(LLTODO:) Get_Water_Worms_From_File");
	if water then
		Log("water="..water);
	end
	
	--虫子
	local path_worms = strHomeChestWormsFilename..GetMyUin();

	local worms = container:load_from_file(path_worms);

	Log("(LLTODO:) Get_Water_Worms_From_File");
	if worms then
		Log("worms="..worms);
	end

	FriendsWaterAndWormsFromFile.water = water or 0;
	FriendsWaterAndWormsFromFile.worms = worms or 0;
end

--保存好友水滴数
function HomeChestSaveWaterAndWormsNum2File(data)
	local path_water = strHomeChestWaterFilename..GetMyUin();
	local path_worms = strHomeChestWormsFilename..GetMyUin();

	if nil ~= data then
		Log("(LLTODO:) Save_Water_Worms_2_File");
		var_dump(data);

		if data.water < 0 then
			data.water = 0;
		end

		if data.worms < 0 then
			data.worms = 0;
		end

		--水滴
		container:save_to_file(path_water, data.water);

		--虫子
		container:save_to_file(path_worms, data.worms);
	end
end

function HomeChestFrameFriendListCloseBtn_OnClick()
	HideAllChestAttentionCheck();
	getglobal("HomeChestFrameFriend"):Hide();
end

function HomeChestFrameFriend_OnLoad()
	for i=1, ChestAttentionMax do
		local friendChest = getglobal("FriendChestBox"..i);
		friendChest:SetPoint("top", "FriendChestBoxPlane", "top", 0, 2+(i-1)*84);
	end
end

function HomeChestFrameFriend_OnShow()
	--getglobal("FriendChestBox"):resetOffsetPos();
	UpdateFriendChest();
	HomeChestFriendsRefreshUpdate();
end

function HomeChestFrameFriend_OnHide()
	getglobal("HomeChestFrameFriendBtn"):Show();
	if getglobal("LoadLoopFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Hide();
	end
end

function HomeChestFrameFriend_OnClick()
	HomeChestFrameFriendListCloseBtn_OnClick();
end

function HomeChestFriendsRefreshUpdate()
	threadpool:work(function ()
		while getglobal("FriendChestBox"):IsShown() do
			--刷新好友的详细信息
			for i=1, MaxFriends do
				local fridUi = getglobal("FriendChestBox"..i);

				local box = getglobal("FriendChestBox");
				local top = fridUi:GetRealTop();
				local boxtop = box:GetRealTop();

				if fridUi:IsShown() and top - boxtop <= 430 then
					local uin = fridUi:GetClientID();
					local fridData = GetFriendDataByUin(uin);
					if fridData and fridData.needpull and fridData.needpull < 3 then
						print("kekeke HomeChestFriendsRefreshUpdate", fridData.uin);
						fridData.needpull = fridData.needpull + 1;
						local code, ret = BuddyManager:query_friend_info(fridData.uin);
						if not getglobal("FriendChestBox"):IsShown() then return end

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

function UpdateFriendChest()
	local num = 0;
	if friendservice.enabled then
		table.sort(friendservice.myfriends, MyFriendListSorter);
		EnsureHasMiniCaption();
		num = #friendservice.myfriends + 1;  --排除迷你队长
	else
		num = BuddyManager:getBuddyNum();
	end

	local plane = getglobal("FriendChestBoxPlane");
	if num <= 5 then
		plane:SetSize(314, 459);
	else
		plane:SetSize(314, 84*(num-5)+459);
	end
	if num > 0 then
		getglobal("HomeChestFrameFriendListTips"):Hide();
	else
		getglobal("HomeChestFrameFriendListTips"):Show();
	end

	local index = 0;
	for i=1, ChestAttentionMax do
		local friendChest = getglobal("FriendChestBox"..i);
		if i <= num then
			local buddyDetail = nil;
			if not friendservice.enabled then
				buddyDetail = BuddyManager:getBuddyDetail(i-1);
			else
				buddyDetail = friendservice.myfriends[i + 1];  --第一个好友是迷你队长
			end
			if buddyDetail and buddyDetail.uin ~= 1000 then
				index = index + 1;
				friendChest:Show();

				local waterIcon 	= getglobal("FriendChestBox"..i.."WaterIcon");
				local head			= getglobal("FriendChestBox"..i.."Head");
				local name			= getglobal("FriendChestBox"..i.."Name");
				local uin 			= getglobal("FriendChestBox"..i.."Uin");
				local headFrame 	= getglobal("FriendChestBox"..i.."HeadFrame");

				local waterNum = AccountManager:getWater(buddyDetail.uin);
				local wormsNum = AccountManager:getWorms(buddyDetail.uin);

				if waterNum ~= 0 or wormsNum ~= 0 then
					waterIcon:Show();
				else
					waterIcon:Hide();
				end

				uin:SetText( getShortUin(buddyDetail.uin) );

				friendChest:SetClientID(buddyDetail.uin);

				if not friendservice.enabled then
					headFrame:Hide();
					name:SetText(buddyDetail.nickname);

					local headIndex = buddyDetail.model;
					local skinModel = buddyDetail.skinid;
					if skinModel > 0 then
						local skinDef = DefMgr:getRoleSkinDef(skinModel);
						if skinDef ~= nil then
							headIndex = skinDef.Head;
						end
					end
					head:SetTexture("ui/roleicons/"..headIndex..".png");

					local vipinfo = buddyDetail.vipinfo;
					local uiVipIcon1 = getglobal("FriendChestBox"..i.."VipIcon1");
					local uiVipIcon2 = getglobal("FriendChestBox"..i.."VipIcon2");
					local vipDisp = UpdateVipIcons(vipinfo, uiVipIcon1, uiVipIcon2);
					name:SetPoint("topleft", "FriendChestBox"..i, "topleft", 73+vipDisp.nextUiOffsetX, 20);
					
				else
					headFrame:Show();
					name:SetText(buddyDetail.name);
					UpdateFriendHead(head:GetName(), headFrame:GetName(), buddyDetail);
				end
			end
		else
			friendChest:Hide();
		end
	end
end

----------------------------------------------------OpenFruitFrame---------------------------------------------
local t_FruitGift = {};		--ItemId -1代表迷你豆 -2经验 Num数量
local OpType = 3;		--3普通打开果实领取奖励 4十连抽
function OpenFruitFrame_OnLoad()
	this:setUpdateTime(0.05);

	this:RegisterEvent("GE_OPEN_CHEST");

	local tick = getglobal("ConfirmAgainOpenFruitFrameSwitchTick");
	if ClientMgr:getGameData("againnottips") == 1 then
		tick:Show();
	else
		tick:Hide();
	end
end

function OpenFruitFrame_OnEvent()
	if arg1 == "GE_OPEN_CHEST" then
		local ge = GameEventQue:getCurEvent();
		if not getglobal("OpenFruitFrame"):IsShown() then
			getglobal("OpenFruitFrame"):Show();
			IsLoveLevelProgressChange = true;
			LevelLoveTime = 2.0;
		end
		UpdateOpenFruitFrame();
		OpType = ge.body.openchest.optype;

		--双倍奖励
		if getglobal("HomeChestFrameHolidayAwards"):IsShown()	then
			getglobal("OpenFruitFrameBkgTips"):SetText(GetS(6010));
		end
	end
end

local FruitGiftScale = 0.2;
local IsStartScale = false;
local FruitOutTime = 0.5;
function OpenFruitFrame_OnUpdate()
	if IsStartScale then
		for i=1, 4 do			
			if i <= #(t_FruitGift) then
				local gift = getglobal("OpenFruitFrameGift"..i);
				local bkg = getglobal(gift:GetName().."Bkg");
				local icon = getglobal(gift:GetName().."Icon");
				local icon1 = getglobal(gift:GetName().."Icon1");
				local chip = getglobal(gift:GetName().."Chip");

				bkg:SetSize(148*FruitGiftScale, 62*FruitGiftScale);
				icon:SetSize(85*FruitGiftScale, 85*FruitGiftScale);
				icon1:SetSize(85*FruitGiftScale, 85*FruitGiftScale);
				if chip:IsShown() then
					chip:SetSize(50*FruitGiftScale, 50*FruitGiftScale);
				end

				if FruitGiftScale == 1 then
					local qualityLv = 0;
					if t_FruitGift[i].ItemId == -1 then	--迷你豆
						if t_FruitGift[i].Num > 500 then
							qualityLv = 3;
						elseif t_FruitGift[i].Num > 200 then
							qualityLv = 2;
						elseif t_FruitGift[i].Num > 50 then
							qualityLv = 1;
						end
					elseif t_FruitGift[i].ItemId == -2 then		--经验值
						if t_FruitGift[i].Num > 1000 then
							qualityLv = 3;
						elseif t_FruitGift[i].Num > 500 then
							qualityLv = 2;
						elseif t_FruitGift[i].Num > 200 then
							qualityLv = 1;
						end
					else						--道具
						local itemDef = DefMgr:getItemDef(t_FruitGift[i].ItemId);
						if itemDef ~= nil then
							qualityLv = itemDef.Quality;
						end
					end
		
					if qualityLv == 1 then
					--	getglobal(gift:GetName().."UvA1"):SetTexture("ui/mobile/effect/plant_item_lv1.png");	
						getglobal(gift:GetName().."UvA1"):Show();
						getglobal(gift:GetName().."UvA1"):SetUVAnimation(50, true);
					elseif qualityLv == 2 then
					--	getglobal(gift:GetName().."UvA1"):SetTexture("ui/mobile/effect/plant_item_lv2.png");	
						getglobal(gift:GetName().."UvA2"):Show();
						getglobal(gift:GetName().."UvA2"):SetUVAnimation(50, true);
					elseif qualityLv == 3 then
					--	getglobal(gift:GetName().."UvA1"):SetTexture("ui/mobile/effect/plant_item_lv3_1.png");	
						getglobal(gift:GetName().."UvA3"):Show();
						getglobal(gift:GetName().."UvA3"):SetUVAnimation(50, true);
					end
					
					--再抽一次、十次
					local chestGiftInfo = HomeChestMgr:getChestGiftInfo(); 
					if #(t_FruitGift) <= 4 and chestGiftInfo ~= nil and (chestGiftInfo.type == 1 or chestGiftInfo.type == 5)then
						getglobal("OpenFruitFrameConfirmBtnName"):SetText(GetS(3010));
						getglobal("OpenFruitFrameConfirmBtn"):SetPoint("bottom", "OpenFruitFrame", "bottom", -280, -160);
						local fruitDef = nil;	
						if OpType == 3 then
							fruitDef = DefMgr:getFruitDef(1);
								getglobal("OpenFruitFrameAgainBtnName"):SetText(GetS(370));
							
						elseif OpType == 4 then
							fruitDef = DefMgr:getFruitDef(5);
							getglobal("OpenFruitFrameAgainBtnName"):SetText(GetS(371));
						end	
						if fruitDef ~= nil then
							getglobal("OpenFruitFrameAgainBtnPrice"):SetText(fruitDef.OpCost);
						end
						getglobal("OpenFruitFrameAgainBtn"):Show();
					else
						if #(t_FruitGift) <= 4 then
							getglobal("OpenFruitFrameConfirmBtnName"):SetText(GetS(3010));
						else
							getglobal("OpenFruitFrameConfirmBtnName"):SetText(GetS(883));
						end					
					end

					getglobal("OpenFruitFrameConfirmBtn"):Show();
				end
			end
			
		end
		if FruitGiftScale == 1 then
			IsStartScale = false;
			FruitGiftScale = 0.10;
		else
			FruitGiftScale = FruitGiftScale + 0.2; 
			if FruitGiftScale > 1 then
				FruitGiftScale = 1;
			end
		end
	end
end

function LoadFruitGridTable()
	t_FruitGift = {};
	local chestGiftInfo = HomeChestMgr:getChestGiftInfo();
	if chestGiftInfo == nil then return end;
	if chestGiftInfo.minibean > 0 then
		table.insert(t_FruitGift, {ItemId=-1, Num=chestGiftInfo.minibean});
	end
	if chestGiftInfo.exp > 0 then
		table.insert(t_FruitGift, {ItemId=-2, Num=chestGiftInfo.exp});
	end
	local num = HomeChestMgr:getChestGiftItemsNum();
	for i=1, num do
		local chestGiftItem = HomeChestMgr:getChestGiftItem(i-1);
		local itemDef = DefMgr:getItemDef(chestGiftItem.itemID);
		if itemDef ~= nil then
			table.insert(t_FruitGift, {ItemId=chestGiftItem.itemID, Num=chestGiftItem.num});
		end
	end
end

function OpenFruitFrame_OnShow()
end

function OpenFruitFrame_OnHide()
	local plantView = getglobal("HomeChestFramePlantView")		
	plantView:playActorAnim(100201, 1);
	local chestInfo = AccountManager:get_chest_baoxianginfo();
	if chestInfo then
		local chestInfoDef = chestInfo.def;
		if chestInfo.tick == chestInfoDef.Time or chestInfo.tick > chestInfoDef.Time then
			ClientMgr:playSound2D("sounds/ui/plant/plant_love_full.ogg", 1);
		else
			ClientMgr:playSound2D("sounds/ui/plant/plant_fruit_produce.ogg", 1);
		end
	else
		ClientMgr:playSound2D("sounds/ui/plant/plant_fruit_produce.ogg", 1);
	end

	
end

function UpdateOpenFruitFrame()
	InitOpenFruitFrame();
	LoadFruitGridTable();
	UpdateFruitGiftFrame();
end

function InitOpenFruitFrame()
	IsStartScale = false;
	FruitGiftScale = 0.2;
	OpType = 3;

	getglobal("OpenFruitFrameAgainBtn"):Hide();

	local chestGiftInfo = HomeChestMgr:getChestGiftInfo();
	if chestGiftInfo == nil then return end; 

	getglobal("OpenFruitFrameConfirmBtn"):Hide();
	getglobal("OpenFruitFrameConfirmBtn"):SetPoint("bottom", "OpenFruitFrame", "bottom", 280, -160);
	--getglobal("OpenFruitFrameConfirmBtn"):SetPoint("bottom", "OpenFruitFrame", "bottom", 0, -160);
end

local t_FruitGiftPoint = {0, -115, -230, -345};
function UpdateFruitGiftFrame()
	local gridNum = #(t_FruitGift);
	if gridNum > 4 then
		gridNum = 4;
	end

	for i=1, 4 do
		local gift = getglobal("OpenFruitFrameGift"..i);
		if i<=gridNum then
			gift:Show();
			if i == 1 then
				gift:SetPoint("top", "OpenFruitFrame", "top", t_FruitGiftPoint[gridNum], 239);
			end
			local bkg = getglobal(gift:GetName().."Bkg");
			local icon = getglobal(gift:GetName().."Icon");		--显示迷你豆和经验
			local icon1 = getglobal(gift:GetName().."Icon1");	--显示道具
			local chip = getglobal(gift:GetName().."Chip");
			local name = getglobal(gift:GetName().."Name");
			local unlock = getglobal(gift:GetName().."Unlock");

			bkg:SetSize(150*FruitGiftScale, 150*FruitGiftScale);
			icon:SetSize(85*FruitGiftScale, 85*FruitGiftScale);
			chip:Hide();			
			unlock:Hide();
			if t_FruitGift[i].ItemId == -1 then	--迷你豆
				name:SetText(GetS(372).."×"..t_FruitGift[i].Num);
				icon1:Hide();
				icon:Show();
				icon:SetTexture("items/minibean.png");
			elseif t_FruitGift[i].ItemId == -2 then --经验值
				name:SetText(GetS(373).."×"..t_FruitGift[i].Num);
				icon1:Hide();
				icon:Show();
				icon:SetTexture("items/plant_experience.png");
			else
				local itemDef = DefMgr:getItemDef(t_FruitGift[i].ItemId);
				if itemDef ~= nil then
					if itemDef.Chip == 1 then
						chip:Show();
						chip:SetSize(25*FruitGiftScale, 25*FruitGiftScale);
					end
					
					icon:Hide();
					icon1:Show();
					name:SetText(itemDef.Name.."×"..t_FruitGift[i].Num);
					SetItemIcon(icon1, t_FruitGift[i].ItemId);

					CheckItemUnlockState(unlock, t_FruitGift[i].ItemId, t_FruitGift[i].Num);
				end
			end			

			getglobal(gift:GetName().."UvA1"):Hide();
			getglobal(gift:GetName().."UvA3"):Hide();
			getglobal(gift:GetName().."UvA2"):Hide();
			getglobal(gift:GetName().."OutUvA"):SetUVAnimation(40, false);
			gift:SetClientUserData(0, t_FruitGift[i].ItemId);
		else
			gift:Hide();
		end
	end

	ClientMgr:playSound2D("sounds/ui/plant/plant_item_open.ogg", 1);
	IsStartScale = true
end

function CheckItemUnlockState(unlock, itemId, itemNum)
	local hasNum = AccountManager:getAccountData():getAccountItemNum(itemId);
	local needNum = 0;

	local recycleDef = DefMgr:getRecycleDef(itemId);
	if recycleDef == nil then return end

	if recycleDef.Type == 1 then			--道具
		local involvedDef = DefMgr:getItemDef(recycleDef.InvolvedID);
		if involvedDef ~= nil and involvedDef.UnlockFlag > 0 and not AccountManager:getAccountData():isItemUnlock(involvedDef.UnlockFlag) then
			unlock:Show();
			needNum = involvedDef.ChipNum;
		end
	elseif recycleDef.Type == 2 then		--角色
		if AccountManager:getAccountData():getGenuisLv(recycleDef.InvolvedID) < 2 then
		
			local lv = AccountManager:getAccountData():getGenuisLv(recycleDef.InvolvedID)
			if lv ~= -1 then							
				local nextDef = DefMgr:getRoleDef(recycleDef.InvolvedID, lv+1);
			--	local roleDef = DefMgr:getRoleDef(recycleDef.InvolvedID, 0);
				if nextDef ~= nil then
					needNum = nextDef.ULConsumeValue;
				end
			end
		end
	elseif recycleDef.Type == 3 then		--皮肤
		if AccountManager:getAccountData():getSkinTime(recycleDef.InvolvedID) == 0 then
			unlock:Show();
			local skinDef = DefMgr:getRoleSkinDef(recycleDef.InvolvedID);
			if skinDef ~= nil then
				needNum = skinDef.Price[2];
			end
		end
	elseif recycleDef.Type == 4 then		--坐骑	
		local level = AccountManager:getAccountData():getHorseLevel(recycleDef.InvolvedID);
		if level == -1 then
			level = 0;
		end
		local nextDef = DefMgr:getStoreHorseByID(recycleDef.InvolvedID+level+1);
		if nextDef ~= nil then
			unlock:Show();
			needNum = nextDef.UnlockNum;
		end
	end

	if unlock:IsShown() then
		local pro = getglobal(unlock:GetName().."Pro");
		local count = getglobal(unlock:GetName().."Count");
		local uva = getglobal(unlock:GetName().."UvA");
		local radio = 1*hasNum/needNum;
	
		if hasNum >= needNum then
			radio = 1;
			uva:SetUVAnimation(100, true);
			uva:Show();
		else
			uva:Hide();
		end

		pro:ChangeTexUVWidth(57*radio);
		pro:SetSize(57*radio, 13);

		count:SetText(hasNum.."/"..needNum);
	end
end

function OpenFruitFrameAgainBtn_OnClick()
	local apiId = ClientMgr:getApiId()
	if (OpType == 4 and ClientMgr:getGameData("againnottips") == 0) or (OpType == 3 and ClientMgr:getGameData("againnottips2") == 0) then
		SetConfirmAgainOpenFruitInfo(OpType, true);
	else
		AgainOpenFruit();
	end
	
end

function AgainOpenFruit()
	local needBean = tonumber(getglobal("OpenFruitFrameAgainBtnPrice"):GetText());

	local state = CheckMiniBean(needBean);
	if state == 0 then
		getglobal("BeanConvertFrame"):Show();
		return;
	elseif state > 1 then
		return;
	end

	if AccountManager.is_iteminfo_full and AccountManager:is_iteminfo_full() then
		StashIsFullTips();
		return;
	end

	if HomeChestMgr:requestChestReq(OpType, 0) then
		--统计家园果实事件
		local name1 = "果实1连抽";
		if OpType == 4 then
			name1 = "金果实10连抽";
		end		
		ClientMgr:statisticsGameEvent("ChestFruitEvent", name1, "金果实");

		FruitInfoRequestChestReqResult();	
	end
end

function OpenFruitFrameConfirmBtn_OnClick()
	if #(t_FruitGift) > 4 then
		for i=1, 4 do
			table.remove(t_FruitGift, 1);
		end
		IsStartScale = false;
		FruitGiftScale = 0.2;
		UpdateFruitGiftFrame();
	else
		getglobal("OpenFruitFrame"):Hide();
	end
	this:Hide();
end

function FruitGiftBtnTemplate_MouseDownUpdate()
	if arg1 < 0.6 then return end

	local itemId = this:GetClientUserData(0);

	if itemId > 0 then	--迷你豆、经验值不显示tips
		SetMTipsInfo(-1, this:GetName(), true, itemId);
	end
end

function FruitGiftBtnTemplate_OnMouseUp()
	local MItemTipsFrame = getglobal("MItemTipsFrame");
	if MItemTipsFrame:IsShown() and IsLongPressTips then
		MItemTipsFrame:Hide();
	end
end
------------------------------------------ConfirmAgainOpenFruitFrame--------------------------------------
local ConfirmOpenFruitType = nil;
local IsAgainConfirmOpen;
function SetConfirmAgainOpenFruitInfo(type, isAgain)
	ConfirmOpenFruitType = type;
	IsAgainConfirmOpen = isAgain;
	if ConfirmOpenFruitType == 3 then
		getglobal("ConfirmAgainOpenFruitFrameDesc"):SetText(GetS(3783));
	else
		getglobal("ConfirmAgainOpenFruitFrameDesc"):SetText(GetS(3950));
	end

	getglobal("ConfirmAgainOpenFruitFrameSwitchTick"):Hide();
	getglobal("ConfirmAgainOpenFruitFrameSwitch"):SetClientID(OpType);
	getglobal("ConfirmAgainOpenFruitFrame"):Show();
end

function ConfirmAgainOpenFruitFrameCloseBtn_OnClick()
	getglobal("ConfirmAgainOpenFruitFrame"):Hide();
end

function ConfirmAgainOpenFruitFrameCancelBtn_OnClick()
	getglobal("ConfirmAgainOpenFruitFrame"):Hide();
end

function ConfirmAgainOpenFruitFrameOkBtn_OnClick()
	getglobal("ConfirmAgainOpenFruitFrame"):Hide();
	if IsAgainConfirmOpen then
		AgainOpenFruit();		
	else
		if AccountManager.is_iteminfo_full and AccountManager:is_iteminfo_full() then
			StashIsFullTips();
			return;
		end
		HomeChestMgr:requestChestReq(ConfirmOpenFruitType, 0);
		FruitInfoRequestChestReqResult();
		if ConfirmOpenFruitType == 4 then	
			ClientMgr:statisticsGameEvent("ChestFruitEvent", "果实10连抽", "金果实");
		else
			ClientMgr:statisticsGameEvent("ChestFruitEvent", "果实1连抽", "金果实");
		end

		ConfirmOpenFruitType = nil;
		ConfirmOpenFruitIndex = nil;
	end
end

------------------------------------------------HomeChestGuideFrame--------------------------------------------
function HomeChestGuideFrame_OnLoad()
	this:setUpdateTime(0.05);
end

local HomeChestGuideAngleSpeed = 5;
local HomeChestGuideAngle = 0;
local HomeChestGuideBeanAddOffset = -1;
function HomeChestGuideFrame_OnUpdate()
	if getglobal("HomeChestGuideFrameEffect"):IsShown() then
		HomeChestGuideAngle = HomeChestGuideAngle + HomeChestGuideAngleSpeed;
		if HomeChestGuideAngle > 360 then
			HomeChestGuideAngle = HomeChestGuideAngle - 360;
		end
		getglobal("HomeChestGuideFrameEffect"):SetAngle(HomeChestGuideAngle);
	end
	
	local bean = getglobal("HomeChestGuideFrameBean");
	if bean:IsShown() then
		local offsetY = bean:GetAnchorOffsetY() + HomeChestGuideBeanAddOffset;
		if offsetY  > 2 then
			HomeChestGuideBeanAddOffset = -1;
		elseif offsetY  < -2 then
			HomeChestGuideBeanAddOffset = 1;
		end
		getglobal("HomeChestGuideFrameBean"):SetPoint("center", "HomeChestGuideFrame", "center", 0, offsetY);
	end
end

function HomeChestGuideFrame_OnShow()
	getglobal("HomeChestGuideFrameRule"):Hide();
	getglobal("HomeChestGuideFrameEffect"):Show();
	getglobal("HomeChestGuideFrameBean"):Show();
end

function HomeChestGuideFrameBean_OnClick()
	HideGuideFingerFrame();
	if not AccountManager:getNoviceGuideState("wlcmhomechest") then
		AccountManager:setNoviceGuideState("wlcmhomechest", true);
	end

	ClientMgr:playSound2D("sounds/ui/plant/plant_guide_1.ogg", 1);
	getglobal("HomeChestGuideFrameEffect"):Hide();
	getglobal("HomeChestGuideFrameBean"):Hide();
	getglobal("HomeChestGuideFrameRule"):Show();

	getglobal("HomeChestGuideFrameRule1Icon"):SetTexture("items/minibean.png");
	getglobal("HomeChestGuideFrameRule1Title"):SetText(GetS(400));
	getglobal("HomeChestGuideFrameRule1Desc"):SetText(GetS(404), 255, 255, 255);

	getglobal("HomeChestGuideFrameRule2Icon"):SetTexture("items/fruit_big.png");
	getglobal("HomeChestGuideFrameRule2Title"):SetText(GetS(401));
	getglobal("HomeChestGuideFrameRule2Desc"):SetText(GetS(405), 255, 255, 255);

	getglobal("HomeChestGuideFrameRule3Icon"):SetTexture("items/plant_water.png");
	getglobal("HomeChestGuideFrameRule3Title"):SetText(GetS(402));
	getglobal("HomeChestGuideFrameRule3Desc"):SetText(GetS(406), 255, 255, 255);
end

function HomeChestGuideFrameRuleOkBtn_OnClick()
	getglobal("HomeChestGuideFrame"):Hide();
end

