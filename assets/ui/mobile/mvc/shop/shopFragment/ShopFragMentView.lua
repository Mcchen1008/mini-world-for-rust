--声明
local ShopFragMentView = Class("ShopFragMentView",ClassList["UIBaseView"])

--创建
function ShopFragMentView:Create(param)
	return ClassList["ShopFragMentView"].new(param)
end

--初始化
function ShopFragMentView:Init()
	self.title = getglobal("ShopFragMentTitleFrame")
	self.listview = getglobal("ShopFragMentListView")
	self.ShopFragMentMsgboxFrame = getglobal("ShopFragMentMsgboxFrame")
	self.ShopFragMentMsgboxFrameHeadTitle2 = getglobal("ShopFragMentMsgboxFrameHeadTitle2")
	self.ShopFragMentMsgboxFrameText = getglobal("ShopFragMentMsgboxFrameText")
	self.ShopFragMentMsgboxFrameText2 = getglobal("ShopFragMentMsgboxFrameText2")
	self.ShopFragMentMsgboxFrame = getglobal("ShopFragMentMsgboxFrame")
	self.ShopFragMentMessageboxFrame = getglobal("ShopFragMentMessageboxFrame")
	self.ShopFragMentMessageboxFrameDesc = getglobal("ShopFragMentMessageboxFrameDesc")
	self.ShopFragMentMessageboxFrameCenterBtnName = getglobal("ShopFragMentMessageboxFrameCenterBtnName")
	self.ShopFragMentMessageboxFrameCenterBtnName = getglobal("ShopFragMentMessageboxFrameCenterBtnName")
	self.fragment = {}
	self.fragment = GetInst("ShopConfig"):GetCfgByKey("fragment") 
	self.fragnum = 0

end



function ShopFragMentView:UpdateView()
	--标题
	self:GetChild("Name",self.title):SetText(GetS(30075))
	self.fragnum = GetInst("ShopDataManager"):GetFragmentCount()
	self:GetChild("Num",self.title):SetText(tostring(self.fragnum))
	self.listview:initData(779, 405, 2, 5)

end


-----------碎片商店复用列表---------

---兑换按钮
function ShopFragMentView:OpenExchangeConfirmationView(partIndex)
	local itemDef = DefMgr:getItemDef(self.fragment[partIndex].itemId);
	local cost = self.fragment[partIndex].cost
	self.ShopFragMentMsgboxFrame:Show()
	self.ShopFragMentMsgboxFrameHeadTitle2:SetText(GetS(460))
	self.ShopFragMentMsgboxFrameText:SetText(GetS(30082,tostring(itemDef.Name)),55,54,41)
	self.ShopFragMentMsgboxFrameText2:SetText(GetS(30083,cost),55,54,41)

end

--兑换确认按钮
function ShopFragMentView:ExchangeFinishBtnClicked(partIndex)
	local index = partIndex
	local cellItem = self.listview:cellAtIndex(index-1)
	local itemDef = DefMgr:getItemDef(self.fragment[index].itemId);
	GetInst("ShopService"):ReqFragmentExchange(self.fragment[index].itemId,function(reward)
		local data = reward
		if not data then
			return;
		end
		-- local skinId = ItemUseSkinDefTools:getSkinIDByItemID(self.fragment[index].itemId) --根据道具id获取皮肤id
		-- local skinTime = AccountManager:getAccountData():getSkinTime(skinId);
		-- self:UpdateButtonState(skinTime, cellItem, index);
		self.ShopFragMentMsgboxFrame:Hide()
		self.ShopFragMentMessageboxFrame:Show()
		self.ShopFragMentMessageboxFrameDesc:SetText(GetS(30084,tostring(itemDef.Name)),55,54,41)
		self.ShopFragMentMessageboxFrameCenterBtnName:SetText(GetS(381))
		self.ShopFragMentMessageboxFrameCenterBtnName:SetTextColor(55,54,41)
		
	end)
	self.ShopFragMentMsgboxFrame:Hide()

end

function ShopFragMentView:UpdateCell(count)
	self.fragnum = count;
	for i=1, #self.fragment, 1 do
		self.listview:updateCellAtIndex(i-1);
	end
end


--兑换成功界面确认按钮
function ShopFragMentView:CloseMessageBtnClicked()
	self.ShopFragMentMessageboxFrame:Hide()
end


--兑换确认界面关闭按钮
function ShopFragMentView:ExchangeCloseBtn()
	self.ShopFragMentMsgboxFrame:Hide()
end

function ShopFragMentView:UpdateButtonState(skinTime, cellItem, index)
	local dresscoin = self.fragnum
	local cost = self.fragment[index].cost
	local exchangebtn = self:GetChild("ExchangeBtn",cellItem)
	local exchangebtn2 = self:GetChild("ExchangeBtn2",cellItem)
	local exchangebtn3 = self:GetChild("ExchangeBtn3",cellItem)
	if dresscoin >= cost and skinTime >= 0  then  ---未兑换，可以兑换
		exchangebtn:Show()
		exchangebtn2:Hide()
		exchangebtn3:Hide()
		self:GetChild("Cost",exchangebtn):SetText(tostring(cost))
	elseif dresscoin < cost and skinTime >= 0 then  --未兑换不能兑换
		exchangebtn2:Disable()
		exchangebtn:Hide()
		exchangebtn2:Show()
		exchangebtn3:Hide()
		self:GetChild("Cost",exchangebtn2):SetText(tostring(cost))   
	else   --已兑换
		exchangebtn:Hide()
		exchangebtn2:Hide()
		exchangebtn3:Show()
	end
end


function ShopFragMentView:ResetCellItemData(cellItem, index)
	local cellname = cellItem:GetName()
	--拥有的装扮碎片
	local dresscoin = self.fragnum
	local cost = self.fragment[index+1].cost

	local cellicon = self:GetChild("Icon",cellItem)
	local cellbgname = self:GetChild("Name",cellItem)
	local exchangebtn = self:GetChild("ExchangeBtn",cellItem)
	local exchangebtn2 = self:GetChild("ExchangeBtn2",cellItem)
	local exchangebtn3 = self:GetChild("ExchangeBtn3",cellItem)
	local itemDef = DefMgr:getItemDef(self.fragment[index+1].itemId);
	local skinId = ItemUseSkinDefTools:getSkinIDByItemID(self.fragment[index+1].itemId) --根据道具id获取皮肤id
	local skinTime = AccountManager:getAccountData():getSkinTime(skinId);  
	local width = cellbgname:GetTextExtentWidth(itemDef.Name);
	local name = itemDef.Name
	--宽度大于一定长度，进行裁剪.
	if (width > 132) then
		name = self:TailorString(name, cellbgname, 115);
		name = name .. "..."
	end
	cellbgname:SetText(name); 

	SetItemIcon(cellicon,self.fragment[index+1].itemId) --碎片商品展示
	self:UpdateButtonState(skinTime, cellItem, index+1)	

end

function ShopFragMentView:UpdatePartCell(tableView,idx)
	local cell, uiidx = tableView:dequeueCell(0)

	if not cell then
		local cell_name = "ShopFragMentListView".. "Item" .. uiidx

		cell = UIFrameMgr:CreateFrameByTemplate("Button", cell_name, "ShopFragMent_CellTemplate",tableView:GetName())
	else
		cell:Show()
	end
	self:ResetCellItemData(cell, idx)  ---控件数据

	return cell
end

function ShopFragMentView:GetPartCellCount()
	return #self.fragment
end


function ShopFragMentView:GetPartCellSize(index)
	local colidx = math.mod(index, 5)
	return 27+colidx*150, 17, 132, 182
end



local function bit_and(a,b)
    local p,c,k=1,0,0
    while a >= 0 and b >= 0 do
        if (a == 0 and b == 0) then
            break;
        end
        local ra,rb = a%2,b%2
        if ra + rb > 1 then 
            c = c + 1 * math.pow(2,k);
        else
            c = c + 0 * math.pow(2,k);
        end
        a = (a-ra) / 2;
        b = (b-rb) / 2;
        k = k + 1;
    end
    return c
end

function ShopFragMentView:TailorString(convertStr, item, width)
    if type(convertStr)~="string" then
		return convertStr
    end

    local num1=string.byte(convertStr,i)
	local ret = "";
	local j = 1;
	local curWidth = 0;
	while num1~=nil do

		if num1 >= 0x00 and num1 <= 0x7f then
			local str = string.sub(convertStr, j, j);
			curWidth  = curWidth + item:GetTextExtentWidth(str);
			if curWidth > width then
				break;
			end
			ret = ret..str;
			j = j + 1;

		elseif bit_and(num1,0xe0)== 0xc0 then

			local str = string.sub(convertStr, j, j+1);
			curWidth  = curWidth + item:GetTextExtentWidth(str);
			if curWidth > width then
				break;
			end
			ret = ret..str;
			j = j + 2;

		elseif bit_and(num1,0xf0)== 0xe0 then
			local str = string.sub(convertStr, j, j+2);
			curWidth  = curWidth + item:GetTextExtentWidth(str);
			if curWidth > width then
				break;
			end
			ret = ret..str;
			j = j + 3;
		end

		num1=string.byte(convertStr,j)
	end

	return ret
end
