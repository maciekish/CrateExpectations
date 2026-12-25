local addonName, A = ...
local UI, L = SwicUI, A.L
local title, icon = "Crate Expectations", "Interface\\AddOns\\CrateExpectations\\Badge"
local db, panel, settings, sync, page, selected, view, plan, pins, refresh
local tabs = {"Crates","Settings"}
local pages = {{key="General",name="General"}, {key="Theme",name="Theme"}, {key="Language",name="Language"}}

local function logo(parent,x,y,size)
    local badge = parent:CreateTexture(nil,"ARTWORK")
    badge:SetPoint("TOPLEFT",x,-y)
    badge:SetSize(size,size)
    badge:SetTexture(icon)
end

local function money(cost)
    if not cost then return L("No price") end
    local g, s, c = math.floor(cost/10000), math.floor(cost/100)%100, cost%100
    if g >= 1000 then return g.."g" end
    if g > 0 then return ("%dg %02ds %02dc"):format(g,s,c) end
    return s > 0 and ("%ds %02dc"):format(s,c) or c.."c"
end

local function status(o)
    if o.rank == 1 then return L("Ready") end
    if o.rank == 2 then return L("Collect") end
    if o.thin then return L("Low stock") end
    return (o.rank == 4 and "~" or "")..money(o.cost)
end

local function color(o)
    local c = panel.theme.colors
    return o.rank == 1 and c.mint or o.rank == 2 and c.white or o.rank == 3 and c.gold or c.amber
end

local function stamp(n)
    return n and date("%d %b %H:%M",n) or L("unknown")
end

local function source(mat)
    local q = mat.quote
    local lines = {q and L("%s  ·  %s  ·  %s each%s",q.source,L(q.age),money(q.unit),
        q.stale and L(" (rescan)") or "") or L("No price. Scan in Mastercraft or Auctionator.")}
    if q and q.available then lines[#lines+1] = L("%d listed at scan time",q.available) end
    if not mat.id then lines[#lines+1] = L("Item not cached. Counts unverified.") end
    for _, alt in ipairs(mat.owners) do
        if alt.bags > 0 then
            lines[#lines+1] = L("%s: %d in bags · %s",alt.name,alt.bags,stamp(alt.bagTime))
        end
        if alt.bank > 0 then
            lines[#lines+1] = L("%s: %d in bank · %s",alt.name,alt.bank,stamp(alt.bankTime))
        end
    end
    return table.concat(lines,"\n")
end

local function back(rows,label,detail)
    rows[1] = {key="back",label=label,detail=detail,icon="!",value=L("Back"),color=panel.theme.colors.gold}
end

local function compare(rows,row)
    back(rows,row.crate.label,row.crate.blocked and L(row.crate.blocked) or (row.pin and L("Pinned · click again for Auto") or L("Choose one bundle · click to pin")))
    for _, o in ipairs(row.options) do
        local m = o.mat
        local tip = source(m).."\n"..L("Use %d bags · %d bank · %d alts · buy %d",o.bags,o.bank,o.alts,o.buy)
        if o.reserved > 0 then tip = tip.."\n"..L("%d reserved for other crates.",o.reserved) end
        local detail = L("Bags %d   Bank %d   Alts %d   Buy %d",m.bags,m.bank,m.alts,o.buy)
        if not m.id then detail = L("Item not cached · check stock") end
        local chosen = row.pick == o
        rows[#rows+1] = {key="option:"..m.name, label=L("%d × %s",o.need,m.name),
            detail=detail, value=status(o), texture=m.icon, complete=chosen, icon=chosen and "C" or "I",
            tickColor=color(o), color=color(o), tip=tip, option=o,
            iconTip=Skillet and L("Right-click: find in the open Skillet profession.")}
    end
end

local function estimate(entry)
    if entry.unknown then return L("Unpriced") end
    return (entry.stale and "~" or "")..money(entry.cost)
end

local function shopping(rows)
    local c = panel.theme.colors
    back(rows,L("Shopping list"),plan.missing > 0 and L("%d unplanned · not included",plan.missing) or L("Only the selected bundles"))
    if #plan.buys > 0 then
        rows[#rows+1] = {key="export", label=L("Send to Auctionator"),icon="B", color=c.gold,
            detail=L("Replace Crate Expectations list"), value=estimate(plan),
            tip=L("Replace only the Auctionator list named Crate Expectations. No automatic purchases.")}
    end
    for _, used in ipairs(plan.picks) do
        local m, collect = used.mat, used.bank+used.alts
        local detail = L("%d in bags · %d bank · %d alts",used.bags,used.bank,used.alts)
        local function line(kind,label,value,tint)
            rows[#rows+1] = {key=kind..":"..m.name, label=label,texture=m.icon,
                icon="I", value=value, detail=detail, color=tint, tip=source(m), mat=m,
                iconTip=Skillet and L("Right-click: find in the open Skillet profession.")}
        end
        if collect > 0 then
            line("collect",L("Pick up %d × %s",collect,m.name),L("Collect"),c.mint)
        end
        if used.buy > 0 then
            line("buy",L("Buy %d × %s",used.buy,m.name),estimate(used),c.gold)
        end
    end
    if #rows == 1 and plan.ready > 0 then
        rows[1].detail = L("%d / %d ready in bags",plan.ready,plan.total)
    end
end

local function overview(rows)
    if plan.total == 0 then return end
    local c = panel.theme.colors
    local amount = #plan.buys > 0 and estimate(plan) or L("View")
    rows[1] = {key="shopping",label=L("Shopping list"),icon="B",value=amount,color=c.gold,
        detail=plan.missing>0 and L("%d crates need a choice",plan.missing) or L("%d ready · %d items to buy",plan.ready,#plan.buys),
        tip=L("Ready means all materials are in your bags. Click for pickups and purchases.")}
    local ordered = {}
    for i, row in ipairs(plan.rows) do ordered[i] = row end
    table.sort(ordered,function(a,b)
        local x, y = a.pick, b.pick
        local tierA, tierB = x and x.rank or 7, y and y.rank or 7
        if tierA ~= tierB then return tierA < tierB end
        if x and x.cost ~= y.cost then return x.cost < y.cost end
        if a.crate.id ~= b.crate.id then return a.crate.id < b.crate.id end
        return a.index < b.index
    end)
    for _, row in ipairs(ordered) do
        local o, crate = row.pick, row.crate
        local label = crate.label..(crate.count>1 and "  "..row.index.."/"..crate.count or "")
        local detail = L(crate.blocked or "Choose a bundle")
        if o then
            local fmt = o.buy > 0 and "%d × %s · buy %d" or (o.rank == 2 and "%d × %s · collect %d" or "%d × %s")
            detail = (row.pin and L("Pin").." · " or "")..L(fmt,o.need,o.mat.name,o.buy > 0 and o.buy or o.bank+o.alts)
        end
        rows[#rows+1] = {key=row.key,label=label,detail=detail,texture=crate.texture or icon,
            value=o and status(o) or (crate.blocked and "—" or L("Compare")), color=o and color(o) or c.dim,
            complete=o and o.rank == 1, open=row,tip=detail..(o and "\n"..source(o.mat) or "")..(#row.options > 0 and "\n"..L("Click to compare all bundles.") or "")}
    end
end

local function draw()
    local old = db.enabled.drawer and panel:IsShown() and panel:GetHeight()
    local transition = panel:Restore()
    local start = panel:Layout(1,db.enabled.drawer,L("%d / %d ready in bags",plan.ready,plan.total))
    panel:LayoutSearch(start,false)
    panel.foot:Hide()
    local rows, current = {}
    if plan.total==0 then view, selected = nil, nil end
    if selected then
        for _, row in ipairs(plan.rows) do if row.key == selected then current = row end end
        if not current then selected = nil end
    end
    if current then compare(rows,current)
    elseif view == "shop" then shopping(rows)
    else overview(rows) end
    local scan = plan.scan
    if current then scan = current.scan elseif view=="shop" then scan = plan.shoppingScan end
    if scan then
        local n = {[4]=0,[5]=0,[6]=0}
        for _, rank in pairs(scan) do n[rank] = n[rank]+1 end
        table.insert(rows,2,{key="scan", label=L("Scan recommended"), value=L("Recheck"), icon="I",
            detail=L("%d old · %d unknown · %d limited",n[4],n[5],n[6]),color=panel.theme.colors.amber,
            tip=L("Run a full scan in Auctionator or Mastercraft, then click to reread prices. No scan starts automatically.")})
    end
    panel:Render({{key="crates",rows=rows}}, {start=start,flat=true,compact=true,wholeRows=true,
        depth=(current or view=="shop") and 2 or 1,empty=L("No Waylaid Crates in your bags.")})
    if transition then panel:Reveal(transition)
    elseif old and old ~= panel:GetHeight() then panel:Slide(old,panel:GetHeight()) end
end

local function redraw()
    panel:SetProgress({total=plan.total,missing=plan.total-plan.ready,showEmpty=true},
        panel:IsShown() and not panel:IsClosing())
    if panel:IsShown() and not panel:IsClosing() then draw() end
end

local function click(row)
    if row.key == "export" then
        local old = plan.buys
        local changed = not refresh() or #old ~= #plan.buys
        for i,b in ipairs(old) do
            local new = plan.buys[i]
            if not new or new.name ~= b.name or new.buy ~= b.buy or new.cost ~= b.cost then changed = true end
        end
        if changed then
            print(title..": "..L("Prices changed. Review before export."))
            return
        end
        local _, message = A.export(plan.buys)
        print(title..": "..L(message))
        return
    elseif row.key == "scan" then
        refresh()
        return
    elseif row.option then
        local o = row.option
        if o.thin or not o.mat.id then return end
        if pins[selected] == o.mat.name then pins[selected] = nil else pins[selected] = o.mat.name end
        refresh()
        return
    elseif row.key == "shopping" then view = "shop"
    elseif row.key == "back" then selected, view = nil, nil
    elseif row.open and #row.open.options > 0 then selected = row.key
    else return end
    panel:ResetScroll()
    draw()
end

local function open(index,peek)
    if index == 2 then page("General"); return end
    if not peek and panel:ClaimDrawer() then return end
    if panel:IsShown() and not panel:IsClosing() then
        if db.enabled.drawer then panel:Slide(panel:GetHeight(),0) else panel:Hide() end
        return
    end
    local closed = not panel:IsShown()
    refresh()
    draw()
    panel:Show()
    redraw()
    if closed and db.enabled.drawer then panel:Slide(0,panel:GetHeight()) end
end

local function themes(class)
    local rows = {sync:Row()}
    local function add(t,auto)
        local v = UI.variants[t.id]
        local match = auto == not not sync.follow
        local art = match and panel.theme.id == v.id
        rows[#rows+1] = {key=auto and "class" or t.id,label=auto and L("Match my class") or L(t.name),
            preview=t,variant=v,variantOn=art,value="",on=art or (match and panel.theme.id==t.id)}
    end
    for _, t in ipairs(UI.themes) do if t.id == class then add(t,true) end end
    for _, t in ipairs(UI.themes) do add(t,false) end
    return rows
end

local function buildSettings(class)
    local pos = db.settingsPosition or {anchor="CENTER",x=0,y=0}
    db.settingsPosition = pos
    pos.enabled, pos.scalePercent, pos.theme = {drawer=false}, db.scalePercent, panel.theme.id
    local active, pickLanguage = "General"
    local minimap = panel.ui.minimap(db,open)
    local function render()
        local e = db.enabled
        local general = {key="General",name="General",rows={
            {key="bank",label=L("Use bank stock"),detail=L("Collect before buying"),on=e.bank~=false},
            {key="alts",label=L("Use alt stock"),detail=L("Same server and faction"),on=e.alts~=false},
            {key="drawer",label=L("Drawer mode"),detail=L("Off for a floating window"),on=e.drawer},
            {key="minimap",label=L("Minimap button"),detail=L("Right-click for settings"),on=e.minimap},
        }}
        if e.drawer then
            table.insert(general.rows,4,{key="expandOnHover",label=L("Expand on hover"),on=e.expandOnHover~=false})
        end
        local theme = {key="Theme",name="Theme",rows=themes(class)}
        local langs = {key="Language",name="Language",rows={}}
        local function choice(code,name)
            local on = db.language==code
            langs.rows[#langs.rows+1] = {key=code or "auto",code=code,language=true,label=name,
                on=on,icon=on and "C" or "0",value=""}
        end
        choice(nil,L("Automatic"))
        for _,pair in ipairs(A.languages) do choice(pair[1],pair[2]) end
        local first = settings:Layout(2,false,L("Settings"))
        local start, query = settings:LayoutSearch(first,true)
        local search = query ~= ""
        settings:Navigation(pages,not search and active or nil)
        settings:Render(search and {general,theme,langs} or {active=="Theme" and theme or active=="Language" and langs or general},
            {start=start,flat=not search,empty=L("No matching settings")})
    end
    page = function(key)
        settings:ResetSearch()
        settings:ResetScroll()
        active = key
        settings:Show()
        render()
    end
    local function change(row,_,art)
        if row.language then settings:ResetSearch(); pickLanguage(row.code); return end
        if row.key == "themeSync" then sync:Toggle(); return end
        if row.preview then sync:Pick((art and row.variant or row.preview).id,row.key=="class"); return end
        local enabled = not row.on
        db.enabled[row.key] = enabled
        if row.key == "drawer" then
            if panel:IsClosing() then panel:Hide() end
            panel:SetDrawer(enabled)
        elseif row.key == "minimap" then minimap(enabled) end
        refresh()
        render()
    end
    pickLanguage = A.bindLanguage(db,function()
        refresh()
        if settings:IsShown() then render() end
    end)
    settings = UI.new({id=addonName.."Settings",title=title,translate=L,tabs=tabs,logo=logo,sidebar=page,
        open=open,select=open,redraw=render,click=change,
        scaleChanged=function(n) db.scalePercent=n; panel:Resize() end},pos)
    sync = UI.bindThemes(panel,settings,db,class)
end

function A.initPanel(saved, choices, update)
    db, pins, refresh = saved, choices, update
    plan = {total=0,ready=0,rows={}}
    local _,class = UnitClass("player")
    if db.classTheme and UI.hasTheme(class) then
        db.theme = db.theme and db.theme:match(":art$") and UI.variants[class].id or class
    end
    -- Keep the two-word brand together, including in narrow artistic headers.
    local opts = {id=addonName,title=title,brand="Crate Expectations",translate=L,tabs=tabs,standalone=true,sideDrawers=true,hoverExpand=true,
        open=open,select=open,redraw=redraw,click=click,icon=icon,logo=logo,
        iconClick=function(row)
            local mat = row.mat or (row.option and row.option.mat)
            if mat then
                local ok, message = A.skillet(mat.name)
                if not ok then print(title..": "..L(message)) end
            end
        end,
        hidden=function() panel.bar:PointChevron(false) end,
        minimapTip="Left-click: crates. Right-click: settings."}
    panel = UI.new(opts,db)
    buildSettings(class)
    SLASH_CRATEEXPECTATIONS1 = "/crates"
    SLASH_CRATEEXPECTATIONS2 = "/crateexpectations"
    SlashCmdList.CRATEEXPECTATIONS = function(text)
        open(text and text:lower():match("^%s*settings%s*$") and 2 or 1)
    end
    CrateExpectations_Toggle = function() open(1) end
end

function A.display(result)
    plan = result
    redraw()
end

function A.visible()
    return panel and panel:IsShown() and not panel:IsClosing()
end
