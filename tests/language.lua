local root = os.getenv("SWICUI_DIR") or "../SwicUI"
local wow = dofile(root.."/tests/wow.lua")
local UI = wow.loadAddon(root.."/SwicUI","SwicUI")
local A = {}
assert(loadfile("CrateExpectations/Language.lua"))("CrateExpectations", A)

-- Exercise the real picker. An explicitly shared choice wins over the
-- previous character setting, but the first application must not redraw.
SwicUILanguage = "plPL"
local db, changes = {language="frFR"}, 0
local function changed() changes = changes + 1 end
local pick = A.bindLanguage(db, changed)
assert(db.language == "plPL" and changes == 0 and A.L("Shopping list") == "Lista zakupów")
assert(A.L("Buy %d × %s", 2, "Hunter") == "Kup 2 × Hunter", "never translate material names")
assert(A.L("Crate Expectations") == "Crate Expectations")
assert(A.L("100%") == "100%" and A.L("New %s", "label") == "New label")
assert(A.L("%d missing") == "Brakuje: %d")

local function signature(text)
    local args, types = {}, ""
    for code in text:gmatch("%%([sd])") do
        types = types..code
        args[#args+1] = code == "d" and 12 or "Ore"
    end
    return types, args
end
local labels = {enUS="Language",deDE="Sprache",esES="Idioma",frFR="Langue",
    plPL="Język",ptBR="Idioma",ruRU="Язык"}
local checked = 0
for i, lang in ipairs(A.languages) do
    local code = lang[1]
    pick(code)
    assert(db.language == code and A.L("Language") == labels[code] and changes == i)
    labels[code] = nil
    for key, row in pairs(A.phrases) do
        assert(#row == 6, key)
        local expected = i == 1 and key or row[i-1]
        local types, args = signature(key)
        assert(type(expected) == "string" and expected:find("%S"), key)
        assert(signature(expected) == types, code..": "..key)
        assert(A.L(key, unpack(args)) == string.format(expected, unpack(args)), code..": "..key)
        checked = checked + 1
    end
end
assert(not next(labels) and checked > 0)
local other = UI.bindLanguage("Other", nil, function() end)
other("deDE")
assert(A.L("Crates") == "Kisten" and db.language == "deDE" and changes == 8)
other("invalid")
assert(changes == 8 and db.language == "deDE")
function GetLocale() return "esMX" end
other(nil)
assert(not db.language and A.L("Crates") == "Cajas" and changes == 9)

-- Older SwicUI versions keep the private choice. Automatic uses the client
-- locale, with English fallback for a language without a caption catalog.
UI.bindLanguage = nil
local second = {language="ruRU"}
local choose = A.bindLanguage(second, changed)
assert(changes == 9 and A.L("Crates") == "Ящики")
function GetLocale() return "ptPT" end
choose(nil)
assert(not second.language and changes == 10 and A.L("Crates") == "Caixas")
function GetLocale() return "koKR" end
choose(nil)
assert(A.L("Crates") == "Crates" and db.language == nil)
print("PASS: "..checked.." language/format checks, shared and private picks, regional aliases and fallback")
