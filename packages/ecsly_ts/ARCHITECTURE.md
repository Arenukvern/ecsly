# `@ecsly/core` architecture

How the package is put together, what must stay true when you change it, and
where a new feature goes. Read this before editing `src/`.

## Runtime model

```
World
 ├─ EntityManager      packed entity ids + archetype location
 ├─ ArchetypeStorage   mask -> Archetype (rows + one column per component)
 ├─ CommandQueue       deferred closures applied by World.flush()
 ├─ ResourceMap        singleton values by name
 ├─ EventBus           per-run event channels
 └─ Schedule[]         ordered systems with optional change keys

query(defs) -> QueryResult { archetypes, componentIds }
              └─ QueryCache, invalidated when ArchetypeStorage.version moves
```

Data is stored per archetype: an entity array plus one column per non-tag
component. Typed components use packed numeric arrays (`Float32Array`,
`Int32Array`, `Uint8Array`); object components use a plain JS array. Removal is
swap-remove, so row order is not stable.

## Module map (`src/`)

| File | Exports | Responsibility |
| --- | --- | --- |
| `component.ts` | `defineComponent`, `defineObjectComponent`, `defineTagComponent`, `ComponentDef` | Global monotonic component ids and the typed/object/tag kinds. |
| `columns.ts` | `TypedComponentColumn`, `ObjectComponentColumn`, `DataColumn` | Per-archetype storage; `getFieldArray` exposes the packed array. |
| `archetype.ts` | `ComponentMask`, `Archetype`, `ArchetypeStorage` | Mask bitset, rows + columns, versioned archetype index. |
| `entity.ts` | `Entity`, `EntityManager`, `makeEntity`, `entityIndex`, `entityGeneration` | 20-bit index + 12-bit generation ids, free list, locations. |
| `command.ts` | `CommandQueue`, `Command` | FIFO of `(world) => void` closures; `flush` drains in waves. |
| `world.ts` | `World`, `WorldCommands`, `Plugin`, `ComponentInput` | Public facade: queue structural edits, query, schedules, plugins. |
| `query.ts` | `QueryCache`, `queryIter`, `queryForEach`, `typedColumn` | Mask matching, cached results, iteration strategies. |
| `resource.ts` | `defineResource`, `ResourceMap` | Named singletons (`insert/get/tryGet/has/delete`). |
| `event.ts` | `defineEventChannel`, `EventBus` | Named arrays (`emit/read/clear/clearAll`). |
| `system.ts` | `Schedule`, `tupleEqual`, `System`, `SystemKey`, `SystemOpts` | Ordered systems, key-based skipping, invalidation, profiling. |
| `sim/` | `Prng`, `SpatialHash`, `SpatialHash3`, `taper`, `applyDv`, `applyDv3`, `PublicationHost` | World-free helpers, exported through the `./sim` subpath. |
| `index.ts` | all of the above | Public surface; `sim` is also re-exported as a namespace. |

## Invariants

1. **Structural edits are deferred.** `spawnWith`, `spawn`, `insert`, `remove`
   and `despawn` only enqueue. Nothing is visible to queries until
   `world.flush()`. Flushing can be called at any boundary that is not the
   middle of a row iteration.
2. **Rows move on removal.** Columns swap-remove the last row into the hole.
   Never keep a row number, a `column.get(row)` view, or a `getEntities()`
   element across a flush, spawn, despawn or migration.
3. **Component ids are process-global and monotonic.** `_resetComponentIds()`
   exists for tests only; never call it in library code.
4. **Query masks are superset matches.** `world.query(A)` returns every
   archetype that has at least A, including archetypes with more components.
5. **Query results are cached by mask hash and dropped** whenever
   `ArchetypeStorage.version` changes (i.e. a new archetype is created).
6. **Tags have no column.** `Archetype.getValue` returns `true` for a tag id,
   and `typedColumn` returns `undefined`.
7. **Events are run-scoped.** `Schedule.run()` clears every channel after the
   last system, so read events inside the run that produced them.
8. **Schedule key failures skip, not throw.** A throwing `key` logs and skips
   that system for the run. `world.invalidate(name)` forces the next run.
9. **ESM with explicit extensions.** Source imports use `.js` specifiers
   (`./world.js`) even though the files are `.ts`; `dist/` is the shipped form.

## Extension recipes

**Add a component kind**
1. Extend `ComponentKind` and the `ComponentDef` union in `component.ts`.
2. Add a column in `createColumn` (`columns.ts`) or reuse an existing one.
3. Handle it in `Archetype.addEntity` / `getValue` (`archetype.ts`) and in
   `World.normalizePairs` (`world.ts`).
4. Add a test under `tests/`.

**Add a sim helper**
1. Create `src/sim/<name>.ts`, keep it `World`-free and allocation-free after
   construction where practical.
2. Export it from `src/sim/index.ts` (the root `sim` namespace picks it up).
3. Add `tests/<name>.test.ts`.

**Add a World API**
1. Implement it in `world.ts`, prefer queueing over mutating immediately.
2. Export types from `src/index.ts`.
3. Cover the deferred behaviour (before flush / after flush) in tests.

## Testing

`vitest` runs `tests/**/*.test.ts` (`pnpm test`); `pnpm run check` additionally
cleans and rebuilds `dist/`. Tests import from `../src/index.js` style paths, so
they exercise source, not the built output. Cover:
- spawn/insert/remove/despawn before and after `flush()`;
- repeated and nested queries after a flush;
- typed column reads/writes and swap-remove;
- schedule skipping and invalidation;
- resource and event lifecycles.

## Boundary with Dart `ecsly`

Same ECS vocabulary, separate runtime. There are no cross-language imports and
no shared binary; behaviour parity is kept by tests and ported modules, not by
a bridge. Deep engine features (FFI, engine-scale tuning) stay in the Dart
package.
