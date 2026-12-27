# Prompt: Scaffold the CodyMitra monorepo

Create an empty monorepo scaffold named `codymitra` in the current directory. Set up the root folders, tooling and docs only. Do not create any apps, packages or application code.

## Structure

Create exactly this, and keep `PROMPT.md`:

```text
codymitra/
├── apps/.gitkeep
├── packages/.gitkeep
├── .editorconfig
├── .gitignore
├── .nvmrc
├── .prettierignore
├── .prettierrc.json
├── package.json
├── pnpm-lock.yaml
├── pnpm-workspace.yaml
├── turbo.json
├── CLAUDE.md
└── README.md
```

## Requirements

- **`package.json`**: private, named `codymitra`, with `packageManager` pinned to the installed pnpm 11 version and `engines` set to Node 24. The only dev dependencies are `turbo` and `prettier`.
- **Root scripts**: `dev`, `build`, `lint` and `test` run through Turborepo. `format` and `format:check` run Prettier.
- **`.nvmrc`**: Node 24.
- **`pnpm-workspace.yaml`**: include `apps/*` and `packages/*`.
- **`turbo.json`**: define the `dev`, `build`, `lint` and `test` tasks. `dev` is persistent and uncached.
- **`.gitignore`**: cover dependencies, build output, Turborepo cache, logs, `.env` files (but not `.env.example`), editor files and macOS files. Do not ignore lockfiles.
- **`.prettierignore`**: exclude lockfiles, build output and `PROMPT.md`.
- **`.editorconfig`**: UTF-8, LF line endings, 2 spaces and a final newline.
- **`README.md`**: prerequisites, setup, scripts, and what `apps/` and `packages/` are for.
- **`CLAUDE.md`**: short notes on the structure and commands. State that no apps or packages exist yet.

Use current stable versions, and check the official pnpm and Turborepo docs for configuration.

## Do not

- Create folders inside `apps/` or `packages/`
- Choose, install or mention any app framework
- Add Docker, CI, tests or environment files
- Overwrite existing files without asking
- Commit or push. Run `git init` only if this is not already a repository.

## Done when

- [ ] The structure matches the tree above, with nothing extra except `.git`, `node_modules`, tool caches and `PROMPT.md`
- [ ] `pnpm install --frozen-lockfile` succeeds
- [ ] `pnpm format:check` passes
- [ ] `pnpm turbo run build --dry` reads the configuration without errors (no packages to run is expected)

Run each check, then finish with a short summary of the results.
