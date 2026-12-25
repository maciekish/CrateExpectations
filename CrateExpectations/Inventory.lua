local _, A = ...

-- The game may put every bullet in ONE line of TooltipData. Match only
-- list entries, never levels, sell prices or totals from a tooltip addon.
function A.parse(text)
    local list, seen = {}, {}
    text = text:gsub("|cn[%w_]+:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r","")
        :gsub("|n","\n"):gsub("\194\160"," "):gsub("•","-"):gsub("–","-")
    for line in text:gmatch("[^\r\n]+") do
        if line:match("^%s*%-") then
            local id = tonumber(line:match("|Hitem:(%d+)"))
            line = line:gsub("|Hitem:[^|]+|h%[(.-)%]|h","%1")
            local n, name = line:match("^%s*%-%s*(%d+)%s+(.+)$")
            if name then
                name = name:gsub("^[xX]%s+",""):gsub("^×%s*",""):match("^%s*(.-)%s*$")
            end
            n = tonumber(n)
            if not n or n < 1 or name == "" or name:find("|",1,true) or
                (seen[name] and seen[name] ~= n) then return {} end
            if not seen[name] then
                list[#list+1] = {need=n, name=name, id=id}
                seen[name] = n
            end
        end
    end
    return list
end

local function read(bag, slot, spell)
    local tip = C_TooltipInfo.GetBagItem(bag,slot)
    local lines = {}
    for _, line in ipairs(tip and tip.lines or {}) do
        if issecretvalue and issecretvalue(line.leftText) then return {} end
        if line.leftText then lines[#lines+1] = line.leftText end
    end
    local list = A.parse(table.concat(lines,"\n"))
    if #list == 0 and spell then
        list = A.parse(C_Spell.GetSpellDescription(spell) or "")
    end
    return list
end

A.readLabel = read

local function contents(ids, inspect)
    local counts, bound = {}, {}
    for _, bag in ipairs(ids) do
        local slots = C_Container.GetContainerNumSlots(bag)
        if not slots or (slots == 0 and (bag == 0 or not inspect)) then return end
        for slot=1,slots do
            local info = C_Container.GetContainerItemInfo(bag,slot)
            if info and info.itemID then
                local id, n = info.itemID, info.stackCount
                if inspect and not counts[id] then inspect(id,info,bag,slot) end
                counts[id] = (counts[id] or 0) + n
                if info.isBound then bound[id] = (bound[id] or 0) + n end
            end
        end
    end
    return counts, bound
end

local function save(mine, kind, counts, bound, now)
    if not counts then return end
    mine[kind], mine[kind.."Bound"], mine[kind.."Scanned"] = counts, bound, now
end

-- Choose the newest observation of each location, never add two sources
-- for the same GUID. In particular Mastercraft can predate our first login.
local function latest(own, other, kind)
    local stamp = kind.."Scanned"
    if other and other[kind] and (other[stamp] or 0) > (own and own[stamp] or 0) then return other end
    return own or other or {}
end

local function available(inv, kind, id)
    local count = inv[kind] and inv[kind][id] or 0
    local bound = inv[kind.."Bound"]
    return math.max(0, count - (bound and bound[id] or 0))
end

local function characters(history, me, realm, faction)
    local out = {}
    local mc = MastercraftDB or {}
    local function add(guid, c)
        if guid == me or out[guid] or not c.realm or realm == "" or
            c.faction ~= faction or A.serverOf(c.realm) ~= realm then return end
        local own, other = history[guid], mc.inv and mc.inv[guid]
        out[guid] = {name=c.name or "Alt", bags=latest(own,other,"bags"), bank=latest(own,other,"bank")}
    end
    for guid,c in pairs(history) do add(guid,c) end
    for guid,c in pairs(mc.chars or {}) do
        if not history[guid] then add(guid,c) end
    end
    return out
end

local function addAlts(mat, alts)
    for _, alt in pairs(alts) do
        local b = available(alt.bags,"bags",mat.id)
        local k = available(alt.bank,"bank",mat.id)
        if b+k > 0 then
            mat.alts = mat.alts + b+k
            mat.owners[#mat.owners+1] = {name=alt.name,bags=b,bank=k,
                bagTime=alt.bags.bagsScanned,bankTime=alt.bank.bankScanned}
        end
    end
end

-- Resolve plain-text bullets via the localized client cache, links and
-- snapshots. Only walk stored IDs if there really are unresolved names.
local function resolve(stock, counts)
    for id in pairs(counts or {}) do
        local name = C_Item.GetItemNameByID(id)
        if name and stock[name] and not stock[name].id then stock[name].id = id end
    end
end

function A.inventory(history, atBank, now, onNames)
    local me, realm, faction = UnitGUID("player"), A.realm(), UnitFactionGroup("player")
    if not me or not faction then return end
    local mine = history[me] or {}
    local crates, stock, pending = {}, {}, false
    -- Localization anchors only: the unopened label and the Stock Crate
    -- spell supply translated names, never recipes or a whitelist of IDs.
    local base = C_Item.GetItemNameByID(248549) or "Waylaid Crate"
    local action = C_Spell.GetSpellName(1247426) or "Stock Crate"
    local level = UnitLevel("player")
    local function inspect(id, info, bag, slot)
        local name = C_Item.GetItemNameByID(id)
        if not name then
            C_Item.RequestLoadItemDataByID(id)
            pending = true
            return
        end
        local spellName, spell = C_Item.GetItemSpell(id)
        local unread = name == base
        if not unread and name:sub(1,#base) ~= base and spellName ~= action then return end
        local label = name:sub(1,#base) == base and name:sub(#base+1):gsub("^%s*:%s*","") or name
        local min = select(5,C_Item.GetItemInfo(id)) or 0
        local options = unread and {} or read(bag,slot,spell)
        local blocked
        if min > level then blocked = A.L("Requires level %d",min)
        elseif unread then blocked = "Read the label"
        elseif #options == 0 then
            blocked, pending = "Label not loaded", true
            if spell then C_Spell.RequestLoadSpellData(spell) end
        end
        crates[#crates+1] = {id=id, label=label ~= "" and label or name, texture=info.iconFileID,
            options=options, blocked=blocked, unread=unread and level>=min}
        for _, req in ipairs(options) do
            local mat = stock[req.name] or {name=req.name, owners={}, alts=0}
            mat.id = req.id or mat.id or A.cachedID(req.name)
            if mat.id == 0 then mat.id = nil end
            stock[req.name] = mat
        end
    end
    local ids = {}
    for bag=0,Enum.BagIndex.ReagentBag do ids[#ids+1] = bag end
    local counts, bound = contents(ids, inspect)
    if not counts then return end
    history[me] = mine
    mine.name, mine.realm, mine.faction = UnitName("player"), realm, faction
    -- A final withdrawal can land in bags AFTER BANKFRAME_CLOSED. Recheck
    -- changed IDs rather than storing the stack in two locations on logout.
    if not atBank and mine.bank and mine.bags then
        local changed = {}
        for id,n in pairs(counts) do if n ~= mine.bags[id] then changed[id]=true end end
        for id in pairs(mine.bags) do if not counts[id] then changed[id]=true end end
        for id in pairs(changed) do
            local all = C_Item.GetItemCount(id,true,false,true,false)
            local carried = C_Item.GetItemCount(id)
            if all and carried and carried == (counts[id] or 0) then
                mine.bank[id] = all > carried and all-carried or nil
            end
        end
    end
    save(mine,"bags",counts,bound,now)
    if atBank then
        local tabs = C_Bank.FetchPurchasedBankTabIDs(Enum.BankType.Character)
        if tabs and #tabs > 0 then
            local bank, locked = contents(tabs)
            save(mine,"bank",bank,locked,now)
        end
    end
    for _, crate in ipairs(crates) do crate.count = counts[crate.id] end
    table.sort(crates,function(a,b) return a.id < b.id end)
    if not next(stock) then return crates, stock, pending, counts end
    local alts = characters(history,me,realm,faction)
    for _, mat in pairs(stock) do
        if not mat.id then
            resolve(stock, counts)
            local own = MastercraftDB and MastercraftDB.own
            if own and own.namesLocale == GetLocale() then
                local found = {}
                for id,name in pairs(own.names or {}) do
                    if stock[name] and type(id)=="number" then
                        found[name] = found[name] == nil and id or false
                    end
                end
                for name,id in pairs(found) do
                    if id and not stock[name].id then stock[name].id = id end
                end
            end
            resolve(stock, mine.bank)
            for _, alt in pairs(alts) do
                resolve(stock, alt.bags.bags)
                resolve(stock, alt.bank.bank)
            end
            break
        end
    end
    if onNames then A.indexMarket(stock,now,onNames) end
    for _, mat in pairs(stock) do
        local id = mat.id
        mat.bags, mat.bank = 0, 0
        if id then
            mat.bags = counts[id] or 0
            local all = C_Item.GetItemCount(id,true,false,true,false)
            local carried = C_Item.GetItemCount(id)
            mat.bank = all and carried and math.max(0,all-carried) or mine.bank and mine.bank[id] or 0
            addAlts(mat,alts)
            table.sort(mat.owners,function(a,b) return a.name < b.name end)
            mat.icon = C_Item.GetItemIconByID(id)
        else
            pending = true
        end
        if id then mat.quote = A.quote(id,mat.name,now) end
    end
    return crates, stock, pending, counts
end
