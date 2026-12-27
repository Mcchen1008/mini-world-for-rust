--本类是客户端和服务端公共逻辑类
--一方面节省逻辑, 一方面减少出错概率
--还有一方面是节省流量... 服务器只要返回ok还是不ok就好了... 如果ok,那么客户端就执行下数据操作把本地的数据更新下就OK了
if not class then return end 

local weaktable = {}
setmetatable(weaktable, {__mode = "kv"})

--这个配置没有相关表, 只好手工写这里了
local ItemUseSkinDef = {
    --{{{
    [12981] = {
        --胖哒（1天）
        ExpireTimeType = 4,
        SkinID =  1,
    },
    [12989] = {
        ExpireTimeType = 4,
        SkinID = 13,
    },
    [12990] = {
        ExpireTimeType = 4,
        SkinID = 12,
    },
    [12991] = {
        ExpireTimeType = 4,
        SkinID = 11,
    },
    [12992] = {
        ExpireTimeType = 4,
        SkinID = 10,
    },
    [12993] = {
        ExpireTimeType = 4,
        SkinID = 9,
    },
    [12994] = {
        ExpireTimeType = 4,
        SkinID = 8,
    },
    [12995] = {
        ExpireTimeType = 4,
        SkinID = 7,
    },
    [12996] = {
        ExpireTimeType = 4,
        SkinID = 6,
    },
    [12997] = {
        ExpireTimeType = 4,
        SkinID = 5,
    },
    [12998] = {
        ExpireTimeType = 4,
        SkinID = 4,
    },
    [12999] = {
        ExpireTimeType = 4,
        SkinID = 3,
    },
    [13000] = {
        ExpireTimeType = 4,
        SkinID = 2,
    },
    --}}}
}

local versionkeys = { 'Account', 'Chest', 'Buddy', 'UinQQInfo', 'BuddyInfoExt', 'leveldb'}
for i, v in ipairs (versionkeys) do versionkeys[v] = i end 

class.define('DateData', {
    --{{{
    --{{{
    account = nil,
    leveldb = nil,
    valid = true,
    --}}}
    destroy = function (self)
        --{{{
        self.account = nil
        self.leveldb = nil
        --}}}
    end,
    markdirty = function (self)
        --{{{
        local account = self.account
        account:markdirty('leveldb')
        --}}}
    end,
    get = function (self, key)
        --{{{
        if self.valid then return self.data[key] end 
        --}}}
    end,
    set = function (self, key, value)
        --{{{
        if self.valid then 
            self.data[key] = value
            self:markdirty()
        end 
        --}}}
    end,
    --}}}
})


--日数据
class.define('Data4Today',{
    --{{{
    --{{{
    --account = nil,
    --leveldb = nil,
    --}}}
    data = {
        --{{{
        get = function (self)
            return self.leveldb.today.data
        end,
        set = function (self, value)
            self.leveldb.today.data = value
        end,
        --}}}
    },
    day = {
        --{{{
        get = function (self)
            return self.leveldb.today.day
        end,
        set = function (self, value)
            self.leveldb.today.day = value
        end,
        --}}}
    },
    --}}}
    --{{{
    constructor = function (self, account)
        --{{{
        self.account = account
        self.leveldb = account.leveldb

        if not self.leveldb.today then 
            self.leveldb.today = {
                data = {},
            }
        end 
        --}}}
    end,
    tick = function (self, ts)
        --{{{
        local utils = self.account.utils
        local day = math.ceil((ts - utils.time_2017_01_01 - 4 * 3600) / 86400)
        local today = self.leveldb.today
        if day ~= today.day then 
            today.data = {}
            today.day = day
            today.num = (today.num or 0) + 1 --活跃天数
        end 
        --}}}
    end,
    --}}}
}, class.DateData)
--周数据
class.define('Data4Week', {
    --{{{
    --account = nil,
    --leveldb = nil,
    week = {
        --{{{
        get = function (self)
            return self.leveldb.week.week
        end,
        set = function (self, value)
            self.leveldb.week.week = value
        end,
        --}}}
    },
    data = {
        --{{{
        get = function (self)
            return self.leveldb.week.data
        end,
        set = function (self, value)
            self.leveldb.week.data = value
        end,
        --}}}
    },
    --}}}
    --{{{
    constructor = function (self, account)
        --{{{
        self.account = account
        self.leveldb = account.leveldb
        if not self.leveldb.week then 
            self.leveldb.week = {
                data = {},
            }
        end 
        --}}}
    end,
    tick = function (self, ts)
        --{{{
        local utils = self.account.utils
        local week = math.ceil((ts - utils.time_2017_01_01 - 24*3600 - 4*3600)/(7*24*3600))
        if week ~= self.week then 
            self.data = {}
            self.week = week
        end 
        --}}}
    end,
    --}}}
}, class.DateData)

--时段数据
class.define('TimeData', {
    --{{{
    --account = nil,
    --leveldb = nil,
    name = nil,
    data = {
        --{{{
        get = function (self)
            return self.leveldb.timedata[self.name]
        end,
        set = function (self, value)
            self.leveldb.timedata[self.name] = value
        end,
        --}}}
    },
    --}}}
    --{{{
    constructor = function (self, account)
        --{{{
        self.account = account
        self.leveldb = account.leveldb
        local leveldb = self.leveldb
        leveldb.timedata = leveldb.timedata or {}
        --}}}
    end,
    destroy = function (self)
        --{{{
        self.account = nil
        self.leveldb = nil
        --}}}
    end,
    tick = function (self, ts)
        --{{{
        local timedata = self.leveldb.timedata
        local l = {}
        for name, t in pairs(timedata) do table.insert(l, name) end 
        for i, name in ipairs (l) do 
            local t = timedata[name]
            if ts >= t.timestart and ts <= t.timeend then 
                --ok
            else
                --outdate, clear
                timedata[name] = nil
            end
        end 
        --}}}
    end,
    get = function (self, name, key)
        --{{{
        local timedata = self.leveldb.timedata
        return timedata[name] and timedata[name][key]
        --}}}
    end,
    set = function (self, name, key, value)
        --{{{
        local timedata = self.leveldb.timedata
        if timedata and timedata[name] then 
            timedata[name][key] = value 
            self:markdirty()
        end 
        --}}}
    end,
    add = function (self, name, timestart, timeend)
        --{{{
        local timedata = self.leveldb.timedata
        timedata[name] = {
            timestart = timestart,
            timeend = timeend,
            data = {},
        }
        self:markdirty()
        --}}}
    end,
    has = function (self, name, timestart, timeend)
        --{{{
        local timedata = self.leveldb.timedata
        return timedata[name] and timedata[name].timestart == timestart and timedata[name].timeend == timeend and true or false
        --}}}
    end,
    --}}}
})

local statics = {
    --{{{
    check = {
        --{{{
        number = function (n)
            --{{{
            if type(n) == 'number' then return ErrorCode.OK end 
            return ErrorCode.PRECHECK_TYPE_ERROR
            --}}}
        end,
        uint = function (n)
            --{{{
            if type(n) == 'number' and n > 0 and n < math.pow(2, 32) then return ErrorCode.OK end 
            return ErrorCode.PRECHECK_TYPE_ERROR
            --}}}
        end,
        int = function (n)
            --{{{
            if type(n) == 'number' and n > 0 and n < math.pow(2, 31) and n > -math.pow(2, 31) then return ErrorCode.OK end 
            return ErrorCode.PRECHECK_TYPE_ERROR
            --}}}
        end,
        string = function (str)
            --{{{
            if type(str) == 'string' then return ErrorCode.OK end 
            return ErrorCode.PRECHECK_TYPE_ERROR
            --}}}
        end,
        string64 = function (str)
            --{{{
            if type(str) == 'string' and #str <= 64 then return ErrorCode.OK end 
            return ErrorCode.PRECHECK_TYPE_ERROR
            --}}}
        end,
        string128 = function (str)
            --{{{
            if type(str) == 'string' and #str <= 128 then return ErrorCode.OK end 
            return ErrorCode.PRECHECK_TYPE_ERROR
            --}}}
        end,
        string1k = function (str)
            --{{{
            if type(str) == 'string' and #str <= 1024 then return ErrorCode.OK end 
            return ErrorCode.PRECHECK_TYPE_ERROR
            --}}}
        end,
        string256 = function (str)
            --{{{
            if type(str) == 'string' and #str <= 256 then return ErrorCode.OK end 
            return ErrorCode.PRECHECK_TYPE_ERROR
            --}}}
        end,
        table = function (t)
            --{{{
            if type(t) == 'table' then return ErrorCode.OK end 
            return ErrorCode.PRECHECK_TYPE_ERROR
            --}}}
        end,
        --}}}
    },
    MapStore = {
        --{{{
        methods = { set_iteminfo = true, rm_iteminfo = true, set_iteminfo_list = true, rm_iteminfo_list = true},
        Info = {
            --{{{
            ItemID = 'uint',
            Desc = 'string1k',
            Name = 'string64',
            CostType = 'uint',
            CostNum = 'uint',
            Tag = 'uint',
            --}}}
        },
        --}}}
    },
    MapBag = {
        methods = { item_buy = true, item_consume = true, },
    },
    --}}}
}

statics.valid = function (value, tp)
    --{{{
    if type(tp) == 'string' then 
        local f = statics.check[tp]
        if type(f) == 'function' then 
            return statics.check[tp](value)
        else
            return ErrorCode.PRECHECK_TYPE_ERROR
        end 
    elseif type(tp) == 'table' and type(value) == 'table' then
        local num = 0
        for k, v in pairs(tp) do
            num = num + 1
            local vv = value[k]
            local code = statics.valid(vv, v)
            if code ~= ErrorCode.OK then return code end 
        end 
        local valuenum = 0
        for k, v in pairs(value) do valuenum = valuenum + 1 end 
        --value是否有多余的字段? 
        if valuenum ~= num then 
            return ErrorCode.PRECHECK_TYPE_ERROR
        end 

        return ErrorCode.OK
    else
        return ErrorCode.PRECHECK_TYPE_ERROR
    end 
    --}}}
end

class.define('AccountForServerAndClient', {
    --{{{
    --{{{
    Uin = { get = function (self) return self.Account.Uin end, },
    Account = { 
        get = function (self) 
            --{{{
            local mysql = self.mysql
            if not mysql then 
                if not self.isclient then 
                    local dbagent = self.dbagent
                    if dbagent then 
                        dbagent:error('ERROR : valid = ', self.valid, debug.traceback())
                    end 
                end 
            end  
            return self.mysql.Account 
            --}}}
        end,
    },
    Buddy = { get = function (self) return self.mysql.Buddy end, },
    Chest = { get = function (self) return self.mysql.Chest end, },
    --OfflineChat = { get = function (self) return self.mysql.OfflineChat end, },
    UinQQInfo = { get = function (self) return self.mysql.UinQQInfo end, },
    BuddyInfoExt = { get = function (self) return self.mysql.BuddyInfoExt end, },
    istable = { get = function (self) return type(self.mysql.Account) == 'table' end, },
    ItemUseSkinDef = { get = function (self) return ItemUseSkinDef end, },

    AvatarSeat = { get = function (self) assert(false) end, }, -- 子类中应该实现这个东东
    utils = nil,
    ChestTreeLevel = {
        --{{{
        get = function (self)
            local Chest = self.Chest
            return Chest and Chest.ChestTreeInfo and Chest.ChestTreeInfo.Level or 0
        end,
        --}}}
    },
    ChestTreeExtraInfo = {
        --{{{
        get = function (self)
            local Chest = self.Chest
            local exp = Chest and Chest.ChestTreeInfo and Chest.ChestTreeInfo.Exp or 0
            return {exp = exp}
        end,
        --}}}
    },
    baseinfo = {
        get = function (self)
            --{{{
            local Account = self.Account
            local leveldb = self.leveldb
            return Account and leveldb and {
                apiid = Account.ApiID,
                cltversion = Account.CltVersion,
                minibean = Account.MiniBean + (leveldb and leveldb.MiniBean or 0),
                minicoin = Account.MiniCoin + (leveldb and leveldb.MiniCoin or 0),
                level = self.ChestTreeLevel,
                RoleInfo = {
                    SkinID = Account.RoleInfo.SkinID,
                    NickName = self:tostring(Account.RoleInfo.NickName),
                    Model = Account.RoleInfo.Model,
                },
                extra = leveldb.extra,
                pkg = self:get_pkg_list(),
                Uin = Account.Uin,
                MiniCoinTotal = (leveldb and leveldb.MiniCoinTotal or 0),
                LastLoginTime = Account.LastLoginTime,
                CreateTime = Account.AccountCreateTime,
                LastLoginIP = Account.LastLoginIP,
            } or {}
            --}}}
        end,
    },
    Country = {
        get = function (self)
            local leveldb = self.leveldb
            return leveldb and leveldb.extra and leveldb.extra.Country or 'CN'
        end,
    },
    MiniCoin = {
        --{{{
        get = function (self)
            local Account = self.Account
            local leveldb = self.leveldb
            return (Account and Account.MiniCoin or 0) + (leveldb and leveldb.MiniCoin or 0)
        end,
        --}}}
    },
    MiniBean = {
        --{{{
        get = function (self)
            local Account = self.Account
            local leveldb = self.leveldb
            return (Account and Account.MiniBean or 0) + (leveldb and leveldb.MiniBean or 0)
        end,
        --}}}
    },
    ItemInfo = {
        --{{{
        get = function (self)
            local Account = self.Account
            local leveldb = self.leveldb

            local list = {}
            --{{{
            local m = {}
            local ItemInfo_money = leveldb and leveldb.ItemInfo or {}
            for i, v in ipairs (ItemInfo_money) do 
                table.insert(list, {
                    ItemID = v.ItemID,
                    Num = v.Num,
                })
                m[v.ItemID] = i
            end 
            --}}}

            --{{{
            local BillDataSvr = Account.BillDataSvr
            local ItemInfoNum = BillDataSvr.ItemInfoNum
            local ItemInfo = BillDataSvr.ItemInfo
            local istable = self.istable
            for i = (istable and 1 or 0), (istable and ItemInfoNum or (ItemInfoNum - 1)) do
                local Item = ItemInfo[i]
                if Item and Item.Num and Item.Num > 0 and Item.ItemID then 
                    local o = m[Item.ItemID] and list[m[Item.ItemID]]
                    if o then 
                        o.Num = o.Num + Item.Num
                    else
                        table.insert(list, {ItemID = Item.ItemID, Num = Item.Num})
                    end 
                end 
            end
            --}}}

            return list
        end,
        --}}}
    },
    ITEM_UNLOCK_COST_COIN = { get = function (self) return 2 end, },
    versionkeys = { get = function (self) return versionkeys end, },
    today = nil,
    week = nil,
    timedata = nil,
    bit = nil, -- 位操作逻辑, 客户端由LuaInterface提供, 服务端直接require('bit')
    cache = {},
    --}}}
    pre = {
        -- data version check 数据版本号检查 {{{
        version_check = function (self, info)
            --{{{
            local version = self.version
            for i, v in ipairs (versionkeys) do 
                if version[v] ~= info[i] then return ErrorCode.PRECHECK_VERSION_MISMATCH end 
            end 
            return ErrorCode.OK
            --}}}
        end,
        -- }}}

        --{{{ shopsvr 

        --store {{{
        recharge = function (self, MiniCoin, MiniCoin_From_Money)
            --{{{
            if type(MiniCoin) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if MiniCoin <= 0 then return ErrorCode.PRECHECK_OUT_OF_RANGE end 
            return ErrorCode.OK
            --}}}
        end,
        -- 1:6 固定汇率 ?? 
        exchange = function (self, minicoin)
            --换零钱
            --{{{
            if type(minicoin) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if minicoin <= 0 then return ErrorCode.PRECHECK_OUT_OF_RANGE end 
            if not self:minicoin_enough(minicoin) then return ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH end 
            return ErrorCode.OK
            --}}}
        end,
        order_new = function (self, AddMiniCoin, ServerNotify, BusinessCode, ext)
            --{{{
            if type(AddMiniCoin) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if AddMiniCoin <= 0 then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if BusinessCode == nil then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        exchange_star = function (self, star_num)
            --{{{
            if type(star_num) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            --配置对不对 {{{
            local account_def = self.account_def
            local StarCostDef = account_def.StarCostDef
            if not StarCostDef[1] then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            local Price = StarCostDef[1].Cost
            --}}}
            --迷你币够不够
            if not self:minicoin_enough(Price * star_num) then return ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH end 
            return ErrorCode.OK
            --}}}
        end,
        order_notify = function (self, orderid, transaction_id)
            --{{{
            return ErrorCode.OK
            --}}}
        end,
        wegame_order_new = function (self, openstring)
            --{{{
            if type(openstring) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        wegame_order_finish= function (self, query_string, finish_string)
            --{{{
            if type(query_string) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(finish_string) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,

        --}}}

        -- item {{{
        --[[{{{
        #物品回收定义表
        <struct name="ItemReclaimDef" primarykey="ItemID" uniqueentryname="false" desc="物品回收定义表" version="39">
        <entry name="ItemID" type="int" desc="物品id" />
        <entry name="GenItemID" type="int" desc="生成的物品id,经验值迷你豆也填对应的id" />
        <entry name="GenItemNum" type="int" desc="生成的物品数量" />
        </struct>
        --}}}]]
        item_reclaim = function (self, itemid, itemnum)
            --{{{
            if type(itemid) ~= 'number' or type(itemnum) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if itemnum <= 0 then return ErrorCode.PRECHECK_OUT_OF_RANGE end 
            local account_def = self.account_def
            if not account_def then return ErrorCode.PRECHECK_ACCOUNT_DEF_NOT_GET end 
            local cfg = account_def.ItemReclaimDef[itemid]
            if not cfg then return ErrorCode.PRECHECK_CAN_NOT_GET_CFG_BY_ITEMID end 
            if not self:item_enough(itemid, itemnum) then return ErrorCode.PRECHECK_ITEM_NOT_ENOUGH end 

            return ErrorCode.OK
            --}}}
        end,
        item_add = function (self, itemid, itemnum)
            --{{{
            if type(itemid) ~= 'number' or type(itemnum) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if itemid <= 0  or itemnum <= 0 then return ErrorCode.PRECHECK_OUT_OF_RANGE end 
            if itemid == 10003 then return ErrorCode.OK end  -- 迷你宝盒

            local ItemUseSkinDef = self.ItemUseSkinDef
            local item_use_skin_def = ItemUseSkinDef[itemid]
            local Tag = item_use_skin_def and item_use_skin_def.Tag
            if Tag and Tag == 4 then return ErrorCode.OK end  -- do nothing


            local const = self.const

            local account_def = self.account_def
            if not account_def then return ErrorCode.PRECHECK_ACCOUNT_DEF_NOT_GET end 

            local Account = self.Account
            local BillDataSvr = Account.BillDataSvr
            local ItemInfoNum = BillDataSvr.ItemInfoNum
            local ItemInfo = BillDataSvr.ItemInfo

            if itemid ~= const.ITEM_ID_MINI_BEAN and itemid ~= const.ITEM_ID_MINI_COIN and itemid == const.ITEM_ID_TREE_EXP then 
                local MAX_ITEM_INFO_NUM = const.MAX_ITEM_INFO_NUM

                local found = false 
                --找到了 {{{
                local istable = self.istable
                for i = (istable and 1 or 0), (istable and ItemInfoNum or (ItemInfoNum - 1)) do
                    local Item = ItemInfo[i]
                    if Item.ItemID == itemid then 
                        found = true
                        break
                    end
                end
                --}}}
                if not found then 
                    --{{{
                    --没找到, 新添加一条记录
                    if ItemInfoNum >= MAX_ITEM_INFO_NUM then return ErrorCode.OUTER_INTERFACE_ACCOUNT_ITEMINFO_NUM_MAX end 
                    --}}}
                end 
            end 

            return ErrorCode.OK
            --}}}
        end,
        item_reclaim_onestep = function (self)
            return ErrorCode.OK
        end,

        --[[{{{
        <struct name="ItemCostDef" primarykey="ItemID" version="29" desc="物品价格表格">
        <entry name="ItemID" type="int"  desc="物品id" />
        <entry name="Cost" type="int"  desc="迷你币价格" />
        <entry name="CltVersion" type="int" desc="客户端最低版本号,比这个值低则不显示,-1表示下架也不显示" />
        </struct>
        --}}}]]
        item_buy = function (self, itemid, itemnum)
            --{{{
            if type(itemid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            itemnum = itemnum or 1

            local account_def = self.account_def
            local ItemCostDef = account_def.ItemCostDef
            local cfg = ItemCostDef[itemid]
            if not  cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 

            local Account = self.Account

            --CltVersion {{{
            if Account.CltVersion < cfg.CltVersion then 
                --客户端版本号太低了
                return ErrorCode.PRECHECK_CLIENT_NEED_UPGRADE
            end 
            --}}}

            --钱够不够 {{{
            if not self:minicoin_enough(cfg.Cost * itemnum) then return ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH end 
            --}}}

            -- 坑够不够
            if not self:item_can_add(itemid) then return ErrorCode.PRECHECK_ITEMINFO_IS_FULL end 

            return ErrorCode.OK
            --}}}
        end,
        --[[{{{
        <struct name="ItemUseDef" primarykey="ItemID" uniqueentryname="false" version="29" desc="物品使用表格">
        <entry name="ItemID" type="int"  desc="物品id" />
        <entry name="GenType" type="int" desc="生成物品方式,0为随机1个,1为全部生成" version="33"/>
        <entry name="GenItemIDNum" type="int" desc="生成的物品种类数量"  />
        <entry name="GenItem" type="GenItemInfo" desc="奖励的账号物品" count="MAX_GEN_ITEM_COUNT" refer="GenItemIDNum" extendtotable="true"  /> MinNum是最小数量，RandNum是随机数量。
        </struct>
        --}}}]]

        item_use = function (self, itemid, itemnum)
            --{{{
            if type(itemid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            itemnum = itemnum or 1
            local account_def = self.account_def
            local ItemUseDef = account_def.ItemUseDef
            local cfg = ItemUseDef and ItemUseDef[itemid]
            local ItemUseSkinDef = self.ItemUseSkinDef
            local item_use_skin_def = ItemUseSkinDef[itemid]
            local Tag = item_use_skin_def and item_use_skin_def.Tag
            if Tag and Tag == 5 then 
                --坑位, 坑满了吗?
                if not self:avatar_seat_enough(itemnum) then 
                    return ErrorCode.PRECHECK_AVATAR_SEAT_FULL
                end 
            end 

            if not cfg then 
                if not item_use_skin_def then 
                    return ErrorCode.PRECHECK_CFG_NOT_FOUND 
                end 
            end 

            --我有没有这个东东?? {{{
            if not self:item_enough(itemid, itemnum) then return ErrorCode.PRECHECK_ITEM_NOT_ENOUGH end 
            --}}}

            --if self:is_iteminfo_full() then return ErrorCode.PRECHECK_ITEMINFO_IS_FULL end 
            return ErrorCode.OK
            --}}}
        end,

        --[[{{{
        <struct name="ItemUnlockDef" primarykey="FragmentItemID" desc="物品解锁信息定义表" version="37">
        <entry name="FragmentItemID" type="int" desc="碎片物品id" />
        <entry name="Num" type="int" desc="碎片数量,到达此数量解锁" />
        <entry name="ItemID" type="int" desc="解锁的物品id" />
        <entry name="FlagPos" type="int" desc="解锁标志的bit位置,1开始,不可重复,不可复用" />
        </struct>
        #解锁表个新加几个字段
        <struct name="ItemUnlockDef"  desc="物品解锁组奖励定义表" version="39">
        <entry name="GroupID" type="int" desc="所属解锁组id" version="39" />
        <entry name="CostType" type="int" desc="解锁消耗类型" bindmacrosgroup="ITEM_UNLOCK_COST" version="39" />
        <entry name="CostMiniBean" type="int" desc="消耗的迷你豆" version="39" />
        <entry name="MiniBeanPerItem" type="int" desc="不足的每个物品对应迷你豆数量" version="39" />
        </struct>
        --}}}]]
        item_unlock = function (self, fragmentItemID)
            --{{{
            if type(fragmentItemID) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local const = self.const
            local account_def = self.account_def
            local ItemUnlockDef = account_def.ItemUnlockDef
            local cfg = ItemUnlockDef[fragmentItemID]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            local FlagPos = cfg.FlagPos
            --是不是以及解锁了???? {{{
            if self:flagpos_check(FlagPos) then 
                --已经解锁了, 解锁只能一次
                return ErrorCode.PRECHECK_ITEM_IS_ALREADY_UNLOCKED
            end 
            --}}}

            --消耗够不够??? {{{
            local CostType = cfg.CostType

            if CostType == const.ITEM_UNLOCK_COST_ITEM then 
                --只消耗 item
                if not self:item_enough(cfg.FragmentItemID, cfg.Num) then 
                    return ErrorCode.PRECHECK_ITEM_NOT_ENOUGH
                end 
            elseif CostType == const.ITEM_UNLOCK_COST_BEAN then
                --只消耗迷你豆
                if not self:minibean_enough(cfg.Num * cfg.ReplaceItemNum) then 
                    return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH
                end 
            elseif CostType == const.ITEM_UNLOCK_COST_BOTH then
                --销毁迷你豆和item, item优先
                local num = self:item_num(cfg.FragmentItemID)
                if num < cfg.Num then 
                    if not self:minibean_enough((cfg.Num - num) * cfg.ReplaceItemNum) then 
                        return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH
                    end 
                end 
            else
                --unknow costtype
                return ErrorCode.PRECHECK_UNKNOW_COSTTYPE_OF_ITEMUNLOCKDEF
            end 
            --}}}

            return ErrorCode.OK
            --}}}
        end,

        item_consume = function (self, itemid, num)
            --{{{
            if type(itemid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(num) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if not self:item_enough(itemid, num) then return ErrorCode.PRECHECK_ITEM_NOT_ENOUGH end 
            return ErrorCode.OK
            --}}}
        end,

        group_unlock_award = function (self, groupid)
            --{{{
            if type(groupid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local account_def = self.account_def
            local ItemUnlockAwardDef = account_def.ItemUnlockAwardDef
            local cfg = ItemUnlockAwardDef[groupid]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            --是不是已经领过了??? {{{
            if self:awardflag_check(groupid) then return ErrorCode.PRECHECK_AWARD_HAS_BEEN_GOT_ALREADY end 
            --}}}


            --这一组是不是真的解锁了????{{{
            local ItemUnlockDef = account_def.ItemUnlockDef

            if not ItemUnlockDef.ItemIDListByGroupID then 
                local ItemIDListByGroupID = {}
                --{{{
                for k, v in pairs(ItemUnlockDef) do
                    ItemIDListByGroupID[v.GroupID] = ItemIDListByGroupID[v.GroupID] or {}
                    table.insert(ItemIDListByGroupID[v.GroupID], k)
                end 
                --}}}
                ItemUnlockDef.ItemIDListByGroupID = ItemIDListByGroupID
            end 

            local ItemIDList = ItemUnlockDef.ItemIDListByGroupID[groupid]
            if not ItemIDList then return ErrorCode.PRECHECK_NO_ITEM_IN_THIS_GROUP end 

            for i, itemid in ipairs (ItemIDList) do 
                local itemcfg = ItemUnlockDef[itemid]
                if not self:flagpos_check(itemcfg.FlagPos) then 
                    return ErrorCode.PRECHECK_STILL_HAS_LOCKED_ITEM_IN_THIS_GROUP
                end 
            end 
            --}}}

            --背包够不够?? {{{
            if not self:item_can_add(cfg.ItemID) then return ErrorCode.PRECHECK_ITEMINFO_IS_FULL end 
            --}}}
            return ErrorCode.OK
            --}}}
        end,

        -- }}}

        -- role {{{
        role_create = function (self, name, model, skinid)
            --{{{
            if type(name) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(model) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local Account = self.Account
            local RoleInfo = Account.RoleInfo
            if RoleInfo.Model ~= 0 then return ErrorCode.ACCOUNT_ROLE_HAS_BEEN_CREATE end 
            return ErrorCode.OK
            --}}}
        end,
        --升级天赋
        rename = function (self, new_name)
            --{{{
            if type(new_name) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local const = self.const
            local Account = self.Account
            local RoleInfo = Account.RoleInfo
            if self:tostring(RoleInfo.NickName) == new_name then return ErrorCode.ACCOUNT_NO_NEED_TO_BE_SET end 
            if #new_name >= const.NAME_LEN then return ErrorCode.PRECHECK_NICKNAME_TO_LONG end 

            -- rename 次数 ?? {{{
            --配置表?? account_def是从的account_def表导出的lua文件 在 /usr/local/mmog/cluster/cfg/account_def.lua 
            local account_def = self.account_def
            --print('account_def', account_def.RenameCostDef[1])
            local RenameTimes = Account.BillDataSvr.RenameTimes
            local MiniCoinCost = account_def.RenameCostDef[1].Cost --一次需要多少迷你币

            if RenameTimes > 0 then if not self:minicoin_enough(MiniCoinCost) then return ErrorCode.ACCOUNT_MINICOIN_NOT_ENOUGH end end 
            -- }}}

            return ErrorCode.OK
            --}}}
        end,
        role_use = function (self, roleid)
            --{{{
            if type(roleid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local Account = self.Account
            if roleid == Account.RoleInfo.Model  then return ErrorCode.ACCOUNT_NO_NEED_TO_BE_SET end 

            -- unlock ??
            local found = false
            local BillDataSvr = Account.BillDataSvr
            local UnlockRoleInfo = BillDataSvr.UnlockRoleInfo
            local UnlockRoleInfoNum = BillDataSvr.UnlockRoleInfoNum

            local istable = self.istable
            for i = (istable and 1 or 0), (istable and UnlockRoleInfoNum) or (UnlockRoleInfoNum - 1) do
                if UnlockRoleInfo[i].Model == roleid then 
                    found = true
                    break
                end
            end 
            if not found then return ErrorCode.ACCOUNT_ROLE_MODEL_NOT_UNLOCK end 
            return ErrorCode.OK
            --}}}
        end,
        role_upgrade = function (self, model, lv)
            --{{{
            if type(model) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            lv = lv or 0
            local const = self.const
            local account_def = self.account_def
            local UnlockRoleCostDef = account_def.UnlockRoleCostDef
            local cfg = UnlockRoleCostDef[model] and UnlockRoleCostDef[model][lv]
            if not  cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            local Account = self.Account
            local BillDataSvr = Account.BillDataSvr
            local UnlockRoleInfo = BillDataSvr.UnlockRoleInfo
            local UnlockRoleInfoNum = BillDataSvr.UnlockRoleInfoNum
            local istable = self.istable
            if lv > 0 then 
                --{{{
                local ok = false
                for i = (istable and 1 or 0), (istable and UnlockRoleInfoNum) or (UnlockRoleInfoNum - 1) do
                    if UnlockRoleInfo[i].Model == model then 
                        if UnlockRoleInfo[i].GenuisLV == lv - 1 then 
                            --越级升级啦
                            ok = true
                        else
                            return ErrorCode.PRECHECK_UPGRADE_ROLE_GENUIS_LV_NOT_OK
                        end 
                        break
                    end
                end
                --没有找到要升级的角色,角色应该是没有解锁
                if not ok then return ErrorCode.PRECHECK_UPGRADE_ROLE_NOT_UNLOCKED end 
                --}}}
            else
                --{{{
                --unlock??
                local has = false
                for i = (istable and 1 or 0), (istable and UnlockRoleInfoNum) or (UnlockRoleInfoNum - 1) do
                    if UnlockRoleInfo[i].Model == model then 
                        has = true
                        break
                    end
                end
                if has then 
                    return ErrorCode.PRECHECK_NO_NEED_TO_UNLOCK

                end 

                if UnlockRoleInfoNum >= const.MAX_UNLOCK_ROLE_INFO_NUM then 
                    return ErrorCode.PRECHECK_UNLOCKROLEINFO_REACH_MAX
                end 
                --}}}
            end 

            local CostType = cfg.CostType

            if CostType == const.ITEM_UNLOCK_COST_ITEM then 
                --只消耗碎片
                --{{{
                -- cost item?
                local num = self:item_num(cfg.ItemID)
                if num < cfg.Num then 
                    return ErrorCode.PRECHECK_ITEM_NOT_ENOUGH
                else
                    --道具的数量是够的
                end 
                --}}}
            else
            --升级的材料够不够??, 要么用item, 要么用迷你币, 道具和minicoin是1:1的兑换关系 
            --{{{
            -- cost item?
            local num = self:item_num(cfg.ItemID)
            if num < cfg.Num then 
                --道具不够, 钱来凑
                if not self:minicoin_enough(cfg.Num - num) then 
                    --钱也不够
                    return ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH
                end 
            else
                --道具的数量是够的
            end 
            --}}}
            end 

            return ErrorCode.OK
            --}}}
        end,
        -- }}}

        -- 坐骑 {{{
        --解锁坐骑和升级坐骑
        --[[{{{
        <struct name="UnlockRiderCostDef" primarykey="RiderID,Level"  version="37" desc="解锁角色和天赋的价格">
        <entry name="RiderID" type="smallint"  desc="坐骑ID" />
        <entry name="Level" type="smallint"  desc="坐骑等级" />
        <entry name="CostType" type="int"  desc="消耗类型1先消耗物品再消耗迷你币 2只消耗迷你币 3只消耗物品" version="37"/>
        <entry name="Cost" type="int"  desc="迷你币价格" />
        <entry name="CostItem" type="ItemInfo" desc="消耗的账号物品" extendtotable="true"  />
        <entry name="ItemRate" type="float"  desc="每个物品等价的mini币数" />
        <entry name="CltVersion" type="int" desc="客户端最低版本号,比这个值低则不显示,-1表示下架也不显示" />
        </struct>
        --}}}]]
        rider_upgrade = function (self, riderid, lv)
            --{{{
            if type(riderid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(lv) ~= 'number' and type(lv) ~= 'nil' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            lv = lv or 1
            local account_def = self.account_def
            local UnlockRiderCostDef = account_def.UnlockRiderCostDef
            local cfg = UnlockRiderCostDef[riderid] and UnlockRiderCostDef[riderid][lv]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            local Account = self.Account
            local BillDataSvr = Account.BillDataSvr
            local UnlockRiderInfoNum = BillDataSvr.UnlockRiderInfoNum
            local UnlockRiderInfo = BillDataSvr.UnlockRiderInfo or {}
            local istable = self.istable
            local const = self.const

            --检查坐骑是不是存在, 等级是不是ok {{{
            if lv == 1 then 
                --没有
                local already_has_this_rider = false
                for i = (istable and 1 or 0), (istable and UnlockRiderInfoNum or (UnlockRiderInfoNum - 1)) do
                    if UnlockRiderInfo[i] and UnlockRiderInfo[i].RiderID == riderid then 
                        already_has_this_rider = true
                        break
                    end 
                end
                if already_has_this_rider then 
                    return ErrorCode.PRECHECK_NO_NEED_TO_UNLOCK
                else
                    -- max ??? 这里 的max和role的max是一样的, 定义在proto_comm.h里面
                    if UnlockRiderInfoNum >= const.MAX_UNLOCK_ROLE_INFO_NUM then  ----MAX_UNLOCK_ROLE_INFO_NUM
                        return ErrorCode.PRECHECK_UNLOCKRIDERINFO_REACH_MAX
                    end 
                end 
            else
                --有
                for i = (istable and 1 or 0), (istable and UnlockRiderInfoNum or (UnlockRiderInfoNum - 1)) do
                    if UnlockRiderInfo[i] and UnlockRiderInfo[i].RiderID == riderid and UnlockRiderInfo[i].RiderLevel ~= (lv - 1) then 
                        return ErrorCode.PRECHECK_RIDER_UPGRADE_LV_NOT_OK
                    end
                end
            end 
            --}}}

            --检查消耗是不是ok  {{{
            if cfg.CostType == 1 then 
                --先消耗物品, 再消耗迷你币 {{{
                local num = self:item_num(cfg.ItemID)
                if num < cfg.Num then 
                    --物品不够
                    --看看钱够不够
                    local cost_minicoin = (cfg.Num - num) * cfg.ItemRate
                    if not self:minicoin_enough(cost_minicoin) then 
                        --道具不够, 钱也不够
                        return ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH
                    end 
                else
                    --道具够了
                end 
                --}}}
            elseif cfg.CostType == 2 then
                --只消耗迷你币  {{{
                if not self:minicoin_enough(cfg.Cost) then 
                    --钱不够
                    return ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH
                end 
                --}}}
            elseif cfg.CostType == 3 then
                --只消耗物品 {{{
                if not self:item_enough(cfg.ItemID, cfg.Num) then 
                    return ErrorCode.PRECHECK_ITEM_NOT_ENOUGH, 'itemid = '..cfg.ItemID ..' itemnum='..cfg.Num
                end 
                --}}}
            else
                return ErrorCode.PRECHECK_RIDER_UPGRADE_COSTTYPE_ERROR
            end 

            --}}}


            return ErrorCode.OK
            --}}}
        end,
        -- }}}

        -- 皮肤 {{{
        --购买皮肤
        --[[{{{
        <struct name="SkinCostDef" primarykey="SkinID,ExpireTimeType"  version="29" desc="购买皮肤的价格">
        <entry name="SkinID" type="smallint"  desc="皮肤ID" />
        <entry name="ExpireTimeType" type="smallint"  desc="过期时间类型 1为7天 2为30天 3为永久" />
        <entry name="ExpireTime" type="int"  desc="购买的时间 -1表示永久 其他为秒数" />
        <entry name="Cost" type="int"  desc="迷你币价格" />
        <entry name="CostItem" type="ItemInfo" desc="消耗的账号物品" extendtotable="true"  />
        <entry name="ItemRate" type="float"  desc="每个物品等价的mini币数" />
        <entry name="SellBeginTime" type="int"  desc="开始出售的时间 秒数" />
        <entry name="SellEndTime" type="int"  desc="结束出售的时间 秒数" />
        <entry name="CltVersion" type="int" desc="客户端最低版本号,比这个值低则不显示,-1表示下架也不显示" />
        </struct>
        --}}}]]

        skin_buy = function (self, skinid, buytype)
            --{{{
            if type(skinid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(buytype) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local account_def = self.account_def
            local SkinCostDef = account_def.SkinCostDef
            local cfg = SkinCostDef[skinid] and SkinCostDef[skinid][buytype]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            local now = self.now
            -- 是否开放 {{{
            local BeginTime = type(cfg.BeginTime) == 'number' and cfg.BeginTime or 0
            local EndTime = type(cfg.EndTime) == 'number' and cfg.EndTime or math.huge
            if now < BeginTime or now > EndTime then return ErrorCode.PRECHECK_SKIN_BUY_NOT_VALID_TIME end 
            --}}}


            local Account = self.Account
            local const = self.const

            --CltVersion {{{

            if Account.CltVersion < cfg.CltVersion then 
                --客户端版本号太低了
                return ErrorCode.PRECHECK_CLIENT_NEED_UPGRADE
            end 
            --}}}

            local CostType = cfg.CostType


            --道具解锁?? {{{
            if CostType == const.ITEM_UNLOCK_COST_ITEM then 
                local CostItemID = cfg.ItemID
                local CostItemNum = cfg.Num

                if not self:item_enough(CostItemID, CostItemNum) then 
                    return ErrorCode.PRECHECK_ITEM_NOT_ENOUGH
                else
                    --道具是够的
                end 
            end 
            --}}}

            --迷你币价格 {{{

            if CostType == self.ITEM_UNLOCK_COST_COIN then 
                local CostMiniCoin = cfg.Cost
                if CostMiniCoin > 0 then 
                    if not self:minicoin_enough(CostMiniCoin) then 
                        --迷你币不足
                        return ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH
                    else
                        --迷你币是够的
                    end 
                end 
            end 
            --}}}

            if CostType == const.ITEM_UNLOCK_COST_BEAN then 
                local CostMiniBean = cfg.Cost
                if CostMiniBean and CostMiniBean > 0 then 
                    if not self:minibean_enough(CostMiniBean) then 
                        return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH
                    else
                    end 
                end 
            end 


            --过期??? 在不在销售期内??? {{{
            if cfg.SellBeginTime > 0 and cfg.SellEndTime > 0 then 
                if now < cfg.SellBeginTime or now > cfg.SellEndTime  then 
                    --皮肤下架了
                    return ErrorCode.PRECHECK_SKIN_OFF_SELL
                else
                    --在销售时间内
                end 
            else
                --没有销售时间限制
            end 
            --}}}

            local already_has_this_skin = false
            --检查是不是已经过购买了这个皮肤 {{{
            local BillDataSvr = Account.BillDataSvr
            local RoleSkinNum = BillDataSvr.RoleSkinNum
            local RoleSkinInfo = BillDataSvr.RoleSkinInfo
            local istable = self.istable
            for i = (istable and 1 or 0), (istable and RoleSkinNum or (RoleSkinNum - 1)) do
                if RoleSkinInfo[i].SkinID == skinid then 
                    already_has_this_skin = true
                    if RoleSkinInfo[i].ExpireTime == -1 then 
                        --永久的
                        --以及买过了,而且是永久的, 不用再花钱了{{{
                        return ErrorCode.PRECHECK_ALREADY_HAS_THIS_SKIN
                        --}}}
                    end 
                    break
                end 
            end 
            --}}}
            if not already_has_this_skin then 
                --还没有买过 超没有超过最大的皮肤值??? {{{
                local MAX_ROLE_SKIN_NUM = const.MAX_ROLE_SKIN_NUM
                if RoleSkinNum >= MAX_ROLE_SKIN_NUM then 

                    return ErrorCode.PRECHECK_SKIN_REACH_MAX
                else
                    --位置还够
                end 
                --}}}
            end 

            return ErrorCode.OK
            --}}}
        end,

        --使用皮肤
        skin_use = function (self, skinid)
            --{{{
            if type(skinid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local account_def = self.account_def
            local SkinCostDef = account_def.SkinCostDef
            if not SkinCostDef[skinid] then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            local Account = self.Account
            local RoleInfo = Account.RoleInfo
            if RoleInfo.SkinID == skinid then return ErrorCode.PRECHECK_ALREADY_USE_THIS_SKIN end 

            local now = self.now

            --检查是不是已经过购买了这个皮肤 {{{
            local ok = false
            local BillDataSvr = Account.BillDataSvr
            local RoleSkinNum = BillDataSvr.RoleSkinNum
            local RoleSkinInfo = BillDataSvr.RoleSkinInfo
            local istable = self.istable
            for i = (istable and 1 or 0), (istable and RoleSkinNum or (RoleSkinNum - 1)) do
                if RoleSkinInfo[i].SkinID == skinid then 
                    ok = true
                    --过期没有丫???
                    local ExpireTime = RoleSkinInfo[i].ExpireTime
                    if ExpireTime == -1 then 
                        ok = true
                    elseif now <= ExpireTime then
                        --时间还没有超期
                        ok = true
                    else
                        --过期了
                        return ErrorCode.PRECHECK_SKIN_OUTDATE
                    end 
                    break
                end 
            end 
            --}}}
            if not ok then return ErrorCode.PRECHECK_DO_NOT_HAS_THIS_SKIN end 

            return ErrorCode.OK
            --}}}
        end,

        --取消使用皮肤 
        skin_takeoff = function (self)
            --{{{
            local Account = self.Account
            local RoleInfo = Account.RoleInfo
            if RoleInfo.SkinID == 0 then return ErrorCode.PRECHECK_ALREADY_TAKEOFF_SKIN end 
            return ErrorCode.OK
            --}}}
        end,
        -- }}}

        --活动{{{
        cdkey = function (self, key)
            --{{{
            if type(key) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        login_reward = function (self)
            --{{{
            local Account = self.Account
            local BillDataSvr = Account.BillDataSvr
            local FirstSevenDayGift = BillDataSvr.FirstSevenDayGift
            local FirstSevenDayGiftTime = BillDataSvr.FirstSevenDayGiftTime
            local CltVersion = Account.CltVersion
            local account_def = self.account_def
            local now = self.now
            local AccountCreateTime = Account.AccountCreateTime
            local MinVersion = 18 * 256 + 5 -- 18.5版本有新逻辑

            local week = math.floor((now - AccountCreateTime) / 86400) 

            if self:IsSameDay(now, FirstSevenDayGiftTime) then return ErrorCode.PRECHECK_LOGIN_REWARD_HAS_BEEN_REWARDED end 

            if FirstSevenDayGift < 7 then 
                --首周?? {{{
                local FirstWeekGiftDef = account_def.FirstWeekGiftDef
                local cfg = FirstWeekGiftDef[FirstSevenDayGift]
                if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 

                --CltVersion {{{
                if CltVersion < cfg.CltVersion then 
                    --客户端版本号太低了
                    return ErrorCode.PRECHECK_CLIENT_NEED_UPGRADE
                end 
                --}}}

                if not self:item_can_add(cfg.ItemID) then return ErrorCode.PRECHECK_ITEMINFO_IS_FULL end 


                --}}}
            else
                --非首周 {{{
                local bit = self.bit
                local WeekGiftDef = account_def.WeekGiftDef
                local iWeekDay = os.date('*t', now).wday - 1
                if iWeekDay == 0 then iWeekDay = 7 end 
                if CltVersion >= MinVersion then iWeekDay = week % 7 + 1 end 
                local cfg = WeekGiftDef[iWeekDay - 1]
                if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
                --{{{
                -- item的位置够不够??
                if not self:item_can_add(cfg.ItemID) then return ErrorCode.PRECHECK_ITEMINFO_IS_FULL end 
                --}}}
                if self:IsSameWeek(now, FirstSevenDayGiftTime) then 
                    --同一周 {{{
                    local SevenDayGiftFlag = BillDataSvr.SevenDayGiftFlag
                    if bit.band(SevenDayGiftFlag, bit.lshift(1, iWeekDay)) ~= 0 then 
                        --说明已经领过了
                        return ErrorCode.PRECHECK_LOGIN_REWARD_HAS_BEEN_REWARDED
                    else
                        --说明还没有领过
                    end 
                    --}}}
                else
                    --不是一周了, 那应该重置了 
                end 
                --}}}
            end 

            return ErrorCode.OK
            --}}}
        end,
        --获取分享礼物
        share_gift = function (self)
            --{{{
            return ErrorCode.OK
            --}}}
        end,

        task_reward = function (self, taskid)
            --{{{
            if type(taskid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,

        --}}}

        --mail {{{
        mail_items = function (self, mailid)
            --{{{
            if type(mailid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        --}}}

        --广告 {{{
        ad_info = function (self)
            --{{{
            return ErrorCode.OK
            --}}}
        end,
        ad_info_update = function (self)
            --{{{
            return ErrorCode.OK
            --}}}
        end,

        ad_show = function (self, position_id)
            --{{{
            if type(position_id) ~= 'number' and type(position_id) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,

        ad_finish = function (self, position_id, other, baseinfo)
            --{{{
            if type(position_id) ~= 'number' and type(position_id) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 

            return ErrorCode.OK
            --}}}
        end,
        --}}}

        --}}}

        --homesvr{{{

        --chest {{{
        chest_open = function (self, index)
            --{{{
            local const = self.const
            local Chest = self.Chest
            local ChestTreeInfo = Chest.ChestTreeInfo
            local ChestInfo = ChestTreeInfo.ChestInfo
            local ChestNum = ChestTreeInfo.ChestNum
            local online_def = self.online_def
            local ChestDef = online_def.ChestDef
            local ChestTreeDef = online_def.ChestTreeDef
            if index >= ChestNum then return ErrorCode.PRECHECK_NO_SUCH_CHESTINFO end 
            local istable = self.istable
            local theone = istable and ChestInfo[index + 1] or ChestInfo[index]
            if not theone then return ErrorCode.PRECHECK_NO_SUCH_CHESTINFO end 
            if theone.Status ~= const.CHEST_STATUS_INIT then return ErrorCode.PRECHECK_CHESTOPEN_STATUS_NOT_OK end 
            --如果一个正在等待的也没有,那么就免费开启 {{{
            local mianfei = true

            local GoldChestNum = ChestTreeDef[ChestTreeInfo.Level].GoldChestNum
            for i = GoldChestNum + (istable and 1 or 0), (istable and ChestNum or (ChestNum - 1)) do
                if ChestInfo[i].Status == const.CHEST_STATUS_TIME then 
                    mianfei = false
                    break
                end 
            end 

            if not mianfei then 
                --开启花费??够不够 {{{
                local chestcfg = ChestDef[theone.Type]
                if not chestcfg then return ErrorCode.PRECHECK_NO_DEF_FOUND end 

                local OpenCost = chestcfg.OpenCost
                if not self:minibean_enough(OpenCost) then return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH end 
                --}}}
            end 
            --}}}

            return ErrorCode.OK
            --}}}
        end,
        --立即成熟, 花钱买时间
        --[[{{{
        <struct name="ChestDef" primarykey="Type" desc="宝箱定义表" version="37">
        <entry name="Type" type="int" desc="类型" bindmacrosgroup="CHEST_TYPE" />
        <entry name="Prob" type="int" desc="出现概率,分母100" />
        <entry name="OpenCost" type="int" desc="开启需要的迷你豆数量" />
        <entry name="GrowTime" type="int" desc="生长时间" />
        <entry name="SpeedCost" type="int" desc="立即成熟每10分钟需要的迷你豆数量" />
        </struct>
        --}}}]]
        chest_speedup = function (self, index)
            --{{{
            local const = self.const
            local now = self.now

            local Chest = self.Chest
            local ChestTreeInfo = Chest.ChestTreeInfo
            local ChestInfo = ChestTreeInfo.ChestInfo
            local ChestNum = ChestTreeInfo.ChestNum

            local online_def = self.online_def
            local ChestDef = online_def.ChestDef

            if index >= ChestNum then return ErrorCode.PRECHECK_NO_SUCH_CHESTINFO end 
            local istable = self.istable
            local theone = istable and ChestInfo[index + 1] or ChestInfo[index]
            if theone.Status ~= const.CHEST_STATUS_TIME then return ErrorCode.PRECHECK_CHESTSPEEDUP_STATUS_NOT_OK end 

            --时间够了?? {{{
            if now >= theone.Time then 
                --时间到了,不用花钱了..
                return ErrorCode.PRECHECK_CHESTSPEEDUP_TIME_OK_NO_SPEEDUP
            end 
            --}}}

            --花钱?? {{{
            local chestcfg = ChestDef[theone.Type]
            local TimeLeft = theone.Time - now
            local MiniBeanCost = chestcfg.SpeedCost * math.ceil(TimeLeft/600)
            if not self:minibean_enough(MiniBeanCost) then return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH end 
            --}}}

            return ErrorCode.OK
            --}}}
        end,

        chest_lot_one = function (self, index)
            --{{{
            local const = self.const
            local now = self.now
            local online_def = self.online_def
            local ChestDef = online_def.ChestDef

            local Chest = self.Chest
            local ChestTreeInfo = Chest.ChestTreeInfo
            local ChestInfo = ChestTreeInfo.ChestInfo
            local ChestNum = ChestTreeInfo.ChestNum

            --if self:is_iteminfo_full() then return ErrorCode.PRECHECK_ITEMINFO_IS_FULL end 

            if index >= ChestNum then return ErrorCode.PRECHECK_NO_SUCH_CHESTINFO end 
            local istable = self.istable
            local theone = istable and ChestInfo[index + 1] or ChestInfo[index]

            --金果实 , 总是要钱的
            if theone.Type == const.CHEST_TYPE_GOLDEN then 
                local chestcfg = ChestDef[theone.Type]
                if not self:minibean_enough(chestcfg.OpenCost) then return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH end 
            else

                --状态不对
                if theone.Status ~= const.CHEST_STATUS_TIME and theone.Status ~= const.CHEST_STATUS_DONE then return ErrorCode.PRECHECK_CHESTSPEEDUP_STATUS_NOT_OK end 

                --时间够了?? {{{
                if now < theone.Time then 
                    --时间不够
                    return ErrorCode.PRECHECK_CHESTLOG_TIME_NOT_OK
                end 
                --}}}
            end 

            return ErrorCode.OK
            --}}}
        end,
        chest_lot_ten = function (self)
            --{{{
            local const = self.const
            local Type = const.CHEST_TYPE_GOLDEN_TEN
            local online_def = self.online_def
            local ChestDef = online_def.ChestDef
            local chestcfg = ChestDef[Type]
            --if self:is_iteminfo_full() then return ErrorCode.PRECHECK_ITEMINFO_IS_FULL end 
            if not self:minibean_enough(chestcfg.OpenCost) then return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH end 
            return ErrorCode.OK
            --}}}
        end,

        chest_bonus = function (self)
            --{{{
            local HomeAwardDef = self.HomeAwardDef and self.HomeAwardDef[1]
            if not HomeAwardDef then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            -- 是不是未领取状态
            if not self:check_chest_bonus() then return ErrorCode.PRECHECK_NO_CHEST_BONUS end 

            return ErrorCode.OK
            --}}}
        end,

        chest_lingqu_baoxiang = function (self)
            --{{{
            local HomeLevelLoveDef = self:get_homelevellovedef()
            if not HomeLevelLoveDef then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            local leveldb = self.leveldb
            local baoxiang = leveldb and leveldb.chest and leveldb.chest.baoxiang
            if not baoxiang or not baoxiang.id then return ErrorCode.PRECHECK_NO_CHEST_BAOXIANG end 

            local def = HomeLevelLoveDef.ID2Def and HomeLevelLoveDef.ID2Def[baoxiang.id]
            if not def then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 

            if baoxiang.status ~= 'weilingqu' then return ErrorCode.PRECHECK_CHEST_BAOXIANG_YILINGQU end 

            --攒够了没有??? 
            local tick = baoxiang.tick or 0

            if tick < def.Time then return ErrorCode.PRECHECK_CHEST_LOT_NOT_ENOUGH end 

            return ErrorCode.OK
            --}}}
        end,
        chest_trader_buy = function (self, itemid, itemnum)
            --{{{
            itemnum = itemnum or 1
            if type(itemid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local HomeTraderDef = self:get_chest_traderdef()
            if not HomeTraderDef then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 

            local cfg = HomeTraderDef.ByItemID[itemid]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 

            local leveldb = self.leveldb
            local trader = leveldb and leveldb.chest and leveldb.chest.trader
            if not trader then return ErrorCode.PRECHECK_CHEST_NO_TRADER end 

            local list = trader.list

            if not list then return ErrorCode.PRECHECK_CHEST_NO_TRADER_ITEM end 
            local ok = false 
            --{{{
            for i, v in ipairs (list) do 
                if v == itemid then 
                    ok = true
                    break
                end 
            end 
            --}}}
            if not ok then return ErrorCode.PRECHECK_CHEST_NO_TRADER_ITEM end 

            --item的位子够不够

            if not self:item_can_add(itemid) then return ErrorCode.PRECHECK_ITEMINFO_IS_FULL end 

            local h = (trader.history and (trader.history[itemid] or trader.history[tostring(itemid)]))

            local BuyNum = (h and h.BuyNum or 1)

            if BuyNum > cfg.MaxNum then return ErrorCode.PRECHECK_CHEST_TRADER_REACH_MAX_BUYNUM end 

            local Price = h and h.Price
            if not Price then return ErrorCode.PRECHECK_CHEST_TRADER_PRICE_NOT_FOUND end 

            --东西够不够
            if cfg.MoneyType == 1 then 
                --道具, 但是不足可以用迷你币补全

            elseif cfg.MoneyType == 2 then
                --minicoin
                --
            elseif cfg.MoneyType == 3 then
                --道具

            elseif cfg.MoneyType == 4 then
                --迷你豆
                --价格=价格*（PriceAdd^（购买次数-1））
                local Num = math.floor( Price * (math.pow(cfg.PriceAdd, (BuyNum - 1))) )
                if not self:minibean_enough(Num) then 
                    return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH
                end 
            else

            end 

            return ErrorCode.OK

            --}}}
        end,
        --}}}

        -- tree {{{

        --[[{{{
        <struct name="WaterAddDef" primarykey="Type"  desc="浇水定义表" version="37">
        <entry name="Type" type="int" desc="类型" bindmacrosgroup="WATER_ADD_TYPE" />
        <entry name="WaterAdd" type="int" desc="每次增加露水值数量" />
        <entry name="WaterMax" type="int" desc="露水值最大增加限制" />
        </struct>
        <struct name="VisitDef" primarykey="Action"  desc="访问好友动作次数限制表" version="37">
        <entry name="Action" type="int" desc="动作类型" bindmacrosgroup="CHEST_TREE_ACTION" />
        <entry name="DayLimit" type="int" desc="每天的次数限制" />
        <entry name="Exp" type="int" desc="自己宝箱树增加的经验值" />
        <entry name="MiniBeanProb" type="int" desc="迷你币获得的概率,100为分母" />
        <entry name="MiniBean" type="int" desc="获得的迷你币" />
        </struct>

        --}}}]]
        water_self = function (self)
            --{{{
            local now = self.now
            local const = self.const
            local online_def = self.online_def
            --WATER_ADD_TYPE_SELF
            -- WaterMax {{{
            local Type = const.WATER_ADD_TYPE_SELF
            local cfg = online_def.WaterAddDef[Type]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            local Chest = self.Chest
            local ChestTreeInfo = Chest.ChestTreeInfo
            local Water = ChestTreeInfo.Water
            if Water >= cfg.WaterMax then 
                return ErrorCode.PRECHECK_WATER_SELF_CHESTTREE_WATER_REACH_MAX
            end 
            -- }}}

            --时间??? 每天上限多少?? {{{
            local action = const.CHEST_TREE_ACTION_WATER_SELF_ADD
            local visitcfg = online_def.VisitDef[action]
            if not visitcfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            local DayLimit = visitcfg.DayLimit
            local today = self.today
            if today and (today:get('water.self.count') or 0) >= DayLimit then 
                return ErrorCode.PRECHECK_WATER_SELF_REACH_LIMIT
            end 
            --}}}

            return ErrorCode.OK
            --}}}
        end,
        --[[{{{
        给好友浇水
        <struct name="WaterAddDef" primarykey="Type"  desc="浇水定义表" version="37">
        <entry name="Type" type="int" desc="类型" bindmacrosgroup="WATER_ADD_TYPE" />
        <entry name="WaterAdd" type="int" desc="每次增加露水值数量" />
        <entry name="WaterMax" type="int" desc="露水值最大增加限制" />
        </struct>
        <struct name="VisitDef" primarykey="Action"  desc="访问好友动作次数限制表" version="37">
        <entry name="Action" type="int" desc="动作类型" bindmacrosgroup="CHEST_TREE_ACTION" />
        <entry name="DayLimit" type="int" desc="每天的次数限制" />
        <entry name="Exp" type="int" desc="自己宝箱树增加的经验值" />
        <entry name="MiniBeanProb" type="int" desc="迷你币获得的概率,100为分母" />
        <entry name="MiniBean" type="int" desc="获得的迷你币" />
        </struct>

        --}}}]]
        water_other = function (self, Uin)
            --{{{
            if type(Uin) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local const = self.const
            local online_def = self.online_def
            --WATER_ADD_TYPE_OTHER {{{
            local Type = const.WATER_ADD_TYPE_OTHER
            local cfg = online_def.WaterAddDef[Type]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            --}}}

            --DayLimit {{{
            local action = const.CHEST_TREE_ACTION_WATER_OTHER_ADD
            local visitcfg = online_def.VisitDef[action]
            if not visitcfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            local DayLimit = visitcfg.DayLimit
            local today = self.today
            if today and (today:get('water.other.count') or 0) >= DayLimit then 
                return ErrorCode.PRECHECK_WATER_SELF_REACH_LIMIT
            end 
            --}}}

            return ErrorCode.OK
            --}}}
        end,
        --[[{{{
        给好友捉虫
        <struct name="WaterAddDef" primarykey="Type"  desc="浇水定义表" version="37">
        <entry name="Type" type="int" desc="类型" bindmacrosgroup="WATER_ADD_TYPE" />
        <entry name="WaterAdd" type="int" desc="每次增加露水值数量" />
        <entry name="WaterMax" type="int" desc="露水值最大增加限制" />
        </struct>
        <struct name="VisitDef" primarykey="Action"  desc="访问好友动作次数限制表" version="37">
        <entry name="Action" type="int" desc="动作类型" bindmacrosgroup="CHEST_TREE_ACTION" />
        <entry name="DayLimit" type="int" desc="每天的次数限制" />
        <entry name="Exp" type="int" desc="自己宝箱树增加的经验值" />
        <entry name="MiniBeanProb" type="int" desc="迷你币获得的概率,100为分母" />
        <entry name="MiniBean" type="int" desc="获得的迷你币" />
        </struct>

        --}}}]]
        bug_other = function (self, Uin)
            --{{{
            if type(Uin) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local const = self.const
            local online_def = self.online_def
            --WATER_ADD_TYPE_BUG {{{
            local Type = const.WATER_ADD_TYPE_BUG
            local cfg = online_def.WaterAddDef[Type]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            --}}}
            --DayLimit {{{
            local action = const.CHEST_TREE_ACTION_BUG
            local visitcfg = online_def.VisitDef[action]
            if not visitcfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            local DayLimit = visitcfg.DayLimit
            local today = self.today
            if today and (today:get('bug.other.count') or 0) >= DayLimit then 
                return ErrorCode.PRECHECK_WATER_SELF_REACH_LIMIT
            end 
            --}}}
            return ErrorCode.OK
            --}}}
        end,
        -- }}}
        --}}}

        --buddy {{{
        --chest tree {{{
        --[[{{{
        visitor = {
        Uin = Account.Uin,
        Model = Account.RoleInfo.Model,
        NickName = ffi.string(Account.RoleInfo.NickName),
        SkinID = Account.RoleInfo.SkinID,
        Credit = Account.Credit, 
        }
        --}}}]]
        water_by_other = function (self, visitor)
            --{{{
            if type(visitor) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR end 

            if not visitor.Uin or not visitor.Model or not visitor.NickName or not visitor.SkinID or not visitor.Credit then return ErrorCode.PRECHECK_TYPE_ERROR end 


            return ErrorCode.OK
            --}}}
        end,
        bug_by_other = function (self, visitor)
            --{{{
            if type(visitor) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR end 

            if not visitor.Uin or not visitor.Model or not visitor.NickName or not visitor.SkinID or not visitor.Credit then return ErrorCode.PRECHECK_TYPE_ERROR end 


            return ErrorCode.OK
            --}}}
        end,
        --}}}


        --buddy {{{
        buddy_add = function (self, Uin)
            --{{{
            if type(Uin) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if self:buddy_has(Uin) then return ErrorCode.PRECHECK_BUDDY_NO_NEED_TO_ADD end 
            if Uin < 1000 then return ErrorCode.PRECHECK_BUDDY_UIN_LESS_THAN_1000 end 
            --1000 是迷你队长, 特殊号
            if Uin == 1000 then return ErrorCode.PRECHECK_BUDDY_UIN_IS_1000 end 

            --max ???{{{
            local const = self.const
            local MAX_BUDDY = const.MAX_BUDDY
            local Buddy = self.Buddy
            local BuddyList = Buddy.BuddyList
            local BuddyNum = BuddyList.BuddyNum
            if BuddyNum >= MAX_BUDDY then return ErrorCode.PRECHECK_BUDDY_REACH_MAX end 
            --}}}

            return ErrorCode.OK
            --}}}
        end,
        buddy_rm = function (self, Uin)
            --{{{
            if type(Uin) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if not self:buddy_has(Uin) then return ErrorCode.PRECHECK_BUDDY_RM_NO_NEED_TO_RM end 
            if Uin == 1000 then return ErrorCode.PRECHECK_BUDDY_UIN_IS_1000 end 
            if Uin < 1000 then return ErrorCode.PRECHECK_BUDDY_UIN_LESS_THAN_1000 end 
            return ErrorCode.OK
            --}}}
        end,
        --}}}

        --}}}

        --baseinfo {{{
        update = function (self, cltinfo, svrinfo)
            --{{{
            if type(cltinfo) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        passwd = function (self, newpasswd)
            --{{{
            if type(newpasswd) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        question_set = function (self, idx, key, value)
            --{{{
            if type(idx) ~= 'number' or  type(key) ~= 'string' or type(value) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if idx < 1 or idx > 2 then return ErrorCode.PRECHECK_ERROR, ' 试着问题的idx应该位1或者2' end 
            return ErrorCode.OK
            --}}}
        end,

        question_verify = function (self, key, value)
            --{{{
            local leveldb = self.leveldb
            local question = leveldb and leveldb.encrypt and leveldb.encrypt.question 
            if not question or not question[1] then return ErrorCode.FAILED, '没有设置问题和答案' end 

            local ok = false
            for i, v in ipairs (question) do 
                if v[1] == key and v[2] == value then 
                    ok = true
                    break
                end 
            end 
            if not ok then 
                return ErrorCode.QUESTION_NOT_MATCH, '答案错误'
            end 

            return ErrorCode.OK
            --}}}
        end,

        smscode = function (self, phonenum)
            --{{{
            if type(phonenum) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local ok = pcall(tonumber, phonenum)
            if not ok then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        emailcode = function (self, email)
            --{{{
            if type(email) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if string.match(email,"[A-Za-z0-9%_%.%%%+%-]+@[A-Za-z0-9%.%%%+%-]+%.%w%w%w?%w?") ~= email then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        bindphone = function (self, phonenum, verify_code)
            --{{{
            if type(phonenum) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(verify_code) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        bindemail = function (self, email, verify_code)
            --{{{
            if type(email) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(verify_code) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        smsreset = function (self, phonenum)
            --{{{
            if type(phonenum) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local ok = pcall(tonumber, phonenum)
            if not ok then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        smsverify = function (self, phonenum, verify_code)
            --{{{
            if type(phonenum) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local ok = pcall(tonumber, phonenum)
            if not ok then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(verify_code) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local ok = pcall(tonumber, verify_code)
            if not ok then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        emailreset = function (self, email)
            --{{{
            if type(email) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        emailverify = function (self, email, verify_code)
            --{{{
            if type(email) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(verify_code) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local ok = pcall(tonumber, verify_code)
            if not ok then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        passwd_by_sms = function (self, Uin, newpasswd)
            --{{{
            if type(newpasswd) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(Uin) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        passwd_by_email = function (self, Uin, newpasswd)
            --{{{
            if type(newpasswd) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(Uin) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        bug = function (self, msg, qq, phonenum)
            --{{{
            if type(msg) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(qq) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(phonenum) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        bind = function (self, AccountName, OpenString)
            --{{{
            if type(AccountName) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            if type(OpenString) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        idcard_auth = function (self, idcard_number, name, apiid)
            --{{{
            if type(idcard_number) ~= 'string' or type(name) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 

            if #idcard_number ~= 15 and #idcard_number ~= 18 then return ErrorCode.PRECHECK_IDCARD_NOT_VALID end 

            if #name >= 20 then return ErrorCode.PRECHECK_IDCARD_NAME_NOT_VALID end 

            if #name <= 2 then return ErrorCode.PRECHECK_IDCARD_NAME_NOT_VALID end 


            --"[\194-\244][\128-\191]*"
            local s = ''
            for x in name:gmatch('[\194-\244][\128-\191]*') do s = s .. x end
            if s ~= name then return ErrorCode.PRECHECK_IDCARD_NAME_NOT_VALID end 



            return ErrorCode.OK
            --}}}
        end,
        baseinfo_check = function (self, queryinfo)
            if type(queryinfo) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
        end,
        update_baseinfo = function (self, baseinfo)
            if type(baseinfo) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
        end,

        --facebook{{{
        bind_facebook = function (self, info)
            --{{{
            if type(info) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        --}}}

        --}}}

        --{{{ pet

        pet_buy = function (self, pet_id, pet_buy_type)
            --{{{
            if type(pet_id) ~= 'number' or type(pet_buy_type) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 

            --{{{ 配置表检查
            local account_def = self.account_def
            local cfg = pet_id and account_def and account_def.PetDef and account_def.PetDef[pet_id]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 

            local money_type = cfg.MoneyType and cfg.MoneyType[pet_buy_type]
            if not money_type then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 

            if money_type == 1 then 
                --{{{道具不足花费迷你币


                --}}}
            elseif money_type == 2 then
                --{{{ 迷你币
                --}}}
            elseif money_type == 3 then
                --{{{ 道具
                --}}}
            elseif money_type == 4 then
                --{{{ 迷你豆
                --}}} 
            elseif money_type == 5 then
                --{{{ 道具不足花费迷你豆
                --}}}
            else
                return ErrorCode.PRECHECK_CFG_NOT_FOUND
            end 


            local itemid = cfg.ItemID and cfg.ItemID[pet_buy_type]
            if not itemid or itemid == 0 then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            --}}}

            --{{{ 东西有没有??
            --}}}

            return ErrorCode.OK
            --}}}
        end,


        --}}}


        --avatar {{{
        --seat {{{
        avatar_seat_unlock = function (self, seatid)
            --{{{
            if type(seatid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local cfg = self.AvatarSeat and self.AvatarSeat[seatid]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 

            --是不是已经解锁了?? 
            if self:avatar_seat_has(seatid) then 
                --已经解锁了
                return ErrorCode.PRECHECK_AVATAR_SEAT_ALREADY_UNLOCKED
            end 

            --钱够不够?? 
            local CostType = cfg.CostType

            if CostType == 0 then 
                --不用钱
            elseif CostType == 1 then
                --迷你豆
                if not self:minibean_enough(cfg.Num) then return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH end 
            elseif CostType == 2 then
                --迷你币
                if not self:minicoin_enough(cfg.Num) then return ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH end 
            else
                self:error('UnKnow CostType for AvatarSeat ', seatid)
                return ErrorCode.PRECHECK_CFG_NOT_FOUND
            end 

            return ErrorCode.OK
            --}}}
        end,
        avatar_seat_reset = function (self, seatid)
            --{{{
            if type(seatid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local cfg = self.AvatarSeat and self.AvatarSeat[seatid]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            if not self:avatar_seat_has(seatid) then 
                return ErrorCode.PRECHECK_AVATAR_SEAT_LOCKED 
            end
            return ErrorCode.OK
            --}}}
        end,

        avatar_seat_use = function (self, seatid)
            --{{{
            if type(seatid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local cfg = self.AvatarSeat and self.AvatarSeat[seatid]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            if not self:avatar_seat_has(seatid) then 
                return ErrorCode.PRECHECK_AVATAR_SEAT_LOCKED 
            end
            return ErrorCode.OK
            --}}}
        end,
        avatar_seat_takeoff = function (self)
            --{{{
            local seatid = self:avatar_seat_current()
            if type(seatid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local cfg = self.AvatarSeat and self.AvatarSeat[seatid]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 
            if not self:avatar_seat_has(seatid) then 
                return ErrorCode.PRECHECK_AVATAR_SEAT_LOCKED 
            end
            return ErrorCode.OK
            --}}}
        end,




        avatar_seat_save = function (self, seatid, user_define_config)
            --{{{
            if type(user_define_config) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            
            if type(seatid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR end 

            local cfg = self.AvatarSeat and self.AvatarSeat[seatid]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 

            if not self:avatar_seat_has(seatid) then 
                return ErrorCode.PRECHECK_AVATAR_SEAT_LOCKED 
            end

            local keys = self:avatar_seat_valid_keys()

            for k, v in pairs(user_define_config) do
                if keys[k] ~= type(v) then 
                    return ErrorCode.PRECHECK_ERROR, '用户自定义的配置里面有非法字段  ' .. tostring(k)
                end 
            end 

            if user_define_config.skin then 
                if type(user_define_config.skin) ~= 'table' then return ErrorCode.PRECHECK_ERROR, '用户自定义的配置里面,skin不是个table' end 
                for k, v in pairs(user_define_config.skin) do
                    if type(k) ~= 'string' or type(v) ~= 'table' then 

                        return ErrorCode.PRECHECK_ERROR, '用户定义的配置里面, skin的kv类型不对 k = ' .. tostring(k) .. ' v = '.. tostring(v)

                    end 
                    if type(v.AuthorUin) ~= 'number' or type(v.ModelID) ~= 'number' or type(v.Part) ~= 'number' then 
                        return ErrorCode.PRECHECK_TYPE_ERROR, '用户定义的avatar皮肤信息AuthorUin, Part, ModelID 必填'
                        
                    end 
                end 
            end 

            return ErrorCode.OK
            --}}}
        end,
        --}}}

        --avatar skin {{{
        avatar_skin_buy = function (self, author_uin, modelid, cfg)
            --{{{
            if type(author_uin) ~= 'number' or type(modelid) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, 'avatar皮肤的作者id或者ModelID不是个数字' end 
            if type(cfg) == 'table' then 
                if cfg.ModelID ~= modelid or cfg.Uin ~= author_uin then return ErrorCode.PRECHECK_ERROR, '配置的Uin和ModelID和参数里面的不一致' end 

                --时间???  --{{{
                local now = self.now
                if cfg.BeginTime and cfg.BeginTime ~= 0 then 
                    --时间开始了吗?
                    if now < cfg.BeginTime then 
                        return ErrorCode.PRECHECK_ERROR, '开始时间还没有到 cfg.BeginTime = ' .. tostring(cfg.BeginTime)
                    end 
                    
                end 

                if cfg.EndTime and cfg.EndTime ~= 0 then 
                    if now > cfg.EndTime then 

                        return ErrorCode.PRECHECK_ERROR, '已经过了结束时间了, cfg.EndTime = ' .. tostring(cfg.EndTime)
                        
                    end 
                end 
                --}}}

                --{{{ env
                local env = self.utils and self.utils.env or 0
                if cfg.CloseEnv and cfg.CloseEnv == env then 
                    return ErrorCode.PRECHECK_ERROR, '当前环境不开放, current env = ' .. tostring(env) .. ' cfg.CloseEnv = ' .. tostring(cfg.CloseEnv)
                end 
                --}}}

                --{{{ cost enough?
                local CostType = cfg.CostType
                if CostType and CostType > 0 then 
                    if CostType == 1 then 
                        -- 道具 + 迷你币 {{{
                        local ItemID = cfg.ItemID
                        if ItemID <= 0 then return ErrorCode.PRECHECK_ERROR, 'avatar皮肤, 皮肤的价格, 道具ID没有配置' end 

                        local num = self:item_num(ItemID)
                        if num < cfg.Num then 
                            local diff = cfg.Num - num
                            local minicoin = diff * cfg.ExchangeRate
                            if not self:minicoin_enough(minicoin) then 
                                return ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH, 'avatar皮肤, 道具不足,迷你币也不够'
                            else
                                --道具不够, 迷你币够
                            end 
                        else
                            --道具够了
                        end 
                        -- }}}
                    elseif CostType == 2 then
                        -- 迷你币 {{{
                        if not self:minicoin_enough(cfg.Num) then 
                            return ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH, 'avatar皮肤, 迷你币不够'
                        else
                            --迷你币够了
                        end 
                        -- }}}
                    elseif CostType == 3 then
                        -- 道具 {{{
                        if cfg.ItemID <= 0 then return ErrorCode.PRECHECK_ERROR, 'avatar皮肤, 皮肤的价格, 道具ID没有配置' end 
                        if not self:item_enough(cfg.ItemID) then 
                            return ErrorCode.PRECHECK_ITEM_NOT_ENOUGH, 'avatar皮肤, 道具不够'
                        else
                            --道具够了
                        end 
                        -- }}}
                    elseif CostType == 4 then
                        -- 迷你豆 {{{
                        if not self:minibean_enough(cfg.Num) then 
                            return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH, 'avatar皮肤, 迷你豆不足'
                        else
                            --豆子够了
                        end 
                        -- }}}
                    elseif CostType == 5 then
                        -- 道具 + 迷你豆 {{{
                        local ItemID = cfg.ItemID
                        if ItemID <= 0 then return ErrorCode.PRECHECK_ERROR, 'avatar皮肤, 皮肤的价格, 道具ID没有配置' end 

                        local num = self:item_num(ItemID)
                        if num < cfg.Num then 
                            local diff = cfg.Num - num
                            local minibean = diff * cfg.ExchangeRate
                            if not self:minibean_enough(minibean) then 
                                return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH, 'avatar皮肤, 道具不足,迷你豆也不够'
                            else
                                --道具不够, 迷你豆够
                            end 
                        else
                            --道具够了
                        end 
                        -- }}}
                    else
                    end 
                end 
                --}}}
            end 
            return ErrorCode.OK
            --}}}
        end,

        avatar_wish_add = function (self, id)
            --{{{
            if type(id) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR, ' id不是字串串' end 
            local a, b = id:match('(%d+)%.(%d+)')
            if not a or not b then return ErrorCode.PRECHECK_TYPE_ERROR, ' id 不是 xxx.xxx格式的' end 

            --检查有没有 {{{
            local leveldb = self.leveldb
            local list = leveldb and leveldb.avatar and leveldb.avatar.wish or {}
            for i, v in ipairs (list) do 
                if v == id then return ErrorCode.PRECHECK_TYPE_ERROR, ' 已经有了' end 
            end 

            --}}}


            return ErrorCode.OK
            --}}}
        end,
        avatar_wish_rm = function (self, id)
            --{{{
            if type(id) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
            local a, b = id:match('(%d+)%.(%d+)')
            if not a or not b then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,

        --}}}
        --}}}


        -- developer {{{
        dev_item_buy = function (self, info)
            --{{{
            if type(info) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR, ' 购买信息必须是个table' end 

            -- check 买家信息 {{{
            if type(info.AuthorUin) == 'number' then info.AuthorUin = tostring(info.AuthorUin) end 
            if type(info.AuthorUin) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR, '内购信息中缺少地图作者Uin信息' end 
            -- }}}

            -- check 房主信息 {{{
            if type(info.HostUin) == 'nil' then info.HostUin = '0' end 
            if type(info.HostUin) == 'number' then info.HostUin = tostring(info.HostUin) end 
            if type(info.HostUin) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR, '内购信息中缺少房主Uin信息' end 
            -- }}}

            -- check 内购的地图信息 {{{
            if type(info.MapID) == 'number' then info.MapID = tostring(info.MapID) end 
            if type(info.MapID) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR, '内购信息缺少地图ID信息' end 
            -- }}}

            -- check item 信息 {{{
            if type(info.ItemID) ~= 'number' or info.ItemID == 0 then return ErrorCode.PRECHECK_TYPE_ERROR, '内购信息中缺少道具ID' end 
            if type(info.ItemNum) ~= 'number' or info.ItemNum <= 0 then return ErrorCode.PRECHECK_TYPE_ERROR, '内购信息中缺少道具数量' end 
            -- }}}


            return ErrorCode.OK
            --}}}
        end,

        dev_item_consume = function (self, info)
            --{{{
            return ErrorCode.OK
            --}}}
        end,
        -- }}}
    },

    -- helper {{{

    avatar_seat_valid_keys = function (self)
        --{{{
        return {
            name = 'string',
            scale = 'number',
            status = 'string',
            skin = 'table',
            ts = 'number',
            texture = 'string',
        }
        --}}}
    end,
    avatar_skin_valid_keys = function (self)
        --{{{
        return {
            seq = 'string',
            Uin = 'number',
            AuthorUin = 'number',
            ModelID = 'number',
            Part = 'number',
            ExpireTime = 'number',
            Data = 'table',
            CreateTime = 'number',
            ModifyTime = 'number',
            Tag = 'number',
            
        }
        --}}}
    end,

    get_pkg_list = function (self)
        --{{{
        local account_def = self.account_def
        local ApiGroupDef = account_def.ApiGroupDef
        local ApiDef = account_def.ApiDef
        local DefCache = self.DefCache

        if not ApiGroupDef then return {} end 
        if not ApiDef then return {} end 
        if not DefCache then return end 

        DefCache.ApiIDListByGroupID = DefCache.ListByGroupID or delegate(function ()
            --{{{
            local t = {}
            for k, v in pairs(ApiGroupDef) do
                if type(v) == 'table' then 
                    t[v.GroupID] = t[v.GroupID] or {}
                    table.insert(t[v.GroupID], v.ApiID)
                end
            end 
            return t
            --}}}
        end )
        DefCache.ApiID2GroupID = DefCache.ApiID2GroupID or delegate(function ()
            --{{{
            local t = {}
            for k, v in pairs(ApiGroupDef) do
                if type(v) == 'table' then 
                    t[v.ApiID] = v.GroupID
                end 
            end 
            return t
            --}}}
        end )


        local Account = self.Account
        local apiid = Account.ApiID
        local pkg = ApiDef[apiid] and ApiDef[apiid].Package
        local GroupID = DefCache.ApiID2GroupID[apiid]
        local ApiIDList = GroupID and DefCache.ApiIDListByGroupID[GroupID]
        if not ApiIDList then 
            return pkg and pkg ~= '' and {pkg} or {}
        end 

        local l = {}
        --{{{
        local t = {}
        for i, v in ipairs (ApiIDList) do 
            local def = ApiDef[v]
            local pkg = def and def.Package
            if pkg and pkg ~= '' then 
                t[pkg] = 'ok'
            end 
        end 
        for k, v in pairs(t) do
            table.insert(l, k)
        end 
        table.sort(l, function (a, b)
            --{{{
            if a == pkg then return true end 
            if b == pkg then return false end 
            return a < b
            --}}}
        end )
        --}}}
        return l
        --}}}
    end,
    logput = function (self, key, value)
    end,
    isFreeze = function (self)
        --{{{
        local Account = self.Account
        local now = self.now
        local FreezeStartTime = Account.FreezeStartTime or 0
        local FreezeEndTime = Account.FreezeEndTime or 0
        if FreezeStartTime >= 0 and FreezeEndTime > 0 then return now >= FreezeStartTime and now <= FreezeEndTime end 
        return false
        --}}}
    end,
    resetdata = function (self, data)
        --{{{
        --客户端不用做任何事
        --服务端把c的数据结构memset
        --}}}
    end,
    tick = function (self, ts)
        --{{{
        self.today:tick(ts)
        self.week:tick(ts)
        self.timedata:tick(ts)
        --}}}
    end,
    -- time {{{
    IsSameWeek = function (self, t1, t2)
        --{{{
        return self.utils.IsSameWeek(t1, t2)
        --}}}
    end,
    IsSameDay = function (self, t1, t2)
        --{{{
        return self.utils.IsSameDay(t1, t2)
        --}}}
    end,
    -- }}}
    -- others {{{
    merge = function (self, tbl)
        assert(false) --本类应该由子类实现
    end,
    fill = function (self, a, b)
        assert(false) --本类应该由子类实现
    end,

    tostring = function (self, value)
        --{{{
        if type(value) == 'string' then 
            return value
        elseif type(value) == 'string' then
            return tostring(value)
        end 
        --}}}
    end,
    debug = function (self,...)
        print(...)
    end,
    error = function (self, ...)
        print('ERROR: ', ...)
    end,
    foreach = function (self, array, count, func)
        --{{{
        if type(array) == 'cdata' then 
            for i = 0, count - 1 do
                func(array[i])
            end 
        else
            for i = 1, count do
                func(array[i]) 
            end 
        end 
        --}}}
    end,
    randomseed = function (self, seed)
        assert(false)
    end,
    random = function (self, min, max)
        assert(false)
    end,
    ctxput = function (self, key, value)
    end,
    ctxpop = function (self, key)
    end,

    ctxget = function (self, key)
    end,
    ctxclear = function (self, key)
    end,
    ctxset = function (self, key, value)
    end,

    -- }}}

    version_info = function (self)
        --{{{
        local version = self.version
        local info = {}
        for i, v in ipairs (versionkeys) do info[i] = version and version[v] or 0 end 
        return info
        --}}}
    end,

    --account 操作 {{{
    --道具解锁标记位 {{{
    flagpos_check = function (self, flagpos)
        --{{{
        if flagpos == 0 then return true end 
        local istable = self.istable
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local bit = self.bit --bit位操作

        local ItemUnlock = BillDataSvr.ItemUnlock
        local FlagIntNum = ItemUnlock.FlagIntNum
        local FlagInt = ItemUnlock.FlagInt --一个长度为32的int , 32*32总共可以标记1024个东东

        if FlagIntNum == 0 then return false end 
        if not FlagInt then return false end 

        --超过限制了

        --先定位到那个int值
        local index = math.floor(flagpos/ 32) + (istable and 1 or 0)

        if istable then 
            -- lua 数组从1开始
            if index > FlagIntNum then return false end 
        else
            -- ffi c的数组从0开始, 最大位size-1
            if index >= FlagIntNum then return false end 
        end 

        --在定位到那个bit位
        local bitposition = flagpos % 32

        if bit.band(FlagInt[index], bit.lshift(1, bitposition)) ~= 0 then return true end 

        return false
        --}}}
    end,
    flagpos_set = function (self, flagpos)
        --{{{
        if flagpos == 0 then return end 
        local istable = self.istable
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local bit = self.bit --bit位操作

        local ItemUnlock = BillDataSvr.ItemUnlock
        local FlagIntNum = ItemUnlock.FlagIntNum
        local FlagInt = ItemUnlock.FlagInt --一个长度为32的int , 32*32总共可以标记1024个东东

        if not FlagInt then 
            FlagInt = {}
            ItemUnlock.FlagInt = FlagInt
        end 

        --超过限制了

        -- 如果位置靠后的话, 修改FlagIntNum {{{
        local index = math.floor(flagpos/ 32) + (istable and 1 or 0)

        if istable then 
            if index > FlagIntNum then 
                FlagIntNum = index
            end 
            for i = 1, index do FlagInt[i] = FlagInt[i] or 0 end 
        else
            if index >= FlagIntNum then 
                FlagIntNum = index + 1
            end 
        end 
        -- }}}

        --在定位到那个bit位
        local bitposition = flagpos % 32

        self:merge({
            Account = {
                BillDataSvr = {
                    ItemUnlock = {
                        FlagIntNum = FlagIntNum,
                        FlagInt = {
                            [(istable and index) or (index + 1)] = bit.bor(FlagInt[index], bit.lshift(1, bitposition)),
                        }
                    },
                },
            },
        })

        return ErrorCode.OK
        --}}}
    end,

    awardflag_check = function (self, groupid)
        --{{{
        if groupid == 0 then return true end 
        local istable = self.istable
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local bit = self.bit --bit位操作

        local ItemUnlock = BillDataSvr.ItemUnlock
        local AwardFlagIntNum = ItemUnlock.AwardFlagIntNum
        local AwardFlagInt = ItemUnlock.AwardFlagInt --一个长度为32的int , 32*32总共可以标记1024个东东

        if AwardFlagIntNum == 0 then return false end 
        if not AwardFlagInt then return false end 

        --超过限制了

        --先定位到那个int值
        local index = math.floor(groupid/ 32) + (istable and 1 or 0)

        if istable then 
            -- lua 数组从1开始
            if index > AwardFlagIntNum then return false end 
        else
            -- ffi c的数组从0开始, 最大位size-1
            if index >= AwardFlagIntNum then return false end 
        end 

        --在定位到那个bit位
        local bitposition = groupid % 32

        if bit.band(AwardFlagInt[index], bit.lshift(1, bitposition)) ~= 0 then return true end 

        return false
        --}}}
    end,
    awardflag_set = function (self, groupid)
        --{{{
        if groupid == 0 then return end 
        local istable = self.istable
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local bit = self.bit --bit位操作

        local ItemUnlock = BillDataSvr.ItemUnlock
        local AwardFlagIntNum = ItemUnlock.AwardFlagIntNum
        local AwardFlagInt = ItemUnlock.AwardFlagInt --一个长度为32的int , 32*32总共可以标记1024个东东

        if not AwardFlagInt then 
            AwardFlagInt = {}
            ItemUnlock.AwardFlagInt = AwardFlagInt
        end 

        --超过限制了

        -- 如果位置靠后的话, 修改AwardFlagIntNum {{{
        local index = math.floor(groupid/ 32) + (istable and 1 or 0)

        if istable then 
            if index > AwardFlagIntNum then 
                AwardFlagIntNum = index
            end 
            for i = 1, index do AwardFlagInt[i] = AwardFlagInt[i] or 0 end 
        else
            if index >= AwardFlagIntNum then 
                AwardFlagIntNum = index + 1
            end 
        end 
        -- }}}

        --在定位到那个bit位
        local bitposition = groupid % 32

        self:merge({
            Account = {
                BillDataSvr = {
                    ItemUnlock = {
                        AwardFlagIntNum = AwardFlagIntNum,
                        AwardFlagInt = {
                            [(istable and index) or (index + 1)] = bit.bor(AwardFlagInt[index], bit.lshift(1, bitposition)),
                        }
                    },
                },
            },
        })

        return ErrorCode.OK
        --}}}
    end,

    --}}}

    -- item操作 {{{
    -- item 够不够, 扣掉 itemnum还剩几个
    item_enough = function (self, itemid, itemnum)
        -- 有没有足够的东东? {{{
        if itemnum <= 0 then return true end 
        local const = self.const

        if itemid == const.ITEM_ID_MINI_BEAN then return self:minibean_enough(itemnum) end 

        if itemid == const.ITEM_ID_TREE_EXP then return self:chestexp_enough(itemnum) end 

        if itemid == const.ITEM_ID_MINI_COIN then return self:minicoin_enough(itemnum) end 


        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local ItemInfoNum = BillDataSvr.ItemInfoNum
        local ItemInfo = BillDataSvr.ItemInfo

        local money_num = 0 
        --{{{
        local leveldb = self.leveldb
        if leveldb and leveldb.ItemInfo then 
            for i, v in ipairs (leveldb.ItemInfo) do 
                if v.ItemID == itemid then 
                    money_num = v.Num
                    break
                end 
            end 
        end
        --}}}

        if money_num >= itemnum then return true end 

        --因为前端是table, server端是c数据接口, c数据结构数组从0开始, table从1开始
        local istable = self.istable
        for i = (istable and 1 or 0), (istable and ItemInfoNum or (ItemInfoNum - 1)) do
            local Item = ItemInfo[i]
            if Item.ItemID == itemid then 
                if Item.Num + money_num >= itemnum then return true end 
            end 
        end 
        return false
        -- }}}
    end,
    item_num = function (self, itemid)
        -- 有没有足够的东东? {{{
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local ItemInfoNum = BillDataSvr.ItemInfoNum
        local ItemInfo = BillDataSvr.ItemInfo

        local money_num = 0 
        --{{{
        local leveldb = self.leveldb
        if leveldb and leveldb.ItemInfo then 
            for i, v in ipairs (leveldb.ItemInfo) do 
                if v.ItemID == itemid then 
                    money_num = v.Num
                    break
                end 
            end 
        end
        --}}}


        --因为前端是table, server端是c数据接口, c数据结构数组从0开始, table从1开始
        local istable = self.istable
        for i = (istable and 1 or 0), (istable and ItemInfoNum or (ItemInfoNum - 1)) do
            local Item = ItemInfo[i]
            if Item.ItemID == itemid then 
                return Item.Num + money_num
            end 
        end 
        return 0 + money_num
        -- }}}
    end,
    item_gen = function (self, itemid, itemnum)
        --{{{
        itemnum = itemnum or 1
        local list = {}

        local ItemUseSkinDef = self.ItemUseSkinDef
        if ItemUseSkinDef[itemid] then return list end --是个皮肤道具, 不用roll

        for itemidx = 1, itemnum do

            --{{{

            local account_def = self.account_def
            local ItemUseDef = account_def.ItemUseDef
            local cfg = ItemUseDef and ItemUseDef[itemid]
            local GenItem = cfg.GenItem
            if cfg.GenType == 1 then 
                -- all
                -- {{{
                for i, o in ipairs (GenItem) do 
                    local id = o.GenItemID
                    if type(id) == 'number' and id > 0 then 
                        local min = o.MinNum
                        local rand = o.RandNum
                        table.insert(list, {id, (min + (rand == 0 and 0 or self:random(0, rand))) * 1})
                    end 
                end 
                -- }}}
            else
                -- random one
                -- {{{ 按照概率随机一个

                local total = 0
                for i, o in ipairs (GenItem) do 
                    if type(o.GenItemID) == 'number' and o.GenItemID > 0 then 
                        total = total + ((type(o.Odds) == 'number' and o.Odds) or 1)
                        --print(i, total, o.Odds)
                    end 
                end 
                local rato = math.ceil(total / 10000)
                if rato <= 0 then rato = 1 end 
                local random = self:random(1, total/rato) * rato
                --print(' total = ', total, 'random = ', random)
                local num = 0
                for i, o in ipairs (GenItem) do 
                    if type(o.GenItemID) == 'number' and o.GenItemID > 0 then 
                        --print('roll : ', i, total, o.Odds, ' GenItemID', o.GenItemID, 'num = ', num)
                        num = num + ((type(o.Odds) == 'number' and o.Odds) or 1)
                        if num >= random then 
                            --命中
                            local id = o.GenItemID
                            local min = o.MinNum
                            local rand = o.RandNum

                            table.insert(list, { id, (min + (rand == 0 and 0 or self:random(0, rand))) * 1 })
                            break
                        end 
                    end
                end 
                -- }}}
                --[[{{{
                local theone = self:random(1, GenItemIDNum)
                local o = GenItem[theone]
                local id = o.GenItemID
                local min = o.MinNum
                local rand = o.RandNum
                list[1] = {id, (min + (rand == 0 and 0 or self:random(0, rand))) * itemnum}
                --}}}]]
            end 
            --}}}

        end 

        --去重
        local m = {}
        for i, v in ipairs (list) do 
            m[v[1]] = (m[v[1]] or 0) + v[2]
        end 
        local ret = {}

        for k, v in pairs(m) do table.insert(ret, {k, v}) end 

        return ret
        --}}}
    end,
    item_rm = function (self, itemid, itemnum)
        --  {{{
        if itemnum <= 0 then return end 
        local const = self.const

        --添加的东东是迷你豆
        if itemid == const.ITEM_ID_MINI_BEAN then return self:minibean_rm(itemnum) end 

        --添加的东东是 宝箱的经验数
        if itemid == const.ITEM_ID_TREE_EXP then return self:chestexp_rm(itemnum) end 

        if itemid == const.ITEM_ID_MINI_COIN then return self:minicoin_rm(itemnum) end 


        --先扣除充值获得的money {{{
        local leveldb = self.leveldb
        local money_num = 0
        if leveldb and leveldb.ItemInfo then 
            for i, v in ipairs (leveldb.ItemInfo) do 
                if v.ItemID == itemid then 
                    if v.Num >= itemnum then 
                        self:merge({
                            leveldb = {
                                ItemInfo = {
                                    [i] = {
                                        ItemID = itemid,
                                        Num = (v.Num - itemnum),
                                    }
                                },
                            },
                        })
                        money_num = itemnum
                    else
                        self:merge({
                            leveldb = {
                                ItemInfo = {
                                    [i] = {
                                        ItemID = itemid,
                                        Num = 0,
                                    },
                                },
                            },
                        })
                        money_num = v.Num
                    end 
                    break
                end 
            end 
        end 
        --}}}

        local itemnum_not_money = itemnum - money_num

        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local ItemInfoNum = BillDataSvr.ItemInfoNum
        local ItemInfo = BillDataSvr.ItemInfo

        --因为前端是table, server端是c数据接口, c数据结构数组从0开始, table从1开始
        local istable = self.istable
        for i = (istable and 1 or 0), (istable and ItemInfoNum or (ItemInfoNum - 1)) do
            local Item = ItemInfo[i]
            if Item.ItemID == itemid then 
                if Item.Num - itemnum <= 0 then 
                    --需要改变ItemInfoNum {{{
                    --如果是luatable, 直接table.remove就ok , cdata麻烦些
                    if istable then 
                        self:merge({
                            Account = {
                                BillDataSvr = {
                                    ItemInfoNum = ItemInfoNum - 1,
                                    ItemInfo = {}, --just for oplog
                                },
                            },
                        })
                        table.remove(ItemInfo, i)
                    else
                        self:merge({
                            Account = {
                                BillDataSvr = {
                                    ItemInfoNum = ItemInfoNum - 1,
                                    ItemInfo = {}, -- just for oplog
                                },
                            },
                        })
                        for j = i, ItemInfoNum - 2 do
                            local a = ItemInfo[j]
                            local b = ItemInfo[j + 1]
                            self:fill(a, b)
                        end 
                        self:resetdata(ItemInfo[ItemInfoNum - 1])
                    end 
                    --}}}
                else
                    --不改变ItemInfoNum {{{
                    self:merge({
                        Account = {
                            BillDataSvr = {
                                ItemInfo = {
                                    [(istable and i) or (i + 1)] = {
                                        Num = Item.Num - itemnum_not_money,
                                        ItemID = itemid,
                                    }
                                }
                            },
                        },
                    })
                    --}}}
                end
                break
            end 
        end 
        return ErrorCode.OK
        -- }}}
    end,
    item_add = function (self, itemid, itemnum, money_num)
        --{{{
        if itemid == 10003 then return ErrorCode.OK end 
        if itemnum <= 0 then return ErrorCode.FAILED end 

        local ItemUseSkinDef = self.ItemUseSkinDef
        local item_use_skin_def = ItemUseSkinDef[itemid]
        local Tag = item_use_skin_def and item_use_skin_def.Tag
        if Tag and Tag == 4 then return ErrorCode.OK end  -- do nothing
        

        money_num = money_num or 0
        local const = self.const
        --添加的东东是迷你豆
        if itemid == const.ITEM_ID_MINI_BEAN then return self:minibean_add(itemnum) end 

        --添加的东东是 宝箱的经验数
        if itemid == const.ITEM_ID_TREE_EXP then return self:chestexp_add(itemnum) end 

        if itemid == const.ITEM_ID_MINI_COIN then return self:minicoin_add(itemnum) end 


        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local ItemInfoNum = BillDataSvr.ItemInfoNum
        local ItemInfo = BillDataSvr.ItemInfo

        local MAX_ITEM_INFO_NUM = const.MAX_ITEM_INFO_NUM

        local itemnum_not_money = itemnum - money_num

        if money_num > 0 then 
            --{{{
            local leveldb = self.leveldb
            local found_money = false
            for i, v in ipairs (leveldb.ItemInfo or {}) do 
                if v.ItemID == itemid then 
                    self:merge({
                        leveldb = {
                            ItemInfo = {
                                [i] = {
                                    Num = (v.Num or 0) + money_num,
                                    ItemID = itemid,
                                },
                            }
                        },
                    })
                    found_money = true
                    break
                end 
            end 
            if not found_money then 
                local size = table.getn(leveldb.ItemInfo or {})
                self:merge({
                    leveldb = {
                        ItemInfo = {
                            [size + 1] = {
                                Num = money_num,
                                ItemID = itemid,
                            }
                        },
                    },
                })
            end 
            --}}}
        end 

        local found = false 
        --找到了 {{{
        local istable = self.istable
        for i = (istable and 1 or 0), (istable and ItemInfoNum or (ItemInfoNum - 1)) do
            local Item = ItemInfo[i]
            if Item.ItemID == itemid then 
                found = true
                self:merge({
                    Account = {
                        BillDataSvr = {
                            ItemInfo = {
                                [(istable and i) or (i + 1)] = {
                                    Num = Item.Num + itemnum_not_money,
                                    ItemID = itemid,
                                }
                            },
                        },
                    }
                })
                break
            end
        end
        --}}}
        if not found then 
            --{{{
            --没找到, 新添加一条记录
            if ItemInfoNum >= MAX_ITEM_INFO_NUM then 
                self:ctxput('item.full', {itemid, itemnum, money_num}) -- 超过背包的最大值, 放不下的东西
                --return ErrorCode.OUTER_INTERFACE_ACCOUNT_ITEMINFO_NUM_MAX
                return ErrorCode.OK, 'full'--超过背包最大格子的数据会进邮件系统, 所以, 还是返回成功吧
            else
                --如果是服务端, 那么新加这条记录要先把数据重置了
                if not self.istable then self:resetdata(ItemInfo[ItemInfoNum]) end 
                self:merge({
                    Account = {
                        BillDataSvr = {
                            ItemInfoNum = ItemInfoNum + 1,
                            ItemInfo = {
                                [ItemInfoNum + 1] =  {
                                    ItemID = itemid,
                                    Num = itemnum_not_money,
                                }
                            }
                        }
                    }
                })
            end 
            --}}}
        end 
        return ErrorCode.OK
        --}}}
    end,
    item_can_add = function (self, itemid)
        --{{{ 背包的位置还够不够
        local const = self.const
        --添加的东东是迷你豆
        if itemid == const.ITEM_ID_MINI_BEAN then return true end 

        --添加的东东是 宝箱的经验数
        if itemid == const.ITEM_ID_TREE_EXP then return true end 

        if itemid == const.ITEM_ID_MINI_COIN then return true end 

        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local ItemInfoNum = BillDataSvr.ItemInfoNum
        local ItemInfo = BillDataSvr.ItemInfo

        local MAX_ITEM_INFO_NUM = const.MAX_ITEM_INFO_NUM

        --找到了 {{{
        local istable = self.istable
        for i = (istable and 1 or 0), (istable and ItemInfoNum or (ItemInfoNum - 1)) do
            local Item = ItemInfo[i]
            if Item.ItemID == itemid then 
                return true
            end
        end
        --}}}
        --{{{
        --没找到, 有没有位置放一条新记录
        if ItemInfoNum >= MAX_ITEM_INFO_NUM then return false end 
        --}}}
        return true
        --}}}
    end,
    itemlist_can_add = function (self, list)
        --{{{ 背包够不够位置放下这些东西
        local n = #list
        local ItemUseSkinDef = self.ItemUseSkinDef
        if n > 0 then 
            local const = self.const
            local Account = self.Account
            local BillDataSvr = Account.BillDataSvr
            local ItemInfoNum = BillDataSvr.ItemInfoNum
            local ItemInfo = BillDataSvr.ItemInfo

            local m = {}
            --{{{
            local istable = self.istable
            for i = (istable and 1 or 0), (istable and ItemInfoNum or (ItemInfoNum - 1)) do
                local Item = ItemInfo[i]
                m[Item.ItemID] = true
            end
            --}}}

            --把不占格子的去掉
            --{{{
            for i = n, 1, -1 do
                local v = list[i]
                local itemid = (type(v) == 'number' and v) or (type(v.ItemID) == 'number' and v.ItemID) or nil
                if not itemid or m[itemid] or itemid == 10003 then n = n - 1 end 
                -- avatar 皮肤??? 
                local item_use_skin_def = ItemUseSkinDef[itemid]
                local Tag = item_use_skin_def and item_use_skin_def.Tag
                if Tag and Tag == 4 then n = n - 1 end  -- do nothing
            end 
            --}}}

            local MAX_ITEM_INFO_NUM = const.MAX_ITEM_INFO_NUM
            if n + ItemInfoNum > MAX_ITEM_INFO_NUM then 
                --格子不够了
                return false
            end 
        end 
        return true
        --}}}
    end,
    is_iteminfo_full = function (self)
        --{{{
        local const = self.const
        local MAX_ITEM_INFO_NUM = const.MAX_ITEM_INFO_NUM
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local ItemInfoNum = BillDataSvr.ItemInfoNum
        return ItemInfoNum >= MAX_ITEM_INFO_NUM
        --}}}
    end,
    -- }}}

    --坐骑操作{{{
    rider_add = function (self, riderid, lv)
        --{{{
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local UnlockRiderInfoNum = BillDataSvr.UnlockRiderInfoNum
        self:merge({
            Account = {
                BillDataSvr = {
                    UnlockRiderInfoNum = UnlockRiderInfoNum + 1,
                    UnlockRiderInfo = {
                        [UnlockRiderInfoNum + 1] = {
                            RiderID = riderid,
                            RiderLevel = lv or 1
                        }
                    }
                },
            },
        })
        --}}}
    end,
    rider_levelup = function (self, riderid)
        --{{{
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local UnlockRiderInfoNum = BillDataSvr.UnlockRiderInfoNum
        local UnlockRiderInfo = BillDataSvr.UnlockRiderInfo 
        local istable = self.istable
        for i = (istable and 1 or 0), (istable and UnlockRiderInfoNum or (UnlockRiderInfoNum - 1)) do
            if UnlockRiderInfo[i] and UnlockRiderInfo[i].RiderID == riderid then 
                self:merge({
                    Account = {
                        BillDataSvr = {
                            UnlockRiderInfo = {
                                [(istable and i) or (i + 1)] = {
                                    RiderID = riderid,
                                    RiderLevel = (UnlockRiderInfo[i].RiderLevel + 1),
                                }
                            },
                        },
                    },
                })
            end
        end
        --}}}
    end,
    rider_has = function (self, riderid)
        --{{{
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local UnlockRiderInfoNum = BillDataSvr.UnlockRiderInfoNum
        local UnlockRiderInfo = BillDataSvr.UnlockRiderInfo 
        local istable = self.istable
        for i = (istable and 1 or 0), (istable and UnlockRiderInfoNum or (UnlockRiderInfoNum - 1)) do
            if UnlockRiderInfo[i] and UnlockRiderInfo[i].RiderID == riderid then 
                return true, UnlockRiderInfo[i].RiderLevel
            end
        end
        return false, 0
        --}}}
    end,
    rider_has_with_fullid = function (self, fullid)
        --{{{
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local UnlockRiderInfoNum = BillDataSvr.UnlockRiderInfoNum
        local UnlockRiderInfo = BillDataSvr.UnlockRiderInfo 
        local istable = self.istable
        for i = (istable and 1 or 0), (istable and UnlockRiderInfoNum or (UnlockRiderInfoNum - 1)) do
            if UnlockRiderInfo[i] and UnlockRiderInfo[i].RiderID + UnlockRiderInfo[i].RiderLevel == fullid then 
                return true
            end
        end
        return false
        --}}}
    end,

    rider_rm = function (self, riderid)
        --{{{
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local UnlockRiderInfoNum = BillDataSvr.UnlockRiderInfoNum
        local UnlockRiderInfo = BillDataSvr.UnlockRiderInfo 
        local istable = self.istable
        for i = (istable and 1 or 0), (istable and UnlockRiderInfoNum or (UnlockRiderInfoNum - 1)) do
            if UnlockRiderInfo[i] and UnlockRiderInfo[i].RiderID == riderid then 
                --{{{
                if istable then 
                    self:merge({
                        Account = {
                            BillDataSvr = {
                                UnlockRiderInfoNum = UnlockRiderInfoNum - 1,
                            },
                        },
                    })
                    table.remove(UnlockRiderInfo, i)
                else
                    self:merge({
                        Account = {
                            BillDataSvr = {
                                UnlockRiderInfoNum = UnlockRiderInfoNum - 1,
                            },
                        },
                    })
                    for j = i, UnlockRiderInfoNum - 2 do
                        local a = UnlockRiderInfo[j]
                        local b = UnlockRiderInfo[j + 1]
                        self:fill(a, b)
                    end
                    self:resetdata(UnlockRiderInfo[UnlockRiderInfoNum - 1])
                end 
                --}}}
            end
        end
        return ErrorCode.OK
        --}}}
    end,
    --}}}

    --皮肤{{{
    skin_has = function (self, skinid)
        local Account = self.Account
        --检查是不是已经过购买了这个皮肤 {{{
        local BillDataSvr = Account.BillDataSvr
        local RoleSkinNum = BillDataSvr.RoleSkinNum
        local RoleSkinInfo = BillDataSvr.RoleSkinInfo
        local istable = self.istable
        local now = self.now
        for i = (istable and 1 or 0), (istable and RoleSkinNum or (RoleSkinNum - 1)) do
            if RoleSkinInfo[i].SkinID == skinid then 
                local ExpireTime = RoleSkinInfo[i].ExpireTime
                if ExpireTime == -1 then 
                    --永久的
                    --以及买过了,而且是永久的, 不用再花钱了{{{
                    return true, -1, (istable and i or i + 1)
                    --}}}
                else
                    -- 如果过期时间还没有到
                    if ExpireTime > now then return true, ExpireTime, (istable and i or i + 1) end 
                end 
            end 
        end 
        return false, 0, 0
        --}}}
    end,
    skin_add = function (self, skinid, ExpireTimeType)
        --{{{
        --添加皮肤
        --原来就有, 修改数据 {{{
        local now = self.now
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local RoleSkinNum = BillDataSvr.RoleSkinNum
        local RoleSkinInfo = BillDataSvr.RoleSkinInfo
        local ok = false
        local istable = self.istable

        local ExpireTime = -1

        if ExpireTimeType == 1 then 
            ExpireTime = 7 * 24 * 3600 --7天
        elseif ExpireTimeType == 2 then
            ExpireTime = 30 * 24 * 3600 --30天
        elseif ExpireTimeType == 4 then
            ExpireTime = 1 * 24 * 3600  -- 1天
        else
            ExpireTime = -1 -- -1表示永久
        end

        local already_has_this_skin, already_has_skin_expiretime, already_has_skin_position = self:skin_has(skinid)
        if already_has_this_skin and already_has_skin_expiretime then 
            if already_has_skin_expiretime == -1 then 
                --已经有了,并且是永久的
                return ErrorCode.OK
            end 
            if ExpireTime ~= -1 then 
                if '时间叠加' then 
                    --{{{
                    self:merge({
                        Account = {
                            BillDataSvr = {
                                RoleSkinInfo = {
                                    [already_has_skin_position] = {
                                        ExpireTime = already_has_skin_expiretime + ExpireTime,
                                        SkinID = skinid,
                                    },
                                },
                            },
                        },
                    })
                    return ErrorCode.OK
                    --}}}
                else
                    --{{{
                    --新添加的皮肤也不是永久的
                    --那么谁时间更长一点呢?
                    if already_has_skin_expiretime - now >= ExpireTime then 
                        --没有添加前, 剩余的时间更长
                        return ErrorCode.OK
                    else
                        --还是新加的皮肤时间长
                    end 
                    --}}}
                end 
            else
                --新添加的皮肤也是永久的
            end 
        end 

        for i = (istable and 1 or 0), (istable and RoleSkinNum or (RoleSkinNum - 1)) do
            --{{{
            if RoleSkinInfo[i].SkinID == skinid then 
                if ExpireTime ~= -1 then 
                    ExpireTime = (RoleSkinInfo[i].ExpireTime <= now and now or RoleSkinInfo[i].ExpireTime) + ExpireTime
                end 
                ok = true
                --修改数据只用merge方法才可以出发数据刷新
                self:merge({
                    Account = {
                        BillDataSvr = {
                            RoleSkinInfo = {
                                [istable and i or (i + 1)] = {
                                    ExpireTime = ExpireTime,
                                    SkinID = skinid,
                                },
                            },
                        },
                    },
                })
                self:ctxput('skin_add.log', { ExpireTime = ExpireTime, })
                --直接更改过期时间
                break
            end 
            --}}}
        end
        --}}}

        if not ok then 
            if ExpireTime ~= -1 then ExpireTime = ExpireTime + now end 
            --由于RoleSkinInfo就两个成员, SkinID和 ExpireTime, 并且下面的逻辑会改变这两个值. 所以在这里不做resetdata
            --原来没有, 新加数据 {{{
            self:merge({
                Account = {
                    BillDataSvr = {
                        RoleSkinNum = RoleSkinNum + 1,
                        RoleSkinInfo = {
                            [RoleSkinNum + 1] = {
                                SkinID = skinid,
                                ExpireTime = ExpireTime,
                            },
                        },
                    },
                },
            }) 
            self:ctxput('skin_add.log', { ExpireTime = ExpireTime, })
            --}}}
        end
        return ErrorCode.OK
        --}}}
    end, 
    --}}}

    --迷你币操作{{{
    minicoin_rm = function (self, num)
        --{{{
        if num < 0 then return ErrorCode.OK end 
        if not self:minicoin_enough(num) then return ErrorCode.PRECHECK_MINICOIN_NOT_ENOUGH end 
        local leveldb = self.leveldb

        local MiniCoin_From_Money = leveldb.MiniCoin or 0

        if MiniCoin_From_Money >= num then 
            self:merge({
                leveldb = {
                    MiniCoin = MiniCoin_From_Money - num
                },
                Account = {
                    MiniCoin = self.Account.MiniCoin,
                },
            })
        else
            self:merge({
                leveldb = {
                    MiniCoin = 0,
                },
                Account = {
                    MiniCoin = self.Account.MiniCoin - (num - MiniCoin_From_Money),
                },
            })
        end 

        return ErrorCode.OK
        --}}}
    end,
    minicoin_add = function (self, num, MiniCoin_From_Money)
        --{{{
        if num <= 0 then return ErrorCode.OK end 
        MiniCoin_From_Money = MiniCoin_From_Money or 0
        local leveldb = self.leveldb

        self:merge({
            Account = {
                MiniCoin = self.Account.MiniCoin + (num - MiniCoin_From_Money),
            },
            leveldb = {
                MiniCoin = (leveldb and leveldb.MiniCoin or 0) + MiniCoin_From_Money,
                MiniCoinTotal = (leveldb and leveldb.MiniCoinTotal or 0) + MiniCoin_From_Money,
            },
        })
        return ErrorCode.OK
        --}}}
    end,
    minicoin_enough = function (self, num)
        return (self.Account.MiniCoin + (self.leveldb.MiniCoin or 0)) >= num
    end,
    --}}}

    --迷你豆操作 {{{
    minibean_add = function (self, num, MiniBean_From_MiniCoin)
        --{{{
        if num <= 0 then return end 

        MiniBean_From_MiniCoin = MiniBean_From_MiniCoin or 0

        self:merge({
            Account = {
                MiniBean = self.Account.MiniBean + (num - MiniBean_From_MiniCoin)
            },
            leveldb = {
                MiniBean = (self.leveldb.MiniBean or 0) + MiniBean_From_MiniCoin
            },
        })
        return ErrorCode.OK
        --}}}
    end,
    minibean_rm = function (self, num)
        --{{{
        if num <= 0 then return end 
        if not self:minibean_enough(num) then return ErrorCode.PRECHECK_MINIBEAN_NOT_ENOUGH end 
        local leveldb = self.leveldb
        local MiniBean_From_MiniCoin = leveldb.MiniBean or 0
        if MiniBean_From_MiniCoin >= num then 
            self:merge({
                leveldb = {
                    MiniBean = MiniBean_From_MiniCoin - num
                },
                Account = {
                    MiniBean = self.Account.MiniBean,
                },
            })
        else
            self:merge({
                leveldb = {
                    MiniBean = 0,
                },
                Account = {
                    MiniBean = self.Account.MiniBean - (num - MiniBean_From_MiniCoin)
                },
            })
        end 
        return ErrorCode.OK
        --}}}
    end,
    minibean_enough = function (self, num)
        return self.Account.MiniBean + (self.leveldb.MiniBean or 0) >= num
    end,
    --}}}

    -- baseinfo {{{
    gen_key = function (self, newpasswd)
    end,
    -- }}}
    --}}}
    --chest {{{{
    -- chest exp {{{
    chestexp_rm = function (self, num)
        --{{{
        local Chest = self.Chest
        self:merge({
            Chest = {
                ChestTreeInfo = {
                    Exp = Chest.ChestTreeInfo.Exp - num
                },
            },
        })
        return ErrorCode.OK
        --}}}
    end,
    chestexp_add = function (self, num)
        --{{{
        local Chest = self.Chest
        self:merge({
            Chest = {
                ChestTreeInfo = {
                    Exp = Chest.ChestTreeInfo.Exp + num
                },
            },
        })
        return ErrorCode.OK
        --}}}
    end,
    chestexp_enough = function (self, num)
        --{{{
        local Chest = self.Chest
        return Chest.ChestTreeInfo.Exp >= num
        --}}}
    end,
    -- }}}

    random_chest_type = function (self)
        --{{{
        local online_def = self.online_def
        local ChestDef = online_def.ChestDef
        if not ChestDef.lot then 
            local lot = {}
            local total = 0
            for k, v in pairs(ChestDef) do
                total = total + v.Prob
                for i = 1, v.Prob do table.insert(lot, v.Type) end 
            end 
            lot.n = total
            ChestDef.lot = lot
        end 
        return ChestDef.lot[self:random(1, ChestDef.lot.n)]
        --}}}
    end,
    water2level = function (self, water)
        --{{{
        local online_def = self.online_def
        local WaterDef = online_def.WaterDef
        if not WaterDef.water2level then 
            local t = {}
            for i, v in ipairs (WaterDef) do 
                local from = v.Water
                local to = (WaterDef[i + 1] and WaterDef[i + 1].Water - 1) or 100
                for w = from, to do t[w] = v.Level end 
            end 
            WaterDef.water2level = t
        end 
        return WaterDef.water2level[water]

        --}}}
    end,
    exp2treelevel = function (self, exp)
        --{{{
        local online_def = self.online_def
        local ChestTreeDef = online_def.ChestTreeDef

        local lv = 1
        for i, def in ipairs (ChestTreeDef) do 
            if def.Exp > exp then 
                break
            end 
            lv = def.Level
        end 
        return lv
        --}}}
    end,
    getexpmax = function (self)
        --{{{
        local online_def = self.online_def
        local ChestTreeDef = online_def.ChestTreeDef
        if not ChestTreeDef.ExpMax then 
            local max = 0
            for i, v in ipairs (ChestTreeDef) do 
                if v.Exp > max then 
                    max = v.Exp
                end 
            end 
            ChestTreeDef.ExpMax = max
        end 
        return ChestTreeDef.ExpMax
        --}}}
    end,
    chest_init = function (self)
        --初始化Chest {{{
        local now = self.now
        local const = self.const
        local online_def = self.online_def
        local Level = 1
        local chesttreecfg = online_def.ChestTreeDef[Level]
        local GoldChestNum = chesttreecfg.GoldChestNum
        local NormalChestNum = chesttreecfg.NormalChestNum
        local ChestInfo = {}
        for i = 1, GoldChestNum do
            table.insert(ChestInfo, {
                Status = const.CHEST_STATUS_DONE,
                Type = const.CHEST_TYPE_GOLDEN,
                Time = 0,
            })
        end 
        for i = 1, NormalChestNum do
            table.insert(ChestInfo, {
                Status = const.CHEST_STATUS_INIT,
                Type = self:random_chest_type(),
                Time = 0,
            })
        end 

        local WaterDef = online_def.WaterDef
        --露水级别位最高级别
        local WaterLevel = WaterDef[#WaterDef].Level
        local leveldb = self.leveldb



        self:merge({
            Account = {
                MiniBean = self.Account.MiniBean + 200, --首次赠送200迷你豆
            },
            leveldb = {
                MiniBean = (leveldb and leveldb.MiniBean or 0),
            },
            Chest = {
                ChestTreeInfo = {
                    Level = 1,
                    Water = 100, --露水值位满值
                    Exp = 0,
                    WaterLevel = WaterLevel,
                    LastEffectWaterLevel = WaterLevel,
                    LastWaterTime = now,
                    ChestNum = GoldChestNum + NormalChestNum,
                    ChestInfo = ChestInfo,
                    IsLevelUp = 2,
                    AddLevel = 0,
                },
            },
        })
        --}}}
    end,

    --[[{{{
    <struct name="ChestGiftDef" primarykey="Type" desc="宝箱奖励定义表" version="37">
    <entry name="Type" type="int" desc="类型" bindmacrosgroup="CHEST_TYPE" />
    <entry name="RandClusterNum" type="int" desc="奖励集群数量" />
    <entry name="RandCluster" type="int" count="MAX_RAND_CLUSTER_NUM" desc="集群id组" refer="RandClusterNum" />
    </struct>	

    <struct name="RandClusterDef" primarykey="ClusterID"  desc="概率奖励集群" version="37">
    <entry name="ClusterID" type="int" desc="集群id" />
    <entry name="GroupNum" type="int" desc="随机组数量" />
    <entry name="Group" type="int" count="MAX_RAND_GROUP_NUM" desc="随机组id" refer="GroupNum"  />
    </struct>

    ChestGiftDef-> RandClusterDef -> RandGroupDef

    --}}}]]

    get_homeharvestupdef = function (self)
        --{{{
        local DefCache = self.DefCache
        if not DefCache then return end 
        if not DefCache.HomeHarvestUpDef then 
            local HomeHarvestUpDef = self.HomeHarvestUpDef
            if HomeHarvestUpDef then 
                for k, v in pairs(HomeHarvestUpDef) do
                    DefCache.HomeHarvestUpDef = v
                    break
                end 
            end 
        end 
        return DefCache.HomeHarvestUpDef
        --}}}
    end,
    --抽奖
    chest_lot = function (self, chesttype)
        --{{{
        local online_def = self.online_def
        local ChestGiftDef = online_def.ChestGiftDef
        local RandClusterDef = online_def.RandClusterDef
        local RandGroupDef = online_def.RandGroupDef

        local chest_gift_cfg = ChestGiftDef[chesttype]

        local list = {}

        for i, v in ipairs (chest_gift_cfg.RandCluster) do 
            local RandTimes = v.RandTimes
            --print('RandTimes = ', RandTimes)
            if v.ClusterID ~= 0 and RandTimes ~= 0 then 
                for j = 1, RandTimes do
                    --{{{
                    local rand_cluster_cfg = RandClusterDef[v.ClusterID]

                    if not rand_cluster_cfg.TotalProb then 
                        --{{{ 计算prob的总和, 仅需计算一次
                        local total = 0
                        for ii, GroupID in ipairs (rand_cluster_cfg.Group) do 
                            if GroupID ~= 0 then 
                                local rand_group_def = RandGroupDef[GroupID]
                                for iii, vvv in ipairs (rand_group_def.ProbItem) do 
                                    total = total + vvv.Prob
                                end 
                            end 
                        end 
                        rand_cluster_cfg.TotalProb = total
                        --}}}
                    end 
                    local TotalProb = rand_cluster_cfg.TotalProb
                    local random = self:random(1, TotalProb)

                    local item_def = nil
                    local num = 0 --{{{ 从里面命中一个东东
                    for ii, GroupID in ipairs (rand_cluster_cfg.Group) do 
                        if GroupID ~= 0 then 
                            local rand_group_def = RandGroupDef[GroupID]
                            for iii, vvv in ipairs (rand_group_def.ProbItem) do 
                                num = num + vvv.Prob
                                if num >= random then 
                                    --命中
                                    item_def = vvv
                                    break
                                end 
                            end 
                            if item_def then break end 
                        end 
                    end
                    --}}}


                    if item_def then 
                        --{{{
                        if item_def.RandAddNum > 0 then 
                            table.insert(list, {
                                ItemID = item_def.ItemID,
                                ItemNum = item_def.MinNum + self:random(0, item_def.RandAddNum),
                            })
                        else
                            table.insert(list, {
                                ItemID = item_def.ItemID,
                                ItemNum = item_def.MinNum,
                            })
                        end 
                        --}}}
                    else
                    end 
                    --}}}
                end 
            end 
        end 

        local HomeLevelLoveDef = self:get_homelevellovedef()
        if HomeLevelLoveDef then 
            --{{{
            local leveldb = self.leveldb
            local baoxiang = leveldb and leveldb.chest and leveldb.chest.baoxiang
            if baoxiang and baoxiang.id and baoxiang.status == 'weilingqu' then 
                local tick = HomeLevelLoveDef.chesttype2tick[chesttype] or 0
                local origin = baoxiang.tick or 0
                self:merge({
                    leveldb = {
                        chest = {
                            baoxiang = {
                                tick = (tick + origin)
                            },
                        },
                    },
                })

            end 
            --}}}
        end 
        local HomeHarvestUpDef = self:get_homeharvestupdef()
        local env = self.utils and self.utils.env
        local now = self.now
        --if HomeHarvestUpDef and HomeHarvestUpDef.Open == 1 and type(HomeHarvestUpDef.UpMultiple) == 'number' and ( env == 1 or (now >= HomeHarvestUpDef.StartTime and now <= HomeHarvestUpDef.EndTime)) then 
        if HomeHarvestUpDef and HomeHarvestUpDef.Open == 1 and type(HomeHarvestUpDef.UpMultiple) == 'number' and (now >= HomeHarvestUpDef.StartTime and now <= HomeHarvestUpDef.EndTime) then 
            for i, v in ipairs (list) do 
                v.ItemNum = v.ItemNum * HomeHarvestUpDef.UpMultiple
            end 
        end 
        return list
        --}}}
    end,


    -- chest update {{{
    chest_update_water = function (self)
        --{{{
        local now = self.now
        local Chest = self.Chest
        local ChestTreeInfo = Chest.ChestTreeInfo


        local LastWaterTime = ChestTreeInfo.LastWaterTime --上次浇水的时间
        local WaterLevel = ChestTreeInfo.WaterLevel --原来的露水值
        local Water = ChestTreeInfo.Water
        local iTime = now - LastWaterTime

        local dirty = false
        if iTime >= 600 then 
            dirty = true
            LastWaterTime = now 
        end 
        --减少露水值

        local reduce_num = math.floor(iTime/600)
        if reduce_num > 0 then 
            --{{{
            Water = Water - reduce_num
            if Water < 1 then Water = 1 end 
            dirty = true
            --}}}
        end 
        WaterLevel = self:water2level(Water) -- 新的露水值

        if WaterLevel ~= ChestTreeInfo.WaterLevel then  --新的露水值与以前的路数值不同了
            dirty = true
        end 

        if dirty then 
            self:merge({
                Chest = {
                    ChestTreeInfo = {
                        Water = Water,
                        WaterLevel = WaterLevel,
                        LastWaterTime = LastWaterTime,
                    }
                },
            })
        end 
        --}}}
    end,

    chest_update_tree = function (self)
        --{{{
        local const = self.const
        local now = self.now
        local Chest = self.Chest
        local ChestTreeInfo = Chest.ChestTreeInfo
        local Level = ChestTreeInfo.Level
        local Exp = ChestTreeInfo.Exp
        if Exp > self:getexpmax() then 
            --{{{
            Exp = self:getexpmax()
            self:merge({
                Chest = {
                    ChestTreeInfo = {
                        Exp = Exp
                    }
                },
            })
            --}}}
        end 

        local NewLevel = self:exp2treelevel(Exp)
        if NewLevel > Level then 
            --{{{
            self:merge({
                Chest = {
                    ChestTreeInfo = {
                        Level = NewLevel,
                        IsLevelUp = 1,
                        AddLevel = NewLevel - Level,
                    },
                },
            })
            --升级奖励
            local online_def = self.online_def
            local ChestTreeDef = online_def.ChestTreeDef
            for i = Level + 1, NewLevel do
                local cfg = ChestTreeDef[i]
                local RewardMiniBean = cfg.RewardMiniBean
                self:minibean_add(RewardMiniBean)
            end 
            -- ChestNum增加
            local ChestNum = ChestTreeInfo.ChestNum
            if ChestNum == 0 then 
                self:chest_init() 
                ChestNum = ChestTreeInfo.ChestNum
            end 

            local newcfg = ChestTreeDef[NewLevel]
            local NewChestNum = newcfg.GoldChestNum + newcfg.NormalChestNum

            if NewChestNum > ChestNum then 
                local ChestInfo = {}
                for i = ChestNum + 1, NewChestNum do
                    ChestInfo[i] = {
                        Time = 0,
                        Type = self:random_chest_type(),
                        Status = const.CHEST_STATUS_INIT,
                    }
                end 
                self:merge({
                    Chest = {
                        ChestTreeInfo = {
                            ChestNum = NewChestNum,
                            ChestInfo = ChestInfo,
                        },
                    },
                })
            end 



            --}}}
        else
            --{{{
            --IsLevelUp == 2 表示是新创建的
            if ChestTreeInfo.IsLevelUp == 1 then 
                self:merge({
                    Chest = {
                        ChestTreeInfo = {
                            IsLevelUp = 0,
                            AddLevel = 0,
                        },
                    },
                })
            end 
            --}}}
        end 
        --}}}
    end,

    --游商 {{{
    get_chest_traderdef = function (self)
        --{{{
        local HomeTraderDef = self.HomeTraderDef
        if not HomeTraderDef then return end 
        local DefCache = self.DefCache
        if not DefCache then return end 
        if not DefCache.HomeTraderDef then 
            local l = {}
            for k, v in pairs(HomeTraderDef) do
                if type(v) == 'table' then 
                    table.insert(l, v)
                end 
            end 
            table.sort(l, function (a, b) return a.ItemID < b.ItemID end )

            --每隔至少48小时出现一次, 每次出现的概率是100%, 如果没有出现, 每个1个小时尝试一次
            local env = self.utils and self.utils.env
            if env == 1 then 
                DefCache.HomeTraderDef = {
                    List = l,

                    RefreshTimeOut = 0, --游商物品刷新间隔.

                    TryTimeOut = 1 , --至少过多少时间后,再次出现.

                    ShowTimeOut = 170 , --每次出现, 存在一个小时

                    StuffNum = 14, --每次刷新出现的物品数量

                    OpenLevel = 5, -- 开启的等级

                    RandomRate = 100, --每次出现概率

                    ByItemID = HomeTraderDef,

                }
            else
                DefCache.HomeTraderDef = {
                    List = l,

                    RefreshTimeOut = 48*3600, --游商物品刷新间隔.

                    TryTimeOut = 1 * 3600, --至少过多少时间后,再次出现.

                    ShowTimeOut = 1 * 3600, --每次出现, 存在一个小时

                    StuffNum = 14, --每次刷新出现的物品数量

                    OpenLevel = 5, -- 开启的等级

                    RandomRate = 100, --每次出现概率

                    ByItemID = HomeTraderDef,

                }
            end 
        end 

        return DefCache.HomeTraderDef
        --}}}
    end,
    random_chest_trader_stuff = function (self)
        --{{{
        local HomeTraderDef = self:get_chest_traderdef()
        if not HomeTraderDef then return end 

        local StuffNum = HomeTraderDef.StuffNum
        local List = HomeTraderDef.List
        --从list里面roll出三种来

        ---2随机商品的时候，先查看玩家的商品解锁情况，根æ®解锁进度对权重做修正：权重=权重/（1-解锁进度）。                                                               
        --先计算解锁权重
        local odds_map = {} -- id -> 附加权重
        --{{{
        --解锁进度? 
        local account_def = self.account_def

        for i, v in ipairs (List) do 
            local tp = v and v.Type
            if tp then 
                if tp == 1 then 
                    --图鉴类型 {{{
                    local ItemUnlockDef = account_def.ItemUnlockDef
                    local unlock_cfg = ItemUnlockDef and v.ItemID and ItemUnlockDef[v.ItemID]
                    if unlock_cfg and unlock_cfg.FlagPos then 
                        --是不是已经解锁了?? 
                        if self:flagpos_check(unlock_cfg.FlagPos) then 
                            odds_map[v.ItemID] = 1
                        else
                            --还没有解锁
                            local already_has_num = self:item_num(v.ItemID)
                            local unlock_num = unlock_cfg.Num
                            self:debug('图鉴', v.ItemID, ' 已有', already_has_num, ' 解锁所需', unlock_num)
                            if already_has_num and unlock_num and already_has_num < unlock_num then 
                                odds_map[v.ItemID] = ( 1 / (1 - (already_has_num/unlock_num)))
                            else
                                odds_map[v.ItemID] = 1
                            end 
                        end 
                    end 
                    --}}}
                elseif tp == 2 then
                    --角色 {{{
                    local role_id = v.InvolvedID
                    local UnlockRoleCostDef = account_def.UnlockRoleCostDef


                    local unlock_role_cfg = delegate(function ()
                        --{{{ 计数当前角色升级对应的配置
                        local already_has, lv = self:role_has(role_id)
                        return role_id and lv and UnlockRoleCostDef[role_id] and UnlockRoleCostDef[role_id][lv + 1] or nil
                        --}}}
                    end )
                    if unlock_role_cfg then 
                        --{{{
                        local already_has_num = self:item_num(v.ItemID)
                        local unlock_num = unlock_role_cfg.Num
                        self:debug('角色 ', v.ItemID, ' 已有', already_has_num, ' 解锁所需', unlock_num)
                        if already_has_num and unlock_num and already_has_num < unlock_num then 
                            odds_map[v.ItemID] = ( 1 / (1 - (already_has_num/unlock_num)))
                        else
                            odds_map[v.ItemID] = 1
                        end
                        --}}}
                    else
                        odds_map[v.ItemID] = 1
                    end 

                    --}}}
                elseif tp == 3 then
                    --皮肤 {{{
                    local skin_id= v.InvolvedID
                    local SkinCostDef = account_def.SkinCostDef
                    local skin_cfg = skin_id and SkinCostDef and SkinCostDef[skin_id] and SkinCostDef[skin_id][3]
                    if skin_id then 
                        local already_has_this_skin, expiretime = self:skin_has(skin_id)
                        if already_has_this_skin and expiretime == -1 then 
                            odds_map[v.ItemID] = 1
                        else
                            local already_has_num = self:item_num(v.ItemID)
                            local unlock_num = skin_cfg.Num
                            self:debug('皮肤 ', v.ItemID, ' 已有', already_has_num, ' 解锁所需', unlock_num)
                            if already_has_num and unlock_num and already_has_num < unlock_num then 
                                odds_map[v.ItemID] = ( 1 / (1 - (already_has_num/unlock_num)))
                            else
                                odds_map[v.ItemID] = 1
                            end
                        end 
                    else
                        odds_map[v.ItemID] = 1
                    end 
                    --}}}
                elseif tp == 4 then
                    --坐骑 {{{
                    local rider_id = v.InvolvedID
                    local UnlockRiderCostDef = account_def.UnlockRiderCostDef

                    local unlock_rider_cfg = delegate(function ()
                        local already_has, lv = self:rider_has(rider_id)
                        return rider_id and lv and UnlockRiderCostDef[rider_id] and UnlockRiderCostDef[rider_id][lv + 1] or nil
                    end )
                    if unlock_rider_cfg then 
                        --{{{
                        local already_has_num = self:item_num(v.ItemID)
                        local unlock_num = unlock_rider_cfg.Num
                        self:debug('坐骑 ', v.ItemID, ' 已有', already_has_num, ' 解锁所需', unlock_num)
                        if already_has_num and unlock_num and already_has_num < unlock_num then 
                            odds_map[v.ItemID] = ( 1 / (1 - (already_has_num/unlock_num)))
                        else
                            odds_map[v.ItemID] = 1
                        end
                        --}}}
                    else
                        odds_map[v.ItemID] = 1
                    end 
                    --}}}
                else

                end 
            end 
        end 


        --}}}


        self:debug(' ===== 权重 : ', odds_map, ' TradeDefList ', List)
        local l = {}
        if StuffNum >= #List then 
            --{{{
            for i, v in ipairs (List) do 
                table.insert(l, v.ItemID)
            end 
            --}}}
        else
            --{{{
            local toroll = {}
            for i, v in ipairs (List) do table.insert(toroll, v) end 

            for i = 1, StuffNum do
                local total_odds = 0 --总权重
                for j, v in ipairs (toroll) do 
                    total_odds = total_odds + ((v.Odds or 0) * (odds_map[v.ItemID] or 1))
                end 
                local random = self:random(1, total_odds)
                self:debug(' ===== random ', random, ' total_odds ', total_odds)

                local num = 0
                for ii, vv in ipairs (toroll) do 
                    num = num + ((vv.Odds or 0) * (odds_map[vv.ItemID] or 1))
                    if num >= random then 
                        table.insert(l, vv.ItemID)
                        table.remove(toroll, ii)
                        self:debug(' ===== lot ', vv.ItemID)
                        break
                    end 
                end 
            end 
            --}}}
        end 
        return l
        --}}}
    end,

    get_chest_trader_info = function (self)
        --{{{
        local Chest = self.Chest
        local ChestTreeInfo = Chest.ChestTreeInfo
        local Level = ChestTreeInfo.Level
        local now = self.now

        local default = {ShowTime = 0, list = {}}

        --过期没有呀?? 

        local HomeTraderDef = self:get_chest_traderdef()
        if not HomeTraderDef then return default end 
        local OpenLevel = HomeTraderDef.OpenLevel or 5
        if Level < OpenLevel then return default end  --等级不够

        local leveldb = self.leveldb
        local trader = leveldb and leveldb.chest and leveldb.chest.trader or {}

        local ShowTime = trader.ShowTime or 0

        --if now - ShowTime >= HomeTraderDef.ShowTimeOut then ShowTime = 0 end 

        return {
            ShowTime = ShowTime or 0,
            istimeout = (now - ShowTime >= HomeTraderDef.ShowTimeOut),
            list = trader.list or {},
            history = delegate(function ()
                --{{{
                local h = trader.history or {} --购买记录
                local hh  = {}
                for k, v in pairs(h) do hh[tonumber(k)] = v end 
                return hh
                --}}}
            end ),
        }
        --}}}
    end,

    --刷新游商功能
    chest_update_trader = function (self)
        --{{{
        local Chest = self.Chest
        local ChestTreeInfo = Chest.ChestTreeInfo
        local Level = ChestTreeInfo.Level

        local HomeTraderDef = self:get_chest_traderdef()
        if not HomeTraderDef then return end 

        local OpenLevel = HomeTraderDef.OpenLevel or 5
        if Level < OpenLevel then return end  --等级不够

        local leveldb = self.leveldb
        local trader = leveldb and leveldb.chest and leveldb.chest.trader or {}

        local now = self.now

        -- 上次出现的时间
        local ShowTime = trader.ShowTime or 0

        --是不是正在show ?? 

        if now - ShowTime <= HomeTraderDef.ShowTimeOut then 
            self:debug('trader is showing')
            --正在show
        else
            --不在show了
            trader.list = nil
            trader.history = nil
            --那么时隔多久了呢? 
            if now - ShowTime >= HomeTraderDef.RefreshTimeOut then 
                self:debug('刷新时间到了, ', now - ShowTime, ' timeout ', HomeTraderDef.RefreshTimeOut)
                -- 很久了, 可以再尝试刷一次了??  {{{

                local TryTime = trader.TryTime or 0

                if now - TryTime >= HomeTraderDef.TryTimeOut then 
                    --时间够久了, 尝试刷新一次呗
                    local tryrandom = self:random(0, 100)
                    self:debug('tryrandom = ', tryrandom, ' RandomRate = ', HomeTraderDef.RandomRate )
                    if tryrandom <= HomeTraderDef.RandomRate then 
                        self:debug('命中了 rate', HomeTraderDef.RandomRate)
                        --命中了 {{{
                        local stuff_id_list = self:random_chest_trader_stuff()
                        if stuff_id_list then 
                            self:ctxput('chest.trader', stuff_id_list)
                            self:merge({
                                leveldb = {
                                    chest = {
                                        trader = {
                                            list = stuff_id_list,
                                            ShowTime = now,
                                            TryTime = (now - (now % HomeTraderDef.TryTimeOut) ),
                                            history = delegate(function ()
                                                local h = {}
                                                for i, v in ipairs (stuff_id_list) do 
                                                    local c = HomeTraderDef.ByItemID[v]
                                                    h[tostring(v)] = {
                                                        BuyNum = 1, --购买数量
                                                        Price = self:random(c.PriceMin, c.PriceMax), --购买价格
                                                    }
                                                end 
                                                return h
                                            end ),
                                        },
                                    },
                                },
                            })
                        end 
                        --}}}
                    else
                        self:debug('没有命中')
                        --没有命中 {{{
                        local TryThisTime = (now - (now % HomeTraderDef.TryTimeOut) )
                        if TryTime ~= TryThisTime then 
                            self:merge({
                                leveldb = {
                                    chest = {
                                        trader = {
                                            TryTime = TryThisTime,
                                        },
                                    },
                                },
                            })
                        end 
                        --}}}
                    end 
                else

                end 
                -- }}}
            else
                self:debug('还没有到刷新时间 , ', now - ShowTime, ' timeout ', HomeTraderDef.RefreshTimeOut)
                --没有游商, 并且刷新时间未到
            end 
        end 
        --}}}
    end,

    --购买物品 , 向游商购买物品
    chest_trader_buy = function (self, itemid, itemnum)
        --{{{
        itemnum = itemnum or 1
        local HomeTraderDef = self:get_chest_traderdef()
        local cfg = HomeTraderDef.ByItemID[itemid]
        local leveldb = self.leveldb
        local trader = leveldb and leveldb.chest and leveldb.chest.trader

        local h = (trader and trader.history and (trader.history[itemid] or trader.history[tostring(itemid)]))

        local BuyNum = (h and h.BuyNum or 1)

        local Price = (h and h.Price or 0)



        --扣东东
        --东西够不够
        if cfg.MoneyType == 1 then 
            --道具, 但是不足可以用迷你币补全

        elseif cfg.MoneyType == 2 then
            --minicoin
            --
        elseif cfg.MoneyType == 3 then
            --道具

        elseif cfg.MoneyType == 4 then
            --迷你豆
            local Num = math.floor( Price * (math.pow(cfg.PriceAdd, (BuyNum - 1))) )
            self:minibean_rm(Num)
        else

        end

        --加东西

        self:item_add(itemid, itemnum)

        self:merge({
            leveldb = {
                chest = {
                    trader = {
                        history = {
                            [tostring(itemid)] = {
                                BuyNum = ( BuyNum + itemnum), --计数
                            },
                        },

                    },
                },
            },
        })

        return ErrorCode.OK

        --}}}
    end,


    --}}}


    --刷新一下家园宝箱
    get_homelevellovedef = function (self)
        --{{{
        local HomeLevelLoveDef = self.HomeLevelLoveDef
        if not HomeLevelLoveDef then return end 

        local HomeLevelLoveAddDef = self.HomeLevelLoveAddDef
        if not HomeLevelLoveAddDef then return end 

        local DefCache = self.DefCache
        if not DefCache then return end 

        if not DefCache.HomeLevelLoveDef then 
            --{{{

            local l = {}
            local id2def = {}
            for k, v in pairs(HomeLevelLoveDef) do
                if type(v) == 'table' and v.OpenLevel then 
                    table.insert(l, v)
                    id2def[tostring(v.ID)] = v
                end 
            end 
            table.sort(l, function (a, b) return a.OpenLevel < b.OpenLevel end )

            local ChestTreeDef = self.online_def.ChestTreeDef

            local MaxLv = 0
            for k, v in pairs(ChestTreeDef) do
                if type(v) == 'table' and MaxLv < v.Level then 
                    MaxLv = v.Level
                end 
            end 

            local c = {}
            local n = #l
            for i = 1, n do
                local v = l[i]
                local from = v.OpenLevel
                local to = (i == n) and (MaxLv + 1) or l[i + 1].OpenLevel
                for j = from, to - 1 do
                    c[j] = v
                end 
            end 
            local chesttype2tick = {}
            for k, v in pairs(HomeLevelLoveAddDef) do
                if type(v) == 'table' then 
                    chesttype2tick[k] = v.LoveAdd
                end 
            end 

            DefCache.HomeLevelLoveDef = {Level2Def = c, List = l, ID2Def = id2def, chesttype2tick = chesttype2tick}
            --}}}
        end
        return DefCache.HomeLevelLoveDef
        --}}}
    end,
    get_itemunlockdef = function (self)
        --{{{
        local account_def = self.account_def
        local ItemUnlockDef = account_def.ItemUnlockDef
        local DefCache = self.DefCache
        if not DefCache then return end 
        if not DefCache.ItemUnlockDef then 
            --{{{
            local itemid2flagpos = {}
            for k, v in pairs(ItemUnlockDef) do
                itemid2flagpos[v.ItemID] = v.FlagPos
            end 
            DefCache.ItemUnlockDef = {itemid2flagpos = itemid2flagpos}
            --}}}
        end 
        return DefCache.ItemUnlockDef
        --}}}
    end,

    get_chest_baoxianginfo = function (self)
        --{{{
        local leveldb = self.leveldb
        local baoxiang = leveldb.chest and leveldb.chest.baoxiang or {}
        local HomeLevelLoveDef = self:get_homelevellovedef()
        if not HomeLevelLoveDef then return end 
        if not baoxiang.id then return end 

        local def = HomeLevelLoveDef.ID2Def[baoxiang.id]
        if not def then return end 

        local kelingqu = false
        if (baoxiang.tick or 0) >= def.Time then kelingqu = true end 

        return {
            status = (kelingqu and baoxiang.status and baoxiang.status == 'weilingqu' and 'kelingqu') or baoxiang.status, -- 状态
            tick = baoxiang.tick, --计数器
            def = def, --配置表信息 HomeLevelLoveDef里面的配置
        }
        --}}}
    end,

    chest_update_baoxiang = function (self)
        --{{{
        local Chest = self.Chest
        local ChestTreeInfo = Chest.ChestTreeInfo
        local Level = ChestTreeInfo.Level

        local HomeLevelLoveDef = self:get_homelevellovedef()
        if not HomeLevelLoveDef then return end 

        --我这个级别应该有几个箱子呢?

        local List = HomeLevelLoveDef.List

        local leveldb = self.leveldb
        local baoxiang = leveldb.chest and leveldb.chest.baoxiang or {}

        for i, def in ipairs (List) do 
            if Level >= def.OpenLevel then 
                --这个箱子我应该有
                local ID = tostring(def.ID)
                if not baoxiang.id or (baoxiang.status == 'yilingqu' and not (baoxiang.history and baoxiang.history[ID])) then 
                    self:ctxput('chest.baoxiang', ID)
                    --还没有箱子, 活着是状态是已经领取,但是本id并没有领取
                    --{{{
                    self:merge({
                        leveldb = {
                            chest = {
                                baoxiang = {
                                    id = ID,
                                    status = 'weilingqu',
                                    tick = 0, --开果实进度
                                },
                            },
                        },
                    })
                    --}}}
                    break
                end 
            end 
        end 
        --}}}
    end,

    --}}}

    --}}}

    --buddy {{{
    --添加访问日志
    --[[{{{
    visitor = {
    Uin = Account.Uin,
    Model = Account.RoleInfo.Model,
    NickName = ffi.string(Account.RoleInfo.NickName),
    SkinID = Account.RoleInfo.SkinID,
    Credit = Account.Credit, 
    }
    --}}}]]
    visit_log_add = function (self, visitor, action)
        --{{{
        local Chest = self.Chest
        local ChestTreeInfo = Chest.ChestTreeInfo
        local VisitLog = ChestTreeInfo.VisitLog
        local const = self.const
        local VisitNum = VisitLog.VisitNum

        local max = const.MAX_VISIT_INFO
        if max >= 10 then max = 10 end --不要保留太多记录,浪费流量 
        --超过最大值 直接 reset , 这个逻辑跟原版的online_svr逻辑一致--{{{
        if VisitLog.VisitNum >= max then  
            local istable = self.istable
            if istable then 
                --{{{
                for i = 1, VisitNum do table.remove(VisitLog.VisitInfo) end 
                self:merge({
                    Chest = {
                        ChestTreeInfo = {
                            VisitLog = {
                                VisitNum = 0,
                            },
                        }
                    },
                })
                --}}}
            else
                --{{{
                self:merge({
                    Chest = {
                        ChestTreeInfo = {
                            VisitLog = {
                                VisitNum = 0,
                            },
                        }
                    },
                })
                self:resetdata(VisitLog)
                --}}}
            end 
            VisitNum = 0
        end --}}}
        --添加日志记录 {{{

        local istable = self.istable
        if not istable then self:resetdata(VisitLog.VisitInfo[VisitNum]) end 

        self:merge({
            Chest = {
                ChestTreeInfo = {
                    VisitLog = {
                        VisitNum = VisitNum + 1,
                        VisitInfo = {
                            [VisitNum + 1] = {
                                Buddy = {
                                    Uin = visitor.Uin,
                                    RoleInfo = {
                                        Model = visitor.Model,
                                        NickName = visitor.NickName,
                                        SkinID = visitor.SkinID,
                                    },
                                    Credit = visitor.Credit,
                                },
                                Action = action,
                            },
                        }
                    },
                },
            },
        })
        --}}}
        --}}}
    end,




    get_info_for_buddy = function (self)
        --{{{
        local Account = self.Account
        local RoleInfo = Account.RoleInfo
        local UinQQInfo = self.UinQQInfo
        local BuddyInfoExt = self.BuddyInfoExt
        local const = self.const
        return {
            Uin = Account.Uin,
            RoleInfo = {
                Model = RoleInfo.Model,
                NickName = self:tostring(RoleInfo.NickName, const.NAME_LEN or 32),
                SkinID = RoleInfo.SkinID,
            },
            Credit = Account.Credit,
            UinQQInfo = UinQQInfo,
            yayaid = BuddyInfoExt.yayaid or 0,

            AchievementScore = Account.AchievementScore,
            Diamond = Account.Diamond,
            Flower = Account.Flower,
        }
        --}}}
    end,
    get_info_as_a_fans = function (self)
        return self:get_info_for_buddy()
    end,
    get_info_as_speeker = function (self)
        return self:get_info_for_buddy()
    end,

    buddy_has = function (self, Uin)
        --{{{
        self:buddy_cache()
        return self.cache.Buddy.hash[Uin] and true or false
        --}}}
    end,
    buddy_get = function (self, Uin)
        --{{{
        self:buddy_cache()
        return self.cache.Buddy.hash[Uin]
        --}}}
    end,
    buddy_cache = function (self)
        --{{{
        local cache = self.cache
        cache.Buddy = cache.Buddy or {}
        if not cache.Buddy.hash then 
            local hash = {}
            local Buddy = self.Buddy
            local BuddyList = Buddy and Buddy.BuddyList
            local BuddyNum =  BuddyList and BuddyList.BuddyNum or 0
            if BuddyNum > 0 then 
                local BuddyInfos  = BuddyList.BuddyInfos
                local istable = self.istable
                for i = (istable and 1 or 0),  (istable and BuddyNum or (BuddyNum - 1)) do
                    hash[BuddyInfos[i].Uin] = BuddyInfos[i]
                end 
            end 
            cache.Buddy.hash = hash
        end 
        --}}}
    end,

    --}}}
    -- }}}


    -- shopsvr 业务逻辑 {{{
    --
    -- 皮肤{{{
    --购买皮肤

    skin_buy = function (self, skinid, buytype)
        --{{{
        local now = self.now
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local account_def = self.account_def
        local SkinCostDef = account_def.SkinCostDef
        local cfg = SkinCostDef[skinid] and SkinCostDef[skinid][buytype]

        local const = self.const

        local CostType = cfg.CostType

        --扣除东东 {{{
        --迷你币

        --迷你豆
        if CostType == const.ITEM_UNLOCK_COST_BEAN then 
            self:minibean_rm(cfg.Cost)
        end 

        if CostType == self.ITEM_UNLOCK_COST_COIN then 
            self:minicoin_rm(cfg.Cost)
        end 
        --扣道具
        if CostType == const.ITEM_UNLOCK_COST_ITEM then 
            self:item_rm(cfg.ItemID, cfg.Num)
        end 


        --}}}

        --添加皮肤
        self:skin_add(skinid, cfg.ExpireTimeType)

        local skin_add_log = self:ctxpop('skin_add.log')
        self:ctxput('skin_buy.log', {
            Uin = Account.Uin,
            CostMiniCoin = cfg.Cost,
            SkinID = skinid,
            ExpireTime = skin_add_log and skin_add_log.ExpireTime or 0,
            ExpireTimeType = cfg.ExpireTimeType,
            ItemID = cfg.ItemID,
            Num = cfg.Num,
        })

        return ErrorCode.OK
        --}}}
    end,
    --使用皮肤
    skin_use = function (self, skinid)
        --{{{
        self:merge({
            Account = {
                RoleInfo = {
                    SkinID = skinid
                },
            },
        })
        --顺道吧avatar皮肤脱了
        local seatid = self:avatar_seat_current()
        if seatid then self:avatar_seat_takeoff(seatid) end 

        return ErrorCode.OK
        --}}}
    end,
    skin_takeoff = function (self)
        --{{{
        self:merge({
            Account = {
                RoleInfo = {
                    SkinID = 0
                },
            },
        })
        return ErrorCode.OK
        --}}}
    end,
    -- }}}

    --role {{{
    --使用某个角色
    role_use = function (self, roleid)
        --{{{
        self:merge({
            Account = {
                RoleInfo = {
                    Model = roleid 
                }
            },
        })
        return ErrorCode.OK
        --}}}
    end,
    --改名
    rename = function (self, new_name)
        --{{{
        local Account = self.Account
        local account_def = self.account_def
        local MiniCoinCost = account_def.RenameCostDef[1].Cost --一次需要多少迷你币
        local RenameTimes = Account.BillDataSvr.RenameTimes
        self:minicoin_rm((RenameTimes > 0 and MiniCoinCost or 0))
        self:merge({
            Account = {
                RoleInfo = { NickName = new_name, },
                BillDataSvr = { RenameTimes = RenameTimes + 1, },
            },
        })
        return ErrorCode.OK
        --}}}
    end,
    --创建角色 

    role_create = function (self, name, model, skinid)
        --{{{
        self:merge({
            Account = {
                RoleInfo = {
                    NickName = name, 
                    Model = model,
                    SkinID = skinid or 0,
                },
            },
            leveldb = {
                chest = {
                    bonus_status = 'weilingqu', --未领取
                },
            },
        })
        return ErrorCode.OK
        --}}}
    end,

    write_off = function (self)
        --{{{
        local env = self.utils and self.utils.env or 0
        if env >= 10 then 
            --只支持海外 {{{
            self:merge({
                Account = {
                    FreezeStartTime = 0,
                    FreezeEndTime = 2100000000,
                    AccountName = string.format('off_%d', self.Uin),
                },
                leveldb = {
                    role = {
                        status = 'write_off',
                        ts = self.now,
                    },
                },
            })
            self:unbind_facebook()
            --}}}
        end 

        return ErrorCode.OK
        --}}}
    end,

    check_written_off = function (self)
        --{{{
        local env = self.utils and self.utils.env or 0
        if env >= 10 then 
            local leveldb = self.leveldb
            return leveldb and leveldb.role and leveldb.role.status and leveldb.role.status == 'write_off' or false
        else
            return false
        end 
        --}}}
    end,

    --取消销户
    write_resume = function (self)
        --{{{
        local env = self.utils and self.utils.env or 0
        if env >= 10 then 
            -- 只支持海外{{{
            self:merge({
                Account = {
                    FreezeStartTime = 0,
                    FreezeEndTime = 0,
                },
                leveldb = {
                    role = {
                        status = 'normal',
                        ts = self.now,
                    },
                }
            })
            --}}}
        end 
        return ErrorCode.OK
        --}}}
    end,

    --升级天赋
    --{{{
    --for gm, 不够钱
    gm_role_upgrade = function (self, model, lv)
        --{{{
        lv = lv or 0
        local account_def = self.account_def
        local UnlockRoleCostDef = account_def.UnlockRoleCostDef
        local cfg = UnlockRoleCostDef[model] and UnlockRoleCostDef[model][lv]
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local UnlockRoleInfo = BillDataSvr.UnlockRoleInfo
        local UnlockRoleInfoNum = BillDataSvr.UnlockRoleInfoNum

        if lv > 0 then 
            --修改天赋等级 {{{
            local istable = (type(UnlockRoleInfo) == 'table')
            for i = (istable and 1 or 0), (istable and UnlockRoleInfoNum) or (UnlockRoleInfoNum - 1) do
                if UnlockRoleInfo[i].Model == model then 
                    self:merge({
                        Account = {
                            BillDataSvr = {
                                UnlockRoleInfo = {
                                    [(istable and i) or (i + 1)] = {
                                        GenuisLV = lv,
                                        Model = model,
                                    }
                                }
                            },
                        }
                    })
                end
            end
            --}}}
        else
            --解锁天赋 {{{
            self:merge({
                Account = {
                    BillDataSvr = {
                        UnlockRoleInfoNum = UnlockRoleInfoNum + 1,
                        UnlockRoleInfo = {
                            [UnlockRoleInfoNum + 1] = {
                                GenuisLV = 0,
                                Model = model,
                            }
                        },
                    },
                },
            })
            --}}}
        end 

        return ErrorCode.OK
        --}}}
    end,
    --}}}
    role_upgrade = function (self, model, lv)
        --{{{

        lv = lv or 0
        local account_def = self.account_def
        local UnlockRoleCostDef = account_def.UnlockRoleCostDef
        local cfg = UnlockRoleCostDef[model] and UnlockRoleCostDef[model][lv]
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local UnlockRoleInfo = BillDataSvr.UnlockRoleInfo
        local UnlockRoleInfoNum = BillDataSvr.UnlockRoleInfoNum

        local log = {
            Uin = Account.Uin,
            CostMiniCoin = 0,
            ItemID = cfg.ItemID,
            Num = cfg.Num,
            Model = model,
            GenuisLV = lv,
        }

        --扣东东 {{{
        -- 扣itemid, itemnum
        local itemnum_of_already = self:item_num(cfg.ItemID)

        if itemnum_of_already >= cfg.Num then 
            self:item_rm(cfg.ItemID, cfg.Num)
        else
            --道具不够, 钱来凑
            if itemnum_of_already <= 0 then 
                --一个道具也没有, 直接扣钱把
                self:minicoin_rm(cfg.Cost)
                log.CostMiniCoin = cfg.Cost
                log.Num = 0
            else
                --先扣了道具, 再扣剩下的钱
                self:item_rm(cfg.ItemID, itemnum_of_already)
                self:minicoin_rm((cfg.Cost - itemnum_of_already))
                log.CostMiniCoin = cfg.Cost - itemnum_of_already
                log.Num = itemnum_of_already
            end 
        end 
        --}}}


        if lv > 0 then 
            --修改天赋等级 {{{
            local istable = (type(UnlockRoleInfo) == 'table')
            for i = (istable and 1 or 0), (istable and UnlockRoleInfoNum) or (UnlockRoleInfoNum - 1) do
                if UnlockRoleInfo[i].Model == model then 
                    self:merge({
                        Account = {
                            BillDataSvr = {
                                UnlockRoleInfo = {
                                    [(istable and i) or (i + 1)] = {
                                        GenuisLV = lv,
                                        Model = model,
                                    }
                                }
                            },
                        }
                    })
                end
            end
            --}}}
        else
            --解锁天赋 {{{
            self:merge({
                Account = {
                    BillDataSvr = {
                        UnlockRoleInfoNum = UnlockRoleInfoNum + 1,
                        UnlockRoleInfo = {
                            [UnlockRoleInfoNum + 1] = {
                                GenuisLV = 0,
                                Model = model,
                            }
                        },
                    },
                },
            })
            --}}}
        end 
        self:ctxput('role_upgrade.log', log)

        return ErrorCode.OK
        --}}}
    end,

    role_has = function (self, model)
        --{{{
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local UnlockRoleInfo = BillDataSvr.UnlockRoleInfo
        local UnlockRoleInfoNum = BillDataSvr.UnlockRoleInfoNum
        local istable = (type(UnlockRoleInfo) == 'table')
        for i = (istable and 1 or 0), (istable and UnlockRoleInfoNum) or (UnlockRoleInfoNum - 1) do
            if UnlockRoleInfo[i].Model == model then 
                return true, UnlockRoleInfo[i].GenuisLV
            end
        end
        return false, 0
        --}}}
    end,


    --}}}

    -- item {{{
    --道具回收  account_def.ItemReclaimDef

    -- 一键回收的itemlist
    get_item_reclaim_onestep_list = function (self)
        --{{{

        local ret = {}
        --items {{{
        local items = {}
        local leveldb = self.leveldb
        local m = leveldb and leveldb.ItemInfo or {}
        for i, v in ipairs (m) do 
            items[v.ItemID] = (items[v.ItemID] or 0) + v.Num
        end 
        local BillDataSvr = self.Account.BillDataSvr
        local ItemInfoNum = BillDataSvr.ItemInfoNum
        local ItemInfo = BillDataSvr.ItemInfo
        local istable = self.istable
        for i = (istable and 1 or 0), (istable and ItemInfoNum or (ItemInfoNum - 1)) do
            local o = ItemInfo[i]
            items[o.ItemID] = (items[o.ItemID] or 0) + o.Num
        end
        --}}}
        -- 去出有用的{{{
        local account_def = self.account_def
        local ItemReclaimDef = account_def.ItemReclaimDef
        for itemid, itemnum in pairs(items) do
            local cfg = ItemReclaimDef[itemid]
            if cfg and type(cfg.OneStep) == 'number' and cfg.OneStep == 1 then 
                --是不是解锁了??? {{{
                local UnlockType = cfg.UnlockType
                if UnlockType == 3 then 
                    --皮肤 {{{
                    local SkinID = cfg.UnlockID
                    local HasIt, ExpireTime = self:skin_has(SkinID)
                    if HasIt and ExpireTime == -1 then 
                        --拥有并且是永久的
                        table.insert(ret, {itemid, itemnum})
                    end 
                    --}}}
                elseif UnlockType == 4 then
                    --坐骑 {{{
                    local RiderID = cfg.UnlockID
                    local HasIt, RiderLevel = self:rider_has(RiderID)
                    if HasIt then 
                        local UnlockRiderCostDef = account_def.UnlockRiderCostDef
                        local cfg = UnlockRiderCostDef[RiderID] and UnlockRiderCostDef[RiderID][RiderLevel]
                        local next_cfg = UnlockRiderCostDef[RiderID] and UnlockRiderCostDef[RiderID][RiderLevel + 1]
                        if cfg and not next_cfg then 
                            table.insert(ret, {itemid, itemnum})
                        end 
                    end 
                    --}}}
                elseif UnlockType == 5 then
                    -- 角色 {{{
                    local Model = cfg.UnlockID
                    local HasIt, GenuisLV = self:role_has(Model)
                    if HasIt then 
                        local UnlockRoleCostDef = account_def.UnlockRoleCostDef
                        local cfg = UnlockRoleCostDef and UnlockRoleCostDef[Model] and UnlockRoleCostDef[Model][GenuisLV]
                        local next_cfg = UnlockRoleCostDef and UnlockRoleCostDef[Model] and UnlockRoleCostDef[Model][GenuisLV + 1]
                        if cfg and not next_cfg then 
                            table.insert(ret, {itemid, itemnum})
                        end 
                    end 
                    -- }}}
                elseif UnlockType == 6 then
                    --图鉴 {{{
                    local ItemUnlockDef = account_def.ItemUnlockDef
                    local cfg = ItemUnlockDef[itemid]
                    local FlagPos = cfg.FlagPos
                    if self:flagpos_check(FlagPos) then 
                        table.insert(ret, {itemid, itemnum})
                    end 
                    --}}}
                else
                end 
                --}}}
            end 
        end 


        --}}}
        return ret

        --}}}
    end,

    get_item_reclaim_onestep_value = function (self)
        --{{{
        local list = self:get_item_reclaim_onestep_list()
        local value = {}
        local def = self.account_def.ItemReclaimDef
        local const = self.const
        for i, v in ipairs (list) do 
            local id, num = unpack(v)
            local c = def[id]
            value[c.GenItemID] = (value[c.GenItemID] or 0) + (c.GenItemNum or 0) * num
            value[const.ITEM_ID_TREE_EXP] = (value[const.ITEM_ID_TREE_EXP] or 0) + (c.TreeExp or 0) * num
        end 
        local ret = {}
        for k, v in pairs(value) do
            table.insert(ret, {k, v})
        end 
        return ret
        --}}}
    end,

    item_reclaim_onestep = function (self, seed)
        --{{{
        self:randomseed(seed)
        local list = self:get_item_reclaim_onestep_list()

        local account_def = self.account_def
        local ItemReclaimDef = account_def.ItemReclaimDef
        local const = self.const
        local Account = self.Account
        local Chest = self.Chest

        --{{{
        if list then 
            for i, v in ipairs (list) do 
                local itemid, itemnum = unpack(v)
                --{{{
                local cfg = ItemReclaimDef[itemid]
                -- 扣东东
                self:item_rm(itemid, itemnum)
                -- 加东东
                self:item_add(cfg.GenItemID, cfg.GenItemNum * itemnum)
                if cfg.TreeExp and cfg.TreeExp > 0 then 
                    self:chestexp_add(cfg.TreeExp * itemnum)
                end
                --}}}
            end 
        end 
        --}}}
        return ErrorCode.OK, seed
        --}}}
    end,

    item_reclaim = function (self, itemid, itemnum, seed)
        --{{{
        self:randomseed(seed)
        local account_def = self.account_def
        local cfg = self.account_def.ItemReclaimDef[itemid]
        local const = self.const
        local Account = self.Account
        local Chest = self.Chest

        -- 扣东东
        self:item_rm(itemid, itemnum)

        -- 加东东 {{{
        -- 可以统一使用item_add, item_add会区分是不是迷你豆还是经验值
        self:item_add(cfg.GenItemID, cfg.GenItemNum * itemnum)
        if cfg.TreeExp and cfg.TreeExp > 0 then 
            self:chestexp_add(cfg.TreeExp * itemnum)
        end 
        -- }}}
        return ErrorCode.OK, seed

        --}}}
    end,

    item_buy = function (self, itemid, itemnum)
        --{{{
        itemnum = itemnum or 1
        local account_def = self.account_def
        local ItemCostDef = account_def.ItemCostDef
        local cfg = ItemCostDef[itemid]
        --cost
        self:minicoin_rm(cfg.Cost * itemnum)

        self:item_add(itemid, itemnum, itemnum)
        --赠送迷你豆 {{{
        if type(cfg.MiniBean) == 'number' and cfg.MiniBean > 0 then self:minibean_add(cfg.MiniBean) end 
        --}}}

        --log 
        self:ctxput('item_buy.log', {
            Uin = self.Uin,
            CostMiniCoin = cfg.Cost * itemnum,
            ItemID = itemid,
            Num = itemnum,
        })
        return ErrorCode.OK
        --}}}
    end,

    item_use = function (self, itemid, itemnum, seed, list)
        --{{{
        --print('seed ', seed)
        local account_def = self.account_def
        local ItemUseSkinDef = self.ItemUseSkinDef
        local const = self.const

        local item_use_skin_def = ItemUseSkinDef[itemid]

        if item_use_skin_def then 
            --{{{
            -- {{{
            local Tag = item_use_skin_def.Tag
            if Tag and Tag == 4 then 
                --avatar 皮肤
                return ErrorCode.OK, seed, list
            elseif Tag and Tag == 5 then
                --增加坑位
                for i = 1, itemnum do
                    local seatid = self:avatar_seat_to_unlock()
                    self:avatar_seat_reset(seatid)
                end 

                self:item_rm(itemid, itemnum)
                return ErrorCode.OK, seed, list
            else
                --皮肤 {{{
                local MiniBean = 0
                for i = 1, itemnum do
                    local SkinID = item_use_skin_def.SkinID
                    --是否有永久皮肤? 

                    local HasIt, ExpireTime = self:skin_has(SkinID)

                    if HasIt and ExpireTime == -1  then 
                        --有永久皮肤, 那么兑换一些迷你豆吧
                        --self:minibean_add(item_use_skin_def.MiniBean)
                        MiniBean = MiniBean + (item_use_skin_def.MiniBean or 0)
                        --table.insert(list, { {const.ITEM_UNLOCK_COST_BEAN, item_use_skin_def.MiniBean} })
                    else
                        --皮肤使用时间固定加1天
                        self:skin_add(SkinID, item_use_skin_def.ExpireTimeType)
                    end 
                end

                --加豆子
                if MiniBean > 0 then self:minibean_add(MiniBean) end 

                --扣道具
                self:item_rm(itemid, itemnum)
                if MiniBean > 0 then 
                    list = list or {{const.ITEM_ID_MINI_BEAN, MiniBean}}
                else
                    list = list or {}
                end 
                self:ctxput('item_use.list', list)
                return ErrorCode.OK, seed, list
                --}}}
            end 
            -- }}}
            --}}}
        else
            --{{{
            self:randomseed(seed)
            list = list or self:item_gen(itemid, itemnum)
            --看看坑够不够

            --扣道具
            self:item_rm(itemid, itemnum)

            --添加东东
            local reallylist = {}
            for i, v in ipairs (list) do 
                if self:item_can_add(v[1]) then 
                    self:item_add(v[1], v[2])
                    table.insert(reallylist, {v[1], v[2]})
                end 
            end 


            self:ctxput('item_use.list', reallylist)

            return ErrorCode.OK, seed, reallylist
            --}}}
        end
        --}}}
    end,

    item_unlock = function (self, fragmentItemID)
        --{{{
        local const = self.const
        local account_def = self.account_def
        local ItemUnlockDef = account_def.ItemUnlockDef
        local cfg = ItemUnlockDef[fragmentItemID]
        local FlagPos = cfg.FlagPos

        local log = {
            Uin = self.Uin,
            FragmentItemID = fragmentItemID,
            FlagPos = FlagPos,
            UnlockItemID = cfg.ItemID,
        }

        --扣物品 {{{
        local CostType = cfg.CostType

        if CostType == const.ITEM_UNLOCK_COST_ITEM then 
            --只消耗 item
            self:item_rm(cfg.FragmentItemID, cfg.Num)
            log.ItemID = cfg.FragmentItemID
            log.Num = cfg.Num
        elseif CostType == const.ITEM_UNLOCK_COST_BEAN then
            --只消耗迷你豆
            self:minibean_rm(cfg.Num * cfg.ReplaceItemNum)
        elseif CostType == const.ITEM_UNLOCK_COST_BOTH then
            --销毁迷你豆和item, item优先
            local num = self:item_num(cfg.FragmentItemID)
            if num < cfg.Num then 
                self:item_rm(cfg.FragmentItemID, num)
                self:minibean_rm((cfg.Num - num) * cfg.ReplaceItemNum)
                log.ItemID = cfg.FragmentItemID
                log.Num = num
            else
                self:item_rm(cfg.FragmentItemID, cfg.Num)
                log.ItemID = cfg.FragmentItemID
                log.Num = cfg.Num
            end 
        else
            --assert(false)
            --unknow costtype
        end 
        --}}}

        --设置标记位 {{{
        self:flagpos_set(FlagPos)
        --}}}

        self:ctxput('item_unlock.log', log)
        return ErrorCode.OK
        --}}}
    end,
    item_consume = function (self, itemid, itemnum)
        --{{{
        return self:item_rm(itemid, itemnum)
        --}}}
    end,
    -- }}}

    group_unlock_award = function (self, groupid)
        --{{{
        local account_def = self.account_def
        local ItemUnlockAwardDef = account_def.ItemUnlockAwardDef
        local cfg = ItemUnlockAwardDef[groupid]
        --加东东{{{
        self:item_add(cfg.ItemID, cfg.ItemNum)
        --}}}

        --设置标记
        self:awardflag_set(groupid)

        return ErrorCode.OK
        --}}}
    end,

    --坐骑 {{{

    rider_upgrade = function (self, riderid, lv)
        --{{{
        lv = lv or 1
        local account_def = self.account_def
        local UnlockRiderCostDef = account_def.UnlockRiderCostDef
        local cfg = UnlockRiderCostDef[riderid] and UnlockRiderCostDef[riderid][lv]
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local UnlockRiderInfoNum = BillDataSvr.UnlockRiderInfoNum
        local UnlockRiderInfo = BillDataSvr.UnlockRiderInfo or {}
        local istable = self.istable
        local log = {
            Uin = Account.Uin,
            RiderID = riderid,
            RiderLevel = lv,
            ItemID = cfg.ItemID,
            Num = 0,
            CostMiniCoin = 0,
        }
        --扣东西 {{{
        if cfg.CostType == 1 then 
            --先消耗物品, 再消耗迷你币 {{{
            local num = self:item_num(cfg.ItemID)
            if num < cfg.Num then 
                self:item_rm(cfg.ItemID, num)
                self:minicoin_rm((cfg.Num - num) * cfg.ItemRate)

                log.CostMiniCoin = (cfg.Num - num) * cfg.ItemRate
                log.Num = num
            else
                self:item_rm(cfg.ItemID, cfg.Num)
                log.Num = cfg.Num
            end 
            --}}}
        elseif cfg.CostType == 2 then
            --只消耗迷你币  {{{
            self:minicoin_rm(cfg.Cost)
            log.CostMiniCoin = cfg.Cost
            --}}}
        else
            --只消耗物品 {{{
            self:item_rm(cfg.ItemID, cfg.Num)
            log.Num = cfg.Num
            --}}}
        end 
        --}}}

        --解锁坐骑 {{{
        if lv == 1 then 
            self:rider_add(riderid)
        else
            self:rider_levelup(riderid)
        end 
        --}}}

        self:ctxput('rider_upgrade.log', log)
        return ErrorCode.OK
        --}}}
    end,
    --}}}

    --minicoin {{{
    --充值
    recharge = function (self, MiniCoin, MiniCoin_From_Money)
        --{{{
        self:minicoin_add(MiniCoin, MiniCoin_From_Money)
        return ErrorCode.OK
        --}}}
    end,
    exchange = function (self, minicoin)
        --{{{
        local leveldb = self.leveldb
        local MiniCoin_From_Money = leveldb.MiniCoin or 0

        if MiniCoin_From_Money >= minicoin then 
            self:minicoin_rm(minicoin)
            self:minibean_add(minicoin * 6, minicoin * 6) --其中minicoin * 6的迷你豆是从充值的迷你币转换过来的
        else
            self:minicoin_rm(minicoin)
            self:minibean_add(minicoin * 6, MiniCoin_From_Money * 6) -- 其中MiniBean_From_MiniCoin*6的迷你都是从充值的迷你币转换过来的
        end 
        --附加一个12750的道具 {{{
        local itemid = 12750
        if self:item_can_add(itemid) then 
            local account_def = self.account_def
            local ItemCostDef = account_def.ItemCostDef
            local cfg = ItemCostDef[itemid]
            local num = math.floor(minicoin/cfg.Cost)
            if num > 0 then self:item_add(itemid, num) end 
        end 
        --}}}

        return ErrorCode.OK
        --}}}
    end,
    order_new = function (self, AddMiniCoin, ServerNotify, BusinessCode, ext, info)
        --{{{
        return ErrorCode.OK, info
        --}}}
    end,
    order_notify = function (self, orderid, transaction_id)
        --{{{
        return ErrorCode.OK
        --}}}
    end,
    exchange_star = function (self, star_num)
        --{{{
        local account_def = self.account_def
        local StarCostDef = account_def.StarCostDef
        local Price = StarCostDef[1].Cost
        --扣迷你币
        self:minicoin_rm(Price * star_num)

        --加星星 ??? 不用加, star数据是个本地数据.....呵呵


        return ErrorCode.OK
        --}}}
    end,

    wegame_order_new = function (self, openstring, ...)
        return ErrorCode.OK, ...
    end,
    wegame_order_finish = function (self, query_string, finish_string, ...)
        return ErrorCode.OK, ...
    end,

    --}}}

    -- 活动 {{{
    cdkey = function (self, key, CDKeyGiftType, list)
        --{{{
        local const = self.const

        if not list then 
            --{{{
            list = {}
            local account_def = self.account_def
            local CDKeyGiftDef = account_def.CDKeyGiftDef
            local cfg = CDKeyGiftDef[CDKeyGiftType]
            if not cfg then return ErrorCode.PRECHECK_CFG_NOT_FOUND end 

            -- add item {{{
            local ItemID = cfg.ItemID
            local ItemNum = cfg.ItemNum
            if ItemID then 
                for i, id in ipairs (ItemID) do 
                    local num = ItemNum[i] or 0
                    if num > 0 and id > 0 then 
                        table.insert(list, {id, num})
                    end 
                end 
            end 
            -- }}}

            -- minibean ??
            if cfg.MiniBean > 0 then 
                table.insert(list, {const.ITEM_ID_MINI_BEAN, cfg.MiniBean})
            end 
            --minicoin ???
            if cfg.MiniCoin > 0 then 
                table.insert(list, {const.ITEM_ID_MINI_COIN, cfg.MiniCoin})
            end 
            --}}}
        end 

        local just4client = self.isclient and {} or nil
        if just4client then self:ctxclear('cdkey.result') end 

        for i, v in ipairs (list) do 
            if v[1] > 0 and v[2] > 0 then 
                if just4client then 
                    table.insert(just4client, v)
                end 
                self:item_add(v[1], v[2])
            end 
        end 

        if just4client then self:ctxput('cdkey.result', just4client) end 

        return ErrorCode.OK, CDKeyGiftType, list
        --}}}
    end,
    login_reward = function (self)
        --{{{
        local now = self.now
        local Account = self.Account
        local BillDataSvr = Account.BillDataSvr
        local FirstSevenDayGift = BillDataSvr.FirstSevenDayGift
        local account_def = self.account_def
        local AccountCreateTime = Account.AccountCreateTime
        local MinVersion = 18 * 256 + 5 -- 18.5版本有新逻辑
        local week = math.floor((now - AccountCreateTime) / 86400) 
        local CltVersion = Account.CltVersion

        if FirstSevenDayGift < 7 then 
            --首周
            local FirstWeekGiftDef = account_def.FirstWeekGiftDef
            local cfg = FirstWeekGiftDef[FirstSevenDayGift]

            --加东东 {{{
            self:item_add(cfg.ItemID, cfg.Num)
            --}}}
            --记录时间和领取次数 {{{
            self:merge({
                Account = {
                    BillDataSvr = {
                        FirstSevenDayGift = FirstSevenDayGift + 1,
                        FirstSevenDayGiftTime = now,
                    },
                }
            })
            --}}}
        else
            --非首周
            local bit = self.bit
            local FirstSevenDayGiftTime = BillDataSvr.FirstSevenDayGiftTime
            local WeekGiftDef = account_def.WeekGiftDef
            local SevenDayGiftFlag = BillDataSvr.SevenDayGiftFlag

            local iWeekDay = os.date('*t', now).wday - 1
            if iWeekDay == 0 then iWeekDay = 7 end 
            if CltVersion >= MinVersion then iWeekDay = week % 7 + 1 end 
            local cfg = WeekGiftDef[iWeekDay - 1]
            self:item_add(cfg.ItemID, cfg.Num)

            --不是一周了,重置 SevenDayGiftFlag 
            if not self:IsSameWeek(now, FirstSevenDayGiftTime) then SevenDayGiftFlag = 0 end
            self:merge({
                Account = {
                    BillDataSvr = {
                        SevenDayGiftFlag = bit.bor(SevenDayGiftFlag, bit.lshift(1, iWeekDay)),
                        FirstSevenDayGiftTime = now,
                    },
                }
            })
        end

        return ErrorCode.OK
        --}}}
    end,
    share_gift = function (self, MiniBean, MiniBeanCampaignType)
        --{{{
        local today = self.today
        today:set('share.gift', (today:get('share.gift') or 0) + 1)
        local week = self.week
        week:set('share.gift', (week:get('share.gift') or 0) + 1)
        self:minibean_add(MiniBean)

        return ErrorCode.OK, MiniBean, MiniBeanCampaignType
        --}}}
    end,

    task_reward = function (self, taskid, itemmap)
        --{{{
        for k, v in pairs(itemmap) do self:item_add(tonumber(k), tonumber(v)) end 
        return ErrorCode.OK, itemmap, self:ctxget('avatar.skin.to.minibean')
        --}}}
    end,
    -- }}}
    -- mail {{{
    mail_items = function (self, mailid, itemlist)
        --{{{
        if type(itemlist) == 'table' then 
            if self:itemlist_can_add(itemlist) then 
                for i, v in ipairs (itemlist) do self:item_add(tonumber(v.ItemID), tonumber(v.ItemNum)) end 
            else
                return ErrorCode.PRECHECK_ITEMINFO_IS_FULL
            end 
        end 
        return ErrorCode.OK, itemlist
        --}}}
    end,
    -- }}}
    -- 广告 {{{
    -- 记录某个位置上的广告信息
    ad_info = function (self, baseinfo, info, dirty)
        --记录某个广告位上的信息, 例如广告平台的id, 曝光次数{{{
        if type(info) == 'table' and dirty then 
            local today = self.today
            today:set('ad.position.info', info)
            return ErrorCode.OK, info, dirty
        else
            return ErrorCode.OK
        end 
        --}}}
    end,
    ad_info_update = function (self, baseinfo, info, dirty)
        return self:ad_info(baseinfo, info, dirty)
    end,

    ad_platform_id_list = function (self)
        --{{{
        local today = self.today
        local info = today:get('ad.position.info') or {}
        local l = {}
        local m = {}
        for k, v in pairs(info) do 
            if type(v) == 'table' and v.platform_id then m[v.platform_id] = true end 
        end 
        for k, v in pairs(m) do table.insert(l, k) end 
        return l
        --}}}
    end,

    ad_platform_id_and_position_id_list = function (self)
        --{{{
        local today = self.today
        local info = today:get('ad.position.info') or {}
        local l = {}
        for k, v in pairs(info) do 
            if type(v) == 'table' and v.platform_id then 
                table.insert(l, {platform_id = v.platform_id, position_id = k})
            end 
        end 
        return l
        --}}}
    end,

    ad_info_by_position_id = function (self, position_id)
        --{{{
        if type(position_id) ~= 'number' and type(position_id) ~= 'string' then return nil end 

        local today = self.today
        local ad_info = today:get('ad.position.info') or {}
        local info = ad_info and ad_info[position_id] or nil
        local limit = info and info.num_total
        local count = info and info.finish and info.finish.count
        if limit and limit ~= 0 and count then 
            if count >= limit then
                self:debug('超过完成次数限制了 limit:', limit, ' count:', count)
                return nil 
            end 
        end 

        return info
        --}}}
    end,

    --获取曝光次数
    ad_show_count_by_platform = function (self, platform_id)
        --{{{
        local today = self.today
        local ad_platform_info = today:get('ad.platform.info') or {}
        return ad_platform_info and ad_platform_info[platform_id] and ad_platform_info[platform_id]['show'] and ad_platform_info[platform_id]['show'].count or 0
        --}}}
    end,
    --获取广告位的曝光次数
    ad_show_count_by_position_id = function (self, position_id)
        --{{{
        local today = self.today
        local ad_position_info = today:get('ad.position.info') or {}
        return ad_position_info and ad_position_info[position_id] and ad_position_info[position_id]['show'] and ad_position_info[position_id]['show'].count or 0
        --}}}
    end,
    ad_finish_count_by_position_id = function (self, position_id)
        --{{{
        local today = self.today
        local ad_position_info = today:get('ad.position.info') or {}
        return ad_position_info and ad_position_info[position_id] and ad_position_info[position_id]['finish'] and ad_position_info[position_id]['finish'].count or 0
        --}}}
    end,
    ad_finish_ts_by_position_id = function (self, position_id)
        --{{{
        local today = self.today
        local ad_position_info = today:get('ad.position.info') or {}
        return ad_position_info and ad_position_info[position_id] and ad_position_info[position_id]['finish'] and ad_position_info[position_id]['finish'].ts or 0
        --}}}
    end,
    -- 广告曝光or展示, 每展示一次都要调通该函数
    ad_show = function (self, position_id)
        --{{{
        if type(position_id) == 'number' then position_id = tostring(position_id) end 
        if type(position_id) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 

        --{{{ 记录某个广告位的展示次数
        local today = self.today

        --{{{
        local ad_position_info = today:get('ad.position.info') or {}
        ad_position_info[position_id] = ad_position_info[position_id] or {}

        ad_position_info[position_id]['show'] = ad_position_info[position_id]['show'] or {}
        local show_info = ad_position_info[position_id]['show']
        show_info.count = (show_info.count or 0) + 1
        show_info.ts = self.now
        --}}}

        local platform_id = ad_position_info[position_id].platform_id
        if platform_id then 
            local ad_platform_info = today:get('ad.platform.info') or {}
            ad_platform_info[platform_id] = ad_platform_info[platform_id] or {}
            ad_platform_info[platform_id]['show'] = ad_platform_info[platform_id]['show'] or {}

            ad_platform_info[platform_id]['show'].count = (ad_platform_info[platform_id]['show'].count or 0) + 1
            ad_platform_info[platform_id]['show'].ts = self.now
            today:set('ad.platform.info', ad_platform_info)
        end 


        --按照平台的曝光次数和曝光人数


        today:set('ad.position.info', ad_position_info)

        --}}}

        return ErrorCode.OK
        --}}}
    end,

    ad_finish = function (self, position_id, other, baseinfo,  position_cfg, valid)
        --{{{
        --if type(position_cfg) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR end 

        if type(position_id) == 'number' then position_id = tostring(position_id) end 
        if type(position_id) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
        --TODO 根据位置的不同, 获取不同的东西

        local extra = position_cfg and position_cfg.extra
        local const = self.const


        local today = self.today
        local ad_position_info = today:get('ad.position.info') or {}
        ad_position_info[position_id] = ad_position_info[position_id] or {}
        ad_position_info[position_id]['finish'] = ad_position_info[position_id]['finish'] or {}
        local finish_info = ad_position_info[position_id]['finish']

        local num_total = ad_position_info[position_id] and ad_position_info[position_id].num_total
        local finish_count = (finish_info and finish_info.count or 0)
        if num_total and num_total ~= 0 and finish_count >= num_total then return ErrorCode.AD_FINISH_REACH_MAX end 
        

        local itemlist = {}

        if type(extra) == 'table' then 
            --{{{
            --[[{{{
            extra = {"type"=3,"value"=5,"condition"=3},
            extra 值说明
            type(奖励类型):
            ‘0’=>’无’,
            ‘1’=>’从商人获取一定价值（星星）的道具’,
            ‘2’=>’缩短果实成长时间(秒)’,
            ‘3’=>’获取迷你豆（达到尝试次数）’,
            ‘4’=>’原地复活’,
            ‘5’=>’刷新商人道具’,
            ‘6’=>’完成一次分享领取迷你豆’,
            condition（奖励触发条件：目前只有type为3才有，如：值为3时候表示需要尝试3次才触发奖励）
            }}}]]
            local tp = extra['type']
            if tp == 0 or tp == '0' then 
                --do nothing
            elseif tp == 1 or tp == '1' then
                --‘1’=>’从商人获取一定价值（星星）的道具’,
            elseif tp == 2 or tp == '2' then
                --‘2’=>’缩短果实成长时间(秒)’, 哪个果实??? {{{
                local index = other and other['fruitIndex']
                local JianShao = extra.value and tonumber(extra.value)
                if index and JianShao then 
                    local now = self.now
                    local Chest = self.Chest
                    local ChestInfo = Chest and Chest.ChestTreeInfo and Chest.ChestTreeInfo.ChestInfo
                    local istable = self.istable
                    local Time = ChestInfo and ChestInfo[istable and (index + 1) or index].Time
                    Time = Time - JianShao
                    if Time <= now then Time = now end 
                    self:merge({
                        Chest = {
                            ChestTreeInfo = {
                                ChestInfo = {
                                    [index + 1] = {
                                        Time = Time,
                                    }
                                },
                            },
                        }
                    })
                end 
                --}}}
            elseif tp == 3 or tp == '3' then
                --{{{
                local MiniBean = extra.value and tonumber(extra.value)
                if MiniBean and MiniBean > 0 then 
                    self:minibean_add(MiniBean)
                    table.insert(itemlist, {const.ITEM_ID_MINI_BEAN, MiniBean})
                end 
                --}}}
            elseif tp == 4 or tp == '4' then
                --‘4’=>’原地复活’,
            elseif tp == 5 or tp == '5' then
                --‘5’=>’刷新商人道具’,
            elseif tp == 6 or tp == '6' then
                --‘6’=>’完成一次分享领取迷你豆’, {{{
                self.today:set('share.click', (self.today:get('share.click') or 0) + 1)
                self.week:set('share.click', (self.week:get('share.click') or 0) + 1)
                --}}}
            else

            end 
            --}}}
        else
            --{{{
            local bonus = position_cfg 

            local channel_id = bonus and bonus.channel_id or 0
            local reward_num_add = 0
            local ApiID = self.Account.ApiID
            if type(channel_id) == 'number' then 
                if  (channel_id == 0 or channel_id == ApiID) then 
                    reward_num_add = (bonus and bonus.reward_num_add or 0) * (finish_info.count or 0)
                end 
            elseif type(channel_id) == 'string' then
                local utils = self.utils
                local list = utils.split(channel_id, ',')
                if list and #list > 0 then 
                    for i, v in ipairs (list) do 
                        if v == tostring(ApiID) then 
                            reward_num_add = (bonus and bonus.reward_num_add or 0) * (finish_info.count or 0)
                            break
                        end 
                    end 
                    
                end 
            else
            end 



            --local reward_num_add = (bonus and bonus.reward_num_add or 0) * (finish_info.count or 0)

            local adsense_effect = bonus and bonus.adsense_effect
            if adsense_effect then 
                --{{{
                if adsense_effect == 2 then 
                    ---- 效果（1减时间、2领取物品）
                    local id = bonus.reward_id
                    local num = (bonus.reward_num or 0) + reward_num_add
                    if id and num then 
                        self:item_add(id, num)
                        table.insert(itemlist, {id, num})
                    end 
                elseif adsense_effect == 1 then
                    --减时间
                    --‘2’=>’缩短果实成长时间(秒)’, 哪个果实??? {{{
                    local index = other and other['fruitIndex']
                    local JianShao = bonus.reward_num + reward_num_add
                    if index and JianShao then 
                        local now = self.now
                        local Chest = self.Chest
                        local ChestInfo = Chest and Chest.ChestTreeInfo and Chest.ChestTreeInfo.ChestInfo
                        local istable = self.istable
                        local Time = ChestInfo and ChestInfo[istable and (index + 1) or index].Time
                        Time = Time - JianShao
                        if Time <= now then Time = now end 
                        self:merge({
                            Chest = {
                                ChestTreeInfo = {
                                    ChestInfo = {
                                        [index + 1] = {
                                            Time = Time,
                                        }
                                    },
                                },
                            }
                        })
                    end 
                    --}}}
                elseif adsense_effect == 3 then
                    --{{{
                    self.today:set('share.click', (self.today:get('share.click') or 0) + (bonus.reward_num or 1) + reward_num_add)
                    self.week:set('share.click', (self.week:get('share.click') or 0) + (bonus.reward_num or 1) + reward_num_add)
                    --}}}
                else
                end 
                --}}}
            end 
            --}}}
        end 

        self:ctxput('ad.finish.itemlist', itemlist)




        finish_info.count = (finish_info.count or 0) + 1
        finish_info.ts = self.now

        finish_info.time_interval = position_cfg and position_cfg.time_interval or nil

        today:set('ad.position.info', ad_position_info)
        if valid then ad_position_info.valid = valid end 

        return ErrorCode.OK, position_cfg
        --}}}
    end,

    --广告是不是正在冷却
    ad_check_colding = function (self, position_id)
        --{{{
        local today = self.today
        local ad_position_info = today:get('ad.position.info') 
        if not ad_position_info or not ad_position_info[position_id] or not ad_position_info[position_id]['finish'] then return false end 
        local now = self.now
        return ad_position_info[position_id]['finish'].ts + (ad_position_info[position_id].time_interval or ad_position_info[position_id]['finish'].time_interval) >= now
        --}}}
    end,



    ad_show_count = function (self, position_id)
        --{{{
        --}}}
    end,

    -- }}}

    --{{{ avatar 相关
    --{{{ avatar
    --[[
    leveldb = {
        avatar = {
            wish = {
                id1,
                id2,
            },
            seat = {
                --坑位, 套装
                seatid = xxx, 当前坑位
                info = {
                    [tostring(坑位ID)] = {
                        status = 'init', -- init, 初始化, used已经使用了
                        name = xxxx,
                        scale = xx,
                        skin = {
                            [tostring(部位ID)] =  xxx.xxx,  -- 规则 AuthorUin.ModelID
                        }, 
                        data = {
                            [tostring(部位ID)] = {...}  --自定义的数据
                        },
                    },
                }
            },
            default = { --默认avatar skin配置
                {
                },
                {
                },
                ...
            },
            cache = {  --cache一些必要信息, 客户端能够快速显示
                {
                cfg = { ... },
                skin = { ... },
                },
                ...
            },
        },
    },
    --]]

    --}}}

    -- avatar seat 坑位 {{{

    avatar_seat_init = function (self)
        --{{{
        local AvatarSeat = self.AvatarSeat
        for seatid, c in pairs(AvatarSeat) do
            if type(c) == 'table' then 
                if c.CostType == 0 and c.Num == 0 then 
                    if not self:avatar_seat_has(seatid) then 
                        self:avatar_seat_reset(seatid)
                    end 
                end 
            end 
        end 
        return ErrorCode.OK
        --}}}
    end,

    avatar_seat_current = function (self)
        --{{{
        local leveldb = self.leveldb
        local avatar = leveldb and leveldb.avatar
        local seat = avatar and avatar.seat
        return seat and seat.seatid or nil
        --}}}
    end,
    avatar_current_skin_list = function (self)
        --{{{
        local t = {}
        local seatid = self:avatar_seat_current()
        if seatid then 
            local seat = self:avatar_seat_get(seatid)
            local skin = seat and seat.skin
            local m = {}
            if skin then 
                for k, v in pairs(skin) do
                    local part = tonumber(k)
                    if type(v) == 'table' then 
                        m[part] = {v.AuthorUin, v.ModelID}
                    else
                        local uin, modelid = v:match('(%d+)%.(%d+)')
                        if uin and modelid then 
                            uin = tonumber(uin)
                            modelid = tonumber(modelid)
                            m[part] = {uin, modelid}
                        end 
                    end 
                end 
            end 
            for i = 1, 10 do table.insert(t, m[i] or {0, 0}) end 
        else
            --for i = 1, 10 do table.insert(t, {0, 0}) end 
        end 
        return t
        --}}}
    end,

    avatar_cache_get = function (self)
        --{{{
        local leveldb = self.leveldb
        local avatar = leveldb and leveldb.avatar
        return avatar and avatar.cache or nil
        --}}}
    end,

    avatar_get = function (self)
        --{{{
        local leveldb = self.leveldb
        return leveldb and leveldb.avatar
        --}}}
    end,


    avatar_seat_list = function (self)
        --{{{
        local leveldb = self.leveldb
        local avatar = leveldb and leveldb.avatar
        local seat = avatar and avatar.seat
        local info = seat and seat.info
        local list = {}
        if not info then return list end 
        local AvatarSeat = self.AvatarSeat
        local utils = self.utils
        local Account = self.Account
        local CltVersion = Account.CltVersion
        local env = self.utils and self.utils.env or 0

        for k, v in pairs(info) do
            -- ok ??? {{{
            local ok = true
            local seatid = tonumber(k)
            local c = AvatarSeat[seatid]
            if type(c) == 'table' then 
                do --{{{ 
                    local CloseEnv = c.CloseEnv
                    if type(CloseEnv) == 'string' and CloseEnv ~= '' then 
                        local CloseEnvList = utils.split(CloseEnv, ',')
                        if CloseEnvList and CloseEnvList[1] then 
                            for _, Env in ipairs (CloseEnvList) do 
                                if tostring(env) == Env then 
                                    ok = false
                                    break
                                end 
                            end 
                        end 

                    end 
                end --}}}

                do --{{{ 
                    if ok and type(c.CltVersion) == 'string' and c.CltVersion ~= '' then 
                        local a, b, c = c.CltVersion:match('(%d+)%.(%d+)%.(%d+)')
                        c = c or '0'
                        if a and b and c then 
                            local ver = (tonumber(a) * 256 * 256) + tonumber(b) * 256 + tonumber(c)
                            if CltVersion < ver then 
                                ok = false
                            end 
                        end
                    end 
                end --}}}

            else
                ok = false
            end 

            -- }}}
            if ok then 
                table.insert(list, seatid)
            end 
        end 
        table.sort(list, function (a, b)
            local aa = info[tostring(a)]
            local bb = info[tostring(b)]
            --部件是空的放后面
            if aa.status == 'init' and bb.status ~= 'init' then return false end 
            if bb.status == 'init' and aa.status ~= 'init' then return true end 

            return (aa.ts or 0) < (bb.ts or 0)
        end )
        return list
        --}}}
    end,

    avatar_seat_has = function (self, seatid)
        --{{{
        local leveldb = self.leveldb
        local avatar = leveldb and leveldb.avatar
        local seat = avatar and avatar.seat
        return  seat and seat.info and seat.info[tostring(seatid)] and true or false
        --}}}
    end,
    avatar_seat_get = function (self, seatid)
        --{{{
        local leveldb = self.leveldb
        local avatar = leveldb and leveldb.avatar
        local seat = avatar and avatar.seat
        local info = seat and seat.info and seat.info[tostring(seatid)] or nil
        if type(info) == 'table' and type(info.skin) == 'table' then 
            for k, v in pairs(info.skin) do
                if type(v) == 'string' then 
                    local author_uin, modelid = v:match('(%d+)%.(%d+)')
                    if author_uin and modelid then 
                        info.skin[k] = {
                            AuthorUin = tonumber(author_uin),
                            ModelID = tonumber(modelid),
                        }
                    end 
                end 
            end 
        end 
        return info
        --}}}
    end,

    --获取一个空的空位
    avatar_seat_get_freeone = function (self)
        --{{{
        local leveldb = self.leveldb
        local avatar = leveldb and leveldb.avatar
        local seat = avatar and avatar.seat
        local info = seat and seat.info
        if info then 
            for k, v in pairs(info) do
                if v.status == 'init' then 
                    return k
                end 
            end 
        end 

        return nil
        --}}}
    end,

    --找个空位解锁, 总共20个位子, 满了就没有位置了
    avatar_seat_to_unlock = function (self)
        --{{{
        local AvatarSeat = self.AvatarSeat
        local list = {}
        for k, v in pairs(AvatarSeat) do 
            if type(v) == 'table' and v.ID then table.insert(list, v) end 
        end 
        table.sort(list, function (a, b)
            return a.ID < b.ID
        end )
        for i, v in ipairs (list) do 
            if not self:avatar_seat_has(v.ID) then 
                return v.ID
            end 
        end 
        return nil
        --}}}
    end,

    --有足够的空白空位用来解锁
    avatar_seat_enough = function (self, num)
        --{{{
        local AvatarSeat = self.AvatarSeat
        local empty = 0
        local list = {}
        for k, v in pairs(AvatarSeat) do 
            if type(v) == 'table' and v.ID then 
                if not self:avatar_seat_has(v.ID) then 
                    empty = empty + 1
                end 
            end 
        end 
        return empty >= num
        --}}}
    end,

    -- cache_skin 是个skin列表
    avatar_seat_use = function (self, seatid, cache_skin_cfg_list)
        --{{{
        self:skin_takeoff() -- 把原来的皮肤脱了

        -- 把avatar皮肤穿上

        self:merge({
            leveldb = {
                avatar = {
                    seat = {
                        seatid = seatid
                    },
                },
            },
        })

        --{{{
        local leveldb = self.leveldb
        local avatar = leveldb and leveldb.avatar
        if avatar and avatar.cache then avatar.cache = nil end 
        --}}}
        if type(cache_skin_cfg_list) == 'table' then 
            --{{{
            self:merge({
                leveldb = {
                    avatar = {
                        cache = cache_skin_cfg_list,
                    },
                },
            })
            --}}}
        end 

        return ErrorCode.OK, cache_skin_cfg_list
        --}}}
    end,
    avatar_seat_takeoff = function (self, seatid)
        --{{{
        local leveldb = self.leveldb
        local avatar = leveldb and leveldb.avatar
        local seat = avatar and avatar.seat
        seat.seatid = nil
        if avatar and avatar.cache then avatar.cache = nil end 

        self:merge({
            leveldb = {
                avatar = {
                    seat = {
                        seatid = nil
                    },
                },
            },
        })
        return ErrorCode.OK
        --}}}
    end,

    -- 解锁坑位
    avatar_seat_unlock = function (self, seatid)
        --{{{
        local cfg = self.AvatarSeat[seatid]
        local CostType = cfg.CostType
        if CostType == 1 then self:minibean_rm(cfg.Num) end 
        if CostType == 2 then self:minicoin_rm(cfg.Num) end 

        self:avatar_seat_reset(seatid)

        return ErrorCode.OK
        --}}}
    end,

    -- 清空一个坑位
    avatar_seat_reset = function (self, seatid, ts)
        --{{{
        local leveldb = self.leveldb
        local avatar = leveldb and leveldb.avatar
        local seat = avatar and avatar.seat
        local info = seat and seat.info
        if info and info[tostring(seatid)] then info[tostring(seatid)] = nil end 
        if seat and seat.seatid == seatid then seat.seatid = nil end 
        self:merge({
            leveldb = {
                avatar = {
                    seat = {
                        info = {
                            [tostring(seatid)] = {
                                status = 'init',
                                name = 'default',
                                scale = 1, 
                                ts = ts,
                            },
                        },
                    },
                },
            },
        })
        return ErrorCode.OK
        --}}}
    end,

    avatar_seat_reset_keep_seatid = function (self, seatid)
        --{{{
        local leveldb = self.leveldb
        local avatar = leveldb and leveldb.avatar
        local seat = avatar and avatar.seat
        local info = seat and seat.info
        local seatinfo = info and info[tostring(seatid)]
        local ts = seatinfo and seatinfo.ts or self.now
        if seatinfo then info[tostring(seatid)] = nil end 

        self:merge({
            leveldb = {
                avatar = {
                    seat = {
                        info = {
                            [tostring(seatid)] = {
                                status = 'init',
                                name = 'default',
                                scale = 1, 
                                ts = ts,
                            },
                        },
                    },
                },
            },
        })
        return ErrorCode.OK
        --}}}
    end,


    -- 保存坑位配置
    avatar_seat_save = function (self, seatid, user_define_config)
        --{{{
        self:avatar_seat_reset_keep_seatid(seatid)
        self:merge({
            leveldb = {
                avatar = {
                    seat = {
                        info = {
                            [tostring(seatid)] = user_define_config
                        },
                    },
                },
            },
        })


        self:merge({
            leveldb = {
                avatar = {
                    seat = {
                        info = {
                            [tostring(seatid)] = {
                                status = 'used',
                            }
                        },
                    },
                },
            },
        })


        return ErrorCode.OK
        --}}}
    end,

    --}}}

    --{{{ avatar skin

    avatar_skin_buy = function (self, author_uin, modelid, cfg, skin)
        --{{{
        local CostType = cfg.CostType
        if CostType and CostType > 0 then 
            if CostType == 1 then 
                --{{{
                local ItemID = cfg.ItemID
                local num = self:item_num(ItemID)
                if num < cfg.Num then 
                    local diff = cfg.Num - num
                    local minicoin = diff * cfg.ExchangeRate
                    self:item_rm(ItemID, num)
                    self:minicoin_rm(minicoin)
                else
                    self:item_rm(ItemID, cfg.Num)
                end 
                --}}}
            elseif CostType == 2 then
                self:minicoin_rm(cfg.Num)
            elseif CostType == 3 then
                self:item_rm(cfg.ItemID, cfg.Num)
            elseif CostType == 4 then
                self:minibean_rm(cfg.Num)
            elseif CostType == 5 then
                --{{{
                local ItemID = cfg.ItemID
                local num = self:item_num(ItemID)
                if num < cfg.Num then 
                    local diff = cfg.Num - num
                    local minibean = diff * cfg.ExchangeRate
                    self:item_rm(ItemID, num)
                    self:minibean_rm(minibean)
                else
                    self:item_rm(ItemID, cfg.Num)
                end
                --}}}
            else
            end
        end 
        return ErrorCode.OK, cfg
        --}}}
    end,

    --}}}

    --{{{ avatar wish 
    avatar_wish_list = function (self)
        --{{{
        local leveldb = self.leveldb
        return leveldb and leveldb.avatar and leveldb.avatar.wish or {}
        --}}}
    end,
    avatar_wish_add = function (self, id)
        --{{{
        local leveldb = self.leveldb
        local list = leveldb and leveldb.avatar and leveldb.avatar.wish or {}
        self:merge({
            leveldb = {
                avatar = {
                    wish = {
                        [#list + 1] = id,
                    },
                },
            },
        })
        return ErrorCode.OK
        --}}}
    end,
    avatar_wish_rm = function (self, id)
        --{{{
        local leveldb = self.leveldb
        local list = leveldb and leveldb.avatar and leveldb.avatar.wish or {}
        for i, v in ipairs (list) do 
            if v == id then 
                table.remove(list, i)
            end 
        end 
        self:merge({ leveldb = { }, })
        return ErrorCode.OK
        --}}}
    end,
    --}}}

    --}}}


    --{{{ developer 开发者相关
    --[[{{{
    leveldb = {
        developer = {
        },
    },
    --}}}]]

    --地图内购 {{{

    dev_item_buy = function (self, info, other, order)
        --{{{
        local const = self.const
        if type(order) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR, '内购的订单信息不正确' end 
        local CostItemID = order.CostItemID
        if type(CostItemID) ~= 'number' or CostItemID <= 0 then return ErrorCode.PRECHECK_TYPE_ERROR, '内购的订单的类型不正确' end 

        if CostItemID ~= const.ITEM_ID_MINI_BEAN and CostItemID ~= const.ITEM_ID_MINI_COIN then 
            return ErrorCode.PRECHECK_TYPE_ERROR, '内购的消耗当前仅支持迷你币和迷你豆, 其他道具不支持'
        end 

        local CostPrice = order.CostPrice
        if type(CostPrice) ~= 'number' or CostPrice <= 0 then return ErrorCode.PRECHECK_TYPE_ERROR, '内购的订单的单价不正确' end 

        --扣钱呗 
        if self:item_enough(CostItemID, CostPrice * info.ItemNum) == false then return ErrorCode.PRECHECK_ITEM_NOT_ENOUGH, '地图内购,钱不够' end 

        local code = self:item_rm(CostItemID, CostPrice * info.ItemNum)
        if code ~= ErrorCode.OK then return code end 

        --{{{ 钱扣了, 服务器会记录扣了前,但是没有完成的订单, 避免一直扣钱不给道具 --}}}

        return ErrorCode.OK
        --}}}
    end,

    --}}}

    --{{{ 开发者

    order_moneyback_request = function (self, order)
        --{{{
        if type(order) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单应该是一个table' end 
        if type(order.seq) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的序号应该是个number' end 
        if type(order.ItemID) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的ItemID应该是number' end 
        if type(order.CreateTime) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的CreateTime应该是number' end 

        local leveldb = self.leveldb
        leveldb.developer = leveldb.developer or {}
        leveldb.developer.moneyback = leveldb.developer.moneyback or {}
        local num = #leveldb.developer.moneyback
        if num >= 10 then return ErrorCode.FAILED, '退单超过上限了' end 
        local key = string.format('%d.%d.%d', order.seq, order.ItemID, order.CreateTime)
        for i = 1, num do
            if leveldb.developer.moneyback[i][1] == key then 
                return ErrorCode.OK
            end 
        end 
        table.insert(leveldb.developer.moneyback, {key, 0})
        self:markdirty('leveldb')
        return ErrorCode.OK
        --}}}
    end,

    order_moneyback_confirm = function (self, order)
        --{{{
        if type(order) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单应该是一个table' end 
        if type(order.seq) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的序号应该是个number' end 
        if type(order.ItemID) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的ItemID应该是number' end 
        if type(order.CreateTime) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的CreateTime应该是number' end 

        local leveldb = self.leveldb
        leveldb.developer = leveldb.developer or {}
        leveldb.developer.moneyback = leveldb.developer.moneyback or {}
        local num = #leveldb.developer.moneyback
        local key = string.format('%d.%d.%d', order.seq, order.ItemID, order.CreateTime)
        for i = 1, num do
            if leveldb.developer.moneyback[i][1] == key then 
                table.remove(leveldb.developer.moneyback, i)
                break
            end 
        end 
        self:markdirty('leveldb')
        return ErrorCode.OK
        --}}}
    end,

    order_moneyback_execute = function (self, order)
        --{{{
        if type(order) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单应该是一个table' end 
        if type(order.seq) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的序号应该是个number' end 
        if type(order.ItemID) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的ItemID应该是number' end 
        if type(order.ItemNum) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的ItemNum应该是number' end 
        if type(order.CreateTime) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的CreateTime应该是number' end 

        local leveldb = self.leveldb
        leveldb.developer = leveldb and leveldb.developer
        local moneyback = leveldb.developer and leveldb.developer.moneyback 
        if not moneyback then return ErrorCode.OK end 
        local num = #moneyback
        local key = string.format('%d.%d.%d', order.seq, order.ItemID, order.CreateTime)
        for i = 1, num do
            if moneyback[i][1] == key and (moneyback[i][2] or 0) ~= 1 then 
                --退款 修改状态
                self:item_add(order.ItemID, order.ItemNum)
                moneyback[i][2] = 1 -- 表示钱已经扣了
                self:markdirty('leveldb')
                return ErrorCode.OK
            end 
        end 
        return ErrorCode.OK
        --}}}
    end,

    order_moneyback_flushlist = function (self)
        local list = {}
        --{{{
        local leveldb = self.leveldb
        leveldb.developer = leveldb and leveldb.developer
        local moneyback = leveldb.developer and leveldb.developer.moneyback 
        if not moneyback then return list end 
        local num = #moneyback
        local Uin = self.Uin
        for i = 1, num do
            if (moneyback[i][2] or 0) == 1 then 
                local key = moneyback[i][1]
                local seq, ItemID, CreateTime = key:match('(%d+)%.(%d+)%.(%d+)')
                table.insert(list, {
                    seq = tonumber(seq),
                    CreateTime = tonumber(CreateTime),
                    CostItemID = tonumber(ItemID),
                    BuyerUin = Uin,
                })
            end 
        end 
        --}}}
        return list
    end,
    order_moneyback_clean = function (self, force)
        --{{{
        local leveldb = self.leveldb
        leveldb.developer = leveldb and leveldb.developer
        local moneyback = leveldb.developer and leveldb.developer.moneyback 
        if not moneyback then return ErrorCode.OK end 
         
        local num = #moneyback
        if num <= 0 then return ErrorCode.OK end 
        for i = num, 1 do
            if (force and force == true) or (moneyback[i][2] or 0) == 1 then table.remove(moneyback, i) end 
        end

        self:markdirty('leveldb')
        return ErrorCode.OK
        --}}}
    end,
    order_moneyback_remove = function (self, key)
        --{{{
        if type(key) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR end 
        local leveldb = self.leveldb
        leveldb.developer = leveldb and leveldb.developer
        local moneyback = leveldb.developer and leveldb.developer.moneyback 
        if not moneyback then return ErrorCode.OK end 
         
        local num = #moneyback
        if num <= 0 then return ErrorCode.OK end 
        for i = num, 1 do
            if moneyback[i][1] == key then table.remove(moneyback, i) end 
        end
        self:markdirty('leveldb')
        return ErrorCode.OK
        --}}}
    end,

    --[[{{{
    leveldb = {
        developer = {
            drawout = {
                minicoin = {
                },
                minibean = {
                },
            },
        },
    },
    --}}}]]
    order_drawout_execute = function (self, order)
        --{{{
        if type(order) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单应该是一个table' end 
        if type(order.seq) ~= 'number' and type(order.seq) ~= 'string' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的序号应该是个number or string' end 
        if type(order.ItemID) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的ItemID应该是number' end 
        if type(order.ItemNum) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的ItemNum应该是number' end 
        local const = self.const

        local leveldb = self.leveldb
        leveldb.developer = leveldb.developer or {}
        leveldb.developer.drawout = leveldb.developer.drawout or {}
        local drawout = leveldb.developer.drawout 
        if order.ItemID == const.ITEM_ID_MINI_COIN then 
            --{{{
            drawout.minicoin = drawout.minicoin or {}
            for i, v in ipairs (drawout.minicoin) do 
                if v == order.seq then 
                    --说明, 这个单子已经加过了
                    return ErrorCode.OK
                end 
            end 
            do --{{{ 执行到这里, 说明这个单子没有加过
                self:item_add(order.ItemID, order.ItemNum)
                table.insert(drawout.minicoin, order.seq)
            end --}}}
            --}}}
        elseif order.ItemID == const.ITEM_ID_MINI_BEAN then
            --{{{
            drawout.minibean = drawout.minibean or {}
            for i, v in ipairs (drawout.minibean) do 
                if v == order.seq then 
                    --说明, 这个单子已经加过了
                    return ErrorCode.OK
                end 
            end 
            do --{{{ 执行到这里, 说明这个单子没有加过
                self:item_add(order.ItemID, order.ItemNum)
                table.insert(drawout.minibean, order.seq)
            end --}}}
            --}}}
        else
            return ErrorCode.FAILED
        end 
        self:markdirty('leveldb')
        return ErrorCode.OK
        --}}}
    end,
    -- 提交确认了, logic服已经收到开发者服务的OK消息, 可以清理下本地的状态了
    order_drawout_confirm = function (self, order)
        --{{{
        if type(order) ~= 'table' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单应该是一个table' end 
        if type(order.seq) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的序号应该是个number' end 
        if type(order.ItemID) ~= 'number' then return ErrorCode.PRECHECK_TYPE_ERROR, '订单的ItemID应该是number' end 
        local const = self.const
        local leveldb = self.leveldb
        leveldb.developer = leveldb.developer or {}
        leveldb.developer.drawout = leveldb.developer.drawout or {}
        local drawout = leveldb.developer.drawout 
        if order.ItemID == const.ITEM_ID_MINI_COIN then 
            --{{{
            drawout.minicoin = drawout.minicoin or {}
            for i, v in ipairs (drawout.minicoin) do 
                if v == order.seq then 
                    table.remove(drawout.minicoin, i)
                    break
                end 
            end 
            --}}}
        elseif order.ItemID == const.ITEM_ID_MINI_BEAN then
            --{{{
            drawout.minibean = drawout.minibean or {}
            for i, v in ipairs (drawout.minibean) do 
                if v == order.seq then 
                    table.remove(drawout.minibean, i)
                    break
                end 
            end 
            --}}}
        else
            return ErrorCode.FAILED
        end
        self:markdirty('leveldb')
        return ErrorCode.OK
        --}}}
    end,
    order_drawout_clean = function (self)
        --{{{
        local const = self.const
        local leveldb = self.leveldb
        if leveldb.developer and leveldb.developer.drawout then 
            local drawout = leveldb.developer.drawout 
            if drawout.minicoin then drawout.minicoin = {} end 
            if drawout.minibean then drawout.minibean = {} end 
            self:markdirty('leveldb')
        end 
        return ErrorCode.OK
        --}}}
    end,
    order_drawout_flushlist = function (self)
        local list = {}
        --{{{
        local leveldb = self.leveldb
        leveldb.developer = leveldb and leveldb.developer
        local drawout = leveldb.developer and leveldb.developer.drawout
        if not drawout then return list end 
        if drawout.minicoin then 
            for i, v in ipairs (drawout.minicoin) do table.insert(list, v) end 
        end 
        if drawout.minibean then 
            for i, v in ipairs (drawout.minibean) do 
                table.insert(list, v)
            end 
        end 
        --}}}
        return list
    end,

    --}}}

    --}}}

    --}}}

    --homesvr 业务逻辑{{{
    -- chest {{{
    chest_open = function (self, index)
        --{{{
        local now = self.now
        local const = self.const
        local Chest = self.Chest
        local online_def = self.online_def
        local WaterDef = online_def.WaterDef
        local ChestDef = online_def.ChestDef
        local ChestTreeDef = online_def.ChestTreeDef

        local ChestTreeInfo = Chest.ChestTreeInfo
        local ChestInfo = ChestTreeInfo.ChestInfo
        local ChestNum = ChestTreeInfo.ChestNum
        local istable = self.istable
        local theone = istable and ChestInfo[index + 1] or ChestInfo[index]

        local chestcfg = ChestDef[theone.Type]
        local WaterLevel = ChestTreeInfo.WaterLevel
        local water_cfg = WaterDef[WaterLevel]
        local TimeRate = water_cfg.TimeRate

        --花费 {{{
        local GoldChestNum = ChestTreeDef[ChestTreeInfo.Level].GoldChestNum
        local mianfei = true
        for i = GoldChestNum + (istable and 1 or 0), (istable and ChestNum or (ChestNum - 1)) do
            if ChestInfo[i].Status == const.CHEST_STATUS_TIME then 
                mianfei = false
                break
            end 
        end
        if not mianfei then 
            self:minibean_rm(chestcfg.OpenCost)
        end 
        --}}}

        --修改状态和成熟时间{{{
        local Time = math.floor(chestcfg.GrowTime * (TimeRate/100)) + now
        self:merge({
            Chest = {
                ChestTreeInfo = {
                    ChestInfo = {
                        [index + 1] = {
                            Status = const.CHEST_STATUS_TIME,
                            Time = Time,
                        }
                    }
                },
            },
        })
        --}}}

        return ErrorCode.OK
        --}}}
    end,
    --[[{{{
    <struct name="ChestGiftDef" primarykey="Type"  desc="宝箱奖励定义表" version="37">
    <entry name="Type" type="int" desc="类型" bindmacrosgroup="CHEST_TYPE" />
    <entry name="MiniBean" type="int" desc="迷你豆" />
    <entry name="MiniBeanProb" type="int" desc="迷你豆概率" />
    <entry name="TreeExp" type="int" desc="宝箱树经验" />
    <entry name="TreeExpProb" type="int" desc="宝箱树经验概率" />
    <entry name="ProbItemNum" type="int" desc="奖励的物品种类数量" />
    <entry name="ProbItem" type="ItemInfo" count="MAX_CHEST_PROB_ITEM" extendtotable="true" desc="奖励" refer="ProbItemNum" />
    </struct>
    --}}}]]
    chest_speedup = function (self, index, seed, list)
        --{{{
        local now = self.now
        self:randomseed(seed)
        local const = self.const
        local Chest = self.Chest
        local ChestTreeInfo = Chest.ChestTreeInfo
        local ChestInfo = ChestTreeInfo.ChestInfo
        local ChestNum = ChestTreeInfo.ChestNum
        local online_def = self.online_def
        local ChestDef = online_def.ChestDef
        local istable = self.istable
        local theone = istable and ChestInfo[index + 1] or ChestInfo[index]
        --花费 {{{
        local chestcfg = ChestDef[theone.Type]
        local TimeLeft = theone.Time - now
        local MiniBeanCost = chestcfg.SpeedCost * math.ceil(TimeLeft/600)
        self:logput('chesttype', theone.Type)
        self:minibean_rm(MiniBeanCost)
        --}}}

        --抽奖 {{{

        if list then 
            --如果list已经存在了, 那么是客户端的, 虽然抽奖没啥用, 但是还是抽一次, 确保后面的随机数是一样的
            self:chest_lot(theone.Type)
        else
            --如果list 没有那么应该是服务端的, 抽一次将
            list = self:chest_lot(theone.Type)
        end 

        for i, v in ipairs (list) do 
            self:item_add(v.ItemID, v.ItemNum)
        end 
        --}}}
        -- 修改 ChestInfo{{{
        self:merge({
            Chest = {
                ChestTreeInfo = {
                    ChestInfo = {
                        [index + 1] = {
                            Time = 0,
                            Status = const.CHEST_STATUS_INIT,
                            Type = self:random_chest_type(),
                        },
                    },
                },
            },
        })
        -- }}}

        --这个数据表层要用, 但是又不需要传输网络, 所以不放到返回值, 而放到ctx里面.
        --服务端的ctx函数不做任何事情 {{{
        self:ctxput('chest.lot', {ItemList = list, Type = theone.Type})
        --}}}

        return ErrorCode.OK, seed, list
        --}}}
    end,
    chest_lot_one = function (self, index, seed, list)
        --{{{
        local now = self.now
        self:randomseed(seed)
        local const = self.const
        local online_def = self.online_def
        local ChestDef = online_def.ChestDef

        local Chest = self.Chest
        local ChestTreeInfo = Chest.ChestTreeInfo
        local ChestInfo = ChestTreeInfo.ChestInfo
        local ChestNum = ChestTreeInfo.ChestNum
        local istable = self.istable
        local theone = istable and ChestInfo[index + 1] or ChestInfo[index]
        self:logput('chesttype', theone.Type)

        --抽奖 {{{

        if list then 
            --如果list已经存在了, 那么是客户端的, 虽然抽奖没啥用, 但是还是抽一次, 确保后面的随机数是一样的
            self:chest_lot(theone.Type)
        else
            --如果list 没有那么应该是服务端的, 抽一次将
            list = self:chest_lot(theone.Type)
        end 

        for i, v in ipairs (list) do 
            self:item_add(v.ItemID, v.ItemNum)
        end 
        --}}}

        -- 修改 ChestInfo{{{
        if theone.Type == const.CHEST_TYPE_GOLDEN then 
            --金果实  {{{
            local chestcfg = ChestDef[theone.Type]
            self:minibean_rm(chestcfg.OpenCost)
            --}}}
        else
            --普通果实 {{{
            self:merge({
                Chest = {
                    ChestTreeInfo = {
                        ChestInfo = {
                            [index + 1] = {
                                Time = 0,
                                Status = const.CHEST_STATUS_INIT,
                                Type = self:random_chest_type(),
                            },
                        },
                    },
                },
            })
            --}}}
        end 
        -- }}}


        --这个数据表层要用, 但是又不需要传输网络, 所以不放到返回值, 而放到ctx里面.
        --服务端的ctx函数不做任何事情 {{{
        self:ctxput('chest.lot', {ItemList = list, Type = theone.Type})
        --}}}

        return ErrorCode.OK, seed, list
        --}}}
    end,
    chest_lot_ten = function (self, seed, list)
        --{{{
        self:randomseed(seed)
        local const = self.const
        local online_def = self.online_def
        local ChestDef = online_def.ChestDef
        local Type = const.CHEST_TYPE_GOLDEN_TEN
        local chestcfg = ChestDef[Type]
        self:logput('chesttype', Type)
        self:minibean_rm(chestcfg.OpenCost)


        --抽奖 {{{

        if list then 
            --如果list已经存在了, 那么是客户端的, 虽然抽奖没啥用, 但是还是抽一次, 确保后面的随机数是一样的
            self:chest_lot(Type)
        else
            --如果list 没有那么应该是服务端的, 抽一次将
            list = self:chest_lot(Type)
        end 

        for i, v in ipairs (list) do 
            self:item_add(v.ItemID, v.ItemNum)
        end 
        --}}}

        --这个数据表层要用, 但是又不需要传输网络, 所以不放到返回值, 而放到ctx里面.
        --服务端的ctx函数不做任何事情 {{{
        self:ctxput('chest.lot', {ItemList = list, Type = Type})
        --}}}

        return ErrorCode.OK, seed, list
        --}}}
    end,


    chest_update = function (self, seed)
        --{{{
        self:debug('chest_update seed = ', seed)
        self:randomseed(seed)
        local now = self.now
        local Chest = self.Chest
        local const = self.const
        local ChestTreeInfo = Chest.ChestTreeInfo
        if ChestTreeInfo.ChestNum == 0 then 
            self:chest_init()
        end
        self:randomseed(seed)
        self:chest_update_water()
        self:randomseed(seed)
        self:chest_update_tree()
        self:randomseed(seed)
        self:chest_update_baoxiang()
        self:randomseed(seed)
        self:chest_update_trader()

        local LastEffectWaterLevel = ChestTreeInfo.LastEffectWaterLevel

        if LastEffectWaterLevel ~= ChestTreeInfo.WaterLevel then 
            --重新计算果实成熟时间
            local istable = self.istable
            local online_def = self.online_def
            local WaterDef = online_def.WaterDef
            local ChestInfo = ChestTreeInfo.ChestInfo
            local lastcfg = WaterDef[LastEffectWaterLevel]
            local cfg = WaterDef[ChestTreeInfo.WaterLevel]
            if lastcfg then 
                local ChestNum = ChestTreeInfo.ChestNum
                for i = 1, ChestNum do
                    --{{{
                    local info = ChestInfo[istable and i or (i - 1)]
                    if info.Status == const.CHEST_STATUS_TIME then 
                        local iLeft = info.Time - now
                        if iLeft > 0 then 
                            iLeft = math.floor(iLeft/(lastcfg.TimeRate/100))
                            iLeft = math.floor(iLeft * cfg.TimeRate/100)
                            self:merge({
                                Chest = {
                                    ChestTreeInfo = {
                                        ChestInfo = {
                                            [i] = {
                                                Time = now + iLeft
                                            }
                                        },
                                    },
                                },
                            })
                        end 
                    end 
                    --}}}
                end 
                self:merge({
                    Chest = {
                        ChestTreeInfo = {
                            LastEffectWaterLevel = ChestTreeInfo.WaterLevel,
                        },
                    },
                })
            end 
        end 

        return ErrorCode.OK, seed
        --}}}
    end,

    --领取宝箱
    chest_lingqu_baoxiang = function (self)
        --{{{
        local HomeLevelLoveDef = self:get_homelevellovedef()
        local id = self.leveldb.chest.baoxiang.id
        local def = HomeLevelLoveDef.ID2Def[id]
        local Type = def.Type
        local Level = def.Level
        local JiangLiID = def.InvolvedID

        if Type == 0 then 
            --普通物品
            self:item_add(JiangLiID, 1)

        elseif Type == 1 then 
            --解锁道具 {{{
            local ItemUnlockDef = self:get_itemunlockdef()
            local FlagPos = ItemUnlockDef.itemid2flagpos[JiangLiID]
            self:flagpos_set(FlagPos)
            --}}}
        elseif Type == 2 then
            --角色 {{{
            self:gm_role_upgrade(JiangLiID)
            --}}}
        elseif Type == 3 then
            --皮肤{{{
            self:skin_add(JiangLiID, 3)
            --}}}
        elseif Type == 4 then
            --坐骑{{{
            self:rider_add(JiangLiID, Level)
            --}}}
        else
        end 
        --{{{
        self:merge({
            leveldb = {
                chest = {
                    baoxiang = {
                        status = 'yilingqu',
                        tick = 0,
                        history = {
                            [tostring(id)] = 'ok',
                        },
                    },
                },
            },
        })
        --}}}

        self:chest_update_baoxiang()
        return ErrorCode.OK
        --}}}
    end,

    chest_bonus = function (self, list)
        --{{{
        local HomeAwardDef = self.HomeAwardDef and self.HomeAwardDef[1]

        if not list then 
            list = {}
            local idx = 0
            while true do 
                idx = idx + 1
                local ItemID = HomeAwardDef['ItemID' .. idx]
                local ItemNum = HomeAwardDef['ItemNum' .. idx]
                if ItemID and ItemID then
                    table.insert(list, {ItemID, ItemNum})
                    --self:item_add(ItemID, ItemNum)
                else
                    break
                end 
            end 
        end 
        for i, v in ipairs (list) do 
            self:item_add(v[1], v[2])
        end 

        self:merge({
            leveldb = {
                chest = {
                    bonus_status = 'yilingqu', -- 已领取
                },
            },
        })

        if self.isclient then 
            self:ctxclear('chest.bonus')
            self:ctxput('chest.bonus', list)
        end

        return ErrorCode.OK, list
        --}}}
    end,
    check_chest_bonus = function (self)
        --{{{
        local leveldb = self.leveldb

        return leveldb and leveldb.chest and leveldb.chest.bonus_status and leveldb.chest.bonus_status == 'weilingqu' or false
        --}}}
    end,

    -- }}}

    --tree {{{
    water_self = function (self, seed)
        --{{{
        local now = self.now
        self:randomseed(seed)
        local const = self.const
        local online_def = self.online_def
        local Type = const.WATER_ADD_TYPE_SELF
        local cfg = online_def.WaterAddDef[Type]

        --增加露水值 {{{
        local Chest = self.Chest
        local ChestTreeInfo = Chest.ChestTreeInfo

        local Water = ChestTreeInfo.Water + cfg.WaterAdd
        if Water > cfg.WaterMax then Water = cfg.WaterMax end 

        self:merge({
            Chest = {
                ChestTreeInfo = {
                    Water = Water
                },
            },
        })
        --}}}

        --浇水获得的经验呢, 迷你豆
        local action = const.CHEST_TREE_ACTION_WATER_SELF_ADD
        local visitcfg = online_def.VisitDef[action]
        --chest tree exp{{{
        self:item_add(const.ITEM_ID_TREE_EXP, visitcfg.Exp)
        --}}}

        --迷你豆?  {{{
        if visitcfg.MiniBeanProb > 0 and visitcfg.MiniBean > 0 then 
            local random = self:random(1, 100)
            if random <= visitcfg.MiniBeanProb then 
                self:minibean_add(visitcfg.MiniBean)
            end 
        end 
        --}}}

        --计数 {{{
        local today = self.today
        today:set('water.self.count', (today:get('water.self.count') or 0) + 1)
        --}}}

        --因为改变了 chest  tree 的exp值, 所以update一下
        self:chest_update(seed)

        return ErrorCode.OK, seed
        --}}}
    end,

    water_other = function (self, seed)
        --{{{
        local now = self.now
        local const = self.const
        local online_def = self.online_def

        local Type = const.WATER_ADD_TYPE_OTHER
        local cfg = online_def.WaterAddDef[Type]

        local action = const.CHEST_TREE_ACTION_WATER_OTHER_ADD
        local visitcfg = online_def.VisitDef[action]

        --自己获得的东东
        --chest tree exp{{{
        self:item_add(const.ITEM_ID_TREE_EXP, visitcfg.Exp)
        --}}}

        --迷你豆?  {{{
        if visitcfg.MiniBeanProb > 0 and visitcfg.MiniBean > 0 then 
            local random = self:random(1, 100)
            if random <= visitcfg.MiniBeanProb then 
                self:minibean_add(visitcfg.MiniBean)
            end 
        end 
        --}}}

        --计数 {{{
        local today = self.today
        today:set('water.other.count', (today:get('water.other.count') or 0) + 1)
        --}}}

        --因为改变了 chest  tree 的exp值, 所以update一下
        self:chest_update(seed)

        return ErrorCode.OK, seed
        --}}}
    end,

    bug_other = function (self, seed)
        --{{{
        local now = self.now
        local const = self.const
        local online_def = self.online_def

        local Type = const.WATER_ADD_TYPE_BUG
        local cfg = online_def.WaterAddDef[Type]

        local action = const.CHEST_TREE_ACTION_BUG
        local visitcfg = online_def.VisitDef[action]

        --自己获得的东东
        --chest tree exp{{{
        self:item_add(const.ITEM_ID_TREE_EXP, visitcfg.Exp)
        --}}}

        --迷你豆?  {{{
        if visitcfg.MiniBeanProb > 0 and visitcfg.MiniBean > 0 then 
            local random = self:random(1, 100)
            if random <= visitcfg.MiniBeanProb then 
                self:minibean_add(visitcfg.MiniBean)
            end 
        end 
        --}}}

        --计数 {{{
        local today = self.today
        today:set('bug.other.count', (today:get('bug.other.count') or 0) + 1)
        --}}}

        --因为改变了 chest  tree 的exp值, 所以update一下
        self:chest_update(seed)

        return ErrorCode.OK, seed
        --}}}
    end,

    --[[{{{
    visitor = {
    Uin = Account.Uin,
    Model = Account.RoleInfo.Model,
    NickName = ffi.string(Account.RoleInfo.NickName),
    SkinID = Account.RoleInfo.SkinID,
    Credit = Account.Credit, 
    }
    --}}}]]
    water_by_other = function (self, visitor)
        --{{{
        local const = self.const
        local online_def = self.online_def
        local WaterAddDef = online_def.WaterAddDef
        local cfg = WaterAddDef[const.WATER_ADD_TYPE_OTHER]
        local Chest = self.Chest
        local ChestTreeInfo = Chest.ChestTreeInfo
        local Water = ChestTreeInfo.Water + cfg.WaterAdd
        if Water > cfg.WaterMax then Water = cfg.WaterMax end 

        --增加露水值 {{{
        self:merge({
            Chest = {
                ChestTreeInfo = {
                    Water = Water,
                },
            }
        })
        --}}}

        --增加访问日志 {{{
        local action = const.CHEST_TREE_ACTION_WATER_OTHER_ADD
        self:visit_log_add(visitor, action)
        --}}}


        return ErrorCode.OK
        --}}}
    end,
    --[[{{{
    visitor = {
    Uin = Account.Uin,
    Model = Account.RoleInfo.Model,
    NickName = ffi.string(Account.RoleInfo.NickName),
    SkinID = Account.RoleInfo.SkinID,
    Credit = Account.Credit, 
    }
    --}}}]]
    bug_by_other = function (self, visitor)
        --{{{
        local const = self.const
        local online_def = self.online_def
        local WaterAddDef = online_def.WaterAddDef
        local cfg = WaterAddDef[const.WATER_ADD_TYPE_BUG]
        local Chest = self.Chest
        local ChestTreeInfo = Chest.ChestTreeInfo
        local Water = ChestTreeInfo.Water + cfg.WaterAdd
        if Water > cfg.WaterMax then Water = cfg.WaterMax end 

        --增加露水值 {{{
        self:merge({
            Chest = {
                ChestTreeInfo = {
                    Water = Water,
                },
            }
        })
        --}}}

        --增加访问日志{{{
        local action = const.CHEST_TREE_ACTION_BUG
        self:visit_log_add(visitor, action)
        --}}}

        return ErrorCode.OK
        --}}}
    end,

    --}}}


    --}}}

    --buddy 业务逻辑{{{

    buddy_add = function (self, Uin, info)
        --{{{
        local Buddy = self.Buddy
        local BuddyList = Buddy.BuddyList

        local BuddyNum = BuddyList.BuddyNum
        local BuddyInfos = BuddyList.BuddyInfos
        local istable = self.istable

        --在添加数据前,先把这块数据清理下.
        if not istable then self:resetdata(BuddyInfos[BuddyNum]) end 

        --添加好友{{{
        self:merge({
            Buddy = {
                BuddyList = {
                    BuddyNum = BuddyNum + 1,
                    BuddyInfos = {
                        [BuddyNum + 1] = info,
                    },
                },
            },
        })
        --}}}

        return ErrorCode.OK, info
        --}}}
    end,

    buddy_rm = function (self, Uin)
        --{{{
        local Buddy = self.Buddy
        local BuddyList = Buddy.BuddyList

        local BuddyNum = BuddyList.BuddyNum
        local BuddyInfos = BuddyList.BuddyInfos

        local istable = self.istable
        for i = (istable and 1 or 0), (istable and BuddyNum or (BuddyNum - 1)) do
            if BuddyInfos[i].Uin == Uin then 
                if istable then 
                    --{{{
                    self:merge({
                        Buddy = {
                            BuddyList = {
                                BuddyNum = BuddyNum - 1,
                            },
                        },
                    })
                    table.remove(BuddyInfos, i)
                    --}}}
                else
                    --{{{
                    self:merge({
                        Buddy = {
                            BuddyList = {
                                BuddyNum = BuddyNum - 1,
                            },
                        },
                    })
                    --移动位置
                    for j = i, BuddyNum - 2 do
                        local a = BuddyInfos[j]
                        local b = BuddyInfos[j + 1]
                        self:fill(a, b)
                    end 
                    self:resetdata(BuddyInfos[BuddyNum - 1])
                    --重置最后一个数据
                    --}}}
                end 
                break
            end 
        end
        return ErrorCode.OK
        --}}}
    end,

    fans_add = function (self, Fans)
        --{{{
        local Buddy = self.Buddy
        local FansNum = Buddy.FansNum
        self:merge({
            Buddy = {
                FansNum = FansNum + 1
            },
        })
        return ErrorCode.OK
        --}}}
    end,
    fans_rm = function (self, Uin)
        --{{{
        local Buddy = self.Buddy
        local FansNum = Buddy.FansNum
        self:merge({
            Buddy = {
                FansNum = FansNum - 1
            },
        })
        return ErrorCode.OK
        --}}}
    end,

    --}}}

    --base info {{{
    update = function (self, cltinfo, svrinfo)
        --{{{
        local Account = self.Account
        self:merge({
            Account = {
                -- from client info{{{
                --ApiID = cltinfo.ApiID,
                Longitude = (type(cltinfo.Longitude) == 'number' and cltinfo.Longitude) or 0,
                Latitude = (type(cltinfo.Latitude) == 'number' and cltinfo.Latitude) or 0,
                CltVersion = cltinfo.CltVersion,
                CltType = cltinfo.CltType,
                --}}}
                LastLoginTime = svrinfo.LastLoginTime,
                LastLoginIP = svrinfo.LastLoginIP,
            }
        })
        local RoleInfo = Account.RoleInfo

        if cltinfo.RoleInfo then 
            --{{{

            if self:tostring(RoleInfo.NickName) == '' and cltinfo.RoleInfo.NickName then 
                --{{{
                self:merge({
                    Account = {
                        RoleInfo = {
                            NickName = cltinfo.RoleInfo.NickName
                        },
                    },
                })
                --}}}
            end 

            if RoleInfo.Model == 0 and cltinfo.RoleInfo.Model then 
                --{{{
                self:merge({
                    Account = {
                        RoleInfo = {
                            Model = cltinfo.RoleInfo.Model
                        },
                    },
                })
                --}}}
            end 

            --把过期的皮肤脱下来
            local SkinID = RoleInfo.SkinID
            if SkinID ~= 0 and not self:skin_has(SkinID) then 
                --{{{
                self:merge({
                    Account = {
                        RoleInfo = {
                            SkinID = 0,
                        },
                    },
                })
                --}}}
            end 
            --}}}
        end 

        if cltinfo.extra then 
            --{{{
            self:merge({
                leveldb = {
                    extra = cltinfo.extra,
                }
            })
            --}}}
        end 

        if type(svrinfo.avatar) == 'table' then 
            self:merge({
                leveldb = {
                    avatar = svrinfo.avatar,
                },
            })
        end 

        self:idcard_update_age() --更新下年龄

        self:avatar_seat_init() -- 初始化坑位


        if type(cltinfo.birthday) == 'table' then 
            self:merge({
                --{{{
                leveldb = {
                    encrypt = {
                        person = cltinfo.birthday,
                    },
                },
                --}}}
            })
        end 

        return ErrorCode.OK, svrinfo
        --}}}
    end,
    --[[{{{
        self:merge({
            leveldb = {
                encrypt = {
                    question = {{xx,xx},{xx,xx}}
                },
            },
        })

    --}}}]]

    question_set = function (self, idx, key, value)
        --{{{
        local leveldb = self.leveldb
        local question = leveldb and leveldb.encrypt and leveldb.encrypt.question or {}

        for i = 1, 2 do question[i] = question[i] or {} end 
        self:merge({
            leveldb = {
                encrypt = {
                    question = {
                        [idx] = {key, value}
                    }
                },
            },
        })
        return ErrorCode.OK
        --}}}
    end,

    question_verify = function (self, key, value)
        --{{{
        local leveldb = self.leveldb
        local question = leveldb and leveldb.encrypt and leveldb.encrypt.question 
        if not question or not question[1] then return ErrorCode.FAILED, '没有设置问题和答案' end 

        local ok = false


        for i, v in ipairs (question) do 
            if v[1] and v[2] and v[1] == key and v[2] == value then 
                ok = true
                break
            end 
        end 
        if not ok then 
            return ErrorCode.QUESTION_NOT_MATCH, '答案错误'
        end 

        return ErrorCode.OK, self.baseinfo
        --}}}
    end,

    passwd = function (self, newpasswd)
        --{{{
        local UinFlag = self.Account.UinFlag
        local const = self.const
        const.UIN_FLAG_BIND = const.UIN_FLAG_BIND or 1
        local bit = self.bit
        self:merge({
            Account = {
                UinFlag = bit.bor(UinFlag, const.UIN_FLAG_BIND),
                PasswdHash = self:gen_key(newpasswd),
                AccountBindTime = self.now,
            },
        })
        return ErrorCode.OK
        --}}}
    end,
    smscode = function (self, phonenum)
        --{{{
        return ErrorCode.OK
        --}}}
    end,
    emailcode = function (self, email)
        --{{{
        return ErrorCode.OK
        --}}}
    end,
    bindphone = function (self, phonenum, verify_code)
        --{{{

        self:merge({
            Account = {
                Phone = phonenum
            },
        })

        -- encrypt 放到加密数据里面  {{{

        self:merge({
            leveldb = {
                encrypt = {
                    Phone = phonenum,
                },
            },
        })

        -- }}}

        return ErrorCode.OK
        --}}}
    end,
    bindemail = function (self, email, verify_code)
        --{{{

        self:merge({
            Account = {
                Email = email 
            },
        })

        -- encrypt 放到加密数据里面  {{{

        self:merge({
            leveldb = {
                encrypt = {
                    Email = email,
                },
            },
        })

        -- }}}
        return ErrorCode.OK
        --}}}
    end,
    unbindphone = function (self)
        --{{{
        self:merge({
            Account = {
                Phone = ''
            },
        })
        -- encrypt 放到加密数据里面  {{{

        self:merge({
            leveldb = {
                encrypt = {
                    Phone = '',
                },
            },
        })

        -- }}}
        return ErrorCode.OK
        --}}}
    end,
    unbindemail = function (self)
        --{{{
        self:merge({
            Account = {
                Email = ''
            },
        })
        -- encrypt 放到加密数据里面  {{{

        self:merge({
            leveldb = {
                encrypt = {
                    Email = '',
                },
            },
        })

        -- }}}
        return ErrorCode.OK
        --}}}
    end,
    smsreset = function (self, phonenum, binduin)
        return ErrorCode.OK, binduin
    end,
    smsverify = function (self, phonenum, verify_code)
        return ErrorCode.OK
    end,
    emailreset = function (self, email, binduin)
        return ErrorCode.OK, binduin
    end,
    emailverify = function (self, email, verify_code)
        return ErrorCode.OK
    end,

    passwd_by_sms = function (self, Uin, newpasswd)
        return ErrorCode.OK
    end,
    passwd_by_email = function (self, Uin, newpasswd)
        return ErrorCode.OK
    end,
    bug = function (self, msg, qq, phonenum)
        return ErrorCode.OK
    end,
    bind = function (self, AccountName, OpenString)
        --{{{
        local UinFlag = self.Account.UinFlag
        local const = self.const
        const.UIN_FLAG_BIND_ACCOUNT = const.UIN_FLAG_BIND_ACCOUNT or 16
        local bit = self.bit -- bit
        self:merge({ 
            Account = { 
                AccountName = AccountName,
                UinFlag = bit.bor(UinFlag, const.UIN_FLAG_BIND_ACCOUNT)
            } 
        })
        return ErrorCode.OK
        --}}}
    end,

    get_antiaddiction_def = function (self, apiid)
        --{{{
        local def = self.AntiAddictionDef
        if def then 
            return def and apiid and def[apiid] or {
                ApiID = 0,
                Name = 'default',
                AntiAddiction = 0,
                Auth = 0,
                ForceAuth = 1,
                AuthType = 1,
                AuthNum = math.huge,
            }
        end 
        return {
            ApiID = 0,
            Name = 'default',
            AntiAddiction = 0,
            Auth = 0,
            ForceAuth = 1,
            AuthType = 1,
            AuthNum = math.huge,
        }
        --}}}
    end,

    --[[
    "idcard": {
        "authed": {
            "1": "ok",
            "2": "ok"
        },
        "id": "460004 2000 04 27 5819",
        "sex": 1,
        "age": 17,
        "name": "xxx",
        "apiid": 21
    },
    ]]
    idcard_update_age = function (self)
        --{{{ 更新下年龄
        pcall(function ()
            local leveldb = self.leveldb
            --local info = leveldb and ((leveldb.encrypt and leveldb.encrypt.idcard) or (leveldb.idcard)) or nil
            local info = leveldb and (leveldb.idcard) or nil
            if type(info) ~= 'table' then return end 

            if type(info.birth) ~= 'number' then 
                --计算生日 {{{
                local id = info.id
                if type(id) == 'string' then 
                    local birth = id:match('%d%d%d%d%d%d(%d%d%d%d)')
                    if birth then info.birth = tonumber(birth) end 
                end 
                --}}}
            end 

            if type(info.birth) == 'number' then 
                --update age {{{
                local now = self.now
                local date = os.date('*t', now)
                local year_now = date.year
                local age = year_now - info.birth

                if type(info.age) == 'number' then 
                    if info.age < age then 
                        self:merge({
                            leveldb = {
                                idcard = {
                                    age = age,
                                },
                            },
                        })
                        -- encrypt {{{
                        self:merge({
                            leveldb = {
                                encrypt = {
                                    idcard = {
                                        age = age,
                                    },
                                },
                            }
                        })
                        -- }}}

                    end 
                else
                    self:merge({
                        leveldb = {
                            idcard = {
                                age = age,
                            },
                        },
                    })


                    -- encrypt {{{
                    self:merge({
                        leveldb = {
                            encrypt = {
                                idcard = {
                                    age = age,
                                },
                            },
                        }
                    })
                    -- }}}

                end 
                --}}}
            end 

        end )
        --}}}
    end,


    get_idcard_info = function (self)
        --{{{
        local leveldb = self.leveldb
        return leveldb and leveldb.idcard or nil
        --return leveldb and ((leveldb.encrypt and leveldb.encrypt.idcard) or (leveldb.idcard)) or nil
        --}}}
    end,

    idcard_auth = function (self, idcard_number, name, apiid, info)
        --{{{
        local leveldb = self.leveldb
        local authtype = info.authtype
        local sex = info.sex
        local age = info.age
        self:merge({
            --{{{
            leveldb = {
                idcard = {
                    id = idcard_number,
                    name = name,
                    age = age,
                    sex = sex,
                    apiid = apiid,
                    birth = info.birth,
                    authed = delegate(function ()
                        if authtype == 1 then 
                            return { ['1'] = 'ok', }

                        elseif authtype == 2 then
                            --云认证通过, 云认证通过, 那么算都通过
                            return { ['1'] = 'ok',['2'] = 'ok', }
                        else
                            return nil
                        end 
                    end ),
                },
            },
            --}}}
        })

        -- encrypt {{{

        self:merge({
            --{{{
            leveldb = {
                encrypt = {
                    idcard = {
                        id = idcard_number,
                        name = name,
                        age = age,
                        sex = sex,
                        apiid = apiid,
                        birth = info.birth,
                        authed = delegate(function ()
                            if authtype == 1 then 
                                return { ['1'] = 'ok', }

                            elseif authtype == 2 then
                                --云认证通过, 云认证通过, 那么算都通过
                                return { ['1'] = 'ok',['2'] = 'ok', }
                            else
                                return nil
                            end 
                        end ),
                    },
                },
            }
            --}}}
        })

        -- }}}

        return ErrorCode.OK, info
        --}}}
    end,

    --基本信息检查
    baseinfo_check = function (self, queryinfo)
        --{{{
        local ok = true
        self:debug('检查基本信息ok不ok ', queryinfo)
        local RoleInfo = queryinfo.RoleInfo
        if type(RoleInfo) == 'table' then 
            --皮肤检查{{{
            if ok then 
                local SkinID = RoleInfo.SkinID
                if SkinID and SkinID > 0 then 
                    if not self:skin_has(SkinID) then 
                        self:debug('baseinfo_check 玩家不用有这个皮肤 ', SkinID)
                        ok = false 
                    end 
                end 
            end 
            --}}}

            --角色检查{{{
            if ok then 
                local Model = RoleInfo.Model
                local GenuisLv = RoleInfo.GenuisLv or 0
                if Model and Model > 0 and GenuisLv  then 
                    local already_has, lv = self:role_has(Model)
                    if not already_has or lv < GenuisLv then 
                        ok = false
                    end 
                end 
            end 
            --}}}
        end 

        --坐骑检查
        local Riders = queryinfo.Riders
        if type(Riders) == 'table' and #Riders > 0 then 
            for i, v in ipairs (Riders) do 
                if not ok then break end 
                local RiderID = v.RiderID
                if RiderID and RiderID > 0 and not self:rider_has_with_fullid(RiderID) then 
                    ok = false
                    break
                end 
            end 
        end 

        return ErrorCode.OK, ok and 'ok' or 'failed'
        --}}}
    end,

    --}}}

    update_baseinfo = function (self, baseinfo)
        --{{{
        local extra = baseinfo.extra
        --{{{
        if type(extra) == 'table' then 
            self:merge({
                leveldb = {
                    extra = extra,
                },
            })
        end 
        --}}}
        return ErrorCode.OK
        --}}}
    end,

    bind_facebook = function (self, info)
        --{{{
        local leveldb = self.leveldb
        if leveldb.extra and type(leveldb.extra.facebook) ~= 'table' then leveldb.extra.facebook = nil end 
        local same = true
        for k, v in pairs(info) do
            local origin = leveldb and leveldb.extra and leveldb.extra.facebook and leveldb.extra.facebook[k]
            if origin == nil or origin ~= v then 
                same = false
                break
            end 
        end 
        if not same then 
            self:merge({
                leveldb = {
                    extra = {
                        facebook = info,
                    },
                },
            })
        end 
        return ErrorCode.OK
        --}}}
    end,

    check_bind_facebook = function (self)
        --{{{
        local leveldb = self.leveldb
        local facebook = leveldb and leveldb.extra and leveldb.extra.facebook
        if not facebook or not facebook.id then return false end 
        return true
        --}}}
    end,
    unbind_facebook = function (self)
        if self:check_bind_facebook() then 
            --{{{
            local leveldb = self.leveldb
            if leveldb and leveldb.extra then 
                leveldb.extra.facebook = nil
            end 
            --}}}
        end 
    end,
    get_facebook_info = function (self)
        --{{{
        local leveldb = self.leveldb
        local facebook = leveldb and leveldb.extra and leveldb.extra.facebook
        if not facebook or not facebook.id then return nil end 
        return facebook
        --}}}
    end,

    mobileqq_clear = function (self)
        --{{{
        local leveldb = self.leveldb
        if leveldb and leveldb.extra then 
            self:merge({ leveldb = { extra = { openid = ''} } })
        end 
        return ErrorCode.OK
        --}}}
    end,

    recharge_minicoin_total = function (self)
        --{{{ 充值的迷你币总数
        local leveldb = self.leveldb
        local recharge = leveldb and leveldb.recharge
        local minicoin = 0
        if recharge then 
            for k, v in pairs(recharge) do
                minicoin = minicoin + tonumber(k) * (v or 0)
            end 
        end 
        return minicoin
        --}}}
    end,


    --前置检查
    precheck = function (self, method, ...)
        --{{{
        local pre = self.pre
        local f = pre[method]
        if type(f) == 'function' then 
            local ok, code, reason = pcall(f, self, ...)
            if ok then 
                if code ~= ErrorCode.OK then 
                    self:error(method, ' precheck failed', ErrorCode[code], tostring(reason),  ...)
                end 
                return code, reason
            else
                self:error('EXCEPTION : ', method, code)
                return ErrorCode.EXCEPTION, code
            end 
        else
            self:debug('no precheck method , return default ok')
            return ErrorCode.OK
        end 
        --}}}
    end,


    -- 打包解包, 为了减少网络流量

    init_packer_unpacker = function (self)
        --{{{
        self.packer = {
            Account = function (Account)
                --{{{
                Account.BillDataLocal = nil
                Account.PasswdHash = nil
                Account.Collection = nil
                Account.UinAchievementList = nil
                local BillDataSvr = Account.BillDataSvr
                if BillDataSvr then 
                    local ItemInfo = BillDataSvr.ItemInfo
                    if ItemInfo then 
                        local a = {}
                        for i, v in ipairs (ItemInfo) do 
                            table.insert(a, {v.ItemID, v.Num})
                        end 
                        BillDataSvr.ItemInfo = a
                    end 
                end 
                return Account
                --}}}
            end,
        }
        self.unpacker = {
            Account = function (data)
                --{{{
                local BillDataSvr = data.BillDataSvr
                if BillDataSvr then 
                    local ItemInfo = BillDataSvr.ItemInfo
                    if ItemInfo then 
                        for i, v in ipairs (ItemInfo) do 
                            ItemInfo[i] = {ItemID = v[1], Num = v[2]}
                        end 
                    end 
                end 
                return data
                --}}}
            end,
        }
        --}}}
    end,
    --}}}
})

local dbg = function (...) print(...) end 


--开发者地图商城

class.define('BaseForServerAndClient', {
    --{{{
    data = nil,
    Version = { get = function (self) return self.data.Version end, },

    service = {
        --{{{
        get = function (self)
            return weaktable[self]
        end,
        set = function (self, value)
            weaktable[self] = value
        end,
        --}}}
    },

    cluster = { get = function (self) return self.service and self.service.cluster end, },
    nodes = { get = function (self) return self.service and self.service.nodes end, },

    constructor = function (self, service, ...)
        --{{{
        weaktable[self] = service
        --}}}
    end,

    diff = function (self, cltinfo)
        --{{{
        if self.data.Version ~= cltinfo.Version then return {data = self.data} end 
        return {}
        --}}}
    end,
    sync = function (self, tosync)
        --{{{
        if type(tosync) == 'table' and type(tosync.data) == 'table' then 
            self.data = tosync.data
        end 
        --}}}
    end,

    merge = function (self, data)
        --{{{
        if data then 
            self.data = self.data or data
            table.merge(self.data, data)
        end 
        return self
        --}}}
    end,
    
    versionup = function (self)
        --{{{
        local data = self.data
        if data then data.Version = (data.Version or 0) + 1 end 
        return ErrorCode.OK
        --}}}
    end,
    versioncheck = function (self, ver)
        --{{{
        return ver == self.data.Version
        --}}}
    end,

    check_caller = function (self)
        --{{{
        local cltinfo = self.cltinfo
        if cltinfo and tostring(cltinfo.Caller.Uin) ~= tostring(cltinfo.Uin) then 
            --{{{
            return ErrorCode.FAILED
            --}}}
        end
        return ErrorCode.OK
        --}}}
    end,

    --}}}
})

class.define('MapStoreForServerAndClient', {

    --{{{
    -- data = nil
    --[[{{{
    data = {
        itemlist = {
            {ItemID = id1
            }
        },
    },
    }}}]]

    methods = { get = function (self) return statics.MapStore.methods end, },

    pre = {
        --{{{
        set_iteminfo = function (self, info)
            --{{{
            if self:check_caller() ~= ErrorCode.OK then return ErrorCode.FAILED end 
            --{{{ 检查info的合法不
            if statics.valid(info, statics.MapStore.Info) ~= ErrorCode.OK then return ErrorCode.PRECHECK_TYPE_ERROR end 
            --}}}

            --{{{ TODO 检查下价格范围是不是ok的, 这部分信息应该是开发者身上的.
            --}}}

            return ErrorCode.OK
            --}}}
        end,
        set_iteminfo_list = function (self, list)
            --{{{
            if self:check_caller() ~= ErrorCode.OK then return ErrorCode.FAILED end 
            --{{{ 检查info的合法不
            if type(list) ~= 'table' or not list[1] then return ErrorCode.PRECHECK_TYPE_ERROR end 
            for i, info in ipairs (list) do 
                if statics.valid(info, statics.MapStore.Info) ~= ErrorCode.OK then return ErrorCode.PRECHECK_TYPE_ERROR end 
            end 
            --}}}
            return ErrorCode.OK
            --}}}
        end,
        rm_iteminfo = function (self, itemid)
            --{{{
            if self:check_caller() ~= ErrorCode.OK then return ErrorCode.FAILED end 
            if statics.valid(itemid, statics.MapStore.Info.ItemID) ~= ErrorCode.OK then return ErrorCode.PRECHECK_TYPE_ERROR end 
            return ErrorCode.OK
            --}}}
        end,
        rm_iteminfo_list = function (self, itemidlist)
            --{{{
            if self:check_caller() ~= ErrorCode.OK then return ErrorCode.FAILED end 
            for i, itemid in ipairs (itemidlist) do if statics.valid(itemid, statics.MapStore.Info.ItemID) ~= ErrorCode.OK then return ErrorCode.PRECHECK_TYPE_ERROR end end 
            return ErrorCode.OK
            --}}}
        end,
        --}}}
    },

    get_itemlist = function (self)
        return self.data and self.data.Data.itemlist or {}
    end,

    get_iteminfo = function (self, ItemID)
        --{{{
        local Data = self.data.Data 
        local itemlist = Data and Data.itemlist
        if itemlist then 
            for i, info in ipairs (itemlist) do 
                if info.ItemID == ItemID then 
                    local const = self.const
                    return {
                        ItemID = info.ItemID,
                        CostItemID = (info.CostType == 1 and const.ITEM_ID_MINI_COIN or info.CostType == 2 and const.ITEM_ID_MINI_BEAN or 0), --币类型 1 迷你币 2 迷你豆,
                        CostPrice = info.CostNum,
                    }
                end 
            end 
        end 
        return nil
        --}}}
    end,

    set_iteminfo = function (self, info)
        --{{{
        --TODO 对info做前置检查
        local Data = self.data.Data 
        Data.itemlist = Data.itemlist or {}
        for i, v in ipairs (Data.itemlist) do 
            if info.ItemID == v.ItemID then 
                Data.itemlist[i] = info
                self:versionup()
                return ErrorCode.OK
            end 
        end 
        table.insert(Data.itemlist, info)
        self:versionup()
        return ErrorCode.OK
        --}}}
    end,

    set_iteminfo_list = function (self, list)
        --{{{
        --TODO 对info做前置检查
        local Data = self.data.Data 
        Data.itemlist = Data.itemlist or {}
        for idx, info in ipairs (list) do 
            local found = false
            for i, v in ipairs (Data.itemlist) do 
                if info.ItemID == v.ItemID then 
                    Data.itemlist[i] = info
                    found = true
                    break
                end 
            end 
            if found == false then table.insert(Data.itemlist, info) end 
        end 
        self:versionup()
        return ErrorCode.OK
        --}}}
    end,


    rm_iteminfo = function (self, itemid)
        --{{{
        local Data = self.data.Data
        if Data.itemlist then 
            for i, v in ipairs (Data.itemlist) do 
                if v.ItemID == itemid then 
                    self:versionup()
                    table.remove(Data.itemlist, i)
                end 
            end 
        end 
        return ErrorCode.OK
        --}}}
    end,

    rm_iteminfo_list = function (self, itemidlist)
        --{{{
        local Data = self.data.Data
        if Data.itemlist then 
            for idx, itemid in ipairs (itemidlist) do 
                for i, v in ipairs (Data.itemlist) do 
                    if v.ItemID == itemid then 
                        table.remove(Data.itemlist, i)
                    end 
                end 
            end 
        end 
        self:versionup()
        return ErrorCode.OK
        --}}}
    end,

    --}}}

}, class.BaseForServerAndClient)

--玩家地图背包
class.define('MapBagForServerAndClient', {

    --{{{
    data = nil,
    --[[{{{
    data = {
        Data = {
            itemlist = {
            },
            statics = {
            },
        },
    },
    --}}}]]

    get_itemlist = function (self)
        --{{{
        local Data = self.data and self.data.Data
        return Data and Data.itemlist or {}
        --}}}
    end,

    get_iteminfo = function (self, itemid)
        --{{{
        if type(itemid) ~= 'number' then return nil end 
        local Data = self.data and self.data.Data
        if Data.itemlist then 
            for i, v in ipairs (Data.itemlist) do 
                if v.ItemID == itemid then 
                    return v
                end 
            end 
        end 
        return nil
        --}}}
    end,

    get_itemstatics = function (self, itemid)
        --{{{
        if type(itemid) ~= 'number' then return nil end 
        local Data = self.data and self.data.Data
        if Data.statics then 
            for i, v in ipairs (Data.statics) do 
                if v.ItemID == itemid then 
                    return v
                end 
            end 
        end 
        return nil
        --}}}
    end,

    statics_item_buy = function (self, itemid, itemnum)
        --{{{
        if type(itemid) ~= 'number' or type(itemnum) ~= 'number' or itemid < 0 or itemnum < 0 then return ErrorCode.PRECHECK_TYPE_ERROR end 
        local Data = self.data and self.data.Data
        Data.statics = Data.statics or {}
        local obj = nil
        for i, v in ipairs (Data.statics) do 
            if v.ItemID == itemid then 
                obj = v
                break
            end 
        end 
        if not obj then 
            obj = {ItemID = itemid, ItemIdx = 0, ItemIdxUsed = 0}
            table.insert(Data.statics, obj)
        end 
        obj.ItemIdx = (obj.ItemIdx or 0) + itemnum
        return obj.ItemIdx
        --}}}
    end,

    --统计道具的减少, 消耗 或者 是退单, 总之是没有了
    statics_item_consume = function (self, itemid, itemnum)
        --{{{
        if type(itemid) ~= 'number' or type(itemnum) ~= 'number' or itemid < 0 or itemnum < 0 then return ErrorCode.PRECHECK_TYPE_ERROR end 
        local Data = self.data and self.data.Data
        if not Data then return ErrorCode.FAILED, 'Data是nil' end 
        local statics = Data.statics
        if not statics then return ErrorCode.FAILED, 'statics 没东西' end 
        local ItemIdxUsed = 0
        for i, v in ipairs (statics) do 
            if v.ItemID == itemid then 
                v.ItemIdxUsed = (v.ItemIdxUsed or 0) + itemnum
                ItemIdxUsed = v.ItemIdxUsed
                break
            end 
        end 
        return ItemIdxUsed
        --}}}
    end,

    -- 检查下订单能不能退, 如果道具已经被使用了, 那么肯定不能退了
    -- 如果买了10个, 有一个已经用过了, 也不能退了
    can_moneyback = function (self, ItemID, ItemNum, ItemIdxFrom, ItemIdxTo)
        --{{{
        local Data = self.data and self.data.Data
        if not Data then return ErrorCode.FAILED, 'Data是nil' end 
        local statics = Data.statics
        if not statics then return ErrorCode.FAILED, 'statics 没东西' end 
        for i, v in ipairs (statics) do 
            if v.ItemID == ItemID then 
                local ItemIdxUsed = v.ItemIdxUsed or 0
                if ItemIdxUsed > ItemIdxFrom then return ErrorCode.FAILED, '已经使用过了' end 
            end
        end
        if self:item_enough(ItemID, ItemNum) then 
            return ErrorCode.OK
        else
            return ErrorCode.PRECHECK_ITEM_NOT_ENOUGH, '道具的数量不够'
        end 
        --}}}
    end,

    -- 当前退单的逻辑与消费的逻辑 一样, 但是退单和消费是两个概念, 所以还是写成两个函数
    item_moneyback = function (self, itemid, itemnum)
        --{{{
        if type(itemid) ~= 'number' or type(itemnum) ~= 'number' or itemid < 0 or itemnum < 0 then return ErrorCode.PRECHECK_TYPE_ERROR end 
        local Data = self.data and self.data.Data
        if not Data then return ErrorCode.FAILED, 'Data是nil' end 
        local itemlist = Data.itemlist
        if not itemlist then return ErrorCode.FAILED, 'itemlist 没东西' end 
        local ok = false
        for i, v in ipairs (itemlist) do 
            if v.ItemID == itemid and v.ItemNum >= itemnum then 
                v.ItemNum = v.ItemNum - itemnum
                if v.ItemNum == 0 then table.remove(itemlist, i) end 
                ok = true
                break
            end 
        end 
        if ok then 
            local ItemIdxUsed = self:statics_item_consume(itemid, itemnum)
            return self:versionup(), ItemIdxUsed
        else
            return ErrorCode.FAILED, '没有找到该道具,或者该道具不够了'
        end 
        --}}}
    end,


    item_buy = function (self, itemid, itemnum)
        --{{{
        if type(itemid) ~= 'number' or type(itemnum) ~= 'number' or itemid < 0 or itemnum < 0 then return ErrorCode.PRECHECK_TYPE_ERROR end 
        local Data = self.data and self.data.Data
        Data.itemlist = Data.itemlist or {}
        local obj = nil
        for i, v in ipairs (Data.itemlist) do 
            if v.ItemID == itemid then 
                obj = v
                break
            end 
        end 
        if not obj then 
            obj = {ItemID = itemid, ItemNum = 0}
            table.insert(Data.itemlist, obj)
        end 
        obj.ItemNum = obj.ItemNum + itemnum
        -- 需要记录itemidx
        local ItemIdx = self:statics_item_buy(itemid, itemnum)
        return self:versionup(), ItemIdx
        --}}}
    end,

    item_enough = function (self, itemid, itemnum)
        --{{{
        local Data = self.data and self.data.Data
        if not Data then return false end 
        local itemlist = Data.itemlist
        if not itemlist then return false end 
        for i, v in ipairs (itemlist) do 
            if v.ItemID == itemid then 
                return v.ItemNum >= itemnum
            end 
        end 
        return false
        --}}}
    end,

    item_consume = function (self, itemid, itemnum)
        --{{{
        if type(itemid) ~= 'number' or type(itemnum) ~= 'number' or itemid < 0 or itemnum < 0 then return ErrorCode.PRECHECK_TYPE_ERROR end 
        local Data = self.data and self.data.Data
        if not Data then return ErrorCode.FAILED, 'Data是nil' end 
        local itemlist = Data.itemlist
        if not itemlist then return ErrorCode.FAILED, 'itemlist 没东西' end 
        local ok = false
        for i, v in ipairs (itemlist) do 
            if v.ItemID == itemid and v.ItemNum >= itemnum then 
                v.ItemNum = v.ItemNum - itemnum
                if v.ItemNum == 0 then table.remove(itemlist, i) end 
                ok = true
                break
            end 
        end 
        if ok then 
            local ItemIdxUsed = self:statics_item_consume(itemid, itemnum)
            return self:versionup(), ItemIdxUsed
        else
            return ErrorCode.FAILED, '没有找到该道具,或者该道具不够了'
        end 
        --}}}
    end,

    --}}}

}, class.BaseForServerAndClient)


class.define('DeveloperForServerAndClient', {
}, class.BaseForServerAndClient)


