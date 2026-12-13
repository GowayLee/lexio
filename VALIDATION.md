# Lexio 验证记录（VALIDATION.md）

> 2026-12-13 定名：应用正式名称为 **Lexio**（上架名称）；正文记录中的 LiteDict / com.example.litedict 为定名前标识（当时实测事实），原文保留；包名现值 me.hauryn.litedict。

> 记录规则（手册 §11 / §12）：每项给 PASS / FAIL / 挂起（注明原因）+ 实测值 + 证据文件名。
> 截图与日志在 `notes/evidence/`。模拟器为 x86（Phone_700，HarmonyOS 7.0.0 API 26），绝对值只作回归对比，不作验收依据。

---

## 需求 → 证据核对表（/goal 交付门禁，主控维护）

> 规则：每条显式要求都映射到具体产物与证据；**只有主控核对过原始证据（截图 / 日志 / 文件 / 自行复现）才标 ✅**，子智能体的自报不算。状态含义：✅ 已验收 · 🔄 进行中 · ⏳ 未开始 · ⏸ 挂起（写明原因）。更新时间：2026-12-05 10:20。

### G · /goal 的四项要求

| # | 要求 | 产物 | 证据 | 状态 |
|---|---|---|---|---|
| G1 | 按手册与规划推进 App 开发（阶段 A–F） | 工程 `LiteDict/`；阶段 A 探针、B 数据管线、C 查询层、D 应用内查词、E 分享页、F 性能验收 | 见下方 F / S / 预算各表 | 🔄 A–F 均已验收（A–E 主控看图 + 独立复测；F 预算表跑满）；**真机（nova 16）验收完成**：签名装机、S13 沉浸光感、S09/S12 分享链路、边缘手势、性能与内存真机口径均过（见"真机验收"节）；未决仅读屏走查 / 旋转 / S10 段落真机复核 |
| G2 | 前端 UI 有良好视觉设计 | `DESIGN.md`（视觉唯一依据）；实现后的 V01–V15 截图 | `DESIGN.md` 定稿；实现截图待阶段 D 起 | 🔄 规范定稿并随实测修订 9 处（见 `DESIGN.md` §10）；V01–V11、V13 共 13 个场景的浅 / 深截图主控已逐张看图 + `dumpLayout` / 像素采样核对数值；V12 ✅、V14 ✅、V15 ✅（浅 / 深 12 张 + 调试页 + 最大字号 3.2 倍两张，主控均已看图） |
| G3 | 调度子智能体执行繁琐任务，主控负责设计 / 调度 / 验收 | 各阶段任务书（会话内）+ 子智能体产出的证据文件 + 主控验收记录 | `A1-主控独立复测.txt`、`A3-主控独立复测.txt`、`C-主控独立复测.txt` | 🔄 已完成 5 轮派工与验收（T1 数据管线、T2 脚手架 + A1/A4、T2b A3 + DictDb 加固、T3 查询层编码、T3 合并 + 设备验证）；第 6 轮（T4a 首页与列表类 UI）已完成并验收；第 7 轮（T4b 标题栏定稿复测 + 详情页）已完成并验收（主控复核时修正 4 处，含一处只在 release 包暴露的入口丢失）；第 8 轮（T5 分享详情页）与第 9 轮（T6 性能与验收）均已完成并验收；共 9 轮 |
| G4 | 在模拟器上完整验收与视觉检查 | S01–S17 结果、V01–V15 截图 | 本文件对应章节 | 🔄 模拟器 A–F 全部 + 真机（nova 16）主要项完成：S13 / S16 / 帧率 / 边缘手势 / 分享首屏三方入口均在真机验证（S16 内存真机达标，模拟器未达标不复现）；**未决**：读屏走查 ⏸、旋转 ⏸、S10 段落 / S11 图片分享真机未复测；模拟器与真机系统差异见偏离 19 / 22 |

### F · 手册 §2.1 功能清单

| # | 功能 | 产物 | 证据 | 状态 |
|---|---|---|---|---|
| F1 | 应用内查词页（搜索框 + 联想列表，点词条进详情） | `pages/Index.ets`、`view/SuggestionRow.ets`、`pages/WordDetail.ets` | V02–V06 截图、S05–S08 | ✅ 模拟器（主控代码审查 + 定稿代码重拍图逐张看图；首页 → 详情 → 点词 → 返回 ×2 链路主控独立复测，见"阶段 D（二）"）；真机 ⏸ |
| F2 | 词条详情页（音标 / 标签 / 中文释义 / 英文释义 / 词形变化，英文释义可点跳转） | `pages/WordDetail.ets`、`view/WordEntryView.ets`、`view/TagRow.ets` | V07–V10 截图、S06 | ✅ 模拟器（主控逐张看图 + `dumpLayout` 核对 DESIGN 数值 + 独立链路复测；主控修正 2 处：无标签词条的 8 vp 空隙、标题栏入口死代码，见"阶段 D（二）"）；真机 ⏸ |
| F3 | 中文 → 英文反查 | `gloss` 表 + `DictRepository.glossCandidates / glossPrefixTerms`；`pages/GlossWords.ets` | 数据层：`tools/test_build_db.py` 黄金集（`老师` 首选 teacher 等）；查询层：设备比对 223 条全一致（home 用例含 `老师` `漂亮` `数据`）；UI：V04 / V05、S07 | ✅ 模拟器（数据层 + 查询层 + UI；重拍图主控已审）；真机 ⏸ |
| F4 | 词形变化回退（`ran` → "`run` 的过去式"） | `DictRepository.lookup`（8.2 六步）+ 详情页提示条 | 黄金集 S04（设备端 `ran` / `children` / `happier` / `better` 全 PASS）；设备比对用例 l–series；V09 截图 | ✅ 模拟器（查询层 ✅；首页置顶行的回退写法 ✅（`D-首页-anesthetised-浅.png`，主控看图）；详情页提示条 ✅（V09、`anesthetised` 回退，主控看图）；真机 ⏸ |
| F5 | 分享详情页（单词 / 短语 / 句子 / 段落） | `shareability/*`、`pages/ShareLookup.ets`、`DictRepository.resolveText` | 探针：A3 十一项事实（本文 A3 节）；解析规则：设备比对 r–series 68 条全一致；正式页：`V12-*` 十二张 + `E-分享真实-*` 十张、`E-分享页实测记录.txt` | ✅ 模拟器（正式页六态 + ERROR 态、预览模式、真实链路 S09–S12；主控看图 + 独立复测；见"阶段 E"） |
| F6 | 本地词库（770,611 条，随包预置 SQLite，只读打开） | `tools/build_db.py`、`dist/ecdict.db`、`rawfile/ecdict.db`、`store/DictDb.ets` | `tools/README.md` 第四节；黄金集 109 条断言；`A1-主控独立复测.txt`（设备端 sha256 == 正式库 `b53e0c39…cf90`，只读打开，写入报 801） | ✅ 已验收 |
| F7 | 沉浸光感（首页 / 详情页标题栏、关于半模态、系统弹层材质） | `HdsNavigation` / `HdsNavDestination` 的 `systemMaterialEffect`；`bindSheet.systemMaterial` | 三个材质查询值（`A2-材质查询值.txt`：level=2 / immersive=false / types=[101]）；上滑滚动态实测（首页与详情页同机制：磨砂层 + 1 px 分割线）；S13（真机） | 🔄 首页 / 详情页标题栏与关于半模态的材质均已接，模拟器结构通过（无光感，只见降级表现）；真机材质视觉 ⏸（nova 16 未连接） |
| F8 | 关于与数据来源（开发者 / 开源仓库 / 版权 / 版本 / ECDICT 署名 / 双 MIT 全文） | `view/AboutSheet`（v1.6 抽出、v1.7 改版；入口：首页 hero 字标点按 + 详情页标题栏 ⓘ，两页各自 `bindSheet`）；`string.json` | V13 截图、`D2-主控-release-关于面板-浅.png`；v1.6 `V13b-*.jpeg` 6 张；v1.7 `V13c-*.jpeg` 6 张 | ✅ 模拟器（debug / release / v1.6 首页入口 / v1.7 改版与外链交互均验，见对应章节）；真机 ⏸ |
| F9 | 调试工具（仅 debug） | `pages/DevQueryCheck.ets`、`pages/DevShareHost.ets`、`pages/DevRepoCheck.ets` | `A1-*`、`A3-*`、`C-*` 证据均由这些页面产出；`--ps debugPage query\|share\|repo\|card` 直达 | ✅ 已验收（`DevCardCompare` 释义卡对比页已用于 A2 裁决；后续新增的调试入口随阶段补） |

### S · 手册 §12 验收矩阵（逐项结果见下文同名章节）

| # | 场景 | 状态 | 备注 |
|---|---|---|---|
| S01 | 构建与安装 | ✅ 模拟器 + 真机 | debug 85,509,774 B / release 85,134,166 B；`codelinter` 0 缺陷；**signed 包 85,561,872 B 已装 nova 16**（`devecocli signature generate --type debug`，LiteDict 四件套入 `~/.ohos/config/`，WalkProbe 基线未动，md5 已档；见偏离 1 与"真机验收"节） |
| S02 | 首启词库落盘 | ✅ 模拟器 | 首帧不阻塞、落盘 48–193 ms、二次不重拷、中途被杀可恢复、校验失败自愈（含一次误触后的真实触发）；真机数值 ⏸ |
| S03 | 英文精确查询 | ✅ 模拟器 | 查询规则 ✅（设备黄金集 + 223 条比对）；UI 重拍图主控已审（V03）；真机 ⏸ |
| S04 | 词形回退 | ✅ 模拟器 | 查询规则 ✅（同上）；首页置顶行回退写法 ✅；详情页提示条 ✅（V09；`anesthetised` 浅 / 深色紧凑主控复拍）；真机 ⏸ |
| S05 | 英文联想 | ✅ 模拟器 | 查询规则 ✅（home 用例含 `par` `pa` `co`）；UI 重拍图主控已审（V02）；真机 ⏸ |
| S06 | 词条详情 | ✅ 模拟器 | hero / 音标 / 标签 / 回退提示条 / 中英释义卡 / 词形卡 / 英文词点开二次详情均经主控 `dumpLayout` 核对与独立链路复测（见"阶段 D（二）"）；真机 ⏸ |
| S07 | 中文反查 | ✅ 模拟器 | 数据层 + 查询规则 ✅；UI 重拍图主控已审（V04 / V05 / V11）；真机 ⏸ |
| S08 | 未收录词 | ✅ 模拟器 | 查询规则 ✅（`zzzzqqqq` / `asdfqwzx`）；UI 重拍图主控已审（V06、`D-详情-未收录-浅.png`）；真机 ⏸ |
| S09 | 分享：单词 / 短语 | ✅ 模拟器 | SINGLE 直出词条：`paradigm` 58 ms / `in terms of` 60 ms（`share_first_result_ms` ≤ 800 预算）；主控独立复测 `paradigm` 69 ms；真机 ⏸ |
| S10 | 分享：句子 / 段落 | ✅ 模拟器 | LIST 生僻词在前（All through → Carroll → serendipity…）、hits=20 上限、汇总行 `另有 2 个词未收录：brillig, slithy`；点行进 DETAIL、顶栏返回回 LIST；first_result 104 ms；真机 ⏸ |
| S11 | 分享：边界 | ✅ 模拟器（图片项除外） | 链接 → UNSUPPORTED ✅；PLAIN_TEXT 图标照常出现 ✅；空文本**系统层即拒绝**（ShareKit 1003702002，面板不弹，见偏离 19）；纯中文 → EMPTY ✅；3374 字符 LIST 233 ms ✅；图片分享图标不出现未测（宿主页无法构造）；真机 ⏸ |
| S12 | 分享：退出 | ✅ 模拟器 + 真机 | 关闭 → `:share` 进程退出 ✅（真机复测 `ps -ef` 仅剩主进程）；返回键 → 嵌入页销毁、面板仍在 ✅；边缘返回手势 ✅ 真机（见 S13） |
| S13 | 沉浸光感（真机） | ✅ 真机 | nova 16 深浅色详情页 / 首页截图核对：材质联动、状态栏融合正常（`R-详情-paradigm-深/浅.png` 等）；**v1.2/v1.3：三页标题栏统一 GRADIENT_BLUR 渐变雾幕、内容块上沿贴雾幕下沿 / 下沿铺到物理底边，真机复核 ✅（`v13-*.jpeg` 11 张）**；边缘返回手势 ✅（uinput 左缘滑：详情 → 回首页，`R-边缘返回-详情回首页-深.png`；冷启直达单页栈时返回=退出，与返回键一致）；读屏走查仍 ⏸（需开无障碍服务） |
| S14 | 性能 | ✅ 模拟器 + 真机 | 模拟器：冷启中位 105 ms / 精确 p95=1 / 前缀 p95=6 / 刷新 p95=13 / 详情 p95=12 / 分享 58–104 ms / HAP 81.51 MiB；**真机：冷启中位 143 ms、详情 p95=37 ms（n=200）、分享 first_result 104 ms、SP_daemon jitter 24 样本全 ≤11.1 ms（0 个 >100 ms 卡顿；fps 计数窗口受限见偏离 22）** |
| S15 | 零权限零网络 | ✅ 模拟器 + 真机 | `module.json5` 无 `requestPermissions`；模拟器与真机全部走查均无授权弹窗 |
| S16 | 稳定性 | ✅ 真机（模拟器 ⚠️） | **真机 nova 16：autoDetail 200 无 crash，PSS idle 40.4 → 平台期 56.0 MB，差 +15.6 MB ≤20 MB 预算达标**；模拟器上 +46~+100 MB 未在真机复现——判定为模拟器（x86）ArkTS 堆高水位行为，不立项优化（偏离 20 关闭）；旋转 ⏸ |
| S17 | 可访问性与字号 | ✅ 模拟器（读屏 ⏸） | 最大字号 3.2 倍下首页 / 详情页布局不崩、关键信息不截断（V15 两张）；深色模式 V01–V13 已覆盖；关键控件 `accessibilityText` 经代码核对齐全（`dumpLayout` 不导出该属性，API 限制，见偏离 21）；读屏软件模拟器没有 ⏸ |

### V · 视觉验收（DESIGN.md §9）

| 编号 | 场景 | 状态 |
|---|---|---|
| V01–V06 | 首页六态（空输入 / 联想 / 精确 / 中文反查 / 中文前缀 / 未收录） | ✅ 模拟器（标题栏 stackBuilder 定稿后的重拍图，主控逐张看图，浅 / 深共 12 张）；**v1.3 雾幕 + 结果块边界真机复核 ✅（`v13-首页结果-*.jpeg`、`v13-首页hero浅色.jpeg`、`v13-未收录浅色.jpeg`）** |
| V07–V10 | 详情页（paradigm / run / ran 回退 / 超长词目） | ✅ 模拟器（主控逐张看图 + 数值核对；另补拍 score 多标签换行、anesthetised 深色紧凑）；**v1.3 雾幕 + 内容块边界真机复核 ✅（`v13-详情*.jpeg`）** |
| V11 | 中文候选页 | ✅ 模拟器（重拍图主控已审，浅 / 深）；**v1.3 真机复核 ✅（`v13-中文候选页浅色.jpeg`）** |
| V12 | 分享六态 | ✅ 模拟器（浅 / 深 12 张，主控逐张看图；`dumpLayout` 数值经主控在预览页独立复测——UIExtension 嵌入页抓不到节点，见偏离 19） |
| V13 | "关于"半模态 | ✅ 模拟器（v1.7 改版重拍浅 / 深首屏、全览、许可展开、3.2× 最大字号共 6 张 `V13c-*.jpeg`；release 包入口另验） |
| V13b | 首页 · 点字标开"关于"（v1.6） | ✅ 模拟器（浅 / 深；字标位置与 v1.1 基线逐像素一致，见"主页字标"关于"入口"节） |
| V14 | 调试页 | ✅ 模拟器（四个调试页 + 两个破坏性操作确认框截图 `F-V14-*.png`，主控已看图） |
| V15 | 最大系统字号下的 V02 与 V07 | ✅ 模拟器（`--ps fontScale max`=3.2，首页 / 详情页两张 `F-V15-*.png`，主控已看图） |

### P · 手册 §10.1 性能预算（真机口径；模拟器数值仅作回归参考）

| 指标 | 预算 | 状态 |
|---|---|---|
| 冷启动 TotalTime | ≤ 1500 ms | 🔄 模拟器中位 72–121 ms（debug 包）；真机 ⏸ |
| 词库首启落盘 | ≤ 3 s 且不阻塞首帧 | ✅ 模拟器（48–193 ms）；真机 ⏸ |
| 精确查询 | p95 ≤ 10 ms | 🔄 模拟器：Q1 p95=1 ms、`lookup` 端到端 p95=1 ms（200 次）；真机 ⏸ |
| 2 字符前缀联想 | p95 ≤ 20 ms | 🔄 模拟器：Q2 p95=6 ms、`suggest` 端到端 p95=5 ms；真机 ⏸ |
| 输入到联想列表刷新 | p95 ≤ 100 ms | ✅ 模拟器：`home_render_ms` ×33 p50=5 / p95=13 / max=21 ms（不含固定 60 ms 防抖；含防抖 ≤81 ms 仍达标）；真机 ⏸ |
| 详情页数据就绪 | ≤ 50 ms | ✅ 模拟器：autoDetail 200 次 ×2 轮 `detail_ready_ms` p50=8 / p95=12 / max=41 ms；冷启动直达 59–71 ms（调试直达含首帧，供参考）；真机 ⏸ |
| 分享页首条结果 | ≤ 800 ms | ✅ 模拟器：正式页 `share_first_result_ms` = 58–69 ms（单词 / 短语 / 链接）、LIST 44–104 ms、3374 字符 233 ms（均为模拟器 debug 包；真机 ⏸） |
| 内存 PSS | 每进程 ≤ 200 MB | ✅ 预算内（主进程平台期 93–148 MB ≤ 200 MB）；但 S16 的"差 ≤20 MB"子项未达标（偏离 20）；`:share` 进程本轮未采（未跑真实分享链路） |
| 输入期间帧率 | 无 > 100 ms 卡顿 | ⏸ 模拟器工具限制：SP_daemon 在 x86 模拟器 FPS / 卡顿字段恒 0 / NA（偏离 21）；旁证 `home_render_ms` max=21 ms、滚动无异常；真机 ⏸ |
| HAP 体积 | ≤ 85 MB（MiB） | ✅ 终版 debug 85,509,774 字节 = 81.51 MiB（余量 3.49 MiB）；release 85,134,166 字节 = 81.17 MiB |
| 权限 / 网络 | 0 权限，0 网络 | ✅ 同 S15 |

### D · 手册 §14 交付物与完成定义

| 项 | 状态 |
|---|---|
| 交付物 0 `DESIGN.md` | ✅ 定稿（已随真实数据与实测修订：词形顺序、归卡规则、置顶行规则、标题栏 stackBuilder、释义卡自绘、详情未收录态、无光感时的滚动态表现） |
| 交付物 1 可构建可安装的工程 `LiteDict/` | ✅ 可构建可装模拟器（功能随阶段补齐）；真机安装 ⏸ 签名 |
| 交付物 2 `tools/build_db.py` + `tools/README.md` | ✅ 可按说明重建，字节级一致 |
| 交付物 3 `VALIDATION.md`（A1–A4 / S01–S17 / V01–V15 / 预算 / 偏离） | ✅ 模拟器部分全部回填（偏离 21 条）；真机项后续补测时追加 |
| 交付物 4 `notes/evidence/` | 🔄 持续产出 |
| 交付物 5 `API_NOTES.md`"开发期新发现" | 🔄 §10 已建，随开发增补 |
| 完成定义：S01–S17 模拟器全 PASS 或标注挂起 | ✅（S16 内存子项 ⚠️ 未达标已记录数据与方案；其余模拟器项 PASS 或 ⏸ 注明原因） |
| 完成定义：V01–V15 逐项截图并与 DESIGN 一致 | ✅ 模拟器（V12 六态 ×2 色、V14、V15 已补；真机光感效果除外） |
| 完成定义：性能预算表填满 | ✅（每项均有模拟器实测值；帧率一项按工具限制 ⏸ 并给旁证） |
| 完成定义：`devecocli check lint` 无新增 error | 🔄 封装缺陷恒报 0 文件，以 `codelinter` 0 缺陷 + `hvigorw` 0 error 为准（偏离 2） |
| 完成定义：交付说明列出全部偏离与产品建议 | 🔄 偏离已全部记录在本文件"偏离与待决"（22 条）与 `DESIGN.md` §10（10 条）；交付说明已随真机验收给出 |

---

## 探针结论（阶段 A）

实测环境：模拟器 `Phone_700`（x86），HarmonyOS 7.0.0（API 26），CLT 26.0.0.865；debug 未签名包。

### A1 预置库落盘与打开 — **通过**

探针库：`/tmp/ecdict-probe/gloss/litedict_probe.db`（84,279,296 B）拷入 `rawfile/ecdict.db`，桌面端核对：dict 770,611 行 / gloss 431,334 行 / forms 68,266 行 / meta 5 行 / `PRAGMA user_version=1` / sqlite 3.54.0。

| 要回答的问题 | 实测值 | 判定 | 证据 |
|---|---|---|---|
| 实际落盘目录 | `/data/storage/el2/database/entry/rdb/`（`context.databaseDir + '/rdb/'`，与 d.ts customDir 注释一致）；文件名 `ecdict.db`（不带 -wal/-shm 常驻旁文件，空库探测可见 probe_empty.db 及其 -wal/-shm/-dwr） | ✅ 与手册 §6.5 假设一致 | `A1-自检页-顶部.png`、`A1-hilog.txt` |
| 落盘文件大小 == rawfile length | 84,279,296 B == 84,279,296 B，一致=true | ✅ | `A1-自检页-顶部.png` |
| 首次落盘耗时（卸载重装，mode=copy） | 79 ms（另一轮首装为 193 ms；TaskPool 4MB 缓冲按 offset/length 读 HAP fd） | ✅ 远低于 3s 预算 | `A1-hilog.txt`（03:15:23 与 03:17:42 两条 `db_provision_ms`） |
| 目标已存在直接用（杀进程重启，mode=reuse） | 0 ms，`mode=reuse`，不重拷 | ✅ | `A1-hilog.txt`（03:17:53 等多条） |
| 打开耗时（`getRdbStore({isReadOnly:true})`） | 2–9 ms（多轮 3–5 ms 居多） | ✅ | `A1-hilog.txt`（各条 `db_open_ms`） |
| `SELECT sqlite_version()` | **3.44.4**（设备端；桌面原型 3.54.0，WITHOUT ROWID ≥3.8.2 均满足） | ✅ | `A1-自检页-基准与只读写入.png` |
| `PRAGMA user_version` | 1（querySql 直连 PRAGMA 可用，未用到回退方案） | ✅ | 同上 |
| `meta` 表 | 5 行：schema_version=1 / entries=770611 / gloss_pairs=431334 / forms=82818 / source=ECDICT basic ecdict.csv (MIT) | ✅（meta.forms=82818 与 forms 表实际 68,266 行口径不同，属原型库既有数据，不影响运行） | 同上 |
| Q1 精确 ×200 | p50=0ms / p95=1ms（mean 0.17） | ✅ 预算 p95≤10ms | 同上 |
| Q2 前缀联想 ×200（2 字符 `co`） | p50=4ms / p95=6ms（mean 4.43，max 10） | ✅ 预算 p95≤20ms | 同上 |
| Q3 中文反查精确 ×200 | p50=0ms / p95=1ms | ✅ | 同上 |
| Q4 中文前缀 ×200 | p50=0ms / p95=1ms | ✅ | 同上 |
| Q5 词形回退 ×200 | p50=0ms / p95=1ms | ✅ | 同上 |
| 只读模式 UPDATE 是否报 801 | **实际错误码 code=801**，message=`Capability not support.`，与文档一致 | ✅ | 同上 |
| 两进程同时首启（pid 临时名 / rename 竞争） | **A3 已补测（3 轮，见下文 A3 事实 9）**：主进程恒 mode=copy（49–61 ms）、分享进程恒 mode=reuse（1–3 ms），无 `.tmp` 误删、无残留、哈希一致；UI 时序下两进程启动间隔 >2 s，<50 ms 真并发窗口无法制造（照实记录） | ✅ 完成（真并发窗口未覆盖） | `A3-hilog.txt`（S9–S11）、`A3-实测记录.txt` |
| 校验 `user_version` 与 `meta.schema_version` | 已实现并并入统一 prepareOnce 路径；**自愈路径已在设备真实触发**：截断（长度不一致）与文件头损坏（版本读不出）两条失败路径均自愈成功，恢复后哈希 == 官方库 | ✅（2026-12-05 加固后实测） | `A1-自愈-截断.txt`、`A1-自愈-文件头.txt` |

**结论**：预置库方案成立，无需回退（普通模式 / 换存储均不需要）。x86 模拟器上四类查询 p95 全部 ≤6ms，"能打开、查询走索引"成立；真机绝对值待阶段 F 实测。

**主控独立复测**（2026-12-05 03:38；此时工程已换**正式库** sha256 `b53e0c39…cf90` 与**正式图标**，包体 84,938,714 B；由调度方用一次性脚本复测，脚本不属交付物）— 证据 `A1-主控独立复测.txt`

| 项 | 实测值 | 判定 |
|---|---|---|
| 首启落盘（卸载重装） | `mode=copy` 84 ms，打开 4 ms，`db_ready user_version=1 meta_rows=5` | ✅ |
| 设备端库文件 == rawfile | 设备端 `sha256sum` = `b53e0c39…cf90`，长度 84,631,552 B，与 rawfile 完全一致 | ✅ |
| 第二、三次启动 | `mode=reuse` 0 ms，打开 8 / 3 ms，不重拷 | ✅ |
| **落盘中途被杀**（启动 0.2 s 后强杀） | 目录残留半成品 `ecdict.db.6707.tmp`（70,766,592 B）；下次启动 `cleanup_tmp` 清除 → `mode=copy` 48 ms → `db_ready`，哈希仍一致 | ✅ 真实命中 |
| 错误日志 | 全程无 E 级日志 | ✅ |
| 冷启动 TotalTime（5 次，debug 包） | 121 / 86 / 94 / 110 / 91 ms | 回归基线 |
| 桌面图标 | 分层图标经系统遮罩显示正常，标签 `LiteDict` | ✅ `图标-桌面显示.png` |

说明：复测脚本里"人工放置残留 .tmp"一步未生效（shell 用户无应用数据目录写权限），不作为证据；残留清理以上表"落盘中途被杀"的真实结果为准。`A1-hilog.txt` 开头两条 `db_prepare_failed … state=1`（03:15:23 / 03:15:40）是开发过程中旧版本的残留，当前版本多轮启动均为 `db_ready`。

### A2 导航容器 — **模拟器结构通过**（真机材质 ⏸，nova 16 未连接）

要回答的问题：HDS 导航容器（`HdsNavigation` + `stackBuilder` 搜索框 + `HdsNavDestination`）在模拟器上结构是否成立；标题栏沉浸光感的三个查询值；上滑穿透的表现。

| 项 | 实测值 | 判定 | 证据 |
|---|---|---|---|
| 材质查询值（启动即打，tag LiteDict） | `uiMaterial.getGlobalMaterialLevel()` = **2**（ADAPTIVE）；`uiMaterial.isImmersiveMaterialSupported()` = **false**；`hdsMaterial.getSystemMaterialTypes()` = **[101]**（仅 IMMERSIVE） | ✅ 已记入（手册 §5.2 第 4 点）；模拟器不显示光感 | `A2-材质查询值.txt` |
| 首页标题栏结构（T4a 原方案 `bottomBuilder`） | 空 MINI 标题行固定占 56 vp → 搜索框上方一条空白带，标题栏总高 112 vp（状态栏 39 + 空标题行 56 + bottomBuilder 56）；Search `[48,309][1272,429]` | ❌ 结构成立但浪费一行 → 主控裁决改 `stackBuilder`（见"阶段 D（一）"） | `D-首页-标题栏变体A-浅.png`、`A2-实测记录.txt` |
| 上滑穿透（`enableComponentSafeArea: true` + 滚动容器 `.clip(false)`） | 静止：标题栏全透明、无分割线（下沿 452–456 px 全白）。上滑：内容穿到标题栏下方，只剩模糊残影（117–451 px 为 245–251 的淡灰，不是锐利字形），标题栏下沿 452 px 出现通栏 1px 灰线（灰度 196）。即 HDS `bindToScrollable` 的滚动联动：无光感设备上磨砂层近乎不透明 | ✅ 穿透成立（T4a 报告的"硬裁切"描述不准确，主控逐行采样更正） | `D-首页-上滑-浅.png`、`D-主控标题栏裁决.txt` |
| 真机：标题栏材质、滚动模糊、输入时是否掉帧 | 未测 | ⏸ 真机不在线（决策 D7 的真机比较挂起） | — |

### A3 分享详情页 — **通过**（探针级：详情页能被拉起并显示内容 → 手册判定"继续"）

交付：`shareability/ShareLookupAbility.ets` + `shareability/ShareSessionHolder.ets` + `pages/ShareLookup.ets`（探针页）+ `pages/DevShareHost.ets`（调试宿主页）+ 首页"分享自测"入口（debug）+ `aa start --ps debugPage share|query` 直达调试页（`BuildProfile.DEBUG` 守卫）。module.json5 按 §9.1 注册 `ShareLookupAbility`（type share，utd 仅 `general.text`）。

| # | 要回答的问题 | 实测值 | 判定 | 证据 |
|---|---|---|---|---|
| 1 | 面板入口形态；嵌入页形态 | 面板首屏"方式区"仅 Huawei Share + All 两个**固定项**，三方入口不直接出现；点 All → "All sharing methods" 二级页可见 **LiteDict / 查词典**（图标 + label 正常渲染）。系统日志证实目标扫描命中我们：`Query abilities by summary {"general.text":1}` → `Filter [70]: 1 abilities` → `Generated 2 apps` → `Cache: share[1]`。嵌入页 = **全高 sheet**（盖住宿主，顶部圆角），上边界在状态栏下缘（页面根组件 1320×2091 px，顶部被系统留出 141 px）；**无系统自带标题栏/返回/关闭控件**，需自带顶栏；拖拽 sheet 顶边不改高度、不关闭（uinput 注入实测） | ✅（入口需二级页到达——影响入口可见性，见"对正式分享页设计的影响"） | `A3-面板-方式区.png`、`A3-面板-全部分享方式.png`、`A3-嵌入页-TEXT.png`、`A3-hilog.txt` |
| 2 | 可用高度（windowSizeChange / 页面尺寸） | `windowSizeChange` 与 `avoidAreaChange` **从未触发**（sheet 高度固定、用户无法改变）；页面自身 onAreaChange：**440×697 vp = 1320×2091 px**；面板系统日志 `sheet max height: 697`、`initial window 1320×2232`、`cutout top area height 42`、`systemAvoidHeight 117` | ✅ 数值已取得 | `A3-嵌入页-TEXT.png`（页面实显）、`A3-hilog.txt`（面板系统日志摘录） |
| 3 | utd 匹配：TEXT 与 PLAIN_TEXT | 两种类型分享面板**都出现**入口；嵌入页收到的 `record.utd`：TEXT 分享 → `general.text`；PLAIN_TEXT 分享 → `general.plain-text`；`content` 均完整（paradigm）；`want.type`/`want.uri` 均为空串（数据只在 getSharedData 里）。**只声明 `general.text` 即覆盖 `general.plain-text`（父类型命中子类型，手册假设成立，未追加声明）** | ✅ | `A3-嵌入页-TEXT.png`、`A3-嵌入页-PLAIN_TEXT.png`、`A3-hilog.txt`（S2/S6） |
| 4 | 返回行为 | 系统返回键：嵌入页销毁（`share_on_session_destroy`）→ **回到分享面板**（面板未关，截图）；再按可关面板。面板侧文档口径（`notes/share-sec-panel-back.md`）：BACK=回面板、CLOSE=关面板，与实测一致。"关闭"按钮调 `terminateSelfWithResult(CLOSE)` → 整个面板关闭回宿主页 ✅。**边缘返回手势：模拟器上无法合成**（uitest x=8/2/0 与 uinput -T x=2/1 共 5 次注入均不触发系统返回；x=8 慢滑触发的是 launcher 侧边应用栏），留待真机补充 | ✅ 键 / ⏸ 手势 | `A3-返回键后.png`、`A3-实测记录.txt`（事实 4） |
| 5 | 页内 List 滚动 / 宿主页滚动 | 40 行真实英文句子 List 滚动正常（swipe 后行 7–17 可见、滚动条出现、事实区与顶栏固定不动）；宿主页自身布局与输入不受面板影响 | ✅ | `A3-嵌入页-滚动前.png`、`A3-嵌入页-滚动后.png`、`A3-宿主页.png` |
| 6 | 进程（ps） | `com.example.litedict`（主）+ `com.example.litedict:share`（分享扩展，uid 同为 20020064）；`extensionProcessMode` 未配（缺省 bundle）→ 确为两个进程 | ✅ 与手册 §6.5 一致 | `A3-实测记录.txt`（ps 原文） |
| 7 | 首屏耗时 | onSessionCreate → aboutToAppear：**34–45 ms**；→ 首帧（onDidBuild+1 tick）：**61–89 ms**；分享进程 `db_ready` 相对 onSessionCreate：**48–113 ms**（首开 copy 94–113 ms，reuse 48–59 ms） | ✅（≤800 ms 预算余量大） | `A3-hilog.txt`（S2/S6/S8） |
| 8 | 首启经分享进入（词库未就绪） | 卸载重装 → 开 App（首页不预热，日志确认主进程无任何 db_ 行）→ 宿主页分享单词 → 嵌入页显示"词库准备中…"→"词库就绪"；分享进程日志：`share_db_preparing → db_provision_ms=49 mode=copy → db_ready user_version=1`，页面显示 `db_ready 相对 onSessionCreate 94 ms` | ✅ | `A3-hilog.txt`（S7/S8）、`A3-嵌入页-TEXT.png` |
| 9 | 两进程并发首启（3 轮） | 3 轮全部：主进程 mode=copy（61/58/49 ms）、分享进程 mode=reuse（1/3/2 ms）、无 `cleanup_tmp`/`db_prepare_failed`/`db_selfheal` 行、目录无 `.tmp` 残留、三轮 `sha256sum` 均 == 官方库哈希；R3 后冷启动目录仍干净。**时序说明（照实）**：点"分享且预热"到点中"查词典"实际间隔约 2.5 s，主进程 copy 早已 rename 完成，故分享进程恒 reuse；<50 ms 真并发窗口在 UI 操作下无法制造；60 s 年龄保护未误删任何一方 tmp | ✅（真并发窗口未覆盖，机制层已有 60 s 保护） | `A3-hilog.txt`（S9–S11）、`A3-实测记录.txt` |
| 10 | 浏览器划词（尽力而为） | **未完成**：模拟器浏览器（com.huawei.hmos.browser）主页永久转圈，三种方式（`aa start -U https://example.com` / 搜索框 inputText+Enter / `-U http://1.1.1.1`）均无法加载网页（模拟器网络本身通：ping 1.1.1.1 = 307 ms）；无英文文本可划词。同 API 路径（sendData → 面板 → 嵌入页）已由宿主页全链路覆盖 | ⏸ 挂起（环境限制） | `A3-实测记录.txt`（事实 10） |
| 11 | 官方设计规范对正式页的影响 | UX 指南原文摘录：**"合理规划内容布局，当内容较少时推荐在顶部显示。"**、**"不展示和分享无关的应用其他内容。"**、*"应用可在'分享详情'页面展示精简、必要的分享详细内容"*、*"点击(子)分享方式会跳转至'分享详情'页面，也可返回至分享面板"*。详见下节"对正式分享页设计的影响" | ✅ 存档 | 本节下文；`notes/share-design-specification.md` |

**对正式分享页设计的影响**（阶段 E 输入）：

1. **内容少时放顶部**（规范原文"内容较少时推荐在顶部显示"）：SINGLE 态词条正文用顶部对齐布局，不垂直居中；页面底部留白即可。
2. **禁止无关内容**（"不展示和分享无关的应用其他内容"）：ShareLookup 页不引入推荐词/广告位/应用内其他功能入口，只有顶栏 + 查询结果。
3. **顶栏必须自带**：嵌入页无任何系统标题栏/返回/关闭控件，DESIGN §5.4 的"应用名 + 关闭"顶栏方案是必需项而非装饰；关闭按钮走 `terminateSelfWithResult(CLOSE)`。
4. **入口可见性（本轮新发现，手册未覆盖）**：三方应用的分享入口不出现在面板首屏方式区，用户要点 All 进二级页才能看到——对"3 步内看到释义"的 MVP 目标有实质影响，真机上需复测确认是否同样如此（模拟器 x86 面板行为可能与真机不同）；若真机一致，考虑引导用户在面板里长按图标固定（Pinned 区）作为缓解，记入待决。
5. **高度固定 697 vp**：页面按整屏 sheet 设计，无需实现拖高；`windowSizeChange` 监听保留（真机分屏/旋转变可能触发）。
6. **返回行为**：系统返回键默认即回面板（无需自行处理 `onBackPressed`）；边缘手势真机复测后如行为一致则按手册 §4.3"不做额外处理"。

**主控关注**：A3 探针全部走 debug 未签名包（模拟器），上述面板行为（尤其事实 1 入口二级页、事实 4 手势）建议真机签名包复测后关闭对应⏸项。

**主控验收 — 通过**（2026-12-05 04:16）：主控逐文件读了 `DictDb.ets`（加固后）、`ShareLookupAbility.ets`、`ShareSessionHolder.ets`、`ShareLookup.ets`、`DevShareHost.ets`、`module.json5`，核对了 `A3-hilog.txt` 里的时序原文与四张关键截图，并**自行上模拟器复现全流程**：面板首屏形态、入口在 All 二级页、独立进程 `com.example.litedict:share`、aboutToAppear 43 ms / db_ready 62 ms / 首帧 94 ms、关闭按钮收起整个面板 —— 与上表一致。签名目录 `~/.ohos/config/` 未被触碰。证据 `A3-主控独立复测.txt`。审查中补了一处小修：DictDb 自愈二次失败进入 FAILED 前关闭可能已打开的只读句柄（该路径未在设备上触发验证）。

### A4 性能工具 — **通过**

| 要回答的问题 | 实测值 | 判定 | 证据 |
|---|---|---|---|
| `aa force-stop` / `aa start -W`（冷启动） | 可用；5 次冷启动 TotalTime：79/81/72/65/67 → **中位 72 ms**（debug 包；release 不支持 -W） | ✅ 输出可解析 | `A4-性能命令与冷启动.txt` |
| `ps -ef \| grep litedict` | 可用，进程列表正常（本轮单进程） | ✅ | 同上 |
| `hidumper --mem <pid>` | 可用，完整 PSS 分解；本轮空闲 PSS Total ≈ 46 MB | ✅ | 同上 |
| `SP_daemon -N -PKG -c -g -f -r` | 可用，`order:N key=value` 键值行可解析；空闲时 ChildProc*/GPU/FPS 等字段为 NA/0（交互期采样留待阶段 F） | ✅ | 同上 |
| `uitest uiInput click` | 可用（"No Error"，已实际用于点按钮） | ✅ | 同上 |
| `uitest uiInput text` | 可用（rc=0；本轮页面无输入框，聚焦输入留待阶段 D 首页 Search 实测） | ✅（带保留） | 同上 |
| `uitest uiInput keyEvent Back` | 可用（rc=0，实测自检页返回首页） | ✅ | 同上 |
| `uitest dumpLayout -p` | 可用（JSON 布局树可解析，已用于定位控件坐标） | ✅ | 同上 |
| `uitest screenCap -p` | 可用（PNG + `hdc file recv` 取回） | ✅ | `A1-自检页-*.png` |
| `hilog \| grep LiteDict` | 可用；应用日志仅保留约 1 分钟，需边操作边落盘 | ✅ | `A1-hilog.txt` |

**结论**：手册 §10.2 全部 8 类命令在模拟器均可用、输出可解析。

---

## 阶段 C · 查询层（`DictRepository` + `text/`）— **通过**

交付：`store/DictRepository.ets`（8.2 六步查找 / 8.3 联想 / 8.4 中文反查 / 8.5 分享解析 / 首页搜索）、`text/DictText.ets`（归一化、分词）、`text/DictParse.ets`（一行释义、释义卡、词形、标签、音标包装）、`model/DictTypes.ets`（追加数据类型）、`pages/DevRepoCheck.ets`（黄金集 / 延迟基准 / 对照数据输出，仅 debug 可达）、`common/DevCases.ets`（生成的 223 条对照用例）。

**验收方法——机器比对，不靠自报**：同一批 223 条输入（`tools/dump_cases.json`：lookup 73 / view 30 / home 52 / resolve 68），设备上的查询层与桌面上的独立参照实现（`tools/oracle_query.py`）各跑一遍，`tools/compare_dump.py` 逐字段比对。

| 项 | 实测值 | 判定 | 证据 |
|---|---|---|---|
| 设备端输出 vs 参照实现（子智能体采集） | 一致 223，不一致 0，缺失 0，退出码 0 | ✅ | `C-设备对照-hilog.txt`（完整原始日志）、`C-设备验证记录.txt` |
| **主控复核**：用上述原始日志独立重跑比对 | 一致 223 / 不一致 0 / 缺失 0 | ✅ | `C-主控独立复测.txt` |
| **主控独立采集**：自己构建 → 装机 → 设备上分 15 批重新输出 → 比对 | begin 223 / end 223；一致 223 / 不一致 0 / 缺失 0 | ✅ | 同上 |
| 设备端黄金集 | 19 / 19 PASS（S03–S08 + 8.5 断言） | ✅ | `C-设备验证记录.txt` |
| 构建 / 静态检查（主控复跑） | BUILD SUCCESSFUL；codelinter 0 缺陷 | ✅ | `C-主控独立复测.txt` |
| HAP 体积 | 85,178,530 字节 = 81.24 MiB（预算 ≤ 89,128,960 字节） | ✅ 余量约 3.8 MiB | 同上 |

延迟（模拟器 x86，仅作回归参考；主控自跑，各 200 次，`resolve*` 50 次）：

| 链路 | p50 | p95 | max | 预算（真机） |
|---|---|---|---|---|
| Q1 精确（SQL 级） | 0 | 1 | 5 | p95 ≤ 10 ms |
| Q2 两字符前缀（SQL 级） | 4 | 6 | 11 | p95 ≤ 20 ms |
| Q3 / Q4 / Q5（SQL 级） | 0 | 1 | 3 | — |
| `lookup` 端到端 | 0 | 1 | 22 | — |
| `suggest` 端到端 | 3 | 5 | 24 | — |
| `searchHome` 端到端 | 1 | 3 | 18 | — |
| `resolveText` 短句 | 2 | 4 | 22 | — |
| `resolveText` 2000 字符长文本 | 101 | 135 | 149 | 分享页首条结果 ≤ 800 ms |

说明：p50=0 是毫秒计时精度所限（Q1 的 mean 为 0.13 ms）；各基准开头几次出现 22–30 ms 的单次最大值，属首次执行预热，不影响 p95。"输入到联想列表刷新"、"详情页数据就绪"两项依赖阶段 D 的页面打点，本阶段不测。

开发中发现并已修入规格的规则（均在设备比对中覆盖）：

1. **归一化时标点与空白交替剥**（手册 §8.1 第 2 步）：`paradigm ,`、`,  paradigm` 原先剥掉标点后残留空格导致查不到，现在归一成 `paradigm`（用例 l71–l73、h51–h52）。
2. 手册 §8.4"输入以'的'结尾时两参数同值"的表述已改为"第二个参数恒为 输入 + 的"，与参照实现、App 行为一致（行为等价，只是表述统一）。
3. `HomeResult.exactFormOf`：首页置顶行在词形回退时需要"输入词 → 原形 + 类型"，查询层补了这个字段（不进对照形状）。

如实记录：子智能体首轮操作时应用停在 DevQueryCheck 页，点击坐标误中"模拟文件头损坏"按钮；重启后 DictDb 版本校验发现坏文件并自愈（重拷 76 ms），后续全部验证在自愈后的库上完成——等于额外真实触发了一次自愈路径。

---

## 阶段 D（一）· 首页 / 联想行 / 中文候选页 / 释义卡对比 — 模拟器验收通过（标题栏定稿后的重拍图已终审）

子智能体 T4a 交付（2026-12-05 05:10）：`pages/Index.ets`（正式首页，重写）、`view/SuggestionRow.ets`（联想行 + 中文词行）、`pages/GlossWords.ets`（中文候选页）、`pages/DevCardCompare.ets`（释义卡 A/B 对比，仅 debug）、`entryability/EntryAbility.ets`（`--ps debugPage home|card|share|query|repo`、`--ps homeInput`、`--ps colorMode`）。构建 0 error、`codelinter` 0 缺陷（1 条既有启动图标尺寸 suggestion）。

| 项 | 实测值 | 判定 | 证据 |
|---|---|---|---|
| 首页各状态（空输入未获焦 / 空输入已获焦 / 英文联想 / 精确命中置顶 / 中文模式 / 未收录） | 均按 DESIGN §4.6 / §5.1 渲染；空态块中心约 1304 px = 内容区（标题栏下沿 → 底部安全区）中心；未收录提示距标题栏下沿 64 vp；联想行两行结构（词目 18/24 Medium + 音标 14/19 右对齐 / 一行释义 14/19），行距 193 px ≈ 64 vp，分隔线内缩 16 vp | ✅ 主控逐张看图 + 像素采样 | `V01`–`V06`、`V11`（浅 / 深，T4b 用 stackBuilder 定稿代码重拍，主控 06:15 逐张终审通过）、`D-首页-*` |
| 置顶行规则（普通行 vs 词形表回退） | `paradigm`、`ran`、`children`、`abashes` 均为库内词条 → 普通行；`anesthetised` 不在库、靠词形表回退 → 词目 `anesthetised`、无音标、行 2 `anesthetise的过去式 / 过去分词` | ✅ | `D-首页-anesthetised-浅.png`、`D-首页-ran-浅.png` 等 |
| 中文候选页 | `HdsNavDestination` MINI，标题 = 被查询的中文词，候选行同联想行；未登记 `main_pages.json`（NavDestination 子页不能加 `@Entry`，经 `navDestination` builder 注册） | ✅ | `V11-浅.png`、`V11-深.png` |
| 输入管线 | `onChange` → 60 ms 防抖 → `seq` 竞态控制 → `searchHome`；冷启动预填 `parad` 打点 `home_search_ms kind=search ms=63`（含首查预热；查询层 home p95 = 3 ms） | ✅（"输入到刷新"的端到端预算留阶段 F） | `D-首页验证记录.txt` |
| 键盘 | Celia 键盘可弹出/收起；键盘搜索键 (1204,1965) 提交后收起键盘；`uitest uiInput inputText` 注入的尾字符会留在输入法组合串里不触发 `onChange`（自动化工具特性），已加 `onSubmit` 兜底 | ✅ | `D-首页-键盘-浅.png`、`V06-*` |
| 释义卡 A/B（A = `HdsListItemCard`，B = 自绘） | A：词性列相对整卡垂直居中（多行释义时 `n.` 漂在卡中部）、卡左右多内缩约 16 vp、空词性卡正文顶格且字号不一致、不可定制。B：满足 DESIGN §4.5 全部数值 | 主控裁定 **B（自绘）** | `A2-释义卡对比-浅.png`、`-浅-B段.png`、`-深.png`、`-深-B段.png` |
| 未截图的状态 | 词库加载失败态（重试按钮）与准备中态：代码已实现，模拟器上无法稳定触发（reuse 落盘 0 ms；破坏性按钮按纪律禁点） | ⏸ 无法在模拟器取证 | — |

**主控裁决与代码修正（2026-12-05 05:25，`D-主控标题栏裁决.txt`）**：
1. 首页搜索框从 `titleBar.bottomBuilder` 改放 `titleBar.content.stackBuilder`（主控直接改码并独立构建、装机、`dumpLayout` 复测）：TitleBar `[0,117][1320,285]`、Search `[48,141][1272,261]`、List `[0,285][1320,2148]`；标题栏总高 112 → 95 vp；上滑后磨砂层与 1px 分割线随之下移到 284 px，表现不变。构建后 HAP = 85,323,378 B。
2. 释义卡定稿自绘；词性文字不加额外左边距（正文列起点不变，距卡片左缘 60）。
3. T4b 已修正：键盘搜索键改与置顶行一致打开 `pinnedWord`（主控读码确认 `resolveSubmit`）。

**主控终审结论（2026-12-05 06:15）**：首页六态、词形回退置顶行、中文候选页的重拍图（浅 / 深）逐张看图通过，无返工项。已知外观瑕疵：应用被 `--ps colorMode dark` 强制深色时系统键盘仍是浅色（模拟器系统本身为浅色，键盘跟随系统而非应用，非缺陷）；`rebbe` 一类词条的释义含连续空白（待办 16）。

## 阶段 D（二）· 词条详情页 / 关于半模态 — 模拟器验收通过（主控修正 4 处）

子智能体 T4b 交付（2026-12-05 06:09）：`pages/WordDetail.ets`、`view/WordEntryView.ets`（详情页与分享页共用的正文视图，compact 模式一并实现）、`view/TagRow.ets`；`pages/Index.ets` 接入行点击进详情与 `--ps detailWord` 冷启压栈、`pages/GlossWords.ets` 行点击进详情、`entryability/EntryAbility.ets` 新增 `--ps detailWord` / `--ps compact`、`text/DictParse.ets` 新增英文释义切词 `splitDefTokens`、`string.json` +24 键。构建 0 error、`codelinter` 0 缺陷。

| 项 | 实测值 | 判定 | 证据 |
|---|---|---|---|
| 标题栏 | `HdsNavDestination` MINI、无标题文字；TitleBar `[0,117][1320,285]`；返回键 40×40 vp；静止全透明无分割线，上滑后磨砂层（行均值 248–250）+ y=284 处 1 px 分割线（194–203） | ✅ 与首页同机制 | `V07`–`V10`、`D-详情-上滑-浅.png`、`D2-主控验收记录.txt` |
| hero / 音标 / 标签行 | hero `[48,321]` 高 108 = 36 vp（30 Bold）；音标高 66 = 22 vp，上距 4 vp；标签行高 60 = 20 vp，上距 8 vp；星 14×14、胶囊 36×20 vp；`score` 9 项换行成两行（46 vp） | ✅ | `chain-detail.json`（主控）、`D2-主控-score-标签换行-浅.png` |
| 无标签词条间距 | `xenon`：修前音标 → 分区标题 72 px = 24 vp；修后 48 px = 16 vp | ✅ 主控修正后复测 | `D2-主控-无标签词间距-修前/修后-layout.json` |
| 分区与释义卡 | 分区标题高 57 = 19 vp、上 16 下 8；卡片高 144 = 48 vp（12 + 24 + 12）、卡间距 8 vp；词性列 `[96,·]` 宽 108 = 36 vp，正文列 x = 228；圆角 20；空词性卡正文从卡内边距起排 | ✅ | `V07`、`V08`、`D2-主控验收记录.txt` |
| 英文释义可点词 | 逐词切 `Span`，品牌色 `font_emphasize`，点击压栈新详情：`paradigm` → `systematic`（`detail_ready_ms` 10 ms） | ✅ 主控独立复测 | `D-详情-英文词点击-浅.png`、`D2-主控-链路-英文词点击后-systematic-浅.png` |
| 词形回退提示条 | `ran`：hero `run` +「ran 是 run 的过去式」；`anesthetised`（不在库）：hero `anesthetise` +「anesthetised 是 anesthetise 的过去式 / 过去分词」，宽随内容、圆角 12 | ✅ | `V09`、`D2-主控-anesthetised-深色紧凑.png` |
| 词形变化卡 | `run`：过去式 ran / 现在分词 running / 过去分词 run / 复数 runs / 第三人称单数 runs；词形不可点 | ✅ | `D-详情-上滑-浅.png` |
| 未收录态 | hero `asdfqwzx` + 居左「未收录「asdfqwzx」」 | ✅ | `D-详情-未收录-浅.png` |
| 超长词目 | 45 字母词两行内缩字、不溢出 | ✅ | `V10` |
| compact 模式 | hero 24/30、音标 14/19、卡内边距 12/10、圆角 16、释义 15/22 | ✅（分享页正式使用时再验） | `D-详情-compact-浅.png` |
| 关于半模态 | `SheetSize.MEDIUM` + `ImmersiveMaterial THICK`；图标 64 圆角 14、名称 24/30、信息块、版本 1.0.0、MIT 全文 12/18 三级色 | ✅ 主控修正断行后重拍 | `V13-浅.png`、`V13-深.png`、`D-详情-关于半模态-底部-浅.png` |
| 「关于」入口（debug 包） | 标题栏"更多"图标 → 5 项原生下拉（关于与数据来源 + 4 个自测入口） | ✅ | `D-详情-更多菜单-浅.png` |
| 「关于」入口（release 包） | **修前**：按钮区深色像素 0 个（透明空壳）；**修后**：ⓘ 图标可见（1039 个），点击直达半模态 | ✅ 主控修正后复测 | `D2-主控-release-详情-透明按钮缺陷-浅.png`、`D2-主控-release-详情-修复后-浅.png`、`D2-主控-release-关于面板-浅.png` |
| 链路 | 首页置顶行 → 详情 → 点英文词 → 二次详情 → 返回 ×2 回首页；中文候选页行 → 详情 | ✅ 主控独立复测 + T4b hilog | `D2-主控验收记录.txt`、`D2-详情页-hilog.txt` |

**主控修正（2026-12-05 06:15–06:25，均亲自改码、重建、装机复测；`codelinter` 0 缺陷）**：
1. **release 包「关于」入口不可见**：HDS 标题栏菜单项没有图标就不绘制，release 构建只剩 1 项时也不生成溢出"更多"图标。改为「关于」项带 `sys.symbol.info_circle` 直接显示（`maxCount: 1`；`maxCount: 0` 实测会让整个菜单消失）。正式包 = ⓘ 直达，debug 包形态不变。手册 §4.2 与 `DESIGN.md` §2.4 / §5.2 / §5.6 / §10 已同步。
2. **无标签词条多 8 vp 空隙**：`TagRow` 无内容时外层固定 `margin top 8` 仍占位，改为按内容有无取 8 / 0。
3. **关于面板 MIT 全文断行参差**：字符串照抄 LICENSE 带硬换行，改为按段落合并（5 段，词句未改）。
4. **死代码**：`build()` 里 bindMenu 方案的 1×1 锚点 `Column` 已删除。

**对 T4b 汇报口径的更正**：其记录里的「`entry-default-signed.hap` = 85,452,008 字节」不成立——本轮未发生签名（`signingConfigs` 为空、`auth status` = Not logged in、`~/.ohos/config/` 无变化），模拟器上装的始终是未签名包。详见 `D2-主控验收记录.txt`。

**未验证项**：真机（沉浸光感材质、系统返回手势）⏸；「该词条暂无释义」空态无法真实触发（库内双空词条 0 条）；栈深 ≥32 改 replace 的保护未实测。

## 阶段 E · 分享详情页 — 模拟器验收通过（主控独立复测一条真实链路）

子智能体 T5 交付（2026-12-05 06:52）：整页重写 `pages/ShareLookup.ets`（探针页 → 正式页，603 行）；`text/DictParse.ets` 新增 `fallbackGloss`（首页置顶行与分享列表行共用）；`view/WordEntryView.ets` 新增 `clickableWords` 参数（分享页词不可点）；`entryability/EntryAbility.ets` 新增 `--ps debugPage sharepage` / `shareText` / `shareIsLink` / `shareDelayMs`；`pages/DevShareHost.ets` 预置 6 类文本；`string.json` +10 键。构建 0 error、`codelinter` 0 缺陷、release 编译检查 0 error（已恢复 debug 产物 85,479,216 B）。

| 项 | 实测值 | 判定 | 证据 |
|---|---|---|---|
| 顶栏 | 高 144 px = 48 vp（y 117–261）常驻；`关闭` Button 169×144 px（56×48 vp，右缘距屏 24 px = 8 vp）品牌色；DETAIL 顶栏返回 48×48 vp 热区 + 词目 | ✅ 主控 dumpLayout 复测 | `t5-list.json`（主控）、`V12-*` |
| 六态 + ERROR | LOADING（转圈 32 + `正在查「xxx」…`）/ SINGLE / LIST / DETAIL / EMPTY / UNSUPPORTED / ERROR 全部按 DESIGN §5.4 渲染，深浅色一致 | ✅ 主控逐张看图 | `V12-浅/深.png` ×12、`D-分享-空数据EMPTY-浅.png` |
| LIST 结构 | 行高 193 px ≈ 64 vp；生僻词在前；中文行 `老师 → teacher` / `瀑布 → fall`；汇总行 `另有 2 个词未收录：brillig, slithy` 14/19 @ y=1995（主控复测同值） | ✅ | `V12-LIST-*`、`D-分享-中文LIST-浅.png`、`D-分享-LIST汇总行-浅.png` |
| 词形回退行 | 分享列表行与首页置顶行共用 `fallbackGloss`；回归重拍文案一字不差 | ✅ | `D-首页-anesthetised-浅-重拍.png` |
| 英文词不可点 | 分享页英文释义一级色（详情页回归图仍品牌蓝可点，1246 个品牌色像素）；点词回调不触发 | ✅ 主控像素采样 | `D-详情-paradigm-回归*.png`、`V12-SINGLE-浅.png` |
| 真实链路 S09 | `paradigm` SINGLE，`share_first_result_ms`=58（主控复测 69）；短语 `in terms of` 60 ms | ✅ | `E-分享真实-SINGLE-*.png`、`E-分享页-hilog.txt` |
| 真实链路 S10 | 段落 LIST（hits=20 / missing=2，104 ms）→ DETAIL → 顶栏返回回 LIST | ✅ | `E-分享真实-LIST-段落.png` 等 3 张 |
| 真实链路 S11 | 链接 UNSUPPORTED（64 ms）；PLAIN_TEXT 图标照常出现（62 ms）；空文本被 ShareKit 在宿主侧拒绝（1003702002）；纯中文 EMPTY；3374 字符 LIST 233 ms | ✅（图片项未测） | `E-分享真实-*.png`、`E-预览-*.png` |
| 真实链路 S12 | 关闭 → 面板整体关闭 + `:share` 进程退出（主控复测 `ps` 仅剩主进程）；返回键 → 嵌入页销毁、面板仍在 | ✅ | `E-分享真实-关闭后.png`、`E-分享真实-返回键后.png` |
| Pinned 探查 | 二级页 `Edit pinned items` 可把 LiteDict 固定进 Pinned 分区（可拖拽排序）；**面板首屏方式区仍只有 Huawei Share / All**；长按无菜单直接进入 | ✅（主控以自身导航交叉证实） | `E-分享-Pinned-*.png` 5 张、API_NOTES §10.6 |

**主控复核记录（2026-12-05 09:00–09:05）**：预览 LIST 顶栏 / 关闭按钮 / 行高 / 汇总行 `dumpLayout` 数值与 T5 所报一致；真实链路自走一遍（宿主 → 面板 → All 二级页 Pinned 分区的 LiteDict → 嵌入页 SINGLE → 关闭），打点 `share_db_ready_ms=45`、`share_first_result_ms=69`、关闭后仅剩主进程；预览模式系统返回键正常结束 Ability。模拟器已恢复首页普通态。

**口径更正与说明**：①汇总行按任务书 14/19 二级色执行，`DESIGN.md` §5.4 / §10 已同步（偏离 10）；②LOADING 增加小号 LoadingProgress（偏离 9）；③任务书示例 "the, of" 实测在库，T5 改用实测不在库的 brillig / slithy 造词保证汇总行可见；④`瀑布` 首位候选实为 `fall`（数据序，格式不变）；⑤「词库准备中」文案因 copy 仅 49 ms 无法实拍（同一 @Builder 仅换文本，代码走查 + LOADING 截图佐证）。

**未验证项**：真机（分享链路 / 材质）⏸；图片分享时图标不出现未测；边缘返回手势 ⏸（模拟器无法合成）。

## 真机验收 · nova 16（EMA-AL10，HarmonyOS 7.0.0.111 API 26，1280×2800 @120Hz）— 完成（2026-12-05 10:15）

签名链路：用户完成 `devecocli auth login` → 工程根 `devecocli signature generate --type debug`（不加 `--force`）→ LiteDict 四件套生成于 `~/.ohos/config/`（md5 已档，WalkProbe 基线未动）→ signingConfigs 自动写入 → `hvigorw assembleHap` 出 **`entry-default-signed.hap` 85,561,872 B** → `hdc install` 成功。

| 项 | 实测值 | 判定 | 证据 |
|---|---|---|---|
| 冷启动 TotalTime | 133 / 183 / 143 ms（中位 **143**，`aa start -W` 放参数最后） | ✅（≤1500） | `R-S14-真机-冷启动与内存.txt` |
| S16 内存 | idle PSS 40,445 kB → autoDetail 200 后平台期 **55.3–56.0 MB**（三测稳定）→ 差 **+15.6 MB** | ✅ 预算达标（≤20 MB） | 同上 |
| 详情就绪 | `detail_ready_ms` n=200：p50=17 / p95=37 / max=74 | ✅（≤50 按 p95） | `R-T6-真机-hilog.txt` |
| 帧率 | SP_daemon 20 s 滑动采样：jitters 24 样本全 ≤11.1 ms，**无 >100 ms 卡顿**；fps 计数窗口受限（20 窗口仅 1 个报 25） | ✅（按 jitter 判定） | `R-S14-真机-SPdaemon-fps.txt` |
| S09 分享单词 | 宿主页 → 分享（TEXT）→ **面板首屏方式区直显 LiteDict** → 嵌入页 SINGLE：`share_db_ready_ms=102`、`share_first_result_ms=104` | ✅（≤800；**"≤3 步"真机达成**） | `R-分享-面板首屏-三方入口-深.png`、`R-分享-嵌入页-SINGLE-深.png` |
| S12 分享关闭 | 关闭 → `:share` 进程退出（`ps -ef` 仅剩主进程） | ✅ | 同上日志 |
| S13 沉浸光感 | 深浅色详情 / 首页截图：材质联动、状态栏融合正常；边缘返回手势（uinput 左缘滑）详情 → 回首页 | ✅ | `R-详情-paradigm-深/浅.png`、`R-边缘返回-详情回首页-深.png` |
| 首页 / 联想 / 详情 | 深色空态、`par` 联想列表（词频排序）、par / paradigm 详情卡全正常 | ✅ | `R-首页-*.png`、`R-详情-*.png` |

**未测（真机）**：读屏走查（需开无障碍服务）、旋转（需人工转屏）、S10 段落 LIST / S11 图片分享真机复测（模拟器已过，系统层差异风险低）。

**真机特有发现**：见偏离 22（`aa start -W` 参数顺序、系统弹窗残留、SP_daemon fps 口径）与偏离 19 更新（分享面板首屏三方入口，真机与模拟器行为不同）。

## 发版前改进三项（2026-12-05 下午）— 真机验证通过

> 背景：MVP 真机验收完成后，用户提出三项发版前改进：USB 调试时屏幕常亮、120Hz / 自适应帧率确认、测试工具入口隐藏。改动文件仅 `WordDetail.ets` / `EntryAbility.ets` / `string.json`，另新增屏幕常亮开关脚本 `stay-awake.sh`（通用设备脚本，现放在 hm 工作区根目录）。

### 1. USB 调试时屏幕常亮 — 通过（hdc 覆盖灭屏时间）

- 设备开发者选项**没有**"充电时屏幕不休眠"开关（`dumpLayout` 全页条目：充电温度限制 / 自动系统更新 / USB 调试 / 显示刷新频率 / 关闭充电 / 阳光下可读性提升 / 系统 trace 跟踪），无法做持久开关。
- 采用 `hdc shell power-shell timeout -o 86400000` 覆盖系统灭屏时间（命令回显 `Override screen off time to 86400000`，立即生效；重启自动恢复，不写系统设置）。
- 便捷脚本 `hm/stay-awake.sh`（hm 工作区根目录，通用设备脚本）：无参数 = 开↔关切换，`on [小时]`（默认 24）、`off`（调 `power-shell timeout -r`）、`status`；双向切换已实测（设备回显 Override / Restore）。
- 注意：覆盖与充电状态无关（插不插 USB 都生效），调试结束建议 `off`；屏幕长亮有耗电与烧屏风险。

### 2. 120Hz 与自适应帧率 — 结论：当前 App 实测 90Hz，智能档下应用层无法突破

实测方法：`hidumper -s RenderService -a screen` 读 activeMode；`clearFpsCount` 清空计数 → `uitest uiInput fling` 操作 → `fpsCount` 读各刷新率帧数。

| 实验 | 结果 | 判定 |
|---|---|---|
| 屏幕能力 / 系统设置 | 支持 60 / 90 / 120 三档；"屏幕刷新率"当前为**智能**（最高 120Hz，系统按场景调度） | — |
| App 详情页连续滑动 8 次 + 静止 | `Refresh Rate:90, Count:718`，**无 120 帧**；`activeMode=90` | App 实际 90Hz |
| 对照：系统 UI 通知栏下拉/上收 3 轮 | `Refresh Rate:120, Count:2075`（另 90Hz 6 帧） | 硬件与系统策略可达 120 |
| 决定性实验：应用显式请求 120 | 隐藏开发者工具里 `displaySync.setExpectedFrameRateRange({min:0,max:120,expected:120})` 起 10s 探针（每帧更新 1px 透明 Text 触发真实绘制），2s 回调 210 帧；期间 `fpsCount` 仍只有 90Hz 594 帧，`activeMode=90` | 系统未采纳请求 |

结论：智能档下三方普通应用的场景上限是 **90Hz**；应用层（DisplaySync / 动画 `expectedFrameRateRange`）无法突破。要 120 只能把系统设置切"高"（系统明示"耗电明显增加"），与自适应降耗冲突。**App 不引入任何锁帧代码**——系统已按场景调度（普通应用 90 / 系统 UI 120），这就是"丝滑 + 降耗"的平衡；Code Linter `@performance/no-high-loaded-frame-rate-range` 也禁止锁定最高帧率。

补充事实：`display.getDefaultDisplaySync().refreshRate` 在真机返回 **120**（屏幕默认值），与 RS `activeMode=90` 不一致；诊断面板文案已标"（Display 报告）"避免误导。证据：`notes/evidence/R-帧率-智能档实测.txt`、`R-系统-屏幕刷新率-智能.jpeg`。

### 3. 测试工具入口隐藏 — 通过

- 详情页标题栏菜单只剩「关于与数据来源」；原 DEBUG 构建的 4 个自测项（分享自测 / 查询自检 / 查询层自检 / 卡片对比）已从菜单移除，不再生成"更多"溢出图标。
- 新入口：**关于半模态 → 版本号 800ms 内连点 7 次**（toggle）打开「开发者工具（仅调试构建）」面板：屏幕刷新率（Display 报告）+ 刷新、120Hz 请求测试（10s）、4 个自测页入口。连点展开/收起均经 `uitest click` + `dumpLayout` 验证。
- 仅 `BuildProfile.DEBUG` 生效：release 包版本号连点无响应，界面与正式版一致。
- 新增调试参数（仅 debug 包冷启动读取）：`--ps openAbout 1`（详情页直接展开关于半模态）、`--ps devTools 1`（直接展开开发者工具面板，自动化验收用），配合原有 `--ps detailWord <词>`。
- 证据：`notes/evidence/R-开发者工具-面板-深.jpeg`、`R-关于-连点收起后-深.jpeg`。

构建装机：`hvigorw assembleHap`（signed 包）→ `hdc install -r` 覆盖安装成功，以上均在本包实测。

## 首页三态悬浮搜索改版（2026-12-05 晚）— 模拟器验证通过（真机随下次装机复验）

用户提出：核心元素只有输入框，常驻顶端不美观。改版（DESIGN v1.1 §4.1）：**hero**（空输入未获焦）搜索框悬在 61.8% 屏高、上方 Lexio 字标；**docked**（获焦或有输入）搜索框飞顶、背后从屏幕顶展开 THIN blur 悬浮玻璃条（状态栏+64，下沿 1px 分割线），列表全屏滚动、行从玻璃条下穿过；**回位**=清空后点外部失焦（清空未失焦时留顶）。`HdsNavigation` 退化为纯路由容器（hideTitleBar），键盘显式 RESIZE（默认 OFFSET 会与飞顶动画叠加抖动），动画统一 `curves.springMotion()`。

证据（模拟器 Phone_700，浅色+深色各场景，`notes/evidence/U1-*.jpeg` 八张）：hero 构图（U1-首页hero黄金位-浅）、聚焦飞顶+玻璃条+键盘（U1-首页聚焦飞顶玻璃条-浅）、结果悬浮（U1-首页结果悬浮parad-浅）、滚动穿透（U1-首页结果滚动穿透-浅）、清空留顶（U1-首页清空留顶-浅）、回位（U1-首页回位hero-浅）、深色结果态（U1-首页结果悬浮serendipity-深）、详情返回悬浮还原（U1-首页详情返回悬浮还原-深）。`codelinter` 0 error / 0 warn；autoType 打点正常（home_render_ms 1–3ms，管线未受影响）。模拟器无光感：玻璃条降级为半透明浅灰底、行被遮无残影，页面成立（DESIGN §8.3）；真机光感模糊待复验。

### 后续裁决（同日深夜，已覆盖上段的玻璃条方案）

用户上手后否掉纯模糊方案、拍板路线 A：**三页标题栏统一 HDS 原生渐变雾幕**（`ScrollEffectType.GRADIENT_BLUR`）。上段的 THIN 玻璃条与 `hideTitleBar` 已被 DESIGN v1.2 取代。

## 标题栏渐变雾幕统一 + 内容块边界规则（2026-12-05 晚 v1.2/v1.3）— 真机 nova 16 验证通过

**用户的三次输入**：①详情页标题栏压住状态栏；②详情页顶部也要官方渐变；③"结果块的初始上沿应该在羽化起始边界，下沿应该直接到手机屏幕底部（占满整个屏幕）；详情页也应该是同样的规则"。

**实现**：
- 三页标题栏统一 `GRADIENT_BLUR`（`maskExtraHeight 40` / `blurRadius 60` / `Color.Transparent` 底 / `blurStrategy ENABLE` / `enableScrollEffect:false` 常驻）。`HdsNavDestination` 开 `avoidLayoutSafeArea: true` 让返回 / ⓘ 避让状态栏（`enableComponentSafeArea` 实测对它无效）；浅色下雾幕是白纱，默认白色图标会被洗掉 → `backIconStyle`/`menuStyle` 显式 `comp_background_gray` 圆底 + `icon_primary`，GlossWords 另给 `titleStyle.mainTitleColor`。
- **雾幕几何（最值钱的一条）**：HDS 的 MaskBlur 从**屏幕顶**起画、本身已盖住状态栏，所以雾幕下沿 = 标题栏高 + `maskExtraHeight`，**不能再叠加状态栏高度**。旧 `fogBottom = statusBarH + 56 + 40` 多算 40vp，导致结果块离雾幕下沿空出一大截。改为 `56 + 40 = 96vp`（nova 16 实测雾幕在 ≈95vp 处完全羽化到清晰）。
- 首页结果列表首个空 item 改为 `fogBottom`（= 96vp，去掉 +8），首行上沿正好贴羽化带外沿。
- **页面铺满屏幕**：`ignoreLayoutSafeArea` 的文档写明——组件若没被设成 matchParent，**只改位置不改尺寸**。页面默认只占安全区（nova 16：状态栏 129px + 导航指示条 88px，可用高 731vp = 2303px），且错误地再被上移 129px，导致列表内容被裁在屏幕底边上方 217px。修法：页面 Stack 显式 `height(pageH)`（800vp）+ `ignoreLayoutSafeArea([SYSTEM],[TOP,BOTTOM])`，列表 / 滚动区铺到 2520px 物理底边，导航指示条只作悬浮条压在上面。
- 详情页 / 中文候选页顶部留白 48 → **40（= `maskExtraHeight`）**：内容首块上沿正好落在雾幕下沿（≈136vp），hero 不被雾糊。中文候选页的留白同样做成滚动内容里的第一个空 `ListItem`（`List.padding` 是视口内缩，不能用于顶部留白）。
- **按压态残留**：`stateStyles({pressed})` 在列表拖动滚动后收不到 Up/Cancel，慢拖会留下多行高亮灰块（用户截图里一次 5 行）。改为 `onTouch` 自管：Down 亮起，Up / Cancel / 位移 > 6vp 立即熄灭。

**真机验证（nova 16，1152×2520，密度 3.15；证据 `notes/evidence/v13-*.jpeg` 11 张）**：
- 首页结果页浅/深色：首行上沿贴雾幕下沿、列表铺到物理底边、上滑行穿进雾幕被空间渐变羽化；
- 详情页浅/深色：hero 清晰（不被糊）、卡片区铺到底边、滚动到底无白条、滚动时正文在标题栏下被羽化；
- 中文候选页（数据库管理）：标题 / 返回键清晰、候选块从雾幕下沿起排；
- 未收录提示在雾幕下 64vp；hero 态回归正常；键盘弹起时胶囊留顶、结果在键盘上方可见；
- 慢拖后无按压态残留；点行压栈详情正常；
- `codelinter` 0 error / 0 warn（1 条既有 start-window-icon 建议，与本轮无关）；构建 0 error。


## 搜索框二次输入修复（2026-12-05 深夜 v1.4 终版）— 真机 nova 16 真键验证通过

**用户反馈**："在搜索框中第一次搜索出结果之后再修改搜索框中的内容不会自动触发第二次搜索"；中途追加："在真机上输入 word 为什么只显示出 w，再追加内容也不会新搜索"（后者是第一版修复引入的回归，终版一并解决）。

**复现与定位**：日志证明 `searchHome` 每次都被触发并返回（`home_search_ms` 连续多行），**是 UI 没刷新而不是没搜索**。真机对照实验实锤：清空后逐键打 `d→dk→dkk`，列表只显示 `d` 的结果（字母 D 词条）并停在它上面；`query=dk`/`query=dkk` 两次搜索都正常执行但列表纹丝不动——凡 `this.result` 从旧对象换成新对象，列表就不刷新；从 `null` 换成对象（清空后再打字）会重建节点，所以看起来正常，掩盖了问题。

**根因与修复**（三处叠加，前两条同根源）：
1. `notFoundState(text: string)` 把待显示词作为 `@Builder` 的**按值参数**传入——string 是快照，状态变化不刷新 builder 内 UI（"未收录 xxx"停在旧词）。改为无参 builder 内部直接读 `this.result`。
2. **列表侧同坑**：`suggestionList()` 里 `this.enItems(this.result)` 传 `HomeResult` 对象——对象同样是快照引用，`this.result` 赋新对象时 builder 内部仍渲染旧对象（这就是"第二次搜索列表不更新"的真因）。`enItems`/`zhItems` 同改无参 builder 直接读 `this.result`（null 防护 if + 闭包内 `!` 断言）；`ForEach` 键值加 `idx` 前缀（位置敏感的 `showDivider` 随新数组重建，避免同键复用不更新）。
3. **`!!` 双向绑定回退（第二版回归的根因）**：`Search({ value: this.input!! })` 在真机输入法下，value 随打字被 onChange 回写反复重施加，打断 IME 组合输入——英文逐键只进得去首字符（"word" 只剩 "w"）。真机输入法的正确姿势是**value 与打字路径解耦**：`Search({ value: this.boxText })`，`boxText` 是只在程序化填词（debug 预填 `--ps homeInput` / autoType）时写入的独立 `@Local`，用户打字只走 `onChange`，组件文本由 Search 自己持有。

**真机真键验证（nova 16，实体屏幕键盘逐键点按，证据 `notes/evidence/v14-真键*.jpeg` + `v14-拼音*.jpeg`）**：
- 英文逐键 `w→wo→wor→word→words`：每键触发搜索（`query=` 日志逐词正确），列表实时刷新为当前词结果（`v14-真键words列表实时刷新.jpeg`）；
- 删字回退 `words→word`：列表同步回退（`v14-真键删字回退刷新.jpeg`）；X 清空回空态；
- 拼音组合输入 `ni`：组合串完整存活（不被 value 打断），候选栏正常，空格上屏「你」触发中文搜索出 you/your（`v14-拼音组合上屏中文搜索.jpeg`）；
- debug 预填回归：`--ps homeInput word` 冷启直达结果页，预填后聚焦删字 `word→wor` 编辑正常（boxText 残留不干扰打字路径）；
- 未收录提示连续编辑逐字同步、清空 / 重新输入 / 进详情返回再改词均回归正常（前版证据 `v14-修复*.jpeg` 3 张，注入方式，保留作历史）；
- `codelinter` 0 error / 0 warn（1 条既有 start-window-icon 建议）。

**底部黑色小条（→ 已由 2026-12-13 v1.5 解决，见上节）**：用户曾反馈"lexio 底部还有一小段黑色"。主控逐像素采样未复现（首页结果/未收录、详情页滚动到底、中文候选页、分享预览、关于半模态，浅色均为主题底色铺到 y=2519 物理底边，深色全黑无可分辨色带）。用户表示"先不管"；2026-12-13 用户以模拟器截图再次反馈"搜索结果页底部空白、与详情页不对称"，定位为三个 List 的视口 `padding bottom: 32` 裁剪，已修复——当时采样只核对底色、漏核列表内容覆盖。

## 列表底部铺满修正（2026-12-13 v1.5）— 模拟器 + 真机 nova 16 验证通过

**用户反馈**（附模拟器窗口截图两张）："详情页面的最下方可以铺满到屏幕最底部，而搜索结果页面最下方还有一小片空白，这两个不对称。我希望所有页面都可以铺满到最下方。"——即 v1.4 搁置的"底部黑色小条"的真身：当时逐像素采样只核对**底色**（页面 Stack `height(pageH)` 本就铺满，底色是主题色），漏掉了**列表内容覆盖**到没到底边。

**定位**：三个列表把 32vp 底部留白错加在**视口**上——`Index.suggestionList` / `GlossWords` / `ShareLookup.listBody` 的 `List.padding({ bottom: 32 })`。ArkUI 的 `List.padding` 是视口内缩（与 §4.3 记录的顶部留白同机制），滚动可视区被硬裁在屏幕底边上方 32vp，出现空白条。详情页铺满是因为同款 32 在**内容层**（`WordEntryView` 内部 `padding bottom: 32`，随内容滚动），视口本身满格。

**修复**（三页同改）：视口去掉 `.padding({ bottom: 32 })`，末尾滚动留白改为最后一个空 `ListItem`（高 32vp，与详情页内容层同源）——列表块体一路铺到屏幕物理底边，导航指示条只作悬浮条压在上面（DESIGN §5.1 v1.3 边界规则）。

**验证（Phone_700 模拟器，1320×2232 px）**：
- 首页联想（`--ps homeInput he`）：`dumpLayout` List bounds = `[0,117][1320,2232]`，**底边 = 物理底边**；截图 `v15-首页he列表铺底.jpeg`（末行完整贴底，指示条悬浮其上）；
- 中文候选页（首页"老师"→ 点"老师傅"）：GlossWords List bounds = `[0,285][1320,2232]`，底边贴底；截图 `v15-中文候选页老师傅.jpeg`；
- 分享页 LIST 预览（`--ps debugPage sharepage --ps shareText …`）：末行 "the" 完整贴底无空白条；截图 `v15-分享LIST预览铺底.jpeg`；
- 详情页回归（浅色 he / 深色 paradigm `--ps colorMode dark --ps detailWord paradigm`）：本就正确，深浅色各复核一张未回归；
- `hvigorw` 0 error，增量构建通过。

**工具链重要发现（同日，详见 API_NOTES §10.3）**：`hdc install -r`（覆盖安装）在模拟器上可能不真正生效——旧进程继续跑旧代码，表现为 onCreate 拖 33–59 s、`aa start --ps` 调试参数全部丢失、`snapshot_display` 回旧帧假象；`hdc uninstall` + 干净 install 后一切正常。为此在 `EntryAbility.onCreate` 顶部加了无条件诊断日志 `want_params=<JSON>`，一眼判断启动参数是否到达。

**真机复验（nova 16，2026-12-13 当日装机，EMA-AL10，OTA 后 7.0.0.130）**：
- 干净安装（uninstall + install，signed 包同签名身份），`want_params` 日志确认参数到达、db_ready 236 ms；
- 首页联想列表 `dumpLayout` List bounds = `[0,129][1152,2520]`，底边 = 当前显示模式物理底边（2520）；深色截图 `v15-真机首页he列表铺底-深.jpeg`（末行 heat 完整贴底，指示条悬浮其上）、浅色 `v15-真机首页he列表铺底-浅.jpeg`（末行 heavy 贴底）、详情页深色回归 `v15-真机详情head深色回归.jpeg`；原生渐变雾幕在真机正常（列表首行穿入雾幕被模糊，截图可见）；
- **环境注意两点**：① 设备已 OTA 到 7.0.0.130（12-05 验收时 7.0.0.111），且当前帧缓冲为 **1152×2520**（原生 1280×2800 的 90%，智能分辨率档）——后续真机像素级测量以此口径为准；② .130 上自动化**无法唤醒/解锁屏幕**（`aa start` 报 10106102 "screen is locked…cannot be unlocked automatically"，`power-shell wakeup` / 电源键 / 轻点注入均无效或仅部分生效），装机测试前需人工点亮解锁一次（轻点屏幕可唤醒）。

## 主页字标"关于"入口 + 关于面板抽出共用（2026-12-13 v1.6）— 模拟器验证通过（真机待复验）

**用户需求**："在 Lexio 的主页 logo 上加一个功能，点击 logo 可以展示 App 的基本信息。"核对现状：关于半模态此前只有详情页标题栏 ⓘ 一个入口（F8 / V13），首页没有任何入口——缺的是入口，不是页面。

**实现**：
- 关于面板内容（图标 / 名称 / 定位 / 数据来源 / 协议 / 词条数 / 版本号）连同隐藏开发者工具（版本号连点 7 次）从 `WordDetail` 抽成 `view/AboutSheet`，`bindSheet` 参数由 `aboutSheetOptions` 统一导出；首页 hero 字标与详情页 ⓘ 共用同一组件。`WordDetail` 由 684 行减到 354 行。
- hero 字标外观不变：透明 `Button(ButtonType.Normal)` 包字标（系统默认按压反馈，不做缩放），热区 = 字标 + 左右 16 / 上下 9（总高 48vp，DESIGN §8.2），`accessibilityText` = `关于 Lexio`；外层 Row 全宽只做居中、自身不可点。
- 调试参数：`--ps openAbout 1` 首页也消费（与 `--ps detailWord` 同给时让给详情页，原口径不变）；`--ps devTools 1` 改由 `AboutSheet` 消费。
- 自测入口跳转由已废弃的全局 `router.pushUrl` 改为 `this.getUIContext().getRouter().pushUrl`，编译告警 `'pushUrl' has been deprecated` 随之消失。

**验证（Phone_700 模拟器，1320×2232 px，3 px/vp；uninstall + install 干净装机）**：
- **字标位置零偏移**：`dumpLayout` 字标 Text bounds `[569,1157][751,1247]`（= 旧写法的 (744×0.618−20−54)×3 = 1157.4 px）；与 v1.1 改版后基线 `U1-首页hero黄金位-浅.jpeg` 逐像素比对，字标暗像素外接框均为 `(575,1174)–(747,1228)`。（留档 `V01-浅.png` 是 v1.1 之前的老布局，不能作本项基线。）
- **热区与边界**：透明 Button bounds `[521,1130][799,1274]` = 278×144 px（≈ 93×48 vp）。`uitest click` 实测：字标中心 (660,1202)、左右内边距 (540 / 780,1202) 均打开（日志 `home_about_open`）；同一行远端空白 (100,1202) 不打开；点蒙层 (660,400) 关闭；关闭后整幅截图与初始逐像素一致（PNG 对照，差异外接框 None）。证据 `V13b-首页hero-浅.jpeg` / `-深.jpeg`。
- **面板**：`V13b-关于面板-浅.jpeg` / `-深.jpeg`，内容同 V13（`收录 770,611 个英文词条` 已填入）。
- **回归**：`--ps openAbout 1` 首页直开；`--ps detailWord run --ps openAbout 1` 仍由详情页直开；详情页 ⓘ 打开同一面板（`V13b-详情页关于入口回归-浅.jpeg`）；版本号连点 7 次展开开发者工具面板（`V13b-开发者工具面板-关于内-浅.jpeg`）；点「分享自测」进入分享宿主页；`--ps openAbout 1 --ps devTools 1` 面板直出——均通过。
- **与旧包对照**（`git archive HEAD` 导出改动前代码在 `/tmp` 单独构建装机，不动工作区）：从自测页返回后"关于"半模态被收起是**原有行为**（旧包同样 `数据来源` 节点消失；页面跳转时系统收起半模态，见 API_NOTES §10.10）；重开面板后开发者工具仍为展开态——旧包如此，新包把展开标志放模块级 `devToolsExpanded`，行为对等。
- `hvigorw` 0 error。

**未验**：真机 nova 16 未连接，按压反馈观感与点按手感待下次装机复验；读屏对「关于 Lexio」的播报 ⏸（模拟器无读屏，`dumpLayout` 不导出 `accessibilityText`，见偏离 21）。

## "关于"半模态扉页改版（开发者、开源仓库与双 MIT 许可，2026-12-14 v1.7）— 模拟器验证通过（真机待复验）

**用户需求**：在应用信息页加入开发者信息（Hauryn Lee，与包名 `me.hauryn.litedict` 对齐）、开源仓库地址（`https://github.com/GowayLee/lexio`）、开源协议与版权信息，追求走心且克制的独立开发者质感。

**实现**：
- `view/AboutSheet.ets` + `string.json`：顶部新增三枚硬核徽章（`v1.0.0` / `零权限` / `MIT 开源`）；内容分为「关于与开源」（开发者 `Hauryn Lee`、开源仓库 `github.com/GowayLee/lexio`、版权与开源协议 `MIT License · © 2026 Hauryn Lee`）与「词库数据」（`ECDICT · 收录 770,611 词条`、词库许可）两张 20vp 圆角卡，两份 MIT 全文默认折叠、点按在内嵌浅底框展开（可长按选取复制）；底部为两行扉页落款，继续承载 DEBUG 7 连点开发者工具入口。
- `aboutSheetOptions` 的 `detents` 扩为 `[SheetSize.MEDIUM, SheetSize.LARGE]`，外层预留 18vp 避让系统拖拽条；外链统一走 `UIAbilityContext.openLink(url, { appLinkingOnly: false })`（**零权限零网络**），异常时自动降级写入系统剪贴板并弹原生 Toast；长按 400ms 直接复制链接并加抬手防串触保护；两处外链行抽成单参对象接口 `AboutLinkRowParams` 的 `@Builder`（按引用传参确保异步词条数刷新）。

**验证（Phone_700 模拟器，1320×2232 px，uninstall + install 干净装机）**：
- **静态检查与构建**：`codelinter entry/src/main/ets/view/AboutSheet.ets` 0 缺陷；`hvigorw assembleHap` 0 error、`AboutSheet.ets` 0 warn。
- **视觉与布局（均已看图）**：`MEDIUM` 首屏完整展现标头 + 徽章 +「关于与开源」整卡（`V13c-关于首屏-浅.jpeg` / `-深.jpeg`）；`MEDIUM` 内滚动顶部在拖拽条下方 18vp 干净裁切；拖至 `LARGE` 一屏呈现全部两张卡与扉页落款（`V13c-关于全览-浅.jpeg` / `-深.jpeg`）；`770,611` 词条数经单参 `linkRow` 异步渲染命中。
- **折叠展开**：点按「版权与开源协议」展开 Lexio MIT 全文（`V13c-关于许可展开-浅.jpeg`），再点收起；点按「词库许可」确认 ECDICT MIT 全文展开（`Copyright (c) 2025 Linwei` + `Permission is hereby granted`）。
- **外链与剪贴板交互**：最终包从首页点字标打开面板 → 长按开源仓库行触发 `about_link_copied url=https://github.com/GowayLee/lexio` + 系统原生胶囊 Toast「已复制仓库链接」（未误触外链）→ 轻点开源仓库行触发 `about_link_open url=https://github.com/GowayLee/lexio` + `EntryAbility onBackground` 成功拉起系统浏览器。
- **回归与大字号**：底部落款 7 连点展开开发者工具面板正常（`dev_tools_tap count=1..7` → `dev_tools_open`，`开发者工具（仅调试构建）` 渲染）；详情页 `--ps detailWord paradigm --ps openAbout 1` 回归一致；3.2× 最大字号下副标题居中折行、「开发者」与 `Hauryn Lee` 自动整行落排不拆词（`V13c-关于最大字号-浅.jpeg`）。

**未验**：真机 nova 16 的沉浸光感材质表现与拉起真机浏览器体验待下次装机复验；无浏览器设备的降级分支经代码审查、模拟器已内置浏览器未走到失败分支。

## 阶段 F · 性能与整体验收 — 模拟器验收完成（S16 内存一项未达标，已记录方案）

子智能体 T6 交付（2026-12-05 09:40）：`entryability/EntryAbility.ets` 新增 `--ps fontScale max|<n>` / `autoDetail <n>` / `autoType 1`；`text/DictParse.ets` 新增 `squashSpaces`（显示层压连续空白，查询输出零改动）；`Index.ets` / `ShareLookup.ets` / `WordEntryView.ets` 渲染处接入；`DevQueryCheck.ets` 破坏按钮加确认框、`DevRepoCheck.ets` 新增 debug-only「清除词库落盘数据」按钮（同款确认框）；`WordDetail.ets` 加 autoDetail 就绪计数。黄金集 19/19 回归 PASS。构建 0 error、`codelinter` 0 缺陷。

| 项 | 实测值（模拟器 debug 包） | 判定 | 证据 |
|---|---|---|---|
| 冷启动 TotalTime | 5 次中位 **105 ms**（89–119） | ✅（预算 ≤1500 真机口径） | `F-S14-冷启动TotalTime.txt` |
| 词库首启落盘 | 删库后首启 copy 52 ms，首帧先渲染；二次 reuse 0 ms | ✅ | `F-S02-*-hilog.txt` |
| 精确查询 p95 | SQL ×200 **p95=1 ms** | ✅（≤10） | `F-S14-查询基准-hilog.txt` |
| 2 字符前缀 p95 | Q2 'co' ×200 **p95=6 ms**（"50 前缀"无现成入口，按许可代替并注明） | ✅（≤20） | 同上 |
| 输入到刷新 p95 | `home_render_ms` ×33 **p95=13 ms**（不含 60 ms 防抖） | ✅（≤100） | `F-autotype统计.txt` |
| 详情页就绪 p95 | autoDetail 200 ×2 轮 **p95=12 ms** | ✅（≤50） | `F-autodetail-hilog.txt` |
| 分享首条结果 | 引用阶段 E：58–104 ms、3374 字符 233 ms | ✅（≤800） | `E-分享页-hilog.txt` |
| 内存 PSS | 空闲 47 MB → 200 连查后 **93 MB 平台期（主控复测）／148 MB（T6 当轮）**；ark ts heap 6→28 MB（复测口径）；不回落但不再增长 | ⚠️ 预算内但见偏离 20 | `F-pss-*.txt` + 主控 hidumper 复测 |
| 帧率 | SP_daemon 在 x86 模拟器 fps=0 / NA | ⏸ 偏离 21 | `F-spdaemon-*.txt` |
| HAP 体积 | debug 85,509,774 B = 81.51 MiB；release 85,134,166 B | ✅ | `F-S01-构建产物.txt` |
| S16 其余 | 无 crash；切后台 / 灭屏 / 解锁恢复 ✅；旋转 ⏸ | ✅（旋转 ⏸） | `F-S16-*.png` |
| S17 / V15 | `fontScale 3.2` 下首页 / 详情不崩不截断；无障碍控件清单经代码核对 | ✅（读屏 ⏸） | `F-V15-*.png` |
| V14 | 四个调试页 + 两处确认框（正文写明后果与文件路径，取消为默认焦点） | ✅ | `F-V14-*.png` |
| 连续空白修复 | `rebbe` 行两全角空格压成一个（残余宽度为全角标点字形自带空白，正常） | ✅ | `F-首页-rebbe-空白已压缩-浅.png`（主控逐列像素核对） |
| 黄金集回归 | squash 后 19/19 PASS（查询层输出零改动） | ✅ | `F-黄金集回归-squash后.txt` |

**主控复核（2026-12-05 09:45–09:55）**：cold 启 idle PSS 47,160 kB；`--ps autoDetail 200` 自跑一轮（`auto_detail_end done=200 timeout=0`），静置后 hidumper 三连测 93.2 / 93.3 / 93.2 MB 稳定——确认"到平台期、非无限增长"，量级与 T6 的 148 MB 存在 GC 时机差异，取区间记载。`squashSpaces` 调用点逐一核对只在渲染层、ForEach key 用原文；确认框截图与代码核对一致。

**S16 内存结论（偏离 20）**：预算"查词 200 次前后差 ≤20 MB"未达标（实测 +46~+100 MB，视 GC 时机），特征是 50 s 内到平台、100 s 稳定、无 crash——更像 ArkTS 堆高水位 / ArkUI 导航转场缓存而非泄漏。**后续方案**：① 固定 20 词循环 200 次，区分"每唯一词条缓存"与"每页面周期增长"；② 若为导航缓存，评估详情页单实例复用或主动释放；③ 真机（内存更大、GC 更积极）复测后再定是否立项优化。真机不在线，先挂起。

**未验证项**：帧率（模拟器工具限制）⏸、读屏走查 ⏸、旋转 ⏸、真机全部口径 ⏸。

## 工程与构建现状（阶段 C 合并后的快照，2026-12-05）

- 工程路径：`lite-dict/LiteDict/`（`devecocli create` 脚手架 + 手工调整）。
- 基线：`compatibleSdkVersion = targetSdkVersion = "26.0.0"`，`runtimeOS: HarmonyOS`，单模块 `entry`，`deviceTypes: ["phone"]`，`bundleName com.example.litedict`，**无 `requestPermissions`**（含 INTERNET）。
- 已移除模板 `EntryBackupAbility`；module.json5 本轮新增 `extensionAbilities`：`ShareLookupAbility`（type share，exported，label `$string:share_ability_label`="查词典"，icon `$media:share_icon`，skills `ohos.want.action.sendData` + `uris[{scheme:file, utd:general.text, maxFileSupported:1}]`——**未**追加 general.plain-text，实测父类型已覆盖）。
- 应用显示名 `LiteDict`；图标为设计成品（分层图标 + startIcon + 单色分享图标 `share_icon.svg`）；`rawfile/ecdict.db` 正式库（sha256 `b53e0c39…cf90`，84,631,552 B）。
- 本轮新增/修改（A3 + DictDb 加固）：`store/DictDb.ets`（prepareOnce 统一路径 + 至多一次自愈 + 60 秒 .tmp 年龄保护）、`pages/DevQueryCheck.ets`（debug 破坏按钮×2）、`pages/Index.ets`（**移除词库预热** + 分享自测入口）、`entryability/EntryAbility.ets`（debug `--ps debugPage share|query` 直达）、`shareability/ShareLookupAbility.ets`、`shareability/ShareSessionHolder.ets`、`pages/ShareLookup.ets`、`pages/DevShareHost.ets`、`main_pages.json`（+2 页）、`string.json`（+`share_ability_label`/`home_dev_share_button`）。全工程 V2 状态管理，颜色只用 `sys.color.*`。
- 阶段 C 新增 / 修改：`store/DictRepository.ets`、`text/DictText.ets`、`text/DictParse.ets`、`model/DictTypes.ets`（追加，现 172 行）、`common/DumpShape.ets`、`common/DevCases.ets`（生成）、`pages/DevRepoCheck.ets`、`main_pages.json`（+1 页，共 5 页）、`entryability/EntryAbility.ets`（debug 直达新增 `repo`）、`pages/Index.ets`（临时首页加"查询层自检"按钮，debug）。
- 构建：`hvigorw assembleHap --mode module -p product=default` 成功。产物 `entry-default-unsigned.hap` = **85,178,530 字节 = 81.24 MiB**（预算 ≤ 85 MB，MiB 口径即 89,128,960 字节；词库 84,631,552 B 原样存储）。已装模拟器（主控 2026-12-05 04:30 用当前源码构建并装机）。
- 静态检查：`codelinter entry/src/main/ets` **0 缺陷**（ShareLookup 的 onAreaChange 高频日志告警已通过去重+移出回调消除）；全量构建 **0 error / 44 warning**（42 条 "Function may throw exceptions" 提示性告警，集中在 fs/hilog 相关同步调用；2 条 `router.pushUrl` deprecated——临时首页与 Index 跳转，正式首页改 Navigation 后自然消失）。`devecocli check lint` 封装仍报 0 文件（见"偏离与待决"2）。
- 签名：仍待 `devecocli auth login` 后补做（见"偏离与待决"1）。
- 阶段 F 新增 / 修改（2026-12-05 09:40 快照）：`EntryAbility.ets`（+`fontScale` / `autoDetail` / `autoType`）、`text/DictParse.ets`（+`squashSpaces`）、`Index.ets` / `ShareLookup.ets` / `WordEntryView.ets`（渲染处接入压空白 + autoDetail / autoType 驱动）、`DevQueryCheck.ets` / `DevRepoCheck.ets`（破坏按钮确认框 + 新增清库按钮）、`WordDetail.ets`（就绪计数）。终版 debug 包 **85,509,774 字节 = 81.51 MiB** 已装模拟器；`codelinter` 0 缺陷；黄金集 19/19 回归 PASS。
- 阶段 E 新增 / 修改（2026-12-05 06:51 快照）：`pages/ShareLookup.ets` 正式页（603 行）、`text/DictParse.ets`（+`fallbackGloss`）、`view/WordEntryView.ets`（+`clickableWords`）、`entryability/EntryAbility.ets`（+`sharepage` / `shareText` / `shareIsLink` / `shareDelayMs`）、`pages/DevShareHost.ets`（6 类预置文本）、`string.json`（47 键）。产物 `entry-default-unsigned.hap` = **85,479,216 字节 = 81.50 MiB**（debug）。`codelinter` 0 缺陷；release 编译检查 0 error。
- 阶段 D 新增 / 修改（2026-12-05 06:21 快照）：`pages/Index.ets`（正式首页，552 行）、`view/SuggestionRow.ets`、`view/WordEntryView.ets`、`view/TagRow.ets`、`pages/GlossWords.ets`、`pages/WordDetail.ets`、`pages/DevCardCompare.ets`（debug）、`entryability/EntryAbility.ets`（`--ps homeInput` / `detailWord` / `compact` / `colorMode` / `debugPage`）、`text/DictParse.ets`（+英文释义切词）、`string.json`（37 键）。产物 `entry-default-unsigned.hap` = **85,449,166 字节 = 81.49 MiB**（debug）；release 构建（`-p buildMode=release`）= 85,110,169 字节，已装机验证「首页 → 详情 → ⓘ → 关于」链路后恢复 debug 构建。`codelinter entry/src/main/ets` 0 缺陷。

---

## 验收矩阵 S01–S17

（阶段 A 仅完成探针；以下矩阵随开发阶段逐项回填。）

- S01 构建与安装 — 部分：模拟器安装启动 ✅（debug 与 release 两种 unsigned 包均验证）；真机签名安装待签名环节。
- S02 首启词库落盘 — 模拟器 ✅：落盘在 TaskPool 异步执行、首帧不等待词库（首启 TotalTime 121 ms 与非首启 86–94 ms 同量级）✅、落盘 48–193 ms ≤3s ✅、二次启动不重拷 ✅、中途杀进程恢复 ✅（主控复测真实命中，见上文 A1"主控独立复测"）；**校验失败自愈 ✅（2026-12-05 加固后实测：截断/文件头损坏两条路径均自动恢复，见 A1 表）**。真机数值待阶段 F。
- S09/S10/S12（分享场景）— 探针级 ✅：单词分享 SINGLE 前身（探针页显示收到的数据）与退出路径（关闭按钮 / 返回键）已在 A3 实测；正式状态机视图（SINGLE/LIST/DETAIL）与边界用例（S11）随阶段 E 实现。
- S03 / S04 / S05 / S07 / S08（查询规则层）— ✅：设备黄金集 19/19 + 设备比对 223 条全一致（主控独立采集复核，见上文"阶段 C"）。界面表现 ✅（模拟器，见上文"阶段 D（一）"重拍图）。
- S06 词条详情 — ✅ 模拟器：见上文"阶段 D（二）"。
- S09–S12 — ✅ 模拟器：见上文"阶段 E"（S11 图片项未测、边缘手势 ⏸）。
- S13 — ⏸ 仅真机。
- S14 / S15 / S16 / S17 — ✅ 或 ⚠️/⏸：见上文"阶段 F"（S16 内存 ⚠️ 偏离 20）。

## 视觉验收 V01–V15

- V01–V06 首页六态、V11 中文候选页 — ✅ 模拟器：`V01`–`V06`、`V11` 浅 / 深各一张（标题栏定稿后重拍），主控逐张看图。
- V07–V10 词条详情页（paradigm / run / ran 回退 / 超长词目）— ✅ 模拟器：浅 / 深各一张，主控逐张看图 + `dumpLayout` 数值核对。
- V13 关于半模态 — ✅ 模拟器：主控修正后重拍。
- V13b 首页点字标开"关于"（v1.6）— ✅ 模拟器：浅 / 深 hero 与面板、详情页 ⓘ 回归、开发者工具面板，共 6 张 `V13b-*.jpeg`。
- V13c "关于"扉页改版（v1.7）— ✅ 模拟器：首屏浅/深、全览浅/深、许可展开、3.2× 最大字号，共 6 张 `V13c-*.jpeg`。
- V12 分享六态 — ✅ 模拟器（阶段 E，浅 / 深 12 张）。
- V14 调试页、V15 最大字号 — ✅ 模拟器（阶段 F，`F-V14-*.png` / `F-V15-*.png`）。

## 性能实测

已跑满：全部实测值见上文"阶段 F"汇总表（冷启动中位 105 ms、精确 p95=1 ms、前缀 p95=6 ms、输入刷新 p95=13 ms、详情就绪 p95=12 ms、分享 58–104 ms、HAP 81.51 MiB；帧率 ⏸ 模拟器限制；S16 内存 ⚠️ 偏离 20）。探针阶段数据见上文 A1 / A4 结论表。

## 偏离与待决

1. **签名流程（已完成，2026-12-05 09:57）**：用户本人 `devecocli auth login` 授权后，工程根 `devecocli signature generate --type debug`（未加 `--force`）→ `~/.ohos/config/` 新增 LiteDict 四件套（md5：cer 1d2fe6b4… / csr 3166f80b… / p12 8d73e042… / p7b 80a93b77…），WalkProbe 基线四件套未动（md5 与留档一致）；signingConfigs 由工具自动写入 `build-profile.json5`；signed 包 85,561,872 B 直接 `hdc install` 上 nova 16 成功。签名材料未拷入项目目录。
2. **`devecocli check lint` 封装层 "Files checked: 0"（偏离记录）**：无论传目录还是单文件均报 0 文件，疑为 CLI 1.3.x 对 Linux CLT 的封装缺陷；底层 `codelinter` 直接调用工作正常（0 缺陷）。后续以 codelinter / hvigorw 报错为准。
3. **d.ts 与文档差异核对（以 d.ts 为准）**：a) `fs` 无 `existsSync`，用 `fs.accessSync(path)` 判存在（文档示例常见 existsSync，API 26 d.ts 无此函数）；b) `@Concurrent` 函数体内不能引用模块级 `const`（编译错误），缓冲常量须函数内声明；c) 其余 `getRawFdSync` / `RawFileDescriptor{fd,offset,length}` / `StoreConfig{isReadOnly,securityLevel,customDir}` / `SecurityLevel.S1` / `getRdbStore` / `process.pid` 与文档一致。
4. **探针库 meta.forms=82818 与 forms 表 68,266 行不一致（原型库既有）**：不影响运行与查询；阶段 B 数据管线产出正式库时以 6.3 规则重建并核对体积报告。
5. **设备端 sqlite 3.44.4 vs 桌面 3.54.0**：查询计划与耗时存在版本差异，真机数据以阶段 F 实测为准。
6. **首页为临时占位**：仅"查询自检"/"分享自测"（debug）入口与词库状态展示，正式首页（HdsNavigation + Search）由阶段 D 实现；`router.pushUrl` 的 deprecated 告警届时随 Navigation 化消除。**A3 起首页不再预热词库**（手册 §6.5"不得阻塞首帧"之外，使"首启经分享进入时词库未就绪"可被模拟；词库只在自检页/宿主页/分享页触发）。
7. **分享面板首屏方式区不渲染三方应用入口（A3 实测，与手册 §9 隐含假设不符）**：面板首屏方式区只有 Huawei Share + All 两个固定项；我们的入口在 All → "All sharing methods" 二级页。系统日志确认目标扫描命中（`Generated 2 apps` / `Cache: share[1]`），属面板 UI 的呈现策略而非配置问题。影响"划词 → 分享 → 看到释义 ≤3 步"目标的前置可见性，**待真机复测**确认是否与模拟器一致，缓解方案（长按固定到 Pinned）待定。
8. **边缘返回手势在模拟器上无法合成（A3 挂起项）**：uitest uiInput（x=8/2/0 快慢滑）与 uinput -T 注入均不触发系统边缘返回（x=8 慢滑触发 launcher 侧边应用栏）；返回键行为已实测（回分享面板）。真机补测后按手册 §4.3 决定是否做额外处理。
9. **模拟器浏览器无法加载网页（A3 事实 10 挂起）**：主页永久转圈，`-U` 传 URL 与手动输入均无效；模拟器网络本身可用（ping 通）。浏览器划词真实场景验证待真机。
10. **debugPage 直达参数只在进程冷启时生效**：`aa start --ps debugPage share` 对已运行的应用走 onNewWant，本探针未处理（EntryAbility 只在 onCreate 读参数）；自动化时先 `aa force-stop` 再 start 即可，未影响本轮测试，正式阶段如需保留再考虑 onNewWant。
11. **面板目标匹配日志的两条现象（存档备查）**：面板打开瞬间 BMS 有 `QueryAbilityInfosV9 no matching abilityInfo action:ohos.want.action.sendData uri:<private> type:` 的 W 级日志，但随后 SystemShare 自己的 utd summary 查询（`Query abilities by summary {"general.text":1}`）命中并渲染出我们（`share[1]`）——分享目标匹配走 SystemShare 缓存查询而非该显式 BMS 查询；该 W 日志与入口是否出现无关（配置与手册 §9.1 完全一致，无需改配置）。
12. **首页标题栏结构偏离原方案（已裁决并改码）**：手册 §5.1 原定 `Search` 放 `titleBar.bottomBuilder`，实测空 MINI 标题行固定占 56 vp，搜索框上方多出一条空白带（标题栏总高 112 vp）。改放 `titleBar.content.stackBuilder`（官方"自定义标题栏"示例同款）后总高 95 vp。手册 §4.1 / §5.1 与 `DESIGN.md` §4.1 / §5.1 / §10 已同步。
13. **释义卡不用 `HdsListItemCard`（已裁决）**：A2 实拍其词性列相对整卡垂直居中、卡多内缩 16 vp、空词性卡正文错位且不可定制；改 `Column` + `Row` 自绘（手册 §5.1 允许的回退）。手册 §5.1 与 `DESIGN.md` §4.5 已同步。
14. **SDK 26 与手册写法的两处差异（已按实测处理）**：a) `Divider` 已无 `startMargin` / `endMargin`，用通用 `.margin({ left: 16, right: 16 })` 内缩，视觉等价；b) `HdsNavDestination` 子页（`GlossWords`）不能加 `@Entry`，因此不登记 `main_pages.json`，经 `navDestination` builder + `pushPathByName` 进入。
15. **"无光感降级"的实测更正**：`DESIGN.md` §8.3 原文只写"标题栏保持透明"；实测静止时确实全透明，但**上滑后** HDS 会自动给标题栏加磨砂层与下沿 1px 分割线（模拟器上磨砂近乎不透明）。属组件自带的滚动联动，已在 §8.3 写明，代码不手动补底色/分割线。
16. ~~待办：一行释义连续空白~~ **已完成（阶段 F）**：`squashSpaces` 在渲染处压连续空白（黄金集 19/19 回归 PASS，223 条比对口径未动），`rebbe` 行实拍空隙消除（`F-首页-rebbe-空白已压缩-浅.png`）。
17. **详情页"⋯ 菜单"改为正式包 ⓘ 直达（主控裁决，2026-12-05 06:20）**：手册 §4.2 原定标题栏右侧"⋯"→ 菜单内放"关于与数据来源"。release 包实测：HDS 标题栏菜单项没有图标就不绘制、只有 1 项时也不生成溢出图标，入口成了透明空壳（子智能体只在 debug 包验证，未暴露）。改为「关于」项带 `info_circle` 图标直接显示；"⋯"只在 debug 构建出现（装自测入口）。手册 §4.2 与 `DESIGN.md` §2.4 / §5.2 / §5.6 / §10 已同步。
18. **HDS 标题栏菜单的两个实测约束（记入 API_NOTES §10.5）**：`maxCount: 0` 会让整个菜单消失；`value.length > maxCount` 时 HDS 把**全部**项收进溢出菜单（不是切前 `maxCount` 个直显）。
19. **分享链路的系统层事实（T5 实测，记入 API_NOTES §10.6）**：a) 空文本分享在宿主侧就被 ShareKit 拒绝（`1003702002 IPC data is oversized`），面板不弹出——S11「空内容」在系统层到不了嵌入页，页面侧空文本 → EMPTY 兜底仍保留；b) `uitest dumpLayout` 抓不到 UIExtension 嵌入页节点（能抓到分享面板本体），嵌入页布局数值在预览页量取；c) 分享面板首屏方式区**在模拟器上不渲染三方条目**（只有 Huawei Share + All），「≤3 步」在模拟器达不成；**真机（HarmonyOS 7.0.0.111）首屏方式区直接渲染 LiteDict**（`Button 'LiteDict, 查词典'`，见"真机验收"节）——系统版本差异，"≤3 步"在真机达成；二级页 Pinned 缓解仅对模拟器类行为有意义；d) 长按分享条目无菜单，直接拉起嵌入页。
20. **S16 内存：模拟器超预算 / 真机达标（已关闭，不立项优化）**：模拟器实测空闲 47 MB → 平台期 93 MB（主控复测）／148 MB（T6 当轮，ark ts heap 80 MB），超"差 ≤20 MB"但平台期不增长；**真机 nova 16 idle 40.4 MB → 平台期 56.0 MB，差 +15.6 MB 达标**——模拟器暴涨未在真机复现，判定为模拟器（x86）ArkTS 堆高水位行为而非应用缺陷。保留数据作回归基线；若后续真机大版本升级出现回归再按"阶段 F"节方案排查。
21. **模拟器工具限制（阶段 F）**：a) SP_daemon 在 x86 模拟器 FPS / 卡顿字段恒 0 / NA；**真机可用但 fps 计数窗口受限**（20 个采样窗口仅 1 个报 fps=25），以 fpsJitters 判定（24 样本全 ≤11.1 ms，无 >100 ms 卡顿）；b) `uitest dumpLayout` 不导出 `accessibilityText` 文本（只有 accessibilityId / description），无障碍走查以代码核对为准；c) `aa start -W` 必须放参数最后且与 `--ps` 互斥；d) "2 字符前缀 ×50"无现成页面入口，以 Q2 'co' ×200 + autoType 端到端数据代替。
22. **真机杂项（nova 16 实测）**：a) `aa start -W` 置于 `-a/-b` 之前会报 10103101 隐式启动失败并残留系统弹窗「暂无可用打开方式」，须放参数最后（手册口径在真机上同样成立）；b) SP_daemon 的 fps 计数依赖采样窗口与渲染活动重合，短窗口易为 0，卡顿判定用 fpsJitters；c) 真机无锁屏密码时 `uinput -T` 上滑可直接进桌面，自动化无需解锁步骤；d) 真机分享面板首屏渲染三方条目（偏离 19c）。
