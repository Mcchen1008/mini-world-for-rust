-----------------------------------------------------CommandHelpFrame--------------------------------------
local CurPage = 1;
local PicState = 0;	--0不做处理 1show 2hide
local CurPicScale = 1;
local CurPicPosX = -540;
local CurPicPosY = -280;

function CommandHelpFrameContentCloseBtn_OnClick()
	CommandHelp_SetContentShow2PicState(1);
	CurPicScale = 1;
	CurPicPosX = 0;
	CurPicPosY = 0;
	local pic = getglobal("CommandHelpFrameContentPic");
	pic:SetPoint("center", "CommandHelpFrameContent", "center", CurPicPosX, CurPicPosY);
	pic:SetSize(1280*CurPicScale, 720*CurPicScale);
	PicState = 2;
end

function CommandHelpFrameContent_OnLoad()
	this:setUpdateTime(0.05);
end

function CommandHelpFrameContent_OnUpdate()
	if PicState == 1 then
		local pic = getglobal("CommandHelpFrameContentPic");
		CurPicPosX = CurPicPosX + 180;
		CurPicPosY = CurPicPosY + 93;
		CurPicScale = CurPicScale + 0.3;
		if CurPicScale >= 1 then
			CurPicScale = 1;
		end
		pic:SetPoint("center", "CommandHelpFrameContent", "center", CurPicPosX, CurPicPosY);
		pic:SetSize(1280*CurPicScale, 720*CurPicScale);

		if CurPicScale == 1 then
			PicState = 0;
			CommandHelp_SetContentShow2PicState(2);
		end
	elseif PicState == 2 then
		local pic = getglobal("CommandHelpFrameContentPic");
		CurPicPosX = CurPicPosX - 180;
		CurPicPosY = CurPicPosY - 93;
		CurPicScale = CurPicScale - 0.3;
		if CurPicScale <= 0.1 then
			CurPicScale = 0.1;
		end
		pic:SetPoint("center", "CommandHelpFrameContent", "center", CurPicPosX, CurPicPosY);
		pic:SetSize(1280*CurPicScale, 720*CurPicScale);

		if CurPicScale == 0.1 then
			PicState = 0;
			getglobal("CommandHelpFrameContent"):Hide();
		end
	end
end

function CommandHelpFrameContent_OnShow()
	CommandHelp_SetContentShow2PicState(1);
	CurPicScale = 0.1;
	CurPicPosX = -540;
	CurPicPosY = -279;
	local pic = getglobal("CommandHelpFrameContentPic");
	pic:SetPoint("center", "CommandHelpFrameContent", "center", CurPicPosX, CurPicPosY);
	pic:SetSize(1280*CurPicScale, 720*CurPicScale);
	PicState = 1;

	CurPage = 1;
	CommandHelp_UpdateShowInstructionsPage();

	getglobal("CommandHelpFrameContent"):SetClientUserData(0, 0);

	DisableInput();

	CurMainPlayer:playGuideSound2D("sounds/ui/guide/PC_SFX/click_F3.ogg");
end

function CommandHelpFrameContent_OnHide()
	EnableInput();

	CurMainPlayer:playGuideSound2D("sounds/ui/guide/PC_SFX/click_F3.ogg");
end

--动态弹出、收回图片的时候 先把相关的显示隐藏
function CommandHelp_SetContentShow2PicState(state)
	if state == 1 then	--动态的时候
		getglobal("CommandHelpFrameContentLeftBtn"):Hide();
		getglobal("CommandHelpFrameContentRightBtn"):Hide();
		getglobal("CommandHelpFrameContentPage"):Hide();
		getglobal("CommandHelpFrameContentCloseBtn"):Hide();
	else				--静止的时候
		getglobal("CommandHelpFrameContentLeftBtn"):Show();
		getglobal("CommandHelpFrameContentRightBtn"):Show();
		getglobal("CommandHelpFrameContentPage"):Show();
		getglobal("CommandHelpFrameContentCloseBtn"):Show();
	end
end

function CommandHelp_UpdateShowInstructionsPage()
	-- 底板固定为 ui/mobile/texture/bigtex_comm/CommandHelpBkg.png，不再切图
	for i = 1, MaxPage do
		local wordsFrame = getglobal("CommandHelpFrameContentWords"..i);
		if wordsFrame then
			if i == CurPage then
				wordsFrame:Show();
			else
				wordsFrame:Hide();
			end
		end
	end

	getglobal("CommandHelpFrameContentPage"):SetText(CurPage.."/"..MaxPage);

	local leftBtn     = getglobal("CommandHelpFrameContentLeftBtn");
	local leftNormal  = getglobal("CommandHelpFrameContentLeftBtnNormal");
	local rightBtn    = getglobal("CommandHelpFrameContentRightBtn");
	local rightNormal = getglobal("CommandHelpFrameContentRightBtnNormal");

	if CurPage == 1 then
		leftNormal:SetGray(true);
		leftBtn:Disable();
	else
		leftNormal:SetGray(false);
		leftBtn:Enable();
	end

	if CurPage == MaxPage then
		rightNormal:SetGray(true);
		rightBtn:Disable();
	else
		rightNormal:SetGray(false);
		rightBtn:Enable();
	end
end

function CommandHelpFrameContentLeftBtn_OnClick()
	if CurPage <= 1 then return end

	CurPage = CurPage - 1;

	if CurPage == 1 then
		getglobal("CommandHelpFrameContentLeftInfoFrame"):Hide();
	end
	getglobal("CommandHelpFrameContentRightInfoFrame"):Show();

	CurMainPlayer:playGuideSound2D("sounds/ui/guide/PC_SFX/page_turning.ogg");
	CommandHelp_UpdateShowInstructionsPage();
end

function CommandHelpFrameContentRightBtn_OnClick()
	if CurPage >= MaxPage then return end

	local eventName = "CommandHelpRightKey"..CurPage;
	statisticsGameEvent(901, "%s", eventName)

	CurPage = CurPage + 1;

	if CurPage == MaxPage then
		getglobal("CommandHelpFrameContentRightInfoFrame"):Hide();
	end
	getglobal("CommandHelpFrameContentLeftInfoFrame"):Show();

	CurMainPlayer:playGuideSound2D("sounds/ui/guide/PC_SFX/page_turning.ogg");
	CommandHelp_UpdateShowInstructionsPage();
end