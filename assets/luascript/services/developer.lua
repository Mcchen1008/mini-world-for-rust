-- *developer.lua* 
-- developer本地服务
if not class then return end 
loadwwwcache('accountcs')
cpp_const.ITEM_ID_MINI_COIN = cpp_const.ITEM_ID_MINI_COIN or 10002

class.define('BaseMapObjectAtClient', {
    --{{{
    const = { get = function (self) return cpp_const end, },
    cluster = { get = function (self) return self.service.cluster end, },
    info = {
        --{{{
        get = function (self)
            local data = self.data
            if data then 
                return {Version = data.Version, MapID = data.MapID, Uin = data.Uin, cls = self.__cls__}
            else
                return {}
            end 
        end,
        --}}}
    },

    remote_call = function (self, methodname, ...)
        --{{{
        local methods = self.methods
        if not methods[methodname] then 
            print('不合法的函数 methodname = ', methodname )
            return ErrorCode.FAILED 
        end 
        local cltinfo = self.info
        local account = AccountManager.account
        local Uin = account.Uin
        cltinfo.Caller = {Uin = Uin}
        self.cltinfo = cltinfo

        do --{{{  precheck 
        local precheck = self.pre and self.pre[methodname]
        if type(precheck) == 'function' then 
            local code, msg = precheck(self, ...)
            if code ~= ErrorCode.OK then 
                print('前置检查出错 ', ErrorCode[code], ' msg:', msg, ' methodname ', methodname, '参数:', ...)
                return code
            end 
        end 
        end --}}}

        local ret = {self.cluster.shopsvr.dev_call(cltinfo, methodname, ...)}
        self.cltinfo = nil
        if ret[2] then 
            local tosync = table.remove(ret, 2)
            self:sync(tosync)
        end 
        if ret[1] ~= ErrorCode.OK then return ret[1] end 
        local f = self[methodname]
        return f(self, ...)
        --}}}
    end,
    --}}}
})

class.define('MapStore', {
    --{{{

    --}}}
}, class.MapStoreForServerAndClient, class.BaseMapObjectAtClient)

class.define('MapBag', {
    --{{{

    --}}}
}, class.MapBagForServerAndClient, class.BaseMapObjectAtClient)

class.define('Developer', {
    cfg = {
        get = function (self) 
            local DevConfig = loadwwwcache('res.Developer')
            local data = self.data
            return DevConfig and DevConfig.Developer and DevConfig.Developer[data.Level] 
        end, 
    },
}, class.DeveloperForServerAndClient, class.BaseMapObjectAtClient)

return class.define('DeveloperSvr', {

    --{{{ attr
    
    hash = {},
    --[[{{{
    hash = {
        [MapID] = {}
    }
    --}}}]]

    Uin = { get = function (self) return AccountManager.account.Uin end, },
    --}}}

    CheckUinMapID = function (self, Uin, MapID)
        do --{{{ 
            local n1 = tonumber(Uin)
            local n2 = tonumber(MapID)
            local mapui = n2 % math.pow(2, 32)
            if n1 ~= mapui then 
                --作者和mapid不匹配
                return  ErrorCode.DEV_MAPSTORE_UIN_MAPID_NOT_MATCH, string.format(' %d ~= %d in %d ', n1, mapui, n2)
            end 
        end --}}}
        return ErrorCode.OK
    end,

    mapstore_info = function (self, Uin, MapID, Force)
        --{{{
        MapID = tostring(MapID)

        do --{{{ 
            local code, msg = self:CheckUinMapID(Uin, MapID)
            if code ~= ErrorCode.OK then return code, msg end 
        end --}}}
        
        

        local hash = self.hash
        local seq = string.format('mapstore.%s.%s', tostring(Uin), tostring(MapID))
        if not Force then if hash[seq] then return unpack(hash[seq]) end end 

        -- Uin 是不是开发者?? 
        do --{{{ 
            local code = self:check_developer(Uin)
            if code ~= ErrorCode.OK then return code end 
        end --}}}

        local code, info = self.cluster.shopsvr.dev_mapstore_info(Uin, MapID)
        if code == ErrorCode.MYSQL_NOT_EXIST then 
            hash[seq] = {code}
            return code
        end
        if code ~= ErrorCode.OK then return code end 

        local store = class.MapStore.new(self)
        store.data = info
        hash[seq] = {ErrorCode.OK, store}

        return ErrorCode.OK, store
        --}}}
    end,

    -- 是否是个合法的开发者
    check_developer = function (self, Uin)
        --{{{
        local code = self:developer_info(Uin)
        return code
        --}}}
    end,

    
    mapstore_get_itemlist = function (self, Uin, MapID, Force)
        MapID = tostring(MapID)
        --{{{
        do --{{{ 
            local code, msg = self:CheckUinMapID(Uin, MapID)
            if code ~= ErrorCode.OK then return code, msg end 
        end --}}}
        local code , store = self:mapstore_info(Uin, MapID, Force)
        if code ~= ErrorCode.OK then return code end 
        return ErrorCode.OK, table.clone(store:get_itemlist())
        --}}}
    end,

    mapstore_set_iteminfo = function (self, Uin, MapID, Info)
        --{{{
        MapID = tostring(MapID)
        do --{{{ 
            local code, msg = self:CheckUinMapID(Uin, MapID)
            if code ~= ErrorCode.OK then return code, msg end 
        end --}}}

        do --{{{  当前玩家必须是作者
            local account = AccountManager.account
            if account.Uin ~= Uin then return ErrorCode.FAILED, '当前帐号必须是地图作者' end 
        end --}}}

        local code , store = self:mapstore_info(Uin, MapID) --正常来说, 这个东东已经在本地了
        if code ~= ErrorCode.OK then return code end 
        return store:remote_call('set_iteminfo', Info)
        --}}}
    end,
    mapstore_set_iteminfo_list = function (self, Uin, MapID, List)
        --{{{
        MapID = tostring(MapID)
        do --{{{ 
            local code, msg = self:CheckUinMapID(Uin, MapID)
            if code ~= ErrorCode.OK then return code, msg end 
        end --}}}
        do --{{{  当前玩家必须是作者
            local account = AccountManager.account
            if account.Uin ~= Uin then return ErrorCode.FAILED, '当前帐号必须是地图作者' end 
        end --}}}
        -- MapID的作者是不是Uin?
        local code , store = self:mapstore_info(Uin, MapID) --正常来说, 这个东东已经在本地了
        if code ~= ErrorCode.OK then return code end 
        return store:remote_call('set_iteminfo_list', List)
        --}}}
    end,

    mapstore_rm_iteminfo = function (self, Uin, MapID, ItemID)
        --{{{
        MapID = tostring(MapID)
        do --{{{ 
            local code, msg = self:CheckUinMapID(Uin, MapID)
            if code ~= ErrorCode.OK then return code, msg end 
        end --}}}
        do --{{{  当前玩家必须是作者
            local account = AccountManager.account
            if account.Uin ~= Uin then return ErrorCode.FAILED, '当前帐号必须是地图作者' end 
        end --}}}
        local code , store = self:mapstore_info(Uin, MapID) --正常来说, 这个东东已经在本地了
        if code ~= ErrorCode.OK then return code end 
        return store:remote_call('rm_iteminfo', ItemID)
        --}}}
    end,

    mapstore_rm_iteminfo_list = function (self, Uin, MapID, ItemIDList)
        --{{{
        MapID = tostring(MapID)
        do --{{{ 
            local code, msg = self:CheckUinMapID(Uin, MapID)
            if code ~= ErrorCode.OK then return code, msg end 
        end --}}}
        do --{{{  当前玩家必须是作者
            local account = AccountManager.account
            if account.Uin ~= Uin then return ErrorCode.FAILED, '当前帐号必须是地图作者' end 
        end --}}}
        local code , store = self:mapstore_info(Uin, MapID) --正常来说, 这个东东已经在本地了
        if code ~= ErrorCode.OK then return code end 
        return store:remote_call('rm_iteminfo_list', ItemIDList)
        --}}}
    end,




    mapbag_info = function (self, MapID, Force)
        --{{{
        MapID = tostring(MapID)
        local hash = self.hash
        local Uin = self.Uin
        local seq = string.format('mapbag.%s.%s', tostring(Uin), tostring(MapID))
        if not Force then if hash[seq] then return unpack(hash[seq]) end end 

        local code, info = self.cluster.shopsvr.dev_mapbag_info(MapID)
        if code == ErrorCode.MYSQL_NOT_EXIST then 
            hash[seq] = {code}
            return code
        end
        if code ~= ErrorCode.OK then return code end 

        local bag = class.MapBag.new(self)
        bag.data = info
        hash[seq] = {ErrorCode.OK, bag}

        return ErrorCode.OK, bag
        --}}}
    end,

    mapbag_get_itemlist = function (self, AuthorUin, MapID, Force)
        --{{{
        MapID = tostring(MapID)
        local code , bag = self:mapbag_info(MapID, Force)
        if code ~= ErrorCode.OK then return code end 
        return ErrorCode.OK, table.clone(bag:get_itemlist())
        --}}}
    end, 
    mapbag_buy_item = function (self, HostUin, AuthorUin, MapID, ItemID, ItemNum)
        --{{{
        MapID = tostring(MapID)
        local code , bag = self:mapbag_info(MapID)
        if code ~= ErrorCode.OK then return code end 
        local code, store = self:mapstore_info(AuthorUin, MapID)
        if code ~= ErrorCode.OK then return code end 
        local MapStoreVersion = store.Version
        local MapBagVersion = bag.Version

        local code = AccountManager:remote_call('shopsvr', 'dev_item_buy', {HostUin = HostUin, AuthorUin = AuthorUin, MapID = MapID, ItemID = ItemID, ItemNum = ItemNum}, {MapStoreVersion = MapStoreVersion, MapBagVersion = MapBagVersion})
        if code ~= ErrorCode.OK then 
            if code == ErrorCode.DEV_MAPSTORE_NEED_REFRESH or code == ErrorCode.DEV_MAPBAG_NEED_REFRESH then 
                do --{{{ 
                    if code == ErrorCode.DEV_MAPSTORE_NEED_REFRESH then 
                        local synccode = self:mapstore_info(AuthorUin, MapID, 'force') 
                        if synccode ~= ErrorCode.OK then return synccode end 
                    end 
                end --}}}
                do --{{{ 
                    if code == ErrorCode.DEV_MAPBAG_NEED_REFRESH then 
                        local synccode = self:mapbag_info(MapID, 'force') 
                        if synccode ~= ErrorCode.OK then return synccode end 
                    end 
                end --}}}
                --{{{ do it again
                local code , bag = self:mapbag_info(MapID)
                if code ~= ErrorCode.OK then return code end 
                local code, store = self:mapstore_info(AuthorUin, MapID)
                if code ~= ErrorCode.OK then return code end 
                local MapStoreVersion = store.Version
                local MapBagVersion = bag.Version
                local code = AccountManager:remote_call('shopsvr', 'dev_item_buy', {HostUin = HostUin, AuthorUin = AuthorUin, MapID = MapID, ItemID = ItemID, ItemNum = ItemNum}, {MapStoreVersion = MapStoreVersion, MapBagVersion = MapBagVersion})
                if code ~= ErrorCode.OK then return code end 
                return bag:item_buy(ItemID, ItemNum)
                --}}}
            else
                return code 
            end 
        end 
        return bag:item_buy(ItemID, ItemNum)
        --}}}
    end,
    mapbag_consume_item = function (self, HostUin, AuthorUin, MapID, ItemID, ItemNum)
        --{{{
        MapID = tostring(MapID)
        local code , bag = self:mapbag_info(MapID)
        if code ~= ErrorCode.OK then return code end 
        local code = AccountManager:remote_call('shopsvr', 'dev_item_consume', {HostUin = HostUin, AuthorUin = AuthorUin, MapID = MapID, ItemID = ItemID, ItemNum = ItemNum}, {MapBagVersion = bag.Version})
        if code ~= ErrorCode.OK then 
            if code == ErrorCode.DEV_MAPSTORE_NEED_REFRESH or code == ErrorCode.DEV_MAPBAG_NEED_REFRESH then 
                do --{{{ 
                    if code == ErrorCode.DEV_MAPSTORE_NEED_REFRESH then 
                        local synccode = self:mapstore_info(AuthorUin, MapID, 'force') 
                        if synccode ~= ErrorCode.OK then return synccode end 
                    end 
                end --}}}
                do --{{{ 
                    if code == ErrorCode.DEV_MAPBAG_NEED_REFRESH then 
                        local synccode = self:mapbag_info(MapID, 'force') 
                        if synccode ~= ErrorCode.OK then return synccode end 
                    end 
                end --}}}
                --{{{
                local code , bag = self:mapbag_info(MapID)
                if code ~= ErrorCode.OK then return code end 
                local code = AccountManager:remote_call('shopsvr', 'dev_item_consume', {HostUin = HostUin, AuthorUin = AuthorUin, MapID = MapID, ItemID = ItemID, ItemNum = ItemNum}, {MapBagVersion = bag.Version})
                if code ~= ErrorCode.OK then return code end 
                return bag:item_consume(ItemID, ItemNum)
                --}}}
            else
                return code 
            end 
        end
        return bag:item_consume(ItemID, ItemNum)
        --}}}
    end,


    developer_info = function (self, Uin, Force)
        --{{{
        local hash = self.hash
        local Uin = self.Uin
        local seq = string.format('developer.%s', tostring(Uin))
        if not Force then 
            if hash[seq] then 
                local code, obj = unpack(hash[seq])
                if code == ErrorCode.OK then 
                    return ErrorCode.OK, obj.data, obj.cfg 
                else
                    return code
                end 
            end 
        end 

        local code, info = self.cluster.shopsvr.dev_developer_info(Uin)
        if code == ErrorCode.MYSQL_NOT_EXIST then 
            hash[seq] = {code}
            return code
        end 
        if code ~= ErrorCode.OK then 
            return code
        end 

        local obj = class.Developer.new(self)
        obj.data = info
        hash[seq] = {ErrorCode.OK, obj}
        return ErrorCode.OK, obj.data, obj.cfg
        --}}}
    end,


}, class.ServiceBase)

