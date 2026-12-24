# 可恢复工单看板、Hard Gates 与独立 QA 规范

## 1. 仓库根目录 `AGENTS.md` 精简骨架

直接拷贝 `assets/AGENTS.template.md` 初始化，控制篇幅、深层细节下沉至 `docs/`：

1. **项目定位与运行时流水线**（1 张简图）
2. **目录结构与依赖边界**（核心逻辑包与 UI/平台层严格解耦）
3. **关键技术不变量**（向后兼容 schema 版本、子路径资源安全 `import.meta.env.BASE_URL`、重型依赖动态 `import()` 懒加载）
4. **双层 Reuse-First、反 AI-Slop 与协议/隐私红线**
5. **全角色执行边界与总控规则外置**：`AGENTS.md` 只保留全角色通用约束与 Worker 执行纪律（仅改 Mandate 内文件、不加载 `ship-flow`、不嵌套派单）；仅主会话使用的编排规则（Control/Execution 分离、`Grill → Plan → Goal`、双模式、派活与角色表）拆至 **`docs/COORDINATOR.md`**（拷贝自 `assets/COORDINATOR.template.md`，仅 Coordinator 读取、Worker 跳过）。为什么拆分：Codex 等工具会自动把根目录 `AGENTS.md` 注入每个 Worker，拆分后能防止 Worker 误把自己当成总控并避免浪费上下文。
6. **Hard Gates 验证命令**（指向 `bash scripts/verify-gates.sh`）

---

## 1.5 从零启动阶段演进纪律（0→1 Vertical-Slice Discipline）

从零构建新项目时，按以下 3 条纪律避免一上来堆砌半成品 UI 导致返工：

1. **先跑通最小可运行闭环（Showcase Harness / Vertical Slice）**：先完成框架无关的核心内核 + 单元测试，并用最小演示入口在真实运行环境验证主流程耗时与正确性，再全面铺开复杂界面。
2. **设计 Token 锁先于主 UI**：在写业务组件前先锁定 `DESIGN_SYSTEM.md` 与隔离样式变量文件（如 `theme.css`，涵盖深/浅双主题与排版节奏），避免风格散落或出现廉价 AI 模板感。
3. **静态与矢量资源真实性检查**：
   - 矢量徽标/图标禁止偷懒使用占位 `<text>`（必须为真实路径、显式 `xmlns`、整数 `width`/`height` 与匹配 `viewBox`）；
   - 从第一版就验证**子路径部署**（如 `/<repo>/`）、本地持久化刷新不丢与离线/PWA 基础可用性。

---

## 2. 可恢复项目现场表（写在 `docs/tickets/<phase>.md` 顶部）

脱离聊天即可跨会话、跨工具接手项目的核心机制。**每个里程碑结束、模式切换、重大变更或交接前必须刷新**：

```markdown
## Recoverable Project State（可恢复项目现场表）

> 接手本项目的任何 Coordinator 或 Worker 在行动前，必须核对 `git branch --show-current`、
> `git rev-parse --short HEAD`、`git status --short` 及 `bash scripts/verify-gates.sh`。

| Field | Current Verified State |
| :--- | :--- |
| **Project / Release Line** | `<owner>/<repo>` · `<version / milestone>` |
| **Execution Mode** | `gate` *(默认 / Agile；显式授权时为 `waterfall (until: <target>, auto-reset: gate)`)* |
| **Base Commit (`main`)** | `<short-sha>` *(PR #<N> merged)* |
| **Active Branch / Phase** | `<branch>` · `<current status>` |
| **Coverage Snapshot** | `<tests count>`, `<bundle size>`, `<i18n keys>`, `<assets count>` |
| **Hard Gate Status** | `<X/X PASS>` · QA: `<status>` · Privacy: `<status>` |
| **Safety Boundaries** | Control/Execution separation; Reuse-First (MIT/Apache-2.0/BSD/CC0); PR gate |
| **Next Step** | `<明确的第一步确定动作>` |
```

### 工单表格格式（Milestone Ticket Table）

```markdown
## Milestone N (MN): <Theme>

| Ticket | Title | Owner | Mandate Scope | 测试要点 | Hard Gate | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| TN.1 | <可验证的小目标> | `<worker-role>` | `<独占目录>` | 解析器：空文件、超大文件、非法编码各一条单测 | `<具体测试/断言/命令>` | Pending / In Progress / Done |
```

> **为什么单列「测试要点」**：`Hard Gate` 只写命令（如 `pnpm test`）不够，命令能跑通不代表测对了关键路径与边界；在 Plan 阶段先写明测试要点能防偷工减料，也让用户拍板前看清“怎么算做完”。详见 [`testing-strategy.md`](./testing-strategy.md)（主会话仅在此规划、不读代码；存量覆盖缺口须派只读 `verifier-worker` 统计）。

---

## 3. Hard Gates 设计原则（统一收口 `scripts/verify-gates.sh`）

用 `scripts/verify-gates.template.sh` 定制为项目统一入口，确保本地、Verifier 与 CI 跑同一套门槛：

1. **静态类型 / 编译检查**：`typecheck` / `tsc --noEmit` / `cargo check` / `go vet` / `ruff`
2. **核心单元与契约测试**：核心算法、解析器、编解码与向后兼容测试
3. **生产构建与体积告警**：零报错，检查主 JS chunk（建议 `< 500 kB`，可选重功能动态 `import()` 懒加载）
4. **子路径构建验证**（部署至子路径时必开）：`VITE_BASE_PATH=/<repo>/` 构建
5. **依赖锁文件一致性**：`pnpm install --frozen-lockfile` / `cargo check --locked` / 对应生态锁定命令
6. **原生多端测试**（桌面端按需）：如 `cargo test --manifest-path apps/desktop/src-tauri/Cargo.toml`

> 每发现一类线上回归，尽量沉淀为自动化断言或 Gate，而不是仅写口头提醒。

---

## 3.5 代码审查（Wave 4：先门禁，再审查）

- **与 Hard Gates 的关系（互补，不替代）**：Hard Gates 只能证明“能编译、测试能过”，证明不了“代码是对的”——安全漏洞、并发竞态、漏掉的边界条件、吞掉的异常与弱测试都可能全绿入主干。因此代码审查是 Hard Gates 之后的第二道语义防线。
- **执行顺序与权限**：每个里程碑收口前、开 Draft PR 之前（`waterfall` 模式下每个阶段亦同），由严格只读的 `verifier-worker` 在 Hard Gates 与隐私扫描跑完后，按 [`code-review.md`](./code-review.md) 逐行审查 `git diff main...HEAD`。
  - 只要存在 **≥ 1 条「阻断」级问题**，即判 Wave 4 门禁未过，只退回对应 Mandate 的 Worker 修复（不越界代改）；
  - 修复后必须**重跑 Hard Gates 和代码审查**，防修补引入新回归（同一根因连修 2 次仍未通过则走下方 §5 止损）；
  - `verifier-worker` 全程严格只读，只出报告，不改任何文件。
- **为何严禁主会话（Coordinator）自己审代码**：即使用户说“帮我 review”，主会话也必须派 `verifier-worker` 执行。原因有二：其一，审查需通读大量 diff 与调用上下文，会挤占主会话用于规划与决策的上下文；其二，守住铁律 1（Control / Execution 严格分离）。在不支持独立子代理的平台上顺序扮演时，须在输出开头标明 `[角色：verifier-worker · 代码审查]` 并保持只读。

---

## 4. 独立实机 QA 清单（UI / Web 项目必做）

`verifier-worker` 跑完命令行门禁后，由 `browser` 子代理打开本地预览（测完**务必关闭**后台 preview daemon）：

1. **基础健康**：HTTP 200，**0 JS/page errors**，**0 控制台错误与关键警告**（如 passive listener `preventDefault` 警告）。
2. **双主题与双端布局**：
   - 桌面端 `1440×900`（深色 & 浅色主题）
   - 移动端 `390×844`（确认 `scrollWidth <= clientWidth`，**0px 横向溢出**，触控栏可用）
3. **关键交互链路实测**：创建/编辑/拖拽/撤销重做/导出下载，核验生成物字节数与结构完整。
4. **双语与边界值**：i18n 键 1:1 对齐（无缺失/重复/空串）；空数据、超长文本与子路径资源加载无 404。
5. **纯 Web 兼容性（若有桌面壳）**：桌面专属入口在纯浏览器模式下严格隐藏，运行时桥接零报错。

---

## 5. 失败止损准则

- 同一根因连续修复尝试 **2 次仍未通过**，或发现架构前提不成立时，**立即停止无效重试**。
- 在 `waterfall` 模式下也**强制复位为 `gate`**：如实记录复现命令、真实报错、已排查假设与可选方案，交由用户拍板。
- **结构化排障与统一报告**：触发止损时（或第一次修复失败时按需主动使用），由负责该问题的对应 **Mandate Worker** 按 [`debug.md`](./debug.md) 执行四步排障（复现 → 隔离 → 诊断 → 修复方案与防复发），并按四段式止损报告写入工单；再由严格只读的 **`verifier-worker`** 复核根因证据链是否站得住（根因未找到时须如实标「未定位」，严禁编造）。之所以强制结构化，是为了避免同思路换写法盲试或只修表面症状，让交由用户拍板的证据清晰可核验。
- **严禁主会话（Coordinator）亲自排障**：加日志、跑复现、改代码均须委派给对应 Mandate Worker，主会话只负责派单与转交报告（避免排障细节占满决策上下文并丢失全局判断视角，同铁律 1）。
- **防复发同步入库**：修复方案获批落地时，必须将对应回归测试与门禁护栏一并沉淀进 `scripts/verify-gates.sh`（延续 §3 原则，防止同类回归二次入主干）。
