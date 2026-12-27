"""按实际到达的章节核账。仅读取 difficulty_panel 导出的 JSON。"""
import argparse
import json
from collections import defaultdict
from pathlib import Path
from statistics import mean


ROOT = Path(__file__).resolve().parents[1]
HEROES = ("阿翎", "钟伯", "砚璃", "橘九")
LEVELS = ("旧航程", "平潮", "暗涌", "叠浪", "狂澜", "覆海")
POLICY = {"rush": "左序", "basic": "基础", "plan": "规划", "random": "随机"}
POOLS = {"empty": "空池", "campaign": "实得池", "earned": "首胜池", "full": "全池"}
SOURCE = {"first": "正常选牌", "starter": "拒收新牌", "tiers": "逐档对照"}


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def chapters(run):
    """按 chart 的动作顺序穿插非战斗快照和战报，避免把点灯、转章回复归给首领。"""
    ports, battles = iter(run["ports"]), iter(run["battles"])
    hp = run["ports"][0][5]
    total = 0
    for number, log in enumerate(run["chart"], 1):
        start = hp
        won = False
        row = dict(pre=0, loss=0, up=0, down=0, plus=0, minus=0, bridge=0,
                   before=None, after=None, boss=None, fights=0)
        for slot, key in enumerate(log.replace("/", " ").split()):
            fight = key.startswith("!")
            if fight:
                b = next(battles, None)
                require(b and b["chapter"] == number and key == "!" + b["actions"], "战报错位")
                point = b["before"]
            else:
                port = next(ports, None)
                require(port and port[0] == number and key == port[3], "非战斗动作错位")
                point = port[5]
            if slot == 0:
                row["bridge"] = point - hp
            else:
                row["up"] += max(0, point - hp)
                row["down"] += max(0, hp - point)
            hp = point
            if not fight:
                continue
            loss = b["attack_loss"]
            row["fights"] += 1
            row["loss"] += loss
            delta = b["after"] - hp + loss
            row["plus"] += max(0, delta)
            row["minus"] += max(0, -delta)
            require(row["boss"] is None, "守门人后仍有战斗")
            if b["boss"]:
                row.update(before=hp, after=b["after"], boss=loss)
                won = b["won"]
            else:
                row["pre"] += loss
            hp = b["after"]
        if number == len(run["chart"]):
            row["up"] += max(0, run["hp"] - hp)
            row["down"] += max(0, hp - run["hp"])
            hp = run["hp"]
        require(start + row["bridge"] + row["up"] - row["down"] - row["loss"]
                + row["plus"] - row["minus"] == hp, "章节生命收支不平")
        arrived = row["boss"] is not None
        require(arrived == bool(run["boss_seen"][number - 1]) and
                won == bool(run["boss_won"][number - 1]), "首领结果冲突")
        require(won or number == len(run["chart"]) and hp == 0 and not run["won"], "未标明退场原因")
        total += row["loss"]
        row.update(hero=run["hero"], seed=run["seed"], sea=run["sea"], chapter=number,
                   won=won, arrived=arrived, result="过章" if won else "死于首领" if arrived else "中途阵亡")
        yield row
    require(next(ports, None) is None and next(battles, None) is None, "未消费的动作")
    require(total == run["attack_loss"] and bool(won) == run["won"], "整航合计不符")


def load(paths):
    groups = defaultdict(list)
    unique = set()
    for source, path in paths.items():
        runs = json.loads(path.read_text(encoding="utf-8-sig"))
        require(runs, f"{path} 没有航程")
        for r in runs:
            name = source, r["rank"], r["style"], r["pool"]
            require(bool(r.get("starter_only")) == (source == "starter"), f"{path} 口径不符")
            key = name, r["hero"], r["seed"]
            require(key not in unique, f"重复起点 {key}")
            unique.add(key)
            try:
                groups[name].extend(chapters(r))
            except (IndexError, KeyError, ValueError) as exc:
                raise ValueError(f"{path} {key} {exc}") from exc
    return groups


def avg(rows, key):
    values = [r[key] for r in rows if r[key] is not None]
    return f"{mean(values):.1f}" if values else "—"


def line(*cells):
    return "| " + " | ".join(map(str, cells)) + " |"


def header(labels):
    return [line(*labels.split()), line(*(["---"] * len(labels.split())))]


def title(key):
    source, level, style, pool = key
    return " · ".join((SOURCE[source], LEVELS[level], POOLS.get(pool, pool), POLICY.get(style, style)))


def report(data, paths):
    out = ["# 阶段战损", "", "来源为 " + "、".join(f"`{p.name}`" for p in paths.values()) + "。",
           "每趟按同一投递员、档位、打法、解锁池和种子计数。多组复用起点，不能合并当独立样本。下文是脚本实战，不能当作真人胜率。", ""]
    out += ["## 首章同起点对照", "",
            "取平潮空池规划组里角色、种子和海图都相同的航程。选牌后牌组、消费、战斗和后续岔路可以分化。拒收组仍会升级起始牌、获得信物和使用战技。", ""]
    a, b = [{(r["hero"], r["seed"], r["sea"]): r for r in data.get((s, 1, "plan", "empty"), []) if r["chapter"] == 1}
            for s in ("first", "starter")]
    shared = a.keys() & b.keys()
    out += header("角色 配对 正常过章 拒收过章 仅正常过 仅拒收过 均过 均败 正常首领前损 拒收首领前损")
    for hero, label in [*enumerate(HEROES), (None, "合计")]:
        ids = [k for k in shared if hero is None or k[0] == hero]
        pairs = [(a[k]["won"], b[k]["won"]) for k in ids]
        out.append(line(label, len(ids), sum(x for x, _ in pairs), sum(y for _, y in pairs),
                        *(pairs.count(z) for z in [(1, 0), (0, 1), (1, 1), (0, 0)]),
                        avg([a[k] for k in ids], "pre"), avg([b[k] for k in ids], "pre")))
    out += ["", f"首章配对 {len(shared)} 趟。正常组、拒收组分别有 {len(a)-len(shared)}、{len(b)-len(shared)} 趟未配对。", "",
            "## 分章总览", "",
            "抵达指进入该章，见首领指实际开战。过章只看本章，后来阵亡的航程仍算前章通过。战损和首领前损按所有抵达者求均值，含中途阵亡前实损。首领三列只对实际开战者求均值，阵亡时战后血按零计。", ""]
    out += header("分组 章 抵达 中途阵亡 见首领 死于首领 过章 章均战损 首领前损 首领战损 入战血 结束血")
    sections = []
    for key, rows in data.items():
        sections += ["", f"### {title(key)}", ""]
        sections += header("章 角色 本章结果 趟数 见首领 场次 战损 首领前损 首领战损 入战血 结束血 战内正差 战内负差 战外回升 战外下降 转章净差")
        for chapter in sorted({r["chapter"] for r in rows}):
            group = [r for r in rows if r["chapter"] == chapter]
            seen, wins = (sum(r[k] for r in group) for k in ("arrived", "won"))
            metrics = ("loss", "pre", "boss", "before", "after")
            out.append(line(title(key), chapter, len(group), len(group)-seen, seen, seen-wins, wins,
                            *(avg(group, k) for k in metrics)))
            for i, hero in enumerate(HEROES):
                part = [r for r in group if r["hero"] == i]
                for status in ["全部抵达", "过章", "死于首领", "中途阵亡"]:
                    sample = part if status == "全部抵达" else [r for r in part if r["result"] == status]
                    if not sample and status != "全部抵达":
                        continue
                    sections.append(line(chapter, hero, status, len(sample), sum(r["arrived"] for r in sample),
                                         *(avg(sample, k) for k in ("fights", *metrics, "plus", "minus", "up", "down", "bridge"))))
    out += ["", "## 分角色与生死分组", "",
            "每人先列全部抵达者，其下分组互斥。趟数和见首领列为计数，后续列为每趟平均值。首领战损、入战血与结束血仅对见到首领者求均值。缺记录用横线，缺席的结果组为零。", "",
            "- 战损累加战报 `attack_loss`，记录敌方行动结算后的实际净失血。首领前损只计本章非首领战，含精英。首领入战血已计入点灯。结束血取战报，早于章末奖励及跨章恢复。",
            "- 战内差额按每场的结束血减入战血再加战损。正负分别累加绝对值。正差说明战内存在额外回升，负差可含出牌耗血。战内回升和扣血能互抵，日志无法还原总治疗。",
            "- 战外回升和下降按每步非战斗动作前、每战前后及结案的血量快照顺序求差。只计可见净变化，含加上限时同步获得的生命。上章最后记录到本章首条记录单列为转章净差，包含两条记录间所有事件。", ""]
    return "\n".join(out + sections) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for source in SOURCE:
        parser.add_argument("--" + source, type=Path, default=ROOT / ".work" / "last21" / f"ship_{source}.json")
    parser.add_argument("--out", type=Path, default=ROOT / ".work" / "last_desk" / "阶段战损.md")
    args = parser.parse_args()
    paths = {name: getattr(args, name) for name in SOURCE}
    require(args.out.resolve() not in {p.resolve() for p in paths.values()}, "输出不能覆盖输入")
    result = report(load(paths), paths)
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(result, encoding="utf-8")
    print(args.out)


if __name__ == "__main__":
    main()
