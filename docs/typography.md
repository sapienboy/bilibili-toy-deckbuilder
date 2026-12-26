# 从题签到票号

游戏默认用「手书」。设置或局内暂停可以随时切到「印本」，字样保存在本机。两种模式共用按钮和触控区域，切换会清除旧字宽及换行缓存，保留当前手牌、锁定目标和战斗进度。

| 角色 | 工程字库 | 使用位置 |
| --- | --- | --- |
| 题签 | TideTitle | 主画面「鲸落邮局」和四位投递员的大字署名。选用[志莽行书](https://github.com/google/fonts/tree/main/ofl/zhimangxing)的少数字形。 |
| 牌匾 | TideBrush | 卡名、人物名和短题头。原字库为[马善政毛笔楷书](https://github.com/google/fonts/tree/main/ofl/mashanzheng)，缺少的标点由正文字库接手。 |
| 信笺 | TideKai | 手书模式下说明、剧情与战斗数字。取[霞鹜文楷 Medium](https://github.com/lxgw/LxgwWenKai)子集，十个阿拉伯数字重新绘制。 |
| 印本 | TideSerif | 使用[思源宋体的 Noto Serif SC 版本](https://github.com/google/fonts/tree/main/ofl/notoserifsc)子集。适合想看清印刷笔画和数字的玩家。 |

[十个数字的轮廓](../tools/postmark_digits.py)按同一个宽度绘制。1 有起笔和底脚，4 留开口，7 的收笔向内。血条、能量和牌费换数时保留相同的排版宽度。显示字重用 [Godot FontVariation](https://docs.godotengine.org/en/4.5/classes/class_fontvariation.html) 按用途调整。

正文在[公共画布](../game/scripts/canvas.gd)里按实际字宽换行。优先分在句号或逗号之后，避免左引号挂在行尾、句号跑到行首，尽量不拆数字、符号与相连的单位。卡面按自身版心和文案长度另排。横屏、竖屏与 390 像素宽的校样见[字样验收](../game/tests/type_review.gd)。

## 补字

项目分发的是游戏子集。通常直接运行即可。需要增加新汉字时，在仓库根目录准备以下源字体。

| 本机路径 | 上游文件 |
| --- | --- |
| `.work/serif.ttf` | [NotoSerifSC 字重轴版本](https://github.com/google/fonts/tree/main/ofl/notoserifsc) |
| `.work/brush.ttf` | [MaShanZheng-Regular.ttf](https://github.com/google/fonts/blob/main/ofl/mashanzheng/MaShanZheng-Regular.ttf) |
| `.work/type/wenkai.ttf` | [LXGWWenKai-Medium.ttf](https://github.com/lxgw/LxgwWenKai/blob/main/fonts/TTF/LXGWWenKai-Medium.ttf) |
| `.work/type/zhi.ttf` | [ZhiMangXing-Regular.ttf](https://github.com/google/fonts/blob/main/ofl/zhimangxing/ZhiMangXing-Regular.ttf) |

```powershell
python -m pip install fonttools
python tools/font.py
& ./tools/build.ps1 -WithProofs
```

四个上游字库均随工程附 [SIL OFL 1.1 文本](../game/assets/fonts/)。生成脚本保留原版权、许可和作者字段，给修改后的子集另取内部家族名。需要换上游版本时，连同原作者公告和新版本许可一起复核。
