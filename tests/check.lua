local library = os.getenv("SWICUI_DIR") or "../SwicUI"
dofile(library.."/tests/coverage.lua")("CrateExpectations", {
    "tests/plan.lua", "tests/market.lua", "tests/language.lua",
    "tests/inventory.lua", "tests/bank.lua", "tests/fill.lua", "tests/desk.lua", "tests/prices.lua", "tests/windows.lua", "tests/bugs.lua", "tests/ui.lua",
})
