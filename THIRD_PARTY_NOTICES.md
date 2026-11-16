# Third-party notices

This repository's own files are MIT-licensed (see `LICENSE`). Three tracked local/adapted skills remain under `skills/`, including work copied or adapted from other authors. External skills are fetched separately with the native `vercel-labs/skills` CLI. Their licenses are recorded here. The original provenance and license check against the ClawHub registry (`clawhub inspect`) and upstream repositories took place on **2026-10-22**. That historical check is separate from the three pinned upstream license checks dated **2026-11-03** below.

## Skills copied into `skills/`

| Skill | Source | License |
| :-- | :-- | :-- |
| `in-depth-research` | Adapted (v1.1.1) from the ClawHub skill of the same name by `@ivangdavila` | MIT-0 |
| `gog-tasks-handoff` | Adapted in this repository from the OpenClaw skill of the same name | MIT (this repository's `LICENSE`) |
| `yumi-persona` | `wei840222` | MIT |

MIT-0 does not require attribution; the authors are credited here anyway.

`skills/yumi-persona/references/channel-lore.md` summarises characters and storylines from the public YouTube channel 隨意畫 (<https://www.youtube.com/@Eassy_drawing>) for use as a reference. The underlying characters and videos belong to their creators; the summary is included as commentary and carries no claim over them.

## External skills restored by the native CLI

On **2026-11-03**, fetching changed from git submodules to `skills@1.7.6`. The committed, CLI-generated `skills-lock.json` pins 68 external skills: 64 to full commit SHAs and content hashes, plus `anydoc`, `codegraph`, `gitea`, and `gog` as ClawHub well-known pages. `anydoc` and `codegraph` left `skills/` on **2026-11-16**; `gitea` followed on the same day. Their tracked `SKILL.md` files matched the published archives (`anydoc` 1.0.0, `codegraph` 1.0.1, `gitea` 1.0.0); each archive also adds `skill-card.md`. `gog` is Peter Steinberger's (`steipete`) archive 1.0.0 from `https://clawhub.ai/steipete/skills/gog`; its skill card leaves the license field blank. Publishing a skill on ClawHub releases it under MIT-0. The lock records each page URL, the archive `sha256` digest, and the installed folder hash. `find-skills` was added on **2026-11-16** from `vercel-labs/skills` commit `af860243b8c68053b3b5151e3732b9322933674d`; that revision's root `LICENSE` is MIT, Copyright (c) 2026 Vercel, Inc. Later the same day the pin moved to default-branch HEAD `50894c1d98bc45ca1ab127213e59d6525065b5e7`, whose root `LICENSE` is the same MIT copyright. The copied OpenClaw `clawhub` skill is no longer tracked in `skills/`. Restored files live in the ignored project `.agents/skills/` directory and are not distributed as repository contents. The old `upstream/` directory was removed locally after native installation and verification that no old symlinks remained. The migrated local directories `skills/analyze`, `skills/compare`, `skills/cx`, `skills/diverge`, `skills/plan`, `skills/qmd`, `skills/synthesize`, and `skills/treemd` remain only as ignored historical data; this repository no longer tracks submodules or `.gitmodules`.

The original source and license records below are retained from the 2026-10-22 check; they were not all rechecked during this migration. Each upstream project's applicable license continues to govern its files; using the CLI does not grant additional rights. Two skills (`ponytail-audit` and `ponytail-review`) share one source repository. The five former local copies now fetched from `wei840222/omni-skills` were originally sourced from ClawHub author `@ivangdavila` under MIT-0. Until 2026-11-16, selected historical commits reproduced the former complete skill directories byte for byte. That day's refresh moved `compare` and `plan` onto the same default-branch HEAD already used by `analyze`, `diverge`, and `synthesize` (`1738240307a4ee79ef42d524948246ef09dc9e7e`). The full commit references are recorded in `skills-lock.json`.

`qmd`, `treemd`, and `cx` now use selected upstream skill versions rather than the former local adaptations. The old `cx` and `treemd` copies were authored/published by `@wei840222` through ClawHub under MIT-0; that attribution describes the earlier local versions, not the licenses of the replacement upstream repositories. The former local `qmd` was credited to `wei840222` under MIT. These historical source records remain here even though those local directories are no longer tracked. The root `LICENSE` files at the 2026-11-03 pins were checked that day; all three declared MIT. On **2026-11-16**, `qmd` and `treemd` moved to default-branch HEAD and were rechecked: both remain MIT, with the copyright lines in the table below. `cx` was already at HEAD `f88d792a79025fff21290b2095e8041497ce6163`.

All 25 Addy engineering skills use the same native CLI restore and global copy flow. On **2026-11-03** they were pinned to `addyosmani/agent-skills` commit `301b02b12bff98e4688e6984af6556802322bbde` (0.6.15), and the MIT label was checked against that package's `LICENSE`. On **2026-11-16** the pin moved to default-branch HEAD `39b723ceebf81474d0557c1fecd01eddab585563`. That revision's root `LICENSE` is still MIT, Copyright (c) 2025 Addy Osmani; the repository no longer publishes a root `package.json` version. Only the skill directories are restored; repo-level shared references are read from the exact pinned upstream revision when required and available. They are not silently added to or modified inside the restored skill payloads.

The Matt selection adds 11 user-selected skills and three support skills from `mattpocock/skills`, for 14 new entries. On **2026-11-03** those 14 were pinned to `4ae2317ddb22b046e26455e4f9c9b3aaaf62212d`, while `handoff` stayed at `5beb35b040e3de97e54fa9e386d7e42d15c295c2` because its two-file directory was byte-identical to that snapshot. The snapshot's `LICENSE` was checked that day: MIT, Copyright (c) 2026 Matt Pocock. On **2026-11-16** all 15, including `handoff`, moved to default-branch HEAD `5863806dd4e15c63174bee4e7515a4256792ecfa`; the root `LICENSE` is still that MIT copyright, and `handoff`'s folder hash is unchanged. The `pr` skill's metadata also credits Dex Horthy / Humanlayer's `show-me` skill; that metadata remains in the unmodified upstream payload.

| Source repository | Repository URL | License |
| :-- | :-- | :-- |
| `agent-skills` (all 25 skills, HEAD `39b723ce`) | <https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563> | MIT, Copyright (c) 2025 Addy Osmani |
| `qmd` | <https://github.com/wei840222/qmd> | MIT ([license at pinned revision](https://raw.githubusercontent.com/wei840222/qmd/8794e852212b230f64d429bb80012b98e30c4bc7/LICENSE)); copyright line at this pin is Copyright (c) 2024-2026 Tobi Lutke |
| `treemd` | <https://github.com/Epistates/treemd> | MIT ([license at pinned revision](https://raw.githubusercontent.com/Epistates/treemd/81c8ca865a4faf6b8f50b36c56907bbf28cb8b40/LICENSE)); Copyright (c) 2025 epistates, inc. |
| `cx` | <https://github.com/ind-igo/cx> | MIT ([license at pinned revision](https://raw.githubusercontent.com/ind-igo/cx/f88d792a79025fff21290b2095e8041497ce6163/LICENSE)) |
| `omni-skills` (`analyze`, `compare`, `diverge`, `plan`, `synthesize`) | <https://github.com/wei840222/omni-skills> | MIT-0; original ClawHub author `@ivangdavila` |
| `mattpocock-skills` (`handoff` plus 14 selected/support skills) | <https://github.com/mattpocock/skills> | MIT, Copyright (c) 2026 Matt Pocock |
| `i-have-adhd` | <https://github.com/ayghri/i-have-adhd> | MIT, Copyright (c) 2026 Ayoub Ghriss |
| `kubernetes-skill` | <https://github.com/LukasNiessen/kubernetes-skill> | MIT-style, Copyright 2025 Lukas Niessen |
| `ponytail` | <https://github.com/DietrichGebert/ponytail> | MIT, Copyright (c) 2026 DietrichGebert |
| `speak-human-tw` | <https://github.com/Raymondhou0917/speak-human-tw> | MIT, Copyright (c) 2026 Raymond Hou |
| `obsidian-skills` | <https://github.com/kepano/obsidian-skills> | MIT, Copyright (c) 2026 Steph Ango (@kepano) |
| `book-to-skill` | <https://github.com/virgiliojr94/book-to-skill> | MIT, Copyright (c) 2025 virgiliojr94 |
| `architecture-diagram-generator` | <https://github.com/Cocoon-AI/architecture-diagram-generator> | MIT, Copyright (c) 2025 Cocoon AI |
| `buddhist-method` | <https://github.com/nai0om/buddhist-method> | MIT, Copyright (c) 2026 Udomsak |
| `darwin-skill` | <https://github.com/alchaincyf/darwin-skill> | MIT, Copyright (c) 2026 alchaincyf |
| `freud-skill` | <https://github.com/alchaincyf/freud-skill> | MIT, Copyright (c) 2026 alchaincyf |
| `go-modern-guidelines` | <https://github.com/JetBrains/go-modern-guidelines> | Apache License 2.0 |
| `huashu-design` | <https://github.com/alchaincyf/huashu-design> | MIT, Copyright (c) 2026 alchaincyf |
| `nopua` | <https://github.com/wuji-labs/nopua> | MIT, Copyright (c) 2026 WUJI (wuji-labs) |
| `prompt-engineering-expert` | <https://github.com/TomsTools11/prompt-engineering-expert> | **No license declared upstream.** Fetched to machine-local ignored storage by the CLI; its contents are not distributed in this repository. This change does not establish permission to use or redistribute it. |
| `skills` (`find-skills`) | <https://github.com/vercel-labs/skills/tree/50894c1d98bc45ca1ab127213e59d6525065b5e7> | MIT, Copyright (c) 2026 Vercel, Inc. ([license at pinned revision](https://github.com/vercel-labs/skills/blob/50894c1d98bc45ca1ab127213e59d6525065b5e7/LICENSE)) |
