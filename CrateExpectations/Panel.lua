local addonName, A = ...
local UI, L = SwicUI, A.L
local title, icon = "Crate Expectations", "Interface\\AddOns\\CrateExpectations\\Badge"
local desk, db, panel, settings, sync, page, selected, view, plan, pins, refresh
local tabs = {"Crates","Settings"}
local pages = {{key="General",name="General"}, {key="Theme",name="Theme"}, {key="Language",name="Language"}}

local function logo(parent,x,y,size)
    local badge = parent:CreateTexture(nil,"ARTWORK")
    badge:SetPoint("TOPLEFT",x,-y)
    badge:SetSize(size,size)
    badge:SetTexture(icon)
end

-- Let the client supply the coin art and denomination spacing. Never
-- shorten the resulting inline texture tags as if they were plain text.
local function money(cost,size,old)
    if not cost then return L("No price") end
    local prefix = old and "≈ " or ""
    if db.enabled.drawer and size==12 and cost>=10000000 and cost%10000>0 then
        -- The narrow readout still has the exact price in its tooltip.
        prefix = prefix.."> "
        cost = cost-cost%10000
    end
    return prefix..C_CurrencyInfo.GetCoinTextureString(cost,size)
end

local function status(o,size)
    if o.rank == 1 then return L("Ready") end
    if o.rank == 2 then return L("Collect") end
    if o.rank == 8 then return L("Wait for %d",o.wait) end
    if o.thin then return L("Low stock") end
    return money(o.cost,size,o.rank==4)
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
    local lines = {q and L("%s  ·  %s  ·  %s each%s",q.source,L(q.age),money(q.unit,14),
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

local function allocation(o)
    local tip = {source(o.mat),
        L("Use %d bags · %d bank · %d alts · buy %d",o.bags,o.bank,o.alts,o.buy)}
    if o.alts>0 then tip[#tip+1]=A.fetchText(o) end
    if o.buy>0 then
        local cost = o.unknown and L("Unpriced") or money(o.cost,14,o.stale or o.rank==4)
        tip[#tip+1]=L("AH cost")..": "..cost
    end
    if o.wait>0 then tip[#tip+1]=L("Waiting for stock: %d",o.wait) end
    if (o.reserved or 0)>0 then tip[#tip+1]=L("%d reserved for other crates.",o.reserved) end
    return table.concat(tip,"\n")
end

local function back(rows,label,detail)
    rows[1] = {key="back",label=label,detail=detail,icon="!",value=L("Back"),color=panel.theme.colors.gold}
end

local function compare(rows,row)
    back(rows,row.crate.label,row.crate.blocked and L(row.crate.blocked) or (row.pin and L("Pinned · click again for Auto") or L("Choose one bundle · click to pin")))
    for _, o in ipairs(row.options) do
        local m = o.mat
        local detail = L("Bags %d   Bank %d   Alts %d   Buy %d",m.bags,m.bank,m.alts,o.buy)
        if not m.id then detail = L("Item not cached · check stock") end
        local chosen = row.pick == o
        rows[#rows+1] = {key="option:"..m.name, label=L("%d × %s",o.need,m.name),
            detail=detail, value=status(o,db.enabled.drawer and 12 or 13), texture=m.icon, complete=chosen, icon=chosen and "C" or "I",
            tickColor=color(o), color=color(o), tip=allocation(o), option=o,
            iconTip=Skillet and L("Right-click: find in the open Skillet profession.")}
    end
end

local function estimate(entry,size)
    if entry.unknown then return L("Unpriced") end
    return money(entry.cost,size,entry.stale)
end

-- The shopping receipt uses the ledger, never the raw counts printed
-- on the comparison page. One stack can be allocated to several crates.
local function receipt()
    local a = plan.allocated
    local total = a.buy>0 and estimate(plan,14) or (plan.unchosen>0 and L("Unpriced") or L("No purchases needed"))
    local lines = {L("AH estimate")..": "..total,L("Only purchases are priced. Owned items cost nothing here.")}
    if plan.unknown then lines[#lines+1]=L("Some purchases have no price. The total is unknown.") end
    if plan.stale then lines[#lines+1]=L("≈ Old or undated prices. Scan again before buying.") end
    lines[#lines+1]="\n"..L("Allocated items")
    lines[#lines+1]=L("Bags")..": "..a.bags.."   ·   "..L("Bank")..": "..a.bank.."   ·   "..L("Alts")..": "..a.alts
    lines[#lines+1]=L("Buy at AH")..": "..a.buy
    if a.wait>0 then lines[#lines+1]=L("Waiting for stock: %d",a.wait) end
    if plan.unchosen>0 then lines[#lines+1]=L("No bundle selected: %d",plan.unchosen) end
    if plan.skipped>0 then lines[#lines+1]=L("Skipped: %d",plan.skipped) end
    lines[#lines+1]="\n"..A.autoText(db.enabled)
    if plan.manual>0 then
        lines[#lines+1]=L("Manual sources: %d",plan.manual).."  ·  "..L("Source buttons override Auto for that crate.")
    end
    if db.enabled.drawer then
        lines[#lines+1]=L("Settings").."  ·  "..L("General")
    else
        lines[#lines+1]=L(view=="shop" and "Click to return to your crates." or "Click to review pickups, purchases and Auto settings.")
    end
    return table.concat(lines,"\n")
end

local function shoppingSummary()
    local text = {}
    if plan.unchosen>0 then text[#text+1]=L("No bundle selected: %d",plan.unchosen) end
    if plan.allocated.wait>0 then text[#text+1]=L("Waiting for stock: %d",plan.allocated.wait) end
    if plan.skipped>0 then text[#text+1]=L("Skipped: %d",plan.skipped) end
    if #text==0 then return L("Only the selected bundles") end
    return table.concat(text,"  ·  ")
end

local function shopping(rows)
    local c = panel.theme.colors
    back(rows,L("Shopping list"),shoppingSummary())
    rows[1].tip=receipt()
    if #plan.buys > 0 then
        rows[#rows+1] = {key="export", label=L("Send to Auctionator"),icon="B", color=c.gold,
            detail=L("Replace Crate Expectations list"), value=estimate(plan,12),
            tip=receipt().."\n"..L("Replace only the Auctionator list named Crate Expectations. No automatic purchases.")}
    end
    for _, used in ipairs(plan.picks) do
        local m, collect = used.mat, used.bank+used.alts
        local detail = L("%d in bags · %d bank · %d alts",used.bags,used.bank,used.alts)
        local function line(kind,label,value,tint)
            rows[#rows+1] = {key=kind..":"..m.name, label=label,texture=m.icon,
                icon="I", value=value, detail=detail, color=tint, tip=allocation(used), mat=m,
                iconTip=Skillet and L("Right-click: find in the open Skillet profession.")}
        end
        if collect > 0 then
            line("collect",L("Pick up %d × %s",collect,m.name),L("Collect"),c.mint)
        end
        if used.buy > 0 then
            line("buy",L("Buy %d × %s",used.buy,m.name),estimate(used,12),c.gold)
        end
    end
    if #rows == 1 and plan.ready==plan.total then
        rows[1].detail = L("%d / %d ready in bags",plan.ready,plan.total)
    end
end

local function overview(rows)
    if plan.total == 0 then return end
    local c = panel.theme.colors
    local amount = #plan.buys > 0 and estimate(plan,12) or L("View")
    rows[1] = {key="shopping",label=L("Shopping list"),icon="B",value=amount,color=c.gold,
        detail=plan.missing>0 and shoppingSummary() or L("%d ready · %d items to buy",plan.ready,plan.allocated.buy),
        tip=receipt()}
    local ordered = {}
    for i, row in ipairs(plan.rows) do ordered[i] = row end
    table.sort(ordered,function(a,b)
        local x, y = a.pick, b.pick
        local tierA, tierB = x and x.rank or 7, y and y.rank or 7
        if tierA ~= tierB then return tierA < tierB end
        if x and x.cost ~= y.cost then return (x.cost or math.huge) < (y.cost or math.huge) end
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
            value=o and status(o,12) or (crate.blocked and "—" or L("Compare")), color=o and color(o) or c.dim,
            complete=o and o.rank == 1, open=row,tip=detail..(o and "\n"..allocation(o) or "")..(#row.options > 0 and "\n"..L("Click to compare all bundles.") or "")}
    end
end

local function deskView()
    local list = {}
    overview(list)
    local row
    if plan.total==0 then view, selected = nil, nil end
    if view~="shop" then
        for _,r in ipairs(plan.rows) do if r.key==selected then row=r end end
        if not row then
            for _,entry in ipairs(list) do
                if entry.open and not entry.open.skip and not entry.open.crate.blocked then row=entry.open; break end
            end
            row = row or plan.rows[1]
            selected = row and row.key
        end
    end
    local v = {list=list,row=row,shop=view=="shop",plan=plan,items={},money=money,
        key=row and row.key or view,saved=plan.total>0,title=L("Crates"),
        prices=L("Recheck"),total=(#plan.buys==0 and plan.missing>0) and L("View") or estimate(plan,16),subtitle="",hint="",nextLabel="",empty=L("No Waylaid Crates in your bags.")}
    local n = {[4]=0,[5]=0,[6]=0}
    for _,rank in pairs(plan.scan or {}) do n[rank]=n[rank]+1 end
    if plan.scan then v.prices=L("%d old · %d unknown · %d limited",n[4],n[5],n[6]) end
    for _,r in ipairs(plan.rows) do
        if not r.saved and not r.crate.blocked then v.saved=false end
    end
    if v.shop then
        v.title = L("Shopping list")
        v.subtitle = shoppingSummary()
        v.empty = plan.unchosen>0 and L("Pick a bundle") or L("No purchases needed")
        for _,used in ipairs(plan.picks) do
            if used.bank+used.alts+used.buy+used.wait>0 then
                used.need = used.bags+used.bank+used.alts+used.buy+used.wait
                local m = used.mat
                v.items[#v.items+1]={key="cart:"..m.name,mat=m,option=used,label=m.name,
                    tip=allocation(used),value=used.buy>0 and estimate(used,13) or
                        (used.wait>0 and L("Wait for %d",used.wait) or L("Collect")),
                    color=used.buy>0 and panel.theme.colors.gold or
                        (used.wait>0 and panel.theme.colors.amber or panel.theme.colors.mint)}
            end
        end
        v.nextLabel=L("%d ready · %d items to buy",plan.ready,plan.allocated.buy)
        if #plan.buys>0 then
            v.export=true
            v.hint=L("Replace Crate Expectations list")
        end
    elseif row then
        local entries = {}
        compare(entries,row)
        for i=2,#entries do v.items[#v.items+1]=entries[i] end
        v.title, v.subtitle = row.crate.label,entries[1].detail
        local o = row.pick
        v.empty = row.crate.blocked and L(row.crate.blocked) or v.empty
        if row.skip then
            v.subtitle=L("Skipped crates are excluded from shopping.")
        elseif row.crate.unread then
            v.read = true
        elseif o then
            v.nextLabel = L("%d × %s",o.need,o.mat.name)
            v.hint = L("Use %d bags · %d bank · %d alts · buy %d",o.bags,o.bank,o.alts,o.buy)
            if row.wait then v.nextLabel=v.nextLabel.."  ·  "..L("Wait for %d",row.wait) end
            v.fill = o.bags == o.need
            v.bank = o.bank>0 and plan.atBank
            if o.bank>0 and not plan.atBank then v.nextLabel=L("Visit your bank").."  ·  "..v.nextLabel end
            if o.alts>0 then
                v.nextLabel=A.fetchText(o)..(row.wait and "  ·  "..L("Wait for %d",row.wait) or "")
            elseif row.alt and row.wait then
                v.nextLabel=row.alt.."  ·  "..L("Wait for %d",row.wait)
            end
        elseif not row.crate.blocked then
            v.nextLabel = L("Pick a bundle")
            v.hint = L("Scan recommended")
        end
    end
    return v
end

local function draw()
    if not db.enabled.drawer then desk:Paint(deskView()); return end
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
    -- The drawer recycles its row frames on every refresh. Only restore
    -- the tip if that same item is still under the pointer afterwards.
    local owner=GameTooltip:IsShown() and GameTooltip:GetOwner()
    local parent=owner and owner:GetParent()
    local hovered=parent and parent:GetParent()==panel.viewport and owner.data and owner.data.key
    panel:Render({{key="crates",rows=rows}}, {start=start,flat=true,compact=true,wholeRows=true,
        depth=(current or view=="shop") and 2 or 1,empty=L("No Waylaid Crates in your bags.")})
    if hovered and owner:IsVisible() and owner.data and owner.data.key==hovered and owner:IsMouseOver() then
        owner:GetScript("OnEnter")(owner)
    end
    if transition then panel:Reveal(transition)
    elseif old and old ~= panel:GetHeight() then panel:Slide(old,panel:GetHeight()) end
end

local function redraw()
    panel:SetProgress({total=plan.total,missing=plan.total-plan.ready,showEmpty=true},
        panel:IsShown() and not panel:IsClosing())
    if (desk and desk:IsShown()) or (panel:IsShown() and not panel:IsClosing()) then draw() end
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
        for _, r in ipairs(plan.rows) do if r.key==selected then A.choose(r,"material",o) end end
        refresh()
        return
    elseif row.key == "shopping" then view = "shop"
    elseif row.key == "back" then selected, view = nil, nil
    elseif row.open and #row.open.options > 0 then selected = row.key
    else return end
    panel:ResetScroll()
    draw()
end

-- Each source is a direct choice. For multiple alts use the same
-- searchable-by-eye, one-name-per-line menu as other SwicUI addons.
local function altPicker(owner,row,o)
    local owners = o.mat.owners
    local function choose(name)
        if selected~=row.key or view=="shop" or not desk:IsShown() then return end
        for _,r in ipairs(plan.rows) do
            local now = r.pin or r.pick
            if r.key==row.key and now and now.mat.name==o.mat.name and not r.skip then
                A.choose(r,"alts",now,name)
                refresh()
                return
            end
        end
    end
    if #owners<2 then choose(owners[1] and owners[1].name); return end
    panel.ui.contextMenu(owner,function(_,menu)
        menu:CreateTitle(L("Choose an alt").." · "..o.mat.name)
        menu:SetScrollMode(300)
        menu:CreateButton(L("Alts").."  ·  "..o.mat.alts,function() choose(nil) end)
        for _,alt in ipairs(owners) do
            menu:CreateButton(alt.name.."  ·  "..(alt.bags+alt.bank),choose,alt.name)
        end
    end)
end

local function dispatch(item,button,owner)
    local key = item.key
    local row
    for _, r in ipairs(plan.rows) do if r.key==selected then row=r; break end end
    if key=="gear" then page("General"); return end
    if key=="auto:bank" or key=="auto:alts" then
        local source=key:sub(6)
        db.enabled[source]=db.enabled[source]==false
        refresh()
        if settings:IsShown() then settings.options.redraw() end
        return
    end
    if key=="close" then desk:Hide(); return end
    if key=="freeze" then A.freeze(plan); refresh(); return end
    if key=="scan" or key=="export" then click(item); return end
    if key=="shopping" then
        view = view~="shop" and "shop" or nil
    elseif key=="leftUp" or key=="leftDown" then
        desk:Page("left",key=="leftUp" and 6 or -6); return
    elseif key=="rightUp" or key=="rightDown" then
        desk:Page("right",key=="rightUp" and 5 or -5); return
    elseif item.open then
        selected, view = key, nil
    elseif item.option and button=="RightButton" then
        local ok, message=A.skillet(item.option.mat.name)
        if not ok then print(title..": "..L(message)) end
        return
    elseif row and view~="shop" then
        if key=="withdraw" then
            local old=row.pick
            if not old or not refresh() then return end
            for _,r in ipairs(plan.rows) do
                if r.key==row.key and r.pick and r.pick.mat.id==old.mat.id and r.pick.bank==old.bank
                    and r.pick.mat.bags==old.mat.bags and old.bank>0 then
                    local ok, msg=A.withdraw(r,plan.atBank)
                    if not ok then print(title..": "..L(msg)) end
                    return
                end
            end
            print(title..": "..L("The crate or stock changed. Refresh and try again."))
            return
        end
        local sourceKey=key:match("^src:(%a+)$")
        if row.crate.blocked or (row.skip and key~="skip") then return end
        if sourceKey then
            local o=row.pin or row.pick
            if not o then print(title..": "..L("Select a bundle first.")); return end
            if sourceKey=="alts" then altPicker(owner,row,o); return end
        end
        if key=="skip" or sourceKey or item.option then
            A.choose(row,sourceKey or (item.option and "material" or "skip"),item.option)
            refresh()
            return
        end
    end
    draw()
end

local function open(index,peek)
    if index == 2 then page("General"); return end
    if not db.enabled.drawer then
        if desk:IsShown() then desk:Hide()
        else refresh(); desk:Resize(); draw(); desk:Show() end
        return
    end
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
            A.stockSetting("bank",e), A.stockSetting("alts",e),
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
            local visible = desk:IsShown() or (panel:IsShown() and not panel:IsClosing())
            desk:Hide()
            if view=="shop" then selected=nil end
            panel:Hide()
            panel:SetDrawer(enabled)
            if visible then open(1) end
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
        scaleChanged=function(n) db.scalePercent=n; panel:Resize(); desk:Resize() end},pos)
    if not settings:IsToplevel() then settings:SetToplevel(true) end
    sync = UI.bindThemes(panel,settings,db,class,redraw)
end

function A.initPanel(saved, choices, update)
    db, pins, refresh = saved, choices, update
    plan = A.plan({},{},{},{})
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
    -- SwicUI 1.12.0 predates separate working and Settings strata.
    -- Only adjust our own frames on clients still running that release.
    if not panel:IsToplevel() then
        panel:SetFrameStrata("HIGH")
        panel:SetToplevel(true)
    end
    desk = A.newDesk(db,panel,dispatch)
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
    return (desk and desk:IsShown()) or (panel and panel:IsShown() and not panel:IsClosing())
end
