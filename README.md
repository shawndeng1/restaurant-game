# Bistro Boulevard

Bistro Boulevard is an original Roblox restaurant-management game inspired by the social management
games of the late 2000s. All visuals are generated from Roblox primitives, and all game code and
content in this repository are original.

The included vertical slice is playable end-to-end:

- Every player receives an isolated restaurant plot and starter restaurant.
- Customers pathfind from the street, queue, reserve a chair, order, wait, eat, pay, and leave.
- Chefs, waiters, and cleaners affect real queue speed, capacity, happiness, and cleanliness.
- Players earn coins and XP, level up, unlock recipes, hire or upgrade staff, claim daily rewards,
  expand, and complete achievements.
- Build mode supports grid snapping, rotation, selection, multi-selection, moving, selling,
  server-validated collision, autosave, and full-state undo/redo.
- Decoration affects demand, tips, rating, and customer happiness.
- Players can visit and like online restaurants and view the server ranking.
- A responsive code-built UI includes loading, HUD, shop/build, recipes, staff, statistics,
  achievements, community, settings, hover animation, and notifications.

## Run in Roblox Studio

1. Install [Rojo 7](https://rojo.space/docs/v7/getting-started/installation/) or use
   [Aftman](https://github.com/LPGhatguy/aftman): `aftman install`.
2. From this directory, run `rojo serve`.
3. In Roblox Studio, open a new baseplate and connect with the Rojo plugin.
4. Press **Play**. The server generates the complete boulevard, plots, restaurant shell, actors,
   furniture, and UI at runtime.
5. To test persistence in Studio, publish the place and enable
   **Game Settings → Security → Enable Studio Access to API Services**.
6. Use **Test → Start** with two or more players to test visits, likes, rankings, and plot isolation.

You can also create a place file with:

```sh
rojo build -o BistroBoulevard.rbxlx
```

## Controls

| Input | Action |
| --- | --- |
| Right-drag | Pan camera |
| Mouse wheel | Zoom |
| Q / E | Rotate camera |
| Build → Place | Choose and place an item |
| R | Rotate placement or move preview |
| Ctrl-click | Multi-select furniture |
| M | Move the selected item |
| Delete / Backspace | Sell selected items |
| Ctrl-Z / Ctrl-Y | Undo / redo |

All purchases and edits are validated on the server. A client cannot edit another player's plot,
place outside its unlocked bounds, overlap furniture, use locked content, or spend coins it lacks.

## Project structure

```text
src/
  ReplicatedStorage/Shared/
    Config/                  Catalogs and balance knobs
    Util/                    Signal and rate limiter
    CustomerAI.luau          Customer state object
    StaffAI.luau             Staff stat object
    Economy.luau             Rewards, tips, XP, decoration
    Furniture.luau           Original primitive asset factory
    Pathfinding.luau         PathfindingService wrapper
    DataSchema.luau          Versioned persistence schema
  ServerScriptService/
    Services/                Server-authoritative domain services
    Bootstrap.server.lua     Lifecycle and remote routing
  StarterPlayer/StarterPlayerScripts/
    Controllers/             Camera, build, data, and UI clients
    ClientBootstrap.client.lua Client bootstrap
```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for extension points and production notes.

## Content expansion

Furniture and recipes are data-driven. Add an entry to `FurnitureCatalog.luau` or
`RecipeCatalog.luau`; the shop or recipe book updates automatically. The factory deliberately uses
simple original geometry so it can later be replaced item-by-item with original meshes without
changing saves or gameplay code.

## Production checklist

- Publish under the intended Roblox experience before enabling persistent saves.
- Turn on StreamingEnabled (already set by the Rojo project) and test the target device range.
- Add original licensed music/SFX only; none are bundled.
- Replace the in-server ranking with OrderedDataStore or MemoryStore for a cross-server leaderboard.
- Add telemetry and moderation appropriate to the experience before public release.
- Run multi-client soak tests at the intended 50-customer/20-staff target.
