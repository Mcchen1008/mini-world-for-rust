--声明
local ShopCustomSkinSaveCtrl = Class("ShopCustomSkinSaveCtrl",ClassList["UIBaseCtrl"])

--创建
function ShopCustomSkinSaveCtrl:Create(param)
	return ClassList["ShopCustomSkinSaveCtrl"].new(param)
end

--初始化
function ShopCustomSkinSaveCtrl:Init(param)
	--界面常量定义
	self.define.parts = 
	{
		{title = GetS(9205)},
		{title = GetS(9206)},
	}
	self.define.sliding = 
	{
		x = 0,
		y = 0,
		row = 1,
		col = 1,
		width = 190,
		height = 190,
		totalY = 30,
		topOffset = 40,
		leftOffset = 40,
		groupWidth = 800,
		rowCount = 4,
	}
	self.define.maxItemNum = 9
	self.define.wishListFullTips = 9272
	self.define.wishListExist = 9281
	self.define.wishListAdded = 9282
end

--启动
function ShopCustomSkinSaveCtrl:Start()
	--注册事件监听
	self:Register()
end

--刷新
function ShopCustomSkinSaveCtrl:Refresh()
	--设置迷你币和迷你豆
	self.view:SetCoinAndBean()  
	--皮肤部件列表分组
	self.model:SkinPartsGrouped()
	--设置皮肤部件列表
	local skinParts = self.model:GetSkinParts()
	self.view:SetSkinParts(skinParts)
end

--重置
function ShopCustomSkinSaveCtrl:Reset()
	
end 

--注册事件监听
function ShopCustomSkinSaveCtrl:Register()
	self:RegisterEvent("GIE_MINICOIN_CHANGE")
	self:RegisterEvent("GIE_MINIBEAN_CHANGE")
end 

--处理事件监听
function ShopCustomSkinSaveCtrl:HandleEvent()
	if arg1 == "GIE_MINICOIN_CHANGE" then
		self.view:SetCoinAndBean()
	elseif arg1 == "GIE_MINIBEAN_CHANGE" then
		self.view:SetCoinAndBean()
	end
end

--点击关闭按钮
function ShopCustomSkinSaveCtrl:CloseBtnClicked()
	GetInst("UIManager"):Close(self.define.uiName)
end

--点击迷你币
function ShopCustomSkinSaveCtrl:MiniCoinBtnClicked()
	GetInst("UIManager"):GetCtrl("Shop"):MiniCoinBtnClicked(self)
end

--点击迷你豆
function ShopCustomSkinSaveCtrl:MiniBeanBtnClicked()
	GetInst("UIManager"):GetCtrl("Shop"):MiniBeanBtnClicked(self)
end

--点击加入愿望单按钮
function ShopCustomSkinSaveCtrl:AddWishListBtnClicked()
	local skinParts = self.model:GetSkinParts()
	local unOwnedSkinParts = skinParts[1]

	local flag = false
	if #unOwnedSkinParts > 0 then
		local addNum = 0
		for i = 1, #unOwnedSkinParts do
			local partId = unOwnedSkinParts[i].ModelID
			if not GetInst("ShopDataManager"):GetIsPartInWishList(partId) then
				addNum = addNum + 1
			end
		end
		local maxNum = GetInst("ShopDataManager"):GetWishListMaxNum()
		local curNum = GetInst("ShopDataManager"):GetWishListCurNum()

		if addNum > maxNum - curNum then
			ShowGameTips(GetS(self.define.wishListFullTips))
		else
			for i = 1, #unOwnedSkinParts do
				local partId = unOwnedSkinParts[i].ModelID
				if not GetInst("ShopDataManager"):GetIsPartInWishList(partId) then
					GetInst("ShopDataManager"):AddPartToWishList(partId)
					flag = true
				end
			end

			if not flag then
				ShowGameTips(GetS(self.define.wishListExist))
			else			
				self:CloseBtnClicked()
				ShowGameTips(GetS(self.define.wishListAdded))
			end
		end

		statisticsInGameToStr(42042, -1, get_userset_lang()) --add upload
	end
end

--点击一键购买按钮
function ShopCustomSkinSaveCtrl:OneKeyBuyBtnClicked()
	local skinParts = self.model:GetSkinParts()
	local unOwnedSkinParts = skinParts[1]
	local unOwnedSkinPartIds = {}
	for i = 1,#unOwnedSkinParts do 
		table.insert(unOwnedSkinPartIds,unOwnedSkinParts[i].ModelID)
	end 
	--通用购买皮肤的方法
	GetInst("UIManager"):GetCtrl("Shop"):BuySkin(2,unOwnedSkinPartIds)
end

--购买皮肤刷新界面
function ShopCustomSkinSaveCtrl:RefreshForBuySkin()
	local skinParts = self.model:GetSkinParts()
	local curPartIndex = self.model:GetCurPartIndex()
	if curPartIndex then
		--清除单个部件
		self.model:DeleteSkinPart(curPartIndex)
		self.model:SetCurPartIndex(nil)
	else
		--清除未拥有的皮肤部件列表
		self.model:ClearUnOwnedSkinParts()
	end 
	if #skinParts[1] == 0 then 
		self:CloseBtnClicked()
		if GetInst("UIManager"):GetCtrl("ShopCustomSkinEdit","uiCtrlOpenList") then 
			GetInst("UIManager"):GetCtrl("ShopCustomSkinEdit"):SaveBtnClicked()
		else
			GetInst("UIManager"):GetCtrl("ShopCustomSkinLib"):SaveBtnClicked()
		end 
	else
		--重新布局部件列表
		self.view:SetSkinParts(skinParts)
	end 
end

--根据部件索引删除部件
function ShopCustomSkinSaveCtrl:DeleteSkinPart(partIndex,callback)
	local skinParts = self.model:GetSkinParts()
	local unOwnedSkinParts = skinParts[1]
	local unOwnedSkinPart = unOwnedSkinParts[partIndex]
	--删除部件数据
	self.model:DeleteSkinPart(partIndex)
	--回调去除部件
	if callback then 
		if #unOwnedSkinParts == 0 then 
			--如果已去除所有未购买部件，关闭本界面
			self:CloseBtnClicked()
		end 
		callback(unOwnedSkinPart,#unOwnedSkinParts)
	end 
	--重置皮肤部件列表
	self.view:SetSkinParts(skinParts)
end

--根据部件索引购买部件
function ShopCustomSkinSaveCtrl:BuySkinPart(partIndex)
	--设置当前部件索引
	self.model:SetCurPartIndex(partIndex)

	local skinParts = self.model:GetSkinParts()
	local unOwnedSkinParts = skinParts[1]
	local unOwnedSkinPartIds = {unOwnedSkinParts[partIndex].ModelID}
	--通用购买皮肤的方法
	GetInst("UIManager"):GetCtrl("Shop"):BuySkin(2,unOwnedSkinPartIds)
end

--获取部件定义
function ShopCustomSkinSaveCtrl:GetPartDefByIndex(uiIndex)
	local skinParts = self.model:GetSkinParts()

	local unOwnedSkinParts = skinParts[1]
	return unOwnedSkinParts[uiIndex];
end