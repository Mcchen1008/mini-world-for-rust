--声明
local ShopItemCtrl = Class("ShopItemCtrl",ClassList["UIBaseCtrl"])

--创建
function ShopItemCtrl:Create(param)
	return ClassList["ShopItemCtrl"].new(param)
end

--初始化
function ShopItemCtrl:Init(param)
	--格子数量
	self.define.propBoxMaxNum = 50;

end

--启动
function ShopItemCtrl:Start()

end

--刷新
function ShopItemCtrl:Refresh()
	--刷新文字、按钮显示状态
	self.view:UpdateShopItemUIShowInfo();
	--更新刷新下格子数据
	self.view:UpdateShopItemPropBox(self.model:PropList());

end
--商品格子点击
function ShopItemCtrl:ShopItemBoxTemplateClicked()
	local index = this:GetClientUserData(0);
	if index == 0 then return end;
	local propDef = self.model:PropDef(index);
	if not propDef then return; end
	--显示购买弹窗
	self.view:ShowBuyItemFrame(true);
	--更新购买弹窗显示数据
	self.view:UpdateBuyItemFrame(propDef);
	--设置当前购买物品索引
	self.model:SetBuyItemIndex(index);
end
--关闭按钮
function ShopItemCtrl:ShopItemBuyItemFrameCloseBtnClicked()
	self.view:ShowBuyItemFrame(false);
	self.model:SetBuyItemIndex(0);
end
--立即购买按钮
function ShopItemCtrl:BuyItemFrameBuyBtnClicked()
	--{{{
	print('onclick Buy Prop')
	local BuyItemIndex = self.model:GetBuyItemIndex();
	local t_PropList = self.model:PropList();
	local curCtrlName	 = GetInst("UIManager"):GetCurCtrl().className;
	if BuyItemIndex <= #(t_PropList) then
		local propDef = t_PropList[BuyItemIndex];
		local needNum = propDef.Cost;

		if propDef.CurrencyType == "JEWEL" then
			local hasNum = AccountManager:getAccountData():getMiniCoin();
			if hasNum >= needNum then
				if AccountManager.itemlist_can_add and not AccountManager:itemlist_can_add({DefMgr:getItemDef(propDef.ID).ID}) then
					self:StashIsFullTips();
					return;
				end
				ShowNoTransparentLoadLoop();
				local code = AccountManager:getAccountData():notifyServerBuyItem(propDef.ProductID);
				if code == ErrorCode.OK then
					ShowGameTips(GetS(131), 3);

					-----------------
					--UpdateMiniCoinChange();
					-----------------


					--统计消耗迷你币
					local itemDef = DefMgr:getItemDef(propDef.ID);
					local name = "购买"..itemDef.Name;
					ClientMgr:statisticsGamePurchaseMiniCoin(name, 1, needNum);

					-----------------
					--AddBuyPropTag(itemDef.ID);
					-----------------

					if propDef.PurchaseLimitID > 0 then	--限购
						local aleadayNum = AccountManager:getAccountData():getAlreadyBuyNum(propDef.PurchaseLimitID);
						if curCtrlName == "ShopItemCtrl" then
							self.model:LoadPropList();
							--更新刷新下格子数据
							self.view:UpdateShopItemPropBox(self.model:PropList());
						end

						if aleadayNum >= propDef.BuyNum then
							self.view:ShowBuyItemFrame(false);
						end
					end
				else
					ShowGameTips(GetS(t_ErrorCodeToString[code]), 3);
				end
				HideNoTransparentLoadLoop();
			else
				local callBack = function(btnName, propDef)
					if btnName == 'right' then
						local str = propDef.ProductID;
						if propDef.ProductID == 1	then
							if SetOpenStoreMsgBoxSrc then SetOpenStoreMsgBoxSrc(4000,str); end
						elseif	propDef.ProductID == 2	then
							if SetOpenStoreMsgBoxSrc then SetOpenStoreMsgBoxSrc(4001,str); end
						elseif	propDef.ProductID == 3	then
							if SetOpenStoreMsgBoxSrc then SetOpenStoreMsgBoxSrc(4002,str); end
						elseif propDef.ProductID == 4	then
							if SetOpenStoreMsgBoxSrc then SetOpenStoreMsgBoxSrc(4003,str); end
						end
						--跳转到充值界面
						ShopJumpTabView(7);
						self.view:ShowBuyItemFrame(false);
					end
				end

				local lackNum = needNum - hasNum;
				local text = GetS(3597, lackNum);
				StoreMsgBox(1, text, GetS(456), -1, lackNum, needNum, nil, callBack, propDef);
			end
		elseif propDef.CurrencyType == "STAR" then
			local hasNum = math.floor(MainPlayerAttrib:getExp()/EXP_STAR_RATIO);
			if hasNum >= needNum then
				if AccountManager.itemlist_can_add and not AccountManager:itemlist_can_add({DefMgr:getItemDef(propDef.ID).ID}) then
					self:StashIsFullTips();
					return;
				end
				AccountManager:getAccountData():addAccountItem(propDef.ID, propDef.Num);
				ShowGameTips(GetS(627), 3);

				if propDef.PurchaseLimitID > 0 then	--限购
					AccountManager:getAccountData():addAlreadyBuyNum(propDef.PurchaseLimitID, 1);
					local aleadayNum = AccountManager:getAccountData():getAlreadyBuyNum(propDef.PurchaseLimitID);

					if curCtrlName == "ShopItemCtrl" then
						self.model:LoadPropList();
						--更新刷新下格子数据
						self.view:UpdateShopItemPropBox(self.model:PropList());
					end

					if aleadayNum >= propDef.BuyNum then
						self.view:ShowBuyItemFrame(false);
					end
				end
				--扣星星
			else
				--星星不足
			end
		end
	end
end

--仓库已满弹窗
function ShopItemCtrl:StashIsFullTips()
	MessageBox(22, GetS(7301));
	getglobal("MessageBoxFrame"):SetClientString( "仓库已满" );
end