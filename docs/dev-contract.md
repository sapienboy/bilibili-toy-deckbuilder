# 鲸落邮局 · 模块与接口索引

工程根目录为 [game](../game/project.godot)，使用 Godot 4.5.1 和 UTF-8 GDScript，导出 Web 与 Windows。改动前先核对[底层约束](../game/scripts/foundation.gd)、[美术与声音验收](art-direction.md)和[跨模块测试](../game/tests/foundation_test.gd)。以下路径中的 `res://` 从 Godot 工程根目录算起。

## 一局怎样流转

1. [主控制器](../game/scripts/main.gd)的 `start_run()` 创建[航程](../game/scripts/voyage.gd)，调用 `v.start(hero, difficulty, seed_value)`，再把 [Registry.snapshot](../game/scripts/registry.gd) 写入 `v.d.unlocks`。难度 0、1、2 依次为旅人、领航、险途。后续首胜写入跨局档案，本局候选池继续用出发时的快照。
2. `v.d.stage` 取 `region`、`map`、`battle`、`choice`、`deckpick`、`ending` 之一。`v.info()` 返回页面副本。按钮把所选项的 `action` 和 `arg` 交给 `v.act()`，由规则端复查 `enabled`。读取页面、预览或取消交易不消耗奖励随机数。三章各选一片海，每章八站，编号 0/1、2/3、4/5 分别是三章的选图范围。
3. 遇敌时 `enter_stage()` 从页面取得 `enemy`、`elite`、`battle_seed`，调用[战斗入口](../game/scripts/fight.gd) `fight.start(v.d, enemy, elite, battle_seed)`。战斗保存自己的状态。每次合法操作后，主控制器把操作前后的 `view()` 交给声音和动画。结束时只调用一次 `v.finish_battle(view)`，据此结算生命、投递、潮汐、委托和奖励。渡口胜利回执要能对应整支敌队。
4. `save_run()` 在 `user://voyage.json` 保存航程和必要的战斗快照，结案清空续航。`user://logbook.json` 保存解锁、结局、设置和回执。主存档外层与航程内层分别校验版本，改字段需验证两层的 JSON 往返、旧档补值、非法输入拒绝和失败后重开。测试使用隔离档案。

## 容易混淆的编号

| 数据 | 读取入口 | 改动时留意 |
| --- | --- | --- |
| 卡牌 | [book.gd](../game/scripts/book.gd) 的 `collection_ids(hero)`、`reward_ids(hero, unlocks)`、`starter(hero)` | 每人 72 个牌位。`ids(hero)` 只列 00–51，64–71 也常驻。52–63 依海域成对解锁。常驻 60 张包含 4 种初始牌，起始牌组实际是 10 张。战后选牌按稀有度筛选，不抽初始。`0_02+` 代表阿翎 02 号的升级版，原牌与升级版共用 `art` 和稀有度 |
| 卡种与稀有度 | [牌表](../game/scripts/mail_cards.gd)、[能力表](../game/scripts/power_set.gd)、[能力图标](../game/scripts/powers.gd) | `kind` 为 `card` 或 `power`，全套 288 张含 52 张能力牌。`rank` 从 0 至 4 是初始、普通、稀有、史诗、传说，每人依次 4、23、23、17、5 张。`suit` 为刃 0、潮 1、星 2 |
| 信物 | `book.relic(id)`、[reliquary.gd](../game/scripts/reliquary.gd) | 0–35 常驻通用，36–59 每人六件专属，60–77 依 `Reliquary.KEEPERS` 对应首胜。展示顺序 `Foundation.KEEPER_ORDER` 按海域排，不能用来推导信物编号 |
| 敌人与目标 | [敌人名录](../game/scripts/menagerie.gd)、[阵容](../game/scripts/formation.gd) | 普通 0–10 和 17–29，精英 30–47，守门人 11–16 和 100–111。用 `book.is_boss()` 判断。战内槽 0 是领队或本体，1、2 是搭档或部位。击倒后保留槽号。部位 200–211 不进敌池 |
| 书信与收藏 | [tide_archive.gd](../game/scripts/tide_archive.gd)、[office.gd](../game/scripts/office.gd) | 地方戳和委托戳按海域与类型识别。章末以及回寄谜题使用归岸、放海、守灯。八个常规结局按 `ending_id` 存档，最后投递用独立的 `true_ready`、`true_ending` |

## 改一处，接着查哪里

| 修改入口 | 需要同时检查的地方 | 回归依据 |
| --- | --- | --- |
| `fight.play(index)`、`ability(index)`、`end_turn()` | [战技](../game/scripts/post_arts.gd)、[牌效](../game/scripts/weave.gd)、[潮汐](../game/scripts/tide_meter.gd)。手牌下标 0–9，满手不误抽，余戳跨轮，三格潮汐进度跨战 | [角色手记](character-review.md)、[能力牌](powers.md) |
| `mail(index)`、`play(index, true)`、`intercept(target)` | 寄往下战每战一次。`true` 表示[回函](../game/scripts/reply.gd)，替换效果仍计出牌。[截信](../game/scripts/intercept.gd)从第二轮起每轮首次集戳前可用一次，`-1` 自拆，0–2 转投。检查 `sent`、`reply_used`、`intercepted` 的保存周期和[输入面板](../game/scripts/intercept_view.gd) | [截信规则](intercept.md)、[同档实战](intercept-routes.md)、[回函测试](../game/tests/reply_test.gd) |
| `aim(index)`、[招式顺序](../game/scripts/foes.gd)、[反制](../game/scripts/enemy_orders.gd) | `view().targets`、`target`、`last_attack` 和受截信影响的 `hit_values`。渡口须全灭，首领只需击败本体。复查反击归属、转阶段、部位、委托计数 | [敌人读招](enemies.md)、[阵容测试](../game/tests/formation_test.gd) |
| [奇遇](../game/scripts/shore_events.gd)、[托运](../game/scripts/drift.gd)、奖励 | 在 `voyage.gd` 对齐候选池、选项费用、禁用条件、结算、日志和读档校验。事件编号只能追加。正费用扣邮贝，负费用扣生命且至少留 1 点 | [航程测试](../game/tests/voyage_test.gd)、[跨局测试](../game/tests/progression_test.gd)、[剧情线索](story.md) |
| [画布](../game/scripts/canvas.gd)、[战场](../game/scripts/battle_view.gd)、[卡面](../game/scripts/cards_view.gd) | 横向 1600×900、竖向 900×1600。逻辑坐标与点击区域共用 `zoom`、`offset`。`paint()` 绘图，`p.hit()` 注册交互。[瞄准](../game/scripts/targeting.gd)和[意图](../game/scripts/intel.gd)按目标读数据，`incoming` 仅供测算，不向玩家显示合计失血 | [拖放与触控](../game/tests/interaction_review.gd)、[卡面校样](../game/tests/illustration_review.gd) |
| [守门人画幅](../game/scripts/boss_plates.gd)、[动作](../game/scripts/combat_pose.gd)、[音效](../game/scripts/score.gd) | 换图后同看脚底、目光、出招点、受击点、部位和[转阶段](../game/scripts/ascension.gd)。`score.cue()` 与 `board.feedback()` 使用同一动作和结算前后状态。[乐曲编排](../game/scripts/soundstage.gd)与[听潮室](../game/scripts/listening_room.gd)按守门人编号对应 | [实战校样](../game/tests/studio_review.gd)、[声音验收](soundstage.md) |

## 交付前

按[测试索引](combat-tests.md)先复现被修改的局面，再依[固定航程](level-review.md)走完整局。改动角色、章节、稀有度或编号时同步核对存档迁移、图鉴、界面、素材和测试。已发布编号留在原位。正式资源须通过[资产检查](../tools/asset_gate.py)，核对 `docs/review/assets.json` 中的文件指纹和审阅记录。

从仓库根目录执行 [tools/build.ps1](../tools/build.ps1)。默认导出网页与 Windows，`-WebOnly` 仅导出网页，`-WithProofs` 追加图像与交互校样。导出成功、浏览器实际游玩和 Toy 平台发布分别记录。
