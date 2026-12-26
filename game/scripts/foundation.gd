extends RefCounted
## Persistent content and presentation rules for 鲸落邮局.
## Released IDs are append-only. Adding a chapter or a rarity needs a save
## migration and directed route tests. New art must pass the studio proofs.
const CHAPTERS=3
const STATIONS=8
const HAND_LIMIT=10
const BASE_ENERGY=3
const TIDE_LIMIT=3
const REPLY_COST=2
const SUITS=["刃","潮","星"]
const RARITIES=["初始","普通","稀有","史诗","传说"]
const HEROES=["阿翎","钟伯","砚璃","橘九"]
const MATERIALS=["朱漆锻钢","旧铜与船木","半透明琉璃","铃铛与绣布"]
const ACCENTS=[Color("f88560"),Color("77d6cf"),Color("ceb0ff"),Color("ffc15a")]
const BASE_SET=52
const FIRST_CLEAR_PAIRS=6
const BONUS_END=BASE_SET+2*FIRST_CLEAR_PAIRS
const COLLECTION_SIZE=BONUS_END+8
const STARTING_POOL=COLLECTION_SIZE-2*FIRST_CLEAR_PAIRS
const COMMON_RELICS=60
const RELICS=78
const ATLAS_CAP=6
const ART_REFERENCE=["heroes","monsters","rivals","wardens"]
const KEEPER_ORDER=[11,100,101,12,102,103,13,104,105,14,106,107,15,108,109,16,110,111]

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
