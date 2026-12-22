# Hot Lot

Roblox steal-and-stash MVP. Original silhouettes only: **Kettle Pint**, **Ironbark Thunder**, **Vexel Dart**, **Boxhaul Loaf**. No real marques, logos, kidney grilles, G-Wagons, or debadged copies.

Loop: steal a car on the lot → drive → stash on your garage pad → cash ticks. Door **Open / Friends / Locked** (lock is always free). Shop sells liveries and an extra bay. Gift copies a stashed car to a friend in the server.

## Open in Studio

You need [Rojo 7.8+](https://rojo.space) and Roblox Studio.

```bash
git clone https://github.com/sthiruvancodes-oss/website.git
cd website/hotlot
rojo serve
```

In Studio:

1. Install the Rojo plugin (`rojo plugin install`, or from the [plugin page](https://create.roblox.com/marketplace/asset/13916111004)).
2. Create a new empty place **File → New**.
3. Rojo plugin → **Connect** (default `localhost:34872`).
4. Press **Play**.

Or build a place file and open it:

```bash
cd hotlot
rojo build -o HotLot.rbxlx
```

Then **File → Open** `HotLot.rbxlx` and press **Play**.

First session: you spawn **outside** your garage, facing the lot. Walk into a car or press **E** (or tap the STEAL prompt / click the car) → drive onto your glowing **STASH** pad. Toggle the door from the HUD. Shop and Gift work with session cash.

Need the latest `cursor/hot-lot-mvp-2b12` (`git pull` on that branch). Cars are daytime, loud paint, headlights. Steal is walk-in / E / click.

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
