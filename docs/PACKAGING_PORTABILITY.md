# 独立运行包便携性测试（P0 交付门禁）

适用范围：所有打包产物，包括**桌面版 EXE**与**Web 服务版 EXE**（以及未来其他嵌入式单文件运行包）。

## 为什么必须测

打包后的 EXE 会被用户随意复制到桌面、U 盘、下载目录、带空格/中文的路径，甚至另一台机器上运行；它必须完全脱离源码仓库、开发盘符与旧缓存独立工作。只要“复制后不能运行”，就是交付事故。

包装机制会把载荷释放到 `%LOCALAPPDATA%\ZContextEngine\embedded\<payloadSize>`。因此测试必须：

1. 只复制 EXE 到全新的测试目录（目录名带空格与中文，且不在项目仓库内）；
2. 把子进程的 `LOCALAPPDATA` 指向全新的空目录，模拟“第一次在新机器/新用户下运行”；
3. 从复制后的 EXE 启动，走真实功能而不是只看进程是否存在；
4. 验证内嵌载荷确实释放出 `.ctxpkg` 与资源，且运行结果正常。

## 自动门禁

`tools/package_wuxia.ps1` 已接入 `[5/5]` 步骤，打包结束后自动调用：

```powershell
tools/test_packaged_portability.ps1 `
  -PackageDir dist\<发布目录> `
  -DesktopExe dist\<发布目录>\<桌面版>.exe `
  -WebExe dist\<发布目录>\<Web服务>.exe `
  -ResourceProbe @('img/inn.png', 'video/road_intro.mp4')
```

任一步失败会打印 `[portable-test] FAIL: ...` 并让打包脚本抛错，**禁止交付、禁止上传、禁止替换 Release 资产**。

## 检查项

### Web 服务版（复制后启动）

- 用随机空闲端口启动，轮询 `/health` 直到就绪；
- `GET /` 返回 200 且页面内容完整；
- `GET /api/state` 返回作品标题与至少 1 个选项；
- 打开点击历史 → `POST /api/click` 选择第一项 → `GET /api/history` 能读到记录；
- 资源探针：图片 `GET /res/...` 返回 200；视频 Range 请求返回 206；
- 全新 `LOCALAPPDATA` 下成功释放 `.ctxpkg` 与资源；
- 关闭进程并清理测试目录。

### 桌面版（复制后启动）

- 从复制目录启动，等待主窗口句柄出现；
- 启动 3 秒后仍存活且 `Responding=True`（没有报错退出/卡死）；
- 全新 `LOCALAPPDATA` 下成功释放 `.ctxpkg` 与资源（至少 3 个文件）；
- 关闭窗口后进程退出，清理测试目录。

## 当前验证记录（2026-12-28，v1.0.6）

- `武侠江湖-独立运行包-v1.0.6`（`dist\武侠江湖-独立运行包-v1.0.6\`，桌面 EXE 15.1 MB、Web 服务 EXE 10.9 MB）：`tools/package_wuxia.ps1` 的 `[5/5] 便携性回归通过`、`[portable-test] ALL PASS`。测试把两个 EXE 复制到中文+空格的新临时目录，并把 `LOCALAPPDATA` 指向全新空目录，随机端口 56275；Web PASS（title=武侠仿真 · 江湖行, choices=3, extracted=33，含图片 200、视频 Range 206、点击历史），桌面 PASS（title=copy - 武侠江湖-桌面版, extracted=31，存活响应与载荷释放正常）。
- 发布压缩包 `dist\wuxia-jianghu-v1.0.6-win64.zip`（平铺 4 个文件，SHA-256 见包内 `SHA256SUMS.txt` 与 Release 正文）。

## 历史验证记录（2026-12-28，v1.0.5）

- 正式发布的 `武侠江湖-独立运行包-v1.0.5`：桌面版 PASS、Web 服务版 PASS（含 PNG 200、MP4 Range 206、点击与历史记录），`[5/5] 便携性回归通过`、`[portable-test] ALL PASS`。
- 用当前工程重新执行 `package_wuxia.ps1` 生成的临时包：`[5/5]` 自动便携性回归 PASS。
- 本轮同时修复了 `test_packaged_portability.ps1` 在通过 `powershell -File` / 数组探针传参时的字符串化问题（`'img/inn.png','video/road_intro.mp4'` 被当成单个探针），以及 `Invoke-WebRequest` 拒绝 `Range` 头的问题（改用 `HttpWebRequest.AddRange` 验证 206）；修复后直接测试与打包内调用均稳定通过。

## 交付前自检

- [ ] 打包脚本最后必须显示 `[5/5] 便携性回归通过`；
- [ ] `[portable-test] ALL PASS` 且退出码为 0；
- [ ] 没有依赖仓库目录、源码路径、历史 `%LOCALAPPDATA%` 缓存；
- [ ] 如果新增了关键资源类型/接口，把对应探针加到 `-ResourceProbe` 或测试脚本中；
- [ ] 失败时先修复并重打包重测，不得把失败包发给用户或上传网站。
## 当前验证记录（2026-12-29，v1.0.7）

- `武侠江湖-独立运行包-v1.0.7`（`dist\武侠江湖-独立运行包-v1.0.7\`，桌面 EXE 15.1 MB、Web 服务 EXE 10.9 MB）：`tools/package_wuxia.ps1` 的 `[5/5] 便携性回归通过`、`[portable-test] ALL PASS`；Web PASS（title=武侠仿真 · 江湖行, choices=3, extracted=33），桌面 PASS（title=copy - 武侠江湖-桌面版, extracted=31）。
- 发布压缩包 `dist\wuxia-jianghu-v1.0.7-win64.zip`（平铺 4 个文件，SHA-256 `ccd9ef022b545baf0d0800a6028fa29a4d6bafa787a943c03f25146459ac2f86`，18,255,443 B）。
