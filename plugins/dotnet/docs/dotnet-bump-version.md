# .NET Bump Version

Increments a .NET application's or library's version in every place the repository keeps it, choosing between minor and patch from the current branch and the pending changes.

## What it is

A .NET version rarely lives in one place: MSBuild properties, a shared `AssemblyInfo` file, `version.json`, and often a front-end or deployment file that repeats the number. This skill finds those places, uses the Git history of earlier bumps to tell which ones move together, applies the new value, and checks what MSBuild resolves afterwards.

The level comes from two signals: the branch prefix (`feature/*` for minor, `bugfix/*` or `hotfix/*` for patch) and the content of the diff. When they agree it just applies the bump; when they conflict it asks. Conventions written in the project's instructions override these defaults.

## When to use it

- Before a commit or release that should raise the version.
- As a preliminary step inside a commit workflow.
- With an explicit level or target: "bump major", "go to 3.0.0".

Not the right skill for upgrading NuGet packages (see `nuget-dependency-audit`) or changing the target framework or SDK version.

## What it guarantees

- **Never infers a major bump** — it happens only when you ask.
- **Stops on inconsistent values** — a likely half-finished bump is reported, not resolved by guessing; deliberate patterns such as a frozen `AssemblyVersion` are preserved.
- **No bump for changes that ship nothing** — documentation, tests, or tooling only.
- **No double bump** — an uncommitted bump already in the working tree isn't applied again.
- **Respects versioning tools** — with MinVer or GitVersion it reports instead of editing files; with Nerdbank.GitVersioning it edits only `version.json`.
- **Edits only** — never commits, tags, pushes, or publishes.
