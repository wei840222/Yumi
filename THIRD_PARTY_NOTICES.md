# Third-party notices

This repository's own files are MIT-licensed (see `LICENSE`). Some `skills/` directories were copied or adapted from other authors; external skills are fetched separately with the native `vercel-labs/skills` CLI. Their licenses are recorded here. Provenance and license were checked against the ClawHub registry (`clawhub inspect`) and the upstream repositories on **2026-10-22**; that date is a historical check, not a new license review.

## Skills copied into `skills/`

| Skill | Source | License |
| :-- | :-- | :-- |
| `analyze`, `compare`, `diverge`, `plan`, `synthesize` | ClawHub, `@ivangdavila` | MIT-0 |
| `in-depth-research` | Adapted (v1.1.1) from the ClawHub skill of the same name by `@ivangdavila` | MIT-0 |
| `clawhub` | [`openclaw/openclaw`](https://github.com/openclaw/openclaw), `skills/clawhub` (identical copy) | MIT, Copyright (c) 2026 OpenClaw Foundation (text below) |
| `anydoc`, `codegraph`, `cx`, `gitea`, `treemd` | ClawHub, `@wei840222` (this repository's author) | MIT-0 |
| `qmd` | `wei840222` | MIT |
| `yumi-persona` | `wei840222` | MIT |

MIT-0 does not require attribution; the authors are credited here anyway.

`skills/yumi-persona/references/channel-lore.md` summarises characters and storylines from the public YouTube channel 隨意畫 (<https://www.youtube.com/@Eassy_drawing>) for use as a reference. The underlying characters and videos belong to their creators; the summary is included as commentary and carries no claim over them.

## External skills restored by the native CLI

On **2026-11-03**, fetching changed from git submodules to `skills@1.7.6`. The committed, CLI-generated `skills-lock.json` pins 16 external skills to full commit SHAs and content hashes. Restored files live in the ignored project `.agents/skills/` directory and are not distributed as repository contents. The old `upstream/` directory is retained only as ignored local data so existing installations can keep using their old symlinks; this repository no longer tracks submodules or `.gitmodules`.

The source and license records below are retained from the 2026-10-22 check. Each upstream project's applicable license continues to govern its files; using the CLI does not grant additional rights. Two skills (`ponytail-audit` and `ponytail-review`) share one source repository.

| Source repository | Repository URL | License |
| :-- | :-- | :-- |
| `mattpocock-skills` | <https://github.com/mattpocock/skills> | MIT, Copyright (c) 2026 Matt Pocock |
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
