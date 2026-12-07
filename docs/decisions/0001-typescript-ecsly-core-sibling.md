# 0001 — TypeScript `@ecsly-ts/core` as Dart ecsly sibling

## Status

Accepted — 2026-12-02

## Context

The Dart package `core_packages/ecsly` is the archetype ECS reference. Beltway
and TarelkaCook need a headless TypeScript control plane (Schedule, resources,
plugins, structural `CommandQueue`) without replacing Beltway's hot SoA
`SwarmWorld` or numeric `CmdKind` replay.

The package lived vendored at `tarelkacook/packages/ecsly-ts-core`.

## Decision

Single source for the TS port: `packages/ecsly_ts` published as `@ecsly-ts/core`
in the ecsly monorepo, sibling to Dart `core_packages/ecsly`.

Consumers link via pnpm workspace (`../ecsly/packages/ecsly_ts`).

## Consequences

- TarelkaCook drops the vendored copy; web keeps `workspace:*` on `@ecsly-ts/core`.
- Beltway adopts the shell in phased plan `beltway_ecsly_engine` (hybrid model).
- Package is private; not npm-published.