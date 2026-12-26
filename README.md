# 鲸落邮局

> 十三年前，照潮城发大水。槐花街沉下去的时候，卖粥的老梁还在扯着嗓子吆喝。
>
> 今夜，箱口挤出三封退信。你还没拆，屋里忽然响起一声吆喝。
> 「滚烫的粥哎——」

这是个横屏单人卡牌游戏。阿翎、钟伯、砚璃、橘九，挑一个人带信上船。每章有两片海，挑一片走八站。

![砚璃对阵钟表巨人](docs/review/clock-landing.webp)

## 试航 0.6.0

[Windows 免安装版](downloads/WhalefallPost-Windows-x64.zip) · [网页版](downloads/WhalefallPost-Web.zip)

**Windows**：打开下载页，点 **Download raw file**。解压后双击 `WhalefallPost.exe`，不用装 Godot。按 F11 切换全屏。

**网页**：解压后，在有 `index.html` 的目录运行下面这行（需要 Python 3），再打开 [127.0.0.1:8765](http://127.0.0.1:8765/)。

```sh
python -m http.server 8765 --bind 127.0.0.1
```

网页存档和 Windows 存档不互通。下次在网页接着玩，用同一个浏览器和地址。B 站 Toy 暂未提交审核。

## 随船手记

> 钟伯若想下场一开打就摸到「破晓铁舟」，眼下就能寄出去。收件人一栏，还是钟伯。

牌往战场上一拖就能打，拖回手里就算了。打牌盖戳，够三枚就出连招。有张牌想留给下一战，拖到信封上，确认寄出花 1 能。

[按键和存档](docs/quick-start.md) · [玩家手册](docs/world.md) · [这版的进展](docs/status.md)

## 从源码运行

用 [Godot 4.5.1](https://godotengine.org/download/archive/4.5.1-stable/) 导入 [game/project.godot](game/project.godot)，等资源导入完，按 F5。[构建说明](docs/technology.md) · [协作流程](docs/workflow.md)
