#!/usr/bin/env python3
"""闪控球"一词一义"可行性探针 v2：按 ECDICT 真实格式归一化后统计。

ECDICT translation 的真实形态: "n. 同义1, 同义2, 同义3\nv. ..." （每行一个词性组，行内逗号分隔同义词；
换行符有 真实换行 与 字面量 '\\n' 两种混存方式）。

用法: python3 -I ballstat2.py <ecdict_full.db>
"""
import re
import sqlite3
import sys
from collections import Counter

con = sqlite3.connect(sys.argv[1])
POS_RE = re.compile(r"^[a-zA-Z]+\.\s*")
LINE_SEP = re.compile(r"\\n|\n")


def norm_lines(translation):
    return [ln.strip() for ln in LINE_SEP.split(translation or "") if ln.strip()]


def first_line(tr):
    """首行去词性前缀（保留完整同义词串）。"""
    lines = norm_lines(tr)
    if not lines:
        return ""
    return POS_RE.sub("", lines[0]).strip()


def k_synonyms(line, k):
    """取前 k 个同义词（按中英文逗号切分）。"""
    parts = [p.strip() for p in re.split(r"[,，、]", line) if p.strip()]
    return ", ".join(parts[:k])


def utf8b(s):
    return len(s.encode("utf-8"))


tiers = {
    "core(collins>=1 or oxford=1)": "collins >= 1 OR oxford = 1",
    "top-frq(frq<=10000)": "frq BETWEEN 1 AND 10000",
    "all": "1=1",
}
for name, where in tiers.items():
    rows = con.execute(f"SELECT translation FROM dict WHERE {where}").fetchall()
    n = len(rows)
    full_fit = one_fit = two_fit = three_fit = 0
    sep = Counter()
    lens = []
    for (tr,) in rows:
        fl = first_line(tr)
        lens.append(utf8b(fl))
        sep["fullwidth_semicolon"] += "；" in fl
        sep["semicolon"] += ";" in fl
        sep["ascii_comma"] += "," in fl
        sep["fullwidth_comma"] += "，" in fl
        if utf8b(fl) <= 64:
            full_fit += 1
        if utf8b(k_synonyms(fl, 1)) <= 64:
            one_fit += 1
        if utf8b(k_synonyms(fl, 2)) <= 64:
            two_fit += 1
        if utf8b(k_synonyms(fl, 3)) <= 64:
            three_fit += 1
    lens.sort()
    print(f"[{name}] rows={n}")
    print(f"  首行整行 <=64B: {full_fit * 100 / n:.1f}%   | 取前1同义词 <=64B: {one_fit * 100 / n:.1f}%"
          f"   前2: {two_fit * 100 / n:.1f}%   前3: {three_fit * 100 / n:.1f}%")
    print(f"  首行字节: 中位 {lens[n // 2]}B  P90 {lens[int(n * 0.9)]}B  P99 {lens[int(n * 0.99)]}B  max {lens[-1]}B")
    print(f"  首行含分隔符占比: {dict((k, round(v * 100 / n, 1)) for k, v in sep.items())}")

print("\n--- 蒸馏样例(柯林斯>=4) ---")
for word, tr in con.execute(
        "SELECT word, translation FROM dict WHERE collins >= 4 AND length(translation) > 40 LIMIT 8"):
    fl = first_line(tr)
    print(f"{word:<12} 首行{utf8b(fl):>4}B | 前2: [{k_synonyms(fl, 2)}] {utf8b(k_synonyms(fl, 2))}B"
          f" | 前3: [{k_synonyms(fl, 3)}] {utf8b(k_synonyms(fl, 3))}B")

# 真实换行 vs 字面量 \n 的混存比例
real = lit = both = 0
for (tr,) in con.execute("SELECT translation FROM dict"):
    r, l = "\n" in tr, "\\n" in tr
    real += r
    lit += l
    both += r and l
print(f"\n换行存法: 含真实换行 {real} 行 / 含字面量'\\n' {lit} 行 / 两者都有 {both} 行")
