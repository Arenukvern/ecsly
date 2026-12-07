# `@ecsly-ts/core` architecture

TypeScript sibling to Dart `core_packages/ecsly`: archetype `World`, `Schedule`,
resources, plugins, events, and structural `CommandQueue` + `flush()`.

## Dual command model (Beltway)

| Channel | Owner | Role |
|---------|-------|------|
| Numeric replay | Beltway `CmdKind` + `commandSystem` | Every-tick, bit-identical saves |
| Structural | `CommandQueue` + `flush()` | Spawn, migrate, rare topology |

Never mix closure commands into replay bytes.

## Sim primitives (`@ecsly-ts/core/sim`)

Shared mechanism: `Prng`, spatial hashes, pure `applyDv*` / `taper`, `PublicationHost`.
Game policy (balance tables, slice names) stays in the consumer repo.

## Beltway hybrid

`SwarmWorld` SoA pools remain the hot path. The ecsly shell owns schedule order and
`flush()` at the publish boundary (`beltwayEngine.ts` in the Beltway repo).