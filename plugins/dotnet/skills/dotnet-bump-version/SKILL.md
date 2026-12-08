---
name: dotnet-bump-version
description: >
  Increments the version of a .NET application or library in every place the repository keeps it
  (Directory.Build.props, .csproj properties, shared AssemblyInfo files, version.json, and any file
  that mirrors the number, such as a front-end config), deciding between minor and patch from the
  current branch and the pending changes, and never choosing major unless the user asks. Use this
  whenever the user asks to "bump the version", "increment the version", "release a new patch/minor",
  "sobe a versão", "incrementa a versão", "atualiza o número da versão", or when a commit or release
  workflow for a .NET repository needs the version raised as a preliminary step. Accepts an explicit
  level (major, minor, patch) or target version. Only edits version values: never commits, tags,
  pushes, or publishes. Not for upgrading NuGet packages (see nuget-dependency-audit) or the target
  framework / SDK version.
---

# .NET Bump Version

## Your role

Raise the project's version consistently, in the places this repository really uses, and by the
smallest level the evidence supports. The two failure modes that matter are updating some of the
places but not all of them, and inventing a versioning scheme the project doesn't have.

If the project's instructions (`CLAUDE.md`, `AGENTS.md`, contributing or release docs) state where
the version lives, which branch maps to which level, or when to bump, they override the defaults
below.

## Step 1 — Find where the version lives

Search the repository, ignoring `bin/`, `obj/`, and dependency folders:

- **MSBuild properties** in `Directory.Build.props`, other imported `.props`, and `.csproj`:
  `Version`, `VersionPrefix`, `VersionSuffix`, `AssemblyVersion`, `FileVersion`,
  `InformationalVersion`, `PackageVersion`; for MAUI apps, `ApplicationDisplayVersion` and
  `ApplicationVersion`.
- **Assembly attributes** in `AssemblyInfo.cs` or a shared file linked into several projects (for
  example `SharedAssemblyInfo.cs`): `AssemblyVersion`, `AssemblyFileVersion`,
  `AssemblyInformationalVersion`.
- **Versioning tools**, from package references and config files: Nerdbank.GitVersioning
  (`version.json`), MinVer, GitVersion (`GitVersion.yml`).
- **Mirrors** outside MSBuild: search for the current version string in front-end config files,
  `package.json`, Helm charts, installer manifests, and pipeline variables.

A matching string is only a candidate. Confirm that a mirror represents this application's version
(a dependency can easily share the number), and use `git log -p` on the version files to see which
files and fields earlier bumps changed together. That history is the best evidence of what the
project considers its version.

Then handle these cases before going on:

- **A tool computes the version.** With MinVer or GitVersion the number comes from Git history and
  tags, so there is normally no file to edit: say so, state the tag that would produce the next
  version, and don't create it. With Nerdbank.GitVersioning, edit the `version` field in
  `version.json`; when it holds only `major.minor`, the patch comes from the Git height, so a patch
  bump needs no edit.
- **Values disagree.** Fields that follow a stable pattern are intentional — for example, a library
  that keeps `AssemblyVersion` at `major.0.0.0` for binding compatibility while `Version` moves.
  Preserve the pattern. Values that should match and don't are a likely half-finished bump: stop,
  show each file with its value, and ask which is correct.
- **Several independent versions** (such as packages released separately): bump only those whose
  code changed, and ask if that mapping isn't clear.
- **No version anywhere** (the SDK default `1.0.0` applies): don't add one silently. Propose
  `<Version>` in `Directory.Build.props` and wait for the answer.

## Step 2 — Decide whether to bump

If the user asked for a specific level or version, that request settles it: skip to Step 4.

Otherwise look at `git status`, `git diff`, and `git diff --staged`. In a commit workflow, use the
scope of that commit.

- If nothing pending affects what gets shipped (only documentation, tests, CI, agent or editor
  configuration), don't bump, and say why.
- If the working tree already raises the version compared with `HEAD`, don't raise it again. Only
  when the pending changes call for a higher level than the one applied (a patch bump, then a new
  feature), recompute from the `HEAD` value.

## Step 3 — Choose the level

Use two signals:

1. **Branch** (`git branch --show-current`): `feature/*` or `feat/*` suggests **minor**; `bugfix/*`,
   `fix/*`, or `hotfix/*` suggests **patch**.
2. **Content of the diff**: a new capability (endpoint, screen, command, public member) suggests
   **minor**; a correction or adjustment to existing behavior suggests **patch**.

When they agree, or only one is informative, apply it without asking for a separate confirmation.
When they conflict, or neither is clear, ask the user to choose between minor and patch.

**Major** is never inferred. Apply it only when the user asks in this request. If the diff removes or
changes a public contract, point that out and let the user decide.

## Step 4 — Calculate and apply

| Level | From `X.Y.Z` | Result      |
|-------|--------------|-------------|
| Patch | `2.4.1`      | `2.4.2`     |
| Minor | `2.4.1`      | `2.5.0`     |
| Major | `2.4.1`      | `3.0.0`     |

- Keep each field's shape: a four-part `2.4.1.0` stays four-part with the fourth segment as the
  project uses it, and wildcards such as `2.4.*` stay wildcards.
- With `VersionPrefix`/`VersionSuffix`, change the prefix and leave the suffix. If the version is a
  prerelease (`2.5.0-beta.2`), ask whether the user wants the next prerelease or the stable release.
- When `Version` is set, it wins over `VersionPrefix`; edit the one that takes effect.
- A build counter such as MAUI's `ApplicationVersion` is an integer that increases on its own.
- Replace only the version value, preserving the file's encoding and line endings.

## Step 5 — Verify

Search again for the old version: any remaining occurrence is either a missed mirror or unrelated,
and you should know which. For SDK-style projects, confirm what MSBuild resolves:

```
dotnet msbuild <project.csproj> -t:GetAssemblyVersion -getProperty:Version,AssemblyVersion,FileVersion,InformationalVersion
```

The target matters, because the assembly versions derived from `Version` are empty without it.
`-getProperty` needs a .NET 8 SDK or later (the SDK in use, as `dotnet --version` reports it from
the repository, not the target framework). With an older SDK, such as one pinned by `global.json`,
check the source files instead and say in the report that MSBuild resolution was not verified; don't
change `global.json` or install an SDK to run the check. Where the attributes are written by hand
(`GenerateAssemblyInfo` disabled, or .NET Framework projects), this output doesn't reflect them:
check the source files instead.

## Step 6 — Report

State the old and new version, the level with the signal that decided it, and the files changed, for
example: `2.4.1 → 2.5.0 (minor, branch feature/export-report)`. If a commit workflow called this,
hand back the edited files so they go into the same commit as the change.

Committing, tagging, pushing, and publishing stay with the user or the calling workflow.
