# Crate Expectations

A [SwicUI](https://github.com/maciekish/SwicUI) planner for **Waylaid Crates in World of Warcraft: Forever**. Find the cheapest way to finish the crates in your bags, then take one shopping list to the auction house.

## Quick start

1. Install [SwicUI 1.12.0 or newer](https://github.com/maciekish/SwicUI/releases/latest) and [Crate Expectations](https://github.com/maciekish/CrateExpectations/releases/latest). In WowUp use **Install from URL** with each repository URL. For manual installs use the **-forever.zip** assets, not GitHub's source archive. Extract each under `_forever_/Interface/AddOns/` and restart the client after first installation.
2. Type **`/crates`**. The window lists each copy separately. Click **Read label** on an unopened crate. Once labelled, you need **one complete bundle**, not every item shown.
3. Click a crate on the left. On the right, compare its choices by cost to finish. **Need** is the whole bundle. **Bags / Bank / Alts** show holdings; **Buy** is the shortfall after reservations and the chosen source. Hover to see the split, alt names, snapshot dates and auction details. The highlighted row is the current plan.
4. Click a material to pin it. Use the separate **Auto · Bags · Bank · Alts · AH** buttons to plan the source. You can replan even when ready. Each choice saves per character. **Save plan** pins all current recommendations so another scan won't switch your materials. Click a pinned material again to return that crate to automatic selection. **Skip** releases its reservations until you resume.
5. **Shopping list** combines pickups and purchases. **Send to Auctionator** replaces only the list named **Crate Expectations**, with exact names and quantities for the planned purchases. It never buys anything. Review prices at the auction house.
6. Once the full bundle is in your bags, click **Fill crate**. The addon rechecks the label and slots and asks the game's item action to use the crate on the chosen stack. The plan advances when your bag count drops, not on click. Take sealed crates to the turn-in NPC yourself.

### Where should each bundle come from?

- **Auto** uses carried items, enabled bank and alt stock, then auction estimates for the remainder. **Bags** waits for the whole bundle in inventory.
- **Bank**, **Alts** and **AH** use the selected source for the remainder after bags. A bank or alt shortage waits rather than silently turning into a purchase. At your character bank, **Withdraw** moves up to one stack per click, never more than planned. With multiple alts, choose a name or the combined pool. Mail or trade the items yourself.
- **Fill crate** is a player click, outside combat. Close bank, merchant, mail, trade and auction windows first. If asked, merge split stacks or finish targeting manually. For bundles larger than one stack, the addon targets the largest available stack and leaves consumption to the client. You can always fill manually by right-clicking the crate in your bags.
- Copies in one stack are indistinguishable to the game. A decrease in both crates and the chosen material following a fill click removes that planned copy. Other decreases retire the last copies first. The plan follows carried crates, not crates left in the bank.

**Settings:** click the gear or use `/crates settings`. A normal two-pane window is the default. The optional compact drawer is for comparison, pinning and shopping; switch back to the window for source planning and fill actions. The dockable drawer, hover expansion, minimap button and use of bank/alt stock are optional. Scale, position and preferences are per character. The theme picker offers clean and artistic variants, class matching and optional global sync. Language follows SwicUI; it does not translate the actual game items. The long command is `/crateexpectations`.

## What the numbers mean

**Hover Shopping list** for the estimated AH bill, units reserved from bags, bank and alts, outstanding purchases, waiting items and skipped or unresolved crates. The total is for purchases only. It is **not** the market value of everything you own. A source can be enabled and still contribute zero.

Click **Shopping list** to toggle **Bank** and **Alts** and compare the new total immediately. These are the same per-character switches as **Settings → General**. They change Auto, not explicit choices. Hover the source buttons or a column header for details.

- WoW supplies the gold, silver and copper icons. The small price under a material is per unit; **AH cost** covers only the quantity in **Buy**. A **>** before a large gold amount means the exact amount, including change, is in the tooltip.
- The comparison shows all holdings, including disabled sources. The shopping table shows allocated quantities for materials still to collect, buy or wait for. The receipt counts every planned bundle, including ones ready to fill.

- The addon reads each carried crate's live tooltip, falling back to its Stock Crate spell description. **There is no built-in crate recipe, material catalog or price list.** An unread or incomplete label does not contribute purchases. The planner follows the quantities the client prints; if the server consumes a different quantity, it cannot predict that discrepancy.
- Each stack is allocated once. Pinned bundles reserve first. Automatic selection prefers ready bundles, then free pickups, then the cheapest **shortfall** with a current quote. A fresh quote beats an old one. The ledger covers other crates too. With future overlapping crate families it is a greedy plan, not a guarantee of global optimality.
- Bags include the reagent bag. The bank is your character bank, not guild or account storage. Alts on the same server and faction are snapshots, not a live connection. Log into each character and visit their bank. If Mastercraft has newer observations, the newest snapshot per character and location wins. Known bound alt items are excluded. The bank and alt settings apply to Auto. Explicit source choices override these preferences.
- **Mastercraft** supplies timestamped unit prices and, when available, quantity tiers. Depth is consumed across copies, not reset per crate. **Auctionator** supplies unit estimates and scan-day ages. No background buying or scanning. **≈** marks an old estimate: at least six hours for Mastercraft, not from today for Auctionator, or an unknown age. Today's Auctionator price may still be hours old. Run a fresh scan in either addon and click **Recheck**. The window also refreshes when Auctionator reports a database update and periodically while open.
- A missing price is never free. If none of the possible purchases is priced, scan again or explicitly choose a recognized item and AH. An unpriced AH request shows a quantity, not a made-up price. A known short listing is not extrapolated. Items without an exact name match stay visible but unverified; names can take time to cache, and some localized tooltips inflect names. Shopping excludes unresolved crates.
- **Skillet** is optional: with a profession open, right-click a material row (its icon in drawer mode) to search that profession. The planner compares finished bundles, not raw crafting costs. It never edits a crafting queue.

## Development

Use Lua 5.1 and luac5.1. Set `SWICUI_DIR` and `PREFLIGHT_DIR` to the companion repository roots if they are not sibling folders. The game only needs SwicUI, not Preflight.

```sh
lua5.1 tests/check.lua
python3 -m pip install -r "${PREFLIGHT_DIR:-../Preflight}/tools/preview-requirements.txt"
python3 -B tools/badge.py
python3 -B tools/preview.py /tmp/crate-previews
```

The simulator runs the actual window code with synthetic inventory, prices and placeholder item textures. It is not a screenshot from the game. CI checks all 32 theme variants and tests the extracted tag archive. No SavedVariables or real character data are needed.

References: [Forever's Stock Crate text](https://www.wowhead.com/forever/spell=1247426/stock-crate), [Blizzard item actions](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_FrameXML/SecureTemplates.lua), [Forever client APIs](https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated), [Auctionator](https://github.com/Auctionator/Auctionator). The optional integrations target Auctionator 360, Mastercraft 2.5.1 and Skillet 5.74. Mastercraft's saved data is read-only here and may change between releases.
