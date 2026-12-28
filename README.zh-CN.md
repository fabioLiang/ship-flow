<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="./docs/assets/hero-dark.svg" />
  <source media="(prefers-color-scheme: light)" srcset="./docs/assets/hero-light.svg" />
  <img src="./docs/assets/hero-dark.svg" alt="ship-flow — 通用跨项目全周期多 Agent 开发与发布工作流 Skill" width="100%" />
</picture>

<br />

[![Version](https://img.shields.io/badge/release-v1.3.0-0969DA?style=flat-square)](https://github.com/fabioLiang/ship-flow/releases)
[![CI](https://img.shields.io/github/actions/workflow/status/fabioLiang/ship-flow/ci.yml?branch=main&style=flat-square&label=CI)](https://github.com/fabioLiang/ship-flow/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-1A7F37?style=flat-square)](./LICENSE)
[![Platforms](https://img.shields.io/badge/works_with-Antigravity%20%C2%B7%20Claude%20Code%20%C2%B7%20Codex-6E40C9?style=flat-square)](#快速安装与项目部署)
[![Zero Deps](https://img.shields.io/badge/external_deps-zero-57606A?style=flat-square)](#核心支柱)
[![GitHub Stars](https://img.shields.io/github/stars/fabioLiang/ship-flow?style=social)](https://github.com/fabioLiang/ship-flow)

**独立自包含、跨平台通用的 AI 开发工作流 Skill——无论从零新建还是半途接入，都能稳健推进至可验证、画廊级的开源交付。**

[快速安装与部署](#快速安装与项目部署) · [工作流转](#工作流转) · [核心支柱](#核心支柱) · [看板与指令中心](#看板与指令中心) · [更新与拉取](#更新检查与安全拉取) · [最近更新](#最近更新) · [English](./README.md) | **简体中文**

</div>

---

## 快速安装与项目部署

`ship-flow` 是**零外部依赖、开箱即用的独立 Agent Skill**（`SKILL.md` + `references/` + `scripts/` + `assets/`）。

### 1. Claude Code 插件安装（Claude Code 用户推荐）

在 Claude Code 里执行：

```text
/plugin marketplace add fabioLiang/ship-flow
/plugin install ship-flow@ship-flow
```

对话里直接说 `用 ship-flow …`，或输入 `/ship-flow:ship-flow` 即可调用。更新交给插件系统，自带的 `check-update.sh` 会自动停用：

```bash
claude plugin marketplace update ship-flow
claude plugin update ship-flow@ship-flow   # 然后重启 Claude Code
```

第三方市场默认不自动更新，可在 `/plugin` → **Marketplaces** 里开启。如果之前 clone 过 `~/.claude/skills/ship-flow`，请先删掉该目录，避免技能重复出现（`my-changes.md` 存放在别处，不受影响）。

### 2. Git Clone 全局安装（全平台通用）

```bash
# Antigravity（本地目录版；云端/App 用户在 Skills 里导入一次即可全局通用）
git clone https://github.com/fabioLiang/ship-flow.git ~/.gemini/config/skills/ship-flow

# Claude Code（不用插件时的备选，保留 check-update.sh 自更新）
git clone https://github.com/fabioLiang/ship-flow.git ~/.claude/skills/ship-flow

# Codex / 其他 Agent Skills CLI（推荐：避免改动 ~/.codex 认证与配置，已在 codex-cli 0.177.4 实测；~/.codex/skills/ship-flow 仍作为备选支持）
git clone https://github.com/fabioLiang/ship-flow.git ~/.agents/skills/ship-flow
```

### 3. 部署到单个项目（新项目或做了一半的现有仓库）

在**目标项目根目录**执行（自动移除嵌套 `.git`，不与主仓库冲突）：

```bash
# Antigravity / Codex (.agents/skills/)
mkdir -p .agents/skills && git clone --depth 1 https://github.com/fabioLiang/ship-flow.git .agents/skills/ship-flow && rm -rf .agents/skills/ship-flow/.git

# Claude Code (.claude/skills/)
mkdir -p .claude/skills && git clone --depth 1 https://github.com/fabioLiang/ship-flow.git .claude/skills/ship-flow && rm -rf .claude/skills/ship-flow/.git
```

### 4. 对话内激活（从零新建 vs 半途接入）

- **从零新建（0→1）**：`用 ship-flow 从零搭一个 <项目想法>`
- **半途 / 存量接入**：`用 ship-flow 接入这个现有项目` *（触发 `references/adopt-existing.md` 的 5 步无损接入，绝不推翻现有业务代码）*

---

## 工作流转

```mermaid
flowchart LR
    Start["开场自适应\nguided 新手 / concise 老手"] --> Grill["1. Grill\n追问定边界\n（跳过已说清的）"]
    Grill --> Reuse["复用优先扫描\nGitHub 与主流平台\n（5 项反 AI-Slop 筛查）"]
    Reuse --> Plan["2. Plan\n决策表、分工\n与 Hard Gates"]
    Plan --> Goal["3. Goal 定节奏\ngate/Agile 或 waterfall"]
    Goal --> Waves["4. 多波次并行\n契约先冻结 +\n互斥 Mandate"]
    Waves --> QA["5. 独立验收\n只读门禁 +\n隐私与实机 QA"]
    QA --> Ship["6. 发布闭环\nPR / CI / 部署\n与可选 Tauri v2"]
```

### 自适应上手与双模式状态机（无需记忆 `/` 斜杠指令）

| 维度 | 选项 A（默认） | 选项 B |
| :--- | :--- | :--- |
| **开场风格** | **`guided` 新手引导**：先给 4 步大白话清单，手把手带路 | **`concise` 老手极简**：零教学铺垫，只问关键缺口，极限省 Token |
| **执行模式** | **`gate` / Agile（敏捷拍板）**：过 CI 后停在 **Draft PR** 等你点头再合并 | **`waterfall`（全自动瀑布）**：仅在**关键词 + 明确终点**时启用，到达终点自动复位 `gate` |

> **高危红线兜底** — 即使在 `waterfall` 模式下，遇到 `force-push`、改写历史、删除未合并分支、GPL/AGPL/LGPL 依赖、密钥轮换、付费/外部授权或改全局规则时，**一律强制降级回 `gate` 并停下等你确认**。

### Super-Agent 双层架构（Control / Execution 严格分离）

`ship-flow` 完整内置双层多 Agent 协作架构（完整手册见 [`references/agent-roles.md`](./references/agent-roles.md)）：

- **Control Plane（`Coordinator` 主会话决策层）**：唯一用户入口；负责 `Grill → Plan → Goal`、四类消息分流（咨询 / 查进度 / 改需求 / 新任务）、契约冻结、波次派单与看板刷新——**绝不**直接改业务源码/文档或跑重型构建。
- **Execution Plane（互斥 Mandate 专职子代理层）**：目录交集为空的并行 Workers（`quick-worker`、`docs-worker`、`tooling-worker`、`core-worker`、`assets-data-worker`、`pipeline-worker`、`ui-worker`、`desktop-worker`、只读 `verifier-worker`、`browser`、`release-pr-worker`）；不支持并行 Subagent 的平台自动优雅降级为顺序波次执行。

---

## 核心支柱

| 支柱 | 解决什么问题 |
| :--- | :--- |
| **🧭 原生内置 `Grill → Plan → Goal`** | 在 Antigravity / Claude Code / Codex 上体验完全一致，零平台专属斜杠指令依赖。 |
| **♻️ 双层复用优先 & 反 AI-Slop** | 动手前先扫 GitHub 与主流包/软件发布平台，最大化成熟包与整引擎复用率，严拒一夜零用户 AI 拼装库。 |
| **🧩 Control / Execution 严格分离** | 主会话只做规划、分流与把关，执行一律委派给目录交集为空的专职 Worker，杜绝写冲突。 |
| **🩹 半途项目 5 步无损接入** | 中途接入不推翻业务代码：只读体检 → 安全基线门禁 → 增量骨架 → 小 PR 跑通 → 归档冲突旧规则。 |
| **🔒 隐私审计、README 与审美精修** | 自动扫本地路径、`.env*`、密钥、邮箱、Git 作者与图片 EXIF/GPS；交付双语画廊级基线 + 可选审美精修轮。 |
| **🚀 完整 Git 治理与跨平台发布** | `noreply` 邮箱、Conventional Commits、`git revert` 回滚、Beta → 正式版晋级、可选 Tauri v2 打包与每周 Cron 巡检。 |

---

## 看板与指令中心

`assets/dashboard.template.html` 内置**双视图、深/浅自适应的交互式节点看板**，在关键节点（及你说 `看看板` 时）自动覆写同一份文件：

1. **`📊 运行总览`** — 顶部流程阶段条（`Grill → Plan → Goal → Build → QA → Release`）、`activeNode` 动态高亮拓扑、`运行中 / 已完成 / 总计` Subagent 计数、刷新触发事件、Hard Gates 灯牌、可筛选 Mandate 编队卡片与里程碑进度条。
2. **`⌘ 指令速查`** — 主区直接展示 **`ship-flow` 全部自有通用指令**（附 `推荐` 标签与一键复制按钮）；底部通过**默认折叠的 `<details>` 区域**按标签收纳各平台可选搭配指令（**Antigravity / Claude Code / Codex**），主界面清爽不杂乱。

*（诚实说明：该看板是关键节点自动覆写的单文件快照，秒级实时执行状态请查看宿主平台自带的任务 / 子代理列表。）*

---

## 更新检查与安全拉取

`scripts/check-update.sh` 默认**每 7 天最多检查一次** `fabioLiang/ship-flow` 最新 Release，离线静默跳过，且**未经你确认绝不自动覆盖本地文件**：

```bash
bash <skill_dir>/scripts/check-update.sh                # 7 天静默检查（自动尊重跳过版本）
bash <skill_dir>/scripts/check-update.sh --force        # 跳过缓存立即检查
bash <skill_dir>/scripts/check-update.sh --skip 1.1.0   # 跳过指定版本提示
bash <skill_dir>/scripts/check-update.sh --apply <skill_dir>  # 确认后拉取、校验 SKILL.md、备份至 skills/ 外（${XDG_CACHE_HOME:-~/.cache}/ship-flow/backups/<version>/）并安全替换（失败自动回滚）
```

*Claude Code 插件安装版*：该脚本自动停用，请改用[上文](#1-claude-code-插件安装claude-code-用户推荐)的插件更新命令。

设置 `SHIP_FLOW_NO_UPDATE_CHECK=1` 可完全关闭检查，设置 `SHIP_FLOW_REPO=<owner>/<repo>` 可切换至你的 Fork 仓库。

**为什么采用双层更新**：`--apply` 只替换主干与许可声明并完整保留外部使用者层（`${XDG_CONFIG_HOME:-~/.config}/ship-flow/my-changes.md`，见 [`references/personalization.md`](./references/personalization.md)），仅在微调涉及的主干章节确实变化时逐条提示合并，并硬拒收任何试图放宽安全护栏的条目。

**从 `v1.0.0` / `v1.1.0` 升级？**：请手动删除 `skills/` 下历史遗留的 `ship-flow.bak-*` 目录——它们内含完整 `SKILL.md`，会被 Claude Code / Codex 识别为重复的旧版技能。`--apply` 检测到会提示，但绝不自动删除。

---

## 最近更新

### v1.3.0（最新）
- **更新日期**：`2026-12-28`
- **更新内容**：
  - **可安装的 Claude Code 插件**（`.claude-plugin/plugin.json`、`.claude-plugin/marketplace.json`）：`/plugin marketplace add fabioLiang/ship-flow` + `/plugin install ship-flow@ship-flow` 即可安装；现有文件均未挪动，git clone 装法照常可用。
  - **插件版停用自更新**（`scripts/check-update.sh`、`SKILL.md`）：插件安装由插件系统负责更新；CI 新增版本号一致性校验。

### v1.2.0
- **更新日期**：`2026-12-25`
- **更新内容**：
  - **竞品筛选漏斗与实测安全红线**（`references/competitor-research.md`、`references/reuse-and-screening.md`）：新增按规模分档（小工具轻量不实测）、9 步筛选漏斗（含 Coordinator 亲自复核关键源码）、4 种按部分取舍做法（声称“直接搬代码”必先单独拆出试跑通），以及 7 条实测第三方软件安全红线（启动前查源码、配置哈希指纹前后比对、独立目录去密钥、进程核对与越界即停）。
  - **结构化 6 段 `Grill` 与决策简报模板**（`references/grill.md`、`assets/brief.template.md`、`SKILL.md`、`assets/tickets.template.md`）：固定每题 6 段有据写法（`concise` 压缩竞品依据至 1–3 行，个人偏好题跳过竞品），通过 `docs/brief.md` 维护议程进度、来源标注、定位过关线与前置最小试验，保持 `SKILL.md` 精简不膨胀。

### v1.1.2
- **更新日期**：`2026-12-24`
- **修复**：
  - **跨平台 Python 3 探测与 JSON 回退**（`scripts/check-update.sh`）：在缺少 `jq`/`python3` 的 Windows 11 Git Bash 与精简 Shell（或 `python3` 为微软商店别名占位符）中，`detect_python3()` 按 `python3` → `python` → `py -3` 实测探测并统一使用 UTF-8 与 `sys.argv` 传参（避免更新检查静默失败及跳过双层差异分析）；两者皆缺时回退至纯 `grep`/`sed` 解析 `tag_name` 与 `html_url`。
  - **`--force` 显式报错与 CI 回归测试**：Release JSON 解析失败或标签为空时，`--force` 打印原因并以非零状态退出（默认 7 天静默检查保持静默）；CI 新增 `python`-only（含失效 `python3` 占位）、`py -3`、无 `jq`/无 Python 回退及解析报错测试。

### v1.1.1
- **更新日期**：`2026-12-24`
- **修复**：
  - **更新备份移出 `skills/` 目录**（`scripts/check-update.sh`）：备份改为存放在 `${XDG_CACHE_HOME:-~/.cache}/ship-flow/backups/<version>/`（可通过 `SHIP_FLOW_BACKUP_DIR` 覆盖），附路径护栏与失败回滚——原因是从前同级 `skills/ship-flow.bak-*` 内含完整 `SKILL.md`，会被 Claude Code / Codex 扫成重复旧版技能，存在误加载无隔离护栏旧版的风险。
  - **旧版清理提示、版本解析与 CI 校验**：`--apply` 检测到遗留 `ship-flow.bak-*` 会提示但不自动删除；`OLD_VERSION` 解析兼容 `# ship-flow vX.Y.Z` 标题；CI 验证升级与回滚后 `skills/` 下始终仅存在 1 份 `SKILL.md`。

### v1.1.0
- **更新日期**：`2026-12-24`
- **更新内容**：
  - **Wave 4 逐行代码审查**（`references/code-review.md`）：因为门禁全绿只能证“能编译、测试过”而不能证“逻辑安全无边界漏洞”，新增由严格只读 `verifier-worker` 执行的四维审查清单（安全 / 正确性 / 性能 / 可维护性），严禁主会话自己审代码。
  - **止损四步结构化排障**（`references/debug.md`）：连续 2 次失败止损时，由对应 Mandate Worker 按“复现 → 隔离 → 诊断 → 修复方案与防复发”输出四段报告（未找到必写「未定位」，防复发护栏沉淀至 `scripts/verify-gates.sh`），`verifier-worker` 只读复核。
  - **Plan 阶段测试策略与工单测试要点**（`references/testing-strategy.md`）：工单表在 `Hard Gate` 前新增 `测试要点` / `Test Points` 列，让验收标准在拍板前透明化，严禁 Worker 删、跳或放宽计划内测试。
  - **双层个性化与 Apache-2.0 合规底座**（`references/personalization.md`、`LICENSES/Apache-2.0.txt`、`THIRD_PARTY_NOTICES.md`）：分离主干与外部 `my-changes.md`（不可微调护栏硬拒收、更新冲突比对 + CI 自测），并补全 3 份改编清单的 Apache-2.0 许可声明。
  - **仅限主会话隔离、精简触发与 Codex 推荐路径**（`SKILL.md`、`references/agent-roles.md`、`assets/COORDINATOR.template.md`）：精简 `description` 并加早退与派活隔离条款，将仅主会话编排规则从 `AGENTS.template.md` 拆至 `docs/COORDINATOR.md`（防止自动注入的 Worker 浪费上下文或冒充总控），Codex 全局安装推荐 `~/.agents/skills/ship-flow`。

### v1.0.0
- **更新日期**：`2026-12-20`
- **更新内容**：
  - **首个开源正式版**：独立自包含 19 份 Skill 文件（`SKILL.md`、`CHANGELOG.md`、6 份按需 `references/`、4 份 `scripts/`、7 份 `assets/`）。
  - **新手/老手自适应 & 原生 `Grill → Plan → Goal`**：开场可切 `guided` / `concise`，无需任何平台斜杠指令。
  - **双层 Reuse-First 与 5 项反 AI-Slop 筛查**：覆盖 GitHub 及主流开源/软件发布平台，最大化经验证复用率。
  - **半途项目接入、双模式与完整 Git 治理**：5 步无损接入、持久化 `gate`/`waterfall` 状态机、`.env*` + 可选 EXIF 隐私扫描、可选 Tauri v2 与每周 Cron 巡检。
  - **双视图看板与四模式安全更新器**：内置总览 + 指令速查（含折叠三平台可选指令）及 `check-update.sh`（默认 / `--force` / `--skip` / `--apply`）。

---

<details>
<summary><strong>📦 技术附录 — 完整目录结构（29 份 Skill 文件 + 仓库文件）</strong></summary>

<br />

```text
ship-flow/
├── SKILL.md                              # 总控入口、6 条铁律、双模式与原生 Grill→Plan→Goal
├── CHANGELOG.md                          # 语义化版本变更记录
├── THIRD_PARTY_NOTICES.md                # Apache-2.0 归属、改动说明与非背书声明
├── LICENSES/Apache-2.0.txt               # 改编工程清单适用的 Apache License 2.0 全文
├── references/                           # 按阶段按需加载模块（极省 Token）
│   ├── competitor-research.md            # 分档 9 步竞品漏斗、4 种取舍与 7 条实测安全红线
│   ├── grill.md                          # 固定 6 段 Grill 写法、concise 压缩与过程管理
│   ├── reuse-and-screening.md            # 双层开源复用扫描、4 种取舍与 5 项反 AI-Slop 筛查
│   ├── adopt-existing.md                 # 半途 / 存量项目 5 步无损接入指南
│   ├── agent-roles.md                    # Control/Execution 分离、Mandate 分工与避雷清单
│   ├── ticket-and-gates.md               # 0→1 垂直切片、可恢复现场表、Hard Gates、审查与止损
│   ├── testing-strategy.md               # Step 3 Plan 测试金字塔、模块矩阵与测试要点（Apache-2.0 改写）
│   ├── code-review.md                    # Wave 4 只读 verifier-worker 四维 diff 审查（Apache-2.0 改写）
│   ├── debug.md                          # 止损四步排障与四段式止损报告（Apache-2.0 改写）
│   ├── personalization.md                # 双层个性化微调、安全护栏、提醒节奏与冲突合并
│   ├── readme-and-privacy.md             # 隐私/EXIF/协议审计、README 规范与审美精修轮
│   └── release-and-pulse.md              # Git/GitHub 治理、Tauri v2 发布与每周 Cron 巡检
├── scripts/
│   ├── check-update.sh                   # 7 天静默检查、--force、--skip 与安全回滚 --apply
│   ├── verify-gates.template.sh          # 多栈通用门禁脚本模板（Node/Python/Rust/Go）
│   ├── privacy-scan.template.sh          # 路径、.env*、密钥、邮箱、Git 作者与可选 EXIF 扫描
│   └── gh-pulse.template.sh              # 只读 GitHub + 竞品周检模板
├── assets/
│   ├── AGENTS.template.md                # 可直接拷贝的精简 AGENTS.md 模板（全角色通用）
│   ├── COORDINATOR.template.md           # 仅主会话编排规则模板（拷贝为 docs/COORDINATOR.md，Worker 跳过）
│   ├── brief.template.md                 # 产品简报、Grill 议程、来源标注与前置最小试验模板
│   ├── tickets.template.md               # 含 Execution Mode 的可恢复现场表与工单模板
│   ├── dashboard.template.html           # 双视图交互式快照看板与指令速查中心
│   └── github/                           # 跨栈通用 ci.template.yml、PR 与 Issue 模板
├── docs/assets/hero-{dark,light}.svg     # GitHub 深/浅双主题自适应 SVG Hero
├── .github/workflows/ci.yml              # 自检 CI（bash、YAML、SVG XML、隐私扫描）
├── README.md & README.zh-CN.md           # 1:1 对齐中英文双语文档
└── LICENSE                               # MIT 开源协议
```

</details>

---

## 致谢与合规声明

头脑风暴、规范驱动与工程审查清单理念致谢以下开源 **MIT** 项目：[obra/superpowers](https://github.com/obra/superpowers)、[github/spec-kit](https://github.com/github/spec-kit)、[addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) 与 [Fission-AI/OpenSpec](https://github.com/Fission-AI/OpenSpec)。`ship-flow` 核心工作流独立编写；三份工程清单（`references/code-review.md`、`references/debug.md`、`references/testing-strategy.md`）基于 [anthropics/knowledge-work-plugins](https://github.com/anthropics/knowledge-work-plugins) 的 `engineering` 插件（`v1.2.1`，**Apache-2.0**，原作者：Anthropic）按 `ship-flow` 结构改写（详见 [`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md)），不构成 Anthropic 官方背书。

## 开源许可

核心工作流：[MIT](./LICENSE) © 2026 fabioLiang。三份改写清单（`code-review.md`、`debug.md`、`testing-strategy.md`）：[Apache-2.0](./LICENSES/Apache-2.0.txt)（详见 [`THIRD_PARTY_NOTICES.md`](./THIRD_PARTY_NOTICES.md)）。

---

<div align="center">

### 支持 `ship-flow` ⭐

如果 **ship-flow** 能帮你更稳、更省心地推进项目并少踩 AI 开发的坑，欢迎点一个 **⭐ Star / 收藏** 支持一下！

[![GitHub Stars](https://img.shields.io/github/stars/fabioLiang/ship-flow?style=social)](https://github.com/fabioLiang/ship-flow)

</div>
