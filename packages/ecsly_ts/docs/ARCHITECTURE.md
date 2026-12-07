# `@ecsly-ts/core` architecture

`@ecsly-ts/core` is the TypeScript **sibling** of Dart `core_packages/ecsly`: same
ECS vocabulary (World, components, queries, resources, schedules, deferred
structure), different runtime and performance envelope. See
[ADR 0008](../../../docs/decisions/0008_typescript_core_sibling_package.md).

## Package layout

| Surface | Import | Role |
|--------|--------|------|
| Main ECS shell | `@ecsly-ts/core` | `World`, `CommandQueue`, `Schedule`, plugins |
| Simulation helpers | `@ecsly-ts/core/sim` | Headless math/sim primitives shared with Beltway |

The root entry re-exports `sim` as a namespace (`import { sim } from "@ecsly-ts/core"`).
Prefer the **`./sim` subpath** when tree-shaking or depending only on helpers:

```ts
import { SpatialHash, Prng } from "@ecsly-ts/core/sim";
```

`package.json` maps `"./sim"` to `dist/sim/index.js` and types.

### `sim/` modules

- **`prng`** — deterministic PRNG (parity with Beltway/Dart usage patterns).
- **`spatialHash` / `spatialHash3`** — fixed-cell spatial hashes (2D orbital plane,
  3D volume); ported from Beltway `swarm/src/ecs/spatialHash*.ts`.
- **`physics`** — small integration helpers (`taper`, `applyDv`, `applyDv3`).
- **`publicationHost`** — publication-side host hook for sim-adjacent pipelines.

These modules are **allocation-free after construction** where documented; they do
not require a `World` instance.

## Dual command model (Beltway vs ecsly)

Two command paths coexist in the broader Beltway/ecsly design; only one lives in
this package.

### ecsly `CommandQueue` (this package)

Structural ECS changes are **closures** queued on `World.commandQueue` and applied
on `World.flush()`:

```ts
world.commands.spawn([Position, { x: 0, y: 0 }]); // defers
world.flush(); // runs queued (world) => void commands
```

This mirrors Dart ecsly’s deferred structural edits: safe during system iteration,
batchable, and independent of game-specific opcodes.

### Beltway `CmdKind` replay (Swarm only)

Beltway’s hot path keeps **`SwarmWorld`** as SoA owner and records **numeric**
`CmdKind` commands in `swarm/src/ecs/commands.ts` for replay, sync, and automation
(`enqueue(w, kind, a, b, …)`). The beltway engine shell (`beltwayEngine.ts`,
`engine/beltwayShell.ts`) wires `emitCommand` into that queue; replay stays on
kinds, not on `CommandQueue` callbacks.

| Concern | `@ecsly-ts/core` | Beltway Swarm |
|--------|------------------|---------------|
| Structural spawn/despawn/insert | `CommandQueue` + `flush()` | Optional hybrid shell + `flush()` for archetype shell |
| Gameplay / sim opcodes | Not in package | `CmdKind` + replay buffer |
| Data layout | Archetype `World` (TS) | SoA `SwarmWorld` |

Consumers such as Beltway should treat **`@ecsly-ts/core` as the schedule/resources
shell** and keep **CmdKind + SoA** on the swarm side unless a phased migration
explicitly moves a subsystem (see `swarm/.cursor/plans/beltway_ecsly_engine.plan.md`).

## Dart parity intent

Parity is **conceptual**, not line-for-line:

- **Aligned**: entity/component/query/resource/schedule semantics, flush-bound
  structure, plugin registration, event channels.
- **Dart-only depth**: archetype storage tuning, FFI, and engine-scale features stay
  in `core_packages/ecsly`.
- **TS-only scope**: lightweight headless world for JS hosts (TarelkaCook, Beltway
  control plane); `sim/` helpers duplicated from Beltway for a single SSOT in ecsly.

No cross-language imports; shared behavior is enforced by tests, ADRs, and ported
modules (e.g. spatial hashes), not a common binary.

## Consumers

- **ecsly repo** — owns the package and ADRs under `docs/decisions/`.
- **Beltway (`swarm`)** — `link:` / workspace dependency; hybrid engine plan.
- **TarelkaCook** — `workspace:*` on `@ecsly-ts/core` (replaces vendored copy).