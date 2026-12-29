# Z 系专家导览（zContextEngine-LF 互动知识系统）

在线体验：<http://117.72.102.181:8090/>

《Z 系专家导览》不是静态说明书，而是一套运行在 zContextEngine-LF 上的互动知识系统与专家问答式导览工程。它用引擎自身的节点跳转、条件按钮、状态数值、任务页、富卡片与真实截图资源，带访客从全景、画像、项目、脚本引擎、FAQ 到截图墙逐步了解 Z 系旗舰项目与工具体系。

## 设计结构

- 主厅：六个入口（60 秒看懂 Z 系、画像测试、项目星系、脚本引擎四课、专家问答 FAQ、真实截图墙），状态区实时显示探索进度与四个方向的匹配度。
- 60 秒入门：四页快速全景，覆盖 Z 系分层、协作关系、智能体与下一步。
- 画像测试：三道选择题（身份、兴趣、偏好），按权重累加 `NM_Tools / NM_Vision / NM_Agents / NM_Code` 四个方向匹配度；结果页只显示匹配度 ≥ 50 的对应项目入口。
- 项目星系：四个星区（工具与应用、图形与媒体、智能体与 AI、脚本与工程），共 20 个项目详情页；每个详情页用「左图右文」与「上高亮下低亮」两种富卡片展示定位、能力、上手路径与真实截图。
- 脚本引擎中心：四节微课（引擎节点与脚本、编辑器与补全、多端运行与富卡片、MCP 与专家系统），后三课按 `NM_Script` 的 25 / 50 / 75 阈值逐课解锁。
- 专家问答 FAQ：八个常见问题，按已读问题数量自动累计 `NM_Faq`；回答内容使用富卡片与真实截图。
- 真实截图墙：三组真实截图（对话系统、工具与编辑器、媒体与视觉），资源来自 `games/z-system-guide/resources/img/` 下 21 张真实截图。
- 终章徽章：综合探索进度 ≥ 90 自动完成终章任务并授予徽章；终章页汇总全部入口与「重新开始」入口。

## 数值、任务与进度

- 状态预览六项：`NM_Progress`（探索进度）、`NM_Tools`、`NM_Vision`、`NM_Agents`、`NM_Code`、`NM_Script`，全部为 0–100 进度条，进入节点时通过 `OpenStatus` 打开。
- 七个任务：`T_Start`、`T_Quiz`、`T_Script`、`T_Projects`、`T_Faq`、`T_Gallery`、`T_Finish`。任务页只显示已启动任务（进行中 / 已完成）。
- 进度权重：画像完成 +20；60 秒入门按 100 / 75 / 50 / 25 分别 +10 / +8 / +5 / +3；脚本进度按 `div 5` 映射为 0 / 5 / 10 / 15 / 20；已浏览项目数 ≥ 6 时 +20，否则按数量 ×3；FAQ 已读 ≥ 3 时 +15，否则 ×5；截图墙 ≥ 1 次 +15；总计 100。
- 徽章等级：进度 30 / 60 / 90 分别对应 1 / 2 / 3 级；终章页 `T_Finish` 完成后探索进度强制为 100。

## 交互与富卡片

- 交互节点正文按行配置高亮（highlight）、低亮（muted）与普通（normal）样式，并可附带图标；相邻的高亮 / 低亮行自动合并为「上高亮下低亮」卡片，行内附带图片时生成「左图右文」卡片。
- 结果页按钮使用 `OnVisible` 条件判断，仅在对应方向匹配度达标时显示。
- 主信息流持续以卡片形式滚动展示历史与当前内容；主窗口旁有「任务」按钮，点击切换到只显示已启动任务的任务页。
- 移动端为竖长手机布局（最大宽度 520px）；桌面端在宽屏下采用居中的竖长平板布局，状态侧栏与行动区保持可读。

## 生成与运行

1. 生成工程：

   ```bash
   python tools/build_z_system_guide.py
   ```

   该脚本生成 `games/z-system-guide/project.json`（44 个 Interactive 节点、172 个子按钮），并把 21 张截图资源引用写入工程。

2. 校验工程：

   ```bash
   zcontext_cli validate games/z-system-guide
   ```

3. 启动 Web 运行端：

   ```bash
   zcontext_web.exe --port=8090 --bind=0.0.0.0 --game=games/z-system-guide --web-dir=apps/zcontext-web/web --save-dir=saves
   ```

   注意：工程目录模式会从 `<工程目录>/resources` 读取真实截图；`.ctxpkg` 打包当前不内嵌 resources，部署时使用工程目录或把 resources 与运行端放在同一层。

## 本次引擎修正

- Web 结局提示误判修复：运行端会话层新增 `TaskFinished`，`/api/state` 输出 `allTasksFinished` 字段（只有全部任务完成时才为 true）；Web 前端 `isEndingState` 优先使用该字段，避免「只完成已启动的少量任务」就提前显示「本局已达成结局」横幅。该修复同时保持原有作品在全部任务完成后的正常结局展示。
- 行动按钮行高修复：`.actions-pane` 的网格行高从 `auto` 改为 `max-content`，六个入口按钮不再出现文字被下一按钮遮挡或裁切。
- 终章与任务校验：所有流程测试在终章前 `allTasksFinished=false`，终章后为 true；Web 页面在终章前不显示结局横幅、终章后正常显示结局卡片。

## 验证记录

- `zcontext_cli validate games/z-system-guide`：`ok=true`，0 errors / 0 warnings。
- 自动化 API 全流程（画像测试 → 条件推荐 → 项目详情 → 脚本四课解锁 → FAQ → 截图墙 → 终章徽章）：全部 PASS。
- 公网验收：`http://117.72.102.181:8090/health` 返回 200；`/api/state` 返回「Z 系专家导览」；`/res/img/hero.jpg` 返回 200。
- 实机视觉验收（单一页面视口截图，逐张目检）：手机首屏、画像结果页、项目详情富卡片页、脚本课程页、FAQ 页、截图墙页、终章徽章页与桌面竖长平板首屏，截图存于 `docs/screenshots/web_zguide_*.png`。

![Z 系专家导览手机首屏](screenshots/web_zguide_home_mobile.png)

![项目详情：左图右文富卡片](screenshots/web_zguide_project_rich.png)

![终章徽章与完成状态](screenshots/web_zguide_finale.png)

![桌面竖长平板首屏](screenshots/web_zguide_home_tablet.png)
