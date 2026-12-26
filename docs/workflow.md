# 第一次用 GitHub 管游戏

## 只记住四样东西

| 名称 | 用它做什么 |
| --- | --- |
| Issue 任务 | 写下玩家想做的事、验收动作和预期结果。例「没油时点一张牌，手牌数量和敌人生命都不变」 |
| Branch 分支 | 试验改动的地方。稳定版本放在 `main`，新功能单独起名，例如 `feat/lantern` |
| Commit 提交 | 在本机保存一个有说明的改动版本。`push` 把提交上传到 GitHub |
| Pull Request（PR） | 在 GitHub 上比较改动，申请把分支合进 `main`。同一人可以自己开发、试玩和合并 |

`git pull` 是把远程的新提交同步到本地。PR 是提出合并请求。两者可以分开使用。

## 先试一次 PR

1. 打开仓库的 [Pull requests](https://github.com/sapienboy/bilibili-toy-deckbuilder/pulls) → **New pull request**。
2. 左边 **base** 选 `main`，右边 **compare** 选已经推送且有新提交的分支。若看到没有差异，检查是否已提交并推送、两边是否选成同一分支，或这个分支此前已合并。
3. 看 **Files changed** 或页面下方的差异。确认只有计划内改动，再点 **Create pull request**。按模板写清楚试玩方式、已测结果、未测项目。若此 PR 完整解决某任务，可以在正文写 `Closes #编号`，把编号换成实际数字。
4. 试玩不满意时继续改同一分支并推送，已有 PR 随之更新。满意后再用 **Squash and merge** 合成一次提交，确认合并。第一次练习只想预览时，停留在比较页面即可。
5. 合并后切回本地 `main` 并拉取更新。下一个功能从最新的 `main` 开新分支。若当前工作区有未提交的修改，先保存，避免覆盖。

## 让 Codex 帮忙操作

把下面这段和实际任务链接一起发给 Codex。若插件暂时不能读取私有仓库，可在已连接这个仓库的本地项目中继续，用任务正文补足上下文。

> 请先看仓库状态和这条 Issue 的验收条件。从最新 main 新建一个功能分支，只实现这条任务。按验收条件测试，列出未测项，提交并推送这条分支，创建中文 PR。若完全解决任务，在 PR 里关联关闭这条 Issue。把试玩方法和 PR 链接给我，留给我决定合并，不要发布到 B 站。

## 想学命令时照着走

在已连接仓库的项目目录打开终端。下面示范下一次开发时的全过程，分支名和文件路径要换成本次实际值。首次练习已准备好的分支无需再创建。

```powershell
git status
git switch main
git pull --ff-only origin main
git switch -c feat/lantern

# 修改和试玩完成后，再执行下面几行
git status
git add -- src/core/lantern.ts tests/lantern.test.ts
git diff --cached
git commit -m "实现留灯在下一回合触发一次"
git push -u origin feat/lantern
```

然后去 GitHub 按上面的步骤提 PR。合并完成后执行以下命令。

```powershell
git switch main
git pull --ff-only origin main
```

## 一个人也管得住的进度

- 用 [里程碑](https://github.com/sapienboy/bilibili-toy-deckbuilder/milestones) 表示一次可试玩的版本，每个版本只追一个目标。
- [Issues](https://github.com/sapienboy/bilibili-toy-deckbuilder/issues) 里一次只推进一条主任务。排队的任务保持打开，进行中的指派给自己，待试玩的放进 PR，通过后关闭任务。
- 每次验收先按设计例子走，再故意试一次极端情况，例如灯油用尽后连点或留灯生效前耐久归零。失败就写清复现步骤。
- 每周挑一次能玩的版本给朋友试，先修阻止他们完成一局的问题。新角色和新系统写进待办，等核心玩法得到验证再排期。

参考 [GitHub 官方分支工作流](https://docs.github.com/en/get-started/using-github/github-flow)。
