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
