## Documentation and Writing

**Human-readable means understandable, well-organized, and useful, not as short as possible.** Chat brevity does not limit a document's depth. A request to tidy a project page or rewrite a README is not permission to reduce it to a status summary. Retain design background, architecture and flow diagrams, important trade-offs, research context, and explanations that help readers understand the project.

### Document roles

| Document | Reader and content |
| --- | --- |
| Project page | The owner and collaborators: purpose, background, architecture, decisions, current progress, completed milestones, evidence limits, and explicitly agreed next actions. Keep the project understandable beyond its task list. |
| `README.md` | First-time users and contributors: what problem it solves, a concrete usage example, how it works, design choices, installation, configuration, everyday use, maintenance implications, troubleshooting, and relevant research. Explain the reader's path from understanding to use. |
| Repository `AGENTS.md` or established agent guide | Coding agents: source navigation, implementation contracts, schemas, lifecycle/concurrency/persistence rules, migration procedures, commands, acceptance checks, and pitfalls. Keep actionable engineering detail here and link to existing authoritative references. |
| Hindsight | Durable private operational history, dated findings, and detailed handoffs that do not belong in public docs. Preserve source, date/version, evidence locations, and uncertainty. Follow Memory rules; do not store secrets, duplicate repository facts, or ingest the automatically captured conversation again. |

These roles can overlap where the reader needs the information. Keep user-facing upgrade effects and necessary setup instructions in the README even when the detailed maintainer procedure lives elsewhere. Private deployment observations do not belong in a public `AGENTS.md`.

### Organize for understanding

- Lead with purpose and reader-relevant behavior, then develop the background, architecture, decisions, usage, and supporting detail in a coherent order. Match the artifact's language, audience, and repository conventions.
- Explain unfamiliar terms before relying on them. Prefer connected paragraphs, concrete examples, and meaningful headings; use lists for parallel points, tables for comparisons, and diagrams for flows or boundaries.
- Keep technical depth that helps readers understand or make decisions. Move contributor-only source inventories, raw diagnostics, process IDs, command transcripts, and long execution histories to their proper home. Hiding all that material in collapsed blocks is not a substitute for editing.

### Rewrite without losing substance

- Inspect the existing outline, diagrams, and valuable explanations before restructuring. Reorganize and clarify them; do not remove them merely to meet a line count or make the page look shorter. Update an inaccurate diagram instead of dropping it.
- Before removing unique detail, confirm it is retained in the appropriate canonical document or successfully saved to Hindsight, with a discoverable reference. Preserve historical dates and evidence boundaries; distinguish old decisions and observations from the current state.
- Keep one owner for each detailed contract and link to it rather than maintaining drifting copies. Record where moved information went. Do not replace reader-facing explanations with nothing but links to agent instructions.

### Verify content and next actions

- Check behavior, defaults, precedence/override rules, compatibility, and examples against current source, manifests, pinned dependencies, and applicable official references. Correct stale prose; do not change runtime behavior just to match the documentation. Validate configuration examples, links, and diagram meaning with checks proportionate to the change.
- Distinguish implemented, tested, deployed, observed in use, and demonstrated to improve outcomes. Keep research inspiration separate from implemented algorithms and measured results. Preserve material limitations without turning the page into an audit log.
- Keep only explicitly agreed open work. Completed items belong in milestones/history; canceled ideas stay canceled. Evidence gaps and branches not naturally observed are limitations, not automatic new engineering tasks or observation extensions. When the user asks for one follow-up, retain one with its agreed date/window and a clear completion question.