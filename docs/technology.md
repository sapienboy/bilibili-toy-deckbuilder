# 鲸落邮局 0.8 · 运行与实机验收

《鲸落邮局》使用 Godot 4.5.1 标准版、GDScript 和兼容渲染器。工程入口在 [game/project.godot](../game/project.godot)。主场景是 [main.tscn](../game/main.tscn)。Web 和 Windows 共用规则与存档格式，各自在本机保存。选人和存读档见[第一次出海](quick-start.md)。

## 版本交付

每次正式更新都从 `main` 取得完整工程和双端包。玩家从 README 的「下载」进入 GitHub 最新发布页，那里列出本版桌面包、网页包、数值工坊及其校验值。

1. 把 `game/project.godot`、README 和本版说明中的版本号改为相同的三段数字。用本版实机图更新 `docs/press`，检查配图、替代文字和链接不泄露结局。
2. 完成双端构建，运行 `python tools/portable.py` 刷新下载包和 SHA256SUMS.txt，再运行 `python tools/release_main.py`。默认只查本地，程序会读取两个压缩包里的 Godot 配置。
3. 把工程、资源、包和说明提交在一起。获得推送授权后运行 `python tools/release_main.py --push`。它只允许快进更新，并回读远端默认分支和提交。已用其他方式推送时，用 `--verify` 只读复核。
4. 发布授权另行确认。从核验过的提交创建发行草稿，上传双端包、数值工坊和两份校验文件，检查附件摘要再设为最新版。匿名打开下载页确认可用，再将旧发行页收为草稿，保留历史提交和标签。

## 初次运行

1. 从[引擎归档](https://godotengine.org/download/archive/4.5.1-stable/)下载标准版，解压到本机。打开 Godot，导入 `game/project.godot`，等右下方的导入进度走完，按 F5。
2. 要运行测试，在 PowerShell 把 `$env:GODOT` 指到与版本对应的控制台程序。下方示范项目内的便携位置，换成自己的安装路径即可。
3. 完整构建还需要 Python 3.10 或更新版本，以及同版本的 Web 和 Windows 导出模板。从 Godot 的「编辑器 → 管理导出模板」安装。在已有正式字体的情况下，打包只使用 Python 标准库。
4. 如 Windows 导入字体时编辑器退出，可用下方构建脚本逐个导入字体，再检查完整工程。源码树附带的 `.import` 保存导入参数，本机产生的 `.godot` 目录无需提交。

```powershell
$env:GODOT = (Resolve-Path -LiteralPath '.work/godot/Godot_v4.5.1-stable_win64_console.exe').Path
& $env:GODOT --headless --path game --script res://tests/trial_rules_test.gd
& $env:GODOT --headless --path game --script res://tests/first_crossing_test.gd
& $env:GODOT --path game --audio-driver Dummy --script res://tests/difficulty_ui_review.gd
```

三条测试依次检查五档海况与旧档边界、[四人首章同档对照](courier-playtest.md)、横屏选人操作。最后一条需要真实渲染器。若要复查 0.6 的档案，用 `res://tests/level_review.gd -- A --trace`。档案脚本和旧规则不随游戏导出。自动回放耗时不作真人游玩时长。

## 一次构建

在仓库根目录运行 [tools/build.ps1](../tools/build.ps1)。0.8 使用 `-Focused` 运行 34 项现行测试。加上 `-WithProofs` 再跑 19 项画面和交互校样。先检查正式资产、导入字体与工程、跑规则和存档测试，再导出 Web 和 Windows。

```powershell
& ./tools/build.ps1 -Focused # 两个平台
& ./tools/build.ps1 -Focused -WebOnly     # 只构建网页和本地候选包
& ./tools/build.ps1 -Focused -WithProofs  # 两个平台，另跑图形与交互验收
```

查看 `.work/build-logs/` 的日志。`-WithProofs` 还会在 `.work/proofs/` 留下选人、手记、商店、靠岸、牌面、战场与工坊等原生校样。逐张检查缺字、遮挡、点击区域和角色落脚点，分清摆拍场景与正常航程回放。

| 位置 | 内容 |
| --- | --- |
| `build/WhalefallPost.exe` | 自带资源的 Windows 游戏 |
| `build/web/` | Godot 原始单线程 Web 导出 |
| `build/toy/` | 按相对路径载入的网页目录 |
| `build/WhalefallPost-Toy.zip` | 入口在压缩包根目录的本地候选包 |

改稿先读[文案约定](writing.md)，再跑 [voice_test.gd](../game/tests/voice_test.gd)。新增汉字按[字库说明](typography.md)备好源字体，运行 `python tools/font.py` 重新生成子集，再用 `-WithProofs` 检查手书和印本。换图按[美术与声音验收](art-direction.md)更新证据。

## 浏览器预览

```powershell
python -m http.server 8765 --bind 127.0.0.1 --directory build/toy
```

访问[本地游戏](http://127.0.0.1:8765/)，首次操作后检查音效。重载时保持协议、主机和端口不变。更换地址或浏览器、使用隐私窗口、清除站点数据都可能使旧进度不可见。按 Ctrl+C 停止本机服务。

[打包器](../tools/bundle.py)用 XZ 压缩 WebAssembly，用 gzip 压缩牌局资源。浏览器从包内加载 [XZ 解码器](../tools/vendor/xz-decompress-0.2.3.min.js)，[许可随包](../game/credits/WEB-UNPACK.txt)。压好的内容，按约 960 KB 分成带内容指纹的同源 `.data` 数据块。打包时重新拼合与解压，和引擎导出的原件逐字节比较。加载器每份资源至多同时读取四块，丢包或长度不符时停止加载。浏览器用[加载脚本](../tools/packs.js)按需还原，再交给原生 Godot 加载器。条件包括 WebGL 2、WebAssembly、ReadableStream 和 DecompressionStream。入口页会报告缺失条件。游戏没有接支付、登录、远程排行榜或跨设备云存档。

## 导出后的实机复核

1. Windows 启动 `build/WhalefallPost.exe`，网页从上面的本地地址进入。桌面、平板和手机均按横屏核对。建议用测试账户和单独的浏览器配置，移动 EXE 不会隔离本机存档。
2. 换两位投递员，对照同档说明和各自的锁。翻看未解锁档后返回，确认实际选择没有改变。进战斗试拖牌、拖回取消、选目标、暂停和翻看信物。
3. 记下回合、手牌和能量，按 F5，再把另一个局面存到手动档。按 F9，先取消再确认。Windows 正常关闭后重新启动，网页刷新后重开，分别读自动、快速和手动档，对照保存时的局面。

网页的本机存档会在写入虚拟文件系统的同一帧保留新旧两份记录。浏览器若拦截本地存储，仍尝试从文件系统读取。自动档、手动档和快速档各自校验。试玩包当前的导出、浏览器复测、Windows 启停和 Toy 预览分别记在[进度页](status.md)。

## Toy 上线前

依据 [B 站 Toy 开发者 FAQ](https://www.bilibili.com/opus/1241171666570051585) 和[发布指引](https://www.bilibili.com/toy/publish/guide)复核发布权限、实际分类、资源后缀、网页入口和包体。包体和入口的本地检查上限见[打包器](../tools/bundle.py)。检查新版本时还要依照[官方内容自检清单](https://github.com/bilibili/toy/blob/main/skills/toy/references/content-checklist.md)，确认最新的资源政策和生成内容标识要求。

本机检查通过后，还要在获得授权的 Toy 预览环境里确认解压和加载、客户端返回、恢复进度、横持手机的音效和真实触控。平台能否接收这一导出格式以平台预览为准。本仓库不会自动上传、申请权限或提交审核。

游戏内的「设置 → 制作与许可」包含 Godot 的许可、引擎随附第三方库清单与字体授权，参见 [Godot 的发行许可说明](https://docs.godotengine.org/en/4.5/about/complying_with_licenses.html)。
