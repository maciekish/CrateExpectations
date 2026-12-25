"""Render the real SwicUI frames with test data and placeholder item icons."""
import os
import sys
from pathlib import Path

sys.path.insert(0, str((Path(os.getenv("PREFLIGHT_DIR", "../Preflight")) / "tools").resolve()))
import preview
from PIL import Image, ImageDraw

dest = Path(sys.argv[1])
dest.mkdir(parents=True, exist_ok=True)
original = preview.texture_source


def texture(name):
    # The game supplies these textures. Don't ship them or require internet access.
    if isinstance(name, str) and name.lower().startswith("interface\\icons\\"):
        image = Image.new("RGBA", (64, 64), "#372515")
        pen = ImageDraw.Draw(image)
        if "Crate" in name:
            pen.rectangle((4, 4, 59, 59), fill="#945326", outline="#ffce84", width=7)
            pen.line((7, 55, 55, 7), fill="#ffce84", width=7)
        else:
            pen.ellipse((16, 10, 46, 52), fill="#76b781")
            pen.line((10, 56, 49, 14), fill="#dae6c3", width=4)
        return image
    if name == r"Interface\AddOns\CrateExpectations\Badge":
        return Image.open("CrateExpectations/Badge.tga")
    return original(name)


preview.texture_source = texture
lua = preview.LuaRuntime(unpack_returned_tuples=True)
lua.globals().measure = preview.measure
lua.globals().language = os.getenv("PREVIEW_LANGUAGE", "enUS")
lua.execute("""
sim = dofile("tests/client.lua")
local Frame = getmetatable(UIParent).__index
function Frame:SetDrawLayer(layer, order) self.layer, self.order = layer, order end
function Frame:SetJustifyH(align) self.align = align end
function Frame:SetTextInsets(...) self.insets = {...} end
function Frame:SetVertexColor(...) self.vertex = {...} end
function Frame:GetUnboundedStringWidth()
    return measure(self.font, self.fs, self.text, self:GetEffectiveScale()/PixelUtil.GetPixelToUIUnitFactor())
end
local bags = sim.bags
function scene(theme,view,zoom)
    local dock = ({left="LEFT",right="RIGHT",top="TOP",bottom="BOTTOM"})[view]
    local drawer = dock ~= nil or view=="drawer" or view=="bar"
    sim.bags = view=="empty" and {[0]={}} or bags
    CrateExpectationsDB = {theme=theme,enabled={drawer=drawer},scalePercent=75,
        language=language,drawerDock=dock,drawerAnchor=dock,drawerX=0,drawerY=0}
    sim.load()
    UIParent:SetScale(zoom*PixelUtil.GetPixelToUIUnitFactor()/.75)
    Minimap:Hide()
    local f=sim.main
    if view=="General" or view=="Theme" or view=="Language" then
        SlashCmdList.CRATEEXPECTATIONS("settings")
        f=sim.settings
        sim.nav(view)
    elseif view~="bar" then
        SlashCmdList.CRATEEXPECTATIONS()
        if not drawer then
            CrateExpectationsWindow:Resize()
            if view=="compare" or view=="bank" or view=="alt" then sim.row("90:1"):Click() end
            if view=="bank" then sim.row("src:bank"):Click(); sim.fire("BANKFRAME_OPENED") end
            if view=="alt" then sim.row("src:alts"):Click(); sim.row("freeze"):Click() end
        end
        if view=="shop" then sim.row("shopping"):Click() end
    end
    f:Resize()
    f:Fire("OnUpdate",1)
    f.body:Fire("OnUpdate",1)
    f.viewport:Fire("OnUpdate",1)
    if drawer then f.bar:PointChevron(view~="bar",true) end
    return sim.wow.frames
end
""")

themes = [t.id for t in lua.globals().SwicUI.themes.values()]
themes += [t + ":art" for t in themes]
views = ("window", "compare", "bank", "alt", "shop", "empty", "General", "Theme", "Language", "drawer", "bar", *preview.DOCKS)
warnings = set()
zoom = int(os.getenv("ZOOM", 1))
for theme in themes:
    for view in views:
        flags = set()
        img = preview.render(lua.globals().scene(theme, view, zoom), zoom, flags, view)
        img.save(dest / (theme.replace(":", "-") + "-" + view + ".png"))
        warnings.update(flags)
print(f"Checked {len(themes)*len(views)} layouts")
if warnings:
    raise SystemExit(f"Text overflow: {sorted(warnings)}")
