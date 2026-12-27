
--变异结果/鸡变异表
	g_MonsterEatMutate={
	[466] = {{16,3421},},--[吃的方块]={{几率，变异生物}，{几率，变异生物}，{几率，变异生物}}
	[467] = {{16,3423},},
	[468] = {{20,3424},}
	};

function MonsterMutate(monsterid, blockid)
	if g_MonsterEatMutate[blockid] ~= nil then
	   	local prob = math.random(0,100);
		local probtable = g_MonsterEatMutate[blockid];
		for i=1, #(probtable) do  
		    if prob < probtable[i][1] then
				return probtable[i][2]
			else
				prob = prob - probtable[i][1];
			end
		end 
	end
	return 0;
end

TamedAnimal_RequestReview = -1;

--小鸡
function Chicken_OnTick(mob)
	if mob:isAdult() then
		mob:dropItem(12052, 1)
	end
end

--企鹅
function Penguin_OnTick(mob)
	if mob:isAdult() then
		mob:dropItem(12053, 1)
	end
end

--年兽下蛋
function Nian_OnTick(mob)
	local prob = math.random(0,10);
	if prob < 3 then
		mob:dropItem(12567, 1)
		mob:playSound("ent.3606.egg", 1.0, 1.0);
	elseif prob < 7 then
		mob:dropItem(12568, 1)
    		mob:playSound("ent.3606.egg", 1.0, 1.0);
	elseif prob < 9 then
		mob:dropItem(12837, 1)
		mob:playSound("ent.3606.egg", 1.0, 1.0);
	end

end

--设置繁殖
function  InitBreedingItem()
	MobAddBreedingItem(3407, 12516, 2)
	MobAddBreedingItem(3407, 12517, 2)
	MobAddBreedingItem(3407, 12518, 2)
	MobAddBreedingItem(3407, 12519, 2)
	MobAddBreedingItem(3407, 12522, 2)
	MobAddBreedingItem(3407, 12523, 2)
	MobAddBreedingItem(3407, 12526, 2)
	
	MobAddBreedingItem(3408, 12516, 2)
	MobAddBreedingItem(3408, 12517, 2)
	MobAddBreedingItem(3408, 12518, 2)
	MobAddBreedingItem(3408, 12519, 2)
	MobAddBreedingItem(3408, 12522, 2)
	MobAddBreedingItem(3408, 12523, 2)
	MobAddBreedingItem(3408, 12526, 2)

	
	MobAddBreedingItem(3809, 12516, 2)
	MobAddBreedingItem(3809, 12517, 2)
	MobAddBreedingItem(3809, 12518, 2)
	MobAddBreedingItem(3809, 12519, 2)
	MobAddBreedingItem(3809, 12522, 2)
	MobAddBreedingItem(3809, 12523, 2)
	MobAddBreedingItem(3809, 12526, 2)
	
	MobAddBreedingItem(3810, 12516, 2)
	MobAddBreedingItem(3810, 12517, 2)
	MobAddBreedingItem(3810, 12518, 2)
	MobAddBreedingItem(3810, 12519, 2)
	MobAddBreedingItem(3810, 12522, 2)
	MobAddBreedingItem(3810, 12523, 2)
	MobAddBreedingItem(3810, 12526, 2)
	
	MobAddBreedingItem(3402, 12577, 2)
	MobAddBreedingItem(3811, 236, 2)
	
	MobAddBreedingItem(3403, 229, 2)
	MobAddBreedingItem(3814, 229, 2)
	
	MobAddBreedingItem(3401, 229, 2)
	MobAddBreedingItem(3401, 228, 3)
	MobAddBreedingItem(3812, 229, 2)
	
	MobAddBreedingItem(3400, 11400, 2)
	MobAddBreedingItem(3400, 11401, 2)
	MobAddBreedingItem(3400, 11402, 2)
	
	MobAddBreedingItem(3409, 11403, 2)
	
	MobAddBreedingItem(3813, 11400, 2)
	MobAddBreedingItem(3813, 11401, 2)
	MobAddBreedingItem(3813, 11402, 2)
	
	MobAddBreedingItem(3813, 11402, 2)

	MobAddBreedingItem(3410, 12508, 1)
	MobAddBreedingItem(3410, 11321, 2)
	MobAddBreedingItem(3405, 12524, 1)
	MobAddBreedingItem(3405, 12546, 2)
	MobAddBreedingItem(3406, 12543, 1)
	MobAddBreedingItem(3406, 12558, 2)
	
	MobAddBreedingItem(3414, 12500, 1)
	MobAddBreedingItem(3415, 12500, 1)

	MobAddBreedingItem(3817, 12508, 1)
	MobAddBreedingItem(3820, 12524, 1)
	MobAddBreedingItem(3818, 12543, 1)
	
	MobAddBreedingItem(3430, 11302, 1)
	MobAddBreedingItem(3431, 11302, 1)
	MobAddBreedingItem(3432, 11302, 1)
	
	MobAddBreedingItem(3433, 12503, 1)
	MobAddBreedingItem(3434, 12503, 1)
	MobAddBreedingItem(3435, 12503, 1)
	
	MobAddBreedingItem(3436, 11211, 1)
	MobAddBreedingItem(3437, 11211, 1)
	MobAddBreedingItem(3438, 11211, 1)
	
	MobAddBreedingItem(3509, 980, 1)
	
	MobAddBreedingItem(3404, 229, 2)
	MobAddBreedingItem(3404, 228, 3)
	MobAddBreedingItem(3815, 229, 2)
	
	MobAddBreedingItem(3426, 12520, 2)
	MobAddBreedingItem(3426, 12520, 3)
	MobAddBreedingItem(3816, 12520, 2)
	
	--灯笼鱼
	MobAddBreedingItem(3600, 12520, 2)
	MobAddBreedingItem(3600, 12518, 2)
	MobAddBreedingItem(3800, 12519, 2)
	
	MobAddBreedingItem(3439, 241, 1)
	MobAddBreedingItem(3440, 241, 1)
	MobAddBreedingItem(3441, 241, 1)
	
	--萤火虫
	MobAddBreedingItem(3419, 11053, 1)
	MobAddBreedingItem(3419, 12504, 1)
	MobAddBreedingItem(3419, 12511, 1)
	
	--驯服小外星人A
	MobAddBreedingItem(3124, 12553, 1)	
	MobAddBreedingItem(3125, 12557, 1)	
	MobAddBreedingItem(3126, 12552, 1)	
	
end

--狼
function F3407_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:setCanRideByPlayer(false);
	actor:addAiTaskSwimming(1) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAITargetFollowingPlayer(3, 10, false, 1); --第二个参数是每tick首次查找玩家的概率, 第三个是是否可视当遮挡的时候就不跟踪了，第四个是跟随的速度
	actor:addAiTaskSit(2) --坐下
	actor:addAiTaskTargetOnwnerHurtee(3) --主人被打帮忙
	actor:addAiTaskTargetOnwnerHurter(3) --主人攻击帮忙
	actor:addAiTaskTargetHurtee(3, true) --自己被打反击
	actor:addAiLeapAtTarget(4, 40.0, 200, 400) --跳跃攻击
	actor:addAiTaskAtk(4, 0, true, 1.0) --近战攻击
	actor:addAiMate(2, 1.0) --繁殖
	actor:addAiTaskFollowOwner(6, 2.0, 1000,200) --跟随主人
	actor:addAiTaskBeg(7, 11302, 800) --喜欢食物
	actor:addAiTaskTargetNonTamed(8, 3403, 200) --攻击生物
	actor:addAiTaskWatchClosest(9, 600) --看附近的玩家
	actor:addAiTaskWander(10, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(10, 60) --左右看看
	actor:addAiTaskTargetSpecificEntity(2, 3131, 10) --攻击生物（硫磺弓手）
	actor:addAiTaskTargetSpecificEntity(2, 3132, 10) --攻击生物（混乱弓手）
	actor:addAiTaskTargetSpecificEntity(2, 3400, 10) --攻击生物（鸡）
	actor:addAiTaskTargetSpecificEntity(2, 3401, 10) --攻击生物（牛）
	actor:addAiTaskTargetSpecificEntity(2, 3402, 10) --攻击生物（猪）
	actor:addAiTaskTargetSpecificEntity(2, 3403, 10) --攻击生物（羊）
	actor:addAiTaskTargetSpecificEntity(2, 3425, 10) --攻击生物（混乱弓手）
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
end

--tame_item: 用于驯服的物品
--tamed_mob: 驯服后的mob id
--tame_prob: 1/tame_prob的概率会驯服
function TameAnimal_Interact(mob, player, tame_item, tamed_mob, tame_prob)
	local itemid = player:getCurToolID()
	if itemid ~= tame_item then return false end

	local itemused = (mob:onFeed(itemid)==1)
	if not mob:getAngry() then
		if math.random(1,tame_prob) == 1  then
			mob:mobTamed(player:getUin(), tamed_mob)
			if tamed_mob == 3405 or tamed_mob == 3406 or tamed_mob == 3410 or tamed_mob == 3415 then
				TamedAnimal_RequestReview = 3;
			end
		else	
			mob:playTameEffect(false)
		end
		itemused = true
	end

	if itemused then player:shortcutItemUsed() end
	return true
end

function F3407_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if itemid >= 11501 and itemid <= 11514 then
			color = itemid - 11500
			if mob:getCollarColor() ~= color  then
				player:shortcutItemUsed()
				mob:setCollarColor(color)
				return true
			end
		end
		
		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			mob:setAISitting(not mob:getSitting())
			return true
		end
	end
	
	return TameAnimal_Interact(mob, player, 11302, 3408, 3);
end	

--小狼
function F3809_Init(mob)
	mob:setGrowingAge(-24600)
end

function F3809_SetAi(actor)
	--寻路是否要避水
	actor:setAvoidWater(true)
	--参数 优先级，设置了这个ai表示会游泳
	actor:addAiTaskSwimming(1)
	actor:addAiTaskSit(2)
	actor:addAiLeapAtTarget(3, 40.0, 200, 400)
	--参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskAtk(4, 0, true, 1.0)
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiMate(6, 1.0)
	actor:addAiTaskWander(7, 1.0)
	--参数 优先级，喜欢的食物，距离
	actor:addAiTaskBeg(8, 11302, 800)
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskTargetOnwnerHurtee(1)
	actor:addAiTaskTargetOnwnerHurter(2)
	actor:addAiTaskTargetHurtee(3, true)
	--参数  优先级，未驯服时攻击的怪物id，概率
	actor:addAiTaskTargetNonTamed(4, 3403, 200)
	actor:addAiTaskTargetSpecificEntity(2, 3131, 10) --攻击生物（硫磺弓手）
	actor:addAiTaskTargetSpecificEntity(2, 3132, 10) --攻击生物（混乱弓手）
end

function F3809_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if itemid ~= 0 then
			if mob:isBreedItem(itemid)>0 and mob:getAttrib():getHP() < mob:getAttrib():getMaxHP()  then
				mob:getAttrib():addHP(DefMgr:getFoodDef(itemid).HealAmount)
				player:shortcutItemUsed()
				return  true
			elseif 	itemid > 11500 and itemid <= 11514  then
				color = itemid - 11500
				if mob:getCollarColor() ~= color  then
					player:shortcutItemUsed()
					mob:setCollarColor(color)
					return true
				end
			end
		end
		
		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			mob:setAISitting(not mob:getSitting())
			return true
		end
	elseif itemid == 11302 and (not mob:getAngry())  then	
		player:shortcutItemUsed()
		if math.random(0,2) == 0  then
			mob:mobTamed(player:getUin(), 3810)
		else	
			mob:playTameEffect(false)
		end
		
		return true
	elseif itemid == 12509 and not mob:isAdult() then		-- 瓶装牛奶
		player:playCurToolSound()
		player:shortcutItemUsed()
		if math.random(1,5) == 4 then
			mob:setGrowingAge(-1)
		end
		return true
	end
	
	return false
end	


--狗
function F3408_SetAi(actor)
	--寻路是否要避水
	actor:setAvoidWater(true)
	--参数 优先级，设置了这个ai表示会游泳
	actor:addAITaskToppleOver(0)
	actor:addAITaskSitbyItem(0, 2)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiLeapAtTarget(3, 40.0, 200, 400)
	--参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskAtk(4, 0, true, 2.0)
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiMate(6, 1.0)
	actor:addAiTaskWander(7, 1.0)
	--参数 优先级，喜欢的食物，距离
	actor:addAiTaskBeg(8, 11302, 800)
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskTargetOnwnerHurtee(1)
	actor:addAiTaskTargetOnwnerHurter(2)
	actor:addAiTaskTargetHurtee(3, true)
	actor:addAiTaskSleep(1, 4000, 100*20) --游戏里面1小时, 睡100秒
end

function F3408_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if itemid ~= 0 then
			if mob:isBreedItem(itemid)>0 and mob:getAttrib():getHP() < mob:getAttrib():getMaxHP()  then
				mob:getAttrib():addHP(DefMgr:getFoodDef(itemid).HealAmount)
				player:shortcutItemUsed()
				return  true
			elseif 	itemid > 11500 and itemid <= 11514  then
				color = itemid - 11500
				if mob:getCollarColor() ~= color  then
					player:shortcutItemUsed()
					mob:setCollarColor(color)
					return true
				end
			end
		end
		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			if (player:getFlagBit(16) == false and not mob:getAIToppleOver()) or mob:getAIToppleOver() then
				mob:setAIToppleOver(not mob:getAIToppleOver())
			end
			return true
		end	
	end
	
	return false
end	

--小狗
function F3810_Init(mob)
	mob:setGrowingAge(-24600)
end

function F3810_SetAi(actor)
	--寻路是否要避水
	actor:setAvoidWater(true)
	--参数 优先级，设置了这个ai表示会游泳
	actor:addAITaskSitbyItem(0, 2)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskSit(2)
	actor:addAiLeapAtTarget(3, 0.4, 200, 400)
	--参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskAtk(4, 0, true, 1.0)
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiMate(6, 1.0)
	actor:addAiTaskWander(7, 1.0)
	--参数 优先级，喜欢的食物，距离
	actor:addAiTaskBeg(8, 11302, 800)
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskSleep(1, 4000, 100*20) --游戏里面1小时, 睡100秒
	actor:addAiTaskTargetOnwnerHurtee(1)
	actor:addAiTaskTargetOnwnerHurter(2)
	actor:addAiTaskTargetHurtee(3, true)
end

--哮天犬
function F4200_Init(mob)
	mob:setAvoidWater(false)
end

function F4200_SetAi(actor)
	actor:addAiTaskPetDanceToPlayer(0, 8000, 2500, 100, 100, 2);
	--actor:addAiTaskClosestDance(1, 30, 2, 2, 100*20, 2, 10*20, 100)
	actor:addAiTaskFollowOwner(2, 2.0, 500, 300, 1200)
	actor:showSkin('part1', true);
	actor:showSkin('part2', true);
end

function F3810_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if itemid ~= 0 then
			if mob:isBreedItem(itemid)>0 and mob:getAttrib():getHP() < mob:getAttrib():getMaxHP()  then
				mob:getAttrib():addHP(DefMgr:getFoodDef(itemid).HealAmount)
				player:shortcutItemUsed()
				return  true
			elseif 	itemid > 11500 and itemid <= 11514  then
				color = itemid - 11500
				if mob:getCollarColor() ~= color  then
					player:shortcutItemUsed()
					mob:setCollarColor(color)
					return true
				end
			end
		end     
	
	    if itemid == 12509 and not mob:isAdult() then		-- 瓶装牛奶
		    player:playCurToolSound()
		    player:shortcutItemUsed()
		    if math.random(1,5) == 4 then
			    mob:setGrowingAge(-1)
		    end
		    return true
	    end

		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			mob:setAISitting(not mob:getSitting())
			return true
		end
	end
	
	return false
end	

--年兽野生
function F3505_SetAi(actor)
	--寻路是否要避水
	actor:setAvoidWater(true)
	--参数 优先级，设置了这个ai表示会游泳
	actor:addAiTaskPanic(1, 3)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskSit(2)
	actor:addAiLeapAtTarget(3, 40.0, 200, 400)
	--参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskAtk(4, 0, true, 2.0)
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiMate(6, 1.0)
	actor:addAiTaskWander(7, 1.0)
	--参数 优先级，喜欢的食物，距离
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskTargetHurtee(3, true)
	actor:addAiTaskTargetNearest(4, 0, true, 0.0)
	--参数  优先级，未驯服时攻击的怪物id，概率
	actor:addAiTaskTargetNonTamed(5, 3402, 200)
	actor:addAiTaskTargetNonTamed(6, 3403, 200)
	actor:addAiTaskTargetNonTamed(7, 3404, 200)
	actor:addAiTaskTargetNonTamed(8, 3401, 200)
end

function F3505_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if itemid >= 11501 and itemid <= 11514 then
			color = itemid - 11500
			if mob:getCollarColor() ~= color  then
				player:shortcutItemUsed()
				mob:setCollarColor(color)
				return true
			end
		end
		
		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			mob:setAISitting(not mob:getSitting())
			return true
		end
	end
	
	return TameAnimalInPanic_Interact(mob, player, 11327, 3506, 3);
end	

--年兽驯服
function F3506_SetAi(actor)
	--寻路是否要避水
	actor:setAvoidWater(true)
	--参数 优先级，设置了这个ai表示会游泳
	actor:addAiTaskSwimming(1)
	actor:addAiTaskSit(2)
	actor:addAiLeapAtTarget(3, 40.0, 200, 400)
	--参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskAtk(4, 0, true, 2.0)
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiTaskWander(7, 1.0) --闲逛
	--参数 优先级，喜欢的食物，距离
	actor:addAiTaskBeg(8, 11327, 800)
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskTargetOnwnerHurtee(1) --主人被打帮忙
	actor:addAiTaskTargetOnwnerHurter(2) --主人攻击帮忙
	actor:addAiTaskTargetHurtee(3, true) --自己被打反击
	actor:addAiTaskLayEggs(6, 6000, "ent.3606.egg", 12567, 40, 12568, 40, 12837, 20);
end

function F3506_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if itemid ~= 0 then
			if mob:isBreedItem(itemid)>0 and mob:getAttrib():getHP() < mob:getAttrib():getMaxHP()  then
				mob:getAttrib():addHP(DefMgr:getFoodDef(itemid).HealAmount)
				player:shortcutItemUsed()
				return  true
			elseif 	itemid > 11500 and itemid <= 11514  then
				color = itemid - 11500
				if mob:getCollarColor() ~= color  then
					player:shortcutItemUsed()
					mob:setCollarColor(color)
					return true
				end
			end
		end
		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			mob:setAISitting(not mob:getSitting())
			return true
		end
	end
	
	return false
end	

--福球
function F3507_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0, 60) --闲逛
end

--小恶魔野生
function F3508_SetAi(actor)
	--寻路是否要避水
	actor:setAvoidWater(true)
	--参数 优先级，设置了这个ai表示会游泳
	actor:addAiTaskPanic(1, 1.3, 0.5) --受伤逃跑
	actor:addAiTaskSit(2)
	actor:addAiTaskSwimming(1)
	--actor:addAiTaskArrowAttack(4, 1.0, 20, 60, 1500)
	actor:addAiTaskProjectileAttack(4, 1.0, 20, 60, 1500,15052,1,0,1)
	--参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiMate(6, 1.0)
	actor:addAiTaskWander(7, 1.0)
	--参数 优先级，喜欢的食物，距离
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskTargetHurtee(2, true)
	--参数  优先级，未驯服时攻击的怪物id，概率
	--actor:addAiTaskTargetNonTamed(5, 3402, 200)
	--actor:addAiTaskTargetNonTamed(6, 3403, 200)
	--actor:addAiTaskTargetNonTamed(7, 3404, 200)
	--actor:addAiTaskTargetNonTamed(8, 3401, 200)
end

function F3508_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then

		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			mob:setAISitting(not mob:getSitting())
			return true
		end
	end
	return TameAnimalInPanic_Interact(mob, player, 980, 3509, 3);
end	

function TameAnimalInPanic_Interact(mob, player, tame_item, tamed_mob, tame_prob)
	local itemid = player:getCurToolID()
	if itemid ~= tame_item then return false end

	local itemused = (mob:onFeed(itemid)==1)
	if mob:getPanic() then
		if math.random(1,tame_prob) == 1  then
			mob:mobTamed(player:getUin(), tamed_mob)
		else	
			mob:playTameEffect(false)
		end
		itemused = true
	end

	if itemused then player:shortcutItemUsed() end

	return true
end

--小恶魔驯服
function F3509_SetAi(actor)
	--寻路是否要避水
	actor:setAvoidWater(true)
	--参数 优先级，设置了这个ai表示会游泳
	actor:addAiTaskSwimming(1)
	actor:addAiTaskSit(2)
	--actor:addAiTaskArrowAttack(4, 1.0, 20, 60, 1500)
	actor:addAiTaskProjectileAttack(4, 1.0, 20, 60, 1500,15052,1,0,1)
	--参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiTaskWander(7, 1.0) --闲逛
	--参数 优先级，喜欢的食物，距离
	actor:addAiTaskBeg(8, 980, 800)
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskTargetOnwnerHurtee(1) --主人被打帮忙
	actor:addAiTaskTargetOnwnerHurter(2) --主人攻击帮忙
	actor:addAiTaskTargetHurtee(3, true) --自己被打反击
end

function F3509_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			mob:setAISitting(not mob:getSitting())
			return true
		end
	end
	
	return false
end	


--猪
function F3402_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(2, 1.25)
	actor:addAiMate(3, 1.0, 3, 5)
	--actor:addAiTaskTempt(4, 1.2, 236, false)
	--actor:addAiTaskTempt(4, 1.25, 11400, false)--被小麦种子吸引
	actor:addAiTaskTempt(4, 1.2, 12577, false)
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskFollowParent(6, 1.1)
	actor:addAiTaskWander(7, 1.0)
	actor:addAiTaskWatchClosest(8, 600)
	actor:addAiTaskLookIdle(9)
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
end

function F3402_Interact(mob, player)
	local itemid = player:getCurToolID()
	local ids = {11311};

	local itemid = player:getCurToolID()
	if itemid == 11400 then
		local result = ids[math.random(1)];
		if math.random(4)==1 then
			mob:dropItem(result, 1);
			mob:playSound("misc.fart", 1.0, 1.0);
		end	
		player:shortcutItemUsed();
		
		return true
		--mob:playInteractionEffect();
	end
	
	
	return false
end

--小猪
function F3811_Init(mob)
	mob:setGrowingAge(-24600)
end

function F3811_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 1.25)
	actor:addAiMate(3, 1.0)
	actor:addAiTaskTempt(4, 1.2, 236, false)
	actor:addAiTaskFollowParent(5, 1.1)
	actor:addAiTaskWander(6, 1.0)
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
end

function F3811_Interact(mob, player)
	local itemid = player:getCurToolID()	
	if itemid == 12509 and not mob:isAdult() then		-- 瓶装牛奶
		player:playCurToolSound()
		player:shortcutItemUsed()
		if math.random(1,5) == 4 then
			mob:setGrowingAge(-1)
		end
		return true
	end
	
	return false
end	

--野人猎手
function F3105_SetAi(actor)
	actor:setSunHurt(true)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskRestrictSun(2)
	actor:addAiTaskFleeSun(3, 1.0)
	actor:addAiTaskPanic(1, 3.25,0.0001)
	--actor:addAiTaskArrowAttack(4, 1.0, 80, 60, 1500, true)--最后一个参数是是否在追击玩家的过程中寻找障碍躲避
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15050,1,0,1)
	actor:addAiTaskSleep(0, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskRide(0,3107, 3000) --第二个参数要骑上的怪物id，第三个参数是距离单位厘米
	actor:addAiTaskRide(0,3107, 3000) --第二个参数要骑上的怪物id，第三个参数是距离单位厘米
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskTargetHurtee(1, false)
	--参数  优先级，概率 0表示忽略，是否检查可见
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:setImmuneToFire(2)
	--免疫火焰伤害
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
	actor:addAIGetSpecialAttackattr(6, 817, 20, 1); --第二个参数是blockid,然后是每tick的概率分母,第三个参数是速度
end

function F3105_AttackEntityAsMob(mob, actor)
	if mob:getEquipItem(5) == 0 and mob:isBurning() then
		actor:setFire(100, 1)
	end
	
	return true;
end

function MobAddRandomEquipments(mob)
	if math.random() < 0.015 * 0.75 then
		local quality = 0
		local sumprob = 0
		local r = math.random() * 100
		local probs = {4.17, 8.33, 4.17, 0.05} --锁甲, 铁甲, 金甲, 钻甲, 皮甲(缺省)
		
		for i=1, 4, 1 do
			sumprob = sumprob + probs[i]
			if r < sumprob then
				quality = i
				break 
			end
		end

		local factor2 = 0.25
		for slot=0, 3, 1 do
			if slot>0 and math.random()<factor2 then break end

			local itemid = 12200 + quality*10 + slot + 1
			mob:addInitEquip(slot, itemid)
		end
	end
end

function F3105_Init(mob)
	mob:setCanPickUpLoot(true)
	MobAddRandomEquipments(mob)

	local factor = 0.01
	if math.random() < factor then
		if math.random(0,2) == 0 then
			mob:addInitEquip(5, 12003) --铁剑
		else
			mob:addInitEquip(5, 11003) --铁斧
		end
	end
end

--野人
function F3101_SetAi(actor)
    actor:addAIPlant(1, 100, 8, 100, 11400, 1, 0, 0, 24)
	--actor:setCanPassClosedWoodenDoors(true)
	actor:setSunHurt(true)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskBreakDoor(1)
	--actor:addAIEatFood(6, 1, 32, 500, 0, 12526)--神秘吃食物留着看看
	actor:addAiTaskPanic(1, 3.25,0.0001)
	actor:addAiTaskAtk(2, 0, false, 1.0)
	actor:addAiTaskMoveTowardsRestriction(4, 1.0)
	actor:addAiTaskWander(6, 1.0)
	actor:addAiTaskWatchClosest(7, 800)
	actor:addAiTaskLookIdle(7)
	actor:addAiTaskRide(0,3407, 3000) --第二个参数要骑上的怪物id，第三个参数是距离单位厘米
	actor:addAiTaskKickAway(3, 3109, 200, 100);	--第二个参数是怪物id,第三个参数是每tick触发这个ai的概率，第四个参数是力度
	actor:addAiTaskTargetHurtee(1, true)
	actor:addAiTaskRide(0,3107, 3000) --第二个参数要骑上的怪物id，第三个参数是距离单位厘米
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:setImmuneToFire(2)
	--免疫火焰伤害
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
	actor:addAiTaskTargetSpecificEntity(2, 3070, 10) --攻击生物（铁傀儡）
end

function F3101_AttackEntityAsMob(mob, actor)
	if mob:getEquipItem(5) == 0 and mob:isBurning() then
		actor:setFire(100, 1)
	end
	
	return true;
end

function MobAddRandomEquipments(mob)
	if math.random() < 0.015 * 0.75 then
		local quality = 0
		local sumprob = 0
		local r = math.random() * 100
		local probs = {4.17, 8.33, 4.17, 0.05} --锁甲, 铁甲, 金甲, 钻甲, 皮甲(缺省)
		
		for i=1, 4, 1 do
			sumprob = sumprob + probs[i]
			if r < sumprob then
				quality = i
				break 
			end
		end

		local factor2 = 0.25
		for slot=0, 3, 1 do
			if slot>0 and math.random()<factor2 then break end

			local itemid = 12200 + quality*10 + slot + 1
			mob:addInitEquip(slot, itemid)
		end
	end
end

function F3101_Init(mob)
    mob:setCanPickUpLoot(true)
    MobAddRandomEquipments(mob) -- 先随机基础装备

    local factor = 100
    if math.random() < factor then
        -- 定义可选的武器列表（ID可自行替换）
        local weapon_list = {
            12003, -- 铁剑
            11003, -- 铁斧
            13003, -- 铁镐
            14003, -- 铁锹
        }
        
        -- 随机选择 1 个武器
        local random_weapon = weapon_list[math.random(1, #weapon_list)]
        mob:addInitEquip(5, random_weapon) -- 装备到槽位5
    end
end

--野人萌宝
function F3102_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskBreakDoor(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskAtk(2, 0, false, 1.0)
	--actor:addAiTaskMoveTowardsRestriction(4, 1.0)
	actor:addAiTaskWander(6, 1.0)
	actor:addAiTaskWatchClosest(7, 800)
	actor:addAiTaskLookIdle(7)
	actor:addAiTaskRide(0,3107, 3000) --第二个参数要骑上的怪物id，第三个参数是距离单位厘米
	actor:addAiTaskTargetHurtee(1, true)
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:setImmuneToFire(2)
	--免疫火焰伤害
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
	actor:addAiTaskTargetSpecificEntity(2, 3070, 10) --攻击生物（铁傀儡）
	actor:addAiTaskMakeTrouble(3, 239, 160, 1, 20, true)   -- 第二个参数是方块的id, 第三个是概率 ,第四个是速度。第五个是搜寻的范围，第五个是击碎还是使用  破坏西瓜
	actor:addAiTaskMakeTrouble(3, 229, 160, 1, 20, true)   -- 破坏小麦
	actor:addAiTaskMakeTrouble(3, 230, 160, 1, 20, true)   -- 破坏南瓜
	actor:addAiTaskMakeTrouble(3, 236, 160, 1, 20, true)   -- 破坏胡萝卜
	actor:addAiTaskMakeTrouble(3, 241, 160, 1, 20, true)   -- 破坏土豆
	actor:addAiTaskMakeTrouble(3, 724, 160, 1, 20, false)  -- 乱按开关
	actor:addAiTaskMakeTrouble(3, 715, 160, 1, 20, false)  -- 乱按木按钮
	actor:addAiTaskMakeTrouble(3, 716, 160, 1, 20, false)  -- 乱按石按钮
	actor:addAiTaskSleep(1, 4000, 100*20) --游戏里面5小时, 睡100秒
end

function F3102_AttackEntityAsMob(mob, actor)
	if mob:getEquipItem(5) == 0 and mob:isBurning() then
		actor:setFire(100, 1)
	end
	
	return true;
end

function F3102_Init(mob)
end

function F3102_AttackEntityAsMob(mob, actor)
	if mob:getEquipItem(5) == 0 and mob:isBurning() then
		actor:setFire(100, 1)
	end
	
	return true;
end

function MobAddRandomEquipments(mob)
	if math.random() < 0.015 * 0.75 then
		local quality = 0
		local sumprob = 0
		local r = math.random() * 100
		local probs = {4.17, 8.33, 4.17, 0.05} --锁甲, 铁甲, 金甲, 钻甲, 皮甲(缺省)
		
		for i=1, 4, 1 do
			sumprob = sumprob + probs[i]
			if r < sumprob then
				quality = i
				break 
			end
		end

		local factor2 = 0.25
		for slot=0, 3, 1 do
			if slot>0 and math.random()<factor2 then break end

			local itemid = 12200 + quality*10 + slot + 1
			mob:addInitEquip(slot, itemid)
		end
	end
end

function F3102_Init(mob)
	mob:setCanPickUpLoot(true)
	MobAddRandomEquipments(mob)

	local factor = 0.01
	if math.random() < factor then
		if math.random(0,2) == 0 then
			mob:addInitEquip(5, 12003) --铁剑
		else
			mob:addInitEquip(5, 11003) --铁斧
		end
	end
end
--爆爆蛋
function F3109_SetAi(actor)
	actor:setAiInvulnerableProb(3);--新增ai 1/3概率闪避
	actor:setPathHide(1)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskBoomAtk(2) --爆炸攻击
	--actor:addAiTaskAtk(4, 0, false, 1.0)
	actor:addAiTaskWander(5, 0.8)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskTargetNearest(1, 0, true, 0.0)
	actor:addAiTaskRide(0,3107, 3000) --第二个参数要骑上的怪物id，第三个参数是距离单位厘米
	actor:addAiTaskTargetHurtee(2, false)
	actor:setImmuneToFire(2)
	--免疫火焰伤害
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
	actor:addAILoveBlock(1, 834, 1, 1); --喜欢接近某种方块的ai 第二个参数是方块id ,第三个参数是概率，第四个是走路速度
	actor:addAiTaskSleep(4, 4000, 100*20) --游戏里面5小时, 睡100秒
	
end

function F3109_AttackEntityAsMob(mob, actor)
	return false;
end

function F3109_OnFall(mob, fall)
	local time = mob:getTimeSinceIgnited() + fall*1.5
	if time > 30 - 5  then
		time = 30 - 5
	end
	
	mob:setTimeSinceIgnited(time)
	
	return true
end

function F3109_Interact(mob, player)
    local itemid = player:getCurToolID()
    
    if itemid == 11056 then
        mob:setTimeSinceIgnited(30)
        mob:playInteractionEffect();
        
        player:shortcutItemUsed();
        
        player:playCurToolSound();
        
        return true
    end
    
    return false
end

--蜘蛛
function F3107_SetAi(actor)
	actor:addAICeilingAtk(0, 200)   --第二个参数是蜘蛛爬到人头上停留的时间
	actor:addAIGoCeiling(1, 1) --第二个是每tick概率判断一下在地上走的蜘蛛是否需要爬上天花板。
	
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiLeapAtTarget(2, 40.0, 200, 600)
	actor:addAiTaskAtk(3, 0, false, 1.0)
	actor:addAiTaskWander(4, 0.8)
	actor:addAiTaskWatchClosest(5, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskRide(0,3108, 3000) --第二个参数要骑上的怪物id，第三个参数是距离单位厘米
	actor:addAiTaskTargetNearest(1, 0, true, 0.5)
	actor:addAiTaskTargetHurtee(2, false)
	actor:setImmuneToFire(2)
	--免疫火焰伤害
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
	actor:addAiTaskTargetSpecificEntity(2, 3070, 10) --攻击生物（铁傀儡）
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
end

function  F3107_IsPotionApplicable(buffid)
	if buffid == 6 then
		return false
	end
	
	return true		
end

--洞穴蜘蛛
function F3108_SetAi(actor)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiLeapAtTarget(2, 40.0, 200, 600)
	actor:addAiTaskAtk(3, 0, false, 1.0)
	actor:addAiTaskWander(4, 0.8)
	actor:addAiTaskWatchClosest(5, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskTargetNearest(1, 0, true, 0.5)
	actor:addAiTaskTargetHurtee(2, false)
	actor:addAiTaskTargetSpecificEntity(2, 3070, 10) --攻击生物（铁傀儡）
	actor:addAiTaskRide(0,3107, 3000) --第二个参数要骑上的怪物id，第三个参数是距离单位厘米
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
end

function  F3108_IsPotionApplicable(buffid)
	if buffid == 6 then
		return false
	end
	
	return true		
end

function F3108_AttackEntityAsMob(mob, actor)
	actor:addBuff(6, 1)
	return true;
end

--牛
function F3401_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 2.0)
	actor:addAiMate(2, 1.2)
	actor:addAiTaskMilking(3)
	actor:addAiLoggerHeads(4, 0.8, 12578)
	actor:addAiTaskTempt(5, 1.25, 229, false)
	actor:addAiTaskTempt(6, 1.25, 11400, false)--被小麦种子吸引
	actor:addAiTaskFollowParent(6, 1.25)
	actor:addAiTaskWander(7, 1.0)
	actor:addAiTaskWatchClosest(8, 600)
	actor:addAiTaskLookIdle(9)
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
	actor:addAiTaskSleep(2, 4000, 100*20) --游戏里面2小时, 睡100秒
end

function F3401_Interact(mob, player)
	local itemid = player:getCurToolID()
	--local ids = {11311};
	
	if itemid == ITEM_SMALL_GLASS_BOTTLE then
		if mob:getFlagBit(ACTORFLAG_AI_MILKING) then
			if mob:getMilkingTimes() > 0 then
				player:playCurToolSound()
				player:shortcutItemUsed()
				mob:setMilkingTimes(mob:getMilkingTimes()-1)
				local num = player:getBackPack():addItem(ITEM_BOTTLED_MILK, 1)
				if num ~= 1 then
					player:dropItem(ITEM_BOTTLED_MILK, 1)
				end
			else			
				mob:playBodyEffect(BODYFX_FORBIDDEN)
				mob:stopBodyEffect(BODYFX_MILKING)
			end
		else
			mob:playBodyEffect(BODYFX_AI_NEEDREEDS)
		end
		return true
	--[[elseif itemid == 11400 then		-- 小麦
		local result = ids[math.random(1)];
		if math.random(10)==1 then
			mob:dropItem(result, 1);
			mob:playSound("misc.fart", 1.0, 1.0);
		end	
		player:shortcutItemUsed();
		return true
		
		--mob:playInteractionEffect();
		--]]
		
	elseif itemid == 228 then		-- 甘蔗
		if not mob:getFlagBit(ACTORFLAG_AI_MILKING) then
			player:playCurToolSound()
			player:shortcutItemUsed()
		end
		return true
	end
	
	return false
end

--小牛
function F3812_Init(mob)
	mob:setGrowingAge(-24600)
end

function F3812_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 2.0)
	actor:addAiMate(2, 1.0)
	actor:addAiTaskTempt(3, 1.25, 229, false)
	actor:addAiTaskFollowParent(4, 1.25)
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 600)
	actor:addAiTaskLookIdle(7)
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
end

function F3812_Interact(mob, player)
	--[[
	local itemid = player:getCurToolID()
	if  itemid == ITEM_BUCKET then
		player:shortcutItemUsed();
		player:playCurToolSound();
		local num = player:getBackPack():addItem(ITEM_BUCKET_MILK, 1)
		if num ~= 1 then
			player:dropItem(ITEM_BUCKET_MILK, 1)
		end
		return true
	end
	--]]
	
	local itemid = player:getCurToolID()
	if itemid == 12509 and not mob:isAdult() then		-- 瓶装牛奶
		player:playCurToolSound()
		player:shortcutItemUsed()
		if math.random(1,4) == 4 then
			mob:setGrowingAge(-1)
		end
		return true
	end
		
	return false
end

--变异野生飞鸡
function F3421_SetAi(actor)
	actor:setCanFly(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 2)
	actor:setOxygenNeed(false) -- 是否需要氧气
	
	actor:addAIMutateFly(4, 221, 300, 1.6)   --优先级 方块id 平均多少时间触发一次(220tick 20tick是一秒) 速度(2倍)
	actor:addAIMutateFly(4, 258, 300, 1.6)   
	actor:addAIMutateFly(4, 220, 300, 1.6)
	actor:addAIMutateFly(4, 255, 300, 1.6)
	actor:addAiTaskWander(2, 1.0)
	actor:addAiTaskWatchClosest(3, 600)
	actor:addAiTaskLookIdle(5)
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间

end
function F3421_Interact(mob, player)
	return TameAnimal_Interact(mob, player, 263, 3422, 10);
end


--变异飞鸡驯服
function F3422_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 2)
	actor:setOxygenNeed(false) -- 是否需要氧气
	
	actor:addAiTaskTempt(3, 1.0, 263, false)--被星光孢子种子吸引
	
end

--变异战斗鸡
function F3423_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:setOxygenNeed(false) -- 是否需要氧气
	
	actor:addAIPatrolOnBlock(3, 550, 100, 1); --优先级 方块id tick时间(多少时间搜寻一次方块 这个时间最好弄长一点) 1是速度
	actor:addAiTargetMutate(2,550,20,102001,false,16)  --优先级,方块id（站着的方块），搜寻待攻击怪物的tick时间，  buffid, 是否离开视野就不攻击(true或false)  搜寻长度(多少方块宽)
	actor:addAiTaskAtk( 0, 0, true, 1.4) --近战攻击 这个ai是以前就有的。 一旦生物找到目标 这个ai就会起作用
	actor:addAiTaskTempt(4, 1.25, 269, false)--被荧光草吸引
	actor:addAiTaskTempt(2, 1.25, 12589, false)--被荧光弹弓吸引
	actor:addAiTaskTempt(4, 1.25, 12591, false)--被大荧光球吸引
	actor:addAiTaskWander(3, 1.0)
	actor:addAiTaskTargetHurtee(4, true) --自己被打反击
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间

end


--变异尖叫鸡
function F3424_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:setOxygenNeed(false) -- 是否需要氧气
	
	--actor:addAiTaskPanic(1, 1.4) 这个其实还有第三个参数。
	actor:addAITargetScream(1,1000)--第一个参数优先级 第二个是固定时间尖叫的每次叫的时间间隔
	actor:addAiTaskTempt(2, 1.4, 1020, false)--被鸡饲料吸引
	actor:addAITargetPanicBuff(3, 1.8, 102001) --荧光buff逃跑ai
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间

end


--鸡
function F3400_SetAi(actor)
	actor:setCanFly(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.4)
	actor:addAITargetPanicBuff(3, 1.8, 71001) --鸡毒buff逃跑
	
	--actor:addAiMate(2, 1.0)
	--引诱，参数  优先级，速度因子，种子id，是否会被角色移动惊吓
	actor:addAiTaskTempt(3, 1.0, 1020, false)
	actor:addAiTaskFollowParent(4, 1.1)
	actor:addAiTaskHatch(5, 1019, 200) --孵化200个tick, 10秒
	actor:addAiTaskEatFeedBlock(6, 1020, 40) --吃40个tick, 2秒
	actor:addAiTaskLayEggInNest(7, 1019, 12052, 3000) --3000是每3000个tick搜寻一下最近的鸡窝有没有合适下蛋的
	actor:addAiTaskWander(8, 1.0)
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(10)
	actor:addAIEatThenMutate(1, 466, 200, 1.5, 20, 100, 71001, 200)  --优先级，被吃的方块id，平均多少时间触发一次，靠近方块的速度，吃多少时间， 倒地多少时间 ,buffid,buff时间
	actor:addAIEatThenMutate(1, 467, 200, 1.5, 20, 100, 71001, 200)
	actor:addAIEatThenMutate(1, 468, 200, 1.5, 20, 100, 71001, 200)
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
	actor:addAiTaskSleep(3, 4000, 100*20) --游戏里面3小时, 睡100秒
	
	
end



function F3400_OnFall(mob, fall)
	return false
end

--小鸡
function F3813_SetAi(actor)
	actor:setCanFly(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 1.4)
	actor:addAiMate(2, 1.0)
	actor:addAiTaskTempt(3, 1.0, 1020, false)
	actor:addAiTaskFollowParent(4, 1.1)
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 600)
	actor:addAiTaskLookIdle(7)
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
end

function F3813_OnFall(mob, fall)
	return false
end

--羊
function F3403_Interact(mob, player)
	local itemid = player:getCurToolID()

	if not ClientMgr:isMobile() then
		if itemid == 11056 and mob:getSheared() then 
			return true;
		end
	end

    local curblockid, userdata = Color2BlockInfo(mob:getColor(), 600)
	if itemid == 11056 and not mob:getSheared() then
		local dropid = curblockid
		local dropnum = 1

        if userdata > 0 then
            dropid = GetDefaultBlockId(curblockid)
        end
		mob:dropItem(dropid, dropnum)
		player:shortcutItemUsed();
		player:playCurToolSound();
		mob:setSheared(true)
		return true
	elseif itemid>=11501 and itemid<=11515 and curblockid-600 ~= itemid-11500 then
		mob:setColor(GetColorFromBlockInfo(600+itemid-11500, 0))
		player:shortcutItemUsed()
		return true
	end
   --[[	
	local ids = {11311};

	local itemid = player:getCurToolID()
	if itemid == 11400 then
		local result = ids[math.random(1)];
		if math.random(10)==1 then
			mob:dropItem(result, 1);
			mob:playSound("misc.fart", 1.0, 1.0);
		end	
		player:shortcutItemUsed();
		
		--mob:playInteractionEffect();
		return true
	end
	--]]

	
	return false
end	

function F3403_Init(mob)
	mob:getBody():setHeadRotRange(360)

	local rand = math.random(0, 100)
	if rand < 5 then
		mob:setColor(GetColorFromBlockInfo(600+15, 0))    -- 15号羊毛
	elseif rand < 10 then
		mob:setColor(GetColorFromBlockInfo(600+7, 0))	
	elseif rand < 15 then
		mob:setColor(GetColorFromBlockInfo(600+8, 0))
	elseif rand < 18 then	
		mob:setColor(GetColorFromBlockInfo(600+12, 0))
	else
		if  0 == math.random(0, 500) then
			mob:setColor(GetColorFromBlockInfo(600+6, 0))
		else
			mob:setColor(GetColorFromBlockInfo(600+0, 0))
		end
	end
	
end

function F3403_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.25)
	actor:addAiMate(2, 1.0)
	actor:addAiTaskTempt(4, 1.1, 229, false)
	actor:addAiTaskTempt(4, 1.25, 11400, false)--被小麦种子吸引
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAiTaskWander(7, 1.0)
	actor:addAiTaskWatchClosest(8, 600)
	actor:addAiTaskLookIdle(9)
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
	actor:addAiTaskSleep(6, 4000, 100*20) --游戏里面6小时, 睡100秒
end

--小羊
function F3814_Init(mob)
	mob:setGrowingAge(-24600)
end

function F3814_Interact(mob, player)
	local itemid = player:getCurToolID()	
	if itemid == 12509 and not mob:isAdult() then		-- 瓶装牛奶
		player:playCurToolSound()
		player:shortcutItemUsed()
		if math.random(1,5) == 4 then
			mob:setGrowingAge(-1)
		end
		return true
	end
	
	return false
end	

function F3814_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 1.25)
	actor:addAiMate(2, 1.0)
	actor:addAiTaskTempt(4, 1.1, 229, false)
	actor:addAiTaskFollowParent(5, 1.1)
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskWander(7, 1.0)
	actor:addAiTaskWatchClosest(8, 600)
	actor:addAiTaskLookIdle(9)
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
	actor:addAiTaskSleep(6, 4000, 1000*20) --游戏里面6小时, 睡1000秒
end

--马
function F3404_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.4) --受伤逃跑
	actor:addAiTaskAtk(1, 0, true, 1.2) --近战攻击
	actor:addAiMate(2, 0.5) --繁殖
	actor:addAiTaskTempt(3, 1.0, 229, false)
	actor:addAiTaskTempt(4, 1.0, 11326, false)
	actor:addAiTaskTempt(4, 1.0, 12500, false)
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近的玩家
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
end
function F3404_Interact(mob, player)
	return TameAnimal_Interact(mob, player, 263, 3422, 10);
end

--小马
function F3815_Init(mob)
	mob:setGrowingAge(-24600)
end

function F3815_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskPanic(1, 1.4) --受伤逃跑
	actor:addAiTaskTempt(3, 1.0, 229, false)
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近的玩家
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
end

function F3815_Interact(mob, player)
	--[[
	local itemid = player:getCurToolID()
	if  itemid == ITEM_BUCKET then
		player:shortcutItemUsed();
		player:playCurToolSound();
		local num = player:getBackPack():addItem(ITEM_BUCKET_MILK, 1)
		if num ~= 1 then
			player:dropItem(ITEM_BUCKET_MILK, 1)
		end
		return true
	end
	--]]
	
	local itemid = player:getCurToolID()
	if itemid == 12509 and not mob:isAdult() then		-- 瓶装牛奶
		player:playCurToolSound()
		player:shortcutItemUsed()
		if math.random(1,4) == 4 then
			mob:setGrowingAge(-1)
		end
		return true
	end
		
	return false
end

--变异飞鸡驯服
function F3422_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 2)
	actor:setOxygenNeed(false) -- 是否需要氧气
	
	actor:addAiTaskTempt(3, 1.0, 263, false)--被星光孢子种子吸引
	
end

--野猫
function F3425_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:setCanRideByPlayer(false);
	actor:addAiTaskSwimming(1) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAITargetFollowingPlayer(3, 10, false, 1); --第二个参数是每tick首次查找玩家的概率, 第三个是是否可视当遮挡的时候就不跟踪了，第四个是跟随的速度
--	actor:addAiTaskPlayerPanic(5, 12, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
	actor:addAiTaskSit(2) --坐下
	actor:addAiTaskTargetOnwnerHurtee(3) --主人被打帮忙
	actor:addAiTaskTargetOnwnerHurter(3) --主人攻击帮忙
	actor:addAiTaskTargetHurtee(3, true) --自己被打反击
	actor:addAiLeapAtTarget(4, 40.0, 200, 400) --跳跃攻击
	actor:addAiTaskAtk(4, 0, true, 1.0) --近战攻击
	actor:addAiMate(2, 1.0) --繁殖
	actor:addAiTaskFollowOwner(6, 2.0, 1000,200) --跟随主人
	actor:addAiTaskBeg(7, 12520, 800) --喜欢食物
	actor:addAiTaskWatchClosest(9, 600) --看附近的玩家
	actor:addAiTaskWander(10, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(10, 60) --左右看看
	actor:addAiTaskTempt(4, 1.25, 12520, false)--被鱼吸引
	actor:addAiTaskTempt(4, 1.25, 12524, false)--被鱼吸引
	actor:addAiTaskTargetSpecificEntity(2, 3407, 10) --攻击狼（混乱弓手）
end

--tame_item: 用于驯服的物品
--tamed_mob: 驯服后的mob id
--tame_prob: 1/tame_prob的概率会驯服
function TameAnimal_Interact(mob, player, tame_item, tamed_mob, tame_prob)
	local itemid = player:getCurToolID()
	if itemid ~= tame_item then return false end

	local itemused = (mob:onFeed(itemid)==1)
	if not mob:getAngry() then
		if math.random(1,tame_prob) == 1  then
			mob:mobTamed(player:getUin(), tamed_mob)
			if tamed_mob == 3425 or tamed_mob == 3426 or tamed_mob == 3410 or tamed_mob == 3415 then
				TamedAnimal_RequestReview = 3;
			end
		else	
			mob:playTameEffect(false)
		end
		itemused = true
	end

	if itemused then player:shortcutItemUsed() end
	return true
end

function F3425_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if itemid >= 11501 and itemid <= 11514 then
			color = itemid - 11500
			if mob:getCollarColor() ~= color  then
				player:shortcutItemUsed()
				mob:setCollarColor(color)
				return true
			end
		end
		
		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			mob:setAISitting(not mob:getSitting())
			return true
		end
	end
	
	return TameAnimal_Interact(mob, player, 12520, 3426, 3);
end	

--猫
function F3426_SetAi(actor)
	--寻路是否要避水
	actor:setAvoidWater(true)
	--参数 优先级，设置了这个ai表示会游泳
	actor:addAITaskToppleOver(0)
	actor:addAITaskSitbyItem(0, 2)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiLeapAtTarget(3, 40.0, 200, 400)
	--参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskAtk(4, 0, true, 2.0)
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiMate(6, 1.0)
	actor:addAiTaskWander(7, 1.0)
	--参数 优先级，喜欢的食物，距离
	actor:addAiTaskBeg(8, 12520, 800)
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskTargetOnwnerHurtee(1)
	actor:addAiTaskTargetOnwnerHurter(2)
	actor:addAiTaskTargetHurtee(3, true)
	actor:setAvoidSun(true)
end

function F3426_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if itemid ~= 0 then
			if mob:isBreedItem(itemid)>0 and mob:getAttrib():getHP() < mob:getAttrib():getMaxHP()  then
				mob:getAttrib():addHP(DefMgr:getFoodDef(itemid).HealAmount)
				player:shortcutItemUsed()
				return  true
			elseif 	itemid > 11500 and itemid <= 11514  then
				color = itemid - 11500
				if mob:getCollarColor() ~= color  then
					player:shortcutItemUsed()
					mob:setCollarColor(color)
					return true
				end
			end
		end
		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			if (player:getFlagBit(16) == false and not mob:getAIToppleOver()) or mob:getAIToppleOver() then
				mob:setAIToppleOver(not mob:getAIToppleOver())
			end
			return true
		end	
	end
	
	return false
end	

--小猫
function F3816_Init(mob)
	mob:setGrowingAge(-24600)
end

function F3815_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskPanic(1, 1.4) --受伤逃跑
	actor:addAiTaskTempt(3, 1.0, 229, false)
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近的玩家
end

function F3815_Interact(mob, player)
	--[[
	local itemid = player:getCurToolID()
	if  itemid == ITEM_BUCKET then
		player:shortcutItemUsed();
		player:playCurToolSound();
		local num = player:getBackPack():addItem(ITEM_BUCKET_MILK, 1)
		if num ~= 1 then
			player:dropItem(ITEM_BUCKET_MILK, 1)
		end
		return true
	end
	--]]
	
	local itemid = player:getCurToolID()
	if itemid == 12509 and not mob:isAdult() then		-- 瓶装牛奶
		player:playCurToolSound()
		player:shortcutItemUsed()
		if math.random(1,4) == 4 then
			mob:setGrowingAge(-1)
		end
		return true
	end
		
	return false
end

--蝙蝠
function F3427_SetAi(actor)
    actor:addAICeilingAtk(0, 200)   --第二个参数是蜘蛛爬到人头上停留的时间
	actor:addAIGoCeiling(1, 1) --第二个是每tick概率判断一下在地上走的蜘蛛是否需要爬上天花板。
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskWizardFly(5, 50, 16, 4, 2000);--第二个是多少个tick寻路一次，第三个是高度最高限制，第四个是高度最低限制，第五个范围限制
end

--地心人
function F3501_Init(mob)
end

function F3501_SetAi(actor)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskAtk(1, 0, false, 1.0)
	actor:addAiTaskWander(2, 1.0)
	actor:addAiTaskLookIdle(3)
	actor:addAIHoldMonster(0, 3102, 800);
	actor:addAIHoldMonster(0, 3109, 800);
	actor:addAIHoldMonster(0, 100, 8100);
	actor:addAIHoldMonster(0, 101, 8100);
	actor:addAIHoldMonster(0, 104, 800);
	actor:setImmuneToFire(2)
	actor:addAiTaskRide(0,3107, 3000) --第二个参数要骑上的怪物id，第三个参数是距离单位厘米
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
	--免疫火焰伤害
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end


--恶霸屠夫（野生）
function F3120_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskAtk(1, 0, true, 1.2) --近战攻击
	actor:addAiTaskTargetHurtee(1, true) --被攻击后反击
	actor:addAiTaskWander(4, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近玩家
	actor:addAiTaskTempt(3, 1.0, 11204, false)
end

function F3120_Interact(mob, player)
	--交易获得商品
	local ids = {12522,12518,12526,12516,12527};

	local itemid = player:getCurToolID()
	if itemid == 11204 then
		local result = ids[math.random(5)];
		mob:dropItem(result, 3);
		player:shortcutItemUsed();
		mob:playSound("ent.3120.deal", 1.0, 1.0);
		mob:playInteractionEffect();
	end
	return TameAnimal_Interact(mob, player, 11204, 3122, 1);
	
end	


--恶霸屠夫（驯服）
function F3122_SetAi(actor)
	actor:addAiTaskTransfiguration(0, 3120, 6000); --变身回野生
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskAtk(1, 0, true, 1.2) --近战攻击
	actor:addAiTaskTargetHurtee(1, true) --被攻击后反击
	actor:addAiTaskTargetSpecificEntity(2, 3402, 5) --攻击生物（猪）
	actor:addAiTaskTargetSpecificEntity(2, 3401, 5) --攻击生物（牛）
	actor:addAiTaskTargetSpecificEntity(2, 3403, 5) --攻击生物（羊）
	actor:addAiTaskTargetSpecificEntity(2, 3400, 5) --攻击生物（鸡）
	actor:addAiTaskWander(4, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近玩家
	actor:addAiTaskTempt(3, 1.0, 11204, false)
end

function F3122_Interact(mob, player)
	--交易获得商品
	local ids = {12522,12518,12526,12516,12527};

	local itemid = player:getCurToolID()
	if itemid == 11204 then
		local result = ids[math.random(5)];
		mob:dropItem(result, 3);
		player:shortcutItemUsed();
		mob:playSound("ent.3120.deal", 1.0, 1.0);
		--mob:playInteractionEffect();
	end
	
	return false
end	



--稻草人
function F3121_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.5) --受伤逃跑
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end

--地底人
function F3130_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskBreakDoor(1)
	actor:addAiTaskAtk(2, 0, false, 1.0)
	--actor:addAiTaskMoveTowardsRestriction(4, 1.0)
	actor:addAiTaskWander(6, 1.0)
	actor:addAiTaskWatchClosest(7, 800)
	actor:addAiTaskLookIdle(7)
	actor:addAiTaskTargetHurtee(1, true)
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:setImmuneToFire(2)
	--免疫火焰伤害
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end

--硫磺箭手
function F3131_SetAi(actor)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskRestrictSun(2)
	actor:addAiTaskFleeSun(3, 1.0)
	--actor:addAiTaskArrowAttack(4, 1.0, 20, 60, 1500)
	actor:addAiTaskProjectileAttack(4, 1.0, 20, 60, 1500,15051,1,100001,1)
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskTargetHurtee(1, false)
	--参数  优先级，概率 0表示忽略，是否检查可见
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:setImmuneToFire(2)
	actor:setImmuneToFire(2)
	--免疫火焰伤害
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end

--混乱箭手
function F3132_SetAi(actor)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskRestrictSun(2)
	actor:addAiTaskFleeSun(3, 1.0)
	--actor:addAiTaskArrowAttack(4, 1.0, 20, 60, 1500)
	actor:addAiTaskProjectileAttack(4, 1.0, 20, 60, 1500,15068,1,201002,3)
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskTargetHurtee(1, false)
	--参数  优先级，概率 0表示忽略，是否检查可见
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:setImmuneToFire(2)
	--免疫火焰伤害
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end

--僵尸猪人
function F3060_SetAi(actor)
	actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskBreakDoor(1)
	--actor:addAiTaskMoveTowardsRestriction(4, 1.0)
	actor:addAiTaskWander(6, 1.0)
	actor:addAiTaskWatchClosest(7, 800)
	actor:addAiTaskLookIdle(7)
	actor:addAiTaskTargetHurtee(1, true)
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:setImmuneToFire(2)
	actor:addAiTaskTargetHurtee(1, true) --自己被打反击
	actor:addAiLeapAtTarget(4, 40.0, 200, 400) --跳跃攻击
	actor:addAiTaskWatchClosest(9, 600) --看附近的玩家
	actor:addAiTaskWander(10, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(10, 60) --左右看看
	actor:addAiTaskAtk(2, 0, false, 1.0)
	--免疫火焰伤害
end

--史萌萌
function F3062_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskBreakDoor(1)
	--actor:addAiTaskMoveTowardsRestriction(4, 1.0)
	actor:addAiTaskWander(6, 1.0)
	actor:addAiTaskWatchClosest(7, 800)
	actor:addAiTaskLookIdle(7)
	actor:addAiTaskTargetHurtee(1, true)
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:setImmuneToFire(2)
	actor:addAiTaskWatchClosest(9, 600) --看附近的玩家
	actor:addAiLeapAtTarget(4, 40.0, 200, 400) --跳跃攻击
	actor:addAiTaskWander(10, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(10, 60) --左右看看
	actor:addAiTaskAtk(2, 0, false, 1.0)
	actor:setImmuneToFire(2)
	--免疫火焰伤害
	actor:addAiTaskTargetSpecificEntity(2, 3070, 10) --攻击生物（铁傀儡）
end

--蘑菇牛
function F3063_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 2.0)
	actor:addAiMate(2, 1.2)
	actor:addAiTaskMilking(3)
	actor:addAiLoggerHeads(4, 0.8, 12578)
	actor:addAiTaskTempt(5, 1.25, 229, false)
	actor:addAiTaskTempt(6, 1.25, 227, false)--被小红菇吸引
	actor:addAiTaskFollowParent(6, 1.25)
	actor:addAiTaskWander(7, 1.0)
	actor:addAiTaskWatchClosest(8, 600)
	actor:addAiTaskLookIdle(9)
--	actor:addAiTaskPlayerPanic(5, 5, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
end

function F3063_Interact(mob, player)
	local itemid = player:getCurToolID()
	--local ids = {11311};
	
	if itemid == ITEM_SMALL_GLASS_BOTTLE then
		if mob:getFlagBit(ACTORFLAG_AI_MILKING) then
			if mob:getMilkingTimes() > 0 then
				player:playCurToolSound()
				player:shortcutItemUsed()
				mob:setMilkingTimes(mob:getMilkingTimes()-1)
				local num = player:getBackPack():addItem(ITEM_BOTTLED_MILK, 1)
				if num ~= 1 then
					player:dropItem(ITEM_BOTTLED_MILK, 1)
				end
			else			
				mob:playBodyEffect(BODYFX_FORBIDDEN)
				mob:stopBodyEffect(BODYFX_MILKING)
			end
		else
			mob:playBodyEffect(BODYFX_AI_NEEDREEDS)
		end
		return true
	--[[elseif itemid == 227 then		-- 小红菇
		local result = ids[math.random(1)];
		if math.random(10)==1 then
			mob:dropItem(result, 1);
			mob:playSound("misc.fart", 1.0, 1.0);
		end	
		player:shortcutItemUsed();
		return true
		
		--mob:playInteractionEffect();
		--]]
		
	elseif itemid == 228 then		-- 甘蔗
		if not mob:getFlagBit(ACTORFLAG_AI_MILKING) then
			player:playCurToolSound()
			player:shortcutItemUsed()
		end
		return true
	end
	
	return false
end

--僵尸马
function F3065_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.4) --受伤逃跑
	actor:addAiMate(2, 0.5) --繁殖
	actor:addAiTaskTempt(4, 1.0, 229, false)
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近的玩家
end
function F3065_Interact(mob, player)
	return TameAnimal_Interact(mob, player, 263, 3422, 10);
end

--凋灵
function F3066_SetAi(actor)

	actor:setOxygenNeed(false) -- 是否需要氧气
	actor:setAvoidWater(true) --寻路是否要避水	
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近的玩家
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15070,1,0,1) --发射投射物（炸弹）
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskRandFly(3, 50, 16, 3000); --随机飞行
	actor:setImmuneToFire(2)
	--免疫火焰伤害
end

--鸟
function F3067_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.4) --受伤逃跑
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近的玩家
	actor:addAiTaskRandFly(3, 50, 16, 3000); --随机飞行
	actor:addAiTaskPanic(2, 3.25,0.0001);
end

function F3067_Init(mob)
	mob:setAvoidWater(false);
end

--雪傀儡
function F3068_SetAi(actor)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
    actor:addAiTaskTargetHurtee(1, true) --被攻击后反击
	actor:addAiTaskWander(4, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近玩家
    --actor:addAiTaskArrowAttack(4, 1.0, 80, 60, 1500, true)--最后一个参数是是否在追击玩家的过程中寻找障碍躲避
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15069,1,0,1)
	actor:addAiTaskTargetSpecificEntity(2, 3101, 10)
	actor:addAiTaskTargetSpecificEntity(2, 3102, 10)
	actor:addAiTaskTargetSpecificEntity(2, 3105, 10)
	actor:addAiTaskTargetSpecificEntity(2, 3106, 10)
	actor:addAiTaskTargetSpecificEntity(2, 3107, 10)
	actor:addAiTaskTargetSpecificEntity(2, 3108, 10)
end
function F3068_Interact(mob, player)
	return TameAnimal_Interact(mob, player, 122, 3068, 6);
end

--大白
function F3069_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskAtk(1, 0, true, 1.2) --近战攻击
	actor:addAiTaskTargetHurtee(1, true) --被攻击后反击
	actor:addAiTaskWander(4, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近玩家
end

--铁傀儡
function F3070_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskAtk(1, 0, true, 1.2) --近战攻击
	actor:addAiTaskTargetHurtee(1, true) --被攻击后反击
	actor:addAiTaskWander(4, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近玩家
	actor:addAiTaskTargetSpecificEntity(2, 3101, 10) --攻击生物（野人）
	actor:addAiTaskTargetSpecificEntity(2, 3102, 10) --攻击生物（野萌宝）
	actor:addAiTaskTargetSpecificEntity(2, 3105, 10) --攻击生物（野人投手）
	actor:addAiTaskTargetSpecificEntity(2, 3107, 10) --攻击生物（大眼蛛）
	actor:addAiTaskTargetSpecificEntity(2, 3108, 10) --攻击生物（洞穴蜘蛛）
	actor:addAiTaskTargetSpecificEntity(2, 3062, 10) --攻击生物（史萌萌）
	actor:addAiTaskTargetSpecificEntity(2, 3066, 10) --攻击生物（凋零）
end

--企鹅
function F3409_SetAi(actor)
	actor:setCanFly(true)
	--计数搜索范围,总数,聚集的速度,结束后的cd时间,聚集时离中心点距离,跳舞的时间
	actor:addAiTaskClosestDance(0, 30, 3, 2, 100*20, 2, 10*20)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(2, 1.1)--寻找路径方块
	actor:addAiTaskPanic(2, 1.4)
	actor:addAiMate(3, 1.0)
	--引诱，参数  优先级，速度因子，种子id，是否会被角色移动惊吓
	actor:addAiTaskTempt(4, 1.0, 11403, false)
	actor:addAiTaskFollowParent(5, 1.1)
	actor:addAiTaskLayEggs(6, 6000, "", 12053);
	actor:addAiTaskWander(7, 1.0)
	actor:addAiTaskWatchClosest(8, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	
end

function F3409_OnFall(mob, fall)
	return false
end

--小企鹅
function F3819_SetAi(actor)
	actor:setCanFly(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 1.4)
	actor:addAiMate(2, 1.0)
	actor:addAiTaskTempt(3, 1.0, 11403, false)
	actor:addAiTaskFollowParent(4, 1.1)
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 600)
	actor:addAiTaskLookIdle(7)
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end

function F3819_OnFall(mob, fall)
	return false
end

--野生团子
function F3414_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskTargetHurtee(1, true) --被攻击后反击
	--actor:addAiTaskArrowAttack(4, 1.0, 20, 60, 1500)
	actor:addAiTaskProjectileAttack(4,1.0,90,70,1500,15053,0.8,42003,1)
	actor:addAiTaskWander(4, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskTempt(3, 1.0, 12576, false) --食物吸引
	actor:addAiTaskWatchClosest(6, 600) --看附近玩家
	actor:addAiMate(2, 0.5)
	actor:addAiTaskBeg(7, 12500, 600) --喜欢食物
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end
function F3414_Interact(mob, player)
	return TameAnimal_Interact(mob, player, 12576, 3415, 6);
end

--团子
function F3415_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.4) --受伤逃跑
	actor:addAiMate(2, 0.5) --繁殖
	actor:addAiTaskTempt(3, 1.0, 12500, false)
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近的玩家
	actor:addAiTaskBeg(7, 12500, 600) --喜欢食物
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end

--北极熊
function F3405_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.4) --受伤逃跑
	actor:addAiTaskAtk(1, 0, true, 1.2) --近战攻击
	actor:addAiMate(2, 0.5) --繁殖
	actor:addAiTaskTempt(3, 1.0, 12546, false)
	actor:addAiTaskTempt(4, 1.0, 12524, false)
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近的玩家
	actor:addAiTaskBeg(7, 12524, 600) --喜欢食物
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end


--迅猛龙
function F3406_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskAtk(1, 0, true, 1.5) --近战攻击
	actor:addAiTaskPanic(1, 1.4) --受伤逃跑
	actor:addAiMate(2, 1.0) --繁殖
	actor:addAiTaskTempt(3, 1.0, 12558, false)--驯服
	actor:addAiTaskTempt(4, 1.0, 12543, false)
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近的玩家
	actor:addAiTaskBeg(7, 12543, 600) --喜欢食物
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end


--鸵鸟
function F3410_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.4) --受伤逃跑
	actor:addAiMate(2, 1.0)
	actor:addAiTaskTempt(3, 1.0, 11321, false)
	actor:addAiTaskTempt(4, 1.0, 12508, false)
	actor:addAiTaskWatchClosest(5, 600) --看附近的玩家
	actor:addAiTaskLookIdle(6, 60) --左右看看
	actor:addAiTaskBeg(7, 12508, 600) --喜欢食物
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end

--野生北极熊
function F3412_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskAtk(1, 0, true, 1.2) --近战攻击
	actor:addAiTaskTargetHurtee(1, true) --被攻击后反击
	actor:addAiMate(2, 0.5) --繁殖
	actor:addAiTaskTargetNonTamed(3, 3409, 200) --攻击生物（企鹅）
	actor:addAiTaskWander(4, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近玩家
	actor:addAiTaskBeg(7, 12524, 600) --喜欢食物
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end
function F3412_Interact(mob, player)
	return TameAnimal_Interact(mob, player, 12524, 3405, 20);
end


--野生迅猛龙
function F3413_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.4, 0.4) --受伤逃跑
	actor:addAiTaskTargetHurtee(2, true) --受到伤害反击
	actor:addAiLeapAtTarget(3, 50.0, 200, 500) --跳跃攻击
	actor:addAiTaskTargetNearest(3, 0, true, 0.0, 0.8) --主动攻击玩家
	actor:addAiTaskAtk(3, 0, true, 1.2) --近战攻击
	actor:addAiTaskTargetNonTamed(4, 3400, 200) --杀动物
	actor:addAiTaskTargetNonTamed(4, 3401, 200) --杀动物
	actor:addAiTaskTargetNonTamed(4, 3402, 200) --杀动物
	actor:addAiTaskTargetNonTamed(4, 3403, 200) --杀动物
	actor:addAiTaskWander(5, 1.0, 40) --闲逛
	actor:addAiTaskLookIdle(6, 60) --左右看看
	actor:addAiTaskWatchClosest(7, 1800) --看附近玩家
	actor:addAiTaskBeg(8, 12543, 600) --喜欢食物
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end

function F3413_Interact(mob, player)
	return TameAnimal_Interact(mob, player, 12543, 3406, 20);
end


--野生鸵鸟
function F3411_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.4) --受伤逃跑
	actor:addAiTaskWander(2, 1.4, 20) --闲逛
	actor:addAiTaskLookIdle(3, 60) --左右看看
	actor:addAiTaskWatchClosest(4, 600) --看附近玩家
	actor:addAiTaskBeg(7, 12508, 600) --喜欢食物
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
end

function F3411_Interact(mob, player)
	return TameAnimal_Interact(mob, player, 12508, 3410, 15);
end



--小北极熊
function F3820_Init(mob)
	mob:setGrowingAge(-24600)
end

function F3820_SetAi(actor)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskPanic(2, 1.4)
	actor:addAiTaskTempt(3, 1.2, 12524, false)
	actor:addAiTaskFollowParent(4, 1.2)
	actor:addAiTaskWander(5, 1.0, 60)
	actor:addAiTaskWatchClosest(5, 600)
	actor:addAiTaskLookIdle(5, 60)
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	
end

function F3820_Interact(mob, player)
	local itemid = player:getCurToolID()	
	if itemid == 12509 and not mob:isAdult() then		-- 瓶装牛奶
		player:playCurToolSound()
		player:shortcutItemUsed()
		if math.random(1,5) == 4 then
			mob:setGrowingAge(-1)
		end
		return true
	end
	
	return false
end	

--小迅猛龙
function F3818_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskPanic(1, 1.4)
	actor:addAiTaskTempt(2, 1.2, 12543, false)
	actor:addAiTaskFollowParent(3, 1.2)
	actor:addAiTaskWander(4, 1.0, 60)
	actor:addAiTaskWatchClosest(4, 600)
	actor:addAiTaskLookIdle(4, 60)
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
end

--小鸵鸟
function F3817_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(1)
	actor:addAiTaskPanic(2, 1.4)
	actor:addAiTaskTempt(3, 1.2, 12508, false)
	actor:addAiTaskFollowParent(4, 1.2)
	actor:addAiTaskWander(5, 1.0, 60)
	actor:addAiTaskWatchClosest(5, 600)
	actor:addAiTaskLookIdle(5, 60)
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
end

--化石龙初阶
function F3430_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskPanic(1, 1.2) --受伤逃跑
	actor:addAiTaskTempt(2, 1.2, 11302, false)
	actor:addAiTaskWatchClosest(3, 600) --看附近的玩家
	actor:addAiTaskLookIdle(4, 60) --左右看看
end

--化石龙Ⅰ
function F3431_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskTargetHurtee(1, true) --受到伤害反击
	actor:addAiLeapAtTarget(2, 50.0, 200, 500) --跳跃攻击
	actor:addAiTaskAtk(3, 0, true, 1.2) --近战攻击
	actor:addAiTaskTempt(4, 1.2, 11302, false)
	actor:addAiTaskWatchClosest(5, 600) --看附近的玩家
	actor:addAiTaskLookIdle(6, 60) --左右看看
end

--化石龙Ⅱ
function F3432_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskTargetHurtee(1, true) --受到伤害反击
	actor:addAiLeapAtTarget(2, 50.0, 200, 500) --跳跃攻击
	actor:addAiTaskAtk(3, 0, true, 1.2) --近战攻击
	actor:addAiTaskTempt(4, 1.2, 11302, false)
	actor:addAiTaskWatchClosest(5, 600) --看附近的玩家
	actor:addAiTaskLookIdle(6, 60) --左右看看
end

--普通麒麟
function F3436_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskPanic(1, 1.2) --受伤逃跑
	actor:addAiTaskWatchClosest(3, 600) --看附近的玩家
	actor:addAiTaskLookIdle(4, 60) --左右看看
end

--麒麟
function F3437_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskPanic(1, 1.2) --受伤逃跑
	actor:addAiTaskWatchClosest(3, 600) --看附近的玩家
	actor:addAiTaskLookIdle(4, 60) --左右看看
end

--祥瑞麒麟
function F3438_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskPanic(1, 1.2) --受伤逃跑
	actor:addAiTaskWatchClosest(3, 600) --看附近的玩家
	actor:addAiTaskLookIdle(4, 60) --左右看看
end


--飞鼠初阶
function F3433_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskPanic(1, 1.2) --受伤逃跑
	actor:addAiTaskTempt(2, 1.2, 12503, false)
	actor:addAiTaskWatchClosest(3, 600) --看附近的玩家
	actor:addAiTaskLookIdle(4, 60) --左右看看
end

--飞鼠1
function F3434_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskPanic(1, 1.2) --受伤逃跑
	actor:addAiTaskTempt(2, 1.2, 12503, false)
	actor:addAiTaskWatchClosest(3, 600) --看附近的玩家
	actor:addAiTaskLookIdle(4, 60) --左右看看
end

--飞鼠2
function F3435_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskPanic(1, 1.2) --受伤逃跑
	actor:addAiTaskTempt(2, 1.2, 12503, false)
	actor:addAiTaskWatchClosest(3, 600) --看附近的玩家
	actor:addAiTaskLookIdle(4, 60) --左右看看
end


--灯笼鱼
function F3600_SetAi(actor)
	actor:addAiTaskRandSwim(4, 50);
	actor:addAiTaskFishAttack(3, true, 1.5);
	actor:addAiMate(2, 1.0) --繁殖
	--第二个参数为1表示有喜欢吃的才beg
	actor:addAiTaskFishBeg(1, 1, 800, false);
	actor:addAiTaskTargetHurtee(1, true)
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskTargetNonTamed(3, 3604, 200) --攻击生物
end

function F3600_Init(mob)
	mob:setAvoidWater(false);
end

function F3600_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		--if math.random(0,10) < 8  then
			player:shortcutItemUsed();
		 	player:playCurToolSound();
			mob:dropItem(13600, 1);
			mob:ClearMob();
			return true;
		--end
	end
	
	return false;
end	

--巨型咕噜水母
function F3601_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
	actor:addAiTaskFishBeg(1, -1, 800, false);
	actor:addAiTaskTargetHurtee(1, true);
end

--深海鱼
function F3602_SetAi(actor)
	actor:addAiTaskRandSwim(2, 100);
	actor:addAiTaskFishAttack(1, true, 1.5);
	actor:addAiTaskTargetHurtee(1, true)
end

function F3602_Init(mob)
	mob:setAvoidWater(false);
end

function F3602_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13602, 1);
		mob:ClearMob();
		return true;
	end
	
 	--TameAnimal_Interact(mob, player, 12524, 3405, 20);
	return false;
end	

--乌贼
function F3603_SetAi(actor)
	actor:addAiTaskRandSwim(2, 100);
	actor:addAiTaskFishAttack(1, true, 1.5);
	actor:addAiTaskTargetHurtee(1, true)
end

--白色小鱼
function F3604_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
	actor:addAiTaskFishBeg(1, -1, 800, false);
	actor:addAiTaskTargetHurtee(1, true);
end

function F3604_Init(mob)
	mob:setAvoidWater(false);
end

function F3604_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13604, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end	

--橙色小鱼
function F3605_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3605_Init(mob)
	mob:setAvoidWater(false);
end

function F3605_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13605, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end	

--洋红小鱼
function F3606_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3606_Init(mob)
	mob:setAvoidWater(false);
end

function F3606_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13606, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end	

--淡蓝小鱼
function F3607_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3607_Init(mob)
	mob:setAvoidWater(false);
end

function F3607_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13607, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end	

--黄色小鱼
function F3608_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3608_Init(mob)
	mob:setAvoidWater(false);
end

function F3608_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13608, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end	

--黄绿色小鱼
function F3609_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3609_Init(mob)
	mob:setAvoidWater(false);
end

function F3609_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13609, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end	

--粉色小鱼
function F3610_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3610_Init(mob)
	mob:setAvoidWater(false);
end

function F3610_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13610, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end	

--灰色小鱼
function F3611_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3611_Init(mob)
	mob:setAvoidWater(false);
end

function F3611_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13611, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end	

--淡灰色小鱼
function F3612_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3612_Init(mob)
	mob:setAvoidWater(false);
end

function F3612_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13612, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end	

--青色小鱼
function F3613_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3613_Init(mob)
	mob:setAvoidWater(false);
end

function F3613_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13613, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end

--紫色小鱼
function F3614_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3614_Init(mob)
	mob:setAvoidWater(false);
end

function F3614_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13614, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end	

--蓝色小鱼
function F3615_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3615_Init(mob)
	mob:setAvoidWater(false);
end

function F3615_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13615, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end	

--棕色小鱼
function F3616_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3616_Init(mob)
	mob:setAvoidWater(false);
end

function F3616_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13616, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end		

--绿色小鱼
function F3617_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3617_Init(mob)
	mob:setAvoidWater(false);
end

function F3617_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13617, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end

--红色小鱼
function F3618_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3618_Init(mob)
	mob:setAvoidWater(false);
end

function F3618_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13618, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end

--黑色小鱼
function F3619_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
	actor:addAiTaskFearPlayer(2, 400, 2);
end

function F3619_Init(mob)
	mob:setAvoidWater(false);
end

function F3619_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11058 then
		player:shortcutItemUsed();
	    player:playCurToolSound();
		mob:dropItem(13619, 1);
		mob:ClearMob();
		return true;
	end
	
	return false;
end

--灯笼鱼苗
function F3850_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
end

function F3850_Init(mob)
	mob:setAvoidWater(false);
end

--小乌贼
function F3851_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
end

function F3851_Init(mob)
	mob:setAvoidWater(false);
end

--深海鱼苗
function F3852_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
end

function F3852_Init(mob)
	mob:setAvoidWater(false);
end

--巨型咕噜水母幼崽
function F3853_SetAi(actor)
	actor:addAiTaskRandSwim(2, 25);
end

function F3853_Init(mob)
	mob:setAvoidWater(false);
end

--小型海盗船
function F3225_SetAi(actor)
    actor:addAiTaskRandSwim(2, 25);        -- 随机游泳，间隔2秒，范围25
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
    actor:addAiTaskTargetHurtee(1, true) --被攻击后反击
	actor:addAiTaskWander(4, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近玩家
    --actor:addAiTaskArrowAttack(4, 1.0, 80, 60, 1500, true)--最后一个参数是是否在追击玩家的过程中寻找障碍躲避
    actor:addAiTaskWizardFly(5, 50, 16, 4, 2000);--第二个是多少个tick寻路一次，第三个是高度最高限制，第四个是高度最低限制，第五个范围限制
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15071,1,0,1) --发射投射物（炸弹）
end

--陆行鸟1
function F3439_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskPanic(1, 1.2) --受伤逃跑
	actor:addAiTaskWatchClosest(3, 600) --看附近的玩家
	actor:addAiTaskLookIdle(4, 60) --左右看看
end

--陆行鸟2
function F3440_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskPanic(1, 1.2) --受伤逃跑
	actor:addAiTaskWatchClosest(3, 600) --看附近的玩家
	actor:addAiTaskLookIdle(4, 60) --左右看看
end

--陆行鸟3
function F3441_SetAi(actor)
	actor:setAvoidWater(true) --寻路避水
	actor:addAiTaskSwimming(0) --游泳
	actor:addAiTaskPanic(1, 1.2) --受伤逃跑
	actor:addAiTaskWatchClosest(3, 600) --看附近的玩家
	actor:addAiTaskLookIdle(4, 60) --左右看看
end

--野生熊猫
function F3416_SetAi(actor)
	--寻路是否要避水
	actor:setAvoidWater(true)
	--参数 优先级，设置了这个ai表示会游泳
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiLeapAtTarget(3, 40.0, 200, 400)
	actor:addAITaskSpecialAct(4, 300, 200, ACTORFLAG_AI_EAT)  ----发生概率，动作执行时间，动作类型
	actor:addAiTaskBeg(7, 251, 800)	--参数 优先级，喜欢的食物，距离
	actor:addAiTaskTempt(5, 1.0, 251, false) --食物吸引
	actor:addAiTaskWander(8, 1.0)
	actor:addAiTaskWatchClosest(9, 600)	--看附近的玩家
	actor:addAiTaskLookIdle(9)--左右看看
	actor:addAITaskFearItem(0, 2, 12526, 600);
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
end

function F3416_Interact(mob, player)
	local itemid = player:getCurToolID()
	if itemid == 12526 then
		mob:addAITaskDissolvedByItem(0, 2, 30) 
		return true;
	else
		return TameAnimal_Interact(mob, player, 251, 3417, 30);  --驯服物品 驯服后变成的生物 概率
	end
end

--熊猫
function F3417_SetAi(actor)
	--寻路是否要避水
	actor:setAvoidWater(true)
	--参数 优先级，设置了这个ai表示会游泳
	actor:addAITaskToppleOver(0)
	actor:setAiInvulnerableProb(1);--新增ai 1/1概率闪避
	actor:addAITaskHungry(1, 2000);--参数 发生概率(越大就是越低)
	actor:addAITaskSpecialAct(2, 0, 200,ACTORFLAG_AI_EAT, 11312) --发生概率(0就是不会主动发生)，动作执行时间，动作类型，产出物品
	actor:addAiTaskSwimming(2)
	actor:addAiTaskFollowDirection(2, 1.1)--寻找路径方块
	actor:addAiLeapAtTarget(3, 40.0, 200, 400)
	--参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiTaskBeg(7, 251, 800)	--参数 优先级，喜欢的食物，距离
	actor:addAiTaskTempt(5, 1.0, 251, false) --食物吸引
	actor:addAiTaskWander(8, 1.0)
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:showSkin('part1', true);
	actor:addAITaskFearItem(0, 2, 12526, 600);
	actor:addAiTaskSleep(5, 4000, 100*20) --游戏里面5小时, 睡100秒
	actor:addAiTaskEatGrass(6)
	actor:addAiTaskEatLeaf(6,50, 200)  --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	actor:addAITaskEatFlower(6, 50, 200) --后面那两个参数是每tick的执行概率，分别对应幼儿和成年
	
	--actor:showSkin('body01', true);
end

function F3417_Interact(mob, player)
	local itemid = player:getCurToolID()
	if itemid == 12526 then
		mob:addAITaskDissolvedByItem(0, 2, 30) 
		return true;
	else
		if mob:getTamed() then
			if  mob:getTamedOwnerID() == player:getUin() and (251 == itemid) and (not mob:getAIToppleOver())  then
				player:shortcutItemUsed();
				mob:setFlagBit(ACTORFLAG_AI_EAT, true);
				return true
			elseif (not mob:getFlagBit(ACTORFLAG_SIT)) and (not mob:getFlagBit(ACTORFLAG_AI_EAT)) then 
				mob:setAIToppleOver(not mob:getAIToppleOver())
				return true
			end
		end
	end
	return true
end

--蜜蜂
function F3418_SetAi(actor)
	--actor:addAiTaskFearPlayer(2, 400, 2);
	--actor:addAiTaskFishBeg(1, -1, 800, false);
	actor:addAiTaskTargetHurtee(1, true)
	actor:addAiTaskFlyAttack(2, true, 1.5, 44, 1);--第四个是攻击附带buffID
	actor:addAiTaskRandFly(4, 25, 16, 2000);--第二个是多少个tick寻路一次，第三个是高度限制，第四个范围限制20米
	actor:addAiTaskFlyLoveBlock(3, 133, 500, 1.2, 400); --喜欢接近某种方块的ai 第二个参数是方块id ,第三个参数是发生概率(500就是25秒)，第四个是走路速度,第五个参数是每次ai执行的时间(tick)
	actor:addAiTaskFlyLoveBlock(3, 300, 500, 1.2, 400); 
	actor:addAiTaskFlyBeg(1, 300, 800, false); --喜欢的食物	
end

function F3418_Init(mob)
	mob:setAvoidWater(false);
end

--萤火虫
function F3419_SetAi(actor)
	--actor:addAiTaskFearPlayer(2, 400, 2);
	--actor:addAiTaskFishBeg(1, -1, 800, false);
	--actor:addAiTaskTargetHurtee(1, true) --自己被打反击
	--actor:addAiTaskFlyAttack(2, true, 1.5); --飞行攻击
	--actor:setSunHurt(true)
	actor:addAiTaskRandFly(3, 50, 16, 3000); --随机飞行
	actor:addAiTaskFlyBeg(1, 12511, 800, false); --喜欢的食物
	actor:addAiTaskPanic(2, 3.25,0.0001);
end

function F3419_Init(mob)
	mob:setAvoidWater(false);
end

function F3419_Interact(mob, player)
	local itemid = player:getCurToolID();
	if itemid == 11320 then
		--if math.random(0,10) < 8  then
			player:shortcutItemUsed();
		 	player:playCurToolSound();
			mob:dropItem(748, 1);
			mob:ClearMob();
			return true;
		--end
	end
	
	return false;
end	

--游商
function F3010_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
	actor:addAiTaskTempt(5, 1.0, 12529, false) --食物吸引
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
end

--沙漠商人
function F3011_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
	actor:addAiTaskTempt(5, 1.0, 12529, false) --食物吸引
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
end

--冰原商人
function F3012_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
	actor:addAiTaskTempt(5, 1.0, 12529, false) --食物吸引
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
end

--圣诞商人
function F3013_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
end

--元旦商人
function F3014_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
end

--财神商人
function F3015_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
end

--周年商人
function F3016_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
end

--六一商人
function F3017_SetAi(actor)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
end

--宇宙商人
function F3018_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
end

--铁匠
function F3019_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
	actor:addAiTaskTempt(5, 1.0, 11209, false) --食物吸引
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
end

--图书管理员
function F3020_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
	actor:addAiTaskTempt(5, 1.0, 11805, false) --食物吸引
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
end

--牧师
function F3021_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
end

--屠夫
function F3022_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
end

--村民
function F3023_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
end

--村民萝莉
function F3024_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
end

--村民小孩
function F3025_SetAi(actor)
	actor:setAvoidWater(true)
	actor:addAiTaskSwimming(0)
	actor:addAiTaskPanic(1, 3.0) --恐慌
	actor:addAiTaskWander(9, 1.0) --闲逛
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
end

--神秘巫师
function F3103_SetAi(actor)
--	actor:addAiTaskCombine(1, 1.0)
--	actor:addAiTaskSwimming(1)
--	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
--	actor:addAiTaskPanic(1, 3.25,0.0001)
--	actor:addAiTaskRandFly(8, 50, 8, 2000);--第二个是多少个tick寻路一次，第三个是高度限制，第四个范围限制20米
--	actor:addAiTaskFlyAttack(2, true, 1.5, 44, 1);--第四个是攻击附带buffID
	--actor:addAiTaskArrowAttack(4, 1.0, 80, 60, 1500, true)--最后一个参数是是否在追击玩家的过程中寻找障碍躲避
--	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15050,1,0,1)
--	actor:addAiTaskWander(5, 1.0)
--	actor:addAiTaskWatchClosest(6, 800)
--	actor:addAiTaskLookIdle(6)
--	actor:addAiTaskTargetHurtee(1, false)
	--参数  优先级，概率 0表示忽略，是否检查可见
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	--actor:addAiTaskTargetHurtee(1, true)
	--actor:addAiTaskWizardAttack(2, 1.5, 46, 1);--第3个是攻击附带buffID
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskWizardProjectileAttack(3, 1.4, 80, 60, 1500,15067,1,0,1) --发射投射物（重力结晶）
	actor:addAiTaskWizardAttack(2, 0.2, 0, 0, 20, 60, 160, 46, 1, 15);--第2个参数开始是:吸过去速度, 掉血数值, 攻击范围(设置为0则读取可视范围), 定住Tick, 持续Tick, 反禁锢Tick, buffid, bufflevel, 概率
	actor:addAiTaskWizardFly(4, 50, 16, 0, 1000);--第二个是多少个tick寻路一次，第三个是高度最高限制，第四个是高度最低限制，第五个范围限制
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
end


--神秘小星球人A
function F3110_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
    actor:addAiTaskPlayerPanic(5, 4, 500, 40, 40) --玩家逃跑，第2个参数开始是: 逃跑速度, 检测范围, 持续时间, 间隔时间
    --actor:addAiTaskItemPanic(1, 1.4, 5, 40, 40, 15058, 15061) --炸弹逃跑，第2个参数开始是: 逃跑速度, 炸弹检测范围, 持续时间, 间隔时间, 物品id1, 物品id2
	--actor:addAiTaskCombine(1, 1.4, 800, 200, 200, 22) --合体，第2个参数开始是: 合体跑步速度, 合体检测范围, 间隔Tick, 转圈Tick, 转圈角度参数
	actor:addAiTaskCombine(1, 1.4, 1600, 0, 100, 0.3) --合体，第2个参数开始是: 合体跑步速度, 合体检测范围, 间隔Tick, 转圈Tick, 低于百分之多少血量合体，转圈角度参数
	actor:addAiTaskSeparatePanic(1, 1.4, 300) --分身逃跑，第2个参数开始是: 逃跑速度, 持续时间
	actor:setAvoidWater(true) --寻路是否要避水	
	actor:addAiTaskSwimming(1)
	actor:addAiTaskTempt(3, 1.0, 12553, false)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15058,1,0,1) --发射投射物（炸弹）
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskBeg(8, 12553, 800) 	--参数 优先级，喜欢的食物（饼干），距离
	actor:addAiTaskTargetHurtee(1, true) --自己被打反击
	--参数  优先级，概率 0表示忽略，是否检查可见
	--actor:addAiTaskTargetNearest(2, 0, true, 0.0)  

	actor:addAiTaskClosestDance(6, 30, 3, 2, 100*20, 2, 10*20, 20) --交谈ai，计数搜索范围,总数,聚集的速度,结束后的cd时间,聚集时离中心点距离,持续的时间
	
	actor:addAiTaskMakeTrouble(3, 1045, 160, 1, 20, true)   -- 破坏氧气提炼装置
	actor:addAiTaskMakeTrouble(3, 800, 160, 1, 20, true)    -- 破坏工具箱
	--actor:addAiTaskMakeTrouble(3, 801, 160, 1, 20, true)    -- 破坏箱子
	actor:addAiTaskMakeTrouble(3, 802, 160, 1, 20, true)    -- 破坏熔炉
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
end

function F3110_Interact(mob, player)
	return TameAnimal_Interact(mob, player, 12553, 3124, 6);  --香溢饼干驯服
end

--驯服神秘小星球人A
function F3124_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:setAvoidWater(true) --寻路是否要避水
	actor:addAiTaskSwimming(1)	--参数 优先级，设置了这个ai表示会游泳
	actor:addAiTaskSit(2)
	actor:addAiTaskProjectileAttack(4, 1.0, 20, 60, 1500,15058,1,0,1)--发射投射物（炸弹） 参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiTaskWander(7, 1.0) --闲逛
	actor:addAiTaskBeg(8, 12553, 800) 	--参数 优先级，喜欢的食物（饼干），距离
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskTargetOnwnerHurtee(1) --主人被打帮忙
	actor:addAiTaskTargetOnwnerHurter(2) --主人攻击帮忙
	actor:addAiTaskTargetHurtee(3, true) --自己被打反击
end

function F3124_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			mob:setAISitting(not mob:getSitting())
			return true
		end
	end
	
	return false
end	


--神秘小星球人B
function F3111_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskCombine(1, 1.4, 1600, 0, 100, 0.3) --合体，第2个参数开始是: 合体跑步速度, 合体检测范围, 间隔Tick, 转圈Tick, 低于百分之多少血量合体，转圈角度参数
	actor:addAiTaskSeparatePanic(1, 1.4, 300) --分身逃跑，第2个参数开始是: 逃跑速度, 持续时间
	actor:setAvoidWater(true) --寻路是否要避水	
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15059,1,0,1) --发射投射物（炸弹）
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskBeg(8, 12557, 800) 	--参数 优先级，喜欢的食物（饼干），距离
	--actor:addAiTaskTargetHurtee(1, false)
	--参数  优先级，概率 0表示忽略，是否检查可见
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskClosestDance(0, 30, 3, 2, 100*20, 2, 10*20) --交谈ai，计数搜索范围,总数,聚集的速度,结束后的cd时间,聚集时离中心点距离,持续的时间
	
	actor:addAiTaskMakeTrouble(3, 1045, 160, 1, 20, true)   -- 破坏氧气提炼装置
	actor:addAiTaskMakeTrouble(3, 800, 160, 1, 20, true)    -- 破坏工具箱
	--actor:addAiTaskMakeTrouble(3, 801, 160, 1, 20, true)    -- 破坏箱子
	actor:addAiTaskMakeTrouble(3, 802, 160, 1, 20, true)    -- 破坏熔炉
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
end

function F3111_Interact(mob, player)
	return TameAnimal_Interact(mob, player, 12557, 3125, 6);  --香溢水果拼盘驯服
end

--驯服神秘小星球人B
function F3125_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:setAvoidWater(true) --寻路是否要避水
	actor:addAiTaskSwimming(1)	--参数 优先级，设置了这个ai表示会游泳
	actor:addAiTaskSit(2)
	actor:addAiTaskProjectileAttack(4, 1.0, 20, 60, 1500,15059,1,0,1)--发射投射物（炸弹） 参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiTaskWander(7, 1.0) --闲逛
	actor:addAiTaskBeg(8, 12557, 800) 	--参数 优先级，喜欢的食物（饼干），距离
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskTargetOnwnerHurtee(1) --主人被打帮忙
	actor:addAiTaskTargetOnwnerHurter(2) --主人攻击帮忙
	actor:addAiTaskTargetHurtee(3, true) --自己被打反击
end

function F3125_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			mob:setAISitting(not mob:getSitting())
			return true
		end
	end
	
	return false
end	

--神秘小星球人C
function F3112_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAITaskBumpAttack(1, 1000, 30, 50, 10, 1, 60, 110, 2); --第二个参数开始 距离,眩晕tick,预施法tick,触发概率,速度,击飞高度,击退距离
	actor:addAiTaskCombine(1, 1.4, 1600, 0, 100, 0.3) --合体，第2个参数开始是: 合体跑步速度, 合体检测范围, 间隔Tick, 转圈Tick, 低于百分之多少血量合体，转圈角度参数
	actor:addAiTaskSeparatePanic(1, 1.4, 300) --分身逃跑，第2个参数开始是: 逃跑速度, 持续时间
	actor:setAvoidWater(true) --寻路是否要避水	
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	--actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15060,1,0,1) --发射投射物（炸弹）
	actor:addAiTaskAtk(4, 0, true, 2.0) --近战攻击
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskBeg(8, 12552, 800) 	--参数 优先级，喜欢的食物（饼干），距离
	--actor:addAiTaskTargetHurtee(1, false)
	--参数  优先级，概率 0表示忽略，是否检查可见
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskClosestDance(0, 30, 3, 2, 100*20, 2, 10*20) --交谈ai，计数搜索范围,总数,聚集的速度,结束后的cd时间,聚集时离中心点距离,持续的时间
	
	actor:addAiTaskMakeTrouble(3, 1045, 160, 1, 20, true)   -- 破坏氧气提炼装置
	actor:addAiTaskMakeTrouble(3, 800, 160, 1, 20, true)    -- 破坏工具箱
	--actor:addAiTaskMakeTrouble(3, 801, 160, 1, 20, true)    -- 破坏箱子
	actor:addAiTaskMakeTrouble(3, 802, 160, 1, 20, true)    -- 破坏熔炉
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
end

function F3112_Interact(mob, player)
	return TameAnimal_Interact(mob, player, 12552, 3126, 6);  --香溢方南瓜派驯服
end

--驯服神秘小星球人C
function F3126_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:setAvoidWater(true) --寻路是否要避水
	actor:addAiTaskSwimming(1)	--参数 优先级，设置了这个ai表示会游泳
	actor:addAiTaskSit(2)
	--actor:addAiTaskProjectileAttack(4, 1.0, 20, 60, 1500,15060,1,0,1)--发射投射物（炸弹） 参数 优先级，被攻击对象的类型，是否追踪,速度因子
	actor:addAiTaskAtk(4, 0, true, 1.0) --近战攻击
	actor:addAiTaskFollowOwner(5, 2.0, 1000,200)
	actor:addAiTaskWander(7, 1.0) --闲逛
	actor:addAiTaskBeg(8, 12507, 800) 	--参数 优先级，喜欢的食物（饼干），距离
	actor:addAiTaskWatchClosest(9, 600)
	actor:addAiTaskLookIdle(9)
	actor:addAiTaskTargetOnwnerHurtee(1) --主人被打帮忙
	actor:addAiTaskTargetOnwnerHurter(2) --主人攻击帮忙
	actor:addAiTaskTargetHurtee(3, true) --自己被打反击
end

function F3126_Interact(mob, player)
	local itemid = player:getCurToolID()
	if mob:getTamed() then
		if  mob:getTamedOwnerID() == player:getUin() and (0 == mob:isBreedItem(itemid))  then
			mob:setAISitting(not mob:getSitting())
			return true
		end
	end
	
	return false
end	

--神秘星球人AA
function F3113_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskSeparate(1, 30) --分身AI，第2个参数开始是: 延迟生成分体怪物Tick	
	actor:setAvoidWater(true) --寻路是否要避水	
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15061,1,0,1) --发射投射物（巨型炸弹）
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskMakeTrouble(3, 1045, 160, 1, 20, true)   -- 破坏氧气提炼装置
	actor:addAiTaskMakeTrouble(3, 800, 160, 1, 20, true)    -- 破坏工具箱
	--actor:addAiTaskMakeTrouble(3, 801, 160, 1, 20, true)    -- 破坏箱子
	actor:addAiTaskMakeTrouble(3, 802, 160, 1, 20, true)    -- 破坏熔炉
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
end

--神秘星球人BB
function F3114_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskSeparate(1, 30) --分身AI，第2个参数开始是: 延迟生成分体怪物Tick	
	actor:setAvoidWater(true) --寻路是否要避水	
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15062,1,0,3) --发射投射物（巨型冰锥）
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskMakeTrouble(3, 1045, 160, 1, 20, true)   -- 破坏氧气提炼装置
	actor:addAiTaskMakeTrouble(3, 800, 160, 1, 20, true)    -- 破坏工具箱
	--actor:addAiTaskMakeTrouble(3, 801, 160, 1, 20, true)    -- 破坏箱子
	actor:addAiTaskMakeTrouble(3, 802, 160, 1, 20, true)    -- 破坏熔炉
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
end

--神秘星球人CC
function F3115_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskSeparate(1, 30) --分身AI，第2个参数开始是: 延迟生成分体怪物Tick	
	actor:setAvoidWater(true) --寻路是否要避水	
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15063,1,0,1) --发射投射物（巨型冰锥）
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskMakeTrouble(3, 1045, 160, 1, 20, true)   -- 破坏氧气提炼装置
	actor:addAiTaskMakeTrouble(3, 800, 160, 1, 20, true)    -- 破坏工具箱
	--actor:addAiTaskMakeTrouble(3, 801, 160, 1, 20, true)    -- 破坏箱子
	actor:addAiTaskMakeTrouble(3, 802, 160, 1, 20, true)    -- 破坏熔炉
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
end

--神秘星球人AB
function F3116_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskSeparate(1, 30) --分身AI，第2个参数开始是: 延迟生成分体怪物Tick	
	actor:setAvoidWater(true) --寻路是否要避水	
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15064,1,0,1) --发射投射物（冰炸弹）
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskMakeTrouble(3, 1045, 160, 1, 20, true)   -- 破坏氧气提炼装置
	actor:addAiTaskMakeTrouble(3, 800, 160, 1, 20, true)    -- 破坏工具箱
	--actor:addAiTaskMakeTrouble(3, 801, 160, 1, 20, true)    -- 破坏箱子
	actor:addAiTaskMakeTrouble(3, 802, 160, 1, 20, true)    -- 破坏熔炉
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
end

--神秘星球人AC
function F3117_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskSeparate(1, 30) --分身AI，第2个参数开始是: 延迟生成分体怪物Tick	
	actor:setAvoidWater(true) --寻路是否要避水	
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15065,1,0,1) --发射投射物（火炸弹）
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskMakeTrouble(3, 1045, 160, 1, 20, true)   -- 破坏氧气提炼装置
	actor:addAiTaskMakeTrouble(3, 800, 160, 1, 20, true)    -- 破坏工具箱
	--actor:addAiTaskMakeTrouble(3, 801, 160, 1, 20, true)    -- 破坏箱子
	actor:addAiTaskMakeTrouble(3, 802, 160, 1, 20, true)    -- 破坏熔炉
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
end

--神秘星球人BC
function F3118_SetAi(actor)
    actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskSeparate(1, 30) --分身AI，第2个参数开始是: 延迟生成分体怪物Tick	
	actor:setAvoidWater(true) --寻路是否要避水	
	actor:addAiTaskSwimming(1)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,15066,1,0,1) --发射投射物（冰火球）
	actor:addAiTaskWander(5, 1.0)
	actor:addAiTaskWatchClosest(6, 800)
	actor:addAiTaskLookIdle(6)
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)actor:addAiTaskMakeTrouble(3, 1045, 160, 1, 20, true)   -- 破坏氧气提炼装置
	actor:addAiTaskMakeTrouble(3, 800, 160, 1, 20, true)    -- 破坏工具箱
	--actor:addAiTaskMakeTrouble(3, 801, 160, 1, 20, true)    -- 破坏箱子
	actor:addAiTaskMakeTrouble(3, 802, 160, 1, 20, true)    -- 破坏熔炉
	actor:addAiTaskTargetSpecificEntity(2, 3121, 10) --攻击生物（稻草人）
end

--女巫
function F3160_SetAi(actor)
	actor:addAiTaskFollowDirection(1, 1.1)--寻找路径方块
    actor:addAiTaskTargetHurtee(1, true) --被攻击后反击
	actor:addAiTaskWander(4, 1.0, 60) --闲逛
	actor:addAiTaskLookIdle(5, 60) --左右看看
	actor:addAiTaskWatchClosest(6, 600) --看附近玩家
    --actor:addAiTaskArrowAttack(4, 1.0, 80, 60, 1500, true)--最后一个参数是是否在追击玩家的过程中寻找障碍躲避
    actor:addAiTaskWizardFly(5, 50, 16, 4, 2000);--第二个是多少个tick寻路一次，第三个是高度最高限制，第四个是高度最低限制，第五个范围限制
	actor:addAiTaskProjectileAttack(4, 1.0, 80, 60, 1500,12755,1,0,1)
end

--叮叮祖先(白)
function F3511_SetAi(actor)

	actor:setOxygenNeed(false) -- 是否需要氧气
    actor:addAiTaskWizardProjectileAttack(4, 1.0, 80, 60, 1500,15516,1,0,1) --发射投射物（巨型炸弹）
	actor:addAiTaskGhostBombAttack(3, 1.0, 80, 60, 1500,15518,1,0,4) --发射投射物（十字围杀炸弹）
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskWizardFly(5, 50, 16, 4, 2000);--第二个是多少个tick寻路一次，第三个是高度最高限制，第四个是高度最低限制，第五个范围限制
end

--咚咚祖先(蓝)
function F3512_SetAi(actor)

	actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskWizardProjectileAttack(4, 1.0, 80, 60, 1500,15515,1,0,1) --发射投射物（蓝色小怪物投掷物）
	actor:addAiTaskGhostIceAttack(3, 1.0, 80, 60, 1500,15517,1,0,16) --发射投射物（天降冰雹）
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskWizardFly(5, 50, 16, 4, 2000);--第二个是多少个tick寻路一次，第三个是高度最高限制，第四个是高度最低限制，第五个范围限制
end

--当当祖先(红)
function F3513_SetAi(actor)

	actor:setOxygenNeed(false) -- 是否需要氧气
	actor:addAiTaskFlyAttack(4, true, 1.5, 44, 1);--第四个是攻击附带buffID
	--actor:addAiTaskGhostBumpAttack(3, 2000, 30, 50, 10, 1, 1000, 110, 5); --第二个参数开始 距离,眩晕tick,预施法tick,触发概率,速度,击飞高度,击退距离
	--actor:addAiTaskWizardProjectileAttack(3, 1.0, 80, 60, 1500,15063,1,0,6) --发射投射物（红色小怪物技能）
	actor:addAiTaskGhostBombAttack(3, 1.0, 80, 60, 1500,15063,1,0,6) --发射投射物（红色小怪物技能）
	actor:addAiTaskTargetHurtee(1, false) --自己被打反击
	actor:addAiTaskTargetNearest(2, 0, true, 0.0)
	actor:addAiTaskWizardFly(5, 50, 16, 4, 3000);--第二个是多少个tick寻路一次，第三个是高度最高限制，第四个是高度最低限制，第五个范围限制
end

--一阶BOSS参数初始化
function F3510_Init(actor)

	actor:setSleep(100); --第一个参数是休闲状态下等待多久时间开始回血
	actor:setBeatGround(100, 100, 150, 8,8,24); --第一个参数是左手攻击时间, 第二个参数是右手攻击时间, 第三个参数是双手攻击时间, 第四个参数是左手震飞高度(Block单位), 第五个参数是右手震飞高度, 第六个参数是双手震飞高度
	actor:setNormalState(300); --第一个参数是正常状态持续时间
end

--二阶BOSS参数初始化
function F3514_Init(actor)

	actor:setHP(0.8); --BOSS血量低于百分比进入狂暴状态
	--actor:setDistance(1000, 500); --第一个参数是进入远程攻击的距离, 第二个参数是进入空中攻击的玩家离地高度
	--actor:setProjectile(1, 1, 1); --第一个参数是COMBO攻击第一次投掷物数量, 第二个参数是COMBO攻击第二次投掷物数量, 第三个参数是岩石海啸投掷物数量

	actor:setSleep(100); --第一个参数是休闲状态下等待多久时间开始回血
	actor:setAttackNormal(1500, 500, 45, 45); --第一个参数是进入远程攻击的距离, 第二个参数是进入空中攻击的玩家离地高度, 第三个参数是对地CD, 第四个参数是对空CD
	actor:setAttackCombo(20, 20, 30, 30, 30); --第一个参数是COMBO攻击第一次投掷物数量, 第二个参数是COMBO攻击第二次投掷物数量, 第三个参数是第一次投掷CD, 第四个参数是第二次投掷CD, 第五个参数是第三次激光攻击后间隔CD
	actor:setAttackLaser(50, 100); --第一个参数是激光蓄能时间, 第二个参数是激光释放时间
	actor:setAttackRockwave(200 ,300, 30); --第一个参数是岩石海啸投掷物数量, 第二个参数是准备时间, 第三个参数是释放CD
	actor:setAttackRevengeroar(20); --第一个参数是复仇吼叫时间
	actor:setStun(300); --第一个参数是虚弱晕眩时间
	actor:setTransformState(600); --第一个参数是状态切换时间
	actor:setTotem(24, 64); --第一个参数是图腾随机位置最小距离, 第二个参数是图腾随机位置最大距离
end

function F3074_SetAi(actor)
    -- ===== 基础移动/行为（保留）=====
    actor:addAiTaskFollowDirection(1, 1.1)
    actor:addAiTaskTargetHurtee(1, true)
    actor:addAiTaskWander(4, 1.0, 60)
    actor:addAiTaskLookIdle(5, 60)
    actor:addAiTaskWatchClosest(6, 600)

    -- pri prob item_id qty range speed distance hchk hexp
    actor:addAIPickupItem(2,20,200,1,2300,5,200,0,0)

    -- pri prob craft_id craft_time hchk hexp
    --actor:addAICraftItem(2,20,2,3,0,0)

    -- pri prob range block_id speed distance hchk hexp
    --actor:addAIDigBlock(2,20,2400,200,5,400,0,0)

    -- pri prob item_id qty range ctype speed hchk distance ? hexp
    actor:addAIStoreItem(2,20,200,1,800,0,1,0,200,0,0)   -- 存
    actor:addAITakeItem(2,20,11001,1,800,0,1,0,200,0,0)  -- 取
    
    -- priority, prob, what_time, how_long, sleep_blockid, range, speed
    --actor:addAINpcSleep(2, 20, 20, 8, 828, 800, 1)
    actor:addAINpcSleep(1, 20, 12, 8, 828, 1, 80000)


    actor:addBagsItem(11031,1)     -- 木锄头
    actor:addBagsItem(11400,64)    -- 种子
    -- pri prob range block_id item_id speed distance hchk hexp
    actor:addAIPlant(2,20,800,100,11031,1,200,0,0)  -- 翻地:草方块
    actor:addAIPlant(2,20,800,101,11031,1,200,0,0)  -- 翻地:泥土
    actor:addAIPlant(2,20,800,102,11400,1,200,0,0)  -- 播种:耕地

    --进食前提:property.food_reduce>0 + 背包有食物
    --actor:addBagsItem(12502,16)
    -- EatFood: pri prob how_long hungry_check onlyone_food food_id
    --actor:addAIEatFood(2,20,5,100,1,12502)   -- hungry_check 填100别填0
    -- Hunger:  pri prob hungry_check how_long onlyone_food food_id
    --actor:addAIHunger(3,20,30,5.0,1,12502)
    actor:addAIGather(10, 100, 700, 200, 1.5, 3, 1, 5, 100)

    ClientCurGame:sendChat("AI set done")
end
