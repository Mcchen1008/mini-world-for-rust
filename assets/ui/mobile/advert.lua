-------advert--------游戏公告-----(utf-8)----------

ns_advert = {      --namespace advert
    CELL_HEIGHT      = 86,
    CELL_INFO_HEIGHT = 260,

    _GOTO_BTN_TYPE_  = 1,             --按钮类型
    _CELL_ADS_ID_    = 2,             --cell展示的广告id

    open_cell_id        = 1,          --当前打开哪一个格子
    first_cell_task_id  = 0,          --第一个格子的任务ID，打开计算曝光    
    
    -- 本地公告配置
    server_config      = {
        title = "游戏公告",  -- 默认公告标题
        {  --只加id就行
            {
                id = "1",
            },
            {
                id = "2",
            }
        },
        {  -- 文字公告列表
            -- 对应示例公告1
            {
                id = "1",
                title = "0.11.4版本更新&全服停机维护公告",
                pic_local = "ui/mobile/texture/bigtex_comm/event_banner.png",
                content = "棍木",
                time = os.date("%Y/%m/%d"),
                action = 98,
                action_url = "",
                action_txt = "查看详情",
                start_time = "2023/01/01 00:00:00",
                end_time = "2030/12/31 23:59:59"
            },
            -- 对应示例公告2
            {
                id = "2",
                title = "测试",
                content = "公告测试一下",
                time = os.date("%Y/%m/%d"),
                action = 0,
                start_time = "2023/01/01 00:00:00",
                end_time = "2030/12/31 23:59:59"
            }
        }
    },

    big_pic_list       = { index=0, },         --下载大图片文件的列表
    pic_loop_time      = 15,   --轮播时间间隔
    pic_last_loop      = 0,    --轮播时间

    ------------------fqa----------------
    server_fqa            = false;
    server_fqa_callback   = false;
}

----xml functions-----------------------------------------------------------
function AdvertFrame_OnLoad()
    Log("call AdvertFrame_OnLoad (local version)");
    this:setUpdateTime(1);

    if g_debug_ui == true then
        g_debug_ui_hide = getglobal("AdvertFrame");
    end
end

function WWW_file_AdvertFrame()
    Log("call local WWW_file_AdvertFrame - using local config");
    -- 直接使用本地配置，不进行网络请求
    ns_advert.func.resetMAUI();
end

-- 保留但不实际使用的FQA相关函数
function WWW_file_getFQA(call_back)
    Log("FQA disabled in local version");
    if call_back then call_back() end
end

function WWW_file_getFQA_callback(ret_table_)
    Log("FQA callback disabled in local version");
end

function AdvertFrame_OnShow()
    Log("call AdvertFrame_OnShow (local version)");
    ns_advert.func.resetMAUI();

    getglobal("AdvertFrameADBtn"):Checked();
    getglobal("AdvertFrameADBtn"):Disable();

    if SetSlidingFrameState then
        SetSlidingFrameState(false);
    end
    if ClientCurGame:isInGame() then
        if not getglobal("AdvertFrame"):IsReshow() then
            ClientCurGame:setOperateUI(true);
        end
    end

    -- 首次右侧曝光
    if ns_advert.open_cell_id > 0 and ns_advert.first_cell_task_id > 0 then
        ns_td_exposure_click.add(1403, ns_advert.first_cell_task_id)
    end
end

function AdvertFrame_OnHide()
    if SetSlidingFrameState then
        SetSlidingFrameState(true);
    end

    if ClientCurGame:isInGame() then
        if not getglobal("AdvertFrame"):IsRehide() then
           ClientCurGame:setOperateUI(false);
        end
    end
end

function AdvertFrame_OnEvent()
end

function AdvertFrame_OnUpdate()
    ns_advert.func.loopBigPic(0);
end

-- UI事件处理函数保持不变
function AdvertFrameBackBtn_OnClick()
    Log("call AdvertFrameBackBtn_OnClick");
    getglobal("AdvertFrame"):Hide();
    ns_td_exposure_click.report_all();
end

function OpenADBtn_OnClick()
    getglobal("MarketActivityFrame"):Hide();
    getglobal("ActivityFrame"):Hide();
    getglobal("AdvertFrame"):Show();
    statisticsGameEvent(701, "%s", "OnClick", "%lls", "OpenADBtn");
end

function OpenMABtn_OnClick()
    if t_ad_data.canShow(11) then
        OnReqWatchADMarketActivity();
    end
    statisticsGameEvent(701, "%s", "OnClick", "%lls", "OpenMABtn");
    OpenMarketActivityFrame();
end

function OpenMarketActivityFrame()
    if ns_ma.server_config and #ns_ma.server_config > 0 then
        getglobal("AdvertFrame"):Hide();
        getglobal("ActivityFrame"):Hide();
        getglobal("MarketActivityFrame"):Show();
    else
        ShowGameTips(GetS(442), 3);
    end
end

function OpenACTBtn_OnClick()
    if t_ad_data.canShow(10) then
        OnReqWatchADActivityFrame();
    end
    statisticsGameEvent(701, "%s", "OnClick", "%lls", "OpenACTBtn");
    OpenActivityFrame();
end

function OpenActivityFrame()
    getglobal("AdvertFrame"):Hide();
    getglobal("MarketActivityFrame"):Hide();
    getglobal("ActivityFrame"):Show();
end

function AdvertCellBtn_OnClick()
    Log(this:GetName() .. ", id=" .. this:GetClientID());

    if ns_advert.open_cell_id == this:GetClientID() then
        ns_advert.open_cell_id = 0;
    else
        ns_advert.open_cell_id = this:GetClientID();
    end

    local cell_ads_id = this:GetClientUserData(ns_advert._CELL_ADS_ID_);
    Log("cell_ads_id=" .. cell_ads_id);

    if ns_advert.open_cell_id > 0 and cell_ads_id then
        ns_td_exposure_click.add(1403, cell_ads_id)
    end

    for i=1, #ns_advert.big_pic_list do
        if cell_ads_id == ns_advert.big_pic_list[i].id then
            Log("find big pic, index=" .. i);
            ns_advert.big_pic_list.index = i;

            getglobal("AdvertFrameBigPic"):Show();
            getglobal("AdvertFrameFrame2"):Show();

            local new_name_ = check_http_image_jpg(ns_advert.big_pic_list[ns_advert.big_pic_list.index].file_name);
            getglobal("AdvertFrameBigPic"):SetTexture(new_name_);
            getglobal("AdvertFrameBigPicText"):SetText("" .. ns_advert.big_pic_list.index .. "/" .. #ns_advert.big_pic_list);
            ns_advert.pic_last_loop = os.time();
        end
    end

    ns_advert.func.updateCellPos();
end

function AdvertBtnGoto_OnClick()
    local btn_goto_type = this:GetClientUserData(ns_advert._GOTO_BTN_TYPE_);
    Log(this:GetName() .. ", id=" .. this:GetClientID() .. ", btn_type=" .. btn_goto_type);

    local ads_id_ = this:GetClientUserData(ns_advert._CELL_ADS_ID_);
    if ads_id_ then
        ns_td_exposure_click.add(1404, ads_id_)
    end

    if btn_goto_type < 90 then
        getglobal("AdvertFrame"):Hide();
    end

    global_jump_ui(btn_goto_type, this:GetClientString());
end

function AdvertPicBtn_OnClick()
    if ns_advert.big_pic_list and ns_advert.big_pic_list.index then
        Log("call AdvertPicBtn_OnClick, index=" .. ns_advert.big_pic_list.index);

        if ns_advert.big_pic_list[ns_advert.big_pic_list.index] and ns_advert.big_pic_list[ns_advert.big_pic_list.index].action then
            if ns_advert.big_pic_list[ns_advert.big_pic_list.index].id then
                ns_td_exposure_click.add(1402, ns_advert.big_pic_list[ns_advert.big_pic_list.index].id)
            end

            if ns_advert.big_pic_list[ns_advert.big_pic_list.index].action < 90 then
                getglobal("AdvertFrame"):Hide();
            end

            global_jump_ui(ns_advert.big_pic_list[ns_advert.big_pic_list.index].action,
                          ns_advert.big_pic_list[ns_advert.big_pic_list.index].action_url,
                          ns_advert.big_pic_list[ns_advert.big_pic_list.index].string_code);
        end
    end
end

function AdvertLeftBtn_OnClick()
    ns_advert.pic_last_loop = 0;
    ns_advert.func.loopBigPic(-1);
end

function AdvertRightBtn_OnClick()
    ns_advert.pic_last_loop = 0;
    ns_advert.func.loopBigPic(1);
end

-----------------------------------逻辑函数部分--------------------
ns_advert.func = {
    -- 图片轮播功能保持不变
    loopBigPic = function(add)
        if os.time() - ns_advert.pic_last_loop > ns_advert.pic_loop_time then
            ns_advert.pic_last_loop = os.time();

            local old_ = ns_advert.big_pic_list.index

            if #ns_advert.big_pic_list > 0 then
                if add == -1 then
                    ns_advert.big_pic_list.index = ns_advert.big_pic_list.index - 1
                    if ns_advert.big_pic_list.index <= 0 then
                        ns_advert.big_pic_list.index = #ns_advert.big_pic_list
                    end
                else
                    ns_advert.big_pic_list.index = ns_advert.big_pic_list.index + 1
                    if ns_advert.big_pic_list.index > #ns_advert.big_pic_list then
                        ns_advert.big_pic_list.index = 1
                    end
                end

                getglobal("AdvertFrameBigPic"):Show();
                getglobal("AdvertFrameFrame2"):Show();

                local new_name_ = check_http_image_jpg(ns_advert.big_pic_list[ns_advert.big_pic_list.index].file_name);
                getglobal("AdvertFrameBigPic"):SetTexture(new_name_);
                getglobal("AdvertFrameBigPicText"):SetText("" .. ns_advert.big_pic_list.index .. "/" .. #ns_advert.big_pic_list);                
            end

            if ns_advert.big_pic_list.index ~= old_ then
                if ns_advert.big_pic_list[ns_advert.big_pic_list.index] and ns_advert.big_pic_list[ns_advert.big_pic_list.index].id then
                    ns_td_exposure_click.add(1401, ns_advert.big_pic_list[ns_advert.big_pic_list.index].id)
                end
            end
        end
    end,

    -- 修改为本地配置处理
    downloadLua_callback = function(ret_table_)
        Log("Local version - downloadLua_callback disabled");
    end,

    -- 检查是否显示的条件
    check_can_show = function(data_, name_)
        local ret_ = ns_advert.func.__check_can_show(data_, name_)
        if not ret_ then
            Log("======ma_check_show_conditions_false=====ad====" .. (data_.id or "no_id") .. " / " .. (data_.title or "no_title"))
        end
        return ret_
    end,

    __check_can_show = function(data_, name_)
        if data_ then        
            if data_.start_time then
                local start_time_ = uu.get_time_stamp(data_.start_time);
                if start_time_ > os.time() then
                    Log("start_time")
                    return false;
                end
            end

            if data_.end_time then
                local end_time_ = uu.get_time_stamp(data_.end_time);
                if end_time_ < os.time() then
                    Log("end_time")
                    return false;
                end
            end

            -- 本地版本简化条件检查
            if data_.apiids then
                -- 如果有apiids限制，检查当前渠道
                local current_apiid = AccountManager:getApiId() or 1;
                if not uu.is_in_table(data_.apiids, current_apiid) then
                    return false
                end
            end

            return true;
        end

        Log("call advert check_can_show no data_");
        return false;
    end,

    -- 其他工具函数保持不变
    reverseFind = function(str, k)
        local ts = string.reverse(str);
        local i = string.find(ts, k);
        if i then
            return #str - i + 1;
        end
        return nil;
    end,

    trimUrlFile = function(url)
        local ret = url;
        local pos = string.find(ret, '?');
        if pos then
            ret = string.sub(ret, 1, pos-1);
        end

        pos = ns_advert.func.reverseFind(ret, '/');
        if pos then
            ret = string.sub(ret, pos+1);
        end

        Log("trim ret=[" .. ret .. "]");
        return ret;
    end,

    -- 完全重写的本地UI重置函数
    resetMAUI = function()
        -- 设置标题
        if ns_advert.server_config and ns_advert.server_config.title then
            getglobal("AdvertFrameTitle"):SetText(ns_advert.server_config.title);
        end

        -- 更新内容 - 使用本地配置
        if ns_advert.server_config and #ns_advert.server_config >= 2 then
            local pics_ = ns_advert.server_config[1];     --1=图片轮播
            Log("local pics_.size=" .. #pics_);

            ns_advert.big_pic_list = { index=0 };

            if pics_ and #pics_ > 0 then
                for i=1, #pics_ do
                    if ns_advert.func.check_can_show(pics_[i], "pics") == true then
                        local file_name;
                        if pics_[i].pic_local then
                            file_name = "ui/mobile/texture/bigtex_comm/"..pics_[i].pic_local;
                        else
                            file_name = "ui/mobile/texture/bigtex_comm/default_ad.png";
                        end

                        if #file_name > 3 then
                            pics_[i].task_id = "ok";
                            local task_ = {
                                file_name = file_name,
                                id = pics_[i].id,
                                action = pics_[i].action,
                                action_url = pics_[i].action_url or "",
                                string_code = pics_[i].action_txt or ""
                            };
                            table.insert(ns_advert.big_pic_list, task_);
                        end
                    end
                end
            end

            local ads_ = ns_advert.server_config[2];  --2=文字列表
            Log("local ads_.size=" .. #ads_);

            if ads_ and #ads_ > 0 then
                ns_advert.open_cell_id = 0;

                local high_ = 300 + #ads_ * ns_advert.CELL_HEIGHT;
                if high_ < 500 then high_ = 500 end
                getglobal("AdvertFrameContentSliderBoxPlane"):SetSize(520, high_);

                for i=1, 15 do
                    if i <= #ads_ then
                        local btn_name = "AdvertSlideCell" .. i;
                        getglobal(btn_name):Show();
                        getglobal(btn_name):SetClientUserData(ns_advert._CELL_ADS_ID_, ads_[i].id);

                        if i == 1 then
                            ns_advert.first_cell_task_id = ads_[i].id
                        end
                        
                        if ads_[i].action and ads_[i].action>0 then
                            getglobal(btn_name .. "InfoGoto"):Show();
                            getglobal(btn_name .. "InfoGoto"):SetClientUserData(ns_advert._CELL_ADS_ID_, ads_[i].id);
                            getglobal(btn_name .. "InfoGoto"):SetClientUserData(ns_advert._GOTO_BTN_TYPE_, ads_[i].action);

                            if ads_[i].action == 99 or ads_[i].action == 98 then
                                local url_ = ads_[i].action_url or "";
                                getglobal(btn_name .. "InfoGoto"):SetClientString(url_);
                            elseif ads_[i].action == 23 then
                                local info_ = ads_[i].action_url or "";
                                getglobal(btn_name .. "InfoGoto"):SetClientString(info_);
                            end
                        else
                            getglobal(btn_name .. "InfoGoto"):Hide();
                        end

                        getglobal(btn_name .. "Text"):SetText(ads_[i].title or "", 98, 65, 48);
                        getglobal(btn_name .. "Text2"):SetText(ads_[i].time or "", 98, 65, 48);
                        getglobal(btn_name .. "InfoRichText"):SetText(ads_[i].content, 140, 103, 84);

                        if ads_[i].action_txt then
                            getglobal(btn_name .. "InfoGotoText"):SetText(ads_[i].action_txt);
                        end
                    else
                        getglobal("AdvertSlideCell" .. i):Hide();
                    end
                end
            end
        end

        ns_advert.func.updateCellPos();
    end,

    -- 更新cell位置
    updateCellPos = function()
        Log("call updateCellPos, open_cell_id=" .. ns_advert.open_cell_id);

        local start_pos = 5
        for i=1, 15 do
            local btn_name = "AdvertSlideCell" .. i;

            getglobal(btn_name):SetPoint("topleft", "AdvertFrameContentSliderBoxPlane", "topleft", 2, start_pos + (i-1)*ns_advert.CELL_HEIGHT);

            if ns_advert.open_cell_id == i then
                getglobal(btn_name .. "Info"):Show();
                getglobal(btn_name .. "Icon1UpDown"):SetAngle(180);
                getglobal(btn_name .. "Icon1Light"):Show();
                start_pos = start_pos + ns_advert.CELL_INFO_HEIGHT;
            else
                getglobal(btn_name .. "Icon1UpDown"):SetAngle(0);
                getglobal(btn_name .. "Info"):Hide();
                getglobal(btn_name .. "Icon1Light"):Hide();
            end
        end
    end,

    -- ========== 新增的本地公告管理函数 ==========
    
    -- 添加本地公告
    addLocalAdvert = function(picAd, textAd)
        -- 确保配置结构存在
        if not ns_advert.server_config then
            ns_advert.server_config = {
                title = "游戏公告",
                {},  -- 图片列表
                {}   -- 文字列表
            }
        end
        
        -- 设置默认值
        picAd = picAd or {
            id = "local_" .. os.time(),
            pic_local = "default_ad.png",
            title = "新本地公告",
            action = 0,
            start_time = os.date("%Y/%m/%d 00:00:00"),
            end_time = os.date("%Y/%m/%d 23:59:59", os.time() + 30*24*60*60)
        }
        
        textAd = textAd or {
            id = picAd.id,  -- 使用相同ID关联
            title = picAd.title,
            content = "这是公告内容...",
            time = os.date("%Y/%m/%d"),
            action = picAd.action,
            action_url = picAd.action_url or "",
            action_txt = picAd.action_txt or "",
            start_time = picAd.start_time,
            end_time = picAd.end_time
        }
        
        -- 添加到图片轮播列表
        table.insert(ns_advert.server_config[1], picAd)
        
        -- 添加到文字公告列表
        table.insert(ns_advert.server_config[2], textAd)
        
        -- 刷新UI
        ns_advert.func.resetMAUI()
    end,

    -- 清除所有本地公告
    clearLocalAdverts = function()
        ns_advert.server_config = {
            title = "游戏公告",
            {},  -- 图片列表
            {}   -- 文字列表
        }
        ns_advert.func.resetMAUI()
    end,

    -- 更新公告标题
    setAdvertTitle = function(title)
        if ns_advert.server_config then
            ns_advert.server_config.title = title or "游戏公告"
            getglobal("AdvertFrameTitle"):SetText(ns_advert.server_config.title)
        end
    end,

    -- 获取当前公告数量
    getAdvertCount = function()
        if ns_advert.server_config and #ns_advert.server_config >= 2 then
            return #ns_advert.server_config[2]  -- 返回文字公告数量
        end
        return 0
    end
};     --end func