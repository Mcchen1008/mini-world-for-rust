local Max_BaseAttr_Num = 6;
local Max_AdvancedAttr_Num = 28;
local CurEditorClass = "";
local CurrentEditDef;
local CurEditorIsCopied = false;
local ModelRelevantID = 0;
local SingleEditDesc = '';
local l_NameDisplay = false;
local l_DescDisplay = false;

local CurTabIndex = 1;
local CurAttrTypeIndex = 1;	
local Max_EditorUI = 30;
local CurEditorUIName = nil;

local Max_AILib = 5;
local Max_AILibBtn = 18;
local Max_SelAIBtn = 18;
local t_SelectedAI;
local t_CurSelectedFeature = {};
local CurEditFeatureParamIndex;
local CurEditFeatureIndex;
local CurEditFeatureItemData = {};
local MaxFeatureAiNum = 50;
local MaxFeatureAiParamNum = 10;

function Round(num, numDecimalPlaces)
  local mult = 10^(numDecimalPlaces or 0)
  return math.floor(num * mult + 0.5) / mult
end

function GetCurrentEditDef()
	return CurrentEditDef;
end

function Clamp(val, step, min, max)
	if val < min then
		if val+step > min then
			return min,true
		else
			return val, false;
		end
	elseif val > max then
		if val-step < max then
			return max,true
		else
			return val, false;
		end
	end

	return val, true;
end

function SetModelRelevantID(id)
	if CurEditorClass == 'block' then
		local editorIcon = getglobal("SingleEditorIcon");
		if not editorIcon:IsShown() then
			getglobal("NewSingleEditorFrameTab1FrameInfoSelModeBtn"):Hide();
			getglobal("NewSingleEditorFrameTab1FrameInfoReelectModeBtn"):Show();
			editorIcon:Show();
		end
		SetItemIcon(editorIcon, id);
	elseif CurEditorClass == 'actor' then
		DetachEditorView();
		local modelView = getglobal("EditorModelView");
		local body = UIActorBodyManager:getMonsterBody(id);
		body:attachUIModelView(modelView)
		if getglobal("NewSingleEditorFrameTab1FrameInfoSelModeBtn"):IsShown() then
			getglobal("NewSingleEditorFrameTab1FrameInfoSelModeBtn"):Hide();
			getglobal("NewSingleEditorFrameTab1FrameInfoReelectModeBtn"):Show();
		end
	elseif CurEditorClass == 'item' then
		local editorIcon = getglobal("SingleEditorIcon");
		if not editorIcon:IsShown() then
			getglobal("NewSingleEditorFrameTab1FrameInfoSelModeBtn"):Hide();
			getglobal("NewSingleEditorFrameTab1FrameInfoReelectModeBtn"):Show();
			editorIcon:Show();
		end
		SetItemIcon(editorIcon, id);
	end
	ModelRelevantID = id;
end

function NewSetModelRelevantID(id)
print("NewSetModelRelevantID", id)

	local modelView = getglobal("NewEditorModelView");
	local editorIcon = getglobal("NewSingleEditorIcon");

    modelView:Hide()
    editorIcon:Hide()

    if not id or id == 0 then
        return
    end
    
    local body = modelView:getActorbody();
	if body then
		body:detachUIModelView(modelView);
	end

	if CurEditorClass == 'block' then
		--LLDO:block
		SetItemIcon(editorIcon, id);
        editorIcon:Show();
	elseif CurEditorClass == 'actor' and CurrentEditDef.Model ~= "" then
		local clear = not getglobal("LobbyFrame"):IsShown();
		local body = UIActorBodyManager:getMonsterBody(id, clear);
		body:attachUIModelView(modelView);

        modelView:Show()
	elseif CurEditorClass == 'item' or CurEditorClass == 'craft' then
		SetItemIcon(editorIcon, id);

        editorIcon:Show()
	end

    print("NewSetModelRelevantID ModelRelevantID = ", ModelRelevantID)
end
---------------------------------------EditorSliderTemplate--------------------------------------------
function EditorSliderTemplateLeftBtn_OnClick()
	local value = getglobal(this:GetParent().."Bar"):GetValue();
	local index = this:GetParentFrame():GetClientID();
	local tabName = "tab"..CurTabIndex;
	local attrType = "attrtype"..CurAttrTypeIndex;
	local t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];

	value = value - t.Step;
	getglobal(this:GetParent().."Bar"):SetValue(value);
end

function EditorSliderTemplateBar_OnValueChanged()
	local value = this:GetValue();
	local ratio = (value-this:GetMinValue())/(this:GetMaxValue()-this:GetMinValue());

	if ratio > 1 then ratio = 1 end
	if ratio < 0 then ratio = 0 end
	local width   = math.floor(310*ratio)
	getglobal(this:GetName().."Pro"):ChangeTexUVWidth(width);
	getglobal(this:GetName().."Pro"):SetWidth(width);

	local index = this:GetParentFrame():GetClientID();
	local tabName = "tab"..CurTabIndex;
	local attrType = "attrtype"..CurAttrTypeIndex;
	local t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];


	if t.ValShowType then
		if t.ValShowType == 'One_Decimal' then
			value = string.format("%.1f", value);
		elseif t.ValShowType == 'Percent' then
			value = string.format("%d", math.ceil(value));
		end
	end

	t.CurVal = value;
	local valFont = getglobal(this:GetParent().."Val");
	local desc = getglobal(this:GetParent().."Desc");
	
	if t.ValShowType == 'Percent' then
		valFont:SetText(value.."%");
	else
		valFont:SetText(value);
	end
	
	if t.GetDesc then
		desc:SetText(t.GetDesc(tonumber(value)));
	end

	UpdateEditorIntroduct();
end

function EditorSliderTemplateRightBtn_OnClick()
	local value = getglobal(this:GetParent().."Bar"):GetValue();
	local index = this:GetParentFrame():GetClientID();
	local tabName = "tab"..CurTabIndex;
	local attrType = "attrtype"..CurAttrTypeIndex;
	local t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];

	value = value + t.Step;
	getglobal(this:GetParent().."Bar"):SetValue(value);
end

-------------------------------------------EditorSwitch---------------------------------------------------
function EditorSwitchOnClick(switchName, state)
	local switch = getglobal(switchName);
	
	local index = switch:GetParentFrame():GetClientID();
	
	if CurEditorClass == 'actor' or CurEditorClass == 'item' or CurEditorClass == 'furnace' or CurEditorClass == 'block' then	--LLDO:加上block
		t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
	else
		local tabName = "tab"..CurTabIndex;
		local attrType = "attrtype"..CurAttrTypeIndex;
		t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];
	end

	state = state == 1;
	t.CurVal = state;
	if t.Func then
		local type;
		if state then
			type = 'add';
		else
			type = 'remove';
		end
		
		t.Func(type);
	end

	UpdateEditorIntroduct();
end

----------------------------------------EditorSelectionTemplate-------------------------------------------
function EditorSelBtnTemplate_OnClick()
	CurEditorUIName = this:GetName();

	local index = this:GetParentFrame():GetClientID();
	local tabName = "tab"..CurTabIndex;
	local attrType = "attrtype"..CurAttrTypeIndex;
	local t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];

	if t.ENName then
		if t.ENName == 'DropItem' then
			SetChooseOriginalFrame('dropitem');
		elseif t.ENName == 'Model' and t.Def == 'ProjectileDef' then
			SetChooseOriginalFrame('projectilemodel');
		elseif t.ENName == 'ConsumeID' then
			SetChooseOriginalFrame('projectile');
		elseif t.ENName == 'BulletID' then
			SetChooseOriginalFrame('bullet');
		end
	end
end

function EditorSelBtnTemplateDel_OnClick()
	local index = this:GetParentFrame():GetParentFrame():GetClientID();
	local tabName = "tab"..CurTabIndex;
	local attrType = "attrtype"..CurAttrTypeIndex;
	local t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];

	local btnIdx = this:GetParentFrame():GetClientID();
	local icon = getglobal(this:GetParent().."Icon");
	icon:Hide();
	this:Hide();
	t.CurVal[btnIdx] = 0;
	UpdateEditorIntroduct();
end

----------------------------------------EditorOptionTemplate----------------------------------------------
function EditorOptionTemplateBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	local tabName = "tab"..CurTabIndex;
	local attrType = "attrtype"..CurAttrTypeIndex;
	local t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];
	
	CurEditorUIName = this:GetName();
	SetEditorOptionFrame(t.Options, GetS(t.Name_StringID), GetS(t.Desc_StringID));
end

-----------------------------------------EditorOptionFrame---------------------------------------------
--optionBtn:
local Max_SingleOption = 20;
function SetEditorOptionFrame(options, title, desc, Type)
	Log("SetEditorOptionFrame:");
	getglobal("EditorOptionFrameTitle"):SetText(title);
	getglobal("EditorOptionFrameDesc"):SetText(desc, 155, 100, 72);

	local num = #(options);
	for i=1, Max_SingleOption do
		local optionBtn = getglobal("EditorSingleOption"..i);
		if i <= num then
			optionBtn:Show();
			
			local nameTxt = "";
			if Type == "PlotConditionTask" then
				--LLTODO:前置条件->任务
				nameTxt = options[i].Name_String;
			else
				nameTxt = GetS(options[i].Name_StringID);
			end
			local name = getglobal("EditorSingleOption"..i.."Name");
			name:SetText(nameTxt);
			if options[i].Color then
				name:SetTextColor(options[i].Color.r, options[i].Color.g, options[i].Color.b);
			else
				name:SetTextColor(99, 72, 42);
			end
		else
			optionBtn:Hide();
		end
	end

	local height = num*69;
	if height < 350 then
		height = 350;
	end
	
	getglobal("EditorOptionBoxPlane"):SetHeight(height);

	getglobal("EditorOptionFrame"):Show();	
end

function SingleOptionBtnTemplate_OnClick()
	local id = this:GetClientID();

	if getglobal("NpcTalkTaskEditFrame"):IsShown() then
		--任务设置界面的选项条目选择
		NpcTask_SingleOptionItemClick(id);
	elseif getglobal("NpcTalkAnswerSetFrame"):IsShown() then
		--回答设置-触发功能
		NpcTalkSingleOptionItemClidk(id);
	else
		OnCurEditorUICallBack('clickoption', id);
	end

	--前置条件回调
	if getglobal("SingleEditorFrameBaseSetNPCPlot"):IsShown() then
		ConditionOptionCallbackUI();
	end

	getglobal("EditorOptionFrame"):Hide();
end

function EditorOptionFrameCloseBtn_OnClick()
	getglobal("EditorOptionFrame"):Hide();
end

function EditorOptionFrame_OnLoad()
	for i=1, Max_SingleOption do
		local op = getglobal("EditorSingleOption"..i);
		op:SetPoint("top", "EditorOptionBoxPlane", "top", 0, (i-1)*69)
	end
end

function EditorOptionFrame_OnShow()
	SetSingleEditorDealMsg(false)
end

function EditorOptionFrame_OnHide()
	SetSingleEditorDealMsg(true)
end
-----------------------------------------NewSingleEditorFrame-----------------------------------------------------
--selecttion:点击确认按钮后, 刷新UI.
function OnCurEditorUICallBack(type, val)
	print('OnCurEditorUICallBack', type, val, CurEditorUIName);
	if not CurEditorUIName then return end

	if type == 'dropitem' then		--选择掉落物回调
		local index = getglobal(CurEditorUIName):GetParentFrame():GetClientID();
		local t;
		if CurEditorClass == 'actor' or CurEditorClass == 'item' or CurEditorClass == 'block' then	--LLDO:加上block
			t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
		else
			local tabName = "tab"..CurTabIndex;
			local attrType = "attrtype"..CurAttrTypeIndex;
			t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];
		end

		local btnIdx = getglobal(CurEditorUIName):GetClientID();
		local icon = getglobal(CurEditorUIName.."Icon");
		local del = getglobal(CurEditorUIName.."Del");
		if not del:IsShown() then
			icon:Show();
			del:Show();
		end
		SetItemIcon(icon, val);

		t.CurVal[btnIdx] = val;
	elseif type == 'craftresult' then
		local index = getglobal(CurEditorUIName):GetClientID();
		local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];

		local icon = getglobal(CurEditorUIName.."Icon");
		local del = getglobal(CurEditorUIName.."Del");
		local name = getglobal(CurEditorUIName.."Name");
		if not del:IsShown() then
			icon:Show();
		end
		SetItemIcon(icon, val);
		local itemDef = ModEditorMgr:getItemDefById(val);
		if not itemDef then
			itemDef = DefMgr:getItemDef(val);
		end
		if itemDef then
			name:SetText(itemDef.Name)
			getglobal("SingleEditorFrameBaseSetCraftResultDesc"):SetText(itemDef.Desc);
		end
		t.CurVal.id = val;

		getglobal("NewSingleEditorIcon"):Show();
		SetItemIcon(getglobal("NewSingleEditorIcon"), val);
	elseif type == 'craftmaterial' then
		local index = getglobal(CurEditorUIName):GetClientID();
		local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];

		local btnIdx 	= getglobal(CurEditorUIName):GetClientUserData(0);
		local icon 		= getglobal(CurEditorUIName.."Icon");
		local del 		= getglobal(CurEditorUIName.."Del");
		local name 		= getglobal(CurEditorUIName.."Name");
		local numUI 	= getglobal(CurEditorUIName.."Num");
		if not del:IsShown() then
			icon:Show();
			del:Show();
			numUI:Show();
		end
		SetItemIcon(icon, val);

		local itemDef = ModEditorMgr:getItemDefById(val);
		if not itemDef then
			itemDef = DefMgr:getItemDef(val);
		end
		if itemDef then
			name:SetText(itemDef.Name)
		end

		getglobal(numUI:GetName().."Val"):SetText(t.Min);
		if t.CurVal[btnIdx] then
			t.CurVal[btnIdx].id = val;
			t.CurVal[btnIdx].num = t.Min;
		else
			t.CurVal[btnIdx] = {id=val, num=t.Min}
		end
	elseif type == 'furnacematerial' then
		local index = getglobal(CurEditorUIName):GetClientID();
		local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];

		local icon = getglobal(CurEditorUIName.."Icon");
		local del = getglobal(CurEditorUIName.."Del");
		local name = getglobal(CurEditorUIName.."Name");
		if not del:IsShown() then
			icon:Show();
		end
		SetItemIcon(icon, val);
		local itemDef = ModEditorMgr:getItemDefById(val);
		if not itemDef then
			itemDef = DefMgr:getItemDef(val);
		end
		if itemDef then
			name:SetText(itemDef.Name)
			getglobal("SingleEditorFrameBaseSetFurnaceMaterialDesc"):SetText(itemDef.Desc);
		end
		t.CurVal.id = val;

		getglobal("NewSingleEditorIcon"):Show();
		SetItemIcon(getglobal("NewSingleEditorIcon"), val);
	elseif type == 'furnaceresult' then
		local index = getglobal(CurEditorUIName):GetClientID();
		local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];

		local icon = getglobal(CurEditorUIName.."Icon");
		local del = getglobal(CurEditorUIName.."Del");
		local name = getglobal(CurEditorUIName.."Name");
		if not del:IsShown() then
			icon:Show();
			del:Show();
		end
		SetItemIcon(icon, val);
		local itemDef = ModEditorMgr:getItemDefById(val);
		if not itemDef then
			itemDef = DefMgr:getItemDef(val);
		end
		if itemDef then
			name:SetText(itemDef.Name)
			getglobal("SingleEditorFrameBaseSetFurnaceResultDesc"):SetText(itemDef.Desc);
		end
		t.CurVal.id = val;
	elseif type == 'projectilemodel' then
		local def = DefMgr:getProjectileDef(val);
		if def then
			local index = getglobal(CurEditorUIName):GetParentFrame():GetClientID();
			local tabName = "tab"..CurTabIndex;
			local attrType = "attrtype"..CurAttrTypeIndex;
			local t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];
		
			local btnIdx = getglobal(CurEditorUIName):GetClientID();
			local icon = getglobal(CurEditorUIName.."Icon");
			if not icon:IsShown() then
				icon:Show();
			end

			SetItemIcon(icon, val);
			t.CurVal[btnIdx] = val;
		end
	elseif type == 'projectile' or type == 'bullet' or type == 'atkbuff' then
		local index = getglobal(CurEditorUIName):GetParentFrame():GetClientID();

		local t;
		if CurEditorClass == 'actor' or CurEditorClass == 'item' or CurEditorClass == 'block'  then --LLDO:加上block
			t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
		else
			local tabName = "tab"..CurTabIndex;
			local attrType = "attrtype"..CurAttrTypeIndex;
			t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];
		end
	
		local btnIdx = getglobal(CurEditorUIName):GetClientID();
		local icon = getglobal(CurEditorUIName.."Icon");
		if not icon:IsShown() then
			icon:Show();
		end

		if type == 'atkbuff' then
			local buffDef = DefMgr:getBuffDef(val)
			if buffDef then
				icon:SetTexture("ui/bufficons/"..buffDef.IconName..".png", true);
			end
		else
			SetItemIcon(icon, val);
		end
		t.CurVal[btnIdx] = val;
	elseif type == 'clickoption' then	--点击选项回调
		local index = getglobal(CurEditorUIName):GetParentFrame():GetClientID();
		local t;
	
		if CurEditorClass == 'actor' or CurEditorClass == 'item' or CurEditorClass == 'craft' or CurEditorClass == 'block' or CurEditorClass == 'plot' then
			t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
		else
			local tabName = "tab"..CurTabIndex;
			local attrType = "attrtype"..CurAttrTypeIndex;
			t = new_modeditor.config[CurEditorClass][tabName][attrType].Attr[index];
		end

		local btnName = getglobal(CurEditorUIName.."Name");
		local desc = getglobal(getglobal(CurEditorUIName):GetParent().."Desc");

		btnName:SetText(GetS(t.Options[val].Name_StringID));
		if t.Options[val].Color then
			btnName:SetTextColor(t.Options[val].Color.r, t.Options[val].Color.g, t.Options[val].Color.b);
		else
			btnName:SetTextColor(99, 72, 42);
		end
		if t.Options[val].Desc_StringID then
			desc:SetText(GetS(t.Options[val].Desc_StringID), 98, 65, 48);
		else
			desc:SetText("", 98, 65, 48);
		end

		t.CurVal = t.Options[val].Val;
		if t.Func then
			t.Func(t.CurVal);
		end
		-- Log("clickoption:val = " .. val);
		-- var_dump(t);
	elseif type == 'multioptionok' then		--多选界面确定回调
		local index = getglobal(CurEditorUIName):GetParentFrame():GetClientID();
		local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];

		for i=1, #(t.CurVal) do
			if val[i] ~= nil and t.CurVal[i] ~= val[i] then
				t.CurVal[i] = val[i];
			end
		end

		print("kekeke multioptionok", t.CurVal);
		if t.Func then
			t.Func(t.CurVal);
		end
	elseif type == "actormodel" then
        local modelView = getglobal("NewEditorModelView");
		local body = modelView:getActorbody();
		if body then
			body:detachUIModelView(modelView);
		end

		local clear = not getglobal("LobbyFrame"):IsShown();

		local modVal = math.floor(val/10000);
		local modelVal = val - math.floor(val/10000) * 10000;
		local iconVal = modelVal;
		if modVal == 1 then --角色模型
			--body = UIActorBodyManager:getRoleBody(modelVal-1, clear);
			body = UIActorBodyManager:getPlayerBody(modelVal, 0, 0, clear, true, "");
		elseif modVal == 2 then --皮肤模型
			body = UIActorBodyManager:getSkinBody(modelVal, clear);
			local skinDef = DefMgr:getRoleSkinDef(modelVal);
			if skinDef then
				iconVal = skinDef.Head;
			end
		else
			body = UIActorBodyManager:getMonsterBody(modelVal, clear);
		end
		
		if body then
			body:attachUIModelView(modelView)                	
        	modelView:Show()            
			UpdateEditorModelScale();
		end

		local index = getglobal(CurEditorUIName):GetParentFrame():GetClientID();
		local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
		local icon = getglobal(CurEditorUIName.."Icon");
		if not icon:IsShown() then
			icon:Show();
		end
		icon:SetTexture("ui/roleicons/"..iconVal..".png", true);

		local btnIdx = getglobal(CurEditorUIName):GetClientID();
		t.CurVal[btnIdx] = tostring(val);
	elseif type == "itemmodel" then
		--[[local modelView = getglobal("NewEditorModelView");
		local body = modelView:getActorbody();
		if body then
			body:detachUIModelView(modelView);
		end

		local clear = not getglobal("LobbyFrame"):IsShown();
		body = UIActorBodyManager:getItemsBody(val, clear);
		body:attachUIModelView(modelView);
		modelView:setRotateAngle(90);
		getglobal("NewEditorModelView"):setRotateAngle(90);
		--UpdateEditorModelScale();]]

        NewSetModelRelevantID(val)

		local index = getglobal(CurEditorUIName):GetParentFrame():GetClientID();
		local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
		local icon = getglobal(CurEditorUIName.."Icon");
		Log("CurEditorUIName=" .. CurEditorUIName);
		if not icon:IsShown() then
			icon:Show();
		end
		SetItemIcon(icon, val);

		local btnIdx = getglobal(CurEditorUIName):GetClientID();
		t.CurVal[btnIdx] = tostring(val);
        ModelRelevantID = tonumber(val)
    elseif type == "blockmodel" then
    	--LLDO:block, 修改模型外观.
    	NewSetModelRelevantID(val);

    	--这里是修改本条控件的icon, 并将值写到lua配置表.
		local index = getglobal(CurEditorUIName):GetParentFrame():GetClientID();
		local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
		local icon = getglobal(CurEditorUIName.."Icon");
		Log("CurEditorUIName=" .. CurEditorUIName);
		if not icon:IsShown() then
			icon:Show();
		end
		SetItemIcon(icon, val);

		local btnIdx = getglobal(CurEditorUIName):GetClientID();
		t.CurVal[btnIdx] = tostring(val);
        ModelRelevantID = tonumber(val)
    elseif type == "PlotIcon" then		--剧情图标
    	Log("OnCurEditorUICallBack: PlotIcon:");
		local index = getglobal(CurEditorUIName):GetClientID();
		local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
		local icon = getglobal(CurEditorUIName.."Icon");
		local typeVal = math.floor(val/100000);
		local id = val - math.floor(val/100000) * 100000;
		local iconVal = modelVal;

		Log("val = " .. val .. ", id = " .. id .. ", typeVal = " .. typeVal);
		if typeVal == 1 then
			--生物
			t.CurVal.id = "mob_" .. id;
			icon:SetTexture("ui/roleicons/"..id..".png", true);
		elseif typeVal == 2 then
			--道具
			t.CurVal.id = "item_" .. id;
        	SetItemIcon(icon, id);
		end
	elseif type == "PlotInteractID" then	--剧情触发目标
		Log("OnCurEditorUICallBack: PlotInteractID: val = " .. val);
		local index = getglobal(CurEditorUIName):GetClientID();
		local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
		local icon = getglobal(CurEditorUIName.."Icon");
		local del = getglobal(CurEditorUIName.."Del");
		local id = val;

		t.CurVal.id = id;
		local def = ModEditorMgr:getMonsterDefById(id) or DefMgr:getMonsterDef(id);
		if def then
			del:Show();
			icon:Show();
			icon:SetTexture("ui/roleicons/".. def.Icon ..".png", true);
		end
	elseif type == "PlotItemID" then	--剧情触发目标
		Log("OnCurEditorUICallBack: PlotItemID: val = " .. val);
		local index = getglobal(CurEditorUIName):GetClientID();
		local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
		local icon = getglobal(CurEditorUIName.."Icon");
		local id = val;

		t.CurVal.id = id;
		SetItemIcon(icon, id);
	end

	UpdateEditorIntroduct();
end

function InitNewSingleEditorTab()
	CurTabIndex = 1;
	local t = new_modeditor.config[CurEditorClass];
	for i=1, 3 do
		local key = "tab"..i;
		local btn = getglobal("NewSingleEditorFrameTabBtn"..i);
		if t[key] then
			btn:Show();
			getglobal(btn:GetName().."Name"):SetText(GetS(t[key].Name_StringID));
		else
			btn:Hide();
		end
	end
	UpdateNewSingleEditorTabState(1);
end

function UpdateNewSingleEditorTabState(index)
	for i=1, 3 do
		local bkg = getglobal("NewSingleEditorFrameTabBtn"..i.."Bkg");
		local name = getglobal("NewSingleEditorFrameTabBtn"..i.."Name");

		if i == index then
			bkg:Show();
			name:SetTextColor(102, 76, 43);
		else
			bkg:Hide();
			name:SetTextColor(156, 126, 89);
		end
	end

	CurTabIndex = index;
	if CurTabIndex == 1 then
		getglobal("NewSingleEditorFrameTab1Frame"):Show();
	else
		getglobal("NewSingleEditorFrameTab1Frame"):Hide();
	end
end

function InitNewSingleEditorAttrType()
	CurAttrTypeIndex = 1;
	if CurEditorClass == 'actor' then
		getglobal("NewSingleEditorFrameTab1Frame"):Show();
	end
	local t = new_modeditor.config[CurEditorClass].tab1;
	for i=1, 2 do
		local key = "attrtype"..i;
		local btn = getglobal("NewSingleEditorFrameTab1FrameSetAttrType"..i);
		if t[key] then
			btn:Show();
			getglobal(btn:GetName().."Name"):SetText(GetS(t[key].Name_StringID));
		else
			btn:Hide();
		end
	end
	UpdateNewSingleEditorAttrTypeState();
end

function UpdateNewSingleEditorAttrTypeState()
	for i=1, 2 do
		local bkg = getglobal("NewSingleEditorFrameTab1FrameSetAttrType"..i.."Bkg");
		local check = getglobal("NewSingleEditorFrameTab1FrameSetAttrType"..i.."Checked");
		local name = getglobal("NewSingleEditorFrameTab1FrameSetAttrType"..i.."Name");

		if i == CurAttrTypeIndex then
			bkg:Hide();
			check:Show();
			name:SetTextColor(108, 75, 59);
		else
			bkg:Show();
			check:Hide();
			name:SetTextColor(179, 147, 105);
		end
	end
end

function NewSingleEditInfotNameEdit_OnTabPressed()
	SetCurEditBox("NewSingleEditorFrameTab1FrameInfoDescEdit");
end

function NewSingleEditInfoDescEdit_OnFocusLost()
	local text = this:GetText();
	this:SetText("");
	SingleEditDesc = text;
	getglobal("NewSingleEditorFrameTab1FrameInfoDescTip"):Show();
	if text == "" then
		getglobal("NewSingleEditorFrameTab1FrameInfoDescTip"):SetText(GetS(3959), 130, 113, 92);
	else
		getglobal("NewSingleEditorFrameTab1FrameInfoDescTip"):SetText(text, 130, 113, 92);
	end
end

function NewSingleEditInfoDescEdit_OnFocusGained()
	this:Show();
	this:SetText(SingleEditDesc);
	getglobal("NewSingleEditorFrameTab1FrameInfoDescTip"):Hide();
end

function NewSingleEditInfoDescEdit_OnTabPressed()
	SetCurEditBox("NewSingleEditorFrameTab1FrameInfoNameEdit");
end

function InitNewSingleEditorBaseInfo()
	if CurrentEditDef == nil then return end
	SingleEditDesc = CurrentEditDef.Desc;
	if SingleEditDesc == "" then
		getglobal("NewSingleEditorFrameTab1FrameInfoDescTip"):SetText(GetS(3959), 130, 113, 92);
	else
		getglobal("NewSingleEditorFrameTab1FrameInfoDescTip"):SetText(SingleEditDesc, 130, 113, 92);
	end	
	getglobal("NewSingleEditorFrameTab1FrameInfoNameEdit"):SetText(CurrentEditDef.Name);
	
	local modelView = getglobal("EditorModelView");
	local editorIcon = getglobal("SingleEditorIcon");
	
	if CurEditorClass == 'block' then		
		getglobal("NewSingleEditorFrameTab1FrameInfoSelModeBtn"):Hide();
		getglobal("NewSingleEditorFrameTab1FrameInfoReelectModeBtn"):Show()
			
		modelView:Hide();
		editorIcon:Show();
		
		SetItemIcon(editorIcon, CurrentEditDef.ID);

		local itemDef = ModEditorMgr:getBlockItemDefById(CurrentEditDef.ID)
		if itemDef == nil then
			itemDef = ModEditorMgr:getItemDefById(CurrentEditDef.ID)
		end
		if itemDef == nil then
			itemDef = DefMgr:getItemDef(CurrentEditDef.ID)
		end
		
		getglobal("NewSingleEditorFrameTab1FrameInfoNameEdit"):SetText(itemDef.Name);
		if itemDef.Desc == "" then
			getglobal("NewSingleEditorFrameTab1FrameInfoDescTip"):SetText(GetS(3959), 130, 113, 92);
		else
			getglobal("NewSingleEditorFrameTab1FrameInfoDescTip"):SetText(itemDef.Desc, 130, 113, 92);
			SingleEditDesc = itemDef.Desc
		end
	elseif CurEditorClass == 'actor' then
		editorIcon:Hide();
		modelView:Show();
		if CurrentEditDef.ID == 4000 then		--默认
			getglobal("NewSingleEditorFrameTab1FrameInfoSelModeBtn"):Show();
			getglobal("NewSingleEditorFrameTab1FrameInfoReelectModeBtn"):Hide();
		else
			getglobal("NewSingleEditorFrameTab1FrameInfoSelModeBtn"):Hide();
			getglobal("NewSingleEditorFrameTab1FrameInfoReelectModeBtn"):Show();
	
			local body = UIActorBodyManager:getMonsterBody(CurrentEditDef.ID);
			body:attachUIModelView(modelView);
		 	if string.len(CurrentEditDef.Texture) > 1 and string.find(CurrentEditDef.Texture, "%$") ~= nil then
		    	local path = ModEditorMgr:getCurrentEditModPath().."/resource/textures/entity/" ..string.sub( CurrentEditDef.Texture,2, -1)..".png";
			 	body:setCustomDiffuseTexture(path);
		    end 
		end
	elseif CurEditorClass == 'item' then
		modelView:Hide();
		if CurrentEditDef.ID == 10100 then		--默认
			getglobal("NewSingleEditorFrameTab1FrameInfoSelModeBtn"):Show();
			getglobal("NewSingleEditorFrameTab1FrameInfoReelectModeBtn"):Hide();
			editorIcon:Hide();
		else
			getglobal("NewSingleEditorFrameTab1FrameInfoSelModeBtn"):Hide();
			getglobal("NewSingleEditorFrameTab1FrameInfoReelectModeBtn"):Show()

			editorIcon:Show();
			SetItemIcon(editorIcon, CurrentEditDef.ID);
		end
	end
end

function InitItemTypeConfig()
	print('InitItemTypeConfig', CurEditorIsCopied, CurrentEditDef.CopyID)
	--[[
	local t_Key = {"IsDefTool", "IsDefProjectile", "IsDefFood", "IsDefGun"}
	for i=1, #(t_Key) do
		local key = t_Key[i];
		local lineKey = key.."Line";

		local t = new_modeditor.GetTableToENName(new_modeditor.config.item.tab1.attrtype1.Attr, key);
		local tLine = new_modeditor.GetTableToENName(new_modeditor.config.item.tab1.attrtype1.Attr, lineKey);
		if t then
			t.NotShow = (not CurEditorIsCopied and CurrentEditDef.CopyID <= 0);	--非新增的
			if tLine then
				tLine.NotShow = t.NotShow;
			end
		end
	end
	
	--工具
	local t = new_modeditor.GetTableToENName(new_modeditor.config.item.tab1.attrtype1.Attr, "IsDefTool");
	local tLine = new_modeditor.GetTableToENName(new_modeditor.config.item.tab1.attrtype1.Attr, "IsDefToolLine");
	if t then
		t.NotShow = (not CurEditorIsCopied and CurrentEditDef.CopyID <= 0);	--非新增的道具
		if tLine then
			tLine.NotShow = t.NotShow;
		end
	end
	--投射物
	t = new_modeditor.GetTableToENName(new_modeditor.config.item.tab1.attrtype1.Attr, "IsDefProjectile");
	tLine = new_modeditor.GetTableToENName(new_modeditor.config.item.tab1.attrtype1.Attr, "IsDefProjectileLine");
	if t then
		t.NotShow = (not CurEditorIsCopied and CurrentEditDef.CopyID <= 0);
		if tLine then
			tLine.NotShow = t.NotShow;
		end
	end
	--食物
	t = new_modeditor.GetTableToENName(new_modeditor.config.item.tab1.attrtype1.Attr, "IsDefFood");
	if t then
		t.NotShow = (not CurEditorIsCopied and CurrentEditDef.CopyID <= 0);
	end
	--枪
	t = new_modeditor.GetTableToENName(new_modeditor.config.item.tab1.attrtype1.Attr, "IsDefGun");
	if t then
		t.NotShow = (not CurEditorIsCopied and CurrentEditDef.CopyID <= 0);
	end
	]]
end

--class 1 -block 2 -actor 3 -item
function SetNewSingleEditorFrame(class, def, isCopy)
	ModelRelevantID = 0;
	CurrentEditDef = def;
	CurEditorIsCopied = isCopy;
	CurEditorClass = class;
    GetFeatureTable().TempForeignIds = {}

	if CurEditorIsCopied then
		CurrentEditDef.EnglishName = os.time();
		getglobal("NewSingleEditorFrameTips"):Show();
		if class == 'block' then
		elseif class == 'actor' then
			getglobal("NewSingleEditorFrameTips"):SetText( GetS(3679) );
		elseif class == 'item' then
			getglobal("NewSingleEditorFrameTips"):SetText( GetS(4548) );
		end
	else
		getglobal("NewSingleEditorFrameTips"):Hide();
	end
	if class == 'block' then
	elseif class == 'actor' then
	elseif class == 'item' then
		InitItemTypeConfig();
	end

	InitNewSingleEditorTab();
	InitNewSingleEditorAttrType();
	InitNewSingleEditorBaseInfo();
	if class == 'block' then
		getglobal("NewSingleEditorFrameTitle"):SetText(GetS(3973, GetS(3931)), 255, 245, 245);
		getglobal("NewSingleEditorFrameTab1FrameInfoIntroductBtn"):Hide();		
	elseif class == 'actor' then
		getglobal("NewSingleEditorFrameTitle"):SetText(GetS(3973, GetS(3932)), 255, 245, 245);
		getglobal("NewSingleEditorFrameTab1FrameInfoIntroductBtn"):Show();
	elseif class == 'item' then
		getglobal("NewSingleEditorFrameTitle"):SetText(GetS(3973, GetS(3933)), 255, 245, 245);
		getglobal("NewSingleEditorFrameTab1FrameInfoIntroductBtn"):Hide();
	end

	new_modeditor.Init(class, CurrentEditDef);
	SetModBoxsDeals(false);
	UpdateNewSingleEditorAttr();
	getglobal("NewSingleEditBox"):resetOffsetPos();
	getglobal("NewSingleEditorFrame"):Show();
end

function SetSingleEditorDealMsg(state)
	getglobal("NewSingleEditBox"):setDealMsg(state);
	getglobal("SingleEditorAttrBox"):setDealMsg(state);
end

function UpdateEditorIntroduct()
	if not getglobal("NewSingleEditorFrameTab1FrameInfoIntroduct"):IsShown() then return end

	local text = "";
	local nameColor = "#c00ff00";
	if CurEditorClass == 'actor' then
		--名称
		text = nameColor..GetS(961)..":#n "..getglobal("NewSingleEditorFrameTab1FrameInfoNameEdit"):GetText().."\n";
		--属性
		for i=1, 2 do
			local attrTypeKey = "attrtype"..i;
			local t = new_modeditor.config[CurEditorClass].tab1[attrTypeKey];
			if t then
				t = t.Attr;
				for j=1, #(t) do
					if not t[j].CanShow or t[j].CanShow(CurrentEditDef) then
						if t[j].Options then
							local options = t[j].GetOption(t[j].CurVal, t[j].Options);
							if options then
								text = text..nameColor..GetS(t[j].Name_StringID)..":#n "..GetS(options.Name_StringID).."\n";
							end
						elseif t[j].JsonName then
							text = text..nameColor..GetS(t[j].Name_StringID)..":#n "..t[j].CurVal.."\n"
						elseif t[j].Boxes then
							text = text..nameColor..GetS(t[j].Name_StringID)..":#n "
							for k=1, #(t[j].Boxes) do
								if t[j].Def then
									if t[j].Def == 'ItemDef' then
										local itemDef = DefMgr:getItemDef(t[j].CurVal[k]);
										if itemDef then
											text = text..itemDef.Name.." ";
										end
									end
								else
									text = text..t[j].CurVal[k].." ";
								end
							end	
							text = text.."\n";
						end
					end
				end
			end
		end
		--[[
		--技能
		text = text..nameColor..GetS(3645)..":#n ";
		--SkillAI
		for i=1, #(t_SelectedAI.Skill) do
			local aiDef = DefMgr:getAIDef(t_SelectedAI.Skill[i]);
			if aiDef then
				text = text..aiDef.Name.." ";
			end
		end
		text = text.."\n";
		--特性
		text = text..nameColor..GetS(3646)..":#n ";
		--FeatureAI
		for i=1, #(t_SelectedAI.Feature) do
			local aiDef = DefMgr:getAIDef(t_SelectedAI.Feature[i]);
			if aiDef then
				text = text..aiDef.Name.." ";
			end
		end
		]]
	end

	getglobal("NewSingleEditorFrameTab1FrameInfoIntroductContent"):SetText(text, 255, 253, 233);
end

function SingleEditorSave(editDef)
	local t_info = { mod_desc={}, property={}, foreign_ids={}};
	local name = getglobal("NewSingleEditorFrameTab1FrameInfoNameEdit"):GetText();
	t_info.property["name"] = name;
	editDef.Name = name;

	if CurEditorClass == 'item' then
		t_info.property["describe"] = SingleEditDesc;
	else
		t_info.property["desc"] = SingleEditDesc;
	end
	editDef.Desc = SingleEditDesc;

    t_info.property["id"] = editDef.ID;
	if CurEditorIsCopied or editDef.CopyID > 0 then
		t_info.property["copyid"] = editDef.CopyID;
	end

    -- 插件描述信息
    if string.len(editDef.ModDescInfo.version) == 0 then
        t_info.mod_desc["version"] = ModMgr:getCurUserModVersion()
    else
        t_info.mod_desc["version"] = editDef.ModDescInfo.version
    end
    if string.len(editDef.ModDescInfo.author) == 0 then
        t_info.mod_desc["author"] = AccountManager:getUin()
    else
        t_info.mod_desc["author"] = editDef.ModDescInfo.author
    end
    if string.len(editDef.ModDescInfo.uuid) == 0 then
        t_info.mod_desc["uuid"] = ModEditorMgr:getCurrentEditModDesc().uuid
    else
        t_info.mod_desc["uuid"] = editDef.ModDescInfo.uuid
    end
    if string.len(editDef.ModDescInfo.filename) == 0 then
        t_info.mod_desc["filename"] = CurrentEditDef.EnglishName
    else
        t_info.mod_desc["filename"] = editDef.ModDescInfo.filename
    end

	if CurEditorClass == 'actor' then
		--icon
		if ModelRelevantID > 0 then
			editDef.Icon = tostring(ModelRelevantID);
			t_info.property["icon"] = tostring(ModelRelevantID);
		elseif CurrentEditDef.Icon and CurrentEditDef.Icon ~= "" then
			editDef.Icon = CurrentEditDef.Icon;
			t_info.property["icon"] = CurrentEditDef.Icon;
		elseif CurEditorIsCopied then
			editDef.Icon = tostring(CurrentEditDef.ID);
			t_info.property["icon"] = tostring(CurrentEditDef.ID);
		end
		--model
		if ModelRelevantID > 0 then
			local monsterDef = DefMgr:getMonsterDef(ModelRelevantID);
			if monsterDef then
				editDef.Model = monsterDef.Model;
				t_info.property["model"] = monsterDef.Model;
			end
		elseif CurrentEditDef.CopyID > 0 then
			editDef.Model = CurrentEditDef.Model;
			t_info.property["model"] = CurrentEditDef.Model;
		end
		--AI	
		local t_AI = GetEditAIInfo();
		if #(t_AI) > 0 then
			t_info.set_ai = t_AI;
		end

	elseif CurEditorClass == 'item' then
		--icon
		if ModelRelevantID > 0 then
			editDef.Icon = "*"..ModelRelevantID;
			t_info.property["icon"] = "*"..ModelRelevantID;
		elseif CurrentEditDef.Icon and CurrentEditDef.Icon ~= "" and string.find(CurrentEditDef.Icon, "%*") then
			editDef.Icon = CurrentEditDef.Icon;
			t_info.property["icon"] = CurrentEditDef.Icon;
		elseif CurEditorIsCopied then
			editDef.Icon = "*"..CurrentEditDef.ID;
			t_info.property["icon"] = "*"..CurrentEditDef.ID;
		end
		--model
		if ModelRelevantID > 0 then
			editDef.Model = "*"..ModelRelevantID;
			t_info.property["model"] = "*"..ModelRelevantID;
		elseif CurrentEditDef.Model and CurrentEditDef.Model ~= "" and string.find(CurrentEditDef.Model, "%*") then
			editDef.Model = CurrentEditDef.Model;
			t_info.property["model"] = CurrentEditDef.Model;
		elseif CurEditorIsCopied then
			editDef.Model = "*"..CurrentEditDef.ID;
			t_info.property["model"] = "*"..CurrentEditDef.ID;
		end
	end

	for i=1, 2 do
		local attrTypeKey = "attrtype"..i;
		local t = new_modeditor.config[CurEditorClass].tab1[attrTypeKey];
		if t then
			t = t.Attr;
			for j=1, #(t) do
				if t[j].AddDef and t[j].CurVal then
					t[j].AddDef(t[j].CurVal, editDef.ID, editDef.CopyID);
				end

				if t[j].Save then
					t[j].Save(t[j], editDef, t_info.property);
				elseif t[j].ENName and t[j].JsonName then
					editDef[t[j].ENName] = t[j].CurVal;
					t_info.property[t[j].JsonName] = tonumber(t[j].CurVal) or t[j].CurVal;
				end
			end
		end
	end

    -- 保存外部ID
	if CurEditorClass == 'actor' then
        --保存特性AI的外部ID
        for i=1,#(GetFeatureTable().TempForeignIds) do
            ModEditorMgr:setActorForeignId(editDef, TempForeignIds[i].id, TempForeignIds[i].key)
        end
        t_info.foreign_ids = loadstring("return "..ModEditorMgr:getActorForeignIds(editDef))()
    elseif CurEditorClass == 'item' then
        t_info.foreign_ids = loadstring("return "..ModEditorMgr:getItemForeignIds(editDef))()
    end

	local dataStr = JSON:encode(t_info);

	print("kekeke NewGetEditorInfo dataStr", dataStr);
	return dataStr;
end

-- 针对block的特殊性函数（一部分属性保存在block结构体中，一部分属性保存在item中）
function SingleEditorSaveBlockExtend(blockDef, itemDef)
	local t_info_block = { property={} };
	local t_info_item = { property={} };
	local name = getglobal("NewSingleEditorFrameTab1FrameInfoNameEdit"):GetText();
	
	t_info_item.property["name"] = name;
	t_info_item.property["describe"] = SingleEditDesc;
	t_info_item.property["desc"] = SingleEditDesc;
	itemDef.Name = name;
	itemDef.Desc = SingleEditDesc;

	if CurEditorIsCopied then
		local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID
		local itemDefSrc = ModEditorMgr:getItemDefById(CurrentEditDef.ID)
		blockDef.CopyID = id
		blockDef.ItemID = itemDef.ID
		itemDef.CopyID = id
	end
	t_info_block.property["english_name"] = CurrentEditDef.EnglishName

	if blockDef.CopyID > 0 then
		t_info_block.property["copyid"] = blockDef.CopyID
		t_info_item.property["copyid"] =  blockDef.CopyID
	else
		t_info_block.property["id"] = blockDef.ID
		t_info_item.property["id"] = itemDef.ID
	end
	
	--icon
	if ModelRelevantID > 0 then
		itemDef.Icon = "*"..ModelRelevantID;
		t_info_item.property["icon"] = "*"..ModelRelevantID;
	elseif CurrentEditDef.Icon and CurrentEditDef.Icon ~= "" and string.find(CurrentEditDef.Icon, "%*") then
		itemDef.Icon = CurrentEditDef.Icon;
		t_info_item.property["icon"] = CurrentEditDef.Icon;
	elseif CurEditorIsCopied then
		local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID
		local itemDefSrc = ModEditorMgr:getBlockItemDefById(CurrentEditDef.ID)
		if itemDefSrc == nil then
			itemDefSrc = ModEditorMgr:getItemDefById(CurrentEditDef.ID)
		end
		if itemDefSrc == nil then
			itemDefSrc = DefMgr:getItemDef(CurrentEditDef.ID)
		end
		if itemDefSrc and itemDefSrc.Icon ~= "" then
			itemDef.Icon = itemDefSrc.Icon;
			t_info_item.property["icon"] = itemDefSrc.Icon;
		else
			itemDef.Icon = "*"..id;
			t_info_item.property["icon"] = "*"..id;
		end
	else
		t_info_item.property["icon"] = itemDef.Icon;
	end
	--model
	if ModelRelevantID > 0 then
		itemDef.Model = "*"..ModelRelevantID;
		t_info_item.property["model"] = "*"..ModelRelevantID;
	elseif CurrentEditDef.Model and CurrentEditDef.Model ~= "" and string.find(CurrentEditDef.Model, "%*") then
		itemDef.Model = CurrentEditDef.Model;
		t_info_item.property["model"] = CurrentEditDef.Model;
	elseif CurEditorIsCopied then
		local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID
		local itemDefSrc = ModEditorMgr:getBlockItemDefById(CurrentEditDef.ID)
		if itemDefSrc == nil then
			itemDefSrc = ModEditorMgr:getItemDefById(CurrentEditDef.ID)
		end
		if itemDefSrc == nil then
			itemDefSrc = DefMgr:getItemDef(CurrentEditDef.ID)
		end
		if itemDefSrc and itemDefSrc.Icon ~= "" then
			itemDef.Model = itemDefSrc.Model;
			t_info_item.property["model"] = itemDefSrc.Model;
		else
			itemDef.Model = "*"..id;
			t_info_item.property["model"] = "*"..id;
		end
	else
		t_info_item.property["model"] = itemDef.Model;
	end
		

	for i=1, 2 do
		local attrTypeKey = "attrtype"..i;
		local t = new_modeditor.config[CurEditorClass].tab1[attrTypeKey];
		if t then
			t = t.Attr;
			for j=1, #(t) do
				if t[j].AddDef and t[j].CurVal then
					t[j].AddDef(t[j].CurVal, blockDef.ID, blockDef.CopyID);
				end

				if t[j].Save then
					t[j].Save(t[j], blockDef, t_info_block.property);
				elseif t[j].ENName and t[j].JsonName then
					blockDef[t[j].ENName] = t[j].CurVal;
					t_info_block.property[t[j].JsonName] = tonumber(t[j].CurVal) or t[j].CurVal;
				end
			end
		end
	end

	return JSON:encode(t_info_block), JSON:encode(t_info_item);
end

function SingleEditorSaveBlockExtend2(blockDef, itemDef)
	local t_info_block = { mod_desc={}, property={}, item_property={}, foreign_ids={}};
	--local name = getglobal("NewSingleEditorFrameTab1FrameInfoNameEdit"):GetText();
	local name = getglobal("SingleEditorFrameBaseSetCommonNameEdit"):GetText();		--LLDO:新的
	
	t_info_block.item_property["name"] = name;
	t_info_block.item_property["describe"] = SingleEditDesc;
	t_info_block.item_property["desc"] = SingleEditDesc;
	itemDef.Name = name;
	itemDef.Desc = SingleEditDesc;

	if CurEditorIsCopied then
		local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID
		local itemDefSrc = ModEditorMgr:getItemDefById(CurrentEditDef.ID)
		blockDef.CopyID = id
		blockDef.ItemID = itemDef.ID
		itemDef.CopyID = id
	end
	t_info_block.property["english_name"] = CurrentEditDef.EnglishName

    -- 插件描述信息
    if string.len(itemDef.ModDescInfo.version) == 0 then
        t_info_block.mod_desc["version"] = ModMgr:getCurUserModVersion()
    else
        t_info_block.mod_desc["version"] = itemDef.ModDescInfo.version
    end
    if string.len(itemDef.ModDescInfo.author) == 0 then
        t_info_block.mod_desc["author"] = AccountManager:getUin()
    else
        t_info_block.mod_desc["author"] = itemDef.ModDescInfo.author
    end
    if string.len(itemDef.ModDescInfo.uuid) == 0 then
        t_info_block.mod_desc["uuid"] = ModEditorMgr:getCurrentEditModDesc().uuid
    else
        t_info_block.mod_desc["uuid"] = itemDef.ModDescInfo.uuid
    end
    if string.len(itemDef.ModDescInfo.filename) == 0 then
        t_info_block.mod_desc["filename"] = CurrentEditDef.EnglishName
    else
        t_info_block.mod_desc["filename"] = itemDef.ModDescInfo.filename
    end

    t_info_block.property["id"] = itemDef.ID
    t_info_block.item_property["id"] = itemDef.ID
	if blockDef.CopyID > 0 then
		t_info_block.property["copyid"] = blockDef.CopyID
		t_info_block.item_property["copyid"] =  blockDef.CopyID
	end
	
	--icon
	if ModelRelevantID > 0 then
		itemDef.Icon = "*"..ModelRelevantID;
		t_info_block.item_property["icon"] = "*"..ModelRelevantID;
	elseif CurrentEditDef.Icon and CurrentEditDef.Icon ~= "" and string.find(CurrentEditDef.Icon, "%*") then
		itemDef.Icon = CurrentEditDef.Icon;
		t_info_block.item_property["icon"] = CurrentEditDef.Icon;
	elseif CurEditorIsCopied then
		local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID
		local itemDefSrc = ModEditorMgr:getBlockItemDefById(CurrentEditDef.ID)
		if itemDefSrc == nil then
			itemDefSrc = ModEditorMgr:getItemDefById(CurrentEditDef.ID)
		end
		if itemDefSrc == nil then
			itemDefSrc = DefMgr:getItemDef(CurrentEditDef.ID)
		end
		if itemDefSrc and itemDefSrc.Icon ~= "" then
			itemDef.Icon = itemDefSrc.Icon;
			t_info_block.item_property["icon"] = itemDefSrc.Icon;
		else
			itemDef.Icon = "*"..id;
			t_info_block.item_property["icon"] = "*"..id;
		end
	else
		t_info_block.item_property["icon"] = itemDef.Icon;
	end
	--model
	if ModelRelevantID > 0 then
		itemDef.Model = "*"..ModelRelevantID;
		t_info_block.item_property["model"] = "*"..ModelRelevantID;
	elseif CurrentEditDef.Model and CurrentEditDef.Model ~= "" and string.find(CurrentEditDef.Model, "%*") then
		itemDef.Model = CurrentEditDef.Model;
		t_info_block.item_property["model"] = CurrentEditDef.Model;
	elseif CurEditorIsCopied then
		local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID
		local itemDefSrc = ModEditorMgr:getBlockItemDefById(CurrentEditDef.ID)
		if itemDefSrc == nil then
			itemDefSrc = ModEditorMgr:getItemDefById(CurrentEditDef.ID)
		end
		if itemDefSrc == nil then
			itemDefSrc = DefMgr:getItemDef(CurrentEditDef.ID)
		end
		if itemDefSrc and itemDefSrc.Icon ~= "" then
			itemDef.Model = itemDefSrc.Model;
			t_info_block.item_property["model"] = itemDefSrc.Model;
		else
			itemDef.Model = "*"..id;
			t_info_block.item_property["model"] = "*"..id;
		end
	else
		t_info_block.item_property["model"] = itemDef.Model;
	end

	--[[:LLDO:old
	for i=1, 2 do
		local attrTypeKey = "attrtype"..i;
		local t = new_modeditor.config[CurEditorClass].tab1[attrTypeKey];
		if t then
			t = t.Attr;
			for j=1, #(t) do
				if t[j].AddDef and t[j].CurVal then
					t[j].AddDef(t[j].CurVal, blockDef.ID, blockDef.CopyID);
				end

				if t[j].Save then
					t[j].Save(t[j], blockDef, t_info_block.property);
				elseif t[j].ENName and t[j].JsonName then
					blockDef[t[j].ENName] = t[j].CurVal;
					t_info_block.property[t[j].JsonName] = tonumber(t[j].CurVal) or t[j].CurVal;
					Log("SingleEditorSaveBlockExtend2: ENName = " .. t[j].ENName .. ", CurVal = " .. t[j].CurVal);
				end
			end
		end
	end
	]]

	---[[LLDO:new
	for i=1, 5 do
		local t = modeditor.config[CurEditorClass][i];
		if t and t.Attr then
			t = t.Attr;
			for j=1, #(t) do
                --AddDef
                if CurEditorClass ~= 'actor' and t[j].Type == 'NoUI' and t[j].AddDef then
				    t[j].AddDef(t[j].CurVal, blockDef.ID, blockDef.CopyID);
				end

                --Save
				if t[j].Save then
					Log("SingleEditorSaveBlockExtend2:1111");
					if t[j].SaveType == 'AI' then
						t[j].Save(t[j], t_info_block.set_ai);
					elseif t[j].SaveType == 'DefAndAI' then
						t[j].Save(t[j], blockDef, t_info_block.property, t_info_block.set_ai);
					else
                        t[j].Save(t[j], blockDef, t_info_block.property);
					end
				elseif t[j].ENName and t[j].JsonName then
					blockDef[t[j].ENName] = t[j].CurVal;
					t_info_block.property[t[j].JsonName] = tonumber(t[j].CurVal) or t[j].CurVal;
					Log("SingleEditorSaveBlockExtend2: ENName = " .. t[j].ENName .. ", CurVal = " .. t[j].CurVal);
				end
			end
		end
	end
	---]]

    -- 保存外部ID
    t_info_block.foreign_ids = loadstring("return "..ModEditorMgr:getBlockForeignIds(blockDef))()

	return JSON:encode(t_info_block);
end

function NewGetEditorInfo()
	local t_info = { property={} };
	
	local name = getglobal("NewSingleEditorFrameTab1FrameInfoNameEdit"):GetText();
	t_info.property["name"] = name;
	t_info.property["desc"] = SingleEditDesc;

	local CurID = CurrentEditDef.ID;
	if CurrentEditDef.CopyID > 0 then
		t_info.property["copyid"] = CurrentEditDef.CopyID;
		CurID = CurrentEditDef.CopyID;
	elseif CurEditorIsCopied then
		t_info.property["copyid"] = CurrentEditDef.ID;
	else
		t_info.property["id"] = CurrentEditDef.ID;
	end

	for i=1, 2 do
		local attrTypeKey = "attrtype"..i;
		local t = new_modeditor.config[CurEditorClass].tab1[attrTypeKey];
		if t then
			t = t.Attr;
			for j=1, #(t) do
				if t[j].Save then
					local t_SaveInfo = t[j].Save(t[j].CurVal, CurID);
					if t_SaveInfo then
						for k,v in pairs(t_SaveInfo) do
							if v.JsonName then
								t_info.property[v.JsonName] = tonumber(v.Val) or v.Val;
							end
						end
					end
				elseif t[j].JsonName then
					t_info.property[t[j].JsonName] = tonumber(t[j].CurVal) or t[j].CurVal;
				elseif t[j].Boxes then
					for k=1, #(t[j].Boxes) do
						local val = tonumber(t[j].CurVal[k]) or t[j].CurVal[k];
						if t[j].ENName == 'Model' and t[j].Def == 'ProjectileDef' then
							local projectileDef = DefMgr:getProjectileDef(tonumber(t[j].CurVal[k]));
							if projectileDef then
								t_info.property[t[j].Boxes[k].JsonName] = projectileDef.Model;
							elseif new_modeditor.MeetPremise(t[j].ShowPremise) then
								MessageBox(4, GetS(3682));
								return nil;
							end
						else
							t_info.property[t[j].Boxes[k].JsonName] = tonumber(t[j].CurVal[k]) or t[j].CurVal[k];
						end
					end				
				end
			end
		end
	end
	
	if CurEditorClass == 'actor' then
		--icon
		if ModelRelevantID > 0 then
			t_info.property["icon"] = tostring(ModelRelevantID);
		elseif CurrentEditDef.Icon and CurrentEditDef.Icon ~= "" then
			t_info.property["icon"] = tostring(CurrentEditDef.Icon);
		elseif CurrentEditDef.CopyID > 0 then
			t_info.property["icon"] = tostring(CurrentEditDef.CopyID);
		elseif CurEditorIsCopied then
			t_info.property["icon"] = tostring(CurrentEditDef.ID);
		end
		--model
		if ModelRelevantID > 0 then
			local monsterDef = DefMgr:getMonsterDef(ModelRelevantID);
			if monsterDef then
				t_info.property["model"] = monsterDef.Model;
			end
		elseif CurrentEditDef.CopyID > 0 then
			t_info.property["model"] = CurrentEditDef.Model;
		end

		local t_AI = GetEditAIInfo();
		
		if #(t_AI) > 0 then
			t_info.set_ai = t_AI;
		end
	elseif CurEditorClass == 'item' then
		--icon
		if ModelRelevantID > 0 then
			t_info.property["icon"] = "*"..ModelRelevantID;
		elseif CurrentEditDef.Icon and CurrentEditDef.Icon ~= "" and string.find(CurrentEditDef.Icon, "%*") then
			t_info.property["icon"] = CurrentEditDef.Icon;
		elseif CurrentEditDef.CopyID > 0 or CurEditorIsCopied then
			t_info.property["icon"] = "*"..CurrentEditDef.ID;
		end
		--model
		if ModelRelevantID > 0 then
			t_info.property["model"] = "*"..ModelRelevantID;
		elseif CurrentEditDef.Model and CurrentEditDef.Model ~= "" and string.find(CurrentEditDef.Model, "%*") then
			t_info.property["model"] = CurrentEditDef.Model;
		elseif CurrentEditDef.CopyID > 0 or CurEditorIsCopied then
			t_info.property["model"] = "*"..CurrentEditDef.ID;
		end
	end

	local dataStr = JSON:encode(t_info);

	print("kekeke NewGetEditorInfo dataStr", dataStr);
	return dataStr;
end

function GetEditAIInfo()
	local t_Ai ={};

	--DefaultAI
	local t_defaultAI = nil;
	if CurrentEditDef.CopyID > 0 then
		t_defaultAI = AIConfig[CurrentEditDef.CopyID];
	else
		t_defaultAI = AIConfig[CurrentEditDef.ID];
	end
	if t_defaultAI then
		for i=1, #(t_defaultAI) do
			local aiName = t_defaultAI[i].AI.name;
			if OpenAiTable[aiName] == nil then	--不可编辑的AI,直接保存
				table.insert(t_Ai, t_defaultAI[i].AI);
			end
		end
	end

	return t_Ai;
end

function NewSetEditorExtendDef(id, defName, attrName, val, index)
	local def = nil;
	
	if defName == 'ToolDef' then
		def = ModEditorMgr:getToolDefById(id);
	elseif defName == 'FoodDef' then
		def = ModEditorMgr:getFoodDefById(id);
	elseif defName == 'ProjectileDef' then
		def = ModEditorMgr:getProjectileDefById(id);
	elseif defName == 'GunDef' then
		def = ModEditorMgr:getGunDefById(id);
	end

	if def then
		if index then
			def[attrName][index] = val;
		else
			def[attrName] = val;
		end
	end
end

function NewSetEditorDef(editDef)
	TestNewGetEditorInfo(editDef);
	--[[
	local name = getglobal("NewSingleEditorFrameTab1FrameInfoNameEdit"):GetText();
	editDef.Name = name;
	editDef.Desc = SingleEditDesc;
	if CurEditorClass == 'actor' then
		--icon
		if ModelRelevantID > 0 then
			editDef.Icon = tostring(ModelRelevantID);
		elseif CurrentEditDef.Icon and CurrentEditDef.Icon ~= "" then
			editDef.Icon = CurrentEditDef.Icon;
		elseif CurEditorIsCopied then
			editDef.Icon = tostring(CurrentEditDef.ID);
		end
		--model
		local monsterId = 0;
		if ModelRelevantID > 0 then
			monsterId = tonumber(ModelRelevantID);
		elseif CurEditorIsCopied then
			if CurrentEditDef.CopyID > 0 then
				editDef.Model = CurrentEditDef.Model;
				monsterId = 0;
			else
				monsterId = CurrentEditDef.ID;
			end
		end
		if monsterId > 0 then
			local monsterDef = DefMgr:getMonsterDef(monsterId);
			if monsterDef then
				editDef.Model = monsterDef.Model;
			end
		end
	elseif CurEditorClass == 'item' then
		--icon
		if ModelRelevantID > 0 then
			editDef.Icon = "*"..ModelRelevantID;
		elseif CurrentEditDef.Icon and CurrentEditDef.Icon ~= "" and string.find(CurrentEditDef.Icon, "%*") then
			editDef.Icon = CurrentEditDef.Icon;
		elseif CurEditorIsCopied then
			editDef.Icon = "*"..CurrentEditDef.ID;
		end
		--model
		if ModelRelevantID > 0 then
			editDef.Model = "*"..ModelRelevantID;
		elseif CurrentEditDef.Model and CurrentEditDef.Model ~= "" and string.find(CurrentEditDef.Model, "%*") then
			editDef.Model = CurrentEditDef.Model;
		elseif CurEditorIsCopied then
			editDef.Model = "*"..CurrentEditDef.ID;
		end
	end

	for i=1, 2 do
		local attrTypeKey = "attrtype"..i;
		local t = new_modeditor.config[CurEditorClass].tab1[attrTypeKey];
		if t then
			t = t.Attr;
			for j=1, #(t) do
				if t[j].AddDef then
					t[j].AddDef(t[j].CurVal, editDef.ID);
				end

				if t[j].Save then
					local t_SaveInfo = t[j].Save(t[j].CurVal, editDef.ID);
					if t_SaveInfo then
						for k,v in pairs(t_SaveInfo) do
							if v.ENName then
								if t[j].Def and CurEditorClass == 'item' and t[j].Def ~= 'itemDef' then
									NewSetEditorExtendDef(editDef.ID, t[j].Def, v.ENName, v.Val)
								else
									editDef[v.ENName] = v.Val;
								end
							end
						end
					end
				elseif t[j].JsonName then
					if t[j].Def and CurEditorClass == 'item' and t[j].Def ~= 'itemDef' then
						print('JsonName', t[j].ENName, t[j].CurVal);
						NewSetEditorExtendDef(editDef.ID, t[j].Def, t[j].ENName, t[j].CurVal)
					else
						editDef[t[j].ENName] = t[j].CurVal;
					end
				elseif t[j].Boxes then
					for k=1, #(t[j].Boxes) do
						if t[j].ENName == 'Model' and t[j].Def == 'ProjectileDef' then
							local projectileDef = DefMgr:getProjectileDef(t[j].CurVal[k]);
							if projectileDef then
								NewSetEditorExtendDef(editDef.ID, t[j].Def, t[j].ENName, projectileDef.Model)
							end
						elseif t[j].Boxes[k].ENName then
							if t[j].Def and CurEditorClass == 'item' and t[j].Def ~= 'itemDef' then
								NewSetEditorExtendDef(editDef.ID, t[j].Def, t[j].ENName, t[j].CurVal[k])
							else
								editDef[t[j].ENName] = t[j].CurVal[k];
							end
						else
							if t[j].Def and CurEditorClass == 'item' and t[j].Def ~= 'itemDef' then
								NewSetEditorExtendDef(editDef.ID, t[j].Def, t[j].ENName, t[j].CurVal[k], k-1)
							else
								editDef[t[j].ENName][k-1] = t[j].CurVal[k];
							end
						end
					end				
				end
			end
		end
	end
	]]
end

function SaveEditorSelAI(def, t_AI)
	ModEditorMgr:clearMonsterAIID(def.ID);
	for i=1, #(t_AI) do
		ModEditorMgr:saveMonsterAIID(def.ID, JSON:encode(t_AI[i]));
	end
end

function SaveEditorSelItemSkill(def, t_Item_Skill)
	ModEditorMgr:clearItemSkillID(def.ID);
	for i=1, #(t_Item_Skill) do
		--保存的时候要转换下格式
		ModEditorMgr:saveItemSkillID(def.ID, JSON:encode(t_Item_Skill[i]));
	end
end

function NewSingleEditorFrameSaveBtn_OnClick(isBack)
print("------------------------is me.")

	local defName = getglobal("NewSingleEditorFrameTab1FrameInfoNameEdit"):GetText();
	if CheckFilterString(defName) then return end
	if defName == "" then
		MessageBox(4, GetS(3936));
		return;
	end

	if CheckFilterString(SingleEditDesc) then return end

	local isCreate = false;  --is create or modify
	local success = false;

	if CurEditorClass == 'block' then
		isCreate = (ModEditorMgr:getBlockDefById(CurrentEditDef.ID) == nil);
		
		local def = nil
		local itemDef = nil
		local is_new = false
		if isCreate or CurEditorIsCopied then        
		    --local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID;
			def = ModEditorMgr:addBlockDef(CurrentEditDef.ID, CurEditorIsCopied);
		else
			def = CurrentEditDef;
		end
		if def == nil then return; end
		
		--id = def.ItemID > 0 and def.ItemID or id;
		itemDef = ModEditorMgr:getBlockItemDefById(def.ID)
		if itemDef == nil then
			itemDef = ModEditorMgr:addBlockItemDef(CurrentEditDef.ID, def.ID);
            itemDef.ModDescInfo.filename = CurrentEditDef.EnglishName
			is_new = true
		end
		
        -- 新版方块item部分的数据和Block一起保存
		--local dataStr1, dataStr2 = SingleEditorSaveBlockExtend(def, itemDef);
        local dataStr = SingleEditorSaveBlockExtend2(def, itemDef);
		local result = ModEditorMgr:requestCreateBlock(dataStr, CurrentEditDef.EnglishName);
		if is_new then
			--MessageBox(4, "dd00:"..CurrentEditDef.EnglishName)	
			def.Name = CurrentEditDef.EnglishName
		end
		--ModEditorMgr:requestCreateItem(dataStr2, CurrentEditDef.EnglishName);

		if result then
			ShowGameTips(GetS(3940), 3);
			success = true;

			if CurEditorIsCopied then
				def.EnglishName = CurrentEditDef.EnglishName;
				CurrentEditDef = def;
				CurEditorIsCopied = false;
			end

			UpdateEditorSlot();
		else
			ShowGameTips(GetS(3941), 3);
		end
	elseif CurEditorClass == 'actor' then
		if CurrentEditDef.ID == 4000 and ModelRelevantID == 0 then
			MessageBox(4, GetS(3643));
			return;
		end

		isCreate = (ModEditorMgr:getMonsterDefById(CurrentEditDef.ID) == nil);
		local def = nil;
		if isCreate or CurEditorIsCopied then
			--local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID;
			def = ModEditorMgr:addMonsterDef(CurrentEditDef.ID, CurEditorIsCopied);
            def.ModDescInfo.filename = CurrentEditDef.EnglishName
		else
			def = CurrentEditDef;
		end
		if def == nil then return; end

		local dataStr = SingleEditorSave(def);
		local result = ModEditorMgr:requestCreateActor(dataStr, CurrentEditDef.EnglishName);
		if result then
			ShowGameTips(GetS(3940), 3);
			success = true;

			if CurEditorIsCopied then
				def.EnglishName = CurrentEditDef.EnglishName;
				CurrentEditDef = def;
				CurEditorIsCopied = false;
			end

			SaveEditorSelAI(def);
			UpdateEditorSlot();
		else
			ShowGameTips(GetS(3941), 3);
		end
	elseif CurEditorClass == 'item' then
		if CurrentEditDef.ID == 10100 and ModelRelevantID == 0 then
			MessageBox(4, GetS(3643));
			return;
		end
		
		isCreate = (ModEditorMgr:getItemDefById(CurrentEditDef.ID) == nil);
		local def = nil;
		if isCreate or CurEditorIsCopied then
			--local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID;
			def = ModEditorMgr:addItemDef(CurrentEditDef.ID, CurEditorIsCopied);                  
            def.ModDescInfo.filename = CurrentEditDef.EnglishName
		else
			def = CurrentEditDef;
		end
		if def == nil then return end

		local dataStr = SingleEditorSave(def);
		local result = ModEditorMgr:requestCreateItem(dataStr, CurrentEditDef.EnglishName);
		if result then
			ShowGameTips(GetS(3940), 3);
			success = true;

			if CurEditorIsCopied then
				def.EnglishName = CurrentEditDef.EnglishName;
				CurrentEditDef = def;
				CurEditorIsCopied = false;
			end

			UpdateEditorSlot();
		else
			ShowGameTips(GetS(3941), 3);
		end
	end

	if isCreate then  --创建组件
		local componentType = CurEditorClass;

		local editmode = 0;
		local f1 = FrameStack.findLastFrame('MyModsEditorFrame');
		if f1 then
			editmode = f1.editmode;
		end

		local preveditmode = 0;
		local f0 = FrameStack.findLastFrameBefore('MyModsEditorFrame', f1);
		if f0 then
			preveditmode = f0.editmode;
		end

		statisticsGameEvent(503, '%s', componentType, '%d', editmode, '%d', preveditmode);

		if editmode == 1 then
			f1.haveModified = true;
		end
        
        -- 保存插件ID
        ModEditorMgr:requestSaveUserModAllocatedId()
	else  --修改组件

		local editmode = 0;
		local f1 = FrameStack.findLastFrame('MyModsEditorFrame');
		if f1 then
			editmode = f1.editmode;
		end
		if editmode == 1 then
			f1.haveModified = true;
		end
	end
	
	if success then
		local editorFrame = FrameStack.findLastFrame('MyModsEditorFrame');
		if editorFrame then
			editorFrame.blinkOnShow = {
				blockFileNames = iif(CurEditorClass=='block', {[CurrentEditDef.EnglishName]=true}, {}),
				actorFileNames = iif(CurEditorClass=='actor', {[CurrentEditDef.EnglishName]=true}, {}),
				itemFileNames = iif(CurEditorClass=='item', {[CurrentEditDef.EnglishName]=true}, {}),
			};
		end

		if isBack and editorFrame then
			getglobal("NewSingleEditorFrame"):Hide();
			getglobal("MyModsEditorFrame"):Show();
		end
	end
end

function NewSingleEditorFrameBackBtn_OnClick()
	getglobal("NewSingleEditorFrame"):Hide();
	getglobal("MyModsEditorFrame"):Show();
	SetModBoxsDeals(true);
end

function NewSingleEditorFrameTabBtn_OnClick()
	local id = this:GetClientID();
	if CurTabIndex ~= id then
		UpdateNewSingleEditorTabState(id);
	end
end

function NewSingleEditorFrameTab1SetAttrType_OnClick()
	local id = this:GetClientID();
	if id ~= CurAttrTypeIndex then
		CurAttrTypeIndex = id;
		UpdateNewSingleEditorAttrTypeState();
		UpdateNewSingleEditorAttr();
	end
end

function NewSingleEditorFrameIntroductBtnBtn_OnClick()
	if getglobal("NewSingleEditorFrameTab1FrameInfoIntroduct"):IsShown() then
		getglobal("NewSingleEditorFrameTab1FrameInfoIntroduct"):Hide();
	else
		getglobal("NewSingleEditorFrameTab1FrameInfoIntroduct"):Show();
		UpdateEditorIntroduct();
	end
end

function NewSingleEditorFrameSelModeBtn_OnClick()
	if CurEditorClass == 'block' then
		SetChooseOriginalFrame('blockmodel');
	elseif CurEditorClass == 'actor' then
		SetChooseOriginalFrame('actormodel');
	elseif CurEditorClass == 'item' then
		SetChooseOriginalFrame('itemmodel');
	end
end

function NewSingleEditorFrameReelectModeBtn_OnClick()
	if CurEditorClass == 'block' then
		SetChooseOriginalFrame('blockmodel');
	elseif CurEditorClass == 'actor' then
		SetChooseOriginalFrame('actormodel');
	elseif CurEditorClass == 'item' then
		SetChooseOriginalFrame('itemmodel');
	end
end

function UpdateNewSingleEditorAttr()
	local attrType = "attrtype"..CurAttrTypeIndex;
	local t = new_modeditor.config[CurEditorClass].tab1[attrType].Attr;
	var_dump(t);
	Log("---------------------------------")
--	var_dump(new_modeditor.showConfigPremise);

	local t_Index = {
			sliderIndex = 0,
			lineIndex = 0,
			switchIndex = 0,
			selectionIndex = 0,
			optionIndex = 0,
		}
	local height = 0;
	local pointY = 0;

	for i=1, #(t) do
		if not t[i].CanShow or t[i].CanShow(CurrentEditDef) then
			local uiFrame = nil;
			if t[i].Type == 'Slider' then			--滑动条
				t_Index.sliderIndex = t_Index.sliderIndex+1;
				uiFrame = getglobal("EditorSlider"..t_Index.sliderIndex);
				height = height + 72;
				
				
				local name = getglobal("EditorSlider"..t_Index.sliderIndex.."Name");
				local valFont = getglobal("EditorSlider"..t_Index.sliderIndex.."Val");
				local desc = getglobal("EditorSlider"..t_Index.sliderIndex.."Desc");
				local bar = getglobal("EditorSlider"..t_Index.sliderIndex.."Bar");

				bar:SetMinValue(t[i].Min);
				bar:SetMaxValue(t[i].Max);
				bar:SetValueStep(t[i].Step);
				local curVal = t[i].CurVal;
				print('Slider SetCurVal', t_Index.sliderIndex, curVal);
				bar:SetValue(curVal);
				name:SetText(GetS(t[i].Name_StringID));
				valFont:SetText(curVal);
				if t[i].GetDesc then
					desc:SetText(t[i].GetDesc(tonumber(curVal)));
				else
					desc:SetText("");
				end	
			elseif t[i].Type == 'Line' then			--分隔线
				t_Index.lineIndex = t_Index.lineIndex+1;
				uiFrame = getglobal("EditorLine"..t_Index.lineIndex);
				height = height + 23;
			elseif t[i].Type == 'Switch' then		--开关
				t_Index.switchIndex = t_Index.switchIndex+1;
				uiFrame = getglobal("EditorSwitch"..t_Index.switchIndex);
				height = height + 70;

				local name = getglobal("EditorSwitch"..t_Index.switchIndex.."Name");
				local switchBtn = getglobal("EditorSwitch"..t_Index.switchIndex.."Btn");
				name:SetText(GetS(t[i].Name_StringID));
				local state = t[i].CurVal and 1 or 0;
				SetSwitchBtnState(switchBtn:GetName(), state);
			elseif t[i].Type == 'Selection' then		--可选择的
				t_Index.selectionIndex = t_Index.selectionIndex+1;
				uiFrame = getglobal("EditorSelection"..t_Index.selectionIndex);
				height = height + 101;

				local name = getglobal("EditorSelection"..t_Index.selectionIndex.."Name");
				name:SetText(GetS(t[i].Name_StringID));
				local t_curVal = t[i].CurVal;
				for j=1, 3 do
					local btn = getglobal("EditorSelection"..t_Index.selectionIndex.."Btn"..j);
					if j <= #(t[i].Boxes) then
						btn:Show();
						local del = getglobal(btn:GetName().."Del");
						local icon = getglobal(btn:GetName().."Icon");
						if t_curVal[j] and ((type(t_curVal[j]) == 'number' and t_curVal[j] > 0) or (type(t_curVal[j]) == 'string' and t_curVal[j] ~= ""))then
							del:Show();
							icon:Show();
							if (t[i].Def == 'ToolDef' and t[i].ENName == 'ConsumeID') or
						 		(t[i].Def == 'GunDef' and t[i].ENName == 'BulletID') then
								local def = ModEditorMgr:getProjectileDefById(t_curVal[j]);
								if def == nil then
									def = DefMgr:getProjectileDef(t_curVal[j], true);
								end
								SetItemIcon(icon, def.ID);
							else
								SetItemIcon(icon, t_curVal[j]);
							end
							
							--[[
							if t[i].Def == 'ItemDef' then
								SetItemIcon(icon, t_curVal[j]);
							elseif t[i].Def == 'ProjectileDef' and t[i].ENName== 'Model' then
								SetItemIcon(icon, t_curVal[j]);
							else
								SetItemIcon(icon, t_curVal[j]);
							end
							]]
						else
							del:Hide();
							icon:Hide();
						end

						if t[i].Boxes[j].NotShowDel then
							del:Hide();
						end
					else
						btn:Hide();
					end
				end 
			elseif t[i].Type == 'Option' then		--选项
				t_Index.optionIndex = t_Index.optionIndex+1;
				uiFrame = getglobal("EditorOption"..t_Index.optionIndex);
				height = height + 75;

				local name = getglobal("EditorOption"..t_Index.optionIndex.."Name");
				name:SetText(GetS(t[i].Name_StringID));
			
				local option = t[i].GetOption(t[i].CurVal, t[i].Options);
				if option then
					local btnName = getglobal("EditorOption"..t_Index.optionIndex.."BtnName");
					local desc = getglobal("EditorOption"..t_Index.optionIndex.."Desc");
					btnName:SetText(GetS(option.Name_StringID));
					if option.Color then
						btnName:SetTextColor(option.Color.r, option.Color.g, option.Color.b);
					else
						btnName:SetTextColor(99, 72, 42);
					end
					if option.Desc_StringID then
						desc:SetText(GetS(option.Desc_StringID), 98, 65, 48);
					else
						desc:SetText("", 98, 65, 48);
					end
				end
			end

			if uiFrame then
				uiFrame:SetClientID(i);		--记录Index

				--设置位置
				uiFrame:SetPoint("top", "NewSingleEditBoxPlane", "top", 0, pointY);
				pointY = height;
			end
		end
	end

	if height < 457 then
		height = 457;
	end
	getglobal("NewSingleEditBoxPlane"):SetHeight(height);

	for i=1, Max_EditorUI do
		for k,v in pairs(t_Index) do
			local uiFrame = nil;
			if k == 'sliderIndex' then
				uiFrame = getglobal("EditorSlider"..i);
			elseif k == 'lineIndex' then
				uiFrame = getglobal("EditorLine"..i);
			elseif k == 'switchIndex' then
				uiFrame = getglobal("EditorSwitch"..i);
			elseif k == 'selectionIndex' then
				uiFrame = getglobal("EditorSelection"..i);
			elseif k == 'optionIndex' then
				uiFrame = getglobal("EditorOption"..i);
			end

			if i <= v then
				uiFrame:Show();
			else
				uiFrame:Hide();
			end
		end
	end
end

function NewSingleEditorFrame_OnLoad()

end

function NewSingleEditorFrame_OnShow()
end

function NewSingleEditorFrame_OnHide()
	if CurEditorClass == 'actor' then
		DetachEditorView()
	end
    CurTabIndex = 1;
end

function DetachEditorView()
	local id = nil;
	if CurrentEditDef.ID ~= 4000 then
		id = CurrentEditDef.ID;
	end
	if ModelRelevantID > 0 then
		id = ModelRelevantID;
	end
	print('DetachEditorView', id);
	if id then
		local view = getglobal("EditorModelView");
		local body = UIActorBodyManager:getMonsterBody(id);
		body:detachUIModelView(view);
	end
end
-----------------------------------------------新版SingleEditorFrame----------------------------------------------------

-------------------------------- NewEditorSliderTemplate -----------------------------
function NewEditorSliderTemplateLeftBtn_OnClick()
	local value = getglobal(this:GetParent().."Bar"):GetValue();
	local index = this:GetParentFrame():GetClientID();
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];

	value = value - t.Step;
	getglobal(this:GetParent().."Bar"):SetValue(value);
end

function NewEditorSliderTemplateRightBtn_OnClick()
	local value = getglobal(this:GetParent().."Bar"):GetValue();
	local index = this:GetParentFrame():GetClientID();
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
	value = value + t.Step;
	getglobal(this:GetParent().."Bar"):SetValue(value);
end

function NewEditorSliderTemplateBar_OnValueChanged()
	local value = this:GetValue();
	local ratio = (value-this:GetMinValue())/(this:GetMaxValue()-this:GetMinValue());

	if ratio > 1 then ratio = 1 end
	if ratio < 0 then ratio = 0 end
	local width   = math.floor(310*ratio)
	if string.find(this:GetName(), "BaseSetCraftProdNum") or string.find(this:GetName(), "BaseSetFurnaceHeat")  then
		width = math.floor(210*ratio)
	end

	getglobal(this:GetName().."Pro"):ChangeTexUVWidth(width);
	getglobal(this:GetName().."Pro"):SetWidth(width);

	local index = this:GetParentFrame():GetClientID();
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];

	if t.ValShowType then
		if t.ValShowType == 'One_Decimal' then
			value = string.format("%.1f", value);
		elseif t.ValShowType == 'Percent' then
			value = string.format("%d", math.ceil(value));
		end
	end

	t.CurVal = value;
	local valFont = getglobal(this:GetParent().."Val");
	local desc = getglobal(this:GetParent().."Desc");
	
	if t.ValShowType == 'Percent' then
		valFont:SetText(value.."%");
	else
		valFont:SetText(value);
	end
	
	if t.GetDesc then
		desc:SetText(t.GetDesc(tonumber(value)));
	end

	UpdateEditorIntroduct();

	if string.find(this:GetName(), "BaseSetCommonModelScale") then
		UpdateEditorModelScale()
	end
end
-------------------------------- NewEditorSliderTemplate End -------------------------


------------------------------------EditorSelBtnTemplate-----------------------------------
function NewEditorSelBtnTemplate_OnClick()
	CurEditorUIName = this:GetName();

	local index = this:GetParentFrame():GetClientID();
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];

	if t.ENName then
		if t.ENName == 'DropItem' or t.ENName == 'RepairId' then
			SetChooseOriginalFrame('dropitem');
		elseif t.ENName == 'Model' and t.Def == 'ProjectileDef' then
			SetChooseOriginalFrame('projectilemodel');
		elseif t.ENName == 'ConsumeID' or t.ENName == 'ProjectileID' then
			SetChooseOriginalFrame('projectile');
		elseif t.ENName == 'BulletID' then
			SetChooseOriginalFrame('bullet');
		elseif t.ENName == 'Icon' and t.Def == 'MonsterDef' then
			SetChooseOriginalFrame('actormodel');
		elseif t.ENName == 'Icon' and t.Def == 'ItemDef' then
			SetChooseOriginalFrame('itemmodel');
		elseif t.ENName == 'BuffId' then
			SetChooseOriginalFrame('atkbuff');
		elseif t.ENName == 'Icon' and t.Def == 'BlockDef' then
			--LLDO:添加block
			SetChooseOriginalFrame('blockmodel');
		end
	end

end

function NewEditorSelBtnTemplateDel_OnClick()
	local index = this:GetParentFrame():GetParentFrame():GetClientID();
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];

	local btnIdx = this:GetParentFrame():GetClientID();
	local icon = getglobal(this:GetParent().."Icon");
	icon:Hide();
	this:Hide();
	t.CurVal[btnIdx] = 0;
	UpdateEditorIntroduct();
end
----------------------------------	EditorSelBtnTemplate End	---------------------------------

----------------------------------- SingleSelBtnTemplate   --------------------------------------
function SingleSelBtnTemplateDel_OnClick()
	local index = this:GetParentFrame():GetClientID();
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
	
	local btnIdx = this:GetParentFrame():GetClientUserData(0);

	local icon	 	= getglobal(this:GetParent().."Icon");
	local name 		= getglobal(this:GetParent().."Name");
	local numUI 	= getglobal(this:GetParent().."Num");
	icon:Hide();
	this:Hide();
	numUI:Hide();
	name:SetText("")
	if btnIdx > 0 then
		t.CurVal[btnIdx] = {id=0, num=0};
	else
		t.CurVal = {id=0, num=0};
	end

	if string.find(this:GetParent(), "BaseSetFurnaceResult") then
		getglobal("SingleEditorFrameBaseSetFurnaceResultDesc"):SetText("");
	end
end

--selecttion:格子选择器
function SingleSelBtnTemplate_OnClick()
	CurEditorUIName = this:GetName();

	local index = this:GetClientID();
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];

	Log("index = " .. index);
	var_dump(t);

	if t.ENName then
		if CurEditorClass == 'craft' then
			if t.ENName == 'ResultID' then
				SetChooseOriginalFrame('craftresult');
			elseif t.ENName == 'MaterialID' then
				SetChooseOriginalFrame('craftmaterial');
			end
		elseif CurEditorClass == 'furnace' then
			if t.ENName == 'MaterialID' then
				SetChooseOriginalFrame('furnacematerial');
			elseif t.ENName == 'Result' then
				SetChooseOriginalFrame('furnaceresult');
			end
		elseif CurEditorClass == 'plot' then
			--LLTODO:剧情图标选择等
			if t.ENName == "Icon" then
				Log("ENName = Icon:");
				SetChooseOriginalFrame('PlotIcon');
			elseif t.ENName == "InteractID" then
				Log("ENName = InteractID:");
				SetChooseOriginalFrame('PlotInteractID');
			elseif t.ENName == "ItemID" then
				SetChooseOriginalFrame('PlotItemID');
			end
		end
	end
end

function SingleSelBtnTemplateNumLeftBtn_OnClick()
	local index = this:GetParentFrame():GetParentFrame():GetClientID();
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
	local btnIdx = this:GetParentFrame():GetParentFrame():GetClientUserData(0);

	if btnIdx > 0 then
		if t.CurVal[btnIdx].num <= t.Min then return end

		local valUI = getglobal(this:GetParent().."Val");
		local val = t.CurVal[btnIdx].num - t.Step;
		valUI:SetText(val);
		t.CurVal[btnIdx].num = val;
	else
		if t.CurVal.num <= t.Min then return end

		local valUI = getglobal(this:GetParent().."Val");
		local val = t.CurVal.num - t.Step;
		valUI:SetText(val);
		t.CurVal.num = val;
	end
end

function SingleSelBtnTemplateNumRightBtn_OnClick()
	local index = this:GetParentFrame():GetParentFrame():GetClientID();
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
	local btnIdx = this:GetParentFrame():GetParentFrame():GetClientUserData(0);

	if btnIdx > 0 then
		if t.CurVal[btnIdx].num >= t.Max then return end

		local valUI = getglobal(this:GetParent().."Val");
		local val = t.CurVal[btnIdx].num + t.Step;
		valUI:SetText(val);
		t.CurVal[btnIdx].num = val;
	else
		if t.CurVal.num >= t.Max then return end

		local valUI = getglobal(this:GetParent().."Val");
		local val = t.CurVal.num + t.Step;
		valUI:SetText(val);
		t.CurVal.num = val;
	end
end
----------------------------------- SingleSelBtnTemplate End -------------------------------------


----------------------------------	EditorOptionTemplate 	--------------------------------------
function NewEditorOptionTemplateBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
	
	CurEditorUIName = this:GetName();
	if t.Type == "Option" then
		SetEditorOptionFrame(t.Options, GetS(t.Name_StringID), GetS(t.Desc_StringID));
	elseif t.Type == "MultiOption" then
		SetEditorMultiOptionFrame(t.GetOptions(), GetS(t.Name_StringID), GetS(t.Desc_StringID), t.CurVal);
	end
end
----------------------------------	EditorOptionTemplate End	---------------------------------


----------------------------------	EditorMultiOptionFrame	--------------------------------------
local t_EditormultiOptionIds = {};
function SetEditorMultiOptionFrame(options, title, desc, vals)
	print("kekeke SetEditorMultiOptionFrame", vals)
	getglobal("EditorMultiOptionFrameTitle"):SetText(title);
	getglobal("EditorMultiOptionFrameDesc"):SetText(desc);

	local num = #(options);
	for i=1, Max_SingleOption do
		local optionBtn = getglobal("EditorMultiOption"..i);
		if i <= #(options) then
			optionBtn:Show();

			local name 		= getglobal("EditorMultiOption"..i.."Name");
			name:SetText(GetS(options[i].NameStringId));

			local state = vals[i] and 1 or 0;
			print("kekeke NameStringId", options[i].NameStringId, state);
			SetSwitchBtnState("EditorMultiOption"..i.."Btn", state);
		else
			optionBtn:Hide();
		end
	end

	local height = #(options)*65;
	if height < 290 then
		height = 290;
	end
	
	getglobal("EditorMultiOptionBoxPlane"):SetHeight(height);

	t_EditormultiOptionIds = {};
	getglobal("EditorMultiOptionBox"):resetOffsetPos();
	getglobal("EditorMultiOptionFrame"):Show();	
end

function EditorMultiSwitchOnClick(switchName, state)
	local switch = getglobal(switchName);
	
	local index = switch:GetParentFrame():GetClientID();
	
	if state == 1 then
		t_EditormultiOptionIds[index] = true;
	else
		t_EditormultiOptionIds[index] = false;
	end
end

function EditorMultiOptionFrameOkBtn_OnClick()
	OnCurEditorUICallBack("multioptionok", t_EditormultiOptionIds);
	getglobal("EditorMultiOptionFrame"):Hide();	
	local t_Ai = {{name='look_idle', priority=6},{name='setImmuneToFire', type=1}}

	modeditor.config.actor[2].Attr[8].Save(modeditor.config.actor[2].Attr[8], t_Ai);

	print("kekeke EditorMultiOptionFrameOkBtn_OnClick", t_Ai);
end

function EditorMultiOptionFrameCloseBtn_OnClick()
	getglobal("EditorMultiOptionFrame"):Hide();
end

function EditorMultiOptionFrame_OnLoad()
	for i=1, Max_SingleOption do
		local op = getglobal("EditorMultiOption"..i);
		op:SetPoint("top", "EditorMultiOptionBoxPlane", "top", 0, (i-1)*65)
	end
end

function EditorMultiOptionFrame_OnShow()
	SetSingleEditorDealMsg(false);
end

function EditorMultiOptionFrame_OnHide()
	SetSingleEditorDealMsg(true);
end
----------------------------------	EditorMultiOptionFrame End	----------------------------------


----------------------------------SingleEditorTabFrame---------------------------------
local SingleEditorTabMax = 5;
function SingleEditorTabFrame_OnLoad()
	for i=1, SingleEditorTabMax do
		local tab = getglobal("SingleEditorTab"..i);
		tab:SetPoint("top", "SingleEditorTabBoxPlane", "top", 0, (i-1)*93)
	end
end

function EditorTabBtnTemplate_OnClick()
	local tabIndex = this:GetClientID();
	ChangeSingleEditor2Tab(tabIndex);
end

function ChangeSingleEditor2Tab(tabIndex)
	CurTabIndex = tabIndex;

	for i=1, SingleEditorTabMax do
		local normal = getglobal("SingleEditorTab"..i.."Normal");
		local checked = getglobal("SingleEditorTab"..i.."Checked");
		local name = getglobal("SingleEditorTab"..i.."Name");
		
		if tabIndex == i then
			normal:Hide();
			checked:Show();
			name:SetTextColor(121, 89, 58);
		else
			normal:Show();
			checked:Hide()
			name:SetTextColor(236, 204, 142);
		end
	end

    
    getglobal("SingleEditorFrameBaseSet"):Hide();
    getglobal("SingleEditorAttrBox"):Hide();
	getglobal("SingleEditorFeature"):Hide();
	getglobal("SingleEditorFeatureLineHelpBtn"):Hide();
	getglobal("SingleEditorInteraction"):Hide();
	getglobal("SingleEditorFrameTaskTip"):Hide();

	if tabIndex == 1 then
		getglobal("SingleEditorFrameBaseSet"):Show();
	elseif tabIndex == 2 and CurEditorClass == "plot" then
		--LLTODO:剧情特性页
		Log("ChangeSingleEditor2Tab: plot:");
		getglobal("SingleEditorFeature"):Show();
		getglobal("SingleEditorFrameTaskTip"):Show();
        NpcTask_UpdateTaskList();
    elseif tabIndex == 4 and CurEditorClass == 'actor' then
        getglobal("SingleEditorFeature"):Show();
        UpdateNewSingleEditorActorFeature();
	elseif tabIndex == 3 and CurEditorClass == 'item' then
		getglobal("SingleEditorFeature"):Show();
		getglobal("SingleEditorFeatureLineHelpBtn"):Show();
        UpdateNewSingleEditorActorFeature();
    elseif tabIndex == 5 then
    	getglobal("SingleEditorInteraction"):Show();
    	
	else
		getglobal("SingleEditorAttrBox"):resetOffsetPos();
		getglobal("SingleEditorAttrBox"):Show();
		UpdateSingleEditorAttr();
	end
end

function SingleEditorInteractionEditBtn_OnFocusLost()
	SetCurEditBox("SingleEditorInteractionDialogueEdit");
	local t= getglobal("SingleEditorInteractionDialogueEdit"):GetText();
	if t ~= GetS(9255) then 
		CurrentEditDef.Dialogue = t;
	end
end

function UpdateSingleEditorInteraction()
	
	local height = 0
    local ui_frame

    getglobal("SingleEditorFrameExplainTitle"):Show();
    --标题
    ui_frame = getglobal("SingleEditorInteractionLine")
    getglobal("SingleEditorInteractionLineLineZheZhao"):Show()
    getglobal("SingleEditorInteractionLineTitle"):Show()
    getglobal("SingleEditorInteractionLineTitle"):SetWidth(400)
    
    ui_frame:Show()
    ui_frame:SetPoint("top", "SingleEditorInteractionPlane", "top", 0, height)   
    height = height + ui_frame:GetHeight() + 5

    if CurEditorClass == 'actor' then
		getglobal("SingleEditorInteractionLineTitle"):SetText(GetS(11011))
		getglobal("NewEditorFeatureItemAddDesc"):SetText(GetS(6324))
	end

	-- 输入框部分
	ui_frame = getglobal("SingleEditorInteractionDialogue")
	local ui_input = getglobal("SingleEditorInteractionDialogueEdit");

	local dialogue = ConvertDialogueStr(interactData.Dialogue);
	ui_input:SetText(dialogue);

	ui_frame:SetPoint("top", "SingleEditorInteractionPlane", "top", 0, height)
    ui_frame:Show()

    height = height + ui_frame:GetHeight() + 5
    ui_frame:Show()

    -- 互动功能条目
 	local num = 50;
 	
 	local interactNum = interactData.GetAllNum();
 	local interact = interactData.GetTaskAndPlot();
 	for i=1, num do

 		ui_frame = getglobal("SingleEditorInteractionItem"..i)
 		if i <= interactNum then
 			local ui_frame_icon = getglobal("SingleEditorInteractionItem"..i.."Icon")
            local ui_frame_desc = getglobal("SingleEditorInteractionItem"..i.."Desc")

            ui_frame_icon:SetTextureHuiresXml("ui/mobile/texture/uitex2.xml")
            local interacttype = interact[i].InteractType;
            if interacttype == 1 then 
            	ui_frame_icon:SetTexUV("npchat_icon_juqing")
            	local interactName = ConvertDialogueStr(interact[i].Name);
            	interactName = DefMgr:filterString(interactName);
            	ui_frame_desc:SetText(GetS(11006).."："..interactName);
        	elseif interacttype == 2 then 
        		ui_frame_icon:SetTexUV("npchat_icon_jrw")
        		local interactName = ConvertDialogueStr(interact[i].Name);
        		interactName = DefMgr:filterString(interactName);
        		ui_frame_desc:SetText(GetS(11009).."："..interactName);
        	end 

	 		ui_frame:SetClientID(i)
	        ui_frame:SetPoint("top", "SingleEditorInteractionPlane", "top", 0, height)
	        ui_frame:Show()

	        height = height + ui_frame:GetHeight() + 5
	        ui_frame:Show()
	    else
	    	ui_frame:Hide()
	    end
 	end


    if height < 548 then
		height = 548;
	end
    
	getglobal("SingleEditorInteractionPlane"):SetHeight(height);

end

function SetSingleEditorTabFrame(class)
	local t = modeditor.config[class];
	for i=1, SingleEditorTabMax do
		local tab = getglobal("SingleEditorTab"..i);

		local num = #(t);
		if class == "actor" then --判断角色互动按钮是否显示
			interactData.Init();
			if interactData.GetAllNum() <= 0 then
				num = num -1;
			end
		end

		if i <= num then
			tab:Show();
			getglobal("SingleEditorTab"..i.."Name"):SetText(GetS(t[i].Name_StringID));
		else
			tab:Hide();
		end
	end
end
----------------------------------SingleEditorTabFrame End---------------------------------

			
----------------------------------	SingleEditorBaseSet	---------------------------------
function NewEditorModelViewRotateView_OnMouseDown()
	InitModelViewAngle =  getglobal("NewEditorModelView"):getRotateAngle();
end

function NewEditorModelViewView_OnMouseMove()
	local posX = getglobal("LobbyFrameRoleView"):getActorPosX();
	local posY = getglobal("LobbyFrameRoleView"):getActorPosY();

--	if arg1 > posX-170 and arg1 < posX+170 and arg2 > posY-410 and arg2 < posY+30 then	--按下的位置是角色范围内
		local angle = (arg1 - arg3)*1;

		if angle > 360 then
			angle = angle - 360;
		end
		if angle < -360 then
			angle = angle + 360;
		end

		angle = angle + InitModelViewAngle;	
		getglobal("NewEditorModelView"):setRotateAngle(angle);
--	end
end

function EditorModelTurnRight_OnMouseDown()
	getglobal("NewEditorModelView"):setRotateSpeed(-80);
end

function EditorModelTurnRight_OnMouseUp()
	getglobal("NewEditorModelView"):setRotateSpeed(0);
end

function EditorModelTurnLeft_OnMouseDown()
	getglobal("NewEditorModelView"):setRotateSpeed(80);
end

function EditorModelTurnLeft_OnMouseUp()
	getglobal("NewEditorModelView"):setRotateSpeed(0);
end

function SingleEditorBaseSet_OnLoad()
	getglobal("SingleEditorFrameBaseSetCommonSelModelName"):SetPoint("topleft", "SingleEditorFrameBaseSetCommonSelModel", "topleft", -28, 10);
	getglobal("SingleEditorFrameBaseSetCommonSelModelBtn1"):SetPoint("left", "SingleEditorFrameBaseSetCommonSelModel", "left", 153, 10);
	getglobal("SingleEditorFrameBaseSetCommonModelScaleName"):SetPoint("topleft", "SingleEditorFrameBaseSetCommonModelScale", "topleft", -28, 0)
	getglobal("SingleEditorFrameBaseSetCommonModelScaleLeftBtn"):SetPoint("topleft", "SingleEditorFrameBaseSetCommonModelScale", "topleft", 153, 0)
	getglobal("SingleEditorFrameBaseSetCommonModelScaleVal"):SetPoint("topleft", "SingleEditorFrameBaseSetCommonModelScale", "topleft", 310, 50)
end

--singleedit:基础设置
function UpdateSingleEditorBaseSet()
	--模型
	local modelView = getglobal("NewEditorModelView");
	local editorIcon = getglobal("NewSingleEditorIcon");

	--LLDO:头顶名字
	local topName = getglobal("SingleEditorFrameBaseSetTopName");

	local nameDisplay = getglobal("SingleEditorFrameBaseSetCommonNameDisplay");
	local descDisplay = getglobal("SingleEditorFrameBaseSetCommonDescDisplay");
	local npcPlot = getglobal("SingleEditorFrameBaseSetNPCPlot");

    modelView:Hide()
    editorIcon:Hide()
    topName:Hide();
    nameDisplay:Hide();
    descDisplay:Hide();
    npcPlot:Hide();


    if CurEditorClass == 'block' then
    	--LLDO:"方块"
    	Log("CurrentEditDef.ID = " .. CurrentEditDef.ID);
		SetItemIcon(editorIcon, CurrentEditDef.ID);
        editorIcon:Show()
	elseif CurEditorClass == 'actor' and CurrentEditDef.Model ~= "" then
		local clear = not getglobal("LobbyFrame"):IsShown();
		local body = UIActorBodyManager:getMonsterBody(CurrentEditDef.ID, clear);
		body:attachUIModelView(modelView);
        modelView:Show()
	elseif CurEditorClass == 'item' and CurrentEditDef.Icon ~= "" then
        print("UpdateSingleEditorBaseSet icon, id", CurrentEditDef.Icon, CurrentEditDef.ID)
        SetItemIcon(editorIcon, CurrentEditDef.ID);
        editorIcon:Show()
	elseif CurEditorClass == 'craft' and CurrentEditDef.ResultID > 0 then
		SetItemIcon(editorIcon, CurrentEditDef.ResultID);
        editorIcon:Show()
    elseif CurEditorClass == 'furnace' and CurrentEditDef.MaterialID > 0 then
		SetItemIcon(editorIcon, CurrentEditDef.MaterialID);
        editorIcon:Show()
	end

	local tBase = modeditor.config[CurEditorClass][1];

	if CurEditorClass == 'craft' then
		getglobal("SingleEditorFrameBaseSetCommon"):Hide();
		getglobal("SingleEditorFrameBaseSetFurnace"):Hide();
		getglobal("SingleEditorFrameBaseSetCraft"):Show();

		--随身合成
		tBase.IsFollowMe = CurrentEditDef.IsFollowMe;
		if CurrentEditDef.IsFollowMe then
			getglobal("SingleEditorFrameBaseSetCraftBackpackCraftTickIcon"):Show();
		else
			getglobal("SingleEditorFrameBaseSetCraftBackpackCraftTickIcon"):Hide();
		end

		--配方合成物品
		t = tBase.Attr[1];
		local icon = getglobal("SingleEditorFrameBaseSetCraftResultIcon");
		if t.CurVal.id > 0 then
			icon:Show();
			SetItemIcon(icon, t.CurVal.id);
			local itemDef = ModEditorMgr:getItemDefById(t.CurVal.id);
			if not itemDef then
				itemDef = DefMgr:getItemDef(t.CurVal.id);
			end

			if itemDef then
				getglobal("SingleEditorFrameBaseSetCraftResultName"):SetText(itemDef.Name);
				getglobal("SingleEditorFrameBaseSetCraftResultDesc"):SetText(itemDef.Desc);
			end
		else
			icon:Hide();
			getglobal("SingleEditorFrameBaseSetCraftResultName"):SetText("");
			getglobal("SingleEditorFrameBaseSetCraftResultDesc"):SetText("");
		end

		getglobal("SingleEditorFrameBaseSetCraftResult"):SetClientID(1);

		--配方类型
		t = tBase.Attr[2];
		getglobal("SingleEditorFrameBaseSetCraftTypeName"):SetText(GetS(t.Name_StringID));
		local option = t.GetOption(t.CurVal, t.Options);
		if option then
			getglobal("SingleEditorFrameBaseSetCraftTypeBtnName"):SetText(GetS(option.Name_StringID));
			if option.Color then
				getglobal("SingleEditorFrameBaseSetCraftTypeBtnName"):SetTextColor(option.Color.r, option.Color.g, option.Color.b);
			else
				getglobal("SingleEditorFrameBaseSetCraftTypeBtnName"):SetTextColor(171, 84, 13);
			end
		else
			getglobal("SingleEditorFrameBaseSetCraftTypeBtnName"):SetText("");
		end
		getglobal("SingleEditorFrameBaseSetCraftType"):SetClientID(2);

		--生产数量
		t = tBase.Attr[3];
		getglobal("SingleEditorFrameBaseSetCraftProdNumName"):SetText(GetS(t.Name_StringID));

		local name = getglobal("SingleEditorFrameBaseSetCraftProdNum".."Name");
		local valFont = getglobal("SingleEditorFrameBaseSetCraftProdNum".."Val");
		local desc = getglobal("SingleEditorFrameBaseSetCraftProdNum".."Desc");
		local bar = getglobal("SingleEditorFrameBaseSetCraftProdNum".."Bar");

		bar:SetMinValue(t.Min);
		bar:SetMaxValue(t.Max);
		bar:SetValueStep(t.Step);
		local curVal = t.CurVal;
		bar:SetValue(curVal);
		name:SetText(GetS(t.Name_StringID));
		valFont:SetText(curVal);
		if t.GetDesc then
			desc:SetText(t.GetDesc(tonumber(curVal)));
		else
			desc:SetText("");
		end

		getglobal("SingleEditorFrameBaseSetCraftProdNum"):SetClientID(3);

		--合成材料
		t = tBase.Attr[4];
		for i=1, 6 do
			local icon = getglobal("SingleEditorFrameBaseSetCraftMaterial"..i.."Icon");
			local name = getglobal("SingleEditorFrameBaseSetCraftMaterial"..i.."Name");
			local del = getglobal("SingleEditorFrameBaseSetCraftMaterial"..i.."Del");
			local num = getglobal("SingleEditorFrameBaseSetCraftMaterial"..i.."Num");

			if t.CurVal[i] and t.CurVal[i].id > 0 then
				icon:Show();
				SetItemIcon(icon, t.CurVal[i].id);

				local itemDef = ModEditorMgr:getItemDefById(t.CurVal[i].id);
				if not itemDef then
					itemDef = DefMgr:getItemDef(t.CurVal[i].id);
				end

				if itemDef then
					name:SetText(itemDef.Name);
				end

				del:Show();
				num:Show();
				getglobal(num:GetName().."Val"):SetText(t.CurVal[i].num);
			else
				icon:Hide();
				name:SetText("");
				del:Hide();
				num:Hide();
			end

			getglobal("SingleEditorFrameBaseSetCraftMaterial"..i):SetClientID(4);
			getglobal("SingleEditorFrameBaseSetCraftMaterial"..i):SetClientUserData(0, i);
		end
	elseif CurEditorClass == 'furnace' then
		getglobal("SingleEditorFrameBaseSetCommon"):Hide();
		getglobal("SingleEditorFrameBaseSetCraft"):Hide();
		getglobal("SingleEditorFrameBaseSetFurnace"):Show();

		--熔炼材料
		t = tBase.Attr[1];
		local icon = getglobal("SingleEditorFrameBaseSetFurnaceMaterialIcon");
		if t.CurVal.id > 0 then
			icon:Show();
			SetItemIcon(icon, t.CurVal.id);
			local itemDef = ModEditorMgr:getItemDefById(t.CurVal.id);
			if not itemDef then
				itemDef = DefMgr:getItemDef(t.CurVal.id);
			end

			if itemDef then
				getglobal("SingleEditorFrameBaseSetFurnaceMaterialName"):SetText(itemDef.Name);
				getglobal("SingleEditorFrameBaseSetFurnaceMaterialDesc"):SetText(itemDef.Desc);
			end
		else
			icon:Hide();
			getglobal("SingleEditorFrameBaseSetFurnaceMaterialName"):SetText("");
			getglobal("SingleEditorFrameBaseSetFurnaceMaterialDesc"):SetText("");
		end
		getglobal("SingleEditorFrameBaseSetFurnaceMaterial"):SetClientID(1);

		--可否燃烧
		t = tBase.Attr[2];
		local name 		= getglobal("SingleEditorFrameBaseSetFurnaceCanBurn".."Name");
		local switchBtn = getglobal("SingleEditorFrameBaseSetFurnaceCanBurn".."Btn");

		name:SetText(GetS(t.Name_StringID));
		local state = t.CurVal and 1 or 0;
		SetSwitchBtnState(switchBtn:GetName(), state);
		getglobal("SingleEditorFrameBaseSetFurnaceCanBurn"):SetClientID(2);

		--提供热量
		t = tBase.Attr[3];
		if t.CanShow and t.CanShow() then
			getglobal("SingleEditorFrameBaseSetFurnaceHeat"):Show();
		else
			getglobal("SingleEditorFrameBaseSetFurnaceHeat"):Hide();
		end

		local name = getglobal("SingleEditorFrameBaseSetFurnaceHeat".."Name");
		local valFont = getglobal("SingleEditorFrameBaseSetFurnaceHeat".."Val");
		local desc = getglobal("SingleEditorFrameBaseSetFurnaceHeat".."Desc");
		local bar = getglobal("SingleEditorFrameBaseSetFurnaceHeat".."Bar");

		bar:SetMinValue(t.Min);
		bar:SetMaxValue(t.Max);
		bar:SetValueStep(t.Step);
		local curVal = t.CurVal;
		bar:SetValue(curVal);
		name:SetText(GetS(t.Name_StringID));
		valFont:SetText(curVal);
		if t.GetDesc then
			desc:SetText(t.GetDesc(tonumber(curVal)));
		else
			desc:SetText("");
		end

		getglobal("SingleEditorFrameBaseSetFurnaceHeat"):SetClientID(3);

		--烧炼获得
		t = tBase.Attr[4];
		local icon 	= getglobal("SingleEditorFrameBaseSetFurnaceResultIcon");
		local del 	= getglobal("SingleEditorFrameBaseSetFurnaceResultDel");
		if t.CurVal.id > 0 then
			icon:Show();
			del:Show();
			SetItemIcon(icon, t.CurVal.id);
			local itemDef = ModEditorMgr:getItemDefById(t.CurVal.id);
			if not itemDef then
				itemDef = DefMgr:getItemDef(t.CurVal.id);
			end

			if itemDef then
				getglobal("SingleEditorFrameBaseSetFurnaceResultName"):SetText(itemDef.Name);
				getglobal("SingleEditorFrameBaseSetFurnaceResultDesc"):SetText(itemDef.Desc);
			end
		else
			icon:Hide();
			del:Hide();
			getglobal("SingleEditorFrameBaseSetFurnaceResultName"):SetText("");
			getglobal("SingleEditorFrameBaseSetFurnaceResultDesc"):SetText("");
		end
		getglobal("SingleEditorFrameBaseSetFurnaceResult"):SetClientID(4);
	elseif CurEditorClass == 'plot' then
		--LLTODO:剧情基础设置页
		NpcPlotBaseParamSet(tBase);
 	else
		getglobal("SingleEditorFrameBaseSetCraft"):Hide();
		getglobal("SingleEditorFrameBaseSetFurnace"):Hide();
		getglobal("SingleEditorFrameBaseSetCommon"):Show();

		local name = getglobal("SingleEditorFrameBaseSetCommonNameEdit");
		local tip = getglobal("SingleEditorFrameBaseSetCommonDescTip");

		--名字
		name:SetText(CurrentEditDef.Name);
		Log("UpdateSingleEditorBaseSet: name = " .. CurrentEditDef.Name);

		--描述
		SingleEditDesc = CurrentEditDef.Desc;

		--LLDO:方块的描述和名字要通过对应的item拿
		if CurEditorClass == 'block' then
			--itemDef = DefMgr:getItemDef(CurrentEditDef.ID);
			--SingleEditDesc = itemDef.Desc;

			local itemDef = ModEditorMgr:getBlockItemDefById(CurrentEditDef.ID)
			if itemDef == nil then
				itemDef = ModEditorMgr:getItemDefById(CurrentEditDef.ID)
			end
			if itemDef == nil then
				itemDef = DefMgr:getItemDef(CurrentEditDef.ID)
			end

			name:SetText(itemDef.Name);		--名字
			SingleEditDesc = itemDef.Desc;	--描述
		end

		--LLDO:头顶名字
		if CurEditorClass == 'actor' then
			topName:Show();
			nameDisplay:Show();
			descDisplay:Show();
			if CurrentEditDef.NameDisPlay then
				getglobal("SingleEditorFrameBaseSetCommonNameDisplayShowIcon"):Show();
				getglobal("SingleEditorFrameBaseSetCommonNameDisplayHideIcon"):Hide();

			else
				getglobal("SingleEditorFrameBaseSetCommonNameDisplayShowIcon"):Hide();
				getglobal("SingleEditorFrameBaseSetCommonNameDisplayHideIcon"):Show();
			end

			if CurrentEditDef.DescDisplay then
				getglobal("SingleEditorFrameBaseSetCommonDescDisplayShowIcon"):Show();
				getglobal("SingleEditorFrameBaseSetCommonDescDisplayHideIcon"):Hide();
			else
				getglobal("SingleEditorFrameBaseSetCommonDescDisplayShowIcon"):Hide();
				getglobal("SingleEditorFrameBaseSetCommonDescDisplayHideIcon"):Show();
			end

			SetTopName(CurrentEditDef.NameDisPlay, CurrentEditDef.DescDisplay);
		end

		print("kekeke SingleEditDesc", SingleEditDesc)
		if SingleEditDesc == "" then
			tip:SetText(GetS(3959), 172, 150, 123);
		else
			tip:SetText(SingleEditDesc, 172, 150, 123);
		end	

		tBase.ResetEditorName = CurrentEditDef.Name;
		tBase.ResetEditorDesc = CurrentEditDef.Desc;

		--模型选项
		t = tBase.Attr[1];
		name = getglobal("SingleEditorFrameBaseSetCommonSelModelName");
		name:SetText(GetS(t.Name_StringID));
		print("kekeke singleeditorbaseset t", t);

		for i=1, 3 do
			local btn = getglobal("SingleEditorFrameBaseSetCommonSelModelBtn"..i);
			if i <= #(t.Boxes) then
				btn:Show();
				local del = getglobal(btn:GetName().."Del");
				local icon = getglobal(btn:GetName().."Icon");

				if t.CurVal[i] ~= "0" and t.CurVal[i] ~= "" then
					icon:Show();
	                if CurEditorClass == 'actor' then
	                	local modVal = math.floor(t.CurVal[1]/10000);
						local modelVal = t.CurVal[1] - math.floor(t.CurVal[1]/10000) * 10000;
						if modVal == 2 then --皮肤
							local skinDef = DefMgr:getRoleSkinDef(modelVal);
							if skinDef then
								icon:SetTexture("ui/roleicons/"..skinDef.Head..".png", true);
							end
						else
					    	icon:SetTexture("ui/roleicons/"..modelVal..".png", true);
					    end
	                elseif CurEditorClass == 'item' then
	                    SetItemIcon(icon, CurrentEditDef.ID);
	                elseif CurEditorClass == 'block' then
	                	--LLDO:方块
	                	SetItemIcon(icon, CurrentEditDef.ID);
	                end
				else
					icon:Hide();
				end

				if t.Boxes[i].NotShowDel then
					del:Hide();
				end
			else
				btn:Hide();
			end
		end 

	    getglobal("SingleEditorFrameBaseSetCommonModelScale"):Hide();
		if CurEditorClass == 'actor' then
			--模型大小选项
			t = tBase.Attr[2];
			
			local name = getglobal("SingleEditorFrameBaseSetCommonModelScale".."Name");
			local valFont = getglobal("SingleEditorFrameBaseSetCommonModelScale".."Val");
			local desc = getglobal("SingleEditorFrameBaseSetCommonModelScale".."Desc");
			local bar = getglobal("SingleEditorFrameBaseSetCommonModelScale".."Bar");

			bar:SetMinValue(t.Min);
			bar:SetMaxValue(t.Max);
			bar:SetValueStep(t.Step);
			local curVal = t.CurVal;
			print('Slider ModelScale SetCurVal', curVal);
			bar:SetValue(curVal);
			name:SetText(GetS(t.Name_StringID));
			valFont:SetText(curVal);
			if t.GetDesc then
				desc:SetText(t.GetDesc(tonumber(curVal)));
			else
				desc:SetText("");
			end

	        getglobal("SingleEditorFrameBaseSetCommonModelScale"):Show()
			UpdateEditorModelScale()
		end
	end
end

--------------------------------------------------------------------------------------------------------------------------
--singleedit:剧情基础设置页
function NpcPlotBaseParamSet(tBase)
	Log("NpcPlotBaseParamSet:");
	getglobal("SingleEditorFrameBaseSetNPCPlotIconBtn1Del"):Hide();
	getglobal("SingleEditorFrameBaseSetNPCPlotIconBtn1Num"):Hide();
	getglobal("SingleEditorFrameBaseSetNPCPlotIconBtn1Name"):Hide();
	getglobal("SingleEditorFrameBaseSetNPCPlotTargetBtn1Del"):Hide();
	getglobal("SingleEditorFrameBaseSetNPCPlotTargetBtn1Num"):Hide();
	getglobal("SingleEditorFrameBaseSetNPCPlotTargetBtn1Name"):Hide();
	getglobal("SingleEditorFrameBaseSetNPCPlot"):Show();

	--1. 名字编辑框
	local editName = getglobal("SingleEditorFrameBaseSetNPCPlotNameEditEdit");
	editName:SetText(tBase.Attr[1].CurVal);

	--2. 图标
	local icon = getglobal("SingleEditorFrameBaseSetNPCPlotIconBtn1Icon");
	local strType = tBase.Attr[2].CurVal.id;
	local index = string.find(strType, "_");
	local id = string.sub(strType, index + 1, -1);
	Log("strType = " .. strType .. ", index = " .. index .. ", id = " .. id);

	if id and tonumber(id) > 0 then
		if string.find(strType, "mob") then
			--生物
			icon:SetTexture("ui/roleicons/"..id..".png", true);
		else
			--道具
	    	SetItemIcon(icon, id);
		end
	end

	--2.2 任务id
	if CurrentEditDef then
		Log("Load CreateTaskIDs:");
		local num = CurrentEditDef:getCreateTaskIDNum();
		local TaskIDs = {};
		if num > 0 then
			for i = 1, num do
				local taskid = CurrentEditDef:getCreateTaskID(i - 1);
				table.insert(TaskIDs, taskid);
			end
		end
		tBase.Attr[13].CurVal = TaskIDs;
		var_dump(TaskIDs);

		--2.3 触发目标
		local InteractID = CurrentEditDef.InteractID;
		tBase.Attr[5].CurVal = {id = InteractID};
		Log("plotID = " .. CurrentEditDef.ID);
		Log("InteractID = " .. InteractID);
		if InteractID > 0 then
			Log("InteractID:111:");
			local def = ModEditorMgr:getMonsterDefById(InteractID) or DefMgr:getMonsterDef(InteractID);
			if def then
				Log("InteractID:222:");
				getglobal("SingleEditorFrameBaseSetNPCPlotTargetBtn1Del"):Show();
				getglobal("SingleEditorFrameBaseSetNPCPlotTargetBtn1Icon"):Show();
				getglobal("SingleEditorFrameBaseSetNPCPlotTargetBtn1Icon"):SetTexture("ui/roleicons/".. def.Icon ..".png", true);
			end
		else
			Log("InteractID:333:");
			getglobal("SingleEditorFrameBaseSetNPCPlotTargetBtn1Del"):Hide();
			getglobal("SingleEditorFrameBaseSetNPCPlotTargetBtn1Icon"):Hide();
		end
	end

	--3. 前置条件
	if CurrentEditDef then
		Log("LoadCondition:");
		local condition = tBase.Attr[3];
		local num = CurrentEditDef:getConditionNum();
		if num > 0 then
			local def = CurrentEditDef:getConditionDef(0);	--只会保存一个
			condition.CurVal = def.Type;
			Log("condition.CurVal = " .. condition.CurVal);
			if def.Type == 1 then
				--1. 前置任务
				local idNum = def:GetTaskIDsNum();
				for i = 0, idNum - 1 do
					tBase.Attr[6 + i].CurVal = def:GetTaskIDByIndex(i);
					Condition_LoadTaskList(tBase.Attr[6 + i]);
				end
			elseif def.Type == 2 then
				--2. 前置时间
				tBase.Attr[9].CurVal = def.StartTime;
				tBase.Attr[10].CurVal = def.EndTime;
			elseif def.Type == 3 then
				--3. 拥有道具
				tBase.Attr[11].CurVal = {id = def.ItemID, num = 1};
				tBase.Attr[12].CurVal = def.ItemNum;
			else

			end
		end
		Log("num = " .. num);
		var_dump(condition);
	end

	local condition = getglobal("SingleEditorFrameBaseSetNPCPlotConditionBtnName");
	local CurVal = tBase.Attr[3].CurVal;
	local Options = tBase.Attr[3].Options;
	local option = tBase.Attr[3].GetOption(CurVal, Options);
	if option then
		local Name_StringID = option.Name_StringID;
		condition:SetText(GetS(Name_StringID));
	end
	ConditionOptionCallbackUI();

	--4. 剧情对话
	--加载剧情对话
	getglobal("SingleEditorFrameBaseSetNPCPlotTalkBtnName"):SetText(GetS(11027));
	if CurrentEditDef then
		Log("111OK:");
		tBase.Attr[4].Dialogues = {};
		local Dialogues = tBase.Attr[4].Dialogues;
		local num = CurrentEditDef:getDialogueNum();
		Log("222num = " .. num);
		for i = 1, num do
			local dialoguesDef = CurrentEditDef:getDialogueDef(i - 1);

			if dialoguesDef then
				--回答列表
				local AnswersList = {};
				local numAnswers = dialoguesDef:getAnswerNum();
				Log("333numAnswers = " .. numAnswers);
				for j = 1, 4 do
					local answerDef = dialoguesDef:getAnswerDef(j - 1);
					if answerDef then
						Log("444answerDef, OK:");
						table.insert(AnswersList, {
							Text = ConvertDialogueStr(answerDef.Text),
							FuncType = answerDef.FuncType,
							Val = answerDef.Val,
						});

						--把任务id加到createid, 因为新创剧情的时候, 有可能已经自带任务.
						if answerDef.FuncType == 3 and answerDef.Val > 0 then
							Log("AddCreateId:");
							NpcTask_SaveCreateTaskId2Plot(answerDef.Val);
						end
					else
						table.insert(AnswersList, {
							Text = "",
							FuncType = 0,
							Val = 0,
						})
					end
				end

				--对话列表
				Log("555dialoguesDef, OK:");
				table.insert(Dialogues, {
					ID = dialoguesDef.ID,
					Text = ConvertDialogueStr(dialoguesDef.Text),
					Action = dialoguesDef.Action,
					Sound = dialoguesDef.Sound,
					Effect = dialoguesDef.Effect,
					Answers = AnswersList,
				});
			end
		end

		var_dump(tBase.Attr[4]);
	end

	--5. 剧情任务
	--加载任务
	NpcTask_ReflashTask();
end

--重新加载任务
function NpcTask_ReflashTask()
	--重新扫描任务插件
	ModEditorMgr:ReLoadNpcTaskMod();
	ModMgr:flushMods();

	--(1) 加载原有任务, 这里已经包含了插件库中自定义的
	Log("LoadNpcTask:");
	local TaskSet = modeditor.config.plot[2].TaskSet;
	TaskSet.NpcTask = {};
	TaskSet.NpcTask = NpcTask_LoadAllTask();
	var_dump(TaskSet.NpcTask);
	--初始化
	NpcTaskParam_Init(TaskSet.NpcTask);
end

function SingleEditorFrameBaseSetNPCPlotNameEdit_OnEnterPressed()

end

--optionBtn:选项按钮:点击打开选项面板,参考"NewEditorOptionTemplateBtn_OnClick"
function NewSingleOptionBtnTemplate_OnClick()
	-- local index = this:GetParentFrame():GetClientID();
	-- local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];
	-- CurEditorUIName = this:GetName();
	-- if t.Type == "Option" then
	-- 	SetEditorOptionFrame(t.Options, GetS(t.Name_StringID), GetS(t.Desc_StringID));
	-- elseif t.Type == "MultiOption" then
	-- 	SetEditorMultiOptionFrame(t.GetOptions(), GetS(t.Name_StringID), GetS(t.Desc_StringID), t.CurVal);
	-- end

	local index = this:GetClientID();
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr[index];

	CurEditorUIName = this:GetName();
	if t.Type == "Option" then
		SetEditorOptionFrame(t.Options, GetS(t.Name_StringID), GetS(t.Desc_StringID));
	elseif t.Type == "PlotConditionTask" then
		--LLTODO:前置条件->前置任务选择面板
		NpcTalk_OpenTaskSelectOptionFrame(t);
	elseif t.Type == "PlotTalk" then
		--对话
		OpenNpcTakSetFrame(t.Dialogues, 1);
	elseif t.Type == "MultiOption" then
		SetEditorMultiOptionFrame(t.GetOptions(), GetS(t.Name_StringID), GetS(t.Desc_StringID), t.CurVal);
	end

end
--------------------------------------------------------------------------------------------------------------------------

function SetTopName(nameDisplay, descDisplay)
	print("kekeke SetTopName", getglobal("SingleEditorFrameBaseSetCommonNameDisplayShowIcon"):IsShown(), getglobal("SingleEditorFrameBaseSetCommonDescDisplayShowIcon"):IsShown());
	local topName = getglobal("SingleEditorFrameBaseSetTopName");
	if CurEditorClass == 'actor' then
		local topNameText = "";
		if getglobal("SingleEditorFrameBaseSetCommonNameDisplayShowIcon"):IsShown() or nameDisplay then
			topNameText = getglobal("SingleEditorFrameBaseSetCommonNameEdit"):GetText();
			l_NameDisplay = true;
		else
			l_NameDisplay = false;
		end
		if  (getglobal("SingleEditorFrameBaseSetCommonDescDisplayShowIcon"):IsShown() or descDisplay) then
			l_DescDisplay = true;
			if SingleEditDesc ~= "" then
				topNameText = topNameText.."	#c30C22C<"..SingleEditDesc..">";
			end
		else
			l_DescDisplay = false;
		end
		topName:SetText(topNameText);
	end
end

-----------------------------------SingleEditorBaseSetCraft-----------------------
function SingleEditorBaseSetCraft_OnLoad()
	local resultUIName = "SingleEditorFrameBaseSetCraftResult";
	getglobal(resultUIName.."Del"):Hide();
	getglobal(resultUIName.."Num"):Hide();

	getglobal("SingleEditorFrameBaseSetCraftProdNumLeftBtn"):SetPoint("topleft", "SingleEditorFrameBaseSetCraftProdNum", "topleft", 300, 0)
	getglobal("SingleEditorFrameBaseSetCraftProdNumBar"):SetWidth(217);
	getglobal("SingleEditorFrameBaseSetCraftProdNumBarBkg"):SetWidth(217);
	getglobal("SingleEditorFrameBaseSetCraftProdNumDesc"):Hide();

	for i=1, 2 do
		for j=1, 3 do
			local index = (i-1)*3 + j;
			local materialUI = getglobal("SingleEditorFrameBaseSetCraftMaterial"..index);
			materialUI:SetPoint("topleft", "SingleEditorFrameBaseSetCraftMaterialBkg", "topleft", 89+(j-1)*155, 48+(i-1)*118);
		end
	end
end

function SingleEditorBaseSetCraftBackpackCraft_OnClick()
	local tBase = modeditor.config[CurEditorClass][1];
	if tBase.IsFollowMe then
		getglobal("SingleEditorFrameBaseSetCraftBackpackCraftTickIcon"):Hide();
		tBase.IsFollowMe = false;
	else
		getglobal("SingleEditorFrameBaseSetCraftBackpackCraftTickIcon"):Show();
		tBase.IsFollowMe = true;
	end
end

-----------------------------------SingleEditorBaseSetCraft-----------------------
function SingleEditorBaseSetFurnace_OnLoad()
	local resultUIName = "SingleEditorFrameBaseSetFurnaceMaterial";
	getglobal(resultUIName.."Del"):Hide();
	getglobal(resultUIName.."Num"):Hide();

	getglobal("SingleEditorFrameBaseSetFurnaceCanBurnBtn"):SetPoint("left", "SingleEditorFrameBaseSetFurnaceCanBurn", "left", 310, 0);

	getglobal("SingleEditorFrameBaseSetFurnaceHeatLeftBtn"):SetPoint("topleft", "SingleEditorFrameBaseSetFurnaceHeat", "topleft", 315, 0)
	getglobal("SingleEditorFrameBaseSetFurnaceHeatBar"):SetWidth(217);
	getglobal("SingleEditorFrameBaseSetFurnaceHeatBarBkg"):SetWidth(217);
	getglobal("SingleEditorFrameBaseSetFurnaceHeatDesc"):SetPoint("left", "SingleEditorFrameBaseSetFurnaceHeatVal", "right", -14, 0)

	getglobal("SingleEditorFrameBaseSetFurnaceResultNum"):Hide();
end
-----------------------------------SingleEditorBaseSetCommon-----------------------

function UpdateEditorModelScale()
	local scale = modeditor.config[CurEditorClass][1].Attr[2].CurVal * 0.8;
	local body = getglobal("NewEditorModelView"):getActorbody();
	if body then
		body:setScale(scale);
	end
end

function SingleEditorBaseSetNameEdit_OnFocusLost()
	SetTopName();
end


function SingleEditorBaseSetNameEdit_OnTabPressed()
	SetCurEditBox("SingleEditorBaseSetDescEdit");
end

function SingleEditorBaseSetDescEdit_OnFocusLost()
	local text = this:GetText();
	this:SetText("");
	SingleEditDesc = text;
	getglobal("SingleEditorFrameBaseSetCommonDescTip"):Show();
	if text == "" then
		getglobal("SingleEditorFrameBaseSetCommonDescTip"):SetText(GetS(3959), 172, 150, 123);
	else
		getglobal("SingleEditorFrameBaseSetCommonDescTip"):SetText(text, 172, 150, 123);
	end

	SetTopName();
end

function SingleEditorBaseSetDescEdit_OnFocusGained()
	this:Show();
	this:SetText(SingleEditDesc);
	getglobal("SingleEditorFrameBaseSetCommonDescTip"):Hide();
end

function SingleEditorBaseSetDescEdit_OnTabPressed()
	SetCurEditBox("SingleEditorBaseSetNameEdit");
end

function SingleEditorBaseSetTopNameDisplay()
	if getglobal(this:GetName().."ShowIcon"):IsShown() then
		getglobal(this:GetName().."ShowIcon"):Hide();
		getglobal(this:GetName().."HideIcon"):Show();
	else
		getglobal(this:GetName().."HideIcon"):Hide();
		getglobal(this:GetName().."ShowIcon"):Show();
	end

	SetTopName();
end
----------------------------------	SingleEditorBaseSet	End	---------------------------------	

function SingleEditorInteractionHelpBtn_OnClick()
	if CurTabIndex == 5 then

		getglobal("MyModsEditorHelpFrame"):Show();
		--标题
		getglobal("MyModsEditorHelpFrameTitle"):SetText(GetS(11202));

		--内容
		getglobal("ModsEditorHelpBoxContent"):SetText(GetS(11203), 140, 103, 84);
	end
end

function SingleEditorFrameCloseBtn_OnClick()
	getglobal("SingleEditorFrame"):Hide();
	SetModBoxsDeals(true);
end

function SingleEditorFrameHelpBtn_OnClick()
	if not AccountManager:getNoviceGuideState("ploteditguidhelp") then
		AccountManager:setNoviceGuideState("ploteditguidhelp", true);
		getglobal("SingleEditorFrameHelpBtnGuide"):Hide();
	end

	if CurEditorClass == "plot" then
		Log("plot:Help:");
		getglobal("MyModsEditorHelpFrame"):Show();
		getglobal("MyModsEditorHelpFrameTitle"):SetText(GetS(11039));
		getglobal("ModsEditorHelpBoxContent"):SetText(GetS(11040), 140, 103, 84);
	end
end

function SingleEditorFrameHelpBtnGuide_OnClick()
	AccountManager:setNoviceGuideState("ploteditguidhelp", true);
	getglobal("SingleEditorFrameHelpBtnGuide"):Hide();
end

function SingleEditorFrameSaveBtn_OnClick()
print("---------------------------------------------I am new", CurEditorClass, CurrentEditDef, CurEditorIsCopied)
	if CurEditorClass == "plot" then
		--剧情:检查名字是否合法
		local defName = getglobal("SingleEditorFrameBaseSetNPCPlotNameEditEdit"):GetText();
		if CheckFilterString(defName) then return end
		if defName == "" then
			MessageBox(4, GetS(3936));
			return;
		end
	elseif CurEditorClass ~= 'craft' and CurEditorClass ~= 'furnace' then
		local defName = getglobal("SingleEditorFrameBaseSetCommonNameEdit"):GetText();
		if CheckFilterString(defName) then return end
		if defName == "" then
			MessageBox(4, GetS(3936));
			return;
		end
	end

	local isCreate = false;  --is create or modify
	local success = false;

	if CurEditorClass == 'actor' then
		if CheckFilterString(SingleEditDesc) then return end
		if CheckFilterString(getglobal("SingleEditorInteractionDialogueEdit"):GetText()) then return end
		if CurrentEditDef.ID == 4000 and (modeditor.config.actor[1].Attr[1].CurVal[1] == '0' or modeditor.config.actor[1].Attr[1].CurVal[1] == "") then
			MessageBox(4, GetS(3643));
			return;
		end

		isCreate = (ModEditorMgr:getMonsterDefById(CurrentEditDef.ID) == nil);
		local def = nil;
		if isCreate or CurEditorIsCopied then
			--local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID;
			def = ModEditorMgr:addMonsterDef(CurrentEditDef.ID, CurEditorIsCopied);
            def.ModDescInfo.filename = CurrentEditDef.EnglishName
		else
			def = CurrentEditDef;
		end
		if def == nil then return; end

		local dataStr = NewSingleEditorSave(def);
		local result = ModEditorMgr:requestCreateActor(dataStr, CurrentEditDef.EnglishName);
		if result then
			ShowGameTips(GetS(3940), 3);
			success = true;

			if CurEditorIsCopied then
				def.EnglishName = CurrentEditDef.EnglishName;
				CurrentEditDef = def;
				CurEditorIsCopied = false;
			end

			UpdateEditorSlot();
		else
			ShowGameTips(GetS(3941), 3);
		end
	elseif CurEditorClass == 'block' then
		--LLDO:加上block
		Log("SingleEditorFrameSaveBtn_OnClick: CurEditorClass = block");
		isCreate = (ModEditorMgr:getBlockDefById(CurrentEditDef.ID) == nil);
		
		local def = nil
		local itemDef = nil
		local is_new = false
		if isCreate or CurEditorIsCopied then        
		    --local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID;
			def = ModEditorMgr:addBlockDef(CurrentEditDef.ID, CurEditorIsCopied);
		else
			def = CurrentEditDef;
		end
		if def == nil then return; end
		
		--id = def.ItemID > 0 and def.ItemID or id;
		itemDef = ModEditorMgr:getBlockItemDefById(def.ID)
		if itemDef == nil then
			itemDef = ModEditorMgr:addBlockItemDef(CurrentEditDef.ID, def.ID);
            itemDef.ModDescInfo.filename = CurrentEditDef.EnglishName
			is_new = true
		end
		
        -- 新版方块item部分的数据和Block一起保存
		--local dataStr1, dataStr2 = SingleEditorSaveBlockExtend(def, itemDef);
        local dataStr = SingleEditorSaveBlockExtend2(def, itemDef);
		local result = ModEditorMgr:requestCreateBlock(dataStr, CurrentEditDef.EnglishName);
		if is_new then
			--MessageBox(4, "dd00:"..CurrentEditDef.EnglishName)	
			def.Name = CurrentEditDef.EnglishName
		end
		--ModEditorMgr:requestCreateItem(dataStr2, CurrentEditDef.EnglishName);

		if result then
			ShowGameTips(GetS(3940), 3);
			success = true;

			if CurEditorIsCopied then
				def.EnglishName = CurrentEditDef.EnglishName;
				CurrentEditDef = def;
				CurEditorIsCopied = false;
			end

			UpdateEditorSlot();
		else
			ShowGameTips(GetS(3941), 3);
		end
    elseif CurEditorClass == 'item' then
		if CheckFilterString(SingleEditDesc) then return end
		if (modeditor.config.item[1].Attr[1].CurVal[1] == '0' or modeditor.config.item[1].Attr[1].CurVal[1] == "") then
			MessageBox(4, GetS(3643));
			return;
		end
		
		isCreate = (ModEditorMgr:getItemDefById(CurrentEditDef.ID) == nil);
		local def = nil;
		if isCreate or CurEditorIsCopied then
			--local id = CurrentEditDef.CopyID > 0 and CurrentEditDef.CopyID or CurrentEditDef.ID;
			def = ModEditorMgr:addItemDef(CurrentEditDef.ID, CurEditorIsCopied);
            def.ModDescInfo.filename = CurrentEditDef.EnglishName
		else
			def = CurrentEditDef;
		end
		if def == nil then return end

print("kkkkkk haha ModelRelevantID = ", ModelRelevantID)

		local dataStr = NewSingleEditorSave(def);
print("dataStr =", dataStr);
		local result = ModEditorMgr:requestCreateItem(dataStr, CurrentEditDef.EnglishName);

		if result then
			ShowGameTips(GetS(3940), 3);
			success = true;

			if CurEditorIsCopied then
				def.EnglishName = CurrentEditDef.EnglishName;
				CurrentEditDef = def;
				CurEditorIsCopied = false;
			end

			UpdateEditorSlot();
		else
			ShowGameTips(GetS(3941), 3);
		end	
	elseif CurEditorClass == 'craft' then
		if modeditor.config.craft[1].Attr[1].CurVal.id == 0 then	--合成物品要有
			MessageBox(4, GetS(1239));
			return;
		end
		
		local hasMaterial = false;
		for k, v in pairs(modeditor.config.craft[1].Attr[4].CurVal) do
			if v.id > 0 then
				hasMaterial = true;
				break;
			end
		end
		if not hasMaterial then	--合成材料要有
			MessageBox(4, GetS(1240));
			return;
		end

		isCreate = (ModEditorMgr:getCraftingDefById(CurrentEditDef.ID) == nil);
		local def = nil;
		if isCreate or CurEditorIsCopied then
			def = ModEditorMgr:addCraftingDef(CurrentEditDef.ID, CurEditorIsCopied);
            def.ModDescInfo.filename = CurrentEditDef.EnglishName
		else
			def = CurrentEditDef;
		end
		if def == nil then return; end

		local dataStr = NewSingleEditorSave(def);
		local result = ModEditorMgr:requestCreateCrafting(dataStr, CurrentEditDef.EnglishName);
		if result then
			ShowGameTips(GetS(3940), 3);
			success = true;

			if CurEditorIsCopied then
				def.EnglishName = CurrentEditDef.EnglishName;
				CurrentEditDef = def;
				CurEditorIsCopied = false;
			end

			UpdateEditorSlot();
		else
			ShowGameTips(GetS(3941), 3);
		end
	elseif CurEditorClass == 'furnace' then
		if modeditor.config.furnace[1].Attr[1].CurVal.id == 0 then	--熔炼材料要有
			MessageBox(4, GetS(1249));
			return;
		end

		isCreate = (ModEditorMgr:getFurnaceDefById(CurrentEditDef.ID) == nil);

		local def = nil;
		if isCreate or CurEditorIsCopied then
			def = ModEditorMgr:addFurnaceDef(CurrentEditDef.ID, CurEditorIsCopied);
            def.ModDescInfo.filename = CurrentEditDef.EnglishName
		else
			def = CurrentEditDef;
		end
		if def == nil then return; end

		local dataStr = NewSingleEditorSave(def);
		local result = ModEditorMgr:requestCreateFurnace(dataStr, CurrentEditDef.EnglishName);
		if result then
			ShowGameTips(GetS(3940), 3);
			success = true;

			if CurEditorIsCopied then
				def.EnglishName = CurrentEditDef.EnglishName;
				CurrentEditDef = def;
				CurEditorIsCopied = false;
			end

			UpdateEditorSlot();
		else
			ShowGameTips(GetS(3941), 3);
		end
	elseif CurEditorClass == 'plot' then
		--LLTODO:保存, 剧情设置
		isCreate = (ModEditorMgr:getNpcPlotDefById(CurrentEditDef.ID) == nil);
		local def = nil;
		if isCreate or CurEditorIsCopied then
			def = ModEditorMgr:addNpcPlotDef(CurrentEditDef.ID, CurEditorIsCopied);
            def.ModDescInfo.filename = CurrentEditDef.EnglishName
		else
			def = CurrentEditDef;
		end
		if def == nil then return; end

		if string.len(CurrentEditDef.EnglishName) == 0 then
			CurrentEditDef.EnglishName = os.time();
		end

		--1. 剧情名称
		modeditor.config.plot[1].Attr[1].CurVal = getglobal("SingleEditorFrameBaseSetNPCPlotNameEditEdit"):GetText();
		Log("LLTODO:SavePlot:");
		var_dump(modeditor.config.plot[1].Attr);
		local dataStr = NewSingleEditorSave(def);
		local result = ModEditorMgr:requestCreatePlot(dataStr, CurrentEditDef.EnglishName);
		if result then
			success = true;

			if CurEditorIsCopied then
				def.EnglishName = CurrentEditDef.EnglishName;
				CurrentEditDef = def;
				CurEditorIsCopied = false;
			end

			--重新加载plot插件
			ModEditorMgr:ReLoadNpcPlotMod();

			UpdateEditorSlot();

			if NpcTalk_IsSavePlotWhenDeleteTask() then
				Log("SavePlotWhenDeleteTask_111:");
				NpcTalk_InitIsSavePlotWhenDeleteTaskFlag();
				return;
			end

			ShowGameTips(GetS(3940), 3);
		else
			ShowGameTips(GetS(3941), 3);
		end
	end

	if isCreate then  --创建组件
		local componentType = CurEditorClass;

		local editmode = 0;
		local f1 = FrameStack.findLastFrame('MyModsEditorFrame');
		if f1 then
			editmode = f1.editmode;
		end

		local preveditmode = 0;
		local f0 = FrameStack.findLastFrameBefore('MyModsEditorFrame', f1);
		if f0 then
			preveditmode = f0.editmode;
		end

		statisticsGameEvent(503, '%s', componentType, '%d', editmode, '%d', preveditmode);

		if editmode == 1 then
			f1.haveModified = true;
		end

        ModEditorMgr:requestSaveUserModAllocatedId()
	else  --修改组件

		local editmode = 0;
		local f1 = FrameStack.findLastFrame('MyModsEditorFrame');
		if f1 then
			editmode = f1.editmode;
		end
		if editmode == 1 then
			f1.haveModified = true;
		end
	end
	
	if success then
		local editorFrame = FrameStack.findLastFrame('MyModsEditorFrame');
		if editorFrame then
			editorFrame.blinkOnShow = {
				blockFileNames = iif(CurEditorClass=='block', {[CurrentEditDef.EnglishName]=true}, {}),
				actorFileNames = iif(CurEditorClass=='actor', {[CurrentEditDef.EnglishName]=true}, {}),
				itemFileNames = iif(CurEditorClass=='item', {[CurrentEditDef.EnglishName]=true}, {}),
				plotFileNames = iif(CurEditorClass=='plot', {[CurrentEditDef.EnglishName]=true}, {}),
			};
		end

		Log("LLLLLL");
		var_dump("editorFrame.blinkOnShow");

		if editorFrame then
			getglobal("SingleEditorFrame"):Hide();
			getglobal("MyModsEditorFrame"):Show();
		end
	end
end

function NewSingleEditorSave(editDef, bIsSaveNpcTask)
print("-------------------------------------------- NewSingleEditorSave", CurEditorClass, CurrentEditDef, CurEditorIsCopied)
	local t_info = {mod_desc={}, property={}, foreign_ids={}};
	
	if CurEditorClass == 'craft' then
		t_info.property["is_followme"] = modeditor.config[CurEditorClass][1].IsFollowMe;
		editDef.IsFollowMe = modeditor.config[CurEditorClass][1].IsFollowMe;
	elseif CurEditorClass ~= 'furnace' then
		local name = getglobal("SingleEditorFrameBaseSetCommonNameEdit"):GetText();
		t_info.property["name"] = name;
		editDef.Name = name;

		if CurEditorClass == 'item' then
			t_info.property["describe"] = SingleEditDesc;
		else
			t_info.property["desc"] = SingleEditDesc;
		end
		editDef.Desc = SingleEditDesc;	 

		if CurEditorClass == 'actor' then
			t_info.property["name_display"] = l_NameDisplay
			t_info.property["desc_display"] = l_DescDisplay;

			editDef.NameDisPlay = l_NameDisplay;
			editDef.DescDisplay = l_DescDisplay;
		end
	end

	t_info.property["id"] = editDef.ID;
	if CurEditorIsCopied or editDef.CopyID > 0 then
		t_info.property["copyid"] = editDef.CopyID;
	end
 
    -- 插件描述信息
    if string.len(editDef.ModDescInfo.version) == 0 then
        t_info.mod_desc["version"] = ModMgr:getCurUserModVersion()
    else
        t_info.mod_desc["version"] = editDef.ModDescInfo.version
    end
    if string.len(editDef.ModDescInfo.author) == 0 then
        t_info.mod_desc["author"] = AccountManager:getUin()
    else
        t_info.mod_desc["author"] = editDef.ModDescInfo.author
    end
    if string.len(editDef.ModDescInfo.uuid) == 0 then
        t_info.mod_desc["uuid"] = ModEditorMgr:getCurrentEditModDesc().uuid
    else
        t_info.mod_desc["uuid"] = editDef.ModDescInfo.uuid
    end
    if string.len(editDef.ModDescInfo.filename) == 0 then
        t_info.mod_desc["filename"] = CurrentEditDef.EnglishName
    else
        t_info.mod_desc["filename"] = editDef.ModDescInfo.filename
    end

	if CurEditorClass == 'actor' then
		--插入dialogue内容
		t_info.property["dialogue"] = CurrentEditDef.Dialogue;

		--AI	
		local t_AI = GetEditAIInfo();
		print("kekeke GetEditAIInfo", t_AI);
		t_info.set_ai = t_AI;
    elseif CurEditorClass == 'item' then
		--icon
		if ModelRelevantID > 0 then
			editDef.Icon = "*"..ModelRelevantID;
			t_info.property["icon"] = "*"..ModelRelevantID;
		elseif CurrentEditDef.Icon and CurrentEditDef.Icon ~= "" and string.find(CurrentEditDef.Icon, "%*") then
			editDef.Icon = CurrentEditDef.Icon;
			t_info.property["icon"] = CurrentEditDef.Icon;
		elseif CurEditorIsCopied then
			editDef.Icon = "*"..CurrentEditDef.ID;
			t_info.property["icon"] = "*"..CurrentEditDef.ID;
		end
		--model
		if ModelRelevantID > 0 then
			editDef.Model = "*"..ModelRelevantID;
			t_info.property["model"] = "*"..ModelRelevantID;
		elseif CurrentEditDef.Model and CurrentEditDef.Model ~= "" and string.find(CurrentEditDef.Model, "%*") then
			editDef.Model = CurrentEditDef.Model;
			t_info.property["model"] = CurrentEditDef.Model;
		elseif CurEditorIsCopied then
			editDef.Model = "*"..CurrentEditDef.ID;
			t_info.property["model"] = "*"..CurrentEditDef.ID;
		end
	end

	if bIsSaveNpcTask then
		--LLTODO:剧情编辑任务保存
		for i=1, 5 do
			local t = modeditor.config[CurEditorClass][i];
			if t and t.Attr then
				Log("SaveTask:CurEditorClass = " .. CurEditorClass .. ", i = " .. i);
				local attrList = t.Attr;
				for j = 1, #attrList do
					--任务的保存函数叫"TaskSave".
					if attrList[j].TaskSave then
						attrList[j].TaskSave(attrList[j], editDef, t_info.property);
					end
				end
			end
		end
	else
		for i=1, 5 do
			local t = modeditor.config[CurEditorClass][i];
			if t and t.Attr then
				t = t.Attr;

				for j=1, #(t) do
	                --AddDef
	                if CurEditorClass ~= 'actor' and t[j].Type == 'NoUI' and t[j].AddDef then
					    t[j].AddDef(t[j].CurVal, editDef.ID, editDef.CopyID);
					end

	                --Save
					if t[j].Save then
						if t[j].SaveType == 'AI' then
							t[j].Save(t[j], t_info.set_ai);
						elseif t[j].SaveType == 'DefAndAI' then
							t[j].Save(t[j], editDef, t_info.property, t_info.set_ai);
						else
	                        if (CurEditorClass == 'item' and ( not t[j].CanShow or t[j].CanShow(CurrentEditDef))) or CurEditorClass == 'actor' or CurEditorClass == 'craft' or CurEditorClass == 'furnace' or CurEditorClass == 'plot' then
							    t[j].Save(t[j], editDef, t_info.property);

							    if t[j].Type == "EditBox" and t[j].ENName == "Name" then
							    	Log("XXXXEditBoxName:");
							    	var_dump(t_info.property);
							    end
	                        end
						end
					end
				end
			end
		end
	end


--print('kkkkkkkkkkkkkkkkkkkkkkkkkkkkkkkk')
--print(t_info)

	if CurEditorClass == 'actor' then
        --插入特性AI
        for i=1,#(t_CurSelectedFeature) do
            table.insert(t_info.set_ai, t_CurSelectedFeature[i])
        end
		SaveEditorSelAI(editDef, t_info.set_ai);
        
        --保存特性AI的外部ID
        for i=1,#(OpenAiTable.TempForeignIds) do
            ModEditorMgr:setActorForeignId(editDef, OpenAiTable.TempForeignIds[i].id, OpenAiTable.TempForeignIds[i].key)
        end
        t_info.foreign_ids = loadstring("return "..ModEditorMgr:getActorForeignIds(editDef))()
    elseif CurEditorClass == 'item' then 
		--转换下t_info.itemskills成游戏用的格式
		local newItemSkillTable = {};
		local newItemSkillTableChange = {};
		for i=1,#(t_CurSelectedFeature) do
            table.insert(newItemSkillTable, t_CurSelectedFeature[i])
        end
		for i=1, #(newItemSkillTable) do
			table.insert(newItemSkillTableChange, ItemSkillTable.saveToGameTable(newItemSkillTable[i]));
		end
		if #(newItemSkillTableChange) > 0 then
			t_info.itemskills = newItemSkillTableChange;
			SaveEditorSelItemSkill(editDef, t_info.itemskills);
		else
			ModEditorMgr:clearItemSkillID(editDef.ID);
		end
		
        --保存特性AI的外部ID
        for i=1,#(ItemSkillTable.TempForeignIds) do
            ModEditorMgr:setItemForeignId(editDef, ItemSkillTable.TempForeignIds[i].id, ItemSkillTable.TempForeignIds[i].key)
        end
        t_info.foreign_ids = loadstring("return "..ModEditorMgr:getItemForeignIds(editDef))()

		
    elseif CurEditorClass == 'craft' then        
        t_info.foreign_ids = loadstring("return "..ModEditorMgr:getCraftingForeignIds(editDef))()
    elseif CurEditorClass == 'furnace' then        
        t_info.foreign_ids = loadstring("return "..ModEditorMgr:getFurnaceForeignIds(editDef))()
    elseif CurEditorClass == 'plot' then
    	if not bIsSaveNpcTask then
    		t_info.foreign_ids = loadstring("return "..ModEditorMgr:getNpcPlotForeignIds(editDef))()
    	else
    		t_info.foreign_ids = loadstring("return "..ModEditorMgr:getNpcTaskForeignIds(editDef))()
    	end
	end

	local dataStr = JSON:encode(t_info);
	Log("t_info:");
	var_dump(t_info);
	print("kekeke dataStr", dataStr);
	return dataStr;
end

function SingleEditorFrameResetBtn_OnClick()
	local tBase = modeditor.config[CurEditorClass][1];
	if tBase.ResetEditorName then
		CurrentEditDef.Name = tBase.ResetEditorName;
	end
	if tBase.ResetEditorDesc then
		CurrentEditDef.Desc = tBase.ResetEditorDesc
	end

	for i=1, 5 do
		local t = modeditor.config[CurEditorClass][i];
		if t and t.Attr then
			t = t.Attr;
			for j=1, #(t) do
				if t[j].Reset then
					t[j].Reset(t[j]);
				end
			end
		end
	end

    SetSingleEditorFrame(CurEditorClass, CurrentEditDef, CurEditorIsCopied)    
	getglobal("EditorOptionFrame"):Hide();
end

--singleedit:编辑一个具体的插件(如一个方块等)
function SetSingleEditorFrame(class, def, isCopy)
	print("kekeke SetSingleEditorFrame", class, def, isCopy);
    
    ModelRelevantID = 0;
	CurrentEditDef = def;
	CurEditorIsCopied = isCopy;
	CurEditorClass = class;
    GetFeatureTable().TempForeignIds = {};

	if CurEditorIsCopied then
        CurrentEditDef.EnglishName = os.time();
	end

	modeditor.Init(class, CurrentEditDef);

	
	if class == 'actor' then
		getglobal("SingleEditorFrameTitle"):SetText(GetS(3973, GetS(3932)));
        NewEditorFeatureInit()
        interactData.monsterId= def.ID;
        interactData.Dialogue = def.Dialogue;
    elseif class == "block" then
    	--LLDO:增加block
    	getglobal("SingleEditorFrameTitle"):SetText(GetS(3973, GetS(3931)));
    elseif class == 'item' then
        getglobal("SingleEditorFrameTitle"):SetText(GetS(3973, GetS(3933)));
		NewEditorFeatureItemSkillInit();
	elseif class == 'craft' then
        getglobal("SingleEditorFrameTitle"):SetText(GetS(3973, GetS(1231)));
    elseif class == 'furnace' then
        getglobal("SingleEditorFrameTitle"):SetText(GetS(3973, GetS(1230)));
    elseif class == 'plot' then
        getglobal("SingleEditorFrameTitle"):SetText(GetS(3973, GetS(11006)));
	end

	SetSingleEditorTabFrame(class);
	ChangeSingleEditor2Tab(CurTabIndex);
	UpdateSingleEditorBaseSet();


	SetModBoxsDeals(false);
	getglobal("SingleEditorFrame"):Show();

    print("kekeke SetSingleEditorFrame end", ModelRelevantID, CurEditorClass, CurrentEditDef, CurEditorIsCopied);
end

function UpdateSingleEditorAttr()
	var_dump(modeditor.showConfigPremise);
	Log("kekeke UpdateSingleEditorAttr")
	local t = modeditor.config[CurEditorClass][CurTabIndex].Attr;

	var_dump(t);

	local t_Index = {
			sliderIndex = 0,
			lineIndex = 0,
			switchIndex = 0,
			selectionIndex = 0,
			optionIndex = 0,
			multioptionIndex = 0,
		}
	local height = 0;
	local pointY = 0;

	for i=1, #(t) do
		if not t[i].CanShow or t[i].CanShow(CurrentEditDef) then
			local uiFrame = nil;
			if t[i].Type == 'Slider' then			--滑动条
				t_Index.sliderIndex = t_Index.sliderIndex+1;
				uiFrame = getglobal("SingleEditorSlider"..t_Index.sliderIndex);
				height = height + 80;
				
				
				local name 		= getglobal("SingleEditorSlider"..t_Index.sliderIndex.."Name");
				local valFont 	= getglobal("SingleEditorSlider"..t_Index.sliderIndex.."Val");
				local desc 		= getglobal("SingleEditorSlider"..t_Index.sliderIndex.."Desc");
				local bar 		= getglobal("SingleEditorSlider"..t_Index.sliderIndex.."Bar");

				bar:SetMinValue(t[i].Min);
				bar:SetMaxValue(t[i].Max);
				bar:SetValueStep(t[i].Step);
				local curVal = t[i].CurVal;
				print('Slider SetCurVal', t_Index.sliderIndex, t[i].ENName, curVal);
				bar:SetValue(curVal);
				name:SetText(GetS(t[i].Name_StringID));
				valFont:SetText(curVal);
				if t[i].GetDesc then
					desc:SetText(t[i].GetDesc(tonumber(curVal)));
				else
					desc:SetText("");
				end	
			elseif t[i].Type == 'Line' then			--分隔线
				t_Index.lineIndex = t_Index.lineIndex+1;
				uiFrame = getglobal("SingleEditorLine"..t_Index.lineIndex);
				if t[i].Title_StringID then
					getglobal("SingleEditorLine"..t_Index.lineIndex.."LineZheZhao"):Show();
					getglobal("SingleEditorLine"..t_Index.lineIndex.."Title"):Show();
					getglobal("SingleEditorLine"..t_Index.lineIndex.."Title"):SetText(GetS(t[i].Title_StringID));
				else
					getglobal("SingleEditorLine"..t_Index.lineIndex.."LineZheZhao"):Hide();
					getglobal("SingleEditorLine"..t_Index.lineIndex.."Title"):Hide();
				end
				height = height + 57;
			elseif t[i].Type == 'Switch' then		--开关
				t_Index.switchIndex = t_Index.switchIndex+1;
				uiFrame = getglobal("SingleEditorSwitch"..t_Index.switchIndex);
				height = height + 80;

				local name 		= getglobal("SingleEditorSwitch"..t_Index.switchIndex.."Name");
				local switchBtn = getglobal("SingleEditorSwitch"..t_Index.switchIndex.."Btn");

				name:SetText(GetS(t[i].Name_StringID));
				local state = t[i].CurVal and 1 or 0;
				SetSwitchBtnState(switchBtn:GetName(), state);
			elseif t[i].Type == 'Selection' then		--可选择的
				t_Index.selectionIndex = t_Index.selectionIndex+1;
				uiFrame = getglobal("SingleEditorSelection"..t_Index.selectionIndex);
				height = height + 130;

				local name = getglobal("SingleEditorSelection"..t_Index.selectionIndex.."Name");
				name:SetText(GetS(t[i].Name_StringID));
				local t_curVal = t[i].CurVal;
				print("kekeke Selection", t[i].Name_StringID, t_curVal, t[i].Boxes);
				for j=1, 3 do
					local btn = getglobal("SingleEditorSelection"..t_Index.selectionIndex.."Btn"..j);
					if j <= #(t[i].Boxes) then
						btn:Show();
						local del = getglobal(btn:GetName().."Del");
						local icon = getglobal(btn:GetName().."Icon");
						if t_curVal[j] and ((type(t_curVal[j]) == 'number' and t_curVal[j] > 0) or (type(t_curVal[j]) == 'string' and t_curVal[j] ~= ""))then
							del:Show();
							icon:Show();
							if (t[i].Def == 'ToolDef' and t[i].ENName == 'ConsumeID') or
						 		(t[i].Def == 'GunDef' and t[i].ENName == 'BulletID') then
								local def = ModEditorMgr:getProjectileDefById(t_curVal[j]);
								if def == nil then
									def = DefMgr:getProjectileDef(t_curVal[j], true);
								end
								SetItemIcon(icon, def.ID);
							elseif t[i].ENName == 'BuffId' then
								local buffDef = DefMgr:getBuffDef(t_curVal[j])
								if buffDef then
									icon:SetTexture("ui/bufficons/"..buffDef.IconName..".png", true);
								end
							else
								SetItemIcon(icon, t_curVal[j]);
							end
						else
							del:Hide();
							icon:Hide();
						end

						if t[i].Boxes[j].NotShowDel then
							del:Hide();
						end
					else
						btn:Hide();
					end
				end 
			elseif t[i].Type == 'Option' or t[i].Type == 'OptionReadOnly' then		--选项
				t_Index.optionIndex = t_Index.optionIndex+1;
				uiFrame = getglobal("SingleEditorOption"..t_Index.optionIndex);
				height = height + 85;

				local name = getglobal("SingleEditorOption"..t_Index.optionIndex.."Name");
				name:SetText(GetS(t[i].Name_StringID));
			
				local option = t[i].GetOption(t[i].CurVal, t[i].Options);
                if not option and t[i].DefaultVal then
                    option = t[i].GetOption(t[i].DefaultVal, t[i].Options);
                end
                if not option then
				    print("kekeke option", t[i], option, t[i].CurVal, t[i].Options);
                end
				if option then
					local btnName 	= getglobal("SingleEditorOption"..t_Index.optionIndex.."BtnName");
					local desc		= getglobal("SingleEditorOption"..t_Index.optionIndex.."Desc");
                    local btnNormalBkg= getglobal("SingleEditorOption"..t_Index.optionIndex.."BtnNormal");
                    local btnPushBkg  = getglobal("SingleEditorOption"..t_Index.optionIndex.."BtnPushedBG");
                    local is_gray = false
                    
                    if t[i].Type == 'OptionReadOnly' then
                        is_gray = true
                    end
                    btnNormalBkg:SetGray(is_gray)
                    btnPushBkg:SetGray(is_gray)

					btnName:SetText(GetS(option.Name_StringID));
					if option.Color then
						btnName:SetTextColor(option.Color.r, option.Color.g, option.Color.b);
					else
						btnName:SetTextColor(171, 84, 13);
					end
					if option.Desc_StringID then
						desc:SetText(GetS(option.Desc_StringID), 171, 84, 13);
					else
						desc:SetText("", 171, 84, 13);
					end
				end
			elseif t[i].Type == 'MultiOption' then		--多选项
				t_Index.multioptionIndex = t_Index.multioptionIndex+1;
				uiFrame = getglobal("SingleEditorMultiOption"..t_Index.multioptionIndex);
				height = height + 85;

				local name = getglobal("SingleEditorMultiOption"..t_Index.multioptionIndex.."Name");
				name:SetText(GetS(t[i].Name_StringID));

				local btnName 	= getglobal("SingleEditorMultiOption"..t_Index.multioptionIndex.."BtnName");
				btnName:SetText(GetS(3529));
			end

			if uiFrame then
				uiFrame:SetClientID(i);		--记录Index

				--设置位置
				uiFrame:SetPoint("top", "SingleEditorAttrBoxPlane", "top", 0, pointY);
				pointY = height;
			end
		end
	end

	if height < 548 then
		height = 548;
	end
	getglobal("SingleEditorAttrBoxPlane"):SetHeight(height);

	for i=1, 20 do
		for k,v in pairs(t_Index) do
			local uiFrame = nil;
			if k == 'sliderIndex' then
				uiFrame = getglobal("SingleEditorSlider"..i);
			elseif k == 'lineIndex' then
				uiFrame = getglobal("SingleEditorLine"..i);
			elseif k == 'switchIndex' then
				uiFrame = getglobal("SingleEditorSwitch"..i);
			elseif k == 'selectionIndex' then
				uiFrame = getglobal("SingleEditorSelection"..i);
			elseif k == 'optionIndex' then
				uiFrame = getglobal("SingleEditorOption"..i);
			elseif k == 'multioptionIndex' then
				uiFrame = getglobal("SingleEditorMultiOption"..i);
			end

			if i <= v then
				uiFrame:Show();
			else
				uiFrame:Hide();
			end
		end
	end
end

function SingleEditorFrame_OnShow()
	--插件库帮助引导
	if not AccountManager:getNoviceGuideState("ploteditguidhelp") then
		getglobal("SingleEditorFrameHelpBtnGuide"):Show();
	else
		getglobal("SingleEditorFrameHelpBtnGuide"):Hide();
	end
end

function SingleEditorFrame_OnHide()
	local modelView = getglobal("NewEditorModelView");
	local actorBody = modelView:getActorbody();
	if actorBody then
		actorBody:detachUIModelView(modelView);
	end

	getglobal("NewEditorModelView"):setRotateSpeed(0);
    CurTabIndex = 1
end

function SingleEditorFrameItemEditBtn_OnClick()
    CurEditFeatureIndex = this:GetParentFrame():GetClientID();

	if CurEditorClass == "plot" then
		--剧情:打开任务编辑页面
		NpcTask_OpenEditFrame(CurEditFeatureIndex);
	else
		if CurTabIndex == 5 then 
			ShowEditorInteractFrame()
			return;
		end
	    getglobal("NewEditorFeatureEditFrame"):Show()
	end
end

function ShowEditorInteractFrame()
	-- 互动功能编辑按钮接口
	local id = this:GetParentFrame():GetClientID();
	local typeInteract =interactData.GetType(id); ---1:剧情，2：任务

	if typeInteract==nil then Log("typeInteract is nil :ShowEditorInteractFrame()"); return; end

	Interact_SetModEditorType();
	UpdateMyModsEditorFrame(8);

	if typeInteract== 1 then 
		local plotDef=interactData.GetTaskOrPlotByIndex(id);
		if plotDef == nil then Log(" plotDef get is fail :ShowEditorInteractFrame()"); return end

		local def =  DefMgr:getNpcPlotDef(plotDef.ID);
		SetSingleEditorFrame('plot',def);
		ChangeSingleEditor2Tab(1)
		Current_Edit_NpcPlot = def;
		getglobal("SingleEditorInteraction"):Hide();

	elseif typeInteract==2 then
		local taskDef=interactData.GetTaskOrPlotByIndex(id);
		local plotDef;
		local TaskIndex;

		-- 获取plotDef
		local num = DefMgr:getNpcPlotDefNum();

		for i=0 ,num-1 do 
			local defP= DefMgr:getNpcPlotDefByIndex(i);
			local numTask = defP:getCreateTaskIDNum();
			for j=1 ,numTask-1 do 
				local taskId =defP:getCreateTaskID(j-1);
				if taskId==taskDef.ID then
					plotDef=defP;
				end
			end
		end

		-- 获取TaskIndex
		local taskNum = DefMgr:getNpcTaskDefNum();

		for i =0 ,taskNum-1 do
			local taskD=DefMgr:getNpcTaskDefByIndex(i)
			if taskD.ID == taskDef.ID and taskD.InteractID==taskDef.InteractID then 
				TaskIndex= i+1;
			end
		end

		-- 调用剧情接口和任务面板接口显示
		if TaskIndex==nil and plotDef==nil then return end 

		SetSingleEditorFrame('plot',plotDef);
		ChangeSingleEditor2Tab(1);
		Current_Edit_NpcPlot = plotDef;
		getglobal("SingleEditorInteraction"):Hide();
		ChangeSingleEditor2Tab(2);
		CurEditFeatureIndex = TaskIndex;
		NpcTask_OpenEditFrame(TaskIndex);
	end

	Log("互动功能编辑按钮接口点击："..this:GetParentFrame():GetClientID());

	
end

function SingleEditorInteraction_OnShow()

	interactData.Init(); -- 初始化数据

	UpdateSingleEditorInteraction(); --初始化界面
end

function SingleEditorInteraction_OnHide()
	interactData.Reset();--还原数据
	ResetSingleEditorInteractionFrame() -- 还原页面
end

function ResetSingleEditorInteractionFrame()
	 getglobal("SingleEditorFrameExplainTitle"):Hide();
end

function SingleEditorFrameFeatureItemAddBtn_OnClick()
    --检查特性条数，最多10条
    if #(t_CurSelectedFeature) >= 20 then
        UpdateTipsFrame(GetS(6299), 0)
        return
    end
	if CurEditorClass == 'actor' then
		SetChooseOriginalFrame('featureai');
	elseif  CurEditorClass == 'item' then
		SetChooseOriginalFrame('featureitemskill');
	end
end

function GetActorAI(monsterId, aiName)
	if ModEditorMgr:getMonsterAINum(monsterId) > 0 then
		local jsonStr = ModEditorMgr:getMonsterAIString(monsterId, aiName);
		if jsonStr == "" then
			return "";
		else
			return JSON:decode(jsonStr);
		end
	else
	 	return	AIConfig.GetAI(monsterId, aiName)
	end
end

function GetActorAllAI(monsterId)
	local jsonStr = ModEditorMgr:getMonsterAllAIString(monsterId);
	if jsonStr == "" then
		return AIConfig.GetAllDefaultAI(monsterId);
	else
		return JSON:decode(jsonStr);
	end
end

function GetItemAllSkill(itemid)
	local jsonStr = ModEditorMgr:getItemAllSkillString(itemid);
	var_dump(jsonStr);
	if jsonStr ~= "" then
		return ItemSkillTable.loadAllToEditTable(JSON:decode(jsonStr));
	else
		return {}
	end
end

function UpdateNewSingleEditorActorFeature()
    --从开放的特性AI条目表遍历当前怪物的特性AI
    local height = 0
    local ui_frame

    --标题
    ui_frame = getglobal("SingleEditorFeatureLine")
    getglobal("SingleEditorFeatureLineLineZheZhao"):Show()
    getglobal("SingleEditorFeatureLineTitle"):Show()
    getglobal("SingleEditorFeatureLineTitle"):SetWidth(400)
    
    ui_frame:Show()
    ui_frame:SetPoint("top", "SingleEditorFeaturePlane", "top", 0, height)   
    height = height + ui_frame:GetHeight() + 5

--print("filter after--------------t_CurSelectedFeature")
--print(t_CurSelectedFeature)
	if CurEditorClass == 'actor' then
		getglobal("SingleEditorFeatureLineTitle"):SetText(GetS(6247))
		getglobal("NewEditorFeatureItemAddDesc"):SetText(GetS(6324))
	else
		getglobal("SingleEditorFeatureLineTitle"):SetText(GetS(8512))
		getglobal("NewEditorFeatureItemAddDesc"):SetText(GetS(8505))
	end
	
    --AI特性条目
    local num = #(t_CurSelectedFeature)
    for i=1, MaxFeatureAiNum do
        ui_frame = getglobal("SingleEditorFeatureItem"..i)
        if i <= num then
            local feature_item_name = t_CurSelectedFeature[i].name
            local feature_item_uidata = GetFeatureTable()[feature_item_name]
            local ui_frame_icon = getglobal("SingleEditorFeatureItem"..i.."Icon")
            local ui_frame_desc = getglobal("SingleEditorFeatureItem"..i.."Desc")
			if CurEditorClass == 'actor' then
				ui_frame_icon:SetTexture("ui/aiicons/"..feature_item_uidata.Icon..".png", true)
			else
				ui_frame_icon:SetTexture("ui/itemskillicons/"..feature_item_uidata.Icon..".png", true)
			end
            ui_frame_desc:SetText(GetS(feature_item_uidata.NameStringId).." : "..feature_item_uidata.GetFormatDesc(feature_item_uidata.DescStringId, t_CurSelectedFeature[i]))
			ui_frame:SetClientID(i)
            ui_frame:SetPoint("top", "SingleEditorFeaturePlane", "top", 0, height)
            ui_frame:Show()

            height = height + ui_frame:GetHeight() + 5
            ui_frame:Show()
        else
            ui_frame:Hide()
        end
    end

    --添加特性按钮
    ui_frame = getglobal("NewEditorFeatureItemAdd")
    ui_frame:SetPoint("top", "SingleEditorFeaturePlane", "top", 0, height)
	if CurEditorClass == 'item' then
		if GetCurrentEditDef().Type == 8 or GetCurrentEditDef().Type == 12 then
			if num == 10 then
				ui_frame:Hide()
			else
				ui_frame:Show()
			end
		else
			if num == 1 then
				ui_frame:Hide()
			else 
				ui_frame:Show()
			end
		end
	else
		ui_frame:Show()
	end
    
	height = height + ui_frame:GetHeight() + 5

    if height < 548 then
		height = 548;
	end
    
	getglobal("SingleEditorFeaturePlane"):SetHeight(height);
end

function OnCurEditorUICallBack_Feature_Add(val, editclass)
	local OpenTable;
	if  editclass == 'actor' then
		OpenTable = OpenAiTable;
	elseif editclass == 'item' then
		OpenTable = ItemSkillTable;
	end
	
	local t = OpenTable.MakeDefaultFeatureItem(val);
	if next(t) ~= nil then
   		table.insert(t_CurSelectedFeature, t)
    	UpdateNewSingleEditorActorFeature()
	end
end

function OnCurEditorUICallBack_Feature_Del(index)
    table.remove(t_CurSelectedFeature, index)
    UpdateNewSingleEditorActorFeature()
end

function OnCurEditorUICallBack_Feature_Update(src)
    local dst = t_CurSelectedFeature[CurEditFeatureIndex]
    
    for k,v in pairs(dst) do
        dst[k] = src[k]
    end

    UpdateNewSingleEditorActorFeature()
end

function OnCurEditorUICallBack_Feature_SelectIcon(id)
    local feature_item_data = CurEditFeatureItemData  
    local feature_item_uidata = GetFeatureTableItem(feature_item_data.name)
    local param_uidata = feature_item_uidata.Parameters[CurEditFeatureParamIndex]

    param_uidata.Save(feature_item_data, param_uidata.Name, id)
    UpdateNewEditorFeatureParamEditFrame();
end

function NewEditorFeatureEditFrame_OnLoad()
end

function NewEditorFeatureEditFrame_OnShow()
    local feature_item_data = t_CurSelectedFeature[CurEditFeatureIndex]

    CurEditFeatureItemData = {}
    for k,v in pairs(feature_item_data) do
        CurEditFeatureItemData[k] = v;
    end

	UpdateNewEditorFeatureParamEditFrame()
	getglobal("NewEditorFeatureEditParamFrame"):setCurOffsetY(0);
end



--------------------------------------NewEditorFeatureEditHelpFrame Begin---------------------------------------

function NewEditorFeatureEditHelpFrame_OnLoad()
	getglobal("ItemEditHelpBoxContent"):SetText(GetS(8626), 140, 103, 84);
end

function NewEditorFeatureEditHelpFrame_OnShow()
	local lines = getglobal("ItemEditHelpBoxContent"):GetTextLines();
	if lines <= 14 then
		getglobal("ItemEditHelpBoxPlane"):SetSize(890, 370);
		getglobal("ItemEditHelpBoxContent"):SetSize(890, 370);
	else
		getglobal("ItemEditHelpBoxPlane"):SetSize(890, 370+(lines-14)*30);
		getglobal("ItemEditHelpBoxContent"):SetSize(890, 370+(lines-14)*30);
	end
end

function NewEditorFeatureEditHelpFrameClose_OnClick()
	getglobal("NewEditorFeatureEditHelpFrame"):Hide();
end

function SingleEditorFeatureHelpBtn_OnClick()
	getglobal("NewEditorFeatureEditHelpFrame"):Show();
end
--------------------------------------NewEditorFeatureEditHelpFrame End---------------------------------------

function UpdateNewEditorFeatureParamEditFrame()
	
    local feature_item_data = CurEditFeatureItemData
	local feature_item_uidata = GetFeatureTable()[feature_item_data.name]
	local ui_frame_icon = getglobal("NewEditorFeatureEditFrameLeftPanelIcon")
    local ui_frame_title = getglobal("NewEditorFeatureEditFrameLeftPanelFeatureTitle")
	local ui_frame_desc = getglobal("NewEditorFeatureEditFrameLeftPanelFeatureDesc")
	
    --local ui_frame_icon = getglobal("NewEditorFeatureEditFrameIcon")
    --local ui_frame_title = getglobal("NewEditorFeatureEditFrameFeatureTitle")
	--local ui_frame_desc = getglobal("NewEditorFeatureEditFrameFeatureDesc")
	
	local ui_title = getglobal("NewEditorFeatureEditFrameTitle")
	
	if CurEditorClass == 'actor' then
		ui_frame_icon:SetTexture("ui/aiicons/"..feature_item_uidata.Icon..".png", true)
		ui_title:SetText(GetS(6302))

		--LLDO:初始化
		if OpenAiTable.Init then
			OpenAiTable:Init();
		end
	elseif CurEditorClass == 'item' then
		ui_frame_icon:SetTexture("ui/itemskillicons/"..feature_item_uidata.Icon..".png", true)
		ui_title:SetText(GetS(8501))
	end
    ui_frame_title:SetText(GetS(feature_item_uidata.NameStringId))
    ui_frame_desc:SetText(feature_item_uidata.GetFormatDesc(feature_item_uidata.DescStringId, feature_item_data))
    
    --初始化Ai参数的界面元素
    local height = 0
    local t_Index = {
			lineIndex = 0,
			sliderIndex = 0,
			selectionIndex = 0,
			optionIndex = 0,
		}
    for i=1, #(feature_item_uidata.Parameters) do
        local ui_frame = nil
        local param_uidata = feature_item_uidata.Parameters[i]
        local param_val = feature_item_data[param_uidata.Name]
        
        if param_val == nil then
            param_val = param_uidata.Default
        end

        --print("Param(",param_uidata.Name,") = ", param_val)

        if param_uidata.Type == 'selector' then
			if param_uidata.CanShow == nil or param_uidata.CanShow(feature_item_data) then
				t_Index.selectionIndex = t_Index.selectionIndex + 1
				ui_frame = getglobal("NewEditorFeatureSelection"..t_Index.selectionIndex);

				local name = getglobal("NewEditorFeatureSelection"..t_Index.selectionIndex.."Name");
				name:SetText(GetS(param_uidata.NameStringId));
				
				local btn = getglobal("NewEditorFeatureSelection"..t_Index.selectionIndex.."Btn");
				btn:Show();

				--print("icon = ", param_val)

				local icon = getglobal(btn:GetName().."Icon");
				--根据选择类型设置图标
				if param_uidata.SelectClass == "monster" then
					local monDef = ModEditorMgr:getMonsterDefById(param_val) or DefMgr:getMonsterDef(param_val);
					icon:SetTexture("ui/roleicons/"..monDef.Icon..".png", true);
				elseif param_uidata.SelectClass == "block" or param_uidata.SelectClass == "ai_targetblock" or param_uidata.SelectClass == "ai_useitem" then
					SetItemIcon(icon, param_val)
				elseif param_uidata.SelectClass == "food" then
					SetItemIcon(icon, param_val)
				elseif param_uidata.SelectClass == "projectile" then
					SetItemIcon(icon, param_val)		
				elseif param_uidata.SelectClass == "buff" then
					local buffDef = DefMgr:getBuffDef(param_val)
					if buffDef then
					   icon:SetTexture("ui/bufficons/"..buffDef.IconName..".png", true);
					end
				elseif param_uidata.SelectClass == "container" or param_uidata.SelectClass == "ai_dropitem" then
					--LLDO:new add: 箱子, 刷新选择器
					SetItemIcon(icon, param_val);
				elseif param_uidata.SelectClass == "craft" then
					local craftDef = ModEditorMgr:getCraftingDefById(param_val);
					if not craftDef then
						craftDef = DefMgr:getCraftingDef(param_val);
					end

					if craftDef then
						SetItemIcon(icon, craftDef.ResultID);
					end
				end
			end
		elseif param_uidata.Type =='Line' then
			if param_uidata.CanShow == nil or param_uidata.CanShow(feature_item_data) then
				t_Index.lineIndex = t_Index.lineIndex + 1;
				ui_frame = getglobal("NewEditorFeatureLine"..t_Index.lineIndex);
				if param_uidata.Title_StringID then
					Log("title_string id=" .. param_uidata.Title_StringID)
					getglobal("NewEditorFeatureLine"..t_Index.lineIndex.."LineZheZhao"):Show();
					getglobal("NewEditorFeatureLine"..t_Index.lineIndex.."Title"):Show();
					getglobal("NewEditorFeatureLine"..t_Index.lineIndex.."Title"):SetText(GetS(param_uidata.Title_StringID));
				else
					Log("title_stirng id= nil")
					getglobal("NewEditorFeatureLine"..t_Index.lineIndex.."LineZheZhao"):Hide();
					getglobal("NewEditorFeatureLine"..t_Index.lineIndex.."Title"):Hide();
				end
			end
        elseif param_uidata.Type == 'option' then
			if param_uidata.CanShow == nil or param_uidata.CanShow(feature_item_data) then
				t_Index.optionIndex = t_Index.optionIndex + 1
				ui_frame = getglobal("NewEditorFeatureOption"..t_Index.optionIndex);

				local name = getglobal("NewEditorFeatureOption"..t_Index.optionIndex.."Name");
				name:SetText(GetS(param_uidata.NameStringId));
				
				local option = param_uidata.GetOption(param_val, param_uidata.Options);
				if option then
					local btnName = getglobal("NewEditorFeatureOption"..t_Index.optionIndex.."BtnName");
					btnName:SetText(GetS(option.Name_StringID));
					if option.Color then
						btnName:SetTextColor(option.Color.r, option.Color.g, option.Color.b);
					else
						btnName:SetTextColor(99, 72, 42);
					end
				end

				--LLDO:处理显示隐藏
			    if param_uidata.Func then
			    	local type;
			    	if option.Val then
			    		type = "add";
			    	else
			    		type = "remove";
			    	end
			    	param_uidata.Func(type);
			    end
			end
        elseif param_uidata.Type == 'slider' then
			if param_uidata.CanShow == nil or param_uidata.CanShow(feature_item_data) then
				t_Index.sliderIndex = t_Index.sliderIndex + 1
				ui_frame = getglobal("NewEditorFeatureSlider"..t_Index.sliderIndex);

				local name = getglobal("NewEditorFeatureSlider"..t_Index.sliderIndex.."Name");
				local desc = getglobal("NewEditorFeatureSlider"..t_Index.sliderIndex.."Desc");
				local bar = getglobal("NewEditorFeatureSlider"..t_Index.sliderIndex.."Bar");
				local ui_val = param_uidata.GetUiData(param_val)

				--print("slider value = ", ui_val, "desc = ", param_uidata.GetDesc(ui_val))

				bar:SetMinValue(param_uidata.Min);
				bar:SetMaxValue(param_uidata.Max);
				bar:SetValueStep(param_uidata.Step);
				bar:SetValue(ui_val);
				name:SetText(GetS(param_uidata.NameStringId));
				desc:SetText(param_uidata.GetDesc(ui_val));
			end
        end

        if ui_frame then
            ui_frame:SetClientID(i)
            ui_frame:SetPoint("top", "NewEditorFeatureEditParamFramePlane", "top", 0, height)
            height = height + ui_frame:GetHeight() + 20
        end
    end

	for i=1, MaxFeatureAiParamNum do
		for k,v in pairs(t_Index) do
			local uiFrame = nil;
			if k == 'sliderIndex' then
				uiFrame = getglobal("NewEditorFeatureSlider"..i);
			elseif k == 'selectionIndex' then
				uiFrame = getglobal("NewEditorFeatureSelection"..i);
			elseif k== 'lineIndex' then
				uiFrame = getglobal("NewEditorFeatureLine"..i);
			elseif k == 'optionIndex' then
				uiFrame = getglobal("NewEditorFeatureOption"..i);
			end

			if i <= v then
				uiFrame:Show();
			else
				uiFrame:Hide();
			end
		end
	end

    if height < 250 then
		height = 250;
	end
    
	getglobal("NewEditorFeatureEditParamFramePlane"):SetHeight(height);

	getglobal("SingleEditorFeature"):setDealMsg(false);

end

function NewEditorFeatureEditFrame_OnHide()
	getglobal("SingleEditorFeature"):setDealMsg(true);
end

function NewEditorFeatureEditFrameCloseBtn_OnClick()
    getglobal("NewEditorFeatureEditFrame"):Hide()
end

function NewEditorFeatureEditFrameDelBtn_OnClick()
    OnCurEditorUICallBack_Feature_Del(CurEditFeatureIndex)
    getglobal("NewEditorFeatureEditFrame"):Hide()
end

function NewEditorFeatureEditFrameOkBtn_OnClick()
--print("CurEditFeatureItemData:")
--print(CurEditFeatureItemData)
    OnCurEditorUICallBack_Feature_Update(CurEditFeatureItemData)
    getglobal("NewEditorFeatureEditFrame"):Hide()

    if CurEditFeatureItemData then
    	local t = AccountManager:getSvrTime() - CSMgr:getAccountCreateTime();
    	statisticsGameEvent(30100, "%s", CurEditFeatureItemData.name, "%d", t / 60 / 60 / 24);
    end
end

function GetFeatureTable()
	if CurEditorClass == 'actor' then
		return OpenAiTable;
	elseif CurEditorClass == 'item' then
		return ItemSkillTable;
	end
	return {};
end

function GetFeatureTableItem(key)
	if CurEditorClass == 'actor' then
		return OpenAiTable[key]
	elseif CurEditorClass == 'item' then
		return ItemSkillTable[key]
	end
	return {};
end

function NewEditorFeatureInit()
    t_CurSelectedFeature = {}

    local all_ai = {}
    all_ai = GetActorAllAI(CurrentEditDef.ID)

--print("--------------all_ai")
--print(all_ai)

    --过滤其他AI，只保留特性AI
    for i=1, #(all_ai) do
        local feature_item_name = all_ai[i].name
        local feature_item = OpenAiTable[feature_item_name]
        if feature_item ~= nil and feature_item.Class == 3 then
			if feature_item_name ~= 'compose_item' or GetCraftDef(all_ai[i].craft_id) ~= nil  then
				table.insert(t_CurSelectedFeature, all_ai[i])
			end
        end
    end
end

--道具技能相关函数

function NewEditorFeatureItemSkillInit()
    t_CurSelectedFeature = {}

    local all_item_skill = {}
    all_item_skill = GetItemAllSkill(CurrentEditDef.ID)

--print("--------------all_item_skill")
--print(all_item_skill)

    --过滤其他AI，只保留特性AI
    for i=1, #(all_item_skill) do
        local feature_item_name = all_item_skill[i].name
        local feature_item = ItemSkillTable[feature_item_name]
        if feature_item ~= nil and (feature_item.Class == 1 or feature_item.Class == 2) then
            table.insert(t_CurSelectedFeature, all_item_skill[i])
        end
    end
end

function NewEditorFeatureSliderTemplateLeftBtn_OnClick()
	local value = getglobal(this:GetParent().."Bar"):GetValue();
	local index = this:GetParentFrame():GetClientID();

    local feature_item_data = CurEditFeatureItemData
    local feature_item_uidata = GetFeatureTableItem(feature_item_data.name)
	
    local param_uidata = feature_item_uidata.Parameters[index]

	value = value - param_uidata.Step;
    if value < param_uidata.Min then value = param_uidata.Min end

	getglobal(this:GetParent().."Bar"):SetValue(value);

--print("--------------------------------------dodo------1")
--print(value)

    param_uidata.Save(feature_item_data, param_uidata.Name, value)
    UpdateNewEditorFeatureParamEditFrame();
end

function NewEditorFeatureSliderTemplateRightBtn_OnClick()
	local value = getglobal(this:GetParent().."Bar"):GetValue();
	local index = this:GetParentFrame():GetClientID();

    local feature_item_data = CurEditFeatureItemData
    local feature_item_uidata = GetFeatureTable()[feature_item_data.name]
    local param_uidata = feature_item_uidata.Parameters[index]

	value = value + param_uidata.Step;
    if value > param_uidata.Max then value = param_uidata.Max end

--print("--------------------------------------dodo------1")
--print(value)

	getglobal(this:GetParent().."Bar"):SetValue(value);
    
    param_uidata.Save(feature_item_data, param_uidata.Name, value)
    UpdateNewEditorFeatureParamEditFrame();
end

function NewEditorFeatureSliderTemplateBar_OnValueChanged()
	local index = this:GetParentFrame():GetClientID();
    
    local feature_item_data = CurEditFeatureItemData
    local feature_item_uidata = GetFeatureTable()[feature_item_data.name]
    local param_uidata = feature_item_uidata.Parameters[index]

	local value = this:GetValue();
	local ratio = (value-this:GetMinValue())/(this:GetMaxValue()-this:GetMinValue());
--print("--------------------------------------dodo------")
--print(value)

	if ratio > 1 then ratio = 1 end
	if ratio < 0 then ratio = 0 end
	local width   = math.floor(250*ratio)
	getglobal(this:GetName().."Pro"):ChangeTexUVWidth(width);
	getglobal(this:GetName().."Pro"):SetWidth(width);

    param_uidata.Save(feature_item_data, param_uidata.Name, value)
    UpdateNewEditorFeatureParamEditFrame();
end

function NewEditorFeatureSelBtnTemplate_OnClick()
	local index = this:GetParentFrame():GetClientID();
    local feature_item_data = CurEditFeatureItemData
    local feature_item_uidata = GetFeatureTable()[feature_item_data.name]
    local param_uidata = feature_item_uidata.Parameters[index]

    CurEditFeatureParamIndex = index

    if param_uidata.SelectClass == "monster" then
        SetChooseOriginalFrame('ai_actor');
    elseif param_uidata.SelectClass == "block" then
        SetChooseOriginalFrame('ai_block');
    elseif param_uidata.SelectClass == "food" then
        SetChooseOriginalFrame('ai_food');
	elseif param_uidata.SelectClass == "buff" then
		SetChooseOriginalFrame('ai_buff');
	elseif param_uidata.SelectClass == "projectile" then   
		SetChooseOriginalFrame('ai_projectile');
	elseif param_uidata.SelectClass == "container" then
		--LLDO:new add:箱子
		SetChooseOriginalFrame('ai_container');
	elseif param_uidata.SelectClass == "craft" then
		--配方选择
		Log("NewEditorFeatureSelBtnTemplate_OnClick: craft");
		SetChooseOriginalFrame('ai_craft');
	elseif param_uidata.SelectClass then
		--新增:ai_targetblock, ai_useitem, ai_dropitem...
		SetChooseOriginalFrame(param_uidata.SelectClass);
    end
end

function NewEditorFeatureOptionTemplateBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
    local feature_item_data = CurEditFeatureItemData
    local feature_item_uidata = GetFeatureTable()[feature_item_data.name]
    local param_uidata = feature_item_uidata.Parameters[index]
    local param_val = feature_item_data[param_uidata.Name]

	local descString = "";
	CurEditFeatureParamIndex = index
	if param_uidata.DescStringId ~= nil then
		descString = GetS(param_uidata.DescStringId);
	end
	SetNewEditorFeatureOptionFrame(param_uidata.Options, GetS(param_uidata.NameStringId),descString);
end

function NewSingleFeatureOptionBtn_OnClick()
	local id = this:GetClientID();
    local feature_item_data = CurEditFeatureItemData
    local feature_item_uidata = GetFeatureTable()[feature_item_data.name]
    local param_uidata = feature_item_uidata.Parameters[CurEditFeatureParamIndex]
        
    param_uidata.Save(feature_item_data, param_uidata.Name, param_uidata.Options[id].Val)

    --LLDO:处理显示隐藏
    if param_uidata.Func then
    	local type;
    	if param_uidata.Options[id].Val then
    		type = "add";
    	else
    		type = "remove";
    	end
    	param_uidata.Func(type);
    end
 
	getglobal("NewEditorFeatureOptionFrame"):Hide();
    UpdateNewEditorFeatureParamEditFrame();
end

function NewEditorFeatureOptionFrame_OnLoad()
	for i=1, Max_SingleOption do
		local op = getglobal("NewSingleFeatureOptionBtn"..i);
		op:SetPoint("top", "NewEditorFeatureOptionBoxPlane", "top", 0, (i-1)*69)
	end
end

function NewEditorFeatureOptionFrame_OnShow()
    SetNewSingleEditorFeatureDealMsg(false)
end

function NewEditorFeatureOptionFrame_OnHide()
    SetNewSingleEditorFeatureDealMsg(true)
end

function NewEditorFeatureOptionFrameCloseBtn_OnClick()    
	getglobal("NewEditorFeatureOptionFrame"):Hide();
end

function SetNewEditorFeatureOptionFrame(options, title, desc)
	getglobal("NewEditorFeatureOptionFrameTitle"):SetText(title);
	if desc == "" then
		getglobal("NewEditorFeatureOptionFrameDesc"):Hide();
		getglobal("NewEditorFeatureOptionFrameChenDi"):SetPoint("top","NewEditorFeatureOptionFrameBkg","top",0,80);
	else
		getglobal("NewEditorFeatureOptionFrameChenDi"):SetPoint("top","NewEditorFeatureOptionFrameBkg","top",0,200);
		getglobal("NewEditorFeatureOptionFrameDesc"):SetText(desc, 155, 100, 72);
		getglobal("NewEditorFeatureOptionFrameDesc"):Show();
	end
	local num = #(options);
	for i=1, Max_SingleOption do
		local optionBtn = getglobal("NewSingleFeatureOptionBtn"..i);
		if i <= num then
			optionBtn:Show();
			
			local name = getglobal("NewSingleFeatureOptionBtn"..i.."Name");
			name:SetText(GetS(options[i].Name_StringID));
			if options[i].Color then
				name:SetTextColor(options[i].Color.r, options[i].Color.g, options[i].Color.b);
			else
				name:SetTextColor(99, 72, 42);
			end
		else
			optionBtn:Hide();
		end
	end

	local height = num*69;
	if height < 350 then
		height = 350;
	end
	
	getglobal("NewEditorFeatureOptionBoxPlane"):SetHeight(height);
	getglobal("NewEditorFeatureOptionFrame"):Show();
end

function SetNewSingleEditorFeatureDealMsg(state)
	--getglobal("NewEditorFeatureEditFrame"):setDealMsg(state);
end


