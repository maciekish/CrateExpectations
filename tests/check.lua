local library = os.getenv("SWICUI_DIR") or "../SwicUI"
dofile(library.."/tests/coverage.lua")("CrateExpectations", {
    "tests/plan.lua", "tests/market.lua", "tests/language.lua",
    "tests/inventory.lua", "tests/bugs.lua", "tests/ui.lua",
})
