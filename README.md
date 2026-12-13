# Lexio

> 鸿蒙轻量离线中英词典 · ArkTS · API 26 · 零权限零网络

**Lexio** 是 HarmonyOS 平台的轻量级离线英汉词典应用，全部基于 ArkUI（Stage 模型、V2 状态管理）构建。内置约 77 万条目的本地 SQLite 词库（数据来自 [ECDICT](https://github.com/skywind3000/ECDICT)，MIT 许可），支持 App 内查词与「分享文本 → 查词」两条主链路。应用**不申请任何权限**、**不发起任何网络请求**、**不收集任何个人数据**。

<p align="center">
  <img src="design/screenshots/home-hero-light.jpeg" width="170">
  <img src="design/screenshots/home-results-light.jpeg" width="170">
  <img src="design/screenshots/detail-light.jpeg" width="170">
  <img src="design/screenshots/home-results-dark.jpeg" width="170">
  <img src="design/screenshots/share-single.png" width="170">
</p>
<p align="center"><sub>首页 hero · 搜索联想 · 词条详情 · 深色模式 · 分享查词（真机：华为 nova 16，HarmonyOS 7.0）</sub></p>

## 特性

- **App 内查词**：英文精确查询、前缀联想、中→英反查、词形变化回退（如 `ran` → “run 的过去式”）
- **分享详情页**：任意应用选中文字 → 系统分享面板 → Lexio；单词 / 短语 / 句子 / 段落自动判定，段落模式生僻词在前
- **本地词库**：770,611 条，SQLite 只读打开，首启落盘 48–193 ms，全程离线
- **零权限零网络**：`module.json5` 无 `requestPermissions`，无任何授权弹窗；`pac.json` 的 dataProcess / specialAPIs 均为空
- **沉浸光感**：`GRADIENT_BLUR` 渐变雾幕标题栏 + 三态悬浮搜索框（hero 黄金位 ↔ docked 飞行动画）
- **关于**：首页点按 Lexio 字标（或词条详情页右上角 ⓘ）查看开发者、开源仓库（支持直达浏览器与长按复制）、数据来源与双 MIT 许可
- **真机性能**（nova 16）：冷启动中位 143 ms、精确查询 p95 ≈ 1 ms、详情数据就绪 p95 37 ms、分享首条结果 104 ms、200 轮进出详情页内存增量 +15.6 MB

## 运行要求

- HarmonyOS 7.0+（API 26；工程使用 HDS 渐变雾幕等较新 API，`compatibleSdkVersion` 设为 26.0.0）
- 构建机：[Command Line Tools for HarmonyOS](https://developer.huawei.com/consumer/cn/download/command-line-tools-for-hmos)（Linux 原生实测通过，**无需 IDE**）

## 构建

```bash
# 环境变量（fish 用户见 dotfiles，bash 自行 export）：
#   DEVECO_CLI_CLT_PATH  CLT 安装根目录
#   PATH 追加 <CLT>/bin 与 <CLT>/sdk/default/openharmony/toolchains

cd LiteDict
ohpm install                                      # 安装依赖
devecocli signature generate --type debug         # 首次：生成调试签名并写入工程配置
hvigorw assembleHap --mode module -p product=default --no-daemon
# 产物：entry/build/default/outputs/default/entry-default-signed.hap
# 模拟器/真机安装：hdc install <hap>
```

上架用 release 包（.app）的构建步骤见 `LiteDict/build-profile.json5` 顶部注释：临时把 product 的 `signingConfig` 切到 `default_release` → `hvigorw assembleApp -p product=default -p buildMode=release` → 构建完切回。

### 关于签名配置

仓库内的 `build-profile.json5` **不含签名配置**（`signingConfigs: []`，与脚手架初始状态一致）。本地执行 `devecocli signature generate` 后签名信息会写入该文件，工程已对其设置 `git update-index --skip-worktree`，避免签名路径/密钥材料误提交；如需提交工程级配置改动，先执行：

```bash
git update-index --no-skip-worktree LiteDict/build-profile.json5
```

## 词库数据

- **来源**：[ECDICT](https://github.com/skywind3000/ECDICT) 基础版，**MIT License · Copyright (c) 2025 Linwei**（全文存档于 `notes/licenses/ECDICT-LICENSE.txt`，App「关于」页内含署名与 MIT 全文）
- **随包词库**：`LiteDict/entry/src/main/resources/rawfile/ecdict.db`，sha256 `b53e0c396f493cf678e9cfad3c035e9a65ac44989a5c921f2e5f1ea59097cf90`
- **重建**：从 ECDICT release 下载 `ecdict.csv` 后执行 `python3 -I tools/build_db.py ecdict.csv dist/ecdict.db`，再把产物拷贝到上述 rawfile 路径；`tools/test_build_db.py` 提供 109 条黄金集断言

## 项目结构

```
lite-dict/
├── LiteDict/                          # HarmonyOS 工程（me.hauryn.litedict，API 26）
│   ├── AppScope/                      # 应用级配置（bundleName / 版本 / 图标）
│   └── entry/src/main/ets/            # pages（首页/详情/中文候选/分享）· view · store · shareability
├── tools/                             # 词库构建与查询层对照工具
│   ├── build_db.py                    # ECDICT csv → SQLite（内置自检，仅标准库）
│   ├── test_build_db.py               # 黄金集测试
│   ├── oracle_query.py                # 查询层 Python 参照实现（机器比对用）
│   └── compare_dump.py                # 设备端查询结果还原比对
├── design/                            # 图标源文件（SVG + build.sh 出全套位图）与 README 截图
├── notes/                             # 开发记录：验收证据截图/日志、API 实测、许可存档、离线文档
├── DESIGN.md                          # 视觉唯一依据（v1.7）
├── VALIDATION.md                      # 验收记录：需求→证据核对表 / S01–S17 / V01–V15 / 真机章节 / 证据索引
├── API_NOTES.md                       # 开发期 API 实测与坑（§10 汇总）
└── Lexio_MVP开发任务手册.md      # 开发任务手册（MVP 范围唯一依据）
```

## 文档

| 文件 | 说明 |
|---|---|
| `DESIGN.md` | 视觉唯一依据：布局 / 色彩 / 字排 / 动效 / 雾幕参数 |
| `VALIDATION.md` | 全量验收记录与证据索引（模拟器 + 真机） |
| `API_NOTES.md` | 开发期实测的 API 事实与平台坑 |
| `Lexio_MVP开发任务手册.md` | 任务手册：范围、查询规则、性能预算、验收矩阵 |

## 致谢

- [ECDICT](https://github.com/skywind3000/ECDICT)（skywind3000 / Linwei）提供开源词库数据
- HarmonyOS 与 [HarmonyOS Design System（HDS）](https://developer.huawei.com/consumer/cn/design)组件

## 许可

- **应用代码与工具**：[MIT License](LICENSE) · Copyright (c) 2026 Haoyuan Li
- **词库数据**：MIT（ECDICT，Copyright (c) 2025 Linwei，全文见 `notes/licenses/ECDICT-LICENSE.txt`）
