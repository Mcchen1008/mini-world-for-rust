local SIGNALPARSER_GRID_MAX = 256;
local LINE_BTN_MAX = 8;
local LINE_MAX = 7;
local LEFT_LINE_MAX = 96;

local InstructionTitle ="";
local InstructionValue = 0.2;
local InstructionTable = "";
local InstructionSwitchTable ="";



--指令集排列
local valueTable = {0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,
0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,
0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0}

-- 指令集开关
local switchTable = {0,0,0,0,0,0,0,0}

function SignalParserFrame_OnLoad()


	--排列布局 start
	for i=1,SIGNALPARSER_GRID_MAX/8 do
		for j=1,8 do
			local item = getglobal("SignalParserBoxItem"..((i-1)*8+j));
			-- local itemColor = getglobal("SignalParserBoxItem"..((i-1)*8+j).."Y");
			item:SetPoint("topleft", "SignalParserBoxPlane", "topleft", (j)*91+22, (i-1)*88+17);
			item:SetSize(54,54);

		end
	end
	for i=1,LINE_BTN_MAX/8 do
		for j=1,8 do
			local uv = getglobal("SignalParserFrameTopBoxIndexUV"..((i-1)*8+j));
			local btn = getglobal("SignalParserFrameTopBoxIndexB"..((i-1)*8+j));
			local linebtn = getglobal("SignalParserFrameLayout"..((i-1)*8+j));
			linebtn:SetPoint("topleft", "SignalParserFrameTopBkg", "topleft", (j-1)*91+32, (i-1)*92-10);
			uv:SetPoint("topleft", "SignalParserFrameTopBkg", "topleft", (j-1)*91+30, (i-1)*92+4);
			btn:SetPoint("topleft", "SignalParserFrameTopBkg", "topleft", (j-1)*91+58, (i-1)*92+16);

		end
	end

	for i=1,LINE_MAX/7 do
		for j=1,7 do
			local topLine = getglobal("SignalParserFrameTopBoxT"..((i-1)*7+j));
			local centerLine = getglobal("SignalParserFrameTopBoxC"..((i-1)*7+j));
			topLine:SetPoint("topleft", "SignalParserFrameTopBkg", "topleft", (j-1)*91+121, (i-1)*92+4);
			topLine:SetSize(2,62);
			centerLine:SetPoint("topleft", "SignalParserFrameTopBkg2", "topleft", (j-1)*91+121, (i-1)*92+12);
			centerLine:SetSize(2,314);
		end
	end

	for i=1,LEFT_LINE_MAX/3 do
		for j=1,3 do
		local centerHLine = getglobal("SignalParserBoxL"..i);
		local leftLine = getglobal("SignalParserBoxS"..i);
		local number = getglobal("SignalParserBoxN"..i);
		leftLine:SetPoint("topleft", "SignalParserBoxPlane", "topleft", (j-1)*4, (i)*88);
		leftLine:SetSize(40,2);
		centerHLine:SetPoint("topleft", "SignalParserBoxPlane", "topleft", (j-1)*35+22, (i)*88);
		centerHLine:SetSize(730,2);
		number:SetPoint("topleft", "SignalParserBoxPlane", "topleft", (j-1)*4+8, (i-1)*88+33);
		end
	end
	-- 排列布局 end


	InstructionTable = TableToStr(valueTable);
	InstructionSwitchTable=TableToStr(switchTable);


	WirelessYGLayout();


	
end

function SignalParserFrame_OnShow()
	--读取数据
	local grid = CurMainPlayer:getBackPack():index2Grid(CurMainPlayer:getCurShortcut() + SHORTCUT_START_INDEX)
    local str = grid:getUserdataStr()

	-- SignalParserFrameClearBtn_OnClick()

	if string.len(str) > 0 then
        InstructionTitle,InstructionValue, InstructionTable,InstructionSwitchTable= InstructionParse(str);

        local table = StrToTable(InstructionTable);
        local stable = StrToTable(InstructionSwitchTable);
	    for k,v in ipairs(valueTable) do
	    	valueTable[k] = table[k];
	    end 
	    for k,v in ipairs(switchTable) do
	    	switchTable[k] = stable[k];
	    end 
    end


    --指令集开关
    for k,v in ipairs(switchTable) do
		local btn = getglobal("SignalParserFrameTopBoxIndexB"..k);
		local uv = getglobal("SignalParserFrameTopBoxIndexUV"..k);
		if  switchTable[k] == 0 then
			btn:Hide();
			uv:Hide();
		else
			btn:Show();
			uv:Show();
		end


		for i=1,32 do
			if btn:IsShown() then
				getglobal("SignalParserBoxItem"..k):Disable();
				k=k+8;
			else
				getglobal("SignalParserBoxItem"..k):Enable();
				k=k+8;
			end
		end
	end

    --标题
	getglobal("SignalParserFrameTitle"):SetText(InstructionTitle);

	--解析速度值
	 local valFont = getglobal("SignalParserFrameModelScaleVal");
	 local val = tonumber(string.format("%.1f", InstructionValue/10));
	 if val <0.2 then
	 	val = 0.2
	 end
	 valFont:SetText(val.. GetS(6283));

	 getglobal("SignalParserFrameModelScaleBar"):SetValue(25*InstructionValue-40);


	--提示
	local bkg =getglobal("SignalParserFrameHelpBtnBkg");
	local tips= getglobal("SignalParserFrameHelpBtnTips");
	if bkg:IsShown() then
		bkg:Hide();
		tips:Hide();
	end


	--刷新界面
	InstructionLabelBtn_UpdateUV();
	getglobal("SignalParserBox"):setCurOffsetY(0);

	if not getglobal("SignalParserFrame"):IsReshow() then
        ClientCurGame:setOperateUI(true);
    end
	HideAllFrame("SignalParserFrame", true);
end

--黄色指令覆盖
function WirelessYGLayout()
	for i=1,8 do
		for j=1,i do
			local instructionID = getglobal("SignalParserFrameLayout"..i.."Y"..j);
			instructionID:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			instructionID:SetTexUV("zhiling_btn_n_l.png");
		end
	end

end




function SignalParserFrame_OnHide()

	if not getglobal("SignalParserFrame"):IsRehide() then
       ClientCurGame:setOperateUI(false);
    end

	ShowMainFrame();


end


function SignalParserFrame_OnClick()
	getglobal("SignalParserFrameHelpBtnBkg"):Hide();
	getglobal("SignalParserFrameHelpBtnTips"):Hide();
end


function SignalParserFrameClearBtn_OnClick()
	InstructionTitle =""
	InstructionUin = 0
	InstructionAuthor = ""
 	InstructionTable = ""


 	valueTable = nil;



end


function SignalParserAnalysisSpeedTemplateBar_OnValueChanged()
    local value = this:GetValue();
    local width = math.floor(310*(value/100))

    getglobal(this:GetName().."Pro"):ChangeTexUVWidth(width);
    getglobal(this:GetName().."Pro"):SetWidth(width);

    local valFont = getglobal(this:GetParent().."Val");


    local multiple = 0.2 +  string.format("%.1f", value/270);



	if multiple < 0.2 then
  		multiple = 0.2;
  	end

  	if multiple > 0.6 then
  		multiple = 0.6;
  	end


  	valFont:SetText(multiple .. GetS(6283));

  	InstructionValue = multiple * 10;

end

function SignalParserAnalysisSpeedTemplateLeftBtn_OnClick()
	local value = getglobal(this:GetParent() .. "Bar"):GetValue();
	local ratio = 20;
	
	value = value - ratio;
	getglobal(this:GetParent().."Bar"):SetValue(value);
end

function SignalParserAnalysisSpeedTemplateRightBtn_OnClick()
	local value = getglobal(this:GetParent() .. "Bar"):GetValue();
	local ratio = 20;
	value = value + ratio;
	getglobal(this:GetParent().."Bar"):SetValue(value);

end




function SignalParserFrameResetBtn_OnClick()
	MessageBox(5,GetS(1099));
	getglobal("MessageBoxFrame"):SetClientString("指令集重置");
end

function InstructionSetReset()
	if next(valueTable) ~= nil then
		for k,v in ipairs(valueTable) do
			valueTable[k] = 0;
		end
	end
	if next(switchTable) ~= nil then
		for k,v in ipairs(switchTable) do
			switchTable[k] = 0;
		end
	end

	for i=1,8 do
		getglobal("SignalParserFrameTopBoxIndexB"..i):Hide();
		getglobal("SignalParserFrameTopBoxIndexUV"..i):Hide();
	end

	for j=1,256 do
		getglobal("SignalParserBoxItem"..j):Enable();
	end




	local itable = TableToStr(valueTable);
	local stable = TableToStr(switchTable);
    local str = InstructionTitle.."|"..string.format("%d",InstructionValue).."|"..itable.."|"..stable;
    if string.len(str) == 1 then
        CurMainPlayer:writeInstruction(CurMainPlayer:getCurShortcut() + SHORTCUT_START_INDEX, "")
    else
        CurMainPlayer:writeInstruction(CurMainPlayer:getCurShortcut() + SHORTCUT_START_INDEX, str)
    end

    --刷新手上指令
    CurMainPlayer:setCurShortcut(MainPlayerAttrib:getCurShotcut());

	InstructionLabelBtn_UpdateUV();
end

function SignalParserFrameCloseBtn_OnClick()
	getglobal("SignalParserFrame"):Hide();

	local grid = CurMainPlayer:getBackPack():index2Grid(CurMainPlayer:getCurShortcut() + SHORTCUT_START_INDEX)
    local str = grid:getUserdataStr()


	if string.len(str) > 0 then
        InstructionTitle, InstructionValue,InstructionTable,InstructionSwitchTable= InstructionParse(str);

        local table = StrToTable(InstructionTable);
	    for k,v in ipairs(valueTable) do
	    	valueTable[k] = table[k];
	    end 

	    local stable = StrToTable(InstructionSwitchTable);
	    for k,v in ipairs(switchTable) do
	    	switchTable[k] = stable[k];
	    end
    end



    for k,v in ipairs(valueTable) do
    	valueTable[k] = 0;
    end 

    for k,v in ipairs(switchTable) do
    	switchTable[k] = 0
    end

    

    InstructionTitle="";
    InstructionValue = 0.2;
	-- InstructionUin = 0
	InstructionTable = ""
end


function SignalParserFrameHelpBtn_OnClick()
	local bkg =getglobal("SignalParserFrameHelpBtnBkg");
	local tips= getglobal("SignalParserFrameHelpBtnTips");
	if bkg:IsShown() then
		bkg:Hide();
		tips:Hide();
	else
		bkg:Show();
		tips:Show();
	end
end



function WirelessLabelBtn_OnClick()
	local n = string.sub(this:GetName(),-1,-1);
	local btn = getglobal("SignalParserFrameTopBoxIndexB"..n);
	local uv = getglobal("SignalParserFrameTopBoxIndexUV"..n);

	local number = tonumber(n);
	if not btn:IsShown() then
		btn:Show();
		uv:Show();
		switchTable[number] = 1;	
	else

		btn:Hide();
		uv:Hide();
		switchTable[number] = 0;	
	end

	for i=1,32 do
		if btn:IsShown() then
			getglobal("SignalParserBoxItem"..n):Disable();
			n=n+8;
		else
			getglobal("SignalParserBoxItem"..n):Enable();
			n=n+8;
		end
	end

end



function InstructionLabelBtn_OnClick()
	local n = string.sub(this:GetName(),20,-1);
	n = tonumber(n);

	for k,v in ipairs(valueTable) do
		if n==k then
			if valueTable[n] == 1 then
				valueTable[n] = 0
			else
				valueTable[n] = 1
			end
		end
	end
	InstructionLabelBtn_UpdateUV();
end

--刷新红黄指令颜色
function InstructionLabelBtn_UpdateUV()

	-- local table = StrToTable(InstructionTable);
	for k,v in ipairs(valueTable) do
		local instructionUV = getglobal("SignalParserBoxItem"..k.."Y");
		if valueTable[k] == 1 then
			instructionUV:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			instructionUV:SetTexUV("zhiling_btn_h");
			-- instructionUV:SetColor(0,0, 0)
		elseif valueTable[k] == 0 then
			instructionUV:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			instructionUV:SetTexUV("zhiling_btn_n");
			-- instructionUV:SetColor(136, 136, 136)
		end
	end
end

-- 标题
function SignalParserTitle_OnFocusLost()
    if getglobal("SignalParserFrameTitle"):IsShown() then
    	InstructionTitle = ReplaceFilterString(this:GetText())
    	InstructionTitle = LuaReomve(InstructionTitle," ");  --去掉空格
	    if Utf8StringLen(InstructionTitle) > 10 then        
	        InstructionTitle = Utf8StringSub(InstructionTitle, 10)
	        ShowGameTips(GetS(3244), 3)
	    end
	    this:SetText(InstructionTitle)
    end
end


-- 保存
function SignalParserFrameSaveBtn_OnClick(flag)
	    -- 保存数据
    if flag then
    	local itable = TableToStr(valueTable);
    	local stable = TableToStr(switchTable);
        local str = InstructionTitle.."|"..string.format("%d",InstructionValue).."|"..itable.."|"..stable;

        if string.len(str) == 1 then
            CurMainPlayer:writeInstruction(CurMainPlayer:getCurShortcut() + SHORTCUT_START_INDEX, "")
        else
            CurMainPlayer:writeInstruction(CurMainPlayer:getCurShortcut() + SHORTCUT_START_INDEX, str)
        end

        --刷新手上指令
        CurMainPlayer:setCurShortcut(MainPlayerAttrib:getCurShotcut())
        getglobal("SignalParserFrame"):Hide()

    else
        getglobal("SignalParserFrame"):Hide()
    end

    for k,v in ipairs(valueTable) do
    	valueTable[k] = 0;
    end 

    for k,v in ipairs(switchTable) do 
    	switchTable[k] = 0;
    end
    InstructionTitle=""
	InstructionValue = 0.2
	InstructionTable = ""
	InstructionSwitchTable= ""
end


function InstructionParse(str)
    local InstructionValue = 0.2
    local InstructionTitle = ""
    local InstructionTable = ""
    local InstructionSwitchTable = ""
        
    while (str ~= nil and string.len(str) > 0) do
        local pos_beg = 1
        local pos_end = string.find(str, "|")
        if pos_end == nil then
            break
        end
        InstructionTitle = string.sub(str, pos_beg, pos_end-1);


        pos_beg = pos_end+1
        pos_end = string.find(str, "|", pos_beg)
        if pos_end == nil then
            break
        end
        InstructionValue = tonumber(string.sub(str, pos_beg, pos_end-1),10);
        

        pos_beg = pos_end+1
        pos_end = string.find(str, "|", pos_beg)
        if pos_end == nil then
            break
        end
        InstructionTable = string.sub(str, pos_beg, pos_end-1)


        pos_beg = pos_end+1
        InstructionSwitchTable = string.sub(str, pos_beg)
        break
    end

    return InstructionTitle, InstructionValue,InstructionTable,InstructionSwitchTable
end



function SignalParserFrame_OnEvent()
	-- InstructionLabelBtn_UpdateUV();
end



function ToStringEx(value)
    if type(value)=='table' then
       return TableToStr(value)
    elseif type(value)=='string' then
        return "\'"..value.."\'"
    else
       return tostring(value)
    end
end



function TableToStr(t)
    if t == nil then return "" end
    local retstr= "{"

    local i = 1
    for key,value in pairs(t) do
        local signal = ","
        if i==1 then
          signal = ""
        end

        if key == i then
            retstr = retstr..signal..ToStringEx(value)
        else
            if type(key)=='number' or type(key) == 'string' then
                retstr = retstr..signal..'['..ToStringEx(key).."]="..ToStringEx(value)
            else
                if type(key)=='userdata' then
                    retstr = retstr..signal.."*s"..TableToStr(getmetatable(key)).."*e".."="..ToStringEx(value)
                else
                    retstr = retstr..signal..key.."="..ToStringEx(value)
                end
            end
        end

        i = i+1
    end

     retstr = retstr.."}"
     return retstr
end



function StrToTable(str)
    if str == nil or type(str) ~= "string" then
        return
    end
    
    return loadstring("return " .. str)()
end


function LuaReomve(str,remove)
    local lcSubStrTab = {}
    while true do
        local lcPos = string.find(str,remove)
        if not lcPos then
            lcSubStrTab[#lcSubStrTab+1] =  str    
            break
        end
        local lcSubStr  = string.sub(str,1,lcPos-1)
        lcSubStrTab[#lcSubStrTab+1] = lcSubStr
        str = string.sub(str,lcPos+1,#str)
    end
    local lcMergeStr =""
    local lci = 1
    while true do
        if lcSubStrTab[lci] then
            lcMergeStr = lcMergeStr .. lcSubStrTab[lci] 
            lci = lci + 1
        else 
            break
        end
    end
    return lcMergeStr
end



function StringToTable(s)
    local tb = {}






    for utfChar in string.sub(s, "[%z\1-\127\194-\244][\128-\191]*") do
        table.insert(tb, utfChar)
    end
    
    return tb
end