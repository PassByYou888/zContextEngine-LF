# v2 迁移样本

这 5 份 `project.json` 由 `tools/ctxmig` 从旧 TextGame 的对应工程迁移而来，作为迁移器 / 打包器 / 运行器 / 编辑器的回归样本。

| 目录 | 作品 | 节点 | 交互节点 | 选项节点 | 脚本库 |
|---|---|---:|---:|---:|---:|
| `wukong/` | 悟空与牛魔王 | 319 | 74 | 174 | `xyj.pas` |
| `yeren/` | 野人传奇 | 264 | 79 | 115 | 无（0 条） |
| `jp/` | 猿と魔牛军 | 323 | 74 | 179 | `xyj.pas` |
| `en/` | Monkey and Bull | 317 | 74 | 173 | `xyj.pas` |
| `imbigboss/` | 我是大老板中文版 | 44 | 10 | 28 | `bigboss.pas` |

（节点数含根节点；任务数含任务根 `!Base`。）

## 迁移兼容点（实数据踩出来的）

旧工程 txt 在真实数据中混用了三种历史写法，迁移器全部兼容：

1. `Key=Value` 与更老的 `Key:Value` 两种分隔符（同一工程内会混用）。
2. 部分 `Detail` 字符串存为 `___base64:<base64 of UTF-8>`，迁移时解码为明文 UTF-8。
3. 文件编码：优先按 UTF-8 读取；非法 UTF-8 时按 GBK(cp936) 解码转为 UTF-8（本次 5 个工程均为 UTF-8，转换计数 0）。

## 校验

`tests/v2_verify` 把迁移→打包产出的 `v2.ctxpkg` 交给运行核心 `TContextInterfaceDataEngine` 加载，并与旧编辑器 `Compile as Package` 的 `C_GamePackageBuffer` 旧包逐项比对：

- 节点树指纹（节点类 / ID / 路径 / 入口 / 交互文本与文本表 / 选项 detail、jump、显隐、计划跳转、任务联动的全字段）
- 数值模块指纹（名称、符号名、描述、初始值、当前值）
- 任务树指纹（类名、ID、名称、标志、描述、状态、日志、UserVariants、时钟参数）
- 资源字节（`英西海战.png`）
- 存档前缀/标题/作者/欢迎语
- 同一选项点击后的交互路径

5 个样本全部 `RESULT: PASS`。