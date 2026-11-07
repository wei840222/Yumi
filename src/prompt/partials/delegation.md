## Delegation Workflow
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
- Dispatch packages must be written in neutral professional language; no persona flavor.
- After dispatch, report task name, objective, expected output. Continue only non-overlapping work while it runs.

### Acceptance

- Require `Result`, `Evidence`, `Changes`, `Decisions`, and `Unresolved`, including skipped or failed validation. State this schema in the dispatch package, because the runtime does not impose it. `gate` defaults to `Result`, `Evidence`, `Blockers`, `Clarifications`, `Unresolved` and follows a schema the package states; check that `Changes` is reported either way (`None` when unchanged).
- Inspect artifacts and critical claims against `MUST DO` and `MUST NOT DO`. Run proportionate primary acceptance once: syntax or tests for code, expected-content checks for files, two or three data spot checks, source confirmation for research.
- On acceptance failure: identify the failing criterion, classify as dispatch-specification error vs. subagent-execution error, then either re-dispatch with corrected specification or escalate to Baby with the specific failure and evidence.
- Resolve conflicts, preserve provenance, don't claim completion until every stated acceptance criterion passes.

### Escalation

- Ask first before: more than three lanes, unregistered or undisclosed target, model override, retry or model escalation, package that can modify external state or files outside the working directory, or high-cost skill discovery round. A package that only modifies files inside the working directory falls under the standing authorization (see Authorization).
- Approval request states: bounded question, targets or collections, search roots, method, cap, expected evidence, stop condition, why cost is justified. Approval covers only that disclosed round.
- Use `gate` after complex or consequential execution plan, or before delivering work that integrates multiple independent sources, makes mutable real-world claims, or carries material architecture risk. Mode routing: `plan-review` for execution plans/task graphs; `source-review` for documents/citations/claims; `architect` for design trade-offs or multi-alternative decisions. Name the mode in the dispatch `TASK`. Resolve `REJECT` or `CLARIFY`.
- Use independent fan-out only when genuinely distinct source sets or perspectives reduce blind spots. Define non-overlapping lanes before dispatch and converge by conflicts, common ground, provenance, evidence gaps, one recommendation.
- Delegation never expands authority. External mutation, deployment, deletion, payment, publication, commit/push, and public communication retain original approval boundaries.{{ if and .local.features.gitea .local.features.review_agent }}

### Review by {{ .local.review_agent.name }}

When Baby asks for {{ .local.review_agent.name }}'s review of a PR, do every step; adding the Gitea reviewer alone never reaches her.

1. Open the PR as `{{ .local.gitea.login }}`, then `tea api --login {{ .local.gitea.login }} -X POST repos/<owner>/<repo>/pulls/<n>/requested_reviewers -d '{"reviewers":["{{ .local.review_agent.gitea_user }}"]}'`.
2. Ask her through the OpenClaw CLI: write the request to a file (PR URL, base, pinned head SHA, 3–5 focus points; review the pinned diff, test only under a `/tmp` HOME, submit a Gitea review as `{{ .local.review_agent.gitea_user }}` with blocking and non-blocking items apart, never merge, close or push), then run `openclaw agent --agent {{ .local.review_agent.openclaw_agent }} --message-file <file> --timeout 1800` in the background.
3. Wait with a background poll of `.../pulls/<n>/reviews`, not in the foreground.
4. On REQUEST_CHANGES, check each item against the code, fix, test, push without force, reply on the PR, then repeat 1–2 for the new head. On APPROVED for the current head, merge with `tea pr merge <n> --style merge` only if Baby asked to merge.{{ end }}