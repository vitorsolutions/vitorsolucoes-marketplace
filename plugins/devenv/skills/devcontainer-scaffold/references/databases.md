# Database presets

The service is always named `db`, so that `scripts/dev logs db` and `depends_on` are identical in every project. The database port is not published on the host.

With a database, also:
- Set `HAS_DB=1` in `scripts/dev`, and `@@RUN_SERVICES@@` = `"devcontainer", "db"`.
- Add `@@DEPENDS_ON@@` to the `devcontainer` service:
  ```yaml
      depends_on:
        db:
          condition: service_healthy
  ```
- Declare the `db_data` volume under `volumes:`.
- Point the connection variables in `@@APP_ENV@@` to host `db`, with disposable defaults that `.env` overrides.
- Add the same variables, with example values, to `@@ENV_EXAMPLE_EXTRA@@`.

The image version must match the project's production version. Ask when it is not recorded. The values below are starting points, not decisions. The default passwords exist only so the disposable local database starts without setup: say so in the report, and never reuse them anywhere else.

## PostgreSQL

The data directory depends on the major version:

| Major | Volume mount |
|---|---|
| 18 or later | `db_data:/var/lib/postgresql` |
| 17 or earlier | `db_data:/var/lib/postgresql/data` |

An image of version 18 or later exits at startup when the volume is mounted at the old path. Changing the major of an existing volume requires a database upgrade or a new volume.

```yaml
  db:
    image: postgres:<version>
    restart: "no"
    environment:
      POSTGRES_USER: ${DB_USER:-dev}
      POSTGRES_PASSWORD: ${DB_PASSWORD:-dev-only-change-me}
      POSTGRES_DB: ${DB_NAME:-app}
    volumes:
      - db_data:<mount path from the table>
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U $${POSTGRES_USER} -d $${POSTGRES_DB}"]
      interval: 5s
      timeout: 5s
      retries: 20
```

`-h 127.0.0.1` matters: during first-time initialization the server listens only on the local socket, and a socket check would report it ready too early.

Application variables (`@@APP_ENV@@`), in whatever format the project already reads. Example:

```yaml
      DB_HOST: db
      DB_PORT: "5432"
      DB_NAME: ${DB_NAME:-app}
      DB_USER: ${DB_USER:-dev}
      DB_PASSWORD: ${DB_PASSWORD:-dev-only-change-me}
```

For pgvector, use `pgvector/pgvector:pg<major>` instead of `postgres:<version>`, with the same mount table.

## SQL Server

```yaml
  db:
    image: mcr.microsoft.com/mssql/server:<version>-latest
    restart: "no"
    environment:
      ACCEPT_EULA: "Y"
      MSSQL_PID: Developer
      MSSQL_SA_PASSWORD: ${SA_PASSWORD:-DevOnly@2026}
    volumes:
      - db_data:/var/opt/mssql
    healthcheck:
      # tools18 (2022 images and later) requires -C; older images only have /opt/mssql-tools.
      test: ["CMD-SHELL", "/opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P \"$$MSSQL_SA_PASSWORD\" -Q 'SELECT 1' || /opt/mssql-tools/bin/sqlcmd -S localhost -U sa -P \"$$MSSQL_SA_PASSWORD\" -Q 'SELECT 1'"]
      interval: 10s
      timeout: 5s
      retries: 20
      start_period: 30s
```

Accepting the license (`ACCEPT_EULA`) is the user's decision: confirm it. The password must meet the SQL Server complexity policy (uppercase, lowercase, digit, symbol, at least 8 characters), otherwise the container exits at startup. The image is published for x86-64 only.

Application variables (`@@APP_ENV@@`). Example:

```yaml
      DB_SERVER: db
      DB_NAME: ${DB_NAME:-app}
      DB_USER: sa
      DB_PASSWORD: ${SA_PASSWORD:-DevOnly@2026}
```

In .NET with the connection string in `ConnectionStrings__Default`, use `Server=db;Database=...;User Id=sa;Password=...;TrustServerCertificate=True`. `TrustServerCertificate=True` is acceptable only for this disposable development database.

## Notes

- Without a published port, graphical tools on the host cannot connect. Whoever needs it adds `ports: ["127.0.0.1:<port>:<database-port>"]` deliberately, always on loopback.
- `down --volumes` deletes `db_data`. That is expected, and `dev` asks for confirmation or `--yes`.
- Migrations go into `app_prestart` in `dev-app.sh` when the stack has a safe, idempotent way to apply them. Never apply migrations to a database other than the disposable one: check that the connection points to the `db` service before automating it.
