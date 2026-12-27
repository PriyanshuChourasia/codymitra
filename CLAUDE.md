# CLAUDE.md

## Structure

- `apps/`: runnable applications. No apps exist yet.
- `packages/`: shared packages. No packages exist yet.
- `apps/*` and `packages/*` are pnpm workspace packages.
- `turbo.json` defines the `dev`, `build`, `lint` and `test` tasks.

## Commands

- `pnpm dev`: run `dev` in all packages (persistent, not cached).
- `pnpm build`: run `build` in all packages.
- `pnpm lint`: run `lint` in all packages.
- `pnpm test`: run `test` in all packages.
- `pnpm format`: format files with Prettier.
- `pnpm format:check`: check formatting.

## Conventions

- Use Node.js 24 and pnpm 11.
- Use the `@codymitra/*` scope for package names.
- Do not commit secrets or `.env` files.
