
hasBlackTools = false;
hasBlackToolNames = {};
g_server_black_tools = {};

g_default_server_black_tools = {
	list = {
	},
	{
		checkversion=">=0.15.0",
		{name="GameGuardian", package="catch_.me_.if_.you_.can_"},
	},
};

function CheckHasCrackTools()
	if _CheckHasCrackTools() then
		MessageBox(4, GetS(3722, (hasBlackToolNames[1] or '')));
		getglobal("MessageBoxFrame"):SetClientString("");
		return true;
	else
		return false;
	end
end

function CheckPCHasCrackTools()
	if _CheckPCHasCrackTools() then
		CrashToolsOutGame(hasBlackToolNames[1] or '');
		return true;
	else
		return false;
	end
end


function _CheckHasCrackTools()
	Log("_CheckHasCrackTools");

	hasBlackTools = false;
	hasBlackToolNames = {};

	local black_tools = g_server_black_tools or g_default_server_black_tools;
	var_dump(black_tools);

	for i = 1, #black_tools do
		local data = black_tools[i];
		Log("CheckVersionMatch: "..ClientMgr:clientVersionStr()..", "..data.checkversion)
		if CheckVersionMatch(ClientMgr:clientVersionStr(), data.checkversion) then

			for j = 1, #data do
				local name = data[j].name;
				local pkgname = data[j].package;
				Log("blacktools: check "..name..": "..pkgname);
				if ClientMgr:CheckAppExist(pkgname) then
					hasBlackTools = true;
					table.insert(hasBlackToolNames, name);
				end
			end

			break;
		end
	end

	return hasBlackTools;
end

function _CheckPCHasCrackTools()
	Log("CheckPCHasCrackTools----")
	hasBlackTools = false;
	hasBlackToolNames = {};

	local black_tools = g_server_black_tools or g_default_server_black_tools;
	for i = 1, #black_tools do
		if CheckVersionMatch(ClientMgr:clientVersionStr(), black_tools[i].checkversion) then
			local data = black_tools.PC_List;
			if data ~= nil then
				for j = 1, #(data) do
					local name = data[j].name;
					local pkgname = data[j].process;
					Log("blacktools: check "..name..": "..pkgname);
					if ClientMgr:CheckAppExist(pkgname) then
						hasBlackTools = true;
						table.insert(hasBlackToolNames, name);
					end
				end
			end
			break;
		end
	end

	return hasBlackTools;

end

function WWW_file_get_black_tools()
	Log("call WWW_file_get_black_tools");
	local file_name_, download_  = getLuaConfigFileInfo( "black_tools" );

	Log("blacktools: load default");
	g_server_black_tools = g_default_server_black_tools;

	if gFunc_isStdioFileExist(file_name_) then
		Log("blacktools: load from cache");
		g_server_black_tools = safe_string2table( gFunc_getSmallFileTxt( file_name_, ns_http.sec ) );
	end

	Log("downloading black_tools lua from: "..download_);
	ns_http.func.downloadLuaConfig( file_name_, download_, ns_data.cf_md5s['black_tools'],  WWW_file_get_black_tools_callback, "cdn" );      --拉取安全黑名单config
end

function WWW_file_get_black_tools_callback( server_data_ )
	Log("call WWW_file_get_black_tools_callback");
	Log("blacktools: load from server");
	g_server_black_tools = server_data_ or {};
	var_dump(g_server_black_tools);

	if ClientMgr:isMobile() then
		CheckHasCrackTools();
	end
end

function ReportCrackToolsInfo()
	Log("ReportCrackToolsInfo");
	if ClientMgr:isMobile() and  _CheckHasCrackTools() then
		for i = 1, #hasBlackToolNames do
			ClientMgr:statisticsGameEvent("CheckCrackTools", "name", hasBlackToolNames[i]);
		end
	else
		for i = 1, #hasBlackToolNames do
			statisticsGameEvent(10000,"%s","PC_CheckCrackTools","%s",hasBlackToolNames[i]);
		end
	end
end
