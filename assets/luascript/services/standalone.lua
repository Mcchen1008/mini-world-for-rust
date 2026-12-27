if not class then return end 
-- 单机模式
return class.define('StandAlone', {
    --{{{
    -- attr {{{
    --}}}
    --OnXXX {{{
    OnReload = function (self, origin)
        --{{{
        print('@standalone reload')
        local keylist = {}
        -- keep value from origin service {{{
        for i, v in ipairs (keylist) do self[v] = origin[v] end 
        --}}}


        --}}}
    end,
    --}}}

    --本地函数 {{{
    --}}}

    --服务函数{{{
    --单机模式下, 进入某个存档
    enter = function (self, worldid)
        --{{{
        return self.cluster.world.enter(worldid, false)
        --}}}
    end,
    --}}}

    --}}}
}, class.ServiceBase)

