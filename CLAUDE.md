# CLAUDE.md

Guide for Claude Code in this repository.

## About this repository

This is the **Vitor Soluções** plugin marketplace for Claude Code, following the official plugin
marketplace format. Each domain is an independent plugin that can contain skills, agents, hooks,
and commands.

It ships with a local catalog site (Astro, in `catalog/`) that is a **pure projection** of the
repo's files — adding a plugin/skill/doc updates the catalog on the next build, with no duplicated
content.

## Structure

```
.
├── .claude-plugin/marketplace.json   # plugin registry
├── plugins/<domain>/
│   ├── .claude-plugin/plugin.json    # plugin manifest (name, version, description, author)
│   ├── skills/<skill>/SKILL.md       # skills (instructions the agent follows)
│   └── docs/<skill>.md               # catalog documentation for the skill
└── catalog/                          # local catalog site (Astro) — pure projection of the repo
```

## Skill format

`SKILL.md` with minimal frontmatter (`name`, `description`). Version/author live in `plugin.json`
and `marketplace.json`. The documentation shown in the catalog comes from `docs/<skill>.md`: it
must start with an H1 (`# Title`); the first paragraph after it becomes the card blurb, and the
whole file becomes the detail page.

## Rules

- Skills live in `plugins/<domain>/skills/<name>/SKILL.md`; docs live in `plugins/<domain>/docs/<name>.md`.
- Version/author metadata lives in the domain's `plugin.json`.
- New skills go inside their corresponding plugin/domain.
- **A skill's name is unique across the entire repository** — the catalog uses the name as the URL
  (`/skills/<name>`), and the loader deliberately breaks the build on a duplicate between plugins.
- Every plugin listed in `marketplace.json` needs a matching folder with a `plugin.json`.
- Write all documentation, skill instructions, and code comments in English. Eval fixtures
  (`evals/evals.json`) are the one exception — they may stay in whatever language matches the
  real-world scenario they test.
- **This repository is public. Never commit identifiable data.** Eval fixtures, docs, and examples
  must not contain real client/partner/employer names, real local or network paths, internal
  identifiers from private codebases (namespaces, class/table/enum names), hostnames, URLs of
  internal systems, credentials, or personal data. Use invented placeholders (`Acme.Integracao`,
  "the partner") that keep the scenario realistic without identifying anyone.

## Current plugins

- **docs** — the documentation domain. See `plugins/docs/`. Skills:
  - `business` — generates business-facing documentation from a source code
    repository: business rules, processes, and integrations explained in plain language, without
    code or technical tables.
  - `adr` — architecture decision records.
  - `prd` — product requirements documents.
  - `trd` — technical requirements documents.

Any new documentation-related skill belongs to this plugin instead of a new domain.

- **ideation** — the pre-decision exploration domain. See `plugins/ideation/`. Skills:
  - `brainstorm` — explores multiple distinct ideas or options around a topic before any
    decision has been made, without writing files. Once an idea is settled, the user moves it
    into the `docs` plugin (`adr` or `prd`) to formalize it.

Any new ideation/exploration skill (divergent, pre-decision) belongs to this plugin instead of `docs`.

- **dotnet** — the .NET domain. See `plugins/dotnet/`. Skills:
  - `minimal-api-scaffold` — scaffolds a brand-new ASP.NET Core Minimal API project via the
    `dotnet` CLI, following current Microsoft and community best practices for the SDK version
    actually installed. Checks the environment first, asks about persistence/auth/documentation/
    versioning before generating, and validates the result with `dotnet build`.
  - `mvc-scaffold` — scaffolds a brand-new ASP.NET Core MVC project via the `dotnet` CLI. Asks
    for the target framework (.NET 10 or .NET 11), the structure (Clean Architecture or single
    project), persistence, authentication, and the optional deliverables (xUnit tests, Dockerfile,
    health checks). Always applies a security baseline (global antiforgery, nonce-based Content
    Security Policy, no inline CSS or JavaScript) and validates by building, testing, and
    requesting the running application.
  - `ef-migration-safety-review` — static-analysis review of the most recently generated EF Core
    migration for operational risk (missing defaults on new NOT NULL columns, irreversible drops,
    disguised renames, incomplete Down() rollback, blocking index creation) before it's applied to
    a real database. Never connects to a database, never edits the migration, never applies it —
    read-only and advisory.
  - `aspnet-observability-setup` — adds vendor-neutral observability (structured logging,
    distributed tracing, metrics via OpenTelemetry + OTLP) to an existing ASP.NET Core project.
    Detects existing instrumentation first and only completes what's missing; never hardcodes a
    specific backend, vendor SDK, endpoint, or credential.
  - `ef-core-query-performance-review` — evidence-graded diagnosis of EF Core/LINQ query
    performance for a query/method the user points to (never scans a project unprompted). Every
    finding is labeled Observed/Hypothesis/Risk/Recommendation; falls back to a disposable SQLite
    in-memory context only when static analysis can't confirm a hypothesis (e.g. N+1), always
    flagged as not equivalent to the project's real provider. Never edits code directly.
  - `appsettings-secrets-audit` — audits appsettings*.json/launchSettings.json for hardcoded
    secrets and insecure configuration, cross-referencing every finding against git tracking
    status (tracked vs. gitignored/local-only) before classifying it as real exposure risk.
    Evidence-graded (Observed/Hypothesis/Risk/Recommendation); read-only and advisory.
  - `nuget-dependency-audit` — audits NuGet dependencies (including transitive) for known
    vulnerabilities, deprecated packages, and outdated versions using the dotnet CLI's native
    `dotnet list package --vulnerable/--deprecated/--outdated` — no external API calls. Severity
    reported exactly as the CLI gives it; a clean result is reported as "no known advisories at
    the time of the check," never as a safety guarantee. Read-only and advisory.
  - `clean-architecture-audit` — audits an existing .NET solution against Clean Architecture's
    dependency rule, building the layer map from the real `.csproj` project/package reference
    graph and sampled code — never from folder or project names. Flags inner-to-outer layer
    references, EF Core types leaking outside Infrastructure, and business logic misplaced in
    Presentation. Read-only and advisory; never edits, moves, or restructures a file.
  - `netarchtest-guard-scaffold` — generates a dedicated architecture test project
    (NetArchTest.Rules, or the current best-maintained equivalent) inside an existing solution, so
    a Clean Architecture dependency-rule regression fails the build automatically. Detects the
    solution's real layer names and confirms the rule scope with the user before writing anything.
    The one Clean-Architecture-focused skill in this plugin that writes to the repository; always
    validates with `dotnet build`/`dotnet test`.
  - `dotnet-bump-version` — increments a .NET project's version in every place the repository
    keeps it (MSBuild properties, assembly attributes, `version.json`, mirror files), choosing
    minor or patch from the branch and the pending changes and never major unless asked. Stops on
    inconsistent values; only edits, never commits, tags, or publishes.

Any new .NET-focused skill belongs to this plugin instead of a new domain.

- **ai** — the AI-tooling domain: meta-skills for engineering the AI tooling itself, as
  opposed to skills that produce project deliverables (docs, .NET code, etc.). See
  `plugins/ai/`. Skills:
  - `agent-creator` — creates, reviews, refactors, and validates Claude Code
    agents/subagents. Checks first whether a request actually needs an agent at all
    (versus project instructions, `CLAUDE.md`, a skill, a command, a hook, an MCP tool, or
    an existing agent), and only designs/writes an agent when that's genuinely the right
    mechanism — covering responsibility scope, delegation description quality, least-
    privilege tool selection, model choice, autonomy boundaries, output contracts, overlap
    with other agents, and common anti-patterns (overly generic agents, duplicated
    responsibilities, duplicated skills, excessive tool grants, circular delegation, and
    more).
  - `harness-*` — twelve generic skills that prepare a repository for AI coding agents, one per
    concern, each with per-stack packs under `references/stacks/` (.NET and Python today; a new
    language is one new file per skill). Every skill works on its own:
    - `harness-setup` — read-only assessment of the repository and an ordered adoption plan that
      hands off to the others.
    - `harness-reproducibility` — pinned toolchain and locked dependencies.
    - `harness-sensors` — makes correctness, type, and security checks fail the build
      (strict or gradual).
    - `harness-code-style` — style verified by a tool that fails on violation.
    - `harness-banned-apis` — "do not use X, use Y" policies as failing checks.
    - `harness-test-baseline` — checks that the test command means something (not empty, not
      all skipped).
    - `harness-architecture-guard` — dependency rules between modules checked automatically.
    - `harness-agent-guide` — accurate agent instructions and a definition of done.
    - `harness-permissions` — project-level allow/ask/deny rules for the agent.
    - `harness-hooks` — creates run-time hooks (done criteria, protected files, suppressions,
      risky commands); ships a tested stdlib-only script.
    - `harness-ci-pipeline` — CI that repeats the local definition of done and keeps evidence
      (GitHub Actions and Azure Pipelines).
    - `harness-sensor-probe` — proves the checks fire by planting defects in a throwaway copy.

Any new AI-tooling/meta skill (agent engineering, and similar meta-concerns as they arise)
belongs to this plugin instead of a new domain.

- **security** — security investigation and protective guidance. See `plugins/security/`. Skills:
  - `job-scam-investigator` — evidence-led assessment of job advertisements, recruiter messages,
    and hiring processes. Uses passive independent verification, separate risk/confidence labels,
    exposure triage, and an optional offline Python indicator extractor. Never contacts suspects,
    executes suspect files, probes infrastructure, or publishes personal evidence.

New security investigation skills belong to this domain. Run the helper tests from
`plugins/security/skills/job-scam-investigator` with `python -m unittest discover -s tests -v`.

- **devenv** — the development-environment domain: skills that prepare the developer's local
  environment. See `plugins/devenv/`. Skills:
  - `devcontainer-scaffold` — creates, reviews, or retrofits a Dev Container with Docker Compose
    and a non-interactive `scripts/dev` CLI (plus a PowerShell wrapper) from templates in
    `assets/`, for .NET, Node/TypeScript, Python, and Go with an optional PostgreSQL or SQL Server
    database. Stops when a project can't build on Linux containers, never runs an existing
    configuration before reading it, never writes real secrets, and changes an existing
    environment only after the user approves the plan. Templates must keep LF line endings
    (enforced by `.gitattributes`).

Any new local-development-environment skill belongs to this plugin instead of a new domain.

- **ticket-engineering** — the support-ticket domain: skills a developer runs from inside a
  codebase when picking up a ticket. Agnostic to the ticket system (no vendor or tool name is
  assumed — the ticket is read through whatever ticket tool the session exposes, or from pasted
  text) and to the stack. Every skill is read-only and stateless: no files written, nothing saved
  to memory; each one ends with a fixed-format block in the conversation that the next one picks
  up. See `plugins/ticket-engineering/`. Skills:
  - `ticket-triage` — router: classifies the ticket by content (incident, question, improvement,
    request), judges completeness, points to the likely area of the code, and names the next step.
  - `ticket-investigation` — facts only, each with a file:line reference; lists what is not
    verifiable from the repository; never concludes a cause.
  - `ticket-diagnosis` — type-aware conclusion graded Observed/Hypothesis/Risk/Recommendation,
    with confidence stated as confirmed, probable, or inconclusive; never applies a fix.
  - `ticket-response` — requester-facing draft (clarification request, answer, status update,
    resolution) free of internal detail; posts through a ticket tool only when the developer asks
    and after explicit confirmation of text, destination, and visibility.

  Eval fixtures shared by the four skills live in `plugins/ticket-engineering/fixtures/` (the same
  invented domain in two stacks) and are referenced from each `evals.json` via `files`. They
  contain intentional, unmarked mismatches between documented and implemented behavior — do not
  fix them. Eval prompts use ticket ids in the `DEMO-<n>` form so a run can never match a real
  ticket.

Any new ticket-handling skill belongs to this plugin instead of a new domain.

- **media** — the visual-asset domain: skills that produce images and other media files. See
  `plugins/media/`. Skills:
  - `codex-image-generation` — generates and edits raster images through the Codex CLI's built-in
    image tool, using the user's ChatGPT sign-in and configuration. Never uses an API key or an
    image API, runs Codex in a read-only sandbox, collects only the files of its own session, and
    never overwrites a file. Ships a stdlib-only script (Pillow optional, for resizing) tested
    against a fake `codex`, so the tests consume no plan usage. Run them from
    `plugins/media/skills/codex-image-generation` with `python -m unittest discover -s tests -v`.

Any new media-producing skill belongs to this plugin instead of a new domain.

- **openspec** — the OpenSpec companion domain: skills that complement the OpenSpec workflow,
  maintained here and not generated by the OpenSpec CLI. See `plugins/openspec/`. Skills:
  - `openspec-resolve-questions` — resolves the pending Open Questions of a change's `design.md`
    (one change or every active one) by interviewing the user one question at a time, records each
    answer in the design, and validates the edited change. Never marks a question resolved without
    an explicit answer, changes the other artifacts only with the user's agreement (apart from
    stale references), never implements code or touches archived changes. Requires the `openspec`
    CLI.

Any new skill that extends the OpenSpec workflow belongs to this plugin instead of a new domain.
