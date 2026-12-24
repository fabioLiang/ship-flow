# 存量 / 半途项目无损接入指南（Brownfield Adoption）

> 适用场景：项目已经做了一半，觉得当前工作流混乱、缺门禁、易冲突或文档失控，想中途引入 **`ship-flow`**。  
> 核心原则：**增量接入、先立护栏、绝不推翻重写业务代码。**

---

## 5 步无损接入流程

### Step 1 · 只读体检（不动任何业务文件）
派只读 `verifier-worker`（或按平台降级顺序执行只读排查），形成精炼体检单：
1. **Git 现场**：当前分支、最新 Commit、是否存在未提交的半截改动、`git log --format='%an <%ae>' | sort -u` 是否暴露个人真实邮箱。
2. **构建与测试现状**：哪些命令现在能跑通（`typecheck` / `test` / `build` / `lint`），哪些本来就是红的。
3. **CI 与仓库卫生**：是否已有 `.github/workflows/`、PR/Issue 模板、合理的 `.gitignore` 与误入 Git 的 `.env*`。
4. **依赖协议与复用度**：是否存在 GPL/AGPL/LGPL 风险包、明显冗余重复造轮子的重包。
5. **隐私与密钥风险**：是否存在本地绝对路径、硬编码密钥/Token、未脱敏的媒体 EXIF/GPS。

### Step 2 · 先立安全基线（Safety Net）
- 从当前主干新建独立分支：`chore/adopt-ship-flow`。
- 将**当前已经能跑通的命令**封装为 `scripts/verify-gates.sh`（拷贝自 `scripts/verify-gates.template.sh`）。
- 若有历史遗留红灯报错，**不要趁接入时顺手大改业务代码**——在 `docs/tickets/` 明确记录为 `known baseline`（已知基线债），确保新门禁先守住「**不新增回归**」。

### Step 3 · 增量补齐最小骨架（Additive Only）
只新增治理骨架，零改动业务源码：
1. 精简 `AGENTS.md`（写清现有目录边界、已确认不变量、`verify-gates.sh` 入口与 Worker 通用执行纪律）；仅主会话编排规则单独放入 `docs/COORDINATOR.md`（拷贝自 `assets/COORDINATOR.template.md`，仅 Coordinator 读取、Worker 跳过——避免自动注入 `AGENTS.md` 的 Worker 误把自己当成总控并节省上下文）。
2. `docs/tickets/<current-phase>.md`（顶部放「可恢复项目现场表」，**`Execution Mode` 默认 `gate`**，把正在进行的任务和体检发现的技术债全部登记为待办工单）。
3. `scripts/privacy-scan.sh`（如体检发现真实密钥泄露，**立即置顶告警提醒用户先轮换**）。
4. 补齐缺失的 `.github/workflows/ci.yml`、`.github/pull_request_template.md` 与 Issue 模板（如已有则增量合并，不粗暴覆盖）。

### Step 4 · 走一轮 `Grill → Plan → Goal`，拿 1 个小 PR 跑通闭环
按以下稳妥优先级排列后续工单，和用户对齐：
1. **P0 止血**：真实密钥/隐私泄露修复、阻断性的构建崩坏；
2. **P1 护栏**：为核心高风险路径补最小单测，消除 `known baseline` 红灯；
3. **P2 解耦**：冻结核心接口契约，为后续多 Agent 互斥并行铺路；
4. **P3 迭代**：推进新功能（同步应用双层 Reuse-First 与反 AI-Slop 筛查）；
5. **P4 门面**：补齐双语 README、展示图脱敏与按需开启 Visual Craft Pass。

> 先用 **1 个小而稳的 Draft PR**（例如 `chore/adopt-ship-flow` 本身）验证 CI、门禁与 `gate` 拍板流程彻底跑通，再扩大到并行开发。

### Step 5 · 合并冲突旧规则
- 连续跑顺 1–2 个 PR 后，再清理或归档仓库里原本重叠/过时的旧开发规范文档，避免两套规则并存打架。
- 接入完成后立即刷新 `docs/tickets/` 现场表，准备进入常规 `ship-flow` 迭代。
