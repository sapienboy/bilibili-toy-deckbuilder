# 雾港守灯人 · Bilibili Toy 卡牌游戏

**现在挡 4 点，还是冒险等一回合挡 8 点？** 你是雾港最后一名守灯人，要在雾兽袭击时为船队照亮航道。每回合只能留一张牌，让它下一回合自动以双倍效果打出。这个取舍是第一轮试玩要验证的内容。

> 暂定项目名和规则。当前处于玩法验证阶段，尚未发布到 B 站。先试一场，再决定是否扩充内容。

## 第一次来这里

1. 看 [首战规则和出牌示例](docs/game-plan.md)。用文中的例子，算一下哪种出法能让灯塔多撑一轮。
2. 打开 [任务列表](https://github.com/sapienboy/bilibili-toy-deckbuilder/issues)，一次选一件能试玩、能验收的事。
3. 把 [分工示例](docs/agents.md) 复制到打开本项目的 Codex 聊天中。你负责试玩和取舍，主代理负责整合。
4. 按 [第一份 PR 指南](docs/workflow.md) 把通过验收的改动合入 `main`。合并只更新 GitHub，发布到 Toy 是独立的一步。

## 第一版做到哪里

| 阶段 | 你应该能亲手验证什么 |
| --- | --- |
| 纸面试打 | 预知今明两轮攻击，在立即打出和留灯之间做一次有代价的选择 |
| 单场原型 | 手机竖屏可以打完一场，能赢、能输、能从头再来 |
| 单局试玩 | 两场遭遇、一次航线选择和一场首领战，战后能用新牌改变打法 |
| Toy 测试 | 本地打包后，能从 B 站内打开、操作、恢复进度并重开 |

目标是单人、每局约 5–8 分钟。建议正式原型使用 **Phaser + TypeScript + Vite**，首版不需要自建服务器。工程结构、打包和站内检查见 [技术与发布清单](docs/technology.md)。

## 日常入口

[新建任务](https://github.com/sapienboy/bilibili-toy-deckbuilder/issues/new/choose) · [里程碑](https://github.com/sapienboy/bilibili-toy-deckbuilder/milestones) · [查看 PR](https://github.com/sapienboy/bilibili-toy-deckbuilder/pulls) · [项目协作约定](AGENTS.md)
