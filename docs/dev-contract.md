# 鲸落邮局 0.6 · 模块与接口索引

工程根目录为 [game](../game/project.godot)，使用 Godot 4.5.1 和 UTF-8 GDScript，导出 Web 与 Windows。改动前先核对[底层约束](../game/scripts/foundation.gd)、[美术与声音验收](art-direction.md)和[跨模块测试](../game/tests/foundation_test.gd)。以下路径中的 `res://` 从 Godot 工程根目录算起。

## 一趟航程怎样流转

1. [选人页](../game/scripts/couriers.gd)用 `crew`、`difficulty` 表示投递员和实选档，`preview_level` 只供翻看。退出预览后，[主控制器](../game/scripts/main.gd)的 `start_run()` 先核准档位，再调[航程](../game/scripts/voyage.gd)的 `v.start(hero, difficulty, seed_value)`。出发时把 [Registry.snapshot](../game/scripts/registry.gd) 写入 `v.d.unlocks`，途中获得的首胜奖励从下趟起进入候选池。
2. `v.d.stage` 取 `region`、`map`、`battle`、`choice`、`deckpick`、`ending` 之一。`v.info()` 返回页面副本。按钮把所选项的 `action` 和 `arg` 交给 `v.act()`，由规则端复查 `enabled`。读取页面、预览或取消交易不消耗奖励随机数。三章各选一片海，每章八站，编号 0/1、2/3、4/5 分别是三章的选图范围。
3. 遇敌时 `enter_stage()` 从页面取得 `enemy`、`elite`、`battle_seed`，调用[战斗入口](../game/scripts/fight.gd) `fight.start(v.d, enemy, elite, battle_seed)`。战斗保存自己的状态。每次合法操作后，主控制器把操作前后的 `view()` 交给声音和动画。结束时只调用一次 `v.finish_battle(view)`，据此结算生命、投递、潮汐、委托和奖励。渡口胜利回执要能对应整支敌队。
4. `save_run()` 更新自动续航，结案时清空。收藏、通关档位和设置另存于 `user://logbook.json`。读回旧航程时仍使用当前档案里的永久进度。

## 档位与旧存档

- 难度编号 1–5。名称取自 [Foundation.TRIAL_NAMES](../game/scripts/foundation.gd)，四人共用 [sea_trials.gd](../game/scripts/sea_trials.gd) 的限制和说明。选人和暂停使用同一份「难度介绍」。`rank_clears` 按投递员编号的字符串存最高通关档，缺省为 0。只在新航程赢得下一档时更新，失败、重玩已过档或旧档通关不推进。
- [save_slots.gd](../game/scripts/save_slots.gd) 管理五个槽位。0 为自动续航，1 为快速档，2–4 为三个手动档。外层存档版本仍为 2，内层 `voyage.version` 为 3。战斗中另存 `fight`，先解码并核对角色、难度和战斗状态，确认后才替换当前航程。
- 旧内层 v2 的 0、1、2 分别迁到 0、1、4，航程和进行中的战斗均标 `old_course=true`。0 只供旧档续航。新档按角色进度校验，拒收越级或档位不一致的存档。兼容性测试要经过 JSON 序列化、重新启动和再次读档。
- 改动入口后复验[解锁和迁移](../game/tests/trial_locks_test.gd)、[手动槽位和备份](../game/tests/save_slots_test.gd)、[选人交互](../game/tests/difficulty_ui_review.gd)。使用隔离档案。

## 容易混淆的编号

| 数据 | 读取入口 | 改动时留意 |
| --- | --- | --- |
| 卡牌 | [book.gd](../game/scripts/book.gd) 的 `collection_ids(hero)`、`reward_ids(hero, unlocks)`、`starter(hero)` | 每人 72 个牌位。`ids(hero)` 只列 00–51，64–71 也常驻。52–63 依海域成对解锁。常驻 60 张包含 4 种初始牌，起始牌组实际是 10 张。战后选牌按稀有度筛选，不抽初始。`0_02+` 代表阿翎 02 号的升级版，原牌与升级版共用 `art` 和稀有度 |
| 卡种与稀有度 | [牌表](../game/scripts/mail_cards.gd)、[能力表](../game/scripts/power_set.gd)、[能力图标](../game/scripts/powers.gd) | `kind` 为 `card` 或 `power`，全套 288 张含 52 张能力牌。`rank` 从 0 至 4 是初始、普通、稀有、史诗、传说，每人依次 4、23、23、17、5 张。`suit` 为刃 0、潮 1、星 2 |
| 信物 | `book.relic(id)`、[reliquary.gd](../game/scripts/reliquary.gd) | 0–35 常驻通用，36–59 每人六件专属，60–77 依 `Reliquary.KEEPERS` 对应首胜。展示顺序 `Foundation.KEEPER_ORDER` 按海域排，不能用来推导信物编号 |
| 敌人与目标 | [敌人名录](../game/scripts/menagerie.gd)、[阵容](../game/scripts/formation.gd) | 普通 0–10 和 17–29，精英 30–47，守门人 11–16 和 100–111。用 `book.is_boss()` 判断。战内槽 0 是领队或本体，1、2 是搭档或部位。击倒后保留槽号。部位 200–211 不进敌池 |
| 书信与收藏 | [tide_archive.gd](../game/scripts/tide_archive.gd)、[office.gd](../game/scripts/office.gd) | 地方戳和委托戳按海域与类型识别。章末以及回寄谜题使用归岸、放海、守灯。常规结局按 `ending_id` 存档。隐藏内容的入口统一调用 `Registry.has_final()`，不能只凭旧档 `true_ready` 开启 |

## 改一处，接着查哪里

| 修改入口 | 需要同时检查的地方 | 回归依据 |
| --- | --- | --- |
| `fight.play(index)`、`ability(index)`、`end_turn()` | [战技](../game/scripts/post_arts.gd)、[牌效](../game/scripts/weave.gd)、[潮汐](../game/scripts/tide_meter.gd)。手牌下标 0–9，满手不误抽，余戳跨轮，三格潮汐进度跨战 | [角色手记](character-review.md)、[能力牌](powers.md) |
| `mail(index)`、`play(index, true)`、`intercept(target)` | 寄往下战每战一次。`true` 表示[回函](../game/scripts/reply.gd)，替换效果仍计出牌。[截信](../game/scripts/intercept.gd)从第二轮起每轮首次集戳前可用一次，`-1` 自拆，0–2 转投。检查 `sent`、`reply_used`、`intercepted` 的保存周期和[输入面板](../game/scripts/intercept_view.gd) | [截信规则](intercept.md)、[同档实战](intercept-routes.md)、[回函测试](../game/tests/reply_test.gd) |
| `aim(index)`、[招式顺序](../game/scripts/foes.gd)、[反制](../game/scripts/enemy_orders.gd) | `view().targets`、`target`、`last_attack` 和受截信影响的 `hit_values`。渡口须全灭，首领只需击败本体。复查反击归属、转阶段、部位、委托计数 | [敌人读招](enemies.md)、[阵容测试](../game/tests/formation_test.gd) |
| [奇遇](../game/scripts/shore_events.gd)、[托运](../game/scripts/drift.gd)、奖励 | 在 `voyage.gd` 对齐候选池、选项费用、禁用条件、结算、日志和读档校验。事件编号只能追加。正费用扣邮贝，负费用扣生命且至少留 1 点。确认后才显示对应回音，取消不得重记日志 | [航程测试](../game/tests/voyage_test.gd)、[奇遇分支](../game/tests/shore_secrets_test.gd)、[跨局测试](../game/tests/progression_test.gd) |
| [画布](../game/scripts/canvas.gd)、[战场](../game/scripts/battle_view.gd)、[卡面](../game/scripts/cards_view.gd) | 固定 1600×900 横屏画布，另验 1280×800 平板与 844×390 横持手机。逻辑坐标与点击区域共用 `zoom`、`offset`。`paint()` 绘图，`p.hit()` 注册交互。[瞄准](../game/scripts/targeting.gd)和[意图](../game/scripts/intel.gd)按目标读数据，`incoming` 仅供测算，不向玩家显示合计失血 | [拖放与触控](../game/tests/interaction_review.gd)、[卡面校样](../game/tests/illustration_review.gd) |
| [守门人画幅](../game/scripts/boss_plates.gd)、[动作](../game/scripts/combat_pose.gd)、[音效](../game/scripts/score.gd) | 换图后同看脚底、目光、出招点、受击点、部位和[转阶段](../game/scripts/ascension.gd)。`score.cue()` 与 `board.feedback()` 使用同一动作和结算前后状态。[乐曲编排](../game/scripts/soundstage.gd)与[听潮室](../game/scripts/listening_room.gd)按守门人编号对应 | [实战校样](../game/tests/studio_review.gd)、[声音验收](soundstage.md) |

## 改稿与画面

写作先读[值夜人写字的规矩](writing.md)。[随船手记](../game/scripts/field_notes.gd)教操作，[奇遇](../game/scripts/shore_events.gd)写眼前能选的事。按事件号和选项顺序对照[前 30 场回音](../game/scripts/shore_echoes_a.gd)和[后 30 场回音](../game/scripts/shore_echoes_b.gd)。先检查首次到访，再读回已选的存档，避免提前透露结果。

[战场景深](../game/scripts/hd_stage.gd)、[角色受光](../game/scripts/actor_light.gd)和[落地投影](../game/scripts/cast_ground.gd)共用舞台光向。换图或改镜头后在[战斗空间校样](../game/tests/diorama_review.gd)复查脚底、群敌站位和瞄准落点，另看低动效。

## 交付前

按[测试索引](combat-tests.md)先复现被修改的局面，再依[固定航程](level-review.md)走完整局。改动角色、章节、稀有度或编号时同步核对存档迁移、图鉴、界面、素材和测试。已发布编号留在原位。正式资源须通过[资产检查](../tools/asset_gate.py)，核对 `docs/review/assets.json` 中的文件指纹和审阅记录。

按[运行与实机验收](technology.md)执行 [tools/build.ps1](../tools/build.ps1)，原生图形复核加 `-WithProofs`。分开登记导出结果、实机操作和平台预览。
