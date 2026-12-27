# CodyMitra

CodyMitra is a pnpm workspace monorepo with Turborepo as the task runner.

## Prerequisites

- Node.js 24 (see `.nvmrc`)
- pnpm 11 (pinned in `packageManager`)

## Setup

1. Install Node.js 24, for example with `nvm use`.
2. Install pnpm 11, for example with `corepack enable`.
3. Install dependencies:

   ```sh
   pnpm install
   ```

## Scripts

| Script              | What it does                            |
| ------------------- | --------------------------------------- |
| `pnpm dev`          | Runs the `dev` task in all workspaces   |
| `pnpm build`        | Runs the `build` task in all workspaces |
| `pnpm lint`         | Runs the `lint` task in all workspaces  |
| `pnpm test`         | Runs the `test` task in all workspaces  |
| `pnpm format`       | Formats all files with Prettier         |
| `pnpm format:check` | Checks formatting with Prettier         |

## Structure

- `apps/` holds runnable applications. No apps exist yet.
- `packages/` holds shared packages. No packages exist yet.

Both folders are empty for now. Each folder has a `.gitkeep` file so Git tracks it.

## Adding an app or package

Create a folder inside `apps/` or `packages/` with its own `package.json`. Use a name in the `@codymitra/*` scope. pnpm picks it up from `pnpm-workspace.yaml`. Add scripts with the names `dev`, `build`, `lint` or `test` so Turborepo can run them.
