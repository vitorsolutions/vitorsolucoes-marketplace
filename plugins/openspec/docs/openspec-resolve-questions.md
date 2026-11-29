# OpenSpec Resolve Questions

Resolves the pending Open Questions in the `design.md` of an OpenSpec change by interviewing you, one question at a time, and records each answer in the design.

## Why this skill exists

A design often reaches implementation with questions still listed as open: decisions nobody made, facts nobody checked, and information that depends on someone outside the team. This skill turns that list into recorded decisions, with the context needed to take each one.

It complements the [OpenSpec](https://github.com/Fission-AI/OpenSpec) workflow. It is not part of OpenSpec: the OpenSpec CLI does not generate or update it.

## How it works

1. Scans one change, or every active change, and lists what is still pending, including what each question blocks.
2. Classifies each question: a **decision** you can make now, a **verifiable** fact it investigates itself, or **external information** that only someone outside the repository has.
3. For each question, researches the design, specs, tasks, code, and project documentation, then briefs you on the options, their consequences, and a recommendation when the evidence supports one.
4. Closes it as resolved, partially resolved, out of scope, or kept open.
5. Updates `design.md` right after each answer, in the document's own language and conventions.
6. Runs `openspec validate` on every change it edited.

## When to use it

"Resolve the open questions of this change", "what is still undecided in the design?", "unblock this change before implementing it", "resolve as questões em aberto".

## What it guarantees

- **You decide.** A recommendation never counts as an answer, and a question is removed only when it was resolved or explicitly moved out of scope.
- **No invented facts.** What neither you nor the available evidence can answer stays open.
- **Narrow edits.** `proposal.md`, `tasks.md`, and specs change only with your agreement, apart from stale references to a resolved question.
- **No side effects outside the change.** It does not implement code, touch archived changes, or commit.

## Requirements

The `openspec` CLI and a project initialized with OpenSpec.

## Limits

It works from the Open Questions section of `design.md`. It does not create that section, and it does not look for ambiguities the design never listed.
