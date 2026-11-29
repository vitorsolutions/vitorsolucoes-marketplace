# Retrofitting an existing dev container

Use this mode when the project already has `.devcontainer/` (or `scripts/dev*`, or a development `compose.yaml`) and the goal is to review it or bring it to this skill's standard. The main risk is losing configuration the project needs for non-obvious reasons: features, mounts, variables, ports, extensions, `postCreateCommand`, `initializeCommand`, auxiliary services. So the order is: audit, decide with the user, and only then change.

Contents:
- Principles
- Phase 1: inventory
- Phase 2: comparison with the standard
- Phase 3: plan and decisions
- Phase 4: application
- Phase 5: verification and rollback

## Principles

- Nothing changes before the user approves the phase 3 plan. A request for a review alone ends at phase 3.
- Never start, build or run the existing configuration before reading it. `initializeCommand` and Compose files execute on the host.
- Project customization wins over the standard when it has a reason to exist. The standard fills what is missing; it is not an order to delete what exists.
- Do not infer the reason for a setting from its name. If an entry has no equivalent in the standard and the reason is unclear, treat it as "keep and ask".
- Every change needs a verifiable reason (breaks on Windows or WSL, versioned secret, command missing from the contract), not just "the standard differs".

## Phase 1: inventory (read-only)

Read, without modifying:

- Every location the specification defines: `.devcontainer/devcontainer.json`, `.devcontainer.json`, and `.devcontainer/<folder>/devcontainer.json`. If there are several, list them all and review each one.
- `compose.yaml`/`docker-compose*.yml`, Dockerfiles, and the scripts referenced by `initializeCommand`, `onCreateCommand`, `postCreateCommand`, and `postStartCommand`.
- `scripts/` or equivalent (Makefile, `package.json` scripts, `justfile`) that operate the environment.
- `.gitattributes`, `.gitignore`, and the parts of README, AGENTS.md or CLAUDE.md that describe the environment.
- Do not read `.env` or secret files. If one is versioned, only record the fact.

Record: architecture (image, Dockerfile, Compose), user, features, extensions, mounts and volumes, published ports, environment variables, auxiliary services, lifecycle commands, and how a developer starts the environment today.

## Phase 2: comparison with the standard

Classify each point as **compliant**, **missing** (in the standard, not in the project), **different** (present but not the same), or **extra** (in the project, not in the standard). Check:

| Area | What to verify |
|---|---|
| Structure | `devcontainer.json` + `compose.yaml` + `Dockerfile` in `.devcontainer/`; Compose project with its own name; every referenced file exists |
| CLI | `scripts/dev` + `dev.ps1` + `dev-prepare.sh` + `dev-app.sh`; contract commands present (`up`, `down`, `start`, `stop`, `status`, `test`, `exec`, `shell`, `logs`) |
| Windows/WSL | `.gitattributes` with `eol=lf` for scripts; `dev.ps1` never using the WSL `bash.exe`; no CRLF in scripts; no host-specific absolute paths or shell-specific host commands |
| Security | port published on `127.0.0.1`; database port not published; no versioned real credentials; `.devcontainer/.env` in `.gitignore`; restricted `sudo`; no unexplained `privileged`, Docker socket, `capAdd`, `securityOpt`, host network, or remote script execution |
| Reproducibility | toolchain version declared and equal to the project's; no `latest`; named volumes for `node_modules`, `.venv`, build output; idempotent restore |
| Contract | `status` returns an exit code; `test` propagates it; non-interactive commands (except `shell`) |
| Extras | everything the project has that the standard does not cover |

Mark as **blocking** whatever breaks on a supported host or exposes a secret or the host; the rest is improvement. Cite the file and line for each finding.

## Phase 3: plan and decisions

Before writing anything, present:

1. A short summary of the current state.
2. A findings table with classification, impact, and proposed action (keep, add, replace, remove).
3. What will be **preserved** and where it goes in the new layout. For example: extensions and features to `devcontainer.json`; auxiliary services to `compose.yaml`; `postCreateCommand` steps to `dev-prepare.sh`; Makefile or npm script commands to custom `dev` commands.
4. Changes to the team's routine: new start command, renamed service, changed port, recreated volume (lost cache or data). Highlight whatever requires `up --recreate` or volume recreation.
5. Open decisions, asked together: keep or rename existing names, adopt the generated Dockerfile or keep the current one, switch at once or keep the old flow in parallel for a while.

If the project uses a different architecture (an image without Compose, or a single compose file that mixes the development database with production), explain the trade-off before migrating. Moving from an image to Compose is a structural decision; do not assume it.

## Phase 4: application

After approval:

1. Make sure the files to be replaced can be compared and restored: a working branch, or a copy outside version control (for example `.devcontainer.bak/` listed in `.gitignore`). Remove a copy only after the user confirms the new environment works.
2. Apply from lowest to highest risk: `.gitattributes` and `.gitignore`; scripts; `compose.yaml`; `Dockerfile`; `devcontainer.json`. Edit existing files in place when most of their content belongs to the project.
3. Reuse existing values (ports, names, versions, variables) unless phase 3 approved the change.
4. Generate missing files from `assets/`, as in the normal workflow.
5. Normalize script line endings to LF and check that no `\r` remains.
6. Do not stage, commit, or push. Do not rename or delete existing Docker volumes.

## Phase 5: verification and rollback

- Run the same validation as the normal workflow.
- Check that every **preserved** item is still present (compare with the phase 1 inventory) and report any difference.
- List the manual actions for the team: recreate the container (`./scripts/dev up --recreate`), copy the new `.env.example`, update README or AGENTS.md.
- Give the exact rollback commands for the modified and new files. Old volumes stay intact, so the previous environment remains usable.
- In the report, separate what changed, what was preserved, what was validated, what was not, and pending decisions.
