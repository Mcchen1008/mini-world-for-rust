-- 在文件开头添加背景图片列表
local BackgroundImages = {
    "ui/mobile/texture/bigtex_comm/jzjm_beijing.png",
    "ui/mobile/texture/bigtex_comm/jzjm_beijing1.png",
    "ui/mobile/texture/bigtex_comm/dtxx_beijingtu01.png",
    "ui/mobile/texture/bigtex_comm/dtxx_beijingtu.png",
}

local TipsStringIdBegin = 3202;
local TipsStringIdEnd = 3239;

local randTips = "";
local TimeOut = 0;
local IsStatistics = false;
IsStatisticsEnterGame = false;
StatisticsNewWorldType  = 0;	-- 1新手引导去冒险跳转 2新手引导去逛逛没网时跳转

local CurLoadingProgress = 0;
local RealLoadingProgress = 0;


function LoadingFrame_OnLoad()
	this:RegisterEvent("GE_LOAD_PROGRESS");
	this:RegisterEvent("GE_LOAD_COMPLETE");	
	--this:RegisterEvent("GE_HTTP_DOWNLOAD_PROGRESS");

	this:setUpdateTime(0.05);
end

function LoadingFrame_OnUpdate()
	if TimeOut > 0 then
		TimeOut = TimeOut - arg1;
		if TimeOut <= 0 then
			getglobal("LoadingFrame"):Hide();
			if ClientCurGame:isInGame() then
				ClientMgr:gotoGame("MainMenuStage");
			end
		end
	end
--[[

	if RealLoadingProgress > 0 then
		CurLoadingProgress = CurLoadingProgress + 1;
		if CurLoadingProgress > RealLoadingProgress then
			CurLoadingProgress = RealLoadingProgress;
		end

		if CurLoadingProgress > 100 then
			CurLoadingProgress = 100;
		end

		local value = CurLoadingProgress/100;
		getglobal("LoadingFrameProgressBar"):SetValue(value);
		getglobal("LoadingFrameProgressBarCursorTex"):SetPoint("left", "LoadingFrameProgressBar", "left", 1280*value-2, 0);

		if CurLoadingProgress == 100 then
			getglobal("LoadingFrame"):Hide();
			CurLoadingProgress = 0;
			RealLoadingProgress = 0;
		end
	elseif RealLoadingProgress < 0 then
		getglobal("LoadingFrame"):Hide();
		if RealLoadingProgress == -1 then
			getglobal("LobbyFrame"):Show();
		end
		CurLoadingProgress = 0;
		RealLoadingProgress = 0;
	end
]]
end

function LoadingFrame_OnEvent()
	local ge = GameEventQue:getCurEvent();

	if this:IsShown() then
		if arg1 == "GE_LOAD_PROGRESS" and getglobal("LoadingFrame"):IsShown() then
			RealLoadingProgress = ge.body.loadprogress.progress;

			local value = ge.body.loadprogress.progress/100;
			
			if value > 1 then  
				value = 1;
			end

			
			if ge.body.loadprogress.progress == -2 then
				getglobal("LoadingFrame"):Hide();
				return
			end
			
			if StatisticsNewWorldType > 0 and not IsStatistics then
				if StatisticsNewWorldType == 1 then
					statisticsGameEvent(901, "%s", "G000028","save",true);
				elseif StatisticsNewWorldType == 2 then
					ClientMgr:statisticsGameEvent("G000032");
				end 
				IsStatistics = true;
			end

			if value < 0 then
				getglobal("LoadingFrameProgressBar"):SetValue(1);
				getglobal("LoadingFrameProgressBarCursorTex"):SetPoint("left", "LoadingFrameProgressBar", "left", 1280-2, 0);

				getglobal("LoadingFrame"):Hide();
				getglobal("LobbyFrame"):Show();		
				return;
			else
				getglobal("LoadingFrameProgressBar"):SetValue(value);
				getglobal("LoadingFrameProgressBarCursorTex"):SetPoint("left", "LoadingFrameProgressBar", "left", 1280*value-2, 0);
			end

		end
	end
end

function ShowLoadingFrame(tips, timeout)
    CurLoadingProgress = 0;
    RealLoadingProgress = 0;
    getglobal("LoadingFrameProgressBar"):SetValue(0.01);
    getglobal("LoadingFrameProgressBarCursorTex"):SetPoint("left", "LoadingFrameProgressBar", "left", 1280*0.01-2, 0);

    if not getglobal("LoadingFrame"):IsShown() then
        getglobal("LoadingFrame"):Show();
    end
    
    -- 随机设置背景图片
    local randomBgIndex = math.random(1, #BackgroundImages)
    getglobal("LoadingFrameBkg"):SetTexture(BackgroundImages[randomBgIndex])
    
	--随机提示
	if tips then
		randTips = tips;
	else
		local stringId = math.random(TipsStringIdBegin, TipsStringIdEnd);
		randTips = GetS(stringId);
	end
	if timeout then
		TimeOut = timeout;
	else
		TimeOut = 0;
	end

	--随机提示
	if randTips and #randTips>0 then
		getglobal("LoadingFrameTips"):SetText(randTips);
	end

	--加载的插件数
	local blockCount = 0;
	local actorCount = 0;
	local itemCount = 0;
	local craftCount = 0;
	local modCount = 0;
	local furnaceCount = 0;
	local plotCount = 0;
	local taskCount = 0;
	Log("*** modCount = 0");
	for i = 1, ModMgr:getMapModCount() do
		local moddesc = ModMgr:getMapModDescByIndex(i-1);
		Log("*** mod "..moddesc.uuid);
		if moddesc.uuid == ModMgr:getMapDefaultModUUID() then
			local mod = ModMgr:getMapModByIndex(i-1);
			blockCount = blockCount + ModMgr:getGameModBlockCount(mod);
			actorCount = actorCount + ModMgr:getGameModActorCount(mod);
			itemCount = itemCount + ModMgr:getGameModItemCount(mod);
			craftCount = craftCount + ModMgr:getGameModCraftCount(mod);

			furnaceCount = furnaceCount + ModMgr:getGameModFurnaceCount(mod);
			plotCount = plotCount + ModMgr:getGameModNpcPlotCount(mod);
			taskCount = taskCount + ModMgr:getGameModNpcTaskCount(mod);
		elseif moddesc.modtype == 0 then
			modCount = modCount + 1;
		elseif moddesc.modtype == 1 then
			--material mods doesn't count
		end
	end
	local componentCount = blockCount + actorCount + itemCount + craftCount + furnaceCount + plotCount + taskCount;
	local modTips = getglobal("LoadingFrameModTips");
	if componentCount > 0 or modCount > 0 then
		if AccountManager:getCurWorldId() ~= 0 then
			local worldDesc = AccountManager:findWorldDesc(AccountManager:getCurWorldId());
			if worldDesc.owneruin == AccountManager:getUin() then
				modTips:SetText(GetS(4101));
				modTips:Show();
			else
				modTips:Hide();
			end
		else
			modTips:Hide();
		end
		--modTips:SetText(GetS(4101, componentCount, modCount));
		statisticsGameEvent(510, '%d', modCount, '%d', blockCount, '%d', actorCount, '%d', itemCount, '%d', craftCount, '%d', furnaceCount, '%d', plotCount, '%d', taskCount);
	else
		modTips:Hide();
	end

end

function LoadingFrame_OnShow()
	Log( "call LoadingFrame_OnShow" );
end


function LoadingFrame_OnHide()
	
end

--------------------------------------------------------LoadLoopFrame--------------------------------------------------
function LoadLoopFrame_OnLoad()
	this:setUpdateTime(0.05);
end

function LoadLoopFrame_OnUpdate()
	local LoadLoopFrameTex = getglobal("LoadLoopFrameTex")
	local angle = LoadLoopFrameTex:GetAngle();
	angle = angle + 10;

	if angle > 360 then
		angle = 0;
	end

	LoadLoopFrameTex:SetAngle(angle);
end

--------------------------------------------------------LoadLoopFrame2--------------------------------------------------
function LoadLoopFrame2_OnLoad()
	this:setUpdateTime(0.05);
end

function LoadLoopFrame2_OnUpdate()
	local tex = getglobal("LoadLoopFrame2Tex")
	local angle = tex:GetAngle();
	angle = angle + 10;

	if angle > 360 then
		angle = 0;
	end

	tex:SetAngle(angle);
end

function ShowNoTransparentLoadLoop()
	getglobal("LoadLoopFrame2"):Show();
end

function HideNoTransparentLoadLoop()
	getglobal("LoadLoopFrame2"):Hide();
end


--------------------------------------------------------LoadLoopFrame3--------------------------------------------------
function LoadLoopFrame3_OnLoad()
	this:setUpdateTime(0.05);
end

function LoadLoopFrame3_OnUpdate()
	local tex = getglobal("LoadLoopFrame3Tex")
	local angle = tex:GetAngle();
	angle = angle + 10;

	if angle > 360 then
		angle = 0;
	end

	tex:SetAngle(angle);

	--暂时没用
	if EnterMainMenuInfo.ReopenRoomInfo and EnterMainMenuInfo.ReopenRoomInfo.ReOpen then	--再来一局
		ReOpenRoom();
		EnterMainMenuInfo.ReopenRoomInfo.ReOpen = false;
		getglobal("LoadLoopFrame3"):Hide();
	end
end

function ShowLoadingIndicator(title)
	getglobal("LoadLoopFrame3"):Show();
	if title ~= nil and title ~= "" then
		getglobal("LoadLoopFrame3Title"):SetText(title);
		getglobal("LoadLoopFrame3Title"):Show();
	else
		getglobal("LoadLoopFrame3Title"):Hide();
	end
end

function HideLoadingIndicator()
	getglobal("LoadLoopFrame3"):Hide();
end
