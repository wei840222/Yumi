# Third-party notices

This repository's own files are MIT-licensed (see `LICENSE`). Six tracked local/adapted skills remain under `skills/`, including work copied or adapted from other authors. External skills are fetched separately with the native `vercel-labs/skills` CLI. Their licenses are recorded here. The original provenance and license check against the ClawHub registry (`clawhub inspect`) and upstream repositories took place on **2026-10-22**. That historical check is separate from the three pinned upstream license checks dated **2026-11-03** below.

## Skills copied into `skills/`

| Skill | Source | License |
| :-- | :-- | :-- |
| `in-depth-research` | Adapted (v1.1.1) from the ClawHub skill of the same name by `@ivangdavila` | MIT-0 |
| `clawhub` | [`openclaw/openclaw`](https://github.com/openclaw/openclaw), `skills/clawhub` (identical copy) | MIT, Copyright (c) 2026 OpenClaw Foundation (text below) |
| `anydoc`, `codegraph`, `gitea` | ClawHub, `@wei840222` (this repository's author) | MIT-0 |
| `yumi-persona` | `wei840222` | MIT |

MIT-0 does not require attribution; the authors are credited here anyway.

`skills/yumi-persona/references/channel-lore.md` summarises characters and storylines from the public YouTube channel 隨意畫 (<https://www.youtube.com/@Eassy_drawing>) for use as a reference. The underlying characters and videos belong to their creators; the summary is included as commentary and carries no claim over them.

## External skills restored by the native CLI

On **2026-11-03**, fetching changed from git submodules to `skills@1.7.6`. The committed, CLI-generated `skills-lock.json` pins 63 external skills to full commit SHAs and content hashes. Restored files live in the ignored project `.agents/skills/` directory and are not distributed as repository contents. The old `upstream/` directory was removed locally after native installation and verification that no old symlinks remained. The migrated local directories `skills/analyze`, `skills/compare`, `skills/cx`, `skills/diverge`, `skills/plan`, `skills/qmd`, `skills/synthesize`, and `skills/treemd` remain only as ignored historical data; this repository no longer tracks submodules or `.gitmodules`.

The original source and license records below are retained from the 2026-10-22 check; they were not all rechecked during this migration. Each upstream project's applicable license continues to govern its files; using the CLI does not grant additional rights. Two skills (`ponytail-audit` and `ponytail-review`) share one source repository. The five former local copies now fetched from `wei840222/omni-skills` were originally sourced from ClawHub author `@ivangdavila` under MIT-0. Their selected historical commits reproduce the former complete skill directories byte for byte, including metadata; this changes fetching without upgrading those skill contents. The full commit references are recorded in `skills-lock.json`.

`qmd`, `treemd`, and `cx` now use selected upstream skill versions rather than the former local adaptations. The old `cx` and `treemd` copies were authored/published by `@wei840222` through ClawHub under MIT-0; that attribution describes the earlier local versions, not the licenses of the replacement upstream repositories. The former local `qmd` was credited to `wei840222` under MIT. These historical source records remain here even though those local directories are no longer tracked. The root `LICENSE` files at the three new pinned revisions were checked on **2026-11-03**; all three declare MIT, as linked below.

All 25 Addy engineering skills now use the same native CLI restore and global copy flow, pinned to `addyosmani/agent-skills` commit `301b02b12bff98e4688e6984af6556802322bbde` (0.6.15). The MIT label below was checked against the existing 0.6.15 package's `LICENSE` on **2026-11-03**. Only the skill directories are restored; repo-level shared references are read from the exact pinned upstream revision when required and available. They are not silently added to or modified inside the restored skill payloads.

The Matt selection adds 11 user-selected skills and three support skills from `mattpocock/skills` commit `4ae2317ddb22b046e26455e4f9c9b3aaaf62212d`, for 14 new entries. The already-installed `handoff` keeps its original `5beb35b040e3de97e54fa9e386d7e42d15c295c2` reference because its complete two-file directory is byte-identical to the selected snapshot. The selected snapshot's `LICENSE` was checked on **2026-11-03**: MIT, Copyright (c) 2026 Matt Pocock. The `pr` skill's metadata also credits Dex Horthy / Humanlayer's `show-me` skill; that metadata remains in the unmodified upstream payload.

| Source repository | Repository URL | License |
| :-- | :-- | :-- |
| `agent-skills` (all 25 skills, 0.6.15) | <https://github.com/addyosmani/agent-skills/tree/301b02b12bff98e4688e6984af6556802322bbde> | MIT, Copyright (c) 2025 Addy Osmani |
| `qmd` | <https://github.com/wei840222/qmd> | MIT ([license at pinned revision](https://raw.githubusercontent.com/wei840222/qmd/1fb84fda3fe43063e7666d9e5e9cc95f6ba282c2/LICENSE)) |
| `treemd` | <https://github.com/Epistates/treemd> | MIT ([license at pinned revision](https://raw.githubusercontent.com/Epistates/treemd/b8a273299a0210ce8c24eb3e32eab6cc366092d8/LICENSE)) |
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

## License text: OpenClaw (`skills/clawhub`)

```text
MIT License

Copyright (c) 2026 OpenClaw Foundation

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
