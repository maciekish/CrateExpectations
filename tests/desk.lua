local S=dofile("tests/client.lua")
local row, db = S.row, CrateExpectationsDB
local function absent(id) return not pcall(row,id) end
local function refresh()
    S.fire("BAG_UPDATE_DELAYED")
    S.tick(1)
end
local function sources()
    for _,s in ipairs({"auto","bags","bank","alts","ah"}) do
        assert(row("src:"..s):IsVisible())
    end
end
local function select(key) row(key):Click() end

-- Window-first, with our own position, separate from the compact drawer.
SlashCmdList.CRATEEXPECTATIONS()
local f=CrateExpectationsWindow
assert(f:IsVisible() and not S.main:IsShown() and not S.main.bar:IsShown())
local top=row("gear"):GetParent()
top:Fire("OnDragStart")
top:Fire("OnDragStop")
assert(db.window.anchor=="CENTER")
select("gear")
assert(S.settings:IsVisible())
S.settings:Hide()
select("close")
assert(not f:IsShown())
CrateExpectations_Toggle()
sources()
assert(row("fill"):IsVisible() and row("option:Tin Bar").data.complete)
select("90:1")
sources()
assert(absent("fill") and absent("withdraw"))
select("src:bags")
assert(db.plan["90:1"].source=="bags" and row("option:Silverleaf").data.option.wait==14)
select("src:bank")
assert(db.plan["90:1"].source=="bank" and row("option:Silverleaf").data.option.wait==11)
assert(row("option:Silverleaf").data.option.buy==0 and absent("withdraw"))
S.fire("BANKFRAME_OPENED")
local clicked
local withdraw=S.A.withdraw
S.A.withdraw=function(r,open)
    assert(open and r.pick.bank==3 and r.pick.mat.name=="Silverleaf")
    clicked=(clicked or 0)+1
    return true
end
select("withdraw")
assert(clicked==1)
S.bank=2
select("withdraw")
assert(clicked==1,"stale withdrawal")
S.bank=3
S.A.withdraw=withdraw
S.fire("BANKFRAME_CLOSED")
refresh()
select("src:alts")
assert(db.plan["90:1"].alt=="Rowan" and row("option:Silverleaf").data.option.wait==8)
select("src:ah")
assert(row("option:Silverleaf").data.option.buy==14)
select("shopping")
assert(row("cart:Silverleaf").data.option.buy==14 and absent("src:bags"))
select("export")
assert(#S.exported==2)
select("90:1")
select("skip")
assert(db.plan["90:1"].skip and absent("src:bank"))
select("shopping")
assert(absent("cart:Silverleaf"))
select("90:1")
select("skip")
assert(not db.plan["90:1"].skip and db.plan["90:1"].source=="ah")
select("src:auto")
assert(row("option:Silverleaf").data.option.buy==5)
row("option:Peacebloom"):Click("RightButton")
assert(S.query=="Peacebloom" and db.plan["90:1"].name=="Silverleaf")
select("option:Peacebloom")
assert(db.plan["90:1"].name=="Peacebloom")
select("option:Peacebloom")
assert(not db.plan["90:1"])
select("skip")
select("skip")
assert(not db.plan["90:1"])
select("freeze")
assert(db.plan["90:1"].name=="Silverleaf" and db.plan["91:1"].name=="Tin Bar")
S.price=1
S.load()
SlashCmdList.CRATEEXPECTATIONS()
select("90:1")
assert(row("option:Silverleaf").data.complete,"saved bundle changed on reload")
select("option:Silverleaf")
assert(row("option:Peacebloom").data.complete,"unpin did not restore suggestions")
S.price=150
select("scan")
select("src:bags")
S.carried,S.bags[5][1][2]=20,20
refresh()
assert(row("fill"):IsVisible())
sources()
select("src:ah")
assert(row("fill"):IsVisible() and db.plan["90:1"].source=="ah")

-- Click callbacks verify everything again; they must not record success.
Enum.PlayerInteractionType=setmetatable({},{__index=function(_,key) return key end})
C_PlayerInteractionManager={IsInteractingWithNpcOfType=function() return false end}
function SpellIsTargeting() return false end
function GetCursorInfo() end
function UnitIsDeadOrGhost() return false end
function UnitCastingInfo() end
function UnitChannelInfo() end
local function clickFill(expect,change)
    local b=S.wow.find(function(widget) return widget:GetScript("PreClick") end)
    b:Fire("OnMouseDown","LeftButton")
    if change then change() end
    b:Fire("PreClick","LeftButton")
    assert(b:GetAttribute("item")==expect)
    if expect then assert(b:GetAttribute("target-bag")==5) end
    b:Fire("PostClick","LeftButton")
    assert(not b:GetAttribute("item"))
end
clickFill(nil,function() select("src:bank") end)
local combat=false
function InCombatLockdown() return combat end
combat=true
S.fire("PLAYER_REGEN_DISABLED")
S.tick(1)
assert(absent("fill"))
combat=false
S.fire("PLAYER_REGEN_ENABLED")
S.tick(1)
clickFill("item:90")
refresh()
assert(db.plan["90:1"].source=="bank" and row("fill"):IsVisible())

-- Copies of one stack have separate plans. Shift the clicked index only
-- after a count decrease. A click on the first must not erase the second.
S.bags[0][1][2]=8
refresh()
select("90:2")
select("option:Peacebloom")
select("src:ah")
if absent("90:1") then select("leftUp") end
select("90:1")
clickFill("item:90")
S.bags[0][1][2]=7
refresh()
assert(db.plan["90:1"].source=="bank" and db.plan["90:2"].name=="Peacebloom",
    "moving a crate after a failed click retired the wrong plan")
clickFill("item:90")
S.bags[0][1][2]=6
S.bags[5][1][2],S.carried=6,6
refresh()
assert(db.plan["90:1"].name=="Peacebloom" and not db.plan["90:2"])
if absent("leftDown") then select("leftUp") end
select("leftDown")
assert(row("leftUp"):IsVisible())
select("leftUp")
assert(absent("leftUp"))
S.bags[0][1][2]=1
S.text[90]=S.text[90].."\n- 20 Gold Bar\n- 20 Thorium Ore"
refresh()
if absent("rightDown") then select("rightUp") end
assert(row("rightDown"):IsVisible())
select("rightDown")
assert(row("rightUp"):IsVisible())
select("rightUp")
assert(absent("rightUp"))

-- Selecting an owner should never require cycling through names.
MastercraftDB.chars.b={name="Maple",realm="Example",faction="Alliance"}
MastercraftDB.inv.b={bags={[1]=4},bagsScanned=S.now}
local buttons
MenuUtil={TraverseMenu=function() end}
function MenuUtil.CreateContextMenu(anchor,generate)
    buttons={}
    local root={}
    function root:CreateTitle() end
    function root:AddMenuAcquiredCallback() end
    function root:SetScrollMode() end
    function root:CreateButton(text,callback,data)
        buttons[#buttons+1]=function() callback(data) end
    end
    generate(anchor,root)
end
select("90:1")
select("option:Silverleaf")
select("src:alts")
assert(#buttons==3)
buttons[2]()
assert(db.plan["90:1"].alt=="Maple" and row("option:Silverleaf").data.option.alts==4)
select("src:alts")
buttons[1]()
assert(not db.plan["90:1"].alt and row("option:Silverleaf").data.option.alts==10)
select("src:alts")
select("91:1")
buttons[3]()
assert(not db.plan["90:1"].alt,"expired menu changed a different row")

S.bags[0]={{248549,1}}
refresh()
assert(absent("src:ah") and row("fill").caption:GetText()=="Read label")
S.bags[0]={}
refresh()
assert(absent("shopping") and absent("fill") and not next(db.plan))
print("Saved to-do, direct sources, replan, safe fill intent, stack reconciliation and alt menu passed")
