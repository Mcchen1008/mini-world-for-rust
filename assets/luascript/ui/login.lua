-- *login.lua*
if not loadwwwcache then return end 
local class = loadwwwcache('class')
loadwwwcache('ui.base')

class.define('LoginScreenFrame', {
    --{{{
    --}}}
    --{{{
    OnInit = function (self)
        self:refresh({
            OnClick = function (this, arg1, arg2, arg3, arg4)
                --{{{
                print('LoginScreenFrame OnClick', this)

                if isEnterGame then
                    return; 
                end
                if getglobal("LoginScreenFrameProgress"):IsShown() or not isLoadFinish then
                    return;
                end
                if ClientMgr:getDataTransferState()~=0 then	
                    waitForTransferData = true;
                    return;
                end

                -- if IsOverseasVer() or ClientMgr:getApiId() < 99  then
                --     --开了隐私条款的不用勾选
                -- else
                --     local CltVersion = LuaInterface and LuaInterface.getCltVersion and LuaInterface:getCltVersion() or 0
                --     if CltVersion and CltVersion >= 28 * 256 and not getglobal("LoginScreenFrameAgreementTickIcon"):IsShown() then
                --         ShowGameTips(GetS(3837), 3);
                --         return;
                --     end
                -- end

                if getglobal("LoginScreenFrameInput"):IsShown() then
                    return;
                end

                -- facebook登录
                if ConstructorFacebookAccountInfo and ClientMgr.getApiId and ClientMgr.sdkAccountBinding and AccountManager.check_facebook_login then
                    if AccountManager:check_facebook_login() then
                        ConstructorFacebookAccountInfo(2);
                        if ClientMgr:getApiId() == 303 or ClientMgr:getApiId() == 345 then
                            ClientMgr:sdkAccountBinding(2);
                        end
                    end
                end

                if statisticsGameEvent then statisticsGameEvent(901, '%s', "requestEnterGame","save",true,"save_uin",true); end 


                if AccountManager:requestEnterGame2New() then
                    --{{{
                    isEnterGame = true;
                    ShowNoTransparentLoadLoop();
                    local code, msg = AccountManager:requestEnterGame()            
                    isEnterGame = false;
                    if code == ErrorCode.OK then	
                        isInMainGame = true;

                        if ClientMgr.getApiId and ClientMgr.AppsFlyerStatisticsGameEvent then
                            if ClientMgr:getApiId() == 345 or ClientMgr:getApiId()==303 then
                                ClientMgr:AppsFlyerStatisticsGameEvent("login");
                            end
                        end
                        
                        local uin = AccountManager:getUin();
                        local nickName = AccountManager:getNickName();
                        ClientMgr:setAccount(uin, nickName);
                        if not AccountManager:getNoviceGuideState("guideagreement") then
                            AccountManager:setNoviceGuideState("guideagreement", true);
                        end

                        AccountManager:enterGame2New();
                        AccountManager:accountDirty();

                        if msg == 'first_login' or nickName == "" then
                            getglobal("LoginScreenFrame"):Hide();

                            if IsInIosSpecialReview and IsInIosSpecialReview() then --苹果分包审核
                                CreateRoleForIosReview();
                            else
                                getglobal("SelectRoleFrame"):Show();
                                if statisticsGameEvent then statisticsGameEvent(901, "%s", "EnterSelectRole","save",true,"save_uin",true); end 

                                if ClientMgr:getNetworkState() == 0 then
                                    if statisticsGameEvent then statisticsGameEvent(901, "%s", "NotNetEnterSelectRole","save",true);end 
                                end
                            end
                            if t_autojump_service and t_autojump_service.play_together.anchorUin > 0 then
                                t_autojump_service.play_together.OnRespPlayTogether("frist_login");
                            end
                        else
                            if t_autojump_service == nil or t_autojump_service.play_together.anchorUin == 0 then
                                getglobal("LoginScreenFrame"):Hide();
                            end

                            BuddyManager:getOfflineChat();
                            if t_autojump_service == nil or t_autojump_service.play_together.anchorUin == 0 then
                                if IsInIosSpecialReview and IsInIosSpecialReview() then  --苹果分包审核
                                    getglobal("LobbyFrame"):Show();
                                else
                                    getglobal("MiniLobbyFrame"):Show();
                                end
                            end

                            if FriendServiceRefreshOnLogin then
                                FriendServiceRefreshOnLogin();
                            end

                            if uin > 1 and ClientMgr:getApiId() == 15 then	--360
                                local coinNum = AccountManager:getAccountData():getMiniCoin();
                                ClientMgr:setSdkRoleInfo(nickName, "createRole", uin, coinNum);
                            end

                            if t_autojump_service and t_autojump_service.play_together.anchorUin > 0 then
                                HideNoTransparentLoadLoop();
                                if AccountManager:isLogin() then
                                    print('kekeke AutoJoinRoom login roomserver');
                                    t_autojump_service.play_together.LoginRoomServer();
                                else
                                    t_autojump_service.play_together.OnRespPlayTogether("login_fail");
                                end
                            end
                        end
                    else
                        if code then ShowGameTips(GetS(t_ErrorCodeToString[code]), 3); end 
                        if t_autojump_service and t_autojump_service.play_together.anchorUin > 0 then
                            t_autojump_service.play_together.OnRespPlayTogether("login_fail");
                        end
                    end
                    HideNoTransparentLoadLoop();
                    --}}}
                else
                    MessageBox(4, DefMgr:getStringDef(158));
                    getglobal("MessageBoxFrame"):SetClientString( "存储空间不够" );
                    if t_autojump_service and t_autojump_service.play_together.anchorUin > 0 then
                        t_autojump_service.play_together.OnRespPlayTogether('storage_not_enough');
                    end
                end
                --}}}
            end,
            Input = {
                --{{{
                UserNameEdit = {
                    text = delegate(function ()
                        --{{{
                        local current = AccountManager:load_from_file('current')
                        local Uin = current and current.Uin or LuaInterface:getUin() or 0
                        if Uin ~= 0 then 
                            if  getShortUin then
                                Uin = getShortUin(Uin);
                            end
                            return tostring(Uin)
                        else
                            return ''
                        end 
                        --}}}
                    end ),
                },
                PasswordEdit = {
                    password = delegate(function ()
                        --{{{
                        local current = AccountManager:load_from_file('current')
                        local passwd = (current and current.Passwd) or ''
                        return passwd
                        --}}}
                    end ),
                },
                LoginBtn = {
                    OnClick = function ()
                        --{{{
                        print('LoginScreenFrame.Input.LoginBtn.OnClick')
                        if isEnterGame then
                            return; 
                        end
                        if getglobal("LoginScreenFrameProgress"):IsShown() or not isLoadFinish then
                            return;
                        end
                        if ClientMgr:getDataTransferState()~=0 then	
                            waitForTransferData = true;
                            return;
                        end
                        if (ClientMgr:isPC() or not AccountManager:getNoviceGuideState("guideagreement")) and not 
                            getglobal("LoginScreenFrameAgreementTickIcon"):IsShown() then
                            ShowGameTips(GetS(3837), 3);
                            return;
                        end

                        if statisticsGameEvent then statisticsGameEvent(901, "requestEnterGame","save",true,"save_uin",true); end 
                        if AccountManager:requestEnterGame2New() then
                            --{{{
                            isEnterGame = true;
                            ShowNoTransparentLoadLoop();
                            local name = getglobal("LoginScreenFrameInputUserNameEdit"):GetText()
                            local passwd = getglobal("LoginScreenFrameInputPasswordEdit"):GetPassWord()
                            if  getLongUin then
                                name = getLongUin(name);
                            end
                            local uin = tonumber(name)
                            if not uin then return end 
                            print('输入的Uin', uin)
                            if uin <= 1000 then 
                                print('Uin小于1000,肯定不是合法的')
                                HideNoTransparentLoadLoop();
                                return 
                            end 

                            local code, msg = AccountManager:requestEnterGameByInputuin(uin, passwd)
                            isEnterGame = false;
                            if code == ErrorCode.OK then
                                --{{{
                                isInMainGame = true;
                                getglobal("LoginScreenFrame"):Hide();

                                local uin = AccountManager:getUin();
                                local nickName = AccountManager:getNickName();
                                ClientMgr:setAccount(uin, nickName);
                                if not AccountManager:getNoviceGuideState("guideagreement") then
                                    AccountManager:setNoviceGuideState("guideagreement", true);
                                end

                                AccountManager:enterGame2New();
                                AccountManager:accountDirty();

                                if msg == 'first_login' or nickName == "" then
                                    getglobal("SelectRoleFrame"):Show();
                                    if statisticsGameEvent then statisticsGameEvent(901, "EnterSelectRole","save",true,"save_uin",true); end 

                                    if ClientMgr:getNetworkState() == 0 then
                                        if statisticsGameEvent then statisticsGameEvent("NoNetEnterSelectRole"); end 
                                    end
                                else
                                    BuddyManager:getOfflineChat();
                                    getglobal("MiniLobbyFrame"):Show()

                                    if FriendServiceRefreshOnLogin then
                                        FriendServiceRefreshOnLogin();
                                    end
                                end
                                if CSMgr.onLogin then	--热更现网版本没有此函数	
                                    CSMgr:onLogin(uin); --新服弹输入Uin框
                                end
                                --}}}
                            else
                                --ShowGameTips(GetS(t_ErrorCodeToString[code]), 3);
                            end
                            HideNoTransparentLoadLoop();
                            --}}}
                        else
                            MessageBox(4, DefMgr:getStringDef(158));
                            getglobal("MessageBoxFrame"):SetClientString( "存储空间不够" );
                        end
                        --}}}
                    end,
                },
                --}}}
            },
            Apply = {
                --{{{
                Done = {
                    OnClick = function ()
                        --输入密码注册
                        print('输入密码注册')
                        --{{{
                        if getglobal("LoginScreenFrameApplyPasswordEdit1"):GetText() ~= getglobal("LoginScreenFrameApplyPasswordEdit2"):GetText() then
                            ShowGameTips("两次输入不一致", 3)
                            return;
                        end

                        if getglobal("LoginScreenFrameApplyPasswordEdit1"):GetText() == "" then
                            ShowGameTips("密码不能为空", 3)
                            return;
                        end

                        if AccountManager:requestEnterGame2New() then
                            --{{{
                            isEnterGame = true;
                            ShowNoTransparentLoadLoop();
                            local passwd = getglobal("LoginScreenFrameApplyPasswordEdit1"):GetText()

                            local code, msg = AccountManager:requestEnterGameByInputuin(0, passwd)
                            isEnterGame = false;
                            if code == ErrorCode.OK then
                                --{{{
                                isInMainGame = true;
                                getglobal("LoginScreenFrame"):Hide();

                                local uin = AccountManager:getUin();
                                local nickName = AccountManager:getNickName();
                                ClientMgr:setAccount(uin, nickName);

                                AccountManager:enterGame2New();
                                AccountManager:accountDirty();					
                                if msg == 'first_login' or nickName == "" then
                                    getglobal("SelectRoleFrame"):Show();
                                    ClientMgr:statisticsGameEvent("EnterSelectRole");
                                    --服务器统计进入选人界面
                                    local k = "OpenSelectRoleFrame";
                                    local v = "1";
                                    local http_req_url = g_http_root.."miniw/php_cmd?act=report&"..http_getS1(uin).."&k="..k.."&v="..v;
                                    ns_http.func.rpc(http_req_url, nil);  --发送http请求

                                    if ClientMgr:getNetworkState() == 0 then
                                        ClientMgr:statisticsGameEvent("NoNetworkEnterSelectRole");
                                    end
                                else
                                    BuddyManager:getOfflineChat();
                                    getglobal("MiniLobbyFrame"):Show()
                                end
                                --}}}
                            else
                                ShowGameTips(GetS(t_ErrorCodeToString[code]), 3);
                            end
                            HideNoTransparentLoadLoop();
                            --}}}
                        else
                            MessageBox(4, DefMgr:getStringDef(158));
                            getglobal("MessageBoxFrame"):SetClientString( "存储空间不够" );
                        end

                        --}}}
                    end,
                },
                --}}}
            },
        })
        --{{{ hook origin method
        self:hook('LoginFrame_OnClick();', 'OnClick')
        self:hook('LoginBtn_OnClick();', 'Input.LoginBtn.OnClick')
        self:hook('ApllyDone_OnClick();', 'Apply.Done.OnClick')
        --}}}
        print('Login UI OnInit OK', self)
    end,
    --}}}
}, class.BaseUI)

class.define('GameUpdateFrame', {
    --{{{
    OnInit = function (self)
        self:refresh({
            OkBtnOnClick = function (this)
                --{{{
                print('hook GameUpdateFrame OkBtnOnClick')
                getglobal("GameUpdateFrame"):Hide();
                local text = getglobal("GameUpdateFrameUpdateGameBtnText");
                local name = text:GetText();
                if string.find(name, GetS(157)) then
                    ClientMgr:startUpdate();
                elseif string.find(name, GetS(226)) then
                    if getglobal("LoginScreenFrameProgress"):IsShown() then return end
                    if getglobal("LoginScreenFrame"):IsShown() then
                        self.root:get('LoginScreenFrame').OnClick();
                    end
                end
                --}}}
            end,
        })
        --{{{ hook origin method
        self:hook('GameUpdateFrameUpdateGameBtn_OnClick();', 'OkBtnOnClick')
        --}}}
    end,
    --}}}
}, class.BaseUI)

class.define('InputRoleNameFrame', {
    --{{{
    OnInit = function (self)
        self:refresh({
            OkBtn = {
                OnClick = function (this)
                    InputRoleNameFrameOkBtn_OnClick();
                end,
            },
        })
        self:hook('InputRoleNameFrameOkBtn_OnClick();', 'OkBtn.OnClick')
    end,
    --}}}
}, class.BaseUI)
