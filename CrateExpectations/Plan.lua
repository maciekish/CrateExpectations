local _, A = ...

-- A quote is per unit. When depth is known, earlier crates have already
-- taken the cheapest listings. Never extrapolate past the published book.
local function price(q, skip, count)
    if count == 0 then return 0 end
    if not q then return nil end
    if q.available and count + skip > q.available then return nil, true end
    if not q.tiers then return count * q.unit end
    local cost = 0
    for _, tier in ipairs(q.tiers) do
        local n = math.min(count, math.max(0, tier[2] - skip))
        skip = math.max(0, skip - tier[2])
        count, cost = count - n, cost + n * tier[1]
        if count == 0 then return cost end
    end
    return nil, true
end

-- Previewing one alternative cannot take anything away from another.
-- Deduct only confirmed picks from each owner's bags and bank separately.
local function account(mat)
    local used = {mat=mat, name=mat.name, bags=0, bank=0, alts=0, buy=0, wait=0, cost=0,
        transfers={}, owners={}, taken={}}
    local byName = {}
    for _, owner in ipairs(mat.owners or {}) do
        local pool = byName[owner.name]
        if not pool then
            pool = {name=owner.name, bags=0, bank=0}
            byName[owner.name] = pool
            used.owners[#used.owners+1] = pool
        end
        pool.bags = pool.bags + owner.bags
        pool.bank = pool.bank + owner.bank
    end
    table.sort(used.owners,function(a,b) return a.name < b.name end)
    return used
end

local function transfers(used, alt, left)
    local list, total = {}, 0
    -- Legacy aggregate snapshots have no reliable named sender.
    if not used.mat.owners and not alt then return list, math.min(used.mat.alts-used.alts,left) end
    for _, owner in ipairs(used.owners) do
        if total == left then break end
        if not alt or alt == owner.name then
            local taken = used.taken[owner.name]
            local bags = math.min(owner.bags - (taken and taken.bags or 0), left-total)
            local bank = math.min(owner.bank - (taken and taken.bank or 0), left-total-bags)
            if bags + bank > 0 then
                list[#list+1] = {name=owner.name, bags=bags, bank=bank}
                total = total + bags + bank
            end
        end
    end
    return list, total
end

local function option(mat, need, used, enabled, row, limit)
    local source = row.source
    local auto = source == "auto"
    local bags = math.min(mat.bags - used.bags, need)
    if limit and mat.name == row.name then bags = math.min(bags,limit) end
    local bank, alts, moves = 0, 0, {}
    if source == "bank" or (auto and enabled.bank ~= false) then
        bank = math.min(mat.bank - used.bank, need-bags)
    end
    if source == "alts" or (auto and enabled.alts ~= false) then
        moves, alts = transfers(used, source == "alts" and row.alt or nil, need-bags-bank)
    end
    local left = need-bags-bank-alts
    local buy = (auto or source == "ah") and left or 0
    local cost, thin = price(mat.quote, used.buy, buy)
    local rank = not mat.id and 5 or bags == need and 1 or left == 0 and 2 or buy == 0 and 8 or
        thin and 6 or not cost and 5 or mat.quote.stale and 4 or 3
    -- An explicit AH order can be unpriced, but don't guess at quantities
    -- after the label changes, an item goes cold or a scan proves a shortage.
    if not mat.id then
        bags, bank, alts, moves, left, buy = 0, 0, 0, {}, need, 0
    elseif thin or (not cost and auto and row.saved) then
        buy = 0
    end
    if left > buy then cost = nil end
    return {mat=mat, need=need, bags=bags, bank=bank, alts=alts, transfers=moves, buy=buy,
        wait=left-buy, cost=cost, rank=rank, thin=thin, reserved=used.bags+used.bank+used.alts}
end

local function cheaper(a,b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    if a.cost ~= b.cost then return (a.cost or math.huge) < (b.cost or math.huge) end
    if a.buy ~= b.buy then return a.buy < b.buy end
    if a.alts ~= b.alts then return a.alts < b.alts end
    return a.mat.name < b.mat.name
end

local function reserve(p, used, pick)
    if used.bags + used.bank + used.alts + used.buy + used.wait == 0 then
        p.picks[#p.picks+1] = used
    end
    if pick.buy > 0 and used.buy == 0 then p.buys[#p.buys+1] = used end
    for _, source in ipairs({"bags","bank","alts","buy","wait"}) do
        used[source] = used[source] + pick[source]
        p.allocated[source] = p.allocated[source] + pick[source]
    end
    for _, move in ipairs(pick.transfers) do
        local total = used.taken[move.name]
        if not total then
            total = {name=move.name,bags=0,bank=0}
            used.taken[move.name] = total
            used.transfers[#used.transfers+1] = total
        end
        total.bags, total.bank = total.bags + move.bags, total.bank + move.bank
    end
    if pick.cost then
        used.cost, p.cost = used.cost + pick.cost, p.cost + pick.cost
    elseif pick.buy > 0 then
        used.unknown, p.unknown = true, true
    end
    if pick.rank == 4 then used.stale, p.stale = true, true end
end

-- Narrow constraints reserve first; keep the visible rows in bag order.
-- Within each group the next copy gets the cheapest remaining bundle.
local function priority(row)
    if row.skip then return 7 end
    if not row.name then return 6 end
    if row.source == "bags" then return 1 end
    if row.alt then return 2 end
    if row.source == "ah" then return 5 end
    if row.source == "auto" then return 4 end
    return 3
end

-- Price-independent dry run for a saved material. Reserve only unavoidable
-- bag deficits, not a whole bundle: bank and alt copies may each need half
-- of the same carried stack. Named alts are processed before pooled stock.
local function budget(pool, row, need, enabled)
    local source = row.source
    local auto = source == "auto"
    local left = need
    if source == "bank" or (auto and enabled.bank ~= false) then
        local n = math.min(left,pool.bank)
        pool.bank, left = pool.bank-n, left-n
    end
    if source == "alts" or (auto and enabled.alts ~= false) then
        local n = math.min(left,pool.alts)
        if row.alt then
            local owner = pool.named[row.alt] or 0
            n = math.min(n,owner)
            pool.named[row.alt] = owner-n
        end
        pool.alts, left = pool.alts-n, left-n
    end
    local bags = math.min(left,pool.bags)
    pool.bags = pool.bags-bags
    return bags
end

local function bagLimits(order, stock, enabled)
    local pools, limits = {}, {}
    for _, group in ipairs(order) do
        for _, row in ipairs(group) do
            local m = row.name and stock[row.name]
            if m and m.id and not row.skip and not row.crate.blocked then
                for _, req in ipairs(row.crate.options) do
                    if req.name == row.name then
                        local pool = pools[row.name]
                        if not pool then
                            pool = {bags=m.bags,bank=m.bank,alts=m.alts,named={},orders={}}
                            for _, owner in ipairs(m.owners or {}) do
                                pool.named[owner.name] = (pool.named[owner.name] or 0)+owner.bags+owner.bank
                            end
                            pools[row.name] = pool
                        end
                        limits[row] = budget(pool,row,req.need,enabled)
                        pool.orders[#pool.orders+1] = {row=row,need=req.need}
                        break
                    end
                end
            end
        end
    end
    -- Once every shortfall is covered, prefer carried goods over pickups.
    for _, pool in pairs(pools) do
        for _, entry in ipairs(pool.orders) do
            if pool.bags == 0 then break end
            local extra = math.min(pool.bags,entry.need-limits[entry.row])
            limits[entry.row] = limits[entry.row]+extra
            pool.bags = pool.bags-extra
        end
    end
    return limits
end

local function allocate(p, row, ledger, stock, enabled, limit)
    local crate = row.crate
    for _, req in ipairs(crate.options) do
        local mat = stock[req.name]
        local used = ledger[mat.name] or account(mat)
        ledger[mat.name] = used
        local o = option(mat, req.need, used, enabled, row, limit)
        row.options[#row.options+1] = o
        if not row.skip and not crate.blocked and o.rank >= 4 and o.rank <= 6 then
            row.scan = row.scan or {}
            row.scan[mat.name] = o.rank
        end
        if row.name == mat.name and (row.saved or (mat.id and not o.thin)) then row.pin = o end
    end
    table.sort(row.options, cheaper)
    if row.skip then p.skipped = p.skipped + 1; return end
    local best = row.options[1]
    local pick = row.pin
    if not pick and not (row.saved and row.name) and best and best.cost then pick = best end
    if pick and pick.wait > 0 then row.wait = pick.wait end
    if not pick or not pick.mat.id or crate.blocked then
        p.missing = p.missing + 1
        p.unchosen = p.unchosen + 1
        return
    end
    row.pick = pick
    if row.source~="auto" then p.manual=p.manual+1 end
    if row.wait then p.missing = p.missing + 1 end
    if pick.rank == 1 then p.ready = p.ready + 1 end
    reserve(p, ledger[pick.mat.name], pick)
end

function A.plan(crates, stock, pins, enabled)
    local p = {rows={}, picks={}, buys={}, total=0, ready=0, cost=0, missing=0, skipped=0,
        allocated={bags=0,bank=0,alts=0,buy=0,wait=0}, manual=0, unchosen=0}
    local ledger, order = {}, {{},{},{},{},{},{},{}}
    for _, crate in ipairs(crates) do
        for i=1,crate.count do
            local key = crate.id..":"..i
            local pin = pins[key]
            local saved = type(pin) == "table" and pin
            local source = saved and saved.source or "auto"
            local row = {key=key, crate=crate, index=i, options={}, saved=not not saved,
                source=source, alt=source=="alts" and saved.alt or nil, skip=saved and saved.skip==true,
                name=saved and saved.name or type(pin)=="string" and pin or nil}
            p.total = p.total + 1
            p.rows[p.total] = row
            local group = order[priority(row)]
            group[#group+1] = row
        end
    end
    local limits = bagLimits(order,stock,enabled)
    for _, group in ipairs(order) do
        for _, row in ipairs(group) do allocate(p,row,ledger,stock,enabled,limits[row]) end
    end
    -- Count materials, not copies of the same crate. The shopping page
    -- only warns about the bundles actually included in the export.
    for _, row in ipairs(p.rows) do
        local pick = row.pick
        if row.scan and (not pick or pick.buy > 0 or row.scan[pick.mat.name]) then
            p.scan = p.scan or {}
            for name, rank in pairs(row.scan) do p.scan[name] = rank end
            if pick and pick.buy > 0 and pick.rank >= 4 then
                p.shoppingScan = p.shoppingScan or {}
                p.shoppingScan[pick.mat.name] = pick.rank
            end
        end
    end
    return p
end
