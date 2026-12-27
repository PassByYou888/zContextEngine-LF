# 运行端（手机式运行器）与《小黑屋》复刻工程说明

本页记录 `apps/zcontext-runner` 运行端补齐结果，以及首个完整可玩工程《小黑屋》的玩法、入口与验证方式。核心原则保持不变：**数据结构仍是 Node 系（v2 JSON）、核心脚本仍是 PascalScript、运行语义与旧 Delphi 手机运行端对齐**。

## 1. 用途

- `bin\zcontext_runner.exe` 是面向玩家/测试者的 LCL 手机式运行端：竖屏四页（启动器 / 游戏 / 系统选单 / 四槽存读档），支持浅色与深色主题。
- 可直接打开 v2 工程目录（含 `project.json`）或 `.ctxpkg` 游戏包；会自动发现仓库内置的《小黑屋》与演示工程。
- 无头能力在 `src/runner/Z.ContextRunner.Session.pas`，CLI（`bin\zcontext_cli.exe`）与 MCP（`bin\zcontext_mcp.exe`）共用同一套加载、点击、定时推进、回调与存读档语义。

## 2. 运行方式

```powershell
# 带启动器打开（列表中选择《小黑屋》）
bin\zcontext_runner.exe

# 直接打开《小黑屋》工程或游戏包
bin\zcontext_runner.exe games\a-dark-room
bin\zcontext_runner.exe out\darkroom.ctxpkg

# 自动 smoke（载入 → 推进 → 数值/日志点击 → 存档/读档 → 退出）
bin\zcontext_runner.exe --smoke games\a-dark-room --steps=6 --save=out\darkroom.sav --result=out\darkroom.txt
```

## 3. 界面结构与点击路径

| 页面 | 用途 | 点击路径 |
| --- | --- | --- |
| 启动器 | 选择内置/最近作品，或打开工程/游戏包 | 启动运行端 → 在“内置与最近作品”列表单击《小黑屋》→ 点击 **开始选中的作品**；或点击 **打开工程…** / **打开游戏包…**；右上角 **深色主题** 可切换主题 |
| 游戏页 | 手机式单列信息流 + 固定状态/行动区 | 顶部左侧 **菜单** 打开系统选单；中央可滚动信息流展示场景卡、任务卡、系统消息与可点击高亮行（点击高亮行触发回调）；底部左侧“状态”列按分组显示数值（点击数值可触发其点击脚本）；底部右侧“行动”区为当前可选项，点击即执行 |
| 系统选单 | 作品信息与全局操作 | 游戏页 → **菜单** → **重新开始** / **保存进度** / **读取进度** / **显示所有任务** / **清屏并回到当前场景** / **深色主题** / **退出游戏** / 底部 **继续游戏** |
| 四槽存读档 | 4 个存档位的保存与读取 | **保存进度** → 点击存档位（空位直接保存；已有进度先询问覆盖）→ 顶部提示“进度已经保存到存档位 N” → **返回**；**读取进度** → 点击已有存档位 → 自动返回游戏并提示“进度已经读取完成” |

界面正文最小 12pt（`Font.Height = -16` 即 12pt）；菜单页正文按可用宽度自动换行，并预留纵向滚动条宽度，长文本不会与状态行重叠或被裁切。

### 实机截图

- 启动器：`docs/screenshots/runner_launcher_latest.png`
- 《小黑屋》初始页：`docs/screenshots/runner_darkroom_start.png`
- 生火后的游戏页：`docs/screenshots/runner_darkroom_lit.png`
- 系统选单（浅色）：`docs/screenshots/runner_darkroom_menu.png`
- 系统选单（深色）：`docs/screenshots/runner_darkroom_menu_dark.png`
- 四槽存档（深色）：`docs/screenshots/runner_darkroom_slots_dark.png`
- 读档后的游戏页（深色）：`docs/screenshots/runner_darkroom_loaded_dark.png`

## 4. 与旧 Delphi 手机运行端对齐的要点

- **信息流**：`PostObjectText` 按键原位更新、`ClearScreen` 清屏、场景卡与任务卡回写；系统消息与可点击行在日志末条持续更新。
- **数值状态列**：通过 `OpenNumber(..., False)` 打开的状态数值进入底部“状态”列（带分组），不逐条刷屏；数值点击回调通过 `FeedClickLabel` / `StateNumberClick` 触发。
- **任务**：当前任务显示在顶部标题栏；任务卡包含进度条与说明；`ShowAllDisplayTasks` 把当前显示中的任务重新贴回信息流。
- **存读档**：4 个存档位，含时间与标题信息；读档后重贴当前场景并恢复数值/任务/信息流状态。
- **定时推进**：`TimerPulse` 按秒调用会话层 `Progress`，驱动火势衰减与资源产出；进入系统选单或存档页时暂停推进。
- **入口一致**：CLI / MCP / GUI 共用 `TContextRunnerSession`；`--smoke`、`runtime_probe`、`darkroom_probe` 均走真实会话层而不是只读数据。

## 5. 《小黑屋》复刻工程（`games/a-dark-room/project.json`）

纯文本 v2 JSON 工程，AI 可直接阅读与修改；脚本全部为 PascalScript，通过 MCP 可查询/操作。

- **节点**：1 个 Interactive 主节点 + 25 个 InteractiveSub 子节点；7 个任务（`T_LightFire` → `T_Stranger` → `T_Cabin` → `T_Explore` → `T_Mine` → `T_Tower` → `T_Signal`）；28 个数值模块（含火势、木材、食物、兽皮、废铁、火把、居民及内部状态）。
- **核心循环**：初始只有 **生火**；点燃后火势衰减（约 0.35/秒，修柴棚后 0.30/秒），可 **添柴** / **拾柴**；火灭后提示并可 **重新生火**；火势 ≥ 10 触发敲门声与 **收留门外的陌生人**。
- **营地阶段**：收留阿木并查看旧地图后解锁营地与建造：猎棚、捕兽夹、农田、柴棚；火 > 0 时每 3 秒产出食物/兽皮/木材；可制作火把（最多 3 支）；随机旅人可用 2 食物换 2 兽皮。
- **探索阶段**：尘路探索含随机事件、废墟铁柜、铁皮箱等可点击高亮；深入后进入矿洞；矿洞含废铁、食物损失、皮外套与“幽蓝微光”高亮，发现发光矿石并完成矿山任务。
- **雾林与终章**：矿山发现且探索次数 ≥ 2、食物 ≥ 1 可进雾林；摸索触发废弃烽火台高亮 → 登上烽火台 → 备齐 15 木材 + 1 火把点燃信号烽火即胜利（Mode=4）；胜利后可回望火堆并点击“小黑屋的灯”触发终章回调。
- **可点击回调**：`OnFindScrap`、`OnReadMap`、`OnOpenChest`、`OnSmashLocker`、`OnDigGlow`、`OnFindTower`、`OnSignalEcho`、`OnLookHome`、`OnTradeFur`。
- **探针**：`tests/darkroom_probe` 从初始状态实测生火 → 等待 120 秒让火熄灭 → 重新生火 → 按可见选项/高亮自适应推进到胜利，并验证全部建筑、9 个回调、胜利交互与 4 槽存读档；项目目录与 `.ctxpkg` 均为 `RESULT: PASS iter=126`。

### 快速试玩路径

1. 启动 `bin\zcontext_runner.exe` → 列表选《小黑屋》→ **开始选中的作品**。
2. 点击 **生火** → 周期点击 **添柴** / **拾柴** 维持火势。
3. 火势起来且出现敲门后点击 **收留门外的陌生人**，再点击高亮行“他怀里露出一角发黄的旧地图（点击查看）”。
4. 打开 **菜单** → **保存进度** 选择一个存档位；继续点击营地建造与探索选项；可随时读档或 **重新开始**。

## 6. `.ctxpkg` 携带 v2 脚本的兼容扩展

旧打包器只写入旧兼容 DFE 数据（节点/任务/数值/资源/元数据），不携带 v2 脚本，导致包在独立运行端/CLI 中无法执行脚本。现在的包格式在旧压缩包后**追加**一段 v2 JSON trailer：

```
[旧格式兼容 DFE 压缩包][UTF-8 v2 JSON][8 字节 magic "ZCTX2JPK"][4 字节 jsonLen]
```

- 旧引擎只读前部压缩包，不受尾部追加影响。
- `TContextRunnerSession.LoadPackage` 读取文件末尾 12 字节校验 magic 与 `jsonLen`，截取前部 `pkgSize = 文件大小 - 12 - jsonLen` 给旧引擎加载，同时用 v2 JSON 创建 `TV2Project` 并通过 `BuildRuntimeAndRun` 编译脚本。
- 无 trailer 的旧包保留原兼容加载路径（无脚本）。
- 项目目录路径无需打包即可运行；CLI `validate` 与 `pack` 均已通过《小黑屋》验证。

## 7. 验证矩阵（本机 Windows，2026-12-28）

| 入口 | 验证内容 | 结果 |
| --- | --- | --- |
| `zcontext_cli validate games\a-dark-room` | v2 工程结构校验 | ok，errors=[]，warnings=[] |
| `zcontext_cli pack games\a-dark-room <out>` | 打包并携带 v2 trailer | ok |
| `zcontext_cli play <pkg> --steps=1 --choice=0` | 包加载与第一步游玩 | 中文场景/选项/任务正常 |
| `zcontext_mcp` JSON-RPC | open/choose/scene/open_number_click/slot_save/slot_load/close；fixture 的 feed_click | 中文输出正确、数值变化与回调生效 |
| `zcontext_runner --smoke tests\runtime_fixture --steps=4` | GUI smoke：载入/推进/数值点击/日志点击/存档读档 | `RESULT: PASS fails=0` |
| `zcontext_runner --smoke games\a-dark-room --steps=6` | GUI smoke：《小黑屋》载入/推进/存档读档 | `RESULT: PASS fails=0` |
| `tests\runtime_probe\runtime_probe.exe tests\runtime_fixture` | 无头会话层回归 | `RESULT: PASS` |
| `tests\darkroom_probe\darkroom_probe.exe games\a-dark-room` | 《小黑屋》全流程（含火灭重生、建筑、回调、胜利、存读档） | `RESULT: PASS iter=126` |
| `tests\darkroom_probe\darkroom_probe.exe <pkg>` | 打包版全流程 | `RESULT: PASS iter=126` |
| `tests\script_smoke\script_smoke.exe games\a-dark-room --run` | 26 个脚本全部编译并首屏运行 | compiled=26 errors=0 calls=77 |
| `tests\runner_smoke\runner_smoke.exe games\a-dark-room --steps=6` | 无头 runner 回归 | `RESULT: PASS fails=0` |
| GUI 实机（启动器 → 开始作品 → 生火 → 菜单 → 深色主题 → 保存到空槽 → 读取进度 → 读档返回游戏） | 真实鼠标/消息点击与截图核对 | 中文、字号、换行、滚动与存读档显示正常 |

## 8. 富交互扩展与《武侠仿真 · 江湖行》（2026-12-28）

在运行端与《小黑屋》基础上，会话层/脚本宿主/v2 数据模型新增节点多图附件、视频消息、背景音乐与音效、屏幕弹出式子菜单、双方多模式战斗仿真（duel / tactical / quick），并同步接入 LCL 运行端、Web 端与编辑器扩展配置。示例工程 `games/wuxia-jianghu` 展示完整武侠闯荡、三模式战斗、高级事件子菜单与多图/视频/音频呈现；编辑器已支持编辑节点富字段和项目级 audio / menus / battles 配置并校验保存。完整字段、入口、截图与验证矩阵见 `docs/WUXIA_RICH_INTERACTION.md`。
