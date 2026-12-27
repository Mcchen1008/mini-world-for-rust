function OpenWindowOnBlock(blockid, x, y, z)
    if CurWorld:isCreativeMode() then return end

    local frame = nil;
    if blockid == 800 then
        frame = getglobal("CraftingTableFrame");
    elseif blockid == 833 then
        frame = getglobal("EnchantFrame");
        Enchant_Type = 2;
    elseif blockid == 824 then
        frame = getglobal("RepairFrame");
    elseif blockid == 753 then
        frame = getglobal("BeaconFrame");
    elseif blockid == 754 then
        frame = getglobal("RecordMusicFrame");
    elseif blockid == 2 then
        frame = getglobal("CommandBlockFrame");
    elseif blockid == 829 then
        frame = getglobal("BrewingStandFrame");
        GameEventQue:postOpenContainer(9300, 829);
    elseif blockid == 832 then
        OpenEnderBox();
    elseif blockid == 811 then
        OpenTrapChest();
        return;
    end

    if frame ~= nil then
        UIFrameMgr:frameShow(frame);
    end
end

--点击工作台
function CraftingTable_OnClick(x, y, z, toolid)
	if not CurWorld:isCreativeMode() then
		return false;
	end
	return true;
end

--点击附魔台
function EnchantTable_OnClick(x, y, z, toolid)
	if not CurWorld:isCreativeMode() then
		enchantframe = getglobal("EnchantFrame");

		Enchant_Type = 2;
		enchantframe:Show();
		--ClientCurGame:setOperateUI(true);
		return true;
	end
	return true;
end

--点击铁砧
function Anvil_OnClick(x, y, z, toolid)
	if not CurWorld:isCreativeMode() then
		repairframe = getglobal("RepairFrame");

		UIFrameMgr:frameShow(repairframe);
	--	repairframe:Show();
		--ClientCurGame:setOperateUI(true);
		bdata = CurWorld:getBlockData(x, y, z)
		stage = math.floor(bdata/4)
		dir = bdata - stage*4

		if stage > 2 then
			CurWorld:setBlockAll(x, y, z, 0, 0)
		else
			stage = stage + 1
			CurWorld:setBlockData(x, y, z, stage*4 + dir);
		end
		return true;
	end
	return true;
end

--点击熔炉
function Furnace_OnClick(x, y, z, toolid)
--[[
	if not CurWorld:isCreativeMode() then
		CurAttachedFurnace = CurWorld:getContainerMgr():getFurnace(x,y,z)
		ClientBackpack:attachContainer(CurAttachedFurnace)

		local furnaceframe = getglobal("FurnaceFrame");
		UIFrameMgr:frameShow(furnaceframe);

		ClientCurGame:setOperateUI(true);
		return true;
	end
	return true;
	]]
	return false;
end

--点击储物箱
function StorageBox_OnClick(x, y, z, toolid)
	return false;
end

--点击宝箱
function TreasureBox_OnClick(x, y, z, toolid)
	if not CurWorld:isCreativeMode() then
		blockdata = CurWorld:getBlockData(x,y,z)
		if blockdata >= 4 then return true end --已经打开
		
		dir = blockdata%4
		
		CurAttachedStorage = CurWorld:getContainerMgr():getStorageBox(x,y,z)
		CurAttachedStorage:append(nil)

		ClientBackpack:attachContainer(CurAttachedStorage)
		
		UIFrameMgr:frameShow(StorageBoxFrame);
		--ClientCurGame:setOperateUI(true)
		return true
	end
	return true
end
