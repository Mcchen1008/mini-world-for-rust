
local antiAddictionState = 0;
local LastSaveFileTime = 0;
function UpdateAntiAddiction()  --防沉迷
	if GetTimeOnline == nil then return end

	local t = GetTimeOnline();--ClientMgr:timeAntiaddictionStartup(); 
	local hour = 3600;

	if not UseTpRealNameAuth() then
		if LastSaveFileTime == 0 then
			LastSaveFileTime = os.time();
		end

		if os.time() - LastSaveFileTime > 60*5 then	--每五分钟保存一下防沉迷数据
			LastSaveFileTime = os.time();
			print("kekeke UpdateAntiAddiction save");
			SaveAntiAddictionFile();

			if isSdkRealName() and ClientMgr.sdkRealNameAuth then
				ClientMgr:sdkRealNameAuth();
			end
		end	
	end

	if antiAddictionState == 0 then
		if t > 1*hour then
			ShowAntiAddictionMsg(GetS(3690));
			antiAddictionState = 1;
		end
	elseif antiAddictionState == 1 then
		if t > 2*hour then
			ShowAntiAddictionMsg(GetS(4521));
			antiAddictionState = 2;
		end
	elseif antiAddictionState == 2 then
		if t > 3*hour then
			ShowAntiAddictionMsg(GetS(3691));
			antiAddictionState = 3;
		end
	elseif antiAddictionState == 3 then
		if t > (3*hour + 20) then
			ShowAntiAddictionMsg(GetS(3692));
			antiAddictionState = 4;
			SetFcmRate(0);
		end
	elseif antiAddictionState >= 4 then
		if t > (3*hour + 20 + (antiAddictionState - 3)*15*60 ) then
			ShowAntiAddictionMsg(GetS(3692));
			antiAddictionState = antiAddictionState + 1;
		end
	end
end

function ShowAntiAddictionMsg(msg)
	if isSdkRealName() and ClientMgr.sdkRealNameAuth then
		ClientMgr:sdkRealNameAuth()
		if not sdkRealNameFlag then
			return
		end
	end

	--MessageBox(4, GetS(3693));
	getglobal("AntiAddictMsgFrame"):Show();
	getglobal("AntiAddictMsgFrameDesc"):SetText(msg, 98, 65, 48);
end

function AntiAddictMsgFrameCenterBtn_OnClick()
	getglobal("AntiAddictMsgFrame"):Hide();
end

function AntiAddictMsgFrame_OnShow()
	if ClientCurGame and ClientCurGame:isInGame() and not getglobal("AntiAddictMsgFrame"):IsReshow() then
		ClientCurGame:setOperateUI(true);
	end
end

function AntiAddictMsgFrame_OnHide()
	if ClientCurGame and ClientCurGame:isInGame() and not getglobal("AntiAddictMsgFrame"):IsRehide() then
		ClientCurGame:setOperateUI(false);
	end
end
