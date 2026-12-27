local SelectStoreType = 7;	--商城类型；1角色 2坐骑 3宠物 4道具 5迷你币 6仓库 7皮肤 8宠物
local t_StorePlayerIndices = { 1, 2, 8, 7, 6, 4, 9, 10, 5, 3 };	

local CurSelectStoreRoleIndex 	= 1;	--当前选中的角色
local CurSelectStoreSkinIndex 	= 1;	--当前选中的皮肤
local CurSelectRideIndex     	= 1;	--当前选中的坐骑
payMiniCoinNum = 0;			--购买的迷你币数量
payProductId = "0"
payTradeId = "0";
curPayMode = 0;				--当前充值的方式 1电信短信充值
local CurrRewardID = -1;	--当前奖励ID；
local PreFrameIsHomechest = false;
Show2HomeChestFrame = false; 	
local WaitShowPayMessageBox = 0;	
t_LLIsUseNewStoreRoleFrame = true;	--LLDO:是否是新商城.
IsResetTempSeta = true;
local IsDownAvatarFile = 1; --是否校验下载avatar文件 0不下载 1下载
local IsResetModel = true; --是否重置avatar模型
CustomizationSeatInfo = {};

local filterParameter = {sex = -1,isHas= -1}  --筛选条件结构体 -1为没有条件 

--avatar all part info tabel
--[[{{{ partInfo 结构
 {
    cfg = {
        Uin = 1000,
        ExchangeRate = 0,
        AstringID = 0,
        ModelID = 6,
        Day = 0,
        UseItemID = 0,
        BeginTime = 0,
        CostType = 4,
        Num = 50,
        EndTime = 0,
        Desc = '',
        BuyTips = '',
        Part = 1,
        ItemID = 0,
        Sex = 1,
        photo = 'icon6',
        Tag = 1,
        Name = '邻家男孩头饰',
        CloseEnv = -1
    },
    skin = {
        ModelID = 6,
        ExpireTime = -1,
        Part = 1,
        AuthorUin = 1000,
        seq = '5600168.1000.1.6',
        Uin = 5600168
    }
}
--}}}]]
g_ShowAvatar_Table = {
	allPartNum = 0;
	allPartFileNum = 0;
	allPart = {
		{partId = 1, CNName = 9235, partInfoList = {},},	--头
		{partId = 2, CNName = 9236, partInfoList = {},},	--表情
		{partId = 3, CNName = 9237, partInfoList = {},},	--面饰
		{partId = 4, CNName = 9238, partInfoList = {},},	--上衣
		{partId = 5, CNName = 9238, partInfoList = {},},	--手套
		{partId = 6, CNName = 9239, partInfoList = {},},	--裤子
		{partId = 7, CNName = 9240, partInfoList = {},},	--鞋子
		{partId = 8, CNName = 9241, partInfoList = {},},	--背饰
		{partId = 9, CNName = 9242, partInfoList = {},},	--特效
		{partId = 10, CNName = 9243, partInfoList = {},},	--贴花
	},
};

--avatar all seta info tabel
--[[{{ 
seatDef = {
	    status = 'used',
	    scale = 1,
	    name = 'default',
	    skin = {
	        [1] = {
	            cfg = {
	                Uin = 1000,
	                ExchangeRate = 0,
	                AstringID = 0,
	                ModelID = 11,
	                Day = 0,
	                UseItemID = 0,
	                BeginTime = 0,
	                CostType = 4,
	                Num = 50,
	                EndTime = 0,
	                Desc = '',
	                BuyTips = '',
	                Part = 1,
	                ItemID = 0,
	                Sex = 2,
	                photo = 'icon11',
	                Tag = 0,
	                Name = '邻家女孩头饰',
	                CloseEnv = -1
	            },
	            skin = nil,
	        },
	        [4] = {
	            cfg = {
	                Uin = 1000,
	                ExchangeRate = 0,
	                AstringID = 0,
	                ModelID = 8,
	                Day = 0,
	                UseItemID = 0,
	                BeginTime = 0,
	                CostType = 4,
	                Num = 50,
	                EndTime = 0,
	                Desc = '',
	                BuyTips = '',
	                Part = 4,
	                ItemID = 0,
					Sex = 1,
	                photo = 'icon8',
	                Tag = 0,
	                Name = '邻家男孩上衣',
	                CloseEnv = -1
	            },
	            skin = {
	                ModelID = 8,
	                ExpireTime = -1,
	                Part = 4,
	                AuthorUin = 1000,
	                seq = '5600168.1000.4.8',
	                Uin = 5600168
	                Data = {} --自定义数据
	            }

	        }
	    }
	}
--}}]]
g_ShowAvatarSeat_Table = {
	allSeatNum = 20,
	ownSeatNum = 1,	--当前用户拥有坑位数量
	usedSeatNum = 0,	--已使用坑位数
	cusSeatIndex = 1,	--定制坑位索引
	playUseSeatIndex = 0,	--游戏使用坑位
	IsFirstShow = true,
	IsLoading = false,
	nullSeatID = {},
	seatList = {},
	seatInfo = {
		{seatID = 1, uiId = 0, seatDef = {}},
		{seatID = 2, uiId = 0, seatDef = {}},
		{seatID = 3, uiId = 0, seatDef = {}},
		{seatID = 4, uiId = 0, seatDef = {}},
		{seatID = 5, uiId = 0, seatDef = {}},
		{seatID = 6, uiId = 0, seatDef = {}},
		{seatID = 7, uiId = 0, seatDef = {}},
		{seatID = 8, uiId = 0, seatDef = {}},
		{seatID = 9, uiId = 0, seatDef = {}},
		{seatID = 10, uiId = 0, seatDef = {}},
		{seatID = 11, uiId = 0, seatDef = {}},
		{seatID = 12, uiId = 0, seatDef = {}},
		{seatID = 13, uiId = 0, seatDef = {}},
		{seatID = 14, uiId = 0, seatDef = {}},
		{seatID = 15, uiId = 0, seatDef = {}},
		{seatID = 16, uiId = 0, seatDef = {}},
		{seatID = 17, uiId = 0, seatDef = {}},
		{seatID = 18, uiId = 0, seatDef = {}},
		{seatID = 19, uiId = 0, seatDef = {}},
		{seatID = 20, uiId = 0, seatDef = {}},
	}
}

--临时坑位 
t_AvatarStoreTempSeta = {
	partList={
		--有些部件可能占用多个位置
		{partID = 1, modelID = 0},
		{partID = 2, modelID = 0,},
		{partID = 3, modelID = 0,},
		{partID = 4, modelID = 0,},
		{partID = 5, modelID = 0,},
		{partID = 6, modelID = 0,},
		{partID = 7, modelID = 0,},
		{partID = 8, modelID = 0,},
		{partID = 9, modelID = 0,},
		{partID = 10, modelID = 0,},
	},
	
	partUiInfo = {
		{
			uiName = "AvatarSaveFrame",
			pageName = "AvatarSaveFramePage",
			pageConfig = {
				Grop = {
					--未拥有
					{tag = 1, nameID = 9205, partInfoList = {}, },
					--已拥有
					{tag = 2, nameID = 9206, partInfoList = {}, },
				},
			},
		},
	},
}

t_AvatarStoreWishListSeat = {
	allSeatNum = 30;
	usedSeatNum = 0;
	partList={
	 -- [1] = {
	 -- 		"modelID" = 1,
	 -- 		"itemUIID" = 1,
		-- }
	},	
}

g_NewStoreFrame_SkinVar = {
	IsFirstShow = true,
	CurTabIndex = 1,

	TabBtn = {
		--1. 页面1 : 装扮库
		{
			uiName = "NewStoreFrameSkinTabBtn1", 
			pageName = "NewStoreFrameSkinPage1",
			IsFirstShow = true,
			pageConfig = {
				Grop = {
					--0. 热卖:第一组是无标签的.
					{tag = 0, nameID = 9003, skinIDList = {31,22,30,29,28,27,26,25,12,24,23, 10}, skinDefList = {}, },

					--1. 经典: 这里不用配置id, 显示除了热卖外的所有皮肤.
					{tag = 1, nameID = 9004, skinIDList = {}, skinDefList = {}, },
				},
			},
		},

		--2. 页面2 : 已拥有
		{
			uiName = "NewStoreFrameSkinTabBtn2",
			pageName = "NewStoreFrameSkinPage2",
			IsFirstShow = true,
			pageConfig = {
				Grop = {
					--1. Avatar
					{tag = 1, nameID = 9246, skinIDList = {}, skinDefList = {}, bShowNumTxt = true, bUnlockBtn = true},

					--2. 默认
					{tag = 2, nameID = 9001, skinIDList = {}, skinDefList = {}, },

					--3. AR
					{tag = 3, nameID = 20232, skinIDList = {}, skinDefList = {}, },
				},
			},
		},

		--3. 页面3 : 试衣间
        {
            uiName = "NewStoreFrameSkinTabBtn3",
            pageName = "NewStoreFrameSkinPage3",
            IsFirstShow = true,
			PartTabIndex = 1,
            pageConfig = {
                Grop = {
                    --1. 热卖
                    {tag = 1, nameID = 9003, skinIDList = {6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22}, skinDefList = {}, },

					--2. 经典
                    {tag = 2, nameID = 9004, skinIDList = {}, skinDefList = {}, },
                },
            },
        },
	},
}

--筛选类型按钮Tab
g_AvatarPartTypeFiltrateTab = {
	btnW = 80,
	btnH = 70,
	offsetTop = 15,
	offsetY = 15,
	TypeBtnIndex = 1,
	IsFirstShow = true;
	
	BtnTab = {
		UiName = "",
		TabConfig = {
			{tag = 1, note = "男", nameID = "男", bHide = false, },
			{tag = 2, note = "女", nameID = "女", bHide = false, },
			{tag = 3, note = "未拥有", nameID = "未拥有", bHide = false, },
			{tag = 4, note = "已拥有", nameID = "已拥有", bHide = false, },
			{tag = 5, note = "价格升序", nameID = "价格", bHide = false, },
			{tag = 6, note = "价格降序", nameID = "价格", bHide = false, },
			{tag = 7, note = "最新", nameID = "最新", bHide = false, },
			{tag = 8, note = "综合", nameID = "综合", bHide = false, },
		},
	},
}

--定制界面 左侧 导航 按钮 tab
g_AvatarCustomizationFrameVar = {
	btnW = 80,
	btnH = 63,
	offsetY = 15,
	offsetTop = 15,
	LeftBtnIndex = 1,
	IsFirstShow = true,

	leftBtns = {
		{index = 1, bHide = false, nameID = 9202, normalIcon = "sdjm_icon_ss_h", checkIcon = "sdjm_icon_ss", page="AvatarCustomizationFrameColour",},		--上色
		{index = 2, bHide = false, nameID = 9201, normalIcon = "sdjm_icon_fs_h", checkIcon = "sdjm_icon_fs", page="AvatarCustomizationFrameClothingDeploy",},		--服饰
		{index = 3, bHide = true, nameID = 9188, normalIcon = "sdjm_icon_dx_h", checkIcon = "sdjm_icon_dx", page="AvatarCustomizationFrameModelScale",},		--大小
		{index = 4, bHide = true, nameID = 9231, normalIcon = "sdjm_icon_dz_h", checkIcon = "sdjm_icon_dz", page="AvatarCustomizationFrameActionDeploy",},		--动作
		{index = 5, bHide = true, nameID = 9232, normalIcon = "sdjm_icon_mz_h", checkIcon = "sdjm_icon_mz", page="AvatarCustomizationFrameCreatName",},		--名字
	},
};

--购买 中转用
t_AvatarStoreTempBuy = {
	Uin = {},
	ModelID = {},
	PartID = {},
	Name = {},
	Code = {},
};

--定制界面 服装 类型 按钮 tab
g_AvatarPartTypeGropVar = {
	btnW = 80,
	btnH = 63,
	offsetY = 8,
	offsetTop = 10,
	CustomizationRightBtnIndex = 2,
	StoreRightBtnIndex = 1,
	NowPageIndex = 1,	--当前页面

	PageVolume = 9,
	IsFirstShow = true,
	ShowView = 1;	--1,商城 2，定制
	
	rightBtns = {
		{index = 1, bHide = false, nameID = 9277,},--综合-新
		{index = 2, bHide = false, nameID = 9235,},	--头
		{index = 3, bHide = false, nameID = 9236,},	--表情
		{index = 4, bHide = false, nameID = 9237,},	--面饰
		{index = 5, bHide = false, nameID = 9238,},	--上衣
		{index = 6, bHide = false, nameID = 9278,},	--手
		{index = 7, bHide = false, nameID = 9239,},	--裤子	
		{index = 8, bHide = false, nameID = 9240,},	--鞋子
		{index = 9, bHide = false, nameID = 9241,},	--背饰
		{index = 10, bHide = false, nameID = 9279,},	--脚印
		{index = 11, bHide = true, nameID = 9243,}, --贴花
		{index = 12, bHide = true, nameID = 9210,},
	},
};

--定制界面 染色 类型 按钮
g_AvatarDyeTypeGropVar = {
	btnW = 137,
	btnH = 57,
	offsetY = 14,
	offsetTop = 14,
	HSB = {0.5,0.5,0.5},

	FunctionBtns = {
		IsFirstShow = true,
		FunctionBtnIndex = 1,
		PageUIName = "AvatarCustomizationFrameColourPage1",
		Grop ={
			{index = 1, bHide = false, nameID = 9265,},	--染色
			{index = 2, bHide = true, nameID = 9236,},	--画笔
			{index = 3, bHide = true, nameID = 9237,},	--贴花
		},
	},

	PartTypBtns = {
		IsFirstShow = true,
		PartTypeBtnIndex = 2,
		PageUIName = "AvatarCustomizationFrameColourPage2",
		Grop = {
			{index = 1, partID = 0, bHide = true, nameID = 9264,},	--身体
			{index = 2, partID = 1, bHide = false, nameID = 9235,},	--头
			{index = 3, partID = 2, bHide = true, nameID = 9236,},	--表情
			{index = 4, partID = 3, bHide = false, nameID = 9237,},	--面饰
			{index = 5, partID = 4, bHide = false, nameID = 9238,},	--上衣
			{index = 6, partID = 5, bHide = false, nameID = 9278,},	--手套
			{index = 7, partID = 6, bHide = false, nameID = 9239,},	--裤子	
			{index = 8, partID = 7, bHide = false, nameID = 9240,},	--鞋子
			{index = 9, partID = 8, bHide = false, nameID = 9241,},	--背饰
			{index = 10, partID = 9, bHide = true, nameID = 9242,},	--特效
			{index = 11, partID = 10, bHide = true, nameID = 9243,}, --贴花
		},
	},

	ColourBlockBtns = {
		ColourBlockBtnIndex = 0,
		IsChangeColor = false;
		PageUIName = "AvatarCustomizationFrameColourPage3",
		Grop = {
			{index = 1, rgba = {}, bHide = false, nameID = 9269,},	--色块1
			{index = 2, rgba = {}, bHide = false, nameID = 9269,},	--2
			{index = 3, rgba = {}, bHide = false, nameID = 9269,},	--3
		},
	},

	HistoryColour = {
		IsVariable = false;
		SliderIndex = 0,	--1,色相 2，饱和度 3，明度
		ColourBolckIndex = 0;
		ColourName = "AvatarModulationFrameModulationPanelHistoryColour",
		Colour = {
			{255, 255, 255},
			{255, 255, 255},
			{255, 255, 255},
			{255, 255, 255},
		}
	}
};

--动作 table
g_AvatarActionTypeGropVar = {
	btnW = 80,
	btnH = 63,
	offsetY = 15,
	offsetTop = 15,
	TypeBtnIndex = 1,
	ActionBtnIndex = 1,
	IsTypeFirstShow = true,
	IsActionFirstShow = true,
	--typeid 1，动作类型	
	TabBtns = {
		Type = {
			{index = 1, bHide = false, nameID = 9198, page = 1,},
			{index = 2, bHide = false, nameID = 9197, page = 1,},
			{index = 3, bHide = false, nameID = 9199, page = 1,},
			{index = 4, bHide = false, nameID = 9200, page = 1,},
		},
		
		Action = {
			{index = 1, bHide = false, nameID = 9193, page = 2, },
			{index = 2, bHide = false, nameID = 9194, page = 2, },		
			{index = 3, bHide = false, nameID = 9195, page = 2, },
			{index = 4, bHide = false, nameID = 9196, page = 2, },
		},
		
		PlayID = {
			{100101, 100109, 100100, 100108},
			{200101, 200109, 200100, 200108},
			{300101, 300109, 300100, 300108},
			{400101, 400109, 400100, 400108},
		},
	},
};

----------------------------加载模型队列----------------------------------
local loadAvatarModelPartList = 
	{
		downloadQueue={},
		retList={ list = {} }, -- retList.list["1000_50"] =ret[i]
		needDownload = true,
		savePage=0;
	};

function GetSavePage()
	return loadAvatarModelPartList.savePage;
end

function SetSavePage(page)
	if page ==0 or page == nil then return end
	loadAvatarModelPartList.savePage = page ;
end

--还原队列重新下载
function ResetLoad_AvatarModelPartList()
	loadAvatarModelPartList.downloadQueue={};
	loadAvatarModelPartList.retList.list={};
	needDownload=true;
	DownloadAvatarModelFromServer();
end

function PopRetList(index)
	if index ==nil or loadAvatarModelPartList.retList.list[index]==nil then
		return nil ;
	end

	if ns_data.mods_1000 == nil then 
		ns_data.mods_1000={}; 
	end

	if ns_data.mods_1000.list == nil then 
		ns_data.mods_1000.list={}; 
	end
	local num = #ns_data.mods_1000.list;
	ns_data.mods_1000.list[num+1]=loadAvatarModelPartList.retList.list[index];
	loadAvatarModelPartList.retList.list[index]=nil;
	return ns_data.mods_1000.list[num+1];
end

function SetRetList( id,ret )
	if id == nil or ret ==nil then return end
	if loadAvatarModelPartList.retList.list[id]==ret then return end

	loadAvatarModelPartList.retList.list[id]=ret;
end

--获取是否需要下载标识符
function GetNeedDownloadMark()
	return loadAvatarModelPartList.needDownload;
end

--设置是否需要下载标识符
function SetNeedDownloadMark( mark)
	if mark==nil then return end
	if mark ~=false and mark ~= true then return end

	loadAvatarModelPartList.needDownload =mark;
end

-- 赋值一个新的队列
function SetAvatarModelPartList( list )
	if list == nil or loadAvatarModelPartList.needDownload==false then return end

	local downloadList = loadAvatarModelPartList.downloadQueue;
	if downloadList ~= nil then loadAvatarModelPartList.downloadQueue={}; end

	loadAvatarModelPartList.downloadQueue = list;
end

--对队列已有的id进行优先排序，放在队列的末尾
function SetSingleModelIDAtListEnd( modelID )
	if modelID==nil   then return end

	local downloadListNum = #loadAvatarModelPartList.downloadQueue;
	
	--判断是否有相同的id
	for i=1,downloadListNum -1 do
		if loadAvatarModelPartList.downloadQueue[i]==modelID then 
			for j = i ,downloadListNum - 1 do 
				loadAvatarModelPartList.downloadQueue[j] = loadAvatarModelPartList.downloadQueue[j+1];
			end
			loadAvatarModelPartList.downloadQueue[downloadListNum] = modelID;
		end
	end
end

--插入单个modelID逻辑
function SetSingleModelIDInList( modelID )
	if modelID==nil  or loadAvatarModelPartList.needDownload==false then return end

	local downloadListNum = #loadAvatarModelPartList.downloadQueue;

	if downloadListNum  == 0 then
		loadAvatarModelPartList.downloadQueue[1] =modelID;
	else
		--判断是否有相同的id
		local isHasIndex = 0;
		for i=1,downloadListNum do
			if loadAvatarModelPartList.downloadQueue[i]==modelID then 
				isHasIndex =i;
			end
		end

		if isHasIndex~=0 then  --有相同id则进行插入逻辑
			for i = isHasIndex ,downloadListNum - 1 do 
				loadAvatarModelPartList[i] = loadAvatarModelPartList[i+1];
			end
			loadAvatarModelPartList.downloadQueue[downloadListNum] = modelID;

		else -- 内有则直接插入到末尾 
			loadAvatarModelPartList.downloadQueue[downloadListNum +1] =modelID;
		end
	end	

end

--从列表中取出单个将要下载的modelID
function PopSingleModelIDFromList()
	if loadAvatarModelPartList.needDownload==false then return nil ; end

	local downloadListNum = #loadAvatarModelPartList.downloadQueue;
	if downloadListNum ==0 then return nil; end

	local id = loadAvatarModelPartList.downloadQueue[downloadListNum];
	loadAvatarModelPartList.downloadQueue[downloadListNum]=nil;
	PopRetList(""..id);
	return id ;
end

function DownloadAvatarModelFromServer()
	-- if #loadAvatarModelPartList.downloadQueue<=0 or GetNeedDownloadMark()==false then 
	-- 	--下载完成 return 并设置标志位未为false
	-- 	SetNeedDownloadMark( false);
	-- 	return ;
	-- end
	-- local id = PopSingleModelIDFromList();
	
	local OldList = loadAvatarModelPartList.downloadQueue;
	local listNum = #OldList;
	local NewList = "";
	for i=1, #OldList do
		if i == 1 then
			NewList = "" .. OldList[listNum]
		else
			NewList = NewList .. "," .. OldList[listNum + 1 - i]
		end
	end
	
	--开始下载，并获取下载完成的条件，设置回调方法，调用这个下载方法
	WWW_down_productions_by_list( NewList ); 
end

-- 下载完成模型回调方法
function cb_DownloadFinish()
	DownloadAvatarModelFromServer();
end

-- 优先下载当前页面的部件模型
function PriorityDownloadDisplayPageModel()

	if GetNeedDownloadMark()==false then return end
	
    local pageIndex = GetAvatarPartUIPageIndex();

    if GetSavePage() == pageIndex or pageIndex==0 then return end

    if #loadAvatarModelPartList.downloadQueue>0 then 
		SetNeedDownloadMark(false);
	end

    SetSavePage(pageIndex);
	local UIList = GetAvatarPartUIList();

	local startIndex = (pageIndex-1)*9 +1;
	local stopIndex = pageIndex*9;

	if #UIList<stopIndex then
		stopIndex = #UIList ;
	end

	local index = 0;

	for i = startIndex, stopIndex do 
		local getIndex =stopIndex - index;
		local composeDownloadID= "1000_"..UIList[getIndex].ModelID;
		SetSingleModelIDAtListEnd(composeDownloadID);
		index = index + 1;
	end

	SetNeedDownloadMark(true);
	DownloadAvatarModelFromServer();
end
------------------------------------- end ---------------------------------------------


--全局变量, 标识从哪里进入商店, 退出商店的时候, 打开来时的界面.
local g_EnterStoreFromWhere = 0;

function SetCurrentHomeChestRewardID(id)
	CurrRewardID = id;
end

function RandomGetUnlockRoleItem()
	local t_UnlockRoleItem = {};
	local t_CanUpgradeRoleItem = {};
	for i=1, #(t_StorePlayerIndices) do
		local model = t_StorePlayerIndices[i];		
		local roleDef = DefMgr:getRoleDef(model, 0);
		if roleDef ~= nil then
			if roleDef.ULConsumeType == 1 or roleDef.ULConsumeType == 3 then
				table.insert(t_UnlockRoleItem, roleDef.ULConsumeID);
			end

			local geniusLv = AccountManager:getAccountData():getGenuisLv(model);
			local nextLvDef = DefMgr:getRoleDef(model, geniusLv+1);
			if nextLvDef ~= nil then			
				if roleDef.ULConsumeType == 1 or roleDef.ULConsumeType == 3 then
					table.insert(t_CanUpgradeRoleItem, roleDef.ULConsumeID);
				end
			end
		end
	end

	local index = 0;
	if #(t_CanUpgradeRoleItem) > 0 then
		index = math.random(1, #(t_CanUpgradeRoleItem));
	end
	if index > 0 then
		return t_CanUpgradeRoleItem[index];
	else
		return -1;
	end
end

--能否放进仓库
function CanLoadStash(itemId, itemDef, dropid)
	if itemDef.ID == 10001 then 
		return false;
	end

	if dropid == 0 or dropid == 1 then
		return true;
	end
	if itemDef.Chip == dropid - 2 then
		return true;
	end
	return false;

	--[[
		
	if itemDef.Chip and isShowChip == 0 then
		return false;
	end
	
	return true;
	--]]

end

function StoreFrame_OnLoad()
	this:RegisterEvent("GIE_MINICOIN_CHANGE");
	this:RegisterEvent("GIE_PAY_RESULT");
	this:RegisterEvent("GIE_MINIBEAN_CHANGE");
	CurrRewardID = -1;
	this:setUpdateTime(1.0);
end

function StoreFrameRotateView_OnMouseDown()
	InitModelViewAngle = getglobal("StoreFrameRoleView"):getRotateAngle();
end

function StoreFrameRotateView_OnMouseMove()
	local posX = getglobal("StoreFrameRoleView"):getActorPosX();
	local posY = getglobal("StoreFrameRoleView"):getActorPosY();

	if arg1 > posX-170 and arg1 < posX+170 and arg2 > posY-410 and arg2 < posY+30 then
		local angle = (arg1 - arg3)*1;

		if angle > 360 then
			angle = angle - 360;
		end
		if angle < -360 then
			angle = angle + 360;
		end

		angle = angle + InitModelViewAngle;	
		getglobal("StoreFrameRoleView"):setRotateAngle(angle);
	end
end

local ServerChargeWait = false;
local ServerChargeWaitTime = 0;
function StoreFrame_OnUpdate()
	if ServerChargeWait then
		ServerChargeWaitTime = ServerChargeWaitTime + arg1;
		local time = 5;
		if curPayMode == 1 then time = 10 end
		if ServerChargeWaitTime >= time then
			ServerChargeWait = false;
			ServerChargeWaitTime = 0;
			RequestOneServerCharge();
		end
	end

	UpdateStoreFrameInfoTime();
end

function UpdateStoreFrameInfoTime()
	local time = AccountManager:getSvrTime();
	local timeText = "N/A";
	if time > 0 then
		timeText ="" .. "["..os.date("%m", time).."/"..os.date("%d", time).."]" .. os.date("%H", time)..":"..os.date("%M", time).."#n";
	end

	getglobal("NewStoreFrameInfoTime"):SetText(timeText);
end

function UpdateMiniCoinChange()
	if getglobal("NewStoreFrame"):IsShown() or getglobal("MiniLobbyFrame"):IsShown() then		
		local num = AccountManager:getAccountData():getMiniCoin();
		local oldNum = 0;
		local uva = nil;
		local font = nil;

		if getglobal("NewStoreFrame"):IsShown() then
			oldNum = tonumber( getglobal("StoreFrameMyMiniCoinFont"):GetText() );
			uva = getglobal("StoreFrameMyMiniCoinUvA");
			font = getglobal("StoreFrameMyMiniCoinFont");
		elseif getglobal("MiniLobbyFrame"):IsShown() then
			oldNum = tonumber( getglobal("MiniLobbyFrameTopMiniCoinNum"):GetText() );
			uva = getglobal("MiniLobbyFrameTopMiniCoinUvA");
			font = getglobal("MiniLobbyFrameTopMiniCoinNum");
		end

		if font then font:SetText(num); end
		if oldNum > 0 and num > oldNum and uva then
			uva:SetUVAnimation(60, false);
		end
	end
end

function UpdateMiniBeanChange()
	if getglobal("NewStoreFrame"):IsShown() or getglobal("MiniLobbyFrame"):IsShown() then
		local num = AccountManager:getAccountData():getMiniBean();
		local oldNum = 0;
		local uva = nil;
		local font = nil;
		
		if getglobal("NewStoreFrame"):IsShown() then
			oldNum = tonumber( getglobal("StoreFrameMyMiniBeanFont"):GetText() );
			uva = getglobal("StoreFrameMyMiniBeanUvA");
			font = getglobal("StoreFrameMyMiniBeanFont");
		elseif getglobal("MiniLobbyFrame"):IsShown() then
			oldNum = tonumber( getglobal("MiniLobbyFrameTopMiniBeanNum"):GetText() );
			uva = getglobal("MiniLobbyFrameTopMiniBeanUvA");
			font = getglobal("MiniLobbyFrameTopMiniBeanNum");
		end

		if font then font:SetText(num); end
		if oldNum > 0 and num > oldNum and uva then
			uva:SetUVAnimation(60, false);
		end
	end
end

function StoreFrame_OnEvent()
	if arg1 == "GIE_MINICOIN_CHANGE" then
		UpdateMiniCoinChange();
	elseif arg1 == "GIE_MINIBEAN_CHANGE" then
		UpdateMiniBeanChange();
	elseif arg1 == "GIE_PAY_RESULT" then
		local MessageBoxFrame = getglobal("MessageBoxFrame");
		WaitShowPayMessageBox = 0;
		if MessageBoxFrame:IsShown() and (MessageBoxFrame:GetClientString()=="充值客户端收不到回调" or MessageBoxFrame:GetClientString()=="应用宝支付收不到回调") then
			MessageBoxFrame:Hide();
		end

		local ge = GameEventQue:getCurEvent();
		local result = ge.body.paydata.result;

		payProductId = ge.body.paydata.productId;
		payTradeId = ge.body.paydata.tradeId;
		if result == 0 or result == 2 or result == 3 or result == 4 then
			payMiniCoinNum = 0;
			payProductId = "0";
			payTradeId = "0";
			curPayMode = 0;
			if result == 2 then
				ShowGameTips(GetS(727), 3);
			elseif result == 3 then 					--Google play不支持支付
				ShowGameTips(GetS(6569), 3);
			elseif result == 4 then 					--Google play sdk初始化失败
				ShowGameTips(GetS(6568), 3);
			end
			AccountManager:getAccountData():notifyServerClearCharge();
		elseif result == 1 then
			local apiId = ClientMgr:getApiId();
			if payMiniCoinNum > 0 or IsIosPlatform() then  --apiId 45: 苹果充值可能在游戏刚启动时调用这里，此时payMiniCoinNum未初始化，应忽略payMiniCoinNum的值
				NotifyServerCharge();
			end
		end
	end
end

function NotifyServerCharge()
	local apiId = ClientMgr:getApiId();
	local result = AccountManager:getAccountData():notifyServerCharge(payMiniCoinNum, payProductId, payTradeId, apiId);
	
	if result == 0 then		--充值成功
		ShowGameTips(GetS(604));
		LoadMiniCoinList();
		UpdateStoreMiniCoin();
		payMiniCoinNum = 0;
		payProductId = "0";
		payTradeId = "0";
		curPayMode = 0;
		ns_ma.func.MarketActivityFrame_get_reward_list();

	elseif result == 11 then	--服务器收不到回调
		ShowGameTips(GetS(722), 3);
		ServerChargeWait = true;
		ServerChargeWaitTime = 0;
		getglobal("LoadLoopFrame"):Show();
	elseif result == 12 then	--服务器验证失败
		MessageBox(4, GetS(721));
		getglobal("MessageBoxFrame"):SetClientString("充值服务器验证失败");
		payMiniCoinNum = 0;
		payProductId = "0";
		payTradeId = "0";
		curPayMode = 0;
	elseif result == 13 then		--MD5验证失败
		MessageBox(4, GetS(725));
		getglobal("MessageBoxFrame"):SetClientString("充值MD5验证失败");
	elseif result == ErrorCode.PRECHECK_ORDER_CANCEL then 	--SDK服务器回调通知充值失败
		payMiniCoinNum = 0;
		payProductId = "0";
		payTradeId = "0";
		curPayMode = 0;
		ShowGameTips(GetS(266), 3);
		AccountManager:getAccountData():notifyServerClearCharge();
	else
		if ClientMgr:isMobile() then
			local text = GetS(3138);
			MessageBox(12, text);
			getglobal("MessageBoxFrame"):SetClientString( "充值成功网络原因失败" );
		else
			ShowGameTips("暂不可充值", 3)
		end
	end;
end

function RequestOneServerCharge()
	if getglobal("LoadLoopFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Hide();
	end
	if not AccountManager:getAccountData():isPaying() then
		return;
	end

	local result = AccountManager:getAccountData():notifyServerCharge(payMiniCoinNum, payProductId, payTradeId, ClientMgr:getApiId());
	ClientMgr:clientLog("ChongZhi result:"..result);
	if result == 0 then			--充值成功
		ShowGameTips(GetS(604));
		LoadMiniCoinList();
		UpdateStoreMiniCoin();
		payMiniCoinNum = 0;
		payProductId = "0";
		payTradeId = "0";
		curPayMode = 0;
	elseif result == 11 then		--服务器收不到回调
		MessageBox(12, GetS(724));
		getglobal("MessageBoxFrame"):SetClientString("充值服务器收不到回调");
	elseif result == 12 then		--服务器验证失败
		MessageBox(4, GetS(721));
		getglobal("MessageBoxFrame"):SetClientString("充值服务器验证失败");
		payMiniCoinNum = 0;
		payProductId = "0";

		payTradeId = "0";
	elseif result == 13 then		--MD5验证失败
		MessageBox(4, GetS(725));
		getglobal("MessageBoxFrame"):SetClientString("充值MD5验证失败");
	elseif result == ErrorCode.PRECHECK_ORDER_CANCEL then 	--SDK服务器回调通知充值失败
		payMiniCoinNum = 0;
		payProductId = "0";
		payTradeId = "0";
		curPayMode = 0;
		ShowGameTips(GetS(266), 3);
		AccountManager:getAccountData():notifyServerClearCharge();
	else					
		local text = GetS(3138);
		if ClientMgr:getApiId()==21 then
			text = GetS(724);
		end
		MessageBox(12, text);
		getglobal("MessageBoxFrame"):SetClientString("充值成功网络原因失败");
	end;
end
		
function StoreFrame_OnShow()
	if ClientCurGame:isInGame() then
		HideAllFrame("NewStoreFrame", false);
	end

	getglobal("StoreFrameMyMiniCoinFont"):SetText(AccountManager:getAccountData():getMiniCoin());
	getglobal("StoreFrameMyMiniBeanFont"):SetText(AccountManager:getAccountData():getMiniBean());	
	OpenStoreFrame();
	--信息面板
	getglobal("StoreFrameInfoUin"):SetText(GetMyUin());
	UpdateStoreFrameInfoTime();	
	local verText = "["..ClientMgr:getApiId().."]".."  #cf4b222"..ClientMgr:clientVersionToStr(ClientMgr:clientVersion()).."#n";
	local usingOldServer = _G.check_use_new_server()~=true;
	if usingOldServer then
		getglobal("StoreFrameInfoVer"):SetText(verText, 244, 178, 34);
	else
		getglobal("StoreFrameInfoVer"):SetText(verText, 255, 255, 255);
	end
	getglobal("NewStoreFrameTopHelpBtn"):Hide();
	UpdateStoreForIosReview();
end

--LLTODO:7k7k跳转链接
function StoreFrameMiniCoin7k7kChargeBtn_OnClick()
	--贵族会员充值页面
	SdkManager:BrowserShowWebpage("http://pay.web.7k7k.com/gzhy");
end

function UpdateStoreForIosReview()
	if IsInIosSpecialReview() then
		--getglobal("StoreFrameMiniCoinAccountBtn"):Hide();
		--getglobal("StoreFrameMiniCoinDescTips1"):Hide();
	end
end

--打开商城
function OpenStoreFrame()
	if SelectStoreType == 0 then	--默认打开角色商城
		SelectStoreType = 1;
	end
	if SelectStoreType == 1 then
		StoreFrameRoleBtn_OnClick();
	elseif SelectStoreType == 2 then
		StoreFrameRideBtn_OnClick();
	elseif SelectStoreType == 3 then
	elseif SelectStoreType == 4 then
		StoreFramePropBtn_OnClick();
	elseif SelectStoreType == 5 then
		StoreFrameMiniCoinBtn_OnClick();
	elseif SelectStoreType == 6 then
		StoreFrameStashBtn_OnClick();
	elseif SelectStoreType == 7 then
		StoreFrameSkinBtn_OnClick();
	end	

	if  ClientCurGame:isInGame() then
		if not getglobal("NewStoreFrame"):IsReshow() then
			ClientCurGame:setOperateUI(true);
		end
	end
end

function StoreFrame_OnHide()
	if ClientCurGame:getName() == "MainMenuStage" then
		getglobal("GongNengFrame"):Hide();
	else
		if CurWorld:isGameMakerMode() and AccountManager:getMultiPlayer() == 0  then	--玩家编辑模式
			getglobal("GongNengFrameRuleSetGNBtn"):Show();			
		end
	end
	GongNengFrame_OnBtnVisibleChange();

	HideChildFrame();
	if getglobal("BeanConvertFrame"):IsShown() then
		getglobal("BeanConvertFrame"):Hide();
	end
	if getglobal("LoadLoopFrame"):IsShown() then
		getglobal("LoadLoopFrame"):Hide();
	end

	if  ClientCurGame:isInGame() then
		if not getglobal("NewStoreFrame"):IsRehide() then
			ClientCurGame:setOperateUI(false);
		end
	end
	PreFrameIsHomechest = false;
	SetCurrentRewardModeID = -1;
end

function HideChildFrame()
	if SelectStoreType == 1 then
		getglobal("StoreFrameRole"):Hide();
	elseif SelectStoreType == 2 then
		getglobal("StoreFrameRide"):Hide();
	elseif SelectStoreType == 3 then
	elseif SelectStoreType == 4 then
		getglobal("StoreFrameProp"):Hide();
	elseif SelectStoreType == 5 then
		getglobal("StoreFrameMiniCoin"):Hide();
	elseif SelectStoreType == 6 then
		getglobal("StoreFrameStash"):Hide();
	elseif SelectStoreType == 7 then
		getglobal("StoreFrameSkin"):Hide();
	end
end

function StoreFrameMyMiniBean_OnClick()
	if getglobal("BeanConvertFrame"):IsShown() then
		getglobal("BeanConvertFrame"):Hide();
	else
		getglobal("BeanConvertFrame"):Show();
	end
end

function StoreFrameMyMiniCoin_OnClick()
	StoreFrameMiniCoinBtn_OnClick();
end

function StoreFrameBackBtn_OnClick()
	--getglobal("StoreFrame"):Hide();
	--LLDO:新商城

	getglobal("NewStoreFrame"):Hide();
	if ClientCurGame:getName() == "MainMenuStage" then
		if Show2HomeChestFrame then
			Show2HomeChestFrame = false;
			getglobal("HomeChestFrame"):Show();
		else
			if IsInIosSpecialReview() then
				getglobal("LobbyFrame"):Show();
			else
				getglobal("MiniLobbyFrame"):Show();
			end
		end
	end	
end

--礼包
function StoreFrameGiftBtn_OnClick()
end

--皮肤
function StoreFrameSkinBtn_OnClick()
	if not getglobal("NewStoreFrame"):IsShown() then
		getglobal("NewStoreFrame"):Show()
	end
	if not getglobal("StoreFrameSkin"):IsShown() then
		HideCurShowStoreFrame();		
		SelectStoreType = 7;
		SetStoreFrameLabelTexCheck();
		getglobal("StoreFrameSkin"):Show();

		ClientMgr:statisticsGameEvent("OpenStoreFrame", "打开的面板", "商店皮肤");
	end
end

--角色
function StoreFrameRoleBtn_OnClick()
	if not getglobal("NewStoreFrame"):IsShown() then
		getglobal("NewStoreFrame"):Show()
	end
	if not getglobal("StoreFrameRole"):IsShown() then
		HideCurShowStoreFrame();		
		SelectStoreType = 1;
		SetStoreFrameLabelTexCheck();
		getglobal("StoreFrameRole"):Show();

		ClientMgr:statisticsGameEvent("OpenStoreFrame", "打开的面板", "商店角色");
	end
end

--坐骑
function StoreFrameRideBtn_OnClick()
	if not getglobal("NewStoreFrame"):IsShown() then
		getglobal("NewStoreFrame"):Show()
	end
	if not getglobal("StoreFrameRide"):IsShown() then
		HideCurShowStoreFrame();
		SelectStoreType = 2;
		SetStoreFrameLabelTexCheck();
		getglobal("StoreFrameRide"):Show();

		ClientMgr:statisticsGameEvent("OpenStoreFrame", "打开的面板", "商店坐骑");
	end
end

--宠物
function StoreFramePetBtn_OnClick()
--[[
	if SelectStoreType ~= 3 then
		SelectStoreType = 3;
		SetStoreFrameLabelTexCheck();
		StoreFramePetBtnNormal:SetTexUV(320, 752, 121, 113);
		StoreFramePetBtn:SetSize(121, 113);
	end
]]
end

--道具
function StoreFramePropBtn_OnClick()
	if not getglobal("NewStoreFrame"):IsShown() then
		getglobal("NewStoreFrame"):Show()
	end
	if not getglobal("StoreFrameProp"):IsShown() then
		HideCurShowStoreFrame();
		SelectStoreType = 4;
		SetStoreFrameLabelTexCheck();	
		getglobal("StoreFrameProp"):Show();

		ClientMgr:statisticsGameEvent("OpenStoreFrame", "打开的面板", "商店道具");
	end
end

--迷你币
function StoreFrameMiniCoinBtn_OnClick()
	if false then
		if not getglobal("NewStoreFrame"):IsShown() then
			getglobal("NewStoreFrame"):Show()
		end
		if not getglobal("StoreFrameMiniCoin"):IsShown() then
				HideCurShowStoreFrame();
				SelectStoreType = 5;
				SetStoreFrameLabelTexCheck();
				getglobal("StoreFrameMiniCoin"):Show();
				ClientMgr:statisticsGameEvent("OpenStoreFrame", "打开的面板", "商店迷你币");
		end
	else
		--LLDO:新商城. 迷你币不足, 打开充值页面.
		NewStoreFrame_LeftBtnState(6);
	end
end

--仓库
function StoreFrameStashBtn_OnClick()
	if not getglobal("StoreFrameStash"):IsShown() then
		-- HideCurShowStoreFrame();
		-- SelectStoreType = 6;
		-- SetStoreFrameLabelTexCheck();	
		-- getglobal("StoreFrameStash"):Show();
		-- ClientMgr:statisticsGameEvent("OpenStoreFrame", "打开的面板", "仓库");
		NewStoreFrameStashBtn_OnClick();
	end
end

local t_StoreLabelInfo = {
				{name="StoreFrameRoleBtn", x=2, y=751, w=95, h=99,},
				{name="StoreFrameRideBtn", x=102, y=691, w=95, h=99,},
				{name="StoreFramePetBtn", x=2, y=851, w=95, h=99,},
				{name="StoreFramePropBtn", x=102, y=890, w=95, h=99,},
				{name="StoreFrameMiniCoinBtn", x=6, y=651, w=95, h=99,},
				{name="StoreFrameStashBtn", x=102, y=791, w=95, h=99,},
				{name="StoreFrameSkinBtn", x=65, y=438, w=95, h=99,},
			}
function SetStoreFrameLabelTexCheck()
	for i=1, #(t_StoreLabelInfo) do
		local btn = getglobal(t_StoreLabelInfo[i].name);
		local check = getglobal(btn:GetName().."Check");
		
		if i == SelectStoreType then
			check:Show();
		else
			check:Hide();
		end
	end
end

function HideCurShowStoreFrame()
	if SelectStoreType == 1 and getglobal("StoreFrameRole"):IsShown() then
		getglobal("StoreFrameRole"):Hide();
	elseif SelectStoreType == 2 then
		getglobal("StoreFrameRide"):Hide();
	elseif SelectStoreType == 3 then
	elseif SelectStoreType == 4 and getglobal("StoreFrameProp"):IsShown() then
		getglobal("StoreFrameProp"):Hide();
	elseif SelectStoreType == 5 and getglobal("StoreFrameMiniCoin"):IsShown() then
		getglobal("StoreFrameMiniCoin"):Hide();
	elseif SelectStoreType == 6 and getglobal("StoreFrameStash"):IsShown() then
		getglobal("StoreFrameStash"):Hide();
	elseif SelectStoreType == 7 and getglobal("StoreFrameSkin"):IsShown() then
		getglobal("StoreFrameSkin"):Hide();
	end
end

-------------------------------StoreFrameRide-----------------------------------
local PlayAnimTime = 10;			--10秒播放一次随机动作
local t_RideHorseID = {};	--帐号坐骑ID
local IsPreviw = false;
function StoreFrameRideSkill_OnClick()
	getglobal("RideSkillDetailTipsChenDi"):SetPoint("bottom", this:GetName(), "top", 0, -5)
	UpdateRideSkillDetailTips(this:GetClientID());
end

function StoreFrameRideLeft_OnClick()
	StoreFrameRideLeftBtn_OnClick();
end

function StoreFrameRideRight_OnClick()
	StoreFrameRideRightBtn_OnClick();
end

function StoreFrameRideLeftBtn_OnClick()
	local StoreFrameRoleView = getglobal("StoreFrameRoleView");
	local horseNum = #(t_RideHorseID);

	if CurSelectRideIndex ~= 1 then
		if CurSelectRideIndex == horseNum then
			getglobal("StoreFrameRideRightBtn"):Show();
		end

		local level = AccountManager:getAccountData():getHorseLevel(t_RideHorseID[CurSelectRideIndex]);
		if level == -1 then
			level = 1;
		elseif IsPreviw then
			level = level + 1;
			IsPreviw = false;
		end
		local horse = UIActorBodyManager:getHorseBody(t_RideHorseID[CurSelectRideIndex]+level);
		local StoreFrameRoleView = getglobal("StoreFrameRoleView")
		horse:detachUIModelView(StoreFrameRoleView);

		CurSelectRideIndex = CurSelectRideIndex - 1;
		UpdateStoreRide(true);

		if CurSelectRideIndex == 1 then
			getglobal("StoreFrameRideLeftBtn"):Hide();
		end
	end
end

function StoreFrameRideRightBtn_OnClick()
	local StoreFrameRoleView = getglobal("StoreFrameRoleView");
	local horseNum = #(t_RideHorseID);

	if CurSelectRideIndex ~= horseNum then
		if CurSelectRideIndex == 1 then
			getglobal("StoreFrameRideLeftBtn"):Show();
		end
		
		local level = AccountManager:getAccountData():getHorseLevel(t_RideHorseID[CurSelectRideIndex]);
		if level == -1 then
			level = 1;
		elseif IsPreviw then
			level = level + 1;
			IsPreviw = false;
		end
		local horse = UIActorBodyManager:getHorseBody(t_RideHorseID[CurSelectRideIndex]+level);
		local StoreFrameRoleView = getglobal("StoreFrameRoleView")
		horse:detachUIModelView(StoreFrameRoleView);

		CurSelectRideIndex = CurSelectRideIndex + 1;
		UpdateStoreRide(true);

		if CurSelectRideIndex == horseNum then
			getglobal("StoreFrameRideRightBtn"):Hide();
		end
	end
end

--获取碎片
function StoreFrameRideGetBtn_OnClick()
end

--解锁坐骑
function StoreFrameRideUnLockBtn_OnClick()
	BuyStoreFrameRide();
end

--升级坐骑
function StoreFrameRideUpLvBtn_OnClick()
	BuyStoreFrameRide();
end

function BuyStoreFrameRide()
	local horseId = t_RideHorseID[CurSelectRideIndex];	
	local level = AccountManager:getAccountData():getHorseLevel(horseId);
	local type = 1;
	local tips = "";
	if level == -1 then
		level = 1;
		tips = GetS(3033);
	else
		level = level + 1;
		type = 2;
		tips = GetS(187);
	end
	local storeHorseDef = DefMgr:getStoreHorseByID(horseId+level) ;
	if storeHorseDef ~= nil then
		local needNum = storeHorseDef.UnlockNum;
		if storeHorseDef.UnlockType == 1 or storeHorseDef.UnlockType == 3 then	--道具
			local hasNum = AccountManager:getAccountData():getAccountItemNum(storeHorseDef.UnlockItemID);
			if hasNum >= needNum then
				local itemDef = DefMgr:getItemDef(storeHorseDef.UnlockItemID);
				local monsterDef = DefMgr:getMonsterDef(storeHorseDef.BaseHorseID+level);
				if itemDef ~= nil and monsterDef ~= nil then
					local text = GetS(3801, itemDef.Name, needNum, monsterDef.Name);
					StoreMsgBox(5, text, GetS(3802), -4, needNum, needNum, storeHorseDef.UnlockItemID);
					getglobal("StoreMsgboxFrame"):SetClientString( "确认解锁或升级坐骑" );
				end
			elseif storeHorseDef.UnlockType == 1 then	--迷你币可替换
				local itemDef = DefMgr:getItemDef(storeHorseDef.UnlockItemID);
				if itemDef ~= nil then
					local lackNum = (needNum-hasNum)*storeHorseDef.Ratio;
					local lackItemNum = (needNum-hasNum);
					local text = GetS(605, tips, itemDef.Name, lackItemNum);
					StoreMsgBox(2, text, GetS(608).."：", storeHorseDef.UnlockItemID, lackNum, needNum);
					getglobal("StoreMsgboxFrame"):SetClientString( "道具不足解锁或升级坐骑" );	
				end
			else
				local itemDef = DefMgr:getItemDef(storeHorseDef.UnlockItemID);
				if itemDef ~= nil then
					local lackNum = (needNum-hasNum)*storeHorseDef.Ratio;
					local text = storeHorseDef.BuyTips;
					local type = 8;
					if storeHorseDef.BuyTipsType == 2 then
						type = 9;
					end
					StoreMsgBox(type, text, GetS(609), storeHorseDef.UnlockItemID, lackNum, needNum);
					getglobal("StoreMsgboxFrame"):SetClientString( "道具不足前往家园获取" );
				end
			end 			
		elseif storeHorseDef.UnlockType == 2 then		--迷你币
			local hasNum = AccountManager:getAccountData():getMiniCoin();
			if hasNum >= needNum then
				local monsterDef = DefMgr:getMonsterDef(storeHorseDef.BaseHorseID+level);
				if monsterDef ~= nil then
					local text = GetS(3801, GetS(74), needNum, monsterDef.Name);
					StoreMsgBox(5, text, GetS(3802), -4, needNum, needNum, 10002);
					getglobal("StoreMsgboxFrame"):SetClientString( "确认解锁或升级坐骑" );
				end
			else
				local lackNum = needNum - hasNum;
				----------StringBuilder-----
				local text = GetS(466).."#cfde642"..GetS(74).."×"..lackNum.."#n，"..GetS(610);
				StoreMsgBox(1, text, GetS(456), -1, lackNum, needNum);
				getglobal("StoreMsgboxFrame"):SetClientString( "迷你币不足" );	
			end
		end
	end
end

function ConfirmBuyRide()
	local horseId = t_RideHorseID[CurSelectRideIndex];	
	local level = AccountManager:getAccountData():getHorseLevel(horseId);
	local type = 1;
	local tips = "";
	local statisticsTips = "";
	if level == -1 then
		level = 1;
		tips = GetS(3033);
		statisticsTips = "解锁";
	else
		level = level + 1;
		type = 2;
		tips = GetS(187);
		statisticsTips = "升级";
	end

	local storeHorseDef = DefMgr:getStoreHorseByID(horseId+level) ;
	if storeHorseDef ~= nil then
		if AccountManager:getAccountData():notifyServerUnlockHorse(horseId, level) == 0 then
			if t_LLIsUseNewStoreRoleFrame then
				--LLDO:新商城, 购买/ 升级坐骑.
			else
				UpdateStoreRide(false);
			end

			SetBuyRideShowFrame(storeHorseDef, type);
			--统计坐骑解锁、升级事件
			local monsterDef = DefMgr:getMonsterDef(storeHorseDef.BaseHorseID+level);
			if monsterDef ~= nil then
				local costName = "道具";
				if storeHorseDef.UnlockType == 2 then		--迷你币
					local name = statisticsTips..monsterDef.Name;
					ClientMgr:statisticsGamePurchaseMiniCoin(name, 1, needNum);	--统计消耗迷你币
					costName = "迷你币";
				end
				local name1 = statisticsTips.."坐骑";
				local name2 = statisticsTips.."消耗";
				ClientMgr:statisticsGameEvent("StoreRideEvent", name1, monsterDef.Name, name2, costName);
			end
		end
	end
end

function MiniCoinReplaceBuyRide()
	local horseId = t_RideHorseID[CurSelectRideIndex];
	local level = AccountManager:getAccountData():getHorseLevel(horseId);	
	local type = 1;
	local tips = "";
	local statisticsTips = "";
	if level == -1 then
		level = 1;
		tips = GetS(3033);
		statisticsTips = "解锁";
	else
		level = level + 1;
		type = 2;
		tips = GetS(187);
		statisticsTips = "升级";
	end
	local storeHorseDef = DefMgr:getStoreHorseByID(horseId+level) 
	if storeHorseDef  ~= nil then
		local hasNum = AccountManager:getAccountData():getAccountItemNum(storeHorseDef.UnlockItemID);
		local needNum = storeHorseDef.UnlockNum;
		local lackMiniNum = (needNum-hasNum)*storeHorseDef.Ratio;
		if lackMiniNum <= AccountManager:getAccountData():getMiniCoin() then
			if AccountManager:getAccountData():notifyServerUnlockHorse(horseId, level) ~= 0 then
				--ShowGameTips(GetS(282), 3);
			else
				UpdateStoreRide(false);
				SetBuyRideShowFrame(storeHorseDef, type);
				local monsterDef = DefMgr:getMonsterDef(storeHorseDef.BaseHorseID+level);
				if monsterDef ~= nil then
					local name = statisticsTips..monsterDef.Name;
					ClientMgr:statisticsGamePurchaseMiniCoin(name, 1, lackMiniNum);	--统计消耗迷你币
					local name1 = statisticsTips.."坐骑";
					local name2 = statisticsTips.."消耗";
					ClientMgr:statisticsGameEvent("StoreRideEvent", name1, monsterDef.Name, name2, "道具加迷你币");--统计坐骑解锁、升级事件
				end
			end
		else
			local lackNum = lackMiniNum - AccountManager:getAccountData():getMiniCoin();
			local text = GetS(3597, lackNum);
			StoreMsgBox(1, text, GetS(456), -1, lackNum, lackMiniNum);
			getglobal("StoreMsgboxFrame"):SetClientString( "迷你币不足" );
		end
	end
end

--打开坐骑升级界面
function StoreFrameRideOpenUpLvBtn_OnClick()
	local horseId = t_RideHorseID[CurSelectRideIndex];
	local level = AccountManager:getAccountData():getHorseLevel(horseId);

	local StoreFrameRoleView = getglobal("StoreFrameRoleView");
	local horse = UIActorBodyManager:getHorseBody(horseId+level);	
	horse:detachUIModelView(StoreFrameRoleView);

	level = level + 1;
	horse = UIActorBodyManager:getHorseBody(horseId+level);
	horse:attachUIModelView(StoreFrameRoleView, 0, false);

	local monsterDef = DefMgr:getMonsterDef(horseId+level);
	if monsterDef ~= nil and monsterDef.Effect ~= nil and monsterDef.Effect ~= "" then
		StoreFrameRoleView:playEffect(monsterDef.Effect, 0);
	else
		StoreFrameRoleView:playEffect(1038, 0);
	end
	horse:setScale(0.7);--StoreFrameRoleView:setActorScale(0.7, 0.7, 0.7);	

	local storeHorseDef = DefMgr:getStoreHorseByID(horseId+level) ;
	local rideSelected = getglobal("StoreFrameRideSelected");
	IsPreviw = true;
	if storeHorseDef ~= nil then
		rideSelected:Show();
		local head = getglobal(rideSelected:GetName().."Head");
		local lock = getglobal(rideSelected:GetName().."Lock");
		local tick = getglobal(rideSelected:GetName().."Tick");
		local tag = getglobal(rideSelected:GetName().."Tag");
		local tagName = getglobal(rideSelected:GetName().."TagName");

		head:SetTexture("ui/rideicons/"..storeHorseDef.HeadID..".png");
		lock:Hide();
		tick:Hide();
		tag:Hide();
		tagName:Hide();

		--信息
		local horseDef 		= DefMgr:getHorseDef(storeHorseDef.BaseHorseID+level);
		local monsterDef 	= DefMgr:getMonsterDef(storeHorseDef.BaseHorseID+level);
		local name 		= getglobal("StoreFrameRideName");
		local preview 		= getglobal("StoreFrameRidePreview");
		local hp 		= getglobal("StoreFrameRideHp");
		local speed		= getglobal("StoreFrameRideSpeed");
		local jump		= getglobal("StoreFrameRideJump");

		name:SetText(monsterDef.Name);
		local scale = UIFrameMgr:GetScreenScaleY();
		local offsetX = name:GetTextExtentWidth(monsterDef.Name)/scale + 5;
		preview:SetPoint("bottomleft", name:GetName(), "bottomleft", offsetX, 0);
		preview:Show();
		hp:SetText(horseDef.MinHP);
		speed:SetText(horseDef.MinLandSpeed);
		jump:SetText(horseDef.MinJumpHeight);
		
		--能力
		SetHorseSkill(storeHorseDef);

		--按钮
		local unlockBtn		= getglobal("StoreFrameRideUnLockBtn");
		local openUpLvBtn	= getglobal("StoreFrameRideOpenUpLvBtn");
		local upLvBtn		= getglobal("StoreFrameRideUpLvBtn");
		local upLvBtnIcon	= getglobal(upLvBtn:GetName().."Icon");
		local upLvBtnCost	= getglobal(upLvBtn:GetName().."Cost");
		unlockBtn:Hide();
		openUpLvBtn:Hide();
		upLvBtn:Show();

		local needNum = storeHorseDef.UnlockNum;
		if storeHorseDef.UnlockType == 1 or storeHorseDef.UnlockType == 3 then --道具
			local hasNum = AccountManager:getAccountData():getAccountItemNum(storeHorseDef.UnlockItemID);
			if hasNum > needNum then
				hasNum = needNum;
			end
			local text = hasNum.."/"..needNum;
			SetItemIcon(upLvBtnIcon, storeHorseDef.UnlockItemID);
			upLvBtnCost:SetText(text, 254, 249, 224);			
		elseif storeHorseDef.UnlockType == 2 then
			local hasNum = AccountManager:getAccountData():getMiniCoin();
			if hasNum > needNum then
				hasNum = needNum;
			end
			local text = hasNum.."/"..needNum;

			upLvBtnIcon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			upLvBtnIcon:SetTexUV("jyzw_icon_minibi");
			upLvBtnCost:SetText(text, 254, 249, 224);
		end
	else
		skinSelected:Hide();
	end
end

function StoreFrameRide_OnLoad()
	this:setUpdateTime(0.05);
end

function LoadRideHorseID()
	t_RideHorseID = {};
	local num = DefMgr:getStoreHorseNum();
	for i=1, num do
		local storeHorseDef = DefMgr:getStoreHorseByIndex(i-1);
		if CanInsertRideTable(storeHorseDef.BaseHorseID) then
			table.insert(t_RideHorseID, storeHorseDef.BaseHorseID);
		end
	end
end

function CanInsertRideTable(id)
	for i=1, #(t_RideHorseID) do
		if t_RideHorseID[i] == id then
			return false;
		end
	end

	return true;
end

function GetRideTableIndex(id)
	for i=1, #(t_RideHorseID) do
		if t_RideHorseID[i] == id then
			return i;
		end
	end
	return 1;
end

function StoreFrameRide_OnShow()
	LoadRideHorseID();
	if PreFrameIsHomechest == true then
		CurSelectRideIndex = GetRideTableIndex(CurrRewardID);
	else
		CurSelectRideIndex = 1;
	end

	local rideNum = #(t_RideHorseID);
	local leftBtn = getglobal("StoreFrameRideLeftBtn")
	if CurSelectRideIndex > 1 then
		leftBtn:Show();
	else
		leftBtn:Hide();
	end
	local rightBtn = getglobal("StoreFrameRideRightBtn")
	if CurSelectRideIndex < rideNum then
		rightBtn:Show();
	else
		rightBtn:Hide();
	end

	IsPreviw = false;
	UpdateStoreRide(true);
end

function UpdateStoreRide(IsFrist)
	--左
	local rideLeft = getglobal("StoreFrameRideLeft");
	local storeHorseDef = nil;
	local level = 1;
	local horseId = 1;
	if CurSelectRideIndex-1 > 0 and CurSelectRideIndex-1 <= #(t_RideHorseID) then
		horseId = t_RideHorseID[CurSelectRideIndex-1];
		level = AccountManager:getAccountData():getHorseLevel(horseId);
		if level == -1 then
			level = 1;
		end
		storeHorseDef = DefMgr:getStoreHorseByID(horseId+level);
 	end
	if storeHorseDef ~= nil then
		rideLeft:Show();
		local head = getglobal(rideLeft:GetName().."Head");
		head:SetTexture("ui/rideicons/"..storeHorseDef.HeadID..".png");
		local lock = getglobal(rideLeft:GetName().."Lock");
		local tick = getglobal(rideLeft:GetName().."Tick");
		local tag = getglobal(rideLeft:GetName().."Tag");
		local tagName = getglobal(rideLeft:GetName().."TagName");
		lock:Hide();
		tick:Hide();
		tag:Hide();
		tagName:Hide();
	else
		rideLeft:Hide();
	end

	--中
	horseId = t_RideHorseID[CurSelectRideIndex];
	level = AccountManager:getAccountData():getHorseLevel(horseId);
	if level == -1 then
		level = 1;
	end

	storeHorseDef = DefMgr:getStoreHorseByID(horseId+level) ;
	local horse = UIActorBodyManager:getHorseBody(horseId+level);
	local StoreFrameRoleView = getglobal("StoreFrameRoleView")
	horse:attachUIModelView(StoreFrameRoleView, 0, false);

	getglobal("StoreFrameRoleView"):setRotateAngle(40);
	if IsFrist then	
		PlayAnimTime = 10;
		StoreFrameRoleView:playActorAnim(100108, 0);
		ClientMgr:playStoreSound2D("sounds/storehorse/"..storeHorseDef.Sound..".ogg");
	else
		StoreFrameRoleView:playActorAnim(100100, 0);
	end
	
	local monsterDef = DefMgr:getMonsterDef(horseId+level);
	if monsterDef ~= nil and monsterDef.Effect ~= nil and monsterDef.Effect ~= "" then
		StoreFrameRoleView:playEffect(monsterDef.Effect, 0);
	else
		StoreFrameRoleView:playEffect(1038, 0);
	end
	horse:setScale(0.7); --StoreFrameRoleView:setActorScale(0.7, 0.7, 0.7);	

	local rideSelected = getglobal("StoreFrameRideSelected");
	if storeHorseDef ~= nil then
		rideSelected:Show();
		local head = getglobal(rideSelected:GetName().."Head");
		local lock = getglobal(rideSelected:GetName().."Lock");
		local tick = getglobal(rideSelected:GetName().."Tick");
		local tag = getglobal(rideSelected:GetName().."Tag");
		local tagName = getglobal(rideSelected:GetName().."TagName");

		head:SetTexture("ui/rideicons/"..storeHorseDef.HeadID..".png");
		lock:Hide();
		tick:Hide();
		tag:Hide();
		tagName:Hide();

		--信息
		local horseDef 		= DefMgr:getHorseDef(storeHorseDef.BaseHorseID+level);
		local monsterDef 	= DefMgr:getMonsterDef(storeHorseDef.BaseHorseID+level);
		local name 		= getglobal("StoreFrameRideName");
		local preview 		= getglobal("StoreFrameRidePreview");
		local hp 		= getglobal("StoreFrameRideHp");
		local speed		= getglobal("StoreFrameRideSpeed");
		local jump		= getglobal("StoreFrameRideJump");

		name:SetText(monsterDef.Name);
		local scale = UIFrameMgr:GetScreenScaleY();
		local offsetX = name:GetTextExtentWidth(monsterDef.Name)/scale + 5;
		preview:SetPoint("bottomleft", name:GetName(), "bottomleft", offsetX, 0);
		preview:Hide();
		hp:SetText(horseDef.MinHP);
		speed:SetText(horseDef.MinLandSpeed);
		jump:SetText(horseDef.MinJumpHeight);

		--能力
		SetHorseSkill(storeHorseDef);
		
		--按钮
		SetStoreHorseBtn(horseId);
	else
		skinSelected:Hide();
	end

	--右
	local rideRight = getglobal("StoreFrameRideRight");
	storeHorseDef = nil;
	if CurSelectRideIndex+1 > 0 and CurSelectRideIndex+1 <= #(t_RideHorseID) then
		horseId = t_RideHorseID[CurSelectRideIndex+1];
		level = AccountManager:getAccountData():getHorseLevel(horseId);
		if level == -1 then
			level = 1;
		end
		storeHorseDef = DefMgr:getStoreHorseByID(horseId+level);
 	end
	if storeHorseDef ~= nil then
		rideRight:Show();
		local head = getglobal(rideRight:GetName().."Head");
		head:SetTexture("ui/rideicons/"..storeHorseDef.HeadID..".png");
		local lock = getglobal(rideRight:GetName().."Lock");
		local tick = getglobal(rideRight:GetName().."Tick");
		local tag = getglobal(rideRight:GetName().."Tag");
		local tagName = getglobal(rideRight:GetName().."TagName");
		lock:Hide();
		tick:Hide();
		tag:Hide();
		tagName:Hide();
	else
		rideRight:Hide();
	end
end

function SetHorseSkill(storeHorseDef)
	local skill1 	= getglobal("StoreFrameRideSkill1");
	local skill2 	= getglobal("StoreFrameRideSkill2");
	local skill3 	= getglobal("StoreFrameRideSkill3");

	for i=1, 3 do
		local skill 	= getglobal("StoreFrameRideSkill"..i);
		if storeHorseDef.Skill[i-1] > 0 then
			skill:Show();
			skill:SetClientID(storeHorseDef.Skill[i-1]);
			local normal = getglobal(skill:GetName().."Normal");
			local horseAbilityDef = DefMgr:getHorseAbilityDef(storeHorseDef.Skill[i-1]);
			if horseAbilityDef ~= nil then
				normal:SetTexture("ui/rideskillicons/"..horseAbilityDef.Icon..".png");
			end
			if i == 3 then
				if IsPreviw then
				--	getglobal(skill:GetName().."HighLight"):Show();
				else 
				--	getglobal(skill:GetName().."HighLight"):Hide();
				end
			end
		else
			skill:Hide();
		end	
	end 
end

function SetStoreHorseBtn(horseId)
	local level = AccountManager:getAccountData():getHorseLevel(horseId);

	local unlockBtn		= getglobal("StoreFrameRideUnLockBtn");
	local unlockBtnIcon	= getglobal(unlockBtn:GetName().."Icon");
	local unlockBtnCost	= getglobal(unlockBtn:GetName().."Cost");
	local upLvBtn		= getglobal("StoreFrameRideUpLvBtn");
	local openUpLvBtn	= getglobal("StoreFrameRideOpenUpLvBtn");


	upLvBtn:Hide();
	local horseDef = nil;
	if level == -1 then					--解锁
		openUpLvBtn:Hide();
		unlockBtn:Show()
		horseDef = DefMgr:getStoreHorseByID(horseId+1);
	else							--升级
		horseDef = DefMgr:getStoreHorseByID(horseId+level+1);
		if horseDef == nil then				--最高级
			horseDef = DefMgr:getStoreHorseByID(horseId+level);
			openUpLvBtn:Hide();
		else
			openUpLvBtn:Show();
		end
		unlockBtn:Hide();
	end

	if horseDef ~= nil then
		local needNum = horseDef.UnlockNum;
		if horseDef.UnlockType == 1 or horseDef.UnlockType == 3 then --道具
			local hasNum = AccountManager:getAccountData():getAccountItemNum(horseDef.UnlockItemID);
			if hasNum > needNum then
				hasNum = needNum;
			end
			local text = hasNum.."/"..needNum;
			if unlockBtn:IsShown() then
				SetItemIcon(unlockBtnIcon, horseDef.UnlockItemID);
				unlockBtnCost:SetText(text);
			end			
		elseif horseDef.UnlockType == 2 then
			local hasNum = AccountManager:getAccountData():getMiniCoin();
			if hasNum > needNum then
				hasNum = needNum;
			end
			local text = hasNum.."/"..needNum;
			if unlockBtn:IsShown() then				
				unlockBtnIcon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");			
				unlockBtnIcon:SetTexUV("jyzw_icon_minibi");				
				unlockBtnCost:SetText(text);
			end
		end
	end
end

function StoreFrameRide_OnHide()
	local horseId = t_RideHorseID[CurSelectRideIndex];
	local level = AccountManager:getAccountData():getHorseLevel(horseId);
	if level == -1 then
		level = 1;
	elseif IsPreviw then
		level = level + 1;
	end
	local horse = UIActorBodyManager:getHorseBody(horseId+level);
	if horse ~= nil then
		local StoreFrameRoleView = getglobal("StoreFrameRoleView")
		horse:detachUIModelView(StoreFrameRoleView);
	end
end


--更新箭头
local changeSpeedRide = 2;
local changeOffsetRide = changeSpeedRide
local curOffsetRide = 0;
function StoreFrameRide_OnUpdate()
	curOffsetRide = curOffsetRide + changeOffsetRide;
	if curOffsetRide > 15 then
		curOffsetRide = 15;
		changeOffsetRide = -changeSpeedRide*0.5;
	elseif curOffsetRide <= 0 then
		curOffsetRide = 0;
		changeOffsetRide = changeSpeedRide;
	end

	if getglobal("StoreFrameRideLeftBtn"):IsShown() then
		getglobal("StoreFrameRideLeftBtnNormal"):SetPoint("left", "StoreFrameRideLeftBtn", "left", -(curOffsetRide), 0);
	end
	if getglobal("StoreFrameRideRightBtn"):IsShown() then
		getglobal("StoreFrameRideRightBtnNormal"):SetPoint("left", "StoreFrameRideRightBtn", "left", curOffsetRide, 0);
	end

	PlayAnimTime = PlayAnimTime - arg1 
	if PlayAnimTime < 0 then
		local horseId = t_RideHorseID[CurSelectRideIndex];
		local level = AccountManager:getAccountData():getHorseLevel(horseId);
		if level == -1 then
			level = 1;
		elseif IsPreviw then
			level = level + 1;
		end
		local horseDef = DefMgr:getStoreHorseByID(horseId+level);
		if horseDef ~= nil then
			ClientMgr:playStoreSound2D("sounds/storehorse/"..horseDef.Sound..".ogg");
		end
		getglobal("StoreFrameRoleView"):playActorAnim(100108, 0);
		PlayAnimTime = 10;
	end
end

------------------------------StoreFrameSkin--------------------------------------
local t_CanShowSkinDef = {};


function StoreFrameSkin_OnLoad()
	this:setUpdateTime(0.05);

	local StoreFrameRoleView = getglobal("StoreFrameRoleView")

	StoreFrameRoleView:setCameraWidthFov(30);
	StoreFrameRoleView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	StoreFrameRoleView:setActorPosition(0, 0, -320);
end

function StoreFrameSkin_OnShow()
	CurSelectStoreSkinIndex = GetCurSkinIndex();
	if CurSelectStoreSkinIndex <= 0 then
		CurSelectStoreSkinIndex = 1;
	end


	local skinNum = #(t_CanShowSkinDef);
	local StoreFrameSkinLeftBtn = getglobal("StoreFrameSkinLeftBtn")
	if CurSelectStoreSkinIndex > 1 then
		StoreFrameSkinLeftBtn:Show();
	else
		StoreFrameSkinLeftBtn:Hide();
	end
	local StoreFrameSkinRightBtn = getglobal("StoreFrameSkinRightBtn")
	if CurSelectStoreSkinIndex < skinNum then
		StoreFrameSkinRightBtn:Show();
	else
		StoreFrameSkinRightBtn:Hide();
	end

	UpdateStoreSkin(true);
end

function UpdateCanShowSkinDef()
	t_CanShowSkinDef = {};
	local skinNum = DefMgr:getRoleSkinNum();
	for i=1, skinNum do
		local skinDef = DefMgr:getRoleSkinByIndex(i-1);
		local ID = skinDef.ID;
		local time = AccountManager:getAccountData():getSkinTime(skinDef.ID);
		local  isshow = AccountManager:skin_can_show(skinDef.ID);
		if time ~= 0 then
			if isshow == true then
				table.insert(t_CanShowSkinDef, skinDef);
			end
		else
			local canShow = true;

			if isshow == false then
				canShow = false;
			end

			if skinDef.LimitBeginTime > 0 then
				if (os.time() - skinDef.LimitBeginTime < 0  or os.time() - skinDef.LimitEndTime >= 0) then
					canShow = false;
				end		
			end
			
			if skinDef.OpenApiId < 0 or (skinDef.OpenApiId > 0 and skinDef.OpenApiId ~= ClientMgr:getApiId()) then
				canShow = false;
			end

			if canShow then
				table.insert(t_CanShowSkinDef, skinDef);
			end
		end

		if skinDef then

		end
	end
end



function GetCanShowSkinDef(index)
	if index >= 1 and index <= #(t_CanShowSkinDef) then
		return  t_CanShowSkinDef[index];
	end
	return nil
end

function GetSkinIndex2SkinModel(skinModel)
	return 1;	--取最新的为默认显示
	--[[
	for i=1, #(t_CanShowSkinDef) do
		if t_CanShowSkinDef[i].ID == 2 then
			return i;
		end
	end
	return 0;
	]]
end

function GetSkinIndexSkinID(skinID)
	for i=1, #(t_CanShowSkinDef) do
		if t_CanShowSkinDef[i].ID == skinID then
			return i;
		end
	end
	return 0;
end

function GetCurSkinIndex()
	if PreFrameIsHomechest == true then
		return GetSkinIndexSkinID(CurrRewardID);
	else
		return GetSkinIndex2SkinModel(AccountManager:getRoleSkinModel());
	end
end

function StoreFrameSkin_OnHide()
	local StoreFrameRoleView = getglobal("StoreFrameRoleView")
	StoreFrameRoleView:setActorScale(1.0, 1.0, 1.0);
	getglobal("BuyRoleSkinShowFrame"):Hide();
	DetachAllSkinModel();
end

function DetachAllSkinModel()
	local StoreFrameRoleView = getglobal("StoreFrameRoleView")

	StoreFrameRoleView:stopEffect(1038, 0);
	local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
	local player = UIActorBodyManager:getSkinBody(skinModel);		
	player:detachUIModelView(StoreFrameRoleView);	
end

--更新箭头
local changeSpeedSkin = 2;
local changeOffsetSkin = changeSpeedSkin
local curOffsetSkin = 0;
function StoreFrameSkin_OnUpdate()
	curOffsetSkin = curOffsetSkin + changeOffsetSkin;
	if curOffsetSkin > 15 then
		curOffsetSkin = 15;
		changeOffsetSkin = -changeSpeedSkin*0.5;
	elseif curOffsetSkin <= 0 then
		curOffsetSkin = 0;
		changeOffsetSkin = changeSpeedSkin;
	end

	if getglobal("StoreFrameSkinLeftBtn"):IsShown() then
		getglobal("StoreFrameSkinLeftBtnNormal"):SetPoint("left", "StoreFrameSkinLeftBtn", "left", -(curOffsetSkin), 0);
	end
	if getglobal("StoreFrameSkinRightBtn"):IsShown() then
		getglobal("StoreFrameSkinRightBtnNormal"):SetPoint("left", "StoreFrameSkinRightBtn", "left", curOffsetSkin, 0);
	end

	skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);
	if skinDef ~= nil then
		--更新皮肤剩余时间
		local timeFont = getglobal("StoreFrameSkinTime");
		local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
		local time = AccountManager:getAccountData():getSkinTime(skinModel);

		local text = "";
		if time > 0 then
			time = time - AccountManager:getSvrTime();
			if time > 0 then
				local day = math.floor(time/86400);
				local remain = time - day*86400;
				local hour = math.floor(remain/3600);
				remain = remain - hour*3600; 
				local minute = math.floor(remain/60);
				text  = "("..GetS(3179)..":"..day..GetS(3118)..hour..GetS(4088)..minute..GetS(4975)..")";
			else
				text  = "";
			end			
		elseif time == 0 then
			text  = "";
		else
			text  = "("..GetS(611)..")";
		end
		timeFont:SetText(text);	

		--更新皮肤限购时间
		local limitDesc = getglobal("StoreFrameSkinLimitDesc");
		local limitBkg2 = getglobal("StoreFrameSkinLimitBkg2");
		if skinDef.LimitBeginTime > 0 then		
			local curTime = os.time();
			if curTime > skinDef.LimitEndTime then
				limitDesc:SetText(GetS(3157), 0, 255, 0);
			elseif curTime < skinDef.LimitBeginTime then
				limitDesc:SetText(GetS(3441), 0, 255, 0);
				limitBkg2:SetSize(0,19);
			else
				local limitTime = skinDef.LimitEndTime - curTime;
				local day = math.floor(limitTime/86400);
				local ratio = (skinDef.LimitEndTime-curTime)/(skinDef.LimitEndTime-skinDef.LimitBeginTime);
				if ratio > 1 then ratio = 1 end
				
				limitBkg2:SetSize(246*ratio,19);
				text  = GetS(612, day);
				limitDesc:SetText(text, 255, 255, 255);
			end
		else
			limitBkg2:Hide();
			limitDesc:Hide();
			limitDesc:Clear();
			limitDesc:clearHistory();
		end
	end

	PlayAnimTime = PlayAnimTime - arg1 
	if PlayAnimTime < 0 and skinDef ~= nil then	
		--ClientMgr:playStoreSound2D("sounds/skin/"..skinDef.Sound..".ogg");
		getglobal("StoreFrameRoleView"):playActorAnim(100130, 0);
		PlayAnimTime = 10;
	end
end

function UpdateStoreSkin(IsFrist)
	--左
	local skinLeft = getglobal("StoreFrameSkinLeft");
	local skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex-1);
	if skinDef ~= nil then
		skinLeft:Show();
		local head = getglobal(skinLeft:GetName().."Head");
		head:SetTexture("ui/roleicons/"..skinDef.Head..".png");
		local lock = getglobal(skinLeft:GetName().."Lock");
		local tick = getglobal(skinLeft:GetName().."Tick");
		local tag = getglobal(skinLeft:GetName().."Tag");
		local tagName = getglobal(skinLeft:GetName().."TagName");
		local tagName2 = getglobal(skinLeft:GetName().."TagName2");
		local leftModel = t_CanShowSkinDef[CurSelectStoreSkinIndex-1].ID;
		local skinTime = AccountManager:getAccountData():getSkinTime(leftModel);
		if skinTime > 0 or skinTime < 0 then
			lock:Hide();
			local skinModel = AccountManager:getRoleSkinModel();
			if skinModel == leftModel then
				tick:Show();
			else
				tick:Hide();
			end
		else
			lock:Show();
			tick:Hide();
		end

		if skinDef.Tag > 0 then
			tag:Show();
			if skinDef.Tag == 2 or skinDef.Tag > 8 then
				tagName:SetText("");
			else
				tagName2:SetText("");
			end
			if skinDef.Tag == 1 then
				tagName:SetText(GetS(3156));	--限时
			elseif skinDef.Tag == 2 then
				tagName2:SetText(GetS(3873));	--周年庆, 特惠
			elseif skinDef.Tag == 3 then
				tagName:SetText(GetS(950));		--特惠
			elseif skinDef.Tag == 4 then
				tagName:SetText(GetS(951));		--特惠1
			elseif skinDef.Tag == 5 then
				tagName:SetText(GetS(952));		--特惠2
			elseif skinDef.Tag == 6 then
				tagName:SetText(GetS(953));		--特惠3
			elseif skinDef.Tag == 7 then
				tagName:SetText(GetS(954));		--特惠4
			elseif skinDef.Tag == 8 then
				tagName:SetText(GetS(955));		--特惠5
			elseif skinDef.Tag == 9 then
				tagName2:SetText(GetS(956));	--特惠6
			elseif skinDef.Tag == 10 then
				tagName2:SetText(GetS(957));	--特惠7
			end
		else
			tag:Hide();
			tagName:SetText("");
			tagName2:SetText("");
		end
	else
		skinLeft:Hide();
	end
	--中
	skinSelected = getglobal("StoreFrameSkinSelected");
	if CurSelectStoreSkinIndex <= #(t_CanShowSkinDef) then
		local selectedModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
		skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);

		local player = UIActorBodyManager:getSkinBody(selectedModel);
		local StoreFrameRoleView = getglobal("StoreFrameRoleView")
		player:attachUIModelView(StoreFrameRoleView, 0, false);
		if IsFrist then	
			PlayAnimTime = 10;
			StoreFrameRoleView:playActorAnim(100108, 0);
			ClientMgr:playStoreSound2D("sounds/skin/"..skinDef.Sound..".ogg");
			StoreFrameRoleView:playEffect(1038, 0);
			if skinDef.ShowTimeEffect ~= nil then
				StoreFrameRoleView:playEffect(skinDef.ShowTimeEffect, 0);
			end
			player:setScale(1.2);	--StoreFrameRoleView:setActorScale(1.2, 1.2, 1.2);	
		else
			--StoreFrameRoleView:playActorAnim(100100, 0);
		end

		if skinDef ~= nil then
			skinSelected:Show();
			local head = getglobal(skinSelected:GetName().."Head");
			local lock = getglobal(skinSelected:GetName().."Lock");
			local tick = getglobal(skinSelected:GetName().."Tick");
			local tag = getglobal(skinSelected:GetName().."Tag");
			local tagName = getglobal(skinSelected:GetName().."TagName");
			local tagName2 = getglobal(skinSelected:GetName().."TagName2");

			head:SetTexture("ui/roleicons/"..skinDef.Head..".png");
			local skinTime = AccountManager:getAccountData():getSkinTime(selectedModel);
			if skinTime > 0 or skinTime < 0 then
				lock:Hide();
				local skinModel = AccountManager:getRoleSkinModel();
				if skinModel == selectedModel then
					tick:Show();
				else
					tick:Hide();
				end
			else
				lock:Show();
				tick:Hide();
			end

			if skinDef.Tag > 0 then
				tag:Show();
				if skinDef.Tag == 2 or skinDef.Tag > 8 then
					tagName:SetText("");
				else
					tagName2:SetText("");
				end
				if skinDef.Tag == 1 then
					tagName:SetText(GetS(3156));
				elseif skinDef.Tag == 2 then
					tagName2:SetText(GetS(3873));
				elseif skinDef.Tag == 3 then
					tagName:SetText(GetS(950));
				elseif skinDef.Tag == 4 then
					tagName:SetText(GetS(951));
				elseif skinDef.Tag == 5 then
					tagName:SetText(GetS(952));
				elseif skinDef.Tag == 6 then
					tagName:SetText(GetS(953));
				elseif skinDef.Tag == 7 then
					tagName:SetText(GetS(954));
				elseif skinDef.Tag == 8 then
					tagName:SetText(GetS(955));
				elseif skinDef.Tag == 9 then
					tagName2:SetText(GetS(956));
				elseif skinDef.Tag == 10 then
					tagName2:SetText(GetS(957));
				end
			else
				tag:Hide();
				tagName:SetText("");
				tagName2:SetText("");
			end

			--信息
			local name = getglobal("StoreFrameSkinName");
			local desc = getglobal("StoreFrameSkinDesc");
			local limitDesc = getglobal("StoreFrameSkinLimitDesc");
			local limitIcon = getglobal("StoreFrameSkinLimitIcon");
			local limitBkg1 = getglobal("StoreFrameSkinLimitBkg1");
			local limitBkg2 = getglobal("StoreFrameSkinLimitBkg2");
			local timeFont = getglobal("StoreFrameSkinTime")
			name:SetText(skinDef.Name);
			local scale = UIFrameMgr:GetScreenScaleY();
			local offsetX = name:GetTextExtentWidth(skinDef.Name)/scale + 3;
			timeFont:SetPoint("bottomleft", name:GetName(), "bottomleft", offsetX, 0);

			desc:SetText(skinDef.Desc, 143, 90, 54);
			SetSkinCost(1, skinDef);
			SetSkinCost(2, skinDef);
			SetSkinCost(3, skinDef);

			if skinDef.LimitEndTime > 0 and skinTime >= 0 then
				limitDesc:Show();
				limitIcon:Show();
				limitBkg1:Show();
				limitBkg2:Show();
			else
				limitDesc:Hide();
				limitIcon:Hide();
				limitBkg1:Hide();
				limitBkg2:Hide();
			end

			--EffectIcon
			SetSkinEffectIcon(skinDef);
			
			--使用按钮
			local useBtn		= getglobal("StoreFrameSkinUseBtn");
			local useName		= getglobal("StoreFrameSkinUseBtnName");
			local normal		= getglobal("StoreFrameSkinUseBtnNormal");
			local push		= getglobal("StoreFrameSkinUseBtnPushedBG");

			if skinTime > 0 or skinTime < 0 then
				useBtn:Show();
				local skinModel = AccountManager:getRoleSkinModel();
				if skinModel == selectedModel then
				--	normal:SetTexUV(800, 159, 128, 64);
				--	push:SetTexUV(800, 159, 128, 64);
					useName:SetText(GetS(3018));
				else
				--	normal:SetTexUV(440, 315, 176, 59);
				--	push:SetTexUV(440, 315, 176, 59);
					useName:SetText(GetS(186));
				end
			else
				useBtn:Hide();
			end
		else
			skinSelected:Hide();
		end
	else
		skinSelected:Hide();
	end	
	--右
	skinRight = getglobal("StoreFrameSkinRight");
	skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex+1);
	if skinDef ~= nil then
		skinRight:Show();
		local head = getglobal(skinRight:GetName().."Head");
		head:SetTexture("ui/roleicons/"..skinDef.Head..".png");
		local lock = getglobal(skinRight:GetName().."Lock");
		local tick = getglobal(skinRight:GetName().."Tick");
		local tag = getglobal(skinRight:GetName().."Tag");
		local tagName = getglobal(skinRight:GetName().."TagName");
		local tagName2 = getglobal(skinRight:GetName().."TagName2");
		local rightModel = t_CanShowSkinDef[CurSelectStoreSkinIndex+1].ID
		local skinTime = AccountManager:getAccountData():getSkinTime(rightModel);
		if skinTime > 0 or skinTime < 0 then
			lock:Hide();
			local skinModel = AccountManager:getRoleSkinModel();
			if skinModel == rightModel then
				tick:Show();
			else
				tick:Hide();
			end
		else
			lock:Show();
			tick:Hide();
		end

		if skinDef.Tag > 0 then
			tag:Show();
			if skinDef.Tag == 2 or skinDef.Tag > 8 then
				tagName:SetText("");
			else
				tagName2:SetText("");
			end
			if skinDef.Tag == 1 then
				tagName:SetText(GetS(3156));
			elseif skinDef.Tag == 2 then
				tagName2:SetText(GetS(3873));
			elseif skinDef.Tag == 3 then
				tagName:SetText(GetS(950));
			elseif skinDef.Tag == 4 then
				tagName:SetText(GetS(951));
			elseif skinDef.Tag == 5 then
				tagName:SetText(GetS(952));
			elseif skinDef.Tag == 6 then
				tagName:SetText(GetS(953));
			elseif skinDef.Tag == 7 then
				tagName:SetText(GetS(954));
			elseif skinDef.Tag == 8 then
				tagName:SetText(GetS(955));
			elseif skinDef.Tag == 9 then
				tagName2:SetText(GetS(956));
			elseif skinDef.Tag == 10 then
				tagName2:SetText(GetS(957));
			end
		else
			tag:Hide();
			tagName:SetText("");
			tagName2:SetText("");
		end
	else
		skinRight:Hide();
	end
end

function SetSkinEffectIcon(skinDef)
	local effectNum = 0;
	for i=1, 5 do
		local iconName, effectDesc = GetEffectInfo2SkinDef(skinDef, i);
		if iconName ~= nil and iconName ~= "" then
			effectNum = effectNum + 1;
			local icon = getglobal("StoreFrameSkinOpenTipsIcon"..effectNum);
			icon:SetTexture("ui/skineffecticons/"..iconName..".png");
		end
	end

	for i=1, 5 do
		local icon = getglobal("StoreFrameSkinOpenTipsIcon"..i);
		if i > effectNum then
			icon:Hide();
		else
			icon:Show();
		end
	end
end

function SetSkinCost(dayType, skinDef)
	local days = 0;
	local costType = 0;
	local cost = 0;
	local nameFont = nil;
	local icon = nil;
	local costRich = nil;
	local dayBtn = nil;
	local dayBtnNomal = nil;
	if dayType == 1 then
		costType = skinDef.MoneyType[0];
		cost = skinDef.Price[0];
		days = skinDef.UseDays[0];
		
		nameFont = getglobal("StoreFrameSkinBuyDay1BtnName");
		icon = getglobal("StoreFrameSkinBuyDay1BtnIcon");
		costRich = getglobal("StoreFrameSkinBuyDay1BtnCost");
		dayBtn = getglobal("StoreFrameSkinBuyDay1Btn");
		dayBtnNomal = getglobal("StoreFrameSkinBuyDay1BtnNormal");
	elseif dayType == 2 then
		costType = skinDef.MoneyType[1];
		cost = skinDef.Price[1];
		days = skinDef.UseDays[1];
		nameFont = getglobal("StoreFrameSkinBuyDay2BtnName");
		icon = getglobal("StoreFrameSkinBuyDay2BtnIcon");
		costRich = getglobal("StoreFrameSkinBuyDay2BtnCost");
		dayBtn = getglobal("StoreFrameSkinBuyDay2Btn");
		dayBtnNomal = getglobal("StoreFrameSkinBuyDay2BtnNormal");
	elseif dayType == 3 then
		costType = skinDef.MoneyType[2];
		cost = skinDef.Price[2];
		days = skinDef.UseDays[2];
		nameFont = getglobal("StoreFrameSkinBuyDay3BtnName");
		icon = getglobal("StoreFrameSkinBuyDay3BtnIcon");
		costRich = getglobal("StoreFrameSkinBuyDay3BtnCost");
		dayBtn = getglobal("StoreFrameSkinBuyDay3Btn");
		dayBtnNomal = getglobal("StoreFrameSkinBuyDay3BtnNormal");

		if (skinDef.ID == 1 and skinDef.Tag == 2) then
			getglobal("StoreFrameSkinBuyDay3BtnOriginal"):Show();
			getglobal("StoreFrameSkinBuyDay3BtnDelLine"):Show();
			getglobal("StoreFrameSkinBuyDay3BtnDiscount"):Show();
			getglobal("StoreFrameSkinBuyDay3BtnDiscount"):SetText(GetS(3523, "5"));
			local originalCost = math.ceil( cost/0.5 );
			if skinDef.ID == 10 then
				originalCost = math.ceil( cost/0.8 );
				getglobal("StoreFrameSkinBuyDay3BtnDiscount"):SetText(GetS(3523, "8"));
			end
			getglobal("StoreFrameSkinBuyDay3BtnOriginal"):SetText(GetS(3524)..originalCost)
		else
			getglobal("StoreFrameSkinBuyDay3BtnOriginal"):Hide();
			getglobal("StoreFrameSkinBuyDay3BtnDelLine"):Hide();
			getglobal("StoreFrameSkinBuyDay3BtnDiscount"):Hide();
		end
	end
	if icon ~= nil then
		if costType == 0 then		--迷你币
			icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			icon:SetTexUV("jyzw_icon_minibi");			
		elseif costType == 1 then	--好友值
		elseif costType == 4 then 	--迷你豆
			icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			icon:SetTexUV("jyzw_icon_minidou");			
		else				--道具
			SetItemIcon(icon, costType);
			local hasNum = 	AccountManager:getAccountData():getAccountItemNum(costType);
			cost = hasNum.."/"..cost;
		end

		costRich:SetText(cost, 255, 255, 255);	

		local name = "";
		if days < 0 then
			name = GetS(3117);
		else
			name = GetS(3598, days);
		end
		nameFont:SetText(name);	
	end
	if days == 0 then
		dayBtn:Hide();
	else
		dayBtn:Show();
	end

	if skinDef.LimitEndTime > 0 and (os.time() > skinDef.LimitEndTime or os.time() < skinDef.LimitBeginTime) then
		dayBtn:Disable();
		dayBtnNomal:SetGray(true);
	else
		local selectedModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
		local skinTime = AccountManager:getAccountData():getSkinTime(selectedModel);
		if skinTime >= 0 then
			dayBtn:Enable();
			dayBtnNomal:SetGray(false);
		else
			dayBtn:Disable();
			dayBtnNomal:SetGray(true);
		end
	end	
end

function StoreFrameSkinLeft_OnClick()
	StoreFrameSkinLeftBtn_OnClick();
end

function StoreFrameSkinRight_OnClick()
	StoreFrameSkinRightBtn_OnClick();
end

function StoreFrameSkinRightBtn_OnClick()
	local StoreFrameRoleView = getglobal("StoreFrameRoleView");
	local skinNum = #(t_CanShowSkinDef);

	if CurSelectStoreSkinIndex ~= skinNum then
		if CurSelectStoreSkinIndex == 1 then
			getglobal("StoreFrameSkinLeftBtn"):Show();
		end
		local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
		local player = UIActorBodyManager:getSkinBody(skinModel);
		player:detachUIModelView(StoreFrameRoleView);

		CurSelectStoreSkinIndex = CurSelectStoreSkinIndex + 1;
		UpdateStoreSkin(true);

		if CurSelectStoreSkinIndex == skinNum then
			getglobal("StoreFrameSkinRightBtn"):Hide();
		end
	end
end

function StoreFrameSkinLeftBtn_OnClick()
	local StoreFrameRoleView = getglobal("StoreFrameRoleView");
	local skinNum = #(t_CanShowSkinDef);

	if CurSelectStoreSkinIndex ~= 1 then
		if CurSelectStoreSkinIndex == skinNum then
			getglobal("StoreFrameSkinRightBtn"):Show();
		end
		local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
		local player = UIActorBodyManager:getSkinBody(skinModel);
		player:detachUIModelView(StoreFrameRoleView);

		CurSelectStoreSkinIndex = CurSelectStoreSkinIndex - 1;
		UpdateStoreSkin(true);

		if CurSelectStoreSkinIndex == 1 then
			getglobal("StoreFrameSkinLeftBtn"):Hide();
		end
	end
end

function StoreFrameSkinBuyDay1Btn_OnClick()
	local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
	local skinTime = AccountManager:getAccountData():getSkinTime(skinModel);
	if skinTime < 0 then
		ShowGameTips(GetS(3119), 3);
		return;
	end
	BuySkin(0);
end

function StoreFrameSkinBuyDay2Btn_OnClick()
	local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
	local skinTime = AccountManager:getAccountData():getSkinTime(skinModel);
	if skinTime < 0 then
		ShowGameTips(GetS(3119), 3);
		return;
	end
	BuySkin(1);
end

function StoreFrameSkinBuyDay3Btn_OnClick()
	local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
	local skinTime = AccountManager:getAccountData():getSkinTime(skinModel);
	if skinTime < 0 then
		ShowGameTips(GetS(3119), 3);
		return;
	end
	BuySkin(2);
end

function NotEnoughMiniCoinCharge(btnName, cost)
	if btnName == 'right' then
		if AccountManager:getAccountData():isPaying() then
			ShowGameTips(GetS(534), 3);
		else
			cost = tonumber(cost);
			local payId = tostring(GetPayCostId(cost));
			local miniDef = DefMgr:getMiniCoinDef(payId);
			if miniDef ~= nil then
				payMiniCoinNum = miniDef.Num;
				ChargeMiniCoins(miniDef.Name, cost, payId);
			end	
		end
	end
end

--购买皮肤
function BuySkin(type)
	local skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);
	local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
	if skinDef ~= nil then
		local needNum = skinDef.Price[type];
		local costType = skinDef.MoneyType[type];
		local costId = skinDef.ItemID[type];
		local days = skinDef.UseDays[type];

		local hasNum = 0;
		local tips = "";
		if type == 0 then
			tips = days..GetS(3118);	--天
		elseif type == 1 then
			tips = days..GetS(3118);	--天
		elseif type == 2 then
			tips = GetS(611);	--永久
		end

		if costType == 1 or costType == 3 or costType == 5 then			--道具,可用迷你币代替、只能道具、道具可用迷你豆代替
			hasNum = AccountManager:getAccountData():getAccountItemNum(costId);			
		elseif costType == 2 then		--只迷你币
			hasNum = AccountManager:getAccountData():getMiniCoin(); 
		elseif costType == 4 then 		--只迷你豆
			local state = CheckMiniBean(needNum);
			if state == 0 then
				getglobal("BeanConvertFrame"):Show();
				return;
			end
			hasNum = AccountManager:getAccountData():getMiniBean();
		end
		
		if hasNum >= needNum then
			local costName;
			if costType == 1 or costType == 3 or costType == 5 then			--道具
				local itemDef = DefMgr:getItemDef(costId);
				if itemDef == nil then return end
				costName = itemDef.Name;
				costId = itemDef.ID;
			elseif costType == 2 then		--只迷你币
				costName = GetS(74);
				costId = 10002;
			elseif costType == 4 then 		--只迷你豆
				costName = GetS(372);		
				costId = 10000;
			end
			local skinName = t_CanShowSkinDef[CurSelectStoreSkinIndex].Name.."("..tips..")";
			local text = GetS(3801, costName, needNum, skinName);
			StoreMsgBox(5, text, GetS(3802), -4, needNum, needNum, costId);
			getglobal("StoreMsgboxFrame"):SetClientUserData(0, type);
			getglobal("StoreMsgboxFrame"):SetClientString( "确认购买皮肤" );
		else
			--[[
			local result = g_uiroot:get('StoreMsgboxFrame'):StoreMsgBox(3, "test", GetS(609), costId, 2, 5);
			if costType == 1 then --道具,可用迷你币代替
			elseif costType == 5 then --道具可用迷你豆代替
			end
			]]
			if costType == 2 then 	--只迷你币
				local lackMiniNum = needNum - hasNum;
				local cost, buyNum = GetPayRealCost(lackMiniNum);
				local text = GetS(453, cost, buyNum);
				StoreMsgBox(6, text, GetS(456), -1, lackMiniNum, needNum, nil, NotEnoughMiniCoinCharge, cost);
			elseif costType == 3 then 	--只道具
				local lackMiniNum = needNum - hasNum;
				local text = skinDef.BuyTips;
				local boxType = 8;
				if skinDef.BuyTipsType == 2 then
					boxType = 9;
				end
				StoreMsgBox(boxType, text, GetS(609), costId, lackMiniNum, needNum);
				getglobal("StoreMsgboxFrame"):SetClientString( "道具不足前往家园获取" );
			elseif costType == 4 then --只迷你豆
				getglobal("BeanConvertFrame"):Show();
			end
		end
	end
end

function ConfirmBuySkin(type)
	local skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);
	if skinDef == nil then return end

	local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
	if AccountManager:getAccountData():notifyServerBuySkin(skinModel, type) == 0 then
		local costType = 0;
		local needNum = 0;
		local days = 0;
		local tips = "";
		if type == 0 then
			costType = skinDef.MoneyType[0];
			needNum = skinDef.Price[0];
			days = skinDef.UseDays[0];
			tips = days.."天";	--天
		elseif type == 1 then
			costType = skinDef.MoneyType[1];
			needNum = skinDef.Price[1];
			days = skinDef.UseDays[1];
			tips = days.."天";	--天
		elseif type == 2 then
			costType = skinDef.MoneyType[2];
			needNum = skinDef.Price[2];
			days = skinDef.UseDays[2];
			tips = "永久";	--永久
		end

		if t_LLIsUseNewStoreRoleFrame then
			--LLDO:新商城
		else
			UpdateStoreSkin(false);
		end

		SetBuyRoleSkinShowFrameInfo(days);

		local name = "购买"..t_CanShowSkinDef[CurSelectStoreSkinIndex].Name..tips;
		local name1 = "购买皮肤";
		local content1 = t_CanShowSkinDef[CurSelectStoreSkinIndex].Name..tips;
		local name2 = "购买消耗";
		if costType == 0 then
			ClientMgr:statisticsGamePurchaseMiniCoin(name, 1, needNum);	--统计消耗迷你币
			ClientMgr:statisticsGameEvent("StoreSkinEvent", name1, content1, name2, "迷你币");--统计皮肤购买事件
		elseif constType == 1 then
		else
			ClientMgr:statisticsGameEvent("StoreSkinEvent", name1, content1, name2, "道具");--统计皮肤购买事件
		end
	end
end

--使用皮肤
function StoreFrameSkinUseBtn_OnClick()
	local useName		= getglobal("StoreFrameSkinUseBtnName");
	local roleModel = AccountManager:getRoleModel();

	if string.find(useName:GetText(), GetS(3018)) then
		if AccountManager:useRoleSkinModel(0) then
			if ClientCurGame:isInGame() then
				local index = CurMainPlayer:composePlayerIndex(roleModel, AccountManager:getAccountData():getGenuisLv(roleModel), 0);
				CurMainPlayer:changePlayerModel(index);
			end
			ShowGameTips(GetS(614), 3);
			UpdateStoreSkin(false);
		end
	else
		local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
		local skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);
		--local model = skinModel * 256 + roleModel;
		if AccountManager:useRoleSkinModel(skinModel) then
			if ClientCurGame:isInGame() then
				local index = CurMainPlayer:composePlayerIndex(roleModel, AccountManager:getAccountData():getGenuisLv(roleModel), skinModel);
				CurMainPlayer:changePlayerModel(index);
			end
		
			ShowGameTips(GetS(615, skinDef.Name), 3);
			UpdateStoreSkin(false);
		else
			ShowGameTips(GetS(3865), 3);
		end
	end
end

function StoreFrameSkinOpenTips_OnClick()
	local skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);
	if skinDef ~= nil then
		UpdateSkinDetailTips(skinDef);	
	end
end
------------------------------StoreFrameRole--------------------------------------
function StoreFrameRole_OnLoad()
	this:setUpdateTime(0.05);

	local StoreFrameRoleView = getglobal("StoreFrameRoleView")

	StoreFrameRoleView:setCameraWidthFov(30);
	StoreFrameRoleView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	StoreFrameRoleView:setActorPosition(0, 0, -320);	
end

function StoreFrameRole_OnShow()
	CurSelectStoreRoleIndex = GetCurRoleIndex();

	local StoreFrameRoleLeftBtn = getglobal("StoreFrameRoleLeftBtn")
	if CurSelectStoreRoleIndex > 1 then
		StoreFrameRoleLeftBtn:Show();
	else
		StoreFrameRoleLeftBtn:Hide();
	end
	local StoreFrameRoleRightBtn = getglobal("StoreFrameRoleRightBtn")
	if CurSelectStoreRoleIndex < #(t_StorePlayerIndices) then
		StoreFrameRoleRightBtn:Show();
	else
		StoreFrameRoleRightBtn:Hide();
	end

--	getglobal("StoreFrameRoleView"):playEffect(1038, 0);
	UpdateStoreRole(true);
end

function GetCurRoleIndex()
	if PreFrameIsHomechest == true then
		for i=1, #(t_StorePlayerIndices) do
			if t_StorePlayerIndices[i] == CurrRewardID then
				return i;
			end
	 	end
		return 1;
	else
		for i=1, #(t_StorePlayerIndices) do
			if t_StorePlayerIndices[i] == AccountManager:getRoleModel() then
				return i;
			end
	 	end
		return 1;
	end
end

function StoreFrameRole_OnHide()
	local StoreFrameRoleView = getglobal("StoreFrameRoleView")
	StoreFrameRoleView:setActorScale(1.0, 1.0, 1.0);
	getglobal("UnlockRoleShowFrame"):Hide();
	DetachAllRoleModel();
	UIActorBodyManager:releaseActorBody();
end

function DetachAllRoleModel()
	local StoreFrameRoleView = getglobal("StoreFrameRoleView")

	StoreFrameRoleView:stopEffect(1038, 0);
	for i=1, #(t_StorePlayerIndices) do
		local player = UIActorBodyManager:getRoleBody(t_StorePlayerIndices[i]-1);		
		player:detachUIModelView(StoreFrameRoleView);
	end	

end

function UpdateStoreRole(IsFrist)
	local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];

	local genuisLv = AccountManager:getAccountData():getGenuisLv(model);
	local roleDef = DefMgr:getRoleDef(model, genuisLv);
	if genuisLv == -1 then
		roleDef = DefMgr:getRoleDef(model, 0);
	end

	local player = UIActorBodyManager:getRoleBody(model-1);
	local StoreFrameRoleView = getglobal("StoreFrameRoleView")



	player:attachUIModelView(StoreFrameRoleView, 0, false);
	player:setScale(1.2);--StoreFrameRoleView:setActorScale(1.2, 1.2, 1.2);
	StoreFrameRoleView:playEffect(1038, 0);
	if IsFrist then
		StoreFrameRoleView:playActorAnim(100108, 0);
		PlayAnimTime = 10;
	else
		StoreFrameRoleView:playActorAnim(100100, 0);
	end	

	local selectedHead 	= getglobal("StoreFrameRoleSelectedHead");	
	selectedHead:SetTexture("ui/roleicons/"..model..".png");

	if roleDef ~= nil then
		local roleName		= getglobal("StoreFrameRoleName");
		local genius		= getglobal("StoreFrameRoleGenius");
		local geniusUp		= getglobal("StoreFrameRoleGeniusUp");
		local desc		= getglobal("StoreFrameRoleDesc");

		roleName:SetText(roleDef.Name);
		
		local text = "";

		SetBUABtnState(genuisLv, roleDef);
		local StoreFrameRoleSelectedLock = getglobal("StoreFrameRoleSelectedLock")
		if genuisLv <= 0 then
			if genuisLv < 0 then
				StoreFrameRoleSelectedLock:Show();
			else
				StoreFrameRoleSelectedLock:Hide();
			end
			text = GetS(616).."，"..roleDef.GeniusName.."：#c878787"..roleDef.GeniusDesc.."#n";
		else
			StoreFrameRoleSelectedLock:Hide();		
			text = roleDef.GeniusName.."："..roleDef.GeniusDesc;
		end

		local StoreFrameRoleSelectedTick = getglobal("StoreFrameRoleSelectedTick")
		if AccountManager:getRoleModel() == model then
			StoreFrameRoleSelectedTick:Show();
		else
			StoreFrameRoleSelectedTick:Hide();
		end

		genius:SetText(text, 221, 88, 19);
		local lines = genius:GetTextLines()+1;

		if roleDef.GeniusLvDesc and roleDef.GeniusLvDesc ~= "" then 
			text = "#cffc700"..GetS(617).."：#n"..roleDef.GeniusLvDesc;
			geniusUp:SetText(text, 221, 88, 19);
			geniusUp:SetPoint("topleft", genius:GetName(), "topleft", 0, lines*31);
			geniusUp:Show();
		end

		desc:SetText(roleDef.Desc, 143, 90, 54);
		if geniusUp:IsShown() then
			lines = lines + 1;
		end
		desc:SetPoint("topleft", genius:GetName(), "topleft", 0, lines*31);				
	end

	--左边角色
	local roleLeft 		= getglobal("StoreFrameRoleLeft");
	model = t_StorePlayerIndices[CurSelectStoreRoleIndex-1];
	if model then
		roleDef = DefMgr:getRoleDef(model, 0);
		if roleDef ~= nil then
			roleLeft:Show();
			local leftHead = getglobal("StoreFrameRoleLeftHead");
			leftHead:SetTexture("ui/roleicons/"..model..".png");
			local StoreFrameRoleLeftLock = getglobal("StoreFrameRoleLeftLock")
			local genuisLv = AccountManager:getAccountData():getGenuisLv(model);
			if genuisLv < 0 then 
				StoreFrameRoleLeftLock:Show();
			else
				StoreFrameRoleLeftLock:Hide();
			end

			local StoreFrameRoleLeftTick = getglobal("StoreFrameRoleLeftTick")
			if AccountManager:getRoleModel() == model then
				StoreFrameRoleLeftTick:Show();
			else
				StoreFrameRoleLeftTick:Hide();
			end

			local nextLvDef = DefMgr:getRoleDef(model, genuisLv+1);
			if nextLvDef ~= nil then
				local hasNum;
				local needNum;
				if nextLvDef.ULConsumeType == 1 or nextLvDef.ULConsumeType == 3 then		  	--道具	
					hasNum = AccountManager:getAccountData():getAccountItemNum(nextLvDef.ULConsumeID);
					needNum = nextLvDef.ULConsumeValue;
				elseif nextLvDef.ULConsumeType  == 2 then		--迷你币	
					hasNum = AccountManager:getAccountData():getAccountItemNum(nextLvDef.ULConsumeID);
					needNum = nextLvDef.ULConsumeValue;
				end
				if hasNum >= needNum then
					--特效走起
				else
					--特效关闭
				end
			else
				--特效关闭
			end
		else
			roleLeft:Hide();
		end
	else
		roleLeft:Hide();
	end

	--右边角色
	local roleRight 	= getglobal("StoreFrameRoleRight");
	model = t_StorePlayerIndices[CurSelectStoreRoleIndex+1];
	if model then
		roleDef = DefMgr:getRoleDef(model, 0);
		if roleDef ~= nil then
			roleRight:Show();
			local rightHead = getglobal("StoreFrameRoleRightHead");
			rightHead:SetTexture("ui/roleicons/"..model..".png");
			local StoreFrameRoleRightLock = getglobal("StoreFrameRoleRightLock")
			local genuisLv = AccountManager:getAccountData():getGenuisLv(model);
			if genuisLv < 0 then 
				StoreFrameRoleRightLock:Show();
			else
				StoreFrameRoleRightLock:Hide();
			end

			local StoreFrameRoleRightTick = getglobal("StoreFrameRoleRightTick")
			if AccountManager:getRoleModel() == model then
				StoreFrameRoleRightTick:Show();
			else
				StoreFrameRoleRightTick:Hide();
			end

			local nextLvDef = DefMgr:getRoleDef(model, genuisLv+1);
			if nextLvDef ~= nil then
				local hasNum;
				local needNum;
				if nextLvDef.ULConsumeType == 1 or nextLvDef.ULConsumeType == 3 then		  	--道具	
					hasNum = AccountManager:getAccountData():getAccountItemNum(nextLvDef.ULConsumeID);
					needNum = nextLvDef.ULConsumeValue;
				elseif nextLvDef.ULConsumeType  == 2 then		--迷你币	
					hasNum = AccountManager:getAccountData():getAccountItemNum(nextLvDef.ULConsumeID);
					needNum = nextLvDef.ULConsumeValue;
				end
				--[[
				if hasNum >= needNum then
					--特效走起
				else
					--特效关闭
				end
				]]
			else
				--特效关闭
			end
		else
			roleRight:Hide();
		end
	else
		roleRight:Hide();
	end
end

--BuyBtn UseBtn ActivateBtn的状态
local UseBtnBlink = 0;
local NeedBlink = false;
function SetBUABtnState(level, roleDef)
	local buyBtn		= getglobal("StoreFrameRoleBuyBtn");
	local buyIcon		= getglobal("StoreFrameRoleBuyBtnIcon");
	local cost		= getglobal("StoreFrameRoleBuyBtnCost");

	local activateBtn	= getglobal("StoreFrameRoleActivateBtn");
	local activateIcon	= getglobal("StoreFrameRoleActivateBtnIcon");
	local activateCost	= getglobal("StoreFrameRoleActivateBtnCost");
	local activateName	= getglobal("StoreFrameRoleActivateBtnName");

	local useBtn		= getglobal("StoreFrameRoleUseBtn");
	local useName		= getglobal("StoreFrameRoleUseBtnName");
	local normal		= getglobal("StoreFrameRoleUseBtnNormal");
	if level < 0 then	--未解锁
		buyBtn:Show();
		useBtn:Hide();
		UseBtnBlink = 0;
		activateBtn:Hide();
		if roleDef.ULConsumeType == 1 or roleDef.ULConsumeType == 3 then		--道具
			SetItemIcon(buyIcon, roleDef.ULConsumeID);
		--	buyIcon:SetSize(48, 48);
			local hasNum = AccountManager:getAccountData():getAccountItemNum(roleDef.ULConsumeID);
			local needNum = roleDef.ULConsumeValue;
			
			if hasNum >= needNum then
				cost:SetText(hasNum.."/"..needNum, 255, 255, 255)
			else
				cost:SetText(hasNum.."/"..needNum, 255, 255, 255);
			end
		elseif roleDef.ULConsumeType  == 2 then		--迷你币
			buyIcon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			buyIcon:SetTexUV("jyzw_icon_minibi");
		
			cost:SetText(roleDef.ULConsumeValue);
			cost:SetTextColor(255, 246, 0);
		end
		
	else
		buyBtn:Hide();
		
		local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
		local nextLvDef = DefMgr:getRoleDef(model, level+1);
		if nextLvDef then
			activateBtn:Show();
			local hasNum;
			local needNum;
			if nextLvDef.ULConsumeType == 1 or nextLvDef.ULConsumeType == 3 then		  	--道具	
				hasNum = AccountManager:getAccountData():getAccountItemNum(nextLvDef.ULConsumeID);
				needNum = nextLvDef.ULConsumeValue;
				SetItemIcon(activateIcon, nextLvDef.ULConsumeID);
			elseif nextLvDef.ULConsumeType  == 2 then		--迷你币	
				hasNum = AccountManager:getAccountData():getAccountItemNum(nextLvDef.ULConsumeID);
				needNum = nextLvDef.ULConsumeValue;
				activateIcon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
				activateIcon:SetTexUV("jyzw_icon_minibi");
			end
			if hasNum >= needNum then							
				activateCost:SetText(hasNum.."/"..needNum, 255, 255, 255);	
			else
				activateCost:SetText(hasNum.."/"..needNum, 255, 255, 255);
			end
			if level == 0 then
				activateName:SetText(GetS(618));
			else
				activateName:SetText(GetS(619));
			end
		else
			activateBtn:Hide();
		end

		useBtn:Show();
		if NeedBlink then
			UseBtnBlink = 6;
			NeedBlink = false;
		end
		local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
		if AccountManager:getRoleModel() == model then	--当前选的就是这个角色
			normal:SetGray(true);
			useBtn:Disable();
			useName:SetText(GetS(620));
		else
			normal:SetGray(false);
			useBtn:Enable();
			useName:SetText(GetS(186));
		end
	end
end

--更新箭头
local changeSpeed = 2;
local changeOffset = changeSpeed
local curOffset = 0;
function StoreFrameRole_OnUpdate()
	curOffset = curOffset + changeOffset;
	if curOffset > 15 then
		curOffset = 15;
		changeOffset = -changeSpeed*0.5;
	elseif curOffset <= 0 then
		curOffset = 0;
		changeOffset = changeSpeed;
	end

	if getglobal("StoreFrameRoleLeftBtn"):IsShown() then
		getglobal("StoreFrameRoleLeftBtnNormal"):SetPoint("left", "StoreFrameRoleLeftBtn", "left", -(curOffset), 0);
	end
	if getglobal("StoreFrameRoleRightBtn"):IsShown() then
		getglobal("StoreFrameRoleRightBtnNormal"):SetPoint("left", "StoreFrameRoleRightBtn", "left", curOffset, 0);
	end

	local useBtn = getglobal("StoreFrameRoleUseBtn");
	if UseBtnBlink > 0 then
		if useBtn:IsShown() then
			useBtn:Hide();
		else
			useBtn:Show();
		end
		UseBtnBlink = UseBtnBlink - 1;
		if UseBtnBlink <= 0 then
			useBtn:Show();
		end
	end

	PlayAnimTime = PlayAnimTime - arg1;
	if PlayAnimTime < 0 then
		getglobal("StoreFrameRoleView"):playActorAnim(100108, 0);
		PlayAnimTime = 10;
	end
end

--[[
function ScrollBar_OnMouseUp()
	DebugString("scrollBarTest11111111111111111111111111111");
end
]]

function StoreFrameRoleLeft_OnClick()
	StoreFrameRoleLeftBtn_OnClick();
end

function StoreFrameRoleRight_OnClick()
	StoreFrameRoleRightBtn_OnClick();
end

function StoreFrameRoleRightBtn_OnClick()
	local StoreFrameRoleView = getglobal("StoreFrameRoleView");

	if CurSelectStoreRoleIndex ~= #(t_StorePlayerIndices) then
		if CurSelectStoreRoleIndex ==  1 then
			getglobal("StoreFrameRoleLeftBtn"):Show();
		end
		local player = UIActorBodyManager:getRoleBody(t_StorePlayerIndices[CurSelectStoreRoleIndex]-1);
		player:detachUIModelView(StoreFrameRoleView);

		CurSelectStoreRoleIndex = CurSelectStoreRoleIndex + 1;
		NeedBlink = true;
		UpdateStoreRole(true);

		if CurSelectStoreRoleIndex == #(t_StorePlayerIndices) then
			getglobal("StoreFrameRoleRightBtn"):Hide();
		end
	end
end

function StoreFrameRoleLeftBtn_OnClick()
	if CurSelectStoreRoleIndex ~= 1 then
		if CurSelectStoreRoleIndex ==  #(t_StorePlayerIndices) then
			getglobal("StoreFrameRoleRightBtn"):Show();
		end
		local player = UIActorBodyManager:getRoleBody(t_StorePlayerIndices[CurSelectStoreRoleIndex]-1);
		player:detachUIModelView(getglobal("StoreFrameRoleView"));

		CurSelectStoreRoleIndex = CurSelectStoreRoleIndex - 1;
		NeedBlink = true;
		UpdateStoreRole(true);

		if CurSelectStoreRoleIndex == 1 then
			getglobal("StoreFrameRoleLeftBtn"):Hide();
		end
	end
end

--升级
function StoreFrameRoleActivate_OnClick()
	if CurSelectStoreRoleIndex > 0 and CurSelectStoreRoleIndex <= #(t_StorePlayerIndices) then
		local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
		local genuisLv = AccountManager:getAccountData():getGenuisLv(model);

		local nextLvDef = DefMgr:getRoleDef(model, genuisLv+1);
		if nextLvDef ~= nil then
			local needNum = nextLvDef.ULConsumeValue;

			if nextLvDef.ULConsumeType == 1 or nextLvDef.ULConsumeType == 3 then		--道具
				local hasNum = AccountManager:getAccountData():getAccountItemNum(nextLvDef.ULConsumeID);
				
				if hasNum >= needNum then
					local itemDef = DefMgr:getItemDef(nextLvDef.ULConsumeID);
					if itemDef ~= nil then
						local roleName = nextLvDef.Name..nextLvDef.GeniusLv.."级天赋";
						local text = GetS(3803, itemDef.Name, needNum, roleName);					
						StoreMsgBox(5, text, GetS(3804), -4, needNum, needNum, nextLvDef.ULConsumeID);
						getglobal("StoreMsgboxFrame"):SetClientString( "确认升级天赋" );
					end			
				elseif nextLvDef.ULConsumeType == 1 then --迷你币可替换
					--道具不足
					local itemDef = DefMgr:getItemDef(nextLvDef.ULConsumeID);
					if itemDef ~= nil then
						local lackNum = (needNum-hasNum)*nextLvDef.Ratio;
						local lackItemNum = (needNum-hasNum);
						local text = GetS(621, itemDef.Name, lackItemNum);
						local type = 3;
						if genuisLv > 0 then
							text = GetS(622, itemDef.Name, lackItemNum);
							type = 4;
						end
						StoreMsgBox(type, text, GetS(609), nextLvDef.ULConsumeID, lackNum, needNum);
						getglobal("StoreMsgboxFrame"):SetClientString( "道具不足升级角色天赋" );
						
					end
				else
					local itemDef = DefMgr:getItemDef(nextLvDef.ULConsumeID);
					
					if itemDef ~= nil then
						local lackNum = (needNum-hasNum)*nextLvDef.Ratio;
						local text = nextLvDef.BuyTips;
						local type = 8;
						if nextLvDef.BuyTipsType == 2 then
							type = 9;
						end
						StoreMsgBox(type, text, GetS(609), nextLvDef.ULConsumeID, lackNum, needNum);
						getglobal("StoreMsgboxFrame"):SetClientString( "道具不足前往家园获取" );
					end
				end
			elseif nextLvDef.ULConsumeType  == 2 then		--迷你币
				local hasNum = AccountManager:getAccountData():getMiniCoin();
				if hasNum >= needNum then
					Log("7777!!!");
					local roleName = nextLvDef.Name..nextLvDef.GeniusLv.."级天赋";
					local text = GetS(3803, GetS(74), needNum, roleName);					
					StoreMsgBox(5, text, GetS(3804), -4, needNum, needNum, 10002);
					getglobal("StoreMsgboxFrame"):SetClientString( "确认升级天赋" );
				else
					--迷你币不足
					Log("8888!!!");
					local lackNum = needNum - hasNum;
					local text = GetS(3597, lackNum);
					StoreMsgBox(1, text, GetS(456), -1, lackNum, needNum);
					getglobal("StoreMsgboxFrame"):SetClientString( "迷你币不足" );
				end
			end	
		end
	end
end

function ConfirmUpGenuisLv()
	Log("ConfirmUpGenuisLv:");
	if CurSelectStoreRoleIndex <= 0 or CurSelectStoreRoleIndex > #(t_StorePlayerIndices) then return end

	local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
	local genuisLv = AccountManager:getAccountData():getGenuisLv(model);	
	local nextLvDef = DefMgr:getRoleDef(model, genuisLv+1);
	if nextLvDef ~= nil then
		Log("111");
		if AccountManager:getAccountData():notifyServerUnlockRole(model, genuisLv+1) == 0 then
			Log("222");
			
			if t_LLIsUseNewStoreRoleFrame then
				--LLDO:新商城, 道具激活特长
			else
				UpdateStoreRole(false);
			end

			if genuisLv == 0 then
				Log("333");
				SetUnlockRoleShowFremInfo(2);
			else
				Log("444");
				SetUnlockRoleShowFremInfo(3);
			end
			getglobal("UnlockRoleShowFrame"):Show();

			local costName = "道具";
			if nextLvDef.ULConsumeType  == 2 then	--迷你币
				--统计消耗迷你币
				local needNum = nextLvDef.ULConsumeValue;
				local name = "激活"..nextLvDef.Name..nextLvDef.GeniusLv.."级天赋";
				ClientMgr:statisticsGamePurchaseMiniCoin(name, 1, needNum);

				costName = "迷你币";
			end
			--统计角色激活天赋事件
			local content1 = nextLvDef.Name..nextLvDef.GeniusLv.."级天赋";
			ClientMgr:statisticsGameEvent("StoreRoleEvent", "激活天赋", content1, "激活消耗", costName);
		end
	end
end

function MiniCoinReplaceUpgradeGenuisLv()
	Log("MiniCoinReplaceUpgradeGenuisLv:");
	local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
	local genuisLv = AccountManager:getAccountData():getGenuisLv(model);
	local roleDef = DefMgr:getRoleDef(model, genuisLv+1);
	if roleDef  ~= nil then
		local hasNum = AccountManager:getAccountData():getAccountItemNum(roleDef.ULConsumeID);
		local needNum = roleDef.ULConsumeValue;
		local lackMiniNum = (needNum-hasNum)*roleDef.Ratio;
		if lackMiniNum <= AccountManager:getAccountData():getMiniCoin() then
			local getGenuisLv = AccountManager:getAccountData():getGenuisLv(model);
		
			if AccountManager:getAccountData():notifyServerUnlockRole(model, getGenuisLv+1) ~= 0 then
				--ShowGameTips(GetS(282), 3);
			else
				if t_LLIsUseNewStoreRoleFrame then
					--LLDO:新商城, 迷你币替换激活特长...
					Log("UpgradeGenuisLv, t_LLIsUseNewStoreRoleFrame == true.");
				else
					UpdateStoreRole(false);
				end

				if getGenuisLv == 0 then
					SetUnlockRoleShowFremInfo(2);
				else
					SetUnlockRoleShowFremInfo(3);
				end

				getglobal("UnlockRoleShowFrame"):Show();
				--统计消耗迷你币
				local name = "激活"..roleDef.Name..roleDef.GeniusLv.."级天赋";
				ClientMgr:statisticsGamePurchaseMiniCoin(name, 1, lackMiniNum);
				--统计角色激活天赋事件
				local content1 = roleDef.Name..roleDef.GeniusLv.."级天赋";
				ClientMgr:statisticsGameEvent("StoreRoleEvent", "激活天赋", content1, "激活消耗", "道具加迷你币");
			end			
		else
			local lackNum = lackMiniNum - AccountManager:getAccountData():getMiniCoin();
			local text = GetS(3597, lackNum);
			StoreMsgBox(1, text, GetS(456), -1, lackNum, lackMiniNum);
			getglobal("StoreMsgboxFrame"):SetClientString( "迷你币不足" );
			
		end
	end
end

--解锁
function StoreFrameRoleBuyBtn_OnClick()
	Log("StoreFrameRoleBuyBtn_OnClick:");
	local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
	
	local roleDef = DefMgr:getRoleDef(model, 0);
	if roleDef  ~= nil then
		if roleDef.ULConsumeType == 1 or roleDef.ULConsumeType == 3 then		--道具
			local hasNum = AccountManager:getAccountData():getAccountItemNum(roleDef.ULConsumeID);
			local needNum = roleDef.ULConsumeValue;
			if hasNum >= needNum then
				Log("1111!!!");
				local itemDef = DefMgr:getItemDef(roleDef.ULConsumeID);
				if itemDef ~= nil then
					local text = GetS(3801, itemDef.Name, needNum, roleDef.Name);					
					StoreMsgBox(5, text, GetS(3802), -4, needNum, needNum, roleDef.ULConsumeID);
					getglobal("StoreMsgboxFrame"):SetClientString( "确认解锁角色" );
				end			
			elseif roleDef.ULConsumeType == 1 then	--迷你币可替换
				Log("2222!!!");
				local itemDef = DefMgr:getItemDef(roleDef.ULConsumeID);
				if itemDef ~= nil then
					local lackNum = (needNum-hasNum)*roleDef.Ratio;
					local lackItemNum = (needNum-hasNum);
					local text = GetS(625, itemDef.Name, lackItemNum);
					StoreMsgBox(2, text, GetS(609).."：", roleDef.ULConsumeID, lackNum, needNum);
					getglobal("StoreMsgboxFrame"):SetClientString( "道具不足解锁角色" );	
				end

			else
				Log("3333!!!");
				local itemDef = DefMgr:getItemDef(roleDef.ULConsumeID);	
				if itemDef ~= nil then
					local lackNum = (needNum-hasNum)*roleDef.Ratio;
					local text = roleDef.BuyTips;
					local type = 8;
					if roleDef.BuyTipsType == 2 then
						type = 9;
					end
					StoreMsgBox(type, text, GetS(609), roleDef.ULConsumeID, lackNum, needNum);
					getglobal("StoreMsgboxFrame"):SetClientString( "道具不足前往家园获取" );
				end
			end
		elseif roleDef.ULConsumeType  == 2 then		--迷你币
			Log("4444!!!");
			local hasNum = AccountManager:getAccountData():getMiniCoin();
			local needNum = roleDef.ULConsumeValue;
			if hasNum >= needNum then
				Log("5555!!!");
				local text = GetS(3801, GetS(74), needNum, roleDef.Name);					
				StoreMsgBox(5, text, GetS(3802), -4, needNum, needNum, roleDef.ULConsumeID);
				getglobal("StoreMsgboxFrame"):SetClientString( "确认解锁角色" );				
			else
				Log("6666!!!");
				local itemDef = DefMgr:getItemDef(roleDef.ULConsumeID);
				if itemDef ~= nil then
					local lackNum = needNum - hasNum;
					----------StringBuilder-----
					local text = GetS(3597, lackNum);
					StoreMsgBox(1, text, GetS(456), -1, lackNum, needNum);
					getglobal("StoreMsgboxFrame"):SetClientString( "迷你币不足" );	
				end
			end
		end		
	end
end

function ConfirmUnlockRole()
	if CurSelectStoreRoleIndex <= 0 or CurSelectStoreRoleIndex > #(t_StorePlayerIndices) then return end

	local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
	local roleDef = DefMgr:getRoleDef(model, 0);

	if roleDef ~= nil then
		if AccountManager:getAccountData():notifyServerUnlockRole(model) == 0 then
			if t_LLIsUseNewStoreRoleFrame then
				--LLDO:新的, 解锁角色成功, 刷新界面
				NewStoreFrame_SelectRoleHandle(CurSelectStoreRoleIndex);
				SetUnlockRoleShowFremInfo(1);
			else
				UpdateStoreRole(false);
				SetUnlockRoleShowFremInfo(1);
				getglobal("UnlockRoleShowFrame"):Show();
			end
			if roleDef.ULConsumeType  == 2 then		--迷你币
				--统计消耗迷你币
				local needNum = roleDef.ULConsumeValue;
				local name = "解锁"..roleDef.Name;
				ClientMgr:statisticsGamePurchaseMiniCoin(name, 1, needNum);
			end
			--统计角色解锁事件
			ClientMgr:statisticsGameEvent("StoreRoleEvent", "解锁角色", roleDef.Name, "解锁消耗", "道具");
		end
	end
end

function MiniCoinReplaceUnlockRole()
	Log("MiniCoinReplaceUnlockRole:");
	local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
	local roleDef = DefMgr:getRoleDef(model, 0);
	if roleDef  ~= nil then
		local hasNum = AccountManager:getAccountData():getAccountItemNum(roleDef.ULConsumeID);
		local needNum = roleDef.ULConsumeValue;
		local lackMiniNum = (needNum-hasNum)*roleDef.Ratio;
		if lackMiniNum <= AccountManager:getAccountData():getMiniCoin() then
			Log("1111!!!!");
			if AccountManager:getAccountData():notifyServerUnlockRole(model) ~= 0 then
				Log("2222!!!!");
				--ShowGameTips(GetS(282), 3);
			else
				Log("3333!!!!");
				if t_LLIsUseNewStoreRoleFrame then
					--LLDO:新的, 解锁角色成功, 刷新界面, 道具不足, 迷你币替换.
					Log("MiniCoinReplaceUnlockRole: t_LLIsUseNewStoreRoleFrame, true");
					NewStoreFrame_SelectRoleHandle(CurSelectStoreRoleIndex);
					SetUnlockRoleShowFremInfo(1);
				else
					Log("MiniCoinReplaceUnlockRole: t_LLIsUseNewStoreRoleFrame, false");
					UpdateStoreRole(false);
					SetUnlockRoleShowFremInfo(1);
					getglobal("UnlockRoleShowFrame"):Show();
				end

				--统计消耗迷你币
				local name = "解锁"..roleDef.Name;
				ClientMgr:statisticsGamePurchaseMiniCoin(name, 1, lackMiniNum);
				--统计角色解锁事件
				ClientMgr:statisticsGameEvent("StoreRoleEvent", "解锁角色", roleDef.Name, "解锁消耗", "道具加迷你币");
			end	
		else
			Log("4444!!!!");
			local lackNum = lackMiniNum - AccountManager:getAccountData():getMiniCoin();
			local text = GetS(3597, lackNum);
			StoreMsgBox(1, text, GetS(456), -1, lackNum, lackMiniNum);
			getglobal("StoreMsgboxFrame"):SetClientString( "迷你币不足" );
		end
	end
end

--使用
function StoreFrameRoleUseBtn_OnClick()
	local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
	
	if AccountManager:useRoleModel(model) then
		if ClientCurGame:isInGame() and AccountManager:getRoleSkinModel() == 0 then
			local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), AccountManager:getRoleSkinModel());
			CurMainPlayer:changePlayerModel(index);
		end

		local geniusLv = AccountManager:getAccountData():getGenuisLv(model);
		local roleDef = DefMgr:getRoleDef(model, geniusLv);
		
		if geniusLv > 0 then
			ShowGameTips(GetS(3599, roleDef.Name, roleDef.GeniusName), 3);
		else
			ShowGameTips(GetS(615, roleDef.Name), 3);
		end
	else
		ShowGameTips(GetS(3865), 3);
	end
	UpdateStoreRole(false);
end

--打开详细的tips
function StoreFrameRoleOpenTips_OnClick()
	local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
	UpdateRoleDetailTips(model);
end

------------------------------------------------------------------------------------------------------------------------------
function StoreItem_OnClick()
	local index = this:GetClientUserData(0);
	if index == 0 then return end;

--	SetStoreItemState(this:GetClientID());	
	if SelectStoreType == 4 then		
		UpdateBuyItemFrame(index);
		getglobal("BuyItemFrame"):Show();		
	elseif SelectStoreType == 6 then
		local redTag = getglobal(this:GetName().."RedTag");
		UpdateExtractItemFrame(index, redTag);
		getglobal("ExtractPropFrame"):Show();	
	end
end
local chargeIndex = 0;

function MiniCoinItemBuyBtn_OnClick()
	local index = this:GetParentFrame():GetClientUserData(0);
	if index == 0 then return end;

	BuyMiniCoin(index);
end

function MiniCoinItem_OnClick()
	local index = this:GetClientUserData(0);
	if index == 0 then return end;
	chargeIndex = index;
	if SelectStoreType == 4 then
		--道具
		UpdateBuyItemFrame(index);
		getglobal("BuyItemFrame"):Show();
	elseif SelectStoreType == 5 then
		--迷你币
		if ClientMgr.getApiId() == 5 then return end

		if  index > 0 then
			BuyMiniCoin(index);
		end
	elseif SelectStoreType == 6 then
		--仓库
		UpdateExtractItemFrame(index);
		getglobal("ExtractPropFrame"):Show();
	end
end
---------------------------------StoreFrameProp-----------------------------------
local Page_Prop_Max_Num = 50;
local t_PropList = {};

function StoreFrameProp_OnLoad()
	for i=1, Page_Prop_Max_Num/2 do
		for j=1, 2 do
			local prop = getglobal("PropItem"..(i-1)*2+j);
			prop:SetPoint("topleft", "PropBoxPlane", "topleft", (j-1)*493, (i-1)*133);
		end
	end	
end

function StoreFrameProp_OnShow()
	if #(t_PropList) == 0 then
		LoadPropList();
	end
	getglobal("PropBox"):resetOffsetPos();
	AdjustStorePropItem();
	UpdateStoreProp();
	getglobal("StoreFramePropDescTips"):SetText(GetS(128));		

	local apiId = ClientMgr:getApiId();
	if apiId==47 or apiId==101 then  --qq大厅渠道，续费蓝钻按钮
		getglobal("StoreFramePropChargeVipBtn"):Show();
		getglobal("StoreFramePropChargeVipBtnNormal"):SetTexUV("gztq_xflz");
		getglobal("StoreFramePropChargeVipBtnPushedBG"):SetTexUV("gztq_xflz");
	elseif apiId==109 then  --qq空间渠道，续费黄钻按钮
		getglobal("StoreFramePropChargeVipBtn"):Show();
		getglobal("StoreFramePropChargeVipBtnNormal"):SetTexUV("gztq_xfhz");
		getglobal("StoreFramePropChargeVipBtnPushedBG"):SetTexUV("gztq_xfhz");
	else
		getglobal("StoreFramePropChargeVipBtn"):Hide();
	end
end

function StoreFrameProp_OnHide()
	DisCheckAllPropItem();
	getglobal("BuyItemFrame"):Hide();
end

function StoreFramePropBuyLab_OnClick()
	if getglobal("StoreFramePropBuyLabNormal"):IsShown() then
		getglobal("StoreFramePropBuyLabNormal"):Hide();
		getglobal("StoreFramePropBuyLabCheck"):Show();
		getglobal("StoreFramePropStashLabCheck"):Hide();
		getglobal("StoreFramePropStashLabNormal"):Show();
		getglobal("StoreFramePropStashLabName"):SetTextColor(96, 96, 96);	
		getglobal("StoreFramePropBuyLabName"):SetTextColor(185, 255, 0);

		DisCheckAllPropItem();
		LoadPropList();
		AdjustStorePropItem();
		UpdateStoreProp();

		getglobal("StoreFramePropDescTips"):SetText(GetS(128));		
	end
end

function StoreFramePropStashLab_OnClick()
	if getglobal("StoreFramePropStashLabNormal"):IsShown() then
		getglobal("StoreFramePropBuyLabCheck"):Hide();
		getglobal("StoreFramePropBuyLabNormal"):Show();		
		getglobal("StoreFramePropStashLabNormal"):Hide();
		getglobal("StoreFramePropStashLabCheck"):Show();
		getglobal("StoreFramePropBuyLabName"):SetTextColor(96, 96, 96);
		getglobal("StoreFramePropStashLabName"):SetTextColor(185, 255, 0);

		DisCheckAllPropItem();
		StashFrameShow();
		if ClientCurGame:isInGame() then
			getglobal("StoreFramePropDescTips"):SetText(GetS(129));
		else
			getglobal("StoreFramePropDescTips"):SetText("");
		end
	end

end

function LoadPropList()
	t_PropList = {};
	local num = DefMgr:getStorePropNum();
	for i=1, num do
		local propDef = DefMgr:getStorePropByIndex(i-1);
		local alreadyNum = AccountManager:getAccountData():getAlreadyBuyNum(propDef.PurchaseLimitID);
		if propDef and (propDef.PurchaseLimitID <= 0 or alreadyNum < propDef.BuyNum) then
			table.insert(t_PropList, propDef);
		end
	end
	UpdateStoreBoxPlane();
end

function AdjustStorePropItem()
	for i=1, Page_Prop_Max_Num do
		local name = getglobal("PropItem"..i.."Name");
		local icon = getglobal("PropItem"..i.."Icon");
		local miniIcon = getglobal("PropItem"..i.."MiniIcon");
		local rightNum = getglobal("PropItem"..i.."RightNum");
		local currencyIcon = getglobal("PropItem"..i.."CurrencyIcon");
		local cost = getglobal("PropItem"..i.."Cost");
		local tag = getglobal("PropItem"..i.."Tag");
		local tagName = getglobal("PropItem"..i.."TagName");
		local chip = getglobal("PropItem"..i.."Chip");
		local redTag = getglobal("PropItem"..i.."RedTag");

	--	name:SetTextColor(255, 255, 0)
		icon:Show();
		miniIcon:Hide();
		chip:Hide();
		redTag:Hide();
		rightNum:Show();
		currencyIcon:Show();
		cost:Show();
		tag:Show();
		tagName:Show();
	end
end

function UpdateStoreProp()
	for i=1, Page_Prop_Max_Num do
		local item = getglobal("PropItem"..i);
		if i <= #(t_PropList) then
			item:Show();
			item:SetClientUserData(0, i);
			local bkg = getglobal("PropItem"..i.."Bkg");
			local icon = getglobal("PropItem"..i.."Icon");
			local rightNum = getglobal("PropItem"..i.."RightNum");
			local name = getglobal("PropItem"..i.."Name");
			local currencyIcon = getglobal("PropItem"..i.."CurrencyIcon");
			local cost = getglobal("PropItem"..i.."Cost");
			local desc = getglobal("PropItem"..i.."Desc");
			local tag = getglobal("PropItem"..i.."Tag");
			local tagName = getglobal("PropItem"..i.."TagName");
			local iconBkg = getglobal("PropItem"..i.."IconBkg");
			local vipIcon = getglobal("PropItem"..i.."VipIcon");
			local vipCost = getglobal("PropItem"..i.."VipCost");

			icon:Show();
			rightNum:Show();
			name:Show();
			currencyIcon:Show();
			cost:Show();
			desc:Show();
			tag:Show();
			tagName:Show();
			vipIcon:Hide();
			vipCost:Hide();
		--	iconBkg:Show();

			local itemDef = DefMgr:getItemDef(t_PropList[i].ID);
			if itemDef then
				SetItemIcon(icon, t_PropList[i].ID);
				name:SetText(itemDef.Name);
			end
			
			rightNum:SetText("×"..t_PropList[i].Num);
			--[[
			if t_PropList[i].CurrencyType == "JEWEL" then
				currencyIcon:SetTexUV(433, 212, 51, 53);
			elseif t_PropList[i].CurrencyType == "STAR" then
				currencyIcon:SetTexUV(684, 72, 28, 26);
			end
			]]
			cost:SetText(t_PropList[i].Cost);
			local scale = UIFrameMgr:GetScreenScaleY();
			local offsetX = name:GetTextExtentWidth(t_PropList[i].Cost)/scale + 3;
			currencyIcon:SetPoint("right", cost:GetName(), "right", -offsetX, 0);
			
			desc:SetText(t_PropList[i].Desc, 254, 249, 209);

			if t_PropList[i].Tag > 0 then
				tag:Show();
				if t_PropList[i].Tag == 1 then
					tagName:SetText(GetS(191));
				elseif t_PropList[i].Tag == 2 then
					tagName:SetText(GetS(626));
				end
				bkg:SetTexUV("sdjm_diban02.png");
			else
				tag:Hide();
				tagName:SetText("");
				bkg:SetTexUV("sdjm_diban03.png");
			end
	--[[
		elseif i<= 6 then
			item:Show();
			item:SetClientUserData(0, 0);
			local bkg = getglobal("PropItem"..i.."Bkg");
			local icon = getglobal("PropItem"..i.."Icon");
			local rightNum = getglobal("PropItem"..i.."RightNum");
			local name = getglobal("PropItem"..i.."Name");
			local currencyIcon = getglobal("PropItem"..i.."CurrencyIcon");
			local cost = getglobal("PropItem"..i.."Cost");
			local desc = getglobal("PropItem"..i.."Desc");
			local tag = getglobal("PropItem"..i.."Tag");
			local tagName = getglobal("PropItem"..i.."TagName");
			local iconBkg = getglobal("PropItem"..i.."IconBkg");
			
			icon:Hide();
			rightNum:Hide();
			name:Hide();
			currencyIcon:Hide();
			cost:Hide();
			desc:Hide();
			tag:Hide();
			tagName:Hide();
			iconBkg:Hide();
			bkg:SetTexUV("sdjm_diban03.png");
	]]
		else
			item:Hide();
		end
	end
end

--仓库道具
--[[
function StashFrameShow()
	LoadStashPropList()
	AdjustStoreStashPropItem();
	UpdateStashProp();
end
]]

----------------------------------StoreFrameStash-------------------------------
local Page_Stash_Max_Num = 128;
local t_StashProp = {};
local t_BuyPropTag = {};
function AddBuyPropTag(id)
	t_BuyPropTag[id] = true;
end

function StoreFrameStash_OnLoad()
	for i=1, Page_Stash_Max_Num/2 do
		for j=1, 2 do
			local prop = getglobal("StashItem"..(i-1)*2+j);
			prop:SetPoint("topleft", "StashBoxPlane", "topleft", (j-1)*493, (i-1)*133);			
		end
	end
end

function StoreFrameStash_OnShow()
	--if ClientCurGame:isInGame() then
	--	ClientMgr:setGameData("showchip", 0)	
	--end
	--SetSwitchBtnState("StoreFrameStashChipShowSwitch", ClientMgr:getGameData("showchip"));	
	LoadStashPropList();

	getglobal("StashBox"):resetOffsetPos();
	UpdateStashProp();
	getglobal("StoreFrameStashBtnUvA"):Hide();

	if ClientCurGame:isInGame() then
		getglobal("StoreFrameStashDescTips"):SetText(GetS(129));
	else
		getglobal("StoreFrameStashDescTips"):SetText(GetS(3133));
	end

end

function StoreFrameStash_OnHide()
	DisCheckAllPropItem();
	getglobal("ExtractPropFrame"):Hide();
end

StashChipRecycleFrameShown = false;
function StashChipRecycleBtn_OnClick()
	local recycleAllFrame = getglobal("StoreFrameStashChipRecycleAll");
	HideStashChipClassificationDropFrame();
	if not StashChipRecycleFrameShown then
		--已经关闭, 则打开
		recycleAllFrame:Show();
		StashChipRecycleFrameShown = true;
	else
		--已经打开, 则关闭
		recycleAllFrame:Hide();
		StashChipRecycleFrameShown = false;
	end
end

function StashChipRecycleAll_OnClick()
	HideStashChipRecycleAllFrame();
	getglobal("StashRecycleFrame"):Show();
end

function StashRecycleFrame_OnShow()
	getglobal("StashBox"):setDealMsg(false);
	local t_item_list={};
	local t_item_value={};
	local totalMinidou= 0;
	local totalExp = 0;
	if AccountManager.get_item_reclaim_onestep_list and AccountManager.get_item_reclaim_onestep_value  then
		t_item_list = AccountManager:get_item_reclaim_onestep_list();
		t_item_value = AccountManager:get_item_reclaim_onestep_value();
		local t_item_list_num = #(t_item_list);
		if t_item_list and t_item_value then
			for i=1,Page_Stash_Max_Num do
				local item=getglobal("RecycleItem" .. i);
				if i <= t_item_list_num then
					local icon = getglobal("RecycleItem"..i.."ChipItemIcon");
					local name = getglobal("RecycleItem"..i.."ChipItemName");
					local num = getglobal("RecycleItem"..i.."ChipItemNum");
						
					SetItemIcon(icon,t_item_list[i][1])
					num:SetText("x" .. t_item_list[i][2]);
					local itemDef = DefMgr:getItemDef(t_item_list[i][1]);
					if itemDef ~= nil then
						name:SetText(itemDef.Name);
					end
		
		
					local item=getglobal("RecycleItem" .. i);
					item:SetPoint("topleft","StashRecycleFrameSliderPagePlane","topleft",0,(i-1)*50);
					item:Show();
				else
					item:Hide();
				end

			end
			if t_item_list_num < 6 then
				getglobal("StashRecycleFrameSliderPagePlane"):SetSize(375,5*50);
			else
				getglobal("StashRecycleFrameSliderPagePlane"):SetSize(375,(t_item_list_num-1)*50);
			end
		
			if t_item_list_num > 0 then
				totalMinidou= t_item_value[1][2];
				totalExp = t_item_value[2][2];
			end

			getglobal("StashRecycleFrameTotalRevenueAndQuantityNum1"):SetText("x" .. totalMinidou);
			getglobal("StashRecycleFrameTotalRevenueAndQuantityNum2"):SetText("x" .. totalExp);
		else
			Log("t_item_list is nil");
		end
	else
		Log("AccountManager.get_item_reclaim_onestep_list is nil");
	end
end

function StashRecycleFrame_OnHide()
	getglobal("StashBox"):setDealMsg(true);
end

function HideStashChipRecycleAllFrame()
	local recycleAllButton = getglobal("StoreFrameStashChipRecycleAll");
	if recycleAllButton:IsShown() then
		recycleAllButton:Hide();
		StashChipRecycleFrameShown = false;
	end
end

function RecycleFrameCloseBtn_OnClick()
	StashChipRecycleFrameShown=false;
	getglobal("StashRecycleFrame"):Hide();
end

function StashChipRecycleCancel_OnClick()
	StashChipRecycleFrameShown=false;
	getglobal("StashRecycleFrame"):Hide();
end

function StashChipRecycleOK_OnClick()
	StashChipRecycleFrameShown=false;
	local total_reward_items={}
	if AccountManager.item_reclaim_onestep and AccountManager.get_item_reclaim_onestep_value then
		local t_item_value = AccountManager:get_item_reclaim_onestep_value();
		if t_item_value then
			AccountManager:item_reclaim_onestep();
			for i = 1, #(t_item_value) do
				table.insert(total_reward_items, {id=t_item_value[i][1], num=t_item_value[i][2]});
			end
			SetGameRewardFrameInfo(GetS(7314), total_reward_items, GetS(4891));
		end
	end
	LoadStashPropList();
	UpdateStashProp();
	getglobal("StashRecycleFrame"):Hide();
end

function StashChipClassification_OnClick()
	StoreFrameStashChipClassificationDropFrameBtnsLayout();
	StashChipClassification_IsShowDropFrame();
end

function StashIsFullTips()
	MessageBox(22, GetS(7301));
	getglobal("MessageBoxFrame"):SetClientString( "仓库已满" );
end

--下拉框
function StoreFrameStashChipClassificationDropFrame_OnShow()
end

function StoreFrameStashChipClassificationDropFrame_OnHide()

end

--4. 下拉按钮布局
function StoreFrameStashChipClassificationDropFrameBtnsLayout()
	local btnTextList = {7305,7306,7307,7308};
	for i = 1, #btnTextList do
		local btnName = "StoreFrameStashChipClassificationDropFrameBtn" .. i;
		getglobal(btnName .. "Name"):SetText(GetS(btnTextList[i]));
	end
end


StashChipClassification_IsDropFrameShown = false;
function StashChipClassification_IsShowDropFrame()
	local dropFrame = getglobal("StoreFrameStashChipClassificationDropFrame");
	local downIcon = getglobal("StoreFrameStashChipClassificationDownIcon");
	local upIcon = getglobal("StoreFrameStashChipClassificationUpIcon");
	HideStashChipRecycleAllFrame();
	if StashChipClassification_IsDropFrameShown then
		--已经打开, 则关闭
		dropFrame:Hide();
		downIcon:Show();
		upIcon:Hide();
		StashChipClassification_IsDropFrameShown = false;
	else
		--关闭的, 则打开
		dropFrame:Show();
		downIcon:Hide();
		upIcon:Show();
		StashChipClassification_IsDropFrameShown = true;
	end
end

function HideStashChipClassificationDropFrame()
	local dropFrame = getglobal("StoreFrameStashChipClassificationDropFrame");
	local downIcon = getglobal("StoreFrameStashChipClassificationDownIcon");
	local upIcon = getglobal("StoreFrameStashChipClassificationUpIcon");

	if dropFrame:IsShown() then
		dropFrame:Hide();
		downIcon:Show();
		upIcon:Hide();
		StashChipClassification_IsDropFrameShown = false;
	end
end

function CKXL_XLKBtnTemplate2(id)
	local btnID = id;
	local frameName = "StoreFrameStashChipClassification";
	local btnTextList = {7305,7306,7307,7308};

	getglobal(frameName):SetClientID(id);

	--1. 显示顶部描述
	for i=1,#btnTextList do
		if i == id then
			getglobal(frameName .. "Name"):SetText(GetS(btnTextList[i]));
			break;
		end
	end
	--2. 处理下拉框
	StashChipClassification_IsShowDropFrame();

	LoadStashPropList();
	UpdateStashProp();
end

function LoadStashPropList()
	t_StashProp = {};
	--local isShowChip = ClientMgr:getGameData("showchip")
	local dropID = getglobal("StoreFrameStashChipClassification"):GetClientID();
	local num = AccountManager:getAccountData():getBagSize();
	Log("Bagsize = " .. num);
	for i=1, num do
		local accountItem = AccountManager:getAccountData():getAccountItem(i-1);
		if accountItem ~= nil then
			local itemDef = DefMgr:getItemDef(accountItem.itemId);
			if itemDef ~= nil and accountItem.num > 0 and CanLoadStash(accountItem.itemId, itemDef, dropID) then
				table.insert(t_StashProp, accountItem);
			end
		end
	end
	UpdateStoreBoxPlane();
end


function AdjustStoreStashPropItem()
	for i=1, Page_Stash_Max_Num do
		local name = getglobal("StashItem"..i.."Name");
		local icon = getglobal("StashItem"..i.."Icon");
		local miniIcon = getglobal("StashItem"..i.."MiniIcon");
		local rightNum = getglobal("StashItem"..i.."RightNum");
		local currencyIcon = getglobal("StashItem"..i.."CurrencyIcon");
		local cost = getglobal("StashItem"..i.."Cost");
		local tag = getglobal("StashItem"..i.."Tag");
		local tagName = getglobal("StashItem"..i.."TagName");

	--	name:SetTextColor(255, 255, 0);
		icon:Show();
		miniIcon:Hide();
		rightNum:Show();
		currencyIcon:Hide();
		cost:Hide();
		tag:Hide();
		tagName:Hide();
	end
end

function UpdateStashProp()
	for i=1, Page_Stash_Max_Num do
		local item = getglobal("StashItem"..i);
		if i <= #(t_StashProp) then
			item:Show();
			item:SetClientUserData(0, i);

			local icon = getglobal("StashItem"..i.."Icon");
			local num = getglobal("StashItem"..i.."Num");
			local name = getglobal("StashItem"..i.."Name");
			local desc = getglobal("StashItem"..i.."Desc");
			local iconBkg = getglobal("StashItem"..i.."IconBkg");
			local chip = getglobal("StashItem"..i.."Chip");
			local redTag = getglobal("StashItem"..i.."RedTag");

			icon:Show();
			num:Show();
			name:Show();
			desc:Show();
			iconBkg:Show();

			SetItemIcon(icon, t_StashProp[i].itemId);
			num:SetText("×"..t_StashProp[i].num);
		
			chip:Hide();
			local itemDef = DefMgr:getItemDef(t_StashProp[i].itemId);
			if itemDef ~= nil then
				name:SetText(itemDef.Name);
				if itemDef.Chip == 1 then
					chip:Show();
				end
			end
			
			redTag:Hide();
			local involvedDef = DefMgr:getItemDef(itemDef.InvolvedID);
			if involvedDef ~= nil and involvedDef.UnlockFlag > 0 and not AccountManager:getAccountData():isItemUnlock(involvedDef.UnlockFlag) then
				local hasNum = AccountManager:getAccountData():getAccountItemNum(itemDef.ID);
				local needNum = involvedDef.ChipNum;
				if hasNum >= needNum then
					redTag:Show();
				end
			end
			if t_BuyPropTag[t_StashProp[i].itemId] then
				redTag:Show();
			end
			desc:SetText(itemDef.Desc, 235, 202, 151);
		else
			item:Hide();
		end
	end

	if #(t_StashProp) > 0 then
		getglobal("StoreFrameStashNoItemIcon"):Hide();
		getglobal("StoreFrameStashNoItemTips"):Hide();
	else
		getglobal("StoreFrameStashNoItemIcon"):Show();
		getglobal("StoreFrameStashNoItemTips"):Show();
	end
	
    local stashCapacityFrame = getglobal("StoreFrameStashCapacity");
	if AccountManager.is_iteminfo_full and AccountManager:is_iteminfo_full() then
		stashCapacityFrame:SetSize(500,27);
		stashCapacityFrame:SetText("#cff0000".. GetS(7320) .. "#n\n");
		stashCapacityFrame:Show();
	else
		stashCapacityFrame:Hide();
	end
	
end

function SetStoreItemState(clientId)
	local itemName = "";
	local num = 0;
	if SelectStoreType == 4 then
		itemName = "PropItem";
		num = Page_Prop_Max_Num;
	elseif SelectStoreType == 6 then
		itemName = "StashItem";
		num = Page_Stash_Max_Num;
	end
	for i=1, num do
		local item 	= getglobal(itemName..i);
		local iconBkg	= getglobal(itemName..i.."IconBkg");
		local iconCheck = getglobal(itemName..i.."IconCheck");
		if item ~= nil then
			if item:GetClientID() == clientId then
				iconBkg:Hide();
				iconCheck:Show();
			elseif item:GetClientUserData(0) > 0 then				
				iconCheck:Hide();
				iconBkg:Show();
			end
		end
	end
end

function DisCheckAllPropItem()
--[[
	local itemName = "PropItem";
	local num = Page_Prop_Max_Num;
	if SelectStoreType == 6 then
		itemName = "StashItem";
		num = Page_Stash_Max_Num;
	end
	for i=1, num do
		local item 	= getglobal(itemName..i);
		local iconBkg	= getglobal(itemName..i.."IconBkg");
		local check = getglobal(itemName..i.."IconCheck");
		if check:IsShown() then 
			iconBkg:Show();
			check:Hide();
		end
		if item:GetClientUserData(0) <= 0 then
			iconBkg:Hide();
			check:Hide();
		end
	end
]]
end

----------------------------------BuyItemFrame----------------------------------
local BuyItemIndex = 0;
function BuyItemFrame_OnShow()
--	BuyItemFrameDesc:SetText("与村民交换物品的通用货币，似乎也能合成特殊的东西", 253, 230, 66);
--	UpdateBuyItemFrame();
end

function BuyItemFrame_OnHide()
	BuyItemIndex = 0;
	if SelectStoreType == 4 then
		DisCheckAllPropItem();
	end
end

function UpdateBuyItemFrame(index)
	if SelectStoreType == 4 then
		if index > 0 and index <= #(t_PropList) then
			local propDef = t_PropList[index];
			BuyItemIndex = index;
			
			local icon = getglobal("BuyItemFrameIcon");
			local num = getglobal("BuyItemFrameNum");
			local name = getglobal("BuyItemFrameName");
			local currencyIcon = getglobal("BuyItemFrameCurrencyIcon");
			local cost = getglobal("BuyItemFrameCost");
			local desc = getglobal("BuyItemFrameDesc");

			SetItemIcon(icon, propDef.ID);
			num:SetText(propDef.Num);

			local itemDef = DefMgr:getItemDef(propDef.ID);
			if itemDef ~= nil then
				name:SetText(itemDef.Name);
				desc:SetText(itemDef.Desc, 255, 255, 255);
			end
			
			--[[
			if propDef.CurrencyType == "JEWEL" then
				currencyIcon:SetTexUV(433, 212, 51, 53);
			elseif propDef.CurrencyType == "STAR" then
				currencyIcon:SetTexUV(684, 72, 28, 26);
			end
			]]
			cost:SetText(propDef.Cost);
		end
	end
end

function BuyItemFrameCloseBtn_OnClick()
	getglobal("BuyItemFrame"):Hide();
end

function BuyItemFrameBuyBtn_OnClick()
	if SelectStoreType == 4 then
		if BuyItemIndex <= #(t_PropList) then
			local propDef = t_PropList[BuyItemIndex];
			local needNum = propDef.Cost;
			
			if propDef.CurrencyType == "JEWEL" then				
				local hasNum = AccountManager:getAccountData():getMiniCoin();
				if hasNum >= needNum then
					if AccountManager:getAccountData():notifyServerBuyItem(propDef.ProductID) ~= 0 then
						ShowGameTips(GetS(613), 3);
						return;
					else
						--统计消耗迷你币
						local itemDef = DefMgr:getItemDef(propDef.ID);
						local name = "购买"..itemDef.Name;
						ClientMgr:statisticsGamePurchaseMiniCoin(name, 1, needNum);
						
						getglobal("StoreFrameStashBtnUvA"):Show();
						getglobal("StoreFrameStashBtnUvA"):SetUVAnimation(60, true);						
					end

					--AccountManager:getAccountData():addAccountItem(propDef.ID, propDef.Num);
					ShowGameTips(GetS(131), 3);
					if propDef.PurchaseLimitID > 0 then	--限购
						--AccountManager:getAccountData():addAlreadyBuyNum(propDef.PurchaseLimitID, 1);
						local aleadayNum = AccountManager:getAccountData():getAlreadyBuyNum(propDef.PurchaseLimitID);	 
						if SelectStoreType == 4 then
							LoadPropList();
							UpdateStoreProp();
						end
						if aleadayNum >= propDef.BuyNum then
							getglobal("BuyItemFrame"):Hide();
						end
					end
				else
					local lackNum = needNum - hasNum;
					local text = GetS(3597, lackNum);
					StoreMsgBox(1, text, GetS(456), -1, lackNum, needNum);
					getglobal("StoreMsgboxFrame"):SetClientString( "迷你币不足" );
				end
			elseif propDef.CurrencyType == "STAR" then
				local hasNum = math.floor(MainPlayerAttrib:getExp()/EXP_STAR_RATIO);
				if hasNum >= needNum then
					AccountManager:getAccountData():addAccountItem(propDef.ID, propDef.Num);
					ShowGameTips(GetS(627), 3);

					if propDef.PurchaseLimitID > 0 then	--限购
						AccountManager:getAccountData():addAlreadyBuyNum(propDef.PurchaseLimitID, 1);
						local aleadayNum = AccountManager:getAccountData():getAlreadyBuyNum(propDef.PurchaseLimitID);	 
						if SelectStoreType == 4 then
							LoadPropList();
							UpdateStoreProp();
						end
						if aleadayNum >= propDef.BuyNum then
							getglobal("BuyItemFrame"):Hide();
						end
					end
					--扣星星
				else
					--星星不足
				end
			
			end
		end
	end
end
-------------------------------------------------ExtractPropFrame---------------------------------------------------
--提取仓库道具
local ExtractItemIndex = 0;
local CanExtractItem = false;
local ExtractItemIndexId = 0;

function ExtractPropFrame_OnLoad()
	this:RegisterEvent("GE_USE_STASH_RESULT");
end

function ExtractPropFrame_OnEvent()
	if arg1 == "GE_USE_STASH_RESULT" then
		local ge 	= GameEventQue:getCurEvent();		
		local num = ge.body.useStash.num;
		local t_GetItems = {};
		for i=1, num do
			local itemId 	= ge.body.useStash.getitemid[i-1];
			local itemNum 	= ge.body.useStash.getitemnum[i-1]; 
			table.insert(t_GetItems, {id=itemId, num=itemNum});
		end


		SetGameRewardFrameInfo(GetS(3160), t_GetItems, "");
		if getglobal("ExtractPropFrame"):IsShown() then
			getglobal("ExtractPropFrame"):Hide()
		end
	end
end

function ExtractPropFrame_OnShow()
	HideStashChipClassificationDropFrame();
	HideStashChipRecycleAllFrame();
end

function ExtractPropFrame_OnHide()
	ExtractItemIndex = 0;
	ExtractItemIndexId = 0;
	CanExtractItem = false;
	if SelectStoreType == 4 then
		DisCheckAllPropItem();
	end
end

function UpdateUseStashItem(itemDef)
	CanExtractItem = true;
	getglobal("ExtractPropFrameConfirmBtn"):Show();
	getglobal("ExtractPropFrameUseAllBtn"):Show();
	getglobal("ExtractPropFrameConfirmBtnName"):SetText(GetS(186));
	getglobal("ExtractPropFrameUseAllBtnName"):SetText(GetS(3820) .. GetS(186));
	getglobal("ExtractPropFrameDesc"):SetText(itemDef.Desc, 255, 255, 255);
end

function UpdateUnlockStashItem(itemDef)
	local chipIcon 	= getglobal("ExtractPropFrameChipIcon");
	local proTitle 	= getglobal("ExtractPropFrameProTitle");
	local proBkg 	= getglobal("ExtractPropFrameProBkg");
	local pro 	= getglobal("ExtractPropFramePro");
	local count 	= getglobal("ExtractPropFrameCount");
	
	getglobal("ExtractPropFrameConfirmBtn"):Show();
	getglobal("ExtractPropFrameConfirmBtnName"):SetText(GetS(3033));
	chipIcon:Show();
	proTitle:Show();
	proBkg:Show();
	local hasNum = AccountManager:getAccountData():getAccountItemNum(itemDef.ID);
	local involvedDef = DefMgr:getItemDef(itemDef.InvolvedID);

	if hasNum > 0 and involvedDef ~= nil then
		CanExtractItem = true;
		if AccountManager:getAccountData():isItemUnlock(involvedDef.UnlockFlag) then
			proTitle:Hide();
			proBkg:Hide();
			pro:Hide();
			getglobal("ExtractPropFrameConfirmBtnName"):SetText(GetS(389));
			getglobal("ExtractPropFrameConfirmBtn"):Disable();
			getglobal("ExtractPropFrameConfirmBtnNormal"):SetGray(true);
		else
			local needNum = involvedDef.ChipNum;
			local radio = hasNum/needNum;
			if hasNum >= needNum then
				radio = 1;
			elseif involvedDef.UnlockType == 3 then
				getglobal("ExtractPropFrameConfirmBtn"):Disable();
				getglobal("ExtractPropFrameConfirmBtnNormal"):SetGray(true);
			end
			
			pro:ChangeTexUVWidth(57*radio);
			pro:SetSize(57*radio, 13);

			pro:Show();

			local text = hasNum.."/"..needNum;
			count:SetText(text);
		end
	end

	getglobal("ExtractPropFrameDesc"):SetText(itemDef.Desc, 255, 255, 255);
end

function UpdateExtractStashItem(itemDef)
	if ClientCurGame:isInGame() and not CurWorld:isGodMode() then	--游戏内并且是生存模式
		local gameType = AccountManager:getMultiPlayer();
		if itemDef.CanExtract == 1 or (itemDef.CanExtract == 2 and gameType ~= 2 ) then
			CanExtractItem = true;
		else
			CanExtractItem = false;
		end
	else
		CanExtractItem = false;
	end

	getglobal("ExtractPropFrameConfirmBtn"):Show();
	if ClientCurGame:isInGame() and not CurWorld:isGodMode() then    --LLTODO:如果在游戏中, 且是非创造模式，则按钮显示"提取"字样(4839)
		getglobal("ExtractPropFrameConfirmBtnName"):SetText(GetS(4839));
	else
		getglobal("ExtractPropFrameConfirmBtnName"):SetText(GetS(381));
	end

	local text = itemDef.Desc;
	if CanExtractItem then
		text = GetS(628, itemDef.Name);
	elseif itemDef.CanExtract == 2 then	
		if ClientCurGame:isInGame() then
			text = GetS(130);
		end
	end

	getglobal("ExtractPropFrameDesc"):SetText(text, 255, 255, 255);
end

function UpdateRecycleItem(recycleDef, num)
	local chipIcon 	= getglobal("ExtractPropFrameChipIcon");

	local canRecycle = false;
	if recycleDef.Type == 0 then		--普通回收物品
		canRecycle = true;		
	elseif recycleDef.Type == 1 then	--解锁道具碎片回收
		local involvedDef = DefMgr:getItemDef(recycleDef.InvolvedID);
		--[[
		if involvedDef.UnlockFlag > 0 and AccountManager:getAccountData():isItemUnlock(involvedDef.UnlockFlag) then
			canRecycle = true;
		end
		]]
		if involvedDef.UnlockFlag > 0 then
			canRecycle = true;
		end
	elseif recycleDef.Type == 2 then	--解锁角色碎片回收
		--[[
		if AccountManager:getAccountData():getGenuisLv(recycleDef.InvolvedID) >= 2 then
			canRecycle = true;
		end
		]]
		canRecycle = true;
	elseif recycleDef.Type == 3 then	--解锁皮肤碎片回收
		--[[
		if AccountManager:getAccountData():getSkinTime(recycleDef.InvolvedID) ~= 0 then
			canRecycle = true;
		end
		]]
		canRecycle = true;
	elseif recycleDef.Type == 4 then	--解锁坐骑碎片回收
		--[[
		if AccountManager:getAccountData():getHorseLevel(recycleDef.InvolvedID) > 0 then
			canRecycle = true;
		end
		]]
		canRecycle = true;
	end

	if canRecycle then
		getglobal("ExtractPropFrameRecoveryAllBtn"):Show();
		getglobal("ExtractPropFrameRecoveryAllBtn"):SetClientUserData(0, recycleDef.ID);
		for i=1, Max_Recycle_Get do
			local icon 	= getglobal("ExtractPropFrameRecoveryAllBtnIcon"..i);
			local price 	= getglobal("ExtractPropFrameRecoveryAllBtnPrice"..i);
			icon:Hide();
			price:Hide();
			--[[
			if recycleDef.GetID[i-1] > 0 then
				SetItemIcon(icon, recycleDef.GetID[i-1]);
				price:SetText(recycleDef.GetNum[i-1]*num);
				icon:Show();
				price:Show();
			else
				icon:Hide();
				price:Hide();
			end
			]]
		end
		

		local itemDef = DefMgr:getItemDef(recycleDef.ID);
		if itemDef ~= nil then
			if itemDef.Chip == 1  then
				chipIcon:Show();
			end
			getglobal("ExtractPropFrameDesc"):SetText(itemDef.Desc, 255, 255, 255);
		end
	end

	return canRecycle; 
end

function UpdateExtractItemFrame(index, redTag)
	if SelectStoreType == 6 then
		if index > 0 and index <= #(t_StashProp) then
			ExtractItemIndex = index;
			local stashDef = t_StashProp[ExtractItemIndex];
			ExtractItemIndexId = stashDef.itemId;
			
			local itemDef = DefMgr:getItemDef(ExtractItemIndexId);
			if itemDef ~= nil then
				local icon 	= getglobal("ExtractPropFrameIcon");
				local num 	= getglobal("ExtractPropFrameNum");
				local name 	= getglobal("ExtractPropFrameName");
				local chipIcon 	= getglobal("ExtractPropFrameChipIcon");
				local proTitle 	= getglobal("ExtractPropFrameProTitle");
				local proBkg 	= getglobal("ExtractPropFrameProBkg");
				local pro 	= getglobal("ExtractPropFramePro");
				local count 	= getglobal("ExtractPropFrameCount");

				getglobal("ExtractPropFrameConfirmBtn"):Enable();
				getglobal("ExtractPropFrameConfirmBtnNormal"):SetGray(false);
				SetItemIcon(icon, stashDef.itemId);
				num:SetText(stashDef.num);
				name:SetText(itemDef.Name);

				chipIcon:Hide();
				proTitle:Hide();
				proBkg:Hide();
				pro:Hide();
				count:SetText("");

				local recycleDef = DefMgr:getRecycleDef(ExtractItemIndexId);

				local isUnLockItem = false;
				if itemDef.Chip == 1 then
					local involvedDef = DefMgr:getItemDef(itemDef.InvolvedID);
					if involvedDef ~= nil and involvedDef.UnlockFlag > 0 
					   and not AccountManager:getAccountData():isItemUnlock(involvedDef.UnlockFlag) then
						isUnLockItem = true;
					end
				end

				getglobal("ExtractPropFrameConfirmBtn"):Hide();
				getglobal("ExtractPropFrameRecoveryAllBtn"):Hide();
				getglobal("ExtractPropFrameUseAllBtn"):Hide();

				local canRecycle = false;
				if recycleDef ~= nil then
					canRecycle = UpdateRecycleItem(recycleDef, stashDef.num);
				end
				if not canRecycle then
					if itemDef.UseTarget == 7 then	--使用仓库物品
						UpdateUseStashItem(itemDef);
					elseif isUnLockItem then				
						UpdateUnlockStashItem(itemDef);
					else
						UpdateExtractStashItem(itemDef);				
					end
				elseif isUnLockItem then
					UpdateUnlockStashItem(itemDef);
				end

				if canRecycle and isUnLockItem then
					getglobal("ExtractPropFrameRecoveryAllBtn"):SetPoint("bottom", "ExtractPropFrameChenDi", "bottom", -100, -18);
					getglobal("ExtractPropFrameConfirmBtn"):SetPoint("bottom", "ExtractPropFrameChenDi", "bottom", 100, -18);
				elseif canRecycle and not isUnLockItem then
					getglobal("ExtractPropFrameRecoveryAllBtn"):SetPoint("bottom", "ExtractPropFrameChenDi", "bottom", 0, -18);
				else
					if itemDef.UseTarget == 7 and stashDef.num > 1 then
						getglobal("ExtractPropFrameUseAllBtn"):SetPoint("bottom", "ExtractPropFrameChenDi", "bottom", -100, -18);
						getglobal("ExtractPropFrameConfirmBtn"):SetPoint("bottom", "ExtractPropFrameChenDi", "bottom", 100, -18);
					else
						getglobal("ExtractPropFrameUseAllBtn"):Hide();
						getglobal("ExtractPropFrameConfirmBtn"):SetPoint("bottom", "ExtractPropFrameChenDi", "bottom", 0, -18);						
					end
				end

				if t_BuyPropTag[itemDef.ID] then
					t_BuyPropTag[itemDef.ID] = nil;
					if redTag then
						redTag:Hide();
					end
				end
			end
		end
	end
end

function ExtractPropFrameCloseBtn_OnClick()
	getglobal("ExtractPropFrame"):Hide();
end

function StatisticsStashUseItem(itemId, msg)
	local t_id = {12981, 12989, 12990, 12991, 12992, 12993, 12994, 12995, 12996, 12997, 12998, 12999, 13000}
	Log('itemId:'..itemId);
	for i=1, #(t_id) do
		if t_id[i] == itemId then
			local itemDef = DefMgr:getItemDef(itemId);
			if itemDef ~= nil then
				ClientMgr:statisticsGameEvent("StashUseItem", itemDef.Name, msg);
			end
			return;
		end
	end	
end

function ExtractPropFrameConfirmBtn_OnClick()	
	if CanExtractItem and ExtractItemIndexId > 0 then
		local itemDef = DefMgr:getItemDef(ExtractItemIndexId);
		local isUnLockItem = false;
		if itemDef.Chip == 1 then
			local involvedDef = DefMgr:getItemDef(itemDef.InvolvedID);
			if involvedDef ~= nil and involvedDef.UnlockFlag > 0 then
				isUnLockItem = true;
			end
		end
		if itemDef.UseTarget == 7 then	--使用
			StatisticsStashUseItem(ExtractItemIndexId, "点击使用");
			if AccountManager:getAccountData():notifyServerUseAccountItem(ExtractItemIndexId, 1) ~= 0 then
				return;
			else
				StatisticsStashUseItem(ExtractItemIndexId, "使用成功");
				LoadStashPropList();
				UpdateStashProp();
				local numFont = getglobal("ExtractPropFrameNum");
				local num = AccountManager:getAccountData():getAccountItemNum(ExtractItemIndexId);			
				numFont:SetText(num);
				if AccountManager:getAccountData():getAccountItemNum(ExtractItemIndexId) <= 0 then
					getglobal("ExtractPropFrame"):Hide();
				end		
			end
		elseif isUnLockItem then	--解锁
			local hasNum = AccountManager:getAccountData():getAccountItemNum(itemDef.ID);
			local involvedDef = DefMgr:getItemDef(itemDef.InvolvedID);
			if involvedDef ~= nil and involvedDef.UnlockType == 5 and hasNum < involvedDef.ChipNum then				
				local needNum = involvedDef.ChipNum;
				local lackNum = (needNum-hasNum)*involvedDef.ChipPrice;
				local text = GetS(670);
				local replaceDef = DefMgr:getItemDef(involvedDef.ReplaceID);
				if replaceDef ~= nil then
					local lackItemNum = (needNum-hasNum);
					local text = GetS(670, itemDef.Name, lackItemNum, replaceDef.Name);
					StoreMsgBox(7, text, GetS(609), involvedDef.InvolvedID, lackNum, needNum, involvedDef.ReplaceID);
					getglobal("StoreMsgboxFrame"):SetClientString( "道具不足解锁方块" );
				end
			else	
				if AccountManager:getAccountData():notifyServerUnlockItem(itemDef.ID) == 0 then
					local involvedDef = DefMgr:getItemDef(itemDef.InvolvedID);
					if involvedDef ~= nil then
						ShowGameTips(GetS(630, involvedDef.Name));
					end
					LoadStashPropList();
					UpdateStashProp();
					getglobal("ExtractPropFrame"):Hide();	
					ClientMgr:playSound2D("sounds/ui/info/book_unlock.ogg", 1);

					--统计图鉴解锁事件
					ClientMgr:statisticsGameEvent("ItemUnlockEvent", "图鉴解锁", itemDef.Name, "解锁消耗", "道具");			
				else
					--ShowGameTips(DefMgr:getStringDef(282), 3);
				end
			end
		else	--提取
			local ret = CurMainPlayer:takeAccountItems(ExtractItemIndexId, 1);
			if ret >= 0 then
				LoadStashPropList();
				UpdateStashProp();			

				local numFont = getglobal("ExtractPropFrameNum");
				local num = AccountManager:getAccountData():getAccountItemNum(ExtractItemIndexId);
				ShowGameTips(GetS(132), 3);			
				numFont:SetText(num);
				if AccountManager:getAccountData():getAccountItemNum(ExtractItemIndexId) <= 0 then
					getglobal("ExtractPropFrame"):Hide();
				end
			elseif ret == -1 then
				ShowGameTips(DefMgr:getStringDef(3678), 3);
			elseif ret == -2 then
				--ShowGameTips(DefMgr:getStringDef(282), 3);
			end
		end
	else
		getglobal("ExtractPropFrame"):Hide();
	end
end

function MiniBeanReplaceUnlockItemStash()
	local itemDef = DefMgr:getItemDef(ExtractItemIndexId);
	if itemDef == nil then return end
	
	local involvedDef = DefMgr:getItemDef(itemDef.InvolvedID);
	if involvedDef == nil then return end
	
	local needNum = involvedDef.ChipNum;
	local hasNum = AccountManager:getAccountData():getAccountItemNum(itemDef.ID);
	local lackNum = (needNum-hasNum)*involvedDef.ChipPrice;

	local hasReplace = AccountManager:getAccountData():getAccountItemNum(involvedDef.ReplaceID);
	if involvedDef.ReplaceID == 10000 then
		hasReplace = AccountManager:getAccountData():getMiniBean();
	end

	local canUnlock = false;
	if hasReplace >= lackNum then
		canUnlock = true;
	elseif involvedDef.ReplaceID == 10000 then
		local state = CheckMiniBean(lackNum);
		if state == 1 then
			canUnlock = true;
		elseif state > 1 then
			return;
		end
	end

	if canUnlock then
		if AccountManager:getAccountData():notifyServerUnlockItem(involvedDef.InvolvedID, involvedDef.ID) == 0 then
			----------StringBuilder-----
			ShowGameTips(GetS(630, involvedDef.Name));
			LoadStashPropList();
			UpdateStashProp();
			getglobal("ExtractPropFrame"):Hide();	
			ClientMgr:playSound2D("sounds/ui/info/book_unlock.ogg", 1);

			--统计图鉴解锁事件
			ClientMgr:statisticsGameEvent("ItemUnlockEvent", "图鉴解锁", involvedDef.Name, "解锁消耗", "道具加迷你豆");
		else
			--ShowGameTips(DefMgr:getStringDef(282), 3);
		end
	else
		local replaceDef = DefMgr:getItemDef(involvedDef.ReplaceID);
		local text = GetS(703);
		if replaceDef ~= nil then
			text = string.gsub(GetS(702), "@ItemName", replaceDef.Name);
		end
		ShowGameTips(text, 3);
		if involvedDef.ReplaceID == 10000 then --迷你豆
			getglobal("BeanConvertFrame"):Show();
		end
	end
end

function ExtractPropFrameRecoveryAllBtn_OnClick()
	local itemId = this:GetClientUserData(0)
	local recycleDef = DefMgr:getRecycleDef(itemId);
	if recycleDef == nil then return end

	StoreItemRecycleInfo(itemId);
end

--全部使用
function ExtractPropFrameUseAllBtn_OnClick()
end


function ExtractPropFrameRecoveryOneBtn_OnClick()
end

--------------------------------------------------StoreFrameMiniCoin------------------------------------------------
local Page_MiniCoin_Max_Num = 10;
local t_MiniCoinList = {};
StorePayInfo = {
	OnePayInfo = nil;	--	一次充值的信息，记录下来，等某种条件满足（例如4399账号登录成功）后发起充值
}

function StoreFrameMiniCoin_OnLoad()
	this:setUpdateTime(1);
	for i=1, Page_MiniCoin_Max_Num/2 do
		for j=1, 2 do
			local miniCoin = getglobal("MiniCoinItem"..(i-1)*2+j);
			miniCoin:SetPoint("topleft", "MiniCoinBoxPlane", "topleft", (j-1)*493, (i-1)*133);
		end
	end
	local cur_lang = get_game_lang();
	--泰国、越南
	if  cur_lang == 3 or cur_lang == 10 then
		getglobal("StoreFrameMiniCoinOtherPayWaysBtn"):Show();
	end
end

function StoreFrameMiniCoin_OnUpdate()
	if WaitShowPayMessageBox > 0 then
		WaitShowPayMessageBox = WaitShowPayMessageBox - arg1;
		if WaitShowPayMessageBox <= 0 then
			if ClientMgr:getApiId()==21 then  --应用宝支付可能收不到回调，这时让用户手动重试
				MessageBox(12, GetS(724));
				getglobal("MessageBoxFrame"):SetClientString("应用宝支付收不到回调");
			else
				MessageBox(13, GetS(789));
				getglobal("MessageBoxFrame"):SetClientString("充值客户端收不到回调");
			end
		end
	end
end

function StoreFrameMiniCoin_OnShow()
			--理性消费；
			if AccountManager.recharge_minicoin_total and AccountManager.check_adult then
				if ClientMgr:getApiId() < 300 and AccountManager:recharge_minicoin_total() > 300 then
					local t_curTable={valueint};
					t_curTable.valueint = math.modf(AccountManager:recharge_minicoin_total()/300);
					
					if not AccountManager:load_from_file("HaveChargeTips") then
						if AccountManager:check_adult() then
							MessageBox(4, GetS(3796), nil, nil, true);
						else
							MessageBox(4, GetS(3797), nil, nil, true);
						end		
						AccountManager:save_to_file("HaveChargeTips",t_curTable);
					else
						local value = AccountManager:load_from_file("HaveChargeTips");
						if t_curTable.valueint > value.valueint then 
							if AccountManager:check_adult() then
								MessageBox(4, GetS(3796), nil, nil, true);
							else
								MessageBox(4, GetS(3797), nil, nil, true);
							end
							AccountManager:save_to_file("HaveChargeTips",t_curTable);
						end
					end
				end
			end

			if #(t_MiniCoinList) == 0 then
				LoadMiniCoinList();
			end
			getglobal("MiniCoinBox"):resetOffsetPos();
			AdjustStoreMiniCoinItem();
			UpdateStoreMiniCoin();
			
			--getglobal("StoreFrameMiniCoinDescTips"):SetText(GetS(3134));
			if AccountManager:isBindAccount() or ClientMgr:getApiId() == 3 or IsInIosSpecialReview() then
				getglobal("StoreFrameMiniCoinDescTips1"):Hide();
				getglobal("StoreFrameMiniCoinAccountBtn"):Hide();
			else
				getglobal("StoreFrameMiniCoinDescTips1"):Show();
				getglobal("StoreFrameMiniCoinAccountBtn"):Show();
			end

			local apiId = ClientMgr:getApiId();
			if apiId==47 or apiId==101 then  --QQ大厅移动版、PC版，隐藏账号按钮
				getglobal("StoreFrameMiniCoinAccountBtn"):Hide();
				getglobal("StoreFrameMiniCoinDescTips1"):Hide();		
			end
			if ClientMgr:getVersionParamInt("AccountOpBtn", 1) == 0 then  --隐藏账号操作按钮
				getglobal("StoreFrameMiniCoinAccountBtn"):Hide();
				getglobal("StoreFrameMiniCoinDescTips1"):Hide();	
			end

			if apiId==47 or apiId==101 then  --qq大厅渠道，续费蓝钻按钮
				getglobal("StoreFrameMiniCoinChargeVipBtn"):Show();
				getglobal("StoreFrameMiniCoinChargeVipBtnNormal"):SetTexUV("gztq_xflz");
				getglobal("StoreFrameMiniCoinChargeVipBtnPushedBG"):SetTexUV("gztq_xflz");
			elseif apiId==109 then  --qq空间渠道，续费黄钻按钮
				getglobal("StoreFrameMiniCoinChargeVipBtn"):Show();
				getglobal("StoreFrameMiniCoinChargeVipBtnNormal"):SetTexUV("gztq_xfhz");
				getglobal("StoreFrameMiniCoinChargeVipBtnPushedBG"):SetTexUV("gztq_xfhz");
			else
				getglobal("StoreFrameMiniCoinChargeVipBtn"):Hide();
			end

			--LLTODO:设置字体,7K7K充值返利提醒
			if ClientMgr:getApiId() == 122 then
				--local node = ns_ma.server_7k7k;
				--if true or nil ~= vip7k7kbtn and nil ~= node and nil ~= node.show and node.show == 1 then
					--显示richtext
					local TextTipFor7k7k = getglobal("StoreFrameMiniCoin7k7kTextTip");
					TextTipFor7k7k:Show();
					TextTipFor7k7k:SetText(GetS(5210), 98, 65, 48);

					--显示充值按钮
					getglobal("StoreFrameMiniCoinChargeBtn"):Show();
				--end
			end
end

function StoreFrameMiniCoin_OnHide()
	if	statisticID~= nil and statisticStr ~=nil then
		statisticsGameEvent(statisticID,"%s","NotCharge","%s",statisticStr);
		statisticID = nil;
		statisticStr = nil;
	end
end

function StoreFrameMiniCoinOtherPayWays_OnClick()
	if  ns_version.yn_pay_url then
		open_http_link( ns_version.yn_pay_url, "posting" );
	end
end

function StoreFrameMiniCoinAccountBtn_OnClick()
	SetAccountLoginFrame(1);
end

function CanLoadMiniCoin(miniCoinDef)
	if miniCoinDef == nil then
		return false;
	end

	local alreadyNum = AccountManager:getAccountData():getAlreadyBuyNum(miniCoinDef.PurchaseLimitID);
	
	if miniCoinDef.IsHide then
		return false;
	end
	if miniCoinDef.PurchaseLimitID > 0 and alreadyNum >= miniCoinDef.BuyNum then
		return false;
	end 

	if ClientMgr:getApiId() ~= 6 and ClientMgr:getApiId() ~= 5 and not ClientMgr:hasTPPay() and miniCoinDef.Cost > 30 then
		return false;
	end

	return true;
end

function LoadMiniCoinList()
	t_MiniCoinList = {};
	local num = DefMgr:getMiniCoinNum();
	for i=1, num do
		local index = i;
		if ClientMgr:getApiId() == 5 then
			index = i+13;
		end
		local miniCoinDef = DefMgr:getMiniCoinDef(index);
		if CanLoadMiniCoin(miniCoinDef) then
			table.insert(t_MiniCoinList, miniCoinDef);
		end
	end

	UpdateStoreBoxPlane();
end

function AdjustStoreMiniCoinItem()
	for i=1, Page_MiniCoin_Max_Num do
		local name = getglobal("MiniCoinItem"..i.."Name");
		local icon = getglobal("MiniCoinItem"..i.."Icon");
		local miniIcon = getglobal("MiniCoinItem"..i.."MiniIcon");
		local rightNum = getglobal("MiniCoinItem"..i.."RightNum");
		local currencyIcon = getglobal("MiniCoinItem"..i.."CurrencyIcon");
		local cost = getglobal("MiniCoinItem"..i.."Cost");
		local tag = getglobal("MiniCoinItem"..i.."Tag");
		local tagName = getglobal("MiniCoinItem"..i.."TagName");
		local chip = getglobal("MiniCoinItem"..i.."Chip");
		local redTag = getglobal("MiniCoinItem"..i.."RedTag");

		--name:SetTextColor(169, 232, 0);
		icon:Hide();
		chip:Hide();
		redTag:Hide();	
		miniIcon:Show();
		rightNum:Hide();
		currencyIcon:Hide();
		cost:Show();
		tag:Show();
		tagName:Show();
	end
end

function UpdateStoreMiniCoin()
	for i=1, Page_MiniCoin_Max_Num do
		local item = getglobal("MiniCoinItem"..i);
		if i <= #(t_MiniCoinList) then
			item:Show();

			local bkg = getglobal("MiniCoinItem"..i.."Bkg");
			local icon = getglobal("MiniCoinItem"..i.."MiniIcon");
			local name = getglobal("MiniCoinItem"..i.."Name");
			local cost = getglobal("MiniCoinItem"..i.."Cost");
			local desc = getglobal("MiniCoinItem"..i.."Desc");
			local tag = getglobal("MiniCoinItem"..i.."Tag");
			local tagName = getglobal("MiniCoinItem"..i.."TagName");			
			local vipIcon = getglobal("MiniCoinItem"..i.."VipIcon");
			local vipCost = getglobal("MiniCoinItem"..i.."VipCost");
			local buyBtn = getglobal("MiniCoinItem"..i.."BuyBtn");

			item:SetClientUserData(0, i);
			SetItemIcon(icon, t_MiniCoinList[i].IconId);
			name:SetText(t_MiniCoinList[i].Name);

			if ClientMgr.getApiId() >= 300 then
				cost:SetText(GetS(457)..string.format("%.2f",t_MiniCoinList[i].Cost));
			else
				cost:SetText(string.format("%.2f",t_MiniCoinList[i].Cost)..GetS(454));
			end

			desc:SetText(t_MiniCoinList[i].Desc, 254, 249, 209);

			if ClientMgr:getApiId() == 47 or ClientMgr:getApiId() == 101 then  --QQ大厅移动版/pc版
				vipCost:Show();
				vipCost:SetText((t_MiniCoinList[i].Cost * 0.8)..GetS(454));
				local vipCostW = vipCost:GetTextExtentWidth(vipCost:GetText()) / UIFrameMgr:GetScreenScale() + 3;
				vipIcon:Show();
				vipIcon:SetTexUV("vip_qq_blue_0_x34");
				vipIcon:SetPoint("right", vipCost:GetName(), "right", -vipCostW, 0);
			elseif ClientMgr:getApiId() == 109 then  --QQ空间
				vipCost:Show();
				vipCost:SetText((t_MiniCoinList[i].Cost * 0.8)..GetS(454));
				local vipCostW = vipCost:GetTextExtentWidth(vipCost:GetText()) / UIFrameMgr:GetScreenScale() + 3;
				vipIcon:Show();
				vipIcon:SetTexUV("vip_qq_yellow_0_x34");
				vipIcon:SetPoint("right", vipCost:GetName(), "right", -vipCostW, 0);
			else
				vipCost:Hide();
				vipIcon:Hide();
			end

			if t_MiniCoinList[i].Tag > 0 then
				tag:Show();
				if t_MiniCoinList[i].Tag == 1 then
					tagName:SetText(GetS(191));
				elseif t_MiniCoinList[i].Tag == 2 then
					tagName:SetText(GetS(626));
				end
				bkg:SetTexUV("sdjm_diban02.png");
			else
				tag:Hide();
				tagName:Hide();
				bkg:SetTexUV("sdjm_diban03.png");
			end

			if ClientMgr:getApiId() == 5 then
				buyBtn:Show();
			else
				buyBtn:Hide();
			end
		else
			item:Hide();
		end
	end
end    

function GetServerNotify(payType)
	local apiId = ClientMgr:getApiId();
	if apiId == 1 or IsMiniCps(apiId) then
		if payType == 0 then
			return 2;	--微信支付
		elseif payType == 1 then
			return 14; 	--支付宝支付
		elseif payType == 2 then	
			return 22;	--QQ钱包
		end
	else
		if payType == 0 then
			local imsi = ClientMgr:getImsi();
			if imsi == 3 then	--电信
				curPayMode = 1;
				return 8;
			elseif imsi == 2 then	--联通
				return 7;
			else			--移动
				return 1;
			end
		else
			if apiId == 36 then 	--vivo
				return 3;
			elseif apiId == 9 then	--当乐
				return 4;
			elseif apiId == 8 or apiId == 17 or apiId == 18 or apiId == 19 then	--百度
				return 5;
			elseif apiId == 12 then	--小米
				return 6;
			elseif apiId == 15 then	--360
				return 9;
			elseif apiId == 13 then --oppo
				return 10;
			elseif apiId == 14 then --安智
				return 11;
			elseif apiId == 3 or apiId == 34 then --UC、豌豆荚
				return 12;
			elseif apiId == 11 then --魅族
				return 13;
			elseif apiId == 10 or apiId == 20 then --联想
				return 15;
			elseif apiId == 35 then --酷派
				return 16
			elseif apiId == 21 or apiId == 22 or apiId == 24 or apiId == 25 then --应用宝米大师
				return 17
			elseif apiId == 2 then --4399
				return 18;
			elseif apiId == 47 then  --qq大厅
				return 19;
			elseif apiId == 101 then  --qq大厅电脑版
				return 20;
			elseif apiId == 49 then --三星
				return 21;
			elseif apiId == 29 then --美图
				return 22;
			elseif apiId == 7 then --华为
				return 23;
			elseif apiId == 44 then --点游
				return 24;
			elseif apiId >101 and apiId < 125 then
				return 25;
			elseif apiId == 32 then --金立
				return 26;
			end
		end
	end

	return 0;
end

function OnlyTPPay(apiId)
	local t_ApiIds = {
		3,
		11,
		21,
		47,
		44,
		34,
		60,
		61,
		85,
		86,
		89
	}

	for k, v in pairs(t_ApiIds) do
		if apiId == v then
			return true;
		end
	end

	return false;
end

--payType 0短信支付 1第三方支付()(官方版本 0是微信支付 1是支付宝支付)
function ChargeMiniCoins(name, money, tradeid)	
	local payType = 0;
	local apiId = ClientMgr:getApiId();
	if IsBetaEnv() then
		ShowGameTips(GetS(3765), 3);
		return 0;
	end

	--查看是否屏蔽充值
	if  ns_version and ns_version.recharge and ns_version.recharge.close_list then
		local apiid_ = ',' .. ClientMgr:getApiId() .. ',';
		if  string.find( ',' .. ns_version.recharge.close_list .. ',', apiid_ ) then		
			if  IsOverseasVer() then
				ShowGameTips(GetS(4519), 3);
			else
				ShowGameTips(GetS(4849), 3);
			end
			return 0
		end
	end
	--更换新的支付SDK
	---if apiId == 121 then	
			--AccountManager:data_update();
			--http_openBrowserUrl('http://cz.4399.com/?ac=paygame&unionid=70077&uname='..ClientMgr:getEnterParam("username"));
			---return;
	if apiId == 122  then
			AccountManager:data_update();
			http_openBrowserUrl('http://pay.web.7k7k.com/mnsj?s=1&uid='..ClientMgr:getEnterParam("userid"));
			return;
	elseif apiId == 123  then
			AccountManager:data_update();
			http_openBrowserUrl("http://web.2144.cn/orders/index/gid/190/ssid/1");
			return;
	elseif apiId == 124 then
			AccountManager:data_update();
			http_openBrowserUrl('https://www.feihuo.com/pay/index/slug/mnsj/sid/1/pay_user/'..ClientMgr:getEnterParam("username"));
			return;
	elseif apiId == 125 then
			AccountManager:data_update();
			http_openBrowserUrl('http://niu.xunlei.com/page_router.html?page=pay&gameno=mnsj&sid=1&ufrom='..ClientMgr:getEnterParam("username"));
			return;
	elseif apiId == 126 then
			AccountManager:data_update();
			ClientMgr:go360PayUrl('http://pay.wan.360.cn/order.html?gkey=mnsj&skey=S1&qid='..ClientMgr:getEnterParam("qid"));
			return;
	elseif apiId == 127 then
			AccountManager:data_update();
			http_openBrowserUrl('http://touch.aipai.com/game/charge/frame?code=10100&server=1&uid='..ClientMgr:getEnterParam("username"));
			return;
	elseif apiId == 102 then
			AccountManager:data_update();
			ClientMgr:SendProductPayInfoToWeGameSDK(tradeid,name,money);
			local orderstring = ClientMgr:getEnterParam("order_new");
			ShowLoadingIndicator();
			if orderstring ~="" then
				AccountManager:wegame_order_new(orderstring);
				for i=1,15 do
					if ClientMgr:WeGamePayWindowShow() then
						while true do
							if ClientMgr:WeGamePayWindowShow() == false then
								HideLoadingIndicator();
								return;
							end
							threadpool:wait(0.1);
						end
					end
					threadpool:wait(1);
				end
				HideLoadingIndicator();
			else
				ShowGameTips("orderstring is nil",3);
			end
			HideLoadingIndicator();
			return;
	elseif apiId == 402 then
			AccountManager:data_update();
			ClientMgr:SendProductPayInfoToSteam(tradeid,name,money);
			local orderstring = ClientMgr:getEnterParam("steam_order_new");
			ShowLoadingIndicator();
			if orderstring ~="" then
				if AccountManager:steam_order_new(orderstring) then
					for i=1,15 do
						if ClientMgr:SteamTranWindowClose() == true then
							HideLoadingIndicator();
							return;
						end
						threadpool:wait(1);
					end
					ShowGameTips(GetS(724),3);
				else
					ShowGameTips(GetS(727),3);
				end
			else 
				ShowGameTips("orderstring is nil",3);
			end
			HideLoadingIndicator();
			return;
	elseif apiId == 128 then
			AccountManager:data_update();
			http_openBrowserUrl('http://pay.game.iqiyi.com/gamepay/game_pay_main/index?g_id=6765');
			return;
	end
	
	if ClientMgr:hasTPPay() then 
		if apiId == 1 or IsMiniCps(apiId) then	--官网的特殊处理
			--打开选择界面
			SetPayInfo(name, money, tradeid);
			getglobal("ChoosePayTypeFrame"):Show();
			return;
		end

		if apiId == 15 and ClientMgr:getImsi()==3 then  --360包不支持电信支付
			payType = 1;
		elseif OnlyTPPay(apiId) then	--九游、腾讯、点游...的特殊处理
			payType = 1;
		else
			if money > 30 or ClientMgr:getImsi() == 0 or (ClientMgr:getImsi() == 1 and not SupportMobilePay()) then
				payType = 1;
			else
				--打开选择界面
				SetPayInfo(name, money, tradeid);
				getglobal("ChoosePayTypeFrame"):Show();
				return;
			end
		end
	else
		if apiId ~= 4 and apiId ~= 5 and apiId ~= 6 and (not IsIosPlatform()) then 									--提示没有移动短信支付（咪咕、沃商店、爱游戏、苹果除外）
			if ClientMgr:getImsi() == 0 then
				ShowGameTips(GetS(967), 3)
				return
			elseif ClientMgr:getImsi() == 1 then
				ShowGameTips(GetS(885), 3)
				return
			end
		end
	end
	SdkPay(name, money, tradeid, payType);
end

-- lsDoto: 支持移动支付 return true; else return false;
function SupportMobilePay()
	local apiId = ClientMgr:getApiId();
	local apiIdArray = {6, 13} 					-- 支持移动支付的渠道号(咪咕自渠道除外)
	for k, v in ipairs(apiIdArray) do
		if apiId == v then
			return true
		end
	end
	return false
end

--获取联通计费点
function GetBusinessCode(tradeid)
	if tradeId == 12 then
		return "001";
	elseif tradeId == 14 then
		return "003";
	elseif tradeId == 15 then
		return "004";
	elseif tradeId == 16 then
		return "005";
	else
		return "001";
	end
end
local chargeMoney = 0;

function SdkPay(name, money, tradeid, type)

	if AccountManager.recharge_retry then
		local code, miniCoin = AccountManager:recharge_retry() -- 为防止由于网络问导致的订单丢失，支付前调用服务器接口检测一下
		if code ~= 0 then
			print("AccountManager:recharge_retry() code:", code)
			ShowGameTips(GetS(1019))
		return
		elseif miniCoin ~= 0 then
			print("AccountManager:recharge_retry() miniCoin:", miniCoin)
			ShowGameTips(GetS(1018, miniCoin))
			return
	end
	end

	local apiId = ClientMgr:getApiId();
	
	if apiId == 2 and not IsTPLogin() then	--4399需要登录才能充值
		StorePayInfo.OnePayInfo = {Name = name, Money = money, TradeId = tradeid, Type = type};
		TP4399LoginType = 2;
		ClientMgr:sdkLogin();
	end

	if type == 0 then		
		if ClientMgr:getVersionParamInt("SmsPay", 1) ~= 1 then
			local text = GetS(781);
			if apiId == 1 or IsMiniCps(apiId) then
				text = GetS(785);
			end
			ShowGameTips(text, 3);
			return;
		end
	elseif type == 1 then
		if ClientMgr:getVersionParamInt("SdkPay", 1) ~= 1 then
			local text = GetS(782);
			if apiId == 1 or IsMiniCps(apiId) then
				text = GetS(786);
			end
			ShowGameTips(text, 3);
			return;
		end
	elseif type == 2 then
		if ClientMgr:getVersionParamInt("QQWalletPay", 1) ~= 1 and (apiId == 1 or IsMiniCps(apiId)) then
			text = GetS(3578);
			ShowGameTips(text, 3);
			return;
		end
	end
	
	curPayMode = 0;
	local serverNotify = GetServerNotify(type);
	local businessCode = GetBusinessCode(tradeid);
	
	payProductId = tradeid;

	Log("SdkManager:pay");
	local ret = SdkManager:pay(name, money, tradeid, type, serverNotify, businessCode);
	chargeMoney = money;
	Log("SdkManager:pay return:"..tostring(ret));
	if ret == -999 then
		ShowGameTips(GetS(534), 3);
	elseif ret == 0 then
		WaitShowPayMessageBox = 1;
	elseif ret == 1001 then
        --实名认证
	else
		ShowGameTips(GetS(631), 3);
	end
end

function StatisticsOnChargeSuccess(sid)
	Log("kekeke StatisticsOnChargeSuccess sid:"..sid);
	ClientMgr:statisticsOnChargeSuccess(sid);

	if	SelectStoreType == 5 and getglobal("StoreFrameMiniCoin"):IsShown()	then
		if	statisticID ~=nil and statisticStr ~= nil	then				--跳转充值界面充值
			statisticsGameEvent(statisticID,"%s",statisticStr,"%d",chargeMoney);
		else										--直接充值界面充值
			statisticsGameEvent(3000,"%d",chargeMoney)
		end
	else
		if statisticID ~=nil and statisticStr ~= nil	then
			statisticsGameEvent(statisticID,"%s",statisticStr,"%d",chargeMoney);--直接充值
		end
	end

	if ClientMgr:getApiId() == 345 or ClientMgr:getApiId()==303 then
		if chargeIndex == 1	then
			ClientMgr:AppsFlyerStatisticsGameEvent("order_1","price",chargeMoney);
		elseif chargeIndex == 2	then
			ClientMgr:AppsFlyerStatisticsGameEvent("order_5","price",chargeMoney);
		elseif chargeIndex == 3	then
			ClientMgr:AppsFlyerStatisticsGameEvent("order_10","price",chargeMoney);
		elseif chargeIndex == 4	then
			ClientMgr:AppsFlyerStatisticsGameEvent("order_20","price",chargeMoney);
		elseif chargeIndex == 5	then
			ClientMgr:AppsFlyerStatisticsGameEvent("order_50","price",chargeMoney);
		elseif chargeIndex == 6	then
			ClientMgr:AppsFlyerStatisticsGameEvent("order_100","price",chargeMoney);
		end
		if not AccountManager:is_ever_recharge() then
			ClientMgr:AppsFlyerStatisticsGameEvent("first_purchase","price",chargeMoney);
		end
	end

	statisticID = nil;
	statisticStr = nil;
	chargeMoney = 0;
	chargeIndex = 0;
end

function BuyMiniCoin(index)
	if AccountManager:getAccountData():isPaying() then
		ShowGameTips(GetS(534), 3);
		return;
	end
	
	if index > 0 then
		chargeIndex = index;--appsflyerStatistics;
		local cost = t_MiniCoinList[index].Cost;
		payMiniCoinNum = t_MiniCoinList[index].Num;
		ChargeMiniCoins(t_MiniCoinList[index].Name, cost, t_MiniCoinList[index].ID);
	end
end

function OnQRCode(type, qrcode)
	Log("kekeke OnQRCode type:"..type.."  QRcode:"..qrcode);
	if type == 1 then
		local pngPath = "data/http/thumbs/alipayqrcode.png_"
		if QRCode:EncodeStringToPngFile(qrcode, pngPath, 8, LuaColorRGBA(124, 98, 72, 255), LuaColorRGBA(0, 0, 0, 0)) then
			getglobal("QRCodeFrameBkg"):SetTexture(pngPath);
			getglobal("QRCodeFrame"):Show();
		end
	end
end

-------------------------------------BuyRideShowFrame-------------------------------
local RideViewScale = 0.2
local RideViewAddScale = 0.1;
function BuyRideShowFrameConfirmBtn_OnClick()
	Log("BuyRideShowFrameConfirmBtn_OnClick:");
	if getglobal("HomeChestFrame"):IsShown()	then
		PreFrameIsHomechest = true;
		getglobal("HomeChestFrame"):Hide();
		getglobal("BuyRideShowFrame"):Hide();
		SelectStoreType = 2;
		
		if not getglobal("NewStoreFrame"):IsShown() then
			getglobal("NewStoreFrame"):Show()
		end

		if not getglobal("StoreFrameRide"):IsShown() then
			Log("ShowRideFrame:");
			getglobal("NewStoreFrame"):Show();
			ClientMgr:statisticsGameEvent("OpenStoreFrame", "打开的面板", "商店坐骑");
		end
	else
		ShowGameTips(GetS(397), 3);	
		getglobal("BuyRideShowFrame"):Hide();
	end
end

function BuyRideShowFrameShareBtn_OnClick()
	--LLDO:13岁保护模式特殊处理: 不让点击, 点击飘字
	if IsProtectMode() then
		ShowGameTips(GetS(20211), 3);
		return;
	end
	
	local id = 0;
	local horseId =	getglobal("BuyRideShowFrame"):GetClientUserData(0);
	if horseId > 0 then
		local level = AccountManager:getAccountData():getHorseLevel(horseId);
		id = horseId+level;
	end

	local horseName = getglobal("BuyRideShowFrameName"):GetText();
	local shareUrl = GetBaseShareUrl() .. "?type=ride&i=" .. tostring(CurSelectRideIndex);
	local shareTitle = ""
	local shareContent = GetS(1502, horseName);
	StartShareOnGetItem('ride', id, shareUrl, shareTitle, shareContent);
end

function BuyRideShowFrame_OnLoad()
	this:setUpdateTime(0.05);
end

--type 1解锁 2升级
function SetBuyRideShowFrame(storeHorseDef, type)
	local title = getglobal("BuyRideShowFrameTitle");
	local Name = getglobal("BuyRideShowFrameName");
	local realId = storeHorseDef.BaseHorseID+storeHorseDef.Level-1;
	if not IsPreviw then
		realId = realId + 1;
	end
	if getglobal("HomeChestFrame"):IsShown()	then
		local horse = UIActorBodyManager:getHorseBody(realId,false);
		horse:detachUIModelView(getglobal("StoreFrameRoleView"));
	else
		local horse = UIActorBodyManager:getHorseBody(realId);
		horse:detachUIModelView(getglobal("StoreFrameRoleView"));
	end	
	local monsterDef = DefMgr:getMonsterDef(storeHorseDef.BaseHorseID+storeHorseDef.Level);
	if storeHorseDef ~= nil and monsterDef ~= nil then
		local text = ""
		if type == 1 then
			text = GetS(632)..monsterDef.Name.."！";
		else
			text = GetS(633)..monsterDef.Name.."！";
		end
		title:SetText(text);
		Name:SetText(monsterDef.Name);
	end

	local BuyRideShowFrameView 	= getglobal("BuyRideShowFrameView");
	getglobal("BuyRideShowFrame"):SetClientUserData(0, storeHorseDef.BaseHorseID);
	BuyRideShowFrameView:playActorAnim(100108,0);
	BuyRideShowFrameView:stopEffect(1038, 0);
	BuyRideShowFrameView:addBackgroundEffect("particles/shop_unlock.ent", 0, 80, 150);
	RideViewScale = 0.2;
	getglobal("BuyRideShowFrameEffect"):SetSize(600*RideViewScale, 360*RideViewScale);
	if getglobal("HomeChestFrame"):IsShown()	then
		local horse = UIActorBodyManager:getHorseBody(storeHorseDef.BaseHorseID+storeHorseDef.Level,false);
		horse:attachUIModelView(BuyRideShowFrameView, 0, false);
		horse:setScale(1.0*RideViewScale);
	else
		local horse = UIActorBodyManager:getHorseBody(storeHorseDef.BaseHorseID+storeHorseDef.Level);
		horse:attachUIModelView(BuyRideShowFrameView, 0, false);
		horse:setScale(1.0*RideViewScale);
	end
	-- BuyRideShowFrameView:setActorScale(1.2*RideViewScale, 1.2*RideViewScale, 1.2*RideViewScale);
	ClientMgr:playSound2D("sounds/ui/info/shop_unlock.ogg", 1);

	if not getglobal("BuyRideShowFrame"):IsShown() then
		getglobal("BuyRideShowFrame"):Show();
	end

	getglobal("BuyRideShowFrameView"):setRotateAngle(40);
end

function BuyRideShowFrame_OnShow()
	if ClientMgr:isShareEnabled() then
		getglobal("BuyRideShowFrameConfirmBtn"):SetPoint("bottom", "BuyRideShowFrame", "bottom", 105, -45);
		getglobal("BuyRideShowFrameShareBtn"):SetPoint("bottom", "BuyRideShowFrame", "bottom", -105, -45);
	else
		getglobal("BuyRideShowFrameShareBtn"):Hide();
	end
end

function BuyRideShowFrame_OnHide()
	local BuyRideShowFrameView = getglobal("BuyRideShowFrameView");
	local StoreFrameRoleView = getglobal("StoreFrameRoleView");

--	BuyRideShowFrameView:stopEffect(1034, 0);
--	local horseId = t_RideHorseID[CurSelectRideIndex];
	

	if getglobal("NewStoreFrame"):IsShown()	then
		local horseId =	getglobal("BuyRideShowFrame"):GetClientUserData(0);
		if horseId > 0 then
			local level = AccountManager:getAccountData():getHorseLevel(horseId);
			local horse = UIActorBodyManager:getHorseBody(horseId+level);

			horse:detachUIModelView(BuyRideShowFrameView);
			horse:attachUIModelView(StoreFrameRoleView, 0, false);
			horse:setScale(0.7);--StoreFrameRoleView:setActorScale(0.7, 0.7, 0.7);
			StoreFrameRoleView:playEffect(1038, 0);	

			IsPreviw = false;
			UpdateStoreRide(false);	
		end
		getglobal("BuyRideShowFrame"):SetClientUserData(0, 0);
	else
		local horse = BuyRideShowFrameView:getActorbody();
		if horse ~=nil then
			horse:detachUIModelView(BuyRideShowFrameView);
		end
	end

	--LLDO:新商城, 刷新坐骑模型.
	if t_LLIsUseNewStoreRoleFrame and getglobal("NewStoreFrameRide"):IsShown() then
		Log("LLDO: Buy or Update Ride Successfule !! 4634");
		--NewStoreFrame_LeftBtnState(2);
		IsPreviw = false;
		NewStoreFrame_SelectRide(CurSelectRideIndex);
	end
end

function BuyRideShowFrame_OnUpdate()
	if RideViewScale < 1 then		
		RideViewScale = RideViewScale + 0.1;
		RideViewAddScale = RideViewAddScale + 1.0;
	end
	if RideViewScale > 1 then
		RideViewScale = 1;
	end
	getglobal("BuyRideShowFrameEffect"):SetSize(600*RideViewScale, 550*RideViewScale);
	getglobal("BuyRideShowFrameView"):setActorScale(0.65*RideViewScale, 0.65*RideViewScale, 0.65*RideViewScale);
end
---------------------------------------BuyRoleSkinShowFrame--------------------------
local SkinViewScale = 0.2
local SkinViewAddScale = 0.1;
function BuyRoleSkinShowFrameConfirmBtn_OnClick()
	if getglobal("HomeChestFrame"):IsShown()	then
		PreFrameIsHomechest = true;
		getglobal("HomeChestFrame"):Hide();
		getglobal("BuyRoleSkinShowFrame"):Hide();
		if not getglobal("NewStoreFrame"):IsShown() then
			getglobal("NewStoreFrame"):Show()
		end
		if not getglobal("StoreFrameSkin"):IsShown() then
			HideCurShowStoreFrame();		
			SelectStoreType = 7;
			SetStoreFrameLabelTexCheck();
			getglobal("StoreFrameSkin"):Show();

			ClientMgr:statisticsGameEvent("OpenStoreFrame", "打开的面板", "商店皮肤");
		end
	else
		getglobal("BuyRoleSkinShowFrame"):Hide();
	end
end

function BuyRoleSkinShowFrameShareBtn_OnClick()
	--LLDO:13岁保护模式特殊处理: 不让点击, 点击飘字
	if IsProtectMode() then
		ShowGameTips(GetS(20211), 3);
		return;
	end

	local skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);
	local skinModel = getglobal("BuyRoleSkinShowFrame"):GetClientUserData(0);
	local skinName = getglobal("BuyRoleSkinShowFrameName"):GetText();
	local shareUrl = GetBaseShareUrl() .. "?type=skin&i=" .. tostring(skinDef.ID);
	local shareTitle = "";
	local shareContent = GetS(1503, skinName);
	StartShareOnGetItem('skin', skinModel, shareUrl, shareTitle, shareContent);
end

function BuyRoleSkinShowFrame_OnLoad()
	this:setUpdateTime(0.05);
end

function SetRoleSkinShow2UseItem(dayType, id, num)
	getglobal("ExtractPropFrame"):Hide();
	local title = getglobal("BuyRoleSkinShowFrameTitle");
	local Name = getglobal("BuyRoleSkinShowFrameName");
	local skinNum = num or 1;
	local skinDef = DefMgr:getRoleSkinDef(id);
	if skinDef ~= nil then
		local text = ""
		if dayType == 3 then
			text = GetS(907, skinDef.Name);
		else
			local day;
			if dayType == 1 then
				day = 7*skinNum;
			elseif dayType == 4 then
				day = 1*skinNum;
			else
				day = 30*skinNum;
			end
			text = GetS(635, skinDef.Name, day);
		end
		title:SetText(text);
		Name:SetText(skinDef.Name);
	end

	local BuyRoleSkinShowFrameView 	= getglobal("BuyRoleSkinShowFrameView");
	local skinModel = id;
	getglobal("BuyRoleSkinShowFrame"):SetClientUserData(0, skinModel);
	BuyRoleSkinShowFrameView:playActorAnim(100108,0);
	BuyRoleSkinShowFrameView:stopEffect(1038, 0);
	BuyRoleSkinShowFrameView:addBackgroundEffect("particles/shop_unlock.ent", 0, 80, 150);
	SkinViewScale = 0.2;
	getglobal("BuyRoleSkinShowFrameEffect"):SetSize(600*SkinViewScale, 360*SkinViewScale);
	if getglobal("HomeChestFrame"):IsShown()	then
		local player = UIActorBodyManager:getSkinBody(skinModel,false);
		player:attachUIModelView(BuyRoleSkinShowFrameView);
		player:setScale(0.95*SkinViewScale);
	else
		local player = UIActorBodyManager:getSkinBody(skinModel);
		player:attachUIModelView(BuyRoleSkinShowFrameView);
		player:setScale(0.95*SkinViewScale);
	end
	

	getglobal("BuyRoleSkinShowFrame"):Show();
	ClientMgr:playSound2D("sounds/ui/info/shop_unlock.ogg", 1);
end

function SetBuyRoleSkinShowFrameInfo(days)
	local title = getglobal("BuyRoleSkinShowFrameTitle");
	local Name = getglobal("BuyRoleSkinShowFrameName");

	local skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);
	if skinDef ~= nil then
		local text = ""
		if days < 0 then
			text = GetS(907, skinDef.Name);
		else
			text = GetS(635, skinDef.Name, days);
		end
		title:SetText(text);
		Name:SetText(skinDef.Name);
	end

	local BuyRoleSkinShowFrameView 	= getglobal("BuyRoleSkinShowFrameView");
	local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
	getglobal("BuyRoleSkinShowFrame"):SetClientUserData(0, skinModel);
	local player = UIActorBodyManager:getSkinBody(skinModel);
	player:attachUIModelView(BuyRoleSkinShowFrameView);
	BuyRoleSkinShowFrameView:playActorAnim(100108,0);
	BuyRoleSkinShowFrameView:stopEffect(1038, 0);
	BuyRoleSkinShowFrameView:addBackgroundEffect("particles/shop_unlock.ent", 0, 80, 150);
	SkinViewScale = 0.2;
--	SkinViewAddScale = 0.1;
	getglobal("BuyRoleSkinShowFrameEffect"):SetSize(600*SkinViewScale, 360*SkinViewScale);
	player:setScale(0.95*SkinViewScale);--BuyRoleSkinShowFrameView:setActorScale(1.2*SkinViewScale, 1.2*SkinViewScale, 1.2*SkinViewScale);

	getglobal("BuyRoleSkinShowFrame"):Show();
	ClientMgr:playSound2D("sounds/ui/info/shop_unlock.ogg", 1);
end

function BuyRoleSkinShowFrame_OnShow()
	if ClientMgr:isShareEnabled() then
		getglobal("BuyRoleSkinShowFrameConfirmBtn"):SetPoint("bottom", "BuyRoleSkinShowFrame", "bottom", 105, -45);
		getglobal("BuyRoleSkinShowFrameShareBtn"):SetPoint("bottom", "BuyRoleSkinShowFrame", "bottom", -105, -45);
	else
		getglobal("BuyRoleSkinShowFrameShareBtn"):Hide();
	end
end

function BuyRoleSkinShowFrame_OnHide()
	local BuyRoleSkinShowFrameView = getglobal("BuyRoleSkinShowFrameView");
	local StoreFrameRoleView = getglobal("NewSkinInfoRoleView");

	--LLDO:改为新皮肤:NewStoreFrame.
	if getglobal("NewStoreFrame"):IsShown()	then
		local skinModel = getglobal("BuyRoleSkinShowFrame"):GetClientUserData(0);
		if skinModel > 0 then
			Log("BuyRoleSkinShowFrame_OnHide: 111");

			--1. 先解除绑定
			local player = UIActorBodyManager:getSkinBody(skinModel, false);
			player:detachUIModelView(BuyRoleSkinShowFrameView);

			--2. 再绑定
			if getglobal("NewSkinInfo"):IsShown() then
				--刷新皮肤详情页
				Log("BuyRoleSkinShowFrame_OnHide: 222");
				UpdateNewSkinInfo();
			else
				--刷新皮肤商城
				Log("BuyRoleSkinShowFrame_OnHide: 333");
				NewStoreFrameSkin_GropItemLayout(1);
			end
		end

		getglobal("BuyRoleSkinShowFrame"):SetClientUserData(0, 0);
	else
		local player = BuyRoleSkinShowFrameView:getActorbody();
		if player ~= nil then
			player:detachUIModelView(BuyRoleSkinShowFrameView);
		end
	end
end

function BuyRoleSkinShowFrame_OnUpdate()
	if SkinViewScale < 1 then		
		SkinViewScale = SkinViewScale + 0.1;
	--	SkinViewAddScale = SkinViewAddScale + 1.0;
	end
	if SkinViewScale > 1 then
		SkinViewScale = 1
	end
	getglobal("BuyRoleSkinShowFrameEffect"):SetSize(600*SkinViewScale, 360*SkinViewScale);
	getglobal("BuyRoleSkinShowFrameView"):setActorScale(0.95*SkinViewScale, 0.95*SkinViewScale, 0.95*SkinViewScale);
end

----------------------------------------UnlockRoleShowFrame----------------------------------------------------------
local RoleViewScale = 0.2
local RoleViewAddScale = 0.1;
function UnlockRoleShowFrameConfirmBtn_OnClick()
	Log("UnlockRoleShowFrameConfirmBtn_OnClick:");
	if getglobal("HomeChestFrame"):IsShown()	then
		PreFrameIsHomechest = true;
		getglobal("HomeChestFrame"):Hide();
		getglobal("UnlockRoleShowFrame"):Hide();
		if not getglobal("NewStoreFrame"):IsShown() then
			getglobal("NewStoreFrame"):Show()
		end
		if not getglobal("StoreFrameRole"):IsShown() then
			HideCurShowStoreFrame();		
			SelectStoreType = 1;
			SetStoreFrameLabelTexCheck();
			getglobal("StoreFrameRole"):Show();

			ClientMgr:statisticsGameEvent("OpenStoreFrame", "打开的面板", "商店角色");
		end
	else
		getglobal("UnlockRoleShowFrame"):Hide();

		--LLDO:刷新模型
		if t_LLIsUseNewStoreRoleFrame and getglobal("NewStoreFrameRole"):IsShown() then
			Log("LLDO: Update!!");
			NewStoreFrame_SelectRoleHandle(CurSelectStoreRoleIndex);
		end
	end
end

function UnlockRoleShowFrameShareBtn_OnClick()
	--LLDO:13岁保护模式特殊处理: 不让点击, 点击飘字
	if IsProtectMode() then
		ShowGameTips(GetS(20211), 3);
		return;
	end

	local model = getglobal("UnlockRoleShowFrame"):GetClientUserData(0);
	local roleName = getglobal("UnlockRoleShowFrameName"):GetText();
	local shareUrl = GetBaseShareUrl() .. "?type=role&i=" .. tostring(CurSelectStoreRoleIndex);
	local shareTitle = "";
	local shareContent = GetS(1503, roleName);
	StartShareOnGetItem('role', model, shareUrl, shareTitle, shareContent);
end

function UnlockRoleShowFrame_OnLoad()
	this:setUpdateTime(0.05);
end

--type 1解锁角色 2激活天赋 3升级天赋
function SetUnlockRoleShowFremInfo(type)
	local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
	local geniusLv = AccountManager:getAccountData():getGenuisLv(model);
	local roleDef = DefMgr:getRoleDef(model, geniusLv);

	local UnlockRoleShowFrameView 	= getglobal("UnlockRoleShowFrameView");
	local player = UIActorBodyManager:getRoleBody(model-1);
	getglobal("UnlockRoleShowFrame"):SetClientUserData(0, model);
	if roleDef ~= nil then
		player:attachUIModelView(UnlockRoleShowFrameView);
		UnlockRoleShowFrameView:playActorAnim(100100,0);

		local title	= getglobal("UnlockRoleShowFrameTitle");
		local name	= getglobal("UnlockRoleShowFrameName");
		local desc	= getglobal("UnlockRoleShowFrameDesc");

		if type == 1 then		
			name:Show();
			desc:Hide();
			name:SetText(roleDef.Name);
			title:SetText(GetS(908)..roleDef.Name.."！");
		else
			local text = roleDef.GeniusName;
			name:Hide();
			desc:Show();
			desc:SetText(text);
			title:SetText(GetS(909)..roleDef.Name.."("..roleDef.GeniusName..")".."！");
		end
	end

	UnlockRoleShowFrameView:stopEffect(1038, 0);
	UnlockRoleShowFrameView:addBackgroundEffect("particles/shop_unlock.ent", 0, 80, 150);
	UnlockRoleShowFrameView:playActorAnim(100108, 0);
	RoleViewScale = 0.2;
	RoleViewAddScale = 0.1;
--	getglobal("UnlockRoleShowFrameEffect"):SetSize(600*RoleViewScale, 360*RoleViewScale);
	player:setScale(RoleViewScale);
	if not getglobal("UnlockRoleShowFrame"):IsShown() then
		getglobal("UnlockRoleShowFrame"):Show();
	end
end

function SetUnlockRoleShowFremInfo2(unlockModelID,geniusLv)
	local roleDef = DefMgr:getRoleDef(unlockModelID, geniusLv);
	local UnlockRoleShowFrameView 	= getglobal("UnlockRoleShowFrameView");
	local player = UIActorBodyManager:getRoleBody(unlockModelID-1,false);
	getglobal("UnlockRoleShowFrame"):SetClientUserData(0, unlockModelID);
	if roleDef ~= nil then
		player:attachUIModelView(UnlockRoleShowFrameView);
		UnlockRoleShowFrameView:playActorAnim(100100,0);

		getglobal("UnlockRoleShowFrameName"):Show();
		getglobal("UnlockRoleShowFrameDesc"):Hide();
		getglobal("UnlockRoleShowFrameName"):SetText(roleDef.Name);
		getglobal("UnlockRoleShowFrameTitle"):SetText(GetS(908)..roleDef.Name.."！");
	end

	UnlockRoleShowFrameView:stopEffect(1038, 0);
	UnlockRoleShowFrameView:addBackgroundEffect("particles/shop_unlock.ent", 0, 80, 150);
	UnlockRoleShowFrameView:playActorAnim(100108, 0);
	RoleViewScale = 0.2;
	RoleViewAddScale = 0.1;
--	getglobal("UnlockRoleShowFrameEffect"):SetSize(600*RoleViewScale, 360*RoleViewScale);
	player:setScale(RoleViewScale);
	if not getglobal("UnlockRoleShowFrame"):IsShown() then
		getglobal("UnlockRoleShowFrame"):Show();
	end
end

function UnlockRoleShowFrame_OnShow()
	ClientMgr:playSound2D("sounds/ui/info/shop_unlock.ogg", 1);

	if ClientMgr:isShareEnabled() then
		getglobal("UnlockRoleShowFrameConfirmBtn"):SetPoint("bottom", "UnlockRoleShowFrame", "bottom", 105, -45);
		getglobal("UnlockRoleShowFrameShareBtn"):SetPoint("bottom", "UnlockRoleShowFrame", "bottom", -105, -45);
	else
		getglobal("UnlockRoleShowFrameShareBtn"):Hide();
	end
end

function UnlockRoleShowFrame_OnHide()
	local UnlockRoleShowFrameView = getglobal("UnlockRoleShowFrameView");
	local StoreFrameRoleView = getglobal("StoreFrameRoleView");

--	UnlockRoleShowFrameView:stopEffect(1034, 0);
	if getglobal("NewStoreFrame"):IsShown()	then
		local model = getglobal("UnlockRoleShowFrame"):GetClientUserData(0);
		if model > 0 then
			Log("getRoleBody2")
			local player = UIActorBodyManager:getRoleBody(model-1);

			player:detachUIModelView(UnlockRoleShowFrameView);
			player:attachUIModelView(StoreFrameRoleView, 0, false);
			player:setScale(1.2);
			StoreFrameRoleView:playEffect(1038, 0);
		end
		getglobal("UnlockRoleShowFrame"):SetClientUserData(0, 0);
	else
		local player = UnlockRoleShowFrameView:getActorbody();
		if player ~= nil 	then
			player:detachUIModelView(UnlockRoleShowFrameView);
		end
	end
end

function UnlockRoleShowFrame_OnUpdate()	
	if RoleViewScale < 1 then		
		RoleViewScale = RoleViewScale + 0.1;
		RoleViewAddScale = RoleViewAddScale + 1.0;
	end
	if RoleViewScale > 1 then
		RoleViewScale = 1
	end
--	getglobal("UnlockRoleShowFrameEffect"):SetSize(600*RoleViewScale, 550*RoleViewScale);
	getglobal("UnlockRoleShowFrameView"):setActorScale(1.0*RoleViewScale, 1.0*RoleViewScale, 1.0*RoleViewScale);
end

-----------------------------------------------------------------------------------------------------------------------------------
function UpdateStoreBoxPlane()
	local row = 3;
	local plane = nil;
	if SelectStoreType == 4 then
		row = math.ceil(#(t_PropList)/2);
		plane = getglobal("PropBoxPlane");
		if row <= 4 then
			row = 4;
		end
		if  plane ~= nil then
			plane:SetSize(972, row*133);
		end
	elseif SelectStoreType == 5 then
		row = math.ceil(#(t_MiniCoinList)/2);
		plane = getglobal("MiniCoinBoxPlane");
		if row <= 4 then
			row = 4;
		end
		if  plane ~= nil then
			plane:SetSize(972, row*133);
		end
	elseif SelectStoreType == 6 then
		row = math.ceil(#(t_StashProp)/2);
		plane = getglobal("StashBoxPlane");
		if row <= 3 then
			row = 4;
		end
		if  plane ~= nil then
			plane:SetSize(972, row*133);
		end
	end	
end

----------------------------------------StoreFrameRoleDetailTips--------------------------------
function UpdateRoleDetailTips(model)
	local genuisLv = AccountManager:getAccountData():getGenuisLv(model);
	local text = "#c00ff00"..GetS(374).."#n\n";
	for i=1, 2 do
		local roleDef = DefMgr:getRoleDef(model, i)
		if roleDef ~= nil then
			if genuisLv >= i then
				text = text.."#c00ff00"..roleDef.GeniusName.."："..roleDef.GeniusDesc.."("..GetS(637)..")#n\n";
			else
				text = text..roleDef.GeniusName.."："..roleDef.GeniusDesc.."\n";
			end 
		end
	end
	
	getglobal("StoreFrameRoleDetailTipsDesc"):SetText(text, 96, 96, 96);
	local lines = getglobal("StoreFrameRoleDetailTipsDesc"):GetTextLines();
	
	getglobal("StoreFrameRoleDetailTipsChenDi"):SetSize(440, lines*33+30);
	getglobal("StoreFrameRoleDetailTipsDesc"):resizeRichHeight(lines*33);


	getglobal("StoreFrameRoleDetailTips"):Show();
end

function StoreFrameRoleDetailTips_OnClick()
	getglobal("StoreFrameRoleDetailTipsDesc"):clearHistory();
	getglobal("StoreFrameRoleDetailTipsDesc"):Clear();
	getglobal("StoreFrameRoleDetailTips"):Hide();
end

---------------------------------------------------StoreFrameSkinDetailTips------------------------------------------
function GetEffectInfo2SkinDef(skinDef, index)
	if index == 1 then
		return skinDef.EffectIcon1, skinDef.EffectDesc1;
	elseif index == 2 then
		return skinDef.EffectIcon2, skinDef.EffectDesc2;
	elseif index == 3 then
		return skinDef.EffectIcon3, skinDef.EffectDesc3;
	elseif index == 4 then
		return skinDef.EffectIcon4, skinDef.EffectDesc4;
	elseif index == 5 then
		return skinDef.EffectIcon5, skinDef.EffectDesc5;
	end
end

function UpdateSkinDetailTips(skinDef)
	local effectNum = 0;
	for i=1, 5 do
		local iconName, effectDesc = GetEffectInfo2SkinDef(skinDef, i);
		if iconName ~= nil and iconName ~= "" then
			effectNum = effectNum + 1;
			local icon = getglobal("StoreFrameSkinDetailTipsEffectIcon"..effectNum);
			local desc = getglobal("StoreFrameSkinDetailTipsEffectDesc"..effectNum);

			icon:SetTexture("ui/skineffecticons/"..iconName..".png");
			desc:SetText(effectDesc);
		end
	end

	for i=1, 5 do
		local icon = getglobal("StoreFrameSkinDetailTipsEffectIcon"..i);
		local desc = getglobal("StoreFrameSkinDetailTipsEffectDesc"..i);
		if i > effectNum then
			icon:Hide();
			desc:Hide();
		else
			icon:Show();
			desc:Show();
		end
	end

	getglobal("StoreFrameSkinDetailTipsChenDi"):SetSize(440, 50+effectNum*40);
	getglobal("StoreFrameSkinDetailTips"):Show();
end

function StoreFrameSkinDetailTips_OnClick()
	getglobal("StoreFrameSkinDetailTips"):Hide();
end

--------------------------------------------RideSkillDetailTips----------------------------------
function UpdateRideSkillDetailTips(skillId)
	local horseAbilityDef = DefMgr:getHorseAbilityDef(skillId);
	if horseAbilityDef ~= nil then
		getglobal("RideSkillDetailTipsName"):SetText(horseAbilityDef.Name);
		getglobal("RideSkillDetailTipsDesc"):SetText(horseAbilityDef.Desc, 255, 255, 255);
		
		local lines = getglobal("RideSkillDetailTipsDesc"):GetTextLines();
		getglobal("RideSkillDetailTipsDesc"):resizeRichHeight(lines*32);
		getglobal("RideSkillDetailTipsChenDi"):SetSize(440, 65+lines*31);

		getglobal("RideSkillDetailTips"):Show();
	end	
end

function RideSkillDetailTips_OnClick()
	getglobal("RideSkillDetailTipsDesc"):clearHistory();
	getglobal("RideSkillDetailTipsDesc"):Clear();
	getglobal("RideSkillDetailTips"):Hide();
end

------------------------------RechargeHelpFrame---------------------
function RechargeHelpFrame_OnShow()
	if ClientMgr:getApiId() == 3 or ClientMgr:getApiId() == 34 then
		getglobal("RechargeHelpFrameDesc"):SetText(GetS(1087), 98, 65, 48);
	else
		getglobal("RechargeHelpFrameDesc"):SetText(GetS(726), 98, 65, 48);
	end
end
function RechargeHelpFrameCloseBtn_OnClick()
	getglobal("RechargeHelpFrame"):Hide();
end
-----------------StoreItemRecycleFrame--------------------
function StoreItemRecycleInfo(itemId)
	getglobal("StoreItemRecycleFrame"):SetClientID(itemId);
	local recycleDef = DefMgr:getRecycleDef(itemId);
	local itemDef = DefMgr:getItemDef(itemId);
	if recycleDef == nil or itemDef == nil then return end

	local num = AccountManager:getAccountData():getAccountItemNum(itemId);
	for i=1, Max_Recycle_Get do
		local icon 	= getglobal("StoreItemRecycleFrameIcon"..i);
		local price 	= getglobal("StoreItemRecycleFramePrice"..i);
		
		if recycleDef.GetID[i-1] > 0 then
			SetItemIcon(icon, recycleDef.GetID[i-1]);
			price:SetText(recycleDef.GetNum[i-1]*num);
			icon:Show();
			price:Show();
		else
			icon:Hide();
			price:Hide();
		end
	end

	local icon = getglobal("StoreItemRecycleFrameRecycleIcon");
	SetItemIcon(icon, itemId);
	local text = "#cca7c00"..itemDef.Name.."#n"..GetS(3574)
	getglobal("StoreItemRecycleFrameTips2"):SetText(text, 98, 65, 48);

	if not getglobal("StoreItemRecycleFrame"):IsShown() then
		getglobal("StoreItemRecycleFrame"):Show();
	end
end

function StoreItemRecycleFrameLeftBtn_OnClick()
	getglobal("StoreItemRecycleFrame"):Hide();
	getglobal("ExtractPropFrame"):Hide();	--LLDO:也隐藏
end

function StoreItemRecycleFrameRightBtn_OnClick()
	getglobal("StoreItemRecycleFrame"):Hide();

	local itemId = getglobal("StoreItemRecycleFrame"):GetClientID();
	
	local hasNum = AccountManager:getAccountData():getAccountItemNum(itemId);
	local itemDef = DefMgr:getItemDef(itemId);
	if itemDef ~= nil and itemDef.Quality == 3 then
		local text = GetS(3805, itemDef.Name);					
		StoreMsgBox(6, text, GetS(886), itemId, hasNum, hasNum);
		getglobal("StoreMsgboxFrame"):SetClientUserData(0, itemId);
		getglobal("StoreMsgboxFrame"):SetClientString( "确认回收" );
	else
		RecycleItem(itemId);
 	end
end

function RecycleItem(itemId)
	local recycleDef = DefMgr:getRecycleDef(itemId);
	if recycleDef == nil then return end

	local hasNum = AccountManager:getAccountData():getAccountItemNum(itemId);
	if AccountManager:getAccountData():notifyServerOpItemReclaim(itemId, hasNum) == 0 then
		local getText = "";
		local hasGetExp = false
		for i=1, Max_Recycle_Get do
			local GetItemDef = DefMgr:getItemDef(recycleDef.GetID[i-1]);
			if GetItemDef ~= nil and recycleDef.GetID[i-1] > 0 then
				local num = recycleDef.GetNum[i-1] * hasNum;
				ShowGameTips(GetS(3800, GetItemDef.Name, num), 3);
				getText = getText..GetItemDef.Name.."×"..num.."  ";
				if recycleDef.GetID[i-1] == 10001 then
					hasGetExp = true;
				end
			end
		end
		LoadStashPropList();
		UpdateStashProp();
		getglobal("ExtractPropFrame"):Hide();
		if hasGetExp and getglobal("HomeChestFrame"):IsShown() then
			HomeChestMgr:requestChestTreeReq(AccountManager:getUin());
		end

		--统计回收事件
		local itemDef = DefMgr:getItemDef(itemId);
		if itemDef ~= nil then
			ClientMgr:statisticsGameEvent("ItemRecycleEvent", "道具回收", itemDef.Name, "回收获得", getText);
		end
	end
end


-- 获取当前UI的上下文
function GetUIContextOfStore()
    return {
        t_StorePlayerIndices = t_StorePlayerIndices,
        CurSelectStoreRoleIndex = CurSelectStoreRoleIndex,
		t_CanShowSkinDef = t_CanShowSkinDef,
		CurSelectStoreSkinIndex = CurSelectStoreSkinIndex,
		t_PropList = t_PropList,
		BuyItemIndex = BuyItemIndex,
		t_RideHorseID = t_RideHorseID,
		CurSelectRideIndex = CurSelectRideIndex,
		CanExtractItem = CanExtractItem,
		ExtractItemIndexId = ExtractItemIndexId,
    }
end 

function showPayQrFrame(id)
		getglobal("PayQrFrameBkg"):SetTexture("QrTarget.png");	
		getglobal("PayQrFrameBkg2"):SetTexture("QrTarget2.png");
		getglobal("PayQrFrame"):Show();

		
		for i=1, #(t_MiniCoinList) do
			if t_MiniCoinList[i].ID == id then
				getglobal("PayQrFrameName2"):SetText(t_MiniCoinList[i].Cost);
				getglobal("PayQrFrameName"):SetText(t_MiniCoinList[i].Cost);
				return;
			end		
		end		
end

function ConfirmPayQrFrameCloseBtn_OnClick()
	getglobal("PayQrFrameBkg"):SetTexture("ui/white.png");
	getglobal("PayQrFrameBkg2"):SetTexture("ui/white.png");
	getglobal("PayQrFrame"):Hide();
end 



--------------------------------------------------	LLDO: 新商城: begin----------------------------------------------------------
function NewStoreFrameCloseBtn_OnClick()
	HideStashChipClassificationDropFrame();
	HideStashChipRecycleAllFrame();
	getglobal("NewStoreFrame"):Hide();
	IsResetTempSeta = true;
	if ClientCurGame:getName() == "MainMenuStage" then
		if Show2HomeChestFrame then
			Show2HomeChestFrame = false;
			getglobal("HomeChestFrame"):Show();
		else
			if IsInIosSpecialReview() then
				getglobal("LobbyFrame"):Show();
			else
				--LLDO:关闭新商城, 应该退回哪个界面
				if getglobal("LobbyFrame"):IsShown() then


				elseif getglobal("MiniWorksFrame"):IsShown() then
					--工坊, 解锁材质包可以进入商城.
				else
					getglobal("MiniLobbyFrame"):Show();
				end
			end
		end
	end	
end

--1.1 帮助按钮
function NewStoreFrameTopHelpBtn_OnClick()

end

--1.2 迷你币
function NewStoreFrameTopMyMiniCoin_OnClick()
	if getglobal("AvatarCustomizationFrame"):IsShown() then
		getglobal("AvatarCustomizationFrame"):Hide();
	end

	if getglobal("DeveloperStoreFrame"):IsShown() then
		getglobal("DeveloperStoreFrame"):Hide();
	end
	
	if not getglobal("NewStoreFrame"):IsShown() then
		getglobal("NewStoreFrame"):Show();
	end

	NewStoreFrame_LeftBtnState(6);
end

--1.3 迷你豆
function NewStoreFrameTopMyMiniBean_OnClick()
	HideStashChipClassificationDropFrame();
	HideStashChipRecycleAllFrame();

	if getglobal("BeanConvertFrame"):IsShown() then
		getglobal("BeanConvertFrame"):Hide();
	else
		getglobal("BeanConvertFrame"):Show();
	end
end

--1.4 更新版本和时间信息
function NewStoreFrame_UpdateInfoFrame()
	--Log("NewStoreFrame_UpdateInfoFrame:");
	local infoUI = "NewStoreFrameInfo";
	local uin = getglobal(infoUI .. "Uin");
	local time = getglobal(infoUI .. "Time");
	local ver = getglobal(infoUI .. "Ver");

	--0. 迷你号
	local uinText = "" .. GetMyUin();
	uin:SetText(uinText);

	--1. 时间
	UpdateStoreFrameInfoTime();

	--2. 版本
	local verText = "" .. "["..ClientMgr:getApiId().."]"..ClientMgr:clientVersionToStr(ClientMgr:clientVersion()).."#n";
	local usingOldServer = _G.check_use_new_server()~=true;
	Log("usingOldServer = "..tostring(usingOldServer));
	ver:SetText(verText);
end

--新商城, 迷你币或迷你豆变化
function NewUpdateMiniBeanOrCoin(btnUI)
	Log("NewUpdateMiniBeanOrCoin: btnUI = " .. btnUI);
	--迷你币: type == 1, btnUI = "NewStoreFrameTopMyMiniCoin"
	--迷你豆: type == 2, btnUI = "NewStoreFrameTopMyMiniBean"
	if getglobal("NewStoreFrame"):IsShown() then
		local num = 0;
		local oldNum = 0;
		local uva = nil;
		local font = nil;

		if string.find(btnUI, "MiniBean") then
			num = AccountManager:getAccountData():getMiniBean();
		else
			num = AccountManager:getAccountData():getMiniCoin();
		end

		oldNum = tonumber( getglobal( btnUI .. "Font"):GetText() );
		uva = getglobal(btnUI .. "UvA");
		font = getglobal(btnUI .. "Font");

		if font then font:SetText(num); end
		if oldNum > 0 and num > oldNum and uva then
			uva:SetUVAnimation(60, false);
		end
	end
end

function NewStoreFrame_OnLoad()
	this:RegisterEvent("GIE_MINICOIN_CHANGE");
	this:RegisterEvent("GIE_PAY_RESULT");
	this:RegisterEvent("GIE_MINIBEAN_CHANGE");
	this:RegisterEvent("GIE_NET_CHANGE");
	CurrRewardID = -1;
--	getglobal("StoreFrameRoleView"):addBackgroundEffect("particles/1101.ent", 0, 0, 0);
	this:setUpdateTime(1.0);
	--物品列表
	for i=1,Page_Stash_Max_Num do
		local item=getglobal("RecycleItem" .. i);
		item:SetPoint("topleft","StashRecycleFrameSliderPagePlane","topleft",0,(i-1)*50);
	end
end

function NewStoreFrame_OnEvent()
	if arg1 == "GIE_MINICOIN_CHANGE" then
		NewUpdateMiniBeanOrCoin("NewStoreFrameTopMyMiniCoin");
	elseif arg1 == "GIE_MINIBEAN_CHANGE" then
		NewUpdateMiniBeanOrCoin("NewStoreFrameTopMyMiniBean");
	elseif arg1 == "GIE_PAY_RESULT" then
		local MessageBoxFrame = getglobal("MessageBoxFrame");
		WaitShowPayMessageBox = 0;
		if MessageBoxFrame:IsShown() and (MessageBoxFrame:GetClientString()=="充值客户端收不到回调" or MessageBoxFrame:GetClientString()=="应用宝支付收不到回调") then
			MessageBoxFrame:Hide();
		end

		local ge = GameEventQue:getCurEvent();
		local result = ge.body.paydata.result;

		payProductId = ge.body.paydata.productId;
		payTradeId = ge.body.paydata.tradeId;
		if result == 0 or result == 2 then
			payMiniCoinNum = 0;
			payProductId = "0";
			payTradeId = "0";
			curPayMode = 0;
			if result == 2 then
				ShowGameTips(GetS(727), 3);
			end
			AccountManager:getAccountData():notifyServerClearCharge();
		elseif result == 1 then
			local apiId = ClientMgr:getApiId();
			if payMiniCoinNum > 0 or IsIosPlatform() then  --apiId 45: 苹果充值可能在游戏刚启动时调用这里，此时payMiniCoinNum未初始化，应忽略payMiniCoinNum的值
				NotifyServerCharge();
			end
		end
	elseif arg1 == "GIE_NET_CHANGE" then
		--网络改变, 从wifi切换到流量, 检测是否弹资源下载框
		if getglobal("NewStoreFrame"):IsShown() then
			Log("store:GIE_NET_CHANGE:111");
			local netState = ClientMgr:getNetworkState();
			if netState ==  2 then
				--资源下载弹框
				Log("store:GIE_NET_CHANGE:222");
				CheckIsHavePackNeedDownload();
			end
		end
	end
end

function NewStoreFrame_OnUpdate()
	if ServerChargeWait then
		ServerChargeWaitTime = ServerChargeWaitTime + arg1;
		local time = 5;
		if curPayMode == 1 then time = 10 end
		if ServerChargeWaitTime >= time then
			ServerChargeWait = false;
			ServerChargeWaitTime = 0;
			RequestOneServerCharge();
		end
	end

	UpdateStoreFrameInfoTime();
end

function NewStoreFrame_OnShow()
	Log("NewStoreFrame_OnShow:");
	--0. 如果是在游戏中打开
	if ClientCurGame:isInGame() then
		HideAllFrame("NewStoreFrame", false);
		ClientCurGame:setOperateUI(true);
	end

	--如果是从解锁材质包跳转过来
	if getglobal("MaterialInfoFrame"):IsShown() then
		getglobal("MaterialInfoFrame"):Hide();
	end

	if getglobal("StoreFrameStash"):IsShown() then
		LoadStashPropList();
		UpdateStashProp();
	end

	if not getkv("skin_work_redtag2") then
		getglobal("NewStoreFrameLeftFrameBtn1RedTag"):Show();
	else
		getglobal("NewStoreFrameLeftFrameBtn1RedTag"):Hide();
	end

	--设置ar按钮状态
	if (if_open_AR_store() and not ClientMgr:isPC()) or ClientMgr:getApiId() == 999 then
		ARControl:SetStoreInletBtnShowState(true);
		getglobal("NewStoreFrameSkinARCamera"):Show();
		getglobal("NewStoreFrameSkinARCameraMask"):SetUVAnimation(60, true);
	else
		getglobal("NewStoreFrameSkinARCamera"):Hide();
		ARControl:SetStoreInletBtnShowState(false);
	end

	--1. 迷你币,迷你豆
	getglobal("NewStoreFrameTopMyMiniBeanFont"):SetText(AccountManager:getAccountData():getMiniBean());
	getglobal("NewStoreFrameTopMyMiniCoinFont"):SetText(AccountManager:getAccountData():getMiniCoin());

	--1. 当前时间和版本信息
	NewStoreFrame_UpdateInfoFrame();

	--1. 左侧按钮布局
	NewStoreFrame_LeftBtnLayout();

	--LLDO:关闭解锁框
	-- if getglobal("MItemTipsFrame"):IsShown() then
	-- 	getglobal("MItemTipsFrame"):Hide();
	-- end

	--资源下载弹框
	CheckIsHavePackNeedDownload();
end

function NewStoreFrame_OnHide()
	Log("NewStoreFrame_OnHide:");

	--1. 释放资源
	UIActorBodyManager:releaseActorBody();

	--2. 如果是在游戏中
	if ClientCurGame:isInGame() then
		ShowMainFrame();
		ClientCurGame:setOperateUI(false);
	else
		if 0 ~= g_EnterStoreFromWhere then
			if g_EnterStoreFromWhere == 1 then
				--返回到:LobbyFrame.
				getglobal("LobbyFrame"):Show();
			else

			end

			g_EnterStoreFromWhere = 0;
		end
	end

	IsResetModel = true;
end

--1. 左侧导航按钮
--参考:local SelectStoreType = 0;	--商城类型；1角色 2坐骑 3宠物 4道具 5迷你币 6仓库 7皮肤
local g_NewStoreFrameVar = {
	btnW = 80,
	btnH = 63,
	offsetY = 15,
	offsetTop = 15,
	CurLeftBtnIndex = 1,
	IsFirstShow = true,

	leftBtns = {
		{index = 1, StoreType = 7, bHide = false, nameID = 3126, normalIcon = "sdjm_icon03", checkIcon = "sdjm_icon02", page="NewStoreFrameSkin"},		--皮肤
		{index = 2, StoreType = 2, bHide = false, nameID = 215, normalIcon = "sdjm_icon05", checkIcon = "sdjm_icon04", page="NewStoreFrameRide"},		--坐骑
		{index = 3, StoreType = 1, bHide = false, nameID = 3127, normalIcon = "sdjm_icon07", checkIcon = "sdjm_icon06", page="NewStoreFrameRole"},		--角色
		{index = 4, StoreType = 3, bHide = true , nameID = 6571, normalIcon = "sdjm_icon09", checkIcon = "sdjm_icon08", page="NewStoreFramePet"},		--宠物
		{index = 5, StoreType = 4, bHide = false, nameID = 3128, normalIcon = "sdjm_icon013", checkIcon = "sdjm_icon012", page="StoreFrameProp"},		--道具
		{index = 6, StoreType = 5, bHide = false, nameID = 3130, normalIcon = "sdjm_icon011", checkIcon = "sdjm_icon010", page="StoreFrameMiniCoin"},	--充值
	},
};

--2. 左侧按钮布局.
function NewStoreFrame_LeftBtnLayout()
	if g_NewStoreFrameVar.IsFirstShow then
		g_NewStoreFrameVar.IsFirstShow = false;

		local leftFrame = "NewStoreFrameLeftFrame";
		local y = g_NewStoreFrameVar.offsetTop;

		for i = 1, #(g_NewStoreFrameVar.leftBtns) do
			local btnName = "NewStoreFrameLeftFrameBtn" .. i;
			if not HasUIFrame(btnName) then
				break;
			end

			local btnObj = getglobal(btnName);
			btnObj:SetPoint("top", leftFrame, "top", 0, y);

			local nameObj = getglobal(btnName .. "Name");
			local nameText = GetS(g_NewStoreFrameVar.leftBtns[i].nameID);
			nameObj:SetText(nameText);

			if g_NewStoreFrameVar.leftBtns[i].bHide then
				--隐藏
				btnObj:Hide();
			else
				--显示
				btnObj:Show();
				y = y + g_NewStoreFrameVar.offsetY + g_NewStoreFrameVar.btnH;
			end
		end

		--首次打开, 切换到第一个按钮
		--NewStoreFrame_LeftBtnState(g_NewStoreFrameVar.CurLeftBtnIndex);
	else
		
	end

	for i = 1, #(g_NewStoreFrameVar.leftBtns) do
		if SelectStoreType == g_NewStoreFrameVar.leftBtns[i].StoreType then
			NewStoreFrame_LeftBtnState(i);
		end
	end
end

--3. 左侧按钮点击
function NewStoreFrameLeftBtnTemplate_OnClick()
	local id = this:GetClientID();

	if SelectStoreType == g_NewStoreFrameVar.leftBtns[id].StoreType then
		--已经在这个页面.
		return;
	end

	--切换
	NewStoreFrame_LeftBtnState(id);
end

--4. 左侧按钮状态
function NewStoreFrame_LeftBtnState(id)
	if not getglobal("NewStoreFrame"):IsShown() then
		getglobal("NewStoreFrame"):Show();
	end

	if id == 0 then

	else
		--1. 隐藏仓库界面
		NewStoreFrame_HideStashPage();
	end

	--1. 切换按钮状态
	for i = 1, #(g_NewStoreFrameVar.leftBtns) do
		local btnName = "NewStoreFrameLeftFrameBtn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end

		local name = getglobal(btnName .. "Name");
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");
		local icon = getglobal(btnName .. "Icon");
		local childPage = getglobal(g_NewStoreFrameVar.leftBtns[i].page);
		if id == i then
			--1. 记录当前索引
			g_NewStoreFrameVar.CurLeftBtnIndex = id;

			--2. 记录当前类型
			SelectStoreType = g_NewStoreFrameVar.leftBtns[i].StoreType;

			--3. 按钮状态
			normal:Hide();
			checked:Show();
			name:SetTextColor(121, 89, 58);
			icon:SetTexUV(g_NewStoreFrameVar.leftBtns[i].checkIcon);

			--4. 切换页面
			if childPage:IsShown() then
				childPage:Hide();
			end
			
			childPage:Show();

			if id == 1 and not getkv("skin_work_redtag2") then
				setkv("skin_work_redtag2", true);
				getglobal("NewStoreFrameLeftFrameBtn1RedTag"):Hide();
			end
		else
			normal:Show();
			checked:Hide();
			name:SetTextColor(236, 204, 142);
			icon:SetTexUV(g_NewStoreFrameVar.leftBtns[i].normalIcon);
			--切换页面
			childPage:Hide();
		end
	end
end

--5.1 隐藏当前子页面
function NewStoreFrame_HideCurChildPage()
	local id = g_NewStoreFrameVar.CurLeftBtnIndex;
	local page = getglobal(g_NewStoreFrameVar.leftBtns[id].page);

	if page:IsShown() then
		page:Hide();
	end
end

--5.2 隐藏仓库界面
function NewStoreFrame_HideStashPage()
	local page = getglobal("StoreFrameStash");
	local check = getglobal("NewStoreFrameStashBtnCheck");
	HideStashChipClassificationDropFrame();
	HideStashChipRecycleAllFrame();
	if page:IsShown() then
		page:Hide();
	end

	if check:IsShown() then
		check:Hide();
	end
end 

--5. 打开仓库
--仓库
function NewStoreFrameStashBtn_OnClick()
	local page = getglobal("StoreFrameStash");
	local check = getglobal("NewStoreFrameStashBtnCheck");

	SelectStoreType = 6;
	g_NewStoreFrameVar.CurLeftBtnIndex = 0;

	if not page:IsShown() then
		--NewStoreFrame_HideCurChildPage();
		--SetStoreFrameLabelTexCheck();	
		NewStoreFrame_LeftBtnState(0);
		page:Show();
		check:Show();
		ClientMgr:statisticsGameEvent("OpenStoreFrame", "打开的面板", "仓库");
	end
end

--6. 小格子布局
function NewStoreFrameRoleRightBoxItemLayout(boxName)
	Log("NewStoreFrameRoleRightBoxItemLayout:");
	--1. 角色: local boxName = "NewStoreFrameRoleRightBox";
	--2. 坐骑: local boxName = "NewStoreFrameRideRightBox";
	local planeName = boxName .. "Plane";
	local itemName = "";
	local item = nil;
	local w = 0;
	local y = 0;
	local row = 1;
	local col = 1;
	local width = 160;
	local hight = 185;

	for i = 1, 99 do
		itemName = boxName .. i;
		if not HasUIFrame(itemName) then
			break;
		end

		row = math.floor((i - 1) / 4);
		col = (i - 1) % 4;
		--Log("row = " .. row .. ", col = " .. col);
		x = col * width;
		y = row * hight;
		item = getglobal(itemName);
		item:SetPoint("topleft", planeName, "topleft", x, y);

		-- if i <= #t_StorePlayerIndices then
		-- 	item:Show();
		-- 	NewStoreFrame_UpdateRoleItem(itemName, t_StorePlayerIndices[i]);
		-- else
		-- 	item:Hide();
		-- end
	end
end

--更新所有格子信息
function NewStoreFrame_UpdateRoleItemList(boxName)
	--1. 角色: local boxName = "NewStoreFrameRoleRightBox";
	--2. 坐骑: local boxName = "NewStoreFrameRideRightBox";
	local itemName = "";
	local item = nil;
	local rideNum = #(t_RideHorseID);	--坐骑数量

	for i = 1, 99 do
		itemName = boxName .. i;
		if not HasUIFrame(itemName) then
			break;
		end

		item = getglobal(itemName);

		if string.find(boxName, "Role") then
			--1. 角色
			if i <= #t_StorePlayerIndices then
				item:Show();
				NewStoreFrame_UpdateRoleItem(itemName, t_StorePlayerIndices[i]);
			else
				item:Hide();
			end
		elseif string.find(boxName, "Ride") then
			--2. 坐骑
			if i <= rideNum then
				item:Show();
				NewStoreFrame_UpdateRideItem(itemName, i);
			else
				item:Hide();
			end
		else

		end
	end
end

--更新单个格子信息
function NewStoreFrame_UpdateRoleItem(itemName, model)
	local icon = getglobal(itemName .. "Icon");
	local name = getglobal(itemName .. "Name");
	--bkg = getglobal(itemName .. "Bkg");

	local genuisLv = AccountManager:getAccountData():getGenuisLv(model);
	local roleDef = DefMgr:getRoleDef(model, genuisLv);
	if genuisLv == -1 then
		roleDef = DefMgr:getRoleDef(model, 0);
	end

	--1. 头像
	icon:SetTexture("ui/roleicons/"..model..".png");

	--2. 名字
	name:SetText(roleDef.Name);

	--3. 使用按钮
	NewStoreFrame_UpdateUseBtnState(genuisLv, roleDef, model, itemName);
end

-- 更新使用按钮状态:参考:UpdateStoreRole(), SetBUABtnState();
function NewStoreFrame_UpdateUseBtnState(level, roleDef, model, itemName)
	local btnName 		= itemName .. "UseBtn";
	local useBtn		= getglobal(btnName);
	local name			= getglobal(btnName .. "Name");
	local bkg			= getglobal(btnName .. "Bkg");

	if level < 0 then	--未解锁
		useBtn:Disable();
		bkg:SetSize(131, 28);
		bkg:SetTextureHuiresXml("ui/mobile/texture/uitex4.xml");
		bkg:SetTexUV("sdjm_diban08");
		name:SetText(GetS(3471));
		name:SetTextColor(254, 248, 219);
	else
		local nextLvDef = DefMgr:getRoleDef(model, level+1);

		bkg:SetSize(131, 43);
		if AccountManager:getRoleModel() == model then
			--当前选的就是这个角色
			bkg:SetTextureHuiresXml("ui/mobile/texture/uitex4.xml");
			bkg:SetTexUV("sdjm_btn01");
			useBtn:Disable();
			name:SetText(GetS(8014));
			name:SetTextColor(237, 131, 24);
		else
			--已解锁, 但未使用
			bkg:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
			bkg:SetTexUV("hdfl_btn_lq01");
			useBtn:Enable();
			name:SetText(GetS(186));
			name:SetTextColor(254, 248, 219);
		end
	end
end

--切换角色
function NewStoreFrame_SelectRole(model)
	if model then
		local boxName = "NewStoreFrameRoleRightBox";
		local genuisLv = AccountManager:getAccountData():getGenuisLv(model);
		local roleDef = DefMgr:getRoleDef(model, genuisLv);
		if genuisLv == -1 then
			roleDef = DefMgr:getRoleDef(model, 0);
		end

		--按钮高亮
		for i = 1, #t_StorePlayerIndices do
			local check = getglobal(boxName .. i .. "Check");

			if model == t_StorePlayerIndices[i] then
				check:Show();
			else
				check:Hide();
			end
		end

		--模型
		local player = UIActorBodyManager:getRoleBody(model-1);
		local StoreFrameRoleView = getglobal("NewStoreFrameRoleLeftRoleView");
		player:attachUIModelView(StoreFrameRoleView, 0, false);		--再重新绑定
		player:setScale(1.2);--StoreFrameRoleView:setActorScale(1.2, 1.2, 1.2);
		StoreFrameRoleView:playEffect(1038, 0);
		if true then
			StoreFrameRoleView:playActorAnim(100108, 0);
			PlayAnimTime = 10;
		else
			StoreFrameRoleView:playActorAnim(100100, 0);
		end

		--名字
		local name = getglobal("NewStoreFrameRoleLeftName");
		name:SetText(roleDef.Name);

		--购买按钮
		NewStoreFrame_UpdateButBtnState(genuisLv, roleDef);

		--技能提示框
		NewStoreFrame_UpdateRoleDetailTips();
	end
end

-- 选中格子
function NewStoreFrameListItemTemplate_OnClick()
	local id = this:GetClientID();

	if SelectStoreType == 1 then
		--1. 角色
		NewStoreFrame_SelectRoleHandle(id);
	elseif SelectStoreType == 2 then
		--2. 坐骑
		NewStoreFrame_SelectRideHandle(id);
	else
		Log("NoNoNoNoNo!!!");
	end
end

-- 选择角色
function NewStoreFrame_SelectRoleHandle(id)
	--取消绑定模型
	NewStoreFrame_DetachView(t_StorePlayerIndices[CurSelectStoreRoleIndex]);

	--切换
	CurSelectStoreRoleIndex = id;
	NewStoreFrame_SelectRole(t_StorePlayerIndices[id]);

	--刷新使用按钮
	NewStoreFrame_UpdateRoleItemList("NewStoreFrameRoleRightBox");
end

-- 使用按钮
function NewStoreFrameListItemTemplateUseBtn_OnClick()
	Log("NewStoreFrameListItemTemplateUseBtn_OnClick:");
	local parentItem = this:GetParentFrame();
	local id = parentItem:GetClientID();
	
	if SelectStoreType == 1 then
		--角色:(坐骑的"使用"按钮不能点击)
		NewStoreFrameRoleUseBtn_Click(id);
	else

	end
end

--使用按钮: 角色
function NewStoreFrameRoleUseBtn_Click(id)
	Log("NewStoreFrameRoleUseBtn_Click:");
	local model = t_StorePlayerIndices[id];
	local geniusLv = AccountManager:getAccountData():getGenuisLv(model);
	local roleDef = DefMgr:getRoleDef(model, geniusLv);
	
	Log("id = " .. id .. ", model = " .. model);
	
	if geniusLv == nil or geniusLv < 0 then
		--未解锁
		Log("Don`t Lock!!!");
		if geniusLv then
			Log("geniusLv = " .. geniusLv);
		end

		return;
	end

	if model == AccountManager:getRoleModel() then
		Log("Have Used !!!");
		return;
	end

	Log("geniusLv = " .. geniusLv .. ", id = " .. id);

	if AccountManager:useRoleModel(model) then
		Log("Use Successful!!!");

		if ClientCurGame:isInGame() then
			local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), AccountManager:getRoleSkinModel());
			local seatid = AccountManager:avatar_seat_current();
			if seatid and seatid > 0 then
				CurMainPlayer:changePlayerModel(index, 0, tostring(seatid))
			else
				CurMainPlayer:changePlayerModel(index);
			end
			
		end
		
		if geniusLv > 0 then
			ShowGameTips(GetS(3599, roleDef.Name, roleDef.GeniusName), 3);
		else
			ShowGameTips(GetS(615, roleDef.Name), 3);
		end

		--使用角色成功, 切换角色.
		NewStoreFrame_SelectRoleHandle(id);

		--切换主页头像
		NewStoreFrame_ReSetAllHead();
	else
		Log("Use Failed!!!");
		ShowGameTips(GetS(3865), 3);
	end
end



--7. 角色页面------------------------------------------------------------------------------
function NewStoreFrameRole_OnLoad()
	this:setUpdateTime(0.05);

	local StoreFrameRoleView = getglobal("NewStoreFrameRoleLeftRoleView")

	StoreFrameRoleView:setCameraWidthFov(30);
	StoreFrameRoleView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	StoreFrameRoleView:setActorPosition(0, 0, -320);	
end

function NewStoreFrameRole_OnShow()
	Log("NewStoreFrameRole_OnShow:");

	--取消绑定模型
	NewStoreFrame_DetachView(t_StorePlayerIndices[CurSelectStoreRoleIndex]);

	--当前选中的角色
	CurSelectStoreRoleIndex = GetCurRoleIndex();
	Log("CurSelectStoreRoleIndex = " .. CurSelectStoreRoleIndex);

	--格子布局.
	NewStoreFrameRoleRightBoxItemLayout("NewStoreFrameRoleRightBox");

	--刷新格子列表:
	NewStoreFrame_UpdateRoleItemList("NewStoreFrameRoleRightBox");

	--切到我的角色
	--NewStoreFrame_SelectRole(AccountManager:getRoleModel());
	NewStoreFrame_SelectRoleHandle(CurSelectStoreRoleIndex);
end

function NewStoreFrameRole_OnHide()
	Log("NewStoreFrameRole_OnHide:");
end

--取消绑定当前的角色模型
function NewStoreFrame_DetachView(model)
	--取消绑定模型
	Log("NewStoreFrame_DetachCurView:");
	local player = UIActorBodyManager:getRoleBody(model - 1);
	local StoreFrameRoleView = getglobal("NewStoreFrameRoleLeftRoleView");
	StoreFrameRoleView:stopEffect(1038, 0);
	player:detachUIModelView(StoreFrameRoleView);
end

function NewStoreFrameRoleLeft_OnMouseDown()
	InitModelViewAngle = getglobal("NewStoreFrameRoleLeftRoleView"):getRotateAngle();
end

function NewStoreFrameRoleLeft_OnMouseMove()
	local posX = getglobal("NewStoreFrameRoleLeftRoleView"):getActorPosX();
	local posY = getglobal("NewStoreFrameRoleLeftRoleView"):getActorPosY();

	if arg1 > posX-170 and arg1 < posX+170 and arg2 > posY-410 and arg2 < posY+30 then
		local angle = (arg1 - arg3)*1;

		if angle > 360 then
			angle = angle - 360;
		end
		if angle < -360 then
			angle = angle + 360;
		end

		angle = angle + InitModelViewAngle;	
		getglobal("NewStoreFrameRoleLeftRoleView"):setRotateAngle(angle);
	end
end

--购买角色按钮相关, 购买成功会调用:ConfirmUnlockRole();
function NewStoreFrameRoleLeftBuyBtn_OnClick()
	Log("NewStoreFrameRoleLeftBuyBtn_OnClick:");

	StoreFrameRoleBuyBtn_OnClick();
end

function NewStoreFrameRoleLeftActivateBtn_OnClick()
	Log("NewStoreFrameRoleLeftActivateBtn_OnClick:");

	StoreFrameRoleActivate_OnClick();
end

--更新购买按钮, 被调函数:NewStoreFrame_SelectRole() ,参考:SetBUABtnState()
function NewStoreFrame_UpdateButBtnState(level, roleDef)
	local buyBtn		= getglobal("NewStoreFrameRoleLeftBuyBtn");
	local buyIcon		= getglobal("NewStoreFrameRoleLeftBuyBtnIcon");
	local cost			= getglobal("NewStoreFrameRoleLeftBuyBtnCost");

	local activateBtn	= getglobal("NewStoreFrameRoleLeftActivateBtn");
	local activateIcon	= getglobal("NewStoreFrameRoleLeftActivateBtnIcon");
	local activateCost	= getglobal("NewStoreFrameRoleLeftActivateBtnCost");
	local activateName	= getglobal("NewStoreFrameRoleLeftActivateBtnName");

	if level < 0 then	--未解锁
		buyBtn:Show();
		activateBtn:Hide();
		if roleDef.ULConsumeType == 1 or roleDef.ULConsumeType == 3 then		--道具
			SetItemIcon(buyIcon, roleDef.ULConsumeID);
		--	buyIcon:SetSize(48, 48);
			local hasNum = AccountManager:getAccountData():getAccountItemNum(roleDef.ULConsumeID);
			local needNum = roleDef.ULConsumeValue;
			
			if hasNum >= needNum then
				cost:SetText(hasNum.."/"..needNum, 255, 255, 255)
			else
				cost:SetText(hasNum.."/"..needNum, 255, 255, 255);
			end
		elseif roleDef.ULConsumeType  == 2 then		--迷你币
			buyIcon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			buyIcon:SetTexUV("jyzw_icon_minibi");
		
			cost:SetText(roleDef.ULConsumeValue);
			cost:SetTextColor(255, 246, 0);
		end
		
	else
		buyBtn:Hide();
		
		local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
		local nextLvDef = DefMgr:getRoleDef(model, level+1);
		if nextLvDef then
			activateBtn:Show();
			local hasNum;
			local needNum;
			if nextLvDef.ULConsumeType == 1 or nextLvDef.ULConsumeType == 3 then		  	--道具	
				hasNum = AccountManager:getAccountData():getAccountItemNum(nextLvDef.ULConsumeID);
				needNum = nextLvDef.ULConsumeValue;
				SetItemIcon(activateIcon, nextLvDef.ULConsumeID);
			elseif nextLvDef.ULConsumeType  == 2 then		--迷你币	
				hasNum = AccountManager:getAccountData():getAccountItemNum(nextLvDef.ULConsumeID);
				needNum = nextLvDef.ULConsumeValue;
				activateIcon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
				activateIcon:SetTexUV("jyzw_icon_minibi");
			end
			if hasNum >= needNum then							
				activateCost:SetText(hasNum.."/"..needNum, 255, 255, 255);
			else
				activateCost:SetText(hasNum.."/"..needNum, 255, 255, 255);
			end

			if level == 0 then
				activateName:SetText(GetS(618));
			else
				activateName:SetText(GetS(619));
			end
		else
			--LLDO:特长已经伸到满级了, 不再显示激活特长按钮.
			activateBtn:Hide();
		end
	end
end

--提示按钮
function NewStoreFrameRoleLeftTipBtn_OnClick()
	Log("NewStoreFrameRoleLeftTipBtn_OnClick:");

	local tipFrame = getglobal("NewStoreFrameRoleLeftTipFrame");

	if tipFrame:IsShown() then
		tipFrame:Hide();
	else
		tipFrame:Show();
	end
end

--提示框
function NewStoreFrameRoleLeftTipFrame_OnShow()
	Log("NewStoreFrameRoleLeftTipFrame_OnShow:");

	NewStoreFrame_UpdateRoleDetailTips();
end

function NewStoreFrameRoleLeftTipFrame_OnClick()
	this:Hide();
end

--更新提示: 参考:UpdateRoleDetailTips()
function NewStoreFrame_UpdateRoleDetailTips()
	Log("NewStoreFrame_UpdateRoleDetailTips:");
	local model = t_StorePlayerIndices[CurSelectStoreRoleIndex];
	local genuisLv = AccountManager:getAccountData():getGenuisLv(model);
	local roleDef = DefMgr:getRoleDef(model, genuisLv);

	local tipFrameName = "NewStoreFrameRoleLeftTipFrame";
	local desc = getglobal(tipFrameName .. "Desc");
	local skill = getglobal(tipFrameName .. "Skill1");

	if genuisLv == -1 then
		roleDef = DefMgr:getRoleDef(model, 0);
	end

	desc:SetText(roleDef.Desc);

	local text = ""; --"#c00ff00"..GetS(374).."#n\n";
	for i=1, 2 do
		local roleDef = DefMgr:getRoleDef(model, i)
		if roleDef ~= nil then
			if genuisLv >= i then
				--已激活
				Log("1111!!!");
				text = text .. "#cf1651c" ..roleDef.GeniusName.."：" .. "#cebcb97" .. roleDef.GeniusDesc.."("..GetS(637)..")#n\n";
			else
				Log("2222!!!");
				text = text .. "#cf1651c" ..roleDef.GeniusName.."：" .. "#cababab" .. roleDef.GeniusDesc.."("..GetS(8006)..")#n\n";
			end
		else
			Log("2222!!!");
		end
	end

	skill:SetText(text, 96, 96, 96);
end

--2. 坐骑页面------------------------------------------------------------------------------
function NewStoreFrameRide_OnLoad()
	Log("NewStoreFrameRide_OnLoad:");

	this:setUpdateTime(0.05);

	local StoreFrameRideView = getglobal("NewStoreFrameRideLeftRoleView")

	StoreFrameRideView:setCameraWidthFov(30);
	StoreFrameRideView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	StoreFrameRideView:setActorPosition(0, 0, -320);	
end

function NewStoreFrameRide_OnShow()
	Log("NewStoreFrameRide_OnShow:");

	--1. 格子布局.
	NewStoreFrameRoleRightBoxItemLayout("NewStoreFrameRideRightBox");

	--2. t_RideHorseID
	LoadRideHorseID();

	--3. 取消绑定当前模型
	NewStoreFrame_DetachRideView(CurSelectRideIndex);

	--4. 当前坐骑索引
	if PreFrameIsHomechest == true then
		CurSelectRideIndex = GetRideTableIndex(CurrRewardID);
	else
		CurSelectRideIndex = 1;
	end

	--3. 是否预览
	--IsPreviw = false;

	--4. 更新坐骑列表
	NewStoreFrame_UpdateRoleItemList("NewStoreFrameRideRightBox");

	--5. 选中一个坐骑
	NewStoreFrame_SelectRideHandle(1);
end

function NewStoreFrameRide_OnHide()
	Log("NewStoreFrameRide_OnHide:");
end

--更新单个坐骑格子: 参考:UpdateStoreRide()
function NewStoreFrame_UpdateRideItem(itemName, index)
	local level = 1;
	local horseId = 1;
	
	horseId = t_RideHorseID[index];
	level = AccountManager:getAccountData():getHorseLevel(horseId);
	if level == -1 then
		level = 1;
	end
	storeHorseDef = DefMgr:getStoreHorseByID(horseId + level);

	if storeHorseDef ~= nil then
		local icon = getglobal(itemName .. "Icon");
		local name = getglobal(itemName .. "Name");
		local horseDef 		= DefMgr:getHorseDef(storeHorseDef.BaseHorseID + level);
		local monsterDef 	= DefMgr:getMonsterDef(storeHorseDef.BaseHorseID + level);

		--1. 头像
		icon:SetTexture("ui/rideicons/"..storeHorseDef.HeadID..".png");

		--2. 名字
		name:SetText(monsterDef.Name);

		--3. 使用按钮
		NewStoreFrame_RideUseBtnState(itemName, index);
	end
end


-- 选择坐骑: 被调函数: NewStoreFrameListItemTemplate_OnClick()
function NewStoreFrame_SelectRideHandle(id)
	Log("NewStoreFrame_SelectRideHandle: id = " .. id);

	--1. 取消绑定当前模型
	NewStoreFrame_DetachRideView(CurSelectRideIndex);

	--是否预览
	IsPreviw = false;

	--切换
	NewStoreFrame_SelectRide(id);
end

--取消房顶当前坐骑模型: 被调函数: NewStoreFrame_SelectRide();
function NewStoreFrame_DetachRideView(index)
	Log("NewStoreFrame_DetachRideView: index = " .. index);

	local horseId = t_RideHorseID[index];
	local level = AccountManager:getAccountData():getHorseLevel(horseId);
	if level == -1 then
		level = 1;
	else
		if IsPreviw == true then
			--预览升级
			level = level + 1;
		end
	end

	local storeHorseDef = DefMgr:getStoreHorseByID(horseId + level) ;
	if storeHorseDef then
		local horse = UIActorBodyManager:getHorseBody(horseId + level);
		local StoreFrameRoleView = getglobal("NewStoreFrameRideLeftRoleView");

		if horse then
			StoreFrameRoleView:stopEffect(1038, 0);
			horse:detachUIModelView(StoreFrameRoleView);
		end
	end
end

--切换坐骑;
function NewStoreFrame_SelectRide(index)
	Log("NewStoreFrame_SelectRide: index = " .. index);
	local boxName = "NewStoreFrameRideRightBox";

	--1. 取消绑定当前模型
	NewStoreFrame_DetachRideView(CurSelectRideIndex);

	--2. 格子高亮
	for i = 1, #t_RideHorseID do
		local check = getglobal(boxName .. i .. "Check");

		if index == i then
			check:Show();
		else
			check:Hide();
		end
	end

	--3. 绑定模型
	local horseId = t_RideHorseID[index];
	local level = AccountManager:getAccountData():getHorseLevel(horseId);
	if level == -1 then
		level = 1;
	else
		if IsPreviw == true then
			--预览升级
			level = level + 1;
		end
	end

	local storeHorseDef = DefMgr:getStoreHorseByID(horseId + level);

	if storeHorseDef then
		Log("OK!!!");
		--当前坐骑标志
		CurSelectRideIndex = index;

		local horse = UIActorBodyManager:getHorseBody(horseId + level);
		local StoreFrameRoleView = getglobal("NewStoreFrameRideLeftRoleView");

		horse:attachUIModelView(StoreFrameRoleView, 0, false);
		StoreFrameRoleView:setRotateAngle(40);

		if true then	
			PlayAnimTime = 10;
			StoreFrameRoleView:playActorAnim(100108, 0);
			ClientMgr:playStoreSound2D("sounds/storehorse/"..storeHorseDef.Sound..".ogg");
		else
			StoreFrameRoleView:playActorAnim(100100, 0);
		end
		
		local monsterDef = DefMgr:getMonsterDef(horseId+level);
		if monsterDef ~= nil and monsterDef.Effect ~= nil and monsterDef.Effect ~= "" then
			StoreFrameRoleView:playEffect(monsterDef.Effect, 0);
		else
			StoreFrameRoleView:playEffect(1038, 0);
		end
		horse:setScale(0.7); --StoreFrameRoleView:setActorScale(0.7, 0.7, 0.7);

		--4. 名字
		local name = getglobal("NewStoreFrameRideLeftName");
		local text = monsterDef.Name;
		if IsPreviw == true then
			--预览升级
			text = text .. GetS(216);
		end
		name:SetText(text);
	end

	--4. 购买按钮
	NewStoreFrame_RideBuyBtnState(horseId);

	--5. 技能提示框
	NewStoreFrame_UpdateRideTipInfo();
end

--坐骑: 使用按钮状态.(未解锁和已拥有): 参考: SetStoreHorseBtn().
function NewStoreFrame_RideUseBtnState(itemName, index)
	Log("NewStoreFrame_RideUseBtnState");
	local btnName 		= itemName .. "UseBtn";
	local useBtn		= getglobal(btnName);
	local name			= getglobal(btnName .. "Name");
	local bkg			= getglobal(btnName .. "Bkg");

	local horseId = t_RideHorseID[index];
	local level = AccountManager:getAccountData():getHorseLevel(horseId);
	local horseDef = nil;

	--使不可用.
	useBtn:Disable();
	bkg:SetSize(131, 28);

	if level == -1 then						--1. 未解锁
		Log("Ride Don`t Lock!!!");
		bkg:SetTexUV("sdjm_diban08");
	 	name:SetText(GetS(3471));
	 	name:SetTextColor(254, 248, 219);
	else 									--2. 已拥有
		Log("Ride Have Locked!!!");
		bkg:SetTexUV("sdjm_diban09");
		name:SetText(GetS(8008));
		name:SetTextColor(254, 248, 219);

		horseDef = DefMgr:getStoreHorseByID(horseId+level+1);
		if horseDef == nil then				--2. 已经是最高级
		else 								--3. 可以升级
		end
	end
end

--解锁按钮状态(已购买, 未购买):
function NewStoreFrame_RideBuyBtnState(horseId)
	Log("NewStoreFrame_RideBuyBtnState:");
	local unLockBtnUI	= "NewStoreFrameRideLeftBuyBtn";
	local activateBtnUI	= "NewStoreFrameRideLeftActivateBtn";
	local upLvBtnUI		= "NewStoreFrameRideLeftUpLvBtn";

	local unlockBtn		= getglobal(unLockBtnUI);
	local ActivateBtn 	= getglobal(activateBtnUI);
	local openUpLvBtn	= getglobal(upLvBtnUI);

	local level = AccountManager:getAccountData():getHorseLevel(horseId);
	local horseDef = nil;
	local hasNum = 0;

	if level == -1 then				--未解锁
		Log("UnLock !!!");
		openUpLvBtn:Hide();
		ActivateBtn:Hide();
		unlockBtn:Show();
		horseDef = DefMgr:getStoreHorseByID(horseId + 1);

		--解锁按钮
		NewStoreFrame_RideBtn_State(unLockBtnUI, horseDef);
	else							--已解锁, 升级
		horseDef = DefMgr:getStoreHorseByID(horseId + level + 1);
		if horseDef == nil then		--已达到最高级, 不能升级
			Log("Is Most Level !!!");
			horseDef = DefMgr:getStoreHorseByID(horseId + level);
			openUpLvBtn:Hide();
			ActivateBtn:Hide();
		else 						--已解锁, 可以升级
			Log("Have Lock, Can UpLevel !!!");

			if IsPreviw then
				--预览时, 显示升级按钮
				openUpLvBtn:Hide();
				ActivateBtn:Show();

				--升级按钮
				NewStoreFrame_RideBtn_State(activateBtnUI, horseDef);
			else
				--不是预览时, 显示预览按钮.
				openUpLvBtn:Show();
				ActivateBtn:Hide();
			end
		end
		unlockBtn:Hide();
	end
end

--坐骑通用: 购买/ 升级按钮状态
--如购买: type = horseDef.UnlockType(用什么解锁), needNum = horseDef.UnlockNum(解锁需要道具数量), ItemID = horseDef.UnlockItemID(解锁道具ID).
function NewStoreFrame_RideBtn_State(btnUI, horseDef)
	Log("NewStoreFrame_RideBtn_State: btnUI = " .. btnUI);

	if horseDef ~= nil then
		local btnIcon	= getglobal(btnUI .. "Icon");
		local btnCost	= getglobal(btnUI .. "Cost");
		local needNum 	= horseDef.UnlockNum;
		local ItemID 	= horseDef.UnlockItemID;
		local Type 		= horseDef.UnlockType;

		if Type == 1 or Type == 3 then --道具
			local hasNum = AccountManager:getAccountData():getAccountItemNum(ItemID);

			if hasNum > needNum then
				hasNum = needNum;
			end

			local text = hasNum.."/"..needNum;

			SetItemIcon(btnIcon, ItemID);
			btnCost:SetText(text, 254, 249, 224);
		elseif Type == 2 then
			local hasNum = AccountManager:getAccountData():getMiniCoin();

			if hasNum > needNum then
				hasNum = needNum;
			end

			local text = hasNum.."/"..needNum;

			btnIcon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");			
			btnIcon:SetTexUV("jyzw_icon_minibi");				
			btnCost:SetText(text, 254, 249, 224);
		end
	end
end

--点击购买
function NewStoreFrameRideLeftBuyBtn_OnClick()
	Log("NewStoreFrameRideLeftBuyBtn_OnClick:");

	--重用老接口
	BuyStoreFrameRide();
end

--点击升级
function NewStoreFrameRideLeftActivateBtn_OnClick()
	Log("NewStoreFrameRideLeftActivateBtn_OnClick:");

	--重用老接口
	BuyStoreFrameRide();
end

--预览升级
function NewStoreFrameRoleLeftUpLvBtn_OnClick()
	Log("NewStoreFrameRoleLeftUpLvBtn_OnClick:");

	--先取消绑定
	NewStoreFrame_DetachRideView(CurSelectRideIndex);

	IsPreviw = true;
	NewStoreFrame_SelectRide(CurSelectRideIndex);
end

function NewStoreFrameRideLeft_OnMouseDown()
	InitModelViewAngle = getglobal("NewStoreFrameRideLeftRoleView"):getRotateAngle();
end

function NewStoreFrameRideLeft_OnMouseMove()
	local posX = getglobal("NewStoreFrameRideLeftRoleView"):getActorPosX();
	local posY = getglobal("NewStoreFrameRideLeftRoleView"):getActorPosY();

	if arg1 > posX-170 and arg1 < posX+170 and arg2 > posY-410 and arg2 < posY+30 then
		local angle = (arg1 - arg3)*1;

		if angle > 360 then
			angle = angle - 360;
		end
		if angle < -360 then
			angle = angle + 360;
		end

		angle = angle + InitModelViewAngle;	
		getglobal("NewStoreFrameRideLeftRoleView"):setRotateAngle(angle);
	end
end

--提示按钮
function NewStoreFrameRideLeftTipBtn_OnClick()
	Log("NewStoreFrameRideLeftTipBtn_OnClick:");

	local tipFrame = getglobal("NewStoreFrameRideLeftTipFrame");

	if tipFrame:IsShown() then
		tipFrame:Hide();
	else
		tipFrame:Show();
	end
end

--提示框
function NewStoreFrameRideLeftTipFrame_OnShow()
	Log("NewStoreFrameRideLeftTipFrame_OnShow:");

	NewStoreFrame_UpdateRideTipInfo();
end

function NewStoreFrameRideLeftTipFrame_OnClick()
	this:Hide();
end

function NewStoreFrame_UpdateRideTipInfo()
	Log("NewStoreFrame_UpdateRideTipInfo:");

	local tipFrameUI = "NewStoreFrameRideLeftTipFrame";

	local horseId = t_RideHorseID[CurSelectRideIndex];
	local level = AccountManager:getAccountData():getHorseLevel(horseId);
	if level == -1 then
		level = 1;
	elseif IsPreviw then
		--预览下一级
		level = level + 1;
	end

	local storeHorseDef = DefMgr:getStoreHorseByID(horseId + level) ;
	local monsterDef = DefMgr:getMonsterDef(horseId+level);

	if storeHorseDef ~= nil then
		Log("OK!!!");
		--信息
		local horseDef 		= DefMgr:getHorseDef(storeHorseDef.BaseHorseID + level);
		local monsterDef 	= DefMgr:getMonsterDef(storeHorseDef.BaseHorseID + level);

		local hp 		= getglobal(tipFrameUI .. "Hp");
		local speed		= getglobal(tipFrameUI .. "Speed");
		local jump		= getglobal(tipFrameUI .. "Jump");

		hp:SetText(horseDef.MinHP);
		speed:SetText(horseDef.MinLandSpeed);
		jump:SetText(horseDef.MinJumpHeight);

		--技能
		NewStoreFrame_SetRideSkill(storeHorseDef);
		
		
		--按钮
		--SetStoreHorseBtn(horseId);
	else
		
	end
end

--技能: 参考: SetHorseSkill(storeHorseDef);
function NewStoreFrame_SetRideSkill(storeHorseDef)
	Log("NewStoreFrame_SetRideSkill");
	local tipFrameUI = "NewStoreFrameRideLeftTipFrame";

	for i=1, 3 do
		local skill = getglobal(tipFrameUI .. "Skill" .. i);

		if storeHorseDef.Skill[i - 1] > 0 then
			--已解锁
			skill:Show();
			--skill:SetClientID(storeHorseDef.Skill[i - 1]);

			local normal = getglobal(skill:GetName().."Normal");
			local desc = getglobal(skill:GetName().."Desc");
			local horseAbilityDef = DefMgr:getHorseAbilityDef(storeHorseDef.Skill[i-1]);

			--1. 技能图标
			if horseAbilityDef ~= nil then
				normal:SetTexture("ui/rideskillicons/"..horseAbilityDef.Icon..".png");
			end

			--2. 技能描述
			local text = "" .. horseAbilityDef.Name .. "：" .. horseAbilityDef.Desc;
			desc:SetText(text, 235, 203, 151);

			local lines = desc:GetTextLines();
			local height = 85 - ((4 - lines) * 21 / 2);
			desc:resizeRichHeight(height);			--这两句句话是为了让文字居中, 用SetPoint()调整位置貌似无效, 还是取的xml中的矩形.

			if i == 3 then
				if IsPreviw then
				--	getglobal(skill:GetName().."HighLight"):Show();
				else 
				--	getglobal(skill:GetName().."HighLight"):Hide();
				end
			end
		else
			skill:Hide();
		end	
	end 
end

--装扮--------------------------------------------------------------------------------------------------
switchgrop = true;


function SetGropSwitchBtnState()
	if switchgrop then
		getglobal("NewStoreFrameSkinPage2Grop1GropSwitchPoint"):SetPoint("right", "NewStoreFrameSkinPage2Grop1GropSwitch", "right", -27, -2);
	else
		getglobal("NewStoreFrameSkinPage2Grop1GropSwitchPoint"):SetPoint("left", "NewStoreFrameSkinPage2Grop1GropSwitch", "left", 25, -2);
	end
end 

function SkinGropSwitch_OnMouseDown()
	local switchName 	= this:GetName();
	local state			= false;
	local bkg 			= getglobal(this:GetName().."Bkg");
	local point 		= getglobal(switchName.."Point");
	if point:GetRealLeft() - bkg:GetRealLeft() > 15  then			--先前状态：开
		point:SetPoint("left", this:GetName(), "left", 25, -2);
	
		state = false;
	else									--先前状态：关
		point:SetPoint("right", this:GetName(), "right", -27, -2);
		-- NewStoreFrameSkin_GropItemLayout(2);
		state = true;
	end
		-- SetDefaultArchiveBtn();
		switchgrop = state;	
		UpdateAvatarSeatInfo()
		NewStoreFrameSkin_GropItemLayout(2);
end

function unAvatarResFile(path, fileName)
	if gFunc_isStdioFileExist(path..fileName..".zip") then
		UIActorBodyManager:unAvatarResZip(fileName);
	end
end

function NewStoreFrameSkin_OnLoad()
	Log("NewStoreFrameSkin_OnLoad:");

	this:setUpdateTime(0.05);
end

function NewStoreFrameSkin_OnShow()
	Log("NewStoreFrameSkin_OnShow:");
	ClientMgr:setDownloadOrder(false);

	if not getkv("skin_work_redtag3") then
		getglobal("NewStoreFrameSkinTabBtn3RedTag"):Show();
	else
		getglobal("NewStoreFrameSkinTabBtn3RedTag"):Hide();
	end

	--2. 加载皮肤定义(沿用老接口)
	UpdateCanShowSkinDef();

	--4. 是否首次显示
	if g_NewStoreFrame_SkinVar.IsFirstShow then
	    if IsDownAvatarFile == 1 then
			WWW_down_1000_productions();
		end
		SeatInfoControl:SetLoading(false);
		local currentID = AccountManager:avatar_seat_current();
		if currentID then
			SeatInfoControl:SetPlayUseSeatID(currentID);
		end

		g_NewStoreFrame_SkinVar.IsFirstShow = false;
		NewStoreFrameSkinTabBtn_OnClick(g_NewStoreFrame_SkinVar.CurTabIndex);
	end

	--3. 皮肤分组
	NewStoreFrameSkin_UpdateSkinGroup();
	
		--4. 刷新皮肤列表.
		NewStoreFrameSkin_GropItemLayout(g_NewStoreFrame_SkinVar.CurTabIndex);

	--5. 当前选中的皮肤索引
	CurSelectStoreSkinIndex = GetCurSkinIndex();
	if CurSelectStoreSkinIndex <= 0 then
		CurSelectStoreSkinIndex = 1;
	end

	if not getkv("skin_work_redtag4") and g_ShowAvatarSeat_Table.usedSeatNum>0 then
		getglobal("NewStoreFrameSkinTabBtn2RedTag"):Show();
	else
		getglobal("NewStoreFrameSkinTabBtn2RedTag"):Hide();
	end
end

function NewStoreFrameSkin_OnHide()
	ClientMgr:setDownloadOrder(true);
	ClientMgr:UiBreakAllLoad();
	Log("NewStoreFrameSkin_OnHide:");
	
end

--打开皮肤界面, 并切换到"已拥有"的标签页. 被调函数: AccelKey_StoreSkin();
function NewStoreFrameSkin_OpenMySkin(type)
	Log("NewStoreFrameSkin_OpenMySkin:");

	if not getglobal("NewStoreFrame"):IsShown() then
		getglobal("NewStoreFrame"):Show();
	end

	--切换到"皮肤"
	NewStoreFrame_LeftBtnState(1);

	g_NewStoreFrame_SkinVar.CurTabIndex = 2;

	--切换到"已拥有"
	NewStoreFrameSkinTabBtn_OnClick(2);

	g_EnterStoreFromWhere = type;
end

--打开皮肤界面, 并切换到"定制库"的标签页. 被调函数: AccelKey_StoreSkin();
function NewStoreFrameSkin_OpenAvator()
	Log("NewStoreFrameSkin_OpenAvator:");

	g_NewStoreFrame_SkinVar.CurTabIndex = 3;

	if not getglobal("NewStoreFrame"):IsShown() then
		getglobal("NewStoreFrame"):Show();
	end

	--切换到"皮肤"
	NewStoreFrame_LeftBtnState(1);

	--切换到"已拥有"
	NewStoreFrameSkinTabBtn_OnClick(3);
end

--标签按钮点击, 切换页面
function NewStoreFrameSkinTabBtn_OnClick(id)
	print("NewStoreFrameSkinTabBtn_OnClick")
	if id == 3 and not getkv("skin_work_redtag3") then
		setkv("skin_work_redtag3", true);
		getglobal("NewStoreFrameSkinTabBtn3RedTag"):Hide();
	end

	if id == 2 and not getkv("skin_work_redtag4") then
		setkv("skin_work_redtag4", true);
		getglobal("NewStoreFrameSkinTabBtn2RedTag"):Hide();
	end

	for i = 1, #(g_NewStoreFrame_SkinVar.TabBtn) do
		local btnUI = g_NewStoreFrame_SkinVar.TabBtn[i].uiName;
		local normal = getglobal(btnUI .. "Normal");
		local check = getglobal(btnUI .. "Check");
		local name = getglobal(btnUI .. "Name");
		local page = getglobal(g_NewStoreFrame_SkinVar.TabBtn[i].pageName);

		g_AvatarPartTypeGropVar.ShowView = 1;
		if i == id then
			--选中
			normal:Hide();
			check:Show();
			name:SetTextColor(108, 75, 59);

			--1. 记录当前标签索引
			g_NewStoreFrame_SkinVar.CurTabIndex = id;
			
			if id == 2 and SeatInfoControl:GetLoading() then
				
			else
				--3. 皮肤分组	
				NewStoreFrameSkin_UpdateSkinGroup();
			
				--4. 刷新皮肤列表.
				NewStoreFrameSkin_GropItemLayout(id);
			end

			--5. 切换页面
			page:Show();
		else
			--未选中
			normal:Show();
			check:Hide();
			name:SetTextColor(179, 147, 105);

			--隐藏页面
			page:Hide();
		end
	end
end

function SetDefaultAvatarModel(model)
	if model == nil then return end 
	model:addAvatarPartModel(2, 1);	
	model:addAvatarPartModel(3, 4);
	model:addAvatarPartModel(4, 6);
end

--格子位置初始化
--格子布局
function NewStoreFrameSkin_GropItemLayout(CurTabIndex)
	Log("NewStoreFrameSkin_GropItemLayout: CurTabIndex = " .. CurTabIndex);
	if CurTabIndex == 3 then
		if g_AvatarPartInfo_Table.Official.PartNum <= 0 then
			UpdateAvatarPartDefInfo()
		end

		local avatarName = "NewStoreFrameSkinPage3ModelViewRole";
		local skinView1 = getglobal(avatarName);
		skinView1:setCameraWidthFov(30);
		skinView1:setCameraLookAt(0, 220, -1200, 0, 128, 0);
		skinView1:setActorPosition(0, 20, -320);
		
		if IsResetTempSeta then
			UIActorBodyManager:releaseAvatarBody(100)
			local player1 = UIActorBodyManager:getAvatarBody(100, false);
			player1:setBodyType(3);
			IsResetTempSeta = false

			for i = 1, #t_AvatarStoreTempSeta.partList do
				t_AvatarStoreTempSeta.partList[i].partID = 0
				t_AvatarStoreTempSeta.partList[i].modelID = 0
			end

			SetDefaultAvatarModel(player1);
			
			t_AvatarStoreTempSeta.partList[1].partID = 1;
			t_AvatarStoreTempSeta.partList[1].modelID = 2;
			t_AvatarStoreTempSeta.partList[4].partID = 4;
			t_AvatarStoreTempSeta.partList[4].modelID = 3;
			t_AvatarStoreTempSeta.partList[6].partID = 6;
			t_AvatarStoreTempSeta.partList[6].modelID = 4;

			player1:attachUIModelView(skinView1, 0, false);
			player1:setScale(1.4);
		else
			local player1 = UIActorBodyManager:getAvatarBody(100, false);
			player1:setBodyType(3);
			player1:attachUIModelView(skinView1, 0, false);
			player1:setScale(1.4);
		end
		--store avatar part type layout
		NewStoreFrameAvatarPartType_GropItemLayout();
	else
		local w = 0;
		local y = 0;
		local row = 1;
		local col = 1;
		local width = 207;
		local hight = 285;
		local totalY = 0;
		local topOffset = 35;
		local leftOffset = 30;
		local TabBtn = g_NewStoreFrame_SkinVar.TabBtn[CurTabIndex];

		if TabBtn then
			--分页
			local pageConfig = TabBtn.pageConfig;
			local pageUIName = TabBtn.pageName;
			local planeUIName = pageUIName .. "Plane";
			local planeObj = getglobal(planeUIName);

			if pageConfig and pageConfig.Grop and #(pageConfig.Grop) > 0 then
				local grop = pageConfig.Grop;

				if CurTabIndex == 2 and j == 1 then
					local gropSwitch = getglobal(gropUIName .. "GropSwitch");
					gropSwitch:Show();	
					SetGropSwitchBtnState();
				end

				--1. 坑位数字信息
				if grop[1].bShowNumTxt then
					local numTxtObj = getglobal(pageUIName .. "Grop1NumTxt");
					numTxtObj:Show();
					NewStoreFrame_SeatNumTxtSet(numTxtObj);
				end

				for j = 1, 999 do
					--分组
					local gropUIName = pageUIName .. "Grop" .. j;
					if not HasUIFrame(gropUIName) then
						break;
					end
					
					local gropTitle = getglobal(gropUIName .. "Title");
					local gropObj = getglobal(gropUIName);
					local textW = gropTitle:GetTextExtentWidth(GetS(20232));
					local tipsObj = getglobal("NewStoreFrameSkinPage2Grop3Tips");
					tipsObj:Show();
					tipsObj:SetPoint("left", "NewStoreFrameSkinPage2Grop3TitleBkg", "left", textW + 8 + 10, 2);

					--列表长度大于0, 或者需要解锁坑位栏
					if (j <= #grop and grop[j].skinDefList and #grop[j].skinDefList > 0) or (grop[j] and grop[j].bUnlockBtn) then
						if i == 2 then
							Log("LLLOG: 222");
						end

						--这一组配置了皮肤
						gropObj:Show();

						--1. 组标题
						gropTitle:SetText(GetS(grop[j].nameID));

						--2. 排列格子
						for k = 1, 999 do
							local itemName = gropUIName .. "Item" .. k;
							if not HasUIFrame(itemName) then
								break;
							end

							if i == 2 then
								Log("LLLOG: 333");
							end

							local item = getglobal(itemName);

							if k <= #grop[j].skinDefList then
								item:Show();
								hight = 285;
							
								if CurTabIndex == 2 and j == 1 and not switchgrop then
									item:Hide();
									hight = 0;
								else
									row = math.floor((k - 1) / 5);
									col = (k - 1) % 5;
									x = col * width + leftOffset;
									y = row * hight + topOffset;
									item:SetPoint("topleft", gropUIName, "topleft", x, y);

									--3. 更新格子信息
									print("NewStoreFrameSkin_GropItemLayout", k, grop[j].skinDefList[k])
									local bIsEmpty = nil;
									if grop[j].skinDefList[k] and grop[j].skinDefList[k].bIsEmpty then
										bIsEmpty = grop[j].skinDefList[k].bIsEmpty;
									else
										if grop[j].skinDefList[k] then
											print("isEmpty-->NewStoreFrameSkin_GropItemLayout-->1", k, grop[j].skinDefList[k]);
										else
											print("isEmpty-->NewStoreFrameSkin_GropItemLayout-->2", k, grop[j].skinDefList);
										end
									end
									
									if CurTabIndex == 2 and (j == 1 or j == 3) then
										threadpool:work(function()
											NewStoreFrameSkin_UpdateSignalAvatarSeatItem(item, grop[j].skinDefList[k], k, bIsEmpty);
										end)
									else
										threadpool:work(function()
											NewStoreFrameSkin_UpdateSignalSkinItem(item, grop[j].skinDefList[k], k, bIsEmpty);
										end)
									end
								end
							else
								item:Hide();
							end
						end

						-- --3. 解锁坑位栏
						local unlockItem = getglobal(gropUIName .. "UnlockSeat");
						local descTxtObj = getglobal(gropUIName .. "UnlockSeat" .. "Desc");
						local itemIndex = #grop[j].skinDefList + 1;
						if grop[j].bUnlockBtn and (g_ShowAvatarSeat_Table.ownSeatNum < 20) then
							NewStoreFrame_SeatUnlockDesc(descTxtObj);
							unlockItem:Show();
							row = math.floor((itemIndex - 1) / 5);
							col = (itemIndex - 1) % 5;
							x = col * width + leftOffset;
							y = row * hight + topOffset;
							unlockItem:SetPoint("topleft", gropUIName, "topleft", x, y);
						else
							unlockItem:Hide();
						end							
						if CurTabIndex == 2 and j == 1 and not switchgrop then
							unlockItem:Hide();
						end
						
						if y == 0 then
							y = 30
						end
						--3. 重置组大小, 并且排列组
						local gropWidth = 1080;
						----???注意这要改下
						if y == 0 then
							y = 30
						end

						local gropHight = y + hight;
						Log("gropWidth = " .. gropWidth .. ", gropHight = " .. gropHight);
						gropObj:SetSize(gropWidth, gropHight);
						gropObj:SetPoint("top", planeUIName, "top", 0, totalY);
						totalY = totalY + gropHight;
					else
						--多余的隐藏
						gropObj:Hide();
					end
				end
				
				--4. 重置滑动框大小
				local planeWidth = 1080;
				local boxHight = getglobal(pageUIName):GetRealHeight();
				if totalY < boxHight then totalY = boxHight end;
				Log("planeWidth = " .. planeWidth .. ", totalY = " .. totalY);
				planeObj:SetSize(planeWidth, totalY);
			end
		end
		IsResetModel = false;
	end
end

--给皮肤分组, 依据是标签: tag: 参考:UpdateStoreSkin(). t_CanShowSkinDef
function NewStoreFrameSkin_UpdateSkinGroup()
	Log("NewStoreFrameSkin_UpdateSkinGroup:");

	--清空皮肤组.skinDefList
	--g_NewStoreFrame_SkinVar.TabBtn = {{"pageConfig":{"Grop":[]}},{"pageConfig":{"Grop":[]}}}
	for j = 1, 2 do
		local pageConfig = g_NewStoreFrame_SkinVar.TabBtn[j].pageConfig;
		for i = 1, 10 do	
			if pageConfig and pageConfig.Grop and pageConfig.Grop[i] and pageConfig.Grop[i].skinDefList then
				pageConfig.Grop[i].skinDefList = nil;
				pageConfig.Grop[i].skinDefList = {};
			end
		end
	end
	
	for i = 0, #t_CanShowSkinDef do
		local skinDef = t_CanShowSkinDef[i];
		--1. 页面1: 装扮库
		if skinDef then
			--方案一: 根据表里面的tag标签分组
			--[[
			if skinDef.Tag and skinDef.Tag > 0 then
				Log("tag = " .. skinDef.Tag);

				--索引比标签大一, 因为第一组被无标签占用了.
				local index = skinDef.Tag + 1;
				if g_NewStoreFrame_SkinVar.TabBtn[1].pageConfig.Grop[index] then
					table.insert(g_NewStoreFrame_SkinVar.TabBtn[1].pageConfig.Grop[index].skinDefList, skinDef);
				end
			else
				--无标签的归为第一组
				table.insert(g_NewStoreFrame_SkinVar.TabBtn[1].pageConfig.Grop[1].skinDefList, skinDef);
			end
			]]

			--方案二: 根据lua表里的skinIDList分组.
			local grop = g_NewStoreFrame_SkinVar.TabBtn[1].pageConfig.Grop;
			if grop then
				--1. 热卖
				local idList = grop[1].skinIDList;		--热卖
				local idList_2 = grop[2].skinIDList;	--经典
				local bCanShow = true;		--可否显示在经典列表
				if idList then
					for j = 1, #idList do
						if skinDef.ID == idList[j] then
							--Log("LLLOG!!!, id = " ..skinDef.ID);
							table.insert(grop[1].skinDefList, skinDef);
							bCanShow = false;
							break;
						end
					end

					if bCanShow and 999 ~= skinDef.ID then
						--经典:显示除了热卖中的所有皮肤
						table.insert(grop[2].skinDefList, skinDef);
					end
				end
			end

			--2. 页面2: 已拥有
			local selectedModel = skinDef.ID;
			local skinTime = AccountManager:getAccountData():getSkinTime(selectedModel);
			if skinTime ~= 0 then
				Log("MySkin skinID = " .. selectedModel);
				table.insert(g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[2].skinDefList, skinDef);
			end
		end
	end

	if g_NewStoreFrame_SkinVar.CurTabIndex == 2 then
		UpdateAvatarSeatInfo();
	end
end

g_MpActorAvatarInfo_Table = {
	--{uin = 0, seatInfo = {}},
}

function MpActorAvatarDel(uin)
	-- for i = 1, #g_MpActorAvatarInfo_Table do
	-- 	if g_MpActorAvatarInfo_Table[i] and g_MpActorAvatarInfo_Table[i].uin == uin then
	-- 		g_MpActorAvatarInfo_Table[i] = nil
	-- 	end
	-- end
end

function CheckSeatInfoIsEqual(seat1, seat2)
	local seat1Md5 = gFunc_getmd5(table.tostring(seat1));
	local seat2Md5 = gFunc_getmd5(table.tostring(seat2));
	print("CheckSeatInfoIsEqual=", seat1Md5, seat2Md5);
	if seat1Md5 == seat2Md5 then
		return true
	end

	return false;
end

function MpActorAvatarInfo(uin, seatID)
	local code, info = AccountManager:avatar_other_seat_info(uin, seatID);
	print("MpActorAvatarInfo1", uin, seatID, code, info);
	if code == 0 and info and info.skin then
		if info.texture and gFunc_isStdioFileExist(info.texture) then
			SetPlayARModelTexture(uin, info.texture);
		end

		if g_MpActorAvatarInfo_Table[uin] and CheckSeatInfoIsEqual(g_MpActorAvatarInfo_Table[uin], info) then
			InGameAddAvatarPart(uin);
			return;
		end

		g_MpActorAvatarInfo_Table[uin] = info;
		--检查 加载模型
		local uinInfo = {}
		uinInfo.Uin = uin;
		uinInfo.Info = {};
		for k, v in pairs(info.skin) do
			if v.cfg.ModelID <= 5 or (v.skin and v.skin.ExpireTime and not PartIsExpire(v.skin.ExpireTime)) then
				local info = {};
				info.ModelID = v.cfg.ModelID;
				table.insert(uinInfo.Info, info);
			end
		end
		print("MpActorAvatarInfo", uinInfo);

		examine_assign_productions(uinInfo);
	end
end

function SetPlayARModelTexture(uin, texture)
	local player = nil;
	if CurMainPlayer ~= nil and CurMainPlayer:getUin() == uin then
		player = CurMainPlayer;
	else
		if ClientCurGame:isInGame() == false then
			return
		end
		player = ClientCurGame:getPlayerByUin(uin)
		if player == nil then
			return;
		end
	end

	if player ~= nil and player:getBody() ~= nil then
		local model = player:getBody();
		model:hideAvatarPartModel(1);
		model:hideAvatarPartModel(4);
		model:hideAvatarPartModel(6);
	   	model:resetAcotorTexture(texture);
	end

	if player ~= nil and player:getUIViewBody() ~= nil then
		local model = player:getUIViewBody();
		model:hideAvatarPartModel(1);
		model:hideAvatarPartModel(4);
		model:hideAvatarPartModel(6);
	   	model:resetAcotorTexture(texture);
	end
end

--暂未用到 待定
function PlayAddDefalutAvatarPart(uin)
	local player = nil;
	if CurMainPlayer ~= nil and CurMainPlayer:getUin() == uin then
		player = CurMainPlayer;
	else
		if ClientCurGame:isInGame() == false then
			return
		end
		player = ClientCurGame:getPlayerByUin(uin)
		if player == nil then
			return;
		end
	end

	if player ~= nil and player:getBody() ~= nil then
	   SetDefaultAvatarModel(player:getBody());
	end

	if player ~= nil and player:getUIViewBody() ~= nil then
		SetDefaultAvatarModel(player:getUIViewBody());
	end
end

function AddAvatarPart(uin, modelID)	
	if uin and modelID and g_MpActorAvatarInfo_Table[uin] then
		if CurMainPlayer ~= nil and CurMainPlayer:getUin() == uin then
			player = CurMainPlayer;
		else
			if ClientCurGame:isInGame() == false then
				return
			end

			player = ClientCurGame:getPlayerByUin(uin);
			if player == nil then
				return;
			end
		end
		
		local seatSkinDef = g_MpActorAvatarInfo_Table[uin];
		local modelID = modelID;
		local partID = GetAvatarPartID(modelID);
		
		if partID == 2 then
			if player:getBody() ~= nil then
				player:getBody():setBodyType(3);
			    player:getBody():exchangePartFace(modelID,partID, true);
			end

			if player:getUIViewBody() ~= nil then
				player:getUIViewBody():setBodyType(3);
			    player:getUIViewBody():exchangePartFace(modelID,partID, true);
			end
		else
			if player:getBody() ~= nil then
				player:getBody():setBodyType(3);
			    player:getBody():addAvatarPartModel(modelID,partID);

			   if seatSkinDef.skin[partID].skin.Data and seatSkinDef.skin[partID].skin.Data.DyeInfo and #seatSkinDef.skin[partID].skin.Data.DyeInfo > 0 then
					local dyeInfo = seatSkinDef.skin[partID].skin.Data.DyeInfo;
					for k = 1, #dyeInfo do
						if #dyeInfo[k] == 4 then
							player:getBody():alterAvatarPartColor(dyeInfo[k][2], dyeInfo[k][3], dyeInfo[k][4], partID, modelID, dyeInfo[k][1]);
						end
					end
				end
			end

			if player:getUIViewBody() ~= nil then
				player:getUIViewBody():setBodyType(3);
				player:getUIViewBody():addAvatarPartModel(modelID,partID);
				if seatSkinDef.skin[partID].skin.Data and seatSkinDef.skin[partID].skin.Data.DyeInfo and #seatSkinDef.skin[partID].skin.Data.DyeInfo > 0 then
					local dyeInfo = seatSkinDef.skin[partID].skin.Data.DyeInfo;
					for k = 1, #dyeInfo do
						if #dyeInfo[k] == 4 then
							player:getUIViewBody():alterAvatarPartColor(dyeInfo[k][2], dyeInfo[k][3], dyeInfo[k][4], partID, modelID, dyeInfo[k][1]);
						end
					end
				end
			end
		end

		if g_MpActorAvatarInfo_Table[uin].scale and g_MpActorAvatarInfo_Table[uin].scale > 0.8 and g_MpActorAvatarInfo_Table[uin].scale < 1.3 then
			if player:getBody() ~= nil then
			   player:getBody():setScale(g_MpActorAvatarInfo_Table[uin].scale);
			end 
		end
	end
end

-- uin 获取avatar 特效id
function GetAvatarEffectID(uin)
	if not uin or uin <= 0 then
		return 0, 0;
	end

	local seatInfo = nil;
	if g_MpActorAvatarInfo_Table[uin] then
		seatInfo = g_MpActorAvatarInfo_Table[uin];
	end

	if seatInfo and seatInfo.skin and seatInfo.skin[9] and seatInfo.skin[9].skin and seatInfo.skin[9].skin.ModelID and seatInfo.skin[9].skin.ModelID > 0 then
		return 9, tonumber(seatInfo.skin[9].skin.ModelID);
	end

	return 0, 0;
end

--uin 获取 avatar 坑位
function GetAvatarSeatID(uin)
	local seatId = -1
	if g_MpActorAvatarInfo_Table[uin] then
		seatId = g_MpActorAvatarInfo_Table[uin].seatid
	end
	return tonumber(seatId)
end

function InGameAddAvatarPart(uin)
	print("InGameAddAvatarPart", uin)
	if uin == nil or uin <= 0 then
		return
	end

	if g_MpActorAvatarInfo_Table[uin] then
		if  CurMainPlayer ~= nil and CurMainPlayer:getUin() == uin then
			player = CurMainPlayer;
		else
			if ClientCurGame:isInGame() == false then
				return
			end
			player = ClientCurGame:getPlayerByUin(uin)
			if player == nil then
				return;
			end
		end
		
		local seatSkinDef = g_MpActorAvatarInfo_Table[uin];
		for k, v in pairs(seatSkinDef.skin) do
			if v and (v.cfg.ModelID <= 5 or v.skin) then
				local modelID = v.cfg.ModelID;
				local partID = v.cfg.Part;

				if partID == 2 then
					if player:getBody() ~= nil then
					   	player:getBody():exchangePartFace(modelID,partID, true);
					end
					if player:getUIViewBody() ~= nil then
					   	player:getUIViewBody():exchangePartFace(modelID,partID, true);
					end
				else
					if player:getBody() ~= nil then
					  	player:getBody():addAvatarPartModel(modelID,partID);

					   	if v.skin.Data and v.skin.Data.DyeInfo and #v.skin.Data.DyeInfo > 0 then
							for k = 1, #v.skin.Data.DyeInfo do
								local blockInfo = v.skin.Data.DyeInfo[k];
								if #blockInfo == 4 then
									player:getBody():alterAvatarPartColor(blockInfo[2], blockInfo[3], blockInfo[4], partID, modelID, blockInfo[1]);
								end
							end
						end
					end

					if player:getUIViewBody() ~= nil then
						player:getUIViewBody():addAvatarPartModel(modelID,partID);
						if v.skin.Data and v.skin.Data.DyeInfo and #v.skin.Data.DyeInfo > 0 then
							for k = 1, #v.skin.Data.DyeInfo do
								local blockInfo = v.skin.Data.DyeInfo[k];
								if #blockInfo == 4 then
									player:getUIViewBody():alterAvatarPartColor(blockInfo[2], blockInfo[3], blockInfo[4], partID, modelID, blockInfo[1]);
								end
							end
						end
					end
				end
			end
		end

		if seatSkinDef.scale and seatSkinDef.scale > 0.8 and seatSkinDef.scale < 1.3 then
			if player:getBody() ~= nil then
			   player:getBody():setScale(seatSkinDef.scale);
			end 
		end
	end
end

function ClientGetRoleAvatarInfo(uin, seatId)
	print("ClientGetRoleAvatarInfo", uin, seatId)
	local seatID = tonumber(seatId);
	if uin and seatID then
		threadpool:work(function()
			MpActorAvatarInfo(uin, seatID)
			end)
	end
end

function NewStoreFrameSkin_UpdateSignalAvatarSeatItem(item, skinDef, uiId, bIsEmpty)
	print("NewStoreFrameSkin_UpdateSignalAvatarSeatItem", skinDef);
	if item and skinDef then
		local gropID = item:GetParentFrame():GetClientID();
		local itemUIName = item:GetName();
		local name = getglobal(itemUIName .. "Name");
		local icon = getglobal(itemUIName .. "Icon");
		local skinView = getglobal(itemUIName .. "View");
		local itemUIID = getglobal(itemUIName):GetClientID();
		local spIconObj = getglobal(itemUIName .. "SpIcon");
		local addIconObj = getglobal(itemUIName .. "addIcon");
		local arAddIconObj = getglobal(itemUIName .. "ARAddIcon");
		local numObj = getglobal(itemUIName .. "Num");

		numObj:Hide();
		spIconObj:Hide();
		addIconObj:Hide();
		arAddIconObj:Hide();
		
		if bIsEmpty then
			--LLDO:空坑位
			getglobal(itemUIName .. "Tag"):Hide();
			getglobal(itemUIName .. "CastBtn"):Hide();
			getglobal(itemUIName .. "UseBtn"):Hide();
			getglobal(itemUIName .. "BuyBtn"):Hide();
			getglobal(itemUIName .. "DeleteBtn"):Hide();
			getglobal(itemUIName .. "Name"):Hide();
			getglobal(itemUIName .. "NameBkg"):Hide();
		
			spIconObj:Show();
			
			if gropID == 1 then
				local num = SeatInfoControl:GetAvatarSeatCon():GetNullSeatNum();
				if not num then
					num = 0;
				end

				numObj:Show();
				numObj:SetText(GetS(20239, num));

				getglobal(itemUIName .. "addIcon"):Show();
			elseif gropID == 3 then
				local num = SeatInfoControl:GetARSeatCon():GetNullSeatNum();
				if not num then
					num = 0;
				end

				numObj:Show();
				numObj:SetText(GetS(20239, num));
				getglobal(itemUIName .. "ARAddIcon"):Show();
			end

			skinView:Hide();
			return;
		end

		if skinDef and skinDef.seatid and skinDef.seatid > 0 then
			getglobal(itemUIName):Show()
			local seatId = skinDef.seatid;

			name:SetText(skinDef.name);
			name:Show();
			getglobal(itemUIName .. "Tag"):Hide();
			getglobal(itemUIName .. "CastBtn"):Hide();
			getglobal(itemUIName .. "addIcon"):Hide();
			 
			local deleteBtn = itemUIName .. "DeleteBtn";
			getglobal(deleteBtn):Show();
			getglobal(itemUIName.."NameBkg"):Show();
			
			--threadpool:work(function()
				UpdateAvatarSeatModel(gropID, skinView, skinDef);
			--end)

			local useBtnUIName = itemUIName .. "UseBtn";
			local useBtnObj = getglobal(useBtnUIName);
			local useBtnNameObj = getglobal(useBtnUIName .. "Name");
			local useBtnBkg = getglobal(useBtnUIName .. "Bkg");

			local buyBtnUIName = itemUIName .. "BuyBtn";
			local buyBtnObj = getglobal(buyBtnUIName);
			
			buyBtnObj:Hide();
			useBtnObj:Show();

			local curSeatID = AccountManager:avatar_seat_current()
			if seatId == curSeatID then
				--正在使用的皮肤. "取消"
				useBtnNameObj:SetText(GetS(3018));
				useBtnNameObj:SetTextColor(237, 131, 24);
				useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitex4.xml");
				useBtnBkg:SetTexUV("sdjm_btn01");
			else
				--"使用"
				useBtnNameObj:SetText(GetS(186));
				useBtnNameObj:SetTextColor(254, 248, 219);
				useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
				useBtnBkg:SetTexUV("hdfl_btn_lq01");
			end
		end
	end
end

--更新单个格子信息:
function NewStoreFrameSkin_UpdateSignalSkinItem(item, skinDef, uiId, bIsEmpty)
	if item and skinDef then
		local gropID = item:GetParentFrame():GetClientID();
		local itemUIName = item:GetName();
		local name = getglobal(itemUIName .. "Name");
		local icon = getglobal(itemUIName .. "Icon");
		local skinView = getglobal(itemUIName .. "View");
		local itemUIID = getglobal(itemUIName):GetClientID();
		local spIconObj = getglobal(itemUIName .. "SpIcon");
		local addIconObj = getglobal(itemUIName .. "addIcon");
		local arAddIconObj = getglobal(itemUIName .. "ARAddIcon");
		local numObj = getglobal(itemUIName .. "Num");

		numObj:Hide();
		spIconObj:Hide();
		addIconObj:Hide();
		arAddIconObj:Hide();
		
		if bIsEmpty then
			--LLDO:空坑位
			getglobal(itemUIName .. "Tag"):Hide();
			getglobal(itemUIName .. "CastBtn"):Hide();
			getglobal(itemUIName .. "UseBtn"):Hide();
			getglobal(itemUIName .. "BuyBtn"):Hide();
			getglobal(itemUIName .. "DeleteBtn"):Hide();
			getglobal(itemUIName .. "Name"):Hide();
			getglobal(itemUIName .. "NameBkg"):Hide();
		
			spIconObj:Show();
			
			if gropID == 1 then
				local num = SeatInfoControl:GetAvatarSeatCon():GetNullSeatNum();
				if not num then
					num = 0;
				end

				numObj:Show();
				numObj:SetText(GetS(20239, num));

				getglobal(itemUIName .. "addIcon"):Show();
			elseif gropID == 3 then
				local num = SeatInfoControl:GetARSeatCon():GetNullSeatNum();
				if not num then
					num = 0;
				end

				numObj:Show();
				numObj:SetText(GetS(20239, num));
				getglobal(itemUIName .. "ARAddIcon"):Show();
			end

			skinView:Hide();
			return;
		end

		if skinDef and skinDef.seatid and skinDef.seatid > 0 then
			print("==============================================")
			-- getglobal(itemUIName):Show()
			-- local seatId = skinDef.seatid;

			-- name:SetText(skinDef.name);
			-- name:Show();
			-- getglobal(itemUIName .. "Tag"):Hide();
			-- getglobal(itemUIName .. "CastBtn"):Hide();
			-- getglobal(itemUIName .. "addIcon"):Hide();
			 
			-- local deleteBtn = itemUIName .. "DeleteBtn";
			-- getglobal(deleteBtn):Show();
			-- getglobal(itemUIName.."NameBkg"):Show();
			
			-- threadpool:work(function()
			-- 	UpdateAvatarSeatModel(gropID, skinView, skinDef);
			-- end)

			-- local useBtnUIName = itemUIName .. "UseBtn";
			-- local useBtnObj = getglobal(useBtnUIName);
			-- local useBtnNameObj = getglobal(useBtnUIName .. "Name");
			-- local useBtnBkg = getglobal(useBtnUIName .. "Bkg");

			-- local buyBtnUIName = itemUIName .. "BuyBtn";
			-- local buyBtnObj = getglobal(buyBtnUIName);
			
			-- buyBtnObj:Hide();
			-- useBtnObj:Show();

			-- local curSeatID = AccountManager:avatar_seat_current()
			-- if seatId == curSeatID then
			-- 	--正在使用的皮肤. "取消"
			-- 	useBtnNameObj:SetText(GetS(3018));
			-- 	useBtnNameObj:SetTextColor(237, 131, 24);
			-- 	useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitex4.xml");
			-- 	useBtnBkg:SetTexUV("sdjm_btn01");
			-- else
			-- 	--"使用"
			-- 	useBtnNameObj:SetText(GetS(186));
			-- 	useBtnNameObj:SetTextColor(254, 248, 219);
			-- 	useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
			-- 	useBtnBkg:SetTexUV("hdfl_btn_lq01");
			-- end
		elseif skinDef.ID and skinDef.ID then
			--1. 信息
			name:SetText(skinDef.Name);
			--icon:SetTexture("ui/roleicons/"..skinDef.Head..".png");

			--2. 更新标签
			local tagUI = itemUIName .. "Tag";
			NewStoreFrameSkin_UpdateTag(tagUI, skinDef);

			--2. 模型
			skinView:setCameraWidthFov(30);
			skinView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
			skinView:setActorPosition(0, 0, -320);

			local selectedModel = skinDef.ID;
			local player = UIActorBodyManager:getSkinBody(selectedModel, false);
			player:attachUIModelView(skinView, 0, false);
			player:setScale(1.9);
			
			--icon:SetTextureHuires(UIActorBodyManager:getSkinBodyIcon(skinDef.ID));

			--2. 将item和skinDef.ID绑定
			item:SetClientUserData(0, skinDef.ID);

			--3. 使用按钮
			NewStoreFrameSkin_UpdateUseBtnState(itemUIName, skinDef);

			--4. 价格标识
			NewSkinInfo_UpdateCastBtn(itemUIName .. "CastBtn", skinDef);
		end
	end
end


--坑位 avatar模型刷新
function UpdateAvatarSeatModel(gropID, skinView, seatSkinDef)
	--2. 模型
	skinView:Show();
	skinView:setCameraWidthFov(30);
	skinView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	skinView:setActorPosition(0, 0, -320);

	local seatID = seatSkinDef.seatid;
	local player = UIActorBodyManager:getAvatarBody(seatID, false);
	local isResetModel = SeatInfoControl:GetIsResetModel(seatID);
	print("UpdateAvatarSeatModel", seatID)
	--if IsResetModel or isResetModel then
		local seatType = SeatInfoControl:GetSeatType(seatID);
		SeatInfoControl:SetIsResetModel(seatID, false);

		if gropID == 1 then
			player:setBodyType(3);
		elseif gropID == 3 then
			player:setBodyType(4);
		else
			return;
		end

		if seatType == 1 then
			SetDefaultAvatarModel(player);
		elseif seatType == 2 then
			if seatSkinDef.texture and gFunc_isStdioFileExist(seatSkinDef.texture) then
				player:hideAvatarPartModel(1);
				player:hideAvatarPartModel(4);
				player:hideAvatarPartModel(6);
				UIActorBodyManager:resetAcotorTexture(seatID, seatSkinDef.texture);
			else
				SetDefaultAvatarModel(player);
			end
		end
	
		for k, v in pairs(seatSkinDef.skin) do
			if v.cfg.ModelID <= 5 or (v.skin and v.skin.ExpireTime and not PartIsExpire(v.skin.ExpireTime)) then
				if k == 2 then
					player:exchangePartFace(v.cfg.ModelID, v.cfg.Part, true, "");
				else
					player:addAvatarPartModel(v.cfg.ModelID, v.cfg.Part);
				end
				 
				if v.skin and v.skin.Data and v.skin.Data.DyeInfo and #v.skin.Data.DyeInfo > 0 then
					for j = 1, #v.skin.Data.DyeInfo do
						local blockInfo = v.skin.Data.DyeInfo[j];
						if #v.skin.Data.DyeInfo[j] == 4 then
							player:alterAvatarPartColor(v.skin.Data.DyeInfo[j][2], 
														v.skin.Data.DyeInfo[j][3],
														v.skin.Data.DyeInfo[j][4],
														v.cfg.Part,
														v.cfg.ModelID,
														v.skin.Data.DyeInfo[j][1]);
						end
					end
				end
			end
		end
	--end

	player:setScale(seatSkinDef.scale * 1.5)
	player:attachUIModelView(skinView, 0, false)
end

--价格标识: 参考: NewSkinInfo_BuyBtnState();
function NewSkinInfo_UpdateCastBtn(btnUI, skinDef)
	--Log("NewSkinInfo_UpdateCastBtn:");
	--0: 7天, 1: 30天, 2: 永久
	local castIndex = 2;
	local costType = skinDef.MoneyType[castIndex];
	local costId = skinDef.ItemID[castIndex];
	local cost = skinDef.Price[castIndex];
	local skinTime = AccountManager:getAccountData():getSkinTime(skinDef.ID);

	local btn = getglobal(btnUI);
	local icon = getglobal(btnUI .. "Icon");
	local costRich = getglobal(btnUI .. "Cost");

	if skinTime < 0 then
		--已购买了永久
		btn:Hide();
	else
		btn:Show();

		if costType == 1 or costType == 3 or costType == 5 then 	--道具，可用迷你币替换、只道具、道具，可用迷你豆替换
			SetItemIcon(icon, costId);
			local hasNum = 	AccountManager:getAccountData():getAccountItemNum(costId);
		elseif costType == 2 then		--迷你币
			icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			icon:SetTexUV("jyzw_icon_minibi");			
		elseif costType == 4 then	--好友值
			icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			icon:SetTexUV("jyzw_icon_minidou");			
		end

		costRich:SetText(cost, 255, 255, 255);	
	end
end

--更新标签
function NewStoreFrameSkin_UpdateTag(tagUI, skinDef)
	Log("NewStoreFrameSkin_UpdateTag:");

	if tagUI and skinDef then
		local tag = getglobal(tagUI);
		local bkg = getglobal(tagUI .. "Bkg");
		local name = getglobal(tagUI .. "Name");

		tag:Hide();

		if skinDef.Tag == 3 then
			--特卖
			bkg:SetTexUV("sdjm_diban06");
			name:SetText(GetS(950));
			tag:Show();
		elseif skinDef.Tag == 1 then
			--限时
			local curTime = AccountManager:getSvrTime();		--os.time();
			local limitTime = skinDef.LimitEndTime - curTime;
			if skinDef.LimitBeginTime > 0 and curTime < skinDef.LimitEndTime and curTime > skinDef.LimitBeginTime then
				Log("beginTime = " .. skinDef.LimitBeginTime .. ", endTime = " .. skinDef.LimitEndTime);

				local day = math.floor(limitTime/86400);

				bkg:SetTexUV("sdjm_diban01");
				--name:SetText("剩" .. day .. "天");
				name:SetText(GetS(9009, day));
				tag:Show();
			end
		end
	end
end

--更新使用按钮信息:
--186: 使用. 3045: 购买. 使用中: 8014. 取消: 3018
function NewStoreFrameSkin_UpdateUseBtnState(itemUIName, skinDef)
	Log("NewStoreFrameSkin_UpdateUseBtnState:");

	local useBtnUIName = itemUIName .. "UseBtn";
	local useBtnObj = getglobal(useBtnUIName);
	local useBtnNameObj = getglobal(useBtnUIName .. "Name");
	local useBtnBkg = getglobal(useBtnUIName .. "Bkg");

	local buyBtnUIName = itemUIName .. "BuyBtn";
	local buyBtnObj = getglobal(buyBtnUIName);

	local selectedModel = skinDef.ID;
	local skinTime = AccountManager:getAccountData():getSkinTime(selectedModel);

	if skinTime == 0 then
		--未拥有: "购买"
		buyBtnObj:Show();
		useBtnObj:Hide();
	else
		--已拥有
		buyBtnObj:Hide();
		useBtnObj:Show();

		local skinModel = AccountManager:getRoleSkinModel();

		Log("selectedModel = " .. selectedModel .. ", skinModel = " .. skinModel);
		
		if skinModel == selectedModel then
			--正在使用的皮肤. "取消"
			useBtnNameObj:SetText(GetS(3018));
			useBtnNameObj:SetTextColor(237, 131, 24);
			useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitex4.xml");
			useBtnBkg:SetTexUV("sdjm_btn01");
		else
			--"使用"
			useBtnNameObj:SetText(GetS(186));
			useBtnNameObj:SetTextColor(254, 248, 219);
			useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
			useBtnBkg:SetTexUV("hdfl_btn_lq01");
		end
	end
end

function NewStoreFrameSkinListItemTemplate_OnClick_Handle(item)
	Log("NewStoreFrameSkinListItemTemplate_OnClick_Handle:");

	local itemUIName = item:GetName();
	local check = getglobal(itemUIName .. "Check");
	local id = item:GetClientUserData(0);
	--check:Show();

	for i = 1, #t_CanShowSkinDef do
		if t_CanShowSkinDef[i].ID == id then
			--记录当前索引.
			CurSelectStoreSkinIndex = i;
		end
	end
end

--删除坑位
function NewStoreFrameSkinListItemTemplateDeleteBtn_OnClick()
	local item = this:GetParentFrame();
	local uiID = item:GetClientID();

	local seatID = 0
	local parentId = this:GetParentFrame():GetParentFrame():GetClientID();

	if parentId == 1 then
		local AvatarSeatCon = SeatInfoControl:GetAvatarSeatCon();
		seatID = AvatarSeatCon:GetSeatID(uiID);
	elseif parentId == 3 then
		local ArSeatCon = SeatInfoControl:GetARSeatCon();
		seatID = ArSeatCon:GetSeatID(uiID);
	end

	--LLDO:删除二次确认
	MessageBox(5, GetS(9176), function(btn)
		if btn == 'left' then 	--确认
			if AccountManager:avatar_seat_current() == seatID then
				AccountManager:avatar_seat_takeoff()
			end

			local code = AccountManager:avatar_seat_reset(seatID);
			if code == 0 then
				UIActorBodyManager:releaseAvatarBody(seatID);
				if parentId == 1 then
					SeatInfoControl:GetAvatarSeatCon():InitSeatInfo(seatID);
				elseif parentId == 3 then
					SeatInfoControl:GetARSeatCon():InitSeatInfo(seatID);
				end
				SeatInfoControl:ResetSeatDefSort();
				NewStoreFrameSkinTabBtn_OnClick(2);
			else
				ShowGameTips(GetS(773), 3);
			end
		elseif btn == 'right' then 	--取消
			
		end
	end)
end

--使用avatar
function NewStoreFrameSkinListItemTemplateUseBtn_OnClick()
	Log("NewStoreFrameSkinListItemTemplateUseBtn_OnClick:");
	local useNameObj = getglobal(this:GetName() .. "Name");
	local item = this:GetParentFrame();
	local parentID = this:GetParentFrame():GetParentFrame():GetClientID();
	local uiID = item:GetClientID();

	if g_NewStoreFrame_SkinVar.CurTabIndex == 2 and (parentID == 1 or parentID == 3) then
		if parentID == 1 then
			local AvatarSeatCon = SeatInfoControl:GetAvatarSeatCon();
			seatID = AvatarSeatCon:GetSeatID(uiID);
		elseif parentID == 3 then
			local ArSeatCon = SeatInfoControl:GetARSeatCon();
			seatID = ArSeatCon:GetSeatID(uiID);
		end

		local curSeatID = AccountManager:avatar_seat_current()
		if not curSeatID or curSeatID == 0 or curSeatID == nil or curSeatID == "" then
			g_ShowAvatarSeat_Table.playUseSeatIndex = seatID
			local code = AccountManager:avatar_seat_use(seatID)
			if code == 0 then
				if ClientCurGame:isInGame() then
					local model = AccountManager:getRoleModel()
					local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), 0);
					CurMainPlayer:changePlayerModel(index, 0, tostring(seatID))
					CurMainPlayer:setActorSkin(3, index, seatID);
				end
				ShowGameTips(GetS(9284), 3)

		        statisticsGameEvent(20002, "%d", g_ShowAvatarSeat_Table.playUseSeatIndex)
			else
				print("NewStoreFrameSkinListItemTemplateUseBtn_OnClick-->code", code);
				g_ShowAvatarSeat_Table.playUseSeatIndex = 0
				ShowGameTips(GetS(37), 3)
				if ClientCurGame:isInGame() then
					local model = AccountManager:getRoleModel()
					local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), 0);
					CurMainPlayer:changePlayerModel(index);
					CurMainPlayer:setActorSkin(3, index, seatID);
				end
			end
		end
		
		if curSeatID and curSeatID > 0 then
			if seatID ~= curSeatID then
				local code = AccountManager:avatar_seat_use(seatID)
				if code == 0 then
					ShowGameTips(GetS(9284), 3)
					if ClientCurGame:isInGame() then
						local model = AccountManager:getRoleModel()
						local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), 0);
						CurMainPlayer:changePlayerModel(index, 0, tostring(seatID));
						CurMainPlayer:setActorSkin(3, index, seatID);
					end
				else
					ShowGameTips(GetS(37), 3)
					if ClientCurGame:isInGame() then
						local model = AccountManager:getRoleModel()
						local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), 0);
						CurMainPlayer:changePlayerModel(index);
						CurMainPlayer:setActorSkin(3, index, seatID);
					end
				end
			else
				local code = AccountManager:avatar_seat_takeoff()
				if code == 0 then
					ShowGameTips(GetS(614), 3)
					if ClientCurGame:isInGame() then
						local model = AccountManager:getRoleModel()
						local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), 0);
						CurMainPlayer:changePlayerModel(index, 0);
						CurMainPlayer:setActorSkin(3, index, seatID);
					end
				else
					ShowGameTips(GetS(37), 3)
					if ClientCurGame:isInGame() then
						local model = AccountManager:getRoleModel()
						local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), 0);
						CurMainPlayer:changePlayerModel(index);
						CurMainPlayer:setActorSkin(3, index, seatID);
					end
				end
			end
		end

		UpdateCanShowSkinDef();
		NewStoreFrameSkinTabBtn_OnClick(2)
	else	
		--切换选中的格子
		NewStoreFrameSkinListItemTemplate_OnClick_Handle(item);
		
		local skinDef = nil;
		local skinModel = item:GetClientUserData(0);
		for i = 1, #t_CanShowSkinDef do
			if skinModel == t_CanShowSkinDef[i].ID then
				skinDef = t_CanShowSkinDef[i];
			end
		end	

		if skinDef then
			Log("OK !!!");
			if string.find(useNameObj:GetText(), GetS(3018)) then
				NewStoreFrame_SkinUseHandle(true, skinDef);
			else
				NewStoreFrame_SkinUseHandle(false, skinDef);
			end

			--刷新UI
			NewStoreFrameSkin_GropItemLayout(g_NewStoreFrame_SkinVar.CurTabIndex);
		end
	end
	
end

-- 通用函数: 使用/ 取消使用皮肤
function NewStoreFrame_SkinUseHandle(bIsUsed, skinDef)
	Log("NewStoreFrame_SkinUseHandle:");
	local skinModel = skinDef.ID;

	if bIsUsed then
		--取消使用
		if AccountManager:useRoleSkinModel(0) then
			if ClientCurGame:isInGame() then
				local model = AccountManager:getRoleModel()
				local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), 0);
				CurMainPlayer:changePlayerModel(index);
				CurMainPlayer:setActorSkin(1, 0, "");
			end

			ShowGameTips(GetS(614), 3);
			--UpdateStoreSkin(false);
		end
	else
		--使用
		local roleModel = AccountManager:getRoleModel();		
		--local model = skinModel * 256 + roleModel;

		if AccountManager:useRoleSkinModel(skinModel) then
			if ClientCurGame:isInGame() then
				local index = CurMainPlayer:composePlayerIndex(roleModel, AccountManager:getAccountData():getGenuisLv(roleModel), skinModel);
				CurMainPlayer:changePlayerModel(index);
				CurMainPlayer:setActorSkin(1, index, "");
			end
		
			ShowGameTips(GetS(615, skinDef.Name), 3);
		else
			ShowGameTips(GetS(3865), 3);
		end
	end

	--重置头像.
	NewStoreFrame_ReSetAllHead();

end

--使用皮肤或角色后, 要重置各个位置的头像
function NewStoreFrame_ReSetAllHead()
	Log("NewStoreFrame_ReSetAllHead:");
	-- var_dump(ns_playercenter);
	-- if ns_playercenter and  ns_playercenter.net_ok and ns_playercenter.server_ret_pool and ns_playercenter.server_ret_pool[GetMyUin()] then
	-- 	Log("1111:");
	-- 	local profile_ = ns_playercenter.server_ret_pool[GetMyUin()];

	-- 	if profile_ then
	-- 		Log("2222:");
	-- 		if  profile_.header and profile_.header.url then
	-- 			--自定义头像
	-- 		else
	-- 			Log("3333:");
	-- 			ns_playercenter.headIndexFile = "ui/roleicons/".. GetHeadIconIndex() ..".png";
	-- 			resetAllHead();
	-- 		end
	-- 	end
	-- end
	local head_path_ = getkv( "head_pic_cache" );
	if  head_path_ and #head_path_>0 and gFunc_isStdioFileExist( head_path_ ) then
		getglobal("MiniLobbyFrameTopRoleInfoHeadIcon"):SetTexture( head_path_ );
	else
		local index = GetHeadIconIndex();
		getglobal("MiniLobbyFrameTopRoleInfoHeadIcon"):SetTexture("ui/roleicons/"..index..".png");
		ns_playercenter.headIndexFile = "ui/roleicons/"..index..".png"  --记录头像文件
	end
end

--购买皮肤
function NewStoreFrameSkinListItemTemplateBuyBtn_OnClick()
	Log("NewStoreFrameSkinListItemTemplateBuyBtn_OnClick:");

	local item = this:GetParentFrame();
	NewStoreFrameSkinListItemTemplate_OnClick_Handle(item);

	--打开皮肤详情页
	--ShowNewSkinInfo();
	--直接购买永久
	NewSkinInfoSkinBuyBtn_OnClick(3);
end

----皮肤详情页------------------------------------------------------------------------------------------------
--打开详情页: 外部接口.
function ShowNewSkinInfo(skinId)
	if skinId then 
		local skinIndex = GetSkinIndexSkinID(skinId);
		CurSelectStoreSkinIndex = skinIndex and skinIndex or CurSelectStoreSkinIndex;
	end
	Log("ShowNewSkinInfo:");

	UpdateNewSkinInfo();
	getglobal("NewSkinInfo"):Show();
end

--刷新皮肤详情页
function UpdateNewSkinInfo()
	Log("UpdateNewSkinInfo:");

	--1. 迷你币,迷你豆
	getglobal("NewSkinInfoMyMiniBeanFont"):SetText(AccountManager:getAccountData():getMiniBean());
	getglobal("NewSkinInfoMyMiniCoinFont"):SetText(AccountManager:getAccountData():getMiniCoin());

	--2. 信息
	local skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);
	if skinDef.ID == 30 then --柳仙儿
		getglobal("NewSkinInfoBkg"):SetTexture("ui/mobile/texture/bigtex_comm/dtxx_beijingtu01.png");
		getglobal("NewSkinInfoRoleView"):setBackground("ui/models/selrole4.omod");
	else
		getglobal("NewSkinInfoBkg"):SetTexture("ui/mobile/texture/bigtex_comm/dtxx_beijingtu.png");
		getglobal("NewSkinInfoRoleView"):setBackground("");
	end


	local selectedModel = skinDef.ID;
	local skinTime = AccountManager:getAccountData():getSkinTime(selectedModel);

	local skinUIName = "NewSkinInfoSkin";
	local name = getglobal(skinUIName .. "Name");
	local desc = getglobal(skinUIName .. "Desc");
	local time = getglobal(skinUIName .. "Time");

	name:SetText(skinDef.Name);
	Log("Skin_desc = " .. skinDef.Desc);
	desc:SetText(skinDef.Desc, 143, 90, 54);

	--2. 模型
	local player = UIActorBodyManager:getSkinBody(selectedModel, false);
	local StoreFrameRoleView = getglobal("NewSkinInfoRoleView")
	if player then
		--PlayAnimTime = 10;
		player:attachUIModelView(StoreFrameRoleView, 0, false);
		player:stopAnim(0);
		StoreFrameRoleView:playActorAnim(100108, 0);
		
		ClientMgr:playStoreSound2D("sounds/skin/"..skinDef.Sound..".ogg");
		StoreFrameRoleView:playEffect(1038, 0);
		if skinDef.ShowTimeEffect ~= nil then
			StoreFrameRoleView:playEffect(skinDef.ShowTimeEffect, 0);
		end

		player:setScale(1.2);
	else
		--StoreFrameRoleView:playActorAnim(100100, 0);
	end

	--3. 使用按钮
	local useBtn = getglobal(skinUIName .. "UseBtn");
	local useBtnName = getglobal(skinUIName .. "UseBtnName");
	local normal = getglobal(skinUIName .. "UseBtnNormal");
	local push = getglobal(skinUIName .. "UseBtnPushedBG");

	if skinTime == 0 then
		--未拥有: "购买"
		useBtn:Hide();
		time:Hide();
	else
		--已拥有
		useBtn:Show();
		local skinModel = AccountManager:getRoleSkinModel();

		if skinModel == selectedModel then
			--正在使用的皮肤. "取消"
			useBtnName:SetText(GetS(3018));
			normal:SetTexUV("dljm_btn01");
			push:SetTexUV("dljm_btn01");
		else
			--"使用"
			useBtnName:SetText(GetS(186));
			normal:SetTexUV("dtxx_button_xiazai");
			push:SetTexUV("dtxx_button_xiazai");
		end
	end

	--3. 使用时间
	NewSkinInfo_UpdateUseTime(skinDef);

	--3. 购买按钮
	NewSkinInfo_BuyBtnState(1, skinDef);
	NewSkinInfo_BuyBtnState(2, skinDef);
	NewSkinInfo_BuyBtnState(3, skinDef);

	--4. 特性描述:
	NewSkinInfo_UpdateDetailTips(skinDef);
end

--更新剩余使用时间: 参考: StoreFrameSkin_OnUpdate();
function NewSkinInfo_UpdateUseTime(skinDef)
	Log("NewSkinInfo_UpdateUseTime:")
	if skinDef ~= nil then
		--更新皮肤剩余时间
		local timeFont = getglobal("NewSkinInfoSkinTime");
		local skinModel = skinDef.ID;
		local time = AccountManager:getAccountData():getSkinTime(skinModel);
		local text = "";

		if time > 0 then
			--有限的使用时间
			time = time - AccountManager:getSvrTime();

			Log("time = " .. time);

			if time > 0 then
				local day = math.floor(time/86400);
				local remain = time - day*86400;
				local hour = math.floor(remain/3600);
				remain = remain - hour*3600; 
				local minute = math.floor(remain/60);
				text  = "("..GetS(3179)..":"..day..GetS(3118)..hour..GetS(4088)..minute..GetS(4975)..")";
			else
				text  = "";
			end			
		elseif time == 0 then
			--未购买
			text  = "";
		else
			--永久
			Log("Forver !!! time = " .. time);
			text  = "("..GetS(611)..")";
		end

		timeFont:Show();
		timeFont:SetText(text);

		local name = getglobal("NewSkinInfoSkinName");
		local scale = UIFrameMgr:GetScreenScaleY();
		local offsetX = name:GetTextExtentWidth(skinDef.Name)/scale + 3;
		Log("scale = " .. scale .. ", offsetX = " .. offsetX);
		timeFont:SetPoint("left", name:GetName(), "left", offsetX, 0);

		--更新皮肤限购时间
		local limitDesc = getglobal("NewSkinInfoSkinLimitDesc");
		local limitBkg2 = getglobal("NewSkinInfoSkinLimitBkg2");
		local limitBkg1 = getglobal("NewSkinInfoSkinLimitBkg1");
		local limitIcon = getglobal("NewSkinInfoSkinLimitIcon");

		if skinDef.LimitBeginTime > 0 then
			Log("beginTime = " .. skinDef.LimitBeginTime .. ", endTime = " .. skinDef.LimitEndTime);
			local curTime = os.time();

			if curTime > skinDef.LimitEndTime then
				--限时购买: 已结束
				Log("Over !!!");
				limitDesc:SetText(GetS(3157), 0, 255, 0);
			elseif curTime < skinDef.LimitBeginTime then
				--限购: 尚未开始
				Log("Not Start !!!");
				limitDesc:SetText(GetS(3441), 0, 255, 0);
				limitBkg2:SetSize(0,19);
			else
				--可以购买
				Log("Can Buy !!!");
				local limitTime = skinDef.LimitEndTime - curTime;
				local day = math.floor(limitTime/86400);
				local ratio = (skinDef.LimitEndTime-curTime)/(skinDef.LimitEndTime-skinDef.LimitBeginTime);
				if ratio > 1 then ratio = 1 end
				
				limitBkg2:SetSize(246*ratio,19);
				text  = GetS(612, day);
				limitDesc:SetText(text, 255, 255, 255);
			end

			limitBkg1:Show();
			limitBkg2:Show();
			limitDesc:Show();
			limitIcon:Show();
		else
			limitBkg1:Hide();
			limitBkg2:Hide();
			limitDesc:Hide();
			limitIcon:Hide();
			limitDesc:Clear();
			limitDesc:clearHistory();
		end
	end
end

--购买按钮状态: 参考: SetSkinCost();
function NewSkinInfo_BuyBtnState(dayType, skinDef)
	local days = skinDef.UseDays[dayType - 1];
	local costType = skinDef.MoneyType[dayType - 1];
	local costId = skinDef.ItemID[dayType - 1];
	local cost = skinDef.Price[dayType - 1];
	local btnUI = "NewSkinInfoSkinBuyDay" .. dayType .."Btn";
	local nameFont = getglobal(btnUI .. "Name");
	local icon = getglobal(btnUI .. "Icon");
	local costRich = getglobal(btnUI .. "Cost");
	local dayBtn = getglobal(btnUI);
	local dayBtnNomal = getglobal(btnUI .. "Normal");

	if dayType == 3 then
		if (skinDef.ID == 1 and skinDef.Tag == 2) then
			getglobal(btnUI .. "Original"):Show();
			getglobal(btnUI .. "DelLine"):Show();
			getglobal(btnUI .. "Discount"):Show();
			getglobal(btnUI .. "Discount"):SetText(GetS(3523, "5"));	--折扣: 5折

			--原价
			local originalCost = math.ceil( cost/0.5 );

			if skinDef.ID == 10 then
				originalCost = math.ceil( cost/0.8 );
				getglobal(btnUI .. "Discount"):SetText(GetS(3523, "8"));
			end

			getglobal(btnUI .. "Original"):SetText(GetS(3524)..originalCost)
		else
			getglobal(btnUI .. "Original"):Hide();
			getglobal(btnUI .. "DelLine"):Hide();
			getglobal(btnUI .. "Discount"):Hide();
		end
	end

	--购买类型, 是永久还是有限期的
	if icon ~= nil then
		if costType == 1 or costType == 3 or costType == 5 then	--道具，可用迷你币替换、只道具、道具，可用迷你豆替换
			SetItemIcon(icon, costId);
			local hasNum = 	AccountManager:getAccountData():getAccountItemNum(costId);
			cost = hasNum.."/"..cost;
		elseif costType == 2 then		--只迷你币
			icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			icon:SetTexUV("jyzw_icon_minibi");			
		elseif costType == 4 then 	--只迷你豆
			icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			icon:SetTexUV("jyzw_icon_minidou");							
		end

		costRich:SetText(cost, 255, 255, 255);	

		local name = "";

		if days < 0 then
			--购买永久
			name = GetS(3117);
		else
			--购买有限天数, 例如7天
			name = GetS(3598, days);
		end

		nameFont:SetText(name);	
	end

	if days == 0 then
		dayBtn:Hide();
	else
		dayBtn:Show();
	end

	if skinDef.LimitEndTime > 0 and (os.time() > skinDef.LimitEndTime or os.time() < skinDef.LimitBeginTime) then
		--超出购买日期了, 不能购买
		dayBtn:Disable();
		dayBtnNomal:SetGray(true);
	else
		local selectedModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
		local skinTime = AccountManager:getAccountData():getSkinTime(selectedModel);

		if skinTime >= 0 then
			dayBtn:Enable();
			dayBtnNomal:SetGray(false);
		else
			--已购买永久
			dayBtn:Disable();
			dayBtnNomal:SetGray(true);
		end
	end	
end

--皮肤特性说明: 参考: UpdateSkinDetailTips()
function NewSkinInfo_UpdateDetailTips(skinDef)
	Log("NewSkinInfo_UpdateDetailTips:");

	local openTipsUI = "NewSkinInfoSkinOpenTips";
	local openTipsUIObj = getglobal(openTipsUI);
	local effectNum = 0;

	local topOffset = 35;
	local offsetH = 5;
	local height = 30;
	local y = topOffset;

	for i=1, 5 do
		local tipUI = openTipsUI .. i;
		if not HasUIFrame(tipUI) then
			break;
		end

		local tipObj = getglobal(tipUI);

		tipObj:SetPoint("topleft", openTipsUI, "topleft", 0, y);
		y = y + offsetH + height;

		local icon = getglobal(tipUI .. "Icon");
		local desc = getglobal(tipUI .. "Desc");
		local iconName, effectDesc = GetEffectInfo2SkinDef(skinDef, i);

		if iconName ~= nil and iconName ~= "" then
			effectNum = effectNum + 1;

			tipObj:Show();
			icon:SetTexture("ui/skineffecticons/"..iconName..".png");
			desc:SetText(effectDesc);
		else
			tipObj:Hide();
		end
	end
end

--购买皮肤: 参考: StoreFrameSkinBuyDay1Btn_OnClick()
function NewSkinInfoSkinBuyBtn_OnClick(id)
	Log("NewSkinInfoSkinBuyBtn_OnClick: id = " .. id);

	local skinModel = t_CanShowSkinDef[CurSelectStoreSkinIndex].ID;
	local skinTime = AccountManager:getAccountData():getSkinTime(skinModel);
	if skinTime < 0 then
		--已永久获得
		ShowGameTips(GetS(3119), 3);
		return;
	end

	BuySkin(id -1);
end

function NewSkinInfoBackBtn_OnClick()
	this:GetParentFrame():Hide();
end

function NewSkinInfo_OnLoad()
	Log("NewSkinInfo_OnLoad");

	local StoreFrameRoleView = getglobal("NewSkinInfoRoleView")
	StoreFrameRoleView:setCameraWidthFov(30);
	StoreFrameRoleView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	StoreFrameRoleView:setActorPosition(0, 0, -320);

	this:RegisterEvent("GIE_MINICOIN_CHANGE");
	this:RegisterEvent("GIE_PAY_RESULT");
	this:RegisterEvent("GIE_MINIBEAN_CHANGE");
	--CurrRewardID = -1;
	this:setUpdateTime(0.05);
end

function NewSkinInfo_OnUpdate()	
	--时间:
	local skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);
	local selectedModel = skinDef.ID;
	local skinTime = AccountManager:getAccountData():getSkinTime(selectedModel);

	local skinUIName = "NewSkinInfoSkin";
	local name = getglobal(skinUIName .. "Name");
	local desc = getglobal(skinUIName .. "Desc");
end

function NewSkinInfo_OnEvent()
	Log("NewSkinInfo_OnEvent");
	
	if arg1 == "GIE_MINICOIN_CHANGE" then
		NewUpdateMiniBeanOrCoin("NewSkinInfoMyMiniCoin");
	elseif arg1 == "GIE_MINIBEAN_CHANGE" then
		NewUpdateMiniBeanOrCoin("NewSkinInfoMyMiniBean");
	elseif arg1 == "GIE_PAY_RESULT" then
		local MessageBoxFrame = getglobal("MessageBoxFrame");
		WaitShowPayMessageBox = 0;
		if MessageBoxFrame:IsShown() and (MessageBoxFrame:GetClientString()=="充值客户端收不到回调" or MessageBoxFrame:GetClientString()=="应用宝支付收不到回调") then
			MessageBoxFrame:Hide();
		end

		local ge = GameEventQue:getCurEvent();
		local result = ge.body.paydata.result;

		payProductId = ge.body.paydata.productId;
		payTradeId = ge.body.paydata.tradeId;
		if result == 0 or result == 2 then
			payMiniCoinNum = 0;
			payProductId = "0";
			payTradeId = "0";
			curPayMode = 0;
			if result == 2 then
				ShowGameTips(GetS(727), 3);
			end
			AccountManager:getAccountData():notifyServerClearCharge();
		elseif result == 1 then
			local apiId = ClientMgr:getApiId();
			if payMiniCoinNum > 0 or IsIosPlatform() then  --apiId 45: 苹果充值可能在游戏刚启动时调用这里，此时payMiniCoinNum未初始化，应忽略payMiniCoinNum的值
				NotifyServerCharge();
			end
		end
	end
end

function NewSkinInfo_OnShow()
	Log("NewSkinInfo_OnShow");
	
end

function NewSkinInfo_OnHide()
	Log("NewSkinInfo_OnHide");
	
	--取消模型绑定
	local skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);

	if skinDef then
		local selectedModel = skinDef.ID;

		--2. 模型
		local player = UIActorBodyManager:getSkinBody(selectedModel, false);
		local StoreFrameRoleView = getglobal("NewSkinInfoRoleView")
		player:detachUIModelView(StoreFrameRoleView);

		--3. 刷新UI
		NewStoreFrameSkin_GropItemLayout(g_NewStoreFrame_SkinVar.CurTabIndex);

	end
end

--详情页, 使用按钮
function NewSkinInfoSkinUseBtn_OnClick()
	Log("NewSkinInfoSkinUseBtn_OnClick:");

	local skinDef = GetCanShowSkinDef(CurSelectStoreSkinIndex);
	local useNameObj = getglobal(this:GetName() .. "Name");

	if skinDef then
		Log("OK !!!");
		if string.find(useNameObj:GetText(), GetS(3018)) then
			--取消使用
			NewStoreFrame_SkinUseHandle(true, skinDef);
		else
			--使用
			NewStoreFrame_SkinUseHandle(false, skinDef);
		end

		--刷新皮肤详情页
		UpdateNewSkinInfo();
	end
end

--迷你币
function NewSkinInfoMyMiniCoin_OnClick()
	Log("NewSkinInfoMyMiniCoin_OnClick:");

	getglobal("NewSkinInfo"):Hide();
	NewStoreFrameTopMyMiniCoin_OnClick();
end

function NewSkinInfoRotateView_OnMouseDown()
	InitModelViewAngle = getglobal("NewSkinInfoRoleView"):getRotateAngle();
end

function NewSkinInfoRotateView_OnMouseMove()
	local posX = getglobal("NewSkinInfoRoleView"):getActorPosX();
	local posY = getglobal("NewSkinInfoRoleView"):getActorPosY();

	if arg1 > posX-170 and arg1 < posX+170 and arg2 > posY-410 and arg2 < posY+30 then
		local angle = (arg1 - arg3)*1;

		if angle > 360 then
			angle = angle - 360;
		end
		if angle < -360 then
			angle = angle + 360;
		end

		angle = angle + InitModelViewAngle;	
		getglobal("NewSkinInfoRoleView"):setRotateAngle(angle);
	end
end

--------------------------------------------------Avatar---------------------------------------------
g_AvatarPartInfo_Table = {
	Official = {
		AuthorUin = 1000,
		FilePath = "data/http/productions/",
		PartNum = 0,
		IsAllNewest = false,
		--all part default info
		DefaultInfo = {},
		--part server info and buy
		ServerInfo = {
			{PartId = 1, Format = ".omod", IsEnd = false, InfoList = {},},	--头
			{PartId = 2, Format = ".png_", IsEnd = false, InfoList = {},},	--表情
			{PartId = 3, Format = ".omod", IsEnd = false, InfoList = {},},	--面饰
			{PartId = 4, Format = ".omod", IsEnd = false, InfoList = {},},	--上衣
			{PartId = 5, Format = ".omod", IsEnd = false, InfoList = {},},	--手套
			{PartId = 6, Format = ".omod", IsEnd = false, InfoList = {},},	--裤子
			{PartId = 7, Format = ".omod", IsEnd = false, InfoList = {},},	--鞋子
			{PartId = 8, Format = ".omod", IsEnd = false, InfoList = {},},	--背饰
			{PartId = 9, Format = ".ent", IsEnd = false, InfoList = {},},	--脚印
		},
	}
}

m_AvatarPartUITable = {
	UpTypeID = 1,	--对应GropTabel中ID
	PageSize = 9,	--每页大小
	LoadPageNum = 3,	--加载页数

	GropTable = {
		{
			ID = 1,
			GropName = "综合",
			PartID = 0,
			TagGrop = {
				{
					TagID = 1,
					TagGropName = 9003,
					TagGropUIName = "NewStoreFrameSkinPage3PartModelGrop1",
					AtShowPageIndex = 1,	--当前显示页面索引
					IsReset = true,
					PartUIList = {},
				}
			}
		},
		{
			ID = 2,
			GropName = "头饰",
			PartID = 1,
			TagGrop = {
				{
					TagID = 1,
					TagGropName = 9003,
					TagGropUIName = "NewStoreFrameSkinPage3PartModelGrop1",
					AtShowPageIndex = 1,
					IsReset = true,
					PartUIList = {},
				}
			}
		},
		{
			ID = 3,
			GropName = "表情",
			PartID = 2,
			TagGrop = {
				{
					TagID = 1,
					TagGropName = 9003,
					TagGropUIName = "NewStoreFrameSkinPage3PartModelGrop1",
					AtShowPageIndex = 1,
					IsReset = true,
					PartUIList = {},
				}
			}
		},
		{
			ID = 4,
			GropName = "面饰",
			PartID = 3,
			TagGrop = {
				{
					TagID = 1,
					TagGropName = 9003,
					TagGropUIName = "NewStoreFrameSkinPage3PartModelGrop1",
					AtShowPageIndex = 1,
					IsReset = true,
					PartUIList = {},
				}
			}
		},
		{
			ID = 5,
			GropName = "上衣",
			PartID = 4,
			TagGrop = {
				{
					TagID = 1,
					TagGropName = 9003,
					TagGropUIName = "NewStoreFrameSkinPage3PartModelGrop1",
					AtShowPageIndex = 1,
					IsReset = true,
					PartUIList = {},
				}
			}
		},
		{
			ID = 6,
			GropName = "手套",
			PartID = 5,
			TagGrop = {
				{
					TagID = 1,
					TagGropName = 9003,
					TagGropUIName = "NewStoreFrameSkinPage3PartModelGrop1",
					AtShowPageIndex = 1,
					IsReset = true,
					PartUIList = {},
				}
			}
		},
		{
			ID = 7,
			GropName = "裤子",
			PartID = 6,
			TagGrop = {
				{
					TagID = 1,
					TagGropName = 9003,
					TagGropUIName = "NewStoreFrameSkinPage3PartModelGrop1",
					AtShowPageIndex = 1,
					IsReset = true,
					PartUIList = {},
				}
			}
		},
		{
			ID = 8,
			GropName = "鞋子",
			PartID = 7,
			TagGrop = {
				{
					TagID = 1,
					TagGropName = 9003,
					TagGropUIName = "NewStoreFrameSkinPage3PartModelGrop1",
					AtShowPageIndex = 1,
					IsReset = true,
					PartUIList = {},
				}
			}
		},
		{
			ID = 9,
			GropName = "背饰",
			PartID = 8,
			TagGrop = {
				{
					TagID = 1,
					TagGropName = 9003,
					TagGropUIName = "NewStoreFrameSkinPage3PartModelGrop1",
					AtShowPageIndex = 1,
					IsReset = true,
					PartUIList = {},
				}
			}
		},
		{
			ID = 10,
			GropName = "脚印",
			PartID = 9,
			TagGrop = {
				{
					TagID = 1,
					TagGropName = 9003,
					TagGropUIName = "NewStoreFrameSkinPage3PartModelGrop1",
					AtShowPageIndex = 1,
					IsReset = true,
					PartUIList = {},
				}
			}
		},
	},
}

m_PartID = function(self)
	local partID = m_AvatarPartUITable.GropTable[m_AvatarPartUITable.UpTypeID].PartID
	return partID
end

--at==avatar avatar ui界面 类型 id
m_AtUITypeID = function(self, partID)
	if partID and type(partID) == number and partID > 0 and partID < 10 then
		for k, v in pairs(m_AvatarPartUITable.GropTable) do
			if partID == v.PartID then
				return v.ID
			end
		end
	else
		if g_AvatarPartTypeGropVar.ShowView == 1 then
			return g_AvatarPartTypeGropVar.StoreRightBtnIndex
		elseif g_AvatarPartTypeGropVar.ShowView == 2 then
			return g_AvatarPartTypeGropVar.CustomizationRightBtnIndex
		else
			return m_AvatarPartUITable.UpTypeID
		end
	end
end

--[[]]

function AvatarPartIsAllNewest()
	return g_AvatarPartInfo_Table.Official.IsAllNewest;
end

function GetStoreAvatarUiTypeID(partid)
	if partID and type(partID) == number and partID > 0 and partID < 10 then
		for k, v in pairs(m_AvatarPartUITable.GropTable) do
			if partID == v.PartID then
				return v.ID
			end
		end
	end

	return nil
end

deep_copy_table = function(obj)
	if type(obj) == 'table' then
		local temp = {}
		for k, v in pairs(obj) do
			if not v then
				temp[k] = nil
			else
				temp[k] = deep_copy_table(v)
			end
		end
		return temp
	elseif type(obj) == 'string' or type(obj) == 'number' or type(obj) == 'boolean' then
		return obj
	end
end

function ResetAvatarData()
	--刷新avatar 数据
	g_AvatarPartInfo_Table.Official.DefaultInfo = nil
	g_AvatarPartInfo_Table.Official.DefaultInfo = {}
	
	ResetAvatarPartUIData()
	ResetFilterState()
	g_AvatarPartInfo_Table.IsAllNewest = false
	g_ShowAvatarSeat_Table.IsResetLoad = true
	g_NewStoreFrame_SkinVar.IsFirstShow = true

	SeatInfoControl:SetLoading(false);
	SeatInfoControl:SetIsFiresLoad(true);
	
	UpdateAvatarPartDefInfo()
	UpdateAvatarSeatInfo()
end

function ResetAvatarPartUIData()
	m_AvatarPartUITable.UpTypeID = 1
	for i = 1, #m_AvatarPartUITable.GropTable do
		m_AvatarPartUITable.GropTable[i].TagGrop[1].PartUIList = nil
		m_AvatarPartUITable.GropTable[i].TagGrop[1].PartUIList = {}
	end
end

--刷新avatar 部件 默认列表信息
function UpdateAvatarPartDefInfo()
	if AccountManager.avatar_official_skin_cfg_list then
		local list = AccountManager:avatar_official_skin_cfg_list()
		g_AvatarPartInfo_Table.Official.PartNum = #list
		for k, v in pairs(list) do
			if v and v.ModelID and tonumber(v.ModelID) then
				g_AvatarPartInfo_Table.Official.DefaultInfo[tonumber(v.ModelID)] = v
				g_AvatarPartInfo_Table.Official.DefaultInfo[tonumber(v.ModelID)].IsNewest = false
				if tonumber(v.ModelID) > 1 and tonumber(v.ModelID) ~= 5 and tonumber(v.ModelID) ~= 7 then
					g_AvatarPartInfo_Table.Official.ServerInfo[v.Part].InfoList[v.ModelID] = nil
					g_AvatarPartInfo_Table.Official.ServerInfo[v.Part].InfoList[v.ModelID] = {}
					g_AvatarPartInfo_Table.Official.ServerInfo[v.Part].InfoList[v.ModelID]["cfg"] = v
				end
			end
		end
	end
end

function AvatarPartIsCanShow(PartInfo)
	if not PartInfo.ModelID then
		return false
	end

	if PartInfo.ModelID and (tonumber(PartInfo.ModelID) <= 5 or tonumber(PartInfo.ModelID) == 7) then
		return false
	end

	if PartInfo.BeginTime and PartInfo.BeginTime > os.time() then
		return false		
	end

	if PartInfo.BeginTime and PartInfo.EndTime and PartInfo.BeginTime > 1500000000 and PartInfo.EndTime > PartInfo.BeginTime then
		if PartInfo.BeginTime > os.time() or PartInfo.EndTime < os.time() then
			local partIsOwn = PartIsOwn(PartInfo.ModelID);
			if partIsOwn then
				return true;
			end

			return false	
		end	
	end

	return true
end

--批量 更新 avatar 对应部件 all server info
function UpAtPartServerInfo(partId, start, size)
	if VerifyPartID(partId) then
		local startNum = 0
		if start and start > 0 then
			startNum = start
		end

		local aug = 17
		local IsLoop = true
		local endNum = 0

		if g_AvatarPartInfo_Table.Official.ServerInfo[partId].IsEnd then
			return true
		end

		while(IsLoop)
		do
			endNum = startNum + aug
			if (endNum - start) > size then
				endNum = start + size - 1
			end

			local code, list = AccountManager:avatar_skin_cfg_page(partId, startNum, endNum);
			if code == ErrorCode.OK and list and #(list) > 0 then
				local index = 0 ;
				for i = 1, #list do
					if list[i].cfg == nil then
						break;
					else
						g_AvatarPartInfo_Table.Official.ServerInfo[partId].InfoList[list[i].cfg.ModelID] = list[i];
					end
				end

				if #list < (endNum - start) then
					IsLoop = false
					g_AvatarPartInfo_Table.Official.ServerInfo[partId].IsEnd = true
				end

				if (endNum - startNum) >= size then
					IsLoop = false
				else
					startNum = endNum + 1
				end
			else
				IsLoop = false
			end
		end
	end
end

--更新 avatar 对应部件 all ui info
function UpAtPartUIInfo(UITypeId)
	local uiTypeId = UITypeId
	if not uiTypeId or type(uiTypeId) ~= "number" or uiTypeId < 0 or uiTypeId > #m_AvatarPartUITable.GropTable then
		uiTypeId = m_AtUITypeID()
	end

	local partID = m_AvatarPartUITable.GropTable[uiTypeId].PartID;
	if partID == 0 then
		local index = 1;
		for k, v in pairs(g_AvatarPartInfo_Table.Official.DefaultInfo) do
			if AvatarPartIsCanShow(v) then
				m_AvatarPartUITable.GropTable[uiTypeId].TagGrop[1].PartUIList[index] = {}
				m_AvatarPartUITable.GropTable[uiTypeId].TagGrop[1].PartUIList[index]["ModelID"] = v.ModelID
				index = index + 1
			end
		end
	else
		local index = 1;
		for k, v in pairs(g_AvatarPartInfo_Table.Official.ServerInfo[partID].InfoList) do
			if AvatarPartIsCanShow(v.cfg) then
				m_AvatarPartUITable.GropTable[uiTypeId].TagGrop[1].PartUIList[index] = {}
				m_AvatarPartUITable.GropTable[uiTypeId].TagGrop[1].PartUIList[index]["ModelID"] = v.cfg.ModelID
				index = index + 1
			end
		end
	end

	m_AvatarPartUITable.GropTable[uiTypeId].TagGrop[1].IsReset = false
end

--获取单个avatar部件 默认 信息
function GetAvatarDefOnlyPartInfo(modelID)
	local modelInfo = nil
	if modelID and type(modelID) == "number" and modelID > 0 then
		if g_AvatarPartInfo_Table.Official.DefaultInfo[modelID] then
			modelInfo = g_AvatarPartInfo_Table.Official.DefaultInfo[modelID]
			if modelInfo then
				return deep_copy_table(modelInfo)	
			end
		end
	end
	return nil
end

--获取avatar 默认列表信息 复制
function GetAvatarDefPartInfoCopy()
	return deep_copy_table(g_AvatarPartInfo_Table.Official.DefaultInfo)
end

--通过modelid 获取指定部件的partId
function GetAvatarPartID(modelID)
	local partID = nil
	if modelID and type(modelID) == "number" and modelID > 1 then
		if g_AvatarPartInfo_Table.Official.DefaultInfo[modelID] and g_AvatarPartInfo_Table.Official.DefaultInfo[modelID].Part then
			partID = g_AvatarPartInfo_Table.Official.DefaultInfo[modelID].Part 
		end
	end
	return partID
end

--获取指定avatar server信息
function GetServerAvatarPartInfo(partID, modelID)
	if not partID or type(partID) ~= "number" or partID <= 0 or partID > 9 then
		return nil
	end

	if not modelID or type(modelID) ~= "number" or modelID <= 0 or modelID == 7 then
		return nil
	end

	if modelID > 5 and not g_AvatarPartInfo_Table.Official.DefaultInfo[modelID].IsNewest then
		UpdatePartServerInfo(modelID)
	end

	local partInfo = g_AvatarPartInfo_Table.Official.ServerInfo[partID].InfoList[modelID]
	if partInfo and partInfo.cfg and partInfo.cfg.ModelID == modelID then
		return deep_copy_table(partInfo)
	else
		return nil
	end
end

--获取指定avatar 部件信息
function GetAvatarPartInfo(partID, modelID)
	if not partID or type(partID) ~= "number" or partID <= 0 or partID > 10 then
		return nil
	end

	if not modelID or type(modelID) ~= "number" or modelID <= 0 or modelID == 7 then
		return nil
	end

	local partInfo = g_AvatarPartInfo_Table.Official.ServerInfo[partID].InfoList[modelID]
	if partInfo and partInfo.cfg and partInfo.cfg.ModelID == modelID then
		return deep_copy_table(partInfo)
	else
		return nil
	end
end

--[[
更新部件购买信息skin modelID支持list
modelID == "all" 更新全部的 慎用
]]---
function UpdatePartServerInfo(modelID)
	print("UpdatePartServerInfo1", modelID)
	if modelID and type(modelID) == "number" and modelID > 0 then
		local partID = GetAvatarPartID(modelID)
		local partInfo = g_AvatarPartInfo_Table.Official.ServerInfo[partID].InfoList[modelID]
		if partInfo and partInfo.skin and partInfo.skin.ExpireTime then
			return
		end

		local partCfg = partInfo.cfg
		if partCfg then
			local tempInfo = {}
			table.insert(tempInfo, partCfg)
			local code, skin = AccountManager:avatar_skin_info_list(tempInfo)
			print("UpdatePartServerInfo2", modelID, code, skin);
			if code == 0 then
				g_AvatarPartInfo_Table.Official.DefaultInfo[modelID].IsNewest = true
				if skin then
					g_AvatarPartInfo_Table.Official.ServerInfo[partID].InfoList[modelID]["skin"] = skin[1]
				end
			end
		end
	elseif modelID and type(modelID) == "table" and #modelID > 0 then
		local partCfgTab = {}
		for k, v in pairs(modelID) do
			if v > 5 and v ~= 7 and g_AvatarPartInfo_Table.Official.DefaultInfo[v] then
				table.insert(partCfgTab, g_AvatarPartInfo_Table.Official.DefaultInfo[v])
			end
		end

		if partCfgTab and #partCfgTab > 0 then
			local code, skinTab = AccountManager:avatar_skin_info_list(partCfgTab)
			print("UpdatePartServerInfo3", partCfgTab, code, skinTab);
			if code == 0 then
				for k, v in pairs(skinTab)do
                    g_AvatarPartInfo_Table.Official.ServerInfo[v.Part].InfoList[v.ModelID]["skin"] = v
				end

				for k, v in pairs(partCfgTab) do
					g_AvatarPartInfo_Table.Official.DefaultInfo[v.ModelID].IsNewest = true
				end
			end
		end
	elseif modelID and modelID == "all" then
		if g_AvatarPartInfo_Table.IsAllNewest then
			return
		end

		local partCfgTab = {}
		for k, v in pairs(g_AvatarPartInfo_Table.Official.DefaultInfo) do
			if v.ModelID > 5 and v.ModelID ~= 7 and not g_AvatarPartInfo_Table.Official.DefaultInfo[v.ModelID].IsNewest then
				table.insert(partCfgTab, v)
			end
		end

		local code, skinTab = AccountManager:avatar_skin_info_list(partCfgTab)
		if code == 0 then
			for k, v in pairs(skinTab) do
                g_AvatarPartInfo_Table.Official.ServerInfo[v.Part].InfoList[v.ModelID]["skin"] = v
            end

        	for k, v in pairs(partCfgTab) do
				g_AvatarPartInfo_Table.Official.DefaultInfo[v.ModelID].IsNewest = true
			end
			g_AvatarPartInfo_Table.IsAllNewest = true
		end
	end
end

--获取指定avatar  UIID
function GetAvatarPartUIID(partID, modelID, uiTypeID)
	if not partID or partID <= 0 or partID > 10 then
		return nil
	end

	if not modelID or modelID <= 5 or modelID == 7 then
		return nil
	end

	local typeID = nil
	if not uiTypeID or not type(uiTypeID) == "number" or uiTypeID < 0 or uiTypeID > #m_AvatarPartUITable.GropTable then
		typeID = m_AtUITypeID()
	else
		typeID = uiTypeID
	end

	local UIID = nil;
	local partInfoList = m_AvatarPartUITable.GropTable[typeID].TagGrop[1].PartUIList
	for i = 1, #partInfoList do
		if partInfoList[i].ModelID == modelID then
			UIID = partInfoList[i].UIID
		end
	end

	return UIID;
end

--通过UIID获取指定 modelID
function UIIDGetAvatarPartModelID(UIID, uiTypeID)
	if not UIID or UIID < 0 or UIID > 27 then
		return nil;
	end

	local typeID = nil
	if not uiTypeID or not type(uiTypeID) == "number" or uiTypeID < 0 or uiTypeID > #m_AvatarPartUITable.GropTable then
		typeID = m_AvatarPartUITable.UpTypeID
	else
		typeID = uiTypeID
	end
	
	local modelID = nil
	local partUIList = m_AvatarPartUITable.GropTable[typeID].TagGrop[1].PartUIList
	for k, v in pairs(partUIList) do
		if v.UIID == UIID then
			modelID = v.ModelID
		end
	end
	
	return modelID;
end

--获取当前avatar ui展示区 页面索引
function GetAvatarPartUIPageIndex()
	local index = g_AvatarPartTypeGropVar.NowPageIndex
	return index
end

--获取avatar部件 显示list idType--id类型 1.UITypeID,2.PartID
function GetAvatarPartUIList(id, idType)
	local uiTypeId = id;
	if idType and idType == 2 then
		uiTypeId = m_AtUITypeID(id)
	end

	if not uiTypeId or uiTypeId <= 0 or uiTypeId > 10 then
		uiTypeId = m_AvatarPartUITable.UpTypeID
	end

	return m_AvatarPartUITable.GropTable[uiTypeId].TagGrop[1].PartUIList
end

--部件是否已拥有
function PartIsOwn(modelID)
	if modelID and type(modelID) == "number" and modelID > 5 and modelID ~= 7 then
		local partID = GetAvatarPartID(modelID)
		if partID then
			local partInfo = GetServerAvatarPartInfo(partID, modelID)
			if partInfo and partInfo.skin and partInfo.skin.ExpireTime and not PartIsExpire(partInfo.skin.ExpireTime) then
				return true;
			end
		end
	end

	return false
end

--判断部件是否已超时
function PartIsExpire(time)
	local sevTime = AccountManager:getSvrTime()
	if not time then
		return false;
	end

	if time == -1 then
		return false
	end

	if time == 0 then
		return true
	end

	if (time - sevTime) >= 0  then
		return false
	else
		return true
	end
end

avatarSwitch = {
		[0] = function(model)
			end,
		[1] = function(model)
				model:addAvatarPartModel(2, 1);
			end,
		[2] = function(model)
			end,
		[3] = function(model)
			end,
		[4] = function(model)
				model:addAvatarPartModel(3, 4);
			end,
		[5] = function(model)
			end,
		[6] = function(model)
				model:addAvatarPartModel(4, 6);
			end,
		[7] = function(model)
			end,
		[8] = function(model)
			end,
		[9] = function(model)
			end,
		[10] = function(model)
			end,
	};

function VerifyPartID(partID)
	if partID and type(partID) == "number" and partID > 0 and partID <= 9 then
		return true
	end

	return false
end

function VerifyModelID(modelID)
	if modelID and type(modelID) == "number" and modelID > 0 then
		return true
	end

	return false
end

--设置需要清空 部件 部分部件会占用多个位置
--id 0，临时坑位   > 0，定制坑位id
function SetShieldPart(id, partID, modelID)
	if not VerifyPartID(partID) or not VerifyModelID(modelID) or modelID <= 5 then
		return nil
	end

	local partInfo = GetServerAvatarPartInfo(partID, modelID)
	if not partInfo then
		return;
	end

	if id == 0 then
		local tempPartID = t_AvatarStoreTempSeta.partList[partID].partID;
		local tempModelID = t_AvatarStoreTempSeta.partList[partID].modelID;

		if not tempPartID or not tempModelID then
			t_AvatarStoreTempSeta.partList[partID].partID = 0;
			t_AvatarStoreTempSeta.partList[partID].modelID = 0;
		end

		local avatarModel = UIActorBodyManager:getAvatarBody(100, false);
		--取消
		if tempModelID == modelID then
			if partID == 2 then
				avatarModel:exchangePartFace(modelID, partID, false);
			elseif partID == 9 then
				local modelView = getglobal("NewStoreFrameSkinPage3ModelViewRole");
				avatarModel:playEffectParticle(modelView, modelID, false);
			else
				avatarModel:hideAvatarPartModel(partID);
			end
			
			if partInfo.cfg.ShieldID and #partInfo.cfg.ShieldID > 0 then
				local shieldID = loadstring("return " .. partInfo.cfg.ShieldID)();
				for j = 1, #shieldID do
					if shieldID[j] and type(shieldID[j]) == "number" and shieldID[j] > 0 and shieldID[j] <= 10 then
						avatarSwitch[shieldID[j]](avatarModel);
						t_AvatarStoreTempSeta.partList[shieldID[j]].partID = 0;
						t_AvatarStoreTempSeta.partList[shieldID[j]].modelID = 0;	
					end
				end
			end

			avatarSwitch[partID](avatarModel);
			t_AvatarStoreTempSeta.partList[partID].partID = 0;
			t_AvatarStoreTempSeta.partList[partID].modelID = 0;	

			UpdateSingleAvatarPartState(tempModelID)
			return;
		end

		--如果之前的装备也包含需要屏蔽的内容 全部清空
		if tempPartID > 0 then
			if tempPartID == 2 then
				avatarModel:exchangePartFace(tempModelID, tempPartID, true);
			else
				avatarModel:hideAvatarPartModel(tempPartID);
			end	
			avatarSwitch[tempPartID](avatarModel);

			t_AvatarStoreTempSeta.partList[tempPartID].partID = 0;
			t_AvatarStoreTempSeta.partList[tempPartID].modelID = 0;	

			local oldPartInfo = GetServerAvatarPartInfo(tempPartID, tempModelID)		
			
			if oldPartInfo and oldPartInfo.cfg.ShieldID and #oldPartInfo.cfg.ShieldID > 0 then
				local shieldID = loadstring("return " .. oldPartInfo.cfg.ShieldID)();
				for j = 1, #shieldID do
					if shieldID[j] and type(shieldID[j]) == "number" and shieldID[j] > 0 and shieldID[j] <= 10 then
						avatarSwitch[shieldID[j]](avatarModel);
						t_AvatarStoreTempSeta.partList[shieldID[j]].partID = 0;
						t_AvatarStoreTempSeta.partList[shieldID[j]].modelID = 0;	
					end
				end
			end
		end

		--清空替换装扮需要屏蔽的部件
		if partInfo.cfg.ShieldID and #partInfo.cfg.ShieldID > 0 then
			local shieldID = loadstring("return " .. partInfo.cfg.ShieldID)();
			for i = 1, #shieldID do
				if shieldID[i] and type(shieldID[i]) == "number" and shieldID[i] > 0 and shieldID[i] <= 10 then
					if shieldID[i] == 2 then
						avatarModel:exchangePartFace(partInfo.cfg.ModelID, shieldID[i], true);
					else
						avatarModel:hideAvatarPartModel(shieldID[i]);
					end	
					t_AvatarStoreTempSeta.partList[shieldID[i]].partID = partID;
					t_AvatarStoreTempSeta.partList[shieldID[i]].modelID = modelID;
					avatarSwitch[shieldID[i]](avatarModel);
					
					UpdateSingleAvatarPartState(modelID)
				end
			end
		end

		t_AvatarStoreTempSeta.partList[partID].partID = partID;
		t_AvatarStoreTempSeta.partList[partID].modelID = modelID;
		if partID == 2 then
			avatarModel:exchangePartFace(modelID, partID, true);
		elseif partID == 9 then
			local modelView = getglobal("NewStoreFrameSkinPage3ModelViewRole");
			avatarModel:playEffectParticle(modelView, modelID, true);
		else
			avatarModel:addAvatarPartModel(modelID, partID);
			--getglobal("NewStoreFrameSkinPage3ModelViewRole"):playEffect(1038, 0);
		end

		UpdateSingleAvatarPartState(tempModelID)
		UpdateSingleAvatarPartState(modelID)
	elseif id > 0 and id <= 20 then 
		local tempPartID = 0;
		local tempModelID = 0;
		local avatarSkin = CustomizationSeatInfo;
		
		if avatarSkin and avatarSkin.skin and avatarSkin.skin[partID] then
			tempPartID = avatarSkin.skin[partID].cfg.Part;
			tempModelID = avatarSkin.skin[partID].cfg.ModelID;
		end

		local avatarModel = UIActorBodyManager:getAvatarBody(98, false);
		--取消
		if tempModelID == modelID then
			if tempPartID == 2 then
				avatarModel:exchangePartFace(modelID, partID, false);
			elseif partID == 9 then
				local modelView = getglobal("AvatarCustomizationFrameModelViewRoleView");
				avatarModel:playEffectParticle(modelView, modelID, false);
			else
				avatarModel:hideAvatarPartModel(partID);
			end
			avatarSwitch[partID](avatarModel);
			if partID == 1 then
				avatarSkin.skin[partID] = GetServerAvatarPartInfo(1, 2);
			elseif partID == 4 then
				avatarSkin.skin[partID] = GetServerAvatarPartInfo(4, 3);
			elseif partID == 6 then
				avatarSkin.skin[partID] = GetServerAvatarPartInfo(6, 4);
			else
				avatarSkin.skin[partID] = nil;
			end
			return;
		end

		for k, v in pairs(avatarSkin.skin) do
			if v.cfg and v.cfg.ShieldID and #v.cfg.ShieldID > 0 then
				local shieldID = loadstring("return " .. v.cfg.ShieldID)();
				for i = 1, #shieldID do
					if shieldID[i] and type(shieldID[i]) == "number" and shieldID[i] > 0 and shieldID[i] <= 10 and shieldID[i] == partID then
						if tempPartID == 2 then
							avatarModel:exchangePartFace(v.cfg.ModelID, v.cfg.Part, true);
						else
							avatarModel:hideAvatarPartModel(v.cfg.Part);
						end	

						avatarSwitch[v.cfg.Part](avatarModel);
						for j = 1, #shieldID do
							avatarSwitch[shieldID[j]](avatarModel);
						end

						avatarSkin.skin[v.cfg.Part] = nil;
					end
				end
			end
		end

		if partInfo.cfg.ShieldID and #partInfo.cfg.ShieldID > 0 then
			local shieldID = loadstring("return " .. partInfo.cfg.ShieldID)();
			for i = 1, #shieldID do
				if shieldID[i] and type(shieldID[i]) == "number" and shieldID[i] > 0 and shieldID[i] <= 10 then
					if avatarSkin.skin[shieldID[i]] then
						if shieldID[i] == 2 then
							avatarModel:exchangePartFace(partInfo.cfg.ModelID, shieldID[i], true);
						else
							avatarModel:hideAvatarPartModel(shieldID[i]);
						end	
						avatarSwitch[shieldID[i]](avatarModel);
						avatarSkin.skin[shieldID[i]] = nil;
					end
				end
			end
		end

		avatarSkin.skin[partID] = partInfo;

		if partID == 2 then
			avatarModel:exchangePartFace(modelID, partID, true);
		elseif partID == 9 then
			local modelView = getglobal("AvatarCustomizationFrameModelViewRoleView");
			avatarModel:playEffectParticle(modelView, modelID, true);
		else
			avatarModel:addAvatarPartModel(modelID, partID);
		end	
	elseif id >= 1001 and id <= 1005 then 
		local tempPartID = 0;
		local tempModelID = 0;
		local avatarSkin = CustomizationSeatInfo;
		local IsOwnTexture = false;
		local texture = "";
		if avatarSkin and avatarSkin.texture and gFunc_isStdioFileExist(avatarSkin.texture) then
			IsOwnTexture = true;
			texture = avatarSkin.texture;
		end

		if avatarSkin and avatarSkin.skin and avatarSkin.skin[partID] then
			tempPartID = avatarSkin.skin[partID].cfg.Part;
			tempModelID = avatarSkin.skin[partID].cfg.ModelID;
		end

		local avatarModel = UIActorBodyManager:getAvatarBody(99, false);
		--取消
		if tempModelID == modelID then
			if tempPartID == 2 then
				avatarModel:exchangePartFace(modelID, partID, false, texture);
			elseif partID == 9 then
				local modelView = getglobal("AvatarCustomizationFrameModelViewRoleView");
				avatarModel:playEffectParticle(modelView, modelID, false);
			else
				avatarModel:hideAvatarPartModel(partID);
			end

			if not IsOwnTexture then
				avatarSwitch[partID](avatarModel);
				if partID == 1 then
					avatarSkin.skin[partID] = GetServerAvatarPartInfo(1, 2);
				elseif partID == 4 then
					avatarSkin.skin[partID] = GetServerAvatarPartInfo(4, 3);
				elseif partID == 6 then
					avatarSkin.skin[partID] = GetServerAvatarPartInfo(6, 4);
				else
					avatarSkin.skin[partID] = nil;
				end
			else
				avatarSkin.skin[partID] = nil;
			end

			return;
		end

		for k, v in pairs(avatarSkin.skin) do
			if v.cfg and v.cfg.ShieldID and #v.cfg.ShieldID > 0 then
				local shieldID = loadstring("return " .. v.cfg.ShieldID)();
				for i = 1, #shieldID do
					if shieldID[i] and type(shieldID[i]) == "number" and shieldID[i] > 0 and shieldID[i] <= 10 and shieldID[i] == partID then
						if tempPartID == 2 then
							avatarModel:exchangePartFace(v.cfg.ModelID, v.cfg.Part, true, texture);
						else
							avatarModel:hideAvatarPartModel(v.cfg.Part);
						end	

						if not IsOwnTexture then
							avatarSwitch[v.cfg.Part](avatarModel);
							for j = 1, #shieldID do
								avatarSwitch[shieldID[j]](avatarModel);
							end
						end

						avatarSkin.skin[v.cfg.Part] = nil;
					end
				end
			end
		end

		if partInfo.cfg.ShieldID and #partInfo.cfg.ShieldID > 0 then
			local shieldID = loadstring("return " .. partInfo.cfg.ShieldID)();
			for i = 1, #shieldID do
				if shieldID[i] and type(shieldID[i]) == "number" and shieldID[i] > 0 and shieldID[i] <= 10 then
					if partInfo.skin[shieldID[i]] then
						if shieldID[i] == 2 then
							avatarModel:exchangePartFace(partInfo.cfg.ModelID, shieldID[i], true, texture);
						else
							avatarModel:hideAvatarPartModel(shieldID[i]);
						end	

						if not IsOwnTexture then
							avatarSwitch[shieldID[i]](avatarModel);
						end
					end
				end
			end
		end

		avatarSkin.skin[partID] = partInfo;

		if partID == 2 then
			avatarModel:exchangePartFace(modelID, partID, true, texture);
		elseif partID == 9 then
			local modelView = getglobal("AvatarCustomizationFrameModelViewRoleView");
			avatarModel:playEffectParticle(modelView, modelID, true);
		else
			avatarModel:addAvatarPartModel(modelID, partID);
		end	
	end
	return nil;
end

SeatControl = {
	m_SeatList = function(self)
		if AccountManager and AccountManager.avatar_seat_list then
			local code, seatList = AccountManager:avatar_seat_list()
			if code == 0 and seatList and #seatList > 0 then
				local list = {}
				for k, v in pairs(seatList) do
					if v <= 20 then
						table.insert(list, v);
					end
				end

				return list
			else
				return nil
			end
		end
	end
}

local UpdateAvatarSeatInfoSeq = 0
function UpdateAvatarSeatInfo()
    --TODO 
    -- local gid = gen_gid()
    -- UpdateAvatarSeatInfoSeq = gid -- 更新seq

    -- if threadpool:waitting('wait.avatar.seat') then  threadpool:notify('wait.avatar.seat', ErrorCode.OK) end 

    -- threadpool:work(function ()
    --     while gid == UpdateAvatarSeatInfoSeq and 'UI正在打开' do 
    --         -- 刷新一个坑的数据

    --         threadpool:wait(1)
    --     end 
    -- end )

	if SeatInfoControl:GetLoading() then
		return;
	end

	--坑位信息 
	for i = 1, #g_ShowAvatarSeat_Table.seatInfo do
		g_ShowAvatarSeat_Table.seatInfo[i].seatDef = nil;
		g_ShowAvatarSeat_Table.seatInfo[i].seatDef = {};
		g_ShowAvatarSeat_Table.seatInfo[i].uiId = 0;
	end

	g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[1].skinDefList = nil
	g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[1].skinDefList = {}
	g_ShowAvatarSeat_Table.nullSeatID = nil
	g_ShowAvatarSeat_Table.nullSeatID = {}

	g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[3].skinDefList = nil
	g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[3].skinDefList = {}
	SeatInfoControl:InitSeatIDList();
	SeatInfoControl:InitSeatConfig();
	
	local AvatarSeatCon = SeatInfoControl:GetAvatarSeatCon();
	local ARSeatCon = SeatInfoControl:GetARSeatCon();
	local AvatarSeatList = AvatarSeatCon:GetSeatIDList();
	local ARSeatList = ARSeatCon:GetSeatIDList();

	g_ShowAvatarSeat_Table.ownSeatNum = #AvatarSeatList;
	print("UpdateAvatarSeatInfo", AvatarSeatList)
	local numTxtObj = getglobal("NewStoreFrameSkinPage2Grop1NumTxt");
	NewStoreFrame_SeatNumTxtSet(numTxtObj);

	if SeatInfoControl:GetIsFiresLoad() then
		SeatInfoControl:SetLoading(true);	
		--LLDO:空坑位
		local EmptySize = #AvatarSeatList;
		if EmptySize > 0 then
			g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[1].skinDefList[1] = {bIsEmpty = true};
		end

		if ARControl:GetStoreInletBtnShowState() then
			if #ARSeatList > 0 then
				g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[3].skinDefList = {bIsEmpty = true};
			end
		end

		threadpool:work(function()
			-- ShowNoTransparentLoadLoop();
			-- pcall(function()
				SeatInfoControl:InitSeatDef(UpdateSeatUI);
			-- end)
			-- HideNoTransparentLoadLoop();
		end)

		SeatInfoControl:SetIsFiresLoad(false);
		return;
	else
		g_ShowAvatarSeat_Table.ownSeatNum = #AvatarSeatList;
		print("----------------------------------------------------1----------------")
		local isHaveNull = false;
		local index = 0; --空坑位添加位置
		for k, v in pairs(AvatarSeatList) do
			local isNull = AvatarSeatCon:GetSeatIsNull(v);
			local seatInfo = AvatarSeatCon:GetSeatDef(v);
			if isNull ~= nil and not isNull then
				local uiID = AvatarSeatCon:GetSeatUIID(v);
				if uiID then
					g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[1].skinDefList[uiID] = seatInfo;
					index = index + 1;
				end
			else
				isHaveNull = true;
			end
		end
		
		--LLDO:空坑位
		local EmptySize = #AvatarSeatList;
		if isHaveNull and EmptySize > 0 and (index + 1) <= EmptySize then
			g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[1].skinDefList[index + 1] = {bIsEmpty = true};
		end

		if ARControl:GetStoreInletBtnShowState() then
			print("AR UpdateAvatarSeatInfo==3==>", ARSeatList)
			local isNotNullNum = 0;
			for i = 1, #ARSeatList do
				local isNull = ARSeatCon:GetSeatIsNull(ARSeatList[i]);
				local seatInfo = ARSeatCon:GetSeatDef(ARSeatList[i]);
				print("AR UpdateAvatarSeatInfo==1==>", ARSeatList[i], isNull, seatInfo)
				if isNull ~= nil and not isNull then
					isNotNullNum = isNotNullNum + 1;
					local uiID = ARSeatCon:GetSeatUIID(ARSeatList[i]);
					print("AR UpdateAvatarSeatInfo==4==>", ARSeatList[i], uiID)
					if uiID then
						g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[3].skinDefList[uiID] = seatInfo;
					end
				end
			end
			
			if #ARSeatList > 0 and  isNotNullNum < #ARSeatList then
				table.insert(g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[3].skinDefList, {bIsEmpty = true});
			end

			print("AR UpdateAvatarSeatInfo==2==>", #ARSeatList, isNotNullNum, g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[3].skinDefList)
		end
	end
end

function UpdateSeatUI(seatID)
	local seatType = SeatInfoControl:GetSeatType(seatID);
	print("UpdateSeatUI1", seatID, seatType)
	local AvatarSeatCon = SeatInfoControl:GetAvatarSeatCon();
	local ARSeatCon = SeatInfoControl:GetARSeatCon();
	local AvatarSeatList = AvatarSeatCon:GetSeatIDList();
	local ARSeatList = ARSeatCon:GetSeatIDList();

	if seatType then
		if seatType == 1 then
			local isHaveNull = false;
			local index = 0;
			for k, v in pairs(AvatarSeatList) do
				local isNull = AvatarSeatCon:GetSeatIsNull(v);
				local seatInfo = AvatarSeatCon:GetSeatDef(v);
				if isNull ~= nil and not isNull then
					local uiID = AvatarSeatCon:GetSeatUIID(v);
					if uiID then
						g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[1].skinDefList[uiID] = seatInfo;
						index = index + 1;
					end
				else
					isHaveNull = true;
				end
			end
		
			--LLDO:空坑位
			local EmptySize = #AvatarSeatList;
			if isHaveNull and EmptySize > 0 and (index + 1) <= EmptySize then
				g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[1].skinDefList[index + 1] = {bIsEmpty = true};
			end
			
			NewStoreFrameSkin_GropItemLayout(2);
		elseif seatType == 2 then
			local uiID = SeatInfoControl:GetARSeatCon():GetSeatUIID(seatID);
			if uiID then
				local seatInfo = SeatInfoControl:GetARSeatCon():GetSeatDef(seatID);
				g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[3].skinDefList[uiID] = seatInfo;

				local num = 0;
				for k, v in pairs(g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[3].skinDefList) do
					num = num + 1
				end

				if num < #SeatInfoControl:GetARSeatCon():GetSeatIDList() then
					g_NewStoreFrame_SkinVar.TabBtn[2].pageConfig.Grop[3].skinDefList[num + 1] = {bIsEmpty = true};
				end

				NewStoreFrameSkin_GropItemLayout(2);
			end
		end
	end
end

--Avatar选中坑位
function NewStoreFrameSkinListItemTemplate_OnClick()
	local itemUIName = this:GetName();
	local id = this:GetClientID();
	local parentId = this:GetParentFrame():GetClientID();
	IsResetTempSeta = true;
	
	if parentId == 1 and g_NewStoreFrame_SkinVar.CurTabIndex == 2 then
		local AvatarSeatCon = SeatInfoControl:GetAvatarSeatCon();
		local seatID = AvatarSeatCon:GetSeatID(id);
		g_ShowAvatarSeat_Table.cusSeatIndex = seatID;
		CustomizationSeatInfo = deep_copy_table(SeatInfoControl:GetAvatarSeatCon():GetSeatDef(seatID));		
		if AvatarSeatCon:GetSeatIsNull(seatID) then
			NewStoreFrameSkinTabBtn_OnClick(3);
		else
		--非空坑位
			SeatInfoControl:SetExamineSeatID(seatID);
			ShowNewAvatarCustomizationFrame();
		end
	elseif parentId == 3 and g_NewStoreFrame_SkinVar.CurTabIndex == 2 then
		local ArSeatCon = SeatInfoControl:GetARSeatCon();
		local seatID = ArSeatCon:GetSeatID(id);
		g_ShowAvatarSeat_Table.cusSeatIndex = seatID;
		CustomizationSeatInfo = deep_copy_table(SeatInfoControl:GetARSeatCon():GetSeatDef(seatID));		
		if ArSeatCon:GetSeatIsNull(seatID) then
			
		else
		--非空坑位
			SeatInfoControl:SetExamineSeatID(seatID);
			ShowNewAvatarCustomizationFrame();
		end
	else
		NewStoreFrameSkinListItemTemplate_OnClick_Handle(this);
		--打开皮肤详情页
		ShowNewSkinInfo();
	end
end

function updateAvatarPartInfoLayout(code, cfg, skin)
	print("updateAvatarPartInfoLayout", getglobal("NewStoreFrame"):IsShown(), g_NewStoreFrame_SkinVar.CurTabIndex);
	if getglobal("NewStoreFrame"):IsShown() and g_NewStoreFrame_SkinVar.CurTabIndex == 3 then
		print("updateAvatarPartInfoLayout", g_NewStoreFrame_SkinVar.CurTabIndex)
		NewStoreFrameSkin_GropItemLayout(g_NewStoreFrame_SkinVar.CurTabIndex, g_AvatarPartTypeGropVar.StoreRightBtnIndex);
		NewStoreFrameAvatarPartTypeBtn_State(g_AvatarPartTypeGropVar.StoreRightBtnIndex);
	end
end

function NewStoreFrameAvatarPartTypeBtn_State(id)
	if not getglobal("NewStoreFrame"):IsShown() then
		getglobal("NewStoreFrame"):Show();
	end

	for i = 1, #(g_AvatarPartTypeGropVar.rightBtns) do
		local btnName = "NewStoreFrameSkinPage3PartNavigationTypeBtn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end
		
		local name = getglobal(btnName .. "Name");
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");
		
		if id == i then
			g_AvatarPartTypeGropVar.StoreRightBtnIndex = id
			m_AvatarPartUITable.UpTypeID = id
			g_AvatarPartTypeGropVar.NowPageIndex = 1
			normal:Hide();
			checked:Show();
			name:SetTextColor(141, 90, 51);

			UpAtPartUIInfo(id);
			print("NewStoreFrameAvatarPartTypeBtn_State1", m_AvatarPartUITable.GropTable[8].TagGrop[1].PartUIList)
			AvatarShinPartDescendingOrder();
			GetFilterResult();
			print("NewStoreFrameAvatarPartTypeBtn_State2", m_AvatarPartUITable.GropTable[8].TagGrop[1].PartUIList)
			NewStoreFrameAvatarSkin_DynamicLayout();
		else
			normal:Show();
			checked:Hide();
			name:SetTextColor(255, 250, 220);
		end
	end
end

function NewStoreFrameAvatarPartType_GropItemLayout()
	g_AvatarPartTypeGropVar.ShowFrameLocation = 1;
	if g_AvatarPartTypeGropVar.IsFirstShow then
		g_AvatarPartTypeGropVar.IsFirstShow = false;
		
		local rightFrame = "NewStoreFrameSkinPage3PartNavigationType"
		local y = g_AvatarPartTypeGropVar.offsetTop;
		
		for i = 1, #(g_AvatarPartTypeGropVar.rightBtns) do
			local btnName = rightFrame .. "Btn" .. i;
			if not HasUIFrame(btnName) then
				break;
			end
			
			local btnObj = getglobal(btnName);
			btnObj:SetPoint("top", rightFrame .. "Plane", "top", 0, y);
			
			local nameObj = getglobal(btnName .. "Name");
			local nameText = GetS(g_AvatarPartTypeGropVar.rightBtns[i].nameID);
			nameObj:SetText(nameText);
			
			if g_AvatarPartTypeGropVar.rightBtns[i].bHide then
				btnObj:Hide();
			else
				btnObj:Show();
				y = y + g_AvatarPartTypeGropVar.offsetY + g_AvatarPartTypeGropVar.btnH;
			end
		end
	end
	
	NewStoreFrameAvatarPartTypeBtn_State(g_AvatarPartTypeGropVar.StoreRightBtnIndex);
end

--试衣间Avatar部件保存
function NewStoreFrameSaveAvatarSkinBtn_OnClick()
	local IsNull = true;
	for i = 1, #t_AvatarStoreTempSeta.partList do
		if t_AvatarStoreTempSeta.partList[i].modelID > 0 then
			IsNull = false;
			break;
		end
	end

	if IsNull then
		ShowGameTips(GetS(9259), 3);
		return
	end

	UpdateTempSeatUiInfo()
		
	if SeatInfoControl:GetIsFiresLoad() then
		SeatInfoControl:ResetInitSeatInfo();
	end

	print("NewStoreFrameSaveAvatarSkinBtn_OnClick----", SeatInfoControl:GetAvatarSeatCon():GetUsedSeatNum());
	if getglobal("AvatarSaveFrame"):IsShown() then
		getglobal("AvatarSaveFrame"):Hide();
	else	
		if SeatInfoControl:GetAvatarSeatCon():GetUsedSeatNum() >= SeatInfoControl:GetAvatarSeatCon():GetOwnSeatNum() then
			StoreMsgBox(6, GetS(9183), GetS(9178), -4, -1, 0, 0);
			getglobal("StoreMsgboxFrame"):SetClientString("坑位不足");
		else
			if #t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[1].partInfoList == 0 then
				getglobal("AvatarSaveFrame"):Hide()
				MessageBox(24,GetS(9187));
				getglobal("MessageBoxFrame"):SetClientString( "Avatar保存" );
			else
				getglobal("AvatarSaveFrame"):Show();
			end
		end
	end
end

--清空avatar模型
function NewStoreFrameClearAvatarSkinBtn_OnClick()
	IsResetTempSeta = false
	UIActorBodyManager:releaseAvatarBody(100)
	for i = 1, 10 do
		t_AvatarStoreTempSeta.partList[i].partID = 0
		t_AvatarStoreTempSeta.partList[i].modelID = 0
	end

	for j = 1, #t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop do
		t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[j].partInfoList = nil
		t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[j].partInfoList = {}
	end
	IsResetTempSeta = true;
	NewStoreFrameSkin_GropItemLayout(g_NewStoreFrame_SkinVar.CurTabIndex);
end

--定制界面保存
function AvatarCustomizationFrameSaveBtn_OnClick()
	local seatID = g_ShowAvatarSeat_Table.cusSeatIndex
    local empty = true;
    local seatInfo = CustomizationSeatInfo;
    print("AvatarCustomizationFrameSaveBtn_OnClick", seatID, seatInfo);
    do --{{{ 
        if seatInfo and seatInfo.skin then 
            for k, v in pairs(seatInfo.skin) do
                if next(v) then 
                    empty = false
                    break
                end 
            end
        end 
    end --}}}

    if empty then 
		ShowGameTips(GetS(9259), 3);
        return
    end 

	if seatID > 0 then
		local value = getglobal("AvatarCustomizationFrameColourModelScaleBar"):GetValue();
		seatInfo.scale = 0.9 +  string.format("%.1f", value / 50) * 0.1

		local filterText = getglobal("AvatarCustomizationFrameColourCreatNameNameEdit"):GetText();
		if filterText ~= "" then
			if not CheckFilterString(filterText) then
				seatInfo.name = filterText;
			else
				return;
			end
		else
			local defaultName="";
			if seatID < 10 then
				defaultName = GetS(9246).." 0" .. tostring(seatID);
			else
				defaultName = GetS(9246).." " .. tostring(seatID);
			end
			seatInfo.name = defaultName;
		end

		local saveCode = AccountManager:avatar_seat_save(seatID, seatInfo)

		--上报保存数据
		local partInfo = {}
        if seatInfo.skin then 
            for k, v in pairs(seatInfo.skin) do
                if next(v) then 
                    statisticsGameEvent(20001, "%s", v.cfg.Part, "%s", v.cfg.ModelID)
                end 
            end 
        end 

		if saveCode == 0 then
			ShowGameTips(GetS(9251), 3)
			local seatType = SeatInfoControl:GetSeatType(seatID);
			if seatType == 1 then
				SeatInfoControl:GetAvatarSeatCon():SetSeatDef(seatID, seatInfo);
				SeatInfoControl:GetAvatarSeatCon():SetSeatIsNull(seatID, false);
			elseif seatType == 2 then
				SeatInfoControl:GetARSeatCon():SetSeatDef(seatID, seatInfo);
				SeatInfoControl:GetARSeatCon():SetSeatIsNull(seatID, false);
			end

			SeatInfoControl:ResetSeatDefSort();

			getglobal("AvatarCustomizationFrame"):Hide();

			NewStoreFrameSkin_OpenMySkin(2);
		
			if ClientCurGame:isInGame() then
				local model = AccountManager:getRoleModel()
				local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), 0);
				CurMainPlayer:changePlayerModel(index, 0, tostring(seatID))
			end
		else
			print("AvatarCustomizationFrameSaveBtn_OnClick-->code", saveCode, seatID);
			ShowGameTips(GetS(3941), 3)
		end
	end
end

--更新临时坑位 拥有数据
function UpdateTempSeatUiInfo()
	local partList = t_AvatarStoreTempSeta.partList;
	local partUiInfo = t_AvatarStoreTempSeta.partUiInfo[1];

	for i = 1, #partUiInfo.pageConfig.Grop do
		partUiInfo.pageConfig.Grop[i].partInfoList = nil;
		partUiInfo.pageConfig.Grop[i].partInfoList = {};
	end

	for i = 1, #t_AvatarStoreTempSeta.partList do
		if t_AvatarStoreTempSeta.partList[i].partID > 0 and t_AvatarStoreTempSeta.partList[i].partID == i and t_AvatarStoreTempSeta.partList[i].modelID > 5 and t_AvatarStoreTempSeta.partList[i].modelID ~= 7 then
			local partID = t_AvatarStoreTempSeta.partList[i].partID;
			local modelID = t_AvatarStoreTempSeta.partList[i].modelID;
			local tempTab = {}
			tempTab["ModelID"] = modelID
			if PartIsOwn(modelID) then
				table.insert(t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[2].partInfoList, tempTab)
			else
				table.insert(t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[1].partInfoList, tempTab)
			end
		end
	end
end

function DynUpUIPartInfo()
	if AvatarPartIsAllNewest() then
		return;
	end	

	local partUIID = m_AtUITypeID();
	local page = g_AvatarPartTypeGropVar.NowPageIndex;
	local PartUIInfo = GetAvatarPartUIList(PartUIID);

	-- 每页 部件 9 
	local startIndex = (page - 1) * 9 + 1;
	local endIndex = startIndex + 15;
	if endIndex > #PartUIInfo then
		endIndex = #PartUIInfo;
	end
	
	local modelIDList = {};
	for i = startIndex, endIndex do
		local modelID = PartUIInfo[i].ModelID;
		if not g_AvatarPartInfo_Table.Official.DefaultInfo[modelID].IsNewest then
			table.insert(modelIDList, modelID);
		end
	end

	threadpool:work(function()
		-- ShowNoTransparentLoadLoop();
		-- pcall(UpdatePartServerInfo, modelIDList);
		-- HideNoTransparentLoadLoop();
		UpdatePartServerInfo(modelIDList);

		for i = 1, #modelIDList do
			UpdateSingleAvatarPartState(modelIDList[i])
		end
	end)
end;

--[[
	UpdateAvatarPartUI
	page 刷新页面id
]]--
function UpdateAvatarPartUI(pageindex)
	-- local x = 0;
	-- local y = 0;
	-- local row = 1;
	-- local col = 1;
	-- local width = 190;
	-- local hight = 190;
	-- local totalY = 20;
	-- local topOffset = 10;
	-- local leftOffset = 10;

	-- local UpTab = m_AvatarPartUITable.GropTable[m_AtUITypeID()];
	-- local gropUIName = m_AvatarPartUITable.GropTable[m_AtUITypeID()].TagGrop[1].TagGropUIName;
	-- local PartList = m_AvatarPartUITable.GropTable[m_AtUITypeID()].TagGrop[1].PartUIList;
	-- local gropObj = getglobal(gropUIName);
	-- ResetFrameShowState("NewStoreFrameSkinPage3PartModelGrop1Item", 27);
	
	-- if not HasUIFrame(gropUIName) then
	-- 	return;
	-- end

	-- if GetNetworkState() ~= 0 then		
	-- 	getglobal("NewStoreFrameSkinPage3PartNoNet"):Hide()
	-- 	getglobal("NewStoreFrameSkinPage3PartNoNetText"):Hide()

	-- 	if not gropObj:IsShown() then
	-- 		gropObj:Show();
	-- 	end

	-- 	for k = 1, 27 do
	-- 		local itemName = gropUIName .. "Item" .. k;
	-- 		if not HasUIFrame(itemName) then
	-- 			break;
	-- 		end

	-- 		local item = getglobal(itemName);
	-- 		item:Show();
	-- 		row = math.floor((k - 1) / 3);
	-- 		col = (k - 1) % 3;
	-- 		x = col * width + leftOffset;
	-- 		y = row * hight + topOffset;
	-- 		item:SetPoint("topleft", gropUIName, "topleft", x, y);
	-- 		ResetUIID(k);
	-- 		m_AvatarPartUITable.GropTable[m_AvatarPartUITable.UpTypeID].TagGrop[1].PartUIList[k]["UIID"] = k
	-- 		--3. 更新格子信息
	-- 		NewStoreFrameAvatarSkin_UpdateSignalSkinItem(item, PartList[k]);
	-- 	end

	-- 	local planeUIName = "NewStoreFrameSkinPage3PartModelPlane";
	-- 	local planeObj = getglobal(planeUIName);
		
	-- 	--3. 重置组大小, 并且排列组
	-- 	local gropWidth = 560;
	-- 	local gropHight = y + hight;
	-- 	gropObj:SetSize(gropWidth, gropHight);
	-- 	gropObj:SetPoint("top", planeUIName, "top", 0, totalY);
	-- 	totalY = totalY + gropHight;

	-- 	local planeWidth = 560;
	-- 	local boxHight = getglobal("NewStoreFrameSkinPage3PartModel"):GetRealHeight();
	-- 	if totalY < boxHight then 
	-- 		totalY = boxHight; 
	-- 	end
		
	-- 	planeObj:SetSize(planeWidth, totalY);
	-- else
	-- 	gropObj:Hide()
	-- 	getglobal("NewStoreFrameSkinPage3PartNoNet"):Show()
	-- 	getglobal("NewStoreFrameSkinPage3PartNoNetText"):Show()
	-- end
end

function ResetUIID(uiid)
	for k, v in pairs(m_AvatarPartUITable.GropTable[m_AvatarPartUITable.UpTypeID].TagGrop[1].PartUIList) do
		if v["UIID"] == uiid then
			m_AvatarPartUITable.GropTable[m_AvatarPartUITable.UpTypeID].TagGrop[1].PartUIList[k]["UIID"] = nil;
		end
	end
end

function NewStoreFrameAvatarPart_Scroll()
	--可视窗口大小
	local viewHight = arg1;
	--可视窗口位置
	local viewSite = arg2;
	--组高度
	local gropHight = arg3;
	--位移值
	local moveNum = arg4;

	--gropHight - viewSite 已上拉高度
	--每个格子高度 190 * 3 = 570  132 + 43 + 15 190   190 + 62 +15 276 
	--getglobal("NewStoreFrameSkinPage3PartModel"):setCurOffsetY(-110);
	local itemHeight = getglobal("NewStoreFrameSkinPage3PartModelGrop1Item1"):GetRealHeight();
	local buyHeight = getglobal("NewStoreFrameSkinPage3PartModelGrop1Item1BuyBtn"):GetRealHeight();
	local pageHeight = (itemHeight + buyHeight + 15) * 3;
	print("NewStoreFrameSkinPage3PartModelGrop1Item1", itemHeight, buyHeight)
	--local currentPage = (gropHight - viewSite) / viewHight + ((gropHight - viewSite) % viewHight) / viewHight + 1;
	local currentPage = math.floor((gropHight - viewSite) / pageHeight) + 1;
	
	print("NewStoreFrameAvatarPart_Scroll", currentPage, g_AvatarPartTypeGropVar.NowPageIndex)
	if currentPage ~= g_AvatarPartTypeGropVar.NowPageIndex then
		g_AvatarPartTypeGropVar.NowPageIndex = currentPage; 
		
		local partInfoList = m_AvatarPartUITable.GropTable[m_AvatarPartUITable.UpTypeID].TagGrop[1].PartUIList;
		local partPageNum = ((#partInfoList) % 9 + (#partInfoList) / 9);

		if g_AvatarPartTypeGropVar.NowPageIndex > partPageNum then
			g_AvatarPartTypeGropVar.NowPageIndex = partPageNum;
		elseif g_AvatarPartTypeGropVar.NowPageIndex < 1 then
			g_AvatarPartTypeGropVar.NowPageIndex = 1;
		end

		--动态布局
		NewStoreFrameAvatarSkin_DynamicLayout();     
	end
end

--动态Avatar格子布局 +
function NewStoreFrameAvatarSkin_DynamicLayout()
	local w = 0;
	local y = 0;
	local row = 1;
	local col = 1;
	local width = 190;
	local hight = 190;
	local totalY = 10;
	local topOffset = 10;
	local leftOffset = 10;
	local TabBtn = g_NewStoreFrame_SkinVar.TabBtn[3];
	
	if TabBtn then
		local pageConfig = TabBtn.pageConfig;
		local pageUIName = TabBtn.pageName .. "PartModel";
		local planeUIName = pageUIName .. "Plane";
		local planeObj = getglobal(planeUIName);
		
		if pageConfig and pageConfig.Grop and #(pageConfig.Grop) > 0 then
			local grop = pageConfig.Grop;
			
			DynUpUIPartInfo();

			for j = 1, #(grop) do
				--分组
				local gropUIName = pageUIName .. "Grop" .. j;
				if not HasUIFrame(gropUIName) then
					break;
				end

				local gropObj = getglobal(gropUIName);
				local partInfoList = m_AvatarPartUITable.GropTable[m_AvatarPartUITable.UpTypeID].TagGrop[1].PartUIList;
				print("NewStoreFrameAvatarSkin_DynamicLayout", partInfoList)
				if j <= #grop[j].skinIDList and partInfoList and #partInfoList > 0 then
					gropObj:Show();

					local page = g_AvatarPartTypeGropVar.NowPageIndex;
					--2. 排列格子
					local gridIndex = (page - 2) * 9 + 1;
					if gridIndex < 1 then
						gridIndex = 1;
					end

					local index = 0;
					for k = 1, 27 do
						if gridIndex > 27 then
							index = gridIndex % 27;
							if index == 0 then
								index = 27;
							end
						else
							index = gridIndex;
						end

						local itemName = gropUIName .. "Item" .. index;
						if not HasUIFrame(itemName) then
							break;
						end

						local item = getglobal(itemName);
						if gridIndex <= #partInfoList then
							item:Show();
							col = (gridIndex - 1) % 3;
							row = math.floor((gridIndex - 1) / 3);
							x = col * width + leftOffset;
							y = row * hight + topOffset;
							item:SetPoint("topleft", gropUIName, "topleft", x, y);
							
							ResetUIID(index);
							m_AvatarPartUITable.GropTable[m_AvatarPartUITable.UpTypeID].TagGrop[1].PartUIList[gridIndex]["UIID"] = index;
							--3. 更新格子信息
							NewStoreFrameAvatarSkin_UpdateSignalSkinItem(item, partInfoList[gridIndex]);	
						else
							item:Hide();
						end

						gridIndex = gridIndex + 1;
					end
				
					--3. 重置组大小, 并且排列组
					local gropWidth = 560;
					local gropHight = y + hight;
					gropObj:SetSize(gropWidth, gropHight);
					gropObj:SetPoint("top", planeUIName, "top", 0, totalY);
					totalY = totalY + gropHight;
					print("NewStoreFrameAvatarSkin_DynamicLayout2", gropHight);
				else
					--多余的隐藏
					gropObj:Hide();
				end
			end

			--4. 重置滑动框大小
			local planeWidth = 560;
			local boxHight = getglobal(pageUIName):GetRealHeight();
			if totalY < boxHight then totalY = boxHight end;
			planeObj:SetSize(planeWidth, totalY);
		end
	end
end

function AvatarSaveFrame_OnShow()
	local w = 0;
	local y = 0;
	local row = 1;
	local col = 1;
	local width = 190;
	local hight = 190;
	local totalY = 30;
	local topOffset = 40;
	local leftOffset = 40;

	local pageUIName = t_AvatarStoreTempSeta.partUiInfo[1].pageName;
	local planeUIName = pageUIName .. "Plane";
	local planeObj = getglobal(planeUIName);

	getglobal("AvatarSaveFrameRightBtnName"):SetText(GetS(9180));
	UpdateTempSeatUiInfo();

	for j = 1, #t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop do
		local grop = t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[j];
		local titleName = GetS(t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[j].nameID);
		local gropUIName = pageUIName.."Grop"..j;
		local gropObj = getglobal(gropUIName);
		gropObj:Hide()

		if #grop.partInfoList > 0 then
			local gropTitle = getglobal(gropUIName.."Title");
			planeObj:Show();
			gropObj:Show();	
			gropTitle:SetText(titleName);

			for k, v in pairs(grop.partInfoList) do
				local itemName = gropUIName .. "Item" .. k;
				if not HasUIFrame(itemName) then
					break;
				end
				local item = getglobal(itemName);					
				item:Show();

				row = math.floor((k - 1) / 4);
				col = (k - 1) % 4;
				x = col * width + leftOffset;
				y = row * hight + topOffset;
				item:SetPoint("topleft", gropUIName, "topleft", x, y);
				ResetUIID(k);
				t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[j].partInfoList[k]["UIID"] = k;
				NewStoreFrameAvatarSkin_UpdateSignalSkinItem(item, v);
			end

			local gropWidth = 800;
			local gropHight = y + hight;
			gropObj:SetSize(gropWidth, gropHight);
			gropObj:SetPoint("top", planeUIName, "top", 0, totalY);
			totalY = totalY + gropHight;
		else
			gropObj:Hide();
		end
	end
end

function AvatarSaveFrame_OnHide()
	for i = 1, 10 do
		local itemName = "AvatarSaveFramePageGrop1Item" .. i;
		if not HasUIFrame(itemName) then
			break;
		end
		local item = getglobal(itemName);					
		item:Hide();
	end

	for i = 1, 10 do
		local itemName = "AvatarSaveFramePageGrop2Item" .. i;
		if not HasUIFrame(itemName) then
			break;
		end
		local item = getglobal(itemName);					
		item:Hide();
	end

	NewStoreFrameAvatarPartTypeBtn_State(g_AvatarPartTypeGropVar.StoreRightBtnIndex);
end

function AvatarStoreSaveFrameLeftBtn_OnClick()
	local flag = false;
	partUIList = m_AvatarPartUITable.GropTable[m_AtUITypeID()].TagGrop[1].PartUIList
	if #t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[1].partInfoList > 0 then
		local partInfoList = t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[1].partInfoList

		if #partInfoList>t_AvatarStoreWishListSeat.allSeatNum-t_AvatarStoreWishListSeat.usedSeatNum then
			ShowGameTips(GetS(9272), 3)
		else
			for i = 1, #partInfoList do

				local modelID = partInfoList[i].ModelID;
				if not Whetherhaspart(modelID) then
					WishAddPart(modelID);
					flag = true;
				end
			end
			if flag == false then
				ShowGameTips(GetS(9281), 3)
			else			
				getglobal("AvatarSaveFrame"):Hide();
				getglobal("NewStoreFrameSkinPage3WishList"):SetSize(55,55);
				ShowGameTips(GetS(9282), 3)
				getglobal("NewStoreFrameSkinPage3WishList"):SetSize(60,63);
			end
		end
	end
end

function CountMininum()
	local curMiniBean=0;
	local curMiniCoin=0;
	local TempBuyModelidList = t_AvatarStoreTempBuy.ModelID
	for k=1, #TempBuyModelidList do
		local modelID = TempBuyModelidList[k]
		local partID = GetAvatarPartID(modelID)
		local partInfo = GetServerAvatarPartInfo(partID, modelID)

		local costType = partInfo.cfg.CostType;
		if costType == 0 then
		elseif costType == 1 then
		elseif costType == 2 then
			curMiniCoin = curMiniCoin + partInfo.cfg.Num
		elseif costType == 3 then
		elseif costType == 4 then
			curMiniBean = curMiniBean + partInfo.cfg.Num
		elseif costType == 5 then

		end
	end
	return curMiniCoin,curMiniBean;
end

function AvatarStoreSaveFrameRighBtn_OnClick()
	local tips = GetS(611);
	local costName = GetS(74);
	local costId = 10002;
	t_AvatarStoreTempBuy.Uin = {};
	t_AvatarStoreTempBuy.ModelID = {};
	t_AvatarStoreTempBuy.Name = {};

	if #t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[1].partInfoList > 0 then
		local curMiniCoin = 0
		local curMiniBean = 0;
		local text = ""
		local lineNum = 0;
		local partInfoList = t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[1].partInfoList
		for k, v in pairs(partInfoList) do
			local modelID = v.ModelID
			local partID = GetAvatarPartID(modelID)
			local partInfo = GetServerAvatarPartInfo(partID, modelID)

			local costType = partInfo.cfg.CostType;
			local skinName = GetS(partInfo.cfg.Name) .. "("..tips..")"
			if costType == 0 then
			elseif costType == 1 then
			elseif costType == 2 then
				costName = GetS(74);
				curMiniCoin = curMiniCoin + partInfo.cfg.Num
				text = text .. GetS(9254, skinName, costName, partInfo.cfg.Num)
				lineNum = lineNum + 1
			elseif costType == 3 then
			elseif costType == 4 then
				costName = GetS(372);
				curMiniBean = curMiniBean + partInfo.cfg.Num
				text = text .. GetS(9254, skinName, costName, partInfo.cfg.Num)
				lineNum = lineNum + 1
			elseif costType == 5 then

			end
			t_AvatarStoreTempBuy["Uin"][k] = partInfo.cfg.Uin;
			t_AvatarStoreTempBuy["PartID"][k] = partInfo.cfg.Part;
			t_AvatarStoreTempBuy["ModelID"][k] = partInfo.cfg.ModelID;
			t_AvatarStoreTempBuy["Name"][k] = partInfo.cfg.Name;
		end

		local hasMiniCoin = AccountManager:getAccountData():getMiniCoin();
		local hasMiniBean = AccountManager:getAccountData():getMiniBean(); 

		local buyDesc = GetS(9249, text)
		local hight = 38 * lineNum + 70
		--getglobal("AvatarStoreMsgboxFrameText"):SetHeight(38 * lineNum + 70)
		getglobal("AvatarStoreMsgboxFrameChenDi2"):SetHeight(42 * lineNum + 100)
		getglobal("AvatarStoreMsgboxFrameChenDi1"):SetHeight(42 * lineNum + 280)

		if costType == 0 or (hasMiniCoin >= curMiniCoin and hasMiniBean >= curMiniBean) then
			AvatarStoreMsgBox(6, buyDesc, GetS(3802), -4, 0, 0, costId, nil, nil, 38 * lineNum + 70);
			getglobal("AvatarStoreMsgboxFrame"):SetClientUserData(0, 2);
			getglobal("AvatarStoreMsgboxFrame"):SetClientString("一键购买部件");
		else
			if hasMiniCoin < curMiniCoin then 	--只迷你币
				local lackMiniNum = curMiniCoin - hasMiniCoin;
				local cost, buyNum = GetPayRealCost(lackMiniNum);
				local text = GetS(453, cost, buyNum);
				AvatarStoreMsgBox(6, buyDesc, GetS(3802), -4, curMiniCoin, curMiniCoin, costId, nil, nil, 38 * lineNum + 70);
				getglobal("AvatarStoreMsgboxFrame"):SetClientUserData(0, 2);
				getglobal("AvatarStoreMsgboxFrame"):SetClientString("一键购买部件");
			elseif hasMiniBean < curMiniBean then --只迷你豆
				AvatarStoreMsgBox(6, buyDesc, GetS(3802), -4, curMiniBean, curMiniBean, costId, nil, nil, 38 * lineNum + 70);
				getglobal("AvatarStoreMsgboxFrame"):SetClientUserData(0, 2);
				getglobal("AvatarStoreMsgboxFrame"):SetClientString("一键购买部件");
			end
		end
	else
		AvatarSavePartInfo();
	end
end

function AvatarSavePartInfo()
	local seatId = SeatInfoControl:GetAvatarSeatCon():GetNullSeatID();
	print("AvatarSavePartInfo-->1", seatId)
	local code, seatInfo = AccountManager:avatar_seat_info(seatId);
	if code == 0 then
		seatInfo.scale = 1.0;
		seatInfo.name = GetS(9255);
		
		local oneDefPart = t_AvatarStoreTempSeta.partList[1].modelID;
		if not oneDefPart or oneDefPart<= 0 then
			t_AvatarStoreTempSeta.partList[1].modelID = 2;
		end

		local oneDefPart = t_AvatarStoreTempSeta.partList[4].modelID;
		if not oneDefPart or oneDefPart<= 0 then
			t_AvatarStoreTempSeta.partList[1].modelID = 3;
		end

		local oneDefPart = t_AvatarStoreTempSeta.partList[6].modelID;
		if not oneDefPart or oneDefPart<= 0 then
			t_AvatarStoreTempSeta.partList[1].modelID = 4;
		end

		for i = 1, #t_AvatarStoreTempSeta.partList do
			if t_AvatarStoreTempSeta.partList[i].partID > 0 and t_AvatarStoreTempSeta.partList[i].modelID > 0 then
				seatInfo.skin[i] = GetServerAvatarPartInfo(t_AvatarStoreTempSeta.partList[i].partID, t_AvatarStoreTempSeta.partList[i].modelID);
			end
		end

		seatInfo.seatid = seatId;
		local saveCode = AccountManager:avatar_seat_save(seatId, seatInfo);
		--上报保存数据
		local partInfo = {};
        if seatInfo.skin then 
            for k, v in pairs(seatInfo.skin) do
                if next(v) then 
                    statisticsGameEvent(20001, "%s", v.cfg.Part, "%s", v.cfg.ModelID)
                end 
            end 
        end 

		if saveCode == 0 then
			getglobal("AvatarSaveFrame"):Hide();
			IsResetTempSeta = true;
			if not SeatInfoControl:GetIsFiresLoad() then
				local gcode, seatDef = AccountManager:avatar_seat_info(seatId);
				print("AvatarSavePartInfo-->2", gcode, seatDef);
				if gcode == 0 then
					SeatInfoControl:GetAvatarSeatCon():SetSeatDef(seatId, seatDef);
					SeatInfoControl:GetAvatarSeatCon():SetSeatIsNull(seatId, false);
					SeatInfoControl:ResetSeatDefSort();
				end
			end
			NewStoreFrameSkin_OpenMySkin(2);
		else
			print("AvatarSavePartInfo-->saveCode", code, seatId)
			ShowGameTips(GetS(3941), 3)
		end
	else
		print("AvatarSavePartInfo-->code", code, seatId)
		ShowGameTips(GetS(3941), 3)
	end
end

function AvatarSaveFrameCloseBtn_OnClick()
	 getglobal("AvatarSaveFrame"):Hide();
end
--------------------------------------------------------------WishList-------------------------------------------
function Whetherhaspart(modelID)
	for i =1,#t_AvatarStoreWishListSeat.partList do
		if t_AvatarStoreWishListSeat.partList[i].ModelID == modelID then
			return true;	
		end
	end
	return false;	
end	

--愿望单坑位数子设置
function AvatarWishListFrame_SeatNumTxtSet(numTxtObj)
	local allSeatNum = t_AvatarStoreWishListSeat.allSeatNum;
	local usedSeatNum = t_AvatarStoreWishListSeat.usedSeatNum;	--当前拥有数量
	local text = "" .. usedSeatNum .. "/" .. allSeatNum;

	numTxtObj:SetText(text);
end

function UpdateWishListData(num)
	t_AvatarStoreWishListSeat.partList =nil;
	t_AvatarStoreWishListSeat.partList ={};

	local list = g_AvatarPartInfo_Table.Official.DefaultInfo 
	local wishlist = AccountManager:avatar_wish_list()
	local modelIDList = {}
	for i = 1,#wishlist do
		_, _, listmodelID = string.find(wishlist[i],"%d+%.(%d+)")

		local modelID = tonumber(listmodelID);
		if modelID and list[modelID] then
			table.insert(modelIDList, modelID)
		end
	end

	UpdatePartServerInfo(modelIDList)
	for k, v in pairs(modelIDList) do
		local partId = GetAvatarPartID(v)
		local partInfo = GetServerAvatarPartInfo(partId, v)
		if partInfo.skin and not PartIsExpire(partInfo.skin.ExpireTime) then
			WishDelPart(v)
		else
			local tempTab = {}
			tempTab["ModelID"] = v
			table.insert(t_AvatarStoreWishListSeat.partList, tempTab)
		end
	end
	
	t_AvatarStoreWishListSeat.usedSeatNum = #t_AvatarStoreWishListSeat.partList;
end

function WishAddPart(modelID)
	for i =1,#t_AvatarStoreWishListSeat.partList do
		if t_AvatarStoreWishListSeat.partList[i].ModelID == modelID then
			return;
		end
	end

	local id = "1000.".. modelID;
	local code = AccountManager:avatar_wish_add(id)
	if code == 0 then
		local tempTab = {}
		tempTab["ModelID"] = modelID
		table.insert(t_AvatarStoreWishListSeat.partList, tempTab)
		t_AvatarStoreWishListSeat.usedSeatNum = t_AvatarStoreWishListSeat.usedSeatNum+1;
	end
end


function WishDelPart(modelID)
	if  not modelID and  modelID <= 5  or modelID == 7 then
		return nil
	end

	for i=1,#t_AvatarStoreWishListSeat.partList do
		if t_AvatarStoreWishListSeat.partList[i].ModelID == modelID then
			local id = "1000.".. modelID;
			local code = AccountManager:avatar_wish_rm(id)
			if code == 0 then
				for k=i, #t_AvatarStoreWishListSeat.partList - 1 do
					t_AvatarStoreWishListSeat.partList[k] = t_AvatarStoreWishListSeat.partList[k+1]
				end
				t_AvatarStoreWishListSeat.partList[#t_AvatarStoreWishListSeat.partList] = nil;
				t_AvatarStoreWishListSeat.usedSeatNum = t_AvatarStoreWishListSeat.usedSeatNum-1;
				break;
			end	
		end
	end
end

function NewStoreFrameWishListBtn_OnClick()
	ShowNoTransparentLoadLoop()
	pcall(UpdateWishListData)
	HideNoTransparentLoadLoop()
 	
	if getglobal("AvatarWishListFrame"):IsShown() then
		getglobal("AvatarWishListFrame"):Hide();
	else
		if #t_AvatarStoreWishListSeat.partList <= 0 then
			ShowGameTips(GetS(9280), 3);
			return
		else
			getglobal("AvatarWishListFrame"):Show();
		end
	end
end

function AvatarWishListFrame_OnShow()
	local w = 0;
	local y = 0;
	local row = 1;
	local col = 1;
	local width = 190;
	local hight = 190;
	local totalY = 30;
	local topOffset = 40;
	local leftOffset = 40;

	local pageUIName = "AvatarWishListFramePage";
	local planeUIName = pageUIName .. "Plane";
	local planeObj = getglobal(planeUIName);

	local numTxtObj = getglobal(planeUIName .. "NumTxt");
	numTxtObj:Show();
	AvatarWishListFrame_SeatNumTxtSet(numTxtObj);

	for i=1,t_AvatarStoreWishListSeat.allSeatNum do
		local itemName = pageUIName .. "Item" .. i;
		local item = getglobal(itemName);
		item:Hide();
	end
	if #t_AvatarStoreWishListSeat.partList > 0 then
		planeObj:Show();
		for i=1, #t_AvatarStoreWishListSeat.partList do
			local itemName = pageUIName .. "Item" .. i;
			if not HasUIFrame(itemName) then
				break;
			end
			local item = getglobal(itemName);					
			item:Show();

			row = math.floor((i - 1) / 4);
			col = (i - 1) % 4;
			x = col * width + leftOffset;
			y = row * hight + topOffset;
			item:SetPoint("topleft", planeUIName, "topleft", x, y);
			ResetUIID(k);
			t_AvatarStoreWishListSeat.partList[i]["UIID"] = i;
			NewStoreFrameAvatarSkin_UpdateSignalSkinItem(item, GetAvatarDefOnlyPartInfo(t_AvatarStoreWishListSeat.partList[i].ModelID));
		end
		totalY = totalY + y + hight;

	end

	--	重置滑动框大小
	local planeWidth = 800;
	local boxHight = getglobal(pageUIName):GetRealHeight();
	if totalY < boxHight then totalY = boxHight end;
	planeObj:SetSize(planeWidth, totalY);

end

function AvatarWishListFrameCloseBtn_OnClick()
	getglobal("AvatarWishListFrame"):Hide();
end

function AvatarWishListFrame_OnHide()
	for i = 1, 30 do
		local itemName = "AvatarWishListFramePageItem" .. i;
		if not HasUIFrame(itemName) then
			break;
		end
		local item = getglobal(itemName);					
		item:Hide();
	end
	NewStoreFrameAvatarPartTypeBtn_State(g_AvatarPartTypeGropVar.StoreRightBtnIndex);
end
--------------------------------------------------------------WishList-------------------------------------------
--试衣间筛选按钮
function NewStoreFrameAvatarPartFilterBtn_OnClick()
	if getglobal("AvatarFilterFrame"):IsShown() then
		getglobal("AvatarFilterFrame"):Hide();
    else
		getglobal("AvatarFilterFrame"):Show();
    end
end

function AvatarFilterFrameCloseBtn_OnClick()
	getglobal("AvatarFilterFrame"):Hide();
end

--avatar part 标签
function AvatarPartSkin_UpdateTag(tagUI, skinDef)
	if tagUI and skinDef then
		local bkg = getglobal(tagUI .. "Bkg");
		local name = getglobal(tagUI .. "Name");
		
		local tag = getglobal(tagUI);
		if g_AvatarPartTypeGropVar.ShowView == 2 then 
			tag:Hide();
			if skinDef.skin and skinDef.skin.Tag == 4 then
				--体验中
				local curTime = AccountManager:getSvrTime();
				local limitTime = skinDef.skin.ExpireTime - curTime;
				if skinDef.skin.ExpireTime > 0 and curTime < skinDef.skin.ExpireTime then
					
					local day = math.floor(limitTime/86400);

					bkg:SetTexUV("sdjm_diban_blue");
					name:SetText(GetS(9253));
					tag:Show();
				end
			end
			return;
		end 

		tag:Hide();

		if skinDef.cfg.Tag == 3 then
			--特惠
			bkg:SetTexUV("sdjm_diban_red");
			name:SetText(GetS(950));
			tag:Show();
		elseif skinDef.cfg.Tag == 5 then
			--热卖
			bkg:SetTexUV("sdjm_diban06");
			name:SetText(GetS(9285));
			tag:Show();
		elseif skinDef.cfg.Tag == 1 then
			--限时
			local curTime = AccountManager:getSvrTime();
			local limitTime = skinDef.cfg.EndTime - curTime;
			if skinDef.cfg.BeginTime > 0 and curTime < skinDef.cfg.EndTime and curTime > skinDef.cfg.BeginTime then

				local day = math.floor(limitTime/86400);

				bkg:SetTexUV("sdjm_diban01");
				name:SetText(GetS(9009, day));
				tag:Show();
			end
		elseif skinDef.skin and skinDef.skin.Tag == 4 then
			--体验中
			local curTime = AccountManager:getSvrTime();
			local limitTime = skinDef.skin.ExpireTime - curTime;
			if skinDef.skin.ExpireTime > 0 and curTime < skinDef.skin.ExpireTime then
				
				local day = math.floor(limitTime/86400);

				bkg:SetTexUV("sdjm_diban_blue");
				name:SetText(GetS(9253));
				tag:Show();
			end
		end
	end
end

function AvatarPartSkin_UpdateUseBtnState(itemUIName, skinDef)
	local useBtnUIName = itemUIName .. "UseBtn";
	local useBtnObj = getglobal(useBtnUIName);
	local useBtnNameObj = getglobal(useBtnUIName .. "Name");
	local useBtnBkg = getglobal(useBtnUIName .. "Bkg");
	local buyBtnUIName = itemUIName .. "BuyBtn";
	local buyBtnObj = getglobal(buyBtnUIName);

	local check = getglobal(itemUIName .. "Check");

	local skinTime = 0;
	if skinDef.skin and skinDef.skin.ExpireTime then
		skinTime = skinDef.skin.ExpireTime
	end
	
	local partID = skinDef.cfg.Part;
	check:Hide();
	if PartIsExpire(skinTime) then
		--未拥有: "购买"
		buyBtnObj:Show();
		useBtnObj:Hide();

		if g_AvatarPartTypeGropVar.ShowView == 1 then
			if t_AvatarStoreTempSeta.partList[partID].modelID == skinDef.cfg.ModelID then
				check:Show();
			end
		end
	else
		if getglobal("AvatarSaveFrame"):IsShown() then
			buyBtnObj:Hide();
			useBtnObj:Hide();
			return;
		end

		--已拥有
		buyBtnObj:Hide();
		useBtnObj:Show();
		if g_AvatarPartTypeGropVar.ShowView == 1 then
			if t_AvatarStoreTempSeta.partList[partID].modelID == skinDef.cfg.ModelID then
				--正在使用的皮肤. "取消"
				useBtnNameObj:SetText(GetS(3018));
				useBtnNameObj:SetTextColor(237, 131, 24);
				useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitex4.xml");
				useBtnBkg:SetTexUV("sdjm_btn01");
				check:Show();
			else
				if g_AvatarPartTypeGropVar.ShowView == 1 then
					--"试穿"
					useBtnNameObj:SetText(GetS(9283));
					useBtnNameObj:SetTextColor(254, 248, 219);
					useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
					useBtnBkg:SetTexUV("hdfl_btn_lq01");
				else
					--"使用"
					useBtnNameObj:SetText(GetS(186));
					useBtnNameObj:SetTextColor(254, 248, 219);
					useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
					useBtnBkg:SetTexUV("hdfl_btn_lq01");
				end
			end
		else
			local seatInfo = CustomizationSeatInfo;
			if seatInfo
				and seatInfo.skin 
				and seatInfo.skin[partID]
				and seatInfo.skin[partID].cfg
				and seatInfo.skin[partID].cfg.ModelID == skinDef.cfg.ModelID then
				--正在使用的皮肤. "取消"
				useBtnNameObj:SetText(GetS(3018));
				useBtnNameObj:SetTextColor(237, 131, 24);
				useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitex4.xml");
				useBtnBkg:SetTexUV("sdjm_btn01");
			else
				if g_AvatarPartTypeGropVar.ShowView == 1 then
					--"试穿"
					useBtnNameObj:SetText(GetS(9283));
					useBtnNameObj:SetTextColor(254, 248, 219);
					useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
					useBtnBkg:SetTexUV("hdfl_btn_lq01");
				else
					--"使用"
					useBtnNameObj:SetText(GetS(186));
					useBtnNameObj:SetTextColor(254, 248, 219);
					useBtnBkg:SetTextureHuiresXml("ui/mobile/texture/uitcomm1.xml");
					useBtnBkg:SetTexUV("hdfl_btn_lq01");
				end
			end
		end
	end
end

function AvatarPartListItemTemplateBuyBtn_OnClick()
	local clientID = this:GetParentFrame():GetClientID();
	t_AvatarStoreTempBuy.Uin = {};
	t_AvatarStoreTempBuy.ModelID = {};
	t_AvatarStoreTempBuy.Name = {};

	local modelID
	local partId
	local avatarPartDef
	
	if getglobal("AvatarSaveFrame"):IsShown() then
		modelID = t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[1].partInfoList[clientID].ModelID
	elseif getglobal("AvatarWishListFrame"):IsShown() then
		modelID = t_AvatarStoreWishListSeat.partList[clientID].ModelID
	else
		modelID = UIIDGetAvatarPartModelID(clientID, m_AtUITypeID());
	end
	
	partId = GetAvatarPartID(modelID);
	UpdatePartServerInfo(modelID)	
	avatarPartDef = GetServerAvatarPartInfo(partId, modelID);
	print("AvatarPartListItemTemplateBuyBtn_OnClick", avatarPartDef)
	local costType = avatarPartDef.cfg.CostType
	local needNum = avatarPartDef.cfg.Num
	local costId = 10002;
	local tips = GetS(611);
	local hasNum = 0; 
	local costName = GetS(74);

	if costType == 2 then 	--只迷你币
		costName = GetS(74)
		hasNum = AccountManager:getAccountData():getMiniCoin(); 
	elseif costType == 3 then 	--只道具
		costId = avatarPartDef.cfg.ItemID
		costName = GetS(3128)
	elseif costType == 4 then --只迷你豆
		costId = 10000
		costName = GetS(372)
		hasNum = AccountManager:getAccountData():getMiniBean(); 
	end

	getglobal("AvatarStoreMsgboxFrameChenDi2"):SetHeight(164)
	getglobal("AvatarStoreMsgboxFrameChenDi1"):SetHeight(322)

	if hasNum >= needNum then
		t_AvatarStoreTempBuy["Name"][1] = avatarPartDef.cfg.Name;
		t_AvatarStoreTempBuy["Uin"][1] = avatarPartDef.cfg.Uin;
		t_AvatarStoreTempBuy["PartID"][1] = avatarPartDef.cfg.Part;
		t_AvatarStoreTempBuy["ModelID"][1] = avatarPartDef.cfg.ModelID;

		local skinName = GetS(avatarPartDef.cfg.Name).."("..tips..")";
		local text = GetS(9182, costName, needNum, skinName);

		AvatarStoreMsgBox(5, text, GetS(3802), -4, needNum, needNum, costId, nil, nil, 115);
		getglobal("AvatarStoreMsgboxFrame"):SetClientUserData(0, 2);
		getglobal("AvatarStoreMsgboxFrame"):SetClientString("确认购买部件" );
	else
		if costType == 2 then 	--只迷你币
			t_AvatarStoreTempBuy["Name"][1] = avatarPartDef.cfg.Name;
			t_AvatarStoreTempBuy["Uin"][1] = avatarPartDef.cfg.Uin;
			t_AvatarStoreTempBuy["PartID"][1] = avatarPartDef.cfg.Part;
			t_AvatarStoreTempBuy["ModelID"][1] = avatarPartDef.cfg.ModelID;

			local skinName = GetS(avatarPartDef.cfg.Name).."("..tips..")";
			local text = GetS(9182, costName, needNum, skinName);
			AvatarStoreMsgBox(5, text, GetS(3802), -4, needNum, needNum, costId, nil, nil, 115);
			getglobal("AvatarStoreMsgboxFrame"):SetClientUserData(0, 2);
			getglobal("AvatarStoreMsgboxFrame"):SetClientString( "确认购买部件" )
		elseif costType == 3 then 	--只道具
			local lackMiniNum = needNum - hasNum;
			local text = skinDef.BuyTips;
			local boxType = 8;
			if skinDef.BuyTipsType == 2 then
				boxType = 9;
			end
			StoreMsgBox(boxType, text, GetS(609), costId, lackMiniNum, needNum);
			getglobal("StoreMsgboxFrame"):SetClientString( "道具不足前往家园获取" );
		elseif costType == 4 then --只迷你豆

			t_AvatarStoreTempBuy["Name"][1] = avatarPartDef.cfg.Name;
			t_AvatarStoreTempBuy["Uin"][1] = avatarPartDef.cfg.Uin;
			t_AvatarStoreTempBuy["PartID"][1] = avatarPartDef.cfg.Part;
			t_AvatarStoreTempBuy["ModelID"][1] = avatarPartDef.cfg.ModelID;

			local skinName = GetS(avatarPartDef.cfg.Name).."("..tips..")";
			local text = GetS(9182, costName, needNum, skinName);
			AvatarStoreMsgBox(5, text, GetS(3802), -4, needNum, needNum, costId, nil, nil, 115);
			getglobal("AvatarStoreMsgboxFrame"):SetClientUserData(0, 2);
			getglobal("AvatarStoreMsgboxFrame"):SetClientString( "确认购买部件" );
		end
	end
end

function AvatarPartListItemTemplateDeleteBtn_OnClick()
	if getglobal("AvatarSaveFrame"):IsShown() then
		local id = this:GetParentFrame():GetClientID();
		local parentID = this:GetParentFrame():GetParentFrame():GetClientID();

		local modelID = t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[parentID].partInfoList[id].ModelID
		local partID = GetAvatarPartID(modelID);
		
		SetShieldPart(0, partID, modelID);
		UpdateTempSeatUiInfo();
		getglobal("AvatarSaveFrame"):Hide();

		NewStoreFrameSaveAvatarSkinBtn_OnClick();
	elseif getglobal("AvatarWishListFrame"):IsShown() then

		local id = this:GetParentFrame():GetClientID();
		local modelID = t_AvatarStoreWishListSeat.partList[id].ModelID

		WishDelPart(modelID);
		if t_AvatarStoreWishListSeat.usedSeatNum <= 0 then
			ShowGameTips(GetS(9280), 3);
			getglobal("AvatarWishListFrame"):Hide();
		else	
			AvatarWishListFrame_OnShow()
		end
	end
end

function AvatarPartSkin_UpdateCastBtn(btnUI, skinDef)
	local cost = skinDef.cfg.Num;
	local skinTime = 0;
	if skinDef and skinDef.skin and skinDef.skin.ExpireTime then
		skinTime = skinDef.skin.ExpireTime
	end

	local btn = getglobal(btnUI);
	local icon = getglobal(btnUI .. "Icon");
	local costRich = getglobal(btnUI .. "Cost");
	local costType = skinDef.cfg.CostType
	if PartIsExpire(skinTime) then
		icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
		icon:SetTexUV("jyzw_icon_minibi");	

		if costType == 3 or costType == 5 then 	--道具，可用迷你币替换、只道具、道具，可用迷你豆替换

		elseif costType == 2 then		--迷你币
			icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			icon:SetTexUV("jyzw_icon_minibi");			
		elseif costType == 4 then	--迷你豆
			icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
			icon:SetTexUV("jyzw_icon_minidou");			
		end

		costRich:SetText(cost, 255, 255, 255);	
		btn:Show();
	else
		--已购买了永久
		btn:Hide();
	end
end

--试衣间Avatar更新单个格子信息:
function NewStoreFrameAvatarSkin_UpdateSignalSkinItem(item, skinDef)
    if item and skinDef and skinDef.ModelID then
    	local modelID = skinDef.ModelID
    	local partID = GetAvatarPartID(modelID)
    	local partInfo = GetAvatarPartInfo(partID, modelID)
    	if not partInfo then
    		return
    	end

        local itemUIName = item:GetName();
        local icon = getglobal(itemUIName .. "Icon");
		local path = nil;
		path = "ui/roleicons/avatar_icon1000_"..modelID..".png";
		
		--更新显示图标,  如果不是下载目录， 不要用stdio file exist
		local verifyFile = nil;
		verifyFile = "data/http/productions/1000_" .. modelID.. "/" .. modelID .. g_AvatarPartInfo_Table.Official.ServerInfo[partID].Format;
		if verifyFile and gFunc_isStdioFileExist(verifyFile) then
			icon:SetTexture(path);
		else
			icon:SetTexture("ui/roleicons/sdjm_bd07_no.png");
		end

        --更新标签
        local tagUI = itemUIName .. "Tag";
        AvatarPartSkin_UpdateTag(tagUI, partInfo);

        --使用按钮
        AvatarPartSkin_UpdateUseBtnState(itemUIName, partInfo);

        --价格标识
        AvatarPartSkin_UpdateCastBtn(itemUIName .. "CastBtn", partInfo);

        getglobal(itemUIName .. "DeleteBtn"):Hide();

        if getglobal("AvatarSaveFrame"):IsShown() then
			getglobal(itemUIName .. "Check"):Hide();

			if not partInfo.skin or (partInfo.skin and PartIsExpire(partInfo.skin.ExpireTime)) then
				getglobal(itemUIName .. "DeleteBtn"):Show();
			end	
		end
		if getglobal("AvatarWishListFrame"):IsShown() then
			getglobal(itemUIName .. "Check"):Hide();

			if not partInfo.skin or (partInfo.skin and PartIsExpire(partInfo.skin.ExpireTime)) then
				getglobal(itemUIName .. "DeleteBtn"):Show();
			end	
		end
    end
end

function AvatarCustomizationFrameClothingDeployMoreBtn_OnClick( ... )
	getglobal("AvatarCustomizationFrame"):Hide();
	IsResetTempSeta = true;
	NewStoreFrameSkinTabBtn_OnClick(3);
end

function ShowNewAvatarCustomizationFrame()
	g_AvatarPartTypeGropVar.ShowView = 2;

	if getglobal("AvatarCustomizationFrame"):IsShown() then
		getglobal("AvatarCustomizationFrame"):Hide();
	else
		getglobal("NewStoreFrame"):Hide();
		getglobal("AvatarCustomizationFrame"):Show();
		
		local avatarName = "AvatarCustomizationFrameModelViewRoleView";

		local skinView1 = getglobal(avatarName);
		skinView1:setCameraWidthFov(30);
		skinView1:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	
		--找到对应seatid
		var_dump(g_ShowAvatarSeat_Table.seatInfo);
		local seatid = SeatInfoControl:GetExamineSeatID();
		local seatType = SeatInfoControl:GetSeatType(seatid);

		local seatInfo = nil;
		-- 98  定制界面用模型id
		local avatarBody = UIActorBodyManager:getAvatarBody(98, false);

		if seatType == 1 then
			seatInfo = SeatInfoControl:GetAvatarSeatCon():GetSeatDef(seatid);
			avatarBody:setBodyType(3);
			SetDefaultAvatarModel(avatarBody);
		elseif seatType == 2 then
			seatInfo = SeatInfoControl:GetARSeatCon():GetSeatDef(seatid);
			avatarBody:setBodyType(4);
			if seatInfo.texture and gFunc_isStdioFileExist(seatInfo.texture) then
				avatarBody:hideAvatarPartModel(1);
				avatarBody:hideAvatarPartModel(4);
				avatarBody:hideAvatarPartModel(6);
				UIActorBodyManager:resetAcotorTexture(seatInfo.seatid, seatInfo.texture);
			else
				SetDefaultAvatarModel(avatarBody);
			end
		end
		
		for k, v in pairs(seatInfo.skin) do
			if v and v.skin then
				if v.cfg.ModelID <= 5 or (v.skin.ExpireTime and not PartIsExpire(v.skin.ExpireTime)) then
					if k == 2 then
						avatarBody:exchangePartFace(v.cfg.ModelID, v.cfg.Part, true);
					else
						avatarBody:addAvatarPartModel(v.cfg.ModelID, v.cfg.Part);
					end

					if v.skin.Data and v.skin.Data.DyeInfo and #v.skin.Data.DyeInfo > 0 then
						for j = 1, #v.skin.Data.DyeInfo do
							local blockInfo = v.skin.Data.DyeInfo[j];
							if #v.skin.Data.DyeInfo[j] == 4 then
								avatarBody:alterAvatarPartColor(v.skin.Data.DyeInfo[j][2], 
															v.skin.Data.DyeInfo[j][3],
															v.skin.Data.DyeInfo[j][4],
															v.cfg.Part,
															v.cfg.ModelID,
															v.skin.Data.DyeInfo[j][1]);
							end
						end
					end
				end
			end
		end
		
		avatarBody:attachUIModelView(skinView1, 0, false);
		getglobal("AvatarCustomizationFrameColourModelScaleBar"):SetValue((seatInfo.scale - 0.9) * 10 * 50 )
		getglobal("AvatarCustomizationFrameColourCreatNameNameEdit"):SetText(seatInfo.name);
		getglobal("AvatarCustomizationFrameColourCreatNameNameEdit"):SetTextColor(255, 250, 220);
		avatarBody:setScale(seatInfo.scale);
	end
end

function AvatarCustomizationFrame_OnShow()
	g_AvatarCustomizationFrameVar.LeftBtnIndex = 1;
	--0. 如果是在游戏中打开
	if ClientCurGame:isInGame() then
		HideAllFrame("AvatarCustomizationFrame", false);
		if not getglobal("AvatarCustomizationFrame"):IsReshow() then
		  ClientCurGame:setOperateUI(true);
		end	
	end
	
	--如果是从解锁材质包跳转过来
	if getglobal("MaterialInfoFrame"):IsShown() then
		getglobal("MaterialInfoFrame"):Hide();
	end

	if getglobal("StoreFrameStash"):IsShown() then
		LoadStashPropList();
		UpdateStashProp();
	end
	
	--迷你币,迷你豆
	getglobal("AvatarCustomizationFrameTopMyMiniBeanFont"):SetText(AccountManager:getAccountData():getMiniBean());
	getglobal("AvatarCustomizationFrameTopMyMiniCoinFont"):SetText(AccountManager:getAccountData():getMiniCoin());

	--左侧导航按钮布局
	AvatarCustomizationFramLeftBtn_Layout();
end

function AvatarCustomizationFrame_OnHide()
	--释放资源
	UIActorBodyManager:releaseAvatarBody(98);
	
	if not getglobal("AvatarCustomizationFrame"):IsRehide() then
	   if ClientCurGame:isInGame() then
		  ClientCurGame:setOperateUI(false);
	   end
	end	
	
	CustomizationSeatInfo = nil;
	CustomizationSeatInfo = {};
	--[[
	if ClientCurGame:isInGame() then
		ShowMainFrame();
		ClientCurGame:setOperateUI(false);
	else
		if 0 ~= g_EnterStoreFromWhere then
			if g_EnterStoreFromWhere == 1 then
				--返回到:LobbyFrame.
				getglobal("LobbyFrame"):Show();
			else

			end

			g_EnterStoreFromWhere = 0;
		end
	end]]
end

--左侧按钮布局
function AvatarCustomizationFramLeftBtn_Layout()
	if g_AvatarCustomizationFrameVar.IsFirstShow then
		g_AvatarCustomizationFrameVar.IsFirstShow = false;
		
		local leftFrame = "AvatarCustomizationFrameLeftFrame";
		local y = g_AvatarCustomizationFrameVar.offsetTop;
		for i = 1, #(g_AvatarCustomizationFrameVar.leftBtns) do
			local btnName = leftFrame .. "Btn" .. i;
			if not HasUIFrame(btnName) then
				break;
			end
			local btnObj = getglobal(btnName);
			btnObj:SetPoint("top", leftFrame, "top", 0, y);
			
			local nameObj = getglobal(btnName .. "Name");
			local nameText = GetS(g_AvatarCustomizationFrameVar.leftBtns[i].nameID);
			nameObj:SetText(nameText);

			if g_AvatarCustomizationFrameVar.leftBtns[i].bHide then
				btnObj:Hide();
			else
				btnObj:Show();
				y = y + g_AvatarCustomizationFrameVar.offsetY + g_AvatarCustomizationFrameVar.btnH;
			end
		end
	end
	
	for i = 1, #(g_AvatarCustomizationFrameVar.leftBtns) do
		if g_AvatarCustomizationFrameVar.LeftBtnIndex == g_AvatarCustomizationFrameVar.leftBtns[i].index then
			AvatarCustomizationFrameLeftBtnState(g_AvatarCustomizationFrameVar.LeftBtnIndex);
		end
	end
end

--Avatar定制界面左侧导航按钮点击
function AvatarCustomizationFrameLeftBtnTemplate_OnClick()
	local id = this:GetClientID();

	if id == g_AvatarCustomizationFrameVar.LeftBtnIndex then
		return;
	end

	g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex = 0;
	getglobal("AvatarCustomizationFrameColourModulationBtn"):Hide();
	if id == 2 then
		g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex = 0;
		AvatarCustomColourPartType_GropBtnLayout();
	end

	AvatarCustomizationFrameLeftBtnState(id)
end

--Avatar定制界面左侧导航按钮状态
function AvatarCustomizationFrameLeftBtnState(id)
	if not getglobal("AvatarCustomizationFrame"):IsShown() then
		getglobal("AvatarCustomizationFrame"):Show();
	end
	
	for i = 1, #(g_AvatarCustomizationFrameVar.leftBtns) do
		local btnName = "AvatarCustomizationFrameLeftFrameBtn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end
		
		local name = getglobal(btnName .. "Name");
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");
		local icon = getglobal(btnName .. "Icon");
		local childPage = getglobal(g_AvatarCustomizationFrameVar.leftBtns[i].page);
		if id == i then
			g_AvatarCustomizationFrameVar.LeftBtnIndex = id;
			
			normal:Hide();
			checked:Show();
			name:SetTextColor(141, 90, 51);
			icon:SetTexUV(g_AvatarCustomizationFrameVar.leftBtns[i].checkIcon);
				
			childPage:Show();
		else
			normal:Show();
			checked:Hide();
			name:SetTextColor(255, 250, 220);
			icon:SetTexUV(g_AvatarCustomizationFrameVar.leftBtns[i].normalIcon);
			
			childPage:Hide();
		end
	end

	local skinView1 = getglobal("AvatarCustomizationFrameModelViewRoleView");
	if id == 1 or id == 3 or id == 2 then
		skinView1:setActorPosition(-140, 0, -220);
	else
		skinView1:setActorPosition(0, 0, -320);
	end
end

function SingleAvatarPartShow_Update(item, skinDef)
	if item and skinDef then
		local itemUIName = item:GetName();
		local icon = getglobal(itemUIName .. "Icon");

		-- --1. 头像
		-- icon:SetTexture("ui/roleicons/"..skinDef.Head..".png");

		-- --2. 标签
		-- local tagUI = itemUIName .. "Tag";
		-- NewStoreFrameSkin_UpdateTag(tagUI, skinDef);

		-- --3. 使用按钮
		-- NewStoreFrameSkin_UpdateUseBtnState(itemUIName, skinDef);

		-- --4. 价格标识
		-- NewSkinInfo_UpdateCastBtn(itemUIName .. "CastBtn", skinDef);
	end
end

function CustomizationAvatarPartGrop_Layout()
	local y = 0;
	local x = 0;
	local width = 150;
	local hight = 180;
	local totalY = 30;
	local topOffset = 30;
	local leftOffset = 30;
	local page2UIName = "AvatarCustomizationFrameClothingDeployPage2"
	local planeUIName = page2UIName .. "Plane";
	local planeObj = getglobal(planeUIName);
	local partInfoList = m_AvatarPartUITable.GropTable[g_AvatarPartTypeGropVar.CustomizationRightBtnIndex].TagGrop[1].PartUIList;

	for i = 1, 27 do
		local partGridUIName = page2UIName .. "Part" ..i;
		if not HasUIFrame(partGridUIName) then
			break;
		end
		getglobal(partGridUIName):Hide();
	end

	local partTab = {}
	for i = 1, #partInfoList do
		if not g_AvatarPartInfo_Table.Official.DefaultInfo[partInfoList[i].ModelID].IsNewest then
			table.insert(partTab, partInfoList[i].ModelID)
		end
	end
	
	UpdatePartServerInfo(partTab);

	local j = 1;
	for i = 1, #partInfoList do
		local modelID = partInfoList[i].ModelID
		local partId = GetAvatarPartID(modelID)
		local partInfo = GetServerAvatarPartInfo(partId, modelID)
		if partInfo and partInfo.skin and not PartIsExpire(partInfo.skin.ExpireTime) then
			local partGridUIName = page2UIName .. "Part" ..i;
			if not HasUIFrame(partGridUIName) then
				break;
			end

			local partGridObj = getglobal(partGridUIName);
			partGridObj:Show();
			x = ((j - 1) % 2) * width + leftOffset;
			y = (math.floor((j - 1) / 2)) * hight + topOffset;
			partGridObj:SetPoint("topleft", planeUIName, "topleft", x, y);
			--更新单个格子信息
			ResetUIID(i);
			m_AvatarPartUITable.GropTable[m_AtUITypeID()].TagGrop[1].PartUIList[i]["UIID"] = i
			NewStoreFrameAvatarSkin_UpdateSignalSkinItem(partGridObj, partInfoList[i]);
			j = j + 1;
		end
	end	
	totalY = totalY + y + hight;

	local planeWidth = 320;
	local boxHight = getglobal(page2UIName):GetRealHeight();
	if totalY < boxHight then totalY = boxHight end;
	planeObj:SetSize(planeWidth, totalY);

end

--定制界面服装配置
function AvatarClothingDeploy_OnShow()
	--Avatar 部件类型按钮
	AvatarPartTypeGrop_Layout();
	
	--Avatar部件列表按钮
	CustomizationAvatarPartGrop_Layout();
end

function AvatarCustomizationSliderTemplateLeftBtn_OnClick()
	local value = getglobal(this:GetParent() .. "Bar"):GetValue();
	local ratio = 50;
	
	value = value - ratio;
	getglobal(this:GetParent().."Bar"):SetValue(value);
end

function AvatarCustomizationSliderTemplateRightBtn_OnClick()
	local value = getglobal(this:GetParent() .. "Bar"):GetValue();
	local ratio = 50;
	value = value + ratio;
	getglobal(this:GetParent().."Bar"):SetValue(value);
end

function AvatarCustomizationSliderTemplateBar_OnValueChanged()
    local value = this:GetValue();
    local width = math.floor(310*(value/100))

    getglobal(this:GetName().."Pro"):ChangeTexUVWidth(width);
    getglobal(this:GetName().."Pro"):SetWidth(width);

    local valFont = getglobal(this:GetParent().."Val");
    local desc = getglobal(this:GetParent().."Desc");

    local multiple = 0.9 +  string.format("%.1f", value / 50) * 0.1;

	if multiple < 0.9 then
  		multiple = 0.9;
  	end

  	if multiple > 1.1 then
  		multiple = 1.1;
  	end

    if 0.9 <= multiple and multiple < 1.0 then
		desc:SetText(GetS(9189));
	elseif 1.0 == multiple then
		desc:SetText(GetS(9190));
  	elseif 1.0 < multiple and multiple <= 1.1 then
		desc:SetText(GetS(9191));
  	end

  	valFont:SetText(multiple .. GetS(6279));
    local body = getglobal("AvatarCustomizationFrameModelViewRoleView"):getActorbody();
	if body then
		body:setScale(multiple);
	end
end

function AvatarCustomizationFrameCloseBtn_OnClick()
	g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex = 0;
	g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex = 0;
	
	AvatarCustomColourPartTypeBtnState(0);
	AvatarCustomColourBlockBtnState(0);

	-- local colourBlock = getglobal("AvatarCustomizationFrameColourPage3");
	-- colourBlock:Hide();

	local extractBtn = getglobal("AvatarCustomizationFrameColourExtractBtn");
	extractBtn:Hide();
	local modulationBtn = getglobal("AvatarCustomizationFrameColourModulationBtn");
	modulationBtn:Hide();
	getglobal("AvatarCustomizationFrameModelViewExtractView"):Hide();

	getglobal("AvatarCustomizationFrame"):Hide();

	NewStoreFrameSkin_OpenMySkin(2);
end

--avatar 定制 服装配置 部件类型按钮布局
function AvatarPartTypeGrop_Layout()	
	local rightFrame = "AvatarCustomizationFrameClothingDeployPage1"
	local y = g_AvatarPartTypeGropVar.offsetTop;
	
	for i = 1, #(g_AvatarPartTypeGropVar.rightBtns) do
		local btnName = rightFrame .. "Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end
		
		local btnObj = getglobal(btnName);
		btnObj:SetPoint("top", rightFrame .. "Plane", "top", 0, y);
		local nameObj = getglobal(btnName .. "Name");
		local nameText = GetS(g_AvatarPartTypeGropVar.rightBtns[i].nameID);
		nameObj:SetText(nameText);
		
		if g_AvatarPartTypeGropVar.rightBtns[i].bHide or i == 1 then
			btnObj:Hide();
		else
			btnObj:Show();
			y = y + g_AvatarPartTypeGropVar.offsetY + g_AvatarPartTypeGropVar.btnH;
		end
	end
	
	for i = 1, #(g_AvatarPartTypeGropVar.rightBtns) do
		if g_AvatarPartTypeGropVar.CustomizationRightBtnIndex == g_AvatarPartTypeGropVar.rightBtns[i].index then
			CustomizationAvatarPartTypeBtn_State(i);
		end
	end
end

--avatar定制 服装 部件类型按钮点击
function AvatarPartTypeBtnTemplate_OnClick()
	local id = this:GetClientID();
	if g_AvatarPartTypeGropVar.ShowView == 1 then
		if id == g_AvatarPartTypeGropVar.StoreRightBtnIndex then
			return;
		end
		NewStoreFrameAvatarPartTypeBtn_State(id);
	elseif g_AvatarPartTypeGropVar.ShowView == 2 then
		if id == m_AvatarPartUITable.UpTypeID then
			return;
		end
		CustomizationAvatarPartTypeBtn_State(id);
	end
end

function ResetFrameShowState(uiName, num)
	for i = 1, num do
		local itemName = uiName .. i;
		if not HasUIFrame(itemName) then
			break;
		end

		if getglobal(itemName):IsShown() then
			getglobal(itemName):Hide();
		end
	end
end

--avatar 服装 部件类型按钮 状态
function CustomizationAvatarPartTypeBtn_State(id)
	if not getglobal("AvatarCustomizationFrame"):IsShown() then
		getglobal("AvatarCustomizationFrame"):Show();
	end
	
	for i = 1, #(g_AvatarPartTypeGropVar.rightBtns) do
		local btnName = "AvatarCustomizationFrameClothingDeployPage1Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end
		
		local name = getglobal(btnName .. "Name");
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");
		
		if id == i then
			g_AvatarPartTypeGropVar.CustomizationRightBtnIndex = id;
			m_AvatarPartUITable.UpTypeID = id;
			normal:Hide();
			checked:Show();
			name:SetTextColor(141, 90, 51);
			UpAtPartUIInfo(id);
			CustomizationAvatarPartGrop_Layout();
		else
			normal:Show();
			checked:Hide();
			name:SetTextColor(255, 250, 220);
		end
	end
end

function AvatarCustomizationFramePartListBtnTemplate_OnMouseDown()
	this:SetSize(129, 129);
end

function AvatarCustomizationFramePartListBtnTemplate_MouseDownUpdate()
	if arg1 < 0.5 then return end
	if ClientMgr:isMobile() then
		ShowAvatarTipsFrame(this:GetClientID(), this:GetParentFrame():GetClientID());
	end
end

function AvatarCustomizationFramePartListBtnTemplate_OnMouseUp()
	this:SetSize(132, 132);
	if ClientMgr:isMobile() then
		getglobal("AvatarTipsFrame"):Hide();
	end
end

function AvatarCustomizationFramePartListBtnTemplate_OnMouseEnter()
	ShowAvatarTipsFrame(this:GetClientID(), this:GetParentFrame():GetClientID())
end

function ShowAvatarTipsFrame(clientID, parentID)
	local addHeight = 0;

	local partUIList = nil;
	local modelID = UIIDGetAvatarPartModelID(clientID, m_AtUITypeID())
	local partID = GetAvatarPartID(modelID)
	if getglobal("AvatarSaveFrame"):IsShown() then
		if parentID == 1 then
			partUIList = t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[1].partInfoList
		elseif parentID == 2 then
			partUIList = t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[2].partInfoList
		else
			return
		end
		modelID = partUIList[clientID].ModelID
		partID = GetAvatarPartID(modelID)
	elseif getglobal("AvatarWishListFrame"):IsShown() then
		partUIList = t_AvatarStoreWishListSeat.partList
		modelID = partUIList[clientID].ModelID
		partID = GetAvatarPartID(modelID)
	else
		partUIList = m_AvatarPartUITable.GropTable[m_AtUITypeID()].TagGrop[1].PartUIList
		modelID = UIIDGetAvatarPartModelID(clientID, m_AtUITypeID())
		partID = GetAvatarPartID(modelID)
	end

	local avatarPartDef = GetAvatarPartInfo(partID, modelID);
	if not avatarPartDef then
		return;
	end

	getglobal("AvatarTipsFrameName"):SetText(GetS(avatarPartDef.cfg.Name));

	local  iconId = 10002; 
	local costType = avatarPartDef.cfg.CostType
	local coinDesc = avatarPartDef.cfg.Num;
	local icon = getglobal("AvatarTipsFrameCostIcon");

	icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
	icon:SetTexUV("jyzw_icon_minibi");	
	if costType == 0 then
		--免费
		coinDesc = GetS(372);
	elseif costType == 4 then
		--迷你豆
		iconId = 10000;
		icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
		icon:SetTexUV("jyzw_icon_minidou");		
	elseif costType == 2 then
		--迷你币
		iconId = 10002;
		icon:SetTextureHuiresXml("ui/mobile/texture/uitex3.xml");
		icon:SetTexUV("jyzw_icon_minibi");	
	elseif costType == 1 then
		iconId = 10000;
	end

	if iconId > 0 then
		getglobal("AvatarTipsFrameCostIcon"):Show();
		SetItemIcon(getglobal("AvatarTipsFrameCostIcon"), iconId);
	else
		getglobal("AvatarTipsFrameCostIcon"):Hide();
	end
	getglobal("AvatarTipsFrameCost"):SetText(coinDesc);
	local desc = "表格Desc字段没填";
	if avatarPartDef.cfg.Desc ~= "" then
		desc = GetS(tonumber(avatarPartDef.cfg.Desc));
	end
	--getglobal("AvatarTipsFrameDesc"):SetText(GetS(avatarPartDef.cfg.Desc));
	getglobal("AvatarTipsFrameDesc"):SetText(desc);
	addHeight  = getglobal("AvatarTipsFrameDesc"):GetTextExtentHeight(desc);

	getglobal("AvatarTipsFrameDesc"):SetHeight(addHeight+5);
	addHeight = addHeight + 10;

	getglobal("AvatarTipsFrameExperience"):SetText("");
	if avatarPartDef.skin and avatarPartDef.skin.Tag == 4 then
		local curTime = AccountManager:getSvrTime();
		local limitTime = avatarPartDef.skin.ExpireTime - curTime;
		if avatarPartDef.skin.ExpireTime > 0 and curTime < avatarPartDef.skin.ExpireTime then	
			local day = math.floor(limitTime/86400);
			local hour = math.floor((limitTime%86400)/3600);
			local minute = math.floor((limitTime%3600)/60);
			getglobal("AvatarTipsFrameExperience"):SetText(GetS(9247,day,hour,minute));
			addHeight = addHeight + 32;
		end
	end

	getglobal("AvatarTipsFrameLimit"):SetText("");
	if avatarPartDef.cfg.Tag == 1 then
		--限时
		local curTime = AccountManager:getSvrTime();
		local limitTime = avatarPartDef.cfg.EndTime - curTime;
		if avatarPartDef.cfg.BeginTime > 0 and curTime < avatarPartDef.cfg.EndTime and curTime > avatarPartDef.cfg.BeginTime then
			local day = math.floor(limitTime/86400);
			local hour = math.floor((limitTime%86400)/3600);
			local minute = math.floor((limitTime%3600)/60);
			getglobal("AvatarTipsFrameLimit"):SetText(GetS(9248,day,hour,minute));
			addHeight = addHeight + 32;
			if getglobal("AvatarTipsFrameExperience"):GetText() == "" then
				getglobal("AvatarTipsFrameLimit"):SetPoint("topleft", "AvatarTipsFrameExperience", "topleft", 0, 0);
			else
				getglobal("AvatarTipsFrameLimit"):SetPoint("topleft", "AvatarTipsFrameExperience", "topleft", 0, 32);
			end
		end
	end

	--LLDO:设置位置.
	local tipFrame = getglobal("AvatarTipsFrame");
	local leftArrow = getglobal("AvatarTipsFrameArrow");
	local rightArrow = getglobal("AvatarTipsFrameRightArrow");
	local realWidth = tipFrame:GetRealWidth();
	if realWidth < this:GetLeft() then
		tipFrame:SetPoint("topright", this:GetName(), "topleft", 0, 0);
		leftArrow:Show();
		rightArrow:Hide();
	else
		tipFrame:SetPoint("topleft", this:GetName(), "topright", 0, 0);
		leftArrow:Hide();
		rightArrow:Show();
	end

	getglobal("AvatarTipsFrame"):SetHeight(115+addHeight);
	getglobal("AvatarTipsFrame"):Show();
end

function AvatarCustomizationFramePartListBtnTemplate_OnMouseLeave()
	getglobal("AvatarTipsFrame"):Hide();
end

--单个刷新 部件 状态
function UpdateSingleAvatarPartState(modelID)
	if modelID and type(modelID) == "number" and modelID > 5 and modelID ~= 7 then
		local partId = GetAvatarPartID(modelID)
		local uiId = GetAvatarPartUIID(partId, modelID, m_AtUITypeID())
		if not uiId then
			return
		end

		if getglobal("AvatarCustomizationFrame"):IsShown() then
			UIobj = getglobal("AvatarCustomizationFrameClothingDeployPage2Part" .. uiId);
		else
			UIobj = getglobal("NewStoreFrameSkinPage3PartModelGrop1Item" .. uiId);
		end

		local partUIInfo = {}
		partUIInfo["ModelID"] = modelID
		print("UpdateSingleAvatarPartState", modelID)
		NewStoreFrameAvatarSkin_UpdateSignalSkinItem(UIobj, partUIInfo);
	end
end

--avatar 部件 点击
function AvatarPartListBtnTemplate_OnClick(index)
	if getglobal("AvatarSaveFrame"):IsShown() then
		return;
	end

	if getglobal("AvatarWishListFrame"):IsShown() then
		return;
	end

	local clientID = 0;
	if index == 1 then
		clientID = this:GetParentFrame():GetClientID();
	elseif index == 2 then
		clientID = this:GetClientID();
	end

	local modelID = UIIDGetAvatarPartModelID(clientID, m_AtUITypeID());
	local partId = GetAvatarPartID(modelID)
	
	if not modelID or not partId then
		return
	end

	local modelFilePath = nil
	modelFilePath = "data/http/productions/1000_" .. modelID.. "/" .. modelID .. g_AvatarPartInfo_Table.Official.ServerInfo[partId].Format
	if not modelFilePath or not gFunc_isStdioFileExist(modelFilePath) then
		ShowGameTips(GetS(9261), 3)
		return
	end

	if g_AvatarPartTypeGropVar.ShowView == 1 then
		SetShieldPart(0, partId, modelID)
	elseif g_AvatarPartTypeGropVar.ShowView == 2 then
		local seatID = g_ShowAvatarSeat_Table.cusSeatIndex;
		print("AvatarPartListBtnTemplate_OnClick 2=>", seatID)
		SetShieldPart(seatID, partId, modelID);	
		CustomizationAvatarPartGrop_Layout()
	end
end

function AvatarCustomizationActionTpyeGrop_Layout()
	if g_AvatarActionTypeGropVar.IsTypeFirstShow then
		g_AvatarActionTypeGropVar.IsTyeFirstShow = false;
		
		local y = g_AvatarActionTypeGropVar.offsetTop;
		
		for i = 1, #(g_AvatarActionTypeGropVar.TabBtns.Type) do
			local frameName = "AvatarCustomizationFrameActionDeployPage" .. g_AvatarActionTypeGropVar.TabBtns.Type[i].page;
			local btnName = frameName .. "Btn" .. i;
			if not HasUIFrame(btnName) then
				break;
			end
			
			local btnObj = getglobal(btnName);
			btnObj:SetPoint("top", frameName, "top", 0, y);
			
			local nameObj = getglobal(btnName .. "Name");
			local nameText = g_AvatarActionTypeGropVar.TabBtns.Type[i].nameID;
			nameObj:SetText(nameText);
			
			if g_AvatarActionTypeGropVar.TabBtns.Type[i].bHide then
				btnObj:Hide();
			else
				btnObj:Show();
				y = y + g_AvatarActionTypeGropVar.offsetY + g_AvatarActionTypeGropVar.btnH;
			end
		end
	end
	
	for i = 1, #(g_AvatarActionTypeGropVar.TabBtns.Type) do
		if g_AvatarActionTypeGropVar.TypeBtnIndex == g_AvatarActionTypeGropVar.TabBtns.Type[i].index then
			AvatarCustomizationActionTypeBtnState(i);
		end
	end
end

function AvatarCustomizationActionGrop_Layout()
	if g_AvatarActionTypeGropVar.IsActionFirstShow then
		g_AvatarActionTypeGropVar.IsActionFirstShow = false;
		
		local y = g_AvatarActionTypeGropVar.offsetTop;
		
		for i = 1, #(g_AvatarActionTypeGropVar.TabBtns.Action) do
			local frameName = "AvatarCustomizationFrameActionDeployPage" .. g_AvatarActionTypeGropVar.TabBtns.Action[i].page;
			local btnName = frameName .. "Btn" .. i;
			if not HasUIFrame(btnName) then
				break;
			end
			
			local btnObj = getglobal(btnName);
			btnObj:SetPoint("top", frameName, "top", 0, y);
			
			local nameObj = getglobal(btnName .. "Name");
			local nameText = g_AvatarActionTypeGropVar.TabBtns.Action[i].nameID;
			nameObj:SetText(nameText);
			
			if g_AvatarActionTypeGropVar.TabBtns.Action[i].bHide then
				btnObj:Hide();
			else
				btnObj:Show();
				y = y + g_AvatarActionTypeGropVar.offsetY + g_AvatarActionTypeGropVar.btnH;
			end
		end
	end
	
	for i = 1, #(g_AvatarActionTypeGropVar.TabBtns.Action) do
		if g_AvatarActionTypeGropVar.ActionBtnIndex == g_AvatarActionTypeGropVar.TabBtns.Action[i].index then
			AvatarCustomizationActionBtnState(i);
		end
	end
end

--定制 动作类型 按钮状态
function AvatarCustomizationActionTypeBtnState(id)
	if not getglobal("AvatarCustomizationFrame"):IsShown() then
		getglobal("AvatarCustomizationFrame"):Show();
	end
	
	for i = 1, #(g_AvatarActionTypeGropVar.TabBtns.Type) do
		local btnName = "AvatarCustomizationFrameActionDeployPage" .. g_AvatarActionTypeGropVar.TabBtns.Type[i].page .. "Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end
		
		local name = getglobal(btnName .. "Name");
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");
			
		if id == i then
			g_AvatarActionTypeGropVar.TypeBtnIndex = id;
			normal:Hide();
			checked:Show();
			name:SetTextColor(141, 90, 51);

			local player = UIActorBodyManager:getAvatarBody(g_ShowAvatarSeat_Table.cusSeatIndex, false);
			player:addAvatarPlay(g_AvatarActionTypeGropVar.TabBtns.PlayID[g_AvatarActionTypeGropVar.TypeBtnIndex][g_AvatarActionTypeGropVar.ActionBtnIndex]);

		else
			normal:Show();
			checked:Hide();
			name:SetTextColor(255, 250, 220);
		end
	end
end

--定制 动作 按钮状态
function AvatarCustomizationActionBtnState(id)
	if not getglobal("AvatarCustomizationFrame"):IsShown() then
		getglobal("AvatarCustomizationFrame"):Show();
	end
	
	for i = 1, #(g_AvatarActionTypeGropVar.TabBtns.Action) do
		local btnName = "AvatarCustomizationFrameActionDeployPage" .. g_AvatarActionTypeGropVar.TabBtns.Action[i].page .. "Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end
		local name = getglobal(btnName .. "Name");
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");

		if id == i then
			g_AvatarActionTypeGropVar.ActionBtnIndex = id;
			normal:Show();
			checked:Hide();
			name:SetTextColor(255, 250, 220);
			local player = UIActorBodyManager:getAvatarBody(g_ShowAvatarSeat_Table.cusSeatIndex, false);
			player:setBodyType(3);
			player:addAvatarPlay(g_AvatarActionTypeGropVar.TabBtns.PlayID[g_AvatarActionTypeGropVar.TypeBtnIndex][g_AvatarActionTypeGropVar.ActionBtnIndex]);
		else
			normal:Hide();
			checked:Show();
			name:SetTextColor(141, 90, 51);
		end
	end
end

--avatar 定制 动作类型
function AvatarCustomizationActionTypeDeploy_OnShow()
	--动作类型按钮 布局
	AvatarCustomizationActionTpyeGrop_Layout();
	--动作按钮 布局
	AvatarCustomizationActionGrop_Layout();
end

--avatar 定制 动作类型 点击
function AvatarCustomizationActionTpyeBtnTemplate_OnClick()
	local id = this:GetClientID();
	if id == g_AvatarActionTypeGropVar.TypeBtnIndex then
		return;
	end
	
	AvatarCustomizationActionTypeBtnState(id);	
end

--avatar 定制 动作 点击
function AvatarCustomizationActionBtnTemplate_OnClick()
	local id = this:GetClientID();
	if id == g_AvatarActionTypeGropVar.ActionBtnIndex then
		return;
	end
	AvatarCustomizationActionBtnState(id);
end

function AvatarCustomizationFrameCreatNameEdit_OnTabPressed()
	SetCurEditBox("AvatarCustomizationFrameCreatNameNameEdit");
end

function NewAvatarInfoRotateView_OnMouseDown()
	InitModelViewAngle = getglobal("NewStoreFrameSkinPage3ModelViewRole"):getRotateAngle();
end

function NewAvatarInfoRotateView_OnMouseMove()
	local posX = getglobal("NewStoreFrameSkinPage3ModelViewRole"):getActorPosX();
	local posY = getglobal("NewStoreFrameSkinPage3ModelViewRole"):getActorPosY();

	if arg1 > posX-170 and arg1 < posX+170 and arg2 > posY-410 and arg2 < posY+30 then
		local angle = (arg1 - arg3)*1;

		if angle > 360 then
			angle = angle - 360;
		end
		if angle < -360 then
			angle = angle + 360;
		end

		angle = angle + InitModelViewAngle;	
		getglobal("NewStoreFrameSkinPage3ModelViewRole"):setRotateAngle(angle);
	end
end

local ModelAngle
function AvatarCustomizationRotateView_OnMouseDown()
	InitModelViewAngle = getglobal("AvatarCustomizationFrameModelViewRoleView"):getRotateAngle();
	ModelAngle = getglobal("AvatarCustomizationFrameModelViewRoleView"):getModelAngle();
end

function AvatarCustomizationExtractView_OnMouseDown()
	local colour = UIActorBodyManager:getScreenColor(arg3, arg4);
	local partID = g_AvatarDyeTypeGropVar.PartTypBtns.Grop[g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex].partID;
	local modelID = g_ShowAvatarSeat_Table.seatInfo[g_ShowAvatarSeat_Table.cusSeatIndex].seatDef.skin[partID].cfg.ModelID;
	local blockID = g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex].rgba[1];
	local avatarBody = UIActorBodyManager:getAvatarBody(98,false);
	
	avatarBody:alterAvatarPartColor(colour, partID, modelID, blockID);
end

function AvatarCustomizationExtractView_OnMouseMove()
	local colour = UIActorBodyManager:getScreenColor(arg3, arg4);

	local partID = g_AvatarDyeTypeGropVar.PartTypBtns.Grop[g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex].partID;
	local modelID = g_ShowAvatarSeat_Table.seatInfo[g_ShowAvatarSeat_Table.cusSeatIndex].seatDef.skin[partID].cfg.ModelID;
	local blockID = g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex].rgba[1];
	local avatarBody = UIActorBodyManager:getAvatarBody(98,false);
	
	avatarBody:alterAvatarPartColor(colour, partID, modelID, blockID);
end

function AvatarCustomizationRotateView_OnMouseMove()
	local posX = getglobal("AvatarCustomizationFrameModelViewRoleView"):getActorPosX();
	local posY = getglobal("AvatarCustomizationFrameModelViewRoleView"):getActorPosY();

	if arg1 > posX-170 and arg1 < posX+170 and arg2 > posY-410 and arg2 < posY+30 then
		local angle = (arg1 - arg3)*1;

		if angle > 360 then
			angle = angle - 360;
		end
		if angle < -360 then
			angle = angle + 360;
		end

		angle = angle + InitModelViewAngle;	
		getglobal("AvatarCustomizationFrameModelViewRoleView"):setRotateAngle(angle);
	end
end

--上色界面 
function AvatarDyeFrame_OnShow()
	AvatarCustomColourFunction_GropBtnLayout();
	AvatarCustomColourPartType_GropBtnLayout();
end

function AvatarCustomColourFunction_GropBtnLayout()
	if g_AvatarDyeTypeGropVar.FunctionBtns.IsFirstShow then
		g_AvatarDyeTypeGropVar.FunctionBtns.IsFirstShow = false;

		local y = g_AvatarDyeTypeGropVar.offsetTop;
		for i = 1, #g_AvatarDyeTypeGropVar.FunctionBtns.Grop do
			local btnName = g_AvatarDyeTypeGropVar.FunctionBtns.PageUIName .. "Btn" .. i;
			if not HasUIFrame(btnName) then
				break;
			end
			
			local btnObj = getglobal(btnName);
			if g_AvatarDyeTypeGropVar.FunctionBtns.Grop[i].bHide then
				btnObj:Hide();
			else
				btnObj:SetPoint("top", g_AvatarDyeTypeGropVar.FunctionBtns.PageUIName .. "Plane", "top", 0, y);
				local nameObj = getglobal(btnName .. "Name");
				local nameText = GetS(g_AvatarDyeTypeGropVar.FunctionBtns.Grop[i].nameID);
				nameObj:SetText(nameText);
				btnObj:Show();
				y = y + g_AvatarDyeTypeGropVar.offsetY + g_AvatarDyeTypeGropVar.btnH;
			end
		end
	end

	for i = 1, #g_AvatarDyeTypeGropVar.FunctionBtns.Grop do
		AvatarCustomColourFunctionBtnState();
	end
end

function AvatarCustomColourFunctionBtnState()
	if not getglobal("AvatarCustomizationFrame"):IsShown() then
		getglobal("AvatarCustomizationFrame"):Show();
	end

	for i = 1, #g_AvatarDyeTypeGropVar.FunctionBtns.Grop do
		local btnName = g_AvatarDyeTypeGropVar.FunctionBtns.PageUIName .. "Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end

		local name = getglobal(btnName .. "Name");
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");

		if g_AvatarDyeTypeGropVar.FunctionBtns.FunctionBtnIndex == i then
			normal:Show();
			checked:Hide();
			name:SetTextColor(141, 90, 51);
		else
			normal:Hide();
			checked:Show();
			name:SetTextColor(255, 250, 220);
		end
	end
end

--上色界面 部件类型 
function AvatarCustomColourPartType_GropBtnLayout()
	local y = g_AvatarDyeTypeGropVar.offsetTop;
	local seatInfo = GetCustomSeatInfo();

	for i = 1, #g_AvatarDyeTypeGropVar.PartTypBtns.Grop do
		local btnName = g_AvatarDyeTypeGropVar.PartTypBtns.PageUIName .. "Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end
		
		local btnObj = getglobal(btnName);
		local IsOwn = IsSeatPartOwn(seatInfo, g_AvatarDyeTypeGropVar.PartTypBtns.Grop[i].partID);
		
		if g_AvatarDyeTypeGropVar.PartTypBtns.Grop[i].bHide or not IsOwn then
			btnObj:Hide();
		else
			if g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex == 0 then
				g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex = i;

				local partID = g_AvatarDyeTypeGropVar.PartTypBtns.Grop[i].partID;

				if not partID and partID == 0 then

				else
					local partInfo = seatInfo.skin[partID];
					if not partInfo or not partInfo.cfg then
						ShowGameTips(GetS(9270), 3);
						return;
					end

					if partInfo and partInfo.cfg and partInfo.cfg.RGBA and #partInfo.cfg.RGBA > 0 then
						local tab = loadstring("return " .. partInfo.cfg.RGBA)();
						for k , v in pairs(tab) do
							if v and #v == 4 then
								g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[k].bHide = false;
								g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[k].rgba = v;
							else
								g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[k].bHide = true;
								g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[k].rgba = nil;
								g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[k].rgba = {};
							end
						end
					end
				end
			end

			btnObj:SetPoint("top", g_AvatarDyeTypeGropVar.PartTypBtns.PageUIName .. "Plane", "top", 0, y);
			local nameObj = getglobal(btnName .. "Name");
			local nameText = GetS(g_AvatarDyeTypeGropVar.PartTypBtns.Grop[i].nameID);
			nameObj:SetText(nameText);
			btnObj:Show();
			y = y + g_AvatarDyeTypeGropVar.offsetY + g_AvatarDyeTypeGropVar.btnH;
		end
	end

	for i = 1, #g_AvatarDyeTypeGropVar.PartTypBtns.Grop do 
		if g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex == i then
			AvatarCustomColourPartTypeBtnState(i);
		end
	end
end

--检测是否包含部件
function IsSeatPartOwn(seatInfo, partID)
	if partID <= 0 or partID > 10 then
		return false;
	end

	if seatInfo and seatInfo.skin and seatInfo.skin[partID] then
		if seatInfo.skin[partID].cfg.ModelID and seatInfo.skin[partID].cfg.ModelID <= 5 then
			return true;
		end

		if seatInfo.skin[partID].skin and seatInfo.skin[partID].skin.ExpireTime and not PartIsExpire(seatInfo.skin[partID].skin.ExpireTime) then
			return true;
		end
	end

	return false;
end

function GetCustomSeatInfo()
	local seatid = SeatInfoControl:GetExamineSeatID();
	local seatType = SeatInfoControl:GetSeatType(seatid);

	local seatInfo = nil;
	if seatType == 1 then
		seatInfo = SeatInfoControl:GetAvatarSeatCon():GetSeatDef(seatid);
	elseif seatType == 2 then
		seatInfo = SeatInfoControl:GetARSeatCon():GetSeatDef(seatid);
	end

	return seatInfo;
end

function AvatarCustomColourPartTypeBtnState(id)
	if not getglobal("AvatarCustomizationFrame"):IsShown() then
		getglobal("AvatarCustomizationFrame"):Show();
	end

	local btnName = g_AvatarDyeTypeGropVar.PartTypBtns.PageUIName .. "Btn" .. id;
	if not HasUIFrame(btnName) then
		return;
	end

	for i = 1, #g_AvatarDyeTypeGropVar.PartTypBtns.Grop do
		local btnName = g_AvatarDyeTypeGropVar.PartTypBtns.PageUIName .. "Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end

		local name = getglobal(btnName .. "Name");
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");
		if i == g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex then
			AvatarCustomColourBlock_GropBtnLayout();
			normal:Show();
			checked:Hide();
			name:SetTextColor(141, 90, 51);
		else
			normal:Hide();
			checked:Show();
			name:SetTextColor(255, 250, 220);
		end
	end
end

--获取坑位 指定 部件状态
function GetAvatarPartStatus(seatID, partID)
	if not seatID or seatID <= 0 or seatID > 20 then
		seatID = AccountManager:avatar_seat_current();
	end

	if not seatID or seatID <= 0 or seatID > 20 or not partID or partID <= 0 or partID > 10 then
		return false;
	end

	local seatDef = g_ShowAvatarSeat_Table.seatInfo[seatID].seatDef;

	if seatDef and seatDef.skin and seatDef.skin[partID] and seatDef.skin[partID].skin and seatDef.skin[partID].skin.ExpireTime and not PartIsExpire(seatDef.skin[partID].skin.ExpireTime) then
		return true;
	end

	return false;
end

--上色界面 色块按钮
function AvatarCustomColourBlock_GropBtnLayout()
	local y = g_AvatarDyeTypeGropVar.offsetTop;

	local seatSkinDef = GetCustomSeatInfo();
	local partID = g_AvatarDyeTypeGropVar.PartTypBtns.Grop[g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex].partID;
	local colourNum = 0;
	if partID and seatSkinDef.skin and seatSkinDef.skin[partID] and seatSkinDef.skin[partID].cfg and seatSkinDef.skin[partID].cfg.RGBA then
		getglobal("AvatarCustomizationFrameColourPage3"):Show();
		for i = 1, #g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop do
			local btnName = g_AvatarDyeTypeGropVar.ColourBlockBtns.PageUIName .. "Btn" .. i;
			if not HasUIFrame(btnName) then
				break;
			end

			local btnObj = getglobal(btnName);
			btnObj:Hide();

			local defColour = loadstring("return " .. seatSkinDef.skin[partID].cfg.RGBA)();
			print("AvatarCustomColourBlock_GropBtnLayout", defColour);
			if defColour and #defColour > 0 and defColour[i] then
				colourNum = colourNum + 1;
				btnObj:SetPoint("top", g_AvatarDyeTypeGropVar.ColourBlockBtns.PageUIName .. "Plane", "top", 0, y);
				btnObj:Show();
				y = y + g_AvatarDyeTypeGropVar.offsetY + g_AvatarDyeTypeGropVar.btnH;
				local nameObj = getglobal(btnName .. "Name");
				local nameText = GetS(g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[i].nameID, colourNum);
				nameObj:SetText(nameText);
				
				local changeIcon = getglobal(btnName .. "ChangeIcon");
				changeIcon:Show();
				
				local colour = {};
				if seatSkinDef.skin[partID].skin and seatSkinDef.skin[partID].skin.Data 
					and seatSkinDef.skin[partID].skin.Data.DyeInfo and #seatSkinDef.skin[partID].skin.Data.DyeInfo > 0 
					and  seatSkinDef.skin[partID].skin.Data.DyeInfo[i] and #seatSkinDef.skin[partID].skin.Data.DyeInfo[i] == 4 then
						
						local rgbColour = UIActorBodyManager:changeHSBToRGB(seatSkinDef.skin[partID].skin.Data.DyeInfo[i][2],
							seatSkinDef.skin[partID].skin.Data.DyeInfo[i][3],
							seatSkinDef.skin[partID].skin.Data.DyeInfo[i][4]);
						if not rgbColour then
							break;
						end

						local rgbColourTable = JSON:decode(rgbColour);
						colour[1] = math.floor(rgbColourTable["r"] * 255);
						colour[2] = math.floor(rgbColourTable["g"] * 255);
						colour[3] = math.floor(rgbColourTable["b"] * 255);
				else
					if defColour[i] and #defColour[i] == 4 then
						colour[1] = defColour[i][2];
						colour[2] = defColour[i][3];
						colour[3] = defColour[i][4];	
					else
						colour[1] = 255;
						colour[2] = 255;
						colour[3] = 255;
					end
				end

				g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[i].rgba[1] = defColour[i][1];
				g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[i].rgba[2] = colour[1];
				g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[i].rgba[3] = colour[2];
				g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[i].rgba[4] = colour[3];
				changeIcon:SetColor(colour[1], colour[2], colour[3]);
			end
		
		end
	else
		getglobal("AvatarCustomizationFrameColourPage3"):Hide();
	end

	for i = 1, #g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop do 
		AvatarCustomColourBlockBtnState(i);
	end
end

function AvatarCustomColourBlockBtnState(id)
	if not getglobal("AvatarCustomizationFrame"):IsShown() then
		getglobal("AvatarCustomizationFrame"):Show();
	end

	for i = 1, #g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop do
		local btnName = g_AvatarDyeTypeGropVar.ColourBlockBtns.PageUIName .. "Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end

		local name = getglobal(btnName .. "Name");
		local normal = getglobal(btnName .. "Normal");
		local checked = getglobal(btnName .. "Checked");

		if g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex == i then
			normal:Show();
			checked:Hide();
			name:SetTextColor(141, 90, 51);
		else
			normal:Hide();
			checked:Show();
			name:SetTextColor(255, 250, 220);
		end
	end
end

function AvatarCustomizationFunctionBtnTemplate_OnClick()
	local clientID = this:GetClientID();
	if clientID then
		g_AvatarDyeTypeGropVar.FunctionBtns.FunctionBtnIndex = clientID
		AvatarCustomColourFunctionBtnState();
	end
end

function AvatarCustomizationPartTypeBtnTemplate_OnClick(clientID)
	if not clientID then
		clientID = this:GetClientID();
	end

	if clientID then
		g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex = clientID;
		g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex = 0;
		for i = 1, #g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop do
			g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[i].bHide = true;
			g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[i].rgba = nil;
			g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[i].rgba = {};
		end

		AvatarCustomColourPartTypeBtnState(clientID);

		local extractBtn = getglobal("AvatarCustomizationFrameColourExtractBtn");
		extractBtn:Hide();
		local modulationBtn = getglobal("AvatarCustomizationFrameColourModulationBtn");
		modulationBtn:Hide();

		getglobal("AvatarCustomizationFrameModelViewExtractView"):Hide();
	end
end

--色块按钮
function AvatarCustomizationColorBlockBtnTemplate_OnClick()
	local clientID = this:GetClientID();
	if clientID then
		g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex = clientID;
		AvatarCustomColourBlockBtnState(clientID);

		local modulationBtn = getglobal("AvatarCustomizationFrameColourModulationBtn");
		local extractBtn = getglobal("AvatarCustomizationFrameColourExtractBtn");
		if not modulationBtn:IsShown() then
			modulationBtn:Show();
		end

		AvatarDyeFrameModulationBtn_OnClick();
	end
end

--定制界面 调试面板
function AvatarDyeFrameModulationBtn_OnClick()
	if g_AvatarDyeTypeGropVar.FunctionBtns.FunctionBtnIndex <= 0 
		or g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex <= 0 
		or g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex <= 0 then
		return;
	end

	if getglobal("AvatarModulationFrame"):IsShown() then
		getglobal("AvatarModulationFrame"):Hide();
		getglobal("AvatarCustomizationFrameColourModulationBtnCheck"):Hide();
	else
		local seatSkinDef = GetCustomSeatInfo();
		local partID = g_AvatarDyeTypeGropVar.PartTypBtns.Grop[g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex].partID;
		local blockID = g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex;
		if partID and seatSkinDef.skin[partID] and seatSkinDef.skin[partID].skin and seatSkinDef.skin[partID].skin.Data and seatSkinDef.skin[partID].skin.Data.DyeInfo and #seatSkinDef.skin[partID].skin.Data.DyeInfo > 0 then
			if seatSkinDef.skin[partID].skin.Data.DyeInfo[blockID] and #seatSkinDef.skin[partID].skin.Data.DyeInfo[blockID] == 4 then
				g_AvatarDyeTypeGropVar.HSB[1] = seatSkinDef.skin[partID].skin.Data.DyeInfo[blockID][2];
				g_AvatarDyeTypeGropVar.HSB[2] = seatSkinDef.skin[partID].skin.Data.DyeInfo[blockID][3];
				g_AvatarDyeTypeGropVar.HSB[3] = seatSkinDef.skin[partID].skin.Data.DyeInfo[blockID][4];
			else
				g_AvatarDyeTypeGropVar.HSB[1] = 0.5;
				g_AvatarDyeTypeGropVar.HSB[2] = 0.5;
				g_AvatarDyeTypeGropVar.HSB[3] = 0.5;
			end
		end

		getglobal("AvatarModulationFrameModulationPanelSaturabilityBar"):SetValue(g_AvatarDyeTypeGropVar.HSB[2] * 100);
		getglobal("AvatarModulationFrameModulationPanelLuminanceBar"):SetValue(g_AvatarDyeTypeGropVar.HSB[3] * 100);
		getglobal("AvatarModulationFrameModulationPanelHueBar"):SetValue(g_AvatarDyeTypeGropVar.HSB[1] * 100);

		getglobal("AvatarModulationFrame"):Show();
		getglobal("AvatarCustomizationFrameColourModulationBtnCheck"):Show();

		-- for i = 1, 4 do
		-- 	local historyCol = g_AvatarDyeTypeGropVar.HistoryColour.ColourName .. i .. "Bkg";
		-- 	getglobal(historyCol):SetColor(g_AvatarDyeTypeGropVar.HistoryColour.Colour[i][1], 
		-- 		g_AvatarDyeTypeGropVar.HistoryColour.Colour[i][2], 
		-- 		g_AvatarDyeTypeGropVar.HistoryColour.Colour[i][3]);
		-- end
	end
end

--吸色按钮
function AvatarDyeFrameExtractBtn_OnClick()
	local extractView = getglobal("AvatarCustomizationFrameModelViewExtractView");
	
	if extractView:IsShown() then
		UIActorBodyManager:setStretchScreenState(false);
		getglobal("AvatarCustomizationFrameModelViewExtractView"):Hide();
		getglobal("AvatarCustomizationFrameColourExtractBtnCheck"):Hide();
	else
		UIActorBodyManager:setStretchScreenState(true);
		getglobal("AvatarCustomizationFrameColourExtractBtnCheck"):Show();
		getglobal("AvatarCustomizationFrameModelViewExtractView"):Show();
	end
end

function AvatarModulationFrameCloseBtn_OnClick()
	g_AvatarDyeTypeGropVar.HistoryColour.IsVariable = false;
	getglobal("AvatarModulationFrame"):Hide();
	getglobal("AvatarCustomizationFrameColourModulationBtnCheck"):Hide();
end

--染色 设置 HSB
function  SetAvatarPartDyeInfo(seatID, partID, blockID, H, S, B)
	--local seatInfo = GetCustomSeatInfo();
	local seatInfo = CustomizationSeatInfo;
	if seatInfo.skin[partID] and seatInfo.skin[partID].cfg and seatInfo.skin[partID].cfg.ModelID <= 5 then
		seatInfo.skin[partID].skin = {};
	end

	local skinInfo = seatInfo.skin[partID].skin
	local dyeInfo = nil;
	local colourInfo = {};

	if skinInfo.Data and skinInfo.Data.DyeInfo and #skinInfo.Data.DyeInfo > 0 then
		dyeInfo = skinInfo.Data.DyeInfo;
	else 
		dyeInfo = {};
		if not skinInfo.Data or type(skinInfo.Data) ~= "table" then
			seatInfo.skin[partID].skin.Data = {};
		end

		seatInfo.skin[partID].skin.Data.DyeInfo = dyeInfo;
	end

	local id = 0;
	for i = 1, #dyeInfo do
		if dyeInfo[i] and #dyeInfo[i] == 4 and dyeInfo[i][1] == blockID then
			id = i;
		end
	end

	colourInfo[1] = blockID;
	colourInfo[2] = H;
	colourInfo[3] = S;
	colourInfo[4] = B;

	if id == 0 then
		table.insert(seatInfo.skin[partID].skin.Data.DyeInfo, colourInfo);
	elseif id > 0 and id < 4 then
		seatInfo.skin[partID].skin.Data.DyeInfo[id] = colourInfo;
	end
end

--色相滑动条
function AvatarCustomizationHueSliderBar_OnValueChanged()
	if g_AvatarDyeTypeGropVar.ColourBlockBtns.IsChangeColor == false then
		return;
	end
	local value = this:GetValue();
	local width = math.floor(328*(value/100));

	g_AvatarDyeTypeGropVar.HSB[1] = value / 100;
	
	local partID = g_AvatarDyeTypeGropVar.PartTypBtns.Grop[g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex].partID;
	if partID and partID > 0 and g_ShowAvatarSeat_Table.cusSeatIndex and g_ShowAvatarSeat_Table.cusSeatIndex > 0 then
		local modelID = GetCustomSeatInfo().skin[partID].cfg.ModelID;
		local blockID = g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex].rgba[1];
	
		local avatarBody = UIActorBodyManager:getAvatarBody(98,false);
		avatarBody:alterAvatarPartColor(g_AvatarDyeTypeGropVar.HSB[1], g_AvatarDyeTypeGropVar.HSB[2], g_AvatarDyeTypeGropVar.HSB[3], 
			partID, modelID, blockID);

		SetAvatarPartDyeInfo(g_ShowAvatarSeat_Table.cusSeatIndex, partID, blockID, g_AvatarDyeTypeGropVar.HSB[1], g_AvatarDyeTypeGropVar.HSB[2], g_AvatarDyeTypeGropVar.HSB[3]);
	end

	local colourFrame = getglobal("AvatarDyeColourFrame");
	colourFrame:SetPoint("bottom", "AvatarModulationFrameModulationPanelHueBarThumbTexture", "top", -10, -19);
	
	-- if g_AvatarDyeTypeGropVar.HistoryColour.IsVariable then
	-- 	getglobal("AvatarDyeColourFrameAlter"):Show();
	-- 	local rgbColour = UIActorBodyManager:changeHSBToRGB(g_AvatarDyeTypeGropVar.HSB[1], g_AvatarDyeTypeGropVar.HSB[2], g_AvatarDyeTypeGropVar.HSB[3]);
	-- 	if not rgbColour then
	-- 		return;
	-- 	end

	-- 	local rgbColourTable = JSON:decode(rgbColour);
	-- 	getglobal("AvatarDyeColourFrameAlter"):SetColor(math.floor(rgbColourTable["r"] * 255), math.floor(rgbColourTable["g"] * 255), math.floor(rgbColourTable["b"] * 255));
		
	-- 	if g_AvatarDyeTypeGropVar.HistoryColour.SliderIndex ~= 1 then
	-- 		g_AvatarDyeTypeGropVar.HistoryColour.SliderIndex = 1;

	-- 		g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex = g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex + 1;

	-- 		if g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex > 4 or g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex < 1 then
	-- 			g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex = 1;
	-- 		end
	-- 	end

	-- 	local colourIndex = g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex;
	-- 	g_AvatarDyeTypeGropVar.HistoryColour.Colour[colourIndex][1] = math.floor(rgbColourTable["r"] * 255);
	-- 	g_AvatarDyeTypeGropVar.HistoryColour.Colour[colourIndex][2] = math.floor(rgbColourTable["g"] * 255);
	-- 	g_AvatarDyeTypeGropVar.HistoryColour.Colour[colourIndex][3] = math.floor(rgbColourTable["b"] * 255);
	-- 	print("=====================");
	-- 	local historyCol = g_AvatarDyeTypeGropVar.HistoryColour.ColourName .. g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex .. "Bkg";
	-- 	getglobal(historyCol):SetColor(math.floor(rgbColourTable["r"] * 255), math.floor(rgbColourTable["g"] * 255), math.floor(rgbColourTable["b"] * 255));
	-- end
end

function AvatarCustomizationHueSliderBar_OnMouseDown()
	g_AvatarDyeTypeGropVar.ColourBlockBtns.IsChangeColor = true;

	-- local colourFrame = getglobal("AvatarDyeColourFrame");
	-- colourFrame:Show();
	
	-- g_AvatarDyeTypeGropVar.HistoryColour.IsVariable = true;

	-- if getglobal("AvatarDyeColourFrame"):IsShown() then
	-- 	local rgba = g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex].rgba;
	-- 	getglobal("AvatarDyeColourFrameNow"):Show();
	-- 	getglobal("AvatarDyeColourFrameNow"):SetColor(rgba[2],rgba[3],rgba[4]);
	-- end
end

function AvatarCustomizationHueSliderBar_OnMouseUp()
	g_AvatarDyeTypeGropVar.ColourBlockBtns.IsChangeColor = false;
	local colourFrame = getglobal("AvatarDyeColourFrame");
	colourFrame:Hide();
end

--饱和度滑动条
function AvatarCustomizationSaturabilitySliderBar_OnValueChanged()
	if g_AvatarDyeTypeGropVar.ColourBlockBtns.IsChangeColor == false then
		return;
	end
	local value = this:GetValue();
	local width = math.floor(328*(value/100));

	g_AvatarDyeTypeGropVar.HSB[2] = value / 100; 

	local partID = g_AvatarDyeTypeGropVar.PartTypBtns.Grop[g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex].partID;
	if partID and partID > 0 and g_ShowAvatarSeat_Table.cusSeatIndex and g_ShowAvatarSeat_Table.cusSeatIndex > 0 then
		local modelID = GetCustomSeatInfo().skin[partID].cfg.ModelID;

		local blockID = g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex].rgba[1];
		
		local avatarBody = UIActorBodyManager:getAvatarBody(98,false);
		avatarBody:alterAvatarPartColor(g_AvatarDyeTypeGropVar.HSB[1], g_AvatarDyeTypeGropVar.HSB[2], g_AvatarDyeTypeGropVar.HSB[3], 
			partID, modelID, blockID);   

		SetAvatarPartDyeInfo(g_ShowAvatarSeat_Table.cusSeatIndex, partID, blockID, g_AvatarDyeTypeGropVar.HSB[1], g_AvatarDyeTypeGropVar.HSB[2], g_AvatarDyeTypeGropVar.HSB[3]);
	end

	local rgbColour = UIActorBodyManager:changeHSBToRGB(g_AvatarDyeTypeGropVar.HSB[1], g_AvatarDyeTypeGropVar.HSB[2], g_AvatarDyeTypeGropVar.HSB[3]);
	if not rgbColour then
		return;
	end

	-- if g_AvatarDyeTypeGropVar.HistoryColour.IsVariable then
	-- 	local rgbColourTable = JSON:decode(rgbColour);
	-- 	getglobal("AvatarDyeColourFrameAlter"):SetColor(math.floor(rgbColourTable["r"] * 255), math.floor(rgbColourTable["g"] * 255), math.floor(rgbColourTable["b"] * 255));
		
	-- 	if g_AvatarDyeTypeGropVar.HistoryColour.SliderIndex ~= 2 then
	-- 		g_AvatarDyeTypeGropVar.HistoryColour.SliderIndex = 2;

	-- 		g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex = g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex + 1;

	-- 		if g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex > 4 or g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex < 1 then
	-- 			g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex = 1;
	-- 		end
	-- 	end
		
	-- 	local colourIndex = g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex;
	-- 	g_AvatarDyeTypeGropVar.HistoryColour.Colour[colourIndex][1] = math.floor(rgbColourTable["r"] * 255);
	-- 	g_AvatarDyeTypeGropVar.HistoryColour.Colour[colourIndex][2] = math.floor(rgbColourTable["g"] * 255);
	-- 	g_AvatarDyeTypeGropVar.HistoryColour.Colour[colourIndex][3] = math.floor(rgbColourTable["b"] * 255);
		
	-- 	print("=====================");
	-- 	local historyCol = g_AvatarDyeTypeGropVar.HistoryColour.ColourName .. g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex .. "Bkg";
	-- 	getglobal(historyCol):SetColor(math.floor(rgbColourTable["r"] * 255), math.floor(rgbColourTable["g"] * 255), math.floor(rgbColourTable["b"] * 255));
	-- end
end

function AvatarCustomizationSaturabilitySliderBar_OnMouseDown()
	g_AvatarDyeTypeGropVar.ColourBlockBtns.IsChangeColor = true;

end

function AvatarCustomizationSaturabilitySliderBar_OnMouseUp()
	g_AvatarDyeTypeGropVar.ColourBlockBtns.IsChangeColor = false;
end
--明度滑动条
function AvatarCustomizationLuminanceSliderBar_OnValueChanged()
	if g_AvatarDyeTypeGropVar.ColourBlockBtns.IsChangeColor == false then
		return;
	end
	local value = this:GetValue();
	local width = math.floor(328*(value/100));

	g_AvatarDyeTypeGropVar.HSB[3] = value / 100;

	local partID = g_AvatarDyeTypeGropVar.PartTypBtns.Grop[g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex].partID;
	if partID and partID > 0 and g_ShowAvatarSeat_Table.cusSeatIndex and g_ShowAvatarSeat_Table.cusSeatIndex > 0 then
		local modelID = GetCustomSeatInfo().skin[partID].cfg.ModelID;
		
		local blockID = g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex].rgba[1];
		
		local avatarBody = UIActorBodyManager:getAvatarBody(98,false);
		avatarBody:alterAvatarPartColor(g_AvatarDyeTypeGropVar.HSB[1], g_AvatarDyeTypeGropVar.HSB[2], g_AvatarDyeTypeGropVar.HSB[3], 
			partID, modelID, blockID);  

		SetAvatarPartDyeInfo(g_ShowAvatarSeat_Table.cusSeatIndex, partID, blockID, g_AvatarDyeTypeGropVar.HSB[1], g_AvatarDyeTypeGropVar.HSB[2], g_AvatarDyeTypeGropVar.HSB[3]);  
	end

	local rgbColour = UIActorBodyManager:changeHSBToRGB(g_AvatarDyeTypeGropVar.HSB[1], g_AvatarDyeTypeGropVar.HSB[2], g_AvatarDyeTypeGropVar.HSB[3]);
	if not rgbColour then
		return;
	end

	-- if g_AvatarDyeTypeGropVar.HistoryColour.IsVariable then
	-- 	local rgbColourTable = JSON:decode(rgbColour);
	-- 	getglobal("AvatarDyeColourFrameAlter"):SetColor(math.floor(rgbColourTable["r"] * 255), math.floor(rgbColourTable["g"] * 255), math.floor(rgbColourTable["b"] * 255));
		
	-- 	if g_AvatarDyeTypeGropVar.HistoryColour.SliderIndex ~= 3 then
	-- 		g_AvatarDyeTypeGropVar.HistoryColour.SliderIndex = 3;

	-- 		g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex = g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex + 1;

	-- 		if g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex > 4 or g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex < 1 then
	-- 			g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex = 1;
	-- 		end
	-- 	end

	-- 	local colourIndex = g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex;
	-- 	g_AvatarDyeTypeGropVar.HistoryColour.Colour[colourIndex][1] = math.floor(rgbColourTable["r"] * 255);
	-- 	g_AvatarDyeTypeGropVar.HistoryColour.Colour[colourIndex][2] = math.floor(rgbColourTable["g"] * 255);
	-- 	g_AvatarDyeTypeGropVar.HistoryColour.Colour[colourIndex][3] = math.floor(rgbColourTable["b"] * 255);

	-- 	print("=====================");
	-- 	local historyCol = g_AvatarDyeTypeGropVar.HistoryColour.ColourName .. g_AvatarDyeTypeGropVar.HistoryColour.ColourBolckIndex .. "Bkg";
	-- 	getglobal(historyCol):SetColor(math.floor(rgbColourTable["r"] * 255), math.floor(rgbColourTable["g"] * 255), math.floor(rgbColourTable["b"] * 255));
	-- end
end

function AvatarCustomizationLuminanceSliderBar_OnMouseDown()
	g_AvatarDyeTypeGropVar.ColourBlockBtns.IsChangeColor = true;
end

function AvatarCustomizationLuminanceSliderBar_OnMouseUp()
	g_AvatarDyeTypeGropVar.ColourBlockBtns.IsChangeColor =false;
end

--历史色点击事件
function AvatarCustomizationFrameSetColorBtn_OnClick(id)
	g_AvatarDyeTypeGropVar.HistoryColour.IsVariable = false;

	local colour = g_AvatarDyeTypeGropVar.HistoryColour.Colour[id];

	getglobal("AvatarModulationFrameModulationPanelSaturabilityBar"):SetValue(colour[1] / 255 * 100);
	getglobal("AvatarModulationFrameModulationPanelLuminanceBar"):SetValue(colour[2] / 255 * 100);
	getglobal("AvatarModulationFrameModulationPanelHueBar"):SetValue(colour[3] / 255 * 100);

	-- local partID = g_AvatarDyeTypeGropVar.PartTypBtns.Grop[g_AvatarDyeTypeGropVar.PartTypBtns.PartTypeBtnIndex].partID;
	-- if partID and partID > 0 and g_ShowAvatarSeat_Table.cusSeatIndex and g_ShowAvatarSeat_Table.cusSeatIndex > 0 then
	-- 	local modelID = g_ShowAvatarSeat_Table.seatInfo[g_ShowAvatarSeat_Table.cusSeatIndex].seatDef.skin[partID].cfg.ModelID;
	-- 	local blockID = g_AvatarDyeTypeGropVar.ColourBlockBtns.Grop[g_AvatarDyeTypeGropVar.ColourBlockBtns.ColourBlockBtnIndex].rgba[1];
		
	-- 	local avatarBody = UIActorBodyManager:getAvatarBody(g_ShowAvatarSeat_Table.cusSeatIndex,false);
	-- 	avatarBody:alterAvatarPartColor(colour[1] / 255, colour[2] / 255, colour[3] / 255, 
	-- 		partID, modelID, blockID);  

	-- 	SetAvatarPartDyeInfo(g_ShowAvatarSeat_Table.cusSeatIndex, partID, blockID, colour[1] / 255, colour[2] / 255, colour[3] / 255);  
	-- end
end

-----------------------------------------------------------坑位相关-------------------------------------------------------------
--坑位数字设置
function NewStoreFrame_SeatNumTxtSet(numTxtObj)
	local ownSeatNum = #SeatInfoControl:GetAvatarSeatCon():GetSeatIDList();	--当前拥有数量
	local text = "" .. ownSeatNum .. "/" .. 20;

	numTxtObj:SetText(text);
end

--坑位解锁描述
function NewStoreFrame_SeatUnlockDesc(descObj)
	local seatid = #SeatInfoControl:GetAvatarSeatCon():GetSeatIDList() + 1;
	local cfg = AccountManager:avatar_seat_cfg(seatid);
	local coinDesc = "";
	local iconId = 10000;

	if cfg then
		var_dump(cfg);
		local needNum =cfg.Num;
		if cfg.CostType == 0 then
			--免费
			coinDesc = GetS(372);
		elseif cfg.CostType == 1 then
			--迷你豆
			coinDesc = GetS(372);
			iconId = 10000;
		elseif cfg.CostType == 2 then
			--迷你币
			coinDesc = GetS(74);
			iconId = 10002;
		end

		descObj:SetText(GetS(9229, coinDesc, needNum));
	end
end

--解锁坑位
function NewStoreFrameSkinUnlockSeat_OnClick()
	local seatid = #SeatInfoControl:GetAvatarSeatCon():GetSeatIDList() + 1;
	local cfg = AccountManager:avatar_seat_cfg(seatid);
	local coinDesc = "";
	local iconId = 10000;
	local costType = cfg.CostType
	if cfg then
		var_dump(cfg);
		local needNum =cfg.Num;
		if costType == 0 then
			--免费
			coinDesc = GetS(372);
		elseif costType == 1 then
			--迷你豆
			coinDesc = GetS(372);
			iconId = 10000;
		elseif costType == 2 then
			--迷你币
			coinDesc = GetS(74);
			iconId = 10002;
		end

		local text = GetS(9184, coinDesc, needNum, seatid);
		g_ShowAvatarSeat_Table.IsResetLoad = true

		StoreMsgBox(
			10, text, GetS(3802), -4, needNum, needNum, iconId, 
			function(strType, data)
				if strType == "right" then
					local seatid = data;
					local code = AccountManager:avatar_seat_unlock(seatid);
					if code == ErrorCode.OK then
						--成功
						ShowGameTips(GetS(4773), 3);
						SeatInfoControl:InitSeatIDList();
						SeatInfoControl:InitSeatConfig();
						SeatInfoControl:ResetSeatDefSort();
						NewStoreFrameSkin_OpenMySkin(2);
					else
						print("NewStoreFrameSkinUnlockSeat_OnClick-->code", code, seatid);
						--失败
						if costType == 2 then 	--只迷你币
							local cost, buyNum = GetPayRealCost(-1);
							local text = GetS(453, cost, buyNum);
							StoreMsgBox(6, text, GetS(456), -1, needNum, needNum, nil, NotEnoughMiniCoinCharge, cost);
						elseif costType == 1 then --只迷你豆
							local state = CheckMiniBean(needNum);
							if state == 0 then			--迷你豆不足				
								getglobal("BeanConvertFrame"):Show();
								ShowGameTips(GetS(4775), 3);
							elseif state == 2 then		
								getglobal("BeanConvertFrame"):Show();
								if getglobal("BeanConvertFrame"):IsShown() then 
									getglobal("BeanConvertFrame"):Hide();
								end
							else
								local code = AccountManager:avatar_seat_unlock(seatid);
								if code == ErrorCode.OK then
									--成功
									ShowGameTips(GetS(4773), 3);
									SeatInfoControl:InitSeatIDList();
									SeatInfoControl:InitSeatConfig();
									SeatInfoControl:ResetSeatDefSort();
									NewStoreFrameSkin_OpenMySkin(2);
								end
							end
						end
					end
				end
			end,
			seatid);
	end

end

-------------------------------------------------------购买部件成功展示面板-------------------------------------------------------------
--购买成功展示的个数
local m_BuyAvatorShowInfo = {
	infos = {},		--信息
	nIndex = 0,		--已经展示了的个数
};

function InitButAvatorShowInfo()
	m_BuyAvatorShowInfo = {
		infos = {},		--信息
		nIndex = 0,		--已经展示了的个数
	};
end

local m_BuyAvatorShowInfoNum = 0;
function SetBuyAvatorShowFrameInfo(infos)

	if true and infos then
		var_dump(infos);

		m_BuyAvatorShowInfo.infos = infos;
		m_BuyAvatorShowInfo.nIndex = m_BuyAvatorShowInfo.nIndex + 1;

		local nIndex = m_BuyAvatorShowInfo.nIndex;

		if infos.ModelID[nIndex] and infos.Code[nIndex] == 0 then
			local title = getglobal("BuyAvatorSkinShowFrameTitle");
			local Name = getglobal("BuyAvatorSkinShowFrameName");
			local nameTxt = GetS(infos.Name[nIndex]);
			local skinModel = infos.ModelID[nIndex];
			local text = GetS(9256, nameTxt);

			title:SetText(text);
			Name:SetText(nameTxt);

			local View 	= getglobal("BuyAvatorSkinShowFrameView");
			local path = "ui/roleicons/avatar_icon1000_" .. skinModel .. ".png";

			SkinViewScale = 0.2;

			View:playActorAnim(100108,0);
			View:stopEffect(1038, 0);
			View:addBackgroundEffect("particles/shop_unlock.ent", 0, 80, 150);
			getglobal("BuyAvatorSkinShowFrameIcon"):SetTexture(path);
			getglobal("BuyAvatorSkinShowFrame"):Show();
			ClientMgr:playSound2D("sounds/ui/info/shop_unlock.ogg", 1);
		end
	end
end

function BuyAvatorSkinShowFrameConfirmBtn_OnClick()
	if true	then
		if m_BuyAvatorShowInfo.nIndex >= #(m_BuyAvatorShowInfo.infos.ModelID) then
			--全部展示完了
			InitButAvatorShowInfo();
			getglobal("BuyAvatorSkinShowFrame"):Hide();
		else
			--继续展示下一个
			SetBuyAvatorShowFrameInfo(m_BuyAvatorShowInfo.infos);
		end		
	end
end

function BuyAvatorSkinShowFrameShareBtn_OnClick()
	--LLDO:13岁保护模式特殊处理: 不让点击, 点击飘字
	if IsProtectMode() then
		ShowGameTips(GetS(20211), 3);
		return;
	end	
	local shareUrl = GetBaseShareUrl() .. "?type=avatar";
	local shareTitle = "";
	local shareContent = GetS(1508) and GetS(1508) or "哇！这是我亲手画出来的游戏角色，你也想拥有自己独创的游戏角色么？";
	StartShareOnGetItem("avatar_skin", 0, shareUrl, shareTitle, shareContent);
end

function BuyAvatorSkinShowFrame_OnLoad()
	this:setUpdateTime(0.05);
end


function BuyAvatorSkinShowFrame_OnShow()
end

function BuyAvatorSkinShowFrame_OnHide()
end

function BuyAvatorSkinShowFrame_OnUpdate()
	if SkinViewScale < 1 then		
		SkinViewScale = SkinViewScale + 0.1;
	end

	if SkinViewScale > 1 then
		SkinViewScale = 1
	end

	getglobal("BuyAvatorSkinShowFrameView"):setActorScale(0.95*SkinViewScale, 0.95*SkinViewScale, 0.95*SkinViewScale);
end

----------------------定制库的筛选功能---------------------------------

-----定制界面皮肤组件按ModelID排序,
function SortSkinPartModelID( start, stop )
	if start ==stop or start<=0 or stop<=0 then 
		return;
	end

	local DefaultInfo=GetAvatarPartUIList();
	
	stop = stop - 1;
	local temporary = nil;
	for j=start,stop do
		for i=start,stop-j+start do
			
			if DefaultInfo[i]==nil or start >(stop-j+start) then
				break;
			else
				local ModelID = DefaultInfo[i].ModelID;
				local ModelID1 =DefaultInfo[i+1].ModelID;

				if ModelID1>ModelID then 

					temporary = DefaultInfo[i];
					DefaultInfo[i] =DefaultInfo[i+1];
					DefaultInfo[i+1]=temporary;
				end
			end
		end
	end
end

------商城定制皮肤部件列表进行降幂排序：限时:1>热卖：5特卖:3>倒序 
function AvatarShinPartDescendingOrder()
	local timeLimitNum = 0;--限时
	local bestSellersNum=0; -- 热卖
	local salePromotionNum = 0;--特卖个数
	local temporary = nil;
	local DefaultInfo=GetAvatarPartUIList();

	for i = 1,#DefaultInfo do 
		local partInfo = GetAvatarDefOnlyPartInfo(DefaultInfo[i].ModelID);
	end

	----将限时商品放在列表最前面
	for i=1,#(DefaultInfo) do

		if DefaultInfo[i]==nil then
			break;
		else
			local partInfo = GetAvatarDefOnlyPartInfo(DefaultInfo[i].ModelID);
			if partInfo then
				local tag = partInfo.Tag;
				local endTime = partInfo.EndTime;
				local serverTime = AccountManager:getSvrTime();

				if tag == 1 and serverTime <endTime then
					timeLimitNum = timeLimitNum + 1;
					if i ~= 1 and i~=timeLimitNum then 
						 ----换位置
						 temporary = DefaultInfo[timeLimitNum];
						 DefaultInfo[timeLimitNum] =DefaultInfo[i];
						 DefaultInfo[i]=temporary;
					end 
				end
			end
		end
	end


	----将热卖商品放在限时商品之后
	for i=1,#(DefaultInfo) do
		if DefaultInfo[i]==nil then
			break;
		else
			local partInfo = GetAvatarDefOnlyPartInfo(DefaultInfo[i].ModelID);
			if partInfo then
				local tag = partInfo.Tag;
				if tag == 5 then
					bestSellersNum = bestSellersNum + 1;
					local num = bestSellersNum + timeLimitNum;
					if i ~= 1 and GetAvatarDefOnlyPartInfo(DefaultInfo[num].ModelID).Tag~= 5 then 
						 ----换位置
						 temporary = DefaultInfo[num];
						 DefaultInfo[num] =DefaultInfo[i];
						 DefaultInfo[i]=temporary;
					end
				end
			end
		end
	end

	----将特卖商品放在热卖商品之后
	for i=1,#(DefaultInfo) do
		if DefaultInfo[i]==nil then
			break;
		else
			local partInfo = GetAvatarDefOnlyPartInfo(DefaultInfo[i].ModelID);
			if partInfo then 
				local tag = partInfo.Tag;
				if tag == 3 then
					salePromotionNum = salePromotionNum + 1;
					local num = bestSellersNum + timeLimitNum + salePromotionNum;
					if i ~= 1 and GetAvatarDefOnlyPartInfo(DefaultInfo[num].ModelID).Tag~= 3 then 
						 ----换位置
						 temporary = DefaultInfo[num];
						 DefaultInfo[num] =DefaultInfo[i];
						 DefaultInfo[i]=temporary;
					end
				end
			end
		end
	end
	----进行排序 先排序限时 在排序热卖商品，其次排序特卖，最后排序其他的

	----限时
	if timeLimitNum > 1 then
		SortSkinPartModelID(1,timeLimitNum);
	end

	----热卖
	if bestSellersNum > 1 then 
		SortSkinPartModelID(timeLimitNum+1,timeLimitNum+bestSellersNum);
	end

	----特卖
	if salePromotionNum > 1 then 
		SortSkinPartModelID(timeLimitNum+1,timeLimitNum+salePromotionNum);
	end

	----其他
	SortSkinPartModelID(bestSellersNum+timeLimitNum+salePromotionNum+1,#(DefaultInfo));

	for i = 1,#DefaultInfo do 
		local partInfo = GetAvatarDefOnlyPartInfo(DefaultInfo[i].ModelID);
	end

end

----筛选条件男女按钮点击方法
function AvatarSexFilterBtn_OnClick()
	-- 判断按钮，显示选中图标，进行参数传递，更新显示
	local btnName= this:GetName();
	local filterMaleName="NewStoreFrameSkinPage3PartFilterTopFilterMaleBtn";
	local filterFemaleName = "NewStoreFrameSkinPage3PartFilterTopFilterFemaleBtn";
	local filterCheckedMaleTex=getglobal(filterMaleName.."Checked");
	local filterCheckedFemaleTex=getglobal(filterFemaleName.."Checked");
	if btnName=="NewStoreFrameSkinPage3PartFilterTopFilterMaleBtn" then
		if filterCheckedMaleTex:IsShown() then
			filterParameter.sex=-1;
			filterCheckedMaleTex:Hide();
		else
			filterParameter.sex=1;
			filterCheckedMaleTex:Show();
			filterCheckedFemaleTex:Hide();
		end
	else 
		if filterCheckedFemaleTex:IsShown() then
			filterParameter.sex=-1;
			filterCheckedFemaleTex:Hide();
		else
			filterParameter.sex=2;
			filterCheckedMaleTex:Hide();
			filterCheckedFemaleTex:Show();
		end
	end

	UpAtPartUIInfo();
	AvatarShinPartDescendingOrder();
	GetFilterResult();
	g_AvatarPartTypeGropVar.NowPageIndex = 1;
	NewStoreFrameAvatarSkin_DynamicLayout();
end

-----是否拥有复选框点击方法
function AvatarIsHaveSkinPartFilter_OnClick()
	local btnName = this:GetName();
	local tick =getglobal(btnName.."Tick");
	if tick:IsShown() then 
		tick:Hide();
		filterParameter.isHas=-1;
	else
		tick:Show();
		filterParameter.isHas=1;
	end

	UpAtPartUIInfo();
	AvatarShinPartDescendingOrder();
	GetFilterResult();
	g_AvatarPartTypeGropVar.NowPageIndex = 1;
	NewStoreFrameAvatarSkin_DynamicLayout();
end


----进行筛选逻辑 1综合筛选 2部分筛选 
function GetFilterResult()	
	local sex = filterParameter.sex; -- -1：全部性别，1：男性，2：女性
	local isNotHas = filterParameter.isHas; -- 未拥有：1，全部：-1
	local AllListWithModelID = GetAvatarPartUIList();
	local index = 0;
	local TempList={};

	if sex ==-1 and isNotHas==-1 then 
		return;
	end

	if not g_AvatarPartInfo_Table.IsAllNewest then
		ShowNoTransparentLoadLoop()
		pcall(UpdatePartServerInfo, "all")
		HideNoTransparentLoadLoop()
	end

	--判断性别和是否拥有
	for i =1,#AllListWithModelID do 
		local partInfo = GetAvatarDefOnlyPartInfo(AllListWithModelID[i].ModelID);
		local isNotHasSkin=PartIsOwn(AllListWithModelID[i].ModelID);
		local sexTemp =-1;

		if not isNotHasSkin then
			sexTemp = 1;
		end
		
		if sex ~= -1 and isNotHas==-1	then
			if sex==partInfo.Sex or  partInfo.Sex==0 then
				index = index +1;
				TempList[index] = AllListWithModelID[i];
			end

		-- 只有是否拥有筛选条件
		elseif sex == -1 and isNotHas~=-1 then
			if sexTemp==isNotHas then
				index = index +1;
				TempList[index] = AllListWithModelID[i];
			end

		--两者的筛选条件都有
		else
			if sexTemp==isNotHas  then
				if partInfo.Sex==0 or  sex==partInfo.Sex then
					index = index +1;
					TempList[index] = AllListWithModelID[i];
				end
			end
		end
	end
	--注入到原来的表里
	-- AllListWithModelID={};
	--AllListWithModelID=TempList;
	m_AvatarPartUITable.GropTable[m_AvatarPartUITable.UpTypeID].TagGrop[1].PartUIList={};
	m_AvatarPartUITable.GropTable[m_AvatarPartUITable.UpTypeID].TagGrop[1].PartUIList=TempList;
end

function ResetFilterState()
	-- 还原table
	filterParameter.sex=-1;
	filterParameter.isHas = -1;

	--还原状态按钮
	--男女筛选按钮
	local filterMaleName="NewStoreFrameSkinPage3PartFilterTopFilterMaleBtn";
	local filterFemaleName = "NewStoreFrameSkinPage3PartFilterTopFilterFemaleBtn";
	local filterCheckedMaleTex=getglobal(filterMaleName.."Checked");
	local filterCheckedFemaleTex=getglobal(filterFemaleName.."Checked");

	filterCheckedMaleTex:Hide();
	filterCheckedFemaleTex:Hide();

	--未购买
	local tick = getglobal("NewStoreFrameSkinPage3PartFilterTopIsBuyCheckBtnTick");
	tick:Hide();
end

--------------------------------------------------	LLDO: 新商城: end  ----------------------------------------------------------


---------------------------------------------------AR store 入口-----------------------------------------------------------
function NewStoreFrameARCameraBtn_OnClick()
	if ClientCurGame:isInGame() then
		ShowGameTips(GetS(20226));
		return;
	end

	if SeatInfoControl:GetARSeatCon():GetNullSeatNum() <= 0 then
		ShowGameTips(GetS(20235));
		return;
	end
	
	if WhetherShowHelpFrame() then
		ARStoreHelpFrame_Layout();
		getglobal("ARStoreHelpFrame"):Show();
	else
		getglobal("ARStoreHelpFrame"):Hide();
		if AccountManager:isFreeze() then
			ShowGameTips(GetS(762), 3);
			return;
		end

		if ARControl and ARControl.SetARInletTag then
			if getglobal("NewStoreFrame"):IsShown() then
				ARControl:SetARInletTag(2)
				getglobal("NewStoreFrame"):Hide()

				ARPhotographBtn_OnClick();
			end
		end
	end
end
