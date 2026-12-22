# Hot Lot

Roblox steal-and-stash MVP. Original silhouettes only: **Kettle Pint**, **Ironbark Thunder**, **Vexel Dart**, **Boxhaul Loaf**. No real marques, logos, kidney grilles, G-Wagons, or debadged copies.

Loop: steal a car on the lot → drive → stash on your garage pad → cash ticks. Door **Open / Friends / Locked** (lock is always free). Shop sells liveries and an extra bay. Gift copies a stashed car to a friend in the server.

## Play (no Rojo)

1. Download [HotLot.rbxlx](https://github.com/sthiruvancodes-oss/website/raw/cursor/hot-lot-mvp-2b12/hotlot/HotLot.rbxlx) (branch `cursor/hot-lot-mvp-2b12`).
2. Roblox Studio → **File → Open** that file.
3. Press **Play**.

You spawn **on the lot**. Walk into a car (or press **E**). Drive to the neon **STASH** pad on your garage ring.

## Local Cursor + Studio MCP

Cloud agents cannot see Studio. On the same computer as Studio:

1. Clone this repo and check out `cursor/hot-lot-mvp-2b12`.
2. Open that folder in **Cursor Desktop**.
3. Studio: **File → Open** `hotlot/HotLot.rbxlx`.
4. Assistant → **⋯ → Manage MCP Servers** → enable Studio MCP → Quick connect **Cursor**.
5. Chat in Cursor Desktop (not a cloud agent) so it can read the place, edit instances, and playtest.

## Live-sync with Rojo

You need [Rojo 7.8+](https://rojo.space) and Roblox Studio. I cannot remote-control your Studio window; Rojo is the live-edit pipe.

```bash
git clone https://github.com/sthiruvancodes-oss/website.git
cd website
git checkout cursor/hot-lot-mvp-2b12
git pull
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

Needs the [Luau CLI](https://github.com/luau-lang/luau/releases) (`luau-compile` on PATH). This repo was compiled with Luau **0.751**.

## Cars (original)

Blender blockout silhouettes (hatch / muscle / sport / van). Not real brands.

| House | Car | Class |
|---|---|---|
| Kettle | Pint | Hatch |
| Ironbark | Thunder | Muscle |
| Vexel | Dart | Sport |
| Boxhaul | Loaf | Van |

<p>
<img src="assets/preview/Pint.jpg" alt="Kettle Pint hatch" width="220" />
<img src="assets/preview/Thunder.jpg" alt="Ironbark Thunder muscle" width="220" />
<img src="assets/preview/Dart.jpg" alt="Vexel Dart sport" width="220" />
<img src="assets/preview/Loaf.jpg" alt="Boxhaul Loaf van" width="220" />
</p>

Bodies are built at runtime from `src/shared/CarKits.luau` (Studio Play does **not** need MeshId uploads). Kits are generated from Blender so the four classes stay original.

Rebuild meshes + kits (Blender 4.0+):

```bash
blender --background --python assets/blender/build_cars.py
```

Exports `assets/models/*.fbx` and `*.obj` for optional Studio import later. Do not import Greenville / brand packs / “debadged” real cars.

## What is in / out of the MVP

**In:** one night lot, six garages, four cars, steal / drive / stash, rarity colors, cash ticker, mill HUD, door stub, gift stub, livery shop, extra bay, session-only state.

**Out:** treadmill, Speed checks, slap guns, Robux paywall on the lock, real-brand shop SKUs, DataStore.

The rest of this git repo is an Astro personal site. Hot Lot lives only under `hotlot/` and does not replace that site.
