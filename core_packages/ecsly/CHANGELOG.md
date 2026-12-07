# Changelog

## 1.1.1

### Patch Changes

- The convenience query APIs (`query<T>`, `query2`, `queryExt*`, `queryMut*`,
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

## 1.1.0

### Minor Changes

- `FloatColumn.simdWindow` and `IntColumn.simdWindow` expose the live `Float32x4` or `Int32x4` prefix of a column for any stride, plus a 0–3 element tail, so a stride-2 column packs two rows per vector. The view is reused while the column's length and buffer are unchanged, so a system that takes it every frame does not allocate.

  The kernels pick their path with the new `kEcslySimdHardware` constant. On the VM and in AOT, `updatePositionSimd`, `calculateDistancesSimd`, `scalePositionsSimd`, `addColumnsSimd`, `multiplyColumnSimd`, and `dotProductSimd` at stride 2 and 4 run `Float32x4` loops. On `dart2js`, DDC, and `dart2wasm`, where a `Float32x4` loop is slower than a scalar one, and for rows outside the vector prefix, they run scalar loops over the raw typed data instead of the `getValue`/`setValue` loops. `normalizeVectorsSimd` stays scalar everywhere, because a vector square root and divide measured slower than the double loop. `benchmark/results/simd_columns.{aot,jit,js,wasm}.json` record each target. `Float32x4` stays available on every target, for user kernels that want it.

  Vector rows change results by rounding. They compute in float32 and can differ from the scalar loops by an ulp, or more where terms cancel. A VM build is therefore no longer bit-identical to a `dart2js` build for the vectorised kernels. `normalizeVectorsSimd` keeps its exact 1.0.1 results.

  - `simdView` is still null unless the stride is a multiple of 4. It now covers live rows only and is the vector list of `simdWindow`.
  - `getSimdViewForRows` returns the requested rows. For a non-zero start row it threw or returned the wrong row.
  - SIMD iteration no longer reads or writes spare capacity.
  - `simdAdd` and `simdMultiply` apply to one row at every stride: component `j` takes lane `j % 4`. They were a silent no-op below stride 4 and wrote across two rows at stride 5, 6, and 7.
  - `batchSimdUpdate` is a no-op unless the stride is a multiple of 4. It wrote across rows at stride 5, 6, and 7.
  - `updatePositionSimd` and `calculateDistancesSimd` stop at the shorter column instead of failing an assert.
  - `calculateDistancesSimd` recomputes a pair in double when its float32 square would overflow or underflow, so a position at `(2^64, 0)` or `(1e-24, 0)` keeps a finite, nonzero distance.

## 1.0.1

### Patch Changes

- Widen from_json_to_json to >=0.5.0 <0.7.0: oka@main and
  intentcall_platform@main require ^0.6.0, and the range keeps 0.5.x
  consumers valid (0.6.0 was additive — yaml-shaped maps accepted in the
  jsonDecodeMap variants). Verified with core (313) and serialization
  (51) suites green at from_json_to_json 0.6.1.
## [1.0.0](https://github.com/Arenukvern/ecsly/compare/ecsly-v0.1.0...ecsly-v1.0.0) (2026-11-20)


### ⚠ BREAKING CHANGES

* **ecsly_serialization:** PersistentEntity is the one durable identity (ADR 0007)

### Features

* **ecsly_serialization:** PersistentEntity is the one durable identity (ADR 0007) ([c9bdd15](https://github.com/Arenukvern/ecsly/commit/c9bdd152346a78eedf726ca7ed7cef4a055123f3))

## [0.1.0](https://github.com/Arenukvern/ecsly/compare/ecsly-v0.1.0-dev.14...ecsly-v0.1.0) (2026-11-07)

First stable release. The API surface is unchanged from `ecsly` 0.1.0-dev.14; the prerelease entries below carry the full history.

## [0.1.0-dev.14](https://github.com/Arenukvern/ecsly/compare/ecsly-v0.1.0-dev.13...ecsly-v0.1.0-dev.14) (2026-11-07)


### Features

* **core:** World.appendRows — append-only data-plane ingest as a first-class path (ADR 0006) ([65ea54b](https://github.com/Arenukvern/ecsly/commit/65ea54b7edc7270f8be94d36779022c4cc355163))


### Documentation

* align package READMEs and FAQs with the repositioned voice ([936f0b7](https://github.com/Arenukvern/ecsly/commit/936f0b75c58a354bb77b5d287fa59b693a1b375a))
* reposition ecsly as a high-performance Dart ECS engine (ADR 0005) ([aefc5aa](https://github.com/Arenukvern/ecsly/commit/aefc5aa6b3ed2b90ea1eab477f7613cf42e05a50))

## [0.1.0-dev.13](https://github.com/Arenukvern/ecsly/compare/ecsly-v0.0.1-dev.13...ecsly-v0.1.0-dev.13) (2026-10-27)


### Features

* ae init ([0907ef5](https://github.com/Arenukvern/ecsly/commit/0907ef53e2127295e8fc8b589b11501e5fc03a94))
* ecs_async_parallel moved ([b2bb827](https://github.com/Arenukvern/ecsly/commit/b2bb8279bf3e89d2b1310bc754f7e0aee9ffac1b))
* **ecsly:** platform-stable FNV-1a 32-bit string hash ([1fe5f50](https://github.com/Arenukvern/ecsly/commit/1fe5f5050d5b9231924fab0c7794a6ccf41890a5))


### Bug Fixes

* **ci:** unblock wip-loop validation for Dart 3.13 and publish preflight ([77b3f8d](https://github.com/Arenukvern/ecsly/commit/77b3f8d12f1c32e512ad5e66a849c2dd57deece7))
* **ecsly:** EventReader.drain ([5afd0ac](https://github.com/Arenukvern/ecsly/commit/5afd0ac9445cf05655d830ad82f53fc520ff1cd2))

## [0.0.1-dev.13](https://github.com/Arenukvern/ecsly/compare/ecsly-v0.0.1-dev.12...ecsly-v0.0.1-dev.13) (2026-07-25)


### Documentation

* clarify purpose and usage of structuralRevision in documentation ([239dc86](https://github.com/Arenukvern/ecsly/commit/239dc86ef73aff1dba887df94f7a044a44b57ad2))

## [0.0.1-dev.12](https://github.com/Arenukvern/ecsly/compare/ecsly-v0.0.1-dev.11...ecsly-v0.0.1-dev.12) (2026-07-03)


### Documentation

* update DESIGN_FAQ and README to clarify `flutterFrame` terminology and its implications for ECS schedules ([0abf728](https://github.com/Arenukvern/ecsly/commit/0abf728c8a14a47ff286c69c9c154258740ce15b))

## [0.0.1-dev.11](https://github.com/Arenukvern/ecsly/compare/ecsly-v0.0.1-dev.10...ecsly-v0.0.1-dev.11) (2026-07-02)


### Documentation

* clarify ecsly resource boundaries and release automation ([371dfec](https://github.com/Arenukvern/ecsly/commit/371dfec85e3dc8ff59fca0ca2b6edde4de2b1d8f))
* **ecsly:** clarify resource system boundaries ([e38f11e](https://github.com/Arenukvern/ecsly/commit/e38f11ecd30e309a55ad60c06e261cef61c99cf4))

## 0.0.1-dev.10 - 2026-07-02

- Moved the public-canonical source for the core package to
  `core_packages/ecsly` in the public repo and restored public repository,
  issue tracker, and license metadata.
- Kept core revision state scoped to structural/query topology only. Removed
  host-facing component/resource revision maps and mutation markers; semantic
  UI/app invalidation now belongs to `ecsly_app` / `ecsly_flutter`.
- Coalesced `structuralRevision` into topology epochs at
  command-flush boundaries instead of per-entity structural operation counts.
- Added prepared query helpers (`prepareQuery*`) so callers can cache query
  shapes while `ecsly` keeps membership invalidation tied to structural flushes.
- Kept nullable component lookup scoped to direct runtime `Entity` reads and
  removed the unreleased predicate/domain-id lookup helpers from core.
- Clarified that persistent app/domain ids belong in components or plugin
  infrastructure, not `World` identity.

## 0.0.1-dev.9

- Readme cleanup

## 0.0.1-dev.8

- Restored the softer raster logo as the canonical README logo.
- Replaced the hand-redrawn SVG logo with an SVG compatibility copy that embeds
  the canonical PNG, avoiding a second weaker visual identity.
- Bumped package version metadata to `0.0.1-dev.8`.

## 0.0.1-dev.7

- Added pub.dev topics and explicit platform metadata for Android, iOS, Linux,
  macOS, web, and Windows.
- Added newcomer examples for extension components, commands/resources, and
  SIMD-friendly typed columns.
- Expanded README and DX FAQ with compact explanations for extension facades,
  deferred commands, resources, and SIMD storage.
- Expanded DESIGN FAQ rationale for SIMD stride-4 storage, deferred commands,
  and resources.
- Removed non-public repository and issue tracker URLs from package metadata until
  public links exist.
- Switched the root license file to standard MIT text so pub.dev can recognise
  the OSI-approved license.
- Added a canonical `example/main.dart` entry point and example index for
  pub.dev example detection.
- Added dartdoc for the public `Archetype` constructor, identity, signature,
  entity list, and entity count.
- Clarified package positioning as a pure-Dart ECS core usable from Flutter,
  Jaspr, CLI tools, tests, and other Dart hosts.
- Added a compact README walkthrough for SIMD-friendly extension components and
  packed `Float32x4` column updates.
- Clarified that resources may be immutable snapshots, mutable runtime state,
  or a small mix of both when they remain data-only.
- Added brand/reference assets: a soft typography-based SVG logo, usage card,
  API story card, and performance/storage card for README and pub.dev.
- Bumped package version metadata to `0.0.1-dev.7`.

## 0.0.1-dev.6

- Recorded richer benchmark machine metadata, including Mac model, CPU, and RAM.
- Added game-perspective benchmark metrics for frame p95/p99,
  render-packet-like extraction, packet bytes, and spawn/despawn churn.
- Updated benchmark docs to map metrics back to prototype perf concerns.
- Bumped package version metadata to `0.0.1-dev.6`.

## 0.0.1-dev.5

- Added a benchmark results ADR and generated-report workflow.
- Expanded `benchmark/run.dart` with JSON, Markdown, single-pass report files,
  and limit-scan modes for stronger benchmark evidence.
- Added generated benchmark result artifacts under `benchmark/results/`.
- Added README/DX FAQ benchmark commands and report-reading guidance.
- Bumped package version metadata to `0.0.1-dev.5`.

## 0.0.1-dev.4

- Removed the remaining internal `ecs.dart` barrel path from the published
  archive by renaming it to `src/ecsly.dart`.
- Updated the public `ecsly.dart` entrypoint to export `src/ecsly.dart`.
- Bumped package version metadata to `0.0.1-dev.4`.

## 0.0.1-dev.3

- Fixed license/attribution naming language to consistently use `ecsly`.
- Removed the legacy `package:ecsly/ecs.dart` public entrypoint.
- Expanded README with concrete startup + usage guidance from `DX_FAQ.md` and selected `DESIGN_FAQ.md` expectations.
- Added two tiny runnable examples:
  - `example/basic_world.dart`
  - `example/scheduled_run.dart`
- Updated examples to avoid duplicating external movement components and
  keep custom extension/object components intentional in the scheduled example.
- Moved quickstart/example rationale into `DX_FAQ.md` and `DESIGN_FAQ.md`,
  keeping README concise for pub.dev.
- Bumped package version metadata to `0.0.1-dev.3`.

## 0.0.1-dev.2

- Package documentation metadata now points to autogenerated pub.dev documentation.
- Updated package readme publish links away from non-public repository paths.
- Adjusted maintainer workflow notes after docs/publication surface cleanup.

## 0.0.1-dev.1

- Initial super-experimental early prerelease release.
- API is evolving quickly and may change without semver guarantees until
  stable.
- Public APIs and diagnostics are provided on a best-effort basis.
- Acknowledgement: `ecsly` builds on foundational ideas inspired by the open
  ECS ecosystem, including [Bevy](https://bevyengine.org/) and
  [EnTT](https://github.com/skypjack/entt), and many other developers who
  advanced data-oriented architecture in game and simulation tooling.

