local MAX_ACTION_CUT_NUM = 8

local MAX_ACTION_LIBRARY_NUM = 10

local currentSelectActionShortBan = 0         --当前选择的动作栏
local currentSelectActionLibrary = 0     --当前选择的动作库栏



--动作快捷栏表
local ActionShortCutTable = {
	-- Id = {100102,100103,100131,100133,100140,100155,100157,100158}
}

--动作表情库表
local ActionLibraryTable = {
	-- Id = {100102,100103,100131,100133,100140,100155,100157,100158,100157,100159,100162,100163}
}

-- local test = {}

local UserActionSetData= {1,2,3,4,5,6,7,8};

function CharacterActionFrame_OnLoad()

	local num = DefMgr:getPlayActDefNum();

	for i=1,num do
		table.insert(ActionLibraryTable,DefMgr:getPlayActDef(i));
	end




	for i=1,MAX_ACTION_CUT_NUM do
		local  shortAction = getglobal("ExpressionShortcut"..i);
		shortAction:SetPoint("left","CharacterActionFrame","left",(i-1)*67+68,-2)
		shortAction:SetSize(64,64);
	end
end






function CharacterActionFrame_OnShow()
	if ClientMgr:isPC() then

		for i=1,MAX_ACTION_CUT_NUM do
			local shortTagBkg = getglobal("ExpressionShortcut"..i.."TagBkg");
			local shortTagNum = getglobal("ExpressionShortcut"..i.."Num");
			local shortAction = getglobal("ExpressionShortcut"..i);
			local shortBan =getglobal("ExpressionShortcut"..i.."Ban")

			shortAction:SetPoint("left","CharacterActionFrame","left",(i-1)*57+58,-2)
			shortAction:SetSize(54,54);
			shortTagNum:Hide();
			shortTagBkg:Hide();
			shortBan:Hide();
		end

		local shortActionBkg1 = getglobal("CharacterActionFrameBkg1");
		shortActionBkg1:SetPoint("bottom","CharacterActionFrame","bottom",24,-7)
		shortActionBkg1:SetSize(460,62);
	else
		for i=1,MAX_ACTION_CUT_NUM do
			local shortTagBkg = getglobal("ExpressionShortcut"..i.."TagBkg");
			local shortTagNum = getglobal("ExpressionShortcut"..i.."Num");
			local shortAction = getglobal("ExpressionShortcut"..i);
			local shortBan =getglobal("ExpressionShortcut"..i.."Ban")

			shortAction:SetPoint("left","CharacterActionFrame","left",(i-1)*79+70,-2)
			shortAction:SetSize(71,71);
			shortTagNum:Hide();
			shortTagBkg:Hide();
			shortBan:Hide();
		end

		local shortActionBkg1 = getglobal("CharacterActionFrameBkg1");
		shortActionBkg1:SetPoint("bottom","CharacterActionFrame","bottom",24,-7)
		shortActionBkg1:SetSize(646,72);
		getglobal("CharacterActionFrameBkgTriangle"):SetPoint("top","CharacterActionFrame","top",-320,74);

	end


	for i=1,MAX_ACTION_CUT_NUM do
		getglobal("ExpressionShortcut"..i.."Check"):Hide();
	end

	--刷新数据
	loadActionBarData()
	updataActionBarData();


	displayActionBarHideViewUI();
	-- getglobal("PcGuideKeySightMode"):Hide();
end



function CharacterActionFrame_OnHide()
	currentSelectActionShortBan = 0;
	
	if CurMainPlayer:getCurToolID() == ITEM_COLORED_GUN or CurMainPlayer:getCurToolID() == ITEM_COLORED_EGG or CurMainPlayer:getCurToolID() == ITEM_COLORED_EGG_SMALL  then
		getglobal("GunMagazine"):Show();
	end
	for i=1,7 do
		if CurMainPlayer:getCurToolID() == 14999+i or CurMainPlayer:getCurToolID() == 12587 then
			getglobal("GunMagazine"):Show();
		end
	end
end

function CharacterActionFrameExpandActionBtn_OnClick()
	getglobal("ActionLibraryFrame"):Show();
end


function displayActionLibraryViewUI()
	getglobal("CharacterActionFrameBkgTriangle"):Hide();
	getglobal("CharacterActionFrameExpandActionBtn"):Hide();
	getglobal("CharacterActionFrameBkg"):Hide();
end

function displayActionBarHideViewUI()
	getglobal("CharacterActionFrameBkgTriangle"):Show();
	getglobal("CharacterActionFrameExpandActionBtn"):Show();
	getglobal("CharacterActionFrameBkg"):Show();

	getglobal("PcGuideKeySightMode"):Hide();
end






---------------------------------------------------动作表情库-----------------------------------------------------

local MAX_ACTION_NUM = 64;  --动作库格子最大数



function ActionLibraryFrame_OnLoad()

	if ClientMgr:isPC() then
		for i=1,MAX_ACTION_NUM/8 do
			for j=1,8 do
				local item = getglobal("ActionLibraryBoxItem"..((i-1)*8+j));
				-- local itemColor = getglobal("SignalParserBoxItem"..((i-1)*8+j).."Y");
				item:SetPoint("topleft", "ActionLibraryBoxPlane", "topleft", (j)*83-50, (i-1)*88+17);
				item:SetSize(73,73);
				-- item:Hide();
			end
		end
	else
		for i=1,MAX_ACTION_NUM/8 do
			for j=1,8 do
				local item = getglobal("ActionLibraryBoxItem"..((i-1)*8+j));
				-- local itemColor = getglobal("SignalParserBoxItem"..((i-1)*8+j).."Y");
				item:SetPoint("topleft", "ActionLibraryBoxPlane", "topleft", (j)*79-23, (i-1)*88+17);
				item:SetSize(71,71);
				-- item:Hide();
			end
		end
	end
end

function ActionLibraryFrame_OnShow()

	if ClientMgr:isPC() then
		for i=1,MAX_ACTION_CUT_NUM do
			local shortAction = getglobal("ExpressionShortcut"..i);
			local shortTagBkg = getglobal("ExpressionShortcut"..i.."TagBkg");
			local shortTagNum = getglobal("ExpressionShortcut"..i.."Num");
			local shortBan = getglobal("ExpressionShortcut"..i.."Ban")

			shortTagNum:Show();
			shortTagBkg:Show();
			shortAction:SetPoint("bottomleft","ActionLibraryFrameBkg","bottomleft",(i-1)*85+35,-20)
			shortAction:SetSize(73,73);
			shortTagNum:SetText("ctrl+"..i);
			shortBan:Hide();
		end

		--长条底纹
		local shortActionBkg1 = getglobal("CharacterActionFrameBkg1");
		shortActionBkg1:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
		shortActionBkg1:SetTexUV("juese_diban06.png");
		shortActionBkg1:SetPoint("bottomleft","ExpressionShortcut1","bottomleft",-10,4)
		shortActionBkg1:SetSize(690,74);
		getglobal("ActionLibraryBox"):SetSize(710,260);
		getglobal("ActionLibraryBox"):SetPoint("center","ActionLibraryFrameTopBkg2","center",0,0);	
		getglobal("ActionLibraryFrameTopCloseBtn"):SetPoint("topright","ActionLibraryFrameTop","topright",16,6);
	else
		for i=1,MAX_ACTION_CUT_NUM do
			local shortAction = getglobal("ExpressionShortcut"..i);
			local shortTagBkg = getglobal("ExpressionShortcut"..i.."TagBkg");
			local shortTagNum = getglobal("ExpressionShortcut"..i.."Num");
			local shortBan = getglobal("ExpressionShortcut"..i.."Ban")

			shortTagNum:Hide();
			shortTagBkg:Hide();
			-- shortAction:SetPoint("bottomleft","ActionLibraryFrame","bottomleft",(i-1)*70+35,-20)
			shortAction:SetPoint("bottomleft","ActionLibraryFrame","bottomleft",(i-1)*79+50,5)
			shortAction:SetSize(71,71);

		end


		--长条底纹
		local shortActionBkg1 = getglobal("CharacterActionFrameBkg1");
		shortActionBkg1:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
		shortActionBkg1:SetTexUV("juese_diban06.png");
		shortActionBkg1:SetPoint("bottomleft","ActionLibraryFrame","bottomleft",40,5);
		-- shortActionBkg1:SetSize(560,62)
		getglobal("ActionLibraryFrameTopBkg2"):SetPoint("top","ActionLibraryFrame","bottom",0,-370);
		getglobal("ActionLibraryBox"):SetPoint("top","ActionLibraryFrameTop","top",-15,74);
		-- getglobal("ActionLibraryBoxPlane"):SetPoint("top","ActionLibraryFrameTop","top",-100,200);
		getglobal("ActionLibraryBox"):SetSize(691,279);
		getglobal("ActionLibraryFrameTopCloseBtn"):SetPoint("topright","ActionLibraryFrameTop","topright",0,10);
		-- getglobal("ActionLibraryFrameTop"):SetPoint("topright","ActionLibraryFrameTop","topright",100,100);
	end


	-- SetItemIcon(getglobal("ExpressionShortcut1Icon"),)

	for i=1,#ActionLibraryTable do
		getglobal("ActionLibraryBoxItem"..i.."Check"):Hide();
	end
	--打勾
	for i=1,#ActionLibraryTable do
		getglobal("ActionLibraryBoxItem"..i.."Tick"):Hide();
	end

	for i=1,MAX_ACTION_CUT_NUM do
		for j=1,#ActionLibraryTable do
			local tick = getglobal("ActionLibraryBoxItem"..j.."Tick");
			-- if is_include(ActionLibraryTable[i].ID,ActionShortCutTable) then
			if ActionShortCutTable[i].ActID == ActionLibraryTable[j].ActID then
				tick:Show();
			end
		end
	end

	--刷新数据
	loadActionBarData()
	updataActionBarData();
	updataActionLibraryData();

	displayActionLibraryViewUI();
end



function ActionLibraryFrame_OnHide()
	getglobal("CharacterActionFrame"):Show();

	currentSelectActionLibrary = 0;
	
end

function CharacterActionFrame_OnUpdate()
	--临时方案
	if getglobal("CharacterActionFrame"):IsShown() then
		-- getglobal("PlayerExpBar"):Hide(); --星星
		getglobal("GunMagazine"):Hide(); --子弹
	end
end

function ActionLibraryBox_OnMouseDown()
	UIEndDrag("MousePickItem");
end

function ActionLibraryFrame_OnClick()
	if ClientMgr:isPC() then
		UIEndDrag("MousePickItem");
		if currentSelectActionLibrary > 0 then
			getglobal("ActionLibraryBoxItem"..currentSelectActionLibrary.."Check"):Hide();
			currentSelectActionLibrary = 0;
		end
	end
end


function loadActionBarData()
	local data = getkv("user_action_set");
	if data == nil then
		for i=1,MAX_ACTION_CUT_NUM do
			table.insert(ActionShortCutTable,DefMgr:getPlayActDef(i));
		end
	else
		for i=1,MAX_ACTION_CUT_NUM do
			table.insert(ActionShortCutTable,DefMgr:getPlayActDef(data[i]));
		end
	end
end

--更新动作栏数据
function updataActionBarData()
	for i=1,MAX_ACTION_CUT_NUM do

		local icon = getglobal("ExpressionShortcut"..i.."Icon")
		-- icon:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
		-- icon:SetTexUV(ActionShortCutTable[i].ActID);
		icon:SetTexture("ui/animact/"..ActionShortCutTable[i].icon..".png")

	end
end

--更新动作库数据
function updataActionLibraryData()
	for i=1,MAX_ACTION_NUM do

		local item = getglobal("ActionLibraryBoxItem"..i);
		if i<= #ActionLibraryTable then
			local icon = getglobal("ActionLibraryBoxItem"..i.."Icon")
			local check = getglobal("ActionLibraryBoxItem"..i.."Check")
			local tick = getglobal("ActionLibraryBoxItem"..i.."Tick")

			tick:SetSize(18,19)
			if ClientMgr:isPC() then
				check:SetSize(71,71);
			else
				check:SetSize(71,71);
			end
			-- icon:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml");
			-- icon:SetTexUV(ActionLibraryTable[i].ActID);
			icon:SetTexture("ui/animact/"..ActionLibraryTable[i].icon..".png")
		else
			item:Hide();
		end


	end
end


function ActionButtonTemplate_OnClick()
	local num = tonumber(string.sub(this:GetName(),21,-1));

	for i=1,#ActionLibraryTable do
		getglobal("ActionLibraryBoxItem"..i.."Check"):Hide();
	end
	getglobal("ActionLibraryBoxItem"..num.."Check"):Show();

	currentSelectActionLibrary = num;

	if ClientMgr:isPC() then
		local iconbtn = getglobal("MousePickItemIcon");
		-- iconbtn:SetSize(54,54)；
		iconbtn:SetTexture("ui/animact/"..ActionLibraryTable[num].icon..".png", true) 
		UIBeginDrag("MousePickItem", -40, -40);
	end

end


function ActionShortCutButtonTemplate_OnClick()
	local num = tonumber(string.sub(this:GetName(),19,-1));


	for i=1,MAX_ACTION_CUT_NUM do
		getglobal("ExpressionShortcut"..i.."Check"):Hide();
	end
	getglobal("ExpressionShortcut"..num.."Check"):Show();

	
	local beforeSelectActionShortBan = currentSelectActionShortBan;

	
	currentSelectActionShortBan = num;

	if currentSelectActionLibrary ~= 0 then

		if ClientMgr:isPC() then
			UIEndDrag("MousePickItem");
		end
		-- 如果有相同的
		for i=1,MAX_ACTION_CUT_NUM do
			if ActionLibraryTable[currentSelectActionLibrary].ActID == ActionShortCutTable[i].ActID then
				-- ShowGameTips("存在相同表情",3);
				swapAcyionFailure(i);
				return;
			end
		end

		ActionShortCutTable[num] = ActionLibraryTable[currentSelectActionLibrary];

		for i=1,MAX_ACTION_CUT_NUM do
			UserActionSetData[i] = ActionShortCutTable[i].ID;
		end

		--更新动作快捷栏
		updataActionBarData();
		swapActionSuccess();

		setkv("user_action_set",UserActionSetData);
		currentSelectActionLibrary = 0;
		currentSelectActionShortBan = 0;
		return;
	elseif beforeSelectActionShortBan ~= 0 and currentSelectActionShortBan ~= 0 and getglobal("ActionLibraryFrame"):IsShown() then
		--动作快捷栏互换位置
		local tempTable1 = ActionShortCutTable[currentSelectActionShortBan];
		local tempTable2 = ActionShortCutTable[beforeSelectActionShortBan];
		ActionShortCutTable[currentSelectActionShortBan] = tempTable2;
		ActionShortCutTable[beforeSelectActionShortBan] = tempTable1;

		updataActionBarData();

		if ClientMgr:isPC() then
			UIEndDrag("MousePickItem");
		end

		for i=1,MAX_ACTION_CUT_NUM do
			UserActionSetData[i] = ActionShortCutTable[i].ID;
		end

		setkv("user_action_set",UserActionSetData);
		beforeSelectActionShortBan = 0;
		currentSelectActionShortBan = 0;
	elseif not getglobal("ActionLibraryFrame"):IsShown() then
		--点击闪一下
		local shortCheck = getglobal("ExpressionShortcut"..currentSelectActionShortBan.."Check");
		shortCheck:Hide();
		threadpool:wait(0.1);
		shortCheck:Show();
		threadpool:wait(0.1);
		shortCheck:Hide();
		
	end
	if CurMainPlayer ~= nil and not getglobal("ActionLibraryFrame"):IsShown() then
		CurMainPlayer:playAct(ActionShortCutTable[num].ID);
		--统计表情使用次数
		statisticsGameEvent(10100, '%d', ActionShortCutTable[num].ActID,'%d',AccountManager:getMultiPlayer())
	end
	
end

function PlayActionExpression(n)
	if CurMainPlayer ~= nil then
		CurMainPlayer:playAct(ActionShortCutTable[n].ID);
		--统计表情使用次数
		statisticsGameEvent(10100, '%d', ActionShortCutTable[n].ActID,'%d',AccountManager:getMultiPlayer())
	end
	-- if getglobal("CharacterActionFrame"):IsShown() then
	-- 	--点击闪一下
	-- 	local shortCheck = getglobal("ExpressionShortcut"..n.."Check");
	-- 	-- shortCheck:Hide();
	-- 	-- threadpool:wait(0.1);
	-- 	shortCheck:Show();
	-- 	threadpool:wait(0.1);
	-- 	shortCheck:Hide();
	-- end
end




--替换动作成功
function swapActionSuccess()

	getglobal("ActionLibraryBoxItem"..currentSelectActionLibrary.."Check"):Hide();
	getglobal("ActionLibraryBoxItem"..currentSelectActionLibrary.."Tick"):Show();


	for i=1,#ActionLibraryTable do
		getglobal("ActionLibraryBoxItem"..i.."Tick"):Hide();
	end


	for i=1,MAX_ACTION_CUT_NUM do
		for j=1,#ActionLibraryTable do
			local tick = getglobal("ActionLibraryBoxItem"..j.."Tick");
			-- if is_include(ActionLibraryTable[i].ActID,ActionShortCutTable) then
			if ActionShortCutTable[i].ActID == ActionLibraryTable[j].ActID then
				tick:Show();
			end
		end
	end

	--闪烁两下
	local shortCheck = getglobal("ExpressionShortcut"..currentSelectActionShortBan.."Check");
	shortCheck:Hide();
	threadpool:wait(0.1);
	shortCheck:Show();
	threadpool:wait(0.1);
	shortCheck:Hide();
	threadpool:wait(0.1);
	shortCheck:Show();
	threadpool:wait(0.1);
	shortCheck:Hide();
end


--替换动作失败
function swapAcyionFailure(index)
	getglobal("ActionLibraryBoxItem"..currentSelectActionLibrary.."Check"):Hide();
	getglobal("ExpressionShortcut"..currentSelectActionShortBan.."Check"):Hide();

	local check = getglobal("ExpressionShortcut"..index.."Check")

    --闪烁两下
	check:Hide();
	threadpool:wait(0.1);
	check:Show();
	threadpool:wait(0.1);
	check:Hide();
	threadpool:wait(0.1);
	check:Show();
	threadpool:wait(0.1);
	check:Hide();

	currentSelectActionShortBan = 0;
	currentSelectActionLibrary = 0;

end





function ActionLibraryFrameTopCloseBtn_OnClick()
	
	getglobal("ActionLibraryFrame"):Hide();
	UIEndDrag("MousePickItem");

end


function is_include(value, tab)
    for k,v in ipairs(tab) do
      if v == value then
          return true
      end
    end
    return false
end

