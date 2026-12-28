-- 离线运行补丁（qazwsx 移植版）
-- 原版客户端的部分全局函数由热更新服务器（www 脚本）下发，服务器停止后
-- 这些函数在自带资源里没有定义，调用会报错并中断流程。这里补上行为安全
-- 的本地实现。除本文件外，只改动了 login.lua 的 EnterGame（跳过联网登录）。

-- 登录成功后的命令模式初始化：原版注释"这个函数会加载并强制保存文件"，
-- 作用是把 PC/触屏操作配置落到本地。离线环境用默认配置，无需保存。
if not InitCommandModeForPlayer then
	function InitCommandModeForPlayer()
		Log("InitCommandModeForPlayer: offline default command mode");
		if ClientMgr and ClientMgr.setGameData then
			-- 0 = 默认操作模式；原版登录成功后会把当前配置强制写盘
			ClientMgr:setGameData("commandmode", 0);
		end
	end
end

-- 大厅邮件红点：离线没有邮件服务，红点保持隐藏（默认就是隐藏）
if not UpdateMiniLobbyFrameMailRedTag then
	function UpdateMiniLobbyFrameMailRedTag()
		local tag = getglobal("MiniLobbyFrameTopMailRedTag");
		if tag then tag:Hide(); end
	end
end

-- 录像音乐/村庄交易界面：OnLoad 引用的热更脚本函数，离线无内容可加载
if not RecordMusicFrame_OnLoad then
	function RecordMusicFrame_OnLoad()
	end
end

if not VillageTradeFrame_OnLoad then
	function VillageTradeFrame_OnLoad()
	end
end

-- 成就刷新：成就数据来自账号服务器（热更新脚本里的实现也要联网拉取），
-- 离线没有成就数据，保持空操作。
if not RefreshAchievements then
	function RefreshAchievements()
		Log("RefreshAchievements: offline, no achievement data");
	end
end

-- 存档/房间的玩法标签（"冒险""创造"等分类图标）：由热更新脚本定义，资源里没有。
-- 离线存档没有标签数据，隐藏图标、清空文字即可。
if not SetRoomTag then
	function SetRoomTag(icon, name, gameLabel)
		if icon then icon:Hide(); end
		if name then name:SetText(""); end
	end
end

-- HTTP 鉴权检查（http.lua 先于本文件加载）：原版在点击"开始游戏"、
-- "联机大厅"、打开活动页时检查登录票据 s2t，拿不到就弹
-- "登录未成功，部分功能无法使用"。离线模式没有账号服务器，票据永远为空，
-- 而接口请求本身也发不出去，这个提示只会每次点击都弹一遍。离线保持
-- 返回值（未鉴权 = false），只是不再弹提示。
if checkS2tAuth then
	function checkS2tAuth()
		Log999("checkS2tAuth: offline, no s2t ticket");
		return false;
	end
end

