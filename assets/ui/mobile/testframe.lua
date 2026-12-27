-- 开始拖拽（由 OnMouseDown 触发）
function TestFrame_OnMouseDown()
    local f = getglobal("TestFrame")
    if f then
        -- 参数：拖拽标识名称，x偏移，y偏移，模式（1=跟随）
        UIBeginDrag("TestFrame", 0, 0, 1)
    end
end

-- 结束拖拽（由 OnMouseUp 触发）
function TestFrame_OnMouseUp()
    UIEndDrag("TestFrame")
end

-- 其他辅助函数（关闭按钮等）
function TestFrame_Close()
    local f = getglobal("TestFrame")
    if f then f:Hide() end
end

function TestFrame_OnTestClick()
    if ShowGameTips then ShowGameTips("测试按钮被点击", 2) end
end

function ShowTestFrame()
    local f = getglobal("TestFrame")
    if f then f:Show() end
end