
SelectRoleIndex = -1; 
RoleNickName = "";	
GameUIGuideStep = 0;
--------------------------------------------------------SelectRoleFrame--------------------------------------------
--[[
local t_RoleBindId = { 2, 4, 3, 5, 6 };
local t_PlayerIndices = { 
				{index=1, roleName="player02xiaonanhai"},
				{index=0, roleName="player01dashu"},
				{index=7, roleName="player08dama"},
				{index=6, roleName="player07xiaonvhai"},
				{index=5, roleName="player06xionghaizi"},
			};
]]

local t_RoleBindId = {2, 3};
local t_PlayerIndices = { 
				{index=1, roleName="player02xiaonanhai"},
				{index=7, roleName="player08xiaonvhai"},
			};
local t_RoleInfo ={
			{nameId=538, desc="    原名巴扎·黑，从小生活在原始部落，拥有较强的生存能力", effectId=1103},
			{nameId=584, desc="	妮妮是巴扎的妹妹，心地善良，喜欢大自然的花花草草", effectId=1104},	
		}

function SelectRoleFrame_OnLoad()
	local SelectRoleView = getglobal("SelectRoleView")
	--SelectRoleView:addBackgroundEffect("particles/1101.ent", 0, 0, 0);
	SelectRoleView:setCameraWidthFov(30);
	SelectRoleView:setCameraLookAt(0, 220, -1200, 0, 128, 0);
	SelectRoleView:setActorPosition(-220, 0, -320);

	local env_ = get_game_env();
	Log( "call JumpEnvFrame_OnShow, " .. env_ );
	if env_==1 or env_==10 then
		getglobal("SelectRoleFrameBirthSelect"):Show()
	end
	
	


end

function SelectRoleFrame_OnEvent()
end

function SelectRoleFrame_OnShow()
	local isLoadBgWorld = false;
	threadpool:work(function ()
		while not isLoadBgWorld do
			if ClientCurGame then
				ClientCurGame:loadBGWorld();
				isLoadBgWorld = true;
			end
			threadpool:wait(0.1);
		end
	end)

	getglobal("InputRoleNameFrame"):Show();		
	InputRoleNameFrameRandomBtn_OnClick();
	local SelectRoleView = getglobal("SelectRoleView")
	for i=1, 2 do
		local player = UIActorBodyManager:getRoleBody(t_PlayerIndices[i].index);
		player:attachUIModelView(SelectRoleView, i-1);
		SelectRoleView:bindActorToAnchor(t_RoleBindId[i], i-1);
		SelectRoleView:playActorAnim(100100,i-1);		
	end
	SelectRoleView:playEffect(1038, 0);
	SelectRoleView:playEffect(1038, 1);

	--初始选择小男孩
	CurSelectIndex = 0;
	SelectRoleIndex = 0;
	SelectRoleView:playActorAnim(100108, SelectRoleIndex);
	SelectRoleView:setActorCollide(false, SelectRoleIndex);
	SelectRoleView:setActorScale(1.4, 1.4, 1.4, SelectRoleIndex);
	SelectRoleView:playEffect(t_RoleInfo[SelectRoleIndex+1].effectId, SelectRoleIndex);
end

local CurSelectIndex = -1;
function SelectRoleFrame_OnMouseDown()
	local SelectRoleView = getglobal("SelectRoleView")
	local index = SelectRoleView:getActorOnScreenPoint(GetCursorPosX(),GetCursorPosY());
	if index ~= -1 then
		CurSelectIndex = index;
		SelectRoleView:setActorScale(1.0, 1.0, 1.0, CurSelectIndex);	
	end
end

function SelectRoleFrame_OnMouseUp()
	if CurSelectIndex ~= -1 then
		local SelectRoleView = getglobal("SelectRoleView")

		if SelectRoleIndex ~= -1 then
		--	SelectRoleView:bindActorToAnchor(t_RoleBindId[SelectRoleIndex+1], SelectRoleIndex);
			SelectRoleView:playActorAnim(100100, SelectRoleIndex);
			SelectRoleView:setActorCollide(true, SelectRoleIndex);
			SelectRoleView:setActorScale(1.0, 1.0, 1.0, SelectRoleIndex);
			SelectRoleView:stopEffect(t_RoleInfo[SelectRoleIndex+1].effectId, SelectRoleIndex);
			SelectRoleView:playEffect(1038, SelectRoleIndex);
		end
		
		SelectRoleIndex = CurSelectIndex;
	--	SelectRoleView:bindActorToAnchor(1, SelectRoleIndex);
		SelectRoleView:playActorAnim(100108, SelectRoleIndex);
		SelectRoleView:setActorCollide(false, SelectRoleIndex);

		SelectRoleView:setActorScale(1.4, 1.4, 1.4, SelectRoleIndex);
		CurSelectIndex = -1;
		
		SelectRoleView:stopEffect(1038, SelectRoleIndex);
		SelectRoleView:playEffect(t_RoleInfo[SelectRoleIndex+1].effectId, SelectRoleIndex);
	end
	
end

function SelectRoleFrame_OnHide()
	local SelectRoleView = getglobal("SelectRoleView")
	if SelectRoleIndex ~= -1 then 
		SelectRoleView:setActorScale(1.0, 1.0, 1.0, SelectRoleIndex);
		SelectRoleView:stopEffect(t_RoleInfo[SelectRoleIndex+1].effectId, SelectRoleIndex);
	end
	SelectRoleView:stopEffect(1038, 0);
	SelectRoleView:stopEffect(1038, 1);

	ClientCurGame:unloadBGWorld();
end

function EnterLobby()
	if not AccountManager:getNoviceGuideState("noviceteach") and ClientMgr:isMobile() then
		AccountManager:setNoviceGuideState("noviceteach", true);
	end
	
    local uin = AccountManager:getUin() or 0
    
    if uin < 1000 then
        getglobal("AccountLoginFrame"):Show();
        getglobal("SelectRoleFrame"):Hide();
        getglobal("MiniLobbyFrame"):Show();
    else
        getglobal("SelectRoleFrame"):Hide();
        getglobal("MiniLobbyFrame"):Show();
    end
end

function SelectRoleFrameSkipNextBtn_OnClick()
 	if AccountManager:requestEnterWorld(NewbieWorldId) then
		ClientMgr:statisticsGameEvent("EnterSurviveWNum");
		getglobal("SelectRoleFrame"):Hide();
		ShowLoadingFrame();
	end
end
--------------------------------InputRoleNameFrame-----------------------------------------------
local isTrueModify = false;
function InputRoleNameFrame_OnShow()
	InputRoleNameFrameRandomBtn_OnClick();
--	local uvTex = getglobal("InputRoleNameFrameOkBtnUVAnimationTex");
--	uvTex:Show();
--	uvTex:SetUVAnimation(120, true);
end

function InputRoleNameFrameNameEdit_OnFocusGained()
	if not isTrueModify then
		isTrueModify = true;
		ClientMgr:statisticsGameEvent("ModifyName", AccountManager:getUin());
	end
end

function InputRoleNameFrameNameEdit_OnFocusLost()
	--[[
	if ReplaceFilterString(getglobal("InputRoleNameFrameNameEdit"):GetText()) then 
		InputRoleNameFrameRandomBtn_OnClick();
	end
	]]
end

function InputRoleNameFrameNameEdit_OnEnterPressed()
	UIFrameMgr:setCurEditBox(nil);
	InputRoleNameFrameOkBtn_OnClick();
end

function InputRoleNameFrameOkBtn_OnClick()
	local nameText = getglobal("InputRoleNameFrameNameEdit"):GetText();
	--提示角色名有敏感词
	if CheckFilterString(nameText) then
		return;
	end
	if nameText == "" then
		--提示角色名不能为空
		ShowGameTips(GetS(45), 3)
		return;
	end
	--创建角色
	local i = ClientCurGame:getSelectRoleIndex();
	if i < 0 then
		ShowGameTips(GetS(89), 3)
		return;
	end
	local user_birth={year=0,month=0}
	local index = 0
	local month_number={"$4850",GetS(4851),GetS(4852),GetS(4853),GetS(4854),GetS(4855),GetS(4856),GetS(4857),GetS(4858),GetS(4859),GetS(4860),GetS(4861)}
	local user_month=getglobal("SelectRoleFrameBirthSelectMonthTitleName"):GetText()
	local user_year=getglobal("SelectRoleFrameBirthSelectYearTitleName"):GetText()
	local env_ = get_game_env();
	Log( "call JumpEnvFrame_OnShow, " .. env_ );
	if env_==1 or env_==10 then
		if user_month==GetS(4844) or user_year==GetS(4843) then
			
			local duration=0.5
			local interval=0.25
			if not (AnimMgr.playing and next(AnimMgr.playing)~=nil) then
				
				AnimMgr:playBlink("SelectRoleFrameBirthSelectYearTitle", duration, interval);
				AnimMgr:playBlink("SelectRoleFrameBirthSelectMonthTitle", duration, interval);
					
			end
			return
		else
			for i=1,12 do
				if month_number[i]==user_month then
					index=i;
					break;
				end
			end
			local u_year=tonumber(user_year)
			if u_year==nil then
				user_birth.year=tonumber(os.date("%Y")-41)
			else
				user_birth.year=u_year
			end

		
			user_birth.month=tonumber(index)
			if AccountManager.set_user_birthday then
				AccountManager:set_user_birthday(user_birth)
			end
		
		end
	end
	

	SelectRoleIndex = i;
	if AccountManager:requestModifyRole(nameText, t_PlayerIndices[SelectRoleIndex+1].index+1, 0) then
		-- if ClientMgr:getApiId() == 89 then
		-- 	ClientMgr:sdkCreateRole();
		-- end
		local uin = AccountManager:getUin();
		local nickName = AccountManager:getNickName();
		ClientMgr:statisticsGameChooseRole(t_PlayerIndices[SelectRoleIndex+1].roleName, nickName, uin);
		MessageBox(6, GetS(91));
		getglobal("MessageBoxFrame"):SetClientString("进入教学");
		statisticsGameEvent(901, "%s", "NoviceGuidePopUps","save",true);
		ClientMgr:statisticsGameEvent("EnterLobby");
	else
		ClientMgr:statisticsGameEvent("EnterLobbyFail");
		ShowGameTips(GetS(583), 3);
	end



end

function InputRoleNameFrameRandomBtn_OnClick()
	local nickname = DefMgr:getRandomName(0)
	--[[
	if not ClientCurGame:requestCheckNickname(nickname) then
		nickname = nickname..(math.random(1,999))
	end
	]]
	getglobal("InputRoleNameFrameNameEdit"):SetText(nickname)
end


--玩家出生日期设置


function New_BirthSelect_OnLoad( ... )
	--初始化出生日期UI
	getglobal("SelectRoleFrameBirthSelectTitle"):SetText(GetS(4840))
	local name1="SelectRoleFrameBirthSelectMonthListM"
	local name2="SelectRoleFrameBirthSelectYearListY"
	local base=-11
	local months={GetS(4861),GetS(4860),GetS(4859),GetS(4858),GetS(4857),GetS(4856),GetS(4855),GetS(4854),GetS(4853),GetS(4852),GetS(4851),GetS(4850)}
	for i=1,12 do
		getglobal(name1..i):SetPoint("bottom","SelectRoleFrameBirthSelectMonthListPlane","bottom",0,base-51*(i-1))
		getglobal(name1..i.."Num"):SetText(months[i])
	end
	--[[
	getglobal(name1.."1Num"):SetText("December")
	getglobal(name1.."2Num"):SetText("November")
	getglobal(name1.."3Num"):SetText("October")
	getglobal(name1.."4Num"):SetText("September")
	getglobal(name1.."5Num"):SetText("August")
	getglobal(name1.."6Num"):SetText("July")
	getglobal(name1.."7Num"):SetText("June")
	getglobal(name1.."8Num"):SetText("May")
	getglobal(name1.."9Num"):SetText("April")
	getglobal(name1.."10Num"):SetText("March")
	getglobal(name1.."11Num"):SetText("February")
	getglobal(name1.."12Num"):SetText("January")
	]]--

	for i=1,40 do
		local base_year=os.date("%Y")-40
		getglobal(name2..i):SetPoint("bottom","SelectRoleFrameBirthSelectYearListPlane","bottom",0,base-51*(i-1))
		if i==1 then
			getglobal(name2..i.."Num"):SetText(GetS(4862).."1979")
		else
			getglobal(name2..i.."Num"):SetText(tostring(base_year+i-1))
		end
	end

	getglobal("SelectRoleFrameBirthSelectTitle2"):SetText(GetS(4845))
		


end

function New_MonthSelect_OnClick( ... )

	
	
	local name=this:GetName()
	if name=="SelectRoleFrameBirthSelectMonthTitle" then
		getglobal("SelectRoleFrameBirthSelectMonthList"):setCurOffsetY(-151)
	elseif name=="SelectRoleFrameBirthSelectYearTitle" then
		getglobal("SelectRoleFrameBirthSelectYearList"):setCurOffsetY(-856)
	end
	local parent_name=this:GetParentFrame():GetName()
	if getglobal(name.."Down"):IsShown() then
		getglobal(name.."Down"):Hide()
		getglobal(name.."Up"):Show()
		getglobal(parent_name.."List"):Show()
		getglobal(parent_name.."ListBkg"):Show()
		getglobal(parent_name.."Bar"):Show()
	else
		getglobal(name.."Up"):Hide()
		getglobal(name.."Down"):Show()
		getglobal(parent_name.."List"):Hide()
		getglobal(parent_name.."ListBkg"):Hide()
		getglobal(parent_name.."Bar"):Hide()
	end

end

function New_BirthTime_OnClick( ... )
	local name=this:GetName() 
	local parent=this:GetParentFrame():GetName()
	local time=getglobal(name.."Num"):GetText()
	
	if parent=="SelectRoleFrameBirthSelectMonthList" then
	
		getglobal("SelectRoleFrameBirthSelectMonthTitleName"):SetText(time)
		getglobal(parent):Hide()
		getglobal(parent.."Bkg"):Hide()
		getglobal("SelectRoleFrameBirthSelectMonthBar"):Hide()
		getglobal("SelectRoleFrameBirthSelectMonthTitleDown"):Show()
		getglobal("SelectRoleFrameBirthSelectMonthTitleUp"):Hide()

	else
		
		getglobal("SelectRoleFrameBirthSelectYearTitleName"):SetText(time)
		getglobal(parent):Hide()
		getglobal(parent.."Bkg"):Hide()
		getglobal("SelectRoleFrameBirthSelectYearBar"):Hide()
		getglobal("SelectRoleFrameBirthSelectYearTitleDown"):Show()
		getglobal("SelectRoleFrameBirthSelectYearTitleUp"):Hide()
	end
end

function New_MonthBar_OnValueChanged(...)
	local value=this:GetValue()

	local bar=getglobal("SelectRoleFrameBirthSelectMonthBar")
	if value>=299 then
		value=303
		bar:SetValue(value)
	elseif value<=3 then
		value=0
		bar:SetValue(value)
	end

	

	local sliderFrame=getglobal("SelectRoleFrameBirthSelectMonthList")
	sliderFrame:setCurOffsetY(-value)
	
	
end

function New_YearBar_OnValueChanged( ... )
	local value=this:GetValue()
	local bar=getglobal("SelectRoleFrameBirthSelectYearBar")
	if value>=1700 then
		value=1731
		bar:SetValue(value)
	elseif value<=6 then
		value=0
		bar:SetValue(value)
	end

	
	local sliderFrame=getglobal("SelectRoleFrameBirthSelectYearList")
	sliderFrame:setCurOffsetY(-value)
	
end

function New_MonthSlide_OnMouseWheel()
	local sliderFrame=getglobal("SelectRoleFrameBirthSelectMonthList")
	local bar=getglobal("SelectRoleFrameBirthSelectMonthBar")
	local offsetY=sliderFrame:getCurOffsetY()
	
	
	bar:SetValue(-offsetY)
end

function New_YearSlide_OnMouseWheel()
	local sliderFrame=getglobal("SelectRoleFrameBirthSelectYearList")
	local bar=getglobal("SelectRoleFrameBirthSelectYearBar")
	local offsetY=sliderFrame:getCurOffsetY()
	
	
	bar:SetValue(-offsetY)
end