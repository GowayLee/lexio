#!/usr/bin/env python3
"""主库表结构体积探针：同样 11 列，用不同表结构/索引建库，比较体积与可压缩性。

A 基线: 无类型列 + 独立 NOCASE 索引（measure.py 的做法）
B:     WITHOUT ROWID，word 本身做主键(COLLATE NOCASE)，不再建独立索引；带整数 id 供倒排表引用
C:     B 的基础上去掉 exchange 原始列（词形变化已单独蒸馏成 forms 表）与全空的 pos 列 —— MVP 推荐结构

用法: python3 -I schema_probe.py <ecdict_full.db> <输出目录>
"""
import gzip
import lzma
import os
import sqlite3
import sys
import time

SRC, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
MB = 1024 * 1024
COLS = "word, phonetic, definition, translation, pos, collins, oxford, tag, bnc, frq, exchange"


def build(name, ddl, select, insert):
    path = os.path.join(OUT, f"schema_{name}.db")
    if os.path.exists(path):
        os.remove(path)
    t0 = time.time()
    db = sqlite3.connect(path)
    db.executescript(f"PRAGMA journal_mode=OFF; PRAGMA synchronous=OFF; PRAGMA page_size=4096; {ddl}")
    src = sqlite3.connect(f"file:{SRC}?mode=ro", uri=True)
    db.execute("BEGIN")
    db.executemany(insert, src.execute(select))
    db.commit()
    db.execute("VACUUM")
    db.execute("PRAGMA journal_mode=DELETE")
    db.close()
    src.close()
    size = os.path.getsize(path) / MB
    with open(path, "rb") as f:
        raw = f.read()
    gz = len(gzip.compress(raw, 6)) / MB
    xz = len(lzma.compress(raw, preset=6)) / MB
    print(f"[{name}] 体积 {size:6.1f} MB | gzip {gz:5.1f} MB | xz {xz:5.1f} MB | 建库 {time.time() - t0:.1f}s")
    # 查询自检: 精确 / 前缀 / id 反查
    db = sqlite3.connect(f"file:{path}?mode=ro", uri=True)
    for q in ("SELECT word, translation FROM dict WHERE word = ? COLLATE NOCASE",
              "SELECT word FROM dict WHERE word >= ? COLLATE NOCASE AND word < ? COLLATE NOCASE LIMIT 20"):
        t1 = time.perf_counter()
        n = 0
        for w in ("paradigm", "Protocol", "run", "zzzzqqqq", "hello-world"):
            args = (w, w[:-1] + chr(ord(w[-1]) + 1)) if ">=" in q else (w,)
            db.execute(q, args).fetchall()
            n += 1
        print(f"    {'前缀' if '>=' in q else '精确'}查询 {(time.perf_counter() - t1) * 1000 / n:.3f} ms/次(本机)")
    try:
        r = db.execute("SELECT id FROM dict WHERE word = 'paradigm' COLLATE NOCASE").fetchone()
    except sqlite3.OperationalError:
        r = db.execute("SELECT rowid FROM dict WHERE word = 'paradigm' COLLATE NOCASE").fetchone()
    print(f"    paradigm 的 id/rowid = {r[0] if r else None}")
    print(f"    EXPLAIN 精确查询是否用索引: "
          f"{db.execute('EXPLAIN QUERY PLAN SELECT translation FROM dict WHERE word = ? COLLATE NOCASE', ('x',)).fetchall()[0][3]}")
    db.close()
    return r


src = sqlite3.connect(f"file:{SRC}?mode=ro", uri=True)
print(f"pos 非空: {src.execute(chr(83)+'ELECT COUNT(*) FROM dict WHERE pos != chr(39)+chr(39)').fetchone()[0]}"
      if False else f"pos 非空: {src.execute('SELECT COUNT(*) FROM dict WHERE pos > ?', ('',)).fetchone()[0]}")
print(f"word 总字节: {src.execute('SELECT SUM(LENGTH(word)) FROM dict').fetchone()[0] / MB:.1f} MB   "
      f"exchange 总字节: {src.execute('SELECT SUM(LENGTH(exchange)) FROM dict').fetchone()[0] / MB:.1f} MB   "
      f"definition 总字节: {src.execute('SELECT SUM(LENGTH(definition)) FROM dict').fetchone()[0] / MB:.1f} MB")
print(f"SQLite {sqlite3.sqlite_version}")
src.close()

TYPED = ("word TEXT NOT NULL, phonetic TEXT NOT NULL DEFAULT '', definition TEXT NOT NULL DEFAULT '', "
         "translation TEXT NOT NULL DEFAULT '', pos TEXT NOT NULL DEFAULT '', collins INTEGER NOT NULL DEFAULT 0, "
         "oxford INTEGER NOT NULL DEFAULT 0, tag TEXT NOT NULL DEFAULT '', bnc INTEGER NOT NULL DEFAULT 0, "
         "frq INTEGER NOT NULL DEFAULT 0, exchange TEXT NOT NULL DEFAULT ''")

build("A_baseline",
      f"CREATE TABLE dict ({TYPED}); CREATE INDEX idx_word ON dict(word COLLATE NOCASE);",
      f"SELECT {COLS} FROM dict",
      f"INSERT INTO dict VALUES ({','.join('?' * 11)})")

WR = (f"CREATE TABLE dict (word TEXT PRIMARY KEY COLLATE NOCASE, id INTEGER NOT NULL, phonetic TEXT NOT NULL "
      "DEFAULT '', definition TEXT NOT NULL DEFAULT '', translation TEXT NOT NULL DEFAULT '', "
      "pos TEXT NOT NULL DEFAULT '', collins INTEGER NOT NULL DEFAULT 0, oxford INTEGER NOT NULL DEFAULT 0, "
      "tag TEXT NOT NULL DEFAULT '', bnc INTEGER NOT NULL DEFAULT 0, frq INTEGER NOT NULL DEFAULT 0, "
      "exchange TEXT NOT NULL DEFAULT '') WITHOUT ROWID;")
build("B_withoutrowid", WR,
      f"SELECT word, rowid, phonetic, definition, translation, pos, collins, oxford, tag, bnc, frq, exchange "
      "FROM dict ORDER BY word COLLATE NOCASE",
      "INSERT INTO dict VALUES (" + ",".join("?" * 12) + ")")

WR_C = WR.replace(", exchange TEXT NOT NULL DEFAULT ''", "").replace("pos TEXT NOT NULL DEFAULT '', ", "")
build("C_withoutrowid_lean", WR_C,   # 去掉 exchange(已蒸馏成 forms 表) 与全空的 pos 列
      "SELECT word, rowid, phonetic, definition, translation, collins, oxford, tag, bnc, frq "
      "FROM dict ORDER BY word COLLATE NOCASE",
      "INSERT INTO dict VALUES (" + ",".join("?" * 10) + ")")
