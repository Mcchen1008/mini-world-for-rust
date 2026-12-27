-- ui/mobile/record.lua

local frameShowTimes = {}
local frameTickers = {}

function ShowRecordWithAutoHide(frameName)
    local frame = getglobal(frameName)
    if not frame then return end
    
    frame:Show()
    
    frameShowTimes[frameName] = os.time()
    
    if frameTickers[frameName] then
        frameTickers[frameName]:Cancel()
    end
    
    frameTickers[frameName] = C_Timer.NewTicker(1, function()
        local showTime = frameShowTimes[frameName]
        if showTime and os.time() - showTime >= 5 then
            if frame and not frame:IsHidden() then
                frame:Hide()
            end
            frameShowTimes[frameName] = nil
            frameTickers[frameName]:Cancel()
            frameTickers[frameName] = nil
        end
    end)
end

function HideRecordImmediately(frameName)
    local frame = getglobal(frameName)
    if not frame then return end
    
    frame:Hide()
    
    frameShowTimes[frameName] = nil
    if frameTickers[frameName] then
        frameTickers[frameName]:Cancel()
        frameTickers[frameName] = nil
    end
end