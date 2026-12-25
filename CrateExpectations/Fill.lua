local _, A = ...

-- Using a bag slot can sell, deposit or attach an item in these contexts.
-- Check the interaction as well as Blizzard's frames (which addons can hide).
local interactions = {"Merchant","Vendor","Banker","CharacterBanker","AccountBanker",
    "GuildBanker","TradePartner","MailInfo","Auctioneer"}
local windows = {"MerchantFrame","BankFrame","GuildBankFrame","TradeFrame",
    "MailFrame","AuctionFrame","AuctionHouseFrame"}

local function conflict()
    for _, kind in ipairs(interactions) do
        if C_PlayerInteractionManager.IsInteractingWithNpcOfType(Enum.PlayerInteractionType[kind]) then
            return true
        end
    end
    for _, name in ipairs(windows) do
        if _G[name] and _G[name]:IsShown() then return true end
    end
end

local function unavailable(row)
    if not row or row.skip then return "blocked" end
    if InCombatLockdown() then return "combat" end
    if row.crate.unread then return end
    local o = row.pick
    if row.crate.blocked or not o or not o.mat.id or o.bags ~= o.need then return "blocked" end
end

-- Resolve both sides again on the click. Prefer the smallest complete
-- stack; if no one slot can hold the bundle, target the largest stack.
local function resolve(row)
    local reason = unavailable(row)
    if reason then return reason end
    if conflict() then return "interaction" end
    if SpellIsTargeting() or GetCursorInfo() or UnitIsDeadOrGhost("player")
        or UnitCastingInfo("player") or UnitChannelInfo("player") then return "busy" end

    local crate, pick = row.crate, row.pick
    local min = select(5,C_Item.GetItemInfo(crate.id))
    if not min or UnitLevel("player") < min then return "blocked" end
    local sourceBag, sourceSlot, targetBag, targetSlot, size
    local crates, total, free = 0, 0, 0
    for bag=0,Enum.BagIndex.ReagentBag do
        for slot=1,C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag,slot)
            if info and info.itemID == crate.id then
                -- An item:ID action may choose any matching source stack.
                if info.isLocked then return "busy" end
                crates = crates + info.stackCount
                sourceBag, sourceSlot = bag, slot
            elseif info and pick and info.itemID == pick.mat.id then
                local n = info.stackCount
                total = total + n
                if not info.isLocked then
                    free = free + n
                    if not size or (size < pick.need and n > size) or (n >= pick.need and n < size) then
                        targetBag, targetSlot, size = bag, slot, n
                    end
                end
            end
        end
    end
    if not sourceBag or crates ~= crate.count then return "changed" end
    if crate.unread then return end
    if total ~= pick.mat.bags or total < pick.need then return "changed" end
    if free < pick.need then return "busy" end
    -- A bundle can exceed the client stack cap. Let Stock Crate draw the
    -- excess; never move items or tell the player to build an impossible stack.
    if size < pick.need then
        local cap = C_Item.GetItemMaxStackSizeByID(pick.mat.id)
        if not cap or cap < 1 then return "changed" end
        if cap >= pick.need then return "split" end
    end

    local _, spell = C_Item.GetItemSpell(crate.id)
    for _, req in ipairs(A.readLabel(sourceBag,sourceSlot,spell)) do
        if req.need == pick.need and req.name == pick.mat.name and
            (req.id == pick.mat.id or (not req.id and C_Item.GetItemNameByID(pick.mat.id) == req.name)) then
            return nil, targetBag, targetSlot
        end
    end
    return "changed"
end

local function clear(button)
    button:SetAttribute("type",nil)
    button:SetAttribute("item",nil)
    button:SetAttribute("target-bag",nil)
    button:SetAttribute("target-slot",nil)
end

-- Forever's InsecureActionButtonTemplate calls SecureActionButton_OnClick
-- out of combat only. Unlike SecureActionButtonTemplate it does not make
-- the movable planner implicitly protected. Never override its OnClick.
function A.newFill(parent,onAttempt,onBlocked)
    local button = CreateFrame("Button",nil,parent,"InsecureActionButtonTemplate")
    button:Hide()
    button:SetAllPoints(parent)
    button:RegisterForClicks("LeftButtonUp")
    button:SetAttribute("useOnKeyDown",false)
    local bound, pressed, armed
    button:SetScript("OnEnter",function() parent:GetScript("OnEnter")(parent) end)
    button:SetScript("OnLeave",function() parent:GetScript("OnLeave")(parent) end)
    button:SetScript("OnMouseDown",function(_,key)
        pressed = key == "LeftButton" and bound or nil
    end)
    button:SetScript("OnHide",function() pressed = nil end)
    button:SetScript("PreClick",function(self,key)
        clear(self)
        local row = pressed
        pressed, armed = nil, nil
        if key ~= "LeftButton" or not row or not self:IsVisible() then return end
        local why, bag, slot
        if row ~= bound then why = "changed" else why, bag, slot = resolve(row) end
        if why then
            if onBlocked then onBlocked(why) end
            return
        end
        self:SetAttribute("item","item:"..row.crate.id)
        self:SetAttribute("target-bag",bag)
        self:SetAttribute("target-slot",slot)
        self:SetAttribute("type","item")
        armed = row
    end)
    button:SetScript("PostClick",function(self)
        local row = armed
        armed = nil
        clear(self)
        if not row then return end
        if SpellIsTargeting() then
            if onBlocked then onBlocked("target") end
            return
        end
        onAttempt(row) -- the next inventory snapshot, not this click, proves consumption
    end)
    local controller = {}
    function controller:bind(row)
        local why = unavailable(row)
        bound = not why and row or nil
        button:SetShown(bound ~= nil)
        return not why, why
    end
    return controller
end
