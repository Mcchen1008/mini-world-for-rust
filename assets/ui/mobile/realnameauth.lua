
function RealNameAuthFrameCloseBtn_OnClick()
	getglobal("RealNameAuthFrame"):Hide();
end

function RealNameAuthFrameNameEdit_OnTabPressed()
	SetCurEditBox("RealNameAuthFrameCertificateEdit");
end

function RealNameAuthFrameCertificateEdit_OnTabPressed()
	SetCurEditBox("RealNameAuthFrameNameEdit");
end

function CheckIDCodeValid(code)
	if string.match(code,"%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d") == code
		or string.match(code, "%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d%d[0-9X]") then
		return true;
	end

	return false;
end

function RealNameAuthFrameCheckBtn_OnClick()
	local name = getglobal("RealNameAuthFrameNameEdit"):GetText();
	if name == nil or name == "" then
		ShowGameTips(GetS(4992), 3);
		return;
	end

	local certificateCode = getglobal("RealNameAuthFrameCertificateEdit"):GetText();
	if certificateCode == nil or certificateCode == "" then
		ShowGameTips(GetS(4993), 3);
		return;
	end

	local ret = AccountManager:idcard_auth(tostring(certificateCode), tostring(name));
	
	if ret == ErrorCode.OK then
		getglobal("RealNameAuthFrame"):Hide();
		UpdateAdultState();
		CountFcmRate();

		local idCardInfo = AccountManager:idcard_info();
		if idCardInfo then
			if idCardInfo.age >= 18 then	--认证满18岁了
				MessageBox(4, GetS(5994));
			else
				MessageBox(4, GetS(5995));
			end
		end
	else
		if t_ErrorCodeToString then
			MessageBox(4, GetS(t_ErrorCodeToString[ret]));
		end
	end
	print("kekeke RealNameAuthFrameCheckBtn_OnClick", ret);

	local count = AccountManager:get_idcard_auth_count_for_today();
	getglobal("RealNameAuthFrameRemainNum"):SetText(GetS(1055, count));
end

function RealNameAuthFrame_OnShow()
	if ForceRealNameAuthSwitch then	--强制认证
		getglobal("RealNameAuthFrameCloseBtn"):Hide();
	else
		getglobal("RealNameAuthFrameCloseBtn"):Show();
	end

	local count = AccountManager:get_idcard_auth_count_for_today();
	getglobal("RealNameAuthFrameRemainNum"):SetText(GetS(1055, count));
end