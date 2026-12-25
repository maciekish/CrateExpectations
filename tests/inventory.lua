local S = dofile("tests/client.lua")
local A = S.A
local function inventory(bank)
    return A.inventory(CrateExpectationsStock,bank,time())
end
-- A compact spell description, rendered list, colored links, localized names.
local opts = A.parse("Level 40|n- 7 |cff00ff00|Hitem:42:0|h[Love's Labour]|h|r\r\n• 5 × Nieuwe kruiden\n– 3\194\160Herbe d’été")
assert(#opts==3 and opts[1].id==42 and opts[1].name=="Love's Labour" and opts[1].need==7)
assert(opts[2].name=="Nieuwe kruiden" and opts[3].name=="Herbe d’été")
assert(#A.parse("Requires level 30\nSell: 5\n- 0 Ore")==0)
assert(#A.parse("- 2 Ore\n- ???")==0 and #A.parse("- 1 Ore|n- 2 Ore")==0)
assert(#A.parse("- 2 Ore\n- 2 Ore")==1)
local crates,stock = inventory()
assert(#crates==3 and #crates[1].options==4 and crates[1].label=="Apprentice Herbs")
local m=stock.Silverleaf
assert(m.bags==6 and m.bank==3 and m.alts==6 and #m.owners==1 and m.owners[1].bank==2)
local h = CrateExpectationsStock
h.alt = {name="Rowan",realm="Example",faction="Alliance",bags={[1]=88},bank={[1]=3},
    bagsScanned=S.now-60,bankScanned=S.now-5}
h.other={realm="Different",faction="Alliance",bags={[1]=999}}
h.enemy={realm="Example",faction="Horde",bags={[1]=999}}
local _,mixed = inventory(true)
assert(mixed.Silverleaf.alts==7 and #mixed.Silverleaf.owners==1, "newest per location; ignore wrong realm/faction")
assert(h.me.bank[1]==3 and h.me.bags[1]==6)
-- The source picker cycles through transferable copies in a stable order,
-- even when the character snapshots come from different providers.
h.zed = {name="Zed",realm="Example",faction="Alliance",bags={[1]=4},bagsBound={[1]=3}}
MastercraftDB.chars.ada = {name="Ada",realm="Example",faction="Alliance"}
MastercraftDB.inv.ada = {bank={[1]=9},bankBound={[1]=7},bankScanned=S.now-42}
local _,sorted = inventory()
local owners = sorted.Silverleaf.owners
assert(sorted.Silverleaf.alts==10 and #owners==3)
assert(owners[1].name=="Ada" and owners[1].bank==2 and owners[1].bankTime==S.now-42)
assert(owners[2].name=="Rowan" and owners[2].bags==4 and owners[2].bank==3)
assert(owners[3].name=="Zed" and owners[3].bags==1 and owners[3].bank==0)

S.bags[6]={}
inventory(true)
assert(h.me.bank[1]==3, "cold bank clobbered snapshot")
S.bags[0][6]={248549,2}
S.bags[0][7]={90,2}
S.bags[0][8]={99,1}
S.fallback=true
S.level=12
local many,_,waiting=inventory()
assert(waiting and S.requested and many[1].count==3 and #many[1].options==4)
assert(many[3].blocked=="Requires level 35" and many[4].blocked=="Read the label")
S.names[99]="Waylaid Crate: Something new"
S.text[99]="- 17 Khadgar's Whisker\n- 37 Unseen herb"
local items,new,pending=inventory()
assert(pending and #items[4].options==2 and items[4].options[2].need==37 and not new["Unseen herb"].quote)
S.names[8],S.names[9]="Khadgar's Whisker","Unseen herb"
local _,learned,still=inventory()
assert(not still and learned["Unseen herb"].id==9)
S.cold=true
MastercraftDB.own={namesLocale="enUS",names={[2]="Peacebloom",[3]="Earthroot",[4]="Earthroot"}}
local _,cold=inventory()
assert(cold.Silverleaf.id==1 and cold.Peacebloom.id==2 and not cold.Earthroot.id)
MastercraftDB.own.namesLocale="frFR"
local _,other=inventory()
assert(not other.Peacebloom.id)
S.text[99]=""
S.fire("PLAYER_ENTERING_WORLD")
for i=1,12 do S.tick(5) end
assert(S.requests<=4 and S.requests>0,"unbounded cache retries")
S.offline=true
assert(inventory()==nil and h.me.bags[1]==6)
print("PASS: dynamic labels, level, fallback, cold data, stacks, character isolation and bank")
