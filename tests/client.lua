local library = os.getenv("SWICUI_DIR") or "../SwicUI"
local wow = dofile(library.."/tests/wow.lua")
local F = getmetatable(UIParent).__index
local S = {wow=wow, now=1800000000, price=150, level=40, bank=3, carried=6}
local listeners, timers
-- The public 1.12.0 mock ignores strata. Model inheritance here too so
-- the same overlap regression runs with both the pinned and newer library.
if not F.GetFrameStrata then
    function F:SetFrameStrata(name) self.strata=name end
    function F:GetFrameStrata()
        return self.strata or (self.parent and self.parent:GetFrameStrata()) or "MEDIUM"
    end
    function F:SetToplevel(on) self.toplevel=on end
    function F:IsToplevel() return self.toplevel==true end
end
function F:SetAttribute(k,v) self.attrs=self.attrs or {}; self.attrs[k]=v end
function F:GetAttribute(k) return self.attrs and self.attrs[k] end
-- Approximate glyph advance as in SwicUI, but inline textures occupy
-- their explicit width, not the width of their file paths.
function F:GetUnboundedStringWidth()
    local icons = 0
    local text = self.text:gsub("|T[^|]-:%d+:(%d+)|t",function(w)
        icons = icons+tonumber(w)
        return ""
    end)
    return icons+#text:gsub("[\128-\191]","")*(self.fs or 12)*.58
end
C_CurrencyInfo = {}
function C_CurrencyInfo.GetCoinTextureString(copper,size)
    size = size or 14
    local parts = {}
    local function add(n,metal)
        if n>0 or (copper==0 and metal=="Copper") then
            parts[#parts+1] = ("%d|TInterface\\MoneyFrame\\UI-%sIcon:%d:%d|t"):format(n,metal,size,size)
        end
    end
    add(math.floor(copper/10000),"Gold")
    add(math.floor(copper/100)%100,"Silver")
    add(copper%100,"Copper")
    return table.concat(parts," ")
end
function InCombatLockdown() return false end
function F:RegisterEvent(event) listeners[event] = self end
function S.fire(event,...)
    listeners[event]:Fire("OnEvent",event,...)
end
C_Timer = {}
function C_Timer.After(delay,cb) table.insert(timers,{delay=delay,cb=cb}) end
function C_Timer.NewTimer(delay,cb) C_Timer.After(delay,cb); return {} end
function S.tick(dt)
    S.now = S.now+dt
    local old = timers
    timers = {}
    for _, t in ipairs(old) do
        if t.delay <= dt then t.cb() else C_Timer.After(t.delay-dt,t.cb) end
    end
end
function S.row(key)
    return wow.find(function(f) return f.data and f.data.key==key end)
end
function S.nav(key) wow.find(function(f) return f.navKey==key end):Click() end
function time() return S.now end
date=os.date
function UnitName() return "Main" end
function UnitGUID() return "me" end
function UnitClass() return "Mage","MAGE" end
function UnitLevel() return S.level end
function GetRealmName() return "Example" end
function UnitFactionGroup() return "Alliance" end
Enum={BagIndex={ReagentBag=5},BankType={Character=0}}
local names={[248549]="Waylaid Crate",[90]="Waylaid Crate: Apprentice Herbs",
 [91]="Waylaid Crate: Expert Ingots",[92]="Waylaid Crate: Artisan Ore",[93]="Sealed Artisan Crate",
 [1]="Silverleaf",[2]="Peacebloom",[3]="Earthroot",[4]="Briarthorn",[5]="Tin Bar",[6]="Gold Bar",[7]="Thorium Ore"}
S.names=names
S.bags={[0]={{90,1},{91,1},{92,1},{93,1},{5,10}},[5]={{1,6}},[6]={{1,3}}}
S.text={[90]="Use: Fill the crate with any bundle from the following list:|cnIQ1:\r\n- 20 Peacebloom\r\n- 20 Silverleaf\r\n- 10 Earthroot|n- 10 Briarthorn|r",
 [91]="- 10 Tin Bar\n- 20 Gold Bar", [92]="- 20 Thorium Ore"}
C_Spell={GetSpellName=function() return "Stock Crate" end,GetSpellDescription=function(id) return S.text[id] end,
 RequestLoadSpellData=function() S.requests=(S.requests or 0)+1 end}
C_Container={
 GetContainerNumSlots=function(b) return b==0 and S.offline and 0 or b==0 and 24 or #(S.bags[b] or {}) end,
 GetContainerItemInfo=function(b,i)
    local item=S.bags[b][i]
    if item then return {itemID=item[1],stackCount=item[2],isBound=item[3],iconFileID="Interface\\Icons\\INV_Crate_07"} end
 end}
C_TooltipInfo={GetBagItem=function(b,i)
    return {lines={{leftText=not S.fallback and S.text[S.bags[b][i][1]] or ""}}}
end}
C_Bank={FetchPurchasedBankTabIDs=function(kind) assert(kind==0); return {6} end}
C_Item={
 GetItemNameByID=function(id) return names[id] end,
 GetItemInfoInstant=function(name) for id,n in pairs(names) do if n==name and not S.cold then return id end end end,
 GetItemInfo=function(id) return names[id],nil,nil,nil,id==92 and 35 or 10 end,
 GetItemSpell=function(id) if S.text[id] then return "Stock Crate",id end end,
 GetItemCount=function(id,bank,_,reagents,account)
    if bank then assert(reagents and not account) end
    return id==1 and (S.carried+(bank and S.bank or 0)) or 0
 end,
 GetItemIconByID=function(id) return "Interface\\Icons\\INV_Misc_Herb_0"..id end,
 RequestLoadItemDataByID=function() S.requested=true end,
}
Auctionator={API={v1={
 GetAuctionPriceByItemID=function(_,id) return ({80,S.price,400,610,60,85,S.orePrice or 1800})[id] end,
 GetAuctionAgeByItemID=function(_,id) return id==4 and 2 or id==7 and S.oreAge or 0 end,
 RegisterForDBUpdate=function(_,cb) S.update=cb end,
 ConvertToSearchString=function(_,term) return term.searchString.." x"..term.quantity end,
 CreateShoppingList=function(_,name,terms) S.exported=terms end,
}}}
Skillet={currentTrade="Test"}
SkilletSearchBox={IsVisible=function() return true end,SetText=function(_,t) S.query=t end,GetText=function() return S.query end}
MastercraftDB={chars={alt={realm="Example",name="Rowan",faction="Alliance"}},inv={
 alt={bags={[1]=5},bagsBound={[1]=1},bagsScanned=S.now-30,bank={[1]=2},bankScanned=S.now-50}}}
function S.load()
    wow.reset()
    SlashCmdList,listeners,timers={},{},{}
    wow.loadAddon(library.."/SwicUI","SwicUI")
    S.A=wow.loadAddon("CrateExpectations","CrateExpectations")
    S.fire("PLAYER_LOGIN")
    S.main,S.settings=CrateExpectationsPanel,CrateExpectationsSettingsPanel
end
S.load()
return S
