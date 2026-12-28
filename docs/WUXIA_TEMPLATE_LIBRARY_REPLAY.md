# 《武侠仿真 · 江湖行》模板库重做版

> 本轮把 Z Context Studio 模板库中的 **6 个固定规则战斗模板** 与 **7 个小游戏模板** 全部织入《武侠仿真 · 江湖行》主线剧情，并在 Web 运行端（手机视口）完成整局 UI 实机通关。

## 玩法入口

```powershell
cd R:\zContextEngine-LF
bin\zcontext_web.exe --game=games\wuxia-jianghu --port=8090 --bind=0.0.0.0
# 手机同局域网访问 http://<本机局域网IP>:8090/
```

构建工程数据：

```powershell
python games\wuxia-jianghu\tools\build_project.py
bin\zcontext_editor.exe --smoke games\wuxia-jianghu
```

`tools\template_library_fragment.json` 保存由 `apps\zcontext-editor\zcontext_editor.gametemplates.pas` 原样导出的 13 个模板片段；`build_project.py` 只织入剧情封装、奖励/旗标和返回入口，不修改模板自带的固定规则与脚本。

## 剧情主线（20 个根场景）

| 章节 | 场景 | 接入的模板/玩法 |
| --- | --- | --- |
| 1 | 临安客栈 | 店小二菜单、后院擂台切磋（回合对决模板）、石头剪刀布、数字心算、点数字 |
| 2 | 江湖山道 | 拦路小贼（回合对决模板）、山贼伏兵（快速推演模板·强攻） |
| 3 | 黑风寨入口 | 见招拆招黑风高手（战术模板）、寨门猜数字 |
| 4 | 黑风寨聚义厅 | 高压见招拆招守关首领（战术 Boss 模板） |
| 5 | 古井村口 | 古井探井、猜谜、井字棋、打地鼠 |
| 6 | 荒野破庙 | 调查壁画/剑痕、生死决战（极难快速推演模板·搏命） |
| 7 | 终章 · 名动江湖 | 动态履历、结局卡片、重返客栈 |
| 8~13 | 模板战斗章节 | `tpl_battle_duel_sparring` / `duel_bandit` / `quick_ambush` / `tactical_chief` / `tactical_boss` / `quick_deathmatch` |
| 14~20 | 模板小游戏章节 | `menu_mg_clicknum` / `math` / `guess` / `riddle` / `tictactoe` / `whack` / `rps` |

## 关键提示

- 6 场战斗覆盖三种固定规则：回合对决（出剑/绝招/守势/调息/撤退）、见招拆招（按敌方意图选破招/格挡/抢攻/养气）、快速推演（稳健/强攻/搏命）。
- 山道伏兵用「强攻推演」较稳；破庙生死决战用「搏命推演」险中求胜。
- 小游戏进入后自动弹出数字/选项子菜单，11~12 项可上下滚动；关闭菜单后仍可从当前场景行动里再次打开或返回主场景。
- 全部模板复用工程既有多图、视频、BGM 与动作音效资源；Web 端支持全屏沉浸、首次引导与按游戏动态设置页面标题。

## 验证记录（2026-12-28）

- `bin\zcontext_editor.exe --smoke games\wuxia-jianghu`：exit 0。
- `D:\Temp\test_web_play.py`：HTTP API 全流程自动通关，输出 `ALL PASS`。
- `D:\Temp\wuxia_web_v2_e2e.mjs`：无头 Edge 390×844 手机视口，通过真实 DOM 点击完成整局通关（含 6 个战斗模板、7 个小游戏菜单、图片/视频加载、无横向溢出、动态标题），输出 `UI E2E PASS; shots=29`，浏览器控制台 0 错误。
- 关键截图归档：`docs/screenshots/web_wuxia_v2_inn.png`、`web_wuxia_v2_clicknum_menu.png`、`web_wuxia_v2_battle_deathmatch.png`、`web_wuxia_v2_temple.png`、`web_wuxia_v2_finale.png`。
## 本轮增强：即时响应 + 全屏选完即退出 + 模板一键闭环（2026-12-28）

### 编辑器固定生产模板

- 模板库升级为三个页签：**战斗模板**、**小游戏模板**、**即时响应模板**。
- 顶部用下拉选择“① 插入到场景（入口）”和“② 完成后返回”，默认自动绑定当前场景；可勾选“自动在入口场景添加交互选项”。底部“一键插入并绑定闭环”即可完成插入，不需要手填任何路径。
- 战斗模板自动带“收手离开 · 返回”，小游戏模板自动带“结束小游戏 · 返回”，即时响应模板自动带“告辞离开”与“结束互动 · 返回”。
- 固定交互约定：**点击任意行动立即响应；全屏沉浸模式下点选任意行动后立即收起行动抽屉并显示“处理中…”，选择一项后立即退出菜单**。该约定同时作为模板脚本行为固化，无需每个工程重复配置。

### Web 运行端流畅度

- 手机端点击后立即收起全屏行动抽屉，并在页面顶部显示“处理中…”；正常网络下子菜单约 28~50ms 内出现，子菜单项点击后约 48ms 更新信息流并自动重开菜单。
- 请求改为带超时控制（动作 7 秒、轮询 4 秒），不再使用会永久卡死的串行网络队列；动作处理中会跳过轮询，过期轮询响应直接丢弃。
- 网络失败/超时会 toast 提示并自动复位“处理中…”状态，恢复后可立即再次点击。
- 服务端静态页面、图片、音视频资源与健康检查不再占用会话锁，资源加载期间点击动作仍能立即响应。

### 验证记录

- `tests\template_smoke\template_smoke.exe`：`PASS templates=15 fails=0`（6 战斗 + 7 小游戏 + 2 即时响应，全部按入口→玩法→结束返回→再次进入的闭环模拟点击跑通）。
- `D:\Temp\probe_timing.mjs`：普通模式点击“向店小二打听消息”约 50ms 出现子菜单；全屏模式约 47ms 出现子菜单，抽屉 20ms 内收起。
- `D:\Temp\probe_fs_flow.mjs`：`FS FLOW E2E PASS`（全屏抽屉点选立即收起、子菜单 28ms 出现、子菜单项 48ms 响应并自动重开、慢网显示“处理中…”且响应不丢、断网失败提示并复位、联网后重试成功）。
- `D:\Temp\wuxia_web_v2_e2e.mjs`：`UI E2E PASS; shots=29`（整局手机视口回归通过）。
- 验收截图归档：`docs/screenshots/web_wuxia_instant_submenu.png`、`docs/screenshots/web_wuxia_instant_busy.png`。
