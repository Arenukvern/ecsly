# ADR 0008: TypeScript ECS core as Dart ecsly sibling (`@ecsly-ts/core`)

- Status: Accepted
- Date: 2026-12-02
- North Star impact: `extends` (adds a headless TypeScript control plane alongside
  the Dart ECS engine without merging runtimes)

## Context

Beltway (Swarm) and TarelkaCook need a small TypeScript ECS shell: `Schedule`,
resources, plugins, structural `CommandQueue`, and `flush()` — the same concepts
as Dart `core_packages/ecsly`, without archetype-backed hot paths at fleet scale.

A vendored copy lived at `tarelkacook/packages/ecsly-ts-core`. Beltway adoption
requires a single SSOT in the ecsly repo so engine primitives and ADRs stay with
the ECS family.

## Decision

1. Host the package at `packages/ecsly_ts` with npm name `@ecsly-ts/core`.
2. Treat it as a **sibling** to Dart `core_packages/ecsly`: shared concepts,
   separate runtime (TypeScript vs Dart), no cross-language imports.
3. Keep the package **private** with repo-local LICENSE (not `UNLICENSED`).
4. Consumers (Beltway, TarelkaCook) link via `workspace:` / `link:` from their
   own roots or an optional meta workspace under `~/xs`.

## Consequences

- TarelkaCook drops its vendored tree; imports stay `@ecsly-ts/core`.
- Beltway may depend for schedule/resources only; SoA `SwarmWorld` and numeric
  `CmdKind` replay remain Beltway-owned (see Beltway engine ADR when schedule lands).
- Future shared primitives (PRNG, spatial hash, codec helpers) land under
  `packages/ecsly_ts` subpaths, not a duplicate `@beltway/sim-kernel`.

## References

- Beltway plan: `swarm/.cursor/plans/beltway_ecsly_engine.plan.md`
- Evidence: `swarm/docs/evidence/beltway-engine-roadmap-2026-12-02.mdx`