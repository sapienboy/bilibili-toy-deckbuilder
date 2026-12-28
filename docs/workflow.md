# 从一个问题到一次可试玩的合并

## 构建 0.7.3

在仓库根目录执行 `./tools/build.ps1 -Focused`。需要画面校样时加 `-WithProofs`。这条命令使用当前牌表，检查原版与升级、条件提示、四人战技、敌方招式、伤害、赠礼、重开和存读档，再导出网页和 Windows。以前的长航线录像里有寄牌和多项战技操作，不能用来给当前版本估算胜率。

## 第一次克隆

安装 Git 和 [Godot 标准版](https://godotengine.org/download/archive/4.5.1-stable/)。公开仓库可直接下载。要推送改动，先登录有写入权限的 GitHub 账户。当前 Godot 开发分支名为 `feat/godot-tidebound`。

```powershell
git clone https://github.com/sapienboy/whalefall-post.git
Set-Location -LiteralPath .\whalefall-post
git switch feat/godot-tidebound
git switch -c fix/relic-touch
```

每个功能用一条短分支。上面的名字示范一次触屏修正。若 Godot 版已合并，先更新 `main`，再从它新建分支。具体运行办法见[构建与预览](technology.md)。

## 立项和复核

1. 在 [Issues](https://github.com/sapienboy/whalefall-post/issues) 选任务或异常模板。标题写玩家实际遇到的事。指定一位负责人，给出操作顺序，说明如何判断成功。
2. 动手前运行 `git status --short --branch`。新玩法记下同一起手至少两种决定，画面问题保留正常与异常截图。与其他人共用入口时先划定各自修改范围。
3. 完成后按[构建流程](technology.md)复验。若改了牌库或难度，记录调整前后和合理的失败分支。改了画面，附实机截图与触屏结果。把仍有风险的部分写在 [项目状态](status.md) 里。

## 发送变更

```powershell
git status --short
git diff
git add -- game/scripts/relic_rack.gd game/tests/relic_review.gd
git diff --cached --check
git diff --cached --stat
git commit -m "修正手机上查看信物时误触战斗的问题"
git push -u origin fix/relic-touch
```

文件列表和提交说明按实际变更调整。图像或字体变动要带上 Godot 的 `.import`，新脚本带 `.uid`。源凭据、私有原稿、存档与构建缓存留在本机。

打开 [Pull requests](https://github.com/sapienboy/whalefall-post/pulls)，点 **New pull request**。选择实际起点为 base，刚推送的分支为 compare。Godot 主开发分支第一次合入时用 [main 与试航版对照](https://github.com/sapienboy/whalefall-post/compare/main...feat/godot-tidebound?expand=1)。填好[试玩说明](../.github/pull_request_template.md)再提交。以后往同一分支推送，PR 会更新。

## 单独构建数值工坊

[试玩说明](balance-lab.md)随工坊打包。工坊在自己的窗口启动，用独立存档。排查问题时，先问清是单场试战、整局试航还是正式游戏。朋友导出的 JSON 只带数值差异和试战安排，可以复现起手，不能还原朋友打到一半的航程。

用 Godot 4.5.1 打开 `game/lab/workshop.tscn` 运行场景。正式项目仍从 `main.tscn` 启动。Windows 导出使用本地正式构建生成的字体缓存和图标，命令如下。

```powershell
python tools/build_lab.py --godot $Godot
```

脚本在临时副本中改入口与存档路径，验证方案、读写和极值，导出后从 ZIP 解压启动。桌面包留在 `build`。正常游戏的两份下载和校验表不随工坊改动。

新增数值时，要同时核对战报和说明。信物的数值顺序见 `game/lab/gift_fields.gd`，数字占位要对应 `Tune.relic` 的最后一个参数。更改牌面后，`lab_rules_test` 会逐个改值核对文案。交互校样用 `game/tests/lab_review.gd`，参数为一个独立的本地输出目录，覆盖导入、撤销、单场复战、整局读档与切换方案。

## 收尾

查看差异，按复现步骤亲自玩过再合并。修复已合并的错误优先另开更正提交，必要时用 GitHub 的 Revert 建回退 PR，保留历史。合并、生成可执行文件、提交 Toy 审核和向玩家公开是四个独立步骤。
