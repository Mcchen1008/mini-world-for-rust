--[[
	ARControl
	author: Cliak,Anonymous(Pending)
	data: 2018.09.03
	function: AR Avatar 
]]


ARControl = {
	--[[缩写
		Con == Control
		Fun == Function
		Clo == Clothing
		PT ==  PartType
	]]--

--------------------------------[[data]]---------------------------------
	--[[入口位置标识(1-lobby, 2-store)
		SetARInletTag
		GetARInletTag
	]]
	m_InletFrom = 0;

	--[[lobby入口按钮是否显示
		SetLobbyInletBtnShowState
		GetLobbyInletBtnShowState
	]]
	m_LobbyInletBtnIsShow = false;

	--[[lobby入口按钮是否可以点击
		SetLobbyInletBtnCanClick
		GetLobbyInletBtnCanClick
	]]
	m_LobbyInletBtnCanClick = false;

	--[[store入口按钮是否显示
		SetStoreInletBtnShowState
		GetStoreInletBtnShowState
	]]
	m_StoreInletBtnIsShow = true;

	--[[store入口按钮是否可以点击
		SetStoreInletBtnCanClick
		GetStoreInletBtnCanClick
	]]
	m_StoreInletBtnCanClick = true;

	--[[左侧类型按钮控制器
		GetLeftTypeBtnCon
	]]
	LeftTypeBtnCon = {
		--[[左侧按钮索引
			SetLeftTypeBtnIndex
			GetLeftTypeBtnIndex
		]]
		OptIndex = 0,
		BtnW = 140,
		BtnH = 63,
		TopInterval = 80,
		Interval = 15,
		IsFirstShow = true,
		FrameName = "ARStoreFrameLeftFrame",

		BtnList = {
			[1] = {bHide = false, nameID = 9201, normalIcon = "sdjm_icon_fs_h", checkIcon = "sdjm_icon_fs", page="ARStoreFrameClothing",},	--服饰
			[2] = {bHide = false, nameID = 20214, normalIcon = "sdjm_icon_fs_h", checkIcon = "sdjm_icon_fs", page="ARStoreFrameAnime",},	--动画
			[3] = {bHide = false, nameID = 20215, normalIcon = "sdjm_icon_fs_h", checkIcon = "sdjm_icon_fs", page="ARStoreFrameStyle",},	--风格
		};
	};
	
	BottomBtnCon = {
		--[[隐藏btn
			状态  true 已隐藏  false 未隐藏
			SetBottomBtnHideState
			GetBottomBtnHideState  
		]]
		HideBtnState = false,
	};

	--[[服装界面控制
		GetClothingPartTypeBtnCon
		SetCloPartTypeBtnIndex
		GetCloPartTypeBtnIndex
	]]
	ClothingFunBtnCon = {
		--[[服装界面部件类型btn
		]]
		PartTypBtnCon = {
			btnW = 135,
			btnH = 54,
			TopInterval = 14,
			AboutInterval = 14,
			IsFirstShow = true,
			--[[部件类型按钮索引
			]]
			OptIndex = 2,
			FrameName = "ARStoreFrameClothingPage1",
			BtnList = {
				--[[showPage 当前显示页数  
				GetClothingPartShowPage(partUIID)
				SetClothingPartShowPage(partUIID, page)
				]]
				{partID = 0, bHide = true, nameID = 0, showPage = 1,},	--综合
				{partID = 1, bHide = false, nameID = 9235, showPage = 1,},	--头
				{partID = 2, bHide = false, nameID = 9236, showPage = 1,},	--表情
				{partID = 3, bHide = false, nameID = 9237, showPage = 1,},	--面饰
				{partID = 4, bHide = false, nameID = 9238, showPage = 1,},	--上衣
				{partID = 5, bHide = false, nameID = 9278, showPage = 1,},	--手套
				{partID = 6, bHide = false, nameID = 9239, showPage = 1,},	--裤子	
				{partID = 7, bHide = false, nameID = 9240, showPage = 1,},	--鞋子
				{partID = 8, bHide = false, nameID = 9241, showPage = 1,},	--背饰
				{partID = 9, bHide = false, nameID = 9279, showPage = 1,},	--脚印
				{partID = 10, bHide = true, nameID = 9243, showPage = 1,}, --贴花
			},
		},
		
		--[[部件 按钮
			GetClothingPartInfoBtnCon
		]]
		PartInfoBtnCon = {
			btnW = 100,
			btnH = 100,
			TopInterval = 11,
			LeftInterval = 14,
			--[[部件类型按钮索引
				SetCloPartInfoBtnIndex
				GetCloPartInfoBtnIndex
			]]
			OptIndex = 0,
			FrameName = "ARStoreFrameClothingPage2"
		},
		
		--[[色块按钮
			GetColourBlockBtnCon
			GetColourBlockBtnIndex
			SetColourBlockBtnIndex
		]]
		ColourBlockBtnCon = {
			ColourBlockBtnIndex = 0,
			TopInterval = 14,
			AboutInterval = 14,
			btnW = 135,
			btnH = 54,
			HSB = {0.5,0.5,0.5},
			PageUIName = "ARStoreFrameClothingPage3",

			BtnList = {
				{index = 1, rgba = {}, bHide = false, nameID = 9269,},	--色块1
				{index = 2, rgba = {}, bHide = false, nameID = 9269,},	--2
				{index = 3, rgba = {}, bHide = false, nameID = 9269,},	--3
			},
		},
	};

	--[[
		GetAnimeFunBtnCon
	]]
	AnimeFunBtnCon = {
		btnW = 135,
		btnH = 54,
		TopInterval = 14,
		AboutInterval = 14,
		IsFirstShow = true,
		--[[部件类型按钮索引
			SetAnimeTypeBtnIndex
			GetAnimeTypeBtnIndex
		]]
		OptIndex = 0,
		FrameName = "ARStoreFrameAnimePage1",
		BtnList = {
			{AnimeID = 1, bHide = false, nameID = 20218, animeID = 100212,},	--出场
			{AnimeID = 2, bHide = false, nameID = 20219, animeID = 100101,},	--行走
			{AnimeID = 3, bHide = false, nameID = 20220, animeID = 100103,},	--坐下
			{AnimeID = 4, bHide = false, nameID = 4648, animeID = 100102,},	--睡觉
			{AnimeID = 5, bHide = true, nameID = 3614, animeID = 100109,},	--跳跃
			{AnimeID = 6, bHide = false, nameID = 20221, animeID = 100210,},	--耍帅	
			{AnimeID = 7, bHide = false, nameID = 20222, animeID = 100213,},	--舞蹈
			{AnimeID = 8, bHide = false, nameID = 20240, animeID = 100131,},	--感谢	
			{AnimeID = 9, bHide = false, nameID = 20241, animeID = 100140,},	--挥手
			{AnimeID = 10, bHide = false, nameID = 20250, animeID = 100162,}, 	--思考
			{AnimeID = 11, bHide = false, nameID = 20251, animeID = 100159,}, 	--哭泣
			{AnimeID = 12, bHide = false, nameID = 20252, animeID = 100158,}, 	--生气
			{AnimeID = 13, bHide = false, nameID = 20253, animeID = 100163,}, 	--伸懒腰
			{AnimeID = 14, bHide = false, nameID = 270, animeID = 100155,}, 		--胜利
			{AnimeID = 15, bHide = false, nameID = 20254, animeID = 100157,}, 	--倒地
			{AnimeID = 16, bHide = false, nameID = 20255, animeID = 100133,}, 	--摆姿势
			{AnimeID = 17, bHide = false, nameID = 9196, animeID = 100130,}, 	--休闲
		},
	};

	StyleFunBtnCon = {
		btnW = 135,
		btnH = 54,
		TopInterval = 14,
		AboutInterval = 14,
		IsFirstShow = true,
		--[[部件类型按钮索引
			SetStyleTypeBtnIndex
			GetStyleTypeBtnIndex
		]]
		OptIndex = 1,
		FrameName = "ARStoreFrameStylePage1",
		BtnList = {
			{StyleID = 1, bHide = false, nameID = 58,},	--无
			{StyleID = 2, bHide = false, nameID = 20216,},	--力量
			{StyleID = 3, bHide = false, nameID = 20217,},	--可爱	
			{StyleID = 4, bHide = false, nameID = 20217,},	--自定义	
		},
	};

	--[[风格数值
	GetStyleInfo(index)
	SetStyleInfo(index, info)
	]]
	StyleInfoCon = {
		{StyleID = 1, hue = 0, saturability = 0, brightness = 0, acutance = 0},	--无
		{StyleID = 2, hue = 0, saturability = 0, brightness = 0, acutance = 0},	--力量
		{StyleID = 3, hue = 0, saturability = 0, brightness = 0, acutance = 0},	--可爱	
		{StyleID = 4, hue = 0, saturability = 0, brightness = 0, acutance = 0},	--自定义	
	};

	--[[标识是否重新加载显示ar界面
	GetOverloadTag()
	SetOverloadTag()
	]]
	IsOverloadUI = false;

	--[[记录ar商城当前状态
	GetStoreUIState()
	SetStoreUIState()
	ResetStoreUIState()
	]]--
	StoreUIState = {
		LeftBtnIndex = 0,
		
		ClothingFunBtnIndex = 0,
		PartBtnIndex = 0,
		ColourBlockBtnIndex = 0,
		
		AnimeFunBtnIndex = 0,
		
		StyleFunBtnIndex = 0,
		
		SeatInfo = { status = "used", scale = 1, name = "default", texture = "", skin = {}, },
		TexturePath = "",
		ModelPoint = {20, 40, -320},
		RotateAngle = {0, 0, 0},
		ModelScale = 1.4,
	};

	ARStoreSavePartInfoBtnCon = {
		btnW = 170,
		btnH = 190,
		TopInterval = 40,
		LeftInterval = 20,

		FrameName = "ARStoreSaveFrame",

		partUiInfo = {
			--未拥有
			{tag = 1, nameID = 9205, partInfoList = {}, },
			--已拥有
			{tag = 2, nameID = 9206, partInfoList = {}, },
		},
	};	

	--[[ar avatar 部件信息
	GetPartUIInfoCon
	]]
	PartUIInfoCon = {
		--[[更新 当前 ui展示的部件信息
			UpDynUIPartInfo()
		]]
		UpDynUIPartInfo;
	};

	--[[坑位类型
	1.定制库	2.ar
	GetSeatType()
	SetSeatType()
	]]
	SeatType = 0;

	--[[ar 模型坑位信息
	]]
	SeatPartCon = {
		--[[ar avatar 是否改变染色标志
		SetIsChangeValue()
		GetIsChangeValue()
		]]
		IsChangeValue = false;
	
		--[[ar 临时坑位 部件信息
		GetSeatInfo()
		SetSeatInfo()
		SetSeatPartInfo(partID, info)	--设置坑位 指定部件 信息
		GetSeatPartInfo(partID)		--获取坑位中 指定部件 信息
		GetSeatAllPartInfo()	--获取坑位 全部部件 信息
		GetSeatPartModelID(partID)	--获取坑位中对应部件 modelID
		GetSeatModelAllID()		--获取坑位中全部部件 modelID
		SeatInfo = {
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
		]]
		SeatInfo = {
		 	status = "used",
		    scale = 1,
		    name = GetS(9255),
		    texture = "",
		    skin = {},
		},

		--[[AR 模型贴图地址
		SetTexturePath
		GetTexturePath
		]]
		TexturePath;
	};


	ModelCon = {
		--[[模型所在位置的坐标
		info = {x,y,z}
		SetModelPoint
		GetModelPoint
		]]
		ModelPoint = {20, 40, -320};

		--[[模型拖动状态
		SetModelDragState
		GetModelDragState
		]]
		DragState;

		--[[模型旋转角度
		info = {x,y,z}
		SetRotateAngle
		GetRotateAngle
		]]
		RotateAngle = {0, 0, 0};

		--[[模型旋转状态
		SetModelRotateState
		GetModelRotateState
		]]
		RotateState;

		--[[模型大小
		SetModelScale
		GetModelScale
		]]
		Scale = 1.4;
	};

--------------------------------[[function]]---------------------------------
	--[[设置部件状态
		PartUIStartUp()
	]]
	PartUIStartUp;

	--[[刷新当前页面指定部件状态
		UpdatePartUIState(modelID)
	]]
	UpPartUIState;

	--[[异步更新part server info ps:同时会刷新界面（限制当前页面使用）
		AsyUpPartServerInfo(modelID)
	]]
	AsyUpPartServerInfo;

	--[[更新单个部件状态
	]]
	UpdateSignalPartState;
--------------------------------[[implement]]---------------------------------
	SetARInletTag = function(self, tag)
		self.m_ARStoreInletFrom = tag;
	end;

	GetARInletTag = function(self)
		return self.m_ARStoreInletFrom;
	end;

	SetLobbyInletBtnShowState = function(self, state)
		self.m_LobbyInletBtnIsShow = state;
	end;

	GetLobbyInletBtnShowState = function(self)
		return self.m_LobbyInletBtnIsShow;
	end;

	SetLobbyInletBtnCanClick = function(self, state)
		self.m_LobbyInletBtnCanClick = state;
	end;

	m_LobbyInletBtnCanClick = function(self)
		return self.m_LobbyInletBtnCanClick;
	end;

	SetStoreInletBtnShowState = function(self, state)
		self.m_StoreInletBtnIsShow = state;
	end;

	GetStoreInletBtnShowState = function(self)
		return self.m_StoreInletBtnIsShow;
	end;

	SetStoreInletBtnCanClick = function(self, state)
		self.m_StoreInletBtnCanClick = state;
	end;

	m_StoreInletBtnCanClick = function(self)
		return self.m_StoreInletBtnCanClick;
	end;

	GetLeftTypeBtnCon = function(self)
		return self.LeftTypeBtnCon;
	end;

	GetLeftTypeBtnIndex = function(self)
		return self.LeftTypeBtnCon.OptIndex;
	end;

	SetLeftTypeBtnIndex = function(self, index)
		self.LeftTypeBtnCon.OptIndex = index;
	end;

	SetBottomBtnHideState = function(self, state)
		self.BottomBtnCon.HideBtnState = state;
	end;

	GetBottomBtnHideState = function(self)
		return self.BottomBtnCon.HideBtnState;
	end;

	GetClothingPartTypeBtnCon = function(self)
		return self.ClothingFunBtnCon.PartTypBtnCon;
	end;

	SetCloPartTypeBtnIndex = function(self, index)
		self.ClothingFunBtnCon.PartTypBtnCon.OptIndex = index;
	end;

	GetCloPartTypeBtnIndex = function(self)
		return self.ClothingFunBtnCon.PartTypBtnCon.OptIndex;
	end;

	SetClothingPartShowPage = function(self, partUIID, page) 
		self.ClothingFunBtnCon.PartTypBtnCon.BtnList[partUIID].showPage = page;
	end;

	GetClothingPartShowPage = function(self, partUIID)
		if partUIID and partUIID > 0 then
			return self.ClothingFunBtnCon.PartTypBtnCon.BtnList[partUIID].showPage;
		end

		return nil;
	end;
	
	GetClothingPartInfoBtnCon = function(self)
		return self.ClothingFunBtnCon.PartInfoBtnCon;
	end;
	
	GetCloPartInfoBtnIndex = function(self)
		return self.ClothingFunBtnCon.PartInfoBtnCon.OptIndex;
	end;
	
	SetCloPartInfoBtnIndex = function(self, index)
		self.ClothingFunBtnCon.PartInfoBtnCon.OptIndex = index;
	end;
	
	GetColourBlockBtnCon = function(self)
		return self.ClothingFunBtnCon.ColourBlockBtnCon;
	end;

	
	SetColourBlockBtnIndex = function(self,index)
		self.ClothingFunBtnCon.ColourBlockBtnCon.ColourBlockBtnIndex = index;
	end;
	
	GetColourBlockBtnIndex = function(self)
		return self.ClothingFunBtnCon.ColourBlockBtnCon.ColourBlockBtnIndex;
	end;

	SetColourBlockHSB = function(self,H,S,B)
		self.ClothingFunBtnCon.ColourBlockBtnCon.HSB[1] = H;
		self.ClothingFunBtnCon.ColourBlockBtnCon.HSB[2] = S;
		self.ClothingFunBtnCon.ColourBlockBtnCon.HSB[3] = B;
	end;
	
	GetColourBlockHSB = function(self)
		return self.ClothingFunBtnCon.ColourBlockBtnCon.HSB;
	end;
	
	GetAnimeFunBtnCon = function(self)
		return self.AnimeFunBtnCon;
	end;

	SetAnimeTypeBtnIndex = function(self, index)
		self.AnimeFunBtnCon.OptIndex = index;
	end;

	GetAnimeTypeBtnIndex = function(self)
		return self.AnimeFunBtnCon.OptIndex;
	end;

	GetStyleFunBtnCon = function(self)
		return self.StyleFunBtnCon;
	end;

	SetStyleTypeBtnIndex = function(self, index)
		self.StyleFunBtnCon.OptIndex = index;
	end;

	GetStyleTypeBtnIndex = function(self)
		return self.StyleFunBtnCon.OptIndex;
	end;

	GetARStoreSavePartInfoBtnCon = function(self)
		return self.ARStoreSavePartInfoBtnCon;
	end;

	SetARStoreSavePartUiInfo = function(self, i ,partInfo)
		table.insert(self.ARStoreSavePartInfoBtnCon.partUiInfo[i].partInfoList, partInfo);
	end;

	SetSavePartUiInfoUIID = function(self, i ,k)
		self.ARStoreSavePartInfoBtnCon.partUiInfo[i].partInfoList[k]["UIID"] = k;
	end;

	GetARStoreSavePartUiInfo = function(self)
		return self.ARStoreSavePartInfoBtnCon.partUiInfo;
	end;

	GetSeatType = function(self)
		return self.SeatType;
	end;

	SetSeatType = function(self, type)
		self.SeatType = type;
	end;

	SetIsChangeValue = function(self, flag)
		self.SeatPartCon.IsChangeValue = flag;
	end;

	GetIsChangeValue = function(self)
		return self.SeatPartCon.IsChangeValue;
	end;

	GetSeatInfo = function(self)
		return self.SeatPartCon.SeatInfo;
	end;

	SetSeatInfo = function(self, seatInfo)
		self.SeatPartCon.SeatInfo = seatInfo;
	end;

	GetOverloadTag = function(self)
		return self.IsOverloadUI;
	end;

	SetOverloadTag = function(self, bl)
		self.IsOverloadUI = bl;
	end;

	SetStoreUIState = function(self)
		local leftIndex = self:GetLeftTypeBtnIndex();
		self.StoreUIState.LeftBtnIndex = leftIndex;
		
		if leftIndex == 1 then
			self.StoreUIState.ClothingFunBtnIndex = self:GetCloPartTypeBtnIndex();
			self.StoreUIState.PartBtnIndex = self:GetCloPartInfoBtnIndex();
			self.StoreUIState.ColourBlockBtnIndex = self:SetColourBlockBtnIndex();
		elseif leftIndex == 2 then
			self.StoreUIState.AnimeFunBtnIndex = self:GetAnimeTypeBtnIndex();
		elseif leftIndex == 3 then
			self.StoreUIState.StyleFunBtnIndex = self:GetStyleTypeBtnIndex();
		end

		self.StoreUIState.SeatInfo = deep_copy_table(self:GetSeatInfo());
		self.StoreUIState.TexturePath = self:GetTexturePath();
		self.StoreUIState.ModelPoint = self:GetModelPoint();
		self.StoreUIState.RotateAngle = self:GetRotateAngle();
		self.StoreUIState.ModelScale = self:GetModelScale();
	end;

	GetStoreUIState = function(self)
		return self.StoreUIState;
	end;

	ResetStoreUIState = function(self)
		self.StoreUIState.LeftBtnIndex = 0;
		self.StoreUIState.ClothingFunBtnIndex = 0;
		self.StoreUIState.PartBtnIndex = 0;
		self.StoreUIState.ColourBlockBtnIndex = 0;
		self.StoreUIState.AnimeFunBtnIndex = 0;
		self.StoreUIState.StyleFunBtnIndex = 0;
		self.StoreUIState.SeatInfo = {
		 	status = "used",
		    scale = 1,
		    name = GetS(9255),
		    texture = "",
		    skin = {},
		};

		self.StoreUIState.TexturePath = "";
		self.StoreUIState.ModelPoint = {20, 40, -320};
		self.StoreUIState.RotateAngle = {0, 0, 0};
		self.StoreUIState.ModelScale = 1.4;
	end;

	PartUIStartUp = function(self, frameName, partUIInfo)
		local modelID = partUIInfo.ModelID
    	local partID = GetAvatarPartID(modelID)

    	local partInfo = AvatarInfoControl:GetPartInfo(modelID)
    	if not partInfo then
    		return
    	end

        local icon = getglobal(frameName .. "Icon");
		local path = nil;
		path = "ui/roleicons/avatar_icon1000_" .. modelID .. ".png";
		local verifyFile = nil;
		verifyFile = "data/http/productions/1000_" .. modelID .. "/" .. modelID .. g_AvatarPartInfo_Table.Official.ServerInfo[partID].Format;
		if verifyFile and gFunc_isStdioFileExist(verifyFile) then
			icon:SetTexture(path);
		else
			icon:SetTexture("ui/roleicons/sdjm_bd07_no.png");
		end

        --更新标签
        self:PartUITagUp(frameName .. "Tag", partInfo);

        --价格标识
        self:PartUIPriceUp(frameName .. "CastBtn", partInfo);

        --选中标识
		self:PartUICheckUp(frameName .. "Check", partInfo);
	end;

	UpdateSignalPartState = function(self, part, partUIInfo)
		if part and partUIInfo and partUIInfo.ModelID then
			local modelID = partUIInfo.ModelID
			local partID = GetAvatarPartID(modelID)
			local partInfo = GetServerAvatarPartInfo(partID, modelID)
			if not partInfo then
				return
			end

		    local itemUIName = part:GetName();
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
			--使用按钮
			self:PartUIUseUp(itemUIName, partInfo);

			--更新标签
		    self:PartUITagUp(itemUIName .. "Tag", partInfo);

		    --价格标识
		    self:PartUIPriceUp(itemUIName .. "CastBtn", partInfo);

		    --选中标识
			self:PartUICheckUp(itemUIName .. "Check", partInfo);

			--删除按钮
			self:PartUIDeleteUp(itemUIName .. "DeleteBtn", partInfo);

		end
	end;

	PartUIUseUp = function(self, frameName, partInfo)
		local useBtnUIName = frameName .. "UseBtn";
		local useBtnObj = getglobal(useBtnUIName);
		local buyBtnUIName = frameName .. "BuyBtn";
		local buyBtnObj = getglobal(buyBtnUIName);

		local skinTime = 0;
		if partInfo.skin and partInfo.skin.ExpireTime then
			skinTime = partInfo.skin.ExpireTime
		end
		
		local partID = partInfo.cfg.Part;
		if PartIsExpire(skinTime) then
			--未拥有: "购买"
			buyBtnObj:Show();
			useBtnObj:Hide();
		else
			--已拥有
			buyBtnObj:Hide();
			useBtnObj:Hide();
		end
	end;

	PartUIDeleteUp = function(self, frameName, partInfo)
		local deleteBtnObj = getglobal(frameName);

		if not partInfo.skin or (partInfo.skin and PartIsExpire(partInfo.skin.ExpireTime)) then
			deleteBtnObj:Show();
		end	
	end;

	PartUITagUp = function(self, frameName, partInfo)
		local bkg = getglobal(frameName .. "Bkg");
		local name = getglobal(frameName .. "Name");
		
		local tag = getglobal(frameName);
		tag:Hide();

		if partInfo.cfg.Tag == 3 then
			--特惠
			bkg:SetTexUV("sdjm_diban_red");
			name:SetText(GetS(950));
			tag:Show();
		elseif partInfo.cfg.Tag == 5 then
			--热卖
			bkg:SetTexUV("sdjm_diban06");
			name:SetText(GetS(9285));
			tag:Show();
		elseif partInfo.cfg.Tag == 1 then
			--限时
			local curTime = AccountManager:getSvrTime();
			local limitTime = partInfo.cfg.EndTime - curTime;
			if partInfo.cfg.BeginTime > 0 and curTime < partInfo.cfg.EndTime and curTime > partInfo.cfg.BeginTime then

				local day = math.floor(limitTime/86400);

				bkg:SetTexUV("sdjm_diban01");
				name:SetText(GetS(9009, day));
				tag:Show();
			end
		elseif partInfo.skin and partInfo.skin.Tag == 4 then
			--体验中
			local curTime = AccountManager:getSvrTime();
			local limitTime = partInfo.skin.ExpireTime - curTime;
			if partInfo.skin.ExpireTime > 0 and curTime < partInfo.skin.ExpireTime then
				
				local day = math.floor(limitTime/86400);

				bkg:SetTexUV("sdjm_diban_blue");
				name:SetText(GetS(9253));
				tag:Show();
			end
		end
	end;

	PartUIPriceUp = function(self, frameName, partInfo)
		local cost = partInfo.cfg.Num;
		local skinTime = 0;
		if partInfo and partInfo.skin and partInfo.skin.ExpireTime then
			skinTime = partInfo.skin.ExpireTime
		end

		local btn = getglobal(frameName);
		local icon = getglobal(frameName .. "Icon");
		local costRich = getglobal(frameName .. "Cost");
		local costType = partInfo.cfg.CostType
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
	end;

	AsyUpPartServerInfo = function(self, controller, modelID, isUpUI)
		if not modelID or type(modelID) ~= "number" or modelID <= 5 or modelID == 7 then
			return nil
		end

		if not g_AvatarPartInfo_Table.Official.DefaultInfo[modelID].IsNewest then
			threadpool:work(function()
				UpdatePartServerInfo(modelID);
				if isUpUI then
					controller:UpPartUIState(modelID);
				end
			end)
		end
	end;

	DynUpUIPartInfo = function(self)
		if AvatarPartIsAllNewest() then
			return;
		end	

		local partUIID = self:GetCloPartTypeBtnIndex();
		local page = self:GetClothingPartShowPage(partUIID);
		local PartUIInfo = GetAvatarPartUIList(partUIID);

		-- 每页 部件说 10 
		local startIndex = (page - 1) * 10 + 1;
		local endIndex = startIndex + 9;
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
		UpdatePartServerInfo(modelIDList);
		for i = 1, #modelIDList do
			self:UpPartUIState(modelIDList[i]);
		end
	end;

	PartUICheckUp = function(self, frameName, partInfo)
		local check = getglobal(frameName);
		local partID = partInfo.cfg.Part;

		local modelID = ARControl:GetSeatPartModelID(partID);
		if modelID and modelID == partInfo.cfg.ModelID then
			check:Show();
			ARStoreColourBlockBtnList_Layout()
		else
			check:Hide();
		end
		if getglobal("ARStoreSaveFrame"):IsShown() then
			check:Hide();
		end
	end;

	UpPartUIState = function(self, modelID)
		if modelID and type(modelID) == "number" and modelID > 5 and modelID ~= 7 then
			local partId = GetAvatarPartID(modelID);
			local partUIType = self:GetCloPartTypeBtnIndex();
			local uiId = GetAvatarPartUIID(partId, modelID, partUIType);
			if uiId then
				local frameName = "ARStoreFrameClothingPage2Part" .. uiId;
				local partUIInfo = {}
				partUIInfo["ModelID"] = modelID
				self:PartUIStartUp(frameName, partUIInfo);
			end
		end
	end;

	GetPartUIInfoCon = function(self)
		return self.PartUIInfoCon;
	end;

	ClearSeatPartInfo = function(self)
		self.SeatPartCon.SeatInfo.skin = nil;
		self.SeatPartCon.SeatInfo.skin = {};
		print("ClearSeatPartInfo",self.SeatPartCon.SeatInfo.skin)
	end;

	SetSeatPartInfo = function(self, partID, info)
		if partID and type(partID) == "number" and partID > 0 and partID <= 10 then
			self.SeatPartCon.SeatInfo.skin[partID] = info;
			SeatInfoControl:SetIsSaveData(false);
		end
	end;

	GetSeatPartInfo = function(self, partID)
		if partID and type(partID) == "number" and partID > 0 and partID <= 10 then
			return self.SeatPartCon.SeatInfo.skin[partID];
		end
	end;

	GetSeatAllPartInfo = function(self)
		print("GetSeatAllPartInfo", self.SeatPartCon.SeatInfo.skin)
		return self.SeatPartCon.SeatInfo.skin;
	end;

	GetSeatPartModelID = function(self, partID)
		if partID and type(partID) == "number" and partID > 0 and partID <= 10 then
			if self.SeatPartCon.SeatInfo.skin[partID] and self.SeatPartCon.SeatInfo.skin[partID].cfg then
				return self.SeatPartCon.SeatInfo.skin[partID].cfg.ModelID;
			end
		end

		return nil;
	end;

	GetSeatModelAllID = function(self)
		local modelIDList = {};
		for k, v in pairs(self:GetSeatAllPartInfo()) do
			if v and v.cfg then
				table.insert(modelIDList, v.cfg.ModelID);
			end
		end

		return modelIDList;
	end;

	SetModelPointX = function(self, pointX)
		self.ModelCon.PointX = pointX
	end;
	
	GetModelPointX = function(self)
		return self.ModelCon.PointX;
	end;

	SetModelPointY = function(self, pointY)
		self.ModelCon.PointX = pointY
	end;
	
	GetModelPointY = function(self)
		return self.ModelCon.PointY;
	end;

	SetModelPointZ = function(self, pointZ)
		self.ModelCon.PointX = pointZ;
	end;
	
	GetModelPointZ = function(self)
		return self.ModelCon.PointZ;
	end;

	SetTexturePath = function(self, path)
		self.SeatPartCon.TexturePath = path;
	end;
	
	GetTexturePath = function(self)
		return self.SeatPartCon.TexturePath;
	end;

	SetModelPoint = function(self, point)
		self.ModelCon.ModelPoint = point;
	end;

	GetModelPoint = function(self)
		return self.ModelCon.ModelPoint;
	end;

	SetModelDragState = function(self, state)
		self.ModelCon.DragState = state;
	end;

	GetModelDragState = function(self)
		return self.ModelCon.DragState;
	end;

	SetRotateAngle = function(self, angle)
		self.ModelCon.RotateAngle = angle;
	end;

	GetRotateAngle = function(self)
		return self.ModelCon.RotateAngle;
	end;

	SetModelRotateState = function(self, state)
		self.ModelCon.RotateState = state;
	end;

	GetModelRotateState = function(self)
		return self.ModelCon.RotateState;
	end;

	SetModelScale = function(self, scale)
		self.ModelCon.Scale = scale;
	end;

	GetModelScale = function(self)
		return self.ModelCon.Scale;
	end;

	GetStyleInfo = function(self,index)
		return self.StyleInfoCon[index];
	end;

	SetStyleInfo = function(self, index, info)
		self.StyleInfoCon[index] = info;
	end;
}

local m_bTopHelpCalledFromAndroid=false;

function ARStoreFrame_OnLoad()	
	this:RegisterEvent("GIE_ON_ROTATEUPDATE");
	this:RegisterEvent("GIE_AVATAR_AR_TEXTURE");
end

arstoreflag = false
function ARStoreFrame_OnShow()
	--设置背景 透明度
	SeatInfoControl:GetARSeatCon():SetCurSeatID(0);
	getglobal("ARStoreFrameLeftFrame"):SetBlendAlpha(0.7);
	getglobal("ARStoreFrameTop"):Show();
	
	
	if ARControl:GetSeatType() == 2 and not ClientMgr:isPC() then
		getglobal("ARStoreFrameBkg"):Hide();
		ClientMgr:showCameraBackground();
	else
		getglobal("ARStoreFrameBkg"):Show();
	end

	ClientMgr:setIsARMode(1);
	arstoreflag = true
end


function ARStoreFrame_OnEvent()
	if arg1 == "GIE_ON_ROTATEUPDATE" then
		ClientMgr:testForLogcat("ARStoreFrame_OnEvent1")
		local ge = GameEventQue:getCurEvent();
		local v0 = ge.body.sensorrotateinfo.v0;
		local v1 = ge.body.sensorrotateinfo.v1;
		local v2 = ge.body.sensorrotateinfo.v2;
		ClientMgr:testForLogcat("ARStoreFrame_OnEvent2")
		onSensorRotateUpdate(v0,v1,v2,0)
	elseif arg1 == "GIE_AVATAR_AR_TEXTURE" then
		local ge = GameEventQue:getCurEvent();
		local txPath = ge.body.avatarinfo.texturePath;
		print("ARStoreFrame_OnEvent", txPath);
		SetARModelTexture(txPath);
	end	
end 

function ARStoreHelpFrame_Layout()
	getglobal("ARStoreHelpFrameTag1Text"):SetText(GetS(20243), 99, 72, 41);
	if getglobal("NewStoreFrame"):IsShown() then
		getglobal("ARStoreHelpFrameBottomButton"):Show();
		getglobal("ARStoreHelpFrameRemindTitle"):Show();
		getglobal("ARStoreHelpFrameRemindSwitch"):Show();
		getglobal("ARStoreHelpFrameBkg"):SetSize(758,664);
		getglobal("ARStoreHelpFrameBkg2"):SetPoint("center", "ARStoreHelpFrameBkg", "center", 0, -10);
	else
		getglobal("ARStoreHelpFrameBottomButton"):Hide();
		getglobal("ARStoreHelpFrameRemindTitle"):Hide();
		getglobal("ARStoreHelpFrameRemindSwitch"):Hide();
		getglobal("ARStoreHelpFrameBkg"):SetSize(758,620);
		getglobal("ARStoreHelpFrameBkg2"):SetPoint("center", "ARStoreHelpFrameBkg", "center", 0, 10);
	end
end

function ARStoreFrameTopHelpBtn_OnClick(bFromAndroid)
	m_bTopHelpCalledFromAndroid = bFromAndroid and bFromAndroid or false;
	ARStoreHelpFrame_Layout()
	getglobal("ARStoreHelpFrame"):Show();
end

function SetARStoreFrameClose_Layout()
	ARControl:SetStoreUIState();
	ARStoreFrameHideView();

	getglobal("ARStoreFrameBottom"):Hide();

	if getglobal("ARStoreFrame"):IsShown() then
		getglobal("ARStoreFrame"):Hide();
		UIActorBodyManager:releaseAvatarBody(99);
	end
	
	ARControl:SetCloPartTypeBtnIndex(2);
	ARControl.SeatPartCon.SeatInfo.skin = nil;
	ARControl.SeatPartCon.SeatInfo.skin = {};
	
	local arStoreFrameInletFrom = ARControl:GetARInletTag();
	if 0 ~= arStoreFrameInletFrom then
		if arStoreFrameInletFrom == 1 then
			getglobal("MiniLobbyFrame"):Show();
		elseif arStoreFrameInletFrom == 2 then
			getglobal("NewStoreFrame"):Show();
		end
		ARControl:GetARInletTag(0);
	end
end

local CloseClickSource = 0;	--1.关闭按钮	2.重拍按钮
function ARStoreFrameCloseBtn_OnClick(bFromAndroid)
	CloseClickSource = 1;
	ARControl:SetOverloadTag(false);
	if not bFromAndroid and SeatInfoControl:GetIsSaveData() == false then
		getglobal("ARMessageBoxFrame1"):Show();
		local text = GetS(20225);
		getglobal("ARMessageBoxFrame1CentreFrameDesc"):SetText(text, 98, 65, 48);
		getglobal("ARMessageBoxFrame1CentreFrameLeftBtnName"):SetText(GetS(3862));
		getglobal("ARMessageBoxFrame1CentreFrameRightBtnName"):SetText(GetS(3934));
	else
		SetARStoreFrameClose_Layout();
	end
end

function ARMessageBoxFrameLeftBtn_OnClick()
	getglobal("ARMessageBoxFrame1"):Hide();

	SetARStoreFrameClose_Layout();
	SeatInfoControl:SetIsSaveData(true);
	if CloseClickSource == 1 then
	
	elseif CloseClickSource == 2 then
		if ARControl:GetARInletTag() == 1 then
			MiniLobbyFrameBottomAR_OnClick();
		elseif ARControl:GetARInletTag() == 2 then
			NewStoreFrameARCameraBtn_OnClick();
		end
	end
end

function ARMessageBoxFrameRightBtn_OnClick()
	getglobal("ARMessageBoxFrame1"):Hide();
	ARStoreFrameSaveBtn_OnClick();
end

function ARStoreFrame_OnHide()
	if ClientMgr and ClientMgr.hideCameraBackground then
		ClientMgr:hideCameraBackground();
	end
	arstoreflag = false

	ARControl:SetColourBlockBtnIndex(0);
	ARControl:SetCloPartInfoBtnIndex(0);
end

function ARStoreFrameLeftBtn_Layout()
	local conTab = ARControl:GetLeftTypeBtnCon();
	local btnIndex = conTab.OptIndex;

	conTab.IsFirstShow = false;
	local leftFrameName = conTab.FrameName;
	local height = conTab.TopInterval;

	for k = 1,  #conTab.BtnList do
		local btnName = leftFrameName .. "Btn" .. k;
		if not HasUIFrame(btnName) then
			break;
		end

		local btnObj = getglobal(btnName);
		btnObj:SetPoint("top", leftFrameName, "top", 0, height);

		if conTab.BtnList[k].bHide then
			btnObj:Hide();
		else
			btnObj:Show();
			height = height + conTab.Interval + conTab.BtnH;
		end
	end

	for k, v in pairs(conTab.BtnList) do
		SetARStoreFrameLeftBtn_State(k);
	end
end

function SetARStoreFrameLeftBtn_State(index)
	local conTab = ARControl:GetLeftTypeBtnCon();
	local btnIndex = conTab.OptIndex;
	local leftFrameName = conTab.FrameName;

	local btnName = leftFrameName .. "Btn" .. index;
	if not HasUIFrame(btnName) then
		return;
	end
	local btnInfo = conTab.BtnList[index];
	local nameObj = getglobal(btnName .. "Name");
	local nameText = GetS(btnInfo.nameID);
	nameObj:SetText(nameText);

	local icon = getglobal(btnName .. "Icon");
	icon:SetTexUV(btnInfo.checkIcon);

	local normal = getglobal(btnName .. "Normal");
	local checked = getglobal(btnName .. "Checked");
	local childPage = getglobal(btnInfo.page);

	if btnIndex == index then
		normal:Hide();
		checked:Show();
		nameObj:SetTextColor(121, 89, 58);
		icon:SetTexUV(btnInfo.checkIcon);
		childPage:Show();
	else
		normal:Show();
		checked:Hide();
		nameObj:SetTextColor(236, 204, 142);
		icon:SetTexUV(btnInfo.normalIcon);
		childPage:Hide();
	end
end

function ARStoreFrameLeftBtnTemplate_OnClick()
	local index = this:GetClientID();
	local typeIndex = ARControl:GetLeftTypeBtnIndex()

	if typeIndex == index then
		ARControl:SetLeftTypeBtnIndex(0);
	else
		ARControl:SetLeftTypeBtnIndex(index);
	end

	ARStoreFrameLeftBtn_Layout();
end

function ARStoreFrameClothing_OnShow()
	getglobal("ARStoreFrameClothing"):SetBlendAlpha(0.7);

	ARStorePartTypeBtn_Layout();

	ARStorePartList_Layout();

	ARStoreColourBlockBtnList_Layout();
end

function ARStorePartTypeBtn_Layout()
	local conTab = ARControl:GetClothingPartTypeBtnCon();
	if conTab.IsFirstShow then
		conTab.IsFirstShow = false;
		local btnH = conTab.btnH;
		local btnInterval = conTab.AboutInterval;
		local leftFrameName = conTab.FrameName;
		local height = conTab.TopInterval;

		for i = 1, #conTab.BtnList do
			local btnName = leftFrameName .. "Btn" .. i;
			if not HasUIFrame(btnName) then
				break;
			end

			local btnObj = getglobal(btnName);
			btnObj:SetPoint("top", leftFrameName .. "Plane", "top", 0, height);

			if conTab.BtnList[i].bHide then
				btnObj:Hide();
			else
				btnObj:Show();
				height = height + btnInterval + btnH;
			end
		end
	end

	for i = 1, #conTab.BtnList do 
		SetARStorePartTypeBtn_State(i);
	end
end

function SetARStorePartTypeBtn_State(index)
	local conTab = ARControl:GetClothingPartTypeBtnCon();
	local btnIndex = conTab.OptIndex;
	local frameName = conTab.FrameName;

	local btnName = frameName .. "Btn" .. index;
	if not HasUIFrame(btnName) then
		return;
	end
	local btnInfo = conTab.BtnList[index];
	local nameObj = getglobal(btnName .. "Name");
	local nameText = GetS(btnInfo.nameID);
	nameObj:SetText(nameText);

	local normal = getglobal(btnName .. "Normal");
	local checked = getglobal(btnName .. "Checked");

	if btnIndex == index then
		normal:Hide();
		checked:Show();
		nameObj:SetTextColor(141, 90, 51);
	else
		normal:Show();
		checked:Hide();
		nameObj:SetTextColor(255, 250, 220);
	end
end

function ARStoreFramePartTypeBtnTemplate_OnClick()
	local index = this:GetClientID();
	if ARControl:GetCloPartTypeBtnIndex() == index then
		return;
	end
	getglobal("ARStoreFrameClothingPage3"):Hide();

	ARControl:SetCloPartTypeBtnIndex(index);

	ARStorePartTypeBtn_Layout();

	ARStorePartList_Layout();

	ARStoreColourBlockBtnList_Layout();
end

function ARStorePartList_Layout()
	local partInfoBtnCon = ARControl:GetClothingPartInfoBtnCon();
	local PartTypeID = ARControl:GetCloPartTypeBtnIndex();

	UpAtPartUIInfo(PartTypeID);
	local PartUIInfo = GetAvatarPartUIList(PartTypeID);
	ARControl:DynUpUIPartInfo();

	local xLocation = 0;
	local yLocation = 0;
	local row = 1;
	local col = 1;
	local width = partInfoBtnCon.btnW;
	local height = partInfoBtnCon.btnH;
	local leftInterval = partInfoBtnCon.LeftInterval;
	local topInterval = partInfoBtnCon.TopInterval;
	local frameName = partInfoBtnCon.FrameName;
	local frameObj = getglobal(frameName);
	local planeFrameName = frameName .. "Plane";

	local page = ARControl:GetClothingPartShowPage(PartTypeID);

	-- 每页 部件说 10 
	local gridIndex = (page - 2) * 10 + 1;
	if gridIndex < 1 then
		gridIndex = 1;
	end

	local index = 0;
	for i = 1, 30 do
		if gridIndex > 30 then
			index = gridIndex % 30;
		else
			index = gridIndex;
		end

		local partFrameName = frameName .. "Part" .. index;
		if not HasUIFrame(partFrameName) then
			break;
		end

		local partFrameObj = getglobal(partFrameName);
		if PartUIInfo[gridIndex] and PartUIInfo[gridIndex].ModelID then
			partFrameObj:Show();

			row = math.floor((gridIndex - 1) / 2);
			col = (gridIndex - 1) % 2;

			xLocation = col * (width + leftInterval) + leftInterval;
			yLocation = row * (height + topInterval) + topInterval;
			partFrameObj:SetPoint("topleft", planeFrameName, "topleft", xLocation, yLocation);
			m_AvatarPartUITable.GropTable[PartTypeID].TagGrop[1].PartUIList[gridIndex]["UIID"] = index;

			ARControl:PartUIStartUp(partFrameName, PartUIInfo[gridIndex]);			
		else
			partFrameObj:Hide();
		end

		gridIndex = gridIndex + 1;
	end

	local planeObj = getglobal(planeFrameName);
	local partFrameWidth = frameObj:GetRealWidth();
	local partFrameHeight = frameObj:GetRealHeight();
	
	local planeHeight = yLocation + height;
	if planeHeight < partFrameHeight then 
		planeHeight = partFrameHeight;  
	end

	planeObj:SetSize(partFrameWidth, planeHeight);
end

function ARStoreFramePartTemplate_Scroll()
	--可视窗口大小
	local viewHight = arg1;
	--可视窗口滑动 位置
	local viewSite = arg2;
	--组高度
	local gropHight = arg3;
	--位移值
	local moveNum = arg4;

	local currentPage = math.floor((gropHight - viewSite) / viewHight) + ((gropHight - viewSite) % viewHight) / viewHight + 1;

	local partUIID = ARControl:GetCloPartTypeBtnIndex();

	local partPage = ARControl:GetClothingPartShowPage(partUIID);

	if partPage and math.abs(currentPage - partPage) >= 0.9 then
		if moveNum < 0 then
			ARControl:SetClothingPartShowPage(partUIID, partPage + 1);
		else
			ARControl:SetClothingPartShowPage(partUIID, partPage - 1);
		end
		ARStorePartList_Layout();
	end
end

function ARStoreColourBlockBtnList_Layout()
	local colourBlockBtnCon = ARControl:GetColourBlockBtnCon();
	local topInterval = colourBlockBtnCon.TopInterval;
	local pageUIName = colourBlockBtnCon.PageUIName;
	local pageUIObj = getglobal(pageUIName);
	pageUIObj:Hide();
	local colourNum = 0;
	
	local ClothingPartTypeBtnCon = ARControl:GetClothingPartTypeBtnCon();
	local y = 0;

	local partUIID = ARControl:GetCloPartTypeBtnIndex();
	local partID = ClothingPartTypeBtnCon.BtnList[partUIID].partID;
	local partInfo = ARControl:GetSeatPartInfo(partID)
    	if not partInfo then
    		return
    	end 	

	if partInfo and partInfo.cfg and partInfo.cfg.RGBA then
		pageUIObj:Show();
		local btnList = colourBlockBtnCon.BtnList;
		for i=1, #btnList do
			local btnName = colourBlockBtnCon.PageUIName .. "Btn" .. i;
			if not HasUIFrame(btnName) then
				break;
			end

			local btnObj = getglobal(btnName);
			btnObj:Hide();
			local checked = getglobal(btnName .. "ChangeCheck");
			checked:Hide();

			local defColour = loadstring("return " .. partInfo.cfg.RGBA)();
		
			if defColour and #defColour > 0 and defColour[i] then
				for k , v in pairs(defColour) do
					if v and #v == 4 then
						btnList[k].bHide = false;
						btnList[k].rgba = v;
					else
						btnList[k].bHide = true;
						btnList[k].rgba = nil;
						btnList[k].rgba = {};
					end
				end
				colourNum = colourNum + 1;
				btnObj:SetPoint("topleft", colourBlockBtnCon.PageUIName, "topleft", 0, y);
				btnObj:Show();
				y = y + topInterval + colourBlockBtnCon.btnH;

				local changeIcon = getglobal(btnName .. "ChangeIcon");
				changeIcon:Show();

				local colour = {};
				if partInfo.skin and partInfo.skin.Data and partInfo.skin.Data.DyeInfo
					and #partInfo.skin.Data.DyeInfo>0 and partInfo.skin.Data.DyeInfo[i]
					and #partInfo.skin.Data.DyeInfo[i] == 4 then

					local rgbColour = UIActorBodyManager:changeHSBToRGB(partInfo.skin.Data.DyeInfo[i][2],
						partInfo.skin.Data.DyeInfo[i][3],
						partInfo.skin.Data.DyeInfo[i][4]);
					if not rgbColour then
						break;
					end

					local rgbColourTable = JSON:decode(rgbColour);
					colour[1] = math.floor(rgbColourTable["r"] * 255);
					colour[2] = math.floor(rgbColourTable["g"] * 255);
					colour[3] = math.floor(rgbColourTable["b"] * 255);
					changeIcon:SetColor(colour[1], colour[2], colour[3]);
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

					btnList[i].rgba[1] = defColour[i][1];
					btnList[i].rgba[2] = colour[1];
					btnList[i].rgba[3] = colour[2];
					btnList[i].rgba[4] = colour[3];
					changeIcon:SetColor(colour[1], colour[2], colour[3]);
				end
			end
		end
	end
end

function ARStoreColourBlockBtnState(id)
	local colourBlockBtnCon = ARControl:GetColourBlockBtnCon();
	for i = 1, #colourBlockBtnCon.BtnList do
		local btnName = colourBlockBtnCon.PageUIName .. "Btn" .. i;
		if not HasUIFrame(btnName) then
			break;
		end

		local checked = getglobal(btnName .. "ChangeCheck");

		if ARControl:GetColourBlockBtnIndex() == i then
			checked:Show();
		else
			checked:Hide();
		end
	end
end


--色块按钮
function ARStoreColorBlockBtnTemplate_OnClick()
	-- IsSaveFlag = false;
	local clientID = this:GetClientID();
	print("ARStoreColorBlockBtnTemplate_OnClick",clientID)
	if clientID then
		ARControl:SetColourBlockBtnIndex(clientID)
		ARStoreColourBlockBtnState(clientID);

		AFStoreModulationBtn_OnClick();
	end
end

function ARStoreModulationFrameCloseBtn_OnClick()
	getglobal("ARStoreModulationFrame"):Hide();

end

function ARStoreHueSliderBar_OnMouseDown()
	ARControl:SetIsChangeValue(true);
end

function ARStoreHueSliderBar_OnMouseUp()
	ARControl:SetIsChangeValue(false);
end

function ARStoreSaturabilitySliderBar_OnMouseDown()
	ARControl:SetIsChangeValue(true);
end

function ARStoreSaturabilitySliderBar_OnMouseUp()
	ARControl:SetIsChangeValue(false);
end

function ARStoreLuminanceSliderBar_OnMouseDown()
	ARControl:SetIsChangeValue(true);
end

function ARStoreLuminanceSliderBar_OnMouseUp()
	ARControl:SetIsChangeValue(false);
end

--染色 设置 HSB
function SetARStorePartDyeInfo(seatID, partID, blockID, H, S, B)
	local seatAllPartInfo = ARControl:GetSeatAllPartInfo();
	local tempInfo = seatAllPartInfo[partID];

	if not tempInfo.skin then
		tempInfo.skin = {}
	end

	local skinInfo = tempInfo.skin
	local dyeInfo = nil;
	local colourInfo = {};

	if skinInfo.Data and skinInfo.Data.DyeInfo and next(skinInfo.Data.DyeInfo) ~= nil then
		tempInfo.skin.Data.DyeInfo = skinInfo.Data.DyeInfo;
	else 
		dyeInfo = {};
		if not skinInfo.Data or type(skinInfo.Data) ~= "table" then
			tempInfo.skin.Data = {};
		end
		tempInfo.skin.Data.DyeInfo = dyeInfo;
	end

	colourInfo[1] = blockID;
	colourInfo[2] = H;
	colourInfo[3] = S;
	colourInfo[4] = B;

	tempInfo.skin.Data.DyeInfo[blockID+1] = colourInfo;

	ARControl:SetSeatPartInfo(partID,tempInfo);
	local setAllPartInfo = ARControl:GetSeatAllPartInfo();
	print("SetARStorePartDyeInfo", setAllPartInfo)
end

--色相
function ARStoreHueSliderBar_OnValueChanged()
	if not ARControl:GetIsChangeValue() then
		return;
	end

	local value = this:GetValue();
	local width = math.floor(328*(value/100));
	local HSB = ARControl:GetColourBlockHSB();
	HSB[1] = value / 100;
	
	local avatarBody = UIActorBodyManager:getAvatarBody(99,false);
	--avatarBody:alterAvatarPartColor(HSB[1], HSB[2], HSB[3], 0, 0, 0);

	local colourBlockBtnCon = ARControl:GetColourBlockBtnCon();
	local ClothingPartTypeBtnCon = ARControl:GetClothingPartTypeBtnCon();
	local colourBlockBtnIndex = ARControl:GetColourBlockBtnIndex();

	local partUIID = ARControl:GetCloPartTypeBtnIndex();
	local partID = ClothingPartTypeBtnCon.BtnList[partUIID].partID;
	local seatSkinDef = ARControl:GetSeatPartInfo(partID)
	if seatSkinDef and seatSkinDef.cfg then
		local modelID = seatSkinDef.cfg.ModelID;
		local blockID = colourBlockBtnCon.BtnList[colourBlockBtnIndex].rgba[1];

		avatarBody:alterAvatarPartColor(HSB[1], HSB[2], HSB[3], partID, modelID, blockID);

	 	SetARStorePartDyeInfo(99, partID, blockID, HSB[1], HSB[2], HSB[3]);
	end
end


--饱和度
function ARStoreSaturabilitySliderBar_OnValueChanged()
	if 	not ARControl:GetIsChangeValue() then
		return;
	end
	
	local avatarBody = UIActorBodyManager:getAvatarBody(99,false);

	local value = this:GetValue();
	local width = math.floor(328*(value/100));
	local HSB = ARControl:GetColourBlockHSB();
	HSB[2] = value / 100; 
	--avatarBody:alterAvatarPartColor(HSB[1], HSB[2], HSB[3], 0, 0, 0);

	local colourBlockBtnCon = ARControl:GetColourBlockBtnCon();
	local ClothingPartTypeBtnCon = ARControl:GetClothingPartTypeBtnCon();
	local colourBlockBtnIndex = ARControl:GetColourBlockBtnIndex();

	local partUIID = ARControl:GetCloPartTypeBtnIndex();
	local partID = ClothingPartTypeBtnCon.BtnList[partUIID].partID;
	local seatSkinDef = ARControl:GetSeatPartInfo(partID)
	if seatSkinDef and seatSkinDef.cfg then
		local modelID = seatSkinDef.cfg.ModelID;
		local blockID = colourBlockBtnCon.BtnList[colourBlockBtnIndex].rgba[1];

		avatarBody:alterAvatarPartColor(HSB[1], HSB[2], HSB[3], partID, modelID, blockID);
		SetARStorePartDyeInfo(99, partID, blockID, HSB[1], HSB[2], HSB[3]);
	end
end

--明度
function ARStoreLuminanceSliderBar_OnValueChanged()
	if 	not ARControl:GetIsChangeValue() then
		return;
	end
	
	local avatarBody = UIActorBodyManager:getAvatarBody(99,false);

	local value = this:GetValue();
	local width = math.floor(328*(value/100));
	local HSB = ARControl:GetColourBlockHSB();
	HSB[3] = value / 100;
	--vatarBody:alterAvatarPartColor(HSB[1], HSB[2], HSB[3], 0, 0, 0);
	local colourBlockBtnCon = ARControl:GetColourBlockBtnCon();
	local ClothingPartTypeBtnCon = ARControl:GetClothingPartTypeBtnCon();
	local colourBlockBtnIndex = ARControl:GetColourBlockBtnIndex();

	local partUIID = ARControl:GetCloPartTypeBtnIndex();
	local partID = ClothingPartTypeBtnCon.BtnList[partUIID].partID;
	local seatSkinDef = ARControl:GetSeatPartInfo(partID)
	if seatSkinDef and seatSkinDef.cfg then
		local modelID = seatSkinDef.cfg.ModelID;
		local blockID = colourBlockBtnCon.BtnList[colourBlockBtnIndex].rgba[1];

		avatarBody:alterAvatarPartColor(HSB[1], HSB[2], HSB[3], partID, modelID, blockID);
		SetARStorePartDyeInfo(99, partID, blockID, HSB[1], HSB[2], HSB[3]);
	end
end

function ARStoreAcutanceSliderBar_OnValueChanged()
	local value = this:GetValue();
	local sharpness = math.floor(328*(value/100));

	local ARBody = UIActorBodyManager:getAvatarBody(99,false);
	--ARBody:alterModelSharpen(value/10);
end;

function AFStoreModulationBtn_OnClick()
	local partUIID = ARControl:GetCloPartTypeBtnIndex();
	local ClothingPartTypeBtnCon = ARControl:GetClothingPartTypeBtnCon();
	local partID = ClothingPartTypeBtnCon.BtnList[partUIID].partID;
	local clientID = this:GetClientID(); 
	local seatSkinDef = ARControl:GetSeatPartInfo(partID)

	local colourBlockBtnIndex = ARControl:GetColourBlockBtnIndex();

	if partID and seatSkinDef and seatSkinDef.skin and seatSkinDef.skin.Data and seatSkinDef.skin.Data.DyeInfo and next(seatSkinDef.skin.Data.DyeInfo) ~= nil then
	
		if seatSkinDef.skin.Data.DyeInfo[colourBlockBtnIndex] and #seatSkinDef.skin.Data.DyeInfo[colourBlockBtnIndex] == 4 then
			local H = seatSkinDef.skin.Data.DyeInfo[colourBlockBtnIndex][2]
			local S = seatSkinDef.skin.Data.DyeInfo[colourBlockBtnIndex][3]
			local B = seatSkinDef.skin.Data.DyeInfo[colourBlockBtnIndex][4]
			ARControl:SetColourBlockHSB(H,S,B)
		else
			ARControl:SetColourBlockHSB(0.5,0.5,0.5)
		end
	else
		ARControl:SetColourBlockHSB(0.5,0.5,0.5)
	end
			
	local HSB = ARControl:GetColourBlockHSB();
	getglobal("ARStoreModulationFrameModulationPanelSaturabilityBar"):SetValue(HSB[2] * 100)
	getglobal("ARStoreModulationFrameModulationPanelLuminanceBar"):SetValue(HSB[3] * 100);
	getglobal("ARStoreModulationFrameModulationPanelHueBar"):SetValue(HSB[1] * 100);
	
	local blockIndex = ARControl:GetColourBlockBtnIndex();
	getglobal("ARStoreModulationFrame"):SetPoint("topleft","ARStoreFrameClothingPage3Btn" .. blockIndex,"topleft",55,-23)
	getglobal("ARStoreModulationFrame"):Show();
end

function ARStoreStyleModulationCloseBtn_OnClick()
	ARControl:SetStyleTypeBtnIndex(0);
	ARStoreStyleTypeBtn_Layout();
	ARStoreStyleModulation_Layout();
end

function ARStroeFrameAnime_OnShow()
	getglobal("ARStoreFrameAnime"):SetBlendAlpha(0.7);

	ARStoreAnimeTypeBtn_Layout();
end

function ARStoreAnimeTypeBtn_Layout()
	local conTab = ARControl:GetAnimeFunBtnCon();
	if conTab.IsFirstShow then
		conTab.IsFirstShow = false;
		local btnH = conTab.btnH;
		local btnInterval = conTab.AboutInterval;
		local leftFrameName = conTab.FrameName;
		local height = conTab.TopInterval;

		for i = 1, #conTab.BtnList do
			local btnName = leftFrameName .. "Btn" .. i;
			if not HasUIFrame(btnName) then
				break;
			end

			local btnObj = getglobal(btnName);
			btnObj:SetPoint("top", leftFrameName .. "Plane", "top", 0, height);

			if conTab.BtnList[i].bHide then
				btnObj:Hide();
			else
				btnObj:Show();
				height = height + btnInterval + btnH;
			end
		end
	end

	for i = 1, #conTab.BtnList do 
		SetARStoreAnimeTypeBtn_State(i);
	end
end

function SetARStoreAnimeTypeBtn_State(index)
	local conTab = ARControl:GetAnimeFunBtnCon();
	local btnIndex = conTab.OptIndex;
	local frameName = conTab.FrameName;

	local btnName = frameName .. "Btn" .. index;
	if not HasUIFrame(btnName) then
		return;
	end
	local btnInfo = conTab.BtnList[index];
	local nameObj = getglobal(btnName .. "Name");
	local nameText = GetS(btnInfo.nameID);
	nameObj:SetText(nameText);

	local normal = getglobal(btnName .. "Normal");
	local checked = getglobal(btnName .. "Checked");

	if btnIndex == index then
		normal:Hide();
		checked:Show();
		nameObj:SetTextColor(141, 90, 51);
	else
		normal:Show();
		checked:Hide();
		nameObj:SetTextColor(255, 250, 220);
	end
end

function ARStoreFrameAnimeTypeBtnTemplate_OnClick()
	local index = this:GetClientID();
	local model = UIActorBodyManager:getAvatarBody(99, false);
	local animeCon = ARControl:GetAnimeFunBtnCon();
	
	local oldIndex = ARControl:GetAnimeTypeBtnIndex();
	if oldIndex and oldIndex ~= 0 then
		local oldAnimID = animeCon.BtnList[oldIndex].animeID;
		model:stopAnimBySeqId(oldAnimID);
		model:playAnimBySeqId(100100);
	end

	if ARControl:GetAnimeTypeBtnIndex() == index then
		ARControl:SetAnimeTypeBtnIndex(0);
	else
		ARControl:SetAnimeTypeBtnIndex(index);
		model:playAnimBySeqId(animeCon.BtnList[index].animeID);
	end

	ARStoreAnimeTypeBtn_Layout();
end

function ARStoreFrameStyle_OnShow()
	getglobal("ARStoreFrameStyle"):SetBlendAlpha(0.7);

	ARStoreStyleTypeBtn_Layout();
end

function ARStoreStyleTypeBtn_Layout()
	local conTab = ARControl:GetStyleFunBtnCon();
	if conTab.IsFirstShow then
		conTab.IsFirstShow = false;
		local btnH = conTab.btnH;
		local btnInterval = conTab.AboutInterval;
		local leftFrameName = conTab.FrameName;
		local height = conTab.TopInterval;

		for i = 1, #conTab.BtnList do
			local btnName = leftFrameName .. "Btn" .. i;
			if not HasUIFrame(btnName) then
				break;
			end

			local btnObj = getglobal(btnName);
			btnObj:SetPoint("top", leftFrameName .. "Plane", "top", 0, height);

			if conTab.BtnList[i].bHide then
				btnObj:Hide();
			else
				btnObj:Show();
				height = height + btnInterval + btnH;
			end
		end
	end

	for i = 1, #conTab.BtnList do 
		SetARStoreStyleTypeBtn_State(i);
	end
end

function SetARStoreStyleTypeBtn_State(index)
	local conTab = ARControl:GetStyleFunBtnCon();
	local btnIndex = conTab.OptIndex;
	local frameName = conTab.FrameName;

	local btnName = frameName .. "Btn" .. index;
	if not HasUIFrame(btnName) then
		return;
	end
	local btnInfo = conTab.BtnList[index];
	local nameObj = getglobal(btnName .. "Name");
	local nameText = GetS(btnInfo.nameID);
	nameObj:SetText(nameText);

	local normal = getglobal(btnName .. "Normal");
	local checked = getglobal(btnName .. "Checked");

	if btnIndex == index then
		normal:Hide();
		checked:Show();
		nameObj:SetTextColor(141, 90, 51);
	else
		normal:Show();
		checked:Hide();
		nameObj:SetTextColor(255, 250, 220);
	end
end

function ARStoreFrameStyleTypeBtnTemplate_OnClick()
	local index = this:GetClientID();
	if ARControl:GetStyleTypeBtnIndex() == index then
		ARControl:SetStyleTypeBtnIndex(0);
	else
		ARControl:SetStyleTypeBtnIndex(index);
	end

	ARStoreStyleTypeBtn_Layout();

	ARStoreStyleModulation_Layout();
end

function ARMessageBoxFrame1CloseBtn_OnClick()
	getglobal("ARMessageBoxFrame1"):Hide();
end

function ARStoreStyleModulation_Layout()
	local index = ARControl:GetStyleTypeBtnIndex();
	local modulation = getglobal("ARStoreFrameStyleModulation");
	if index == 1 or index == 0 then
		modulation:Hide();
	else
		modulation:Show();
		local hue = getglobal("ARStoreFrameStyleModulationHueBar");
		local Saturability = getglobal("ARStoreFrameStyleModulationSaturabilityBar");
		local Luminance = getglobal("ARStoreFrameStyleModulationBrightnessBar");
		local Acutance = getglobal("ARStoreFrameStyleModulationAcutanceBar");

		hue:SetValue(50);
		Saturability:SetValue(50);
		Luminance:SetValue(50);
		Acutance:SetValue(50);
	end
end

--[[
	临时数据 调试用 
]]
IsDrag = false;
IsRotate = false;
mx = 0;
my = 0;
mPosX = 0;
mPosY= 0;
isVertical = false;
firstClick = true;

function ARStoreFrameRotateView_OnMouseDown()
	IsDrag = false;
	IsRotate = false;
	flag = false;
	firstClick = true;
	InitModelViewAngle = getglobal("ARStoreFrameModelViewRole"):getModelAngle();
	mPosX = getglobal("ARStoreFrameModelViewRole"):getActorPosX();
	mPosY = getglobal("ARStoreFrameModelViewRole"):getActorPosY();
end

function ARStoreFrameRotateView_OnMouseMove()
	if ARControl:GetSeatType() == 2 and IsDrag then
		local modelView = getglobal("ARStoreFrameModelViewRole");
		modelView:setActorPosition((arg3 - mx) / 2 , (20 - (arg4 - my)) / 2, -320);
		return;
	end

	local posX = getglobal("ARStoreFrameModelViewRole"):getActorPosX();
	local posY = getglobal("ARStoreFrameModelViewRole"):getActorPosY();

	local height = 	 getglobal("ARStoreFrameModelViewRole"):GetRealHeight()
	local width =  getglobal("ARStoreFrameModelViewRole"):GetRealWidth();

	-- if (math.abs(arg3 - mPosX) > 10 or math.abs(arg4 - mPosY) > 10) and arg1 > posX-170 and arg1 < posX+170 and arg2 > posY-410 and arg2 < posY+30 then
	-- 	local angleX = (arg1 - arg3)/2;
	-- 	local angleY = (arg2 - arg4)/4;

	-- 	angleX = angleX + InitModelViewAngle.xAngle;
	-- 	angleY = angleY + InitModelViewAngle.yAngle;
	-- 	getglobal("ARStoreFrameModelViewRole"):setModelAngle(true,angleX,angleY,0);
	-- 	IsRotate = true;
	-- end
	print("ARStoreFrameRotateView_OnMouseMove",arg4,arg3,mPosY,mPosX)
	if firstClick and math.abs(arg4 - arg2)>math.abs(arg3 - arg1) then
		isVertical = true;
		firstClick = false;
	elseif firstClick and math.abs(arg4 - arg2)<math.abs(arg3 - arg1) then
		isVertical = false;
		firstClick = false;
	end

	if ARControl:GetSeatType() == 2 and isVertical == true and arg1 > posX-height and arg1 < posX+height and arg2 > posY-width and arg2 < posY+width then
		if ARControl:GetSeatType() == 1 then
			return;
		end

		local angleY = (arg2 - arg4)/4;
		angleY = angleY + InitModelViewAngle.yAngle;
		getglobal("ARStoreFrameModelViewRole"):setModelAngle(true,InitModelViewAngle.xAngle,angleY,0);
		IsRotate = true;

		local angle = {};
		angle[1] = InitModelViewAngle.xAngle;
		angle[2] = angleY;
		angle[3] = 0;
		ARControl:SetRotateAngle(angle);
	elseif isVertical == false and arg1 > posX-height and arg1 < posX+height and arg2 > posY-width and arg2 < posY+width then
		local angleX = (arg1 - arg3)/2;
		angleX = angleX + InitModelViewAngle.xAngle;
		getglobal("ARStoreFrameModelViewRole"):setModelAngle(true,angleX,InitModelViewAngle.yAngle,0);
		IsRotate = true;
		local angle = {};
		angle[1] = angleX;
		angle[2] = InitModelViewAngle.yAngle;
		angle[3] = 0;
		ARControl:SetRotateAngle(angle);
	end
end

function ARStoreFrameDragBtn_OnMouseDownUpdate()
	if arg1 < 1 then 
		return 
	end

	if not IsRotate then
		if IsDrag then
			IsRotate = false;
			IsDrag = true;
		else
			IsRotate = false;
			IsDrag = true;
			my = arg4;
			mx = arg3;
		end
	end
end

function ARStoreFrameDragBtn_OnMouseMove()

end

function ARStoreFrameDragBtn_OnMouseDown()

end

function ARStoreFrameDragBtn_OnMouseUp()
	IsDrag = false;
	IsRotate = false;
	isVertical = false;
	firstClick = true;
end

function ARStoreFrameDragBtn_OnMouseMove()
	local posX = getglobal("ARStoreFrameModelViewRole"):getActorPosX();
	local posY = getglobal("ARStoreFrameModelViewRole"):getActorPosY();
	local modelView = getglobal("ARStoreFrameModelViewRole");
	modelView:setActorPosition(0, 20, -320);
end

function ARStoreFrameBottomResetBtn_OnClick()
	local modelView = getglobal("ARStoreFrameModelViewRole");
	modelView:setCameraWidthFov(40);
	modelView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	modelView:setActorPosition(20, 40, -320);

	local model = UIActorBodyManager:getAvatarBody(99, false);
	model:setScale(1.4);

	getglobal("ARStoreFrameModelViewRole"):setModelAngle(true, 0, 0, 0);

	model:playAnim(100100);
	ARControl:SetAnimeTypeBtnIndex(0);
	ARControl:SetLeftTypeBtnIndex(0);
end

function SetCameraLocation(angleX, angleY, angleZ)
	local modelView = getglobal("ARStoreFrameModelViewRole");
	modelView:setCameraWidthFov(40);
	modelView:setCameraLookAt(angleX, angleY, angleZ, 0, 128, 0);
end
--ar截图分享
function ARScreenshotShare()
	if not(ClientMgr.isPC and ClientMgr:isPC()) then 
		getglobal("UnlockRoleShowFrame"):Show();
		getglobal("ShareOnGetItem"):Show();

		getglobal("UnlockRoleShowFrameBkg"):Hide();
		getglobal("UnlockRoleShowFrameBkg"):Hide();
		getglobal("UnlockRoleShowFrameTitle"):Hide();
		getglobal("UnlockRoleShowFrameConfirmBtn"):Hide();
		getglobal("UnlockRoleShowFrameDesc"):Hide();

		local info = ARControl:GetSeatInfo();
		if info.name == "default" or info.name == GetS(9255) then
			getglobal("UnlockRoleShowFrameName"):SetText(GetS(9001));
		else
			getglobal("UnlockRoleShowFrameName"):SetText(info.name);
		end
		
		if info.skin[1] ~= nil then
			if info.skin[1].cfg.Sex == 0 or info.skin[1].cfg.Sex == 1 then
				getglobal("ShareOnGetItemShareTitleTitle1"):SetText(GetS(1514));
			elseif info.skin[1].cfg.Sex == 2 then
				getglobal("ShareOnGetItemShareTitleTitle1"):SetText(GetS(1515));
			end
		else
			getglobal("ShareOnGetItemShareTitleTitle1"):SetText(GetS(1514));
		end
		local  RideViewScale = 0.7;
		local UnlockRoleShowFrameView = getglobal("UnlockRoleShowFrameView");
		local horse = AvatarShareControl:GetSeatModel();
		horse:stopAnim(0);
		horse:attachUIModelView(UnlockRoleShowFrameView, 0, false);
		horse:setScale(1.0*RideViewScale);		
	else
		MiniwShare("","");
	end 
end
function ARStoreFrameBottomShareBtn_OnClick()
	if ARControl:GetSeatType() == 1 then
		SetShareScene("Custom")
	elseif ARControl:GetSeatType() == 2 then
		SetShareScene("AR")
	end

	-- ARStoreFrameBottomHideBtn_OnClick();
	-- getglobal("ARStoreFrameBottom"):Hide();
	-- getglobal("ARShareTagFrame"):Show();
	AvatarShareControl:SetSeatInfo(ARControl:GetSeatInfo());
	snapshotType = 4;

	local tShareParams = {}
	tShareParams.shareType = 5;
	tShareParams.avatarId = AvatarShareControl:GetSeatID();
	tShareParams.seatInfo = AvatarShareControl:SeatInfoTailor(ARControl:GetSeatInfo());
	print("ARStoreFrameBottomShareBtn_OnClick(): tShareParams.seatInfo = ", tShareParams.seatInfo);
	SetMiniShareParameters(tShareParams);

	ARScreenshotShare();
end


function ARStoreFrameBottomHideBtn_OnClick()
	if ARControl:GetBottomBtnHideState() then
		ARStoreFrameShowView();
	else
		ARStoreFrameHideView();
	end
end

function ARStoreFrameHideView()
	ARControl:SetBottomBtnHideState(true)
	getglobal("ARStoreFrameTop"):Hide();
	getglobal("ARStoreFrameLeftFrame"):Hide();
	getglobal("ARStoreFrameHelpBtn"):Hide();
	getglobal("ARStoreFrameCloseBtn"):Hide();
	getglobal("ARStoreFrameBottomScaleBtn"):Hide();

	local leftTypeIndex = ARControl:GetLeftTypeBtnIndex()
	if leftTypeIndex and leftTypeIndex > 0 then
		local btnTypeObj = getglobal(ARControl:GetLeftTypeBtnCon().BtnList[leftTypeIndex].page);
		btnTypeObj:Hide();
	end

	-- getglobal("ARStoreFrameBottomHideBtnNormal"):SetTexUV("sdjm_icon_xianshi");
	-- getglobal("ARStoreFrameBottomHideBtnPushedBG"):SetTexUV("sdjm_icon_xianshi");
	local hideBtn = getglobal("ARStoreFrameHideBtn");
	hideBtn:SetPoint("right","ARStoreFrame","left",35,0);
	getglobal("ARStoreFrameHideBtnNormal"):SetAngle(180);
	getglobal("ARStoreFrameHideBtnPushedBG"):SetAngle(180);
	getglobal("ARStoreFrameCreatName"):Hide();
end

function ARStoreFrameShowView()
	ARControl:SetBottomBtnHideState(false)
	getglobal("ARStoreFrameTop"):Show();
	getglobal("ARStoreFrameLeftFrame"):Show();
	getglobal("ARStoreFrameHelpBtn"):Show();
	getglobal("ARStoreFrameCloseBtn"):Show();
	getglobal("ARStoreFrameBottom"):Show();

	local leftTypeIndex = ARControl:GetLeftTypeBtnIndex()

	if leftTypeIndex and leftTypeIndex > 0 then
		local btnTypeObj = getglobal(ARControl:GetLeftTypeBtnCon().BtnList[leftTypeIndex].page);
		btnTypeObj:Show();
	end

	if ARControl:GetSeatType() == 1 then
		getglobal("ARStoreFrameCreatName"):Show();
		getglobal("ARStoreFrameBottomScaleBtn"):Show();
	end

	local bottomBtnObj = getglobal("ARStoreFrameBottom");
	if not bottomBtnObj:IsShown() then
		bottomBtnObj:Show();
	end;

	-- getglobal("ARStoreFrameBottomHideBtnNormal"):SetTexUV("sdjm_icon_yincang");
	-- getglobal("ARStoreFrameBottomHideBtnPushedBG"):SetTexUV("sdjm_icon_yincang");
	local hideBtn = getglobal("ARStoreFrameHideBtn");
	hideBtn:SetPoint("left","ARStoreFrameLeftFrame","right",0,0);

	getglobal("ARStoreFrameHideBtnNormal"):SetAngle(0);
	getglobal("ARStoreFrameHideBtnPushedBG"):SetAngle(0);
end

function ARStoreFrameClearSkinBtn_OnClick()
	MessageBox(5, GetS(1518), function(btn)
		if btn == 'left' then 	--确认
			local model = UIActorBodyManager:getAvatarBody(99, false);
			local bodyType = model:getBodyType();
			for i=1,10 do
				if i == 2 then
					model:exchangePartFace(7, 2, false, nil);
				elseif i == 9 then
					local modelView = getglobal("ARStoreFrameModelViewRole");
					model:stopEffectParticle(false);
				else
					model:hideAvatarPartModel(i);	
				end
			end

			ARControl:ClearSeatPartInfo()

			if bodyType == 3 then
				SetDefaultAvatarModel(model);
				SetDefaultPartInfo();
			end

			ARControl:SetCloPartInfoBtnIndex(0);
			ARControl:SetColourBlockBtnIndex(0);

			ARStorePartList_Layout();
			ARStoreColourBlockBtnList_Layout();
		elseif btn == 'right' then 	--取消
			
		end
	end)
end

function ARStoreFramePartBtnTemplate_OnClick()
	-- IsSaveFlag = false;
	local UIID = this:GetClientID();
	local PartUIID = ARControl:GetCloPartTypeBtnIndex();
	local modelID = UIIDGetAvatarPartModelID(UIID, PartUIID);
	local partID = GetAvatarPartID(modelID);

	if not modelID or not partID then
		return
	end

	if ARControl:GetCloPartInfoBtnIndex() ~= UIID then
		ARControl:SetCloPartInfoBtnIndex(UIID);
	end

	ARControl:GetCloPartInfoBtnIndex(UIID);

	local modelFilePath = nil
	modelFilePath = "data/http/productions/1000_" .. modelID.. "/" .. modelID .. g_AvatarPartInfo_Table.Official.ServerInfo[partID].Format
	if not modelFilePath or not gFunc_isStdioFileExist(modelFilePath) then
		ShowGameTips(GetS(9261), 3)
		return
	end

	ARModelAddPart(partID, modelID)
	ARStoreColourBlockBtnList_Layout();
end

function ARModelAddPart(partID, modelID)
	if not VerifyPartID(partID) or not VerifyModelID(modelID) or modelID <= 5 then
		return nil
	end

	local partInfo = GetServerAvatarPartInfo(partID, modelID)
	if not partInfo then
		return;
	end

	local oldModelID = ARControl:GetSeatPartModelID(partID);

	if not oldModelID or not VerifyModelID(modelID) then
		oldModelID = 0;
	end	
	
	local pointModel = UIActorBodyManager:getPointBody(false);
	local model = UIActorBodyManager:getAvatarBody(99, false);
	local bodyType = model:getBodyType();
	local texture = ARControl:GetTexturePath();
	--取消
	if oldModelID == modelID then
		if partID == 2 then
			model:exchangePartFace(modelID, partID, false, texture);
		elseif partID == 9 then
			local modelView = getglobal("ARStoreFrameModelViewRole");
			pointModel:stopEffectParticle(false);
		else
			model:hideAvatarPartModel(partID);
		end

		if bodyType == 3 then
			avatarPartSwitch[partID](model);
		end
		
		ARControl:SetSeatPartInfo(partID, nil);
		ARControl:UpPartUIState(oldModelID);
		return;
	end

	for k, v in pairs(ARControl:GetSeatAllPartInfo()) do
		if v.cfg and v.cfg.ShieldID and #v.cfg.ShieldID > 0 then
			local shieldID = loadstring("return " .. v.cfg.ShieldID)();
			for i = 1, #shieldID do
				if shieldID[i] and type(shieldID[i]) == "number" and shieldID[i] > 0 and shieldID[i] <= 10 and shieldID[i] == partID then
					print("ARModelAddPart2", shieldID[i], partID);
					if partID == 2 then
						model:exchangePartFace(v.cfg.ModelID, v.cfg.Part, true, texture);
					else
						model:hideAvatarPartModel(v.cfg.Part);
					end	

					if bodyType == 3 then
						avatarPartSwitch[v.cfg.Part](model);
						for j = 1, #shieldID do
							avatarPartSwitch[shieldID[j]](model);
						end
					end

					ARControl:SetSeatPartInfo(v.cfg.Part, nil);
				end
			end
		end
	end

	if partInfo.cfg.ShieldID and #partInfo.cfg.ShieldID > 0 then
		local shieldID = loadstring("return " .. partInfo.cfg.ShieldID)();
		for i = 1, #shieldID do
			if shieldID[i] and type(shieldID[i]) == "number" and shieldID[i] > 0 and shieldID[i] <= 10 then
				if shieldID[i] == 2 then
					model:exchangePartFace(partInfo.cfg.ModelID, shieldID[i], true, texture);
				else
					model:hideAvatarPartModel(shieldID[i]);
				end	

				if bodyType == 3 then
					avatarPartSwitch[shieldID[i]](model);
				end
			end
		end
	end

	ARControl:SetSeatPartInfo(partID, partInfo);

	if partID == 2 then
		model:exchangePartFace(modelID, partID, true, texture);
	elseif partID == 9 then
		local modelView = getglobal("ARStoreFrameModelViewRole");
		pointModel:stopEffectParticle(false);
		pointModel:playEffectParticle(modelID, modelView, -100, 40, -320);
	else
		model:addAvatarPartModel(modelID, partID);
	end	

	ARControl:UpPartUIState(oldModelID);
	ARControl:UpPartUIState(modelID);
end

--[[]]
function ARPhotographBtn_OnClick()
	if ARControl:GetOverloadTag() then
		local storeUIState = ARControl:GetStoreUIState();
		ARControl:SetLeftTypeBtnIndex(storeUIState.LeftBtnIndex);

		if storeUIState.LeftBtnIndex == 1 then
			ARControl:SetCloPartTypeBtnIndex(storeUIState.ClothingFunBtnIndex);
			ARControl:SetCloPartInfoBtnIndex(storeUIState.PartBtnIndex);
			ARControl:SetColourBlockBtnIndex(storeUIState.ColourBlockBtnIndex);
		elseif storeUIState.LeftBtnIndex == 2 then
			ARControl:SetAnimeTypeBtnIndex(storeUIState.AnimeFunBtnIndex);
		elseif storeUIState.LeftBtnIndex == 3 then
			ARControl:SetStyleTypeBtnIndex(storeUIState.StyleFunBtnIndex);
		end

		ARControl:SetSeatInfo(storeUIState.SeatInfo);

		InitARStoreFrame(4);
		ARControl:SetTexturePath(storeUIState.TexturePath);
		UIActorBodyManager:resetAcotorTexture(99, storeUIState.TexturePath);
		
		local modelView = getglobal("ARStoreFrameModelViewRole");
		local model = UIActorBodyManager:getAvatarBody(99, false);
		model:setScale(storeUIState.ModelScale);

		modelView:setModelAngle(true,storeUIState.RotateAngle[1], storeUIState.RotateAngle[2], storeUIState.RotateAngle[3]);
		modelView:setActorPosition(storeUIState.ModelPoint[1], storeUIState.ModelPoint[2], storeUIState.ModelPoint[3]);
		
		for k, v in pairs(storeUIState.SeatInfo.skin) do
			if v.cfg and v.cfg.ModelID then
				local modelID = tonumber(v.cfg.ModelID);
				local partID = tonumber(v.cfg.Part);
				if v.cfg.Part == 2 then
					model:exchangePartFace(modelID, partID, true);
				elseif v.cfg.Part == 9 then
					model:playEffectParticle(modelID, modelView, -70, 20, -320);
				else
					model:addAvatarPartModel(modelID, partID);
				end
			end
		end
	else
		if ClientMgr:isPC() then
			local path = "data/7.png";
			if gFunc_isStdioFileExist(path) then
				ClientMgr:onTakeARAvatar(path);
			else
				SkipCameraBtn_OnClick();
			end
		else
			-- m_bIsArStoreFrameOnShow = false;
			ClientMgr:takeARCameraAvatar("");
		end
	end
end

function SetDefaultPartInfo()
	local info;
	info = GetServerAvatarPartInfo(1,2)
	ARControl:SetSeatPartInfo(1, info);

	info = GetServerAvatarPartInfo(4,3)
	ARControl:SetSeatPartInfo(4, info);

	info = GetServerAvatarPartInfo(6,4)
	ARControl:SetSeatPartInfo(6, info);
end

function SkipCameraBtn_OnClick()
	InitARStoreFrame(3);

	local model = UIActorBodyManager:getAvatarBody(99, false);
	SetDefaultPartInfo();
	SetDefaultAvatarModel(model);
	ARStoreFrameBottomResetBtn_OnClick();
end

function SetARModelTexture(texturePath)	
	if texturePath ~= nil then 
		ClientMgr:testForLogcat("SetARModelTexture"..texturePath);
	end

	if texturePath and gFunc_isStdioFileExist(texturePath) then
		--InitARStoreFrame(4);
		ARControl:SetTexturePath(texturePath);
		UIActorBodyManager:resetAcotorTexture(99, nil);
		ClientMgr:testForLogcat("SetARModelTexture1");
	else
		--InitARStoreFrame(3);
		ClientMgr:testForLogcat("SetARModelTexture2");
	end
end

function InitARStoreFrame(bodeType)
	getglobal("ARStoreFrame"):Show();
	ARStoreFrameLeftBtn_Layout();
	ARStoreFrameShowView();

	local modelView = getglobal("ARStoreFrameModelViewRole");
	modelView:setCameraWidthFov(40);
	modelView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	modelView:setActorPosition(0, 40, -320);

	local model = UIActorBodyManager:getAvatarBody(99, false);
	model:addAnimModel(2);
	model:attachUIModelView(modelView, 0, false);
	model:setScale(1.4);
	model:setBodyType(bodeType);
end

------------------这里写的看着累 改改改-------------------
function ResetTempSeatInfo()
	local ARStoreSavePartInfoBtnCon = ARControl:GetARStoreSavePartInfoBtnCon();
	local partUiInfo = ARStoreSavePartInfoBtnCon.partUiInfo;
	for i = 1, #partUiInfo do
		partUiInfo[i].partInfoList = nil;
		partUiInfo[i].partInfoList = {};
	end
	local modelIDList = ARControl:GetSeatModelAllID();
	UpdatePartServerInfo(modelIDList);
	for k, v in pairs(modelIDList) do
		if v > 5 and v ~= 7 then
			local partId = GetAvatarPartID(v)
			local partInfo = GetServerAvatarPartInfo(partId, v)
			if partInfo.skin and partInfo.skin.ExpireTime and not PartIsExpire(partInfo.skin.ExpireTime) then
				ARControl:SetARStoreSavePartUiInfo(2,partInfo)
			else
				ARControl:SetARStoreSavePartUiInfo(1,partInfo)
			end
		end
	end
end

function UpdateARStoreSaveFrameInfo()
		--迷你豆
	local beanNum = AccountManager:getAccountData():getMiniBean();
	getglobal("ARStoreSaveFrameMiniBeanFont"):SetText(beanNum);

	--迷你币
	local num = AccountManager:getAccountData():getMiniCoin();
	getglobal("ARStoreSaveFrameMiniCoinFont"):SetText(num);
end

function ARStoreSaveFrame_Layout()
	local ARStoreSavePartInfoBtnCon = ARControl:GetARStoreSavePartInfoBtnCon();
	local xLocation = 0;
	local yLocation = 0;
	local row = 1;
	local col = 1;
	local width = ARStoreSavePartInfoBtnCon.btnW;
	local height = ARStoreSavePartInfoBtnCon.btnH;
	local leftInterval = ARStoreSavePartInfoBtnCon.LeftInterval;
	local topInterval = ARStoreSavePartInfoBtnCon.TopInterval;
	local totalY = 30;
	local frameName = ARStoreSavePartInfoBtnCon.FrameName;

	local  startID = 1;
	local  endID = 27;

	local pageUIName = frameName .. "Page";
	local planeUIName = pageUIName .. "Plane";
	local planeObj = getglobal(planeUIName);
	local partUiInfo = ARControl:GetARStoreSavePartUiInfo();

	for j =1, #partUiInfo do
		if j == 2 then
			height = 150;
		end
		local grop = partUiInfo[j];
		local titleName = GetS(partUiInfo[j].nameID);
		local gropUIName = pageUIName.."Grop"..j;
		local gropObj = getglobal(gropUIName);
		gropObj:Hide()
		if #grop.partInfoList > 0 then
			local gropTitle = getglobal(gropUIName.."Title");
			planeObj:Show();
			gropObj:Show();	
			gropTitle:SetText(titleName);
			for k, v in pairs(grop.partInfoList) do
				print("kkkkkkkkkkk",k);
				local partFrameName = gropUIName .. "Part" ..k;
				if not HasUIFrame(partFrameName) then
					break;
				end
				local partFrameObj = getglobal(partFrameName);
				partFrameObj:Show();
				row = math.floor((k - 1) / 5);
				col = (k - 1) % 5;
				xLocation = col * width  + leftInterval;
				yLocation = row * height  + topInterval;
				partFrameObj:SetPoint("topleft", gropUIName, "topleft", xLocation, yLocation);
				-- t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[j].partInfoList[k]["UIID"] = k;
				ARControl:SetSavePartUiInfoUIID(j,k);
				-- NewStoreFrameAvatarSkin_UpdateSignalSkinItem(partFrameObj, v.cfg);
				ARControl:UpdateSignalPartState(partFrameObj,v.cfg);
			end
			local gropWidth = 850;
			local gropHeight = yLocation + height;
			Log("gropWidth = " .. gropWidth .. ", gropHeight = " .. gropHeight);
			gropObj:SetSize(gropWidth, gropHeight);
			gropObj:SetPoint("topleft", planeUIName, "topleft", 0, totalY);
			totalY = totalY + gropHeight;
		end
	end

	local planeObj = getglobal(planeUIName);
	local frameObj = getglobal(pageUIName);
	local partFrameWidth = frameObj:GetRealWidth();
	local partFrameHeight = frameObj:GetRealHeight();
	
	if totalY < partFrameHeight then totalY = partFrameHeight end;
	planeObj:SetSize(partFrameWidth, totalY);
end

function ARStoreSaveFrame_OnShow()
	UpdateARStoreSaveFrameInfo()
	ARStoreSaveFrame_Layout();
end

function ARStoreSaveFrame_OnHide()
	for i = 1, 10 do
		local partFrameName = "ARStoreSaveFramePageGrop1Part" .. i;
		if not HasUIFrame(partFrameName) then
			break;
		end
		local partFrameObj = getglobal(partFrameName);					
		partFrameObj:Hide();
	end

	for i = 1, 10 do
		local partFrameName = "ARStoreSaveFramePageGrop2Part" .. i;
		if not HasUIFrame(partFrameName) then
			break;
		end
		local partFrameObj = getglobal(partFrameName);					
		partFrameObj:Hide();
	end
end

function SaveARStorePartInfo()
	local seatType = ARControl:GetSeatType();
	local info = ARControl:GetSeatInfo();
	local seatID = nil;
	local code = -1;
	if seatType == 1 then
		info["texture"] = "";
		info.scale = 0.9 +  string.format("%.1f", getglobal("ARStoreFrameBottomModelScaleBar"):GetValue() / 50) * 0.1;
		info.name = getglobal("ARStoreFrameCreatNameNameEdit"):GetText();

		seatID = SeatInfoControl:GetCustomizationSeatID();
		print("SaveARStorePartInfo", seatID, info);
		code = SeatInfoControl:GetAvatarSeatCon():SaveSeatInfo(seatID, info);
		if code == 0 then
			ARStoreFrameCloseBtn_OnClick(1);
			NewStoreFrameSkin_OpenMySkin(2);
		end
	elseif seatType == 2 then
		info["texture"] = "";
		info.scale = 1;
		info.name = GetS(9255);

		local texturePath = ARControl:GetTexturePath();
		if gFunc_isStdioFileExist(texturePath) then
			info.texture = texturePath;
		end
		seatID = SeatInfoControl:GetARSeatCon():GetNullSeatID();
		code = SeatInfoControl:GetARSeatCon():SaveSeatInfo(seatID, info);
	end

	if code == 0 then
		ShowGameTips(GetS(20224), 3);
	else
		ShowGameTips(GetS(3941), 3);
	end
end

function ARStoreFrameSaveBtn_OnClick()
	local partUiInfo = ARControl:GetARStoreSavePartUiInfo();
	print("ARStoreFrameSaveBtn_OnClick1", partUiInfo);
	ResetTempSeatInfo();
	if #(partUiInfo[1].partInfoList) <= 0 then
		SaveARStorePartInfo();
	else
		getglobal("ARStoreSaveFrame"):Show();
	end
end

function ARStoreFrameRephotographBtn_OnClick()
	CloseClickSource = 2;
	getglobal("ARMessageBoxFrame1"):Show();
	local text = GetS(20256);
	getglobal("ARMessageBoxFrame1CentreFrameDesc"):SetText(text, 98, 65, 48);
	getglobal("ARMessageBoxFrame1CentreFrameLeftBtnName"):SetText(GetS(969));
	getglobal("ARMessageBoxFrame1CentreFrameRightBtnName"):SetText(GetS(970));
end

function ARStoreSaveFrameCloseBtn_OnClick()
	getglobal("ARStoreSaveFrame"):Hide();
end

function ARStoreSaveFrameLeftBtn_OnClick()
	local flag = false;
	UpdateWishListData();
	if #t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[1].partInfoList > 0 then
		local partInfoList = t_AvatarStoreTempSeta.partUiInfo[1].pageConfig.Grop[1].partInfoList

		if #partInfoList>t_AvatarStoreWishListSeat.allSeatNum-t_AvatarStoreWishListSeat.usedSeatNum then
			ShowGameTips(GetS(9272), 3)
		else
			for i = 1, #partInfoList do
				local modelID = partInfoList[i].cfg.ModelID;
				print("ARStoreSaveFrameLeftBtn_OnClick()",modelID)
				if not Whetherhaspart(modelID) then
					WishAddPart(modelID);
					flag = true;
				end
			end
			if flag == false then
				ShowGameTips(GetS(9281), 3)
			else			
				getglobal("ARStoreSaveFrame"):Hide();
				ShowGameTips(GetS(9282), 3)
			end
		end
	end
end

function ARStoreSaveFrameRighBtn_OnClick()
	local tips = GetS(611);
	local costName = GetS(74);
	local costId = 10002;
	t_AvatarStoreTempBuy.Uin = {};
	t_AvatarStoreTempBuy.ModelID = {};
	t_AvatarStoreTempBuy.Name = {};


	local partUiInfo = ARControl:GetARStoreSavePartUiInfo()
	-- local modelID = partUiInfo[1].partInfoList[id].cfg.ModelID;
	-- local partId = GetAvatarPartID(modelID);

	if #partUiInfo[1].partInfoList > 0 then
		local curMiniCoin = 0;
		local curMiniBean = 0;
		local text = "";
		local lineNum = 0;
		local partInfoList = partUiInfo[1].partInfoList
		for k, v in pairs(partInfoList) do
			local modelID = v.cfg.ModelID;
			local partID = GetAvatarPartID(modelID);
			local partInfo = GetServerAvatarPartInfo(partID,modelID);
			local costType = partInfo.cfg.CostType;
			local skinName = GetS(partInfo.cfg.Name) .. "("..tips..")";

			if costType == 0 then
			elseif costType == 1 then
			elseif costType == 2 then
				costName = GetS(74);
				curMiniCoin = curMiniCoin + partInfo.cfg.Num;
				text = text .. GetS(9254, skinName, costName, partInfo.cfg.Num);
				lineNum = lineNum + 1;
			elseif costType == 3 then
			elseif costType == 4 then
				costName = GetS(372);
				curMiniBean = curMiniBean + partInfo.cfg.Num;
				text = text .. GetS(9254, skinName, costName, partInfo.cfg.Num);
				lineNum = lineNum + 1;
			elseif costType == 5 then

			end

			t_AvatarStoreTempBuy["Uin"][k] = partInfo.cfg.Uin;
			t_AvatarStoreTempBuy["PartID"][k] = partInfo.cfg.Part;
			t_AvatarStoreTempBuy["ModelID"][k] = partInfo.cfg.ModelID;
			t_AvatarStoreTempBuy["Name"][k] = partInfo.cfg.Name;
		end

		local hasMiniCoin = AccountManager:getAccountData():getMiniCoin();
		local hasMiniBean = AccountManager:getAccountData():getMiniBean();

		local buyDesc = GetS(9249, text);
		local hight = 38 * lineNum +70;
		getglobal("AvatarStoreMsgboxFrameChenDi2"):SetHeight(45 * lineNum + 100);
		getglobal("AvatarStoreMsgboxFrameChenDi1"):SetHeight(42 * lineNum + 280);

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

	end
end


function ARStoreFramePartListBtnTemplate_OnMouseEnter()
	ShowARStoreTipsFrame(this:GetClientID(), this:GetParentFrame():GetClientID())
end

function ARStoreFramePartListBtnTemplate_OnMouseLeave()
	getglobal("ARStoreTipsFrame"):Hide();
end

function ShowARStoreTipsFrame(clientID, parentID)
	local addHeight = 0;
	local partUiInfo = ARControl:GetARStoreSavePartUiInfo()
	print("ShowARStoreTipsFrame",partUiInfo);
	local modelID =  partUiInfo[parentID].partInfoList[clientID].cfg.ModelID;
	local partID = GetAvatarPartID(modelID)

	local partInfo = GetServerAvatarPartInfo(partID, modelID);
	if not partInfo then
		return;
	end

	getglobal("ARStoreTipsFrameName"):SetText(GetS(partInfo.cfg.Name));
	local  iconId = 10002; 
	local costType = partInfo.cfg.CostType
	local coinDesc = partInfo.cfg.Num;
	local icon = getglobal("ARStoreTipsFrameCostIcon");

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
		getglobal("ARStoreTipsFrameCostIcon"):Show();
		SetItemIcon(getglobal("ARStoreTipsFrameCostIcon"), iconId);
	else
		getglobal("ARStoreTipsFrameCostIcon"):Hide();
	end
	getglobal("ARStoreTipsFrameCost"):SetText(coinDesc);
	local desc = "表格Desc字段没填";
	if partInfo.cfg.Desc ~= "" then
		desc = GetS(tonumber(partInfo.cfg.Desc));
	end
	getglobal("ARStoreTipsFrameDesc"):SetText(desc);
	addHeight  = getglobal("ARStoreTipsFrameDesc"):GetTextExtentHeight(desc);

	getglobal("ARStoreTipsFrameDesc"):SetHeight(addHeight+5);
	addHeight = addHeight + 10;

	getglobal("ARStoreTipsFrameExperience"):SetText("");
	if partInfo.skin and partInfo.skin.Tag == 4 then
		local curTime = AccountManager:getSvrTime();
		local limitTime = partInfo.skin.ExpireTime - curTime;
		if partInfo.skin.ExpireTime > 0 and curTime < partInfo.skin.ExpireTime then	
			local day = math.floor(limitTime/86400);
			local hour = math.floor((limitTime%86400)/3600);
			local minute = math.floor((limitTime%3600)/60);
			getglobal("ARStoreTipsFrameExperience"):SetText(GetS(9247,day,hour,minute));
			addHeight = addHeight + 32;
		end
	end

	getglobal("ARStoreTipsFrameLimit"):SetText("");
	if partInfo.cfg.Tag == 1 then
		--限时
		local curTime = AccountManager:getSvrTime();
		local limitTime = partInfo.cfg.EndTime - curTime;
		if partInfo.cfg.BeginTime > 0 and curTime < partInfo.cfg.EndTime and curTime > partInfo.cfg.BeginTime then
			local day = math.floor(limitTime/86400);
			local hour = math.floor((limitTime%86400)/3600);
			local minute = math.floor((limitTime%3600)/60);
			getglobal("ARStoreTipsFrameLimit"):SetText(GetS(9248,day,hour,minute));
			addHeight = addHeight + 32;
			if getglobal("ARStoreTipsFrameExperience"):GetText() == "" then
				getglobal("ARStoreTipsFrameLimit"):SetPoint("topleft", "ARStoreTipsFrameExperience", "topleft", 0, 0);
			else
				getglobal("ARStoreTipsFrameLimit"):SetPoint("topleft", "ARStoreTipsFrameExperience", "topleft", 0, 32);
			end
		end
	end

	--LLDO:设置位置.
	local tipFrame = getglobal("ARStoreTipsFrame");
	local leftArrow = getglobal("ARStoreTipsFrameArrow");
	local rightArrow = getglobal("ARStoreTipsFrameRightArrow");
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

	getglobal("ARStoreTipsFrame"):SetHeight(115+addHeight);
	getglobal("ARStoreTipsFrame"):Show();

end

function ARStoreFrameMiniBean_OnClick()
	if getglobal("BeanConvertFrame"):IsShown() then
		getglobal("BeanConvertFrame"):Hide();
	else
		getglobal("BeanConvertFrame"):Show();
	end
end

function ARStoreFrameMiniCoin_OnClick()
	if getglobal("ARStoreSaveFrame"):IsShown() then
		getglobal("ARStoreSaveFrame"):Hide();
	end
	NewStoreFrameTopMyMiniCoin_OnClick();
end


function ARStorePartTemplateBuyBtn_OnClick()
	local id = this:GetParentFrame():GetClientID();
	t_AvatarStoreTempBuy.Uin = {};
	t_AvatarStoreTempBuy.ModelID = {};
	t_AvatarStoreTempBuy.Name = {};

	local partUiInfo = ARControl:GetARStoreSavePartUiInfo()
	local modelID = partUiInfo[1].partInfoList[id].cfg.ModelID;
	local partId = GetAvatarPartID(modelID);

	avatarPartDef = GetServerAvatarPartInfo(partId, modelID);
	print("ARStorePartTemplateBuyBtn_OnClick",avatarPartDef)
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
		getglobal("AvatarStoreMsgboxFrame"):SetClientString("保存界面确认购买" );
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

function ARStorePartTemplateDeleteBtn_OnClick()
	if getglobal("ARStoreSaveFrame"):IsShown() then
		local partUiInfo = ARControl:GetARStoreSavePartUiInfo()

		local id = this:GetParentFrame():GetClientID();
		local parentID = this:GetParentFrame():GetParentFrame():GetClientID();
	
		local modelID = partUiInfo[parentID].partInfoList[id].cfg.ModelID
		local partID = GetAvatarPartID(modelID);

		ARModelAddPart(partID, modelID)
		ResetTempSeatInfo()	;
		getglobal("ARStoreSaveFrame"):Hide();
		getglobal("ARStoreSaveFrame"):Show();
	end
end


function ARStoreFrameScaleBtn_OnClick()
	local scaleBtn = getglobal("ARStoreFrameBottomModelScale");
	if scaleBtn:IsShown() then
		scaleBtn:Hide();
	else
		scaleBtn:Show();
	end
end

function ARStoreFrameSliderTemplateBar_OnValueChanged()
	local value = this:GetValue();
    local width = math.floor(310*(value/100))

    getglobal(this:GetName().."Pro"):ChangeTexUVWidth(width);
    getglobal(this:GetName().."Pro"):SetWidth(width);

    local valFont = getglobal(this:GetParent().."Val");

    local multiple = 0.9 +  string.format("%.1f", value / 50) * 0.1;

	if multiple < 0.9 then
  		multiple = 0.9;
  	end

  	if multiple > 1.1 then
  		multiple = 1.1;
  	end

  	valFont:SetText(multiple .. GetS(6279));
    local body = getglobal("ARStoreFrameModelViewRole"):getActorbody();
	if body then
		body:setScale(multiple);
	end
end

function ARStoreHelpFrameCloseBtn_OnClick()
	getglobal("ARStoreHelpFrame"):Hide();
	if m_bTopHelpCalledFromAndroid == true and ClientMgr and not ClientMgr:isPC() and not IsIosPlatform() then 
		if ClientMgr.hideCameraBackground then 
			ClientMgr:hideCameraBackground(); 
		end
		ARPhotographBtn_OnClick();
		m_bTopHelpCalledFromAndroid = false;
	end
end

function ARStoreHelpFrameBottomBtn_OnClick()
	getglobal("ARStoreHelpFrame"):Hide();
	if AccountManager:isFreeze() then
		ShowGameTips(GetS(762), 3);
		return;
	end

	if ARControl and ARControl.GetInletBtnCanClick and not ARControl:GetInletBtnCanClick() then
		return;
	end

	if ARControl and ARControl.SetARInletTag then
		if getglobal("NewStoreFrame"):IsShown() then
			ARControl:SetARInletTag(1)
			getglobal("NewStoreFrame"):Hide()
		end
	end

	ARPhotographBtn_OnClick();
	--SkipCameraBtn_OnClick();
end

function WhetherShowHelpFrame()
	if ClientMgr:getGameData("isremind") == 1 then
		return false;
	else
		return true;
	end
end

-----------------------------------------------------------end-------------------------------------------------------------------------------




-------------------------------------------------------avatar part info---------------------------------------------------------------------
AvatarInfoControl = {
	--[[
		Asy = Asynchronous
	]]

	--------------------[[data]]------------------------
	--[[avatar ui展示区域索引
		1 商城定制库; 2 已拥有坑位; 3 AR商城
		SetUIAreaIndex
		GetUIAreaIndex 
	]]
	UIAreaIndex = 1;

	--[[部件类型标识
		0 综合 1-9 对应部件类型
		SetPartUITypeIndex
		GetPartUITypeIndex
	]]
	PartUITypeIndex = 0;


	---------------------[[function]]------------------------
	--[[更新part ui 信息
		UpPartUIInfo(PartTypeIndex)
	]]
	UpPartUIInfo;

	--[[获取部件info  
		GetPartInfo(modelID)
	]]
	GetPartInfo;

	--[[判断是否在ui界面显示
		IsShow(cfg)
	]]
	IsShow;

	--[[获取部件all 信息 包括购买信息 
		GetFullPartInfo(modelID)
	]]
	GetFullPartInfo;

	---------------------[[implement]]------------------------
	SetUIAreaIndex = function(self, index)
		self.UIAreaIndex = index;
	end;

	GetUIAreaIndex = function(self)
		return self.UIAreaIndex;
	end;

	SetPartUITypeIndex = function(self, index)
		self.PartUITypeIndex = index;
	end;

	GetPartUITypeIndex = function(self)
		return self.PartUITypeIndex;
	end;

	UpPartUIInfo = function(self, partUIID)
		if not partUIID or partUIID <=0 or partUIID > 10 then
			partUIID = self.PartUITypeIndex;
		end

		if partUIID == 0 then

		elseif partUIID > 0 and partUIID <= 10 then
			local index = 0;
			for k, v in pairs(g_AvatarPartInfo_Table.Official.ServerInfo[partUIID].InfoList) do
				if self:IsShow(v.cfg) then
					m_AvatarPartUITable.GropTable[partUIID].TagGrop[1].PartUIList[index] = {};
					m_AvatarPartUITable.GropTable[partUIID].TagGrop[1].PartUIList[index]["ModelID"] = v.cfg.ModelID;
					index = index + 1;
				end
			end
		end
	end;

	GetPartInfo = function(self, modelID)
		if not modelID or type(modelID) ~= "number" or modelID <= 5 or modelID == 7 then
			return nil
		end

		local partID = GetAvatarPartID(modelID);
		local partInfo = g_AvatarPartInfo_Table.Official.ServerInfo[partID].InfoList[modelID];

		if partInfo and partInfo.cfg and partInfo.cfg.ModelID == modelID then
			return deep_copy_table(partInfo)
		else
			return nil
		end
	end;

	GetFullPartInfo = function(self, modelID)
		if not modelID or type(modelID) ~= "number" or modelID <= 5 or modelID == 7 then
			return nil
		end

		if not g_AvatarPartInfo_Table.Official.DefaultInfo[modelID].IsNewest then
			UpdatePartServerInfo(modelID);
		end

		local partID = GetAvatarPartID(modelID);
		local partInfo = g_AvatarPartInfo_Table.Official.ServerInfo[partID].InfoList[modelID];

		if partInfo and partInfo.cfg and partInfo.cfg.ModelID == modelID then
			return deep_copy_table(partInfo)
		else
			return nil
		end
	end;
}




------------------------------------------------- avatar seat --------------------------------------------
SeatInfoControl = {
	--[[坑位id 列表
	InitSeatIDList()
	GetSeatIDList()
	]]
	SeatIDList = {};

	--[[坑位配置信息
	cfg = {
		CostType = 0,  -- 0代表免费, 1代表迷你豆, 2代表迷你币
		Num = 0, 
		ID = 1,
		SeatType = 1, -- 1 avatar, 2 ar
	}
	InitSeatConfig()
	SetSeatConfig(index, info)
	GetSeatConfig(seatID)
	GetSeatType(seatID)
	]]
	SeatConfig = {
		--[index] = {SeatID = 1, CostType = 0, Num = true, SeatType = 1},
	};

	--[[加载状态 加载中避免重复加载
	SetLoading
	GetLoading
	]]
	Loading = false;

	--[[是否首次load
	SetIsFiresLoad()
	GetIsFiresLoad()
	]]
	IsFirstLoad = true;

	--[[初始化坑位数据
	InitSeatDef
	]]
	InitSeatDef;
	
	--[[初始化坑位数据
	InitSeatInfo()
	]]
	InitSeatInfo;

	--[[游戏中使用坑位ID
	InitPlayUseSeatInfo()
	ResetPlayUseSeatInfo()
	SetPlayUseSeatID(seatID)
	GetPlayUseSeatID()
	]]
	PlayUseSeatID = 0;

	--[[
	SetPlayUseSeatInfo(seatID)
	GetPlayUseSeatInfo()
	]]
	PlayUseSeatInfo = {};

	--[[使用坑位
	UseSeat(seatID)
	]]
	UseSeat;

	--[[取消使用坑位
	CancelUseSeat()	
	]]
	CancelUseSeat;

	--[[定制界面选中坑位
	SetCustomizationSeatID()
	GetCustomizationSeatID()
	]]
	CustomizationSeatID;

	--[[是否重置模型
	SetIsResetModel(seatID, bool)
	GetIsResetModel(seatID)
	]]
	IsResetModel;

	--[[数据是否保存
	SetIsSaveData
	GetIsSaveData
	]]
	IsSaveData = true;

	--[[avatar 坑位数据
		GetAvatarSeatCon
	]]
	AvatarSeatCon = {
		--[[坑位总数量
		SetSeatSumNum
		GetSeatSumNum
		]]
		SeatSumNum = 20;

		--[[拥有的坑位数量
		GetOwnSeatNum
		]]
		OwnSeatNum;

		--[[已使用的坑位数
		SetUsedSeatNum
		GetUsedSeatNum
		]]
		UsedSeatNum;
		
		--[[
		GetSeatIDList()
		GetSeatIndex(seatID)
		SetSeatDef(seatID, info)
		GetSeatDef(seatID)
		UpSeatInfo(seatID)
		SetSeatUIID(seatID, UIID)
		GetSeatUIID(seatID)
		GetSeatID(UIID)
		SetSeatIsNull(seatID, IsNull)
		GetSeatIsNull(seatID)
		InitSeatInfo(seatID)
		GetNullSeatID()
		SaveSeatInfo(seatID, info)
		DeleteSeatInfo(seatID)
		]]
		SeatInfo = {
			--[seatID] = { uiID = 0, isNull = true, resetModel = true, seatDef = {}},
		};

		SetSeatSumNum = function(self, num)
			self.SeatSumNum = num;
		end;

		GetSeatSumNum = function(self)
			return self.SeatSumNum;
		end;

		GetOwnSeatNum = function(self)
			return #(self:GetSeatIDList());
		end;

		GetSeatIDList = function(self)
			local seatIDList = {};
			local index = 0;
			local seatList = SeatInfoControl:GetSeatIDList();
			if seatList then
				for k, v in pairs(seatList) do
					if SeatInfoControl:GetSeatType(v) == 1 then
						index = index + 1;
						seatIDList[index] = v;
					end
				end
			end

			return seatIDList;
		end;

		SetUsedSeatNum = function(self, num)
			self.UsedSeatNum = num;
		end;

		GetUsedSeatNum = function(self)
			return self.UsedSeatNum
		end;

		GetUsedSeatNum = function(self)
			local index = 0;
			for k, v in pairs(self:GetSeatIDList()) do
				if not self:GetSeatIsNull(v) then
					index = index + 1;
				end
			end
			return index;
		end;

		GetSeatIndex = function(self, seatID)
			local index = 0;
			if seatID then
				local seatList = self:GetSeatIDList();
				for i = 1, #seatList do
					if seatID == seatList[i] then
						index = i;
					end
				end
			end
			return index;
		end;

		SetSeatDef = function(self, seatID, info)
			if not info then
				ShowGameTips(GetS(3941), 3)
				return
			end

			local index = self:GetSeatIndex(seatID);
			self.SeatInfo[seatID] = {};
			self.SeatInfo[seatID]["uiID"] = index;
			self.SeatInfo[seatID]["isNull"] = false;
			self.SeatInfo[seatID]["resetModel"] = true;
			self.SeatInfo[seatID]["seatDef"] = nil;
			self.SeatInfo[seatID]["seatDef"] = {};

			if not info.skin then
				info["skin"] = {};
			end

			if not info.skin[1] or not info.skin[1].cfg then 
				info.skin[1] = {};
				info.skin[1]["cfg"] = GetAvatarDefOnlyPartInfo(1);
				print("SetSeatDef1", info.skin[1]["cfg"])
			end
			
			if not info.skin[4] or not info.skin[4].cfg then 
				info.skin[4] = {};
				info.skin[4]["cfg"] = GetAvatarDefOnlyPartInfo(3);
				print("SetSeatDef4", info.skin[4]["cfg"])
			end

			if not info.skin[6] or not info.skin[6].cfg then 
				info.skin[6] = {};
				info.skin[6]["cfg"] = GetAvatarDefOnlyPartInfo(4);
				print("SetSeatDef6", info.skin[6]["cfg"])
			end

			self.SeatInfo[seatID]["seatDef"] = deep_copy_table(info);
		end;

		GetSeatDef = function(self, seatID)
			if self.SeatInfo and self.SeatInfo[seatID] then
				return self.SeatInfo[seatID].seatDef;
			end
			return nil;
		end;

		SetSeatUIID = function(self, seatID, UIID)
			if self.SeatInfo[seatID] then
				self.SeatInfo[seatID][UIID] = UIID;
			end
		end;
		
		GetSeatUIID = function(self, seatID)
			if self.SeatInfo[seatID] then
				return self.SeatInfo[seatID].uiID;
			end

			return nil;
		end;

		SetSeatIsNull = function(self, seatID, isNull)
			if self.SeatInfo[seatID] then
				self.SeatInfo[seatID]["isNull"] = isNull;
			end
		end;

		GetNullSeatNum = function(self)
			local num = 0;
			for k, v in pairs(self.SeatInfo) do
				if not v.isNull then
					num = num + 1;
				end
			end

			num = #(self:GetSeatIDList()) - num;
			return num;
		end;
		
		GetSeatID = function(self, UIID)
			for k, v in pairs(self.SeatInfo) do
				if v.uiID == UIID then
					return k;
				end
			end

			return nil;
		end;

		GetSeatIsNull = function(self, seatID)
			local isNull = true;
			if self.SeatInfo[seatID] then
				isNull = self.SeatInfo[seatID].isNull;
			end

			return isNull;
		end;

		UpSeatInfo = function(self, seatID)
			if seatID then
				local code, seatInfo = AccountManager:avatar_seat_info(seatID);
				if code == 0 and seatInfo and seatInfo.skin and next(seatInfo.skin) ~= nil then
					self:SetSeatDef(seatID, seatInfo);
					self:SetSeatIsNull(v, false);
					SeatInfoControl:ResetSeatDefSort();
				end
			end
		end;

		InitSeatInfo = function(self, seatID)
			local index = self:GetSeatIndex(seatID);
			self.SeatInfo[seatID] = {};
			self.SeatInfo[seatID]["uiID"] = 20;
			self.SeatInfo[seatID]["isNull"] = true;
			self.SeatInfo[seatID]["resetModel"] = true;
			self.SeatInfo[seatID]["seatDef"] = nil;
			self.SeatInfo[seatID]["seatDef"] = {};
		end;

		GetNullSeatID = function(self)
			for k, v in pairs(self.SeatInfo) do
				if v.isNull then
					return k;
				end
			end

			return nil;
		end;

		SaveSeatInfo = function(self, seatID, info)
			local saveCode = AccountManager:avatar_seat_save(seatID, info);
			print("AvatarSeatCon SaveSeatInfo", saveCode, seatID, info);
			if saveCode == 0 then
				self:UpSeatInfo(seatID);
				-- SeatInfoControl:SetIsFiresLoad(true);
				-- NewStoreFrameSkin_OpenMySkin(2);
				SeatInfoControl:SetIsSaveData(true);
				return 0;
			else
				ShowGameTips(GetS(3941), 3);
			end
		end;

		DeleteSeatInfo = function(self, seatID)
			--LLDO:删除二次确认
			MessageBox(5, GetS(9176), function(btn)
				if btn == 'left' then 	--确认
					if AccountManager:avatar_seat_current() == seatID then
						AccountManager:avatar_seat_takeoff()
					end

					local code = AccountManager:avatar_seat_reset(seatID);
					if code == 0 then
						UIActorBodyManager:releaseAvatarBody(seatID);
						self:InitSeatInfo(seatID);
						NewStoreFrameSkinTabBtn_OnClick(g_NewStoreFrame_SkinVar.CurTabIndex);
					else
						ShowGameTips(GetS(773), 3);
					end
				elseif btn == 'right' then 	--取消
					
				end
			end)
		end;
	};

	--[[ar 坑位数据
		GetARSeatCon
	]]
	ARSeatCon = {
		--[[
		SeatInfoControl:GetARSeatCon():SetIsFirstShow()
		GetIsFirstShow()
		]]
		IsFirstShow = true;

		--[[当前坑位ID
		SetCurSeatID
		GetCurSeatID
		]]
		CurSeatID = 0;

		--[[总的坑位数
		SetSeatSumNum
		GetSeatSumNum
		]]
		SeatSumNum = 5;
		
		--[[已拥有的坑位数
		GetOwnSeatNum
		]]
		OwnSeatNum = 5;

		--[[已使用的坑位数
		SetUsedSeatNum
		GetUsedSeatNum
		]]
		UsedSeatNum;

		--[[已拥有的坑位id 列表
		SetOwnSeatIDList
		GetOwnSeatIDList
		]]
		OwnSeatIDIDList = {1001, 1002, 1003, 1004, 1005};

		--[[
		GetSeatIDList()
		GetSeatIndex()
		SetSeatDef(seatID, info)
		GetSeatDef(seatID)
		SetSeatUIID(seatID, UIID)
		GetSeatUIID(seatID)
		GetSeatID(UIID)
		SetSeatIsNull(seatID, UIID)
		GetSeatIsNull(seatID)
		UpSeatInfo(seatID)
		InitSeatInfo(seatID)
		GetNullSeatID()
		GetNullSeatNum()
		SaveSeatInfo(seatID, info)
		DeleteSeatInfo(seatID)
		]]
		SeatInfo = {
			--[seatID] = { uiID = 0, isNull = true, resetModel = true, seatDef = {}},
		};

		SetIsFirstShow = function(self, isFirst)
			self.IsFirstShow = isFirst;
		end;

		GetIsFirstShow = function(self)
			return self.IsFirstShow;
		end;

		SetCurSeatID = function(self, seatID)
			self.CurSeatID  = seatID;
		end;

		GetCurSeatID = function(self)
			return self.CurSeatID;
		end;

		SetSeatSumNum = function(self, num)
			self.SeatSumNum = num;
		end;

		GetSeatSumNum = function(self)
			return self.SeatSumNum;
		end;

		SetOwnSeatNum = function(self, num)
			self.OwnSeatNum = num;
		end;

		GetOwnSeatNum = function(self)
			return self.OwnSeatNum;
		end;

		SetOwnSeatIDList = function(self, idList)
			self.OwnSeatIDIDList = nil;
			self.OwnSeatIDIDList = {};
			self.OwnSeatIDIDList = idList;
		end;

		GetOwnSeatIDList = function(self)
			return self.OwnSeatIDIDList;
		end;

		GetSeatIDList = function(self)
			local seatIDList = {};
			local index = 0;
			local seatList = SeatInfoControl:GetSeatIDList();
			if seatList then 
				for k, v in pairs(seatList) do
					if SeatInfoControl:GetSeatType(v) == 2 then
						index = index + 1;
						seatIDList[index] = v;
					end
				end
			end

			return seatIDList;
		end;

		GetSeatIndex = function(self, seatID)
			local index = 0;
			if seatID then
				for k, v in pairs(self:GetSeatIDList()) do
					if seatID == v then
						index = k;
					end
				end
			end
			return index;
		end;

		SetSeatDef = function(self, seatID, info)
			local index = self:GetSeatIndex(seatID);
			print("SetSeatDef", seatID, index);
			self.SeatInfo[seatID] = {};
			self.SeatInfo[seatID]["uiID"] = index;
			self.SeatInfo[seatID]["isNull"] = false;
			self.SeatInfo[seatID]["resetModel"] = true;
			self.SeatInfo[seatID]["seatDef"] = nil;
			self.SeatInfo[seatID]["seatDef"] = {};
			self.SeatInfo[seatID]["seatDef"] = deep_copy_table(info);
		end;

		GetSeatDef = function(self, seatID)
			if self.SeatInfo and self.SeatInfo[seatID] then
				return self.SeatInfo[seatID].seatDef;
			end
			return nil;
		end;

		SetSeatUIID = function(self, seatID, UIID)
			if self.SeatInfo[seatID] then
				self.SeatInfo[seatID][UIID] = UIID;
			end
		end;
		
		GetSeatUIID = function(self, seatID)
			if self.SeatInfo[seatID] then
				return self.SeatInfo[seatID].uiID;
			end

			return nil;
		end;

		GetSeatID = function(self, UIID)
			for k, v in pairs(self.SeatInfo) do
				if v.uiID == UIID then
					return k;
				end
			end

			return nil;
		end;

		SetSeatIsNull = function(self, seatID, isNull)
			if self.SeatInfo[seatID] then
				self.SeatInfo[seatID]["isNull"] = isNull;
			end
		end;

		GetSeatIsNull = function(self, seatID)
			local isNull = true;
			if self.SeatInfo[seatID] then
				isNull = self.SeatInfo[seatID].isNull;
			end

			return isNull;
		end;

		UpSeatInfo = function(self, seatID)
			if seatID then
				local code, seatInfo = AccountManager:avatar_seat_info(seatID);
				print("AR UpSeatInfo", seatID, code, seatInfo)
				if code == 0 and seatInfo and ((seatInfo.texture and string.len(seatInfo.texture) > 0) or (seatInfo.skin and next(seatInfo.skin) ~= nil)) then
					self:SetSeatDef(seatID, seatInfo);
					self:SetSeatIsNull(seatID, false);
				end
			end
		end;

		InitSeatInfo = function(self, seatID)
			local index = self:GetSeatIndex(seatID);
			self.SeatInfo[seatID] = {};
			self.SeatInfo[seatID]["uiID"] = 5;
			self.SeatInfo[seatID]["isNull"] = true;
			self.SeatInfo[seatID]["resetModel"] = true;
			self.SeatInfo[seatID]["seatDef"] = nil;
			self.SeatInfo[seatID]["seatDef"] = {};
		end;

		GetNullSeatID = function(self)
			for k, v in pairs(self.SeatInfo) do
				if v.isNull then
					return k;
				end
			end

			return nil;
		end;

		GetNullSeatNum = function(self)
			local num = 0;
			for k, v in pairs(self.SeatInfo) do
				if not v.isNull then
					num = num + 1;
				end
			end
			num = #(self:GetSeatIDList()) - num;
			return num;
		end;

		SaveSeatInfo = function(self, seatID, info)
			local seatType = SeatInfoControl:GetSeatType(seatID);
			local saveCode = -1;
			if seatType and seatType == 2 then
				saveCode = AccountManager:avatar_seat_save(seatID, info);
				print("AR SaveSeatInfo", saveCode, seatID, info);
				self:UpSeatInfo(seatID);
				if saveCode == 0 then
					SeatInfoControl:SetIsSaveData(true);
				end
			end

			return saveCode;
		end;

		DeleteSeatInfo = function(self, seatID)
			--LLDO:删除二次确认
			MessageBox(5, GetS(9176), function(btn)
				if btn == 'left' then 	--确认
					if AccountManager:avatar_seat_current() == seatID then
						AccountManager:avatar_seat_takeoff()
					end

					local code = AccountManager:avatar_seat_reset(seatID);
					if code == 0 then
						UIActorBodyManager:releaseAvatarBody(seatID);
						self:InitSeatInfo(seatID);
						NewStoreFrameSkinTabBtn_OnClick(g_NewStoreFrame_SkinVar.CurTabIndex);
					else
						ShowGameTips(GetS(773), 3);
					end
				elseif btn == 'right' then 	--取消
					
				end
			end)
		end;
	};

	InitSeatIDList = function(self)
		self.SeatIDList = nil;
		self.SeatIDList = {};
		
		if AccountManager and AccountManager.avatar_seat_list then
			local code, seatList = AccountManager:avatar_seat_list();
			print("InitSeatIDList", code, seatList);
			if code == 0 and seatList and #seatList > 0 then		
				self.SeatIDList = seatList;		
			end
		end
	end;

	GetSeatIDList = function(self)
		self:InitSeatIDList();
		if #self.SeatIDList > 0 then
			return self.SeatIDList;
		end

		return nil;
	end;

	GetAvatarSeatCon = function(self)
		return self.AvatarSeatCon;
	end;

	GetARSeatCon = function(self)
		return self.ARSeatCon;
	end;

	SetIsFiresLoad = function(self, isFirst)
		self.IsFirstLoad = isFirst;
	end;

	GetIsFiresLoad = function(self)
		return self.IsFirstLoad;
	end;

	InitSeatConfig = function(self)
		self.SeatConfig = nil;
		self.SeatConfig = {};
		if self:GetSeatIDList() then
			local seatList = self:GetSeatIDList();
			local index = 0;
			for k, v in pairs(seatList) do
				local cfg = AccountManager:avatar_seat_cfg(v);
				if cfg then
					if cfg.ID and cfg.SeatType then
						index = index + 1;
						self:SetSeatConfig(index, cfg);
					end
				end
			end
		end
	end;

	--[[坑位数据]]
	InitSeatDef = function(self, upUIFun)
		self.AvatarSeatCon.SeatInfo = nil;
		self.AvatarSeatCon.SeatInfo = {};
		self.ARSeatCon.SeatInfo = nil;
		self.ARSeatCon.SeatInfo = {};
		local tips = getglobal("NewStoreFrameSkinPage2Grop1Tips");
		tips:SetText(GetS(9262));
		tips:SetPoint("top", "NewStoreFrameSkinPage2Grop1", "top", 230, 3);
		tips:Show();
		local seatList = self:GetSeatIDList();
		print("InitSeatDef1", seatList);
		if seatList then
			for k, v in pairs(seatList) do
				local code, seatDef = AccountManager:avatar_seat_info(v);
				print("InitSeatDef2", v, code, seatDef);
				local seatConfig = self:GetSeatConfig(v);
				if code == 0 and seatDef and seatDef.skin and seatDef.status == "used" then
					if seatConfig.SeatType == 1 then
						self.AvatarSeatCon:InitSeatInfo(v);
						self.AvatarSeatCon:SetSeatDef(v, seatDef);
						self.AvatarSeatCon:SetSeatIsNull(v, false);
					elseif seatConfig.SeatType == 2 then
						self.ARSeatCon:InitSeatInfo(v);
						self.ARSeatCon:SetSeatDef(v, seatDef);
						self.ARSeatCon:SetSeatIsNull(v, false);
					end
					
					if g_NewStoreFrame_SkinVar.CurTabIndex == 2 and upUIFun then
						print("InitSeatDef4", v);
						upUIFun(v);
					end
				else
					print("InitSeatDef3", v, code, seatDef);
					if seatConfig.SeatType == 1 then
						self.AvatarSeatCon:InitSeatInfo(v);
					elseif seatConfig.SeatType == 2 then
						self.ARSeatCon:InitSeatInfo(v);
					end
				end
			end
		end
		tips:Hide();
		self:SetLoading(false)
	end;

	ResetSeatDefSort = function(self)
		self:InitSeatIDList();
		local seatList = self:GetSeatIDList();
		if seatList then
			for k, v in pairs(seatList) do
				local seatConfig = self:GetSeatConfig(v);
				if seatConfig.SeatType == 1 then
					local avatarCon = self:GetAvatarSeatCon();
					local tempCof = deep_copy_table(avatarCon:GetSeatDef(v));
					if not avatarCon:GetSeatIsNull(v) then
						avatarCon:SetSeatDef(v, tempCof);
						avatarCon:SetSeatIsNull(v, false);
						self:SetIsResetModel(v, true);
					else
						avatarCon:InitSeatInfo(v);
					end
				elseif seatConfig.SeatType == 2 then
					local arCon = self:GetARSeatCon();
					local tempCof = deep_copy_table(arCon:GetSeatDef(v));
					print("AR ResetSeatDefSort", v, arCon:GetSeatIsNull(v), tempCof)
					if not arCon:GetSeatIsNull(v) then
						arCon:SetSeatDef(v, tempCof);
						arCon:SetSeatIsNull(v, false);
						self:SetIsResetModel(v, true);
					else
						arCon:InitSeatInfo(v);
					end
				end
			end
		end
	end;

	ResetInitSeatInfo = function(self)
		self:InitSeatIDList();
		self:InitSeatConfig();
		self:InitSeatDef();
	end;

	InitPlayUseSeatInfo = function(self)
		threadpool:work(function()
			local seatID = AccountManager:avatar_seat_current();
			if seatID and seatID > 0 then
			 	self:SetPlayUseSeatID(seatID);

		        local code, seatInfo = AccountManager:avatar_seat_info(seatID)
		        if code == 0 and seatInfo then
		        	self:SetPlayUseSeatInfo(seatInfo);
		        end
		    else
		    	self:ResetPlayUseSeatInfo();
		    end
		end)
	end;

	SetIsSaveData = function(self, isSave)
		self.IsSaveData = isSave;
	end;

	GetIsSaveData = function(self)
		return self.IsSaveData;
	end;

	ResetPlayUseSeatInfo = function(self)
		self:SetPlayUseSeatID(nil);
		self:SetPlayUseSeatInfo(nil);
	end;

	SetPlayUseSeatID = function(self, id)
		self.PlayUseSeatID = id;
	end;

	GetPlayUseSeatID = function(self)
		return self.PlayUseSeatID;
	end;

	SetPlayUseSeatInfo = function(self, seatInfo)
		PlayUseSeatInfo = seatInfo;
	end;

	GetPlayUseSeatInfo = function(self)
		return PlayUseSeatInfo;
	end;

	UseSeat = function(self, seatID)
		local code = AccountManager:avatar_seat_use(seatID)
		if code == 0 then
			if ClientCurGame:isInGame() then
				local model = AccountManager:getRoleModel()
				local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), 0);
				CurMainPlayer:changePlayerModel(index, 0, tostring(seatID));
			end
			return true;
		else
			ShowGameTips(GetS(37), 3)
			return false;
		end
	end;

	CancelUseSeat = function(self)
		local curSeatID = AccountManager:avatar_seat_current()
		if curSeatID and curSeatID > 0 then
			local code = AccountManager:avatar_seat_takeoff()
			if code == 0 then
				ShowGameTips(GetS(614), 3)
				if ClientCurGame:isInGame() then
					local model = AccountManager:getRoleModel()
					local index = CurMainPlayer:composePlayerIndex(model, AccountManager:getAccountData():getGenuisLv(model), 0);
					CurMainPlayer:changePlayerModel(index, 0);
				end
				return true;
			else
				ShowGameTips(GetS(37), 3)
				return false;
			end
		end
	end;

	SetCustomizationSeatID = function(self, seatID)
		self.CustomizationSeatID = seatID;
	end;

	GetCustomizationSeatID = function(self)
		return self.CustomizationSeatID;
	end;	

	SetSeatConfig = function(self, index, info)
		self.SeatConfig[index] = {};
		self.SeatConfig[index]["SeatID"] = info.ID;
		self.SeatConfig[index]["CostType"] = info.CostType;
		self.SeatConfig[index]["Num"] = info.Num;
		self.SeatConfig[index]["SeatType"] = info.SeatType;
	end;

	GetSeatConfig = function(self, seatID)
		for k, v in pairs(self.SeatConfig) do
			if v.SeatID == seatID then
				return v;
			end
		end
		return nil;
	end;

	GetSeatType = function(self, seatID)
		for k, v in pairs(self.SeatConfig) do
			if v.SeatID == seatID then
				return v.SeatType;
			end
		end

		return nil;
	end;

	SetLoading = function(self, state)
		self.Loading = state;
	end;

	GetLoading = function(self)
		return self.Loading;
	end;

	SetIsResetModel = function(self, seatID, isReset)
		local seatType = SeatInfoControl:GetSeatType(seatID);
		if seatType == 1 then
			if self.AvatarSeatCon.SeatInfo[seatID] then
				self.AvatarSeatCon.SeatInfo[seatID]["resetModel"] = isReset;
			end
		elseif seatType == 2 then
			if self.ARSeatCon.SeatInfo[seatID] then
				self.ARSeatCon.SeatInfo[seatID]["resetModel"] = isReset;
			end
		end
	end;

	GetIsResetModel = function(self, seatID)
		local seatType = SeatInfoControl:GetSeatType(seatID);
		local isReset = true;

		if seatType == 1 then
			if self.AvatarSeatCon.SeatInfo[seatID] then
				isReset = self.AvatarSeatCon.SeatInfo[seatID].resetModel;
			end
		elseif seatType == 2 then
			if self.ARSeatCon.SeatInfo[seatID] then
				isReset = self.ARSeatCon.SeatInfo[seatID].resetModel;
			end
		end

		return isReset;
	end;


}

function showARFrameBackTex()

end

function hideARFrameBackTex()
  
end

agsensorwith = true
function onSensorRotateUpdate(v0,v1,v2,v3)	
	if arstoreflag == false then return end
	if v0 == nil or v1 == nil or v2 == nil then return end 
	local viewObj = getglobal("ARStoreFrameModelViewRole");
	ClientMgr:testForLogcat("onSensorRotateUpdate0")
	if viewObj and viewObj:IsShownSelf() then	   
		ClientMgr:testForLogcat("onSensorRotateUpdate")
		if agsensorwith == false then
			---getglobal("ARStoreFrameModelViewRole"):setRotateSpeed(20)
			ClientMgr:testForLogcat("onSensorRotateUpdate1")
			local angle = tonumber(v0) 
			getglobal("ARStoreFrameModelViewRole"):setRotateAngle(angle)  ---yaw			
		else			
			---根据v0确定angle
			local angle0 = tonumber(v0)
			local angle1 = tonumber(v1)
			local angle2 = tonumber(v2)
			local angle3 = tonumber(v3)
		    --getglobal("ARStoreFrameModelViewRole"):setRotateAngle(angle);	
		      getglobal("ARStoreFrameModelViewRole"):setModelAngle(true,angle0,angle1,angle2);	
			---根据v1、v2确定是foward/backward、left/right			
		end 
	end
end

function ARStoreFrameScaleCloseBtn_OnClick()
	getglobal("ARStoreFrameBottomModelScale"):Hide();
end

-----------------------------------------------------------------------------------------------------------


-----------------------------------------store avatar seat info-------------------------------------------------
function LoadSeatInfo()
	local tips = getglobal("NewStoreFrameSkinPage2Grop1Tips");
	tips:SetText("数据加载中...");
	tips:Show();

	local startTime = os.time();
	SeatInfoControl:InitSeatIDList();
	SeatInfoControl:InitSeatConfig();
	SeatInfoControl:InitSeatDef();
	SeatInfoControl:SetIsFiresLoad(false);
end


-------------------------------------------avatar model share---------------------------------------------------------------
AvatarShareControl = {
	--[[分享的坑位ID
	GetSeatID()
	SetSeatID()
	]]
	SeatID = 0;

	ShareSeatID = 1;
	--[[分享坑位数据
	GetSeatInfo()
	SetSeatInfo()
	]]
	SeatInfo = {};

	--[[标识是由分享跳转至商城 1.store
	GetShareFromTag()
	SetShareFromTag(tag)
	]]
	ShareFromTag = 0;

	--[[分享跳转商城坑位数据
	GetStoreSeatInfo()
	SetStoreSeatInfo(info)
	]]
	StoreSeatInfo = {};

	GetSeatID = function(self)
		return SeatInfoControl:GetCustomizationSeatID();
	end;

	GetSeatInfo = function(self)
		return self.SeatInfo;
	end;

	SetSeatInfo = function(self, seatInfo)
		self.SeatInfo = seatInfo;
	end;

	GetSeatModel = function(self, id, seatInfo)
		if not id then
			id = 1;
		end

		local modelID = id + 200;
		local seatID = self.SeatID;
		local seatInfo = seatInfo;
		if not seatInfo then
			seatInfo = self.SeatInfo;
		end
		local seatType = ARControl:GetSeatType();
		local avatarBody = UIActorBodyManager:getAvatarBody(modelID, false);

		if seatType == 2 then
			local texture = ARControl:GetTexturePath();
			if texture and gFunc_isStdioFileExist(texture) then
				avatarBody:setBodyType(4);
				avatarBody:hideAvatarPartModel(1);
				avatarBody:hideAvatarPartModel(4);
				avatarBody:hideAvatarPartModel(6);
				UIActorBodyManager:resetAcotorTexture(modelID, texture);
			else
				avatarBody:setBodyType(3);
				SetDefaultAvatarModel(avatarBody);
			end
		else
			avatarBody:setBodyType(3);
			SetDefaultAvatarModel(avatarBody);
		end

		if seatInfo and seatInfo.skin then
			for k, v in pairs(seatInfo.skin) do
				if v and v.skin then
					if v.cfg.ModelID <= 5 or (v.skin.ExpireTime and not PartIsExpire(v.skin.ExpireTime)) then
						if k == 2 then
							avatarBody:exchangePartFace(v.cfg.ModelID, v.cfg.Part, true);
						else
							avatarBody:addAvatarPartModel(v.cfg.ModelID, v.cfg.Part);
						end

						if v.skin.Data and v.skin.Data.DyeInfo and next(v.skin.Data.DyeInfo) then
							for p, q in pairs(v.skin.Data.DyeInfo) do
								local blockInfo = q;
								if #q == 4 then
									avatarBody:alterAvatarPartColor(q[2], 
																q[3],
																q[4],
																v.cfg.Part,
																v.cfg.ModelID,
																q[1]);
								end
							end
						end
					end
				end
			end
		end

		return avatarBody;
	end;

	GetUinSeatInfo = function(self, uin, seatId)
		if uin and seatId then
			local code, info = AccountManager:avatar_other_seat_info(uin, seatId);
			if code == 0 and info and info.skin then
				return info;
			end
		end

		return nil;
	end;

	SetStoreAvatarModel = function(self, seatInfo)
		if seatInfo and seatInfo.skin then
			self:SetShareFromTag(1);
			self:SetStoreSeatInfo(seatInfo);
			print("SetStoreAvatarModel======", seatInfo)
			local avatarModel = UIActorBodyManager:getAvatarBody(100, false);

			for k, v in pairs(seatInfo.skin) do
				if v and v.cfg then
					if v.cfg.ModelID > 5 and v.cfg.ModelID ~= 7 then
						local modelFilePath = nil
						modelFilePath = "data/http/productions/1000_" .. v.cfg.ModelID.. "/" .. v.cfg.ModelID .. g_AvatarPartInfo_Table.Official.ServerInfo[v.cfg.Part].Format
						if not modelFilePath or not gFunc_isStdioFileExist(modelFilePath) then
							ShowGameTips(GetS(9261), 3)
							return
						end
					end

					SetShieldPart(0, v.cfg.Part, v.cfg.ModelID)

					if v.skin and v.skin.Data and v.skin.Data.DyeInfo and next(v.skin.Data.DyeInfo) then
						for p, q in pairs(v.skin.Data.DyeInfo) do
							local blockInfo = q;
							if #blockInfo == 4 then
								avatarModel:alterAvatarPartColor(blockInfo[2], 
															blockInfo[3],
															blockInfo[4],
															v.cfg.Part,
															v.cfg.ModelID,
															blockInfo[1]);
							end
						end
					end
				end
			end
		end
	end;

	GetShareFromTag = function(self)
		return self.ShareFromTag;
	end;

	SetShareFromTag = function(self, tag)
		self.ShareFromTag = tag;
	end;

	GetStoreSeatInfo = function(self)
		return self.StoreSeatInfo;
	end;

	SetStoreSeatInfo = function(self, info)
		self.StoreSeatInfo = deep_copy_table(info);
	end;	

	SeatInfoTailor = function(self, seatInfo)
		local tSeatInfo = "";
		tSeatInfo = tSeatInfo .. seatInfo.name .. ",";
		tSeatInfo = tSeatInfo .. self:FloatIncise(seatInfo.scale) .. ",";
		tSeatInfo = tSeatInfo .. (seatInfo.texture or "" ) .. ";";
		for k, v in pairs(seatInfo.skin) do
			tSeatInfo = tSeatInfo .. v.cfg.ModelID .. ",";
			if v.skin and v.skin.Data and v.skin.Data.DyeInfo then
				for p, q in pairs(v.skin.Data.DyeInfo) do
					tSeatInfo = tSeatInfo .. q[1] .. "," .. self:FloatIncise(q[2]) .. "," .. self:FloatIncise(q[3]) .. "," .. self:FloatIncise(q[4]) .. ",";
				end
			end
			tSeatInfo = tSeatInfo .. ")"
		end
		return tSeatInfo;
	end;

	SeatInfoRecover = function(self, seatInfo)
		print("SeatInfoRecover1", seatInfo)
		local SeatInfo = {
			 	status = "used",
			    scale = 1,
			    name = "",
			    texture = "",
			    skin = {},
			};
		local tIndex = string.find(seatInfo, ";");
		local tString = string.sub(seatInfo, 1, tIndex);
		local _,_,name,scale,texture = string.find(tString, "(.*)%p(%d%p%d)%p(%.*)%p");
		
		SeatInfo.name = name;
		SeatInfo.scale = scale;
		SeatInfo.texture = texture;

		tString = string.sub(seatInfo, tIndex + 1, string.len(seatInfo));
		
		SeatInfo.skin = {};
		
		while(true) 
		do
			local k, v = self:NextString(tString, ")");
			if k and string.len(k) >= 1 then
				tString = v;
				local index = string.find(k, ",");
				local modelID = string.sub(k, 1, index-1);
				local partID = GetAvatarPartID(tonumber(modelID));
				if partID and modelID then
					SeatInfo.skin[partID] = {};
					SeatInfo.skin[partID] = GetAvatarPartInfo(tonumber(partID), tonumber(modelID));

					local dyeStr = string.sub(k, index + 1, string.len(k));
					if dyeStr and string.len(dyeStr) > 0 then
						if not SeatInfo.skin[partID]["skin"] then
							SeatInfo.skin[partID]["skin"] = {};	
						end

						SeatInfo.skin[partID]["skin"]["Data"] = {};
						SeatInfo.skin[partID]["skin"]["Data"]["DyeInfo"] = {};

						local dyeTab = {};
						local index = 0;

						while(true)
						do
							local p, q = self:NextString(dyeStr, ",")
							dyeStr = q;

							index = index + 1;
							dyeTab[index] = tonumber(p);
							if index == 4 then
								index = 0;
								table.insert(SeatInfo.skin[partID]["skin"]["Data"]["DyeInfo"], dyeTab);
								dyeTab = {};
							end

							if q ~= 0 and not q or string.len(q) <= 0 then
								break;
							end
						end;
					end
				end
			end

			if not v or string.len(v) <= 0 then
				break;
			end
		end

		return SeatInfo;
	end;

	FloatIncise = function(self, float)
		local f = float * 100;
		f = math.floor(f + 0.5)
		return f / 100;
	end;

	NextString = function(self, codStr, separator)
		local index = string.find(codStr, separator);
		local resStr = string.sub(codStr, 1, index - 1);
		local souStr = string.sub(codStr, index + 1, string.len(codStr));
		return resStr, souStr;
	end;
}


-------------------------------------------------------------------------------------------------------------------------------


-----------------------------------------------------init avatar store frame---------------------------------------------------------
--[[id 1.定制界面   2.拍照界面
]]
function InitAvatarStoreFrameUI(id)
	print("InitAvatarStoreFrameUI", id)
	local storeObj = getglobal("NewStoreFrame");
	if storeObj:IsShown() then
		ARControl:SetARInletTag(2)
		storeObj:Hide()
	end

	local modelView = getglobal("ARStoreFrameModelViewRole");
	modelView:setCameraWidthFov(40);
	modelView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	modelView:setActorPosition(-20, 40, -320);

	if id == 1 then
		local seatId = SeatInfoControl:GetCustomizationSeatID();
		print("InitAvatarStoreFrameUI1", seatId)
		local seatInfo = nil;
		if seatId and seatId > 0 then
			local seatType = SeatInfoControl:GetSeatType(seatId);
			if seatType == 1 then
				seatInfo = SeatInfoControl:GetAvatarSeatCon():GetSeatDef(seatId);
			elseif seatType == 2 then
				seatInfo = SeatInfoControl:GetARSeatCon():GetSeatDef(seatId);
			end
		end

		local model = GetAvatarSeatModel(seatType, seatInfo);
		model:attachUIModelView(modelView, 0, false);


		if seatInfo.skin[9] and seatInfo.skin[9].cfg then
			local pointModel = UIActorBodyManager:getPointBody(false);
			pointModel:playEffectParticle(seatInfo.skin[9].cfg.ModelID, modelView, -100, 20, -320);
		end

		local scale = seatInfo.scale;
		if scale < 0.9 or scale > 1.1 then
			scale = 1;
		end

		model:setScale(scale);

		getglobal("ARStoreFrameBottomModelScaleBar"):SetValue((scale - 0.9) * 10 * 50);

		ARControl:SetSeatInfo(deep_copy_table(seatInfo));
		
		getglobal("ARStoreFrame"):Show();
		getglobal("ARStoreFrameTopTitle"):SetText(GetS(9250));
		getglobal("ARStoreFrameLeftFrameRephotograph"):Hide();
		ARControl:GetLeftTypeBtnCon().BtnList[3].bHide = true;
		ARControl:SetLeftTypeBtnIndex(1);
		ARStoreFrameLeftBtn_Layout();
		ARStoreFrameShowView();

		getglobal("ARStoreFrameCreatName"):Show();
		getglobal("ARStoreFrameCreatNameNameEdit"):SetText(seatInfo.name);
		getglobal("ARStoreFrameCreatNameNameEdit"):SetTextColor(255, 250, 220);

		getglobal("ARStoreFrameHelpBtn"):Hide();
	elseif id == 2 then
		local model = UIActorBodyManager:getAvatarBody(99, false);
		model:attachUIModelView(modelView, 0, false);

		getglobal("ARStoreFrameTopTitle"):SetText(GetS(20213));
		getglobal("ARStoreFrameLeftFrameRephotograph"):Show();
		ARControl:GetLeftTypeBtnCon().BtnList[3].bHide = false;

		ARStoreFrameLeftBtn_Layout();
		ARStoreFrameShowView();
		
		getglobal("ARStoreFrameHelpBtn"):Show();
		getglobal("ARStoreFrameBottomScaleBtn"):Hide();
		getglobal("ARStoreFrameCreatName"):Hide();
		getglobal("ARStoreFrameBottom"):SetPoint("bottom", "ARStoreFrame", "bottom", 0, -20);
		getglobal("ARStoreFrameClothingMoreBtn"):Hide();
		SeatInfoControl:SetIsSaveData(false);
		
		ARPhotographBtn_OnClick();
	end
end

--------------------------------------------------------------------------------------------------------------------------------------
function GetAvatarSeatModel(seatType, seatInfo)
	local seatModel = UIActorBodyManager:getAvatarBody(99, false);
	seatModel:addAnimModel(2);

	if seatType == 2 then
		if seatInfo.texture and gFunc_isStdioFileExist(seatInfo.texture) then
			seatModel:hideAvatarPartModel(1);
			seatModel:hideAvatarPartModel(4);
			seatModel:hideAvatarPartModel(6);
			UIActorBodyManager:resetAcotorTexture(99, seatInfo.texture);
			seatModel:setBodyType(4);
		else
			seatModel:setBodyType(3);
			SetDefaultAvatarModel(seatModel);
		end
	else
		seatModel:setBodyType(3);
		SetDefaultAvatarModel(seatModel);
	end

	if seatInfo and seatInfo.skin then
		for k, v in pairs(seatInfo.skin) do
			if v and v.skin then
				if v.cfg.ModelID <= 5 or (v.skin.ExpireTime and not PartIsExpire(v.skin.ExpireTime)) then
					if k == 2 then
						seatModel:exchangePartFace(v.cfg.ModelID, v.cfg.Part, true);
					else
						seatModel:addAvatarPartModel(v.cfg.ModelID, v.cfg.Part);
					end

					if v.skin.Data and v.skin.Data.DyeInfo and next(v.skin.Data.DyeInfo) then
						for p, q in pairs(v.skin.Data.DyeInfo) do
							local blockInfo = q;
							if #q == 4 then
								seatModel:alterAvatarPartColor(q[2], 
															q[3],
															q[4],
															v.cfg.Part,
															v.cfg.ModelID,
															q[1]);
							end
						end
					end
				end
			end
		end
	end
	
	return seatModel;
end

function SeatInfoGetAvatarBody(body, seatInfo)
	local seatModel = body;
	seatModel:addAnimModel(2);

	if seatInfo and seatInfo.texture and gFunc_isStdioFileExist(seatInfo.texture) then
		seatModel:hideAvatarPartModel(1);
		seatModel:hideAvatarPartModel(4);
		seatModel:hideAvatarPartModel(6);
		UIActorBodyManager:resetAcotorTexture(99, seatInfo.texture);
		seatModel:setBodyType(4);
	else
		seatModel:setBodyType(3);
		SetDefaultAvatarModel(seatModel);
	end

	if seatInfo and seatInfo.skin then
		for k, v in pairs(seatInfo.skin) do
			if v and v.cfg then
				if k == 2 then
					seatModel:exchangePartFace(v.cfg.ModelID, v.cfg.Part, true);
				else
					seatModel:addAvatarPartModel(v.cfg.ModelID, v.cfg.Part);
				end

				if v.skin and v.skin.Data and v.skin.Data.DyeInfo and next(v.skin.Data.DyeInfo) then
					for p, q in pairs(v.skin.Data.DyeInfo) do
						local blockInfo = q;
						if #q == 4 then
							seatModel:alterAvatarPartColor(q[2], 
														q[3],
														q[4],
														v.cfg.Part,
														v.cfg.ModelID,
														q[1]);
						end
					end
				end
			end
		end
	end
	
	return seatModel;
end

function ARStoreFrameClothingDeployMoreBtn_OnClick()
	getglobal("ARStoreFrame"):Hide();
	IsResetTempSeta = true;
	NewStoreFrameSkinTabBtn_OnClick(3);
end


-------------------------------------------------------------------------------------------------------------------------
function ARGradeFrame_OnShow()

end