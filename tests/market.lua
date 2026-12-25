local A, caller = {}, "CrateExpectations"
assert(loadfile(caller .. "/Market.lua"))(caller, A)
local now, realm, side = 1700000000, "CAMWOW EU5 Realm 8 PvP", "Alliance"
function time() return now end
function GetRealmName() return realm end
function UnitFactionGroup() return side end
function UnitGUID() return "Player-123-ABC" end
assert(A.realm() == "eu-pvp" and A.serverOf("EU1 Realm 2 PvP") == A.realm())
assert(A.serverOf("US Realm 1") == "us-normal")
assert(A.serverOf("NA Realm 4 PvE") == "us-normal")
assert(A.serverOf("KR1 Realm 8 RP PvP") == "kr-roleplay-pvp")
assert(A.serverOf("TW Realm 2 HC") == "tw-hardcore")
assert(A.serverOf("CN Realm 3 RP") == "cn-roleplay")
assert(A.serverOf("Forever") == "Forever" and A.serverOf(nil) == "")
assert(not A.quote(1) and not A.quote(nil, "Copper Ore"))
A.watchMarket(function() error("not installed") end)
assert(A.export({{name="Copper Ore", buy=5}}) == false and not A.skillet("Copper Ore"))

local item = {p=10, t=now-300, n=7, tiers={{23,5},{10,2}}}
local book = {items={[1]=item}, lastScan=now}
MastercraftDB = {prices={["eu-pvp-Alliance"]=book},
    chars={[UnitGUID()]={realm="EU Realm 9 PvP"}}}
realm = ""
assert(A.realm() == "eu-pvp")
MastercraftDB.chars[UnitGUID()].realm = nil
assert(A.realm() == "" and not A.quote(1))
realm = "EU Realm 7 PvP"
side = "Horde"
assert(not A.quote(1))
side = "Alliance"
local q = A.quote(1, nil, now)
assert(q.source == "Mastercraft" and q.age == "5m" and not q.stale and q.unit == 10)
assert(q.available == 7 and q.tiers[1][1] == 10 and q.tiers[1][2] == 2 and q.tiers[2][1] == 23)
q.tiers[1][2] = 999
assert(item.tiers[1][1] == 23 and item.tiers[2][2] == 2, "foreign price book mutated")
item.tiers = {{10,20}}
assert(not A.quote(1).tiers and A.quote(1).available == 7)
item.tiers = {{10,2},{0,3}}
assert(not A.quote(1).tiers)
item.tiers = nil
item.nt = 1
assert(not A.quote(1))
item.nt, item.gone = nil, true
assert(not A.quote(1))
item.gone, item.n = nil, 0
assert(not A.quote(1))
item.n, item.t = 3, now+3600
assert(A.quote(1).stale and A.quote(1).age == "unknown")
item.t = now
assert(A.quote(1).age == "<1m")
item.t = now - 21600
assert(A.quote(1).age == "6h" and A.quote(1).stale, "full scan timestamp must not mask stale item")
item.t = now - 2*86400
assert(A.quote(1).age == "2d")

local api, price, days, lastID = {}, 5, 1
Auctionator = {API={v1=api}}
function api.GetAuctionPriceByItemID(who, id)
    assert(who == caller)
    lastID = id
    return price
end
function api.GetAuctionAgeByItemID(who, id)
    assert(who == caller and lastID == id)
    return days
end
q = A.quote(1)
assert(q.source == "Auctionator" and q.age == "1d" and q.stale and q.unit == 5)
item.t = now - 21600
assert(A.quote(1).source == "Mastercraft", "yesterday displaced a more recent quote")
days = 0
q = A.quote(1)
assert(q.source == "Auctionator" and q.age == "today" and not q.stale and not q.tiers)
item.t = now - 21599
assert(A.quote(1).source == "Mastercraft", "lower unit price displaced recent timestamp")
item.t, days = nil, nil
assert(A.quote(1).stale and A.quote(1).source == "Mastercraft")
assert(A.quote(2).age == "unknown" and A.quote(2).stale)
days = -1
assert(A.quote(2).stale)
price = 0
assert(not A.quote(2))
price = 12
C_Item = {
    GetItemInfoInstant=function(n) if n=="Tin Ore" then return 2771 end end,
    GetItemInfo=function(n)
        if n=="Copper Ore" then return n, "|Hitem:2770:0|h[Copper Ore]|h" end
        if n=="Wrong" then return "Other", "item:2770" end
        error("cold cache")
    end
}
assert(A.quote(nil,"Tin Ore").unit == 12 and lastID == 2771)
assert(A.quote(nil,"Copper Ore").unit == 12 and lastID == 2770)
assert(A.cachedID("Copper Ore") == 2770 and not A.cachedID("Wrong"))
assert(not A.quote(nil,"Wrong") and not A.quote(nil,"Unknown") and not A.quote(nil,""))
api.GetAuctionPriceByItemID = function() error("auction data not ready") end
assert(not A.quote(2) and A.quote(1).source == "Mastercraft")

local calls, changes, notify = 0, 0
local function refresh() changes = changes + 1 end
api.RegisterForDBUpdate = function() error("not ready") end
A.watchMarket(refresh)
function api.RegisterForDBUpdate(who, cb)
    assert(who == caller)
    calls, notify = calls + 1, cb
end
A.watchMarket(refresh)
A.watchMarket(refresh)
assert(calls == 1 and changes == 0)
notify()
assert(changes == 1)

local writes, terms = 0
function api.CreateShoppingList(who, label, list)
    assert(who == caller and label == "Crate Expectations")
    writes, terms = writes + 1, list
end
function api.ConvertToSearchString(who, term)
    assert(who == caller and term.isExact)
    if term.searchString == "Bad" then error("not supported") end
    return term.searchString .. ":" .. term.quantity
end
local one = {name="Tin Ore", buy=2}
assert(not A.export({}) and not A.export(nil))
assert(not A.export({one,{name="Bad", buy=1}}))
assert(not A.export({one,{buy=2}}) and not A.export({one,{name="Bad;query", buy=1}}))
assert(not A.export({one,{name="Copper Ore", buy=0}}) and not A.export({[2]=one}))
assert(writes == 0, "incomplete input replaced a real shopping list")
assert(A.export({one,{name="Copper Ore",buy=3},one}))
assert(writes == 1 and #terms == 2 and terms[1] == "Tin Ore:4" and terms[2] == "Copper Ore:3")
assert(one.buy == 2, "modified plan")
api.CreateShoppingList = function() return false end
assert(not A.export({one}))
api.CreateShoppingList = function() error("retrying would duplicate the write") end
assert(not A.export({one}))

local box = {text="untouched"}
Skillet, SkilletSearchBox = {currentTrade=1}, box
function box:IsVisible() return self.visible end
box.visible = true
assert(not A.skillet("Tin Ore"), "search box is still loading")
box.visible = false
function box:SetText(name) self.text = name end
function box:GetText() return self.text end
assert(not A.skillet("Tin Ore") and box.text == "untouched")
box.visible = true
assert(not A.skillet("") and box.text == "untouched")
assert(A.skillet("Tin Ore") and box.text == "Tin Ore")
box.SetText = function() error("window closed") end
assert(not A.skillet("Copper Ore") and box.text == "Tin Ore")
print("PASS market scope, price age and depth, click-only Auctionator export and Skillet search")

-- Resolve a previously unseen name using only locally cached market IDs,
-- ignoring equipment variants, uncached items and ambiguous item names.
local reads, queue, updates = 0, {}, 0
C_Timer={After=function(_,callback) queue[#queue+1]=callback end}
function C_Item.IsItemDataCachedByID(id) return id~=36 end
function C_Item.GetItemNameByID(id)
    assert(id~=36,"uncached name requested")
    reads=reads+1
    return ({[3]="New herb",[35]="Shimmering Dust",[41]="Twin",[42]="Twin"})[id]
end
local database={["3"]={},["36"]={},["g:555"]={},["41"]={},["42"]={}}
for i=100,450 do database[tostring(i)]={} end
Auctionator.Database={db=database}
book.items[35]={p=4,t=now}
local names={["New herb"]={},["Shimmering Dust"]={},Twin={},Unknown={}}
local function changed() updates=updates+1 end
A.indexMarket(names,now,changed)
assert(reads<=160 and #queue==1)
while #queue>0 do table.remove(queue,1)() end
A.indexMarket(names,now+1,changed)
assert(#queue==0 and updates==1 and names["New herb"].id==3 and names["Shimmering Dust"].id==35)
assert(not names.Twin.id and not names.Unknown.id)
print("PASS: dynamic local price-book ID index, ambiguity and throttling")
