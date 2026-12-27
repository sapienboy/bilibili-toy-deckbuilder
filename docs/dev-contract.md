# 鲸落邮局 0.7 · 模块与接口索引

> **已退役**　正式战斗已移除满潮、回函和截信，续读旧档也不恢复。三色截击、寄往下战和反击各自结算。旧牌面和旧操作只供 0.6 回放测试。

工程根目录为 [game](../game/project.godot)，使用 Godot 4.5.1 和 UTF-8 GDScript，导出 Web 与 Windows。改动前先核对[底层约束](../game/scripts/foundation.gd)、[美术与声音验收](art-direction.md)和[跨模块测试](../game/tests/foundation_test.gd)。以下路径中的 `res://` 从 Godot 工程根目录算起。

## 一趟航程怎样流转

1. [选人页](../game/scripts/couriers.gd)用 `crew`、`difficulty` 表示投递员和实选档，`preview_level` 只供翻看。退出预览后，[主控制器](../game/scripts/main.gd)的 `start_run()` 先核准档位，再调[航程](../game/scripts/voyage.gd)的 `v.start(hero, difficulty, seed_value)`。出发时把 [Registry.snapshot](../game/scripts/registry.gd) 写入 `v.d.unlocks`，途中获得的首胜奖励从下趟起进入候选池。
2. `v.d.stage` 取 `region`、`map`、`battle`、`choice`、`deckpick`、`ending` 之一。`v.info()` 返回页面副本。按钮把所选项的 `action` 和 `arg` 交给 `v.act()`，由规则端复查 `enabled`。读取页面、预览或取消交易不消耗奖励随机数。三章各选一片海，每章八站，编号 0/1、2/3、4/5 分别是三章的选图范围。
3. 遇敌时 `enter_stage()` 从页面取得 `enemy`、`elite`、`battle_seed`，调用[战斗入口](../game/scripts/fight.gd) `fight.start(v.d, enemy, elite, battle_seed)`。战斗保存自己的状态。每次合法操作后，主控制器把操作前后的 `view()` 交给声音和动画。结束时只调用一次 `v.finish_battle(view)`，据此结算生命、投递、委托和奖励。渡口胜利回执要能对应整支敌队。
4. `save_run()` 更新自动续航，结案时清空。收藏、通关档位和设置另存于 `user://logbook.json`。读回旧航程时仍使用当前档案里的永久进度。
5. 在标题页确认「从头再战」时，`_restart_encounter()` 读自动续航，沿用入场牌组、生命、进度和 `battle_seed` 新建战斗。中途出牌不保留，不重抽航线。第一次入战和从头再战会调用 `board.arm_arrival()`，普通续读不重播。另查[重打本场](../game/tests/battle_restart_test.gd)。

## 档位与旧存档

- 平潮、暗涌、叠浪、狂澜、覆海依次为 1–5 档。名称取自 [Foundation.TRIAL_NAMES](../game/scripts/foundation.gd)，四人共用 [sea_trials.gd](../game/scripts/sea_trials.gd) 的限制和说明。选人和暂停使用同一份「难度介绍」。`rank_clears` 以投递员编号的字符串为键，记录最高通关档，缺省为 0。只有按顺序打通下一档才更新。带 `old_course` 的迁移档不晋级，未带此标记的 0.6 五档存档仍可按顺序晋级。
- [save_slots.gd](../game/scripts/save_slots.gd) 管理五个槽位。0 为自动续航，1 为快速档，2–4 为三个手动档。外层存档版本仍为 2，内层 `voyage.version` 为 3。战斗中另存 `fight`，先解码并核对角色、难度和战斗状态，确认后才替换当前航程。
- `rules` 单独记录海况版本。`v.start()` 写入 7，缺项按 6 读。航程与战斗的规则号必须一致。旧档保留对应的航图、补给与敌招规则，牌面统一读现版。`Voyage.load_data()` 清掉 `tide` 和 `bursts`，`Fight.load_data()` 清掉 `reply_used`、`tide`、`tide_bursts` 和 `intercepted`，并给缺少 `returning` 的旧档补空数组。
- 旧内层 v2 的 0、1、2 分别迁到 0、1、4，航程和进行中的战斗均标 `old_course=true`。这些迁移档均不晋级，0 档不再开放新局。新档按角色进度校验，拒收越级或档位不一致的存档。兼容性测试要经过 JSON 序列化、重新启动和再次读档。
- 只有测试才加载[旧航程](../game/tests/archived_voyage.gd)、[旧战斗](../game/tests/archived_fight.gd)、[旧牌表](../game/tests/archived_book.gd)和[旧潮汐](../game/tests/archived_meter.gd)。[关卡回放](../game/tests/level_review.gd)用 `play_legacy()` 重放旧分支。正式战斗只调 `play(index)`。[两个导出预设](../game/export_presets.cfg)均排除测试目录。
- 改动入口后复验[解锁和迁移](../game/tests/trial_locks_test.gd)、[手动槽位和备份](../game/tests/save_slots_test.gd)、[选人交互](../game/tests/difficulty_ui_review.gd)。使用隔离档案。

## 容易混淆的编号

| 数据 | 读取入口 | 改动时留意 |
| --- | --- | --- |
| 卡牌 | [book.gd](../game/scripts/book.gd) 的 `collection_ids(hero)`、`reward_ids(hero, unlocks)`、`starter(hero)` | 每人 72 个牌位。`ids(hero)` 只列 00–51，64–71 也常驻。52–63 依海域成对解锁。常驻 60 张包含 4 种初始牌，起始牌组实际是 10 张。战后选牌不抽初始。`_rank()` 决定稀有度，`_draw_card()` 从启程时已解锁的该档牌中选，优先本局未见过的牌。牌本身没有章节门槛，第一章也可抽到已解锁的传说。`0_02+` 代表阿翎 02 号的升级版，原牌与升级版共用 `art` 和稀有度 |
| 卡种与稀有度 | [牌表](../game/scripts/mail_cards.gd)、[能力表](../game/scripts/power_set.gd)、[能力图标](../game/scripts/powers.gd) | `kind` 为 `card` 或 `power`，全套 288 张含 52 张能力牌。`rank` 从 0 至 4 是初始、普通、稀有、史诗、传说，每人依次 4、23、23、17、5 张。`suit` 为刃 0、潮 1、星 2 |
| 信物 | `book.relic(id)`、[reliquary.gd](../game/scripts/reliquary.gd) | 0–35 常驻通用，36–59 每人六件专属，60–77 依 `Reliquary.KEEPERS` 对应首胜。展示顺序 `Foundation.KEEPER_ORDER` 按海域排，不能用来推导信物编号 |
| 敌人与目标 | [敌人名录](../game/scripts/menagerie.gd)、[阵容](../game/scripts/formation.gd) | 普通 0–10 和 17–29，精英 30–47，守门人 11–16 和 100–111。用 `book.is_boss()` 判断。战内槽 0 是领队或本体，1、2 是搭档或部位。击倒后保留槽号。部位 200–211 不进敌池 |
| 书信与收藏 | [tide_archive.gd](../game/scripts/tide_archive.gd)、[office.gd](../game/scripts/office.gd) | 地方戳和委托戳按海域与类型识别。章末以及回寄谜题使用归岸、放海、守灯。常规结局按 `ending_id` 存档。隐藏内容的入口统一调用 `Registry.has_final()`，不能只凭旧档 `true_ready` 开启 |

## 改一处，接着查哪里

| 修改入口 | 需要同时检查的地方 | 回归依据 |
| --- | --- | --- |
| `fight.play(index)`、`ability(index)`、`end_turn()` | [战技](../game/scripts/post_arts.gd)、[牌效](../game/scripts/weave.gd)、[阿翎与橘九牌面](../game/scripts/courier_prints.gd)、[钟伯与砚璃牌面](../game/scripts/harbour_prints.gd)。手牌下标 0–9，三戳立即结算，余戳通常跨轮。`left` 只认接完敌招仍在手里的牌。`returning` 逐张对应 `spent` 中已打出的牌，先收回再抽牌，超过十张的排到抽牌堆顶 | [角色手记](character-review.md)、[能力牌](powers.md) |
| `mail(index)`、`parcel_card()` | 寄往下战每战一次，终战只收不寄。`sent` 记录本战寄出的实牌，获胜后写入 `mail_id` 和 `mail_stars`。同一张牌在途中升级或移除，按收件时牌组和升级数核对 | [在途改牌](../game/tests/mail_in_transit_test.gd)、[初始星牌](../game/tests/print_only_test.gd) |
| `aim(index)`、[招式顺序](../game/scripts/foes.gd)、[反制](../game/scripts/enemy_orders.gd) | `view().targets`、`target` 和 `last_attack.actions` 中实际出手的敌人与段数。渡口须全灭，首领只需击败本体。复查反击归属、转阶段、部位、委托计数 | [敌人读招](enemies.md)、[阵容测试](../game/tests/formation_test.gd) |
| [奇遇](../game/scripts/shore_events.gd)、[托运](../game/scripts/drift.gd)、奖励 | 在 `voyage.gd` 对齐候选池、选项费用、禁用条件、结算、日志和读档校验。事件编号只能追加。正费用扣邮贝，负费用扣生命且至少留 1 点。确认后才显示对应回音，取消不得重记日志 | [航程测试](../game/tests/voyage_test.gd)、[奇遇分支](../game/tests/shore_secrets_test.gd)、[跨局测试](../game/tests/progression_test.gd) |
| [画布](../game/scripts/canvas.gd)、[战场](../game/scripts/battle_view.gd)、[卡面](../game/scripts/cards_view.gd) | 固定 1600×900 横屏画布，实机先验 1920×1080 和 2560×1440。逻辑坐标与点击区域共用 `zoom`、`offset`。`paint()` 绘图，`p.hit()` 注册交互。[瞄准](../game/scripts/targeting.gd)和[招式详情](../game/scripts/intel.gd)按目标读数据，`incoming` 仅供测算，不向玩家显示合计失血 | [拖放与触控](../game/tests/interaction_review.gd)、[卡面校样](../game/tests/illustration_review.gd) |
| [守门人画幅](../game/scripts/boss_plates.gd)、[动作](../game/scripts/combat_pose.gd)、[音效](../game/scripts/score.gd) | 换图后同看脚底、目光、出招点、受击点、部位和[转阶段](../game/scripts/ascension.gd)。`score.cue()` 与 `board.feedback()` 使用同一动作和结算前后状态。[乐曲编排](../game/scripts/soundstage.gd)与[听潮室](../game/scripts/listening_room.gd)按守门人编号对应 | [实战校样](../game/tests/studio_review.gd)、[声音验收](soundstage.md) |

## 改稿与画面

写作先读[值夜人写字的规矩](writing.md)。[随船手记](../game/scripts/field_notes.gd)教操作，[奇遇](../game/scripts/shore_events.gd)写眼前能选的事。按事件号和选项顺序对照[前 30 场回音](../game/scripts/shore_echoes_a.gd)和[后 30 场回音](../game/scripts/shore_echoes_b.gd)。先检查首次到访，再读回已选的存档，避免提前透露结果。

[战场景深](../game/scripts/hd_stage.gd)、[角色受光](../game/scripts/actor_light.gd)和[落地投影](../game/scripts/cast_ground.gd)共用舞台光向。换图或改镜头后在[战斗空间校样](../game/tests/diorama_review.gd)复查脚底、群敌站位和瞄准落点，另看低动效。

入场时，[角色关节](../game/scripts/arrivals.gd)将脚步、手腕和道具的位置交给[入场光效](../game/scripts/arrival_light.gd)。演出只用独立随机数，不进存档。用[入场校样](../game/tests/arrival_review.gd)复查四人各四套动作、敌阵错峰、守门人开幕、跳过和复战。

[战斗演出](../game/scripts/battle_fx.gd)用 `tracks()` 交出手掌、武器尖端、实际目标和命中时刻，[武器光效](../game/scripts/weapon_light.gd)沿这些点绘制。`event.reply` 取自战报的 `reflected`，表示反击。检查[动作时序](../game/tests/motion_review.gd)、[实机招式](../game/tests/order_motion_review.gd)和[龙息网格](../game/tests/breath_review.gd)。

## 交付前

按[测试索引](combat-tests.md)先复现被修改的局面，再用[五档航程](../game/tests/trial_campaign.gd)核对新开、读档与晋级。另按[历史记录](level-review.md)复查兼容性。改动角色、章节、稀有度或编号时同步核对存档迁移、图鉴、界面、素材和测试。已发布编号留在原位。正式资源须通过[资产检查](../tools/asset_gate.py)，核对 `docs/review/assets.json` 中的文件指纹和审阅记录。

按[运行与实机验收](technology.md)执行 [tools/build.ps1](../tools/build.ps1)，原生图形复核加 `-WithProofs`。分开登记导出结果、实机操作和平台预览。
