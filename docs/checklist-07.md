# 试航前的清点单 · 0.7

这份表按玩家从进门、上船到回邮局的顺序整理。旧航程的重演只用来找兼容问题。新牌能否打通，以当前规则从第一站走完为准。

| 玩家要做的事 | 验收时亲手或在程序里核对什么 | 复查入口 |
|---|---|---|
| 在电脑上开门 | 有辨识度的图标、可选桌面快捷方式，Windows 解压、浏览器解压后离线启动。打开、退出、再开都能读档 | tools/portable.py、封包启动记录 |
| 挑人、挑海况 | 四个人的界面和战技各异，五档限制相同，逐人通关开下一档。细则只放难度介绍，故事收尾不提前说破 | trial_locks_test、difficulty_ui_review、voice_test |
| 看海图、挑岔路 | 每章从两片海里随机定一片，点「启航」上船。三章各十站，首站避开精英。交锋、精英、奇遇只标类别，随机守门人用自己的徽记。查当前站、远处泊位、键盘预览和旧档，靠岸前不泄露敌阵、招式和奇遇内容 | voyage_test、trial_campaign、mist_archive_review |
| 再见老朋友 | 保留灯鱼，另有四件小事各讲三回。在同一份存档里选不同的做法。改道、走近道、错过一章，回来仍能读到先前做过的事。选择前不报收益，离开、读档不能多领或漏记 | shore_secrets_test、shore_threads_test、shore_priority_test、shore_review、mist_archive_review |
| 踏上战场 | 四人各有四种入场，敌人按体态进入，多人错峰。普通战首击可打断，读档不重演，可选低动效 | arrival_review、keeper_review |
| 看清战场 | 场景有前后景、地面、投影和光向。人和敌人有重心和呼吸，卡面、字、信物保持清晰。横屏优先核对 1920 × 1080 和 2560 × 1440，限制 60 帧 | display_review、desktop_parts_review、impact_light_review |
| 看懂敌招 | 按需看招名、连击和变化，避免重复预报扣血。多敌能相互配合，部位跟随本体，光标能点清。精英有独特招式，首领有进场、音乐和换幕 | enemy_test、formation_test、dragon_break_review、soundstage_test |
| 危招落在牌上 | 看清扣住的是哪张、哪张先烧起来。上锁不能出牌和寄走，集齐邮戳松链。火不越出纸面，牌离手不牵连相同副本。三色截击能洗湿信 | hazard_orders_test、encounter_marks_test、hazard_review、hazard_hand_review、hazard_motion_review |
| 拿牌、选牌 | 手牌居中，最多十张，指到整张抽出，字随纸走。抽入、打出、弃去与补位连贯，支持鼠标、拖回、触屏、键盘 | hand_lift_review、hand_motion_review、interaction_review |
| 读一张牌 | 一图一物一动作，画面符合武器和牌义。稀有度靠边框辨认，术语着色，可就近查阅。能力留在脚下，信物分级，左上角可查 | continuity_review、illustration_review、card_read_review、relic_review |
| 想下一步 | 移除回函、蓄力条和截信。保留三枚邮戳、独立能量和四人的专属资源。查抽牌、回能、下轮收益、出牌顺序、留在手里与寄走的分别。猜费看不到未翻的结果 | print_only_test、courier_pairs_test、harbour_pairs_test、hand_order_test |
| 看见这一击 | 阿翎出剑、钟伯起锚、砚璃挥墨、橘九响铃，动作、目标、着弹声同步。轻震可关，音乐音效可独立控制 | motion_review、score_test、stage_take |
| 拿酬劳、改牌 | 每人常规牌 72 张，含常备 60 张、首胜添 12 张。每人另有奇遇牌 4 张，合计 304 张。常规选牌按稀有度，已解锁的牌第一章就能遇见。精英至少一张史诗或以上，守门人至少一张传说。升级可对照，移除确认能退回，首胜解锁下趟再进候选 | print_review、progression_test、integration_test |
| 听守门人讲完 | 每位守门人有六件镇海信物，随机亮三件、当场收一件。查插画、来历、品级和效果。初胜待领与重新读档时能细看同一批，和下趟才入普通池的首胜信物分开 | keeper_gifts_test、keeper_stage_review、rarity_pool_test |
| 翻图鉴 | 信物 190 件，含四人通用 36、各人专用 24、首胜共用 18、镇海 108、奇遇 4。奇遇信物只装订确实收到的几件，末页序号和总数随之变化。守门人初胜才收录招式，普通和精英仍能查阅 | relic_review、mist_archive_review、manual_review |
| 中途离开 | 精确续玩、手动存读和快速存读各自独立。从邮局重打本战还原进场状态，保留牌序、首领、装备和路程，不重复领奖 | battle_restart_test、save_slots_test、save_desk_review、浏览器重载 |
| 抵达终点 | 逐人逐档走完全程，复查非战斗路线、委托、首领换幕、结案和过场。能继续投递时，查清上一章带来的牌、信物与寄件。未读的回信不提前写出信题。另用相同种子对比盲打、读招和规划 | trial_campaign、balance.md、status.md |

## 交给朋友试玩时再记

- 真人从选人到收信花了多少时间，中途翻过几次手册，哪几句仍看不懂。自动运行耗时不代替这一项。
- 第一次觉得「刚才应该留那一张」发生在哪一战。记下角色、海图、敌人、当时的手牌与顺序。
- 卡住时，先记下玩家试了什么。关卡太硬、招式没讲清、按钮点不到，要分别查。
- 本机运行、压缩包启动、GitHub 下载和 Toy 平台验收分开记录。
