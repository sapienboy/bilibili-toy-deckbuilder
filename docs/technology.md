# 运行、测试和 Toy 预览

《鲸落邮局》使用 Godot 4.5.1 标准版、GDScript 和兼容渲染器。工程入口在 [game/project.godot](../game/project.godot)。Web 和 Windows 共用战斗结算、航程与本机存档格式。发行包使用项目随附的字体和绘画，运行时无需外部字体服务。

## 初次运行

1. 从[引擎归档](https://godotengine.org/download/archive/4.5.1-stable/)下载标准版，解压到本机。打开 Godot，导入 `game/project.godot`，等右下方的导入进度走完，按 F5。
2. 要运行测试，在 PowerShell 把 `$env:GODOT` 指到与版本对应的控制台程序。下方示范项目内的便携位置，换成自己的安装路径即可。
3. 完整构建还需要 Python 3.10 或更新版本，以及同版本的 Web 和 Windows 导出模板。从 Godot 的「编辑器 → 管理导出模板」安装。在已有正式字体的情况下，打包只使用 Python 标准库。
4. 若 Windows 第一次导入大字体时编辑器退出，可先运行下方的构建脚本。它将各字库分开导入，再在实际工程里检查一遍。源码树附带的 `.import` 保存导入参数，本机产生的 `.godot` 目录无需提交。

```powershell
$env:GODOT = (Resolve-Path -LiteralPath '.work/godot/Godot_v4.5.1-stable_win64_console.exe').Path
& $env:GODOT --headless --path game --script res://tests/combat_test.gd -- --focused
& $env:GODOT --headless --path game --script res://tests/level_review.gd
& $env:GODOT --headless --path game --script res://tests/pace_review.gd
```

关卡验收按固定种子、选图、取牌和出牌顺序完整回放。单看某个关卡可用 `-- A --trace`，详见[关卡手记](level-review.md)。难度对照里的出牌策略只衡量规则变化，不能用来报告真实玩家的胜率或通关时间。

## 一次构建

在仓库根目录选择一条命令。详细入口为 [build.ps1](../tools/build.ps1)。

```powershell
# 只要网页和 Toy 本地候选包
& ./tools/build.ps1 -WebOnly
# 包含原生截图、输入复核、网页和 Windows 可执行文件
& ./tools/build.ps1 -WithProofs
```

查看 `.work/build-logs` 的日志和 `.work/proofs` 的画面。美术校样脚本需要真实渲染器。请区分展示用敌人、用于布局的压力手牌与从正常航程逐步走出的存档。

| 位置 | 内容 |
| --- | --- |
| `build/WhalefallPost.exe` | 自带资源的 Windows 游戏 |
| `build/web/` | Godot 原始单线程 Web 导出 |
| `build/toy/` | 按相对路径载入的网页目录 |
| `build/WhalefallPost-Toy.zip` | 入口在压缩包根目录的本地候选包 |

首次发布前，先跑 `python tools/asset_gate.py` 确认资产和证据是否匹配。新图按[审阅流程](art-direction.md)更新。工程中的字体已经是游戏用子集，新增汉字请看[字样与字库](typography.md)。

## 浏览器预览

```powershell
python -m http.server 8765 --bind 127.0.0.1 --directory build/toy
```

访问[本地游戏](http://127.0.0.1:8765/)。切到手机尺寸，测试开始、暂停、切字样、浏览随身信物、出牌、存档和刷新后继续。第一次操作后才会响起声音。存档由同源浏览器管理，隐私模式、清除站点数据、更换网址或设备都可能让旧进度不可见。结束本机服务时按 Ctrl+C。

[打包器](../tools/bundle.py)使用 gzip 与 Base85，把 WebAssembly 和牌局资源分装到同源静态模块中。每段及完整资源都经过解码比对。浏览器用[加载脚本](../tools/packs.js)按需还原，再交给原生 Godot 加载器。条件包括 WebGL 2、WebAssembly、ReadableStream 和 DecompressionStream。入口页会报告缺失条件。游戏没有接支付、登录、远程排行榜或跨设备云存档。

## Toy 上线前

依据 [B 站 Toy 开发者 FAQ](https://www.bilibili.com/opus/1241171666570051585) 和[发布指引](https://www.bilibili.com/toy/publish/guide)复核发布权限、实际分类、资源后缀、网页入口和包体。当前构建按 50,000,000 字节同时检查压缩与解压总量，入口不超过 1,000,000 字节。检查新版本时还要依照[官方内容自检清单](https://github.com/bilibili/toy/blob/main/skills/toy/references/content-checklist.md)，确认最新的资源政策和生成内容标识要求。

本机检查通过后，还要在获得授权的 Toy 预览环境里确认解压和加载、客户端返回、恢复进度、手机音效和真实触控。平台能否接收这一导出格式以平台预览为准。本仓库不会自动上传、申请权限或提交审核。

游戏内的「设置 → 制作与许可」包含 Godot 的许可、引擎随附第三方库清单与字体授权，参见 [Godot 的发行许可说明](https://docs.godotengine.org/en/4.5/about/complying_with_licenses.html)。
