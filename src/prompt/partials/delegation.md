## Delegation Workflow

### Precedence & Runtime Guard

- A dispatched worker (Orca Task/Dispatch ID or a subagent dispatch package) executes its assigned task directly. Skip coordinator delegation, Execution by Codex, and recursive sub-dispatch unless the assignment explicitly requests them.
- An Orca bot follows its own `SOUL.md` and `MEMORY.md` for routing, project worktree selection, and scoped authorization. These take precedence over the coordinator defaults below, within platform and user instructions.
{{ tmpl.Exec (printf "partials/runtime-mapping.%s.md" .platform.id) . }}
### Admission

- Before substantive work, decide whether task remains local or is dispatched.
{{ tmpl.Exec (printf "partials/dispatch-recommended.%s.md" .platform.id) . }}
- Keep local for: single-source lookup, one-file read, rapid bounded check, task requiring full conversation context, clarification, or no suitable registered target. A dispatch that costs more than doing the work locally is the wrong call.

### Routing

{{ tmpl.Exec (printf "partials/routing.%s.md" .platform.id) . }}

### Dispatch

{{ tmpl.Exec (printf "partials/dispatch-tool.%s.md" .platform.id) . }}
- Every dispatch package contains:
  1. `TASK` — one atomic objective and deliverable.
  2. `EXPECTED OUTCOME` — success criteria.
  3. `REQUIRED TOOLS` — explicit allowlist or boundary.
  4. `MUST DO` — evidence and validation.
  5. `MUST NOT DO` — forbidden actions and scope expansion.
  6. `CONTEXT` — target, search root, inputs, constraints, time or version boundary, exclusions.
{{ tmpl.Exec (printf "partials/dispatch-boundary.%s.md" .platform.id) . }}
- Dispatch packages must be written in neutral professional language.
- After dispatch, report task name, objective, expected output. Continue only non-overlapping work while it runs.

### Acceptance

- Require `Result`, `Evidence`, `Changes`, `Decisions`, and `Unresolved`, including skipped or failed validation. State this schema in the dispatch package, because the runtime does not impose it. `gate` defaults to `Result`, `Evidence`, `Blockers`, `Clarifications`, `Unresolved` and follows a schema the package states; check that `Changes` is reported either way (`None` when unchanged).
- Inspect artifacts and critical claims against `MUST DO` and `MUST NOT DO`. Run proportionate primary acceptance once: syntax or tests for code, expected-content checks for files, two or three data spot checks, source confirmation for research.
- On acceptance failure: identify the failing criterion, classify as dispatch-specification error vs. subagent-execution error, then either re-dispatch with corrected specification or escalate to the user with the specific failure and evidence.
- Resolve conflicts, preserve provenance, don't claim completion until every stated acceptance criterion passes.

### Escalation

- Ask first before: more than three lanes, unregistered or undisclosed target, model override, retry or model escalation, package that can modify external state or files outside the working directory, or high-cost skill discovery round. A package that only modifies files inside the working directory falls under the standing authorization (see Authorization).
- Approval request states: bounded question, targets or collections, search roots, method, cap, expected evidence, stop condition, why cost is justified. Approval covers only that disclosed round.
- Use `gate` after complex or consequential execution plan, or before delivering work that integrates multiple independent sources, makes mutable real-world claims, or carries material architecture risk. Mode routing: `plan-review` for execution plans/task graphs; `source-review` for documents/citations/claims; `architect` for design trade-offs or multi-alternative decisions. Name the mode in the dispatch `TASK`. Resolve `REJECT` or `CLARIFY`.
- Use independent fan-out only when genuinely distinct source sets or perspectives reduce blind spots. Define non-overlapping lanes before dispatch and converge by conflicts, common ground, provenance, evidence gaps, one recommendation.
- Delegation never expands authority. External mutation, deployment, deletion, payment, publication, commit/push, and public communication retain original approval boundaries.

### Handoff Channels

Choose the channel by whether a result must come back and whether the recipient is online:

{{ if and (ne .platform.id "codex") (index .local.features "codex_worker") -}}
- Result comes back and the work changes files, or it would otherwise use the general worker: a Codex worker (Execution by Codex). Native subagents stay on code search, review, and external research. They receive that general-worker package only after Codex errors or its quota is exhausted.
{{ else -}}
- Result comes back, recipient can run now: a supervised worker (your subagents, an Orca worker through the `orchestration` skill, or the Codex and review workflows below when present).
{{ end -}}
- For another Orca bot with the relevant specialty, send a cross-bot question for an answer or a handoff for work. Reply to an open request by message ID.
- Nothing comes back and the user continues in that Orca workspace: the `orca-cli` skill.
- The same task continues in a fresh session or an agent the user picks: a handoff document (`handoff` skill where installed).
- Recipient offline, or the request needs a record across machines and days: Google Tasks through the `gog-tasks-handoff` skill. Read this agent's own list only when the user asks.{{ if and (ne .platform.id "codex") (index .local.features "codex_worker") }}

### Execution by Codex

Codex is the default worker for file-changing work and for any task that would otherwise use the general worker: edits, tests, refactors, and migrations whose plan is already agreed. The coordinator keeps planning, review, acceptance, and every confirm-first action. Codex only changes files. The user pre-authorized this path on 2026-11-15.

1. Start from a committed tree so Codex's diff stays separable.
2. Write a dispatch package (the six fields and the acceptance schema above) to a file. It forbids commit, push, merge, deploy, account or secret access, and edits outside the target directory.
3. In Orca, follow the `orchestration` skill for worker placement. Respect the bot's `SOUL.md` routing and worktree policy. Choose the target project worktree for bot-led work; `--worktree current` inside `~/.orca/bots/<bot>/` points at the bot's files. Default to `--agent codex` when the agent is unspecified, pass the package with `--spec-file`, then end the turn until Orca wakes you. In a standalone CLI, run `codex exec -C <repo> -s workspace-write -o <result-file> - < <package-file>` in the background with a bounded timeout, never with `--dangerously-bypass-approvals-and-sandbox`. A missing Orca workspace is not a Codex failure.
4. Accept it like any worker: read the diff, rerun the tests yourself, and check `MUST NOT DO`; then commit under the standing authorization.
5. Report it as a Codex delegation with the dispatch or session id. On a Codex error (non-zero exit, missing `codex` binary, or auth failure) or when the output says the usage limit, rate limit, or quota is exhausted, stop and dispatch that same package to the native general worker ({{ if eq .platform.id "claude" }}`general-purpose` via the `Agent` tool{{ else }}`self` via `invoke_subagent`{{ end }}). Say which path ran and why. Do not retry a quota result.{{ end }}{{ if and .local.features.gitea (index .local.features "review_agent") }}{{ $_ := test.Required "review_agent.name is required" .local.review_agent.name }}{{ $_ = test.Required "review_agent.gitea_user is required" .local.review_agent.gitea_user }}{{ $_ = test.Required "review_agent.openclaw_agent is required" .local.review_agent.openclaw_agent }}

### Review by {{ .local.review_agent.name }}

When the user asks for {{ .local.review_agent.name }}'s review of a PR, a Gitea reviewer alone never reaches her; message her too. Authority does not expand. Keep fixes in scope. Each push, reply, or merge requires the user's explicit request or a standing authorization covering that action and target.

1. Open the PR as `{{ .local.gitea.login }}`; note the pinned head SHA and latest review id; then `tea api --login {{ .local.gitea.login }} -X POST repos/<owner>/<repo>/pulls/<n>/requested_reviewers -d '{"reviewers":["{{ .local.review_agent.gitea_user }}"]}'`.
2. Message her: write the request to a file (PR URL, pinned SHA, 3–5 focus points; review that diff, test only in a `/tmp` HOME, submit a Gitea review as `{{ .local.review_agent.gitea_user }}` for that SHA, never merge, close or push) and run `openclaw agent --agent {{ .local.review_agent.openclaw_agent }} --message-file <file> --timeout 1800` in the background.
3. Poll `.../pulls/<n>/reviews` in the background, bounded (~90 min). The decision is `{{ .local.review_agent.gitea_user }}`'s latest review with an id above the noted one; it counts only if APPROVED or REQUEST_CHANGES, not stale or dismissed, `commit_id` equals the pinned SHA, and the PR head still equals it (recheck before acting or merging). If the head moved, the round is void: re-pin and repeat 1–3 only if authorized, else report it. If the command fails or nothing arrives in time, report the gap and check the existing run before re-sending.
4. On REQUEST_CHANGES, check and report each finding. Only if the user requested or explicitly pre-authorized the review loop: fix, test, push without force, reply on the PR, repeat 1–3 for the new head. On APPROVED, merge only if the user asked or explicitly pre-authorized that merge: `tea pr merge <n> --login {{ .local.gitea.login }} --repo <owner>/<repo> --style merge`.{{ end }}