# Z 系专家导览（zContextEngine-LF 互动知识系统）

在线体验（自动适配设备，也可用参数强制风格）：

- 手机竖屏：<http://117.72.102.181:8090/?style=phone>
- 平板竖屏：<http://117.72.102.181:8090/?style=tablet>
- 通用入口：<http://117.72.102.181:8090/>

PC 客户端便携包（Windows 64 位）：<https://aka.doubaocdn.com/s/wAyaBujMh0>

《Z 系专家导览》不是静态说明书，而是一套运行在 zContextEngine-LF 上的互动知识系统与专家问答式导览工程。它用引擎自身的节点跳转、条件按钮、状态数值、任务页、富卡片与真实截图资源，带访客从全景、画像、项目、脚本引擎、FAQ 到截图墙逐步了解 Z 系旗舰项目与工具体系。

## 设计结构

- 主厅：七个入口（60 秒看懂 Z 系、Z 系画像测试、项目星系、脚本引擎四课、专家问答 FAQ、真实截图墙、玩法说明 · 导览怎么玩），状态区实时显示探索进度与四个方向的匹配度。
- 60 秒入门：四页快速全景，覆盖 Z 系分层、协作关系、智能体与下一步。
- 画像测试：三道选择题（身份、兴趣、偏好），按权重累加 `NM_Tools / NM_Vision / NM_Agents / NM_Code` 四个方向匹配度；结果页只显示匹配度 ≥ 50 的对应项目入口。
- 项目星系：四个星区（工具与应用、图形与媒体、智能体与 AI、脚本与工程），共 20 个项目详情页；每个详情页用「左图右文」与「上高亮下低亮」两种富卡片展示定位、能力、上手路径与真实截图。
- 脚本引擎中心：四节微课（引擎节点与脚本、编辑器与补全、多端运行与富卡片、MCP 与专家系统），后三课按 `NM_Script` 的 25 / 50 / 75 阈值逐课解锁。
- 专家问答 FAQ：八个常见问题，按已读问题数量自动累计 `NM_Faq`；回答内容使用富卡片与真实截图。
- 真实截图墙：三组真实截图（对话系统、工具与编辑器、媒体与视觉），资源来自 `games/z-system-guide/resources/img/` 下 21 张真实截图。
- 终章徽章：综合探索进度 ≥ 90 自动完成终章任务并授予徽章；终章页汇总全部入口与「重新开始」入口。

## 数值、任务与进度

- 状态预览六项：`NM_Progress`（探索进度）、`NM_Tools`、`NM_Vision`、`NM_Agents`、`NM_Code`、`NM_Script`，全部为 0–100 进度条，进入节点时通过 `OpenStatus` 打开。
- 六个入口页与后续节点按「玩法说明 · 导览怎么玩」解释使用方式；首次进入导览工程时**不再自动弹出开始页**，直接展示首屏 Z 系介绍，玩法说明已作为导览工程中的一个普通节点。
- 七个任务：`T_Start`、`T_Quiz`、`T_Script`、`T_Projects`、`T_Faq`、`T_Gallery`、`T_Finish`（任务 ID 仅用于工程配置与脚本引用）。任务页只显示已启动任务（进行中 / 已完成），界面卡片优先显示任务自身的中文名称与说明，不显示 `T_Start`、`T_Projects` 等内部 ID。
- 进度权重：画像完成 +20；60 秒入门按 100 / 75 / 50 / 25 分别 +10 / +8 / +5 / +3；脚本进度按 `div 5` 映射为 0 / 5 / 10 / 15 / 20；已浏览项目数 ≥ 6 时 +20，否则按数量 ×3；FAQ 已读 ≥ 3 时 +15，否则 ×5；截图墙 ≥ 1 次 +15；总计 100。
- 徽章等级：进度 30 / 60 / 90 分别对应 1 / 2 / 3 级；终章页 `T_Finish` 完成后探索进度强制为 100。

## 交互与富卡片

- 交互节点正文按行配置高亮（highlight）、低亮（muted）与普通（normal）样式，并可附带图标；相邻的高亮 / 低亮行自动合并为「上高亮下低亮」卡片，行内附带图片时生成「左图右文」卡片。
- 结果页按钮使用 `OnVisible` 条件判断，仅在对应方向匹配度达标时显示。
- 主信息流持续以卡片形式滚动展示历史与当前内容；主窗口旁有「任务」按钮，点击切换到只显示已启动任务的任务页。
- **手机竖屏风格**：窄屏手机布局，状态区在底部横向滑动展示；**平板竖屏风格**：竖长双栏布局，左侧信息流与行动区、右侧状态数值栏（独立竖向滚动条），Web 端由 `body.ui-tablet` 与 `btnLayoutStyle` 控制、桌面端由 `FTabletStyle` 与菜单切换控制，两端都支持在「菜单 → 界面风格」手动切换「平板竖屏（右侧栏）/ 手机竖屏（底部栏）」。
- **模板兼容**：全屏模板打开时临时隐藏右侧状态栏与任务侧栏、主信息流改为单列铺满；半屏模板以底部弹层覆盖下半区域，不压扁上方双栏布局，关闭模板后恢复原双栏风格。

## 生成与运行

1. 生成工程：

   ```bash
   python tools/build_z_system_guide.py
   ```

   该脚本生成 `games/z-system-guide/project.json`（46 个一级节点、180 个子按钮、22 个资源，其中节点「玩法说明 · 导览怎么玩」解释导览操作方式），并把 20 张截图、1 段视频与相关资源引用写入工程。

2. 校验工程：

   ```bash
   zcontext_cli validate games/z-system-guide
   ```

3. 启动 Web 运行端：

   ```bash
   zcontext_web.exe --port=8090 --bind=0.0.0.0 --game=games/z-system-guide --web-dir=apps/zcontext-web/web --save-dir=saves
   ```

   注意：工程目录模式会从 `<工程目录>/resources` 读取真实截图；`.ctxpkg` 打包当前不内嵌 resources，部署时使用工程目录或把 resources 与运行端放在同一层。

## 媒体气泡全屏开关（PostBubbleMedia）

- 发布消息时由发送方附带全屏开关：`Game.InterfaceEngine.PostBubbleMedia(Textinfo, MediaFileName, IsVideo, Fullscreen)`。`Fullscreen=True` 时该气泡标记为可点击全屏媒体；`MediaFileName` 使用工程 `resources` 下相对路径（图片如 `img/context_desktop.png`，视频如 `video/media_demo.mp4`），`IsVideo` 区分图片与视频。
- 兼容旧接口：`PostImage / PostObjectImage / PostVideo`、富卡片图标与节点自动附件路径默认被视为可全屏（`MediaFullscreen=True`），旧脚本无需修改。
- Web 端：点击带 `⛶ 点击全屏` 标记的图片/视频气泡打开全屏查看器，支持按钮/滚轮/双指捏合缩放（25%–600%）、拖动平移、双击还原或适应屏幕、`+ - 0 Esc` 快捷键；视频使用原生播放控件并保持空格播放/暂停，缩放/拖动行为与图片一致。URL 参数 `?style=phone`、`?style=tablet` 可强制手机/平板竖屏风格，无参数时按视口自动判断并记住手动切换。
- 桌面端（LCL）：新增 `zcontext_runner.mediaviewer.pas/.lfm` 全屏查看器，图片与视频均支持按钮/鼠标滚轮缩放、双击还原、拖动平移、键盘 `+ - 0 Esc`，视频使用 Z-MediaKit 应用内播放并可由空格播放/暂停。媒体气泡与富卡片图标/图片卡点击进入查看器；富卡片图片改用位图缓存。
- 导览工程新增节点「新特性体验 · 媒体气泡全屏」：首次进入自动发布一条图片气泡与一条视频气泡，演示发布方开关的完整链路。
- 桌面端性能与稳定性：`RefreshState` 按结构签名判断，数值仅变化时原位更新 `TNumberTile`，不销毁重建状态区（手机与平板两种风格均生效）；`TNumberTile.Configure` 在图片路径不变时跳过重复载入；子菜单/战斗关闭与条目点击统一走 `QueueRefresh` 异步刷新，避免在点击事件里同步销毁 sender 引用的控件；`TimerPulseTimer` 与 `AsyncRefresh` 捕获异常并把时间与消息追加到项目目录 `runner_error.log`，不再直接异常退出。

## 本次引擎修正

- Web 结局提示误判修复：运行端会话层新增 `TaskFinished`，`/api/state` 输出 `allTasksFinished` 字段（只有全部任务完成时才为 true）；Web 前端 `isEndingState` 优先使用该字段，避免「只完成已启动的少量任务」就提前显示「本局已达成结局」横幅。该修复同时保持原有作品在全部任务完成后的正常结局展示。
- 行动按钮行高修复：`.actions-pane` 的网格行高从 `auto` 改为 `max-content`，六个入口按钮不再出现文字被下一按钮遮挡或裁切。
- 终章与任务校验：所有流程测试在终章前 `allTasksFinished=false`，终章后为 true；Web 页面在终章前不显示结局横幅、终章后正常显示结局卡片。

## 验证记录

- `zcontext_cli validate games/z-system-guide`：`ok=true`，0 errors / 0 warnings。
- 自动化 API 全流程（画像测试 → 条件推荐 → 项目详情 → 脚本四课解锁 → FAQ → 截图墙 → 终章徽章）：全部 PASS。
- 公网验收：`http://117.72.102.181:8090/health` 返回 200；`/api/state` 返回「Z 系专家导览」；`/res/img/hero.jpg` 返回 200。
- 实机视觉验收（单一页面视口截图，逐张目检）：手机首屏、画像结果页、项目详情富卡片页、脚本课程页、FAQ 页、截图墙页、终章徽章页与桌面竖长平板首屏，截图存于 `docs/screenshots/web_zguide_*.png`。
- 本轮回归（2026-12-29，第二轮）：公网浏览器实测点击图片气泡进入全屏显示 100%，连续点击放大到 156% 后还原并关闭；点击视频气泡全屏自动播放且可放大到 125%、随后关闭；公网 `/res/video/media_demo.mp4` 返回 `video/mp4` 200、`/res/img/context_desktop.png` 返回 `image/png` 200；`?style=tablet` 浏览器实测显示右侧状态/行动栏双栏布局，`?style=phone` 按手机风格渲染；桌面端重新编译 15,600,128 字节，`--smoke` 导览 5 步 PASS（5.77s，calls=315）、媒体夹具 2 步 PASS（0.63s，calls=27）；PC 便携包在干净目录解压后 3 步 smoke PASS。注：本机自动化会话下桌面 GUI 窗口无法被截图接口读取矩形，实机界面交互需在可见桌面补充验收。
- 前序回归（2026-12-29）：Web 端在真实浏览器（Headless Edge CDP）验证 430×932 首屏无自动开始页、1024×1366 平板双栏 `body.ui-tablet`、菜单切换手机/平板、任务页无 `T_` 内部 ID、全屏模板打开隐藏 dock 与任务侧栏；桌面端在实机 LCL 运行端逐窗截图目检——平板右侧状态区 6 张状态卡与独立竖向滚动条正常、任务横幅与任务页显示可读任务名与说明、菜单切换手机竖屏后底部状态卡正常显示并支持水平滚动、武侠全屏模板打开时隐藏状态栏且无覆盖冲突、半屏模板以底部弹层显示不压扁双栏。
- 本轮新增实机截图：`docs/screenshots/web_zguide_home_mobile.png`（手机首屏无开始页）、`web_zguide_home_tablet.png`（平板双栏首屏）、`web_zguide_quiz_result.png`（平板画像结果）、`web_zguide_tasks.png`（可读任务页）、`web_zguide_menu.png`（风格切换菜单）、`web_zguide_switched_mobile.png`（切换手机风格）、`web_zguide_template_safe.png`（模板全屏安全布局）、`web_wuxia_template_tablet.png`（武侠全屏模板）、`desktop_zguide_tablet.png`（桌面平板状态栏）、`desktop_zguide_mobile.png`（桌面手机状态条）、`desktop_wuxia_full.png`（桌面全屏模板）、`desktop_wuxia_half.png`（桌面半屏模板）。

![Z 系专家导览手机首屏](screenshots/web_zguide_home_mobile.png)

![平板竖屏双栏首屏](screenshots/web_zguide_home_tablet.png)

![任务页：显示任务名称与说明，不显示内部 ID](screenshots/web_zguide_tasks.png)

![桌面端平板竖屏：右侧状态栏与独立滚动条](screenshots/desktop_zguide_tablet.png)

![项目详情：左图右文富卡片](screenshots/web_zguide_project_rich.png)

![终章徽章与完成状态](screenshots/web_zguide_finale.png)
