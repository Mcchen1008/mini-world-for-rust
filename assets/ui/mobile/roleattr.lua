

BACK_PACK_GRID_MAX = BACK_PACK_GRID_MAX or 40
local t_ExtractPropTag = {}
function AddExtractPropTag(id)
	t_ExtractPropTag[id] = true;
	CheckBackpackBtnRedTag();
	print('kekeke AddExtractPropTag', t_ExtractPropTag);
end

function ClearExtractPropTag()
	t_ExtractPropTag = {}
end

function CheckItemIsBan(grid_index, ban, icon)
	local itemId = ClientBackpack:getGridItem(grid_index);
	ban:Hide();
	icon:SetGray(false);
	if itemId > 0 then
		if PermitsMgr:isItemBan(itemId) and AccountManager:getMultiPlayer() > 0 then
			ban:Show();
			icon:SetGray(true);
		end
	end
end

function CheckExtractPropTag(grid_index, redTag, type)
	local itemId = ClientBackpack:getGridItem(grid_index);
	if type == 'show' then
		if itemId > 0 and t_ExtractPropTag[itemId] then
			redTag:Show();
		else
			redTag:Hide();
		end
	elseif type == 'hide' then
		if itemId > 0 and t_ExtractPropTag[itemId] then
			t_ExtractPropTag[itemId] = nil;
			redTag:Hide();
		end
	end
end

function CheckBackpackBtnRedTag()
	for i=1, BACK_PACK_GRID_MAX do
		local grid_index = i+BACKPACK_START_INDEX-1;
		local itemId = ClientBackpack:getGridItem(grid_index);
		if t_ExtractPropTag[itemId] then
			getglobal("PlayMainFrameBackpackRedTag"):Show();
			return;
		end
	end

	getglobal("PlayMainFrameBackpackRedTag"):Hide();
end
------------------------------------------------------------------

function RoleAttrFrameCloseBtn_OnClick()
	getglobal("RoleAttrFrame"):Hide();
	getglobal("RoleFrame"):Hide();
	getglobal("BackpackFrameMakeFrame"):Hide();
	getglobal("EnchantFrame"):Hide();
end

function RoleAttrFrameStashBtn_OnClick()
	RoleAttrFrameCloseBtn_OnClick();
	--getglobal("NewStoreFrame"):Show();
	StoreFrameStashBtn_OnClick();
	--LLDO:新商城
	NewStoreFrameStashBtn_OnClick();
end

function HideAllCheckRoleAttrLable()
	for i=1, 3 do
		local labelBtn = getglobal("RoleAttrFrameLabelBtn"..i);
		labelBtn:SetChecked(false);
	end
end

function SetLabelNameAttr(curLabel)
	for i=1, 3 do
		local nameFont = getglobal("RoleAttrFrameLabelBtn"..i.."Name");
		if curLabel == i then
			nameFont:SetTextColor(98, 65, 48);
			nameFont:SetShadowColor(0, 0, 0);
		else
			nameFont:SetTextColor(205, 174, 129);
			nameFont:SetShadowColor(98, 65, 48);
		end		
	end
end


function RoleAttrFrameLabelBtn_OnClick( id )


	HideAllCheckRoleAttrLable();
	
	local check = getglobal(this:GetName().."CheckedBG");
	if check:IsShown() then return end

	local id = this:GetClientID();
	SetLabelNameAttr(id);

	if id == 1 then
		getglobal("RoleFrame"):Show();
		getglobal("BackpackFrameMakeFrame"):Hide();			
		getglobal("EnchantFrame"):Hide();
	elseif id == 2 then
		getglobal("RoleFrame"):Hide();
		getglobal("BackpackFrameMakeFrame"):Show();
		getglobal("EnchantFrame"):Hide();
	elseif id == 3 then
		getglobal("RoleFrame"):Hide();
		getglobal("BackpackFrameMakeFrame"):Hide();
		Enchant_Type = 1;
		getglobal("EnchantFrame"):Show();		
	end
end

function RoleAttrFrame_OnShow()
	HideAllFrame("RoleAttrFrame", true);
	
	if not getglobal("RoleAttrFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end

	getglobal("PlayMainFrameBackpackRedTag"):Hide();
	
	--默认打开角色背包
	HideAllCheckRoleAttrLable();	
	getglobal("RoleAttrFrameLabelBtn1"):Checked();
	getglobal("RoleFrame"):Show();
	SetLabelNameAttr(1);		

	if CurWorld:getOWID() == NewbieWorldId then
		getglobal("RoleAttrFrameLabelBtn2"):Hide();
		getglobal("RoleAttrFrameLabelBtn3"):Hide();
	else
		getglobal("RoleAttrFrameLabelBtn2"):Show();
		getglobal("RoleAttrFrameLabelBtn3"):Show();
	end
end

function RoleAttrFrame_OnHide()
	UIEndDrag("MousePickItem");
	ShowMainFrame();
	if not getglobal("RoleAttrFrame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end
end

function RoleAttrFrame_OnMouseDown()
	UIEndDrag("MousePickItem");
end

-------------------------------------------------------RoleFrame---------------------------------------------------------
local EquipViewCurActor = nil;
local CurCategoryType = 0;	--0全部1装备2工具3方块4材料
local Max_Num_CategoryType = 5;
local Max_Num_Equip = 6;

function RoleFrame_OnLoad()
	this:setUpdateTime(0.05);
	for i=1, Max_Num_Equip/3 do
		for j=1, 3 do
			local index = 3*(i-1)+j;
			local grid = getglobal("RoleFrameEquipGrid"..index);
			grid:SetPoint("topleft", "RoleFrameEquip", "topleft", (i-1)*386+33, (j-1)*129+58);
		end
	end

	for i=1, BACK_PACK_GRID_MAX/6 do
		for j=1, 6 do
			local index = 6*(i-1)+j;
			local grid = getglobal("RoleFrameBackpackGrid"..index);
			grid:SetPoint("topleft", "RoleFrameBackpack", "topleft", (j-1)*84+13, (i-1)*84+10);
		end
	end

	for i=1, MAX_SHORTCUT do
		local grid = getglobal("RoleFrameShortcutGrid"..i);
		grid:SetPoint("left", "RoleFrameShortcut", "left", (i-1)*99+38, 0);
	end


	this:RegisterEvent("GE_BACKPACK_CHANGE");

	UpdadeCategoryBtn();
end

function UpdadeCategoryBtn()
	local t_CategoryInfo = {
				{nameId=813, uvname="", w=0, h=0},
				{nameId=814, uvname="juese_xtb01.png", w=17, h=12},
				{nameId=815, uvname="juese_xtb02.png", w=16, h=16},
				{nameId=816, uvname="juese_xtb03.png", w=17, h=16},
				{nameId=817, uvname="juese_xtb04.png", w=18, h=13},
				}
	for i=1, Max_Num_CategoryType do
		local type 	= getglobal("RoleFrameCategoryFrameType"..i);
		local icon1 	= getglobal(type:GetName().."Icon1");
		local icon2 	= getglobal(type:GetName().."Icon2");
		local name 	= getglobal(type:GetName().."Name");

		type:SetPoint("top", "RoleFrameCategoryFrameBkg", "top", 0, (i-1)*51+7);
		name:SetText(GetS(t_CategoryInfo[i].nameId));	

		if t_CategoryInfo[i].uvname == "" then
			icon1:Hide();
			icon2:Hide();
		else
			icon1:Show();
			icon2:Show();
			icon1:SetTexUV(t_CategoryInfo[i].uvname);
			icon2:SetTexUV(t_CategoryInfo[i].uvname);
			icon1:SetSize(t_CategoryInfo[i].w, t_CategoryInfo[i].h);
			icon2:SetSize(t_CategoryInfo[i].w, t_CategoryInfo[i].h);
		end	
	end
end

function RoleFrame_OnEvent()
	local ge = GameEventQue:getCurEvent();
	if arg1 == "GE_BACKPACK_CHANGE" then
		if getglobal("RoleFrame"):IsShown() then
			local grid_index = ge.body.backpack.grid_index;
			if grid_index >= BACKPACK_START_INDEX and grid_index < BACKPACK_START_INDEX+1000 then
				UpdateBackpackOneGrids(grid_index, 0);
			elseif grid_index < 0 then
				UpdateBackpackAllGrids();
			elseif grid_index >= EQUIP_START_INDEX and grid_index<EQUIP_START_INDEX+1000 then		--更新装备栏
				UpdateOneEquipGrid(grid_index);
				UpdateRoleFrameDefenseBar();
			end
		end
	end
end

SwapBlinkBtnName 	= nil;	--背包和快捷栏物品交换时闪烁的按钮
SwapBlinkTime		= 4;	--按钮闪烁次数
function RoleFrame_OnUpdate()
	if SwapBlinkBtnName ~= nil then
		local blinkTexture = getglobal(SwapBlinkBtnName.."Check");
		if SwapBlinkTime > 0 then
			SwapBlinkTime =  SwapBlinkTime - 1;
			if blinkTexture:IsShown() then
				blinkTexture:Hide();
			else
				blinkTexture:Show();
			end
		else
			if blinkTexture:IsShown() then
				blinkTexture:Hide();
			end
			SwapBlinkBtnName = nil;
			SwapBlinkTime = 4;
		end
	end
end

function SetEquipCheckGrid(gridName)
	for i=1, Max_Num_Equip do
		local check = getglobal("RoleFrameEquipGrid"..i.."Check");
		check:Hide();
	end
		
	if gridName ~= nil then
		local check = getglobal(gridName.."Check");
		check:Show();
	end
end

function RoleFrameRotateView_OnMouseDown()
	InitModelViewAngle =  getglobal("RoleFrameEquipActorView"):getRotateAngle();	
end

function RoleFrameRotateView_OnMouseMove()
	local angle = (arg1 - arg3)*1;

	if angle > 360 then
		angle = angle - 360;
	end
	if angle < -360 then
		angle = angle + 360;
	end

	angle = angle + InitModelViewAngle;	
	getglobal("RoleFrameEquipActorView"):setRotateAngle(angle);
end

function UpdateRideGrid()
	local ride = CurMainPlayer:getRidingHorse();

	if ride ~= nil then
		local icon = getglobal("RoleFrameEquipGrid6Icon");
		local horseDef = ride:getHorseDef();
		
		if horseDef ~= nil then
			icon:SetTexture("ui/rideicons/"..horseDef.ID..".png");
		end
	else
		SetNullGrid("RoleFrameEquipGrid6");
	end
end

--初始化所有装备栏
function UpdateEquipAllGrid()
	for i=1, 5 do
		local grid_index = EQUIP_START_INDEX + i - 1;
		UpdateOneEquipGrid(grid_index);	
	end
end

--更新一个装备栏
function UpdateOneEquipGrid(grid_index)
	local n = grid_index + 1 - EQUIP_START_INDEX;
	local icon = getglobal("RoleFrameEquipGrid"..n.."Icon");
	local num = getglobal("RoleFrameEquipGrid"..n.."Count");	
	local durBkg = getglobal("RoleFrameEquipGrid"..n.."DurBkg");
	local dur = getglobal("RoleFrameEquipGrid"..n.."Duration");
	UpdateGridContent(icon, num, durBkg, dur, grid_index);
end

function SetBackpackCheckGrid(gridName)
	for i=1, BACK_PACK_GRID_MAX do
		local check = getglobal("RoleFrameBackpackGrid"..i.."Check");
		check:Hide();
	end

	if gridName ~= nil then
		local check = getglobal(gridName.."Check");
		check:Show();
	end
end

function UpdateBackpackAllGrids()
	if CurCategoryType == 0 then
		for i=1, BACK_PACK_GRID_MAX do
			local gridName = "RoleFrameBackpackGrid"..i;
			local grid_index = getglobal(gridName):GetClientID() - 1;
			local itemId = ClientBackpack:getGridItem(grid_index);
			if itemId == 0 then
				SetNullGrid(gridName);
			else
				UpdateBackpackOneGrids(grid_index, i);
			end
		end
		return;
	end

	local t_GridShowItemIdx = {};
	local t_GridNoShowItemIdx = {};
	for i=1, BACK_PACK_GRID_MAX do
		local grid_index = i+BACKPACK_START_INDEX-1;
		local itemId = ClientBackpack:getGridItem(grid_index);
		local itemDef = DefMgr:getItemDef(itemId);
		if itemId ~= 0 and itemDef ~= nil then			
			if CurCategoryType == 0 or itemDef.FilterType == CurCategoryType then
				table.insert(t_GridShowItemIdx, grid_index);
			else
				table.insert(t_GridNoShowItemIdx, grid_index);
			end
		else
			table.insert(t_GridNoShowItemIdx, grid_index);
		end
	end

	for i=1, #(t_GridShowItemIdx) do
		UpdateBackpackOneGrids(t_GridShowItemIdx[i], i);
	end

	local idx = 1;
	for i=#(t_GridShowItemIdx)+1, BACK_PACK_GRID_MAX do
		local gridName = "RoleFrameBackpackGrid"..i;
		SetNullGrid(gridName);
		local grid_index = t_GridNoShowItemIdx[idx];
		getglobal("RoleFrameBackpackGrid"..i):SetClientID(grid_index+1);	
		idx = idx + 1;
	end
end

function FindIdx2GridIndex(grid_index)
	for i=1, BACK_PACK_GRID_MAX do
		local grid = getglobal("RoleFrameBackpackGrid"..i);
		if grid:GetClientID() == grid_index+1 then
			return i;
		end
	end

	return 0
end

function UpdateBackpackOneGrids(grid_index, idx)
	if idx == 0 then
		idx = FindIdx2GridIndex(grid_index);
	end
	if idx > 0 and idx <= BACK_PACK_GRID_MAX then 
		local grid = getglobal("RoleFrameBackpackGrid"..idx);
		grid:SetClientID(grid_index+1);

		local icon = getglobal("RoleFrameBackpackGrid"..idx.."Icon");
		local num = getglobal("RoleFrameBackpackGrid"..idx.."Count");	
		local durBkg = getglobal("RoleFrameBackpackGrid"..idx.."DurBkg");
		local dur = getglobal("RoleFrameBackpackGrid"..idx.."Duration");
		local redTag = getglobal("RoleFrameBackpackGrid"..idx.."RedTag");

		UpdateGridContent(icon, num, durBkg, dur, grid_index);

		local ban = getglobal("RoleFrameBackpackGrid"..idx.."Ban");
		CheckItemIsBan(grid_index, ban, icon);
		CheckExtractPropTag(grid_index, redTag, 'show');
	end
end

function SetShortcutCheckGrid(gridName)
	for i=1, MAX_SHORTCUT do
		local check = getglobal("RoleFrameShortcutGrid"..i.."Check");
		check:Hide();
	end

	if gridName ~= nil then
		local check = getglobal(gridName.."Check");
		check:Show();
	end
end

function UpdateRoleFrameShortcutAllGrid()
	for i=1, MAX_SHORTCUT do
		UpdateRoleFrameShortcutOneGrid(SHORTCUT_START_INDEX+i-1)
	end
end

function UpdateRoleFrameShortcutOneGrid(grid_index)
	local idx = grid_index + 1 - SHORTCUT_START_INDEX;
	if idx > 0 and idx <= 8 then 
		local icon = getglobal("RoleFrameShortcutGrid"..idx.."Icon");
		local num = getglobal("RoleFrameShortcutGrid"..idx.."Count");	
		local durBkg = getglobal("RoleFrameShortcutGrid"..idx.."DurBkg");
		local dur = getglobal("RoleFrameShortcutGrid"..idx.."Duration");

		UpdateGridContent(icon, num, durBkg, dur, grid_index);

		local ban = getglobal("RoleFrameShortcutGrid"..idx.."Ban");
		CheckItemIsBan(grid_index, ban, icon);
	end
end

function RoleFrame_OnShow()
	--模型
	local player = ClientCurGame:getMainPlayer();
	if EquipViewCurActor ~= player then
		local modelView = getglobal("RoleFrameEquipActorView");
		EquipViewCurActor = player
		player:attachUIModelView(modelView);
		getglobal("RoleFrameName"):SetText(AccountManager:getNickName());

		local uiVipIcon1 = getglobal("RoleFrameVipIcon1");
		local uiVipIcon2 = getglobal("RoleFrameVipIcon2");
		UpdateAccountVipIcons(uiVipIcon1, uiVipIcon2);

		if uiVipIcon1:IsShown() and uiVipIcon2:IsShown() then
			getglobal("RoleFrameName"):SetPoint("topleft", "RoleFrame", "topleft", 36+48, 87);
		elseif uiVipIcon1:IsShown() or uiVipIcon2:IsShown() then
			getglobal("RoleFrameName"):SetPoint("topleft", "RoleFrame", "topleft", 36+24, 87);
		else
			getglobal("RoleFrameName"):SetPoint("topleft", "RoleFrame", "topleft", 36, 87);
		end
	end
	--头像
	local headIndex = AccountManager:getRoleModel();
	getglobal("RoleFrameTitleIcon"):SetTexture("ui/roleicons/"..headIndex..".png");	

	UpdateEquipAllGrid();
	UpdateRideGrid();
	UpdateRoleFrameDefenseBar();
	SetCurCategoryType(0);
	UpdateBackpackAllGrids();
	UpdateRoleFrameShortcutAllGrid();

	--LLTODO:星星颜色与地图中保持一致
	if CurWorld:isCreateRunMode() then
		getglobal("RoleFrameStarBkg"):SetTexUV("juese_xingxing03.png");
	elseif CurWorld:isExtremityMode() then
		getglobal("RoleFrameStarBkg"):SetTexUV("juese_xingxing02.png");
	elseif CurWorld:isFreeMode() then
		getglobal("RoleFrameStarBkg"):SetTexUV("juese_xingxing06.png");
	elseif CurWorld:isGameMakerRunMode() then
		getglobal("RoleFrameStarBkg"):SetTexUV("juese_xingxing04.png");
	elseif CurWorld:isSurviveMode() then 
		getglobal("RoleFrameStarBkg"):SetTexUV("juese_xingxing05.png");
	elseif CurWorld:isCreativeMode() or CurWorld:isGameMakerMode() then
		getglobal("RoleFrameStarBkg"):Hide();
	end

	local starNum = math.floor(MainPlayerAttrib:getExp()/EXP_STAR_RATIO);	
	getglobal("RoleFrameStarNum"):SetText(starNum);
	
	if not getglobal("RoleFrame"):IsReshow() then
		  ClientCurGame:setOperateUI(true);
	end	
end

function RoleFrame_OnHide()
	if EquipViewCurActor ~= nil then
		g_ShowAvatarSeat_Table.playUseSeatIndex = AccountManager:avatar_seat_current()
		if g_ShowAvatarSeat_Table.playUseSeatIndex and g_ShowAvatarSeat_Table.playUseSeatIndex > 0 then		
			--这里有坑 分离？view
		else
			EquipViewCurActor:detachUIModelView();
			EquipViewCurActor = nil;
		end
	end
	getglobal("RoleFrameCategoryFrame"):Hide();
	SetEquipCheckGrid(nil);
	SetShortcutCheckGrid(nil);
	SetBackpackCheckGrid(nil);
	selectBackpackGrid = -1;
	getglobal("RoleFrameArmorTips"):Hide();

	if SwapBlinkBtnName ~= nil then
		local blinkTexture = getglobal(SwapBlinkBtnName.."Check");	
		blinkTexture:Hide();
		SwapBlinkBtnName = nil;
		SwapBlinkTime = 4;
	end
	
	if not getglobal("RoleFrame"):IsRehide() then
		   ClientCurGame:setOperateUI(false);
	end	
end

function RoleFrameBackpack_OnMouseDown()
	UIEndDrag("MousePickItem");
end

function RoleFrameBackpackSortBtn_OnClick()
	CurMainPlayer:sortPack(BACKPACK_START_INDEX);
	SetBackpackCheckGrid(nil);
end

function GetNullGridIndex()	
	for i=1,MAX_SHORTCUT do
		local grid_index = i + SHORTCUT_START_INDEX - 1;
		local itemid = ClientBackpack:getGridItem(grid_index);
		if itemid == 0 then
			return grid_index;
		end
	end
	for i=1,BACK_PACK_GRID_MAX do
		local grid_index = i + BACKPACK_START_INDEX - 1;
		local itemid = ClientBackpack:getGridItem(grid_index);
		if itemid == 0 and i <= 30 then
			return grid_index;
		end
	end
	return -1;
end

function GetGridBtnName2GridIndex(grid_index)
	for i=1,MAX_SHORTCUT do
		local grid = getglobal("RoleFrameShortcutGrid"..i);
		if grid:GetClientID() == grid_index+1 then
			return grid:GetName();
		end
	end
	for i=1,BACK_PACK_GRID_MAX do
		local grid = getglobal("RoleFrameBackpackGrid"..i);
		if grid:GetClientID() == grid_index+1 then
			return grid:GetName();
		end
	end
	return nil;
end

function WearEquip2Grid(grid_index)
	local equipSlot = ToolType2EquipSlot(ClientBackpack:getGridToolType(grid_index));
	if equipSlot > 0 then
		CurMainPlayer:swapItem(grid_index, equipSlot);
		local index = equipSlot-EQUIP_START_INDEX+1;
		SwapBlinkBtnName = "RoleFrameEquipGrid"..index;
		HideCurSelectGridCheck();
		selectBackpackGrid = -1;
	end
end

function DeEquip2Grid(grid_index)
	local togrid_index = GetNullGridIndex();
	if togrid_index ~= -1 then
		CurMainPlayer:swapItem(grid_index, togrid_index);
		SwapBlinkBtnName = GetGridBtnName2GridIndex(togrid_index);
		SetEquipCheckGrid(nil);
	end
end


function CategoryBtnTemplate_OnClick()
	SetCurCategoryType(this:GetClientID()-1);
	UpdateBackpackAllGrids();	
	SetGategoryBtnNameColor();
end

function RoleFrameBackpackCategoryBtn_OnClick()
	getglobal("RoleFrameCategoryFrame"):Show();
end

function RoleFrameCategoryFrameBtn_OnClick()
	getglobal("RoleFrameCategoryFrame"):Hide();
end

function RoleFrameCategoryFrame_OnShow()
	SetGategoryBtnNameColor()
end


function SetCurCategoryType(type)
	CurCategoryType = type;
	local t_TypeNameId = {812, 814, 815, 816, 817};
	getglobal("RoleFrameBackpackCategoryBtnName"):SetText(GetS(t_TypeNameId[type+1]));
end

function SetGategoryBtnNameColor()
	for i=1, Max_Num_CategoryType do
		local type = getglobal("RoleFrameCategoryFrameType"..i);
		local name = getglobal("RoleFrameCategoryFrameType"..i.."Name");

		if CurCategoryType > 0 and type:GetClientID()-1 == CurCategoryType then
			name:SetTextColor(220, 189, 145);
		else
			name:SetTextColor(169, 129, 84);
		end
	end
end

function RoleFrameCategoryFrame_OnClick()
	getglobal("RoleFrameCategoryFrame"):Hide();
end

function UpdateRoleFrameDefenseBar()
	local point = MainPlayerAttrib:getArmorPointLua(0);

	local value = (point/100) > 1 and 1 or (point/100); -- modify by null, 防御值从20->100了
	
	getglobal("RoleFrameArmorBar"):SetCurValue(point/100, false);
	getglobal("RoleFrameArmorVal"):SetText("×"..math.floor(point + 0.5));	

	local tips = getglobal("RoleFrameArmorTips");
	if tips:IsShown() then
		UpdateRoleFrameArmorTips();
	end

end

function RoleFrameArmor_OnClick()
	local tips = getglobal("RoleFrameArmorTips");
	if not tips:IsShown() then
		tips:Show();
		UpdateRoleFrameArmorTips()
	else
		tips:Hide();
		getglobal("RoleFrameArmorTipsDesc"):Clear();
	end
end

--获取当前装备的防御值
function GetCurEquipArmorPoint(type)
	local point = 0;
	for i=1, 5 do
		local grid_index = EQUIP_START_INDEX + i - 1;
		local itemId = ClientBackpack:getGridItem(grid_index);
		local dur = ClientBackpack:getGridDuration(grid_index);
		local toolDef = DefMgr:getToolDef(itemId);
		if toolDef then
			local maxDur = toolDef.Duration;
			if type == 'armorrange' then
				point = point + toolDef.Armors[1] * (dur/maxDur);
			elseif type == 'armormagic' then
				point = point + toolDef.Armors[2] * (dur/maxDur);
			end
		end
	end 

	return point;
end

function UpdateRoleFrameArmorTips()
	local point = string.format("%.1f", MainPlayerAttrib:getArmorPointLua(0));
	local subInjury = string.format("%.1f", point/(point+20)*100); -- modify by null, 防御值从20->100了
	local text = GetS(441, point, subInjury).."\n";

	point = string.format("%.1f", GetCurEquipArmorPoint('armorrange'));
	subInjury = string.format("%.1f", point/(point+20)*100);
	text = text..GetS(4894, point, subInjury).."\n";

	point = string.format("%.1f", GetCurEquipArmorPoint('armormagic'));
	subInjury = string.format("%.1f", point/(point+20)*100);
	text = text..GetS(4895, point, subInjury).."\n\n";

	text = text..GetS(444).."\n"..GetS(445);

	getglobal("RoleFrameArmorTipsDesc"):SetText(text, 255, 255, 255);
end

function RoleFrameArmorTips_OnClick()
	getglobal("RoleFrameArmorTips"):Hide();
	getglobal("RoleFrameArmorTipsDesc"):Clear();
end


-------------------------------------------------------ComposeFrame---------------------------------------------------------
