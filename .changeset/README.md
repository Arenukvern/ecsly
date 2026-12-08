# Changesets (TypeScript / npm train)

This folder belongs to the **TypeScript/npm** release train
(`@changesets/cli`, workflow `npm_changesets.yml`).

The Dart train uses a different folder, [`../.changesets/`](../.changesets/)
(dart_changesets, workflow `dart_changesets.yml`). The two are deliberately
separate: intent files never mix, and each train opens its own version PR.

Add an intent for a TypeScript package:

```sh
pnpm changeset
```

```markdown
---
'@ecsly/core': patch
---

What changed, as changelog prose.
```

Read the full documentation at https://changesets.dev.
