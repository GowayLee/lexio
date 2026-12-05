#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""LiteDict 查询规则的独立参照实现（手册 §8 的 8.1–8.5、8.7）。

用途：给设备端查询层（store/DictRepository.ets + text/*.ets）做独立对照。
两边对 tools/dump_cases.json 里的同一批输入各跑一遍，compare_dump.py 逐字段比对，
一致才算查询层验收通过。本脚本只依赖 Python 3 标准库，直接读 ecdict.db（只读）。

用法（在任意目录执行，不要 cd 进数据目录）：
    python3 -I oracle_query.py <ecdict.db> dump <dump_cases.json>     # 每行 "用例id<TAB>JSON"
    python3 -I oracle_query.py <ecdict.db> one <lookup|view|home> <输入>
    python3 -I oracle_query.py <ecdict.db> one resolve <文本>

注意：这里的结果对象形状是"对照用的精简形状"（只含要核对的字段），
不是 App 里的数据模型；App 侧由自检页把自己的模型转成同样的形状再输出。
"""
import json
import re
import sqlite3
import sys

# —— 8.1 归一化 ——
STRIP_CHARS = ",.;:!?'\"()[]{}<>" + "，。、；：！？“”‘’（）【】《》〈〉「」『』…·—–"
CJK_RE = re.compile(r"[\u4e00-\u9fff]")
MAX_INPUT = 64
MAX_SHARE_CHARS = 2000

# —— 8.3 / 8.4 范围上界：前缀末字符码点 + 1 ——


def hi(prefix):
    return prefix[:-1] + chr(ord(prefix[-1]) + 1)


# —— 8.4 Q3：输入词与"输入词 + 的"合并去重后统一按词频排 ——
Q3_SQL = (
    "SELECT d.word, d.phonetic, d.translation, d.rank "
    "FROM gloss g JOIN dict d ON d.word = g.word "
    "WHERE g.term IN (?, ?) GROUP BY d.word "
    "ORDER BY (MIN(CASE WHEN g.frq > 0 THEN g.frq END)) IS NULL, "
    "MIN(CASE WHEN g.frq > 0 THEN g.frq END), "
    "(MIN(CASE WHEN g.bnc > 0 THEN g.bnc END)) IS NULL, "
    "MIN(CASE WHEN g.bnc > 0 THEN g.bnc END), d.word LIMIT ?")

# —— 8.7 展示解析 ——
POS_RE = re.compile(r"^(?:comb\.form|[A-Za-z]{1,8}\.(?:/[A-Za-z]{1,8}\.)*)\s*")
TOKEN_RE = re.compile(r"[A-Za-z]+(?:['’-][A-Za-z]+)*|[\u4e00-\u9fff]+")
# 类型码顺序与 forms.kind 的多值顺序一致：过去式、现在分词、过去分词、复数、第三人称单数、比较级、最高级
CODE_ORDER = ["p", "i", "d", "s", "3", "r", "t"]
CODE_KIND = {"p": "过去式", "i": "现在分词", "d": "过去分词", "3": "第三人称单数",
             "s": "复数", "r": "比较级", "t": "最高级"}
KIND_ORDER = [CODE_KIND[c] for c in CODE_ORDER]
EXAM_TAGS = [("zk", "中考"), ("gk", "高考"), ("cet4", "四级"), ("cet6", "六级"),
             ("ky", "考研"), ("ielts", "雅思"), ("toefl", "托福"), ("gre", "GRE")]
LINK_RE = re.compile(r"https?://", re.IGNORECASE)

SUGGEST_LIMIT = 12
GLOSS_LIMIT = 12
PREFIX_LIMIT = 8
SHARE_LIMIT = 20
PHRASE_MAX = 3


def normalize_input(raw):
    """8.1：trim + 合并空白 → 去首尾标点（不剥 -；标点外侧的空白交替剥到不变）→ 截到 64 字符后再 trim。"""
    s = re.sub(r"\s+", " ", raw).strip()
    while True:
        t = s.strip(STRIP_CHARS).strip()
        if t == s:
            break
        s = t
    if len(s) > MAX_INPUT:
        s = re.sub(r"\s+", " ", s[:MAX_INPUT]).strip()
    return s


def is_chinese(s):
    return CJK_RE.search(s) is not None


def first_line(text):
    for line in (text or "").split("\n"):
        if line.strip():
            return line.strip()
    return ""


def one_line_gloss(translation, definition):
    """8.6：translation 第一行，为空取 definition 第一行。"""
    return first_line(translation) or first_line(definition)


def split_pos(line):
    """8.7：返回 (词性列, 正文)。前缀后必须有正文，否则整行当无前缀。"""
    m = POS_RE.match(line)
    if m and line[m.end():].strip():
        return line[:m.end()].strip(), line[m.end():].strip()
    return "", line


def parse_cards(text):
    """8.7：按行拆，相邻且词性相同的行归一张卡。"""
    cards = []
    for raw in (text or "").split("\n"):
        line = raw.strip()
        if not line:
            continue
        pos, body = split_pos(line)
        if cards and cards[-1]["pos"] == pos:
            cards[-1]["lines"].append(body)
        else:
            cards.append({"pos": pos, "lines": [body]})
    return cards


def parse_forms(exchange):
    """8.7：词形变化，忽略 0:/1: 与空词形，按固定顺序。"""
    got = {}
    for part in (exchange or "").split("/"):
        if ":" not in part:
            continue
        code, word = part.split(":", 1)
        word = word.strip()
        if code in CODE_KIND and word:
            got.setdefault(code, word)
    return [{"kind": CODE_KIND[c], "word": got[c]} for c in CODE_ORDER if c in got]


def parse_tags(tag):
    codes = (tag or "").split()
    return [{"code": c, "label": label} for c, label in EXAM_TAGS if c in codes]


def decode_kind_code(code):
    return "/".join(CODE_KIND[c] for c in CODE_ORDER if c in code)


class Oracle:
    def __init__(self, db_path):
        self.db = sqlite3.connect(f"file:{db_path}?mode=ro", uri=True)

    # —— SQL（与手册 8.2–8.4 一致）——
    def q1(self, word):
        return self.db.execute(
            "SELECT word, phonetic, definition, translation, exchange, collins, oxford, tag, bnc, frq, rank "
            "FROM dict WHERE word = ? LIMIT 1", (word,)).fetchone()

    def q2(self, prefix, limit):
        return self.db.execute(
            "SELECT word, phonetic, translation, rank FROM dict "
            "WHERE word >= ? AND word < ? ORDER BY rank LIMIT ?", (prefix, hi(prefix), limit)).fetchall()

    def q3(self, term, limit):
        return self.db.execute(Q3_SQL, (term, term + "的", limit)).fetchall()

    def q4(self, term, limit):
        return self.db.execute(
            "SELECT DISTINCT term FROM gloss WHERE term >= ? AND term < ? AND term != ? "
            "ORDER BY length(term), term LIMIT ?", (term, hi(term), term, limit)).fetchall()

    def q5(self, form):
        return self.db.execute("SELECT lemma, kind FROM forms WHERE form = ?", (form,)).fetchall()

    def forms_kind(self, form, lemma):
        row = self.db.execute("SELECT kind FROM forms WHERE form = ? AND lemma = ?", (form, lemma)).fetchone()
        return row[0] if row and row[0] else ""

    # —— 8.2 查找：{hit, entry, formOf} 或 None ——
    def lookup(self, raw):
        w = normalize_input(raw)
        e = self.q1(w) if w else None
        if e is None and "-" in w:
            e = self.q1(w.replace("-", " "))
        if e is None and " " in w:
            e = self.q1(w.replace(" ", "-"))
        if e is not None:
            redirect = self.form_redirect(e)
            if redirect:
                return {"hit": e, "entry": redirect[0], "formOf": redirect[1]}
            return {"hit": e, "entry": e, "formOf": None}
        # Q5：丢掉与输入仅大小写不同的行 → 优先原形在库的 → 主键顺序第一条
        cands = [r for r in self.q5(w) if r[0].lower() != w.lower()]
        for lemma, kind in cands:
            le = self.q1(lemma)
            if le is not None:
                return {"hit": None, "entry": le, "formOf": {"form": w, "lemma": le[0], "kind": kind or ""}}
        return None

    def form_redirect(self, e):
        """8.2 第 2 步：命中的词条是纯变化形时跳到原形。返回 (原形词条, formOf) 或 None。"""
        word, exchange, collins, oxford = e[0], e[4], e[5], e[6]
        parts = (exchange or "").split("/")
        lemma = next((p[2:] for p in parts if p.startswith("0:")), None)
        if lemma is None or lemma.lower() == word.lower() or collins > 0 or oxford == 1:
            return None
        le = self.q1(lemma)
        if le is None:
            return None
        kind = self.forms_kind(word, lemma) or decode_kind_code("".join(p[2:] for p in parts if p.startswith("1:")))
        return le, {"form": word, "lemma": le[0], "kind": kind}

    # —— 对照形状 ——
    @staticmethod
    def lookup_dump(raw, r):
        out = {"input": normalize_input(raw)}
        if r is None:
            out["found"] = False
            return out
        e = r["entry"]
        out.update({"found": True, "hitWord": r["hit"][0] if r["hit"] is not None else None,
                    "word": e[0], "phonetic": e[1] or "", "collins": e[5], "oxford": e[6],
                    "tag": e[7] or "", "rank": e[10], "exchange": e[4] or "", "formOf": r["formOf"]})
        return out

    @staticmethod
    def view_dump(raw, r):
        out = {"input": normalize_input(raw)}
        if r is None:
            out["found"] = False
            return out
        e = r["entry"]
        out.update({"found": True, "word": e[0], "phonetic": e[1] or "", "collins": e[5], "oxford": e[6],
                    "zhCards": parse_cards(e[3]), "enCards": parse_cards(e[2]),
                    "forms": parse_forms(e[4]), "tags": parse_tags(e[7])})
        return out

    @staticmethod
    def row_sugg(row):
        """Q2 / Q3 的行：这两条 SQL 不取 definition，所以 gloss 只看 translation 第一行。"""
        return {"word": row[0], "phonetic": row[1] or "", "gloss": first_line(row[2]), "rank": row[3]}

    @staticmethod
    def entry_sugg(e):
        return {"word": e[0], "phonetic": e[1] or "", "gloss": one_line_gloss(e[3], e[2]), "rank": e[10]}

    def home(self, raw):
        """首页搜索：英文 = 精确命中置顶 + 联想；中文 = 英文候选 + 以它开头的中文词。"""
        s = normalize_input(raw)
        out = {"input": s, "mode": None, "exact": None, "suggestions": [], "glossWords": [], "prefixTerms": []}
        if not s:
            return out
        if is_chinese(s):
            out["mode"] = "zh"
            out["glossWords"] = [self.row_sugg(r) for r in self.q3(s, GLOSS_LIMIT)]
            out["prefixTerms"] = [r[0] for r in self.q4(s, PREFIX_LIMIT)]
            return out
        out["mode"] = "en"
        r = self.lookup(s)
        if r is not None:
            # 置顶行显示命中的词本身（ran · run的过去式）；Q5 路径没有命中词条，显示原形
            out["exact"] = self.entry_sugg(r["hit"] if r["hit"] is not None else r["entry"])
        rows = self.q2(s.lower(), SUGGEST_LIMIT) if len(s) >= 2 else []
        for row in rows:
            if out["exact"] is not None and row[0].lower() == out["exact"]["word"].lower():
                continue
            out["suggestions"].append(self.row_sugg(row))
        out["suggestions"] = out["suggestions"][:SUGGEST_LIMIT - (1 if out["exact"] is not None else 0)]
        return out

    @staticmethod
    def hit(text, r, zh):
        return {"text": text, "hitWord": r["hit"][0] if r["hit"] is not None else None,
                "word": r["entry"][0], "rank": r["entry"][10],
                "kind": r["formOf"]["kind"] if r["formOf"] else None, "zh": zh}

    def resolve(self, text, is_link):
        """8.5 分享文本解析。"""
        res = {"state": "EMPTY", "single": None, "hits": [], "missing": [], "missingTotal": 0}
        if is_link:
            res["state"] = "UNSUPPORTED"
            return res
        t = (text or "")[:MAX_SHARE_CHARS].strip()
        if not t:
            return res
        if LINK_RE.match(t):
            res["state"] = "UNSUPPORTED"
            return res
        units = [m.group(0) for m in TOKEN_RE.finditer(t)]
        # ≤ 4 个词：整串当短语先精确查一次
        if 1 <= len(units) <= 4 and not is_chinese(t):
            r = self.lookup(t)
            if r is not None:
                res["state"] = "SINGLE"
                res["single"] = self.lookup_dump(t, r)
                return res
        if len(units) == 1 and is_chinese(units[0]) and len(units[0]) <= 10:
            c = self.q3(units[0], GLOSS_LIMIT)
            if c:
                res["state"] = "SINGLE"
                res["hits"] = [{"text": units[0], "hitWord": None, "word": c[0][0], "rank": c[0][3],
                                "kind": None, "zh": units[0]}]
                return res
        hits, missing, seen = [], [], set()
        i, n = 0, len(units)
        while i < n:
            u = units[i]
            if not is_chinese(u):
                done = False
                for k in range(PHRASE_MAX, 0, -1):
                    if i + k <= n and not any(is_chinese(x) for x in units[i:i + k]):
                        phrase = " ".join(units[i:i + k])
                        r = self.lookup(phrase)
                        if r is not None:
                            hits.append(self.hit(phrase, r, None))
                            i += k
                            done = True
                            break
                if not done:
                    if u.lower() not in seen:
                        seen.add(u.lower())
                        missing.append(u)
                    i += 1
                continue
            if len(u) <= 10:
                c = self.q3(u, GLOSS_LIMIT)
                if c:
                    hits.append({"text": u, "hitWord": None, "word": c[0][0], "rank": c[0][3], "kind": None, "zh": u})
                elif u not in seen:
                    seen.add(u)
                    missing.append(u)
            i += 1
        # 8.5 第 6 步：同一表面词只算一条；汉字段的首位候选已被展示则丢弃
        uniq, surface = [], set()
        for h in hits:
            key = h["text"].lower()
            if key in surface:
                continue
            surface.add(key)
            uniq.append(h)
        shown, kept = set(), []
        for h in uniq:
            if h["zh"] is not None and h["word"].lower() in shown:
                continue
            shown.add(h["word"].lower())
            kept.append(h)
        kept.sort(key=lambda h: -h["rank"])  # 生僻词在前；两边排序都要稳定
        res["hits"] = kept[:SHARE_LIMIT]
        res["missing"] = missing
        res["missingTotal"] = len(missing)
        res["state"] = "LIST" if kept else "EMPTY"
        return res


def load_cases(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def case_text(c):
    if "repeat" in c:
        return c["repeat"][0] * c["repeat"][1]
    return c.get("text", "")


def run_case(oracle, kind, c):
    if kind == "lookup":
        return oracle.lookup_dump(c["in"], oracle.lookup(c["in"]))
    if kind == "view":
        return oracle.view_dump(c["in"], oracle.lookup(c["in"]))
    if kind == "home":
        return oracle.home(c["in"])
    if kind == "resolve":
        return oracle.resolve(case_text(c), bool(c.get("link")))
    raise ValueError(f"未知用例类型: {kind}")


def main():
    if len(sys.argv) < 3:
        print(__doc__, file=sys.stderr)
        return 2
    oracle = Oracle(sys.argv[1])
    if sys.argv[2] == "dump":
        cases = load_cases(sys.argv[3])
        for kind in ("lookup", "view", "home", "resolve"):
            for c in cases.get(kind, []):
                print(f"{c['id']}\t{json.dumps(run_case(oracle, kind, c), ensure_ascii=False, separators=(',', ':'))}")
        return 0
    if sys.argv[2] == "one":
        kind, raw = sys.argv[3], sys.argv[4]
        c = {"in": raw, "text": raw}
        print(json.dumps(run_case(oracle, kind, c), ensure_ascii=False, indent=1))
        return 0
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main())
