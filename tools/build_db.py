#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Lexio 词库构建脚本：直接读 ECDICT 基础版 ecdict.csv，产出 App 可用的 ecdict.db（dict/gloss/forms/meta 四表）。

表结构、rank 计算、gloss rich 层判定与释义切分、forms 双向生成、收尾流程与原型
notes/ecdict-probe/schema_final_probe.py 一致（原型读 measure.py 生成的中间库，本脚本直接解析 CSV）。
在原型基础上有三处增强（手册 6.3 标注"增强"的条目，以本脚本为准）:
1. 音标清洗增强: 反斜杠串 -> ɜː；є/й/\\ue143/^ 等非标准字符替换；重音符（' ˊ ´ ʹ ’）统一为 ˈ。
2. forms 同一 (变化形, 原形) 的多个类型合并为多值 kind（如 "过去式/过去分词"），
   meta.forms 记录去重后的实际行数（原型记的是去重前生成对数）。
3. 中文前缀 Q4 自检 SQL 与手册 8.4 同步: DISTINCT 去重且排除输入词本身。

用法（在任意目录执行，不要 cd 进数据目录；ecdict.csv 属不可信下载的数据）:
    python3 -I build_db.py <ecdict.csv 路径> <输出 .db 路径>

行为要点:
- 输出文件已存在时先删除；先写 <输出>.tmp 再原子 rename，任何失败都不留半成品。
- 内置自检（行数、integrity_check、手册 8 节 Q1-Q5 的查询计划必须走主键/索引），
  任何一项失败即删除输出并以非零码退出。
- 只用 Python 3 标准库。
"""
import csv
import gzip
import hashlib
import os
import re
import sqlite3
import sys
import time

MB = 1024 * 1024

# ---------------------------------------------------------------------------
# 清洗规则常量（与 schema_final_probe.py 逐字一致，勿改）
# ---------------------------------------------------------------------------
LINE_SEP = re.compile(r"\\n|\n|\\r|\r")              # 字面量与真实换行都算分隔
POS_PREFIX = re.compile(r"^[a-zA-Z]{1,5}\.\s*")      # 中文释义行的词性前缀，如 "n. "
TERM_SEP = re.compile(r"[,，、;；/]")                 # 释义词分隔符
PAREN = re.compile(r"[（(][^（）()]*[）)]")           # 括号补语
TRAIL = re.compile(r"[。．.，,、；;：:\s]+$")          # 首尾标点
CJK = re.compile(r"[\u4e00-\u9fff]")
EX_CODE_1 = re.compile(r"(?:^|/)1:([pid3srt])")       # exchange 里变化形词条的类型码（多码时取首个）
KIND = {"p": "过去式", "i": "现在分词", "d": "过去分词", "3": "第三人称单数",
        "s": "复数", "r": "比较级", "t": "最高级"}
# 同形多类型合并进 kind 列时的连接顺序（手册 6.3.5；复数排在第三人称单数之前，
# 与验收期望 studies -> "复数/第三人称单数"、walked -> "过去式/过去分词" 一致）
KIND_ORDER = ["过去式", "现在分词", "过去分词", "复数", "第三人称单数", "比较级", "最高级"]
# form 主键是 NOCASE（仅折叠 ASCII 大小写），分组时用同一折叠口径
NOCASE_FOLD = str.maketrans({chr(c): chr(c + 32) for c in range(ord("A"), ord("Z") + 1)})
# 音标清洗（增强）：ECDICT 里 ɜː 被编码成一串反斜杠（可带冒号），如 converter 的 kәn'v\\:tә(r)
BACKSLASH_FIX = re.compile(r"\\+:?")
# 音标字符替换（增强版，取代原型的 5 项映射）: ^ 是 ɡ；є/й/\\ue143 是 𝘐 的脏写法；
# ε/є 都应为开音 e（ɛ）；重音符 ' ˊ ´ ʹ ’ 全部统一为 ˈ (U+02C8)。
PHONETIC_FIX = str.maketrans({
    "ә": "ə", "ε": "ɛ", "є": "ɛ", "Α": "ɑ", "З": "ʒ", "χ": "ʃ",
    "й": "ɪ", "\ue143": "ɪ", "^": "ɡ",
    "'": "ˈ", "ˊ": "ˈ", "´": "ˈ", "ʹ": "ˈ", "’": "ˈ",
})

# ecdict.csv 全部列（sw 在基础版可能不存在，按下标映射时容错）
CSV_COLS = ["word", "sw", "phonetic", "definition", "translation", "pos", "collins",
            "oxford", "tag", "bnc", "frq", "exchange", "detail", "audio"]

# 手册 6.4 的期望数字，用于 ±10% 对账（超出 ±10% 判定失败）
EXPECTED = {"dict": 770611, "gloss": 431334, "forms": 68266, "meta": 5}


def to_int(v):
    """与 measure.py 相同的整数口径：非纯数字一律按 0。"""
    return int(v) if v.isdigit() else 0


def unescape(s):
    """字面量 \\n / \\r（及真实换行）-> 真实换行；行首尾去空白；丢弃空行。"""
    return "\n".join(ln.strip() for ln in LINE_SEP.split(s or "") if ln.strip())


def clean_phonetic(p):
    """音标清洗（手册 6.3.2，增强版）: 去首尾空白 -> 去前导逗号 -> 反斜杠串转 ɜː ->
    字符替换与重音符统一为 ˈ。旧式 DJ 音标体系（ai/ou/i: 等）原样保留，多读音原样保留。"""
    return BACKSLASH_FIX.sub("ɜː", (p or "").strip().lstrip(",，")).translate(PHONETIC_FIX).strip()


def terms_of(translation):
    """中文释义 -> 检索词列表：按行拆 -> 去词性前缀 -> 切分 -> 去括号补语与尾标点，
    保留含至少一个汉字且长度 <= 10 的词，条内去重。"""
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
    """rank 排序键：(柯林斯星级降序, 牛津降序, 有考试标签, 词频非零且升序,
    BNC 非零且升序, 有音标, 词目)，越靠前 rank 越小（越常见）。"""
    return (-co, -ox, 0 if tag else 1, frq if frq > 0 else 10 ** 9,
            bnc if bnc > 0 else 10 ** 9, 0 if ph else 1, w.lower())


def rich(co, ox, tag, bnc, frq, ph):
    """gloss rich 层判定：有音标，或有任一质量标记。"""
    return bool(ph) or co >= 1 or ox == 1 or bool(tag) or 1 <= frq <= 30000 or 1 <= bnc <= 30000


# ---------------------------------------------------------------------------
# 读取 CSV
# ---------------------------------------------------------------------------

def load_entries(csv_path):
    """解析 ecdict.csv -> 清洗后的词条列表。

    返回 (entries, short_rows)。entries 元组结构:
    (word, phonetic, definition, translation, collins, oxford, tag, bnc, frq, exchange)
    """
    entries, short = [], 0
    with open(csv_path, newline="", encoding="utf-8") as f:
        reader = csv.reader(f)
        header = next(reader)
        idx = {c: header.index(c) for c in CSV_COLS if c in header}
        for must in ("word", "phonetic", "definition", "translation", "collins",
                     "oxford", "tag", "bnc", "frq", "exchange"):
            if must not in idx:
                raise RuntimeError(f"CSV 缺少必需列 {must!r}，表头为: {header}")
        word_col = idx["word"]
        phonetic_col = idx["phonetic"]
        definition_col = idx["definition"]
        translation_col = idx["translation"]
        collins_col = idx["collins"]
        oxford_col = idx["oxford"]
        tag_col = idx["tag"]
        bnc_col = idx["bnc"]
        frq_col = idx["frq"]
        exchange_col = idx["exchange"]
        for i, row in enumerate(reader):
            if i % 100000 == 0:
                print(f"  已读取 {i} 行...", flush=True)
            if len(row) < len(header):   # 短行丢弃（与原型管线一致；实测本数据为 0 行）
                short += 1
                continue
            w = row[word_col].strip()
            if not w:
                continue
            entries.append((
                w,
                clean_phonetic(row[phonetic_col]),
                unescape(row[definition_col]),
                unescape(row[translation_col]),
                to_int(row[collins_col]),
                to_int(row[oxford_col]),
                row[tag_col].strip(),
                to_int(row[bnc_col]),
                to_int(row[frq_col]),
                row[exchange_col].strip(),
            ))
    return entries, short


# ---------------------------------------------------------------------------
# 建库
# ---------------------------------------------------------------------------

def build(csv_path, dst):
    """完整建库流程。返回 {"dict": int, "gloss": int, "forms_stored": int}。"""
    t0 = time.time()
    entries, short = load_entries(csv_path)
    print(f"CSV 解析完成: {len(entries)} 条有效词条（短行丢弃 {short}），耗时 {time.time() - t0:.1f}s", flush=True)
    if not entries:
        raise RuntimeError("CSV 中没有解析到任何词条，拒绝建库")

    # rank：全序排序后从 1 编号；随后按主键顺序插入（WITHOUT ROWID 的 B-tree 最紧凑）
    entries.sort(key=lambda e: rank_key(e[0], e[1], e[4], e[5], e[6], e[7], e[8]))
    rank = {e[0].lower(): i + 1 for i, e in enumerate(entries)}
    entries.sort(key=lambda e: e[0].lower())

    db = sqlite3.connect(dst)
    try:
        db.executescript("""
PRAGMA journal_mode=OFF; PRAGMA synchronous=OFF; PRAGMA page_size=4096;
CREATE TABLE dict (
  word TEXT PRIMARY KEY COLLATE NOCASE, phonetic TEXT NOT NULL DEFAULT '',
  definition TEXT NOT NULL DEFAULT '', translation TEXT NOT NULL DEFAULT '',
  exchange TEXT NOT NULL DEFAULT '', collins INTEGER NOT NULL DEFAULT 0,
  oxford INTEGER NOT NULL DEFAULT 0, tag TEXT NOT NULL DEFAULT '',
  bnc INTEGER NOT NULL DEFAULT 0, frq INTEGER NOT NULL DEFAULT 0,
  rank INTEGER NOT NULL
) WITHOUT ROWID;
CREATE TABLE gloss (term TEXT NOT NULL, word TEXT NOT NULL, frq INTEGER NOT NULL DEFAULT 0,
  bnc INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (term, word)) WITHOUT ROWID;
CREATE TABLE forms (form TEXT NOT NULL COLLATE NOCASE, lemma TEXT NOT NULL,
  kind TEXT NOT NULL DEFAULT '', PRIMARY KEY (form, lemma)) WITHOUT ROWID;
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
""")
        db.execute("BEGIN")

        # ---- dict ----
        db.executemany(
            "INSERT INTO dict VALUES (?,?,?,?,?,?,?,?,?,?,?)",
            ((w, ph, df, tr, ex, co, ox, tag, bnc, frq, rank[w.lower()])
             for (w, ph, df, tr, co, ox, tag, bnc, frq, ex) in entries))

        # ---- gloss（rich 层）：中文释义词 -> 英文词，自包含词频 ----
        gloss = set()
        for (w, ph, df, tr, co, ox, tag, bnc, frq, ex) in entries:
            if rich(co, ox, tag, bnc, frq, ph):
                gloss.update((t, w, frq, bnc) for t in terms_of(tr))
        db.executemany("INSERT OR IGNORE INTO gloss VALUES (?,?,?,?)", sorted(gloss))
        print(f"gloss 倒排对 {len(gloss)}", flush=True)

        # ---- forms：exchange 双向生成（变化形 -> 原形）；同组多类型合并为多值 kind（增强） ----
        groups = {}   # (form 的 NOCASE 折叠, lemma) -> [form 首次出现的写法, {该组的全部类型}]

        def add_pair(form, lemma, kind):
            key = (form.translate(NOCASE_FOLD), lemma)   # 与主键 NOCASE 口径一致
            g = groups.get(key)
            if g is None:
                groups[key] = g = [form, set()]
            g[1].add(kind)

        for (w, ph, df, tr, co, ox, tag, bnc, frq, ex) in entries:
            if not ex:
                continue
            lemma, kinds = None, {}
            for part in ex.split("/"):
                if ":" in part:
                    k, v = part.split(":", 1)
                    k, v = k.strip(), v.strip()
                    if k == "0" and v:
                        lemma = v          # 变化形词条：0: 指回原形
                    elif k in KIND and v:
                        kinds[k] = v       # 原形词条：各变化形
            if lemma and lemma.lower() != w.lower():
                m = EX_CODE_1.search(ex)
                add_pair(w, lemma, KIND.get(m.group(1), "") if m else "")
            for k, v in kinds.items():
                add_pair(v, w, KIND[k])
        rows = sorted((g[0], key[1], "/".join(k for k in KIND_ORDER if k in g[1]))
                      for key, g in groups.items())
        db.executemany("INSERT INTO forms VALUES (?,?,?)", rows)
        print(f"forms 词形 {len(rows)} 行（同组多类型已合并）", flush=True)

        # ---- meta（5 键；forms 记录去重后的实际行数；不写 built_at 以保证产物可复现） ----
        db.executemany("INSERT INTO meta VALUES (?,?)", [
            ("schema_version", "1"), ("entries", str(len(entries))),
            ("gloss_pairs", str(len(gloss))), ("forms", str(len(rows))),
            ("source", "ECDICT basic ecdict.csv (MIT)")])

        db.commit()
        forms_stored = db.execute("SELECT COUNT(*) FROM forms").fetchone()[0]
        if forms_stored != len(rows):
            raise RuntimeError(f"forms 落库 {forms_stored} 行 != 分组结果 {len(rows)} 行")
        # ---- 收尾：产物不带 -wal/-shm、整理、版本号（与原型同序） ----
        db.execute("PRAGMA journal_mode=DELETE")
        db.execute("VACUUM")
        db.execute("PRAGMA user_version=1")
    finally:
        db.close()
    print(f"建库完成，耗时 {time.time() - t0:.1f}s", flush=True)
    return {"dict": len(entries), "gloss": len(gloss), "forms_stored": forms_stored}


# ---------------------------------------------------------------------------
# 自检
# ---------------------------------------------------------------------------

# 手册 8 节的 Q1-Q5（?1 -> ? 形式，参数语义不变）
def hi(prefix):
    """前缀范围上界：前缀末字符码点 +1。"""
    return prefix[:-1] + chr(ord(prefix[-1]) + 1)


QUERIES = [
    ("Q1 word 精确",
     "SELECT word, phonetic, definition, translation, exchange, collins, oxford, tag, bnc, frq, rank "
     "FROM dict WHERE word = ? LIMIT 1", ("protocol",)),
    ("Q2 word 前缀+rank",
     "SELECT word, phonetic, translation, rank FROM dict "
     "WHERE word >= ? AND word < ? ORDER BY rank LIMIT 12", ("par", hi("par"))),
    ("Q3 中文反查",
     "SELECT word FROM gloss WHERE term = ? "
     "ORDER BY (frq > 0) DESC, frq, (bnc > 0) DESC, bnc LIMIT 12", ("老师",)),
    ("Q4 中文前缀",
     "SELECT DISTINCT term FROM gloss WHERE term >= ? AND term < ? AND term != ? "
     "ORDER BY length(term), term LIMIT 8", ("数据", hi("数据"), "数据")),
    ("Q5 词形回退",
     "SELECT lemma, kind FROM forms WHERE form = ?", ("ran",)),
]


def check_plans(db):
    """Q1-Q5 的 EXPLAIN QUERY PLAN：必须全走主键/索引，不允许全表 SCAN。失败返回错误列表。"""
    errors = []
    for name, sql, args in QUERIES:
        plan = db.execute("EXPLAIN QUERY PLAN " + sql, args).fetchall()
        detail = " | ".join(p[3] for p in plan)
        scan_bad = [p[3] for p in plan if "SCAN" in p[3].upper() and "COVERING" not in p[3].upper()]
        uses_index = any(("USING PRIMARY KEY" in p[3]) or ("USING INDEX" in p[3]) for p in plan)
        if scan_bad or not uses_index:
            errors.append(f"{name} 查询计划不合格: {detail}")
        print(f"  {name}: {detail}", flush=True)
    return errors


def verify(dst, want):
    """对成品库做全部自检。返回错误列表（空即通过）。"""
    errors = []
    for suffix in ("-wal", "-shm", "-journal"):
        if os.path.exists(dst + suffix):
            errors.append(f"收尾后仍残留 {dst + suffix}（journal_mode 未收敛为 DELETE）")
    db = sqlite3.connect(f"file:{dst}?mode=ro", uri=True)
    try:
        integrity = db.execute("PRAGMA integrity_check").fetchone()[0]
        if integrity != "ok":
            errors.append(f"integrity_check 结果为 {integrity!r}，应为 'ok'")
        if db.execute("PRAGMA user_version").fetchone()[0] != 1:
            errors.append("PRAGMA user_version != 1")
        if db.execute("PRAGMA page_size").fetchone()[0] != 4096:
            errors.append("page_size != 4096")

        counts = {t: db.execute(f"SELECT COUNT(*) FROM {t}").fetchone()[0]
                  for t in ("dict", "gloss", "forms", "meta")}
        if counts["dict"] != want["dict"]:
            errors.append(f"dict 行数 {counts['dict']} != 写入数 {want['dict']}")
        if counts["gloss"] != want["gloss"]:
            errors.append(f"gloss 行数 {counts['gloss']} != 写入数 {want['gloss']}")
        if counts["forms"] != want["forms_stored"]:
            errors.append(f"forms 行数 {counts['forms']} != 去重后应存行数 {want['forms_stored']}")
        if counts["meta"] != 5:
            errors.append(f"meta 行数 {counts['meta']} != 5")

        meta = dict(db.execute("SELECT key, value FROM meta"))
        if set(meta) != {"schema_version", "entries", "gloss_pairs", "forms", "source"}:
            errors.append(f"meta 键集合异常: {sorted(meta)}")
        if meta.get("entries") != str(want["dict"]):
            errors.append(f"meta.entries({meta.get('entries')}) != 实际词条数 {want['dict']}")
        if meta.get("gloss_pairs") != str(want["gloss"]):
            errors.append(f"meta.gloss_pairs({meta.get('gloss_pairs')}) != 实际倒排对数 {want['gloss']}")
        if meta.get("forms") != str(want["forms_stored"]):
            errors.append(f"meta.forms({meta.get('forms')}) != forms 表实际行数 {want['forms_stored']}")

        # 与手册 6.4 对账（偏差超 ±10% 判定失败）
        for t, exp in EXPECTED.items():
            dev = (counts[t] - exp) / exp * 100.0
            mark = "OK" if abs(dev) <= 10 else "偏差超 ±10%"
            print(f"  {t}: {counts[t]}（期望 {exp}，{dev:+.2f}%，{mark}）", flush=True)
            if abs(dev) > 10:
                errors.append(f"{t} 行数 {counts[t]} 与手册期望 {exp} 偏差 {dev:+.1f}%，超过 ±10%")

        print("查询计划自检（Q1-Q5，必须全走主键/索引）:", flush=True)
        errors.extend(check_plans(db))
    finally:
        db.close()
    return errors


def file_report(dst):
    """体积 / 哈希报告。"""
    size = os.path.getsize(dst)
    sha = hashlib.sha256()
    with open(dst, "rb") as f:
        for chunk in iter(lambda: f.read(4 * MB), b""):
            sha.update(chunk)
    gz = 0
    with open(dst, "rb") as f:
        while True:
            chunk = f.read(8 * MB)
            if not chunk:
                break
            gz += len(gzip.compress(chunk, 6))
    print(f"文件大小: {size} 字节（{size / MB:.1f} MB）| gzip 约 {gz / MB:.1f} MB（{gz * 100 // size}%）| "
          f"sha256 {sha.hexdigest()}", flush=True)


def main():
    if len(sys.argv) != 3:
        print("用法: python3 -I build_db.py <ecdict.csv 路径> <输出 .db 路径>", file=sys.stderr)
        return 2
    csv_path, dst = sys.argv[1], sys.argv[2]
    if not os.path.isfile(csv_path):
        print(f"错误: 输入 CSV 不存在: {csv_path}", file=sys.stderr)
        return 2
    parent = os.path.dirname(os.path.abspath(dst))
    os.makedirs(parent, exist_ok=True)
    tmp = dst + ".tmp"
    for p in (tmp, tmp + "-wal", tmp + "-shm", tmp + "-journal"):
        if os.path.exists(p):
            os.remove(p)

    try:
        want = build(csv_path, tmp)
        print("开始自检...", flush=True)
        errors = verify(tmp, want)
        if errors:
            raise RuntimeError("；".join(errors))
        if os.path.exists(dst):
            os.remove(dst)          # 输出已存在时先删除，再原子落位
        os.replace(tmp, dst)
    except Exception as e:          # noqa: BLE001 —— 任何失败都清理半成品并非零退出
        print(f"建库失败: {e}", file=sys.stderr)
        for p in (tmp, tmp + "-wal", tmp + "-shm", tmp + "-journal"):
            if os.path.exists(p):
                os.remove(p)
        return 1

    print(f"自检全部通过，产物: {dst}")
    file_report(dst)
    return 0


if __name__ == "__main__":
    sys.exit(main())
