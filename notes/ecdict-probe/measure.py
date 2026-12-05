#!/usr/bin/env python3
"""ECDICT 体积/字段探针：CSV -> SQLite，统计字段分布并测量查询耗时。

用法: python3 -I measure.py <ecdict.csv> <输出目录>
"""
import csv
import os
import sqlite3
import sys
import time
from collections import Counter

csv_path, out_dir = sys.argv[1], sys.argv[2]
os.makedirs(out_dir, exist_ok=True)

COLS = ["word", "sw", "phonetic", "definition", "translation", "pos", "collins",
        "oxford", "tag", "bnc", "frq", "exchange", "detail", "audio"]
KEEP = ["word", "phonetic", "definition", "translation", "pos", "collins",
        "oxford", "tag", "bnc", "frq", "exchange"]


def to_int(v):
    return int(v) if v.isdigit() else 0


def main():
    t0 = time.time()
    full_path = os.path.join(out_dir, "ecdict_full.db")
    slim_path = os.path.join(out_dir, "ecdict_slim.db")
    for p in (full_path, slim_path):
        if os.path.exists(p):
            os.remove(p)

    cols = ", ".join(KEEP)
    ph = ", ".join(["?"] * len(KEEP))
    create = (f"CREATE TABLE dict ({cols});"
              " CREATE INDEX idx_word ON dict(word COLLATE NOCASE);")
    full = sqlite3.connect(full_path)
    slim = sqlite3.connect(slim_path)
    full.executescript("PRAGMA journal_mode=OFF; PRAGMA synchronous=OFF;" + create)
    slim.executescript("PRAGMA journal_mode=OFF; PRAGMA synchronous=OFF;" + create)

    stats = Counter()
    collins_dist = Counter()
    oxford_dist = Counter()
    tag_counter = Counter()
    ex_types = Counter()
    frq_vals, bnc_vals = [], []
    lens = Counter()
    n = 0
    with open(csv_path, newline="", encoding="utf-8") as f:
        reader = csv.reader(f)
        header = next(reader)
        print("header:", header)
        idx = {c: header.index(c) for c in COLS if c in header}
        full.execute("BEGIN")
        slim.execute("BEGIN")
        for row in reader:
            if len(row) < len(header):
                stats["short_row"] += 1
                continue
            g = lambda c: row[idx[c]] if c in idx else ""
            rec = [g("word"), g("phonetic"), g("definition"), g("translation"), g("pos"),
                   to_int(g("collins")), to_int(g("oxford")), g("tag"),
                   to_int(g("bnc")), to_int(g("frq")), g("exchange")]
            n += 1
            full.execute(f"INSERT INTO dict VALUES ({ph})", rec)
            collins, oxford, tag = rec[5], rec[6], rec[7]
            bnc, frq = rec[8], rec[9]
            collins_dist[collins] += 1
            oxford_dist[oxford] += 1
            if rec[1]:
                stats["has_phonetic"] += 1
            if rec[2]:
                stats["has_definition"] += 1
            if rec[3]:
                stats["has_translation"] += 1
            if tag:
                stats["has_tag"] += 1
                for t in tag.split():
                    tag_counter[t] += 1
            if rec[10]:
                stats["has_exchange"] += 1
                for part in rec[10].split("/"):
                    ex_types[part.split(":")[0]] += 1
            if frq:
                frq_vals.append(frq)
            if bnc:
                bnc_vals.append(bnc)
            # 精简版: 有任一"质量信号"的词条
            if collins > 0 or oxford == 1 or tag or (frq and frq <= 30000) or (bnc and bnc <= 30000):
                stats["slim_rows"] += 1
                slim.execute(f"INSERT INTO dict VALUES ({ph})", rec)
            if len(rec[3]) <= 21 * 3 and rec[3]:
                stats["translation_le_63bytes"] += 1
        full.commit()
        slim.commit()
    for conn in (full, slim):
        conn.execute("PRAGMA journal_mode=DELETE")
        conn.execute("VACUUM")
        conn.close()

    def sz(p):
        return os.path.getsize(p) / 1024 / 1024

    print(f"rows={n}  build_time={time.time() - t0:.1f}s")
    print(f"full.db = {sz(full_path):.1f} MB   slim.db = {sz(slim_path):.1f} MB ({stats['slim_rows']} rows)")
    print(f"csv     = {sz(csv_path):.1f} MB")
    for k in ("has_phonetic", "has_definition", "has_translation", "has_tag", "has_exchange",
              "translation_le_63bytes", "short_row"):
        print(f"  {k}: {stats[k]} ({stats[k] * 100.0 / n:.1f}%)")
    print("collins dist:", dict(sorted(collins_dist.items())))
    print("oxford dist:", dict(sorted(oxford_dist.items())))
    print("tag top:", tag_counter.most_common(16))
    print("exchange types:", dict(ex_types))
    frq_vals.sort()
    bnc_vals.sort()
    print(f"frq present={len(frq_vals)} min={frq_vals[0]} max={frq_vals[-1]}; "
          f"bnc present={len(bnc_vals)} min={bnc_vals[0]} max={bnc_vals[-1]}")

    # 查询耗时（本机 SSD，仅量级参考）
    con = sqlite3.connect(full_path)
    words = ["paradigm", "serendipity", "run", "Protocol", "waterfall", "zzzzqqqq", "hello-world"]
    t = time.perf_counter()
    for w in words:
        con.execute("SELECT word, translation FROM dict WHERE word = ? COLLATE NOCASE", (w,)).fetchone()
    dt = (time.perf_counter() - t) * 1000
    print(f"exact lookup: {dt / len(words):.3f} ms/query avg (host)")
    t = time.perf_counter()
    for w in ("para", "ser", "qu", "xy", "con"):
        rows = con.execute(
            "SELECT word FROM dict WHERE word >= ? COLLATE NOCASE AND word < ? COLLATE NOCASE LIMIT 20",
            (w, w[:-1] + chr(ord(w[-1]) + 1))).fetchall()
    dt = (time.perf_counter() - t) * 1000
    print(f"prefix lookup: {dt / 5:.3f} ms/query avg (host)")
    for w in ("paradigm", "serendipity"):
        r = con.execute("SELECT * FROM dict WHERE word = ?", (w,)).fetchone()
        print("sample", w, "->", [str(x)[:70] for x in r])
    con.close()


if __name__ == "__main__":
    main()
