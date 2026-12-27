# 鲸落邮局

> “滚烫的粥哎——”
>
> 我当是天亮了，摸了两枚铜钱去开门。门外黑漆漆的，海水一下一下拍着台阶。
>
> 又喊了一声。这回听准了，声音是从墙角那只蓝信箱里传出来的。
>
> 是槐花街的老梁。他那个“哎”字，收尾总要拐个弯。
>
> 可槐花街沉进海里，已经十三年了。

我把箱门撬开。里头躺着三封退信，最上头那封还烫手。

**[下载 Windows 免安装版](https://github.com/sapienboy/whalefall-post/raw/refs/heads/main/downloads/WhalefallPost-Windows-x64.zip)**　·　[下载网页包](https://github.com/sapienboy/whalefall-post/raw/refs/heads/main/downloads/WhalefallPost-Web.zip)　·　[按键与存档](docs/quick-start.md)　·　[试玩反馈](https://github.com/sapienboy/whalefall-post/issues/new?template=bug.yml)

**[试航版 0.71](https://github.com/sapienboy/whalefall-post/releases/tag/v0.71)**　单人卡牌冒险，横屏游玩。Windows 版解压后，双击 `WhalefallPost.exe` 即可出海。

![阿翎在回信港出剑，信箱蟹守在栈桥另一头](docs/review/port-07.webp)

## 谁去送信

阿翎赶路最急。别人还在翻信封，她已经拔剑挑开了封蜡。钟伯嫌她毛躁，转身就把一面好端端的盾塞进船舱，问他做什么，他说待会儿你就知道了。

砚璃能把梦装进灯里。橘九什么都敢押，连下一张牌要不要花能量也押。我叫他别把邮费押进去。他把爪子挪开，桌上只剩一枚铜钱。

每封信要走十站。开船时，风把你送到哪片海，谁也说不准。到了岔路口，走哪条道由你定。海图上给奇遇留了个记号，底下等着你的是谁，得把船靠过去才知道。

## 第一次出海

先把鼠标放在敌人血条旁的招名上。比如「钳击 9 点伤害，其中 2 点无视护盾」，这一钳总共打 9 点，穿盾的 2 点已经算在里面了。

把牌拖到目标身上，松手打出。改了主意就拖回手里。鼠标移到卡牌上的彩色词，可以看解释。随身信物在左上角，按 L 也能查看。

阿翎手里有张「一声笛」。现在吹，立刻抽两张牌。把它留到回合结束，下一轮多 1 点能量。只能选一样。拿不准要留哪张，把鼠标移到「结束回合」上，就能一起看。

![选牌时把鼠标放在「剑式」上，说明就出现在牌的上方](docs/review/offer-071.png)

碰到奇遇，先读选项下方的小字。花多少、能拿到什么，靠岸后都写在这里。至于那尾灯鱼还会不会回来，且让它往前游一程。

有事要走，点「暂停」回邮局。回来想接着这一手，选「继续战斗」。想换个打法，选「从头再战」，开场的血量和牌序都和上回一样。**F5 快存，F9 读回。**

<details>
<summary>用浏览器玩</summary>

解压网页包。装有 Python 3 的电脑，在 `index.html` 所在目录打开终端，运行

```shell
python -m http.server 8765 --bind 127.0.0.1
```

再打开[本机邮局](http://127.0.0.1:8765/)。下次还用同一浏览器、网址和端口，清除站点数据会丢失存档。网页和 Windows 各存各的。

</details>

## 路上听来的事

有个叫阿穗的小姑娘，抱着只蓝布燕子追了半里地，非要我替她捎功课。纸才递过来，我就乐了。

“你们先生如今这么好说话，就写一个字？”

小姑娘把那张纸又往我手里塞了塞。

“您到对岸也这么问一声。”

## 玩过以后

有一张牌反复读了几遍才懂，或是一场仗明明打赢了，却不知道自己怎么赢的，都想听你说说。能记得当时选了谁，在哪一站，手里还攥着哪张牌，就够我们回去找了。

[留一张字条](https://github.com/sapienboy/whalefall-post/issues/new?template=bug.yml)　·　[看看这趟改了哪些地方](docs/status.md)

<details>
<summary>翻牌册，或来帮忙修船</summary>

每位投递员有 72 张常规牌，另有 4 张只能在路上结识的人手里拿到。全册收了 304 张牌、190 件信物。想自己摸索的，可以先收起这一页。

[牌与信物](docs/cards.md) · [新画的三十六张](docs/review/cards-07.webp) · [改牌手记](docs/card-design.md) · [海况与逐章战损](docs/voyage-07.md) · [声音曲目](docs/soundstage.md)

用 [Godot 4.5.1 标准版](https://godotengine.org/download/archive/4.5.1-stable/) 导入 [game/project.godot](game/project.godot)，等导入结束，在编辑器按 F5 运行。桌面以 1920 × 1080 和 2560 × 1440 为主，帧率上限 60。字体、引擎与第三方库的许可见游戏内「设置 → 制作与许可」。

[当前开发分支](https://github.com/sapienboy/whalefall-post/tree/feat/godot-tidebound) · [验收清单](docs/checklist-07.md) · [工程索引](docs/dev-contract.md) · [分工](docs/agents.md) · [提交改动](docs/workflow.md) · [构建与复验](docs/technology.md) · [美术和声音](docs/art-direction.md) · [文风](docs/writing.md)

</details>
