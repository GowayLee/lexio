#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""LiteDict 词库黄金集自检：对一个已建好的 ecdict.db 跑 >= 50 条断言。

覆盖手册 6.3 黄金集要求与 12 节中依赖数据的验收项:
S03 英文精确查询 / S04 词形回退 / S05 英文联想 / S06 词条详情(paradigm) /
S07 中文反查 / S08 未收录词，外加 Q1-Q5 查询计划、音标清洗（增强版）、
forms 多值 kind、库级完整性与引用完整性。

用法（在任意目录执行，不要 cd 进数据目录）:
    python3 -I test_build_db.py <ecdict.db 路径>

全部断言通过退出码为 0；任何一条失败打印中文原因并以非零码退出。
只用 Python 3 标准库。
"""
import os
import re
import sqlite3
import sys

CJK = re.compile(r"[\u4e00-\u9fff]")
KIND_TOKENS = {"过去式", "现在分词", "过去分词", "第三人称单数", "复数", "比较级", "最高级"}


def hi(prefix):
    """前缀范围上界：前缀末字符码点 +1（与 build_db.py / 手册 8.3 一致）。"""
    return prefix[:-1] + chr(ord(prefix[-1]) + 1)


# 手册 8.4（2026-12-05 修订）：输入词与"输入词 + 的"合并去重后统一按词频排
Q3_MERGED = (
    "SELECT d.word, d.phonetic, d.translation, d.rank "
    "FROM gloss g JOIN dict d ON d.word = g.word "
    "WHERE g.term IN (?, ?) GROUP BY d.word "
    "ORDER BY (MIN(CASE WHEN g.frq > 0 THEN g.frq END)) IS NULL, "
    "MIN(CASE WHEN g.frq > 0 THEN g.frq END), "
    "(MIN(CASE WHEN g.bnc > 0 THEN g.bnc END)) IS NULL, "
    "MIN(CASE WHEN g.bnc > 0 THEN g.bnc END), d.word LIMIT ?")


class Golden:
    def __init__(self, path):
        self.db = sqlite3.connect(f"file:{path}?mode=ro", uri=True)
        self.total = 0
        self.fails = []

    def check(self, cond, msg):
        """单条断言：cond 为假即记一条失败，msg 为中文说明（含期望与实际）。"""
        self.total += 1
        if cond:
            print(f"  [{self.total:03d}] PASS {msg}")
        else:
            print(f"  [{self.total:03d}] FAIL {msg}")
            self.fails.append(msg)

    def eq(self, actual, expect, label):
        self.check(actual == expect, f"{label}：期望 {expect!r}，实际 {actual!r}")

    def one(self, sql, args=()):
        return self.db.execute(sql, args).fetchone()

    def rows(self, sql, args=()):
        return self.db.execute(sql, args).fetchall()

    # ---- 手册 8 节的查询模板 ----
    def q1(self, w):
        """英文精确查询。"""
        return self.one("SELECT word, phonetic, definition, translation, exchange, collins, oxford, tag, "
                        "bnc, frq, rank FROM dict WHERE word = ? LIMIT 1", (w,))

    def q5(self, w):
        """词形回退（手册 8.2：不加 LIMIT，返回全部行，选择规则在 App 层做）。"""
        return self.rows("SELECT lemma, kind FROM forms WHERE form = ?", (w,))

    def q2(self, prefix, limit=12):
        """英文联想：前缀 + 常见度。"""
        return [r[0] for r in self.rows(
            "SELECT word FROM dict WHERE word >= ? AND word < ? ORDER BY rank LIMIT ?",
            (prefix, hi(prefix), limit))]

    def q3(self, term, limit=12):
        """中文反查：词频优先。"""
        return [r[0] for r in self.rows(
            "SELECT word FROM gloss WHERE term = ? "
            "ORDER BY (frq > 0) DESC, frq, (bnc > 0) DESC, bnc LIMIT ?", (term, limit))]

    def q3m(self, term, limit=12):
        """中文反查（手册 8.4 修订版）：输入词与"输入词 + 的"合并去重后统一按词频排。"""
        return [r[0] for r in self.rows(Q3_MERGED, (term, term + "的", limit))]

    def q4(self, term, limit=8):
        """中文前缀联想（手册 8.4：DISTINCT 去重且不含输入词本身）。"""
        return [r[0] for r in self.rows(
            "SELECT DISTINCT term FROM gloss WHERE term >= ? AND term < ? AND term != ? "
            "ORDER BY length(term), term LIMIT ?", (term, hi(term), term, limit))]


def main():
    if len(sys.argv) != 2:
        print("用法: python3 -I test_build_db.py <ecdict.db 路径>", file=sys.stderr)
        return 2
    path = sys.argv[1]
    if not os.path.isfile(path):
        print(f"错误: 词库文件不存在: {path}", file=sys.stderr)
        return 2

    g = Golden(path)
    print("== 一、库级完整性与 meta ==")
    g.eq(g.one("PRAGMA integrity_check")[0], "ok", "integrity_check 为 ok")
    g.eq(g.one("PRAGMA user_version")[0], 1, "PRAGMA user_version == 1")
    g.eq(g.one("PRAGMA page_size")[0], 4096, "page_size == 4096")
    g.eq(g.one("SELECT COUNT(*) FROM dict")[0], 770611, "dict 行数 == 770611")
    g.eq(g.one("SELECT COUNT(*) FROM gloss")[0], 431334, "gloss 行数 == 431334")
    g.eq(g.one("SELECT COUNT(*) FROM forms")[0], 68266, "forms 行数 == 68266")
    g.eq(g.one("SELECT COUNT(*) FROM meta")[0], 5, "meta 行数 == 5")
    meta = dict(g.rows("SELECT key, value FROM meta"))
    g.eq(sorted(meta.keys()),
         ["entries", "forms", "gloss_pairs", "schema_version", "source"],
         "meta 键集合正确")
    g.eq(meta.get("schema_version"), "1", "meta.schema_version == 1")
    g.eq(meta.get("entries"), "770611", "meta.entries == 770611")
    g.eq(meta.get("gloss_pairs"), "431334", "meta.gloss_pairs == 431334")
    g.eq(meta.get("forms"), g.one("SELECT COUNT(*) FROM forms")[0].__str__(),
         "meta.forms == forms 表实际行数（多值 kind 合并去重后）")
    g.eq(meta.get("source"), "ECDICT basic ecdict.csv (MIT)", "meta.source 署名 ECDICT (MIT)")
    g.eq(g.one("SELECT MIN(rank), MAX(rank), COUNT(DISTINCT rank) FROM dict"), (1, 770611, 770611),
         "rank 从 1 起、连续且唯一（1..770611）")

    print("== 二、S03 英文精确查询 ==")
    r = g.q1("paradigm")
    g.check(r is not None, "S03: paradigm 精确命中")
    r = g.q1("Protocol")
    g.check(r is not None and r[0] == "protocol", "S03: Protocol 大小写不敏感命中且词目为 protocol")
    g.check(g.q1("PARADIGM") is not None, "S03: PARADIGM 全大写同样命中")
    g.check(g.q1("well-known") is not None, "S03: well-known（带连字符）命中")
    g.check(g.q1("don't") is not None, "S03: don't（带撇号）命中")
    r = g.q1("serendipity")
    g.check(r is not None and "gre" in r[7].split(), "S03: serendipity 命中且标签含 gre")
    r = g.q1("run")
    g.check(r is not None and r[5] == 5 and r[6] == 1, "S03: run 命中且柯林斯 5 星、牛津 1")
    g.check(g.q1("hello-world") is None and g.q5("hello-world") == [],
            "S03: hello-world 库内无此词条（连字符↔空格互换由 App 查询层按手册 8.2 处理）")

    print("== 三、音标清洗（增强版）与基础清洗 ==")
    g.eq(g.q1("about")[1], "əˈbaut", "about 音标 == əˈbaut（撇号转 ˈ）")
    g.eq(g.q1("people")[1], "ˈpi:pl", "people 音标 == ˈpi:pl（撇号转 ˈ）")
    g.eq(g.q1("their")[1], "ðɛə", "their 音标 == ðɛə（є/ε -> ɛ）")
    g.eq(g.q1("rugby")[1], "ˈrʌɡbi", "rugby 音标 == ˈrʌɡbi（^ -> ɡ）")
    g.eq(g.q1("converter")[1], "kənˈvɜːtə(r)", "converter 音标 == kənˈvɜːtə(r)（反斜杠串 -> ɜː）")
    g.eq(g.q1("run")[1], "rʌn", "run 音标清洗为 rʌn")
    for ch, name in [("'", "ASCII 撇号"), ("^", "^"), (chr(92), "反斜杠"), ("є", "є"),
                     ("й", "й"), ("\ue143", "私有区字符 U+E143")]:
        n = g.one("SELECT COUNT(*) FROM dict WHERE instr(phonetic, ?) > 0", (ch,))[0]
        g.eq(n, 0, f"全库音标不再含脏字符 {name}")
    g.eq(g.one("SELECT COUNT(*) FROM dict WHERE phonetic LIKE ',%' OR phonetic LIKE '，%'")[0], 0,
         "全库音标无前导逗号")
    r = g.q1("run")
    g.check("\n" in r[3] and "\\n" not in r[3], "run 中文释义含真实换行、无字面量 \\n 残留")
    r = g.q1("protocol")
    g.check("\n" in r[3] and "\\n" not in r[3], "protocol 中文释义含真实换行、无字面量 \\n 残留")
    g.eq(g.one("SELECT rank FROM dict WHERE word = 'run'")[0], 154, "run 的 rank == 154")
    g.eq(g.one("SELECT rank FROM dict WHERE word = 'protocol'")[0], 6304, "protocol 的 rank == 6304")
    g.eq(g.one("SELECT rank FROM dict WHERE word = 'paradigm'")[0], 6356, "paradigm 的 rank == 6356")

    print("== 四、S04 词形回退（多值 kind） ==")
    g.eq(g.q5("ran"), [("run", "过去式")], "S04: ran -> run（过去式，单值不变）")
    g.eq(g.q5("went"), [("go", "过去式")], "S04: went -> go（过去式，不规则）")
    g.eq(g.q5("children"), [("child", "复数")], "S04: children -> child（复数）")
    g.eq(g.q5("mice"), [("mouse", "复数")], "S04: mice -> mouse（复数，不规则）")
    g.eq(g.q5("happier"), [("happy", "比较级")], "S04: happier -> happy（比较级）")
    g.eq(g.q5("better"), [("good", "比较级")], "S04: better -> good（比较级，不规则）")
    g.eq(g.q5("biggest"), [("big", "最高级")], "S04: biggest -> big（最高级）")
    g.eq(g.q5("takes"), [("take", "第三人称单数")], "S04: takes -> take（第三人称单数）")
    g.eq(g.q5("cities"), [("city", "复数")], "S04: cities -> city（复数）")
    g.eq(g.q5("paradigms"), [("paradigm", "复数")], "S04: paradigms -> paradigm（复数）")
    g.eq(g.q5("walked"), [("walk", "过去式/过去分词")], "S04: walked -> walk（过去式/过去分词，多值合并）")
    g.eq(g.q5("studies"), [("study", "复数/第三人称单数")], "S04: studies -> study（复数/第三人称单数，多值合并）")
    g.eq(g.q5("watches"), [("watch", "复数/第三人称单数")], "S04: watches -> watch（复数/第三人称单数，多值合并）")
    g.eq(g.q5("running"), [("run", "现在分词"), ("running", "现在分词")],
         "S04: running 对应 run 与 running 两个原形（后者为词条自指，原型 kinds 路径固有行为）")
    bad_kinds = [k for (k,) in g.rows("SELECT DISTINCT kind FROM forms")
                 for t in k.split("/") if t not in KIND_TOKENS]
    g.eq(bad_kinds, [], "forms.kind 的每个 / 分隔取值都在 7 类变化内")

    print("== 五、S05 英文联想 ==")
    par = g.q2("par")
    g.eq(par, ["parent", "party", "particularly", "particular", "partner", "park", "parliament",
               "part", "partly", "partnership", "participate", "parliamentary"],
         "S05: par 前缀按常见度返回 12 词（parent 居首）")
    g.check(all(w.startswith("par") for w in par), "S05: par 结果全部以 par 开头")
    ranks = [r[0] for r in g.rows("SELECT rank FROM dict WHERE word >= ? AND word < ? "
                                  "ORDER BY rank LIMIT 12", ("par", hi("par")))]
    g.check(ranks == sorted(ranks), "S05: par 结果 rank 严格递增（常见度排序生效）")
    co = g.q2("co")
    g.eq(co, ["come", "could", "country", "company", "continue", "community", "consider",
              "course", "control", "cost", "cover", "condition"],
         "S05: 2 字符前缀 co 可用且返回最常见 12 词")
    g.eq(g.one("SELECT COUNT(*) FROM dict WHERE word >= ? AND word < ?", ("co", hi("co")))[0],
         26244, "co 前缀范围内共 26244 行")
    n_p = g.one("SELECT COUNT(*) FROM dict WHERE word >= ? AND word < ?", ("p", hi("p")))[0]
    g.check(n_p > 20000, f"S05: 1 字符前缀 p 范围极大（{n_p} 行 > 20000，故 App 端 1 字符不出联想）")

    print("== 六、S06 paradigm 词条详情 ==")
    r = g.q1("paradigm")   # 列序: word, phonetic, definition, translation, exchange, collins, oxford, tag, bnc, frq, rank
    ph, df, tr, co_, ox, tag = r[1], r[2], r[3], r[5], r[6], r[7]
    g.eq(ph, "ˈpærədaim", "S06: 音标 == ˈpærədaim")
    g.check(bool(ph) and not ph.startswith(",") and not ph.startswith("，"),
            "S06: 音标非空且无前导逗号")
    g.eq(co_, 1, "S06: 柯林斯 1 星")
    g.eq(ox, 0, "S06: 牛津 0")
    tokens = tag.split()
    g.check("ky" in tokens and "gre" in tokens, "S06: 标签含 ky（考研）与 gre")
    g.check(tr.split("\n")[0].startswith("n. "), "S06: 中文释义首行带词性前缀 n. ")
    g.check(bool(df), "S06: 英文释义非空")

    print("== 七、S07 中文反查 ==")
    g.eq(g.q3("老师"), ["teacher", "rabbi", "rebbe"], "S07: 老师 -> 词频优先首选 teacher")
    g.eq(g.one("SELECT frq, bnc FROM gloss WHERE term = ? AND word = ?", ("老师", "teacher")),
         (371, 486), "gloss(老师, teacher) 携带词频 frq=371、bnc=486")
    pretty_direct = g.q3("漂亮")
    g.check("pretty" not in pretty_direct, "S07: 漂亮 直接反查不含 pretty（形容词释义带'的'）")
    pretty_de = g.q3("漂亮的", 3)
    g.eq(pretty_de, ["pretty", "sweet", "smart"], "S07: '漂亮的' 补偿路径首选 pretty")
    g.check("pretty" in pretty_direct + pretty_de, "S07: 漂亮 + 漂亮 的 合并去重后能查到 pretty")
    # 手册 8.4 修订：合并后统一按词频排，常用候选必须排在前面
    pretty_m = g.q3m("漂亮")
    g.eq(pretty_m[:3], ["pretty", "sweet", "smart"], "S07: 漂亮 合并排序后前三是 pretty/sweet/smart（而非 chic）")
    g.check(len(pretty_m) == len(set(pretty_m)), "S07: 漂亮 合并结果无重复（chic 同在 漂亮 与 漂亮的 下）")
    g.eq(g.q3m("快乐")[:1], ["happy"], "S07: 快乐 合并排序后首选 happy")
    g.eq(g.q3m("重要")[:3], ["much", "big", "important"], "S07: 重要 合并排序后前三 much/big/important")
    g.eq(g.q3m("美丽")[:1], ["beautiful"], "S07: 美丽 合并排序后首选 beautiful")
    g.eq(g.q3m("老师"), ["teacher", "rabbi", "rebbe"], "S07: 老师 合并查询结果与单词查询一致")
    g.eq(g.q3m("漂亮的", 3), g.q3("漂亮的", 3), "S07: 以'的'结尾的输入两参数同值，结果与单词查询一致")
    g.eq(g.q3("瀑布", 6), ["fall", "waterfall", "chute", "falls", "linn", "sault"],
         "S07: 瀑布 -> fall/waterfall/...")
    g.eq(g.q3("手机"), ["cell phone", "cell-phone", "handphone", "handsets"],
         "S07: 手机 -> cell phone 等")
    g.eq(g.q3("能源"), [], "S07: 能源 在 rich 层无命中（数据特性，App 端按未收录提示）")
    shuju = g.q4("数据")
    g.eq(shuju, ["数据包", "数据块", "数据头", "数据库", "数据流", "数据率", "数据集", "数据项"],
         "S07: 数据 前缀 DISTINCT 结果按长度+字典序，以 数据包 开头且不含 数据 本身")
    g.check(len(shuju) == len(set(shuju)), "S07: 数据 前缀结果无重复（DISTINCT 生效）")
    g.check("数据" not in shuju, "S07: 输入词 数据 自己不在前缀列表里")
    n_term, bad = 0, 0
    for (t,) in g.rows("SELECT term FROM gloss"):
        n_term += 1
        if len(t) > 10 or not CJK.search(t):
            bad += 1
    g.eq(bad, 0, f"gloss 全部 {n_term} 个中文词：含汉字且长度 <= 10")

    print("== 八、S08 未收录词 ==")
    g.check(g.q1("asdfqwzx") is None, "S08: asdfqwzx 精确查询未收录")
    g.check(g.q5("asdfqwzx") == [], "S08: asdfqwzx 词形回退也无原形")
    g.check(g.q1("zzzzqqqq") is None, "S08: zzzzqqqq 精确查询未收录")

    print("== 九、Q1-Q5 查询计划（必须全走主键/索引）==")
    plans = [
        ("Q1", "SELECT word, phonetic, definition, translation, exchange, collins, oxford, tag, bnc, frq, rank "
               "FROM dict WHERE word = ? LIMIT 1", ("protocol",)),
        ("Q2", "SELECT word, phonetic, translation, rank FROM dict "
               "WHERE word >= ? AND word < ? ORDER BY rank LIMIT 12", ("par", hi("par"))),
        ("Q3", "SELECT word FROM gloss WHERE term = ? "
               "ORDER BY (frq > 0) DESC, frq, (bnc > 0) DESC, bnc LIMIT 12", ("老师",)),
        ("Q3m", Q3_MERGED, ("漂亮", "漂亮的", 12)),
        ("Q4", "SELECT DISTINCT term FROM gloss WHERE term >= ? AND term < ? AND term != ? "
               "ORDER BY length(term), term LIMIT 8", ("数据", hi("数据"), "数据")),
        ("Q5", "SELECT lemma, kind FROM forms WHERE form = ?", ("ran",)),
    ]
    for name, sql, args in plans:
        plan = [p[3] for p in g.rows("EXPLAIN QUERY PLAN " + sql, args)]
        scan_bad = [p for p in plan if "SCAN" in p.upper() and "COVERING" not in p.upper()]
        uses_index = any("USING PRIMARY KEY" in p or "USING INDEX" in p for p in plan)
        g.check(not scan_bad and uses_index, f"{name} 走主键/索引（{plan[0]}）")

    print("== 十、引用完整性与手册 8.2 依赖的事实 ==")
    g.eq(g.one("SELECT COUNT(*) FROM gloss g LEFT JOIN dict d ON d.word = g.word "
               "WHERE d.word IS NULL")[0], 0, "gloss.word 全部能在 dict 中找到")
    # forms.lemma 允许指向库内无独立词条的原形（ECDICT 自身错误词条，如 abacuses -> abacuse）
    g.eq(g.one("SELECT COUNT(*) FROM forms f LEFT JOIN dict d ON d.word = f.lemma "
               "WHERE d.word IS NULL")[0], 1371,
         "forms.lemma 指向库外原形的行数 == 1371（手册 8.2 选择规则的前提之一）")
    g.eq(g.one("SELECT COUNT(*) FROM (SELECT form FROM forms GROUP BY form HAVING COUNT(*) > 1)")[0],
         8449, "同一 form 对应多个 lemma 的 form 数 == 8449（手册 8.2 选择规则的前提之二）")
    g.eq(g.one("SELECT COUNT(DISTINCT term) FROM gloss")[0], 273429,
         "gloss 覆盖的不同中文词数 == 273429（手册 6.4）")
    # 手册 8.2 第 2 步（变化形词条跳原形）依赖的事实
    ran = g.q1("ran")
    g.check(ran is not None and "0:run" in ran[4].split("/"), "8.2: ran 自身是独立词条且 exchange 含 0:run")
    g.check(ran is not None and ran[5] == 0 and ran[6] == 0, "8.2: ran 的 collins=0、oxford=0（纯变化形，应跳原形）")
    better = g.q1("better")
    g.check(better is not None and "0:good" in better[4].split("/") and better[5] == 5,
            "8.2: better 含 0:good 但 collins=5（自身有分量，不跳转）")
    g.eq(g.one("SELECT COUNT(*) FROM dict WHERE exchange LIKE '%0:%'")[0], 58625,
         "8.2: exchange 含 0: 的词条数 == 58625")
    g.eq(g.one("SELECT COUNT(*) FROM dict WHERE exchange LIKE '%0:%' AND collins = 0 AND oxford = 0")[0], 57662,
         "8.2: 其中 collins=0 且 oxford=0 的 == 57662")
    g.eq(g.one("SELECT COUNT(*) FROM dict WHERE word GLOB '-*'")[0], 422,
         "8.1: 以 - 开头的词条数 == 422（归一化不能剥开头的连字符）")
    g.eq(g.one("SELECT COUNT(*) FROM dict WHERE word GLOB '*-'")[0], 1620,
         "8.1: 以 - 结尾的词条数 == 1620（归一化也不能剥结尾的连字符）")
    # 注意：word 列是 NOCASE，直接写 word != lower(word) 恒为假，必须显式用二进制比较
    g.eq(g.one("SELECT COUNT(*) FROM dict WHERE word COLLATE BINARY <> lower(word)")[0], 91257,
         "8.1: dict.word 含大写字母的词条数 == 91257（大小写混存，展示用原文）")
    g.eq(g.one("SELECT COUNT(*) FROM (SELECT word FROM dict GROUP BY word HAVING COUNT(*) > 1)")[0], 0,
         "8.1: NOCASE 下没有任何大小写重复的词条")

    g.db.close()
    print(f"\n断言共 {g.total} 条：通过 {g.total - len(g.fails)}，失败 {len(g.fails)}")
    if g.fails:
        print("失败明细:")
        for m in g.fails:
            print(f"  - {m}")
        return 1
    print("黄金集自检全部通过。")
    return 0


if __name__ == "__main__":
    sys.exit(main())
