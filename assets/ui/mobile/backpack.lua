BACK_PACK_GRID_MAX = 30;		--背包栏
EQUIP_GRID_MAX = 5;			--装备栏
BACK_PACK_GRID_EQUIP_MAX = 40;		--装备面板的背包栏
MINI_PRODUCT_GRID_MAX = 100;		--简易制作物列表栏
MINICRAFT_GRID_MAX = 7;			--简易合成栏

--丢弃鼠标拾取的物品
function MousePickItem_OnHide()
	if ClientBackpack:getGridItem(MOUSE_PICKITEM_INDEX) > 0 then
		CurMainPlayer:discardItem(MOUSE_PICKITEM_INDEX,  ClientBackpack:getGridNum(MOUSE_PICKITEM_INDEX));
	end
end
function MousePickItem_OnLoad()
	this:RegisterEvent("GE_BACKPACK_CHANGE");
end
function MousePickItem_OnEvent()
	local ge = GameEventQue:getCurEvent();

	if arg1 == "GE_BACKPACK_CHANGE" and ge.body.backpack.grid_index == MOUSE_PICKITEM_INDEX then
		UpdatePickItemInfo();

		if ClientBackpack:getGridNum(MOUSE_PICKITEM_INDEX) == 0 then
			UIEndDrag("MousePickItem");
		else
			UIBeginDrag("MousePickItem", -40, -40);
		end
	end
end


function BackpackFrame_OnShow()
	HideAllFrame("BackpackFrame");
	BackpackFramePackBtn_OnClick();
	local backpackFramePackBtn= getglobal("BackpackFramePackBtn");
	backpackFramePackBtn:Checked();

	if CurWorld:getOWID() == NewbieWorldId and AccountManager:getCurNoviceGuideTask() == 18 then
		HideGuideFingerFrame();
	end
end

function BackpackFrameCloseBtn_OnMouseDown()
	local btnIcon = getglobal("BackpackFrameCloseBtnIcon");
	btnIcon:SetTexUV(396,226,33,33);
	btnIcon:SetSize(51,51);
end

function BackpackFrameCloseBtn_OnMouseUp()
	local btnIcon = getglobal("BackpackFrameCloseBtnIcon");
	btnIcon:SetTexUV(351,222,42,43);
	btnIcon:SetSize(66,67);
end

function BackpackFrameCloseBtn_OnClick()
	HidePackFrameAllItemBoxTexture();
	HideMakeFrameAllItemBoxTexture();
	selectBackpackGrid = -1;

	local backpackFrame = getglobal("BackpackFrame");	
	backpackFrame:Hide();
end

function BackpackFrame_OnHide()
	MakeFrame_OnHide();
--	RoleFrame_OnHide();
	PackFrame_OnHide();
	
	if not getglobal("BackpackFrame"):IsRehide() then
	  ClientCurGame:setOperateUI(false);
	end

	local taskId = AccountManager:getCurNoviceGuideTask();
	if CurWorld:getOWID() == NewbieWorldId then
		if taskId > 8 and taskId < 11 then
			HideGuideFingerFrame();
			AccountManager:setCurNoviceGuideTask(8);
			AccountManager:setNoviceGuideState("openBP", false);
			AccountManager:setNoviceGuideState("chooseBPmake", false);
			AccountManager:setNoviceGuideState("makeCT", false);
			ShowCurNoviceGuideTask();
		elseif taskId == 18 then
			ShowCurNoviceGuideTask();
		elseif taskId > 20 and taskId < 24 then
			HideGuideFingerFrame();
			AccountManager:setCurNoviceGuideTask(20);
			AccountManager:setNoviceGuideState("wearEP1", false);
			AccountManager:setNoviceGuideState("wearEP2", false);
			AccountManager:setNoviceGuideState("wearEP3", false);
			AccountManager:setNoviceGuideState("wearEP4", false);
			ShowCurNoviceGuideTask();
		elseif taskId == 24 then
			HideGuideFingerFrame();
			AccountManager:setCurNoviceGuideTask(25);
			AccountManager:setNoviceGuideState("wearEP5", true);
			ShowCurNoviceGuideTask();
		end
	end
end

function BackpackFramePackBtn_OnClick()
	BackPackDisCheckAllBtn();
	local name = this:GetName();
	local btnIcon = getglobal("BackpackFramePackBtnIcon");
	btnIcon:SetTexUV(800, 261, 50, 57);

	getglobal("BackpackFrameRoleFrame"):Hide();
	getglobal("BackpackFrameMakeFrame"):Hide();
	getglobal("BackpackFramePackFrame"):Show();		
end

function BackpackFramePackCover_OnClick()
end

function BackpackFrameMakeBtn_OnClick()
	BackPackDisCheckAllBtn();
	local btnIcon = getglobal("BackpackFrameMakeBtnIcon");
	btnIcon:SetTexUV(912, 264, 50, 57);	

	getglobal("BackpackFrameRoleFrame"):Hide();
	getglobal("BackpackFramePackFrame"):Hide();
	getglobal("BackpackFrameMakeFrame"):Show();		
end

function BackpackFrameMakeCoverBtn_OnClick()
end

function BackpackFrameRoleBtn_OnClick()
	if CurWorld:getOWID() == NewbieWorldId and AccountManager:getCurNoviceGuideTask() == 11 then
		return;
	end

	BackPackDisCheckAllBtn();
	local btnIcon = getglobal("BackpackFrameRoleBtnIcon");
	btnIcon:SetTexUV(802, 322, 55, 61);

	getglobal("BackpackFramePackFrame"):Hide();
	getglobal("BackpackFrameMakeFrame"):Hide();
	getglobal("BackpackFrameRoleFrame"):Show();
end

function BackpackFrameRoleCoverBtn_OnClick()
end

local t_backPackLeftBtn = {
	{ name = "BackpackFramePackBtn", x=738,y=261,w=50,h=57 },
	{ name = "BackpackFrameMakeBtn", x=859,y=264,w=50,h=57 },
	{ name = "BackpackFrameRoleBtn", x=735,y=323,w=55,h=61 },
}

function BackPackDisCheckAllBtn()
	for i=1, #(t_backPackLeftBtn) do
		local btn = getglobal(t_backPackLeftBtn[i].name);
		local btnIcon = getglobal(t_backPackLeftBtn[i].name.."Icon");
		btn:SetChecked(false);
		btnIcon:SetTexUV(t_backPackLeftBtn[i].x, t_backPackLeftBtn[i].y, t_backPackLeftBtn[i].w, t_backPackLeftBtn[i].h);
	end
end

-------------------------------------------------------PackFrame----------------------------------------------------------------------------
function PackFrame_OnLoad()
	this:RegisterEvent("GE_BACKPACK_CHANGE");
	for i=1,BACK_PACK_GRID_MAX/10 do
		for j=1,10 do
			local n 	= (i-1)*10+j;
			local itembtn 	= getglobal("BackpackFramePackFrameItem"..n);
			itembtn:SetPoint("topleft", "BackpackFramePackFrame", "topleft", (j-1)*106+41, (i-1)*106+44);
			if n > 30 then
				local bkg = getglobal("BackpackFramePackFrameItem"..n.."BkgTexture");
				bkg:SetBlendAlpha(0.75);
			end
		end
	end

--	getglobal("BackpackFramePackFrameTestDesc"):SetText(GetS(280));
end

function PackFrame_OnShow()
	if ShortCut_SelectedIndex >= 0 then		--打开背包时，把选中的快捷栏工具隐藏
		local selbox = getglobal("ToolShortcut"..(ShortCut_SelectedIndex+1).."BoxTexture1");
		selbox:Hide()
		local uv = getglobal("ToolShortcut"..(ShortCut_SelectedIndex+1).."UVAnimationTex")
		uv:Hide();
	end
	SetGridEffectForNoviceGuide();
end

function PackFrameTidyBtn_OnClick()
	--CurMainPlayer:mergePack(BACKPACK_START_INDEX);
	CurMainPlayer:sortPack(BACKPACK_START_INDEX);
	PackFrame_UpdateAllGrids();

	--tips隐藏,选中取消
	local mItemTipsFrame = getglobal("MItemTipsFrame");	
	if mItemTipsFrame:IsShown() then
		mItemTipsFrame:Hide();
	end
	if selectBackpackGrid >= SHORTCUT_START_INDEX and selectBackpackGrid < SHORTCUT_START_INDEX+1000 then
		local index 		= selectBackpackGrid - SHORTCUT_START_INDEX + 1;
		local boxTexture = getglobal("ToolShortcut"..index.."Check");
		boxTexture:Hide();
	elseif selectBackpackGrid >= BACKPACK_START_INDEX and selectBackpackGrid < BACKPACK_START_INDEX + 1000 then
		local index 		= selectBackpackGrid - BACKPACK_START_INDEX + 1;
		local boxTexture 	= getglobal("BackpackFramePackFrameItem"..index.."BoxTexture");
		boxTexture:Hide();
	end

	selectBackpackGrid = -1;
end

function PackFrame_UpdateOneGrid(grid_index)
	ClientBackpack:getGridItem(grid_index);
	local n = grid_index+1;
	if grid_index >= BACKPACK_START_INDEX then
		n = n - BACKPACK_START_INDEX
	end	

	if n <= 30 then
		local icon = getglobal("BackpackFramePackFrameItem"..n.."Icon");
		local num = getglobal("BackpackFramePackFrameItem"..n.."Count");
		local durbar = getglobal("BackpackFramePackFrameItem"..n.."Duration");	

		UpdateItemIconCount(icon, num, durbar, grid_index);
	end
end

function PackFrame_UpdateAllGrids()
	for i=1, BACK_PACK_GRID_MAX do
		PackFrame_UpdateOneGrid(BACKPACK_START_INDEX+i-1)
	end
end

function PackFrame_OnEvent()
	local ge = GameEventQue:getCurEvent();

	if arg1 == "GE_BACKPACK_CHANGE" then
		local grid_index = ge.body.backpack.grid_index;
		if grid_index >= BACKPACK_START_INDEX and grid_index < BACKPACK_START_INDEX+1000 then
			PackFrame_UpdateOneGrid(grid_index);
		elseif grid_index < 0 then
			PackFrame_UpdateAllGrids();
		end
	end
end

function HidePackFrameAllItemBoxTexture()
	for i=1,BACK_PACK_GRID_MAX do
		local boxTexture = getglobal("BackpackFramePackFrameItem"..i.."BoxTexture");
		boxTexture:Hide(); 
	end
end

function PackFrame_OnHide()
	HidePackFrameAllItemBoxTexture();
	HideShortCutAllItemBoxTexture();
	selectBackpackGrid = -1;
	
	if ShortCut_SelectedIndex >= 0 then		--关闭背包时，把选中的快捷栏工具显示
		CurMainPlayer:setCurShortcut(ShortCut_SelectedIndex);		
		local selbox = getglobal("ToolShortcut"..(ShortCut_SelectedIndex+1).."BoxTexture1");
		selbox:Show()

		if CurWorld:getOWID() == NewbieWorldId then
			local taskId = AccountManager:getCurNoviceGuideTask();
			local itemId = ClientBackpack:getGridItem(ShortCut_SelectedIndex+SHORTCUT_START_INDEX);
			if taskId == 12 or taskId == 13 then
				local guideTipsFrame = getglobal("GuideTipsFrame");	
				if itemId == 800 then
					guideTipsFrame:Hide();
					HideAllFrame(nil, false);
					AccountManager:setNoviceGuideState("chooseCT", true);
					AccountManager:setCurNoviceGuideTask(13);
					ShowCurNoviceGuideTask();
				else
					guideTipsFrame:Hide();
					AccountManager:setNoviceGuideState("chooseCT", false);
					AccountManager:setCurNoviceGuideTask(12);
					ShowCurNoviceGuideTask();
				end
				SetGridEffectForNoviceGuide();
			elseif taskId == 17 or taskId == 18 then
				if itemId == 12502 then
					HideGuideFingerFrame();
					AccountManager:setNoviceGuideState("chooseBread", true);
					AccountManager:setCurNoviceGuideTask(18);
					ShowCurNoviceGuideTask();
				else	
					HideGuideFingerFrame();
					AccountManager:setNoviceGuideState("chooseBread", false);
					AccountManager:setCurNoviceGuideTask(17);
					ShowCurNoviceGuideTask();
				end
				SetGridEffectForNoviceGuide();
			end
		end
	end

	local mItemTipsFrame = getglobal("MItemTipsFrame");	
	if mItemTipsFrame:IsShown() then
		mItemTipsFrame:Hide();
	end

	if SwapBlinkBtnName ~= nil then
		local blinkTexture = getglobal(SwapBlinkBtnName.."Check");	
		blinkTexture:Hide();
		SwapBlinkBtnName = nil;
		SwapBlinkTime = 4;
	end
end

function GetPackFrameFristNullGridIndex()	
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
-------------------------------------------------------RoleFrame----------------------------------------------------------------------------------
local EquipViewCurActor = nil;

function RoleFrame_OnLoad()
	this:RegisterEvent("GE_BACKPACK_CHANGE");
	this:RegisterEvent("GE_BUFF_CHANGE")

	for i=1,5 do
		local equipGrid = getglobal("BackpackFrameRoleFrameEquipGrid" .. i);
		equipGrid:SetPoint("topleft", "BackpackFrameRoleFrame", "topleft", (i-1)*106+55, 48);
	end

	for i=1,8 do
		for j=1,5 do
			local equipItem = getglobal("EquipBoxItem"..((i-1)*5+j));
			equipItem:SetPoint("topleft", "EquipBoxPlane", "topleft", (j-1)*106, (i-1)*106);	
		end
	end
end

function AttachEquipActorView()
	local player = ClientCurGame:getMainPlayer();

	g_ShowAvatarSeat_Table.playUseSeatIndex = AccountManager:avatar_seat_current();
	if g_ShowAvatarSeat_Table.playUseSeatIndex and g_ShowAvatarSeat_Table.playUseSeatIndex > 0 then
		local seatID = g_ShowAvatarSeat_Table.playUseSeatIndex;
		player = UIActorBodyManager:getAvatarBody(seatID, false);
		SetDefaultAvatarModel(player);
		UpdateCanShowAvatarDef()
		local seatSkinDef = g_ShowAvatarSeat_Table.seatInfo[seatID].seatDef;

		for i = 1, 10 do
			if seatSkinDef and seatSkinDef.skin and seatSkinDef.skin[i] then
			 	if seatSkinDef.skin[i].cfg.ModelID <= 5 or seatSkinDef.skin[i].skin then
					if i == 2 then
						player:exchangePartFace(seatSkinDef.skin[i].cfg.ModelID, seatSkinDef.skin[i].cfg.Part, true);
					else
						player:addAvatarPartModel(seatSkinDef.skin[i].cfg.ModelID, seatSkinDef.skin[i].cfg.Part);
					end

					if seatSkinDef.skin[i].skin.Data and seatSkinDef.skin[i].skin.Data.DyeInfo and next(seatSkinDef.skin[i].skin.Data.DyeInfo) then
						for p, q in pairs(seatSkinDef.skin[i].skin.Data.DyeInfo) do
							local blockInfo = q;
							if #blockInfo == 4 then
								player:alterAvatarPartColor(blockInfo[2], 
															blockInfo[3],
															blockInfo[4],
															seatSkinDef.skin[i].cfg.Part,
															seatSkinDef.skin[i].cfg.ModelID,
															blockInfo[1]);
							end
						end
					end
				end
			end
		end	
	end

	if EquipViewCurActor ~= player then
		local modelView = getglobal("BackpackFrameRoleFrameEquipActorView");
		EquipViewCurActor = player
		player:attachUIModelView(modelView);
		local name = AccountManager:getNickName();
		local backpackFrameRoleFramePlayerNick = getglobal("BackpackFrameRoleFramePlayerNick");
		backpackFrameRoleFramePlayerNick:SetText(name);
	end
end

function UpdateRoleFrameArmorBar()
	local point = MainPlayerAttrib:getArmorPointLua(0);
--[[
	local r1, r2 = math.modf(point,1);
	r2 = r2>=0.5 and 1 or 0;
	point = r1 + r2;
]]
	local value = (point/20) > 1 and 1 or (point/20);
	
	local backpackFrameRoleFrameArmorBar = getglobal("BackpackFrameRoleFrameArmorBar");
	backpackFrameRoleFrameArmorBar:SetCurValue(point/20, false);

	local backpackFrameRoleFrameArmorTips = getglobal("BackpackFrameRoleFrameArmorTips");
	if backpackFrameRoleFrameArmorTips:IsShown() then
		UpdateArmorTips();
	end
end

function RoleFrameArmor1_OnClick()
	local backpackFrameRoleFrameArmorTips = getglobal("BackpackFrameRoleFrameArmorTips");
	if not backpackFrameRoleFrameArmorTips:IsShown() then
		backpackFrameRoleFrameArmorTips:Show();
		UpdateArmorTips()
	else
		backpackFrameRoleFrameArmorTips:Hide();
		local backpackFrameRoleFrameArmorTipsDesc = getglobal("BackpackFrameRoleFrameArmorTipsDesc");
		backpackFrameRoleFrameArmorTipsDesc:Clear();
	end
end

function UpdateArmorTips()
	local point = string.format("%.1f", MainPlayerAttrib:getArmorPointLua(0));
	local subInjury = 5*point;
	local text = GetS(441, point, subInjury).."\n\n";
	text = text..GetS(444).."\n"..GetS(445);

	getglobal("BackpackFrameRoleFrameArmorTipsDesc"):SetText(text, 255, 255, 255);
end

function ArmorTips_OnClick()
	getglobal("BackpackFrameRoleFrameArmorTips"):Hide();
	getglobal("BackpackFrameRoleFrameArmorTipsDesc"):Clear();
end

function ClearRoleFrameAllItem()
	for i=1,BACK_PACK_GRID_EQUIP_MAX do
		local equipItem = getglobal("EquipBoxItem" .. i);
		local icon = getglobal("EquipBoxItem"..i.."Icon");
		local num = getglobal("EquipBoxItem"..i.."Count");
		local durbar = getglobal("EquipBoxItem"..i.."Duration");
		icon:SetTextureHuires(ClientMgr:getNullItemIcon());
		num:SetText("");
		equipItem:SetClientID(0)
		durbar:Hide();
	end
end

function ClearRoleFrameOneItem(btnIndex)
	local equipItem = getglobal("EquipBoxItem" .. btnIndex);
	local icon = getglobal("EquipBoxItem"..btnIndex.."Icon");
	local num = getglobal("EquipBoxItem"..btnIndex.."Count");
	local durbar = getglobal("EquipBoxItem"..btnIndex.."Duration");
	icon:SetTextureHuires(ClientMgr:getNullItemIcon());
	num:SetText("");
	equipItem:SetClientID(0)
	durbar:Hide();
end

--[[
function RoleFrame_OnHide()
	if EquipViewCurActor ~= nil then
		EquipViewCurActor:detachUIModelView();
		EquipViewCurActor = nil;
	end

	local mItemTipsFrame = getglobal("MItemTipsFrame");
	if mItemTipsFrame:IsShown() then
		mItemTipsFrame:Hide();
	end

	SetRoleFrameBoxTexture(nil);
	local backpackFrameRoleFrameArmorTips = getglobal("BackpackFrameRoleFrameArmorTips");
	backpackFrameRoleFrameArmorTips:Hide();	
	
	if CurWorld:getOWID() == NewbieWorldId then
		local taskId = AccountManager:getCurNoviceGuideTask();
		if taskId > 21 and taskId < 24 then
			HideGuideFingerFrame();
			AccountManager:setNoviceGuideState("wearEP2", false);
			AccountManager:setNoviceGuideState("wearEP3", false);
			AccountManager:setNoviceGuideState("wearEP4", false);
			AccountManager:setCurNoviceGuideTask(21);
			ShowCurNoviceGuideTask();
		end
	end
end
]]
--初始化所有装备栏
function InitEquipAllGrid()
	for i=1, 5 do
		local grid_index = EQUIP_START_INDEX + i - 1;
		local iconbtn = getglobal("BackpackFrameRoleFrameEquipGrid"..i.."Icon");
		local numtext = getglobal("BackpackFrameRoleFrameEquipGrid"..i.."Count");
		local durbar = getglobal("BackpackFrameRoleFrameEquipGrid"..i.."Duration");

		UpdateItemIconCount(iconbtn, numtext, durbar, grid_index);	
	end
end

--更新一个装备栏
function RoleFrameEquip_UpdateOneGrid(grid_index)
	local n = grid_index + 1 - EQUIP_START_INDEX;
	local name = "BackpackFrameRoleFrameEquipGrid"..n;
	local iconbtn = getglobal(name.."Icon");

	local numtext = getglobal(name.."Count");
	local durbar = getglobal(name.."Duration");
	
	UpdateItemIconCount(iconbtn, numtext, durbar, grid_index);
end

function GetRoleFrameItemIndex(grid_index)
	local id = grid_index - BACKPACK_START_INDEX + 1;
	for i=1,BACK_PACK_GRID_EQUIP_MAX do									-- 物品替换，替换后的物品放在原来的格子上
		local equipItem = getglobal("EquipBoxItem" .. i);
		if equipItem:GetClientID() == id then
			return true,i;
		end
	end
	for i=1,BACK_PACK_GRID_EQUIP_MAX do									-- 找一个空的格子放这个物品
		local equipItem = getglobal("EquipBoxItem" .. i);
		if equipItem:GetClientID() < 1 then
			return false,i;
		end
	end
	return false,-1;
end

function RoleFrame_UpdateOneGrid(grid_index)
	local isExsit,n = GetRoleFrameItemIndex(grid_index);
	if n < 1 then return end

	local id = grid_index - BACKPACK_START_INDEX +1;

	local btn = getglobal("EquipBoxItem"..n);

	local icon = getglobal("EquipBoxItem"..n.."Icon");
	local num = getglobal("EquipBoxItem"..n.."Count");
	local durbar = getglobal("EquipBoxItem"..n.."Duration");

	if not IsEquip(grid_index) then
		if isExsit then
			icon:SetTextureHuires(ClientMgr:getNullItemIcon());
			num:SetText("");
			btn:SetClientID(0);
			durbar:Hide();
			return;
		else
			return;
		end
	end

	btn:SetClientID(id);						--标识这个装备在背包栏中的Index;
	UpdateItemIconCount(icon, num, durbar, grid_index);
end

--从背包物品栏中筛选出所有的装备更新到装备面板的物品栏中
function RoleFrame_UpdateAllGrids()
	for i=1,BACK_PACK_GRID_MAX do
		local grid_index = i + BACKPACK_START_INDEX - 1;
		if IsEquip(grid_index) then
			RoleFrame_UpdateOneGrid(grid_index);		
		end
	end

	for i=1,MAX_SHORTCUT do
		local grid_index = i + SHORTCUT_START_INDEX - 1;
		if IsEquip(grid_index) then
			RoleFrame_UpdateOneGrid(grid_index);		
		end
	end
end

function RoleFrame_OnEvent()
	local ge = GameEventQue:getCurEvent();

	if arg1 == "GE_BACKPACK_CHANGE" then
		local grid_index = ge.body.backpack.grid_index;

		if grid_index>=BACKPACK_START_INDEX and grid_index<BACKPACK_START_INDEX+1008 then
			RoleFrame_UpdateOneGrid(grid_index)
		end

		if grid_index >= EQUIP_START_INDEX and grid_index<EQUIP_START_INDEX+1000 then		--更新装备栏
			RoleFrameEquip_UpdateOneGrid(grid_index);
			UpdateRoleFrameArmorBar();
		end
	elseif arg1 == "GE_BUFF_CHANGE" then
		UpdateRoleFrameArmorBar();
	end
end

function EquipBoxItemPlace(grid_index)
	local equipSlot = ToolType2EquipSlot(ClientBackpack:getGridToolType(grid_index));
	if equipSlot > 0 then
		CurMainPlayer:swapItem(grid_index, equipSlot);
		SetRoleFrameBoxTexture(nil);

		if CurWorld:getOWID() == NewbieWorldId and AccountManager:getCurNoviceGuideTask() == 23 then
			HideGuideFingerFrame();
			AccountManager:setNoviceGuideState("wearEP4", true);
			AccountManager:setCurNoviceGuideTask(24);
			ShowCurNoviceGuideTask();
		end
	end
end

function RoleFrameEquipPlace(grid_index)
	local togrid_index = GetPackFrameFristNullGridIndex();
	if togrid_index ~= -1 then
		CurMainPlayer:swapItem(grid_index, togrid_index);
		SetRoleFrameBoxTexture(nil);
	end
end

function SetRoleFrameBoxTexture(btnName)
	for i=1,BACK_PACK_GRID_EQUIP_MAX do
		local boxTexture = getglobal("EquipBoxItem"..i.."BoxTexture");
		boxTexture:Hide();
	end

	for i=1, 5 do
		local boxTexture = getglobal("BackpackFrameRoleFrameEquipGrid"..i.."BoxTexture");
		boxTexture:Hide();
	end

	if btnName ~= nil then
		local boxTexture = getglobal(btnName.."BoxTexture");
		boxTexture:Show();
	end
end

function RoleFrameArmorBar_OnShow()
end

--[[
ROTATE_ACTOR_SPEED = 180.0
function RoleFrameLeftBtn_OnMouseDown()
	local modelView = getglobal("BackpackFrameRoleFrameEquipActorView");
	modelView:setRotateSpeed(ROTATE_ACTOR_SPEED);
end

function RoleFrameLeftBtn_OnMouseUp()
	local modelView = getglobal("BackpackFrameRoleFrameEquipActorView");
	modelView:setRotateSpeed(0);
end

function RoleFrameRightBtn_OnMouseDown()
	local modelView = getglobal("BackpackFrameRoleFrameEquipActorView");
	modelView:setRotateSpeed(-ROTATE_ACTOR_SPEED);
end

function RoleFrameRightBtn_OnMouseUp()
	local modelView = getglobal("BackpackFrameRoleFrameEquipActorView");
	modelView:setRotateSpeed(0);
end
--]]
---------------------------------------------MakeFrame--------------------------------------------------------------------------------
local Making = false;
local IsMakeLongPress = false;	--标记制作按钮为长按按钮状态
function MakeFrame_OnLoad()
	this:RegisterEvent("GE_BACKPACK_CHANGE");

	--for i=1,20 do
		--for j=1,5 do
			--local item = getglobal("MiniProductBoxItem"..((i-1)*5+j));
			--item:SetPoint("topleft", "MiniProductBoxPlane", "topleft", (j-1)*106, (i-1)*106);	
		--end
	--end


	for i=1,20 do
		for j=1,6 do		
			if (i-1)*6+j <= 100 then		
				local item = getglobal("MiniProductBoxItem"..((i-1)*6+j));
				item:SetPoint("topleft", "MiniProductBoxPlane", "topleft", (j-1)*82, (i-1)*82);	
			end			
		end
	end	
	
	local leftTips = getglobal("BackpackFrameMakeFrameLeftTips");
	local rightTips = getglobal("BackpackFrameMakeFrameRightTips");
	leftTips:SetText(GetS(3007));	--StringDef当前材料可制作：
--	rightTips:SetText(GetS(3008));	--StringDef物品
end

function MakeFrame_OnShow()
	selectProductId = 0
	productSortId = 0;

	ClientBackpack:updateProductContainer(PRODUCT_LIST_TWO_INDEX);
	MakeFrame_UpdateAllGrid();

	if CurWorld:getOWID() == NewbieWorldId and AccountManager:getCurNoviceGuideTask() == 9 then
		HideGuideFingerFrame();
		AccountManager:setNoviceGuideState("chooseBPmake", true);
		AccountManager:setCurNoviceGuideTask(10);
		ShowCurNoviceGuideTask();
	end 
	
	if not getglobal("BackpackFrameMakeFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end
end

function MakeFrame_UpdateAllGrid(index)
	for i=1,MINI_PRODUCT_GRID_MAX do	
		local icon 	= getglobal("MiniProductBoxItem"..i.."Icon");
		local num 	= getglobal("MiniProductBoxItem"..i.."Count");
		local durbar 	= getglobal("MiniProductBoxItem"..i.."Duration");
		local lack 	= getglobal("MiniProductBoxItem"..i.."Lack");
		local grid_index = i + PRODUCT_LIST_TWO_INDEX - 1;
		local id = ClientBackpack:getGridItem(grid_index);
		UpdateCratingItemIconCount(icon, num, durbar, grid_index, lack);
	end
	--and index == -1
	if true then		-- index为-1的时候，表示制作要消耗的材料已经消耗了，这个时候更新面板
		local grid_index = CheckProductId(selectProductId, productSortId)
		local enough = 0;
		if grid_index > 0 then		--制作物列表里还有这个物品
			local btnName = GetCurProductIdGridName(grid_index);
			SetOnclikItemBoxTexture( btnName );
			enough = ClientBackpack:getGridEnough(grid_index);
		else				
			HideMakeFrameAllItemBoxTexture();
			selectProductId = 0;
			productSortId = 0;
		end
		local num = ClientBackpack:updateCraftContainer(productSortId, MINICRAFT_START_INDEX, enough);

		UpdateMakeFrameRight(grid_index, num);
		Making = false;
	end
end

function GetCurProductIdGridName(index)
	for i=1,MINI_PRODUCT_GRID_MAX do
		local grid_index = PRODUCT_LIST_TWO_INDEX + i - 1;
		if index == grid_index then
			local btn = getglobal("MiniProductBoxItem"..i);
			return btn:GetName();
		end	
	end
	return "";
end

function CheckProductId(productId, sortId)
	for i=1,MINI_PRODUCT_GRID_MAX do
		local grid_index = PRODUCT_LIST_TWO_INDEX + i - 1;
		if ClientBackpack:getGridItem(grid_index) ~= 0 and ClientBackpack:getGridItem(grid_index) == productId then
			if sortId <= 0 then
				return grid_index;
			elseif ClientBackpack:getGridSortId(grid_index) then
				return grid_index;
			end
		end	
	end
	return -1;
end

function MakeFrame_OnEvent()
	local ge = GameEventQue:getCurEvent();
	local index = ge.body.backpack.grid_index;

	if arg1 == "GE_BACKPACK_CHANGE" then
		local canMakeCT = false;
		if CurWorld:getOWID() == NewbieWorldId and AccountManager:getCurNoviceGuideTask() == 10 then
			local indexCT = CheckProductId(800, 0);
			if indexCT > 0 then
				if ClientBackpack:getGridEnough(indexCT) == 0 then
					canMakeCT = false;
				else
					canMakeCT = true;
				end
			else
				canMakeCT = false;
			end
		end

		local backpackFrameMakeFrame = getglobal("BackpackFrameMakeFrame");
		if not backpackFrameMakeFrame:IsShown() then return; end
		ClientBackpack:updateProductContainer(PRODUCT_LIST_TWO_INDEX);	
		
		MakeFrame_UpdateAllGrid(index);
		--更新合成制作台的新手引导
		if CurWorld:getOWID() == NewbieWorldId and AccountManager:getCurNoviceGuideTask() == 10 then
			UpdateNoviceForMakeCT(canMakeCT);
		end		
	end
end

function HideMakeFrameAllItemBoxTexture()
	for i=1,MINI_PRODUCT_GRID_MAX do
		local boxTexture = getglobal("MiniProductBoxItem"..i.."BoxTexture");
		boxTexture:Hide(); 
	end
end

function UpdateMakeFrameAllStuffGrid(stuffNum)
	local icon 	= getglobal("BackpackFrameMakeFrameMakeResultIcon");
	local num 	= getglobal("BackpackFrameMakeFrameMakeResultCount");
	local durbar 	= getglobal("BackpackFrameMakeFrameMakeResultDuration");
	local lack 	= getglobal("BackpackFrameMakeFrameMakeResultLack");
	local name 	= getglobal("BackpackFrameMakeFrameMakeResultName");
	local desc 	= getglobal("BackpackFrameMakeFrameMakeResultDesc");
	local grid_index = MINICRAFT_START_INDEX + MINICRAFT_GRID_MAX - 1;
	local id = ClientBackpack:getGridItem(grid_index);
	UpdateCratingItemIconCount(icon, num, durbar, grid_index, lack, name, desc);

	if id ~= 0 then
		local backpackFrameMakeFrameMakeBtnNormal 	= getglobal("BackpackFrameMakeFrameMakeBtnNormal");
		if ClientBackpack:getGridEnough(grid_index) == -1 then
			backpackFrameMakeFrameMakeBtnNormal:SetGray(true);
		else
			backpackFrameMakeFrameMakeBtnNormal:SetGray(false);
		end
	end

	if stuffNum > 0 then
		getglobal("BackpackFrameMakeFrameRightTips"):SetText(GetS(3972, stuffNum), 98, 65, 48);
	else
		getglobal("BackpackFrameMakeFrameRightTips"):SetText("", 98, 65, 48);
	end

	for i=1,MINICRAFT_GRID_MAX-1 do
		icon 	= getglobal("BackpackFrameMakeFrameStuffGrid"..i.."Icon");
		num 	= getglobal("BackpackFrameMakeFrameStuffGrid"..i.."Count1");
		durbar 	= getglobal("BackpackFrameMakeFrameStuffGrid"..i.."Duration");
		lack	= getglobal("BackpackFrameMakeFrameStuffGrid"..i.."Lack");
		name	= getglobal("BackpackFrameMakeFrameStuffGrid"..i.."Name");
		desc	= getglobal("BackpackFrameMakeFrameStuffGrid"..i.."Desc");
		grid_index = MINICRAFT_START_INDEX + i - 1;
		id = ClientBackpack:getGridItem(grid_index);			
		UpdateCratingItemIconCount(icon, num, durbar, grid_index, lack, name, desc);
	end	
end

function UpdateProductTips(grid_index)	
	local backpackFrameMakeFrameName 	= getglobal("BackpackFrameMakeFrameName");
	local backpackFrameMakeFrameItemDesc 	= getglobal("BackpackFrameMakeFrameItemDesc");
	if grid_index < 0 or ClientBackpack:getGridItem(grid_index) <= 0 then		
		backpackFrameMakeFrameName:SetText("");
		backpackFrameMakeFrameItemDesc:Clear();
	else
		local name 	= ClientBackpack:getGridItemName(grid_index);
		local itemId 	= ClientBackpack:getGridItem(grid_index);
		local itemDef 	= DefMgr:getItemDef(itemId)
		if itemDef ~= nil then
		--	backpackFrameMakeFrameName:SetText(name);
		--	backpackFrameMakeFrameItemDesc:SetText(itemDef.Desc, 118, 67, 0);
		end
	end	
end

function UpdateMakeFrameRight(grid_index, stuffNum)
	UpdateMakeFrameAllStuffGrid(stuffNum);
	UpdateProductTips(grid_index);
end

function MakeFrame_OnHide()
	HideMakeFrameAllItemBoxTexture();
	ClientBackpack:updateCraftContainer(0, MINICRAFT_START_INDEX, 1);		--关闭的时候传ID为零，清除craftContainer里的内容
	UpdateMakeFrameAllStuffGrid(0);

	local backpackFrameMakeFrameName 	= getglobal("BackpackFrameMakeFrameName");
	backpackFrameMakeFrameName:SetText("");
	local backpackFrameMakeFrameItemDesc 	= getglobal("BackpackFrameMakeFrameItemDesc");
	backpackFrameMakeFrameItemDesc:Clear();

	local mItemTipsFrame 	= getglobal("MItemTipsFrame");
	if mItemTipsFrame:IsShown() then
		mItemTipsFrame:Hide();
	end

	if CurWorld:getOWID() == NewbieWorldId and AccountManager:getCurNoviceGuideTask() == 10 then
		HideGuideFingerFrame();
		AccountManager:setNoviceGuideState("chooseBPmake", false);
		AccountManager:setCurNoviceGuideTask(9);
		ShowCurNoviceGuideTask();
	end
	
	if not getglobal("BackpackFrameMakeFrame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end
end

function CheckIsLackItem()
	for i=1,MINICRAFT_GRID_MAX - 1 do
		local grid_index = MINICRAFT_START_INDEX + i - 1;
		if ClientBackpack:getGridEnough(grid_index) == -1 then
			local name = ClientBackpack:getGridItemName(grid_index)
			return true,name;
		end	
	end
	return false,"";
end

local frontTime = 0;
function PackFrameMakeBtn_OnMouseDownUpdate()		
	if arg1 - frontTime > 0.01 then  	--长按0.01秒制作一次
		frontTime = arg1;
		IsMakeLongPress = true;
		MakeProduct();
	end
end

function PackFrameMakeBtn_OnClick()
	frontTime = 0;
	if IsMakeLongPress then
		IsMakeLongPress = false;
		return;
	end
	MakeProduct()
end

function MakeProduct()
	if Making then return; end

	local mItemTipsFrame 	= getglobal("MItemTipsFrame");
	if mItemTipsFrame:IsShown() then
		mItemTipsFrame:Hide();
	end

--	Making = true;
	local grid_index = CheckProductId(selectProductId, productSortId);
	if grid_index < 0 then
		ShowGameTips(GetS(35), 3);
		Making = false;
		return;
	end

	local result_index = getglobal("BackpackFrameMakeFrameMakeResult"):GetClientID() - 1;
	if ClientBackpack:getGridItem(grid_index) > 0 then
		local isLack,itemName = CheckIsLackItem();
		if isLack then
			local text = GetS(61, itemName);
			ShowGameTips(text, 2);
			Making = false;
			ClientMgr:playSound3D("sounds/ui/info/crafting_error.ogg", 1);
		else
			local num = ClientBackpack:getCurCraftIdsNum()
			for i=1, num do
				local id = ClientBackpack:getCurCraftId(i-1);
				local def = DefMgr:getCraftingDef(id)
				local itemDef = DefMgr:getItemDef(def.ResultID);
				if def and itemDef then
					CurMainPlayer:craftItem(id);
					local text = GetS(62, itemDef.Name, def.ResultCount);
					ShowGameTips(text, 1);
				end
			end	
			CurMainPlayer:craftItem(productSortId);				
			itemName = ClientBackpack:getGridItemName(result_index);
			local itemNum = ClientBackpack:getGridNum(result_index);
			local text = GetS(62, itemName, itemNum);
			ShowGameTips(text, 1);

			local effect = getglobal("BackpackFrameMakeFrameEffect");
			effect:SetUVAnimation(100, false);
			ClientMgr:playSound3D("sounds/ui/info/crafting_success.ogg", 1);

			--新手引导合成制作台
			if CurWorld:getOWID() == NewbieWorldId and AccountManager:getCurNoviceGuideTask() == 10 then
				if ClientBackpack:getGridItem(grid_index) == 800 then
					AddGuideTaskCurNum(8, 1);
					HideGuideFingerFrame();
					AccountManager:setNoviceGuideState("makeCT", true);
					AccountManager:setCurNoviceGuideTask(11);
					ShowCurNoviceGuideTask();
				end			
			end				
		end
	end
end

function UpdateNoviceForMakeCT(canMakeCT)
	local grid_index = CheckProductId(800, 0);
	if grid_index > 0 then
		if ClientBackpack:getGridEnough(grid_index) == 0 then
			if canMakeCT then
				HideGuideFingerFrame();
				SetGuideTipsInfo(-260, 65, 1, GetS(300));
			end
		else
			if not canMakeCT then
				HideGuideFingerFrame();
				SetGuideTipsInfo(-260, 30, 1, GetS(301), 9);
				local index = grid_index+1-PRODUCT_LIST_TWO_INDEX;
				local indexX = index - math.floor((index-1)/5)*5;
				local indexY = math.floor((index-1)/5);
				x = 200 + (indexX-1)*106;
				y = 150 + indexY*106;	
				SetGuideFingerInfo(x, y, 0, 5, true, 100);
			end
		end
	else
		if canMakeCT then
			HideGuideFingerFrame();
			SetGuideTipsInfo(-260, 65, 1, GetS(300));
		end
	end				
end

--------------------------------------------------------------------创造模式背包---------------------------------------------------------------------------------------------
CREATE_BACKPACK_MAX = 720;
t_CreateNewItemTag = {};		--新建物品显示红点
local CurSelectCreateType = 1;		--当前选择的创造模式的背包类型，
local t_createBackpackLabelInfo = 
	{
		{ name="CreateBackpackFrameCommonBtn", nameId=3527, uvname="juese_zawu", loadindex=1},
		{ name="CreateBackpackFrameCeshiBtn", nameId=20502, uvname="juese_ceshi", loadindex=1},
		{ name="CreateBackpackFrameCropBtn", nameId=3525, uvname="juese_zhuowu", loadindex=1},
		{ name="CreateBackpackFrameMachineBtn", nameId=3526, uvname="juese_gongju", loadindex=1},
		{ name="CreateBackpackFrameMineralBtn", nameId=3528, uvname="juese_fangkuai", loadindex=1 },
		{ name="CreateBackpackFrameEditBtn", nameId=3529, uvname="juese_bianji", loadindex=1},
	}

local t_CreateBackpackDef = nil;
local CreateBackpackIndex=1;

function InitGodModeItemIconLoadState()
	for k, v in pairs(t_createBackpackLabelInfo) do
		v.loadindex = 1;
	end
end

function CreateBackpackFrame_OnLoad()
	for i=1, CREATE_BACKPACK_MAX/12 do
		for j=1, 12 do  
			local createItem = getglobal("CreateBoxItem"..((i-1)*12+j));
			createItem:SetPoint("topleft", "CreateBoxPlane", "topleft", (j-1)*85, (i-1)*85);
		end
	end

	for i=1, MAX_SHORTCUT do
		local grid = getglobal("CreateBackpackFrameShortcutGrid"..i);
		grid:SetPoint("left", "CreateBackpackFrameShortcut", "left", (i-1)*99+38, 0);
	end

	this:setUpdateTime(0.05);
end

function CreateBackpackFrame_OnUpdate()
	if CreateBackpackIndex > 0 then
		UpdateCreateItem();
	end
end

function LoadCreateBackpackDef()
	t_CreateBackpackDef = {};

	local n = DefMgr:getItemNum();

	local createType = CurSelectCreateType;
	if type then
		createType = type;
	end

	for i=1, n do
		local itemDef = DefMgr:getItemDef(i-1);
		
		if itemDef and itemDef.CreateType > 0 then --and (itemDef.CondUnlcokType == 0 or CurWorld:isUnlockItem(itemDef.CondUnlcokType))
			if t_CreateBackpackDef[itemDef.CreateType] == nil then t_CreateBackpackDef[itemDef.CreateType] = {} end

			table.insert(t_CreateBackpackDef[itemDef.CreateType], itemDef);
		end
	end

	for k, v in pairs(t_CreateBackpackDef) do
		if #(v) > 1 then
			table.sort(v,
				 function(a,b)
					if a.SortId == b.SortId then
						return a.ID < b.ID;
					else
				 		return a.SortId < b.SortId 
					end
				 end
				);
		end
	end

	print("kekeke LoadCreateBackpackDef");
	var_dump(t_CreateBackpackDef);
end

function CreateBackpackFrame_OnShow()
	HideAllFrame("CreateBackpackFrame", true);
	CreateBackpackFrameCropBtn_OnClick();
	local createBackpackFrameCropBtn 	= getglobal("CreateBackpackFrameCropBtn");
	CreateBackpackIndex = 1;
	createBackpackFrameCropBtn:Checked();
	SetCreateShortcutCheckGrid(nil);
	UpdateCreateItem();
	SetEditTabRedTag()
	UpdateCreateBackpackFrameShortcutAllGrid();
	if CurWorld:isGameMakerMode() and (AccountManager:getMultiPlayer() == 0 or IsRoomOwner())then
		getglobal("CreateBackpackFrameEditBtn"):Show();
	else
		getglobal("CreateBackpackFrameEditBtn"):Hide();
	end
	if not getglobal("CreateBackpackFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end
end

function UpdateCreateBackpackFrameShortcutAllGrid()
	for i=1, MAX_SHORTCUT do
		UpdateCreateBackpackFrameShortcutOneGrid(SHORTCUT_START_INDEX+i-1)
	end
end

function UpdateCreateBackpackFrameShortcutOneGrid(grid_index)
	local idx = grid_index + 1 - SHORTCUT_START_INDEX;
	if idx > 0 and idx <= 8 then 
		local icon = getglobal("CreateBackpackFrameShortcutGrid"..idx.."Icon");
		local num = getglobal("CreateBackpackFrameShortcutGrid"..idx.."Count");	
		local durBkg = getglobal("CreateBackpackFrameShortcutGrid"..idx.."DurBkg");
		local dur = getglobal("CreateBackpackFrameShortcutGrid"..idx.."Duration");

		UpdateGridContent(icon, num, durBkg, dur, grid_index);

		local ban = getglobal("CreateBackpackFrameShortcutGrid"..idx.."Ban");
		CheckItemIsBan(grid_index, ban, icon);
	end
end

function GetItemDefTable2CreateType(type)
	local createType = CurSelectCreateType;
	if type then
		createType = type;
	end

	if t_CreateBackpackDef == nil then
		print('kekeke t_CreateBackpackDef is nil');
		LoadCreateBackpackDef();
	end
	
	print('kekeke GetItemDefTable2CreateType', createType);
	var_dump(t_CreateBackpackDef[createType]);
	return t_CreateBackpackDef[createType];

	--[[
	local t_itemDef = {};
	local n = DefMgr:getItemNum();

	local createType = CurSelectCreateType;
	if type then
		createType = type;
	end
	for i=1, n do
		local itemDef = DefMgr:getItemDef(i-1);
		if itemDef ~= nil and itemDef.CreateType == createType 
		   and (itemDef.CondUnlcokType == 0 or CurWorld:isUnlockItem(itemDef.CondUnlcokType)) then 
			table.insert(t_itemDef, itemDef);
		end
	end

	if #(t_itemDef) > 1 then
		table.sort(t_itemDef,
			 function(a,b)
				if a.SortId == b.SortId then
					return a.ID < b.ID;
				else
			 		return a.SortId < b.SortId 
				end
			 end
			);
	end

	return t_itemDef;
	]]
end

function InCreateNewItemTag(key)
	for i=1, #(t_CreateNewItemTag) do
		if t_CreateNewItemTag[i] == key then
			return true;
		end
	end

	return false;
end

function RemoveCreateNewItemTag(key)
	for i=1, #(t_CreateNewItemTag) do
		if t_CreateNewItemTag[i] == key then
			table.remove(t_CreateNewItemTag, i);
			return;
		end
	end
end

function SetEditTabRedTag()
	local hasNew = false;
	local t_itemDef = GetItemDefTable2CreateType(5);
	for i=1, #(t_itemDef) do
		if t_itemDef[i].CopyID > 0 then
			hasNew = true;
			break;
		end
	end

	if hasNew and not InCreateNewItemTag("edittab") and not AccountManager:getNoviceGuideState("guideedittab") then
		table.insert(t_CreateNewItemTag, "edittab");
		getglobal("CreateBackpackFrameEditBtnRedTag"):Show();
	else
		getglobal("CreateBackpackFrameEditBtnRedTag"):Hide();
	end
end

function UpdateCreateItem()
	local t_itemDef = GetItemDefTable2CreateType();
	if t_itemDef == nil then return end

	print('kekeke', t_createBackpackLabelInfo[CurSelectCreateType].loadindex);
	for i=CreateBackpackIndex, CREATE_BACKPACK_MAX do
		local createItem = getglobal("CreateBoxItem"..i);
		local isload = true;
		if t_createBackpackLabelInfo[CurSelectCreateType].loadindex > 0 and i >= t_createBackpackLabelInfo[CurSelectCreateType].loadindex + 12 then
			isload = false;
		end
		if i <= #(t_itemDef) and isload then
			createItem:Show();
			local itemIcon 	= getglobal("CreateBoxItem"..i.."Icon");
			SetItemIcon(itemIcon, t_itemDef[i].ID);

			itemIcon:SetGray(false);
			createItem:SetClientID(t_itemDef[i].ID);			--记录下物品的ID

			local unlock = getglobal("CreateBoxItem"..i.."Unlock");
			if t_itemDef[i].UnlockFlag > 0 then			--需解锁的物品
				if AccountManager:getAccountData():isItemUnlock(t_itemDef[i].UnlockFlag) then  --已经解锁
					unlock:Hide();
				else
					itemIcon:SetGray(true);

					unlock:Show();
					local proBkg 	= getglobal(unlock:GetName().."ProBkg");
					local pro 	= getglobal(unlock:GetName().."Pro");
					local lock 	= getglobal(unlock:GetName().."Lock");
					local count 	= getglobal(unlock:GetName().."Count");
					local hasNum = AccountManager:getAccountData():getAccountItemNum(t_itemDef[i].InvolvedID);
					if hasNum > 0 then
						local needNum = t_itemDef[i].ChipNum;
						local radio = hasNum/needNum;
						if hasNum > needNum then
							radio = 1.0;
						end
						
						pro:ChangeTexUVWidth(75*radio);
						pro:SetSize(75*radio, 18);

						lock:Hide();
						proBkg:Show();
						pro:Show();

						local text = hasNum.."/"..needNum;
						count:SetText(text);
					else
						proBkg:Hide();
						pro:Hide();
						lock:Hide();
						count:SetText("");
					end
				end			
			else
				unlock:Hide();
			end

			if t_itemDef[i].ID > 0 then
				local ban = getglobal("CreateBoxItem"..i.."Ban");
				if t_itemDef[i].ID == 11055 then
					local debug = 0;
				end
				if PermitsMgr:isItemBan(t_itemDef[i].ID)  and AccountManager:getMultiPlayer() > 0 then
					ban:Show();
					itemIcon:SetGray(true);
				else
					ban:Hide();
				end
			end

			if t_itemDef[i].CopyID > 0 and not InCreateNewItemTag(t_itemDef[i].ID) and not AccountManager:getNoviceGuideState("guidenewitem")then
				table.insert(t_CreateNewItemTag, t_itemDef[i].ID);
				getglobal("CreateBoxItem"..i.."RedTag"):Show();
			else
				getglobal("CreateBoxItem"..i.."RedTag"):Hide();
			end
		else			
			createItem:Hide();
		end
	end

	if t_createBackpackLabelInfo[CurSelectCreateType].loadindex > 0 then
		CreateBackpackIndex = t_createBackpackLabelInfo[CurSelectCreateType].loadindex + 12;
		t_createBackpackLabelInfo[CurSelectCreateType].loadindex = CreateBackpackIndex;
		if CreateBackpackIndex > #(t_itemDef) then
			CreateBackpackIndex = 0;
			t_createBackpackLabelInfo[CurSelectCreateType].loadindex = 0;
		end
	else
		CreateBackpackIndex = 0;
	end

	local n = math.ceil(#(t_itemDef) / 12);
	local plane 	= getglobal("CreateBoxPlane");
	if n >= 5 then 
		plane:SetSize(1045, n*85);
	else
		plane:SetSize(1045, 460);
	end
end

function UpdateCreateItem2UnLock(itemId)
	local itemDef = DefMgr:getItemDef(itemId);
	if itemDef == nil then return end

	for i=1, CREATE_BACKPACK_MAX do
		local createItem = getglobal("CreateBoxItem"..i);
		if itemId == createItem:GetClientID() then
			local itemIcon 	= getglobal("CreateBoxItem"..i.."Icon");
			itemIcon:SetGray(false);
			local unlock = getglobal("CreateBoxItem"..i.."Unlock");
			if itemDef.UnlockFlag > 0 then			--需解锁的物品
				if AccountManager:getAccountData():isItemUnlock(itemDef.UnlockFlag) then  --已经解锁
					unlock:Hide();
				else
					itemIcon:SetGray(true);

					unlock:Show();
					local proBkg 	= getglobal(unlock:GetName().."ProBkg");
					local pro 	= getglobal(unlock:GetName().."Pro");
					local lock 	= getglobal(unlock:GetName().."Lock");
					local count 	= getglobal(unlock:GetName().."Count");
					local hasNum = AccountManager:getAccountData():getAccountItemNum(itemDef.InvolvedID);
					if hasNum > 0 then
						local needNum = itemDef.ChipNum;
						local radio = hasNum/needNum;
						if hasNum > needNum then
							radio = 1.0;
						end

						pro:ChangeTexUVWidth(75*radio);
						pro:SetSize(75*radio, 18);

						lock:Hide();
						proBkg:Show();
						pro:Show();

						local text = hasNum.."/"..needNum;
						count:SetText(text);
					else
						proBkg:Hide();
						pro:Hide();
						lock:Show();
						count:SetText("");
					end
				end			
			else
				unlock:Hide();
			end
		end
	end		
end

function UpdateCreateBackpackLabelBtnState(btnName)
	local createBox 	= getglobal("CreateBox");
	createBox:resetOffsetPos();
	for i=1, #(t_createBackpackLabelInfo) do
		local info = t_createBackpackLabelInfo[i];
		local btn = getglobal(info.name);
		btn:SetChecked(false);
		local nameFont = getglobal(info.name.."Name");		
		if info.name == btnName then
			btn:Disable();
			nameFont:SetTextColor(98, 65, 48);
			nameFont:SetShadowColor(0, 0, 0);
			
			getglobal("CreateBackpackFrameTitle"):SetText(GetS(info.nameId));
			getglobal("CreateBackpackFrameTitleIcon"):SetTexUV(info.uvname);
		else
			btn:Enable();
			nameFont:SetTextColor(205, 174, 129);
			nameFont:SetShadowColor(98, 65, 48);
		end
	end

	if getglobal("MItemTipsFrame"):IsShown() then
		getglobal("MItemTipsFrame"):Hide();
	end
end

function HideCreateBoxItemBoxTexture(gridName)
	for i=1, CREATE_BACKPACK_MAX do 
		local boxTexture = getglobal("CreateBoxItem"..i.."Check");
		boxTexture:Hide();
	end
	selectCreateItemId = -1;

	if gridName ~= nil then
		local check = getglobal(gridName.."Check");
		check:Show();
	end
end

function SetCreateShortcutCheckGrid(gridName)
	for i=1, MAX_SHORTCUT do
		local check = getglobal("CreateBackpackFrameShortcutGrid"..i.."Check");
		check:Hide();
	end

	if gridName ~= nil then
		local check = getglobal(gridName.."Check");
		check:Show();
	end
end

function CreateBackpackFrame_OnHide()
	UIEndDrag("MousePickItem");
	ShowMainFrame();
	if not getglobal("CreateBackpackFrame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end
	if getglobal("MItemTipsFrame"):IsShown() then
		getglobal("MItemTipsFrame"):Hide();
	end
end

function CreateBackpackFrame_OnMouseDown()
	UIEndDrag("MousePickItem");
end

function CreateBackpackFrameCloseBtn_OnClick()
	getglobal("CreateBackpackFrame"):Hide();
end

function CreateBackpackFrameStashBtn_OnClick()
	CreateBackpackFrameCloseBtn_OnClick();
	getglobal("NewStoreFrame"):Show();
	--StoreFrameStashBtn_OnClick();
	--LLDO:新商城
	NewStoreFrameStashBtn_OnClick();
end

function CreateBackpackFrameCropBtn_OnClick()
	HideCreateBoxItemBoxTexture();
	UpdateCreateBackpackLabelBtnState("CreateBackpackFrameCropBtn");
	CurSelectCreateType = 1;
	CreateBackpackIndex = 1; 
	UpdateCreateItem();
end

function CreateBackpackFrameMachineBtn_OnClick()
	HideCreateBoxItemBoxTexture();
	UpdateCreateBackpackLabelBtnState("CreateBackpackFrameMachineBtn");
	CurSelectCreateType = 2;
	CreateBackpackIndex = 1;
	UpdateCreateItem();
end

function CreateBackpackFrameCommonBtn_OnClick()
	HideCreateBoxItemBoxTexture();
	UpdateCreateBackpackLabelBtnState("CreateBackpackFrameCommonBtn");
	CurSelectCreateType = 3;
	CreateBackpackIndex = 1;
	UpdateCreateItem();
end

function CreateBackpackFrameMineralBtn_OnClick()
	HideCreateBoxItemBoxTexture();
	UpdateCreateBackpackLabelBtnState("CreateBackpackFrameMineralBtn");
	CurSelectCreateType = 4;
	CreateBackpackIndex = 1;
	UpdateCreateItem();
end

function CreateBackpackFrameEditBtn_OnClick()
	HideCreateBoxItemBoxTexture();
	UpdateCreateBackpackLabelBtnState("CreateBackpackFrameEditBtn");
	CurSelectCreateType = 5;
	CreateBackpackIndex = 1;
	UpdateCreateItem();
	RemoveCreateNewItemTag("edittab");
	if not AccountManager:getNoviceGuideState("guideedittab") then
		AccountManager:setNoviceGuideState("guideedittab", true);
	end
	getglobal(this:GetName().."RedTag"):Hide();
end

function CreateBackpackFrameCeshiBtn_OnClick()
	HideCreateBoxItemBoxTexture();
	UpdateCreateBackpackLabelBtnState("CreateBackpackFrameCeshiBtn");
	CurSelectCreateType = 6;
	CreateBackpackIndex = 1;
	UpdateCreateItem();
end

function GetShortcutItem(itemId)
	for i=1, MAX_SHORTCUT do
		local grid_index 	= SHORTCUT_START_INDEX + i - 1;
		local shortcutItemId	= ClientBackpack:getGridItem(grid_index);
		if itemId == shortcutItemId then
			CurMainPlayer:setCurShortcut(i-1);
			local btn = getglobal("CreateBackpackFrameShortcutGrid"..i);
			return btn:GetName();
		end 
	end
	return nil;
end
