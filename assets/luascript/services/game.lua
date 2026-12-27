if not class then return end 
-- 管理接口
return class.define('Game', {
    --{{{
    -- attr {{{
    --}}}
    --OnXXX {{{
    OnInit = function (self)
        --{{{
        local mode = ClientMgr and ClientMgr.mode and ClientMgr:mode() or 1
        if mode ~= 0 then return end 

        ClientMgr:gotoGame('DummyGame')
        print('=========== game init start ===========')

        print('\n =========== ModEditorManagerLoad start ===========')
        ClientMgr:ModEditorManagerLoad()
        print(' =========== ModEditorManagerLoad end ===========\n')

        print('\n =========== ModFileManagerCheckInitialMod start ===========')
        ClientMgr:ModFileManagerCheckInitialMod('data/mods')
        print(' =========== ModFileManagerCheckInitialMod end ===========\n')

        print('\n =========== ModFileManagerRefreshAllModsPath start ===========')
        ClientMgr:ModFileManagerRefreshAllModsPath('data/mods')
        print(' =========== ModFileManagerRefreshAllModsPath end ===========\n')

        print('\n =========== ModManagerInit start ===========')
        ClientMgr:ModManagerInit()
        print(' =========== ModManagerInit end ===========\n')

        for i = 1, 4 do
            print('\n =========== BlockMtlMgrInitByStep ' .. i .. ' start ===========')
            ClientMgr:BlockMtlMgrInitByStep(i)
            print(' =========== BlockMtlMgrInitByStep ' .. i .. ' end ===========\n')
        end 
        print('=========== game init end ===========')
        --}}}
    end,
    --}}}

    --本地函数 {{{

    --}}}

    --服务函数{{{
    --单机模式下, 进入某个存档
    reload = function (self, servicename)
        --{{{
        local container = self.container
        local servicemap = container.servicemap
        local servicelist = container.servicelist
        local service = servicemap[servicename]
        local cfg = container.cfg.services[servicename]

        if not service then return ErrorCode.FAILED, string.format('@om %s can not reload', servicename) end 

        class.undefine(service.__cls__) 

        local cls = loadwwwcache(cfg.service, 'force')
        if not cls then return ErrorCode.FAILED, string.format('load %s failed', servicename) end 
        
        
        local new_service = cls.new()
        -- reset default value from old service {{{
        local keylist = {'cfg', 'container', 'name', 'order', 'conn', 'cluster'}
        for i, v in ipairs (keylist) do 
            new_service[v] = service and service[v]
        end 
        -- }}}
        -- remove old service from servicelist {{{
        for i, v in ipairs (servicelist) do 
            if v == service then 
                table.remove(servicelist, i)
                break
            end 
        end 
        servicemap[servicename] = new_service

        new_service:OnReload(service)
        --}}}
        return ErrorCode.OK, string.format('@om reload %s ok', servicename)
        --}}}
    end,

    mode = function (self, mode)
        --{{{
        gFunc_setAppMode(mode or 1)
        return ErrorCode.OK
        --}}}
    end,

    enter = function (self, name)
        --{{{
        ClientMgr:gotoGame(name)
        return ErrorCode.OK
        --}}}
    end,
    list = function (self)
        --{{{
        return ErrorCode.OK, {"DummyGame", "MainMenuStage", "SurviveGame", "MPSurviveGame", "StandaloneServer"}
        --}}}
    end,

    login = function (self, Uin, Passwd)
        --{{{
        return AccountManager:login(Uin, Passwd)
        --}}}
    end,

    update = function (self, data)
        --{{{
        
        if not data then return ErrorCode.PRECHECK_TYPE_ERROR end 

        local account = delegate(function ()
            --{{{
            local account = AccountManager.account
            if not account or not account.Uin or account.Uin ~= (data.Uin or 1) then 
                AccountManager:create_account(data.Uin or 1)
                AccountManager:requestEnterGame2New()
                AccountManager:enterGame2New()
                account = AccountManager.account
            end
            return account
            --}}}
        end )

         
        local Account = account.Account
        local BillDataSvr = Account.BillDataSvr

        local RoleInfo = data.RoleInfo
        if RoleInfo then 
            Account.RoleInfo = RoleInfo
        end 
        local Uin = account.Uin
        local NickName = Account and Account.RoleInfo and Account.RoleInfo.NickName
        if Uin and NickName then 
            ClientMgr:setAccount(Uin, NickName)
        end 

        local ItemInfo = data.ItemInfo
        if ItemInfo then 
            --{{{
            BillDataSvr.ItemInfo = ItemInfo
            BillDataSvr.ItemInfoNum = #ItemInfo
            --}}}
        end 

        local RiderInfo = data.RiderInfo
        if RiderInfo then 
            BillDataSvr.UnlockRiderInfo = RiderInfo
            BillDataSvr.UnlockRiderInfoNum = #RiderInfo
        end 
        local ItemUnlock = data.ItemUnlock

        if ItemUnlock then 
            BillDataSvr.ItemUnlock = ItemUnlock
        end 


        account:OnAccountDirty()
        self:listento('GE_WORLDLIST_CHANGE', function (code, eid, event)
            return code == ErrorCode.OK
        end )

        print('update account data ok')
        return ErrorCode.OK
        --}}}
    end,

    --}}}

    --}}}
}, class.ServiceBase)

