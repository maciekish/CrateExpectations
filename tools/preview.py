"""Render the real SwicUI frames with test data and placeholder item icons."""
import math
import os
import re
import sys
from pathlib import Path

sys.path.insert(0, str((Path(os.getenv("PREFLIGHT_DIR", "../Preflight")) / "tools").resolve()))
import preview
from PIL import Image, ImageDraw, ImageChops

dest = Path(sys.argv[1])
dest.mkdir(parents=True, exist_ok=True)
original = preview.texture_source
plain_label = preview.label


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


# Client currency strings contain texture escapes. Use the same runs for
# measurement and painting; never measure markup as printable characters.
coin_tag = re.compile(r"\|TInterface\\MoneyFrame\\UI-(Gold|Silver|Copper)Icon:(\d+):\2\|t")
metals = {
    "Gold": ("#955407", "#ffbe23", "#fff1a1"),
    "Silver": ("#5b6d83", "#c1d3e5", "#ffffff"),
    "Copper": ("#85351c", "#ec8842", "#ffcf94"),
}


def runs(face, text, zoom):
    start = 0
    for tag in coin_tag.finditer(text):
        part = text[start:tag.start()]
        yield part, None, face.getlength(part)
        yield None, tag[1], round(int(tag[2]) * zoom)
        start = tag.end()
    yield text[start:], None, face.getlength(text[start:])


def measure(name, size, text, zoom):
    if "|T" not in text:
        return preview.measure(name, size, text, zoom)
    face = preview.font(name, round(size * zoom))
    return math.ceil(sum(w for _, _, w in runs(face, text, zoom)) / zoom)


def coin(metal, width, alpha):
    # Original synthetic stand-ins, not extracted game artwork.
    dark, base, light = metals[metal]
    image = Image.new("RGBA", (64, 64))
    pen = ImageDraw.Draw(image)
    pen.ellipse((4, 4, 60, 60), fill=dark, outline="#321f14", width=4)
    pen.ellipse((8, 8, 56, 52), fill=base, outline=light, width=4)
    pen.ellipse((16, 15, 48, 47), outline=dark, width=4)
    pen.arc((20, 19, 44, 43), 178, 276, fill=light, width=5)
    image = image.resize((width, width), Image.Resampling.LANCZOS)
    if alpha < 1:
        image.putalpha(image.getchannel("A").point(lambda a: round(a * alpha)))
    return image


def label(frame, size, zoom, alpha, warnings):
    if "|T" not in frame.text:
        return plain_label(frame, size, zoom, alpha, warnings)
    face = preview.font(frame.font, round(frame.fs * zoom))
    parts = list(runs(face, frame.text, zoom))
    width, height = size
    length = sum(w for _, _, w in parts)
    if length > width + 1 or any(w > height if metal else "|T" in part for part, metal, w in parts):
        warnings.add(frame.text)
    x = {"LEFT": 0, "RIGHT": width - length, "CENTER": (width - length) / 2}[frame.align or "CENTER"]
    layer = Image.new("RGBA", size)
    pen = ImageDraw.Draw(layer)
    for part, metal, w in parts:
        if metal:
            layer.alpha_composite(coin(metal, w, alpha), (round(x), (height - w) // 2))
        else:
            pen.text((round(x), height // 2), part, fill=preview.rgba(frame.textColor, alpha), anchor="lm", font=face)
        x += w
    return layer


preview.label = label
preview.texture_source = texture
lua = preview.LuaRuntime(unpack_returned_tuples=True)
lua.globals().measure = measure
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
    sim.orePrice, sim.oreAge = nil, nil
    if view=="coins" then
        -- 5 herbs at 80 copper + 4 ore at 13,938 from a stale quote.
        sim.bags = {[0]=bags[0],[5]={{1,6},{7,16}},[6]=bags[6]}
        sim.orePrice, sim.oreAge = 13938, 2
    end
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
        if view=="shop" or view=="coins" or view=="overlap" then sim.row("shopping"):Click() end
        if view=="overlap" then
            sim.row("gear"):Click()
            f=sim.settings
        end
    end
    f:Resize()
    f:Fire("OnUpdate",1)
    f.body:Fire("OnUpdate",1)
    f.viewport:Fire("OnUpdate",1)
    if drawer then f.bar:PointChevron(view~="bar",true) end
    -- Preflight orders drawing by frame level. Encode the client's
    -- primary sort (inherited stratum) once, after all layout is done.
    local stride=1
    local strata={BACKGROUND=0,LOW=1,MEDIUM=2,HIGH=3,DIALOG=4,FULLSCREEN=5,FULLSCREEN_DIALOG=6,TOOLTIP=7}
    for _,frame in ipairs(sim.wow.frames) do stride=math.max(stride,frame.level+1) end
    for _,frame in ipairs(sim.wow.frames) do
        frame.level=frame.level+stride*strata[frame:GetFrameStrata()]
    end
    return sim.wow.frames
end
""")

themes = [t.id for t in lua.globals().SwicUI.themes.values()]
themes += [t + ":art" for t in themes]
views = ("window", "compare", "bank", "alt", "shop", "coins", "empty", "General", "overlap", "Theme", "Language", "drawer", "bar", *preview.DOCKS)
warnings = set()
zoom = int(os.getenv("ZOOM", 1))
for theme in themes:
    for view in views:
        flags = set()
        img = preview.render(lua.globals().scene(theme, view, zoom), zoom, flags, view)
        img.save(dest / (theme.replace(":", "-") + "-" + view + ".png"))
        warnings.update(flags)
        if view in ("General", "overlap"):
            # Both windows are centered. The opaque interior of Settings
            # must not contain a single pixel of the shopping list behind it.
            f = lua.globals().sim.settings
            w, h = round(f.GetWidth(f) * zoom), round(f.GetHeight(f) * zoom)
            x, y = (img.width - w) // 2, (img.height - h) // 2
            # SwicUI paints the solid panel two units under the
            # illustrated rim. The outside decoration is transparent.
            pad = round((f.theme.frame.rim - 2) * zoom) if f.theme.artistic else 0
            inside = img.crop((x+pad, y+pad, x+w-pad, y+h-pad)).convert("RGB")
            if view == "General":
                reference = inside
            elif ImageChops.difference(reference, inside).getbbox():
                raise SystemExit(f"{theme}: Settings changes when the shopping list is behind it")
print(f"Checked {len(themes)*len(views)} layouts")
if warnings:
    raise SystemExit(f"Text overflow: {sorted(warnings)}")
