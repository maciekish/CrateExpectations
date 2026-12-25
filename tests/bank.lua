local A = {}
assert(loadfile("CrateExpectations/Bank.lua"))("CrateExpectations", A)

local herb, crate = 765, 248682
local bags, row, flags, cursor, take, place, clears, serial
local function item(id,n)
    serial = serial+1
    return {itemID=id,stackCount=n,guid=serial,hyperlink="item:"..id}
end
local function reset()
    serial, take, place, clears, cursor = 0,0,0,0,nil
    bags = {[0]={item(crate,1),item(herb,6)},[1]={},[5]={},[6]={item(herb,20)},[14]={}}
    flags = {tabs={15,6,14},capacity={[0]=3},family={},active=0}
    row = {crate={id=crate},index=1,pick={mat={id=herb,bags=6,bank=20},need=20,bags=6,bank=14}}
end

Enum = {BagIndex={ReagentBag=5,CharacterBankTab_1=6,CharacterBankTab_9=14},BankType={Character=0,Account=1}}
function InCombatLockdown() return flags.combat end
function SpellIsTargeting() return flags.cast end
function GetCursorInfo() if cursor then return "item",cursor.itemID end end
function ClearCursor()
    clears=clears+1
    assert(cursor.itemID==herb, "must never clear another cursor item")
    local src=bags[cursor.bag][cursor.slot]
    if src then src.stackCount=src.stackCount+cursor.stackCount
    else bags[cursor.bag][cursor.slot]=cursor end
    cursor=nil
end
BankFrame={IsShown=function() return not flags.closed end,
    GetActiveBankType=function() return flags.active end}
C_Bank={CanUseBank=function(k) return k==0 and not flags.denied end,
    FetchPurchasedBankTabIDs=function(k) assert(k==0); return flags.tabs end}
ItemLocation={CreateFromBagAndSlot=function(_,b,i) return bags[b][i] end}
bit={band=function(mask,family) return mask==family and mask or 0 end}
C_Item={
    GetItemFamily=function() return 32 end,
    GetItemMaxStackSizeByID=function() return flags.stack or 20 end,
    GetItemGUID=function(loc) return loc.guid end,
    IsLocked=function(loc) return loc.locationLocked end,
    GetItemCount=function(id,bank)
        local n=0
        for b,items in pairs(bags) do
            if b<6 or bank then
                for _,x in pairs(items) do if x.itemID==id then n=n+x.stackCount end end
            end
        end
        return n
    end
}
C_Container={}
function C_Container.GetContainerNumSlots(b)
    assert(b<=14,"inspected an account bank slot")
    return flags.capacity[b] or #(bags[b] or {})
end
function C_Container.GetContainerItemInfo(b,i) return bags[b][i] end
function C_Container.GetContainerFreeSlots(b)
    local t={}
    for i=1,C_Container.GetContainerNumSlots(b) do
        if not bags[b][i] then t[#t+1]=i end
    end
    return t
end
function C_Container.GetContainerNumFreeSlots(b)
    return #C_Container.GetContainerFreeSlots(b), flags.family[b] or 0
end
local function pickup(b,i,n)
    assert(not cursor and b>=6 and b<=14 and not flags.closed and not flags.combat)
    local src=bags[b][i]
    assert(src.itemID==herb and not src.isLocked and not src.locationLocked)
    take=take+1
    if flags.failPick then error("rejected by game") end
    if n then
        assert(n>0 and n<src.stackCount)
        src.stackCount=src.stackCount-n
        cursor=item(herb,n)
    else
        cursor,bags[b][i]=src,nil
    end
    cursor.bag,cursor.slot=b,i
    if flags.after then flags.after() end
end
C_Container.SplitContainerItem=pickup
function C_Container.PickupContainerItem(b,i)
    if not cursor then return pickup(b,i) end
    place=place+1
    if flags.failDrop then error("drop rejected") end
    if flags.noDrop then return end
    assert(b<=5 and not flags.closed and not flags.combat)
    local prev=bags[b][i]
    if prev then
        assert(prev.itemID==cursor.itemID and prev.stackCount+cursor.stackCount<=20 and not prev.isLocked)
        prev.stackCount=prev.stackCount+cursor.stackCount
    else
        bags[b][i]=cursor
    end
    cursor=nil
end
local function takeOne(n)
    local before=C_Item.GetItemCount(herb,true)
    local ok,count=A.withdraw(row,true)
    assert(ok and count==n and take==1 and place==1 and not cursor and clears==0,tostring(count))
    assert(C_Item.GetItemCount(herb)==row.pick.mat.bags+n and C_Item.GetItemCount(herb,true)==before)
end
local function refused(atBank)
    local ok,msg=A.withdraw(row,atBank~=false)
    assert(ok==false and type(msg)=="string" and #msg>0)
    assert(take==0 and place==0 and clears==0)
end

reset()
takeOne(14)
assert(bags[0][2].stackCount==20 and not bags[0][3] and bags[6][1].stackCount==6)
assert(not A.withdraw(row,true) and take==1,"stale double click withdrew twice")
reset()
bags[6][1].stackCount=6
bags[14][1]=item(herb,14)
takeOne(14)
assert(not bags[14][1] and bags[6][1].stackCount==6,"prefer exact source")
reset()
bags[6][1].stackCount=5
bags[14]={item(herb,7),item(herb,8)}
takeOne(8)
assert(not bags[14][2],"one source only; never queue remainder")
reset()
-- The six in bags are reserved for a different crate.
row.pick.bags,row.pick.bank=0,20
takeOne(20)
assert(bags[0][3].stackCount==20 and bags[0][2].stackCount==6)
reset()
flags.capacity[0],flags.stack=2,10
takeOne(4)
reset()
bags[0][2].isLocked=true
flags.capacity[0],flags.capacity[1],flags.capacity[5]=2,1,1
flags.family[1],flags.family[5]=1,32
takeOne(14)
assert(not bags[1][1] and bags[5][1].stackCount==14,"wrong specialty bag")
reset()
bags[0][2].isBound=true
flags.capacity[0]=2
refused()
reset()
refused(false)
for _,v in ipairs({"combat","cast","closed","denied"}) do flags[v]=true; refused(); flags[v]=nil end
flags.active=1; refused(); flags.active=0
cursor=item(herb,1); refused(); assert(cursor.stackCount==1); cursor=nil
flags.tabs={15}; refused(); flags.tabs=nil; refused()
reset()
for _,v in ipairs({"isLocked","locationLocked","hasLoot"}) do
    bags[6][1][v]=true; refused(); bags[6][1][v]=nil
end
row.index=2; refused(); row.index=1
row.skip=true; refused(); row.skip=nil
row.pick.mat.bank=19; refused(); row.pick.mat.bank=20
row.crate.blocked="Requires level 50"; refused(); row.crate.blocked=nil
row.pick.bank=15; refused()
row.pick.bank=0; refused()
row.pick.bank=2.5; refused()
row.pick=nil; refused()

-- The game may invalidate a verified slot while the item is on the cursor.
for _,after in ipairs({
    function() flags.closed=true end,
    function() flags.combat=true end,
    function() bags[0][2].isLocked=true end,
    function() bags[0][2]=item(herb,6) end,
    function() flags.failDrop=true end,
    function() flags.noDrop=true end
}) do
    reset()
    flags.after=after
    assert(not A.withdraw(row,true) and not cursor and clears==1 and bags[6][1].stackCount==20)
end
reset()
bags[0][2].isLocked=true
flags.after=function() bags[0][3]=item(99,1) end
assert(not A.withdraw(row,true) and place==0 and clears==1 and bags[0][3].itemID==99)
reset()
flags.after=function() cursor=item(99,1) end
assert(not A.withdraw(row,true) and place==0 and clears==0 and cursor.itemID==99)
reset()
flags.failPick=true
assert(not A.withdraw(row,true) and take==1 and place==0 and clears==0)
print("PASS: one bank transfer per click, exact split, no swaps, locked/full/stale and rollback")
