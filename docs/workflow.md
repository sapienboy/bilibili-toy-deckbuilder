# 从一个问题到一次可试玩的合并

## 第一次克隆

安装 Git 和 [Godot 标准版](https://godotengine.org/download/archive/4.5.1-stable/)。用对仓库有权限的 GitHub 账户登录。当前 Godot 开发分支名为 `feat/godot-tidebound`。

```powershell
git clone https://github.com/sapienboy/bilibili-toy-deckbuilder.git
Set-Location -LiteralPath .\bilibili-toy-deckbuilder
git switch feat/godot-tidebound
git switch -c fix/relic-touch
```

每个功能用一条短分支。上面的名字示范一次触屏修正。若 Godot 版已合并，先更新 `main`，再从它新建分支。具体运行办法见[构建与预览](technology.md)。

## 立项和复核

1. 在 [Issues](https://github.com/sapienboy/bilibili-toy-deckbuilder/issues) 选任务或异常模板。标题写玩家实际遇到的事。指定一位负责人，给出操作顺序，说明如何判断成功。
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

打开 [Pull requests](https://github.com/sapienboy/bilibili-toy-deckbuilder/pulls)，点 **New pull request**。选择实际起点为 base，刚推送的分支为 compare。Godot 主开发分支第一次合入时用 [main 与试航版对照](https://github.com/sapienboy/bilibili-toy-deckbuilder/compare/main...feat/godot-tidebound?expand=1)。填好[试玩说明](../.github/pull_request_template.md)再提交。以后往同一分支推送，PR 会更新。

## 收尾

查看差异，按复现步骤亲自玩过再合并。修复已合并的错误优先另开更正提交，必要时用 GitHub 的 Revert 建回退 PR，保留历史。合并、生成可执行文件、提交 Toy 审核和向玩家公开是四个独立步骤。
