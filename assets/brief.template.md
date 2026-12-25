# <Project Name> — Product Brief & Grill Log (`docs/brief.md`)

> **Why separate from `docs/tickets/`?** This file tracks the `Grill` agenda, decision provenance, positioning, and pre-`Plan` spike results for the Coordinator and user. Keeping it separate from `docs/tickets/<phase>.md` prevents injecting lengthy discovery notes into every Worker's task context.

---

## 1. Grill 议程与进度（Agenda & Progress）

> 中途插入竞品调研或最小试验回来时，Coordinator 第一句必须对照本表汇报 **「已定了什么、还剩什么」**；影响后续答案的题排在前面。

| # | 议题 | 依赖 | 状态（已定 / 未定 / 排队中） | 日期 |
| :--- | :--- | :--- | :--- | :--- |
| 1 | <目标与用户边界> | — | 未定 | YYYY-MM-DD |
| 2 | <核心差异化与运行平台> | #1 | 未定 | YYYY-MM-DD |
| 3 | <用户为什么选我们、不选成熟产品> *(产品类必问)* | #1, #2 | 未定 | YYYY-MM-DD |
| 4 | <可测过关线（质量 / 成本 / 交接 / 打扰次数）> *(产品类必问)* | #3 | 未定 | YYYY-MM-DD |

---

## 2. 已定决策简报（Decision Log）

> 每定一题立即落一行，清晰区分 **「用户提出」** 与 **「Coordinator 补充」**，并标明竞品依据级别（`实测` / `源码` / `文档` / `讨论` / `无需竞品`）。

| 日期 | 议题 | 用户原意 | 决定内容 | 来源（用户提出 / Coordinator 补充） | 竞品依据 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| YYYY-MM-DD | <议题名称> | <尽量保留用户原话要点> | <最终确认结论> | <用户提出 / Coordinator 补充> | <实测 / 源码 / 文档 / 讨论 / 无需竞品> |

---

## 3. 产品定位与可测过关线（Positioning & Acceptance Bar）

- **用户为什么选我们**：<一句话核心差异化优势>
- **明确哪些不做（Non-Goals）**：<防止范围蔓延的边界清单>
- **可测过关线**：
  - 质量：<如关键任务通过率 / 阻断问题数>
  - 成本：<如单次执行耗时 / Token 预算>
  - 交接：<如跨会话恢复成功标准>
  - 打扰次数：<如每里程碑需用户拍板次数>

---

## 4. 高风险技术假设最小试验（Pre-Plan Spike Log）

| 假设 | 最小试验方法 | 实测结果 | 对 Plan 的影响 |
| :--- | :--- | :--- | :--- |
| <高风险前提假设> | <最小可复现验证方式> | <真实数据与结论，严禁猜测> | <保留 / 调整方案 / 放弃> |
