#!/usr/bin/env python3
"""LiteDict 词库最终表结构原型：一次性产出 dict + gloss + forms + meta 四表，并验证全部访问路径走索引。

表结构要点(相对 measure.py 基线的改动):
- dict 用 WITHOUT ROWID, word 直接做主键(COLLATE NOCASE), 不再建独立索引 -> 省约 15MB
- gloss 自包含(term, word, frq, bnc), 查中文->英文不需要 JOIN dict(否则按 id 找行无法走主键)
- 去掉全空的 pos 列; 保留 exchange 用于"原形 -> 各变化形"展示; 变化形 -> 原形由 forms 表承担
- 释义里的字面量 \\n / \\r 反转义为真实换行; 音标去前导逗号并规范非标准字符
- rank: 越小越常见, 见 rank_key()

用法: python3 -I schema_final_probe.py <ecdict_full.db> <输出 .db 路径>
(ecdict_full.db 由 measure.py 从 ecdict.csv 生成)
"""
import gzip
import os
import re
import sqlite3
import sys
import time

SRC, DST = sys.argv[1], sys.argv[2]
MB = 1024 * 1024
LINE_SEP = re.compile(r"\\n|\n|\\r|\r")
POS_PREFIX = re.compile(r"^[a-zA-Z]{1,5}\.\s*")
TERM_SEP = re.compile(r"[,，、;；/]")
PAREN = re.compile(r"[（(][^（）()]*[）)]")
TRAIL = re.compile(r"[。．.，,、；;：:\s]+$")
CJK = re.compile(r"[\u4e00-\u9fff]")
KIND = {"p": "过去式", "i": "现在分词", "d": "过去分词", "3": "第三人称单数", "s": "复数", "r": "比较级", "t": "最高级"}
PHONETIC_FIX = str.maketrans({"ә": "ə", "Α": "ɑ", "ε": "e", "З": "ʒ", "χ": "ʃ"})


def unescape(s):
    """字面量 \\n / \\r -> 真实换行; 行首尾去空白; 丢弃空行。"""
    return "\n".join(ln.strip() for ln in LINE_SEP.split(s or "") if ln.strip())


def clean_phonetic(p):
    return (p or "").strip().lstrip(",，").translate(PHONETIC_FIX).strip()


def terms_of(translation):
    out, seen = [], set()
    for line in translation.split("\n"):
        line = POS_PREFIX.sub("", line)
        for raw in TERM_SEP.split(line):
            t = TRAIL.sub("", PAREN.sub("", raw)).strip()
            if t and len(t) <= 10 and CJK.search(t) and t not in seen:
                seen.add(t)
                out.append(t)
    return out


def rank_key(w, ph, co, ox, tag, bnc, frq):
    """(柯林斯星级降序, 牛津降序, 有考试标签, 词频非零且升序, BNC 非零且升序, 有音标, 词目)"""
    return (-co, -ox, 0 if tag else 1, frq if frq > 0 else 10 ** 9, bnc if bnc > 0 else 10 ** 9,
            0 if ph else 1, w.lower())


def rich(co, ox, tag, bnc, frq, ph):
    return bool(ph) or co >= 1 or ox == 1 or bool(tag) or 1 <= frq <= 30000 or 1 <= bnc <= 30000


if os.path.exists(DST):
    os.remove(DST)
t0 = time.time()
src = sqlite3.connect(f"file:{SRC}?mode=ro", uri=True)
cols = "word, phonetic, definition, translation, collins, oxford, tag, bnc, frq, exchange"
entries = []
for w, ph, df, tr, co, ox, tag, bnc, frq, ex in src.execute(f"SELECT {cols} FROM dict"):
    w = w.strip()
    if not w or w.lower() == w.lower()[::-1] and False:  # 占位, 保持可读
        continue
    entries.append((w, clean_phonetic(ph), unescape(df), unescape(tr), int(co), int(ox), (tag or "").strip(),
                    int(bnc), int(frq), (ex or "").strip()))
src.close()
entries.sort(key=lambda e: rank_key(e[0], e[1], e[4], e[5], e[6], e[7], e[8]))
rank = {e[0].lower(): i + 1 for i, e in enumerate(entries)}
entries.sort(key=lambda e: e[0].lower())   # 按主键顺序插入, B-tree 最紧凑

db = sqlite3.connect(DST)
db.executescript("""
PRAGMA journal_mode=OFF; PRAGMA synchronous=OFF; PRAGMA page_size=4096;
CREATE TABLE dict (
  word TEXT PRIMARY KEY COLLATE NOCASE, phonetic TEXT NOT NULL DEFAULT '', definition TEXT NOT NULL DEFAULT '',
  translation TEXT NOT NULL DEFAULT '', exchange TEXT NOT NULL DEFAULT '', collins INTEGER NOT NULL DEFAULT 0,
  oxford INTEGER NOT NULL DEFAULT 0, tag TEXT NOT NULL DEFAULT '', bnc INTEGER NOT NULL DEFAULT 0,
  frq INTEGER NOT NULL DEFAULT 0, rank INTEGER NOT NULL
) WITHOUT ROWID;
CREATE TABLE gloss (term TEXT NOT NULL, word TEXT NOT NULL, frq INTEGER NOT NULL DEFAULT 0,
  bnc INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (term, word)) WITHOUT ROWID;
CREATE TABLE forms (form TEXT NOT NULL COLLATE NOCASE, lemma TEXT NOT NULL, kind TEXT NOT NULL DEFAULT '',
  PRIMARY KEY (form, lemma)) WITHOUT ROWID;
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
""")
db.execute("BEGIN")
db.executemany("INSERT INTO dict VALUES (?,?,?,?,?,?,?,?,?,?,?)",
               ((w, ph, df, tr, ex, co, ox, tag, bnc, frq, rank[w.lower()]) for w, ph, df, tr, co, ox, tag, bnc, frq, ex
                in entries))
gloss = set()
for w, ph, df, tr, co, ox, tag, bnc, frq, ex in entries:
    if rich(co, ox, tag, bnc, frq, ph):
        gloss.update((t, w, frq, bnc) for t in terms_of(tr))
db.executemany("INSERT OR IGNORE INTO gloss VALUES (?,?,?,?)", gloss)
forms = set()
for w, ph, df, tr, co, ox, tag, bnc, frq, ex in entries:
    if not ex:
        continue
    lemma, kinds = None, {}
    for part in ex.split("/"):
        if ":" in part:
            k, v = part.split(":", 1)
            k, v = k.strip(), v.strip()
            if k == "0" and v:
                lemma = v
            elif k in KIND and v:
                kinds[k] = v
    if lemma and lemma.lower() != w.lower():
        m = re.search(r"(?:^|/)1:([pid3srt])", ex)
        forms.add((w, lemma, KIND.get(m.group(1), "") if m else ""))
    forms.update((v, w, KIND[k]) for k, v in kinds.items())
db.executemany("INSERT OR IGNORE INTO forms VALUES (?,?,?)", forms)
db.executemany("INSERT INTO meta VALUES (?,?)", [
    ("schema_version", "1"), ("entries", str(len(entries))), ("gloss_pairs", str(len(gloss))),
    ("forms", str(len(forms))), ("source", "ECDICT basic ecdict.csv (MIT)")])
db.commit()
db.execute("PRAGMA journal_mode=DELETE")
db.execute("VACUUM")
db.execute("PRAGMA user_version=1")
db.close()
print(f"build {time.time() - t0:.1f}s")

size = os.path.getsize(DST)
with open(DST, "rb") as f:
    gz = len(gzip.compress(f.read(), 6))
print(f"dict+gloss+forms+meta 合计 {size / MB:.1f} MB | gzip {gz / MB:.1f} MB ({gz * 100 // size}%)")

db = sqlite3.connect(f"file:{DST}?mode=ro", uri=True)
print("integrity:", db.execute("PRAGMA integrity_check").fetchone()[0],
      "| rows:", {t: db.execute(f"SELECT COUNT(*) FROM {t}").fetchone()[0] for t in ("dict", "gloss", "forms", "meta")})
assert db.execute("SELECT COUNT(*) FROM dict").fetchone()[0] == len(entries)

HI = lambda p: p[:-1] + chr(ord(p[-1]) + 1)
QUERIES = {
    "Q1 word 精确(NOCASE)": ("SELECT word, translation FROM dict WHERE word = ?", ("Protocol",)),
    "Q2 word 前缀+rank": ("SELECT word FROM dict WHERE word >= ? AND word < ? ORDER BY rank LIMIT 12", ("par", HI("par"))),
    "Q2b 2 字符前缀(最大类)": ("SELECT word FROM dict WHERE word >= ? AND word < ? ORDER BY rank LIMIT 12", ("co", HI("co"))),
    "Q3 term->英文候选": ("SELECT word FROM gloss WHERE term = ? ORDER BY (frq > 0) DESC, frq, (bnc > 0) DESC, bnc LIMIT 12",
                    ("瀑布",)),
    "Q4 term 前缀": ("SELECT term FROM gloss WHERE term >= ? AND term < ? ORDER BY length(term), term LIMIT 8", ("数据", HI("数据"))),
    "Q5 form->lemma": ("SELECT lemma, kind FROM forms WHERE form = ? LIMIT 1", ("Ran",)),
}
for name, (sql, args) in QUERIES.items():
    plan = db.execute("EXPLAIN QUERY PLAN " + sql, args).fetchall()
    t1 = time.perf_counter()
    n = 0
    for _ in range(200):
        db.execute(sql, args).fetchall()
        n += 1
    bad = [p[3] for p in plan if "SCAN" in p[3].upper() and "COVERING" not in p[3].upper()]
    print(f"{name}: {(time.perf_counter() - t1) * 1000 / n:.4f} ms/次(本机) | {plan[0][3]}{' ⚠全表扫描' if bad else ''}")

print("\n--- 样例 ---")
for w in ("paradigm", "run", "ran", "Protocol", "serendipity"):
    r = db.execute("SELECT word, phonetic, collins, oxford, tag, frq, rank, substr(translation, 1, 40) FROM dict "
                   "WHERE word = ?", (w,)).fetchone()
    print(f"  {w:<11} -> {r}")
print("  ran 的原形:", db.execute(*QUERIES["Q5 form->lemma"]).fetchone())
for t in ("瀑布", "老师", "手机", "能源", "漂亮"):
    print(f"  {t} ->", [r[0] for r in db.execute(*QUERIES["Q3 term->英文候选"]).fetchall()] if False else
          [r[0] for r in db.execute("SELECT word FROM gloss WHERE term = ? ORDER BY (frq > 0) DESC, frq, (bnc > 0) DESC, bnc "
                                   "LIMIT 6", (t,)).fetchall()],
          "| +的:", [r[0] for r in db.execute(
              "SELECT word FROM gloss WHERE term = ? ORDER BY (frq > 0) DESC, frq LIMIT 3", (t + "的",)).fetchall()])
print("  前缀 par:", [r[0] for r in db.execute(*QUERIES["Q2 word 前缀+rank"]).fetchall()])
print("  前缀 co (LIMIT 12):", [r[0] for r in db.execute(*QUERIES["Q2b 2 字符前缀(最大类)"]).fetchall()])
print("  co 前缀范围内的行数:", db.execute("SELECT COUNT(*) FROM dict WHERE word >= ? AND word < ?", ("co", HI("co"))).fetchone()[0])
db.close()
