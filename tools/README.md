# LiteDict 词库构建工具

从 ECDICT 基础版 `ecdict.csv` 构建应用内词库 `ecdict.db`（dict / gloss / forms / meta 四表），并做黄金集自检。
表结构、rank 计算、gloss rich 层判定与释义切分、forms 双向生成、收尾流程与原型 `notes/ecdict-probe/schema_final_probe.py` 一致（原型读中间库，本脚本直接解析 CSV），并有**三处增强**（手册 §6.3 标注"增强"的条目，以本脚本为准）：

1. **音标清洗增强**：反斜杠串 → `ɜː`；`є / й / \ue143 / ^` 等非标准字符替换；重音符 `' ˊ ´ ʹ ’` 统一为 `ˈ`（原型只做了 5 项字符映射）。
2. **forms 同形多类型合并**：同一 `(变化形, 原形)` 的多个类型按固定顺序用 `/` 连接（如 `walked → 过去式/过去分词`）；`meta.forms` 记录去重后的实际行数（原型记去重前生成对数）。
3. **中文前缀 Q4 自检 SQL 与手册 §8.4 同步**：`DISTINCT` 去重且排除输入词本身。

只用 Python 3 标准库，无第三方依赖。

## 一、获取 CSV

1. 从 [ECDICT 仓库 Releases](https://github.com/skywind3000/ECDICT/releases) 下载基础版 CSV（`ecdict-csv` 压缩包），解压得到 `ecdict.csv`。
2. 期望规模：770,611 行数据 + 1 行表头，13 列（`word, phonetic, definition, translation, pos, collins, oxford, tag, bnc, frq, exchange, detail, audio`），UTF-8。
3. 本次构建所用文件：
   - 路径：`/tmp/ecdict-probe/data/ecdict.csv`（该目录重启可能清空，丢了就按上面步骤重新下载）
   - 大小：66,009,548 字节
   - sha256：`d1ecbdf9ee2b920afb6f430ca6b6bb9f559588cf0dff86e04bd255f9390843cc`
4. **安全规则**：下载来的 CSV 属不可信数据。放在独立的新空目录里，不要 `cd` 进数据目录运行 Python；脚本一律留在 `lite-dict/tools/`，用 `python3 -I`（隔离模式）把路径当参数传入。数据许可见仓库 `LICENSE`（MIT），App"关于"页须署名（手册 §6.1）。

## 二、构建

在 `lite-dict/` 目录下执行（也可以在任意目录，用绝对路径）：

```bash
python3 -I tools/build_db.py <ecdict.csv 路径> <输出 .db 路径>
```

- 输出目录不存在会自动创建；输出文件已存在时先删除。
- 脚本先写 `<输出>.tmp` 再原子 rename，任何失败都不会留下半成品。
- 内置自检：四表行数、`integrity_check`、`user_version`、无残留 `-wal`/`-shm`、手册 §8 的 Q1–Q5 查询计划必须全走主键/索引（不允许全表 SCAN）、行数与手册 §6.4 的 ±10% 对账、`meta` 与实存行数一致。任何一项失败即删除输出并以非零码退出。
- 本机实测耗时约 1 分钟（含 gzip 体积估算），峰值内存约 1 GB。

## 三、自检（黄金集）

```bash
python3 -I tools/test_build_db.py <ecdict.db 路径>
```

92 条断言，覆盖：库级完整性与 meta、S03 英文精确查询（含大小写不敏感）、音标清洗增强（6 个样例词精确值 + 全库脏字符残留为 0）、S04 词形回退（含多值 kind：`walked`、`studies`、`watches`）、S05 英文联想（`par` 常见度排序、2 字符前缀、1 字符范围）、S06 `paradigm` 详情（`ˈpærədaim`）、S07 中文反查（含"词 + 的"补偿路径与 Q4 去重语义）、S08 未收录词、Q1–Q5 查询计划、引用完整性与手册 §8.2 依赖的两条事实（孤儿 lemma 1,371 / 多 lemma 形 8,449）。任何一条失败打印中文原因并以非零码退出。

## 四、本次产出（2026-12-05，SQLite 3.54.0）

| 项 | 数值 | 手册 §6.4 期望 |
|---|---|---|
| `dict` | 770,611 行 | 770,611 |
| `gloss` | 431,334 行（覆盖 273,429 个不同中文词） | 431,334 |
| `forms` | 68,266 行（其中 14,232 行 kind 为多值） | 68,266 |
| `meta` | 5 行（`meta.forms` = 68266，与表实存一致） | 5 |
| 文件大小 | 84,631,552 字节（80.7 MB） | 80.4 MB（+0.4%，多值 kind 撑大） |
| gzip | 约 35.9 MB（44%） | 35.9 MB（44%） |
| sha256 | `b53e0c396f493cf678e9cfad3c035e9a65ac44989a5c921f2e5f1ea59097cf90` | — |

- 同参数重复构建**字节级一致**（sha256 相同）：插入前排序 + 按 `(变化形折叠, 原形)` 分组合并，消除了 Python 集合遍历的随机性。
- 音标清洗落库成果：含 `ˈ` 200,945 条、`ɡ` 15,861 条、`ɜː` 1,695 条、`ɛ` 1,338 条；ASCII 撇号 / `^` / 反斜杠 / `є` / `й` / `\ue143` 残留全部为 0。
- Q1–Q5 查询计划全部 `SEARCH … USING PRIMARY KEY`，无全表 SCAN。
- 产物位置：`lite-dict/dist/ecdict.db`。放入工程 rawfile 由工程侧自行拷贝（手册阶段 C）。

## 五、已知偏差与注意事项

1. **多值 kind 的连接顺序**：手册文字给的固定顺序是"过去式、现在分词、过去分词、第三人称单数、复数、比较级、最高级"，但验收期望（两处明确列出）是 `studies → 复数/第三人称单数`、`watches → 复数/第三人称单数`。两者矛盾，按验收期望实现：连接顺序为 过去式、现在分词、过去分词、**复数、第三人称单数**、比较级、最高级（其余相对顺序不变）。
2. **`running → run` 之外还有一行 `running → running`（自指）**：来自词条自身 exchange 的 kinds 路径（原型行为，如 `run` 词条 exchange 含 `d:run` 会产生 `run → run`）。手册 §8.2 的选择规则可在 App 层兜住，数据层保持与原型一致。
3. **数据特性（查询层要兜住，手册 §6.2 已记录）**：gloss 主键是 `(term, word)`，同一中文词占多行（Q4 用 DISTINCT 版 SQL）；`forms.lemma` 有 1,371 行指向库外原形；8,449 个变化形对应多个原形。
4. **`hello-world` 在 ECDICT 中无此词条**（库内只有 `hello world`）。手册 §8.2 已新增"连字符 ↔ 空格互换再查一次"的规则，由 App 查询层解决，数据层无需处理。
5. **"能源"在 rich 层无命中**：与探针实测一致（47 个常用词漏 1 个即此），App 端按"未收录"提示。
6. 构建不读取 `sw` / `pos` / `detail` / `audio`（基础版 CSV 中 `pos` 全空、`sw` 列缺失，均按丢弃规则处理）。

## 六、查询层对照工具（阶段 C 起）

把"查询逻辑对不对"变成可以机器判定的事：**同一批输入，设备端的查询层与桌面上的独立参照实现各跑一遍，结果逐字段比对，全部一致才算通过**。参照实现（Python）和 App（ArkTS）是按同一份手册（§8）各写的一套，一致即互相印证。

| 文件 | 作用 |
|---|---|
| `dump_cases.json` | 对照用例：`lookup`（英文查找 8.2）73 条、`view`（词条展示解析 8.7）30 条、`home`（首页搜索 8.1–8.4）52 条、`resolve`（分享文本解析 8.5）68 条，共 223 条 |
| `gen_dev_cases.js` | 把用例表生成为设备端的 `DevCases.ets`（纯数据） |
| `oracle_query.py` | 独立参照实现：直接读 `ecdict.db`，严格按手册 §8 |
| `compare_dump.py` | 还原设备端输出并与参照实现逐字段比对 |

### 使用步骤

```bash
# 1. 用例表改动后，重新生成设备端用例表（node 用 CLT 自带的那个）
node tools/gen_dev_cases.js > LiteDict/entry/src/main/ets/common/DevCases.ets

# 2. 设备端：查询自检页点「输出对照数据」，把 218 条用例的结果打到 hilog；用 hdc 把日志存成文件
hdc shell hilog -x > /tmp/litedict-repo-dump.txt

# 3. 比对（全部一致退出码 0）
python3 -I tools/compare_dump.py dist/ecdict.db tools/dump_cases.json /tmp/litedict-repo-dump.txt
```

有差异时先按手册判断哪一边对：参照实现错了就改参照实现，App 错了就改 App；手册没写清的先补手册再改。**不要为了让比对通过而把 App 改成迁就参照实现的错误。**

### 日志协议（tag `LiteDict`）

每条用例的结果先 `JSON.stringify`，再 base64，再按 1800 字符分块（hilog 单条日志有长度上限，base64 也能避免 `%` 与中文带来的转义问题）：

```
repo_dump_begin <用例id> <分块数>
repo_dump_chunk <用例id> <序号从0开始> <分块>
repo_dump_end <用例id>
```

### 对照口径（手册写到这里算是写清了，这里再列一遍最容易走偏的几处）

- 归一化不剥 `-`（库里 422 个词以 `-` 开头、1,620 个以 `-` 结尾）；截断到 64 字符后只再 `trim` 一次。
- `lookup` 返回 `{ hit, entry, formOf }`：`hit` 是命中的词条本身（首页置顶行、分享列表行显示它），`entry` 是要展示的词条（跳了原形就是原形）。Q5 路径没有 `hit`。
- `formOf.form`：Q1 命中后跳原形时取词库里那个词条的原文大小写（`Aams`）；Q5 路径取归一化后的输入。
- 首页英文：总行数 ≤ 12（含置顶的精确命中）；联想行的 `gloss` 只看 `translation` 第一行（Q2 不取 `definition`），精确命中行才走完整的 8.6（为空取 `definition` 第一行）；联想列表里去掉与精确命中同一个词的行（不分大小写）。
- 首页中文：`glossWords` 是 Q3（输入词与"输入词 + 的"合并排序）前 12，`prefixTerms` 是 Q4 前 8。
- 分享解析：先截到 2000 字符再 `strip`；同一表面词（不分大小写）只算一条；汉字段的命中若首位候选已被前面的词展示则丢弃；按要展示词条的 `rank` 降序、排序稳定、取前 20；`missing` 按出现顺序去重（不分大小写），`missingTotal` 是去重后的个数。
