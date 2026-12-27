
local Ride_Equips_Max_Num = 40
local Ride_Skill_Max_Num = 4;

--是否是z坐骑装备
function IsRideEquip(index)
	local type = ClientBackpack:getGridToolType(index);
	if type == 19 or type == 20 then
		return true;
	end

	return false;
end

function RideSkillBtnTemplate_OnClidk()
	local id = this:GetClientID();
	if id == 1 then			--下蛋
		local time = math.ceil(OpenedContainerMob:getHorseCanAgeTick() /20);
		if time > 0 then
			local h = math.floor(time/3600);
			local remian = time - h*3600;
			local m = math.floor(remian/60);
			local s = remian - 60*m;
			
			local text = "";
			if h > 0 then
				text = h..GetS(558);
			end
			if m > 0 then
				text = text..m..GetS(437);
			end
			if s > 0 then
				text = text..s..GetS(559);
			end
			ShowGameTips(GetS(560)..":"..text, 3);
		else
			CurMainPlayer:accountHorseEgg();
			--[[
			local result = CurMainPlayer:accountHorseEgg();
			if result == -1 then
				ShowGameTips(DefMgr:getStringDef(386), 3);
			elseif result == -2 then
				ShowGameTips(DefMgr:getStringDef(391), 3);
			elseif result == 0 then
				ShowGameTips(DefMgr:getStringDef(392), 3);
			end]]
		end
	else
		getglobal("RideFrameSkillTips"):SetPoint("bottom", this:GetName(), "top", 0, -5)
		UpdateRideFrameSkillTips(id);
	end
end

function RideSkillBtnTemplate_OnMouseUp()
end

function RideSkillBtnTemplate_OnMouseDownUpdate()
end

function RideFrameCloseBtn_OnClick()
	getglobal("RideFrame"):Hide();
end

--坐鞍装备位
function RideFrame_CurEquip1_OnClick()
	local grid_index = this:GetClientID();
	local itemId = ClientBackpack:getGridItem(grid_index);
	if itemId == 0 then return; end

	if ClientMgr:isPC() then
		RideFrameEquipPlace(grid_index);
	else
		SetMTipsInfo(grid_index, this:GetName(), false);
		SetRideFrameBoxTexture(this:GetName());
	end
end

--铠甲装备位
function RideFrame_CurEquip2_OnClick()
	local grid_index = this:GetClientID();
	local itemId = ClientBackpack:getGridItem(grid_index);
	if itemId == 0 then return; end
	if ClientMgr:isPC() then
		RideFrameEquipPlace(grid_index);
	else
		SetMTipsInfo(grid_index, this:GetName(), false);
		SetRideFrameBoxTexture(this:GetName());
	end
end

function RideFrame_OnLoad()
	this:RegisterEvent("GE_BACKPACK_CHANGE");
	for i=1, Ride_Equips_Max_Num do
		local item = getglobal("EquipRideBoxItem"..i);
		item:SetPoint("left", "EquipRideBoxPlane", "left", (i-1)*85, 0)
	end
end

function RideFrame_OnEvent()
	if arg1 == "GE_BACKPACK_CHANGE" then
		local ge = GameEventQue:getCurEvent();
		local grid_index = ge.body.backpack.grid_index;
		if grid_index >= BACKPACK_START_INDEX and grid_index < BACKPACK_START_INDEX+2000 then
			RideFrameUpdateOneGrid(grid_index);
		elseif grid_index >= HORSE_EQUIP_INDEX and grid_index < HORSE_EQUIP_INDEX+1000 then
			UpdateRideCurEuqipOneGrid(grid_index);
		end
	end
end

function RideFrame_OnShow()
	HideAllFrame("RideFrame", true);
	InitRideEquips();
	InitRideInfo();	
	if not getglobal("RideFrame"):IsReshow() then
	ClientCurGame:setOperateUI(true);
	end
end

function RideFrame_OnHide()
	ShowMainFrame();
	local mItemTipsFrame = getglobal("MItemTipsFrame");	
	if mItemTipsFrame:IsShown() then
		mItemTipsFrame:Hide();
	end
	if not getglobal("RideFrame"):IsRehide() then
	ClientCurGame:setOperateUI(false);
	end
	CurMainPlayer:closeContainer();	

	if OpenedContainerMob ~= nil then
		OpenedContainerMob:detachUIModelView();
	end
	getglobal("RideFrameSkillTips"):Hide();
	if not getglobal("RideFrame"):IsRehide() then
	ClientCurGame:setOperateUI(false);
	end
end

function InitRideInfo()
	if OpenedContainerMob ~= nil then
		local name = OpenedContainerMob:getDef().Name;
		getglobal("RideFrameInfoName"):SetText(name);

		local hp = math.ceil(OpenedContainerMob:getMobAttrib():getHP());
		local maxhp = OpenedContainerMob:getMobAttrib():getMaxHP();
		getglobal("RideFrameInfoHp"):SetSize(147*hp/maxhp, 25);
		getglobal("RideFrameInfoHpFont"):SetText(hp.."/"..maxhp);

		local speed = OpenedContainerMob:getRiddenLandSpeed();
		getglobal("RideFrameInfoSpeed"):SetText(speed);

		local jumpHeight = OpenedContainerMob:getMaxJumpHeight();
		getglobal("RideFrameInfoJump"):SetText(jumpHeight);

		local modelView = getglobal("RideFrameInfoView");
		OpenedContainerMob:attachUIModelView(modelView);
		local actorBody = OpenedContainerMob:getUIViewBody();
		if actorBody ~= nil then
			local houseUIScale = OpenedContainerMob:getHorseDef().UIScale;
			actorBody:setScale(houseUIScale);
		end
		
		modelView:setRotateAngle(30);

		--技能
		local t_SkillList = {0, 0, 0};
		t_SkillList[1], t_SkillList[2], t_SkillList[3] = OpenedContainerMob:getHorseSkillList(t_SkillList[1], t_SkillList[2], t_SkillList[3]);
		
		local skillIdx = 0;
		for i=1, #(t_SkillList) do
			if t_SkillList[i] > 0 then
				skillIdx = skillIdx + 1;
				local skill = getglobal("RideFrameSkill"..skillIdx);
				local normal = getglobal(skill:GetName().."Normal");
				local pushedBG = getglobal(skill:GetName().."PushedBG");
				
				skill:Show();
				skill:SetClientID(t_SkillList[i]);
				local horseAbilityDef = DefMgr:getHorseAbilityDef(t_SkillList[i]); 
				if horseAbilityDef ~= nil then
					normal:SetTexture("ui/rideskillicons/"..horseAbilityDef.Icon..".png");
					pushedBG:SetTexture("ui/rideskillicons/"..horseAbilityDef.Icon..".png");
				end
			end
		end

		for i=1, Ride_Skill_Max_Num do
			local skill = getglobal("RideFrameSkill"..i);
			if i > skillIdx then
				skill:Hide();
			end
		end
	end
end

function InitRideEquips()
	getglobal("EquipRideBox"):resetOffsetPos();
	--从背包物品栏中筛选出所有的坐骑装备
	local t_RideEquipsGridIndex = {};
	for i=1,BACK_PACK_GRID_MAX do
		local grid_index = i + BACKPACK_START_INDEX - 1;
		if IsRideEquip(grid_index) then
			table.insert(t_RideEquipsGridIndex, grid_index);	
		end
	end
	--从快捷栏中筛选出所有的坐骑装备
	for i=1,MAX_SHORTCUT do
		local grid_index = i + SHORTCUT_START_INDEX - 1;
		if IsRideEquip(grid_index) then
			table.insert(t_RideEquipsGridIndex, grid_index);		
		end
	end
	--更新到坐骑信息面板的装备列表中
	for i=1, Ride_Equips_Max_Num do	
		local btn = getglobal("EquipRideBoxItem"..i);
		local icon = getglobal("EquipRideBoxItem"..i.."Icon");
		local num = getglobal("EquipRideBoxItem"..i.."Count");
		local durbkg = getglobal("EquipRideBoxItem"..i.."DurBkg");
		local durbar = getglobal("EquipRideBoxItem"..i.."Duration");
			
		if i <= #(t_RideEquipsGridIndex) then
			local grid_index = t_RideEquipsGridIndex[i];
			btn:SetClientID(grid_index+1);						--标识这个装备在背包栏中的Index;
			UpdateGridContent(icon, num, durbkg, durbar, grid_index);
		else
			icon:SetTextureHuires(ClientMgr:getNullItemIcon());
			num:SetText("");
			btn:SetClientID(0);
			durbar:Hide();
			durbkg:Hide();
		end
	end

	local plane = getglobal("EquipRideBoxPlane");
	local showRideEquipItemNum = 6;
	if #(t_RideEquipsGridIndex) <= 6 then
		plane:SetSize(503, 81);
	else
		showRideEquipItemNum = #(t_RideEquipsGridIndex);
		plane:SetSize((showRideEquipItemNum-6)*85+503, 81);
	end
	for i=1, Ride_Equips_Max_Num do	
		local btn = getglobal("EquipRideBoxItem"..i);
		if i <= showRideEquipItemNum then
			btn:Show();
		else
			btn:Hide();
		end
	end

	--更新装备栏
	for i=1, 2 do
		if i == 2 then			
			if OpenedContainerMob:armorSlotOpen() then
				getglobal("RideFrameCurEquip"..i):Show();
			else
				getglobal("RideFrameCurEquip"..i):Hide();
			end		
		end
		
		local grid_index = HORSE_EQUIP_INDEX + i - 1;
		local iconbtn = getglobal("RideFrameCurEquip"..i.."Icon");
		local numtext = getglobal("RideFrameCurEquip"..i.."Count");
		local durbkg = getglobal("RideFrameCurEquip"..i.."DurBkg");
		local durbar = getglobal("RideFrameCurEquip"..i.."Duration");

		UpdateGridContent(iconbtn, numtext, durbar, durbkg, grid_index);
	end
end

function RideFrameUpdateOneGrid(grid_index)
	for i=1, Ride_Equips_Max_Num do
		local btn = getglobal("EquipRideBoxItem"..i);
		if btn:GetClientID() == grid_index+1 then
			local icon = getglobal("EquipRideBoxItem"..i.."Icon");
			local num = getglobal("EquipRideBoxItem"..i.."Count");
			local durbkg = getglobal("EquipRideBoxItem"..i.."DurBkg");
			local durbar = getglobal("EquipRideBoxItem"..i.."Duration");
			if IsRideEquip(grid_index) then
				UpdateGridContent(icon, num, durbkg, durbar, grid_index);
			else
				icon:SetTextureHuires(ClientMgr:getNullItemIcon());
				num:SetText("");
				btn:SetClientID(0);
				durbar:Hide();
				durbkg:Hide();
			end
			return;
		end
	end

	for i=1,Ride_Equips_Max_Num do									-- 找一个空的格子放这个物品
		local btn = getglobal("EquipRideBoxItem" .. i);
		if btn:GetClientID() < 1 then
			local icon = getglobal("EquipRideBoxItem"..i.."Icon");
			local num = getglobal("EquipRideBoxItem"..i.."Count");
			local durbkg = getglobal("EquipRideBoxItem"..i.."DurBkg");
			local durbar = getglobal("EquipRideBoxItem"..i.."Duration");
			btn:SetClientID(grid_index+1);							--标识这个装备在背包栏中的Index;
			UpdateGridContent(icon, num, durbkg, durbar, grid_index);
			return;
		end
	end
end

function UpdateRideCurEuqipOneGrid(grid_index)
	local n = grid_index + 1 - HORSE_EQUIP_INDEX;
	local iconbtn = getglobal("RideFrameCurEquip"..n.."Icon");
	local numtext = getglobal("RideFrameCurEquip"..n.."Count");
	local durbkg = getglobal("RideFrameCurEquip"..n.."DurBkg");
	local durbar = getglobal("RideFrameCurEquip"..n.."Duration");

	UpdateGridContent(iconbtn, numtext, durbkg, durbar, grid_index);
end

--设置格子的选中
function SetRideFrameBoxTexture(btnName)
	for i=1, Ride_Equips_Max_Num do
		local boxTexture = getglobal("EquipRideBoxItem"..i.."BoxTexture");
		boxTexture:Hide();
	end

	for i=1, 2 do
		local boxTexture = getglobal("RideFrameCurEquip"..i.."BoxTexture");
		boxTexture:Hide();
	end

	if btnName ~= nil then
		local boxTexture = getglobal(btnName.."BoxTexture");
		boxTexture:Show();
	end
end

--穿装备
function EquipRideBoxItemPlace(grid_index)
	local type = ClientBackpack:getGridToolType(grid_index);
	local rideEquipIndex = 0;
	if type == 19 or type == 20 then
		rideEquipIndex = HORSE_EQUIP_INDEX + type - 19;
	end
	if rideEquipIndex > 0 then
		CurMainPlayer:swapItem(grid_index, rideEquipIndex);
		SetRideFrameBoxTexture(nil);
	end
end

--脱装备
function RideFrameEquipPlace(grid_index)
	local togrid_index = GetPackFrameFristNullGridIndex();
	if togrid_index ~= -1 then
		CurMainPlayer:swapItem(grid_index, togrid_index);
		SetRideFrameBoxTexture(nil);
	end
end

function UpdateRideFrameSkillTips(skillId)	
	local horseAbilityDef = DefMgr:getHorseAbilityDef(skillId);
	if horseAbilityDef ~= nil then
		getglobal("RideFrameSkillTipsName"):SetText(horseAbilityDef.Name);
		getglobal("RideFrameSkillTipsDesc"):SetText(horseAbilityDef.Desc, 255, 255, 255);
		
		local lines = getglobal("RideFrameSkillTipsDesc"):GetTextLines();
		getglobal("RideFrameSkillTipsDesc"):resizeRichHeight(lines*32);
		getglobal("RideFrameSkillTips"):SetSize(440, 65+lines*31);

		getglobal("RideFrameSkillTips"):Show();
	end	
end

function RideFrameRideSkillTips_OnClick()
	getglobal("RideFrameSkillTips"):Hide();
end

function RideFrameInfoRotateView_OnMouseDown()
	InitModelViewAngle =  getglobal("RideFrameInfoView"):getRotateAngle();
end

function RideFrameInfoRotateView_OnMouseMove()
	local angle = (arg1 - arg3)*1;

	if angle > 360 then
		angle = angle - 360;
	end
	if angle < -360 then
		angle = angle + 360;
	end

	angle = angle + InitModelViewAngle;	
	getglobal("RideFrameInfoView"):setRotateAngle(angle);
end
--------------------------------------------------AccRideCallFrame----------------------------------------------
local Acc_Ride_Max = 12;
function AccRideCallFrameCloseBtn_OnClick()
	getglobal("AccRideCallFrame"):Hide();
end

function AccRideCallFrame_OnLoad()
	for i=1, Acc_Ride_Max do
		local accRideCall = getglobal("AccRideCall"..i);
		accRideCall:SetPoint("left", "AccRideCallBoxPlane", "left", (i-1)*196, 0);
	end
	this:setUpdateTime(1.0);
end

function AccRideCallFrame_OnUpdate()
	for i=1, Acc_Ride_Max do
		local rideCall = getglobal("AccRideCall"..i);
		local head = getglobal(rideCall:GetName().."Head");
		if rideCall:IsShown() and head:IsGray() then			
			if CurMainPlayer:getAccountHorseLiveAge(rideCall:GetClientID()) >= 0 then
				head:SetGray(false);
			end
		end
	end
end

function AccRideCallFrame_OnShow()
	ClientCurGame:setOperateUI(true);
	HideAllFrame("AccRideCallFrame", false);
	UpdateAccRideCall();
end

function AccRideCallFrame_OnHide()
	ClientCurGame:setOperateUI(false);
end

function UpdateAccRideCall()
	getglobal("AccRideCallBox"):resetOffsetPos();
	local num = AccountManager:getAccountData():getHorseNum();
	for i=1, Acc_Ride_Max do
		local rideCall = getglobal("AccRideCall"..i);
		if i <= num then
			rideCall:Show();
			local head = getglobal(rideCall:GetName().."Head");
			local tagBkg = getglobal(rideCall:GetName().."TagBkg");
			local tag = getglobal(rideCall:GetName().."Tag");
			local name = getglobal(rideCall:GetName().."Name");

			local accHorse = AccountManager:getAccountData():getHorse(i-1);
			local realId = accHorse.horseId+accHorse.level;
			local storeHorseDef = DefMgr:getStoreHorseByID(realId);
			local monsterDef = DefMgr:getMonsterDef(realId);
			if storeHorseDef ~= nil and monsterDef ~= nil then
				head:SetTexture("ui/rideicons/"..storeHorseDef.HeadID..".png");
				name:SetText(monsterDef.Name);
				if CurMainPlayer:getAccountHorseLiveAge(realId) < 0 then
					head:SetGray(true);
					tagBkg:SetGray(true);
					tag:SetText(GetS(3505));
					tag:SetTextColor(226, 226, 226);
					name:SetTextColor(65, 65, 65);
				else
					head:SetGray(false);
					tagBkg:SetGray(false);	
					tag:SetText(GetS(3506));
					tag:SetTextColor(67, 99, 1);
					name:SetTextColor(98, 65, 48);
				end
			end
			rideCall:SetClientID(realId);
		else
			rideCall:Hide();
		end
	end
	
	if num <= 3 then
		getglobal("AccRideCallBoxPlane"):SetSize(680, 237);
	else
		getglobal("AccRideCallBoxPlane"):SetSize(680+(num-1)*196, 237);
	end
end

--召唤坐骑
function AccRideCallBtnTemplate_OnClick()
	local rideId = this:GetClientID();
	local time =  CurMainPlayer:getAccountHorseLiveAge(rideId)/20;
	if time < 0 then
		time = math.ceil(0-time);
		ShowGameTips(GetS(561, time), 3);	
	else
		CurMainPlayer:summonAccountHorse(this:GetClientID());
		getglobal("AccRideCallFrame"):Hide();
	end	
end