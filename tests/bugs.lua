local S=dofile("tests/client.lua")
local db=CrateExpectationsDB
local function test(name,f)
    local ok,err=pcall(f)
    print(name,ok,err)
    if not ok then S.failed=true end
end
test("window first",function()
    assert(not db.enabled.drawer and not S.main.bar:IsShown() and not CrateExpectationsWindow:IsShown())
    SlashCmdList.CRATEEXPECTATIONS()
    assert(CrateExpectationsWindow:IsShown() and not S.main:IsShown())
end)
test("no stale export",function()
    S.row("shopping"):Click()
    S.carried=11
    S.bags[5][1][2]=11
    S.fire("BAG_UPDATE_DELAYED")
    S.row("export"):Click()
    assert(not S.exported,"exported old quantities")
    S.row("export"):Click()
    assert(table.concat(S.exported,";")=="Thorium Ore x20","reviewed export still includes stock now on hand")
end)
test("fast bank close",function()
    S.fire("BANKFRAME_OPENED")
    S.fire("BANKFRAME_CLOSED")
    S.carried,S.bank=14,0
    S.bags[5][1][2]=14
    S.fire("BAG_UPDATE_DELAYED")
    S.tick(1)
    assert((CrateExpectationsStock.me.bank[1] or 0)==0,"bank duplicates transfer")
end)
assert(not S.failed)
