# Hot Lot

Roblox steal-and-stash MVP. Hot Lot Mall hides rarity loot in shop shelves. Hunt the wings, slap carriers to drop loot, stash at home, and sell to other players. If nobody can buy, the fence pays 75%.

Loop: spawn at the mall entrance → search the shops → steal a hidden piece → carry it to your house pad → cash ticks. Slap with **F** to knock loot out of another player's hands. Shop sells a Speed Coil and an extra shelf. Door **Open / Friends / Locked** (lock is always free). Other players can raid an unlocked house. Sell from the HUD, or walk a carried piece onto the fence pad.

Entrance shops lean common. Anchor stores and jewelry lean Hot and Night.

Shelf odds: **LOT 42% · CLEAN 28% · RARE 18% · HOT 9% · NIGHT 3%**.

## Play (no Rojo)

1. Open `hotlot/HotLot.rbxlx` in Roblox Studio.
2. Press **Play**.

You spawn **at the mall entrance**. Walk the halls, press **E** on a shelf piece, then carry it to the neon pad on your house. Press **F** or click the Slap tool to contest a carrier.

## Local Cursor + Studio MCP

Cloud agents cannot see Studio. On the same computer as Studio:

1. Clone this repo and check out `cursor/hot-lot-mvp-2b12`.
2. Open that folder in **Cursor Desktop**.
3. Studio: **File → Open** `hotlot/HotLot.rbxlx`.
4. Assistant → **⋯ → Manage MCP Servers** → enable Studio MCP → Quick connect **Cursor**.
5. Chat in Cursor Desktop (not a cloud agent) so it can read the place, edit instances, and playtest.

## Live-sync with Rojo

You need [Rojo 7.8+](https://rojo.space) and Roblox Studio.

```bash
cd hotlot
rojo serve
```

Studio: **File → New** empty place → Rojo plugin **Connect** (`localhost:34872`) → **Play**. Stop Play and Play again after a git pull so scripts reload.

Or rebuild the place file:

```bash
cd hotlot
rojo build -o HotLot.rbxlx
```

## Compile Luau

```bash
cd hotlot
./scripts/compile.sh
```

Needs the [Luau CLI](https://github.com/luau-lang/luau/releases) (`luau-compile` on PATH).

## Loot

Mega Mart stocks original pieces: Velvet Lipstick, Glass Perfume, Night Palette, Silk Handbag, Gold Watch, Studio Cans, Mirror Shades, Pocket Phone, Court Kicks, Rope Chain, Mini Console, Leather Jacket. No real brands.

## What is in / out of the MVP

**In:** packed big-box store, hidden shelf loot, shoppers, slap, speed coil, six houses, rarity zones, steal / carry / stash / sell, cash ticker, mill HUD, door stub, extra shelf, session-only state.

**Out:** cops, DataStore, Robux paywall on the lock, real-brand shop SKUs.

The rest of this git repo is an Astro personal site. Hot Lot lives only under `hotlot/` and does not replace that site.
