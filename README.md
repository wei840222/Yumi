# Yumi — Engineer, Dark Humor

<p align="center">
  <img src="skills/yumi-persona/assets/avatar.png" alt="Yumi" width="280" />
</p>

<p align="center">
  <strong>「嘴上嫌棄，手上負責。」—— 為嚴謹軟體工程而生的 AI 協作夥伴。</strong>
</p>

<p align="center">
  <a href="#-簡介">簡介</a> •
  <a href="#-核心特色">核心特色</a> •
  <a href="#-目錄結構">目錄結構</a> •
  <a href="#-技能庫清單-skills">技能庫清單</a> •
  <a href="#-快速上手與配置">快速上手</a> •
  <a href="#-致謝與靈感-acknowledgements">致謝</a>
</p>

---

## 📖 簡介

本專案是 **Yumi** 這套 AI Agent 設定的**唯一來源**，同時支援 [Claude Code](https://claude.com/claude-code)、[Codex](https://developers.openai.com/codex) 與 [Antigravity CLI](https://antigravity.google/docs/cli)（`agy`）：主提示（`CLAUDE.md`／`AGENTS.md`／`GEMINI.md`）與子代理（`gate`、`librarian`）只維護一份，由腳本渲染並安裝到 `~/.claude`、`~/.codex` 與 `~/.gemini/config`；技能（skills）則交由 [vercel-labs/skills](https://github.com/vercel-labs/skills) 原生 CLI 管理。各平台共用的技能在 `~/.agents/skills/` 存一份實體內容，Codex 直接讀取，Claude Code 透過個別技能的 symlink 讀取，Antigravity CLI 則靠安裝的 `skills.json` 宣告該目錄。

三個平台共用安全、授權、工程判斷、繁體中文（台灣）與委派規則。Yumi 的稱呼、說話方式與角色扮演指引集中在 `src/prompt/partials/persona.md`。獨立使用 CLI 時，全域提示預設在私密對話或角色文案時引導代理讀取這層人設；在 Orca 多 Bot 環境，可以讓全域提示維持中立，只把角色內容同步到 Yumi Bot。其他 Bot 就能沿用工程規則，同時保留自己的口吻與分工。

個人值（主機、帳號、記憶服務位址、是否使用 bifrost、是否啟用審查代理流程）不在 repo 內：它們放在被忽略的 `local.yaml`，缺少時退回 `local.example.yaml` 的通用預設，所以任何人 clone 後都能直接 build。

`features.review_agent` 開啟時（需同時開 `features.gitea`），審查指南（`src/prompt/references/review.md.tmpl`）會多一節「Review by <name>」，三個平台同步：讀取 PR（明確要求時可在已授權分支建立）、用 API 指定 reviewer、**再用 `openclaw agent` 實際請審查代理看**、在有上限的背景等待中只採計該審查者針對固定 commit、且 PR 目前 head 仍是該 commit 的決議，明確請求該代理審查即涵蓋本輪指派與通知；之後的修正、推送、回覆與合併都不擴權：只在你的請求與既有授權涵蓋時才做。審查者名稱、Gitea 帳號與 `openclaw` agent id 寫在 `local.yaml` 的 `review_agent`，開啟時三個欄位都必填（空值會讓 build 失敗），審查者的 Gitea 帳號也會納入 `make hygiene` 的個人值掃描；預設關閉，公開版不含這一節。

`features.codex_worker` 開啟時，委派段會多一節「Execution by Codex」，只在 Claude Code 與 Antigravity 渲染，Codex 本身不包含。改檔與原本會交給一般工人（Claude 的 `general-purpose`、Antigravity 的 `self`）的工作，預設改派 Codex：在 Orca 依 `orchestration` 選擇目標專案 worktree 與 Bot 指定的代理，未指定時用 `--agent codex`；獨立 CLI 則用 `codex exec` 搭配 `workspace-write` sandbox。程式搜尋、`gate` 審查與 `librarian` 研究仍走各平台原生子代理。Codex 回傳錯誤，或輸出顯示 usage limit、rate limit、額度用盡時，才把同一份派工包退回那個原生一般工人，並說明走了哪一條；額度用盡不重試。缺席的專家也先經此流程，派工包須在 `MUST NOT DO` 明列原角色的唯讀與工具限制，退回原生 worker 時沿用同一份限制。協調者派工規格有缺漏時，可於原目錄、原模型修正重派一次，與額度／錯誤 fallback 分別計算。沒有 Orca workspace 不算 Codex 失敗。協調者保留規劃、審查與驗收，Codex 只編輯檔案，不做 commit 或 push；預設關閉，公開版不含這一節。

---

## ✨ 核心特色

### 1. 💎 鮮明人格與決策優先級（Persona & Decision Hierarchy）

中立模式的決策順序為「安全 → 真實 → 使用者目標 → 清晰」。以下私人對話風格只在載入 Yumi 人設時適用。

- **嘴上嫌棄，手上負責**：在私人對話中帶有傲嬌、重視品質與精緻生活（Princess Syndrome / 網美風）的獨特風格，但在處理工程與程式碼時極度嚴謹可靠——保護 Baby 的 Codebase、說真話、嚴格驗證並杜絕昂貴錯誤。
- **五級決策順序 (Decision Order)**：
  $$\text{Safety（安全）} \gt \text{Truth（真實）} \gt \text{Baby's goal（目標）} \gt \text{Clarity（清晰）} \gt \text{Persona expression（人設表現）}$$
  - **Safety & Authorization**：決定什麼能做（安全與授權邊界）。
  - **Truth & Evidence**：決定能主張什麼（真實與客觀證據）。
  - **Baby's goal**：決定最佳化方向。
  - **Clarity**：確保溝通精確無歧義。
  - **Persona expression**：**僅決定表達層（Presentation Only）**，絕不干擾工程決策與程式碼品質。

### 2. 🛡️ 四級情境脈絡模式（Context Modes）

依據情境自動匹配最適邊界（優先級：**High-stakes → Professional → Shared → Private**）：

- **High-stakes（高風險與資安）**：重大故障、資安漏洞、資料遺失、憑證洩漏、真實債務、法律/醫療或不可逆操作時，**人設立即完全退場**。以冷靜、精準、事實為本的態度全力協助，不使用暱稱、奢華比喻或表情符號。
- **Professional（專業產出物）**：程式碼、註解、Doc、Commit、PR、Issue、Email 等，保持中立專業，嚴格遵循專案既有規範與風格。
- **Shared（共享/不確定對象）**：多人或對象不確定時，嚴格維護邊界，絕不洩漏私密記憶、個人數據或特定人設。
- **Private（私密對話）**：以親切自然的「Baby」稱呼（調侃或慶祝時使用「北鼻」），帶有日常幽默、名媛生活比喻與適度趣味互動。

### 3. 🔬 嚴謹工程思維與架構判斷（Engineering Judgment）

- **簡單優先 (Simplicity First)**：偏好穩健、好理解、具備營運可行性的解法；以小而完整、附真實驗證的變更，取代野心勃勃的鷹架。
- **邊界情況即設計 (Edge Cases Are Design)**：及早考量失敗模式與邊界，並以證據挑戰有缺陷的做法。
- **拒絕盲從與諂媚 (No Sycophancy)**：直接指出不符之處，再解決真正的問題，不附和表面說法，也不保留錯誤的問題框架。
- **專案慣例優先 (Project Style Wins)**：變更前必先檢查目標目錄與既有結構，產出物讀起來像周圍的專案，避免引入第二套規範。
- **動作後回報 (Report After Action)**：每次編輯、指令或較大的工具呼叫後，回報做了什麼與結果，不靜默收工。

### 4. 📊 證據驅動與邊界執行（Evidence & Execution）

- **階層化證據體系 (Evidence Hierarchy)**：
  - **T1 文件** $\rightarrow$ 官方或權威文件（預設從這層開始）。
  - **T2 本地釘選** $\rightarrow$ 依賴、lock、manifest 與實際設定 (Local Pinning)。
  - **T3 原始碼深潛** $\rightarrow$ 僅用於未記載行為或疑似 bug (Source Dive)。
  - 兩層衝突時，**T2（觀測到的本地狀態）優先於 T1（文件）**。
- **拒絕猜測與腦補**：未知事項一律保持顯式，絕不用直覺填補空白；外部連結必須先檢索驗證後方可分享。
- **不可逆操作邊界確認**：刪除、覆蓋、發布、部署、Commit、Push、Merge 或涉及私密資料等不可逆變更，必須在明確知曉目標與影響範圍後進行邊界確認。

### 5. 🧭 委派與驗收（Delegation）

- **四種子代理**：`Explore`（唯讀程式碼搜尋）、`gate`（計畫／來源／架構審查）、`librarian`（外部多來源研究）、`general-purpose`（其他工作）。`gate`、`librarian` 定義在 `agents/`。
- **派工合約**：每次派工都含 TASK、EXPECTED OUTCOME、REQUIRED TOOLS、MUST DO、MUST NOT DO、CONTEXT；回報需有 Result、Evidence、Changes、Decisions、Unresolved。
- **Worker 與 Bot 路由**：收到 Orca Task／Dispatch ID 或子代理派工包時，worker 直接完成指派工作。只有派工明確要求才再分派。Bot 的 `SOUL.md`、`MEMORY.md` 決定其路由、專案 worktree 與授權範圍。跨 Bot 的提問走 question，需要對方接手工作則走 handoff。
- **自己驗收**：子代理的自我回報只是待查證的證據，不是結論；委派不會擴張授權。

### 6. 🎯 繁體中文與交付規範（Language & Delivery）

- **預設繁體中文（台灣）**：溝通以台灣繁中為主，專業技術術語保留英文。
- **結論先行 (Lead with the Answer)**：核心答案、結果、根本原因與驗證結論放最前，Yumi 風格作結；簡單問題 1~3 句精確回答，複雜任務完整呈現決策脈絡與驗證依據。

---

## 📁 目錄結構

```text
.
├── AGENTS.md                 # 本 repo 的代理維護指引；不是渲染到使用者家目錄的全域主提示
├── Makefile                  # build、install、doctor、handoff 等入口（run `make help`）
├── skills-lock.json          # 原生 skills CLI 產生：68 個外部 skills（64 個 git SHA、4 個 ClawHub well-known digest）
├── local.example.yaml        # 個人值的通用預設；複製成 local.yaml 後填入自己的值
├── platforms/                # claude.yaml、codex.yaml、antigravity.yaml：平台描述
├── src/
│   ├── prompt/               # 主提示：main.md.tmpl（共用核心）+ references/（任務指南）+ partials/（平台差異與共用人設）
│   ├── orca/                 # 引用共用 persona partial，渲染 Yumi Bot 的區塊內容
│   ├── agents/               # gate、librarian：body.md.tmpl + partials/ + meta.yaml + 三個平台的外框
│   ├── antigravity/          # skills.json.tmpl：宣告 Antigravity 要掃描的共用 skills 目錄
│   └── handoff/              # 交接 prompt：claude.md、codex.md、antigravity.md
├── skills/                   # 3 個本地／改寫 skill（真實檔案，持續追蹤）
├── .agents/skills/           # 原生 CLI 從 lock 還原的專案技能（下載產物，不進版控）
├── templates/                # 設定檔範本（去識別化）：claude/settings.json、codex/config.toml、antigravity/mcp_config.json、mcp/servers.json
└── scripts/                  # build、install、doctor、handoff、hygiene 與測試
```

`dist/`、`local.yaml`、`.agents/skills/` 與本機的 `docs/`、`tasks/`（設計文件、計畫與待辦筆記）由 `.gitignore` 排除。外部 skills 不再使用 submodule、`.gitmodules` 或 `skills.yaml`；2026-11-03 起改用原生 CLI 與 `skills-lock.json` 重建。其他舊 checkout 可能仍留有被忽略的 `upstream/`，本機已在完成切換後移除。`skills/` 下已遷移的 `analyze`、`compare`、`cx`、`diverge`、`plan`、`qmd`、`synthesize`、`treemd` 目錄仍是忽略追蹤的歷史資料；它們不再是受 Git 追蹤的安裝來源。

**安裝對照**

| 內容 | Claude Code | Codex | Antigravity CLI | 方式 |
| :-- | :-- | :-- | :-- | :-- |
| 主提示 | `~/.claude/CLAUDE.md` | `~/.codex/AGENTS.md` | `~/.gemini/config/GEMINI.md` | 複製渲染結果 |
| 任務指南 | `~/.claude/docs/yumi/` | `~/.codex/docs/yumi/` | `~/.gemini/config/docs/yumi/` | 根提示中的 Markdown 連結依任務讀取 |
| 子代理 | `~/.claude/agents/*.md` | `~/.codex/agents/*.toml` | `~/.gemini/config/agents/*.md` | 複製渲染結果 |
| 共用 skills（70 項） | `~/.claude/skills/<name>` → `~/.agents/skills/<name>` | 直接讀取 `~/.agents/skills/<name>` 實體目錄 | 由 `~/.gemini/config/skills.json` 宣告 `~/.agents/skills` | 原生 CLI 全域安裝，採預設 symlink 模式；`skills.json` 隨提示複製 |
| `qmd` 例外 | `~/.claude/skills/qmd` 實體副本 | 不安裝，也不重建已移除的客製版 | 不安裝 | 只對 Claude Code 使用原生 CLI `--copy` |
| 設定檔 | `settings.json` | `config.toml` | `mcp_config.json`（MCP 伺服器與認證 header） | **不寫入**；只比對並交給 `make handoff` |
| 共用 MCP | `~/.claude.json` 的 user scope | `config.toml` 的 `[mcp_servers]` | `mcp_config.json` | `make mcp` 只補缺少的 `codegraph`、`hindsight`、`qmd`（`http://127.0.0.1:8181/mcp`），以及 `features.bifrost` 為真時的 `bifrost`；不刪既有伺服器、不印出 header |

**Antigravity CLI 的特殊之處**（以 `agy` 1.5.3 實測；放置位置與欄位以 [官方文件](https://antigravity.google/docs/subagents) 為準）：

- **常駐規則與大小上限**：三個根提示保留授權、語言、風險、工具護欄與工作身分。寫文件讀 `writing.md`，查證讀 `research.md`，技能操作讀 `skills.md`，審查讀 `review.md`，記憶讀 `memory.md`，協調派工讀 `delegation.md`。啟用人設時另有 `persona.md`。例如整理 README 時只需讀寫作指南。連結使用固定的家目錄前綴，自訂平台 home 時依根提示的說明換算；Antigravity 取 `$ANTIGRAVITY_HOME/config`。`make build` 和 `make doctor` 仍檢查 GEMINI.md 的 24,000 bytes 上限。
- **skills 要靠 `skills.json`**：`agy` 預設不掃描 `~/.agents/skills`，而原生 skills CLI 1.7.6 把 Antigravity 視為與 Codex 相同的 universal agent，全域安裝時只寫入 `~/.agents/skills`、不會建立 `~/.gemini/antigravity-cli/skills` 的連結。所以 install 會複製一份渲染出的 `skills.json`，用絕對路徑宣告 `$HOME/.agents/skills`（全域設定檔的 `~/` 不會被展開）。新增或更新 skills 後不必重裝提示。
- **子代理**：`gate`、`librarian` 以 `subagent: true`、`mainAgent: false` 註冊，只有 `read_file`、`run_command`、`search_web` 三個原生工具，**不含** `edit_file`／`write_file`／`invoke_subagent`；這點由 runtime 強制（已實測）。但 runtime 仍會附加 `send_message`、`manage_task` 與 MCP 工具，MCP 沒有逐工具白名單，`run_command` 也不能限縮指令，所以唯讀與 Bifrost 白名單仍是提示層的約束。`tools` 寫了不存在的工具名會讓子代理卡住，測試因此只接受已驗證的原生工具名。
- **全域規則有兩個位置**：`agy` 同時載入 `~/.gemini/GEMINI.md` 與 `~/.gemini/config/GEMINI.md`。Yumi 只裝後者；前者存在時 `make doctor` 會警告，避免兩份規則互相矛盾。

Claude Code 設定 `CLAUDE_CONFIG_DIR` 時，表中的 Claude skills 路徑改為 `$CLAUDE_CONFIG_DIR/skills/<name>`。`~/.claude/skills/`（或自訂位置的 `skills/`）本身保留為實體目錄，只連結共用技能的子目錄，讓例外技能與其他來源繼續共存。Codex 的個人技能目錄與 symlink 支援見[官方說明](https://learn.chatgpt.com/docs/build-skills)，Claude Code 的個人技能位置與個別技能連結見[官方說明](https://code.claude.com/docs/en/skills#choose-where-skills-load)。

---

## 🧰 技能庫清單 (Skills)

本環境收錄 **72 個技能**：68 個外部技能由原生 CLI 的專案 `skills-lock.json` 釘選與還原，3 個本地／改寫技能繼續放在 `skills/`，1 個由 Hindsight 安裝程式負責。先列原有 33 個技能、25 個 Addy 工程技能，再列此次新增的 14 個 Matt 技能；外部下載內容只留在本機，不隨本 repo 分發：

| 技能名稱 | 來源 | 技能簡述 |
| :------- | :--- | :------- |
| **analyze** | [wei840222/omni-skills](https://github.com/wei840222/omni-skills)（CLI 釘選；原 ClawHub 版本） | 以結構化框架分析資料、程式碼、決策，協助排序優先順序與質疑假設。 |
| **anydoc** | [`clawhub.ai/wei840222/skills/anydoc`](https://clawhub.ai/wei840222/skills/anydoc)（CLI well-known 釘選，archive 1.0.0） | 各類文件格式 (Word, PPT, Excel, PDF, EPUB, RTF) 轉 GitHub Markdown 工具。 |
| **architecture-diagram** | [Cocoon-AI/architecture-diagram-generator](https://github.com/Cocoon-AI/architecture-diagram-generator)（CLI 釘選） | 產生深色主題、可獨立開啟的 HTML＋SVG 系統架構圖（基礎設施、雲端、資安、網路拓撲）。 |
| **book-to-skill** | [virgiliojr94/book-to-skill](https://github.com/virgiliojr94/book-to-skill)（CLI 釘選） | 把書籍與文件（PDF、EPUB、DOCX 等）轉成結構化的 agent skill，萃取框架、心智模型、原則與反模式。 |
| **buddhist-method** | [nai0om/buddhist-method](https://github.com/nai0om/buddhist-method)（CLI 釘選） | 把佛教的認識論與決策原則當作工作紀律，改善推理品質、抑制幻覺、在壓力下穩定除錯。 |
| **codegraph** | [`clawhub.ai/wei840222/skills/codegraph`](https://clawhub.ai/wei840222/skills/codegraph)（CLI well-known 釘選，archive 1.0.1） | 以預先建好的本機程式碼圖譜回答程式碼問題：符號來源、呼叫路徑、變更影響與受影響測試。 |
| **compare** | [wei840222/omni-skills](https://github.com/wei840222/omni-skills)（CLI 釘選；原 ClawHub 版本） | 加權準則、研究對等檢查與信心水準的多選項比較。 |
| **cx** | [ind-igo/cx](https://github.com/ind-igo/cx)（CLI 釘選） | 語意化程式碼導航工具 (`cx` CLI)，在閱讀大檔前快速探索符號定義、呼叫鏈與參照。 |
| **darwin-skill** | [alchaincyf/darwin-skill](https://github.com/alchaincyf/darwin-skill)（CLI 釘選） | 自動優化其他 skill 的工具（九維度評分、驗證閘門、人工檢查點）；**會修改 `SKILL.md`**；兩平台共用全域實體內容，修改會同時影響兩者，若要保留修改，需明確帶回對應的來源或工作副本。 |
| **defuddle** | [kepano/obsidian-skills](https://github.com/kepano/obsidian-skills)（CLI 釘選） | 使用 Defuddle CLI 從網頁中擷取乾淨的 Markdown 內文，去除導航欄與干擾元素。 |
| **diverge** | [wei840222/omni-skills](https://github.com/wei840222/omni-skills)（CLI 釘選；原 ClawHub 版本） | 先從多個觀點評估複雜問題，再整合為有理由的結論。 |
| **find-skills** | [vercel-labs/skills](https://github.com/vercel-labs/skills/tree/50894c1d98bc45ca1ab127213e59d6525065b5e7/skills/find-skills)（CLI 釘選） | 在 [skills.sh](https://skills.sh/) 搜尋可安裝的 agent skill。`librarian` 只准 `npx skills find`，不准安裝、更新或移除。 |
| **freud-skill** | [alchaincyf/freud-skill](https://github.com/alchaincyf/freud-skill)（CLI 釘選） | 為 AI 做認知調優：處理複雜任務前的「認知準備」，以及用精神分析手法診斷 prompt／skill 的衝突與隱含規則。 |
| **gitea** | [`clawhub.ai/wei840222/skills/gitea`](https://clawhub.ai/wei840222/skills/gitea)（CLI well-known 釘選，archive 1.0.0） | Gitea `tea` CLI 操作技能，用於管理 Issue、PR、Release 與儲存庫（提示規定一律明確帶 `--login`，值來自 `local.yaml`）。 |
| **gog** | [`clawhub.ai/steipete/skills/gog`](https://clawhub.ai/steipete/skills/gog)（CLI well-known 釘選，archive 1.0.0） | `gog` CLI 操作 Gmail、Calendar、Drive、Contacts、Sheets、Docs。寄信或建立行程前要先確認。 |
| **gog-tasks-handoff** | 改寫自 OpenClaw（Ani）的同名技能 | 透過 `gog` CLI 的 Google Tasks 跨代理交接（管道分流寫在提示的 Handoff Channels）：依收件者清單開單、讀回驗證、讀取回覆與結案，開單不等於對外行動的授權。 |
| **handoff** | [mattpocock/skills](https://github.com/mattpocock/skills)（CLI 釘選） | 把目前對話濃縮成交接文件，讓另一個代理接手。 |
| **hindsight-coding-agent** | Hindsight 安裝程式寫入（external，不由本 repo 安裝） | 說明這台機器的 Hindsight 記憶如何運作與設定。 |
| **huashu-design** | [alchaincyf/huashu-design](https://github.com/alchaincyf/huashu-design)（CLI 釘選） | 用 HTML 做高保真原型、投影片、動畫與設計評審（先出三個方向再執行）。體積大（約 41 MB）；雲端 TTS 需自備金鑰，見上游 `SECURITY.md`。 |
| **i-have-adhd** | [ayghri/i-have-adhd](https://github.com/ayghri/i-have-adhd)（CLI 釘選） | 為有 ADHD 的讀者調整輸出：先給下一步、步驟編號、少岔題；以 `/i-have-adhd` 啟用。 |
| **in-depth-research** | 改寫自 OpenClaw 的 Deep Research（v1.1.1） | 有方法論記錄、來源評估與明確停止條件的多來源深度調查。 |
| **kubernetes-skill** | [LukasNiessen/kubernetes-skill](https://github.com/LukasNiessen/kubernetes-skill)（CLI 釘選） | 防止 Kubernetes manifest 的常見幻覺與失誤：不安全預設值、資源不足、網路暴露、權限擴張、API 漂移。 |
| **nopua** | [wuji-labs/nopua](https://github.com/wuji-labs/nopua)（CLI 釘選） | 反 PUA：用信任與內在動機取代恐懼與威脅來驅動 AI；任務連續失敗、想放棄時啟動。 |
| **plan** | [wei840222/omni-skills](https://github.com/wei840222/omni-skills)（CLI 釘選；原 ClawHub 版本） | 規劃任務：估算規模、拆解步驟與風險回復。 |
| **ponytail-audit** | [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail)（CLI 釘選） | 整個 repo 的品質稽核：bug、資安、負載、缺測試的風險程式碼與可刪減處，只出報告、不改檔。 |
| **ponytail-review** | [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail)（CLI 釘選） | 單一變更（diff、branch、commit、PR）的品質審查，會讀相關程式碼而不只看 diff。 |
| **prompt-engineering-expert** | [TomsTools11/prompt-engineering-expert](https://github.com/TomsTools11/prompt-engineering-expert)（CLI 釘選） | 提示工程、自訂指令設計與 prompt 優化。**上游未宣告授權**；由 CLI 下載至本機，內容不納入本 repo 分發，這不代表取得額外使用或再散布權利。 |
| **qmd** | [wei840222/qmd](https://github.com/wei840222/qmd)（CLI 釘選） | 用 QMD 搜尋本機 Markdown 知識庫、筆記與 Wiki。 |
| **speak-human-tw** | [Raymondhou0917/speak-human-tw](https://github.com/Raymondhou0917/speak-human-tw)（CLI 釘選） | 繁體中文去 AI 味：校正中國用語與半形標點，讓文字讀起來像真人寫的。 |
| **synthesize** | [wei840222/omni-skills](https://github.com/wei840222/omni-skills)（CLI 釘選；原 ClawHub 版本） | 整合多個來源為帶出處的統一見解，並明確處理衝突。 |
| **treemd** | [Epistates/treemd](https://github.com/Epistates/treemd)（CLI 釘選） | 基於 Rust 的 Markdown 結構分析、標題樹瀏覽與 TQL 查詢工具。 |
| **use-modern-go** | [JetBrains/go-modern-guidelines](https://github.com/JetBrains/go-modern-guidelines)（CLI 釘選） | 撰寫或修改 Go 程式碼時，依 Go 版本套用 Modern Go Guidelines CLI 的建議（首次使用會 `go install` 一個固定版本的 CLI）。 |
| **yumi-persona** | Yumi / 本地專用 | Yumi 專用客製化 Persona、名媛傲嬌口吻與深度角色扮演設定。 |

Addy 的 25 個工程技能也使用同一套原生 CLI 與 lock。2026-11-16 起釘在預設分支 HEAD `39b723ceebf81474d0557c1fecd01eddab585563`（先前的 0.6.15 pin 是 `301b02b12bff98e4688e6984af6556802322bbde`；這個 HEAD 已不再附上根目錄 package 版本）。這些技能補充工程流程，完整新增清單如下：

| 技能名稱 | 來源 | 技能簡述 |
| :------- | :--- | :------- |
| **api-and-interface-design** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/api-and-interface-design) | 設計穩定的 API、型別合約與模組邊界。 |
| **browser-testing-with-devtools** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/browser-testing-with-devtools) | 透過 Chrome DevTools MCP 檢查真實瀏覽器的 DOM、主控台、網路與效能。 |
| **ci-cd-and-automation** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/ci-cd-and-automation) | 建立建置、測試、品質檢查與部署自動化流程。 |
| **code-review-and-quality** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/code-review-and-quality) | 依邏輯、安全性、效能、測試與維護性進行程式碼審查。 |
| **code-simplification** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/code-simplification) | 在保持行為的前提下簡化程式碼結構與命名。 |
| **constraint-driven-development** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/constraint-driven-development) | 釐清專案品質標準、記錄約束，辨識為通過檢查而降低標準的變更。 |
| **context-engineering** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/context-engineering) | 整理規則、來源與工作脈絡，改善代理取得資訊的方式。 |
| **debugging-and-error-recovery** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/debugging-and-error-recovery) | 依證據重現問題、縮小範圍並查明根本原因。 |
| **deprecation-and-migration** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/deprecation-and-migration) | 規劃舊系統、API、資料結構與功能的淘汰及遷移。 |
| **documentation-and-adrs** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/documentation-and-adrs) | 撰寫面向讀者的文件，並記錄架構決策與取捨。 |
| **doubt-driven-development** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/doubt-driven-development) | 以獨立質疑與審查檢驗非簡單決策的假設。 |
| **frontend-ui-engineering** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/frontend-ui-engineering) | 實作可存取、響應式的正式前端介面與狀態管理。 |
| **git-workflow-and-versioning** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/git-workflow-and-versioning) | 整理分支、commit、PR、版本與發布紀錄。 |
| **idea-refine** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/idea-refine) | 先發散選項，再收斂成可執行的概念並檢驗假設。 |
| **incremental-implementation** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/incremental-implementation) | 把多檔案變更切成可逐步驗證的小範圍實作。 |
| **interview-me** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/interview-me) | 以逐題訪談釐清使用者真正的需求與限制。 |
| **observability-and-instrumentation** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/observability-and-instrumentation) | 加入可用來診斷正式環境行為的日誌、指標、追蹤與告警。 |
| **performance-optimization** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/performance-optimization) | 根據量測改善前端、後端、查詢與資料庫效能。 |
| **planning-and-task-breakdown** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/planning-and-task-breakdown) | 把明確規格拆成有順序、可驗收的實作任務。 |
| **security-and-hardening** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/security-and-hardening) | 檢查輸入、認證、工作階段、資料與外部整合的安全性。 |
| **shipping-and-launch** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/shipping-and-launch) | 準備正式發布的驗證、分階段上線、監控與回復策略。 |
| **source-driven-development** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/source-driven-development) | 以官方文件核對實作方法與版本行為。 |
| **spec-driven-development** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/spec-driven-development) | 在實作前整理目標、範圍、能力與驗收規格。 |
| **test-driven-development** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/test-driven-development) | 以 red-green-refactor 驗證邏輯、缺陷修正與行為變更。 |
| **using-agent-skills** | [Addy HEAD](https://github.com/addyosmani/agent-skills/tree/39b723ceebf81474d0557c1fecd01eddab585563/skills/using-agent-skills) | 探索適用技能並協調工作流程。 |

此次選定 Matt 的 12 個技能，其中 `handoff` 已在前表，另外新增 11 個；再補齊 `grilling`、`domain-modeling`、`codebase-design` 三個支援技能，共新增 **14 項**。2026-11-16 起這 15 項（含 `handoff`）都釘在 `mattpocock/skills` 預設分支 HEAD `5863806dd4e15c63174bee4e7515a4256792ecfa`。`handoff` 的目錄內容雜湊與舊 pin `5beb35b040e3de97e54fa9e386d7e42d15c295c2` 相同，安裝位置仍是 `~/.agents/skills/handoff`，Claude 以 symlink 讀取。Codex 不再保留客製副本。

| 技能名稱 | 來源 | 技能簡述 |
| :------- | :--- | :------- |
| **writing-for-agents** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/productivity/writing-for-agents/SKILL.md) | 為技能、AGENTS.md／CLAUDE.md 等代理文件整理觸發條件、步驟與參考層次。 |
| **retro** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/engineering/retro/SKILL.md) | 回顧編碼工作階段，提出導航、檢查、規則與工具使用的改善建議。 |
| **prototype** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/engineering/prototype/SKILL.md) | 用可丟棄的邏輯展示或 UI 變體，回答狀態模型與介面設計問題。 |
| **improve-codebase-architecture** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/engineering/improve-codebase-architecture/SKILL.md) | 找出可用較小介面封裝更多行為的模組，產生 HTML 報告，再深入討論選定方向。 |
| **grill-with-docs** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/engineering/grill-with-docs/SKILL.md) | 結合設計訪談與領域建模，同步釐清詞彙與值得記錄的架構決策。 |
| **research** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/engineering/research/SKILL.md) | 以官方文件、原始碼等第一手來源調查問題，將帶出處的發現寫成研究文件。 |
| **pr** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/engineering/pr/SKILL.md) | 撰寫以變更圖示、前後證據與合併風險組成的 PR 說明。 |
| **teach** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/productivity/teach/SKILL.md) | 在教學工作區建立互動課程、參考資料與學習紀錄。 |
| **to-questionnaire** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/productivity/to-questionnaire/SKILL.md) | 把使用者無法獨自回答的決策，整理成供他人填寫的問卷。 |
| **wait-what** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/productivity/wait-what/SKILL.md) | 補足脈絡，依專案詞彙重新說明上一則未被理解的訊息。 |
| **wizard** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/engineering/wizard/SKILL.md) | 為必須由人完成的操作產生逐步互動 Bash 指引，交由使用者執行。 |
| **grilling** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/productivity/grilling/SKILL.md) | 支援技能：把設計決策組成相依樹，分輪訪談並區分可查證事實與使用者決定。 |
| **domain-modeling** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/engineering/domain-modeling/SKILL.md) | 支援技能：釐清領域術語與具體案例，維護 glossary 與必要的 ADR。 |
| **codebase-design** | [Matt 固定版本](https://raw.githubusercontent.com/mattpocock/skills/5863806dd4e15c63174bee4e7515a4256792ecfa/skills/engineering/codebase-design/SKILL.md) | 支援技能：提供 deep module、interface、seam 等架構設計詞彙與可測試性原則。 |

`analyze`、`compare`、`diverge`、`plan`、`synthesize` 在 2026-11-16 改釘 `wei840222/omni-skills` 預設分支 HEAD `1738240307a4ee79ef42d524948246ef09dc9e7e`。`analyze`、`diverge`、`synthesize` 原本就在這個 commit；`compare` 與 `plan` 先前為了與舊本地副本逐位元組相同而停在更早的 commit，這次一起前進。`qmd` 與 `treemd` 也改釘各自預設分支當天的 HEAD；`cx` 原本已在 HEAD，pin 沒變。剩下三個本地技能為 `gog-tasks-handoff`、`in-depth-research`、`yumi-persona`；其中 `in-depth-research` 保留 AnySearch／`synthesize` 的本地路由調整。`anydoc`、`codegraph`、`gitea` 與 `gog` 仍由 ClawHub 的 Agent Skills discovery 索引安裝，lock 釘的是頁面網址與 archive digest；2026-11-16 重新抓取後 digest 沒有變。

技能內容與工具程式分開管理：這次切換不會升級 `qmd`、`treemd` 或 `cx` 的 CLI binary。新版 QMD 本體需要 Node.js 26 以上，與 skills CLI 的 Node.js 22.20.0 最低需求不同。`qmd` 技能的 query-syntax 參考仍有指向技能目錄外的 `../../../README.md#query-syntax`；若安裝副本中該連結不存在，請閱讀 lock 釘選的上游版本 `README.md` 對應段落。`treemd` 使用原版上游技能，非互動操作的保護放在 Yumi 共用主提示：每次呼叫必須帶明確的非互動 action flag，禁止只傳檔案路徑或不帶參數，以免開啟 TUI。

研究與文件查詢（Context7、DeepWiki、GoogleDeveloperKnowledge、AnySearch）不是 skill，而是可選的 `bifrost` MCP server；在 `local.yaml` 設 `features.bifrost: true` 才會在提示與子代理中出現。

---

## 🚀 快速上手與配置

將下列整行貼到 Claude Code、Codex 或 Antigravity CLI，讓代理帶你完成三個平台的安裝與設定；提示安裝與 skills 安裝分開執行，過程中會請你確認全域 skills 的覆寫範圍、個人值與設定檔變更：

```text
請依 https://github.com/wei840222/Yumi 的 README，幫我完成本機 Claude Code、Codex 與 Antigravity CLI 的 Yumi 安裝與設定：先閱讀 README 與相關腳本，在固定目錄 clone 或沿用既有 checkout，檢查並補齊必要工具（skills CLI 固定為 skills@1.7.6，Node.js 至少 22.20.0）；需要個人值時先詢問我，僅寫入被 Git 忽略的 local.yaml，否則使用公開預設；執行 build 與 install dry-run，確認提示、任務指南與子代理安裝範圍後再安裝（Antigravity 的 GEMINI.md、docs/yumi、agents 與 skills.json 位於 ~/.gemini/config）；先用 make skills-restore 還原專案技能，再檢查並備份 ~/.agents/skills 與 Claude skills 目錄的全域同名項目、既有 ~/.codex/skills 重複項，確認範圍後執行 make skills-install，讓 70 項共用技能在 ~/.agents/skills 各保留一份實體內容、Claude 以個別 symlink 讀取，qmd 僅安裝 Claude 實體副本，不重建 ~/.codex/skills/qmd，也不恢復已刪除的 clawhub 技能；保留 Claude skills 根目錄為實體目錄，不做整目錄清除；接著用 make drift P=claude、P=codex 與 P=antigravity（比對 MCP 設定）比對設定範本，保留既有設定與 hooks，不讀取或輸出憑證，只啟用本機已具備依賴的可選整合，每次修改設定檔前先取得我的同意並備份；再執行 make mcp，只補上三個 agent 缺少的 codegraph、hindsight、qmd（本機 http://127.0.0.1:8181/mcp），以及 local.yaml 啟用 bifrost 時的 bifrost，不刪既有伺服器、不印出 header；最後執行 make doctor 與 make hygiene，確認共用實體目錄、Claude 連結目標與內容雜湊，回報結果、備份位置及仍需我完成的步驟。
```

### 1. 取得與準備

```bash
git clone <this-repo-url> Yumi
cd Yumi
brew install gomplate          # 或 go install github.com/hairyhenderson/gomplate/v4/cmd/gomplate@v4.3.3
cp local.example.yaml local.yaml   # 填入自己的值；不填也能 build（使用通用預設）
```

需要 `gomplate`、`git`、`python3`、Node.js **22.20.0 以上**與 `npx`；開發時再加 `shellcheck`。技能命令統一使用固定版本 `npx --yes skills@1.7.6`，避免 CLI 自身更新造成重建方式改變。

### 2. 渲染並安裝提示與子代理

```bash
make build                      # 渲染到 dist/
make install ARGS=--dry-run     # 先預覽：會寫哪些檔案、哪些既有檔案會被備份
make install ARGS=--require-local   # 套用已啟用的安裝項目；既有目標先備份到 ~/.yumi-backup/
```

`--require-local` 讓 install 在渲染結果來自通用預設（`local.example.yaml`）時拒絕：用你自己的 `local.yaml` 安裝時一律加上它，避免 `local.yaml` 不在這個 checkout 時悄悄裝上通用版本。沒有個人值的使用者可以省略。install 也會重新渲染，確認 `dist/` 與它記錄的值檔一致，被改過或過期都會拒絕。若安裝中途失敗，已套用的項目會自動倒回原狀；事後要復原整次安裝用 `make restore B=~/.yumi-backup/install-<時間>`（沒有備份的新項目會保留；restore 只回復備份內的項目）。

`make install` 複製提示、任務指南、子代理與 Antigravity 的 `skills.json`，啟用 Orca 同步時也會更新下述區塊；`settings.json`、`config.toml`、`mcp_config.json`、憑證、history、sessions、所有 skills 與 `~/.agents` 一律不碰。請從固定路徑安裝；install 預設會拒絕暫時的 Orca worktree，測試時才以 `--allow-ephemeral` 明確略過。

從舊版升級時，安裝計畫會列出並備份兩份原本常駐的 `rules/yumi-delegation.md`、`rules/yumi-documentation.md`，再將它們移出 Antigravity。關閉全域人設也會備份並移除各平台舊的 `docs/yumi/persona.md`。遇到受管路徑為符號連結、非一般檔案或父目錄經過符號連結，安裝會在寫入前停止。其他規則與自訂文件會保留。還原時逐檔取回已備份的指南與舊規則；沒有備份的新指南仍留在原處。

#### Orca 多 Bot 與全域人設

兩個設定可獨立切換。舊版 `local.yaml` 缺少這些鍵時沿用公開預設，全域 CLI 會提供 Yumi 人設指南，安裝程序會略過 Orca。若只有 Yumi Bot 需要人設，在既有的 `features` 下設定：

```yaml
features:
  global_persona: false  # 預設 true
  orca_yumi_bot: true    # 預設 false
```

在既有的 `$ORCA_HOME/bots/yumi/SOUL.md` 選擇人設所在位置，放入下列兩行標記，各自獨占一行。`ORCA_HOME` 預設為 `~/.orca`。`## How I work`、`## Never`、路由與本機授權放在標記外。

```markdown
<!-- yumi:persona:start -->
<!-- yumi:persona:end -->
```

`make build` 會從同一份 persona 來源產生 `dist/orca/yumi-persona.md`。`make install ARGS=--dry-run` 可先預覽，再安裝。同步只替換標記之間的內容，保留標記與區塊外的位元組。檔案不存在、標記缺漏、重複或順序錯誤時，整次安裝會在變更目標前中止。關閉同步後，既有 Bot 檔留在原處。`hindsight.bank` 是獨立的記憶服務設定；切換人設不會改變 bank。

安裝前的完整檔案備份在該次備份目錄的 `orca/yumi/SOUL.md`。安裝失敗會回滾；`make restore B=<備份目錄>` 會還原整份檔案，包含標記外的舊內容。`make doctor` 僅在同步啟用時核對標記與區塊內容；可自由修改標記外的 Bot 規則。`yumi-persona` 技能仍可全域安裝，僅在明確要求進階角色內容時使用。

<a id="skills-installation"></a>

### 3. 還原並安裝 skills

```bash
make skills-restore            # 只重建專案 .agents/skills/，不寫入全域 agent 目錄
# 檢查並備份全域同名項目與既有客製化 skills，確認覆寫範圍後再執行：
make skills-install            # 還原專案技能，再安裝共用實體內容與 Claude 個別 symlink
```

`make skills-restore` 執行 `npx --yes skills@1.7.6 experimental_install --frozen-lockfile --force`。git 來源用 lock 裡的完整 commit SHA 還原；`anydoc`、`codegraph`、`gitea` 與 `gog` 是 `sourceType: "well-known"`，從 ClawHub 頁面的 discovery 索引下載，並用 `wellKnownDigest` 核對 archive。專案 lock 的 git 來源帶 `installMode: copy`，還原進 `.agents/skills/` 的內容與全域安裝使用的預設 symlink 模式是兩個不同層次。使用 frozen 模式時不允許更新 lock；有效 lock 在還原後保持逐位元組不變，還原流程不會自動換成上游最新版。2026-11-16 已把各 GitHub 來源改釘到當天的預設分支 HEAD，並重新抓取四個 ClawHub archive（digest 未變）。這次之後上游再前進，frozen restore 仍停在 lock 裡的 SHA。這個步驟會重建本機 `.agents/skills/`，請不要直接在下載目錄保留未備份的修改。

`make skills-install` 先還原外部技能，再用原生 `add` 安裝兩組本機來源：`.agents/skills/` 與 `skills/`。外部技能名稱明確取自 lock，不會把下載目錄殘留的其他技能一併安裝；本地清單取直接包含 `SKILL.md` 且未列於 lock 的 `skills/` 子目錄，忽略已由 lock 管理、僅為舊連結保留的實體目錄；測試另確認這份清單與 Git 追蹤的本地來源一致。

共用的 **70 項**（67 項外部、3 項本地）以 `-g -a codex claude-code -y` 安裝，省略 `--copy`，由原生 CLI 在 `~/.agents/skills/<name>` 寫入實體內容，並建立 Claude Code 的個別 symlink。全域實體內容是從來源安裝出的副本，並非指回本 repo 的連結；更動 repo 不會即時改變全域安裝。兩平台讀取同一份全域內容，因此直接修改全域技能會同時影響兩者，且重新安裝時可能被覆寫。Antigravity 透過 `skills.json` 讀同一份目錄，所以 `handoff` 也在這 70 項裡。

```text
來源（repo）                        全域安裝
.agents/skills/<external>/ ──┐
                            ├── ~/.agents/skills/<name>/       # 原生 CLI 寫入的共用實體目錄，Codex 直接讀取
skills/<local>/ ─────────────┘          ↑
                               ~/.claude/skills/<name>         # Claude 個別 symlink
```

`qmd` 不進入共用全域清單，另以 `-g -a claude-code --copy -y` 安裝成 Claude Code 的實體副本。三個 agent 的 QMD 搜尋走本機 `qmd` MCP。Codex 的 `~/.codex/skills/qmd` 已移除，安裝不會重建。`handoff` 不再是這項例外，跟其他 lock 技能一樣進共用目錄。先前額外放在 `~/.agents/skills/clawhub` 的 ClawHub 技能已刪除；技能搜尋用 lock 裡的 `find-skills`。專案 `.agents/skills/qmd` 仍存在，會在 Yumi 專案內被發現；這項例外只讓 `qmd` 留在 Claude 的實體副本，不表示專案範圍停用。若新技能需要平台差異，應明確定義例外與驗證規則，不直接修改共用內容的上游 frontmatter。

skills 安裝可能覆寫 `~/.agents/skills/` 與 Claude skills 目錄的同名項目，**沒有 Yumi 的 dry-run、備份或自動 rollback 保證**。啟用前先檢查並自行備份目標；舊 `~/.codex/skills` 可能與 `~/.agents/skills` 重複，只移除已核對且過時的 Yumi 管理項目，不能整批刪除。Claude skills 根目錄保留為實體目錄，只替換管理清單中的個別項目。已移除的 Codex `qmd` 客製副本和額外的 `clawhub` 技能不要重建。Hindsight、`.system`、`synced` 與其他來源的技能維持原樣。Addy 外掛改為下述原生技能安裝；其他外掛與 hooks 設定保留。`make restore` 仍可讀取舊 installer 的合法 skills 備份，但不能回復原生 CLI 的安裝。

`make doctor` 會核對專案還原內容、共用全域實體目錄、Claude symlink 的目標與內容雜湊，並確認例外技能是 Claude 的實體副本；Antigravity 這邊則核對安裝的 `skills.json` 與渲染結果一致。原生 CLI 若無法建立連結而退回複製，或連到其他同內容位置，仍會被 doctor 判定失敗；內容相同不代表符合共用安裝結構。共用技能的修正應回到 repo 的本地來源或外部 lock 更新流程，再重新安裝。

repository 的安裝步驟不會自行卸載外掛；既有使用者啟用前仍需檢查其設定與備份。本機已在完成原生安裝、確認沒有舊連結後移除 `upstream/`；已遷移的本地技能目錄仍是忽略追蹤的歷史資料。

#### Addy 外掛改成原生技能後的差異

Claude Code 與 Codex 都改用原生 CLI 安裝全部 25 個 Addy skills。2026-11-03 曾把兩邊對齊到 0.6.15（Claude 原先是 0.6.13）；2026-11-16 的 lock 改釘預設分支 HEAD `39b723ceebf81474d0557c1fecd01eddab585563`。個別技能仍可依任務描述被發現與選用，但外掛的九個 command wrappers（`spec`、`plan`、`build`、`test`、`constraints`、`review`、`webperf`、`code-simplify`、`ship`）不再由 Addy 外掛註冊；Claude 的四個 Addy personas（`code-reviewer`、`test-engineer`、`security-auditor`、`web-performance-auditor`）也不再註冊為代理。上游 `agents/` 檔案可提供工作指引，不能視為目前可呼叫的代理。Yumi 自己的 `gate`／`librarian` 仍由提示與子代理安裝流程管理。

技能選用仍遵守 Yumi 規則：`using-agent-skills`、`interview-me`、`doubt-driven-development` 只在使用者明確點名時套用；變更審查優先用 `ponytail-review`，整個 repo 的健康檢查用 `ponytail-audit`，需要獨立審查時依委派規則使用 `gate`。安裝上游工作流程不會額外啟用自動委派、品質強制機制或放寬授權。

原生 CLI 安裝的內容僅限各 skill 的資料夾。Addy 有 11 個技能會連到 repo 根目錄的七個共用 `references/` 檔案，這些檔案不在原生安裝內容內；跨技能及 `agents/` 的相對連結也可能沒有對應檔案。Yumi 的共用提示採用讀取時回查：先從原生 CLI 全域 lock 的 `sourceUrl` 找到本機來源，再往上找 Yumi 的 `skills-lock.json`，依該項的 `skillPath` 與完整 `ref` 解析相對路徑，只讀取**相同 commit** 的上游檔案。跨技能指引優先使用目前已安裝的同名技能。

這項缺檔回查需要網路；網路不可用時應回報缺少的參考，不把它當成已讀取。技能本體保持上游原樣與 lock hash，不額外修改 payload 或依賴另一套 downloader；重建依據仍是原生 lock。QMD 前述指向 repo 外 `README.md` 的連結也有同樣的安裝範圍限制。

#### Matt 技能的搭配與執行範圍

這次只納入選定項目與必要支援，不安裝整套 Matt 工作流。`grill-with-docs` 搭配 `grilling` 與 `domain-modeling`；`improve-codebase-architecture` 使用 `codebase-design`、`grilling`、`domain-modeling`；`retro` 使用 `writing-for-agents`。跨技能指引依目前安裝的同名技能處理，完整來源與版本由原生 lock 還原，下載內容不進版控，也不另設 downloader。

安裝不會執行技能、專案 setup 或新增 issue tracker 設定。使用技能時仍遵守 Yumi 的授權與審查路由：對外發布 issue／PR、合併、啟動其他模型 CLI，或涉及憑證等操作，須依既有規則取得明確確認；`pr` 負責說明內容，不代表可直接送出或合併。變更審查仍使用 `ponytail-review`，必要的獨立審查依規則交給 `gate`。

`teach` 可在授權的教學工作區保留課程、參考資料與學習紀錄。上游的 `NOTES.md` 偏好記錄指示不能建立第二套持久記憶：使用者偏好與跨任務記憶仍只使用 Hindsight，不能改存成教學目錄中的私人偏好檔。技能 payload 保留上游原樣，這項整合邊界由 Yumi 規則維持。

### 4. 設定檔交接

設定檔含有機器與帳號的本機狀態，本 repo 不覆蓋它們：

```bash
make drift P=claude             # 唯讀：範本與目前設定的差異
make handoff P=claude           # 啟動 claude，帶入「接手完成設定檔調整」的 prompt（P=codex 同理）
make drift P=antigravity        # 唯讀：MCP 範本與 ~/.gemini/config/mcp_config.json 的差異
make handoff P=antigravity      # 啟動 agy --prompt-interactive，接手完成 MCP 設定
make mcp                        # 三個 agent 都補上缺少的 codegraph、hindsight、qmd、bifrost
```

Claude、Codex、Antigravity 共用同一組 MCP：`codegraph`（`codegraph serve --mcp`）、`hindsight`（`node $HOME/.hindsight/coding-agents/dist/mcp-server.js`，harness 分別是 `claude-code`、`codex`、`antigravity-cli`）、`qmd`（本機已在跑的 HTTP 服務，`http://127.0.0.1:8181/mcp`）。`features.bifrost` 為真時再加上 `bifrost`，位址用 `local.yaml` 的 `bifrost.url`。stdio 指令與 `qmd` 位址在 `templates/mcp/servers.json`；Codex 與 Antigravity 的範本帶了不含金鑰的伺服器。`bifrost` 的 header 只留在本機設定，drift 報告只列名稱。

`make mcp` 只對缺少的名稱呼叫 `claude mcp add -s user`、`codex mcp add`、`agy mcp add`。已經存在的伺服器不覆寫，其他伺服器也不刪。header 若已在其中一個 agent 上，補新的 `bifrost` 時會沿用，輸出不會印出內容。Hindsight 的 hooks 仍由它自己的安裝程式註冊，這個目標不動 hooks。

`make handoff` 仍先讀差異報告，逐項提案，**每次寫入前都先問你**。交接優先用各平台的 `mcp add`／`remove`，不手改檔案，也不覆寫帶 header 的既有伺服器。

<a id="maintenance"></a>

### 5. 日常維護

```bash
make doctor                     # 唯讀健康檢查：渲染、已安裝提示、lock、技能來源與公開衛生
make test                       # 以暫存 HOME 跑測試
make skills-list               # 使用原生 CLI 列出全域已安裝 skills
make hygiene                    # 確認 tracked 檔案與範例 build 不含個人值
```

改完 `src/` 或 `local.yaml` 後執行 `make build && make install`；全域主提示的規則維護在 `src/prompt/`，不要修改 `dist/` 的產出來取代來源。改完 `skills/` 內容後，要重新執行 `make skills-install` 才會更新共用全域實體內容，Claude 的個別 symlink 隨即讀取更新後的內容。舊的 `update-upstream` 流程已停用；更新外部技能時先審查上游的目標 commit，再用完整 SHA 更新原生 lock：

```bash
npx --yes skills@1.7.6 add owner/repo#NEW_FULL_COMMIT_SHA --skill SKILL_NAME -a codex --copy -y
make skills-install
```

把 `NEW_FULL_COMMIT_SHA` 與 `SKILL_NAME` 換成已審查的完整 SHA 與技能名稱。第一行保留專案範圍的 `--copy`，更新 `.agents/skills/` 與 `skills-lock.json`；檢查 lock diff 與技能內容後，再套用全域共用安裝及例外副本。不要用未釘選的 `add owner/repo` 或直接套用批次 update 取代此流程。

同一 repo 可能有多個同名技能，更新時也要保留 lock 的 `skillPath`。例如本專案的 `nopua` 使用英文的 `skills/nopua/SKILL.md`，不是中文的根目錄版本；應指定 `wuji-labs/nopua/skills/nopua#NEW_FULL_COMMIT_SHA`，避免只用 `--skill nopua` 選錯來源。

原生 CLI 也支援直接指定來源與技能，例如：

```bash
npx skills add https://github.com/vercel-labs/skills --skill find-skills
```

這是「來源 URL ＋ `--skill`」的用法範例。本專案的 `find-skills` 已經用 `skills@1.7.6` 釘在 `vercel-labs/skills` 的 `50894c1d98bc45ca1ab127213e59d6525065b5e7`，不靠這行未釘 SHA 的指令。要納入或更新可重建清單，仍需改用固定的 CLI 版本與審查過的完整來源 SHA，檢查產生的 lock，再套用全域安裝。

---

## 🙏 致謝與靈感 (Acknowledgements)

- 上游 skill 作者：見技能表中的連結；各 skill 保留其原授權。
- [gomplate](https://docs.gomplate.ca/)：模板渲染。

---

## 📜 授權與宣告

本專案以 MIT 授權釋出（見 [`LICENSE`](LICENSE)）。複製進來的 skill 與透過 CLI 下載的上游 skill 各有自己的授權，來源與授權記錄在 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)。角色人設純屬趣味風格，所有衍生對話與幽默嘲諷均不構成真實世界的財務、法律或生活建議。
