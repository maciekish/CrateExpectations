local A = {}
assert(loadfile("CrateExpectations/Plan.lua"))("CrateExpectations", A)

local function item(name, bags, bank, alts, quote)
    return {name=name, id=name:byte(), bags=bags, bank=bank, alts=alts, quote=quote}
end

local function crate(count, a, b)
    local options = {{name="A", need=a}}
    if b then options[2] = {name="B", need=b} end
    return {id=7, count=count, options=options}
end

local function plan(c, stock, pins, enabled)
    return A.plan({c}, stock, pins or {}, enabled or {})
end

local empty = A.plan({}, {}, {}, {})
assert(empty.total == 0 and #empty.rows == 0 and #empty.buys == 0 and empty.cost == 0)
local stock = {A=item("A",2,3,4,{unit=2}), B=item("B",0,0,0,{unit=1})}
local p = plan(crate(2,5,6), stock)
assert(p.total == 2 and p.ready == 0 and p.missing == 0 and p.cost == 2)
assert(p.rows[1].pick.bank == 3 and p.rows[1].pick.bags == 2)
assert(p.rows[2].pick.alts == 4 and p.rows[2].pick.reserved == 5)
assert(#p.picks == 1 and #p.buys == 1 and p.buys[1].buy == 1)
p = plan(crate(1,5,6), stock, {}, {bank=false,alts=false})
assert(p.cost == 6 and p.rows[1].pick.buy == 3, "tie prefers fewer purchases")
assert(p.picks[1].bank == 0 and p.picks[1].alts == 0)

-- Two different crate labels must not claim the same items. A blocked
-- crate, on the other hand, never consumes the stock for a later one.
local one, two = crate(1,5), crate(1,5)
two.id = 8
p = A.plan({one,two},stock,{}, {})
assert(p.cost == 2 and #p.buys == 1)
one.blocked = "Requires level 99"
p = A.plan({one,two,{id=9,count=1,options={},blocked="Read label"}},stock,{}, {})
assert(p.total == 3 and p.missing == 2 and p.cost == 0 and #p.buys == 0)
assert(not p.rows[1].pick and p.rows[2].pick.bank == 3 and not p.rows[3].pick)

stock = {A=item("A",0,0,0,{unit=1,stale=true}), B=item("B",0,0,0,{unit=8})}
p = plan(crate(1,2,1),stock)
assert(p.rows[1].pick.mat.name == "B" and p.cost == 8 and p.scan and not p.stale)
stock.B.quote = nil
p = plan(crate(1,2,1),stock)
assert(p.stale and p.scan and p.cost == 2)
stock.A.quote = {unit=1,available=1}
p = plan(crate(1,2,1),stock)
assert(p.scan and p.missing == 1 and #p.buys == 0 and not p.rows[1].pick)
p = plan(crate(1,2,1),stock,{["7:1"]="B"})
assert(p.unknown and p.buys[1].unknown and p.buys[1].buy == 1, "explicit unpriced choice must be flagged")
stock.A.quote = {unit=1,tiers={{1,1}}}
p = plan(crate(1,2),stock)
assert(p.rows[1].options[1].thin and p.missing == 1 and #p.picks == 0)

-- Exhaustively compare the planner to all feasible splits of identical
-- crates. Price each material ONCE from aggregate demand using an expanded
-- list of individual auctions, independent of marginal tier arithmetic.
local function bill(m, units, prices)
    local short = math.max(0, units-m.bags-m.bank-m.alts)
    if short > #prices then return math.huge end
    local cost = 0
    for i=1,short do cost = cost + prices[i] end
    return cost
end

local function verify(c, a, b, aPrices, bPrices)
    local p = plan(c,{A=a,B=b})
    local wanted, cheapest = 0, 0
    for i=0,c.count do
        for j=0,c.count-i do
            local cost = bill(a,i*c.options[1].need,aPrices) + bill(b,j*c.options[2].need,bPrices)
            if cost < math.huge and (i+j > wanted or (i+j == wanted and cost < cheapest)) then
                wanted, cheapest = i+j, cost
            end
        end
    end
    assert(p.total == c.count and p.total-p.missing == wanted and p.cost == cheapest,
        ("Expected %d fills for %dc; got %d for %dc"):format(wanted,cheapest,p.total-p.missing,p.cost))
    local needs, ready, spent = {}, 0, 0
    for _, row in ipairs(p.rows) do
        local o = row.pick
        if o then
            assert(o.bags + o.bank + o.alts + o.buy == o.need)
            needs[o.mat.name] = (needs[o.mat.name] or 0) + o.need
            if o.bags == o.need then ready = ready + 1 end
        end
    end
    local shopping = {}
    for _, used in ipairs(p.picks) do
        assert(used.bags <= used.mat.bags and used.bank <= used.mat.bank and used.alts <= used.mat.alts)
        assert(used.bags + used.bank + used.alts + used.buy == needs[used.name])
        needs[used.name] = nil
        if used.buy > 0 then shopping[used.name] = used.buy end
    end
    for _, buy in ipairs(p.buys) do
        assert(shopping[buy.name] == buy.buy and buy.buy > 0)
        shopping[buy.name], spent = nil, spent + buy.cost
    end
    assert(not next(needs) and not next(shopping) and ready == p.ready and spent == cheapest)
end

for held=0,15 do
    for need=1,4 do
        for count=1,5 do
            local a = item("A",held%4,math.floor(held/4),0,{unit=1,tiers={{1,2},{5,3},{9,1}}})
            local b = item("B",0,0,held%3,{unit=3,available=5})
            verify(crate(count,need,5-need),a,b,{1,1,5,5,5,9},{3,3,3,3,3})
        end
    end
end

-- A later pin is a constraint, not a reason to buy the expensive bundle twice.
stock = {A=item("A",1,0,0,{unit=50}), B=item("B",0,0,0,{unit=1})}
p = plan(crate(2,1,1),stock,{["7:2"]="A"})
assert(p.cost == 1 and p.ready == 1 and p.buys[1].name == "B", "reserve inventory for pinned copies first")
assert(p.rows[1].key == "7:1" and p.rows[2].pin.mat.name == "A" and p.rows[2].pick.bags == 1)
print("PASS: 320 exhaustive split comparisons, stock, pins, stale and partial scans")
stock.A.id=nil
p=plan(crate(1,1,1),stock,{["7:1"]="A"})
assert(not p.rows[1].pin and p.rows[1].pick.mat.name=="B","uncached pin superseded a valid choice")
stock.A.id,stock.A.bags,stock.A.quote.available=100,0,0
p=plan(crate(1,1,1),stock,{["7:1"]="A"})
assert(not p.rows[1].pin and p.rows[1].pick.mat.name=="B","thin pin superseded a valid choice")

-- Explicit saved instructions are constraints. A vanished market, owner
-- or even a changed crate label must not silently select an alternative.
local function saved(source, alt)
    return {name="A", source=source, alt=alt}
end

stock = {A=item("A",2,3,8,{unit=5}), B=item("B",99,0,0,{unit=1})}
local owners = {{name="Zed",bags=4,bank=1},{name="Ada",bags=1,bank=2}}
stock.A.owners = owners
local function single(source, alt, need)
    local pins = {["7:1"]=saved(source,alt)}
    local result = plan(crate(1,need or 7,1),stock,pins,{bank=false,alts=false})
    local row = result.rows[1]
    assert(row.source == source and row.alt == alt and row.pin and row.pin.mat.name == "A")
    assert(row.pick == row.pin and not row.skip)
    return result,row,row.pick
end

local row, pick
p, row, pick = single("bags")
assert(pick.bags == 2 and pick.bank == 0 and pick.alts == 0 and pick.buy == 0)
assert(row.wait == 5 and pick.wait == 5 and p.missing == 1 and not p.scan and #p.buys == 0)
p, row, pick = single("bank")
assert(pick.bags == 2 and pick.bank == 3 and pick.alts == 0 and pick.buy == 0)
assert(row.wait == 2 and pick.wait == 2 and p.missing == 1 and #p.buys == 0)
p, row, pick = single("alts","Ada")
assert(pick.bank == 0 and pick.alts == 3 and pick.buy == 0 and row.wait == 2)
local t = pick.transfers[1]
assert(#pick.transfers == 1 and t.name == "Ada" and t.bags == 1 and t.bank == 2)
p, row, pick = single("alts","Gone")
assert(pick.alts == 0 and row.wait == 5 and #pick.transfers == 0 and not p.scan)
p, row, pick = single("alts")
assert(pick.alts == 5 and pick.bank == 0 and pick.wait == 0 and not row.wait and p.missing == 0)
p, row, pick = single("ah")
assert(pick.buy == 5 and pick.bags == 2 and pick.bank + pick.alts == 0 and p.cost == 25)
p, row, pick = single("auto")
assert(pick.buy == 5 and p.cost == 25, "only automatic sourcing follows disabled bank and alt preferences")
p, row, pick = single("ah",nil,2)
assert(p.ready == 1 and not row.wait and pick.buy == 0 and #p.buys == 0)

-- A fixed owner on a later copy reserves first. The unrestricted alt
-- then uses the balance, including the remainder of that owner's bank.
stock.A.bags = 0
p = plan(crate(3,2),stock,{["7:1"]=saved("alts"), ["7:2"]=saved("alts","Ada"), ["7:3"]=saved("alts")})
assert(p.missing == 0 and #p.picks == 1 and #p.buys == 0 and p.picks[1].alts == 6)
assert(p.rows[1].key == "7:1" and p.rows[2].pick.transfers[1].name == "Ada")
assert(p.rows[2].pick.transfers[1].bags == 1 and p.rows[2].pick.transfers[1].bank == 1)
local totals = {}
for _, entry in ipairs(p.picks[1].transfers) do totals[entry.name]=entry end
assert(#p.picks[1].transfers == 2 and totals.Ada.bags == 1 and totals.Ada.bank == 2)
assert(totals.Zed.bags == 3 and totals.Zed.bank == 0)
assert(owners[1].name == "Zed" and owners[2].bags == 1 and owners[2].bank == 2, "mutated stock snapshot")
p = plan(crate(2,2),stock,{["7:1"]=saved("alts","Ada"), ["7:2"]=saved("alts","Ada")})
assert(p.missing == 1 and p.rows[2].wait == 1 and p.picks[1].alts == 3)
assert(#p.picks[1].transfers == 1 and p.picks[1].transfers[1].bank == 2)

-- Multiple records with the same display name must neither debit an
-- earlier transfer twice nor produce a negative source component.
stock.A.owners = {{name="Ada",bags=1,bank=1},{name="Ada",bags=3,bank=0}}
stock.A.alts = 5
p = plan(crate(3,2),stock,{["7:1"]=saved("alts","Ada"),["7:2"]=saved("alts"),["7:3"]=saved("alts")})
assert(p.picks[1].alts == 5 and p.picks[1].wait == 1 and #p.picks[1].transfers == 1)
assert(p.picks[1].transfers[1].bags == 4 and p.picks[1].transfers[1].bank == 1)
stock.A.owners, stock.A.alts = owners, 8

local savedPins = {["7:1"]={name="A",source="bank",skip=true}, ["7:2"]=saved("bank")}
p = plan(crate(2,3),stock,savedPins)
assert(p.total == 2 and p.missing == 0 and p.skipped == 1 and p.ready == 0)
assert(p.rows[1].skip and not p.rows[1].pick and #p.rows[1].options == 1 and p.rows[2].pick.bank == 3)
assert(p.picks[1].bank == 3 and not p.scan and not p.shoppingScan)
p = plan(crate(1,10),stock,{["7:1"]={skip=true}})
assert(p.skipped == 1 and p.missing == 0 and #p.picks == 0 and p.rows[1].source == "auto")
stock.A.quote = nil
p, row, pick = single("auto")
assert(row.wait == 7 and pick.buy == 0 and #p.buys == 0 and p.scan.A == 5 and not p.shoppingScan)
p, row, pick = single("ah")
assert(not row.wait and pick.buy == 7 and p.buys[1].unknown and p.unknown and p.shoppingScan.A == 5)
stock.A.quote = {unit=1, available=3}
p, row, pick = single("ah")
assert(pick.thin and row.wait == 7 and pick.buy == 0 and p.missing == 1 and p.scan.A == 6)
assert(#p.buys == 0 and not p.unknown and not p.shoppingScan)
stock.A.id = nil
p = plan(crate(1,7,1),stock,{["7:1"]=saved("ah")})
assert(p.rows[1].pin and not p.rows[1].pick and p.rows[1].wait == 7 and p.missing == 1 and #p.buys == 0)
p = plan(crate(1,7,1),stock,{["7:1"]={name="Old", source="ah"}})
assert(not p.rows[1].pick and p.missing == 1 and #p.buys == 0)
print("PASS: saved sources, deficits, transfers, skips and disappearing choices")

-- Mandatory sources share bags. Exhaust both display orders; a purchase
-- cannot take the few carried items a no-AH source needs to finish.
local function pair(first, second, bags, bank, alts, enabled, buy, price)
    local m = item("A",bags,bank,alts,price)
    m.owners = {{name="Ada",bags=alts,bank=0}}
    for _, picks in ipairs({{first,second},{second,first}}) do
        local result = plan(crate(2,10),{A=m},{["7:1"]=picks[1],["7:2"]=picks[2]},enabled)
        local used = result.picks[1]
        assert(result.missing == 0 and used.wait == 0 and used.buy == buy,
            ("%s + %s: expected %d buys; got %d buys and %d waiting"):format(
                picks[1].source,picks[2].source,buy,used.buy,used.wait))
        assert(used.bags <= bags and used.bank <= bank and used.alts <= alts)
        assert(used.bags+used.bank+used.alts+used.buy == 20)
        assert(result.cost == (price and price.unit*buy or 0))
        assert(not not result.unknown == (not price and buy > 0))
        assert(#result.buys == (buy > 0 and 1 or 0))
        for _, r in ipairs(result.rows) do
            local o = r.pick
            assert(o.bags+o.bank+o.alts+o.buy == 10)
            if r.source == "bank" then assert(o.alts+o.buy == 0) end
            if r.source == "ah" then assert(o.bank+o.alts == 0) end
            if r.source == "alts" then assert(o.bank+o.buy == 0) end
        end
    end
end
local off, quote = {bank=false,alts=false}, {unit=5}
pair(saved("bank"), saved("ah"), 10,10,0,{},0,quote)
pair(saved("bank"), saved("ah"), 8,6,0,off,6,quote)
pair(saved("bank"), saved("ah"), 8,6,0,off,6,nil)
pair(saved("bank"), saved("alts"), 10,5,5,off,0,nil)
pair(saved("bank"), saved("alts","Ada"), 10,5,5,{},0,quote)
pair(saved("bank"), saved("auto"), 10,10,0,off,0,nil)
pair(saved("alts","Ada"), saved("auto"), 6,8,6,{alts=false},0,quote)
pair(saved("alts"), saved("auto"), 10,0,5,off,5,quote)
pair(saved("ah"), saved("auto"), 10,5,0,{},5,nil)
pair(saved("bags"), saved("bank"), 12,8,0,{},0,quote)
pair(saved("bags"), saved("alts","Ada"), 11,0,9,{},0,quote)
pair(saved("alts","Missing"), saved("alts"), 10,0,10,off,0,nil)

-- Every preview follows the selected source, including a named owner.
-- What the user sees must match the allocation after changing material.
local previewStock = {A=item("A",0,10,0,quote), B=item("B",1,3,6,quote)}
previewStock.B.owners={{name="Ada",bags=1,bank=1},{name="Zed",bags=4,bank=0}}
for _,choice in ipairs({saved("bags"),saved("bank"),saved("alts","Ada"),saved("alts"),saved("ah")}) do
    local before = plan(crate(1,10,10),previewStock,{["7:1"]=choice})
    local comparison
    for _, o in ipairs(before.rows[1].options) do if o.mat.name=="B" then comparison=o end end
    choice.name = "B"
    local after = plan(crate(1,10,10),previewStock,{["7:1"]=choice}).rows[1].pick
    for _,field in ipairs({"bags","bank","alts","buy","cost","wait","rank"}) do
        assert(comparison[field]==after[field],choice.source..": mismatched preview "..field)
    end
end
print("PASS: mixed-source bag reservations in both orders and accurate source previews")
