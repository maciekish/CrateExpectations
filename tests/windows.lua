-- Settings must win even when opened first, while a nested list is
-- repainted, and when switching back to the compact drawer.
local S=dofile("tests/client.lua")
local function check(work)
    local prefs=S.settings
    assert(work:IsVisible() and prefs:IsVisible())
    assert(work:GetFrameStrata()=="HIGH" and prefs:GetFrameStrata()=="DIALOG",
        "planner and Settings share a draw layer")
    assert(work:IsToplevel() and prefs:IsToplevel())
    assert(S.row("bank"):GetFrameStrata()=="DIALOG" and prefs.foot:GetFrameStrata()=="DIALOG")
    for _,widget in ipairs(S.wow.frames) do
        if widget:IsVisible() then
            local root=widget
            while root and root:GetParent()~=UIParent do root=root:GetParent() end
            if root==work or root==prefs then
                assert(widget:GetFrameStrata()==root:GetFrameStrata(),"child escaped its window")
            end
        end
    end
end
for _,percent in ipairs({65,75,100,125}) do
    CrateExpectationsDB={theme="HUNTER",scalePercent=percent,enabled={drawer=false}}
    S.load()
    local desk=CrateExpectationsWindow
    SlashCmdList.CRATEEXPECTATIONS()
    S.row("shopping"):Click()
    S.row("gear"):Click()
    S.settings.body:Fire("OnUpdate",1)
    check(desk)
    S.row("bank"):Click()
    assert(S.row("cart:Silverleaf").data.option.bank==0)
    check(desk)
    desk:Hide()
    CrateExpectations_Toggle()
    check(desk)
    S.row("drawer"):Click()
    S.main:Fire("OnUpdate",1)
    check(S.main)
    S.row("drawer"):Click()
    check(desk)
    S.settings:Hide()
    assert(desk:IsVisible() and S.row("cart:Silverleaf"):IsVisible())
end
print("PASS: nested shopping controls stay behind Settings in both modes at four scales")
