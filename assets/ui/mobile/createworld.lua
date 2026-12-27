CurNewWorldType = -1;   -- 0：冒险 1：创造 4：玩法

local creatingWorldModInfo = nil;
local isLoadedDefaultMod = false;
local function getBuildingGenStatePath()
    if getStoragePath == nil or getCurrentMapId == nil then return nil; end
    local base = getStoragePath();
    local mapId = getCurrentMapId();
    if not base or not mapId then return nil; end  --必须已进入世界拿到地图ID
    return base .. "/" .. mapId .. "/file";
end

local function readWorldBuildingGenState()
    local path = getBuildingGenStatePath();
    if not path then return false; end
    local f = io.open(path, "r");
    if f then
        local content = f:read("*a") or "";
        f:close();
        if content:match("false") then return false; end
        return true;
    end
    return false;  --文件不存在：默认不生成
end

local function writeWorldBuildingGenState(enabled)
	local path = getBuildingGenStatePath();
	if not path then
		return;
	end
	local dir = path:match("(.-)[^\\/]+$");
	if dir and ensureDir ~= nil then ensureDir(dir); end
	local f = io.open(path, "w");
	if f then
		f:write(enabled and "true" or "false");
		f:close();
	end
end

WorldBuildingGenerateEnabled = readWorldBuildingGenState();

local CreateWorldParamTable = {
    {StringId=6311, Value=0},  --经典模式的难度值
    {StringId=6312, Value=2},  --极限模式的难度值
    {StringId=6572, Value=6},  --自由模式的难度值
    {StringId=6313, Value=1},  --随机地形
    {StringId=6315, Value=0},  --平坦地形默认值
    {StringId=4544, Value=1},  --空岛地形(LLDO:改成自定义地形, 自定义的地形类型和随机一样都是1)
};
local FlatTerrainTypeList = {10, 11, 0};			--平坦地形参数列表

local FlatTerrainTable = {
    1144,1145,1146
};
local PromptTable = {
    6573,6574,6575,6576,6577,9095,
};

local BigPicTable = {
    "ui/mobile/texture/bigtex_comm/cjsj_beijing03.png", --冒险
    "ui/mobile/texture/bigtex_comm/cjsj_beijing01.png", --创造
};

local CreateWorldData

function CreateWorldFrameReset()
   CreateWorldData  = {
        CurGameMode=1,      -- 1：冒险，2：创造
        ShowConfig=false,

        SurvivalMode = {
            DifficultyModeIndex=1,
            TerrainModeIndex=4,
            IsUseRandomTerrainSeed=false,
            FlatTerrainIndex=3,
        },

        CreateMode = {
            TerrainModeIndex=4,
            IsUseRandomTerrainSeed=false,
            FlatTerrainIndex=3, 
        },
    };

    -- 每次重置从文件读回建筑生成状态（无文件默认不生成 false）
    WorldBuildingGenerateEnabled = readWorldBuildingGenState();
end

function CreateWorldFrameUpdate()
    local picFrame = getglobal("CreateWorldFrameBigPicFrame")
    local curParamFrame

    --模式按钮
    for i=1, 2 do
        local modeBtn = getglobal("CreateWorldFrameModeBtn"..i)
        local checkBtn = getglobal(modeBtn:GetName().."CheckBkg")
        local arrowBkg = getglobal("CreateWorldFrameArrow"..i)
        local btnOutBkg = getglobal(modeBtn:GetName().."OutBkg")
        local paramFrame = getglobal("CreateWorldFrameParamFrame"..i)
        local gameTitle = getglobal("CreateWorldFrameBigPicFrameName")

        if i == CreateWorldData.CurGameMode then
            checkBtn:Show()
            arrowBkg:Hide()
            btnOutBkg:Show()
            if CreateWorldData.ShowConfig then
                paramFrame:Show()
                curParamFrame = paramFrame
            else
                paramFrame:Hide()
                if i == 1 then                    
                    gameTitle:SetText(GetS(CreateWorldParamTable[CreateWorldData.SurvivalMode.DifficultyModeIndex].StringId))
                elseif i == 2 then
                    gameTitle:SetText(GetS(9007))
                end
            end
        else
            btnOutBkg:Hide();
            checkBtn:Hide()
            arrowBkg:Hide()
            paramFrame:Hide()
        end

        for j=1,8 do
            local cornerPic = getglobal(modeBtn:GetName().."CornerPic"..j)
            
            cornerPic:Hide()
            if i == 1 and CreateWorldData.CurGameMode == 1 and j <=4 then
                cornerPic:Show()
            end
            if i == 2 and CreateWorldData.CurGameMode == 2 and j>4 then
                cornerPic:Show()
            end
        end

        Log("CreateWorldFrameUpdate"..i)
    end

    --右边区域
    if CreateWorldData.ShowConfig then
        picFrame:Hide()

        --初始化参数窗口
        local curDifficultyIndex=-1
        local curTerrainIndex=-1
        local minBtnNum=1
        local maxBtnNum=6
        local docName
        local flatTerrainIndex
        local IsUseSeed, IsRandomTerrain, IsFlatTerrain, IsTerrainEdit, IsFreeDifficultyMode

        if CreateWorldData.CurGameMode == 2 then minBtnNum=4;maxBtnNum=5; end

        --UI数据初始化
        if CreateWorldData.CurGameMode == 1 then
            curDifficultyIndex = CreateWorldData.SurvivalMode.DifficultyModeIndex
            curTerrainIndex = CreateWorldData.SurvivalMode.TerrainModeIndex
            docName = AccountManager:getNickName()..GetS(59)
            IsUseSeed = CreateWorldData.SurvivalMode.IsUseRandomTerrainSeed
            if CreateWorldData.SurvivalMode.DifficultyModeIndex == 3 then
                IsFreeDifficultyMode = true
                getglobal("CreateWorldFrameParamFrame1Btn6"):Show();
            else
                IsFreeDifficultyMode = false
                getglobal("CreateWorldFrameParamFrame1Btn6"):Hide();
            end
            if CreateWorldData.SurvivalMode.TerrainModeIndex == 4 then
                IsRandomTerrain = true
                IsFlatTerrain = false
                IsTerrainEdit = false;
            elseif CreateWorldData.SurvivalMode.TerrainModeIndex == 5 then
                IsRandomTerrain = false;
                IsFlatTerrain = true
                IsTerrainEdit = false;
            elseif CreateWorldData.SurvivalMode.TerrainModeIndex == 6 then
                --LLDO:自定义地形
                IsRandomTerrain = false;
                IsFlatTerrain = false
                IsTerrainEdit = true;
            end
            flatTerrainIndex = CreateWorldData.SurvivalMode.FlatTerrainIndex
        else
            curTerrainIndex = CreateWorldData.CreateMode.TerrainModeIndex
            docName = AccountManager:getNickName()..GetS(60)
            IsUseSeed = CreateWorldData.CreateMode.IsUseRandomTerrainSeed
            IsFreeDifficultyMode = false
            if CreateWorldData.CreateMode.TerrainModeIndex == 4 then
                IsRandomTerrain = true
                IsFlatTerrain = false
                IsTerrainEdit = false;
            elseif CreateWorldData.CreateMode.TerrainModeIndex == 5 then
                IsRandomTerrain = false
                IsFlatTerrain = true
                IsTerrainEdit = false;
            end
            flatTerrainIndex = CreateWorldData.CreateMode.FlatTerrainIndex
        end

        --按钮
        for i=minBtnNum, maxBtnNum do
            local btn = getglobal(curParamFrame:GetName().."Btn"..i)
            local btnPushedTexture = getglobal(btn:GetName().."Pushed")
            local btnNormalTexture = getglobal(btn:GetName().."Normal")
            local name = getglobal(btn:GetName().."Name")
            
            name:SetText(GetS(CreateWorldParamTable[i].StringId))

            if curDifficultyIndex ~= -1 and i >= 1 and i <= 3 then
                if curDifficultyIndex == i then
                    local desc = getglobal(curParamFrame:GetName().."DifficultyDesc")
                    desc:SetText(GetS(PromptTable[curDifficultyIndex]))

                    btnPushedTexture:Show()
                    btnNormalTexture:Hide()
                else
                    btnPushedTexture:Hide()
                    btnNormalTexture:Show()
                end
            elseif curTerrainIndex ~= -1 and i >=4 and i<=6 then
                if curTerrainIndex == i then
                    local desc = getglobal(curParamFrame:GetName().."TerrainDesc")
                    desc:SetText(GetS(PromptTable[curTerrainIndex]))

                    btnPushedTexture:Show()
                    btnNormalTexture:Hide()
                else
                    btnPushedTexture:Hide()
                    btnNormalTexture:Show()
                end
            end

            if i == 3 then
                --LLDO:高级模式红点显示
                local retTag = getglobal(btn:GetName() .. "RedTag");
                if not AccountManager:getNoviceGuideState("createmapHighMode") then
                    retTag:Show();
                else
                    retTag:Hide();
                end
            end
        end

        --存档名称
        getglobal(curParamFrame:GetName().."NameEdit"):SetDefaultText(docName);

        --随机地形参数
        local randomFrame = getglobal(curParamFrame:GetName().."RandomTerrainParamFrame")
        if IsRandomTerrain  then
            local seedFrame = getglobal(curParamFrame:GetName().."RandomTerrainParamFrameSeedEditFrame")
	        local switchName = getglobal(curParamFrame:GetName().."RandomTerrainParamFrameSeedSwitch")
	        local switchBkg = getglobal(switchName:GetName().."Bkg")
	        local switchPoint = getglobal(switchName:GetName().."Point")
	
	        if not IsUseSeed  then
		        switchPoint:SetPoint("left", switchName:GetName(), "left", 4, -3);
                seedFrame:Hide()
	        else
		        switchPoint:SetPoint("right", switchName:GetName(), "right", -6, -3);
                seedFrame:Show()
	        end
            randomFrame:Show()
        else
            randomFrame:Hide()
        end

        --平坦地形参数        
        local flatFrame = getglobal(curParamFrame:GetName().."FlatTerrainParamFrame")
        if IsFlatTerrain  then
            for i=1,3 do
                local check = getglobal(curParamFrame:GetName().."FlatTerrainParamFrameCheckbox"..i.."Tick")
                local name = getglobal(curParamFrame:GetName().."FlatTerrainParamFrameCheckbox"..i.."Name")

                name:SetText(GetS(FlatTerrainTable[i]))
	            if flatTerrainIndex == i then
		            check:Show()
	            else
		            check:Hide()
	            end
            end

            flatFrame:Show()
        else
            flatFrame:Hide()
        end

        --LLDO:自定义地形参数(创造模式没有这个)
        local terraineditFrame = getglobal(curParamFrame:GetName().."TerrainEditTerrainParamFrame");
        if IsTerrainEdit then
            terraineditFrame:Show();
        else
            terraineditFrame:Hide();
        end

        --插件（自由模式）
        local freeModeFrame = getglobal(curParamFrame:GetName().."FreeModeParamFrame")
        if IsFreeDifficultyMode  then
            freeModeFrame:Show()
	        if creatingWorldModInfo then
		        getglobal(freeModeFrame:GetName().."Desc1"):SetText(GetS(4099, creatingWorldModInfo.componentCount));
		        getglobal(freeModeFrame:GetName().."Desc2"):SetText(GetS(4100, creatingWorldModInfo.modCount));
	        else
		        getglobal(freeModeFrame:GetName().."Desc1"):SetText(GetS(4099, 0));
		        getglobal(freeModeFrame:GetName().."Desc2"):SetText(GetS(4100, 0));
	        end
        else
            freeModeFrame:Hide()
        end
         
    else
        local pic = getglobal(picFrame:GetName().."BigPic")
        pic:SetTexture(BigPicTable[CreateWorldData.CurGameMode])
        picFrame:Show()

        --LLDO:设置按钮红点
        if not AccountManager:getNoviceGuideState("createmapset") then
            getglobal("CreateWorldFrameBigPicFrameBackFrameRedTag"):Show();
        else
            getglobal("CreateWorldFrameBigPicFrameBackFrameRedTag"):Hide();
        end
    end

    --同步两个二级面板的世界建筑生成开关显示
    CreateWorldFrameBuildingGenSwitchBtnState(WorldBuildingGenerateEnabled);
end

function CreateWorldFrameShowConfig(shown)
    CreateWorldData.ShowConfig = shown
    CreateWorldFrameUpdate()
end

function OnCreateWorldChooseModFinished(leavingframe, userdata)
	Log("OnCreateWorldChooseModFinished");
	if creatingWorldModInfo then

		if creatingWorldModInfo.componentCount ~= leavingframe.componentCount then

			creatingWorldModInfo.componentCount = leavingframe.componentCount;
		end

		if creatingWorldModInfo.modCount ~= leavingframe.modCount then
			
			creatingWorldModInfo.modCount = leavingframe.modCount;

		end
	end
    CreateWorldFrameUpdate()
end

--创建世界
function CJSJ_CheateWorld()
	Log("CJSJ_CheateWorld:");

    local worldType, worldName, terraitType, seedName
    local needCopyMod = false

	if 1 == CreateWorldData.CurGameMode then    --冒险模式
        worldType = CreateWorldParamTable[CreateWorldData.SurvivalMode.DifficultyModeIndex].Value
        terraitType = CreateWorldParamTable[CreateWorldData.SurvivalMode.TerrainModeIndex].Value
        
        -- 自由模式
        if CreateWorldData.SurvivalMode.DifficultyModeIndex == 3 then
	        local modUUids = GetSelectedModTable();
	        Log("modUUids = ");
	        var_dump(modUUids);

	        for i=1, #modUUids do
		        local uuid = modUUids[i];

		        ModMgr:markForAddMod(uuid);

		        statisticsGameEvent(506, '%lls', modUUids[i], '%d', 3);
	        end

	        if #modUUids > 0 then
		        statisticsGameEvent(508);
	        end
        end

        --平坦地形，且选择了平坦地的具体类型
        if terraitType == 0 and CreateWorldData.SurvivalMode.FlatTerrainIndex ~= -1 then
            terraitType = FlatTerrainTypeList[CreateWorldData.SurvivalMode.FlatTerrainIndex]
        end

        --地图名字
        local edit = getglobal("CreateWorldFrameParamFrame1NameEdit");
        worldName = edit:GetText()
	    if CheckFilterString(worldName) then return end
	    if string.len(worldName) == 0 then
            worldName = AccountManager:getNickName()..GetS(59)
	    end

        --种子名字
        if CreateWorldData.SurvivalMode.IsUseRandomTerrainSeed then
            seedName = getglobal("CreateWorldFrameParamFrame1RandomTerrainParamFrameSeedEditFrameEdit"):GetText()
        else
            seedName = ""
        end

    elseif 2 == CreateWorldData.CurGameMode then    --创造模式
        worldType = 1
        terraitType = CreateWorldParamTable[CreateWorldData.CreateMode.TerrainModeIndex].Value

        --平坦地形，且选择了平坦地的具体类型
        if terraitType == 0 and CreateWorldData.CreateMode.FlatTerrainIndex ~= -1 then
            terraitType = FlatTerrainTypeList[CreateWorldData.CreateMode.FlatTerrainIndex]
        end

        --地图名字
        local edit = getglobal("CreateWorldFrameParamFrame2NameEdit");
        worldName = edit:GetText();
	    if CheckFilterString(worldName) then return end
	    if string.len(worldName) == 0 then
            worldName = AccountManager:getNickName()..GetS(60)
	    end

        --种子名字
        if CreateWorldData.CreateMode.IsUseRandomTerrainSeed then
            seedName = getglobal("CreateWorldFrameParamFrame2RandomTerrainParamFrameSeedEditFrameEdit"):GetText()
        else
            seedName = ""
        end
    end

    
    -- 自由模式，复制系统默认mod
    if worldType == 6 and getglobal("CreateWorldFrameParamFrame1FreeModeParamFrameCheckboxAddDefaultModTick"):IsShown() then
        needCopyMod = true
    end
    
    print("requestCreateWorld param: ", worldType, worldName, terraitType, seedName, AccountManager:getRoleModel())

    --创建世界时还没进入新世界，getCurrentMapId() 拿不到新地图ID，文件此刻写不进去。
    --设置"待落盘"标记+保存状态，进世界后由 playmain 用当前地图ID写入 file。
    WorldBuildingGenPendingWrite = true;

	--创造新世界
	if true then
		if AccountManager:requestCreateWorld(worldType, worldName, terraitType, seedName, AccountManager:getRoleModel(), 0,0,0,0, needCopyMod) then
			getglobal("CreateWorldFrame"):Hide();
			ShowLoadingFrame();
			if not AccountManager:getNoviceGuideState("createworld") then
				AccountManager:setNoviceGuideState("createworld", true);
			end
			StatisticsWorldCreationEvent(worldType);
			statisticsGameEvent(8003,"%d",worldType);
			statisticsGameEvent(8006,"%d",worldType);
            if CreateMapGuideStep == 4 then
                statisticsGameEvent(901, '%s', "NoviceCreateMap","%d",GuideLobby,"save",true);
                CreateMapGuideStep = 0;
            end
		end	
	end
end

function CreateWorld_OnLoad()
    CreateWorldFrameReset()
    CreateWorldFrameUpdate()
end

function CreateWorld_OnShow()
    isLoadedDefaultMod = false;
    CreateWorldFrameReset();

    local tick = getglobal("CreateWorldFrameParamFrame1FreeModeParamFrameCheckboxAddDefaultModTick");
	if not tick:IsShown() then
		tick:Show();
	end

    if creatingWorldModInfo == nil then
		Log("requestCreateMod...");
		if ModEditorMgr:requestCreateTempMapMod() == true then
			creatingWorldModInfo = {};

			local uuid = ModEditorMgr:getCurrentEditModUuid();  --the mod just created
			creatingWorldModInfo.defaultMapModUuid = uuid;

			creatingWorldModInfo.componentCount = 0;
			creatingWorldModInfo.modCount = 0;

			Log("uuid = "..uuid);

			ClearSelectedMods();

			--add to map mods list
			table.insert(MapLoadedMods, uuid);
		end
    else
        creatingWorldModInfo.componentCount = 0;
		creatingWorldModInfo.modCount = 0;
	end
    
    CreateWorldFrameUpdate()
end

function CreateWorld_OnHide()
    local tips = getglobal("RegulationsTipsFrame");
    if tips:IsShown() then
        tips:Hide();
    end
end

function CreateWorldFrameSurvivalBtn_OnClick()
    CreateWorldData.CurGameMode = 1
    CurNewWorldType = 0    
    CreateWorldData.ShowConfig = false;
    CreateWorldFrameUpdate()
end

function CreateWorldFrameTipFrame_OnClick()
    CreateWorldFrameTipBtn_OnClick()
end

function CreateWorldFrameTipBtn_OnClick()
    local tip = getglobal("CreateWorldFrameParamFrame1FreeModeParamFrameTipFrame");
    if tip:IsShown() then
        tip:Hide()
    else
        tip:Show()
    end
end

function CreateWorldFrameCreateBtn_OnClick()
    CreateWorldData.CurGameMode = 2
    CurNewWorldType = 1
    CreateWorldData.ShowConfig = false;
    CreateWorldFrameUpdate()
end

function CJSJ_BtnTemplate_OnClick()
    local btnID = this:GetClientID()

    if btnID == 3 then
        --LLDO:高级模式, 红点
        if not AccountManager:getNoviceGuideState("createmapHighMode") then
            AccountManager:setNoviceGuideState("createmapHighMode", true);
        end
    end

    if CreateWorldData.CurGameMode == 1 then
        if btnID >= 1 and btnID <= 3 then
            --自定义地形
            if CreateWorldData.SurvivalMode.DifficultyModeIndex == 3 and btnID ~= 3 then
                --从高级模式, 切换到别的模式, 地形初始化为随机
                CreateWorldData.SurvivalMode.TerrainModeIndex = 4;
            end

            CreateWorldData.SurvivalMode.DifficultyModeIndex = btnID

            -- 加载系统默认插件
            if btnID == 3 and isLoadedDefaultMod == false then
                
                isLoadedDefaultMod = true
            end
        end
        if btnID >= 4 and btnID <= 6 then
            CreateWorldData.SurvivalMode.TerrainModeIndex = btnID
        end
    else
        if btnID >= 4 and btnID <= 6 then
            CreateWorldData.CreateMode.TerrainModeIndex = btnID
        end
    end
    CreateWorldFrameUpdate()
end

function CreateWorldFrameSwitchBtn_OnClick()
	local switchName = this:GetName();
	local state = false;
	local bkg = getglobal(this:GetName().."Bkg");
	local point = getglobal(switchName.."Point");
	
	if point:GetRealLeft() - bkg:GetRealLeft() > 20  then			--先前状态：开
		point:SetPoint("left", this:GetName(), "left", 4, -3);
		state = false;
	else								--先前状态：关
		point:SetPoint("right", this:GetName(), "right", -6, -3);
		state = true;
	end

    if CreateWorldData.CurGameMode == 1 then
        CreateWorldData.SurvivalMode.IsUseRandomTerrainSeed = state
    else
        CreateWorldData.CreateMode.IsUseRandomTerrainSeed = state
    end
    CreateWorldFrameUpdate()
end

--世界建筑生成开关：同步冒险/创造两个二级面板的显示
function CreateWorldFrameBuildingGenSwitchBtnState(bIsOpen)
    if bIsOpen == nil then
        WorldBuildingGenerateEnabled = readWorldBuildingGenState();
        bIsOpen = WorldBuildingGenerateEnabled;
    end
    local switchNames = {
        "CreateWorldFrameParamFrame1BuildingGenSwitch",
        "CreateWorldFrameParamFrame2BuildingGenSwitch",
    };
    for i = 1, #switchNames do
        local switchName = switchNames[i];
        local point = getglobal(switchName.."Point");
        local stateText = getglobal(switchName.."StateText");
        if point then
            if bIsOpen then
                point:SetPoint("right", switchName, "right", -6, -3);
                if stateText then stateText:SetText("开"); end
            else
                point:SetPoint("left", switchName, "left", 4, -3);
                if stateText then stateText:SetText("关"); end
            end
        end
    end
end

function CreateWorldFrameBuildingGenSwitch_OnClick()
    local switchName = this:GetName();
    local bkg = getglobal(switchName.."Bkg");
    local point = getglobal(switchName.."Point");

    if point:GetRealLeft() - bkg:GetRealLeft() > 20 then	--先前状态：开，点击后关闭
        WorldBuildingGenerateEnabled = false;
    else													--先前状态：关，点击后开启
        WorldBuildingGenerateEnabled = true;
    end
    --写入文件持久化（建筑生成逻辑后续读此文件决定是否生成）
    writeWorldBuildingGenState(WorldBuildingGenerateEnabled);
    CreateWorldFrameBuildingGenSwitchBtnState(WorldBuildingGenerateEnabled);
    --同步世界规则面板的开关（函数可能尚未加载，判空）
    if CreateWorldRuleBuildingGenSwitchBtnState ~= nil then
        CreateWorldRuleBuildingGenSwitchBtnState(WorldBuildingGenerateEnabled);
    end
end

function CreateWorldFrameCheckBox_OnClick()
    local btnID = this:GetClientID()
	local btnName = this:GetName();
	local tick = getglobal(this:GetName().."Tick");
    local value

    if CreateWorldData.CurGameMode == 1 then
        if btnID == CreateWorldData.SurvivalMode.FlatTerrainIndex then
            return
        end
    else
        if btnID == CreateWorldData.CreateMode.FlatTerrainIndex then
            return
        end
    end

	if tick:IsShown() then
		tick:Hide();
        value = false
	else
		tick:Show();
        value = true
	end

    if CreateWorldData.CurGameMode == 1 then
        CreateWorldData.SurvivalMode.FlatTerrainIndex = btnID
    else
        CreateWorldData.CreateMode.FlatTerrainIndex = btnID
    end
    CreateWorldFrameUpdate()
end

function CreateWorldFrameBackBtn_OnClick()
	getglobal("BackgroundFrame"):Hide();
	getglobal("CreateWorldFrame"):Hide();
	getglobal("LobbyFrame"):Show();
end

function CreateWorldFrameAdvancedSetBtn_OnClick()
    CurNewWorldType = 4;

	local nickName = AccountManager:getNickName();
    getglobal("WorldRuleBoxMapNameEdit"):SetDefaultText(nickName..GetS(674));
    UpdateMapModInfo()

    getglobal("CreateWorldFrame"):Hide();
    getglobal("CreateWorldRuleFrame"):Show();
end

function CreateWorldChooseModBtn2_OnClick()
	FrameStack.reset();
	local args = {
		editmode = 3,
		uuid = creatingWorldModInfo.defaultMapModUuid,
	};
	FrameStack.enterNewFrame("MyModsEditorFrame", args, OnCreateWorldChooseModFinished);

	--td统计
	statisticsGameEvent(507);
end

function CreateWorldFrameStartBtn_OnClick()
    if CreateMapGuideStep == 3 then
        CreateMapGuideStep = 4;
        CreateMapGuide();
    end
    CJSJ_CheateWorld()


end

function CreateWorldFrameParamFrame1NameEdit_OnFocusLost()

end

function CreateWorldFrameParamFrame2NameEdit_OnFocusLost()

end

function CreateWorldFrame_OnEnterPressed()
    CJSJ_CheateWorld()
end

function CreateWorld_Param1FrameBackBtn_OnClick()
    CreateWorldFrameShowConfig(false)
end

function CreateWorld_Param2FrameBackBtn_OnClick()
    CreateWorldFrameShowConfig(false)
end

function CreateWorld_BigPicFrameBackBtn_OnClick()
    CreateWorldFrameShowConfig(true)

    --LLDO:红点
    if not AccountManager:getNoviceGuideState("createmapset") then
        Log("createmapset: Set True !!!");
        AccountManager:setNoviceGuideState("createmapset", true);
    end
end

function CreateWorldFrameCheckBoxAddDefaultMod_OnClick()
	local tick = getglobal("CreateWorldFrameParamFrame1FreeModeParamFrameCheckboxAddDefaultModTick");

	if tick:IsShown() then
		tick:Hide();
	else
		tick:Show();
	end
end

-----------------------------------------------------RegulationsTips---------------------------------------------------
RegulationsTipsFrameAlpha = 0;
function RegulationsTipsFrame_OnLoad()
     this:setUpdateTime(0.1);
end

function RegulationsTipsFrame_OnUpdate()
    RegulationsTipsFrameAlpha = RegulationsTipsFrameAlpha - 0.02;
    if RegulationsTipsFrameAlpha > 1 or RegulationsTipsFrameAlpha < 0 then RegulationsTipsFrameAlpha = 1; end

    if RegulationsTipsFrameAlpha < 0.4 then
        getglobal("RegulationsTipsFrameBkg"):SetBlendAlpha(RegulationsTipsFrameAlpha);
        getglobal("RegulationsTipsFrameTitle"):SetBlendAlpha(RegulationsTipsFrameAlpha);
    end
    
    if RegulationsTipsFrameAlpha < 0.03 then
        getglobal("RegulationsTipsFrame"):Hide();
    end
end

function RegulationsTipsFrame_OnShow()
    RegulationsTipsFrameAlpha = 1;
    getglobal("RegulationsTipsFrameBkg"):SetBlendAlpha(RegulationsTipsFrameAlpha);
    getglobal("RegulationsTipsFrameTitle"):SetBlendAlpha(RegulationsTipsFrameAlpha);
    ClientMgr:playSound2D("sounds/ui/info/guide_get.ogg", 1);
end

function RegulationsTipsFrame_OnHide()
    RegulationsTipsFrameAlpha = 0;
end
---------------------------------------------------------------------------------------------------------------------------