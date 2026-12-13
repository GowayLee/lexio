#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""比对设备端查询层的输出与桌面参照实现（oracle_query.py）。

设备端（查询自检页）把每个对照用例的结果 JSON 做 base64 后分块打到 hilog（tag Lexio）：
    repo_dump_begin <用例id> <分块数>
    repo_dump_chunk <用例id> <序号> <分块>
    repo_dump_end <用例id>
把 hilog 存成文件后跑本脚本：
    python3 -I compare_dump.py <ecdict.db> <dump_cases.json> <hilog.txt> [--max 20]

逐用例深比对（键顺序无关，数组顺序有关）。全部一致退出码 0，否则 1。
只依赖 Python 3 标准库；hilog 文件是设备导出的普通文本。
"""
import argparse
import base64
import json
from pathlib import Path
import re
import sys

SCRIPT_DIR = str(Path(__file__).resolve().parent)
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)
import oracle_query as oq  # noqa: E402 -- 脚本可从任意工作目录通过 python3 -I 直接调用

BEGIN_RE = re.compile(r"repo_dump_begin\s+(\S+)\s+(\d+)")
CHUNK_RE = re.compile(r"repo_dump_chunk\s+(\S+)\s+(\d+)\s+(\S+)")
END_RE = re.compile(r"repo_dump_end\s+(\S+)")
SKIP_KEYS = set()  # 需要忽略的键（例如设备上无法稳定得到的字段），默认无


def parse_hilog(path):
    """还原每个用例的 JSON；同一 id 出现多次取最后一次完整的。"""
    begins, chunks, done = {}, {}, {}
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            m = BEGIN_RE.search(line)
            if m:
                begins[m.group(1)] = int(m.group(2))
                chunks[m.group(1)] = {}
                done.pop(m.group(1), None)
                continue
            m = CHUNK_RE.search(line)
            if m:
                chunks.setdefault(m.group(1), {})[int(m.group(2))] = m.group(3)
                continue
            m = END_RE.search(line)
            if m:
                done[m.group(1)] = True
    results, broken = {}, {}
    for cid in done:
        total = begins.get(cid, -1)
        parts = chunks.get(cid, {})
        if total < 1 or len(parts) != total or any(i not in parts for i in range(total)):
            broken[cid] = f"分块不完整：声明 {total} 块，收到 {sorted(parts)}"
            continue
        raw = base64.b64decode("".join(parts[i] for i in range(total)) + "===").decode("utf-8")
        try:
            results[cid] = json.loads(raw)
        except Exception as e:  # noqa: BLE001
            broken[cid] = f"JSON 解析失败：{e}"
    return results, broken, sorted(set(begins) - set(done))


def diff(path, exp, act, out):
    """递归找差异，最多收集 12 条。"""
    if len(out) >= 12:
        return
    if isinstance(exp, dict) and isinstance(act, dict):
        for k in sorted(set(exp) | set(act)):
            if k in SKIP_KEYS:
                continue
            if k not in exp:
                out.append(f"{path}.{k}: 参照实现没有这个键，设备端有 {act[k]!r}")
            elif k not in act:
                out.append(f"{path}.{k}: 设备端缺这个键，参照为 {exp[k]!r}")
            else:
                diff(f"{path}.{k}", exp[k], act[k], out)
    elif isinstance(exp, list) and isinstance(act, list):
        if len(exp) != len(act):
            out.append(f"{path}: 长度 参照 {len(exp)} vs 设备 {len(act)}"
                       f"（参照多出 {[x for x in exp[len(act):]][:3]!r}，设备多出 {[x for x in act[len(exp):]][:3]!r}）")
        for i, (e, a) in enumerate(zip(exp, act)):
            diff(f"{path}[{i}]", e, a, out)
    elif exp != act or type(exp) is not type(act):
        out.append(f"{path}: 参照 {exp!r} vs 设备 {act!r}")


def main():
    parser = argparse.ArgumentParser(description="比对设备端查询层输出与 oracle_query.py 参照实现")
    parser.add_argument("db_path", help="ecdict.db 路径")
    parser.add_argument("cases_path", help="dump_cases.json 路径")
    parser.add_argument("hilog_path", help="设备导出的 hilog 文本路径")
    parser.add_argument("--max", type=int, default=20, dest="max_show", help="最多展示的缺失项条数")
    parsed = parser.parse_args()
    db_path, cases_path, hilog_path, max_show = (
        parsed.db_path,
        parsed.cases_path,
        parsed.hilog_path,
        parsed.max_show,
    )
    oracle = oq.Oracle(db_path)
    cases = oq.load_cases(cases_path)
    results, broken, unfinished = parse_hilog(hilog_path)

    total = ok = 0
    missing, mismatched = [], []
    for kind in ("lookup", "view", "home", "resolve"):
        for c in cases.get(kind, []):
            cid = c["id"]
            total += 1
            if cid not in results:
                missing.append(f"{cid}（{kind}，未输出{'，' + broken[cid] if cid in broken else ''}）")
                continue
            exp = oq.run_case(oracle, kind, c)
            act = results[cid]
            out = []
            diff(cid, exp, act, out)
            if out:
                mismatched.append(cid)
                print(f"✗ {cid}（{kind}: {oq.case_text(c)[:30] if kind == 'resolve' else c['in']!r}）")
                for line in out:
                    print(f"    {line}")
            else:
                ok += 1
    print(f"\n对照用例 {total} 条：一致 {ok}，不一致 {len(mismatched)}，缺失 {len(missing)}")
    for m in missing[:max_show]:
        print(f"  缺失 {m}")
    if unfinished:
        print(f"  只有 begin 没有 end 的 id: {unfinished[:max_show]}")
    print("结论：" + ("全部一致 ✅" if ok == total else "存在差异 ❌"))
    return 0 if ok == total else 1


if __name__ == "__main__":
    sys.exit(main())
