# Releases in ~/xs/ecsly

Release automation is dart_changesets (engine: Arenukvern/dart_changesets) plus a Dart
publish preflight. Automation config: `changesets.yaml`, `.changesets/` intent files,
version workflow `.github/workflows/dart_changesets.yml`, publish workflow
`.github/workflows/dart_changesets_publish.yml`. Changelogs are **per-package**
`CHANGELOG.md` files under `core_packages/` (and `plugins/`).

## The local commands (justfile)

| Target | Does |
| --- | --- |
| `just publish-dry-run` | Publish preflight for all publishable packages: `dart tool/release/pub_package.dart --all --skip-existing` |
| `just publish-tag-dry-run <tag>` | Preflight for one release tag |
| `just publish-tag-execute <tag>` | **Actually publishes** one tag — intended for CI or supervised maintainer bootstrap only |
| `just release-check` | The release-oriented local gate: `check` + publish dry-run |

`pub_package.dart` flags: `--execute` performs the publish; without it the tool only
preflights. `--skip-existing` skips versions already on pub.dev. `--tag` scopes to one
release tag.

## Order of operations for a release

1. Land PRs normally (`just check` green), each user-facing change carrying a
   `.changesets/*.md` intent (`dart run dart_changesets add` writes one).
2. The dart_changesets action opens/updates the `changesets/version-packages` version
   PR. `version-pr-finish.yml` syncs docs metadata, strips generated changelog
   whitespace, and labels it `agent-auto-approve`. Merging the version PR cuts one
   `<package>-v<version>` tag per release and dispatches the per-tag publish runs
   (uses the `RELEASE_PLEASE_TOKEN` repository secret — historical name for the
   release-train PAT, with `repo` + `workflow` scopes so tags can trigger the pub.dev
   publish workflow; the default `GITHUB_TOKEN` cannot).
3. The tag-triggered workflow runs the publish path with artifact provenance
   **required** by the Steward contract (`steward.yaml` `release.artifact_provenance`).
4. Local verification before trusting any of it: `just release-check` must be green.

## Agent-assisted approval (DX_FAQ-sourced facts)

- The `agent-auto-approve` label on a trusted same-repo `codex/` or `changesets/` PR
  lets `.github/workflows/agent-auto-approve.yml` approve it after `Release
  validation` passes.
- Eligible authors: `Arenukvern` or `github-actions[bot]`.
- `AUTO_APPROVE_TOKEN` must belong to a **separate machine user** with write access —
  GitHub forbids authors approving their own PRs.

## Rules

- Never run `publish-tag-execute` casually; it is the real publish. Dry-run first, always.
- Don't hand-edit the version PR branch or pubspec versions across packages; write intent
  files and let the train assemble the bumps.
- Changing release automation itself is what `just release-check` exists for — run it
  before proposing such changes, and expect Steward review (`review_handoff`
  `moe_required_for_architecture`).
