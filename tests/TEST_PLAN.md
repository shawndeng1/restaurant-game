# Studio test plan

## Solo smoke test

- New player receives 2,500 coins, one unlocked burger recipe, five furniture items, chef, and waiter.
- Customer enters, reserves exactly one chair, orders, eats, pays, and leaves.
- Coins, XP, served count, revenue, average satisfaction, and dirty chair state update.
- Build placement snaps to two studs and rejects overlap, locked items, insufficient funds, and bounds.
- Rotate, move, multi-select sell, undo, and redo restore both layout and coin balance.
- Recipe unlock, staff hire/upgrade, daily reward, and expansion update the HUD immediately.
- Rejoining restores currencies, progression, furniture transforms, recipes, staff, and statistics.

## Multiplayer

- Each player is assigned a distinct plot.
- A player cannot send a valid edit against another plot because build requests contain no plot ID.
- Community screen lists all online restaurants ordered by likes.
- Visit moves only the visitor camera. Visiting another restaurant can award a rate-limited like.
- Leaving releases the plot and removes its actors.

## Load

- Populate a profile to 250 furniture and verify build selection remains responsive.
- Run 50 customers plus 20 staff and inspect server frame time and pathfinding requests.
- Force DataStore failures and confirm exponential retries, warnings, and no profile mixing.
- Disconnect during a purchase and confirm the server-side mutation is the saved source of truth.

