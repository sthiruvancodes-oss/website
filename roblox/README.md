# Cedar Hold

Original Roblox hold/breach FPS. **Not** a clone of any existing experience — original name, house, guns, HUD, and copy.

Holders spawn inside **Cedar House** and keep it. Breachers spawn in the yard and clear it. One life. About three minutes. 4v4.

## Modes

| Mode | What happens |
| --- | --- |
| **Bots** (default) | AI fills empty slots on both teams. Playable solo in Studio. |
| **Players (PvP)** | Real players only. Need people on both sides or the round ends fast. |

Press **M** for the armory stub (switch gun, pick mode). Mode change applies on the **next** round.

## Guns

Fictional only — no real firearm names.

| Key | Gun | Role |
| --- | --- | --- |
| 1 | **Kestrel** | Pistol |
| 2 | **Hearth** | Shotgun |
| 3 | **Ashwood** | Rifle (default) |

Hitscan. Right mouse / LT to ADS. **R** reload. **G** or proximity prompt to open doors. No lean, no wall penetration, one map.

## Open in Roblox Studio (Rojo)

You need [Rojo](https://rojo.space/) 7.x (Studio plugin **and** CLI).

1. Install the **Rojo 7** plugin from the Creator Store inside Studio.
2. Install the CLI, for example:
   - GitHub: [rojo releases](https://github.com/rojo-rbx/rojo/releases) (`rojo-*-linux-x86_64.zip` / mac / windows)
   - or `cargo install rojo`
3. From this folder:

```bash
cd roblox
rojo serve
```

4. In Studio: **File → New** (empty baseplate). Open the Rojo plugin → **Connect** (default `localhost:34872`). Confirm it says **Connected** and Explorer has `ServerScriptService.Main` plus a teal part `PressPlayToBuildHouse`.
5. Press **Play** (the Play button, not Run, not just looking at the 3D viewport). The house is **not** in the place file — `MapBuilder` only runs when the server script starts. After Play you should see a two-story house from a pulled-back 3/4 camera, then spawn in ~12s (default **Bots**).

`rojo serve` syncs scripts and lighting. The house is built at runtime in Luau (`src/server/MapBuilder.luau`), so you do not need a `.rbxl` in git.

### Don’t see a house?

| What you see | Likely cause |
| --- | --- |
| Grey baseplate / teal cube only, **not** in Play | Expected. Edit mode does not run MapBuilder. Press **Play**. |
| Empty night void in Play, no HUD | Rojo not connected — `Main` never ran. Connect, then Play again. |
| HUD + timer, no building | Map failed or streaming hid it (fixed in current code). Output should print `[Cedar Hold] Cedar House built`. Explorer: `Workspace.World.CedarHouse`. |
| Camera at 0,0,0 on a grey slab | You are in edit camera, not Play. |

Output window (View → Output) should log `Cedar House built (N instances)` on Play.

Optional one-shot place file:

```bash
cd roblox
rojo build -o CedarHold.rbxlx
```

Then open `CedarHold.rbxlx` in Studio (that file is gitignored).

## Layout

```
roblox/
  default.project.json
  src/shared/     Config, guns
  src/server/     map, rounds, combat, bots, shop
  src/client/     HUD, FPS viewmodel, guns, spectator
```

## HUD

Scoreboard (holders / gold timer / breachers), role callout (`HOLDER` / `KEEP THE HOUSE` or `BREACHER` / `CLEAR THE HOUSE`), ammo, health, first-person viewmodel. Genre feel only — no third-party logos, fonts, or map art.

## What’s stubbed

Bots are dumb (path to a door or a hold point, shoot on line of sight). Shop always owns all three guns; cash still ticks up. No ranked, extra maps, lean, or wall-pen.
