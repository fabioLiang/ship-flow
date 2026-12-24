# Agent 角色分工、互斥 Mandate 与调度纪律

## 1. Control Plane vs. Execution Plane 分离红线

```mermaid
flowchart TB
    User["用户 (目标设定 / 关键拍板 / 验收)"]
    Coord["Coordinator 主会话 (Control Plane)\n永不直接改业务源码、文档或跑重构建"]
    Truth["Repo Truth 仓库真相源\nAGENTS.md + docs/tickets/ + scripts/"]
    Workers["专职 Workers (Execution Plane)\n严格互斥目录 Mandate 并行"]
    Verifier["verifier-worker / browser (只读复核)\nHard Gates + 隐私扫描 + 代码审查 + 实机 QA"]
    GitHub["GitHub 反馈闭环\nPR / CI / 部署 / 只读 Pulse"]

    User <-->|"自然语言目标 / 决策 / 简报"| Coord
    Coord -->|"冻结契约 + 派发互斥 Mandate"| Workers
    Workers -->|"产物清单"| Verifier
    Verifier -->|"实测证据"| Coord
    Workers <--> Truth
    Coord -.->|"授权后经 release-pr-worker"| GitHub
```

- **允许 Coordinator 直接做的事**：需求对齐（`Grill`/`Plan`/`Goal`）、消息分流、读取少量关键状态文件、定义/派发/通讯 Subagent、更新原生进度清单与快照看板、配置定时 Trigger、撰写最终交付摘要（如 `walkthrough.md`）。
- **禁止 Coordinator 直接做的事**：修改业务源码/文档/脚本、在主会话跑耗时构建或全量测试、未经授权推送 `main` 或重写历史。哪怕只有 1 行小修，也派给 `quick-worker` 或对应 Mandate Worker。
- **跨平台顺序降级**：若宿主环境（如部分 CLI 会话）不支持并行 Subagent，Coordinator 按同一波次顺序执行各角色职责，但仍严格遵守「契约先冻结 → 实现 → 独立复核检查清单」顺序。
- **派活 Prompt 必带隔离条款**：每次派活给 Worker 时，必须在 Prompt 中显式附上：`不要加载 ship-flow，不要自己走 Grill / Plan / Goal 或继续向下派子代理，严格按本 Mandate 直接执行并回报结果。`（为什么：全局安装的 `ship-flow` 对子代理同样可见；若派活说明提到“敏捷”或“多 agent”等常见词，隔离条款可防止 Worker 误加载总控规范、白耗上下文或冒充 Coordinator 拒绝执行。）

---

## 2. 通用 Worker 角色与互斥 Mandate 模板

可根据项目技术栈裁剪角色名；铁律是**同一波次并发执行的 Worker 之间目录集合交集必须为空**：

| 角色 | 典型 Mandate Scope（独占目录） | 核心职责 | 严禁越界 |
| :--- | :--- | :--- | :--- |
| **`quick-worker`** | `scripts/**`、指定单文件小修 | 门禁/巡检脚本、小 Bug 修复、执行只读 `gh-pulse.sh` | 越界修改核心业务目录、擅自 Git 推送 |
| **`docs-worker`** | `docs/**`、`AGENTS.md`、`ARCHITECTURE.md`、`README*.md` | 架构文档、工单现场表更新、画廊级双语 README 与 `docs/assets/` | 修改源码或构建配置 |
| **`tooling-worker`** | `package.json`、lockfile、构建配置（`vite.config.*` 等）、`.github/workflows/**` | 安装合规依赖、同步 lockfile（确保锁定安装通过）、拆包优化、CI 配置 | 修改业务源码 |
| **`core-worker` / `engine-worker`** | 核心算法/内核包（如 `packages/core/src/{domain,render,presets}/` + 单测） | 框架无关纯逻辑内核、核心单元测试 | 引入 UI 框架依赖、擅改冻结契约 |
| **`assets-data-worker`** | 类型契约与解析/资产（如 `packages/core/src/{types,parser}/` + `public/{logos,samples}/`） | 契约冻结、解析器/标准化、合规矢量资源与脱敏样张 | 修改 UI 组件与管线 |
| **`pipeline-worker`** | 后台线程/存储/平台桥接（如 `apps/web/src/{workers,services}/`） | Worker、本地持久化、导入导出适配器、懒加载动态模块、桌面桥接 | 修改 UI 组件、样式或文案 |
| **`ui-worker`** | 界面层（如 `apps/web/src/{components,styles,store,i18n}/`、`App.tsx`） | 交互界面、Design Token 样式、响应式布局、双语 i18n 1:1 对齐 | 把重计算塞进主线程、绕过 Token 硬编码颜色 |
| **`desktop-worker`** *(按需)* | `apps/desktop/**`、`.github/workflows/desktop-release.yml` | Tauri v2 / Rust 原生壳（零 UI 重复复用 Web `dist/`）、系统集成与单测 | 复制一份前端代码维护 |
| **`verifier-worker`** | **严格只读** | 跑 `scripts/verify-gates.sh`、包体积检查、`scripts/privacy-scan.sh`、按 [`code-review.md`](./code-review.md) 审查本次 diff、链接/i18n 校验 | 修改任何仓库文件 |
| **`browser`** *(UI 项目)* | 临时本地预览页（只读交互） | 桌面 + 移动实机 QA、0 报错/0 溢出验证、采集 README 真实截图与样张 | 结束后遗留后台 preview 进程 |
| **`git-pr-worker` / `release-pr-worker`** | Git 分支、PR、CI 观察、Tag | 分支切换、提交、`gh auth status` → push → PR → 盯 CI → 授权合并 → Pages/Tag 验证 | 串联 `gh ... && git ...`；未授权直推 `main` |

---

## 3. 多波次并行执行法（Wave Pattern）

共享工作区（无自动 per-agent git worktree）下按波次推进即可实现 **0 文件冲突**：

1. **Wave 0（准备）**：`git-pr-worker` 从最新 `main` 拉特性分支。
2. **Wave 1（契约与依赖冻结）**：`assets-data-worker` 冻结纯增量向后兼容类型契约并过 `typecheck`；`tooling-worker` 并行安装筛选合格的依赖并同步 lockfile。
3. **Wave 2（核心实现）**：`core-worker` 实现内核与单测；若有多个互不依赖子包可并行。
4. **Wave 3（管线 + UI + 文档并行）**：`pipeline-worker` ∥ `ui-worker` ∥ `docs-worker`（预先约定精确文件路径与导出签名，避免互相改对方文件）。
5. **Wave 4（独立验收 + 止损修补）**：`verifier-worker` 先跑 Hard Gates 与隐私扫描，再按 [`code-review.md`](./code-review.md) 逐行审查 `git diff main...HEAD`（UI 项目并配合 `browser` QA）→ 有阻断缺陷只退回对应 Mandate Worker 精准修复 → 修完重跑门禁与审查至全绿（为什么：门禁验构建与测试，代码审查兜住安全、并发、边界与吞异常；且严禁主会话自己审代码，避免大 diff 挤占决策上下文并守住铁律 1）。
6. **Wave 5（发布）**：`release-pr-worker` 提交 PR → 过 CI → 按 `gate`/`waterfall` 处理合并与部署验证。

---

## 4. 消息分流纪律（Message Router）

后台 Worker 执行期间，Coordinator 必须显式区分用户的每条新消息：

1. **临时咨询**：基于仓库真相源直接回答，不打断后台执行。
2. **进度查询**：读取 `docs/tickets/` 与已回传证据，严格区分 **「已验证通过」「进行中」「未知」**，绝不靠印象报绿。
3. **需求变更**：先更新对应工单验收条件，再明确通知受影响 Worker 调整并补测，不假设后台自动感知。
4. **新独立任务**：先核查 Mandate 无冲突再建工单派给空闲 Worker；若目录冲突则排队等待当前 Worker 落盘。

---

## 5. 实战避雷清单

- **忘同步 lockfile 导致 CI 挂掉**：任何增删依赖的任务完成后，必须跑 `pnpm install --frozen-lockfile`（或对应生态锁定命令）校验。
- **Mandate 冲突或环境重启**：子代理因 Mandate 拒绝写目标文件时，切换到正确 Mandate 的 Worker；环境重启后先查 `git status --short` 确认无半截写入再重派。
- **严格依赖隔离下 Vite 对象式拆包报错**：传递依赖（如仅装在 `core` 里的库）用对象式 `manualChunks` 会报无法解析，改用函数式 `manualChunks(id)` 按 `/node_modules/` 路径匹配。
- **`gh` 与 `git` 命令分离**：永远单独执行 `gh auth status` 后再 `git push`，绝不用 `&&` 拼在一条命令里。
- **远程容器 `localhost` 不可直达用户浏览器**：预览测试用 `browser` 子代理完成；面向用户的最终验收应部署到 GitHub Pages 或预览环境。
- **子路径构建预览一致性**：用 `VITE_BASE_PATH=/<repo>/` 构建后，本地 `vite preview` 也必须带相同的 `VITE_BASE_PATH=/<repo>/` 环境变量并访问 `http://127.0.0.1:4173/<repo>/`。
