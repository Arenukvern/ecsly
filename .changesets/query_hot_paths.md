---
'ecsly': patch
---

The convenience query APIs (`query<T>`, `query2`, `queryExt*`, `queryMut*`,
`queryRaw*`, `queryCount*`, `queryAny*`) reuse a world-scoped `ComponentQuery`
template keyed by the component-id set instead of allocating a fresh query,
mask, plan map and scratch list on every call. `World.clear()` evicts the
templates. Iterables hold archetypes, not the query, so sharing is safe.

Query iterators hoist column lookups and entity-list reads out of the per-row
loop, guarded by `archetypes.structuralVersion` so a flush mid-iteration still
rebinds them. Typed facade factories are still restored per row because nested
queries can rebind the shared column.

`Iterable.length` on non-filtered query results now counts live rows directly
instead of materialising a `WorldEntity` and `EntityLocation` per row. Filtered
(`Where`) iterables are unchanged. `benchmark/hot_paths.dart` and
`test/hot_path_optimization_test.dart` cover the gains and the parity cases
(repeated and nested queries, post-flush structural changes, typed rebinding,
dead-row counts). Paired AOT runs measured 5.7–6.3x faster `length` and 1.57x
faster repeated query setup; per-row iteration gains were smaller and noisier
on a loaded host.
