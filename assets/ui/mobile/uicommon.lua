
VK_LBUTTON = 0x01
VK_RBUTTON = 0x02
NewbieWorldId = 9999999;
MiniCoin_Star_Ratio = 1;
MiniCoin_Bean_Ratio = 6;
Max_Recycle_Get = 2;
InitModelViewAngle = 0;				--游戏界面模型的旋转角度
updateLetters = 0;
emptyframe = nil;

function GetUIFrame(name)
	if UIFrameMgr:SetLayoutFrameToGlobal(name) then
		--ToGlobal_TmpVar = UIFrameMgr:FindLayoutFrame(name)
		return ToGlobal_TmpVar
	else
		Log("Warning: frame '"..tostring(name).."' not exist");
		if emptyframe == nil and UIFrameMgr:SetLayoutFrameToGlobal("EmptyFrame") then
			emptyframe = ToGlobal_TmpVar;
		end
		return emptyframe;
	end
end

function HasUIFrame(name)
	return UIFrameMgr:FindLayoutFrame(name)~=nil;
end

getglobal = GetUIFrame

function SetNullGrid(gridName)
	local icon = getglobal(gridName.."Icon");
	local count = getglobal(gridName.."Count");
	local check = getglobal(gridName.."Check");
	local durbkg = getglobal(gridName.."DurBkg");
	local dur = getglobal(gridName.."Duration");
	
	local enChantTexture1 = getglobal(icon:GetName().."FumoEffect1");
	local enChantTexture2 = getglobal(icon:GetName().."FumoEffect2");
	icon:SetTextureHuires(ClientMgr:getNullItemIcon());
	count:SetText("");
	durbkg:Hide();
	dur:Hide();
	enChantTexture1:Hide();	
	enChantTexture2:Hide();	

	if not string.find(gridName, "EquipGrid") then
		local ban = getglobal(gridName.."Ban");	
		if ban:IsShown() then
			ban:Hide();
		end
	end
	
	if check:IsShown() then
		check:Hide();
	end
end

function UpdateGridContent(iconbtn, numtext, durbkg, dur, grid_index)
	local enChantTexture1 = nil;
	local enChantTexture2 = nil;

	if HasUIFrame(iconbtn:GetName().."FumoEffect1") then
		enChantTexture1 = getglobal(iconbtn:GetName().."FumoEffect1");
	end
	if HasUIFrame(iconbtn:GetName().."FumoEffect2") then
		enChantTexture2 = getglobal(iconbtn:GetName().."FumoEffect2");
	end

	local itemid = ClientBackpack:getGridItem(grid_index);
	if itemid == 0 then
		iconbtn:SetTextureHuires(ClientMgr:getNullItemIcon());
		numtext:SetText("");
		durbkg:Hide();
		dur:Hide();
		if enChantTexture1 then
			enChantTexture1:Hide();	
		end
		if enChantTexture2 then
			enChantTexture2:Hide();	
		end
		return;
	end

    -- 信纸特别处理
    if itemid == ITEM_LETTERS then
		if updateLetters > 0 and (grid_index < BUILDBLUEPRINT_START_INDEX or grid_index > BUILDBLUEPRINT_START_INDEX + 1000) then
			--通过一次移动来刷新信纸内容
			CurMainPlayer:moveItem(grid_index, MOUSE_PICKITEM_INDEX, 1);
			CurMainPlayer:moveItem(MOUSE_PICKITEM_INDEX, grid_index, 1);
			updateLetters = updateLetters - 1;
		end
		
        if grid_index >= 0 and string.len(ClientBackpack:getGridUserdataStr(grid_index)) > 0 then
            itemid = ITEM_LETTERS_USED
        end
    end

    SetItemIcon(iconbtn, itemid);
	if ClientBackpack:getGridEnchantNum(grid_index) > 0 or DefMgr:getItemDef(itemid).IconEffect > 0 then
		iconbtn:setMask("particles/texture/item_light.png");
		iconbtn:SetMaskColor(ClientBackpack:getGridEnchantColor(grid_index));
		if enChantTexture1 then
			enChantTexture1:Show();	
		end
		--enChantTexture2:Show();
		--enChantTexture2:SetUVAnimation(40, true);	
		iconbtn:SetOverlay(true);
	else
		if enChantTexture1 then
			enChantTexture1:Hide();	
		end
		--enChantTexture2:Hide();	
		iconbtn:SetOverlay(false);
	end

	count = ClientBackpack:getGridNum(grid_index);
	if count > 1 then
		numtext:SetText(count);
	else
		numtext:SetText("");
	end


	local fullWidth = 50;
	if ClientMgr:isMobile() then
		fullWidth = 73;
	end

	maxdurVal = ClientBackpack:getGridMaxDuration(grid_index);
	if maxdurVal > 0 then
		durVal = ClientBackpack:getGridDuration(grid_index)
		if durVal < 0 then durVal = 0 end
		durVal = durVal/maxdurVal
		if durVal > 1 then durVal = 1 end
	--	durbar:SetTexUV(712, 164, durVal*59, 8)
		if grid_index == ENCHANT_START_INDEX+1 then
			dur:SetWidth(0.71 *fullWidth *durVal);
		elseif grid_index >= BACKPACK_START_INDEX and  grid_index < BACKPACK_START_INDEX+1000 then			
			dur:SetWidth(fullWidth*durVal);
		else
			dur:SetWidth(fullWidth*durVal);		
		end

		if durVal > 0.8 then dur:SetColor(0, 255, 0) --绿色
		elseif durVal > 0.6 then dur:SetColor(0, 128, 0) --深绿色
		elseif durVal > 0.4 then dur:SetColor(128, 128, 0) --棕色
		elseif durVal > 0.2 then dur:SetColor(255, 255, 0) --橙色
		else dur:SetColor(255, 0, 0) end --红色

		if durVal == 1.0 then
			durbkg:Hide();
			dur:Hide()
		else
			durbkg:Show();
			dur:Show()
		end
	else
		durbkg:Hide();
		dur:Hide();
	end
end

function UpdateItemIconCount(iconbtn, numtext, durbar, grid_index)
	local itemid = ClientBackpack:getGridItem(grid_index);
	local enChantTexture1 = getglobal(iconbtn:GetName().."FumoEffect1");
	local enChantTexture2 = getglobal(iconbtn:GetName().."FumoEffect2");
	if itemid == 0 then
		iconbtn:SetTextureHuires(ClientMgr:getNullItemIcon());
		numtext:SetText("");
		durbar:Hide();
		enChantTexture1:Hide();	
		enChantTexture2:Hide();	
		return;
	end

	SetItemIcon(iconbtn, itemid);

	if ClientBackpack:getGridEnchantNum(grid_index) > 0 or DefMgr:getItemDef(itemid).IconEffect > 0 then
		iconbtn:setMask("particles/texture/item_light.png");
		iconbtn:SetMaskColor(ClientBackpack:getGridEnchantColor(grid_index));
		enChantTexture1:Show();	
		--enChantTexture2:Show();	
		--enChantTexture2:SetUVAnimation(40, true);	
		iconbtn:SetOverlay(true);
	else
		enChantTexture1:Hide();	
		--enChantTexture2:Hide();	
		iconbtn:SetOverlay(false);
	end


	count = ClientBackpack:getGridNum(grid_index);
	if count > 1 then
		numtext:SetText(count);
	else
		numtext:SetText("");
	end

	maxdur = ClientBackpack:getGridMaxDuration(grid_index);
	if maxdur > 0 then
		dur = ClientBackpack:getGridDuration(grid_index)
		if dur < 0 then dur = 0 end
		dur = dur/maxdur
		--if dur > 1 then dur = 1 end
		durbar:SetTexUV(712, 164, dur*59, 8)
		if grid_index == ENCHANT_START_INDEX+1 then
			durbar:SetWidth(50*dur);
		elseif grid_index == HORSE_EQUIP_INDEX or grid_index == HORSE_EQUIP_INDEX+1 then
			durbar:SetWidth(112*dur);
		else
			durbar:SetWidth(72*dur);		
		end

		if dur > 0.8 then durbar:SetColor(0, 255, 0) --绿色
		elseif dur > 0.6 then durbar:SetColor(0, 128, 0) --深绿色
		elseif dur > 0.4 then durbar:SetColor(128, 128, 0) --棕色
		elseif dur > 0.2 then durbar:SetColor(255, 255, 0) --橙色
		else durbar:SetColor(255, 0, 0) end --红色

		if dur == 1.0 then durbar:Hide()
		else durbar:Show() end
	else
		durbar:Hide()
	end	
end

function UpdateCratingItemIconCount(iconbtn, numtext, durbar, grid_index, lack, name, desc)
	local itemid = ClientBackpack:getGridItem(grid_index);
	local itemDef = DefMgr:getItemDef(itemid);
	if itemid == 0 or itemDef == nil then
		iconbtn:SetTextureHuires(ClientMgr:getNullItemIcon());
		lack:Hide();
		durbar:Hide();
		if grid_index >= PRODUCT_LIST_TWO_INDEX or grid_index == 2006 or grid_index == 4009 then
			if grid_index == 2006 or grid_index == 4009 then
				desc:SetText("", 113, 101, 87);
				name:SetText("");
			end
			numtext:SetText("");
		else
			desc:SetText("");
			numtext:SetText("", 253, 253, 222);
			name:SetText("");
		end

		return;
	end

	SetItemIcon(iconbtn, itemid);

	local count = ClientBackpack:getGridNum(grid_index);

	--计算拥有的数量
	local isGroup = false;
	if grid_index >= MINICRAFT_START_INDEX and grid_index < MINICRAFT_START_INDEX + 6 and productSortId > 0 then
		local def = DefMgr:getCraftingDef(productSortId);
		if def and def.IsGroup then
			isGroup = true;
		end
	elseif grid_index >= CRAFT_START_INDEX and grid_index < CRAFT_START_INDEX + 6 and normalProductSortId > 0 then
		local def = DefMgr:getCraftingDef(normalProductSortId);
		if def and def.IsGroup then
				isGroup = true;
			end
		else
	end
	
	Log('UpdateCratingItemIconCount'..grid_index.."  group:"..tostring(isGroup));
	local hasNum = GetItemNum2Id(itemid, isGroup);

	local enough = ClientBackpack:getGridEnough(grid_index);
	Log("UpdateCratingItemIconCount enough:"..enough.."  grid_index:"..grid_index);

	local isStuff = true;
	if grid_index >= PRODUCT_LIST_TWO_INDEX or grid_index == 2006 or grid_index == 4009 then
		isStuff = false
	end

	if isStuff then
		name:SetText(itemDef.Name);
		if enough == -1 then
			numtext:SetText("#cf02011"..hasNum.."#n/"..count, 253, 253, 222);
			desc:SetText(itemDef.GainWay);
			desc:SetTextColor(113, 101, 87);
		elseif enough == 0 then
			numtext:SetText("#cf02011"..hasNum.."#n/"..count, 253, 253, 222);
			desc:SetText(GetS(3974));
			desc:SetTextColor(0, 169, 40);
		else
			numtext:SetText("#c2aea26"..hasNum.."#n/"..count, 253, 253, 222);
			desc:SetText("");
		end
	else
		if enough == 0 then
			iconbtn:SetGray(true);
			lack:Show();
			numtext:SetText("");
		else
			iconbtn:SetGray(false);
			lack:Hide();
			numtext:SetText(count);
		end
	end

	if grid_index == 2006 or grid_index == 4009 then
		name:SetText(itemDef.Name);
		desc:SetText(itemDef.Desc, 113, 101, 87);
	end

	durbar:Hide()
end

function UpdateVirtualItemIcon(iconbtn, numtext, durbar, grid_index, num, durbkg, btn)
	local itemid = ClientBackpack:getGridItem(grid_index);
	local enChantTexture1 = getglobal(iconbtn:GetName().."FumoEffect1");
	local enChantTexture2 = getglobal(iconbtn:GetName().."FumoEffect2");
	if itemid == 0 then
		if btn ~= nil then
			btn:SetClientID(0);
		end
		iconbtn:SetTextureHuires(ClientMgr:getNullItemIcon());
		numtext:SetText("");
		durbar:Hide();
		durbkg:Hide();
		enChantTexture1:Hide();	
		enChantTexture2:Hide();	
		return;
	end
	if btn ~= nil then
		btn:SetClientID(itemid);
	end

	SetItemIcon(iconbtn, itemid);

	if ClientBackpack:getGridEnchantNum(grid_index) > 0 or DefMgr:getItemDef(itemid).IconEffect > 0 then
		iconbtn:setMask("particles/texture/item_light.png");
		iconbtn:SetMaskColor(ClientBackpack:getGridEnchantColor(grid_index));
		enChantTexture1:Show();	
		--enChantTexture2:Show();	
		--enChantTexture2:SetUVAnimation(40, true);	
		iconbtn:SetOverlay(true);
	else
		enChantTexture1:Hide();	
		--enChantTexture2:Hide();	
		iconbtn:SetOverlay(false);
	end

	if num > 1 then
		numtext:SetText(num);
	else
		numtext:SetText("");
	end

	maxdur = ClientBackpack:getGridMaxDuration(grid_index);
	if maxdur > 0 then
		durVal = ClientBackpack:getGridDuration(grid_index)
		if durVal < 0 then durVal = 0 end
		durVal = durVal/maxdur

		local fullWidth = 73;
		--[[
		if ClientMgr:isMobile() then
			fullWidth = 73;
		end
		]]

		local grid_width = iconbtn:GetRealRight() - iconbtn:GetRealLeft() - 4;
		durbar:SetWidth(fullWidth*durVal);

		if durVal > 0.8 then durbar:SetColor(0, 255, 0) --绿色
		elseif durVal > 0.6 then durbar:SetColor(0, 128, 0) --深绿色
		elseif durVal > 0.4 then durbar:SetColor(128, 128, 0) --棕色
		elseif durVal > 0.2 then durbar:SetColor(255, 255, 0) --橙色
		else durbar:SetColor(255, 0, 0) end --红色

		if durVal == 1.0 then
			durbar:Hide()
			durbkg:Hide();
		else
			durbar:Show();
			durbkg:Show();
		end
	else
		durbar:Hide();
		durbkg:Hide();
	end
end

--把物品放到背包
--grid_index 	把这个格子放到到背包
--num		放置的数量
--priorityType	放置的优先级 1快捷栏 2是背包
function BackPackAddItem(grid_index, num, priorityType)
	CurMainPlayer:lootItem(grid_index, num);
--[[
	local itemId = ClientBackpack:getGridItem(grid_index);
	if itemId > 0 then
		local placeNum = ClientBackpack:addItem(grid_index, itemId, num, priorityType);
		local remainNum = num - placeNum;
		if remainNum > 0 then
			CurMainPlayer:discardItem(grid_index, remainNum);
		end

		ClientBackpack:removeItem(grid_index, num);
	end
]]
end

--从背包放物品到其它类型格子
function OtherAddItem(from_grid, to_grid, placeNum)
	local itemId = ClientBackpack:getGridItem(to_grid);
	if itemId > 0 then
		local num = ClientBackpack:getGridNum(to_grid);
		BackPackAddItem(to_grid, num, 1);
	end
	ClientBackpack:placeItem(from_grid, to_grid, placeNum);
end

--是否在使用网络
function CanUseNet()
	if ClientMgr:isSharingOWorld() then		
		ShowGameTips(GetS(8), 3);
		return false;
	end
	return true;
end

--游戏退到后台的相关处理
function GameStop()
	if ClientCurGame:isInGame() then
		if IsRoomOwner() then	--房主
			LeaveRoomType = 3;
			AccountManager:sendToClientKickInfo(3);	
			SendMsgWaitTime = 0.5;
		end
	end
end

--退出游戏的相关处理
function GameDestroy()
	local uin = AccountManager:getUin();
	if ClientMgr:getApiId() == 15 and uin > 1 then	--360
		local nickName = AccountManager:getNickName();
		local coinNum = AccountManager:getAccountData():getMiniCoin();
		ClientMgr:setSdkRoleInfo(nickName, "exitServer", uin, coinNum);
	end
end

--回到游戏
function GameResume()
	print("GameResume");
	Log("GameResume:"..tostring(ns_data.needRefreshMarketActivityUI));
	IsGamePause = false;
	if AccountManager:isLogin() and ns_data.needRefreshMarketActivityUI then
		ns_data.needRefreshMarketActivityUI = false;
		ns_ma.func.MarketActivityFrame_get_reward_list();
	end	
	GameEventQue:postGameResume();
end

--判断是否为新手地图
function IsNewbieWorld(worldId)
	if worldId == NewbieWorldId then
		return true;
	else
		return false;
	end	
end

--自动添加手持物品
function AutoAddCurShortCutItem(itemId)
	if ShortCut_SelectedIndex < 0 then return end

	local CurId = ClientBackpack:getGridItem(ShortCut_SelectedIndex+SHORTCUT_START_INDEX);
	if CurId ~= 0 then	--没用完或者耐久度还未为0
		return;
	end
	for i=1, 8 do
		local grid_index = SHORTCUT_START_INDEX+i-1;
		local packItemId = ClientBackpack:getGridItem(grid_index);
		if itemId == packItemId then
			CurMainPlayer:swapItem(grid_index, ShortCut_SelectedIndex+SHORTCUT_START_INDEX);
			return;
		end
	end

	for i=1, BACK_PACK_GRID_MAX do
		if i <= 30 then
			local grid_index = BACKPACK_START_INDEX+i-1;
			local packItemId = ClientBackpack:getGridItem(grid_index);
			if itemId == packItemId then
				CurMainPlayer:swapItem(grid_index, ShortCut_SelectedIndex+SHORTCUT_START_INDEX);
				return;
			end
		end
	end
end

--获得物品提示
function GetItemTips(itemId, num)
	if num <= 0 then return end

	local itemDef = DefMgr:getItemDef(itemId);
	if itemDef ~= nil then
		local text = GetS(650, itemDef.Name, num);
		UpdateTipsFrame(text, 0);
	end
end

--根据Id设置Icon
function SetItemIcon(icon, itemId)
	local itemDef
	
	-- Block的Item
	itemDef = ModEditorMgr:getBlockItemDefById(itemId);
	if itemDef == nil then
		itemDef = ModEditorMgr:getItemDefById(itemId);
	end
	if itemDef == nil then
		itemDef = DefMgr:getItemDef(itemId);
	end
	
	if itemDef and itemDef.Icon and itemDef.Icon ~= "" and string.find(itemDef.Icon, "%*") then
		itemId = tonumber(string.sub(itemDef.Icon,2, -1)) or 0;
	end
	
	if itemDef and itemDef.Icon and itemDef.Icon ~= "" and string.sub( itemDef.Icon, 1, 2 ) == "hf" then
		itemId = tonumber(string.sub(itemDef.Icon, 3)) or 0;
		local texture_path = getHeadFrameFileName( itemId )    --人物头像框
		icon:SetTexture(texture_path, true)
		return
	end	
	local u = 0;
	local v = 0;
	local width = 0;
	local height = 0;
	local r = 255;
	local g = 255;
	local b = 255;
	h, u, v, width, height, r, g, b = ClientMgr:getItemIcon(itemId, u, v, width, height, r, g, b);
	icon:SetTextureHuires(h);
	icon:SetTexUV(u, v, width, height);
	icon:SetColor(r, g, b);
end

function SetActorIcon(icon, monsterId)
	local def = ModEditorMgr:getMonsterDefById(monsterId);
	if def == nil then
		def = DefMgr:getMonsterDef(monsterId);
	end

	local textureId = "109";	--默认的icon
	if def then
		if def.Icon and def.Icon ~= "" then
			textureId = def.Icon;
		else
			textureId = def.ID;
		end
	end

	icon:SetTexture("ui/roleicons/"..textureId..".png", true);
end

--按物品it设置对应的texture
function  g_SetItemTexture( item_, id_ )
	local itemDef = DefMgr:getItemDef(id_);
	local texture_path;	
	if  itemDef and  itemDef.Icon then		
		local first_ = string.sub( itemDef.Icon, 1, 1 );
		if       first_ == '@' then  
			texture_path = "ui/rideicons/" .. string.sub(itemDef.Icon,2) .. ".png";   --坐骑
		elseif  first_ == '#' then
			texture_path = "ui/roleicons/" .. string.sub(itemDef.Icon,2) .. ".png";   --人物头像
		elseif  first_ == 'h' then
			if  string.sub( itemDef.Icon, 1, 2 ) == "hf" then
				texture_path = getHeadFrameFileName( string.sub(itemDef.Icon,3) )   --人物头像框
			end
		elseif  first_ == '$' or first_ == "["  or first_ == '<' then
			Log("call SetItemIcon =" .. id_ );
			SetItemIcon( item_, id_ );     --3d物品			
		else
			if not itemDef.Icon or #itemDef.Icon == 0 then
				SetItemIcon( item_, id_ );     --3d物品
			else
				texture_path = "items/" .. itemDef.Icon .. ".png";   --普通item
			end
		end

		if  texture_path then
			item_:SetTexUV(0,0,0,0);
			item_:SetTexture(texture_path);
		end
		
	end
end


--角色拥有的Item的数量
function GetItemNum2Id(itemId, group)
	local num = 0;
	if itemId == 14001 then
		num = math.floor(MainPlayerAttrib:getExp()/EXP_STAR_RATIO);
	else
		for i=1,BACK_PACK_GRID_MAX do
			local grid_index = i + BACKPACK_START_INDEX - 1;
			local id = ClientBackpack:getGridItem(grid_index);
			if id > 0 and id == itemId then
				num = num + ClientBackpack:getGridNum(grid_index);
			elseif group then
				local def = DefMgr:getItemDef(id);
				if def and def.ItemGroup > 0 and def.ItemGroup == itemId then
					num = num + ClientBackpack:getGridNum(grid_index);
				end
			end
		end

		for i=1,MAX_SHORTCUT do
			local grid_index = i + SHORTCUT_START_INDEX - 1;
			local id = ClientBackpack:getGridItem(grid_index);
			if id > 0 and id == itemId then
				num = num + ClientBackpack:getGridNum(grid_index);
			elseif group then
				local def = DefMgr:getItemDef(id);
				if def and def.ItemGroup > 0 and def.ItemGroup == itemId then
					num = num + ClientBackpack:getGridNum(grid_index);
				end
			end
		end
	end

	return num;
end

--MD5测试
--[[
function Md5Test(md1, md2)
	local text = "md1:"..md1.."md2:"..md2;
	getglobal("RSConnectLostFrameDesc"):SetText(text, 255, 255, 255);
	getglobal("RSConnectLostFrame"):Show();
	getglobal("RSConnectLostFrame"):SetClientUserData(0, 1);
end
]]

-- 联机断开时给予广告奖励
local function ConnectLostWatchAdGetAward(position_id)
	Log("local ConnectLostWatchAdGetAward position_id = "..position_id);
	if t_ad_data.canShow(position_id) then
		local adTips = getglobal("RSConnectLostFrameADTips");
		if 6 == position_id then
			adTips:SetText(GetS(4929));
		elseif 8 == position_id then
			adTips:SetText(GetS(4898));
		end
		adTips:Show();
		getglobal("RSConnectLostFrameWatchADBtn"):Show();
		getglobal("RSConnectLostFrameConfirmBtn"):SetPoint("bottom", "RSConnectLostFrameChenDi", "bottom", -125, -16);
		StatisticsAD('show', position_id);
		if AccountManager.ad_show then
			AccountManager:ad_show(position_id);
		end
	end
end

--联机断开连接
function RSConnectLost(cause)
	if cause == 3 then
		ShowGameTips(GetS(4985), 3)
	else
		getglobal("RSConnectLostFrameADTips"):Hide();
		getglobal("RSConnectLostFrameWatchADBtn"):Hide();
		getglobal("RSConnectLostFrameConfirmBtn"):SetPoint("bottom", "RSConnectLostFrameChenDi", "bottom", 0, -16);
		if not getglobal("RSConnectLostFrame"):IsShown() then
			local text = ""
			if cause == 0 then	--踢出房间
				text = GetS("134");
				ConnectLostWatchAdGetAward(8);	--广告
			elseif cause == 1 then	--房间断连
				text = GetS("135");
				t_ad_data.onlineRoomFailNum = t_ad_data.onlineRoomFailNum + 1;
				ConnectLostWatchAdGetAward(6);	--广告
			elseif cause == 2 then	--房主关闭房间
				text = GetS("136");
			elseif cause == 4 then --房间人数已满
				text = GetS("566");
			elseif cause == 5 then	--被拉黑了
				text = GetS("1507");
			elseif cause == 6 then	--房间正在加载过程
				text = GetS("8033");
			elseif cause == 99 then --load地图错误
				text = GetS("137");
			else
				text = GetS("135").."("..tostring(cause)..")";
			end
			if not IsCustomGameEnd and RecordPkgMgr:isRecordPlaying() == false then
				getglobal("RSConnectLostFrameDesc"):SetText(text, 98, 65, 48);
				getglobal("RSConnectLostFrame"):Show();
				getglobal("RSConnectLostFrame"):SetClientUserData(0, cause);
			end
		end
	end
end

--特殊物品使用随机
function RandomUseSpecialItem(itemid)
	local t_Chest = {};
	--找出所有符合itemid的chest项
	for i=1, 100 do
		local chestDef = DefMgr:getChestDef(itemid*100+i);
		if chestDef ~= nil then
			table.insert(t_Chest, chestDef);
		end
	end


	if #(t_Chest) <= 0 then
		return -1, 0;
	else						--随机出一条符合itemid的chest项
		local chestDef = nil;
		local t_Prob = {};
		local total = 0;
		for i=1, #(t_Chest) do
			total = total + t_Chest[i].GroupOdds;
			table.insert(t_Prob, total);
		end
		if total == 0 then
			total = 1;
		end
		local randomNum = math.random(0, total-1);
		for i=1, #(t_Prob) do
			if randomNum < t_Prob[i] then
				chestDef = t_Chest[i];
				break;
			end
		end

		if chestDef ~= nil then			--在chest项随机出一个物品
			local t_Prob = {};
			local total = 0;
			for i=1, 10 do
				if chestDef.ItemID[i-1] ~= 0 then
					total = total + chestDef.ItemOdds[i-1];
					table.insert(t_Prob, {Total=total, Index=i});
				end		
			end
			if total == 0 then
				total = 1;
			end
			local randomNum = math.random(0, total-1);
			local itemId = -1;
			local itemNum = 0;
			for i=1, #(t_Prob) do
				if randomNum < t_Prob[i].Total then
					itemId = chestDef.ItemID[t_Prob[i].Index-1];
					itemNum = chestDef.ItemNum[t_Prob[i].Index-1];
					break;
				end
			end
			return itemId, itemNum;
		else
			return -1, 0;
		end
	end	
end

--背包帐号物品直接使用
function AccountItemUse(grid_index, itemId, player)
	if itemId > 0 then
		local itemNum = 1;
		if itemId == 12949 then		--角色解锁道具使用			
			local randomNum = math.random(0, 99)
			if randomNum > 50 then
				itemId = RandomGetUnlockRoleItem();
				if itemId < 0 then
					itemId, itemNum = RandomUseSpecialItem(itemId)
				end
			else
				itemId, itemNum = RandomUseSpecialItem(itemId)
			end
		end
		if player ~= nil then
			player:useSpecialItem(grid_index, itemId, itemNum);
		else
			ShowGameTips("player is nil", 3)
		end
	end		
end

--检查是否有敏感词并提示
function ReplaceFilterString(content)
	return DefMgr:filterString(content);
end

function CheckFilterString(content)
	if DefMgr:checkFilterString(content) then
		ShowGameTips(GetS(121), 3);
		return true;
	end
	return false;
end

--是否为房主
function IsRoomOwner()
	if ClientCurGame:isInGame() then
		local gameType = AccountManager:getMultiPlayer();
		if gameType == 1 or gameType == 3 then
			return true;
		else
			return false;
		end
	else
		return false;
	end
end

-- 是否为客机（主机、客机、单机三种状态）
function IsRoomClient()
	if ClientCurGame:isInGame() then
		local gameType = AccountManager:getMultiPlayer();
		if gameType == 2 then
			return true;
		else
			return false;
		end
	else
		return false;
	end
end

function GetPlayer2Model()
	local skinModel = AccountManager:getRoleSkinModel();
	local model = AccountManager:getRoleModel();
	local myBool = true;
	if getglobal("HomeChestFrame"):IsShown() then
		myBool = false;
	else
		myBool = true;
	end
	local player = UIActorBodyManager:getRoleBody(model-1, myBool);
	if skinModel > 0 then
		player = UIActorBodyManager:getSkinBody(skinModel, myBool);
	end

	local seatID = SeatInfoControl:GetPlayUseSeatID();
	if seatID and seatID > 0 then
		local seatInfo = SeatInfoControl:GetPlayUseSeatInfo(); 
		player = UIActorBodyManager:getAvatarBody(97, myBool);

		if seatInfo and seatInfo.texture and gFunc_isStdioFileExist(seatInfo.texture) then
			UIActorBodyManager:resetAcotorTexture(97, seatInfo.texture);
			player:hideAvatarPartModel(1);
			player:hideAvatarPartModel(4);
			player:hideAvatarPartModel(6);
		else
			SetDefaultAvatarModel(player);
		end

		if seatInfo and seatInfo.skin then
			for k, v in pairs(seatInfo.skin) do
				if v.cfg.ModelID <= 5 or (v.skin and v.skin.ExpireTime and not PartIsExpire(v.skin.ExpireTime)) then
					if v.cfg.Part == 2 then
						player:exchangePartFace(v.cfg.ModelID, v.cfg.Part, true);
					else
						player:addAvatarPartModel(v.cfg.ModelID, v.cfg.Part);
					end

					if v.skin.Data and v.skin.Data.DyeInfo and next(v.skin.Data.DyeInfo) then
						for p, q in pairs(v.skin.Data.DyeInfo) do
							local blockInfo = q;
							if #blockInfo == 4 then
								player:alterAvatarPartColor(blockInfo[2], 
															blockInfo[3],
															blockInfo[4],
															v.cfg.Part,
															v.cfg.ModelID,
															blockInfo[1]);
							end
						end
					end
				end
			end
		end	
		
		if seatInfo and seatInfo.scale then
			player:setScale(seatInfo.scale)
		end
	end
	return player;
end


function GetPlayer2ModelByNum( model, skinModel )
	local myBool = true;
	if getglobal("HomeChestFrame"):IsShown() then
		myBool = false;
	else
		myBool = true;
	end

	local player = nil;
	if skinModel > 0 then
		player = UIActorBodyManager:getSkinBody(skinModel, myBool);
	end

	if not player then
		if skinModel > 0 then
			ShowGameTips(GetS(267), 3);
		end
		player = UIActorBodyManager:getRoleBody(model-1, myBool);
	end

	return player;
end



--type 1好友 2查看的玩家 3粉丝
function GetOtherPlayer2Uin(uin, type)
	local skinModel = 0;
	local model = 1;

	if type == 1 then
		local buddyDetail = BuddyManager:getBuddyDetailByUin(uin);
		if buddyDetail ~= nil then
			skinModel = buddyDetail.skinid;
			model = buddyDetail.model;
		end
	elseif type == 2 then
		local buddyInfo =  BuddyManager:getWatchBuddyInfo();
		if buddyInfo ~= nil then
			skinModel = buddyInfo:getSkinMode();
			model = buddyInfo:getModel();
		end
	elseif type == 3 then
		local fansInfo = AccountManager:getFansInfo(0, uin);
		if fansInfo ~= nil then
			skinModel = fansInfo.skin;
			model = fansInfo.model;
		end
	end


	local player = nil;
	if skinModel > 0 then
		player = UIActorBodyManager:getSkinBody(skinModel);
	end

	if not player then		
		if skinModel > 0 then
			ShowGameTips(GetS(267), 3);
		end
		player = UIActorBodyManager:getRoleBody(model-1);
	end


	return player;
end


function GetHeadIconIndex(model, skinid)
	local headIndex = model  or AccountManager:getRoleModel();
	local skinModel = skinid or AccountManager:getRoleSkinModel();

	if skinModel > 0 then
		local skinDef = DefMgr:getRoleSkinDef(skinModel);
		if skinDef ~= nil then
			headIndex = skinDef.Head;
		end
	end

	return headIndex;
end

function NoBindAccountPayMsgBox()
	MessageBox(9, GetS(3135));
	getglobal("MessageBoxFrame"):SetClientString( "没绑定帐号充值" );
end

function IsSameDay(t1, t2)
	local day1 = math.floor(t1/86400);
	local day2 = math.floor(t2/86400);

	if day1 == day2 then
		return true;
	else
		return false;
	end
end

--自己的Uin
function GetMyUin()
	local uin = AccountManager:getUin();
	if uin == 1 then
		uin = "***";	
	end
	uin = getShortUin(uin);	
	return uin;
end

function hasUpdate2ShareVersion(owid, version)
	local num = AccountManager:getMyWorldList():getNumWorld();
	for i=1, num do
		local worldInfo = AccountManager:getMyWorldList():getWorldDesc(i-1);
		if worldInfo.fromowid == owid and version > worldInfo.shareVersion then
			return true;
		end
	end

	return false;
end

--请求截图
function GameSnapshot(isInit)
	local gameType = AccountManager:getMultiPlayer();
	if ClientCurGame:isInGame() and gameType ~= 2 then	
		if isInit then		--打开界面的时候
			if not Snapshot:loadMyWorldThumb(CurWorld:getOWID()) then	--没有截图
				Snapshot:requestSnapshot();
				return "no_thumb";
			end
		else				--手动截图
			Snapshot:requestSnapshot();
		end
		--[[
		if AccountManager:isOWSnapLocked(CurWorld:getOWID()) then			
			Snapshot:loadMyWorldThumb(CurWorld:getOWID())
		else
			Snapshot:requestSnapshot();
		end
		]]
	end
	
	return nil;
end	

--统计创建世界事件
function StatisticsWorldCreationEvent(worldType)
	if worldType == 0 then --冒险模式
		ClientMgr:statisticsGameEvent("SurvivalWorld");
		ClientMgr:statisticsGameEvent("EnterSurviveWNum");
	elseif worldType == 1 then --创造模式
		ClientMgr:statisticsGameEvent("CreateWorld");
		ClientMgr:statisticsGameEvent("EnterCreateWNum");
	elseif worldType == 2 then --极限模式
		ClientMgr:statisticsGameEvent("ExtremityWorld");
		ClientMgr:statisticsGameEvent("EnterExtremityWNum");
	elseif worldType == 4 then --玩法模式
		ClientMgr:statisticsGameEvent("GameMakerWorld");
		ClientMgr:statisticsGameEvent("EnterGameMakerWNum");
	end
	--首次创建地图
	if ClientMgr:getStatistics("createworlds") == 1 then
		ClientMgr:statisticsGameEvent("CreateFirstWorld", "worldType", tostring(worldType));
	end
end

--迷你豆是否足够
function IsMiniBeanEnough(needNum)
	local hasBean = AccountManager:getAccountData():getMiniBean();
	if hasBean >= needNum then
		return true
	else
		ShowGameTips(GetS(385), 3);
		getglobal("BeanConvertFrame"):Show();
	end
end

function SetGameModelIcon(icon, type)
	if type == 0 then	--生存模式
		icon:SetTexUV(822, 84, 76, 76);
	elseif type == 1 then	--创造模式
		icon:SetTexUV(901, 84, 76, 76);
	elseif type == 2 then	--极限模式
		icon:SetTexUV(750, 1, 72, 73);
	elseif type == 3 then	--创造转生存
		icon:SetTexUV(901, 84, 76, 76);
	elseif type == 4 then	--编辑模式
		icon:SetTexUV(8, 155, 75, 75);
	elseif type == 5 then	--玩法模式
		icon:SetTexUV(8, 155, 75, 75);
	end
end
function SetVideoModeIcon(iconNormal,iconPushedBG,type)
	if type == 9 and RecordPkgMgr:canRecordVideo() then   --录像模式
		iconNormal:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
		iconNormal:SetTexUV("wdcc_icon_dclx.png");
		iconPushedBG:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
		iconPushedBG:SetTexUV("wdcc_icon_dclx.png");
	else
		iconNormal:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
		iconNormal:SetTexUV("cdbf_icon01.png");
		iconPushedBG:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
		iconPushedBG:SetTexUV("cdbf_icon01.png");
	end
end
function GetLabel2Owtype(type)
	if type == 0 then	--生存
		return 2;
	elseif type == 1 then	--创造
		return 3;
	elseif type == 2 then	--极限生存
		return 2;
	elseif type == 3 then	--创造转生存
		return 3;
	elseif type == 4 then	--玩法编辑
		return 3;
	elseif type == 5 then	--玩法
		return 3;
	elseif type == 9 then   --录像
		return 9;
	end
	
	return 2;
end

function GetFuncState(funcname)
	local funcSwitchDef = DefMgr:getFuncSwitchDef(ClientMgr:getApiId());
	if funcSwitchDef ~= nil then
		if string.find(funcname, "Share") then 		--分享
			return funcSwitchDef.Share == 1;
		elseif string.find(funcname, "AccSwitch") then 	--帐号切换
			return funcSwitchDef.AccSwitch == 1;
		elseif string.find(funcname, "AccEncode") then 	--帐号加密
			return funcSwitchDef.AccEncode == 1;
		elseif string.find(funcname, "SmsPay") then 	--短信充值
			return funcSwitchDef.SmsPay == 1;
		elseif string.find(funcname, "SdkPay") then 	--SDK充值
			return funcSwitchDef.SdkPay == 1;
		elseif string.find(funcname, "HomeChest") then 	--家园
			return funcSwitchDef.HomeChest == 1;
		elseif string.find(funcname, "FeedBack") then 	--问题反馈
			return funcSwitchDef.FeedBack == 1;
		elseif string.find(funcname, "Reservation") then --预约分享
			return funcSwitchDef.Reservation == 1;
		elseif string.find(funcname, "MobileBinding") then 	--绑定手机
			return funcSwitchDef.MobileBinding == 1;
		elseif string.find(funcname, "EmailBinding") then 	--绑定邮箱
			return funcSwitchDef.EmailBinding == 1;
		elseif string.find(funcname, "SecurityBinding") then 	--安全绑定
			return funcSwitchDef.SecurityBinding == 1;
		elseif string.find(funcname, "QQWalletPay") then 	--QQ钱包支付
			return funcSwitchDef.QQWalletPay == 1;
		end 
	end

	return true;
end

function ShowQQVipBtn()
	return ClientMgr:getApiId() == 47 or ClientMgr:getApiId() == 101 or ClientMgr:getApiId() == 116 or ClientMgr:getApiId() == 109 or ClientMgr:getApiId() == 999;  --QQ大厅移动版、QQ大厅PC版、QQ空间PC版
end

function UpdateVipIcons(vipInfo, uiVipIcon1, uiVipIcon2)
	if vipInfo==nil then
		vipInfo = {vipType=0, vipLevel=0, vipExp=0};
	end
	local totalIcons = 0;

	local viptype = vipInfo.vipType;

	if (ClientMgr:getApiId()==47 or ClientMgr:getApiId()==101 or ClientMgr:getApiId()==116) then  --qq大厅渠道

		if isBlueVip(vipInfo) and vipInfo.vipLevel>=1 and vipInfo.vipLevel<=8 then  --显示qq蓝钻

			if viptype == VIP_QQ_BLUE or viptype == VIP_QQ_BLUE_YEARLY then
				uiVipIcon1:SetTexUV("vip_qq_blue_"..tostring(vipInfo.vipLevel));
			elseif viptype == VIP_QQ_BLUEDELUXE or viptype == VIP_QQ_BLUEDELUXE_YEARLY then
				uiVipIcon1:SetTexUV("vip_qq_blue2_"..tostring(vipInfo.vipLevel));
			end
			uiVipIcon1:Show();
			totalIcons = totalIcons + 1;

			if viptype==VIP_QQ_BLUE_YEARLY or viptype==VIP_QQ_BLUEDELUXE_YEARLY then
				uiVipIcon2:SetTexUV("vip_qq_blue_year");
				uiVipIcon2:Show();
				totalIcons = totalIcons + 1;
			else
				uiVipIcon2:Hide();
			end
		else  --非vip
			uiVipIcon1:Hide();
			uiVipIcon2:Hide();
		end

	elseif ClientMgr:getApiId()==109 then --qq空间渠道

		if isYellowVip(vipInfo) and vipInfo.vipLevel>=1 and vipInfo.vipLevel<=8 then  --显示qq黄钻

			if viptype == VIP_QQ_YELLOW or viptype == VIP_QQ_YELLOW_YEARLY then
				uiVipIcon1:SetTexUV("vip_qq_yellow_"..tostring(vipInfo.vipLevel));
			elseif viptype == VIP_QQ_YELLOWDELUXE or viptype == VIP_QQ_YELLOWDELUXE_YEARLY then
				uiVipIcon1:SetTexUV("vip_qq_yellow2_"..tostring(vipInfo.vipLevel));
			end
			uiVipIcon1:Show();
			totalIcons = totalIcons + 1;

			if viptype==VIP_QQ_YELLOW_YEARLY or viptype==VIP_QQ_YELLOWDELUXE_YEARLY then
				uiVipIcon2:SetTexUV("vip_qq_yellow_year");
				uiVipIcon2:Show();
				totalIcons = totalIcons + 1;
			else
				uiVipIcon2:Hide();
			end
		else  --非vip
			uiVipIcon1:Hide();
			uiVipIcon2:Hide();
		end

	else --其他渠道，不显示vip图标		
		uiVipIcon1:Hide();
		uiVipIcon2:Hide();
	end

	local offset = 0;
	if totalIcons > 0 then
		offset = totalIcons * 24 + 2;
	end

	return {iconNum=totalIcons, nextUiOffsetX=offset};
end

function UpdateAccountVipIcons(uiVipIcon1, uiVipIcon2)
	local vipinfo = AccountManager:getAccountData():getVipInfo();
	return UpdateVipIcons(vipinfo, uiVipIcon1, uiVipIcon2);
end

--通过名字获取房员uin,不靠谱（名字可以重）
function GetRoomPlayerUin2Name(name)
	if ClientCurGame.getNumPlayerBriefInfo then
		local num = ClientCurGame:getNumPlayerBriefInfo();
		for i=1, 5 do
			if i <= num then
				local briefInfo = ClientCurGame:getPlayerBriefInfo(i-1);

				if briefInfo.nickname == name then
					return briefInfo.uin;
				end
			end
		end
	end

	return 0;
end

function debugBreak()
	ClientMgr:debugBreak();
end

function debugPrintStack()
	Log(debug.traceback());
end

function GetS(id, ...)
	if id ==  nil then
		return "id is nil";
	end
	--新服务器默认的错误码提示
	if type(id) == 'string' and string.sub(id, 1, 10) == "@ErrorCode" then
		local s_id = string.gsub(id, "@ErrorCode", "");
		if s_id then
			Log('GetS:'..s_id);
			local id = tonumber(s_id) or 0;
			local text = DefMgr:getStringDef(282).."("..id..")";
			return text;
		else
			Log('GetS s_id is nil');
			--return DefMgr:getStringDef(282);
		end
	end

	if not tonumber(id) then print(' ========= 奇怪的string id ==========', id, debug.traceback()) end 
		
	local s = DefMgr:getStringDef(tonumber(id))
	for i=1, #arg do
		s = string.gsub(s, "@"..i, arg[i])
	end
	return s
end

--
-- layout functions
--
function DoLayout_ListV(layout_ui_names, spacing)
	local prev_ui = nil;

	local first_ui = getglobal(layout_ui_names[1]);
	
	for i = 1, #(layout_ui_names) do
		local obj = getglobal(layout_ui_names[i]);
		if obj and obj:IsShownSelf() then
			if prev_ui then
				obj:SetPoint("top", prev_ui:GetName(), "bottom", 0, spacing);
				obj:CalAbsRect();
			else
				if obj ~= first_ui then
					obj:SetPoint("top", first_ui:GetName(), "top", 0, 0);
				end
			end
			prev_ui = obj;
		end
	end
end

function DoLayout_ListV_InContainer(container_name, entry_names, padding_top, spacing)
	local first_ui = nil;
	local y = padding_top;
	
	for i = 1, #entry_names do
		local obj = getglobal(entry_names[i]);
		if obj and obj:IsShownSelf() then
			if first_ui == nil then
				first_ui = obj;
				obj:SetPoint("top", container_name, "top", 0, y);
			else
				obj:SetPoint("top", container_name, "top", 0, y);
			end
			obj:CalAbsRect();
			y = y + obj:GetHeight() + spacing;
		end
	end
end

function DoLayout_ListH(layout_ui_names, spacing)
	local prev_ui = nil;

	local first_ui = getglobal(layout_ui_names[1]);
	
	for i = 1, #(layout_ui_names) do
		local obj = getglobal(layout_ui_names[i]);
		if obj and obj:IsShownSelf() then
			if prev_ui then
				obj:SetPoint("left", prev_ui:GetName(), "right", spacing, 0);
				obj:CalAbsRect();
			else
				if obj ~= first_ui then
					obj:SetPoint("left", first_ui:GetName(), "left", 0, 0);
				end
			end
			prev_ui = obj;
		end
	end
end

function CountShownObjs(layout_ui_names)
	local c = 0;
	for i = 1, #(layout_ui_names) do
		local obj = getglobal(layout_ui_names[i]);
		if obj and obj:IsShownSelf() then
			c = c + 1;
		end
	end
	return c;
end

--return table: {m_nLeft=123,m_nTop=456,m_nRight=789,m_nBottom=123}
function GetBounding(layout_ui_names)
	local xmin = 99999;
	local ymin = 99999;
	local xmax = -99999;
	local ymax = -99999;
	for i = 1, #(layout_ui_names) do
		local obj = getglobal(layout_ui_names[i]);
		if obj and obj:IsShown() then
			obj:CalAbsRect();
			local r = obj:getAbsRect();
			if r.m_nLeft < xmin then
				xmin = r.m_nLeft;
			end
			if r.m_nRight > xmax then
				xmax = r.m_nRight;
			end
			if r.m_nTop < ymin then
				ymin = r.m_nTop;
			end
			if r.m_nBottom > ymax then
				ymax = r.m_nBottom;
			end
		end
	end
	return {m_nLeft=xmin, m_nTop=ymin, m_nRight=xmax, m_nBottom=ymax};
end

function GetBoundingHeight(layout_ui_names)
	local r = GetBounding(layout_ui_names);
	if r.m_nBottom - r.m_nTop >= 0 then
		return r.m_nBottom - r.m_nTop;
	else
		return 0;
	end
end

--
-- lua bit operations, see http://lua-users.org/wiki/BitwiseOperators
--

-- p >= 1
function bit(p)
  return 2 ^ (p - 1)  -- 1-based indexing
end

-- Typical call:  if hasbit(x, bit(3)) then ...
function hasbit(x, p)
  return x % (p + p) >= p       
end

function setbit(x, p)
  return hasbit(x, p) and x or x + p
end

function clearbit(x, p)
  return hasbit(x, p) and x - p or x
end

function IsBuddy(uin)
	if uin == 1000 then
		return true;
	end

	return BuddyManager:isBuddy(uin);
end

function SetCurEditBox(editboxName)
	if ClientMgr:isPC() then
		local edit = getglobal(editboxName);
		if edit ~= nil then
			UIFrameMgr:setCurEditBox(edit);
		end
	end
end

function escape(w)
	if w then
		pattern="[^%w%d%._%-%* ]"
		s=string.gsub(w,pattern,function(c)
			local c=string.format("%%%02X",string.byte(c))
			return c
		end)
		s=string.gsub(s," ","+")
		return s
	end

	return w;
end

function unescape(w)
	if w then
		s=string.gsub(w,"+"," ")
		s,n = string.gsub(s,"%%(%x%x)",function(c)
			return string.char(tonumber(c,16))
		end)
		return s
	end

	return "";
end

function bool_to_number(b)
	if b == true then
		return 1;
	else
		return 0;
	end
end

function number_to_bool(n)
	if n ~= 0 then
		return true;
	else
		return false;
	end
end

-- return true_value if condition
function iif(condition, true_value, false_value)
	if condition then
		return true_value;
	else
		return false_value;
	end
end

function string.startswith(String,Start)
   return string.sub(String,1,string.len(Start))==Start
end

function string.endswith(String,End)
   return End=='' or string.sub(String,-string.len(End))==End
end

function clamp(value, min, max)
	if min~=nil and value < min then
		return min;
	elseif max~=nil and value > max then
		return max;
	else
		return value;
	end
end

function table.num_pairs(t)
	local count = 0;
	for k,v in pairs(t) do
		count = count + 1;
	end
	return count;
end

function GVoiceApplyMsgKeySuc()
	if ClientCurGame:isInGame() then
		if AccountManager:getMultiPlayer() > 0 then
			SetGVoiceBtnState();
		end
	end
end

function OnGVoiceJoinRoom(code)
	if code ~= 1 then
		ShowGameTips( GetS(3675, code) );
	else
		statisticsGameEvent(802);
		if ClientCurGame:isInGame() then
			if AccountManager:getMultiPlayer() > 0 then
				if IsNationalVoice() and IsRoomOwner() then
					GVoiceMgr:setNationalRole(1);
				end
				SetAllForbidSpeakerBtnStatus();
				SetGVoiceBtnState();
				if not RoomInteractiveData.waitSwitchVoiceRoom then
					ShowGameTips( GetS(3676, code) );
				end
				getglobal("GVoiceJoinRoomBtn"):Hide();
			end
		end
	end

	if getglobal("RoomUIFrameSet"):IsShown() then
		UpdateRoomSetVoiceInfo();
	end

	if RoomInteractiveData.waitSwitchVoiceRoom then
		RoomInteractiveData.waitSwitchVoiceRoom = false;
	end
end

function OnGVoiceQuitRoom(code)
	if RoomInteractiveData.waitSwitchVoiceRoom then
		if code == 6 then		--退出成功
			if GVoiceMgr:joinVoiceRoom() ~= 0 then
				RoomInteractiveData.waitSwitchVoiceRoom = false;
			end
		else
			RoomInteractiveData.waitSwitchVoiceRoom = false;
		end
	end
end

function IsAndroidBlockark()
	local apiId = ClientMgr:getApiId();
	return apiId == 303 or apiId == 310 or apiId == 399;
end

--苹果平台
function IsIosPlatform()
	local apiId = ClientMgr:getApiId();
	return apiId == 345 or apiId == 45 or apiId == 52 or apiId == 53;
end

--苹果分包审核
function IsInIosSpecialReview()
	if Ogre__GetSpecialReviewMode then
		return Ogre__GetSpecialReviewMode() > 0;
	end
	--if ClientMgr:getApiId() == 52 then
	--	return false;
	--elseif ClientMgr:getApiId() == 53 then
	--	return os.time() < os.time({year=2017,month=6,day=4,hour=10,minute=0});
	--end
	return false;
end

--由于apiId登录失败的提示
function ShowTipsLoginFailByApiId(apiId)
	local index = 5000+apiId;
	local str = GetS(5000, GetS(index));
	if str and str ~= "" then
		ShowGameTips(str);
	else
		ShowGameTips("此迷你号所属平台为"..apiId);
	end
end


--e.g. CheckVersionMatch("0.14.6", ">=0.15.0") -> false
--e.g. CheckVersionMatch("0.14.6", "==0.15.0") -> false
function CheckVersionMatch(version, versionMatchStr)
	local cond, condverion = string.match(versionMatchStr, "([<=>]+)(.+)");
	if cond and condverion and version then
		condverion = ClientMgr:clientVersionFromStr(condverion);
		version = ClientMgr:clientVersionFromStr(version);
		if cond=='<' then
			return version < condverion;
		elseif cond=='<=' then
			return version <= condverion;
		elseif cond=='>' then
			return version > condverion;
		elseif cond=='>=' then
			return version >= condverion;
		elseif cond=='=' or cond=='==' then
			return version == condverion;
		end
	end

	return false;
end


function IsBetaEnv()
	local env = ClientMgr:getGameData("game_env");
	if env == 2 or env == 12 or env == 399 then
		return true
	else
		return false;
	end
end

function IsDecimal(x)
	if type(x) == 'number' then
		if math.floor(x)<x then
			return true;
		end
	end

	return false;
end

function IsOverseasVer()
	local apiId = ClientMgr:getApiId();
	return apiId >=300 and apiId ~= 999;
end

function WatchADNetworkTips(callback, callback_data)
	if ClientMgr:getNetworkState() == 2 then
		SetLongMsgboxFrame({title=GetS(4934), content=GetS(4935), leftname=GetS(4838), rightname=GetS(4059)}, callback, callback_data);

		return false;
	end

	return true;
end

function IsMiniCps(apiId)
	local t_cpsApiId = {62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80, 81}
	for i=1, #(t_cpsApiId) do
		if apiId == t_cpsApiId[i] then
			return true;
		end
	end
	return false;
end

function IsShouQChannel(apiId)
	
	if ClientMgr:getVersionParamInt("ShouQSDKEnabled", 0) == 1 then
		return true;
	end

	return false;
end

function SecondTransforDesc(sec)
	local text="";
	
	local hour = math.floor( sec/3600 );
	if hour > 0 then
		text = hour..GetS(4088);
	end

	local remain = sec-hour*3600;
	local min = math.floor( remain/60 );
	if min > 0 then
		text = text..min..GetS(4975);
	end

	local s = remain-min*60;
	if s > 0 then
		text = text..s..GetS(4975);
	end

	return text;
end

function ResetScreenSize(screenWidth, screenHeight)
	local scale = UIFrameMgr:GetScreenScale();	
	
	local wScale = screenWidth/1480;
	local hScale = screenHeight/720;

	local texScale = wScale > hScale and wScale or hScale;

	local w = math.ceil(1480*texScale/scale);
	local h= math.ceil(720*texScale/scale);

	getglobal("LoginScreenFrameBkg"):SetSize(w, h);
end

function CheckPlayerInfo2EnterWorld(uin, model, geniusLv, skinId)
	Log("kekeke CheckPlayerInfo2EnterWorld");
	if IsLanRoom then return end

	if threadpool ~= nil then
		threadpool:work(function()
			if AccountManager.baseinfo_check then
				local t = {RoleInfo = {SkinID=skinId, Model=model, GenuisLv=geniusLv}};
				print("kekeke CheckPlayerInfo2EnterWorld", uin, t);
				if not AccountManager:baseinfo_check(uin, t) then
					AccountManager:requestRoomKickPlayer(uin);
				end
			end
	end);
	end
end

function CheckPlayerRideInfo2Summon(uin, horseId)
	Log("kekeke CheckPlayerRideInfo2Summon");
	if IsLanRoom then
		if ClientCurGame:isInGame() then
			ClientCurGame:summonAccountHorse(uin, horseId);
		end
		return
	end

	threadpool:work(function()
		if AccountManager.baseinfo_check then
			local t = {Riders = {{RiderID=horseId}}};
			print("kekeke CheckPlayerRideInfo2Summon", uin, t);
			if not AccountManager:baseinfo_check(uin, t) then
				AccountManager:requestRoomKickPlayer(uin);
			elseif ClientCurGame:isInGame() then
				ClientCurGame:summonAccountHorse(uin, horseId);
			end
		end
	end);
end

function ClientStarConvertSuccess()
	if StarConvertByRevive then
		StarConvertByRevive = false;
		if ClientCurGame:getMainPlayer():revive(1) then
			local deathFrame = getglobal("DeathFrame");
			deathFrame:Hide();
		end
	end
end

function GameNewIntent(schemejson)
	local t_scheme = JSON:decode(schemejson);
	-- ClientMgr:testForLogcat("GameNewIntent(): schemejson = " .. schemejson);

	if t_scheme and t_autojump_service then
		if t_scheme.type == 'join_room' then
			if not ClientCurGame:isInGame() and (getglobal("RoomFrame"):IsShown() or getglobal("CreateRoomFrame"):IsShown()) then
			-- if ClientCurGame and not ClientCurGame:isInGame() then
				t_autojump_service.play_together.anchorUin = t_scheme.uin;
				t_autojump_service.play_together.password = t_scheme.password;
				-- t_autojump_service.play_together.password = "chushou";

				Log("kekeke play_together uin:"..t_autojump_service.play_together.anchorUin.." pw:"..t_autojump_service.play_together.password);
				if t_autojump_service.play_together.anchorUin > 0 then
					getglobal("LoadLoopFrame3"):Show();
	                ShowGameTips(GetS(1103), 3);

					if AccountManager:isLogin() then
						Log('kekeke AutoJoinRoom login roomserver');
						t_autojump_service.play_together.LoginRoomServer();
					else
						t_autojump_service.play_together.OnRespPlayTogether("login_fail");
					end
				end
			else
				MessageBox(4, GetS(958));
			end

		elseif t_scheme.type == 'auz' then
			threadpool:work(function()
				Log("kekeke t_autojump_service.auz.Login");
				t_autojump_service.auz.Login(false);
			end)

		elseif t_scheme.type == 'standalone_game' then
			if not ClientMgr then return end
			if not ClientMgr.getWorldidByIntentFromowid then return end
			local owid = ClientMgr:getWorldidByIntentFromowid(t_scheme.fromowid);
			local loadmodflags = LuaInterface:band(LMF_Default, LuaInterface:bnot(LMF_ParseComponents));
			if not ModMgr or not ModMgr.loadWorldMods then return end
			ModMgr:loadWorldMods(tonumber(owid), tonumber(loadmodflags));
			getglobal("MiniLobbyFrame"):Hide();
			getglobal("LobbyFrame"):Hide();
			ShowLoadingFrame();
			if not ClientMgr.gotoGame then return end
			if not AccountManager or not AccountManager.requestEnterWorld then return end
			AccountManager:requestEnterWorld(tonumber(owid), false);

		elseif t_scheme.type == 'm' then
			MiniLobbyFrameCenterMiniWorks_OnClick();
			ShowMiniWorksMapDetailByMapID(t_scheme.i)

		elseif t_scheme.type == "skin" then 
			-- getglobal("NewStoreFrame"):Show();
			-- NewStoreFrame_LeftBtnState(1);
			-- NewStoreFrameSkinTabBtn_OnClick(1);
			-- ShowNewSkinInfo(tonumber(t_scheme.i));

		elseif t_scheme.type == "ride" then
			-- getglobal("NewStoreFrame"):Show();
			-- NewStoreFrame_LeftBtnState(2);
			-- NewStoreFrame_SelectRide(tonumber(t_scheme.i));

		elseif t_scheme.type == "role" then 
			-- getglobal("NewStoreFrame"):Show();
			-- NewStoreFrame_LeftBtnState(3);
			-- NewStoreFrame_SelectRoleHandle(tonumber(t_scheme.i));

		elseif t_scheme.type == 'avatar' then
			-- getglobal("NewStoreFrame"):Show();
			-- NewStoreFrame_LeftBtnState(1);
			-- NewStoreFrameSkinTabBtn_OnClick(2);

		elseif t_scheme.type == '_m' then
			--empty
			if t_scheme.luaString then
				local funcLuaString = loadstring(t_scheme.luaString);
				funcLuaString();
			end
		end
	end

end

---------------------手Q相关----------------
--绑定手Q_openId
function BindOpenId(openId)
	Log("kekeke BindOpenId");
	threadpool:work(function()
		if openId == "" then	--登录失败、取消登录
			WaitQQLoginResult = 1;
			return;
		else
			WaitQQLoginResult = 2;
		end
		OpenId = openId;
		local needUpdate = true;
		if AccountManager.other_baseinfo then
			local ret, baseInfo = AccountManager:other_baseinfo(AccountManager:getUin());
			print("kekeke BindOpenId baseInfo", baseInfo);

			if ret == ErrorCode.OK and baseInfo.extra.openid and baseInfo.extra.openid == openId then
				needUpdate = false;
			end
		end

		if AccountManager.update_openid and needUpdate then
			Log("kekeke update_openid:"..openId);
			AccountManager:update_openid(openId);
		end

		if getglobal("FriendFrame"):IsShown() then
			UpdateQQAuthorizeBtnState();
		end
	end);
end

function UserInfoResult(userinfo)
	Log("kekeke UserInfoResult userinfo"..userinfo);	
	WaitQQUserInfo = false;
	if userinfo and userinfo ~= "" then
		local info = JSON:decode(userinfo);
		vip.QQUserInfo = info.data;
		print("kekeke QQUserInfo", vip.QQUserInfo)
		local curIsVip = vip.isQQVip;

		if vip.QQUserInfo.is_svip > 0 then
			vip.isQQVip = true;
		else
			vip.isQQVip = false;
		end

		if curIsVip ~= vip.isQQVip then
			RemindOpenVipRedTag(); --更新一下提醒开通会员的红点
		end

		--通知服务器
		if vip.isQQVip then	
			WWW_ma_qq_member_action(OpenId, "is_qq_member_vip", 1, OnQQVipRewardState);
		end
	end
end

function OnQQVipRewardState(data)
	Log("OnQQVipRewardState");
	var_dump(data);
	WaitQQVipRewardState = false;

	local hasReward = false;
	for k, v in pairs(data) do
		if ns_ma.reward_list[k] then
			ns_ma.reward_list[k].stat = v.stat;
		else
			ns_ma.reward_list[k] = v;
		end

		if v.stat == 1 then		--有奖励
			hasReward = true;
		end
	end

	if getglobal("VipQQFrame"):IsShown() then
		Log("OnQQVipRewardState UpdateVipRewards");
		UpdateVipRewards();
	else
		getglobal("MiniLobbyFrameTopQQVipBtnRedTag"):Show();
	end
end

function GetOwnOpenId()
	local openId = "";
	if AccountManager.other_baseinfo then
		local ret, baseInfo = AccountManager:other_baseinfo(AccountManager:getUin());
		if ret == ErrorCode.OK and baseInfo.extra.openid then
			openId = baseInfo.extra.openid;
		end
	end

	return openId;
end

---------------------手Q相关 end----------------

function GetGameMapDesc()
	if not CurWorld then return "" end

	if CurWorld:isFreeMode() then
		return "free";
	elseif CurWorld:isSurviveMode() then
		return "survive";
	elseif CurWorld:isCreativeMode() or CurWorld:isCreateRunMode() then
		return "creative";
	elseif CurWorld:isExtremityMode() then
		return "extremity";
	elseif CurWorld:isGameMakerMode() then
		return "maker";
	elseif CurWorld:isGameMakerRunMode() then
		return "makerRun";
	end
end

function RandFetchTable(num,t) -- num 筛取个数，t 筛取源
    --pool = pool or {}
    --math.randomseed( tonumber(tostring(os.time()):reverse():sub(1,6)))
    local size = tonumber(#t);
    if num > size then
		Log("RandFetchTable num greater than #t")
		return nil;
	end

	local t_extract = {};
    for i=1,num do
        local rand = math.random(i,size)
        local tmp = t[rand] or rand -- 对于第二个池子，序号跟id号是一致的
        t[rand] = t[i] or i
        t[i] = tmp

        table.insert(t_extract, tmp)
    end

    return t_extract;
end

--字符串分割函数
--传入字符串和分隔符，返回分割后的table
function StringSplit(str, delimiter)
	if str==nil or str=='' or delimiter==nil then
		return nil
	end
	
    local result = {}
    for match in (str..delimiter):gmatch("(.-)"..delimiter) do
        table.insert(result, match)
    end
    return result;
end

