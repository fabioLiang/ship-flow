# 完整 Git / GitHub 治理、跨平台桌面端发布与 Cron 巡检

## 1. 仓内卫生与提交规范

- **Git 提交邮箱隐私保护**：新仓先核查 `git config user.email`，推荐使用 GitHub 提供的 `<id>+<handle>@users.noreply.github.com`，避免将真实个人邮箱写入公开提交历史。
- **`.gitignore` 基线**：确保 `node_modules/`、`dist/`、`target/`、`.env*`、临时截图、`*.bak-*` 与系统垃圾文件（`.DS_Store`、`Thumbs.db`）均被忽略。
- **分支命名**：`feat/<milestone>-<slug>`、`fix/<slug>`、`docs/<slug>`、`chore/<slug>`。
- **Conventional Commits**：`<type>(<scope>): <imperative summary>`（常用：`feat`、`fix`、`docs`、`chore`、`refactor`、`test`）；修复 Issue 时在 PR 描述里写 `Closes #<N>` 自动关联关闭。
- **合并策略**：特性里程碑默认 Merge Commit 保留完整阶段脉络（零碎小修可用 Squash）；合并后立即删除已合并的远端与本地特性分支。
- **GitHub 标准模板**：新仓初始化时从 `assets/github/` 拷贝 `ci.template.yml` → `.github/workflows/ci.yml`、`pull_request_template.md` → `.github/pull_request_template.md`、`bug_report.md` / `feature_request.md` → `.github/ISSUE_TEMPLATE/`。

---

## 2. 标准分支 → PR → CI → 部署闭环

由 `git-pr-worker` / `release-pr-worker` 执行（**绝不**将 `gh ... && git ...` 串联在同一命令中）：

1. 确认 `main` 工作区干净并与 `origin/main` 同步，新建语义化特性分支。
2. 核对 `git status --short`，确保 `target/`、`dist/`、`node_modules/`、临时文件未混入。
3. **独立执行** `gh auth status` 确认鉴权正常，再执行 `git push`。
4. **按当前模式开 PR**：
   - **`gate` / Agile 模式（默认）**：`gh pr create --draft`，附验收证据表，停下等用户审阅拍板。
   - **`waterfall` 模式（显式授权且在终点范围内）**：`gh pr create` → `gh pr checks <N> --watch` 确认 CI 全绿 → `gh pr merge <N> --merge --delete-branch` → 切回 `main` 拉取最新并验证干净。
5. **验证部署**：若配置 GitHub Pages 或线上 CD，确认 `main` 上 CI 与 Deploy workflow 均完成且为 `success`，记录真实 Run URL。

---

## 3. 安全回滚、Hotfix 与 Release 生命周期

- **线上回滚（严禁 `reset --hard` + `force-push`）**：
  - 从最新 `main` 新建 `fix/revert-<pr-or-sha>`，执行 `git revert -m 1 <merge-sha>`（普通提交用 `git revert <sha>`），走 PR 过 CI 后合并。
- **紧急 Hotfix**：从 `main` 拉 `fix/hotfix-<issue>`，最小改动 + 回归单测 + 门禁全绿 + PR 合并部署。
- **Release 生命周期（Beta → 正式版）**：
  1. 首次包含未在真机全覆盖验证的平台（如云端 Linux 构建 macOS/Windows 安装包）时，先打 Pre-release 附注标签：
     ```bash
     git tag -a vX.Y.Z-beta.1 -m "<Release title>"
     git push origin vX.Y.Z-beta.1
     ```
  2. 真机验证通过后，在 GitHub Releases 页面将 `beta` 晋级为正式版 `vX.Y.Z`（或新打 `vX.Y.Z` 标签），同步更新 `CHANGELOG.md` / README `最近更新`，并清理陈旧过期分支。

### 绝对禁止的 GitHub 高危动作
- 严禁未经授权 `git push origin main` 或 `git push --force` / 重写历史；
- 严禁擅自修改仓库 Visibility、Secrets、分支保护规则或协作者权限；
- 严禁擅自关闭他人未确认的 Issue 或删除未合并分支。

---

## 4. 桌面端 / Tauri v2 跨平台发布（按需启用）

遵循**零 UI 重复**架构：`apps/desktop` 不复制前端代码，直接打包复用 `apps/web/dist`：

1. **薄原生桥接层**：通过 `isTauriDesktop()`（检测 `window.__TAURI_INTERNALS__`）按需**动态 `import('@tauri-apps/api/core' | 'event')`**，确保纯 Web 构建零开销、桌面入口在纯浏览器严格隐藏。
2. **成熟 crate 复用优先**（MIT / Apache-2.0 / CC0）：`tauri` v2、`tauri-plugin-dialog`、`tauri-plugin-fs`、`fontdb`（系统字体）、`notify` + `notify-debouncer-mini`（目录监听）。
3. **写盘安全与隔离**：文件名基名净化防路径穿越（拦截 `..`、`/`、`\`、控制字符）+ 原子临时文件替换 + Rust `#[cfg(test)]` 单测；`apps/desktop/package.json` 不放会与 Web CI 冲突的 `typecheck` 脚本，且 `.gitignore` 忽略 `src-tauri/target/`。
4. **跨平台 Release Actions（`.github/workflows/desktop-release.yml`）**：监听 `push` tags `v*` 与 `workflow_dispatch`，矩阵覆盖 `macos-latest`（`aarch64-apple-darwin`）、`windows-latest`、`ubuntu-22.04`（装 WebKit 依赖），复用 `tauri-apps/tauri-action@v0` 与 `swatinem/rust-cache@v2`，输出 Pre-release 安装包；推送 Tag 后记录 Actions Run 链接即可，无需死等 macOS Runner 结束。

---

## 5. 每周 GitHub 反馈与竞品只读巡检（按需开启）

- 将 `scripts/gh-pulse.template.sh` 拷贝为 `scripts/gh-pulse.sh`，填入 `<owner>/<repo>` 与 5–8 个核心竞品仓库。
- 有原生 Cron 能力的平台配置每周一次（如 `0 9 * * 1`，用户本地时区，恢复 Coordinator 会话）；无原生 Cron 平台可手动跑或用 GitHub Actions `schedule`。
- 唤醒后派 `quick-worker` 只读执行，汇报 Open Issues / Open PRs / 最近 5 次 Actions 与竞品动态；**巡检唤醒自动处于 `gate` 模式，绝不自动改代码或推送 `main`**。
