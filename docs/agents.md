# 让多位策划和开发者一起工作

在 Codex 打开仓库根目录，说明要用几个子代理、目标是什么、各自负责哪些文件。主对话负责检查近况、协调共用文件和验收实际画面。查看每位成员的进度时，重点看已交付的画面、可复现的选择和失败记录。

## 可以直接发给主对话

> 请按 AGENTS.md 启动三位子代理并行打磨《鲸落邮局》。你负责整合，先说明共享状态字段，检查当前分支和已有改动。第一位是战斗策划，读取关卡手记，挑一场太轻松和一场几乎没余地的战斗，用同一手牌检验最小改动，负责招式或数值。第二位是界面设计师，检查横屏、手机、十张手牌、悬停与触屏。第三位是熟悉整个航程的关卡测试员，负责从选海图到结案，保存首领前的原始状态，用明确出牌次序做对照。请定期检查人手和产出，发现冲突先协调。整合后用正式美术和真实存档复验，给我改前、改后的例子和仍需真人试玩之处。

一轮中先分清谁维护规则、谁读取状态、谁写独立预期。每人只改约定范围。成员用完并行名额时，完成工作的成员先交接，下一位再接手。仓库不会自行启动代理。

## 可复用的分工

| 负责人 | 负责的内容 | 交付时附上 |
| --- | --- | --- |
| 战斗策划 | [战斗结算](../game/scripts/fight.gd)、[敌招](../game/scripts/enemy_orders.gd)、[部位和阵型](../game/scripts/formation.gd) | 正常打法、合理反制、故意失误的同档数字 |
| 角色与数值 | [牌库](../game/scripts/mail_cards.gd)、[剑与铃](../game/scripts/courier_prints.gd)、[船与梦](../game/scripts/harbour_prints.gd)、[能力](../game/scripts/power_set.gd)、[战技](../game/scripts/post_arts.gd)、[信物](../game/scripts/reliquary.gd) | 取得条件、费用、升级和两种交互，旧存档可继续 |
| 剧情策划 | [信件与结案](../game/scripts/tide_archive.gd)、[奇遇](../game/scripts/shore_events.gd)、[编剧笔记](story.md) | 线索出现时机、代价和后文回响，玩家手册单列无剧透版 |
| 画面与动作 | [首领坐标](../game/scripts/boss_plates.gd)、[登场](../game/scripts/arrivals.gd)、[首领序幕](../game/scripts/stagecraft.gd)、[动作](../game/scripts/battle_fx.gd) | 同一角色从待机到命中的实拍，含受损和第二幕 |
| 界面与无障碍 | [战斗桌面](../game/scripts/battle_view.gd)、[输入](../game/scripts/main.gd)、[中文排版](typography.md) | 窄屏、点按、拖回、快捷键、读档后的状态 |
| 音乐与音效 | [播放调度](../game/scripts/score.gd)、[两幕编排](../game/scripts/soundstage.gd) | 原曲与复用清单、静音和音量分轨、循环接缝与实听结果 |
| 关卡测试员 | [五档回放](../game/tests/trial_campaign.gd)、[同档对照](balance.md)、[手牌与跨轮收益](../game/tests/hand_order_test.gd)、[旧航程](../game/tests/level_review.gd) | 种子、航图、手牌、顺序、结果及失败点 |
| 主代理 | 共享入口、构建和审阅 | 修改范围、可运行包、复验结果、已知局限 |

## 一次可操作的交接

橘九在天海龙前有 4 点能量，原来的外环却写死为三段。规则组在结算后给出本轮峰值，界面组按峰值画格，消费留空格，退款补回，换轮重置。测试员在 K 线第三章末战复验正常用牌、取消、回能、空能量和继续游戏，还检查每段弧的颜色。见[能量环实拍测试](../game/tests/energy_review.gd)。

给成员反馈时写到具体动作。比如「鼠标移到青面具，按回车，箭头、提示和实际扣血要指向同一件东西」。这句比「再打磨一下」更方便验收。
