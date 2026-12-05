#!/usr/bin/env python3
"""汉→英反查可行性探针：把 ECDICT 中文释义里的同义词拆成"释义词 → 词目"倒排表，测体积与命中率。

动机: FTS 分词器是设备侧开库时注册的, 桌面预构建的 FTS 索引搬不到设备; ECDICT 释义格式规整
("n. 范例, 式样, 词形变化表"), 可在桌面端直接预构建 B-tree 倒排表, 设备端零分词器依赖。
顺带核对 exchange 字段格式, 评估"词形变化 → 原形"表的体积。

exchange 格式(样例核对): 词条是原形时 p:过去式/i:现在分词/d:过去分词/3:第三人称单数/s:复数/
r:比较级/t:最高级; 词条是变化形时 `0:原形/1:类型码`(如 ran -> 0:run/1:p)。

用法: python3 -I gloss_probe.py <ecdict_full.db> <输出目录>
"""
import os
import re
import sqlite3
import sys
import time
from collections import Counter

SRC, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)

# 列顺序: 0 rowid, 1 word, 2 translation, 3 collins, 4 oxford, 5 tag, 6 bnc, 7 frq, 8 exchange, 9 phonetic
COLS = "rowid, word, translation, collins, oxford, tag, bnc, frq, exchange, phonetic"
W, TR, CO, OX, TAG, BNC, FRQ, EX, PH = range(1, 10)

LINE_SEP = re.compile(r"\\n|\n|\\r|\r")
POS_PREFIX = re.compile(r"^[a-zA-Z]{1,5}\.\s*")
TERM_SEP = re.compile(r"[,，、;；/]")
PAREN = re.compile(r"[（(][^（）()]*[）)]")
TRAIL = re.compile(r"[。．.，,、；;：:\s]+$")
CJK = re.compile(r"[\u4e00-\u9fff]")
MAX_TERM = 10  # 超过视为解释性短语而非词
KIND = {"p": "过去式", "i": "现在分词", "d": "过去分词", "3": "第三人称单数", "s": "复数", "r": "比较级", "t": "最高级"}


def terms_of(translation):
    """释义 → 中文词列表(去重)。"""
    out, seen = [], set()
    for line in LINE_SEP.split(translation or ""):
        line = line.strip()
        if not line:
            continue
        line = POS_PREFIX.sub("", line)
        for raw in TERM_SEP.split(line):
            t = TRAIL.sub("", PAREN.sub("", raw)).strip()
            if not t or len(t) > MAX_TERM or not CJK.search(t) or t in seen:
                continue
            seen.add(t)
            out.append(t)
    return out


def quality(r):
    return (r[CO] >= 1 or r[OX] == 1 or bool(r[TAG])
            or 1 <= r[FRQ] <= 30000 or 1 <= r[BNC] <= 30000)


src = sqlite3.connect(f"file:{SRC}?mode=ro", uri=True)
t0 = time.time()
rows = src.execute(f"SELECT {COLS} FROM dict").fetchall()
meta = {r[0]: r for r in rows}
head = {}
for r in rows:
    head.setdefault(r[W].lower(), r)
print(f"rows={len(rows)} load={time.time() - t0:.1f}s")

# ---------- 释义词统计 ----------
tiers = {"quality": [], "rich": [], "all": []}
stats = Counter()
term_len = Counter()
for r in rows:
    terms = terms_of(r[TR])
    stats["entries_with_terms"] += bool(terms)
    for t in terms:
        term_len[min(len(t), 11)] += 1
    q = quality(r)
    rich = q or bool(r[PH].strip())   # 有音标的基本是真词典词条
    stats["rich_entries"] += rich
    for t in terms:
        tiers["all"].append((t, r[0]))
        if q:
            tiers["quality"].append((t, r[0]))
        if rich:
            tiers["rich"].append((t, r[0]))
print(f"\n有中文释义词的词条: {stats['entries_with_terms']} "
      f"({stats['entries_with_terms'] * 100 / len(rows):.1f}%)")
print(f"释义词长度分布(字符数:个数): {dict(sorted(term_len.items()))}")
print(f"rich 层词条数(有音标或有质量标记): {stats['rich_entries']}")

for name, pairs in tiers.items():
    path = os.path.join(OUT, f"gloss_{name}.db")
    if os.path.exists(path):
        os.remove(path)
    db = sqlite3.connect(path)
    db.executescript(
        "PRAGMA journal_mode=OFF; PRAGMA synchronous=OFF; PRAGMA page_size=4096;"
        "CREATE TABLE gloss (term TEXT NOT NULL, wid INTEGER NOT NULL, "
        "collins INTEGER NOT NULL DEFAULT 0, oxford INTEGER NOT NULL DEFAULT 0, frq INTEGER NOT NULL DEFAULT 0, "
        "PRIMARY KEY (term, wid)) WITHOUT ROWID;")
    db.execute("BEGIN")
    db.executemany(
        "INSERT OR IGNORE INTO gloss(term, wid, collins, oxford, frq) VALUES (?,?,?,?,?)",
        ((t, wid, meta[wid][CO], meta[wid][OX], meta[wid][FRQ]) for t, wid in pairs))
    db.commit()
    db.execute("VACUUM")
    n = db.execute("SELECT COUNT(*) FROM gloss").fetchone()[0]
    nd = db.execute("SELECT COUNT(DISTINCT term) FROM gloss").fetchone()[0]
    print(f"[{name}] 倒排对 {n}  去重释义词 {nd}  体积 {os.path.getsize(path) / 1024 / 1024:.2f} MB")
    db.close()

RANK = "ORDER BY collins DESC, oxford DESC, CASE WHEN frq > 0 THEN frq ELSE 99999 END ASC"


def lookup(path, term, limit=3):
    db = sqlite3.connect(f"file:{path}?mode=ro", uri=True)
    res = db.execute(f"SELECT wid, collins, frq FROM gloss WHERE term = ? {RANK}", (term,)).fetchall()
    db.close()
    top = [(meta[w][W], c, f) for w, c, f in res[:limit]]
    return len(res), top


qp, ap = (os.path.join(OUT, f"gloss_{n}.db") for n in ("quality", "all"))
print("\n--- 常用中文词 → 英文 (quality 层命中数 | all 层命中数 | quality 层 Top3: 词/柯林斯/词频) ---")
probe = ["苹果", "瀑布", "自由", "运行", "计算", "数据库", "电脑", "手机", "快乐", "学习", "学校", "时间",
         "经济", "文化", "历史", "科学", "技术", "数学", "医生", "老师", "问题", "答案", "世界", "国家",
         "市场", "管理", "发展", "环境", "能源", "食物", "水", "火", "爱", "跑", "说", "快", "漂亮",
         "勇敢", "懒惰", "全球化", "人工智能", "算法", "幸福", "悲伤", "走路", "飞机", "图书馆"]
miss_q = miss_a = 0
for t in probe:
    nq, top = lookup(qp, t)
    na, _ = lookup(ap, t)
    miss_q += nq == 0
    miss_a += na == 0
    print(f"  {t:<6} {nq:>4} | {na:>5} | {top}")
rp = os.path.join(OUT, "gloss_rich.db")
miss_r = sum(1 for t in probe if lookup(rp, t)[0] == 0)
print(f"共 {len(probe)} 词: quality 层未命中 {miss_q}, rich 层未命中 {miss_r}, all 层未命中 {miss_a}")

print("\n--- 前缀查询 (模拟输入联想) ---")
db = sqlite3.connect(f"file:{qp}?mode=ro", uri=True)
for p in ("计算", "数据", "电脑", "自"):
    hi = p[:-1] + chr(ord(p[-1]) + 1)
    t1 = time.perf_counter()
    n = db.execute(
        "SELECT COUNT(*) FROM (SELECT DISTINCT term FROM gloss WHERE term >= ? AND term < ? LIMIT 200)",
        (p, hi)).fetchone()[0]
    sample = [r[0] for r in db.execute(
        "SELECT DISTINCT term FROM gloss WHERE term >= ? AND term < ? LIMIT 8", (p, hi))]
    print(f"  {p}: 前缀词数(≤200) {n}  {(time.perf_counter() - t1) * 1000:.3f}ms(本机)  {sample}")
db.close()

print("\n--- 兜底子串查询 (all 层, LIKE 全扫, 本机量级) ---")
db = sqlite3.connect(f"file:{ap}?mode=ro", uri=True)
for s in ("瀑布", "人工智能"):
    t1 = time.perf_counter()
    n = db.execute("SELECT COUNT(DISTINCT term) FROM gloss WHERE term LIKE ?", (f"%{s}%",)).fetchone()[0]
    print(f"  %{s}%: {n} 个词  {(time.perf_counter() - t1) * 1000:.2f}ms(本机)")
db.close()

# ---------- 裁剪参数扫描: 每个释义词保留 Top-K 个词目, 释义词长度上限 ----------
print("\n--- 裁剪参数扫描 (每词保留 Top-K 词目 × 释义词长度上限) ---")


def rkey(wid):
    r = meta[wid]
    return (-r[CO], -r[OX], r[FRQ] if r[FRQ] > 0 else 99999, r[BNC] if r[BNC] > 0 else 99999, wid)


by_term = {}
for t, wid in tiers["all"]:
    by_term.setdefault(t, []).append(wid)
for lst in by_term.values():
    lst.sort(key=rkey)
for K in (6, 10, 16):
    for maxlen in (6, 8, 10):
        path = os.path.join(OUT, f"gloss_k{K}_l{maxlen}.db")
        if os.path.exists(path):
            os.remove(path)
        db = sqlite3.connect(path)
        db.executescript(
            "PRAGMA journal_mode=OFF; PRAGMA synchronous=OFF; PRAGMA page_size=4096;"
            "CREATE TABLE gloss (term TEXT NOT NULL, wid INTEGER NOT NULL, "
            "collins INTEGER NOT NULL DEFAULT 0, oxford INTEGER NOT NULL DEFAULT 0, frq INTEGER NOT NULL DEFAULT 0, "
            "PRIMARY KEY (term, wid)) WITHOUT ROWID;")
        pairs = [(t, wid) for t, lst in by_term.items() if len(t) <= maxlen for wid in lst[:K]]
        db.executemany("INSERT OR IGNORE INTO gloss(term, wid, collins, oxford, frq) VALUES (?,?,?,?,?)",
                       ((t, wid, meta[wid][CO], meta[wid][OX], meta[wid][FRQ]) for t, wid in pairs))
        db.commit()
        db.execute("VACUUM")
        db.close()
        hit = sum(1 for t in probe if any(len(t) <= maxlen for t in [t]) and by_term.get(t))
        hitq = sum(1 for t in probe if by_term.get(t) and any(quality(meta[w]) for w in by_term[t][:K]))
        print(f"  K={K:>2} maxlen={maxlen:>2}: 对数 {len(pairs):>7}  词数 {len({t for t, _ in pairs}):>6}  "
              f"体积 {os.path.getsize(path) / 1024 / 1024:5.2f} MB  探针词可查 {hit}/{len(probe)}  "
              f"Top-K 内含质量词 {hitq}/{len(probe)}")

# ---------- 词形变化 → 原形 ----------
print("\n--- 词形变化 → 原形 ---")
codes = Counter()
inflected = []            # (form, lemma, kind): 词条自身是变化形
forms_from_lemma = set()  # (form, lemma, kind): 从原形词条的变化字段推出
for r in rows:
    ex = r[EX]
    if not ex:
        continue
    lemma_ptr, kinds = None, {}
    for part in ex.split("/"):
        if ":" not in part:
            continue
        k, v = part.split(":", 1)
        k, v = k.strip(), v.strip()
        if not v:
            continue
        codes[k] += 1
        if k == "0":
            lemma_ptr = v
        elif k in KIND:
            kinds[k] = v
    if lemma_ptr and lemma_ptr.lower() != r[W].lower():
        k1 = re.search(r"(?:^|/)1:([pid3srt])", ex)
        inflected.append((r[W], lemma_ptr, KIND.get(k1.group(1), "") if k1 else ""))
    for k, v in kinds.items():
        forms_from_lemma.add((v, r[W], KIND[k]))

own = Counter()
for form, lemma, _ in inflected:
    hr = head.get(form.lower())
    own["变化形词条自身有非空释义" if hr and hr[TR].strip() else "变化形词条自身无释义"] += 1
print(f"  exchange 类型码分布: {dict(codes.most_common())}")
print(f"  带 `0:原形` 指针的变化形词条: {len(inflected)}  {dict(own)}")
no_entry = sum(1 for f, _, _ in forms_from_lemma if f.lower() not in head)
print(f"  从原形推得的变化形: {len(forms_from_lemma)}，其中在词库里没有独立词条的: {no_entry}")
allpairs = set(inflected) | forms_from_lemma
path = os.path.join(OUT, "forms.db")
if os.path.exists(path):
    os.remove(path)
db = sqlite3.connect(path)
db.executescript(
    "PRAGMA journal_mode=OFF; PRAGMA synchronous=OFF;"
    "CREATE TABLE forms (form TEXT NOT NULL, lemma TEXT NOT NULL, kind TEXT NOT NULL DEFAULT '', "
    "PRIMARY KEY (form, lemma)) WITHOUT ROWID;")
db.executemany("INSERT OR IGNORE INTO forms(form, lemma, kind) VALUES (?,?,?)", sorted(allpairs))
db.commit()
db.execute("VACUUM")
print(f"  forms 表: {len(allpairs)} 对  体积 {os.path.getsize(path) / 1024 / 1024:.2f} MB")
db.close()
