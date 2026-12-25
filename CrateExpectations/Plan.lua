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

local function option(mat, need, used, enabled)
    local bags = math.min(mat.bags - used.bags, need)
    local bank = enabled.bank ~= false and math.min(mat.bank - used.bank, need - bags) or 0
    local alts = enabled.alts ~= false and math.min(mat.alts - used.alts, need - bags - bank) or 0
    local buy = need - bags - bank - alts
    local cost, thin = price(mat.quote, used.buy, buy)
    local rank = not mat.id and 5 or bags == need and 1 or buy == 0 and 2 or thin and 6 or
        not cost and 5 or mat.quote.stale and 4 or 3
    return {mat=mat, need=need, bags=bags, bank=bank, alts=alts, buy=buy,
        cost=cost, rank=rank, thin=thin, reserved=used.bags+used.bank+used.alts}
end

local function cheaper(a,b)
    if a.rank ~= b.rank then return a.rank < b.rank end
    if a.cost ~= b.cost then return a.cost < b.cost end
    if a.buy ~= b.buy then return a.buy < b.buy end
    if a.alts ~= b.alts then return a.alts < b.alts end
    return a.mat.name < b.mat.name
end

-- Copy-by-copy marginal cost: one stack can use different materials. With
-- disjoint crate families and nondecreasing auction tiers each material's
-- next bundle can only get dearer. A shared ledger also protects future
-- overlapping families; we don't claim a global optimum in that case.
function A.plan(crates, stock, pins, enabled)
    local p = {rows={}, picks={}, buys={}, total=0, ready=0, cost=0, missing=0}
    local ledger, order = {}, {}
    for _, crate in ipairs(crates) do
        for i=1,crate.count do
            local key = crate.id..":"..i
            local row = {key=key, crate=crate, index=i, options={}}
            p.total = p.total + 1
            p.rows[#p.rows+1] = row
            if pins[key] then order[#order+1] = row end
        end
    end
    for _, row in ipairs(p.rows) do
        if not pins[row.key] then order[#order+1] = row end
    end
    for _, row in ipairs(order) do
        local crate, key = row.crate, row.key
        for _, req in ipairs(crate.options) do
            local mat = stock[req.name]
            local used = ledger[mat.name]
            if not used then
                used = {mat=mat, name=mat.name, bags=0, bank=0, alts=0, buy=0, cost=0}
                ledger[mat.name] = used
            end
            local o = option(mat, req.need, used, enabled)
            row.options[#row.options+1] = o
            if o.buy > 0 and o.rank >= 4 and not crate.blocked then
                row.scan = row.scan or {}
                row.scan[mat.name] = o.rank
            end
            if pins[key] == mat.name and mat.id and not o.thin then row.pin = o end
        end
        table.sort(row.options, cheaper)
        local best = row.options[1]
        -- Without a usable quote show the alternatives, not a fake winner.
        local pick = row.pin or (best and best.cost and best)
        if not pick or not pick.mat.id or pick.thin or crate.blocked then
            p.missing = p.missing + 1
        else
            row.pick = pick
            if pick.rank == 1 then p.ready = p.ready + 1 end
            local used = ledger[pick.mat.name]
            if used.bags + used.bank + used.alts + used.buy == 0 then
                p.picks[#p.picks+1] = used
            end
            if pick.buy > 0 and used.buy == 0 then p.buys[#p.buys+1] = used end
            for _, source in ipairs({"bags","bank","alts","buy"}) do
                used[source] = used[source] + pick[source]
            end
            if pick.cost then
                used.cost, p.cost = used.cost + pick.cost, p.cost + pick.cost
            else
                used.unknown, p.unknown = true, true
            end
            if pick.rank == 4 then used.stale, p.stale = true, true end
        end
    end
    -- Count materials, not copies of the same crate. The shopping page
    -- only warns about the bundles actually included in the export.
    for _, row in ipairs(p.rows) do
        if row.scan and (not row.pick or row.pick.buy > 0) then
            p.scan = p.scan or {}
            for name, rank in pairs(row.scan) do p.scan[name] = rank end
            if row.pick and row.pick.rank >= 4 then
                p.shoppingScan = p.shoppingScan or {}
                p.shoppingScan[row.pick.mat.name] = row.pick.rank
            end
        end
    end
    return p
end
