local _, A = ...
local events, pins = CreateFrame("Frame"), {}
local db, atBank, scheduled, poll
local attempts, queue = 0, nil

-- Coalesce event bursts. Limit cold-cache retries even if a client never
-- resolves a localized item name, and don't keep a polling timer while hidden.
local function refresh()
    local crates, stock, pending, counts = A.inventory(CrateExpectationsStock, atBank, time(),queue)
    local waiting = pending or not crates
    if crates then
        A.reconcile(crates,counts)
        local result = A.plan(crates,stock,pins,db.enabled)
        result.atBank = atBank
        A.display(result)
    end
    if waiting and attempts < 3 and not scheduled then
        attempts = attempts + 1
        scheduled = true
        C_Timer.After(attempts,function() scheduled=nil; refresh() end)
    end
    return crates ~= nil
end

queue = function()
    if scheduled then return end
    scheduled = true
    C_Timer.After(.2,function() scheduled=nil; refresh() end)
end

local function watch()
    poll = nil
    if A.visible() then
        refresh()
        poll = C_Timer.NewTimer(15,watch)
    end
end

local function manual()
    attempts = 0
    local ok = refresh()
    if not poll then poll = C_Timer.NewTimer(15,watch) end
    return ok
end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent",function(_,event)
    if event == "PLAYER_LOGIN" then
        CrateExpectationsDB = CrateExpectationsDB or {classTheme=true}
        CrateExpectationsStock = CrateExpectationsStock or {}
        db = CrateExpectationsDB
        db.enabled = db.enabled or {}
        db.enabled.drawer = db.enabled.drawer == true
        db.enabled.minimap = db.enabled.minimap == true
        pins = A.loadPlan(db)
        A.initPanel(db,pins,manual)
        for _,e in ipairs({"BAG_UPDATE_DELAYED","PLAYER_ENTERING_WORLD","BANKFRAME_OPENED","BANKFRAME_CLOSED",
            "PLAYERBANKSLOTS_CHANGED","AUCTION_HOUSE_CLOSED","PLAYER_LEVEL_UP","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_LOGOUT"}) do events:RegisterEvent(e) end
        A.watchMarket(queue)
        refresh()
    elseif event == "PLAYER_LOGOUT" then
        local crates,_,_,counts = A.inventory(CrateExpectationsStock,atBank,time())
        A.reconcile(crates,counts)
    else
        attempts = 0
        if event == "BANKFRAME_OPENED" then atBank = true; refresh()
        elseif event == "BANKFRAME_CLOSED" then atBank = false end
        queue()
    end
end)
