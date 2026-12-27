
-- 概率函数
function RollPoint(chance)
    return math.random(1, 100) <= chance
end


--用于禁止危险物品的房间模式
g_DangerItemsForBan = {3, 4, 5, 6, 11, 12, 834, 1000, 11052, 11055, 717, 12280, 12284, 12823, 12824, 12825, 12826, 12285, 15506, 15519, 1062, 1063, 1064};

function ReplaceGridItem(player, index, newitem)
	local bp = player:getBackPack();

	if bp:getGridNum(index) <= 1 then
		bp:replaceItem(index, newitem, 1, -1)
	else
		bp:removeItem(index, 1)
		if bp:addItem(newitem, 1) < 1 then
			player:throwItem(newitem, 1)	
		end
	end
end

--怪物变成宠物蛋的判断
g_MonsterToEgg = {[3400] = 13400,[3401] = 13401,[3402] = 13402,[3403] = 13403,[3409] = 13409,[3421] = 13421,[3423] = 13423,[3424] = 13424,[3419] = 13419,[3418] = 13418,[3407] = 13407,[3412] = 13412,[3413] = 13413,[3414] = 13414,[3411] = 13411};

function MonsterToEgg(monsterID)
	local egg = g_MonsterToEgg[monsterID];
    if egg ~= nil then
	   return egg;
	else
	   return 0;
	end
end

--使用空铁桶
function BucketEmpty_OnUse(player, world, x,y,z,dir)
	local id = world:getBlockID(x,y,z)

	newitem = 0
	if world:getBlockData(x,y,z) == 0 then
		if id==BLOCK_STILL_WATER or id==BLOCK_FLOW_WATER then newitem = ITEM_BUCKET_WATER
		elseif id==BLOCK_STILL_HONEY or id==BLOCK_FLOW_HONEY then newitem = ITEM_BUCKET_HONEY
		elseif id==BLOCK_HIVE_FULL then newitem = ITEM_BUCKET_HONEY
		elseif id==BLOCK_STILL_LAVA or id==BLOCK_FLOW_LAVA then newitem = ITEM_BUCKET_LAVA
		elseif id==BLOCK_STILL_COLORLESS or id==BLOCK_FLOW_COLORLESS then newitem = ITEM_BUCKET_COLORLESS end
	end

	if newitem > 0 then
		index = player:getCurShortcut() + SHORTCUT_START_INDEX
		if not world:isGodMode() then
			ReplaceGridItem(player, index, newitem);
		end
		if id==BLOCK_HIVE_FULL then
			world:setBlockAll(x,y,z, BLOCK_HIVE_EMPTY, 0)
		else
			world:setBlockAll(x,y,z, 0, 0)
		end
	end
	return true
end

--使用水稻
function Rice_OnUse(user, world, x, y, z, dir)
	if world:getBlockID(x,y,z)==BLOCK_STILL_WATER and world:getBlockID(x,y+1,z)==0 then
		local id = world:getBlockID(x,y-1,z)
		if id==BLOCK_DIRT or id==BLOCK_GRASS or id==BLOCK_FARMLAND or id==BLOCK_SAND or id==BLOCK_REDSOIL then
			world:setBlockAll(x,y+1,z, 234, 0)
			user:shortcutItemUsed()
		end
		return true
	end
	return false
end

--发射器发射的水桶等留的铁桶
function BucketEmpty_AutoUse(world, grid, posX, posY, posZ, dirX, dirY, dirZ, dir)
	local x = world:coordDivBlock(posX);
	local y = world:coordDivBlock(posY);
	local z = world:coordDivBlock(posZ);
	local id = world:getBlockID(x,y,z)

	newitem = 0
	if world:getBlockData(x,y,z) == 0 then
		if id==BLOCK_STILL_WATER or id==BLOCK_FLOW_WATER then newitem = ITEM_BUCKET_WATER
		elseif id==BLOCK_STILL_LAVA or id==BLOCK_FLOW_LAVA then newitem = ITEM_BUCKET_LAVA end
	end

	if newitem > 0 then
		world:setBlockAll(x,y,z, 0, 0)
		if grid:getNum() == 1 then
			grid:setItem(newitem, 1);
			return -1;
		else
			local itemid = grid:getItemID();
			world:getActorMgr():throwItemMotion(posX, posY, posZ, itemid, dirX, dirY, dirZ);
			return 1;
		end
	end

	return 0
end

--使用空木桶
function WoodenBucketEmpty_OnUse(player, world, x,y,z,dir)
	local id = world:getBlockID(x,y,z)

	newitem = 0
	if world:getBlockData(x,y,z) == 0 then
		if id==BLOCK_STILL_WATER or id==BLOCK_FLOW_WATER then newitem = ITEM_WOODEN_BUCKET_WATER
		elseif id==BLOCK_STILL_LAVA or id==BLOCK_FLOW_LAVA then newitem = -1 end
	end

	if newitem == 0 then
		return false
	elseif newitem > 0 then
		index = player:getCurShortcut() + SHORTCUT_START_INDEX
		if not world:isGodMode() then
			ReplaceGridItem(player, index, newitem);
		end
		world:setBlockAll(x,y,z, 0, 0)
	else
		if not world:isGodMode() then
			local bp = player:getBackPack();
			index = player:getCurShortcut() + SHORTCUT_START_INDEX
			--烧掉木桶
			bp:removeItem(index, 1)
			if ClientMgr:isPureServer() then
				local smoke = getglobal("ItemUseEffectBurnedWoodenBucket")
				smoke:SetUVAnimation(40, false);
				smoke:Show()
			end
		end
	end
	return true
end

--使用装水木通
function WoodenBucketWater_OnUse(player, world, x, y, z, dir)
	return WoodenBucket_OnUse(player, world, x,y,z,dir, BLOCK_FLOW_WATER)
end

function WoodenBucket_OnUse(player, world, x, y, z, dir, fluid_id)
	x1,y1,z1 = NeighborBlock(x,y,z,dir)
	solid = world:isBlockSolid(x1,y1,z1)
	liquid = world:isBlockLiquid(x1,y1,z1)

	if world:getBlockID(x1,y1,z1)==0 or not solid then
		if not solid and not liquid then
			world:destroyBlock(x1, y1, z1, true)
		end

		world:setBlockAll(x1,y1,z1, fluid_id, 0)

		index = player:getCurShortcut() + SHORTCUT_START_INDEX
		if not world:isGodMode() then
			ReplaceGridItem(player, index, ITEM_WOODEN_BUCKET);
		end
		return true
	end
	return false
end

--使用水桶
function Bucket_AutoUse(world, x, y, z, dir, grid)
	local itemid = grid:getItemID();

	local fluid_id = BLOCK_FLOW_LAVA
	if itemid==ITEM_BUCKET_WATER then fluid_id = BLOCK_FLOW_WATER end
	
	if itemid==ITEM_BUCKET_HONEY then fluid_id = BLOCK_FLOW_HONEY end

	solid = world:isBlockSolid(x,y,z)
	liquid = world:isBlockLiquid(x,y,z)

	if world:getBlockID(x,y,z)==0 or not solid then
		if not solid and not liquid then
			world:destroyBlock(x, y, z, true)
		end
		world:setBlockAll(x,y,z, fluid_id, 0)
		grid:setItem(ITEM_BUCKET, 1);
		return -1
	end
	return 0
end

--不知
function Bucket_OnUse(player, world, x, y, z, dir, fluid_id)
	x1,y1,z1 = NeighborBlock(x,y,z,dir)
	solid = world:isBlockSolid(x1,y1,z1)
	liquid = world:isBlockLiquid(x1,y1,z1)

	if world:getBlockID(x1,y1,z1)==0 or not solid then
		if not solid and not liquid then
			world:destroyBlock(x1, y1, z1, true)
		end

		world:setBlockAll(x1,y1,z1, fluid_id, 0)

		index = player:getCurShortcut() + SHORTCUT_START_INDEX
		if not world:isGodMode() then
			ReplaceGridItem(player, index, ITEM_BUCKET);
		end
		return true
	end
	return false
end

--使用玻璃瓶
function Bottle_OnUse(player, world, x, y, z, dir)
    if world:getBlockID(x,y,z) == BLOCK_PLANTSPACE_CLOUD then
        world:setBlockAll(x,y,z, 0, 0)

        index = player:getCurShortcut() + SHORTCUT_START_INDEX
        if not world:isGodMode() then
            ReplaceGridItem(player, index, 11095);
        end
        return true
    end
    
	if world:getBlockID(x1,y1,z1)==0 or not solid then
		if not solid and not liquid then
			world:destroyBlock(x1, y1, z1, true)
		end

		world:setBlockAll(x1,y1,z1, fluid_id, 0)

		index = player:getCurShortcut() + SHORTCUT_START_INDEX
		if not world:isGodMode() then
			ReplaceGridItem(player, index, 12701);
		end
		return true
	end
	return false
end

--使用星云玻璃瓶
function CloudBottle_OnUse(player, world, x, y, z, dir)
	x1,y1,z1 = NeighborBlock(x,y,z,dir)
	if world:isBlockAir(x1,y1,z1) then
		world:setBlockAll(x1,y1,z1, BLOCK_PLANTSPACE_CLOUD, 0)

		index = player:getCurShortcut() + SHORTCUT_START_INDEX
		if not world:isGodMode() then
			ReplaceGridItem(player, index, ITEM_SMALL_GLASS_BOTTLE);
		end
		return true
	end
	return false
end

--使用水瓶
function WaterBottle_OnUse(player, world, x, y, z, dir)
	x1,y1,z1 = NeighborBlock(x,y,z,dir)
	if world:isBlockAir(x1,y1,z1) then
		world:setBlockAll(x1,y1,z1, BLOCK_FLOW_WATER, 0)

		index = player:getCurShortcut() + SHORTCUT_START_INDEX
		if not world:isGodMode() then
			ReplaceGridItem(player, index, ITEM_SMALL_GLASS_WATER_BOTTLE);
		end
		return true
	end
	return false
end

--使用装水铁通
function BucketWater_OnUse(player, world, x, y, z, dir)
	return Bucket_OnUse(player, world, x,y,z,dir, BLOCK_FLOW_WATER)
end

--使用岩浆铁桶
function BucketLava_OnUse(player, world, x, y, z, dir)
	return Bucket_OnUse(player, world, x,y,z,dir, BLOCK_FLOW_LAVA)
end

--使用蜂蜜铁桶
function BucketHoney_OnUse(player, world, x, y, z, dir)
	return Bucket_OnUse(player, world, x,y,z,dir, BLOCK_FLOW_HONEY)
end

--使用无颜色水铁桶
function Colorless_OnUse(player, world, x, y, z, dir)
	return Colorless_OnUse(player, world, x,y,z,dir, BLOCK_FLOW_COLORLESS)
end

--使用打火石
function FlintSteel_OnUse(player, world, x, y, z, dir)
	player:shortcutItemUsed();
	x1,y1,z1 = NeighborBlock(x,y,z,dir)

	if CanBlockBurnWithOxygen(world,x1,y1,z1) then
		world:setBlockAll(x1,y1,z1, 500, 0)
		return true
	end
	return false
end

--使用睡莲
function LilyPad_OnUse(player, world, x, y, z, dir)
	local id = world:getBlockID(x,y,z)

	if id==BLOCK_STILL_WATER  and world:getBlockID(x,y +1 ,z) == 0 then
		world:setBlockAll(x,y+1,z,  player:getCurToolID(), DIR_NEG_Y)
		player:shortcutItemUsed()
		world:setBlockData(x,y+1,z, math.random(0,7))
	end
--还需要修改朝向
	return true;
end

function IsTreesOrFlowersBlock(id)
	return (id >= 212 and id <= 217) or (id >= 300 and id <= 313) or (id == 287)
end


function IsCropsBlock(id)
	return id==229 or id==236 or id==241
end

function GetHoeRange(itemid)
	local toolDef = DefMgr:getToolDef(itemid);

	if toolDef.Level == 3 or toolDef.Level == 5 then return 1
	elseif toolDef.Level == 4 then return 2
	else return 0 end
end

function HarvestWithHoe(user, world, cx, cy, cz, range)
	local count = 0
	for x=cx-range, cx+range do
		for z=cz-range, cz+range do
			local id = world:getBlockID(x, cy, z)
			if IsCropsBlock(id) and world:getBlockData(x,cy,z)>=7 then --成熟的农作物
				world:destroyBlock(x, cy, z, true)
				count = count + 1
				if count == 1 then user:playBlockDigSound(id, x, cy, z) end
			end
		end
	end
	return count
end

function SowingWithHoe(user, world, cx, cy, cz, range)
	local count = 0

	for x=cx-range, cx+range do
		for z=cz-range, cz+range do
			local id = world:getBlockID(x, cy, z)
			if id==BLOCK_FARMLAND and world:canPlaceBlockAt(x,cy+1,z, 229) then --空的耕地
				if user:removeItemInNormalPack(11400, 1) == 0 then return count end
				world:setBlockAll(x,cy+1,z, 229, 0)
				count = count + 1
				if count == 1 then user:playBlockPlaceSound(229, x, cy+1, z) end
			end
		end
	end
	return count
end



function HarvestWithScoop(user, world, cx, cy, cz, range)
	local count = 0
	for x=cx-range, cx+range do
		for z=cz-range, cz+range do
			local id = world:getBlockID(x, cy, z)
			if IsTreesOrFlowersBlock(id) and world:getBlockData(x,cy,z)>=7 then --成熟的农作物
				world:destroyBlock(x, cy, z, true)
				count = count + 1
				if count == 1 then user:playBlockDigSound(id, x, cy, z) end
			end
		end
	end
	return count
end

function SowingWithScoop(user, world, cx, cy, cz, range)
	local count = 0

	return count
end


--使用锄头
function Hoe_OnUse(user, world, x, y, z, dir)
	local id = world:getBlockID(x,y,z)
	local curtool = user:getCurToolID();

	local toolDef = DefMgr:getToolDef(curtool);
	if toolDef == nil then return false end

	if id==BLOCK_DIRT or id==BLOCK_GRASS then
		if dir~=DIR_NEG_Y and world:isBlockAir(x,y+1,z) then
			world:setBlockAll(x, y, z, BLOCK_FARMLAND, 0)
			user:playBlockPlaceSound(BLOCK_FARMLAND, x, y, z)
			user:addCurToolDuration(-1)
		end
		return true
	elseif id == BLOCK_FARMLAND then
		if toolDef.Level == 5 then	--钻石镐类型
			if SowingWithHoe(user, world, x, y, z, GetHoeRange(curtool)) > 0 then 
				user:addCurToolDuration(-1)
			end
		end
		return true
	elseif IsCropsBlock(id) then
		if HarvestWithHoe(user, world, x, y, z, GetHoeRange(curtool)) > 0 then
			user:addCurToolDuration(-1)
		end
		return true
	end
	return false
end

--使用铲子
function Scoop_OnUse(user, world, x, y, z, dir)
	local id = world:getBlockID(x,y,z)
	local curtool = user:getCurToolID();
	local toolDef = DefMgr:getToolDef(curtool);
	if toolDef == nil then return false end

	if id==BLOCK_DIRT or id==BLOCK_GRASS then
		if dir~=DIR_NEG_Y and world:isBlockAir(x,y+1,z) then
			world:setBlockAll(x, y, z, BLOCK_BURYLAND, 0)
			user:playBlockPlaceSound(BLOCK_BURYLAND, x, y, z)
			user:addCurToolDuration(-1)
		end
		return true
	elseif id==BLOCK_PLANTSPACE_SOIL then
		if dir~=DIR_NEG_Y and world:isBlockAir(x,y+1,z) then
			world:setBlockAll(x, y, z, BLOCK_PLANTSPACE_BURYLAND, 0)
			user:playBlockPlaceSound(BLOCK_BURYLAND, x, y, z)
			user:addCurToolDuration(-1)
		end
		return true
	elseif id == BLOCK_BURYLAND then
		if toolDef.Level == 5 then	--钻石铲子类型
			if SowingWithScoop(user, world, x, y, z, GetHoeRange(curtool)) > 0 then 
				user:addCurToolDuration(-1)
			end
		end
		return true
	elseif IsTreesOrFlowersBlock(id) then
		if HarvestWithScoop(user, world, x, y, z, GetHoeRange(curtool)) > 0 then
			user:addCurToolDuration(-1)
		end
		return true
	end
	return false
end


--使用甘蔗
function Reeds_OnUse(player, world, x, y, z, dir)
	if dir ~= DIR_POS_Y then return end

	if world:canPlaceBlockAt(x,y+1,z, 228) then
		world:setBlockAll(x, y+1, z, 228, 0)
		player:playBlockPlaceSound(228, x, y+1, z)
		player:shortcutItemUsed()
		return true
	end
	return false
end

--公用函数, 使用一般的种子
function Seed_OnUse(user, world, x, y, z, dir, plantid)
	if dir==DIR_POS_Y and world:canPlaceBlockAt(x,y+1,z, plantid, user) then
		world:setBlockAll(x,y+1,z, plantid, 0)
		user:playBlockPlaceSound(plantid, x, y+1, z)
		user:shortcutItemUsed()
		return true
	end
	return false
end

--使用小麦种子
function WheatSeed_OnUse(user, world, x, y, z, dir)
	return Seed_OnUse(user, world, x,y,z,dir, 229)
end

--使用胡萝卜
function Carrots_OnUse(user, world, x,y,z,dir)
	return Seed_OnUse(user, world, x,y,z,dir, 236)
end

--使用马铃薯
function Potato_OnUse(user, world, x,y,z,dir)
	return Seed_OnUse(user, world, x,y,z,dir, 241)
end

--使用南瓜种子
function PumpkinSeed_OnUse(user, world, x, y, z, dir)
	return Seed_OnUse(user, world, x,y,z,dir, 231)
end

--使用地狱疣
function NetherSeed_OnUse(player, world, x, y, z, dir)
	if world:getBlockID(x,y,z)==125 and world:getBlockID(x,y+1,z)==0 then
		world:setBlockAll(x,y+1,z, 324, 0)
    	player:shortcutItemUsed()
		return true
	end
	return false
end

--使用西瓜种子
function MelonSeed_OnUse(user, world, x, y, z, dir)
	return Seed_OnUse(user, world, x,y,z,dir, 240)
end

--使用可可果
function Cocoa_OnUse(player, world, x, y, z, dir)
	if dir==DIR_POS_Y then return false end
	if world:getBlockID(x,y,z) ~= BLOCK_LEAVE_JUNGLE then return false end

	x1, y1, z1 = NeighborBlock(x,y,z,dir)
	if world:canPlaceBlockAt(x1,y1,z1, 237) then
		newdir = ReverseDirection(dir)
		if newdir==DIR_POS_Y then
		   newdir=DIR_NEG_Y;	
		end
		world:setBlockAll(x1,y1,z1, 237, newdir)
		player:playBlockPlaceSound(237, x1, y1, z1)
		player:shortcutItemUsed()
		return true
	end
	return false
end

--使用松果
function Pincone_OnUse(player, world, x, y, z, dir)
	if dir==DIR_POS_Y then return false end
	if world:getBlockID(x,y,z) ~= BLOCK_LEAVE_SPUCE then return false end

	x1, y1, z1 = NeighborBlock(x,y,z,dir)
	if world:canPlaceBlockAt(x1,y1,z1, 249) then
		newdir = ReverseDirection(dir)
		if newdir==DIR_POS_Y then
		   newdir=DIR_NEG_Y;	
		end
		world:setBlockAll(x1,y1,z1, 249, newdir)
		player:playBlockPlaceSound(249, x1, y1, z1)
		player:shortcutItemUsed()
		return true
	end
	return false
end

--使用氧气果
function Oxygen_Fruit_OnUse(player, world, x, y, z, dir)
	if dir==DIR_POS_Y then return false end
	if world:getBlockID(x,y,z) ~= BLOCK_PLANTSPACE_WOODS and world:getBlockID(x,y,z) ~= BLOCK_PLANTSPACE_HASLEAF_WOODS then return false end

	x1, y1, z1 = NeighborBlock(x,y,z,dir)
	if world:canPlaceBlockAt(x1,y1,z1, 1051) then
		newdir = ReverseDirection(dir)
		if newdir==DIR_POS_Y then
		   newdir=DIR_NEG_Y;	
		end
		world:setBlockAll(x1,y1,z1, 1051, newdir)
		player:playBlockPlaceSound(1051, x1, y1, z1)
		player:shortcutItemUsed()
		return true
	end
	return false
end

-- 使用骨粉
function BonePowder_OnUse(player, world, x, y, z, dir)
	player:shortcutItemUsed()
	id = world:getBlockID(x,y,z)
	
	if id == 100 then
		local radius = 2
		local count = 0
		for dx = -radius, radius do
			for dz = -radius, radius do
				local nx = x + dx
				local nz = z + dz
				local blockId = math.random(1, 2) == 1 and 224 or 243
				world:setBlockAll(nx, y+1, nz, blockId, 0)
				count = count + 1
			end
		end
		return true
	end
	
	if id==226 or id==227 then
		if RollPoint(10) then
			if id == 226 then PlaceBigMushroomBrown(x,y,z, math.random(5,7), 316, 317, 318)
			else PlaceBigMushroom(x,y,z, math.random(5,7), 325, 326, 327) end
		end
	elseif id>=212 and id<=217 then
		bdata = world:getBlockData(x,y,z) + math.random(2,4)
		if bdata >= 7 then
			world:placeTree(x, y, z, id-212+200)
		else
			world:setBlockData(x,y,z, bdata)
		end
	elseif id==228 or id==229 or id==231 or id==236 or id==240 or id==241 or id==242 then
		bdata = world:getBlockData(x,y,z) + math.random(2,4)
		if bdata > 7 then bdata = 7 end
		world:setBlockData(x,y,z, bdata)
	elseif id==237 then --可可果特殊处理
		bdata = world:getBlockData(x,y,z)
		stage = math.floor(bdata/4)
		d = bdata-stage*4
		stage = stage + math.random(0,1)
		if stage > 2 then stage = 2 end

		world:setBlockData(x,y,z, stage*4+d)
	end
	return true
end

--使用雪
function Snow_OnUse(player, world, x,y,z,dir)
	if world:getBlockID(x,y,z) == 115 then
		blockdata = world:getBlockData(x,y,z)
		if blockdata < 7 then
			world:setBlockData(x,y,z, blockdata+1)
			player:playBlockPlaceSound(115, x, y, z)
			player:shortcutItemUsed()
			return true
		end
	end
	return false
end

--使用训狗道具
function Sitdog_OnUse(player, world, x,y,z,dir)
	local use = player:getFlagBit(16);
	if use then	
		player:setFlagBit(16, false);
	else 
		player:setFlagBit(16, true);
	end
	player:playSound("misc.dogwhistle", 1.0, 1.0);
	player:shortcutItemUsed()
	return true;
end

--使用台阶
function Slab_OnUse(player, world, x,y,z,dir)
	local ret = false
	slabid = player:getCurToolID()

	if world:getBlockID(x,y,z) == slabid then
		blockdata = world:getBlockData(x,y,z)
		if (dir==DIR_POS_Y and blockdata==0) or (dir==DIR_NEG_Y and blockdata==1) then
			world:setBlockData(x,y,z, 2)
			player:playBlockPlaceSound(slabid, x, y, z)
			player:shortcutItemUsed()
			return true
		end
	end

	nx, ny, nz = NeighborBlock(x,y,z,dir)
	curid = world:getBlockID(nx,ny,nz)
	if curid == slabid then
		blockdata = world:getBlockData(nx,ny,nz)
		if blockdata==0 or blockdata==1 then
			world:setBlockData(nx,ny,nz, 2)
			player:playBlockPlaceSound(slabid, nx, ny, nz)
			player:shortcutItemUsed()
			return true
		end
	end
	return ret
end

--使用门
function Door_OnUse(player, world, x,y,z,dir)
	if dir ~= DIR_POS_Y then return true end

	local doorid = player:getCurToolID()
	local nx,ny,nz = NeighborBlock(x,y,z,dir)
	if not world:canPlaceBlockAt(nx,ny,nz,doorid) then return true end

	local placedir = player:getCurPlaceDir()

	local lx, ly, lz = LeftOnPlaceDir(nx,ny,nz, placedir)
	local rx, ry, rz = RightOnPlaceDir(nx,ny,nz, placedir)

	local left_nc = 0
	local right_nc = 0
	if world:isBlockNormalCube(lx,ly,lz) then left_nc = left_nc + 1 end
	if world:isBlockNormalCube(lx,ly+1,lz) then left_nc = left_nc + 1 end

	if world:isBlockNormalCube(rx,ry,rz) then right_nc = right_nc + 1 end
	if world:isBlockNormalCube(rx,ry+1,rz) then right_nc = right_nc + 1 end

	local leftdoor = (world:getBlockID(lx,ly,lz)==doorid) or (world:getBlockID(lx,ly+1,lz)==doorid)
	local rightdoor = (world:getBlockID(rx,ry,rz)==doorid) or (world:getBlockID(rx,ry+1,rz)==doorid)

	local updata = 4
	if left_nc<right_nc or (leftdoor and not rightdoor) then  --镜像
		updata = updata + 0
	else
		updata = updata + 1
	end

	world:setBlockAll(nx,ny,nz, doorid, placedir)
	world:setBlockAll(nx,ny+1,nz, doorid, updata)

	player:playBlockPlaceSound(doorid, nx, ny, nz)
	player:shortcutItemUsed()
	return true
end


--使用窗户
function CanPutWindows(world, x,y,z, blockid)
	if not world:canPlaceBlockAt(x,y,z,blockid) then return false end
	
	if world:getBlockID(x,y+1,z) == blockid and world:getBlockID(x,y-1,z) == blockid then return false end
	if world:getBlockID(x+1,y,z) == blockid and world:getBlockID(x-1,y,z) == blockid then return false end
	if world:getBlockID(x,y,z+1) == blockid and world:getBlockID(x,y,z-1) == blockid then return false end
	
	if world:getBlockID(x,y,z+1) == blockid and world:getBlockID(x,y,z+2) == blockid then return false end
	if world:getBlockID(x,y,z-1) == blockid and world:getBlockID(x,y,z-2) == blockid then return false end
	
	if world:getBlockID(x+1,y,z) == blockid and world:getBlockID(x+2,y,z) == blockid then return false end
	if world:getBlockID(x-1,y,z) == blockid and world:getBlockID(x-2,y,z) == blockid then return false end
	
	if world:getBlockID(x,y+1,z) == blockid and world:getBlockID(x,y+2,z) == blockid then return false end
	if world:getBlockID(x,y-1,z) == blockid and world:getBlockID(x,y-2,z) == blockid then return false end
	
	return true
end

--使用窗户
function Windows_OnUse(player, world, x,y,z,dir)

	local windowid = player:getCurToolID()
	local nx,ny,nz = NeighborBlock(x,y,z,dir)

	if not CanPutWindows(world,nx,ny,nz,windowid) then return true end
	
	--摆放上面窗户
	if world:getBlockID(nx, ny - 1, nz)==windowid then
		if world:getBlockID(nx, ny - 2, nz)==windowid then
			return true;
		end
		world:setBlockAll(nx, ny, nz, windowid, world:getBlockData(nx, ny - 1, nz));
	else
		--摆放下面窗户
		if world:getBlockID(nx, ny + 1, nz)==windowid then
			if world:getBlockID(nx, ny + 2, nz)==windowid then
				return true;
			end
			world:setBlockAll(nx, ny, nz, windowid, world:getBlockData(nx, ny + 1, nz));
		else
			local placedir = player:getCurPlaceDir()

			local lx, ly, lz = LeftOnPlaceDir(nx,ny,nz, placedir)
			local rx, ry, rz = RightOnPlaceDir(nx,ny,nz, placedir)

			local left_nc = 0
			local right_nc = 0
			if world:isBlockNormalCube(lx,ly,lz) then left_nc = left_nc + 1 end
			if world:isBlockNormalCube(lx,ly+1,lz) then left_nc = left_nc + 1 end

			if world:isBlockNormalCube(rx,ry,rz) then right_nc = right_nc + 1 end
			if world:isBlockNormalCube(rx,ry+1,rz) then right_nc = right_nc + 1 end

			local leftdoor = world:getBlockID(lx,ly,lz)==windowid ;
			local rightdoor = world:getBlockID(rx,ry,rz)==windowid ;
			local updata = 0;
			if left_nc<right_nc or (leftdoor and not rightdoor) then  --镜像
				updata = updata + 0
			else
				updata = updata + 4
			end
			
			if placedir > 3 then 
				placedir = 0;
			end
			
			world:setBlockAll(nx,ny,nz, windowid, placedir + updata)
		end

	end
	
	player:playBlockPlaceSound(windowid, nx, ny, nz)
	player:shortcutItemUsed()
	return true	
end

--需要精确控制门的摆放位置
--[[
--使用活板门
function TrapDoor_OnUse(player, world, x,y,z,dir)

	if dir==DIR_NEG_Y or dir==DIR_POS_Y then return false end
	local trapdoorId = player:getCurToolID();
	x1, y1, z1 = NeighborBlock(x,y,z,dir);
	if world:canPlaceBlockAt(x1,y1,z1, trapdoorId) then
		newdir = ReverseDirection(dir);
		world:setBlockAll(x1,y1,z1, trapdoorId, newdir);
		player:playBlockPlaceSound(trapdoorId, x1, y1, z1);
		player:shortcutItemUsed();
		return true
	end
	return false



	local doorid = player:getCurToolID()
	local nx,ny,nz = NeighborBlock(x,y,z,dir)
	if not world:canPlaceBlockAt(nx,ny,nz,doorid) then return true end

	local placedir = player:getCurPlaceDir()

	local lx, ly, lz = LeftOnPlaceDir(nx,ny,nz, placedir)
	local rx, ry, rz = RightOnPlaceDir(nx,ny,nz, placedir)

	local left_nc = 0
	local right_nc = 0
	if world:isBlockNormalCube(lx,ly,lz) then left_nc = left_nc + 1 end
	if world:isBlockNormalCube(lx,ly+1,lz) then left_nc = left_nc + 1 end

	if world:isBlockNormalCube(rx,ry,rz) then right_nc = right_nc + 1 end
	if world:isBlockNormalCube(rx,ry+1,rz) then right_nc = right_nc + 1 end

	local leftdoor = (world:getBlockID(lx,ly,lz)==doorid) or (world:getBlockID(lx,ly+1,lz)==doorid)
	local rightdoor = (world:getBlockID(rx,ry,rz)==doorid) or (world:getBlockID(rx,ry+1,rz)==doorid)

	local updata = 4
	if left_nc<right_nc or (leftdoor and not rightdoor) then  --镜像
		updata = updata + 0
	else
		updata = updata + 1
	end

	world:setBlockAll(nx,ny,nz, doorid, placedir)
	world:setBlockAll(nx,ny+1,nz, doorid, updata)

	player:playBlockPlaceSound(doorid, nx, ny, nz)
	player:shortcutItemUsed()
	return true
end
]]

--使用床
function Bed_OnUse(player, world, x,y,z,dir)
	if(world:getCurMapID() == 1 ) then
		return false
	elseif world:getCurMapID() == 2 then
		return false
	end

	if dir ~= DIR_POS_Y then return true end

	local blockid = player:getCurToolID()
	nx,ny,nz = NeighborBlock(x,y,z,dir)
	if not world:canPlaceBlockAt(nx,ny,nz,blockid) then return true end

	placedir = player:getCurPlaceDir()
	nx2, ny2, nz2 = NeighborBlock(nx,ny,nz, ReverseDirection(placedir))
	if not world:canPlaceBlockAt(nx2,ny2,nz2,blockid) then return true end

	world:setBlockAll(nx,ny,nz, blockid, placedir)
	world:setBlockAll(nx2,ny2,nz2, blockid, placedir+4)

	player:playBlockPlaceSound(828, nx, ny, nz)
	player:shortcutItemUsed()
	return true
end

--使用投石车
function Catapult_OnUse(player, world, x,y,z,dir)

	if dir ~= DIR_POS_Y then return true end

	local blockid = player:getCurToolID()
	nx,ny,nz = NeighborBlock(x,y,z,dir)
	if not world:canPlaceBlockAt(nx,ny,nz,blockid) then return true end

	placedir = player:getCurPlaceDir()
	nx2, ny2, nz2 = NeighborBlock(nx,ny,nz, ReverseDirection(placedir))
	if not world:canPlaceBlockAt(nx2,ny2,nz2,blockid) then return true end

	world:setBlockAll(nx,ny,nz, blockid, placedir)
	world:setBlockAll(nx2,ny2,nz2, blockid, placedir+4)

	player:playBlockPlaceSound(828, nx, ny, nz)
	player:shortcutItemUsed()
	return true
end

--使用图腾
function Totem_OnUse(player, world, x,y,z,dir)
	local blockid = player:getCurToolID()
	nx,ny,nz = NeighborBlock(x,y,z,dir)
	placedir = player:getCurPlaceDir()
	world:setBlockAll(nx,ny,nz, blockid, placedir)
	player:playBlockPlaceSound(828, nx, ny, nz)
	player:shortcutItemUsed()
	return true
end

--使用图腾装饰
function TotemGarnish_OnUse(player, world, x,y,z,dir)
	local blockid = player:getCurToolID()
	nx,ny,nz = NeighborBlock(x,y,z,dir)
	placedir = player:getCurPlaceDir()
	world:setBlockAll(nx,ny,nz, blockid, placedir)
	player:playBlockPlaceSound(828, nx, ny, nz)
	player:shortcutItemUsed()
	return true
end

function StorageBoxGrade(world, x,y,z, blockid)
	if world:getBlockID(x,y,z) ~= blockid then return 0 end

	if world:getBlockID(x-1,y,z) == blockid then return 2 end
	if world:getBlockID(x+1,y,z) == blockid then return 2 end
	if world:getBlockID(x,y,z-1) == blockid then return 2 end
	if world:getBlockID(x,y,z+1) == blockid then return 2 end
	if world:getBlockID(x,y-1,z) == blockid then return 2 end
	if world:getBlockID(x,y+1,z) == blockid then return 2 end
	return 1
end

--使用箱子
function StorageBox_OnUse(player, world, x,y,z,dir)
    local curtool = player:getCurToolID()
    local nx,ny,nz = NeighborBlock(x,y,z,dir)
    if not world:canPlaceBlockAt(nx,ny,nz, curtool) then return false end

    if curtool == 832 then
        local placedir = player:getCurPlaceDir()
        world:setBlockAll(nx,ny,nz, curtool, placedir)
        player:playBlockPlaceSound(curtool, nx, ny, nz)
        player:shortcutItemUsed()
        return true
    end

    local negxgrade = StorageBoxGrade(world, nx-1, ny, nz, curtool)
    local posxgrade = StorageBoxGrade(world, nx+1, ny, nz, curtool)
    local negzgrade = StorageBoxGrade(world, nx, ny, nz-1, curtool)
    local poszgrade = StorageBoxGrade(world, nx, ny, nz+1, curtool)
    local negygrade = StorageBoxGrade(world, nx, ny-1, nz, curtool)
    local posygrade = StorageBoxGrade(world, nx, ny+1, nz, curtool)

    if negxgrade + posxgrade + negzgrade + poszgrade >= 2 then return false end

    local placedir = player:getCurPlaceDir()
    if negxgrade > 0 then
        if placedir==DIR_NEG_X or placedir==DIR_POS_X then placedir = DIR_NEG_Z end
        world:setBlockData(nx-1,ny,nz, placedir)
    elseif posxgrade > 0 then
        if placedir==DIR_NEG_X or placedir==DIR_POS_X then placedir = DIR_NEG_Z end
        world:setBlockData(nx+1,ny,nz, placedir)
    elseif negzgrade > 0 then
        if placedir==DIR_NEG_Z or placedir==DIR_POS_Z then placedir = DIR_NEG_X end
        world:setBlockData(nx,ny,nz-1, placedir)
    elseif poszgrade > 0 then
        if placedir==DIR_NEG_Z or placedir==DIR_POS_Z then placedir = DIR_NEG_X end
        world:setBlockData(nx,ny,nz+1, placedir)
    elseif negygrade > 0 then
        world:setBlockData(nx,ny-1,nz, placedir)
    elseif posygrade > 0 then
        world:setBlockData(nx,ny+1,nz, placedir)
    end

    world:setBlockAll(nx,ny,nz, curtool, placedir)
    player:playBlockPlaceSound(curtool, nx, ny, nz)
    player:shortcutItemUsed()
    return true
end

function Furnace_OnUse(player, world, x,y,z,dir)
	nx,ny,nz = NeighborBlock(x,y,z,dir)
	if not world:canPlaceBlockAt(nx,ny,nz, 802) then return false end

	placedir = player:getCurPlaceDir()
	world:setBlockAll(nx,ny,nz, 802, placedir)
	player:playBlockPlaceSound(802, nx, ny, nz)
	player:shortcutItemUsed()

	return true;
end

--使用大，小炸弹
function BombDir_OnUse(player, world, x, y, z, dir)
	local bx, by, bz = CoordDivBlock(player:getPosition(0, 0, 0))
	local itemdef = DefMgr:getItemDef(player:getCurToolID())
	player:placeBlock(itemdef.IsMeshModel, bx, by, bz, DIR_POS_Y, 0, 0, 0)

	return true;
end

--使用过山车
function TrainCar_OnUse(player, world, x, y, z, dir)
	local itemid = player:getCurToolID()
	local blockid = world:getBlockID(x,y,z)
	if blockid==BLOCK_RAIL or blockid==BLOCK_RAIL_ACCEL then
		local dx, dy, dz = player:getFaceDir(0, 0, 0);
		local cart = ActorTrainCar:create(itemid, world, x*100+50, y*100+50, z*100+50, dx, dy, dz);
		player:playBlockPlaceSound(blockid, x, y, z)
		player:shortcutItemUsed();
		return true
	end
	return false
end

function TrainCar_AutoUse(world, x, y, z, dx, dy, dz, itemid)
	local blockid = world:getBlockID(x,y,z)
	if blockid==BLOCK_RAIL or blockid==BLOCK_RAIL_ACCEL then
		local cart = ActorTrainCar:create(itemid, world, x*100+50, y*100+50, z*100+50, dx, dy, dz);
		return 1
	end
	return 0
end

--使用船
function Boat_OnUse(player, world, x, y, z, dir)
	local itemid = player:getCurToolID()
	local blockid = world:getBlockID(x,y,z)
	if blockid==BLOCK_STILL_WATER or blockid==BLOCK_FLOW_WATER then
		local boat = ActorBoat:create(itemid, world, x*100+50, y*100+150, z*100+50);
		player:playBlockPlaceSound(blockid, x, y, z)
		player:shortcutItemUsed();
		return true
	end
	return false
end

--使用发射的船
function Boat_AutoUse(world, x, y, z, dir, itemid)
	local blockid = world:getBlockID(x,y,z)
	if blockid == 0 then blockid = world:getBlockID(x,y-1,z) end

	if blockid==BLOCK_STILL_WATER or blockid==BLOCK_FLOW_WATER then
		local boat = ActorBoat:create(itemid, world, x*100+50, y*100+150, z*100+50);
		return 1
	end
	return 0
end

--使用菏灯
function RiverLantern_OnUse(player, world, x, y, z, dir)
	local itemid = player:getCurToolID()
	local blockid = world:getBlockID(x,y,z)
	if blockid==BLOCK_STILL_WATER or blockid==BLOCK_FLOW_WATER then
		local boat = ActorRiverLantern:create(itemid, world, x*100+50, y*100+150, z*100+50);
		player:playBlockPlaceSound(blockid, x, y, z)
		player:shortcutItemUsed();
		return true
	end
	return false
end

--使用发射菏灯
function RiverLantern_AutoUse(world, x, y, z, dir, itemid)
	local blockid = world:getBlockID(x,y,z)
	if blockid == 0 then blockid = world:getBlockID(x,y-1,z) end

	if blockid==BLOCK_STILL_WATER or blockid==BLOCK_FLOW_WATER then
		local boat = ActorRiverLantern:create(itemid, world, x*100+50, y*100+150, z*100+50);
		return 1
	end
	return 0
end

--使用发射投射物
function Ball_OnUse(player, world, x, y, z, dir)
	ActorBall:create(world, x*100+50, y*100+150, z*100+50);
	player:shortcutItemUsed();
	return true
end

--使用发射桶
function Item_AutoUse(world, grid, posX, posY, posZ, dirX, dirY, dirZ, dir)
	local itemid = grid:getItemID();
	local x = world:coordDivBlock(posX);
	local y = world:coordDivBlock(posY);
	local z = world:coordDivBlock(posZ);

	if itemid == ITEM_BOAT then return Boat_AutoUse(world, x, y, z, dir, itemid)
	elseif itemid == ITEM_TRAINCAR or itemid==ITEM_TRAINCAR_HEAD then return TrainCar_AutoUse(world, x, y, z, dirX, dirY, dirZ, itemid)
	elseif itemid == 13808 then return RiverLantern_AutoUse(world, x, y, z, dir, itemid)
	elseif itemid==ITEM_BUCKET_WATER or itemid==ITEM_BUCKET_LAVA or itemid==ITEM_BUCKET_COLORLESS then return Bucket_AutoUse(world, x, y, z, dir, grid)
	end
	return 0;
end

--使用发射足球
function Ball_AutoUse(world, grid, posX, posY, posZ, dirX, dirY, dirZ, dir)
	
	local s = 400.0;
	ActorBall:create(world, posX, posY, posZ, dirX*s, dirY*s, dirZ*s);
	return 1
end

--使用留言板
function Notice_OnUse(player, world, x, y, z, dir)
	local itemid = player:getCurToolID()
	local itemid1 = 0
	local itemid2 = 0
	if itemid==BLOCK_SIGNS_STAND or itemid==BLOCK_SIGNS_HANG then
		itemid1 = BLOCK_SIGNS_STAND
		itemid2 = BLOCK_SIGNS_HANG
	else
		itemid1 = math.floor(itemid/2)*2
		itemid2 = itemid1 + 1
	end

	local nx,ny,nz = NeighborBlock(x,y,z,dir)
	local face = ReverseDirection(dir)

	if dir == DIR_POS_Y then
		player:placeBlock(itemid1, nx, ny, nz, DIR_NEG_Y)
		player:playBlockPlaceSound(itemid1, nx, ny, nz)
	elseif dir ~= DIR_NEG_Y then
		player:placeBlock(itemid2, nx, ny, nz, face)
		player:playBlockPlaceSound(itemid2, nx, ny, nz)
	end
	return true
end

--使用地心之眼
function EnderEye_OnUse(player, world, x, y, z, dir)
	local itemid = player:getCurToolID()
	player:createEnderEye()
	player:shortcutItemUsed()
	return true
end

--使用向上飞型
function Firework_OnUse(player, world, x, y, z, dir)
	local itemid = player:getCurToolID()
	if itemid == 12831 then
		player:createFirework(0, 999);
	elseif itemid == 12832 then
		player:createFirework(0, 4999);
	elseif itemid == 12833 then
		player:createFirework(2, 0);
	elseif itemid == 12834 then
		player:createFirework(1, 0);
	elseif itemid == 12835 then
		player:createFirework(3, 0);
	elseif itemid == 12830 then
		player:createFirework(4, 0);
	elseif itemid == 12828 then
		player:createFirework(5, 0);
	elseif itemid == 12827 then
		player:createFirework(5, 1);
	elseif itemid == 12750 then
		player:createFirework(6, 0);	
	elseif itemid == 12781 then
		player:createFirework(7, 0);	
	
	end
	player:shortcutItemUsed()
	return true
end

function TPScroll_OnUse(player, world, x, y, z, dir)
	player:shortcutItemUsed()
	player:teleportHome()
	return true
end


function MobEgg_OnUse(player, world, x, y, z, dir)
	local monsterId = player:getCurToolID() - 10000
	local itemDef = DefMgr:getItemDef(player:getCurToolID());
	if itemDef and itemDef.InvolvedID > 0 then
		monsterId = itemDef.InvolvedID;

		print('MobEgg_OnUse',player:getCurToolID(), itemDef.InvolvedID, monsterId);
	end

	if DefMgr:getMonsterDef(monsterId) == nil then return end

	local x1 = x*BLOCK_SIZE + BLOCK_SIZE/2
	local y1 = y*BLOCK_SIZE + BLOCK_SIZE
	local z1 = z*BLOCK_SIZE + BLOCK_SIZE/2
	local mob = world:getActorMgr():spawnMonster(x1,y1,z1, monsterId)
	if  mob ~= nil then
		mob:setPersistance(true);
		player:shortcutItemUsed()
	end
	return true
end

function SpawnMob_OnUse(player, world, x, y, z, dir)
    local BLOCK_SIZE = 100
    local x1 = x * BLOCK_SIZE + BLOCK_SIZE / 2
    local y1 = y * BLOCK_SIZE + BLOCK_SIZE
    local z1 = z * BLOCK_SIZE + BLOCK_SIZE / 2
    
    -- 生成生物这俩的第一个是生成带有ai的生成第二个是不带ai的
    local mob = world:getActorMgr():spawnMonster(x1, y1, z1, 3074, 0)
    --local mob = CutSceneMgr:spawnNoAIMob(x1, y1, z1, 3501, 0)
    
    if mob then
        mob:setPersistance(true)
        --mob:ClearMob();清除生物但是这个不会给你掉落物
        
        player:shortcutItemUsed()
        ClientCurGame:sendChat("生成完毕")
        return true
    else
        ClientCurGame:sendChat("生成失败")
        return false
    end
end

--使用鱼类生物蛋
function AquaticEgg_OnUse(player, world, x, y, z, dir)
	local itemid = player:getCurToolID()

	local x1 = x*BLOCK_SIZE + BLOCK_SIZE/2
	local y1 = y*BLOCK_SIZE + BLOCK_SIZE
	local z1 = z*BLOCK_SIZE + BLOCK_SIZE/2
	local mob = world:getActorMgr():spawnMonster(x1,y1 - 100,z1, itemid-10000)
	if  mob ~= nil then
		mob:setPersistance(true);
		player:shortcutItemUsed()
	end
	return true
end

function FishItem_OnUse(player, world, x, y, z, dir)
	local itemid = player:getCurToolID()

	local x1 = x*BLOCK_SIZE + BLOCK_SIZE/2
	local y1 = y*BLOCK_SIZE + BLOCK_SIZE
	local z1 = z*BLOCK_SIZE + BLOCK_SIZE/2
	if world:getActorMgr():spawnMonster(x1,y1,z1, itemid-10000) then
		player:shortcutItemUsed()
	end
	return true
end

--使用发射蛋
function SnowBall_OnUse(player, world, x, y, z, dir)
	local itemid = player:getCurToolID()

	player:throwBall(itemid)
	player:shortcutItemUsed()
	return true
end

--使用冲天炮
function FireRocket_OnUse(player, world, x, y, z, dir)
	player:moveItemInner(SHORTCUT_START_INDEX + player:getCurShortcut(), EQUIP_START_INDEX + 4, 1);
	player:playSound("item.12822.launch", 1.0, 1.0);
	return true
end

function Gun_OnUse(player, world, x, y, z, dir)
	--local itemid = player:getCurToolID()

	player:throwBall(0)
	--player:shortcutItemUsed()
	return true
end

--使用号角
function Horn_OnUse(player, world, x, y, z, dir)
	local mobnum = player:selectAllCacheMobsNum(3401, 0, 1600);--16米也就是1600厘米
	if mobnum == 0 then
		player:playSound("misc.horn", 1.0, 1.0)
		return true
	end
	if mobnum > 64 then
		mobnum = 64;
	end
	for t=0, mobnum - 1 do
	    local mob = player:getCacheMob(t);
		mob:tryMoveToXYZ(x, y, z, 2);
	end
	player:playSound("misc.horn", 1.0, 1.0)
	player:shortcutItemUsed()
	return true
end

--使用增加帐号道具数量的物品
function AccountItem_OnUse(player, world, x, y, z, dir)
	local grid_index = player:getCurShortcut() + SHORTCUT_START_INDEX;
	local itemid = player:getCurToolID()
	
	AccountItemUse(grid_index, itemid, player);
	return true
end

--使用用过的信纸
function Paper_OnUse(player, world, x, y, z, dir)
    local itemid = player:getCurToolID()

    -- 信纸
    if itemid == ITEM_LETTERS and player:isPlayerControl() then
        getglobal("LettersFrame"):Show()
    end

	return true
end

function Instruction_OnUse(player, world, x, y, z, dir)
    local itemid = player:getCurToolID()
    -- 指令
    if itemid == ITEM_INSTRUCTION and player:isPlayerControl() then
        getglobal("SignalParserFrame"):Show()
    end

	return true
end





--使用自定义视角
function CustomCamera_OnUse(player, world, x, y, z, dir)
    CameraFrameShow()
    return true
end

function Item_AutoUse(world, grid, posX, posY, posZ, dirX, dirY, dirZ, dir)
	local itemid = grid:getItemID();
	local x = world:coordDivBlock(posX);
	local y = world:coordDivBlock(posY);
	local z = world:coordDivBlock(posZ);

	if itemid == ITEM_BOAT then return Boat_AutoUse(world, x, y, z, dir, itemid)
	elseif itemid == ITEM_TRAINCAR or itemid==ITEM_TRAINCAR_HEAD then return TrainCar_AutoUse(world, x, y, z, dirX, dirY, dirZ, itemid)
	elseif itemid == 13808 then return RiverLantern_AutoUse(world, x, y, z, dir, itemid)
	elseif itemid==ITEM_BUCKET_WATER or itemid==ITEM_BUCKET_LAVA then return Bucket_AutoUse(world, x, y, z, dir, grid)
	end
	return 0;
end

--使用发射的生物蛋
function MobEgg_AutoUse(world, grid, posX, posY, posZ, dirX, dirY, dirZ, dir)--(world, x, y, z, dir, itemid)
	local itemid = grid:getItemID();
	local monsterId = itemid - 10000
	local itemDef = DefMgr:getItemDef(itemid);
	if itemDef and itemDef.InvolvedID > 0 then
		monsterId = itemDef.InvolvedID;
	end

	if DefMgr:getMonsterDef(monsterId) == nil then return end
	
	--[[
	local x = world:coordDivBlock(posX);
	local y = world:coordDivBlock(posY);
	local z = world:coordDivBlock(posZ);
	]]
	local mob = world:getActorMgr():spawnMonster(posX, posY, posZ, monsterId)
	if  mob ~= nil then
		mob:setPersistance(true);
		return 1
	end
		return -1;
end

--发射使用石箭
function ShootArrow_Auto(world, grid, posX, posY, posZ, dirX, dirY, dirZ, dir)
	world:shootArrowAuto(posX, posY, posZ, dirX, dirY, dirZ);
	return 1;
end

--发射使用雪球
function ShootProjectile_Auto(world, grid, posX, posY, posZ, dirX, dirY, dirZ, dir)
	local itemid = grid:getItemID();
	world:shootProjectileAuto(itemid, posX, posY, posZ, dirX, dirY, dirZ);
	return 1;
end

--使用发射的脉冲箭
function ShootImpulse_Auto(world, grid, posX, posY, posZ, dirX, dirY, dirZ, dir)
	local itemid = grid:getItemID();
	world:shootImpulseAuto(itemid, posX, posY, posZ, dirX, dirY, dirZ);
	return 1;
end

--使用发射的球
function ThrowItem_Auto(world, grid, posX, posY, posZ, dirX, dirY, dirZ, dir)
	local itemid = grid:getItemID();
	world:throwItemAuto(itemid, posX, posY, posZ, dirX, dirY, dirZ);
	return 1;
end

--使用星星之瓶
function StarBottle_OnUse(world, grid, posX, posY, posZ, dirX, dirY, dirZ, dir)
    --获取主玩家
    local mainPlayer = ClientCurGame:getMainPlayer()
    if not mainPlayer then
        ShowGameTips("无法获取玩家信息", 3)
        return
    end
    
    local exp = MainPlayerAttrib:getExp()
    local starNum = math.floor(exp/EXP_STAR_RATIO)
    
    --这里使用范围判断：90-110之间算"大约100"
    if starNum >= 90 and starNum <= 110 then
        ShowGameTips("当前星星数量已经超过了90个请使用完10个星星后再使用", 3)
        return
    else
        mainPlayer:starConvert(10)
        
        local newStarNum = math.floor((exp + 10 * EXP_STAR_RATIO) / EXP_STAR_RATIO)
        
        ShowGameTips("星星添加成功", 4)
        
        --统计事件
        if StatisticsTools and StatisticsTools.gameEvent then
            StatisticsTools:gameEvent("UseStarBottle_AddStars")
        end
        
        local player = mainPlayer
        local bp = player:getBackPack()
        local index = player:getCurShortcut() + SHORTCUT_START_INDEX
        
        bp:removeItem(index, 1)
        --player:shortcutItemUsed()
    end
end

--使用发射的烟花
function Firework_Create(world, grid, posX, posY, posZ, dirX, dirY, dirZ, dir)
	local fireType;
	local fireData;
	local result;

	local itemid = grid:getItemID();
	if itemid == 12829 then
		return 0;
	else
		result = 1;
		if itemid == 12831 then
			fireType = 0;
			fireData = 999;
		elseif itemid == 12832 then
			fireType = 0;
			fireData = 4999;
		elseif itemid == 12833 then
			fireType = 2;
			fireData = 0;
		elseif itemid == 12834 then
			fireType = 1;
			fireData = 0;
		elseif itemid == 12830 then
			fireType = 4;
			fireData = 0;
		elseif itemid == 12828 then
			fireType = 5;
			fireData = 0;
		elseif itemid == 12835 then
			fireType = 3;
			fireData = 0;
		elseif itemid == 12750 then
			fireType = 6;
			fireData = 0;
		elseif itemid == 12781 then
			fireType = 7;
			fireData = 0;
			
		end
	end

	world:createActorFirework(posX, posY, posZ, dirX, dirY, dirZ, fireType, fireData);
	return result;
end

--使用火箭
function Rocket_OnUse(player, world, x, y, z, dir)
	local dx, dy, dz = player:getFaceDir(0, 0, 0);
	local rocket = ActorRocket:create(world, x*100+50, y*100+100, z*100+50, dx, dy, dz);
	player:shortcutItemUsed();
	if rocket then
		rocket:playBodyEffect("acchorse", true);
		rocket:playSound("ent.3803.drop", 1.0, 1.0);
	end
	return true
end

function VillageBuild_OnUse(player, world, x, y, z, dir)
    if world:getCurMapID() == 0 then
        local groundY = GetRealTerrainHeight(x, z)
        if not groundY or groundY <= 0 then groundY = 128 end
        --GenerateVillageInNewWorld()
        --GenerateVillageMain(x, y, z, 123, 18)
        return true
    else
        if world:getCurMapID() == 1 then
            player:postInfoTips(6)
        elseif world:getCurMapID() == 2 then
            player:postInfoTips(20201)
        end
        return true
    end
end

function GenerateStrongholdBuild_OnUse(player, world, x, y, z, dir)
    if world:getCurMapID() == 0 then
        local groundY = GetRealTerrainHeight(x, z)
        if not groundY or groundY <= 0 then groundY = 128 end
        GenerateStrongholdInNewWorld()
        return true
    else
        if world:getCurMapID() == 1 then
            player:postInfoTips(6)
        elseif world:getCurMapID() == 2 then
            player:postInfoTips(20201)
        end
        return true
    end
end

function EndBulid_OnUse(player, world, x, y, z, dir)
    if world:getCurMapID() ~= 0 then
        player:postInfoTips(6)
        return true
    end
    local groundY = GetRealTerrainHeight(x, z)  -- 你需要实现
    local islandBottomY = groundY + 35
    
    -- 添加：在地面生成丛林神庙（概率由函数内部20%决定）
    GenerateJungleTemple(world, x, groundY, z, dir)
    
    return true
end

function SimpleVillageBulid_OnUse(player, world, x, y, z, dir)
    if world:getCurMapID() ~= 0 then
        return true
    end
    local groundY = GetRealTerrainHeight(x, z)  -- 你需要实现
    local islandBottomY = groundY + 35
    
    -- 添加：在地面生成丛林神庙（概率由函数内部20%决定）
    SimpleHouse_South(x, groundY, z)
    
    player:shortcutItemUsed()
    return true
end

function RavineBulid_OnUse(player, world, x, y, z, dir)
    if world:getCurMapID() ~= 0 then
        player:postInfoTips(6)
        return true
    end
    local groundY = GetRealTerrainHeight(x, z)  -- 你需要实现
    local islandBottomY = groundY + 35
    
    -- 添加：在地面生成丛林神庙（概率由函数内部20%决定）
    GenerateRavineInNewWorld()
    
    return true
end

--使用海绵
function Sponge_OnUse(player, world, x, y, z, dir)
    local id = world:getBlockID(x, y, z)
    
    --检查目标方块是否是水
    if id == BLOCK_STILL_WATER or id == BLOCK_FLOW_WATER then
        --将水方块变为空气
        world:setBlockAll(x, y, z, 0, 0)
        
        --吸收周围的水
        local absorptionRange = 5  --吸水范围
        local waterAbsorbed = 1  --已经吸收了目标位置的水
        
        for dx = -absorptionRange, absorptionRange do
            for dy = -absorptionRange, absorptionRange do
                for dz = -absorptionRange, absorptionRange do
                    local nx = x + dx
                    local ny = y + dy  
                    local nz = z + dz
                    
                    --检查距离
                    local distance = math.sqrt(dx*dx + dy*dy + dz*dz)
                    if distance <= absorptionRange then
                        local blockId = world:getBlockID(nx, ny, nz)
                        
                        if blockId == BLOCK_STILL_WATER or blockId == BLOCK_FLOW_WATER then
                            world:setBlockAll(nx, ny, nz, 0, 0)
                            waterAbsorbed = waterAbsorbed + 1
                        end
                    end
                end
            end
        end
        
        --显示吸收了多少水方块
        --ShowGameTips("海绵吸收了 " .. waterAbsorbed .. " 个水", 3)
        
        return true
    else
        --如果不是水，显示提示
        --ShowGameTips("这里没有水可以吸收", 3)
    end
    
    return false
end

-- 使用南瓜灯生成铁傀儡或雪傀儡
function PumpkinLantern_OnUse(player, world, x, y, z, dir)
    local nx, ny, nz = NeighborBlock(x, y, z, dir)
    
    if not world:canPlaceBlockAt(nx, ny, nz, 816) then
        return false
    end
    
    local placedir = player:getCurPlaceDir()
    world:setBlockAll(nx, ny, nz, 816, placedir)
    player:playBlockPlaceSound(816, nx, ny, nz)
    player:shortcutItemUsed()
    
    -- 统一的结构检查与处理
    local structures = {
        {
            mob_id = 3070,
            name = "铁傀儡",
            check = function()
                -- 检查南瓜下方是否是铁块
                if world:getBlockID(nx, ny-1, nz) ~= 411 then
                    return false
                end
                -- 检查南瓜下方铁块的下方是否是铁块
                if world:getBlockID(nx, ny-2, nz) ~= 411 then
                    return false
                end
                -- 检查南北方向结构（左右是铁块）
                local northSouthValid = (world:getBlockID(nx-1, ny-1, nz) == 411 and 
                                         world:getBlockID(nx+1, ny-1, nz) == 411)
                -- 检查东西方向结构（前后是铁块）
                local eastWestValid = (world:getBlockID(nx, ny-1, nz-1) == 411 and 
                                       world:getBlockID(nx, ny-1, nz+1) == 411)
                return northSouthValid or eastWestValid
            end,
            remove = function()
                -- 删除南瓜
                world:setBlockAll(nx, ny, nz, 0, 0)
                -- 删除南瓜下方的铁块
                world:setBlockAll(nx, ny-1, nz, 0, 0)
                -- 删除南瓜下方铁块的下方铁块
                world:setBlockAll(nx, ny-2, nz, 0, 0)
                -- 检查南北方向结构（左右是铁块）
                if world:getBlockID(nx-1, ny-1, nz) == 411 and 
                   world:getBlockID(nx+1, ny-1, nz) == 411 then
                    world:setBlockAll(nx-1, ny-1, nz, 0, 0)
                    world:setBlockAll(nx+1, ny-1, nz, 0, 0)
                end
                -- 检查东西方向结构（前后是铁块）
                if world:getBlockID(nx, ny-1, nz-1) == 411 and 
                   world:getBlockID(nx, ny-1, nz+1) == 411 then
                    world:setBlockAll(nx, ny-1, nz-1, 0, 0)
                    world:setBlockAll(nx, ny-1, nz+1, 0, 0)
                end
            end
        },
        {
            mob_id = 3068,
            name = "雪傀儡",
            check = function()
                -- 检查南瓜下方是否是雪块
                if world:getBlockID(nx, ny-1, nz) ~= 122 then
                    return false
                end
                -- 检查南瓜下方雪块的下方是否是雪块
                if world:getBlockID(nx, ny-2, nz) ~= 122 then
                    return false
                end
                return true
            end,
            remove = function()
                -- 删除南瓜
                world:setBlockAll(nx, ny, nz, 0, 0)
                -- 删除南瓜下方的雪块
                world:setBlockAll(nx, ny-1, nz, 0, 0)
                -- 删除南瓜下方雪块的下方雪块
                world:setBlockAll(nx, ny-2, nz, 0, 0)
            end
        }
    }
    
    for _, structure in ipairs(structures) do
        if structure.check() then
            structure.remove()
            
            ClientCurGame:addmob(structure.mob_id, "0")
            return true
        end
    end
    
    return true
end


--使用调试棒
function DebuggingRod_OnUse(player, world, x,y,z,dir)
	if world:getBlockID(x,y,z) > 0 then
		blockdata = world:getBlockData(x,y,z)
		if blockdata > -1 then
			world:setBlockData(x,y,z, blockdata+1)
			--ShowGameTips("改变了", 3)
			return true
		end
	end
	return false
end

--使用钓鱼竿
function FishingRod_OnUse(player, world, x, y, z, dir)

    --检查点击的方块是否是水
    local blockID = world:getBlockID(x, y, z)
    local isInWater = (blockID == BLOCK_STILL_WATER or blockID == BLOCK_FLOW_WATER)
    
    if isInWater then
        
        --ID是物品name是名字weight是权重（概率）
        local fishingLoot = {
            {id = 12520, name = "鲜鱼", weight = 50},
            {id = 12524, name = "三文鱼", weight = 25},
            {id = 710, name = "线", weight = 0.5},
            {id = 12701, name = "水瓶", weight = 0.5},
            {id = 12526, name = "奇怪的肘子", weight = 0.8},
            {id = 246, name = "海带", weight = 0.8},
            {id = 11307, name = "皮革", weight = 0.8},
            {id = 11314, name = "简易木碗", weight = 0.5},
            {id = 11323, name = "小木棍", weight = 0.2},
            {id = 11515, name = "黑色颜料", weight = 0.1},
            {id = 12070, name = "钓鱼竿", weight = 0.2},
            {id = 12050, name = "木制短弓", weight = 0.1},
            {id = 11805, name = "空白卷轴", weight = 0.1},
            {id = 11810, name = "坐骑的鞍", weight = 0.5},
            {id = 248, name = "荷叶", weight = 0.4},
            
        }
        
        -- 计算总权重
        local totalWeight = 0
        for _, item in ipairs(fishingLoot) do
            totalWeight = totalWeight + item.weight
        end
        
        --生成随机数
        local randomValue = math.random(1, totalWeight)
        
        --根据权重选择物品
        local selectedItem = fishingLoot[1] -- 默认第一个
        local currentWeight = 0
        
        for _, item in ipairs(fishingLoot) do
            currentWeight = currentWeight + item.weight
            if randomValue <= currentWeight then
                selectedItem = item
                break
            end
        end
        
        local itemId = selectedItem.id
        local count = 1
        
        --小概率获得多个物品
        if math.random(1, 20) == 1 then
            count = math.random(2, 3)
        end
        
        -- 直接丢弃物品
        local success = false
        
        -- 尝试方法1: 使用player:throwItem
        success = pcall(function()
            return player:throwItem(itemId, count)
        end)
        
        -- 方法1失败则尝试添加到背包
        if not success then
            success = pcall(function()
                local bp = player:getBackPack()
                if bp:addItem(itemId, count) >= 0 then
                    return true
                end
                return false
            end)
        end
        
        -- 减少鱼竿耐久度
        user:addCurToolDuration(-1)
    end
end

-- 全局状态表
JukeboxStates = JukeboxStates or {}

local allRecordFrames = {
    "RecordFrame", "Record1Frame", "Record2Frame", "Record3Frame",
    "Record4Frame", "Record5Frame", "Record6Frame", "Record7Frame",
    "Record8Frame", "Record9Frame", "Record10Frame", "Record11Frame"
}

local recordToMusic = {
    [11811] = "sounds/music/records/record11.ogg",
    [11812] = "sounds/music/records/record13.ogg",
    [11813] = "sounds/music/records/blocks.ogg",
    [11814] = "sounds/music/records/cat.ogg",
    [11815] = "sounds/music/records/chirp.ogg",
    [11816] = "sounds/music/records/far.ogg",
    [11817] = "sounds/music/record/mall.ogg",
    [11818] = "sounds/music/records/mellohi.ogg",
    [11819] = "sounds/music/records/stal.ogg",
    [11820] = "sounds/music/records/strad.ogg",
    [11821] = "sounds/music/records/wait.ogg",
    [11822] = "sounds/music/records/ward.ogg",
}

local recordToFrame = {
    [11811] = "RecordFrame",
    [11812] = "Record1Frame",
    [11813] = "Record2Frame",
    [11814] = "Record3Frame",
    [11815] = "Record4Frame",
    [11816] = "Record5Frame",
    [11817] = "Record6Frame",
    [11818] = "Record7Frame",
    [11819] = "Record8Frame",
    [11820] = "Record9Frame",
    [11821] = "Record10Frame",
    [11822] = "Record11Frame",
}

function Record_OnUse(player, world, x, y, z, dir)
    local blockID = world:getBlockID(x, y, z)
    if blockID ~= 754 then return false end

    local key = x .. "," .. y .. "," .. z
    local storedID = JukeboxStates[key]

    -- 如果唱片机有唱片
    if storedID then
        local curToolID = player:getCurToolID()
        -- 如果手中物品与唱片机内的唱片 ID 相同 → 无反应
        if curToolID == storedID then
            return true
        end

        -- 否则（手中物品不同或不是唱片）→ 弹出并停止
        local spawnX, spawnY, spawnZ = x + 0.5, y + 1.5, z + 0.5
        -- 尝试两种参数顺序
        local spawnSuccess = false
        spawnSuccess, _ = pcall(function()
            world:spawnItem(spawnX, spawnY, spawnZ, storedID, 1)
        end)
        if not spawnSuccess then
            spawnSuccess, _ = pcall(function()
                world:spawnItem(storedID, 1, spawnX, spawnY, spawnZ)
            end)
        end

        JukeboxStates[key] = nil
        pcall(function() ClientMgr:stopMusic() end)

        for _, fn in ipairs(allRecordFrames) do
            pcall(function()
                local f = getglobal(fn)
                if f then f:Hide() end
            end)
        end
        return true
    end

    -- 唱片机为空 → 尝试放入
    local recordID = player:getCurToolID()
    local musicPath = recordToMusic[recordID]
    if not musicPath then
        return false  -- 手中不是唱片
    end

    -- 消耗物品（非创造模式）
    if not world:isGodMode() then
        player:shortcutItemUsed()
    end

    JukeboxStates[key] = recordID
    pcall(function() ClientMgr:playMusic(musicPath, false) end)

    -- 显示对应封面
    local frameName = recordToFrame[recordID]
    if frameName then
        pcall(function()
            local recordFrame = getglobal(frameName)
            if recordFrame then
                for _, fn in ipairs(allRecordFrames) do
                    local f = getglobal(fn)
                    if f then f:Hide() end
                end
                recordFrame:Show()
                threadpool:work(function()
                    threadpool:wait(5)
                    if recordFrame then recordFrame:Hide() end
                end)
            end
        end)
    end

    return true
end

-------------------------------------------------
-- 传送物品/技能回调
-------------------------------------------------
function teleportmap_OnUse(player, world, x, y, z, dir)
    local rocket = player:getRidingRocket();
    if rocket then
        rocket:teleportMap(0);
    end
end

function teleportmap1_OnUse(player, world, x, y, z, dir)
    local rocket = player:getRidingRocket();
    if rocket then
        rocket:teleportMap(1);
    end
end

function teleportmap2_OnUse(player, world, x, y, z, dir)
    local rocket = player:getRidingRocket();
    if rocket then
        rocket:teleportMap(2);
    end
end

function teleportmap3_OnUse(player, world, x, y, z, dir)
    local rocket = player:getRidingRocket();
    if rocket then
        rocket:teleportMap(3);
    end
end