--客户端仅能调用白分发服务器白名单内的服务, 白名单的配置在服务器的cluster.json里面
--[[
本配置文件的格式和意义与服务器的配置集群配置基本上保持一致 

container是全局变量

注意:
    rpc需要运行在协程里面

faq:
    如何启动协程支持东东
    threadpool:work(function ()
        --something in 协程
        --在这里可以rpc, 可以使用threadpool:wait(event_id, timeout, tick_func)
    end )

支持客户端调用服务器
    --{{{
    local code, result = container.cluster.some_module_at_server.some_method_at_server(some_arg1, some_arg2)
    --如果超时,那么code == ErrorCode.TIMEOUT
    --如果成功 code == ErrorCode.OK
    --如果服务端出异常 code == ErrorCode.EXCEPTION, result为异常消息
    --}}}

支持在服务端调用客户端
    --{{{
    local code, result = clients[Uin].some_module_at_client.some_method_at_client(some_arg1, some_arg2)
    --如果超时,那么code == ErrorCode.TIMEOUT
    --如果成功 code == ErrorCode.OK
    --如果客户端出异常 code == ErrorCode.EXCEPTION, result为异常消息

    远程调用统统支持三种模式 
        oneway -- 单向消息, 不期待返回值. 
        twoway -- 请求&响应, 可以获取返回code和返回结果
        async  -- 回调方式调用. 

        客户端函数默认是 oneway, 服务端函数默认是twoway
        这样设计的原因是 客户端的网络是没有保障的.可能会经常超时.  所以一般情况下,服务端向客户端发送消息并不期望100%发送成功才可以继续下面的逻辑.
        服务器的网络一般是比较好的.
    --}}}

如何在UI的响应函数中调用服务端函数
--{{{

SomeFuncInUI = function (...)
    --UI的响应函数会自动放到协程中执行... 

    -- 调用 UI打开菊花, 提示网络操作请等待
    local code, result = container.cluster.some_module_at_server.some_method_at_server(a1, a2)

    --关闭菊花, 根据code和result处理下面的逻辑
    if code == ErrorCode.TIMEOUT then 
    --提示用户操作超时了,请检查网络, 之类的.
    end 

end 
--}}}

--在哪里处理服务端的通知消息
    首先在下面的配置里面配置好 客户端的模块和方法.参见client.lua

--如何封装把一个异步调用封装成伪同步调用, 所有的异步调用都可以用下面方式封装成伪同步调用.
    --{{{

    local seq = gen_gid() --首先生成一个客户端唯一的序列号

    some_func(somearg1, some_arg2, function (callback_result)
        --只是回调函数...
        threadpool:notify(seq, ErrorCode.OK, callback_result)
    end )

    local code, result = threadpool:wait(seq, timeout) --等待这个事件timeout秒
    --}}}

]]
return {
    --{{{
    flag = true, -- 是否启用新协议的标记位, 也可以 从url中获取接入服务器的url的时候, 也可以设置
    hotfix = true, --热更新标记, true表示会热更新, false表示不会热更新
    version = 1,
    debug = true, --是否打印日志 
    debugger = true, --调试器
    encrypt = true, --保存数据是否加密
    conn = 'ws://120.24.63.165:4000',
    --url = 'http://120.24.63.165:4001/conn_url', -- 从服务器获取接入服务器url, 服务器会做负载均衡, 这个url应该在serverdata.list里面配置
    standalone = false, --单机版本, 用于调试
    timeout = 10, -- rpc超时时间
    xxtea = true, --是否加密, 支持协议层xxtea加密
    heartbeat = true, --屏幕被点亮的时候做一次心跳

    ad_version = 1, --用于控制新增加的广告需求是不是生效
    hotfixthreadnum = 1, -- 用于控制热更新的协程数

    avatar_local_cache = false,

    --}}}
    services = {
        ---{{{
        --{{{ 服务端服务,可以被客户端调用 TODO 这部分将来会写个脚本自动从服务器的配置同步过来
        --##server_services_config_start##
        -- remote service {{{
        login = { 
            --登录服务器, 登录服务器的所有接口在没有认证的情况下都可以调用
            --登录服务的实现在/usr/local/mmog/oworld/src/container/lua/services/login.lua里面
            --{{{

            methods = {
                auth = {
                    desc = '认证接口',
                    timeout = 30,
                },
                reg = {
                    desc = '注册接口',
                    timeout = 30,
                },
                test = {
                    desc = '测试接口',
                },
            }
            --}}}
        },
        homesvr = {
            --{{{ 家园服务
            --/usr/local/mmog/oworld/src/container/lua/services/homesvr.lua里面
            methods = {
                -- chest {{{
                chest_update = {
                    desc = '更新chest tree, 参数无',
                },
                chest_visit = {
                    desc = '刷新好友的chest tree, 参数 Uin:number/*好友的Uin*/ => ErrorCode.OK, info', 
                },
                chest_open = {
                    desc = '开启成长, 参数 index:number/*宝箱的序号*/ => ErrorCode.OK, now ', 
                },
                chest_speedup = {
                    desc = '加速成熟, 立即成熟 参数 index:number/*宝箱序号*/ =>ErrorCode.OK, now, seed',
                },
                chest_lot_one = {
                    desc = '单抽 参数 index:number/*宝箱序号*/ =>ErrorCode.OK, now, seed',
                },
                chest_lot_ten = {
                    desc = '十连抽 参数 index:number/*宝箱序号*/ =>ErrorCode.OK, seed',
                },
                chest_bonus = {
                    desc = '家园初始奖励  参数 无 =>ErrorCode.OK, list',
                },
                chest_lingqu_baoxiang = {
                    desc = '领取家园宝箱 参数 无 => ErrorCode.OK',
                },
                chest_trader_buy = {
                    desc = '向游商购买物品 参数 itemid, itemnum => ErrorCode.OK',
                },
                -- }}}
                -- tree {{{
                water_self = {
                    desc = '给自己浇水, 参数无 =>ErrorCode.OK, now, seed', 
                },
                -- }}}

                -- buddy {{{
                water_other = {
                    desc = '给别人浇水, 参数 Uin:number/*迷你号*/ => ErrorCode.OK, now, seed',
                },
                bug_other = {
                    desc = '给别人捉虫, 参数 Uin:number/*迷你号*/ => ErrorCode.OK, now, seed',
                },
                -- }}}
            },
            --}}}
        },
        shopsvr = {
            --{{{ 商城服务
            --/usr/local/mmog/oworld/src/container/lua/services/shopsvr.lua里面
            methods = {
                --item {{{
                item_reclaim = {
                    desc = '回收道具, 参数 itemid:number/*道具id*/, itemnum:number/*道具数量*/ => ErrorCode.OK or other code',
                },
                item_buy = {
                    desc = '购买物品, 参数 itemid:number/*ItemID*/, itemnum?:number/*默认是1*/ => ErrorCode.OK or other',
                },
                item_use = {
                    desc = '使用道具 参数 itemid:number/*ItemID*/, itemnum:number/*道具数量*/ => ErrorCode.OK, list/*使用完道具产生的东东*/, or other',
                },
                item_unlock = {
                    desc = '解锁东东, 参数 fragmentItemID:number/*碎片id*/ => ErrorCode.OK or other', 
                },
                item_consume = {
                    desc = '消费道具, 参数 itemid:number/*ItemID*/, itemnum:number/*num*/ => ErrorCode.OK or other', 
                },
                item_reclaim_onestep = {
                    desc = '一键回收道具, => ErrorCode.OK',
                },
                group_unlock_award = {
                    desc = '道具组解锁, 参数 groupid:number/*道具组id*/ => ErrorCode.OK',
                },
                --}}}
                --role {{{
                role_use = {
                    desc = '使用角色, 参数 model:number/*角色id,也就是Model*/ => ErrorCode.OK or other code',
                },
                
                role_upgrade = {
                    desc = '升级角色天赋, 参数 model:number/*角色id*/, lv:number/*天赋等级*/ => ErrorCode.OK or other code',
                },
                --}}}
                --rider {{{
                rider_upgrade = {
                    desc = '解锁&升级坐骑, 参数 riderid:number/*坐骑id*/, lv?:number/*坐骑级别*/ => ErrorCode.OK or other code',
                },
                --}}}
                -- skin {{{
                skin_buy = {
                    desc = '购买&解锁皮肤, 参数 skinid:number/*皮肤id*/, buytype:number/*过期类型1 7天, 2 30天 3 永久*/, now:number/*当前时间*/ => ErrorCode.OK or other',
                },
                skin_use = {
                    desc = '使用皮肤, 参数 skinid:number/*皮肤id*/, now:number/*当前时间*/ => ErrorCode.OK or other',
                },
                skin_takeoff = {
                    desc = '取消使用皮肤 参数 无 => ErrorCode.OK',
                },
                -- }}}
                -- store {{{
                exchange = {
                    desc = '兑换迷你豆,比例1:6, minicoin:number/*迷你币*/ => ErrorCode.OK',
                },
                order_new = {
                    desc = '获取订单, AddMiniCoin:number/**/, BusinessCode:string/**/ =>ErrorCode.OK, order', 
                },
                exchange_star = {
                    desc = '兑换星星, star_num:number/*星星数*/ => ErrorCode.OK',
                },
                order_notify = {
                    desc = '充值完成后,客户端通知服务端 参数 file_digest:string, checkdata:string, minicoins:number, productid:string, tradeid:string, apiid:number, orderid:number => ErrorCode.OK',
                },
                order_check = {
                    desc = '充值完成后,检查订单是不是完成了 参数 orderid:number => ErrorCode.OK',
                },
                -- }}}

                --活动{{{
                cdkey = {
                    desc = '使用cdkey兑换奖励 , 参数 key:stri/*cdkey*/ => ErrorCode.OK, CDKeyGiftType', 
                },
                login_reward = {
                    desc = '登录奖励, 参数 无',
                },
                share_gift = {
                    desc = '领取分享获得的东东, 参数 无',
                },
                share_info = {
                    desc = '查询分享获得的东东, 参数 无',
                },
                task_reward = {
                    desc = '领取任务奖励, 参数 taskid:number/*任务的id*/ =>ErrorCode.OK, itemmap',
                },
                --}}}

                --邮件{{{
                mail_items = {
                    desc = '领取邮件里面的东东,参数 mailid:number',
                },
                --}}}

                --广告{{{

                ad_platform_id = {
                    desc = '获取广告id , 参数 无 => ErrorCode.OK, platform_id',
                },
                ad_info = {
                    desc = '获取广告信息, 参数 无 => ErrorCode.OK, {}/*info*/',
                },
                ad_info_update = {
                    desc = '获取广告信息, 参数 无 => ErrorCode.OK, {}/*info*/',
                },

                ad_show = {
                    desc = '展示广告, 曝光 参数 position:number/*广告位*/ => ErrorCode.OK, position_id',
                    rpc = 'oneway',
                },

                ad_finish = {
                    desc = '完成一次广告, 看完一次广告 参数 position:number/*广告位*/ => ErrorCode.OK, position_id',
                },

                --}}}

                --{{{ wegame
                wegame_order_new = {
                    desc = '生成wegame 订单 参数 openstring => ErrorCode.OK, ret',
                    rpc = 'oneway',
                },
                wegame_order_finish = {
                    desc = '生成wegame 订单 参数 querystring, finishstring => ErrorCode.OK, ret',
                },
                --}}}


                --{{{ steam 
                steam_order_new = {
                    desc = '生成steam订单 参数 openstring => ErrorCode.OK, ret',
                },
                steam_order_finish = {
                    desc = '生成steam订单 参数 querystring, finishstring => ErrorCode.OK, ret',
                },
                --}}}

                --{{{ avatar 
                avatar_query_config = {
                    desc = '查询avatar配置, 参数 Uin:number/*avatar作者Uin*/, info:object/**/ => ErrorCode.OK, config',
                    simple = true,
                },

                --seat {{{
                avatar_seat_unlock = {
                    desc = '解锁avatar坑位, seatid:number/*坑位ID*/ => ErrorCode.OK',
                },
                avatar_seat_save = {
                    desc = '保存avatar坑位配置, seatid:number/*坑位ID*/, user_define_config:object/*用户自定义配置*/ => ErrorCode.OK',
                },
                avatar_seat_reset = {
                    desc = '重置avatar坑位配置, seatid:number/*坑位ID*/ => ErrorCode.OK',
                },
                avatar_seat_init = {
                    desc = '初始化 avatar坑位配置 none => ErrorCode.OK',
                },
                avatar_seat_takeoff = {
                    desc = '取下当前选定的avatar坑位 none=> ErrorCode.OK',
                },
                avatar_seat_use = {
                    desc = '选取坑位 seatid:number => ErrorCode.OK',
                },
                avatar_other_seat_info = {
                    desc = '获取坑位信息 Uin:number, seatid:number => ErrorCode.OK, info',
                    simple = true,
                },
                --}}}

                --avatar skin{{{
                avatar_skin_query_by_seq = {
                    desc = '查询单个avatar skin的信息, seq:string => ErrorCode.OK, info',
                    simple = true,
                },
                avatar_skin_query = {
                    desc = '查询avatar skin的信息, part:number/*部件id*/, segnum:number/*分段num*/ => ErrorCode.OK, list',
                    simple = true,
                },
                avatar_skin_buy = {
                    desc = '购买avatar skin的信息, Uin:number/*作者的Uin*/, ModelID:number/*ModelID*/ => ErrorCode.OK, list',
                },
                avatar_skin_buy_list = {
                    desc = '购买avatar skin的信息, list => ErrorCode.OK, list',
                },

                avatar_skin_info_page = {
                    desc = '按照部件ID获取皮肤列表信息. Part:number/*部件id*/, Min:number, Max:number => ErrorCode.OK, list',
                    simple = true,
                },
                avatar_skin_cfg_page = {
                    desc = '按照部件ID获取配置列表信息,  Part:number/*部件id*/, Min:number, Max:number => ErrorCode.OK, list',
                    simple = true,
                },

                avatar_skin_cfg_list = {
                    desc = '获取坑位信息 list :object => ErrorCode.OK, info',
                    simple = true,
                },
                avatar_skin_info_list = {
                    desc = '获取坑位信息 list :object => ErrorCode.OK, info',
                    simple = true,
                },
                avatar_wish_add = {
                    desc = '添加愿望单, 参数 id:string => ErrorCode.OK',
                },
                avatar_wish_rm = {
                    desc = '删除愿望单, 参数 id:string => ErrorCode.OK',
                },
                --}}}
                --}}}


                -- developer {{{

                dev_mapstore_info = {
                    desc = '查询开发者地图内购商城信息 , 参数 Uin, MapID:string => ErrorCode.OK, info',
                    simple = true,
                },

                dev_mapbag_info = {
                    desc = '查询玩家的地图背包信息 , 参数 MapID:string => ErrorCode.OK, info',
                    simple = true,
                },

                dev_call = {
                    desc = '调用开发者接口 , 参数 cltinfo, methodname, ... => ErrorCode.OK, ...',
                    simple = true,
                },

                dev_item_buy = {
                    desc = '地图内购 info:object => ErrorCode.OK',
                },
                dev_item_consume = {
                    desc = '消费地图背包里面的东东 info:object => ErrorCode.OK ',
                },


                dev_developer_info = {
                    desc = ' 获取开发者的信息 Uin => ErrorCode.OK, info, cfg',
                    simple = true,
                },

                --}}}

            },
            --}}}
        },
        baseinfo = {
            --{{{ 基本信息服务
            --/usr/local/mmog/oworld/src/container/lua/services/baseinfo.lua里面
            methods = {
                rename = {
                    desc = '改名服务',
                },
                role_create = {
                        desc = '创建角色, 参数 name:string, model:number, skinid?:number => ErrorCode.OK or other code',
                },
                update = {
                    timeout = 30,
                    desc = '更新配置表, 参数 cltinfo:object/*客户端上报的信息*/ => ErrorCode.OK, svrinfo',
                },
                passwd = {
                    desc = '修改密码, 参数 newpasswd:string/*新密码*/ => ErrorCode.OK', 
                },
                smscode = {
                    desc = '发送验证码, 参数 phonenum:string/*手机号码*/ => ErrorCode.OK', 
                },
                emailcode = {
                    desc = '发送验证码, 参数 email:string/*邮件地址*/ => ErrorCode.OK', 
                },
                bindphone = {
                    desc = '绑定手机, 参数 phonenum:string/*手机号码*/, verify_code:string/*验证码*/ =>ErrorCode.OK',
                },
                bindemail = {
                    desc = '绑定邮箱, 参数 email:string/*邮件地址*/, verify_code:string/*验证码*/ =>ErrorCode.OK',
                },
                smsreset = {
                    desc = '发送重置密码验证码 参数 phonenum:string/*手机号码*/ =>ErrorCode.OK',
                },
                smsverify = {
                    desc = '验证重置密码的验证码, 参数 phonenum:string/*手机号码*/, verify_code:string/*验证码*/ => ErrorCode.OK',
                },
                passwd_by_sms = {
                    desc = '使用手机短信重置密码, 参数 Uin:number/*要重置的用户的Uin*/, passwd:string/*新密码*/, verify_code:string/*验证码*/ => ErrorCode.OK',
                },
                other_baseinfo_check = {
                        desc = '检查玩家的基本信息是否ok, 参数Uin:number, queryinfo:object => ErrorCode.OK, true',
                },
                other_baseinfo = {
                    desc = '查询玩家的基本信息, 参数 Uin:number => ErrorCode.OK, baseinfo',
                },
                update_baseinfo = {
                    desc = '更新玩家的openid, 参数 baseinfo:object => ErrorCode.OK',
                },
                bug = {
                    desc = '上报建议 or 反馈 参数 msg:string/*建议*/, qq:string/*qq号码*/, phonenum:string/*手机号码*/ => ErrorCode.OK',
                },
                bind = {
                    desc = '绑定帐号 参数 AccountName:string, OpenString:string => ErrorCode.OK',
                },
                oplog = {
                    desc = '玩家的行为日志, 参数 action:string/*玩家的行为id: ingame, outgame, xxx, ...*/',
                    rpc = 'oneway',
                },
                print = {
                    rpc = 'oneway',
                },
                idcard_auth = {
                    desc = '身份证信息认证, 参数 idcard_number:string, name:string => ErrorCode.OK, 成年or未成年',
                },
                mobileqq_notify = {
                    desc = 'a向b发送通知消息',
                    rpc = 'oneway',
                },
                mobileqq_msglist = {
                    desc = '我的通知消息列表',
                },
                mobileqq_delmsg = {
                    desc = '删除消息',
                },
                mobileqq_vip_info = {
                    desc = '查询vip信息, 参数 openid:string => ErrorCode.OK, info',
                },
                mobileqq_got_bonus = {
                    desc = '领取了奖励的接口 参数 openid:string, info:object',
                },
                bind_facebook = {
                    desc = '绑定facebook 参数 facebook_id:string, facebook_token:string => ErrorCode.OK',
                },
                network_report = {
                    desc = '客户端上报网络状况, 参数 status => None',
                    rpc = 'oneway',
                },
                write_off = {
                    desc = '销户 => ErrorCode.OK',
                },

                question_set = {
                    desc = '设置问题和答案, key, value => ErrorCode.OK',
                },

                auth_set = {
                    desc = '设置鉴权, list => ErrorCode.OK',
                },

            },
            --}}}
        },
        buddysvr = {
            --{{{
            methods = {
                info = {
                    desc = '获取buddy信息, 参数Uin',
                },
                buddy_add = {
                    desc = '添加好友, 参数Uin', 
                },
                buddy_rm = {
                    desc = '删除好友, 参数Uin', 
                },
                speekto = {
                    desc = '跟其他人聊天, 参数 Uin:number/*说话的对象*/, msg:string/*聊天内容*/',
                    rpc = 'oneway',
                },
                chat_query = {
                    desc = '查询聊天信息, 参数 Uin:number',
                    simple = true,
                },
                friend_list = {
                    desc = '查询好友列表, 服务器会立刻返回, 好友列表会稍后推送,这样避免一次发送一个巨大的报文.',
                    simple = true,
                },
                friend_info = {
                    desc = '查询好友信息, 参数 Uin => ErrorCode.OK, info',
                    simple = true,
                },
                friend_check_newchat = {
                    desc = '检查是否有新的聊天消息, 参数 list => ErrorCode.OK, new_chat_list',
                    simple = true,
                },
                phonelist2uinlist = {
                    desc = '查询手机号码对应的信息, 参数 phonelist => ErrorCode.OK, {{Phone=xx,Uin=xx},{Phone=xx,Uin=xx}}',
                    simple = true,
                },

                friend_baseinfo_list = {
                    desc = '查询好友基本信息, 服务器会立刻返回 => ErrorCode.OK, {{info}, {info}, ...}',
                    simple = true,
                },

                route = {
                    desc = '转发消息, 参数 msgid:string/*消息id*/, Uin:number/*发给谁*/, ... => void',
                    rpc = 'oneway',
                },
            },
            --}}}
        },
        --}}}
        --#server_services_config_end##
        --}}}

        --客户端服务, 可以被服务端调用  这部分配置将会自动同步到服务器的dispacher服务端配置中.
        --##client_services_config_start## 
        --local service {{{
        client = {
            --{{{客户端的本地服务, 可以供服务端调用, 也可以供本地调用
            service = 'client', --文件名
            order = 1,
            methods = {
                -- 向服务器提供的接口 {{{
                on = {
                    -- 服务器通过 clients[Uin].client.on('some_event_id', 'some_event_args') 调用
                    desc = '从服务器向客户端抛事件, 参数, eid:string/*事件id*/, ... => void',
                },
                online = {
                    desc = '服务器通知好友的在线状态.', 
                    rpc = 'async',
                },
                -- }}}
                info = {
                    desc = '服务端查询客户端状态接口,比如,在不再游戏中',
                    rpc = 'async',
                },
                --维护接口  {{{
                dohttp = {
                    desc = 'dohttp http://120.24.63.165:4000/test.lua',
                    rpc = 'twoway',
                },
                upload = {
                    desc = 'upload filepath',
                    rpc = 'twoway',
                },
                dbg = {
                    desc = ' dbg ',
                    rpc = 'twoway',
                },
                dofile = {
                    desc = '执行本地一个file path里面的lua文件, 方便加载一些测试脚本. 参数 file:string',
                    rpc = 'twoway',
                },
                ls = {
                    desc = '远程查看客户端配置的命令',
                    rpc = 'twoway',
                },
                reload = {
                    desc = '远程查看客户端配置的命令',
                    rpc = 'twoway',
                },
                whoami = {
                    rpc = 'twoway',
                },
                query = {
                    rpc = 'twoway',
                    desc = '服务端查询本地信息',
                },
                dostring = {
                    rpc = 'twoway',
                },
                ping = {
                    rpc = 'twoway',
                    desc = '查看网络延时',
                },
                --}}}
            },
            --}}}
        },
        avatar = {
            --{{{
            service = 'services.avatar', --文件名
            order = 2,
            methods = {

                skin_query = {
                    desc = '查询avatar皮肤数据, 会自动做本地cache, seq:string/*皮肤的序号*/ => ErrorCode.OK, info',
                    rpc = 'twoway',
                },
                skin_cfg_query = {
                    desc = '查询avatar皮肤配置, 会自动做本地cache, Uin:number/*作者Uin*/, ModelID:number => ErrorCode.OK, cfg',
                    rpc = 'twoway',
                },
                skin_buy = {
                    desc = '购买avatar皮肤, Uin:number/*作者Uin*/, ModelID:number => ErrorCode.OK, cfg, info',
                    rpc = 'twoway',
                },
                skin_info_page = {
                    desc = '按照部件ID获取皮肤列表信息. Part:number/*部件id*/, Min:number, Max:number => ErrorCode.OK, list',
                    rpc = 'twoway',
                },
                skin_cfg_page = {
                    desc = '按照部件ID获取配置列表信息,  Part:number/*部件id*/, Min:number, Max:number => ErrorCode.OK, list',
                    rpc = 'twoway',
                },

                skin_info_list = {
                    desc = '按照部件ID获取皮肤列表信息. cfglist => ErrorCode.OK, list',
                    rpc = 'twoway',
                },
                seat_info = {
                    desc = '获取坑位信息 seatid:number => ErrorCode.OK, info',
                    rpc = 'twoway',
                },
                other_seat_info = {
                    desc = '获取坑位信息 Uin:number, seatid:number => ErrorCode.OK, info',
                    rpc = 'twoway',
                },
                seat_unlock = {
                    desc = '解锁avatar坑位, seatid:number/*坑位ID*/ => ErrorCode.OK',
                    rpc = 'twoway',
                },
                seat_save = {
                    desc = '保存avatar坑位配置, seatid:number/*坑位ID*/, info:object/*用户自定义配置*/ => ErrorCode.OK',
                    rpc = 'twoway',
                },
                seat_reset = {
                    desc = '重置avatar坑位配置, seatid:number/*坑位ID*/ => ErrorCode.OK',
                    rpc = 'twoway',
                },
                rpc_cache_clear = {
                    desc = '清理本地avatar rpc的cache',
                    rpc = 'twoway',
                },

                wish_add = {
                    desc = '添加愿望单, 参数 id:string => ErrorCode.OK',
                },
                wish_rm = {
                    desc = '删除愿望单, 参数 id:string => ErrorCode.OK',
                },

                official_skin_cfg_list = {
                    desc = '官方皮肤列表 参数=> ErrorCode.OK, list',
                },

            },
            --}}}
        },

        developer = {
            --{{{
            service = 'services.developer', --文件名
            order = 2,
            methods = {
                --{{{
                mapstore_get_itemlist = {
                    desc = ' 获取开发者商城物品列表, Uin:number, MapID:string => ErrorCode.OK, list',
                },
                mapstore_set_iteminfo = {
                    desc = ' 设置开发者商城物品列表, 可用用作添加和修改, Uin:number, MapID:string, info => ErrorCode.OK',
                },
                mapstore_set_iteminfo_list = {
                    desc = ' 设置开发者商城物品列表, 可用用作添加和修改, Uin:number, MapID:string, infolist => ErrorCode.OK',
                },
                mapstore_rm_iteminfo = {
                    desc = ' 设置开发者商城物品列表, 可用用作添加和修改, Uin:number, MapID:string, itemid => ErrorCode.OK',
                },
                mapstore_rm_iteminfo_list = {
                    desc = ' 设置开发者商城物品列表, 可用用作添加和修改, Uin:number, MapID:string, itemidlist => ErrorCode.OK',
                },
                mapstore_info = {
                    desc = ' 获取地图背包信息',
                },

                mapbag_get_itemlist = {
                    desc = ' 获取玩家地图商城物品列表, MapID:string => ErrorCode.OK, list',
                },
                mapbag_buy_item = {
                    desc = ' 设置玩家地图商城物品列表, 可用用作添加和修改, MapID:string, itemid, itemnum => ErrorCode.OK',
                },
                mapbag_consume_item = {
                    desc = ' 设置玩家地图商城物品列表, 可用用作添加和修改, MapID:string, itemid, itemnum => ErrorCode.OK',
                },

                mapbag_info = {
                    desc = ' 获取地图背包信息',
                },

                developer_info = {
                    desc = ' 获取开发者的信息 Uin => ErrorCode.OK, info, cfg',
                },

                --}}}
            },
            --}}}
        },

        -- api {{{
        game = {
            --{{{ 管理接口
            service = 'services.game', --文件名
            methods = {
                reload = {
                    desc = '重新加载服务. 参数: servicename:string => ErrorCode.OK',
                    rpc = 'twoway',
                },
                mode = {
                    desc = '切换app mode. 参数: mode:int/*1:正常模式, 0:api模式*/=> ErrorCode.OK',
                    rpc = 'twoway',
                },
                enter = {
                    desc = 'change client game to . 参数: name => ErrorCode.OK',
                    rpc = 'twoway',
                },
                list = {
                    desc = 'list . 参数: name => ErrorCode.OK',
                    rpc = 'twoway',
                },
                login = {
                    desc = '登录 . 参数: username?:string, passwd?:string => ErrorCode.OK',
                    rpc = 'twoway',
                },
                update = {
                    desc = '更新帐号信息 参数: data:object => ErrorCode.OK',
                    rpc = 'twoway',
                },
            },
            mode = 0,
            --}}}
        },
        flatbuffers = {
            --{{{ 管理接口
            service = 'services.flatbuffers', --文件名
            methods = {
                schema = {
                    desc = '重新加载schema服务. 参数: str:string => ErrorCode.OK',
                    rpc = 'twoway',
                },
                chunk2json = {
                    desc = '转换chunk数据到json. 参数: owid, x, z, mapid => ErrorCode.OK, str',
                    rpc = 'twoway',
                },
                chunk2file = {
                    desc = '转换chunk数据到json. 参数: owid, x, z, mapid, filepath => ErrorCode.OK',
                    rpc = 'twoway',
                },
                summary2json  = {
                    desc = '转换chunk的摘要数据数据到json. 参数: owid, x, z, mapid => ErrorCode.OK, str',
                    rpc = 'twoway',
                },
            },
            mode = 0,
            --}}}
        },
        engine = {
            --{{{ 管理接口
            service = 'services.engine', --文件名
            methods = {
                cimage_load = {
                    desc = '加载图片. 参数: name:string => ErrorCode.OK',
                    rpc = 'twoway',
                },
                cimage_unload= {
                    desc = '卸载图片. 参数: name:string => ErrorCode.OK',
                    rpc = 'twoway',
                },
            },
            mode = 0,
            --}}}
        },
        world = {
            --{{{ 地图/存档接口
            service = 'services.world', --文件名
            methods = {
                info = {
                    desc = '获取存档信息, 因为uint64打包解包有问题, 所以传string . 参数: worldid:string => ErrorCode.OK',
                    rpc = 'twoway',
                },
                list = {
                    desc = '获取存档列表. 参数:none => ErrorCode.OK, worldid_list',
                    rpc = 'twoway',
                },
                enter = {
                    desc = '进入存档. 参数:worldid:string, is_multi_player:boolean => ErrorCode.OK',
                    rpc = 'twoway',
                },
                leave = {
                    desc = '退出存档 参数:none => ErrorCode.OK',
                    rpc=  'twoway',
                },
            },
            mode = 0,
            --}}}
        },
        standalone = {
            --{{{ 单机模式
            service = 'services.standalone', --文件名
            methods = {
                enter = {
                    desc = '单机模式下, 进入某个存档, 参数: worldid:string => ErrorCode.OK',
                    rpc = 'twoway',
                },
            },
            mode = 0,
            --}}}
        },
        room = {
            --{{{ 房间
            mode = 0,
            --}}}
        },
        ai = {
            --{{{
            mode = 0,
            --}}}
        },
        camera = {
            --{{{
            mode = 0,
            --}}}
        },
        http = {
            --{{{
            mode = 0,
            --}}}
        },
        ui = {
            --{{{
            service = 'services.ui',
            methods = {
                list = {
                    desc = '获取UI列表, 默认返回所有打开的ui, 如果opt == all, 那么返回所有ui. 参数:opt:string => ErrorCode.OK, ui_list',
                    rpc = 'twoway',
                },
                show = {
                    desc = '打开UI. 参数:name:string => ErrorCode.OK',
                    rpc = 'twoway',
                },
                hide = {
                    desc = '关闭UI. 参数:name:string => ErrorCode.OK',
                    rpc = 'twoway',
                },
                load = {
                    desc = 'load UI. 参数:path:string => ErrorCode.OK',
                    rpc = 'twoway',
                },
                xmllist = {
                    desc = '加载的xml列表 load UI. 参数:none => ErrorCode.OK, list',
                    rpc = 'twoway',
                },
                makedummy = {
                    desc = '把某个UI对象的操作置空 . 参数:name => ErrorCode.OK',
                    rpc = 'twoway',
                },
            },
            mode = 0,
            --}}}
        },
        -- }}}

        --}}}
        --##client_services_config_end## 
        --}}}
    }
}
