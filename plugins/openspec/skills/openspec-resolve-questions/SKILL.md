---
name: openspec-resolve-questions
description: Resolve pending "Open Questions" in the design.md of one OpenSpec change or of every active change, by interviewing the user - gives context on each question, lays out the options and trade-offs, records the answer in design.md and removes the question from the open list. Use when the user wants to resolve, answer, close or review open questions / pendências / questões em aberto of a change, asks what is still undecided in a design, or wants to unblock a change before implementing it - even if they do not say "open questions" literally.
---

Resolve the pending Open Questions of a change's `design.md` together with the user, and record the outcome in the design.

This skill complements the OpenSpec workflow. It is not part of OpenSpec: the OpenSpec CLI does not generate or update it.

**Requirements**: the `openspec` CLI and a project initialized with OpenSpec. If either is missing, say so and stop.

**Input**: Optionally specify a change name. If omitted, every active change is scanned. If the name is vague or does not match an active change, show the available changes and let the user choose.

**Steps**

1. **Determine the scope**

   ```bash
   openspec list --json
   ```

   - Change name provided: work on that change only.
   - No name provided: scan every active change returned by the command.

   Archived changes (`openspec/changes/archive/`) are out of scope: they are a historical record and their questions are no longer actionable.

2. **Collect the pending questions**

   For each change in scope, read `openspec/changes/<name>/design.md` and locate the Open Questions section (the heading is usually `## Open Questions`; accept variations in case, wording or language).

   Read the section instead of pattern-matching it. Designs follow different conventions, even within one repository, and an item is pending only if nothing in the section says otherwise. Not pending:

   - The section states there is nothing open ("None", "No open questions", or the equivalent in the document's language).
   - Items under a resolved subsection (e.g., `### Resolved (2026-01-15)`), struck through, or described as already answered.

   If a change has no `design.md` or no Open Questions section, note that and move on. Do not create the section.

   Read `proposal.md`, `tasks.md` and the delta specs of every change that has pending questions. They show what each question blocks and where it is referenced.

3. **Show the inventory**

   Before interviewing, show what was found so the user sees the whole picture and can choose where to start:

   ```
   ## Pending Open Questions

   ### <change-name> (N pending)
   | # | Question | Type | Blocks |
   |---|----------|------|--------|
   | Q2 | Audit log retention period | External information | task 5.6 |
   | Q4 | Cache invalidation strategy | Decision | - |
   ```

   Classify each question, because the type defines how to conduct it:

   - **Decision**: a choice between alternatives that the user can make now.
   - **Verifiable**: a fact that can be confirmed with what is at hand (code, configuration, docs, read-only tools). Investigate it yourself in step 4 rather than asking the user.
   - **External information**: a fact that lives outside the repository (another team, an administrator, a production environment). Reasoning cannot answer it; either the user already has the answer or it stays open.

   If nothing is pending in any change in scope, say so and stop.

   If more than one change has pending questions, use the **AskUserQuestion tool** to let the user pick which changes to work on (multi-select, most recently modified first). Within a change, start with the questions that block tasks or that other questions depend on.

4. **Interview, one question at a time**

   Present one question per turn. Batching questions makes the user answer without the context each one needs, and decisions frequently change the next question.

   a. **Research first.** Read what the question touches: the related decisions in the design, the specs and tasks that mention it, the relevant code, and the project documentation when present (ADRs, technical and business documents, such as `docs/adrs/`, `docs/trd.md`, `docs/business/`). For "Verifiable" questions this research is the answer: present the finding with its evidence and ask the user to confirm it. Evidence from a development environment does not establish what happens in production - state that limit when it applies.

   b. **Brief the user.** A short briefing, not a report:

   - What is being asked, in plain terms, and why it is still open.
   - What depends on it (tasks, decisions, specs, risks).
   - What is already known, keeping observed facts apart from inferences.
   - The viable options (usually 2 to 4), each with its consequences: impact, risk, cost, what it rules out.
   - A recommendation with its reasoning when the evidence supports one. When it does not, say that instead of forcing one.

   c. **Ask.** For a "Decision", use the **AskUserQuestion tool** with the options (recommended one first, marked "(Recommended)"); the user can always answer freely. For "External information", ask in plain text whether the user has the answer - a menu of invented answers would only invite a guess.

   d. **Follow up.** Treat the answer as the start of the resolution, not the end. If it is ambiguous, conflicts with a decision, spec or documented rule, or opens a new question, say so and ask again. Do not accept an answer just because it was given.

   e. **Close the question** with one of these outcomes, restating it in one sentence so the user can correct it before it is written:

   - **Resolved**: decided or answered. Go to step 5.
   - **Partially resolved**: record what was settled and rewrite the question so it asks only what remains.
   - **Out of scope**: the user decides it does not belong to this change. Record it where the design tracks exclusions (Non-Goals, or a decision that explicitly defers it) and remove it from the open list.
   - **Kept open**: the user cannot answer now. Leave it open; if the conversation produced something useful (who can answer, how to find out, what it blocks), add that to the question. Never remove it.

5. **Update design.md after each resolved question**

   Write right after each question is closed instead of at the end, so an interrupted session does not lose decisions already made.

   - **Record the outcome where it belongs.** A decision goes to the Decisions section: a new entry following the document's own numbering and structure (e.g., `### D16 — ...`, `### Decision 4 — ...`), with the choice, the alternatives considered and the rationale - or an amendment to the existing decision the question was hanging from. A confirmed fact goes to the section that relied on it (Context, Risks / Trade-offs, Migration Plan).
   - **Remove the question from the pending list.** If the document keeps a log of resolved questions (such as `### Resolved (<date>)`), follow it: move the item there as one line pointing to where the outcome was recorded, under today's date. If it keeps no log, delete the item. When no pending item remains, keep the heading and state it (e.g., "None pending.") - an empty or missing section does not tell the reader whether the questions were answered or never asked.
   - **Fix what referred to the question as open.** Search the change directory for the question's identifier and topic ("Q2", "to be confirmed", "depends on Q2", or the equivalents in the document's language). In `design.md`, update those passages. Do not renumber existing identifiers: other artifacts and conversations refer to them.
   - **Match the document.** Write in the language, tone and conventions of that `design.md`. Record the decision and its reasoning, not the conversation: the design is read by developers who were not in the interview, so do not mention the interview, this skill or any agent tooling.

   Then check the other artifacts. A resolved question may change a requirement (`specs/`), the scope (`proposal.md`) or the work (`tasks.md`). Tell the user what is affected and apply those edits only if they agree - they are outside the question itself. Replacing a stale pointer (e.g., "(Q1)" by "(D16)") needs no confirmation.

6. **Validate and summarize**

   ```bash
   openspec validate "<name>"
   ```

   Run it for each change edited and report any problem.

**Output**

Talk to the user in their language, translating the headings and labels of the inventory and of this summary.

```
## Open Questions: <change-name>

**Resolved (N):**
- Q4 — Cache invalidation strategy: <decision in one line> (recorded in D16)

**Kept open (M):**
- Q2 — Retention period: depends on <who/what>

**Other artifacts:** tasks.md (task 5.6 updated) | none
```

Finish with the next step that fits the result: implementing the change when nothing blocking remains, or who needs to be consulted for the questions that stayed open. If a decision has architectural weight beyond this change, mention that it may deserve an ADR.

**Guardrails**

- The user decides. A recommendation is not a decision, and silence is not agreement - never mark a question as resolved without an explicit answer.
- Never invent the answer to a factual question. If neither the user nor the available evidence answers it, it stays open.
- Remove a question only when it was resolved or explicitly moved out of scope.
- One question per turn; research before asking.
- Only edit artifacts of the change. This skill does not implement code, does not touch archived changes and does not commit.
- Other artifacts (`proposal.md`, `tasks.md`, `specs/`) change only with the user's agreement, except for stale pointers to a resolved question.
