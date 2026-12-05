# ECDICT 基础版实测（2026-12-05，ecdict.csv 66009548 字节，本机 SQLite 3.54.0）

## measure.py
```
header: ['word', 'phonetic', 'definition', 'translation', 'pos', 'collins', 'oxford', 'tag', 'bnc', 'frq', 'exchange', 'detail', 'audio']
rows=770611  build_time=3.0s
full.db = 81.9 MB   slim.db = 8.0 MB (38243 rows)
csv     = 63.0 MB
  has_phonetic: 218065 (28.3%)
  has_definition: 160884 (20.9%)
  has_translation: 770238 (100.0%)
  has_tag: 14942 (1.9%)
  has_exchange: 96290 (12.5%)
  translation_le_63bytes: 762275 (98.9%)
  short_row: 0 (0.0%)
collins dist: {0: 756978, 1: 7540, 2: 3036, 3: 1418, 4: 1009, 5: 630}
oxford dist: {0: 767150, 1: 3461}
tag top: [('gre', 7504), ('toefl', 6974), ('cet6', 5407), ('ielts', 5040), ('ky', 4801), ('cet4', 3849), ('gk', 3677), ('zk', 1603)]
exchange types: {'s': 33581, '0': 58625, '1': 58625, 'i': 12660, 'p': 11717, 'd': 11260, '3': 8727, 'r': 713, 't': 508, 'f': 5}
frq present=42231 min=1 max=47062; bnc present=45443 min=1 max=50000
exact lookup: 0.018 ms/query avg (host)
prefix lookup: 0.012 ms/query avg (host)
sample paradigm -> ['paradigm', "'pærәdaim", 'n. systematic arrangement of all the inflected forms of a word\\nn. the', 'n. 范例, 式样, 词形变化表, 纵聚合关系语言项', '', '1', '0', 'ky gre', '7401', '5201', 's:paradigms']
sample serendipity -> ['serendipity', ",serәn'dipiti", 'n. good luck in making unexpected and fortunate discoveries', 'n. 偶然发现珍宝的运气/才能, 易遇奇缘的运气', '', '0', '0', 'gre', '34544', '23199', '']
```

## ballstat2.py
```
[core(collins>=1 or oxford=1)] rows=13993
  首行整行 <=64B: 96.6%   | 取前1同义词 <=64B: 99.7%   前2: 99.6%   前3: 99.5%
  首行字节: 中位 23B  P90 47B  P99 87B  max 222B
  首行含分隔符占比: {'fullwidth_semicolon': 1.7, 'semicolon': 1.4, 'ascii_comma': 77.5, 'fullwidth_comma': 0.0}
[top-frq(frq<=10000)] rows=8781
  首行整行 <=64B: 96.5%   | 取前1同义词 <=64B: 99.9%   前2: 99.8%   前3: 99.7%
  首行字节: 中位 23B  P90 47B  P99 87B  max 133B
  首行含分隔符占比: {'fullwidth_semicolon': 1.6, 'semicolon': 0.2, 'ascii_comma': 83.3, 'fullwidth_comma': 0.1}
[all] rows=770611
  首行整行 <=64B: 94.9%   | 取前1同义词 <=64B: 97.2%   前2: 95.9%   前3: 95.4%
  首行字节: 中位 21B  P90 51B  P99 106B  max 598B
  首行含分隔符占比: {'fullwidth_semicolon': 5.5, 'semicolon': 4.7, 'ascii_comma': 19.8, 'fullwidth_comma': 0.8}

--- 蒸馏样例(柯林斯>=4) ---
a            首行  38B | 前2: [第一个字母 A; 一个; 第一的\r] 38B | 前3: [第一个字母 A; 一个; 第一的\r] 38B
about        首行  36B | 前2: [在...周围, 大约] 20B | 前3: [在...周围, 大约, 有关] 28B
accept       首行  78B | 前2: [接受, 承认] 14B | 前3: [接受, 承认, 同意] 22B
account      首行  54B | 前2: [报告, 解释] 14B | 前3: [报告, 解释, 估价] 22B
across       首行  48B | 前2: [越过, 穿过] 14B | 前3: [越过, 穿过, 与...相交叉] 31B
act          首行  27B | 前2: [行动, 行为] 14B | 前3: [行动, 行为, 幕] 19B
action       首行  54B | 前2: [行动, 活动] 14B | 前3: [行动, 活动, 动作] 22B
active       首行  89B | 前2: [活跃的, 起作用的] 23B | 前3: [活跃的, 起作用的, 积极的] 34B

换行存法: 含真实换行 0 行 / 含字面量'\n' 52999 行 / 两者都有 0 行
```
