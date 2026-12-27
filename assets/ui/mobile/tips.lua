
--type1 点击有详细的tips type2仅仅显示文字
function TipsFrame_OnLoad()
	this:setUpdateTime(0.05);
end

function TipsFrame_OnShow()
	getglobal("TipsFrameType1Font"):SetBlendAlpha(1.0);
	getglobal("TipsFrameType2Font"):SetBlendAlpha(1.0);
	getglobal("TipsFrameBkg"):SetBlendAlpha(1.0);
	getglobal("TipsFrameType1Search"):SetBlendAlpha(1.0);
end

local alpha = 1.0;
function TipsFrame_OnUpdate()
	tipsDisplayTime = tipsDisplayTime - arg1
	if tipsDisplayTime <= 0 then	
		alpha = alpha - 0.1;
		if alpha < 0 then
			alpha = 0;
		end	
		if getglobal("TipsFrameType1"):IsShown() then		
			getglobal("TipsFrameType1Font"):SetBlendAlpha(alpha);
			getglobal("TipsFrameType1Search"):SetBlendAlpha(alpha);
		elseif getglobal("TipsFrameType2"):IsShown() then
			getglobal("TipsFrameType2Font"):SetBlendAlpha(alpha);
		end

		getglobal("TipsFrameBkg"):SetBlendAlpha(alpha);
		
		if alpha == 0 then
			alpha = 1.0;
			this:Hide();			
		end
	end
end

function TipsFrameType1_OnClick()
	IsLongPressTips = false;
	if tipsGridIndex >= SHORTCUT_START_INDEX and tipsGridIndex < tipsGridIndex+1000 then
		local i = tipsGridIndex - SHORTCUT_START_INDEX + 1;
		btnName = "ToolShortcut"..i;
		getglobal("MItemTipsFrame"):SetClientString(btnName);
	end
	UpdateMItemTipsFrameInfo();
end

function TipsFrameType2_OnClick()
	--设置彩蛋、彩蛋枪颜色
	if ClientCurGame:isInGame() and ClientMgr:isMobile() then
        local itemid = CurMainPlayer:getCurToolID()
        if itemid == ITEM_COLORED_GUN or itemid == ITEM_COLORED_EGG or itemid == ITEM_COLORED_EGG_SMALL then
            if CurWorld ~= nil and CurWorld:isGameMakerRunMode() ~= true and tipsColor ~= nil then
                CurMainPlayer:setSelectedColor(tipsColor)
                SetGunMagazine(0,0)
            end
        end
	end
    
end

function TipsFrameBan_OnClick()
	local itemId = this:GetClientID();
	local itemDef = DefMgr:getItemDef(itemId);
	if itemId > 0 and IsRoomOwner() and itemDef ~= nil then
		BanItem(itemId);
	end
end

function BanItem(itemId)
	local itemDef = DefMgr:getItemDef(itemId);
	if itemDef ~= nil then
		local state;
		if PermitsMgr:isItemBan(itemId) then
			PermitsMgr:banItem(itemId, false);
			ShowGameTips(GetS(879, itemDef.Name), 3);
			state = false;
		else
			PermitsMgr:banItem(itemId, true);
			ShowGameTips(GetS(878, itemDef.Name), 3);
			state = true
		end
		PermitsMgr:sendPermitMsg(0);
		UpdateGrid2Ban(itemId, state);
	end
end

function MouseTipsFrame_OnLoad()
	this:setUpdateTime(0.05);
	Log("MouseTipsFrame_OnLoad");
end

function MouseTipsFrame_OnShow()
	Log("MouseTipsFrame_OnShow");
end

function MouseTipsFrame_OnUpdate()
	Log("MouseTipsFrame_OnUpdate");
end

function UpdateGrid2Ban(itemId, state)
	--创造模式背包栏
	if getglobal("CreateBackpackFrame"):IsShown() then
		local t_itemDef = GetItemDefTable2CreateType();
		for i=1, CREATE_BACKPACK_MAX do
			if i <= #(t_itemDef) then
				if t_itemDef[i].ID == itemId then
					local ban 	= getglobal("CreateBoxItem"..i.."Ban");
					local icon 	= getglobal("CreateBoxItem"..i.."Icon");
					if state then
						ban:Show();
						icon:SetGray(true);
					else
						if t_itemDef[i].UnlockFlag > 0 and not AccountManager:getAccountData():isItemUnlock(t_itemDef[i].UnlockFlag) then--未解锁的物品
							icon:SetGray(true);
						else
							icon:SetGray(false);
						end
						ban:Hide();
					end
					break;
				end
			end
		end

		for i=1, MAX_SHORTCUT do
			local grid_index = SHORTCUT_START_INDEX+i-1;
			local gridItemId = 	ClientBackpack:getGridItem(grid_index);
			if gridItemId == itemId then
				local ban 	= getglobal("CreateBackpackFrameShortcutGrid"..i.."Ban");
				local icon 	= getglobal("CreateBackpackFrameShortcutGrid"..i.."Icon");
				if state then
					ban:Show();
					icon:SetGray(true);
				else
					if t_itemDef[i].UnlockFlag > 0 and not AccountManager:getAccountData():isItemUnlock(t_itemDef[i].UnlockFlag) then--未解锁的物品
						icon:SetGray(true);
					else
						icon:SetGray(false);
					end
					ban:Hide();
				end
				break;
			end
		end
	end
	--背包栏
	if getglobal("RoleFrame"):IsShown() then
		for i=1, BACK_PACK_GRID_MAX do
			local grid_index = i+BACKPACK_START_INDEX-1;
			local gridItemId = ClientBackpack:getGridItem(grid_index);
			if gridItemId == itemId then
				local ban 	= getglobal("RoleFrameBackpackGrid"..i.."Ban");
				local icon 	= getglobal("RoleFrameBackpackGrid"..i.."Icon");
				if state then
					ban:Show();
					icon:SetGray(true);
				else
					ban:Hide();
					icon:SetGray(false);
				end
			end
		end
		for i=1, MAX_SHORTCUT do
			local grid_index = i+SHORTCUT_START_INDEX-1;
			local gridItemId = ClientBackpack:getGridItem(grid_index);

			if gridItemId == itemId then
				local ban 	= getglobal("RoleFrameShortcutGrid"..i.."Ban");
				local icon 	= getglobal("RoleFrameShortcutGrid"..i.."Icon");
				if state then
					ban:Show();
					icon:SetGray(true);
				else
					ban:Hide();
					icon:SetGray(false);
				end
			end
		end
	end

	--快捷栏
	for i=1, MAX_SHORTCUT do
		local grid_index = SHORTCUT_START_INDEX+i-1;
		local gridItemId = 	ClientBackpack:getGridItem(grid_index);
		if gridItemId == itemId then
			local ban 	= getglobal("ToolShortcut"..i.."Ban");
			local icon 	= getglobal("ToolShortcut"..i.."Icon");
			if state then
				ban:Show();
				icon:SetGray(true);
			else
				ban:Hide();
				icon:SetGray(false);
			end
		end	
	end
end

function ItemTipsFrame_OnClick()
	tipsItemId = nil;
	tipsGridIndex = -1;
	this:Hide();
end

function ItemTipsBigFrame_OnClick()
	tipsItemId = nil;
	tipsGridIndex = -1
	this:Hide();
end

--------------------------------------------------MItemTipsFrame-----------------------------------------
PressItemTop = 0;
PressItemBottom = 0;
PressItemLeft = 0;
PressItemRight = 0;
PressItemBtnName = nil;
IsLongPressTips = false;		--标记是否为长按tips;

function SetMTipsInfo(grid_index, btnName, isLong, itemId)
	local btn = getglobal(btnName);

	IsLongPressTips	= isLong;
	if grid_index >= 0 then
		tipsItemId	= ClientBackpack:getGridItem(grid_index);
	else
		tipsItemId = itemId
	--	PressItemId = itemId;
	end
	
	PressItemTop	= btn:GetTop();			
	PressItemBottom = btn:GetBottom();
	PressItemLeft	= btn:GetLeft();
	PressItemRight	= btn:GetRight();
	
	tipsGridIndex = grid_index;

	if tipsItemId > 0 then
		getglobal("MItemTipsFrame"):SetClientString(btnName);
		if not getglobal("MItemTipsFrame"):IsShown() then
			getglobal("MItemTipsFrame"):SetClientID(0);
		end
		UpdateMItemTipsFrameInfo();
	end
end

function HideMTipsInfo()
	getglobal("MItemTipsFrame"):Hide();
end

function GetCraftingInfo(craftingDef)
	t_info = {};
	for i=1, 9 do
		local stuffSum = craftingDef.GridX * craftingDef.GridY;
		if craftingDef.MaterialID[i-1] ~= 0 and i <= stuffSum then
			local hasItem = false;
			for j=1, #(t_info) do
				if craftingDef.MaterialID[i-1] == t_info[j].id then
					t_info[j].num = t_info[j].num + craftingDef.MaterialCount[i-1];
					hasItem = true;
					break;
				end
			end
			if not hasItem then
				table.insert(t_info, {id=craftingDef.MaterialID[i-1], num=craftingDef.MaterialCount[i-1],});
			end
		end
	end

	return t_info;
end

function SetTipsFramePos(frame, frameH)
	local realwidth = frame:GetRealWidth();
	local realheight = frameH * UIFrameMgr:GetScreenScale();
	local screenWidth = GetScreenWidth();
	local screenHeight = GetScreenHeight();

	local btnName = getglobal("MItemTipsFrame"):GetClientString();
	if btnName == "" then
		return;
	end

	if realheight <= GetScreenHeight() - PressItemBottom then	--下方
		local offsetX = PressItemLeft + (PressItemRight-PressItemLeft-realwidth)/2;
		if offsetX < 0 then
			frame:SetPoint("topleft", btnName, "bottomleft", 0, 0);	
		elseif offsetX > (screenWidth - realwidth) then
			frame:SetPoint("topright", btnName, "bottomright", 0, 0);
		else
			frame:SetPoint("top", btnName, "bottom", 0, 0);		
		end	
	elseif realheight <= PressItemTop then 	--上方
		local offsetX = PressItemLeft + (PressItemRight-PressItemLeft)/2;
		if offsetX < 0 then
			frame:SetPoint("bottomleft", btnName, "topleft", 0, 0);	
		elseif offsetX > (screenWidth - realwidth) then
			frame:SetPoint("bottomright", btnName, "topright", 0, 0);
		else
			frame:SetPoint("bottom", btnName, "top", 0, 0);
		end
	elseif realwidth <= PressItemLeft then --左边
		frame:SetPoint("right", btnName, "left", 0, 0);
	else									--右边
		frame:SetPoint("left", btnName, "right", 0, 0);
	end
end

function SetTipsFramePosForBtnFrame(frame)
	local btnName = getglobal("MItemTipsFrame"):GetClientString();

	if string.find(btnName, "EnchantTopBoxItem") then	--合并附魔的上面格子
		frame:SetPoint("topleft", "$parent", "topleft", 725, 127);
	elseif string.find(btnName, "EnchantBottomBox") then	--合并附魔的下面格子
		frame:SetPoint("bottomleft", "$parent", "topleft", 725, 570);
	elseif string.find(btnName, "EnchantRandomBox") then	--随机附魔的格子
		frame:SetPoint("topleft", "$parent", "topleft", 725, 127);
	elseif string.find(btnName, "RoleFrameBackpackGrid") then	--背包栏
		frame:SetPoint("right", "RoleFrameBackpack", "left", 0, -10);
	elseif string.find(btnName, "RoleFrameShortcutGrid") then
		frame:SetPoint("right", "RoleFrameBackpack", "left", 0, -10);
	elseif string.find(btnName, "ToolShortcut") then	--快捷栏
		if getglobal("StorageBoxFrame"):IsShown() then
			frame:SetPoint("topleft", "$parent", "topleft", 760, 115);
		else
			frame:SetPoint("center", "$parent", "center", 0, 0);
		end
	elseif string.find(btnName, "CreateBackpackFrameShortcutGrid") then	--创造模式背包快捷栏
		frame:SetPoint("center", "$parent", "center", 0, 0);
	elseif string.find(btnName, "StorageLeftBox") then	--箱子左边格子
		frame:SetPoint("topleft", "$parent", "topleft", 760, 115);
	elseif string.find(btnName, "StorageRightBox") then	--箱子右边格子
		frame:SetPoint("topright", "$parent", "topleft", 650, 115);
	elseif string.find(btnName, "Equip") then		--箱子右边格子
		frame:SetPoint("topleft", "$parent", "topleft", 785, 80);
	elseif string.find(btnName, "MiniProduct") then		--2*2制作栏边格子
		frame:SetPoint("bottom", "$parent", "bottom", 0, -50);
	elseif string.find(btnName, "NormalProduct") then	--3*3制作栏边格子
		frame:SetPoint("bottom", "$parent", "bottom", 0, -50);	
	elseif string.find(btnName, "Pokedex") then	--图鉴格子
		frame:SetPoint("bottom", "PokedexFrame", "bottom", 0, -20);
	end
end

function IsShowPlaceBtn(btnName)
	if btnName ~= nil and btnName ~= "" then
		local placeBtnName = getglobal("MItemTipsFramePlaceBtnName")
		if string.find(btnName, "Enchant") and not ClientMgr:isPC() then
			placeBtnName:SetText(GetS(640));
			return true;
		elseif string.find(btnName, "RoleFrameEquipGrid") and not ClientMgr:isPC() then
			placeBtnName:SetText(GetS(643));
			return true
		elseif string.find(btnName, "RoleFrameBackpackGrid") then
			if tipsGridIndex >= 0 and IsEquip(tipsGridIndex) and not ClientMgr:isPC() then
				placeBtnName:SetText(GetS(814));
				return true
			end
		elseif string.find(btnName, "RoleFrameShortcutGrid") then
			if tipsGridIndex >= 0 and  IsEquip(tipsGridIndex) and not ClientMgr:isPC() then
				placeBtnName:SetText(GetS(814));
				return true
			end
		elseif string.find(btnName, "Storage") and not ClientMgr:isPC() then
			if string.find(btnName, "StorageLeft") then
				placeBtnName:SetText(GetS(641));
			elseif string.find(btnName, "StorageRight") then
				placeBtnName:SetText(GetS(642));
			end
			return true;
		elseif string.find(btnName, "ToolShortcut") then
			if getglobal("StorageBoxFrame"):IsShown() and not ClientMgr:isPC() then
				placeBtnName:SetText(GetS(641));
				return true;
			else
				--[[
				if tipsItemId > 0 then
					local itemDef = DefMgr:getItemDef(tipsItemId);
					if itemDef ~= nil and itemDef.UseTarget == 10 then
						placeBtnName:SetText(GetS(186));
						return true;
					end
				end
				]]
			end
		elseif string.find(btnName, "Ride") then
			if string.find(btnName, "RideBox") then
				placeBtnName:SetText(GetS(3013));
			elseif string.find(btnName, "CurEquip") then
				placeBtnName:SetText(GetS(643));
			end
			return true;
		elseif string.find(btnName, "Equip") and not ClientMgr:isPC() then
			if string.find(btnName, "EquipBox") then
				placeBtnName:SetText(GetS(3013));
			elseif string.find(btnName, "EquipGrid") then
				placeBtnName:SetText(GetS(643));
			end
			return true;		
		elseif string.find(btnName, "PackFrameItem") then
			--[[
			if tipsItemId > 0 then
				local itemDef = DefMgr:getItemDef(tipsItemId);
				if itemDef ~= nil and itemDef.UseTarget == 10 then
					placeBtnName:SetText(GetS(186));
					return true;
				end
			end
			]]
		end

		
	end
	return false
end

function IsShowTipsBkgFrame(btnName)
	if btnName ~= nil and btnName ~= "" then
		if string.find(btnName, "Enchant") then
			return false;
		elseif string.find(btnName, "PackFrame") then
			return false;
		elseif string.find(btnName, "RoleFrame") then
			return false;
		elseif string.find(btnName, "ToolShortcut") then
			return false;
		elseif string.find(btnName, "Storage") then
			return false;
		elseif string.find(btnName, "Equip") then
			return false;
		elseif string.find(btnName, "Ride") then
			return false;
		elseif string.find(btnName, "MiniProduct") then
			return false;
		elseif string.find(btnName, "NormalProduct") then
			return false;
		elseif string.find(btnName, "Pokedex") then
			return false;
		end
	end

	return true;
end

function UpdateMItemTipsFrameInfo()
	local MItemTipsFrame = getglobal("MItemTipsFrame");
	if tipsItemId == nil or tipsItemId == 0 then
		MItemTipsFrame:Hide();
		return;
	end
    
	local itemDef = DefMgr:getItemDef(tipsItemId);
	if itemDef == nil then
		MItemTipsFrame:Hide();
		return;
	end

    local itemName = itemDef.Name
    local itemDesc = itemDef.Desc
	
    -- 信纸特别处理
    if tipsItemId == ITEM_LETTERS and tipsGridIndex >= 0 then
        local userdata_str = ClientBackpack:getGridUserdataStr(tipsGridIndex);
        if string.len(userdata_str) ~= 0 then
            local uin, author, title, context = LettersParse(userdata_str)
            if Utf8StringLen(title) > 6 then
                itemName = Utf8StringSub(title, 6).."..."
            else
                itemName = title
            end
            if Utf8StringLen(context) > 40 then
                itemDesc = Utf8StringSub(context, 40).."..."
            else
                itemDesc = context
            end

            tipsItemId = ITEM_LETTERS_USED
        end
    end


    -- 指令集特别处理
    if tipsItemId == ITEM_INSTRUCTION and tipsGridIndex >= 0 then
        local userdata_str = ClientBackpack:getGridUserdataStr(tipsGridIndex);
        if string.len(userdata_str) ~= 0 then
            local InstructionTitle, InstructionValue,InstructionTable,InstructionSwitchTable= InstructionParse(userdata_str);

            if Utf8StringLen(InstructionTitle) > 6 then
                itemName = Utf8StringSub(InstructionTitle, 6).."...";
            elseif Utf8StringLen(InstructionTitle) ~= 0 then
                itemName = InstructionTitle;
            end
        end
    end

    --蓝图图纸特别处理
    if tipsItemId == ITEM_BLUEPRINT and tipsGridIndex >= 0 then
    	Log("UpdateMItemTipsFrameInfo: BluePrint:");
        local userdata_str = ClientBackpack:getGridUserdataStr(tipsGridIndex);

        Log("tipsGridIndex = " .. tipsGridIndex);
        Log("userdata_str = " .. userdata_str);

        if string.len(userdata_str) ~= 0 then
            local uin, author, title, context, filename, dimX, dimY, dimZ = BlueprintStringParse(userdata_str);

            Log("uin = " .. uin);
            Log("author = " .. author);
            Log("title = " .. title);
            Log("context = " .. context);
            Log("filename = " .. filename);
            Log("dimX = " .. dimX);
            Log("dimY = " .. dimY);
            Log("dimZ = " .. dimZ);
            
            if dimX then
            	dimX = tonumber(dimX);
            	if dimX < 0 then
            		dimX = 0 - dimX;
            	end
            end

            if dimY then
            	dimY = tonumber(dimY);
            	if dimY < 0 then
            		dimY = 0 - dimY;
            	end
            end

            if dimZ then
            	dimZ = tonumber(dimZ);
            	if dimZ < 0 then
            		dimZ = 0 - dimZ;
            	end
            end

            if Utf8StringLen(title) > 6 then
                itemName = Utf8StringSub(title, 6).."..."
            else
                itemName = title
            end

            local desc = GetS(352) .. "：" .. author .. "\n" .. GetS(8630) .. "：" .. "x = " .. dimX .. ", y = " .. dimY .. ", z = " .. dimZ;
            itemDesc = desc;
        end
    end

	local isShowBtn = not ClientMgr:isPC() or MItemTipsFrame:GetClientID() > 0;
	local btnName = MItemTipsFrame:GetClientString();
	--背景蒙板是否显示
	if not IsLongPressTips then
		if IsShowTipsBkgFrame(btnName) then
			getglobal("TipsBkgFrame"):Show();
		end
	end	
	
	local frameH = 62;
	local frameW = 450;
	local num = 0;
	--附魔相关
	if ClientCurGame:isInGame() then
		if not CurWorld:isGodMode() and tipsGridIndex ~= -1 then
			num = ClientBackpack:getGridEnchantNum(tipsGridIndex); --附魔属性数量
		end
	end

	for i=1, 5 do
		local enchant = getglobal("MItemTipsFrameEnchant"..i);
		if i <= num then
			local id = ClientBackpack:getGridEnchantId(tipsGridIndex, i-1);
			local enchantDef = DefMgr:getEnchantDef(id);
			if enchantDef ~= nil then
				enchant:Show();
				local text = enchantDef.Name..enchantDef.EnchantLevel;
				enchant:SetText(text);
			else
				enchant:Hide();
				enchant:SetText("");
			end
		else
			enchant:Hide();
			enchant:SetText("");
		end
	end
	frameH = frameH + num*29;
	--名字
	getglobal("MItemTipsFrameName"):SetText(itemName);
	--描述
    local MItemTipsFrameDesc = getglobal("MItemTipsFrameDesc")
	MItemTipsFrameDesc:SetText(itemDesc, 208, 212, 224)
	local lines = MItemTipsFrameDesc:GetTextLines();
	frameH = frameH + lines*24;

	if frameH < 145 then
		frameH = 145;
	end
	
	MItemTipsFrameDesc:SetPoint("topleft", "MItemTipsFrame", "topleft", 15, num*29+62)
	local lineOffsetY = num*29+lines*24+64;
	if lineOffsetY < 140 then
		lineOffsetY = 140;
	end

	--图标
	SetItemIcon(getglobal("MItemTipsFrameIcon"), tipsItemId);
	getglobal("MItemTipsFrameLine"):SetPoint("topleft", "MItemTipsFrame", "topleft", 4, lineOffsetY);

	--合成相关
	getglobal("MItemTipsFrameCraftingTitle"):SetPoint("topleft", "MItemTipsFrame", "topleft", 15, lineOffsetY+28);	
	local t_craftingInfo = {};
	local craftingDef = DefMgr:findCrafting(tipsItemId);
	if craftingDef ~= nil then
		t_craftingInfo = GetCraftingInfo(craftingDef);
	end

	for i=1, 9 do
		local needBtn 	= getglobal("MItemTipsFrameCraftingNeed"..i);
		local icon 	= getglobal("MItemTipsFrameCraftingNeed"..i.."Icon")
		local name 	= getglobal("MItemTipsFrameCraftingNeed"..i.."Name");
		if i <= #(t_craftingInfo) then
			needBtn:Show();
			local itemid 	= t_craftingInfo[i].id;
			local num 	= t_craftingInfo[i].num;
			local text	= GetS(644).."×"..num;
			if DefMgr:getItemDef(itemid) ~= nil then
				text = DefMgr:getItemDef(itemid).Name.."×"..num;
			end
			SetItemIcon(icon, itemid); 
			name:SetText(text);
		else
			needBtn:Hide();
		end
	end

	if #(t_craftingInfo) > 0 then
		frameH = frameH + 18;
		getglobal("MItemTipsFrameLine"):Show();
		getglobal("MItemTipsFrameCraftingTitle"):Show();
	else
		getglobal("MItemTipsFrameLine"):Hide();
		getglobal("MItemTipsFrameCraftingTitle"):Hide();
	end

	--按钮相关
	local MItemTipsFramePlaceBtn = getglobal("MItemTipsFramePlaceBtn")
	if btnName ~= nil and btnName ~= "" then
		if string.find(btnName, "Pokedex") then
			isShowBtn = true;
		end
		if isShowBtn and IsShowPlaceBtn(btnName) then
			frameH = frameH + 56;
			MItemTipsFramePlaceBtn:Show();
		else
			MItemTipsFramePlaceBtn:Hide();
		end
	else
		MItemTipsFramePlaceBtn:Hide();
	end

	frameH = frameH + math.ceil( #(t_craftingInfo) ) * 47;

	--关闭按钮
	if isShowBtn then
		getglobal("MItemTipsFrameCloseBtn"):Show();
	else
		getglobal("MItemTipsFrameCloseBtn"):Hide();
	end 

	--禁用和解禁
	local canShowBan = false;
	if ClientMgr:isPC() and IsRoomOwner() then
		canShowBan = true;
		if isShowBtn then
			getglobal("MItemTipsFrameBanBtn"):Show();
			if PermitsMgr:isItemBan(tipsItemId) then
				getglobal("MItemTipsFrameBanBtnName"):SetText(GetS(3547));
			else
				getglobal("MItemTipsFrameBanBtnName"):SetText(GetS(3546));
			end
		else
			getglobal("MItemTipsFrameBanBtn"):Hide();
		end
	else
		getglobal("MItemTipsFrameBanBtn"):Hide();
	end

	--物品回收和解锁Begin
	getglobal("MItemTipsFrameLine1"):Hide();
	getglobal("MItemTipsFrameLine2"):Hide();
	getglobal("MItemTipsFrameUnLockBtn"):Hide();
	getglobal("MItemTipsFrameLockDesc"):Hide();
	getglobal("MItemTipsFrameUnlockTitle"):Hide();
	for i=1, Max_Recycle_Get do
		local need = getglobal("MItemTipsFrameUnlockNeed"..i);
		need:Hide();
	end

	local canRecycle = false;
	local isLock = false;
	local canUnLock = false;
	local recycleDef = DefMgr:getRecycleDef(itemDef.InvolvedID);
	if recycleDef ~= nil then
		if AccountManager:getAccountData():getAccountItemNum(recycleDef.ID) > 0 then
			canRecycle = true;
		end
	end
	if itemDef.UnlockFlag > 0 then
		if AccountManager:getAccountData():isItemUnlock(itemDef.UnlockFlag) then	--已经解锁	
			isLock = false;
			canUnLock = false;
			if itemDef.UnlockType == 3 or itemDef.UnlockType == 5 then	--碎片解锁
				local hasNum = AccountManager:getAccountData():getAccountItemNum(itemDef.InvolvedID);
			end
		else		
			isLock = true;
			if itemDef.UnlockType == 3 or itemDef.UnlockType == 5 then	--碎片解锁
				local hasNum = AccountManager:getAccountData():getAccountItemNum(itemDef.InvolvedID);
				local needNum = itemDef.ChipNum;
				if hasNum >= needNum or itemDef.UnlockType == 5 then
					canUnLock = true;
				else
					canUnLock = false;
				end
			elseif itemDef.UnlockType == 4 then
				canUnLock = true;
			end
		end			
	end	

	local hasMoreInfo = false;	--有更多信息的才显示Alt
	if isLock or canRecycle then		--可以解锁或者可以回收的物品
		hasMoreInfo = true;
		getglobal("MItemTipsFrameLine1"):SetPoint("topleft", "MItemTipsFrame", "topleft", 4, frameH);
		getglobal("MItemTipsFrameLine1"):Show();
		getglobal("MItemTipsFrameUnlockTitle"):Show();
		getglobal("MItemTipsFrameUnlockNeed1"):Show();
		frameH = frameH + 67;
		if not isLock and recycleDef.GetID[1] > 0 then
			frameH = frameH + 45;
		end

		if isShowBtn then
			getglobal("MItemTipsFrameLine2"):SetPoint("topleft", "MItemTipsFrame", "topleft", 4, frameH);
			getglobal("MItemTipsFrameLine2"):Show();
			getglobal("MItemTipsFrameUnLockBtn"):Show();

			if canShowBan then
				getglobal("MItemTipsFrameUnLockBtn"):SetPoint("top", "MItemTipsFrameLine2", "top", 100, 6);
				getglobal("MItemTipsFrameBanBtn"):SetPoint("top", "MItemTipsFrameLine2", "top", -100, 6);
			else
				getglobal("MItemTipsFrameUnLockBtn"):SetPoint("top", "MItemTipsFrameLine2", "top", 0, 6);
			end
			frameH = frameH + 67;
		end

		local icon = getglobal("MItemTipsFrameUnlockNeed1Icon");
		local name = getglobal("MItemTipsFrameUnlockNeed1Name");
		local chip = getglobal("MItemTipsFrameUnlockNeed1Chip");
		 
		getglobal("MItemTipsFrameUnLockBtnNormal"):SetGray(false);
		getglobal("MItemTipsFrameUnLockBtnPushedBG"):SetGray(false);
		if isLock then
			getglobal("MItemTipsFrameUnLockBtn"):SetClientUserData(0, tipsItemId);
			getglobal("MItemTipsFrameUnlockTitle"):SetText(GetS(667).."：");
			getglobal("MItemTipsFrameUnlockTitle"):SetTextColor(242, 235, 23);
			SetItemIcon(icon, itemDef.InvolvedID);
			local unlockItemDef = DefMgr:getItemDef(itemDef.InvolvedID);
			if unlockItemDef ~= nil then
				name:SetText(unlockItemDef.Name.."×"..itemDef.ChipNum);
			end

			getglobal("MItemTipsFrameUnLockBtnName"):SetText(GetS(3033));
			
			if not canUnLock then
				getglobal("MItemTipsFrameUnLockBtnNormal"):SetGray(true);
				getglobal("MItemTipsFrameUnLockBtnPushedBG"):SetGray(true);
			end

			chip:Show();
		elseif canRecycle then
			getglobal("MItemTipsFrameUnLockBtn"):SetClientUserData(0, itemDef.InvolvedID);
			getglobal("MItemTipsFrameUnlockTitle"):SetText(GetS(668).."：");
			getglobal("MItemTipsFrameUnlockTitle"):SetTextColor(70, 220, 10);
			for i=1, Max_Recycle_Get do
				if i > 1 then
					icon = getglobal("MItemTipsFrameUnlockNeed"..i.."Icon");
					name = getglobal("MItemTipsFrameUnlockNeed"..i.."Name");
					chip = getglobal("MItemTipsFrameUnlockNeed"..i.."Chip");
				end
				if recycleDef.GetID[i-1] > 0 then
					getglobal("MItemTipsFrameUnlockNeed"..i):Show();

					SetItemIcon(icon, recycleDef.GetID[i-1]);
					local getRecycleItemDef = DefMgr:getItemDef(recycleDef.GetID[i-1]);
					if getRecycleItemDef then
						local price = recycleDef.GetNum[i-1];
						local total = AccountManager:getAccountData():getAccountItemNum(itemDef.InvolvedID);
						local num = total*recycleDef.GetNum[i-1];
						local text = getRecycleItemDef.Name.."×"..num;
						if i == 1 then
							local total = AccountManager:getAccountData():getAccountItemNum(itemDef.InvolvedID);
							text = text.."   ("..GetS(728).."×"..total..")";
						end
						name:SetText(text);
					end
				else
					getglobal("MItemTipsFrameUnlockNeed"..i):Hide();
				end
			end
			getglobal("MItemTipsFrameUnLockBtnName"):SetText(GetS(669));
			chip:Hide();
		end
	else		
		if canShowBan then
			hasMoreInfo = true;
			if isShowBtn then
				hasMoreInfo = true;
				getglobal("MItemTipsFrameLine2"):SetPoint("topleft", "MItemTipsFrame", "topleft", 4, frameH);
				getglobal("MItemTipsFrameLine2"):Show();
				getglobal("MItemTipsFrameBanBtn"):SetPoint("top", "MItemTipsFrameLine2", "top", 0, 6);
				frameH = frameH + 67;
			end			
		end
	end

	--是否显示Alt提示
	if btnName and string.find(btnName, "Pokedex") then
		hasMoreInfo = false;
	end
	if ClientMgr:isPC() and MItemTipsFrame:GetClientID() == 0 and hasMoreInfo then	--还没按了Alt键	
		getglobal("MItemTipsFrameAltTitle"):Show();
		getglobal("MItemTipsFrameAltTitle"):SetPoint("topleft", "MItemTipsFrame", "topleft", 15, frameH);
		frameH = frameH + 40;
	else
		getglobal("MItemTipsFrameAltTitle"):Hide();
	end
	--物品回收和解锁End
	MItemTipsFrame:SetHeight(frameH);

	if IsLongPressTips then
		SetTipsFramePos(MItemTipsFrame, frameH);
	elseif btnName ~= nil and btnName ~= "" then
		SetTipsFramePosForBtnFrame(MItemTipsFrame);
	else
		MItemTipsFrame:SetPoint("center", "$parent", "center", 0, 0);
	end

	if not MItemTipsFrame:IsShown() then
		MItemTipsFrame:Show();
	end
end

function MItemTipsFrame_OnShow()
	
end

function MItemTipsFrameCloseBtn_OnClick()
	getglobal("MItemTipsFrame"):Hide();
end

--解锁、回收
function MItemTipsFrameUnLockBtn_OnClick()
	local itemId = tipsItemId;
	local itemDef = DefMgr:getItemDef(itemId);
	if itemDef == nil then return end

	local btnName = getglobal(this:GetName().."Name"):GetText();

	if string.find(btnName, GetS(3033)) then	-- 解锁
		local hasNum = 0;
		local needNum = itemDef.ChipNum;
		if itemDef.UnlockType == 3 or itemDef.UnlockType == 5 then
			hasNum = AccountManager:getAccountData():getAccountItemNum(itemDef.InvolvedID);
		elseif itemDef.UnlockType == 4 then
			hasNum = AccountManager:getAccountData():getMiniBean();
		end

		print(itemDef.UnlockType);
		local canUnlock = false;
		if hasNum >= needNum then
			canUnlock = true;
		elseif itemDef.UnlockType == 4 then	--迷你豆解锁
			local state = CheckMiniBean(needNum);
			if state == 1 then
				canUnlock = true;
			elseif state > 1 then
				return;
			end
		end
		if itemDef.UnlockType == 3 and not canUnlock then	--仅碎片解锁
			ShowGameTips(GetS(4893), 3);
			return;
		end

		if canUnlock then
			if AccountManager:getAccountData():notifyServerUnlockItem(itemDef.InvolvedID, itemDef.ID) == 0 then
				getglobal("MItemTipsFrame"):Hide();
				if getglobal("CreateBackpackFrame"):IsShown() then
					UpdateCreateItem2UnLock(itemId);
				elseif getglobal("CraftingTableFrame"):IsShown() then
					CraftingFrame_UpdateAllGrid();
				elseif getglobal("PokedexFrame"):IsShown() then
				end
				local t_GetItems = {{id=itemDef.ID}};
				SetGameRewardFrameInfo(GetS(4892), t_GetItems, GetS(4891));
				getglobal("MItemTipsFrame"):Hide();
				ClientMgr:playSound2D("sounds/ui/info/book_unlock.ogg", 1);
				--统计图鉴解锁事件
				local tips = "道具";
				if itemDef.UnlockType == 4 then --迷你豆
					tips = "迷你豆";
				end
				ClientMgr:statisticsGameEvent("ItemUnlockEvent", "图鉴解锁", itemDef.Name, "解锁消耗", tips);				
			end	
		else
			if itemDef.UnlockType == 4 then
				ShowGameTips(GetS(385), 3);
				getglobal("BeanConvertFrame"):Show();
			elseif itemDef.UnlockType == 5 then
				local lackNum = (needNum-hasNum)*itemDef.ChipPrice;
				local needItemDef = DefMgr:getItemDef(itemDef.InvolvedID);
				local replaceDef = DefMgr:getItemDef(itemDef.ReplaceID);
				if replaceDef ~= nil then
					local lackItemNum = (needNum-hasNum);
					local text = GetS(670, needItemDef.Name, lackItemNum, replaceDef.Name);
					StoreMsgBox(7, text, GetS(609), itemDef.InvolvedID, lackNum, needNum, itemDef.ReplaceID);
					getglobal("StoreMsgboxFrame"):SetClientString( "道具不足解锁方块" );
					local str = itemDef.ID;
					SetStatisticRechargeSrc(4800,str);
					getglobal("PokedexSeriesBox"):setDealMsg(false);
				end
			end
		end
	elseif string.find(btnName, GetS(669)) then	--回收
		local recycleDef = DefMgr:getRecycleDef(itemDef.InvolvedID);
		if recycleDef == nil then return end

		local hasNum = AccountManager:getAccountData():getAccountItemNum(recycleDef.ID);
		if AccountManager:getAccountData():notifyServerOpItemReclaim(recycleDef.ID, hasNum) == 0 then
			local hasExp = false;
			for i=1, Max_Recycle_Get do
				local GetItemDef = DefMgr:getItemDef(recycleDef.GetID[i-1]);
				if GetItemDef ~= nil then
					local num = recycleDef.GetNum[i-1] * hasNum;
					ShowGameTips(GetS(3800, GetItemDef.Name, num), 3);
					
					if recycleDef.GetID[i-1] == 10001 then	
						hasExp = true;
					end
				end
			end

			getglobal("MItemTipsFrame"):Hide();
			if hasExp and getglobal("HomeChestFrame"):IsShown() then
				HomeChestMgr:requestChestTreeReq(AccountManager:getUin());
			end
		else
			--ShowGameTips(GetS(282));
		end
	end
end

--迷你豆代替道具解锁
function MiniBeanReplaceUnlockItem()
	local itemId = tipsItemId;--getglobal("MItemTipsFrameUnLockBtn"):GetClientUserData(0);
	local itemDef = DefMgr:getItemDef(itemId);
	if itemDef == nil then return end

	local needNum = itemDef.ChipNum;
	local hasNum = AccountManager:getAccountData():getAccountItemNum(itemDef.InvolvedID);
	local lackNum = (needNum-hasNum)*itemDef.ChipPrice;

	local hasReplace = AccountManager:getAccountData():getAccountItemNum(itemDef.ReplaceID);
	if itemDef.ReplaceID == 10000 then
		hasReplace = AccountManager:getAccountData():getMiniBean();
	end

	local canUnlock = false;
	if hasReplace >= lackNum then
		canUnlock = true;
	elseif itemDef.ReplaceID == 10000 then
		local state = CheckMiniBean(lackNum);
		if state == 1 then
			canUnlock = true;
		elseif state > 1 then
			return;
		end
	end

	if canUnlock then
		if AccountManager:getAccountData():notifyServerUnlockItem(itemDef.InvolvedID, itemDef.ID) == 0 then
			if getglobal("CreateBackpackFrame"):IsShown() then
				UpdateCreateItem2UnLock(itemId);
			elseif getglobal("CraftingTableFrame"):IsShown() then
				CraftingFrame_UpdateAllGrid();
			elseif getglobal("PokedexFrame"):IsShown() then
			end
			local t_GetItems = {{id=itemDef.ID}};
			SetGameRewardFrameInfo(GetS(4892), t_GetItems, GetS(4891));
			if getglobal("MItemTipsFrame"):IsShown() then
				getglobal("MItemTipsFrame"):Hide();
			end
			ClientMgr:playSound2D("sounds/ui/info/book_unlock.ogg", 1);
			--统计图鉴解锁事件
			ClientMgr:statisticsGameEvent("ItemUnlockEvent", "图鉴解锁", itemDef.Name, "解锁消耗", "道具加迷你豆");
		else
			--ShowGameTips(DefMgr:getStringDef(282), 3);
		end
	else
		local replaceDef = DefMgr:getItemDef(itemDef.ReplaceID);
		local text = GetS(703);
		if replaceDef ~= nil then
			text = string.gsub(GetS(702), "@ItemName", replaceDef.Name);
		end
		ShowGameTips(text, 3);
		if itemDef.ReplaceID == 10000 then --迷你豆
			getglobal("BeanConvertFrame"):Show();
		end
	end
end

--解禁、禁用物品
function MItemTipsFrameBanBtn_OnClick()
	local itemId = tipsItemId;--getglobal("MItemTipsFrameUnLockBtn"):GetClientUserData(0);
	BanItem(itemId);
	getglobal("MItemTipsFrame"):Hide();
end

--放置、装备
function MItemTipsFramePlaceBtn_OnClick()
	if tipsGridIndex == -1 then return end

	local btnName = getglobal("MItemTipsFrame"):GetClientString();
	local placeResult = false;

	if string.find(btnName, "Enchant") then			--附魔物品放置
		EnchantItemPlace(btnName, tipsGridIndex);
	elseif string.find(btnName, "StorageLeftBox") then	--箱子左边格子放置
		StorageLeftBoxPlace(tipsGridIndex);
	elseif string.find(btnName, "StorageRightBox") then	--箱子右边格子放置
		StorageRightBoxPlace(tipsGridIndex);
	elseif string.find(btnName, "RoleFrameBackpackGrid") or string.find(btnName, "RoleFrameShortcutGrid") then	--背包栏
		WearEquip2Grid(tipsGridIndex);
	elseif string.find(btnName, "RoleFrameEquipGrid") then	--脱下装备
		DeEquip2Grid(tipsGridIndex);	
	elseif string.find(btnName, "ToolShortcut") then	--快捷栏
		if getglobal("StorageBoxFrame"):IsShown() then
			ToolShortcutPlace(tipsGridIndex);
		else
			--[[
			if tipsItemId > 0 then
				local itemDef = DefMgr:getItemDef(tipsItemId);
				if itemDef ~= nil and itemDef.UseTarget == 10 then
					AccountItemUse(tipsGridIndex, tipsItemId, CurMainPlayer);
				end
			end
			]]
		end	
	elseif string.find(btnName, "EquipBoxItem") then 	--装备面板的装备列表
		EquipBoxItemPlace(tipsGridIndex);
	elseif  string.find(btnName, "RoleFrameEquip") then	--装备栏
		RoleFrameEquipPlace(tipsGridIndex);
	elseif string.find(btnName, "EquipRideBoxItem") then	--坐骑面板的装备列表
		EquipRideBoxItemPlace(tipsGridIndex);
	elseif string.find(btnName, "RideFrameCurEquip") then	--坐骑装备栏
		RideFrameEquipPlace(tipsGridIndex);
	elseif string.find(btnName, "PackFrameItem") then
		--[[
		if tipsItemId > 0 then
			local itemDef = DefMgr:getItemDef(tipsItemId);
			if itemDef ~= nil and itemDef.UseTarget == 10 then
				AccountItemUse(tipsGridIndex, tipsItemId, CurMainPlayer);
			end
		end
		]]
	end

	getglobal("MItemTipsFrame"):Hide();
	getglobal("TipsBkgFrame"):Hide();	
end

function MItemTipsFrame_OnClick()
	local btnName = getglobal("MItemTipsFrame"):GetClientString();

	if btnName ~= nil then
		if string.find(btnName, "Enchant") then
			HideEnchantAllBoxTexture();
		elseif string.find(btnName, "Storage") then
			SetStorageBoxTexture(nil);
		elseif string.find(btnName, "ToolShortcut") and getglobal("StorageBoxFrame"):IsShown() then
			SetToolShortcutTexture(nil);
		elseif string.find(btnName, "Equip") then
			SetRoleFrameBoxTexture(nil);
		end
	end
	getglobal("MItemTipsFrame"):Hide();
end

function MItemTipsFrame_OnHide()
	tipsItemId = nil
	tipsGridIndex = -1;
	getglobal("MItemTipsFrame"):SetClientUserData(0, 0);
	getglobal("MItemTipsFrame"):SetClientString("");
	getglobal("MItemTipsFrame"):SetClientID(0);

	if getglobal("TipsBkgFrame"):IsShown() then
		getglobal("TipsBkgFrame"):Hide();
	end

	if ClientCurGame:isInGame() and CurWorld:getOWID() == NewbieWorldId then
		local taskId = AccountManager:getCurNoviceGuideTask();
		if taskId == 23 then
			AccountManager:setNoviceGuideState("wearEP3", false);
			AccountManager:setCurNoviceGuideTask(22);
			ShowCurNoviceGuideTask();
		end
	end
end

function TipsBkgFrame_OnClick()
	if getglobal("MItemTipsFrame"):IsShown() then		
		getglobal("MItemTipsFrame"):Hide();	
	end
end
------------------------------------------------------------AchievementFinishTipsFrame--------------------------------------------------
local AchievementFinishTipsShowTime = 3;
local TipsAchiType = 0;
function UpdateAchievementFinishTips(achiId)
	local achievementDef = AchievementMgr:getAchievementDef(achiId);
	if achievementDef ~= nil then
		local num = achievementDef.GoalNum;
		local arryNum = AchievementMgr:getAchievementArryNum(achiId);
		if AchievementMgr:getAchievementState(achiId) ==  ACTIVATE_UNCOMPLETE and arryNum >= num then
			local AchievementFinishTipsFrame = getglobal("AchievementFinishTipsFrame")
			AchievementFinishTipsFrame:SetPoint("bottom", "$parent", "top", 0, 0);
			AchievementFinishTipsShowTime = 3;
			if achievementDef.Type == 1 then
				TipsAchiType = 1;
			else
				TipsAchiType = 0;
			end

			ClientMgr:playSound2D("sounds/ui/info/achievement_reach.ogg", 1);
			AchievementFinishTipsFrame:Show();
			getglobal("AchievementFinishTipsFrame"):SetClientID(achiId);
			local icon =  getglobal("AchievementFinishTipsFrameIcon");
			SetItemIcon(icon, achievementDef.IconID);
			getglobal("AchievementFinishTipsFrameName"):SetText(achievementDef.Name);
			getglobal("PlayAchievementBtnRewardTag"):Show();
		end
	end
end

function AchievementFinishTipsFrame_OnLoad()
	this:setUpdateTime(0.05);
end

function AchievementFinishTipsFrame_OnShow()
	curOffset = 0;
end

function AchievementFinishTipsFrame_OnHide()
	getglobal("AchievementFinishTipsFrame"):SetPoint("bottom", "$parent", "top", 0, 0);
end

function AchievementFinishTipsFrame_OnClick()
	local AchievementFrame = getglobal("AchievementFrame")
	if not AchievementFrame:IsShown() then
		AchievementFrameType = TipsAchiType;
		AchievementFrame:Show();
		local id = getglobal("AchievementFinishTipsFrame"):GetClientID();
		UpdateAchievementFrameById(id);
	end
end

local changeOffset = 20;
local curOffset = 0;

function AchievementFinishTipsFrame_OnUpdate()
	AchievementFinishTipsShowTime = AchievementFinishTipsShowTime - arg1;

	local AchievementFinishTipsFrame = getglobal("AchievementFinishTipsFrame")
	if AchievementFinishTipsShowTime < 0 then
		if CurWorld:getOWID() == NewbieWorldId and AccountManager:getCurNoviceGuideTask() == 9 then
			return;
		end
		curOffset = curOffset - changeOffset;
		if curOffset < 0 then				
			AchievementFinishTipsFrame:Hide();
		end		
	else
		curOffset = curOffset + changeOffset;
		if curOffset > 100 then
			curOffset = 100;
		end
	end

	AchievementFinishTipsFrame:SetPoint("bottom", "$parent", "top", 0, curOffset);
end
--------------------------------------------------------GameTipsFrame---------------------------------------------------
t_gametip = {};
--type 1√ 2× 3无 4☆ 5物品图标
function ShowGameTips(text, type, itemId, num)
	--print( debug.traceback() )
	if text == nil or text == "" then return end

	text = DefMgr:filterString(text);

	if type == nil then type = 3; end	--没有类型的，默认用3

	if not getglobal("GameTipsFrame"):IsShown() then
		getglobal("GameTipsFrame"):Show();
	end

	if #(t_gametip) >= 3 then	--tips缓存不超过3条
		table.remove(t_gametip, 1);
	end
	table.insert(t_gametip, {Text = text, Type = type, ItemId = itemId, Num = 0});
end

function GameTipsFrame_OnLoad()
	this:setUpdateTime(0.05);

	for i=1, 3 do
		local tips = getglobal("GameTipsFrameTips"..i);
		tips:SetPoint("top", "GameTipsFrame", "top", 0, 0);
	end
end

function GameTipsFrame_OnShow()
	
end

function GameTipsFrame_OnHide()
	t_gametip = {};
end

function GameTipsFrame_OnUpdate()
	if t_gametip[1] ~= nil then
		local tips = GetNullTipsFrame();
		if tips ~= nil then
			tips:Show();
			local text	= getglobal(tips:GetName().."Text");
			local bkg	= getglobal(tips:GetName().."Bkg");
			local tick  	= getglobal(tips:GetName().."Tick");
			local cross 	= getglobal(tips:GetName().."Cross");
			local star 	= getglobal(tips:GetName().."Star");
			local icon 	= getglobal(tips:GetName().."Icon");
			
			--数量
			local tipsText = t_gametip[1].Text;
			if t_gametip[1].Num > 0 then
				tipsText = t_gametip[1].Text.."×"..t_gametip[1].Num;
			end
			--背景板大小
			local scale = UIFrameMgr:GetScreenScale();
			bkg:SetSize(text:GetTextExtentWidth(tipsText)/scale+80, 49);
			--文字相关
			if t_gametip[1].Type == 3 or t_gametip[1].Type == nil then
				text:SetPoint("center", bkg:GetName(), "center", 0, 1);
			else
				text:SetPoint("left", bkg:GetName(), "left", 50, 1);
			end
			text:SetSize(text:GetTextExtentWidth(tipsText)/scale+30, 35);
			text:SetText(tipsText);
			
			--图标相关
			local offsetX = (text:GetWidth() - text:GetTextExtentWidth(tipsText)/scale)/2 - 10;
			if t_gametip[1].Type == 1 then
				tick:SetPoint("right", text:GetName(), "left", offsetX, -3);
				tick:Show();
				cross:Hide();
				star:Hide();
				icon:Hide();
			elseif t_gametip[1].Type == 2 then
				cross:SetPoint("right", text:GetName(), "left", offsetX, -3);				
				tick:Hide();
				star:Hide();
				cross:Show();
				icon:Hide();
			elseif t_gametip[1].Type == 3 then
				tick:Hide();
				cross:Hide();
				star:Hide();
				icon:Hide();
			elseif t_gametip[1].Type == 4 then
				star:SetPoint("right", text:GetName(), "left", offsetX, -3);
				star:Show();				
				tick:Hide();
				cross:Hide();
				icon:Hide();
			elseif t_gametip[1].Type == 5 then
				icon:SetPoint("right", text:GetName(), "left", offsetX, -3);
				if t_gametip[1].ItemId ~= nil then
					SetItemIcon(icon, t_gametip[1].ItemId);
				end
				icon:Show();				
				tick:Hide();
				cross:Hide();
				star:Hide();
			end

			table.remove(t_gametip, 1);
		end
	elseif not IsHasShowTipsFrame() then
		getglobal("GameTipsFrame"):Hide();
	end
end

function IsHasShowTipsFrame()
	for i=1, 3 do
		local tips = getglobal("GameTipsFrameTips"..i);
		if tips:IsShown() then
			return true;
		end
	end
	return false;
end

function GetNullTipsFrame()
	for i=1, 3 do
		local tips = getglobal("GameTipsFrameTips"..i);
		if not tips:IsShown() then
			if not IsHasShowTipsFrame() then
				return tips;
			else
				local fontIndex = i-1;
				if fontIndex == 0 then
					fontIndex = 3;
				end
				local frontTips = getglobal("GameTipsFrameTips"..fontIndex);
				local intervalY = tips:GetRealTop() - frontTips:GetRealTop();
			
				if intervalY > 45 then
					return tips;
				end
			end
		end
	end
	return nil;
end

function GameTipsTemplate_OnLoad()
	this:setUpdateTime(0.04);
end

local t_alpha = {1.0, 1.0, 1.0};
local t_offsetY = {0, 0, 0};
local t_time	= {0.2, 0.2, 0.2};	--tips显示的时间	
function GameTipsTemplate_OnUpdate()
	local index = this:GetClientID();
	t_time[index] = t_time[index] - arg1;

	if t_time[index] < 0 then
		t_alpha[index] = t_alpha[index] - 0.04;
		t_offsetY[index] = t_offsetY[index] - 6;

		this:SetPoint("top", "GameTipsFrame", "top", 0, t_offsetY[index])
		local bkg = getglobal(this:GetName().."Bkg");
		local text = getglobal(this:GetName().."Text");
		local tick = getglobal(this:GetName().."Tick");
		local cross = getglobal(this:GetName().."Cross");
		
		if t_alpha[index] < 0 then
			t_alpha[index] = 1.0;
			t_offsetY[index] = 0
			bkg:SetBlendAlpha(1.0);
			text:SetBlendAlpha(1.0);
			tick:SetBlendAlpha(1.0);
			cross:SetBlendAlpha(1.0);
			this:SetPoint("top", "GameTipsFrame", "top", 0, 0)
			t_time[index] = 0.2;
			this:Hide();
		else
			bkg:SetBlendAlpha(t_alpha[index]);
			text:SetBlendAlpha(t_alpha[index]);
			if tick:IsShown() then
				tick:SetBlendAlpha(t_alpha[index]);
			end
			if cross:IsShown() then
				cross:SetBlendAlpha(t_alpha[index]);
			end
		end
	end
end

-----------------------------GamePopUpsFrame--------------------------------------
_G.g_PopUpsData = {
	curOffsetY = 0,
	showTime = 12,
	curIndex = 0,
	msg = {},
}

function ParseExtendMsg(msgData)
	if ClientMgr:getGameData("popups") == 0 then return end

	print("kekeke ParseExtendMsg", msgData);
	local url_decode_jsonStr = ns_http.func.url_decode(msgData.extend_data);
	local base64_decode_jsonStr = ns_http.func.base64_decode(url_decode_jsonStr);
	local t_extend = JSON:decode(base64_decode_jsonStr);

	if t_extend and t_extend.Type == 'InviteJoinRoom' then --是邀请加入消息
		if #(g_PopUpsData.msg) < 3 then
			t_extend.uin = msgData.uin;
			print("kekeke t_extend", t_extend);
			table.insert(g_PopUpsData.msg, {type="InviteJoinRoom", data=t_extend});
			if not ClientCurGame:isInGame() and not getglobal("GamePopUpsFrame"):IsShown() then
				g_PopUpsData.curIndex = 1;
				UpdateGamePopUpsFrame();
			end
		end
	end
end

function CliearGamePopUps()
	g_PopUpsData.msg = {};
	g_PopUpsData.curIndex = 0;
	g_PopUpsData.showTime = 12;
	g_PopUpsData.curOffsetY = 0;
	if getglobal("GamePopUpsFrame"):IsShown() then
		getglobal("GamePopUpsFrame"):Hide();
	end
end

function UpdateGamePopUpsFrame()
	if ClientMgr:getGameData("popups") == 0 then 
		return 
	end

	g_PopUpsData.curOffsetY = 0;
	g_PopUpsData.showTime = 12;
	getglobal("GamePopUpsFrame"):SetPoint("bottom", "$parent", "top", 0, 0);

	local msgInfo = g_PopUpsData.msg[g_PopUpsData.curIndex];
	if msgInfo then
		if msgInfo.type == 'InviteJoinRoom' then
			local data = msgInfo.data;

			local headIcon = getglobal("GamePopUpsFrameHead");

			local fridData = GetFriendDataByUin(data.uin, true);
			if fridData then
				--头像和头像框
				local head = GetFriendHeadIconIndex(fridData);
				headIcon:SetTexture("ui/roleicons/"..head..".png");

				if fridData.headurl and fridData.headurl ~= "" then
					local cacheFilePath = friendservice.downloadThumbnailRoot..GetCacheFileNameFromUrl(fridData.headurl);
					DownloadThumbnail({fridData.headurl}, cacheFilePath, headIcon:GetName())
				end

				print("kekeke headframe", fridData.headframe);
				if fridData.headframe and fridData.headframe > 0 then
					changeHeadFrameTxtPic(fridData.headframe, "GamePopUpsFrameHeadBkg");
				else
					changeHeadFrameTxtPic(1, "GamePopUpsFrameHeadBkg");
				end	

				--title
				getglobal("GamePopUpsFrameTitle"):SetText(fridData.name);

				--content 
				getglobal("GamePopUpsFrameContent"):SetText(GetS(1323, data.RoomName));

				--人数
				getglobal("GamePopUpsFrameNum"):SetText( GetS(1324, data.PlayerNum, data.PlayerMaxNum) );
			else	
				headIcon:SetTexture("items/hand.png");
				changeHeadFrameTxtPic(1, "GamePopUpsFrameHeadBkg");	
				getglobal("GamePopUpsFrameTitle"):SetText("");
				getglobal("GamePopUpsFrameContent"):SetText("");
				getglobal("GamePopUpsFrameNum"):SetText("");
			end
		end
	end

	if not getglobal("GamePopUpsFrame"):IsShown() then
		getglobal("GamePopUpsFrame"):Show();
	end
end

function GamePopUpsFrame_OnLoad()
	this:setUpdateTime(0.05);
end

function GamePopUpsFrame_OnUpdate()
	if g_PopUpsData.curOffsetY < 155 then
		g_PopUpsData.curOffsetY = g_PopUpsData.curOffsetY + 20;
		g_PopUpsData.curOffsetY = g_PopUpsData.curOffsetY > 155 and 155 or g_PopUpsData.curOffsetY;

		getglobal("GamePopUpsFrame"):SetPoint("bottom", "$parent", "top", 0, g_PopUpsData.curOffsetY);
	end


	g_PopUpsData.showTime = g_PopUpsData.showTime - arg1;
	if g_PopUpsData.showTime < 0 then
		NextPopUps();
	end
end

function GamePopUpsFrameCancelBtn_OnClick()
	local msgInfo = g_PopUpsData.msg[g_PopUpsData.curIndex];
	if msgInfo then
		if msgInfo.type == 'InviteJoinRoom' then
			local data 		= msgInfo.data;

			local showType = friendservice.MSG_SHOW_TYPE and friendservice.MSG_SHOW_TYPE.except_self or 1;
			ReqSendChatMessage(AccountManager:getUin(), data.uin, GetS(1325), showType);
		end
	end

	NextPopUps();
end

function GamePopUpsFrameOkBtn_OnClick()
	local isEnterGame = false;
	local msgInfo = g_PopUpsData.msg[g_PopUpsData.curIndex];
	if msgInfo then
		if msgInfo.type == 'InviteJoinRoom' then
			local data 		= msgInfo.data;
			local uin 		= data.RoomUin;
			local roomVer 	= data.RoomVer;
			local pw 		= data.Password;

			local myVer = math.floor(ClientMgr:clientVersion()/256);
			local roomVer = math.floor(roomVer/256);

			if ClientCurGame:isInGame() then	--已经在存档内了
				ShowGameTips(GetS(1204), 3);
				return;
			end

			getglobal("LoadLoopFrame3"):Show();
		    ShowGameTips(GetS(1205), 3);

			t_autojump_service.play_together.anchorUin = uin;
			t_autojump_service.play_together.password = pw;
			t_autojump_service.play_together.type = "inviteroom";
			t_autojump_service.play_together.LoginRoomServer();

			friendservice.myfriendsUnreadUinSet[data.uin] = nil;
			UpdateRedTags();

			isEnterGame = true;
		end
	end

	NextPopUps(isEnterGame);
end

function NextPopUps(isEnterGame)
	getglobal("GamePopUpsFrame"):Hide();

	if g_PopUpsData.curIndex == #(g_PopUpsData.msg) then
		g_PopUpsData.curIndex = 0;
		g_PopUpsData.msg = {};
	else
		if isEnterGame then
			g_PopUpsData.curIndex = g_PopUpsData.curIndex + 1;
		elseif not ClientCurGame:isInGame() then
			g_PopUpsData.curIndex = g_PopUpsData.curIndex + 1;
			UpdateGamePopUpsFrame();
		end
	end
 end 