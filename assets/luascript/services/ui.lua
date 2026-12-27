if not class then return end 
-- UI服务
return class.define('UIService', {
    --{{{
    -- attr {{{
    loaded = {},

    toload = {
        --{{{
        "ui/mobile/playercenter.lua",
        "ui/mobile/marketactivity.lua",
        "ui/mobile/activity.lua",
        "ui/mobile/room.lua",
        "ui/mobile/friend.lua",
        "ui/mobile/planttrees.lua",
        "ui/mobile/uitemplate.xml",
        "ui/mobile/emptyframe.xml",
        "ui/mobile/accelkeys.xml",
        "ui/mobile/tips.xml",
        "ui/mobile/messagebox.xml",
        "ui/mobile/map.xml",
        "ui/mobile/setting.xml",
        "ui/mobile/store.xml",
        "ui/mobile/minilobby.xml",
        "ui/mobile/playmain.xml",
        "ui/mobile/backpack.xml",
        "ui/mobile/roleattr.xml",
        "ui/mobile/craftingtable.xml",
        "ui/mobile/death.xml",
        "ui/mobile/battle.xml",
        "ui/mobile/storagebox.xml",
        "ui/mobile/chatframe.xml",
        "ui/mobile/buff.xml",
        "ui/mobile/enchant.xml",
        "ui/mobile/instance.xml",
        "ui/mobile/repair.xml",
        "ui/mobile/furnace.xml",
        "ui/mobile/interactive.xml",
        "ui/mobile/Spectator.xml",
        "ui/mobile/lobby.xml",
        "ui/mobile/palette_function.lua",
        "ui/mobile/palette.xml",
        "ui/mobile/achievement.xml",
        "ui/mobile/npctrade.xml",
        "ui/mobile/convert.xml",
        "ui/mobile/archivegrade.xml",
        "ui/mobile/ride.xml",
        "ui/mobile/gameruleset.xml",
        "ui/mobile/key_description.xml",
        "ui/mobile/friend.xml",
        "ui/mobile/letters.xml",
        "ui/mobile/camera.xml",
        "ui/mobile/brewingstand.xml",
        "ui/mobile/beacon.xml",
        --}}}
    },

    dummy_ui_map = {},
    --}}}

    --OnXXX {{{
    OnInit = function (self)
        --{{{
        local mode = ClientMgr and ClientMgr.mode and ClientMgr:mode() or 1
        if mode ~= 0 then return end 
        loadwwwcache('ui.base')
        loadwwwcache('ui.loading')
        loadwwwcache('ui.battle')
        loadwwwcache('ui.playmain')
        loadwwwcache('ui.death')
        loadwwwcache('ui.messagebox')
        loadwwwcache('ui.tips')
        loadwwwcache('ui.friendservice')
        class.UIRoot.new(self):init()

        --{{{
        for i, v in ipairs ({ 'LoginScreenFrame', 'SelectRoleFrame', 'ActivityFrame', 'AdvertFrame', 'MarketActivityFrame', 'MaterialInfoFrame', 'GameRewardFrame', 'HomeChestFrame' }) do 
            self:makedummy(v)
        end 


        local tmp = _G.getglobal
        _G.getglobal = function (name)
            --{{{
            if self.dummy_ui_map[name] then 
                print('getglobal ', name, debug.traceback())
                return self.dummy_ui_map[name] 
            end 
            if 'test' then 
                local trace = delegate(function ()
                    local m = {}
                    for i, v in ipairs ({'CreateRoomFrame', 'SelectRoleFrame', 'GameRewardFrame', 'HomeChestFrame'}) do m[v] = true end 
                    return m 
                end )
                if trace[name] then print('==== ', name, debug.traceback()) end 
            end 

            local ret = tmp(name)
            if not ret then 
                print('EXCEPTION: ', debug.traceback())
            else
                return ret
            end 
            --}}}
        end 
        --}}}

        --}}}
    end,
    --}}}

    --本地函数 {{{
    --}}}

    --服务函数{{{
    list = function (self, opt)
        --{{{
        local list = {}
        local num = UIFrameMgr:GetFrameCount()
        for i = 0, num - 1 do
            local Frame = UIFrameMgr:GetFrameByIndex(i)
            if Frame:IsShown() or (opt and opt == 'all') then 
                local Name = Frame:GetName()
                table.insert(list, Name)
            end 
        end 
        return ErrorCode.OK, list
        --}}}
    end,

    show = function (self, name)
        --{{{
        local uiroot = self.uiroot
        uiroot:show(name)
        return ErrorCode.OK, string.format('%s open ok', name)
        --}}}
    end,

    hide = function (self, name)
        --{{{
        if type(name) ~= 'string' then return ErrorCode.FAILED, string.format('ui name not a string, name:%s', tostring(name)) end 
        local uiroot = self.uiroot
        if name == 'all' then 
            local code, list = self:list()
            if code ~= ErrorCode.OK then return code end 
            if list then 
                for i, v in ipairs (list) do 
                    uiroot:hide(v)
                end 
            end 
            return ErrorCode.OK, string.format('close all ok')
        else
            uiroot:hide(name)
            return ErrorCode.OK, string.format('%s close ok', name)
        end 
        --}}}
    end,
    reg = function (self, name)
        --this:RegisterEvent("GE_LOAD_PROGRESS");
    end,
    block = function (self, key)
        --{{{
        local container = self.container
        container.block = container.block or {}
        container.block[key] = true
        return ErrorCode.OK
        --}}}
    end,
    load = function (self, path)
        --{{{
        if path == 'all' then 
            for i, v in ipairs (self.toload) do self:load(v) end 
            return ErrorCode.OK
        end 

        if self.loaded[path] ~= nil  then 
            return ErrorCode.OK, string.format('load %s ok', path)
        end 
        if path:match('%.xml$') then 
            --loadUIFromString 
            if ClientMgr and ClientMgr.loadUIFromString then 
                local s = filesystem.read(path)
                if s then 
                    local ok = ClientMgr:loadUIFromString(s)
                    print('@ui.load', path, ' ret = ', ok, ' ========== ')
                    if ok then 
                        self.loaded[path] = ok
                        return ErrorCode.OK, string.format('load %s ok', path)
                    end
                else
                    return ErrorCode.FAILED, string.format('load %s failed', path)
                end 
            else
                if ClientMgr and ClientMgr.loadUIFromXml then 
                    local ok = ClientMgr:loadUIFromXml(path)
                    print('@ui.load', path, ' ret = ', ok, ' ========== ')
                    if ok then 
                        self.loaded[path] = ok
                        return ErrorCode.OK, string.format('load %s ok', path)
                    end 
                end 
            end 
        elseif path:match('%.lua$') then
            local s = filesystem.read(path)
            if s then 
                local ok, func = pcall(loadstring, s)
                if ok then 
                    if type(func) == 'function' then 
                        local ok, msg = pcall(func)
                        if ok then 
                            self.loaded[path] = ok
                            return ErrorCode.OK, string.format('load %s ok', path)
                        else
                            return ErrorCode.FAILED, string.format('load %s failed:%s', path, msg)
                        end 
                    else
                        return ErrorCode.FAILED, string.format('load %s failed', path)
                    end 
                else
                    return ErrorCode.FAILED, string.format('load %s failed:%s', path, func)
                end 
            else
                return ErrorCode.FAILED, string.format('load %s failed', path)
            end 
        else
            return ErrorCode.FAILED, string.format('load %s failed', path)
        end 
        --}}}
    end,
    xmllist = function (self)
        return ErrorCode.OK, self.toload
    end,

    makedummy  = function (self, name)
        --{{{
        self.dummy_ui_map[name] = class.DummyUI.new(name)
        return ErrorCode.OK, string.format('make %s dummy', name)
        --}}}
    end,


    --}}}
    --}}}
}, class.ServiceBase)
