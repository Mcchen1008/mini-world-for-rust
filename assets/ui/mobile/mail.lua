mailservice = {
	mails = {},
	pullingMails = false,
	mailsPulled = false,
};

--------------------------------------- 本地邮寄测试功能 ------------------------------------------------
function CreateLocalTestMail()
    local testMails = {
        {
            id = 1,
            title = "本地邮寄测试1",--邮件标题
            content = "本地邮寄测试1",--邮件内容
            create_time = os.time(),--邮件创建时间
            end_time = os.time() + 86400,--邮件过期时间（1天后）
            have_read = false,--未读状态
            have_taken = false,--未领取状态
            items = {},--给物品
            jump_to = 20,-- 无跳转
        },
        {
            id = 2,
            title = "本地邮寄测试2",
            content = "本地邮寄测试2",
            create_time = os.time(),
            end_time = os.time() + 86400,
            have_read = false,
            have_taken = false,
            items = {},
            jump_to = 20,
        },
        {
            id = 3,
            title = "本地邮寄测试3",
            content = "本地邮寄测试3",
            create_time = os.time(),
            end_time = os.time() + 86400,
            have_read = false,
            have_taken = false,
            items = {},
            jump_to = 20,
        }
    };

    for i = 1, #testMails do
        table.insert(mailservice.mails, 1, testMails[i]);
    end

    SaveMailList();

    UpdateMailList();
    UpdateMiniLobbyFrameMailRedTag();
end
--------------------------------------- 邮件系统初始化 ------------------------------------------------
function MailServiceOnSwitchAccount()
	mailservice.mails = {};
	mailservice.pullingMails = false;
	mailservice.mailsPulled = false;
	ReqGetMailList(false);
end

function ReqGetMailList(checklogin)
	Log("ReqGetMailList");

	if checklogin then
		if not CheckUinLogin() then
			return;
		end
	end

	if (not mailservice.pullingMails) and (not mailservice.mailsPulled) then
		mailservice.pullingMails = true;
		mailservice.mails = {};

		-- 直接从本地加载邮件
		LoadMailList();
		mailservice.pullingMails = false;
		mailservice.mailsPulled = true;

		MailFrame_OnMailsPulled();
	end
end

-- 本地存储的是已经读过的邮件
function LoadMailList()
	local jsonstr = gFunc_readTxtFile("data/u"..AccountManager:getUin()..".acm");
	if jsonstr == "" then
		return;
	end

	local curtime = os.time();

	Log("LoadMailList curtime="..curtime);

	local savemails = JSON:decode(jsonstr);
	for i = 1, #(savemails) do
		local mail = savemails[i];

		Log("load mail: "..mail.id.." time="..mail.create_time.."-"..mail.end_time);

		local valid = true;

		if mail.end_time > 0 and curtime > mail.end_time then
			Log("  mail time passed");
			valid = false;
		end
		
		for j = 1, #(mailservice.mails) do
			if mailservice.mails[j].id == mail.id then
				Log("  already exist");
				valid = false;				
				break;
			end
		end

		if valid then
			mail.have_read = true;
			table.insert(mailservice.mails, mail);
		end
	end
end

-- 本地存储的是已经读过的邮件
function SaveMailList()
	Log("SaveMailList");

	local savemails = {};
	for i = 1, #(mailservice.mails) do
		if mailservice.mails[i].have_read == true then
			table.insert(savemails, mailservice.mails[i]);
		end
	end

	local jsonstr = JSON:encode(savemails);
	gFunc_writeTxtFile("data/u"..AccountManager:getUin()..".acm", jsonstr);
end

-- 设置邮件已读
function SetMailReaded(mail)
	Log("SetMailReaded id="..mail.id);

	mail.have_read = true;
	SaveMailList();

	UpdateMailList();
	UpdateMiniLobbyFrameMailRedTag();
end

-- 删除邮件
function DeleteMail(index)
	Log("DeleteMail index="..index);

	local mail = mailservice.mails[index];

	Log("  mail.id="..mail.id);

	-- 从本地删除
	for i = 1, #(mailservice.mails) do
		if mailservice.mails[i].id == mail.id then
			table.remove(mailservice.mails, i);
			break;
		end
	end

	SaveMailList();

	UpdateMailList();
	UpdateMiniLobbyFrameMailRedTag();
end

-- 领取邮件物品
function TakeMailItems(mail)
	Log("TakeMailItems id="..mail.id);

	local maildata = GetCurMail();
	
	if (#mail.items > 0) and (not mail.have_taken) then
		local rewardList={};
		for i = 1, 5 do
			if i <= #maildata.items and _G.check_use_new_server() then
				local itemDef = DefMgr:getItemDef(maildata.items[i].id);
				if itemDef then
					table.insert(rewardList,itemDef.ID);
				end
			end
		end
		if AccountManager.itemlist_can_add and not AccountManager:itemlist_can_add(rewardList) then
			StashIsFullTips();
			return;
		end

		-- 直接标记为已领取
		mail.have_taken = true;
		SaveMailList();

		local total_reward_items = {};
		for i = 1, #mail.items do
			local item = mail.items[i];
			table.insert(total_reward_items, {id=item.id, num=item.count});
		end

		SetGameRewardFrameInfo(GetS(4090), total_reward_items, GetS(3688));
	end
end

-- 从邮件界面跳转到家园、道具等界面
function DoMailJump(mail)
	local jump_to = mail.jump_to;

	if type(jump_to) == "number" then  --跳转到游戏界面
		if jump_to == 1 then  --商城-坐骑
			StoreFrameRideBtn_OnClick();
		elseif jump_to == 2 then  --商城-装扮
			StoreFrameSkinBtn_OnClick();
		elseif jump_to == 3 then  --商城-角色
			StoreFrameRoleBtn_OnClick();
		elseif jump_to == 4 then  --商城-道具
			StoreFramePropBtn_OnClick();
		elseif jump_to == 5 then  --商城-充值
			StoreFrameMiniCoinBtn_OnClick();
		elseif jump_to == 6 then  --家园
			MiniLobbyFrameCenterHomeChest_OnClick();
		elseif jump_to == 7 then  --奖励-登录
			GongNengFrameActivityGNBtn_OnClick();
			OpenActivityFrame();
			ActivitBtnFunc("LoginRewardBtn");
		elseif jump_to == 8 then  --奖励-分享
			GongNengFrameActivityGNBtn_OnClick();
			OpenActivityFrame();
			ActivitBtnFunc("GetMiniBeanRewardBtn");
		elseif jump_to == 9 then  --奖励-礼包
			GongNengFrameActivityGNBtn_OnClick();
			OpenActivityFrame();
			ActivitBtnFunc("ActivationCodeRewardBtn");
		elseif jump_to == 10 then  --工坊首页
			MiniLobbyFrameCenterMiniWorks_OnClick();
			MiniworksGotoLabel(7);
		elseif jump_to == 11 then  --多人联机-wifi
			MiniLobbyFrameCenterMultiplayer_OnClick();
			MultiplayerLobbyFrameRoom();
		elseif jump_to == 12 then  --好友
			MiniLobbyFrameBottomBuddy_OnClick();
		elseif jump_to == 13 then  --提交建议
			getglobal("FeedBackFrame"):Show();
		elseif jump_to == 14 then  --个人信息
			MiniLobbyFramePlayerCenter_OnClick();
		elseif jump_to == 19 then 	--鉴赏家测试题
			if getExpert().stat == 2 then
				ShowGameTips(GetS(1280), 3);
				return;
			else
				OpenQuestionnaireFrame("connoisseur", 20);
			end
		elseif jump_to == 20 then  --跳转网站
			http_openBrowserUrl("song3060.top");
		end

		getglobal("MailFrame"):Hide();

	elseif type(jump_to) == "string" then
		if jump_to == "19" then 	--鉴赏家测试题
			if getExpert().stat == 2 then
				ShowGameTips(GetS(1280), 3);
				return;
			else
				OpenQuestionnaireFrame("connoisseur", 20);
			end
		else
			http_openBrowserUrl(jump_to);  --跳转到网页
		end
	end
end

function RemoveOverdueMail()
	local curtime = os.time();
	print("kekeke RemoveOverdueMail", curtime, mailservice.mails);
	for i = #(mailservice.mails), 1, -1  do
		if mailservice.mails[i].end_time > 0 and curtime > mailservice.mails[i].end_time then
			table.remove(mailservice.mails, i);
		end
	end
end

--------------------------------------- 邮件界面逻辑 ------------------------------------------------

local MaxMails = 20;
local MailTemplateW = 287;
local MailTemplateH = 87;

local CurMailIndex = nil;

local MailFrame_FirstShow = true;

local MailBarFullnames = {};
local MailBarShowOpBtns = {};

-- 邮件系统初始化
function MailFrame_OnLoad()
	for i = 1, MaxMails do
		local mailbar = getglobal("Mail"..i);
		mailbar:SetPoint("topleft", "MailFrameMailListPlane", "topleft", 0, (i-1)*(MailTemplateH+2)-2);
		UpdateSingleMailbarOpState(i, false);
	end
	SetCurMail(nil);

	-- 生成本地测试邮件
	CreateLocalTestMail();
end

-- 邮件界面显示时调用
function MailFrame_OnShow()
	getglobal("MailFrameMask"):Show();

	var_dump(mailservice.mails);
	UpdateMailList();
	ReqGetMailList(true);
end

-- 邮件界面隐藏时调用
function MailFrame_OnHide()
	getglobal("MailFrameMask"):Hide();
end

-- 关闭邮件界面
function MailFrameCloseBtn_OnClick()
	getglobal("MailFrame"):Hide();
end

-- 邮件界面更新逻辑
function MailFrame_OnUpdate()
end

-- 删除邮件按钮点击事件
function MailTemplateDeleteBtn_OnClick()
	local mailbar = this:GetParentFrame();
	local index = mailbar:GetClientID();

	MessageBox(1, GetS(4035));
	getglobal("MessageBoxFrame"):SetClientUserData(0, index);
	getglobal("MessageBoxFrame"):SetClientString("删除邮件");
end

-- 邮件内容文本点击事件
function MailContText_OnClick()
	Log("MailContText_OnClick arg1:"..arg1);
	Log("MailContText_OnClick arg2:"..arg2);
	if arg2 == "connoisseur_ins" then	--鉴赏家说明
		getglobal("ConnoisseurHelpFrame"):Show();
	end
end

-- 领取邮件物品按钮点击事件
function MailFrameMailContTakeBtn_OnClick()
	TakeMailItems(GetCurMail());
	UpdateCurMailContent();
end

-- 跳转按钮点击事件
function MailFrameMailContGotoBtn_OnClick()
	DoMailJump(GetCurMail());
end

-- 邮件条目左箭头按钮点击事件
function MailTemplateContLeftArrowBtn_OnClick()
	local mailcont = this:GetParentFrame();
	local mailbar = mailcont:GetParentFrame();
	local index = mailbar:GetClientID();
	UpdateSingleMailbarOpState(index, true);
end

-- 邮件条目右箭头按钮点击事件
function MailTemplateContRightArrowBtn_OnClick()
	local mailcont = this:GetParentFrame();
	local mailbar = mailcont:GetParentFrame();
	local index = mailbar:GetClientID();
	UpdateSingleMailbarOpState(index, false);
end

-- 邮件条目点击事件
function MailTemplateCont_OnClick()
	local mailcont = this;
	local mailbar = mailcont:GetParentFrame();
	local index = mailbar:GetClientID();
	UpdateSingleMailbarOpState(index, true);
	SetCurMail(index);
end

-- 邮件列表更新完成时调用
function MailFrame_OnMailsPulled()
	UpdateMailList();
	UpdateMiniLobbyFrameMailRedTag();
end

-- 更新邮件列表
function UpdateMailList()
	for i = 1, MaxMails do
		local mailbar = getglobal("Mail"..i);

		if i <= #mailservice.mails then
			mailbar:Show();
			UpdateSingleMailbarContent(i);  -- 更新单个邮件条目的内容
		else
			mailbar:Hide();  -- 隐藏多余的邮件条目
		end
	end

	-- 设置邮件列表的高度
	local totalHeight = (#mailservice.mails) * 87;
	if totalHeight < 438 then
		totalHeight = 438;
	end
	getglobal("MailFrameMailListPlane"):SetSize(MailTemplateW, totalHeight);

	-- 根据是否有邮件显示提示文本
	if #mailservice.mails == 0 then
		getglobal("MailFrameNoMailText"):SetText(GetS(4092));  -- 无邮件提示
	else
		getglobal("MailFrameNoMailText"):SetText(GetS(4081));  -- 邮件列表提示
	end

	-- 更新当前选中邮件的内容
	UpdateCurMailContent();
end

-- 更新单个邮件条目的内容
function UpdateSingleMailbarContent(index)
	local maildata = mailservice.mails[index];
	local mailbar = getglobal("Mail"..index);

	local mailbarname = mailbar:GetName();
	maildata = maildata or {};

	-- 更新邮件标题
	MailBarFullnames[index] = maildata.title or "";
	UpdateSingleMailbarTitle(index);

	-- 更新邮件发送时间
	local create_time = os.date("*t", maildata.create_time or 0);
	local create_time_str = string.format("%d-%d-%d", create_time.year, create_time.month, create_time.day);
	getglobal(mailbarname.."ContTime"):SetText(create_time_str);

	-- 更新已读状态
	if maildata.have_read then
		getglobal(mailbarname.."ContReadTagBkg"):Show();
		getglobal(mailbarname.."ContReadTagText"):Show();
	else
		getglobal(mailbarname.."ContReadTagBkg"):Hide();
		getglobal(mailbarname.."ContReadTagText"):Hide();
	end
end

-- 更新单个邮件条目的标题
function UpdateSingleMailbarTitle(index)
	local showOpBtns = MailBarShowOpBtns[index] or false;
	local fullname = MailBarFullnames[index] or "";

	-- 根据是否显示操作按钮调整标题显示
	if showOpBtns and #fullname > 8 then
		getglobal("Mail"..index.."ContName"):SetText(string.sub(fullname, 0, 6).."...");
	else
		getglobal("Mail"..index.."ContName"):SetText(fullname);
	end
end

-- 更新单个邮件条目的操作按钮状态
function UpdateSingleMailbarOpState(index, showOpBtns)
	local mailbar = getglobal("Mail"..index);
	local mailbarname = mailbar:GetName();
	MailBarShowOpBtns[index] = showOpBtns;
	UpdateSingleMailbarTitle(index);

	-- 根据是否显示操作按钮调整界面
	if showOpBtns then
		getglobal(mailbarname.."Cont"):SetSize(193, 87);
		getglobal(mailbarname.."ContLeftArrowBtn"):Hide();
		getglobal(mailbarname.."ContRightArrowBtn"):Show();
		getglobal(mailbarname.."DeleteBtn"):Show();
	else
		getglobal(mailbarname.."Cont"):SetSize(287, 87);
		getglobal(mailbarname.."ContLeftArrowBtn"):Show();
		getglobal(mailbarname.."ContRightArrowBtn"):Hide();
		getglobal(mailbarname.."DeleteBtn"):Hide();
	end
end

-- 设置当前选中的邮件
function SetCurMail(index)
	CurMailIndex = index;
	if CurMailIndex then
		UpdateCurMailContent();

		-- 如果邮件未读，标记为已读
		local maildata = GetCurMail();
		if maildata.have_read == false then
			SetMailReaded(maildata);
			UpdateSingleMailbarContent(index);
		end
	else
		UpdateCurMailContent(nil);
	end
end

-- 获取当前选中的邮件
function GetCurMail()
	return mailservice.mails[CurMailIndex];
end

-- 更新当前选中邮件的内容
function UpdateCurMailContent()
	Log("UpdateCurMailContent");

	local maildata = GetCurMail();
	if maildata then
		-- 显示邮件内容
		getglobal("MailFrameNoMailBkg"):Hide();
		getglobal("MailFrameNoMailText"):Hide();
		getglobal("MailFrameMailCont"):Show();

		-- 更新邮件标题和内容
		getglobal("MailFrameMailContTitle"):SetText(maildata.title or "");
		getglobal("MailFrameMailContText"):SetText(maildata.content or "", 140, 103, 84);

		-- 更新邮件过期时间
		if maildata.end_time > 0 then
			local curtime = os.time();
			local remining_hours = (maildata.end_time - curtime) / 3600;
			if remining_hours > 0 then
				local days = math.floor(remining_hours / 24);
				local hours = math.floor(remining_hours - days * 24);

				Log("  time = "..curtime..", "..maildata.end_time);
				Log("  remining_hours = "..remining_hours..", "..days..", "..hours);

				getglobal("MailFrameMailContTime"):SetText(GetS(4086)..days..GetS(4087)..hours..GetS(4088));
			else
				getglobal("MailFrameMailContTime"):SetText(GetS(4086)..GetS(1057));
			end
			getglobal("MailFrameMailContTime"):Show();
		else
			getglobal("MailFrameMailContTime"):Hide();
		end

		-- 更新邮件附件物品
		for i = 1, 5 do
			local itemui = getglobal("MailFrameMailContItem"..i);
			if i <= #maildata.items and _G.check_use_new_server() then
				local item = maildata.items[i];
				itemui:Show();
				g_SetItemTexture(getglobal(itemui:GetName().."ItemIcon"), item.id);
				getglobal(itemui:GetName().."ItemNum"):SetText(tostring(item.count));

				local itemDef = DefMgr:getItemDef(item.id);
				if itemDef then
					getglobal(itemui:GetName().."ItemName"):SetText(itemDef.Name);
				end
			else
				itemui:Hide();
			end
		end

		-- 更新跳转按钮
		if maildata.jump_to then
			getglobal("MailFrameMailContGotoBtnNormal"):SetGray(false);
			getglobal("MailFrameMailContGotoBtnPushedBG"):SetGray(false);
			getglobal("MailFrameMailContGotoBtn"):Show();
			if maildata.jump_to == 19 or maildata.jump_to == "19" then
				getglobal("MailFrameMailContGotoBtnText"):SetText(GetS(1256));
				if getExpert().stat == 2 then
					getglobal("MailFrameMailContGotoBtnNormal"):SetGray(true);
					getglobal("MailFrameMailContGotoBtnPushedBG"):SetGray(true);
				end
			else
				getglobal("MailFrameMailContGotoBtnText"):SetText(GetS(4084));
			end
		else
			getglobal("MailFrameMailContGotoBtn"):Hide();
		end

		-- 更新领取按钮
		if #maildata.items > 0 and _G.check_use_new_server() then
			getglobal("MailFrameMailContTakeBtn"):Show();

			if maildata.have_taken then
				getglobal("MailFrameMailContTakeBtn"):Disable();
				getglobal("MailFrameMailContTakeBtnNormal"):SetGray(true);
				getglobal("MailFrameMailContTakeBtnText"):SetText(GetS(4091));
			else
				getglobal("MailFrameMailContTakeBtn"):Enable();
				getglobal("MailFrameMailContTakeBtnNormal"):SetGray(false);
				getglobal("MailFrameMailContTakeBtnText"):SetText(GetS(4083));
			end
		else
			getglobal("MailFrameMailContTakeBtn"):Hide();
		end
	else
		-- 如果没有选中邮件，显示无邮件提示
		getglobal("MailFrameNoMailBkg"):Show();
		getglobal("MailFrameNoMailText"):Show();
		getglobal("MailFrameMailCont"):Hide();
	end
end