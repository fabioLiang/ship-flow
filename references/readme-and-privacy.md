# 精品双语 README、两段式美术精修与全库隐私审计规范

## 1. 全库隐私与合规审计清单（每次对外发布前必跑）

先执行 `bash scripts/privacy-scan.sh` 自动扫描，再逐项人工核验：

| 检查域 | 重点排查内容 | 处置原则 |
| :--- | :--- | :--- |
| **本地 / 沙箱路径** | `/home/`、`/Users/`、`C:\Users\`、`%USERPROFILE%`、`devbox://`、`.gemini`、`upload/`、内部临时 artifact 路径 | 替换为 `the repository root` 或相对路径 |
| **环境与配置文件** | 误入 Git 的 `.env`、`.env.local`、`.env.production` 等（仅保留 `.env.example` / `.env.template`） | 立即移出跟踪并补 `.gitignore`；如含真密钥需先轮换 |
| **个人身份与位置** | 个人城市/时区（特定城市 IANA 时区）、手机号、家庭/公司地址、非必要真实姓名 | 替换为「用户本地时区」等中性表述（公开 handle 可保留） |
| **邮箱与凭证密钥** | 真实邮箱、`ghp_`、`gho_`、`github_pat_`、`sk-`、`AKIA`、`PRIVATE KEY`、`Bearer `、`api_key` | 严禁入库；发现真密钥立即报告并提醒轮换 |
| **Git 提交历史邮箱** | `git log --format='%an <%ae>' \| sort -u` | 应为 GitHub `users.noreply.github.com`；若暴露真实邮箱，**报告并建议配置 noreply**，未经授权**绝不 `force-push` 重写历史** |
| **媒体元数据** | `public/samples/`、`docs/assets/` 内 JPG/PNG/WebP 的 EXIF、XMP、IPTC、GPS、机身/镜头序列号、`Artist`/`Copyright` | 导出展示图时剥离全部 EXIF/XMP/COM，确保零个人与位置残留 |
| **开源协议洁净室** | 核查全部直接与传递依赖（含临时脚本工具与原生 crates） | 仅允许 **MIT / Apache-2.0 / BSD / CC0 / ISC**；严禁 GPL/AGPL/LGPL 污染 |

> 误报甄别：邮箱正则需排除 `icons/128x128@2x.png`、npm scope（`@scope/pkg`）与二进制文件中的随机字节序列；地名需区分通用城市数据库与个人位置泄露。

---

## 2. 两段式美术策略（不锁死单一画风）

`ship-flow` **不把所有项目锁定成同一种视觉风格**，而是固化「流程与品质门槛」：

- **立项定调（P0 必做）**：为新 UI 项目提供 **2–3 套差异化视觉方向**供用户拍板，定好后写入 `DESIGN_SYSTEM.md` 并同步用于产品 UI 与 README Hero。
- **阶段一 · 合格基线（随功能迭代产出）**：完成深/浅双主题 Token 隔离、移动端零溢出、以及符合下节结构的画廊级 README。
- **阶段二 · 审美精修轮（Visual Craft Pass · 按需单独开轮）**：
  1. **确定味觉锚点（Taste Anchor）**：收集 2–3 个用户真正喜欢的 App / 网站 / README 截图或链接，拆解其**留白比例、字重对比、色彩克制感与信息密度**；
  2. **先出概念稿对比**：先产出 2–3 套轻量视觉概念稿（HTML 或图像）拍板，再改正式代码与 README；
  3. **README 做减法 + 动态演示**：减少密集徽章与堆砌表格，首屏突出克制主视觉 + 一句话定位 + **1 段丝滑 GIF/WebP 动态演示**；
  4. **UI 专精打磨**：聚焦排版层级、内边距节奏、微边框/阴影质感、空状态与微交互，附前后对比截图验收。

---

## 3. 画廊级双语 README 门面结构（`README.md` ⇄ `README.zh-CN.md` 1:1 对齐）

1. **居中视觉首屏（Hero）**：`<picture>` + `prefers-color-scheme: dark / light` 自适应切换深/浅矢量 SVG Banner（`docs/assets/hero-dark.svg` & `hero-light.svg`，纯 SVG 渐变 + 系统字体，无外链）；搭配精简 Shields.io 徽章、一句话定位、站内锚点导航与中/英切换。
2. **实机界面预览**：`<picture>` 自动切换深/浅工作台截图（`studio-dark.webp` / `studio-light.webp`），移动端预览置于居中或可折叠区（`width="260"`）。
3. **核心亮点卡片表格（2×3）**：图标 + 短标题 + 一句话价值说明，替代大段项目符号墙。
4. **真实成品展示画廊**：HTML 居中 `<table>` 展示真实引擎导出样张（附名称与特色）。**体积预算**：WebP `< 220 KB`、移动端 `< 120 KB`、样张 JPG `< 180 KB`（`max edge 1000px`，`q=84~85` progressive，零 EXIF/XMP/COM）。
5. **生态支持墙 / 桌面端下载区（按需）**：分类矩阵展示支持范围，桌面客户端直链 GitHub Releases。
6. **最近更新（Recent Updates）**：按 **`版本 → 更新日期 → 更新内容`** 排版，保留最新 2–3 个大版本展开，历史版本放进 `<details>` 折叠块。
7. **可折叠技术附录（`<details>`）**：收纳 Mermaid 架构图、目录树、本地开发与门禁命令、文档索引。
8. **路线图、致谢、开源许可与末尾 Star 引导**：保留灵感项目致谢与宽松协议声明；最底部居中放 **支持项目 ⭐ / Support ⭐** 卡片与动态 GitHub Stars 徽章。

---

## 4. 文档交付自检

- [ ] `README.md` 与 `README.zh-CN.md` **行数与章节严格 1:1 对齐**
- [ ] 所有相对路径、HTML `src`/`srcset`/`href` 与 `#anchor` 锚点 **0 失效**
- [ ] 所有新增 SVG 通过 XML 校验；供 Canvas 渲染的品牌 SVG 声明 `xmlns`、整数 `width`/`height` 与匹配 `viewBox`
- [ ] 所有 `docs/assets/` 光栅图在预算体积内且确认 `has_exif=False`、`has_xmp=False`
