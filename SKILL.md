---
name: ship-flow
description: 仅限直接与用户对话的主会话（Coordinator）使用；被派发执行具体任务的 Subagent / Worker 严禁加载。跨平台通用 0→1 / 存量项目开发与发布工作流（Antigravity / Claude Code / Codex）。触发词：ship-flow、从零搭项目、接入现有项目、检查 ship-flow 更新、start from scratch、adopt existing repo、check ship-flow update。
---

# ship-flow — 通用全周期多 Agent 开发与发布工作流（v1.3.0）

> **⚠️ 仅限主会话（Coordinator）阅读**：如果你是被派发执行具体任务的 Subagent / Worker，**请立刻停止阅读本文件**，不要加载任何 `references/`，不要自行走 `Grill → Plan → Goal` 或继续向下派单，严格按派活说明（Mandate）直接完成任务即可。（为什么：全局安装时所有会话都能看到本 Skill；若 Worker 误加载，不仅白耗约 16 KB 上下文，还可能把自己当成总控而拒绝直接干活。）

一套独立自包含、跨平台兼容（Antigravity / Claude Code / Codex）、经过全栈多里程碑实战验证的**可恢复、低冲突、高复用** AI 研发工作流。适用于任何项目类型（Web、工具、跨平台桌面客户端、CLI、后端服务），同时覆盖**从零新建（0→1）**与**半途存量接入（Brownfield）**。

---

## 0. 版本、7 天更新检查与安全拉取升级

- 当前版本：`v1.3.0`（见 [CHANGELOG.md](./CHANGELOG.md)），默认发布仓库：`fabioLiang/ship-flow`（可通过 `SHIP_FLOW_REPO` 覆盖，设 `SHIP_FLOW_NO_UPDATE_CHECK=1` 可完全关闭）。
- **先判断是否为 Claude Code 插件安装**——插件根目录：`${CLAUDE_PLUGIN_ROOT}`。若前面显示的是真实目录路径（而不是带 `$` 的占位符原文），说明由插件系统管理：**跳过本节其余的检查、跳过与拉取步骤，不运行 `check-update.sh`**；用户问更新时，请其执行 `claude plugin marketplace update ship-flow && claude plugin update ship-flow@ship-flow` 后重启会话（或在 `/plugin` 的 Marketplaces 里开启自动更新）。`my-changes.md` 双层个性化照常生效。显示占位符原文则按下文继续。
- **跨平台检查方式**（默认每 7 天最多检查一次；离线或失败时静默跳过，绝不打断干活）：
  - **本地目录安装（Claude Code / Codex 等）**：运行 `bash <skill_dir>/scripts/check-update.sh`（`<skill_dir>` 为本 Skill 所在目录，**不是**用户当前项目目录）。
  - **托管 Skill 环境（如 Antigravity）**：读取本 Skill 的 `scripts/check-update.sh` 逻辑，按 `~/.cache/ship-flow-update-check` 与 `~/.cache/ship-flow-skipped-version` 通过 `gh api repos/${SHIP_FLOW_REPO:-fabioLiang/ship-flow}/releases/latest` 或 `curl` 检查最新版本。
- **发现新版：先提示、绝不偷偷覆盖**：
  > 发现 `ship-flow` 新版本 `vX.Y.Z`（当前 `v1.3.0`），更新摘要：<3–5 条要点>  
  > 是否更新？（回「**更新**」/「**暂不**」/「**跳过此版本**」）
- **完整四指令**：
  - 手动立刻检查：`bash <skill_dir>/scripts/check-update.sh --force`（用户说「检查 ship-flow 更新」时触发）。
  - 跳过指定版本：`bash <skill_dir>/scripts/check-update.sh --skip <version>`（用户说「跳过此版本」时写入跳过缓存）。
  - 授权拉取并安全安装（**仅在用户明确回复「更新」后执行**）：
    - 本地目录版：`bash <skill_dir>/scripts/check-update.sh --apply <skill_dir>`（拉取 Release 包到临时目录 → 校验存在合法 `SKILL.md` → 备份旧版到 `${XDG_CACHE_HOME:-~/.cache}/ship-flow/backups/<old_ver>/`（存放在 `skills/` 目录之外，避免被 Claude Code / Codex 识别为重复技能；可通过 `SHIP_FLOW_BACKUP_DIR` 覆盖） → 替换，失败自动回滚）。从旧版升级的用户请手动清理 `skills/` 目录下历史遗留的 `ship-flow.bak-*`（`--apply` 检测到也会提示，不会自动删除）。
    - 托管 Skill 版：下载最新 Release 压缩包至临时目录，校验 `SKILL.md` 与目录完整性后重新调用平台保存/覆盖接口。
- **双层个性化与安全合并**（详见 [personalization.md](./references/personalization.md)）：之所以把作者主干与使用者习惯拆成两层，是为了升级时确定性区分来源、避免覆盖丢习惯或靠模型猜。启动时先读主干、再读 Skill 目录外的 `${XDG_CONFIG_HOME:-~/.config}/ship-flow/my-changes.md`（可由 `SHIP_FLOW_USER_LAYER` 覆盖；托管环境写不了默认目录时须先问用户存哪），**仅生效 `已采纳` 条目**；受保护的安全护栏（六条铁律、`waterfall` 红线、隐私/Git 安全）严禁微调放宽，遇冲突必拒收并说明原因；未确认习惯记为 `观察中`（默认累计 5 次或满 14 天批量提醒，可调）；更新时保留使用者层并对涉变微调章节逐条询问合并。

---

## 1. 开场自适应：`guided`（新手清晰向导）vs `concise`（老手极简省 Token）

- 若用户**空开场 / 只说「用 ship-flow」/ 需求模糊且未明示风格**，先用 1 句轻提问二选一（省 Token，不长篇说教）：
  > 你想用哪种节奏推进？① **`guided` 新手引导**（先给你清晰 4 步清单，手把手带你理清需求和开干） ② **`concise` 老手极简**（零教学铺垫，只问关键缺口，极限省 Token）
- 若用户已给出完整需求、直接要求极简、或中途喊「切新手 / 切老手」，自动切换，不再多问一回合。

---

## 2. 内置 `Grill → Plan → Goal`（零平台斜杠指令依赖）

即使宿主平台没有 `/grill-me`、`/plan`、`/goal` 命令，**每一轮新项目或新里程碑迭代**都严格走完以下 4 步（单行小修或纯咨询走消息分流 / `quick-worker`，不搞繁文缛节）：

1. **Step 1 · 明晰需求与边界（自由输入）**
   - **`guided` 新手模式**先给出精炼大白话 4 步清单：
     1. **把想法倒出来**：先明晰需求、用户边界和约束——想到什么一次性全说出来就行（干嘛用、给谁看、在哪跑、有没有喜欢的参考），不拘格式。
     2. **智能追问定边界（`Grill`）**：已经说清楚的我不重复问，只把真正不确定、会影响方案的关键点一条条问明白（每题附推荐选项）。
     3. **看方案拍板（`Plan`）**：我先扫描 GitHub 与主流开源平台找成熟高质量可复用方案，出精炼计划给你确认，没点头绝不动代码。
     4. **选节奏开干（`Goal`）**：确认计划后，你选 **Agile（做完一站看一眼再走）** 或 **Waterfall（定好终点自动跑完再验收）**。
   - **`concise` 老手模式**直接消化需求，进入 Step 2。
2. **Step 2 · 内置 `Grill`（边界对齐）**
   - 先**自动提取用户已明确的条件**；能读仓库或搜开源生态确认的先自己查，绝不问废话。
   - 按一行紧凑维度自检缺口：`目标与用户边界 · 运行平台与是否要桌面端 · 开源复用扫描 · 美术方向 · 交付终点与是否开周巡检`。
   - **一次只问 1 题，按固定 6 段写法**（问题+例子 → 初步推荐 → 竞品怎么做[偏好题跳过；`concise` 压至 1–3 行] → 选项利弊 → 最终推荐 → 末行一句话确认）；开场列已定/未定议程、每定一题记入 `docs/brief.md`（标日期与用户/Coordinator 来源）、中途插调研回来先报进度；产品类收口前必问「为什么选我们」与「可测过关线」，高风险假设先做最小试验（详见 [grill.md](./references/grill.md) 与 [competitor-research.md](./references/competitor-research.md)）。
   - 收口时显式确认：**「还有没有其他想补充的细节或新需求？没有的话我们就进入 Plan。」**
3. **Step 3 · 内置 `Plan`（实施计划）**
   - 输出精炼结构化计划：目标、**Reuse-First 复用 vs 自研决策表**（包级 + 成熟项目/引擎级双层复用，过 5 项反 AI-Slop 筛查，见 [reuse-and-screening.md](./references/reuse-and-screening.md)）、画风方向（新 UI 项目先给 2–3 套风格方向供选，不锁死单一审美）、互斥 Mandate 分工、每张工单的测试要点（仅在 Plan 阶段规划、不读代码，详见 [testing-strategy.md](./references/testing-strategy.md)）、Hard Gates 与验收标准。
   - **明确停下等用户回复确认**，不依赖任何平台的 Proceed 按钮。
4. **Step 4 · 锁 `Goal` 与选推进节奏（`gate` / Agile vs `waterfall`）**
   - 计划确认后用大白话二选一，并将状态持久化写入 `docs/tickets/<phase>.md` 的 `Execution Mode` 字段（防压缩或跨会话失忆）：

| 模式 | 别名 / 触发口令（无需 `/` 前缀） | 执行与合并行为 |
| :--- | :--- | :--- |
| **`gate`（默认 · 敏捷阶段拍板）** | **`agile` / 敏捷**；无需打指令；途中说「**切回 gate**」/「**先停下等我拍板**」/「**mode: gate**」 | 做完一站看一眼：特性分支 → Hard Gates → 独立 QA → 开 **Draft PR** 过 CI → **停下等你点头再合并/打 Tag** |
| **`waterfall`（显式授权 · 全自动瀑布）** | **必须同时给关键词 + 明确终点**：「**waterfall 跑到 M3 上线**」/「**全自动瀑布，终点 PR 合并**」/「**mode: waterfall, until: v1.0**」 | 回显范围并写入现场表 → 连续推进约定里程碑（每阶段仍走分支 + 门禁 + QA + PR 过 CI）→ 自动合并 `main`、验证部署、产出验收报告 |

### 防误触与强制降级红线
- **缺终点不启动**：只提 `waterfall` 未说明终点范围时，先问一句确认终点，绝不擅自自动合并。
- **自动复位 `gate`**：到达授权终点 / 用户随时喊停 / 定时 Cron 巡检唤醒 / 同一根因连续修复 2 次失败（止损，按 [debug.md](./references/debug.md) 出报告，禁止主会话亲自排障）。
- **即使 `waterfall` 也绝对禁止越过（强制降级回 `gate`）**：`force-push` 或重写 Git 历史、删除未合并分支、引入 GPL/AGPL/LGPL 依赖或更换开源协议、发现真实密钥/隐私泄露需轮换凭证、接入付费服务或外部账号授权、修改全局系统规则。

---

## 3. 六条不可突破的核心铁律

1. **Control / Execution 严格分离**：主会话（Coordinator）是唯一用户决策入口，**不直接编写/修改业务源码、文档或跑重型构建/测试**；所有开发、文档、脚本、验证、Git/PR 均委派给互斥 Mandate 的专职 Worker（极小改动也派 `quick-worker`）。
2. **最大化高质开源复用 & 反 AI-Slop**：立项与新功能前必扫 GitHub 及主流开源/软件发布平台，**能复用成熟经验证方案绝不手搓**（覆盖包级 + 成熟引擎/项目级复用，严格限定 **MIT / Apache-2.0 / BSD / CC0 / ISC**，拒用一夜 AI 拼装库）。
3. **契约先冻结、并行必互斥**：共享工作区并行写入前，先冻结共享接口/类型契约并同步依赖锁文件，再为同波次 Worker 分配**交集为空的目录 Mandate**。
4. **仓库真相源可恢复**：长任务状态落在 `AGENTS.md` + `docs/tickets/<phase>.md` 顶部「可恢复项目现场表」。恢复时先核对 `git branch`、`HEAD`、`git status` 与门禁结果。
5. **独立只读复核 + Hard Gates**：里程碑收口前必由只读 `verifier-worker` 跑通 `scripts/verify-gates.sh`、`scripts/privacy-scan.sh` 与独立实机 QA（UI 项目含桌面 + 移动零报错/零横向溢出）。代码审查见 [code-review.md](./references/code-review.md)（仅 `verifier-worker` 执行，禁止主会话审查）。
6. **隐私与 Git/GitHub 安全**：零个人姓名、零本机路径、零个人时区/住址、零真实邮箱（使用 GitHub `users.noreply.github.com`）、零密钥、零 `.env` 入库、零未脱敏样张 EXIF/GPS。任何变更走特性分支 + PR，**未经授权绝不直推 `main`**。

---

## 4. 双入口与阶段按需路由表（节约 Token，按需读取）

- **从零新建项目（0→1）**：直接从 **P0** 开始（遵循 [ticket-and-gates.md](./references/ticket-and-gates.md) 的「0→1 垂直切片演进纪律」）。
- **半途 / 存量项目接入（Brownfield）**：**先读 [references/adopt-existing.md](./references/adopt-existing.md)** 做 5 步无损接入，再进入常规迭代。

| 阶段 | 核心产出 | 按需加载模块 / 模板 |
| :--- | :--- | :--- |
| **P0 · 立项、竞品扫描、定画风与骨架** | 竞品漏斗与复用决策表、2–3 套画风方向拍板 + `DESIGN_SYSTEM.md`（UI 项目）、`AGENTS.md`、`docs/COORDINATOR.md`、`docs/brief.md`、`docs/tickets/` 现场表、门禁/隐私脚本、GitHub CI/PR/Issue 模板 | [competitor-research.md](./references/competitor-research.md) · [grill.md](./references/grill.md) · [reuse-and-screening.md](./references/reuse-and-screening.md) · [readme-and-privacy.md](./references/readme-and-privacy.md) *(§2 美术定调)* · [agent-roles.md](./references/agent-roles.md) · [ticket-and-gates.md](./references/ticket-and-gates.md) · [AGENTS.template.md](./assets/AGENTS.template.md) · [COORDINATOR.template.md](./assets/COORDINATOR.template.md) · [brief.template.md](./assets/brief.template.md) · [tickets.template.md](./assets/tickets.template.md) · [verify-gates.template.sh](./scripts/verify-gates.template.sh) · [assets/github/](./assets/github/ci.template.yml) |
| **P1 · 垂直切片、契约冻结与多波次并行** | 先跑通最小核心验证（Vertical Slice）再铺主 UI（先锁 Token）；冻结共享类型 + 锁文件 → 互斥 Mandate 分波次并行 | [agent-roles.md](./references/agent-roles.md) · [ticket-and-gates.md](./references/ticket-and-gates.md) *(§1.5)* |
| **P2 · 门禁、实机 QA 与止损** | 只读 `verifier-worker` 跑全套 Hard Gates、代码审查（仅 verifier-worker，禁主会话）、包体积检查、矢量/静态资源真实性、桌面 + 移动实机 QA、i18n 对齐、2 次失败止损 | [ticket-and-gates.md](./references/ticket-and-gates.md) · [code-review.md](./references/code-review.md) · [debug.md](./references/debug.md) |
| **P3 · 隐私审计、README 与审美精修** | 全库路径/时区/邮箱/密钥/`.env`/EXIF 扫描脱敏；画廊级双语 README 基线；按需开启 **Visual Craft Pass（审美精修轮）** | [readme-and-privacy.md](./references/readme-and-privacy.md) · [privacy-scan.template.sh](./scripts/privacy-scan.template.sh) |
| **P4 · Git 治理、部署与桌面发布** | `noreply` / Conventional Commits / `git revert` 回滚、PR/CI/部署闭环、Beta→正式版晋级；**桌面端按需启用** Tauri v2 壳 + 跨平台 Actions 发布 | [release-and-pulse.md](./references/release-and-pulse.md) |
| **P5 · 持续巡检（按需）** | 上线后按需开启每周 Cron 只读巡检（Issues / PR / CI + 竞品动态），结果只出周报，改动一律走 Draft PR | [release-and-pulse.md](./references/release-and-pulse.md) · [gh-pulse.template.sh](./scripts/gh-pulse.template.sh) |

---

## 5. 交互式运行看板（单文件节点自动覆写 · 平台中立）

- 模板：[assets/dashboard.template.html](./assets/dashboard.template.html)（遵守语义主题变量，自动适配深/浅主题）。
- **数据来源（平台中立）**：实读 `docs/tickets/<phase>.md` 与真实 Hard Gate 证据；如宿主平台提供活跃子代理列表则实时读取子代理数量与状态，否则直接依据工单表渲染，严禁编造进度。
- **展示核心**：顶部双视图切换（`运行总览` | **`指令速查`**）。
  - `运行总览`：顶部 `Grill → Plan → Goal → Build → QA → Release` 阶段条、`gate`/`waterfall` 模式与终点、`activeNode` 动态高亮拓扑、`运行中 / 已完成 / 总计` Subagent 计数、`触发事件` 与 `最后更新` 时间戳、可筛选 Mandate 卡片与门禁灯牌。
  - `指令速查`：默认直展 `ship-flow` 自有通用指令（按分组 + `推荐` 标签 + 一键复制）；底部默认折叠（`<details>`）收纳各平台可选搭配指令（**Antigravity / Claude Code / Codex**），保持主界面清爽不杂乱。
- **防冻住机制**：每次关键节点（锁 `Goal`、开波次、子代理完成、门禁/QA 出结果、切模式、PR 合并）或用户说「**看看板 / 看架构 / 刷新进度**」时，**覆写同一个** `ship_flow_dashboard.html` Artifact（不堆多张旧卡片），并诚实注明「关键节点自动更新；秒级执行状态请看宿主平台原生任务/子代理列表」。

---

## 6. 跨平台优雅降级与来源致谢

- **Antigravity / Claude Code / Codex 通用降级**：
  - 交互弹窗不可用 → 改用编号文本选项；
  - 并行 Subagent 不可用 → 主会话按 P1 波次顺序执行并保持契约先冻结；
  - HTML 看板不可用 → 输出精炼 Mermaid + Markdown 阶段与编队状态表；
  - 原生 Cron 不可用 → 改为手动运行 `scripts/gh-pulse.sh` 或配置 GitHub Actions `schedule`。
- **理念致谢与第三方声明**：核心工作流独立编写；需求对齐、规范驱动与工程检查清单方面参考并致谢以下成熟 MIT 开源项目：`obra/superpowers`、`github/spec-kit`、`addyosmani/agent-skills`、`Fission-AI/OpenSpec`。三份工程清单（`references/code-review.md`、`references/debug.md`、`references/testing-strategy.md`）基于 `anthropics/knowledge-work-plugins` 的 `engineering` 插件（`v1.2.1`，Apache-2.0，原作者 Anthropic）按 `ship-flow` 结构改写，非逐字照搬且不构成官方背书（之所以单列声明，是为清晰区分 MIT 核心与 Apache-2.0 衍生清单的许可边界，详见 [THIRD_PARTY_NOTICES.md](./THIRD_PARTY_NOTICES.md) 与 [LICENSES/Apache-2.0.txt](./LICENSES/Apache-2.0.txt)）。
