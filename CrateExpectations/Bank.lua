local _, A = ...

local changed = "The crate or stock changed. Refresh and try again."
local failed = "Transfer failed. Check your bags and cursor."

local function personalBank()
    return BankFrame and BankFrame:IsShown() and BankFrame.GetActiveBankType
        and BankFrame:GetActiveBankType() == Enum.BankType.Character
        and C_Bank.CanUseBank(Enum.BankType.Character)
end

local function busy()
    return InCombatLockdown() or SpellIsTargeting()
end

local function unlocked(bag, slot, info)
    if not info or info.isLocked or info.hasLoot then return end
    local loc = ItemLocation:CreateFromBagAndSlot(bag,slot)
    if not C_Item.IsLocked(loc) then return C_Item.GetItemGUID(loc) end
end

-- Never cross into the account bank. Prefer an exact stack, then the
-- largest unlocked stack so that a second click is seldom necessary.
local function source(id, wanted)
    local best
    for _, tab in ipairs(C_Bank.FetchPurchasedBankTabIDs(Enum.BankType.Character) or {}) do
        if tab >= Enum.BagIndex.CharacterBankTab_1 and tab <= Enum.BagIndex.CharacterBankTab_9 then
            for slot = 1, C_Container.GetContainerNumSlots(tab) do
                local info = C_Container.GetContainerItemInfo(tab,slot)
                if info and info.itemID == id and info.stackCount > 0 then
                    local guid = unlocked(tab,slot,info)
                    if guid and (info.stackCount == wanted or not best or info.stackCount > best.count) then
                        best = {bag=tab,slot=slot,guid=guid,count=info.stackCount,link=info.hyperlink,bound=info.isBound}
                        if best.count == wanted then return best end
                    end
                end
            end
        end
    end
    return best
end

-- Use partial stacks before consuming an empty slot when the full move
-- fits. Never place an item in an empty specialty slot of an unknown type.
local function destination(src, id, amount)
    local limit = C_Item.GetItemMaxStackSizeByID(id) or 0
    local family = C_Item.GetItemFamily(id) or 0
    local empty, partial
    for bag = 0, Enum.BagIndex.ReagentBag do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag,slot)
            if info and info.itemID == id and info.stackCount < limit and
                info.hyperlink == src.link and info.isBound == src.bound then
                local guid = unlocked(bag,slot,info)
                local n = math.min(amount,limit-info.stackCount)
                if guid and (not partial or n > partial.amount) then
                    partial = {bag=bag,slot=slot,guid=guid,count=info.stackCount,amount=n}
                    if n == amount then return partial end
                end
            end
        end
        local free, mask = C_Container.GetContainerNumFreeSlots(bag)
        if not empty and free > 0 and (bag == 0 or (mask == 0 and bag < Enum.BagIndex.ReagentBag)
            or (mask and bit.band(mask,family) ~= 0)) then
            local slots = C_Container.GetContainerFreeSlots(bag)
            if slots and slots[1] then empty = {bag=bag,slot=slots[1],amount=amount} end
        end
    end
    return empty or partial
end

local function unchanged(loc, id)
    local info = C_Container.GetContainerItemInfo(loc.bag,loc.slot)
    if not loc.guid then
        if info then return false end
        for _, slot in ipairs(C_Container.GetContainerFreeSlots(loc.bag) or {}) do
            if slot == loc.slot then return true end
        end
        return false
    end
    return info and info.itemID == id and info.stackCount == loc.count
        and unlocked(loc.bag,loc.slot,info) == loc.guid
end

local function place(dst, id)
    local kind, held = GetCursorInfo()
    if kind ~= "item" or held ~= id or busy() or not personalBank() or not unchanged(dst,id) then return false end
    return C_Container.PickupContainerItem(dst.bag,dst.slot) ~= false
end

-- One explicit click requests one stack at most. No retry, queue or
-- optimistic inventory update: BAG_UPDATE_DELAYED reconciles the result.
function A.withdraw(row, atBank)
    if not atBank or not personalBank() then return false, "Open your character bank first." end
    if busy() or GetCursorInfo() then return false, "Finish combat or clear your cursor first." end
    local pick = row and row.pick
    local mat = pick and pick.mat
    local id = mat and mat.id
    local n = pick and pick.bank
    if not id or row.skip or not row.crate or not row.crate.id or row.crate.blocked or
        type(n) ~= "number" or n <= 0 or n % 1 ~= 0 or not pick.need or n > pick.need - (pick.bags or 0) or
        (C_Item.GetItemCount(row.crate.id) or 0) < (row.index or 1) or
        not mat.bags or C_Item.GetItemCount(id) ~= mat.bags then return false, changed end
    if mat.bank and (n > mat.bank or C_Item.GetItemCount(id,true,false,true,false) ~= mat.bags + mat.bank) then
        return false, changed
    end

    local src = source(id,n)
    if not src then return false, "No unlocked stack in your character bank." end
    local dst = destination(src,id,math.min(n,src.count))
    if not dst then return false, "Make room in your bags first." end
    if not unchanged(src,id) or not unchanged(dst,id) or not personalBank() or busy() or GetCursorInfo() then
        return false, changed
    end

    local ok, result
    if dst.amount < src.count then
        ok, result = pcall(C_Container.SplitContainerItem,src.bag,src.slot,dst.amount)
    else
        ok, result = pcall(C_Container.PickupContainerItem,src.bag,src.slot)
    end
    if ok and result ~= false then ok, result = pcall(place,dst,id) end
    local kind, held = GetCursorInfo()
    if kind == "item" and held == id then ClearCursor() end
    if not ok or not result or kind then return false, failed end
    return true, dst.amount
end
