extends RefCounted
## The six slots in a row are stable save and illustration IDs.
## A gift listens to an existing event. It never plays a card, adds a stamp,
## restarts the turn or calls the other listeners directly.
const BASE=78
const LIMIT=186
const KEEPERS=[11,12,13,14,15,16,100,101,102,103,104,105,106,107,108,109,110,111]
# 首胜纪念从普通袋取，战后亲手相赠的六件才属镇海。
const GRADE=5
const ITEMS=[
	# 11 · 铜钟蟹神
	["蟹钳扳手","每轮首次击破敌盾时抽1张牌，下次牌击加5伤。","两只钳口一高一低，正合渡船上那颗歪螺帽。"],
	["钟腹铆钉","每轮首张至少2费的牌结算后，你有护盾就得7点截击，否则得9点护盾。","修钟人叫徒弟敲三下。听到第四声，螃蟹在里面敲回来。"],
	["砸冰锤","打出刃牌后，若目标还有盾，削去至多12点护盾。以此破盾再抽1张牌。每轮一次。","锤柄上的红绳，原是冬天缝在孩子两只棉手套之间的那一根。"],
	["破浪铜锣","每轮首次集出潮邮时，对当前目标造成等同你护盾值的穿盾伤害，最多12点。","过河的牛怕水。老船工在锣背抹了点盐，它就跟着走了。"],
	["锁潮链","敌人行动后若你还有护盾，全部保留到下轮。每战一次。","涨潮要松两扣，退潮紧一扣。第三扣给拴狗的孩子留着。"],
	["报港铃","开战获得8点护盾。收到寄牌再抽2张牌，只收到回执则改得6点截击。","沿岸六座栈桥，各有各的响法。这一只落水也能听见。"],
	# 12 · 金翼鸟王
	["金翼梳","连续三张牌首尾同色、中间异色，得6点护盾，下轮多抽1张牌。每轮一次。","梳掉一地金粉。笼底的小雀跺了两脚，留下一串足印。"],
	["燕尾风筝","本轮出过牌，且敌人行动后恰好剩1枚邮戳，下轮多抽1张牌。","放到最高处时，线头传来两下轻扯。岸对面也有人放。"],
	["封蜡羽管","寄牌时，若已有与该牌同色的邮戳，回复1点能量。否则得5点护盾和5点截击。","拆开的信口有两个小窝。送信的鸟爱叼着管子打盹。"],
	["天青缎带","本轮打出刃牌后紧接潮牌，下次牌击多造成8点伤害。每轮一次。","裁缝把它裁成两截。一截扎头发，一截标出回港的风向。"],
	["鸟足信筒","星牌打出后手里没有刃牌，抽1张牌并得3点护盾。每轮一次。","信筒做得太小，家里只好把平安两个字拆开寄。"],
	["绕梁风车","本轮尚未使用战技时触发三色截击，回复1点能量并得8点截击。每战一次。","屋里没有风的日子，三个孩子轮番往叶片上吹气。"],
	# 13 · 戏偶女王
	["提线木架","每轮前两张牌同色时，每剩一枚邮戳获得4点护盾。没有余戳则得6点截击。","四根线各绕一指。小指得空，正好勾住台沿的茶杯。"],
	["彩面团扇","使用战技后，若当前目标有盾，使敌人陷入破绽1轮。否则下次牌击多造成4点伤害。","扇面一朵牡丹，花开得正好。背面记着一斤葱、半斤面。"],
	["胭脂匣","打出非零费刃牌后若能量归零，回复4点生命，下轮多抽1张牌。每战一次。","跑龙套的小姑娘第一次登台，鼻头也抹了一团红。"],
	["掌中戏偶","每轮第2张牌若比首张费用低，下次牌击多打1段。","木偶两脚都穿左鞋，扮醉汉一演一个准。"],
	["云肩","每轮首次打齐三种花色时，你有盾则下轮得8点护盾，无盾则立刻得4点护盾。","后台的姑娘把线头藏到云底下，台下仰头也瞧不见。"],
	["影戏灯","本轮出牌前使用战技，本轮每段牌击多造成2点伤害。每战一次。","灯挪近一寸，墙上那只鸟便从窗棂飞到了房梁。"],
	# 14 · 钟表巨人
	["黄铜发条","第2轮开始时，每枚余戳让下次牌击加6伤。没有余戳则抽2张牌。","上得太紧，钟匠留在桌上的粥还没凉，晌午已经敲过了。"],
	["短摆锤","本轮只打出2张牌且牌费合计2点，下轮多1点能量。","老学徒拿它量船舱，来回晃两下，正是从床铺到灶台。"],
	["双针表盘","每轮打完第2张牌若还剩2点能量，得6点截击。","长针管开船，短针管开饭。两针重合，船家就把饭带上。"],
	["报更木鱼","奇数轮以潮牌起手得7点护盾，偶数轮以刃牌起手抽1张牌并得3点截击。","守夜人用木槌敲更。巷口卖馄饨的照着声儿下锅。"],
	["缺齿轮","每轮第3张牌若未集齐一组邮戳，本轮之后的每段牌击多造成3点伤害。","那颗掉下来的齿做成了戒指，戴在老钟匠手上。"],
	["钥匙坯","每轮打出首张非零费牌后，若剩2枚邮戳，抽1张牌。第2轮改抽2张。","试了三十把锁，最后拧开了钟楼顶上那扇小窗。"],
	# 15 · 星骨鲸
	["鲸须篦","每轮打出首张星牌后，若本轮已集过戳，回复1点能量。","梳齿里卡着三颗盐花，碰一碰，细得像雪。"],
	["牙雕小舟","出牌后若手里恰好剩2张牌，将手牌补到5张。每战一次。","小舟下水，载着两只小蟹兜了半天。上岸时多了三只。"],
	["星砂漏斗","每轮首次集出星邮时，对目标造成3点穿盾伤害。每剩1点能量多3点，合计最多12点。","船尾破了个洞，撒下的细砂一路亮到家门口。"],
	["磷火渔灯","首轮用战技后，已集过戳则得9点截击，否则下轮多抽2张牌。","提灯的渔娘用蓝火点了半天，船上谁也没抽成烟。"],
	["肋骨弓","本轮打出星牌后紧接刃牌，对目标造成6点穿盾伤害。每轮一次。","鲸肋太长，两个孩子各抱一头，合力射出一支芦苇箭。"],
	["月牙骨笛","开战时若手牌有三种花色，获得9点截击。否则抽2张牌。","骨笛少了一音。吹到那儿，鲸会从船底下应一声。"],
	# 16 · 天海龙
	["龙须结","每轮前两张牌异色，且至少一张费用不低于2，获得8点截击。","双股须子越湿越紧，拆船那天只好把两块舷板一起卖。"],
	["青瓷雨盏","每轮首张潮牌打完，手里还有潮牌就得5点护盾、5点截击。","老茶客专挑漏雨的桌坐。盏里添了三回水，茶还没淡。"],
	["云纹鳞甲","出牌后若你至少有12点护盾，抽1张牌，本轮剩盾保留至下轮。每战一次。","甲片里衬着一层旧褥面，贴着脖颈的地方绣了朵云。"],
	["分水叉","每轮首次打出至少2费的牌后，对当前目标造成穿盾伤害。有盾目标受12点，无盾目标受7点。","双刃戟头被打成了鱼叉，叉背还刻着水师的番号。"],
	["云托龙珠","本轮连续三张牌相邻都不同色，回复1点能量并获得8点截击。每战一次。","顺着云纹往上一摸，指尖沾了一点云里的凉气。"],
	["避雷铜伞","开战或换幕的首轮，首次集戳时若主敌连击，得10点截击。否则使敌人虚弱1轮。","伞骨引开了雷，伞下两只炸毛的猫还抱在一起。"],
	# 100 · 沉金饕钟
	["饕纹鼎","出牌后，本轮至少命中3次（含战技）且有余能，得8点护盾。每轮一次。","三只鼎足一只短，灶房师傅拿铜板垫了十来年。"],
	["金舌","本战首次击破敌盾，下轮多1点能量并多抽1张牌。","饕钟的舌头掉进鱼摊。讨价还价的人一早上没停过。"],
	["倒扣酒盅","首轮敌人行动后，每张剩余手牌使你下轮获得3点护盾，最多12点。","船主把酒盅倒扣在桌上。再翻过来，底下藏着一对小虾。"],
	["铸钟模","本轮以至少2费的牌起手，之后本战每段牌击多造成1点伤害。每战一次。","钟模裂了道缝，补缝的铁水凝成了一条长尾鱼。"],
	["吞金兽环","使用战技后，若本轮已命中至少2次，使敌人陷入破绽1轮。","门环有半个拳头大。报喜的孩子踮起脚，拿竹竿敲响了它。"],
	["钱串","获胜时，最后一轮每花1点牌费多得3枚邮贝，最多12枚。","老汉每花一枚钱就挪一个结，摸着绳头也能给孙女算账。"],
	# 101 · 缄海夜叉
	["海螺面罩","开战时若主敌连击，获得12点护盾。否则获得7点截击。","小夜叉捂住面罩，打了个喷嚏。隔岸的船以为要开航了。"],
	["珊瑚戟","出牌后，若本轮已命中至少2次且你有护盾，下次牌击多造成8点伤害。每轮一次。","班头让新兵把戟竖直，珊瑚枝上歇着一窝小鱼。"],
	["石敢当","本轮未用战技，且敌人行动后至少剩5点护盾，下轮多1点能量。","立碑那天浪急。泥瓦匠坐在碑边吃完一碗面，脚背还是干的。"],
	["缄口锁","每战首次寄出手牌后，获得10点截击。","娘把家书锁了三重，钥匙就夹在信封里。"],
	["潮音贝","每轮打出首张牌后，若你有护盾且本轮还未命中敌人，抽1张牌。","贝壳贴到左耳是浪声，贴到右耳是卖糖人的梆子。"],
	["镇浪铜牌","同一轮打出第2张潮牌时，使敌人虚弱2轮。每战一次。","铜牌背面叫潮水磨掉三点水。镇浪成了镇良，渡口的阿良从此绕着走。"],
	# 102 · 曜羽风君
	["日轮冠","首轮首张牌为刃则本轮每段牌击加2伤，为潮则得7点护盾，为星则抽1张牌。","王冠太宽，幼鸟得把脑袋歪向一边，才看得见脚下的路。"],
	["流苏箭","本轮命中至少2次后首次集戳，下轮开始时对当前目标造成7点穿盾伤害。","流苏一直拖到箭尾，练箭的小徒弟很远就能找回它。"],
	["巡天望筒","第2轮开始时，若上轮失过血，抽2张牌。否则下次牌击加7伤。","望筒对准云隙，能瞧见山头上晾着的十几床花被。"],
	["日晷","第1、第3轮，若首张牌花1点能量且打完手里没零费牌，得7点截击。","日影爬到那条刻痕，菜市里最便宜的鱼就卖光了。"],
	["羽骨扇","本轮至少打出3张牌且首尾异色，敌人行动后对当前目标造成6点穿盾伤害。","扇面是白的。卖扇人摇了一下，一排雁影从扇骨上掠过。"],
	["风帆针","打过至少两色牌再用战技，若还有余能，抽1张牌并得4点护盾。","蓝线穿过针眼，另一端一直飞到帆顶。水手只得爬上去收线。"],
	# 103 · 剪云鸢后
	["双环绞剪","每轮首次连出两张同色牌时，削去目标最多10点护盾。目标无盾则造成4点伤害。","剪子有两个指环。姐姐管开，妹妹管合，合剪了一床窗花。"],
	["竹骨纸鸢","每轮前两张牌若同色且合计至多2费，下轮多1点能量。","竹骨扎得极轻，孩子一松手，它把地上一片落叶也带走了。"],
	["彩绸卷","每轮第3张牌若和前两张同色，抽2张牌。","一卷绸子分三次染，展开时，河上铺了一道晚霞。"],
	["裁衣粉饼","每轮首张牌打完，若手中还留着同色牌，得5点护盾，下次牌击加3伤。","袖口蹭了一道白印，缝衣的婆婆拿它量出小孙子又长了半寸。"],
	["竹线轴","本轮连出两张同色牌后，紧接一张异色牌，回复1点能量并得5点护盾。每战一次。","竹轴一滚，一只橘猫追了半条巷子。老裁缝沿着线找回来。"],
	["剪云花样","敌人行动后若剩2枚同色邮戳，下轮多1点能量、多抽1张牌并获得5点护盾。","两朵云重在一起才看得清，底下还有一只翻肚皮的小狗。"],
	# 104 · 双生傩母
	["并蒂面","本轮第3张牌与首张同色，得5点护盾。异色则下次牌击加4伤。","小面具背后有一大一小两排牙印。姐姐说妹妹从小就爱抢戏。"],
	["鸳鸯碟","出牌后，若手里的刃牌与潮牌各剩1张，抽1张牌并得4点截击。每轮一次。","大碟盛饺子，小碟装醋。蘸得只剩最后一滴醋，两只鸳鸯隔着它对望。"],
	["合欢镜","每轮首次使用战技时，若有两枚异色邮戳，回复1点能量。","两面镜子合起来，夹着一根比头发还细的红线。"],
	["泥娃娃","出牌后若只剩1张手牌，回复4点生命并抽2张牌。每战一次。","泥娃娃捧着一朵莲花。花心里藏了半枚瓜子，是小妹分给她的。"],
	["双鱼佩","每轮首次集戳时，奇数轮集出刃邮或偶数轮触发三色截击，获得9点截击。","买玉的人把两尾鱼拆开，揣进左右衣袋。走起路来还是碰头。"],
	["对花绣鞋","本轮打出的刃牌与潮牌一样多，且各至少1张，下轮获得7点护盾并多抽1张牌。","左鞋底薄了一层。扮小旦的总在门槛前拿这只脚磨来磨去，等人掀帘。"],
	# 105 · 哭月绣娘
	["顶针","用战技后，若本轮还没出过潮牌，得5点护盾。","顶针在手指上空转半圈，绣娘笑说又该给自己添顿夜宵了。"],
	["月白绣绷","打出下轮会收回的牌，或打出手中最后一张牌，获得7点截击。每轮一次。","圆绷挨着窗棂挂了一夜，晨起多了一圈银边。"],
	["缠花梭","每轮首次潮牌后接星牌，本轮若还没集戳则抽1张牌，否则得6点护盾。","绣梭打花结有一手。打鱼人拿它补网，补出几朵水仙。"],
	["荷包","获胜时若本战寄过牌，多得8邮贝并回复2点生命。","小荷包里叠了一张退回的邮单。边角有一枚铜钱压过的圆印。"],
	["裁布刀","出牌后，若手牌恰有两种花色，下次牌击多造成8点伤害。每轮一次。","刀身只开一边刃。外婆把钝的那边磨成了尺。"],
	["泪珠坠","敌人行动后若手里还有星牌且本轮失过血，下轮开始时对当前目标造成8点穿盾伤害。","蓝珠子咸得很。织坊的小徒弟偷偷舔过。"],
	# 106 · 漏尽斗枢
	["量米斗","每轮累计牌费首次恰好达到3点时，打过零费牌则下次牌击加6伤，否则得6点护盾。","米斗口沿多钉了半圈木片。遇到抱孩子的，掌柜总把米盛到那儿。"],
	["漏壶","敌人行动后若恰好剩1点能量，且手中有至少2费的牌，下轮多1点能量并多抽2张牌。","水珠一颗一颗落下。舀到第七勺，院里的鸡就该起了。"],
	["砂砾秤","以2费牌起手，打完后若你没有护盾，使敌人虚弱2轮并获得6点截击。每战一次。","秤盘薄得透光。小徒弟打个喷嚏，三天的工夫便少了半钱。"],
	["琥珀沙漏","敌人行动后若有余能且本轮失过血，补回本轮所失生命，最多10点。下轮多1点能量。每战一次。","一粒砂裹住了只小蚊子。壶里的黄昏轮到它便慢了。"],
	["刻漏箭","本轮出过牌且张数等于牌费总和，下轮对当前目标造成穿盾伤害，每张2点，最多8点。","管事把水位刻在箭杆上，水手在另一面偷偷记下了酒量。"],
	["水车轮","每轮首次集戳，已花牌费为奇数则抽1张牌，偶数则得5点护盾。","车轮半夜还吱呀作响。河边那间豆腐坊每天先亮灯。"],
	# 107 · 逆时判官
	["朱砂砚","每轮首次用刃牌集齐一组邮戳时，对当前目标造成7点穿盾伤害。","先生批到最后一卷，才看见砚台里一只小蟹也红了爪。"],
	["回文印","本轮第4张牌与首张同色时，得6点截击并抽1张牌。","印泥盖得深了，纸背也读得出那句一路平安。"],
	["判签筒","每轮首次集戳后若恰好剩1点能量，回复1点能量。","一筒签上都写着明日再来。跑堂的只得给客人支起铺板。"],
	["案头木槌","能量为零时使用战技，对当前目标造成9点穿盾伤害。","木槌一响，屋檐上排着打盹的鸽子全飞了。"],
	["无字卷宗","本轮出过牌，敌人行动后没有余戳和剩余能量，下轮多抽1张牌并得4点护盾。","案卷用清水写成。刚从井里打上来，还滴着昨夜的雨。"],
	["铜兽书镇","每轮首次打出至少2费的牌后能量归零时，获得5点截击，下轮对目标造成5点穿盾伤害。","铜兽背上那道沟，刚好给放下笔的人搁一根手指。"],
	# 108 · 蚀日舟冢
	["断桅","每轮首张牌若至少2费，打出后对当前目标造成伤害。目标有盾时为10点，否则为5点。","折断的桅杆削成了两支桨。一个船上的人各划一边。"],
	["缆桩","每轮首次用非零费牌留下两枚异色戳，得7点截击。","栈桥翻修了三次，靠岸的人还爱把绳子往这个旧桩上绕。"],
	["沉日船锚","本战首次单轮花费至少3点牌费时，对目标造成穿盾伤害。每张手牌4点，最少8点，最多20点。","起锚时带上一扇旧窗。窗台上还长着一盆葱。"],
	["焦木船舵","使用战技后，若当前目标有盾，获得9点截击。若目标无盾，对它造成9点穿盾伤害。","舵上有块焦黑的掌印。夜里摸准它，船头就能转回航道。"],
	["裂纹舷窗","每轮首次集出刃邮，手里有刃牌则下次牌击多打1段，否则下轮多抽1张牌。","透过裂缝看出去，天上挂着两轮落日，船影倒只有一个。"],
	["日蚀航灯","每轮以星牌起手，得6点截击。打完手里没有星牌，再抽1张牌。","太阳暗下去那会儿，旁边卖虾的把小秤也挪到灯下来。"],
	# 109 · 引梦沉星
	["浮梦枕","出星牌后手中还有潮牌，下轮多抽1张牌。若有留到轮末生效的牌，下轮再得3点护盾。每轮一次。","睡醒后，枕头漂在房梁上。昨夜的梦又下雨了。"],
	["引路星盘","每战首次用星牌触发三色截击时，抽2张牌并回复1点能量。","星盘转了一夜，天亮时，铜针指着摇篮里的孩子。"],
	["睡莲灯","每轮首次在战技后打出潮牌，得5点护盾。若手里还有星牌，另抽1张牌。","花瓣一碰就合拢。守灯人掰开一条缝，好让蛾子飞出去。"],
	["摇篮","敌人行动后若手牌至少有两种花色，下轮多抽1张牌。若有轮末生效的牌，改为多1点能量。","娘出海那年把摇篮吊上船梁。浪小了，爹还得伸手推两下。"],
	["夜航面具","使用战技后若手中至少有4张牌，本轮之后每段牌击多造成2点伤害。每战一次。","面具眼角缀着星子。巡夜的隔着窗子冲椅背点了三回头。"],
	["折纸梦舟","每战打出首张星牌后，得7点截击。若已有下轮要收回的牌，再回复1点能量并抽1张牌。","用旧课本折的船，翻开船底还有一道没算完的题。"],
	# 110 · 缚雪应龙
	["霜羽披风","每战首次打齐三色，若有盾使敌人虚弱2轮，否则得8点护盾。","缝最后一排霜羽时，师傅往衣领里塞了块烘热的石头。"],
	["冰钩","每轮打出首张牌后，若当前目标有盾，抽1张牌并使敌人陷入破绽1轮。","冰面下钩出一串钥匙。钥匙的主人还在对岸凿冰。"],
	["雪铃项圈","每轮前3张牌若相邻两张都不同色，且没有零费牌，获得7点截击。","领队的雪犬不肯出门，直到听见自己的小铃铛被系回去。"],
	["冻云靴","本轮前两张牌异色且用过战技，抽1张牌，下次牌击加6伤。两项先后不限，每轮一次。","两只靴底都结了冰。送信人坐在坡顶，哧溜一下到了山脚。"],
	["冰纹酒壶","每战首次用潮牌集齐一组邮戳时，回复5点生命。生命已满则改得11点截击。","客人要一壶温酒。掌柜把冰壶抱在怀里讲了半个时辰的故事。"],
	["雪松火把","每轮首次连出两张刃牌时，敌人已有破绽则对目标造成8点穿盾伤害，否则使敌人陷入破绽1轮。","松脂滴在雪上，留下几个暗黄的小点。孩子照着点儿跳房子。"],
	# 111 · 烛海龙皇
	["烛泪台","每轮首次集戳后，你无盾则获得6点护盾，已有盾则下轮对目标造成6点穿盾伤害。","红蜡滴了一宿，凝成一条小路。小满拿指头走了一趟，正好到家。"],
	["焰纹宝扇","每轮首次在战技后打出本轮第2种花色时，对目标造成6点穿盾伤害并获得3点护盾。","扇子正面绣火，背面写着烤鱼要翻几次身。"],
	["灯芯剪","本战首次用1费牌留下两枚同色戳，回复1点能量并得11点截击。","灯匠剪了一整条街的灯芯，回家才想起门前那盏。"],
	["赤铜香炉","本轮依次打出刃、潮、星牌，可隔其他牌。使敌人虚弱1轮并抽1张牌。每轮一次。","青烟在炉盖上打了个卷。学徒踮起脚，给炉肚上的鹤添了朵云。"],
	["火漆冠","本轮打完第3张牌还未用战技，三张同色则本战每段牌击加2伤，否则得7点截击。每战一次。","一圈红蜡叫烛火烤软了。拿信封轻轻一按，纸上多了几簇小火苗。"],
	["长明灯笼","每轮首次在星牌后紧接至少2费的牌，抽1张牌，并获得该牌费用两倍的截击。","守灯人把灯芯分给路过的船。天亮时，海上还排着一溜小灯。"],
]

static func valid(id)->bool:
	return id is int and id>=BASE and id<LIMIT

static func pool(boss:int)->Array:
	var i=KEEPERS.find(boss)
	if i<0:return []
	var start=BASE+6*i
	return range(start,start+6)

static func owner(id:int)->int:
	return KEEPERS[floori(float(id-BASE)/6)] if valid(id) else -1

static func rank(id:int)->int:
	if not valid(id):return 0
	return GRADE

static func item(id:int)->Dictionary:
	if not valid(id):return {}
	var row=ITEMS[id-BASE]
	return {"name":row[0],"text":row[1],"lore":row[2]}

# Claim only when the full condition is met. Reliquary clears extra_turn
# at the start of a round. Both ledgers already survive saves.
static func _take(s:Dictionary,id:int,battle:bool=false)->bool:
	var marks=s.extra_once if battle else s.extra_turn
	if id in marks:return false
	marks.append(id)
	return true

static func _armor(s:Dictionary)->int:
	return s.foe_block if s.target==0 else s.sides[s.target-1].block

static func _has_suit(f,suit:int)->bool:
	for id in f.s.hand:
		if f.book.card(id).suit==suit:return true
	return false

static func _has_cost(f,cost:int)->bool:
	for id in f.s.hand:
		if f.book.card(id).cost==cost:return true
	return false

static func _all_suits(f)->bool:
	return _has_suit(f,0) and _has_suit(f,1) and _has_suit(f,2)

static func _one_each(f)->bool:
	var counts=[0,0,0]
	for id in f.s.hand:counts[f.book.card(id).suit]+=1
	return counts[0]==1 and counts[1]==1

static func _suit_count(f)->int:
	return int(_has_suit(f,0))+int(_has_suit(f,1))+int(_has_suit(f,2))

static func _heavy(f)->bool:
	for id in f.s.hand:
		if f.book.card(id).cost>=2:return true
	return false

static func _can_wait(f)->bool:
	for id in f.s.hand:
		for fx in f.book.card(id).fx:
			if fx[2]=="left":return true
	return false

static func _frost_step(f):
	var s=f.s
	if s.played_colors.size()>=2 and s.played_colors[0]!=s.played_colors[1] and _take(s,177):
		f._draw(1)
		s.next+=6

static func _before(colors:Array,a:int,b:int)->bool:
	var first=colors.find(a)
	return first>=0 and colors.find(b,first+1)>=0

static func begin(f):
	var s=f.s
	for id in s.relics:
		if id<BASE:continue
		if s.outcome!="":return
		match id:
			83:
				if s.turn==1:
					f._shield(8)
					if not s.delivered.is_empty():f._draw(2)
					elif s.receipt:s.cut+=6
			96:
				if s.turn==2:
					if s.stamps.is_empty():f._draw(2)
					else:s.next+=6*s.stamps.size()
			107:
				if s.turn==1:
					if _all_suits(f):s.cut+=9
					else:f._draw(2)
			120:
				if s.turn==1:
					if s.plan[1]>1:f._shield(12)
					else:s.cut+=7
			128:
				if s.turn==2:
					if s.hurt:f._draw(2)
					else:s.next+=7

static func broken_guard(f):
	var s=f.s
	for id in s.relics:
		if id<BASE:continue
		if s.outcome!="":return
		match id:
			78:
				if _take(s,id):
					s.next+=5
					f._draw(1)
			115:
				if _take(s,id,true):
					s.future+=1
					s.extra+=1

static func played(f,card:Dictionary,color:int,prior:Dictionary):
	var s=f.s
	var colors=s.played_colors
	var previous=colors[-2] if colors.size()>=2 else -1
	for id in s.relics:
		if id<BASE:continue
		if s.outcome!="":return
		match id:
			79:
				if card.cost>=2 and _take(s,id):
					if s.block>0:s.cut+=7
					else:f._shield(9)
			80:
				if color==0 and _armor(s)>0 and _take(s,id):
					f._damage(mini(12,_armor(s)))
					if _armor(s)==0:f._draw(1)
			84:
				if s.played>=3 and colors[-3]==color and previous!=color and _take(s,id):
					f._shield(6)
					s.extra+=1
			87:
				if color==1 and previous==0 and _take(s,id):
					s.next+=8
			88:
				if color==2 and not _has_suit(f,0) and _take(s,id):
					f._draw(1)
					f._shield(3)
			90:
				if s.played==2 and previous==color:
					if s.stamps.is_empty():s.cut+=6
					else:f._shield(s.stamps.size()*4)
			92:
				if color==0 and card.cost>0 and s.energy==0 and _take(s,id,true):
					f._heal(4)
					s.extra+=1
			93:
				if s.played==2 and 2*card.cost<s.paid_sum:
					s.repeat+=1
			94:
				if s.seen.size()==3 and _take(s,id):
					if s.block>0:s.slow+=8
					else:f._shield(4)
			98:
				if s.played==2 and s.energy==2:
					s.cut+=6
			99:
				if s.played==1:
					if s.turn%2==1 and color==1:f._shield(7)
					elif s.turn%2==0 and color==0:
						f._draw(1)
						s.cut+=3
			100:
				if s.played==3 and s.combos==prior.combos:
					s.temp+=3
			101:
				if s.played-s.free==1 and card.cost>0 and s.stamps.size()==2:
					f._draw(2 if s.turn==2 else 1)
			102:
				if color==2 and s.suits[2]==1 and s.combos>0:
					s.energy+=1
			103:
				if s.hand.size()==2 and _take(s,id,true):
					f._draw(3)
			106:
				if color==0 and previous==2 and _take(s,id):
					f._damage(6,true)
			108:
				if s.played==2 and previous!=color and s.heavy_count>0:
					s.cut+=8
			109:
				if color==1 and s.suits[1]==1 and _has_suit(f,1):
					f._shield(5)
					s.cut+=5
			110:
				if s.block>=12 and _take(s,id,true):
					s.hold=maxi(1,s.hold)
					f._draw(1)
			111:
				if card.cost>=2 and _take(s,id):
					f._damage(12 if _armor(s)>0 else 7,true)
			112:
				if s.played>=3 and previous!=color and colors[-3]!=previous and _take(s,id,true):
					s.energy+=1
					s.cut+=8
			114:
				if s.impacts>=3 and s.energy>0 and _take(s,id):
					f._shield(8)
			117:
				if s.played==1 and card.cost>=2 and _take(s,id,true):
					s.pow+=1
			121:
				if s.impacts>=2 and s.block>0 and _take(s,id):
					s.next+=8
			124:
				if s.played==1 and s.block>0 and s.impacts==0:
					f._draw(1)
			125:
				if color==1 and s.suits[1]==2 and _take(s,id,true):
					s.weak+=2
			126:
				if s.turn==1 and s.played==1:
					if color==0:s.temp+=2
					elif color==1:f._shield(7)
					else:f._draw(1)
			129:
				if s.turn in [1,3] and s.played==1 and card.cost==1 and not _has_cost(f,0):
					s.cut+=7
			132:
				if previous==color and _take(s,id):
					var guard=_armor(s)
					f._damage(mini(10,guard) if guard>0 else 4)
			133:
				if s.played==2 and previous==color and s.paid_sum<=2:
					s.future+=1
			134:
				if s.played==3 and s.seen.size()==1:
					f._draw(2)
			135:
				if s.played==1 and _has_suit(f,color):
					f._shield(5)
					s.next+=3
			136:
				if s.played>=3 and colors[-3]==previous and previous!=color and _take(s,id,true):
					s.energy+=1
					f._shield(5)
			138:
				if s.played==3:
					if colors.front()==color:f._shield(5)
					else:s.next+=4
			139:
				if _one_each(f) and _take(s,id):
					f._draw(1)
					s.cut+=4
			141:
				if s.hand.size()==1 and _take(s,id,true):
					f._heal(4)
					f._draw(2)
			145:
				var reserved=s.returning.size()>prior.reserved and s.returning.back()==card.id and card.fx.any(func(fx):return fx[0]=="returnhand")
				if (reserved or prior.hand==1) and _take(s,id):
					s.cut+=7
			146:
				if previous==1 and color==2 and _take(s,id):
					if s.combos==0:f._draw(1)
					else:f._shield(6)
			148:
				if _suit_count(f)==2 and _take(s,id):
					s.next+=8
			150:
				if s.paid_sum==3 and _take(s,id):
					if s.free==0:f._shield(6)
					else:s.next+=6
			152:
				if s.played==1 and card.cost==2 and s.block==0 and _take(s,id,true):
					s.weak+=2
					s.cut+=6
			157:
				if s.played==4 and color==colors.front():
					s.cut+=6
					f._draw(1)
			161:
				if card.cost>=2 and s.energy==0 and _take(s,id):
					s.cut+=5
					s.delay+=5
			162:
				if s.played==1 and card.cost>=2:
					f._damage(10 if _armor(s)>0 else 5)
			163:
				if card.cost>0 and s.stamps.size()==2 and s.stamps[0]!=s.stamps[1] and _take(s,id):
					s.cut+=7
			164:
				if s.paid_sum>=3 and _take(s,id,true):
					f._damage(4*clampi(s.hand.size(),2,5),true)
			167:
				if s.played==1 and color==2:
					s.cut+=6
					if not _has_suit(f,2):f._draw(1)
			168:
				if color==2 and _has_suit(f,1) and _take(s,id):
					s.extra+=1
					if _can_wait(f):s.slow+=3
			170:
				if s.art_used and color==1 and _take(s,id):
					f._shield(5)
					if _has_suit(f,2):f._draw(1)
			173:
				if color==2 and _take(s,id,true):
					s.cut+=7
					if not s.returning.is_empty():
						s.energy+=1
						f._draw(1)
			174:
				if s.seen.size()==3 and _take(s,id,true):
					if s.block>0:s.weak+=2
					else:f._shield(8)
			175:
				if s.played==1 and _armor(s)>0:
					f._draw(1)
					s.open+=1
			176:
				if s.played==3 and s.free==0 and colors[0]!=colors[1] and colors[1]!=color:
					s.cut+=7
			177:
				if s.played==2 and s.art_used:_frost_step(f)
			179:
				if color==0 and previous==0 and _take(s,id):
					if s.open>0:f._damage(8,true)
					else:s.open+=1
			181:
				if s.art_used and s.seen.size()==2 and s.suits[color]==1 and _take(s,id):
					f._damage(6,true)
					f._shield(3)
			182:
				if card.cost==1 and s.stamps.size()==2 and s.stamps[0]==s.stamps[1] and _take(s,id,true):
					s.energy+=1
					s.cut+=11
			183:
				if color==2 and _before(colors,0,1) and _take(s,id):
					s.weak+=1
					f._draw(1)
			184:
				if s.played==3 and not s.art_used and _take(s,id,true):
					if s.seen.size()==1:s.pow+=2
					else:f._shield(7)
			185:
				if previous==2 and card.cost>=2 and _take(s,id):
					f._draw(1)
					s.cut+=card.cost*2

static func combo(f,major:int):
	var s=f.s
	# A printed extra stamp can finish a set before s.last is updated.
	var last_color=s.played_colors.back() if not s.played_colors.is_empty() else -1
	for id in s.relics:
		if id<BASE:continue
		if s.outcome!="":return
		match id:
			81:
				if major==1 and s.block>0 and _take(s,id):
					f._damage(mini(s.block,12),true)
			89:
				if major<0 and not s.art_used and _take(s,id,true):
					s.energy+=1
					s.cut+=8
			104:
				if major==2 and _take(s,id):
					f._damage(3+3*mini(3,s.energy),true)
			113:
				if s.pturn==1 and s.combos==1:
					if s.plan[1]>1:s.cut+=10
					else:s.weak+=1
			127:
				if s.impacts>=2 and _take(s,id):
					s.delay+=7
			142:
				if s.combos==1 and ((s.turn%2==1 and major==0) or (s.turn%2==0 and major<0)):
					s.cut+=9
			155:
				if s.combos==1:
					if s.paid_sum%2==1:f._draw(1)
					else:f._shield(5)
			156:
				if last_color==0 and _take(s,id):
					f._damage(7,true)
			158:
				if s.combos==1 and s.energy==1:
					s.energy+=1
			166:
				if major==0 and _take(s,id):
					if _has_suit(f,0):s.repeat+=1
					else:s.extra+=1
			169:
				if major<0 and last_color==2 and _take(s,id,true):
					f._draw(2)
					s.energy+=1
			178:
				if last_color==1 and _take(s,id,true):
					if s.hp<s.max_hp:f._heal(5)
					else:s.cut+=11
			180:
				if s.combos==1:
					if s.block==0:f._shield(6)
					else:s.delay+=6

static func ability(f,i:int,energy_before:int):
	var s=f.s
	for id in s.relics:
		if id<BASE:continue
		if s.outcome!="":return
		match id:
			91:
				if _armor(s)>0:s.open+=1
				else:s.next+=4
			95:
				if s.played==0 and _take(s,id,true):
					s.temp+=2
			105:
				if s.turn==1:
					if s.combos>0:s.cut+=9
					else:s.extra+=2
			118:
				if s.impacts>=2:
					s.open+=1
			131:
				if s.seen.size()>=2 and s.energy>0:
					f._draw(1)
					f._shield(4)
			140:
				if s.stamps.size()==2 and s.stamps[0]!=s.stamps[1]:
					s.energy+=1
			144:
				if s.suits[1]==0:
					f._shield(5)
			159:
				if energy_before==0:
					f._damage(9,true)
			165:
				if _armor(s)>0:s.cut+=9
				else:f._damage(9,true)
			172:
				if s.hand.size()>=4 and _take(s,id,true):
					s.temp+=2
			177:
				_frost_step(f)

static func mail(f):
	var s=f.s
	for id in s.relics:
		if id<BASE:continue
		if s.outcome!="":return
		match id:
			86:
				if f.book.card(s.sent).suit in s.stamps:s.energy+=1
				else:
					f._shield(5)
					s.cut+=5
			123:
				s.cut+=10

static func after_attack(f):
	var s=f.s
	for id in s.relics:
		if id<BASE:continue
		if s.outcome!="":return
		match id:
			82:
				if s.block>0 and _take(s,id,true):
					s.hold=maxi(1,s.hold)
			85:
				if s.played>0 and s.stamps.size()==1:
					s.extra+=1
			97:
				if s.played==2 and s.paid_sum==2:
					s.future+=1
			116:
				if s.turn==1:
					s.slow+=mini(4,s.hand.size())*3
			122:
				if not s.art_used and s.block>=5:
					s.future+=1
			130:
				if s.played>=3 and s.played_colors.front()!=s.last:
					f._damage(6,true)
			137:
				if s.stamps.size()==2 and s.stamps[0]==s.stamps[1]:
					s.extra+=1
					s.future+=1
					s.slow+=5
			143:
				if s.suits[0]>0 and s.suits[0]==s.suits[1]:
					s.slow+=7
					s.extra+=1
			149:
				if s.taken>0 and _has_suit(f,2):
					s.delay+=8
			151:
				if s.energy==1 and _heavy(f):
					s.future+=1
					s.extra+=2
			153:
				if s.energy>0 and s.taken>0 and _take(s,id,true):
					f._heal(mini(10,s.taken))
					s.future+=1
			154:
				if s.played>0 and s.played==s.paid_sum:
					s.delay+=2*mini(s.played,4)
			160:
				if s.played>0 and s.stamps.is_empty() and s.energy==0:
					s.extra+=1
					s.slow+=4
			171:
				if _suit_count(f)>=2:
					if _can_wait(f):s.future+=1
					else:s.extra+=1

static func win(f):
	var s=f.s
	for id in s.relics:
		if id<BASE:continue
		if s.outcome!="":return
		match id:
			119:
				s.bonus_gold+=3*mini(4,s.paid_sum)
			147:
				if not s.sent.is_empty():
					s.bonus_gold+=8
					f._heal(2)
