# Crate Expectations

A [SwicUI](https://github.com/maciekish/SwicUI) planner for **Waylaid Crates in World of Warcraft: Forever**. Find the cheapest way to finish the crates in your bags, then take one shopping list to the auction house.

## Quick start

1. Install [SwicUI 1.12.0 or newer](https://github.com/maciekish/SwicUI/releases/latest) and [Crate Expectations](https://github.com/maciekish/CrateExpectations/releases/latest). In WowUp use **Install from URL** with each repository URL. For manual installs use the **-forever.zip** assets, not GitHub's source archive. Extract each under `_forever_/Interface/AddOns/` and restart the client after first installation.
2. Read any unopened labels in-game. Type **`/crates`**. The header counts crates you can fill **from your bags now**, not those waiting for a withdrawal or a delivery.
3. Click a crate to compare all its alternatives. **One complete bundle fills one crate.** The tick marks the proposed bundle. Click another row to pin it for this session; click it again for automatic selection. Each copy can use a different bundle. A pin is a planning choice, not an in-game action.
4. **Shopping list** separates pickups from purchases. Hover to see who has the materials, when that stock was seen, the price source and the age of the quote. **Send to Auctionator** replaces the list named **Crate Expectations** with exact names and quantities for the planned shortages only. It never buys anything. Review prices at the auction house.
5. Move the chosen items into your bags, right-click the crate and select the matching material in-game. Take sealed crates to the turn-in NPC. The planner never opens, fills or turns in a crate.

**Settings:** click the gear or use `/crates settings`. A normal window is the default. The dockable drawer, hover expansion, minimap button and use of bank/alt stock are optional. Scale, position and preferences are per character. The theme picker offers clean and artistic variants, class matching and optional global sync. Language follows SwicUI; it does not translate the actual game items. The long command is `/crateexpectations`.

## What the numbers mean

- The addon reads each carried crate's live tooltip, falling back to its Stock Crate spell description. **There is no built-in crate recipe, material catalog or price list.** An unread or incomplete label does not contribute purchases. The planner follows the quantities the client prints; if the server consumes a different quantity, it cannot predict that discrepancy.
- Each stack is allocated once. Pinned bundles reserve first. Automatic selection prefers ready bundles, then free pickups, then the cheapest **shortfall** with a current quote. A fresh quote beats an old one. The ledger covers other crates too. With future overlapping crate families it is a greedy plan, not a guarantee of global optimality.
- Bags include the reagent bag. The bank is your character bank, not guild or account storage. Alts on the same server and faction are snapshots, not a live connection. Log into each character and visit their bank. If Mastercraft has newer observations, the newest snapshot per character and location wins. Known bound alt items are excluded. Disable either stock source to plan without it.
- **Mastercraft** supplies timestamped unit prices and, when available, quantity tiers. Depth is consumed across copies, not reset per crate. **Auctionator** supplies unit estimates and scan-day ages. No background buying or scanning. A tilde means an old estimate: at least six hours for Mastercraft, not from today for Auctionator, or an unknown age. Today's Auctionator price may still be hours old. Run a fresh scan in either addon and click **Recheck**. The window also refreshes when Auctionator reports a database update and periodically while open.
- A missing price is never free. If none of the possible purchases is priced, choose a known item manually or scan again. A known short listing is not extrapolated. Items without an exact name match stay visible but unverified; names can take time to cache, and some localized tooltips inflect names. Shopping excludes unresolved crates.
- **Skillet** is optional: with a profession open, right-click a material's icon to search that profession. The planner compares finished bundles, not raw crafting costs. It never edits a crafting queue.

## Development

Use Lua 5.1 and luac5.1. Set `SWICUI_DIR` and `PREFLIGHT_DIR` to the companion repository roots if they are not sibling folders. The game only needs SwicUI, not Preflight.

```sh
lua5.1 tests/check.lua
python3 -m pip install -r "${PREFLIGHT_DIR:-../Preflight}/tools/preview-requirements.txt"
python3 -B tools/badge.py
python3 -B tools/preview.py /tmp/crate-previews
```

The simulator runs the actual window code with synthetic inventory, prices and placeholder item textures. It is not a screenshot from the game. CI checks all 32 theme variants and tests the extracted tag archive. No SavedVariables or real character data are needed.

References: [Forever's Stock Crate text](https://www.wowhead.com/forever/spell=1247426/stock-crate), [Forever client APIs](https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated), [Auctionator](https://github.com/Auctionator/Auctionator). The optional integrations target Auctionator 360, Mastercraft 2.5.1 and Skillet 5.74. Mastercraft's saved data is read-only here and may change between releases.
