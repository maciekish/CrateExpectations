-- Exercise the real click contract without executing a game action.
local library = os.getenv("SWICUI_DIR") or "../SwicUI"
dofile(library.."/tests/wow.lua")
local A = {}
for _,file in ipairs({"Inventory","Fill"}) do
    assert(loadfile("CrateExpectations/"..file..".lua"))("CrateExpectations",A)
end
local combat, targeting, cursor, casting, interaction, level = false,false,nil,nil,nil,35
function InCombatLockdown() return combat end
function UnitCastingInfo() return casting end
function UnitChannelInfo() end
function UnitIsDeadOrGhost() return false end
function UnitLevel() return level end
function SpellIsTargeting() return targeting end
function GetCursorInfo() return cursor end
Enum = {BagIndex={ReagentBag=5},PlayerInteractionType={Merchant=5,Vendor=12,Banker=8,
    CharacterBanker=67,AccountBanker=68,GuildBanker=10,TradePartner=1,MailInfo=17,Auctioneer=21}}
C_PlayerInteractionManager = {IsInteractingWithNpcOfType=function(kind)
    assert(kind)
    return interaction == kind
end}

local label, material, maxStack = "- 10 Bars", "Bars", 20
local function item(id,count,locked)
    return {itemID=id,stackCount=count,isLocked=locked}
end
local bags = {[0]={item(24,2),item(31,15)},[5]={item(31,10)},[6]={item(31,100)}}
C_Item = {
    GetItemInfo=function() return "Box",nil,nil,nil,10 end,
    GetItemNameByID=function(id) if id == 31 then return material end end,
    GetItemMaxStackSizeByID=function(id) assert(id==31); return maxStack end,
    GetItemSpell=function(id) assert(id==24); return "Stock Crate",50 end,
}
C_Container = {
    GetContainerNumSlots=function(bag) assert(bag<=5); return #(bags[bag] or {}) end,
    GetContainerItemInfo=function(bag,slot) return bags[bag][slot] end,
}
C_TooltipInfo = {GetBagItem=function(bag,slot)
    assert(bags[bag][slot].itemID==24)
    return {lines={{leftText=label}}}
end}

local parent = CreateFrame("Button",nil,UIParent)
local hover
parent:SetScript("OnEnter",function(self) hover=self end)
parent:SetScript("OnLeave",function() hover=nil end)
local create, button, attrs, registered = CreateFrame,nil,{}
function CreateFrame(kind,name,p,template)
    assert(kind=="Button" and not button and p==parent and template=="InsecureActionButtonTemplate")
    button = create(kind,name,p)
    function button:SetAttribute(key,value) attrs[key]=value end
    function button:RegisterForClicks(...) registered=table.concat({...},",") end
    -- The addon must not replace the template's native click handler.
    button:SetScript("OnClick",error)
    return button
end

local attempted, refused
local control = A.newFill(parent,function(row) attempted=row end,function(reason) refused=reason end)
assert(button:GetScript("OnClick")==error and not button:IsShown())
assert(select(2,button:GetPoint())==parent and registered=="LeftButtonUp" and attrs.useOnKeyDown==false)
local box = {id=24,count=2}
local row = {crate=box,key="24:2",index=2,pick={need=10,bags=10,mat={name="Bars",id=31,bags=25}}}
local unread = {crate={id=42,count=1,unread=true,blocked="Read the label"},key="42:1"}
local function idle()
    assert(not attrs.type and not attrs.item and not attrs["target-bag"] and not attrs["target-slot"])
end
local function click(before,after,buttonName)
    attempted, refused = nil,nil
    local key = buttonName or "LeftButton"
    button:Fire("OnMouseDown",key)
    if before then before() end
    idle()
    button:Fire("PreClick",key)
    local action = {kind=attrs.type,item=attrs.item,bag=attrs["target-bag"],slot=attrs["target-slot"]}
    if after then after() end
    button:Fire("PostClick",key)
    idle()
    return action
end
local function deny(why)
    local a = click()
    assert(not a.kind and not a.item and not a.bag and not a.slot and not attempted)
    assert(refused==why,tostring(refused).." instead of "..why)
end
assert(not control:bind(nil) and not control:bind({skip=true}))
assert(not control:bind({crate=box}) and not control:bind({crate=box,pick={mat={},need=10,bags=10}}))
row.pick.bags=8
assert(not control:bind(row))
row.pick.bags=10
assert(control:bind(row) and button:IsVisible())
button:Fire("OnEnter"); assert(hover==parent)
button:Fire("OnLeave"); assert(not hover)
assert(not click(nil,nil,"RightButton").kind and not attempted)
button:Fire("PreClick","LeftButton"); idle() -- no mouse press
local a = click()
assert(a.kind=="item" and a.item=="item:24" and a.bag==5 and a.slot==1)
assert(attempted==row and not refused and box.count==2 and row.pick.mat.bags==25)
-- Sort bags after press: live slots win, including bag zero.
a = click(function()
    bags[0],bags[5]={item(31,10),item(25,1)},{item(24,2),item(31,15)}
end)
assert(a.bag==0 and a.slot==1 and attempted==row)
bags[5][1]=item(25,1); deny("changed") -- replaced crate
bags[5][1]=item(24,1); deny("changed") -- fewer copies
bags[5][1]=item(24,2,true); deny("busy")
bags[5][1]=item(24,2)
bags[0][1]=item(31,9); deny("changed") -- total changed despite sufficient other stack
bags[0][1]=item(31,10,true)
a=click()
assert(a.bag==5 and a.slot==2 and attempted==row)
bags[5][2].isLocked=true; deny("busy")
bags[0]={item(31,8),item(31,8)}
bags[5][2]=item(31,9); deny("split")
maxStack=nil; deny("changed"); maxStack=20
-- The requested amount can exceed the actual stack cap. Native targeting
-- must still be possible, while checking the whole unlocked quantity.
bags[0]={item(31,5),item(31,20)}
bags[5][2]=item(31,20)
row.pick.bags,row.pick.need,row.pick.mat.bags,label=45,45,45,"- 45 Bars"
a=click()
assert(a.kind=="item" and a.bag==0 and a.slot==2 and attempted==row, "bundle exceeds client stack cap")
bags[0][1].isLocked=true; deny("busy")
row.pick.bags,row.pick.need,row.pick.mat.bags,label=10,10,25,"- 10 Bars"
bags[5][2]=item(31,9)
bags[0]={item(31,16)}
label="- 11 Bars"; deny("changed")
label="- 10 |Hitem:33:0|h[Bars]|h"; deny("changed")
label="- 10 Bars"
material="Other"; deny("changed")
material="Bars"
level=9; deny("blocked")
level=35
cursor="item"; deny("busy"); cursor=nil
targeting=true; deny("busy"); targeting=false
casting="Spell"; deny("busy"); casting=nil
for _,kind in pairs(Enum.PlayerInteractionType) do interaction=kind; deny("interaction") end
interaction=nil
MerchantFrame=create("Frame",nil,UIParent); deny("interaction"); MerchantFrame:Hide()
combat=true; deny("combat")
assert(not control:bind(row) and not button:IsShown())
combat=false
assert(control:bind(row))
a=click(nil,function() targeting=true end)
assert(a.kind=="item" and refused=="target" and not attempted)
targeting=false
bags[0][2]=item(42,1)
a=click(function() assert(control:bind(unread)) end)
assert(not a.kind and not attempted and refused=="changed")
a=click()
assert(a.kind=="item" and a.item=="item:42" and not a.bag and not a.slot and attempted==unread)
a=click(function() control:bind(nil) end)
assert(not a.kind and not attempted and not button:IsShown())
-- A synchronous bag update during native targeting must not clear the armed pair.
assert(control:bind(row))
a=click(nil,function()
    control:bind(nil)
    assert(attrs.item=="item:24" and attrs["target-bag"]==0 and attrs["target-slot"]==1)
end)
assert(attempted==row and not button:IsShown())
print("PASS: click-bound reading and filling, split stacks, moved slots, combat and stale plans")
