-- 离线运行补丁（qazwsx 移植版）
-- 原版客户端的部分全局函数由热更新服务器（www 脚本）下发，服务器停止后
-- 这些函数在自带资源里没有定义，调用会报错并中断流程。这里补上行为安全
-- 的本地实现。除本文件外，只改动了 login.lua 的 EnterGame（跳过联网登录），
-- 并删掉了登录页加载完成后弹出的改版作者欢迎弹窗（MessageBox 19）。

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

-- 缺失控件的容错：0.53.15 的资源包是热更新前的基底，部分界面（如登录页的
-- 输入框 LoginScreenFrameInput*）只存在于热更新服务器下发的 XML 里，资源里没有。
-- 原版 GetUIFrame 对不存在的控件返回 nil，随后 `:SetText()` 之类的调用会报错并
-- 中断 OnLoad（登录页的 OnLoad 一中断，UIManager:InitXmlPathList 就不会执行，
-- 之后所有动态加载的界面都取不到路径）。这里让缺失的控件落到真实的空框架
-- EmptyFrame 上：方法都能调用，界面上什么都不显示——这也是原版 GetUIFrame 末尾
-- 分支（emptyframe）的设计意图。
if GetUIFrame and UIFrameMgr and UIFrameMgr:FindLayoutFrame("EmptyFrame") then
	local _GetUIFrame = GetUIFrame;
	GetUIFrame = function(name)
		local ok, frame = pcall(_GetUIFrame, name);
		if ok and frame ~= nil then
			return frame;
		end
		return _GetUIFrame("EmptyFrame");
	end
	_G.getglobal = GetUIFrame;
end

-- 模型类型枚举与房间管理器：原版由热更新脚本（www 的 Enum / AllRoomManager）
-- 定义，资源包里没有。这里按脚本中的比较关系给出彼此一致的取值，使
-- `type >= IMPORT_BLOCK_MODEL and type <= IMPORT_MODEL_MAX` 之类的判断可运行。
if BLOCK_MODEL == nil then
	BLOCK_MODEL = 1;
	ACTOR_MODEL = 2;
	IMPORT_BLOCK_MODEL = 10;
	IMPORT_ACTOR_MODEL = 11;
	IMPORT_MODEL_MAX = 19;
	FULLY_BLOCK_MODEL = 20;
	FULLY_ACTOR_MODEL = 21;
	FULLY_MODEL_MAX = 29;
	HUMAN_MODEL = 0;
	QUADRUPED_MODEL = 1;
	SINGLE_BONE_MODEL = 2;
end
AllRoomManager = AllRoomManager or {};

-- 热更新框架的全局模块：0.53 的新系统（家园 mnw_*、云服地图 mapservice）依赖
-- 由热更新服务器下发、资源里没有的全局表。离线用"自动表"顶替：任意字段读取
-- 得到一个同样可读、可调用的空表（调用返回 nil），脚本加载不再中断，相关
-- 功能在没有服务器时自然为空。
local function _autotable()
	return setmetatable({}, {
		__index = function(t, k)
			local v = _autotable();
			rawset(t, k, v);
			return v;
		end,
		__call = function() return nil end,
		__tostring = function() return "" end,
	});
end
mnw_my_global = mnw_my_global or _autotable();
if mnw_my_global.interface and type(mnw_my_global.interface) == "table" and type(mnw_my_global.interface.inherit) ~= "function" then
	-- `mnw.interface:inherit({...})` builds an interface object: a fresh table
	mnw_my_global.interface.inherit = function(self, bases)
		local obj = _autotable();
		obj.bases = bases;
		return obj;
	end
end
mapservice = mapservice or _autotable();
ArchiveMgr = ArchiveMgr or _autotable();

-- 载具/定制模型在背包里的专用格子起始下标（热更新常量）：0.53 的
-- vehicleassembly / custommodel 用它们判断 GE_BACKPACK_CHANGE 的 grid_index
-- 属于哪个格子。取值只需落在 1008 格背包之后，互不重叠。
if VEHICLE_START_INDEX == nil then
	VEHICLE_START_INDEX = 1100;
	CUSTOMMODEL_START_INDEX = 1102;
end
FullyCustomModelMgr = FullyCustomModelMgr or _autotable();
ImportCustomModelMgr = ImportCustomModelMgr or _autotable();
ResourceCenter = ResourceCenter or _autotable();

-- 热更新脚本里的通用工具：按二进制读取资源文件，返回内容（失败返回 nil）。
-- 离线没有这些数据文件时调用方会走"无数据"分支。
-- 下面的脚本函数由界面 XML 的 <Script> 引用（minilobby.xml / backpack.xml 在
-- game_enterLobby.toc 和 game_main.toc 里各出现一次，脚本会被执行两遍）。这里在它们
-- 被定义后替换成离线安全的版本；替换通过 _G 的 __newindex 触发（只对首次赋值生效），
-- 所以每次有新的全局产生时都重新核对一遍，第二遍定义覆盖回来后也能再次替换：
--  * GetAndroidPrivacyShow：Android 隐私协议弹窗走 Java 桥
--    （com/minitech/miniworld/AbsSplashActivity），非 Android 运行时没有这个桥：不弹窗。
--  * IsShowNewItemTag："新道具"标签，资源包的道具表还没有 Version 列时
--    tonumber 得到 nil，直接不显示。
local _no_privacy_dialog = function()
	return;
end
local _new_item_tag = { original = nil };
local _new_item_tag_wrapper = function(version)
	local original = _new_item_tag.original;
	if type(version) ~= "number" or original == nil then
		return false;
	end
	return original(version);
end
local function _reapply_patches(g)
	local privacy = rawget(g, "GetAndroidPrivacyShow");
	if type(privacy) == "function" and privacy ~= _no_privacy_dialog then
		rawset(g, "GetAndroidPrivacyShow", _no_privacy_dialog);
	end
	local tag = rawget(g, "IsShowNewItemTag");
	if type(tag) == "function" and tag ~= _new_item_tag_wrapper then
		_new_item_tag.original = tag;
		rawset(g, "IsShowNewItemTag", _new_item_tag_wrapper);
	end
end
local _G_newindex = {
	__newindex = function(t, k, v)
		rawset(t, k, v);
		_reapply_patches(t);
	end,
};
if getmetatable(_G) == nil then
	setmetatable(_G, _G_newindex);
end
_reapply_patches(_G);
CustomMotionMgr = CustomMotionMgr or _autotable();
if gFunc_readBinaryFile == nil then
	function gFunc_readBinaryFile(path, length)
		local f = io.open(path, "rb");
		if not f then
			return nil;
		end
		local data = f:read("*a");
		f:close();
		return data;
	end
end
