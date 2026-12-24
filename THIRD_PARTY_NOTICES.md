# Third-Party Notices（第三方许可与改编声明）

## 为什么需要本文件

`ship-flow` 的核心工作流与模板采用 MIT 协议（见 [`LICENSE`](./LICENSE)），而仓库中三份工程检查清单参考并改写自 Apache License 2.0 协议的开源插件。依据 Apache-2.0 第 4 条（Redistribution）与第 6 条（Trademarks），我们需要：

1. 随仓库附带完整的 Apache-2.0 许可证全文，确保下游使用者无需自行外链追溯许可条款；
2. 逐项标注改编文件的原始来源、原作者与变更说明，避免混淆 MIT 核心与 Apache-2.0 衍生文档的许可边界；
3. 明确声明改编不构成原作者背书，也不授予任何商标使用权。

---

## Apache License 2.0 改编清单

- **来源仓库**：`https://github.com/anthropics/knowledge-work-plugins`
- **上游组件与版本**：`engineering` 插件 `v1.2.1`
- **原作者（Original Author）**：`Anthropic`
- **适用许可证**：`Apache License 2.0`（全文见 [`LICENSES/Apache-2.0.txt`](./LICENSES/Apache-2.0.txt)）
- **改动声明**：以下 3 份文件均**已按 `ship-flow` 结构修改**——重新组织为适配 `ship-flow` 的角色分工、触发时机、严格只读复核 / 失败止损 / Plan 工作流与中文输出表格，**不是逐字复制粘贴**。

| 本仓库文件 | 上游源路径（`v1.2.1`） | 改编说明 |
| :--- | :--- | :--- |
| `references/code-review.md` | `engineering/skills/code-review/SKILL.md` | 已按 `ship-flow` 结构修改：绑定至 Wave 4 严格只读 `verifier-worker`、加入禁止主会话自审红线与跨平台降级标注、移除外部连接器占位符、重构为 `阻断`/`建议` 分表并增加 Mandate 退回列与复审/止损规则。 |
| `references/debug.md` | `engineering/skills/debug/SKILL.md` | 已按 `ship-flow` 结构修改：绑定止损触发条件、Mandate Worker 四步排障与 `verifier-worker` 只读复核分工、加入禁止主会话排障红线与跨平台降级标记、移除外部连接器占位符，对齐四段式止损报告与 `scripts/verify-gates.sh` 防复发护栏。 |
| `references/testing-strategy.md` | `engineering/skills/testing-strategy/SKILL.md` | 已按 `ship-flow` 结构修改：绑定 Step 3 `Plan` 规划阶段、明确主会话仅规划不读代码及覆盖缺口交由只读 `verifier-worker` 盘点的分工、融入工单表「测试要点」列与实机 QA，并加入严禁删/跳/放宽计划测试的红线。 |

---

## 上游 `NOTICE` 文件核查记录

- **截至 `2026-12-20`**：上游仓库 `anthropics/knowledge-work-plugins` 根目录**无 `NOTICE` 文件**。
- **后续维护要求**：依据 Apache-2.0 第 4(d) 条，若上游未来新增 `NOTICE` 文件，必须在同步更新上述清单时将其与本衍生文件相关的归属声明完整保留于本文件中。

---

## 非背书声明与许可证边界

- 本仓库对上述 Apache-2.0 材料的引用与改写**不构成 Anthropic 对 `ship-flow` 的任何官方背书、赞助或关联关系**，亦不授予任何 Anthropic 名称、标识或商标的使用权（仅按 Apache-2.0 第 6 条要求用于合理说明作品来源）。
- 除上述明确列出的 Apache-2.0 改编文件外，`ship-flow` 核心工作流、脚本、模板与其余文档继续采用 **MIT License**（见 [`./LICENSE`](./LICENSE)）。
- 纯理念参考的 MIT 开源项目致谢（未做文件改写）见 [`SKILL.md`](./SKILL.md) 第 6 节。
