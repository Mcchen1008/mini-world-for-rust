	
local MapMaterialFrame_FirstShow = true;
local MaterialMods_Max = 20;

local allMatModDescs = {};
local defaultMatModDesc = nil;

local curWorldOwid = nil;
local originWorldMatModDesc = nil;
local curWorldMatModDesc = nil;

local MapMaterialInfo_ModDesc = nil;

function MapMaterialFrame_BeginEdit(owid)
	Log("MapMaterialFrame_BeginEdit "..owid);

	--LLDO:刷新一下材质包
	ModMgr:updateModList(false);

	curWorldOwid = owid;

	--
	-- mods in library
	--
	allMatModDescs = {};
	table.insert(allMatModDescs, defaultMatModDesc);
	for i = 0, ModMgr:getAllModCount() - 1 do
		local moddesc = ModMgr:getModDesc(i);
		if moddesc.modtype == ModType_MaterialNonFree then
			table.insert(allMatModDescs, moddesc);
		end
	end
	print('allMatModDescs = ', allMatModDescs);

	--
	-- mods in cur world
	--
	local loadmodflags = LuaInterface:band(LMF_Default, LuaInterface:bnot(LMF_ParseComponents));
	ModMgr:loadWorldMods(curWorldOwid, loadmodflags);

	originWorldMatModDesc = nil;
	for i = 0, ModMgr:getMapModCount() - 1 do
		local mapmoddesc = ModMgr:getMapModDescByIndex(i);
		if mapmoddesc.modtype == ModType_MaterialNonFree then
			originWorldMatModDesc = mapmoddesc;
		end
	end
	if originWorldMatModDesc then
		print('originWorldMatModDesc = ', originWorldMatModDesc.uuid);
	else
		print('originWorldMatModDesc = ', nil);
	end

	curWorldMatModDesc = originWorldMatModDesc;

	getglobal("MapMaterialFrame"):Show();
end

function MapMaterialFrame_EndEdit()
	Log("MapMaterialFrame_EndEdit");

	getglobal("MapMaterialFrame"):Hide();
	getglobal("MapMaterialInfoFrame"):Hide();

	curWorldOwid = nil;
	curWorldMatModDesc = nil;
	originWorldMatModDesc = nil;
	ModMgr:unLoadCurMods(false);
end

function MapMaterialFrame_OnLoad()
	defaultMatModDesc = GameModDesc();
	defaultMatModDesc.uuid = "(defaultMatMod)";
	defaultMatModDesc.name = GetS(4779);
	defaultMatModDesc.author = GetS(4780);
	
	if isAbroadEvn() then
		defaultMatModDesc.authorUin = 1000001000;
	else
		defaultMatModDesc.authorUin = 1000;
	end	
	
	defaultMatModDesc.modetype = 1;
end

function MapMaterialFrame_OnShow()
	if MapMaterialFrame_FirstShow then
		MapMaterialFrame_FirstShow = false;

		InitMaterialModsLayout();
	end

	MapMaterialUpdateMaterialMods();
end

function MapMaterialFrame_OnHide()

end

function MapMaterialFrame_OnUpdate()

end

function MapMaterialFrameCloseBtn_OnClick()
	MapMaterialFrame_EndEdit();
end

function MapMaterialFrameTabsBtn_OnClick()
	
end

function MapMaterialFrameStartGameBtn_OnClick()
	local owid = curWorldOwid;

	if originWorldMatModDesc ~= curWorldMatModDesc then
		Log("applying material mod, owid="..curWorldOwid.." uuid="..tostring(uuid));

		if originWorldMatModDesc then
			ModMgr:deleteModByPath(originWorldMatModDesc.rootDir);
		end

		if curWorldMatModDesc then
			ModMgr:copyModFromLibraryToWorld(curWorldMatModDesc.uuid, curWorldOwid);
		end

		Log("applying succeed");
	end

	MapMaterialFrame_EndEdit();

	ArchiveInfoFrameIntroduceStarGameBtn_OnClick();

--	getglobal("MapMaterialFrame"):Hide();
--	getglobal("LobbyFrame"):Hide();
--	ShowLoadingFrame();
--
--	AccountManager:requestEnterWorld(owid);
	--if worldInfo.worldtype == 0 then
	--	ClientMgr:statisticsGameEvent("EnterSurviveWNum");
	--elseif worldInfo.worldtype == 1 or worldInfo.worldtype == 3 then
	--	ClientMgr:statisticsGameEvent("EnterCreateWNum");
	--elseif worldInfo.worldtype == 2 then
	--	ClientMgr:statisticsGameEvent("EnterExtremityWNum");
	--elseif worldInfo.worldtype == 4 then
	--	ClientMgr:statisticsGameEvent("EnterGameMakerWNum");
	--end
end

function MaterialModTemplateCheckBtn_OnClick()
	local index = this:GetParentFrame():GetClientID();
	local moddesc = allMatModDescs[index];

	local worldInfo = AccountManager:getMyWorldList():findWorldDesc(curWorldOwid);
	--[[
	if worldInfo and worldInfo.realowneruin ~= AccountManager:getUin() then
		ShowGameTips(GetS(4783), 3);
		return;
	end]]

	if moddesc == defaultMatModDesc then
		curWorldMatModDesc = nil;
		MapMaterialUpdateMaterialMods();
	else
		if moddesc.modtype == ModType_MaterialNonFree then  --收费材质包
			ReqGetMaterialModUnlocked(moddesc.uuid, function(isunlocked, moddesc)
				if isunlocked then
					curWorldMatModDesc = moddesc;
					MapMaterialUpdateMaterialMods();
				else
					--ShowGameTips(GetS(4781), 3);
					MessageBox(19, GetS(4781), function(btn)
						if btn == 'left' then
							getglobal("LobbyFrame"):Hide();
							getglobal("MapMaterialFrame"):Hide();
							g_jump_ui_switch[18]();
						end
					end);
				end
			end, moddesc)
		end
	end
end

function MaterialModTemplate_OnClick()
	local index = this:GetClientID();
	local moddesc = allMatModDescs[index];
	SetMapMaterialInfoFrame(moddesc);
end

function InitMaterialModsLayout()
	for i = 1, MaterialMods_Max do
		local x = 9 + ((i - 1) % 2) * 547;
		local y = 8 + math.floor((i - 1) / 2) * 161;
		getglobal("MaterialModsEntry"..i):SetPoint("topleft", "MaterialModsPlane", "topleft", x, y);
	end
end

function MapMaterialUpdateMaterialMods()
	Log("MapMaterialUpdateMaterialMods");

	for i = 1, MaterialMods_Max do
		local modui = getglobal("MaterialModsEntry"..i);
		if i <= #allMatModDescs then
			local moddesc = allMatModDescs[i];
			modui:Show();
			UpdateSingleMatMod(modui, moddesc);
		else
			modui:Hide();
		end
	end

	local plane = getglobal("MaterialModsPlane");
	local minheight = plane:GetRealHeight();
	plane:SetSize(1, math.max(math.ceil(#allMatModDescs / 2) * 161, 530));
end

function UpdateSingleMatMod(modui, moddesc)
	local uiname = modui:GetName();
	if moddesc then
		getglobal(uiname.."Name"):SetText(moddesc.name or "");

		if ModEditorMgr:checkFileExit(moddesc.rootDir.."/icon.png") then
			getglobal(uiname.."Pic"):SetTexture(moddesc.rootDir.."/icon.png", true);
		elseif ModEditorMgr:checkFileExit(moddesc.rootDir.."/icon.png_") then
			getglobal(uiname.."Pic"):SetTexture(moddesc.rootDir.."/icon.png_", true);
		else
			--getglobal(uiname.."Pic"):SetTexture("ui/mobile/texture/bigtex_comm/materialmodthumb.png");
			getglobal(uiname.."Pic"):SetTextureHuiresXml("ui/mobile/texture/uitex.xml");
			getglobal(uiname.."Pic"):SetTexUV("materialmodthumb.png");

		end

		getglobal(uiname.."AuthorName"):SetText(moddesc.author or "");

		getglobal(uiname.."Desc"):SetText(moddesc.description or "");

		--TODO download_count
		local download_num = moddesc.download_count or 0;
		if  lang_show_as_K() and download_num > 1000 then
			getglobal(uiname.."Down"):SetText(string.format("%0.1f", download_num/1000).. 'K');
		elseif  download_num > 10000 then
			getglobal(uiname.."Down"):SetText(string.format("%0.1f", download_num/10000)..GetS(3841)); --X.X万
		else
			getglobal(uiname.."Down"):SetText(tostring(download_num));
		end

		if curWorldMatModDesc and curWorldMatModDesc.uuid == moddesc.uuid then
			getglobal(uiname.."CheckBtnChecked"):Show();
		elseif curWorldMatModDesc == nil and moddesc == defaultMatModDesc then
			getglobal(uiname.."CheckBtnChecked"):Show();
		else
			getglobal(uiname.."CheckBtnChecked"):Hide();
		end

		if originWorldMatModDesc and originWorldMatModDesc.uuid == moddesc.uuid then
			getglobal(uiname.."UseTag"):Show();
		elseif originWorldMatModDesc == nil and moddesc == defaultMatModDesc then
			getglobal(uiname.."UseTag"):Show();
		else
			getglobal(uiname.."UseTag"):Hide();
		end
	else
		getglobal(uiname.."Pic"):SetTexture("");
	end
end

function SetMapMaterialFrameDealMsg(isDeal)
	getglobal("MaterialMods"):setDealMsg(isDeal);
end

--------------------------------------------------------------------------------------

function SetMapMaterialInfoFrame(moddesc)
	MapMaterialInfo_ModDesc = moddesc;

	getglobal("MapMaterialInfoFrameIntroduceName"):SetText(moddesc.name or "");

	getglobal("MapMaterialInfoFrameIntroduceAuthor"):SetText(moddesc.author or "");

	if ModEditorMgr:checkFileExit(moddesc.rootDir.."/icon.png") then
		getglobal("MapMaterialInfoFrameIntroduceThumb"):SetTexture(moddesc.rootDir.."/icon.png", true);
	elseif ModEditorMgr:checkFileExit(moddesc.rootDir.."/icon.png_") then
		getglobal("MapMaterialInfoFrameIntroduceThumb"):SetTexture(moddesc.rootDir.."/icon.png_", true);
	else
		--getglobal("MapMaterialInfoFrameIntroduceThumb"):SetTexture("ui/mobile/texture/bigtex_comm/materialmodthumb.png");
		getglobal("MapMaterialInfoFrameIntroduceThumb"):SetTextureHuiresXml("ui/mobile/texture/uitex.xml");
		getglobal("MapMaterialInfoFrameIntroduceThumb"):SetTexUV("materialmodthumb.png");
	end

	getglobal("MapMaterialInfoFrameIntroduceDesc"):SetText(moddesc.description or "");

	if not getglobal("MapMaterialInfoFrame"):IsShown() then
		getglobal("MapMaterialInfoFrame"):Show();
		SetMapMaterialFrameDealMsg(false);
	end
end

function MapMaterialInfoFrame_OnShow()
	getglobal("MapMaterialInfoFrameMask"):Show();
end

function MapMaterialInfoFrame_OnHide()
	getglobal("MapMaterialInfoFrameMask"):Hide();
	SetMapMaterialFrameDealMsg(true);
end

function MapMaterialInfoFrameCloseBtn_OnClick()
	getglobal("MapMaterialInfoFrame"):Hide();
end

function MapMaterialInfoFrame_OnClick()

end

function MapMaterialInfoFrameMask_OnClick()
	MapMaterialInfoFrameCloseBtn_OnClick();
end
