# @ecsly/core

Lightweight TypeScript ECS core extracted from TarelkaCook's archived engine
and evolved toward the reusable `ecsly` semantics that matter for JS/TS:
headless worlds, typed columns, deferred structural commands, explicit flush,
resources, event channels, deterministic schedules, and plugins.

This package intentionally excludes renderer, sync, editor, routing, and
TarelkaCook content systems. It is a sibling of the Dart
[`ecsly`](https://pub.dev/packages/ecsly) engine: shared concepts, separate
runtime, no cross-language imports.

```sh
npm install @ecsly/core
# or: pnpm add @ecsly/core
```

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

// Structural changes are deferred.
world.flush();

for (const [, position, name] of queryIter(world.query(Position, Name), [
  Position.id,
  Name.id,
])) {
  position.x += 1;
  console.log(name);
}
```
