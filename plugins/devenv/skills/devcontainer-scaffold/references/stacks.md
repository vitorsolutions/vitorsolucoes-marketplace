# Stack presets

Each preset provides the values of the stack-specific markers. The bash snippets go into `dev-prepare.sh` and `dev-app.sh` (they run inside the container). Replace project paths (`<web-project>`, `<solution>`, `<app>`) with the real ones found in step 1 of the workflow.

Contents:
- Common rules
- .NET
- Node / TypeScript
- Python
- Go
- Unlisted stack

## Common rules

- The toolchain version comes from the project (`global.json`, `.nvmrc`, `.python-version`, `go.mod`). Without a declaration, ask the user. Confirm that the image tag exists in the official registry instead of relying on memory.
- The non-root user needs UID 1000 so that files created in the bind mount have the right owner on Linux and WSL hosts. Before setting `@@USER_NAME@@`, check the image: `docker run --rm --entrypoint getent <image> passwd 1000` (when Docker is available and the user accepts the download). If no user has UID 1000, create one in the Dockerfile; if it has another name, use that name.
- The development container needs `curl` (health check), `git`, `bash`, and `sudo` restricted to `chown` (volume ownership). The `mcr.microsoft.com/devcontainers/*` images already include them (user `vscode` or `node`, with full sudo).
- The application must listen on `0.0.0.0` inside the container, otherwise the published port does not answer.
- Named volumes: one per generated, platform-specific directory. A mount point inside the repository goes into `MOUNT_DIRS` (host and `dev-prepare.sh`), into the compose `volumes:` declaration, and into the service `volumes:` mapping.
- A named volume mounted outside the repository (a package cache) inherits ownership from the image only if the directory already exists there with that owner. Create it in the Dockerfile.

Restricted `sudo` block, for images that do not ship it:

```dockerfile
RUN apt-get update \
    && apt-get install -y --no-install-recommends sudo curl ca-certificates git \
    && rm -rf /var/lib/apt/lists/* \
    && echo '@@USER_NAME@@ ALL=(root) NOPASSWD: /usr/bin/chown' > /etc/sudoers.d/dev-chown \
    && chmod 0440 /etc/sudoers.d/dev-chown
```

## .NET

| Item | Value |
|---|---|
| `@@BASE_IMAGE@@` | `mcr.microsoft.com/dotnet/sdk:<version from global.json>` (use the exact tag if the project pins the SDK) |
| `@@USER_NAME@@` | `ubuntu` on Ubuntu-based images (the `10.0` and `11.0` tags). The `8.0` tag is Debian-based and has no UID 1000 user: create one |
| `@@EXTENSIONS@@` | `"ms-dotnettools.csharp", "editorconfig.editorconfig"` (add `ms-dotnettools.csdevkit` if the team uses it) |
| `@@MOUNT_DIRS@@` | `.artifacts` and, with an npm front end, `<web-path>/node_modules` |
| Port / health | `8080` / `/health` if it exists |

Dockerfile (replace `ubuntu` when the user is different):

```dockerfile
FROM @@BASE_IMAGE@@
# restricted `sudo` block here (see common rules); Node block here when there is an npm front end
RUN mkdir -p /home/ubuntu/.nuget/packages && chown -R ubuntu:ubuntu /home/ubuntu
USER ubuntu
```

The `mkdir`/`chown` line is always required: without it the NuGet cache volume is owned by root and the restore fails.

When the image has no UID 1000 user, create it before the lines above: `RUN useradd --create-home --uid 1000 --shell /bin/bash dev`.

Node block (front end only): `COPY --from=node:<version>-bookworm-slim /usr/local/bin/node /usr/local/bin/node`, `COPY --from=node:<version>-bookworm-slim /usr/local/lib/node_modules /usr/local/lib/node_modules`, and the `ln -s` of `npm` and `npx` into `/usr/local/bin`.

Compose service variables (`@@APP_ENV@@`):

```yaml
      UseArtifactsOutput: "true"
      ArtifactsPath: /workspaces/@@WORKSPACE@@/.artifacts
      NUGET_PACKAGES: /home/ubuntu/.nuget/packages
      DOTNET_NOLOGO: "1"
      DOTNET_CLI_TELEMETRY_OPTOUT: "1"
```

Volumes: `artifacts:/workspaces/@@WORKSPACE@@/.artifacts`, `nuget:/home/ubuntu/.nuget/packages` (and `node_modules` when applicable). `.artifacts` stays under the repository root because tools and tests that locate files by walking up from `AppContext.BaseDirectory` need to see it; check for such tests before changing the path. Add `.artifacts/` to `.gitignore`.

`dev-prepare.sh` (`@@PREPARE_STEPS@@`):

```bash
if [ -f dotnet-tools.json ] || [ -f .config/dotnet-tools.json ]; then
  echo "[prepare] dotnet tool restore"
  dotnet tool restore >/dev/null
fi

echo "[prepare] dotnet restore"
dotnet restore <solution>    # add --locked-mode only if the project versions packages.lock.json
```

`dev-app.sh`:

```bash
# @@APP_RUNTIME_ENV@@
export ASPNETCORE_ENVIRONMENT=Development
export ASPNETCORE_URLS="http://0.0.0.0:$PORT"

# @@BUILD_BODY@@
  dotnet build "<web-project>.csproj" --no-restore -v:q -nologo

# @@PRESTART_BODY@@  (migrations only if the project has a "migrate only" mode; otherwise `:`)
  :

# @@RUN_CMD@@
dotnet run --no-build --no-launch-profile --project <web-project>

# @@TEST_BODY@@
  dotnet test <solution> "$@"
```

## Node / TypeScript

| Item | Value |
|---|---|
| `@@BASE_IMAGE@@` | `mcr.microsoft.com/devcontainers/javascript-node:<major>` |
| `@@USER_NAME@@` | `node` |
| `@@EXTENSIONS@@` | `"dbaeumer.vscode-eslint", "esbenp.prettier-vscode", "editorconfig.editorconfig"` |
| `@@MOUNT_DIRS@@` | `node_modules` |
| Port / health | `3000` or the project's / `/health` if it exists, otherwise empty |

Dockerfile: only `FROM @@BASE_IMAGE@@` (the image already has sudo, curl and git).

Volume: `node_modules:/workspaces/@@WORKSPACE@@/node_modules`.

`dev-prepare.sh`:

```bash
lockfile=""
for candidate in package-lock.json pnpm-lock.yaml yarn.lock; do
  if [ -f "$candidate" ]; then lockfile="$candidate"; break; fi
done
[ -n "$lockfile" ] || { echo "[prepare] no lock file found" >&2; exit 1; }

stamp="$ROOT/node_modules/.lock.sha256"
current="$(sha256sum "$lockfile" | cut -d' ' -f1)"
if [ ! -f "$stamp" ] || [ "$(cat "$stamp")" != "$current" ]; then
  echo "[prepare] installing dependencies"
  npm ci --no-audit --no-fund    # pnpm: pnpm install --frozen-lockfile; yarn: yarn install --immutable
  echo "$current" > "$stamp"
else
  echo "[prepare] dependencies up to date"
fi
```

`dev-app.sh`:

```bash
# @@APP_RUNTIME_ENV@@
export HOST=0.0.0.0
# @@BUILD_BODY@@    -> `npm run build --if-present` (or `:` in pure dev mode)
# @@PRESTART_BODY@@ -> `:`
# @@RUN_CMD@@       -> npm run dev   (the `start` script if there is no `dev`)
# @@TEST_BODY@@     -> npm test -- "$@"
```

Frameworks that bind to `localhost` by default (Vite, for example) need `--host 0.0.0.0` in the script or in the run command.

## Python

| Item | Value |
|---|---|
| `@@BASE_IMAGE@@` | `mcr.microsoft.com/devcontainers/python:<version>` |
| `@@USER_NAME@@` | `vscode` |
| `@@EXTENSIONS@@` | `"ms-python.python", "ms-python.vscode-pylance", "charliermarsh.ruff", "editorconfig.editorconfig"` |
| `@@MOUNT_DIRS@@` | `.venv` |
| Port / health | `8000` / `/health` if it exists, otherwise empty |

Dockerfile: only `FROM @@BASE_IMAGE@@`.

Volume: `venv:/workspaces/@@WORKSPACE@@/.venv`. Add `.venv/` to `.gitignore`.

`dev-prepare.sh` (use the manager the project already uses: `uv.lock`, `poetry.lock`, or `requirements*.txt`; install `uv` or `poetry` in the Dockerfile if the image lacks it):

```bash
[ -x .venv/bin/python ] || python -m venv .venv
echo "[prepare] installing dependencies"
.venv/bin/pip install --quiet -r requirements.txt    # uv: `uv sync --frozen`; poetry: `poetry install --no-interaction`
```

`dev-app.sh`:

```bash
# @@APP_RUNTIME_ENV@@
export PATH="$ROOT/.venv/bin:$PATH"
# @@BUILD_BODY@@    -> `:`
# @@PRESTART_BODY@@ -> `:` (for example `alembic upgrade head` if the project uses it)
# @@RUN_CMD@@       -> uvicorn app.main:app --host 0.0.0.0 --port $PORT --reload   (adjust the module)
# @@TEST_BODY@@     -> pytest "$@"
```

`APP_RUN_CMD` is single-quoted: exported variables such as `$PORT` are expanded by the inner `bash -c`.

## Go

| Item | Value |
|---|---|
| `@@BASE_IMAGE@@` | `mcr.microsoft.com/devcontainers/go:<version from go.mod>` |
| `@@USER_NAME@@` | `vscode` |
| `@@EXTENSIONS@@` | `"golang.go", "editorconfig.editorconfig"` |
| `@@MOUNT_DIRS@@` | empty (the module cache lives outside the repository) |
| Port / health | `8080` / `/health` if it exists, otherwise empty |

Dockerfile: only `FROM @@BASE_IMAGE@@`.

Volume: `gomod:/go/pkg/mod`, and `GOFLAGS: "-buildvcs=false"` in `@@APP_ENV@@` if `git` complains about the ownership of the bind mount (`safe.directory`).

`dev-prepare.sh`: `go mod download`.

`dev-app.sh`:

```bash
# @@APP_RUNTIME_ENV@@ -> `:`
# @@BUILD_BODY@@    -> go build ./...
# @@PRESTART_BODY@@ -> `:`
# @@RUN_CMD@@       -> go run ./cmd/<app>     (or `air` if the project uses hot reload)
# @@TEST_BODY@@     -> go test ./... "$@"
```

## Unlisted stack

Build the preset on the same contract: a toolchain image with a UID 1000 user, a named volume for whatever is platform-specific, idempotent preparation steps based on the lock file, and the five values (build, pre-start, run, test, runtime variables). Show the preset to the user before writing.
