local addonName, A = ...

-- Optional addons can be disabled, still loading or running a different version.
local function field(t, k)
    if type(t) == "table" then return t[k] end
end

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok then return value end
end

local function positive(n)
    return type(n) == "number" and n > 0 and n % 1 == 0
end

-- Numbered Forever realms are layers of the same regional ruleset. Other
-- realm names must remain distinct, including on servers added in the future.
local regions = { eu="eu", us="us", na="us", kr="kr", tw="tw", cn="cn" }
local modes = { [""]="normal", pve="normal", rp="roleplay", hc="hardcore",
    ["rp-pvp"]="roleplay-pvp", rppvp="roleplay-pvp" }

function A.serverOf(name)
    if type(name) ~= "string" then return "" end
    local prefix, mode = name:lower():match("%f[%a](%a%a)%d*%s+realm%s+%d+%s*(.-)%s*$")
    local region = regions[prefix]
    if not region then return name end
    mode = mode:gsub("[^%w]+", "-"):gsub("^%-+", ""):gsub("%-+$", "")
    return region .. "-" .. (modes[mode] or mode)
end

function A.realm()
    local name = read(GetRealmName)
    if not name or name == "" then
        local chars = field(MastercraftDB, "chars")
        local me = field(chars, read(UnitGUID, "player"))
        name = field(me, "realm")
    end
    return A.serverOf(name)
end

local function ageLabel(seconds)
    if not seconds then return "unknown" end
    if seconds < 60 then return "<1m" end
    if seconds < 3600 then return math.floor(seconds / 60) .. "m" end
    if seconds < 86400 then return math.floor(seconds / 3600) .. "h" end
    return math.floor(seconds / 86400) .. "d"
end

local function cheaper(a, b)
    return a[1] < b[1]
end

-- Copy before sorting. The total listed (n) is NOT the quantity available at
-- the lowest price; only a depth scan can supply those quantities.
local function depth(tiers, listed)
    if type(tiers) ~= "table" or #tiers == 0 then return end
    local copy, total = {}, 0
    for i, tier in ipairs(tiers) do
        if not positive(field(tier, 1)) or not positive(tier[2]) then return end
        copy[i] = {tier[1], tier[2]}
        total = total + tier[2]
    end
    if listed and total > listed then return end
    table.sort(copy, cheaper)
    return copy, total
end

-- Mastercraft 2.5 exposes its own scans as SavedVariables, not a global API.
-- Read the exact market only. A neutral (nt) record belongs to another AH.
local function mastercraft(id, now)
    local realm, side = A.realm(), read(UnitFactionGroup, "player")
    if realm == "" or (side ~= "Alliance" and side ~= "Horde") then return end
    local book = field(field(MastercraftDB, "prices"), realm .. "-" .. side)
    local item = field(field(book, "items"), id)
    if not positive(field(item, "p")) or item.nt or item.gone or item.n == 0 then return end
    local seconds = positive(item.t) and item.t <= now and now - item.t or nil
    local listed = positive(item.n) and item.n or nil
    local tiers, total = depth(item.tiers, listed)
    return {source="Mastercraft", unit=item.p, tiers=tiers, available=total or listed,
        age=ageLabel(seconds), stale=not seconds or seconds >= 21600}, seconds
end

local function auctionator()
    return field(field(Auctionator, "API"), "v1")
end

local function validName(name)
    return type(name) == "string" and name:find("%S") and not name:find('[%c|;"]')
end

-- Auctionator 360 has ID/link APIs, not a plain-name lookup. Never pass a
-- localized name as an item link or substitute the name of the crate itself.
function A.cachedID(name)
    if not validName(name) then return end
    local id = read(field(C_Item, "GetItemInfoInstant") or GetItemInfoInstant, name)
    if positive(id) then return id end
    local info = field(C_Item, "GetItemInfo") or GetItemInfo
    if type(info) ~= "function" then return end
    local ok, actual, link = pcall(info, name)
    if ok and actual == name and type(link) == "string" then
        return tonumber(link:match("item:(%d+)"))
    end
end

function A.quote(id, name, now)
    id = id or A.cachedID(name)
    if not positive(id) then return end
    local quote, seconds = mastercraft(id, now or time())
    if quote and not quote.stale then return quote end

    local api = auctionator()
    local price = read(field(api, "GetAuctionPriceByItemID"), addonName, id)
    if not positive(price) then return quote end
    local days = read(field(api, "GetAuctionAgeByItemID"), addonName, id)
    if days ~= 0 and not positive(days) then days = nil end
    -- Scan-day buckets are not timestamps. Yesterday may be only minutes ago;
    -- never assign it a fake scan time or displace a same-age depth scan.
    if quote and (not days or (seconds and days > 0 and days >= math.floor(seconds / 86400))) then
        return quote
    end
    local label = days == 0 and "today" or (days and days .. "d" or "unknown")
    return {source="Auctionator", unit=price, age=label, stale=days ~= 0}
end

local watched
function A.watchMarket(refresh)
    local api = auctionator()
    local register = field(api, "RegisterForDBUpdate")
    if watched == api or type(register) ~= "function" or type(refresh) ~= "function" then return end
    -- Also fires for individual searches. Refresh the rows, not a scan clock.
    local ok, result = pcall(register, addonName, refresh)
    if ok and result ~= false then watched = api end
end

-- Explicit click only. CreateShoppingList replaces its namesake; build every
-- exact, quantity-aware term before making the single mutating API call.
function A.export(buys)
    local api = auctionator()
    local create, encode = field(api, "CreateShoppingList"), field(api, "ConvertToSearchString")
    if type(create) ~= "function" or type(encode) ~= "function" then
        return false, "Enable Auctionator to export a shopping list."
    end
    if type(buys) ~= "table" or not next(buys) then return false, "Nothing to buy." end
    local ordered, counts, rows = {}, {}, 0
    for i, row in pairs(buys) do
        if not positive(i) or not validName(field(row, "name")) or not positive(row.buy) then
            return false, "Incomplete shopping list. Check item names and quantities."
        end
        counts[row.name] = (counts[row.name] or 0) + row.buy
        rows = rows + 1
    end
    for i = 1, rows do
        if not buys[i] then return false, "Incomplete shopping list." end
        local name = buys[i].name
        if counts[name] then
            local term = read(encode, addonName, {searchString=name, isExact=true, quantity=counts[name]})
            if type(term) ~= "string" or not term:find("%S") then
                return false, "Auctionator could not encode the full list."
            end
            ordered[#ordered+1], counts[name] = term, nil
        end
    end
    local ok, result = pcall(create, addonName, "Crate Expectations", ordered)
    if not ok or result == false then return false, "Auctionator could not save the list." end
    return true, "Open Crate Expectations in Auctionator’s Shopping tab."
end

function A.skillet(name)
    if not validName(name) then return false, "Wait for the item name to load." end
    local box = SkilletSearchBox
    if not field(Skillet, "currentTrade") or not read(field(box, "IsVisible"), box) or
        type(box.GetText) ~= "function" or type(box.SetText) ~= "function" then
        return false, "Open the matching profession in Skillet first."
    end
    -- The edit box's OnTextChanged already runs Skillet:UpdateSearch.
    if not pcall(box.SetText, box, name) or read(box.GetText, box) ~= name then
        return false, "Skillet could not search for this item."
    end
    return true
end

-- Item names in a Stock Crate spell aren't always links. If the client
-- doesn't recognize a name, look only at already-cached IDs in the active
-- market. Never request an entire auction database from the game server.
local index, busy, checked = {}, false, 0
function A.indexMarket(stock, now, refresh)
    local missing = {}
    for name, mat in pairs(stock) do
        if not mat.id and index[name] then mat.id = index[name] end
        if not mat.id then missing[name] = true end
    end
    if not next(missing) or not C_Item.IsItemDataCachedByID or busy or now < checked+60 then return end
    local side = read(UnitFactionGroup, "player") or ""
    local book = field(field(MastercraftDB, "prices"), A.realm().."-"..side)
    local auction = field(field(Auctionator, "Database"), "db")
    local ids, seen = {}, {}
    for _, db in ipairs({field(book,"items") or {}, auction or {}}) do
        if type(db) == "table" then
            for key in pairs(db) do
                local id = tonumber(key)
                if positive(id) and not seen[id] then
                    seen[id] = true
                    ids[#ids+1] = id
                end
            end
        end
    end
    if #ids == 0 then return end
    checked, busy = now, true
    local found, pos = {}, 1
    local function step()
        local last = math.min(#ids,pos+127)
        for i=pos,last do
            local id = ids[i]
            if C_Item.IsItemDataCachedByID(id) then
                local name = C_Item.GetItemNameByID(id)
                if name then found[name] = found[name] == nil and id or false end
            end
        end
        pos = last+1
        if pos<=#ids then C_Timer.After(.03, step); return end
        index, busy = found, false
        for name in pairs(missing) do
            if found[name] then refresh(); return end
        end
    end
    step()
end
