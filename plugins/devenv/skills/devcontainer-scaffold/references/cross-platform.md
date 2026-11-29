# Linux, WSL, macOS and Windows: decisions and pitfalls

Requirement: the same interface works on Linux, WSL, macOS, and Windows. The solution is a single bash implementation (`scripts/dev`) plus a thin PowerShell wrapper (`scripts/dev.ps1`). Writing the logic in both PowerShell and bash would create two behaviors that drift apart. A single PowerShell script would force Linux, macOS and WSL users to install PowerShell, and the scripts that run inside the container are bash anyway.

Contents:
- How each environment runs it
- Pitfalls and how they are handled
- Quick diagnosis

## How each environment runs it

| Environment | Command | Path |
|---|---|---|
| Linux / macOS | `./scripts/dev <cmd>` | native bash |
| WSL | `./scripts/dev <cmd>` inside the distribution | native bash; Docker Desktop with WSL integration, or Docker Engine in the distribution |
| Windows (PowerShell 7) | `./scripts/dev.ps1 <cmd>` | finds Git Bash and delegates to `scripts/dev` |
| Windows (Git Bash) | `./scripts/dev <cmd>` | direct |

When working in WSL, keep the repository in the distribution's file system (for example `~/src/project`). Under `/mnt/c/...` the bind mount is slow and file watching (hot reload) may fail.

## Pitfalls and handling

1. **Line endings (CRLF).** With `core.autocrlf=true` on Windows, scripts committed with LF become CRLF on checkout and fail inside the container (`bad interpreter: /usr/bin/env: 'bash\r'`). Handling: `.gitattributes` with `eol=lf` for `scripts/dev`, `scripts/*.sh`, and `.devcontainer/**`. The `dev` file has no extension, so an extension rule alone misses it. A checkout that is already CRLF needs `git add --renormalize .` or a new checkout.

2. **The WSL `bash.exe`.** On Windows, `bash` in PATH often resolves to `System32\bash.exe` or to the `WindowsApps` alias, both launchers for WSL. Running the script through them uses another environment, without the Windows `docker` and `devcontainer`. Handling: `dev.ps1` walks up from `git.exe` to find Git Bash and discards both launchers.

3. **MSYS path conversion.** Git Bash rewrites arguments that look like POSIX paths (`/workspaces/...`) into Windows paths before calling `docker`. Handling: `MSYS_NO_PATHCONV=1` and `MSYS2_ARG_CONV_EXCL='*'` at the top of the script (harmless on Linux).

4. **Path format for Node.** The `devcontainer` CLI (Node) needs a Windows-style path; Git Bash `pwd` returns `/c/...`. Handling: `pwd -W` with a `pwd` fallback.

5. **Compose and Bake.** Recent Compose delegates builds to Bake, which blocks reading the temporary Dockerfile the Dev Container CLI generates. Handling: `COMPOSE_BAKE=false` and `BUILDX_BAKE_ENTITLEMENTS_FS=0`. This depends on the Docker version; revisit if a future release changes the behavior.

6. **Executable bit.** NTFS has no executable bit; git on Windows records it in the index. Handling: `dev.ps1` runs `bash scripts/dev`, which does not need the bit; on Linux, macOS and WSL the skill runs `chmod +x`, and on Windows it points the user to `git update-index --chmod=+x`. `postCreateCommand` uses `bash scripts/dev-prepare.sh`.

7. **File ownership in the bind mount.** On Linux and WSL, if the host UID is not 1000, files created in the container belong to another owner on the host. Container users use UID 1000; the Dev Container CLI adjusts it through `updateRemoteUserUID` where supported. Docker Desktop on Windows and macOS does not have this problem.

8. **Volume directories created as root.** When Docker creates a missing mount point, root owns it. Handling: `cmd_up` creates the `MOUNT_DIRS` directories on the host before starting, and `dev-prepare.sh` fixes ownership with restricted `sudo chown`.

9. **bash 3.2 (macOS).** Expanding an empty array under `set -u` fails. Handling: `${arr[@]+"${arr[@]}"}`. Keep the pattern when adding commands.

10. **Interactivity.** `devcontainer exec` and `docker compose exec` without a TTY fail or hang when they expect input. For commands that feed the container through stdin (SQL scripts, for example), use `docker compose exec -T`.

11. **PowerShell argument parsing.** PowerShell splits arguments such as `-p:Name=value` before a script sees them; `dev.ps1` rejoins them. It also consumes a bare `--`, so quote it: `./scripts/dev.ps1 test '--' -x`. Calling the wrapper as `pwsh -File scripts/dev.ps1` from another shell loses the colon; from a bash shell, call `./scripts/dev` directly.

## Quick diagnosis

- `./scripts/dev --help` does not run and shows `\r`: CRLF (item 1).
- `error: docker not found` on Windows through `dev.ps1`: Git Bash does not see Docker in PATH; open a new terminal after installing Docker Desktop.
- `devcontainer up` fails reading a file during the build: item 5.
- Odd paths such as `C:/Program Files/Git/workspaces/...` in docker messages: item 3.
