local addon, A = ...
local UI, L = SwicUI, A.L
local WIDTH, HEIGHT, LEFT = 924, 540, 276
local sources = {
    {"auto","Auto","Bags first, then enabled bank and alts, then AH."},
    {"bags","Bags","Wait for the full bundle in your bags. No purchases."},
    {"bank","Bank","Use bags and your bank only. Wait for any shortfall."},
    {"alts","Alts","Use bags and alts only. Choose a sender if several have stock."},
    {"ah","AH","Use bags, then buy the rest. Ignore bank and alts."},
}
local columns = {
    {52,180,"Material","One bundle fills one crate. The price below is per item."},
    {234,51,"Need","Total items required, before using your stock."},
    {286,52,"Bags","In your bags, including the reagent bag."},
    {339,52,"Bank","In your character bank, even if disabled for Auto."},
    {392,52,"Alts","Last known transferable stock, even if disabled for Auto."},
    {445,47,"Buy","Quantity to buy after reservations. Waiting items are not ordered."},
    {493,121,"AH cost","Estimated cost of the Buy column, not the whole bundle. Prices can vary by quantity."},
}

local function switch(label,on)
    return L(label)..": "..L(on and "On" or "Off")
end

function A.autoText(e)
    return L("Auto").."  ·  "..switch("Bank",e.bank~=false).."  ·  "..switch("Alts",e.alts~=false)
end

function A.stockSetting(key,e)
    local bank=key=="bank"
    local scope=bank and "Use your character bank before buying. Guild and account banks are excluded."
        or "Use unbound items last seen in the bags and banks of same-realm, same-faction alts."
    return {key=key,on=e[key]~=false,label=L(bank and "Auto: use bank" or "Auto: use alts"),
        detail=L(bank and "Character bank only" or "Same realm and faction"),
        tip=L(scope).."\n"..L("Source buttons override Auto for that crate.").."\n"..L("Click to toggle. Saved for this character.")}
end

local function fit(label,text)
    label:SetText(text)
    if label:GetUnboundedStringWidth() <= label:GetWidth() then return end
    local s = text
    repeat
        s = s:gsub("[^\128-\191][\128-\191]*$", "")
        label:SetText(s.."…")
    until s=="" or label:GetUnboundedStringWidth() <= label:GetWidth()
end

-- Treat coin strings as atomic. For exceptional prices with many digits,
-- show a lower bound in whole gold and keep the exact amount on hover.
local function price(label,text,cost)
    if not cost or not text:find("|[TA]") then fit(label,text); return end
    label:SetText(text)
    if label:GetUnboundedStringWidth() <= label:GetWidth() then return end
    local remainder=cost%10000
    local short=C_CurrencyInfo.GetCoinTextureString(cost-remainder,11)
    label:SetText((text:find("≈",1,true) and "≈ " or "")..(remainder>0 and "> " or "")..short)
end

local function quote(label,q,money)
    if not q then fit(label,L("No price")); return end
    local unit=money(q.unit,12)
    local each=L("%s each",unit)
    local age="  ·  "..L(q.age)
    for _,line in ipairs({each.."  ·  "..q.source..age, each..age, each, unit}) do
        label:SetText(line)
        if label:GetUnboundedStringWidth() <= label:GetWidth() then return end
    end
    price(label,unit,q.unit)
end

local function paint(label, text, color)
    label:SetText(text)
    label:SetTextColor(unpack(color))
end

local function showCount(label, n, color, dim)
    paint(label,n and n>0 and tostring(n) or "–",n and n>0 and color or dim)
end

-- A single selection drives the comparison, allocation and action. Keep
-- the left list visible while shopping and allocate only visible controls.
function A.newDesk(db,host,dispatch)
    local u,c = host.ui, host.theme.colors
    local f = CreateFrame("Frame",addon.."Window",UIParent)
    f:Hide()
    f:SetSize(WIDTH,HEIGHT)
    f:SetFrameStrata(host:GetFrameStrata())
    f:SetToplevel(true)
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    UISpecialFrames[#UISpecialFrames+1] = f:GetName()
    local fill,label,symbol,button = u.fill,u.label,u.symbol,u.button
    local pos = db.window or {}
    db.window = pos
    function f:Resize()
        local scale = math.min(db.scalePercent/100,(UIParent:GetWidth()-36)/WIDTH,(UIParent:GetHeight()-36)/HEIGHT)
        f:SetScale(scale)
        f:ClearAllPoints()
        local anchor = pos.anchor or "CENTER"
        f:SetPoint(anchor,UIParent,anchor,(pos.x or 0)/scale,(pos.y or 0)/scale)
        u.resize()
    end
    f:Resize()
    local function block(parent,x,y,w,h)
        return u.place(CreateFrame("Frame",nil,parent),x,y,w,h)
    end
    local function activate(self,key)
        dispatch(self.data,key,self)
    end
    local controls={}
    local function control(parent,x,y,w,h,id)
        local b = button(parent,x,y,w,h,activate)
        controls[b]=true
        b.data = {key=id}
        return b
    end
    local function chip(parent,x,y,w,h,key)
        local b = control(parent,x,y,w,h,key)
        fill(b,0,0,w,h,c.field)
        b.line = fill(b,0,h-2,w,2,c.gold,"BORDER")
        b.caption = label(b,4,0,w-8,h,"tab",c.white,"CENTER")
        return b
    end
    fill(f,-3,-3,WIDTH+6,HEIGHT+6,c.shadow)
    fill(f,-1,-1,WIDTH+2,HEIGHT+2,c.edge,"BORDER")
    fill(f,0,0,WIDTH,HEIGHT,c.night,"ARTWORK")
    local top = block(f,0,0,WIDTH,82)
    top:EnableMouse(true)
    top:RegisterForDrag("LeftButton")
    top:SetScript("OnDragStart",function() f:StartMoving() end)
    top:SetScript("OnDragStop",function()
        f:StopMovingOrSizing()
        pos.anchor,pos.x,pos.y = UI.snap(f)
        f:SetUserPlaced(false)
        f:Resize()
    end)
    u.backdrop(top,"window",0,0,WIDTH,82)
    local emblem = block(top,18,12,56,56)
    u.logo(emblem,0,0,56)
    label(top,88,10,305,32,21,c.gold,"LEFT","Crate Expectations")
    local summary = label(top,88,40,294,23,"subtitle",c.white)
    local gauge = fill(top,88,67,225,3,c.edge,"OVERLAY")
    local progress = fill(top,88,67,1,3,c.mint,"OVERLAY")
    local market = control(top,395,13,200,54,"scan")
    market.cap = label(market,0,2,195,22,"tab",c.amber,"RIGHT")
    market.detail = label(market,0,24,195,20,"detail",c.dim,"RIGHT")
    local shop = chip(top,614,14,198,52,"shopping")
    shop.caption:ClearAllPoints()
    shop.caption:SetPoint("TOPLEFT",37,-3)
    shop.caption:SetSize(155,23)
    shop.caption:SetJustifyH("LEFT")
    symbol(shop,"B",9,11,24,28,"action",c.gold)
    shop.cost = label(shop,37,23,155,24,15,c.gold)
    local gear = control(top,834,23,34,34,"gear")
    symbol(gear,"G",5,5,24,24,"gear",c.white)
    local close = control(top,871,23,34,34,"close")
    symbol(close,"X",5,5,24,24,"close",c.dim)
    local body = block(f,0,82,WIDTH,HEIGHT-82)
    fill(body,0,0,WIDTH,1,c.edge)
    fill(body,LEFT,0,1,458,c.edge)
    local sidebar = block(body,0,0,LEFT,458)
    local todo = label(sidebar,19,7,139,28,"group",c.gold)
    local index = label(sidebar,144,7,77,28,"caption",c.dim,"RIGHT")
    local function arrows(parent,x,y,id)
        local up = control(parent,x,y,22,25,id.."Up")
        local down = control(parent,x+22,y,22,25,id.."Down")
        symbol(up,"U",4,4,15,17,14,c.gold)
        symbol(down,"D",4,4,15,17,14,c.gold)
        return up,down
    end
    local prev,nextPage = arrows(sidebar,224,8,"left")
    local left, right = {}, {}
    for i=1,6 do
        local b = control(sidebar,8,40+(i-1)*58,LEFT-16,57,"crate")
        b.bg = fill(b,0,0,LEFT-16,57,c.field)
        b.mark = fill(b,0,0,3,57,c.gold,"BORDER")
        b.icon = u.art(b,"",11,12,32,32)
        b.icon:SetTexCoord(.06,.94,.06,.94)
        b.name = label(b,52,5,201,23,"name",c.white)
        b.state = label(b,52,29,103,18,"detail",c.dim)
        b.price = label(b,130,27,121,22,"value",c.gold,"RIGHT")
        fill(b,8,56,244,1,c.rule,"BORDER")
        left[i]=b
    end
    local save = chip(sidebar,16,402,LEFT-32,38,"freeze")
    local main = block(body,LEFT+13,0,620,458)
    local title = label(main,7,10,435,28,18,c.white)
    local subtitle = label(main,7,38,490,20,"caption",c.dim)
    local skip = chip(main,500,14,114,36,"skip")
    local heading = block(main,0,67,620,27)
    fill(heading,0,0,620,27,c.field)
    local header = {}
    for i,col in ipairs(columns) do
        local b=button(heading,col[1],0,col[2],27)
        controls[b]=true
        b.data={key="head:"..col[3]}
        b.caption=label(b,0,0,col[2],27,"group",c.dim,i==1 and "LEFT" or i==7 and "RIGHT" or "CENTER")
        header[i]=b
    end
    local tableArea = block(main,0,95,620,240)
    for i=1,5 do
        local b = control(tableArea,0,(i-1)*48,620,48,"material")
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.bg = fill(b,0,1,620,46,c.mint)
        b.bg:SetAlpha(.11)
        b.mark = fill(b,0,1,3,46,c.mint,"BORDER")
        b.icon = u.art(b,"",12,9,30,30)
        b.icon:SetTexCoord(.07,.93,.07,.93)
        b.name = label(b,52,4,180,22,"name",c.white)
        b.detail = label(b,52,24,180,17,"detail",c.dim)
        b.nums={}
        for k=2,7 do
            local col = columns[k]
            b.nums[k]=label(b,col[1],2,col[2],44,k==7 and "value" or 14,c.white,k==7 and "RIGHT" or "CENTER")
        end
        fill(b,0,47,620,1,c.rule,"BORDER")
        right[i]=b
    end
    local empty = label(main,10,157,600,54,"name",c.dim,"CENTER")
    local toolbar = block(main,0,342,620,35)
    local source = label(toolbar,7,0,93,34,"group",c.dim)
    local chips={}
    for i,pair in ipairs(sources) do
        chips[i] = chip(toolbar,104+(i-1)*103,0,99,34,"src:"..pair[1])
    end
    local defaults=block(main,0,342,620,35)
    local autoLabel=label(defaults,7,0,193,34,"tab",c.dim)
    local toggles={bank=chip(defaults,207,0,201,34,"auto:bank"),
        alts=chip(defaults,413,0,201,34,"auto:alts")}
    local more,less = arrows(main,447,14,"right")
    local foot = block(main,0,389,620,60)
    fill(foot,0,0,620,1,c.edge)
    local nextLabel = label(foot,7,7,363,24,"name",c.white)
    local hint = label(foot,7,31,363,20,"caption",c.dim)
    local action = chip(foot,381,10,233,39,"fill")
    local withdraw = chip(foot,381,10,233,39,"withdraw")
    local export = chip(foot,381,10,233,39,"export")
    local function blocked(reason)
        local explain = {combat="Not in combat",split="Combine into one stack.",
            interaction="Close other interactions first.",target="Select materials in your bags."}
        print("Crate Expectations: "..L(explain[reason] or "Check your bags and try again."))
    end
    local overlay = A.newFill(action,A.attempt,blocked)
    local rim = block(f,-12,-12,WIDTH+24,HEIGHT+24)
    rim:SetFrameLevel(f:GetFrameLevel()+9)
    u.bezel(rim,"window")
    local l, r, current = 0,0
    local lastKey, lastPick, lastIndex, lastSlot
    local function scroll(self,delta)
        if self==sidebar then l=l-delta else r=r-delta end
        f:Paint(current)
    end
    sidebar:EnableMouseWheel(true)
    sidebar:SetScript("OnMouseWheel",scroll)
    tableArea:EnableMouseWheel(true)
    tableArea:SetScript("OnMouseWheel",scroll)
    function f:Page(side,d)
        scroll(side=="left" and sidebar or tableArea,d)
    end
    local function drawLeft(v)
        local n = math.max(0,#v.list-1)
        for i,item in ipairs(v.list) do
            if item.open and item.open==v.row then
                local slot=i-2
                if (lastKey~=v.key or slot~=lastSlot) and (slot<l or slot>=l+6) then l=slot end
                lastSlot=slot
                break
            end
        end
        l = math.max(0,math.min(l,n-6))
        index:SetText(n>6 and (l+1).."–"..(l+6).." / "..n or tostring(math.max(0,n)))
        prev:SetShown(l>0)
        nextPage:SetShown(l+6<n)
        todo:SetText(L("To do"))
        for i,b in ipairs(left) do
            local item = v.list[1+i+l]
            b:SetShown(item~=nil)
            if item then
                local row = item.open
                local active = row == v.row
                b.data,b.title,b.tip=item,item.label,item.tip
                b.bg:SetShown(active)
                b.mark:SetShown(active)
                b.icon:SetTexture(item.texture)
                fit(b.name,item.label)
                b.name:SetTextColor(unpack(active and c.gold or c.white))
                local tag = row.skip and "Skipped" or row.crate.blocked or (not row.pick and "Pick a bundle")
                local caption = tag and L(tag)
                if not caption then
                    local src = row.source~="auto" and L(({bags="Bags",bank="Bank",alts="Alts",ah="AH"})[row.source])
                    caption = (src and src.." · " or "")..row.pick.mat.name
                end
                price(b.price,row.skip and "–" or item.value,row.pick and row.pick.cost)
                b.state:SetWidth(math.max(68,191-b.price:GetUnboundedStringWidth()))
                fit(b.state,caption)
                b.price:SetTextColor(unpack(item.color))
            end
        end
        save:SetShown(n>0)
        save.caption:SetText(L(v.saved and "Plan saved" or "Save plan"))
        save.tip = L("Click to save the current material on every planned crate.")
    end
    local function drawTable(v)
        local items = v.items
        if lastKey~=v.key then r=0 end
        local chosen, index
        for i,item in ipairs(items) do
            if item.complete then chosen,index=item.key,i-1; break end
        end
        if index and (lastKey~=v.key or lastPick~=chosen or lastIndex~=index)
            and (index<r or index>=r+5) then r=index end
        lastKey,lastPick,lastIndex=v.key,chosen,index
        r=math.max(0,math.min(r,#items-5))
        more:SetShown(#items>5 and r>0)
        less:SetShown(#items>5 and r+5<#items)
        heading:SetShown(#items>0)
        for i,col in ipairs(columns) do
            local b,tip=header[i],col[4]
            if v.shop and i==1 then tip="Combined quantities for the selected bundles."
            elseif v.shop and i>=3 and i<=5 then tip="These columns show items allocated to this plan, not everything you own." end
            b.title,b.tip=L(col[3]),L(tip)
            b.caption:SetText(b.title)
        end
        for i,b in ipairs(right) do
            local data=items[r+i]
            b:SetShown(data~=nil)
            if data then
                local o=data.option
                local m=o.mat
                local active = data.complete
                b.data, b.tip, b.title = data, data.tip, m.name
                if Skillet then b.tip=b.tip.."\n"..L("Right-click: find in the open Skillet profession.") end
                b.mark:SetShown(active)
                b.bg:SetShown(active)
                b.icon:SetTexture(m.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
                fit(b.name,m.name)
                local q=m.quote
                quote(b.detail,q,v.money)
                b.detail:SetTextColor(unpack((not q or q.stale) and c.amber or c.dim))
                local nums=b.nums
                showCount(nums[2],o.need,c.white,c.dim)
                showCount(nums[3],v.shop and o.bags or m.bags,c.mint,c.dim)
                showCount(nums[4],v.shop and o.bank or m.bank,c.white,c.dim)
                showCount(nums[5],v.shop and o.alts or m.alts,c.white,c.dim)
                showCount(nums[6],m.id and o.buy,c.gold,c.dim)
                price(nums[7],data.value,o.cost)
                nums[7]:SetTextColor(unpack(data.color))
            end
        end
    end
    function f:Paint(v)
        current = v
        summary:SetText(L("%d / %d ready in bags",v.plan.ready,v.plan.total))
        progress:SetShown(v.plan.ready>0)
        progress:SetWidth(math.max(1,gauge:GetWidth()*v.plan.ready/math.max(1,v.plan.total)))
        market.tip = L("Run a full scan in Auctionator or Mastercraft, then click to reread prices. No scan starts automatically.")
        paint(market.cap,L(v.plan.scan and "Scan recommended" or "Auction estimates"),v.plan.scan and c.amber or c.dim)
        fit(market.detail,v.prices)
        gear.tip = L("Settings")
        shop:SetShown(v.plan.total>0)
        shop.caption:SetText(L(v.shop and "Show plan" or "Shopping list"))
        shop.title=L("Shopping list")
        shop.tip=v.list[1] and v.list[1].tip
        price(shop.cost,v.total,v.plan.cost)
        drawLeft(v)
        drawTable(v)
        local row = v.row
        fit(title,v.title)
        fit(subtitle,v.subtitle)
        skip:SetShown(row~=nil and not row.crate.blocked)
        skip.caption:SetText(L(row and row.skip and "Resume" or "Skip"))
        empty:SetShown(#v.items==0)
        empty:SetText(v.empty)
        toolbar:SetShown(row~=nil and not row.skip and not row.crate.blocked and #v.items>0)
        source:SetText(L("Source"))
        for i,b in ipairs(chips) do
            local id,key,tip=unpack(sources[i])
            local on=row and (row.source or "auto")==id
            b.line:SetShown(on==true)
            b.title,b.tip=L(key),L(tip)
            if id=="auto" then b.tip=b.tip.."\n"..A.autoText(db.enabled) end
            b.caption:SetTextColor(unpack(on and c.gold or c.dim))
            fit(b.caption,L(key))
        end
        defaults:SetShown(v.shop)
        if v.shop then
            fit(autoLabel,L("Auto uses").."  ·  "..L("Bags"))
            for id,b in pairs(toggles) do
                local setting=A.stockSetting(id,db.enabled)
                b.title,b.tip=setting.label,setting.tip
                b.line:SetShown(setting.on)
                b.caption:SetTextColor(unpack(setting.on and c.gold or c.dim))
                fit(b.caption,switch(id=="bank" and "Bank" or "Alts",setting.on))
            end
        end
        fit(nextLabel,v.nextLabel)
        fit(hint,v.hint)
        action:SetShown(v.fill or v.read or false)
        action.caption:SetText(L(v.read and "Read label" or "Fill crate"))
        action.caption:SetTextColor(unpack(c.mint))
        local ok,reason = overlay:bind((v.fill or v.read) and row or nil)
        if (v.fill or v.read) and not ok then
            action:Hide()
            fit(hint,L(reason=="combat" and "Not in combat" or "Check your bags and try again."))
        end
        withdraw:SetShown(v.bank or false)
        if v.bank then withdraw.caption:SetText(L("Withdraw %d",row.pick.bank)) end
        export:SetShown(v.export or false)
        export.caption:SetText(L("Send to Auctionator"))
        export.tip=L("Replace only the Auctionator list named Crate Expectations. No automatic purchases.")
        -- A scan or a settings change may arrive without another mouse-enter.
        local owner=GameTooltip:GetOwner()
        if controls[owner] and GameTooltip:IsShown() then
            if owner:IsVisible() and owner.tip then owner:GetScript("OnEnter")(owner)
            else GameTooltip:Hide() end
        end
    end
    return f
end
