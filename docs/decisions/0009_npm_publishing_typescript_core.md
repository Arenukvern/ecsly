# ADR 0009: npm publishing and Changesets for the TypeScript sibling

- Status: Accepted
- Date: 2026-12-08
- North Star impact: `sub_star` (the TypeScript sibling under the Dart `ecsly`
  core; amends decision 3 of [ADR 0008](0008_typescript_core_sibling_package.md))

## Context

ADR 0008 hosted `@ecsly/core` at `packages/ecsly_ts` and kept it private
with a repo-local "private workspace software" LICENSE. Consumers (Beltway,
TarelkaCook) linked it from their own workspaces. The package now needs a
normal npm distribution path, and the repo already runs a Dart release train
(dart_changesets) that must keep working unchanged.

The two Changesets tools are different programs with the same vocabulary:

- dart_changesets reads intent files from `.changesets/` (plural) plus
  `changesets.yaml`, and pushes `<package>-v<version>` tags.
- `@changesets/cli` reads `.changeset/` (singular) plus
  `.changeset/config.json`, and pushes `<name>@<version>` tags.

## Decision

1. Publish `@ecsly/core` publicly on npm; ADR 0008 decision 3 ("keep the
   package private") is amended. The package carries the repository's dual
   `MIT OR Apache-2.0` license instead of the private workspace LICENSE.
2. Run both release trains side by side: `.changeset/` for npm,
   `.changesets/` for Dart. Neither train consumes the other's intent files.
3. Use `pnpm` scripts at the repo root (`changeset`, `version-packages`,
   `release`) and `changesets/action` in `npm_changesets.yml` to open a
   `chore: version npm packages` PR and publish after it merges.
4. Publish with npm trusted publishing (OIDC) and provenance. `NPM_TOKEN` is
   only an optional fallback and the bootstrap path for a package that does
   not exist on npm yet.
5. Keep the tag namespaces disjoint: npm `@ecsly/core@<version>` tags do
   not match the Dart publish workflow's `*-v*` trigger.

## Consequences

- One extra version PR can be open at the same time as the Dart version PR;
  they touch different files (`packages/ecsly_ts/*` and `.changeset/` versus
  `core_packages/*|plugins/*` and `.changesets/`).
- Release validation gains a TypeScript job (install, build, test) so npm
  version PRs are checked like Dart ones.
- npm scope ownership (`@ecsly`), the first publish, and the trusted
  publisher entry are hosted settings outside this repository; they are
  documented in `docs/release.mdx`.
- Consumers can move from `workspace:`/`link:` to normal semver ranges.

## References

- [ADR 0008](0008_typescript_core_sibling_package.md)
- [docs/release.mdx](../release.mdx)
- [changesets.dev](https://changesets.dev)
- [npm trusted publishing](https://docs.npmjs.com/trusted-publishers)
