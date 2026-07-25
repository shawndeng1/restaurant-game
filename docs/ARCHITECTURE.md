# Architecture

## Trust boundary

The client is presentation and input only. `BuildService` and `ManagementService` validate item IDs,
ownership, unlock level, costs, capacity, bounds, rotation, and collisions. Remote calls share a
per-player rate limiter. The server derives all payment, satisfaction, XP, decoration, and rating.

Only four request/response remotes and three push events are used. This keeps the network contract
small and makes exploit review straightforward.

## Runtime flow

1. `RemoteService` creates the network contract.
2. `DataService` loads and reconciles a versioned profile with safe retry/backoff.
3. `PlotService` assigns one generated plot and rebuilds its saved furniture.
4. `RestaurantService` starts bounded spawn and maintenance loops.
5. Client controllers request a public snapshot and render the HUD.
6. Mutations mark data dirty, push a new snapshot, and autosave every 60 seconds.
7. Leaving and server shutdown trigger a final save.

Studio sessions on an unpublished place use an in-memory profile so the core loop remains testable
without DataStore access.

## Customer simulation

`CustomerAI` owns state, patience, and happiness. `RestaurantService` owns orchestration and seat/order
queues:

```text
Idle → Walking → Waiting/queue → Walking → Ordering
     → Waiting/cooking → Eating → Leaving
```

Seats are reserved before a customer walks toward them, preventing double assignment. Movement uses
`PathfindingService`. Chef and waiter level reduce service time; cleaner level restores cleanliness
and clears dirty seats. Models are pooled to reduce allocation churn.

The simulation avoids per-frame server loops. Customer environment updates run every two seconds and
spawn cadence scales with decoration. Pathfinding is performed only at meaningful state transitions.

## Persistence

`DataSchema.Reconcile` supplies defaults for new fields without deleting old values. Saved furniture
contains stable catalog IDs and plot-local transforms rather than Instances or world positions.
Catalog IDs should never be repurposed after release; migrate them explicitly when content is retired.

For a schema change that transforms values, add a migration function keyed by `Version` before
incrementing `GameConfig.DataVersion`.

## Extending the game

- **New furniture:** add a catalog entry and, if needed, a specialized visual branch in
  `Furniture.Create`.
- **New recipe:** add a recipe entry. Customer selection and the recipe book pick it up automatically.
- **New staff role:** add its cost and management action, then give it a behavior contribution in
  `RestaurantService`.
- **New screen:** add a navigation entry and renderer branch in `UIController`.
- **Cross-server rankings:** mirror likes/rating into an OrderedDataStore and cache reads.
- **VIPs/events/weather:** use customer archetype data and a separate scheduled event service; do not
  add branches directly to the spawn loop.

## Performance targets

The configured hard limits are 250 furniture, 50 customers, and 20 staff per plot. Furniture is
anchored and static; customer models are pooled; AI runs on coarse intervals; saved data is compact;
network pushes happen on mutations rather than frames. Before release, profile with Roblox MicroProfiler
on low-end mobile hardware and tune `BaseCustomerInterval`, path recalculation, and streaming radius.

