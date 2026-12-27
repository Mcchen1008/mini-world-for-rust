
BUFF_MAX_NUM = 80;

function BuffFrame_OnLoad()
	this:setUpdateTime(0.05);
	for i=1, BUFF_MAX_NUM do
		local buff = getglobal("BuffFrameInfoBuff"..i);
		buff:SetPoint("topleft", "BuffFrameInfoPlane", "topleft", 0, (i-1)*70);
	end
end

function BuffFrameCloseBtn_OnClick()
	local buffFrame 	= getglobal("BuffFrame");
	buffFrame:Hide();
end

function BuffFrame_OnShow()
	HideAllFrame("BuffFrame", true);

	if not getglobal("NewStoreFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end
end

function BuffFrame_OnHide()
	ShowMainFrame();
	local buffFrameInfo 	= getglobal("BuffFrameInfo");
	buffFrameInfo:resetOffsetPos();

	if not getglobal("BuffFrame"):IsRehide() then
			ClientCurGame:setOperateUI(false);
	end
end

function BuffFrame_OnUpdate()
	if MainPlayerAttrib == nil then return end 
	local num = MainPlayerAttrib:getBuffNum();

	local buffFrameInfoPlane 	= getglobal("BuffFrameInfoPlane");
	if num <= 6 then
		buffFrameInfoPlane:SetSize(760, 395);
	else
		buffFrameInfoPlane:SetSize(760, 395+(num-6)*70);
	end

	for i=1, BUFF_MAX_NUM do
		local frame = getglobal("BuffFrameInfoBuff"..i);
		if i <= num then
			local info = MainPlayerAttrib:getBuffInfo(i-1);
			if info.def.IconName ~= '' then
				frame:Show();
				local icon 		= getglobal("BuffFrameInfoBuff"..i.."Icon");
				local desc 		= getglobal("BuffFrameInfoBuff"..i.."Desc");
				local remainTime 	= getglobal("BuffFrameInfoBuff"..i.."RemainTime");
				icon:SetTexture("ui/bufficons/"..info.def.IconName..".png")
				local text = info.def.Name.."："..info.def.Desc;

				-- 文字过长用 ... 代替
				if string.len(text) > 57 then
					local dstString = string.sub(text, 1, 57);
					dstString = dstString.."...";
					desc:SetText(dstString);
				else
					desc:SetText(text);
				end

				local time = math.ceil( info.ticks*0.05 );
				local timetext = math.floor(time/60)..":"..math.mod(time, 60);
				if time >= 9999 then
					timetext = GetS(680);
				end
				remainTime:SetText(timetext);

				if info.def.Type == 0 then			--有益
					desc:SetTextColor(197, 246, 28);
					remainTime:SetTextColor(197, 246, 28);
				elseif info.def.Type == 1 then			--不利
					desc:SetTextColor(251, 76, 7);	
					remainTime:SetTextColor(251, 76, 7);
				end
			else 
				frame:Hide();
			end
		else
			frame:Hide();
		end	
	end
end