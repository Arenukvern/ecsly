# Contributing

Thanks for helping improve `ecsly`.

This repository is the canonical home of the `ecsly` package family: the
high-performance Dart ECS runtime and its published companions. Keep
contributions scoped to packages, docs, and release tooling that are present
here.

## Before You Start

- Read [AGENTS.md](AGENTS.md).
- Check the relevant package README and FAQ.
- Keep core `ecsly` pure Dart; Flutter belongs in `ecsly_flutter`.
- Do not add references to private packages, absent tools, or internal-only
  validation tracks.

## Documentation Voice

User-facing docs follow [docs/VOICE.mdx](docs/VOICE.mdx): lead with capability
and numbers, state scope affirmatively, keep exactly one factual status
sentence per surface, and link every performance claim to the committed
benchmark artifact. Rationale:
[ADR 0005](docs/decisions/0005_high_performance_ecs_engine_positioning.md).

## Local Validation

Default core loop:

```sh
dart pub get
cd core_packages/ecsly
dart analyze
dart test
dart pub publish --dry-run
```

Companion packages:

```sh
cd core_packages/ecsly_app && dart test
cd core_packages/ecsly_codegen && dart test
cd core_packages/ecsly_flutter && flutter test
```

Release preflight:

```sh
dart tool/release/pub_package.dart --all --skip-existing
```

Steward smoke:

```sh
steward doctor --json
steward probe --profile quick --json
```

## Pull Requests

Use conventional commit-style PR titles when possible:

- `feat: add ...`
- `fix: repair ...`
- `docs: clarify ...`
- `chore: update ...`

Update docs when behavior, setup, package metadata, or release workflow changes.
For user-facing changes, add a release intent under `.changesets/` (for
example with `dart run dart_changesets add`); dart_changesets turns it into
package version bumps and changelog entries.

## Contributor Credit

Contributor credit uses [all-contributors](https://allcontributors.org/).

```sh
npx all-contributors-cli add <github-login> code,doc
npx all-contributors-cli generate
```

Commit both `.all-contributorsrc` and `README.md`.

See [docs/contributing/contributors.mdx](docs/contributing/contributors.mdx).

## Maintainers

Release automation:

- Intent files: `.changesets/` (dart_changesets; release intent lives in
  reviewed files, not commit messages)
- Assemble workflow: `.github/workflows/dart_changesets.yml`
- Publish workflow: `.github/workflows/dart_changesets_publish.yml` (per-tag
  via the reusable `Arenukvern/dart_changesets` workflow)
- Agent approval workflow: `.github/workflows/agent-auto-approve.yml`
- Local preflight: `dart tool/release/pub_package.dart --all --skip-existing`

pub.dev automated publishing must be enabled per package with repository
`Arenukvern/ecsly`, tag pattern `<package>-v{{version}}`, push events enabled,
and environment `pub.dev`.

Agent auto-approval requires a repository secret named `AUTO_APPROVE_TOKEN`.
Use a dedicated machine user token with write access to this repository. The
workflow only approves same-repo PRs from `Arenukvern` on `codex/` branches or
`github-actions[bot]` on `changesets/version-packages` branches after `Release validation`
succeeds and the PR has the `agent-auto-approve` label.
