# Custom commands

A custom command has up to three parts in `scripts/dev`: a `cmd_<name>` function, an entry in the final `case`, and a line in `usage`. When the logic runs inside the container and depends on the stack, it goes into `scripts/dev-app.sh` and `dev` only calls it.

## Anatomy

In `scripts/dev`, before `cmd="${1:-}"`:

```bash
cmd_lint() {
  need_running
  dc_exec bash "$WS/scripts/dev-app.sh" lint "$@"
}
```

In the dispatcher (above the `-h|--help` line):

```bash
  lint) cmd_lint "$@" ;;
```

In `usage` (after `logs`):

```
  lint [args]         Run the linter inside the container; extra arguments go to the linter.
```

In `scripts/dev-app.sh`, for logic inside the container: add `app_lint()` to the stack section, the case `lint) cd "$ROOT"; app_lint "$@" ;;` to the final dispatcher, and `lint` to the usage message.

## Rules that keep the contract

- Start with `need_running`, except for commands that create the environment (`up`) or destroy it (`down`). The command then fails with a clear message instead of creating containers.
- Propagate the exit code: no `|| true`, and no `;` chaining where a failure must stop the flow.
- Pass `"$@"` to the underlying runner so the user can filter.
- Validate arguments and use `die` with an actionable message.
- Destructive operations (deleting data, recreating the database) require `--yes` without a TTY, like `down --volumes`.
- Database commands must reach only the environment's database (service `db`): always start from `docker compose -p "$PROJECT" -f "$COMPOSE_FILE" exec -T db ...`.
- Use `${arr[@]+"${arr[@]}"}` for arrays that may be empty.

## Common requests

`restart`: stop and start the application.

```bash
cmd_restart() { cmd_stop; cmd_start; }
```

`migrate` (stacks with a migration tool):

```bash
cmd_migrate() {
  need_running
  dc_exec bash "$WS/scripts/dev-app.sh" migrate "$@"
}
```

plus, in `dev-app.sh`, `app_migrate() { <the stack's migration command> "$@"; }`.

`psql` (the environment's PostgreSQL):

```bash
cmd_psql() {
  need_running
  [ "$HAS_DB" = 1 ] || die "this project has no database service."
  docker compose -p "$PROJECT" -f "$COMPOSE_FILE" exec db bash -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" "$@"' _ "$@"
}
```

No `-T`, because the use is interactive; for SQL scripts through stdin, use `exec -T` and `< file.sql`. The password comes from the database container's environment, never from the host command line.

`seed`, `etl`, or data loads: SQL files or stack scripts versioned in `scripts/`; the command only runs them. Require migrations to be applied and document whether the command is idempotent.

## Generating commands the user asks for

For each command requested in step 2, agree on: name, where it runs (container or `db` service), arguments, whether it is destructive, and whether it needs a running environment. Generate the three parts, run `bash -n scripts/dev`, and check that `./scripts/dev --help` lists the command.
