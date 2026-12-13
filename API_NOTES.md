# Lexio API 核对笔记

> 2026-12-13 定名：应用正式名称为 **Lexio**（上架名称）；正文与证据中的 LiteDict 为定名前的显示名（当时实测事实），原文保留。

记录 2026-12-05 对《设计背景文档 v0.1》（`dictionary-app-design-doc.md`）中全部 API / 数据源结论的逐条核对。

**信息源优先级**：SDK d.ts 实际签名（CLT 26.0.0.865，API 26）> 离线官方文档（`devecocli docs` 1.3.12）> 网络一手来源。不一致处已注明以谁为准。离线文档原文存档在 `notes/`，文档 ID 见 §9。

**本轮无设备在线**（`hdc list targets` 为空），只有静态核对 + 桌面端数据实测；运行时才能定的项单列在 §8。

## 1. 结论速览

| # | 设计文档原结论 | 核对结果 | 处置 |
|---|---|---|---|
| 1 | FTS（fts4/fts5）+ ICU 分词 | ✅ ICU 配 fts4（API 17）；自研 CUSTOM 分词器配 fts5（API 18） | 补充选型 |
| 2 | `isTokenizerSupported()` 探测 | ✅ API 18，入参是 `Tokenizer` 枚举 | — |
| 3 | SelectionExtensionAbility 仅 PC/2in1 | ✅ d.ts 明确 "supported only on PCs/2-in-1" | — |
| 4 | READ_PASTEBOARD 词典不可申请 | ✅ 白名单不含词典 | — |
| 5 | PasteButton 临时授权、切后台失效 | ✅ 且授权期内调用次数无限制 | — |
| 6 | 分享面板接收 text/plain | ✅ 且有更优形态：**ShareExtensionAbility 分享详情页**（嵌入面板、不切 App） | **升级为主入口** |
| 7 | 卡片不支持输入框 | ✅ TextInput / Search 无卡片能力标记 | — |
| 8 | `USE_FLOAT_BALL` 为 user_grant | ❌ 实为 system_basic + **系统授权 + ACL 受限权限**，需 AGC 审核 | **必须修正** |
| 9 | 闪控球 menuTemplate | ❌ API 20–26 的 d.ts 与官方文档均无 | 玩法二/三需重设计 |
| 10 | 四模板描述 | ⚠️ EMPHATIC = 图标+标题+内容；第四种是 SIMPLE（仅标题、可双行） | 微调 |
| 11 | 70–98×40vp、双球 76vp、配额 1/2 | ✅ | — |
| 12 | 仅 Phone / Tablet | ⚠️ HarmonyOS 7.0.0 起增加 PC/2in1 | 微调 |
| 13 | （未提及） | 🆕 API 26 有 `floatView` 闪控窗，可与球 bind；但 `FLOAT_VIEW` 仅开放游戏直播 / 金融盯盘 | 不纳入路线 |
| 14 | 卡片与 App 共用 SQLite | ⚠️ 卡片进程不能直接读库，须经 `updateForm` 推送；定时刷新 50 次/卡/天 | 修正表述 |
| 15 | TTS 在线 / 离线双模式 | ❌ 在线模式当前不支持；英文仅美音 Laura 且需下载 | 修正 |
| 16 | TTS `onData` 回调吐 PCM | ✅ 但需 `playType: 0`，默认模式不返回音频流 | 设计取舍 |
| 17 | ASR 仅中文普通话 | ✅ | — |
| 18 | ECDICT MIT、闭源上架零风险 | ⚠️ 仓库 LICENSE 确为 MIT；但 README 无数据许可声明、来源混合 | 低风险、非零 |
| 19 | ECDICT 约 340 万词条 | ⚠️ 基础版 `ecdict.csv` 实为 770,611 条；完整版在 `stardict.7z` | 确认用哪版 |
| 20 | ECDICT SQLite 体积（待验证） | ✅ 实测：全量 81.9MB / 精简 8.0MB | 已消解 |
| 21 | 蒸馏规则"截取首个分号前" | ❌ ECDICT 首行是"词性. 同义词1, 同义词2"，含分号仅约 3% | 重写规则 |

## 2. 数据层（relationalStore）

`@ohos.data.relationalStore`（`@kit.ArkData`），`notes/relationalStore-*.md`。

```ts
// StoreConfig（开库时注册分词器）
tokenizer?: relationalStore.Tokenizer   // API 17
enum Tokenizer { NONE_TOKENIZER = 0, ICU_TOKENIZER = 1 /*17*/, CUSTOM_TOKENIZER = 2 /*18*/ }
relationalStore.isTokenizerSupported(tokenizer: Tokenizer): boolean   // API 18
pluginLibs?: Array<string>              // API 12，自定义动态库（≤16 个），可实现 FTS5 可加载分词器扩展
```

- `tokenizer` 不填：FTS 下**不支持中文和多语言分词**，仅支持英文。
- `ICU_TOKENIZER`：支持中文与多语言，建表 `CREATE VIRTUAL TABLE t USING fts4(name, content, tokenize=icu zh_CN)`。
- `CUSTOM_TOKENIZER`（API 18，自研分词器）：简繁中文 / 英文 / 阿拉伯数字；官方称相比 ICU "分词准确率、常驻内存占用上更有优势"；建表 `USING fts5(... tokenize='customtokenizer')`，短词模式 `tokenize='customtokenizer cut_mode short_words'`。
- 设计文档写的 "fts4/fts5，icu zh_CN" 形态成立；目标版本 ≥ 20 时两种分词器都在可用范围内，实际支持以 `isTokenizerSupported()` 为准。
- **架构提示**：分词器是设备侧 SQLite 在开库时注册的，桌面预构建的 FTS 索引无法直接搬到设备（桌面 SQLite 没有 `customtokenizer` / `icu`）。中文反查若要做，建议只覆盖核心子集、首次启动在设备端建 FTS（核心词 1.4–3.8 万条，预期秒级），全量 77 万条的 FTS 不做。
- 词目查询走普通 B-tree：`CREATE INDEX ... ON dict(word COLLATE NOCASE)`，`NOCASE` 是 SQLite 内置 collation，预置库可移植。

## 3. 入口层

### 3.1 划词扩展（已排除，复核成立）

`@ohos.selectionInput.SelectionExtensionAbility`（API 24，`@kit.BasicServicesKit`）：模块注释原文 "supported only on PCs/2-in-1 devices"，能力 `SystemCapability.SelectionInput.Selection`。

### 3.2 READ_PASTEBOARD（已排除，复核成立）

受限开放权限，system_basic / user_grant。可申请场景：PC/2in1 任意应用；其他设备仅限银行卡号、口令、文档编辑类、系统级输入法、使用开源框架的应用。其他场景官方给的方案就是粘贴控件。未取得权限证书而在配置文件中声明 → **应用安装失败**。

### 3.3 PasteButton（`notes/pastebutton.md`）

- 安全控件，API 10，无需任何权限声明；`onClick((event, result) => result === PasteButtonOnClickResult.SUCCESS)` 后读取剪贴板。
- 临时授权**持续到灭屏、应用切后台或应用退出时终止**；授权期间调用次数无限制（设计文档"必须点击后立即读取"偏保守）。
- 图标与文字只能从预置样式里选，字体 / 图标过小或与背景同色会导致授权失败。

### 3.4 分享接收（`notes/share-*.md`）

Share Kit 目标应用有**两种形态**，都靠 `module.json5` 的 `skills.actions: ["ohos.want.action.sendData"]` + `uris` 穷举 UTD：

| 形态 | 实现 | 版本 | 体验 |
|---|---|---|---|
| 应用内处理 | `UIAbility`，`onCreate` / `onNewWant` 取 want | API 12 起 | 打开应用全屏页面 |
| **分享详情页** | `ShareExtensionAbility`（`extensionAbilities[].type: "share"`，基于 UIExtension 界面嵌入） | API 10 起 | 应用出现在分享面板"分享方式区"，点击后**在面板内进入详情页**，可返回面板或关闭面板 |

```ts
// 分享详情页
import { ShareExtensionAbility, UIExtensionContentSession, Want } from '@kit.AbilityKit';
import { systemShare } from '@kit.ShareKit';   // @hms.collaboration.systemShare，API 11

export default class DictShareExt extends ShareExtensionAbility {
  onSessionCreate(want: Want, session: UIExtensionContentSession) {
    systemShare.getSharedData(want).then((data) => {
      const record: systemShare.SharedRecord = data.getRecords()[0];
      // 纯文本直接在 record.content（"Content of the link ... and text types is passed through this parameter"）
      session.loadContent('pages/ShareLookup');         // loadContentByName 自 API 18
    });
  }
}
// 退出：session.terminateSelfWithResult({ resultCode: systemShare.ShareAbilityResultCode.CLOSE })  // CLOSE=1 关闭分享面板；BACK=0 返回面板；ERROR=-1
// 识别是否被系统分享拉起（API 18）：launchParam.launchReasonMessage === 'ReasonMessage_SystemShare'
```

- 配置示例（官方）：`uris: [{ "scheme": "file", "utd": "general.text", "maxFileSupported": 1 }]`。划词分享的纯文本实际携带的是 `general.text` 还是更细的 `general.plainText`，需实测。
- 对本产品的意义：**这是唯一"零权限 + 不离开阅读器"的入口**，比设计文档假设的"打开应用释义页"更贴合"≤3 秒、看完即走"。

## 4. 闪控球（`notes/floatingBall-*.md`、`notes/restricted-permissions.md`）

模块 `@ohos.window.floatingBall`（`@kit.ArkUI`），API 20，`SystemCapability.Window.SessionManager`。

### 4.1 权限：与设计文档不符，必须修正

`ohos.permission.USE_FLOAT_BALL`（受限开放权限列表原文）：

- 权限级别 **system_basic**；授权方式 **系统授权（system_grant）**——不是 user_grant，没有运行时弹窗。
- 属于 **ACL 受限权限**：需在开发者中心 / AGC 提交材料申请（预计 3 个工作日反馈），Profile 中带该权限才能安装；上架时还要为每个受限权限填写说明并上传场景视频。
- 可申请场景（须符合）：题目搜索、账单记录、商品比价、抢单、**翻译**、金融类应用的实时盯盘。**"翻译"在列，词典可以此场景申请**；"接入后需在以上场景范围内使用，否则将会进行相关处罚与限制"。
- 申请条件：① 应用内需有开启闪控球功能的**独立开关，默认关闭，由用户主动开启**；② 球内呈现的内容及功能需与应用内实际功能匹配；③ 不可用于营销、广告、引导付费。
- 开发指导另有一条：未获权限证书却在配置文件中声明，会导致安装失败。调试阶段 DevEco Studio 自动签名会代为申请受限权限；`devecocli signature generate` 是否具备同样行为**未知**（命令无 ACL 参数）。

### 4.2 能力边界（与设计文档逐条对照）

- 设备：HarmonyOS 7.0.0 之前为 Phone、Tablet（非电脑模式）；7.0.0 起增加 PC/2in1。`isFloatingBallEnabled()` 探测。
- 仅前台可启动；启动后跨应用驻留；多任务界面（PAUSED）上不可见。
- 配额：每个应用 1 个球，全设备最多 2 个，超出时新球替换最早的球。
- 交互：单击 → `on('click')` 回调；长按 → 待删除态；拖动 → 自动避让状态栏 / 导航条 / 固定态软键盘（横屏不避让输入法），松手吸附最近侧边，拖到底部中部垃圾桶删除；位置记忆（旋转屏幕或重启后回到默认的右上位置）。
- 模板 `FloatingBallTemplate`：`STATIC`（图标+标题，创建后**不可更新**，错误码 1300028）、`NORMAL`（标题+内容）、`EMPHATIC`（图标+标题+内容）、`SIMPLE`（仅标题，可双行）。`updateFloatingBall` 不可换模板（1300027）。
- 规格：宽 70–98vp、高 40vp；双球上下合并高 76vp；标题与内容字体大小不可自定义。
- 文本上限：`title` 非空且 ≤ 64 字节，`content` ≤ 64 字节（UTF-8，即最多 21 个汉字），超出报 1300019；`icon` 像素总字节 ≤ 192KB（建议 128×128）。
- `restoreMainWindow(want)`：**仅点击球之后才能调用**；免点击自动恢复需要 `AUTO_RESTORE_MAIN_WINDOW`（受限权限，场景仅限司机 / 外卖 / 快递抢单）→ 词典无法把主窗口自动拉回。
- API 24：`setFloatingBallVisibilityInApp(bool)`，可让球在自家应用前台时隐藏。
- API 26 新增：`titleColor` / `contentColor`（必须同时提供 `backgroundColor`）；`textUpdateAnimationType`（`ANIMATION_NONE` / `ANIMATION_OPACITY` 淡入淡出）；`onDestroy` / `offDestroy` 回传停止原因（`APP_STOP`、`DUMPSTER_STOP`、`LONG_PRESS_SINGLE_STOP`、`LONG_PRESS_ALL_STOP`、`MAIN_WINDOW_DESTROY_STOP`、`SQUEEZE`、`FLOAT_VIEW_STOP`、`STOP_IN_SIDEBAR`）。
- 模拟器：官方称 DevEco Studio 6.0.1 Release 及以上的模拟器支持闪控球。

### 4.3 不成立的两点

1. **`menuTemplate` 不存在**。API 26 SDK 的 `@ohos.window.floatingBall.d.ts` 全文无任何菜单参数，官方开发指导的接口清单也没有。点击球只有 `click` 回调，应用侧能做的只有两件事：`updateFloatingBall`（换内容 / 颜色 / 图标）或 `restoreMainWindow`（拉回主窗口）。
2. **球回调里读不了剪贴板**。没有菜单，也没有 PasteButton 可以放进系统渲染的球；`READ_PASTEBOARD` 又拿不到。设计文档 §8.3"点球 → 菜单 → 查剪贴板"两个前提同时不成立。

另：`MAIN_WINDOW_DESTROY_STOP`——context 关联的主窗口被销毁，球随之停止。所以"挂到球上后 `terminateSelf` 自动回到阅读器"不可行，用户需要自己切回阅读器。

### 4.4 新发现：闪控窗 `floatView`（API 26，暂不可用）

`@ohos.window.floatView`（`notes/floatView-*.md`）：系统管理的小窗，应用可用 `setUIContext('pages/Xxx')` 加载**自绘 ArkUI 页面**；`floatView.bind()` 可与闪控球绑定——点球展开成窗、点最小化收成球（绑定后点球不再触发 click 回调）。对词典本是理想形态。

但 `ohos.permission.FLOAT_VIEW` 同为受限开放权限（system_basic / user_grant），"目前仅对直播类应用的游戏直播和金融类应用的实时盯盘场景开放"。闪控窗开发指导只写了"user_grant、向用户申请授权"，漏了 ACL 要求——**以受限开放权限列表为准**。词典上架不可用，不纳入路线，保持关注场景开放。

## 5. 桌面卡片 Form Kit（`notes/form-*.md`）

- ArkTS 卡片分动态、静态、互动三类；互动卡片 API 20 起提供破框动效，官方要求"卡片自身业务不能强依赖互动卡片动效能力"。
- 事件只有 `router`（跳应用页面）、`message`（唤起 `FormExtensionAbility.onFormEvent` 后 `formProvider.updateForm`）、`call`（拉应用到后台），且只能在卡片控件的点击事件里调用。
- **卡片 UI 不能直接访问数据库**：卡片页面代码运行在独立渲染进程里，只能用带"卡片能力"标记的 API；数据只能由 `FormExtensionAbility` / 应用查库后经 `updateForm` 推送，卡片侧用 `LocalStorageProp` 接收。设计文档"卡片与 App 共用同一 SQLite"应改为"同一数据源、经 `updateForm` 推送"。
- **输入框不可用**：`text_input.d.ts`、`search.d.ts` 无 `@form` 标记。可用组件含 button、image、list、stack、text、canvas、progress、toggle、slider、rating、checkbox、radio、swiper、qrcode 等——"认识 / 不认识"这类轻交互可在卡片内完成。
- 刷新约束：
  - 定时刷新 `updateDuration`（单位 30 分钟）、定点刷新 `scheduledUpdateTime`、多定点 `multiScheduledUpdateTime`（API 18，最多 24 个时间点）；`updateDuration` 优先级高于 `scheduledUpdateTime`，想用定点须把定时配成 0。
  - **定时刷新每张卡片每天最多 50 次，0 点重置**；`setFormNextRefreshTime` 最短 5 分钟；首次定时刷新最多有 30 分钟偏差。
  - **卡片不可见时只记录刷新动作与数据，待可见时统一刷新**（定点刷新同理）。
  - 刷新数据总大小 ≤ 10MB、图片 ≤ 20 张（API 20 起）。
- 对"每日一词"的影响：定点刷新每天 1 次即可，远在配额内；"点卡片换词"走 `message` 事件。

## 6. 发音（`notes/textToSpeech.md`、`notes/speechRecognizer.md`）

`textToSpeech`（`@kit.CoreSpeechKit`，`@hms.ai.textToSpeech`）：

- 语种：中文、英文。音色：聆小珊女声（`person: 13`，内置）、凌飞哲男声（21，需下载）、**英语（美国）劳拉女声（8，需下载）**。没有英音。
- `online`：**0 在线模式"not supported currently"，仅 1 离线模式可用**——设计文档"在线 / 离线双模式"不成立。
- `SpeakListener.onData?: OnDataCallback`（API 11；19 起类型为 `(requestId, audio: ArrayBuffer, response: SynthesisResponse) => void`）返回 PCM 16kHz / 16bit 音频流，IPC 可能乱序需按 `sequence` 排序。**但默认 `playType: 1` 是"合成与播报、不返回音频流"；要拿流必须 `extraParams['playType'] = 0`（仅合成不播报），自己接管播放。**
- `SpeakParams.extraParams`：`speed` [0.5–2]、`volume` [0–2]、`pitch` [0.5–2]、`languageContext`（zh-CN / en-US）、`audioType` 仅 `pcm`、`soundChannel`（默认 3 语音助手通道）、`queueMode`（0 排队 / 1 抢占）。
- 语音包：`listVoices()`（API 19）返回 `status`（`GA` 可下载 / `INSTALLED` / `EOM` 不可用）；`downloadVoice()`（API 19）调起系统下载弹窗。**包体积文档未载**，需实测。
- 全设备所有应用合计最多 3 个引擎实例。
- `speechRecognizer`："目前本服务支持的语种为中文，支持的模型为离线"——ASR 仅中文普通话成立。

## 7. 数据源

### 7.1 ECDICT（`notes/ecdict-probe/`）

- **许可证**：仓库根目录 `LICENSE` 为 MIT License（Copyright (c) 2025 Linwei）。README 无任何数据许可声明；数据来源混合（EDictAZ.txt、考试词表、爬取音标、`cdict-1.0-1.rpm`、NodeBox / WordNet、《屌丝字典》、BNC 词频）。结论：低风险、非零风险；MIT 要求保留版权声明，应用内"关于 / 数据来源"页应署名。
- **版本**：README 原文"外面默认的 ecdict.csv 算是一个基础版本（76 万词条）"，完整库在 `stardict.7z`（约 49MB 压缩包，词条数未核）。
- **实测（基础版，2026-12-05 拉取，`measure.py` / `ballstat2.py`）**：

| 项 | 数值 |
|---|---|
| `ecdict.csv` | 63.0 MB，770,611 条 |
| SQLite（11 列 + NOCASE 索引）全量 | **81.9 MB** |
| SQLite 精简版（柯林斯≥1 或 牛津 或 考试标签 或 词频前 3 万） | **8.0 MB**，38,243 条 |
| 核心（柯林斯≥1 或 牛津） | 13,993 条 |
| 本机查询耗时（量级参考） | 精确 0.02ms、前缀 0.01ms |

| 字段 | 实测分布 |
|---|---|
| `collins` | 0 星 756,978；★ 7,540；★★ 3,036；★★★ 1,418；★★★★ 1,009；★★★★★ 630 |
| `oxford` | 1 共 3,461 条 |
| `tag` | gre 7,504 / toefl 6,974 / cet6 5,407 / ielts 5,040 / ky 4,801 / cet4 3,849 / gk 3,677 / zk 1,603 |
| `frq` / `bnc` | 有值 42,231 条（1–47,062）/ 45,443 条（1–50,000） |
| 音标 | 全量 28.3%，核心词 93.6% |
| 英文释义 `definition` | 全量 20.9% |
| 词形变化 `exchange` | 全量 12.5%，核心词 73.3% |

- **数据坑**：
  1. 释义换行存的是**字面量 `\n`（反斜杠 + n 两个字符）**，回车同理 `\r`，入库前须反转义。
  2. 中文释义首行格式是"词性. 同义词1, 同义词2, …"，一行一个词性组；半角逗号分隔同义词，分号仅约 3%（核心词：含半角逗号 77.5%，含分号合计 3.1%）。
  3. 音标含非标准字符（如 `ә`）与偶发前导逗号，渲染前需清洗。
- **闪控球"一词一义"可行性**（球 `content` 上限 64 字节）：核心词首行去词性前缀后，整行 ≤ 64B 占 **96.6%**（中位 23B、P90 47B、P99 87B）；放不下时取前 1 个同义词可覆盖 99.7%。
- **蒸馏规则应改写为**：取首行 → 去词性前缀 → 整行 ≤ 64B 直接用；超长则按逗号截断到放得下的最后一个同义词。设计文档"截取首个分号前的释义"对约 97% 的词条不生效。

### 7.2 其他数据源

| 数据源 | 核对结果 |
|---|---|
| CC-CEDICT | ✅ "Creative Commons Attribution-ShareAlike 4.0 International License"；125,521 条；最新发布 2026-12-04；格式 `繁体 简体 [pin1 yin1] /gloss; gloss/` |
| Kaikki / Wiktextract | ✅ "made available under the same licenses as Wiktionary - both CC-BY-SA and GFDL"；音频许可页面未说明，需逐文件看 Commons（设计文档"音频多为 CC0"未证实） |
| CFDICT | ⚠️ 无官方仓库（原站 chine-nouvelle.com / chine.in）；多个下游项目标注 CC BY-SA **3.0**，原始来源未核实；"约 2.5MB"未核实 |

## 8. 待运行时验证清单（需模拟器 / 真机）

> 2026-12-05 更新：产品范围已收敛为 MVP（只做 App 内查词与分享详情页，见 `Lexio_MVP开发任务手册.md`）。下表第 2–6、8、9 项随范围作废（不做闪控球、卡片、TTS、PasteButton；中文反查改用预构建倒排表，不再依赖分词器）；仍有效的第 1、7、10 项改由手册"阶段 A"的探针承接。以下为原始清单，留作背景。

按对产品决策的影响排序：

1. **分享详情页的实际形态**：划词分享进入 `ShareExtensionAbility` 后的视觉呈现（半模态 / 全屏、可用高度）、返回与关闭面板的手感；系统分享纯文本时携带的 UTD。
2. **PasteButton 能否放进分享详情页**（UIExtension 嵌入页内安全控件是否正常授权）。
3. **分享详情页内能否启动闪控球**（前台判定、context 是否带主窗口）——决定"查完顺手钉到球上"是否成立。
4. **闪控球可用性**：`isFloatingBallEnabled()` 在 Phone_700 模拟器与 nova 16 的返回值。
5. **CLT 调试签名能否携带 `USE_FLOAT_BALL`**：`devecocli signature generate --type debug` 后声明该权限能否安装；不能则需先走 AGC 申请。
6. **分词器**：`isTokenizerSupported(ICU_TOKENIZER / CUSTOM_TOKENIZER)` 真机结果；核心子集 FTS 建表与查询耗时。
7. **预置库**：82MB SQLite 随 HAP 打包后的包体增量、首次启动拷贝耗时、`relationalStore` 打开与查询耗时。
8. **TTS**：英文音色包下载体积；单词级发音质量；`playType: 0` 取流到自播放的延迟。
9. **卡片**：定点刷新在灭屏 / 省电模式下的实际触发表现。
10. **HAP 包体积上限**：离线文档未检索到明确数字。

## 9. 文档 ID 与来源

- 闪控球：`harmonyos-references/.../窗口管理/ohos_window_floatingBall_闪控球窗口/js-apis-floatingball`、`guides/.../窗口管理/窗口类型/闪控球开发指导/floatingball-guide`
- 闪控窗：`harmonyos-references/.../窗口管理/ohos_window_floatView_闪控窗/js-apis-floatview`、`guides/.../窗口管理/窗口类型/闪控窗开发指导/float-view-guide`
- 最佳实践：`best-practices/.../全链路盯盘开发实践/bpta-always-on-market-watch`
- 权限：`guides/.../应用权限管控/应用权限列表/受限开放权限/restricted-permissions`、`guides/.../申请应用权限/申请受限权限/declare-permissions-in-acl`
- 分享：`guides/.../Share_Kit_分享服务/系统分享/目标应用处理分享内容/分享详情页处理分享内容/share-sec-panel`（及同目录 `应用内处理分享内容`、`分享详情页关闭分享面板`、`判断应用是否被系统分享拉起`、`目标应用设计规范`）
- 粘贴控件：`guides/.../使用安全控件/使用粘贴控件/pastebutton`
- 数据：`harmonyos-references/.../ohos_data_relationalStore_关系型数据库/{Interfaces_其他/arkts-apis-data-relationalstore-i, Enums/arkts-apis-data-relationalstore-e, Functions/arkts-apis-data-relationalstore-f}`
- 卡片：`guides/.../Form_Kit_卡片开发服务/ArkTS卡片开发_推荐/` 下 `ArkTS卡片概述/arkts-form-overview`、`ArkTS卡片提供方开发指导/ArkTS卡片页面刷新/ArkTS卡片被动刷新/arkts-ui-widget-passive-refresh`、`配置ArkTS卡片的配置文件/arkts-ui-widget-configuration`、`管理ArkTS卡片生命周期/arkts-ui-widget-lifecycle`
- 语音：`harmonyos-references/.../Core_Speech_Kit_基础语音服务/ArkTS_API/{textToSpeech_文本转语音/hms-ai-texttospeech, speechRecognizer_语音识别/hms-ai-speechrecognizer}`
- SDK d.ts：`openharmony/ets/api/@ohos.window.floatingBall.d.ts`、`@ohos.window.floatView.d.ts`、`@ohos.data.relationalStore.d.ts`、`@ohos.app.ability.ShareExtensionAbility.d.ts`、`@ohos.selectionInput.SelectionExtensionAbility.d.ts`、`openharmony/ets/component/paste_button.d.ts`、`hms/ets/api/@hms.collaboration.systemShare.d.ts`、`hms/ets/api/@hms.ai.textToSpeech.d.ts`
- 网络：`github.com/skywind3000/ECDICT`（README / LICENSE / 文件大小经 GitHub API 核对）、`mdbg.net/chinese/dictionary?page=cc-cedict`、`kaikki.org/dictionary/`

## 10. 开发期新发现（2026-12-05 起，随开发持续增补）

> 只记**在设备上或工具链上坐实**的事实；每条注明证据所在。与上面各节的文档结论冲突时，以本节为准。

### 10.1 数据层

| 事实 | 证据 |
|---|---|
| 设备端（Phone_700 模拟器，HarmonyOS 7.0.0）SQLite 为 **3.44.4**，桌面为 3.54.0；`WITHOUT ROWID` + `COLLATE NOCASE` 主键库可正常只读打开，Q1–Q5 全走主键（p95 ≤ 6 ms，x86） | `VALIDATION.md` A1、`notes/evidence/A1-自检页-基准与只读写入.png` |
| 实际落盘目录：应用内路径 `/data/storage/el2/database/entry/rdb/`；shell 侧对应 `/data/app/el2/100/database/<bundleName>/entry/rdb/`，**shell 用户可读不可写**（想造"损坏文件"场景只能在 App 内用 `fs` 做） | `notes/evidence/A1-主控独立复测.txt` 注记 4 |
| 只读打开后目录里只有 `ecdict.db`，没有常驻的 `-wal` / `-shm` | 同上（目录清单） |
| `StoreConfig{ isReadOnly: true }` 下执行 UPDATE → `BusinessError code=801`，message `Capability not support.`（与文档一致） | `A1-自检页-基准与只读写入.png` |
| `PRAGMA user_version` 可直接 `querySql`，无需表函数回退 | 代码 `store/DictDb.ets`（`readUserVersion`） |
| 按 `RawFileDescriptor.offset/length` 循环读 HAP fd 落盘得到的文件与 rawfile **逐字节一致**（设备端 `sha256sum` 相同）；84.6 MB 落盘 48–193 ms（TaskPool，4 MB 缓冲） | `A1-主控独立复测.txt` |
| 落盘中途被杀会留下半成品 `ecdict.db.<pid>.tmp`，下次启动清理后重新落盘，结果正确 | 同上（0.2 s 强杀一轮） |

### 10.2 ArkTS / d.ts 与文档的差异（以 d.ts 为准）

- `@ohos.file.fs` **没有 `existsSync`**（文档示例里常见）：判存在用 `fs.accessSync(path)`，返回 boolean。
- `@Concurrent` 函数体内**不能引用模块级 `const`**（编译报错）：缓冲大小之类的常量要在函数内声明。
- `relationalStore.getRdbStore` 不支持多线程并发调用（d.ts 注明）：全工程只让 `store/DictDb` 持有 `RdbStore`。
- 系统资源名不能凭印象写：`comp_background_neutral`、`sub_background_emphasize`、`comp_scene_tabbar_inactive`、`emphasis_border`、`mask`、`critical` 均不存在。用前先跑 `node tools/check_sys_resource.js <color|float|symbol|string|media> [名字...]`。

### 10.3 工具链（Linux CLT 26.0.0.865 + devecocli 1.3.x）

- `devecocli check lint` 封装层恒报 "Files checked: 0"（传目录或单文件都一样）；静态检查直接调 `codelinter entry/src/main/ets`，以它与 `hvigorw` 编译报错为准。
- **`hdc hilog -r` 会挂住不返回**：清日志用 `hdc shell hilog -r`，导出用 `hdc shell hilog -x`（非阻塞）；每条 hdc 命令都建议 `timeout 25` 包住。应用日志只保留约一分钟，要边操作边落盘。
- 模拟器截图/自动化：`hdc shell uitest screenCap -p <path>` + `hdc file recv`；`uitest uiInput click / keyEvent / swipe`、`uitest dumpLayout -p` 可用。Phone_700 屏幕为 1320×2232 px，系统语言英文。
- 冷启动：`aa start -W` 的 TotalTime 可用（debug 包；release 包不支持 `-W`）。本项目 debug 包在 x86 模拟器上 TotalTime 83–141 ms，只作回归对比。
- **调试签名需要本人登录**：`devecocli signature generate --type debug` 的前置是 `devecocli auth login`，保存的 `token.dek` 会失效，登录要在浏览器里用华为开发者账号授权，Agent 无法代做；未登录期间只能出 unsigned 包（仅模拟器可装）。
- 分层应用图标：`AppScope` 与 `entry` 的 `media/` 各放 `background.png` / `foreground.png` / `layered_image.json`，桌面显示时系统自动套圆角遮罩（实测 1024×1024 的 PNG 正常，见 `notes/evidence/图标-桌面显示.png`）。
- **`hdc install -r`（覆盖安装）可能不真正生效（2026-12-13 模拟器实测）**：症状三连——旧进程继续跑**旧代码**（改动"不生效"的假象）、`onCreate` 距进程 fork 拖 33–59 s、`aa start --ps` 传入的调试参数**全部丢失**（`want.parameters` 里没有对应键）；连带 `snapshot_display` 一直回同一旧帧。解法：`hdc uninstall <bundle>` 后干净 `hdc install`。诊断手段：`EntryAbility.onCreate` 顶部无条件打 `want_params=<JSON>`（2026-12-13 加入，跑在所有 DEBUG 门禁之前），日志里没有它 = 参数没到 / 跑的不是新包。

### 10.4 查询层（阶段 C 设备实测，2026-12-05）

- `util.TextEncoder` 的 `encode` 自 API 9 起废弃（编译警告），用 `encodeInto` 替代，签名相同返回 `Uint8Array`；`util.Base64Helper.encodeToStringSync` 输出**标准带 padding** 的 base64，与 `tools/compare_dump.py` 的 `b64decode(s + "===")` 写法兼容（对不带 padding 的输出同样兼容）。证据：223 条对照用例 JSON→UTF-8→base64→1800 字符分块全部还原比对一致（`notes/evidence/C-设备对照-hilog.txt`）。
- hilog 单条日志实测可承载约 1.9 KB payload（`repo_dump_chunk` 1800 字符块无截断）；但环形缓冲总量有限，**一次输出 223 条对照用例会挤掉早期行**，须分批（清空 → 输出 → 导出，本项目每批 15 条 / 约 60–90 KB 实测完整）。
- 查询性能（Phone_700 x86 模拟器，debug 包，毫秒）：SQL 级 Q1/Q3/Q4/Q5 全部 p95 ≤ 1 ms，Q2（2 字符前缀）p95 = 6 ms；Repository 端到端 lookup p95 = 1 ms、searchHome p95 = 3 ms、2000 字符分享文本解析 p95 = 120 ms。详见 `notes/evidence/C-设备验证记录.txt`。
- 库文件头被覆写后 SQLite **打开不报错**，`PRAGMA user_version` 读到 -1、`meta` 表查询返回空——版本校验是发现坏文件的最后一道网，`DictDb` 的"校验失败即自愈重拷"路径因此必要（实测 76 ms 完成重拷恢复，`C-设备验证记录.txt` §7）。

### 10.5 详情页 UI（阶段 D T4b 设备实测，2026-12-05）

- **ForEach 的 key 生成器若只按内容生成，相同内容片段会被去重**：英文释义逐词切 Span 后所有空格片段 key 相同，除第一个外全部消失（实测句内空格丢失）。key 必须拼入索引（`` `${idx}_${t.text}` ``）。改回普通空格后断行也恢复在空格处；不要用 `\u00A0`（NBSP 不可断行，会把折行逼到词中间）。
- **bindSheet / bindMenu 的 CustomBuilder 参数必须用 `this.builderFn()` 调用形式传入**；用箭头函数 `() => { this.builderFn() }` 包装时编译通过但弹层不显示（本机实测，"关于"半模态因此排查过弯路）。
- **bindMenu(isShow) 状态驱动在本机不生效**：0 尺寸锚点 / 1×1 Stack / `!!` 双向绑定均不弹（isShow 置 true 无反应）。详情页 ⋯ 菜单的替代方案：HdsNavigation `menu.value` 传全部项 + `maxCount: 1`，HDS 自动生成溢出图标与原生下拉菜单（带分隔线、贴按钮右下），稳定可用。
- `sys.symbol.more` 在 API 26 模拟器的真实字形是"三方块+菱形"（非 ⋯）；圆圈 ⋯ 是 `sys.symbol.ellipsis_circle`。HDS 渲染忠实于字形。
- **ArkTS SDK 26 无 `adjustsFontSizeToFit`**：Text 自适应缩字用 `minFontSize` + `maxFontSize` + `maxLines`（默认 `TextHeightAdaptivePolicy.MAX_LINES_FIRST`）即生效，超长词目两行内从 30 缩到 22。
- **Scroll 内容短于视口时垂直居中**（固有行为）：子组件加 `.constraintSize({ minHeight: '100%' })` 顶格修复（超长词详情页 hero 因此漂到屏幕中部过）。
- `Flex` 无 `alignItems` 属性，要放构造 options：`Flex({ wrap: FlexWrap.Wrap, alignItems: ItemAlign.Center, space: { main: LengthMetrics.vp(6), cross: LengthMetrics.vp(6) } })`；`space` 需要 `LengthMetrics`（`@kit.ArkUI`）。
- `bundleManager.getBundleInfoForSelf` 的 flag 要带 `BundleFlag` 前缀：`bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT`，取 `bundleInfo.versionName`。
- `@Builder` 方法调用后不能直接链式 `.margin()` 等属性（编译报错）：需要外面包一层容器再设属性。
- HdsNavDestination 自定义页要 `export struct`，经 `navDestination builder` 注册（builder 第二参数是路由参数 `param as string`）；NavDestination 子页不能加 `@Entry`。
- `aboutToAppear` 里 `pushPathByName` 压栈可用（调试入口 `--ps detailWord` 实测直达详情），无需等 onAppear。
- 详情页上滑像素实测（Phone_700，浅色）：标题栏磨砂层出现（247–253）、y=284 全宽 1px 分割线（196–202），与首页（198–202 / 236–241）同机制。
- **主控补充（release 包实测，2026-12-05 06:17）——HDS 标题栏菜单的四条约束**：a) 菜单项没有 `icon` 时不绘制任何内容（`label` 只进溢出菜单与无障碍描述）；b) `value.length <= maxCount` 时各项直接显示为图标按钮、点击直接执行 `action`，所以只有 1 项的菜单**不会**出现"更多"溢出图标；c) `value.length > maxCount` 时 HDS 把**全部**项（不是前 `maxCount` 个）收进自动生成的"更多"溢出菜单；d) `maxCount: 0` 会让整个菜单消失。结论：单菜单项必须自带图标直显。本项目「关于」项用 `sys.symbol.info_circle` + `maxCount: 1`。
- **只在 debug 包上验证会漏掉 release 才暴露的问题**：`BuildProfile.DEBUG` 守卫的调试入口、菜单项在 release 包里都不存在。涉及 `DEBUG` 分支的 UI 要另出一次 release 包验证：`hvigorw assembleHap --mode module -p product=default -p buildMode=release`（产物同名 `entry-default-unsigned.hap`，会覆盖 debug 产物，验证后记得重建 debug；release 包不认 `--ps` 调试参数，只能手工操作）。
- **自定义组件 `build()` 为空（`if` 条件不成立）时节点仍然存在**，外面链式设置的 `.margin()` 照常占位。需要"不渲染就不占位"时把边距写进条件里（如 `.margin({ top: has ? 8 : 0 })`），或把 `if` 提到调用处。
- **`string.json` 的长文本不要照抄带硬换行的文件**（如 LICENSE）：`Text` 会把 `\n` 当换行渲染，每行再按宽度折一次就出现碎行。按空行分段、段内合并成一行，段间留 `\n\n`。

### 10.6 分享详情页（阶段 E T5 设备实测，2026-12-05）

| 事实 | 证据 |
|---|---|
| **空文本分享在宿主侧就被 ShareKit 拒绝**：`SharedData({utd: general.text, content: ''})` → `controller.show()` 抛 `code=1003702002 message=IPC data is oversized.`，分享面板不弹出。S11「空内容」场景在系统层就到不了嵌入页；页面侧空文本 → EMPTY 的兜底仍要写（异常宿主可能给空 content） | `E-分享真实-空文本-ShareKit拒绝.png`、`E-分享页-hilog.txt` log-chain-empty 段 |
| 分享面板「All sharing methods」二级页**支持固定条目**：右上角第 1 颗按钮 = `Edit pinned items`（另一颗是关闭 ×）；编辑页 `Tap to pin` 区点应用图标即移入 `Drag to sort pinned items`，点 ✓ 保存。固定后 LiteDict 出现在二级页 Pinned 分区首位（可拖拽排序）；**面板首屏方式区仍只渲染 Huawei Share / All 两个固定项，三方固定条目不出现**。长按条目无菜单（实测直接进入嵌入页） | `E-分享-Pinned-编辑页.png`、`E-分享-Pinned-二级页.png`、`E-分享-Pinned-面板首屏.png`、`E-分享-Pinned-长按.png` |
| `uitest dumpLayout` **抓不到 UIExtension 嵌入页（:share 进程的 sheet）的节点**：嵌入页打开期间 dump 只含宿主窗口；但能抓到系统分享面板本体（Pinned / All sharing methods 的节点都在）。嵌入页布局数值要在同代码的预览页（主进程直loadContent）上量，真实嵌入页用截图核对 | T5 过程记录（embed1.json 只有宿主节点、pinned1.json 含面板节点） |
| `uitest uiInput longClick x y` 在本机可用（非报错）；对分享面板条目长按 = 直接拉起目标应用嵌入页，无上下文菜单 | `E-分享-Pinned-长按.png` |
| `hdc shell "aa start … --ps shareText '<3374 字符>'"` 长参数**完整传递无截断**（hilog `shareText=` 打印全文可核）；3374 字符分享文本 resolve 全程 233 ms（含 db_ready 11 ms），无卡顿 | `E-分享页-hilog.txt` log-longtext 段 |
| `bm clean -n <bundle> -d` 清数据后预览冷启，词库 copy 仅 49 ms（`db_provision_ms=49 mode=copy`），「词库准备中」可见窗口 < 200 ms，截图往返 > 1 s **无法实拍该态**；该态与 LOADING 共用同一 @Builder，仅文本不同 | T5 过程记录（log-prep 段） |
| `一般文本` utd 判定链接的实操口径：`record.utd` 含 `hyperlink` / `html` / `url`（不分大小写）即按链接处理；文本以 `http(s)://` 开头由 `DictRepository.isLinkText` 兜底。宿主页分享的链接是 `general.text` + URL 文本，靠兜底判 UNSUPPORTED | `E-分享真实-UNSUPPORTED-链接.png`（share_state state=UNSUPPORTED） |

### 10.7 性能与验收（阶段 F T6 设备实测，2026-12-05）

| 事实 | 证据 |
|---|---|
| **`aa start` 的 `-W` 必须放参数最后，且与 `--ps` 互斥**：`-W` 在前会把后面的 `--ps k v` 整段吞掉（只输出 WaitTime 不输出 TotalTime）；`--ps k v` 后再跟 `-W` 直接打印 aa 帮助文本。要 TotalTime 就不带 `--ps`，要 `--ps` 就不带 `-W` | `notes/evidence/F-aa参数坑.txt`、`F-S14-冷启动TotalTime.txt` |
| `--ps` 的值经设备侧 shell 二次解析，**值含撇号（don't）必须整条命令在设备侧用双引号包住**（`hdc shell "aa start … --ps homeInput \"don't\""`），否则引号不配对整条失败，应用不起 | `F-V14-查询自检-确认框.png` 同轮复现与修复 |
| **`Search` 组件 `value` 程序化更新会触发 `onChange`**（ArkUI 实测行为）：模拟逐字输入时直接改状态会与自建防抖链互相 `clearTimeout`，必须共用同一条输入管线（onInputChanged） | `pages/Index.ets` autoType 实现注释 + `F-autotype统计.txt` |
| **`ApplicationContext.setFontSizeScale(n)` 可用且立即生效**（API 13+，主线程调用）：`Configuration` 运行时**没有** `fontSizeMaxScale` 字段（那是 app.json5 模块配置，文档默认 3.2），"最大字号"只能取文档默认值 3.2 传入；`--ps fontScale max` 冷启即全应用放大（含 HDS 标题栏 Search） | `notes/evidence/F-fontScale-max-生效.png`、`F-V15-首页-最大字号-浅.png` |
| **`uitest dumpLayout` 不导出 `accessibilityText` 内容**：attributes 只有 `accessibilityId` / `description`（应用节点 description 为空），无障碍文本只能代码走查 + 截图核证；无障碍控件清单见 VALIDATION S17 | `F-a11y-home-dumpLayout.json`、`F-a11y-detail-dumpLayout.json` |
| **SP_daemon 在 x86 模拟器上 FPS / 卡顿字段不可用**：`-N 20 -c -g -f -r` 能跑完且 CPU/内存字段有值，但 `fps=0` / `fpsJitters=NA`（输入与列表滚动两轮均是），"无 >100ms 卡顿"在该模拟器上无法用此工具证明 | `F-spdaemon-autotype.txt`、`F-spdaemon-scroll.txt` |
| **autoDetail 200 次详情压栈/弹栈后 ArkTS heap 显著增长且不回落**：同进程 PSS 由冷启 ~48 MB 涨到平台期 ~148.7 MB（+100 MB，ark ts heap +74 MB / native heap +18 MB / .ttf 字形缓存 +7 MB），循环结束后 50 s 内到平台并 100 s 稳定；`detail_ready_ms` 全程 p50=8 / p95=12 ms。非无限泄漏（有平台），但超 S16 "前后差 ≤ 20 MB" 预算，待查保留源（疑似 ArkUI 页面转场缓存 / VM 高水位） | `F-pss-t6-early/-after/-settled.txt`、`F-autodetail-hilog.txt` |
| `AlertDialog` 的 `defaultFocus: true`（次按钮「取消」）在 API 26 模拟器渲染出可见焦点框，取消即默认；`UIContext.showAlertDialog` 正常可用 | `F-V14-查询自检-确认框.png`、`F-V14-查询层自检-确认框.png` | |

### 10.8 真机（nova 16，EMA-AL10 / HarmonyOS 7.0.0.111 / API 26）实测（2026-12-05）

| 发现 | 说明 / 证据 |
|---|---|
| **`aa start -W` 必须放参数最后（真机严格校验）**：置于 `-a/-b` 之前报 `10103101 Failed to find a matching application for implicit launch`，且系统残留弹窗「暂无可用打开方式」（点掉即可，应用本身正常）；放最后则正常输出 TotalTime/WaitTime。模拟器上无此严格性 | `R-S14-真机-冷启动与内存.txt` |
| **真机分享面板首屏方式区渲染三方条目**：`uitest dumpLayout` 能抓到面板本体（系统进程）里的 `Button 'LiteDict, 查词典'`，首屏直接点进嵌入页——与模拟器（首屏仅 Huawei Share + All，见 10.6）是系统版本行为差异，「划词 → 分享 → 释义 ≤3 步」在 nova 16 上达成 | `R-分享-面板首屏-三方入口-深.png`、`rpanel.json` |

### 10.9 真机二次装机（nova 16，OTA 后 7.0.0.130，2026-12-13）

- **系统已 OTA**：7.0.0.111 → 7.0.0.130；当前帧缓冲 **1152×2520**（原生 1280×2800 的 90%，智能分辨率档），`uitest dumpLayout` / `snapshot_display` 均按 1152×2520 口径，像素级测量勿再用 1280×2800。
- **自动化无法唤醒/解锁屏幕（.130 新行为）**：锁屏状态下 `aa start` 报 10106102 "The device screen is locked…cannot be unlocked automatically"（开发者模式限制）；`power-shell wakeup`、模拟电源键（`uinput -K -d 26 -u 26`）、`uitest uiInput click` 轻点均不能可靠点亮屏幕（轻点偶有响应但快照仍近全黑）。**装机测试前人工点亮并解锁一次**即可，之后 `aa start` / 截图正常。此前 12-05 在 .111 上 `uinput -T` 上滑可直接解锁（偏离 22c），升级后该路子不再可靠。
- `stay-awake.sh`（power-shell timeout 覆盖灭屏时间）在 .130 仍有效（Override screen off time to 7200000）。
| **真机 S16 内存达标（模拟器暴涨不复现）**：autoDetail 200 后 PSS idle 40.4 MB → 平台期 56.0 MB（差 +15.6 MB ≤20 MB），确认模拟器 +46~+100 MB 为 x86 环境的 ArkTS 堆高水位行为，非应用缺陷 | `R-S14-真机-冷启动与内存.txt` |
| **SP_daemon 真机 fps 计数窗口受限**：`-N 20 -c -g -f -r` 全字段可出（CPU/内存/能耗正常），但 20 个采样窗口仅 1 个报 `fps=25`（其余 0）——fps 统计依赖采样窗口与渲染活动重合；**卡顿判定用 `fpsJitters`**（24 样本全 ≤11.1 ms，无 >100 ms 卡顿） | `R-S14-真机-SPdaemon-fps.txt` |
| **`uinput -T` 左缘滑可触发真机系统边缘返回**（模拟器无法合成，见 A3/偏离 8）：详情页 → 回首页列表，应用内导航正确；冷启直达单页栈时返回=退出应用，与返回键一致 | `R-边缘返回-详情回首页-深.png` |
| 真机 hidumper 内存命令为 `hidumper --mem <pid>`（`-s MemoryCreator` / `-s ability` 均报 invalid arg）；设备端 toybox **无 awk**，日志统计拉回宿主机处理 | 主控实测 |
| 真机无锁屏密码时，`uinput -T` 上滑（y 2400→800）可直接进桌面，自动化无需人工解锁 | 主控实测 |
| **@Builder 按值传参（string 与对象同罪）是快照引用，状态换新值/新对象不刷新 builder 内 UI**：`notFoundState(text)` 的提示停在旧词、`enItems(this.result)` 的列表停在第一次搜索结果（对照实验：清空后逐键 d→dk→dkk，列表只显示 d 的结果，日志 query= 全对）；`null → 对象` 会重建节点，掩盖"对象 → 对象不刷新"。修法：无参 builder 直接读 `this.result`（闭包内 narrowing 失效需 `this.result!`）；ForEach 键加 idx 防同键行复用不更新 | `v14-真键*.jpeg`、VALIDATION v1.4 |
| **真机 IME 是组合输入，`Search.value` 绑 onChange 回写状态会打断组合**：单向绑定吞后续 onChange；`!!` 双向绑定最严重——逐键只进首字符（打 "word" 只剩 "w"）。**`uitest inputText` 注入绕过 IME 组合，测不出此坑**，必须真机真键验证。终版：value 只挂 `boxText`（仅程序化填词写），打字只走 onChange | `v14-拼音组合上屏中文搜索.jpeg`、VALIDATION v1.4 |

### 10.10 关于半模态抽出 + 首页字标入口（v1.6，2026-12-13，模拟器实测）

- **`bindSheet` 半模态在 router 页面跳转时会被系统收起**：从半模态内的入口 `pushUrl` 进新页再返回，原页面上的半模态已关闭、`onDisappear` 已触发（改动前后两包对照实测一致，非本次引入）。半模态里的状态要跨"关闭 / 重开"保留，不能只放内容组件的 `@Local`——内容随半模态关闭而销毁重建；Lexio 的做法是模块级变量 `devToolsExpanded` 作 `@Local` 初值并在切换时回写（仅 DEBUG 路径）。
- **`bindSheet` 参数可抽成导出函数给多个入口共用**：返回类型直接写 ArkUI 全局声明的 `SheetOptions`（无需 import），`systemMaterial` 等对象在函数内构造即可；内容换成 `@ComponentV2` 后宿主页照旧用 `@Local` + `!!` 双向绑定管可见性（写法见 `view/AboutSheet.ets` 头注释）。
- **文字标签扩大热区**：透明 `Button(ButtonType.Normal)`（`backgroundColor` 透明、`borderRadius(0)`、`padding` 撑到 48vp 高）包住 `Text`，外包全宽 `Row` + `justifyContent(FlexAlign.Center)` 居中、外层不可点——字标两侧空白不触发（`uitest click` 实测），字面位置与原 `Text.position({ y })` 写法逐像素一致（上内边距的 9 从 y 里扣回：行高 30 + 上 9 → y = heroY − 63）。
- **`dumpLayout` 只导出屏幕内节点**：半模态内容滚出可视区的部分（底部的版本号、追加其后的面板）不出现在布局树里，自动化要先 `uiInput swipe` 滚到目标再取坐标；连点类操作用单条设备端 shell 循环（`for i in 1 … 7; do uitest uiInput click x y; done`）保证间隔小于判定窗口。

### 10.11 "关于"页外链跳转、剪贴板写入与双档半模态（v1.7，2026-12-14，模拟器实测）

- **零权限拉起系统浏览器**：`UIAbilityContext.openLink(url, { appLinkingOnly: false })` 不需要声明任何网络或跳转权限（`module.json5` 维持无 `requestPermissions`），API 12+ 官方推荐方式；模拟器实测可直接拉起内置 Browser 打开 `https://github.com/GowayLee/lexio` 并触发应用退后台（`EntryAbility onBackground`）。异常 `.catch` 时降级为 `pasteboard.getSystemPasteboard().setData(pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, url))`（写入剪贴板同样免权限，API 12+ 仅读取剪贴板受权限管控）+ `getUIContext().getPromptAction().showToast(...)`（不设背景色自动继承系统材质）。
- **`LongPressGesture` 与 `onClick` 共存防串触**：列表行同时绑定 `.onClick(...)` 和 `.gesture(LongPressGesture({ repeat: false, duration: 400 }))` 时，为避免长按抬手顺带触发 `onClick` 误跳外链，在 `onAction` / `onActionEnd` 记录时间戳并在 `onClick` 入口用 350ms 窗口过滤——保留标准 `onClick` 兼容读屏与 `uitest click`，实测 `longClick` 只触发复制、后续 `click` 正常拉起浏览器。
- **`bindSheet` 两档高度与拖拽条避让**：`detents: [SheetSize.MEDIUM, SheetSize.LARGE]` 会由系统自动绘制顶部拖拽条；内容若直接用根 `Scroll` 顶满，滚动时上方文字会顶到拖拽条处被半截截断。外包 `Column().padding({ top: 18 })` 再放 `Scroll().layoutWeight(1)`，既不影响初始静态构图，又让滚动内容在拖拽条下方 18vp 处干净裁切。
- **卡片内行分隔线与按压态圆角**：SDK 26 的 `Divider()` 无 `startMargin`/`endMargin`，用 `.margin({ left: 46, right: 16 })` 对齐行内文本起点；卡片容器设 `.borderRadius(20).clip(true)`，首尾行触发 `stateStyles.pressed`（`interactive_pressed`）时自动贴合卡片圆角不露方角，且 `stateStyles.normal` 显式给 `Color.Transparent` 防松手残留。
