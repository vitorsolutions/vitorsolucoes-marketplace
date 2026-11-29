# Devcontainer Scaffold

Creates, reviews, or retrofits a project's containerized development environment to one standard layout: a Dev Container with Docker Compose, operated by the same non-interactive CLI on Linux, WSL, macOS, and Windows.

## Why this skill exists

A Dev Container gives every developer, and every coding agent, the same environment from the repository alone. It is far more useful when each project is operated the same way. This skill generates that standard from templates, keeping everything stack-specific in two scripts that run inside the container.

## What it generates

- `.devcontainer/`: `devcontainer.json`, `compose.yaml`, `Dockerfile`, and `.env.example`.
- `scripts/`: the `dev` CLI, a `dev.ps1` wrapper for Windows, and the in-container `dev-prepare.sh` and `dev-app.sh`.
- `.gitattributes` and `.gitignore` additions that keep scripts working across operating systems.

## Commands

`up`, `down`, `start`, `stop`, `status`, `test`, `exec`, `shell`, `logs`, plus the custom commands you ask for. All but `shell` are non-interactive and return meaningful exit codes, so agents and automation can use them.

## Supported projects

.NET, Node/TypeScript, Python, and Go, with no database, PostgreSQL, or SQL Server. Other stacks follow the same contract, with the preset shown to you before anything is written.

## How it works

1. Reads the repository to find the stack, version, database, and ports, and stops if the project cannot be built in a Linux container.
2. Asks only what it could not deduce, including custom commands.
3. Generates the files from the templates, without overwriting anything.
4. Validates statically; with your approval, brings the environment up and exercises it.

When an environment already exists, it switches to **retrofit mode**: read-only inventory, comparison with the standard, a plan you approve, then application and verification. A review alone stops at the plan.

## What it will not do

- Run an existing configuration before reading it.
- Write real secrets or read `.env` files. Database default passwords are disposable, local-only, and overridable.
- Publish ports beyond loopback, enable `privileged`, or mount the Docker socket without your explicit decision.
- Stage, commit, or push.
- Containerize the application for production or set up CI.

## When to use it

"Create a devcontainer", "containerize the dev environment", "I want to run the project with `./scripts/dev up`", "review our devcontainer", "our dev container doesn't start on Windows".

## Requirements

To run the generated environment: Docker, the Dev Container CLI, and Bash (Git Bash on Windows, with PowerShell 7 for the wrapper).

## Limits

A passing run proves the environment on that host and CPU architecture only. A Dev Container is not a security boundary against code the developer runs inside it.
