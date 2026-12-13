# TypeScript and JavaScript

My defaults for a new project. An existing repo's tools and patterns come
first.

- Node 22 or later, set with mise. ES modules (`"type": "module"`).
- npm, with `package-lock.json` committed.
- TypeScript for a library, a CLI or an app. Check types with `tsc --noEmit`
  and build with tsup.
- Vitest for tests (`vitest run`).
- ESLint with a flat config for linting. Prettier for formatting.
- release-it with the lerna-changelog plugin for releases.
- A small tool with no build step stays plain `.mjs` and uses the built-in
  `node:test` runner. Do not add TypeScript or a test framework to it.
