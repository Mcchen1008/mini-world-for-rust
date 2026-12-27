DeveloperFromOwid = 0

--地图里第一次打开商城
local beforMapId = 0;
local beforAuthor = 0;
--地图里第一次打开仓库
local beforMapId1 = 0;
local beforAuthor1 = 0;

local PropItemNumberMax = 50   --最大prop数量
local PropItemNumber = 5      --prop数量
local SwapBtnSwich = 0        --标识交换item开关
local UserClickPropNumber = 0  --标识用户点击的prop
local UserClickStashItemNumber = 0 --标识用户点击的仓库Item
local DeveloperStashMaxNum = 128  --仓库商品最大数量

local  DeveloperMaxOriginalBlockNum = 306 --选择物品格子最大数
local CurSelectType = 1;
local CurEditorUIName = "DeveloperStoreItemSetFrameSelectItemBtn"

local CurSelectPropValue = 0       --当前选择的开发者道具价格
local CurSelectPropTag = 1         --当前选择的开发者道具标签           （1无 2热销 3新品）
local CurSelectPropCurrencyType = 1         --当前选择的开发者货币类型   (Bean迷你豆 JEWEL迷你币)

local IsSelectAddPropBtn = false       -- false 没选择 true 选择
local BuyPropIndex = 0             --玩家购买道具的索引

local UserLevel = 0;
-- local DeveloperPropAttr = {
-- 	-- ProductID = 0,             --购买ID
-- 	ID = 12831,                    --道具ID
-- 	Num = 1,                   --道具数量
-- 	CurrencyType = "JEWEL",     --货币类型(Bean迷你豆 JEWEL迷你币)
-- 	Cost = 999,               --购买价格
-- 	Desc = "开发者商品",       --描述
-- 	-- TWDesc = "開發者商品",    --繁体描述
-- 	-- ENDesc = "Developer product", --英文描述
-- 	Tag = 1,                   --热销/新品显示（1无 2热销 3新品）
-- }

local isFirstClickMoneyLable = false;    --是否第一次点击货币标签
local isFirstClickItemLable = false;	--是否第一次点击商品标签


local t_SelectTypesId = {

		item={[1]=4800, [2]=4801, [3]=4802, [4]=4803, [5]=4544},

}


local DeveloperPropAttr = {
 	Name = '小星星烟花', --物品名称
 	Desc = '开发者商品', --物品描述
 	ItemID = 12831,  -- 物品ID,
  	CostType = 1, -- 货币类型 1 迷你币 2 迷你豆,
  	CostNum = 999,  -- 物品价格, 单个加个
  	Tag = 1,  -- 标签
}

local DeleteDeveloperPropListTemp = {} --存储需要删除商品的临时表
local DeveloperPropList = {}        --玩家商城商品表
local DeveloperPropInfo = {
 	Name = '小星星烟花', --物品名称
 	Desc = '开发者商品', --物品描述
 	ItemID = 12831,  -- 物品ID,
  	CostType = 1, -- 货币类型 1 迷你币 2 迷你豆,
  	CostNum = 999,  -- 物品价格, 单个加个
  	Tag = 'xxx',  -- 标签
}    --玩家商城Info表


local DeveloperStashPropList = {}   --商城仓库prop表


local DeveloperOriginalInfo = {}     --插件Item表


local CheckedOBName = nil;

local DeveloperUserInfo = {}

function DeveloperStoreFrame_OnLoad()
	getglobal("DeveloperStoreFrameLeftFrameBtn1"):SetPoint("top","DeveloperStoreFrameLeftFrame","top",0,15)
	NoNetworkEnterDeveloperStore();
	-- for i=1,30 do
	-- 	table.insert(DeveloperPropAttr,DeveloperPropAttr);
	-- end
end


function DeveloperStoreFrame_OnShow()
		--1. 迷你币,迷你豆
	getglobal("DeveloperStoreFrameTopMyMiniBeanFont"):SetText(AccountManager:getAccountData():getMiniBean());
	getglobal("DeveloperStoreFrameTopMyMiniCoinFont"):SetText(AccountManager:getAccountData():getMiniCoin());

	if ClientMgr:getNetworkState() == 0 then
 		NoNetworkEnterDeveloperStore();
 	else
		LoadDeveloperPropList();
		AdjustDeveloperStorePropItem();
		UpdateDeveloperStoreProp();

		DeveloperStoreFrameLeftBtnTemplate_OnClick()
		getglobal("DeveloperStoreFrameLeftFrameBtn1Name"):SetText("道具");
		-- getglobal("DeveloperStoreFrameLeftFrameBtn1Icon"):SetTextureHuiresXml("ui/mobile/texture/uitex4.xml");
		-- getglobal("DeveloperStoreFrameLeftFrameBtn1Icon"):SetTexUV("mngf_icon03");
	end

	ClientCurGame:setOperateUI(true);
end

function DeveloperStoreFrame_OnHide()
	ClientCurGame:setOperateUI(false);
end


function DeveloperStoreFrame_OnUpdate()
	-- 暂定方案  刷新迷你币
	getglobal("DeveloperStoreFrameTopMyMiniBeanFont"):SetText(AccountManager:getAccountData():getMiniBean());
	getglobal("DeveloperStoreFrameTopMyMiniCoinFont"):SetText(AccountManager:getAccountData():getMiniCoin());
end


function NoNetworkEnterDeveloperStore()
	for i=1,PropItemNumberMax do
		getglobal("DeveloperStoreFramePropBoxPropItem"..i):Hide();
	end

	for i=1,128 do
		getglobal("DeveloperStashItem"..i):Hide();
	end
	getglobal("DeveloperStoreFrameHead"):Show();
	getglobal("DeveloperStoreFrameTxt"):Show();
	getglobal("DeveloperStoreFrameLeftFrameBtn1"):Disable();
	getglobal("DeveloperStoreFrameStashBtn"):Disable();
	return
end

function DeveloperStoreFrameTopMyMiniBean_OnClick()
	HideStashChipClassificationDropFrame();
	HideStashChipRecycleAllFrame();

	if getglobal("BeanConvertFrame"):IsShown() then
		getglobal("BeanConvertFrame"):Hide();
	else
		getglobal("BeanConvertFrame"):Show();
	end
end

function DeveloperStoreFrameTopMyMiniCoin_OnClick()
	if getglobal("AvatarCustomizationFrame"):IsShown() then
		getglobal("AvatarCustomizationFrame"):Hide();
	end

	if not getglobal("NewStoreFrame"):IsShown() then
		getglobal("NewStoreFrame"):Show();
	end

	NewStoreFrame_LeftBtnState(6);
end



function DeveloperStoreFrameProp_OnLoad()
	for i=1, PropItemNumberMax/2 do
		for j=1, 2 do
			local prop = getglobal("DeveloperStoreFramePropBoxPropItem"..(i-1)*2+j);
			prop:SetPoint("topleft", "DeveloperStoreFramePropBoxPlane", "topleft", (j-1)*493, (i-1)*133);
		end
	end	
end


function cleanAllMallGoods()
	-- for i=1,2 do
	-- 	getglobal("DeveloperStoreFramePropBoxPropItem"..i):Hide()
	-- end
end

function DeveloperStoreFrameProp_OnShow()
	cleanAllMallGoods()
end



function UpdateDeveloperStoreFramePropBox()
	local row = 3;
	local plane = nil;

	row = math.ceil(#(DeveloperPropList)/2);
	plane = getglobal("DeveloperStoreFramePropBoxPlane");
	if row <= 3 then
		row = 4;
	end
	if  plane ~= nil then
		plane:SetSize(972, row*133);
	end
end

function LoadDeveloperPropList()
	DeveloperPropList = {};

	local mapId = 0;
	local authorUin = 0;

	if IsRoomOwner() or AccountManager:getMultiPlayer() == 0 then   --单机或房主
		local wdesc = AccountManager:getCurWorldDesc();
		mapId = wdesc.fromowid;
		authorUin = getFromOwid(wdesc.fromowid);
		if wdesc.fromowid == 0 then
			mapId = wdesc.worldid;
			authorUin = AccountManager:getUin()
		end
	else
		mapId = DeveloperFromOwid;
		authorUin = getFromOwid(mapId)
	end

	-- local wdesc = AccountManager:getCurWorldDesc();


	local code = 1;
	local list = {};

	--别的地图第一次打开商城
	if beforMapId == mapId and beforAuthor == authorUin then
		code, list = AccountManager:dev_mapstore_get_itemlist(authorUin, mapId,false);
	else
		code, list = AccountManager:dev_mapstore_get_itemlist(authorUin, mapId,true);
	end
	-- print("-------code------",code,"----list-----",list)
	-- for k,v in ipairs(list) do
	-- 	print("----------key22-----",k,"------value------",v)
	-- end
	beforMapId = mapId;
	beforAuthor = authorUin;	

	if code == ErrorCode.OK then

		DeveloperPropList = deep_copy_table(list)
		
		for k,v in ipairs(DeveloperPropList) do
			if v.ItemID == nil then
				DeveloperPropList[k] = nil;
			end
		end
		print("DeveloperPropList",DeveloperPropListk,"list",list)
		AdjustDeveloperStoreAuthorPropItem()
		UpdateDeveloperAuthorStoreProp()
	else

		NoNetworkEnterStore()
		NoNetworkEnterDeveloperStore();
	end


end

function AdjustDeveloperStorePropItem()
	for i=1, PropItemNumberMax do
		local name = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."Name");
		local icon = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."Icon");
		local miniIcon = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."MiniIcon");
		local rightNum = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."RightNum");
		local currencyIcon = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."CurrencyIcon");
		local cost = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."Cost");
		local tag = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."Tag");
		local tagName = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."TagName");
		local chip = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."Chip");
		local redTag = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."RedTag");

	--	name:SetTextColor(255, 255, 0)
		icon:Show();
		miniIcon:Hide();
		chip:Hide();
		redTag:Hide();
		rightNum:Show();
		currencyIcon:Show();
		cost:Show();
		tag:Show();
		tagName:Show();
	end

end

function UpdateDeveloperStoreProp()
	UpdateDeveloperStoreFramePropBox();
	for i=1, 50 do
		local item = getglobal("DeveloperStoreFramePropBoxPropItem"..i);
		if i <= #(DeveloperPropList) then
			item:Show();
			item:SetClientUserData(0, i);
			local bkg = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."Bkg");
			local icon = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."Icon");
			local rightNum = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."RightNum");
			local name = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."Name");
			local currencyIcon = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."CurrencyIcon");
			local cost = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."Cost");
			local desc = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."Desc");
			local tag = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."Tag");
			local tagName = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."TagName");
			local iconBkg = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."IconBkg");
			local vipIcon = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."VipIcon");
			local vipCost = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."VipCost");
			local swapBkg = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."SwapBkg")
			local shopMove = getglobal("DeveloperStoreFramePropBoxPropItem"..i.."ShopMove")

			icon:Show();
			rightNum:Show();
			name:Show();
			currencyIcon:Show();
			cost:Show();
			desc:Show();
			tag:Show();
			tagName:Show();
			vipIcon:Hide();
			vipCost:Hide();
			swapBkg:Hide();
			shopMove:Hide();
		--	iconBkg:Show();
			print("kekeke12312",DeveloperPropList[i].ItemID)
			local itemDef = DefMgr:getItemDef(DeveloperPropList[i].ItemID);
			if itemDef then
				SetItemIcon(icon, DeveloperPropList[i].ItemID);
				name:SetText(itemDef.Name);
			end
			
			-- rightNum:SetText("×"..DeveloperPropList[i].Num);
			rightNum:SetText("×1");

			cost:SetText(DeveloperPropList[i].CostNum);
			-- local scale = UIFrameMgr:GetScreenScaleY();
			-- local offsetX = name:GetTextExtentWItemIDth(DeveloperPropList[i].CostNum)/scale + 3;
			currencyIcon:SetPoint("right", cost:GetName(), "right", -50, 0);

			if DeveloperPropList[i].CostType == 1 then
				currencyIcon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
				currencyIcon:SetTexUV("jyzw_icon_minibi");
			elseif DeveloperPropList[i].CostType == 2 then
				currencyIcon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
				currencyIcon:SetTexUV("jyzw_icon_minidou");
			end
			desc:SetText(DeveloperPropList[i].Desc, 254, 249, 209);

			if DeveloperPropList[i].Tag > 1 then
				tag:Show();
				if DeveloperPropList[i].Tag == 1 then
					tagName:SetText("");
				elseif DeveloperPropList[i].Tag == 2 then
					tagName:SetText("热销");
				elseif DeveloperPropList[i].Tag == 3 then
					tagName:SetText("新品");
					tag:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
			    	tag:SetTexUV("shop_label");
				end
				-- bkg:SetTexUV("sdjm_diban02.png");
			else
				tag:Hide();
				tagName:SetText("");
				-- bkg:SetTexUV("sdjm_diban03.png");
			end

		else
			item:Hide();
		end
	end
	getglobal("DeveloperStoreFrameHead"):Hide();
	getglobal("DeveloperStoreFrameTxt"):Hide();
	getglobal("DeveloperStoreFrameLeftFrameBtn1"):Enable();
	getglobal("DeveloperStoreFrameStashBtn"):Enable();
end

-- 关闭按钮
function DeveloperstoreStoreFrameCloseBtn_OnClick()
	getglobal("DeveloperStoreFrame"):Hide();
end


-- 左边按钮点击
function DeveloperStoreFrameLeftBtnTemplate_OnClick()
	local checked = getglobal("DeveloperStoreFrameLeftFrameBtn1Checked");

	if not checked:IsShown() then
		checked:Show();
	end
	DeveloperStoreFrame_LeftBtnState(1)
end

-- 点击仓库按钮
function DeveloperStoreFrameStashBtn_OnClick()
	local checked = getglobal("DeveloperStoreFrameStashBtnCheck");

	if not checked:IsShown() then
		checked:Show();
	end
	DeveloperStoreFrame_LeftBtnState(0)

end

-- 左侧按钮状态
function DeveloperStoreFrame_LeftBtnState(id)
	Log("DeveloperStoreFrame_LeftBtnState: id = " .. id);

	if not getglobal("DeveloperStoreFrame"):IsShown() then
		getglobal("DeveloperStoreFrame"):Show();
	end
	local itemPage = getglobal("DeveloperStoreFrameProp");
	local stashPage = getglobal("DeveloperStoreFrameStash");
	local checked = getglobal("DeveloperStoreFrameLeftFrameBtn1Checked");

     -- 隐藏仓库界面
	if id ~= 0 then
		DeveloperStoreFrame_HideStashPage();
		itemPage:Show();
	elseif id ~= 1 then
		if  checked:IsShown() then
			checked:Hide();
			itemPage:Hide();
		end
		stashPage:Show();
	end
	
	
end



-- 隐藏仓库界面
function DeveloperStoreFrame_HideStashPage()
	local check = getglobal("DeveloperStoreFrameStashBtnCheck");
	local stashPage = getglobal("DeveloperStoreFrameStash");
	if check:IsShown() then
		check:Hide();
		stashPage:Hide();
	end
end


-------------------------------------------------------------仓库商城界面--------------------------------------------------------------------------------
function DeveloperStoreFrameStash_OnLoad()
	for i=1, DeveloperStashMaxNum/2 do
		for j=1, 2 do
			local prop = getglobal("DeveloperStashItem"..(i-1)*2+j);
			prop:SetPoint("topleft", "DeveloperStashBoxPlane", "topleft", (j-1)*493, (i-1)*133);			
		end
	end
end


function DeveloperStoreFrameStash_OnShow()
	LoadDeveloperStashPropList();
	UpdateDeveloperStashProp();

	-- if ClientCurGame:isInGame() then
	-- 	getglobal("DeveloperStoreFrameStashDescTips"):SetText(GetS(129));
	-- else
	-- 	getglobal("DeveloperStoreFrameStashDescTips"):SetText(GetS(3133));
	-- end
end

function UpdateDeveloperStashBox()
	local row = 3;
	local plane = nil;

	row = math.ceil(#(DeveloperPropList)/2);
	plane = getglobal("DeveloperStashBoxPlane");
	if row <= 3 then
		row = 4;
	end
	if  plane ~= nil then
		plane:SetSize(972, row*133);
	end
end

function LoadDeveloperStashPropList()
	DeveloperStashPropList = {};

	local mapId = 0;
	local authorUin = 0;

	if IsRoomOwner() or AccountManager:getMultiPlayer() == 0 then   --单机或房主
		local wdesc = AccountManager:getCurWorldDesc();
		mapId = wdesc.fromowid;
		authorUin = getFromOwid(wdesc.fromowid);
		if wdesc.fromowid == 0 then
			mapId = wdesc.worldid;
			authorUin = AccountManager:getUin()
		end
	else
		mapId = DeveloperFromOwid;
		authorUin = getFromOwid(mapId)
	end

	local code = 1;
	local list = {};
	--别的地图第一次打开仓库
	if beforMapId1 == mapId and beforAuthor1 == authorUin then
		code, list = AccountManager:dev_mapbag_get_itemlist(authorUin, mapId, false)
	else
		code, list = AccountManager:dev_mapbag_get_itemlist(authorUin, mapId, true)
	end
	beforMapId1 = mapId;
	beforAuthor1 = authorUin;	

	if code == ErrorCode.OK then
		DeveloperStashPropList = list;
	end

	if next(list) == nil then
		getglobal("DeveloperStoreFrameStashNoItemIcon"):Show();
		getglobal("DeveloperStoreFrameStashNoItemTips"):Show();
	else
		getglobal("DeveloperStoreFrameStashNoItemIcon"):Hide();
		getglobal("DeveloperStoreFrameStashNoItemTips"):Hide();
	end
	-- for k,v in ipairs(DeveloperStashPropList) do
	-- 	print("---1key---",k,"---1value---",v);
	-- end
	UpdataDeveloperStashBoxPlane()
end

function UpdataDeveloperStashBoxPlane()
	row = math.ceil(#(DeveloperStashPropList)/2);
	plane = getglobal("DeveloperStashBoxPlane");
	if row <= 3 then
		row = 4;
	end
	if  plane ~= nil then
		plane:SetSize(972, row*133);
	end
end


function UpdateDeveloperStashProp()
	for i=1, DeveloperStashMaxNum do
		local item = getglobal("DeveloperStashItem"..i);
		if i <= #(DeveloperStashPropList) then
			item:Show();
			item:SetClientUserData(0, i);

			local icon = getglobal("DeveloperStashItem"..i.."Icon");
			local num = getglobal("DeveloperStashItem"..i.."Num");
			local name = getglobal("DeveloperStashItem"..i.."Name");
			local desc = getglobal("DeveloperStashItem"..i.."Desc");
			local iconBkg = getglobal("DeveloperStashItem"..i.."IconBkg");
			local chip = getglobal("DeveloperStashItem"..i.."Chip");
			local redTag = getglobal("DeveloperStashItem"..i.."RedTag");

			icon:Show();
			num:Show();
			name:Show();
			desc:Show();
			iconBkg:Show();

			SetItemIcon(icon, DeveloperStashPropList[i].ItemID);
			num:SetText("×"..DeveloperStashPropList[i].ItemNum);
		
			chip:Hide();
			-- local itemDef = DefMgr:getItemDef(DeveloperStashPropList[i].ItemID);
			local id = DeveloperStashPropList[i].ItemID
			local itemDef = ModEditorMgr:getItemDefById(id) or ModEditorMgr:getBlockItemDefById(id) or DefMgr:getItemDef(id);
			if itemDef ~= nil then
				name:SetText(itemDef.Name);
				if itemDef.Chip == 1 then
					chip:Show();
				end
			end
			
			redTag:Hide();
			
			desc:SetText(itemDef.Desc, 235, 202, 151);
		else
			item:Hide();
		end
	end

	if #(DeveloperStashPropList) > 0 then
		getglobal("StoreFrameStashNoItemIcon"):Hide();
		getglobal("StoreFrameStashNoItemTips"):Hide();
	else
		getglobal("StoreFrameStashNoItemIcon"):Show();
		getglobal("StoreFrameStashNoItemTips"):Show();
	end
	
 --    local stashCapacityFrame = getglobal("StoreFrameStashCapacity");
	-- if AccountManager.is_iteminfo_full and AccountManager:is_iteminfo_full() then
	-- 	stashCapacityFrame:SetSize(500,27);
	-- 	stashCapacityFrame:SetText("#cff0000".. GetS(7320) .. "#n\n");
	-- 	stashCapacityFrame:Show();
	-- else
	-- 	stashCapacityFrame:Hide();
	-- end
end

function DeveloperExtractPropFrame_OnShow()
	getglobal("DeveloperStashBox"):setDealMsg(false);
end
function DeveloperExtractPropFrame_OnHide()
	UserClickStashItemNumber = 0;
	getglobal("DeveloperStashBox"):setDealMsg(true);
end


function DeveloperStoreExtractProp_OnClick()
	local index = tonumber(string.sub(this:GetName(),19,-1))
	-- local redTag = getglobal(this:GetName().."RedTag");
	UserClickStashItemNumber = index;
	DeveloperUpdateExtractItemFrame(index);
	getglobal("DeveloperExtractPropFrame"):Show();
end

function DeveloperExtractPropFrameCloseBtn_OnClick()
	getglobal("DeveloperExtractPropFrame"):Hide();
end


function DeveloperExtractPropFrameConfirmBtn_OnClick()


	local mapId = 0;
	local authorUin = 0;

	if IsRoomOwner() or AccountManager:getMultiPlayer() == 0 then   --单机或房主
		local wdesc = AccountManager:getCurWorldDesc();
		mapId = wdesc.fromowid;
		authorUin = getFromOwid(wdesc.fromowid);
		if wdesc.fromowid == 0 then
			mapId = wdesc.worldid;
			authorUin = AccountManager:getUin()
		end
	else
		mapId = DeveloperFromOwid;
		authorUin = getFromOwid(mapId)
	end

	local ExtractItemIndexId = DeveloperStashPropList[UserClickStashItemNumber].ItemID;
	if ClientBackpack:enoughGridForItem(ExtractItemIndexId, 1)  then
		ShowNoTransparentLoadLoop();
		local code = AccountManager:dev_mapbag_consume_item(0, authorUin, mapId, ExtractItemIndexId, 1)
		if code == ErrorCode.OK then
		    if AccountManager:getMultiPlayer() == 0 or IsRoomOwner() then	--单机或者房主
                print('new1 extract host');
                CurMainPlayer:gainItems(ExtractItemIndexId, 1);
            else
                print('new1 extract player');
                CurMainPlayer:takeAccountItemsToHost(ExtractItemIndexId, 1);
            end
            if AccountManager:getAccountData():getAccountItemNum(ExtractItemIndexId) <= 0 then
                getglobal("ExtractPropFrame"):Hide();
            end
            LoadDeveloperStashPropList();
			UpdateDeveloperStashProp();
            ShowGameTips(GetS(132),3);
            AddExtractPropTag(ExtractItemIndexId);
		else
			ShowGameTips(GetS(t_ErrorCodeToString[code]), 3);
		end
			
		HideNoTransparentLoadLoop();


		
	elseif not ClientBackpack:enoughGridForItem(ExtractItemIndexId, 1) then
		ShowGameTips(GetS(3678), 3);
	end
	getglobal("DeveloperExtractPropFrame"):Hide();

end



function DeveloperUpdateExtractItemFrame(index)
	if index > 0 and index <= #(DeveloperStashPropList) then
		ExtractItemIndex = index;
		local stashDef = DeveloperStashPropList[ExtractItemIndex];
		ExtractItemIndexId = stashDef.ItemID;

		local itemDef = ModEditorMgr:getItemDefById(ExtractItemIndexId) or ModEditorMgr:getBlockItemDefById(ExtractItemIndexId) or DefMgr:getItemDef(ExtractItemIndexId);
		if itemDef ~= nil then
			local icon 	= getglobal("DeveloperExtractPropFrameIcon");
			local num 	= getglobal("DeveloperExtractPropFrameNum");
			local name 	= getglobal("DeveloperExtractPropFrameName");
			local chipIcon 	= getglobal("DeveloperExtractPropFrameChipIcon");
			local proTitle 	= getglobal("DeveloperExtractPropFrameProTitle");
			local proBkg 	= getglobal("DeveloperExtractPropFrameProBkg");
			local pro 	= getglobal("DeveloperExtractPropFramePro");
			local count 	= getglobal("DeveloperExtractPropFrameCount");
			local desc = getglobal("DeveloperExtractPropFrameDesc")

			getglobal("DeveloperExtractPropFrameConfirmBtn"):Enable();
			getglobal("DeveloperExtractPropFrameConfirmBtnNormal"):SetGray(false);
			SetItemIcon(icon, stashDef.ItemID);
			num:SetText(stashDef.ItemNum);
			name:SetText(itemDef.Name);

			chipIcon:Hide();
			proTitle:Hide();
			proBkg:Hide();
			pro:Hide();
			count:SetText("");
			desc:SetText("确认提取一个"..itemDef.Name.."到当前所在存档的背包里?");
			local recycleDef = DefMgr:getRecycleDef(ExtractItemIndexId);

			local isUnLockItem = false;
			if itemDef.Chip == 1 then
				local involvedDef = DefMgr:getItemDef(itemDef.InvolvedID);
				if involvedDef ~= nil and involvedDef.UnlockFlag > 0 
				   and not AccountManager:getAccountData():isItemUnlock(involvedDef.UnlockFlag) then
					isUnLockItem = true;
				end
			end


		end
	end
end





-------------------------------------------------------开发者设置商品的商城---------------------------------------------------------------
function DeveloperStoreMapPurchaseFrame_OnLoad()
	-- for i=1,PropItemNumber do
	-- 	-- table.insert(DeveloperPropAttr,DeveloperPropAttr);
	-- end
end

function DeveloperStoreMapPurchaseFrame_OnShow()

	--没网络
	if ClientMgr:getNetworkState() == 0 then
		NoNetworkEnterStore()
	else
		LoadDeveloperPropList();
		UpdateDeveloperStoreBoxPlane()
	end

	ClientCurGame:setOperateUI(true);
end

function DeveloperStoreMapPurchaseFrame_OnHide()
	DeleteDeveloperPropListTemp = {}
	ClientCurGame:setOperateUI(false);
end

function DeveloperStoreMapPurchaseFrameProp_OnLoad()
	for i=1, PropItemNumberMax/2 do
		for j=1, 2 do
			local prop = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..(i-1)*2+j);

			prop:SetPoint("topleft", "DeveloperStoreMapPurchaseFramePropBoxPlane", "topleft", (j-1)*490, (i-1)*135);
			-- prop:SetSize();
		end
		local bkg = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Bkg");
		bkg:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
		bkg:SetTexUV("shop_bd_icon.png");
	end	

	NoNetworkEnterStore();

end


function cleanAllDeveloperSet()
	for i=1,#(DeveloperPropList) do
		getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i):Hide();
	end
end
function DeveloperStoreMapPurchaseFrameProp_OnShow()
	cleanAllDeveloperSet()
end

function UpdateDeveloperStoreBoxPlane()
	local row = 2;
	local plane = nil;

	row = math.ceil(#(DeveloperPropList)/2);
	plane = getglobal("DeveloperStoreMapPurchaseFramePropBoxPlane");
	if row <= 2 then
		row = 3;
	end
	if  plane ~= nil then
		plane:SetSize(972, (row+1)*133);
	end
end

function NoNetworkEnterStore()
	for i=1,PropItemNumberMax do
		getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i):Hide();
	end
	getglobal("DeveloperStoreMapPurchaseFramePropBoxAddItem"):Hide();
	getglobal("DeveloperStoreMapPurchaseFrameHead"):Show();
	getglobal("DeveloperStoreMapPurchaseFrameTxt"):Show();
	getglobal("DeveloperStoreMapPurchaseFrameSaveDeveloperItem"):Disable();
	return
end

function AdjustDeveloperStoreAuthorPropItem()
	for i=1, PropItemNumberMax do
		local name = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Name");
		local icon = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Icon");
		local miniIcon = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."MiniIcon");
		local rightNum = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."RightNum");
		local currencyIcon = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."CurrencyIcon");
		local cost = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Cost");
		local tag = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Tag");
		local tagName = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."TagName");
		local chip = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Chip");
		local redTag = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."RedTag");

	--	name:SetTextColor(255, 255, 0)
		icon:Show();
		miniIcon:Hide();
		chip:Hide();
		redTag:Hide();
		rightNum:Show();
		currencyIcon:Show();
		cost:Show();
		tag:Show();
		tagName:Show();
	end

end



function UpdateDeveloperAuthorStoreProp()
	UpdateDeveloperStoreBoxPlane();
	for i=1, PropItemNumberMax do
		local item = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i);
		if i <= #(DeveloperPropList) then
			item:Show();
			-- item:SetClientUserData(0, i);
			local bkg = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Bkg");
			local icon = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Icon");
			local rightNum = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."RightNum");
			local name = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Name");
			local currencyIcon = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."CurrencyIcon");
			local cost = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Cost");
			local desc = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Desc");
			local tag = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."Tag");
			local tagName = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."TagName");
			local iconBkg = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."IconBkg");
			local vipIcon = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."VipIcon");
			local vipCost = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."VipCost");

			icon:Show();
			rightNum:Show();
			name:Show();
			currencyIcon:Show();
			cost:Show();
			desc:Show();
			tag:Show();
			tagName:Show();
			vipIcon:Hide();
			vipCost:Hide();
		--	iconBkg:Show();
			print("----------i------",i,"------------id----------",DeveloperPropList[i].ItemID);
			local id = DeveloperPropList[i].ItemID
			local itemDef = ModEditorMgr:getItemDefById(id) or ModEditorMgr:getBlockItemDefById(id) or DefMgr:getItemDef(id);
			-- local itemDef = ModEditorMgr:getItemDefById(DeveloperPropList[i].ItemID) or ModEditorMgr:getBlockItemDefById(DeveloperPropList[i].ItemID) or DefMgr:getItemDef(DeveloperPropList[i].ItemID);
			-- local itemDef = DefMgr:getItemDef(DeveloperPropList[i].ItemID);
			if itemDef then
				SetItemIcon(icon, DeveloperPropList[i].ItemID);
				name:SetText(itemDef.Name);
			end
			
			-- rightNum:SetText("×"..DeveloperPropList[i].Num);
			rightNum:SetText("×1");
			cost:SetText(DeveloperPropList[i].CostNum);
			local scale = UIFrameMgr:GetScreenScaleY();
			local offsetX = name:GetTextExtentWidth(DeveloperPropList[i].CostNum)/scale + 3;
			currencyIcon:SetPoint("right", cost:GetName(), "right", -offsetX, 0);
			
			if DeveloperPropList[i].CostType == 1 then
				currencyIcon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
				currencyIcon:SetTexUV("jyzw_icon_minibi");
			elseif DeveloperPropList[i].CostType == 2 then
				currencyIcon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
				currencyIcon:SetTexUV("jyzw_icon_minidou");
			end

			desc:SetText(DeveloperPropList[i].Desc, 254, 249, 209);

			if DeveloperPropList[i].Tag > 1 then
				tag:Show();
				if DeveloperPropList[i].Tag == 2 then
					tagName:SetText("热销");
					tag:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			    	tag:SetTexUV("sdjm_icon03");
				elseif DeveloperPropList[i].Tag == 3 then
					tagName:SetText("新品");
					tag:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
			    	tag:SetTexUV("shop_label");
				end
				-- bkg:SetTexUV("sdjm_diban02.png");
				-- instructionUV:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			 --    instructionUV:SetTexUV("zhiling_btn_n");
			else
				tag:Hide();
				tagName:SetText("");
				-- bkg:SetTexUV("sdjm_diban03.png");
			end
		else
			item:Hide();
		end
	end

	local PropNumber = #(DeveloperPropList)
	local addBtn = getglobal("DeveloperStoreMapPurchaseFramePropBoxAddItem")
	if IsOuNumber(PropNumber) then
		addBtn:SetPoint("topleft", "DeveloperStoreMapPurchaseFramePropBoxPlane", "topleft", 0, (PropNumber/2)*135)
	else
		addBtn:SetPoint("topleft", "DeveloperStoreMapPurchaseFramePropBoxPlane", "topleft", 490, (PropNumber/2-1)*135+67)
	end

	local code, info, cfg = AccountManager:dev_developer_info(Uin)

	addBtn:Show();
	getglobal("DeveloperStoreMapPurchaseFrameSaveDeveloperItem"):Enable();
	-- getglobal("DeveloperStoreMapPurchaseFrameNumberTips"):SetText("货架容量："..#DeveloperPropList.."/30");
	getglobal("DeveloperStoreMapPurchaseFrameHead"):Hide();
	getglobal("DeveloperStoreMapPurchaseFrameTxt"):Hide();

	
	--最多添加30个道具
	if code == ErrorCode.OK then
		if #(DeveloperPropList) >= cfg.LimitMapStoreItem then
			addBtn:Hide();
		end
		getglobal("DeveloperStoreMapPurchaseFrameNumberTips"):SetText("货架容量："..#DeveloperPropList.."/"..cfg.LimitMapStoreItem);
	else
		addBtn:Hide();
		getglobal("DeveloperStoreMapPurchaseFrameNumberTips"):SetText("货架容量：30/30");
	end

end

function DeveloperPropAddGridTemplate_OnClick()
	IsSelectAddPropBtn = true;
	isFirstClickMoneyLable = true;
	isFirstClickItemLable = true;
	if getglobal("DeveloperStoreMapPurchaseFrame"):IsShown() then
		getglobal("DeveloperStoreItemSetFrame"):Show();
	end
	getglobal("DeveloperChooseOriginalFrameOkBtn"):SetClientID(0);

end



--交换Item开关
function ItemMoveOpenBtn_OnClick()

	local number = string.sub(this:GetName(),46,-9)
	local swapBkg = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..number.."TransparentBkg");
	local swapBtn = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..number.."SwapMoveBtn")
	

	for i=1,#DeveloperPropList do
		local bkg = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."TransparentBkg");
		local btn = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."SwapMoveBtn")
		local swapBtnBkg = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."SwapBkg")
		if SwapBtnSwich ~= number then
			bkg:Show();
			btn:Show();
			swapBtnBkg:Show();
		else
			bkg:Hide();
			btn:Hide();
			if i == #DeveloperPropList then
				SwapBtnSwich = 0;
				return
			end
		end
	end
	swapBkg:Hide();
	swapBtn:Hide();
	SwapBtnSwich = number;
end

-- 交换按钮
function ItemSwapBtn_OnClick()
	local number1 = tonumber(string.sub(this:GetName(),-12,-12))
	local number2 =tonumber(SwapBtnSwich)


	local DeveloperPropTemp1 = deep_copy_table(DeveloperPropList[number1]);
	local DeveloperPropTemp2 = deep_copy_table(DeveloperPropList[number2]);

	DeveloperPropList[number1] = DeveloperPropTemp2;
	DeveloperPropList[number2] = DeveloperPropTemp1;

	AdjustDeveloperStoreAuthorPropItem()
	UpdateDeveloperAuthorStoreProp()


	for i=1,#DeveloperPropList do
		local bkg = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."TransparentBkg");
		local btn = getglobal("DeveloperStoreMapPurchaseFramePropBoxPropItem"..i.."SwapMoveBtn");
		bkg:Hide();
		btn:Hide();
		SwapBtnSwich = 0;
	end
end

-- 保存
function DeveloperStoreSaveBtn_OnClick()

	local mapId = 0;
	local authorUin = 0;

	if IsRoomOwner() or AccountManager:getMultiPlayer() == 0 then   --单机或房主
		local wdesc = AccountManager:getCurWorldDesc();
		mapId = wdesc.fromowid;
		authorUin = getFromOwid(wdesc.fromowid);
		if wdesc.fromowid == 0 then
			mapId = wdesc.worldid;
			authorUin = AccountManager:getUin()
		end
	else
		mapId = DeveloperFromOwid;
		authorUin = getFromOwid(mapId)
	end



	for k,v in ipairs(DeveloperPropList) do
		print("key:",k,"value:",v);

	end

	if #DeleteDeveloperPropListTemp ~= 0 then
		local delete_code = AccountManager:dev_mapstore_rm_iteminfo_list(AccountManager:getUin(), tostring(mapId), DeleteDeveloperPropListTemp)
		print("-----de-------",delete_code);
	end
	local add_code = AccountManager:dev_mapstore_set_iteminfo_list(AccountManager:getUin(),mapId, DeveloperPropList)


	getglobal("DeveloperStoreMapPurchaseFrame"):Hide();

end

function DeveloperStoreMapPurchaseFrameCloseBtn_OnClick()
	getglobal("DeveloperStoreMapPurchaseFrame"):Hide();
end


function UpdateDeveloperStoreBuyItemFrame(index)
	if index > 0 and index <= #(DeveloperPropList) then
			local propDef = DeveloperPropList[index];
			BuyItemIndex = index;
			
			local icon = getglobal("DeveloperStoreBuyItemFrameIcon");
			local num = getglobal("DeveloperStoreBuyItemFrameNum");
			local name = getglobal("DeveloperStoreBuyItemFrameName");
			local currencyIcon = getglobal("DeveloperStoreBuyItemFrameCurrencyIcon");
			local cost = getglobal("DeveloperStoreBuyItemFrameCost");
			local desc = getglobal("DeveloperStoreBuyItemFrameDesc");

			SetItemIcon(icon, propDef.ItemID);
			num:SetText("x1");

			if propDef.CostType == 1 then
				currencyIcon:SetTexUV("jyzw_icon_minibi");
			elseif propDef.CostType == 2 then
				currencyIcon:SetTexUV("jyzw_icon_minidou");
			end

			local itemDef = ModEditorMgr:getItemDefById(propDef.ItemID) or ModEditorMgr:getBlockItemDefById(propDef.ItemID) or DefMgr:getItemDef(propDef.ItemID);
			-- local itemDef = DefMgr:getItemDef(propDef.ItemID);
			if itemDef ~= nil then
				name:SetText(itemDef.Name);
				desc:SetText(itemDef.Desc, 255, 255, 255);
			end
			

			cost:SetText(propDef.CostNum);
		end
end


function DeveloperStoreItem_OnClick()

	isFirstClickMoneyLable = true;
	isFirstClickItemLable = true;
	local index = tonumber(string.sub(this:GetName(),-1,-1));
	if string.find(this:GetName(),"DeveloperStoreMapPurchaseFramePropBoxPropItem") then
		index = tonumber(string.sub(this:GetName(),46,-1))	
	elseif string.find(this:GetName(),"DeveloperStoreFramePropBoxPropItem") then
		index = tonumber(string.sub(this:GetName(),35,-1)) 
	end
	UserClickPropNumber = index;

	if getglobal("DeveloperStoreFrame"):IsShown() then
		-- 
		getglobal("DeveloperStoreBuyItemFrame"):Show();
		UpdateDeveloperStoreBuyItemFrame(index)
	end
	if getglobal("DeveloperStoreMapPurchaseFrame"):IsShown() then
		--  
		getglobal("DeveloperStoreItemSetFrame"):Show();
	end
	

end

function DeveloperStoreBuyItemFrameCloseBtn_OnClick()
	getglobal("DeveloperStoreBuyItemFrame"):Hide();
end

function DeveloperStoreBuyItemFrameBuyBtn_OnClick()
	-- local i = tonumber(string.sub(this:GetName(),-1,-1))


	if UserClickPropNumber <= #(DeveloperPropList) then
		local propDef = DeveloperPropList[UserClickPropNumber];
		local needNum = propDef.CostNum;

		local mapId = 0;
		local authorUin = 0;

		if IsRoomOwner() or AccountManager:getMultiPlayer() == 0 then   --单机或房主
			local wdesc = AccountManager:getCurWorldDesc();
			mapId = wdesc.fromowid;
			authorUin = getFromOwid(wdesc.fromowid);
			if wdesc.fromowid == 0 then
				mapId = wdesc.worldid;
				authorUin = AccountManager:getUin()
			end
		else
			mapId = DeveloperFromOwid;
			authorUin = getFromOwid(mapId)
		end

		if propDef.CostType == 1 then				
			local hasNum = AccountManager:getAccountData():getMiniCoin();
			if hasNum >= needNum then 
				local code = AccountManager:dev_mapbag_buy_item(0, authorUin, mapId, propDef.ItemID, 1)
				print("--------id---",propDef.ItemID)
				print("-----coin_code----",code);

				if code == ErrorCode.OK then
					ShowGameTips(GetS(131), 3);
					-- getglobal("StoreFrameStashBtnUvA"):Show();
					-- getglobal("StoreFrameStashBtnUvA"):SetUVAnimation(60, true);	
				else
					ShowGameTips(GetS(613), 3);
					return;
				end
			else
				local lackNum = needNum - hasNum;
				local text = GetS(3597, lackNum);
				StoreMsgBox(1, text, GetS(456), -1, lackNum, needNum);
				getglobal("StoreMsgboxFrame"):SetClientString( "迷你币不足" );
			end
		elseif propDef.CostType == 2 then
			hasNum = AccountManager:getAccountData():getMiniBean();
			if hasNum >= needNum then

				local code = AccountManager:dev_mapbag_buy_item(0, authorUin, mapId, propDef.ItemID, 1)
				print("-----bean_code----",code);
				if code == ErrorCode.OK then
					ShowGameTips(GetS(131), 3);
					-- getglobal("StoreFrameStashBtnUvA"):Show();
					-- getglobal("StoreFrameStashBtnUvA"):SetUVAnimation(60, true);	
				else
					ShowGameTips(GetS(613), 3);
					return;
				end
				--扣星星
			else
				ShowGameTips("迷你豆不足", 3);
			end
		
		end
	end
end



function DeveloperStoreBuyItemFrame_OnShow()
	getglobal("DeveloperStoreFramePropBox"):setDealMsg(false)
end

function DeveloperStoreBuyItemFrame_OnHide()
	getglobal("DeveloperStoreFramePropBox"):setDealMsg(true)
end






------------------------------------------------商品设置页面----------------------------------------------------------------
function DeveloperStoreItemSetFrame_OnLoad()
	-- getglobal("SingleEditorSelection1"):Show();
	-- getglobal("SingleEditorSelection1"):SetPoint("topleft", "DeveloperStoreMapPurchaseFramePropBoxPlane", "topleft", 490, 135);
	-- getglobal("ChooseOriginalFrame"):Show();
end

function DeveloperStoreItemSetFrame_OnShow()
	-- local itemDef = DefMgr:getItemDef(DeveloperPropList[1].ID);

	getglobal("DeveloperStoreItemSetFrameSelectItemBtnDel"):Hide();
	if IsSelectAddPropBtn  then
		CleanDeveloperStoreSetView()
	else
		UpdateCurSelectPropValue();
	end


	getglobal("DeveloperStoreMapPurchaseFramePropBox"):setDealMsg(false)
	-- getglobal("DeveloperStoreItemSetFrameDescription"):SetText(DeveloperPropList[1].Desc)
	-- getglobal("DeveloperStoreItemSetFrameItemName"):SetText(DeveloperPropList[1].Desc)
	-- getglobal("DeveloperStoreItemSetFrameItemName"):SetText(itemDef.Name);
	-- SetItemIcon(getglobal("DeveloperStoreItemSetFrameSelectItemBtnIcon"), DeveloperPropList[1].ID);
end
function DeveloperStoreItemSetFrame_OnHide()
	IsSelectAddPropBtn	= false;
	getglobal("DeveloperStoreMapPurchaseFramePropBox"):setDealMsg(true)
end

function CleanDeveloperStoreSetView()
	getglobal("DeveloperStoreItemSetFrameSelectItemBtnIcon"):Hide();
	getglobal("DeveloperStoreItemSetFrameDescription"):SetText("");
	getglobal("DeveloperStoreItemSetFrameItemName"):SetText("");
	-- getglobal("DeveloperStoreItemSetFrameValueVal"):SetText("1");
	local code, info, cfg = AccountManager:dev_developer_info(AccountManager:getUin())
	if code == ErrorCode.OK then
		getglobal("DeveloperStoreItemSetFrameValueBar"):SetMaxValue(cfg.LimitMapStoreItemMiniCoinPrice-1);
		-- getglobal("DeveloperStoreItemSetFrameValueBar"):SetMaxValue();
	end
	-- getglobal("DeveloperStoreItemSetFrameValueBar"):SetMaxValue(999);
	getglobal("DeveloperStoreItemSetFrameValueBar"):SetValue(9)

	getglobal("DeveloperStoreItemSetFrameMoneyTypeName"):SetText("迷你币");
	getglobal("DeveloperStoreItemSetFrameItemLableName"):SetText("无");
end
 
function UpdateCurSelectPropValue()
	local icon = getglobal("DeveloperStoreItemSetFrameSelectItemBtnIcon")
	local moneyType = getglobal("DeveloperStoreItemSetFrameMoneyTypeName")
	local lable = getglobal("DeveloperStoreItemSetFrameItemLableName")
	local valFont = getglobal("DeveloperStoreItemSetFrameValueVal");
	local name = getglobal("DeveloperStoreItemSetFrameItemName")
	local desc = getglobal("DeveloperStoreItemSetFrameDescription")
	print("UserClickPropNumber11:",UserClickPropNumber)
	if DeveloperPropList[UserClickPropNumber] == nil then
		return;
	end
	local id = DeveloperPropList[UserClickPropNumber].ItemID
	local def = ModEditorMgr:getItemDefById(id) or ModEditorMgr:getBlockItemDefById(id) or DefMgr:getItemDef(id);
	print("UserClickPropNumber:",UserClickPropNumber)
	icon:Show();
	SetItemIcon(icon, id);
	name:SetText(def.Name);
	desc:SetText(def.Desc);
	 -- local val = tonumber(string.format("%d", CurSelectPropValue));
	 -- if val <1 then
	 -- 	val = 1
	 -- end
	local val = DeveloperPropList[UserClickPropNumber].CostNum;

	-- valFont:SetText(val);
	getglobal("DeveloperStoreItemSetFrameValueBar"):SetValue(val-0.7);
	local code, info, cfg = AccountManager:dev_developer_info(AccountManager:getUin())
	if DeveloperPropList[UserClickPropNumber].CostType == 1 then
		moneyType:SetText("迷你币");
		if code == ErrorCode.OK then
			getglobal("DeveloperStoreItemSetFrameValueBar"):SetMaxValue(cfg.LimitMapStoreItemMiniCoinPrice-1);
		end
	elseif DeveloperPropList[UserClickPropNumber].CostType == 2 then 
		moneyType:SetText("迷你豆");
		if code == ErrorCode.OK then
			getglobal("DeveloperStoreItemSetFrameValueBar"):SetMaxValue(cfg.LimitMapStoreItemMiniBeanPrice-1);
		end
	end

	if DeveloperPropList[UserClickPropNumber].Tag == 1 then
		lable:SetText("无");
	elseif DeveloperPropList[UserClickPropNumber].Tag == 2 then
		lable:SetText("热销");
	elseif DeveloperPropList[UserClickPropNumber].Tag == 3 then
		lable:SetText("新品");
	end

	CurSelectPropCurrencyType = DeveloperPropList[UserClickPropNumber].CostType;
	CurSelectPropTag = DeveloperPropList[UserClickPropNumber].Tag;
	CurSelectPropValue = DeveloperPropList[UserClickPropNumber].CostNum;
	getglobal("DeveloperChooseOriginalFrameOkBtn"):SetClientID(id);
end

function cleanPropSetInfo()
	CurSelectPropValue = 0;
	CurSelectPropTag = 1;
end

function DeveloperStoreItemSetFrameDetermineBtn_OnClick()

	local id = getglobal("DeveloperChooseOriginalFrameOkBtn"):GetClientID();	--ClientID记录了选择的掉落物ID;

	--存在相同商品
	for i=1,#DeveloperPropList do
		if i ~= UserClickPropNumber then
			if DeveloperPropList[i].ItemID == id then
				ShowGameTips("存在相同商品，请重新选择", 3)
				return 
			end
		end
	end

	local def = ModEditorMgr:getItemDefById(id) or ModEditorMgr:getBlockItemDefById(id) or DefMgr:getItemDef(id);
	if not def then 
		-- ShowGameTips("请选择一个道具", 3)
		getglobal("DeveloperStoreItemSetFrame"):Hide();
		return 
	end

	-- DeveloperCurSelectUICallBack(id);
---------------------------------------------------------------------------------------------------------
	if IsSelectAddPropBtn  then
		local DeveloperPropAttrTemp = deep_copy_table(DeveloperPropAttr);
		DeveloperPropAttrTemp.Name = def.Name;
		DeveloperPropAttrTemp.ItemID = id;
		DeveloperPropAttrTemp.Desc = def.Desc;
		DeveloperPropAttrTemp.CostNum =CurSelectPropValue;
		DeveloperPropAttrTemp.Tag =CurSelectPropTag;
		DeveloperPropAttrTemp.CostType =CurSelectPropCurrencyType;

		-- DeveloperPropAttrTemp.Num = def.Num;
		-- DeveloperPropList[UserClickPropNumber] = DeveloperPropAttrTemp;
		table.insert(DeveloperPropList,DeveloperPropAttrTemp)
		AdjustDeveloperStoreAuthorPropItem()
		UpdateDeveloperAuthorStoreProp()
	else
		local DeveloperPropAttrTemp = deep_copy_table(DeveloperPropAttr);
		DeveloperPropAttrTemp.Name = def.Name;
		DeveloperPropAttrTemp.ItemID = id;
		DeveloperPropAttrTemp.Desc = def.Desc;
		DeveloperPropAttrTemp.CostNum =CurSelectPropValue;
		DeveloperPropAttrTemp.Tag =CurSelectPropTag;
		DeveloperPropAttrTemp.CostType =CurSelectPropCurrencyType;

		-- DeveloperPropAttrTemp.Num = def.Num;
		DeveloperPropList[UserClickPropNumber] = DeveloperPropAttrTemp;
		AdjustDeveloperStoreAuthorPropItem()
		UpdateDeveloperAuthorStoreProp()
	end
---------------------------------------------------------------------------------------------------------



	getglobal("DeveloperChooseOriginalFrameOkBtn"):SetClientID(0)
	getglobal("DeveloperStoreItemSetFrame"):Hide();

end

function DeveloperStoreItemSetFrameCloseBtn_OnClick()
	getglobal("DeveloperStoreItemSetFrame"):Hide();
	UserClickPropNumber = 0;
	CurSelectPropValue = 10      
	CurSelectPropTag = 1         
	CurSelectPropCurrencyType = 1  
	getglobal("DeveloperChooseOriginalFrameOkBtn"):SetClientID(0);      	
end


--删除prop按钮
function DeveloperStoreItemSetFrameDelBtn_OnClick()
	if not IsSelectAddPropBtn  then
		-- local wdesc = AccountManager:getCurWorldDesc();
		-- local mapId = wdesc.worldid;
		-- local code = AccountManager:dev_mapstore_rm_iteminfo(AccountManager:getUin(), mapId, DeveloperPropList[UserClickPropNumber].ItemID)
		table.insert(DeleteDeveloperPropListTemp,DeveloperPropList[UserClickPropNumber].ItemID)
		table.remove(DeveloperPropList,UserClickPropNumber);

	end

	-- LoadDeveloperPropList()
	AdjustDeveloperStoreAuthorPropItem()
	UpdateDeveloperAuthorStoreProp()
	getglobal("DeveloperStoreItemSetFrame"):Hide();
	
	-- AdjustDeveloperStoreAuthorPropItem()
	-- UpdateDeveloperAuthorStoreProp()
end

function DeveloperAnalysisSpeedTemplateBar_OnValueChanged()
	local value = this:GetValue();
    local width = math.floor(31*(value/100))

    getglobal(this:GetName().."Pro"):ChangeTexUVWidth(width);
    getglobal(this:GetName().."Pro"):SetWidth(width);

    local valFont = getglobal(this:GetParent().."Val");


    local multiple = 1 +  string.format("%d", value);



	if multiple < 1 then
  		multiple = 1;
  	end

  	if multiple > 999 then
  		multiple = 999;
  	end


  	valFont:SetText(multiple);
	CurSelectPropValue = multiple;
  	-- InstructionValue = multiple * 10;
end

function DeveloperAnalysisSpeedTemplateLeftBtn_OnClick()
	local value = getglobal(this:GetParent() .. "Bar"):GetValue();
	local ratio = 1;
	
	value = value - ratio;
	getglobal(this:GetParent().."Bar"):SetValue(value);
end
function DeveloperAnalysisSpeedTemplateRightBtn_OnClick()
	local value = getglobal(this:GetParent() .. "Bar"):GetValue();
	local ratio = 1;
	value = value + ratio;
	getglobal(this:GetParent().."Bar"):SetValue(value);
end


local MoneyType = 2; --货币有几个
local ItemLable = 3; --标签有几个	

function MoneyTypeFrame_OnLoad()
	--货币选项
	local boxUI = "DeveloperStoreItemSetFrameMoneyTypeFrameMoneyTypeList";
	local planeUI = boxUI .. "Plane";
	local plane = getglobal(planeUI);
	local y = 20;
	getglobal("DeveloperStoreItemSetFrameMoneyTypeFrameTitle"):SetText("选择货币");
	getglobal("DeveloperStoreItemSetFrameMoneyTypeFrameTitle2"):SetText("请选择以下货币");
	for i = 1, MoneyType do --货币有几种
		local btnUI = boxUI .. "Btn" .. i;
		if not HasUIFrame(btnUI) then
			break;
		end

		local btn = getglobal(btnUI);
		local index = btn:GetClientID() or 0;
		btn:Show();
		if i == 1 then 
			getglobal(btnUI .. "Name"):SetText("迷你币");
			getglobal("DeveloperStoreItemSetFrameItemLableFrameItemLableListBtn1Checked"):Show();
		elseif i== 2 then
			getglobal(btnUI .. "Name"):SetText("迷你豆");
		end
		btn:SetPoint("top", planeUI, "top", 0, y);
		y = y + btn:GetHeight() + 15;
		getglobal(btnUI):Show();
	end 

	-- getglobal(planeUI):SetHeight(y);
end


function ItemLableFrame_OnLoad()
	--标签选项
	local boxUI = "DeveloperStoreItemSetFrameItemLableFrameItemLableList";
	local planeUI = boxUI .. "Plane";
	local plane = getglobal(planeUI);
	local y = 40;
	getglobal("DeveloperStoreItemSetFrameItemLableFrameTitle"):SetText("选择标签");
	getglobal("DeveloperStoreItemSetFrameItemLableFrameTitle2"):SetText("请选择以下标签");
	for i = 1, ItemLable do --标签有几种
		local btnUI = boxUI .. "Btn" .. i;
		if not HasUIFrame(btnUI) then
			break;
		end

		local btn = getglobal(btnUI);
		local index = btn:GetClientID() or 0;
		btn:Show();
		if i== 1 then
			getglobal(btnUI .. "Name"):SetText("无");
			getglobal("DeveloperStoreItemSetFrameMoneyTypeFrameMoneyTypeListBtn1Checked"):Show();
		elseif i == 2 then 
			getglobal(btnUI .. "Name"):SetText("热销");
		elseif i== 3 then
			getglobal(btnUI .. "Name"):SetText("新品");
		end
		btn:SetPoint("top", planeUI, "top", 0, y);
		y = y + btn:GetHeight() + 15;
		getglobal(btnUI):Show();
	end 

	-- getglobal(planeUI):SetHeight(y);

end

function MoneyTypeFrame_OnHide()
	isFirstClickMoneyLable = false;
end

function ItemLableFrame_OnHide()
	isFirstClickItemLable = false;
end

function MoneyTypeFrameCloseBtn_OnClick()
	getglobal("DeveloperStoreItemSetFrameMoneyTypeFrame"):Hide();
	isFirstClickMoneyLable = true;
end

function ItemLableFrameCloseBtn_OnClick()
	getglobal("DeveloperStoreItemSetFrameItemLableFrame"):Hide();
	isFirstClickItemLable = true;
end

function MoneyTypeFrameBtn_OnClick()
	getglobal("DeveloperStoreItemSetFrameMoneyTypeFrame"):Show();

	--没有点击增加商品按钮
	if isFirstClickMoneyLable then
		if not IsSelectAddPropBtn then 
			local currencyType = DeveloperPropList[UserClickPropNumber].CostType;
			print("23----------------",UserClickPropNumber," ",currencyType)
			if currencyType == 1 then
				getglobal("DeveloperStoreItemSetFrameMoneyTypeFrameMoneyTypeListBtn1Checked"):Show();
				getglobal("DeveloperStoreItemSetFrameMoneyTypeFrameMoneyTypeListBtn2Checked"):Hide();

			elseif currencyType == 2 then
				getglobal("DeveloperStoreItemSetFrameMoneyTypeFrameMoneyTypeListBtn1Checked"):Hide();
				getglobal("DeveloperStoreItemSetFrameMoneyTypeFrameMoneyTypeListBtn2Checked"):Show();
			end
		else
			CurSelectPropCurrencyType = 1;
			getglobal("DeveloperStoreItemSetFrameMoneyTypeFrameMoneyTypeListBtn1Checked"):Show();
			getglobal("DeveloperStoreItemSetFrameMoneyTypeFrameMoneyTypeListBtn2Checked"):Hide();
		end
	end
end

function ItemLableFrameBtn_OnClick()
	getglobal("DeveloperStoreItemSetFrameItemLableFrame"):Show();
	--没有点击增加商品按钮
	if isFirstClickItemLable then
		if not IsSelectAddPropBtn then 
			local tag = DeveloperPropList[UserClickPropNumber].Tag;
			for i=1,ItemLable do
				if i == tag then
					getglobal("DeveloperStoreItemSetFrameItemLableFrameItemLableListBtn"..i.."Checked"):Show();
				else
					getglobal("DeveloperStoreItemSetFrameItemLableFrameItemLableListBtn"..i.."Checked"):Hide();
				end
			end
		else
			CurSelectPropTag = 1;
			getglobal("DeveloperStoreItemSetFrameItemLableFrameItemLableListBtn1Checked"):Show();
			getglobal("DeveloperStoreItemSetFrameItemLableFrameItemLableListBtn2Checked"):Hide();
			getglobal("DeveloperStoreItemSetFrameItemLableFrameItemLableListBtn3Checked"):Hide();
		end
	end
end




function DeveloperStoreItemSetFrameSelectItemBtn_OnClick()
	getglobal("DeveloperChooseOriginalFrame"):Show();
end

function MoneyItemTypeBtn_OnClick()
	local btn = this:GetName();
	local name = btn .. "Name"
	local text = getglobal(name):GetText();

	local code, info, cfg = AccountManager:dev_developer_info(AccountManager:getUin())

	if string.find(btn,"MoneyTypeFrame") then --货币
		getglobal("DeveloperStoreItemSetFrameMoneyTypeName"):SetText(text);
		getglobal("DeveloperStoreItemSetFrameMoneyTypeFrame"):Hide();
		for i=1, MoneyType do
			local checked = "DeveloperStoreItemSetFrameMoneyTypeFrameMoneyTypeListBtn" .. i 
			if string.find(btn,checked) then
				getglobal(btn .. "Checked"):Show();

				if i == 1 then
					CurSelectPropCurrencyType = 1
					if code == ErrorCode.OK then
						getglobal("DeveloperStoreItemSetFrameValueBar"):SetMaxValue(cfg.LimitMapStoreItemMiniCoinPrice-1);
					end
				elseif i == 2 then
					CurSelectPropCurrencyType = 2 
					if code == ErrorCode.OK then
						getglobal("DeveloperStoreItemSetFrameValueBar"):SetMaxValue(cfg.LimitMapStoreItemMiniBeanPrice-1);
					end
				end				
			else 
				if not getglobal(checked .. "Checked"):IsShown() then

					getglobal(checked .. "Checked"):Hide();
				end
			end
		end
	end

	if string.find(btn,"ItemLableFrame") then --标签
		getglobal("DeveloperStoreItemSetFrameItemLableName"):SetText(text);
		getglobal("DeveloperStoreItemSetFrameItemLableFrame"):Hide();
		for i=1, ItemLable do
			local checked = "DeveloperStoreItemSetFrameItemLableFrameItemLableListBtn" .. i 
			if string.find(btn,checked) then
				getglobal(btn .. "Checked"):Show();
				CurSelectPropTag = i;    
			else 
				if not getglobal(checked .. "Checked"):IsShown() then
					getglobal(checked .. "Checked"):Hide();
				end
			end
		end
	end 
end


function updatePropLableAndCurrencyType()




end



---------------------------------------------------------选择游戏道具---------------------------------------------------
function DeveloperChooseOriginalFrame_OnLoad()
	for i=1, DeveloperMaxOriginalBlockNum/9 do
		for j=1, 9 do
			local index = (i-1)*9+j;
			local grid = getglobal("DeveloperOriginalGrid"..index);
			grid:SetPoint("topleft", "DeveloperOriginalGridBoxPlane", "topleft", (j-1)*84, (i-1)*84);
		end
	end
end

function DeveloperChooseOriginalFrame_OnShow()
	LoadDeveloperOriginalDef();
	DeveloperUpdateEditorOriginalBox(1);
	DeveloperSetChooseOriginalFrameTab(1)
	DeveloperUpdateUpDownStatus()
end



function LoadDeveloperOriginalDef()
	DeveloperOriginalInfo = {}

	local t_originalitem ={}

	local iNum = DefMgr:getItemNum();
    for i=1, iNum do
		local def = DefMgr:getItemDef(i-1);
		if def then
            if ModEditorMgr:getItemDefById(def.ID) then
                def = ModEditorMgr:getItemDefById(def.ID)
            end
            table.insert(t_originalitem, {Type=def.DropType, Def = def});
		end
    end

	local blockCount = 0;
	local itemCount = 0;
	for i = 1, ModMgr:getMapModCount() do
		local moddesc = ModMgr:getMapModDescByIndex(i-1);
		if moddesc.uuid == ModMgr:getMapDefaultModUUID() then
			local mod = ModMgr:getMapModByIndex(i-1);
			blockCount = blockCount + ModMgr:getGameModBlockCount(mod);
			itemCount = itemCount + ModMgr:getGameModItemCount(mod);
		end
	end

    -- iNum = ModMgr:getCustomItemCount();
    -- print("自定义全部Item",iNum)
	for i=1, itemCount do
		local itemDef = ModMgr:tryGetItemDefByIndex(i-1);
		local def = ModMgr:tryGetItemDef(itemDef.ID);

		if def and def.CopyID > 0 and def.Type ~= ITEM_TYPE_BLOCK then
            table.insert(t_originalitem, {Type=5, Def = def});
		end
	end




    --自定义全部方块
	for i=1, blockCount do
		local blockdef = ModMgr:tryGetBlockDefByIndex(i-1);
		local def = ModMgr:tryGetBlockDef(blockdef.ID)

		if def and def.CopyID > 0 then
            table.insert(t_originalitem, {Type=5, Def = def});
		end
	end
	num = #(t_originalitem);

	for i=1, num do
		local def = nil;
		local type;

		def = t_originalitem[i].Def;
		type = t_originalitem[i].Type; 

		if def and type > 0 then
			Log("LoadOriginalDef ID"..def.ID);
			local t = GetTableDeveloperItemType(type)
			if t == nil then
				table.insert(DeveloperOriginalInfo, {EditType=type, t={def}});
			else
				table.insert(t, def);
			end
		end
	end


	table.sort(DeveloperOriginalInfo, function(a, b) return a.EditType < b.EditType end);

	Log("DeveloperLoadOriginalDef");
   	var_dump(DeveloperOriginalInfo);
end

function DeveloperUpdateEditorOriginalBox(index) 
	CurSelectType = DeveloperOriginalInfo[index].EditType;
	if CheckedOBName then
		getglobal(CheckedOBName.."Checked"):Hide();
	end
	getglobal("DeveloperOriginalGridBox"):resetOffsetPos();

	local t = GetTableDeveloperItemType(CurSelectType);
	if t == nil then
		ShowGameTips(GetS(3758), 3);
		getglobal("DeveloperChooseOriginalFrame"):Hide();
		return;
	end

	local num = #(t);	
	for i=1, DeveloperMaxOriginalBlockNum do
		local grid = getglobal("DeveloperOriginalGrid"..i);
		if i <= num then
			grid:Show();
			local icon = getglobal(grid:GetName().."Icon");
			SetItemIcon(icon, t[i].ID);
			grid:SetClientID(t[i].ID);
		else
			grid:Hide()
		end
	end

	local height = 333+ math.ceil((num-36)/9)*84;
	if height < 333 then
		height = 333;
	end

	getglobal("DeveloperOriginalGridBoxPlane"):SetSize(755, height);
end

function GetTableDeveloperItemType(editType)
	for i=1, #(DeveloperOriginalInfo) do
		if editType == DeveloperOriginalInfo[i].EditType then
			return DeveloperOriginalInfo[i].t;
		end
	end

	return nil
end




function DeveloperItemSelectTabTemplate_OnClick()
	local tabindex = this:GetClientID();
	local btnName = this:GetName();
	local checked = getglobal(btnName.."Checked");

	

	if string.find(btnName, "DeveloperChooseOriginalFrameTabs") then
		DeveloperUpdateEditorOriginalBox(tabindex);
		local startIndex = getglobal("DeveloperChooseOriginalFrameTabs1"):GetClientID();
		DeveloperSetChooseOriginalFrameTab(startIndex);
	end
end

function DeveloperSetChooseOriginalFrameTab(startIndex)
	Log("DeveloperSetChooseOriginalFrameTab startIndex:"..startIndex);
	local num = #(DeveloperOriginalInfo);
    local cur_num = 0;
	for i=1, 8 do
		local index = startIndex+i-1;
		local tab = getglobal("DeveloperChooseOriginalFrameTabs"..i);
		local name = getglobal("DeveloperChooseOriginalFrameTabs"..i.."Name");
		tab:SetClientID(index);
		
		local normal 	= getglobal("DeveloperChooseOriginalFrameTabs"..i.."Normal");
		local checked 	= getglobal("DeveloperChooseOriginalFrameTabs"..i.."Checked");
		if DeveloperOriginalInfo[index] and DeveloperOriginalInfo[index].EditType == CurSelectType then
			normal:Hide();
			checked:Show();
		else
			normal:Show();
			checked:Hide();
		end

		if index <= num and cur_num < 4 then
            cur_num = cur_num + 1
			tab:Show();
			local editType = DeveloperOriginalInfo[index].EditType;
			name:SetText(GetS(t_SelectTypesId.item[editType]));

		else
			tab:Hide();

		end
	end
end



function DeveloperOriginalGridTemplate_OnClick()
	local id = this:GetClientID();
	print("-------------------------id---------",id)
	if CheckedOBName then
		getglobal(CheckedOBName.."Checked"):Hide();
	end
	
	CheckedOBName = this:GetName()
	getglobal(CheckedOBName.."Checked"):Show();



	getglobal('DeveloperChooseOriginalFrameOkBtn'):SetClientID(id);	--ClientID记录了选择的掉落物ID;
	local itemDef = ModEditorMgr:getItemDefById(id) or ModEditorMgr:getBlockItemDefById(id) or DefMgr:getItemDef(id);
	if itemDef then
		--弹出提示框
		print("itemDef.Name:",itemDef.Name)
		UpdateTipsFrame(itemDef.Name,0);
	end
end


function DeveloperChooseOriginalFrameOkBtn_OnClick()
	getglobal("DeveloperStoreItemSetFrameSelectItemBtnIcon"):Show();
	local id = getglobal("DeveloperChooseOriginalFrameOkBtn"):GetClientID();	--ClientID记录了选择的掉落物ID;
	if id == 0 then
		ShowGameTips(GetS(4880));
		return;
	end
	local def = ModEditorMgr:getItemDefById(id) or ModEditorMgr:getBlockItemDefById(id) or DefMgr:getItemDef(id);
	if not def then return end

	DeveloperCurSelectUICallBack(id);
---------------------------------------------------------------------------------------------------------

	-- local DeveloperPropAttrTemp = deep_copy_table(DeveloperPropAttr);
	-- DeveloperPropAttrTemp.ID = id;
	-- DeveloperPropAttrTemp.Desc = def.Desc;
	-- DeveloperPropAttrTemp.Cost =CurSelectPropValue;
	-- -- DeveloperPropAttrTemp.Num = def.Num;
	-- DeveloperPropList[UserClickPropNumber] = DeveloperPropAttrTemp;
	-- AdjustDeveloperStoreAuthorPropItem()
	-- UpdateDeveloperAuthorStoreProp()
---------------------------------------------------------------------------------------------------------

	getglobal("DeveloperChooseOriginalFrame"):Hide();
end


function DeveloperCurSelectUICallBack(val)
	print('OnCurEditorUICallBack',val, CurEditorUIName);
	if not CurEditorUIName then return end

	-- local index = getglobal(CurEditorUIName):GetParentFrame():GetClientID();
	-- local t;
	-- if CurEditorClass == 'actor' or CurEditorClass == 'item' or CurEditorClass == 'block' then	--LLDO:加上block
	-- 	t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
	-- else
	-- 	local tabName = "tab"..CurTabIndex;
	-- 	local attrType = "attrtype"..CurAttrTypeIndex;
	-- 	t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];
	-- end
	local def = DefMgr:getItemDef(val);
	local btnIdx = getglobal(CurEditorUIName):GetClientID();
	local icon = getglobal(CurEditorUIName.."Icon");
	local del = getglobal(CurEditorUIName.."Del");
	if del:IsShown() then
		
		del:Hide();
	end
	print("---------333--------",CurEditorUIName);
	SetItemIcon(icon, val);

	getglobal("DeveloperStoreItemSetFrameItemName"):SetText(def.Name)
	getglobal("DeveloperStoreItemSetFrameDescription"):SetText(def.Desc)

	-- t.CurVal[btnIdx] = val;
end

function DeveloperChooseOriginalFrame_OnHide()
	-- body
end


function DeveloperChooseOriginalFrameClose_OnClick()
	getglobal("DeveloperChooseOriginalFrame"):Hide();
end



function DeveloperChooseOriginalFrameUpBtn_OnClick()
	local startIndex = getglobal("DeveloperChooseOriginalFrameTabs1"):GetClientID() - 4;
	DeveloperSetChooseOriginalFrameTab(startIndex);
	DeveloperUpdateUpDownStatus();
end

function DeveloperChooseOriginalFrameDownBtn_OnClick()
	local startIndex = getglobal("DeveloperChooseOriginalFrameTabs1"):GetClientID() + 4;
	DeveloperSetChooseOriginalFrameTab(startIndex);
	DeveloperUpdateUpDownStatus();
end

function DeveloperUpdateUpDownStatus()
	local num = #(DeveloperOriginalInfo);
	local id = getglobal("DeveloperChooseOriginalFrameTabs1"):GetClientID();
	Log("DeveloperUpdateUpDownStatus id"..id);
	if id > 4 then
		getglobal("DeveloperChooseOriginalFrameTabsUpBtn"):Show();
	else
		getglobal("DeveloperChooseOriginalFrameTabsUpBtn"):Hide();
	end

	if (id+4) <= num then
		getglobal("DeveloperChooseOriginalFrameTabsDownBtn"):Show();
	else
		getglobal("DeveloperChooseOriginalFrameTabsDownBtn"):Hide();
	end 
end

function IsOuNumber(num)
    local num1,num2=math.modf(num/2)--返回整数和小数部分
    if(num2==0)then
        return true
    else
        return false
    end
end



function getFromOwid(fromid)
	return fromid%math.pow(2, 32)
end