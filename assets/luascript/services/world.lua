if not class then return end 
-- 地图服务
return class.define('World', {
    --{{{
    -- attr {{{
    --}}}
    --OnXXX {{{
    --}}}

    --本地函数 {{{
    --}}}

    --服务函数{{{
    --获取存档信息
    --[[{{{
        struct WorldDesc
        {
        //{{{
            long long worldid;
            long long fromowid;
            int worldtype;
            std::string worldname;
            int owneruin;
            int realowneruin;
            std::string ownernick;
            unsigned int logintime;
            unsigned int createtime;
            int credit;
            int open;
            int closepermits;
            int normalpermits;
            int otherpermits;
            int curplayers;
            int maxplayers;
            std::string memo;
            int openpushtype;
            int openpushprocess;
            int shareVersion;
            tdr_ulonglong active;
            int flag;
            int downloadNum;
            std::string ownerCltVer;
            int fileSize;
            std::string realNickName;
            char realModel;
            int ownerIconFrame;
            int ownerIconParts;
            int gameLabel;
            float creditfloat;

            WorldCreateData createdata;
            //{{{
            struct WorldCreateData
            {
                int terrtype; //0-平地,  1-正常地形
                unsigned int randseed1;
                unsigned int randseed2;
                char rolemodel;	//最近一次使用的模型
                char seedstr[MAX_SEED_STR+1];
                unsigned short xtiles;
                unsigned short ztiles;
                unsigned int biomes; //0表示使用所有地貌
                unsigned int flags; //bit0: 禁止生成怪物,  bit1: 禁止生成动物

                char sig[MAX_SIG_STR+1]; //to check world basic data change

                WorldCreateData()
                {
                    sig[0] = 0;
                }
            }
            //}}}

            WorldDesc()
            :worldid(0), fromowid(0)
            {}
        //}}}
        }
    --}}}]]
    info = function (self, worldid) -- worldid:string
        --{{{
        local desc = AccountManager:getMyWorldList():findWorldDesc(tonumber(worldid))
        if not desc then return ErrorCode.FAILED, string.format('@world get info of world failed', worldid) end 

        local info = { }
        --{{{
        local keys = {'worldid', 'fromowid', 'worldtype', 'worldname', 'owneruin', 'realowneruin', 'ownernick', 'logintime', 'createtime', 'credit', 'open', 'closepermits', 'normalpermits', 'otherpermits', 'curplayers', 'maxplayers', 'memo', 'openpushtype', 'openpushprocess', 'shareVersion', 'flag', 'downloadNum', 'ownerCltVer', 'fileSize', 'realNickName', 'realModel', 'ownerIconFrame', 'ownerIconParts', 'gameLabel', 'creditfloat'}
        for i, k in ipairs (keys) do info[k] = desc[k] end 
        local createdata = desc.createdata
        info.createdata = {}
        local keys2 = {'terrtype', 'randseed1', 'randseed2', 'rolemodel', 'seedstr', 'xtiles', 'ztiles', 'flag'}
        for i, k in ipairs (keys2) do info.createdata[k] = createdata[k] end 
        --}}}

        return ErrorCode.OK, info
        --}}}
    end,

    --获取存档列表
    list = function (self)
        --{{{
        local list = {}
        local num = AccountManager:getMyWorldList():getNumWorld()
        for i = 0, num - 1 do
            local worldInfo = AccountManager:getMyWorldList():getWorldDesc(i)
            table.insert(list, tostring(worldInfo.worldid))
        end 
        return ErrorCode.OK, list
        --}}}
    end,

    enter = function (self, worldid, is_multi_player)
        --{{{

        local uiroot = self.uiroot
        local loading = uiroot:get('LoadingFrame'):Show()
        

        -- pre load xml {{{
        do
            local code, list = self.cluster.ui.xmllist()
            if code == ErrorCode.OK and list then 
                --{{{
                local n = #list
                for i, v in ipairs (list) do 
                    self.cluster.ui.load(v)
                    threadpool:wait(0)
                    loading:progress(0.3 * i/n)
                end 
                --}}}
            end 
            loading:progress(0.3)
            print(self.cluster.ui.list('all'))

            -- 重置某些操作 {{{
            self:dummy('SurviveGame_Enter', 'sendEventReports') 
            -- }}}
        end
        -- }}}


        local playmain = uiroot:get('PlayMainFrame')
        local death = uiroot:get('DeathFrame')
        local gongneng = uiroot:get('GongNengFrame')
        local setting = uiroot:get('SetMenuFrame')
        local store = uiroot:get('NewStoreFrame')

        AccountManager:requestEnterWorld(tonumber(worldid), is_multi_player)
        self:listento('GE_LOAD_PROGRESS', function (code, eid, event)
            --{{{
            if code == ErrorCode.OK then 
                if eid == 'GE_LOAD_PROGRESS' then 
                    local value = event.body.loadprogress.progress/100
                    print('@world.enter code', ErrorCode[code], ' eid:', eid, ' value = ', value)
                    loading:progress(value)
                    return value >= 1
                end 
            end 
            return false
            --}}}
        end)
        loading:Hide()
        playmain:Show()
        gongneng:Show()

        --}}}
    end,

    leave = function (self)
        --{{{
        --ClientCurGame
        -- 当前Game
        local uiroot = self.uiroot
        self:dummy('SurviveGame_Quit')
        local loading = uiroot:get('LoadingFrame'):Show()
        -- close all other
        local code, list = self.cluster.ui.list()
        for i, name in ipairs (list) do 
            if name ~= 'LoadingFrame' then uiroot:hide(name) end 
        end 
        --{{{
         GVoiceMgr:quitRoom()
        --}}}

        self.cluster.game.enter('DummyGame')
        loading:progress(1)
        return ErrorCode.OK
        --}}}
    end,

    status = function (self)
        --{{{
        --}}}
    end,

    --}}}

    --}}}
}, class.ServiceBase)
