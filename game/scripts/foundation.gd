extends RefCounted
## Persistent content and presentation rules for 鲸落邮局.
## Released IDs are append-only. Adding a chapter or a rarity needs a save
## migration and directed route tests. New art must pass the studio proofs.
# Shared PC, tablet and phone frame. Letterbox narrow desktop windows.
# When a touch host cannot rotate, rotate the Control and its input together.
const TABLE=Vector2(1600,900)
## Three charted seas, then the submerged office at the highest tide.
const CHAPTERS=3
const FINAL_CHAPTER=4
const STATIONS=10
const HAND_LIMIT=10
const BASE_ENERGY=3
const SUITS=["刃","潮","星"]
const RARITIES=["初始","普通","稀有","史诗","传说"]
const HEROES=["阿翎","钟伯","砚璃","橘九"]

## 文风和知情边界见 docs/writing.md 与 tests/voice_test.gd。
## 剧情保留值夜人的口吻。操作用按钮原名，效果写清触发时机、对象、数值、次数和时限。
## 海图只露图标。靠岸后说明每项选择的代价和即时收益，结算报实得数。后续剧情和未得物件的名字留到揭晓。
## 四人共用海况及说明。只分别记通关进度。
const LETTER_MARKS=["归岸","放海","守灯"]
const KEEPSAKE="信物"
const CORRESPONDENCE="回信"
const TRIAL_HEADING="难度介绍"
const TRIAL_NAMES=["旧航程","平潮","暗涌","叠浪","狂澜","覆海"]
const MATERIALS=["朱漆锻钢","旧铜与船木","半透明琉璃","铃铛与绣布"]
const ACCENTS=[Color("f88560"),Color("77d6cf"),Color("ceb0ff"),Color("ffc15a")]
const BASE_SET=52
const FIRST_CLEAR_PAIRS=6
const BONUS_END=BASE_SET+2*FIRST_CLEAR_PAIRS
const COLLECTION_SIZE=BONUS_END+8
const STARTING_POOL=COLLECTION_SIZE-2*FIRST_CLEAR_PAIRS
const COMMON_RELICS=60
const ORDINARY_POOL_END=78
## 老存档与图集的编号上限，含 36 个退役位置。展示和掉落使用实际目录。
const RELICS=190
const VISIBLE_RELICS=154
const ATLAS_CAP=6
const ART_REFERENCE=["heroes","monsters","rivals","wardens"]
const KEEPER_ORDER=[11,100,101,12,102,103,13,104,105,14,106,107,15,108,109,16,110,111]

static func gutter(p)->float:
	return clampf(p.offset.x/maxf(.01,p.zoom),0.,430.)

static func award_sea(index:int)->int:
	if index<BASE_SET or index>=BONUS_END:return -1
	return floori((index-BASE_SET)*.5)

static func page(hero:int,index:int)->String:
	return "tale%d%d"%[hero,floori(index/16.)]

static func selection_color(level:float)->Color:
	# Inlaid gilt only. Keep shadow tones and material grain when locked on.
	return Color(2.13,1.72,1.18,.36*level)

static func selection_radius(width:float,level:float)->float:
	return clampf(width*.007,1.45,2.65)*(.67+.33*level)
