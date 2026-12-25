local addon, A = ...
local db, pins, attempt

function A.loadPlan(saved)
    db = saved
    db.plan = db.plan or {}
    db.counts = db.counts or {}
    pins = db.plan
    return pins
end

function A.attempt(row)
    local pick = row.pick
    if not pick then attempt=nil; return end
    attempt = {id=row.crate.id,index=row.index,at=time(),material=pick.mat.id,before=pick.mat.bags}
end

-- Stack members have no persistent identities. Only shift the clicked
-- copy after a real count decrease; a failed cast leaves the plan intact.
function A.reconcile(crates,counts)
    if not counts then return end
    local nextCounts = {}
    for _, c in ipairs(crates) do nextCounts[c.id] = c.count end
    for id,previous in pairs(db.counts) do
        local n = counts[id] or 0
        if n < previous then
            local first = n+1
            if attempt and attempt.id == id then
                -- Banking or mailing a copy after a failed cast is not a fill.
                if time()-attempt.at <= 20 and (counts[attempt.material] or 0)<attempt.before then
                    first = math.min(first,attempt.index)
                end
                attempt = nil
            end
            local prefix = id..":"
            for i=first,n do pins[prefix..i] = pins[prefix..(i+previous-n)] end
            for i=n+1,previous do pins[prefix..i] = nil end
        end
        if n>0 then nextCounts[id] = n end
    end
    db.counts = nextCounts
end

local function chosen(row)
    return row.pin or row.pick
end

local function set(row,source,name,alt,skip)
    pins[row.key] = {source=source or "auto",name=name,alt=alt,skip=skip or nil}
end

function A.choose(row,mode,option,alt)
    local o = option or chosen(row)
    if mode == "skip" then
        local p = pins[row.key] or {}
        if row.skip and not p.name then pins[row.key] = nil
        else set(row,p.source,p.name,p.alt,not row.skip) end
    elseif o then
        if mode == "material" then
            if row.pin == o and not row.skip then pins[row.key] = nil; return end
            mode,alt = row.source,row.alt
        end
        set(row,mode,o.mat.name,mode=="alts" and alt or nil)
    end
end

function A.freeze(plan)
    for _, row in ipairs(plan.rows) do
        if not row.skip and row.pick and not row.pin then
            set(row,"auto",row.pick.mat.name)
        end
    end
end

function A.fetchText(o)
    local parts = {}
    for _, transfer in ipairs(o.transfers or {}) do
        parts[#parts+1] = transfer.name.." × "..(transfer.bags+transfer.bank)
    end
    return table.concat(parts,"  ·  ")
end
