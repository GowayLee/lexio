# Lexio · MVP 开发任务手册（轻量中英词典）

版本 v1.0 ｜ 日期 2026-12-05 ｜ 适用基线：HarmonyOS 7.0.0 / API 26（CLT 26.0.0.865）
定名记录：2026-12-13 应用正式名称定为 **Lexio**（上架名称）；正文历史记录中的 LiteDict / com.example.litedict 为定名前标识，包名现值 me.hauryn.litedict。规范性命令（日志 tag、grep）已同步为 Lexio。
上游文档：`dictionary-app-design-doc.md`（设计背景 v0.1，**仅作背景，范围以本手册为准**）、`API_NOTES.md`（API 核对报告）
调研存档：`notes/`（`immersive-light/` `hds/` `arkui-26/` `share-ext/` `perf/` `ecdict-probe/`，索引见附录 C）

---

## 0. 手册使用方式（给开发 Agent 的话）

- 本手册是 MVP 开发的**唯一范围依据**。设计背景 v0.1 里与本手册冲突的内容（闪控球、桌面卡片、复习、生词本等）一律不做、不重新论证。
- 标注约定：
  - ✅ **已核实**：SDK d.ts 或官方文档原文，或本机实测（附录 A / B 给出出处）。
  - ⚠️ **需上机验证**：阶段 A 的探针必须先回答，结论写入 `VALIDATION.md`。
  - ❌ **不做**。
- 手册没写到的问题：影响面小的自己拿主意（保持 KISS），并在 `VALIDATION.md`"偏离与待决事项"里记一行；会改变用户可见范围、或推翻了某条 ✅ 事实的，同样记入后继续推进，不要停工等人。
- 环境：纯 Linux CLT，命令与已知坑见项目根 `AGENTS.md`。模拟器 `Phone_700`（HarmonyOS 7.0.0.107，API 26）；真机 nova 16（HarmonyOS 7.0.0.111，API 26）。
- **沉浸光感的视觉效果只在真机上呈现**，模拟器看不到（✅ 官方明确）。真机不在线时照常开发，把视觉验收标为"挂起"。
- 日志里不要输出敏感信息（本项目无账号无凭证，注意别把签名密码等打进日志即可）。

---

## 1. 产品定义

**一句话**：打开即查的本地中英词典。输入英文单词或中文，立刻看到释义；在任意 App 里划词 → 分享 → 在分享面板里直接看到释义。零权限、零网络、无账号、无信息流。

**MVP 成功标准**

1. 本地查询：单词精确命中 p95 ≤ 10ms，输入到联想列表刷新 p95 ≤ 100ms（真机）。
2. 分享路径：划词 → 分享 → 看到释义，3 步内、≤ 3 秒。
3. 冷启动首帧不受词库影响（词库异步就绪）。
4. 鸿蒙原生观感：HDS 导航组件 + 沉浸光感，且性能不劣化。

---

## 2. 范围

### 2.1 做（MVP 必须交付）

| # | 功能 | 说明 |
|---|---|---|
| F1 | 应用内查词页 | 搜索框 + 输入联想列表（英文按前缀、中文按释义词），点词条进详情 |
| F2 | 词条详情页 | 音标、标签行（柯林斯星级 / 牛津 / 考试标签）、按词性分组的中文释义、英文释义、词形变化；英文释义里的单词可点跳转 |
| F3 | 中文 → 英文反查 | 输入中文给出英文候选（基于 ECDICT 释义倒排表，见 6.3） |
| F4 | 词形变化回退 | 查 `ran` 给出"`run` 的过去式"并展示 `run` 词条 |
| F5 | 分享详情页 | 其他 App 划词分享 → 面板内直接显示释义（单词 / 短语 / 句子 / 段落） |
| F6 | 本地词库 | ECDICT 全量 770,611 条，随包预置 SQLite，只读打开 |
| F7 | 沉浸光感 | 首页 / 详情页 / 中文候选页标题栏原生渐变雾幕、"关于"半模态材质、系统弹层默认材质 |
| F8 | 关于与数据来源 | 半模态一屏：版本、ECDICT 署名与 MIT 许可全文（MIT 要求保留版权声明） |
| F9 | 调试工具（仅 debug 构建可达） | 分享自测宿主页、查询自检与延迟基准页 |

### 2.2 明确不做

| 不做 | 理由 |
|---|---|
| ❌ 闪控球、闪控窗 | `USE_FLOAT_BALL` 为 ACL 受限权限需 AGC 审核；`FLOAT_VIEW` 仅开放直播 / 金融场景（见 `API_NOTES.md` §4） |
| ❌ 桌面卡片（Form Kit） | 用户决定；且卡片不支持输入框、不能直接读库 |
| ❌ 每日复习、查词历史、生词本、收藏 | 用户决定（KISS）；不做任何持久化用户数据 |
| ❌ 发音（TTS / 在线音频）、波形动效 | 英文仅一个美音且需下载语音包，依赖外部；MVP 只展示音标 |
| ❌ 机器翻译 | 系统 Translation Kit 为云服务，违背"本地、零网络"；分享页的"翻译"= 本地词典释义（决策 D1） |
| ❌ 语音输入、PasteButton 读剪贴板、划词扩展 | ASR 仅中文；READ_PASTEBOARD 白名单不含词典；SelectionExtensionAbility 仅 PC |
| ❌ 设置页 | 没有可配置项 |
| ❌ 中法 / 中俄包、CC-CEDICT / Kaikki | 许可证传染风险（CC BY-SA）；单一 MIT 数据源零负担 |
| ❌ 平板 / PC 适配、多语言界面 | MVP 仅 phone、仅中文界面 |

### 2.3 已定决策（可否决）

以下决策已替你拍板，理由与推翻代价列明；不认可的直接说，改起来都不难。

| # | 决策 | 理由 | 推翻代价 |
|---|---|---|---|
| D1 | 分享页的"翻译"是**本地词典释义**，不是机器翻译 | 零网络、本地、迅速；机器翻译只有云方案 | 接 Translation Kit：需网络权限 + AGC 开通 |
| D2 | 中 → 英用 **ECDICT 释义倒排表**，不用 FTS 分词器，不引入 CC-CEDICT | 分词器是设备侧注册的，桌面预构建的 FTS 索引搬不到设备；倒排表桌面预构建、设备零依赖；许可证保持单一 MIT | 换 CC-CEDICT：需物理隔离 SA 数据 + 署名 |
| D3 | 方向**自动识别**（含汉字即中文模式），不设切换按钮 | 少一次点击，规则简单 | 加一个分段按钮即可 |
| D4 | 发音（TTS）不进 MVP | 见 2.2；音标已能覆盖核心词（93.6%） | 增加一个按钮 + 语音包下载引导 |
| D5 | 版本基线 **26.0.0**（compatible = target），仅 `phone` | ArkUI 原生沉浸光感要求 target ≥ 26.0.0；现网设备 nova 16 与模拟器均为 API 26 | 降 compatible 到 6.1.0(23) 并给 26 专属 API 加 `canIUse` 守卫 |
| D6 | 词库**全量随包、不压缩**（HAP ≈ 81MB） | rawfile 在 HAP 内原样存储（✅ 实测）；首启只需一次字节拷贝，代码最少、故障面最小 | 改 gzip：HAP ≈ 37MB（✅ 实测 44%），代价是首启解压与一段流式解压代码 |
| D7 | 导航容器**首选 HDS**（HdsNavigation / HdsNavDestination），真机效果不达标时回退原生 Navigation | 用户要求"尽量利用鸿蒙 UI 组件与沉浸光感"；HDS 是官方设计系统组件 | 回退只改两个页面的壳，业务组件不依赖容器 |
| D8 | 数据库**只读打开**（`isReadOnly: true`），无增量更新，随版本整包替换 | 词库只读；省去日志 / 锁的麻烦；多进程并发读安全 | 需要热更新时另起设计 |
| D9 | 词频数字不展示 | 原始排名对用户无意义，只用于排序 | 加一个标签 |
| D10 | 应用显示名暂用 `LiteDict`，包名 `com.example.litedict` | 与 walk-probe 命名规律一致；上架前改包名只是配置变更 | 改 `AppScope/app.json5` 与字符串资源 |

---

## 3. 版本基线与环境

- 工程：`lite-dict/LiteDict/`，单模块 `entry`。`compatibleSdkVersion = targetSdkVersion = "26.0.0"`，`runtimeOS: HarmonyOS`，`deviceTypes: ["phone"]`。
- 脚手架：`devecocli create --project-path lite-dict/LiteDict --app-name litedict`，生成后把 `bundleName` 校正为 `com.example.litedict`。
- **不声明任何权限**：`module.json5` 里没有 `requestPermissions`，包括 `ohos.permission.INTERNET`。
- 移除模板自带的 `EntryBackupAbility`（type `backup`）：本项目没有需要备份的用户数据，词库可再生。
- 构建与部署：`hvigorw assembleHap --mode module -p product=default`；真机安装前 `devecocli signature generate --type debug`。
- 设备侧工具（✅ 模拟器实测存在）：`SP_daemon`、`hidumper`、`hiperf`、`hitrace`、`uitest`、`aa`、`bm`、`hilog`。

---

## 4. 用户流程与界面规格

### 4.1 应用内查词（首页 `pages/Index`）

```
┌──────────────────────────────────────┐
│ [ 🔍 输入英文单词或中文          ]    │ ← HdsNavigation 标题栏（MINI + stackBuilder 放 Search，叠在空标题行上）
│                                      │    内容上滑可从标题栏下透出（层叠 + 滚动模糊）
│  paradigm           /ˈpærədaɪm/      │ ← 联想列表：统一两行结构
│  n. 范例, 式样, 词形变化表            │    行 1 = 词目 + 音标（右对齐）；行 2 = 一行释义（maxLines 1，省略号）
│  paradox           n. 悖论           │
│  …                                  │
│  以「数据」开头的中文词               │ ← 仅中文模式：分组小标题
│  数据库                          ›   │
└──────────────────────────────────────┘
```

| 状态 | 表现 |
|---|---|
| 空输入 | 搜索框未获焦时，内容区居中显示线性图标 + 一行轻提示"输入英文单词或中文"；**搜索框获焦后不显示任何内容**（键盘已占半屏）。**无信息流、无推荐词** |
| 英文输入 | 联想列表；精确命中置顶，其余按常见度；最多 12 行 |
| 中文输入 | 精确命中的中文词 → 直接列出其英文候选（行 = 英文词 + 音标 + 一行释义，最多 12）；其下为分组小标题"以「xx」开头的中文词" + 中文词行（最多 8，行尾 `›`），点击进入该中文词的英文候选列表页 |
| 无结果 | 行内提示"未收录「xxx」"；不做拼写纠错 |
| 词库未就绪 | 列表位置显示"词库准备中…"（仅首启出现，见 6.5） |
| 键盘搜索键（`onSubmit`） | 精确命中 → 详情；否则第一条联想 → 详情；都没有 → 保持无结果提示 |
| 取消按钮（Search 自带 `cancelButton`） | 清空输入，回到空输入态 |

- 键盘：`enterKeyType(EnterKeyType.Search)`；提交后收起键盘。
- 详情页内点单词继续压栈；系统返回逐级弹出。
- 行高与触控区 ≥ 48vp；最大系统字号下关键信息不截断（释义行允许省略号）。
- 视觉细节（字阶、间距、颜色资源名、各状态的具体长相）以 `DESIGN.md` 为准。

### 4.2 词条详情页（`pages/WordDetail`）

```
┌──────────────────────────────────────┐
│ (‹)                            (ⓘ)   │ ← HdsNavDestination 标题栏（MINI，无标题文字：两个圆形浮动按钮）
│   paradigm                           │ ← hero 词目（30 Bold，超长自适应缩字、最多 2 行）
│   /ˈpærədaɪm/                        │
│   ★   考研   GRE                     │ ← 标签行（只显示有的；paradigm 柯林斯为 1 星）
│ ┌ n. ──────────────────────────────┐ │
│ │ 范例, 式样, 词形变化表,            │ │ ← 释义卡：词性列 + 正文（首选 HdsListItemCard）
│ └──────────────────────────────────┘ │
│ 英文释义                              │ ← 分区标题：中英释义同时存在时才显示
│ ┌ n. ──────────────────────────────┐ │
│ │ systematic arrangement of all the │ │ ← 英文释义同用释义卡；单词可点（Span.onClick → 压栈新详情）
│ │ inflected forms of a word         │ │
│ └──────────────────────────────────┘ │
│ 词形变化                              │
│ ┌ 复数  paradigms ─────────────────┐ │
│ └──────────────────────────────────┘ │
└──────────────────────────────────────┘
```

- 标题栏 `mainTitle` 为空：词目由内容区 hero 承担，不在标题栏重复（`DESIGN.md` §10 偏离 1）。
- 音标展示：库内音标是不带括号的旧式 DJ 音标（如 `ˈpærədaim`、`əˈbaut`），显示时统一包成 `/音标/`；已以 `/` 或 `[` 开头的（全库 23 条）原样显示。列表行里的音标同样处理。音标为空则整行不占位。
- 内容区顺序：hero 词目 → 音标 → 标签行 →（词形回退提示条）→ 中文释义（按词性分卡）→ 英文释义（同用释义卡）→ 词形变化。哪块没有就不占位。
- 标签映射：`collins` 1–5 → "★"重复；`oxford` → "牛津 3000"；`tag`：`zk` 中考、`gk` 高考、`cet4` 四级、`cet6` 六级、`ky` 考研、`ielts` 雅思、`toefl` 托福、`gre` GRE。
- 中文释义与英文释义各自按行拆分；行首形如 `n.` `vt.` 的词性前缀作为卡片标题，其余作为正文；无词性前缀的行归入"释义"卡。保留原文的逗号与 `[计]` 这类领域标记，不做同义词拆分渲染。
- 词形变化：解析 `exchange`（6.3），展示"原形 → 复数 paradigms / 过去式 ran …"。通过词形回退进入时（4.1 F4），顶部加一行提示"`ran` 是 `run` 的过去式"。
- 中文释义与英文释义的 `Text` 设 `copyOption(CopyOptions.LocalDevice)`，支持长按选择复制（系统的文本选择菜单自带沉浸光感材质）。
- 标题栏右侧 **ⓘ 直达"关于与数据来源"半模态**（HDS `titleBar.content.menu` 一项，带 `sys.symbol.info_circle` 图标，`maxCount: 1`；`DESIGN.md` §10 偏离 8：release 包实测 HDS 菜单项没有图标就不画、只有 1 项时也不生成"⋯"溢出图标，所以不能靠"⋯ → 单项菜单"）。debug 构建在 `value` 里追加**分享自测**、**查询自检**、**查询层自检**、**卡片对比**四项（`BuildProfile.DEBUG` 判断），项数超过 `maxCount` 后 HDS 自动改用"⋯"溢出菜单装下全部项。
- 标签行没有任何标签（柯林斯 0、无牛津、无考试标签）时整行不占位，音标到下一块仍是 16 的节奏（自定义组件 `build` 为空时节点还在，外边距要跟着归零）。
- 释义全空的词条显示"该词条暂无释义"，不崩溃。

### 4.3 分享详情页（`pages/ShareLookup`）

嵌入系统分享面板的小窗，**内容精简、一屏可读**（官方设计规范：内容较少时推荐顶部显示，禁止与分享无关的内容）。页内不使用 Navigation，用状态机切换视图。

| 状态 | 触发 | 表现 |
|---|---|---|
| LOADING | 进入页面、解析与查询中 | "正在查「paradigm」…"；首启词库未就绪时同一位置显示"词库准备中" |
| SINGLE | 整段文本就是一个词 / 短语且命中 | 直接展示词条正文（复用 `WordEntryView`） |
| LIST | 多个词的文本 | 顶部"找到 N 个收录词"；行 = 单词 + 音标 + 一行释义，**生僻词在前**（8.5）；点击行进入 DETAIL；末尾"另有 M 个词未收录：a, b, c…"（最多列 3 个） |
| DETAIL | 在 LIST 中点击某词 | 就地展示该词条正文 + 页内返回按钮回到 LIST |
| EMPTY | 一个收录词都没有 | "没有找到收录的单词" |
| UNSUPPORTED | utd 为链接类型，或内容以 `http(s)://` 开头 | "暂不支持链接，请在网页中划词后分享文本" |

- 顶栏：左侧应用名（或"找到 N 个词"），右侧"关闭"按钮（带 `accessibilityText`）→ `session.terminateSelfWithResult({ resultCode: systemShare.ShareAbilityResultCode.CLOSE })`。
- 系统返回手势 / 返回键的行为（回到分享面板还是直接关闭面板）⚠️ 阶段 A3 实测后按实际表现处理：若默认即返回面板，则不做额外处理。

### 4.4 通用规则

- 颜色只用系统资源色（`$r('sys.color.font_primary')` 等），不写死色值：既跟随深浅色，也是沉浸光感自动反色的前提（✅ 硬编码颜色不触发反色）。
- 字号用 fp（默认），跟随系统字体缩放。
- 可见文案集中放 `resources/base/element/string.json`；分享能力的 `label` / `icon` 必须是资源。
- 图标用 `SymbolGlyph` / `SymbolGlyphModifier`，不引入位图图标（应用图标 / 分享图标 / 启动图标除外，见 `DESIGN.md` §6）。
- 视觉细节（字阶、间距、圆角、颜色资源名、每个状态的长相）以 `DESIGN.md` 为准；系统资源名先用 `tools/check_sys_resource.js` 校验再使用。

---

## 5. 鸿蒙 UI 组件与沉浸光感方案

### 5.1 组件选型

| 区域 | 组件 | 版本 | 备注 |
|---|---|---|---|
| 首页容器 | `HdsNavigation(pathStack)`，`titleMode(MINI)`，`hideBackButton(true)`，`titleBar({ style: { scrollEffectOpts: { enableScrollEffect: false, scrollEffectType: GRADIENT_BLUR }, originalStyle: { backgroundStyle: { backgroundColor: Transparent, maskExtraHeight: 40, blurRadius: 60 } }, blurStrategy: ENABLE }, content: { title: { mainTitle: '\\u200B' } } })`；搜索 `Search` 移到页面级悬浮层（`position y` 三态动画）；页面 Stack `height(pageH)` + `ignoreLayoutSafeArea([SYSTEM], [TOP, BOTTOM])` | 5.1.0(18)；GRADIENT_BLUR 6.0.0(20) | ✅ 2026-12-05 晚 v1.2/v1.3 定稿：标题栏不再放 `stackBuilder`、也不用 `systemMaterialEffect`（材质条会把内容硬裁在标题栏下沿，"没有渐变"）；`GRADIENT_BLUR` 的空间渐变才是官方渐变模糊。内容块上沿贴雾幕下沿、下沿铺到屏幕物理底边（`ignoreLayoutSafeArea` 只改位置不改尺寸，页面高度必须显式 `pageH`） |
| 详情页 / 中文候选页容器 | `HdsNavDestination`，`titleMode(MINI)`，同一套 `GRADIENT_BLUR` 标题栏 + `avoidLayoutSafeArea: true`（避让状态栏）+ 图标显式配色；`ignoreLayoutSafeArea([SYSTEM], [TOP, BOTTOM])` | 5.1.0(18)；avoidLayoutSafeArea 6.0.0(20) | 通过 `navDestination` builder + `pushPathByName` 压栈。`enableComponentSafeArea` 对 HdsNavDestination 无效（实测），必须用 `avoidLayoutSafeArea` |
| 标题栏渐变雾幕 | `style.scrollEffectOpts.scrollEffectType: ScrollEffectType.GRADIENT_BLUR`（值 2）+ `originalStyle.backgroundStyle: { backgroundColor: Color.Transparent, maskExtraHeight: 40, blurRadius: 60 }` + `blurStrategy: BlurStrategy.ENABLE` | 6.0.0(20) | 三页统一；`enableScrollEffect: false` 表示常驻雾幕、不跟滚动量过渡。原生 Navigation 的 `ScrollEffectType` 只有 COMMON_BLUR / GRADUAL_BLUR，没有空间渐变 |
| 搜索框 | `Search`（`searchButton`、`enterKeyType(Search)`、`cancelButton`） | 8+ | 保持默认外观，不叠材质（见 5.2 ①） |
| 联想列表 | `List` + `ListItem` + `ForEach` | 7+ | 最多 20 行，不需要 LazyForEach；行数超过 50 再换 |
| 释义卡片 | 自绘 `Column` + `Row`（词性列 + 正文列；圆角 20、`comp_background_list_card`） | — | ✅ 2026-12-05 定稿：原首选 `HdsListItemCard` 经 A2 真实数据实拍不达标（词性列垂直居中、卡多内缩 16、空词性卡正文错位且不可定制），改自绘；数值见 `DESIGN.md` §4.5 |
| 标签行 | `ChipGroupV2`（非交互标签） | 26.0.0 | 不满足换行 / 样式需求时退回 `Flex(Wrap)` + 胶囊 `Text` |
| 富文本 | `Text` + `Span`（`Span.onClick`） | 7+ | 不用 Web / RichText（官方标注影响性能） |
| 半模态 | `bindSheet` + `SheetOptions.systemMaterial` | systemMaterial 26.0.0 | "关于"页 |
| 轻提示 | `getUIContext().getPromptAction().showToast(...)` | — | 不设背景色即自带材质 |
| 状态管理 | V2：`@ComponentV2` / `@Local` / `@Param` / `@Event` | 12+ | 全工程统一 V2，不混用 V1 |

### 5.2 沉浸光感：用在哪、怎么开

沉浸光感有两套入口，本项目两套都用、各管一段：

- **HDS 标题栏效果**（6.1.0(23) 起有 `systemMaterialEffect`；6.0.0(20) 起有 `GRADIENT_BLUR`）：管 HDS 导航标题栏。本项目用 **`GRADIENT_BLUR` 原生渐变雾幕**，不用 `systemMaterialEffect`（材质条会把内容硬裁在标题栏下沿，且不是空间渐变）。
- **ArkUI 原生材质**（`uiMaterial`，26.0.0 起）：管弹层类组件与标题栏内的个别控件。

规则：

1. **应用级开关保持 default，不配置** `module.json5` 的 `ohos.arkui.UIMaterial.state`。全部用组件级显式设置，行为可预期、GPU 占用最小。
2. 材质 / 模糊只出现在三处（2026-12-05 晚 v1.2/v1.3，视觉细节见 DESIGN §4.1 / §5.1-5.3）：
   - ① 首页 / 详情页 / 中文候选页标题栏的**原生渐变雾幕**（`ScrollEffectType.GRADIENT_BLUR` + `maskExtraHeight 40` / `blurRadius 60` / 透明底；面积小、压滚动列表属 5.3 允许的"标题栏压列表"场景；首页搜索框胶囊本体系页面级悬浮层，不叠任何材质）。
   - ② "关于"半模态（`bindSheet` 的 `systemMaterial`，样式 `THICK`）。
   - 此外，系统弹层（菜单、文本选择菜单、Toast）在 default 模式下**不设背景色 / 模糊 / 阴影即自带材质**，不要手动改它们的背景。
3. **内容区任何组件都不加 `systemMaterial`**：原生材质只在 Navigation/NavDestination 标题栏、底部 TabBar 与弹层内生效，内容区设置了不生效，还违反功耗约束。
4. 启动时读取并打日志（tag `Lexio`）：`uiMaterial.getGlobalMaterialLevel()`、`uiMaterial.isImmersiveMaterialSupported()`、`hdsMaterial.getSystemMaterialTypes()`。验收时把这三个值记入 `VALIDATION.md`。

### 5.3 功耗红线（官方"沉浸光感功耗优化"）

- 控制面积与层数：材质只在标题栏这类局部区域，同一子树只设一次，**不嵌套**。
- **不与模糊叠加**：设了材质的组件不再设 `backgroundBlurStyle` / `backgroundEffect`。
- **不与背景色、阴影混用**：材质优先级在 `backgroundColor` 之下，不透明背景会盖住材质；材质自带阴影（`applyShadow` 默认 true），不要再设通用 `shadow`。
- **材质参数保持稳定**：不要在运行中改 `style` / `materialColor`。
- 不在滚动中的大块动态内容上叠材质（标题栏压着滚动列表是允许的，这正是官方"搜索框标题栏效果"场景）。
- 写法顺序：`.systemMaterial(...)` 写在其他样式属性之后（官方 FAQ）。

### 5.4 回退方案（决策 D7 的执行细则）

阶段 A2 在真机比较后，出现以下任一情况即回退：标题栏内 `Search` 布局异常；HDS 标题栏滚动模糊与列表滚动联动掉帧；材质渲染异常。回退目标（原生 Navigation，官方"搜索框标题栏效果"示例，原文见 `notes/immersive-light/05-sample.md`）：

```ts
Navigation(this.pathStack)
  .title({ builder: this.titleBar, height: 56 }, {
    barStyle: BarStyle.STACK,                                   // 内容延伸到标题栏下
    systemMaterial: new uiMaterial.ImmersiveMaterial({ style: uiMaterial.ImmersiveStyle.ULTRA_THIN }),
    scrollEffectOptions: { scrollEffectType: ScrollEffectType.GRADUAL_BLUR },
  })
  .hideBackButton(true)
// 标题栏 builder 内：
Search({ placeholder: ... }).height(40).systemMaterial(new uiMaterial.ImmersiveMaterial({ style: uiMaterial.ImmersiveStyle.THIN }))
```

详情页同理回退为 `NavDestination` + `title(..., { barStyle: STACK, systemMaterial })`。`WordEntryView`、列表行等业务组件不得依赖导航容器，保证回退只改两个页面的壳。

---

## 6. 数据方案

### 6.1 数据源与许可证

- **ECDICT**（github.com/skywind3000/ECDICT）基础版 `ecdict.csv`：770,611 条，63.0MB。仓库 `LICENSE` 为 MIT（Copyright (c) 2025 Linwei）；README 无数据许可声明、来源混合 → 低风险非零风险，**"关于"页必须署名并附 MIT 许可全文**。
- 不使用任何其他数据源（决策 D2）。
- 下载的 CSV 属不可信数据：放在独立的新空目录里，脚本放别处，用 `python3 -I` 运行并把路径作为参数传入。
- 本机现状：`/tmp/ecdict-probe/data/` 下有 2026-12-05 拉取的 `ecdict.csv`（重启后可能丢失，丢失则重新下载）。

### 6.2 最终表结构（✅ 原型实测，`notes/ecdict-probe/schema_final_probe.py`）

```sql
PRAGMA page_size = 4096;

CREATE TABLE dict (
  word        TEXT PRIMARY KEY COLLATE NOCASE,  -- 词目（含短语）；WITHOUT ROWID，主键即索引
  phonetic    TEXT NOT NULL DEFAULT '',         -- 音标（已清洗，见 6.3；旧式 DJ 音标，不带括号）
  definition  TEXT NOT NULL DEFAULT '',         -- 英文释义（换行已反转义）
  translation TEXT NOT NULL DEFAULT '',         -- 中文释义（换行已反转义）
  exchange    TEXT NOT NULL DEFAULT '',         -- 词形变化原始串，用于"原形 → 各变化形"
  collins     INTEGER NOT NULL DEFAULT 0,       -- 0–5
  oxford      INTEGER NOT NULL DEFAULT 0,       -- 0 / 1
  tag         TEXT NOT NULL DEFAULT '',         -- 空格分隔的考试标签
  bnc         INTEGER NOT NULL DEFAULT 0,
  frq         INTEGER NOT NULL DEFAULT 0,
  rank        INTEGER NOT NULL                  -- 越小越常见，见 6.3
) WITHOUT ROWID;

CREATE TABLE gloss (                             -- 中文释义词 → 英文词（自包含，不需要 JOIN）
  term TEXT NOT NULL, word TEXT NOT NULL,
  frq  INTEGER NOT NULL DEFAULT 0, bnc INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (term, word)
) WITHOUT ROWID;

CREATE TABLE forms (                             -- 变化形 → 原形
  form TEXT NOT NULL COLLATE NOCASE, lemma TEXT NOT NULL,
  kind TEXT NOT NULL DEFAULT '',                 -- 过去式 / 现在分词 / 过去分词 / 复数 / 第三人称单数 / 比较级 / 最高级；同形多义用 / 连接（顺序同此），如 "过去式/过去分词"
  PRIMARY KEY (form, lemma)
) WITHOUT ROWID;

CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);   -- schema_version / entries / gloss_pairs / forms / source
PRAGMA user_version = 1;
```

设计要点：

- **`word` 直接做主键**，不再建独立的 NOCASE 索引：比"普通表 + 索引"省约 15MB（✅ 实测 81.9MB → 67MB）。已核对 770,611 条在 NOCASE 下无重复，一条不丢。
- **`gloss` 自包含**：存英文词与词频，而不是整数 id。否则查中文候选时要按 id 找行，走不了 `word` 主键，会全表扫描或需要约 15MB 的额外索引。
- `NOCASE` 只折叠 ASCII 字母，对英文词目足够；输入一律先转小写再做范围查询（4.1 / 8.2）。
- 不使用 `STRICT` 等新语法，保证设备端 SQLite 版本兼容（WITHOUT ROWID 需 SQLite ≥ 3.8.2）。
- 已知数据特性（✅ 2026-12-05 对成品库实测，查询层要兜住）：`gloss` 主键是 `(term, word)`，同一中文词占多行（前缀查询必须 `DISTINCT`）；`forms` 有 1,371 条的原形不在 `dict` 里（ECDICT 自身的错误词条，如 `abacuses → abacuse`）；8,449 个变化形对应多个原形（多为大小写重复，如 `A-bomb | a-bomb`）；带空格的短语词条有 36.6 万条，带连字符的 5.8 万条，两种写法只有 7,140 条同时存在。

### 6.3 构建管线规则（`tools/build_db.py`）

输入 `ecdict.csv`，输出 `LiteDict/entry/src/main/resources/rawfile/ecdict.db`。原型脚本 `notes/ecdict-probe/schema_final_probe.py` 是最初的版本；正式脚本在它基础上做了三处增强（音标清洗、词形类型多值、中文前缀去重，均标注"增强"），以正式脚本为准。

1. **归一化**：字面量 `\n` / `\r` 反转义为真实换行，去行首尾空白，丢弃空行（✅ ECDICT 的换行全部是字面量，没有真实换行）。丢弃全空的 `pos` 列与用不到的 `sw` / `detail` / `audio`。
2. **音标清洗**（去前导逗号后，按顺序做）：
   - 反斜杠串（可带冒号）→ `ɜː`：ECDICT 里 `ɜː` 被编码破坏，如 `converter` 的 `kən'v\\:tə(r)`（1,311 条）。
   - 字符替换：`ә → ə`、`ε → ɛ`、`є → ɛ`、`Α → ɑ`、`З → ʒ`、`χ → ʃ`、`й → ɪ`、`\ue143 → ɪ`、`^ → ɡ`（ECDICT 用 `^` 表示 `ɡ`，如 `rugby` 的 `'rʌ^bi`，10,369 条）。
   - 重音符统一为 `ˈ`（U+02C8）：ASCII 撇号 `'`（172,023 条，如 `about` 的 `ə'baut`）、`ˊ`、`´`、`ʹ`、`’` 全部替换。
   - 保留旧式 DJ 音标体系本身（`ai` `ou` `i:` 等不转现代 IPA），逗号分隔的多读音原样保留。
3. **`rank`**：按 (柯林斯星级降序, 牛津降序, 有考试标签, 词频非零且升序, BNC 非零且升序, 有音标, 词目) 全序排序后的序号，从 1 开始。
4. **`gloss`（rich 层）**：只索引"有音标，或有任一质量标记（柯林斯 ≥ 1 / 牛津 / 考试标签 / 词频或 BNC 在 1–30000）"的词条（223,637 条）。对每条中文释义：按行拆 → 去词性前缀 → 按 `, ， 、 ; ； /` 切分 → 去括号补语与首尾标点 → 保留**含至少一个汉字且长度 ≤ 10** 的词 → 条内去重 → 写入 (词, 英文词, frq, bnc)。
5. **`forms`**：`exchange` 形如 `p:ran/i:running/d:run/3:runs/s:runs`（原形词条）或 `0:run/1:p`（变化形词条：`0:` 给原形，`1:` 给类型码）。`0:` 的原形与词目不同 → 写 (词目, 原形, 类型)；原形词条的 `p i 3 d r t s` → 写 (变化形, 词目, 类型)。类型码：`p` 过去式、`i` 现在分词、`d` 过去分词、`3` 第三人称单数、`s` 复数、`r` 比较级、`t` 最高级。
   - **增强：同一 `(变化形, 原形)` 的多个类型合并**，按 过去式、现在分词、过去分词、复数、第三人称单数、比较级、最高级 的固定顺序去重后用 `/` 连接（规则动词的过去式＝过去分词、第三人称单数＝复数；成品库共 14,232 行为多值；如 `walked → 过去式/过去分词`、`studies → 复数/第三人称单数`）。`meta.forms` 记录去重后的实际行数。
6. **收尾**：`VACUUM`；`PRAGMA journal_mode=DELETE`（产物不带 `-wal` / `-shm`）；`PRAGMA user_version=1`；`integrity_check` 必须为 ok；写 `meta`。
7. **黄金集自检**：建库后对至少 50 条查询断言结果（附录 B 的样例都要在内），全部通过才算建库成功。`tools/test_build_db.py` 是独立的黄金集脚本，任何一条失败以非零码退出。
8. 脚本打印体积报告（各表行数、文件大小、sha256），并自检手册第 8 节 Q1–Q5 的查询计划必须全走主键。

### 6.4 实测数字（✅ 本机，SQLite 3.54.0）

| 项 | 数值 |
|---|---|
| `dict` 行数 | 770,611 |
| `gloss` 倒排对 | 431,334（rich 层；覆盖 273,429 个不同中文词） |
| `forms` 行数 | 68,266 |
| **四表合计** | **80.4 MB**（gzip 后 35.9 MB，44%） |
| 精确查询（走主键） | 0.004 ms/次 |
| 2 字符前缀 + 按常见度排序（最重的一类，`co` 范围内 26,244 行） | 1.22 ms/次 |
| 中文候选 / 中文前缀 / 词形回退 | 0.009 / 0.011 / 0.003 ms/次 |
| rawfile 在 HAP 内 | **原样存储，不压缩**（放 6.0MB，HAP 增 6.0MB） |
| 预计 HAP 体积 | ≈ 81 MB（词库 80.4 MB + 代码资源） |

以上耗时是桌面量级，真机以阶段 A1 实测为准。

### 6.5 词库落盘（首次启动）与进程模型

```
rawfile/ecdict.db（随包，只读）
   │ 首启或 schema_version 变化时，在 TaskPool 线程执行
   ▼
<落盘目录>/ecdict.db.<pid>.tmp     ← fs.readSync(rawFd, {offset, length}) 循环 + fs.writeSync，4MB 缓冲
   │ 校验：文件长度 == RawFileDescriptor.length
   ▼ rename（原子）
<落盘目录>/ecdict.db
   ▼
relationalStore.getRdbStore(context, { name: 'ecdict.db', securityLevel: S1, isReadOnly: true })
```

- **落盘目录**：`getRdbStore` 默认在 `context.databaseDir/rdb/` 下打开（✅ d.ts 中 `customDir` 注释）。⚠️ 阶段 A1 用"先建一个空库再列目录"确认实际路径与文件名。
- **读取 rawfile**：`resourceManager.getRawFdSync('ecdict.db')` 返回 `{ fd, offset, length }`，fd 指向整个 HAP 文件，**必须按 offset / length 循环读**，不能直接 `fs.copyFile(fd, …)`（那样会把 HAP 后面的内容一起拷进去）。用完 `closeRawFdSync`。
- **进程模型**：分享详情页是 UIExtensionAbility，默认与主界面**不在同一进程**（✅ `extensionProcessMode` 缺省值 `bundle`）。两个进程可能同时首启：
  - 临时文件名带 pid；rename 前检查目标是否已存在，已存在则删掉自己的临时文件直接用；
  - rename 是原子操作，不会出现半截文件被打开；
  - 两边都以只读方式打开，多进程并发读安全；
  - 残留的 `.tmp` 在下次启动时清理。
- **版本校验**：打开后读 `PRAGMA user_version` 与 `meta.schema_version`，不一致则重新落盘后重开。
- **不得阻塞首帧**：`EntryAbility` 的 `onCreate` / `onWindowStageCreate` 与首页 `aboutToAppear` 里不做任何同步 IO（官方冷启动优化第一条）。首页先渲染，异步等待词库就绪。
- `getRdbStore` 不要多线程并发调用（✅ d.ts 注明不支持）；全工程只有一个模块（`store/DictDb`）持有 `RdbStore`。

---

## 7. 应用架构

### 7.1 目录结构

```
LiteDict/entry/src/main/ets/
├── entryability/EntryAbility.ets          # UIAbility：只 loadContent，不做同步 IO
├── shareability/ShareLookupAbility.ets    # ShareExtensionAbility：暂存 want 与 session，loadContent
├── pages/
│   ├── Index.ets                          # 首页：HdsNavigation + Search + 联想列表
│   ├── WordDetail.ets                     # 词条详情（HdsNavDestination 壳）
│   ├── GlossWords.ets                     # 某中文词的英文候选列表（HdsNavDestination 壳）
│   ├── ShareLookup.ets                    # 分享详情页（无 Navigation，页内状态机）
│   └── DevShareHost.ets                   # 调试宿主页（仅 debug 可达）
├── view/                                  # 纯展示组件，不依赖导航容器，两处复用
│   ├── WordEntryView.ets                  # 词条正文
│   ├── SuggestionRow.ets                  # 联想行 / 候选行
│   └── TagRow.ets
├── model/                                 # DictEntry / Suggestion / ShareHit 等数据类型
├── store/
│   ├── DictDb.ets                         # 落盘 + 打开，唯一持有 RdbStore，暴露就绪状态
│   └── DictRepository.ets                 # exact / suggest / gloss / forms / resolveText
├── text/                                  # 输入归一化 / 分词 / 释义解析 / 一行核心义
└── common/                                # Logger、常量、标签映射
```

### 7.2 分层与数据流

- **UI（pages / view）** → **Repository** → **RdbStore**。UI 不拼 SQL，Repository 不碰 ArkUI。
- `DictDb` 暴露就绪状态（`notReady / preparing / ready / failed`）；首页与分享页订阅它，`preparing` 时显示"词库准备中"。
- 查询直接用 relationalStore 的异步接口（Promise），不阻塞 UI 线程；只有落盘这种大文件 IO 放 `taskpool`。
- 分享页与主界面是两个进程，各自有一套 `DictDb` 实例；进程间不共享任何内存状态。

### 7.3 状态管理（V2）

- `@ComponentV2` + `@Local` / `@Param` / `@Event`；需要观测的模型用 `@ObservedV2` + `@Trace`。
- 输入联想的竞态控制：每次输入令序号 `seq++`，查询返回时比对 `seq`，过期结果直接丢弃；输入防抖 60ms。
- 不把大对象放进 `AppStorage`；列表数据只放在页面组件的 `@Local` 里。
- 列表行的 `keyGenerator` 用稳定字符串（如词目），不要用 `JSON.stringify`。

---

## 8. 查询与文本处理规则

### 8.1 输入归一化与方向识别

1. `trim`，合并连续空白。
2. 去掉首尾的这些标点（反复去到没有为止；标点剥掉后露出来的首尾空白也一并去掉，两者交替进行到不再变化，如 `paradigm ,` → `paradigm`、`,  paradigm` → `paradigm`）：ASCII 的 `, . ; : ! ? " ' ( ) [ ] { } < >`，以及中文 / 全角的 `， 。 、 ； ： ！ ？ “ ” ‘ ’ （ ） 【 】 《 》 〈 〉 「 」 『 』 … · — –`。**不剥 `-`**（✅ 库里有 422 个以 `-` 开头的词条，如 `-able`；1,620 个以 `-` 结尾，如 `abdomino-`）；词内的连字符与撇号照常保留（`well-known`、`don't`）。
3. 长度上限 64 个字符，超出截断（截断后再 `trim` 一次）。
4. 含至少一个汉字（`[\u4e00-\u9fff]`）→ 中文模式；否则英文模式。词库 `dict.word` 大小写混存（✅ 91,257 条含大写：`I`、`Mr`、`April`、`E-MAIL`；主键 NOCASE 保证不区分大小写时没有重复），展示时用库里存的原文，比较一律不区分大小写。
5. 归一化后为空 → 视为空输入。

### 8.2 英文精确查询与词形回退

```sql
-- Q1 精确（主键，NOCASE）
SELECT word, phonetic, definition, translation, exchange, collins, oxford, tag, bnc, frq, rank
FROM dict WHERE word = ? LIMIT 1;
-- Q5 未命中时查原形（不加 LIMIT：一个变化形可能对应多个原形，选择规则见下）
SELECT lemma, kind FROM forms WHERE form = ?;
```

本节与 8.3 / 8.4 的 SQL 里，`?` 按 `bindArgs` 的顺序绑定。

查询顺序与规则（三种入口——首页、分享页、详情页点词——都只调用同一个查找函数，返回 `{ hit, entry, formOf? }`：`hit` = 命中的词条本身（列表行显示它，如 `ran · run的过去式`），`entry` = 要展示的词条（没跳原形时就是 `hit`，跳了就是原形），`formOf = { form, lemma, kind }` 存在时详情页显示提示条）：

1. Q1 用归一化后的输入原样查（主键 NOCASE，大小写无关）。
2. **命中的词条本身是变化形时**（✅ 2026-12-05 对成品库实测后补充）：ECDICT 把 `ran`、`walked`、`children` 这类变化形也收成了独立词条，Q1 会直接命中、走不到第 4 步的 Q5，直接展示会得到一个只有"run的过去式"一句话的空壳词条。所以命中后检查该词条的 `exchange` 是否含 `0:<原形>`（"我是原形的变化形"的标记，全库 58,625 条）。下面三条**全部**满足 → 不展示它自己，改为展示原形词条 + 提示条（`kind` 取 `forms` 表 `(form, lemma)` 行，取不到就解码 `1:` 类型码）：
   - 原形 ≠ 词目（`come` / `put` 这类规则动词的 `0:come` 是自指，1,989 条，不算）；
   - 该词条 `collins = 0` 且 `oxford = 0`（自身没有独立词条分量。`better`、`gone`、`written` 这类自身就是重要词条的 963 条照常展示自己，不跳转、不提示）；
   - 原形在 `dict` 里存在（1,357 条原形不在库，如 `odometer → odomete`，照常展示自己）。

   实测规模：符合条件的有约 5.4 万条，其中原形带柯林斯星级的有 17,931 条（`went → go`、`children → child`、`best → good`、`taken → take`）。
3. 未命中且输入含 `-` → 把 `-` 换成空格再查一次 Q1；输入含空格 → 把空格换成 `-` 再查一次 Q1（命中后同样过第 2 步）。ECDICT 里两种写法只有 7,140 条同时存在（`hello-world` 只有 `hello world`）。
4. 仍未命中 → Q5。结果按以下规则取一条：先丢掉 `lemma` 与输入仅大小写不同的行；再优先取 `lemma` 在 `dict` 里存在的行（1,371 条孤儿原形不在库）；剩下的按主键顺序取第一条。
5. Q5 命中 → 用 `lemma` 做 Q1，展示原形词条 + 提示条"`ran` 是 `run` 的过去式"。`kind` 可能是多值（`过去式/过去分词`），展示时把 `/` 换成 ` / `。`lemma` 自己也查不到（孤儿）→ 视为未收录。
6. 都没命中 → 未收录。

### 8.3 英文联想

```sql
-- Q2 前缀 + 常见度（第一个 ? = 小写前缀，第二个 ? = 前缀末字符码点 +1）
SELECT word, phonetic, translation, rank FROM dict
WHERE word >= ? AND word < ? ORDER BY rank LIMIT 12;
```

- **最短前缀 2 个字符**；只有 1 个字符时只做精确查询、不出联想（1 字符前缀范围可达数万行）。
- 精确命中单独查一次并置顶，不依赖排序碰巧。
- 上界计算前先把前缀转小写（`z` 的下一个字符是 `{`，在 NOCASE 排序里合法）。
- 性能后手：若真机上 2 字符前缀的 p95 超过 20ms，在建库时加一张 `prefix_top(prefix, word, rank)`（全部 1–2 字符前缀各取 Top 12，约 8 千行、200KB），短前缀直接查它。

### 8.4 中文反查

```sql
-- Q3 精确：输入词与"输入词 + 的"一起查，合并去重后统一按词频排（两个 ? 依次是 输入、输入 || '的'）
SELECT d.word, d.phonetic, d.translation, d.rank
FROM gloss g JOIN dict d ON d.word = g.word
WHERE g.term IN (?, ?)
GROUP BY d.word
ORDER BY (MIN(CASE WHEN g.frq > 0 THEN g.frq END)) IS NULL,   -- 有词频的排前面
         MIN(CASE WHEN g.frq > 0 THEN g.frq END),             -- 词频数值越小越常见
         (MIN(CASE WHEN g.bnc > 0 THEN g.bnc END)) IS NULL,   -- 没有词频的看 BNC
         MIN(CASE WHEN g.bnc > 0 THEN g.bnc END),
         d.word                                                -- 兜底，保证结果稳定
LIMIT 12;
-- Q4 前缀（第一个与第三个 ? = 输入，第二个 ? = 前缀末字符码点 +1）
--     DISTINCT：gloss 同一中文词占多行（✅ 实测不加会得到 ['数据','数据','数据包','数据包',…]）；
--     term != 输入：不把输入词自己列进"以…开头的中文词"
SELECT DISTINCT term FROM gloss WHERE term >= ? AND term < ? AND term != ?
ORDER BY length(term), term LIMIT 8;
```

- **排序用词频优先**，不用 `rank`：`rank` 里柯林斯星级权重过高，"老师"会排成 `rabbi, rebbe, teacher`；词频优先是 `teacher, rabbi, rebbe`（✅ 实测）。
- **"词 + 的"补偿，合并后统一排序**（✅ 2026-12-05 对成品库实测后修订）：形容词释义多带"的"，`pretty` 只在 `漂亮的` 下，而 `漂亮` 的直接命中是 `chic`、`pizzazz` 这类生僻词。原先"原词结果在前"会把 `pretty` 挤到第 6 位、把 `happy` 挤出 `快乐` 的前 10，所以改为两组结果合并后统一按词频排：`漂亮 → pretty, sweet, smart…`、`快乐 → happy, pleasure…`、`重要 → much, big, important…`、`美丽 → beautiful, fair…`；`老师 → teacher, rabbi, rebbe` 不受影响。第二个参数恒为"输入 + 的"（输入本身以"的"结尾时会多出一个不存在的词，不影响结果）。
- 同一个英文词在两个中文词下都有记录时（`chic` 同时在 `漂亮` 与 `漂亮的` 下），取它最小的正词频参与排序（上面的 `MIN(CASE …)`）。
- 行里要显示音标与一行释义：上面的 `JOIN dict` 一次取齐（`gloss` 走主键 `(term, word)`，`dict` 走主键 `word`），不要对最多 12 个词再逐个查 Q1。
- 中文模式不做子串模糊搜索（全表扫描约 50ms，本机量级），未收录就明确提示。
- 中文前缀输入同样适用"词 + 的"的精确补偿；前缀列表里出现"漂亮的"这类词是正常的，点击进入它的候选页。

### 8.5 分享文本解析（`DictRepository.resolveText`）

1. 取文本：`record.content`；`content` 为空时用 `record.title`。`utd` 为链接类或文本以 `http(s)://` 开头 → UNSUPPORTED。
2. 整段文本（去首尾空白后）≤ 4 个词时，先把**整串**当短语做精确查询（8.2 的查找函数），命中 → SINGLE。中文同理：整段是一个 ≤ 10 字的汉字段且中文精确查询（8.4 的 Q3，含"的"补偿）命中 → SINGLE，展示排第一的英文候选的词条。
3. 分词：英文 `[A-Za-z]+(?:['’-][A-Za-z]+)*`；汉字连续段 `[\u4e00-\u9fff]+`（长度 ≤ 10 时做中文精确查询，命中则作为一个命中项：展示排第一的英文候选的词条，并记下这个中文词供行内显示，如 `瀑布 → waterfall`）。
4. **最长短语匹配**：从左到右，依次尝试 3 词、2 词、1 词组合的精确查询，命中即作为一个命中项并跳过相应词数（这样 `in terms of` 是一个词条，而不是三个）。组合查询用空格连接后走 8.2 的查找函数（第 2 步的"变化形跳原形"同样生效）。
5. 每个未命中的单词做一次词形回退（8.2）。
6. 排序与去重（✅ 用参照实现跑过真实文本后补细）：**同一个表面词只算一条**（不分大小写，保留首次出现时的写法）；汉字段的命中如果它的首位英文候选已经被别的词展示了，就丢掉这一条（避免 `teacher 老师` 出两条 teacher）；但 `good` 与 `best → good` 是两个不同的词，都要保留。然后按**要展示的词条**的 `rank` 降序（**生僻词在前**；`is` 按 `be` 的 rank 排），排序必须稳定，最多 20 条。未命中的词去重后按出现顺序汇总成一行（"另有 M 个词未收录"）。
7. 文本最多处理前 2000 个字符。

### 8.6 一行释义（列表行用）

取 `translation` 第一行，保留词性前缀（如 `n. 范例, 式样, 词形变化表`），`maxLines(1)` + 省略号；`translation` 为空时取 `definition` 第一行。

### 8.7 展示用解析规则（`text/` 纯函数；详情页、首页行、分享页共用）

✅ 2026-12-05 对成品库实测后定。中文释义共 829,079 行，其中 25.8% 以词性开头、53.3% 以 `[网络]` `[医]` `[计]` 这类方括号标记开头、20.7% 没有任何前缀——不能假设"每行都是 `n. xxx`"。

- **词性前缀**：行首匹配 `^(?:comb\.form|[A-Za-z]{1,8}\.(?:/[A-Za-z]{1,8}\.)*)\s*`（`n.` `a.` `vt./vi.` `abbr.` `interj.` `comb.form` 都能匹配；ECDICT 的形容词多数写作 `a.`，照原文显示，不改写；✅ 827 行是 `vt.打倒` 这种前缀后没有空格的，所以不强制要求空格）。匹配到**且后面还有正文** → 词性列 = 匹配原文，正文 = 去掉前缀后的部分；没匹配到（含 `[网络]` `[医]` `[计]` 这类方括号标记开头的行，占中文释义 53%）→ 词性列为空，正文 = 整行（方括号标记留在正文里，对应 `DESIGN.md` 4.5"没有词性前缀的行归入词性列为空的一张卡"）。整行只有一个 `wife.` 这样的参见词（✅ 英文释义里有 2,100 行）也按无前缀处理。
- **释义卡分组**：`translation` / `definition` 按换行拆成行、去首尾空白、丢空行；**相邻且词性相同的行归入同一张卡**，保持词库里原有的先后顺序。整体为空 → 该分区不出现。
- **英文释义可点词**：正文里匹配 `[A-Za-z]+(?:['’-][A-Za-z]+)*` 的片段是可点词，其余字符（标点、数字）保持一级色；点击时用该词再走一次 8.2 的查找函数。
- **词形变化**：`exchange` 按 `/` 拆成 `类型码:词形`。忽略 `0:`、`1:`（变化形词条的回指标记）与空词形；其余按 过去式(`p`) → 现在分词(`i`) → 过去分词(`d`) → 复数(`s`) → 第三人称单数(`3`) → 比较级(`r`) → 最高级(`t`) 的固定顺序显示（与 `forms.kind` 的多值顺序一致），词形不可点。不认识的类型码直接丢弃（全库仅 5 条 `f:`）。
- **标签**：`tag` 按空白拆分，只认 `zk gk cet4 cet6 ky ielts toefl gre` 八个；显示顺序与文案固定为 `zk 中考 → gk 高考 → cet4 四级 → cet6 六级 → ky 考研 → ielts 雅思 → toefl 托福 → gre GRE`；`oxford = 1` 追加"牛津 3000"；`collins` 0–5 颗星。
- **音标**：词库里不带括号，展示时按 `DESIGN.md` 2.5 包成 `/音标/`。

---

## 9. 分享详情页规格

### 9.1 配置（`entry/src/main/module.json5`）

```json5
"extensionAbilities": [
  {
    "name": "ShareLookupAbility",
    "srcEntry": "./ets/shareability/ShareLookupAbility.ets",
    "type": "share",
    "exported": true,
    "label": "$string:share_ability_label",     // 分享方式区显示名，如"查词典"
    "icon": "$media:share_icon",                // 单色图标
    "skills": [{
      "actions": ["ohos.want.action.sendData"],
      "uris": [{ "scheme": "file", "utd": "general.text", "maxFileSupported": 1 }]
    }]
  }
]
```

- 只声明文本类 utd，分享图片 / 文件时图标自然不出现。
- ✅ `general.plain-text`（连字符）归属于 `general.text`；官方注释说"支持全部图片类型可声明 `general.image`"，即父类型可覆盖子类型。⚠️ 阶段 A3 用宿主页分别以 `TEXT` 与 `PLAIN_TEXT` 分享各测一次；若 `PLAIN_TEXT` 匹配不到，就把 `general.plain-text` 一并声明。
- `scheme` 为预留字段，照官方示例填 `file`。

### 9.2 Ability（✅ API 见 `API_NOTES.md` §3.4）

```ts
export default class ShareLookupAbility extends ShareExtensionAbility {
  onSessionCreate(want: Want, session: UIExtensionContentSession): void {
    ShareSessionHolder.attach(want, session);        // 模块级单例：暂存 want 与 session 供页面取用
    session.loadContent('pages/ShareLookup');        // 先出画面，解析与查询由页面异步做
  }
  onSessionDestroy(): void { ShareSessionHolder.detach(); }
}
```

- 页面通过 `ShareSessionHolder` 取 `session`，退出时 `session.terminateSelfWithResult({ resultCode: systemShare.ShareAbilityResultCode.CLOSE })`（`BACK` = 回分享面板，`ERROR` = 回面板并提示错误，`CLOSE` = 关面板）。
- ✅ 嵌入页里**不能拉起三方应用**（`UIExtensionContext.startAbility` 自 API 12 起报 16000069）。本页只做"查词 + 关闭"，不需要跳转。
- ✅ `aa start` 无法直接拉起 UIExtensionAbility（错误码 10100102），**只能通过系统分享面板进入**。
- 窗口尺寸不要在 `onSessionCreate` 里同步取，监听 `session.getUIExtensionWindowProxy().on('windowSizeChange')`。

### 9.3 调试宿主页（`pages/DevShareHost`，仅 debug 可达）

一个 `TextArea` + "分享"按钮，用官方"分享文本"示例的写法拉起系统分享面板（✅ `notes/share-ext/share-utd-text.md`）：

```ts
import { systemShare } from '@kit.ShareKit';
import { uniformTypeDescriptor as utd } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const shareData = new systemShare.SharedData({ utd: utd.UniformDataType.TEXT, content: text, title: 'Lexio 自测' });
const controller = new systemShare.ShareController(shareData);
const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
await controller.show(context, {
  selectionMode: systemShare.SelectionMode.SINGLE,
  previewMode: systemShare.SharePreviewMode.DETAIL,
  anchor: 'btnShare',
});
```

- 宿主页提供几个预置按钮：单词、短语、句子、段落、链接、`PLAIN_TEXT` 类型。
- 真实场景补充验证：模拟器预装的浏览器（`com.huawei.hmos.browser`）可划词分享；模拟器没有备忘录。

---

## 10. 性能预算与度量

### 10.1 预算

| 指标 | 预算 | 度量方式 |
|---|---|---|
| 冷启动 `TotalTime`（真机，debug 包） | ≤ 1500 ms（目标 1000） | `aa start -W`，杀进程后测 5 次取中位 |
| 词库首启落盘（真机） | ≤ 3 s，且不阻塞首帧 | hilog 打点 |
| 精确查询（真机） | p95 ≤ 10 ms | 查询自检页（200 次） |
| 2 字符前缀联想（真机） | p95 ≤ 20 ms | 查询自检页（50 个前缀） |
| 输入到联想列表刷新 | p95 ≤ 100 ms | 防抖 60 + 查询耗时 + 一帧，按打点推算 |
| 详情页数据就绪 | ≤ 50 ms | hilog 打点 |
| 分享页首条结果（词库已就绪） | ≤ 800 ms | hilog：`onSessionCreate` → 首条结果渲染 |
| 内存 PSS（真机，查词 10 次后） | 每进程 ≤ 200 MB | `hidumper --mem <pid>` |
| 输入期间帧率 | 无 > 100 ms 的卡顿 | `SP_daemon -f` |
| HAP 体积 | ≤ 85 MB（按 MiB 计，即 ≤ 89,128,960 字节；词库本身约 80.7 MB，留给代码约 4.3 MB） | `ls -la` |
| 权限 / 网络 | 0 权限，0 网络 | 检查 `module.json5` |

模拟器（x86）的绝对值只用于回归对比，不作验收依据。

### 10.2 度量命令（✅ 文档原文；设备侧工具已在模拟器确认存在）

```bash
B=com.example.litedict
# 冷启动耗时（API 20+；release 签名不支持 -W，用 debug 包测）
hdc shell aa force-stop $B
hdc shell aa start -b $B -a EntryAbility -W
# 进程与内存（主进程 + share 扩展进程是两个）
hdc shell ps -ef | grep litedict
hdc shell hidumper --mem <pid>
# 帧率 / CPU / GPU / 内存（交互期间采 20 次；-c CPU -g GPU -f FPS 与抖动 -r 内存 -t 温度）
hdc shell SP_daemon -N 20 -PKG $B -c -g -f -r
# 自动化：点搜索框 → 免坐标输入（API 18+）→ 返回键
hdc shell uitest uiInput click <x> <y>
hdc shell uitest uiInput text paradigm
hdc shell uitest uiInput keyEvent Back
# 断言与取证
hdc shell uitest dumpLayout -p /data/local/tmp/litedict.json && hdc file recv /data/local/tmp/litedict.json .
hdc shell uitest screenCap -p /data/local/tmp/1.png && hdc file recv /data/local/tmp/1.png .
# 日志（应用日志只留约一分钟，边操作边落盘；也可用 devecocli log --follow）
hdc hilog | grep -E "Lexio" | tee logs/run.txt
```

hilog 打点约定（tag `Lexio`）：`db_provision_ms`、`db_open_ms`、`query_ms kind=exact|suggest|gloss|forms`、`detail_ready_ms`、`share_first_result_ms`。

### 10.3 性能编码规则（✅ 官方最佳实践，存档见 `notes/perf/`）

1. 生命周期回调（`onCreate` / `onWindowStageCreate` / `aboutToAppear`）里不做同步计算与同步 IO。
2. 不变量用 `const`；不用 `ESObject`；键值容器用 `HashMap` / `Map` 而不是 `Record`。
3. 状态变量最小化：能用临时变量算完再一次赋值的，不拆成多个状态；不做层层传参。
4. 列表行结构保持稳定，行内 `Text` 设 `maxLines`；不使用 Web / RichText。
5. 内容区不用大面积模糊、阴影；模糊效果只在材质允许的位置出现（5.3）。
6. `ResultSet` 用完立即 `close`；查询带 `LIMIT`；不查 `SELECT *`。
7. 动画只用系统转场；不为装饰加自定义动画。

---

## 11. 执行顺序

每个阶段结束的门槛：`hvigorw assembleHap` 通过、`devecocli check lint` 无新增 error、模拟器上可安装运行、阶段结论写入 `VALIDATION.md`。

### 阶段 A — 探针（先回答会推翻方案的问题）

探针做成 LiteDict 工程里的 debug 页面，不另起工程。

| 探针 | 要回答的问题 | 判定 |
|---|---|---|
| A1 预置库 | 把原型库（`/tmp/ecdict-probe/gloss/litedict_probe.db`，80.4MB；不在了就用 `schema_final_probe.py` 重产）拷到 rawfile → 按范围读 fd 落盘 → `getRdbStore({ isReadOnly: true })` 打开。记录：实际落盘目录、拷贝耗时、打开耗时、`SELECT sqlite_version()`、四类查询各 200 次的 p50 / p95、两个进程同时打开是否正常、只读模式下写入是否如文档所述报 801 | 能打开且查询达标 → 继续；`isReadOnly` 异常 → 改普通模式打开并记录；完全打不开 → **停下上报**（这会推翻数据方案） |
| A2 导航容器 | 首页壳：HdsNavigation + stackBuilder 里的 Search + 列表上滑。模拟器看结构；真机看标题栏材质、滚动模糊、输入时是否掉帧 | 真机效果可接受 → D7 成立；否则按 5.4 回退原生并记录原因。真机不在线 → 结构先行，视觉验收挂起 |
| A3 分享详情页 | 最小 ShareExtensionAbility + 调试宿主页。记录：面板形态与可用高度、划词分享实际的 utd（`TEXT` 还是 `PLAIN_TEXT`）、返回手势行为、页内 `List` / `Scroll` 是否正常、进程数（`ps`）、首屏耗时、首启经分享进入时词库未就绪的表现 | 详情页能被拉起并显示内容 → 继续 |
| A4 性能工具 | 在模拟器与真机各跑一遍 10.2 的命令 | 命令可用、输出可解析 |

**门禁**：四项结论写入 `VALIDATION.md`"探针结论"。任何 ✅ 事实被推翻 → 更新本手册对应条目并在 `VALIDATION.md` 标明。

### 阶段 B — 数据管线

`tools/build_db.py` + `tools/README.md`（用法）；产出 `ecdict.db` 放入 rawfile；黄金集自检通过；体积与 6.4 对得上（±10%）。

### 阶段 C — 查询层

`DictDb`（落盘、打开、就绪状态、版本校验）+ `DictRepository`（8.1–8.5 全部规则）+ `text/` 解析函数；查询自检页在设备上跑黄金集与延迟基准并输出 hilog。

### 阶段 D — 应用内查词

首页（4.1 全部状态）、详情页（4.2）、中文候选页、关于半模态；深浅色与最大字号过一遍。

### 阶段 E — 分享详情页

4.3 全部状态；调试宿主页；浏览器真实划词分享补充验证。

### 阶段 F — 沉浸光感精修、性能度量与验收

按 5.2 / 5.3 逐条检查；跑满 10.1 预算表；完成第 12 节验收矩阵；写交付说明。

---

## 12. 验收矩阵

每项在 `VALIDATION.md` 记录 PASS / FAIL / 挂起（注明原因）+ 实测值 + 证据文件名（截图 / 日志放 `notes/evidence/`）。

| # | 场景 | 步骤 | 通过标准 |
|---|---|---|---|
| S01 | 构建与安装 | `hvigorw assembleHap`；装模拟器；签名后装真机 | 均成功；HAP ≤ 85MB（MiB 口径，见 10.1） |
| S02 | 首启词库落盘 | 卸载重装 → 冷启 → 查词；杀进程重启 | 首帧不被阻塞；落盘 ≤ 3s；二次启动不重复拷贝；拷贝中途杀进程后可恢复 |
| S03 | 英文精确查询 | 输入 `paradigm` `Protocol` `well-known` `don't` `hello-world` | 全部命中；大小写无关；≤ 10ms |
| S04 | 词形回退 | 查 `ran` `children` `happier` | 显示原形词条 + "是 … 的过去式 / 复数 / 比较级" |
| S05 | 英文联想 | 依次输入 `p` `pa` `par` `para` `co` | 1 字符只有精确；≥ 2 字符出联想；精确命中置顶；`par` 的结果以常见词开头（parent, party, …） |
| S06 | 词条详情 | 打开 `paradigm` | 音标 `/ˈpærədaim/`、一颗 ★（柯林斯 1 星）、考研 / GRE、按词性分卡、英文释义、复数 paradigms 全部正确；点英文释义里的单词能跳转并能返回 |
| S07 | 中文反查 | 输入 `瀑布` `老师` `手机` `漂亮` `数据` | `老师` 首选 `teacher`；`漂亮` 能出 `pretty`；`数据` 给出前缀中文词并可进入候选列表 |
| S08 | 未收录词 | 输入 `zzzzqqqq` | 行内提示，不崩溃，无残留列表 |
| S09 | 分享：单词 / 短语 | 宿主页分享 `serendipity`、`in terms of` | SINGLE 视图直接出词条 |
| S10 | 分享：句子 / 段落 | 宿主页分享含 30 词的英文段落 | LIST 视图，生僻词在前，≤ 20 条，未收录词汇总一行；点行进 DETAIL 可返回 |
| S11 | 分享：边界 | 链接、纯中文、空内容、超长文本；`PLAIN_TEXT` 类型 | 链接 → UNSUPPORTED；其余有合理提示不崩溃；图标在该出现的场景出现、图片分享时不出现 |
| S12 | 分享：退出 | 点"关闭"；系统返回手势 | 关闭按钮关掉面板；返回手势行为与 A3 记录一致 |
| S13 | 沉浸光感（真机） | 首页 / 详情页 / 中文候选页标题栏渐变雾幕、列表上滑透底、"关于"半模态、长按选择文本 | 雾幕空间渐变自然（越靠屏顶越糊、向下羽化到清晰）、内容能从标题栏下透出；内容块上沿贴雾幕下沿、下沿铺到屏幕物理底边；深浅色都正常；三个材质查询值已记录。**模拟器上雾幕退化为半透明底属正常** |
| S14 | 性能 | 跑满 10.1 | 全部达标；未达标项给出已实施的优化或明确的后续方案 |
| S15 | 零权限零网络 | 检查 `module.json5`；使用过程无任何授权弹窗 | 无 `requestPermissions`；无网络权限 |
| S16 | 稳定性 | 连续查 200 个词；切后台 / 灭屏 / 重启；旋转屏幕 | 内存无持续增长（前后 PSS 差 ≤ 20MB）；无崩溃；状态正常 |
| S17 | 可访问性与字号 | 最大系统字号；深色模式；TalkBack 读"关闭"按钮 | 关键信息不截断；按钮有可读标签 |

---

## 13. 风险与回退

| 风险 | 影响 | 应对 |
|---|---|---|
| relationalStore 打不开预置库，或只读模式异常 | 极高（推翻数据方案） | 阶段 A1 最先验证；回退顺序：去掉 `isReadOnly` → 检查落盘路径 → 仍不行则停下上报 |
| HDS 标题栏内 Search 布局 / 材质 / 性能不达标 | 视觉降级 | 按 5.4 回退原生 Navigation，官方有同款示例 |
| 划词分享的 utd 匹配不到，图标不出现 | 主入口失效 | 同时声明 `general.text` 与 `general.plain-text` |
| 分享面板可用高度小 | 体验 | 行高紧凑；页内滚动；先出单条再出列表 |
| 分享页独立进程冷启动慢 | 首屏慢 | 先渲染 LOADING；查询异步；真机实测后再决定是否优化 |
| 2 字符前缀联想在真机超预算 | 输入卡顿 | 8.3 的 `prefix_top` 预计算表；或最短前缀提到 3 |
| 模拟器无法验收光感 | 流程 | 真机验收为门禁；无真机时标注挂起，不阻塞其余验收 |
| 词库体积被否定 | 包体 | gzip 方案：HAP ≈ 37MB，首启用 `zlib.createGZip()` 流式解压（API 12，✅ d.ts 有此接口） |
| ECDICT 数据许可不明 | 合规 | "关于"页署名 + MIT 许可全文；不混入其他数据源 |

---

## 14. 交付物与完成定义

**交付物**

0. `lite-dict/DESIGN.md`：视觉设计规范（字阶、间距、颜色与图标资源名、各页面各状态的长相、视觉验收清单 V01–V15）。
1. `lite-dict/LiteDict/`：可构建、可安装的工程。
2. `lite-dict/tools/build_db.py` 与 `tools/README.md`：任何人按说明可从 `ecdict.csv` 重建 `ecdict.db`。
3. `lite-dict/VALIDATION.md`：探针结论（A1–A4）、验收矩阵逐项结果（S01–S17）、视觉验收 V01–V15、性能预算表实测值、偏离与待决事项。
4. `lite-dict/notes/evidence/`：关键截图与日志。
5. `lite-dict/API_NOTES.md` 增补"开发期新发现"一节。

**完成定义**

- S01–S17 在模拟器全部 PASS，或明确标注"仅真机可验 / 挂起"及原因；真机在线时这些项也 PASS。
- V01–V15（除确需真机的光感效果外）逐项有截图并与 `DESIGN.md` 一致。
- 性能预算表填满实测值。
- `devecocli check lint` 无新增 error。
- 交付说明里列出所有偏离本手册的决定，以及你对产品侧的改进建议（例如真机上看到的体验问题）。

---

## 附录 A · API 锚点速查

"核对"列：**复核** = 本手册编写时在 SDK d.ts / 存档文档里逐条再次核对过；**调研** = 并行调研 Agent 核对并给出 d.ts 行号，开发时可直接用，遇到不一致以 d.ts 为准。

| 能力 | API | 版本 | 核对 |
|---|---|---|---|
| HDS 组件入口 | `@kit.UIDesignKit` 导出 `HdsNavigation` `HdsNavDestination` `HdsListItemCard` `HdsTabs` `hdsMaterial` 等，无需 ohpm 依赖 | kit 5.0.0(12) | 复核 |
| 标题栏自定义区 | `TitleBarContentOptions.stackBuilder?: CustomBuilder`、`bottomBuilder?: BottomBuilderParams`（`@hms.hds.hdsBaseComponent.d.ets:1896,1926`） | 6.0.0(20) | 复核 |
| HDS 沉浸光感 | `TitleBarStyleOptions.systemMaterialEffect?: SystemMaterialParams { materialType?, materialLevel? }`（`:1369,1455`）；`MaterialType { NONE, ADAPTIVE, IMMERSIVE }`、`MaterialLevel { EXQUISITE, GENTLE, SMOOTH, ADAPTIVE }`；`hdsMaterial.getSystemMaterialTypes()` | 6.1.0(23) | 复核 |
| HDS 模拟器限制 | 官方简介："不支持 HDS 沉浸视效，包括……沉浸光感材质"（`notes/hds/ui-design-introduction.md:84-88`） | — | 复核 |
| HdsNavigation | 构造 `HdsNavigation(pathInfos?: NavPathStack)`；`titleMode` `hideTitleBar` `hideBackButton`（仅 MINI 生效）`dynamicHideTitleBar` `bindToScrollable` `ignoreLayoutSafeArea` | 5.1.0(18) / 6.0.0(20) | 调研 |
| HdsNavDestination | 标题栏同 `HdsNavigationTitleBarOptions`；`titleMode` 仅 MINI(100) / MODAL(101)；`onBackPressed` | 5.1.0(18)；onBackPressed 6.0.0(20) | 调研 |
| 原生材质模块 | `uiMaterial.ImmersiveMaterial(options?: ImmersiveOptions)`；`ImmersiveOptions { style?, materialColor?, colorInvert?, applyShadow?, interactive?, lightEffect? }`；`MaterialLevel.EXQUISITE / GENTLE / SMOOTH`；`getGlobalMaterialLevel()`；`isImmersiveMaterialSupported()`；`getMaterialInfo()`；`Material.empty`；`ImmersiveStyle { ULTRA_THIN, THIN, REGULAR, THICK, ULTRA_THICK }` | 26.0.0 | 复核 |
| 原生材质开关 | `module.json5` metadata `ohos.arkui.UIMaterial.state` = `default` / `enable` / `disable`（仅 entry 模块）；开启要求 targetSdkVersion ≥ 26.0.0 | 26.0.0 | 复核 |
| 原生材质范围 | 仅 Navigation/NavDestination 标题栏、底部 TabBar、弹层类（Dialog / Menu / Popup / Tips / bindSheet / Toast / 文本选择菜单等）、Select / Toggle / Slider | 26.0.0 | 复核 |
| Navigation 标题栏材质 | `NavigationTitleOptions.systemMaterial?: Material`、`scrollEffectOptions`、`ScrollEffectType.GRADUAL_BLUR`、`barStyle: BarStyle.STACK`（`navigation.d.ts:1891,1664,1653,1771`） | 26.0.0（barStyle 12） | 复核 |
| NavDestination | `title(value, options)`；`onBackPressed` 返回 true 表示拦截；`onShown` / `onHidden` / `onReady` / `onWillShow` 等 | 9–12 | 调研 |
| 系统路由表 | `navDestination(builder)` + `pushPathByName`；或 `routerMap` + `route_map.json` | 10 / 11 | 调研 |
| Search | `searchButton(value, option?)`（`search.d.ts:524`）、`enablePreviewText`（`:1236`）、`enterKeyType`、`cancelButton`、`onChange`、`onSubmit`。**没有 `onClear`**，清空靠 `onChange` 收到空串判断 | 8–12 | 复核 |
| bindSheet 材质 | `SheetOptions.systemMaterial?: SystemUiMaterial`（`common.d.ts:12155`） | 26.0.0 | 调研 |
| API 26 新组件 | `ChipV2` / `ChipGroupV2`（`@ohos.arkui.advanced.ChipGroupV2.d.ets`）、`PopupV2`（`@ohos.arkui.advanced.PopupV2.d.ets`）、`SelectionContainer` | 26.0.0 | 复核 |
| 可点击文本 | `Text` + `Span`，`Span.onClick` | 7 | 调研 |
| relationalStore 打开 | `getRdbStore(context, config)`；`StoreConfig { name, securityLevel, customDir?(11), isReadOnly?(12), rootDir?(18), … }`；只读库写入报 801 | 9 / 12 / 18 | 复核 |
| 文件与资源 | `fs.readSync` / `fs.writeSync` / `fs.rename`；`resourceManager.getRawFdSync(name): RawFileDescriptor { fd, offset, length }`、`closeRawFdSync` | 9–10 | 调研 |
| 压缩（备选） | `zlib.createGZip()` 流式解压（`@ohos.zlib.d.ts:1095`）、`zlib.decompressFile` | 12 / 9 | 复核 |
| 分享接收 | `ShareExtensionAbility.onSessionCreate(want, session)`；`systemShare.getSharedData(want)` → `getRecords()[0].content`；`session.loadContent(path)`；`session.terminateSelfWithResult({ resultCode })` | 10 / 11 | 复核 |
| 退出码 | `systemShare.ShareAbilityResultCode { ERROR = -1, BACK = 0, CLOSE = 1 }` | 12 | 复核 |
| UTD | `UniformDataType.TEXT = 'general.text'`、`PLAIN_TEXT = 'general.plain-text'`（归属 TEXT） | 10 | 复核 |
| 分享宿主 | `new systemShare.SharedData({ utd, content, title })`；`new systemShare.ShareController(data)`；`controller.show(uiAbilityContext, { selectionMode, previewMode, anchor })` | 11 | 复核 |
| 扩展窗口 | `session.getUIExtensionWindowProxy(): uiExtension.WindowProxy`，`on('windowSizeChange' / 'avoidAreaChange')` | 12 | 调研 |
| 扩展进程模型 | `extensionAbilities[].extensionProcessMode` 缺省 `bundle`（独立于主进程） | — | 复核 |
| 调试开关 | `BuildProfile.BUILD_MODE_NAME`、`BuildProfile.DEBUG` | — | 复核 |
| 冷启动基准 | 官方：冷启动 > 1100ms 判为缓慢，> 3 秒显著影响体验 | — | 复核 |

---

## 附录 B · 本机实测数据（2026-12-05）

脚本与原始输出都在 `notes/ecdict-probe/`。

| 探针 | 脚本 / 输出 | 结论 |
|---|---|---|
| ECDICT 体积与字段分布 | `measure.py` → `result.md` | 770,611 条；全量 SQLite 81.9MB；核心（柯林斯或牛津）13,993 条；有音标 28.3%（核心 93.6%） |
| 一行核心义可行性 | `ballstat2.py` → `result.md` | 核心词首行 ≤ 64B 占 96.6%；释义首行为"词性. 同义词1, 同义词2" |
| 中文倒排表分层 | `gloss_probe.py` → `gloss_result.txt` | quality 层 2.74MB（47 个常用词漏 2 个）；rich 层 9.9MB（漏 1 个）；全量 27.3MB（漏 0 个）。体积由"收录多少中文词"决定，与每词保留几个候选几乎无关 |
| 表结构体积对比 | `schema_probe.py` → `schema_result.txt` | 普通表 + 索引 81.9MB → `word` 做主键 67.2MB → 再去 `exchange` / `pos` 63.9MB |
| **最终表结构原型** | `schema_final_probe.py` → `schema_final_result.txt` | 四表合计 80.4MB；5 条访问路径全走主键；`老师 → teacher, rabbi, rebbe`；`漂亮`需查`漂亮的`；`ran → run 过去式` |
| rawfile 在 HAP 中的存储 | `hello-hmos` 副本加 4MB 文本 + 2MB 二进制试构建 | 全部 `Stored`，0% 压缩；HAP 5.74MB |
| 设备侧工具 | 模拟器 `ls /system/bin` | `SP_daemon hidumper hiperf hitrace uitest aa bm hilog` 齐全；无 `hiprofiler_cmd` |

---

## 附录 C · 文档索引（`notes/`）

| 目录 | 内容 |
|---|---|
| `immersive-light/` | ArkUI 沉浸光感全系列：简介、开启方式、材质视效、组件适配、典型场景（含"搜索框标题栏效果"示例）、功耗优化、FAQ；HDS 材质指南；空间化最佳实践 |
| `hds/` | UI Design Kit 简介、HdsNavigation / HdsNavDestination / HdsListItemCard / HdsTabs 等参考与指南 |
| `arkui-26/` | Navigation、NavDestination、bindSheet、Popup、Toast、StyledString、ChipGroupV2、SegmentButton(V2) |
| `share-ext/` | UIExtensionAbility / UIExtensionContentSession 参考、UTD 列表、`aa` 工具、module.json5 配置、分享文本示例 |
| `perf/` | 冷启动优化、ArkTS 高性能编程、状态管理性能、LazyForEach、长列表、动效、relationalStore 持久化与批量操作、包体积；hidumper / hitrace / SP_daemon / hiperf / uitest / aa 工具文档 |
| `ecdict-probe/` | 上文全部探针脚本与输出 |
| 根目录下的 `share-*.md` `pastebutton.md` `form-*.md` `textToSpeech.md` `floatingBall-*.md` `floatView-*.md` 等 | 第一轮核对时的存档，对应 `API_NOTES.md` |
