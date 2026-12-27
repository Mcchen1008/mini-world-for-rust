local LettersTitle = ""
local LettersAuthor = ""
local LettersContext = ""
local LettersUin = 0

local translated = false;
local LettersTitleTranslate =""
local LettersContextTranslate="";


function LettersParse(str)
    local LettersUin = 0
    local LettersAuthor = ""
    local LettersTitle = ""
    local LettersContext = ""
        
    while (str ~= nil and string.len(str) > 0) do
        local pos_beg = 1
        local pos_end = string.find(str, "|")

        if pos_end == nil then
            break
        end
        LettersUin = tonumber(string.sub(str, pos_beg, pos_end-1), 10)

        pos_beg = pos_end+1
        pos_end = string.find(str, "|", pos_beg)
        if pos_end == nil then
            break
        end
        LettersAuthor = string.sub(str, pos_beg, pos_end-1)

        pos_beg = pos_end+1
        pos_end = string.find(str, "|", pos_beg)
        if pos_end == nil then
            break
        end
        LettersTitle = string.sub(str, pos_beg, pos_end-1)
        
        pos_beg = pos_end+1
        LettersContext = string.sub(str, pos_beg)
        break
    end

    return LettersUin, LettersAuthor, LettersTitle, LettersContext;
end

function LettersFrame_OnLoad()
    getglobal("LettersContextTip"):SetText(GetS(6076), 132,96,72)

    for i=1, 50 do
        local line = getglobal("SepratingLine"..i);
        line:SetPoint("topleft", "LettersContext", "topleft", 0, (i)*25);
    end
    for i=51, 100 do
        local line = getglobal("SepratingLine"..i);
        line:SetPoint("topleft", "LettersContext2", "topleft", 0, (i-50)*25);
    end
end

function LettersFrame_OnEvent()

end

function LettersFrame_OnShow()
    local grid = CurMainPlayer:getBackPack():index2Grid(CurMainPlayer:getCurShortcut() + SHORTCUT_START_INDEX)
    local str = grid:getUserdataStr()

    LettersFrameClearBtn_OnClick()

    if string.len(str) > 0 then
        LettersUin, LettersAuthor, LettersTitle, LettersContext= LettersParse(str)

        getglobal("LettersAuthor"):SetText(GetS(6077).." : "..LettersAuthor, 132,96,72)

        if LettersUin == CurMainPlayer:getUin() then
            getglobal("LettersTitle"):SetText(LettersTitle)
            getglobal("LettersContext"):SetText(LettersContext)
        else
            if if_open_google_translate_map_letter() then
                getglobal("LettersFrameTranslateBtn"):Show();
            else
                getglobal("LettersFrameTranslateBtn"):Hide();
            end
            getglobal("LettersTitle2Text"):SetText(LettersTitle)
            getglobal("LettersContext2"):SetText(LettersContext)

            getglobal("LettersFrameClearBtn"):Hide()
            getglobal("LettersFrameSaveBtn"):Hide()
            getglobal("LettersTitle"):Hide()
            getglobal("LettersSlidingFrame"):Hide()
            getglobal("LettersTitle2"):Show()
            getglobal("LettersSlidingFrame2"):Show()
        end
    end
    
    if getglobal("LettersSlidingFrame"):IsShown() and string.len(LettersContext) == 0 then
        getglobal("LettersContextTip"):Show()
    else
        getglobal("LettersContextTip"):Hide()
    end

	if getglobal("LettersTitle"):IsShown() then
		SetCurEditBox("LettersTitle");
	end

    if not getglobal("LettersFrame"):IsReshow() then
        ClientCurGame:setOperateUI(true);
    end
	HideAllFrame("PaletteFrame", true);
end

function LettersFrame_OnHide()
    if not getglobal("LettersFrame"):IsRehide() then
        ClientCurGame:setOperateUI(false);
    end

	ShowMainFrame();
end

function LettersTranslateBtn_OnClick()
    
    local title2Frame = getglobal("LettersTitle2Text");
    local context2Frame = getglobal("LettersContext2");

    if translated then
        title2Frame:SetText(LettersTitle);
        context2Frame:SetText(LettersContext);
        translated = false;
    else
        if LettersTitleTranslate =="" and LettersContextTranslate =="" then
            local title2 = title2Frame:GetText();
            local context2 = context2Frame:GetText();
            if title2 ~= "" then
                LettersTitleTranslate= Google_Language_Translate(title2,get_game_lang_str());
                if LettersTitleTranslate =="" then

                    title2Frame:SetText(title2);
                    context2Frame:SetText(context2);
                    ShowGameTips(GetS(2037),3);
                    return;
                end
            end
            if context2 ~= "" then
                LettersContextTranslate = Google_Language_Translate(context2,get_game_lang_str());
                if LettersContextTranslate =="" then

                    title2Frame:SetText(title2);
                    context2Frame:SetText(context2);
                    ShowGameTips(GetS(2037),3);
                    return;
                end
            end
        end
        title2Frame:SetText(LettersTitleTranslate);
        context2Frame:SetText(LettersContextTranslate);
       
        translated = true;
    end
end

function LettersFrame_OnUpdate()

end

function LettersFrameSaveBtn_OnClick(flag)

    -- 保存数据
    if flag then
        --LettersTitle = getglobal("LettersTitle"):GetText()
        --LettersContext = getglobal("LettersContext"):GetText()

        if LettersContext_OnFocusLost() then
            local str = LettersTitle.."|"..LettersContext
            if string.len(str) == 1 then
                CurMainPlayer:writeLetters(CurMainPlayer:getCurShortcut() + SHORTCUT_START_INDEX, "")
            else
                CurMainPlayer:writeLetters(CurMainPlayer:getCurShortcut() + SHORTCUT_START_INDEX, str)
            end

            --刷新手上信纸
            CurMainPlayer:setCurShortcut(MainPlayerAttrib:getCurShotcut())
            getglobal("LettersFrame"):Hide()
        end
    else
        getglobal("LettersFrame"):Hide()
    end

    LettersTitleTranslate=""
    LettersContextTranslate = ""
    translated = false;
end

function LettersFrameClearBtn_OnClick()
    LettersTitle = ""
    LettersAuthor = ""
    LettersContext = ""

    LettersTitleTranslate=""
    LettersContextTranslate = ""
    translated = false;

    LettersUin = 0
    
    getglobal("LettersFrameClearBtn"):Hide()
    getglobal("LettersFrameSaveBtn"):Show()

    getglobal("LettersContextTip"):Show()
    getglobal("LettersTitle"):Show()
    getglobal("LettersSlidingFrame"):Show()

    getglobal("LettersTitle2"):Hide()
    getglobal("LettersSlidingFrame2"):Hide()
    
    getglobal("LettersTitle"):SetText("")
    getglobal("LettersTitle2Text"):SetText("")

    getglobal("LettersAuthor"):SetText("", 132,96,72)

    getglobal("LettersContext"):SetText("")
    getglobal("LettersContext2"):SetText("")

    getglobal("LettersSlidingFrame"):setCurOffsetY(0);
    getglobal("LettersSlidingFrame2"):setCurOffsetY(0);

    getglobal("LettersFrameTranslateBtn"):Hide();
end

function LettersTitle_OnFocusLost()
    if getglobal("LettersSlidingFrame"):IsShown() then

        LettersTitle = ReplaceFilterString(this:GetText())

        if Utf8StringLen(LettersTitle) > 40 then        
            LettersTitle = Utf8StringSub(LettersTitle, 40)
            ShowGameTips(GetS(6078), 3)
        end

        this:SetText(LettersTitle)
    end
end

function LettersTitle_OnFocusGained()

end

function LettersTitle_OnTabPressed()
	if getglobal("LettersSlidingFrame"):IsShown() then
		SetCurEditBox("LettersContext");
	end
end

function LettersContext_OnFocusLost()
    if getglobal("LettersSlidingFrame"):IsShown() then

        LettersContext = ReplaceFilterString(getglobal("LettersContext"):GetText())

        if Utf8StringLen(LettersContext) > 800 then
            --LettersContext = Utf8StringSub(LettersContext, 800)
            ShowGameTips(GetS(6079), 3);
            return false
        end

        if string.len(LettersContext) == 0 then
            getglobal("LettersContextTip"):Show()
        else
            getglobal("LettersContextTip"):Hide()
        end
    end

    return true
end

function LettersContext_OnFocusGained()
    getglobal("LettersContextTip"):Hide()
end

function LettersContext_OnTabPressed()
end

function ShowLettersFrame()
	if not getglobal("LettersFrame"):IsShown() then
		getglobal("LettersFrame"):Show()
	end
end