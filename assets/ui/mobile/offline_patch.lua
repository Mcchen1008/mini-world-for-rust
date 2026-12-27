-- 离线运行补丁（qazwsx 移植版）
-- 原版客户端的部分全局函数由热更新服务器（www 脚本）下发，服务器停止后
-- 这些函数在自带资源里没有定义，调用会报错并中断流程。这里补上行为安全
-- 的本地实现。除本文件外不改动原版脚本的其他逻辑。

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

