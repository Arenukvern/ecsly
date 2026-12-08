# @ecsly/core

Headless TypeScript ECS for games and simulations: archetype worlds, packed
typed columns, deferred structural commands, resources, event channels,
deterministic schedules, plugins, and allocation-free sim helpers.

- ESM only, Node >= 20, zero runtime dependencies.
- Two entry points: `@ecsly/core` and `@ecsly/core/sim`.

## Install

```sh
npm install @ecsly/core
# or: pnpm add @ecsly/core
```

## Quick start

```ts
import {
  World,
  defineComponent,
  defineObjectComponent,
  defineTagComponent,
  queryIter,
} from "@ecsly/core";

const Position = defineComponent("Position", { x: "f32", y: "f32" });
const Name = defineObjectComponent<string>("Name");
const Visible = defineTagComponent("Visible");

const world = new World();
world.spawnWith([Position, { x: 1, y: 2 }], [Name, "plate"], [Visible]);

// Structural changes are deferred until you flush.
world.flush();

for (const [, position, name] of queryIter(world.query(Position, Name), [
  Position.id,
  Name.id,
])) {
  position.x += 1;
  console.log(name);
}
```

## Core concepts

| Concept | API | Notes |
| --- | --- | --- |
| World | `new World()` | Owns entities, archetypes, resources, events, commands, schedules. |
| Components | `defineComponent(name, fields)`, `defineObjectComponent<T>(name)`, `defineTagComponent(name)` | Typed fields are `f32`, `i32`, `u8`, stored in packed columns. |
| Structural changes | `world.spawnWith / spawn / insert / remove / despawn` | Always queued; applied by `world.flush()`. `world.commands` mirrors them. |
| Queries | `world.query(...defs)` + `queryIter`, `queryForEach`, `typedColumn` | Matches every archetype whose mask is a superset of the query. |
| Resources | `defineResource<T>(name)` + `world.resources` | Singleton values keyed by string or resource key. |
| Events | `defineEventChannel<T>(name)` + `world.events` | Per-run channels; `Schedule.run()` clears all channels when it ends. |
| Schedules | `world.createSchedule(name)`, `world.runSchedule(name)` | Ordered systems, optional change keys, invalidation, profiling. |
| Plugins | `world.addPlugin({ name, build(world) })` | Applied once per world by plugin name. |
| Sim helpers | `@ecsly/core/sim` | `Prng`, `SpatialHash`, `SpatialHash3`, `taper`, `applyDv`, `applyDv3`, `PublicationHost`; no `World` needed. |

## Queries

```ts
// Tuple per entity: [entity, ...component values] in componentIds order.
for (const [entity, position] of queryIter(world.query(Position))) {
  position.x += 1;
}

// Hot loop: no tuple allocated per row.
queryForEach(world.query(Position), (entity, row, archetype) => {
  const column = typedColumn(archetype, Position);
  const xs = column?.getFieldArray("x");
  if (xs) xs[row] = xs[row]! + 1;
});
```

`typedColumn(archetype, def)` returns the SoA column (or `undefined` for a tag).
`column.get(row)` returns a live field view; `getSnapshot(row)` copies it.

## Structural changes

```ts
const e = world.spawnWith([Position, { x: 0, y: 0 }]);
world.insert(e, [Visible]);
world.remove(e, Position);
world.despawn(e);
world.flush(); // runs everything queued above
```

Queue changes from inside queries and systems; flush at a declared boundary
(end of frame, publish point) rather than mid-iteration.

## Resources, events and schedules

```ts
const Elapsed = defineResource<number>("elapsed");
world.resources.insert(Elapsed, 0);

const Moved = defineEventChannel<number>("moved");
world.events.emit(Moved, 1);
const moves = world.events.read(Moved);

const update = world.createSchedule("update");
update.add((w) => {
  w.resources.insert(Elapsed, (w.resources.get(Elapsed) ?? 0) + 1);
});
world.runSchedule("update");
```

Systems can declare a `key` for change detection; when the key tuple is
unchanged the system is skipped. `world.invalidate(name)` forces one run.

## Subpaths

```ts
import { World } from "@ecsly/core";       // ECS shell
import { Prng, SpatialHash } from "@ecsly/core/sim"; // world-free helpers
```

## Development

```sh
pnpm install
pnpm run check   # clean + build + test
pnpm run test    # vitest
pnpm run build   # tsc -> dist/
```

`pnpm run check` is the gate to run before proposing a change. See
[`ARCHITECTURE.md`](./ARCHITECTURE.md) for the module map, invariants, and
extension recipes.

## Related

Dart [`ecsly`](https://pub.dev/packages/ecsly) shares the ECS vocabulary but is
a separate runtime: no cross-language imports, no shared binary.
